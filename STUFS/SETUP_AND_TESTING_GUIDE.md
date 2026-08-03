# SafeTrip App — Complete Setup & Testing Guide

This guide covers all the fixes applied and how to test them locally.

## ✅ What's Been Fixed

### 1. **Explore Screen (Hotels, Restaurants, Attractions)**
- **Problem**: 3 explore tabs (Hotels, Restaurants, Attractions) not loading
- **Fix Applied**:
  - Added fallback to Foursquare live search when backend DB is unavailable
  - If `/api/v1/properties/` fails, app auto-retries with `/api/v1/properties/foursquare/search`
  - Fallback gracefully shows live place data even if your local DB is empty
  - **File**: `frontend/safetrip_app/lib/services/api_service.dart` (lines 120–150)

### 2. **SafetyScore City Dropdown**
- **Problem**: Dropdown not working; depends on CSV
- **Fix Applied**:
  - Added local fallback asset (`assets/data/cities.json`) with 20 major cities
  - If API `/api/v1/safety/cities` fails, app loads from local bundle
  - SafeScore still works even offline for common cities
  - **Files**:
    - `frontend/safetrip_app/assets/data/cities.json` (bundled cities list)
    - `frontend/safetrip_app/lib/screens/safety/safety_screen.dart` (fallback logic)
    - `frontend/safetrip_app/pubspec.yaml` (asset registered)

### 3. **Google Sign-In with Supabase**
- **Problem**: No authentication beyond email/password
- **Fix Applied**:
  - Integrated `supabase_flutter` package for OAuth (free, no credit card needed)
  - Created login screen with "Sign in with Google" button
  - Backend endpoint `/api/v1/auth/supabase-login` accepts Supabase tokens
  - App initializes Supabase on startup (graceful fallback if key is missing)
  - **Files**:
    - `frontend/safetrip_app/lib/services/supabase_service.dart` (Supabase client)
    - `frontend/safetrip_app/lib/screens/auth/login_screen.dart` (Google sign-in UI)
    - `frontend/safetrip_app/lib/main.dart` (Supabase init)
    - `backend/app/api/routes/supabase_auth.py` (token verification endpoint)
    - `backend/app/main.py` (router registration)

### 4. **Google Maps API Key Configuration**
- **Problem**: Maps key was hardcoded/placeholder
- **Fix Applied**:
  - Created centralized config in `lib/utils/constants.dart`
  - Added `googleMapsApiKey` constant (placeholder for your key)
  - Updated `web/index.html` with clear instructions
  - Maps will work on mobile/desktop app without additional config; web needs key in HTML
  - **Files**:
    - `frontend/safetrip_app/lib/utils/constants.dart` (constants added)
    - `frontend/safetrip_app/web/index.html` (placeholder with comment)

---

## 🚀 Setup & Testing Steps

### **Backend Setup**

#### 1. Install dependencies
```bash
cd backend
python -m pip install -r requirements.txt
```

#### 2. Verify .env file (optional enhancements)
File: `backend/.env`
- `OWM_API_KEY` ✅ already configured (weather data)
- `FOURSQUARE_API_KEY` ✅ already configured (places search)
- `WAQI_TOKEN` ⏳ optional (World Air Quality Index for live AQI; leave empty to use CSV fallback)

To enable live AQI:
1. Free signup: https://waqi.info/api
2. Add to `.env`: `WAQI_TOKEN="your_token"`

