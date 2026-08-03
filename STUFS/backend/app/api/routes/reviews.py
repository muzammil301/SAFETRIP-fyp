from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload
from typing import List

from app.db.session import get_db
from app.models.models import Review, Property, User
from app.schemas.schemas import ReviewCreate, ReviewOut, PaginatedResponse
from app.core.security import get_current_user_id

router = APIRouter(tags=["reviews"])


@router.get("/properties/{property_id}/reviews", response_model=PaginatedResponse)
async def list_reviews(
    property_id: int,
    page: int = Query(1, ge=1),
    per_page: int = Query(10, ge=1, le=50),
    db: AsyncSession = Depends(get_db),
):
    prop = await db.get(Property, property_id)
    if not prop:
        raise HTTPException(status_code=404, detail="Property not found")

    total_res = await db.execute(
        select(func.count(Review.id)).where(Review.property_id == property_id)
    )
    total = total_res.scalar()

    stmt = (
        select(Review)
        .where(Review.property_id == property_id)
        .options(selectinload(Review.author))
        .order_by(Review.created_at.desc())
        .offset((page - 1) * per_page)
        .limit(per_page)
    )
    result = await db.execute(stmt)
    reviews = result.scalars().all()

    return PaginatedResponse(
        items=[ReviewOut.model_validate(r) for r in reviews],
        total=total,
        page=page,
        per_page=per_page,
        pages=(total + per_page - 1) // per_page,
    )


@router.post("/properties/{property_id}/reviews", response_model=ReviewOut, status_code=201)
async def create_review(
    property_id: int,
    payload: ReviewCreate,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    prop = await db.get(Property, property_id)
    if not prop:
        raise HTTPException(status_code=404, detail="Property not found")

    existing = await db.execute(
        select(Review).where(
            Review.property_id == property_id,
            Review.user_id == user_id,
        )
    )
    if existing.scalar_one_or_none():
        raise HTTPException(status_code=409, detail="You have already reviewed this property")

    review = Review(
        property_id=property_id,
        user_id=user_id,
        **payload.model_dump(),
    )
    db.add(review)
    await db.commit()
    await db.refresh(review)

    stmt = (
        select(Review)
        .where(Review.id == review.id)
        .options(selectinload(Review.author))
    )
    result = await db.execute(stmt)
    return ReviewOut.model_validate(result.scalar_one())


@router.delete("/reviews/{review_id}", status_code=204)
async def delete_review(
    review_id: int,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    review = await db.get(Review, review_id)
    if not review:
        raise HTTPException(status_code=404, detail="Review not found")
    if review.user_id != user_id:
        raise HTTPException(status_code=403, detail="Not your review")
    await db.delete(review)
    await db.commit()


@router.post("/reviews/{review_id}/helpful", status_code=200)
async def mark_helpful(
    review_id: int,
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    review = await db.get(Review, review_id)
    if not review:
        raise HTTPException(status_code=404, detail="Review not found")
    review.helpful_count += 1
    await db.commit()
    return {"helpful_count": review.helpful_count}
