extends Node
## Centralized audio manager routing playback across Music, VoiceOver, Dialogue, SFX, and Ambience buses.
## Loads optional licensed .ogg assets from res://assets/audio/ only when present;
## provides original synthesized AudioStreamWAV chimes for crisp SFX feedback.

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
var _sfx_cache: Dictionary = {}


func _ready() -> void:
	_music_player = _create_player(&"Music")
	_vo_player = _create_player(&"VoiceOver")
	_dialogue_player = _create_player(&"Dialogue")
	_ambience_player = _create_player(&"Ambience")
	_sfx_player = _create_player(&"SFX")
	_build_original_sfx_tones()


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
	_sfx_cache[&"ui_click"] = _make_tone_wav(520.0, 0.06, 0.14)
	_sfx_cache[&"dor_attach"] = _make_tone_wav(740.0, 0.11, 0.20, 1.35)
	_sfx_cache[&"kite_catch"] = _make_tone_wav(880.0, 0.18, 0.22, 1.25)
	_sfx_cache[&"mission_complete"] = _make_tone_wav(660.0, 0.28, 0.24, 1.5)
	_sfx_cache[&"diya_chime"] = _make_tone_wav(587.33, 0.30, 0.18, 1.0)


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
		var val := clampi(int(sample * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, val)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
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
	if _ambience_player == null or not has_optional_track(track_id):
		return false
	var path := String(OPTIONAL_TRACKS[track_id])
	var stream := load(path) as AudioStream
	if stream == null:
		return false
	_ambience_player.stream = stream
	_ambience_player.play()
	return true


func stop_voice_over() -> void:
	if _vo_player != null:
		_vo_player.stop()


func play_sfx(sfx_id: StringName) -> bool:
	if not _sfx_cache.has(sfx_id):
		return false
	sfx_played.emit(sfx_id)
	if DisplayServer.get_name() == "headless":
		return true
	if _sfx_player != null:
		_sfx_player.stream = _sfx_cache[sfx_id]
		_sfx_player.play()
	return true


func get_available_sfx_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in _sfx_cache.keys():
		out.append(k)
	return out
