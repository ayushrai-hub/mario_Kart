class_name RaceScene
extends Node3D

var params: Dictionary
var track_def: TrackDef
var builder: TrackBuilder
var built: Dictionary
var race_manager: RaceManager
var item_world: ItemWorld
var race_sync: Node
var karts: Array = []
var cameras: Array = []
var huds: Array = []
var ghost_recorder: Node
var ghost_player: Node
var challenge_runner: Node
var battle_mode: Node
var countdown_label: Label
var pause_menu: CanvasLayer
var paused := false
var finished_ui_shown := false

static func create(p_params: Dictionary) -> RaceScene:
	var s := RaceScene.new()
	s.params = p_params
	s.name = "RaceScene"
	return s

func _ready() -> void:
	track_def = ContentRegistry.track_by_id(str(params.get("track", "meadowrise")))
	if track_def == null:
		track_def = ContentRegistry.track_by_id("meadowrise")
	builder = TrackBuilder.new()
	builder.spawn_hazards = bool(params.get("hazards", true))
	var eff_def: TrackDef = track_def.clone_for_runtime()
	if track_def.is_arena or track_def.is_free_hub:
		eff_def.points = TrackDef.generated_loop(maxf(track_def.base_width * 0.62, 34.0), 0.06, 2, int(track_def.prop_seed), 0.0, 32)
		eff_def.base_width = track_def.base_width
	built = builder.build(eff_def)
	params["track_def"] = eff_def
	add_child(built["root"])
	if bool(params.get("mirrored", false)):
		built["root"].scale.x = -1.0
	race_manager = RaceManager.new()
	race_manager.name = "RaceManager"
	add_child(race_manager)
	race_manager.configure(params, _effective_built())
	item_world = ItemWorld.new()
	item_world.name = "ItemWorld"
	add_child(item_world)
	item_world.setup(race_manager)
	race_manager.item_world = item_world
	_spawn_karts()
	for kart in karts:
		if not is_instance_valid(kart):
			continue
		var n := builder.samples.size()
		var s_idx := MathX.wrap_index(int(race_manager._nearest_index_windowed(kart.global_position, 0)), n)
		var T := MathX.flatten_dir(builder.tangents[s_idx])
		if T.length_squared() > 0.001:
			T = T.normalized()
			kart.rotation.y = atan2(-T.x, -T.z)
		if OS.has_environment("TT_YAW_DEBUG"):
			var f2: Vector3 = -kart.global_transform.basis.z
			print("[snap] %s idx=%d T=%s yaw=%.2f fwd_after=%s" % [kart.display_name, s_idx, str(T.snapped(Vector3.ONE * 0.01)), kart.rotation.y, str(MathX.flatten_dir(f2).normalized().snapped(Vector3.ONE * 0.01))])
	race_manager.register_karts(karts)
	_setup_cameras_and_huds()
	_connect_track_interactions()
	if int(params.get("mode", 0)) == GameState.Mode.TIME_ATTACK:
		_setup_ghosts()
	if GameState.is_battle(int(params.get("mode", 0))):
		battle_mode = BattleModes.create(int(params["mode"]), self)
		add_child(battle_mode)
	if int(params.get("mode", 0)) == GameState.Mode.LICENCE:
		challenge_runner = ChallengeRunner.new()
		add_child(challenge_runner)
		challenge_runner.setup(self, ContentRegistry.licences[clampi(int(params.get("challenge_index", 0)), 0, ContentRegistry.licences.size() - 1)])
	if int(params.get("mode", 0)) == GameState.Mode.DRIVE_PARK:
		_setup_drive_park_portals()
	if NetManager.in_lobby or NetManager.is_host:
		race_sync = load("res://multiplayer/race_sync.gd").new()
		add_child(race_sync)
		race_sync.setup(self)
	race_manager.is_authority = not (NetManager.in_lobby and not NetManager.is_host)
	_build_countdown_overlay()
	EventBus.race_finished.connect(_on_race_finished)
	await get_tree().create_timer(0.4).timeout
	race_manager.start_race_sequence()

func _effective_built() -> Dictionary:
	return {
		"samples": builder.samples, "frames": builder.frames, "tangents": builder.tangents,
		"widths": builder.widths, "length": builder.curve_length, "checkpoints": built["checkpoints"],
		"branches": built["branches"], "recovery_points": built["recovery_points"],
		"grid": built["grid"], "gates": built["gates"]
	}

