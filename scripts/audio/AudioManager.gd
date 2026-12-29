extends Node
## Centralized audio manager routing playback across Music, VoiceOver, Dialogue, SFX, and Ambience buses.
## Loads optional licensed .ogg assets from res://assets/audio/ only when present;
## provides original synthesized AudioStreamWAV sound effects, looping ambience, engine RPM hum,
## desi dual-tone horn, footsteps, combat, jump/land, and collision SFX.

signal music_changed(track_path: String)
signal voice_over_started(track_path: String)
signal sfx_played(sfx_id: StringName)

const OPTIONAL_TRACKS: Dictionary = {
	&"loading_vo_hi": "res://assets/audio/vo/intro_hindi_vo.ogg",
	&"suspense_music": "res://assets/audio/music/suspense_theme.ogg",
	&"city_ambience": "res://assets/audio/ambience/up_street_ambience.ogg",
	&"monsoon_ambience": "res://assets/audio/ambience/monsoon_rain.ogg",
}

var _music_player: AudioStreamPlayer = null
var _vo_player: AudioStreamPlayer = null
var _dialogue_player: AudioStreamPlayer = null
var _ambience_player: AudioStreamPlayer = null
var _sfx_player: AudioStreamPlayer = null
var _sfx_player_b: AudioStreamPlayer = null
var _sfx_toggle: bool = false
var _engine_player: AudioStreamPlayer = null
var _sfx_cache: Dictionary = {}
var _ambience_cache: Dictionary = {}


func _ready() -> void:
	_music_player = _create_player(&"Music")
	_vo_player = _create_player(&"VoiceOver")
	_dialogue_player = _create_player(&"Dialogue")
	_ambience_player = _create_player(&"Ambience")
	_sfx_player = _create_player(&"SFX")
	_sfx_player_b = _create_player(&"SFX")
	_engine_player = _create_player(&"SFX")
	_build_original_sfx_tones()
	_build_looping_beds()


func _exit_tree() -> void:
	stop_engine_sound()
	StylizedMaterialKit.clear_cache()


