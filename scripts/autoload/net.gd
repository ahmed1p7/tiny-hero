extends Node
## Net autoload - co-op networking (2..4 players).
##
## Transport A (LAN):  host runs TCPServer+WebSocketPeer.accept_stream on port 7777
##                     and broadcasts presence via UDP 7778 for discovery.
## Transport B (relay): connect to the Node relay (server/relay.js) with a room code.
## Both use the same JSON messages: {t:"hello"} / {t:"welcome"} / {t:"peer"} / {t:"peer_left"}
## and game payloads {t:"snap"|"in"|"ev"}. Host is authoritative for enemies/doors/loot.

enum Role { OFFLINE, HOST, CLIENT }

signal player_list_changed(players: Array)
signal message_received(from_id: String, msg: Dictionary)
signal lobby_state(info: Dictionary)
signal net_error(msg: String)
signal game_discovered(code: String, host_name: String, ip: String, port: int)

const LAN_PORT := 7777
const DISCOVERY_PORT := 7778

var role: int = Role.OFFLINE
var my_id: String = "p1"
var room_code: String = ""
var players: Array = []          # [{id, name, host}]
var transport: String = "lan"    # lan | relay

var _tcp: TCPServer = null
var _udp_broadcaster: PacketPeerUDP = null
var _udp_listener: UDPServer = null
var _relay: WebSocketPeer = null
var _clients: Dictionary = {}    # id -> WebSocketPeer (host only)
var _next_pid: int = 2
var _announce_t: float = 0.0
var _snap_t: float = 0.0
var host_name: String = ""
var my_char: String = "knight"

func is_offline() -> bool:
	return role == Role.OFFLINE

func is_host() -> bool:
	return role != Role.CLIENT    # host authoritatively runs the world; offline too

func player_count() -> int:
	return players.size()

func reset() -> void:
	role = Role.OFFLINE
	for id in _clients.keys():
		_clients[id].close()
	_clients.clear()
	if _tcp != null:
		_tcp.stop()
		_tcp = null
	if _udp_broadcaster != null:
		_udp_broadcaster.close()
		_udp_broadcaster = null
	if _udp_listener != null:
		_udp_listener.stop()
		_udp_listener = null
	if _relay != null and _relay.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_relay.close()
	_relay = null
	players = []
	my_id = "p1"
	room_code = ""

# ================================================================ HOST
func host_game(what_transport: String = "lan") -> void:
	reset()
	my_char = SaveManager.get_setting("last_char", "knight")
	transport = what_transport
	host_name = SaveManager.player_name()
	players = [{"id": "p1", "name": host_name, "host": true}]
	my_id = "p1"
	if transport == "lan":
		_tcp = TCPServer.new()
		if _tcp.listen(LAN_PORT) != OK:
			net_error.emit("listen_failed")
			reset()
			return
		_udp_broadcaster = PacketPeerUDP.new()
		_udp_broadcaster.set_broadcast_enabled(true)
		_udp_broadcaster.set_dest_address("255.255.255.255", DISCOVERY_PORT)
		role = Role.HOST
		lobby_state.emit(lobby_info())
		player_list_changed.emit(players)
	else:
		_relay = WebSocketPeer.new()
		_relay.connect_to_url(relay_url())
		role = Role.HOST
		_awaiting = "create"

var _awaiting: String = ""

# ================================================================ CLIENT
func join_lan(ip: String, port: int = LAN_PORT) -> void:
	reset()
	my_char = SaveManager.get_setting("last_char", "knight")
	transport = "lan"
	host_name = SaveManager.player_name()
	_relay = WebSocketPeer.new()
	_relay.connect_to_url("ws://%s:%d" % [ip, port])
	role = Role.CLIENT
	_awaiting = "hello"

func join_relay(code: String) -> void:
	reset()
	my_char = SaveManager.get_setting("last_char", "knight")
	transport = "relay"
	host_name = SaveManager.player_name()
	room_code = code
	_relay = WebSocketPeer.new()
	_relay.connect_to_url(relay_url())
	role = Role.CLIENT
	_awaiting = "join"

func relay_url() -> String:
	var u := str(SaveManager.get_setting("server_url", "")).strip_edges()
	if u == "":
		return "ws://127.0.0.1:8080"
	if not u.begins_with("ws"):
		u = "ws://" + u
	return u