func _spawn_karts() -> void:
	var roster: Array = _build_roster()
	for i in roster.size():
		var entry: Dictionary = roster[i]
		var slot_tf: Transform3D = built["grid"][i % built["grid"].size()]
		var kart := KartController.new()
		kart.name = "Kart%d" % i
		kart.display_name = str(entry.get("name", "AI %d" % i))
		kart.device_id = int(entry.get("device", -99))
		kart.is_local_player = entry["kind"] == "local" and not bool(params.get("all_ai", false))
		kart.is_ai = entry["kind"] == "ai" or bool(params.get("all_ai", false)) and entry["kind"] != "remote"
		kart.is_remote = entry["kind"] == "remote"
		kart.team = i % 2 if bool(params.get("teams", false)) else -1
		var loadout: Dictionary = entry.get("loadout", {})
		var stats := ChassisDB.combined_stats(
			str(loadout.get("chassis", "meridian")), str(loadout.get("engine", "e_civic_flow")),
			str(loadout.get("tyres", "t_allroad")), str(loadout.get("spoiler", "none")),
			str(loadout.get("front", "none")))
		kart.setup(loadout, stats, GameState.SPEED_CLASS_TOP_SPEED[int(params.get("speed_class", 1))])
		add_child(kart)
		kart.global_transform = _slot_with_direction(slot_tf, i)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.35, 0.75, 2.3)
		shape.shape = box
		shape.position.y = 0.45
		kart.add_child(shape)
		var vis := KartVisual.create(kart)
		kart.visual = vis
		kart.add_child(vis)
		var trail_id := str(loadout.get("trail", "trail_sparks"))
		for t in CosmeticDB.TRAILS:
			if t["id"] == trail_id:
				vis.set_trail_color(Color(t["color"]))
		kart.engine_voice = AudioManager.acquire_engine_voice()
		kart.add_child(kart.engine_voice)
		kart.engine_voice.volume_db = -14.0 if not kart.is_local_player else -6.0
		var sys := ItemSystem.new()
		sys.name = "ItemSystem"
		sys.setup(kart, race_manager)
		kart.add_child(sys)
		kart.item_system_ref = sys
		var rec := RecoveryManager.new()
		rec.name = "RecoveryManager"
		rec.kart = kart
		rec.race_manager = race_manager
		kart.add_child(rec)
		if bool(params.get("probe_mode", false)):
			kart.set_physics_process(false)
		elif kart.is_ai:
			var ai := AIController.new()
			kart.add_child(ai)
			ai.setup(kart, race_manager, int(params.get("ai_difficulty", 1)), int(params.get("seed", 7)) + i)
		elif kart.is_local_player:
			pass
		else:
			kart.sm.start(KartController.S.REMOTE)
			kart.collision_layer = 0
		karts.append(kart)

func _slot_with_direction(slot_tf: Transform3D, slot: int) -> Transform3D:
	var tf := slot_tf
	tf.origin += tf.basis.y * 1.0
	var dir_sign := 1.0
	if bool(params.get("reversed", false)):
		dir_sign = -1.0
	var n := builder.samples.size()
	var back_meters := 6.0 + float(slot / 2) * 4.2
	var idx := MathX.wrap_index(-int(back_meters / TrackBuilder.SAMPLE_SPACING), n)
	if slot >= built["grid"].size():
		idx = MathX.wrap_index(idx + slot, n)
	var T := MathX.flatten_dir(builder.tangents[idx] * dir_sign)
	if T.length_squared() < 0.001:
		T = Vector3.FORWARD
	T = T.normalized()
	var yaw := atan2(-T.x, -T.z)
	tf.basis = Basis(Vector3.UP, yaw)
	return tf

