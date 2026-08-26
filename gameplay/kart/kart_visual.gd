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
	var cls := str(ContentRegistry.get_chassis(kart.chassis_id).get("class_type", "balanced"))
	var L := 2.5 if cls == "heavy" else 2.2
	var W := 1.55 if cls == "light" else 1.7
	var H := 0.38

	# Main tub — tapered nose via two overlapping boxes
	_box(body_root, Vector3(W * 0.82 * s.x, H, L * 0.55 * s.z), Vector3(0, 0.42, -L * 0.12 * s.z), _mat(main, 0.3, 0.55), "tub_rear")
	_box(body_root, Vector3(W * 0.52 * s.x, H * 0.85, L * 0.45 * s.z), Vector3(0, 0.40, -L * 0.38 * s.z), _mat(main.darkened(0.06), 0.28, 0.6), "nose")

	# Nose cone (wedge)
	_prism(body_root, Vector3(W * 0.42 * s.x, H * 0.7, L * 0.22 * s.z), Vector3(0, 0.36, -L * 0.48 * s.z), _mat(main.lightened(0.08), 0.25, 0.65))

	# Side pods (left + right) — define the silhouette
	for side in [-1.0, 1.0]:
		var pod := BoxMesh.new()
		pod.size = Vector3(0.18, H * 0.8, L * 0.48 * s.z)
		var pm := MeshInstance3D.new()
		pm.mesh = pod
		pm.material_override = _mat(secondary, 0.35, 0.4)
		pm.position = Vector3(side * W * 0.46 * s.x, 0.36, -L * 0.05 * s.z)
		body_root.add_child(pm)

	# Cockpit surround (raised ring behind driver)
	_box(body_root, Vector3(W * 0.56 * s.x, 0.14, L * 0.28 * s.z), Vector3(0, 0.68, L * 0.08 * s.z), _mat(main.lightened(0.05), 0.32, 0.5), "cockpit_ring")

	# Engine cover (rear deck)
	_box(body_root, Vector3(W * 0.62 * s.x, 0.22, L * 0.22 * s.z), Vector3(0, 0.66, L * 0.30 * s.z), _mat(main.darkened(0.1), 0.3, 0.55), "engine_cover")

	# Front wing
	_box(body_root, Vector3(W * 0.92 * s.x, 0.04, 0.32), Vector3(0, 0.24, -L * 0.50 * s.z), _mat(accent, 0.3, 0.5), "front_wing")
	for sw in [-1.0, 1.0]:
		_prism(body_root, Vector3(0.06, 0.16, 0.28), Vector3(sw * W * 0.44 * s.x, 0.32, -L * 0.50 * s.z), _mat(accent, 0.3, 0.5))

	# Rear diffuser
	_box(body_root, Vector3(W * 0.78 * s.x, 0.12, 0.18), Vector3(0, 0.20, L * 0.48 * s.z), _mat(Color("#20242c"), 0.5, 0.6), "diffuser")

	# Bumper accent stripe
	_box(body_root, Vector3(W * 0.5 * s.x, 0.06, 0.06), Vector3(0, 0.58, -L * 0.48 * s.z), _mat(accent, 0.2, 0.7), "stripe")

	# Steering wheel mount post
	_cyl(body_root, 0.03, 0.28, Vector3(0, 0.88, -L * 0.18 * s.z), _mat(Color("#333a44"), 0.4, 0.8))

func _build_wheels(color: Color) -> void:
	wheels.clear()
	var positions := [Vector3(0.82, 0.26, 0.82), Vector3(-0.82, 0.26, 0.82), Vector3(0.86, 0.28, -0.86), Vector3(-0.86, 0.28, -0.86)]
	var tyre_mat := _mat(color, 0.92, 0.0)
	var rim_mat := _mat(Color("#9aa3ad"), 0.25, 0.9)
	var fender_mat := _mat(color.darkened(0.3), 0.4, 0.4)
	for i in positions.size():
		var pivot := Node3D.new()
		pivot.position = positions[i]
		pivot.name = "wheel%d" % i
		add_child(pivot)
		var spin := Node3D.new()
		pivot.add_child(spin)
		_cyl(spin, 0.27 if i < 2 else 0.30, 0.21, Vector3.ZERO, tyre_mat, false)
		_cyl(spin, 0.13, 0.23, Vector3.ZERO, rim_mat, false)
		_cyl(spin, 0.05, 0.26, Vector3.ZERO, _mat(Color("#e8e8ec"), 0.2, 1.0), false)
		wheels.append(pivot)
		# fender arch above wheel
		if i < 2:
			var fw := BoxMesh.new(); fw.size = Vector3(0.32, 0.08, 0.72)
		else:
			pass
		var fender := BoxMesh.new()
		fender.size = Vector3(0.34, 0.07, 0.76)
		var fm := MeshInstance3D.new()
		fm.mesh = fender
		fm.material_override = fender_mat
		fm.position = positions[i] + Vector3(0, 0.34, 0)
		add_child(fm)

