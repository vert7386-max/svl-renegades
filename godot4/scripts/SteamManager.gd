extends Node

# Optional GodotSteam + SteamMultiplayerPeer bridge (zero parse errors when plugin is not installed!).
# Automatically activates Steam Friends Lobby & P2P Overlay Invites once GodotSteam GDExtension
# and SteamMultiplayerPeer GDExtension are placed under res://addons/ and Godot restarts.
# Testing App ID 480 (Spacewar) is read from res://../steam_appid.txt or environment.

signal lobby_created_ok(lobby_id: int)
signal lobby_create_failed(msg: String)
signal lobby_joined_ok(lobby_id: int, owner_steam_id: int)
signal join_invite_received(lobby_id: int, friend_id: int)
signal status_changed(msg: String)

const DEFAULT_APP_ID := "480"

var steam_available := false
var peer_ext_available := false
var steam_ready := false
var steam_id: int = 0
var persona_name := "Player"
var current_lobby_id: int = 0
var pending_join_lobby_id: int = 0
var _steam: Object = null


func _ready() -> void:
	steam_available = Engine.has_singleton("Steam")
	peer_ext_available = ClassDB.class_exists("SteamMultiplayerPeer")
	if not steam_available:
		return

	_steam = Engine.get_singleton("Steam")
	if OS.get_environment("SteamAppId") == "":
		OS.set_environment("SteamAppId", DEFAULT_APP_ID)
	if OS.get_environment("SteamGameId") == "":
		OS.set_environment("SteamGameId", DEFAULT_APP_ID)

	var init_res: Variant = null
	if _steam.has_method("steamInitEx"):
		init_res = _steam.call("steamInitEx")
	elif _steam.has_method("steamInit"):
		init_res = _steam.call("steamInit")

	var ok := false
	if init_res is Dictionary:
		ok = (int((init_res as Dictionary).get("status", 1)) == 0)
		if not ok:
			status_changed.emit("Steam 未启动或初始化失败：%s" % str(init_res.get("verbal", init_res)))
	elif init_res is bool:
		ok = bool(init_res)

	if not ok:
		steam_ready = false
		return

	steam_ready = true
	if _steam.has_method("getSteamID"):
		steam_id = int(_steam.call("getSteamID"))
	if _steam.has_method("getPersonaName"):
		persona_name = String(_steam.call("getPersonaName"))

	if _steam.has_signal("lobby_created"):
		_steam.connect("lobby_created", Callable(self, "_on_lobby_created"))
	if _steam.has_signal("lobby_joined"):
		_steam.connect("lobby_joined", Callable(self, "_on_lobby_joined"))
	if _steam.has_signal("join_requested"):
		_steam.connect("join_requested", Callable(self, "_on_join_requested"))

	# Check if launched straight via Steam "+connect_lobby <id>"
	var args := OS.get_cmdline_args()
	for i in range(args.size() - 1):
		if args[i] == "+connect_lobby":
			pending_join_lobby_id = int(args[i + 1])

	status_changed.emit("Steam 已就绪：%s" % persona_name)


func _process(_delta: float) -> void:
	if steam_ready and _steam != null and _steam.has_method("run_callbacks"):
		_steam.call("run_callbacks")
	elif steam_ready and _steam != null and _steam.has_method("runCallbacks"):
		_steam.call("runCallbacks")


func can_use_steam_p2p() -> bool:
	return steam_ready and peer_ext_available


func create_friends_lobby(max_players := 6) -> bool:
	if not can_use_steam_p2p() or _steam == null:
		status_changed.emit("未检测到 GodotSteam / SteamMultiplayerPeer 插件，请用 ENet 直连或先安装插件")
		return false
	var lob_type := 1 # LOBBY_TYPE_FRIENDS_ONLY
	_steam.call("createLobby", lob_type, max_players)
	status_changed.emit("正在创建 Steam 好友房间…")
	return true


func join_lobby(lobby_id: int) -> bool:
	if not can_use_steam_p2p() or _steam == null:
		return false
	_steam.call("joinLobby", lobby_id)
	status_changed.emit("正在加入 Steam 房间 %d…" % lobby_id)
	return true


func leave_lobby() -> void:
	if steam_ready and _steam != null and current_lobby_id > 0:
		_steam.call("leaveLobby", current_lobby_id)
	current_lobby_id = 0


func open_invite_overlay() -> void:
	if steam_ready and _steam != null and current_lobby_id > 0:
		_steam.call("activateGameOverlayInviteDialog", current_lobby_id)


func make_steam_peer() -> MultiplayerPeer:
	if not peer_ext_available:
		return null
	var obj: Object = ClassDB.instantiate("SteamMultiplayerPeer")
	return obj as MultiplayerPeer


func _on_lobby_created(result: int, lobby_id: int) -> void:
	if result == 1: # Steam Result OK
		current_lobby_id = lobby_id
		if _steam != null and _steam.has_method("setLobbyData"):
			_steam.call("setLobbyData", lobby_id, "game", "SVL_CrimsonManor")
			_steam.call("setLobbyData", lobby_id, "host_name", persona_name)
		lobby_created_ok.emit(lobby_id)
	else:
		lobby_create_failed.emit("Steam 建房失败（代码 %d）" % result)


func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if response == 1: # CHAT_ROOM_ENTER_RESPONSE_SUCCESS
		current_lobby_id = lobby_id
		var owner_id: int = 0
		if _steam != null and _steam.has_method("getLobbyOwner"):
			owner_id = int(_steam.call("getLobbyOwner", lobby_id))
		lobby_joined_ok.emit(lobby_id, owner_id)
	else:
		status_changed.emit("加入 Steam 房间失败（代码 %d）" % response)


func _on_join_requested(lobby_id: int, friend_id: int) -> void:
	pending_join_lobby_id = lobby_id
	join_invite_received.emit(lobby_id, friend_id)
