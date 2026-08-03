from __future__ import annotations

import csv
import logging
import os
import re
from datetime import datetime, timedelta
from pathlib import Path
from typing import Any, Dict, List, Optional
from urllib.parse import quote_plus

import httpx

from app.core.config import settings

logger = logging.getLogger(__name__)

IGNAV_BASE_URL = "https://ignav.com/api"

AIRPORTS_CSV_PATH = Path(__file__).resolve().parents[2] / "AIRPORTs" / "airport.csv"
AIRPORTS_DATA: List[Dict[str, Any]] = []
AIRPORTS_BY_IATA: Dict[str, Dict[str, Any]] = {}


class IgnavError(Exception):
    pass


DURATION_MAP: Dict[str, int] = {
    "1 week": 7,
    "2 weeks": 14,
    "1 month": 30,
    "3 months": 90,
    "1w": 7,
    "2w": 14,
    "1m": 30,
    "3m": 90,
}

SAMPLE_AIRLINES = [
    {"name": "Emirates", "iata": "EK", "icao": "UAE"},
    {"name": "Pakistan International Airlines", "iata": "PK", "icao": "PIA"},
    {"name": "Qatar Airways", "iata": "QR", "icao": "QTR"},
]

def _parse_duration_minutes(value: Optional[Any]) -> Optional[int]:
    if value is None:
        return None
    if isinstance(value, int):
        return value
    if isinstance(value, float):
        return int(value)
    if isinstance(value, str):
        text = value.strip().lower()
        if not text:
            return None
        if "h" in text and "m" in text:
            parts = text.replace("hours", "h").replace("hour", "h").replace("minutes", "m").replace("minute", "m")
            left, right = None, None
            for token in parts.split():
                if token.endswith("h"):
                    left = int(token[:-1])
                elif token.endswith("m"):
                    right = int(token[:-1])
            if left is not None:
                return left * 60 + (right or 0)
        if text.isdigit():
            return int(text)
    return None


def _to_currency(value: Any) -> Optional[float]:
    if value is None:
        return None
    if isinstance(value, (int, float)):
        return float(value)
    if isinstance(value, str):
        try:
            return float(value)
        except ValueError:
            return None
    return None


def _score_flight(item: Dict[str, Any]) -> float:
    price = _to_currency(item.get("price"))
    duration = _parse_duration_minutes(item.get("duration"))
    stops = item.get("stops") or 0
    if isinstance(stops, str):
        try:
            stops = int(stops)
        except ValueError:
            stops = 0

    score = 100.0
    if price is not None:
        score -= min(price / 8.0, 35.0)
    if duration is not None:
        score -= min(duration / 60.0, 20.0)
    score -= min(float(stops) * 10.0, 25.0)
    return round(max(score, 10.0), 2)


