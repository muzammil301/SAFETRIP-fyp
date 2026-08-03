from fastapi import APIRouter, Query
from typing import List, Optional
from pydantic import BaseModel

router = APIRouter()


class RecItem(BaseModel):
    id: int
    name: str
    lat: float
    lng: float
    safety_score: float
    rating: float
    distance_km: Optional[float] = None


@router.get("/recs/restaurants", response_model=List[RecItem], tags=["recommendations"])
def recommend_restaurants(q: Optional[str] = Query(None), lat: Optional[float] = Query(None), lng: Optional[float] = Query(None), k: int = Query(10)):
    """Return a small list of mock restaurant recommendations.

    Replace this implementation with a model-backed inference later.
    """
    # Static sample data — production should load a model and dataset
    sample = [
        {"id": 1, "name": "Green Leaf Bistro", "lat": 40.7128, "lng": -74.0060, "safety_score": 0.95, "rating": 4.6},
        {"id": 2, "name": "Harbor Seafood", "lat": 40.7138, "lng": -74.0050, "safety_score": 0.90, "rating": 4.5},
        {"id": 3, "name": "Skyline Cafe", "lat": 40.7100, "lng": -74.0100, "safety_score": 0.88, "rating": 4.3},
        {"id": 4, "name": "Corner Diner", "lat": 40.7090, "lng": -74.0110, "safety_score": 0.82, "rating": 4.0},
        {"id": 5, "name": "Safe Eats", "lat": 40.7150, "lng": -74.0020, "safety_score": 0.99, "rating": 4.8},
    ]

    # Simple ranking: prefer higher safety_score, then rating
    sorted_list = sorted(sample, key=lambda r: (-r["safety_score"], -r["rating"]))
    return [ {**r, "distance_km": None} for r in sorted_list[:k] ]
