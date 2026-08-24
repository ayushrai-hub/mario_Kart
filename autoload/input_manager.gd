extends Node

signal joypads_changed()

const ACTIONS := {
	"accelerate": {"key": KEY_W, "alt_key": KEY_UP, "pad_button": JOY_BUTTON_A, "pad_axis": [JOY_AXIS_TRIGGER_RIGHT, 1.0]},
	"brake": {"key": KEY_S, "alt_key": KEY_DOWN, "pad_button": JOY_BUTTON_B, "pad_axis": [JOY_AXIS_TRIGGER_LEFT, 1.0]},
	"steer_left": {"key": KEY_A, "alt_key": KEY_LEFT, "pad_axis": [JOY_AXIS_LEFT_X, -1.0]},
	"steer_right": {"key": KEY_D, "alt_key": KEY_RIGHT, "pad_axis": [JOY_AXIS_LEFT_X, 1.0]},
	"drift_hop": {"key": KEY_SPACE, "pad_button": JOY_BUTTON_RIGHT_SHOULDER},
	"use_item": {"key": KEY_E, "pad_button": JOY_BUTTON_X},
	"swap_item": {"key": KEY_Q, "pad_button": JOY_BUTTON_Y},
	"look_back": {"key": KEY_C, "pad_button": JOY_BUTTON_LEFT_SHOULDER},
	"reset_kart": {"key": KEY_R, "pad_button": JOY_BUTTON_BACK},
	"horn": {"key": KEY_H, "pad_button": JOY_BUTTON_DPAD_UP},
	"pause": {"key": KEY_ESCAPE, "pad_button": JOY_BUTTON_START},
	"camera_toggle": {"key": KEY_V, "pad_button": JOY_BUTTON_DPAD_DOWN}
}

var connected_pads: Array[int] = []

func _ready() -> void:
	_register_all_actions()
	apply_input_settings()
	connected_pads.assign(Input.get_connected_joypads())
	Input.joy_connection_changed.connect(_on_joy_changed)

func _on_joy_changed(_device: int, _connected: bool) -> void:
	connected_pads.assign(Input.get_connected_joypads())
	joypads_changed.emit()

func _register_all_actions() -> void:
	for action in ACTIONS.keys():
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		var def: Dictionary = ACTIONS[action]
		var key_ev := InputEventKey.new()
		key_ev.physical_keycode = def["key"]
		InputMap.action_add_event(action, key_ev)
		if def.has("alt_key"):
			var alt := InputEventKey.new()
			alt.physical_keycode = def["alt_key"]
			InputMap.action_add_event(action, alt)
		if def.has("pad_button"):
			var btn := InputEventJoypadButton.new()
			btn.button_index = def["pad_button"]
			InputMap.action_add_event(action, btn)
		if def.has("pad_axis"):
			var axm := InputEventJoypadMotion.new()
			axm.axis = def["pad_axis"][0]
			axm.axis_value = float(def["pad_axis"][1])
			InputMap.action_add_event(action, axm)

func remap_action(action: String, new_event: InputEvent) -> void:
	if not InputMap.has_action(action):
		return
	var bindings: Dictionary = SettingsManager.get_value("input", "bindings")
	bindings[action] = _event_to_data(new_event)
	SettingsManager.set_value("input", "bindings", bindings)
	_apply_bindings(bindings)

func reset_action(action: String) -> void:
	var bindings: Dictionary = SettingsManager.get_value("input", "bindings")
	bindings.erase(action)
	SettingsManager.set_value("input", "bindings", bindings)
	InputMap.action_erase_events(action)
	var def: Dictionary = ACTIONS[action]
	var key_ev := InputEventKey.new()
	key_ev.physical_keycode = def["key"]
	InputMap.action_add_event(action, key_ev)
	if def.has("pad_button"):
		var btn := InputEventJoypadButton.new()
		btn.button_index = def["pad_button"]
		InputMap.action_add_event(action, btn)

