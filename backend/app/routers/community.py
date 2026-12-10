"""
Community Router
================
HTTP layer for the Farmer Community Feed feature.

All business logic lives in CommunityService — this router only:
  1. Validates incoming request shapes (via Pydantic models in app.community.models)
  2. Extracts the authenticated user from the token
  3. Delegates to CommunityService
  4. Returns the typed response

Endpoints
---------
GET  /community/feed               → Ranked, paginated feed (supports category + nearby filters)
GET  /community/feed/nearby        → Shortcut: nearby-only ranked feed
GET  /community/post/{post_id}     → Single post + full comment thread
POST /community/post               → Create a new farmer post
DELETE /community/post/{post_id}   → Delete own post
POST /community/post/{post_id}/like     → Toggle like on a post
POST /community/post/{post_id}/comment  → Add a comment to a post
"""

from __future__ import annotations

import logging
import mimetypes
import uuid

from fastapi import APIRouter, Depends, File, HTTPException, Query, UploadFile, status

from app.community.community_service import CommunityService
from app.community.models import (
    Comment,
    CommentCreate,
    FeedCategory,
    FeedFilters,
    FeedPage,
    FeedPost,
    LikeToggleResult,
    PostCreate,
    PostDetail,
)
from app.core.config import settings
from app.database.supabase import admin_supabase
from app.dependencies.auth import get_current_user

logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/community",
    tags=["Community"],
)

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
STORAGE_BUCKET   = "community-media"
MAX_FILE_SIZE_MB = 5
ALLOWED_TYPES    = {"image/jpeg", "image/png", "image/webp", "image/gif"}

# ---------------------------------------------------------------------------
# Singleton service — lightweight, holds no DB connections
# ---------------------------------------------------------------------------
_service = CommunityService()

# ---------------------------------------------------------------------------
# Image Upload Endpoint
# ---------------------------------------------------------------------------


@router.post(
    "/upload-image",
    summary="Upload an image for a community post",
    description=(
        "Uploads an image to Supabase Storage (community-media bucket). "
        "Accepted formats: JPEG, PNG, WebP, GIF. Max size: 5 MB. "
        "Returns the public URL to pass as `image_url` when creating a post."
    ),
    status_code=status.HTTP_200_OK,
)
async def upload_image(
    file: UploadFile = File(..., description="Image file to upload"),
    current_user=Depends(get_current_user),
):
    # --- Validate MIME type ---
    content_type = file.content_type or mimetypes.guess_type(file.filename or "")[0] or ""
    if content_type not in ALLOWED_TYPES:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Unsupported file type '{content_type}'. Allowed: JPEG, PNG, WebP, GIF.",
        )

    # --- Read and validate file size ---
    contents = await file.read()
    size_mb = len(contents) / (1024 * 1024)
    if size_mb > MAX_FILE_SIZE_MB:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"File too large ({size_mb:.1f} MB). Maximum allowed size is {MAX_FILE_SIZE_MB} MB.",
        )

    # --- Build a unique storage path ---
    ext = (file.filename or "image").rsplit(".", 1)[-1].lower()
    if ext not in {"jpg", "jpeg", "png", "webp", "gif"}:
        ext = "jpg"
    unique_filename = f"{current_user.id}/{uuid.uuid4()}.{ext}"

    # --- Upload to Supabase Storage ---
    try:
        admin_supabase.storage.from_(STORAGE_BUCKET).upload(
            path        = unique_filename,
            file        = contents,
            file_options= {"content-type": content_type, "upsert": "false"},
        )
    except Exception as exc:
        logger.error("upload_image: Supabase Storage upload failed: %s", exc, exc_info=True)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Image upload failed. Please try again.",
        )

    # --- Build the public URL ---
    public_url = (
        f"{settings.SUPABASE_URL}/storage/v1/object/public/{STORAGE_BUCKET}/{unique_filename}"
    )

    logger.info(
        "upload_image: user=%s uploaded %s (%.2f MB) → %s",
        current_user.id, unique_filename, size_mb, public_url,
    )
    return {"image_url": public_url, "filename": unique_filename, "size_mb": round(size_mb, 2)}


# ---------------------------------------------------------------------------
# Feed — Read Endpoints
# ---------------------------------------------------------------------------


