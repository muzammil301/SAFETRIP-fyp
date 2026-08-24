"""
SafeTrip ML Inference Engine
Loads trained MLPRegressor + StandardScaler + disease mappings at startup.
Fetches live data: AQI from WAQI → Open-Meteo → OpenWeatherMap → clean_data.csv
                   Weather from Open-Meteo (free, no key)
"""
import os
import asyncio
import logging
import re
from typing import Optional
import httpx

try:
    import joblib
    import numpy as np
    import pandas as pd
except Exception:  # pragma: no cover - optional for local development
    joblib = None
    np = None
    pd = None

logger = logging.getLogger(__name__)

ML_DIR = os.path.dirname(__file__)

# ─── AQI Data Source URLs ─────────────────────────────────────────────────────
WAQI_URL = "https://api.waqi.info/feed"
OPEN_METEO_URL = "https://api.open-meteo.com/v1/forecast"
OPEN_METEO_AQI_URL = "https://air-quality-api.open-meteo.com/v1/air-quality"
OWM_AIR_POLL_URL = "http://api.openweathermap.org/data/2.5/air_pollution"

# ─── OWM AQI scale mapping ────────────────────────────────────────────────────
OWM_AQI_MAP = {1: 25, 2: 75, 3: 125, 4: 200, 5: 300}
COMPONENT_SCALE = {"pm2_5": 5.0, "no2": 0.5, "o3": 0.4, "co": 0.01}


def _pm25_to_aqi(pm25: float) -> float:
    """Convert PM2.5 concentration to AQI using EPA breakpoints (matches notebook)."""
    if pm25 is None:
        raise ValueError("PM2.5 value is missing")
    breakpoints = [
        (0.0, 12.0, 0, 50),
        (12.1, 35.4, 51, 100),
        (35.5, 55.4, 101, 150),
        (55.5, 150.4, 151, 200),
        (150.5, 250.4, 201, 300),
        (250.5, 350.4, 301, 400),
        (350.5, 500.4, 401, 500),
    ]
    for c_low, c_high, i_low, i_high in breakpoints:
        if c_low <= pm25 <= c_high:
            return ((i_high - i_low) / (c_high - c_low)) * (pm25 - c_low) + i_low
    return 500.0


def _safe_float(value) -> float:
    """Safely convert to float, return NaN if conversion fails. Logs missing data."""
    if value is None:
        logger.warning("Data value is None, using NaN for prediction")
        return float('nan')
    try:
        return float(value)
    except Exception as e:
        logger.warning(f"Failed to convert value {value} to float: {e}, using NaN")
        return float('nan')


