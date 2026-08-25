class_name KartController
extends CharacterBody3D

enum S { COUNTDOWN, GROUNDED, ACCELERATING, BRAKING, REVERSING, DRIFTING, BOOSTING, AIRBORNE, TRICK, WALL_DRIVE, RAIL, HIT, INVULN, FALLING, RECOVERING, FINISHED, REMOTE }

signal drifted_tier(tier: int)
signal landed(clean: bool)
signal hit_taken(source_item: String)
signal recovered()
signal horn_played()

var racer_id := "pip"
var chassis_id := "meridian"
var loadout: Dictionary = {}
var stats: Dictionary = {}
var display_name := "Player"
var is_local_player := false
var is_ai := false
var is_remote := false
var device_id := -1
var ai_controller: Node = null
var kart_index := 0
var team := -1

var top_speed := 34.0
var accel_power := 14.0
var brake_power := 26.0
var reverse_speed := 9.0
var steer_authority := 2.0
var grip_base := 8.0
var drift_stability := 6.0
var boost_efficiency := 1.0
var offroad_skill := 0.0
var mass_factor := 1.0

var sm := StateMachine.new()
var input_state: Dictionary = {}
var ground_normal := Vector3.UP
var grounded := false
var current_surface := "road"
var surface_data: Dictionary = {}
var air_time := 0.0
var coyote := 0.0
var drift_energy := 0.0
var drift_dir := 0.0
var drift_time := 0.0
var drift_tier_reached := -1
var boost_timer := 0.0
var boost_power_mult := 1.0
var hop_cooldown := 0.0
var stun_timer := 0.0
var invuln_timer := 0.0
var shield_charges := 0
var phase_timer := 0.0
var anchor_timer := 0.0
var overdrive_timer := 0.0
var gravity_well_slow := 0.0
var trick_timer := 0.0
var trick_axis := Vector3.RIGHT
var pending_trick_landing := false
var rail_active := false
var wall_drive_side := 0.0
var wall_drive_timer := 0.0
var last_safe_transforms: Array = []
var recovery_point_index := 0
var wrong_way_time := 0.0
var is_wrong_way := false
var finish_locked := false
var distance_travelled := 0.0
var slipstream_timer := 0.0
var start_boost_window_used := false
var visual: Node3D
var engine_voice: AudioStreamPlayer
var tyre_voice: AudioStreamPlayer
var trail_particles: CPUParticles3D
var item_system_ref: Node = null
var _engine_pitch_target := 1.0
var _prev_velocity := Vector3.ZERO
var _vy_auth_until := 0
var heading_yaw := 0.0
var was_grounded_ray := false
var stuck_robot_time := 0.0
var last_robot_acc := 0.0
var _ground_wait := 0.0
var race_manager: Node = null

const TIERS := [{"name": "Spark", "time": 0.85, "dur": 0.8, "power": 1.18}, {"name": "Surge", "time": 2.0, "dur": 1.3, "power": 1.26}, {"name": "Overcharge", "time": 3.6, "dur": 2.0, "power": 1.36}]

func setup(p_loadout: Dictionary, p_stats: Dictionary, class_top_speed: float) -> void:
	loadout = p_loadout
	racer_id = str(p_loadout.get("racer", "pip"))
	chassis_id = str(p_loadout.get("chassis", "meridian"))
	stats = p_stats
	var ts_factor := 0.86 + float(stats.get("top_speed", 5)) * 0.028
	top_speed = class_top_speed * ts_factor
	accel_power = 10.0 + float(stats.get("accel", 5)) * 1.15
	brake_power = 22.0 + float(stats.get("grip", 5)) * 0.8
	reverse_speed = 7.0 + float(stats.get("accel", 5)) * 0.28
	steer_authority = 1.55 + float(stats.get("steer", 5)) * 0.13
	grip_base = 6.0 + float(stats.get("grip", 5)) * 0.75
	drift_stability = float(stats.get("drift_stability", 5))
	boost_efficiency = 0.85 + float(stats.get("boost_eff", 5)) * 0.05
	offroad_skill = float(stats.get("offroad", 3)) * 0.06
	mass_factor = 0.6 + float(stats.get("weight", 5)) * 0.09
	collision_layer = GameConfig.PHYSICS_LAYER_KART
	collision_mask = GameConfig.PHYSICS_LAYER_WORLD | GameConfig.PHYSICS_LAYER_KART
	floor_max_angle = deg_to_rad(58.0)
	floor_snap_length = 1.2
	safe_margin = 0.08

