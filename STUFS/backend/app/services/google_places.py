import requests
import time
import logging
from typing import List, Optional, Dict, Tuple
from pathlib import Path
import json

CACHE_TTL = 60 * 60  # 1 hour
CACHE_FILE = Path(__file__).resolve().parents[1] / "_cache_restaurants.json"

class GooglePlacesService:
    def __init__(self, api_key: str):
        self.api_key = api_key
        self.session = requests.Session()
        self._load_cache()
        self.logger = logging.getLogger("app.google_places")

    def _load_cache(self):
        try:
            if CACHE_FILE.exists():
                self._cache = json.loads(CACHE_FILE.read_text())
            else:
                self._cache = {}
        except Exception:
            self._cache = {}

    def _save_cache(self):
        try:
            CACHE_FILE.write_text(json.dumps(self._cache))
        except Exception:
            pass

    def _cache_get(self, key: str):
        v = self._cache.get(key)
        if not v:
            return None
        if time.time() - v.get("ts", 0) > CACHE_TTL:
            return None
        return v.get("data")

    def _cache_set(self, key: str, data):
        self._cache[key] = {"ts": time.time(), "data": data}
        self._save_cache()

    def _photo_url(self, photo_ref: str, maxwidth: int = 800) -> str:
        return f"https://maps.googleapis.com/maps/api/place/photo?maxwidth={maxwidth}&photoreference={photo_ref}&key={self.api_key}"

    def search_restaurants(self, country: str, city: str, q: Optional[str] = None, limit: int = 20) -> List[Dict]:
        # Geocode city to get a central location
        latlng = self._geocode_city(city=city, country=country)
        if not latlng:
            return []
        lat, lng = latlng

        cache_key = f"nearby::{city},{country}::{q or ''}::{limit}"
        cached = self._cache_get(cache_key)
        if cached:
            return cached

        # Use Nearby Search centered on city center. radius in meters; increase if necessary.
        radius = 10000  # 10km radius
        url = "https://maps.googleapis.com/maps/api/place/nearbysearch/json"
        params = {"key": self.api_key, "location": f"{lat},{lng}", "radius": radius, "type": "restaurant"}
        if q:
            params["keyword"] = q

        results = []
        next_token = None
        attempts = 0
        while len(results) < limit and attempts < 3:
            if next_token:
                params = {"key": self.api_key, "pagetoken": next_token}
                # per Google, need a short delay before using next_page_token
                time.sleep(2)

            resp = self.session.get(url, params=params, timeout=10)
            resp.raise_for_status()
            data = resp.json()
            status = data.get("status")
            if status == "ZERO_RESULTS":
                break
            if status == "OVER_QUERY_LIMIT":
                raise Exception("Google Places: OVER_QUERY_LIMIT")
            if status == "REQUEST_DENIED":
                raise Exception(f"Google Places request denied: {data.get('error_message')}")
            if status not in ("OK", "ZERO_RESULTS"):
                raise Exception(f"Google Places API error: {status}")

            entries = data.get("results", [])
            for r in entries:
                if len(results) >= limit:
                    break
                place_id = r.get("place_id")
                name = r.get("name")
                rating = r.get("rating")
                total_reviews = r.get("user_ratings_total")
                address = r.get("vicinity") or r.get("formatted_address")
                geometry = r.get("geometry", {}).get("location", {})
                plat = geometry.get("lat")
                plng = geometry.get("lng")
                types = r.get("types", [])
                cuisine = ", ".join([t for t in types if t not in ("establishment", "point_of_interest", "food")]) or None
                photo_ref = None
                photos = r.get("photos")
                if photos and isinstance(photos, list):
                    photo_ref = photos[0].get("photo_reference")
                image = self._photo_url(photo_ref) if photo_ref else None

                details = self._fetch_place_details(place_id)

                item = {
                    "id": place_id,
                    "name": name,
                    "image": image or details.get("image"),
                    "rating": rating or details.get("rating"),
                    "total_reviews": total_reviews or details.get("total_reviews"),
                    "cuisine": details.get("cuisine") or cuisine,
                    "address": address or details.get("address"),
                    "lat": plat or details.get("lat"),
                    "lng": plng or details.get("lng"),
                    "phone": details.get("phone"),
                    "website": details.get("website"),
                    "price_level": details.get("price_level"),
                    "open_now": details.get("open_now"),
                }
                results.append(item)

            next_token = data.get("next_page_token")
            if not next_token:
                break
            attempts += 1

        # sort by rating (descending) and return top N
        results = sorted(results, key=lambda r: (-(r.get("rating") or 0), -(r.get("total_reviews") or 0)))[:limit]
        self._cache_set(cache_key, results)
        return results

    def _fetch_place_details(self, place_id: str) -> Dict:
        if not place_id:
            return {}
        cache_key = f"details::{place_id}"
        cached = self._cache_get(cache_key)
        if cached:
            return cached
        url = "https://maps.googleapis.com/maps/api/place/details/json"
        params = {"key": self.api_key, "place_id": place_id, "fields": "formatted_phone_number,website,opening_hours,price_level,review,photos,geometry,formatted_address,name,rating,user_ratings_total"}
        resp = self.session.get(url, params=params, timeout=8)
        resp.raise_for_status()
        d = resp.json().get("result", {})
        photo_ref = None
        photos = d.get("photos")
        if photos and isinstance(photos, list):
            photo_ref = photos[0].get("photo_reference")
        image = self._photo_url(photo_ref) if photo_ref else None
        opening = d.get("opening_hours", {})
        details = {
            "phone": d.get("formatted_phone_number"),
            "website": d.get("website"),
            "price_level": d.get("price_level"),
            "open_now": opening.get("open_now") if isinstance(opening, dict) else None,
            "image": image,
            "rating": d.get("rating"),
            "total_reviews": d.get("user_ratings_total"),
            "address": d.get("formatted_address"),
            "lat": d.get("geometry", {}).get("location", {}).get("lat"),
            "lng": d.get("geometry", {}).get("location", {}).get("lng"),
            "cuisine": None,
        }
        # Try to infer cuisine from types
        types = d.get("types", [])
        if types:
            details["cuisine"] = ", ".join([t for t in types if t not in ("establishment", "point_of_interest", "food")])

        self._cache_set(cache_key, details)
        return details

    def _geocode_city(self, city: str, country: str) -> Optional[Tuple[float, float]]:
        try:
            url = "https://maps.googleapis.com/maps/api/geocode/json"
            params = {"address": f"{city}, {country}", "key": self.api_key}
            resp = self.session.get(url, params=params, timeout=8)
            resp.raise_for_status()
            data = resp.json()
            status = data.get("status")
            if status != "OK":
                return None
            results = data.get("results", [])
            if not results:
                return None
            loc = results[0].get("geometry", {}).get("location", {})
            return (loc.get("lat"), loc.get("lng"))
        except Exception:
            return None
