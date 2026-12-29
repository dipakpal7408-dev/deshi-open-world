# Release Gate Checklist (Android Play Store + Windows PC)

## Automated / In-Repo Complete (`1.0.0-rc1`)
- [x] **Target API Level:** `target_sdk="36"` configured in `export_presets.cfg` and verified by `phase11_release_audit_test.gd`.
- [x] **Architecture:** `arm64-v8a=true` configured.
- [x] **Permissions & Privacy:** `permissions/internet=false`, `permissions/access_network_state=false`, zero third-party ad/analytics SDKs.
- [x] **Export Exclusions:** `exclude_filter="docs/*,tests/*"` configured to keep APK/EXE lean.
- [x] **No Secrets in Repo:** Automated secret/keystore scan clean; `.gitignore` blocks `*.keystore`, `*.jks`, `.env`, `export_credentials.cfg`.
- [x] **Asset License Register:** `docs/ASSET_LICENSES.csv` verified with all shipped in-repo assets.
- [x] **Full Play Store Docs Drafted:** `PRIVACY_POLICY.md`, `PRIVACY_DATA_MAP.md`, `PLAY_STORE_LISTING.md`, `SECURITY_AND_COMPLIANCE_AUDIT.md`, `PERFORMANCE_REPORT.md`, `AUDIO_VO_GUIDE.md`, `CHANGELOG.md`, `BUILD_AND_EXPORT.md`, `TEST_PLAN.md`, `GAME_DESIGN.md`.
- [x] **Automated QA:** Phases 1–11 headless test suites pass on Godot 4.8 stable.

## Owner / Pre-Launch Manual Gates (Required Before Public Store Upload)
- [ ] **Godot Export Templates & CI Artifacts:** Run GitHub Actions `Build and Smoke Test` workflow (or install Godot 4.8 templates locally) to measure exact Windows EXE & Android APK sizes (<= 120 MB / <= 150 MB).
- [ ] **16 KB Memory Pages:** Verify final `.aab`/`.apk` native `.so` alignment for 16 KB page-size compliance (mandatory from 1 February 2027).
- [ ] **Release Signing & AAB:** Sign release `.aab` with offline keystore or GitHub Actions secrets and test on Play Console Internal Testing track.
- [ ] **Physical Device Profiling:** Record real mid-range & low-end Android FPS, 1% low, and memory in `docs/PERFORMANCE_REPORT.md`.
- [ ] **Commissioned Art / Hindi VO (Optional Upgrade):** Replace procedural hero/props with licensed rigged `.glb` and record licensed Hindi VO `.ogg` per `docs/AUDIO_VO_GUIDE.md`, updating `docs/ASSET_LICENSES.csv`.
- [ ] **Privacy Policy Hosting:** Host `docs/PRIVACY_POLICY.md` at a public HTTPS URL and link it in Play Console.
- [ ] **Trademark Check:** Search IP India (`tmrsearch.ipindia.gov.in`) and Google Play before public branding launch.
