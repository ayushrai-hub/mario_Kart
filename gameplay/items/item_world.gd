class_name ItemWorld
extends Node3D

var race_manager: Node
var projectiles: Array = []
var fields: Array = []

const PROJ_SPEED := {"ricochet_disc": 30.0, "seeker_wisp": 26.0}

func setup(p_race_manager: Node) -> void:
	race_manager = p_race_manager

func spawn_item(item_id: String, owner_kart: KartController) -> void:
	match item_id:
		"vector_mine":
			_spawn_mine(owner_kart)
		"ricochet_disc", "seeker_wisp":
			_spawn_projectile(item_id, owner_kart)
		"gravity_well":
			_spawn_field("gravity_well", owner_kart.global_position - owner_kart.global_transform.basis.z * 3.0, 12.0, 5.0, Color("#b388ff"))
		"wind_burst":
			_burst_wind(owner_kart)
		"grapple_spark":
			_grapple(owner_kart)
		_:
			pass

func _make_visual(color: Color, radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2
	mi.mesh = sphere
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.5
	mi.material_override = m
	add_child(mi)
	return mi

func _spawn_mine(owner_kart: KartController) -> void:
	var pos := owner_kart.global_position - owner_kart.global_transform.basis.z * 3.5
	pos.y += 0.4
	var mine := Area3D.new()
	mine.collision_layer = GameConfig.PHYSICS_LAYER_ITEM
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.2
	cs.shape = shape
	mine.add_child(cs)
	mine.global_position = pos
	add_child(mine)
	var vis := _make_visual(Color("#ff6f61"), 0.45)
	vis.reparent(mine)
	mine.set_meta("owner", owner_kart.get_instance_id())
	mine.set_meta("armed_in", 0.7)
	mine.set_meta("life", 14.0)
	mine.body_entered.connect(_mine_entered.bind(mine, owner_kart))
	projectiles.append({"node": mine, "kind": "mine"})

func _mine_entered(body: Node3D, mine: Area3D, owner_kart: KartController) -> void:
	if mine.has_meta("armed") and body is KartController and body != owner_kart:
		race_manager.apply_hit(owner_kart, body, "vector_mine")
		mine.queue_free()

func _spawn_projectile(kind: String, owner_kart: KartController) -> void:
	var area := Area3D.new()
	area.collision_layer = GameConfig.PHYSICS_LAYER_ITEM
	area.collision_mask = GameConfig.PHYSICS_LAYER_WORLD | GameConfig.PHYSICS_LAYER_KART
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	cs.shape = shape
	area.add_child(cs)
	add_child(area)
	area.global_position = owner_kart.global_position + owner_kart.global_transform.basis.z * 2.5 + Vector3.UP * 0.6
	var color := Color("#59d6ff") if kind == "ricochet_disc" else Color("#7ae582")
	var vis := _make_visual(color, 0.35 if kind == "ricochet_disc" else 0.28)
	vis.reparent(area)
	var target: KartController = null
	if kind == "seeker_wisp":
		target = _nearest_ahead(owner_kart, 90.0)
	projectiles.append({
		"node": area, "kind": kind, "vel": -owner_kart.global_transform.basis.z * float(PROJ_SPEED[kind]),
		"owner": owner_kart, "target": target, "life": 8.0, "bounces": 3
	})

func _spawn_field(_kind: String, pos: Vector3, radius: float, life: float, color: Color) -> void:
	var field := Node3D.new()
	field.global_position = pos
	add_child(field)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.4
	torus.outer_radius = radius
	ring.mesh = torus
	ring.rotation_degrees.x = 90
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.4
	m.emission_enabled = true
	m.emission = color
	ring.material_override = m
	field.add_child(ring)
	fields.append({"node": field, "radius": radius, "life": life, "kind": "gravity"})

func _burst_wind(owner_kart: KartController) -> void:
	for kart in race_manager.karts:
		if kart == owner_kart or not is_instance_valid(kart):
			continue
		var to_target: Vector3 = kart.global_position - owner_kart.global_position
		var dist := to_target.length()
		if dist < 9.0:
			var outward := to_target.normalized()
			var space := owner_kart.get_world_3d().direct_space_state
			var q := PhysicsRayQueryParameters3D.create(kart.global_position + Vector3.UP, kart.global_position + Vector3.UP + outward * 5.0, GameConfig.PHYSICS_LAYER_WORLD)
			var near_cliff := space.intersect_ray(q).is_empty()
			var force := 10.0 * (1.0 - dist / 9.0) * (0.45 if near_cliff else 1.0)
			kart.authorize_upward(0.4)
			kart.velocity += outward * force + Vector3.UP * force * 0.25
	EventBus.play_sfx("item_wind_burst")

func _grapple(owner_kart: KartController) -> void:
	var target := _nearest_ahead(owner_kart, 70.0)
	if target == null:
		return
	var space := owner_kart.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(owner_kart.global_position + Vector3.UP, target.global_position + Vector3.UP, GameConfig.PHYSICS_LAYER_WORLD)
	if not space.intersect_ray(q).is_empty():
		return
	owner_kart.authorize_upward(0.5)
	owner_kart.velocity += (target.global_position - owner_kart.global_position).normalized() * 24.0 + Vector3.UP * 4.0
	EventBus.play_sfx("item_grapple")

func _nearest_ahead(from_kart: KartController, max_dist: float) -> KartController:
	var best: KartController = null
	var best_d := max_dist
	for kart in race_manager.karts:
		if kart == from_kart or not is_instance_valid(kart):
			continue
		var d: float = kart.global_position.distance_to(from_kart.global_position)
		var dir_to: Vector3 = kart.global_position - from_kart.global_position
		if d < best_d and dir_to.normalized().dot(-from_kart.global_transform.basis.z) > 0.35:
			best = kart
			best_d = d
	return best

func _physics_process(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var node: Area3D = p["node"]
		if not is_instance_valid(node):
			projectiles.remove_at(i)
			continue
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			node.queue_free()
			projectiles.remove_at(i)
			continue
		match p["kind"]:
			"mine":
				var armed_in := float(node.get_meta("armed_in", 0.0)) - delta
				node.set_meta("armed_in", armed_in)
				if armed_in <= 0.0 and not node.has_meta("armed"):
					node.set_meta("armed", true)
					node.monitoring = true
					for body in node.get_overlapping_bodies():
						if body is KartController:
							race_manager.apply_hit(instance_from_id(int(node.get_meta("owner"))), body, "vector_mine")
							node.queue_free()
			"ricochet_disc", "seeker_wisp":
				var vel: Vector3 = p["vel"]
				if p["kind"] == "seeker_wisp" and p["target"] != null and is_instance_valid(p["target"]):
					var desired: Vector3 = (p["target"].global_position + Vector3.UP * 0.5 - node.global_position).normalized() * float(PROJ_SPEED["seeker_wisp"])
					vel = vel.lerp(desired, clampf(delta * 0.9, 0.0, 1.0))
				var next_pos := node.global_position + vel * delta
				var space := get_world_3d().direct_space_state
				var q := PhysicsRayQueryParameters3D.create(node.global_position, next_pos, GameConfig.PHYSICS_LAYER_WORLD)
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					if int(p["bounces"]) <= 0:
						node.queue_free()
						continue
					p["bounces"] = int(p["bounces"]) - 1
					var n: Vector3 = hit["normal"]
					vel = vel.bounce(n) * 0.85
					next_pos = hit["position"] + n * 0.5
				node.global_position = next_pos
				p["vel"] = vel
				for body in node.get_overlapping_bodies():
					if body is KartController and body != p["owner"]:
						if race_manager.apply_hit(p["owner"], body, p["kind"]):
							node.queue_free()
							break
	for j in range(fields.size() - 1, -1, -1):
		var f: Dictionary = fields[j]
		f["life"] = float(f["life"]) - delta
		if float(f["life"]) <= 0.0:
			f["node"].queue_free()
			fields.remove_at(j)
			continue
		for kart in race_manager.karts:
			if is_instance_valid(kart) and kart.global_position.distance_to(f["node"].global_position) < float(f["radius"]):
				kart.gravity_well_slow = minf(kart.gravity_well_slow + delta, 0.55)

func clear_all() -> void:
	for p in projectiles:
		if is_instance_valid(p["node"]):
			p["node"].queue_free()
	for f in fields:
		if is_instance_valid(f["node"]):
			f["node"].queue_free()
