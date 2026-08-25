class_name KartVisual
extends Node3D

var kart: KartController
var wheels: Array[Node3D] = []
var body_root: Node3D
var driver: Node3D
var head_node: MeshInstance3D
var trail_particles: CPUParticles3D
var spoiler_node: Node3D
var front_node: Node3D
var decal_quad: MeshInstance3D
var headlights: Array[OmniLight3D] = []
var _lean := 0.0
var _bob_t := 0.0

static func create(p_kart: KartController) -> KartVisual:
	var v := KartVisual.new()
	v.kart = p_kart
	v.name = "Visual"
	return v

func _ready() -> void:
	body_root = Node3D.new()
	add_child(body_root)
	body_root.scale = Vector3.ONE * 1.18
	var racer: Dictionary = ContentRegistry.get_racer(kart.racer_id)
	var chassis: Dictionary = ContentRegistry.get_chassis(kart.chassis_id)
	var paint_main := Color(str(kart.loadout.get("paint_main", "#3d8bff")))
	var paint_secondary := Color(str(kart.loadout.get("paint_secondary", "#eef2ff")))
	var paint_accent := Color(str(kart.loadout.get("paint_accent", "#ffb454")))
	var wheel_color := Color(str(kart.loadout.get("wheel_color", "#20242c")))
	var scale_f: Vector3 = racer.get("body_scale", Vector3.ONE)
	_build_body(scale_f, paint_main, paint_secondary, paint_accent)
	_build_wheels(wheel_color)
	_build_driver(racer)
	_attach_spoiler(paint_accent)
	_attach_front(paint_accent)
	_attach_decal()
	_build_lights()
	_build_trail()

func _mat(color: Color, rough := 0.6, metal := 0.1) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, name_: String = "part") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.name = name_
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, axis_z := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	if axis_z:
		mi.rotation_degrees = Vector3(90, 0, 0)
	else:
		mi.rotation_degrees = Vector3(0, 0, 90)
	parent.add_child(mi)
	return mi

func _build_body(s: Vector3, main: Color, secondary: Color, accent: Color) -> void:
	var chassis_class := str(ContentRegistry.get_chassis(kart.chassis_id).get("class_type", "balanced"))
	var length := 2.4 if chassis_class == "heavy" else 2.1
	var width := 1.5 if chassis_class == "light" else 1.65
	_box(body_root, Vector3(width * s.x, 0.42, length * s.z), Vector3(0, 0.45, 0), _mat(main, 0.35, 0.5), "chassis")
	_box(body_root, Vector3(width * s.x * 0.72, 0.34, length * s.z * 0.5), Vector3(0, 0.78, -0.25 * s.z), _mat(secondary, 0.4, 0.3), "cowl")
	_box(body_root, Vector3(width * s.x * 0.5, 0.18, 0.5), Vector3(0, 0.62, -length * s.z * 0.48), _mat(accent, 0.5, 0.2), "bumper")
	for ex in [-0.18, 0.18]:
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.06
		pipe.bottom_radius = 0.07
		pipe.height = 0.3
		var pipe_mi := MeshInstance3D.new()
		pipe_mi.mesh = pipe
		pipe_mi.material_override = _mat(Color("#3a3f47"), 0.35, 0.85)
		pipe_mi.position = Vector3(ex, 0.5, length * s.z * 0.52)
		pipe_mi.rotation_degrees = Vector3(90, 0, 0)
		body_root.add_child(pipe_mi)
	for side in [-1, 1]:
		_box(body_root, Vector3(0.12, 0.14, length * s.z * 0.7), Vector3(side * width * s.x * 0.52, 0.5, 0), _mat(secondary, 0.5, 0.2))