func _create_player(bus_name: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = "%sPlayer" % String(bus_name)
	if AudioServer.get_bus_index(String(bus_name)) != -1:
		p.bus = bus_name
	else:
		p.bus = &"Master"
	add_child(p)
	return p


func _build_original_sfx_tones() -> void:
	_sfx_cache[&"ui_click"] = _make_tone_wav(540.0, 0.055, 0.14, 1.08)
	_sfx_cache[&"dor_attach"] = _make_tone_wav(740.0, 0.11, 0.22, 1.38)
	_sfx_cache[&"dor_release"] = _make_tone_wav(680.0, 0.10, 0.18, 0.65)
	_sfx_cache[&"kite_catch"] = _make_tone_wav(880.0, 0.18, 0.22, 1.32)
	_sfx_cache[&"mission_complete"] = _make_tone_wav(660.0, 0.30, 0.24, 1.5)
	_sfx_cache[&"diya_chime"] = _make_tone_wav(587.33, 0.32, 0.18, 1.0)
	_sfx_cache[&"footstep_walk"] = _make_noise_burst_wav(0.055, 0.10, 0.42)
	_sfx_cache[&"footstep_run"] = _make_noise_burst_wav(0.06, 0.15, 0.58)
	_sfx_cache[&"jump"] = _make_tone_wav(220.0, 0.11, 0.16, 1.75)
	_sfx_cache[&"land"] = _make_noise_burst_wav(0.11, 0.20, 0.28)
	_sfx_cache[&"crouch"] = _make_noise_burst_wav(0.07, 0.08, 0.32)
	_sfx_cache[&"melee_swing"] = _make_noise_burst_wav(0.12, 0.16, 0.65)
	_sfx_cache[&"melee_hit"] = _make_tone_wav(150.0, 0.10, 0.24, 0.55)
	_sfx_cache[&"vehicle_bump"] = _make_tone_wav(110.0, 0.16, 0.26, 0.45)
	_sfx_cache[&"horn"] = _make_dual_tone_wav(392.0, 493.88, 0.34, 0.24)


func _build_looping_beds() -> void:
	_ambience_cache[&"city_ambience"] = _make_ambient_bed_wav(1.5, 0.045, 0.18)
	_ambience_cache[&"monsoon_ambience"] = _make_ambient_bed_wav(1.5, 0.09, 0.62)
	_ambience_cache[&"engine_loop"] = _make_engine_loop_wav(0.6, 58.0, 0.12)


func _make_tone_wav(base_freq: float, duration_s: float, volume: float, pitch_end_ratio: float = 1.0) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var count: int = maxi(1, int(sample_rate * duration_s))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(sample_rate)
		var u := float(i) / float(count)
		var freq := lerpf(base_freq, base_freq * pitch_end_ratio, u)
		var env := sin(u * PI)
		var sample := sin(TAU * freq * t) * env * volume
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _make_dual_tone_wav(f1: float, f2: float, duration_s: float, volume: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var count: int = maxi(1, int(sample_rate * duration_s))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(sample_rate)
		var u := float(i) / float(count)
		var env := clampf(minf(u * 16.0, (1.0 - u) * 14.0), 0.0, 1.0)
		var s := (sin(TAU * f1 * t) + 0.85 * sin(TAU * f2 * t)) * 0.5
		s += 0.2 * sin(TAU * f1 * 2.0 * t)
		bytes.encode_s16(i * 2, clampi(int(s * env * volume * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _make_noise_burst_wav(duration_s: float, volume: float, cutoff: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var count: int = maxi(1, int(sample_rate * duration_s))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var prev := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	for i in range(count):
		var u := float(i) / float(count)
		var env := pow(1.0 - u, 1.8)
		var n := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, n, clampf(cutoff, 0.05, 1.0))
		bytes.encode_s16(i * 2, clampi(int(prev * env * volume * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _make_ambient_bed_wav(duration_s: float, volume: float, cutoff: float) -> AudioStreamWAV:
	var sample_rate: int = 16000
	var count: int = maxi(1, int(sample_rate * duration_s))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var prev := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4099
	for i in range(count):
		var n := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, n, clampf(cutoff, 0.05, 1.0))
		var t := float(i) / float(sample_rate)
		var fade := 1.0
		if i < 400:
			fade = float(i) / 400.0
		elif i > count - 400:
			fade = float(count - i) / 400.0
		var hum := 0.15 * sin(TAU * 92.0 * t) * (1.0 - cutoff)
		bytes.encode_s16(i * 2, clampi(int((prev + hum) * fade * volume * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = bytes
	return wav


func _make_engine_loop_wav(duration_s: float, base_hz: float, volume: float) -> AudioStreamWAV:
	var sample_rate: int = 16000
	var count: int = maxi(1, int(sample_rate * duration_s))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(sample_rate)
		var wave := 0.55 * sin(TAU * base_hz * t) + 0.30 * sin(TAU * base_hz * 2.0 * t) + 0.15 * sin(TAU * base_hz * 3.0 * t)
		bytes.encode_s16(i * 2, clampi(int(wave * volume * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = bytes
	return wav


func has_optional_track(track_id: StringName) -> bool:
	var path := String(OPTIONAL_TRACKS.get(track_id, ""))
	return not path.is_empty() and ResourceLoader.exists(path)


func play_optional_music(track_id: StringName) -> bool:
	if _music_player == null or not has_optional_track(track_id):
		return false
	var path := String(OPTIONAL_TRACKS[track_id])
	var stream := load(path) as AudioStream
	if stream == null:
		return false
	_music_player.stream = stream
	_music_player.play()
	music_changed.emit(path)
	return true


func play_optional_vo(track_id: StringName) -> bool:
	if _vo_player == null or not has_optional_track(track_id):
		return false
	var path := String(OPTIONAL_TRACKS[track_id])
	var stream := load(path) as AudioStream
	if stream == null:
		return false
	_vo_player.stream = stream
	_vo_player.play()
	voice_over_started.emit(path)
	return true


func play_optional_ambience(track_id: StringName) -> bool:
	if _ambience_player == null:
		return false
	var target: AudioStream = null
	if has_optional_track(track_id):
		target = load(String(OPTIONAL_TRACKS[track_id])) as AudioStream
	elif _ambience_cache.has(track_id):
		if DisplayServer.get_name() == "headless":
			return false
		target = _ambience_cache[track_id]
	if target == null:
		return false
	if _ambience_player.stream != target or not _ambience_player.playing:
		_ambience_player.stream = target
		if DisplayServer.get_name() != "headless":
			_ambience_player.play()
	return true


func stop_all_world_loops() -> void:
	stop_engine_sound()
	if _ambience_player != null and _ambience_player.playing:
		_ambience_player.stop()


func set_world_paused(is_paused: bool) -> void:
	if _engine_player != null:
		_engine_player.stream_paused = is_paused
	if _ambience_player != null:
		_ambience_player.stream_paused = is_paused


func stop_voice_over() -> void:
	if _vo_player != null:
		_vo_player.stop()


func start_engine_sound() -> void:
	if _engine_player == null or DisplayServer.get_name() == "headless":
		return
	if _ambience_cache.has(&"engine_loop"):
		_engine_player.stream = _ambience_cache[&"engine_loop"]
		_engine_player.pitch_scale = 0.85
		if not _engine_player.playing:
			_engine_player.play()


func update_engine_rpm(speed_ratio: float) -> void:
	if _engine_player == null or not _engine_player.playing:
		return
	_engine_player.pitch_scale = lerpf(0.85, 2.35, clampf(speed_ratio, 0.0, 1.0))


func stop_engine_sound() -> void:
	if _engine_player != null and _engine_player.playing:
		_engine_player.stop()


func play_sfx(sfx_id: StringName) -> bool:
	if not _sfx_cache.has(sfx_id):
		return false
	sfx_played.emit(sfx_id)
	if DisplayServer.get_name() == "headless":
		return true
	var p := _sfx_player_b if _sfx_toggle else _sfx_player
	_sfx_toggle = not _sfx_toggle
	if p != null:
		p.stream = _sfx_cache[sfx_id]
		p.play()
	return true


func get_available_sfx_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in _sfx_cache.keys():
		out.append(k)
	return out
