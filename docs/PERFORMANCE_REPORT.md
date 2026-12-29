# Performance Report — DESI OPEN WORLD: UTTAR PRADESH

## Target Budgets (V2 Spec)
- **Android APK / Download Size:** <= 120 MB (vertical slice), <= 150 MB (full release)
- **Frame Rate:** 60 FPS target on mid-range Android; >= 30 FPS minimum on low-end
- **Render Budgets:** < 300 draw calls, < 200k visible triangles
- **Architecture:** `arm64-v8a`, Mobile renderer (`Forward Mobile`), ETC2/ASTC textures

## Measured Environments

| Platform / Device | OS | Renderer | Resolution | Preset | Scene | Avg FPS | 1% Low | Memory | Status |
|---|---|---|---|---|---|---|---|---|---|
| Dev PC (NVIDIA GeForce RTX 2050) | Windows | Vulkan 1.4.357 (Forward Mobile) | 1280×720 | Default | `Main.tscn`, `LoadingCinematic.tscn`, `World.tscn` | Verified live 30-frame runs | TBD | TBD | **Passed (exit code 0)** |
| Mid-range Android Test Device *(TBD)* | Android (API 36 target) | Forward Mobile | TBD | Medium | Varanasi / Lucknow / Noida | **TBD — measure on real hardware** | TBD | TBD | Pending device test |
| Low-end Android Test Device *(TBD)* | Android | Forward Mobile / Compatibility | TBD | Low | Varanasi / Industrial / Residential | **TBD — measure on real hardware** | TBD | TBD | Pending device test |

## Measured Build Sizes
- **Windows EXE (`DESI_OPEN_WORLD_UP.exe`):** Pending export (Godot 4.8 export templates are not installed on the local dev PC; generated automatically by `.github/workflows/build.yml` on GitHub Actions).
- **Android Debug APK (`DESI_OPEN_WORLD_UP.apk`):** Pending CI artifact (same as above; workflow enforces <= 120 MB gate).

## Known Observations
- `LoadingCinematic.tscn` reported `WARNING: 3 ObjectDB instances were leaked at exit` during rapid `--quit-after 30` shutdown on desktop Vulkan.
- `phase9_atmosphere_audio_districts_test.gd` reported `WARNING: 2 ObjectDB instances were leaked at exit` during headless exit.
- No critical crashes, missing scripts, or broken resource references detected across Phases 1–11.
