from fastapi import APIRouter, Depends, HTTPException, Query, BackgroundTasks
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional
import re

from app.db.session import get_db
from app.ml.engine import ml_engine
from app.models.models import SafetySearch
from app.schemas.schemas import (
    SafetyScoreRequest, SafetyScoreResponse, CityRankResponse,
    CityRankItem, DiseaseInfo, WeatherOut,
    NearbyAlternatesResponse, NearbyAlternateItem,
    CityEnvironmentRequest, CityEnvironmentResponse,
)
from app.core.security import get_current_user_id

router = APIRouter(prefix="/safety", tags=["safety"])


def _slug_to_label(slug: str) -> str:
    """Convert snake_case slug to human-readable label."""
    return slug.replace("_", " ").title()


async def _save_search(db: AsyncSession, user_id: Optional[int], result: dict, diseases: list):
    """Background task: persist search to DB."""
    try:
        record = SafetySearch(
            user_id=user_id,
            city_name=result["city"],
            diseases=diseases,
            score=result["score"],
            status=result["status"],
            aqi=result["aqi"],
            crime_index=result["crime_index"],
            weather_temp=result["weather"]["temp"],
            weather_humidity=result["weather"]["humidity"],
            risk_factors=result["risks"],
            aqi_source=result["aqi_source"],
        )
        db.add(record)
        await db.commit()
    except Exception:
        pass  # Non-critical — don't fail the request


@router.get("/diseases", response_model=List[DiseaseInfo])
async def list_diseases():
    """Return all supported health conditions for the dropdown."""
    if not ml_engine._loaded:
        raise HTTPException(status_code=503, detail="SafeScore service is unavailable. ML engine failed to load.")
    return [
        DiseaseInfo(slug=d, label=_slug_to_label(d))
        for d in ml_engine.all_diseases
    ]


@router.get("/cities", response_model=List[str])
async def list_supported_cities(q: Optional[str] = Query(None, min_length=1)):
    """Return all cities supported by the ML engine."""
    cities = ml_engine.list_cities()
    if q:
        q_lower = q.lower()
        cities = [c for c in cities if q_lower in c.lower()]
        return cities[:100]
    return cities


@router.post("/live", response_model=CityEnvironmentResponse)
async def get_live_city_environment(payload: CityEnvironmentRequest):
    """Return live weather and AQI for a city without running the safety-score model."""
    if not ml_engine._loaded:
        raise HTTPException(status_code=503, detail="SafeScore service is unavailable. ML engine failed to load.")

    if not ml_engine.city_exists(payload.city_name):
        raise HTTPException(
            status_code=404,
            detail=f"City '{payload.city_name}' not found. Use GET /safety/cities to browse supported cities."
        )

    try:
        result = await ml_engine.get_live_city_snapshot(payload.city_name)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Live environment lookup failed: {str(exc)}")

    return CityEnvironmentResponse(
        city=result["city"],
        weather=WeatherOut(**result["weather"]),
        aqi=result["aqi"],
        crime_index=result["crime_index"],
        aqi_source=result["aqi_source"],
        destination_latitude=result.get("destination_latitude"),
        destination_longitude=result.get("destination_longitude"),
    )


@router.post("/score", response_model=SafetyScoreResponse)
async def get_safety_score(
    payload: SafetyScoreRequest,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_db),
    user_id: Optional[int] = None,
):
    """
    Main SafeScore endpoint.
    - Fetches live weather (Open-Meteo) and AQI (OWM → CSV fallback)
    - Runs MLPRegressor inference
    - Returns score 0-100, status, weather, AQI, crime, risk factors
    """
    if not ml_engine._loaded:
        raise HTTPException(status_code=503, detail="SafeScore service is unavailable. ML engine failed to load.")

    # Validate diseases
    valid = set(ml_engine.all_diseases)
    invalid = [d for d in payload.diseases if d not in valid]
    if invalid:
        raise HTTPException(
            status_code=422,
            detail=f"Unknown disease slugs: {invalid}. Use GET /safety/diseases to see valid values."
        )

    if not ml_engine.city_exists(payload.city_name):
        raise HTTPException(
            status_code=404,
            detail=f"City '{payload.city_name}' not found. Use GET /safety/cities to browse supported cities."
        )

    try:
        result = await ml_engine.predict(payload.city_name, payload.diseases)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Prediction failed: {str(exc)}")

    # Save to history asynchronously
    background_tasks.add_task(_save_search, db, user_id, result, payload.diseases)

    return SafetyScoreResponse(
        city=result["city"],
        score=result["score"],
        score_percent=result["score_percent"],
        status=result["status"],
        base_score=result["base_score"],
        health_penalty=result["health_penalty"],
        risks=result["risks"],
        weather=WeatherOut(**result["weather"]),
        aqi=result["aqi"],
        crime_index=result["crime_index"],
        aqi_source=result["aqi_source"],
        destination_latitude=result.get("destination_latitude"),
        destination_longitude=result.get("destination_longitude"),
    )


