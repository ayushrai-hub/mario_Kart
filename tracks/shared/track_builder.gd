class_name TrackBuilder
extends RefCounted

var def: TrackDef
var root: Node3D
var spawn_hazards := true
var samples := PackedVector3Array()
var frames: Array[Basis] = []
var tangents := PackedVector3Array()
var widths := PackedFloat32Array()
var curve_length := 0.0
var checkpoint_count := 16
var minimap_tex: ImageTexture

const SAMPLE_SPACING := 2.0

func build(p_def: TrackDef) -> Dictionary:
	def = p_def
	root = Node3D.new()
	root.name = "Track_%s" % def.id
	var curve := def.curve()
	curve_length = curve.get_baked_length()
	var n := maxi(int(curve_length / SAMPLE_SPACING), 64)
	samples = PackedVector3Array()
	tangents = PackedVector3Array()
	widths = PackedFloat32Array()
	for i in n:
		var t := float(i) / float(n)
		var pos := curve.sample_baked(t * curve_length, true)
		samples.append(pos)
		var ahead := curve.sample_baked(fmod(t * curve_length + 3.0, curve_length), true)
		var behind := curve.sample_baked(fmod(t * curve_length - 3.0 + curve_length, curve_length), true)
		tangents.append((ahead - behind).normalized())
		widths.append(def.base_width * 0.5 * (1.0 + def.width_var / maxf(def.base_width, 1.0) * sin(TAU * t * 3.0)))
	var sm_w := PackedFloat32Array()
	sm_w.resize(widths.size())
	for wi in widths.size():
		var acc3 := 0.0
		for w3 in range(-5, 6):
			acc3 += widths[MathX.wrap_index(wi + w3, widths.size())]
		sm_w[wi] = acc3 / 11.0
	widths = sm_w
	frames = MathX.parallel_transport_frames(samples)
	for fi in frames.size():
		if frames[fi].determinant() < 0.0:
			var fw := frames[fi].z.normalized()
			var rr := Vector3.UP.cross(fw).normalized()
			var uu := fw.cross(rr).normalized()
			frames[fi] = Basis(rr, uu, fw)
	if def.closed and frames.size() > 8:
		for i in range(frames.size() - 6, frames.size()):
			var a: Basis = frames[i]
			if a.determinant() < 0.0:
				var fwd: Vector3 = a.z.normalized()
				var right: Vector3 = Vector3.UP.cross(fwd).normalized()
				var up: Vector3 = fwd.cross(right).normalized()
				frames[i] = Basis(right, up, fwd)
	checkpoint_count = def.checkpoint_count
	var out := {
		"root": root, "samples": samples, "frames": frames, "tangents": tangents,
		"widths": widths, "length": curve_length,
		"grid": _build_start_grid(), "checkpoints": _checkpoint_positions(),
		"gates": _build_item_gates(), "recovery_points": _build_recovery_points(),
		"minimap": _build_minimap(), "branches": _build_shortcuts(),
		"start_transform": _grid_transform(0)
	}
	_build_road_mesh()
	_build_edges_and_rails()
	_build_start_markings()
	_build_guidance()
	_build_curbs()
	_build_edge_lines()
	_build_catcher_floor()
	if OS.has_environment("TT_ROAD_DEBUG"):
		var n2 := samples.size()
		var bad_quads := 0
		for qi in n2:
			var qj := (qi + 1) % n2
			var ri := frames[qi].x
			var rj := frames[qj].x
			var li2 := samples[qi] - ri * widths[qi]
			var ri2 := samples[qi] + ri * widths[qi]
			var lj2 := samples[qj] - rj * widths[qj]
			var rj2 := samples[qj] + rj * widths[qj]
			var n1 := (ri2 - li2).cross(lj2 - li2)
			var n2b := (rj2 - ri2).cross(lj2 - ri2)
			if n1.dot(frames[qi].y) < 0.0 or n2b.dot(frames[qi].y) < 0.0:
				bad_quads += 1
		print("[roadgeo] %s total_inverted=%d" % [def.id, bad_quads])
		if OS.has_environment("TT_QUAD_DEBUG"):
			for qi2 in range(0, 6):
				var qj2 := (qi2 + 1) % n2
				var fri: Vector3 = frames[qi2].x
				var frj: Vector3 = frames[qj2].x
				var li3: Vector3 = samples[qi2] - fri * widths[qi2]
				var ri3: Vector3 = samples[qi2] + fri * widths[qi2]
				var lj3: Vector3 = samples[qj2] - frj * widths[qj2]
				var rj3: Vector3 = samples[qj2] + frj * widths[qj2]
				var a1 := (ri3 - li3).cross(lj3 - li3).length() * 0.5
				var a2 := (rj3 - ri3).cross(lj3 - ri3).length() * 0.5
				print("[quad] i=%d area1=%.3f area2=%.3f right_i=%s tan_i=%s" % [qi2, a1, a2, str(fri.snapped(Vector3.ONE * 0.01)), str(tangents[qi2].snapped(Vector3.ONE * 0.01))])
	if OS.has_environment("TT_ROAD_DEBUG") and root.is_inside_tree():
		var space3: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state
		var n2: int = samples.size()
		for probe_i2 in [0, 1, 2, n2 - 3, n2 - 2, n2 - 1, n2 / 2]:
			var pidx := MathX.wrap_index(probe_i2, n2)
			var from: Vector3 = samples[pidx] + Vector3.UP * 2.0
			var q := PhysicsRayQueryParameters3D.create(from, from - Vector3.UP * 6.0, GameConfig.PHYSICS_LAYER_WORLD)
			var hit: Dictionary = space3.intersect_ray(q)
			print("[roaddbg] idx=%d hit=%s" % [pidx, str(not hit.is_empty())])
	for pad in def.boost_pads:
		_build_boost_pad(float(pad["t"]))
	for r in def.ramps:
		_build_ramp(float(r["t"]))
	for tu in def.tunnels:
		_build_tunnel(float(tu["t"]), float(tu["len"]))
	for rz in def.water_zones:
		_build_water_zone(float(rz["t"]), float(rz["len"]))
	for rail in def.rails:
		_build_rail(float(rail["t"]), float(rail["len"]))
	for wd in def.wall_drives:
		_build_wall_drive(float(wd["t"]), float(wd["len"]))
	if spawn_hazards:
		for hz in def.hazards:
			var actor := HazardActor.new()
			actor.configure(hz, self)
			root.add_child(actor)
	EnvironmentKits.populate(def, root, self)
	return out

