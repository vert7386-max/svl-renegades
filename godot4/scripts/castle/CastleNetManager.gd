class_name CastleNetManager
extends Node

# Dual-backend Listen-Server (Host-Authoritative) Multiplayer Manager for Crimson Manor!
# Works immediately with ENetMultiplayerPeer (127.0.0.1 / LAN / Tailscale) AND seamlessly
# supports SteamMultiplayerPeer (Friends Lobby + Overlay Invite, AppID 480) once GodotSteam is installed.
#
# All RPCs live on this node ("CastleNetManager") so node paths are 100% identical across Host & Clients.

signal net_state_changed()
signal lobby_updated(players_dict: Dictionary)
signal status_msg(msg: String)
signal match_started(cfg: Dictionary)
signal match_ended(hunter_win: bool, summary: Dictionary)
signal door_synced(door_id: String, is_open: bool)
signal light_synced(idx: int, is_on: bool)
signal spot_anim_synced(spot_id: String, is_open: bool)
signal hide_result_received(ok: bool, spot_id: String, msg: String)
signal noise_synced(pos: Vector3, radius: float, kind: String, col: Color, origin_peer: int)
signal bell_synced()
signal lightning_synced()
signal hammer_fx_synced(attacker_peer: int, phase: String, impact_pos: Vector3)
signal rush_fx_synced(peer_id: int)
signal player_hit_synced(victim_peer: int, attacker_peer: int, hearts_left: int, caught: bool)
signal ai_snapshot_received(ai_list: Array)
signal clock_synced(time_left: float, prep_timer: float, caught_count: int, total_targets: int)

const DEFAULT_PORT := 28475
const MAX_PLAYERS := 6
const SNAP_INTERVAL := 0.05   # 20 Hz transform/anim sync
const AI_SYNC_INTERVAL := 0.08 # 12.5 Hz host-authoritative AI sync
const CLOCK_INTERVAL := 0.45

var online := false
var backend := "none" # "none" | "enet" | "steam"
var in_match := false
var fill_ai := true
var players: Dictionary = {} # peer_id: int -> player dict
var spot_occupants: Dictionary = {} # spot_id: String -> peer_id: int
var remote_rigs: Dictionary = {} # peer_id: int -> actor rig dict from CastleMaskedActors
var remote_markers: Dictionary = {} # peer_id: int -> MeshInstance3D role marker
var remote_container: Node3D
var local_name := "玩家"

# References injected by VampireCastleShowcase / CastleHuntController
var walker: CastleWalker
var hunt: CastleHuntController
var get_doors_cb: Callable
var get_lights_cb: Callable

var _snap_t := 0.0
var _ai_t := 0.0
var _clock_t := 0.0
var _peer_hammer_timers: Dictionary = {} # attacker_peer -> {t, slam_done, hit_ids, origin, yaw}
var _peer_rush_cds: Dictionary = {}      # peer_id -> remaining cd sec
var _peer_rush_active: Dictionary = {}   # peer_id -> remaining active sec
var _guest_masks: Array[String] = ["plague_doctor", "porcelain_doll", "ram_carved", "silver_masque"]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var sm := get_node_or_null("/root/SteamManager")
	if sm != null:
		local_name = String(sm.get("persona_name"))
		if sm.has_signal("lobby_created_ok"):
			sm.connect("lobby_created_ok", Callable(self, "_on_steam_lobby_created"))
		if sm.has_signal("lobby_joined_ok"):
			sm.connect("lobby_joined_ok", Callable(self, "_on_steam_lobby_joined"))
		if sm.has_signal("join_invite_received"):
			sm.connect("join_invite_received", Callable(self, "_on_steam_invite_received"))
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func setup(p_host: Node3D, p_walker: CastleWalker, p_hunt: CastleHuntController, p_get_doors: Callable, p_get_lights: Callable) -> void:
	walker = p_walker; hunt = p_hunt
	get_doors_cb = p_get_doors; get_lights_cb = p_get_lights
	remote_container = Node3D.new(); remote_container.name = "RemotePlayers"
	p_host.add_child(remote_container)
	# Default sensible unique player name for local dual-instance testing
	if local_name == "Player" or local_name == "":
		local_name = "猎夜者_%d" % (OS.get_process_id() % 900 + 100)


# ---------- Connection API (ENet & Steam P2P) ----------

func host_enet(port := DEFAULT_PORT, pname := "") -> Error:
	leave_session(false)
	if pname != "": local_name = pname
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		status_msg.emit("ENet 建房失败（端口 %d 可能被占用，err=%d）" % [port, err])
		return err
	multiplayer.multiplayer_peer = peer
	online = true; backend = "enet"; in_match = false
	_register_player(1, local_name, "hunter")
	status_msg.emit("已建立 ENet 房间（端口 %d）· 等待朋友加入…" % port)
	net_state_changed.emit()
	lobby_updated.emit(players)
	return OK