func _ready() -> void:
	add_to_group("karts")
	sm.add_state(S.COUNTDOWN, Callable(), Callable())
	sm.add_state(S.GROUNDED, Callable(), _tick_ground)
	sm.add_state(S.DRIFTING, _enter_drift, _tick_drift, _exit_drift)
	sm.add_state(S.BOOSTING, Callable(), _tick_boost)
	sm.add_state(S.AIRBORNE, Callable(), _tick_air)
	sm.add_state(S.TRICK, Callable(), _tick_trick)
	sm.add_state(S.WALL_DRIVE, Callable(), _tick_wall)
	sm.add_state(S.RAIL, Callable(), _tick_rail)
	sm.add_state(S.HIT, _enter_hit, _tick_hit)
	sm.add_state(S.FALLING, Callable(), _tick_air)
	sm.add_state(S.RECOVERING, _enter_recover, _tick_recover)
	sm.add_state(S.FINISHED, Callable(), Callable())
	sm.add_state(S.REMOTE, Callable(), Callable())
	if not is_remote:
		sm.start(S.COUNTDOWN if race_manager != null else S.GROUNDED)

func begin_race() -> void:
	sm.transition(S.GROUNDED)

func set_input(inp: Dictionary) -> void:
	input_state = inp

func apply_assists() -> Dictionary:
	var inp := input_state.duplicate()
	if bool(SettingsManager.get_value("input", "auto_accelerate")) and is_local_player:
		inp["throttle"] = 1.0 if inp["brake"] < 0.3 else inp["throttle"]
	return inp

func _physics_process(delta: float) -> void:
	if is_remote:
		return
	if is_local_player and sm.current_id != S.REMOTE:
		input_state = InputManager.read_device(device_id)
	_stabilize_if_broken()
	if velocity.y > 0.55 and Time.get_ticks_msec() > _vy_auth_until:
		velocity.y = 0.0
	if air_time > 2.5 and global_position.y < -18.0 and race_manager != null:
		request_recovery(true)
	hop_cooldown = maxf(hop_cooldown - delta, 0.0)
	stun_timer = maxf(stun_timer - delta, 0.0)
	invuln_timer = maxf(invuln_timer - delta, 0.0)
	phase_timer = maxf(phase_timer - delta, 0.0)
	anchor_timer = maxf(anchor_timer - delta, 0.0)
	overdrive_timer = maxf(overdrive_timer - delta, 0.0)
	slipstream_timer = maxf(slipstream_timer - delta, 0.0)
	wall_drive_timer = maxf(wall_drive_timer - delta, 0.0)
	gravity_well_slow = maxf(gravity_well_slow - delta * 0.5, 0.0)
	if sm.current_id == S.FINISHED:
		input_state = {"steer": 0.0, "throttle": 0.4, "brake": 0.0, "drift": false}
	if sm.current_id == S.HIT and stun_timer <= 0.0:
		sm.transition(S.AIRBORNE if not grounded else S.GROUNDED)
		invuln_timer = 1.2
	_update_ground_state(delta)
	if not grounded:
		air_time += delta
	else:
		air_time = 0.0
	if grounded and air_time == 0.0:
		pass
	match sm.current_id:
		S.COUNTDOWN:
			velocity = Vector3.ZERO
			_countdown_launch_check()
		S.GROUNDED, S.ACCELERATING, S.BRAKING, S.REVERSING, S.DRIFTING, S.BOOSTING, S.WALL_DRIVE, S.RAIL, S.TRICK, S.FINISHED:
			_drive_physics(delta)
		S.AIRBORNE, S.FALLING:
			_air_physics(delta)
		S.HIT:
			_air_physics(delta, true)
		S.RECOVERING:
			pass
	move_and_slide()
	_sample_ground()
	_update_orientation(delta)
	_update_audio(delta)
	_prev_velocity = velocity

