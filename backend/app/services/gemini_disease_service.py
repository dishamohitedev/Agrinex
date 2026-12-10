import json
import logging
from typing import Any, Dict, Optional

from fastapi import HTTPException, status
from google import genai
from google.genai import types

from app.core.config import settings

logger = logging.getLogger(__name__)

_client: Optional[genai.Client] = None


def _get_client() -> genai.Client:
    """Lazily initialize the Gemini client so the API can boot without GEMINI_API_KEY."""
    global _client
    api_key = (settings.GEMINI_API_KEY or "").strip()
    if not api_key:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="AI vision service is not configured (GEMINI_API_KEY missing).",
        )
    if _client is None:
        _client = genai.Client(api_key=api_key)
    return _client


def _clean_json_text(text: str) -> str:
    cleaned = text.strip()
    if cleaned.startswith("```json"):
        cleaned = cleaned[len("```json"):].strip()
    elif cleaned.startswith("```"):
        cleaned = cleaned[len("```"):].strip()
    if cleaned.endswith("```"):
        cleaned = cleaned[:-3].strip()
    return cleaned


class GeminiDiseaseService:
    MODEL_NAME = "models/gemini-2.5-flash"

    @staticmethod
    def detect_disease(
        image_bytes: bytes,
        mime_type: str,
        crop_name: str,
        growth_stage: Optional[str],
        soil_type: str,
        irrigation: str,
        language: str,
        extra_images: Optional[list[tuple[bytes, str]]] = None,
    ) -> Dict[str, Any]:
        client = _get_client()

        prompt = f"""
You are an expert agricultural plant pathologist helping Indian farmers.

Analyze the uploaded crop photo(s) carefully.

Crop: {crop_name}
Growth Stage: {growth_stage or "Unknown"}
Soil Type: {soil_type}
Irrigation: {irrigation}

Respond ONLY with valid JSON. All human-readable text fields must be written in {language or "English"}.

Return EXACTLY this JSON schema:
{{
  "disease_name": "",
  "deficiency": null,
  "confidence": 0,
  "severity": "Low",
  "treatment_steps": [""],
  "recommendation": [""],
  "estimated_cost_inr": 0,
  "consult_expert": false
}}

Rules:
1. confidence must be an integer between 0 and 100. Never claim 100% certainty.
2. severity must be one of: "Low", "Medium", "High".
3. If the crop appears healthy, set disease_name = "Healthy" and deficiency = null.
4. If nutrient deficiency is visible (e.g. Nitrogen, Potassium, Zinc, Iron), set "deficiency" to its name, else null.
5. treatment_steps and recommendation must each contain 3-6 concise, practical bullet points.
6. Do NOT invent specific chemical brand names or unsafe pesticide dosages; state general cultural/IPM practices.
7. If confidence < 80, set consult_expert = true, else false.
8. Never use Markdown fences or text outside JSON.
"""

        contents: list[Any] = [
            prompt,
            types.Part.from_bytes(data=image_bytes, mime_type=mime_type or "image/jpeg"),
        ]
        if extra_images:
            for extra_bytes, extra_mime in extra_images[:2]:
                contents.append(
                    types.Part.from_bytes(
                        data=extra_bytes,
                        mime_type=extra_mime or "image/jpeg",
                    )
                )

        response = client.models.generate_content(
            model=GeminiDiseaseService.MODEL_NAME,
            contents=contents,
        )

        text = _clean_json_text(response.text or "{}")
        parsed = json.loads(text)
        confidence = int(parsed.get("confidence", 0))
        parsed["confidence"] = max(0, min(99, confidence))
        parsed["consult_expert"] = bool(parsed.get("consult_expert") or parsed["confidence"] < 80)
        return parsed

    @staticmethod
    def extract_soil_report(file_bytes: bytes, mime_type: str) -> Dict[str, Any]:
        """Verify whether the upload is a soil report and extract pH, N, P, K, and Organic Carbon."""
        api_key = (settings.GEMINI_API_KEY or "").strip()
        if not api_key:
            return {
                "extracted": False,
                "is_soil_report": None,
                "ai_available": False,
                "message": "Automatic soil report reading is unavailable (GEMINI_API_KEY not set). Please enter soil values manually.",
                "ph": None,
                "n": None,
                "p": None,
                "k": None,
                "oc": None,
                "soil_type": None,
                "tested_on": None,
            }

        client = _get_client()
        prompt = """
Inspect this image or PDF carefully.
First determine whether it is genuinely an agricultural Soil Health Card, soil lab report, or soil nutrient test document.
Set "is_soil_report" to false if it is a selfie, person, animal, random object, crop leaf, landscape, screenshot of an app, or any non-soil-report document.

Respond ONLY with valid JSON in this exact shape (use null for any field not clearly visible):
{
  "is_soil_report": true,
  "reason": "",
  "extracted": true,
  "ph": null,
  "n": null,
  "p": null,
  "k": null,
  "oc": null,
  "soil_type": null,
  "tested_on": null,
  "notes": ""
}
Rules:
- is_soil_report: boolean
- reason: short explanation if is_soil_report is false
- ph: float (0-14)
- n, p, k: numeric kg/ha values if present
- oc: organic carbon % float
- soil_type: one of Black, Alluvial, Red, Loamy, Clayey, Sandy if clearly stated, else null
- tested_on: YYYY-MM-DD string if visible, else null
- Never guess illegible numbers; return null so the farmer can confirm and edit.
"""
        try:
            response = client.models.generate_content(
                model=GeminiDiseaseService.MODEL_NAME,
                contents=[
                    prompt,
                    types.Part.from_bytes(
                        data=file_bytes,
                        mime_type=mime_type or "image/jpeg",
                    ),
                ],
            )
            parsed = json.loads(_clean_json_text(response.text or "{}"))
            parsed.setdefault("is_soil_report", True)
            parsed.setdefault("extracted", True)
            parsed["ai_available"] = True
            return parsed
        except Exception as exc:
            logger.warning("Gemini soil report extraction failed: %s", exc)
            return {
                "extracted": False,
                "is_soil_report": None,
                "ai_available": False,
                "message": "Could not read soil report automatically. Please enter soil values manually.",
                "ph": None,
                "n": None,
                "p": None,
                "k": None,
                "oc": None,
                "soil_type": None,
                "tested_on": None,
            }
