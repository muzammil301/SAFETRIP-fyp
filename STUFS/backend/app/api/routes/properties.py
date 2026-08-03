from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, or_
from typing import Optional, List
import httpx

from app.db.session import get_db
from app.models.models import Property, Review, Bookmark
from app.schemas.schemas import PropertyCreate, PropertyOut, PropertyListOut, PaginatedResponse
from app.core.security import get_current_user_id, get_optional_user_id
from app.core.config import settings

router = APIRouter(prefix="/properties", tags=["properties"])

# ─── Foursquare constants ─────────────────────────────────────────────────────
FSQ_SEARCH_URL  = "https://places-api.foursquare.com/places/search"
FSQ_DETAILS_URL = "https://places-api.foursquare.com/places/{fsq_id}"
FSQ_PHOTOS_URL  = "https://places-api.foursquare.com/places/{fsq_id}/photos"

FSQ_CATEGORY_MAP = {
    "hotel":      "19014",
    "restaurant": "13000",
    "attraction": "16000",
}

# ─── Internal helper ──────────────────────────────────────────────────────────

async def _enrich(prop: Property, user_id: Optional[int], db: AsyncSession) -> dict:
    rating_result = await db.execute(
        select(func.avg(Review.rating), func.count(Review.id))
        .where(Review.property_id == prop.id)
    )
    avg_rating, review_count = rating_result.one()

    is_bookmarked = False
    if user_id:
        bm = await db.execute(
            select(Bookmark).where(
                Bookmark.user_id == user_id,
                Bookmark.property_id == prop.id,
            )
        )
        is_bookmarked = bm.scalar_one_or_none() is not None

    d = {c.name: getattr(prop, c.name) for c in prop.__table__.columns}
    d["avg_rating"]    = round(float(avg_rating), 2) if avg_rating else None
    d["review_count"]  = int(review_count)
    d["is_bookmarked"] = is_bookmarked
    return d

# ─── Foursquare helpers ───────────────────────────────────────────────────────

def _fsq_headers() -> dict:
    if not settings.FOURSQUARE_API_KEY:
        raise HTTPException(
            status_code=503,
            detail=(
                "Foursquare API key not configured. "
                "Get a free key at https://foursquare.com/developers "
                "and set FOURSQUARE_API_KEY in your .env file."
            ),
        )
    return {
        "Authorization": f"Bearer {settings.FOURSQUARE_API_KEY}",
        "Accept": "application/json",
        "X-Places-Api-Version": "2025-06-17",
    }


def _parse_fsq_place(place: dict, photo_url: Optional[str] = None) -> dict:
    location   = place.get("location", {})
    geocodes   = place.get("geocodes", {}).get("main", {})
    categories = place.get("categories", [])
    fsq_id     = place.get("fsq_id") or place.get("fsq_place_id")

    raw_category = categories[0].get("name", "").lower() if categories else ""
    if any(w in raw_category for w in ("hotel", "motel", "hostel", "inn", "resort", "lodge")):
        prop_type = "hotel"
    elif any(w in raw_category for w in ("restaurant", "cafe", "food", "dining", "bar", "bistro")):
        prop_type = "restaurant"
    else:
        prop_type = "attraction"

    return {
        "foursquare_place_id": fsq_id,
        "name":          place.get("name"),
        "property_type": prop_type,
        "address":       location.get("formatted_address"),
        "city":          location.get("locality"),
        "country":       location.get("country"),
        "latitude":      geocodes.get("latitude"),
        "longitude":     geocodes.get("longitude"),
        "rating":        round(place.get("rating", 0) / 2, 1) if place.get("rating") else None,
        "price_level":   place.get("price"),
        "photo_url":     photo_url,
        "category":      categories[0].get("name") if categories else None,
        "distance_m":    place.get("distance"),
        "verified":      place.get("verified", False),
    }


async def _fsq_get_photo(fsq_id: str, client: httpx.AsyncClient) -> Optional[str]:
    try:
        r = await client.get(
            FSQ_PHOTOS_URL.format(fsq_id=fsq_id),
            headers=_fsq_headers(),
            params={"limit": 1},
            timeout=5,
        )
        photos = r.json()
        if photos:
            p = photos[0]
            return f"{p['prefix']}800x600{p['suffix']}"
    except Exception:
        pass
    return None


# ═══════════════════════════════════════════════════════════════════════════════
# DATABASE ROUTES
# ═══════════════════════════════════════════════════════════════════════════════

