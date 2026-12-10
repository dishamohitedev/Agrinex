from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field

from app.dependencies.auth import get_current_user
from app.repositories.disease_alert_repository import DiseaseAlertRepository
from app.schemas.disease_alert import (
    DiseaseAlert,
    DiseaseAlertNotification,
)
from app.services.disease_alert_service import DiseaseAlertService

router = APIRouter(
    prefix="/alerts",
    tags=["Disease Alerts"],
)


class OutbreakReportCreate(BaseModel):
    crop_name: str = Field(..., min_length=2)
    disease_name: str = Field(..., min_length=2)
    severity: str = "Medium"
    district: str = "Nashik"
    lat: Optional[float] = None
    lng: Optional[float] = None
    notes: str = ""


@router.get("/nearby")
def get_nearby_alerts(
    lat: float = Query(default=19.997),
    lng: float = Query(default=73.789),
    radius_km: float = Query(default=50.0, ge=5.0, le=300.0),
    current_user=Depends(get_current_user),
):
    return DiseaseAlertService.get_nearby_alerts(lat=lat, lng=lng, radius_km=radius_km)


@router.post("/report", status_code=status.HTTP_201_CREATED)
def report_outbreak(
    data: OutbreakReportCreate,
    current_user=Depends(get_current_user),
):
    reporter = (current_user.user_metadata or {}).get("name") or "Nearby Farmer"
    return DiseaseAlertService.report_outbreak(
        user_id=current_user.id,
        crop_name=data.crop_name,
        disease_name=data.disease_name,
        severity=data.severity,
        district=data.district,
        lat=data.lat,
        lng=data.lng,
        notes=data.notes,
        reporter_name=reporter,
    )


@router.get(
    "",
    response_model=List[DiseaseAlert],
)
def get_alerts(current_user=Depends(get_current_user)):
    return DiseaseAlertRepository.get_active_alerts()


@router.get(
    "/my-notifications",
    response_model=List[DiseaseAlertNotification],
)
def my_notifications(
    current_user=Depends(get_current_user),
):
    return DiseaseAlertRepository.get_user_notifications(
        current_user.id
    )


@router.get("/unread-count")
def unread_count(
    current_user=Depends(get_current_user),
):
    return {
        "count": DiseaseAlertRepository.get_unread_count(
            current_user.id
        )
    }


@router.get(
    "/{alert_id}",
    response_model=DiseaseAlert,
)
def get_alert(alert_id: str, current_user=Depends(get_current_user)):
    alert = DiseaseAlertRepository.get_alert(alert_id)

    if not alert:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Alert not found",
        )

    return alert


@router.patch("/{notification_id}/read")
def mark_read(notification_id: str, current_user=Depends(get_current_user)):
    updated = DiseaseAlertRepository.mark_as_read(
        notification_id,
        current_user.id,
    )
    if not updated:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Notification not found or not owned by user",
        )

    return {
        "message": "Notification marked as read"
    }
