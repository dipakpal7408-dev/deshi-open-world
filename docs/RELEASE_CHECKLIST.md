# Release Gate Checklist (Android Play Store + Windows PC)

## Technical & Store Compliance
- [ ] **Target API Level:** `target_sdk >= 36` configured and verified in Play Console.
- [ ] **16 KB Memory Pages:** APK/AAB native `.so` alignment verified for 16 KB page-size compliance (mandatory from 1 February 2027).
- [ ] **Architecture:** `arm64-v8a` included and tested on physical Android hardware.
- [ ] **Size Budget:** Android vertical slice <= 120 MB; full release download <= 150 MB.
- [ ] **Signing:** Release keystore stored only in GitHub Actions secrets or offline secure storage (never in repo).
- [ ] **Android App Bundle (`.aab`):** Exported and tested via Play Console Internal Testing track.
- [ ] **Windows Build:** Exported and verified on a clean Windows test machine.

## Privacy, Security & Legal
- [ ] `docs/ASSET_LICENSES.csv` complete for 100% of shipped models, textures, audio, Hindi VO, fonts, and UI icons.
- [ ] `docs/PRIVACY_POLICY.md` hosted at a public HTTPS URL and linked in Play Console.
- [ ] `docs/PLAY_STORE_LISTING.md` Data Safety & IARC Content Rating verified against final SDKs/permissions.
- [ ] IP India trademark search (`tmrsearch.ipindia.gov.in`) and Google Play store conflict check completed.
- [ ] No hardcoded secrets, API keys, or unnecessary Android permissions.

## Quality & Performance
- [ ] Performance report recorded on real mid-range Android device (60 FPS target; >= 30 FPS minimum on low-end).
- [ ] Zero critical gameplay blockers, crashes, or broken resource paths.
