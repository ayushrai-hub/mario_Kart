class_name EnvironmentKits
extends RefCounted

static func populate(def: TrackDef, root: Node3D, builder: TrackBuilder = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(def.prop_seed)
	_setup_sky_and_light(def, root)
	var road_min_y := -2.0
	if builder != null and builder.samples.size() > 0:
		road_min_y = builder.samples[0].y
		for smp in builder.samples:
			road_min_y = minf(road_min_y, smp.y)
	var theme := def.theme
	match theme:
		"meadow":
			_scatter_props(root, rng, 220, Color(0.2, 0.55, 0.25), "tree")
			_scatter_props(root, rng, 60, Color(0.85, 0.8, 0.4), "hay")
			_ground_disc(root, Color(0.24, 0.5, 0.27), 420.0, road_min_y)
		"harbour":
			_scatter_props(root, rng, 90, Color(0.5, 0.62, 0.7), "container")
			_scatter_props(root, rng, 40, Color(0.75, 0.72, 0.68), "crate")
			_ground_disc(root, Color(0.29, 0.35, 0.38), 400.0, road_min_y)
		"canyon":
			_scatter_props(root, rng, 140, Color(0.65, 0.38, 0.26), "rock")
			_ground_disc(root, Color(0.58, 0.40, 0.27), 420.0, road_min_y)
		"neon_city":
			_scatter_props(root, rng, 120, Color(0.12, 0.13, 0.2), "building", true)
			_ground_disc(root, Color(0.11, 0.12, 0.16), 420.0, road_min_y)
		"glacier":
			_scatter_props(root, rng, 160, Color(0.9, 0.93, 0.97), "snowmound")
			_scatter_props(root, rng, 50, Color(0.4, 0.55, 0.65), "rock")
			_ground_disc(root, Color(0.74, 0.78, 0.84), 430.0, road_min_y)
		"ruins":
			_scatter_props(root, rng, 130, Color(0.35, 0.5, 0.32), "tree")
			_scatter_props(root, rng, 50, Color(0.5, 0.52, 0.46), "pillar")
			_ground_disc(root, Color(0.23, 0.35, 0.25), 420.0, road_min_y)
		"carnival":
			_scatter_props(root, rng, 80, Color(0.85, 0.3, 0.4), "tent")
			_scatter_props(root, rng, 60, Color(0.9, 0.8, 0.3), "lamp_post", true)
			_ground_disc(root, Color(0.33, 0.30, 0.35), 400.0, road_min_y)
		"dam":
			_scatter_props(root, rng, 70, Color(0.45, 0.48, 0.5), "pipe")
			_ground_disc(root, Color(0.33, 0.37, 0.40), 430.0, road_min_y)
		"foundry":
			_scatter_props(root, rng, 100, Color(0.35, 0.33, 0.35), "machine", true)
			_ground_disc(root, Color(0.18, 0.18, 0.20), 420.0, road_min_y)
		"sky":
			_scatter_props(root, rng, 60, Color(0.75, 0.82, 0.92), "cloud_puff")
			_ground_disc(root, Color(0.08, 0.08, 0.10), 500.0, road_min_y)
		"aurora_polar":
			_scatter_props(root, rng, 120, Color(0.85, 0.9, 0.98), "snowmound")
			_scatter_props(root, rng, 40, Color(0.2, 0.3, 0.45), "observatory_dome", true)
			_ground_disc(root, Color(0.68, 0.73, 0.80), 430.0, road_min_y)
		"orbital":
			_scatter_props(root, rng, 110, Color(0.16, 0.17, 0.2), "panel", true)
			_starfield(root)
		"park":
			_scatter_props(root, rng, 100, Color(0.25, 0.58, 0.3), "tree")
			_scatter_props(root, rng, 30, Color(0.8, 0.78, 0.7), "crate")
			_ground_disc(root, Color(0.26, 0.46, 0.28), 380.0, road_min_y)
		_:
			_ground_disc(root, Color(0.24, 0.33, 0.24), 400.0, road_min_y)

static func _build_distant_landmarks(root: Node3D, def: TrackDef) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(def.prop_seed) + 999
	var theme := def.theme
	var lm_color := Color(0.3, 0.35, 0.4)
	var lm_count := 14
	var lm_dist := 380.0
	var lm_h := 40.0
	match theme:
		"meadow", "park":
			lm_color = Color(0.22, 0.42, 0.28); lm_h = 25.0
		"harbour":
			lm_color = Color(0.4, 0.45, 0.5); lm_h = 50.0
		"canyon":
			lm_color = Color(0.6, 0.38, 0.24); lm_h = 60.0; lm_count = 10
		"neon_city":
			lm_color = Color(0.08, 0.09, 0.14); lm_h = 80.0; lm_count = 20
		"glacier":
			lm_color = Color(0.75, 0.82, 0.92); lm_h = 55.0; lm_count = 10
		"ruins":
			lm_color = Color(0.35, 0.42, 0.3); lm_h = 35.0
		"carnival":
			lm_color = Color(0.7, 0.3, 0.35); lm_h = 30.0
		"dam":
			lm_color = Color(0.35, 0.4, 0.45); lm_h = 45.0
		"foundry":
			lm_color = Color(0.25, 0.22, 0.22); lm_h = 55.0; lm_count = 12
		"sky":
			return
		"aurora_polar":
			lm_color = Color(0.15, 0.2, 0.35); lm_h = 45.0; lm_count = 8
		"orbital":
			return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cone := CylinderMesh.new()
	cone.top_radius = 2.0
	cone.bottom_radius = 18.0
	cone.height = lm_h
	cone.radial_segments = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = lm_color
	mat.roughness = 1.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	cone.material = mat
	mm.mesh = cone
	var transforms: Array[Transform3D] = []
	for i in lm_count:
		var angle := TAU * float(i) / float(lm_count) + rng.randf() * 0.2
		var dist := lm_dist + rng.randf_range(-40.0, 60.0)
		var h_scale := rng.randf_range(0.7, 1.5)
		var pos := Vector3(cos(angle) * dist, -3.0, sin(angle) * dist)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.2, h_scale, 1.2))
		transforms.append(Transform3D(basis, pos))
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	root.add_child(mmi)

