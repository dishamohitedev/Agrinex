from datetime import date, timedelta
from typing import Any, Dict, List, Optional

from app.services.geo_utils import haversine_km

_BASE_CROP_PRICES: Dict[str, float] = {
    "soybean": 4750.0,
    "wheat": 2650.0,
    "chickpea": 5900.0,
    "onion": 2350.0,
    "tomato": 1950.0,
    "cotton": 7200.0,
    "maize": 2250.0,
    "rice": 3100.0,
}


class MandiPriceProvider:
    """Swappable interface for live Agmarknet / e-NAM mandi prices and buyer directories."""

    @staticmethod
    def fetch_mandis() -> List[Dict[str, Any]]:
        return [
            {"id": "m-1", "name": "Lasalgaon APMC", "district": "Nashik", "lat": 20.142, "lng": 74.228, "price_factor": 1.07, "demand": "High"},
            {"id": "m-2", "name": "Vashi APMC (Navi Mumbai)", "district": "Thane", "lat": 19.076, "lng": 73.012, "price_factor": 1.12, "demand": "Very High"},
            {"id": "m-3", "name": "Pune Gultekdi Mandi", "district": "Pune", "lat": 18.491, "lng": 73.868, "price_factor": 1.05, "demand": "High"},
            {"id": "m-4", "name": "Nashik Main APMC", "district": "Nashik", "lat": 19.997, "lng": 73.789, "price_factor": 1.02, "demand": "Moderate"},
            {"id": "m-5", "name": "Kalyan Krishi Bazaar", "district": "Thane", "lat": 19.243, "lng": 73.135, "price_factor": 1.04, "demand": "High"},
        ]

    @staticmethod
    def fetch_direct_buyers() -> List[Dict[str, Any]]:
        return [
            {
                "id": "b-1",
                "name": "Sahyadri Farm-to-Fork Direct",
                "buyer_type": "FPO / Bulk Exporter",
                "location": "Nashik-Mumbai Highway",
                "premium_factor": 1.14,
                "min_qtl": 10,
                "phone": "+919822001144",
            },
            {
                "id": "b-2",
                "name": "SpiceRoute Hotels & Catering Co-op",
                "buyer_type": "Hotels & Restaurants",
                "location": "Thane / Mumbai",
                "premium_factor": 1.16,
                "min_qtl": 5,
                "phone": "+919819887766",
            },
            {
                "id": "b-3",
                "name": "Deccan Kitchens Bulk Procurement",
                "buyer_type": "Bulk Buyer / Restaurant Chain",
                "location": "Pune & Chakan",
                "premium_factor": 1.11,
                "min_qtl": 15,
                "phone": "+919850332211",
            },
        ]


class SellingService:
    @staticmethod
    def get_recommendations(
        crop: str = "Soybean",
        yield_quintals: float = 20.0,
        lat: Optional[float] = None,
        lng: Optional[float] = None,
    ) -> Dict[str, Any]:
        base = _BASE_CROP_PRICES.get(crop.strip().lower(), 3400.0)
        today = date.today()

        # 14-day trend: 7 days past + 7 days forecast showing optimal peak at day +5
        trend: List[Dict[str, Any]] = []
        multipliers = [0.95, 0.97, 0.96, 0.98, 0.99, 1.0, 1.01, 1.03, 1.05, 1.08, 1.10, 1.12, 1.11, 1.09]
        peak_offset = 4  # +4 days ahead among forecast days
        best_date = (today + timedelta(days=peak_offset)).isoformat()
        predicted_peak = round(base * 1.12, 0)

        for idx, mult in enumerate(multipliers):
            d = today + timedelta(days=idx - 6)
            trend.append({
                "date": d.isoformat(),
                "label": d.strftime("%d %b"),
                "price_inr": round(base * mult, 0),
                "is_forecast": idx >= 7,
            })

        mandis: List[Dict[str, Any]] = []
        for m in MandiPriceProvider.fetch_mandis():
            dist = haversine_km(lat, lng, m["lat"], m["lng"]) if (lat and lng) else 22.0
            price_qtl = round(base * m["price_factor"], 0)
            gross = round(price_qtl * yield_quintals, 0)
            transport = round(dist * 18.0 + yield_quintals * 25.0, 0)
            net_rev = round(gross - transport, 0)
            mandis.append({
                **m,
                "distance_km": dist,
                "price_per_qtl": price_qtl,
                "transport_cost_inr": transport,
                "net_revenue_inr": net_rev,
            })

        mandis.sort(key=lambda x: -x["net_revenue_inr"])
        best_mandi = mandis[0]

        buyers: List[Dict[str, Any]] = []
        for b in MandiPriceProvider.fetch_direct_buyers():
            offer = round(base * b["premium_factor"], 0)
            buyers.append({
                **b,
                "offer_price_per_qtl": offer,
                "estimated_revenue_inr": round(offer * yield_quintals, 0),
            })

        expected_revenue = round(predicted_peak * yield_quintals, 0)
        return {
            "crop": crop,
            "yield_quintals": yield_quintals,
            "price_per_qtl_today": round(base, 0),
            "predicted_peak_price_per_qtl": predicted_peak,
            "best_selling_date": best_date,
            "best_mandi": best_mandi,
            "expected_revenue_inr": expected_revenue,
            "recommended_strategy": (
                f"Hold {crop} for {peak_offset} days (or grade/bag cleanly) and sell at "
                f"{best_mandi['name']} or directly to {buyers[0]['name']} around {best_date} for ~Rs. {int(predicted_peak)}/qtl."
            ),
            "price_trend": trend,
            "mandis": mandis,
            "direct_buyers": buyers,
        }
