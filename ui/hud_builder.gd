class_name HUDBuilder
extends RefCounted

static func build(kart: KartController, rm: RaceManager, race: Node) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var scale_f := float(SettingsManager.get_value("hud", "hud_scale"))
	var safe := float(SettingsManager.get_value("hud", "safe_area"))
	var simplified := bool(SettingsManager.get_value("hud", "simplified_hud"))

	var pos_label := _label(root, "1st", 42 * scale_f, Color("#ffb454"))
	_anchor(pos_label, Vector2(0.03 + safe, 0.02))
	var lap_label := _label(root, "Lap 1/3", 26 * scale_f)
	_anchor(lap_label, Vector2(0.03 + safe, 0.12))
	var time_label := _label(root, "0:00.000", 24 * scale_f)
	_anchor(time_label, Vector2(0.03 + safe, 0.19))
	var best_label := _label(root, "", 18 * scale_f, Color("#9aa3ad"))
	_anchor(best_label, Vector2(0.03 + safe, 0.25))
	var speed_label := _label(root, "0 km/h", 30 * scale_f)
	_anchor(speed_label, Vector2(0.86 - safe, 0.82))
	speed_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var drift_label := _label(root, "", 24 * scale_f, Color("#59d6ff"))
	_anchor(drift_label, Vector2(0.86 - safe, 0.74))
	drift_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	drift_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var wrong_label := _label(root, "! WRONG WAY !", 34 * scale_f, Color("#ff6f61"))
	_anchor(wrong_label, Vector2(0.5, 0.3))
	wrong_label.visible = false

	var slot_panel := PanelContainer.new()
	var slot_style := StyleBoxFlat.new()
	slot_style.bg_color = Color(0.08, 0.1, 0.16, 0.75)
	slot_style.corner_radius_top_left = 10
	slot_style.corner_radius_top_right = 10
	slot_style.corner_radius_bottom_left = 10
	slot_style.corner_radius_bottom_right = 10
	slot_panel.add_theme_stylebox_override("panel", slot_style)
	_anchor(slot_panel, Vector2(0.78 - safe, 0.06))
	root.add_child(slot_panel)
	var slot_box := VBoxContainer.new()
	slot_panel.add_child(slot_box)
	var active_item := _label_in(slot_box, "-", 22 * scale_f)
	var reserve_item := _label_in(slot_box, "-", 15 * scale_f, Color("#9aa3ad"))

	if not simplified and bool(SettingsManager.get_value("hud", "minimap")):
		var map_holder := PanelContainer.new()
		var map_style := StyleBoxFlat.new()
		map_style.bg_color = Color(0.04, 0.05, 0.09, 0.72)
		map_style.corner_radius_top_left = 10
		map_style.corner_radius_top_right = 10
		map_style.corner_radius_bottom_left = 10
		map_style.corner_radius_bottom_right = 10
		map_holder.add_theme_stylebox_override("panel", map_style)
		var map_size := 158.0 * scale_f
		map_holder.anchor_left = 1.0
		map_holder.anchor_right = 1.0
		map_holder.anchor_top = 0.62
		map_holder.anchor_bottom = 0.62
		map_holder.offset_left = -(map_size + 16.0 + safe * 400.0)
		map_holder.offset_right = -12.0
		map_holder.offset_bottom = map_size + 12.0
		root.add_child(map_holder)
		var minimap := TextureRect.new()
		minimap.custom_minimum_size = Vector2(map_size, map_size)
		minimap.texture = race.builder.minimap_tex if race.builder != null else null
		minimap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		minimap.stretch_mode = TextureRect.STRETCH_SCALE
		minimap.modulate.a = 0.9
		map_holder.add_child(minimap)
		var player_dot := ColorRect.new()
		player_dot.color = Color("#ffb454")
		player_dot.custom_minimum_size = Vector2(8, 8)
		player_dot.size = Vector2(8, 8)
		player_dot.z_index = 2
		map_holder.add_child(player_dot)
		layer.set_meta("map_holder", map_holder)
		layer.set_meta("player_dot", player_dot)

	var elim_label := _label(root, "", 22 * scale_f, Color("#ff9f43"))
	_anchor(elim_label, Vector2(0.5, 0.09))
	elim_label.visible = false

	layer.set_meta("labels", {"pos": pos_label, "lap": lap_label, "time": time_label, "best": best_label, "speed": speed_label, "drift": drift_label, "wrong": wrong_label, "active": active_item, "reserve": reserve_item, "elim": elim_label})
	layer.set_meta("kart", kart)
	layer.set_meta("rm", rm)
	layer.set_meta("race_ref", race)
	var ticker := HudTicker.new()
	ticker.layer_ref = layer
	layer.add_child(ticker)
	return layer