func _stabilize_if_broken() -> void:
	if not global_position.is_finite():
		global_position = Vector3.ZERO
	if not velocity.is_finite():
		velocity = Vector3.ZERO
	var b := global_transform.basis
	if not (b.x.is_finite() and b.y.is_finite() and b.z.is_finite()) or absf(b.determinant()) < 0.2 or b.determinant() < 0.0:
		rotation.y = heading_yaw
		global_transform.basis = Basis(Vector3.UP, heading_yaw)
	elif absf(b.determinant() - 1.0) > 0.01:
		global_transform.basis = b.orthonormalized()

func _tick_ground(_delta: float) -> void:
	pass

func _countdown_launch_check() -> void:
	if race_manager != null and race_manager.race_state == race_manager.RaceState.RACING:
		begin_race()

func _update_ground_state(delta: float) -> void:
	var was_grounded := grounded
	grounded = is_on_floor() or was_grounded_ray
	if grounded and not was_grounded:
		_on_land()
	elif not grounded and was_grounded:
		coyote = 0.12
	coyote = maxf(coyote - delta, 0.0)

func _sample_ground() -> void:
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3.UP * 0.5
	var hits: Array[Vector3] = []
	for off in [Vector3.ZERO, Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.8), Vector3(0, 0, -0.8)]:
		var q := PhysicsRayQueryParameters3D.create(origin + off, origin + off - Vector3.UP * 1.6, GameConfig.PHYSICS_LAYER_WORLD)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var hn: Vector3 = hit["normal"]
			if hn.y > 0.8:
				hits.append(hn)
	was_grounded_ray = not hits.is_empty()
	if hits.is_empty():
		return
	hits.sort_custom(func(a, b): return a.y < b.y)
	var median: Vector3 = hits[hits.size() / 2]
	ground_normal = ground_normal.slerp(median, clampf(get_physics_process_delta_time() * 12.0, 0.0, 1.0)).normalized()
	var floor_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 0.5, global_position + Vector3.UP * 0.5 - Vector3.UP * 2.2, GameConfig.PHYSICS_LAYER_WORLD))
	if not floor_hit.is_empty() and velocity.y < 2.5:
		var hp: Vector3 = floor_hit["position"]
		var drop := global_position.y - hp.y
		if drop < 0.8 and drop > -0.15:
			global_position.y = lerpf(global_position.y, hp.y + 0.05, 0.35)
			grounded = true
			air_time = 0.0
			if velocity.y < 0.0:
				velocity.y = 0.0

func _ray_grounded() -> bool:
	return was_grounded_ray

