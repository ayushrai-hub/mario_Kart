extends Node

const RouteProbeC := preload("res://ai/controllers/route_probe.gd")

var cli_mode := "game"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = _scan_engine_args()
	SceneRouter.setup(self)
	_apply_cli_overrides(args)
	if "--unlock-all" in args:
		GameConfig.dev_unlock_all = true
	if "--smoke-test" in args:
		cli_mode = "smoke"
	elif "--sim-race" in args:
		cli_mode = "sim"
	elif "--server" in args:
		cli_mode = "server"
	elif "--net-selftest" in args:
		cli_mode = "net_client"
	elif "--repro-floor" in args:
		cli_mode = "repro"
	match cli_mode:
		"smoke":
			await _run_smoke_test()
		"sim":
			await _run_sim_race(args)
		"server":
			_run_dedicated_server(args)
		"net_client":
			await _run_net_selftest(args)
		"repro":
			await _run_repro_floor()
		_:
			_boot_game()

func _scan_engine_args() -> Array:
	var out: Array = []
	var skip_next := false
	for a in OS.get_cmdline_args():
		if skip_next:
			skip_next = false
			continue
		if a.begins_with("--"):
			skip_next = not a.contains("=")
			continue
		out.append(a)
	return out

func _arg_value(args: Array, key: String, default_v: String) -> String:
	for i in args.size():
		if str(args[i]) == key and i + 1 < args.size():
			return str(args[i + 1])
	return default_v

func _apply_cli_overrides(args: Array) -> void:
	if "--track" in args:
		GameState.pending_race["track"] = _arg_value(args, "--track", "")
	if "--seed" in args:
		GameState.net_race_seed = int(_arg_value(args, "--seed", "1"))

func _boot_game() -> void:
	SaveManager.profile_changed.connect(func(): pass)
	SceneRouter.goto("title")

func _run_smoke_test() -> void:
	print("[smoke] autoloads ready; profile=", SaveManager.active_profile.get("name", "?"))
	print("[smoke] content counts=", ContentRegistry.content_counts())
	assert(ContentRegistry.racers.size() == 8)
	assert(ContentRegistry.chassis.size() == 12)
	assert(ContentRegistry.items.size() == 12)
	assert(ContentRegistry.tracks.size() == 12)
	assert(ContentRegistry.arenas.size() == 3)
	var screen := ScreenFactory.new().build("main_menu")
	SceneRouter.mount(screen, "main_menu")
	await get_tree().create_timer(0.5).timeout
	var p := GameState.default_race_params()
	p["track"] = "meadowrise"
	p["laps"] = 1
	p["ai_count"] = 3
	var race := RaceScene.create(p)
	SceneRouter.mount(race, "race")
	await get_tree().create_timer(6.0).timeout
	print("[smoke] race_state=", race.race_manager.race_state, " karts=", race.karts.size())
	var ok := race.race_manager.race_state >= RaceManager.RaceState.RACING and race.karts.size() == 4
	print("[smoke] PASS" if ok else "[smoke] FAIL")
	get_tree().quit(0 if ok else 1)

func _run_sim_race(args: Array) -> void:
	var track_id := _arg_value(args, "--track", "meadowrise")
	var laps := int(_arg_value(args, "--laps", "1"))
	Engine.time_scale = float(_arg_value(args, "--timescale", "4"))
	var def := ContentRegistry.track_by_id(track_id)
	if def == null:
		printerr("[sim] unknown track ", track_id)
		get_tree().quit(2)
		return
	var p := GameState.default_race_params()
	p["mode"] = GameState.Mode.QUICK_RACE
	p["track"] = track_id
	p["laps"] = laps
	p["ai_count"] = 5
	p["ai_difficulty"] = GameState.AIDifficulty.EXPERT
	p["hazards"] = false
	p["seed"] = int(_arg_value(args, "--seed", "20260824"))
	p["all_ai"] = true
	p["probe_mode"] = true
	GameState.pending_race = p
	SceneRouter.clear()
	var race := RaceScene.create(p)
	SceneRouter.mount(race, "race")
	var wall_start := Time.get_ticks_msec()
	var watchdog := 300000.0
	var last_status := 0
	while is_instance_valid(race) and race.race_manager.race_state < RaceManager.RaceState.RACING and Time.get_ticks_msec() - wall_start < 20000:
		await get_tree().process_frame
	const_probe_setup(race)
	while is_instance_valid(race) and race.race_manager.results_order.size() < race.karts.size():
		if float(Time.get_ticks_msec() - wall_start) > watchdog:
			printerr("[sim] TIMEOUT on %s" % track_id)
			for kart in race.karts:
				var pr: Dictionary = race.race_manager.progress_of(kart)
				printerr("[sim]   %s idx=%s lap=%s dist=%.0f" % [kart.display_name, pr.get("idx"), pr.get("lap"), kart.distance_travelled])
			get_tree().quit(1)
			return
		if Time.get_ticks_msec() - last_status > 5000:
			last_status = Time.get_ticks_msec()
			var parts := PackedStringArray()
			for kart in race.karts:
				parts.append(str(int(kart.distance_travelled)))
			print("[sim] t=%.1fs fin=%d/%d dist=%s" % [race.race_manager.race_time, race.race_manager.results_order.size(), race.karts.size(), " ".join(parts)])
		await get_tree().process_frame
	var total_time: float = race.race_manager.race_time
	var stuck_found := false
	for kart in race.karts:
		if kart.distance_travelled < 50.0:
			stuck_found = true
	var finished_all: bool = race.race_manager.results_order.size() >= race.karts.size()
	print("[sim] %s finished=%s time=%.1fs stuck=%s" % [track_id, finished_all, total_time, stuck_found])
	get_tree().quit(0 if (finished_all and not stuck_found) else 1)