@router.get("", response_model=PaginatedResponse)
async def list_properties(
    type:        Optional[str]   = Query(None, description="hotel | restaurant | attraction"),
    city:        Optional[str]   = Query(None),
    country:     Optional[str]   = Query(None),
    q:           Optional[str]   = Query(None),
    min_rating:  Optional[float] = Query(None, ge=1, le=5),
    price_level: Optional[int]   = Query(None, ge=1, le=4),
    page:        int             = Query(1, ge=1),
    per_page:    int             = Query(20, ge=1, le=100),
    user_id:     Optional[int]   = Depends(get_optional_user_id),
    db: AsyncSession = Depends(get_db),
):
    stmt = select(Property).where(Property.is_active == True)

    if type:        stmt = stmt.where(Property.property_type == type)
    if city:        stmt = stmt.where(Property.city.ilike(f"%{city}%"))
    if country:     stmt = stmt.where(Property.country.ilike(f"%{country}%"))
    if price_level: stmt = stmt.where(Property.price_level == price_level)
    if q:
        stmt = stmt.where(
            or_(
                Property.name.ilike(f"%{q}%"),
                Property.description.ilike(f"%{q}%"),
                Property.address.ilike(f"%{q}%"),
            )
        )

    total_result = await db.execute(select(func.count()).select_from(stmt.subquery()))
    total = total_result.scalar()

    stmt   = stmt.offset((page - 1) * per_page).limit(per_page)
    result = await db.execute(stmt)
    props  = result.scalars().all()
    items  = [await _enrich(p, user_id, db) for p in props]

    return PaginatedResponse(
        items=items, total=total,
        page=page, per_page=per_page,
        pages=(total + per_page - 1) // per_page,
    )


@router.get("/search", response_model=List[PropertyListOut])
async def search_properties(
    q:     str = Query(..., min_length=2),
    limit: int = Query(10, ge=1, le=50),
    db: AsyncSession = Depends(get_db),
):
    stmt = (
        select(Property)
        .where(
            Property.is_active == True,
            or_(
                Property.name.ilike(f"%{q}%"),
                Property.city.ilike(f"%{q}%"),
                Property.country.ilike(f"%{q}%"),
            ),
        )
        .limit(limit)
    )
    result = await db.execute(stmt)
    props  = result.scalars().all()
    return [await _enrich(p, None, db) for p in props]


@router.get("/nearby/list", response_model=List[PropertyListOut])
async def get_nearby(
    lat:       float         = Query(...),
    lon:       float         = Query(...),
    radius_km: float         = Query(5.0, le=50),
    type:      Optional[str] = Query(None),
    limit:     int           = Query(20, ge=1, le=100),
    db: AsyncSession = Depends(get_db),
):
    lat_delta = radius_km / 111.0
    lon_delta = radius_km / (111.0 * abs(max(0.001, lat)))

    stmt = select(Property).where(
        Property.is_active == True,
        Property.latitude.between(lat - lat_delta,  lat + lat_delta),
        Property.longitude.between(lon - lon_delta, lon + lon_delta),
    )
    if type:
        stmt = stmt.where(Property.property_type == type)
    stmt = stmt.limit(limit)

    result = await db.execute(stmt)
    props  = result.scalars().all()
    return [await _enrich(p, None, db) for p in props]


@router.get("/{property_id}", response_model=PropertyOut)
async def get_property(
    property_id: int,
    user_id: Optional[int] = Depends(get_optional_user_id),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(Property).where(Property.id == property_id))
    prop   = result.scalar_one_or_none()
    if not prop:
        raise HTTPException(status_code=404, detail="Property not found")
    return await _enrich(prop, user_id, db)


