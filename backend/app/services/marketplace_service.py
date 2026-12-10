import uuid
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional

from app.database.supabase import admin_supabase
from app.services.geo_utils import haversine_km

_SEED_LISTINGS: List[Dict[str, Any]] = [
    {
        "id": "mkt-1",
        "provider_id": "seed-p1",
        "provider_name": "Raju Shinde & Crew",
        "category": "labour",
        "title": "Trained Harvesting & Threshing Crew (6 Workers)",
        "work_or_type": "Harvesting",
        "description": "Experienced team for soybean, wheat, onion harvesting and bagging.",
        "rate_inr": 450.0,
        "rate_unit": "worker/day",
        "workers_count": 6,
        "available_from": "2026-12-10",
        "phone": "+919823011221",
        "district": "Nashik",
        "village": "Lasalgaon",
        "lat": 20.142,
        "lng": 74.228,
        "avg_rating": 4.8,
        "review_count": 19,
        "is_available": True,
    },
    {
        "id": "mkt-2",
        "provider_id": "seed-p2",
        "provider_name": "Sunita Pawar Women SHG",
        "category": "labour",
        "title": "Transplanting & Weeding Team (8 Workers)",
        "work_or_type": "Transplanting",
        "description": "Fast manual weeding and vegetable/paddy transplanting.",
        "rate_inr": 380.0,
        "rate_unit": "worker/day",
        "workers_count": 8,
        "available_from": "2026-12-11",
        "phone": "+919822455667",
        "district": "Thane",
        "village": "Shahapur",
        "lat": 19.454,
        "lng": 73.329,
        "avg_rating": 4.7,
        "review_count": 14,
        "is_available": True,
    },
    {
        "id": "mkt-3",
        "provider_id": "seed-p3",
        "provider_name": "Kisan Agri Rentals",
        "category": "equipment",
        "title": "Mahindra 575 Tractor + Rotavator",
        "work_or_type": "Tractor",
        "description": "With driver & diesel. Ready for deep ploughing and seedbed prep.",
        "rate_inr": 850.0,
        "rate_unit": "hour",
        "workers_count": 1,
        "available_from": "2026-12-10",
        "phone": "+919765123456",
        "district": "Pune",
        "village": "Baramati",
        "lat": 18.151,
        "lng": 74.577,
        "avg_rating": 4.9,
        "review_count": 27,
        "is_available": True,
    },
    {
        "id": "mkt-4",
        "provider_id": "seed-p4",
        "provider_name": "Sahyadri Drone Spray Co-op",
        "category": "equipment",
        "title": "Agri Spray Drone (10L Tank)",
        "work_or_type": "Drone Sprayer",
        "description": "Uniform foliar nutrient/pesticide spraying — 1 acre in 12 mins.",
        "rate_inr": 500.0,
        "rate_unit": "acre",
        "workers_count": 1,
        "available_from": "2026-12-10",
        "phone": "+919890876543",
        "district": "Nashik",
        "village": "Niphad",
        "lat": 20.072,
        "lng": 74.104,
        "avg_rating": 4.6,
        "review_count": 11,
        "is_available": True,
    },
    {
        "id": "mkt-5",
        "provider_id": "seed-p5",
        "provider_name": "Deshmukh Custom Hiring",
        "category": "equipment",
        "title": "Combine Harvester (Multi-Crop)",
        "work_or_type": "Harvester",
        "description": "Low grain breakage multi-crop harvester for wheat, soybean, gram.",
        "rate_inr": 1900.0,
        "rate_unit": "acre",
        "workers_count": 2,
        "available_from": "2026-12-12",
        "phone": "+919850112233",
        "district": "Pune",
        "village": "Junnar",
        "lat": 19.208,
        "lng": 73.874,
        "avg_rating": 4.5,
        "review_count": 9,
        "is_available": True,
    },
]

_LOCAL_REVIEWS: Dict[str, List[Dict[str, Any]]] = {
    "mkt-1": [{"id": "rev-1", "listing_id": "mkt-1", "reviewer_name": "Vilas G.", "rating": 5, "comment": "Very punctual and careful with crop bags.", "created_at": "2026-12-05T10:00:00Z"}],
    "mkt-3": [{"id": "rev-2", "listing_id": "mkt-3", "reviewer_name": "Mahesh K.", "rating": 5, "comment": "Clean rotavator work, fair hourly billing.", "created_at": "2026-12-06T09:00:00Z"}],
}


