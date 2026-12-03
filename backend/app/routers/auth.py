import hashlib
import hmac
import logging
import re
import secrets
import time
from collections import defaultdict, deque
from typing import Deque, Dict, Optional

import httpx
from fastapi import APIRouter, Depends, HTTPException, Request, status
from pydantic import BaseModel, EmailStr, Field

from app.core.config import settings
from app.database.supabase import admin_supabase, auth_supabase
from app.dependencies.auth import get_current_user
from app.schemas.auth import LoginRequest, SignupRequest
from app.services.auth_service import (
    is_local_dev_auth_mode,
    issue_dev_session,
    refresh_dev_session,
    sign_in,
    sign_up,
)
from app.services.profile_service import ProfileService

logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/auth",
    tags=["Authentication"],
)

# ---------------------------------------------------------------------------
# In-memory rate limiters and short-lived OTP store (used for Twilio / MSG91 / dev)
# ---------------------------------------------------------------------------
_PHONE_OTP_REQUESTS: Dict[str, Deque[float]] = defaultdict(deque)
_IP_OTP_REQUESTS: Dict[str, Deque[float]] = defaultdict(deque)
_OTP_RECORDS: Dict[str, dict] = {}

OTP_TTL_SECONDS = 300
MAX_OTP_REQUESTS_PER_PHONE = 5
MAX_OTP_REQUESTS_PER_IP = 15
RATE_WINDOW_SECONDS = 600
MAX_VERIFY_ATTEMPTS = 5


class OTPRequest(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)


class OTPVerifyRequest(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)
    otp: str = Field(..., min_length=4, max_length=8)
    name: Optional[str] = Field(default=None, max_length=100)


class EmailOTPRequest(BaseModel):
    email: EmailStr


class EmailOTPVerifyRequest(BaseModel):
    email: EmailStr
    otp: str = Field(..., min_length=6, max_length=8)
    name: Optional[str] = Field(default=None, max_length=100)


class RefreshTokenRequest(BaseModel):
    refresh_token: str = Field(..., min_length=10)


def _normalize_phone(raw_phone: str) -> str:
    digits = re.sub(r"[^\d+]", "", raw_phone.strip())
    if digits.startswith("+"):
        if len(digits) < 11:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid phone number format.",
            )
        return digits
    if len(digits) == 10:
        return f"+91{digits}"
    if len(digits) == 12 and digits.startswith("91"):
        return f"+{digits}"
    raise HTTPException(
        status_code=status.HTTP_400_BAD_REQUEST,
        detail="Enter a valid 10-digit Indian mobile number or E.164 phone number.",
    )


def _enforce_rate_limit(bucket: Dict[str, Deque[float]], key: str, limit: int, label: str) -> None:
    now = time.monotonic()
    q = bucket[key]
    while q and now - q[0] > RATE_WINDOW_SECONDS:
        q.popleft()
    if len(q) >= limit:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail=f"Too many OTP requests for this {label}. Please wait 10 minutes.",
        )
    q.append(now)


def _hash_otp(phone: str, otp: str) -> str:
    secret = (settings.SUPABASE_SERVICE_ROLE_KEY or "beej2bazaar-otp-salt").encode("utf-8")
    return hmac.new(secret, f"{phone}:{otp}".encode("utf-8"), hashlib.sha256).hexdigest()


def _dev_otp_enabled() -> bool:
    return bool(settings.ALLOW_DEV_OTP and settings.ENVIRONMENT.lower() != "production")


def _send_twilio_sms(phone: str, otp: str) -> None:
    if not (settings.TWILIO_ACCOUNT_SID and settings.TWILIO_AUTH_TOKEN and settings.TWILIO_FROM_NUMBER):
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Twilio SMS credentials are not configured.",
        )
    url = f"https://api.twilio.com/2010-04-01/Accounts/{settings.TWILIO_ACCOUNT_SID}/Messages.json"
    resp = httpx.post(
        url,
        data={
            "To": phone,
            "From": settings.TWILIO_FROM_NUMBER,
            "Body": f"Your Agrinex login OTP is {otp}. Valid for 5 minutes. Do not share it.",
        },
        auth=(settings.TWILIO_ACCOUNT_SID, settings.TWILIO_AUTH_TOKEN),
        timeout=10.0,
    )
    if resp.status_code >= 400:
        logger.error("Twilio SMS failed with status %s", resp.status_code)
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail="Failed to deliver OTP SMS.",
        )


