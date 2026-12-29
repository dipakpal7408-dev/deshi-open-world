# Changelog — DESI OPEN WORLD: UTTAR PRADESH

All notable changes are tracked per phase and merged into `main`.

## `1.0.0` (29 December 2026) — Phases 1–11 + Character Rig, AAA Upgrade & Stage 1–2 Hardening

### Stage 2 Deep Visual Polish, Weather Transitions, Hero VFX & Screenshot Fixes (`main`)
- **Day/Night & Weather Transitions:** Appended `Dawn Sunrise` mood (`index 4`, preserving `0..3` save compatibility) in `AtmosphereController.gd` + `SaveManager.gd`, added smooth sky/sun/fog lerping across mood transitions, safe `ShaderMaterial.get_shader_parameter()` fallback guards, and grounded `RainSplashParticles`.
- **Hero & Vehicle VFX:** Added shadowless saffron `HeroRimLight`, reused low-poly `FootDustParticles` on jump/land, wind-gust scarf response (`VeerjaalRigAnimator.set_wind_strength()`), `Patang Glide` trail glow, and `TireSprayParticles` (dry dust switching to cool water spray during rain) on `VehicleController.gd`.
- **Visual Fixes Caught via Live Vulkan Screenshots:** Moved Varanasi `KitePoleA` clear of `PlayerSpawn` to rooftop corner `(5.5, 9.5, -5.5)`, fixed `1280×720` top HUD overflow & `MissionBannerLabel` overlap (`World.tscn` + `WorldManager.gd`), softened sandstone tiling (`1.5×1.5`) in `StylizedMaterialKit.gd`, and added saffron-gold festive bunting across Varanasi & Lucknow (`DistrictDetailer.gd`).

### BGMI/Free Fire-Style Mobile Controls & HUD Upgrade (`main`)
- **Procedural Vector Icons & Animations:** Added `HudIconDraw.gd` rendering crisp vector icons on all 9 touch buttons (`JUMP`/`BRAKE`, `RUN`, `CROUCH`, `DOR`, `GLIDE`, `STRIKE`, `DODGE`, `HORN`, `USE`/`ENTER`/`EXIT`), plus normal/hover/pressed translucent `StyleBoxFlat` states and spring press scale tweens.
- **Touch + Mouse Input & Context Switching:** Updated `TouchControls.gd` to support both touch and mouse on the virtual joystick and unobstructed 360° camera look (UI clicks never hijack camera orbit), dynamic vehicle context switching (`ENTER` near vehicle, `EXIT`/`BRAKE`/`HORN` while driving, dimming combat buttons in vehicles), and full Edit Mode dragging for **both** buttons and the joystick with live `Size` & `Opacity` sliders saved via `SettingsManager`.
- **Camera & Controls Menu:** Added `touch_sensitivity` setting (`SettingsManager.gd` + `SettingsMenu.tscn/gd` Controls tab + `"Customize Touch HUD"` button wired through `PauseMenu.gd`), `wrapf` 360° yaw wrapping, explicit `SpringArm3D` anti-clipping margin (`0.16`) & mask, and PC touch-mode mouse-capture guard in `ThirdPersonCamera.gd`.
- **Modern HUD:** Styled `HealthBar`, `FlowBar`, `MohallaTrustBar`, and `DorCooldownBar`, added `PlayerStatusLabel`, `SpeedFillBar` inside `SpeedometerPanel`, clickable `ContextActionButton`, and a subtle camera FOV cone on `MinimapWidget.gd`.
- **Verification:** Added `tests/controls_hud_upgrade_test.gd` (**14** automated test suites in CI).