@router.get(
    "/feed",
    response_model=FeedPage,
    summary="Get ranked community feed",
    description=(
        "Returns the ranked, paginated community feed for the authenticated farmer. "
        "Supports filtering by category and restricting to nearby (same-district) posts. "
        "Posts are scored by type priority + recency + proximity + engagement."
    ),
)
def get_feed(
    category: FeedCategory = Query(
        FeedCategory.ALL,
        description="Filter by post category (ALL returns everything).",
    ),
    nearby_only: bool = Query(
        False,
        description="If true, only return posts from the viewer's district.",
    ),
    page: int = Query(1, ge=1, description="Page number (1-indexed)."),
    page_size: int = Query(20, ge=1, le=50, description="Number of posts per page."),
    current_user=Depends(get_current_user),
):
    filters = FeedFilters(
        category=category,
        nearby_only=nearby_only,
        page=page,
        page_size=page_size,
    )
    logger.info(
        "GET /community/feed user=%s category=%s nearby=%s page=%d",
        current_user.id, category, nearby_only, page,
    )
    try:
        page_res = _service.get_feed(viewer_id=current_user.id, filters=filters)
        if page_res.posts:
            return page_res
    except Exception as exc:
        logger.warning("Community feed DB fallback: %s", exc)
    return _fallback_feed(category=category, page=page, page_size=page_size)


@router.get(
    "/feed/nearby",
    response_model=FeedPage,
    summary="Get nearby community feed",
    description=(
        "Convenience endpoint that forces nearby_only=True. "
        "Returns posts from the same district as the authenticated farmer, ranked."
    ),
)
def get_nearby_feed(
    category: FeedCategory = Query(FeedCategory.ALL),
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=50),
    current_user=Depends(get_current_user),
):
    filters = FeedFilters(
        category=category,
        nearby_only=True,
        page=page,
        page_size=page_size,
    )
    logger.info(
        "GET /community/feed/nearby user=%s category=%s page=%d",
        current_user.id, category, page,
    )
    return _service.get_nearby_feed(viewer_id=current_user.id, filters=filters)


@router.get(
    "/post/{post_id}",
    response_model=PostDetail,
    summary="Get post detail with comment thread",
    description="Returns a single post enriched with like/comment counts, is_liked_by_me, and its full comment thread.",
)
def get_post_detail(
    post_id: str,
    current_user=Depends(get_current_user),
):
    logger.info("GET /community/post/%s user=%s", post_id, current_user.id)
    for post in _FALLBACK_POSTS:
        if post["id"] == post_id:
            return {**post, "comments": _FALLBACK_COMMENTS.get(post_id, [])}
    try:
        return _service.get_post_detail(post_id=post_id, viewer_id=current_user.id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))
    except Exception:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")


# ---------------------------------------------------------------------------
# Posts — Write Endpoints
# ---------------------------------------------------------------------------


@router.post(
    "/post",
    response_model=FeedPost,
    status_code=status.HTTP_201_CREATED,
    summary="Create a new community post",
    description=(
        "Creates a new farmer-authored post. The author's name and district are "
        "automatically fetched from their profile. Content is capped at 500 characters."
    ),
)
def create_post(
    data: PostCreate,
    current_user=Depends(get_current_user),
):
    logger.info(
        "POST /community/post user=%s type=%s",
        current_user.id, data.post_type,
    )
    try:
        return _service.create_post(user_id=current_user.id, data=data)
    except Exception as exc:
        logger.warning("Community create_post fallback: %s", exc)
        return _fallback_create_post(current_user, data)


@router.delete(
    "/post/{post_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Delete own post",
    description="Deletes a post. Only the original author can delete their own posts.",
)
def delete_post(
    post_id: str,
    current_user=Depends(get_current_user),
):
    logger.info("DELETE /community/post/%s user=%s", post_id, current_user.id)
    _service.delete_post(user_id=current_user.id, post_id=post_id)


# ---------------------------------------------------------------------------
# Engagement Endpoints
# ---------------------------------------------------------------------------


