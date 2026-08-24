extends Node

signal lobby_changed()
signal join_result(ok: bool, reason: String)
signal race_start_requested(params: Dictionary)

const DISCOVERY_PORT := 7778
const LOBBY_ACTION_COOLDOWN_MS := 200

var is_host := false
var in_lobby := false
var dedicated := false
var lobby_name := "Turbo Trails Lobby"
var players: Dictionary = {}
var rules: Dictionary = {}
var _udp_announce: PacketPeerUDP
var _udp_listen: UDPServer
var _last_action_ms: Dictionary = {}
var _pending_peers: Dictionary = {}
var min_players_to_start := 2

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_ok)
	multiplayer.connection_failed.connect(_on_connected_fail)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_game(port: int, max_players: int, host_rules: Dictionary) -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, max_players)
	if err != OK:
		join_result.emit(false, "Could not open port %d (error %d)" % [port, err])
		return false
	multiplayer.multiplayer_peer = peer
	is_host = true
	in_lobby = true
	rules = host_rules
	players.clear()
	players[1] = {"name": MathX.sanitize_name(str(SaveManager.active_profile.get("name", "Host"))), "ready": false, "racer": "", "chassis": "", "local": true}
	_start_discovery_beacon()
	_broadcast_lobby()
	join_result.emit(true, "")
	lobby_changed.emit()
	return true

func join_game(ip: String, port: int, p_name: String) -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip if ip != "" else "127.0.0.1", port)
	if err != OK:
		join_result.emit(false, "Connection error %d" % err)
		return false
	multiplayer.multiplayer_peer = peer
	is_host = false
	_pending_peers[peer.get_unique_id()] = Time.get_ticks_msec()
	get_tree().create_timer(6.0).timeout.connect(_join_timeout_check)
	join_result.emit(false, "Connecting...")
	return true

func _join_timeout_check() -> void:
	if not in_lobby and not is_host and multiplayer.multiplayer_peer != null and players.is_empty():
		leave("Timed out waiting for lobby handshake.")

func leave(reason: String = "") -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	is_host = false
	in_lobby = false
	players.clear()
	_stop_discovery()
	if reason != "":
		join_result.emit(false, reason)
	lobby_changed.emit()

func _on_peer_connected(id: int) -> void:
	if is_host:
		_pending_peers[id] = Time.get_ticks_msec()
		get_tree().create_timer(5.0).timeout.connect(_handshake_timeout.bind(id))
	else:
		hello.rpc_id(1, GameConfig.NET_PROTOCOL_VERSION, str(SaveManager.active_profile.get("name", "Player")))

@rpc("any_peer", "call_remote", "reliable")
func hello(proto: int, p_name: String) -> void:
	if not is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if proto != GameConfig.NET_PROTOCOL_VERSION:
		multiplayer.multiplayer_peer.disconnect_peer(sender)
		return
	if int(Time.get_ticks_msec() - int(_last_action_ms.get(sender, 0))) < LOBBY_ACTION_COOLDOWN_MS:
		return
	_last_action_ms[sender] = Time.get_ticks_msec()
	_pending_peers.erase(sender)
	players[sender] = {"name": MathX.sanitize_name(p_name), "ready": false, "racer": "", "chassis": "", "local": false}
	_broadcast_lobby()

@rpc("any_peer", "call_remote", "reliable")
func request_set_ready(ready_state: bool) -> void:
	if not is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender):
		return
	players[sender]["ready"] = bool(ready_state)
	_broadcast_lobby()
	if dedicated and _all_ready() and players.size() >= mini(min_players_to_start, players.size()) and players.size() >= 1:
		call_deferred("_dedicated_launch")

func _all_ready() -> bool:
	for id in players.keys():
		if not bool(players[id]["ready"]):
			return false
	return players.size() > 0

func _dedicated_launch() -> void:
	print("[server] launching race")
	request_start_race()

func set_local_ready(state: bool) -> void:
	if is_host:
		if players.has(1):
			players[1]["ready"] = state
			_broadcast_lobby()
			if dedicated and _all_ready():
				call_deferred("_dedicated_launch")
	elif multiplayer.multiplayer_peer != null:
		request_set_ready.rpc_id(1, state)