func _drive_physics(delta: float) -> void:
	var inp := apply_assists()
	var fwd := -global_transform.basis.z
	var flat_fwd := MathX.flatten_dir(fwd)
	if flat_fwd.length_squared() < 0.0001:
		flat_fwd = Vector3.FORWARD
	else:
		flat_fwd = flat_fwd.normalized()
	var planar := MathX.flatten_dir(velocity)
	var speed := planar.length()
	var surface := SurfaceDB.get_surface(current_surface) if current_surface != "" else SurfaceDB.get_surface("road")
	surface_data = surface
	var weather_grip: float = SurfaceDB.get_weather(str(GameState.pending_race.get("weather", "clear"))).get("grip_mult", 1.0)
	var grip := grip_base * float(surface["grip"]) * weather_grip
	var offroad_penalty := clampf(1.0 - offroad_skill, 0.0, 1.0)
	if surface["relief"] != "" and loadout.get("tyres", "") == _relief_tyre(str(surface["relief"])):
		grip *= 1.12
	var eff_top := top_speed * float(surface["top_speed"])
	if surface.has("relief") and str(surface["relief"]) != "" and str(loadout.get("tyres", "")) != _relief_tyre(str(surface["relief"])) and current_surface not in ["road", "hi_grip", "metal", "boost_surface"]:
		eff_top *= lerpf(0.72, 1.0, offroad_penalty)
	if overdrive_timer > 0.0:
		eff_top *= 1.16
	if anchor_timer > 0.0:
		eff_top *= 0.94
	if slipstream_timer > 0.0:
		eff_top *= 1.07
	var throttle := float(inp.get("throttle", 0.0))
	var brake := float(inp.get("brake", 0.0))
	var steer_in := float(inp.get("steer", 0.0))
	if boost_timer > 0.0:
		throttle = 1.0
	var target_speed := eff_top * throttle * (1.0 - gravity_well_slow * 0.45)
	if throttle > 0.01:
		var accel := accel_power * float(surface["accel"]) * (1.0 - speed / maxf(eff_top, 1.0) * 0.65)
		if boost_timer > 0.0:
			planar += flat_fwd * accel * 1.9 * boost_efficiency * delta
		else:
			planar += flat_fwd * accel * delta * (1.35 - 0.5 * speed / maxf(eff_top, 1.0))
	if brake > 0.05 and speed > 1.5:
		planar -= planar.normalized() * minf(brake_power * float(surface["accel"]) * delta, speed)
	elif brake > 0.05:
		planar = planar.move_toward(-flat_fwd * reverse_speed, brake_power * 0.6 * delta)
	if throttle < 0.05 and brake < 0.05:
		planar = planar.move_toward(Vector3.ZERO, (3.5 + grip_base * 0.3) * delta)
	var lat := planar.cross(Vector3.UP) * 0.0
	var right := global_transform.basis.x
	var lateral_vel := planar.dot(right)
	var lateral_keep := 0.02 + (1.0 - clampf(grip / 14.0, 0.0, 0.95)) * (0.55 if sm.current_id == S.DRIFTING else 0.12)
	planar -= right * lateral_vel * lateral_keep * clampf(delta * 60.0, 0.0, 1.0)
	var speed_now := planar.length()
	var steer_falloff := lerpf(1.0, 0.42, clampf(speed_now / maxf(top_speed, 1.0), 0.0, 1.0))
	var yaw_rate := steer_authority * steer_falloff * float(surface["steer"]) * (1.0 if not sm.current_id == S.DRIFTING else 1.35)
	var turn := 0.0
	if speed_now > 0.5 or absf(steer_in) > 0.1:
		turn += steer_in * yaw_rate * delta * signf(maxf(planar.dot(flat_fwd), 0.3))
	if sm.current_id == S.DRIFTING:
		var drift_bias := drift_dir * (1.4 - clampf(drift_stability / 10.0, 0.0, 1.0) * 0.5)
		turn += drift_bias * yaw_rate * 0.55 * delta
	heading_yaw = wrapf(heading_yaw - turn, -PI, PI)
	flat_fwd = Vector3(-sin(heading_yaw), 0.0, -cos(heading_yaw))
	if sm.current_id == S.DRIFTING:
		var slide := right * lateral_vel
		planar += slide.normalized() * minf(slide.length() * 0.4, 4.0) * delta
		_drift_energy_tick(delta, speed_now, eff_top, steer_in)
	if planar.length() > eff_top * 1.02 and boost_timer <= 0.0:
		planar = planar.normalized() * lerpf(planar.length(), eff_top, clampf(delta * 2.0, 0.0, 1.0))
	gravity_apply(delta)
	velocity.x = planar.x
	velocity.z = planar.z
	distance_travelled += planar.length() * delta
	_classify_drive_state(throttle, brake, speed_now)

func gravity_apply(delta: float) -> void:
	var g := 22.0 * delta * (0.35 if overdrive_timer > 0.0 else 1.0)
	if is_on_floor():
		velocity.y = minf(velocity.y, 2.0)
	elif was_grounded_ray and velocity.y < 2.0:
		velocity.y -= g * 1.8
		velocity.y = maxf(velocity.y, -8.0)
	else:
		velocity.y -= g

func _classify_drive_state(throttle: float, brake: float, speed: float) -> void:
	if finish_locked:
		return
	if sm.current_id in [S.DRIFTING, S.BOOSTING, S.RAIL, S.WALL_DRIVE, S.TRICK]:
		if boost_timer > 0.0:
			return
		if sm.current_id == S.BOOSTING:
			sm.transition(S.GROUNDED)
		return
	if not grounded and (air_time > 0.28 or velocity.y > 2.5 or velocity.y < -3.5):
		sm.transition(S.AIRBORNE)
		return
	if stun_timer > 0.0:
		return
	if throttle > 0.1:
		sm.transition(S.ACCELERATING if speed > 2.0 else S.GROUNDED)
	elif brake > 0.1 and speed <= 1.5:
		sm.transition(S.REVERSING)
	elif brake > 0.1:
		sm.transition(S.BRAKING)
	else:
		sm.transition(S.GROUNDED)

