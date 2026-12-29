# Privacy & Data Map — DESI OPEN WORLD: UTTAR PRADESH

## Data Collection Summary (Current Build)
- **Mode:** Offline-first single-player.
- **Personal Data Collected:** None.
- **Third-Party Analytics / Ad SDKs:** None integrated.
- **Network Permissions:** `INTERNET` and `ACCESS_NETWORK_STATE` are explicitly disabled (`false`) in `export_presets.cfg`.

## Local Storage (`user://`)
| File / Purpose | Location | Contents | Sensitive / PII? |
|---|---|---|---|
| Game Settings | `user://settings.json` (implemented Phase 8, `.bak` fallback) | Graphics, audio, control layout, keybinds, accessibility preferences, schema v1 | No |
| Save Slots / Progress | `user://saves/slot_*.json` (implemented Phase 6, `.bak` fallback) | Active district, mohalla trust, completed/active missions, player health, schema v1 | No |

## Security Controls
- All save and settings files will be validated for field types, ranges, and schema versions before loading.
- Atomic writes + backup fallback for corrupted saves.
- No `eval`-like dynamic code execution, untrusted mods, or arbitrary executable deserialization.
- No hardcoded API keys, passwords, or signing keystores in source control or Git history.
