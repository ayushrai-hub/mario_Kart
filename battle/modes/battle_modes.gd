class_name BattleModes
extends RefCounted

static func create(mode: int, race: RaceScene) -> Node:
	var node := BattleController.new()
	node.race = race
	node.mode = mode
	race.race_manager.total_laps = 999
	return node

class BattleController:
	extends Node

	var race: RaceScene
	var mode := 0
	var scores: Dictionary = {}
	var crown_holder: KartController = null
	var charged_players: Array = []
	var time_left := 150.0
	var core_pickup_zones: Array = []
	var _spawn_guard: Dictionary = {}

	func _ready() -> void:
		for kart in race.karts:
			scores[kart.get_instance_id()] = 0
		match mode:
			GameState.Mode.CORE_RUSH:
				time_left = 120.0
				_spawn_cores(10)
			GameState.Mode.CROWN_CIRCUIT:
				time_left = 120.0
				_grant_crown_to_center_kart()
			GameState.Mode.PULSE_TAG:
				time_left = 90.0
				charged_players = [race.karts[race.race_manager.rng.randi_range(0, race.karts.size() - 1)]]
		EventBus.hit_registered.connect(_on_hit)

	func _on_hit(attacker: Node, victim: Node, _item_id: String) -> void:
		if attacker == null or victim == null:
			return
		match mode:
			GameState.Mode.CORE_RUSH:
				var carried := int(scores.get(victim.get_instance_id(), 0))
				if carried > 0:
					var scatter := mini(carried, 3)
					scores[victim.get_instance_id()] = carried - scatter
					scores[attacker.get_instance_id()] = int(scores.get(attacker.get_instance_id(), 0)) + 1
			GameState.Mode.CROWN_CIRCUIT:
				if victim == crown_holder and is_instance_valid(attacker) and attacker is KartController:
					crown_holder = attacker
					EventBus.emit_toast("%s took the Crown!" % attacker.display_name)
			GameState.Mode.PULSE_TAG:
				if victim in charged_players and not (attacker in charged_players):
					charged_players.erase(victim)
					charged_players.append(attacker)

	func _process(delta: float) -> void:
		time_left -= delta
		match mode:
			GameState.Mode.CORE_RUSH:
				pass
			GameState.Mode.CROWN_CIRCUIT:
				if crown_holder != null and is_instance_valid(crown_holder):
					scores[crown_holder.get_instance_id()] = int(scores.get(crown_holder.get_instance_id(), 0)) + int(delta * 10.0)
			GameState.Mode.PULSE_TAG:
				for kart in race.karts:
					var is_charged: bool = kart in charged_players
					if not is_charged:
						scores[kart.get_instance_id()] = int(scores.get(kart.get_instance_id(), 0)) + int(delta * 5.0)
		if time_left <= 0.0:
			_finish_battle()

	func _finish_battle() -> void:
		set_process(false)
		var ranked := race.karts.duplicate()
		ranked.sort_custom(func(a, b): return int(scores.get(a.get_instance_id(), 0)) > int(scores.get(b.get_instance_id(), 0)))
		var final: Array = []
		var place := 1
		for kart in ranked:
			final.append({
				"kart": kart, "name": kart.display_name, "racer": kart.racer_id,
				"place": place, "is_local_player": kart.is_local_player,
				"is_ai": kart.is_ai, "time": 0.0, "dnf": false,
				"score": int(scores.get(kart.get_instance_id(), 0))
			})
			kart.finish_locked = true
			place += 1
		EventBus.race_finished.emit(final)

	func _spawn_cores(count: int) -> void:
		var bm := race.builder
		for i in count:
			var idx := bm.idx_from_t(float(i) / float(count))
			var area := Area3D.new()
			var cs := CollisionShape3D.new()
			var sph := SphereShape3D.new()
			sph.radius = 1.4
			cs.shape = sph
			area.add_child(cs)
			area.global_position = bm.samples[idx] + Vector3.UP * 0.8
			area.collision_layer = GameConfig.PHYSICS_LAYER_ITEM
			var mi := MeshInstance3D.new()
			var mesh := SphereMesh.new()
			mesh.radius = 0.4
			mesh.height = 0.8
			mi.mesh = mesh
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("#7ae582")
			mat.emission_enabled = true
			mat.emission = Color("#7ae582")
			mi.material_override = mat
			area.add_child(mi)
			race.add_child(area)
			core_pickup_zones.append(area)
			area.body_entered.connect(_core_body_entered.bind(area))

	func _grant_crown_to_center_kart() -> void:
		crown_holder = race.karts[0]
		EventBus.emit_toast("%s starts with the Crown!" % crown_holder.display_name)

	func _core_body_entered(body: Node3D, area: Area3D) -> void:
		if body is KartController and area.visible:
			scores[body.get_instance_id()] = int(scores.get(body.get_instance_id(), 0)) + 1
			area.visible = false
			EventBus.play_sfx("item_pickup")
			get_tree().create_timer(8.0).timeout.connect(_respawn_core.bind(area))

	func _respawn_core(area: Area3D) -> void:
		if is_instance_valid(area):
			area.visible = true

	func crown_position() -> Vector3:
		return crown_holder.global_position if crown_holder != null and is_instance_valid(crown_holder) else Vector3.ZERO
