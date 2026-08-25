class_name RaceManager
extends Node

enum RaceState { LOADING, GRID_INTRO, COUNTDOWN, RACING, FINAL_LAP, FINISHED_WAIT, RESULTS }
enum FinishKind { RACE, ELIMINATION, TIMEOUT }

signal state_changed(new_state: int)
signal countdown_number(n: int)
signal go()
signal positions_updated(order: Array)
signal kart_finished(kart: Node, place: int)
signal elimination_happened(kart: Node, place: int)

const SAMPLE_SPACING_AI := 2.0

var params: Dictionary = {}
var karts: Array = []
var samples := PackedVector3Array()
var frames: Array[Basis] = []
var tangents := PackedVector3Array()
var widths := PackedFloat32Array()
var track_length := 0.0
var checkpoints: Array = []
var branches: Array = []
var recovery_points: Array = []
var grid: Array = []
var gates: Array = []
var item_world: ItemWorld
var race_state: int = RaceState.LOADING
var race_time := 0.0
var countdown_value := 3
var total_laps := 3
var results_order: Array = []
var finish_kind := FinishKind.RACE
var elimination_thresholds: Array = []
var is_authority := true
var rng := RandomNumberGenerator.new()
var _countdown_timer := 0.0
var _start_window_open := false
var _start_boost_hits: Dictionary = {}
var _progress_cache: Dictionary = {}
var _wrong_way_timers: Dictionary = {}
var _item_rate_limits: Dictionary = {}
var _finish_grace := 60.0
var _winner_time := -1.0
var battle_scores: Dictionary = {}
var battle_time_limit := 150.0
var clash_sector_size := 4
var clash_eliminate_count := 1
var _last_elimination_checkpoint := -1
var _rank_accum := 0.0
var road_min_y := -20.0

func configure(p_params: Dictionary, built: Dictionary) -> void:
	params = p_params
	samples = built["samples"]
	frames = built["frames"]
	tangents = built["tangents"]
	widths = built["widths"]
	track_length = float(built["length"])
	checkpoints = built["checkpoints"]
	branches = built["branches"]
	recovery_points = built["recovery_points"]
	grid = built["grid"]
	gates = built["gates"]
	total_laps = int(params.get("laps", 3))
	rng.seed = int(params.get("seed", 12345))
	road_min_y = samples[0].y
	for smp in samples:
		road_min_y = minf(road_min_y, smp.y)
	if int(params.get("mode", 0)) == GameState.Mode.CHECKPOINT_CLASH:
		elimination_thresholds = [0.25, 0.5, 0.75]

func register_karts(p_karts: Array) -> void:
	karts = p_karts
	for i in karts.size():
		var kart: KartController = karts[i]
		kart.kart_index = i
		kart.race_manager = self
		var start_idx := _nearest_index_windowed(kart.global_position, int(grid.size() > 0))
		var spacing0 := track_length / float(samples.size())
		var acc0 := float(start_idx) * spacing0
		_progress_cache[kart.get_instance_id()] = {"idx": start_idx, "lap": 0, "cp_next": 1, "prev_idx": start_idx, "acc": acc0, "acc_at_start": acc0, "lap_abs": 0, "s": float(start_idx) * spacing0}
		_wrong_way_timers[kart.get_instance_id()] = 0.0

func start_race_sequence() -> void:
	race_state = RaceState.GRID_INTRO
	state_changed.emit(race_state)
	for kart in karts:
		kart.sm.transition(KartController.S.COUNTDOWN)
	var intro_time := 2.2 if bool(SettingsManager.get_value("video", "auto_cinematics")) else 0.8
	get_tree().create_timer(intro_time).timeout.connect(_begin_countdown)

func _begin_countdown() -> void:
	if race_state != RaceState.GRID_INTRO:
		return
	race_state = RaceState.COUNTDOWN
	state_changed.emit(race_state)
	countdown_value = 3
	_countdown_timer = 0.0
	_tick_countdown()

func _tick_countdown() -> void:
	if race_state != RaceState.COUNTDOWN:
		return
	countdown_number.emit(countdown_value)
	EventBus.countdown_tick.emit(countdown_value)
	EventBus.play_sfx("countdown_beep")
	countdown_value -= 1
	if countdown_value < 0:
		_go_race()
	else:
		get_tree().create_timer(0.9).timeout.connect(_tick_countdown)

func _go_race() -> void:
	_start_window_open = false
	race_state = RaceState.RACING
	if int(params.get("laps", 3)) == 1:
		pass
	state_changed.emit(race_state)
	go.emit()
	EventBus.play_sfx("countdown_go")
	for kart in karts:
		kart.begin_race()
		var hits: int = int(_start_boost_hits.get(kart.get_instance_id(), 0))
		if hits > 0:
			kart.boost_timer = 0.7 + 0.15 * mini(hits, 2)
			kart.boost_power_mult = 1.22
			kart.sm.transition(KartController.S.BOOSTING)

