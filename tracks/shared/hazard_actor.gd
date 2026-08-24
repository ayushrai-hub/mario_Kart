class_name HazardActor
extends Node3D

var kind := "cross"
var period := 8.0
var telegraph := 1.4
var active_window := 2.0
var timer := 0.0
var state := "idle"
var visual: Node3D
var warn_light: OmniLight3D
var builder: TrackBuilder
var damage := true
var push_force := 0.0

var start_pos := Vector3.ZERO

func configure(hz: Dictionary, p_builder: TrackBuilder) -> void:
	builder = p_builder
	kind = str(hz.get("type", "cross"))
	period = float(hz.get("period", 8.0))
	var t := float(hz.get("t", 0.5))
	var idx := MathX.wrap_index(int(t * float(builder.samples.size())), builder.samples.size())
	start_pos = builder.samples[idx]
	match kind:
		"rockfall", "ice_crack", "tile_collapse", "press_row":
			kind = ["drop", "collapse_mark", "collapse_tiles", "press"][["rockfall", "ice_crack", "tile_collapse", "press_row"].find(kind)]
		"crane_crossing", "transit_train", "parade_float", "cargo_slide":
			kind = "cross"
		"rotor_arm", "telescope_sweep":
			kind = "sweep"
			period = maxf(period, 6.0)
		"wind_wheel", "hay_bale", "turbine_gust", "cross_wind", "dust_gust", "snow_gust", "ion_gust":
			kind = "gust"
			damage = false
			push_force = 9.0
		"gate_shutter", "maintenance_barrier", "cargo_shutter", "vine_gate":
			kind = "barrier"
		"furnace_door", "heat_vent":
			kind = "pulse"
			damage = false
			push_force = 4.0
		"water_release", "energy_pulse", "bumper_row", "conveyor_flip", "ring_rotate", "moving_bridge", "dome_shutter":
			kind = "sweep"
		_:
			kind = "gust"
			damage = false

func _ready() -> void:
	position = start_pos
	timer = randf() * period
	visual = Node3D.new()
	add_child(visual)
	warn_light = OmniLight3D.new()
	warn_light.light_color = Color("#ffb454")
	warn_light.omni_range = 14.0
	warn_light.visible = false
	add_child(warn_light)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3, 2, 3)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.45, 0.35)
	mat.emission_enabled = false
	mi.material_override = mat
	mi.position.y = 2.0
	visual.add_child(mi)

func _process(delta: float) -> void:
	if builder == null:
		return
	timer += delta
	if state == "idle" and timer >= period:
		state = "telegraph"
		timer = 0.0
		warn_light.visible = true
		EventBus.play_sfx("ui_error")
	elif state == "telegraph":
		warn_light.light_energy = 1.5 + sin(timer * (2.0 if not bool(SettingsManager.get_value("video", "flash_reduction")) else 0.7) * TAU) * 1.2
		if timer >= telegraph:
			state = "active"
			timer = 0.0
			warn_light.visible = false
			EventBus.play_sfx("collision")
	elif state == "active":
		_animate_active(delta)
		if timer >= active_window:
			state = "idle"
			timer = -maxf(period - active_window - telegraph, 1.0)
			_reset_visual()

func _animate_active(delta: float) -> void:
	match kind:
		"drop":
			visual.position.y = lerpf(visual.position.y, -1.0, clampf(delta * 10.0, 0.0, 1.0))
		"sweep":
			visual.rotation.y += delta * TAU / active_window
		"cross":
			visual.position.x = sin(TAU * timer / active_window) * 12.0
		"gust":
			pass
		"press":
			visual.scale.y = 1.0 + sin(timer * TAU * 3.0)
		"barrier":
			visual.position.y = lerpf(visual.position.y, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		"pulse":
			visual.scale = Vector3.ONE * (1.0 + sin(timer * TAU * 2.0) * 0.4)
		"collapse_mark", "collapse_tiles":
			visual.position.y -= delta * 4.0

func _reset_visual() -> void:
	visual.position = Vector3.ZERO
	visual.rotation = Vector3.ZERO
	visual.scale = Vector3.ONE

func overlaps_kart(kart_global_pos: Vector3, radius := 4.0) -> bool:
	return state == "active" and global_position.distance_to(kart_global_pos) < radius
