# Performance Report — DESI OPEN WORLD: UTTAR PRADESH

## Target Budgets (V2 Spec)
- **Android APK / Download Size:** <= 120 MB (vertical slice), <= 150 MB (full release)
- **Frame Rate:** 60 FPS target on mid-range Android; >= 30 FPS minimum on low-end
- **Render Budgets:** < 300 draw calls, < 200k visible triangles
- **Architecture:** `arm64-v8a`, Mobile renderer (`Forward Mobile`), ETC2/ASTC textures

## Measured Environments (Stage 1 + Stage 2 Post-Optimization)

| Platform / Device | OS | Renderer | Resolution | Preset | District | Draw Calls | Visible Tris | Static Mem | Sample FPS | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| Dev PC (desktop Vulkan, Forward Mobile) | Windows | Vulkan (Forward Mobile) | 1280×720 | Low | Varanasi | **134** / 300 | **24,902** / 200k *(was 318,700)* | 92.0 MB | 22 *(startup 1s window)* | **Within budgets** |
| Dev PC (desktop Vulkan, Forward Mobile) | Windows | Vulkan (Forward Mobile) | 1280×720 | Medium | Varanasi | **249** / 300 | **65,024** / 200k *(was 716,794)* | 93.0 MB | 22 *(startup 1s window)* | **Within budgets** |
| Dev PC (desktop Vulkan, Forward Mobile) | Windows | Vulkan (Forward Mobile) | 1280×720 | High | Varanasi | **242** / 300 | **88,206** / 200k *(was 971,804)* | 92.9 MB | 22 *(startup 1s window)* | **Within budgets** |
| Dev PC (desktop Vulkan, Forward Mobile) | Windows | Vulkan (Forward Mobile) | 1280×720 | Medium | Lucknow | **253** / 300 | **75,376** / 200k *(was 727,146)* | 93.3 MB | **53** *(was 17)* | **Within budgets** |
| Dev PC (desktop Vulkan, Forward Mobile) | Windows | Vulkan (Forward Mobile) | 1280×720 | Medium | Noida | **223** / 300 | **48,708** / 200k *(was 648,470)* | 93.1 MB | **53** *(was 17)* | **Within budgets** |
| Mid-range Android Test Device *(TBD)* | Android (API 36 target) | Forward Mobile | TBD | Medium | Varanasi / Lucknow / Noida | TBD | TBD | TBD | **TBD — measure on real hardware** | Pending device test |
| Low-end Android Test Device *(TBD)* | Android | Forward Mobile | TBD | Low | Varanasi / Industrial / Residential | TBD | TBD | TBD | **TBD — measure on real hardware** | Pending device test |

> **Key Optimization Win:** Default Godot `SphereMesh` (`64×32`, ~4,096 tris) and `CapsuleMesh` primitives were inflating background particles, lamps, hero eyes/pupils, and NPCs to `318k–971k` triangles. Tuning segment counts across `AtmosphereController.gd`, `VehicleController.gd`, `DistrictDetailer.gd`, `Veerjaal.tscn`, `CitizenNPC.tscn`, `Tuntun.tscn`, `EnemyBrawler.tscn`, `EnemyEnforcer.tscn`, and `Sheru.tscn` reduced visible triangles by **9.6×–13.3×** while preserving smooth silhouettes.

## Measured Build Sizes
- **Windows PC ZIP (`DESI_OPEN_WORLD_UP-Windows.zip`):** Built automatically by `.github/workflows/build.yml` on GitHub Actions (`35.97 MB` at `v1.0.0` baseline `343aed4`; updated artifact generated on push).
- **Android Debug APK (`DESI_OPEN_WORLD_UP.apk`):** Built automatically by `.github/workflows/build.yml` (`26.72 MB` at `v1.0.0` baseline `343aed4`, enforcing <= 120 MB gate).

## Known Observations
- `LoadingCinematic.tscn` reported `WARNING: 3 ObjectDB instances were leaked at exit` and `World.tscn` reported `WARNING: 2 ObjectDB instances were leaked at exit` during rapid `--quit-after 35` shutdown on desktop Vulkan.
- No crashes, missing scripts, shader compilation errors, or broken resource references across all 13 automated test suites.
- Varanasi `Low/Medium/High` rows were sampled inside the first 1-second startup window before `Engine.get_frames_per_second()` finished warming up; steady-state FPS on Lucknow/Noida reached `53 FPS` on desktop Vulkan Mobile. Real mid-range/low-end Android hardware profiling remains required before Google Play launch.
