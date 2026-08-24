class_name RecoveryManager
extends Node

const HISTORY_SIZE := 240
const SAMPLE_EVERY := 0.25

var kart: KartController
var race_manager: RaceManager
var history: Array = []
var sample_accum := 0.0

func _ready() -> void:
	kart.recovered.connect(func(): pass)

func _physics_process(delta: float) -> void:
	if kart == null or race_manager == null:
		return
	sample_accum += delta
	if sample_accum >= SAMPLE_EVERY:
		sample_accum = 0.0
		if kart.grounded and kart.sm.current_id in [KartController.S.GROUNDED, KartController.S.ACCELERATING, KartController.S.DRIFTING] and kart.current_surface not in ["oob", "hazard"]:
			var cp: Dictionary = race_manager.progress_of(kart) if race_manager.has_method("progress_of") else {"idx": 0}
			history.append({
				"transform": kart.global_transform,
				"cp": int(cp.get("idx", 0)),
				"time": Time.get_ticks_msec()
			})
			while history.size() > HISTORY_SIZE:
				history.pop_front()

func latest_safe_transform() -> Transform3D:
	for i in range(history.size() - 1, maxi(history.size() - 20, -1), -1):
		return history[i]["transform"]
	return Transform3D(Basis.IDENTITY, Vector3.UP * 2.0)

func safe_transform_before(cp_index: int) -> Transform3D:
	for i in range(history.size() - 1, -1, -1):
		if int(history[i]["cp"]) <= cp_index:
			return history[i]["transform"]
	return latest_safe_transform()

func clear() -> void:
	history.clear()
