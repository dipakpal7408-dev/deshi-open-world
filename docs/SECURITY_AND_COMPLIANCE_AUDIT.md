# Security, Privacy & Store Compliance Audit (`1.0.0-rc1`)

**Date:** 29 December 2026  
**Automated Check:** `tests/phase11_release_audit_test.gd`

## 1. Application Security
- **Secrets / Keystores:** Zero hardcoded API keys, passwords, tokens, or `.keystore`/`.jks`/`.pem` files committed in repository.
- **Dynamic Code Execution:** No `eval`/Expression execution, untrusted mods, or arbitrary executable deserialization.
- **Save & Settings Validation:** `SaveManager` (`user://saves/slot_*.json`) and `SettingsManager` (`user://settings.json`) both enforce schema v1 validation, type/range clamping, atomic `.tmp` rename writes, `.bak` backups, and safe defaults on JSON corruption.

## 2. Privacy & Permissions
- **Network Permissions:** `permissions/internet=false` and `permissions/access_network_state=false` in `export_presets.cfg`.
- **Sensitive Permissions:** No camera, microphone, location, contacts, SMS, or call-log permissions requested.
- **Third-Party SDKs:** None integrated (zero analytics, zero ads, zero crash-reporting SDKs).
- **Data Safety Form:** Offline-first build collects and shares **no** user data. Re-verify before any release that adds SDKs.

## 3. Android & Google Play Requirements
- **Target SDK:** `gradle_build/target_sdk="36"` configured in `export_presets.cfg`.
- **Architecture:** `arm64-v8a=true`.
- **16 KB Memory Pages:** Required by Google Play from **1 February 2027**. Re-verify native `.so` alignment in the final Gradle/AAB build before store upload.
- **Export Exclusions:** `exclude_filter="docs/*,tests/*"` excludes documentation and automated tests from exported builds.

## 4. Originality, Legal & Asset Provenance
- **Hero Identity:** Original hero **VEERJAAL** (deep indigo + saffron + gamchha scarf, Dor Shakti kite-string traversal & Patang Glide — no superhero web/spider copy motifs).
- **Asset Register:** `docs/ASSET_LICENSES.csv` records all shipped in-repo assets (`icon.svg`, `default_bus_layout.tres`, procedural SFX in `AudioManager.gd`). Any future commissioned `.glb` hero model or recorded Hindi VO `.ogg` must be logged here with license/invoice proof before release.
- **Pre-Launch Owner Checks Required:**
  1. Complete IP India trademark search (`tmrsearch.ipindia.gov.in`) & Google Play similarity check (`"Sheru Bhai: Desi Open World"` exists on Play Store).
  2. Host `docs/PRIVACY_POLICY.md` at a public HTTPS URL.
  3. Sign release `.aab` with offline keystore or GitHub Actions secrets.
  4. Record physical mid-range Android FPS, memory, and APK size.
