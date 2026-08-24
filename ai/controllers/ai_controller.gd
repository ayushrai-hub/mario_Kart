class_name AIController
extends Node

var kart: KartController
var race_manager: RaceManager
var difficulty := GameState.AIDifficulty.STANDARD
var reaction_delay := 0.25
var steering_noise := 0.08
var target_speed_margin := 0.92
var shortcut_willingness := 0.3
var mistake_chance := 0.02
var item_skill := 0.5

var _reaction_timer := 0.0
var _stuck_timer := 0.0
var _last_positions := []
var _mistake_timer := 0.0
var _avoid_offset := 0.0
var _item_timer := randf() * 2.0
var _shortcut_cooldown := 10.0
var rng := RandomNumberGenerator.new()

func setup(p_kart: KartController, p_race_manager: Node, p_difficulty: int, seed_value: int) -> void:
	kart = p_kart
	race_manager = p_race_manager
	difficulty = p_difficulty
	rng.seed = seed_value
	match difficulty:
		GameState.AIDifficulty.RELAXED:
			reaction_delay = 0.42; steering_noise = 0.16; target_speed_margin = 0.78; shortcut_willingness = 0.05; mistake_chance = 0.06; item_skill = 0.25
		GameState.AIDifficulty.STANDARD:
			reaction_delay = 0.26; steering_noise = 0.09; target_speed_margin = 0.9; shortcut_willingness = 0.3; mistake_chance = 0.03; item_skill = 0.55
		GameState.AIDifficulty.EXPERT:
			reaction_delay = 0.15; steering_noise = 0.05; target_speed_margin = 0.96; shortcut_willingness = 0.6; mistake_chance = 0.012; item_skill = 0.8
		GameState.AIDifficulty.APEX:
			reaction_delay = 0.07; steering_noise = 0.025; target_speed_margin = 1.0; shortcut_willingness = 0.85; mistake_chance = 0.004; item_skill = 0.95

func _physics_process(delta: float) -> void:
	if kart == null or race_manager == null or not kart.is_ai:
		return
	if kart.sm.current_id in [KartController.S.COUNTDOWN, KartController.S.FINISHED]:
		kart.input_state = {"steer": 0.0, "throttle": 0.0, "brake": 0.0, "drift": false, "item": false, "swap": false}
		return
	_steer_frame(delta)
	_reaction_timer -= delta
	_mistake_timer -= delta
	_item_timer -= delta
	_shortcut_cooldown -= delta
	if _reaction_timer <= 0.0:
		_reaction_timer = reaction_delay * rng.randf_range(0.7, 1.3)
	_update_stuck(delta)

func _emit_steer(raw: float) -> void:
	kart.input_state["steer"] = -clampf(raw, -1.0, 1.0)

var s_m := 0.0
var _last_sign := 1.0
var _wrong_facing_time := 0.0

func _steer_frame(delta: float) -> void:
	var n := race_manager.samples.size()
	var spacing := race_manager.track_length / float(n)
	var prog := race_manager.progress_of(kart)
	var idx := MathX.wrap_index(int(prog.get("idx", 0)), n)
	var spd := MathX.flatten_dir(kart.velocity).length()
	var fwd := MathX.flatten_dir(-kart.global_transform.basis.z)
	if fwd.length_squared() < 0.001:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var T := MathX.flatten_dir(race_manager.tangents[idx])
	if T.length_squared() < 0.001:
		T = Vector3.FORWARD
	T = T.normalized()
	var sign_fwd := signf(fwd.dot(T))
	if absf(sign_fwd) < 0.05:
		sign_fwd = _last_sign
	_last_sign = sign_fwd
	if sign_fwd < -0.2:
		_wrong_facing_time += delta
	else:
		_wrong_facing_time = maxf(_wrong_facing_time - delta * 2.0, 0.0)
	if _wrong_facing_time > 1.0:
		kart.input_state["throttle"] = 0.35
		kart.input_state["brake"] = 0.0
		kart.input_state["drift"] = false
		_emit_steer(clampf(-MathX.signed_angle_flat(fwd, T) * 1.4, -1.0, 1.0))
		return
	s_m += spd * delta * sign_fwd
	if kart.sm.current_id == KartController.S.RECOVERING:
		var cp_i := clampi(int(prog.get("cp_next", 1)) - 1, 0, race_manager.checkpoints.size() - 1)
		s_m = float(race_manager.checkpoints[cp_i]["idx"]) * spacing - 4.0

	var look := clampf(spd * 0.65, 7.0, 24.0)
	var t_dist := fposmod(s_m + look, race_manager.track_length)
	var t_idx := MathX.wrap_index(int(t_dist / spacing), n)
	var half_w: float = race_manager.width_at(idx)
	var right := race_manager.frames[t_idx].x
	var to_target: Vector3 = race_manager.samples[t_idx] + right * clampf(_lateral_line(idx), -half_w * 0.45, half_w * 0.45) - kart.global_position
	var desired_angle := MathX.signed_angle_flat(fwd, to_target)
	var noise := steering_noise * sin(Time.get_ticks_msec() * 0.001 * 5.0 + float(kart.kart_index))
	var raw_steer := clampf(desired_angle * 1.35 + noise * 0.4, -0.8, 0.8)
	if _mistake_timer > 0.0:
		raw_steer *= -0.55
	_emit_steer(raw_steer)

	var turn := 0.0
	for ahead in [8, 16, 28]:
		var ta := race_manager.tangents[MathX.wrap_index(idx + ahead, n)]
		var tb := race_manager.tangents[MathX.wrap_index(idx + ahead + 5, n)]
		turn = maxf(turn, ta.angle_to(tb))
	var target_frac := clampf(1.12 - turn * 1.5, 0.45, 1.0) * target_speed_margin
	var throttle := target_frac
	var brake := 0.0
	if spd > kart.top_speed * target_frac * 1.18:
		brake = 0.55
		throttle = 0.1
	throttle *= float(SurfaceDB.get_surface(race_manager.surface_at_index(idx)).get("ai_factor", 1.0))
	kart.input_state["throttle"] = throttle
	kart.input_state["brake"] = brake

	var lat: float = (race_manager.samples[idx] - kart.global_position).dot(race_manager.frames[idx].x)
	if absf(lat) > half_w * 0.62:
		var toward_center := MathX.signed_angle_flat(fwd, MathX.flatten_dir(race_manager.samples[idx] - kart.global_position))
		var corr_raw := clampf(signf(lat) * 0.95 + toward_center * 0.9, -1.0, 1.0)
		if absf(lat) > half_w * 1.15:
			kart.input_state["throttle"] = 0.3
			kart.input_state["drift"] = false
		_emit_steer(corr_raw)

	var want_drift := absf(desired_angle) > 0.26 and spd > kart.top_speed * 0.45 and turn < 0.05
	want_drift = want_drift and rng.randf() < 0.5 + item_skill * 0.3
	kart.input_state["drift"] = want_drift and kart.sm.current_id == KartController.S.DRIFTING
	if want_drift and kart.grounded and kart.hop_cooldown <= 0.0 and kart.sm.current_id != KartController.S.DRIFTING:
		var current_steer: float = -float(kart.input_state.get("steer", 0.0))
		if absf(current_steer) > 0.25:
			kat_hop(current_steer)

