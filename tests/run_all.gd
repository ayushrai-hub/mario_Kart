extends SceneTree

var passed := 0
var failed := 0
var current_suite := ""

func _initialize() -> void:
	print("=== Turbo Trails Test Suite ===")
	run_suite("content", _test_content)
	run_suite("math", _test_math)
	run_suite("items", _test_items)
	run_suite("save", _test_save)
	run_suite("progression", _test_progression)
	run_suite("integration_ui", _test_ui_builds)
	run_suite("integration_tracks", _test_track_builds)
	print("=== RESULTS: %d passed, %d failed ===" % [passed, failed])
	quit(0 if failed == 0 else 1)

func run_suite(name_: String, fn: Callable) -> void:
	current_suite = name_
	var before_p := passed
	var before_f := failed
	fn.call()
	print("[%s] +%d -%d" % [name_, passed - before_p, failed - before_f])

func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("  FAIL [%s] %s" % [current_suite, label])

func _test_content() -> void:
	check(RacerDB.RACERS.size() == 8, "8 racers")
	check(ChassisDB.CHASSIS.size() == 12, "12 chassis")
	check(ChassisDB.ENGINES.size() == 6, "6 engines")
	check(ChassisDB.TYRES.size() == 6, "6 tyres")
	check(ChassisDB.SPOILERS.size() >= 8, "8+ spoilers")
	check(CosmeticDB.DECALS.size() == 24, "24 decals")
	check(CosmeticDB.PAINTS.size() == 12, "12 paints")
	check(CosmeticDB.HORNS.size() == 8, "8 horns")
	check(CosmeticDB.TRAILS.size() == 6, "6 trails")
	check(ItemDB.ITEMS.size() == 12, "12 items")
	check(SurfaceDB.SURFACES.size() == 14, "14 surfaces")
	check(SurfaceDB.WEATHER.size() == 8, "8 weather presets")
	check(SurfaceDB.TIMES.size() == 4, "4 time presets")
	check(RacerDB.stat_budget_ok(), "racer stat budgets balanced")
	check(ChassisDB.budget_ok(), "chassis stat budgets balanced (46±2)")
	check(ItemDB.distribution_valid(), "item distributions valid & sum to 1")
	var lib := load("res://data/defs/track_library.gd")
	check(lib.build_all().size() == 12, "12 tracks")
	check(lib.build_arenas().size() == 3, "3 arenas")
	check(lib.licences().size() == 8, "8 licence challenges")
	check(lib.tours().size() == 3, "3 tours")
	for tour in lib.tours():
		check(tour["tracks"].size() == 4, "tour %s has 4 tracks" % tour["id"])
	check(TrackLibrary.SCORING_TABLE.size() == 12, "scoring table for 12 positions")
	check(TrackLibrary.SCORING_TABLE[0] == 15 and TrackLibrary.SCORING_TABLE[11] == 1, "scoring values match design")

func _test_math() -> void:
	var pts := PackedVector3Array()
	for i in 32:
		pts.append(Vector3(cos(TAU * i / 32.0) * 100.0, 0, sin(TAU * i / 32.0) * 100.0))
	var frames := MathX.parallel_transport_frames(pts)
	check(frames.size() == 32, "parallel transport produces frame per point")
	var continuous := true
	for i in frames.size():
		var a: Basis = frames[i]
		var b: Basis = frames[(i + 1) % frames.size()]
		if a.z.dot(b.z) < 0.9:
			continuous = false
	check(continuous, "frames do not flip around loop")
	var f0 := frames[0]
	check(absf(f0.x.length() - 1.0) < 0.001 and absf(f0.y.dot(f0.z)) < 0.001, "frame basis orthonormal")
	check(MathX.format_time(65.5, true) == "1:05.500", "time formatting")
	check(MathX.sanitize_name("  bad  name! ") == "bad  name!", "sanitizer trims and cleans names")

func _test_items() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var counts := {}
	for i in 4000:
		var id := ItemDB.roll_item(10, 12, rng)
		counts[id] = int(counts.get(id, 0)) + 1
	check(counts.get("overdrive_core", 0) > counts.get("flash_fuel", 0), "back markers get more overdrive than leader item")
	var lead_counts := {}
	for i in 4000:
		var id := ItemDB.roll_item(1, 12, rng)
		lead_counts[id] = int(lead_counts.get(id, 0)) + 1
	check(lead_counts.get("overdrive_core", 0) == 0, "leader never receives overdrive core")
	check(ItemDB.bucket_for_position(1, 12) == "leader", "bucket leader")
	check(ItemDB.bucket_for_position(2, 12) == "front", "bucket front")
	check(ItemDB.bucket_for_position(7, 12) == "mid", "bucket mid")
	check(ItemDB.bucket_for_position(12, 12) == "back", "bucket back")