func try_hop() -> void:
	if hop_cooldown > 0.0:
		return
	if grounded or coyote > 0.0:
		hop_cooldown = 0.35
		velocity.y = 5.2
		authorize_upward()
		grounded = false
		EventBus.play_sfx("hop")
		var steer_mag := absf(float(input_state.get("steer", 0.0)))
		var speed := MathX.flatten_dir(velocity).length()
		if steer_mag > 0.25 and speed > top_speed * 0.35:
			_enter_maintain_drift(signf(float(input_state.get("steer", 0.0))))

func _enter_maintain_drift(dir: float) -> void:
	drift_dir = dir
	drift_energy = maxf(drift_energy, 0.1)
	drift_time = 0.0
	drift_tier_reached = -1
	sm.transition(S.DRIFTING)

func _enter_drift(_args: Dictionary = {}) -> void:
	pass

func _exit_drift() -> void:
	if drift_tier_reached >= 0:
		apply_boost(drift_tier_reached)
	drift_energy = 0.0
	drift_time = 0.0

func _tick_drift(delta: float) -> void:
	if not grounded and air_time > 0.5:
		sm.transition(S.AIRBORNE)
	var inp := input_state
	var still_holding: bool = inp.get("drift", false) or bool(SettingsManager.get_value("input", "toggle_drift"))
	if not still_holding or MathX.flatten_dir(velocity).length() < top_speed * 0.25:
		sm.transition(S.GROUNDED if grounded else S.AIRBORNE)

func _drift_energy_tick(delta: float, speed: float, eff_top: float, steer_in: float) -> void:
	drift_time += delta
	var alignment := absf(steer_in)
	var quality := clampf(alignment * (speed / maxf(eff_top, 1.0)), 0.0, 1.3)
	drift_energy += delta * quality * (0.55 + drift_stability * 0.06)
	for tier in range(TIERS.size()):
		if drift_tier_reached < tier and drift_energy >= float(TIERS[tier]["time"]):
			drift_tier_reached = tier
			drifted_tier.emit(tier)
			EventBus.drift_tier_reached.emit(self, tier)
			EventBus.play_sfx(["boost_spark", "boost_surge", "boost_overcharge"][tier])

func apply_boost(tier: int) -> void:
	boost_timer = float(TIERS[tier]["dur"]) * boost_efficiency
	boost_power_mult = float(TIERS[tier]["power"])
	sm.transition(S.BOOSTING)

func _tick_boost(delta: float) -> void:
	boost_timer -= delta
	if boost_timer <= 0.0:
		sm.transition(S.GROUNDED if grounded else S.AIRBORNE)

func _air_physics(delta: float, stunned: bool = false) -> void:
	var inp := apply_assists()
	var steer_in := 0.0 if stunned else float(inp.get("steer", 0.0))
	heading_yaw = wrapf(heading_yaw + steer_in * 0.9 * delta, -PI, PI)
	var planar := MathX.flatten_dir(velocity)
	var flat_fwd_raw := MathX.flatten_dir(-global_transform.basis.z)
	var flat_fwd := flat_fwd_raw.normalized() if flat_fwd_raw.length_squared() > 0.0001 else Vector3.FORWARD
	if not stunned:
		planar += flat_fwd * 5.5 * float(inp.get("throttle", 0.0)) * delta
	planar = planar.move_toward(planar * (1.0 - 0.10 * delta), 0.0)
	velocity.x = planar.x
	velocity.z = planar.z
	velocity.y -= 22.0 * delta
	if pending_trick_landing and trick_timer <= 0.0:
		pending_trick_landing = false

func _tick_air(delta: float) -> void:
	if air_time > 0.35 and float(input_state.get("drift_pressed", false)):
		start_trick()
	if grounded and coyote <= 0.0 and air_time > 0.05:
		air_time = 0.0
		sm.transition(S.GROUNDED)
	if global_position.y < -40.0:
		request_recovery(true)

func start_trick() -> void:
	trick_timer = 0.55
	pending_trick_landing = true
	trick_axis = Vector3(randf_range(0.6, 1.0), 0.0, randf_range(-0.4, 0.4)).normalized()
	sm.transition(S.TRICK)
	EventBus.play_sfx("hop")

