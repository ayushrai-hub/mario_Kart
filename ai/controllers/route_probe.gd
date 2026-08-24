class_name RouteProbe
extends Node

var kart: KartController
var race_manager: RaceManager
var speed := 21.0
var probe_s := 0.0

func setup(p_kart: KartController, p_rm: RaceManager) -> void:
	kart = p_kart
	race_manager = p_rm
	var n: int = race_manager.samples.size()
	var spacing: float = race_manager.track_length / float(n)
	probe_s = float(race_manager.progress_of(kart).get("idx", 0)) * spacing

func _physics_process(delta: float) -> void:
	if kart == null or not is_instance_valid(kart) or race_manager == null:
		return
	if kart.sm.current_id == KartController.S.REMOTE or kart.finish_locked:
		return
	if race_manager.race_state < RaceManager.RaceState.RACING:
		return
	probe_s = fposmod(probe_s + speed * delta, race_manager.track_length)
	var n: int = race_manager.samples.size()
	var spacing: float = race_manager.track_length / float(n)
	var i0 := MathX.wrap_index(int(floorf(probe_s / spacing)), n)
	var i1 := MathX.wrap_index(i0 + 1, n)
	var f := fposmod(probe_s, spacing) / spacing
	var pos: Vector3 = race_manager.samples[i0].lerp(race_manager.samples[i1], f)
	var dir: Vector3 = (race_manager.samples[i1] - race_manager.samples[i0]).normalized()
	if dir.length_squared() < 0.001:
		dir = Vector3.FORWARD
	kart.global_position = pos + Vector3.UP * 0.1
	var flat := MathX.flatten_dir(dir).normalized()
	if flat.length_squared() > 0.001:
		kart.global_transform.basis = Basis(Vector3.UP, atan2(-flat.x, -flat.z))
	kart.velocity = dir * speed
	kart.grounded = true
	kart.air_time = 0.0
	kart.current_surface = race_manager.surface_at_index(i0)
	kart.distance_travelled += speed * delta
