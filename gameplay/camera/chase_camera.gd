class_name ChaseCamera
extends Node3D

var target: KartController
var spring_arm: SpringArm3D
var cam: Camera3D
var look_back := false
var shake_amount := 0.0
var distance := 7.0
var height := 2.6
var fov_base := 72.0
var spectator := false
var _yaw := 0.0

func _ready() -> void:
	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = distance
	spring_arm.collision_mask = GameConfig.PHYSICS_LAYER_WORLD
	spring_arm.margin = 0.25
	add_child(spring_arm)
	cam = Camera3D.new()
	cam.near = 0.1
	cam.far = 900.0
	spring_arm.add_child(cam)
	spring_arm.position = Vector3(0, height, 0)
	spring_arm.rotation_degrees = Vector3(-14.0, 180.0, 0.0)

func set_target(p_target: Node3D) -> void:
	target = p_target as KartController
	if target != null:
		_yaw = target.heading_yaw

func make_current() -> void:
	if cam != null:
		cam.make_current()

func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	global_position = global_position.lerp(target.global_position, clampf(delta * 12.0, 0.0, 1.0))
	var speed_ratio := clampf(MathX.flatten_dir(target.velocity).length() / maxf(target.top_speed, 1.0), 0.0, 1.3)
	var settings_fov := float(SettingsManager.get_value("video", "fov_base"))
	fov_base = settings_fov
	var aspect := float(get_viewport().get_visible_rect().size.x) / maxf(float(get_viewport().get_visible_rect().size.y), 1.0)
	var aspect_factor := clampf(aspect / (16.0 / 9.0), 1.0, 1.45)
	var hfov := deg_to_rad(fov_base) * sqrt(aspect_factor)
	cam.fov = rad_to_deg(2.0 * atan(tan(hfov * 0.5) / aspect))
	if not bool(SettingsManager.get_value("video", "reduced_motion")) and bool(SettingsManager.get_value("video", "auto_cinematics")):
		cam.fov += speed_ratio * 10.0 * (1.35 if target.boost_timer > 0.0 else 1.0)
	var shake_setting := float(SettingsManager.get_value("video", "camera_shake")) / 100.0
	var shake := shake_amount * shake_setting
	shake_amount = maxf(shake_amount - delta * 2.5, 0.0)
	if shake > 0.001:
		spring_arm.position = Vector3(randf_range(-1, 1) * 0.15 * shake, height + randf_range(-1, 1) * 0.08 * shake, 0)
	else:
		spring_arm.position = Vector3(0, height, 0)
	spring_arm.spring_length = lerpf(spring_arm.spring_length, distance * lerp(1.0, aspect_factor, 0.6) + speed_ratio * 1.4, clampf(delta * 3.0, 0.0, 1.0))
	var kart_yaw: float = target.heading_yaw if target is KartController else target.rotation.y
	if look_back:
		kart_yaw += PI
	_yaw = MathX.lerp_angle_shortest(_yaw, kart_yaw, clampf(delta * 5.5, 0.0, 1.0))
	rotation.y = _yaw
	spring_arm.rotation.z = lerpf(spring_arm.rotation.z, signf(target.drift_dir) * (0.06 if target.sm.current_id == KartController.S.DRIFTING else 0.0), clampf(delta * 5.0, 0.0, 1.0))

func add_impact_shake(amount: float) -> void:
	shake_amount = minf(shake_amount + amount, 2.0)

func finish_cinematic() -> void:
	var tw := create_tween()
	tw.tween_property(spring_arm, "spring_length", 9.5, 1.2).set_trans(Tween.TRANS_SINE)

func snap_to_target() -> void:
	if target != null and is_instance_valid(target):
		global_position = target.global_position
		_yaw = target.heading_yaw
		rotation.y = _yaw
