from sqlalchemy import (
    Column, Integer, String, Float, Boolean, Text, DateTime,
    ForeignKey, Enum, UniqueConstraint, Index, JSON
)
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
import enum

from app.db.session import Base


class UserRole(str, enum.Enum):
    user = "user"
    admin = "admin"


class PropertyType(str, enum.Enum):
    hotel = "hotel"
    restaurant = "restaurant"
    attraction = "attraction"


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    email = Column(String(255), unique=True, index=True, nullable=False)
    username = Column(String(100), unique=True, index=True, nullable=False)
    full_name = Column(String(255), nullable=True)
    hashed_password = Column(String(255), nullable=False)
    avatar_url = Column(String(500), nullable=True)
    bio = Column(Text, nullable=True)
    supabase_id = Column(String(255), unique=True, index=True, nullable=True)
    age = Column(Integer, nullable=True)
    city = Column(String(255), nullable=True)
    country = Column(String(255), nullable=True)
    health_conditions = Column(JSON, default=list)
    safety_score = Column(Float, nullable=True)
    role = Column(Enum(UserRole), default=UserRole.user, nullable=False)
    is_active = Column(Boolean, default=True, nullable=False)
    is_verified = Column(Boolean, default=False, nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())

    reviews = relationship("Review", back_populates="author", cascade="all, delete-orphan")
    bookmarks = relationship("Bookmark", back_populates="user", cascade="all, delete-orphan")
    trips = relationship("Trip", back_populates="user", cascade="all, delete-orphan")
    safety_searches = relationship("SafetySearch", back_populates="user")


class Property(Base):
    __tablename__ = "properties"

    id = Column(Integer, primary_key=True, index=True)
    google_place_id = Column(String(255), unique=True, index=True, nullable=True)
    name = Column(String(500), nullable=False)
    property_type = Column(Enum(PropertyType), nullable=False)
    description = Column(Text, nullable=True)
    address = Column(String(1000), nullable=True)
    city = Column(String(255), nullable=True, index=True)
    country = Column(String(255), nullable=True, index=True)
    latitude = Column(Float, nullable=True)
    longitude = Column(Float, nullable=True)
    phone = Column(String(50), nullable=True)
    website = Column(String(500), nullable=True)
    price_level = Column(Integer, nullable=True)       # 1-4
    google_rating = Column(Float, nullable=True)
    google_reviews_count = Column(Integer, default=0)
    main_photo_url = Column(String(1000), nullable=True)
    photos = Column(JSON, default=list)                # list of photo urls
    amenities = Column(JSON, default=list)
    cuisine_types = Column(JSON, default=list)         # for restaurants
    check_in_time = Column(String(20), nullable=True)  # for hotels
    check_out_time = Column(String(20), nullable=True)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())

    reviews = relationship("Review", back_populates="property", cascade="all, delete-orphan")
    bookmarks = relationship("Bookmark", back_populates="property", cascade="all, delete-orphan")
    trip_items = relationship("TripItem", back_populates="property")

    __table_args__ = (
        Index("ix_properties_city_type", "city", "property_type"),
        Index("ix_properties_latlon", "latitude", "longitude"),
    )


class Review(Base):
    __tablename__ = "reviews"

    id = Column(Integer, primary_key=True, index=True)
    property_id = Column(Integer, ForeignKey("properties.id", ondelete="CASCADE"), nullable=False)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    title = Column(String(500), nullable=False)
    body = Column(Text, nullable=False)
    rating = Column(Float, nullable=False)             # 1.0 - 5.0
    photos = Column(JSON, default=list)
    visit_date = Column(DateTime(timezone=True), nullable=True)
    helpful_count = Column(Integer, default=0)
    is_verified = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())

    property = relationship("Property", back_populates="reviews")
    author = relationship("User", back_populates="reviews")

    __table_args__ = (
        UniqueConstraint("property_id", "user_id", name="uq_review_property_user"),
        Index("ix_reviews_property_rating", "property_id", "rating"),
    )


class Bookmark(Base):
    __tablename__ = "bookmarks"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    property_id = Column(Integer, ForeignKey("properties.id", ondelete="CASCADE"), nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    user = relationship("User", back_populates="bookmarks")
    property = relationship("Property", back_populates="bookmarks")

    __table_args__ = (
        UniqueConstraint("user_id", "property_id", name="uq_bookmark_user_property"),
    )


class Trip(Base):
    __tablename__ = "trips"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    title = Column(String(500), nullable=False)
    description = Column(Text, nullable=True)
    destination_city = Column(String(255), nullable=True)
    start_date = Column(DateTime(timezone=True), nullable=True)
    end_date = Column(DateTime(timezone=True), nullable=True)
    cover_photo_url = Column(String(1000), nullable=True)
    is_public = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())

    user = relationship("User", back_populates="trips")
    items = relationship("TripItem", back_populates="trip", cascade="all, delete-orphan", order_by="TripItem.day_number")


class TripItem(Base):
    __tablename__ = "trip_items"

    id = Column(Integer, primary_key=True, index=True)
    trip_id = Column(Integer, ForeignKey("trips.id", ondelete="CASCADE"), nullable=False)
    property_id = Column(Integer, ForeignKey("properties.id"), nullable=True)
    day_number = Column(Integer, default=1)
    notes = Column(Text, nullable=True)
    order_index = Column(Integer, default=0)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    trip = relationship("Trip", back_populates="items")
    property = relationship("Property", back_populates="trip_items")


class SafetySearch(Base):
    __tablename__ = "safety_searches"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=True)
    city_name = Column(String(255), nullable=False, index=True)
    diseases = Column(JSON, default=list)
    score = Column(Float, nullable=True)
    status = Column(String(20), nullable=True)         # Safe / Moderate / Unsafe
    aqi = Column(Float, nullable=True)
    crime_index = Column(Float, nullable=True)
    weather_temp = Column(Float, nullable=True)
    weather_humidity = Column(Float, nullable=True)
    risk_factors = Column(JSON, default=list)
    aqi_source = Column(String(100), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    user = relationship("User", back_populates="safety_searches")

    __table_args__ = (
        Index("ix_safety_city_score", "city_name", "score"),
    )