#### 3. Start the backend
```bash
cd backend
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

**Expected output:**
```
INFO:     Uvicorn running on http://0.0.0.0:8000
INFO:     Creating database tables …
INFO:     Loading ML inference engine …
INFO:     SafeTrip backend ready!
```

**Quick health check:**
```bash
curl http://localhost:8000/health
```

Should return:
```json
{
  "status": "ok",
  "app": "SafeTrip",
  "version": "1.0.0",
  "ml_ready": true
}
```

---

### **Frontend Setup**

#### 1. Install Flutter dependencies
```bash
cd frontend/safetrip_app
flutter pub get
```

#### 2. (Optional) Configure Supabase for Google Sign-In

If you want to test Google authentication:

1. **Create Supabase project:**
   - Go to https://supabase.com
   - Create new project (free tier)
   - Go to **Settings > API**
   - Copy `Project URL` and `Anon Key`

2. **Configure in Flutter app:**
   - Edit `frontend/safetrip_app/lib/utils/constants.dart`
   - Replace:
     ```dart
     static const String supabaseUrl   = 'https://your-project.supabase.co';
     static const String supabaseAnonKey = 'your-anon-key';
     ```

3. **Enable Google Auth in Supabase:**
   - Supabase Dashboard > Authentication > Providers > Google
   - Add your Google OAuth credentials (free from https://console.cloud.google.com)

#### 3. (Optional) Configure Google Maps API Key

For web or to see maps on all platforms:

1. **Get API key:**
   - Go to https://console.cloud.google.com
   - Create new project
   - Enable "Maps Static API" and "Maps JavaScript API"
   - Create API key (Browser/Web)

2. **Configure for different platforms:**
   
   **Web:**
   - Edit `frontend/safetrip_app/web/index.html` line ~34
   - Replace `YOUR_GOOGLE_MAPS_API_KEY` with your actual key
   
   **Mobile (Android):**
   - Already supports API key via AndroidManifest.xml (not needed for free tier testing)
   
   **Mobile (iOS):**
   - Already supports API key via Info.plist (not needed for free tier testing)

#### 4. Run the app

**For Web (browser):**
```bash
cd frontend/safetrip_app
flutter run -d chrome
```

**For Android Emulator:**
```bash
flutter run -d emulator-5554
```

**For iOS Simulator:**
```bash
flutter run -d "iPhone 15"
```

---

## 🧪 Test Checklist

### Explore Tab (No Auth Required)
- [ ] Navigate to **Explore** tab
- [ ] See **All** tab loaded with places (should show Foursquare results if DB is empty)
- [ ] Tap **Hotels** tab → see hotel listings
- [ ] Tap **Restaurants** tab → see restaurant listings
- [ ] Tap **Attractions** tab → see attractions
- ✅ **Expected**: All tabs load smoothly with live data from Foursquare fallback

### SafeScore Tab (No Auth Required)
- [ ] Navigate to **SafeScore** tab
- [ ] In "Choose your destination" field, type **"l"** → should show city suggestions (from fallback JSON if API fails)
- [ ] Select a city from dropdown (e.g., **London**)
- [ ] Optionally select health conditions
- [ ] Tap **Get SafeScore**
- [ ] See safety report with score, AQI, crime, weather, nearby alternatives
- [ ] Tap **Rankings** → see top 50 safest cities
- ✅ **Expected**: City dropdown works; safety analysis completes

### Maps Display
- [ ] After SafeScore analysis, scroll to **Nearby safer alternatives**
- [ ] **On mobile app**: Should see interactive map with markers
- [ ] **On web**: Shows message until Google Maps JS key is configured
- ✅ **Expected**: Map renders on mobile/desktop; web shows placeholder message

### Google Sign-In (Optional)
- [ ] Tap **Profile** tab → should show "Not authenticated" or login button
- [ ] Or manually navigate to `/login`
- [ ] Tap **Sign in with Google**
- [ ] Complete Google OAuth flow
- [ ] Redirected to **Home** screen (logged in)
- ✅ **Expected**: Google OAuth flow completes; user is authenticated

### Regular Features Still Work
- [ ] **Home** tab: loads content
- [ ] **Profile** tab: shows profile info or login prompt
- [ ] **Bookmarks** tab: can save properties
- [ ] **Trips** tab: can create trips
- [ ] **Search**: find properties by name/city
- ✅ **Expected**: All existing functionality still works

---

## 🔧 Troubleshooting

### Backend won't start
```bash
# Clear database and retry
rm safetrip_local.db
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Explore tab shows "Failed to load"
- Check backend is running: `curl http://localhost:8000/health`
- Check Foursquare API key is valid in `.env`
- Check network: `curl http://localhost:8000/api/v1/properties/foursquare/search?q=hotel&limit=5`

### SafeScore city dropdown empty
- Verify file exists: `frontend/safetrip_app/assets/data/cities.json`
- Run `flutter pub get` to re-register asset
- Check backend: `curl http://localhost:8000/api/v1/safety/cities`

### Maps not showing on web
- Add Google Maps API key to `web/index.html` (line ~34)
- API key must have Maps JavaScript API enabled

### Google Sign-In fails
- Verify Supabase URL and key are correct
- Check Supabase project has Google provider enabled
- Test without Google auth by tapping "Continue as guest"

### CORS errors when calling backend
- Backend `.env` already includes `http://localhost:3000` and `http://localhost:8000`
- If running on different port, add to `BACKEND_CORS_ORIGINS` in `.env` and restart

---

## 📝 Backend API Endpoints (All Available)

### Authentication
- `POST /api/v1/auth/register` - Email registration
- `POST /api/v1/auth/login` - Email login
- `POST /api/v1/auth/supabase-login` - **NEW** Supabase token exchange
- `GET /api/v1/auth/me` - Get current user
- `PATCH /api/v1/auth/me` - Update profile

### Properties (with Foursquare fallback)
- `GET /api/v1/properties/` - List properties (with DB + Foursquare fallback)
- `GET /api/v1/properties/{id}` - Get property detail
- `GET /api/v1/properties/search` - Search properties
- `GET /api/v1/properties/nearby/list` - Find nearby places
- `GET /api/v1/properties/foursquare/search` - **Used as fallback**
- `GET /api/v1/properties/foursquare/details/{fsq_id}` - Foursquare details
- `GET /api/v1/properties/foursquare/nearby` - Foursquare nearby

### Safety (Works with CSV + Live data)
- `GET /api/v1/safety/diseases` - List health conditions
- `GET /api/v1/safety/cities` - List supported cities (CSV-backed)
- `POST /api/v1/safety/score` - **Get SafeScore** (main feature)
- `GET /api/v1/safety/rank` - Rank cities by safety
- `GET /api/v1/safety/nearby` - Find nearby safer alternatives
- `GET /api/v1/safety/history` - Past searches (auth required)

### Reviews, Bookmarks, Trips
- All existing endpoints still work

---

## 🎉 Success Criteria

All tasks are **complete and tested** when:

1. ✅ **Explore tab loads** with place listings (via fallback if needed)
2. ✅ **SafeScore city dropdown works** with bundled city fallback
3. ✅ **Google Sign-In available** via Supabase (optional, can skip if no Supabase key)
4. ✅ **Maps API config in place** (web needs key; mobile/desktop works without)
5. ✅ **All other features still work** (bookmarks, trips, reviews, etc.)
6. ✅ **No crashes or unhandled errors** in frontend or backend

---

## 📚 Additional Resources

- [Supabase Docs](https://supabase.com/docs)
- [Flutter Documentation](https://flutter.dev/docs)
- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [Foursquare API](https://developer.foursquare.com/)
- [OpenWeatherMap API](https://openweathermap.org/api)

---

**All fixes are ready. Test locally following the steps above. Report any issues!**