func join_enet(ip := "127.0.0.1", port := DEFAULT_PORT, pname := "") -> Error:
	leave_session(false)
	if pname != "": local_name = pname
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip.strip_edges(), port)
	if err != OK:
		status_msg.emit("ENet 连接失败（err=%d）" % err)
		return err
	multiplayer.multiplayer_peer = peer
	online = true; backend = "enet"; in_match = false
	status_msg.emit("正在连接 %s:%d …" % [ip.strip_edges(), port])
	net_state_changed.emit()
	return OK


func host_steam(pname := "") -> bool:
	var sm := get_node_or_null("/root/SteamManager")
	if sm == null or not bool(sm.call("can_use_steam_p2p")):
		status_msg.emit("未安装 GodotSteam / SteamMultiplayerPeer 插件，请先在 AssetLib 安装或使用 ENet 直连")
		return false
	leave_session(false)
	if pname != "": local_name = pname
	return bool(sm.call("create_friends_lobby", MAX_PLAYERS))


func join_steam_lobby(lobby_id: int, pname := "") -> bool:
	var sm := get_node_or_null("/root/SteamManager")
	if sm == null or not bool(sm.call("can_use_steam_p2p")):
		return false
	leave_session(false)
	if pname != "": local_name = pname
	return bool(sm.call("join_lobby", lobby_id))


func open_steam_invite() -> void:
	var sm := get_node_or_null("/root/SteamManager")
	if sm != null and sm.has_method("open_invite_overlay"):
		sm.call("open_invite_overlay")


func leave_session(emit_toast := true) -> void:
	if backend == "steam":
		var sm := get_node_or_null("/root/SteamManager")
		if sm != null and sm.has_method("leave_lobby"):
			sm.call("leave_lobby")
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	_clear_remote_rigs()
	players.clear()
	spot_occupants.clear()
	_peer_hammer_timers.clear()
	_peer_rush_cds.clear()
	_peer_rush_active.clear()
	online = false; backend = "none"; in_match = false
	if emit_toast:
		status_msg.emit("已退出联机房间")
	net_state_changed.emit()
	lobby_updated.emit(players)


func is_online() -> bool:
	return online and multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED


func is_host() -> bool:
	if not is_online(): return true
	return multiplayer.is_server()


func local_peer_id() -> int:
	if not is_online(): return 1
	return multiplayer.get_unique_id()


func get_local_role() -> String:
	var lid := local_peer_id()
	if players.has(lid):
		return String((players[lid] as Dictionary).get("role", "hider"))
	return "hunter" if (hunt != null and hunt.mode == "hunter") else "hider"


# ---------- Steam Callbacks ----------

func _on_steam_lobby_created(lobby_id: int) -> void:
	var sm := get_node_or_null("/root/SteamManager")
	if sm == null: return
	var peer: MultiplayerPeer = sm.call("make_steam_peer")
	if peer == null:
		status_msg.emit("SteamMultiplayerPeer 创建失败")
		return
	var err := int(peer.call("create_host", 0))
	if err != OK:
		status_msg.emit("Steam P2P 建房失败（err=%d）" % err)
		return
	multiplayer.multiplayer_peer = peer
	online = true; backend = "steam"; in_match = false
	_register_player(1, local_name, "hunter")
	status_msg.emit("Steam 房间已创建（ID:%d）· 正在打开好友邀请！" % lobby_id)
	sm.call("open_invite_overlay")
	net_state_changed.emit()
	lobby_updated.emit(players)


func _on_steam_lobby_joined(lobby_id: int, owner_steam_id: int) -> void:
	var sm := get_node_or_null("/root/SteamManager")
	if sm == null or owner_steam_id <= 0: return
	if owner_steam_id == int(sm.get("steam_id")):
		return # Host already created server peer
	var peer: MultiplayerPeer = sm.call("make_steam_peer")
	if peer == null: return
	var err := int(peer.call("create_client", owner_steam_id, 0))
	if err != OK:
		status_msg.emit("Steam P2P 连接房主失败（err=%d）" % err)
		return
	multiplayer.multiplayer_peer = peer
	online = true; backend = "steam"; in_match = false
	status_msg.emit("已通过 Steam 加入房间 %d · 等待连接…" % lobby_id)
	net_state_changed.emit()


func _on_steam_invite_received(lobby_id: int, _friend_id: int) -> void:
	join_steam_lobby(lobby_id, local_name)


# ---------- Multiplayer Signals ----------

func _on_peer_connected(id: int) -> void:
	if not is_host(): return
	# Default second player to hider so 2 friends immediately get Hunter vs Hider!
	var role := "hider" if _count_role("hunter") >= 1 else "hunter"
	_register_player(id, "玩家_%d" % id, role)
	_broadcast_lobby()
	# Send current door states & lights snapshot to late joiner
	if get_doors_cb.is_valid():
		var ds: Dictionary = get_doors_cb.call()
		for did in ds.keys():
			rpc_id(id, "_rpc_sync_door", String(did), bool(ds[did]))
	status_msg.emit("玩家 %d 已加入房间！" % id)


