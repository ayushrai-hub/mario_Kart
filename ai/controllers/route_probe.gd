class_name RouteProbe
extends Node

var kart: KartController
var race_manager: RaceManager
var target_speed := 20.0

func setup(p_kart: KartController, p_rm: RaceManager) -> void:
	kart = p_kart
	race_manager = p_rm

func _physics_process(delta: float) -> void:
	if kart == null or not is_instance_valid(kart) or race_manager == null:
		return
	if kart.sm.current_id == KartController.S.REMOTE or kart.finish_locked:
		kart.input_state["throttle"] = 0.0
		kart.input_state["steer"] = 0.0
		return
	if race_manager.race_state < RaceManager.RaceState.RACING:
		return
	var n: int = race_manager.samples.size()
	var prog: Dictionary = race_manager.progress_of(kart)
	var idx := MathX.wrap_index(int(prog.get("idx", 0)), n)
	var spd := MathX.flatten_dir(kart.velocity).length()
	var fwd := MathX.flatten_dir(-kart.global_transform.basis.z)
	if fwd.length_squared() < 0.001:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()

	var look := clampf(spd * 0.62, 6.5, 22.0)
	var t_idx := MathX.wrap_index(idx + int(look / race_manager.SAMPLE_SPACING_AI), n)
	var half_w: float = race_manager.width_at(idx)
	var target_pos: Vector3 = race_manager.samples[t_idx]
	var to_t := target_pos - kart.global_position
	var basis_x := kart.global_transform.basis.x
	var alpha := atan2(to_t.dot(basis_x), maxf(to_t.dot(fwd), 0.001))
	kart.input_state["steer"] = clampf(alpha * 1.2, -0.7, 0.7)

	var turn := 0.0
	for ahead in [8, 16, 28]:
		var ta := race_manager.tangents[MathX.wrap_index(idx + ahead, n)]
		var tb := race_manager.tangents[MathX.wrap_index(idx + ahead + 5, n)]
		turn = maxf(turn, ta.angle_to(tb))
	var surface_grip: float = SurfaceDB.get_surface(race_manager.surface_at_index(idx)).get("grip", 1.0)
	var grip_f: float = clampf(surface_grip, 0.35, 1.0)
	var target_frac := clampf(1.12 - turn * 2.0, 0.35, 1.0) * grip_f
	var throttle := target_frac
	if spd > kart.top_speed * target_frac * 1.08:
		throttle = 0.0
	kart.input_state["throttle"] = throttle
	kart.input_state["brake"] = 0.0
	kart.input_state["drift"] = false
	kart.input_state["item"] = false

	var acc: float = float(prog.get("acc", 0.0))
	if acc != kart.last_robot_acc:
		kart.last_robot_acc = acc
		kart.stuck_robot_time = 0.0
	else:
		kart.stuck_robot_time += delta
	if (spd < 4.0 and throttle > 0.2) or kart.stuck_robot_time > 5.0:
		if kart.stuck_robot_time > 2.5 and race_manager.has_method("force_recover"):
			race_manager.force_recover(kart)
			kart.stuck_robot_time = 0.0
