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


def _to_float(val: Any) -> Optional[float]:
    if val is None or isinstance(val, bool):
        return None
    try:
        return float(val)
    except (TypeError, ValueError):
        return None


def compute_soil_analysis(
    ph: Any = None,
    n: Any = None,
    p: Any = None,
    k: Any = None,
    oc: Any = None,
    ai_summary: Optional[str] = None,
    recommendations: Optional[list[str]] = None,
) -> Dict[str, Any]:
    """Compute Indian Soil Health Card status, nutrient percentages, and recommendations."""
    ph_val = _to_float(ph)
    n_val = _to_float(n)
    p_val = _to_float(p)
    k_val = _to_float(k)
    oc_val = _to_float(oc)

    nutrients: Dict[str, Dict[str, Any]] = {}
    auto_recs: list[str] = []

    if ph_val is not None:
        if ph_val < 5.5:
            ph_status = "Acidic"
            auto_recs.append("Apply agricultural lime to raise acidic soil pH closer to 6.5.")
        elif ph_val < 6.0:
            ph_status = "Slightly Acidic"
        elif ph_val <= 7.5:
            ph_status = "Optimal"
        elif ph_val <= 8.5:
            ph_status = "Slightly Alkaline"
        else:
            ph_status = "Alkaline"
            auto_recs.append("Apply gypsum and organic compost to reduce high soil alkalinity.")
        # Distance from ideal pH 6.75 mapped to 0-100%
        ph_score = max(0, min(100, round(100 - abs(ph_val - 6.75) * 28)))
        nutrients["ph"] = {"value": round(ph_val, 2), "unit": "pH", "status": ph_status, "percent": ph_score}

    def _rate_macro(name: str, val: Optional[float], low: float, high: float, optimal_ref: float, unit: str, tip: str) -> None:
        if val is None:
            return
        if val < low:
            rating = "Low"
            auto_recs.append(tip)
        elif val <= high:
            rating = "Optimal"
        else:
            rating = "High"
        pct = max(0, min(100, round((val / optimal_ref) * 100)))
        nutrients[name] = {"value": round(val, 2), "unit": unit, "status": rating, "percent": pct}

    _rate_macro("n", n_val, 280.0, 560.0, 420.0, "kg/ha", "Nitrogen is low; split-apply urea/neem-coated urea or bio-fertilizer.")
    _rate_macro("p", p_val, 10.0, 25.0, 20.0, "kg/ha", "Phosphorus is low; incorporate DAP or SSP near the root zone at sowing.")
    _rate_macro("k", k_val, 108.0, 280.0, 220.0, "kg/ha", "Potassium is low; supplement with MOP (Muriate of Potash) during basal dose.")
    _rate_macro("oc", oc_val, 0.50, 0.75, 0.75, "%", "Organic Carbon is low; add FYM, vermicompost, or green manure before sowing.")

    npk_total = (n_val or 0.0) + (p_val or 0.0) + (k_val or 0.0)
    npk_share: Optional[Dict[str, float]] = None
    if npk_total > 0 and n_val is not None and p_val is not None and k_val is not None:
        npk_share = {
            "n_pct": round((n_val / npk_total) * 100, 1),
            "p_pct": round((p_val / npk_total) * 100, 1),
            "k_pct": round((k_val / npk_total) * 100, 1),
        }

    recs = [r for r in (recommendations or []) if isinstance(r, str) and r.strip()]
    for tip in auto_recs:
        if tip not in recs:
            recs.append(tip)

    summary = (ai_summary or "").strip()
    if not summary and nutrients:
        parts = [f"{k_name.upper()}: {info['status']}" for k_name, info in nutrients.items()]
        summary = "Soil status — " + ", ".join(parts) + "."

    return {
        "nutrients": nutrients,
        "npk_share_percent": npk_share,
        "summary": summary or None,
        "recommendations": recs[:4],
    }


class GeminiDiseaseService:
    MODEL_NAME = "models/gemini-3.5-flash-lite"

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
        """Strictly verify whether the upload is a soil report and extract/analyze pH, N, P, K, and OC."""
        client = _get_client()
        prompt = """
Inspect this image or PDF carefully.
First determine whether it is GENUINELY an agricultural Soil Health Card, soil laboratory test report, or soil nutrient analysis document.
Set "is_soil_report" to false if it is a selfie, person, animal, random object, crop leaf, landscape, chat/app screenshot, invoice/receipt, blurred unreadable photo, or any document that is NOT a soil test report.

Respond ONLY with valid JSON in this exact shape (use null for any value not clearly visible):
{
  "is_soil_report": false,
  "reason": "",
  "extracted": false,
  "ph": null,
  "n": null,
  "p": null,
  "k": null,
  "oc": null,
  "soil_type": null,
  "tested_on": null,
  "analysis_summary": "",
  "recommendations": [""],
  "notes": ""
}
Rules:
- is_soil_report: boolean (ONLY true if this is clearly an authentic soil test report or Soil Health Card; otherwise false)
- reason: short farmer-friendly explanation if is_soil_report is false
- extracted: true only if is_soil_report is true and at least one value or soil parameter was read
- ph: float (0-14)
- n, p, k: numeric kg/ha values if present (if reported in %, ppm, or mg/kg, convert if standard or still extract the visible numeric value)
- oc: Organic Carbon percentage (%) as float
- soil_type: one of Black, Alluvial, Red, Loamy, Clayey, Sandy if clearly stated, else null
- tested_on: YYYY-MM-DD string if visible, else null
- analysis_summary: 1-2 sentences analyzing the soil pH, N, P, K, and OC levels/percentages when is_soil_report is true
- recommendations: 2-3 concise practical soil/fertilizer improvement tips based on the report
- Never guess illegible numbers; return null for unclear values so the farmer can confirm and edit.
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
        except HTTPException:
            raise
        except Exception as exc:
            logger.warning("Gemini soil report extraction failed: %s", exc)
            raise HTTPException(
                status_code=status.HTTP_502_BAD_GATEWAY,
                detail="AI could not analyze this file right now. Please upload a clear soil report image or PDF and try again.",
            ) from exc

        is_report = parsed.get("is_soil_report") is True
        parsed["is_soil_report"] = is_report
        parsed["ai_available"] = True
        if is_report:
            parsed["analysis"] = compute_soil_analysis(
                ph=parsed.get("ph"),
                n=parsed.get("n"),
                p=parsed.get("p"),
                k=parsed.get("k"),
                oc=parsed.get("oc"),
                ai_summary=parsed.get("analysis_summary"),
                recommendations=parsed.get("recommendations"),
            )
        return parsed