func _build_roster() -> Array:
	var roster: Array = []
	var used_racers: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(params.get("seed", 42))
	var local_count := maxi(int(GameState.local_players.size()), 1)
	for lp_i in local_count:
		var lp: Dictionary = GameState.local_players[lp_i] if lp_i < GameState.local_players.size() else {"device": -1}
		var lo := _profile_loadout(lp)
		used_racers.append(str(lo.get("racer", "")))
		roster.append({"name": str(SaveManager.active_profile.get("name", "Player")) if lp_i == 0 else "Player %d" % (lp_i + 1), "kind": "local", "device": int(lp.get("device", -1)), "loadout": lo})
	for np in params.get("net_players", []):
		var nlo: Dictionary = SaveManager._default_loadout()
		nlo["racer"] = str(np.get("racer", "")) if str(np.get("racer", "")) != "" else "kest"
		nlo["chassis"] = str(np.get("chassis", "")) if str(np.get("chassis", "")) != "" else "meridian"
		roster.append({"name": MathX.sanitize_name(str(np.get("name", "Net Player"))), "kind": "remote", "loadout": nlo})
	if not GameState.is_battle(int(params.get("mode", 0))):
		var ai_count := int(params.get("ai_count", 7))
		var ids := ContentRegistry.racers.keys()
		var chassis_ids := ContentRegistry.chassis.keys()
		for a in mini(ai_count, GameConfig.MAX_RACERS - roster.size()):
			var racer_id := ""
			for attempt in 12:
				var cand := str(ids[rng.randi_range(0, ids.size() - 1)])
				if cand not in used_racers:
					racer_id = cand
					break
			if racer_id == "":
				racer_id = str(ids[a % ids.size()])
			used_racers.append(racer_id)
			var lo := SaveManager._default_loadout()
			lo["racer"] = racer_id
			lo["chassis"] = str(chassis_ids[rng.randi_range(0, chassis_ids.size() - 1)])
			lo["paint_main"] = Color.from_hsv(rng.randf(), 0.65, 0.9).to_html(false)
			roster.append({"name": ContentRegistry.racers[racer_id]["name"], "kind": "ai", "loadout": lo})
	return roster.slice(0, GameConfig.MAX_RACERS)

func _profile_loadout(lp: Dictionary) -> Dictionary:
	var lo: Dictionary = SaveManager.active_profile.get("loadouts", [{}])[clampi(int(lp.get("loadout_index", 0)), 0, 0)] if not SaveManager.active_profile.get("loadouts", []).is_empty() else SaveManager._default_loadout()
	if str(lp.get("racer", "")) != "":
		lo = lo.duplicate(true)
		lo["racer"] = str(lp["racer"])
	if str(lp.get("chassis", "")) != "":
		lo["chassis"] = str(lp["chassis"])
	return lo

func _setup_cameras_and_huds() -> void:
	await get_tree().physics_frame
	var locals: Array = []
	for kart in karts:
		if kart.is_local_player:
			locals.append(kart)
	if locals.is_empty():
		locals.append(karts[0])
	if locals.size() == 1:
		var cam := ChaseCamera.new()
		add_child(cam)
		cam.set_target(locals[0])
		cam.snap_to_target()
		cam.make_current()
		cameras.append(cam)
		var hud := HUDBuilder.build(locals[0], race_manager, self)
		add_child(hud)
		huds.append(hud)
	else:
		Splitscreen.build(self, locals)

func _connect_track_interactions() -> void:
	for gate in built["gates"]:
		gate.body_entered.connect(_gate_entered.bind(gate))
	for pad_area in _find_boost_pads():
		pad_area.body_entered.connect(_pad_entered)

func _gate_entered(body: Node3D, gate: Area3D) -> void:
	if body is KartController and bool(gate.get_meta("gate_active", true)):
		var sys: Node = body.item_system_ref
		if sys != null and sys.can_pickup():
			if race_manager.is_authority or body.is_local_player:
				sys.grant_roll()
				gate.set_meta("gate_active", false)
				gate.set_meta("gate_respawn", 4.0)
				gate.get_child(1).visible = false

func _pad_entered(body: Node3D) -> void:
	if body is KartController:
		body.authorize_upward()
		body.boost_timer = maxf(body.boost_timer, 0.85)
		body.boost_power_mult = 1.28
		body.drift_energy = minf(body.drift_energy + 0.4, 1.0)
		EventBus.play_sfx("boost_spark")

func _find_boost_pads() -> Array:
	var pads: Array = []
	for child in built["root"].get_children():
		if child is Area3D and child.has_meta("boost_pad"):
			pads.append(child)
	return pads