func _on_peer_disconnected(id: int) -> void:
	_remove_remote_rig(id)
	if players.has(id):
		var nm := String((players[id] as Dictionary).get("name", str(id)))
		players.erase(id)
		# Release any hiding spot lock held by disconnected player
		for sid in spot_occupants.keys():
			if int(spot_occupants[sid]) == id:
				spot_occupants.erase(sid)
				if is_host(): rpc("_rpc_spot_anim", String(sid), false)
		status_msg.emit("%s 已离开房间" % nm)
	_peer_hammer_timers.erase(id)
	_peer_rush_cds.erase(id)
	_peer_rush_active.erase(id)
	if is_host():
		_broadcast_lobby()
	lobby_updated.emit(players)


func _on_connected_to_server() -> void:
	status_msg.emit("已连上房主！正在同步大厅…")
	rpc_id(1, "_rpc_register_name", local_name)
	net_state_changed.emit()


func _on_connection_failed() -> void:
	status_msg.emit("连接房主失败，请确认 IP / 端口 / 组网状态")
	leave_session(false)


func _on_server_disconnected() -> void:
	status_msg.emit("房主已关闭房间")
	leave_session(false)


func _count_role(r: String) -> int:
	var c := 0
	for k in players.keys():
		if String((players[k] as Dictionary).get("role", "")) == r: c += 1
	return c


func _register_player(pid: int, pname: String, role: String) -> void:
	var mid: String = "iron_hunter" if role == "hunter" else _guest_masks[pid % _guest_masks.size()]
	players[pid] = {
		"id": pid, "name": pname, "role": role, "mask_id": mid,
		"pos": Vector3(0.0, CastleLayout.HALL_Y, 5.2), "yaw": PI,
		"anim": "idle", "phase": 0.0, "swing_u": -1.0,
		"rush": false, "climbing": false, "hiding": false, "hide_spot_id": "",
		"hearts": CastleHuntController.MAX_HEARTS, "caught": false,
		"target_pos": Vector3(0.0, CastleLayout.HALL_Y, 5.2), "target_yaw": PI,
	}


func _broadcast_lobby() -> void:
	if not is_host() or not is_online(): return
	var clean := {}
	for k in players.keys():
		var pd: Dictionary = players[k]
		clean[k] = {
			"id": int(pd["id"]), "name": String(pd["name"]),
			"role": String(pd["role"]), "mask_id": String(pd["mask_id"]),
		}
	rpc("_rpc_lobby_sync", clean, fill_ai)


# ---------- Lobby & Match Control API ----------

func toggle_local_role() -> void:
	if not is_online(): return
	var lid := local_peer_id()
	if is_host():
		_do_toggle_role(lid)
	else:
		rpc_id(1, "_rpc_req_toggle_role")


func _do_toggle_role(pid: int) -> void:
	if not players.has(pid): return
	var pd: Dictionary = players[pid]
	var nr := "hider" if String(pd["role"]) == "hunter" else "hunter"
	pd["role"] = nr
	pd["mask_id"] = "iron_hunter" if nr == "hunter" else _guest_masks[pid % _guest_masks.size()]
	_broadcast_lobby()


func set_fill_ai(v: bool) -> void:
	fill_ai = v
	if is_host() and is_online():
		_broadcast_lobby()


func host_start_match() -> void:
	if not is_online() or not is_host(): return
	var h_spawns := [Vector3(0.0, CastleLayout.HALL_Y, 5.2), Vector3(13.8, CastleLayout.HALL_Y, -9.2)]
	var p_spawns := [
		Vector3(-12.8, CastleLayout.HALL_Y, 3.2),
		Vector3(-13.8, CastleLayout.HALL_Y, -4.6),
		Vector3(12.8, CastleLayout.HALL_Y, 3.8),
		Vector3(-5.8, CastleLayout.BED_Y, 6.0),
		Vector3(0.0, CastleLayout.HALL_Y, 2.0),
	]
	var hi := 0; var pi := 0
	var assigns := {}
	var has_human_hunter := false
	for k in players.keys():
		var pd: Dictionary = players[k]
		var r := String(pd["role"])
		var sp: Vector3 = h_spawns[hi % h_spawns.size()] if r == "hunter" else p_spawns[pi % p_spawns.size()]
		if r == "hunter": hi += 1; has_human_hunter = true
		else: pi += 1
		pd["pos"] = sp; pd["target_pos"] = sp; pd["yaw"] = PI
		pd["hiding"] = false; pd["hide_spot_id"] = ""
		pd["caught"] = false; pd["hearts"] = CastleHuntController.MAX_HEARTS
		pd["rush"] = false; pd["climbing"] = false; pd["swing_u"] = -1.0
		assigns[k] = {"role": r, "mask_id": String(pd["mask_id"]), "spawn": sp, "yaw": PI}

	spot_occupants.clear()
	_peer_hammer_timers.clear()
	_peer_rush_cds.clear()
	_peer_rush_active.clear()
	var cfg := {
		"duration": CastleHuntController.ROUND_DURATION,
		"prep": 10.0 if has_human_hunter else 8.0,
		"fill_ai": fill_ai,
		"has_human_hunter": has_human_hunter,
		"assigns": assigns,
		"seed": int(Time.get_ticks_msec()),
	}
	rpc("_rpc_start_match", cfg)


