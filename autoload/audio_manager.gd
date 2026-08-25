extends Node

var _sfx_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _music_player_a: AudioStreamPlayer
var _music_player_b: AudioStreamPlayer
var _music_active_is_a := true
var current_music: String = ""
var _engine_pool: Array[AudioStreamPlayer] = []
var _engine_stream: AudioStreamWAV
var _tyre_stream: AudioStreamWAV

func _ready() -> void:
	_setup_buses()
	_music_player_a = AudioStreamPlayer.new()
	_music_player_b = AudioStreamPlayer.new()
	for p in [_music_player_a, _music_player_b]:
		p.bus = "Music"
		add_child(p)
	_engine_stream = Synth.make_wav(_render_engine_loop(), false, true)
	_tyre_stream = Synth.make_wav(_render_tyre_loop(), false, true)
	EventBus.sfx_requested.connect(func(name: String, pos: Variant): play_sfx(name))

func _exit_tree() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
	_sfx_pool.clear()
	_sfx_cache.clear()
	_music_cache.clear()
	_engine_stream = null
	_tyre_stream = null

func _setup_buses() -> void:
	for bus_name in ["Music", "SFX", "UI", "Engine", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func apply_volumes(audio_settings: Dictionary) -> void:
	set_bus_volume("Master", float(audio_settings.get("master", 80.0)))
	set_bus_volume("Music", float(audio_settings.get("music", 70.0)))
	set_bus_volume("SFX", float(audio_settings.get("sfx", 85.0)))
	set_bus_volume("UI", float(audio_settings.get("ui", 75.0)))
	set_bus_volume("Engine", float(audio_settings.get("engine", 70.0)))
	set_bus_volume("Ambience", float(audio_settings.get("env", 70.0)))
	var mono := bool(audio_settings.get("mono_audio", false))
	_sfx_cache.clear()
	_music_cache.clear()
	_mono_mode = mono
	var range_mode := str(audio_settings.get("dynamic_range", "normal"))
	_apply_dynamic_range(range_mode)

var _mono_mode := false

func set_bus_volume(bus_name: String, linear_percent: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear_percent / 100.0, 0.0001, 1.5)))

func _apply_dynamic_range(mode: String) -> void:
	var master := AudioServer.get_bus_index("Master")
	for i in AudioServer.get_bus_effect_count(master):
		AudioServer.remove_bus_effect(master, i)
	if mode == "compressed":
		var comp := AudioEffectCompressor.new()
		comp.threshold = -18.0
		comp.ratio = 6.0
		AudioServer.add_bus_effect(master, comp)

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_i := 0

func _pool_player(bus: String) -> AudioStreamPlayer:
	if _sfx_pool.is_empty():
		for i in 12:
			var pl := AudioStreamPlayer.new()
			add_child(pl)
			_sfx_pool.append(pl)
	var pl: AudioStreamPlayer = _sfx_pool[_sfx_pool_i]
	_sfx_pool_i = (_sfx_pool_i + 1) % _sfx_pool.size()
	pl.bus = bus
	return pl

func play_sfx(sfx_name: String, volume_db: float = 0.0) -> void:
	if not _sfx_cache.has(sfx_name):
		_sfx_cache[sfx_name] = Synth.build_sfx(sfx_name, _mono_mode)
	var pl := _pool_player("SFX")
	pl.stream = _sfx_cache[sfx_name]
	pl.volume_db = volume_db
	pl.play()

func play_ui_sfx(sfx_name: String) -> void:
	if not _sfx_cache.has(sfx_name):
		_sfx_cache[sfx_name] = Synth.build_sfx(sfx_name, _mono_mode)
	var pl := _pool_player("UI")
	pl.stream = _sfx_cache[sfx_name]
	pl.volume_db = -4.0
	pl.play()

func play_music(theme: String) -> void:
	if current_music == theme:
		return
	current_music = theme
	if not _music_cache.has(theme):
		_music_cache[theme] = Synth.build_music(theme, _mono_mode)
	var next := _music_player_b if _music_active_is_a else _music_player_a
	var prev := _music_player_a if _music_active_is_a else _music_player_b
	_music_active_is_a = not _music_active_is_a
	next.stream = _music_cache[theme]
	next.volume_db = -18.0
	next.play()
	var tween := create_tween()
	tween.tween_property(next, "volume_db", 0.0, 0.8)
	tween.parallel().tween_property(prev, "volume_db", -40.0, 0.8)
	tween.tween_callback(prev.stop)

func stop_music() -> void:
	current_music = ""
	_music_player_a.stop()
	_music_player_b.stop()

func acquire_engine_voice() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _engine_stream
	p.bus = "Engine"
	return p

func acquire_tyre_voice() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _tyre_stream
	p.bus = "SFX"
	return p

func release_voice(p: AudioStreamPlayer) -> void:
	p.queue_free()

func stop_engine_sounds() -> void:
	for child in get_children():
		if child is AudioStreamPlayer and child.bus == "Engine":
			child.stop()

func _render_engine_loop() -> PackedFloat32Array:
	var n := int(0.25 * Synth.SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var phase := 0.0
	for i in n:
		var t := float(i) / Synth.SAMPLE_RATE
		phase += (55.0 + 8.0 * sin(TAU * 2.0 * t)) / Synth.SAMPLE_RATE
		var tone := 0.45 * Synth.osc(3, phase) + 0.2 * Synth.osc(1, phase * 2.0)
		buf[i] = (tone * 0.7 + 0.12 * rng.randf_range(-1, 1)) * 0.55
	return buf

func _render_tyre_loop() -> PackedFloat32Array:
	var n := int(0.4 * Synth.SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var prev := 0.0
	for i in n:
		prev += 0.35 * (rng.randf_range(-1, 1) - prev)
		buf[i] = prev * 0.5
	return buf