static func _label(parent: Control, text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l

static func _label_in(parent: Control, text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

static func _anchor(c: Control, anchor_point: Vector2) -> void:
	c.anchor_left = anchor_point.x
	c.anchor_top = anchor_point.y
	c.anchor_right = anchor_point.x
	c.anchor_bottom = anchor_point.y

class HudTicker:
	extends Node
	var layer_ref: CanvasLayer
	var place_names := ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th", "9th", "10th", "11th", "12th"]

	func _process(_delta: float) -> void:
		if layer_ref == null:
			return
		var labels: Dictionary = layer_ref.get_meta("labels")
		var kart: KartController = layer_ref.get_meta("kart")
		var rm: RaceManager = layer_ref.get_meta("rm")
		var race_ref: RaceScene = layer_ref.get_meta("race_ref") if layer_ref.has_meta("race_ref") else null
		if not is_instance_valid(kart) or not is_instance_valid(rm):
			return
		var place: int = rm.position_of(kart)
		(labels["pos"] as Label).text = place_names[clampi(place - 1, 0, 11)]
		var lap_now: int = int(rm.progress_of(kart)["lap"]) + 1
		(labels["lap"] as Label).text = "Lap %d/%d" % [mini(lap_now, rm.total_laps), rm.total_laps]
		(labels["time"] as Label).text = MathX.format_time(rm.race_time)
		var sys: Node = kart.item_system_ref
		if sys != null:
			(labels["active"] as Label).text = ItemDB.get_item(str(sys.active_item))["name"] if str(sys.active_item) != "" else "-"
			(labels["reserve"] as Label).text = ItemDB.get_item(str(sys.reserve_item))["name"] if str(sys.reserve_item) != "" else "-"
		var units := str(SettingsManager.get_value("hud", "speed_units"))
		var speed_val := MathX.flatten_dir(kart.velocity).length() * 3.6
		if units == "mph":
			(labels["speed"] as Label).text = "%d mph" % int(speed_val / 1.609)
		elif units == "off":
			(labels["speed"] as Label).text = ""
		else:
			(labels["speed"] as Label).text = "%d km/h" % int(speed_val)
		var drift_text := ""
		match kart.drift_tier_reached:
			0: drift_text = ">> SPARK"
			1: drift_text = ">>> SURGE"
			2: drift_text = ">>>> OVERCHARGE"
			-1: drift_text = ""
		(labels["drift"] as Label).text = drift_text
		(labels["wrong"] as Label).visible = kart.is_wrong_way
		if layer_ref.has_meta("player_dot") and race_ref != null and is_instance_valid(race_ref.builder):
			var dot: ColorRect = layer_ref.get_meta("player_dot")
			var holder: PanelContainer = layer_ref.get_meta("map_holder")
			if holder.visible and race_ref.builder.root.has_meta("minimap_xform"):
				var xf: Dictionary = race_ref.builder.root.get_meta("minimap_xform")
				var tex_size := (holder.size - Vector2(24, 24))
				var mn: Vector2 = xf["min"]
				var sc: float = xf["scale"]
				var margin: float = xf["margin"]
				var kpos: Vector3 = kart.global_position
				dot.position = Vector2(
					margin + (kpos.x - mn.x) * sc - 4.0,
					margin + (kpos.z - mn.y) * sc - 4.0).clamp(Vector2.ZERO, tex_size)
		var elim: Label = labels["elim"]
		if rm.elimination_thresholds.size() > 0 and not kart.finish_locked:
			elim.visible = true
			elim.text = "ELIMINATION ZONE %d" % place if place >= rm.karts.size() - rm.clash_eliminate_count else "SAFE"
		else:
			elim.visible = false

static func build_pause_menu(race: RaceScene) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(340, 340)
	box.position -= Vector2(170, 170)
	box.add_theme_constant_override("separation", 12)
	layer.add_child(box)
	var title := Label.new()
	title.text = "Paused"
	title.name = "Title"
	title.add_theme_font_size_override("font_size", 40)
	box.add_child(title)
	var resume := _menu_button("Resume", func(): race.toggle_pause())
	resume.name = "ResumeBtn"
	box.add_child(resume)
	box.add_child(_confirm_button("Restart Race", "Restart this race? Current progress is lost.", func():
		(Engine.get_main_loop() as SceneTree).paused = false
		var p := GameState.pending_race.duplicate()
		p["seed"] = randi()
		MainRouter.launch_race(p)))
	box.add_child(_controls_panel_button())
	box.add_child(_confirm_button("Quit to Main Menu", "Leave the race and return to the main menu?", func():
		MainRouter.exit_race_to("main_menu")))
	if not OS.has_feature("web"):
		box.add_child(_confirm_button("Exit Game", "Close Turbo Trails?", func():
			(Engine.get_main_loop() as SceneTree).quit(0)))
	return layer

static func _confirm_button(text: String, question: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 44)
	b.pressed.connect(func(): DeleteConfirm.confirm(question, action))
	return b

static func _controls_panel_button() -> Button:
	var b := Button.new()
	b.text = "Controls"
	b.custom_minimum_size = Vector2(240, 44)
	b.pressed.connect(func():
		var d := AcceptDialog.new()
		d.title = "Controls"
		d.dialog_text = "Accelerate W/RT · Brake S/LT · Steer A D or stick\nDrift SPACE/RB · Item E/X · Swap Q/Y\nLook back C/LB · Reset R/Back · Horn H · Pause ESC/Start"
		d.ok_button_text = "Close"
		SceneRouter._root.add_child(d)
		d.popup_centered())
	return b

static func build_results(results: Array, _race: Node) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 30
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(520, 480)
	box.position -= Vector2(260, 240)
	box.add_theme_constant_override("separation", 8)
	layer.add_child(box)
	var title := Label.new()
	title.text = "Race Results"
	title.add_theme_font_size_override("font_size", 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for r in results.slice(0, mini(results.size(), 12)):
		var row := Label.new()
		var place_i := int(r["place"])
		var medal_mark: String = ["1.", "2.", "3."][mini(place_i - 1, 2)] if place_i <= 3 else "%d." % place_i
		row.text = "%s %s — %s%s" % [medal_mark, r["name"], ContentRegistry.get_racer(str(r["racer"]))["name"], "  DNF" if bool(r.get("dnf", false)) else ""]
		row.add_theme_font_size_override("font_size", 22)
		if bool(r.get("is_local_player", false)):
			row.add_theme_color_override("font_color", Color("#ffb454"))
		box.add_child(row)
	MainRouter.on_race_completed(results)
	if GameState.is_battle(int(GameState.pending_race.get("mode", 0))):
		pass
	if int(GameState.pending_race.get("mode", 0)) == GameState.Mode.CIRCUIT_TOUR:
		MainRouter.on_tour_race_finished(results)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	buttons.add_child(_menu_button("Restart", func():
		var p := GameState.pending_race.duplicate()
		p["seed"] = randi()
		MainRouter.launch_race(p)))
	if int(GameState.pending_race.get("mode", 0)) == GameState.Mode.CIRCUIT_TOUR:
		buttons.add_child(_menu_button("Next Race", func(): MainRouter.start_tour_race()))
	buttons.add_child(_menu_button("Main Menu", func(): MainRouter.exit_race_to("main_menu")))
	return layer

static func _menu_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 44)
	b.pressed.connect(func():
		AudioManager.play_ui_sfx("ui_confirm")
		cb.call())
	b.mouse_entered.connect(func(): AudioManager.play_ui_sfx("ui_move"))
	return b