func frame_at(idx: int) -> Transform3D:
	var i := MathX.wrap_index(idx, samples.size())
	return Transform3D(frames[i], samples[i])

func idx_from_t(t_norm: float) -> int:
	return MathX.wrap_index(int(t_norm * float(samples.size())), samples.size())

func position_at_t(t_norm: float) -> Vector3:
	return samples[MathX.wrap_index(idx_from_t(t_norm), samples.size())]

func _surface_for_index(i: int) -> String:
	return def.sample_surface_at(float(i) / float(samples.size()))

func _build_catcher_floor() -> void:
	var min_y := samples[0].y
	var max_x := samples[0].x
	var min_x := samples[0].x
	var max_z := samples[0].z
	var min_z := samples[0].z
	for smp in samples:
		min_y = minf(min_y, smp.y)
		max_x = maxf(max_x, smp.x)
		min_x = minf(min_x, smp.x)
		max_z = maxf(max_z, smp.z)
		min_z = minf(min_z, smp.z)
	var floor_body := StaticBody3D.new()
	floor_body.name = "CatcherFloor"
	floor_body.collision_layer = GameConfig.PHYSICS_LAYER_WORLD
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(max_x - min_x + 220.0, 1.0, max_z - min_z + 220.0)
	cs.shape = box
	floor_body.add_child(cs)
	floor_body.position = Vector3((max_x + min_x) * 0.5, min_y - 26.0, (max_z + min_z) * 0.5)
	root.add_child(floor_body)

static func tri(st: SurfaceTool, c: Color, n: Vector3, uv: Vector2, pos: Vector3) -> void:
	st.set_color(c)
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(pos)

