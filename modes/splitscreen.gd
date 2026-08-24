class_name Splitscreen
extends RefCounted

static func build(race: RaceScene, local_karts: Array) -> void:
	var root := race.get_viewport()
	var world := (root as Viewport).find_world_3d()
	var count := local_karts.size()
	var layout_root := Control.new()
	layout_root.name = "SplitRoot"
	layout_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	race.add_child(layout_root)
	var containers: Array = []
	match count:
		2:
			var vertical := bool(SettingsManager.settings["video"].get("split_vertical", true))
			var top := _make_container(layout_root, Rect2(0, 0, 1.0, 0.5)) if not vertical else _make_container(layout_root, Rect2(0, 0, 0.5, 1.0))
			var bottom := _make_container(layout_root, Rect2(0, 0.5, 1.0, 0.5)) if not vertical else _make_container(layout_root, Rect2(0.5, 0, 0.5, 1.0))
			containers.append(top)
			containers.append(bottom)
		3:
			containers.append(_make_container(layout_root, Rect2(0, 0, 0.5, 0.5)))
			containers.append(_make_container(layout_root, Rect2(0.5, 0, 0.5, 0.5)))
			containers.append(_make_container(layout_root, Rect2(0, 0.5, 1.0, 0.5)))
		4:
			for r in 2:
				for c in 2:
					containers.append(_make_container(layout_root, Rect2(c * 0.5, r * 0.5, 0.5, 0.5)))
		_:
			containers.append(_make_container(layout_root, Rect2(0, 0, 1.0, 1.0)))
	for i in mini(containers.size(), local_karts.size()):
		var vc: SubViewportContainer = containers[i]
		var sv: SubViewport = vc.get_child(0)
		sv.world_3d = world
		var cam := ChaseCamera.new()
		sv.add_child(cam)
		cam.set_target(local_karts[i])
		cam.make_current()
		cam.fov_base = float(SettingsManager.get_value("video", "fov_base")) + 6.0
		race.cameras.append(cam)
		var hud := HUDBuilder.build(local_karts[i], race.race_manager, race)
		sv.add_child(hud)
		race.huds.append(hud)

static func _make_container(parent: Control, rect_norm: Rect2) -> SubViewportContainer:
	var vc := SubViewportContainer.new()
	vc.stretch = true
	vc.anchor_left = rect_norm.position.x
	vc.anchor_top = rect_norm.position.y
	vc.anchor_right = rect_norm.position.x + rect_norm.size.x
	vc.anchor_bottom = rect_norm.position.y + rect_norm.size.y
	var sv := SubViewport.new()
	sv.handle_input_locally = false
	vc.add_child(sv)
	parent.add_child(vc)
	return vc