func _physics_process(_delta: float) -> void:
	for kart in karts:
		if not is_instance_valid(kart) or not kart.is_local_player:
			continue
	for hz in built["root"].get_children():
		if hz is HazardActor and hz.state == "active":
			for kart in karts:
				if is_instance_valid(kart) and hz.overlaps_kart(kart.global_position, 4.5):
					if hz.damage:
						race_manager.apply_hit(null, kart, "hazard")
					elif hz.push_force > 0.0:
						var dir: Vector3 = (kart.global_position - hz.global_position).normalized()
						kart.velocity += dir * hz.push_force * get_physics_process_delta_time() * 30.0

func _build_countdown_overlay() -> void:
	countdown_label = Label.new()
	countdown_label.add_theme_font_size_override("font_size", 120)
	countdown_label.add_theme_color_override("font_color", Color("#ffb454"))
	countdown_label.set_anchors_preset(Control.PRESET_CENTER)
	countdown_label.visible = false
	var layer := CanvasLayer.new()
	layer.add_child(countdown_label)
	add_child(layer)
	race_manager.countdown_number.connect(_on_countdown_tick)

func _on_countdown_tick(n: int) -> void:
	countdown_label.visible = true
	countdown_label.text = str(n) if n > 0 else "GO!"
	if n == 2:
		race_manager.notify_countdown_midpoint()
	if n == 0:
		get_tree().create_timer(0.8).timeout.connect(hide_countdown)

func hide_countdown() -> void:
	countdown_label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	if race_manager.race_state == RaceManager.RaceState.RESULTS:
		return
	set_paused(not paused)

func set_paused(state: bool) -> void:
	if paused == state:
		return
	paused = state
	get_tree().paused = paused
	if paused and pause_menu == null:
		pause_menu = HUDBuilder.build_pause_menu(self)
		pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(pause_menu)
	if pause_menu != null:
		pause_menu.visible = paused
		if paused:
			var first := pause_menu.find_child("*", true, false)
			for btn in [pause_menu.find_child("ResumeBtn", true, false)]:
				if btn is Button:
					(btn as Button).grab_focus()

func _on_race_finished(results: Array) -> void:
	if finished_ui_shown:
		return
	finished_ui_shown = true
	get_tree().paused = false
	var layer := HUDBuilder.build_results(results, self)
	add_child(layer)
	var any_local_win: bool = results[0].get("is_local_player", false)
	for kart in karts:
		if kart.visual != null:
			if kart.finish_locked and results_order_place(kart) == 1:
				kart.visual.play_victory()
			elif kart.is_local_player and not any_local_win:
				kart.visual.play_defeat()
	for cam in cameras:
		cam.finish_cinematic()

func results_order_place(kart: KartController) -> int:
	return race_manager.results_order.find(kart) + 1

func _setup_ghosts() -> void:
	ghost_recorder = load("res://modes/time_attack_ghost.gd").new()
	add_child(ghost_recorder)
	ghost_recorder.setup_recorder(self)
	var ghost_slot := str(params.get("ghost_file", ""))
	if ghost_slot != "":
		ghost_player = load("res://modes/time_attack_ghost.gd").new()
		add_child(ghost_player)
		ghost_player.setup_player(self, ghost_slot)

func _setup_drive_park_portals() -> void:
	for portal in track_def.portals:
		var t := float(portal["t"])
		var idx := builder.idx_from_t(t)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 2.2
		torus.outer_radius = 2.8
		ring.mesh = torus
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#59d6ff")
		m.emission_enabled = true
		m.emission = Color("#59d6ff")
		ring.material_override = m
		ring.position = builder.samples[idx] + Vector3.UP * 2.5
		add_child(ring)
		var area := Area3D.new()
		var cs := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 3.0
		cs.shape = sph
		area.add_child(cs)
		area.position = ring.position
		area.set_meta("portal_track", str(portal["track"]))
		area.body_entered.connect(_portal_entered.bind(area))
		add_child(area)

func _portal_entered(body: Node3D, area: Area3D) -> void:
	if body is KartController and body.is_local_player:
		var p := GameState.default_race_params()
		p["track"] = str(area.get_meta("portal_track"))
		p["ai_count"] = 5
		MainRouter.launch_race(p)
