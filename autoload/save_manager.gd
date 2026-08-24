extends Node

signal profile_changed()

const PROFILES_PATH := "user://saves/profiles.json"
const GHOST_DIR := "user://ghosts/"

var profiles_index: Dictionary = {}
var active_profile: Dictionary = {}
var active_profile_id: String = ""

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://saves")
	DirAccess.make_dir_recursive_absolute(GHOST_DIR)
	_load_index()
	if profiles_index["profiles"].is_empty():
		var id := create_profile("Driver One")
		set_active_profile(id)
	else:
		set_active_profile(str(profiles_index["profiles"][0]["id"]))

func _load_index() -> void:
	profiles_index = _read_json(PROFILES_PATH, {})
	if profiles_index.is_empty() or not profiles_index.has("profiles"):
		profiles_index = {"schema": GameConfig.SAVE_SCHEMA_VERSION, "profiles": [], "next_id": 1}

func _write_json(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	f.close()
	if FileAccess.file_exists(path):
		var bak := path + ".bak"
		DirAccess.copy_absolute(path, bak)
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	return err == OK

func _read_json(path: String, fallback: Dictionary) -> Dictionary:
	if not FileAccess.file_exists(path):
		return fallback
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return fallback
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null or not (parsed is Dictionary):
		push_warning("Corrupt save detected at %s; falling back." % path)
		var bak := path + ".bak"
		if FileAccess.file_exists(bak):
			parsed = JSON.parse_string(FileAccess.get_file_as_string(bak))
			if parsed is Dictionary:
				return parsed
		return fallback
	return parsed

func list_profiles() -> Array:
	return profiles_index["profiles"]

func create_profile(p_name: String) -> String:
	var id := "p%d" % int(profiles_index["next_id"])
	profiles_index["next_id"] = int(profiles_index["next_id"]) + 1
	profiles_index["profiles"].append({"id": id, "name": MathX.sanitize_name(p_name), "created": Time.get_unix_time_from_system()})
	_write_json(PROFILES_PATH, profiles_index)
	var prof := _default_profile(id, p_name)
	_write_json(_profile_path(id), prof)
	return id

func rename_profile(id: String, new_name: String) -> void:
	for p in profiles_index["profiles"]:
		if p["id"] == id:
			p["name"] = MathX.sanitize_name(new_name)
	_write_json(PROFILES_PATH, profiles_index)

func delete_profile(id: String) -> void:
	var kept: Array = []
	for p in profiles_index["profiles"]:
		if p["id"] != id:
			kept.append(p)
	profiles_index["profiles"] = kept
	_write_json(PROFILES_PATH, profiles_index)
	var path := _profile_path(id)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if active_profile_id == id:
		active_profile_id = ""
		active_profile = {}
		if not profiles_index["profiles"].is_empty():
			set_active_profile(profiles_index["profiles"][0]["id"])

func set_active_profile(id: String) -> void:
	active_profile_id = id
	active_profile = load_profile(id)
	profile_changed.emit()

func _profile_path(id: String) -> String:
	return "user://saves/profile_%s.json" % id

func _default_profile(id: String, p_name: String) -> Dictionary:
	return {
		"schema": GameConfig.SAVE_SCHEMA_VERSION,
		"id": id,
		"name": MathX.sanitize_name(p_name),
		"created": Time.get_unix_time_from_system(),
		"xp": 0,
		"tokens": 200,
		"unlocks": ["chassis_meridian", "paint_sunburst", "decal_stripes", "horn_happy", "trail_sparks"],
		"achievements": {},
		"stats": {
			"races_won": 0, "races_played": 0, "total_sparks": 0, "total_surges": 0,
			"total_overcharges": 0, "tricks_landed": 0, "distance_km": 0.0,
			"items_used": 0, "clean_landings": 0, "battle_wins": 0, "licence_gold": 0
		},
		"loadouts": [_default_loadout()],
		"active_loadout": 0,
		"records": {},
		"licences": {},
		"tours": {},
		"tutorial_done": [],
		"last_mode": "quick",
		"last_racer": "pip",
		"last_chassis": "meridian"
	}

func _default_loadout() -> Dictionary:
	return {
		"name": "Standard",
		"racer": "pip", "outfit_palette": 0, "head_accessory": "none",
		"chassis": "meridian", "engine": "e_civic_flow", "tyres": "t_allroad",
		"front": "none", "spoiler": "none",
		"paint_main": "#3d8bff", "paint_secondary": "#eef2ff", "paint_accent": "#ffb454",
		"wheel_color": "#20242c", "decal": "decal_stripes", "number": 7,
		"horn": "horn_happy", "trail": "trail_sparks", "victory_pose": 0
	}

func load_profile(id: String) -> Dictionary:
	var raw := _read_json(_profile_path(id), {})
	if raw.is_empty():
		raw = _default_profile(id, "Driver")
	var migrated := _migrate(raw)
	_write_json(_profile_path(id), migrated)
	return migrated

func _migrate(data: Dictionary) -> Dictionary:
	var schema := int(data.get("schema", 1))
	if schema < 2:
		data["tokens"] = int(data.get("tokens", 200))
		data["licences"] = data.get("licences", {})
		data["tours"] = data.get("tours", {})
		data["stats"]["licence_gold"] = int(data.get("stats", {}).get("licence_gold", 0))
		for key in ["total_sparks", "total_surges", "total_overcharges", "tricks_landed", "items_used", "clean_landings", "battle_wins"]:
			if not data["stats"].has(key):
				data["stats"][key] = 0
		schema = 2
	while schema < GameConfig.SAVE_SCHEMA_VERSION:
		schema += 1
	data["schema"] = GameConfig.SAVE_SCHEMA_VERSION
	var def := _default_profile(str(data.get("id", "p0")), str(data.get("name", "Driver")))
	for k in def.keys():
		if not data.has(k):
			data[k] = def[k]
	return data

func save_profile() -> bool:
	if active_profile.is_empty():
		return false
	active_profile["schema"] = GameConfig.SAVE_SCHEMA_VERSION
	return _write_json(_profile_path(active_profile_id), active_profile)

func save_ghost(track_id: String, speed_class: int, time_sec: float, samples: PackedFloat32Array) -> String:
	var file_id := "%s_c%d_%d" % [track_id, speed_class, int(time_sec * 1000.0)]
	var path := GHOST_DIR + file_id + ".gjson"
	var meta := {
		"v": GameConfig.GHOST_FORMAT_VERSION,
		"track": track_id,
		"class": speed_class,
		"time": snappedf(time_sec, 0.001),
		"samples": samples.size(),
		"data": Array(samples)
	}
	if _write_json(path, meta):
		var ghosts: Dictionary = active_profile.get("ghosts", {})
		var key := "%s_c%d" % [track_id, speed_class]
		var list: Array = ghosts.get(key, [])
		list.append({"file": file_id, "time": meta["time"], "date": Time.get_date_string_from_system()})
		ghosts[key] = list
		active_profile["ghosts"] = ghosts
		save_profile()
		return path
	return ""

func load_ghost(file_id: String) -> Dictionary:
	var meta := _read_json(GHOST_DIR + file_id + ".gjson", {})
	if int(meta.get("v", -1)) != GameConfig.GHOST_FORMAT_VERSION:
		return {}
	return meta

func record_result(track_id: String, speed_class: int, total_time: float, best_lap: float, driver_name: String, valid: bool) -> Dictionary:
	var rec_key := "%s_c%d" % [track_id, speed_class]
	var records: Dictionary = active_profile.get("records", {})
	var entry: Dictionary = records.get(rec_key, {"best_time": 0.0, "best_lap": 0.0, "board": []})
	var improved := {"time": false, "lap": false}
	if valid and (entry["best_time"] <= 0.0 or total_time < float(entry["best_time"])):
		entry["best_time"] = total_time
		improved["time"] = true
	if valid and (entry["best_lap"] <= 0.0 or best_lap < float(entry["best_lap"])):
		entry["best_lap"] = best_lap
		improved["lap"] = true
	var board: Array = entry.get("board", [])
	board.append({"name": driver_name, "time": snappedf(total_time, 0.001), "date": Time.get_date_string_from_system()})
	board.sort_custom(func(a, b): return float(a["time"]) < float(b["time"]))
	entry["board"] = board.slice(0, 3)
	records[rec_key] = entry
	active_profile["records"] = records
	save_profile()
	return improved
