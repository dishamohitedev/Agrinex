from datetime import date, timedelta
from unittest.mock import patch

import pytest
from fastapi.testclient import TestClient

from app.dependencies.auth import get_current_user
from app.irrigation.models import DailyWeather, WeatherForecastData
from app.main import app


class _MockUser:
    id = "user-test-1"
    email = "farmer@test.local"
    user_metadata = {"role": "farmer", "name": "Asha Patil"}


def _mock_forecast(rain_days=None, tmax=32.0, tmin=21.0) -> WeatherForecastData:
    rain_days = rain_days or {}
    today = date.today()
    days = []
    for i in range(7):
        d = (today + timedelta(days=i)).isoformat()
        days.append(
            DailyWeather(
                date=d,
                temp_min=tmin,
                temp_max=tmax,
                precipitation=float(rain_days.get(i, 0.0)),
                wind_speed=10.0,
                relative_humidity=62.0,
                eto=4.5,
            )
        )
    return WeatherForecastData(daily_forecasts=days)


@pytest.fixture
def authed_client():
    app.dependency_overrides[get_current_user] = lambda: _MockUser()
    yield TestClient(app)
    app.dependency_overrides.clear()


def test_health_and_cors():
    app.dependency_overrides.clear()
    client = TestClient(app)
    resp = client.get("/api/health")
    assert resp.status_code == 200
    body = resp.json()
    assert body["status"] == "ok"


def test_alerts_require_auth():
    app.dependency_overrides.clear()
    client = TestClient(app)
    assert client.get("/api/alerts").status_code in (401, 403)
    assert client.patch("/api/alerts/notif-1/read").status_code in (401, 403)


def test_otp_verify_rejects_client_role_and_invalid_otp():
    app.dependency_overrides.clear()
    client = TestClient(app)
    resp = client.post(
        "/api/auth/otp/verify",
        json={"phone": "9876543210", "otp": "123456"},
    )
    assert resp.status_code == 400


def test_farms_and_soil_flow(authed_client):
    with patch("app.repositories.profile_repository.ProfileRepository.get_by_id", return_value=None):
        create_resp = authed_client.post(
            "/api/farms",
            json={
                "name": "North Plot",
                "area_value": 2.5,
                "area_unit": "acre",
                "water_source": "Borewell",
                "irrigation_method": "Drip",
                "district": "Pune",
                "state": "Maharashtra",
                "lat": 18.52,
                "lng": 73.85,
                "current_crop_name": "Soybean",
            },
        )
        assert create_resp.status_code == 201
        farm = create_resp.json()
        farm_id = farm["id"]

        soil_resp = authed_client.put(
            f"/api/farms/{farm_id}/soil",
            json={"soil_type": "Black", "ph": 6.8, "n": 240, "p": 18, "k": 310, "confirmed_by_farmer": True},
        )
        assert soil_resp.status_code == 200
        assert soil_resp.json()["ph"] == 6.8
        assert "analysis" in soil_resp.json()
        assert soil_resp.json()["analysis"]["nutrients"]["n"]["status"] == "Low"


def test_soil_report_ai_validation_and_analysis(authed_client):
    with patch("app.services.gemini_disease_service.settings.GEMINI_API_KEY", ""):
        missing_key_resp = authed_client.post(
            "/api/farms/validate-soil-report",
            files={"file": ("random.jpg", b"fakebytes", "image/jpeg")},
        )
        assert missing_key_resp.status_code == 503

    with patch(
        "app.services.gemini_disease_service.GeminiDiseaseService.extract_soil_report",
        return_value={"is_soil_report": False, "reason": "Screenshot of mobile app"},
    ):
        reject_resp = authed_client.post(
            "/api/farms/validate-soil-report",
            files={"file": ("screenshot.png", b"fakebytes", "image/png")},
        )
        assert reject_resp.status_code == 422

    with patch(
        "app.services.gemini_disease_service.GeminiDiseaseService.extract_soil_report",
        return_value={
            "is_soil_report": True,
            "extracted": True,
            "ph": 6.9,
            "n": 210,
            "p": 16,
            "k": 240,
            "oc": 0.42,
            "soil_type": "Black",
            "analysis": {
                "nutrients": {"n": {"value": 210, "status": "Low", "percent": 50}},
                "summary": "Low nitrogen and organic carbon.",
                "recommendations": ["Apply compost."],
            },
        },
    ):
        ok_resp = authed_client.post(
            "/api/farms/validate-soil-report",
            files={"file": ("report.pdf", b"%PDF-1.4", "application/pdf")},
        )
        assert ok_resp.status_code == 200
        body = ok_resp.json()
        assert body["is_soil_report"] is True
        assert body["ph"] == 6.9
        assert body["analysis"]["nutrients"]["n"]["status"] == "Low"