func note_start_press(instance_id: int) -> void:
	if race_state == RaceState.COUNTDOWN and _start_window_open:
		_start_boost_hits[instance_id] = int(_start_boost_hits.get(instance_id, 0)) + 1

func notify_countdown_midpoint() -> void:
	_start_window_open = true

var _collisions_restored := false

func _physics_process(delta: float) -> void:
	if race_state in [RaceState.LOADING, RaceState.RESULTS]:
		return
	if race_state == RaceState.COUNTDOWN:
		return
	if race_state in [RaceState.RACING, RaceState.FINAL_LAP, RaceState.FINISHED_WAIT]:
		race_time += delta
	_offtrack_watchdog()
	_update_progress_all(delta)
	_update_positions()
	_update_gate_respawns(delta)
	if race_state == RaceState.FINAL_LAP:
		pass
	if _winner_time > 0.0 and race_time - _winner_time > _finish_grace and finish_kind == FinishKind.RACE:
		_force_finish_by_progress()

func progress_of(kart: KartController) -> Dictionary:
	return _progress_cache.get(kart.get_instance_id(), {"idx": 0, "lap": 0, "cp_next": 1})

func position_of(kart: KartController) -> int:
	var order := karts.duplicate()
	order.sort_custom(_position_compare)
	var idx := order.find(kart)
	return idx + 1 if idx >= 0 else 99

func _position_compare(a: KartController, b: KartController) -> bool:
	var pa := _total_progress(a)
	var pb := _total_progress(b)
	if pa == pb:
		return a.finish_locked and not b.finish_locked
	return pa > pb

func _total_progress(kart: KartController) -> float:
	if kart.finish_locked:
		return 100000.0 + float(karts.size() - results_order.find(kart)) * 1000.0
	var prog := progress_of(kart)
	return float(prog["lap"]) * 10000.0 + float(prog["cp_next"]) * 400.0 + _frac_to_next_cp(prog)

func _frac_to_next_cp(prog: Dictionary) -> float:
	var n := samples.size()
	var next_cp_idx := _checkpoint_sample_idx(int(prog["cp_next"]))
	var d := (int(prog["idx"]) - next_cp_idx + n) % n
	return clampf(1.0 - float(d) / float(n / checkpoints.size()), 0.0, 1.0)

func _checkpoint_sample_idx(cp: int) -> int:
	return int(checkpoints[cp % checkpoints.size()]["idx"])

func _update_progress_all(delta: float) -> void:
	var n := samples.size()
	var spacing := track_length / float(n)
	var dir_sign := -1.0 if bool(params.get("reversed", false)) else 1.0
	for kart in karts:
		if not is_instance_valid(kart):
			continue
		var kid: int = kart.get_instance_id()
		var prog: Dictionary = _progress_cache[kid]
		var prev_idx := int(prog["idx"])
		var nearest := _nearest_index_windowed(kart.global_position, prev_idx)
		prog["prev_idx"] = prev_idx
		prog["idx"] = nearest
		var s_now := float(nearest) * spacing
		var s_prev := float(prev_idx) * spacing
		var d := s_now - s_prev
		if d > track_length * 0.5:
			d -= track_length
		elif d < -track_length * 0.5:
			d += track_length
		if absf(d) > spacing * 12.0:
			d = 0.0
		prog["acc"] = float(prog.get("acc", 0.0)) + d * dir_sign
		prog["s"] = s_now
		var acc: float = prog["acc"]
		var lap: int = int(prog.get("lap", 0))
		var laps_done := int(prog.get("laps_done", 0))
		var swept := d
		if swept > 0.0 and swept < 12.0:
			for ci in checkpoints.size():
				var cs := float(checkpoints[ci]["idx"]) * spacing
				var rel := fposmod(cs - s_prev, track_length)
				if rel <= swept:
					if ci == 0:
						var acc_since_start: float = float(prog.get("acc", 0.0)) - float(prog.get("acc_at_start", 0.0))
						var enough_hits: bool = int(prog.get("hits", 0)) >= 3
						if enough_hits:
							laps_done += 1
							lap = laps_done
							_on_lap_completed(kart)
						for cclear in range(1, checkpoints.size()):
							prog.erase("hit_%d" % cclear)
						prog["hits"] = 0
						prog["acc_at_start"] = float(prog.get("acc", 0.0))
					elif int(prog.get("hit_%d" % ci, 0)) == 0:
						prog["hit_%d" % ci] = 1
						prog["hits"] = int(prog.get("hits", 0)) + 1
						EventBus.play_sfx("checkpoint")
						_check_clash_elimination(ci)
				elif ci == 0:
					pass
		_update_wrong_way(kart, delta)

