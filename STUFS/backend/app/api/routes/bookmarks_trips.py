from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from typing import List

from app.db.session import get_db
from app.models.models import Bookmark, Property, Trip, TripItem
from app.schemas.schemas import BookmarkOut, TripCreate, TripOut, TripItemCreate
from app.core.security import get_current_user_id

router = APIRouter(tags=["bookmarks_trips"])


# ─── Bookmarks ────────────────────────────────────────────────────────────────

@router.get("/bookmarks", response_model=List[BookmarkOut])
async def list_bookmarks(
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    stmt = (
        select(Bookmark)
        .where(Bookmark.user_id == user_id)
        .options(selectinload(Bookmark.property))
        .order_by(Bookmark.created_at.desc())
    )
    result = await db.execute(stmt)
    bookmarks = result.scalars().all()
    return [BookmarkOut.model_validate(b) for b in bookmarks]


@router.post("/bookmarks/{property_id}", status_code=201)
async def add_bookmark(
    property_id: int,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    prop = await db.get(Property, property_id)
    if not prop:
        raise HTTPException(status_code=404, detail="Property not found")

    existing = await db.execute(
        select(Bookmark).where(
            Bookmark.user_id == user_id,
            Bookmark.property_id == property_id,
        )
    )
    if existing.scalar_one_or_none():
        raise HTTPException(status_code=409, detail="Already bookmarked")

    bm = Bookmark(user_id=user_id, property_id=property_id)
    db.add(bm)
    await db.commit()
    return {"message": "Bookmarked"}


@router.delete("/bookmarks/{property_id}", status_code=204)
async def remove_bookmark(
    property_id: int,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(Bookmark).where(
            Bookmark.user_id == user_id,
            Bookmark.property_id == property_id,
        )
    )
    bm = result.scalar_one_or_none()
    if not bm:
        raise HTTPException(status_code=404, detail="Bookmark not found")
    await db.delete(bm)
    await db.commit()


# ─── Trips ────────────────────────────────────────────────────────────────────

@router.get("/trips", response_model=List[TripOut])
async def list_trips(
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    stmt = (
        select(Trip)
        .where(Trip.user_id == user_id)
        .options(selectinload(Trip.items).selectinload(TripItem.property))
        .order_by(Trip.created_at.desc())
    )
    result = await db.execute(stmt)
    trips = result.scalars().all()
    return [TripOut.model_validate(t) for t in trips]


@router.post("/trips", response_model=TripOut, status_code=201)
async def create_trip(
    payload: TripCreate,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    trip = Trip(user_id=user_id, **payload.model_dump())
    db.add(trip)
    await db.commit()
    await db.refresh(trip)
    return TripOut.model_validate(trip)


@router.get("/trips/{trip_id}", response_model=TripOut)
async def get_trip(
    trip_id: int,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    stmt = (
        select(Trip)
        .where(Trip.id == trip_id, Trip.user_id == user_id)
        .options(selectinload(Trip.items).selectinload(TripItem.property))
    )
    result = await db.execute(stmt)
    trip = result.scalar_one_or_none()
    if not trip:
        raise HTTPException(status_code=404, detail="Trip not found")
    return TripOut.model_validate(trip)


@router.post("/trips/{trip_id}/items", response_model=TripOut, status_code=201)
async def add_trip_item(
    trip_id: int,
    payload: TripItemCreate,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    trip = await db.get(Trip, trip_id)
    if not trip or trip.user_id != user_id:
        raise HTTPException(status_code=404, detail="Trip not found")

    item = TripItem(trip_id=trip_id, **payload.model_dump())
    db.add(item)
    await db.commit()

    stmt = (
        select(Trip)
        .where(Trip.id == trip_id)
        .options(selectinload(Trip.items).selectinload(TripItem.property))
    )
    result = await db.execute(stmt)
    return TripOut.model_validate(result.scalar_one())


@router.delete("/trips/{trip_id}", status_code=204)
async def delete_trip(
    trip_id: int,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    trip = await db.get(Trip, trip_id)
    if not trip or trip.user_id != user_id:
        raise HTTPException(status_code=404, detail="Trip not found")
    await db.delete(trip)
    await db.commit()