func _build_road_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mats_by_surface: Dictionary = {}
	var body_mat := StandardMaterial3D.new()
	body_mat.vertex_color_use_as_albedo = true
	body_mat.roughness = 0.85
	var noise_tex := _generate_road_noise()
	body_mat.albedo_texture = noise_tex
	body_mat.detail_enabled = true
	body_mat.roughness_texture = noise_tex
	body_mat.uv1_scale = Vector3(8, 40, 1)
	var seg_colors := {
		"road": Color(0.23, 0.24, 0.27), "hi_grip": Color(0.25, 0.27, 0.33),
		"dirt": Color(0.45, 0.35, 0.24), "sand": Color(0.78, 0.66, 0.44),
		"ice": Color(0.75, 0.86, 0.95), "snow": Color(0.88, 0.91, 0.95),
		"metal": Color(0.45, 0.48, 0.53), "shallow_water": Color(0.3, 0.55, 0.65),
		"boost_surface": Color(0.15, 0.45, 0.5), "magnetic_wall": Color(0.3, 0.4, 0.55)
	}
	var n := samples.size()
	var banks := PackedFloat32Array()
	banks.resize(n)
	for i in n:
		banks[i] = clampf(_curvature_at(i) * 30.0, -1.0, 1.0)
	var sm := PackedFloat32Array()
	sm.resize(n)
	for i in n:
		var acc2 := 0.0
		for w in range(-4, 5):
			acc2 += banks[MathX.wrap_index(i + w, n)]
		sm[i] = acc2 / 9.0
	for i in n:
		var j := (i + 1) % n
		var right_i := frames[i].x
		var right_j := frames[j].x
		var half_i := widths[i]
		var half_j := widths[j]
		var bank_i := def.banking * sm[i]
		var bank_j := def.banking * sm[j]
		var li := samples[i] - right_i.rotated(frames[i].z, bank_i) * half_i
		var ri := samples[i] + right_i.rotated(frames[i].z, bank_i) * half_i
		var lj := samples[j] - right_j.rotated(frames[j].z, bank_j) * half_j
		var rj := samples[j] + right_j.rotated(frames[j].z, bank_j) * half_j
		var surf: Color = seg_colors.get(_surface_for_index(i), seg_colors["road"])
		var col_i: Color = surf.lightened(0.06 if i % 12 < 6 else 0.0)
		var col_j: Color = seg_colors.get(_surface_for_index(j), seg_colors["road"]).lightened(0.06 if j % 12 < 6 else 0.0)
		tri(st, col_i, frames[i].y, Vector2(0, float(i) * 0.25), li)
		tri(st, col_i, frames[i].y, Vector2(1, float(i) * 0.25), ri)
		tri(st, col_j, frames[j].y, Vector2(0, float(j) * 0.25), lj)

		tri(st, col_i, frames[i].y, Vector2(1, float(i) * 0.25), ri)
		tri(st, col_j, frames[j].y, Vector2(1, float(j) * 0.25), rj)
		tri(st, col_j, frames[j].y, Vector2(0, float(j) * 0.25), lj)
	var mesh := st.commit()
	if OS.has_environment("TT_QUAD_DEBUG"):
		var shape_faces := PackedVector3Array()
		for arr in mesh.surface_get_arrays(0):
			pass
		var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		print("[shape] road verts=%d tris=%d expected=%d" % [verts.size(), verts.size() / 3, n * 2])
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = body_mat
	root.add_child(mi)
	var static_body := StaticBody3D.new()
	static_body.name = "RoadCollider"
	static_body.collision_layer = GameConfig.PHYSICS_LAYER_WORLD
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	var arrays := mesh.surface_get_arrays(0)
	concave.set_faces(arrays[Mesh.ARRAY_VERTEX])
	concave.backface_collision = false
	shape.shape = concave
	static_body.add_child(shape)
	root.add_child(static_body)

