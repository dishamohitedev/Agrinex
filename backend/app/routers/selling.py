from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.dependencies.auth import get_current_user
from app.services.selling_service import SellingService

router = APIRouter(prefix="/selling", tags=["Smart Selling"])


@router.get("/recommendations")
def get_selling_recommendations(
    crop: str = Query(default="Soybean"),
    yield_quintals: float = Query(default=20.0, gt=0),
    lat: Optional[float] = None,
    lng: Optional[float] = None,
    current_user=Depends(get_current_user),
):
    return SellingService.get_recommendations(
        crop=crop,
        yield_quintals=yield_quintals,
        lat=lat,
        lng=lng,
    )
