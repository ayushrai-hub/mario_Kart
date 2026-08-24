class_name MainRouter
extends RefCounted

static func launch_race(params: Dictionary) -> void:
	GameState.pending_race = params
	GameState.last_mode = int(params.get("mode", GameState.Mode.QUICK_RACE))
	SaveManager.active_profile["last_mode"] = _mode_slug(GameState.last_mode)
	SaveManager.save_profile()
	SceneRouter.clear()
	var race := RaceScene.create(params)
	SceneRouter.mount(race, "race")

static func exit_race_to(screen_id: String) -> void:
	get_tree_ref().paused = false
	AudioManager.stop_engine_sounds()
	SceneRouter.goto(screen_id)

static func _mode_slug(mode: int) -> String:
	match mode:
		GameState.Mode.CIRCUIT_TOUR: return "tour"
		GameState.Mode.TIME_ATTACK: return "time_attack"
		_: return "quick"

static func get_tree_ref() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

static func on_race_completed(results: Array) -> void:
	var params := GameState.pending_race
	var mode := int(params.get("mode", 0))
	if mode == GameState.Mode.LICENCE or mode == GameState.Mode.DRIVE_PARK:
		return
	var best_place := 99
	var best_time := 0.0
	var best_lap := 0.0
	for r in results:
		if bool(r.get("is_local_player", false)):
			best_place = int(r.get("place", 99))
			best_time = float(r.get("time", 0.0))
	var rewards := ProgressionManager.compute_rewards(best_place, results.size(), mode, best_time > 0.0)
	ProgressionManager.grant_xp(int(rewards["xp"]))
	ProgressionManager.grant_tokens(int(rewards["tokens"]))
	var track_id := str(params.get("track", ""))
	var speed_class := int(params.get("speed_class", 1))
	if mode == GameState.Mode.TIME_ATTACK and best_time > 0.0 and not bool(params.get("invalid_lap", false)):
		SaveManager.record_result(track_id, speed_class, best_time, float(params.get("best_lap", best_time)), str(SaveManager.active_profile.get("name", "")), true)
	elif mode == GameState.Mode.QUICK_RACE and best_time > 0.0:
		SaveManager.record_result(track_id, speed_class, best_time, 0.0, str(SaveManager.active_profile.get("name", "")), true)
	SaveManager.save_profile()

static func start_tour(tour_id: String) -> void:
	var tour_state := {
		"race_index": 0,
		"standings": {},
		"completed": false,
		"medal": 0,
		"mastery": 0
	}
	SaveManager.active_profile["tours"][tour_id] = tour_state
	SaveManager.save_profile()
	GameState.tour_active_id = tour_id
	start_tour_race()

static func resume_tour(tour_id: String) -> void:
	GameState.tour_active_id = tour_id
	start_tour_race()

static func start_tour_race() -> void:
	var tour := _tour_def(GameState.tour_active_id)
	var idx := int(_tour_state()["race_index"])
	if idx >= tour["tracks"].size():
		finish_tour()
		return
	var p := GameState.default_race_params()
	p["track"] = tour["tracks"][idx]
	p["laps"] = 3
	p["ai_count"] = 7
	p["mode"] = GameState.Mode.CIRCUIT_TOUR
	launch_race(p)

static func on_tour_race_finished(results: Array) -> void:
	var state := _tour_state()
	for r in results:
		var name_key := str(r["name"])
		var place := int(r["place"])
		var pts: int = TrackLibrary.SCORING_TABLE[clampi(place - 1, 0, 11)]
		var entry: Dictionary = state["standings"].get(name_key, {"points": 0, "wins": 0, "best_finish": 99})
		entry["points"] = int(entry["points"]) + pts
		if place == 1:
			entry["wins"] = int(entry["wins"]) + 1
		entry["best_finish"] = mini(int(entry["best_finish"]), place)
		state["standings"][name_key] = entry
	state["last_results"] = results
	state["race_index"] = int(state["race_index"]) + 1
	SaveManager.active_profile["tours"][GameState.tour_active_id] = state
	SaveManager.save_profile()
	if int(state["race_index"]) >= _tour_def(GameState.tour_active_id)["tracks"].size():
		finish_tour()

static func finish_tour() -> void:
	var state := _tour_state()
	var total_points := 0
	for k in state["standings"].keys():
		if str(k) == str(SaveManager.active_profile.get("name", "")):
			total_points = int(state["standings"][k]["points"])
	var thresholds: Dictionary = _tour_def(GameState.tour_active_id)["medal_points"]
	var medal := 0
	if total_points >= int(thresholds["bronze"]):
		medal = 1
	if total_points >= int(thresholds["silver"]):
		medal = 2
	if total_points >= int(thresholds["gold"]):
		medal = 3
	state["completed"] = true
	state["medal"] = medal
	state["player_points"] = total_points
	SaveManager.active_profile["tours"][GameState.tour_active_id] = state
	SaveManager.save_profile()
	if medal == 3:
		ProgressionManager.add_stat("licence_gold", 0)

static func _tour_state() -> Dictionary:
	var tours: Dictionary = SaveManager.active_profile.get("tours", {})
	return tours.get(GameState.tour_active_id, {"race_index": 0, "standings": {}, "completed": false, "medal": 0})

static func _tour_def(id: String) -> Dictionary:
	for t in TrackLibrary.tours():
		if t["id"] == id:
			return t
	return {"id": id, "name": id, "tracks": [], "medal_points": {"bronze": 30, "silver": 38, "gold": 44}}
