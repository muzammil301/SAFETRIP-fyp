-- ─────────────────────────────────────────────────────────────────────────────
-- SafeTrip — PostgreSQL Schema
-- Run: psql -U postgres -d safetrip -f schema.sql
-- ─────────────────────────────────────────────────────────────────────────────

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ── Users ────────────────────────────────────────────────────────────────────

CREATE TYPE user_role AS ENUM ('user', 'admin');

CREATE TABLE IF NOT EXISTS users (
    id               SERIAL PRIMARY KEY,
    email            VARCHAR(255) UNIQUE NOT NULL,
    username         VARCHAR(100) UNIQUE NOT NULL,
    full_name        VARCHAR(255),
    hashed_password  VARCHAR(255) NOT NULL,
    avatar_url       VARCHAR(500),
    bio              TEXT,
    supabase_id      VARCHAR(255) UNIQUE,
    age              INTEGER,
    city             VARCHAR(255),
    country          VARCHAR(255),
    health_conditions JSONB    DEFAULT '[]',
    safety_score     FLOAT,
    role             user_role    NOT NULL DEFAULT 'user',
    is_active        BOOLEAN      NOT NULL DEFAULT TRUE,
    is_verified      BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_users_email    ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);

-- ── Properties ───────────────────────────────────────────────────────────────

CREATE TYPE property_type AS ENUM ('hotel', 'restaurant', 'attraction');

