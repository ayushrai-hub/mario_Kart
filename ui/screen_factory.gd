class_name ScreenFactory
extends RefCounted

func build(screen_id: String, params: Dictionary = {}) -> Control:
	match screen_id:
		"title":
			return _title_screen()
		"first_run":
			return _first_run_screen()
		"profile_select":
			return _profile_screen()
		"main_menu":
			return _main_menu()
		"mode_select":
			return _mode_select()
		"track_select":
			return _track_select(params)
		"rules":
			return _rules_screen(params)
		"garage":
			return _garage()
		"loadouts":
			return _loadouts_screen()
		"device_assign":
			return _device_assign(params)
		"lobby":
			return _lobby()
		"records":
			return _records()
		"licences":
			return _licences()
		"achievements":
			return _achievements()
		"settings":
			return _settings()
		"accessibility":
			return _accessibility()
		"credits":
			return _credits()
		_:
			return _main_menu()

func _screen(title: String) -> Dictionary:
	var parts := ThemeBuilder.screen_background(title)
	var root: Control = parts["root"]
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(24, 660)
	back.pressed.connect(func():
		AudioManager.play_ui_sfx("ui_move")
		SceneRouter.back())
	root.add_child(back)
	root.set_meta("content_anchor", Vector2(0.05, 0.16))
	return {"root": root}

