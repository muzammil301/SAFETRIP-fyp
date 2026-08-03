# SafeTrip 🛫

> **Travel smarter. Travel safer.**  
> A TripAdvisor-style travel app with AI-powered city safety scoring.

---

## Architecture Overview

```
safetrip/
├── backend/          # FastAPI + PostgreSQL + ML Engine
│   ├── app/
│   │   ├── main.py               # App entry point + lifespan
│   │   ├── core/
│   │   │   ├── config.py         # Pydantic settings (.env)
│   │   │   └── security.py       # JWT + bcrypt
│   │   ├── db/
│   │   │   └── session.py        # Async SQLAlchemy engine
│   │   ├── models/
│   │   │   └── models.py         # ORM: User, Property, Review, Bookmark, Trip, SafetySearch
│   │   ├── schemas/
│   │   │   └── schemas.py        # Pydantic request/response models
│   │   ├── api/routes/
│   │   │   ├── auth.py           # Register, login, /me
│   │   │   ├── properties.py     # Hotels, restaurants, search, nearby
│   │   │   ├── reviews.py        # CRUD reviews
│   │   │   ├── bookmarks_trips.py# Bookmarks + trip planner
│   │   │   └── safety.py         # SafeScore endpoints
│   │   └── ml/
│   │       ├── engine.py         # ML inference engine (singleton)
│   │       ├── best_livability_model.pkl
│   │       ├── livability_scaler.pkl
│   │       ├── feature_names.joblib
│   │       ├── disease_mapping.joblib
│   │       ├── all_diseases_list.joblib
│   │       ├── clean_data.csv
│   │       └── health.csv
│   ├── schema.sql                # PostgreSQL DDL
│   ├── requirements.txt
│   ├── Dockerfile
│   └── docker-compose.yml
│
└── frontend/safetrip_app/        # Flutter app
    └── lib/
        ├── main.dart
        ├── theme/app_theme.dart
        ├── models/models.dart
        ├── services/api_service.dart
        ├── providers/providers.dart
        ├── router/app_router.dart
        ├── screens/
        │   ├── splash_screen.dart
        │   ├── auth/             login + register
        │   ├── home/             home feed + main shell
        │   ├── explore/          tabbed grid
        │   ├── property/         detail page
        │   ├── safety/           SafeScore input, result, rankings
        │   ├── profile/          profile, bookmarks, trips
        │   ├── search/           live search
        │   └── review/           write review
        └── widgets/
            ├── property_card.dart
            ├── review_card.dart
            └── shimmer_loader.dart
```

---

## Quick Start

### 1. Backend Setup

#### Prerequisites
- Python 3.11+
- PostgreSQL 15+
- Redis 7+

#### Steps

```bash
cd safetrip/backend

# Create virtual environment
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Configure environment
cp .env .env.local
# Edit .env and fill in:
#   OWM_API_KEY         = your OpenWeatherMap API key
#   GOOGLE_PLACES_API_KEY = your Google Places API key
#   SECRET_KEY          = any long random string
#   DATABASE_URL        = your postgres connection string

# Create PostgreSQL database
psql -U postgres -c "CREATE DATABASE safetrip;"
psql -U postgres -d safetrip -f schema.sql

# Run the server
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

#### Or use Docker Compose (easiest)

```bash
cd safetrip/backend

# Add your API keys to docker-compose.yml environment section, then:
docker-compose up --build
```

API docs available at: **http://localhost:8000/docs**

---

### 2. Flutter App Setup

#### Prerequisites
- Flutter 3.19+ (`flutter --version`)
- Android Studio / VS Code with Flutter plugin
- Android emulator or physical device

#### Steps

```bash
cd safetrip/frontend/safetrip_app

# Install dependencies
flutter pub get

# Set your backend URL
# Edit lib/utils/constants.dart:
#   static const String baseUrl = 'http://10.0.2.2:8000/api/v1';  // Android emulator
#   static const String baseUrl = 'http://localhost:8000/api/v1';  // iOS simulator
#   static const String baseUrl = 'https://your-api.com/api/v1';   // Production

# Run the app
flutter run
```

---

## API Keys Required

| Key | Where to get | Used for |
|-----|-------------|---------|
| `OWM_API_KEY` | [openweathermap.org](https://openweathermap.org/api) | Live AQI / pollution data |
| `GOOGLE_PLACES_API_KEY` | [console.cloud.google.com](https://console.cloud.google.com) | Hotel/restaurant search |

> **Open-Meteo** (weather data) is **completely free** — no API key needed.

---

## SafeScore Feature — How It Works

```
User Input: City + Health Conditions (optional)
        ↓
