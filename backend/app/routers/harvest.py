from typing import Optional

from fastapi import APIRouter, Depends, File, Form, UploadFile

from app.dependencies.auth import get_current_user
from app.services.harvest_service import HarvestService

router = APIRouter(prefix="/harvest", tags=["Harvest Intelligence"])


@router.post("/predict")
async def predict_harvest(
    farm_id: Optional[str] = Form(default=None),
    crop_name: Optional[str] = Form(default=None),
    sowing_date: Optional[str] = Form(default=None),
    area_acres: Optional[float] = Form(default=None),
    image: Optional[UploadFile] = File(default=None),
    current_user=Depends(get_current_user),
):
    image_bytes = await image.read() if image is not None else None
    mime_type = image.content_type if image is not None else None
    return HarvestService.predict(
        user_id=current_user.id,
        farm_id=farm_id,
        crop_name=crop_name,
        sowing_date_str=sowing_date,
        area_acres=area_acres,
        image_bytes=image_bytes,
        mime_type=mime_type,
    )


@router.get("/history")
def harvest_history(current_user=Depends(get_current_user)):
    return HarvestService.get_history(current_user.id)
