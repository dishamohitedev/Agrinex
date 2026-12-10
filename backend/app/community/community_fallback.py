"""Seeded in-memory community fallback data & tutorial library."""

from __future__ import annotations

import uuid
from typing import Optional

from app.community.models import CATEGORY_TO_POST_TYPES, FeedCategory, PostCreate

FALLBACK_POSTS: list[dict] = [
    {
        "id": "comm-1",
        "user_id": "seed-u1",
        "author_name": "Dr. Deshmukh (KVK Expert)",
        "is_expert": True,
        "post_type": "TIP",
        "title": "Drip Fertigation Schedule for Rabi Onion",
        "content": (
            "Split 19:19:19 water-soluble fertilizer at 35 and 55 DAT instead of "
            "broadcast urea to lift bulb weight by 18%."
        ),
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
        "content": (
            "Seeing pale yellow chlorosis on lower leaves in black soil after light rain. "
            "Should I spray urea or fungicide?"
        ),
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
        "content": (
            "Tested soil OC at 0.44% and replaced half the DAP with PSB + vermicompost. "
            "Yield reached 13.8 qtl/acre!"
        ),
        "topic": "Soil & Organic",
        "district": "Thane",
        "likes_count": 48,
        "comments_count": 1,
        "is_liked_by_me": False,
        "created_at": "2026-12-08T15:00:00Z",
    },
]

FALLBACK_COMMENTS: dict[str, list[dict]] = {
    "comm-1": [
        {
            "id": "c-1",
            "post_id": "comm-1",
            "user_id": "u-a",
            "author_name": "Suresh P.",
            "is_expert": False,
            "content": "Tried this in Lasalgaon, bulb size improved noticeably!",
            "created_at": "2026-12-09T11:00:00Z",
        },
    ],
    "comm-2": [
        {
            "id": "c-2",
            "post_id": "comm-2",
            "user_id": "u-exp",
            "author_name": "Dr. Kulkarni (Agronomist)",
            "is_expert": True,
            "content": (
                "Check underside for rust pustules. If clean, foliar spray 1% Urea + "
                "0.5% Zinc Sulphate gives quick recovery."
            ),
            "created_at": "2026-12-10T07:15:00Z",
        },
    ],
    "comm-3": [
        {
            "id": "c-3",
            "post_id": "comm-3",
            "user_id": "u-b",
            "author_name": "Nitin M.",
            "is_expert": False,
            "content": "Inspiring result! Doing soil testing before Kharif.",
            "created_at": "2026-12-08T18:00:00Z",
        },
    ],
}


def fallback_feed(category: FeedCategory, page: int, page_size: int) -> dict:
    allowed = {
        pt.value
        for pt in CATEGORY_TO_POST_TYPES.get(
            category, list(CATEGORY_TO_POST_TYPES[FeedCategory.ALL])
        )
    }
    items = [p for p in FALLBACK_POSTS if p["post_type"] in allowed]
    return {
        "posts": items[(page - 1) * page_size : page * page_size],
        "total": len(items),
        "page": page,
        "page_size": page_size,
        "has_more": len(items) > page * page_size,
    }


def fallback_create_post(current_user, data: PostCreate) -> dict:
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
    FALLBACK_POSTS.insert(0, post)
    return post


def get_learning_videos_list(language: str = "en", topic: Optional[str] = None) -> dict:
    videos = [
        {
            "id": "vid-1",
            "title": {
                "en": "How to Read Your Soil Health Card",
                "hi": "सॉइल हेल्थ कार्ड कैसे पढ़ें",
                "mr": "मृदा आरोग्य पत्रिका कशी वाचावी",
            }.get(language, "How to Read Your Soil Health Card"),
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
            "title": {
                "en": "Integrated Pest Control Without Excess Spraying",
                "hi": "कम छिड़काव में प्रभावी कीट नियंत्रण",
                "mr": "कमी फवारणीत एकात्मिक कीड नियंत्रण",
            }.get(language, "Integrated Pest Control Without Excess Spraying"),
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
            "title": {
                "en": "Post-Harvest Grading & Direct Mandi Selling",
                "hi": "कटाई के बाद ग्रेडिंग और सही मंडी चुनना",
                "mr": "कापणीनंतर प्रतवारी व थेट बाजार विक्री",
            }.get(language, "Post-Harvest Grading & Direct Mandi Selling"),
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
