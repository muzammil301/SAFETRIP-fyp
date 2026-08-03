from fastapi import APIRouter, Query, HTTPException
from typing import List, Optional, Dict, Any
from pydantic import BaseModel
import logging
import requests

from ...core.config import settings
from ...services.google_places import GooglePlacesService
from ...services.foursquare_places import FoursquareService

router = APIRouter()
logger = logging.getLogger("app.restaurants")


class RestaurantOut(BaseModel):
    id: str
    name: str
    photo: Optional[str] = None
    image: Optional[str] = None
    photos: Optional[List[str]] = None
    rating: Optional[float] = None
    total_reviews: Optional[int] = None
    price: Optional[int] = None
    categories: Optional[List[str]] = None
    address: Optional[str] = None
    distance: Optional[float] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    phone: Optional[str] = None
    website: Optional[str] = None
    open_now: Optional[bool] = None
    hours: Optional[List[str]] = None


class RestaurantsResponse(BaseModel):
    country: str
    city: str
    count: int
    restaurants: List[RestaurantOut]
    provider: Optional[str] = None


@router.get("/restaurants", response_model=RestaurantsResponse, tags=["restaurants"])
def get_restaurants(
    country: str = Query(..., description="The country to search restaurants in."),
    city: str = Query(..., description="The city to search restaurants in."),
    q: Optional[str] = Query(None, description="Optional search term for restaurant names or cuisine."),
    limit: int = Query(20, ge=1, le=50, description="Maximum number of restaurants to return."),
    offset: int = Query(0, ge=0, description="Pagination offset for restaurants."),
) -> Dict[str, Any]:
    country = (country or "").strip()
    city = (city or "").strip()
    if not country:
        raise HTTPException(status_code=400, detail="'country' query parameter is required")
    if not city:
        raise HTTPException(status_code=400, detail="'city' query parameter is required")

    logger.info("/restaurants called country=%s city=%s q=%s limit=%s", country, city, q, limit)

    provider_name = None
    svc = None
    if settings.FOURSQUARE_API_KEY:
        svc = FoursquareService(api_key=settings.FOURSQUARE_API_KEY)
        provider_name = "foursquare"
    elif settings.GOOGLE_PLACES_API_KEY:
        svc = GooglePlacesService(api_key=settings.GOOGLE_PLACES_API_KEY)
        provider_name = "google"
    else:
        logger.error("No external Places API configured")
        raise HTTPException(status_code=500, detail="No external Places API configured on server")

    try:
        results = svc.search_restaurants(country=country, city=city, q=q, limit=limit)
    except requests.HTTPError as exc:
        logger.exception("Places provider HTTP failure")
        raise HTTPException(status_code=502, detail="External Places API returned an error. Please try again later.")
    except Exception as exc:
        logger.exception("Places provider error: %s", exc)
        raise HTTPException(status_code=502, detail="Failed to fetch restaurants from the external provider.")

    if not results:
        logger.warning("No restaurants found for %s, %s", city, country)

    payload = {
        "country": country,
        "city": city,
        "count": len(results),
        "restaurants": results,
        "provider": provider_name,
    }
    logger.debug("/restaurants response count=%s", len(results))
    return payload
