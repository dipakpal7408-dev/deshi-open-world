# Privacy & Data Map — DESI OPEN WORLD: UTTAR PRADESH

## Data Collection Summary (Current Build)
- **Mode:** Offline-first single-player.
- **Personal Data Collected:** None.
- **Third-Party Analytics / Ad SDKs:** None integrated.
- **Network Permissions:** `INTERNET` and `ACCESS_NETWORK_STATE` are explicitly disabled (`false`) in `export_presets.cfg`.

## Local Storage (`user://`)
| File / Purpose | Location | Contents | Sensitive / PII? |
|---|---|---|---|
| Game Settings | `user://settings.json` (planned Phase 8) | Graphics, audio, control layout, accessibility preferences, schema version | No |
| Save Slots / Progress | `user://saves/slot_*.json` (planned Phase 6/8) | Mission state, mohalla trust, collectibles, player position, schema version | No |

## Security Controls
- All save and settings files will be validated for field types, ranges, and schema versions before loading.
- Atomic writes + backup fallback for corrupted saves.
- No `eval`-like dynamic code execution, untrusted mods, or arbitrary executable deserialization.
- No hardcoded API keys, passwords, or signing keystores in source control or Git history.
