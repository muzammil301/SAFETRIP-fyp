from pydantic import BaseModel, EmailStr, Field, validator
from typing import Optional, List, Any
from datetime import datetime
from enum import Enum


# ─── Auth ─────────────────────────────────────────────────────────────────────

class UserRegister(BaseModel):
    email: EmailStr
    username: str = Field(..., min_length=3, max_length=50)
    full_name: Optional[str] = None
    password: str = Field(..., min_length=6)
    age: Optional[int] = None
    city: Optional[str] = None
    country: Optional[str] = None


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: "UserOut"


class UserOut(BaseModel):
    id: int
    email: str
    username: str
    full_name: Optional[str]
    avatar_url: Optional[str]
    bio: Optional[str]
    age: Optional[int]
    city: Optional[str]
    country: Optional[str]
    safety_score: Optional[float]
    is_verified: bool
    created_at: datetime
    updated_at: Optional[datetime]

    class Config:
        from_attributes = True


class UserUpdate(BaseModel):
    full_name: Optional[str] = None
    bio: Optional[str] = None
    avatar_url: Optional[str] = None
    age: Optional[int] = None
    city: Optional[str] = None
    country: Optional[str] = None
    safety_score: Optional[float] = None


# ─── Property ─────────────────────────────────────────────────────────────────

class PropertyType(str, Enum):
    hotel = "hotel"
    restaurant = "restaurant"
    attraction = "attraction"


class PropertyBase(BaseModel):
    name: str
    property_type: PropertyType
    description: Optional[str] = None
    address: Optional[str] = None
    city: Optional[str] = None
    country: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    phone: Optional[str] = None
    website: Optional[str] = None
    price_level: Optional[int] = Field(None, ge=1, le=4)
    main_photo_url: Optional[str] = None


class PropertyCreate(PropertyBase):
    google_place_id: Optional[str] = None
    photos: List[str] = []
    amenities: List[str] = []
    cuisine_types: List[str] = []
    check_in_time: Optional[str] = None
    check_out_time: Optional[str] = None


class PropertyOut(PropertyCreate):
    id: int
    google_rating: Optional[float]
    google_reviews_count: int
    avg_rating: Optional[float] = None
    review_count: int = 0
    is_bookmarked: bool = False
    created_at: datetime

    class Config:
        from_attributes = True


class PropertyListOut(BaseModel):
    id: int
    name: str
    property_type: str
    city: Optional[str]
    country: Optional[str]
    main_photo_url: Optional[str]
    price_level: Optional[int]
    google_rating: Optional[float]
    avg_rating: Optional[float] = None
    review_count: int = 0
    is_bookmarked: bool = False
    latitude: Optional[float]
    longitude: Optional[float]

    class Config:
        from_attributes = True


# ─── Review ───────────────────────────────────────────────────────────────────

class ReviewCreate(BaseModel):
    title: str = Field(..., min_length=5, max_length=500)
    body: str = Field(..., min_length=20)
    rating: float = Field(..., ge=1.0, le=5.0)
    photos: List[str] = []
    visit_date: Optional[datetime] = None


class ReviewOut(BaseModel):
    id: int
    property_id: int
    title: str
    body: str
    rating: float
    photos: List[str]
    visit_date: Optional[datetime]
    helpful_count: int
    is_verified: bool
    created_at: datetime
    author: UserOut

    class Config:
        from_attributes = True


# ─── Bookmark ─────────────────────────────────────────────────────────────────

class BookmarkOut(BaseModel):
    id: int
    property_id: int
    created_at: datetime
    property: PropertyListOut

    class Config:
        from_attributes = True


# ─── Trip ─────────────────────────────────────────────────────────────────────

class TripItemCreate(BaseModel):
    property_id: Optional[int] = None
    day_number: int = 1
    notes: Optional[str] = None
    order_index: int = 0


class TripCreate(BaseModel):
    title: str = Field(..., min_length=3, max_length=500)
    description: Optional[str] = None
    destination_city: Optional[str] = None
    start_date: Optional[datetime] = None
    end_date: Optional[datetime] = None
    is_public: bool = False


class TripItemOut(BaseModel):
    id: int
    day_number: int
    notes: Optional[str]
    order_index: int
    property: Optional[PropertyListOut]

    class Config:
        from_attributes = True


class TripOut(BaseModel):
    id: int
    title: str
    description: Optional[str]
    destination_city: Optional[str]
    start_date: Optional[datetime]
    end_date: Optional[datetime]
    cover_photo_url: Optional[str]
    is_public: bool
    created_at: datetime
    items: List[TripItemOut] = []

    class Config:
        from_attributes = True


# ─── Safety / ML ──────────────────────────────────────────────────────────────

class SafetyScoreRequest(BaseModel):
    city_name: str = Field(..., min_length=2, max_length=200)
    diseases: List[str] = Field(default=[], description="List of disease slugs from /safety/diseases")


class CityEnvironmentRequest(BaseModel):
    city_name: str = Field(..., min_length=2, max_length=200)


class WeatherOut(BaseModel):
    temp: float
    humidity: float
    wind_speed: float
    uvi: float
    feels_like: Optional[float] = None
    clouds: Optional[float] = None
    rain: Optional[float] = None


class SafetyScoreResponse(BaseModel):
    city: str
    score: float = Field(..., ge=0, le=1)
    status: str                            # Safe / Moderate / Unsafe
    base_score: float
    health_penalty: float
    risks: List[str]
    weather: WeatherOut
    aqi: float
    crime_index: float
    aqi_source: str
    score_percent: int                     # 0-100 for display
    destination_latitude: Optional[float] = None
    destination_longitude: Optional[float] = None


class CityEnvironmentResponse(BaseModel):
    city: str
    weather: WeatherOut
    aqi: float
    crime_index: float
    aqi_source: str
    destination_latitude: Optional[float] = None
    destination_longitude: Optional[float] = None


class CityRankItem(BaseModel):
    rank: int
    city: str
    country: str
    score: float
    status: str
    aqi: float
    crime_index: float


class CityRankResponse(BaseModel):
    diseases: List[str]
    total: int
    results: List[CityRankItem]


class NearbyAlternateItem(BaseModel):
    rank: int
    city: str
    country: str
    score: float = Field(..., ge=0, le=1)
    score_percent: int
    status: str
    distance_km: float
    aqi: float
    crime_index: float
    aqi_source: str
    data_mode: str
    latitude: float
    longitude: float


class NearbyAlternatesResponse(BaseModel):
    city: str
    diseases: List[str]
    radius_km: float
    top_n: int
    total: int
    origin_latitude: Optional[float] = None
    origin_longitude: Optional[float] = None
    results: List[NearbyAlternateItem]


class DiseaseInfo(BaseModel):
    slug: str
    label: str                             # human-readable


# ─── Search ───────────────────────────────────────────────────────────────────

class SearchResponse(BaseModel):
    query: str
    properties: List[PropertyListOut]
    total: int


# ─── Pagination ───────────────────────────────────────────────────────────────

class PaginatedResponse(BaseModel):
    items: List[Any]
    total: int
    page: int
    per_page: int
    pages: int