func _log_cpinfo(race: RaceScene) -> void:
	var L: float = race.race_manager.track_length
	var nn: int = race.race_manager.samples.size()
	var idx_list := PackedStringArray()
	for ci2 in mini(4, race.race_manager.checkpoints.size()):
		idx_list.append(str(race.race_manager.checkpoints[ci2]["idx"]))
	print("[cpinfo] L=%.1f n=%d spacing=%.3f cps=%s" % [L, nn, L / float(nn), " ".join(idx_list)])


var const_probe_debug := false

func const_probe_setup(race: RaceScene) -> void:
	print("[sim] attaching ", race.karts.size(), " probes; state=", race.race_manager.race_state)
	race.race_manager.set_meta("cp_probe", const_probe_debug)
	for kart in race.karts:
		var probe := RouteProbeC.new()
		race.add_child(probe)
		probe.setup(kart, race.race_manager)

func _run_dedicated_server(args: Array) -> void:
	var port := int(_arg_value(args, "--port", str(GameConfig.DEFAULT_PORT)))
	var max_players := int(_arg_value(args, "--max-players", str(GameConfig.MAX_NET_PLAYERS)))
	var rules := GameState.default_race_params()
	rules["track"] = _arg_value(args, "--track", "meadowrise")
	rules["mode"] = int(_arg_value(args, "--mode", str(GameState.Mode.QUICK_RACE)))
	rules["speed_class"] = int(_arg_value(args, "--speed-class", "1"))
	rules["laps"] = int(_arg_value(args, "--laps", "3"))
	if "--password" in args:
		rules["password"] = _arg_value(args, "--password", "")
	NetManager.dedicated = true
	NetManager.min_players_to_start = mini(int(_arg_value(args, "--min-ready", "2")), max_players)
	NetManager.rules = rules
	NetManager.host_game(port, max_players, rules)
	NetManager.race_start_requested.connect(func(params: Dictionary):
		params["ai_count"] = maxi(11 - NetManager.players.size(), 2)
		MainRouter.launch_race(params))
	print("[server] dedicated server listening on port %d" % port)
	print("[server] rules: track=%s mode=%d class=%d laps=%d" % [rules["track"], rules["mode"], rules["speed_class"], rules["laps"]])

func _selftest_join_result(success: bool, reason: String, ok: Dictionary) -> void:
	if success:
		ok["v"] = true
	else:
		printerr("[net-client] join failed: ", reason)

func _run_net_selftest(args: Array) -> void:
	var host_ip := _arg_value(args, "--host", "127.0.0.1")
	var port := int(_arg_value(args, "--port", str(GameConfig.DEFAULT_PORT)))
	var ok := {"v": false}
	NetManager.join_result.connect(_selftest_join_result.bind(ok))
	NetManager.join_game(host_ip, port, "SelfTest")
	for i in 60:
		await get_tree().create_timer(0.25).timeout
		if ok["v"]:
			break
	if ok["v"]:
		NetManager.set_local_ready(true)
		await get_tree().create_timer(1.0).timeout
	print("[net-client] joined=", ok["v"])
	get_tree().quit(0 if ok["v"] else 1)

func _run_repro_floor() -> void:
	pass