func _build_wheels(color: Color) -> void:
	wheels.clear()
	var positions := [Vector3(0.85, 0.28, 0.85), Vector3(-0.85, 0.28, 0.85), Vector3(0.9, 0.3, -0.9), Vector3(-0.9, 0.3, -0.9)]
	var tyre_mat := _mat(color, 0.9, 0.0)
	var rim_mat := _mat(Color("#8f97a3"), 0.3, 0.9)
	for i in positions.size():
		var pivot := Node3D.new()
		pivot.position = positions[i]
		pivot.name = "wheel%d" % i
		add_child(pivot)
		var spin := Node3D.new()
		pivot.add_child(spin)
		_cyl(spin, 0.28 if i < 2 else 0.31, 0.22, Vector3.ZERO, tyre_mat, false)
		_cyl(spin, 0.12, 0.24, Vector3.ZERO, rim_mat, false)
		wheels.append(pivot)

func _build_driver(racer: Dictionary) -> void:
	driver = Node3D.new()
	driver.name = "Driver"
	body_root.add_child(driver)
	var body_color := Color(str(racer.get("palette_base", "#59d6ff")))
	var torso := CapsuleMesh.new()
	torso.radius = 0.22
	torso.height = 0.7
	var torso_mi := MeshInstance3D.new()
	torso_mi.mesh = torso
	torso_mi.material_override = _mat(body_color, 0.7)
	torso_mi.position = Vector3(0, 0.95, -0.35)
	driver.add_child(torso_mi)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.19
	head_mesh.height = 0.38
	var head_mi := MeshInstance3D.new()
	head_mi.mesh = head_mesh
	head_mi.material_override = _mat(body_color.lightened(0.15), 0.55)
	head_mi.position = Vector3(0, 1.38, -0.33)
	driver.add_child(head_mi)
	var skin := body_color.lightened(0.3)
	for side in [-1.0, 1.0]:
		var arm := CapsuleMesh.new()
		arm.radius = 0.07
		arm.height = 0.62
		var arm_mi := MeshInstance3D.new()
		arm_mi.mesh = arm
		arm_mi.material_override = _mat(body_color.darkened(0.15), 0.7)
		arm_mi.position = Vector3(side * 0.24, 1.06, -0.16)
		arm_mi.rotation_degrees = Vector3(38.0, 0.0, side * 14.0)
		driver.add_child(arm_mi)
		var hand := SphereMesh.new()
		hand.radius = 0.075
		hand.height = 0.15
		var hand_mi := MeshInstance3D.new()
		hand_mi.mesh = hand
		hand_mi.material_override = _mat(skin, 0.6)
		hand_mi.position = Vector3(side * 0.19, 1.0, -0.3)
		driver.add_child(hand_mi)
	for side in [-1.0, 1.0]:
		var leg := CapsuleMesh.new()
		leg.radius = 0.09
		leg.height = 0.55
		var leg_mi := MeshInstance3D.new()
		leg_mi.mesh = leg
		leg_mi.material_override = _mat(body_color.darkened(0.35), 0.75)
		leg_mi.position = Vector3(side * 0.16, 0.62, -0.08)
		leg_mi.rotation_degrees = Vector3(-78.0, 0.0, 0.0)
		driver.add_child(leg_mi)
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.16
	wheel.bottom_radius = 0.16
	wheel.height = 0.05
	var wheel_mi := MeshInstance3D.new()
	wheel_mi.mesh = wheel
	wheel_mi.material_override = _mat(Color("#20242c"), 0.4)
	wheel_mi.position = Vector3(0, 1.06, -0.36)
	wheel_mi.rotation_degrees = Vector3(0, 0, 90)
	driver.add_child(wheel_mi)
	var visor := BoxMesh.new()
	visor.size = Vector3(0.24, 0.08, 0.06)
	var visor_mi := MeshInstance3D.new()
	visor_mi.mesh = visor
	visor_mi.material_override = _mat(Color("#12182a"), 0.2, 0.6)
	visor_mi.position = Vector3(0, 1.39, -0.16)
	driver.add_child(visor_mi)
	head_node = head_mi
	_attach_accessory(head_mi)

