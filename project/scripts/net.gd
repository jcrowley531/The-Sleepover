extends Node
## Everything about being connected: Steam lobbies, direct (same network) games, and the messages in a match.
## The host runs the match. Friends send what keys they press and draw what comes back.

signal lobby_changed          # players, status or connection changed
signal match_started
signal roster_changed
signal match_ended(won: bool)
signal closed(reason: String) # the connection ended, with a sentence to show
signal steam_changed

## 480 is Valve's shared test app ("Spacewar"). Put your own App ID here once you have one from Steam.
const STEAM_APP_ID := 480
const PORT := 24580
const MAX_PLAYERS := 8

var mode := ""                 # "", "solo", "direct" or "steam"
var status := ""
var players := {}              # peer id -> {name}
var slots := []                # peer id playing each kid, 0 for a computer kid
var names := []
var running := false
var fill := true               # computer kids join small groups
var inputs := {}               # peer id -> latest input (host only)
var me := {name = "Player"}
var latest := PackedByteArray() # newest match state from the host
var steam: Object = null       # the Steam add-on, or null when Steam is not available
var steam_note := ""
var lobby_id := 0
var _try := 0                  # which connection attempt a timeout belongs to


var room_kind := ""             # the room this night is in
var _rooms := []                # rooms still to come


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connected_to_server.connect(func(): _hello.rpc_id(1, me.name, Updater.build))
	multiplayer.connection_failed.connect(func(): leave("Could not reach that game."))
	multiplayer.server_disconnected.connect(func(): leave("The host left the game."))
	_start_steam()


func is_host() -> bool:
	return mode != "" and multiplayer.is_server()


func my_id() -> int:
	return multiplayer.get_unique_id() if mode != "" and multiplayer.has_multiplayer_peer() else 1


func my_slot() -> int:
	return slots.find(my_id())


# ---- starting and leaving ----

func play_solo() -> void:
	_reset()
	mode = "solo"
	players = {1: me.duplicate()}
	start_match()


func host_direct() -> String:
	_reset()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
		return "Could not open port %d. Is another copy of the game already hosting?" % PORT
	multiplayer.multiplayer_peer = peer
	mode = "direct"
	players = {1: me.duplicate()}
	status = "Friends on your network can join at %s" % " or ".join(local_addresses())
	lobby_changed.emit()
	return ""


func join_direct(address: String) -> String:
	_reset()
	var peer := ENetMultiplayerPeer.new()
	if address.strip_edges() == "" or peer.create_client(address.strip_edges(), PORT) != OK:
		return "Type the host's address, for example 192.168.1.20"
	multiplayer.multiplayer_peer = peer
	mode = "direct"
	status = "Connecting…"
	lobby_changed.emit()
	_give_up_after(8.0)
	return ""


func _give_up_after(seconds: float) -> void:
	_try += 1
	var mine := _try
	await get_tree().create_timer(seconds).timeout
	if mine == _try and mode != "" and players.is_empty():
		leave("Could not reach that game.")


func local_addresses() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)):
			out.append(a)
	return out if not out.is_empty() else ["127.0.0.1"]


func leave(reason := "") -> void:
	if mode == "":
		return
	_reset()
	closed.emit(reason)


func _reset() -> void:
	_try += 1
	mode = ""
	running = false
	players = {}
	inputs = {}
	slots = []
	names = []
	latest = PackedByteArray()
	status = ""
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if lobby_id and steam:
		steam.leaveLobby(lobby_id)
	lobby_id = 0


# ---- lobby ----

## Host only: whether computer kids join a small group.
func set_fill(on: bool) -> void:
	fill = on
	if is_host():
		_share_lobby()


static func clean_name(v: Variant) -> String:
	var s := str(v).strip_edges().replace("\n", " ").left(16)
	return s if s != "" else "Player"


func set_me(change: Dictionary) -> void:
	me.merge(change, true)
	if mode == "":
		return
	if is_host():
		if players.has(1):
			players[1] = me.duplicate()
			_share_lobby()
	elif not players.is_empty():
		_hello.rpc_id(1, me.name, Updater.build)


@rpc("any_peer", "call_remote", "reliable")
func _hello(who: String, version: int) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if version != Updater.build:
		_refused.rpc_id(id, "The host has a different version of the game. Both of you: close it and open it again to update.")
		return
	var is_new := not players.has(id)
	if is_new and players.size() >= MAX_PLAYERS:
		_refused.rpc_id(id, "That game is full.")
		return
	players[id] = {name = clean_name(who)}
	_share_lobby()
	if running and is_new: # watches until Dad is back in bed, then takes over a computer kid
		_begin.rpc_id(id, slots, names, room_kind)


@rpc("authority", "call_remote", "reliable")
func _refused(reason: String) -> void:
	leave(reason)


func _share_lobby() -> void:
	if mode != "solo":
		_lobby.rpc(players, fill)
	lobby_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _lobby(list: Dictionary, with_fill: bool) -> void:
	players = list
	fill = with_fill
	if status == "Connecting…":
		status = ""
	lobby_changed.emit()


func _peer_left(id: int) -> void:
	if not is_host() or not players.has(id):
		return
	players.erase(id)
	inputs.erase(id)
	_share_lobby()
	var k := slots.find(id)
	if k >= 0: # a computer player takes over
		slots[k] = 0
		names[k] = ""
		_send_roster()


# ---- match ----

func start_match() -> void:
	if not is_host():
		return
	if _rooms.is_empty(): # every room comes up once before any repeats, and never twice in a row
		_rooms = Room.KINDS.duplicate()
		_rooms.shuffle()
		if _rooms[-1] == room_kind:
			_rooms.reverse()
	room_kind = _rooms.pop_back()
	slots = players.keys().slice(0, Sim.COUNT)
	while fill and slots.size() < 4: # a sleepover needs at least four
		slots.append(0)
	names = slots.map(func(id): return players[id].name if id != 0 else "")
	inputs = {}
	running = true
	if mode != "solo":
		_begin.rpc(slots, names, room_kind)
	match_started.emit()


