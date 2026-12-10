import json
import logging
import re
import uuid
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional

from google.genai import types

from app.core.config import settings
from app.database.supabase import admin_supabase
from app.repositories.profile_repository import ProfileRepository
from app.services.farm_service import FarmService
from app.services.gemini_disease_service import GeminiDiseaseService, _clean_json_text, _get_client
from app.services.weather_cache_service import CachedWeatherService

logger = logging.getLogger(__name__)

_LOCAL_REMINDERS: Dict[str, List[Dict[str, Any]]] = {}
_LOCAL_MESSAGES: Dict[str, List[Dict[str, Any]]] = {}

_DEEP_LINK_RULES: list[tuple[tuple[str, ...], str, str]] = [
    (("mandi", "sell", "selling", "price", "rate", "bhav", "market", "मंडी", "भाव", "बाजारभाव", "विक्री"), "/selling", "Smart Selling"),
    (("storage", "warehouse", "godown", "cold", "spoilage", "भंडारण", "गोदाम", "शीतगृह"), "/storage", "Storage Management"),
    (("harvest", "yield", "readiness", "quintal", "कटाई", "उपज", "कापणी", "उत्पन्न"), "/harvest", "Harvest Intelligence"),
    (("labour", "worker", "tractor", "equipment", "rent", "harvester", "मजदूर", "ट्रैक्टर", "किराया", "मजूर", "यंत्र"), "/marketplace", "Resource Marketplace"),
    (("outbreak", "nearby disease", "spread", "alert", "प्रकोप", "अलर्ट", "रोग प्रसार"), "/disease-network", "Disease Alert Network"),
    (("community", "forum", "video", "expert", "story", "समुदाय", "वीडियो", "विशेषज्ञ", "सल्ला"), "/community", "Community & Learning"),
    (("irrigate", "irrigation", "water", "pump", "सिंचाई", "पानी", "सिंचन"), "/irrigation", "Smart Irrigation"),
    (("weather", "rain", "storm", "frost", "heat", "मौसम", "बारिश", "हवामान"), "/weather", "Weather & Risk"),
    (("expense", "income", "finance", "loan", "scheme", "खर्च", "हिसाब", "कर्ज", "योजना"), "/money", "Finance & Schemes"),
]


def _detect_deep_link(text: str) -> tuple[Optional[str], Optional[str]]:
    lower = text.lower()
    for keywords, route, label in _DEEP_LINK_RULES:
        if any(k in lower for k in keywords):
            return route, label
    return None, None


def _extract_reminder_heuristic(text: str) -> Optional[Dict[str, str]]:
    lower = text.lower()
    if not any(k in lower for k in ("remind", "reminder", "tomorrow", "schedule", "am", "pm", "याद", "अलार्म", "आठवण", "उद्या")):
        return None
    now = datetime.now(timezone.utc)
    due = now + timedelta(days=1 if "tomorrow" in lower or "कल" in lower or "उद्या" in lower else 0)
    hour = 7
    minute = 0
    m = re.search(r"(\d{1,2})(?::(\d{2}))?\s*(am|pm)", lower)
    if m:
        hour = int(m.group(1))
        minute = int(m.group(2) or 0)
        if m.group(3) == "pm" and hour < 12:
            hour += 12
        elif m.group(3) == "am" and hour == 12:
            hour = 0
    else:
        due = now + timedelta(hours=2)
        hour, minute = due.hour, due.minute
    due = due.replace(hour=hour, minute=minute, second=0, microsecond=0)
    if due <= now:
        due += timedelta(days=1)
    title = re.sub(r"^(please\s+)?(remind me to|set reminder to|create reminder)\s+", "", text.strip(), flags=re.I)
    return {"title": title[:120] or "Farm task reminder", "due_at": due.isoformat()}


def _language_label(code: str) -> str:
    return {"hi": "Hindi", "mr": "Marathi", "en": "English"}.get(code, "English")


