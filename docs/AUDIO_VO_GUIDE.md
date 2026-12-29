# Audio & Hindi Voice-Over Production Guide

All audio assets must be **original compositions/recordings** or covered by a **commercial game distribution license**. Record every asset in `docs/ASSET_LICENSES.csv` with proof/invoice path and date checked.

## Optional Audio Slots (Loaded Automatically When Present)
Place licensed `.ogg` files (Vorbis, mobile-friendly size) at these paths — `AudioManager` loads them automatically without crashing when absent:

| Track ID | Path | Bus | Notes |
|---|---|---|---|
| `loading_vo_hi` | `res://assets/audio/vo/intro_hindi_vo.ogg` | `VoiceOver` | Original deep, expressive Hindi narrator (no celebrity imitation) |
| `suspense_music` | `res://assets/audio/music/suspense_theme.ogg` | `Music` | Original suspense loading theme |
| `city_ambience` | `res://assets/audio/ambience/up_street_ambience.ogg` | `Ambience` | Soft street/ghat ambience |
| `monsoon_ambience` | `res://assets/audio/ambience/monsoon_rain.ogg` | `Ambience` | Loopable monsoon rain ambience |

## Original Hindi Narration Script (Loading Cinematic)
> “एक शहर... जो कभी सोता नहीं था। आज उसकी गलियाँ ख़ामोश हैं। घाटों के दीये बुझ रहे हैं... और अँधेरे में कोई अपनी चाल चल चुका है। लेकिन एक डोर अभी टूटी नहीं है। जब उम्मीद हारने लगे... तब आसमान में एक नाम गूँजता है — वीरजाल! अब खेल शुरू होता है... और इस बार, शहर अकेला नहीं है।”

## Licensing Checklist
- Original human recording OR AI voice provider whose terms explicitly allow **commercial game use**.
- Do **not** imitate identifiable actors, celebrities, or existing game characters.
- Retain invoice/license proof and generation/recording date before public release.
- Procedural SFX chimes (`ui_click`, `dor_attach`, `kite_catch`, `mission_complete`, `diya_chime`) are synthesized natively in `scripts/audio/AudioManager.gd` and logged in `docs/ASSET_LICENSES.csv`.