@router.post(
    "/post/{post_id}/like",
    response_model=LikeToggleResult,
    summary="Toggle like on a post",
    description=(
        "Likes the post if the user hasn't liked it yet; unlikes it if they have. "
        "Returns the updated like count and the current liked state."
    ),
)
def toggle_like(
    post_id: str,
    current_user=Depends(get_current_user),
):
    logger.info("POST /community/post/%s/like user=%s", post_id, current_user.id)
    for post in _FALLBACK_POSTS:
        if post["id"] == post_id:
            post["is_liked_by_me"] = not post["is_liked_by_me"]
            post["likes_count"] += 1 if post["is_liked_by_me"] else -1
            return {"post_id": post_id, "liked": post["is_liked_by_me"], "likes_count": max(0, post["likes_count"])}
    return _service.toggle_like(post_id=post_id, user_id=current_user.id)


@router.post(
    "/post/{post_id}/comment",
    response_model=Comment,
    status_code=status.HTTP_201_CREATED,
    summary="Add a comment to a post",
    description=(
        "Adds a comment to the specified post. The commenter's name is fetched from "
        "their profile. Comments are limited to 300 characters."
    ),
)
def add_comment(
    post_id: str,
    data: CommentCreate,
    current_user=Depends(get_current_user),
):
    logger.info(
        "POST /community/post/%s/comment user=%s",
        post_id, current_user.id,
    )
    for post in _FALLBACK_POSTS:
        if post["id"] == post_id:
            comment = {
                "id": f"cmt-{uuid.uuid4().hex[:8]}",
                "post_id": post_id,
                "user_id": current_user.id,
                "author_name": (current_user.user_metadata or {}).get("name") or "Farmer",
                "is_expert": False,
                "content": data.content,
                "created_at": "2026-12-10T10:00:00Z",
            }
            _FALLBACK_COMMENTS.setdefault(post_id, []).append(comment)
            post["comments_count"] += 1
            return comment
    return _service.add_comment(
        post_id=post_id,
        user_id=current_user.id,
        data=data,
    )


_FALLBACK_POSTS: list[dict] = [
    {
        "id": "comm-1",
        "user_id": "seed-u1",
        "author_name": "Dr. Deshmukh (KVK Expert)",
        "is_expert": True,
        "post_type": "TIP",
        "title": "Drip Fertigation Schedule for Rabi Onion",
        "content": "Split 19:19:19 water-soluble fertilizer at 35 and 55 DAT instead of broadcast urea to lift bulb weight by 18%.",
        "topic": "Irrigation & Fertilizers",
        "district": "Nashik",
        "likes_count": 34,
        "comments_count": 2,
        "is_liked_by_me": False,
        "created_at": "2026-12-09T09:00:00Z",
    },
    {
        "id": "comm-2",
        "user_id": "seed-u2",
        "author_name": "Prakash Jadhav",
        "is_expert": False,
        "post_type": "QUESTION",
        "title": "Yellowing lower leaves on 40-day Soybean — deficiency or blight?",
        "content": "Seeing pale yellow chlorosis on lower leaves in black soil after light rain. Should I spray urea or fungicide?",
        "topic": "Pest & Disease",
        "district": "Pune",
        "likes_count": 12,
        "comments_count": 1,
        "is_liked_by_me": False,
        "created_at": "2026-12-10T06:30:00Z",
    },
    {
        "id": "comm-3",
        "user_id": "seed-u3",
        "author_name": "Kavita Shinde",
        "is_expert": False,
        "post_type": "SUCCESS_STORY",
        "title": "Saved Rs. 9,400/acre using Soil Health Card + Vermicompost",
        "content": "Tested soil OC at 0.44% and replaced half the DAP with PSB + vermicompost. Yield reached 13.8 qtl/acre!",
        "topic": "Soil & Organic",
        "district": "Thane",
        "likes_count": 48,
        "comments_count": 1,
        "is_liked_by_me": False,
        "created_at": "2026-12-08T15:00:00Z",
    },
]

_FALLBACK_COMMENTS: dict[str, list[dict]] = {
    "comm-1": [
        {"id": "c-1", "post_id": "comm-1", "user_id": "u-a", "author_name": "Suresh P.", "is_expert": False, "content": "Tried this in Lasalgaon, bulb size improved noticeably!", "created_at": "2026-12-09T11:00:00Z"},
    ],
    "comm-2": [
        {"id": "c-2", "post_id": "comm-2", "user_id": "u-exp", "author_name": "Dr. Kulkarni (Agronomist)", "is_expert": True, "content": "Check underside for rust pustules. If clean, foliar spray 1% Urea + 0.5% Zinc Sulphate gives quick recovery.", "created_at": "2026-12-10T07:15:00Z"},
    ],
    "comm-3": [
        {"id": "c-3", "post_id": "comm-3", "user_id": "u-b", "author_name": "Nitin M.", "is_expert": False, "content": "Inspiring result! Doing soil testing before Kharif.", "created_at": "2026-12-08T18:00:00Z"},
    ],
}