# ================================================================ messaging
func send_game(d: Dictionary) -> void:
	## Send a game message to the peer group (host: all clients; client: to host relay).
	if role == Role.OFFLINE:
		return
	if role == Role.HOST:
		_host_relay("all", "p1", d)
	else:
		_ws_send({"t": "msg", "to": "all", "d": d})

func send_to_host(d: Dictionary) -> void:
	if role == Role.CLIENT:
		_ws_send({"t": "msg", "to": "host", "d": d})

func _ws_send(msg: Dictionary) -> void:
	if _relay != null and _relay.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_relay.send_text(JSON.stringify(msg))

func _host_relay(to: String, from: String, d: Dictionary) -> void:
	for id in _clients.keys():
		if to == "all" or to == id:
			var p: WebSocketPeer = _clients[id]
			if p.get_ready_state() == WebSocketPeer.STATE_OPEN:
				p.send_text(JSON.stringify({"t": "msg", "from": from, "d": d}))

# ================================================================ polling
func _process(delta: float) -> void:
	if role == Role.OFFLINE:
		_poll_discovery()
		return
	match role:
		Role.HOST:
			_poll_host(delta)
		Role.CLIENT:
			_poll_client(delta)

func _poll_host(delta: float) -> void:
	if transport == "lan":
		if _tcp != null and _tcp.is_listening():
			while _tcp.is_connection_available():
				var stream: StreamPeerTCP = _tcp.accept()
				var ws := WebSocketPeer.new()
				ws.accept_stream(stream)
				var pid := "p%d" % _next_pid
				_next_pid += 1
				_clients[pid] = ws
		# announce for discovery
		_announce_t += delta
		if _announce_t >= 1.0 and _udp_broadcaster != null:
			_announce_t = 0.0
			_udp_broadcaster.send_text("chaos-stone|%s|%s|%d" % [_lobby_code(), host_name, LAN_PORT])
	for id in _clients.keys():
		var ws: WebSocketPeer = _clients[id]
		ws.poll()
		match ws.get_ready_state():
			WebSocketPeer.STATE_OPEN:
				while ws.get_available_packet_count() > 0:
					_host_handle(id, ws.get_packet())
			WebSocketPeer.STATE_CLOSED:
				_clients.erase(id)
				_remove_player(id)
	if _relay != null and transport == "relay":
		_relay.poll()
		if _relay.get_ready_state() == WebSocketPeer.STATE_OPEN and _awaiting != "":
			_ws_send({"t": _awaiting, "name": host_name, "char": my_char})
			_awaiting = ""
		_read_relay_host()
	_handle_lobby_state()

func _read_relay_host() -> void:
	while _relay.get_available_packet_count() > 0:
		var parsed = JSON.parse_string(_relay.get_packet().get_string_from_utf8())
		if parsed is Dictionary:
			_relay_message_host(parsed)

func _relay_message_host(m: Dictionary) -> void:
	match m.get("t", ""):
		"room":
			my_id = str(m.get("id", "p1"))
			room_code = str(m.get("code", ""))
			players = []
			for p in m.get("players", []):
				players.append({"id": p["id"], "name": p.get("name", ""), "host": p.get("host", false)})
			player_list_changed.emit(players)
			lobby_state.emit(lobby_info())
			_awaiting = ""
		"join":
			var pid := str(m.get("id", ""))
			if not _has_player(pid):
				players.append({"id": pid, "name": str(m.get("name", "")), "host": false, "char": str(m.get("char", "knight"))})
				player_list_changed.emit(players)
		"leave":
			_remove_player(str(m.get("id", "")))
		"msg":
			var d = m.get("d", {})
			if d is Dictionary:
				message_received.emit(str(m.get("from", "")), d)
				if role == Role.HOST:
					_ws_send({"t": "msg", "to": "all", "d": d})
		"closed":
			net_error.emit("host_left" if role != Role.HOST else "relay_closed")
			reset()

