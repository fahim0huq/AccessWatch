<img src="docs/hero-accesswatch.webp" width="100%" alt="AccessWatch map of flooded areas near Chókwè, ranked by urgency">

<a href="https://fahim0huq.github.io/AccessWatch/"><img src="docs/btn-demo.webp" height="44" alt="Open the live demo"></a>

# AccessWatch

Shows who a flood has cut off, and how a team can reach them, using NASA-ISRO NISAR radar.
Built for NASA Space Apps 2026. The current data covers the January 2026 flood around Chókwè and Guija, Mozambique.


## Features

- **Map:** flood extent, cut-off areas, routes, clinics, markets and shelters
- **Who needs help:** areas ranked by urgency, with the vehicle needed (boat, high-clearance truck, on foot)
- **Alerts:** a ready-to-share message for field teams, in English or Portuguese
- **Find care:** the nearest clinic, and whether a safe road route exists

## How it works

1. An analysis notebook compares NISAR scenes from 5 and 17 January 2026 and maps new flooding.
2. `tools/build_bundle.py` checks the results and packs them for the app. If a check fails, the old data stays.
3. The Flutter app reads that bundle and draws the map, rankings and routes.

## Tech

Flutter, Riverpod, GoRouter, flutter_map · Python, GeoPandas, Rasterio · GitHub Actions (analyze, test, build)

## Run it

```bash
cd accesswatch_mobile
flutter pub get
flutter run -d chrome
flutter test
```

## Limits

- Water depth and population are estimates, not measurements.
- The NISAR data is a beta release.
- The aid depot is an assumed location.

Verify on the ground before acting on any result.

## Data

NISAR GCOV, Copernicus DEM, JRC Global Surface Water, OpenStreetMap and WorldPop.
Field descriptions: [docs/SCHEMA.md](docs/SCHEMA.md). Demo script: [docs/DEMO.md](docs/DEMO.md).

## License

MIT