def _normalize_flight(item: Dict[str, Any], origin: Optional[str] = None, destination: Optional[str] = None) -> Dict[str, Any]:
    departure = item.get("departure") or {}
    arrival = item.get("arrival") or {}
    airline = item.get("airline") or {}
    flight = item.get("flight") or {}
    aircraft = item.get("aircraft") or {}
    baggage = item.get("baggage") or item.get("bags") or {}
    price_value = item.get("price") or item.get("fare") or {}

    flight_number = flight.get("number") or item.get("flight_number") or flight.get("iata") or ""
    flight_date = item.get("flight_date") or flight.get("date") or item.get("date") or ""

    price = _to_currency(item.get("price"))
    if price is None and isinstance(price_value, dict):
        price = _to_currency(price_value.get("amount")) or _to_currency(price_value.get("total"))

    duration_value = item.get("duration") or item.get("flight_time") or item.get("travel_time")
    duration_text = duration_value if isinstance(duration_value, str) else None
    if duration_text is None:
        duration_minutes = _parse_duration_minutes(duration_value)
        if duration_minutes is not None:
            hours, mins = divmod(duration_minutes, 60)
            duration_text = f"{hours}h {mins}m"

    departure_time = None
    if isinstance(departure, dict):
        departure_time = departure.get("scheduled") or departure.get("estimated") or departure.get("actual") or departure.get("time")
    arrival_time = None
    if isinstance(arrival, dict):
        arrival_time = arrival.get("scheduled") or arrival.get("estimated") or arrival.get("actual") or arrival.get("time")

    departure_airport_code = (departure.get("iata") if isinstance(departure, dict) else None) or origin
    arrival_airport_code = (arrival.get("iata") if isinstance(arrival, dict) else None) or destination
    departure_label = (departure.get("airport") if isinstance(departure, dict) else None) or _get_airport_label(departure_airport_code)
    arrival_label = (arrival.get("airport") if isinstance(arrival, dict) else None) or _get_airport_label(arrival_airport_code)
    booking_link = _build_booking_link(
        departure_airport_code,
        arrival_airport_code,
        airline.get("name") if isinstance(airline, dict) else str(airline or ""),
        flight_number,
    )

    return {
        "id": item.get("id") or f"{origin or ''}-{destination or ''}-{flight_number}",
        "airline": airline.get("name") if isinstance(airline, dict) else airline,
        "airline_iata": airline.get("iata") if isinstance(airline, dict) else None,
        "airline_logo": airline.get("logo") if isinstance(airline, dict) else None,
        "flight_number": flight_number,
        "departure_airport": departure_airport_code,
        "arrival_airport": arrival_airport_code,
        "departure_airport_name": departure_label,
        "arrival_airport_name": arrival_label,
        "departure_time": departure_time,
        "departure_terminal": departure.get("terminal") if isinstance(departure, dict) else None,
        "arrival_time": arrival_time,
        "arrival_terminal": arrival.get("terminal") if isinstance(arrival, dict) else None,
        "duration": duration_text,
        "price": price,
        "currency": item.get("currency") or (price_value.get("currency") if isinstance(price_value, dict) else None),
        "stops": item.get("stops") or item.get("number_of_stops") or 0,
        "layover_details": item.get("layovers") or item.get("layover") or item.get("connection") or None,
        "aircraft": aircraft.get("model") if isinstance(aircraft, dict) else aircraft,
        "cabin_class": item.get("cabin_class") or item.get("cabin") or item.get("travel_class"),
        "baggage_allowance": baggage if isinstance(baggage, str) else baggage.get("allowance") if isinstance(baggage, dict) else None,
        "booking_status": item.get("booking_status") or item.get("flight_status") or item.get("status"),
        "flight_date": flight_date,
        "booking_link": booking_link,
        "score": _score_flight(item),
    }


def _normalize_airport(item: Dict[str, Any]) -> Dict[str, Any]:
    return {
        "name": item.get("name"),
        "iata": item.get("iata"),
        "city": item.get("city"),
        "country": item.get("country_name") or item.get("country"),
        "timezone": item.get("timezone"),
    }


def _normalize_airline(item: Dict[str, Any]) -> Dict[str, Any]:
    return {
        "name": item.get("name"),
        "iata": item.get("iata"),
        "icao": item.get("icao"),
    }


def _get_airport_label(iata: Optional[str]) -> Optional[str]:
    if not iata:
        return None
    airport = get_airport_by_iata(iata)
    if not airport:
        return iata
    name = airport.get("name") or ""
    city = airport.get("city") or ""
    country = airport.get("country") or ""
    return f"{name} ({iata}) - {city}, {country}".strip(" -,")


def _build_booking_link(origin: str, destination: str, airline: str, flight_number: str) -> str:
    source = quote_plus(f"book {flight_number} {origin} {destination} {airline}".strip())
    return f"https://www.google.com/search?q={source}"


def _parse_duration_days(value: Optional[str]) -> Optional[int]:
    if not value:
        return None
    normalized = value.strip().lower()
    if normalized in DURATION_MAP:
        return DURATION_MAP[normalized]
    return None