func _attach_accessory(head_parent: MeshInstance3D) -> void:
	var acc_id := str(kart.loadout.get("head_accessory", "none"))
	match acc_id:
		"ha_cap":
			_box(head_parent, Vector3(0.3, 0.06, 0.3), Vector3(0, 0.16, 0), _mat(Color("#c0392b")), "cap")
		"ha_goggles":
			_box(head_parent, Vector3(0.3, 0.09, 0.05), Vector3(0, 0.05, 0.17), _mat(Color("#59d6ff"), 0.2, 0.5), "goggles")
		"ha_antenna":
			_cyl(head_parent, 0.02, 0.3, Vector3(0.08, 0.28, 0), _mat(Color("#eef2ff")))
			var ball := SphereMesh.new(); ball.radius = 0.05; ball.height = 0.1
			var bm := MeshInstance3D.new(); bm.mesh = ball; bm.position = Vector3(0.08, 0.44, 0); bm.material_override = _mat(Color("#ffb454"))
			head_parent.add_child(bm)
		"ha_flower":
			var petal := SphereMesh.new(); petal.radius = 0.07; petal.height = 0.14
			for a in 5:
				var pm := MeshInstance3D.new(); pm.mesh = petal
				pm.position = Vector3(cos(TAU * a / 5.0) * 0.08, 0.18, sin(TAU * a / 5.0) * 0.08)
				pm.material_override = _mat(Color("#ff6fa5"))
				head_parent.add_child(pm)
		"ha_headband":
			_cyl(head_parent, 0.21, 0.04, Vector3(0, 0.08, 0), _mat(Color("#27ae60")))
		"ha_helmet_fin":
			_prism(head_parent, Vector3(0.06, 0.16, 0.3), Vector3(0, 0.2, 0), _mat(Color("#f39c12")))
		"ha_satellite":
			_prism(head_parent, Vector3(0.26, 0.03, 0.26), Vector3(0, 0.24, 0), _mat(Color("#babfc7"), 0.3, 0.8))
		_:
			pass

func _prism(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)

func _attach_spoiler(accent: Color) -> void:
	spoiler_node = Node3D.new()
	spoiler_node.name = "Spoiler"
	add_child(spoiler_node)
	var spoiler_id := str(kart.loadout.get("spoiler", "none"))
	match spoiler_id:
		"s_ducktail":
			_box(spoiler_node, Vector3(1.1, 0.07, 0.25), Vector3(0, 0.75, 1.05), _mat(accent))
		"s_highfin":
			_prism(spoiler_node, Vector3(0.08, 0.5, 0.7), Vector3(0, 1.0, 1.0), _mat(accent))
		"s_splitter_wing":
			_box(spoiler_node, Vector3(1.3, 0.06, 0.35), Vector3(0, 0.95, 1.0), _mat(accent))
			_box(spoiler_node, Vector3(1.3, 0.06, 0.25), Vector3(0, 1.1, 1.15), _mat(accent.darkened(0.2)))
		"s_energy_fin":
			_box(spoiler_node, Vector3(0.9, 0.3, 0.06), Vector3(0, 0.9, 1.0), _emissive(Color("#59d6ff")))
		"s_driftblade":
			for s in [-1.0, 1.0]:
				_prism(spoiler_node, Vector3(0.1, 0.35, 0.5), Vector3(s * 0.5, 0.9, 0.95), _mat(accent))
		"s_cargo_ring":
			_cyl(spoiler_node, 0.45, 0.08, Vector3(0, 0.85, 0.95), _mat(Color("#8f97a3"), 0.4, 0.8), true)
		"s_thunder_tail":
			_box(spoiler_node, Vector3(0.5, 0.2, 0.5), Vector3(0, 0.8, 1.0), _emissive(Color("#ffd166")))

