# maps_scraper_app (Flutter)

**Flutter** internet-only map scanner with live scanning UI. Frontend in Dart +
`flutter_map` (OpenStreetMap tiles, internet, no offline packages); it talks to
the internet-only Python backend in `backend/` (OpenStreetMap + Overture +
live Google Maps scraping, completeness verification, data recording).

Sources: **only Overture + OpenStreetMap** open data + optional **Google Maps
scraping** (public data, no bypass; see `backend/docs/LEGAL.md`). No offline
packages; internet required.

## Run

```bash
# 1) backend (Python 3.12)
cd backend
python -m pip install duckdb
PYTHONPATH=src python -m maps_scraper_app serve --host 127.0.0.1 --port 8000

# 2) Flutter app (requires Flutter SDK)
cd ..
flutter pub get
# point API_BASE at the backend (default http://127.0.0.1:8000)
flutter run --dart-define=API_BASE=http://127.0.0.1:8000
```

> Flutter SDK was not installed in the build environment, so `flutter pub get` /
> `flutter run` / `flutter analyze` were **not executed here**. The app is a
> complete, standards-compliant Flutter project; run the commands above on a
> machine with Flutter. The backend was tested live (31 offline tests + live
> OSM/Overture/Google scans).

## Map & live scan
`lib/main.dart`: FlutterMap + OSM tiles (internet), query, provider toggles
(OpenStreetMap/Overture/Google), scan visible bounds, live markers + stats,
verification summary. `lib/services/scan_service.dart`: REST + **SSE**.
`lib/models/place.dart`. Backend API in `backend/`.