func _nearest_index_windowed(pos: Vector3, around_idx: int) -> int:
	var n := samples.size()
	var best_idx := around_idx
	var best_d := INF
	var window := 40
	for off in range(-window, window + 1):
		var i := MathX.wrap_index(around_idx + off, n)
		var d := samples[i].distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best_idx = i
	if best_d > 900.0:
		for i in range(0, n, 2):
			var d := samples[i].distance_squared_to(pos)
			if d < best_d:
				best_d = d
				best_idx = i
	return best_idx

func _on_branch(idx: int) -> bool:
	for b in branches:
		if _in_span(idx, int(b["entry_idx"]), int(b["exit_idx"])):
			return true
	return false

func _in_span(idx: int, a: int, b: int) -> bool:
	var n := samples.size()
	return ((idx - a + n) % n) <= ((b - a + n) % n)

func surface_at_index(idx: int) -> String:
	var t := float(MathX.wrap_index(idx, samples.size())) / float(samples.size())
	return params.get("track_def", null).sample_surface_at(t) if params.get("track_def") != null else "road"

func width_at(idx: int) -> float:
	return widths[MathX.wrap_index(idx, samples.size())] if widths.size() > 0 else 6.0

func curvature_sign(idx: int) -> float:
	var i := MathX.wrap_index(idx, samples.size())
	var a := tangents[MathX.wrap_index(i - 3, samples.size())]
	var b := tangents[MathX.wrap_index(i + 3, samples.size())]
	var cross_y := a.cross(b).y
	return signf(cross_y) * a.angle_to(b)

func _update_wrong_way(kart: KartController, delta: float) -> void:
	var id := kart.get_instance_id()
	var prog := progress_of(kart)
	var tangent := tangents[MathX.wrap_index(int(prog["idx"]), samples.size())]
	var fwd := -kart.global_transform.basis.z
	if MathX.flatten_dir(tangent).normalized().dot(MathX.flatten_dir(fwd).normalized()) < -0.35 and MathX.flatten_dir(kart.velocity).length() > 3.0:
		_wrong_way_timers[id] = float(_wrong_way_timers.get(id, 0.0)) + delta
		if _wrong_way_timers[id] > 1.2 and not kart.is_wrong_way:
			kart.is_wrong_way = true
			EventBus.wrong_way_changed.emit(kart, true)
			EventBus.play_sfx("wrong_way")
	else:
		if kart.is_wrong_way:
			kart.is_wrong_way = false
			EventBus.wrong_way_changed.emit(kart, false)
		_wrong_way_timers[id] = 0.0

var _recovery_cooldowns: Dictionary = {}

func _offtrack_watchdog() -> void:
	var n := samples.size()
	for kart in karts:
		if not is_instance_valid(kart) or kart.finish_locked or kart.sm.current_id == KartController.S.RECOVERING:
			continue
		var id: int = kart.get_instance_id()
		if kart.has_meta("probe_driven") or Time.get_ticks_msec() < int(_recovery_cooldowns.get(id, 0)):
			continue
		var prog := progress_of(kart)
		var idx := MathX.wrap_index(int(prog.get("idx", 0)), n)
		var dist_to_road: float = kart.global_position.distance_to(samples[idx])
		var limit := widths[idx] * 2.6 + 6.0
		var below_road: bool = kart.global_position.y < road_min_y - 18.0
		if below_road:
			_recovery_cooldowns[id] = 0
		if below_road or dist_to_road > limit:
			force_recover(kart)

func force_recover(kart: KartController) -> void:
	var id: int = kart.get_instance_id()
	if Time.get_ticks_msec() < int(_recovery_cooldowns.get(id, 0)):
		return
	_recovery_cooldowns[id] = Time.get_ticks_msec() + 2000
	var tf := get_recovery_transform(kart)
	kart.global_transform = tf
	var nf := MathX.flatten_dir(-tf.basis.z)
	if nf.length_squared() > 0.001:
		kart.set_heading_from_tangent(nf)
		kart.rotation.y = kart.heading_yaw
	kart.velocity = Vector3.ZERO
	kart.grounded = false
	kart.air_time = 0.0
	kart.invuln_timer = 2.0
	kart.stun_timer = 0.0
	kart.sm.transition(KartController.S.GROUNDED)

func get_recovery_transform(kart: KartController) -> Transform3D:
	var prog := progress_of(kart)
	var cp_i := clampi(int(prog.get("cp_next", 1)) - 1, 0, checkpoints.size() - 1)
	var out: Transform3D = checkpoints[cp_i]["transform"]
	var row := kart.kart_index / 2
	out.origin += out.basis.z * (-(2.8 + 3.4 * float(row)))
	out.origin += Vector3.UP * 0.7
	return out