static func _build_roadside_detail(root: Node3D, def: TrackDef, builder: TrackBuilder) -> void:
	if builder == null or builder.samples.size() < 10:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(def.prop_seed) + 777
	var n := builder.samples.size()
	var banner_colors := [Color("#e74c3c"), Color("#3498db"), Color("#f39c12"), Color("#2ecc71")]
	var banner_idx := 0
	for i in range(0, n, 18):
		var idx := MathX.wrap_index(i, n)
		var right := builder.frames[idx].x
		var up := builder.frames[idx].y
		var fwd := builder.frames[idx].z
		var half := builder.widths[idx]
		var side := 1.0 if (i / 18) % 2 == 0 else -1.0
		var base := builder.samples[idx] + right * side * (half + 2.5)
		var kind := (i / 18) % 3
		if kind == 0:
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.08
			pole_mesh.bottom_radius = 0.1
			pole_mesh.height = 5.5
			pole.mesh = pole_mesh
			var pole_mat := StandardMaterial3D.new()
			pole_mat.albedo_color = Color(0.3, 0.32, 0.36)
			pole_mat.metallic = 0.6
			pole_mat.roughness = 0.4
			pole.material_override = pole_mat
			pole.position = base + up * 2.75
			root.add_child(pole)
			var arm := MeshInstance3D.new()
			var arm_mesh := BoxMesh.new()
			arm_mesh.size = Vector3(1.8, 0.08, 0.08)
			arm.mesh = arm_mesh
			arm.material_override = pole_mat
			arm.position = base + up * 5.3 - right * side * 0.9
			root.add_child(arm)
			var lamp := MeshInstance3D.new()
			var lamp_mesh := BoxMesh.new()
			lamp_mesh.size = Vector3(0.4, 0.08, 0.2)
			lamp.mesh = lamp_mesh
			var lamp_mat := StandardMaterial3D.new()
			lamp_mat.albedo_color = Color(1.0, 0.95, 0.8)
			lamp_mat.emission_enabled = true
			lamp_mat.emission = Color(1.0, 0.9, 0.7)
			lamp_mat.emission_energy_multiplier = 1.5
			lamp.material_override = lamp_mat
			lamp.position = base + up * 5.2 - right * side * 1.6
			root.add_child(lamp)
		elif kind == 1:
			var banner := MeshInstance3D.new()
			var banner_mesh := BoxMesh.new()
			banner_mesh.size = Vector3(2.2, 0.8, 0.06)
			banner.mesh = banner_mesh
			var bmat := StandardMaterial3D.new()
			bmat.albedo_color = banner_colors[banner_idx % banner_colors.size()]
			bmat.roughness = 0.6
			banner_idx += 1
			banner.material_override = bmat
			banner.position = base + up * 1.4
			banner.transform.basis = Basis(builder.frames[idx])
			root.add_child(banner)
		else:
			var tire_stack := MeshInstance3D.new()
			var tire := TorusMesh.new()
			tire.inner_radius = 0.3
			tire.outer_radius = 0.55
			tire.rings = 6
			tire.segments = 8
			tire_stack.mesh = tire
			var tmat := StandardMaterial3D.new()
			tmat.albedo_color = Color(0.12, 0.12, 0.14)
			tmat.roughness = 0.95
			tire_stack.material_override = tmat
			tire_stack.position = base + up * 0.3
			root.add_child(tire_stack)