# ---------- Per-Frame Sync Step ----------

func _process(delta: float) -> void:
	if not is_online() or walker == null:
		return

	# 1. Interpolate remote player avatars & animate hammer swings / ladder climbs!
	var now_sec := Time.get_ticks_msec() * 0.001
	var lid := local_peer_id()
	var local_role := get_local_role()
	for k in players.keys():
		var pid: int = int(k)
		if pid == lid: continue
		var pd: Dictionary = players[pid]
		_ensure_remote_rig(pid, pd)
		var rig: Dictionary = remote_rigs.get(pid, {})
		if rig.is_empty(): continue
		var rn: Node3D = rig["root"]
		# Hide caught/hiding remote players (especially from opposing hunter!)
		var show_r := (not bool(pd["caught"])) and (not bool(pd["hiding"]))
		rn.visible = show_r
		var mk: MeshInstance3D = remote_markers.get(pid)
		if mk != null:
			# Only show cyan ally marker to fellow hiders; crimson ring always visible on hunters!
			var p_is_h := (String(pd["role"]) == "hunter")
			mk.visible = show_r and (p_is_h or local_role != "hunter")
		if show_r:
			pd["pos"] = (pd["pos"] as Vector3).lerp(pd["target_pos"] as Vector3, clampf(delta * 14.0, 0.0, 1.0))
			pd["yaw"] = lerp_angle(float(pd["yaw"]), float(pd["target_yaw"]), clampf(delta * 14.0, 0.0, 1.0))
			rn.position = pd["pos"]
			rn.rotation.y = float(pd["yaw"])
			var ast := String(pd["anim"])
			var sw := float(pd["swing_u"])
			CastleMaskedActors.animate_actor(rig, ast, float(pd["phase"]), now_sec, 0.0, -1.0 if ast == "climb" else sw)
			var lspot: SpotLight3D = rig.get("lantern_spot")
			if lspot != null:
				lspot.light_energy = 13.5 if bool(pd["rush"]) else 7.8

	# 2. Send local state snapshot at 20 Hz
	_snap_t += delta
	if _snap_t >= SNAP_INTERVAL:
		_snap_t = 0.0
		var l_anim := "climb" if walker.is_climbing else ("run" if walker.get_speed() > 3.2 else ("walk" if walker.get_speed() > 0.25 else "idle"))
		var l_ph := walker.climb_phase if walker.is_climbing else walker._stride_phase
		var l_sw := (clampf(hunt.hammer_timer / CastleHuntController.HAMMER_TOTAL, 0.0, 1.0) if (hunt != null and hunt.hammer_timer >= 0.0) else -1.0)
		var l_rush := (hunt != null and hunt.rush_timer > 0.0)
		if is_host():
			_update_local_host_state(walker.world_pos, walker.facing_yaw, l_anim, l_ph, l_sw, l_rush, walker.is_climbing)
			_broadcast_remote_snapshots()
		else:
			rpc_id(1, "_rpc_client_state", walker.world_pos, walker.facing_yaw, l_anim, l_ph, l_sw, l_rush, walker.is_climbing)

	# 3. Host-only authoritative hammer windows, rush CDs, AI sync & clock sync
	if is_host() and in_match:
		_step_host_combat(delta)
		_ai_t += delta
		if _ai_t >= AI_SYNC_INTERVAL and hunt != null:
			_ai_t = 0.0
			_broadcast_ai_snapshot()
		_clock_t += delta
		if _clock_t >= CLOCK_INTERVAL and hunt != null:
			_clock_t = 0.0
			rpc("_rpc_clock_sync", hunt.time_left, hunt.prep_timer, hunt.caught_count, hunt.total_targets)


func _update_local_host_state(pos: Vector3, yaw: float, anim: String, ph: float, sw: float, rush: bool, climb: bool) -> void:
	if not players.has(1): return
	var pd: Dictionary = players[1]
	pd["pos"] = pos; pd["target_pos"] = pos; pd["yaw"] = yaw; pd["target_yaw"] = yaw
	pd["anim"] = anim; pd["phase"] = ph; pd["swing_u"] = sw; pd["rush"] = rush; pd["climbing"] = climb