func _generate_road_noise() -> ImageTexture:
	var img := Image.create(64, 256, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for y in 256:
		for x in 64:
			var v := rng.randf_range(0.82, 1.0)
			var crack := 1.0
			if rng.randf() > 0.96:
				crack = 0.75
			img.set_pixel(x, y, Color(crack * v, crack * v, crack * v * 1.02, 1.0))
	return ImageTexture.create_from_image(img)

func _curvature_at(i: int) -> float:
	var a := tangents[MathX.wrap_index(i - 2, samples.size())]
	var b := tangents[MathX.wrap_index(i + 2, samples.size())]
	return a.angle_to(b) * signf(a.cross(b).dot(frames[i].y))

func _build_start_grid() -> Array:
	var grid: Array = []
	for slot in GameConfig.MAX_RACERS:
		var row := slot / 2
		var col := slot % 2
		var back_meters := 7.0 + float(row) * 5.5
		var idx := MathX.wrap_index(-int(back_meters / SAMPLE_SPACING), samples.size())
		var tf := Transform3D(frames[idx], samples[idx])
		var lateral := (2.2 if col == 0 else -2.2)
		tf.origin += tf.basis.x * lateral
		grid.append(tf)
	return grid

func _grid_transform(slot: int) -> Transform3D:
	return _build_start_grid()[slot % GameConfig.MAX_RACERS]

func _checkpoint_positions() -> Array:
	var cps: Array = []
	for c in checkpoint_count:
		var idx := int(float(c) / float(checkpoint_count) * float(samples.size()))
		cps.append({"idx": MathX.wrap_index(idx, samples.size()), "transform": Transform3D(frames[MathX.wrap_index(idx, samples.size())], samples[MathX.wrap_index(idx, samples.size())])})
	return cps

func _build_recovery_points() -> Array:
	var pts: Array = []
	var sectors := 3
	for s in sectors:
		for k in 3:
			var t := (float(s) + float(k) / 3.0) / float(sectors)
			var idx := MathX.wrap_index(int(t * float(samples.size())), samples.size())
			pts.append(Transform3D(frames[idx], samples[idx] + frames[idx].y * 0.5))
	return pts

func _build_item_gates() -> Array:
	var gates: Array = []
	for g in def.gate_count:
		var t := float(g) / float(def.gate_count) + 0.03
		var idx := MathX.wrap_index(int(t * float(samples.size())), samples.size())
		var area := Area3D.new()
		area.name = "Gate%d" % g
		area.collision_layer = GameConfig.PHYSICS_LAYER_ITEM
		area.monitoring = true
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(widths[idx] * 1.6, 3.0, 1.2)
		cs.shape = box
		area.add_child(cs)
		area.position = samples[idx]
		var basis := Basis(frames[idx])
		basis = basis.scaled(Vector3(1, 1, 1))
		area.transform = Transform3D(basis, area.position)
		var visual := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(widths[idx] * 1.5, 2.6)
		visual.mesh = q
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#59d6ff", 0.5)
		mat.emission_enabled = true
		mat.emission = Color("#59d6ff")
		mat.emission_energy_multiplier = 1.2
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		visual.mesh.surface_get_material(0)
		visual.material_override = mat
		visual.rotation_degrees = Vector3(-90, 0, 0)
		visual.position = Vector3(0, 1.5, 0)
		area.add_child(visual)
		area.set_meta("gate_active", true)
		area.set_meta("gate_respawn", 0.0)
		root.add_child(area)
		gates.append(area)
	return gates

func _build_start_markings() -> void:
	var right := frames[0].x
	var up := frames[0].y
	var fwd := frames[0].z
	var checker := StandardMaterial3D.new()
	checker.albedo_color = Color(0.92, 0.92, 0.95)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.09, 0.11)
	var cells := 16
	var cw := widths[0] * 2.0 / float(cells)
	for c in cells:
		for r in 1:
			var mi := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(cw, 0.9)
			mi.mesh = plane
			mi.material_override = checker if (c + r) % 2 == 0 else dark
			var off := -widths[0] + cw * (float(c) + 0.5)
			mi.position = samples[0] + right * off + up * 0.06 - fwd * (0.5 + r * 0.9)
			mi.transform.basis = Basis(frames[0])
			mi.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
			root.add_child(mi)
	var pm := BoxMesh.new()
	pm.size = Vector3(0.4, 4.6, 0.4)
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.75, 0.75, 0.8)
	pm.material = post_mat
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		post.mesh = pm
		post.position = samples[0] + right * side * (widths[0] + 0.7) + up * 2.3
		root.add_child(post)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(widths[0] * 2.0 + 1.2, 1.1, 0.35)
	beam.mesh = bm
	var banner := StandardMaterial3D.new()
	banner.albedo_color = Color("#12182a")
	banner.emission_enabled = true
	banner.emission = Color("#ffb454")
	banner.emission_energy_multiplier = 0.6
	beam.material_override = banner
	beam.position = samples[0] + up * 5.0
	root.add_child(beam)