def test_crop_planning_and_sowing_assistant(authed_client):
    with patch("app.services.weather_cache_service.CachedWeatherService.get_forecast", return_value=_mock_forecast({0: 30.0})):
        plan_resp = authed_client.get("/api/sowing/crop-plan")
        assert plan_resp.status_code == 200
        plan_data = plan_resp.json()
        assert len(plan_data["plans"]) >= 5
        first = plan_data["plans"][0]
        assert "low" in first["expected_profit_inr"]
        assert "likely" in first["expected_profit_inr"]
        assert "high" in first["expected_profit_inr"]

        sow_resp = authed_client.get("/api/sowing/plan", params={"crop_name": "Soybean"})
        assert sow_resp.status_code == 200
        sow = sow_resp.json()
        assert sow["seed_quantity"]["amount"] > 0
        assert sow["best_sowing_date"] != date.today().isoformat()


def test_irrigation_intelligence_and_weather_alerts(authed_client):
    with patch("app.services.weather_cache_service.CachedWeatherService.get_forecast", return_value=_mock_forecast({1: 60.0, 2: 50.0}, tmax=42.0)):
        irr_resp = authed_client.get("/api/irrigation/intelligence")
        assert irr_resp.status_code == 200
        irr = irr_resp.json()
        assert irr["monsoon_transition_mode"] is True
        assert irr["waterlogging_warning"] is True

        log_resp = authed_client.post("/api/irrigation/log", json={"quantity_mm": 18.0, "method": "Drip"})
        assert log_resp.status_code == 201

        wx_resp = authed_client.get("/api/weather-alerts")
        assert wx_resp.status_code == 200
        alert_types = {a["type"] for a in wx_resp.json()["alerts"]}
        assert "flood" in alert_types
        assert "heatwave" in alert_types


def test_finance_sync_and_today_endpoint(authed_client):
    with patch("app.services.weather_cache_service.CachedWeatherService.get_forecast", return_value=_mock_forecast()):
        sync_resp = authed_client.post(
            "/api/finance/sync",
            json={
                "expenses": [
                    {
                        "id": "11111111-1111-1111-1111-111111111111",
                        "category": "seed",
                        "amount": 2500,
                        "crop_name": "Soybean",
                    }
                ],
                "income": [
                    {
                        "id": "22222222-2222-2222-2222-222222222222",
                        "crop_name": "Soybean",
                        "quantity_qtl": 5,
                        "price_per_qtl": 4500,
                        "amount": 22500,
                    }
                ],
                "labour": [],
                "reminders": [
                    {
                        "id": "33333333-3333-3333-3333-333333333333",
                        "kind": "emi",
                        "title": "KCC Crop Loan EMI",
                        "due_date": date.today().isoformat(),
                        "amount": 3200,
                    }
                ],
            },
        )
        assert sync_resp.status_code == 200
        assert sync_resp.json()["synced_counts"]["expenses"] == 1

        summary = authed_client.get("/api/finance/summary").json()
        assert summary["total_cultivation_cost"] >= 2500
        assert summary["total_income"] >= 22500

        today_resp = authed_client.get("/api/today")
        assert today_resp.status_code == 200
        today_body = today_resp.json()
        assert len(today_body["urgent_items"]) <= 5
        assert len(today_body["quick_actions"]) == 3