func _test_save() -> void:
	var sm: Node = load("res://autoload/save_manager.gd").new()
	sm._load_index()
	var pid: String = sm.create_profile("Test Driver")
	var prof: Dictionary = sm.load_profile(pid)
	check(prof["name"] == "Test Driver", "profile created & loaded")
	check(prof["schema"] == 2, "schema version stamped")
	prof["xp"] = 555
	prof["tokens"] = 999
	for i in 9:
		var lo: Dictionary = sm._default_loadout()
		lo["name"] = "Loadout %d" % i
		prof["loadouts"].append(lo)
	sm.active_profile = prof
	sm.active_profile_id = pid
	check(sm.save_profile(), "atomic save succeeds")
	var reloaded: Dictionary = sm.load_profile(pid)
	check(int(reloaded["xp"]) == 555 and int(reloaded["tokens"]) == 999, "values survive round-trip")
	check(reloaded["loadouts"].size() == 10, "ten loadouts persisted")
	var v1 := {"schema": 1, "id": pid, "name": "Old", "xp": 10}
	var migrated: Dictionary = sm._migrate(v1)
	check(int(migrated["schema"]) == GameConfig.SAVE_SCHEMA_VERSION, "v1 migrates to current schema")
	check(migrated.has("tokens") and migrated.has("tours") and migrated.has("stats"), "migration adds new fields with defaults")
	var corrupt_path := "user://saves/corrupt_test.json"
	var f := FileAccess.open(corrupt_path, FileAccess.WRITE)
	f.store_string("{not valid json!!")
	f.close()
	var fallback: Dictionary = sm._read_json(corrupt_path, {"fallback": true})
	check(fallback.get("fallback", false) == true, "corrupt save falls back safely")
	sm.delete_profile(pid)
	var gone: Dictionary = sm.load_profile(pid)
	check(str(gone.get("id", "")) != pid or profiles_index_has(sm, pid) == false, "deleted profile removed from index")
	var ghost_meta: String = sm.save_ghost("meadowrise", 1, 61.25, PackedFloat32Array([0.0, 1.0, 2.0]))
	var file_id := ""
	if ghost_meta != "":
		file_id = String(ghost_meta).get_file().get_basename()
	var loaded_ghost: Dictionary = sm.load_ghost(file_id)
	check(int(loaded_ghost.get("v", -1)) == GameConfig.GHOST_FORMAT_VERSION, "ghost version check passes")
	var bad_ghost: Dictionary = {}
	bad_ghost["v"] = 99
	check(sm.load_ghost("nonexistent_zzz") .is_empty(), "missing ghost rejected")

func profiles_index_has(sm, pid: String) -> bool:
	for pr in sm.profiles_index["profiles"]:
		if str(pr["id"]) == pid:
			return true
	return false

func _test_progression() -> void:
	var pm: Node = load("res://autoload/progression_manager.gd").new()
	check(pm.level_for_xp(0) == 1, "level 1 at 0 xp")
	check(pm.level_for_xp(150) == 2, "level 2 near 150 xp")
	var rewards: Dictionary = pm.compute_rewards(1, 12, GameState.Mode.QUICK_RACE, true)
	check(int(rewards["xp"]) > int(pm.compute_rewards(12, 12, GameState.Mode.QUICK_RACE, false)["xp"]), "winning rewards exceed losing")
	var ach_count: int = pm.list_achievements().size()
	check(ach_count == 12, "12 achievements defined")

func _test_ui_builds() -> void:
	var factory: Object = load("res://ui/screen_factory.gd").new()
	for screen_id in ["title", "main_menu", "mode_select", "garage", "settings", "accessibility", "records", "licences", "achievements", "credits", "first_run"]:
		var screen: Control = factory.build(screen_id)
		check(screen != null and screen.is_inside_tree() == false, "screen builds: " + screen_id)
		if screen != null:
			screen.free()
	var hud := load("res://ui/hud_builder.gd")
	check(hud != null, "hud builder loads")
	var theme := load("res://ui/theme_builder.gd")
	check(theme != null, "theme builder loads")

func _test_track_builds() -> void:
	var builder_script := load("res://tracks/shared/track_builder.gd")
	var lib := load("res://data/defs/track_library.gd")
	for def in lib.build_all():
		var builder: Object = builder_script.new()
		builder.spawn_hazards = false
		var built: Dictionary = builder.build(def.clone_for_runtime())
		var ok_build: bool = built.has("root") and built.has("grid") and built.has("checkpoints")
		check(ok_build, "builds headless: " + str(def.id))
		check((built["grid"] as Array).size() == 12, "12 grid slots: " + str(def.id))
		var mm: ImageTexture = built["minimap"]
		check(mm != null, "minimap generated: " + str(def.id))
		if built.has("root"):
			(built["root"] as Node).free()