func _build_guidance() -> void:
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.albedo_color = Color("#ffd166")
	arrow_mat.emission_enabled = true
	arrow_mat.emission = Color("#ffb454")
	arrow_mat.emission_energy_multiplier = 0.8
	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = Color(0.9, 0.9, 0.93)
	var n := samples.size()
	for i in range(0, n, 10):
		var up := frames[i].y
		if i % 30 == 0 and i < n / 4:
			var mi := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(1.6, 0.06, 2.6)
			mi.mesh = prism
			mi.material_override = arrow_mat
			mi.position = samples[i] + up * 0.07
			mi.transform.basis = Basis(frames[i])
			root.add_child(mi)
		elif i % 30 == 15:
			var dm := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(0.35, 2.0)
			dm.mesh = plane
			dm.material_override = dash_mat
			dm.position = samples[i] + up * 0.06
			dm.transform.basis = Basis(frames[i])
			dm.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
			root.add_child(dm)

func _build_edge_lines() -> void:
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.95, 0.95, 0.97)
	line_mat.emission_enabled = true
	line_mat.emission = Color(0.55, 0.55, 0.6)
	line_mat.emission_energy_multiplier = 0.35
	var n := samples.size()
	for side in [-1.0, 1.0]:
		for k in range(0, n, 4):
			var i1 := MathX.wrap_index(k + 4, n)
			var fr_k := Vector3.UP.cross(tangents[k]).normalized()
			var fr_m := Vector3.UP.cross(tangents[i1]).normalized()
			if fr_k.length_squared() < 0.5:
				fr_k = frames[k].x
			if fr_m.length_squared() < 0.5:
				fr_m = frames[i1].x
			var a: Vector3 = samples[k] + fr_k * side * (widths[k] - 0.45)
			var b: Vector3 = samples[i1] + fr_m * side * (widths[i1] - 0.45)
			var mid: Vector3 = (a + b) * 0.5 + frames[k].y * 0.05
			var len_m: float = a.distance_to(b) + 0.2
			var strip := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.16, 0.02, len_m)
			strip.mesh = box
			strip.material_override = line_mat
			strip.position = mid
			var dir: Vector3 = (b - a).normalized()
			if dir.length_squared() > 0.001:
				strip.transform.basis = Basis(Vector3.UP, atan2(-dir.x, -dir.z))
			root.add_child(strip)

func _build_curbs() -> void:
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.25, 0.2)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.9, 0.9, 0.92)
	var n := samples.size()
	for side in [-1.0, 1.0]:
		for k in range(0, n, 4):
			var i1 := MathX.wrap_index(k + 4, n)
			var mat := red if (k / 4) % 2 == 0 else white
			var fr_k := Vector3.UP.cross(tangents[k]).normalized()
			var fr_m := Vector3.UP.cross(tangents[i1]).normalized()
			if fr_k.length_squared() < 0.5:
				fr_k = frames[k].x
			if fr_m.length_squared() < 0.5:
				fr_m = frames[i1].x
			var a: Vector3 = samples[k] + fr_k * side * widths[k]
			var b: Vector3 = samples[i1] + fr_m * side * widths[i1]
			var mid: Vector3 = (a + b) * 0.5 + frames[k].y * 0.04
			var len_m: float = a.distance_to(b) + 0.4
			var curb := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.0, 0.09, len_m)
			curb.mesh = box
			curb.material_override = mat
			curb.position = mid
			var dir: Vector3 = (b - a).normalized()
			if dir.length_squared() > 0.001:
				curb.transform.basis = Basis(Vector3.UP, atan2(-dir.x, -dir.z))
			root.add_child(curb)

func _build_boost_pad(t: float) -> void:
	var idx := idx_from_t(t)
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(4.0, 7.0)
	mi.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffb454")
	mat.emission_enabled = true
	mat.emission = Color("#ffb454")
	mat.emission_energy_multiplier = 1.4
	mi.material_override = mat
	mi.position = samples[idx] + frames[idx].y * 0.05
	mi.transform.basis = Basis(frames[idx])
	mi.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
	root.add_child(mi)
	var area := Area3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 2.0, 7.0)
	cs.shape = box
	area.add_child(cs)
	area.position = samples[idx] + frames[idx].y
	area.transform.basis = Basis(frames[idx])
	area.set_meta("boost_pad", true)
	area.collision_layer = GameConfig.PHYSICS_LAYER_ITEM
	root.add_child(area)

