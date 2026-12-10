import json
import logging
import uuid
from datetime import date, datetime, timedelta, timezone
from typing import Any, Dict, List, Optional

from google.genai import types

from app.core.config import settings
from app.database.supabase import admin_supabase
from app.services.farm_service import FarmService
from app.services.gemini_disease_service import GeminiDiseaseService, _clean_json_text, _get_client

logger = logging.getLogger(__name__)

_LOCAL_HARVESTS: Dict[str, List[Dict[str, Any]]] = {}

_CROP_DEFAULTS: Dict[str, tuple[int, float]] = {
    "wheat": (120, 18.0),
    "soybean": (105, 11.5),
    "chickpea": (110, 9.5),
    "onion": (120, 95.0),
    "tomato": (90, 120.0),
    "cotton": (155, 10.0),
    "maize": (100, 22.0),
    "rice": (125, 21.0),
}


class HarvestService:
    @staticmethod
    def predict(
        user_id: str,
        farm_id: Optional[str] = None,
        crop_name: Optional[str] = None,
        sowing_date_str: Optional[str] = None,
        area_acres: Optional[float] = None,
        image_bytes: Optional[bytes] = None,
        mime_type: Optional[str] = None,
    ) -> Dict[str, Any]:
        farms = FarmService.list_farms(user_id)
        farm = next((f for f in farms if farm_id and str(f.get("id")) == str(farm_id)), farms[0] if farms else {})
        resolved_crop = (crop_name or farm.get("current_crop_name") or "Soybean").strip()
        resolved_area = float(area_acres or farm.get("area_value") or 2.0)
        resolved_sowing = sowing_date_str or (str(farm.get("sowing_date")) if farm.get("sowing_date") else None)

        maturity_days, base_qtl_per_acre = _CROP_DEFAULTS.get(resolved_crop.lower(), (110, 14.0))
        today = date.today()
        sow_dt = today - timedelta(days=int(maturity_days * 0.72))
        if resolved_sowing:
            try:
                sow_dt = date.fromisoformat(resolved_sowing[:10])
            except ValueError:
                pass

        elapsed = max(1, (today - sow_dt).days)
        readiness = max(10, min(98, round((elapsed / maturity_days) * 100)))
        days_left = max(0, maturity_days - elapsed)
        expected_date = (today + timedelta(days=days_left)).isoformat()
        yield_per_acre = base_qtl_per_acre
        maturity_stage = "Grain Filling" if readiness < 80 else "Physiological Maturity"
        quality_notes = f"Based on {elapsed} days since sowing for {resolved_crop}."
        recs = [
            "Stop heavy nitrogen top-dressing once readiness passes 80%.",
            "Schedule dry-weather harvesting and keep tarpaulins ready.",
        ]

        if image_bytes and (settings.GEMINI_API_KEY or "").strip():
            try:
                client = _get_client()
                prompt = f"""
Analyze this crop photo for harvest readiness.
Crop: {resolved_crop}, Area: {resolved_area} acres, Sowing date: {sow_dt.isoformat()}, Today: {today.isoformat()}.
Respond ONLY with valid JSON:
{{
  "readiness_percent": 78,
  "days_to_harvest": 14,
  "estimated_yield_qtl_per_acre": {base_qtl_per_acre},
  "maturity_stage": "Pod/Grain Maturation",
  "quality_notes": "short crop canopy and pod/grain health observation",
  "recommendations": ["tip 1", "tip 2"]
}}
"""
                res = client.models.generate_content(
                    model=GeminiDiseaseService.MODEL_NAME,
                    contents=[prompt, types.Part.from_bytes(data=image_bytes, mime_type=mime_type or "image/jpeg")],
                )
                parsed = json.loads(_clean_json_text(res.text or "{}"))
                readiness = max(5, min(100, int(parsed.get("readiness_percent", readiness))))
                days_left = max(0, int(parsed.get("days_to_harvest", days_left)))
                expected_date = (today + timedelta(days=days_left)).isoformat()
                yield_per_acre = float(parsed.get("estimated_yield_qtl_per_acre") or base_qtl_per_acre)
                maturity_stage = str(parsed.get("maturity_stage") or maturity_stage)
                quality_notes = str(parsed.get("quality_notes") or quality_notes)
                if isinstance(parsed.get("recommendations"), list) and parsed["recommendations"]:
                    recs = [str(r) for r in parsed["recommendations"][:3]]
            except Exception as exc:
                logger.warning("Gemini harvest vision fallback: %s", exc)

        total_qtl = round(yield_per_acre * resolved_area, 1)
        record = {
            "id": str(uuid.uuid4()),
            "user_id": user_id,
            "farm_id": str(farm.get("id") or farm_id or ""),
            "crop_name": resolved_crop,
            "sowing_date": sow_dt.isoformat(),
            "area_acres": round(resolved_area, 2),
            "readiness_percent": readiness,
            "expected_harvest_date": expected_date,
            "days_to_harvest": days_left,
            "estimated_yield_qtl_per_acre": round(yield_per_acre, 1),
            "estimated_quantity_qtl": total_qtl,
            "maturity_stage": maturity_stage,
            "quality_notes": quality_notes,
            "recommendations": recs,
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        try:
            res = admin_supabase.table("harvest_predictions").insert(record).execute()
            if res.data:
                return res.data[0]
        except Exception:
            pass
        _LOCAL_HARVESTS.setdefault(user_id, []).insert(0, record)
        return record

    @staticmethod
    def get_history(user_id: str) -> List[Dict[str, Any]]:
        try:
            res = (
                admin_supabase.table("harvest_predictions")
                .select("*")
                .eq("user_id", user_id)
                .order("created_at", desc=True)
                .limit(20)
                .execute()
            )
            if res.data:
                return res.data
        except Exception:
            pass
        return list(_LOCAL_HARVESTS.get(user_id, []))