@router.get("/rank", response_model=CityRankResponse)
async def rank_cities(
    diseases: str = Query("", description="Comma-separated disease slugs, e.g. asthma,copd"),
    top_n: int = Query(50, ge=5, le=200),
):
    """
    Rank all cities by predicted safety score for the given health conditions.
    Uses CSV data + weather proxy for speed (no live API calls per city).
    """
    if not ml_engine._loaded:
        raise HTTPException(status_code=503, detail="SafeScore service is unavailable. ML engine failed to load.")

    disease_list = [d.strip() for d in diseases.split(",") if d.strip()] if diseases else []

    valid = set(ml_engine.all_diseases)
    invalid = [d for d in disease_list if d not in valid]
    if invalid:
        raise HTTPException(status_code=422, detail=f"Unknown disease slugs: {invalid}")

    try:
        results = await ml_engine.rank_cities(disease_list, top_n=top_n)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Ranking failed: {str(exc)}")

    return CityRankResponse(
        diseases=disease_list,
        total=len(results),
        results=[CityRankItem(**r) for r in results],
    )


@router.get("/nearby", response_model=NearbyAlternatesResponse)
async def nearby_alternates(
    city_name: str = Query(..., min_length=2),
    diseases: str = Query("", description="Comma-separated disease slugs, e.g. asthma,copd"),
    top_n: int = Query(5, ge=1, le=20),
    radius_km: float = Query(800.0, ge=1.0, le=5000.0),
    shortlist_n: int = Query(40, ge=5, le=200),
):
    """Return nearby alternate cities ranked by ML score and distance."""
    if not ml_engine._loaded:
        raise HTTPException(status_code=503, detail="SafeScore service is unavailable. ML engine failed to load.")

    disease_list = [d.strip() for d in diseases.split(",") if d.strip()] if diseases else []

    valid = set(ml_engine.all_diseases)
    invalid = [d for d in disease_list if d not in valid]
    if invalid:
        raise HTTPException(status_code=422, detail=f"Unknown disease slugs: {invalid}")

    if not ml_engine.city_exists(city_name):
        raise HTTPException(
            status_code=404,
            detail=f"City '{city_name}' not found. Use GET /safety/cities to browse supported cities.",
        )

    try:
        origin_lat, origin_lon = ml_engine.get_city_coordinates(city_name)
        results = await ml_engine.recommend_nearby_alternates(
            city_name=city_name,
            diseases=disease_list,
            top_n=top_n,
            radius_km=radius_km,
            shortlist_n=shortlist_n,
        )
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Nearby recommendation failed: {str(exc)}")

    return NearbyAlternatesResponse(
        city=city_name.title(),
        diseases=disease_list,
        radius_km=radius_km,
        top_n=top_n,
        total=len(results),
        origin_latitude=origin_lat,
        origin_longitude=origin_lon,
        results=[NearbyAlternateItem(**r) for r in results],
    )


@router.get("/history", response_model=List[dict])
async def get_search_history(
    user_id: int = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
    limit: int = Query(20, ge=1, le=100),
):
    """Return authenticated user's past SafeScore searches."""
    from sqlalchemy import select
    stmt = (
        select(SafetySearch)
        .where(SafetySearch.user_id == user_id)
        .order_by(SafetySearch.created_at.desc())
        .limit(limit)
    )
    result = await db.execute(stmt)
    searches = result.scalars().all()
    return [
        {
            "id":           s.id,
            "city":         s.city_name,
            "score":        s.score,
            "score_percent": int(round(s.score * 100)) if s.score else None,
            "status":       s.status,
            "diseases":     s.diseases,
            "risk_factors": s.risk_factors,
            "aqi":          s.aqi,
            "crime_index":  s.crime_index,
            "weather_temp": s.weather_temp,
            "searched_at":  s.created_at.isoformat() if s.created_at else None,
        }
        for s in searches
    ]
