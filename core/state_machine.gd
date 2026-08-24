class_name StateMachine
extends Node

signal state_changed(from_id: int, to_id: int)

var current_id: int = -1
var _states: Dictionary = {}
var _enter_args: Dictionary = {}

func add_state(id: int, enter_cb: Callable = Callable(), tick_cb: Callable = Callable(), exit_cb: Callable = Callable()) -> void:
	_states[id] = {"enter": enter_cb, "tick": tick_cb, "exit": exit_cb}

func start(initial: int, args: Dictionary = {}) -> void:
	assert(_states.has(initial))
	current_id = initial
	_enter_args = args
	var cb: Callable = _states[current_id]["enter"]
	if cb.is_valid():
		cb.call(args)

func transition(to_id: int, args: Dictionary = {}) -> bool:
	if to_id == current_id or not _states.has(to_id):
		return false
	var exit_cb: Callable = _states[current_id]["exit"]
	if exit_cb.is_valid():
		exit_cb.call()
	var from := current_id
	current_id = to_id
	var enter_cb: Callable = _states[to_id]["enter"]
	if enter_cb.is_valid():
		enter_cb.call(args)
	state_changed.emit(from, to_id)
	return true

func is_in(ids: Array) -> bool:
	return current_id in ids

func tick(delta: float) -> void:
	if current_id == -1:
		return
	var cb: Callable = _states[current_id]["tick"]
	if cb.is_valid():
		cb.call(delta)
