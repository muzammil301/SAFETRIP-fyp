"""
Supabase JWT token exchange and local profile persistence.
Endpoint: POST /auth/supabase-login
"""
from datetime import datetime
from typing import Any, Dict, Optional

import httpx
from fastapi import APIRouter, Depends, HTTPException, status
from jose import JWTError, jwt
from pydantic import BaseModel

from app.core.config import settings
from app.core.security import get_password_hash, create_access_token
from app.db.session import AsyncSession, get_db
from app.models.models import User
from app.schemas.schemas import TokenResponse, UserOut
from sqlalchemy import select

router = APIRouter(prefix="/auth", tags=["auth"])

_jwks_cache: Optional[Dict[str, Any]] = None
_jwks_cache_fetched_at: Optional[datetime] = None


class SupabaseTokenRequest(BaseModel):
    supabase_token: str
    username: Optional[str] = None
    full_name: Optional[str] = None


async def fetch_supabase_jwks() -> Dict[str, Any]:
    global _jwks_cache, _jwks_cache_fetched_at
    if _jwks_cache is not None and _jwks_cache_fetched_at is not None:
        age = (datetime.utcnow() - _jwks_cache_fetched_at).total_seconds()
        if age < 3600:
            return _jwks_cache

    async with httpx.AsyncClient(timeout=10.0) as client:
        response = await client.get(settings.SUPABASE_JWKS_URL)
        response.raise_for_status()
        jwks = response.json()

    _jwks_cache = jwks
    _jwks_cache_fetched_at = datetime.utcnow()
    return jwks


async def verify_supabase_token(token: str) -> Dict[str, Any]:
    try:
        jwks = await fetch_supabase_jwks()
        header = jwt.get_unverified_header(token)
        kid = header.get("kid")
        if not kid:
            raise HTTPException(status_code=401, detail="Supabase token missing kid header")

        key = next((key for key in jwks.get("keys", []) if key.get("kid") == kid), None)
        if key is None:
            raise HTTPException(status_code=401, detail="Unable to find Supabase token signing key")

        issuer = f"{settings.SUPABASE_URL}/auth/v1"
        payload = jwt.decode(
            token,
            key,
            algorithms=["RS256"],
            audience="authenticated",
            issuer=issuer,
        )
        return payload
    except HTTPException:
        raise
    except JWTError as exc:
        raise HTTPException(status_code=401, detail=f"Invalid Supabase token: {exc}")
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Failed to verify Supabase token: {exc}")


async def _generate_unique_username(base: str, db: AsyncSession) -> str:
    username = base[:50].lower().replace("@", "_").replace(" ", "_")
    candidate = username
    count = 0
    while True:
        result = await db.execute(select(User).where(User.username == candidate))
        if result.scalar_one_or_none() is None:
            return candidate
        count += 1
        candidate = f"{username}_{count}"


@router.post("/supabase-login", response_model=TokenResponse)
async def supabase_login(payload: SupabaseTokenRequest, db: AsyncSession = Depends(get_db)):
    supabase_payload = await verify_supabase_token(payload.supabase_token)

    supabase_id = supabase_payload.get("sub")
    email = supabase_payload.get("email")
    metadata = supabase_payload.get("user_metadata") or {}
    full_name = metadata.get("full_name") or metadata.get("name")
    # optional profile fields
    age_val = metadata.get("age")
    try:
        age = int(age_val) if age_val is not None else None
    except Exception:
        age = None
    city = metadata.get("city")
    country = metadata.get("country")

    if not email or not supabase_id:
        raise HTTPException(status_code=400, detail="Supabase token missing email or user id")

    result = await db.execute(select(User).where(User.supabase_id == supabase_id))
    user = result.scalar_one_or_none()

    if user is None:
        result = await db.execute(select(User).where(User.email == email))
        user = result.scalar_one_or_none()

    if user is None:
        username_base = email.split("@", 1)[0].strip().lower() or "user"
        username = await _generate_unique_username(username_base, db)
        user = User(
            email=email,
            username=username,
            full_name=full_name,
            hashed_password=get_password_hash(str(supabase_id)),
            supabase_id=supabase_id,
            age=age,
            city=city,
            country=country,
            is_verified=True,
        )
        db.add(user)
        await db.commit()
        await db.refresh(user)
    else:
        if user.supabase_id is None:
            user.supabase_id = supabase_id
        if full_name and not user.full_name:
            user.full_name = full_name
        # update optional profile fields if not already set
        if user.age is None and age is not None:
            user.age = age
        if user.city is None and city:
            user.city = city
        if user.country is None and country:
            user.country = country
        if not user.is_verified:
            user.is_verified = True
        await db.commit()
        await db.refresh(user)

    token = create_access_token({"sub": str(user.id)})
    return TokenResponse(access_token=token, user=UserOut.model_validate(user))
