extends Node

signal screen_changed(screen_id: String)

var _root: Node = null
var _current: Node = null
var current_screen_id: String = ""
var history: Array[String] = []

func setup(root: Node) -> void:
	_root = root

func clear() -> void:
	if is_instance_valid(_current):
		_current.queue_free()
	_current = null

func mount(node: Node, screen_id: String) -> void:
	clear()
	_root.add_child(node)
	_current = node
	current_screen_id = screen_id
	screen_changed.emit(screen_id)
	if node is Control:
		var first: Button = (node as Control).find_child("*", true, false) as Button
		if first == null:
			for child in (node as Control).find_children("*", "Button", true, false):
				first = child
				break
		if first != null:
			first.grab_focus()

func goto(screen_id: String, params: Dictionary = {}) -> void:
	history.append(current_screen_id)
	var factory := load("res://ui/screen_factory.gd")
	var screen: Control = factory.new().build(screen_id, params)
	mount(screen, screen_id)

func back(default_id: String = "main_menu") -> void:
	var prev: String = history.pop_back() if not history.is_empty() else default_id
	goto(prev if prev != "" and prev != current_screen_id else default_id)