def _send_msg91_sms(phone: str, otp: str) -> None:
    if not (settings.MSG91_AUTH_KEY and settings.MSG91_TEMPLATE_ID):
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="MSG91 SMS credentials are not configured.",
        )
    resp = httpx.post(
        "https://control.msg91.com/api/v5/otp",
        params={
            "template_id": settings.MSG91_TEMPLATE_ID,
            "mobile": phone.lstrip("+"),
            "otp": otp,
        },
        headers={"authkey": settings.MSG91_AUTH_KEY},
        timeout=10.0,
    )
    if resp.status_code >= 400:
        logger.error("MSG91 SMS failed with status %s", resp.status_code)
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail="Failed to deliver OTP SMS.",
        )


def _issue_session_for_verified_phone(phone: str, name: Optional[str]) -> dict:
    """
    Create or retrieve a Supabase user by phone (never accepting client roles)
    and issue a real Supabase session using a random ephemeral password or phone auth.
    """
    if is_local_dev_auth_mode():
        return issue_dev_session(phone, name)

    clean_phone = re.sub(r"\D", "", phone)
    synthetic_email = f"phone_{clean_phone}@users.beej2bazaar.local"
    random_password = secrets.token_urlsafe(32)

    # Look up existing user by email/phone through Supabase Admin API
    existing_user = None
    try:
        users_page = admin_supabase.auth.admin.list_users()
        for u in users_page:
            if getattr(u, "phone", None) == phone or getattr(u, "email", None) == synthetic_email:
                existing_user = u
                break
    except Exception:
        existing_user = None

    if existing_user is None:
        created = admin_supabase.auth.admin.create_user({
            "email": synthetic_email,
            "phone": phone,
            "password": random_password,
            "email_confirm": True,
            "phone_confirm": True,
            "user_metadata": {
                "role": "farmer",
                "name": (name or "Farmer").strip(),
            },
        })
        user_obj = created.user
        # Update password only to sign in for this session issuance
        admin_supabase.auth.admin.update_user_by_id(user_obj.id, {"password": random_password})
    else:
        admin_supabase.auth.admin.update_user_by_id(
            existing_user.id,
            {"password": random_password},
        )
        synthetic_email = existing_user.email or synthetic_email

    session = sign_in(synthetic_email, random_password)
    return _format_auth_response(session, phone=phone, name=name)


def _format_auth_response(session, phone: str, name: Optional[str] = None) -> dict:
    profile = ProfileService.get_or_create_profile(session.user)
    update_data = {}
    if not profile.get("phone") and phone:
        update_data["phone"] = phone
    if not profile.get("full_name") and name:
        update_data["full_name"] = name.strip()

    if update_data:
        try:
            ProfileService.update_profile(session.user.id, update_data)
            profile = ProfileService.get_or_create_profile(session.user)
        except Exception:
            pass

    server_role = (session.user.user_metadata or {}).get("role") or "farmer"
    return {
        "access_token": session.session.access_token,
        "refresh_token": session.session.refresh_token,
        "expires_at": getattr(session.session, "expires_at", None),
        "user": {
            "id": session.user.id,
            "email": session.user.email,
            "phone": profile.get("phone") or phone,
            "name": profile.get("full_name") or (session.user.user_metadata or {}).get("name") or "",
            "role": server_role,
            "is_profile_complete": bool(profile.get("onboarding_completed")),
        },
    }