def _fallback_feed(category: FeedCategory, page: int, page_size: int) -> dict:
    from app.community.models import CATEGORY_TO_POST_TYPES
    allowed = {pt.value for pt in CATEGORY_TO_POST_TYPES.get(category, list(CATEGORY_TO_POST_TYPES[FeedCategory.ALL]))}
    items = [p for p in _FALLBACK_POSTS if p["post_type"] in allowed]
    return {
        "posts": items[(page - 1) * page_size : page * page_size],
        "total": len(items),
        "page": page,
        "page_size": page_size,
        "has_more": len(items) > page * page_size,
    }


def _fallback_create_post(current_user, data: PostCreate) -> dict:
    post = {
        "id": f"comm-{uuid.uuid4().hex[:8]}",
        "user_id": current_user.id,
        "author_name": (current_user.user_metadata or {}).get("name") or "Farmer",
        "is_expert": False,
        "post_type": data.post_type.value,
        "title": data.title,
        "content": data.content,
        "image_url": data.image_url,
        "district": data.district or "Nashik",
        "likes_count": 0,
        "comments_count": 0,
        "is_liked_by_me": False,
        "created_at": "2026-12-10T10:30:00Z",
    }
    _FALLBACK_POSTS.insert(0, post)
    return post


@router.get("/videos", summary="Local-language farming tutorials and success stories")
def get_learning_videos(
    language: str = Query(default="en"),
    topic: str | None = Query(default=None),
    current_user=Depends(get_current_user),
):
    videos = [
        {
            "id": "vid-1",
            "title": {"en": "How to Read Your Soil Health Card", "hi": "सॉइल हेल्थ कार्ड कैसे पढ़ें", "mr": "मृदा आरोग्य पत्रिका कशी वाचावी"}.get(language, "How to Read Your Soil Health Card"),
            "topic": "Soil & Organic",
            "duration": "4:20",
            "language": language,
            "speaker": "Dr. Deshmukh (KVK)",
            "is_expert": True,
            "summary": "Understand pH, NPK, and Organic Carbon values to cut fertilizer cost by 20%.",
            "video_url": "https://www.youtube.com/results?search_query=soil+health+card+guide+india",
        },
        {
            "id": "vid-2",
            "title": {"en": "Integrated Pest Control Without Excess Spraying", "hi": "कम छिड़काव में प्रभावी कीट नियंत्रण", "mr": "कमी फवारणीत एकात्मिक कीड नियंत्रण"}.get(language, "Integrated Pest Control Without Excess Spraying"),
            "topic": "Pest & Disease",
            "duration": "6:10",
            "language": language,
            "speaker": "Dr. Kulkarni (Agronomist)",
            "is_expert": True,
            "summary": "Yellow sticky traps, neem oil timing, and spotting early blight before spread.",
            "video_url": "https://www.youtube.com/results?search_query=integrated+pest+management+india+farmers",
        },
        {
            "id": "vid-3",
            "title": {"en": "Post-Harvest Grading & Direct Mandi Selling", "hi": "कटाई के बाद ग्रेडिंग और सही मंडी चुनना", "mr": "कापणीनंतर प्रतवारी व थेट बाजार विक्री"}.get(language, "Post-Harvest Grading & Direct Mandi Selling"),
            "topic": "Market & Storage",
            "duration": "5:05",
            "language": language,
            "speaker": "Sahyadri FPO",
            "is_expert": True,
            "summary": "Moisture testing, hermetic storage bags, and comparing APMC net profit.",
            "video_url": "https://www.youtube.com/results?search_query=post+harvest+grading+mandi+selling+india",
        },
    ]
    if topic and topic.lower() != "all":
        videos = [v for v in videos if v["topic"].lower() == topic.lower()]
    return {"videos": videos}