### Stage 1 & Stage 2 — Compatibility, Data Safety, Optimization & Environment Upgrade (`main`)
- **Stage 1 Core & Safety:** Added backward-compatible legacy save migration + optional SHA-256 integrity checksum + `.bak` self-healing (never overwriting a valid `.bak` with a corrupt primary) in `SaveManager.gd`, bounded diagnostic logging in `GameManager.gd`, expanded `SettingsManager.gd` graphics presets (`Low`, `Medium`, `High`, `Ultra`) with real shadow distance, view distance, particle quality, volumetric shafts, wet reflections, glow, and occlusion culling controls, Android touch vehicle steering + touch drag HUD Edit Mode, branded `LoadingCinematic` (logo, title, rotating tips, fade transition, Retry/Menu fallback), enhanced `PerformanceMonitor.gd` (avg FPS, min FPS, frame ms, snapshot API), and gated `.github/workflows/build.yml` release overwriting to version tags / explicit manual dispatch.
- **Stage 2 Environment & Optimization:** Added distance-culled `MultiMeshInstance3D` market awnings/posts, rooftop water tanks, avenue trees, and road lane markings across existing districts in `DistrictDetailer.gd` (no villages added; layouts preserved). Added `PedestrianManager.gd` object pooling, `AtmosphereController.apply_graphics_quality()`, reflection scaling uniforms in `planar_water.gdshader` / `wet_road.gdshader`, and optimized primitive mesh segment counts across particles, lamps, hero eyes/limbs, and NPCs/enemies — reducing live Vulkan visible triangles by **9.6×–13.3×** (`318k–971k` → **`24.9k–88.2k`**, under the 200k mobile budget) with draw calls at **`134–253`** (< 300).
- **Verification:** Added `tests/stage1_stage2_upgrade_test.gd` (**13** automated test suites passing in CI with zero script errors). Updated `docs/ASSET_LICENSES.csv` (`ASSET-0010`) and `docs/PERFORMANCE_REPORT.md` with measured Vulkan Mobile numbers.

### AAA Graphics, Audio, Controls, Vehicles & HUD Upgrade (`v1.0.0`)
- **Shaders & Lighting (`shaders/`):** Added `hdri_sky.gdshader` (starry night/golden hour/clear day/dusk clouds + sun/moon disc), `planar_water.gdshader` (Fresnel sky reflections & dual ripple normals), `wet_road.gdshader` (puddle sheen synced to weather), `volumetric_beam.gdshader` (lightweight additive Fresnel shafts), and `motion_blur.gdshader` (radial speed blur + subtle vignette toggleable via Settings).
- **Procedural PBR & GPU Instancing:** Upgraded `StylizedMaterialKit.gd` with albedo, Sobel normal, roughness, and emissive window maps plus `clear_cache()` cleanup. Added `DistrictDetailer.gd` adding `MultiMeshInstance3D` instanced props & landmark architecture upgrades to Varanasi, Lucknow, Noida, Industrial, and Residential (no villages added; existing map layouts preserved).
- **Vehicles & Audio:** Upgraded `VehicleController.gd` + vehicle scenes with metallic clearcoat PBR paint, 24-segment wheels, wheel spin & steering, suspension pitch/roll, real `SpotLight3D` headlights, braking taillights, `GPUParticles3D` exhaust puffs, gear readout (`R/N/1/2/3/4`), dual-tone horn, engine RPM hum, and bump SFX/camera shake. Expanded `AudioManager.gd` with looping procedural city/monsoon ambience, engine loop, footsteps, jump/land/crouch, melee swing/hit, dor release, and horn SFX.
- **Controls, NPCs & Modern HUD:** Added crouch mechanic (`X` / Joypad 8 / Touch `CROUCH`), vehicle horn (`H` / Joypad 4 / Touch `HORN`), vehicle chase camera auto-align, BGMI/Free Fire-style drag-to-reposition Touch HUD Edit Mode (`Edit HUD`), live radar `MinimapWidget`, modern translucent `SpeedometerPanel` + `GearLabel`, dark-glass HUD panel styling, smooth `CitizenNPC` turning, and `MotionBlurCheck` in `SettingsMenu`.
- **Verification:** Added `tests/v1_aaa_upgrade_test.gd` (12 automated test suites total in CI).

### Character Rig & Smoothness Polish (`v1.0.0`)
- Upgraded `Veerjaal.tscn` with detailed procedural face (`EyeL`/`EyeR`, iris + pupil, `BrowL`/`BrowR`, `Nose`, `Mouth`, `EarL`/`EarR`), layered hair (`HairCrown`, `HairFringe`, `HairBack`, `SideburnL`/`SideburnR`), neck, belt, shoulder pads, upper/lower arms, palms with 4 fingers + thumb (`HandL`/`HandR`), and thighs/shins/shoes (`FootL`/`FootR`).
- Upgraded `VeerjaalRigAnimator.gd` with knee & elbow bend cycles, athletic torso lean, natural eye blinking, subtle idle head look-around, focused eyebrow tilt, and dynamic finger curl.
- Added `StylizedMaterialKit.gd` procedural PBR textures across all 5 districts (zero external image bloat).
- Added Play Store brand sources (`docs/brand/play_icon_512.svg`, `docs/brand/feature_graphic_1024x500.svg`, `docs/STORE_GRAPHICS_CHECKLIST.md`).
- Fixed `.github/workflows/build.yml` with explicit error checking, Windows/Android selective template extraction, Android SDK/Java 17/debug keystore configuration, Windows `.zip` packaging, and automatic GitHub Release publishing (`v1.0.0`).
- *Asset gate note:* procedural articulated character rig is used in `v1.0.0` — for photorealistic human skin/anatomy/lip-sync, a commissioned/licensed rigged `.glb` model can replace `BodyRoot` later.