@router.post("/otp/request")
async def otp_request(data: OTPRequest, request: Request):
    phone = _normalize_phone(data.phone)
    client_ip = request.client.host if request.client else "unknown"

    _enforce_rate_limit(_PHONE_OTP_REQUESTS, phone, MAX_OTP_REQUESTS_PER_PHONE, "phone number")
    _enforce_rate_limit(_IP_OTP_REQUESTS, client_ip, MAX_OTP_REQUESTS_PER_IP, "IP address")

    provider = settings.SMS_PROVIDER.lower().strip()

    if provider in ("twilio", "msg91"):
        otp = f"{secrets.randbelow(900000) + 100000}"
        _OTP_RECORDS[phone] = {
            "hash": _hash_otp(phone, otp),
            "expires_at": time.monotonic() + OTP_TTL_SECONDS,
            "attempts": 0,
        }
        if provider == "twilio":
            _send_twilio_sms(phone, otp)
        else:
            _send_msg91_sms(phone, otp)
        return {"message": "OTP sent via SMS", "provider": provider, "expires_in_seconds": OTP_TTL_SECONDS}

    # Default: Supabase Phone Auth (or gated local-dev OTP when Supabase is not configured)
    if is_local_dev_auth_mode():
        _OTP_RECORDS[phone] = {
            "hash": _hash_otp(phone, settings.DEV_OTP_CODE),
            "expires_at": time.monotonic() + OTP_TTL_SECONDS,
            "attempts": 0,
        }
        return {
            "message": "Development OTP generated (ALLOW_DEV_OTP=true)",
            "provider": "dev",
            "expires_in_seconds": OTP_TTL_SECONDS,
        }

    try:
        auth_supabase.auth.sign_in_with_otp({"phone": phone})
        return {"message": "OTP sent via SMS", "provider": "supabase", "expires_in_seconds": OTP_TTL_SECONDS}
    except Exception as exc:
        if _dev_otp_enabled():
            logger.warning("Supabase SMS unavailable; dev OTP mode active for local development.")
            _OTP_RECORDS[phone] = {
                "hash": _hash_otp(phone, settings.DEV_OTP_CODE),
                "expires_at": time.monotonic() + OTP_TTL_SECONDS,
                "attempts": 0,
            }
            return {
                "message": "Development OTP generated (ALLOW_DEV_OTP=true)",
                "provider": "dev",
                "expires_in_seconds": OTP_TTL_SECONDS,
            }
        logger.error("Failed to send OTP via Supabase: %s", exc)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="SMS OTP service is unavailable. Configure Supabase Phone Auth, Twilio, or MSG91.",
        )


@router.post("/otp/verify")
async def otp_verify(data: OTPVerifyRequest):
    phone = _normalize_phone(data.phone)
    otp = data.otp.strip()
    provider = settings.SMS_PROVIDER.lower().strip()

    # Check locally tracked OTP (Twilio / MSG91 / gated dev mode)
    record = _OTP_RECORDS.get(phone)
    if provider in ("twilio", "msg91") or record is not None:
        if not record:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="No active OTP request for this number.")
        if time.monotonic() > record["expires_at"]:
            _OTP_RECORDS.pop(phone, None)
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="OTP expired. Request a new one.")
        record["attempts"] += 1
        if record["attempts"] > MAX_VERIFY_ATTEMPTS:
            _OTP_RECORDS.pop(phone, None)
            raise HTTPException(status_code=status.HTTP_429_TOO_MANY_REQUESTS, detail="Too many failed OTP attempts.")

        expected_hash = _hash_otp(phone, otp)
        if not hmac.compare_digest(record["hash"], expected_hash):
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid OTP.")

        _OTP_RECORDS.pop(phone, None)
        return _issue_session_for_verified_phone(phone, data.name)

    # Supabase Phone Auth verification
    try:
        session = auth_supabase.auth.verify_otp({
            "phone": phone,
            "token": otp,
            "type": "sms",
        })
        if not session or not getattr(session, "session", None):
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired OTP.")
        return _format_auth_response(session, phone=phone, name=data.name)
    except HTTPException:
        raise
    except Exception as exc:
        logger.warning("Supabase verify_otp failed: %s", exc)
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired OTP.")