func _attach_front(accent: Color) -> void:
	front_node = Node3D.new()
	front_node.name = "Front"
	add_child(front_node)
	var front_id := str(kart.loadout.get("front", "none"))
	match front_id:
		"f_bullbar":
			for s in [-0.5, 0.0, 0.5]:
				_cyl(front_node, 0.05, 0.7, Vector3(s, 0.55, -1.25), _mat(Color("#5a6069"), 0.4, 0.8), true)
		"f_aero_blade":
			_prism(front_node, Vector3(1.4, 0.05, 0.4), Vector3(0, 0.35, -1.2), _mat(accent))
		"f_plow":
			_prism(front_node, Vector3(1.3, 0.4, 0.5), Vector3(0, 0.4, -1.2), _mat(Color("#d4ac0d"), 0.5, 0.3))
		"f_scanner_pod":
			var dome := SphereMesh.new(); dome.radius = 0.16; dome.height = 0.32
			var dm := MeshInstance3D.new(); dm.mesh = dome; dm.position = Vector3(0.4, 0.75, -0.9); dm.material_override = _emissive(Color("#7ae582"))
			front_node.add_child(dm)
		"f_boost_fins":
			for s in [-1.0, 1.0]:
				_prism(front_node, Vector3(0.06, 0.2, 0.45), Vector3(s * 0.6, 0.5, -1.15), _mat(accent))

func _attach_decal() -> void:
	decal_quad = MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(1.1, 0.7)
	decal_quad.mesh = quad
	decal_quad.rotation_degrees = Vector3(-90, 0, 180)
	decal_quad.position = Vector3(0, 0.67, -0.2)
	var tex := DecalArt.texture_for(str(kart.loadout.get("decal", "decal_stripes")))
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	decal_quad.material_override = m
	add_child(decal_quad)

func _build_lights() -> void:
	var tod := str(GameState.pending_race.get("time_of_day", "day"))
	var theme_night: bool = tod == "night" or tod == "sunset"
	for z in [1.15]:
		for x in [-0.45, 0.45]:
			var l := OmniLight3D.new()
			l.position = Vector3(x, 0.55, -z)
			l.light_color = Color("#fff3c4")
			l.omni_range = 9.0
			l.visible = theme_night
			l.shadow_enabled = false
			add_child(l)
			headlights.append(l)
	var rear := OmniLight3D.new()
	rear.position = Vector3(0, 0.6, 1.2)
	rear.light_color = Color("#ff4040")
	rear.omni_range = 4.0
	rear.visible = theme_night
	add_child(rear)