func _content(scr: Dictionary, width := 900.0, height := 520.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.05
	panel.anchor_top = 0.15
	panel.anchor_right = 0.95
	panel.anchor_bottom = 0.94
	scr["root"].add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(width - 80, height)
	scroll.add_child(box)
	return box

func _btn(parent: Node, text: String, cb: Callable, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.custom_minimum_size = Vector2(280, 46)
	b.pressed.connect(func():
		AudioManager.play_ui_sfx("ui_confirm")
		cb.call())
	b.mouse_entered.connect(func(): AudioManager.play_ui_sfx("ui_move"))
	parent.add_child(b)
	return b

func _row_label(parent: Node, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 22)
	parent.add_child(l)
	return l

func _title_screen() -> Control:
	var scr := ThemeBuilder.screen_background(GameConfig.GAME_TITLE)
	var root: Control = scr["root"]
	var subtitle := Label.new()
	subtitle.text = "An original arcade kart racer"
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", ThemeBuilder.COL_MUTED)
	subtitle.anchor_left = 0.05
	subtitle.anchor_top = 0.13
	root.add_child(subtitle)
	var box := VBoxContainer.new()
	box.anchor_left = 0.38
	box.anchor_top = 0.35
	box.add_theme_constant_override("separation", 14)
	root.add_child(box)
	if SaveManager.active_profile.is_empty():
		_btn(box, "Begin", func(): SceneRouter.goto("first_run"))
	else:
		_btn(box, "Race!", func(): SceneRouter.goto("main_menu"))
		_btn(box, "Profiles", func(): SceneRouter.goto("profile_select"))
	_btn(box, "Accessibility Setup", func(): SceneRouter.goto("first_run"))
	var ver := Label.new()
	ver.text = "v%s — %s" % [GameConfig.VERSION, GameConfig.ORG_NAME]
	ver.add_theme_font_size_override("font_size", 14)
	ver.anchor_left = 0.8
	ver.anchor_top = 0.95
	ver.add_theme_color_override("font_color", ThemeBuilder.COL_MUTED)
	root.add_child(ver)
	AudioManager.play_music("menu")
	return root

func _first_run_screen() -> Control:
	var scr := _screen("Welcome — Quick Setup")
	var box := _content(scr)
	_row_label(box, "Choose the options that feel right. Everything is changeable later in Settings > Accessibility.")
	var reduced := CheckBox.new()
	reduced.text = "Reduced motion (no camera shake, speed lines or flashing)"
	reduced.button_pressed = bool(SettingsManager.get_value("video", "reduced_motion"))
	reduced.toggled.connect(_first_run_reduced_toggled)
	box.add_child(reduced)
	var high_contrast := CheckBox.new()
	high_contrast.text = "High contrast interface"
	high_contrast.button_pressed = bool(SettingsManager.get_value("video", "high_contrast_ui"))
	high_contrast.toggled.connect(func(on):
		SettingsManager.set_value("video", "high_contrast_ui", on))
	box.add_child(high_contrast)
	var auto_accel := CheckBox.new()
	auto_accel.text = "Auto-accelerate (hold steer only)"
	auto_accel.button_pressed = bool(SettingsManager.get_value("input", "auto_accelerate"))
	auto_accel.toggled.connect(func(on): SettingsManager.set_value("input", "auto_accelerate", on))
	box.add_child(auto_accel)
	var assist := CheckBox.new()
	assist.text = "Steering and recovery assists ON"
	assist.button_pressed = float(SettingsManager.get_value("input", "steering_assist")) >= 30.0
	assist.toggled.connect(func(on): SettingsManager.set_value("input", "steering_assist", 40.0 if on else 10.0))
	box.add_child(assist)
	_row_label(box, "")
	_btn(box, "Save & Continue", func():
		SettingsManager.save_settings()
		if SaveManager.profiles_index["profiles"].is_empty():
			SaveManager.create_profile("Driver One")
		SceneRouter.goto("title"))
	return scr["root"]

func _first_run_reduced_toggled(on: bool) -> void:
	if on:
		SettingsManager.apply_reduced_motion_bundle()

func _profile_screen() -> Control:
	var scr := _screen("Profile Select")
	var box := _content(scr)
	for p in SaveManager.list_profiles():
		var row := HBoxContainer.new()
		box.add_child(row)
		var name_label := Label.new()
		name_label.text = "%s   (Lv %d, %d tokens)" % [p["name"], ProgressionManager.level_for_xp(int(_profile_xp(p["id"]))), int(_profile_tokens(p["id"]))]
		name_label.add_theme_font_size_override("font_size", 22)
		name_label.custom_minimum_size = Vector2(420, 30)
		row.add_child(name_label)
		_btn(row, "Play", func(): SaveManager.set_active_profile(str(p["id"])); SceneRouter.goto("main_menu"))
		_btn(row, "Rename", func(): rename_profile_dialog(str(p["id"]), str(p["name"])))
		_btn(row, "Delete", func():
			DeleteConfirm.confirm("Delete profile %s? This cannot be undone." % p["name"], func(): SaveManager.delete_profile(str(p["id"])); SceneRouter.goto("profile_select")))
	_row_label(box, "")
	var new_name := LineEdit.new()
	new_name.placeholder_text = "New profile name"
	box.add_child(new_name)
	_btn(box, "Create Profile", func():
		SaveManager.create_profile(new_name.text if new_name.text != "" else "New Driver")
		SceneRouter.goto("profile_select"))
	return scr["root"]

func rename_profile_dialog(id: String, current: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Rename Profile"
	var input := LineEdit.new()
	input.text = current
	dialog.add_child(input)
	dialog.confirmed.connect(func():
		SaveManager.rename_profile(id, input.text)
		SceneRouter.goto("profile_select"))
	SceneRouter._root.add_child(dialog)
	dialog.popup_centered()

func _profile_xp(id: String) -> int:
	var raw := SaveManager.load_profile(id)
	return int(raw.get("xp", 0))

func _profile_tokens(id: String) -> int:
	var raw := SaveManager.load_profile(id)
	return int(raw.get("tokens", 0))

func _main_menu() -> Control:
	var scr := ThemeBuilder.screen_background("%s — %s" % [GameConfig.GAME_TITLE, str(SaveManager.active_profile.get("name", ""))])
	var root: Control = scr["root"]
	var box := VBoxContainer.new()
	box.anchor_left = 0.36
	box.anchor_top = 0.18
	box.add_theme_constant_override("separation", 12)
	root.add_child(box)
	_btn(box, "Quick Race", func(): SceneRouter.goto("mode_select"))
	_btn(box, "Circuit Tours", func(): _tours_entry())
	_btn(box, "Time Attack", func():
		var p := GameState.default_race_params()
		p["mode"] = GameState.Mode.TIME_ATTACK
		p["ai_count"] = 0
		p["item_freq"] = GameState.ItemFrequency.NONE
		GameState.pending_params_holder = p
		SceneRouter.goto("track_select", {"params": p}))
	_btn(box, "Checkpoint Clash", func():
		var p := GameState.default_race_params()
		p["mode"] = GameState.Mode.CHECKPOINT_CLASH
		GameState.pending_params_holder = p
		SceneRouter.goto("track_select", {"params": p}))
	_btn(box, "Battle Arenas", func():
		var p := GameState.default_race_params()
		p["mode"] = GameState.Mode.CORE_RUSH
		GameState.pending_params_holder = p
		SceneRouter.goto("track_select", {"params": p, "arena": true}))
	_btn(box, "Drive Park (Practice)", func():
		var p := GameState.default_race_params()
		p["mode"] = GameState.Mode.DRIVE_PARK
		p["track"] = "drive_park"
		MainRouter.launch_race(p))
	_btn(box, "Garage", func(): SceneRouter.goto("garage"))
	_btn(box, "Licence Challenges", func(): SceneRouter.goto("licences"))
	_btn(box, "Local Multiplayer", func(): SceneRouter.goto("device_assign", {"then": "quick"}))
	_btn(box, "Network Play", func(): SceneRouter.goto("lobby"))
	_btn(box, "Records & Achievements", func(): SceneRouter.goto("records"))
	_btn(box, "Settings", func(): SceneRouter.goto("settings"))
	_btn(box, "Credits", func(): SceneRouter.goto("credits"))
	AudioManager.play_music("menu")
	return root

func _tours_entry() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Circuit Tours"
	var box := VBoxContainer.new()
	dialog.add_child(box)
	for tour in ContentRegistry.tours:
		var state: Dictionary = SaveManager.active_profile.get("tours", {}).get(tour["id"], {})
		var label := Label.new()
		label.text = "%s — %s (%d/4 races)" % [tour["name"], _medal_name(int(state.get("medal", 0))), mini(int(state.get("race_index", 0)), 4)]
		box.add_child(label)
		var row := HBoxContainer.new()
		box.add_child(row)
		var tid := str(tour["id"])
		_btn(row, "Start", func(): MainRouter.start_tour(tid); (Engine.get_main_loop() as SceneTree).paused = false)
		if not state.is_empty() and not bool(state.get("completed", false)) and int(state.get("race_index", 0)) > 0:
			_btn(row, "Resume", func(): MainRouter.resume_tour(tid); (Engine.get_main_loop() as SceneTree).paused = false)
	SceneRouter._root.add_child(dialog)
	dialog.popup_centered()

func _medal_name(medal: int) -> String:
	return ["No Medal", "Bronze", "Silver", "Gold"][clampi(medal, 0, 3)]

func _mode_select() -> Control:
	var scr := _screen("Quick Race")
	var box := _content(scr)
	var p := GameState.default_race_params()
	GameState.pending_params_holder = p
	var speed := OptionButton.new()
	for n in GameState.SPEED_CLASS_NAMES:
		speed.add_item(n)
	speed.selected = 1
	box.add_child(_labeled("Speed class:", speed))
	speed.item_selected.connect(func(i): p["speed_class"] = i)
	var ai_count := SpinBox.new()
	ai_count.min_value = 0
	ai_count.max_value = 11
	ai_count.value = 7
	box.add_child(_labeled("AI opponents:", ai_count))
	ai_count.value_changed.connect(func(v): p["ai_count"] = int(v))
	var difficulty := OptionButton.new()
	for n in GameState.AI_DIFFICULTY_NAMES:
		difficulty.add_item(n)
	difficulty.selected = 1
	box.add_child(_labeled("AI difficulty:", difficulty))
	difficulty.item_selected.connect(func(i): p["ai_difficulty"] = i)
	var items := OptionButton.new()
	for n in GameState.ITEM_FREQ_NAMES:
		items.add_item(n)
	items.selected = 2
	box.add_child(_labeled("Items:", items))
	items.item_selected.connect(func(i): p["item_freq"] = i)
	_laps_picker(box, p)
	_toggles(box, p)
	_weather_time(box, p)
	_btn(box, "Choose Track", func(): SceneRouter.goto("track_select", {"params": p}))
	return scr["root"]

func _laps_picker(box: VBoxContainer, p: Dictionary) -> void:
	var laps := SpinBox.new()
	laps.min_value = 1
	laps.max_value = 9
	laps.value = 3
	box.add_child(_labeled("Laps:", laps))
	laps.value_changed.connect(func(v): p["laps"] = int(v))

func _toggles(box: VBoxContainer, p: Dictionary) -> void:
	var hazards := CheckBox.new()
	hazards.text = "Track hazards"
	hazards.button_pressed = true
	hazards.toggled.connect(func(on): p["hazards"] = on)
	box.add_child(hazards)
	var collisions := CheckBox.new()
	collisions.text = "Kart collisions"
	collisions.button_pressed = true
	collisions.toggled.connect(func(on): p["kart_collisions"] = on)
	box.add_child(collisions)
	var teams := CheckBox.new()
	teams.text = "Teams"
	teams.toggled.connect(func(on): p["teams"] = on)
	box.add_child(teams)
	var mirror := CheckBox.new()
	mirror.text = "Mirrored layout"
	mirror.toggled.connect(func(on): p["mirrored"] = on)
	box.add_child(mirror)
	var reverse := CheckBox.new()
	reverse.text = "Reverse direction"
	reverse.toggled.connect(func(on): p["reversed"] = on)
	box.add_child(reverse)
	var rubber := HSlider.new()
	rubber.min_value = 0.0
	rubber.max_value = 1.0
	rubber.step = 0.1
	rubber.value = 0.4
	rubber.custom_minimum_size = Vector2(240, 20)
	box.add_child(_labeled("Rubber-banding:", rubber))
	rubber.value_changed.connect(func(v): p["rubber_band"] = v)

func _weather_time(box: VBoxContainer, p: Dictionary) -> void:
	var weather := OptionButton.new()
	var weather_ids := SurfaceDB.WEATHER.keys()
	for w in weather_ids:
		weather.add_item(str(SurfaceDB.WEATHER[w]["name"]))
	weather.select(0)
	box.add_child(_labeled("Weather:", weather))
	weather.item_selected.connect(func(i): p["weather"] = weather_ids[i])
	var time_opt := OptionButton.new()
	for t in SurfaceDB.TIMES.keys():
		time_opt.add_item(t.capitalize())
	time_opt.select(1)
	box.add_child(_labeled("Time of day:", time_opt))
	time_opt.item_selected.connect(func(i): p["time_of_day"] = SurfaceDB.TIMES.keys()[i])

func _labeled(text: String, control: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(220, 26)
	row.add_child(l)
	row.add_child(control)
	return row

func _track_list(allow_arenas: bool) -> Array:
	var list := []
	for t in ContentRegistry.tracks:
		list.append(t)
	if allow_arenas:
		for a in ContentRegistry.arenas:
			list.append(a)
	list.append(ContentRegistry.track_by_id("drive_park"))
	return list

func _track_select(params_in: Dictionary) -> Control:
	var params: Dictionary = params_in.get("params", GameState.pending_params_holder)
	var arena := bool(params_in.get("arena", false))
	var scr := _screen("Select Track")
	var box := _content(scr)
	for t in _track_list(arena):
		var def: TrackDef = t
		var unlocked := _track_unlocked(def)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		box.add_child(row)
		var info := VBoxContainer.new()
		info.custom_minimum_size = Vector2(560, 60)
		row.add_child(info)
		var title := Label.new()
		title.text = "%s  [%s]  Difficulty %d/5" % [def.display_name, def.tour.capitalize() if def.tour != "" else ("Arena" if def.is_arena else "Park"), def.difficulty]
		title.add_theme_font_size_override("font_size", 21)
		info.add_child(title)
		var desc := Label.new()
		desc.text = def.description + "   Target lap ~%ds" % int(float(def.target_laps["1"]))
		desc.add_theme_font_size_override("font_size", 15)
		desc.add_theme_color_override("font_color", ThemeBuilder.COL_MUTED)
		info.add_child(desc)
		if unlocked:
			_btn(row, "Race", func():
				params["track"] = def.id
				MainRouter.launch_race(params))
		else:
			var lock_label := Label.new()
			lock_label.text = ProgressionManager.unlock_requirement_text("track_" + def.id)
			lock_label.add_theme_color_override("font_color", ThemeBuilder.COL_ACCENT)
			row.add_child(lock_label)
	return scr["root"]

func _track_unlocked(def: TrackDef) -> bool:
	if GameConfig.dev_unlock_all:
		return true
	if def.id in ["meadowrise", "copperport", "drive_park"]:
		return true
	if def.is_arena:
		return int(SaveManager.active_profile.get("stats", {}).get("races_played", 0)) >= 3
	var tours: Dictionary = SaveManager.active_profile.get("tours", {})
	var tour_state: Dictionary = tours.get(def.tour, {})
	var idx := -1
	var tracks: Array = _tour_tracks(def.tour)
	idx = tracks.find(def.id)
	return idx <= int(tour_state.get("race_index", 0)) + 1 or int(SaveManager.active_profile.get("stats", {}).get("races_played", 0)) >= 5 + idx

func _tour_tracks(tour_id: String) -> Array:
	for t in ContentRegistry.tours:
		if t["id"] == tour_id:
			return t["tracks"]
	return []

func _rules_screen(params: Dictionary) -> Control:
	var scr := _screen("Rules")
	var box := _content(scr)
	_toggles(box, params)
	_laps_picker(box, params)
	_weather_time(box, params)
	_btn(box, "Done", func(): SceneRouter.back())
	return scr["root"]

func _garage() -> Control:
	var scr := _screen("Garage")
	var root: Control = scr["root"]
	if SaveManager.active_profile.is_empty():
		SaveManager.active_profile = SaveManager._default_profile("test", "Test")
	if SaveManager.active_profile.get("loadouts", []).is_empty():
		SaveManager.active_profile["loadouts"] = [SaveManager._default_loadout()]
	var loadout: Dictionary = SaveManager.active_profile["loadouts"][mini(int(SaveManager.active_profile.get("active_loadout", 0)), SaveManager.active_profile["loadouts"].size() - 1)]
	var preview := GaragePreview.new()
	preview.loadout = loadout
	preview.anchor_left = 0.55
	preview.anchor_top = 0.12
	preview.anchor_right = 0.97
	preview.anchor_bottom = 0.92
	root.add_child(preview)
	var box := VBoxContainer.new()
	box.anchor_left = 0.03
	box.anchor_top = 0.12
	box.anchor_right = 0.53
	box.anchor_bottom = 0.94
	root.add_child(box)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	var stats_panel := PanelContainer.new()
	list.add_child(stats_panel)
	var stats_box := VBoxContainer.new()
	stats_panel.add_child(stats_box)
	var stats_title := Label.new()
	stats_title.text = "Live Stats"
	stats_box.add_child(stats_title)
	var stats_label := Label.new()
	stats_box.add_child(stats_label)
	var refresh_stats := func():
		var stats := ChassisDB.combined_stats(str(loadout["chassis"]), str(loadout["engine"]), str(loadout["tyres"]), str(loadout["spoiler"]), str(loadout["front"]))
		stats_label.text = "Top Speed %d | Accel %d | Steer %d\nDrift Stab %d | Grip %d | Boost Eff %d\nWeight %d | Off-road %d" % [
			int(stats["top_speed"]), int(stats["accel"]), int(stats["steer"]),
			int(stats["drift_stability"]), int(stats["grip"]), int(stats["boost_eff"]),
			int(stats["weight"]), int(stats["offroad"])]
	refresh_stats.call()

	_add_part_picker(list, "Chassis", ContentRegistry.chassis.keys(), loadout, "chassis", preview, refresh_stats, "name")
	_add_part_picker(list, "Engine", ContentRegistry.engines.keys(), loadout, "engine", preview, refresh_stats, "name")
	_add_part_picker(list, "Tyres", ContentRegistry.tyres.keys(), loadout, "tyres", preview, refresh_stats, "name")
	_add_part_picker(list, "Spoiler", ContentRegistry.spoilers.keys(), loadout, "spoiler", preview, refresh_stats, "name")
	_add_part_picker(list, "Front", ContentRegistry.fronts.keys(), loadout, "front", preview, refresh_stats, "name")
	_add_part_picker(list, "Racer", ContentRegistry.racers.keys(), loadout, "racer", preview, refresh_stats, "name")
	_add_part_picker(list, "Decal", CosmeticDB.DECALS.map(func(d): return d["id"]), loadout, "decal", preview, refresh_stats, "id")
	_add_paint_picker(list, loadout, preview)
	_btn(list, "Randomise Appearance", func():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		loadout["paint_main"] = Color.from_hsv(rng.randf(), 0.7, 0.9).to_html(false)
		loadout["paint_accent"] = Color.from_hsv(rng.randf(), 0.8, 1.0).to_html(false)
		loadout["decal"] = CosmeticDB.DECALS[rng.randi_range(0, CosmeticDB.DECALS.size() - 1)]["id"]
		preview.rebuild()
		SaveManager.save_profile())
	_btn(list, "Reset to Balanced Preset", func():
		var def_lo := SaveManager._default_loadout()
		for k in ["chassis", "engine", "tyres", "spoiler", "front"]:
			loadout[k] = def_lo[k]
		refresh_stats.call()
		preview.rebuild()
		SaveManager.save_profile())
	_btn(list, "Manage Loadouts", func(): SceneRouter.goto("loadouts"))
	return root

func _add_part_picker(parent: Node, title: String, ids: Array, loadout: Dictionary, key: String, preview: GaragePreview, refresh: Callable, name_key: String) -> void:
	var fold := PanelContainer.new()
	parent.add_child(fold)
	var v := VBoxContainer.new()
	fold.add_child(v)
	var head := Label.new()
	head.text = "%s: %s" % [title, _display_name_for(ids, str(loadout[key]), name_key)]
	v.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 3
	v.add_child(grid)
	for id in ids:
		var owned := ProgressionManager.is_unlocked(_catalog_key(key, str(id)))
		var b := Button.new()
		b.text = _display_name_for(ids, str(id), name_key)
		b.tooltip_text = "" if owned else ProgressionManager.unlock_requirement_text(_catalog_key(key, str(id)))
		b.disabled = false
		if str(loadout[key]) == str(id):
			b.modulate = Color("#ffb454")
		elif not owned:
			b.modulate = Color(1, 1, 1, 0.45)
		var captured_key := key
		var captured_id := str(id)
		b.pressed.connect(_part_pressed.bind(owned, captured_key, captured_id, loadout, refresh, preview))
		grid.add_child(b)

func _part_pressed(owned: bool, key: String, id: String, loadout: Dictionary, refresh: Callable, preview: GaragePreview) -> void:
	if owned:
		loadout[key] = id
		refresh.call()
		preview.rebuild()
		SaveManager.save_profile()
		AudioManager.play_ui_sfx("ui_confirm")
		return
	if ProgressionManager.purchase(_catalog_key(key, id)):
		loadout[key] = id
		refresh.call()
		preview.rebuild()
		SaveManager.save_profile()
		AudioManager.play_ui_sfx("ui_confirm")
	else:
		AudioManager.play_ui_sfx("ui_error")

func _display_name_for(ids: Array, id: String, name_key: String) -> String:
	if name_key == "name":
		if ContentRegistry.chassis.has(id):
			return str(ContentRegistry.chassis[id]["name"])
		if ContentRegistry.engines.has(id):
			return str(ContentRegistry.engines[id]["name"])
		if ContentRegistry.tyres.has(id):
			return str(ContentRegistry.tyres[id]["name"])
		if ContentRegistry.spoilers.has(id):
			return str(ContentRegistry.spoilers[id]["name"])
		if ContentRegistry.fronts.has(id):
			return str(ContentRegistry.fronts[id]["name"])
		if ContentRegistry.racers.has(id):
			return str(ContentRegistry.racers[id]["name"])
	else:
		for d in CosmeticDB.DECALS:
			if d["id"] == id:
				return str(d["name"])
	return id

func _catalog_key(slot: String, id: String) -> String:
	match slot:
		"chassis":
			return "chassis_" + id
		"engine":
			return id if id.begins_with("e_") else "e_civic_flow"
		"tyres":
			return id if id.begins_with("t_") else "t_allroad"
		"spoiler":
			return id if id.begins_with("s_") else "none"
		"front":
			return id if id.begins_with("f_") else "f_none"
		"decal":
			return id
		_:
			return id

func _add_paint_picker(parent: Node, loadout: Dictionary, preview: GaragePreview) -> void:
	var fold := PanelContainer.new()
	parent.add_child(fold)
	var v := VBoxContainer.new()
	fold.add_child(v)
	v.add_child(_row_label(v, "Paint Presets"))
	var grid := GridContainer.new()
	grid.columns = 4
	v.add_child(grid)
	for paint in CosmeticDB.PAINTS:
		var owned := ProgressionManager.is_unlocked(str(paint["id"]))
		var b := Button.new()
		b.text = str(paint["name"])
		b.modulate = Color(Color(str(paint["main"])), 1.0 if owned else 0.4)
		b.pressed.connect(_paint_pressed.bind(owned, paint.duplicate(), loadout, preview))
		grid.add_child(b)

func _paint_pressed(owned: bool, paint: Dictionary, loadout: Dictionary, preview: GaragePreview) -> void:
	if not owned:
		AudioManager.play_ui_sfx("ui_error")
		return
	loadout["paint_main"] = paint["main"]
	loadout["paint_secondary"] = paint["secondary"]
	loadout["paint_accent"] = paint["accent"]
	preview.rebuild()
	SaveManager.save_profile()

func _loadouts_screen() -> Control:
	var scr := _screen("Loadouts")
	var box := _content(scr)
	var loadouts: Array = SaveManager.active_profile["loadouts"]
	for i in loadouts.size():
		var lo: Dictionary = loadouts[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var name_edit := LineEdit.new()
		name_edit.text = str(lo["name"])
		name_edit.custom_minimum_size = Vector2(200, 34)
		name_edit.text_changed.connect(func(t):
			lo["name"] = MathX.sanitize_name(t, 20)
			SaveManager.save_profile())
		row.add_child(name_edit)
		var summary := Label.new()
		summary.text = "%s / %s" % [ContentRegistry.get_racer(str(lo["racer"]))["name"], ContentRegistry.get_chassis(str(lo["chassis"]))["name"]]
		row.add_child(summary)
		_btn(row, "Equip", func():
			SaveManager.active_profile["active_loadout"] = i
			SaveManager.save_profile())
		_btn(row, "Duplicate", func():
			if loadouts.size() < 10:
				var copy := lo.duplicate(true)
				copy["name"] = str(lo["name"]) + " Copy"
				loadouts.append(copy)
				SaveManager.save_profile()
				SceneRouter.goto("loadouts"))
		_btn(row, "Delete", func():
			if loadouts.size() > 1:
				DeleteConfirm.confirm("Delete loadout '%s'?" % lo["name"], func():
					loadouts.erase(lo)
					SaveManager.save_profile()
					SceneRouter.goto("loadouts")))
	_row_label(box, "%d/10 loadouts used" % loadouts.size())
	return scr["root"]

func _device_assign(then_ctx: Dictionary) -> Control:
	var scr := _screen("Device Assignment")
	var box := _content(scr)
	_row_label(box, "Assign an input device to each player. Keyboard is always Player 1.")
	var rows_box := VBoxContainer.new()
	box.add_child(rows_box)
	var pads := InputManager.connected_pads
	var count := maxi(1, mini(pads.size() + 1, GameConfig.MAX_LOCAL_PLAYERS))
	while GameState.local_players.size() < count:
		GameState.local_players.append({"device": -2, "loadout_index": 0})
	GameState.local_players.resize(count)
	var refresh_rows := _refresh_device_rows.bind(rows_box, pads)
	refresh_rows.call()
	InputManager.joypads_changed.connect(refresh_rows)
	_row_label(box, "")
	_btn(box, "Continue", func():
		var p := GameState.default_race_params()
		GameState.pending_params_holder = p
		SceneRouter.goto("mode_select"))
	return scr["root"]

func _refresh_lobby_list(lobby_list: VBoxContainer) -> void:
	for child in lobby_list.get_children():
		child.queue_free()
	for ip in NetManager.discovered_lobbies.keys():
		var info: Dictionary = NetManager.discovered_lobbies[ip]
		var row := HBoxContainer.new()
		lobby_list.add_child(row)
		var lbl := Label.new()
		lbl.text = "%s @ %s (%d players)" % [info.get("tt_lobby", "?"), ip, info.get("players", 0)]
		row.add_child(lbl)
		var port := int(info.get("port", GameConfig.DEFAULT_PORT))
		var captured_ip := str(ip)
		_btn(row, "Join", _join_discovered.bind(captured_ip, port))

func _join_discovered(ip: String, port: int) -> void:
	if NetManager.join_game(ip, port, str(SaveManager.active_profile.get("name", ""))):
		SceneRouter.mount(_lobby_room(), "lobby_room")

func _host_clicked(port_input: SpinBox) -> void:
	var rules := GameState.default_race_params()
	rules["port"] = int(port_input.value)
	if NetManager.host_game(int(port_input.value), GameConfig.MAX_NET_PLAYERS, rules):
		SceneRouter.mount(_lobby_room(), "lobby_room")

func function_idx(i: int, opt: OptionButton) -> Callable:
	return func(index: int):
		GameState.local_players[i]["device"] = opt.get_item_id(index)

func _refresh_device_rows(rows_box: VBoxContainer, pads: Array[int]) -> void:
	for child in rows_box.get_children():
		child.queue_free()
	for i in GameState.local_players.size():
		var lp: Dictionary = GameState.local_players[i]
		var row := HBoxContainer.new()
		rows_box.add_child(row)
		var who := Label.new()
		who.text = "Player %d:" % (i + 1)
		row.add_child(who)
		var opt := OptionButton.new()
		opt.add_item("Keyboard", -1)
		for pad in pads:
			opt.add_item("Gamepad %d" % (pad + 1), pad)
		var sel := opt.get_item_index(int(lp["device"]))
		if sel >= 0:
			opt.select(sel)
		else:
			opt.select(0)
		var capture_i := i
		opt.item_selected.connect(function_idx(capture_i, opt))
		row.add_child(opt)

func _lobby() -> Control:
	var scr := _screen("Network Play")
	var box := _content(scr)
	var status := Label.new()
	status.text = ""
	box.add_child(status)
	var name_row := HBoxContainer.new()
	box.add_child(name_row)
	var port_input := SpinBox.new()
	port_input.min_value = 1024
	port_input.max_value = 65535
	port_input.value = GameConfig.DEFAULT_PORT
	name_row.add_child(_labeled("Port:", port_input))
	var ip_input := LineEdit.new()
	ip_input.placeholder_text = "Host IP address"
	ip_input.custom_minimum_size = Vector2(240, 32)
	name_row.add_child(ip_input)
	NetManager.join_result.connect(func(ok: bool, reason: String):
		status.text = reason)
	var btns := HBoxContainer.new()
	box.add_child(btns)
	_btn(btns, "Host LAN Lobby", _host_clicked.bind(port_input))
	_btn(btns, "Refresh LAN List", func(): NetManager.start_listening_for_lobbies())
	var lobby_list := VBoxContainer.new()
	box.add_child(lobby_list)
	var scan_timer := Timer.new()
	scan_timer.wait_time = 1.0
	scan_timer.autostart = true
	scr["root"].add_child(scan_timer)
	scan_timer.timeout.connect(_refresh_lobby_list.bind(lobby_list))
	_btn(box, "Join by IP", _join_by_ip.bind(ip_input, port_input))
	return scr["root"]

func _join_by_ip(ip_input: LineEdit, port_input: SpinBox) -> void:
	if NetManager.join_game(ip_input.text, int(port_input.value), str(SaveManager.active_profile.get("name", ""))):
		SceneRouter.mount(_lobby_room(), "lobby_room")

func _lobby_room() -> Control:
	var scr := _screen("Lobby")
	var root: Control = scr["root"]
	var box := _content(scr)
	var players_label := Label.new()
	players_label.add_theme_font_size_override("font_size", 20)
	box.add_child(players_label)
	var ready_btn := Button.new()
	ready_btn.text = "Ready"
	ready_btn.toggle_mode = true
	box.add_child(ready_btn)
	ready_btn.toggled.connect(func(on): NetManager.set_local_ready(on))
	ready_btn.toggled.connect(func(on): ready_btn.text = "Ready!" if on else "Ready")
	var start_btn := Button.new()
	start_btn.text = "Start Race (host)"
	box.add_child(start_btn)
	start_btn.pressed.connect(func(): NetManager.start_race())
	NetManager.race_start_requested.connect(func(params: Dictionary):
		(Engine.get_main_loop() as SceneTree).paused = false
		MainRouter.launch_race(params))
	var update := _update_lobby_panel.bind(players_label, start_btn)
	update.call()
	NetManager.lobby_changed.connect(update)
	var leave_btn := Button.new()
	leave_btn.text = "Leave Lobby"
	box.add_child(leave_btn)
	leave_btn.pressed.connect(func():
		NetManager.leave()
		SceneRouter.goto("main_menu"))
	return root

func _update_lobby_panel(players_label: Label, start_btn: Button) -> void:
	var lines := ""
	var rules: Dictionary = NetManager.rules
	for id in NetManager.players.keys():
		var p: Dictionary = NetManager.players[id]
		var ready_mark := "[READY] " if bool(p["ready"]) else ""
		var racer_txt := str(p["racer"]) if str(p["racer"]) != "" else "(any racer)"
		var chassis_txt := " " + str(p["chassis"]) if str(p["chassis"]) != "" else ""
		lines += "%s%s — %s%s\n" % [ready_mark, p["name"], racer_txt, chassis_txt]
	lines += "\nRules: track %s, laps %d, class %s" % [str(rules.get("track", "vote")), int(rules.get("laps", 3)), GameState.SPEED_CLASS_NAMES[int(rules.get("speed_class", 1))]]
	players_label.text = lines
	start_btn.visible = NetManager.is_host
	if start_btn.visible:
		start_btn.disabled = not NetManager._all_ready()

func _records() -> Control:
	var scr := _screen("Records")
	var box := _content(scr)
	_row_label(box, "Time Attack Records")
	var records: Dictionary = SaveManager.active_profile.get("records", {})
	for key in records.keys():
		var entry: Dictionary = records[key]
		var parts: PackedStringArray = str(key).split("_c")
		var track_name := str(parts[0])
		var cls_name: String = GameState.SPEED_CLASS_NAMES[mini(int(parts[1]) if parts.size() > 1 else 0, 2)]
		_row_label(box, "%s (%s): Best %.3fs" % [track_name.capitalize(), cls_name, float(entry.get("best_time", 0.0))])
	_row_label(box, "")
	_row_label(box, "Achievements")
	for ach in ProgressionManager.list_achievements():
		var got: bool = SaveManager.active_profile.get("achievements", {}).has(ach["id"])
		var l := Label.new()
		l.text = ("%s — %s" % [ach["name"], ach["desc"]]) if got else "???  %s" % ach["desc"]
		l.add_theme_color_override("font_color", ThemeBuilder.COL_ACCENT if got else ThemeBuilder.COL_MUTED)
		box.add_child(l)
	_row_label(box, "")
	var stats: Dictionary = SaveManager.active_profile.get("stats", {})
	_row_label(box, "Level %d — XP %d — Tokens %d — Races won %d" % [ProgressionManager.level_for_xp(int(SaveManager.active_profile.get("xp", 0))), int(SaveManager.active_profile.get("xp", 0)), int(SaveManager.active_profile.get("tokens", 0)), int(stats.get("races_won", 0))])
	return scr["root"]

func _licences() -> Control:
	var scr := _screen("Licence Challenges")
	var box := _content(scr)
	var licences_progress: Dictionary = SaveManager.active_profile.get("licences", {})
	for ch in ContentRegistry.licences:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var info := VBoxContainer.new()
		info.custom_minimum_size = Vector2(600, 70)
		row.add_child(info)
		var medal := int(licences_progress.get(str(ch["id"]), 0))
		_row_label(info, "%s [%s]" % [ch["name"], _medal_name(medal)])
		var desc := Label.new()
		desc.text = "%s  Bronze %.1fs / Silver %.1fs / Gold %.1fs" % [ch["instr"], float(ch["bronze"]), float(ch["silver"]), float(ch["gold"])]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_color_override("font_color", ThemeBuilder.COL_MUTED)
		info.add_child(desc)
		_btn(row, "Attempt", func():
			var p := GameState.default_race_params()
			p["mode"] = GameState.Mode.LICENCE
			p["track"] = str(ch["track"])
			p["laps"] = 99
			p["ai_count"] = 0
			p["item_freq"] = GameState.ItemFrequency.NONE
			p["challenge_index"] = ContentRegistry.licences.find(ch)
			MainRouter.launch_race(p))
	return scr["root"]

func _achievements() -> Control:
	var scr := _screen("Achievements")
	var box := _content(scr)
	for ach in ProgressionManager.list_achievements():
		var got: bool = SaveManager.active_profile.get("achievements", {}).has(ach["id"])
		_row_label(box, ("★ " if got else "☆ ") + str(ach["name"]))
	return scr["root"]

func _slider_row(box: VBoxContainer, text: String, section: String, key: String, min_v: float, max_v: float) -> void:
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = (max_v - min_v) / 20.0
	slider.value = float(SettingsManager.get_value(section, key))
	slider.custom_minimum_size = Vector2(260, 20)
	box.add_child(_labeled(text, slider))
	slider.value_changed.connect(func(v):
		SettingsManager.set_value(section, key, v)
		SettingsManager.apply_all())

func _check_row(box: VBoxContainer, text: String, section: String, key: String) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = bool(SettingsManager.get_value(section, key))
	cb.toggled.connect(func(on):
		SettingsManager.set_value(section, key, on)
		SettingsManager.apply_all())
	box.add_child(cb)
	return cb

func _option_row(box: VBoxContainer, text: String, section: String, key: String, options: Array) -> OptionButton:
	var ob := OptionButton.new()
	for o in options:
		ob.add_item(str(o))
	ob.selected = options.find(SettingsManager.get_value(section, key))
	if ob.selected < 0:
		ob.selected = 0
	box.add_child(_labeled(text, ob))
	ob.item_selected.connect(func(i):
		SettingsManager.set_value(section, key, options[i])
		SettingsManager.apply_all())
	return ob

func _settings() -> Control:
	var scr := _screen("Settings")
	var box := _content(scr)
	_row_label(box, "Video")
	var preset := _option_row(box, "Graphics preset", "video", "preset", ["low", "medium", "high"])
	_check_row(box, "Fullscreen", "video", "fullscreen")
	_check_row(box, "V-Sync", "video", "vsync")
	_slider_row(box, "UI scale", "video", "ui_scale", 0.75, 1.5)
	_check_row(box, "Shadows", "video", "shadows")
	_option_row(box, "MSAA", "video", "msaa", ["off", "2x", "4x"])
	_row_label(box, "Audio")
	for key in ["master", "music", "sfx", "ui", "env", "engine"]:
		_slider_row(box, key.capitalize() + " volume", "audio", key, 0.0, 100.0)
	_check_row(box, "Mono audio", "audio", "mono_audio")
	_option_row(box, "Dynamic range", "audio", "dynamic_range", ["normal", "compressed"])
	_check_row(box, "Visual sound cues", "audio", "visual_sound_cues")
	_row_label(box, "Input")
	_check_row(box, "Auto-accelerate", "input", "auto_accelerate")
	_check_row(box, "Brake assist", "input", "brake_assist")
	_slider_row(box, "Steering assist", "input", "steering_assist", 0.0, 100.0)
	_slider_row(box, "Steering sensitivity", "input", "steering_sensitivity", 0.5, 1.5)
	_slider_row(box, "Vibration", "input", "vibration", 0.0, 100.0)
	_check_row(box, "One-button drift", "input", "one_button_drift")
	_row_label(box, "HUD")
	_option_row(box, "Speed units", "hud", "speed_units", ["kmh", "mph", "off"])
	_slider_row(box, "HUD scale", "hud", "hud_scale", 0.75, 1.5)
	_check_row(box, "Minimap", "hud", "minimap")
	_check_row(box, "Simplified HUD", "hud", "simplified_hud")
	_btn(box, "Accessibility Options", func(): SceneRouter.goto("accessibility"))
	return scr["root"]

func _accessibility() -> Control:
	var scr := _screen("Accessibility")
	var box := _content(scr)
	_row_label(box, "Motion & Visual comfort")
	_check_row(box, "Reduce motion (disables shake, speed lines)", "video", "reduced_motion")
	_check_row(box, "Disable motion blur", "video", "motion_blur")
	_check_row(box, "Hide speed lines", "video", "speed_lines")
	_check_row(box, "Flash reduction (slower hazard pulses)", "video", "flash_reduction")
	_check_row(box, "Lock horizon (less camera tilt)", "video", "horizon_lock")
	_check_row(box, "Disable impact zoom", "video", "impact_zoom")
	_check_row(box, "Disable automatic cinematics", "video", "auto_cinematics")
	_slider_row(box, "Camera shake amount", "video", "camera_shake", 0.0, 100.0)
	_slider_row(box, "Field of view", "video", "fov_base", 55.0, 100.0)
	_slider_row(box, "Particle density", "video", "particles_scale", 0.0, 1.0)
	_option_row(box, "Colour-vision preset", "video", "colorblind_preset", ["none", "deuteranopia", "protanopia", "tritanopia"])
	_check_row(box, "High-contrast interface", "video", "high_contrast_ui")
	_row_label(box, "Hearing")
	_check_row(box, "Visual equivalents for critical audio cues", "audio", "visual_sound_cues")
	_check_row(box, "Item threat direction indicator", "audio", "threat_indicator")
	_row_label(box, "Driving aids")
	_check_row(box, "Auto-accelerate", "input", "auto_accelerate")
	_check_row(box, "Recovery assist (auto rescue when stuck)", "input", "recovery_assist")
	_slider_row(box, "Steering assist strength", "input", "steering_assist", 0.0, 100.0)
	_check_row(box, "One-button drift", "input", "one_button_drift")
	_btn(box, "Apply Reduced-Motion Bundle", func(): SettingsManager.apply_reduced_motion_bundle(); SceneRouter.goto("accessibility"))
	return scr["root"]

func _credits() -> Control:
	var scr := _screen("Credits")
	var box := _content(scr)
	for line in [
		"%s v%s" % [GameConfig.GAME_TITLE, GameConfig.VERSION],
		"",
		"Design, code, art, music: built from scratch for this project.",
		"All characters, karts, tracks, items, sounds and themes are original work",
		"created procedurally inside this repository. See ASSET_PROVENANCE.md.",
		"",
		"Engine: Godot Engine 4 (godotengine.org) — MIT licence.",
		"No third-party or licensed assets are used.",
	]:
		_row_label(box, line)
	return scr["root"]