func _broadcast_remote_snapshots() -> void:
	# Privacy filter: NEVER send a hiding player's coordinates to opposing hunter peers!
	for target_k in players.keys():
		var tpid: int = int(target_k)
		if tpid == 1: continue
		var target_is_hunter := (String((players[tpid] as Dictionary).get("role", "")) == "hunter")
		var pack := []
		for k in players.keys():
			var pid: int = int(k)
			if pid == tpid: continue
			var pd: Dictionary = players[pid]
			var hide := bool(pd["hiding"])
			var pos_out: Vector3 = Vector3(0.0, -50.0, 0.0) if (hide and target_is_hunter and String(pd["role"]) != "hunter") else (pd["pos"] as Vector3)
			pack.append([pid, pos_out, float(pd["yaw"]), String(pd["anim"]), float(pd["phase"]), float(pd["swing_u"]), bool(pd["rush"]), bool(pd["climbing"]), hide, bool(pd["caught"])])
		rpc_id(tpid, "_rpc_snapshot_batch", pack)


func _broadcast_ai_snapshot() -> void:
	if hunt == null: return
	var arr := []
	for i in range(hunt.actors.size()):
		var a: Dictionary = hunt.actors[i]
		var st := String(a["state"])
		var ast := "climb" if (a.get("climb_lad", null) != null) else ("run" if st in ["flee", "chase", "run_to_hide"] else ("startled" if st == "startled" else "walk"))
		var sw := -1.0
		var st_t := float(a.get("swing_t", -1.0))
		if st_t >= 0.0: sw = clampf(st_t / CastleHuntController.HAMMER_TOTAL, 0.0, 1.0)
		arr.append([i, a["pos"], float(a["yaw"]), ast, float(a["phase"]), sw, st == "hidden", bool(a["caught"])])
	rpc("_rpc_ai_snapshot", arr)


func _step_host_combat(delta: float) -> void:
	for k in _peer_rush_active.keys():
		_peer_rush_active[k] = maxf(0.0, float(_peer_rush_active[k]) - delta)
		if float(_peer_rush_active[k]) <= 0.0:
			_peer_rush_cds[k] = CastleHuntController.RUSH_COOLDOWN
			_peer_rush_active.erase(k)
	for k in _peer_rush_cds.keys():
		_peer_rush_cds[k] = maxf(0.0, float(_peer_rush_cds[k]) - delta)
		if float(_peer_rush_cds[k]) <= 0.0:
			_peer_rush_cds.erase(k)

	var done_ids: Array = []
	for ak in _peer_hammer_timers.keys():
		var aid: int = int(ak)
		var st: Dictionary = _peer_hammer_timers[aid]
		st["t"] = float(st["t"]) + delta
		var ht: float = float(st["t"])
		# Track attacker live position while swinging (move-while-swinging!)
		if players.has(aid):
			st["origin"] = (players[aid] as Dictionary)["pos"]
			st["yaw"] = (players[aid] as Dictionary)["yaw"]
		if ht >= CastleHuntController.HAMMER_WINDUP and not bool(st["slam_done"]):
			st["slam_done"] = true
			var fwd := Vector3(sin(float(st["yaw"])), 0.0, cos(float(st["yaw"])))
			var imp: Vector3 = (st["origin"] as Vector3) + fwd * 1.45
			rpc("_rpc_hammer_fx", aid, "slam", imp)
		if ht >= CastleHuntController.HAMMER_WINDUP and ht <= CastleHuntController.HAMMER_ACTIVE_END:
			_host_check_hammer_hits(aid, st)
		if ht >= CastleHuntController.HAMMER_TOTAL:
			done_ids.append(aid)
	for d_id in done_ids:
		_peer_hammer_timers.erase(d_id)

	# Check match win condition: all human hiders + AI guests caught!
	if hunt != null and in_match and not hunt.round_over:
		var alive_hiders := 0
		for k in players.keys():
			var pd: Dictionary = players[k]
			if String(pd["role"]) == "hider" and not bool(pd["caught"]):
				alive_hiders += 1
		for a in hunt.actors:
			if String(a["role"]) in ["guest", "peer"] and not bool(a["caught"]):
				alive_hiders += 1
		if alive_hiders == 0 and (players.size() > 1 or not hunt.actors.is_empty()):
			_host_finish_match(true)


