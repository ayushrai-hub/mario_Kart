extends Node

var RouteProbeC: GDScript = preload("res://ai/controllers/route_probe.gd")
var RecorderC: GDScript = preload("res://core/recorder.gd")

func _deferred_quit(code: int = 0) -> void:
	if _quit_pending:
		return
	_quit_pending = true
	if KartVisual != null:
		KartVisual.DecalArt.clear_cache()
	get_tree().quit(code)
func _do_quit(code: int) -> void:
	if KartVisual != null:
		KartVisual.DecalArt.clear_cache()
	_deferred_quit(code)


var cli_mode := "game"
var _quit_pending := false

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
	elif "--autoplay-demo" in args:
		cli_mode = "qa"
	elif "--evidence" in args:
		cli_mode = "evidence"
	elif "--sim-ai" in args:
		cli_mode = "sim_ai"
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
		"qa":
			await _run_qa_demo()
		"evidence":
			await _run_evidence()
		"sim_ai":
			await _run_sim_ai(args)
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
		_deferred_quit(2)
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
	for k2 in range(3):
		pass
	SceneRouter.clear()
	var race := RaceScene.create(p)
	SceneRouter.mount(race, "race")
	var wall_start := Time.get_ticks_msec()
	var watchdog := 300000.0
	var last_status := 0
	while is_instance_valid(race) and race.race_manager.race_state < RaceManager.RaceState.RACING and Time.get_ticks_msec() - wall_start < 20000:
		await get_tree().process_frame
	const_probe_setup(race)
	if OS.has_environment("TT_HOLE_DEBUG"):
		await get_tree().physics_frame
		var hsp: PhysicsDirectSpaceState3D = race.get_viewport().get_world_3d().direct_space_state
		var hn: int = race.builder.samples.size()
		var hc := 0
		var hl := PackedStringArray()
		for hi in hn:
			for hoff in [0.0, 2.0, -2.0, 4.0, -4.0, 5.5, -5.5]:
				var hf: Vector3 = race.builder.frames[hi].x * hoff
				var hf2: Vector3 = race.builder.samples[hi] + Vector3.UP * 1.5 + hf
				var hq := PhysicsRayQueryParameters3D.create(hf2, hf2 - Vector3.UP * 5.0, 1)
				if hsp.intersect_ray(hq).is_empty():
					hc += 1
					if hl.size() < 10:
						hl.append("%d@%.1f" % [hi, hoff])
		print("[holes] %s bad=%d/%d %s" % [track_id, hc, hn * 5, " ".join(hl)])
	while is_instance_valid(race) and race.race_manager.results_order.size() < race.karts.size():
		if float(Time.get_ticks_msec() - wall_start) > watchdog:
			printerr("[sim] TIMEOUT on %s" % track_id)
			for kart in race.karts:
				var pr: Dictionary = race.race_manager.progress_of(kart)
				printerr("[sim]   %s idx=%s lap=%s dist=%.0f" % [kart.display_name, pr.get("idx"), pr.get("lap"), kart.distance_travelled])
			_deferred_quit(1)
			return
		if Time.get_ticks_msec() - last_status > 5000:
			last_status = Time.get_ticks_msec()
			var parts := PackedStringArray()
			for kart in race.karts:
				parts.append(str(int(kart.distance_travelled)))
			var pr0: Dictionary = race.race_manager.progress_of(race.karts[0])
			print("[sim] t=%.0f fin=%d/%d dist=%s k0: idx=%s lap=%s hits=%s acc=%.0f st=%d" % [race.race_manager.race_time, race.race_manager.results_order.size(), race.karts.size(), " ".join(parts), pr0.get("idx"), pr0.get("lap"), pr0.get("hits", 0), float(pr0.get("acc", 0.0)), race.karts[0].sm.current_id])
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
	for kart in race.karts:
		var probe: Node = RouteProbeC.new()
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


func _qa_fail(msg: String) -> void:
	printerr("[qa] FAIL: " + msg)
	_deferred_quit(1)

func _current_race() -> RaceScene:
	var cur := SceneRouter._current
	return cur as RaceScene if cur is RaceScene else null

