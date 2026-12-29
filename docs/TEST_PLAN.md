# Test Plan — DESI OPEN WORLD: UTTAR PRADESH

## Per-Phase Verification Gate
Every phase must pass before merging to `main`:
1. **Headless Import & Smoke Test:**
   `godot --headless --path . --import --quit`
   `godot --headless --path . --script res://tests/smoke_test.gd`
2. **Live Scene Run:** Launch `Main.tscn`, `LoadingCinematic.tscn`, and active district/test scenes; verify zero console/debugger errors.
3. **Input Paths:** Verify keyboard/mouse, Android touch HUD, and Bluetooth gamepad where implemented.
4. **Pause / Save / Restart:** Verify pause/resume, scene transitions, save/load, and corrupted-save fallback (Phases 6 & 8).
5. **Performance Profiling:** Record device model, Android version, renderer (`mobile`), resolution, preset, district, average FPS, 1% low, memory, draw calls (< 300), and visible triangles (< 200k).

## Minimum Playable Vertical Slice (Phase 6 Gate)
- Launches cleanly on Windows and Android test device.
- VEERJAAL moves, jumps, and swings via Dor Shakti with smooth camera follow.
- Varanasi district (and Lucknow/Noida stubs/scenes) have valid walkable/drivable collisions.
- At least one enemy type can be fought and defeated; Tuntun mission can be started and completed.
- HUD, pause menu, and basic settings work; save/load restores progress safely.