func _host_check_hammer_hits(attacker_id: int, st: Dictionary) -> void:
	var origin: Vector3 = st["origin"]
	var yaw: float = float(st["yaw"])
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var hits: Dictionary = st["hit_ids"]
	# 1. Human hider players
	for k in players.keys():
		var vid: int = int(k)
		if vid == attacker_id or hits.has("p_" + str(vid)): continue
		var vd: Dictionary = players[vid]
		if String(vd["role"]) != "hider" or bool(vd["caught"]) or bool(vd["hiding"]): continue
		var vp: Vector3 = vd["target_pos"]
		var to_v := vp - origin; to_v.y = 0.0
		var in_arc := (to_v.length() < 1.25) or (fwd.dot(to_v.normalized()) >= CastleHuntController.HAMMER_ARC_DOT)
		if origin.distance_to(vp) <= CastleHuntController.HAMMER_RANGE and absf(vp.y - origin.y) <= 2.35 and in_arc:
			hits["p_" + str(vid)] = true
			vd["hearts"] = maxi(0, int(vd["hearts"]) - 1)
			var is_caught := (int(vd["hearts"]) <= 0)
			if is_caught: vd["caught"] = true
			rpc("_rpc_player_hit", vid, attacker_id, int(vd["hearts"]), is_caught)
	# 2. Smash occupied hiding spots open!
	for sid_k in spot_occupants.keys():
		var sid: String = String(sid_k)
		if hits.has("s_" + sid): continue
		var sp := _find_spot(sid)
		if sp.is_empty(): continue
		var spp: Vector3 = sp["pos"]
		var to_s := spp - origin; to_s.y = 0.0
		if spp.distance_to(origin) <= 2.40 and absf(spp.y - origin.y) <= 1.85 and (to_s.length() < 1.15 or fwd.dot(to_s.normalized()) >= 0.35):
			hits["s_" + sid] = true
			var occ_pid: int = int(spot_occupants[sid])
			spot_occupants.erase(sid)
			if players.has(occ_pid):
				players[occ_pid]["hiding"] = false
				players[occ_pid]["hide_spot_id"] = ""
			rpc("_rpc_spot_anim", sid, true)
			rpc_id(occ_pid, "_rpc_hide_result", false, sid, "你的藏身点被猎手一锤砸开了！快跑！")
	# 3. AI guests/peers
	if hunt != null:
		for i in range(hunt.actors.size()):
			var a: Dictionary = hunt.actors[i]
			if not (String(a["role"]) in ["guest", "peer"]) or bool(a["caught"]) or hits.has("a_" + str(i)): continue
			if String(a["state"]) == "hidden": continue
			var ap: Vector3 = a["pos"]
			var to_a := ap - origin; to_a.y = 0.0
			var a_arc := (to_a.length() < 1.25) or (fwd.dot(to_a.normalized()) >= CastleHuntController.HAMMER_ARC_DOT)
			if origin.distance_to(ap) <= CastleHuntController.HAMMER_RANGE and absf(ap.y - origin.y) <= 2.35 and a_arc:
				hits["a_" + str(i)] = true
				hunt.call("_catch_actor", a)


func _host_finish_match(hunter_win: bool) -> void:
	in_match = false
	var summary := {
		"elapsed": hunt.elapsed if hunt != null else 0.0,
		"caught": hunt.caught_count if hunt != null else 0,
		"total": hunt.total_targets if hunt != null else 0,
	}
	rpc("_rpc_match_end", hunter_win, summary)


func _find_spot(sid: String) -> Dictionary:
	for sp in CastleLayout.get_hiding_spots():
		if String(sp["id"]) == sid: return sp
	return {}


# ---------- Client Request Helpers (called by Showcase / HuntController) ----------

func send_toggle_door(door_id: String, new_open: bool) -> void:
	if not is_online(): return
	if is_host(): rpc("_rpc_sync_door", door_id, new_open)
	else: rpc_id(1, "_rpc_req_door", door_id, new_open)

func send_toggle_light(idx: int, new_on: bool) -> void:
	if not is_online(): return
	if is_host(): rpc("_rpc_sync_light", idx, new_on)
	else: rpc_id(1, "_rpc_req_light", idx, new_on)

func send_hide_enter(spot_id: String) -> void:
	if not is_online(): return
	if is_host(): _handle_req_hide_enter(1, spot_id)
	else: rpc_id(1, "_rpc_req_hide_enter", spot_id)

func send_hide_exit(spot_id: String) -> void:
	if not is_online(): return
	if is_host(): _handle_req_hide_exit(1, spot_id)
	else: rpc_id(1, "_rpc_req_hide_exit", spot_id)

func send_hammer_swing(origin: Vector3, yaw: float) -> void:
	if not is_online(): return
	if is_host(): _handle_req_hammer(1, origin, yaw)
	else: rpc_id(1, "_rpc_req_hammer", origin, yaw)

func send_blood_rush() -> void:
	if not is_online(): return
	if is_host(): _handle_req_rush(1)
	else: rpc_id(1, "_rpc_req_rush")

func send_noise(pos: Vector3, radius: float, kind: String, col: Color) -> void:
	if not is_online(): return
	if is_host(): rpc("_rpc_noise", pos, radius, kind, col, 1)
	else: rpc_id(1, "_rpc_req_noise", pos, radius, kind, col)

func send_ring_bell() -> void:
	if not is_online(): return
	if is_host(): rpc("_rpc_ring_bell")
	else: rpc_id(1, "_rpc_req_bell")

func send_lightning() -> void:
	if is_online() and is_host():
		rpc("_rpc_lightning")


# ---------- RPC Endpoints ----------

@rpc("any_peer", "reliable")
func _rpc_register_name(pname: String) -> void:
	if not is_host(): return
	var sid := multiplayer.get_remote_sender_id()
	if players.has(sid):
		players[sid]["name"] = pname.left(20)
		_broadcast_lobby()

@rpc("any_peer", "reliable")
func _rpc_req_toggle_role() -> void:
	if not is_host(): return
	_do_toggle_role(multiplayer.get_remote_sender_id())

