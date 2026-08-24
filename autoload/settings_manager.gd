extends Node

const SETTINGS_PATH := "user://settings.json"

var settings: Dictionary = {}

const DEFAULTS := {
	"video": {
		"preset": "medium", "fullscreen": false, "vsync": true,
		"ui_scale": 1.0, "fov_base": 72.0, "camera_shake": 60.0,
		"speed_lines": true, "motion_blur": false, "reduced_motion": false,
		"flash_reduction": false, "high_contrast_ui": false, "colorblind_preset": "none",
		"particles_scale": 1.0, "shadows": true, "msaa": 1, "draw_distance": 1.0,
		"horizon_lock": true, "impact_zoom": true, "auto_cinematics": true, "confetti": true
	},
	"audio": {
		"master": 80.0, "music": 70.0, "sfx": 85.0, "ui": 75.0, "env": 70.0, "engine": 70.0,
		"mono_audio": false, "dynamic_range": "normal", "visual_sound_cues": false, "threat_indicator": true
	},
	"input": {
		"bindings": {}, "deadzone": 0.18, "steering_sensitivity": 1.0, "trigger_threshold": 0.35,
		"vibration": 80.0, "auto_accelerate": false, "brake_assist": false, "steering_assist": 30.0,
		"recovery_assist": true, "one_button_drift": false, "toggle_drift": false
	},
	"hud": {
		"hud_scale": 1.0, "safe_area": 0.02, "simplified_hud": false, "minimap": true,
		"speed_units": "kmh", "show_ghost": 0.6, "subtitle_size": 1.0, "focus_outline": true
	}
}

func _ready() -> void:
	settings = _deep_copy(DEFAULTS)
	load_settings()
	apply_all()

func _deep_copy(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d.keys():
		out[k] = d[k].duplicate(true) if d[k] is Dictionary else d[k]
	return out

func get_value(section: String, key: String) -> Variant:
	return settings.get(section, {}).get(key, DEFAULTS[section][key])

func set_value(section: String, key: String, value: Variant) -> void:
	if not settings.has(section):
		settings[section] = {}
	settings[section][key] = value
	save_settings()

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if parsed is Dictionary:
		for section in parsed.keys():
			if settings.has(section) and parsed[section] is Dictionary:
				for k in parsed[section].keys():
					settings[section][k] = parsed[section][k]

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(settings, "\t"))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(SETTINGS_PATH + ".tmp"), ProjectSettings.globalize_path(SETTINGS_PATH))

func apply_preset(preset: String) -> void:
	var v: Dictionary = settings["video"]
	v["preset"] = preset
	match preset:
		"low":
			v["shadows"] = false; v["msaa"] = 0; v["particles_scale"] = 0.35; v["draw_distance"] = 0.6
		"medium":
			v["shadows"] = true; v["msaa"] = 1; v["particles_scale"] = 0.7; v["draw_distance"] = 0.85
		"high":
			v["shadows"] = true; v["msaa"] = 2; v["particles_scale"] = 1.0; v["draw_distance"] = 1.0
	save_settings()
	apply_video()

func apply_reduced_motion_bundle() -> void:
	settings["video"]["reduced_motion"] = true
	settings["video"]["motion_blur"] = false
	settings["video"]["speed_lines"] = false
	settings["video"]["camera_shake"] = 0.0
	settings["video"]["flash_reduction"] = true
	settings["video"]["confetti"] = false
	save_settings()
	apply_all()

func apply_all() -> void:
	apply_video()
	apply_audio()
	InputManager.apply_input_settings()

func apply_video() -> void:
	var v: Dictionary = settings["video"]
	var win := get_window()
	win.mode = Window.MODE_FULLSCREEN if bool(v["fullscreen"]) else Window.MODE_WINDOWED
	if bool(v["vsync"]):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_viewport().msaa_3d = Viewport.MSAA_2X if int(v["msaa"]) == 1 else (Viewport.MSAA_4X if int(v["msaa"]) == 2 else Viewport.MSAA_DISABLED)

func apply_audio() -> void:
	AudioManager.apply_volumes(settings["audio"])