class MarketplaceService:
    """Clean provider interface over service_listings + seeded fallback."""

    @staticmethod
    def list_listings(
        category: Optional[str] = None,
        query: Optional[str] = None,
        lat: Optional[float] = None,
        lng: Optional[float] = None,
    ) -> List[Dict[str, Any]]:
        rows: List[Dict[str, Any]] = []
        try:
            q = admin_supabase.table("service_listings").select("*").eq("is_available", True)
            if category in ("labour", "equipment"):
                q = q.eq("category", category)
            res = q.order("created_at", desc=True).execute()
            if res.data:
                rows.extend(res.data)
        except Exception:
            pass

        existing_ids = {str(r.get("id")) for r in rows}
        for seed in _SEED_LISTINGS:
            if seed["id"] not in existing_ids:
                if category in ("labour", "equipment") and seed["category"] != category:
                    continue
                rows.append(dict(seed))

        if query and query.strip():
            q_lower = query.strip().lower()
            rows = [
                r for r in rows
                if q_lower in str(r.get("title", "")).lower()
                or q_lower in str(r.get("work_or_type", "")).lower()
                or q_lower in str(r.get("district", "")).lower()
                or q_lower in str(r.get("provider_name", "")).lower()
            ]

        for r in rows:
            r["distance_km"] = haversine_km(lat, lng, r.get("lat"), r.get("lng")) if lat and lng else None
        rows.sort(key=lambda x: (x.get("distance_km") if x.get("distance_km") is not None else 999.0, -(x.get("avg_rating") or 0)))
        return rows

    @staticmethod
    def create_listing(user_id: str, data: Dict[str, Any]) -> Dict[str, Any]:
        row = {
            "id": str(uuid.uuid4()),
            "provider_id": user_id,
            "provider_name": data["provider_name"],
            "category": data["category"],
            "title": data["title"],
            "work_or_type": data["work_or_type"],
            "description": data.get("description") or "",
            "rate_inr": float(data["rate_inr"]),
            "rate_unit": data.get("rate_unit") or "day",
            "workers_count": int(data.get("workers_count") or 1),
            "available_from": data.get("available_from") or datetime.now(timezone.utc).date().isoformat(),
            "phone": data["phone"],
            "district": data["district"],
            "village": data.get("village") or "",
            "lat": data.get("lat"),
            "lng": data.get("lng"),
            "avg_rating": 5.0,
            "review_count": 0,
            "is_available": True,
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        try:
            res = admin_supabase.table("service_listings").insert(row).execute()
            if res.data:
                return res.data[0]
        except Exception:
            pass
        _SEED_LISTINGS.insert(0, row)
        return row

    @staticmethod
    def get_reviews(listing_id: str) -> List[Dict[str, Any]]:
        try:
            res = (
                admin_supabase.table("service_reviews")
                .select("*")
                .eq("listing_id", listing_id)
                .order("created_at", desc=True)
                .execute()
            )
            if res.data:
                return res.data
        except Exception:
            pass
        return list(_LOCAL_REVIEWS.get(listing_id, []))

    @staticmethod
    def add_review(listing_id: str, user_id: str, reviewer_name: str, rating: int, comment: str) -> Dict[str, Any]:
        review = {
            "id": str(uuid.uuid4()),
            "listing_id": listing_id,
            "reviewer_id": user_id,
            "reviewer_name": reviewer_name or "Farmer",
            "rating": max(1, min(5, int(rating))),
            "comment": comment.strip(),
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        try:
            admin_supabase.table("service_reviews").insert(review).execute()
        except Exception:
            pass
        _LOCAL_REVIEWS.setdefault(listing_id, []).insert(0, review)
        for item in _SEED_LISTINGS:
            if item["id"] == listing_id:
                count = int(item.get("review_count") or 0)
                avg = float(item.get("avg_rating") or 4.5)
                new_count = count + 1
                item["avg_rating"] = round(((avg * count) + review["rating"]) / new_count, 1)
                item["review_count"] = new_count
                break
        return review