func select_racer(racer_id: String) -> void:
	if is_host:
		if players.has(1):
			players[1]["racer"] = racer_id
			_broadcast_lobby()
	elif multiplayer.multiplayer_peer != null:
		request_select_racer.rpc_id(1, racer_id)

@rpc("any_peer", "call_remote", "reliable")
func request_select_racer(racer_id: String) -> void:
	if not is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if players.has(sender):
		players[sender]["racer"] = racer_id
		_broadcast_lobby()

func update_rules(new_rules: Dictionary) -> void:
	if is_host:
		rules = new_rules
		_broadcast_lobby()

func kick(peer_id: int) -> void:
	if is_host and peer_id != 1:
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)

func _broadcast_lobby() -> void:
	lobby_state.rpc(_pack_state())

@rpc("authority", "call_remote", "reliable")
func lobby_state(state: Dictionary) -> void:
	players = state["players"]
	rules = state["rules"]
	in_lobby = true
	if _pending_peers.has(multiplayer.get_unique_id()):
		_pending_peers.erase(multiplayer.get_unique_id())
	join_result.emit(true, "")
	lobby_changed.emit()

func _pack_state() -> Dictionary:
	var packed := {}
	for id in players.keys():
		packed[id] = players[id].duplicate()
	return {"players": packed, "rules": rules.duplicate(), "name": lobby_name, "version": GameConfig.VERSION}

@rpc("any_peer", "call_remote", "reliable")
func request_start_race() -> void:
	pass

func start_race() -> void:
	if not is_host:
		return
	var params: Dictionary = GameState.default_race_params()
	for k in rules.keys():
		params[k] = rules[k]
	params["net_players"] = []
	for id in players.keys():
		if int(id) != 1:
			params["net_players"].append({"peer": int(id), "name": players[id]["name"], "racer": players[id]["racer"], "chassis": players[id]["chassis"]})
	GameState.net_race_seed = randi()
	params["seed"] = GameState.net_race_seed
	net_begin_race.rpc(params)
	_launch_net_race(params)

@rpc("authority", "call_remote", "reliable")
func net_begin_race(params: Dictionary) -> void:
	_launch_net_race(params)

func _launch_net_race(params: Dictionary) -> void:
	race_start_requested.emit(params)

func local_player_entry() -> Dictionary:
	return players.get(1, {})

func _on_connected_ok() -> void:
	hello.rpc_id(1, GameConfig.NET_PROTOCOL_VERSION, str(SaveManager.active_profile.get("name", "Player")))

func _on_connected_fail() -> void:
	join_result.emit(false, "Could not reach host.")
	leave()

func _on_server_disconnected() -> void:
	leave("Host disconnected.")

func _handshake_timeout(id: int) -> void:
	if _pending_peers.has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)

func _on_peer_disconnected(id: int) -> void:
	_pending_peers.erase(id)
	if players.has(id):
		players.erase(id)
		_broadcast_lobby()
	lobby_changed.emit()

func _start_discovery_beacon() -> void:
	_udp_announce = PacketPeerUDP.new()
	_udp_announce.set_broadcast_enabled(true)
	_udp_announce.set_dest_address("255.255.255.255", DISCOVERY_PORT)

func _stop_discovery() -> void:
	if _udp_announce != null:
		_udp_announce.close()
		_udp_announce = null
	if _udp_listen != null:
		_udp_listen.stop()
		_udp_listen = null

func start_listening_for_lobbies() -> void:
	_udp_listen = UDPServer.new()
	_udp_listen.listen(DISCOVERY_PORT)

func stop_listening_for_lobbies() -> void:
	_stop_discovery()

var announce_accum := 0.0

func _process(delta: float) -> void:
	if is_host and _udp_announce != null and in_lobby:
		announce_accum += delta
		if announce_accum >= 1.0:
			announce_accum = 0.0
			_udp_announce.put_var({"tt_lobby": lobby_name, "port": int(rules.get("port", GameConfig.DEFAULT_PORT)), "players": players.size()})
	if _udp_listen != null:
		while _udp_listen.poll() == OK and _udp_listen.is_connection_available():
			var peer := _udp_listen.take_connection()
			var payload: Variant = peer.get_var()
			if payload is Dictionary and payload.has("tt_lobby"):
				discovered_lobbies[peer.get_packet_ip()] = payload
			peer.close()

signal lobby_discovered(ip: String, info: Dictionary)
var discovered_lobbies: Dictionary = {}