func _build_ramp(t: float) -> void:
	var idx := idx_from_t(t)
	var ramp := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(5.0, 1.6, 6.0)
	ramp.mesh = prism
	ramp.material_override = _theme_mat(Color(0.5, 0.5, 0.55))
	ramp.transform.basis = Basis(frames[idx])
	ramp.position = samples[idx]
	ramp.rotate_object_local(Vector3.UP, PI)
	root.add_child(ramp)
	var body := StaticBody3D.new()
	body.name = "RampBody_%d" % int(t * 100.0)
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	var prism_mesh := prism as PrismMesh
	shape.points = PackedVector3Array([
		Vector3(-2.5, 0, 3), Vector3(2.5, 0, 3), Vector3(0, 1.6, -3),
		Vector3(-2.5, 0, -3), Vector3(2.5, 0, -3)
	])
	cs.shape = shape
	body.add_child(cs)
	body.transform = ramp.transform
	body.rotate_object_local(Vector3.UP, PI)
	root.add_child(body)

func _build_tunnel(t: float, len_t: float) -> void:
	var count := maxi(int(len_t * float(samples.size()) / 3.0), 4)
	for k in count:
		var idx := MathX.wrap_index(idx_from_t(t) + k * 3, samples.size())
		var arch := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = widths[idx] * 0.62
		torus.outer_radius = widths[idx] * 0.72
		torus.rings = 8
		arch.mesh = torus
		arch.rotation_degrees.x = 90
		arch.material_override = _theme_mat(Color(0.42, 0.38, 0.36))
		arch.position = samples[idx] + frames[idx].y * 0.4
		var tdir := samples[MathX.wrap_index(idx + 1, samples.size())] - samples[idx]
		if tdir.length_squared() > 0.001:
			var tflat := MathX.flatten_dir(tdir).normalized()
			arch.transform.basis = Basis(Vector3.UP, atan2(-tflat.x, -tflat.z))
		root.add_child(arch)

func _build_water_zone(t: float, len_t: float) -> void:
	var idx_mid := idx_from_t(t + len_t * 0.5)
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(widths[idx_mid] * 2.2, maxf(len_t * curve_length, 8.0))
	plane.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.5, 0.7, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.15
	mat.metallic = 0.3
	plane.material_override = mat
	plane.position = samples[idx_mid] + frames[idx_mid].y * (-0.25)
	plane.transform.basis = Basis(frames[idx_mid])
	plane.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
	root.add_child(plane)

func _build_rail(t: float, len_t: float) -> void:
	var count := maxi(int(len_t * float(samples.size())), 6)
	var rail_node := RailSection.new()
	rail_node.samples_start = idx_from_t(t)
	rail_node.samples_count = count
	var pts := PackedVector3Array()
	for k in count:
		var idx := MathX.wrap_index(rail_node.samples_start + k, samples.size())
		pts.append(samples[idx] + frames[idx].y * 0.55)
	rail_node.points = pts
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINE_STRIP)
	for p in pts:
		st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _emissive_mat(Color("#ffd166"))
	root.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.18
	capsule.height = len_t * curve_length
	cs.shape = capsule
	body.add_child(cs)
	var mid := pts[pts.size() / 2]
	body.global_position = mid
	var dir := (pts[pts.size() - 1] - pts[0]).normalized()
	if dir.length_squared() > 0.001:
		var flat := MathX.flatten_dir(dir).normalized()
		body.global_transform = Transform3D(Basis(Vector3.UP, atan2(-flat.x, -flat.z)), mid)
	body.collision_layer = GameConfig.PHYSICS_LAYER_WORLD
	root.add_child(body)
	root.set_meta("rail_section", rail_node)

func _build_wall_drive(t: float, len_t: float) -> void:
	var count := maxi(int(len_t * float(samples.size()) / 2.0), 4)
	for k in count:
		var idx := MathX.wrap_index(idx_from_t(t) + k * 2, samples.size())
		var wall := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.6, 3.2, SAMPLE_SPACING * 2.4)
		wall.mesh = bm
		wall.material_override = _emissive_mat(Color("#59a6ff"))
		wall.transform.basis = Basis(frames[idx])
		wall.position = samples[idx] + frames[idx].x * (widths[idx] + 0.4) + frames[idx].y * 1.4
		root.add_child(wall)