func _tick_trick(delta: float) -> void:
	trick_timer -= delta
	visual.rotate_object_local(trick_axis, delta * TAU / 0.55)
	velocity.y -= 22.0 * delta * 0.55
	if trick_timer <= 0.0:
		visual.rotation = Vector3.ZERO
		sm.transition(S.AIRBORNE)

func _on_land() -> void:
	air_time = 0.0
	visual.rotation = Vector3.ZERO
	EventBus.play_sfx("land")
	if pending_trick_landing:
		pending_trick_landing = false
		var flat_vel := MathX.flatten_dir(velocity)
		var flat_speed := flat_vel.length()
		velocity = (flat_vel.normalized() if flat_speed > 0.01 else -global_transform.basis.z) * (flat_speed + 3.5)
		apply_boost(0)
		landed.emit(true)
	else:
		landed.emit(flat_speed_after_landing_ok())

func flat_speed_after_landing_ok() -> bool:
	return MathX.flatten_dir(velocity).length() > top_speed * 0.5

func take_hit(item_id: String, attacker: Node = null, force: float = 8.0) -> bool:
	if shield_charges > 0:
		shield_charges -= 1
		EventBus.play_sfx("item_pulse_guard")
		return false
	if invuln_timer > 0.0 or phase_timer > 0.0 or overdrive_timer > 0.0:
		return false
	stun_timer = 1.1
	drift_energy = 0.0
	drift_tier_reached = -1
	velocity *= 0.25
	var push_dir: Vector3 = (global_position - attacker.global_position).normalized() if attacker != null else -global_transform.basis.z
	velocity += push_dir * force / maxf(mass_factor, 0.5) + Vector3.UP * 3.5
	authorize_upward(0.5)
	grounded = false
	sm.transition(S.HIT)
	hit_taken.emit(item_id)
	EventBus.hit_registered.emit(attacker, self, item_id)
	return true

func _enter_hit(_args: Dictionary = {}) -> void:
	EventBus.play_sfx("hit_taken")

func _tick_hit(delta: float) -> void:
	stun_timer -= delta
	velocity.y -= 22.0 * delta

func enter_rail_section() -> void:
	rail_active = true
	sm.transition(S.RAIL)
	EventBus.play_sfx("trick")

func _tick_rail(delta: float) -> void:
	velocity.y = minf(velocity.y + 14.0 * delta, 2.0)
	velocity = velocity.lerp(-global_transform.basis.z * maxf(top_speed * 0.92, MathX.flatten_dir(velocity).length()), clampf(delta * 6.0, 0.0, 1.0))
	if not bool(input_state.get("drift", false)):
		rail_active = false
		drift_energy = maxf(drift_energy, 0.3)
		sm.transition(S.GROUNDED if grounded else S.AIRBORNE)
	elif air_time > 4.0:
		rail_active = false
		sm.transition(S.AIRBORNE)

func _tick_wall(delta: float) -> void:
	wall_drive_timer -= delta
	velocity += -global_transform.basis.y * 6.0 * delta
	if wall_drive_timer <= 0.0 or not grounded:
		sm.transition(S.GROUNDED if grounded else S.AIRBORNE)

func enter_wall_drive(side: float, duration: float) -> void:
	wall_drive_side = side
	wall_drive_timer = duration
	sm.transition(S.WALL_DRIVE)

func request_recovery(force: bool = false) -> void:
	if sm.current_id == S.RECOVERING or sm.current_id == S.COUNTDOWN or sm.current_id == S.FINISHED:
		return
	if force or global_position.y < -30.0:
		sm.transition(S.RECOVERING)

func _enter_recover(_args: Dictionary = {}) -> void:
	EventBus.play_sfx("recovery")
	var rm := race_manager
	if rm != null and rm.has_method("get_recovery_transform"):
		var tf: Transform3D = rm.get_recovery_transform(self)
		global_transform = tf
		var nf := MathX.flatten_dir(-tf.basis.z)
		if nf.length_squared() > 0.001:
			set_heading_from_tangent(nf)
			rotation.y = heading_yaw
		velocity = Vector3.ZERO
	invuln_timer = 2.0
	stun_timer = 0.0
	get_tree().create_timer(0.8).timeout.connect(func():
		if is_instance_valid(self) and sm.current_id == S.RECOVERING:
			sm.transition(S.GROUNDED))

