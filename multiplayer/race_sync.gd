extends Node

const SNAPSHOT_HZ := 15.0
var race: RaceScene
var _accum := 0.0

func setup(p_race: RaceScene) -> void:
	race = p_race
	name = "RaceSync"
	if NetManager.is_host:
		for kart in race.karts:
			if kart.is_local_player or kart.is_ai:
				continue
			kart.set_meta("peer_id", _peer_for_kart(kart))
	elif not NetManager.is_host and multiplayer.multiplayer_peer != null:
		for kart in race.karts:
			if kart.is_remote:
				pass

func _peer_for_kart(kart: KartController) -> int:
	for id in NetManager.players.keys():
		if int(id) != 1 and str(NetManager.players[id].get("name", "")) == kart.display_name:
			return int(id)
	return 0

func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null:
		return
	_accum += delta
	if _accum >= 1.0 / SNAPSHOT_HZ:
		_accum = 0.0
		if NetManager.is_host:
			_host_broadcast_snapshots()
		else:
			_client_send_input()

func _host_broadcast_snapshots() -> void:
	var snaps: Array = []
	for kart in race.karts:
		snaps.append(kart.progress_snapshot())
	_broadcast_snapshots.rpc(snaps)

@rpc("authority", "call_remote", "unreliable_ordered")
func _broadcast_snapshots(snaps: Array) -> void:
	for i in mini(snaps.size(), race.karts.size()):
		var kart: KartController = race.karts[i]
		if kart.is_remote:
			kart.apply_snapshot(snaps[i])

func _client_send_input() -> void:
	for kart in race.karts:
		if kart.is_remote:
			continue
	_upload_input.rpc_id(1, {"steer": float(kart.input_state.get("steer", 0.0)), "throttle": float(kart.input_state.get("throttle", 0.0)), "brake": float(kart.input_state.get("brake", 0.0)), "drift": bool(kart.input_state.get("drift", false)), "item": bool(kart.input_state.get("item", false))})
	kart.input_state["item"] = false

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _upload_input(inp: Dictionary) -> void:
	if not NetManager.is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	for kart in race.karts:
		if kart.is_remote and int(kart.get_meta("peer_id", -1)) == sender:
			kart.input_state = inp
			return

func relay_event(kind: String, payload: Dictionary) -> void:
	if NetManager.is_host:
		_relay_event.rpc(kind, payload)

@rpc("authority", "call_remote", "reliable")
func _relay_event(kind: String, payload: Dictionary) -> void:
	match kind:
		"item_spawn":
			if race.item_world != null:
				race.item_world.spawn_item(str(payload.get("item", "")), race.karts[clampi(int(payload.get("owner_index", 0)), 0, race.karts.size() - 1)])
		"hit":
			var victim_idx := clampi(int(payload.get("victim", -1)), 0, race.karts.size() - 1)
			if victim_idx >= 0 and is_instance_valid(race.karts[victim_idx]):
				race.karts[victim_idx].take_hit(str(payload.get("item", "")), null)