func _build_driver(racer: Dictionary) -> void:
	driver = Node3D.new()
	driver.name = "Driver"
	body_root.add_child(driver)
	var suit := Color(str(racer.get("palette_base", "#59d6ff")))
	var suit_dark := suit.darkened(0.3)
	var skin := Color("#e8c4a0")
	var helmet_c := suit.lightened(0.15)

	# Torso — tapered capsule (wider shoulders, narrower waist)
	var torso := CapsuleMesh.new()
	torso.radius = 0.19
	torso.height = 0.58
	var torso_mi := MeshInstance3D.new()
	torso_mi.mesh = torso
	torso_mi.material_override = _mat(suit, 0.65)
	torso_mi.position = Vector3(0, 0.98, -0.28)
	torso_mi.rotation_degrees = Vector3(-8, 0, 0)
	driver.add_child(torso_mi)

	# Shoulders — two small spheres at top of torso
	for sh in [-1.0, 1.0]:
		var sh_m := SphereMesh.new()
		sh_m.radius = 0.09
		sh_m.height = 0.18
		var sh_mi := MeshInstance3D.new()
		sh_mi.mesh = sh_m
		sh_mi.material_override = _mat(suit_dark, 0.6)
		sh_mi.position = Vector3(sh * 0.20, 1.18, -0.30)
		driver.add_child(sh_mi)

	# Upper arms — from shoulder forward-down to steering wheel
	for a in [-1.0, 1.0]:
		var arm := CapsuleMesh.new()
		arm.radius = 0.065
		arm.height = 0.38
		var arm_mi := MeshInstance3D.new()
		arm_mi.mesh = arm
		arm_mi.material_override = _mat(suit_dark, 0.65)
		arm_mi.position = Vector3(a * 0.22, 1.08, -0.18)
		arm_mi.rotation_degrees = Vector3(55.0, 0.0, a * 18.0)
		driver.add_child(arm_mi)

	# Hands — small spheres gripping the wheel
	for h in [-1.0, 1.0]:
		var hand := SphereMesh.new()
		hand.radius = 0.065
		hand.height = 0.13
		var hand_mi := MeshInstance3D.new()
		hand_mi.mesh = hand
		hand_mi.material_override = _mat(skin, 0.55)
		hand_mi.position = Vector3(h * 0.14, 0.98, -0.34)
		driver.add_child(hand_mi)

	# Legs — angled forward into footwell
	for leg in [-1.0, 1.0]:
		var leg_m := CapsuleMesh.new()
		leg_m.radius = 0.08
		leg_m.height = 0.48
		var leg_mi := MeshInstance3D.new()
		leg_mi.mesh = leg_m
		leg_mi.material_override = _mat(suit.darkened(0.2), 0.7)
		leg_mi.position = Vector3(leg * 0.13, 0.58, -0.12)
		leg_mi.rotation_degrees = Vector3(-72.0, 0, 0)
		driver.add_child(leg_mi)

	# Helmet — sphere with visor stripe
	var helm := SphereMesh.new()
	helm.radius = 0.17
	helm.height = 0.34
	var helm_mi := MeshInstance3D.new()
	helm_mi.mesh = helm
	helm_mi.material_override = _mat(helmet_c, 0.3, 0.3)
	helm_mi.position = Vector3(0, 1.36, -0.30)
	driver.add_child(helm_mi)

	# Helmet visor — dark inset on front (-Z face)
	var visor := BoxMesh.new()
	visor.size = Vector3(0.20, 0.09, 0.04)
	var visor_mi := MeshInstance3D.new()
	visor_mi.mesh = visor
	visor_mi.material_override = _mat(Color("#0a0e18"), 0.1, 0.8)
	visor_mi.position = Vector3(0, 1.36, -0.44)
	driver.add_child(visor_mi)

	# Helmet stripe (racing stripe over top)
	_box(driver, Vector3(0.04, 0.02, 0.28), Vector3(0, 1.50, -0.30), _mat(Color("#ffffff"), 0.3, 0.3), "stripe")

	# Steering wheel — flat cylinder in front of driver
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.14
	wheel.bottom_radius = 0.14
	wheel.height = 0.04
	var wheel_mi := MeshInstance3D.new()
	wheel_mi.mesh = wheel
	wheel_mi.material_override = _mat(Color("#1a1e28"), 0.35, 0.6)
	wheel_mi.position = Vector3(0, 0.98, -0.36)
	wheel_mi.rotation_degrees = Vector3(65, 0, 0)
	driver.add_child(wheel_mi)

	# Neck connector
	var neck := CylinderMesh.new()
	neck.top_radius = 0.06
	neck.bottom_radius = 0.07
	neck.height = 0.10
	var neck_mi := MeshInstance3D.new()
	neck_mi.mesh = neck
	neck_mi.material_override = _mat(skin, 0.55)
	neck_mi.position = Vector3(0, 1.20, -0.30)
	driver.add_child(neck_mi)

	_attach_accessory(helm_mi)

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
