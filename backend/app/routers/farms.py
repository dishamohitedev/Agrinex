from datetime import date
from typing import Literal, Optional

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from pydantic import BaseModel, Field

from app.dependencies.auth import get_current_user
from app.services.farm_service import FarmService

router = APIRouter(prefix="/farms", tags=["Farms"])

MAX_SOIL_REPORT_BYTES = 10 * 1024 * 1024
ALLOWED_REPORT_TYPES = {"image/jpeg", "image/png", "image/webp", "application/pdf"}


class FarmCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    lat: Optional[float] = None
    lng: Optional[float] = None
    area_value: float = Field(..., gt=0)
    area_unit: Literal["acre", "hectare", "bigha", "guntha"] = "acre"
    water_source: str = "Borewell"
    irrigation_method: str = "Drip"
    pump_hp: float = Field(default=5.0, gt=0)
    power_hours_start: str = "22:00"
    power_hours_end: str = "06:00"
    village: Optional[str] = None
    taluka: Optional[str] = None
    district: Optional[str] = None
    state: Optional[str] = None
    current_crop_name: Optional[str] = None
    current_crop_id: Optional[str] = None
    sowing_date: Optional[date] = None
    growth_stage: Optional[str] = "Vegetative"
    is_primary: bool = False


class FarmUpdate(BaseModel):
    name: Optional[str] = None
    lat: Optional[float] = None
    lng: Optional[float] = None
    area_value: Optional[float] = Field(default=None, gt=0)
    area_unit: Optional[Literal["acre", "hectare", "bigha", "guntha"]] = None
    water_source: Optional[str] = None
    irrigation_method: Optional[str] = None
    pump_hp: Optional[float] = Field(default=None, gt=0)
    power_hours_start: Optional[str] = None
    power_hours_end: Optional[str] = None
    village: Optional[str] = None
    taluka: Optional[str] = None
    district: Optional[str] = None
    state: Optional[str] = None
    current_crop_name: Optional[str] = None
    current_crop_id: Optional[str] = None
    sowing_date: Optional[date] = None
    growth_stage: Optional[str] = None
    is_primary: Optional[bool] = None


class SoilProfileInput(BaseModel):
    soil_type: str = "Black"
    previous_crop: Optional[str] = None
    ph: Optional[float] = Field(default=None, ge=0, le=14)
    n: Optional[float] = Field(default=None, ge=0)
    p: Optional[float] = Field(default=None, ge=0)
    k: Optional[float] = Field(default=None, ge=0)
    oc: Optional[float] = Field(default=None, ge=0)
    source: Literal["manual", "report"] = "manual"
    report_file_path: Optional[str] = None
    tested_on: Optional[date] = None
    confirmed_by_farmer: bool = True


@router.get("")
def list_farms(current_user=Depends(get_current_user)):
    return FarmService.list_farms(current_user.id)


@router.post("", status_code=status.HTTP_201_CREATED)
def create_farm(data: FarmCreate, current_user=Depends(get_current_user)):
    return FarmService.create_farm(current_user.id, data.model_dump())


@router.get("/{farm_id}")
def get_farm(farm_id: str, current_user=Depends(get_current_user)):
    return FarmService.get_farm(current_user.id, farm_id)


@router.patch("/{farm_id}")
def update_farm(farm_id: str, data: FarmUpdate, current_user=Depends(get_current_user)):
    return FarmService.update_farm(current_user.id, farm_id, data.model_dump(exclude_unset=True))


@router.delete("/{farm_id}")
def delete_farm(farm_id: str, current_user=Depends(get_current_user)):
    return FarmService.delete_farm(current_user.id, farm_id)


@router.get("/{farm_id}/soil")
def get_soil_profile(farm_id: str, current_user=Depends(get_current_user)):
    return FarmService.get_soil_profile(current_user.id, farm_id)


@router.put("/{farm_id}/soil")
def upsert_soil_profile(farm_id: str, data: SoilProfileInput, current_user=Depends(get_current_user)):
    return FarmService.upsert_soil_profile(current_user.id, farm_id, data.model_dump())


@router.post("/validate-soil-report")
async def validate_soil_report_only(
    file: UploadFile = File(...),
    current_user=Depends(get_current_user),
):
    content_type = file.content_type or "image/jpeg"
    if content_type not in ALLOWED_REPORT_TYPES:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Unsupported soil report file type. Upload JPEG, PNG, WebP, or PDF.",
        )
    file_bytes = await file.read()
    if len(file_bytes) > MAX_SOIL_REPORT_BYTES:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail="Soil report file exceeds 10 MB limit.",
        )
    return FarmService.validate_and_extract_soil_report(
        file_bytes=file_bytes,
        content_type=content_type,
    )


@router.post("/{farm_id}/soil-report")
async def upload_and_extract_soil_report(
    farm_id: str,
    file: UploadFile = File(...),
    current_user=Depends(get_current_user),
):
    content_type = file.content_type or "image/jpeg"
    if content_type not in ALLOWED_REPORT_TYPES:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Unsupported soil report file type. Upload JPEG, PNG, WebP, or PDF.",
        )
    file_bytes = await file.read()
    if len(file_bytes) > MAX_SOIL_REPORT_BYTES:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail="Soil report file exceeds 10 MB limit.",
        )
    return FarmService.process_soil_report(
        user_id=current_user.id,
        farm_id=farm_id,
        file_bytes=file_bytes,
        content_type=content_type,
        filename=file.filename or "soil_report.jpg",
    )
