from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.dependencies.auth import get_current_user
from app.services.storage_service_nearby import StorageNearbyService

router = APIRouter(prefix="/storage", tags=["Storage Management"])


@router.get("/nearby")
def get_nearby_storage(
    yield_quintals: float = Query(default=20.0, gt=0),
    crop: str = Query(default="Soybean"),
    lat: Optional[float] = None,
    lng: Optional[float] = None,
    months: int = Query(default=2, ge=1, le=12),
    current_user=Depends(get_current_user),
):
    return StorageNearbyService.get_nearby(
        yield_quintals=yield_quintals,
        crop=crop,
        lat=lat,
        lng=lng,
        months=months,
    )