CREATE TABLE IF NOT EXISTS properties (
    id                    SERIAL PRIMARY KEY,
    google_place_id       VARCHAR(255) UNIQUE,
    name                  VARCHAR(500) NOT NULL,
    property_type         property_type NOT NULL,
    description           TEXT,
    address               VARCHAR(1000),
    city                  VARCHAR(255),
    country               VARCHAR(255),
    latitude              DOUBLE PRECISION,
    longitude             DOUBLE PRECISION,
    phone                 VARCHAR(50),
    website               VARCHAR(500),
    price_level           SMALLINT CHECK (price_level BETWEEN 1 AND 4),
    google_rating         FLOAT,
    google_reviews_count  INTEGER  DEFAULT 0,
    main_photo_url        VARCHAR(1000),
    photos                JSONB    DEFAULT '[]',
    amenities             JSONB    DEFAULT '[]',
    cuisine_types         JSONB    DEFAULT '[]',
    check_in_time         VARCHAR(20),
    check_out_time        VARCHAR(20),
    is_active             BOOLEAN  DEFAULT TRUE,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at            TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_properties_city    ON properties(city);
CREATE INDEX IF NOT EXISTS idx_properties_country ON properties(country);
CREATE INDEX IF NOT EXISTS idx_properties_type    ON properties(property_type);
CREATE INDEX IF NOT EXISTS idx_properties_latlon  ON properties(latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_properties_city_type ON properties(city, property_type);

-- ── Reviews ───────────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS reviews (
    id              SERIAL PRIMARY KEY,
    property_id     INTEGER NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
    user_id         INTEGER NOT NULL REFERENCES users(id)       ON DELETE CASCADE,
    title           VARCHAR(500) NOT NULL,
    body            TEXT         NOT NULL,
    rating          FLOAT        NOT NULL CHECK (rating BETWEEN 1 AND 5),
    photos          JSONB        DEFAULT '[]',
    visit_date      TIMESTAMPTZ,
    helpful_count   INTEGER      DEFAULT 0,
    is_verified     BOOLEAN      DEFAULT FALSE,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ,
    UNIQUE (property_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_reviews_property ON reviews(property_id);
CREATE INDEX IF NOT EXISTS idx_reviews_user     ON reviews(user_id);
CREATE INDEX IF NOT EXISTS idx_reviews_rating   ON reviews(property_id, rating);

-- ── Bookmarks ─────────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS bookmarks (
    id           SERIAL PRIMARY KEY,
    user_id      INTEGER NOT NULL REFERENCES users(id)       ON DELETE CASCADE,
    property_id  INTEGER NOT NULL REFERENCES properties(id)  ON DELETE CASCADE,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, property_id)
);

CREATE INDEX IF NOT EXISTS idx_bookmarks_user ON bookmarks(user_id);

-- ── Trips ─────────────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS trips (
    id                SERIAL PRIMARY KEY,
    user_id           INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title             VARCHAR(500) NOT NULL,
    description       TEXT,
    destination_city  VARCHAR(255),
    start_date        TIMESTAMPTZ,
    end_date          TIMESTAMPTZ,
    cover_photo_url   VARCHAR(1000),
    is_public         BOOLEAN DEFAULT FALSE,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_trips_user ON trips(user_id);

CREATE TABLE IF NOT EXISTS trip_items (
    id           SERIAL PRIMARY KEY,
    trip_id      INTEGER NOT NULL REFERENCES trips(id)       ON DELETE CASCADE,
    property_id  INTEGER          REFERENCES properties(id),
    day_number   SMALLINT DEFAULT 1,
    notes        TEXT,
    order_index  SMALLINT DEFAULT 0,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_trip_items_trip ON trip_items(trip_id);

-- ── Safety Searches ───────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS safety_searches (
    id               SERIAL PRIMARY KEY,
    user_id          INTEGER REFERENCES users(id) ON DELETE SET NULL,
    city_name        VARCHAR(255) NOT NULL,
    diseases         JSONB        DEFAULT '[]',
    score            FLOAT,
    status           VARCHAR(20),
    aqi              FLOAT,
    crime_index      FLOAT,
    weather_temp     FLOAT,
    weather_humidity FLOAT,
    risk_factors     JSONB        DEFAULT '[]',
    aqi_source       VARCHAR(100),
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_safety_city    ON safety_searches(city_name);
CREATE INDEX IF NOT EXISTS idx_safety_user    ON safety_searches(user_id);
CREATE INDEX IF NOT EXISTS idx_safety_score   ON safety_searches(city_name, score);

-- ── Seed: demo properties ─────────────────────────────────────────────────────

INSERT INTO properties (name, property_type, city, country, address, latitude, longitude,
    google_rating, price_level, description, main_photo_url)
VALUES
('Grand Hyatt Bali',   'hotel',      'Bali',      'Indonesia', 'Nusa Dua, Bali',          -8.8009, 115.1736, 4.5, 4, 'Beachfront luxury resort in Nusa Dua with 5 pools.', NULL),
('Marina Bay Sands',   'hotel',      'Singapore', 'Singapore', '10 Bayfront Ave',          1.2834, 103.8607, 4.6, 4, 'Iconic hotel with rooftop infinity pool.', NULL),
('Nobu Restaurant',    'restaurant', 'Dubai',     'UAE',       'Atlantis The Palm, Dubai', 25.1304,  55.1171, 4.4, 4, 'World-renowned Japanese fusion cuisine.', NULL),
('Burj Al Arab',       'hotel',      'Dubai',     'UAE',       'Jumeirah St, Dubai',       25.1412,  55.1853, 4.7, 4, 'The most luxurious hotel in the world.', NULL),
('Novotel Bangkok',    'hotel',      'Bangkok',   'Thailand',  'Siam Square, Bangkok',     13.7461, 100.5347, 4.2, 3, 'Modern hotel in the heart of Bangkok.', NULL),
('Jiro Tokyo',         'restaurant', 'Tokyo',     'Japan',     'Minato, Tokyo',            35.6677, 139.7609, 4.8, 4, 'World-famous sushi omakase experience.', NULL),
('The Peninsula',      'hotel',      'Hong Kong', 'China',     'Salisbury Rd, Tsim Sha Tsui', 22.2951, 114.1720, 4.6, 4, 'Colonial luxury in the heart of Kowloon.', NULL)
ON CONFLICT DO NOTHING;

COMMENT ON TABLE users IS 'SafeTrip registered users';
COMMENT ON TABLE properties IS 'Hotels, restaurants and attractions';
COMMENT ON TABLE safety_searches IS 'User SafeScore search history';
