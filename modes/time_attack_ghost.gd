class_name TimeAttackGhost
extends Node

const SAMPLE_HZ := 20.0

var race: RaceScene
var target: KartController
var recording := false
var samples := PackedFloat32Array()
var accum := 0.0
var playing := false
var play_samples: PackedFloat32Array = []
var play_time := 0.0
var ghost_visual: MeshInstance3D

func setup_recorder(p_race: RaceScene) -> void:
	race = p_race
	for kart in race.karts:
		if kart.is_local_player:
			target = kart
	race.race_manager.go.connect(func(): recording = true)
	recording = false

func setup_player(p_race: RaceScene, file_id: String) -> void:
	race = p_race
	var meta: Dictionary = SaveManager.load_ghost(file_id)
	play_samples = PackedFloat32Array(meta.get("data", []))
	playing = not play_samples.is_empty()
	if playing:
		ghost_visual = MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.3, 0.7, 2.2)
		ghost_visual.mesh = mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.6, 0.8, 1.0, float(SettingsManager.get_value("hud", "show_ghost")))
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.4, 0.7, 1.0)
		ghost_visual.material_override = m
		race.add_child(ghost_visual)

func _physics_process(delta: float) -> void:
	if recording and target != null and is_instance_valid(target):
		accum += delta
		while accum >= 1.0 / SAMPLE_HZ:
			accum -= 1.0 / SAMPLE_HZ
			samples.append(race.race_time)
			var p := target.global_position
			var q := target.global_transform.basis.get_rotation_quaternion()
			samples.append_array(PackedFloat32Array([p.x, p.y, p.z, q.x, q.y, q.z, q.w]))
	if playing and ghost_visual != null:
		play_time += delta
		var idx := int(play_time * SAMPLE_HZ) * 8
		if idx + 7 < play_samples.size():
			var pos := Vector3(play_samples[idx + 1], play_samples[idx + 2], play_samples[idx + 3])
			var quat := Quaternion(play_samples[idx + 4], play_samples[idx + 5], play_samples[idx + 6], play_samples[idx + 7])
			ghost_visual.global_position = pos
			ghost_visual.global_transform.basis = Basis(quat)

func save_if_best(track_id: String, speed_class: int) -> void:
	if samples.size() < 16:
		return
	var rec_key := "%s_c%d" % [track_id, speed_class]
	var entry: Dictionary = SaveManager.active_profile.get("records", {}).get(rec_key, {"best_time": 0.0})
	if float(entry.get("best_time", 0.0)) <= 0.0 or race.race_manager.race_time < float(entry["best_time"]):
		SaveManager.save_ghost(track_id, speed_class, race.race_manager.race_time, samples)