func _host_handle(from_id: String, packet: PackedByteArray) -> void:
	var parsed = JSON.parse_string(packet.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	match parsed.get("t", ""):
		"hello":
			_add_player(from_id, str(parsed.get("name", "player")), str(parsed.get("char", "knight")))
			_send_to(from_id, {"t": "welcome", "id": from_id, "code": _lobby_code(),
				"players": players})
			_host_relay("all", "p1", {"t": "peer", "id": from_id, "name": str(parsed.get("name", "")), "char": str(parsed.get("char", "knight"))})
		"msg":
			var d = parsed.get("d", {})
			if d is Dictionary:
				message_received.emit(from_id, d)
				if transport == "relay":
					# relay: forward to other members (server handles exclusion of sender? it excludes sender for "all")
					_ws_send({"t": "msg", "to": "all", "d": d})
				else:
					_host_relay("all", from_id, d)
		"ping":
			_send_to(from_id, {"t": "pong"})

func _send_to(id: String, msg: Dictionary) -> void:
	if _clients.has(id):
		var p: WebSocketPeer = _clients[id]
		if p.get_ready_state() == WebSocketPeer.STATE_OPEN:
			p.send_text(JSON.stringify(msg))

func _poll_client(delta: float) -> void:
	if _relay == null:
		return
	_relay.poll()
	match _relay.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			return
		WebSocketPeer.STATE_OPEN:
			if _awaiting != "":
				if transport == "relay":
					_ws_send({"t": _awaiting, "name": host_name, "code": room_code, "char": my_char})
				else:
					_ws_send({"t": "hello", "name": host_name, "char": my_char})
				_awaiting = ""
			while _relay.get_available_packet_count() > 0:
				_client_packet(_relay.get_packet())
		WebSocketPeer.STATE_CLOSED:
			net_error.emit("connection_closed")
			reset()

func _client_packet(packet: PackedByteArray) -> void:
	var parsed = JSON.parse_string(packet.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	match parsed.get("t", ""):
		"welcome":
			my_id = str(parsed.get("id", ""))
			room_code = str(parsed.get("code", ""))
			players = parsed.get("players", [])
			player_list_changed.emit(players)
			_awaiting = ""
		"peer":
			var pid := str(parsed.get("id", ""))
			if not _has_player(pid):
				players.append({"id": pid, "name": str(parsed.get("name", "")), "host": false, "char": str(parsed.get("char", "knight"))})
				player_list_changed.emit(players)
		"peer_left":
			_remove_player(str(parsed.get("id", "")))
		"room":
			players = []
			for p in parsed.get("players", []):
				players.append({"id": p["id"], "name": p.get("name", ""), "host": p.get("host", false)})
			player_list_changed.emit(players)
			lobby_state.emit(lobby_info())
		"msg":
			var d = parsed.get("d", {})
			if d is Dictionary and str(parsed.get("from", "")) != my_id:
				message_received.emit(str(parsed.get("from", "")), d)
		"closed":
			net_error.emit("host_left")
			reset()
	_handle_lobby_state()

# ================================================================ discovery (join screen)
func start_discovery() -> void:
	if _udp_listener == null:
		_udp_listener = UDPServer.new()
		_udp_listener.listen(DISCOVERY_PORT)
	set_process(true)

func stop_discovery() -> void:
	if _udp_listener != null:
		_udp_listener.stop()
		_udp_listener = null

func _ready() -> void:
	set_process(true)

func _poll_discovery() -> void:
	if _udp_listener == null or role != Role.OFFLINE:
		return
	while _udp_listener.is_connection_available():
		if _udp_listener.poll() == OK:
			var pkt: PacketPeerUDP = _udp_listener.take_packet()
			var parts: PackedStringArray = pkt.get_string_from_utf8().split("|")
			if parts.size() == 4 and parts[0] == "chaos-stone":
				game_discovered.emit(parts[1], parts[2], pkt.get_packet_ip(), int(parts[3]))

# ================================================================ helpers
func _handle_lobby_state() -> void:
	pass

func _lobby_code() -> String:
	if room_code != "":
		return room_code
	room_code = str(randi_range(1000, 9999))
	return room_code

func _has_player(pid: String) -> bool:
	for p in players:
		if p["id"] == pid:
			return true
	return false

func _add_player(pid: String, pname: String, pchar: String = "knight") -> void:
	if not _has_player(pid):
		players.append({"id": pid, "name": pname, "host": false, "char": pchar})
		player_list_changed.emit(players)

func _remove_player(pid: String) -> void:
	for i in range(players.size()):
		if players[i]["id"] == pid:
			players.remove_at(i)
			player_list_changed.emit(players)
			return

func lobby_info() -> Dictionary:
	return {"code": _lobby_code() if role == Role.HOST else room_code,
		"transport": transport, "players": players, "role": role}

func player_name_by_id(pid: String) -> String:
	for p in players:
		if p["id"] == pid:
			return p["name"]
	return ""
