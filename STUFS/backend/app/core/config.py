from pydantic_settings import BaseSettings
from typing import List
import os
from pathlib import Path


class Settings(BaseSettings):
    # App
    APP_NAME: str = "SafeTrip"
    ENVIRONMENT: str = "development"
    VERSION: str = "1.0.0"

    # Database
    _db_path = Path(__file__).resolve().parents[2] / "safetrip_local.db"
    DATABASE_URL: str = f"sqlite+aiosqlite:///{_db_path}"
    SYNC_DATABASE_URL: str = f"sqlite:///{_db_path}"

    # Redis
    REDIS_URL: str = "redis://localhost:6379/0"

    # JWT
    SECRET_KEY: str = "change-this-in-production"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 10080  # 7 days

    # External APIs
    OWM_API_KEY: str = ""              # https://openweathermap.org/api — free tier
    WAQI_TOKEN: str = ""               # https://waqi.info/api — World Air Quality Index, free tier
    FOURSQUARE_API_KEY: str = ""       # https://foursquare.com/developers — free, no credit card
    GOOGLE_PLACES_API_KEY: str = ""    # Google Places API key (set in .env)
    IGNAV_API_KEY: str = "ignav_DlomVsCaFFiKxHIqi8OMtzzc4dkfxUs8"   # https://ignav.com — flight pricing API

    # Supabase
    SUPABASE_URL: str = ""
    SUPABASE_ANON_KEY: str = ""
    SUPABASE_PUBLISHABLE_KEY: str = ""
    SUPABASE_SECRET_KEY: str = ""
    SUPABASE_JWKS_URL: str = ""

    # CORS
    BACKEND_CORS_ORIGINS: List[str] = ["http://localhost:3000", "http://localhost:8000"]
    BACKEND_CORS_ORIGIN_REGEX: str = r"^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$"

    # ML model paths (relative to app/ml/)
    ML_DIR: str = os.path.join(os.path.dirname(__file__), "..", "ml")

    class Config:
        env_file = ".env"
        case_sensitive = True
        extra = "allow"


settings = Settings()
