from typing import Literal, Optional

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from app.dependencies.auth import get_current_user
from app.services.marketplace_service import MarketplaceService

router = APIRouter(prefix="/marketplace", tags=["Resource Marketplace"])


class ListingCreate(BaseModel):
    provider_name: str = Field(..., min_length=2)
    category: Literal["labour", "equipment"]
    title: str = Field(..., min_length=3)
    work_or_type: str = Field(..., min_length=2)
    description: Optional[str] = ""
    rate_inr: float = Field(..., gt=0)
    rate_unit: str = "day"
    workers_count: int = 1
    available_from: Optional[str] = None
    phone: str = Field(..., min_length=8)
    district: str = Field(..., min_length=2)
    village: Optional[str] = ""
    lat: Optional[float] = None
    lng: Optional[float] = None


class ReviewCreate(BaseModel):
    rating: int = Field(..., ge=1, le=5)
    comment: str = ""
    reviewer_name: Optional[str] = None


@router.get("/listings")
def list_listings(
    category: Optional[str] = None,
    query: Optional[str] = None,
    lat: Optional[float] = None,
    lng: Optional[float] = None,
    current_user=Depends(get_current_user),
):
    return MarketplaceService.list_listings(category=category, query=query, lat=lat, lng=lng)


@router.post("/listings")
def create_listing(data: ListingCreate, current_user=Depends(get_current_user)):
    return MarketplaceService.create_listing(current_user.id, data.model_dump())


@router.get("/listings/{listing_id}/reviews")
def get_reviews(listing_id: str, current_user=Depends(get_current_user)):
    return MarketplaceService.get_reviews(listing_id)


@router.post("/listings/{listing_id}/review")
def add_review(listing_id: str, data: ReviewCreate, current_user=Depends(get_current_user)):
    name = data.reviewer_name or (current_user.user_metadata or {}).get("name") or "Farmer"
    return MarketplaceService.add_review(listing_id, current_user.id, name, data.rating, data.comment)