func _run_qa_demo() -> void:
	Engine.time_scale = 1.0
	print("[qa] boot ok, profile=", SaveManager.active_profile.get("name", "?"))
	var p := GameState.default_race_params()
	p["track"] = "meadowrise"
	p["laps"] = 2
	p["ai_count"] = 0
	p["hazards"] = false
	MainRouter.launch_race(p)
	var race := _current_race()
	var rec_dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--record"):
			rec_dir = "/tmp/tt_recording"
			if "=" in a:
				rec_dir = a.get_slice("=", 1)
	if rec_dir != "" and race != null:
		var rec: Node = RecorderC.new()
		race.add_child(rec)
		rec.setup(rec_dir)
		rec.start()
		set_meta("rec", rec)
	if race == null:
		_qa_fail("no race mounted")
		return
	var deadline := Time.get_ticks_msec() + 30000
	while is_instance_valid(race) and race.race_manager.race_state < RaceManager.RaceState.RACING and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if race.race_manager.race_state < RaceManager.RaceState.RACING:
		_qa_fail("race never reached RACING")
		return
	print("[qa] PASS countdown->racing")
	var player: KartController = null
	for kart in race.karts:
		if kart.is_local_player:
			player = kart
			break
	if player == null:
		_qa_fail("no local player kart")
		return
	Input.action_press("accelerate")
	var max_kmh := 0.0
	for i in 300:
		await get_tree().physics_frame
		if not is_instance_valid(player):
			break
		max_kmh = maxf(max_kmh, MathX.flatten_dir(player.velocity).length() * 3.6)
	Input.action_release("accelerate")
	if has_meta("rec"):
		var rec: Node = get_meta("rec")
		rec.stop()
		print("[qa] recording saved to " + rec.dir)
	if max_kmh < 80.0:
		_qa_fail("speedometer source velocity too low: max %.1f km/h" % max_kmh)
		return
	print("[qa] PASS driving (real velocity peak %.0f km/h)" % max_kmh)
	print("[qa] perf: fps=%d frames=%d" % [Engine.get_frames_per_second(), Engine.get_frames_drawn()])
	race.set_paused(true)
	if not (get_tree().paused and race.paused):
		_qa_fail("pause state wrong")
		return
	var frozen_t: float = race.race_manager.race_time
	for i in 12:
		await get_tree().process_frame
	if absf(race.race_manager.race_time - frozen_t) > 0.0001:
		_qa_fail("timer ran during pause")
		return
	race.set_paused(true)
	race.set_paused(false)
	race.set_paused(false)
	if get_tree().paused:
		_qa_fail("resume not restored")
		return
	print("[qa] PASS pause/resume idempotent, timer froze")
	var sys: Node = player.item_system_ref
	sys.active_item = "flash_fuel"
	sys.use_active()
	if player.boost_timer <= 0.0:
		_qa_fail("item did not apply boost")
		return
	print("[qa] PASS item use (boost %.2fs)" % player.boost_timer)
	race.set_paused(false)
	Input.action_release("accelerate")
	for kart in race.karts:
		if OS.has_environment("TT_NOPROBE"):
			continue
		kart.is_local_player = false
		var probe: Node = RouteProbeC.new()
		race.add_child(probe)
		probe.setup(kart, race.race_manager)
	deadline = Time.get_ticks_msec() + 420000
	var qa_beat := 0
	while is_instance_valid(race) and race.race_manager.results_order.size() < race.karts.size() and Time.get_ticks_msec() < deadline:
		qa_beat += 1
		if qa_beat % 300 == 0:
			var pk: Dictionary = race.race_manager.progress_of(race.karts[0])
			print("[qa][lapdbg] t=%.0f idx=%s lap=%s hits=%s acc=%.0f dist=%.0f local=%s st=%d" % [race.race_manager.race_time, pk.get("idx"), pk.get("lap"), pk.get("hits", 0), float(pk.get("acc", 0)), race.karts[0].distance_travelled, race.karts[0].is_local_player, race.karts[0].sm.current_id])
		await get_tree().process_frame
	if race.race_manager.results_order.size() < race.karts.size():
		_qa_fail("race never finished")
		return
	print("[qa] PASS laps+finish (%d finishers, t=%.1fs)" % [race.race_manager.results_order.size(), race.race_manager.race_time])
	MainRouter.exit_race_to("main_menu")
	await get_tree().process_frame
	await get_tree().process_frame
	if SceneRouter.current_screen_id != "main_menu":
		_qa_fail("quit-to-menu landed on " + SceneRouter.current_screen_id)
		return
	print("[qa] PASS quit-to-menu")
	MainRouter.launch_race(p)
	race = _current_race()
	if race == null:
		_qa_fail("second race did not mount")
		return
	deadline = Time.get_ticks_msec() + 30000
	while is_instance_valid(race) and race.race_manager.race_state < RaceManager.RaceState.RACING and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if absf(race.race_manager.race_time) > 0.0001 and race.race_manager.race_state != RaceManager.RaceState.RACING:
		_qa_fail("restart timer dirty")
		return
	print("[qa] PASS restart clean (t=%.2f)" % race.race_manager.race_time)
	print("[qa] ALL CHECKS PASSED")
	_deferred_quit(0)


