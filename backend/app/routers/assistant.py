from typing import Optional

from fastapi import APIRouter, Depends, File, Form, UploadFile
from pydantic import BaseModel

from app.dependencies.auth import get_current_user
from app.services.assistant_service import AssistantService

router = APIRouter(prefix="/assistant", tags=["AI Assistant"])


class ReminderCreate(BaseModel):
    title: str
    due_at: str
    category: str = "general"
    route: Optional[str] = None


class ReminderUpdate(BaseModel):
    is_completed: bool


@router.post("/chat")
async def chat_with_assistant(
    message: str = Form(default=""),
    language: str = Form(default="en"),
    screen_context: str = Form(default="/today"),
    farm_id: Optional[str] = Form(default=None),
    image: Optional[UploadFile] = File(default=None),
    current_user=Depends(get_current_user),
):
    image_bytes = await image.read() if image is not None else None
    mime_type = image.content_type if image is not None else None
    return AssistantService.chat(
        user_id=current_user.id,
        message=message,
        language=language,
        screen_context=screen_context,
        farm_id=farm_id,
        image_bytes=image_bytes,
        mime_type=mime_type,
    )


@router.get("/history")
def get_history(current_user=Depends(get_current_user)):
    return AssistantService.get_history(current_user.id)


@router.delete("/history")
def clear_history(current_user=Depends(get_current_user)):
    return AssistantService.clear_history(current_user.id)


@router.get("/reminders")
def list_reminders(current_user=Depends(get_current_user)):
    return AssistantService.list_reminders(current_user.id)


@router.post("/reminders")
def create_reminder(data: ReminderCreate, current_user=Depends(get_current_user)):
    return AssistantService.create_reminder(
        user_id=current_user.id,
        title=data.title,
        due_at=data.due_at,
        category=data.category,
        route=data.route,
    )


@router.patch("/reminders/{reminder_id}")
def update_reminder(reminder_id: str, data: ReminderUpdate, current_user=Depends(get_current_user)):
    return AssistantService.update_reminder(current_user.id, reminder_id, data.is_completed)


@router.delete("/reminders/{reminder_id}")
def delete_reminder(reminder_id: str, current_user=Depends(get_current_user)):
    return AssistantService.delete_reminder(current_user.id, reminder_id)