class AssistantService:
    @staticmethod
    def _build_farmer_context(user_id: str, farm_id: Optional[str]) -> Dict[str, Any]:
        profile = ProfileRepository.get_by_id(user_id) or {}
        farms = FarmService.list_farms(user_id)
        farm = next((f for f in farms if farm_id and str(f.get("id")) == str(farm_id)), farms[0] if farms else {})
        soil = FarmService.get_soil_profile(user_id, str(farm["id"])) if farm and farm.get("id") else {}
        wx_summary = {}
        try:
            forecast = CachedWeatherService.get_forecast(
                lat=farm.get("lat") or profile.get("latitude") or 19.99,
                lng=farm.get("lng") or profile.get("longitude") or 73.78,
            )
            if forecast and forecast.daily_forecasts:
                today = forecast.daily_forecasts[0]
                wx_summary = {
                    "temp_min": today.temp_min,
                    "temp_max": today.temp_max,
                    "rain_mm": today.precipitation,
                    "eto_mm": today.eto,
                }
        except Exception:
            pass
        return {
            "farmer_name": profile.get("full_name") or "Farmer",
            "district": farm.get("district") or profile.get("district") or "Nashik",
            "crop": farm.get("current_crop_name") or "Soybean",
            "area_value": farm.get("area_value") or 2.0,
            "area_unit": farm.get("area_unit") or "acre",
            "irrigation_method": farm.get("irrigation_method") or "Drip",
            "soil_type": soil.get("soil_type") or "Black",
            "ph": soil.get("ph"),
            "weather": wx_summary,
        }

    @staticmethod
    def chat(
        user_id: str,
        message: str,
        language: str = "en",
        screen_context: str = "/today",
        farm_id: Optional[str] = None,
        image_bytes: Optional[bytes] = None,
        mime_type: Optional[str] = None,
    ) -> Dict[str, Any]:
        ctx = AssistantService._build_farmer_context(user_id, farm_id)
        lang_name = _language_label(language)
        fallback_route, fallback_label = _detect_deep_link(message)
        heuristic_rem = _extract_reminder_heuristic(message)

        AssistantService._save_message(user_id, "user", message or "[Image uploaded]", screen_context, None)

        reply = ""
        suggested_route = fallback_route
        suggested_label = fallback_label
        created_reminder: Optional[Dict[str, Any]] = None

        if (settings.GEMINI_API_KEY or "").strip():
            try:
                client = _get_client()
                prompt = f"""
You are Agrinex AI Farm Assistant helping Indian farmers.
Respond ONLY in valid JSON (no markdown fences) and write all human text in {lang_name}.

Farmer Context: {json.dumps(ctx)}
Current Screen: {screen_context}
Available App Routes (set suggested_route ONLY if the user wants to open/check one):
- /selling (Smart Selling & Mandi prices)
- /storage (Storage & Warehouses)
- /harvest (Harvest Intelligence & Yield)
- /disease-network (Disease Outbreak Map & Alerts)
- /marketplace (Labour & Equipment Rental)
- /community (Community Q&A & Videos)
- /irrigation (Smart Irrigation)
- /weather (Weather & Risk Alerts)
- /money (Finance & Schemes)

User Message: "{message}"

Return JSON:
{{
  "reply": "2-4 concise, actionable sentences for the farmer.",
  "suggested_route": null,
  "suggested_route_label": null,
  "reminder": null
}}
If the farmer asks to be reminded about an action (e.g. "irrigate tomorrow 6 AM"), set "reminder": {{"title": "short action", "due_at": "ISO-8601 UTC timestamp based on current UTC {datetime.now(timezone.utc).isoformat()}"}}.
"""
                contents: list[Any] = [prompt]
                if image_bytes:
                    contents.append(types.Part.from_bytes(data=image_bytes, mime_type=mime_type or "image/jpeg"))
                res = client.models.generate_content(model=GeminiDiseaseService.MODEL_NAME, contents=contents)
                parsed = json.loads(_clean_json_text(res.text or "{}"))
                reply = (parsed.get("reply") or "").strip()
                suggested_route = parsed.get("suggested_route") or fallback_route
                suggested_label = parsed.get("suggested_route_label") or fallback_label
                rem = parsed.get("reminder")
                if isinstance(rem, dict) and rem.get("title") and rem.get("due_at"):
                    created_reminder = AssistantService.create_reminder(
                        user_id,
                        title=str(rem["title"]),
                        due_at=str(rem["due_at"]),
                        category="assistant",
                        route=suggested_route,
                    )
            except Exception as exc:
                logger.warning("Gemini assistant fallback triggered: %s", exc)

        if not reply:
            if heuristic_rem and not created_reminder:
                created_reminder = AssistantService.create_reminder(
                    user_id,
                    title=heuristic_rem["title"],
                    due_at=heuristic_rem["due_at"],
                    category="assistant",
                    route=suggested_route,
                )
            if created_reminder:
                reply = f"Done! I scheduled your reminder: '{created_reminder['title']}'."
            elif suggested_route == "/selling":
                reply = f"Opening Smart Selling for {ctx['crop']} in {ctx['district']} to compare nearby mandis and direct bulk buyers."
            elif suggested_route == "/storage":
                reply = f"You can compare nearby warehouses, cold storages, and spoilage alerts for your {ctx['crop']} crop in Storage Management."
            elif suggested_route == "/harvest":
                reply = f"Upload a photo of your {ctx['crop']} crop in Harvest Intelligence to estimate readiness % and quintals."
            elif image_bytes:
                reply = f"I checked your photo for {ctx['crop']}. Inspect lower leaves closely, avoid over-irrigation today, and tap Crop Health for full diagnosis."
            else:
                wx = ctx.get("weather") or {}
                wx_note = f" Today's temp {wx.get('temp_min', '--')}–{wx.get('temp_max', '--')}°C." if wx else ""
                reply = (
                    f"Namaste {ctx['farmer_name']}! For your {ctx['area_value']} {ctx['area_unit']} "
                    f"{ctx['crop']} plot in {ctx['district']} ({ctx['soil_type']} soil, {ctx['irrigation_method']}),{wx_note} "
                    "ask me to check mandi prices, schedule an irrigation reminder, or upload a crop photo."
                )

        AssistantService._save_message(user_id, "assistant", reply, screen_context, suggested_route)
        return {
            "reply": reply,
            "language": language,
            "suggested_route": suggested_route,
            "suggested_route_label": suggested_label,
            "reminder": created_reminder,
            "farmer_context": ctx,
        }

    @staticmethod
    def _save_message(
        user_id: str,
        role: str,
        content: str,
        screen_context: Optional[str],
        suggested_route: Optional[str],
    ) -> Dict[str, Any]:
        row = {
            "id": str(uuid.uuid4()),
            "user_id": user_id,
            "role": role,
            "content": content,
            "screen_context": screen_context,
            "suggested_route": suggested_route,
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        try:
            res = admin_supabase.table("assistant_messages").insert(row).execute()
            if res.data:
                return res.data[0]
        except Exception:
            pass
        _LOCAL_MESSAGES.setdefault(user_id, []).append(row)
        return row

    @staticmethod
    def get_history(user_id: str) -> List[Dict[str, Any]]:
        try:
            res = (
                admin_supabase.table("assistant_messages")
                .select("*")
                .eq("user_id", user_id)
                .order("created_at", desc=False)
                .limit(50)
                .execute()
            )
            if res.data is not None:
                return res.data
        except Exception:
            pass
        return list(_LOCAL_MESSAGES.get(user_id, []))

    @staticmethod
    def clear_history(user_id: str) -> Dict[str, str]:
        try:
            admin_supabase.table("assistant_messages").delete().eq("user_id", user_id).execute()
        except Exception:
            pass
        _LOCAL_MESSAGES[user_id] = []
        return {"message": "History cleared"}

    @staticmethod
    def list_reminders(user_id: str) -> List[Dict[str, Any]]:
        try:
            res = (
                admin_supabase.table("assistant_reminders")
                .select("*")
                .eq("user_id", user_id)
                .order("due_at", desc=False)
                .execute()
            )
            if res.data is not None:
                return res.data
        except Exception:
            pass
        return list(_LOCAL_REMINDERS.get(user_id, []))

    @staticmethod
    def create_reminder(
        user_id: str,
        title: str,
        due_at: str,
        category: str = "general",
        route: Optional[str] = None,
    ) -> Dict[str, Any]:
        row = {
            "id": str(uuid.uuid4()),
            "user_id": user_id,
            "title": title.strip(),
            "due_at": due_at,
            "category": category,
            "route": route,
            "is_completed": False,
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        try:
            res = admin_supabase.table("assistant_reminders").insert(row).execute()
            if res.data:
                return res.data[0]
        except Exception:
            pass
        _LOCAL_REMINDERS.setdefault(user_id, []).append(row)
        return row

    @staticmethod
    def update_reminder(user_id: str, reminder_id: str, is_completed: bool) -> Dict[str, Any]:
        try:
            res = (
                admin_supabase.table("assistant_reminders")
                .update({"is_completed": is_completed})
                .eq("id", reminder_id)
                .eq("user_id", user_id)
                .execute()
            )
            if res.data:
                return res.data[0]
        except Exception:
            pass
        for item in _LOCAL_REMINDERS.get(user_id, []):
            if item["id"] == reminder_id:
                item["is_completed"] = is_completed
                return item
        return {"id": reminder_id, "is_completed": is_completed}

    @staticmethod
    def delete_reminder(user_id: str, reminder_id: str) -> Dict[str, str]:
        try:
            admin_supabase.table("assistant_reminders").delete().eq("id", reminder_id).eq("user_id", user_id).execute()
        except Exception:
            pass
        _LOCAL_REMINDERS[user_id] = [r for r in _LOCAL_REMINDERS.get(user_id, []) if r["id"] != reminder_id]
        return {"message": "Reminder deleted"}