static func _ground_disc(root: Node3D, color: Color, radius: float, road_min_y := -2.0) -> void:
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 1.0
	mi.mesh = disc
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	mi.material_override = m
	mi.position.y = road_min_y - 0.55
	root.add_child(mi)

static func _scatter_props(root: Node3D, rng: RandomNumberGenerator, count: int, color: Color, kind: String, emissive_windows := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _prop_mesh(kind, color, emissive_windows)
	var transforms: Array[Transform3D] = []
	for i in count:
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(70.0, 340.0)
		var pos := Vector3(cos(angle) * dist, -0.5 + rng.randf_range(-1.5, 4.0), sin(angle) * dist)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.6))
		transforms.append(Transform3D(basis, pos))
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	root.add_child(mmi)

static func _prop_mesh(kind: String, color: Color, emissive := false) -> Mesh:
	var mesh: Mesh
	match kind:
		"tree":
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.3
			trunk.bottom_radius = 0.5
			trunk.height = 3.0
			mesh = trunk
		"rock", "snowmound":
			var s := SphereMesh.new()
			s.radius = 1.6
			s.height = 2.6
			mesh = s
		"container":
			var b := BoxMesh.new()
			b.size = Vector3(6, 2.6, 2.6)
			mesh = b
		"crate":
			var cb := BoxMesh.new()
			cb.size = Vector3(1.6, 1.6, 1.6)
			mesh = cb
		"building":
			var bd := BoxMesh.new()
			bd.size = Vector3(10, 30, 10)
			mesh = bd
		"pillar":
			var p := CylinderMesh.new()
			p.top_radius = 1.0
			p.bottom_radius = 1.2
			p.height = 9.0
			mesh = p
		"tent":
			var t := PrismMesh.new()
			t.size = Vector3(6, 4, 6)
			mesh = t
		"lamp_post":
			var lp := CylinderMesh.new()
			lp.top_radius = 0.15
			lp.bottom_radius = 0.15
			lp.height = 6.0
			mesh = lp
		"pipe":
			var pp := CylinderMesh.new()
			pp.top_radius = 0.8
			pp.bottom_radius = 0.8
			pp.height = 12.0
			mesh = pp
		"machine":
			var mc := BoxMesh.new()
			mc.size = Vector3(5, 6, 5)
			mesh = mc
		"cloud_puff":
			var cl := SphereMesh.new()
			cl.radius = 6.0
			cl.height = 5.0
			mesh = cl
		"observatory_dome":
			var od := SphereMesh.new()
			od.radius = 4.0
			od.height = 6.0
			mesh = od
		"panel":
			var pn := BoxMesh.new()
			pn.size = Vector3(4, 6, 0.3)
			mesh = pn
		"hay":
			var hy := CylinderMesh.new()
			hy.top_radius = 0.9
			hy.bottom_radius = 0.9
			hy.height = 1.2
			mesh = hy
		_:
			var d := BoxMesh.new()
			d.size = Vector3.ONE
			mesh = d
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emissive:
		mat.emission_enabled = true
		mat.emission = color * 0.6
		mat.emission_energy_multiplier = 0.8
	mesh.surface_set_material(0, mat)
	return mesh