def _build_search_dates(days: int, max_requests: int = 4) -> List[str]:
    today = datetime.utcnow().date()
    if days <= 0:
        return []
    if days <= max_requests:
        return [(today + timedelta(days=i)).isoformat() for i in range(days)]

    step = max(1, days // max_requests)
    dates = [today + timedelta(days=i) for i in range(0, days, step)]
    last_day = today + timedelta(days=days - 1)
    if dates[-1] != last_day:
        dates.append(last_day)
    return [d.isoformat() for d in dates[:max_requests]]


def _get_ignav_api_key() -> str:
    return (settings.IGNAV_API_KEY or os.getenv("IGNAV_API_KEY") or "").strip()


def _format_duration_minutes(value: Optional[Any]) -> Optional[str]:
    if value is None:
        return None
    if isinstance(value, str) and value.isdigit():
        value = int(value)
    if isinstance(value, (int, float)):
        minutes = int(value)
        hours, mins = divmod(minutes, 60)
        if hours > 0:
            return f"{hours}h {mins}m"
        return f"{mins}m"
    return None


def _normalize_ignav_itinerary(item: Dict[str, Any], origin: Optional[str] = None, destination: Optional[str] = None) -> Dict[str, Any]:
    price = item.get("price") or {}
    outbound = item.get("outbound") or {}
    segments = outbound.get("segments") or []
    first_segment = segments[0] if segments else {}

    flight_number = first_segment.get("flight_number") or ""
    departure_airport_code = first_segment.get("departure_airport") or origin
    arrival_airport_code = first_segment.get("arrival_airport") or destination
    departure_time = first_segment.get("departure_time_local") or first_segment.get("departure_time_utc")
    arrival_time = first_segment.get("arrival_time_local") or first_segment.get("arrival_time_utc")
    duration_text = _format_duration_minutes(outbound.get("duration_minutes"))
    stops = max(0, len(segments) - 1)

    return {
        "id": item.get("ignav_id") or f"{origin or ''}-{destination or ''}-{flight_number}-{stops}",
        "airline": outbound.get("carrier") or first_segment.get("operating_carrier_name"),
        "flight_number": flight_number,
        "departure_airport": departure_airport_code,
        "arrival_airport": arrival_airport_code,
        "departure_airport_name": _get_airport_label(departure_airport_code),
        "arrival_airport_name": _get_airport_label(arrival_airport_code),
        "departure_time": departure_time,
        "arrival_time": arrival_time,
        "duration": duration_text,
        "price": _to_currency(price.get("amount")),
        "currency": price.get("currency"),
        "stops": stops,
        "cabin_class": item.get("cabin_class") or outbound.get("cabin_class"),
        "booking_link": None,
        "score": _score_flight({
            "price": _to_currency(price.get("amount")),
            "duration": duration_text,
            "stops": stops,
        }),
    }


def search_ignav(
    origin: Optional[str] = None,
    destination: Optional[str] = None,
    date: Optional[str] = None,
    airline: Optional[str] = None,
    passengers: Optional[int] = None,
    cabin_class: Optional[str] = None,
    limit: int = 10,
) -> List[Dict[str, Any]]:
    api_key = _get_ignav_api_key()
    if not api_key:
        raise IgnavError("Ignav API key is not configured. Add IGNAV_API_KEY to your environment or .env file.")

    if not origin or not destination:
        raise IgnavError("Origin and destination IATA codes are required for Ignav flight search.")

    payload: Dict[str, Any] = {
        "origin": origin.upper(),
        "destination": destination.upper(),
    }
    if date:
        parsed_date = _parse_iso_date(date)
        if parsed_date is None:
            raise IgnavError("Invalid flight date format. Use YYYY-MM-DD.")
        payload["departure_date"] = parsed_date
    if passengers is not None:
        payload["adults"] = max(1, int(passengers))
    if cabin_class:
        payload["cabin_class"] = cabin_class
    if airline:
        airline_filter = airline.strip().upper()
        if len(airline_filter) == 2 and airline_filter.isalpha():
            payload["airlines_include"] = [airline_filter]

    headers = {
        "X-Api-Key": api_key,
        "Content-Type": "application/json",
    }

    try:
        response = httpx.post(f"{IGNAV_BASE_URL}/fares/one-way", json=payload, headers=headers, timeout=15)
    except httpx.RequestError as exc:
        raise IgnavError(f"Ignav request failed: {exc}") from exc

    if response.status_code != 200:
        message = response.text
        try:
            payload_data = response.json()
            message = payload_data.get("message") or payload_data.get("error") or message
        except Exception:
            pass
        raise IgnavError(f"Ignav request failed with status {response.status_code}: {message}")

    data = response.json()
    itineraries = data.get("itineraries") or []
    normalized = [_normalize_ignav_itinerary(item, origin=origin, destination=destination) for item in itineraries]
    normalized.sort(key=lambda item: item.get("score", 0), reverse=True)
    return normalized[:limit]


def search_flights(
    origin_iata: str,
    destination_iata: str,
    duration: str,
    *,
    airline: Optional[str] = None,
    passengers: Optional[int] = None,
    cabin_class: Optional[str] = None,
    limit: int = 50,
) -> List[Dict[str, Any]]:
    if not origin_iata or not destination_iata:
        raise IgnavError("Origin and destination IATA codes are required.")

    origin = origin_iata.strip().upper()
    destination = destination_iata.strip().upper()
    if origin == destination:
        raise IgnavError("Origin and destination must be different airports.")

    duration_days = _parse_duration_days(duration)
    if duration_days is None:
        raise IgnavError(
            "Duration must be one of: 1 Week, 2 Weeks, 1 Month, 3 Months."
        )

    dates = _build_search_dates(duration_days)
    results: List[Dict[str, Any]] = []
    seen_keys = set()
    for travel_date in dates:
        try:
            flights = search_ignav(
                origin=origin,
                destination=destination,
                date=travel_date,
                airline=airline,
                passengers=passengers,
                cabin_class=cabin_class,
                limit=limit,
            )
        except IgnavError as exc:
            logger.warning("Ignav flight search failed for %s: %s", travel_date, exc)
            continue

        for flight in flights:
            flight_number = flight.get("flight_number") or ""
            key = (flight_number, flight.get("departure_time"), flight.get("arrival_time"))
            if key in seen_keys:
                continue
            seen_keys.add(key)
            results.append({
                **flight,
                "departure_airport": origin,
                "arrival_airport": destination,
                "departure_airport_name": flight.get("departure_airport_name") or _get_airport_label(origin),
                "arrival_airport_name": flight.get("arrival_airport_name") or _get_airport_label(destination),
                "booking_link": flight.get("booking_link") or _build_booking_link(origin, destination, flight.get("airline", ""), flight_number),
            })
            if len(results) >= limit:
                break
        if len(results) >= limit:
            break

    return results[:limit]


def load_airports() -> List[Dict[str, Any]]:
    global AIRPORTS_DATA, AIRPORTS_BY_IATA
    if AIRPORTS_DATA:
        return AIRPORTS_DATA

    airports: List[Dict[str, Any]] = []
    try:
        with AIRPORTS_CSV_PATH.open("r", encoding="utf-8", newline="") as csvfile:
            reader = csv.DictReader(csvfile)
            for row in reader:
                airport = {
                    "identifier": (row.get("identifier") or "").strip(),
                    "iata": (row.get("iata_code") or "").strip().upper() or None,
                    "icao": (row.get("icao_code") or "").strip().upper() or None,
                    "name": (row.get("name") or "").strip(),
                    "type": (row.get("type") or "").strip(),
                    "latitude": row.get("latitude"),
                    "longitude": row.get("longitude"),
                    "elevation": row.get("elevation"),
                    "country": (row.get("country_code") or "").strip(),
                    "region": (row.get("region_code") or "").strip(),
                    "city": (row.get("municipality") or "").strip(),
                    "timezone": (row.get("time_zone") or "").strip(),
                }
                airports.append(airport)
    except FileNotFoundError:
        logger.error("Airport CSV not found: %s", AIRPORTS_CSV_PATH)
    except Exception as exc:
        logger.exception("Failed to load airports from CSV: %s", exc)

    AIRPORTS_DATA = airports
    AIRPORTS_BY_IATA = {
        airport["iata"]: airport
        for airport in airports
        if airport.get("iata")
    }
    return AIRPORTS_DATA


def search_airports(query: Optional[str] = None, limit: int = 50) -> List[Dict[str, Any]]:
    airports = load_airports()
    if not query:
        return airports[:limit]

    q = query.strip().lower()
    results: List[Dict[str, Any]] = []
    for airport in airports:
        if any(
            q in str(airport.get(field, "") or "").lower()
            for field in ["iata", "icao", "name", "city", "country", "region", "identifier"]
        ):
            results.append(airport)
            if len(results) >= limit:
                break
    return results


def get_airport_by_iata(iata: str) -> Optional[Dict[str, Any]]:
    if not iata:
        return None
    load_airports()
    return AIRPORTS_BY_IATA.get(iata.strip().upper())


def _airport_search_fallback(name: Optional[str] = None) -> List[Dict[str, Any]]:
    return search_airports(name)


def search_airlines(name: Optional[str] = None, limit: int = 10) -> List[Dict[str, Any]]:
    if not name:
        return [_normalize_airline(item) for item in SAMPLE_AIRLINES[:limit]]
    query = name.strip().lower()
    return [
        _normalize_airline(item)
        for item in SAMPLE_AIRLINES
        if query in item.get("name", "").lower()
        or query in item.get("iata", "").lower()
    ][:limit]


def _parse_iso_date(value: Optional[str]) -> Optional[str]:
    if not value:
        return None
    text = value.strip()
    if not text:
        return None
    if re.match(r'^\d{4}-\d{2}-\d{2}$', text):
        return text
    try:
        return datetime.fromisoformat(text).date().isoformat()
    except ValueError:
        pass
    for fmt in ['%a, %b %d, %Y', '%b %d, %Y', '%d %b %Y', '%Y/%m/%d']:
        try:
            return datetime.strptime(text, fmt).date().isoformat()
        except ValueError:
            continue
    return None


def _normalize_route(item: Dict[str, Any]) -> Dict[str, Any]:
    departure = item.get("departure") or {}
    arrival = item.get("arrival") or {}
    return {
        "departure_airport": departure.get("iata"),
        "arrival_airport": arrival.get("iata"),
        "airline": item.get("airline"),
        "flight_number": item.get("flight_number"),
    }