func _tick_recover(_delta: float) -> void:
	velocity = Vector3.ZERO

func authorize_upward(seconds: float = 0.35) -> void:
	_vy_auth_until = maxi(_vy_auth_until, Time.get_ticks_msec() + int(seconds * 1000.0))

func grant_shield() -> void:
	shield_charges = maxi(shield_charges + 1, 1)

func _update_orientation(delta: float) -> void:
	var target_normal := Vector3.UP
	var align_rate := 3.0
	if grounded:
		target_normal = ground_normal
		align_rate = 8.0
	if current_surface == "magnetic_wall" and wall_drive_timer > 0.0 and wall_drive_side != 0.0:
		target_normal = -global_transform.basis.x.normalized() * wall_drive_side
	if not target_normal.is_normalized():
		target_normal = Vector3.UP
	var flat := Vector3(-sin(heading_yaw), 0.0, -cos(heading_yaw)).normalized()
	var right := target_normal.cross(flat)
	while right.length_squared() < 0.01:
		target_normal = (target_normal + Vector3.RIGHT * 0.05).normalized()
		right = target_normal.cross(flat)
	right = right.normalized()
	var real_fwd := right.cross(target_normal).normalized()
	var tgt := Basis(right, target_normal, real_fwd)
	var cur := global_transform.basis
	if cur.determinant() <= 0.0 or not (cur.x.is_finite() and cur.y.is_finite() and cur.z.is_finite()):
		global_transform.basis = Basis(Vector3.UP, heading_yaw)
		return
	var tq := tgt.get_rotation_quaternion()
	var cq := cur.orthonormalized().get_rotation_quaternion()
	var t := clampf(delta * align_rate, 0.0, 1.0)
	global_transform.basis = Basis(cq.slerp(tq, t).normalized()).orthonormalized()

func set_heading_from_tangent(t: Vector3) -> void:
	var f := MathX.flatten_dir(t)
	if f.length_squared() < 0.001:
		return
	f = f.normalized()
	heading_yaw = atan2(-f.x, -f.z)

func flat_forward() -> Vector3:
	return Vector3(-sin(heading_yaw), 0.0, -cos(heading_yaw))

func _update_audio(delta: float) -> void:
	if engine_voice == null:
		return
	var speed_ratio := clampf(MathX.flatten_dir(velocity).length() / maxf(top_speed, 1.0), 0.0, 1.3)
	_engine_pitch_target = lerpf(0.7, 2.1, speed_ratio)
	if boost_timer > 0.0:
		_engine_pitch_target += 0.4
	engine_voice.pitch_scale = lerpf(engine_voice.pitch_scale, _engine_pitch_target, clampf(delta * 5.0, 0.0, 1.0))
	if not engine_voice.playing:
		engine_voice.play()
	if tyre_voice != null and not tyre_voice.playing and grounded:
		tyre_voice.play()

func honk() -> void:
	var horn_id := str(loadout.get("horn", "horn_happy"))
	for h in CosmeticDB.HORNS:
		if h["id"] == horn_id:
			EventBus.play_sfx(str(h["sfx"]))
	horn_played.emit()

func progress_snapshot() -> Dictionary:
	return {
		"p": [snappedf(global_position.x, 0.01), snappedf(global_position.y, 0.01), snappedf(global_position.z, 0.01)],
		"v": [snappedf(velocity.x, 0.1), snappedf(velocity.y, 0.1), snappedf(velocity.z, 0.1)],
		"s": sm.current_id,
		"b": int(boost_timer * 10)
	}

func apply_snapshot(snap: Dictionary) -> void:
	var p: Array = snap.get("p", [0, 0, 0])
	global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	var v: Array = snap.get("v", [0, 0, 0])
	velocity = Vector3(float(v[0]), float(v[1]), float(v[2]))
	boost_timer = float(int(snap.get("b", 0))) / 10.0

func _relief_tyre(relief: String) -> String:
	for tyre_id in ChassisDB.TYRES.keys():
		if str(ChassisDB.TYRES[tyre_id].get("surface_relief", "")) == relief:
			return tyre_id
	return ""