func _build_shortcuts() -> Array:
	var branches: Array = []
	for sc in def.shortcuts:
		var entry_idx := idx_from_t(float(sc["entry_t"]))
		var exit_idx := idx_from_t(float(sc["exit_t"]))
		var span := (exit_idx - entry_idx + samples.size()) % samples.size()
		if span < 8 or span > samples.size() / 2:
			continue
		var branch_pts := PackedVector3Array()
		var steps := maxi(span / 2, 6)
		var entry_right := frames[entry_idx].x
		for k in steps + 1:
			var f := float(k) / float(steps)
			var main_idx := MathX.wrap_index(entry_idx + int(f * float(span)), samples.size())
			var lateral := entry_right * (widths[entry_idx] + 5.0) * sin(PI * f)
			branch_pts.append(samples[main_idx] + lateral + Vector3.UP * (0.2 if f > 0.1 and f < 0.9 else 0.0))
		var branch_frames := MathX.parallel_transport_frames(branch_pts)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bw := 3.0
		for k in steps:
			var l0 := branch_pts[k] - branch_frames[k].x * bw
			var r0 := branch_pts[k] + branch_frames[k].x * bw
			var l1 := branch_pts[k + 1] - branch_frames[k + 1].x * bw
			var r1 := branch_pts[k + 1] + branch_frames[k + 1].x * bw
			st.set_color(Color(0.5, 0.42, 0.28))
			st.set_normal(branch_frames[k].y)
			st.add_vertex(l0)
			st.add_vertex(l1)
			st.add_vertex(r0)
			st.add_vertex(r0)
			st.add_vertex(l1)
			st.add_vertex(r1)
		var mi := MeshInstance3D.new()
		var mesh := st.commit()
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.9
		mi.material_override = mat
		root.add_child(mi)
		var sb := StaticBody3D.new()
		sb.name = "ShortcutStrip_%d" % branches.size()
		sb.collision_layer = GameConfig.PHYSICS_LAYER_WORLD
		var cs := CollisionShape3D.new()
		var concave := ConcavePolygonShape3D.new()
		concave.set_faces(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
		concave.backface_collision = true
		cs.shape = concave
		sb.add_child(cs)
		root.add_child(sb)
		branches.append({"entry_idx": entry_idx, "exit_idx": exit_idx, "risk": str(sc.get("risk", ""))})
	return branches

func _build_edge_walls() -> void:
	for side in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := samples.size()
		for i in n:
			var j := (i + 1) % n
			var edge_i: Vector3 = samples[i] + frames[i].x * side * (widths[i] + 0.4)
			var edge_j: Vector3 = samples[j] + frames[j].x * side * (widths[j] + 0.4)
			var bi_l: Vector3 = edge_i - frames[i].y * 6.0
			var ti_l: Vector3 = edge_i + frames[i].y * 3.4
			var bi_j: Vector3 = edge_j - frames[j].y * 6.0
			var ti_j: Vector3 = edge_j + frames[j].y * 3.4
			if side > 0.0:
				st.add_vertex(bi_l)
				st.add_vertex(bi_j)
				st.add_vertex(ti_l)
				st.add_vertex(bi_j)
				st.add_vertex(ti_j)
				st.add_vertex(ti_l)
			else:
				st.add_vertex(bi_l)
				st.add_vertex(ti_l)
				st.add_vertex(bi_j)
				st.add_vertex(bi_j)
				st.add_vertex(ti_l)
				st.add_vertex(ti_j)
		var mesh := st.commit()
		var sb := StaticBody3D.new()
		sb.name = "Wall_%s" % ("R" if side > 0.0 else "L")
		sb.collision_layer = GameConfig.PHYSICS_LAYER_WORLD
		var cs := CollisionShape3D.new()
		var concave := ConcavePolygonShape3D.new()
		concave.set_faces(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
		concave.backface_collision = true
		cs.shape = concave
		sb.add_child(cs)
		root.add_child(sb)
		if OS.has_environment("TT_WALL_DEBUG"):
			var faces: PackedVector3Array = concave.get_faces()
			var bad := 0
			for fi in range(0, faces.size(), 3):
				var fp := faces[fi]
				var nearest := _nearest_sample_global(fp)
				var lateral := absf((fp - samples[nearest]).dot(Vector3.UP.cross(tangents[nearest]).normalized()))
				if lateral < 3.0:
					bad += 1
			print("[walldbg] %s bad_faces=%d" % [sb.name, bad])

func _nearest_sample_global(p: Vector3) -> int:
	var best := 0
	var bd := INF
	for i in samples.size():
		var dd := samples[i].distance_squared_to(p)
		if dd < bd:
			bd = dd
			best = i
	return best

func _build_edges_and_rails() -> void:
	_build_edge_walls()
	var post_every := 14
	var mm_post := MultiMesh.new()
	mm_post.transform_format = MultiMesh.TRANSFORM_3D
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.22, 0.9, 0.22)
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.85, 0.82, 0.75)
	post_mesh.material = post_mat
	mm_post.mesh = post_mesh
	var post_positions: Array[Transform3D] = []
	var barrier_mat := StandardMaterial3D.new()
	barrier_mat.albedo_color = Color(0.9, 0.3, 0.25)
	barrier_mat.emission_enabled = false
	var mm_barrier := MultiMesh.new()
	mm_barrier.transform_format = MultiMesh.TRANSFORM_3D
	var barrier_mesh := BoxMesh.new()
	barrier_mesh.size = Vector3(0.16, 0.16, SAMPLE_SPACING * 12.0)
	barrier_mesh.material = barrier_mat
	mm_barrier.mesh = barrier_mesh
	var barrier_positions: Array[Transform3D] = []
	for i in range(0, samples.size(), post_every):
		var idx := i
		var side_sign := 1.0 if int(idx / post_every) % 2 == 0 else -1.0
		var pos := samples[idx] + frames[idx].x * side_sign * (widths[idx] + 0.5) + frames[idx].y * 0.45
		post_positions.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE), pos))
		if idx % (post_every * 4) == 0:
			barrier_positions.append(Transform3D(Basis(frames[idx]), samples[idx] + frames[idx].x * side_sign * (widths[idx] + 0.5)))
	mm_post.instance_count = post_positions.size()
	for i in post_positions.size():
		mm_post.set_instance_transform(i, post_positions[i])
	mm_barrier.instance_count = barrier_positions.size()
	for i in barrier_positions.size():
		mm_barrier.set_instance_transform(i, barrier_positions[i])
	var pmi := MultiMeshInstance3D.new()
	pmi.multimesh = mm_post
	root.add_child(pmi)
	var bmi := MultiMeshInstance3D.new()
	bmi.multimesh = mm_barrier
	root.add_child(bmi)