## Gives anyone who joined late one of the computer kids still in the game.
func seat_waiting(can_take: Array) -> bool:
	var changed := false
	for id in players.keys():
		if id in slots:
			continue
		for k in can_take:
			if slots[k] == 0:
				slots[k] = id
				names[k] = players[id].name
				changed = true
				break
	return changed


func _send_roster() -> void:
	if mode != "solo":
		_roster.rpc(slots, names)
	roster_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _begin(s: Array, n: Array, where: String) -> void:
	room_kind = where if where in Room.KINDS else "living"
	slots = s
	names = n
	latest = PackedByteArray()
	running = true
	match_started.emit()


@rpc("authority", "call_remote", "reliable")
func _roster(s: Array, n: Array) -> void:
	slots = s
	names = n
	roster_changed.emit()


func send_input(v: PackedFloat32Array) -> void:
	_input_from.rpc_id(1, v)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _input_from(v: PackedFloat32Array) -> void:
	if not is_host() or v.size() != Sim.INPUTS:
		return
	for f in v:
		if not is_finite(f):
			return
	inputs[multiplayer.get_remote_sender_id()] = v


func send_state(bytes: PackedByteArray) -> void:
	if mode != "solo":
		_state.rpc(bytes)


@rpc("authority", "call_remote", "unreliable_ordered")
func _state(bytes: PackedByteArray) -> void:
	latest = bytes


func end_match(won: bool) -> void:
	if mode != "solo":
		_over.rpc(won)
	_over(won)


@rpc("authority", "call_remote", "reliable")
func _over(won: bool) -> void:
	running = false
	match_ended.emit(won)


# ---- Steam ----

func _start_steam() -> void:
	if not Engine.has_singleton("Steam"):
		steam_note = "The Steam add-on is missing from this copy."
		return
	var s := Engine.get_singleton("Steam")
	var r: Dictionary = s.steamInitEx(STEAM_APP_ID, false)
	if r.get("status", 1) != 0:
		steam_note = "Start Steam and sign in, then reopen the game."
		return
	steam = s
	steam_note = ""
	s.initRelayNetworkAccess()
	s.lobby_created.connect(_steam_lobby_created)
	s.lobby_joined.connect(_steam_lobby_joined)
	s.join_requested.connect(func(id: int, _friend: int): join_steam(id))
	me.name = clean_name(s.getPersonaName())
	# started from a Steam invite
	var args := OS.get_cmdline_args()
	var k := args.find("+connect_lobby")
	if k >= 0 and k + 1 < args.size() and int(args[k + 1]) > 0:
		join_steam.call_deferred(int(args[k + 1]))


func _process(_dt: float) -> void:
	if steam:
		steam.run_callbacks()


func host_steam() -> String:
	if not steam:
		return steam_note
	_reset()
	mode = "steam"
	status = "Opening a Steam lobby…"
	steam.createLobby(1, MAX_PLAYERS) # 1 = friends only
	lobby_changed.emit()
	_give_up_after(12.0)
	return ""


func _steam_lobby_created(ok: int, id: int) -> void:
	if mode != "steam":
		return
	if ok != 1:
		leave("Steam could not open a lobby. Check that Steam is online.")
		return
	lobby_id = id
	steam.setLobbyData(id, "game", "the-sleepover")
	steam.setLobbyData(id, "version", str(Updater.build))
	steam.setLobbyJoinable(id, true)
	var peer: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	if peer.create_host(0) != OK:
		leave("Steam could not open a connection.")
		return
	multiplayer.multiplayer_peer = peer
	players = {1: me.duplicate()}
	status = "Your friends can join from Steam or from this game's menu."
	lobby_changed.emit()


func join_steam(id: int) -> void:
	if not steam:
		return
	if mode != "":
		leave("")
	_reset()
	mode = "steam"
	status = "Connecting…"
	steam.joinLobby(id)
	lobby_changed.emit()
	_give_up_after(20.0)


func _steam_lobby_joined(id: int, _permissions: int, _locked: bool, response: int) -> void:
	if mode != "steam" or not players.is_empty() or id == lobby_id:
		return # our own lobby
	var owner_id: int = steam.getLobbyOwner(id)
	if owner_id == steam.getSteamID():
		return
	lobby_id = id
	if response != 1:
		leave("Steam would not let you into that lobby. It may be full or closed.")
		return
	if steam.getLobbyData(id, "game") != "the-sleepover":
		leave("That friend is playing a different game.")
		return
	var peer: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	if peer.create_client(owner_id, 0) != OK:
		leave("Could not reach that game.")
		return
	multiplayer.multiplayer_peer = peer


## Steam friends as {id, name, lobby}. lobby is above 0 when they are in a game that can be joined.
func steam_friends() -> Array:
	var out := []
	if not steam:
		return out
	for i in steam.getFriendCount(4): # 4 = regular friends
		var id: int = steam.getFriendByIndex(i, 4)
		if steam.getFriendPersonaState(id) == 0:
			continue # offline
		var game: Dictionary = steam.getFriendGamePlayed(id)
		var lobby := 0
		if game.get("id", 0) == STEAM_APP_ID and typeof(game.get("lobby")) == TYPE_INT:
			lobby = game.lobby
		out.append({id = id, name = steam.getFriendPersonaName(id), lobby = lobby})
	out.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0)
	return out


func invite(friend_id: int) -> void:
	if steam and lobby_id:
		steam.inviteUserToLobby(lobby_id, friend_id)
