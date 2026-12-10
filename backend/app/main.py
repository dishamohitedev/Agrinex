from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.config import settings
from app.routers import (
    assistant,
    auth,
    community,
    crop,
    devices,
    disease,
    disease_alert,
    farms,
    finance,
    harvest,
    irrigation,
    marketplace,
    notification,
    onboarding,
    profile,
    schemes,
    selling,
    sowing,
    storage,
    today,
    weather_alerts,
)

app = FastAPI(
    title="Agrinex API",
    version="1.1.0",
    description="Backend API for Agrinex — the farmer-first agri-tech platform.",
)

# ---------------------------------------------------------------------------
# CORS — explicit origin allowlist (never wildcard in production)
# ---------------------------------------------------------------------------
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins_list(),
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "Accept"],
)

app.include_router(auth.router, prefix="/api")
app.include_router(profile.router, prefix="/api")
app.include_router(onboarding.router, prefix="/api")
app.include_router(farms.router, prefix="/api")
app.include_router(crop.router, prefix="/api")
app.include_router(sowing.router, prefix="/api")
app.include_router(irrigation.router, prefix="/api")
app.include_router(notification.router, prefix="/api")
app.include_router(weather_alerts.router, prefix="/api")
app.include_router(assistant.router, prefix="/api")
app.include_router(marketplace.router, prefix="/api")
app.include_router(harvest.router, prefix="/api")
app.include_router(storage.router, prefix="/api")
app.include_router(selling.router, prefix="/api")
app.include_router(disease.router, prefix="/api")
app.include_router(disease_alert.router, prefix="/api")
app.include_router(finance.router, prefix="/api")
app.include_router(schemes.router, prefix="/api")
app.include_router(today.router, prefix="/api")
app.include_router(devices.router, prefix="/api")
app.include_router(community.router, prefix="/api")


@app.get("/")
def root():
    return {
        "message": "Agrinex Backend Running",
        "version": "1.1.0",
    }


@app.get("/api/health", tags=["Health"])
def health_check():
    return {
        "status": "ok",
        "environment": settings.ENVIRONMENT,
        "gemini_configured": bool((settings.GEMINI_API_KEY or "").strip()),
        "supabase_configured": bool(settings.SUPABASE_URL.strip() and settings.SUPABASE_ANON_KEY.strip()),
    }