func _lateral_line(idx: int) -> float:
	var n: int = race_manager.samples.size()
	var apex_ahead := 0.0
	for ahead in range(6, 30, 6):
		var i0 := MathX.wrap_index(idx + ahead, n)
		apex_ahead += race_manager.curvature_sign(i0)
	return signf(apex_ahead) * 1.6

func kat_hop(steer: float) -> void:
	kart.input_state["drift_pressed"] = true
	kart.try_hop()
	if kart.sm.current_id == KartController.S.DRIFTING:
		kart.drift_dir = signf(steer)

func _use_items(speed: float) -> void:
	if kart.item_system_ref == null or kart.item_system_ref.active_item == "":
		return
	if _item_timer > 0.0:
		return
	_item_timer = rng.randf_range(0.8, 2.4) * (1.6 - item_skill)
	var id: String = kart.item_system_ref.active_item
	var my_pos := race_manager.position_of(kart)
	var leader_pos := 1
	var is_leading := my_pos <= 1
	var threat_near := _threat_near()
	match id:
		"pulse_guard":
			if threat_near or rng.randf() < 0.02:
				use_now()
		"vector_mine":
			if not is_leading or threat_near:
				use_now()
		"flash_fuel":
			if _on_straight():
				use_now()
		"seeker_wisp", "ricochet_disc":
			if not is_leading:
				use_now()
		"drift_battery":
			if speed > kart.top_speed * 0.6:
				use_now()
		"gravity_well":
			if threat_near or not is_leading:
				use_now()
		"phase_shift", "overdrive_core", "anchor_field":
			if threat_near or rng.randf() < 0.05:
				use_now()
		_:
			if rng.randf() < item_skill * 0.4:
				use_now()

func use_now() -> void:
	kart.input_state["item"] = true

func _threat_near() -> bool:
	for p in get_tree().get_nodes_in_group("items_projectile"):
		if is_instance_valid(p) and p.global_position.distance_to(kart.global_position) < 18.0:
			return true
	return false

func _on_straight() -> bool:
	var prog: Dictionary = race_manager.progress_of(kart)
	var idx := int(prog.get("idx", 0))
	return absf(race_manager.curvature_sign(MathX.wrap_index(idx + 20, race_manager.samples.size()))) < 0.008

func _update_stuck(delta: float) -> void:
	_last_positions.append(kart.global_position)
	while _last_positions.size() > 90:
		_last_positions.pop_front()
	var moved := 0.0
	if _last_positions.size() >= 60:
		moved = (_last_positions[0] as Vector3).distance_to((_last_positions[-1] as Vector3))
	if moved < 2.0 and kart.sm.current_id != KartController.S.RECOVERING:
		_stuck_timer += delta
		if _stuck_timer > 3.0:
			kart.request_recovery(true)
			_stuck_timer = 0.0
	else:
		_stuck_timer = maxf(_stuck_timer - delta, 0.0)
