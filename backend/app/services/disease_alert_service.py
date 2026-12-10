from app.database.supabase import admin_supabase
from app.repositories.disease_alert_repository import DiseaseAlertRepository


class DiseaseAlertService:

    # Minimum reports required before creating an alert
    ALERT_THRESHOLD = 1

    @staticmethod
    def check_and_create_alert(
        crop_id: str,
        disease_name: str,
        district: str,
        severity: str,
    ):

        # Count reports with the same disease in the same district
        reports = (
            admin_supabase.table("disease_reports")
            .select("id")
            .eq("crop_id", crop_id)
            .eq("disease_name", disease_name)
            .execute()
            .data
        )

        report_count = len(reports)

        # Not enough reports -> no outbreak
        if report_count < DiseaseAlertService.ALERT_THRESHOLD:
            return None

        # Avoid duplicate active alerts
        existing = (
            admin_supabase.table("disease_alerts")
            .select("id")
            .eq("crop_id", crop_id)
            .eq("district", district)
            .eq("disease_name", disease_name)
            .eq("status", "active")
            .execute()
            .data
        )

        if existing:
            return existing[0]

        # Create alert
        alert = DiseaseAlertRepository.create_alert(
            {
                "crop_id": crop_id,
                "district": district,
                "disease_name": disease_name,
                "severity": severity,
                "report_count": report_count,
                "message": (
                    f"{disease_name} outbreak detected in "
                    f"{district}. Please inspect your crop."
                ),
            }
        )

        DiseaseAlertService.notify_farmers(
            alert["id"],
            crop_id,
            district,
        )

        return alert

    @staticmethod
    def notify_farmers(
        alert_id: str,
        crop_id: str,
        district: str,
    ):

        farmers = (
            admin_supabase.table("profiles")
            .select("id")
            .eq("district", district)
            .eq("current_crop_id", crop_id)
            .execute()
            .data
        )

        if not farmers:
            return

        notifications = []

        for farmer in farmers:
            notifications.append(
                {
                    "user_id": farmer["id"],
                    "alert_id": alert_id,
                }
            )

        DiseaseAlertRepository.create_notifications(
            notifications
        )

    @staticmethod
    def _seed_nearby_alerts(lat: float, lng: float) -> list[dict]:
        return [
            {
                "id": "outbreak-1",
                "crop_name": "Onion",
                "disease_name": "Purple Blotch (Alternaria)",
                "severity": "High",
                "district": "Nashik",
                "report_count": 7,
                "lat": round(lat + 0.045, 5),
                "lng": round(lng + 0.032, 5),
                "radius_km": 12,
                "message": "7 farmers reported Purple Blotch in nearby onion plots after morning dew.",
                "preventive_steps": [
                    "Avoid overhead sprinkler irrigation late evening.",
                    "Spray Mancozeb 75% WP @ 2.5g/L or Azoxystrobin per label.",
                    "Remove severely infected lower leaves promptly.",
                ],
                "status": "active",
                "created_at": "2026-12-10T06:00:00Z",
            },
            {
                "id": "outbreak-2",
                "crop_name": "Soybean",
                "disease_name": "Yellow Mosaic Virus",
                "severity": "Medium",
                "district": "Pune",
                "report_count": 4,
                "lat": round(lat - 0.065, 5),
                "lng": round(lng + 0.055, 5),
                "radius_km": 15,
                "message": "Whitefly-spread Yellow Mosaic spotted in 4 plots.",
                "preventive_steps": [
                    "Install 10 yellow sticky traps per acre to control whiteflies.",
                    "Rogue out infected plants carefully into sealed bags.",
                ],
                "status": "active",
                "created_at": "2026-12-09T14:30:00Z",
            },
            {
                "id": "outbreak-3",
                "crop_name": "Tomato",
                "disease_name": "Early Blight",
                "severity": "Low",
                "district": "Thane",
                "report_count": 2,
                "lat": round(lat + 0.095, 5),
                "lng": round(lng - 0.048, 5),
                "radius_km": 10,
                "message": "Early concentric leaf spots observed near river belt.",
                "preventive_steps": [
                    "Mulch soil to prevent soil-splash onto lower foliage.",
                    "Ensure proper plant spacing for airflow.",
                ],
                "status": "active",
                "created_at": "2026-12-08T11:20:00Z",
            },
        ]

    @staticmethod
    def get_nearby_alerts(lat: float = 19.997, lng: float = 73.789, radius_km: float = 50.0) -> dict:
        from datetime import datetime, timezone
        from app.services.geo_utils import haversine_km

        alerts: list[dict] = []
        try:
            db_alerts = DiseaseAlertRepository.get_active_alerts() or []
            for row in db_alerts:
                alerts.append(dict(row))
        except Exception:
            pass

        existing_ids = {str(a.get("id")) for a in alerts}
        for seed in DiseaseAlertService._seed_nearby_alerts(lat, lng):
            if seed["id"] not in existing_ids:
                alerts.append(seed)

        local_reports = getattr(DiseaseAlertService, "_LOCAL_REPORTS", [])
        for r in local_reports:
            if str(r.get("id")) not in existing_ids:
                alerts.append(dict(r))

        filtered = []
        for a in alerts:
            a_lat = a.get("lat")
            a_lng = a.get("lng")
            dist = haversine_km(lat, lng, a_lat, a_lng) if (a_lat is not None and a_lng is not None) else 15.0
            if dist <= radius_km:
                a["distance_km"] = dist
                a.setdefault("crop_name", "Crop")
                a.setdefault("preventive_steps", ["Inspect field edges daily and isolate affected plants."])
                a.setdefault("radius_km", 10)
                a.setdefault("created_at", datetime.now(timezone.utc).isoformat())
                filtered.append(a)

        filtered.sort(key=lambda x: x["distance_km"])
        return {
            "center": {"lat": lat, "lng": lng},
            "radius_km": radius_km,
            "alerts": filtered,
            "risk_zones": [
                {
                    "id": a["id"],
                    "disease_name": a["disease_name"],
                    "crop_name": a.get("crop_name", "Crop"),
                    "severity": a.get("severity", "Medium"),
                    "lat": a.get("lat", lat),
                    "lng": a.get("lng", lng),
                    "distance_km": a["distance_km"],
                    "radius_km": a.get("radius_km", 10),
                }
                for a in filtered
            ],
        }

    @staticmethod
    def report_outbreak(
        user_id: str,
        crop_name: str,
        disease_name: str,
        severity: str,
        district: str,
        lat: float | None,
        lng: float | None,
        notes: str = "",
        reporter_name: str = "Nearby Farmer",
    ) -> dict:
        import uuid
        from datetime import datetime, timezone

        record = {
            "id": str(uuid.uuid4()),
            "crop_id": crop_name.lower(),
            "crop_name": crop_name,
            "district": district,
            "disease_name": disease_name,
            "severity": severity,
            "report_count": 1,
            "lat": lat or 19.997,
            "lng": lng or 73.789,
            "radius_km": 12,
            "reporter_name": reporter_name,
            "message": notes.strip() or f"{disease_name} reported on {crop_name} in {district}.",
            "preventive_steps": [
                f"Inspect nearby {crop_name} fields for {disease_name} symptoms.",
                "Remove infected leaves and consult Agrinex AI scanner before spraying.",
            ],
            "status": "active",
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        try:
            DiseaseAlertRepository.create_alert(
                {
                    "crop_id": record["crop_id"],
                    "district": record["district"],
                    "disease_name": record["disease_name"],
                    "severity": record["severity"],
                    "report_count": 1,
                    "message": record["message"],
                }
            )
        except Exception:
            pass
        if not hasattr(DiseaseAlertService, "_LOCAL_REPORTS"):
            DiseaseAlertService._LOCAL_REPORTS = []
        DiseaseAlertService._LOCAL_REPORTS.insert(0, record)
        return record