func _theme_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m

func _emissive_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.3
	return m

func _build_minimap() -> ImageTexture:
	var size := def.minimap_size
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.04, 0.05, 0.09, 0.0))
	var min_v := Vector2(INF, INF)
	var max_v := Vector2(-INF, -INF)
	for s in samples:
		min_v = Vector2(minf(min_v.x, s.x), minf(min_v.y, s.z))
		max_v = Vector2(maxf(max_v.x, s.x), maxf(max_v.y, s.z))
	var span := maxf(max_v.x - min_v.x, max_v.y - min_v.y)
	var margin := 14.0
	var scale_f := (float(size.x) - margin * 2.0) / maxf(span, 1.0)
	root.set_meta("minimap_xform", {"min": min_v, "scale": scale_f, "margin": margin})
	var prev_px := Vector2.ZERO
	for i in samples.size():
		var s := samples[i]
		var px := Vector2((s.x - min_v.x) * scale_f + margin, (s.z - min_v.y) * scale_f + margin)
		if i > 0:
			for w in [-1, 0, 1]:
				for h in [-1, 0, 1]:
					img_line(img, prev_px + Vector2(w, h), px + Vector2(w, h), Color(0.5, 0.53, 0.62))
			img_line(img, prev_px, px, Color(0.93, 0.95, 1.0))
		prev_px = px
	img.fill_rect(Rect2i(Vector2i(prev_px) - Vector2i(3, 3), Vector2i(7, 7)), Color("#ffb454"))
	minimap_tex = ImageTexture.create_from_image(img)
	return minimap_tex

static func img_line(img: Image, a: Vector2, b: Vector2, color: Color) -> void:
	var steps := int(a.distance_to(b)) + 1
	for i in steps:
		var p := a.lerp(b, float(i) / float(steps))
		var xi := int(p.x)
		var yi := int(p.y)
		if xi >= 0 and yi >= 0 and xi < img.get_width() and yi < img.get_height():
			img.set_pixel(xi, yi, color)

class RailSection:
	var samples_start := 0
	var samples_count := 0
	var points := PackedVector3Array()

	func sample_position(f: float) -> Vector3:
		var i := clampi(int(f * float(points.size() - 1)), 0, points.size() - 1)
		return points[i]