Step 1: Geocode city → lat/lon (from clean_data.csv)
        ↓
Step 2: Fetch Live Data
  ├── Weather: Open-Meteo API (free)       → temp, humidity, wind, UV, rain, clouds
  └── AQI:    OpenWeatherMap API           → aqi, pm2.5, no2, o3, co
                    ↓ (if API fails)
              Fallback: clean_data.csv     → stored AQI + crime data
        ↓
Step 3: Build 64-feature vector
  [14 env features] + [50 disease binary flags]
        ↓
Step 4: StandardScaler.transform(X)
        ↓
Step 5: MLPRegressor.predict(X_scaled) → score ∈ [0, 1]
        ↓
Step 6: Health penalty (base_score - score_with_diseases)
        ↓
Step 7: Apply health rules from health.csv → risk factors list
        ↓
Output: Score (0–100), Status (Safe/Moderate/Unsafe),
        Weather, AQI, Crime Index, Risk Factors
```

### Score Classification
| Score | Status | Color |
|-------|--------|-------|
| 70–100 | ✅ Safe | Green |
| 40–69  | ⚠️ Moderate | Amber |
| 0–39   | ❌ Unsafe | Red |

---

## REST API Endpoints

```
Auth
  POST   /api/v1/auth/register
  POST   /api/v1/auth/login
  GET    /api/v1/auth/me
  PATCH  /api/v1/auth/me

Properties
  GET    /api/v1/properties          ?type=hotel&city=Dubai&page=1
  GET    /api/v1/properties/search   ?q=Burj
  GET    /api/v1/properties/{id}
  POST   /api/v1/properties
  GET    /api/v1/properties/nearby/list  ?lat=25.2&lon=55.3
  GET    /api/v1/properties/google/search

Reviews
  GET    /api/v1/properties/{id}/reviews
  POST   /api/v1/properties/{id}/reviews
  DELETE /api/v1/reviews/{id}
  POST   /api/v1/reviews/{id}/helpful

Bookmarks
  GET    /api/v1/bookmarks
  POST   /api/v1/bookmarks/{property_id}
  DELETE /api/v1/bookmarks/{property_id}

Trips
  GET    /api/v1/trips
  POST   /api/v1/trips
  GET    /api/v1/trips/{id}
  POST   /api/v1/trips/{id}/items
  DELETE /api/v1/trips/{id}

Safety (SafeScore)
  GET    /api/v1/safety/diseases         All 50 health conditions
  GET    /api/v1/safety/cities           Supported cities (with ?q= filter)
  POST   /api/v1/safety/score            Main prediction endpoint
  GET    /api/v1/safety/rank             City safety ranking
  GET    /api/v1/safety/history          User's past searches
```

---

## Flutter App Screens

| Screen | Route | Description |
|--------|-------|-------------|
| Splash | `/splash` | Animated logo, auth check |
| Login | `/login` | Email/password login |
| Register | `/register` | Account creation |
| Home | `/home` | Feed, categories, featured |
| Explore | `/explore` | Tabbed grid: All/Hotels/Restaurants/Attractions |
| Property Detail | `/property/:id` | Photos, info, amenities, reviews |
| SafeScore | `/safety` | City input + disease selection |
| Safety Result | `/safety/result` | Score gauge, weather, AQI, risks |
| City Rankings | `/safety/rank` | Top 50 safest cities with filter |
| Search | `/search` | Live property search |
| Profile | `/profile` | User info, menu |
| Bookmarks | `/bookmarks` | Saved properties |
| Trips | `/trips` | Trip planner |
| Write Review | `/review/write/:id` | Star rating + text form |

---

## Database Tables

| Table | Description |
|-------|-------------|
| `users` | Registered users with JWT auth |
| `properties` | Hotels, restaurants, attractions |
| `reviews` | User reviews with rating |
| `bookmarks` | User saved properties |
| `trips` | Trip plans |
| `trip_items` | Places within a trip |
| `safety_searches` | SafeScore search history |

---

## Production Deployment

### Backend (Railway / Render / DigitalOcean)
1. Set all environment variables
2. Use `docker-compose up` or deploy Dockerfile directly
3. Set `ENVIRONMENT=production` and change `SECRET_KEY`

### Flutter (App Stores)
1. Update `baseUrl` in `constants.dart` to your production API
2. `flutter build apk --release` for Android
3. `flutter build ios --release` for iOS

---

Built with ❤️ — FastAPI · Flutter · PostgreSQL · Scikit-Learn · Open-Meteo