func _apply_bindings(bindings: Dictionary) -> void:
	for action in bindings.keys():
		if not InputMap.has_action(action):
			continue
		InputMap.action_erase_events(action)
		var data: Dictionary = bindings[action]
		if data["type"] == "key":
			var ev := InputEventKey.new()
			ev.physical_keycode = int(data["key"])
			InputMap.action_add_event(action, ev)
		elif data["type"] == "button":
			var ev := InputEventJoypadButton.new()
			ev.button_index = int(data["button"])
			InputMap.action_add_event(action, ev)
		elif data["type"] == "axis":
			var ev := InputEventJoypadMotion.new()
			ev.axis = int(data["axis"])
			ev.axis_value = float(data["value"])
			InputMap.action_add_event(action, ev)

func _event_to_data(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		return {"type": "key", "key": ev.physical_keycode}
	if ev is InputEventJoypadButton:
		return {"type": "button", "button": ev.button_index}
	if ev is InputEventJoypadMotion:
		return {"type": "axis", "axis": ev.axis, "value": ev.axis_value}
	return {}

func apply_input_settings() -> void:
	_register_all_actions()
	var deadzone := float(SettingsManager.get_value("input", "deadzone"))
	for action in ACTIONS.keys():
		InputMap.action_set_deadzone(action, deadzone)
	var bindings: Dictionary = SettingsManager.get_value("input", "bindings")
	_apply_bindings(bindings)

func read_device(device_id: int) -> Dictionary:
	var out := {
		"steer": 0.0, "throttle": 0.0, "brake": 0.0,
		"drift": false, "drift_pressed": false, "item": false,
		"swap": false, "look_back": false, "reset": false,
		"horn": false, "pause": false, "device": device_id
	}
	var sens := float(SettingsManager.get_value("input", "steering_sensitivity"))
	if device_id < 0:
		out["steer"] = clampf((Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")) * sens, -1.0, 1.0)
		out["throttle"] = Input.get_action_strength("accelerate")
		out["brake"] = Input.get_action_strength("brake")
		out["drift"] = Input.is_action_pressed("drift_hop")
		out["drift_pressed"] = Input.is_action_just_pressed("drift_hop")
		out["item"] = Input.is_action_just_pressed("use_item")
		out["swap"] = Input.is_action_just_pressed("swap_item")
		out["look_back"] = Input.is_action_pressed("look_back")
		out["reset"] = Input.is_action_just_pressed("reset_kart")
		out["horn"] = Input.is_action_just_pressed("horn")
		out["pause"] = Input.is_action_just_pressed("pause")
	elif device_id >= 0:
		var pad := device_id
		var lx := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
		out["steer"] = clampf(signf(lx) * maxf(absf(lx) - 0.12, 0.0) / 0.88 * sens, -1.0, 1.0)
		var rt := Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT)
		var lt := Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT)
		out["throttle"] = clampf(rt / maxf(float(SettingsManager.get_value("input", "trigger_threshold")), 0.05), 0.0, 1.0)
		out["brake"] = clampf(lt / maxf(float(SettingsManager.get_value("input", "trigger_threshold")), 0.05), 0.0, 1.0)
		out["throttle"] = 1.0 if Input.is_joy_button_pressed(pad, JOY_BUTTON_A) else out["throttle"]
		out["brake"] = 1.0 if Input.is_joy_button_pressed(pad, JOY_BUTTON_B) else out["brake"]
		out["drift"] = Input.is_joy_button_pressed(pad, JOY_BUTTON_RIGHT_SHOULDER)
		out["item"] = Input.is_joy_button_pressed(pad, JOY_BUTTON_X)
		out["swap"] = Input.is_joy_button_pressed(pad, JOY_BUTTON_Y)
		out["look_back"] = Input.is_joy_button_pressed(pad, JOY_BUTTON_LEFT_SHOULDER)
		out["reset"] = Input.is_joy_button_pressed(pad, JOY_BUTTON_BACK)
		out["horn"] = Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_UP)
		out["pause"] = Input.is_joy_button_pressed(pad, JOY_BUTTON_START)
	if bool(SettingsManager.get_value("input", "one_button_drift")):
		if out["throttle"] > 0.8 and absf(out["steer"]) > 0.45 and out["brake"] <= 0.1:
			pass
	return out
