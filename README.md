# DESI OPEN WORLD: UTTAR PRADESH

A fresh 3D open-world action-adventure game built in **Godot 4.8 (GDScript)** for **Android** and **Windows PC**.

- **Protagonist:** **VEERJAAL** — an original fictional hero wearing deep indigo with saffron accents and a flowing gamchha-style scarf.
- **Signature Traversal:** **Dor Shakti** (a glowing kite-string of energy for grappling and swinging) and **Patang Glide**, paired with responsive rooftop parkour.
- **Uttar Pradesh-Inspired Districts:**
  1. **Varanasi-Inspired District** (~500 × 500 m) — Ghats, riverfront, dense lanes, rooftop kite chases, evening diya festival (Phase 4 vertical slice).
  2. **Lucknow-Inspired District** (~500 × 500 m) — Heritage arches, courtyards, public squares, chowk markets, and narrow streets.
  3. **Noida-Inspired District** (~600 × 600 m) — Modern skyline, broad expressways, flyovers, shopping areas, and office towers.
  *(Additional Industrial & Residential modular districts follow in later phases.)*

## Engine & Architecture

- **Godot Version:** `4.8.stable` (`mobile` renderer baseline, physics interpolation enabled, ETC2/ASTC texture compression enabled)
- **Language:** Typed GDScript only (`scripts/core/`, `scripts/ui/`, `scripts/world/`, etc.)
- **Threaded Loading:** `scenes/loading/LoadingCinematic.tscn` uses `ResourceLoader.load_threaded_request` and `ResourceLoader.load_threaded_get_status` with real progress (no fake percentages).
- **Audio Buses:** `Master`, `Music`, `VoiceOver`, `Dialogue`, `SFX`, `Ambience` (`resources/audio/default_bus_layout.tres`).

## Running & Testing Locally

1. Open `project.godot` in **Godot 4.8 stable**.
2. Run the main scene (`scenes/main/Main.tscn`), select a district (**Varanasi**, **Lucknow**, or **Noida**), and click **Launch Test Ground (Threaded Load)**.
3. Run the automated headless smoke test:
   ```powershell
   Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/smoke_test.gd
   ```

## GitHub Workflow

- All work happens on feature branches (`feature/<name>`) via Pull Requests.
- Never push directly to `main`, never force-push, and never commit signing keys or secrets.
- Every PR runs headless smoke tests and builds Windows EXE + Android APK artifacts with size reporting.

## Documentation & Play Store Readiness

- [Implementation Status](docs/IMPLEMENTATION_STATUS.md)
- [Game Design Summary](docs/GAME_DESIGN.md)
- [Build & Export Guide](docs/BUILD_AND_EXPORT.md)
- [Test Plan](docs/TEST_PLAN.md)
- [Asset Licenses Register](docs/ASSET_LICENSES.csv)
- [Audio & Hindi VO Guide](docs/AUDIO_VO_GUIDE.md)
- [Changelog](docs/CHANGELOG.md)
- [Performance Report](docs/PERFORMANCE_REPORT.md)
- [Security & Compliance Audit](docs/SECURITY_AND_COMPLIANCE_AUDIT.md)
- [Privacy & Data Map](docs/PRIVACY_DATA_MAP.md)
- [Privacy Policy](docs/PRIVACY_POLICY.md)
- [Play Store Listing, Data Safety & Content Rating](docs/PLAY_STORE_LISTING.md)
- [Release Gate Checklist](docs/RELEASE_CHECKLIST.md)