func _emissive(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	return m

func _build_trail() -> void:
	trail_particles = CPUParticles3D.new()
	trail_particles.amount = 60
	trail_particles.lifetime = 0.5
	trail_particles.emitting = false
	trail_particles.local_coords = false
	trail_particles.direction = Vector3(0, 0.2, 1)
	trail_particles.spread = 8.0
	trail_particles.initial_velocity_min = 2.0
	trail_particles.initial_velocity_max = 4.0
	trail_particles.gravity = Vector3(0, 1.5, 0)
	trail_particles.scale_amount_min = 0.06
	trail_particles.scale_amount_max = 0.16
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color("#ffd166")
	tm.emission_enabled = true
	tm.emission = Color("#ffd166")
	trail_particles.mesh = BoxMesh.new()
	(trail_particles.mesh as BoxMesh).size = Vector3.ONE * 0.12
	(trail_particles.mesh as BoxMesh).material = tm
	trail_particles.position = Vector3(0, 0.4, 1.15)
	add_child(trail_particles)

func set_trail_color(c: Color) -> void:
	if trail_particles != null and trail_particles.mesh != null:
		var mat := (trail_particles.mesh as BoxMesh).material as StandardMaterial3D
		mat.albedo_color = c
		mat.emission = c

func set_boosting(active: bool, tier: int = 0) -> void:
	trail_particles.emitting = active or drift_tier_active()
	set_trail_color([Color("#ffd166"), Color("#59d6ff"), Color("#b388ff")][clampi(tier, 0, 2)])

func drift_tier_active() -> bool:
	return kart != null and kart.sm.current_id == KartController.S.DRIFTING and kart.drift_tier_reached >= 0

func _process(delta: float) -> void:
	if kart == null:
		return
	_bob_t += delta * (2.0 + MathX.flatten_dir(kart.velocity).length() * 0.2)
	var steer := float(kart.input_state.get("steer", 0.0)) if kart.is_local_player or kart.is_ai else 0.0
	_lean = lerpf(_lean, steer * 0.22 + (0.3 if kart.sm.current_id == KartController.S.DRIFTING else 0.0) * signf(kart.drift_dir if kart.drift_dir != 0 else steer), clampf(delta * 8.0, 0.0, 1.0))
	body_root.rotation.z = -_lean
	body_root.position.y = 0.02 * sin(_bob_t * 2.0)
	for i in wheels.size():
		var w := wheels[i]
		if not kart.grounded:
			continue
		var speed_sign := signf(-kart.velocity.dot(global_transform.basis.z))
		(w.get_child(0) as Node3D).rotate_x(delta * MathX.flatten_dir(kart.velocity).length() * 1.6 * speed_sign)
		if i >= 2:
			w.rotation.y = lerpf(w.rotation.y, steer * 0.4, clampf(delta * 10.0, 0.0, 1.0))
	set_boosting(kart.boost_timer > 0.0, kart.drift_tier_reached)

func play_victory() -> void:
	var tw := create_tween().set_loops(3)
	tw.tween_property(driver, "position:y", 1.4, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(driver, "position:y", 0.95, 0.25).set_trans(Tween.TRANS_SINE)

func play_defeat() -> void:
	var tw := create_tween()
	tw.tween_property(driver, "rotation:x", 0.5, 0.6)
	tw.parallel().tween_property(body_root, "rotation:y", PI * 0.15, 0.6)

func play_hit_reaction() -> void:
	var tw := create_tween()
	tw.tween_property(body_root, "scale", Vector3(1.08, 0.92, 1.08), 0.08)
	tw.tween_property(body_root, "scale", Vector3.ONE, 0.15)

class DecalArt:
	static var _cache: Dictionary = {}

	static func clear_cache() -> void:
		_cache.clear()

	static func texture_for(decal_id: String) -> ImageTexture:
		if _cache.has(decal_id):
			return _cache[decal_id]
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var c := Color("#ffffff")
		match decal_id:
			"decal_stripes":
				for y in range(0, 128):
					for x in range(20, 44):
						img.set_pixel(x, y, Color(c, 0.9))
						img.set_pixel(x + 30, y, Color(c, 0.9))
			"decal_chevron":
				for k in 4:
					for i in 20:
						var y := 20 + k * 26 + i
						if y < 128:
							for x in range(64 - i, 64 - i + 14):
								if x >= 0 and x < 128:
									img.set_pixel(x, y, Color(c, 0.9))
									if 64 + i < 128:
										img.set_pixel(64 + i, y, Color(c, 0.9))
			"decal_target":
				for y in 128:
					for x in 128:
						var d := sqrt(float((x - 64) * (x - 64) + (y - 64) * (y - 64)))
						if int(d / 10.0) % 2 == 0 and d < 50:
							img.set_pixel(x, y, Color(c, 0.9))
			"decal_checkers":
				for y in 128:
					for x in 128:
						if (x / 16 + y / 16) % 2 == 0:
							img.set_pixel(x, y, Color(c, 0.85))
			_:
				var rng := RandomNumberGenerator.new()
				rng.seed = hash(decal_id)
				for i in 220:
					var px := rng.randi_range(8, 119)
					var py := rng.randi_range(8, 119)
					for dy in rng.randi_range(3, 10):
						for dx in rng.randi_range(3, 10):
							if px + dx < 128 and py + dy < 128:
								img.set_pixel(px + dx, py + dy, Color(c, 0.75))
		var tex := ImageTexture.create_from_image(img)
		_cache[decal_id] = tex
		return tex