### Phase 11 — Release Readiness & Audit
- Added `exclude_filter="docs/*,tests/*"` in `export_presets.cfg` to keep unused docs/tests out of exported APK/EXE builds.
- Added `docs/CHANGELOG.md`, `docs/PERFORMANCE_REPORT.md`, `docs/SECURITY_AND_COMPLIANCE_AUDIT.md`, and `tests/phase11_release_audit_test.gd`.
- Enabled CI builds on `main` pushes as well as PRs and manual dispatch.

### Phase 10 — Expansion & QA
- Expanded and unlocked **Industrial** and **Residential** modular districts (all 5 UP-inspired districts now playable).
- Added fictional `DesiCompactCar.tscn` and `DesiSUV.tscn` alongside `DesiMotorcycle.tscn`, with multi-vehicle interaction in `WorldManager`.
- Added `EnemyBossKaalNet.tscn` boss encounter wired to `mission_04_boss_kaal_net`.
- Added `SheruAI` collectible spotting hints for nearby `RunawayKite`s.
- Added 4 side missions (`SIDE_MISSIONS`) alongside the 4 main story/boss missions (8 total).

### Phase 9 — Cinematics, Audio, Day/Night, Weather & Expanded Districts
- Upgraded `LoadingCinematic.tscn` with actual `Veerjaal` hero, original `KaalNetSilhouette`, rain particles, camera push-in, rim lighting, and optional Hindi VO/music hooks.
- Added `AudioManager` autoload (5 buses + original synthesized SFX chimes + optional `.ogg` slots) and `docs/AUDIO_VO_GUIDE.md`.
- Added `AtmosphereController` (Golden Hour, Clear Day, Evening Diya Festival, Monsoon Night with rain & lightning).
- Added `RunawayKite` collectibles and expanded **Varanasi**, **Lucknow**, and **Noida**.

### Phase 8 — UI, Settings Center, Pause & Accessibility
- Added `SettingsManager` autoload (`user://settings.json` schema v1, atomic write, `.bak` fallback) with Graphics, Audio, Gameplay, Accessibility, Controls, key remapping, and gamepad detection.
- Added 6-tab `SettingsMenu`, `PauseMenu`, `CreditsPanel`, upgraded `Main.tscn` (New Game, Continue, Settings, Credits, Exit), and upgraded `World.tscn` HUD (Dor cooldown, compass, interaction prompt, toast).

### Phases 1–7 — Core Game Systems
- **Phase 7:** `VehicleController`, `DesiMotorcycle`, 3-level `WantedSystem`, `FictionalPatrolUnit`.
- **Phase 6:** `MissionManager` (3 story + 1 boss), `TuntunNPC`, atomic validated `SaveManager`.
- **Phase 5:** `CombatComponent`, `EnemyBrawler`, `EnemyEnforcer`, `FictionalBlasterBolt`, `SheruAI`, capped `PedestrianManager`.
- **Phase 4:** `World.tscn`, `WorldManager`, `DistrictBase`, playable Varanasi, Lucknow & Noida districts.
- **Phase 3:** `DorShaktiComponent`, `Patang Glide`, `FlowComboComponent` + golden dor trail.
- **Phase 2:** `Veerjaal` `CharacterBody3D`, `ThirdPersonCamera`, coyote time (0.10s), jump buffer (0.15s), `AnimationTree`, `HealthComponent`, `TouchControls`.
- **Phase 1:** Godot 4.8 Mobile renderer setup, centralized `InputMap`, audio buses, `DistrictRegistry`, threaded loading skeleton, `TestGround`, CI workflow, and initial Play Store docs.