func request_item_use(kart: KartController, item_id: String) -> bool:
	if not is_authority:
		return true
	var id: int = kart.get_instance_id()
	var now := Time.get_ticks_msec()
	if now - int(_item_rate_limits.get(id, 0)) < 350:
		return false
	_item_rate_limits[id] = now
	return true

func spawn_world_item(item_id: String, owner_kart: KartController) -> void:
	if item_world != null:
		item_world.spawn_item(item_id, owner_kart)

func apply_hit(attacker: Node, victim: Node, item_id: String) -> bool:
	if victim == null or not is_instance_valid(victim) or not (victim is KartController):
		return false
	var hit: bool = victim.take_hit(item_id, attacker)
	if hit:
		EventBus.play_sfx("hit_taken")
	return hit

func _update_positions() -> void:
	_rank_accum += get_physics_process_delta_time()
	if _rank_accum < 0.25:
		return
	_rank_accum = 0.0
	var order := karts.duplicate()
	order.sort_custom(_position_compare)
	positions_updated.emit(order)

func _on_lap_completed(kart: KartController) -> void:
	var prog := progress_of(kart)
	prog["lap"] = int(prog["lap"]) + 1
	if int(prog["lap"]) >= total_laps:
		_finish_kart(kart)
	elif int(prog["lap"]) == total_laps - 1 and race_state == RaceState.RACING:
		race_state = RaceState.FINAL_LAP
		state_changed.emit(race_state)
		EventBus.play_sfx("final_lap")

func _finish_kart(kart: KartController) -> void:
	if kart.finish_locked:
		return
	kart.finish_locked = true
	kart.sm.transition(KartController.S.FINISHED)
	results_order.append(kart)
	var place := results_order.size()
	if place == 1:
		_winner_time = race_time
	kart_finished.emit(kart, place)
	EventBus.play_sfx("finish_fanfare")
	_check_race_end()

func eliminate_kart(kart: KartController) -> void:
	if kart.finish_locked:
		return
	kart.finish_locked = true
	kart.sm.transition(KartController.S.FINISHED)
	results_order.append(kart)
	elimination_happened.emit(kart, results_order.size())
	EventBus.play_sfx("eliminated")
	_check_race_end()

func _check_clash_elimination(checkpoint_idx: int) -> void:
	if elimination_thresholds.is_empty():
		return
	var sector := checkpoint_idx / maxi(1, checkpoints.size() / elimination_thresholds.size())
	if sector <= _last_elimination_checkpoint:
		return
	_last_elimination_checkpoint = sector
	var active: Array = []
	for kart in karts:
		if not kart.finish_locked:
			active.append(kart)
	if active.size() <= 1:
		return
	active.sort_custom(func(a, b): return _total_progress(a) < _total_progress(b))
	for e in clash_eliminate_count:
		if active.size() > 1 and e < active.size():
			eliminate_kart(active[e])

func _force_finish_by_progress() -> void:
	finish_kind = FinishKind.TIMEOUT
	for kart in karts:
		if not kart.finish_locked:
			results_order.append(kart)
			kart.finish_locked = true
	_check_race_end()

func _check_race_end() -> void:
	var unfinished := 0
	for kart in karts:
		if not kart.finish_locked:
			unfinished += 1
	if unfinished == 0 or finish_kind == FinishKind.TIMEOUT:
		await get_tree().create_timer(1.6).timeout
		_enter_results()

func _enter_results() -> void:
	if race_state == RaceState.RESULTS:
		return
	race_state = RaceState.RESULTS
	state_changed.emit(race_state)
	var final: Array = []
	var ranked := karts.duplicate()
	ranked.sort_custom(_results_compare)
	var place := 1
	for kart in ranked:
		final.append({
			"kart": kart, "name": kart.display_name, "racer": kart.racer_id,
			"place": place, "is_local_player": kart.is_local_player,
			"is_ai": kart.is_ai, "time": race_time if kart.finish_locked else 0.0,
			"dnf": not kart.finish_locked
		})
		place += 1
	EventBus.race_finished.emit(final)

func _update_gate_respawns(delta: float) -> void:
	for gate in gates:
		if gate == null or not is_instance_valid(gate):
			continue
		if not bool(gate.get_meta("gate_active", true)):
			gate.set_meta("gate_respawn", float(gate.get_meta("gate_respawn", 0.0)) - delta)
			if float(gate.get_meta("gate_respawn", 0.0)) <= 0.0:
				gate.set_meta("gate_active", true)
				gate.get_child(1).visible = true

func _results_compare(a: KartController, b: KartController) -> bool:
	var ia := results_order.find(a)
	var ib := results_order.find(b)
	if ia >= 0 and ib >= 0:
		return ia < ib
	if ia >= 0:
		return true
	if ib >= 0:
		return false
	return _total_progress(a) > _total_progress(b)