@rpc("authority", "call_local", "reliable")
func _rpc_lobby_sync(clean_dict: Dictionary, p_fill_ai: bool) -> void:
	fill_ai = p_fill_ai
	for k in clean_dict.keys():
		var pid: int = int(k)
		var info: Dictionary = clean_dict[k]
		if not players.has(pid):
			_register_player(pid, String(info["name"]), String(info["role"]))
		else:
			players[pid]["name"] = String(info["name"])
			players[pid]["role"] = String(info["role"])
			players[pid]["mask_id"] = String(info["mask_id"])
	lobby_updated.emit(players)

@rpc("authority", "call_local", "reliable")
func _rpc_start_match(cfg: Dictionary) -> void:
	in_match = true
	var assigns: Dictionary = cfg["assigns"]
	for k in assigns.keys():
		var pid: int = int(k)
		if players.has(pid):
			var a: Dictionary = assigns[k]
			players[pid]["role"] = String(a["role"])
			players[pid]["mask_id"] = String(a["mask_id"])
			players[pid]["pos"] = a["spawn"]
			players[pid]["target_pos"] = a["spawn"]
			players[pid]["hiding"] = false
			players[pid]["caught"] = false
			players[pid]["hearts"] = CastleHuntController.MAX_HEARTS
	match_started.emit(cfg)

@rpc("any_peer", "unreliable_ordered")
func _rpc_client_state(pos: Vector3, yaw: float, anim: String, ph: float, sw: float, rush: bool, climb: bool) -> void:
	if not is_host(): return
	var sid := multiplayer.get_remote_sender_id()
	if not players.has(sid): return
	var pd: Dictionary = players[sid]
	pd["target_pos"] = pos; pd["target_yaw"] = yaw
	pd["anim"] = anim; pd["phase"] = ph; pd["swing_u"] = sw; pd["rush"] = rush; pd["climbing"] = climb

@rpc("authority", "unreliable_ordered")
func _rpc_snapshot_batch(pack: Array) -> void:
	for row_raw in pack:
		var row: Array = row_raw
		var pid: int = int(row[0])
		if not players.has(pid): continue
		var pd: Dictionary = players[pid]
		pd["target_pos"] = row[1]; pd["target_yaw"] = float(row[2])
		pd["anim"] = String(row[3]); pd["phase"] = float(row[4])
		pd["swing_u"] = float(row[5]); pd["rush"] = bool(row[6])
		pd["climbing"] = bool(row[7]); pd["hiding"] = bool(row[8]); pd["caught"] = bool(row[9])

@rpc("authority", "unreliable_ordered")
func _rpc_ai_snapshot(arr: Array) -> void:
	if not is_host():
		ai_snapshot_received.emit(arr)

@rpc("authority", "unreliable_ordered")
func _rpc_clock_sync(tl: float, pt: float, cc: int, tot: int) -> void:
	if not is_host():
		clock_synced.emit(tl, pt, cc, tot)

@rpc("any_peer", "reliable")
func _rpc_req_door(door_id: String, new_open: bool) -> void:
	if is_host(): rpc("_rpc_sync_door", door_id, new_open)

@rpc("authority", "call_local", "reliable")
func _rpc_sync_door(door_id: String, is_open: bool) -> void:
	door_synced.emit(door_id, is_open)

@rpc("any_peer", "reliable")
func _rpc_req_light(idx: int, new_on: bool) -> void:
	if is_host(): rpc("_rpc_sync_light", idx, new_on)

@rpc("authority", "call_local", "reliable")
func _rpc_sync_light(idx: int, is_on: bool) -> void:
	light_synced.emit(idx, is_on)

@rpc("any_peer", "reliable")
func _rpc_req_hide_enter(spot_id: String) -> void:
	if is_host(): _handle_req_hide_enter(multiplayer.get_remote_sender_id(), spot_id)

func _handle_req_hide_enter(pid: int, spot_id: String) -> void:
	if spot_occupants.has(spot_id) and int(spot_occupants[spot_id]) != pid:
		rpc_id(pid, "_rpc_hide_result", false, spot_id, "里面已经有人躲着了！")
		return
	spot_occupants[spot_id] = pid
	if players.has(pid):
		players[pid]["hiding"] = true; players[pid]["hide_spot_id"] = spot_id
	rpc("_rpc_spot_anim", spot_id, true)
	if pid == 1: hide_result_received.emit(true, spot_id, "")
	else: rpc_id(pid, "_rpc_hide_result", true, spot_id, "")

@rpc("any_peer", "reliable")
func _rpc_req_hide_exit(spot_id: String) -> void:
	if is_host(): _handle_req_hide_exit(multiplayer.get_remote_sender_id(), spot_id)