class SafeTripMLEngine:
    """Singleton ML engine. Load once, serve forever."""

    def __init__(self):
        self._model = None
        self._scaler = None
        self._feature_names = None
        self._all_diseases = None
        self._disease_mapping = None
        self._clean_df = None
        self._city_list = []
        self._health_df = None
        self._owm_api_key: str = ""
        self._waqi_token: str = ""
        self._geocode_cache: dict[str, tuple[float, float]] = {}
        self._loaded = False

    def load(self, owm_api_key: str = "", waqi_token: str = ""):
        """Load all model artifacts and datasets. Call once at startup."""
        self._owm_api_key = owm_api_key
        self._waqi_token = waqi_token

        if joblib is None or pd is None or np is None:
            logger.warning("ML dependencies are unavailable; SafeScore will stay disabled.")
            self._loaded = False
            return

        logger.info("Loading ML model artifacts …")
        self._model = joblib.load(os.path.join(ML_DIR, "best_livability_model.pkl"))
        self._scaler = joblib.load(os.path.join(ML_DIR, "livability_scaler.pkl"))
        self._feature_names = joblib.load(os.path.join(ML_DIR, "feature_names.joblib"))
        self._all_diseases = joblib.load(os.path.join(ML_DIR, "all_diseases_list.joblib"))
        self._disease_mapping = joblib.load(os.path.join(ML_DIR, "disease_mapping.joblib"))

        self._clean_df = pd.read_csv(os.path.join(ML_DIR, "clean_data.csv"))
        self._clean_df = self._clean_df.dropna(subset=["city_clean"]).reset_index(drop=True)
        city_series = self._clean_df["city_clean"].astype(str).str.strip()
        city_series = city_series[city_series != ""]
        self._city_list = sorted(city_series.str.title().unique().tolist())

        self._health_df = pd.read_csv(os.path.join(ML_DIR, "health.csv"))

        self._loaded = True
        logger.info(
            f"ML engine ready — model={type(self._model).__name__} "
            f"features={len(self._feature_names)} diseases={len(self._all_diseases)} "
            f"cities={len(self._clean_df):,}"
        )

    # ─── Public helpers ───────────────────────────────────────────────────────

    @property
    def all_diseases(self):
        return self._all_diseases or []

    @staticmethod
    def _normalize_city_key(value: str) -> str:
        key = re.sub(r"[^a-z0-9]+", " ", str(value).lower()).strip()
        return re.sub(r"\s+", " ", key)

    def city_exists(self, city_name: str) -> bool:
        if not self._loaded or self._clean_df is None:
            return False
        key = self._normalize_city_key(city_name)
        matches = self._clean_df[
            self._clean_df["city_clean"].astype(str).map(self._normalize_city_key) == key
        ]
        return not matches.empty

    def list_cities(self) -> list:
        return list(self._city_list) if self._loaded else []

    def _find_city_row(self, city_name: str):
        key = self._normalize_city_key(city_name)
        matches = self._clean_df[
            self._clean_df["city_clean"].astype(str).map(self._normalize_city_key) == key
        ]
        if matches.empty:
            raise ValueError(f"City '{city_name}' not found in dataset")
        return matches.iloc[0]

    def get_city_coordinates(self, city_name: str) -> tuple[float, float]:
        row = self._find_city_row(city_name)
        return float(row["latitude"]), float(row["longitude"])

    async def _geocode_city(self, city_name: str) -> tuple[float, float] | None:
        """Resolve a city to coordinates using the Open-Meteo geocoding API."""
        key = self._normalize_city_key(city_name)
        if key in self._geocode_cache:
            return self._geocode_cache[key]

        params = {
            "name": city_name,
            "count": 1,
            "language": "en",
            "format": "json",
        }
        try:
            async with httpx.AsyncClient(timeout=10) as client:
                r = await client.get("https://geocoding-api.open-meteo.com/v1/search", params=params)
                r.raise_for_status()
            data = r.json()
            results = data.get("results") or []
            if not results:
                return None
            result = results[0]
            lat = _safe_float(result.get("latitude"))
            lon = _safe_float(result.get("longitude"))
            if np is not None and (np.isnan(lat) or np.isnan(lon)):
                return None
            self._geocode_cache[key] = (float(lat), float(lon))
            return self._geocode_cache[key]
        except Exception as exc:
            logger.warning(f"Geocoding failed for {city_name}: {exc}")
            return None

    @staticmethod
    def _haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
        r = 6371.0
        lat1_r, lon1_r, lat2_r, lon2_r = np.radians([lat1, lon1, lat2, lon2])
        dlat = lat2_r - lat1_r
        dlon = lon2_r - lon1_r
        a = np.sin(dlat / 2.0) ** 2 + np.cos(lat1_r) * np.cos(lat2_r) * np.sin(dlon / 2.0) ** 2
        return float(2.0 * r * np.arcsin(np.sqrt(a)))

    @staticmethod
    def _clamp01(value: float) -> float:
        if value is None:
            return 0.0
        return float(np.clip(float(value), 0.0, 1.0))

    @classmethod
    def _normalize_range(cls, value: float, lower: float, upper: float) -> float:
        if value is None or np.isnan(value):
            return 0.0
        if upper <= lower:
            return 0.0
        return cls._clamp01((float(value) - lower) / (upper - lower))

    def _weather_safety_score(self, weather: dict) -> float:
        """Convert weather into a 0-1 desirability score."""
        temp = _safe_float(weather.get("temp"))
        humidity = _safe_float(weather.get("humidity"))
        wind_speed = _safe_float(weather.get("wind_speed"))
        uvi = _safe_float(weather.get("uvi"))
        clouds = _safe_float(weather.get("clouds"))
        rain = _safe_float(weather.get("rain"))

        temp_score = 1.0 - self._clamp01(abs(temp - 22.0) / 18.0)
        humidity_score = 1.0 - self._clamp01(abs(humidity - 50.0) / 50.0)
        wind_score = 1.0 - self._clamp01(wind_speed / 15.0)
        uv_score = 1.0 - self._clamp01(uvi / 11.0)
        cloud_score = 1.0 - self._clamp01(clouds / 100.0)
        rain_score = 1.0 - self._clamp01(rain / 20.0)

        return float(
            0.25 * temp_score
            + 0.15 * humidity_score
            + 0.15 * wind_score
            + 0.25 * uv_score
            + 0.10 * cloud_score
            + 0.10 * rain_score
        )

    def _environment_safety_score(self, city_data: dict, weather: dict) -> float:
        """Compute a directional safety score from environmental conditions."""
        aqi = _safe_float(city_data.get("aqi"))
        crime = _safe_float(city_data.get("crime"))
        safety = _safe_float(city_data.get("safety"))

        aqi_score = 1.0 - self._clamp01(aqi / 300.0)
        crime_score = 1.0 - self._clamp01(crime / 100.0)
        safety_score = self._normalize_range(safety, 0.0, 100.0)
        weather_score = self._weather_safety_score(weather)

        return float(
            0.35 * aqi_score
            + 0.25 * crime_score
            + 0.25 * weather_score
            + 0.15 * safety_score
        )

    def _disease_penalty(self, diseases: list, env: dict) -> float:
        """Translate triggered health risks into a bounded penalty."""
        if not diseases:
            return 0.0

        risks = self._compute_health_risks(diseases, env)
        return float(min(0.35, 0.04 * len(risks) + 0.01 * len(diseases)))

    def _score_city(self, city_data: dict, weather: dict, diseases: list) -> tuple[float, float, float, list]:
        """Return base score, health penalty, final score, and risk factors."""
        env = {**city_data, **weather}
        risks = self._compute_health_risks(diseases, env)
        base_score = self._environment_safety_score(city_data, weather)
        health_penalty = self._disease_penalty(diseases, env)
        score = float(np.clip(base_score - health_penalty, 0.0, 1.0))
        return base_score, health_penalty, score, risks

    # ─── Data acquisition ─────────────────────────────────────────────────────

    async def _fetch_waqi(self, lat: float, lon: float) -> dict:
        """Fetch AQI from World Air Quality Index (WAQI) — primary source."""
        if not self._waqi_token:
            raise ValueError("WAQI_TOKEN not configured")
        
        url = f"{WAQI_URL}/geo:{lat:.4f};{lon:.4f}/"
        params = {"token": self._waqi_token}
        
        async with httpx.AsyncClient(timeout=10) as client:
            r = await client.get(url, params=params)
            r.raise_for_status()
        
        data = r.json()
        if data.get("status") != "ok":
            raise ValueError(f"WAQI returned status={data.get('status')}")
        
        payload = data.get("data", {})
        iaqi = payload.get("iaqi", {})
        
        def extract_component(key: str):
            item = iaqi.get(key)
            return item.get("v") if isinstance(item, dict) else item
        
        return {
            "aqi":    _safe_float(payload.get("aqi")),
            "pm2_5": _safe_float(extract_component("pm25")),
            "no2":   _safe_float(extract_component("no2")),
            "o3":    _safe_float(extract_component("o3")),
            "co":    _safe_float(extract_component("co")),
            "source": "WAQI",
        }

    async def _fetch_open_meteo_aqi(self, lat: float, lon: float) -> dict:
        """Fetch AQI from Open-Meteo Air Quality API — free, no key required."""
        params = {
            "latitude": lat,
            "longitude": lon,
            "hourly": "us_aqi,pm2_5,pm10,carbon_monoxide,nitrogen_dioxide,ozone,sulphur_dioxide,ammonia",
            "timezone": "auto",
        }
        
        async with httpx.AsyncClient(timeout=10) as client:
            r = await client.get(OPEN_METEO_AQI_URL, params=params)
            r.raise_for_status()
        
        data = r.json()
        hourly = data.get("hourly", {})
        
        aqi_values = hourly.get("us_aqi") or hourly.get("european_aqi") or []
        pm25_values = hourly.get("pm2_5") or []
        no2_values = hourly.get("nitrogen_dioxide") or []
        o3_values = hourly.get("ozone") or []
        co_values = hourly.get("carbon_monoxide") or []
        
        aqi = aqi_values[0] if aqi_values else None
        pm25 = pm25_values[0] if pm25_values else None
        
        if aqi is None and pm25 is not None:
            aqi = _pm25_to_aqi(pm25)
        
        if aqi is None:
            raise ValueError("Open-Meteo AQI data missing")
        
        return {
            "aqi":    _safe_float(aqi),
            "pm2_5": _safe_float(pm25),
            "no2":   _safe_float(no2_values[0] if no2_values else None),
            "o3":    _safe_float(o3_values[0] if o3_values else None),
            "co":    _safe_float(co_values[0] if co_values else None),
            "source": "Open-Meteo",
        }

    async def _fetch_owm_aqi(self, lat: float, lon: float) -> dict:
        """Fetch AQI from OpenWeatherMap API."""
        if not self._owm_api_key:
            raise ValueError("OWM_API_KEY not configured")
        
        params = {"lat": lat, "lon": lon, "appid": self._owm_api_key}
        
        async with httpx.AsyncClient(timeout=10) as client:
            r = await client.get(OWM_AIR_POLL_URL, params=params)
            r.raise_for_status()
        
        data = r.json()
        items = data.get("list") or []
        if not items:
            raise ValueError("Empty OWM response")
        
        item = items[0]
        components = item.get("components", {})
        raw_aqi = item.get("main", {}).get("aqi")
        
        if raw_aqi not in OWM_AQI_MAP:
            raise ValueError(f"Unexpected OWM AQI value: {raw_aqi}")
        
        return {
            "aqi":    float(OWM_AQI_MAP[raw_aqi]),
            "pm2_5": _safe_float(components.get("pm2_5")),
            "no2":   _safe_float(components.get("no2")),
            "o3":    _safe_float(components.get("o3")),
            "co":    _safe_float(components.get("co")),
            "source": "OpenWeatherMap",
        }

    async def _get_live_aqi(self, lat: float, lon: float) -> dict:
        """Fetch live AQI with fallback chain: WAQI → Open-Meteo → OWM."""
        fetchers = [
            ("WAQI", self._fetch_waqi),
            ("Open-Meteo", self._fetch_open_meteo_aqi),
            ("OpenWeatherMap", self._fetch_owm_aqi),
        ]
        
        errors = []
        for source_name, fetcher in fetchers:
            try:
                result = await fetcher(lat, lon)
                logger.info(f"AQI fetched from {source_name}")
                return result
            except Exception as exc:
                errors.append(f"{source_name}: {type(exc).__name__}")
                logger.debug(f"AQI fetch failed from {source_name}: {exc}")
        
        logger.warning(f"All live AQI sources failed: {'; '.join(errors)}")
        raise RuntimeError("All AQI sources exhausted, falling back to CSV data")

    async def _get_city_env_data(self, city_name: str) -> dict:
        row = self._find_city_row(city_name)
        lat, lon = float(row["latitude"]), float(row["longitude"])

        geocoded = await self._geocode_city(city_name)
        if geocoded is not None:
            lat, lon = geocoded
            logger.info(f"Using geocoded coordinates for {city_name}: {lat}, {lon}")

        # Default to CSV fallback
        aqi_source = "clean_data.csv (fallback)"
        aqi_data = {
            "aqi":   float(row["AQI Value"]),
            "pm2_5": float(row["PM2.5 AQI Value"]),
            "no2":   float(row["NO2 AQI Value"]),
            "o3":    float(row["Ozone AQI Value"]),
            "co":    float(row["CO AQI Value"]),
        }
        
        # Try live AQI sources
        try:
            live = await self._get_live_aqi(lat, lon)
            aqi_data = live
            aqi_source = f"{live.get('source', 'Live')} API (live)"
        except Exception as exc:
            logger.warning(f"AQI API error ({exc}), using CSV fallback for {city_name}")

        return {
            **aqi_data,
            "crime":      float(row["Crime Index"]),
            "safety":     float(row["Safety Index"]),
            "lat":        lat,
            "lon":        lon,
            "country":    str(row.get("country", "")),
            "aqi_source": aqi_source,
        }

    async def _get_weather(self, lat: float, lon: float) -> dict:
        params = {
            "latitude":  lat,
            "longitude": lon,
            "current":   [
                "temperature_2m", "apparent_temperature",
                "relative_humidity_2m", "wind_speed_10m",
                "uv_index", "cloud_cover", "precipitation",
            ],
            "wind_speed_unit": "ms",
            "timezone": "auto",
        }
        async with httpx.AsyncClient(timeout=10) as client:
            r = await client.get(OPEN_METEO_URL, params=params)
            r.raise_for_status()
        data = r.json()
        c = data["current"]
        return {
            "temp":       c["temperature_2m"],
            "feels_like": c["apparent_temperature"],
            "humidity":   c["relative_humidity_2m"],
            "wind_speed": c["wind_speed_10m"],
            "uvi":        c.get("uv_index",    0),
            "clouds":     c.get("cloud_cover", 0),
            "rain":       c.get("precipitation", 0),
        }

    # ─── Health penalty ───────────────────────────────────────────────────────

    def _compute_health_risks(self, diseases: list, env: dict) -> list:
        risks = []
        col_map = {
            "aqi": "aqi", "pm2_5": "pm2_5", "no2": "no2",
            "temp": "temp", "humidity": "humidity",
            "wind_speed": "wind_speed", "uvi": "uvi",
            "rain": "rain", "co": "co", "o3": "o3",
        }
        for disease in diseases:
            rules = self._health_df[self._health_df["disease"] == disease]
            for _, rule in rules.iterrows():
                feat = rule["feature"]
                env_key = col_map.get(feat)
                if env_key is None:
                    continue
                val = env.get(env_key, 0)
                triggered = (
                    (rule["type"] == "greater" and val > rule["threshold"]) or
                    (rule["type"] == "less"    and val < rule["threshold"])
                )
                if triggered:
                    risks.append(rule["description"])
        return list(dict.fromkeys(risks))[:8]  # dedupe, cap at 8

    # ─── Feature vector ───────────────────────────────────────────────────────

    def _build_feature_vector(self, city_data: dict, weather: dict, diseases: list) -> pd.DataFrame:
        """Build feature vector with safe access to dict keys."""
        base = {
            "aqi":        city_data.get("aqi", float('nan')),
            "pm2_5":      city_data.get("pm2_5", float('nan')),
            "no2":        city_data.get("no2", float('nan')),
            "o3":         city_data.get("o3", float('nan')),
            "co":         city_data.get("co", float('nan')),
            "crime":      city_data.get("crime", float('nan')),
            "safety":     city_data.get("safety", float('nan')),
            "temp":       weather.get("temp", float('nan')),
            "feels_like": weather.get("feels_like", float('nan')),
            "humidity":   weather.get("humidity", float('nan')),
            "wind_speed": weather.get("wind_speed", float('nan')),
            "uvi":        weather.get("uvi", float('nan')),
            "clouds":     weather.get("clouds", float('nan')),
            "rain":       weather.get("rain", float('nan')),
        }
        flags = {f"disease_{d}": 0 for d in self._all_diseases}
        for d in diseases:
            key = f"disease_{d.lower()}"
            if key in flags:
                flags[key] = 1
        row = {**base, **flags}
        return pd.DataFrame([row])[self._feature_names]

    # ─── Classification ───────────────────────────────────────────────────────

    @staticmethod
    def _classify(score: float) -> str:
        if score >= 0.7:
            return "Safe"
        elif score >= 0.4:
            return "Moderate"
        return "Unsafe"

    # ─── Main inference ───────────────────────────────────────────────────────

    async def get_live_city_snapshot(self, city_name: str) -> dict:
        if not self._loaded:
            raise RuntimeError("ML engine not loaded")

        city_data = await self._get_city_env_data(city_name)
        weather = await self._get_weather(city_data["lat"], city_data["lon"])

        return {
            "city": city_name.title(),
            "weather": {
                "temp":       weather["temp"],
                "feels_like": weather["feels_like"],
                "humidity":   weather["humidity"],
                "wind_speed": weather["wind_speed"],
                "uvi":        weather["uvi"],
                "clouds":     weather["clouds"],
                "rain":       weather["rain"],
            },
            "aqi": city_data["aqi"],
            "crime_index": city_data["crime"],
            "aqi_source": city_data["aqi_source"],
            "destination_latitude": city_data["lat"],
            "destination_longitude": city_data["lon"],
        }

    async def predict(self, city_name: str, diseases: list) -> dict:
        if not self._loaded:
            raise RuntimeError("ML engine not loaded")

        snapshot = await self.get_live_city_snapshot(city_name)
        city_data = await self._get_city_env_data(city_name)
        weather = await self._get_weather(city_data["lat"], city_data["lon"])
        base_score, health_penalty, score, risks = self._score_city(city_data, weather, diseases)

        return {
            "city":           city_name.title(),
            "score":          round(score, 4),
            "score_percent":  int(round(score * 100)),
            "status":         self._classify(score),
            "base_score":     round(base_score, 4),
            "health_penalty": round(health_penalty, 4),
            "risks":          risks,
            "weather": {
                "temp":       weather["temp"],
                "feels_like": weather["feels_like"],
                "humidity":   weather["humidity"],
                "wind_speed": weather["wind_speed"],
                "uvi":        weather["uvi"],
                "clouds":     weather["clouds"],
                "rain":       weather["rain"],
            },
            "aqi":        city_data["aqi"],
            "crime_index": city_data["crime"],
            "aqi_source": city_data["aqi_source"],
            "destination_latitude": city_data["lat"],
            "destination_longitude": city_data["lon"],
        }

    async def recommend_nearby_alternates(
        self,
        city_name: str,
        diseases: list,
        top_n: int = 5,
        radius_km: float = 800.0,
        shortlist_n: int = 40,
    ) -> list:
        """Rank nearby alternates using the same inference pipeline as the main score."""
        if not self._loaded:
            raise RuntimeError("ML engine not loaded")

        origin_row = self._find_city_row(city_name)
        origin_lat = float(origin_row["latitude"])
        origin_lon = float(origin_row["longitude"])

        shortlist_n = max(5, min(int(shortlist_n), 200))
        city_key = self._normalize_city_key(city_name)

        candidates = self._clean_df[[
            "city",
            "country",
            "latitude",
            "longitude",
            "AQI Value",
            "Crime Index",
            "Safety Index",
        ]].dropna(subset=["latitude", "longitude"]).copy()

        candidates = candidates[
            candidates["city"].astype(str).map(self._normalize_city_key) != city_key
        ].copy()

        if candidates.empty:
            return []

        latitudes = candidates["latitude"].astype(float).to_numpy()
        longitudes = candidates["longitude"].astype(float).to_numpy()
        lat1 = np.radians(origin_lat)
        lon1 = np.radians(origin_lon)
        lat2 = np.radians(latitudes)
        lon2 = np.radians(longitudes)
        dlat = lat2 - lat1
        dlon = lon2 - lon1
        a = np.sin(dlat / 2.0) ** 2 + np.cos(lat1) * np.cos(lat2) * np.sin(dlon / 2.0) ** 2
        candidates["distance_km"] = 2.0 * 6371.0 * np.arcsin(np.sqrt(a))

        candidates = candidates[candidates["distance_km"] <= float(radius_km)].copy()
        if candidates.empty:
            return []

        weather_proxy = {
            "temp": 25.0,
            "feels_like": 25.0,
            "humidity": 60.0,
            "wind_speed": 3.0,
            "uvi": 5.0,
            "clouds": 30.0,
            "rain": 0.0,
        }

        scored_rows = []
        for _, row in candidates.iterrows():
            city_data = {
                "aqi": float(row["AQI Value"]),
                "crime": float(row["Crime Index"]),
                "safety": float(row["Safety Index"]),
            }
            base_score, health_penalty, score, _ = self._score_city(city_data, weather_proxy, diseases)
            scored_rows.append({
                "rank": len(scored_rows) + 1,
                "city": str(row["city"]),
                "country": str(row["country"]),
                "score": round(float(score), 4),
                "score_percent": int(round(float(score) * 100)),
                "status": self._classify(score),
                "distance_km": round(float(row["distance_km"]), 1),
                "aqi": round(float(row["AQI Value"]), 1),
                "crime_index": round(float(row["Crime Index"]), 1),
                "aqi_source": "Dataset",
                "data_mode": "Ranked dataset",
                "latitude": float(row["latitude"]),
                "longitude": float(row["longitude"]),
            })

        if not scored_rows:
            return []

        scored_rows = sorted(scored_rows, key=lambda item: (-item["score"], item["distance_km"]))
        for idx, item in enumerate(scored_rows, start=1):
            item["rank"] = idx
        return scored_rows[: int(top_n)]

    async def rank_cities(self, diseases: list, top_n: int = 50) -> list:
        """Batch predict all cities using CSV data + weather proxy (fast)."""
        if not self._loaded:
            raise RuntimeError("ML engine not loaded")

        weather_proxy = {
            "temp": 25.0, "feels_like": 25.0, "humidity": 60.0,
            "wind_speed": 3.0, "uvi": 5.0, "clouds": 30.0, "rain": 0.0,
        }
        rows = []
        for _, city_row in self._clean_df.iterrows():
            rows.append({
                "aqi":    float(city_row["AQI Value"]),
                "pm2_5":  float(city_row["PM2.5 AQI Value"]),
                "no2":    float(city_row["NO2 AQI Value"]),
                "o3":     float(city_row["Ozone AQI Value"]),
                "co":     float(city_row["CO AQI Value"]),
                "crime":  float(city_row["Crime Index"]),
                "safety": float(city_row["Safety Index"]),
                **weather_proxy,
            })

        scored = []
        for idx, row in enumerate(rows):
            base_score, health_penalty, score, _ = self._score_city(row, weather_proxy, diseases)
            scored.append({
                "rank": idx + 1,
                "city": str(self._clean_df.iloc[idx]["city"]),
                "country": str(self._clean_df.iloc[idx]["country"]),
                "score": score,
                "base_score": base_score,
                "health_penalty": health_penalty,
                "status": self._classify(score),
                "aqi": round(float(self._clean_df.iloc[idx]["AQI Value"]), 1),
                "crime_index": round(float(self._clean_df.iloc[idx]["Crime Index"]), 1),
            })

        ranking = pd.DataFrame(scored).sort_values("score", ascending=False).head(top_n).reset_index(drop=True)

        results = []
        for i, row in ranking.iterrows():
            results.append({
                "rank":        i + 1,
                "city":        str(row["city"]),
                "country":     str(row["country"]),
                "score":       round(float(row["score"]), 4),
                "status":      row["status"],
                "aqi":         round(float(row["aqi"]), 1),
                "crime_index": round(float(row["crime_index"]), 1),
            })
        return results


# Global singleton
ml_engine = SafeTripMLEngine()
