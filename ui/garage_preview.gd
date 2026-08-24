class_name GaragePreview
extends SubViewportContainer

var loadout: Dictionary
var pivot: Node3D
var _dragging := false
var _last_x := 0.0

func _ready() -> void:
	stretch = true
	var sv := SubViewport.new()
	sv.own_world_3d = true
	add_child(sv)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1a2138")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8fa3c7")
	env.ambient_light_energy = 0.9
	world_env.environment = env
	sv.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_energy = 1.2
	sv.add_child(sun)
	pivot = Node3D.new()
	sv.add_child(pivot)
	_build_kart_model(sv)
	var floor_mesh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 4.0
	disc.bottom_radius = 4.5
	disc.height = 0.3
	floor_mesh.mesh = disc
	floor_mesh.position.y = -0.6
	sv.add_child(floor_mesh)
	rebuild()

func _build_kart_model(sv: SubViewport) -> void:
	var kart := KartController.new()
	kart.loadout = loadout
	kart.racer_id = str(loadout.get("racer", "pip"))
	kart.chassis_id = str(loadout.get("chassis", "meridian"))
	pivot.set_meta("kart_stub", kart)

func rebuild() -> void:
	if pivot == null:
		return
	for child in pivot.get_children():
		child.queue_free()
	var kart: KartController = pivot.get_meta("kart_stub")
	kart.loadout = loadout
	kart.racer_id = str(loadout.get("racer", "pip"))
	kart.chassis_id = str(loadout.get("chassis", "meridian"))
	var vis := KartVisual.create(kart)
	pivot.add_child(vis)
	pivot.position = Vector3(0, 0.4, 0)
	pivot.scale = Vector3.ONE * 1.15
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.6, 6.0)
	cam.fov = 45.0
	cam.look_at_from_position(cam.position, Vector3(0, 0.6, 0), Vector3.UP)
	var sv := get_child(0) as SubViewport
	if sv != null:
		for c in sv.get_children():
			if c is Camera3D:
				c.queue_free()
		sv.add_child(cam)
		cam.make_current()

func _process(delta: float) -> void:
	if pivot != null and not _dragging:
		pivot.rotate_y(delta * 0.6)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			_last_x = event.position.x
	elif event is InputEventMouseMotion and _dragging:
		pivot.rotate_y((event.position.x - _last_x) * 0.01)
		_last_x = event.position.x
