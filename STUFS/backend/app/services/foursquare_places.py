import requests
import time
import logging
from typing import List, Optional, Dict, Any, Tuple
from pathlib import Path
import json

CACHE_TTL = 60 * 60
CACHE_FILE = Path(__file__).resolve().parents[1] / "_cache_foursquare.json"

class FoursquareService:
    BASE = "https://places-api.foursquare.com"
    API_VERSION = "2025-06-17"

    def __init__(self, api_key: str):
        self.api_key = api_key
        self.session = requests.Session()
        self.session.headers.update({
            "Authorization": f"Bearer {self.api_key}",
            "Accept": "application/json",
            "X-Places-Api-Version": self.API_VERSION,
        })
        self.logger = logging.getLogger("app.foursquare")
        self._load_cache()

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

    def _cache_set(self, key: str, data: Any):
        self._cache[key] = {"ts": time.time(), "data": data}
        self._save_cache()

    def _build_photo_url(self, photo_obj: Dict[str, Any], width: int = 800) -> Optional[str]:
        if not photo_obj:
            return None
        prefix = photo_obj.get("prefix")
        suffix = photo_obj.get("suffix")
        if not prefix or not suffix:
            return None
        return f"{prefix}{width}{suffix}"

    def _build_category_icon_url(self, icon_obj: Dict[str, Any], size: int = 120) -> Optional[str]:
        if not icon_obj or not isinstance(icon_obj, dict):
            return None
        prefix = icon_obj.get("prefix")
        suffix = icon_obj.get("suffix")
        if not prefix or not suffix:
            return None
        return f"{prefix}{size}{suffix}"

    def _request_json(self, url: str, params: Optional[Dict[str, Any]] = None, timeout: int = 10, session: Optional[requests.Session] = None) -> Dict[str, Any]:
        session = session or self.session
        response = session.get(url, params=params, timeout=timeout)
        try:
            response.raise_for_status()
        except requests.HTTPError as exc:
            self.logger.warning("Foursquare request failed %s %s %s", url, params, exc)
            raise
        return response.json()

    def _parse_categories(self, categories: List[Dict[str, Any]]) -> List[str]:
        return [c.get("name") for c in categories if isinstance(c, dict) and c.get("name")]

    def _format_address(self, location: Dict[str, Any]) -> Optional[str]:
        if not location:
            return None
        if location.get("formatted_address"):
            return location.get("formatted_address")
        formatted = location.get("formatted")
        if isinstance(formatted, list):
            return ", ".join(formatted)
        if isinstance(formatted, str):
            return formatted
        parts = [location.get(key) for key in ["address", "locality", "region", "country"] if location.get(key)]
        return ", ".join(parts) if parts else None

    def _parse_hours(self, hours_obj: Dict[str, Any]) -> Optional[List[str]]:
        if not isinstance(hours_obj, dict):
            return None
        weekly = hours_obj.get("display")
        if isinstance(weekly, list):
            return [str(line) for line in weekly if line]
        schedule = hours_obj.get("regular")
        if isinstance(schedule, list):
            formatted = []
            for row in schedule:
                if isinstance(row, dict):
                    day = row.get("day")
                    open_times = row.get("open")
                    if day is not None and isinstance(open_times, list):
                        hours = ", ".join([f"{item.get('rendered_time')}" for item in open_times if isinstance(item, dict) and item.get("rendered_time")])
                        if hours:
                            formatted.append(f"{day}: {hours}")
            return formatted if formatted else None
        return None

    def search_restaurants(self, country: str, city: str, q: Optional[str] = None, limit: int = 20, offset: int = 0) -> List[Dict[str, Any]]:
        query = q or "restaurants"
        near = f"{city}, {country}"
        cache_key = f"fsq_search::{query}::{near}::{limit}::{offset}"
        cached = self._cache_get(cache_key)
        if cached:
            return cached

        url = f"{self.BASE}/places/search"
        params: Dict[str, Any] = {"query": query, "near": near, "limit": limit, "offset": offset}
        try:
            data = self._request_json(url, params=params, timeout=10)
        except requests.HTTPError:
            raise
        except Exception as exc:
            self.logger.exception("Failed to fetch restaurant search results")
            raise

        results = data.get("results", [])
        items: List[Dict[str, Any]] = []

        for r in results:
            fsq_id = r.get("fsq_id") or r.get("fsq_place_id")
            if not fsq_id:
                continue
            name = r.get("name")
            location = r.get("location", {}) or {}
            address = self._format_address(location)
            geocodes = r.get("geocodes", {}).get("main", {}) or {}
            lat = geocodes.get("latitude")
            lng = geocodes.get("longitude")
            distance = r.get("distance")
            rating = r.get("rating")
            price = r.get("price")
            stats = r.get("stats") if isinstance(r.get("stats"), dict) else {}
            total_reviews = stats.get("total_ratings") or stats.get("total_reviews")
            hours_obj = r.get("hours") if isinstance(r.get("hours"), dict) else {}
            categories = self._parse_categories(r.get("categories", []))

            photo_urls: List[str] = []
            photos = r.get("photos") if isinstance(r.get("photos"), list) else []
            for photo_obj in photos:
                url = self._build_photo_url(photo_obj, width=800)
                if url:
                    photo_urls.append(url)

            category_icon = None
            category_items = r.get("categories") if isinstance(r.get("categories"), list) else []
            if category_items:
                category_icon = self._build_category_icon_url(category_items[0].get("icon", {}), size=200)

            item = {
                "id": fsq_id,
                "name": name,
                "photo": photo_urls[0] if photo_urls else category_icon,
                "photos": photo_urls if photo_urls else ([category_icon] if category_icon else []),
                "rating": rating,
                "total_reviews": int(total_reviews) if isinstance(total_reviews, int) else None,
                "price": price,
                "categories": categories,
                "address": address,
                "distance": float(distance) if distance is not None else None,
                "latitude": lat,
                "longitude": lng,
                "phone": r.get("tel"),
                "website": r.get("website"),
                "open_now": hours_obj.get("is_open") if isinstance(hours_obj, dict) else None,
                "hours": self._parse_hours(hours_obj),
            }
            items.append(item)

        self._cache_set(cache_key, items)
        return items

    def _fetch_place_details(self, fsq_id: str) -> Dict[str, Any]:
        if not fsq_id:
            return {}
        cache_key = f"fsq_details::{fsq_id}"
        cached = self._cache_get(cache_key)
        if cached:
            return cached

        details: Dict[str, Any] = {}
        url = f"{self.BASE}/places/{fsq_id}"
        params = {"fields": "fsq_id,name,location,geocodes,categories,website,tel,rating,stats,price,hours"}
        try:
            with requests.Session() as session:
                session.headers.update(self.session.headers)
                d = self._request_json(url, params=params, timeout=8, session=session)
                details["phone"] = d.get("tel")
            details["website"] = d.get("website")
            details["price"] = d.get("price")
            details["rating"] = d.get("rating")
            stats = d.get("stats")
            if isinstance(stats, dict):
                total_reviews = stats.get("total_ratings") or stats.get("total_reviews")
                details["total_reviews"] = int(total_reviews) if isinstance(total_reviews, int) else None
            details["categories"] = self._parse_categories(d.get("categories", []))
            details["hours"] = self._parse_hours(d.get("hours", {}))
            details["open_now"] = d.get("hours", {}).get("is_open") if isinstance(d.get("hours"), dict) else None
            details["latitude"] = d.get("geocodes", {}).get("main", {}).get("latitude")
            details["longitude"] = d.get("geocodes", {}).get("main", {}).get("longitude")
            details["address"] = self._format_address(d.get("location", {}))
            photos = d.get("photos") if isinstance(d.get("photos"), list) else []
            if not photos:
                try:
                    p_url = f"{self.BASE}/places/{fsq_id}/photos"
                    photos = session.get(p_url, timeout=6).json()
                except Exception:
                    photos = []

            photo_urls = []
            if photos and isinstance(photos, list):
                for photo_obj in photos:
                    url = self._build_photo_url(photo_obj, width=800)
                    if url:
                        photo_urls.append(url)

            if photo_urls:
                details["photo"] = photo_urls[0]
                details["photos"] = photo_urls
            else:
                category_items = d.get("categories") if isinstance(d.get("categories"), list) else []
                category_icon = self._build_category_icon_url(category_items[0].get("icon", {}), size=400) if category_items else None
                details["photo"] = category_icon
                details["photos"] = [category_icon] if category_icon else []
        except requests.HTTPError as exc:
            self.logger.warning("Failed to fetch details for %s: %s", fsq_id, exc)
        except Exception as exc:
            self.logger.exception("Unexpected error fetching place details for %s", fsq_id)

        self._cache_set(cache_key, details)
        return details
