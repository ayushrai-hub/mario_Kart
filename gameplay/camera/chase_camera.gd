class_name ChaseCamera
extends Node3D

var target: KartController
var spring_arm: SpringArm3D
var cam: Camera3D
var look_back := false
var shake_amount := 0.0
var distance := 6.2
var height := 2.4
var fov_base := 72.0
var horizon_lock := true
var spectator := false

func _ready() -> void:
	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = distance
	spring_arm.collision_mask = GameConfig.PHYSICS_LAYER_WORLD
	spring_arm.margin = 0.25
	add_child(spring_arm)
	cam = Camera3D.new()
	cam.fov = fov_base
	cam.near = 0.1
	cam.far = 900.0
	spring_arm.add_child(cam)
	spring_arm.position = Vector3(0, height, 0)
	spring_arm.rotation_degrees.x = -14.0

func set_target(p_target: Node3D) -> void:
	target = p_target as KartController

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
	var target_fov := fov_base + speed_ratio * 14.0 * (1.0 if target.boost_timer <= 0.0 else 1.6)
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * 4.0, 0.0, 1.0))
	var shake_setting := float(SettingsManager.get_value("video", "camera_shake")) / 100.0
	var impact_zoom := bool(SettingsManager.get_value("video", "impact_zoom"))
	var shake := shake_amount * shake_setting * (1.0 if impact_zoom else 0.5)
	shake_amount = maxf(shake_amount - delta * 2.5, 0.0)
	if shake > 0.001 and not bool(SettingsManager.get_value("video", "reduced_motion")):
		spring_arm.position = Vector3(randf_range(-1, 1) * 0.15 * shake, height + randf_range(-1, 1) * 0.08 * shake, 0)
	else:
		spring_arm.position = Vector3(0, height, 0)
	spring_arm.spring_length = lerpf(spring_arm.spring_length, distance + speed_ratio * 1.4, clampf(delta * 3.0, 0.0, 1.0))
	if look_back:
		spring_arm.rotation.y = lerpf(spring_arm.rotation.y, PI, clampf(delta * 8.0, 0.0, 1.0))
	else:
		spring_arm.rotation.y = lerpf(spring_arm.rotation.y, 0.0, clampf(delta * 8.0, 0.0, 1.0))
	var drift_frame := target.sm.current_id == KartController.S.DRIFTING
	if drift_frame:
		spring_arm.rotation.z = lerpf(spring_arm.rotation.z, signf(target.drift_dir) * 0.06, clampf(delta * 5.0, 0.0, 1.0))
	else:
		spring_arm.rotation.z = lerpf(spring_arm.rotation.z, 0.0, clampf(delta * 5.0, 0.0, 1.0))
	if horizon_lock and not bool(SettingsManager.get_value("video", "horizon_lock")) == false:
		pass

func add_impact_shake(amount: float) -> void:
	shake_amount = minf(shake_amount + amount, 2.0)

func finish_cinematic() -> void:
	var tw := create_tween()
	tw.tween_property(spring_arm, "spring_length", 9.5, 1.2).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(self, "rotation:y", rotation.y + TAU / 8.0, 2.4).set_trans(Tween.TRANS_SINE)