static func _starfield(root: Node3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var star := BoxMesh.new()
	star.size = Vector3.ONE * 0.7
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color.WHITE
	sm.emission_enabled = true
	sm.emission = Color.WHITE
	star.material = sm
	mm.mesh = star
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	var list: Array[Transform3D] = []
	for i in 400:
		list.append(Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(-500, 500), rng.randf_range(60, 320), rng.randf_range(-500, 500))))
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	root.add_child(mmi)

static func _setup_sky_and_light(def: TrackDef, root: Node3D) -> void:
	var weather_id := str(GameState.pending_race.get("weather", def.weathers[0]))
	var time_id := str(GameState.pending_race.get("time_of_day", def.times[0]))
	if not def.weathers.has(weather_id):
		weather_id = str(def.weathers[0])
	if not def.times.has(time_id):
		time_id = str(def.times[0])
	var weather := SurfaceDB.get_weather(weather_id)
	var is_night := time_id == "night" or (def.theme == "aurora_polar")
	var sky_colors: Array = weather["sky_night"] if is_night else weather["sky_day"]
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	if def.theme in ["meadow", "harbour", "canyon", "glacier", "ruins", "carnival", "dam", "sky", "park", "aurora_polar"]:
		env.background_mode = Environment.BG_SKY
		var sky := Sky.new()
		var mat := ProceduralSkyMaterial.new()
		mat.sky_top_color = Color(sky_colors[0], sky_colors[1], sky_colors[2]).lightened(0.25)
		mat.sky_horizon_color = Color(sky_colors[0], sky_colors[1], sky_colors[2]).lightened(0.45)
		mat.ground_bottom_color = Color(sky_colors[0], sky_colors[1], sky_colors[2]).darkened(0.4)
		mat.ground_horizon_color = mat.sky_horizon_color
		sky.sky_material = mat
		env.sky = sky
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(sky_colors[0], sky_colors[1], sky_colors[2])
	env.fog_enabled = float(weather["fog"]) > 0.0001
	env.fog_density = float(weather["fog"])
	env.fog_light_color = Color(sky_colors[0], sky_colors[1], sky_colors[2]).lightened(0.4)
	env.fog_sky_affect = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(sky_colors[0], sky_colors[1], sky_colors[2]).lightened(0.3)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ambient_light_energy = 0.7 if not is_night else 0.35
	if def.theme == "aurora_polar":
		env.background_color = Color(0.04, 0.06, 0.14)
		env.ambient_light_color = Color(0.3, 0.5, 0.6)
	world_env.environment = env
	root.add_child(world_env)
	var sun := DirectionalLight3D.new()
	var time_def: Dictionary = SurfaceDB.TIMES.get(time_id, SurfaceDB.TIMES["day"])
	sun.rotation_degrees.x = float(time_def["sun_angle"]) * 0.5
	sun.rotation_degrees.y = 35.0
	sun.light_energy = float(time_def["energy"])
	sun.light_color = Color(time_def["color"][0], time_def["color"][1], time_def["color"][2])
	sun.shadow_enabled = bool(SettingsManager.get_value("video", "shadows"))
	sun.directional_shadow_max_distance = 180.0 * float(SettingsManager.get_value("video", "draw_distance"))
	root.add_child(sun)
