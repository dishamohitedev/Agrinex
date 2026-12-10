from typing import Any, Dict, List, Optional

from app.services.geo_utils import haversine_km


class WarehouseProvider:
    """Swappable interface for warehouse & cold storage directory APIs."""

    @staticmethod
    def fetch_warehouses() -> List[Dict[str, Any]]:
        return [
            {
                "id": "wh-1",
                "name": "MahaWarehousing WDRA Godown",
                "storage_type": "Dry Warehouse",
                "district": "Nashik",
                "lat": 20.012,
                "lng": 73.792,
                "total_capacity_qtl": 5000,
                "available_capacity_qtl": 1450,
                "rate_per_qtl_per_month": 18.0,
                "humidity_controlled": True,
                "phone": "+919820144110",
            },
            {
                "id": "wh-2",
                "name": "Sahyadri Cold Chain & Packhouse",
                "storage_type": "Cold Storage",
                "district": "Nashik",
                "lat": 20.145,
                "lng": 73.981,
                "total_capacity_qtl": 3500,
                "available_capacity_qtl": 920,
                "rate_per_qtl_per_month": 65.0,
                "humidity_controlled": True,
                "phone": "+919823411220",
            },
            {
                "id": "wh-3",
                "name": "Krishi Samruddhi Hermetic Silo",
                "storage_type": "Hermetic Silo",
                "district": "Pune",
                "lat": 18.985,
                "lng": 73.842,
                "total_capacity_qtl": 2200,
                "available_capacity_qtl": 780,
                "rate_per_qtl_per_month": 26.0,
                "humidity_controlled": True,
                "phone": "+919850998811",
            },
            {
                "id": "wh-4",
                "name": "Konkan Agro Cold Hub",
                "storage_type": "Cold Storage",
                "district": "Thane",
                "lat": 19.218,
                "lng": 72.978,
                "total_capacity_qtl": 4200,
                "available_capacity_qtl": 1680,
                "rate_per_qtl_per_month": 70.0,
                "humidity_controlled": True,
                "phone": "+919819223344",
            },
        ]


class StorageNearbyService:
    @staticmethod
    def get_nearby(
        yield_quintals: float = 20.0,
        crop: str = "Soybean",
        lat: Optional[float] = None,
        lng: Optional[float] = None,
        months: int = 2,
    ) -> Dict[str, Any]:
        crop_lower = crop.strip().lower()
        perishable = any(k in crop_lower for k in ("onion", "tomato", "potato", "grape", "banana", "chilli", "vegetable"))

        spoilage_warnings: List[str] = []
        if perishable:
            spoilage_warnings.append(f"{crop} is perishable — cure/cool within 24 hours of harvest and prefer Cold Storage.")
            spoilage_warnings.append("Avoid stacking wet bags; maintain 65–75% RH to avoid fungal rot.")
        else:
            spoilage_warnings.append(f"Dry {crop} to <12% grain moisture before storing to prevent weevil & aflatoxin spoilage.")
            spoilage_warnings.append("Keep bags 15 cm off the floor on wooden pallets away from damp walls.")

        items: List[Dict[str, Any]] = []
        for wh in WarehouseProvider.fetch_warehouses():
            dist = haversine_km(lat, lng, wh["lat"], wh["lng"]) if (lat and lng) else 14.0
            monthly_cost = round(wh["rate_per_qtl_per_month"] * yield_quintals, 0)
            total_cost = round(monthly_cost * max(1, months), 0)
            is_cold = wh["storage_type"] == "Cold Storage"
            recommended = (is_cold and perishable) or (not is_cold and not perishable)
            items.append({
                **wh,
                "distance_km": dist,
                "estimated_monthly_cost_inr": monthly_cost,
                "estimated_total_cost_inr": total_cost,
                "recommended": recommended,
                "fits_yield": wh["available_capacity_qtl"] >= yield_quintals,
            })

        items.sort(key=lambda x: (not x["recommended"], x["distance_km"]))
        return {
            "crop": crop,
            "yield_quintals": yield_quintals,
            "months": months,
            "perishable": perishable,
            "spoilage_warnings": spoilage_warnings,
            "warehouses": items,
        }