@router.post("/", response_model=PropertyOut, status_code=status.HTTP_201_CREATED)
async def create_property(
    payload: PropertyCreate,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    prop = Property(**payload.model_dump())
    db.add(prop)
    await db.commit()
    await db.refresh(prop)
    return await _enrich(prop, user_id, db)


# ═══════════════════════════════════════════════════════════════════════════════
# FOURSQUARE LIVE SEARCH ROUTES  (free — no credit card)
# Get your key at https://foursquare.com/developers
# ═══════════════════════════════════════════════════════════════════════════════

@router.get("/foursquare/search", response_model=List[dict])
async def foursquare_search(
    q:     str           = Query(..., min_length=2, description="e.g. 'luxury hotel'"),
    city:  Optional[str] = Query(None,              description="e.g. 'Dubai'"),
    lat:   Optional[float] = Query(None),
    lon:   Optional[float] = Query(None),
    type:  Optional[str] = Query(None,              description="hotel | restaurant | attraction"),
    limit: int           = Query(20, ge=1, le=50),
):
    """
    Live place search via Foursquare (free: 1,000 calls/day, no credit card).
    Falls back gracefully if key is missing.
    """
    headers = _fsq_headers()
    params: dict = {
        "query":  q,
        "limit":  limit,
        "fields": "fsq_id,name,location,geocodes,categories,rating,price,verified,distance,photos",
    }

    if lat is not None and lon is not None:
        params["ll"]     = f"{lat},{lon}"
        params["radius"] = 50000
    elif city:
        params["near"] = city

    if type and type in FSQ_CATEGORY_MAP:
        params["categories"] = FSQ_CATEGORY_MAP[type]

    async with httpx.AsyncClient(timeout=12) as client:
        r = await client.get(FSQ_SEARCH_URL, headers=headers, params=params)

        if r.status_code == 401:
            raise HTTPException(status_code=401,
                detail="Invalid Foursquare API key. Check FOURSQUARE_API_KEY in .env")
        if r.status_code == 429:
            raise HTTPException(status_code=429,
                detail="Foursquare free tier limit reached (1,000 calls/day). Try again tomorrow.")
        if r.status_code != 200:
            raise HTTPException(status_code=502,
                detail=f"Foursquare API error {r.status_code}: {r.text[:200]}")

        places  = r.json().get("results", [])
        results = []
        for place in places:
            photo_url = await _fsq_get_photo(place.get("fsq_id", ""), client)
            results.append(_parse_fsq_place(place, photo_url))

    return results


@router.get("/foursquare/details/{fsq_id}", response_model=dict)
async def foursquare_place_details(fsq_id: str):
    """
    Full details for one Foursquare place: hours, phone, website, photos, tips.
    """
    headers = _fsq_headers()
    fields  = (
        "fsq_id,name,location,geocodes,categories,rating,price,hours,"
        "tel,website,verified,stats,photos,description"
    )

    async with httpx.AsyncClient(timeout=12) as client:
        r = await client.get(
            FSQ_DETAILS_URL.format(fsq_id=fsq_id),
            headers=headers,
            params={"fields": fields},
        )
        if r.status_code == 404:
            raise HTTPException(status_code=404, detail="Place not found on Foursquare")
        if r.status_code != 200:
            raise HTTPException(status_code=502,
                detail=f"Foursquare error: {r.status_code}")

        place = r.json()

        pr         = await client.get(FSQ_PHOTOS_URL.format(fsq_id=fsq_id),
                                       headers=headers, params={"limit": 8})
        raw_photos = pr.json() if pr.status_code == 200 else []
        photos     = [f"{p['prefix']}800x600{p['suffix']}" for p in raw_photos]

    location   = place.get("location", {})
    geocodes   = place.get("geocodes", {}).get("main", {})
    hours      = place.get("hours", {})
    categories = place.get("categories", [])

    return {
        "fsq_id":         place.get("fsq_id") or place.get("fsq_place_id"),
        "name":           place.get("name"),
        "description":    place.get("description"),
        "address":        location.get("formatted_address"),
        "city":           location.get("locality"),
        "country":        location.get("country"),
        "postcode":       location.get("postcode"),
        "latitude":       geocodes.get("latitude"),
        "longitude":      geocodes.get("longitude"),
        "phone":          place.get("tel"),
        "website":        place.get("website"),
        "rating":         round(place.get("rating", 0) / 2, 1) if place.get("rating") else None,
        "price_level":    place.get("price"),
        "is_open_now":    hours.get("open_now"),
        "hours":          hours.get("display"),
        "categories":     [c.get("name") for c in categories],
        "photos":         photos,
        "verified":       place.get("verified", False),
        "total_checkins": place.get("stats", {}).get("total_checkins"),
        "total_ratings":  place.get("stats", {}).get("total_ratings"),
    }


@router.get("/foursquare/nearby", response_model=List[dict])
async def foursquare_nearby(
    lat:    float         = Query(..., description="Latitude"),
    lon:    float         = Query(..., description="Longitude"),
    radius: int           = Query(1000, ge=100, le=100000, description="Radius in metres"),
    type:   Optional[str] = Query(None, description="hotel | restaurant | attraction"),
    limit:  int           = Query(20, ge=1, le=50),
):
    """Find places near GPS coordinates — perfect for 'near me' on mobile."""
    headers = _fsq_headers()
    params: dict = {
        "ll":     f"{lat},{lon}",
        "radius": radius,
        "limit":  limit,
        "fields": "fsq_id,name,location,geocodes,categories,rating,price,distance,verified",
    }
    if type and type in FSQ_CATEGORY_MAP:
        params["categories"] = FSQ_CATEGORY_MAP[type]

    async with httpx.AsyncClient(timeout=12) as client:
        r = await client.get(FSQ_SEARCH_URL, headers=headers, params=params)
        if r.status_code != 200:
            raise HTTPException(status_code=502,
                detail=f"Foursquare error: {r.status_code}")
        places = r.json().get("results", [])
        return [_parse_fsq_place(p) for p in places]


# Google Places has been replaced by Foursquare (free, no credit card).
# Use /foursquare/search, /foursquare/details/{fsq_id}, or /foursquare/nearby.
