# Build and Export Guide

## Size Budgets (V2 Spec)
- **First vertical slice (Android):** <= 120 MB
- **Full Android download:** <= 150 MB
- **Architecture:** `arm64-v8a` first

## Android Store Requirements
- **Target SDK:** API Level 36 or higher (`gradle_build/target_sdk=36`).
- **16 KB Memory Pages:** Required for Google Play compliance from 1 February 2027. Verify native libraries and Godot Android export template alignment before store submission.
- **Signing:** Keystores and passwords must NEVER be committed to GitHub. Use GitHub Actions secrets or offline signing.
