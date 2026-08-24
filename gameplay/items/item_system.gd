class_name ItemSystem
extends Node

var kart: KartController
var active_item := ""
var reserve_item := ""
var pickup_cooldown := 0.0
var last_granted := ""
var rng := RandomNumberGenerator.new()
var race_manager: RaceManager

func setup(p_kart: KartController, p_race_manager: Node) -> void:
	kart = p_kart
	race_manager = p_race_manager
	rng.randomize()

func _physics_process(delta: float) -> void:
	if kart == null:
		return
	pickup_cooldown = maxf(pickup_cooldown - delta, 0.0)
	if kart.is_local_player or kart.is_ai:
		_handle_inputs()

func _handle_inputs() -> void:
	var inp := kart.input_state
	if bool(inp.get("swap", false)) and active_item != "" and reserve_item != "":
		var tmp := active_item
		active_item = reserve_item
		reserve_item = tmp
		EventBus.emit_toast("%s equipped" % ItemDB.get_item(active_item)["name"])
	if bool(inp.get("item", false)):
		use_active()

func frequency_enabled() -> bool:
	return int(GameState.pending_race.get("item_freq", GameState.ItemFrequency.NORMAL)) != GameState.ItemFrequency.NONE

func can_pickup() -> bool:
	return frequency_enabled() and pickup_cooldown <= 0.0 and (active_item == "" or reserve_item == "")

func grant_roll() -> void:
	if not can_pickup():
		return
	var position := 1
	if race_manager != null and race_manager.has_method("position_of"):
		position = race_manager.position_of(kart)
	var count := maxi(race_manager.karts.size(), 1) if race_manager != null else 12
	var id := ItemDB.roll_item(position, count, rng, last_granted)
	last_granted = id
	pickup_cooldown = 2.2 * ItemDB.frequency_multiplier(int(GameState.pending_race.get("item_freq", 2)))
	if active_item == "":
		active_item = id
	else:
		reserve_item = id
	EventBus.item_granted.emit(kart, id, 0 if active_item == id else 1)
	EventBus.play_sfx("item_pickup")

func use_active() -> void:
	if active_item == "" or race_manager == null:
		return
	if not race_manager.request_item_use(kart, active_item):
		return
	var id := active_item
	active_item = reserve_item
	reserve_item = ""
	_execute(id)
	EventBus.play_sfx("item_" + id)
	if kart.is_local_player:
		ProgressionManager.add_stat("items_used")

func _execute(id: String) -> void:
	match id:
		"flash_fuel":
			kart.boost_timer = 1.15 * kart.boost_efficiency
			kart.boost_power_mult = 1.32
			kart.sm.transition(KartController.S.BOOSTING)
		"pulse_guard":
			kart.grant_shield()
		"drift_battery":
			kart.drift_energy = minf(kart.drift_energy + float(KartController.TIERS[2]["time"]) * 0.85, float(KartController.TIERS[2]["time"]))
		"anchor_field":
			kart.anchor_timer = 5.0
		"phase_shift":
			kart.phase_timer = 3.0
		"overdrive_core":
			kart.overdrive_timer = 6.0
			kart.grant_shield()
		_:
			if race_manager.has_method("spawn_world_item"):
				race_manager.spawn_world_item(id, kart)