func _handle_req_hide_exit(pid: int, spot_id: String) -> void:
	if spot_occupants.get(spot_id, 0) == pid:
		spot_occupants.erase(spot_id)
	if players.has(pid):
		players[pid]["hiding"] = false; players[pid]["hide_spot_id"] = ""
	rpc("_rpc_spot_anim", spot_id, false)
	if pid == 1: hide_result_received.emit(false, spot_id, "")
	else: rpc_id(pid, "_rpc_hide_result", false, spot_id, "")

@rpc("authority", "call_local", "reliable")
func _rpc_spot_anim(spot_id: String, is_open: bool) -> void:
	spot_anim_synced.emit(spot_id, is_open)

@rpc("authority", "reliable")
func _rpc_hide_result(ok: bool, spot_id: String, msg: String) -> void:
	hide_result_received.emit(ok, spot_id, msg)

@rpc("any_peer", "reliable")
func _rpc_req_hammer(origin: Vector3, yaw: float) -> void:
	if is_host(): _handle_req_hammer(multiplayer.get_remote_sender_id(), origin, yaw)

func _handle_req_hammer(pid: int, origin: Vector3, yaw: float) -> void:
	if _peer_hammer_timers.has(pid): return
	_peer_hammer_timers[pid] = {"t": 0.0, "slam_done": false, "hit_ids": {}, "origin": origin, "yaw": yaw}
	rpc("_rpc_hammer_fx", pid, "windup", origin)

@rpc("authority", "call_local", "reliable")
func _rpc_hammer_fx(attacker_peer: int, phase: String, impact_pos: Vector3) -> void:
	hammer_fx_synced.emit(attacker_peer, phase, impact_pos)

@rpc("authority", "call_local", "reliable")
func _rpc_player_hit(victim_peer: int, attacker_peer: int, hearts_left: int, caught: bool) -> void:
	if players.has(victim_peer):
		players[victim_peer]["hearts"] = hearts_left
		players[victim_peer]["caught"] = caught
	player_hit_synced.emit(victim_peer, attacker_peer, hearts_left, caught)

@rpc("any_peer", "reliable")
func _rpc_req_rush() -> void:
	if is_host(): _handle_req_rush(multiplayer.get_remote_sender_id())

func _handle_req_rush(pid: int) -> void:
	if float(_peer_rush_cds.get(pid, 0.0)) > 0.0 or float(_peer_rush_active.get(pid, 0.0)) > 0.0:
		return
	_peer_rush_active[pid] = CastleHuntController.RUSH_DURATION
	rpc("_rpc_rush_fx", pid)

@rpc("authority", "call_local", "reliable")
func _rpc_rush_fx(pid: int) -> void:
	rush_fx_synced.emit(pid)

@rpc("any_peer", "reliable")
func _rpc_req_noise(pos: Vector3, radius: float, kind: String, col: Color) -> void:
	if is_host():
		rpc("_rpc_noise", pos, radius, kind, col, multiplayer.get_remote_sender_id())

@rpc("authority", "call_local", "reliable")
func _rpc_noise(pos: Vector3, radius: float, kind: String, col: Color, origin_peer: int) -> void:
	noise_synced.emit(pos, radius, kind, col, origin_peer)

@rpc("any_peer", "reliable")
func _rpc_req_bell() -> void:
	if is_host(): rpc("_rpc_ring_bell")

@rpc("authority", "call_local", "reliable")
func _rpc_ring_bell() -> void:
	bell_synced.emit()

@rpc("authority", "call_local", "reliable")
func _rpc_lightning() -> void:
	lightning_synced.emit()

@rpc("authority", "call_local", "reliable")
func _rpc_match_end(hunter_win: bool, summary: Dictionary) -> void:
	in_match = false
	match_ended.emit(hunter_win, summary)


# ---------- Remote Avatar Builders ----------

func _ensure_remote_rig(pid: int, pd: Dictionary) -> void:
	var want_id := String(pd.get("mask_id", "plague_doctor"))
	if remote_rigs.has(pid):
		var cur_rig: Dictionary = remote_rigs[pid]
		if String(cur_rig.get("id", "")) == want_id:
			return
		_remove_remote_rig(pid)
	if remote_container == null: return
	var is_h := (String(pd.get("role", "")) == "hunter")
	var rig := CastleMaskedActors.build_actor(want_id, is_h)
	var rn: Node3D = rig["root"]
	rn.name = "RemotePeer_%d" % pid
	remote_container.add_child(rn)
	remote_rigs[pid] = rig
	if hunt != null:
		remote_markers[pid] = hunt.call("_attach_role_marker", rn, is_h)


func _remove_remote_rig(pid: int) -> void:
	if remote_rigs.has(pid):
		var rn: Node3D = (remote_rigs[pid] as Dictionary)["root"]
		if is_instance_valid(rn): rn.queue_free()
		remote_rigs.erase(pid)
	remote_markers.erase(pid)


func _clear_remote_rigs() -> void:
	for k in remote_rigs.keys():
		var rn: Node3D = (remote_rigs[k] as Dictionary)["root"]
		if is_instance_valid(rn): rn.queue_free()
	remote_rigs.clear()
	remote_markers.clear()
