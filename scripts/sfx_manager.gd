class_name SfxManager
extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 6
const BGM_PATH := "res://assets/audio/bgm_dungeon.ogg"

const SFX_FILES := {
	"click": "res://assets/audio/sfx/item_wood_01.ogg",
	"kill": "res://assets/audio/sfx/blade_01.ogg",
	"boss_kill": "res://assets/audio/sfx/creature_roar_01.ogg",
	"buff_add": "res://assets/audio/sfx/item_gem_01.ogg",
	"buff_mul": "res://assets/audio/sfx/spell_01.ogg",
	"trap": "res://assets/audio/sfx/spell_fire_01.ogg",
	"unlock": "res://assets/audio/sfx/chain_01.ogg",
	"locked": "res://assets/audio/sfx/lock_01.ogg",
	"undo": "res://assets/audio/sfx/book_01.ogg",
	"defeat": "res://assets/audio/sfx/creature_die_01.ogg",
}

var enabled: bool = true
var sfx_volume: float = 0.85
var bgm_enabled: bool = true
var bgm_volume: float = 0.65

var _players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _next_idx: int = 0
var _streams: Dictionary = {}


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = _linear_to_db_safe(sfx_volume, -4.0)
		add_child(p)
		_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.volume_db = _linear_to_db_safe(bgm_volume, -10.0)
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)

	_build_all_sfx()
	_load_bgm()


func apply_settings(settings: Dictionary) -> void:
	enabled = bool(settings.get("sfx_enabled", true))
	sfx_volume = clampf(float(settings.get("sfx_volume", 0.85)), 0.0, 1.0)
	bgm_enabled = bool(settings.get("bgm_enabled", true))
	bgm_volume = clampf(float(settings.get("bgm_volume", 0.65)), 0.0, 1.0)

	var sfx_db := _linear_to_db_safe(sfx_volume, -4.0)
	for p in _players:
		p.volume_db = sfx_db

	if _bgm_player != null:
		_bgm_player.volume_db = _linear_to_db_safe(bgm_volume, -10.0)
		if bgm_enabled and bgm_volume > 0.001:
			if _bgm_player.stream != null and not _bgm_player.playing:
				_bgm_player.play()
		else:
			if _bgm_player.playing:
				_bgm_player.stop()


func ensure_bgm_playing() -> void:
	# Web browsers block audio autoplay until the first user gesture
	if bgm_enabled and bgm_volume > 0.001 and _bgm_player != null and _bgm_player.stream != null:
		if not _bgm_player.playing:
			_bgm_player.play()


func play(sfx_name: String, pitch: float = 1.0) -> void:
	if not enabled or sfx_volume <= 0.001:
		return
	if not _streams.has(sfx_name):
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.stream = _streams[sfx_name]
	p.volume_db = _linear_to_db_safe(sfx_volume, -4.0)
	p.pitch_scale = pitch
	p.play()


func _linear_to_db_safe(vol: float, base_offset_db: float) -> float:
	if vol <= 0.001:
		return -80.0
	return linear_to_db(vol) + base_offset_db


func _load_bgm() -> void:
	if ResourceLoader.exists(BGM_PATH):
		var res := load(BGM_PATH)
		if res is AudioStream:
			if res is AudioStreamOggVorbis:
				(res as AudioStreamOggVorbis).loop = true
			_bgm_player.stream = res
			if bgm_enabled and bgm_volume > 0.001:
				_bgm_player.play()


func _on_bgm_finished() -> void:
	if bgm_enabled and bgm_volume > 0.001 and _bgm_player != null and _bgm_player.stream != null:
		_bgm_player.play()