@router.post("/email-otp/request")
async def email_otp_request(data: EmailOTPRequest, request: Request):
    email = data.email.strip().lower()
    client_ip = request.client.host if request.client else "unknown"

    _enforce_rate_limit(_PHONE_OTP_REQUESTS, email, MAX_OTP_REQUESTS_PER_PHONE, "email address")
    _enforce_rate_limit(_IP_OTP_REQUESTS, client_ip, MAX_OTP_REQUESTS_PER_IP, "IP address")

    try:
        auth_supabase.auth.sign_in_with_otp({
            "email": email,
            "options": {"should_create_user": True},
        })
        return {"message": "OTP sent to your email address.", "provider": "supabase"}
    except Exception as exc:
        logger.warning("Failed to send Email OTP via Supabase: %s", exc)
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Could not send email OTP. Please check the email address and try again.",
        )


@router.post("/email-otp/verify")
async def email_otp_verify(data: EmailOTPVerifyRequest):
    email = data.email.strip().lower()
    otp = data.otp.strip()

    try:
        session = auth_supabase.auth.verify_otp({
            "email": email,
            "token": otp,
            "type": "email",
        })
        if not session or not getattr(session, "session", None):
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired OTP.")
        return _format_auth_response(session, phone="", name=data.name)
    except HTTPException:
        raise
    except Exception as exc:
        logger.warning("Supabase email verify_otp failed: %s", exc)
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired OTP.")


@router.post("/refresh")
async def refresh_token(data: RefreshTokenRequest):
    if is_local_dev_auth_mode():
        refreshed = refresh_dev_session(data.refresh_token)
        if refreshed:
            return refreshed
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired refresh token",
        )
    try:
        session = auth_supabase.auth.refresh_session(data.refresh_token)
        return {
            "access_token": session.session.access_token,
            "refresh_token": session.session.refresh_token,
            "expires_at": getattr(session.session, "expires_at", None),
        }
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired refresh token",
        )


@router.post("/login")
async def login(data: LoginRequest):
    response = sign_in(data.email, data.password)
    return {
        "access_token": response.session.access_token,
        "refresh_token": response.session.refresh_token,
        "expires_at": response.session.expires_at,
    }


@router.get("/me")
async def me(current_user=Depends(get_current_user)):
    if is_local_dev_auth_mode():
        return {
            "id": current_user.id,
            "email": current_user.email,
            "phone": getattr(current_user, "phone", "") or "",
            "name": (current_user.user_metadata or {}).get("name") or "Farmer",
            "role": (current_user.user_metadata or {}).get("role") or "farmer",
            "is_profile_complete": True,
        }
    profile = ProfileService.get_or_create_profile(current_user)
    return {
        "id": current_user.id,
        "email": current_user.email,
        "phone": profile.get("phone") or "",
        "name": profile.get("full_name") or (current_user.user_metadata or {}).get("name") or "",
        "role": (current_user.user_metadata or {}).get("role") or "farmer",
        "is_profile_complete": bool(profile.get("onboarding_completed")),
    }


@router.post("/signup")
def signup(data: SignupRequest):
    response = sign_up(data.email, data.password)
    return {
        "message": "Signup successful. Check your email to confirm your account.",
        "user_id": response.user.id if response.user else None,
    }


@router.delete("/account")
async def delete_account(current_user=Depends(get_current_user)):
    """Delete the authenticated user's farm records and auth account (app store requirement)."""
    user_id = current_user.id
    tables_by_user = [
        ("device_tokens", "user_id"),
        ("expenses", "user_id"),
        ("income_entries", "user_id"),
        ("labour_entries", "user_id"),
        ("irrigation_logs", "user_id"),
        ("water_budgets", "user_id"),
        ("alert_preferences", "user_id"),
        ("alerts", "user_id"),
        ("farms", "user_id"),
        ("disease_alert_notifications", "user_id"),
        ("disease_reports", "reported_by"),
        ("profiles", "id"),
    ]
    for table_name, col in tables_by_user:
        try:
            admin_supabase.table(table_name).delete().eq(col, user_id).execute()
        except Exception as exc:
            logger.debug("Cleanup skipped/failed for %s: %s", table_name, exc)

    try:
        admin_supabase.auth.admin.delete_user(user_id)
    except Exception as exc:
        logger.error("Failed to delete auth user %s: %s", user_id, exc)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to complete account deletion.",
        )
    return {"message": "Account and personal farm data deleted."}