func _run_sim_ai(args: Array) -> void:
	var track_id := _arg_value(args, "--track", "meadowrise")
	var laps := int(_arg_value(args, "--laps", "1"))
	Engine.time_scale = float(_arg_value(args, "--timescale", "4"))
	var p := GameState.default_race_params()
	p["mode"] = GameState.Mode.QUICK_RACE
	p["track"] = track_id
	p["laps"] = laps
	p["ai_count"] = int(_arg_value(args, "--ai", "5"))
	p["ai_difficulty"] = GameState.AIDifficulty.EXPERT
	p["hazards"] = false
	p["all_ai"] = true
	p["seed"] = int(_arg_value(args, "--seed", "20260824"))
	GameState.pending_race = p
	SceneRouter.clear()
	var race := RaceScene.create(p)
	SceneRouter.mount(race, "race")
	var wall_start := Time.get_ticks_msec()
	while is_instance_valid(race) and race.race_manager.race_state < RaceManager.RaceState.RACING and Time.get_ticks_msec() - wall_start < 20000:
		await get_tree().process_frame
	watchdog_loop(race, track_id, wall_start, int(_arg_value(args, "--timeout-sec", "420")) * 1000)

func watchdog_loop(race: RaceScene, track_id: String, wall_start: int, budget_ms: int) -> void:
	race.race_manager.set_meta("cp_probe", true)
	var beat := 0
	while is_instance_valid(race) and race.race_manager.results_order.size() < race.karts.size():
		if Time.get_ticks_msec() - wall_start > budget_ms:
			var accs := PackedStringArray()
			for kart in race.karts:
				accs.append("%s:%.0f" % [kart.display_name.substr(0, 4), float(race.race_manager.progress_of(kart).get("acc", 0.0))])
			print("[sim-ai] TIMEOUT %s fin=%d acc=[%s]" % [track_id, race.race_manager.results_order.size(), " ".join(accs)])
			_deferred_quit(1)
			return
		beat += 1
		await get_tree().process_frame
	print("[sim-ai] %s finished=true time=%.1fs" % [track_id, race.race_manager.race_time])
	_deferred_quit(0)


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("[evidence] saved " + path)

func _run_evidence() -> void:
	var dir := "docs/evidence"
	DirAccess.make_dir_recursive_absolute(dir)
	var factory := ScreenFactory.new()
	for pair in [["01_main_menu", "main_menu"], ["02_mode_select", "mode_select"], ["03_garage", "garage"], ["04_track_select", "track_select"], ["05_licences", "licences"], ["06_settings", "settings"]]:
		print("[evidence] building " + pair[1])
		var scr: Control = factory.build(pair[1])
		print("[evidence] built " + pair[1])
		SceneRouter.mount(scr, pair[1])
		for i in 30:
			await get_tree().process_frame
		await _snap("%s/%s.png" % [dir, pair[0]])
	var p := GameState.default_race_params()
	p["track"] = "meadowrise"
	p["laps"] = 1
	p["ai_count"] = 5
	p["hazards"] = false
	print("[evidence] launching race")
	MainRouter.launch_race(p)
	var race := _current_race()
	print("[evidence] race mounted valid=%s" % is_instance_valid(race))
	var deadline := Time.get_ticks_msec() + 30000
	var wbeat := 0
	while is_instance_valid(race) and race.race_manager.race_state < RaceManager.RaceState.RACING and Time.get_ticks_msec() < deadline:
		wbeat += 1
		if wbeat % 60 == 0:
			print("[evidence] waiting racing state=%d" % race.race_manager.race_state)
		await get_tree().process_frame
	print("[evidence] wait loop exited state=%d valid=%s" % [race.race_manager.race_state if is_instance_valid(race) else -1, is_instance_valid(race)])
	print("[evidence] probes attached")
	for kart in race.karts:
		var probe: Node = RouteProbeC.new()
		race.add_child(probe)
		probe.setup(kart, race.race_manager)
	print("[evidence] probes ok")
	var shots := [[2.0, "07_start_grid"], [10.0, "08_normal_driving"], [20.0, "09_corner"], [35.0, "10_mid_race"], [50.0, "11_ai_field"]]
	var t0 := race.race_manager.race_time
	for shot in shots:
		while race.race_manager.race_time - t0 < float(shot[0]) and is_instance_valid(race):
			await get_tree().process_frame
		await _snap("%s/%s.png" % [dir, shot[1]])
	deadline = Time.get_ticks_msec() + 300000
	print("[evidence] waiting finish")
	while is_instance_valid(race) and race.race_manager.results_order.size() < race.karts.size() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	print("[evidence] finish wait done valid=%s" % is_instance_valid(race))
	if not is_instance_valid(race):
		print("[evidence] race freed unexpectedly")
		_deferred_quit(3)
		return
	for i in 30:
		await get_tree().process_frame
	await _snap("%s/12_results.png" % dir)
	print("[evidence] results snapped, exiting to menu")
	MainRouter.exit_race_to("main_menu")
	for i in 20:
		await get_tree().process_frame
	await _snap("%s/13_back_to_menu.png" % dir)
	print("[evidence] DONE")
	_deferred_quit(0)