func _build_all_sfx() -> void:
	# Build procedural fallbacks first
	_streams["click"] = _make_tone_seq([
		{"f0": 680.0, "f1": 920.0, "dur": 0.045, "wave": "tri", "vol": 0.35},
	])
	_streams["kill"] = _make_tone_seq([
		{"f0": 320.0, "f1": 120.0, "dur": 0.07, "wave": "noise_saw", "vol": 0.55},
		{"f0": 440.0, "f1": 660.0, "dur": 0.11, "wave": "tri", "vol": 0.48},
	])
	_streams["buff_add"] = _make_tone_seq([
		{"f0": 523.25, "f1": 523.25, "dur": 0.06, "wave": "sine", "vol": 0.45},
		{"f0": 659.25, "f1": 783.99, "dur": 0.12, "wave": "tri", "vol": 0.5},
	])
	_streams["buff_mul"] = _make_tone_seq([
		{"f0": 523.25, "f1": 523.25, "dur": 0.06, "wave": "tri", "vol": 0.5},
		{"f0": 659.25, "f1": 659.25, "dur": 0.06, "wave": "tri", "vol": 0.5},
		{"f0": 783.99, "f1": 1046.5, "dur": 0.18, "wave": "tri", "vol": 0.55},
	])
	_streams["trap"] = _make_tone_seq([
		{"f0": 260.0, "f1": 110.0, "dur": 0.18, "wave": "saw", "vol": 0.45},
	])
	_streams["unlock"] = _make_tone_seq([
		{"f0": 880.0, "f1": 1174.66, "dur": 0.08, "wave": "sine", "vol": 0.38},
	])
	_streams["undo"] = _make_tone_seq([
		{"f0": 500.0, "f1": 310.0, "dur": 0.09, "wave": "sine", "vol": 0.38},
	])
	_streams["locked"] = _make_tone_seq([
		{"f0": 150.0, "f1": 120.0, "dur": 0.09, "wave": "square", "vol": 0.3},
	])
	_streams["defeat"] = _make_tone_seq([
		{"f0": 220.0, "f1": 90.0, "dur": 0.14, "wave": "noise_saw", "vol": 0.6},
		{"f0": 185.0, "f1": 110.0, "dur": 0.16, "wave": "saw", "vol": 0.45},
		{"f0": 130.8, "f1": 73.4, "dur": 0.28, "wave": "saw", "vol": 0.45},
	])
	_streams["victory"] = _make_tone_seq([
		{"f0": 523.25, "f1": 523.25, "dur": 0.09, "wave": "tri", "vol": 0.5},
		{"f0": 659.25, "f1": 659.25, "dur": 0.09, "wave": "tri", "vol": 0.5},
		{"f0": 783.99, "f1": 783.99, "dur": 0.09, "wave": "tri", "vol": 0.5},
		{"f0": 1046.5, "f1": 1046.5, "dur": 0.28, "wave": "tri", "vol": 0.6},
	])
	_streams["reveal"] = _make_tone_seq([
		{"f0": 420.0, "f1": 680.0, "dur": 0.12, "wave": "sine", "vol": 0.32},
	])

	# Override with imported CC0 RPG SFX where present
	for key in SFX_FILES.keys():
		var path: String = SFX_FILES[key]
		if ResourceLoader.exists(path):
			var loaded := load(path)
			if loaded is AudioStream:
				_streams[key] = loaded


func _make_tone_seq(notes: Array) -> AudioStreamWAV:
	var samples := PackedByteArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242

	for note in notes:
		var dur: float = note["dur"]
		var count: int = int(dur * SAMPLE_RATE)
		var f0: float = note["f0"]
		var f1: float = note["f1"]
		var wave: String = note["wave"]
		var vol: float = note["vol"]
		var phase: float = 0.0

		for i in range(count):
			var t: float = float(i) / maxf(1.0, float(count - 1))
			var freq := lerpf(f0, f1, t)
			phase += TAU * freq / float(SAMPLE_RATE)
			var env := 1.0
			if t < 0.08:
				env = t / 0.08
			else:
				env = pow(1.0 - (t - 0.08) / 0.92, 1.35)

			var s := 0.0
			match wave:
				"sine":
					s = sin(phase)
				"tri":
					s = asin(sin(phase)) * (2.0 / PI)
				"square":
					s = 1.0 if sin(phase) >= 0.0 else -1.0
				"saw":
					var p := fmod(phase / TAU, 1.0)
					s = 2.0 * p - 1.0
				"noise_saw":
					var p := fmod(phase / TAU, 1.0)
					s = 0.55 * (2.0 * p - 1.0) + 0.45 * rng.randf_range(-1.0, 1.0)

			var val := int(clampf(s * env * vol, -1.0, 1.0) * 32767.0)
			samples.append(val & 0xFF)
			samples.append((val >> 8) & 0xFF)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	return wav
