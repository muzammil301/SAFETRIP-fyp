"""
SafeTrip Backend — FastAPI Application
Run with: uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
"""
import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.util import get_remote_address
from slowapi.errors import RateLimitExceeded

from app.core.config import settings
from app.db.session import engine, Base
from app.ml.engine import ml_engine
from app.api.routes import auth, properties, reviews, bookmarks_trips, safety, supabase_auth, recommendations, restaurants, flights

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

limiter = Limiter(key_func=get_remote_address)


@asynccontextmanager
async def lifespan(app: FastAPI):
    # ── Startup ──────────────────────────────────────────────────────────────
    logger.info("Creating database tables …")
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    logger.info("Loading ML inference engine …")
    ml_engine.load(owm_api_key=settings.OWM_API_KEY, waqi_token=settings.WAQI_TOKEN)

    logger.info("SafeTrip backend ready!")
    yield

    # ── Shutdown ─────────────────────────────────────────────────────────────
    logger.info("Shutting down …")
    await engine.dispose()


app = FastAPI(
    title="SafeTrip API",
    description="TripAdvisor-style travel app with AI-powered city safety scoring",
    version=settings.VERSION,
    lifespan=lifespan,
    docs_url="/docs",
    redoc_url="/redoc",
)

# ── Rate limiting ─────────────────────────────────────────────────────────────
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

# ── CORS ──────────────────────────────────────────────────────────────────────
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.BACKEND_CORS_ORIGINS,
    allow_origin_regex=settings.BACKEND_CORS_ORIGIN_REGEX,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ── Global exception handler ──────────────────────────────────────────────────
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled error: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"detail": "An internal error occurred. Please try again."},
    )


# ── Routers ───────────────────────────────────────────────────────────────────
PREFIX = "/api/v1"

app.include_router(auth.router,              prefix=PREFIX)
app.include_router(supabase_auth.router,     prefix=PREFIX)
app.include_router(properties.router,        prefix=PREFIX)
app.include_router(reviews.router,           prefix=PREFIX)
app.include_router(bookmarks_trips.router,   prefix=PREFIX)
app.include_router(safety.router,            prefix=PREFIX)
app.include_router(recommendations.router,  prefix=PREFIX)
app.include_router(restaurants.router,     prefix=PREFIX)
app.include_router(flights.router,         prefix=PREFIX)


# ── Health check ──────────────────────────────────────────────────────────────
@app.get("/health", tags=["health"])
async def health_check():
    return {
        "status":  "ok",
        "app":     settings.APP_NAME,
        "version": settings.VERSION,
        "ml_ready": ml_engine._loaded,
    }


@app.get("/", tags=["root"])
async def root():
    return {
        "message": "Welcome to SafeTrip API",
        "docs":    "/docs",
        "version": settings.VERSION,
    }
