from typing import Any, List, Optional

from fastapi import APIRouter, HTTPException, Query
from pydantic import BaseModel

from app.services.flight_service import (
    IgnavError,
    get_airport_by_iata,
    search_airlines,
    search_airports,
    search_flights,
    search_ignav,
)

router = APIRouter(tags=["flights"])


class FlightItem(BaseModel):
    id: str
    airline: Optional[str] = None
    airline_iata: Optional[str] = None
    airline_logo: Optional[str] = None
    flight_number: Optional[str] = None
    departure_airport: Optional[str] = None
    departure_airport_name: Optional[str] = None
    arrival_airport: Optional[str] = None
    arrival_airport_name: Optional[str] = None
    departure_time: Optional[str] = None
    departure_terminal: Optional[str] = None
    arrival_time: Optional[str] = None
    arrival_terminal: Optional[str] = None
    duration: Optional[str] = None
    price: Optional[float] = None
    currency: Optional[str] = None
    stops: int = 0
    layover_details: Optional[Any] = None
    aircraft: Optional[str] = None
    cabin_class: Optional[str] = None
    baggage_allowance: Optional[Any] = None
    booking_status: Optional[str] = None
    booking_link: Optional[str] = None
    flight_date: Optional[str] = None
    score: float

class AirportItem(BaseModel):
    name: Optional[str] = None
    iata: Optional[str] = None
    city: Optional[str] = None
    country: Optional[str] = None
    timezone: Optional[str] = None

class AirlineItem(BaseModel):
    name: Optional[str] = None
    iata: Optional[str] = None
    icao: Optional[str] = None


@router.get("/flights", response_model=List[FlightItem])
def get_flights(
    origin_iata: Optional[str] = Query(None, alias="origin_iata"),
    destination_iata: Optional[str] = Query(None, alias="destination_iata"),
    duration: Optional[str] = Query(None),
    airline: Optional[str] = Query(None),
    passengers: int = Query(1, ge=1, le=9),
    cabin_class: Optional[str] = Query(None),
    limit: int = Query(50, ge=1, le=50),
):
    try:
        if duration:
            return search_flights(
                origin_iata or "",
                destination_iata or "",
                duration,
                airline=airline,
                passengers=passengers,
                cabin_class=cabin_class,
                limit=limit,
            )
        return search_ignav(
            origin=origin_iata,
            destination=destination_iata,
            airline=airline,
            passengers=passengers,
            cabin_class=cabin_class,
            limit=limit,
        )
    except IgnavError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc

@router.get("/flights/airports", response_model=List[AirportItem])
def get_airports(q: Optional[str] = Query(None), iata: Optional[str] = Query(None), limit: int = Query(10, ge=1, le=50)):
    try:
        if iata:
            airport = get_airport_by_iata(iata)
            return [airport] if airport else []
        return search_airports(q, limit=limit)
    except IgnavError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc

@router.get("/flights/airlines", response_model=List[AirlineItem])
def get_airlines(q: Optional[str] = Query(None), limit: int = Query(10, ge=1, le=50)):
    try:
        return search_airlines(q, limit=limit)
    except IgnavError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc
