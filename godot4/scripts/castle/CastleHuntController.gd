class_name CastleHuntController
extends Node

# Dual-mode Crimson Manor Hide-and-Seek / Hunter gameplay controller:
#   - roam   : pure exploration (original showcase experience)
#   - hunter : player hunts all 5 masked guests in 120s (flush hiding spots, lightning reveals, wet footprints, sound ripples!)
#   - hider  : player survives 120s to dawn bell vs patrolling Iron Hunter + optional patrol/peers (6 hide spot types, hold breath, thunder cover, decoy Q, bell!)

signal mode_changed(new_mode: String)
signal toast_requested(msg: String)
signal hide_state_changed(hiding: bool, spot: Dictionary)

const ROUND_DURATION := 120.0
const HIDER_PREP_DURATION := 10.0
const MAX_HEARTS := 3
const BREATH_DRAIN := 0.28
const BREATH_RECOVER := 0.22
const DECOY_COOLDOWN := 7.5
const CATCH_DIST := 2.35
const HAMMER_WINDUP := 0.38
const HAMMER_ACTIVE_END := 0.52
const HAMMER_TOTAL := 0.90
const HAMMER_RANGE := 2.75
const HAMMER_ARC_DOT := 0.18
const RUSH_DURATION := 4.0
const RUSH_COOLDOWN := 10.0
const RUSH_SPEED_MULT := 1.52

var mode := "roam" # "roam" | "hunter" | "hider"
var hider_preset := "1+4" # "1+4" (default fair & clear!) | "1+1+3" | "2+3"
var active := false
var round_over := false
var time_left := ROUND_DURATION
var prep_timer := 0.0
var elapsed := 0.0
var hearts := MAX_HEARTS
var caught_count := 0
var total_targets := 5
var lightning_reveals := 0
var bell_rings := 0
var invuln_timer := 0.0
var thunder_cover_timer := 0.0
var decoy_cd := 0.0
var hitstop_timer := 0.0
var hammer_timer := -1.0
var _hammer_slam_played := false
var _hammer_hit_ids: Dictionary = {}
var rush_timer := 0.0
var rush_cd := 0.0
var _rush_trail_t := 0.0
var cam_shake := 0.0
var _fp_hammer_holder: Node3D
var _fp_hammer_glow: StandardMaterial3D
var breath_stamina := 1.0
var holding_breath := false
var is_hiding := false
var hide_spot: Dictionary = {}
var glass_noise_cd := 0.0
var nearest_hunter_dist := 999.0

# References injected by VampireCastleShowcase
var host_node: Node3D
var walker: CastleWalker
var cam: Camera3D
var audio: CastleHuntAudio
var exp_data: Dictionary
var get_doors_cb: Callable
var trigger_bell_cb: Callable

var nav_graph: Dictionary
var hiding_spots: Array[Dictionary] = []
var actors: Array[Dictionary] = [] # each: {id, role, rig, pos, yaw, state, speed, phase, path, target_spot, hide_timer, alert_pos, alert_t, caught, reveal_t, step_t, cough_t, stuck_t}
var footprints: Array[Dictionary] = []
var sound_ripples_3d: Array[Dictionary] = []
var edge_ripples: Array[Dictionary] = [] # {world_pos, age, max_age, col, strength}
var actor_container: Node3D
var fx_container: Node3D
var footprint_tex: GradientTexture2D
var ring_tex: GradientTexture2D
var _rng := RandomNumberGenerator.new()

# UI elements
var _hud_layer: CanvasLayer
var _mode_modal: PanelContainer
var _result_panel: PanelContainer
var _top_badge: PanelContainer
var _lbl_badge: Label
var _lbl_sub: Label
var _thunder_bar: PanelContainer
var _breath_bar_wrap: PanelContainer
var _breath_fill: ColorRect
var _vignette_rect: ColorRect
var _peep_overlay: Control
var _edge_ripple_ctrl: EdgeRippleOverlay
var _result_title: Label
var _result_body: Label
var _preset_sel_btns: Array[Button] = []
var _hunter_skill_bar: HBoxContainer
var _hammer_lbl: Label
var _hammer_fill: ColorRect
var _rush_lbl: Label
var _rush_fill: ColorRect
var net: CastleNetManager = null
var _single_box: VBoxContainer
var _multi_box: VBoxContainer
var _btn_tab_single: Button
var _btn_tab_multi: Button
var _lbl_steam_status: Label
var _lbl_lobby_list: Label
var _ip_input: LineEdit
var _btn_steam_host: Button
var _btn_steam_invite: Button
var _btn_enet_host: Button
var _btn_enet_join: Button
var _btn_role_swap: Button
var _btn_fill_ai: Button
var _btn_net_start: Button
var _btn_net_leave: Button
var _online_ai_mirror_mode := false
var _mode_open := false
var _result_open := false
var _hud_hidden_cli := false
var _player_hunter_rig: Dictionary = {}
var _use_hunter_skin := false
var _vignette_alpha := 0.0
var _last_lightning_flash := 0.0
var _relocate_check_t := 0.0


class EdgeRippleOverlay extends Control:
	var ripples: Array[Dictionary] = []
	var cam_ref: Camera3D

	func _draw() -> void:
		if cam_ref == null or ripples.is_empty():
			return
		var sz := size
		var center := sz * 0.5
		var fwd := -cam_ref.global_transform.basis.z; fwd.y = 0.0
		var right := cam_ref.global_transform.basis.x; right.y = 0.0
		if fwd.length_squared() < 0.001 or right.length_squared() < 0.001:
			return
		fwd = fwd.normalized(); right = right.normalized()
		for r in ripples:
			var wp: Vector3 = r["pos"]
			var to := wp - cam_ref.global_position; to.y = 0.0
			if to.length_squared() < 0.1:
				continue
			to = to.normalized()
			var sx := to.dot(right)
			var sy := -to.dot(fwd)
			var ang := atan2(sy, sx)
			var frac := clampf(float(r["age"]) / maxf(float(r["max_age"]), 0.01), 0.0, 1.0)
			var a := (1.0 - frac) * float(r["strength"]) * 0.78
			var col: Color = r["col"]
			var rad := minf(sz.x, sz.y) * 0.42
			var arc_w := lerpf(0.24, 0.54, frac)
			draw_arc(center, rad, ang - arc_w, ang + arc_w, 16, Color(col.r, col.g, col.b, a), 3.6 + (1.0 - frac) * 2.5, true)


class PeepholeOverlay extends Control:
	var kind := "wardrobe"

	func _draw() -> void:
		var dark := Color(0.02, 0.01, 0.02, 0.78)
		var sz := size
		match kind:
			"wardrobe":
				# Narrow vertical double-door crack in the center!
				var slit := sz.x * 0.24
				draw_rect(Rect2(0, 0, (sz.x - slit) * 0.5, sz.y), dark, true)
				draw_rect(Rect2((sz.x + slit) * 0.5, 0, (sz.x - slit) * 0.5, sz.y), dark, true)
				draw_rect(Rect2(0, 0, sz.x, sz.y * 0.10), dark, true)
				draw_rect(Rect2(0, sz.y * 0.90, sz.x, sz.y * 0.10), dark, true)
			"sarcophagus":
				# Narrow horizontal stone slab gap!
				var hgap := sz.y * 0.22
				draw_rect(Rect2(0, 0, sz.x, (sz.y - hgap) * 0.5), dark, true)
				draw_rect(Rect2(0, (sz.y + hgap) * 0.5, sz.x, (sz.y - hgap) * 0.5), dark, true)
				draw_rect(Rect2(0, 0, sz.x * 0.10, sz.y), dark, true)
				draw_rect(Rect2(sz.x * 0.90, 0, sz.x * 0.10, sz.y), dark, true)
			"curtain", "bed", "barrel":
				# Soft draped frame vignette
				draw_rect(Rect2(0, 0, sz.x * 0.18, sz.y), Color(0.04, 0.01, 0.02, 0.68), true)
				draw_rect(Rect2(sz.x * 0.82, 0, sz.x * 0.18, sz.y), Color(0.04, 0.01, 0.02, 0.68), true)
				draw_rect(Rect2(0, 0, sz.x, sz.y * 0.14), Color(0.04, 0.01, 0.02, 0.68), true)
			_: # hedge leafy darkness
				draw_rect(Rect2(0, 0, sz.x * 0.12, sz.y), Color(0.01, 0.04, 0.02, 0.55), true)
				draw_rect(Rect2(sz.x * 0.88, 0, sz.x * 0.12, sz.y), Color(0.01, 0.04, 0.02, 0.55), true)


func setup(p_host: Node3D, p_walker: CastleWalker, p_cam: Camera3D, p_audio: CastleHuntAudio, p_exp: Dictionary, p_get_doors: Callable, p_bell_cb: Callable, hide_ui := false) -> void:
	_rng.randomize()
	host_node = p_host; walker = p_walker; cam = p_cam; audio = p_audio; exp_data = p_exp
	get_doors_cb = p_get_doors; trigger_bell_cb = p_bell_cb; _hud_hidden_cli = hide_ui
	nav_graph = CastleLayout.build_nav_graph()
	hiding_spots = CastleLayout.get_hiding_spots()

	actor_container = Node3D.new(); actor_container.name = "MaskedActors"; host_node.add_child(actor_container)
	fx_container = Node3D.new(); fx_container.name = "HuntFX"; host_node.add_child(fx_container)

	footprint_tex = _make_radial_tex(Color(0.62, 0.84, 1.0, 0.72), Color(0.42, 0.68, 0.96, 0.0), 48)
	ring_tex = _make_ring_tex(Color(0.96, 0.78, 0.48, 0.86), 96)

	_build_ui()
	if _hud_hidden_cli:
		_hud_layer.visible = false


func _make_radial_tex(c_in: Color, c_out: Color, sz := 48) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([c_in, Color(c_in.r, c_in.g, c_in.b, c_in.a * 0.4), c_out])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.96, 0.5); gt.width = sz; gt.height = sz
	return gt


func _make_ring_tex(col: Color, sz := 96) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.62, 0.78, 0.92, 1.0])
	g.colors = PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.0), col, Color(col.r, col.g, col.b, 0.35), Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.99, 0.5); gt.width = sz; gt.height = sz
	return gt


# ---------- Mode Lifecycle ----------

func is_modal_open() -> bool:
	return _mode_open or _result_open


func open_mode_selector() -> void:
	if _hud_hidden_cli: return
	_mode_open = true; _result_open = false
	_mode_modal.visible = true; _result_panel.visible = false
	_refresh_preset_buttons()


func close_mode_selector() -> void:
	_mode_open = false
	if _mode_modal != null: _mode_modal.visible = false


func set_hider_preset(p: String) -> void:
	hider_preset = p
	_refresh_preset_buttons()


func start_mode(new_mode: String, show_toast := true) -> void:
	close_mode_selector()
	_result_open = false
	if _result_panel != null: _result_panel.visible = false
	_clear_actors_and_fx()

	mode = new_mode
	active = (mode != "roam")
	round_over = false
	time_left = ROUND_DURATION
	prep_timer = HIDER_PREP_DURATION if mode == "hider" else 0.0
	elapsed = 0.0
	hearts = MAX_HEARTS
	caught_count = 0
	lightning_reveals = 0
	bell_rings = 0
	invuln_timer = 0.0
	thunder_cover_timer = 0.0
	_last_lightning_flash = 0.0
	hitstop_timer = 0.0
	decoy_cd = 0.0
	hammer_timer = -1.0
	_hammer_slam_played = false
	_hammer_hit_ids.clear()
	rush_timer = 0.0
	rush_cd = 0.0
	cam_shake = 0.0
	breath_stamina = 1.0
	holding_breath = false
	is_hiding = false
	hide_spot = {}
	hide_state_changed.emit(false, {})
	if walker != null:
		walker.visible = true
		if walker.is_sleeping: walker.wake_up(Vector3(-3.75, CastleLayout.BED_Y, 11.15))
		if walker.is_sitting: walker.stand_up(walker.world_pos + Vector3(0, 0, 0.6))

	# Clean up hunter skin on player if switching out
	if not _player_hunter_rig.is_empty():
		var pr: Node3D = _player_hunter_rig["root"]
		if is_instance_valid(pr): pr.queue_free()
		_player_hunter_rig = {}
	_use_hunter_skin = false

	# Reset hiding spot animation states
	var hnodes: Dictionary = exp_data.get("hide_nodes", {})
	for hid in hnodes.keys():
		hnodes[hid]["target_open"] = 0.0

	if mode == "roam":
		if audio != null: audio.set_heartbeat(0.0, false)
		_top_badge.visible = false
		_breath_bar_wrap.visible = false
		_peep_overlay.visible = false
		_thunder_bar.visible = false
		if _hunter_skill_bar != null: _hunter_skill_bar.visible = false
		if _fp_hammer_holder != null: _fp_hammer_holder.visible = false
		if walker != null: walker.speed_mult = 1.0
		if show_toast: toast_requested.emit("自由漫步 · 按 G 随时开启捉迷藏 / 抓人")
		mode_changed.emit(mode)
		return

	_top_badge.visible = true
	if _hunter_skill_bar != null: _hunter_skill_bar.visible = (mode == "hunter")
	if mode == "hunter":
		_spawn_hunter_match()
		if show_toast: toast_requested.emit("午夜猎手！左键/F 挥锤砸击（有前摇可移动）· Q 血影疾驰加速")
	elif mode == "hider":
		_spawn_hider_match()
		if show_toast: toast_requested.emit("躲藏准备 10s！只有红灯笼猎手抓人，青标面具客是队友")
	mode_changed.emit(mode)


func _clear_actors_and_fx() -> void:
	for a in actors:
		var rig: Dictionary = a["rig"]
		var rn: Node3D = rig["root"]
		if is_instance_valid(rn): rn.queue_free()
	actors.clear()
	for fp in footprints:
		if is_instance_valid(fp["node"]): (fp["node"] as Node).queue_free()
	footprints.clear()
	for sr in sound_ripples_3d:
		if is_instance_valid(sr["node"]): (sr["node"] as Node).queue_free()
	sound_ripples_3d.clear()
	edge_ripples.clear()


func _pick_distinct_spots(count: int, prefer_spread := true) -> Array[Dictionary]:
	var pool: Array[Dictionary] = hiding_spots.duplicate()
	pool.shuffle()
	var chosen: Array[Dictionary] = []
	var used_floors := {}
	if prefer_spread:
		for fl in ["cellar", "second", "ground"]:
			for sp in pool:
				if String(sp["floor"]) == fl and not chosen.has(sp) and chosen.size() < count:
					chosen.append(sp); used_floors[fl] = true; break
	for sp in pool:
		if chosen.size() >= count: break
		if not chosen.has(sp): chosen.append(sp)
	return chosen


func _spawn_hunter_match() -> void:
	# Player gets optional Iron Hunter red-lantern disguise feel attached to world_pos or subtle lantern?
	# Even cooler: attach actual Iron Hunter rig following player in 3rd-person, or show red lantern aura!
	_use_hunter_skin = true
	_player_hunter_rig = CastleMaskedActors.build_actor("iron_hunter", true)
	actor_container.add_child(_player_hunter_rig["root"] as Node3D)
	if walker != null: walker.visible = false
	walker.place_at(Vector3(0.0, CastleLayout.HALL_Y, 5.2), PI)

	total_targets = 5
	var spots := _pick_distinct_spots(5, true)
	var ids := CastleMaskedActors.ACTOR_IDS
	var starts := [
		Vector3(-2.6, CastleLayout.HALL_Y, -1.8), Vector3(2.8, CastleLayout.HALL_Y, -1.2),
		Vector3(-4.2, CastleLayout.HALL_Y, -4.6), Vector3(4.2, CastleLayout.HALL_Y, -4.8),
		Vector3(0.0, CastleLayout.HALL_Y, -5.2),
	]
	for i in range(5):
		var id: String = ids[i]
		var rig := CastleMaskedActors.build_actor(id, false)
		actor_container.add_child(rig["root"] as Node3D)
		var sp: Dictionary = spots[i]
		var entry := {
			"id": id, "role": "guest", "rig": rig,
			"pos": starts[i], "yaw": 0.0, "state": "run_to_hide",
			"speed": 4.4, "phase": _rng.randf_range(0.0, TAU),
			"path": CastleLayout.find_path(nav_graph, starts[i], sp["exit_pos"]),
			"target_spot": sp, "hide_timer": _rng.randf_range(16.0, 26.0),
			"alert_pos": Vector3.ZERO, "alert_t": 0.0,
			"caught": false, "reveal_t": 0.0, "step_t": 0.35, "cough_t": _rng.randf_range(8.0, 15.0),
			"startled_t": 0.0, "near_window": bool(sp["near_window"]),
		}
		actors.append(entry)


func _attach_role_marker(rig_root: Node3D, is_hunter_side: bool) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = false
	var mi := MeshInstance3D.new()
	if is_hunter_side:
		# Subtle crimson ring beneath feet so hunters stand out instantly from peer hiders!
		var qm := QuadMesh.new(); qm.size = Vector2(1.45, 1.45)
		m.albedo_texture = _make_ring_tex(Color(1.0, 0.20, 0.22, 0.62), 64)
		mi.mesh = qm; mi.material_override = m
		mi.position = Vector3(0.0, 0.04, 0.0)
		mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	else:
		# Tiny soft cyan diamond floating gently above allied peer hiders!
		var bm := BoxMesh.new(); bm.size = Vector3(0.16, 0.16, 0.16)
		m.albedo_color = Color(0.46, 0.90, 1.0, 0.85)
		m.emission_enabled = true; m.emission = Color(0.36, 0.84, 1.0); m.emission_energy_multiplier = 2.1
		mi.mesh = bm; mi.material_override = m
		mi.position = Vector3(0.0, 2.18, 0.0)
		mi.rotation_degrees = Vector3(45.0, 45.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig_root.add_child(mi)
	return mi


func _spawn_hider_match() -> void:
	if walker != null:
		walker.visible = true
		walker.place_at(Vector3(0.0, CastleLayout.HALL_Y, 5.2), PI)
	var hunter_ids: Array[String] = ["iron_hunter"]
	var peer_ids: Array[String] = []
	match hider_preset:
		"1+1+3":
			hunter_ids = ["iron_hunter", "ram_carved"]
			peer_ids = ["plague_doctor", "porcelain_doll", "silver_masque"]
		"2+3":
			hunter_ids = ["iron_hunter", "plague_doctor"]
			peer_ids = ["porcelain_doll", "ram_carved", "silver_masque"]
		_: # "1+4" default: 1 clear red-lantern hunter + 4 allied peer hiders!
			hunter_ids = ["iron_hunter"]
			peer_ids = ["plague_doctor", "porcelain_doll", "ram_carved", "silver_masque"]

	# Spawn hunters FAR from the player (facing away during the 10s prep countdown!)
	var h_spawns := [Vector3(13.8, CastleLayout.HALL_Y, -9.2), Vector3(-13.8, CastleLayout.CELLAR_Y, -2.6)]
	for i in range(hunter_ids.size()):
		var hid: String = hunter_ids[i]
		var is_main := (i == 0)
		var rig := CastleMaskedActors.build_actor(hid, true)
		if not is_main and rig["lantern_spot"] != null:
			(rig["lantern_spot"] as SpotLight3D).light_color = Color(1.0, 0.44, 0.22)
			(rig["lantern_spot"] as SpotLight3D).spot_range = 8.5
		_attach_role_marker(rig["root"] as Node3D, true)
		actor_container.add_child(rig["root"] as Node3D)
		var sp_pt: Vector3 = h_spawns[i % h_spawns.size()]
		var patrol_dest: Dictionary = hiding_spots[_rng.randi_range(0, hiding_spots.size() - 1)]
		actors.append({
			"id": hid, "role": "hunter" if is_main else "patrol", "rig": rig,
			"pos": sp_pt, "yaw": PI, "state": "patrol",
			"speed": 2.75 if is_main else 2.30, "phase": _rng.randf_range(0.0, TAU),
			"path": CastleLayout.find_path(nav_graph, sp_pt, patrol_dest["exit_pos"]),
			"target_spot": patrol_dest, "hide_timer": 0.0,
			"alert_pos": Vector3.ZERO, "alert_t": 0.0, "stun_t": 0.0,
			"swing_t": -1.0, "swing_cd": 0.0, "swing_hit_done": false,
			"check_spot_cd": _rng.randf_range(12.0, 20.0), "chase_peer": null,
			"caught": false, "reveal_t": 0.0, "step_t": 0.5, "cough_t": 99.0,
			"startled_t": 0.0, "near_window": false,
		})

	var pspots := _pick_distinct_spots(peer_ids.size(), true)
	var peer_starts := [
		Vector3(-12.8, CastleLayout.HALL_Y, 3.2),
		Vector3(-13.8, CastleLayout.HALL_Y, -4.6),
		Vector3(12.8, CastleLayout.HALL_Y, 3.8),
		Vector3(-5.8, CastleLayout.BED_Y, 6.0),
	]
	for i in range(peer_ids.size()):
		var pid: String = peer_ids[i]
		var rig2 := CastleMaskedActors.build_actor(pid, false)
		_attach_role_marker(rig2["root"] as Node3D, false)
		actor_container.add_child(rig2["root"] as Node3D)
		var ps: Dictionary = pspots[i]
		var st_pt: Vector3 = peer_starts[i % peer_starts.size()]
		actors.append({
			"id": pid, "role": "peer", "rig": rig2,
			"pos": st_pt, "yaw": 0.0, "state": "run_to_hide",
			"speed": 3.9, "phase": _rng.randf_range(0.0, TAU),
			"path": CastleLayout.find_path(nav_graph, st_pt, ps["exit_pos"]),
			"target_spot": ps, "hide_timer": _rng.randf_range(22.0, 34.0),
			"alert_pos": Vector3.ZERO, "alert_t": 0.0,
			"caught": false, "reveal_t": 0.0, "step_t": 0.4, "cough_t": _rng.randf_range(12.0, 20.0),
			"startled_t": 0.0, "near_window": bool(ps["near_window"]),
		})


# ---------- Per-Frame Gameplay Step ----------

func step(delta: float, lightning_flash: float, doors: Dictionary, is_running: bool, is_moving: bool) -> void:
	if _edge_ripple_ctrl != null:
		_edge_ripple_ctrl.cam_ref = cam

	# Update fading wet footprints & expanding sound rings regardless of active mode
	_update_fx(delta)

	# Animate hiding spot doors/lids/curtains smoothly
	var hnodes: Dictionary = exp_data.get("hide_nodes", {})
	for hid in hnodes.keys():
		var hn: Dictionary = hnodes[hid]
		hn["open_amt"] = lerpf(float(hn["open_amt"]), float(hn["target_open"]), clampf(delta * 6.5, 0.0, 1.0))
		var oa: float = float(hn["open_amt"])
		if hn["door_l"] != null: (hn["door_l"] as Node3D).rotation.y = -oa * 1.45
		if hn["door_r"] != null: (hn["door_r"] as Node3D).rotation.y = oa * 1.45
		if hn["lid"] != null: (hn["lid"] as Node3D).position.x = oa * 0.65
		if hn["curtain"] != null: (hn["curtain"] as Node3D).scale.x = lerpf(1.0, 0.32, oa)

	if not active or round_over:
		return

	if hitstop_timer > 0.0:
		hitstop_timer -= delta
		return

	elapsed += delta
	if mode == "hider" and prep_timer > 0.0:
		prep_timer = maxf(0.0, prep_timer - delta)
		if prep_timer <= 0.0:
			toast_requested.emit("钟声落定！红灯笼猎手开始搜捕，保持安静！")
	else:
		time_left = maxf(0.0, time_left - delta)
	invuln_timer = maxf(0.0, invuln_timer - delta)
	decoy_cd = maxf(0.0, decoy_cd - delta)
	glass_noise_cd = maxf(0.0, glass_noise_cd - delta)
	cam_shake = maxf(0.0, cam_shake - delta * 1.45)

	# Hunter Speed Boost skill timer & cooldown
	if rush_timer > 0.0:
		rush_timer = maxf(0.0, rush_timer - delta)
		if rush_timer <= 0.0:
			rush_cd = RUSH_COOLDOWN
			toast_requested.emit("血影疾驰结束，冷却 10s")
		else:
			_rush_trail_t -= delta
			if _rush_trail_t <= 0.0 and is_moving:
				_rush_trail_t = 0.16
				_spawn_ring_3d(walker.world_pos, Color(1.0, 0.18, 0.22), 1.45)
	elif rush_cd > 0.0:
		rush_cd = maxf(0.0, rush_cd - delta)

	# Update hunter speed multiplier smoothly (move while swinging hammer & surging with Blood Rush!)
	if mode == "hunter" and walker != null:
		var mult := RUSH_SPEED_MULT if rush_timer > 0.0 else 1.0
		if hammer_timer >= 0.0:
			if hammer_timer < HAMMER_WINDUP: mult *= 0.85
			elif hammer_timer < HAMMER_ACTIVE_END: mult *= 0.92
			else: mult *= 0.90
		walker.speed_mult = mult
	elif walker != null:
		walker.speed_mult = 1.0

	# Step Player Hunter Warhammer Smash cycle (move while swinging, clear windup telegraph!)
	var player_swing_u := -1.0
	if mode == "hunter" and hammer_timer >= 0.0:
		hammer_timer += delta
		player_swing_u = clampf(hammer_timer / HAMMER_TOTAL, 0.0, 1.0)
		if hammer_timer >= HAMMER_WINDUP and not _hammer_slam_played:
			_hammer_slam_played = true
			_on_player_hammer_slam_fx()
		if hammer_timer >= HAMMER_WINDUP and hammer_timer <= HAMMER_ACTIVE_END:
			_check_player_hammer_hits()
		if hammer_timer >= HAMMER_TOTAL:
			hammer_timer = -1.0
			player_swing_u = -1.0

	# Detect fresh lightning bolt -> activate 1.8s THUNDER COVER!
	if lightning_flash > 0.55 and _last_lightning_flash <= 0.55:
		thunder_cover_timer = 1.85
	_last_lightning_flash = lightning_flash
	thunder_cover_timer = maxf(0.0, thunder_cover_timer - delta)

	# Keep hunter player disguise glued cleanly to walker (plus climbing & warhammer swing + red lantern rush flare!)
	if _use_hunter_skin and not _player_hunter_rig.is_empty():
		var pr: Node3D = _player_hunter_rig["root"]
		pr.visible = (not walker._first_person)
		pr.position = walker.world_pos
		pr.rotation.y = walker.facing_yaw
		var lspot: SpotLight3D = _player_hunter_rig.get("lantern_spot")
		if lspot != null:
			lspot.light_energy = 13.5 if rush_timer > 0.0 else 7.8
		var pst := "climb" if walker.is_climbing else ("run" if walker.get_speed() > 3.2 else ("walk" if walker.get_speed() > 0.25 else "idle"))
		var ph := walker.climb_phase if walker.is_climbing else walker._stride_phase
		CastleMaskedActors.animate_actor(_player_hunter_rig, pst, ph, elapsed, 0.0, player_swing_u if not walker.is_climbing else -1.0)
	_update_fp_hammer_viewmodel(player_swing_u)

	# Player noise & shattered glass check
	var surf := CastleLayout.get_surface(walker.world_pos)
	if surf == "glass" and is_moving and glass_noise_cd <= 0.0:
		glass_noise_cd = 0.85
		emit_noise(walker.world_pos, 18.0, "glass", Color(0.72, 0.90, 1.0), true)
	elif is_running and is_moving and _rng.randf() < delta * 1.4:
		emit_noise(walker.world_pos, 8.5, "step", Color(0.95, 0.78, 0.52), true)

	# Breath-holding stamina (Hider mode while hidden!)
	if mode == "hider" and is_hiding:
		var want_hold := Input.is_key_pressed(KEY_SPACE)
		if want_hold and breath_stamina > 0.02:
			holding_breath = true
			breath_stamina = maxf(0.0, breath_stamina - delta * BREATH_DRAIN)
			if breath_stamina <= 0.02:
				holding_breath = false
				if audio != null: audio.play(audio.wav_gasp, -3.5)
				emit_noise(walker.world_pos, 12.0, "gasp", Color(1.0, 0.42, 0.44), true)
				toast_requested.emit("憋气过久，忍不住喘出一口气！")
		else:
			holding_breath = false
			breath_stamina = minf(1.0, breath_stamina + delta * BREATH_RECOVER)
	else:
		holding_breath = false
		breath_stamina = minf(1.0, breath_stamina + delta * 0.4)

	# Update AI actors! (In online mode, ONLY host simulates AI; clients mirror via rpc_ai_snapshot!)
	nearest_hunter_dist = 999.0
	var active_targets := 0
	if not _online_ai_mirror_mode:
		for a in actors:
			if bool(a["caught"]):
				continue
			var role: String = String(a["role"])
			if role == "guest": active_targets += 1
			_step_actor(a, delta, lightning_flash, doors)
	# In online hider mode, include distance to remote HUMAN hunter players for heartbeat!
	if net != null and net.is_online() and mode == "hider":
		var lid := net.local_peer_id()
		for k in net.players.keys():
			if int(k) == lid: continue
			var pd: Dictionary = net.players[k]
			if String(pd["role"]) == "hunter" and not bool(pd["caught"]):
				nearest_hunter_dist = minf(nearest_hunter_dist, walker.world_pos.distance_to(pd["pos"] as Vector3))

	# Heartbeat proximity & subtle crimson vignette!
	if mode == "hider":
		var prox := clampf(1.0 - (nearest_hunter_dist / 16.0), 0.0, 1.0)
		if audio != null: audio.set_heartbeat(prox, holding_breath)
		var pulse := (0.5 + 0.5 * sin(elapsed * lerpf(4.0, 11.5, prox)))
		_vignette_alpha = lerpf(_vignette_alpha, prox * (0.28 + 0.24 * pulse), clampf(delta * 5.0, 0.0, 1.0))
	else:
		if audio != null: audio.set_heartbeat(0.0, false)
		_vignette_alpha = lerpf(_vignette_alpha, 0.0, clampf(delta * 5.0, 0.0, 1.0))

	# Win / loss timers (in online mode, host decides match end!)
	var is_host_or_solo := (net == null or not net.is_online() or net.is_host())
	if is_host_or_solo:
		if net != null and net.is_online():
			if time_left <= 0.0:
				net.call("_host_finish_match", false)
		elif mode == "hunter":
			if active_targets == 0:
				_finish_match(true)
			elif time_left <= 0.0:
				_finish_match(false)
		elif mode == "hider":
			if time_left <= 0.0:
				_finish_match(true)

	_refresh_hud()


func _step_actor(a: Dictionary, delta: float, lightning_flash: float, doors: Dictionary) -> void:
	var rig: Dictionary = a["rig"]
	var root: Node3D = rig["root"]
	var role: String = String(a["role"])
	var pos: Vector3 = a["pos"]
	var st: String = String(a["state"])
	a["reveal_t"] = maxf(0.0, float(a["reveal_t"]) - delta)

	# Check lightning silhouette reveal!
	var is_near_win := bool(a.get("near_window", false)) or (pos.z > 7.5 or pos.z < -11.5 or pos.x < -19.8 or pos.x > 20.2)
	if lightning_flash > 0.25 and is_near_win and role == "guest":
		a["reveal_t"] = 4.5
		CastleMaskedActors.set_lightning_highlight(rig, lightning_flash)
		if st == "hidden":
			root.visible = true # eerie brief silhouette flash through window/hedge!
	else:
		CastleMaskedActors.set_lightning_highlight(rig, 0.0)
		if st == "hidden":
			root.visible = false

	# --- GUEST / PEER LOGIC ---
	if role == "guest" or role == "peer":
		if st == "hidden":
			var sp: Dictionary = a["target_spot"]
			pos = sp["hide_pos"]
			a["pos"] = pos
			a["hide_timer"] = float(a["hide_timer"]) - delta
			a["cough_t"] = float(a["cough_t"]) - delta
			if float(a["cough_t"]) <= 0.0:
				a["cough_t"] = _rng.randf_range(12.0, 22.0)
				if mode == "hunter":
					emit_noise(pos, 16.0, "gasp", Color(0.95, 0.62, 0.68), false)
			if float(a["hide_timer"]) <= 0.0:
				# Sneak out to relocate! Leaves wet footprints!
				var next_sp: Dictionary = hiding_spots[_rng.randi_range(0, hiding_spots.size() - 1)]
				a["target_spot"] = next_sp
				pos = sp["exit_pos"]
				a["pos"] = pos
				a["path"] = CastleLayout.find_path(nav_graph, pos, next_sp["exit_pos"])
				a["state"] = "sneak_relocate"
				a["hide_timer"] = _rng.randf_range(18.0, 30.0)
				root.visible = true
			return

		root.visible = true
		if st == "startled":
			a["startled_t"] = float(a["startled_t"]) - delta
			CastleMaskedActors.animate_actor(rig, "startled", float(a["phase"]), elapsed)
			if float(a["startled_t"]) <= 0.0:
				var far_sp := _pick_far_spot(walker.world_pos if mode == "hunter" else pos)
				a["target_spot"] = far_sp
				a["path"] = CastleLayout.find_path(nav_graph, pos, far_sp["exit_pos"])
				a["state"] = "flee"
			root.position = pos; root.rotation.y = float(a["yaw"])
			return

		# Follow navigation path (handles physical ladder climbing seamlessly!)
		var spd := 4.4 if st == "flee" else (2.5 if st == "sneak_relocate" else 3.9)
		var arrived := _follow_path(a, spd, delta, doors)
		if st == "sneak_relocate":
			a["step_t"] = float(a["step_t"]) - delta
			if float(a["step_t"]) <= 0.0:
				a["step_t"] = 0.65
				_spawn_footprint(a["pos"], float(a["yaw"]))
		if arrived:
			var tsp: Dictionary = a["target_spot"]
			a["pos"] = tsp["hide_pos"]
			a["near_window"] = bool(tsp["near_window"])
			a["state"] = "hidden"
			root.visible = false
			return
		var climbing_g := (a.get("climb_lad", null) != null)
		var anim_st := "climb" if climbing_g else ("run" if spd > 3.2 else "walk")
		CastleMaskedActors.animate_actor(rig, anim_st, float(a["phase"]), elapsed)
		root.position = a["pos"]; root.rotation.y = float(a["yaw"])
		return

	# --- HUNTER / PATROL AI LOGIC (Hider Mode!) ---
	root.visible = true
	var ppos := walker.world_pos
	var d_player := pos.distance_to(ppos)
	nearest_hunter_dist = minf(nearest_hunter_dist, d_player)

	# During 10s prep phase, hunters stay at their far spawn waiting/checking lanterns!
	if prep_timer > 0.0:
		CastleMaskedActors.animate_actor(rig, "idle", float(a["phase"]), elapsed, 0.0)
		root.position = pos; root.rotation.y = float(a["yaw"])
		return
	if float(a.get("stun_t", 0.0)) > 0.0:
		a["stun_t"] = float(a["stun_t"]) - delta
		CastleMaskedActors.animate_actor(rig, "idle", float(a["phase"]), elapsed, 0.3)
		root.position = pos; root.rotation.y = float(a["yaw"])
		return

	# Fair vision detection across ALL hiders (player AND exposed allied peers!)
	var vision_range := 11.5 if role == "hunter" else 8.0
	var fwd := Vector3(sin(float(a["yaw"])), 0.0, cos(float(a["yaw"])))
	var best_kind := "" # "player" | "peer"
	var best_d := vision_range
	var best_peer: Dictionary = {}

	var p_range := vision_range * (0.65 if _is_pos_in_darkened_zone(ppos) else 1.0)
	var to_p := (ppos - pos); to_p.y = 0.0
	if not is_hiding and d_player < p_range and absf(pos.y - ppos.y) < 2.2:
		if to_p.length() < 1.8 or fwd.dot(to_p.normalized()) > 0.44:
			if not CastleLayout.is_los_blocked(pos + Vector3(0, 1.3, 0), ppos + Vector3(0, 1.2, 0)):
				best_kind = "player"; best_d = d_player
	elif is_hiding and not holding_breath and d_player < 1.85 and absf(pos.y - ppos.y) < 1.6:
		# Close-range breathing giveaway only when NOT holding breath!
		a["alert_pos"] = ppos; a["alert_t"] = 3.0; st = "alert"; a["state"] = st

	# Also actively detect and chase exposed peer bots so they share real aggro!
	for peer in actors:
		if String(peer["role"]) != "peer" or bool(peer["caught"]) or String(peer["state"]) == "hidden":
			continue
		var prp: Vector3 = peer["pos"]
		var dp := pos.distance_to(prp)
		if dp < best_d and absf(pos.y - prp.y) < 2.2:
			var to_pr := prp - pos; to_pr.y = 0.0
			if to_pr.length() < 1.8 or fwd.dot(to_pr.normalized()) > 0.35:
				if not CastleLayout.is_los_blocked(pos + Vector3(0, 1.3, 0), prp + Vector3(0, 1.2, 0)):
					best_kind = "peer"; best_d = dp; best_peer = peer

	if best_kind == "player":
		a["state"] = "chase"
		a["chase_peer"] = null
		a["alert_pos"] = ppos
		a["alert_t"] = 4.2
		if _rng.randf() < delta * 2.0:
			a["path"] = CastleLayout.find_path(nav_graph, pos, ppos)
	elif best_kind == "peer":
		a["state"] = "chase"
		a["chase_peer"] = best_peer
		a["alert_pos"] = best_peer["pos"]
		a["alert_t"] = 4.5
		if _rng.randf() < delta * 2.2:
			a["path"] = CastleLayout.find_path(nav_graph, pos, best_peer["pos"])
		# Spook peer into actively fleeing instead of standing dumb!
		if String(best_peer["state"]) != "flee":
			var fsp := _pick_far_spot(pos)
			best_peer["target_spot"] = fsp
			best_peer["path"] = CastleLayout.find_path(nav_graph, best_peer["pos"], fsp["exit_pos"])
			best_peer["state"] = "flee"
	elif st == "chase":
		a["alert_t"] = float(a["alert_t"]) - delta
		if float(a["alert_t"]) <= 0.0:
			a["state"] = "patrol"; a["chase_peer"] = null
	elif st == "alert":
		a["alert_t"] = float(a["alert_t"]) - delta
		if float(a["alert_t"]) <= 0.0:
			a["state"] = "patrol"

	# Tick AI hunter hammer cooldown & active swing (can move while swinging with clear windup!)
	a["swing_cd"] = maxf(0.0, float(a.get("swing_cd", 0.0)) - delta)
	var ai_swing_t: float = float(a.get("swing_t", -1.0))
	var ai_swing_u := -1.0
	if ai_swing_t >= 0.0:
		ai_swing_t += delta
		ai_swing_u = clampf(ai_swing_t / HAMMER_TOTAL, 0.0, 1.0)
		a["swing_t"] = ai_swing_t
		if ai_swing_t >= HAMMER_WINDUP and not bool(a.get("swing_hit_done", false)):
			a["swing_hit_done"] = true
			_resolve_ai_hammer_slam(a)
		if ai_swing_t >= HAMMER_TOTAL:
			a["swing_t"] = -1.0
			ai_swing_u = -1.0
			a["swing_cd"] = 0.72

	st = String(a["state"])
	var is_ai_climb := (a.get("climb_lad", null) != null)
	if st == "chase":
		var chase_spd := (3.45 if role == "hunter" else 2.85) * (0.72 if ai_swing_t >= 0.0 else 1.0)
		var arrived_c := _follow_path(a, chase_spd, delta, doors)
		is_ai_climb = (a.get("climb_lad", null) != null)
		CastleMaskedActors.animate_actor(rig, "climb" if is_ai_climb else "run", float(a["phase"]), elapsed, 1.0, -1.0 if is_ai_climb else ai_swing_u)
		var cp_raw: Variant = a.get("chase_peer", null)
		var close_p := (cp_raw == null and d_player <= 2.70 and absf(pos.y - ppos.y) <= 2.25 and invuln_timer <= 0.0 and not is_hiding)
		var close_peer := false
		if cp_raw != null and cp_raw is Dictionary:
			var cpd: Dictionary = cp_raw
			if not bool(cpd["caught"]) and String(cpd["state"]) != "hidden" and (cpd["pos"] as Vector3).distance_to(a["pos"]) <= 2.70:
				close_peer = true
		if (close_p or close_peer) and not is_ai_climb and ai_swing_t < 0.0 and float(a.get("swing_cd", 0.0)) <= 0.0:
			# Telegraph hammer windup instead of instant touch-capture!
			a["swing_t"] = 0.0
			a["swing_hit_done"] = false
			var tgt_pt: Vector3 = ppos if close_p else ((cp_raw as Dictionary)["pos"] as Vector3)
			var to_t := tgt_pt - (a["pos"] as Vector3)
			a["yaw"] = atan2(to_t.x, to_t.z)
			if audio != null: audio.play(audio.wav_hammer_windup, -2.5)
		elif arrived_c and ai_swing_t < 0.0:
			a["state"] = "patrol"; a["chase_peer"] = null
	elif st == "alert":
		var arrived_a := _follow_path(a, 2.75, delta, doors)
		is_ai_climb = (a.get("climb_lad", null) != null)
		CastleMaskedActors.animate_actor(rig, "climb" if is_ai_climb else "walk", float(a["phase"]), elapsed, 0.8, -1.0 if is_ai_climb else ai_swing_u)
		if arrived_a:
			a["state"] = "patrol"
	else:
		var arrived_p := _follow_path(a, 2.15, delta, doors)
		is_ai_climb = (a.get("climb_lad", null) != null)
		CastleMaskedActors.animate_actor(rig, "climb" if is_ai_climb else "walk", float(a["phase"]), elapsed, 0.2, -1.0 if is_ai_climb else ai_swing_u)
		if arrived_p:
			var nsp: Dictionary = hiding_spots[_rng.randi_range(0, hiding_spots.size() - 1)]
			a["path"] = CastleLayout.find_path(nav_graph, a["pos"], nsp["exit_pos"])

	root.position = a["pos"]
	root.rotation.y = float(a["yaw"])


func _resolve_ai_hammer_slam(a: Dictionary) -> void:
	var pos: Vector3 = a["pos"]
	var yaw: float = float(a["yaw"])
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var impact := pos + fwd * 1.45
	_spawn_ring_3d(impact, Color(1.0, 0.20, 0.22), 2.8)
	if audio != null: audio.play(audio.wav_hammer_slam, -3.0)
	var ppos := walker.world_pos
	var dp := pos.distance_to(ppos)
	var to_p := ppos - pos; to_p.y = 0.0
	var in_arc := (to_p.length() < 1.15) or (fwd.dot(to_p.normalized()) >= HAMMER_ARC_DOT)
	if not is_hiding and invuln_timer <= 0.0 and dp <= HAMMER_RANGE and absf(pos.y - ppos.y) <= 2.15 and in_arc:
		cam_shake = 0.34
		if audio != null: audio.play(audio.wav_hammer_hit, -2.0)
		a["stun_t"] = 1.8; a["state"] = "patrol"; a["chase_peer"] = null
		_on_player_caught()
		return
	for peer in actors:
		if String(peer["role"]) == "peer" and not bool(peer["caught"]) and String(peer["state"]) != "hidden":
			var pp: Vector3 = peer["pos"]
			var to_pr := pp - pos; to_pr.y = 0.0
			var pr_arc := (to_pr.length() < 1.15) or (fwd.dot(to_pr.normalized()) >= HAMMER_ARC_DOT)
			if pos.distance_to(pp) <= HAMMER_RANGE and absf(pos.y - pp.y) <= 2.15 and pr_arc:
				peer["caught"] = true
				(peer["rig"]["root"] as Node3D).visible = false
				a["stun_t"] = 1.2; a["chase_peer"] = null; a["state"] = "patrol"
				if audio != null: audio.play(audio.wav_hammer_hit, -4.0)
				toast_requested.emit("队友 %s 被战锤砸中捕获！" % String(CastleMaskedActors.ACTOR_META[peer["id"]]["name"]))
				return


func _follow_path(a: Dictionary, spd: float, delta: float, _doors: Dictionary) -> bool:
	# Physical ladder climbing state (zero teleporting!)
	var cl_raw: Variant = a.get("climb_lad", null)
	if cl_raw != null and cl_raw is Dictionary:
		var cl: Dictionary = cl_raw
		var lad: Dictionary = cl["lad"]
		var goal_y: float = float(cl["goal_y"])
		var exit_pt: Vector3 = cl["exit_pt"]
		var cur_p: Vector3 = a["pos"]
		var cxz: Vector2 = lad["climb_xz"]
		var climb_spd := (2.85 if String(a["role"]) in ["hunter", "patrol"] else 2.35)
		var ny := move_toward(cur_p.y, goal_y, climb_spd * delta)
		a["pos"] = Vector3(cxz.x, ny, cxz.y)
		a["yaw"] = float(lad["face_yaw"])
		a["phase"] = float(a["phase"]) + climb_spd * delta * 6.2
		if absf(ny - goal_y) < 0.08:
			a["pos"] = exit_pt
			a["climb_lad"] = null
			var path_c: Array = a["path"]
			if not path_c.is_empty(): path_c.remove_at(0)
			return path_c.is_empty()
		return false

	var path: Array = a["path"]
	if path.is_empty():
		return true
	var target: Vector3 = path[0]
	var pos: Vector3 = a["pos"]
	var diff := target - pos
	var dy := absf(diff.y)
	var dist := diff.length()
	if dist < 0.65:
		path.remove_at(0)
		return path.is_empty()
	# Start REAL physical ladder climb when navigating across vertical shafts!
	if dy > 2.6 and Vector2(diff.x, diff.z).length() < 3.8:
		var best_lad: Dictionary = {}
		var best_ld := 1e9
		for lad in CastleLayout.get_ladders():
			var sp: Vector3 = lad["shaft_pos"]
			var d_l := Vector2(pos.x - sp.x, pos.z - sp.z).length()
			if d_l < best_ld:
				best_ld = d_l; best_lad = lad
		if not best_lad.is_empty() and best_ld < 4.5:
			var going_up := (target.y > pos.y)
			var cxz2: Vector2 = best_lad["climb_xz"]
			a["pos"] = Vector3(cxz2.x, float(best_lad["bottom_y"]) if going_up else float(best_lad["top_y"]), cxz2.y)
			a["climb_lad"] = {
				"lad": best_lad,
				"goal_y": float(best_lad["top_y"]) if going_up else float(best_lad["bottom_y"]),
				"exit_pt": best_lad["top_exit"] if going_up else best_lad["bot_exit"],
			}
			return false
	var dir := diff.normalized()
	var next_p := pos + dir * spd * delta
	next_p.y = lerpf(next_p.y, CastleLayout.get_ground_y(next_p), clampf(delta * 10.0, 0.0, 1.0))
	a["pos"] = next_p
	a["yaw"] = lerp_angle(float(a["yaw"]), atan2(dir.x, dir.z), clampf(delta * 8.0, 0.0, 1.0))
	a["phase"] = float(a["phase"]) + spd * delta * 3.4
	if CastleLayout.get_surface(next_p) == "glass" and _rng.randf() < delta * 1.1:
		emit_noise(next_p, 16.0, "glass", Color(0.72, 0.90, 1.0), false)
	return false


func _pick_far_spot(avoid_pos: Vector3) -> Dictionary:
	var best: Dictionary = hiding_spots[0]
	var best_d := -1.0
	for sp in hiding_spots:
		var d := (sp["pos"] as Vector3).distance_to(avoid_pos) + _rng.randf_range(0.0, 8.0)
		if d > best_d:
			best_d = d; best = sp
	return best


func _is_pos_in_darkened_zone(pos: Vector3) -> bool:
	var zname := CastleLayout.get_zone_name(pos)
	for tl in exp_data.get("toggle_lights", []):
		if not bool(tl["on"]) and zname.contains(String(tl["zone"])):
			return true
	return false


# ---------- Player Actions (Interact Hide / Flush / Catch / Decoy / Bell) ----------

func interact_with_spot(sp: Dictionary) -> void:
	var sid: String = String(sp["id"])
	var hnodes: Dictionary = exp_data.get("hide_nodes", {})
	if hnodes.has(sid):
		hnodes[sid]["target_open"] = 1.0 if float(hnodes[sid]["target_open"]) < 0.5 else 0.0
	# Sound effect by hiding spot kind
	if audio != null:
		match String(sp["kind"]):
			"wardrobe": audio.play(audio.wav_wardrobe, -4.0)
			"sarcophagus": audio.play(audio.wav_sarcophagus, -3.5)
			"curtain": audio.play(audio.wav_curtain, -4.5)
			_: audio.play(audio.wav_curtain, -6.0)

	if mode == "hunter":
		# Flush check!
		var flushed := false
		for a in actors:
			if not bool(a["caught"]) and String(a["state"]) == "hidden" and String((a["target_spot"] as Dictionary)["id"]) == sid:
				flushed = true
				a["state"] = "startled"
				a["startled_t"] = 0.65
				a["pos"] = sp["exit_pos"]
				(a["rig"]["root"] as Node3D).visible = true
				if float(a["reveal_t"]) > 0.0:
					lightning_reveals += 1
				if audio != null: audio.play(audio.wav_gasp, -3.0)
				hitstop_timer = 0.06
				toast_requested.emit("抓现行！%s 吓得蹿出来了，快追！" % String(CastleMaskedActors.ACTOR_META[a["id"]]["name"]))
				break
		if not flushed:
			toast_requested.emit("掀开「%s」……空无一人" % String(sp["label"]))
	elif mode == "hider":
		if net != null and net.is_online():
			if is_hiding: net.send_hide_exit(sid)
			else: net.send_hide_enter(sid)
			return
		if is_hiding:
			exit_hiding()
		else:
			is_hiding = true
			hide_spot = sp
			walker.visible = false
			if _peep_overlay != null:
				(_peep_overlay as PeepholeOverlay).kind = String(sp["kind"])
				_peep_overlay.visible = true
			hide_state_changed.emit(true, sp)
			toast_requested.emit("藏入「%s」· 长按 Space 屏息" % String(sp["label"]))


func exit_hiding() -> void:
	if not is_hiding: return
	var sp := hide_spot
	is_hiding = false
	hide_spot = {}
	walker.visible = true
	walker.place_at(sp["exit_pos"], float(sp["peek_yaw"]))
	if _peep_overlay != null: _peep_overlay.visible = false
	hide_state_changed.emit(false, {})


func set_net_manager(p_net: CastleNetManager) -> void:
	net = p_net
	if net == null: return
	net.lobby_updated.connect(func(_p: Dictionary) -> void: _refresh_multi_ui())
	net.net_state_changed.connect(_refresh_multi_ui)
	net.status_msg.connect(func(msg: String) -> void:
		toast_requested.emit(msg)
		_refresh_multi_ui())
	net.match_started.connect(start_online_match)
	net.match_ended.connect(on_online_match_end)
	net.ai_snapshot_received.connect(_apply_ai_snapshot)
	net.clock_synced.connect(func(tl: float, pt: float, cc: int, tot: int) -> void:
		time_left = tl; prep_timer = pt; caught_count = cc; total_targets = tot)
	net.spot_anim_synced.connect(func(sid: String, is_open: bool) -> void:
		var hnodes: Dictionary = exp_data.get("hide_nodes", {})
		if hnodes.has(sid): hnodes[sid]["target_open"] = 1.0 if is_open else 0.0)
	net.hide_result_received.connect(_on_online_hide_result)
	net.hammer_fx_synced.connect(_on_online_hammer_fx)
	net.rush_fx_synced.connect(_on_online_rush_fx)
	net.player_hit_synced.connect(_on_online_player_hit)
	net.noise_synced.connect(func(pos: Vector3, radius: float, kind: String, col: Color, origin_peer: int) -> void:
		if net.is_online() and origin_peer != net.local_peer_id():
			if audio != null and kind == "glass": audio.play(audio.wav_glass, -3.5)
			_spawn_ring_3d(pos, col, clampf(radius * 0.25, 1.8, 6.5))
			edge_ripples.append({"pos": pos, "age": 0.0, "max_age": 1.65, "col": col, "strength": 1.0})
			if net.is_host() and mode == "hider":
				for a in actors:
					if String(a["role"]) in ["hunter", "patrol"] and (a["pos"] as Vector3).distance_to(pos) <= radius + 1.5:
						a["state"] = "alert"; a["alert_pos"] = pos; a["alert_t"] = 5.5
						a["path"] = CastleLayout.find_path(nav_graph, a["pos"], pos))
	_refresh_multi_ui()


func start_online_match(cfg: Dictionary) -> void:
	if net == null: return
	close_mode_selector()
	_result_open = false
	if _result_panel != null: _result_panel.visible = false
	_clear_actors_and_fx()

	var lid := net.local_peer_id()
	var assigns: Dictionary = cfg["assigns"]
	var my_a: Dictionary = assigns.get(lid, {"role": "hider", "spawn": Vector3(0.0, CastleLayout.HALL_Y, 5.2), "yaw": PI})
	var my_role := String(my_a["role"])
	mode = my_role
	active = true
	round_over = false
	time_left = float(cfg.get("duration", ROUND_DURATION))
	prep_timer = float(cfg.get("prep", 10.0))
	elapsed = 0.0
	hearts = MAX_HEARTS
	caught_count = 0
	lightning_reveals = 0
	bell_rings = 0
	invuln_timer = 0.0
	thunder_cover_timer = 0.0
	decoy_cd = 0.0
	hammer_timer = -1.0
	rush_timer = 0.0
	rush_cd = 0.0
	is_hiding = false
	hide_spot = {}
	_online_ai_mirror_mode = not net.is_host()
	hide_state_changed.emit(false, {})

	if not _player_hunter_rig.is_empty():
		var pr_old: Node3D = _player_hunter_rig["root"]
		if is_instance_valid(pr_old): pr_old.queue_free()
		_player_hunter_rig = {}
	_use_hunter_skin = (my_role == "hunter")
	if _use_hunter_skin:
		_player_hunter_rig = CastleMaskedActors.build_actor("iron_hunter", true)
		actor_container.add_child(_player_hunter_rig["root"] as Node3D)
		if walker != null: walker.visible = false
	elif walker != null:
		walker.visible = true
	if walker != null:
		walker.place_at(my_a["spawn"] as Vector3, float(my_a["yaw"]))

	_top_badge.visible = true
	if _hunter_skill_bar != null: _hunter_skill_bar.visible = (my_role == "hunter")

	# Host-only AI fill (keeps 2-friend matches lively!)
	var fill_ai_on := bool(cfg.get("fill_ai", true))
	var has_human_h := bool(cfg.get("has_human_hunter", true))
	if net.is_host() and fill_ai_on:
		if has_human_h:
			# Spawn 3 masked AI guests/peers to keep castle tense & bustling alongside friend!
			var ai_ids := ["plague_doctor", "porcelain_doll", "silver_masque"]
			var spots := _pick_distinct_spots(ai_ids.size(), true)
			var sts := [Vector3(-4.2, CastleLayout.HALL_Y, -4.6), Vector3(4.2, CastleLayout.HALL_Y, -4.8), Vector3(-2.6, CastleLayout.HALL_Y, -1.8)]
			for i in range(ai_ids.size()):
				var aid: String = ai_ids[i]
				var rig := CastleMaskedActors.build_actor(aid, false)
				actor_container.add_child(rig["root"] as Node3D)
				var sp: Dictionary = spots[i]
				actors.append({
					"id": aid, "role": "guest", "rig": rig,
					"pos": sts[i], "yaw": 0.0, "state": "run_to_hide",
					"speed": 4.2, "phase": _rng.randf_range(0.0, TAU),
					"path": CastleLayout.find_path(nav_graph, sts[i], sp["exit_pos"]),
					"target_spot": sp, "hide_timer": _rng.randf_range(18.0, 28.0),
					"alert_pos": Vector3.ZERO, "alert_t": 0.0,
					"caught": false, "reveal_t": 0.0, "step_t": 0.4, "cough_t": _rng.randf_range(10.0, 18.0),
					"startled_t": 0.0, "near_window": bool(sp["near_window"]),
				})
		else:
			# No human hunter -> spawn 1 AI Iron Hunter chasing all players!
			var hrig := CastleMaskedActors.build_actor("iron_hunter", true)
			_attach_role_marker(hrig["root"] as Node3D, true)
			actor_container.add_child(hrig["root"] as Node3D)
			var hsp := Vector3(13.8, CastleLayout.HALL_Y, -9.2)
			var pdest: Dictionary = hiding_spots[0]
			actors.append({
				"id": "iron_hunter", "role": "hunter", "rig": hrig,
				"pos": hsp, "yaw": PI, "state": "patrol",
				"speed": 2.75, "phase": 0.0,
				"path": CastleLayout.find_path(nav_graph, hsp, pdest["exit_pos"]),
				"target_spot": pdest, "hide_timer": 0.0,
				"alert_pos": Vector3.ZERO, "alert_t": 0.0, "stun_t": 0.0,
				"swing_t": -1.0, "swing_cd": 0.0, "swing_hit_done": false,
				"check_spot_cd": 16.0, "chase_peer": null,
				"caught": false, "reveal_t": 0.0, "step_t": 0.5, "cough_t": 99.0,
				"startled_t": 0.0, "near_window": false,
			})

	# Compute total hiders (human + AI guests)
	var tot_h := 0
	for k in assigns.keys():
		if String((assigns[k] as Dictionary).get("role", "")) == "hider": tot_h += 1
	total_targets = tot_h + actors.size() if has_human_h else tot_h
	toast_requested.emit("联机对局开始！你是「%s」" % ("午夜猎手 · 左键/F砸锤 · Q疾驰" if my_role == "hunter" else "潜夜者 · 快藏好！"))
	mode_changed.emit(mode)


func on_online_match_end(hunter_win: bool, summary: Dictionary) -> void:
	round_over = true; active = false
	if is_hiding: exit_hiding()
	var local_win := (mode == "hunter" and hunter_win) or (mode == "hider" and not hunter_win)
	if audio != null:
		audio.set_heartbeat(0.0, false)
		audio.play(audio.wav_victory if local_win else audio.wav_defeat, -3.5)
	if _result_panel != null and not _hud_hidden_cli:
		_result_open = true; _result_panel.visible = true
		_result_title.text = ("联机胜利！" if local_win else "联机落败") + (" · 猎手制霸" if hunter_win else " · 潜夜存活")
		_result_body.text = "对局用时：%.1fs\n捕获数量：%d / %d\n按 G 可重新分配阵营再来一局" % [float(summary.get("elapsed", elapsed)), int(summary.get("caught", caught_count)), int(summary.get("total", total_targets))]


func _apply_ai_snapshot(arr: Array) -> void:
	if not _online_ai_mirror_mode: return
	var ai_ids := ["plague_doctor", "porcelain_doll", "silver_masque"]
	for row_raw in arr:
		var row: Array = row_raw
		var idx: int = int(row[0])
		while actors.size() <= idx:
			var aid: String = ai_ids[actors.size() % ai_ids.size()]
			var rig := CastleMaskedActors.build_actor(aid, false)
			actor_container.add_child(rig["root"] as Node3D)
			actors.append({"id": aid, "role": "guest", "rig": rig, "pos": Vector3.ZERO, "yaw": 0.0, "state": "idle", "caught": false, "target_spot": {}, "reveal_t": 0.0, "phase": 0.0})
		var a: Dictionary = actors[idx]
		var rn: Node3D = (a["rig"] as Dictionary)["root"]
		var is_hid := bool(row[6]); var is_c := bool(row[7])
		a["caught"] = is_c; a["state"] = "hidden" if is_hid else String(row[3])
		rn.visible = (not is_hid) and (not is_c)
		if rn.visible:
			a["pos"] = (a["pos"] as Vector3).lerp(row[1] as Vector3, 0.45)
			a["yaw"] = lerp_angle(float(a["yaw"]), float(row[2]), 0.45)
			rn.position = a["pos"]; rn.rotation.y = float(a["yaw"])
			CastleMaskedActors.animate_actor(a["rig"] as Dictionary, String(row[3]), float(row[4]), elapsed, 0.0, float(row[5]))


func _on_online_hide_result(ok: bool, spot_id: String, msg: String) -> void:
	if msg != "": toast_requested.emit(msg)
	if ok:
		for sp in hiding_spots:
			if String(sp["id"]) == spot_id:
				is_hiding = true; hide_spot = sp
				walker.visible = false
				if _peep_overlay != null:
					(_peep_overlay as PeepholeOverlay).kind = String(sp["kind"])
					_peep_overlay.visible = true
				hide_state_changed.emit(true, sp)
				toast_requested.emit("藏入「%s」· 长按 Space 屏息" % String(sp["label"]))
				return
	elif is_hiding:
		exit_hiding()


func _on_online_hammer_fx(attacker_peer: int, phase: String, impact_pos: Vector3) -> void:
	if net == null or attacker_peer == net.local_peer_id(): return
	if phase == "windup" and audio != null:
		audio.play(audio.wav_hammer_windup, -4.0)
	elif phase == "slam":
		_spawn_ring_3d(impact_pos, Color(1.0, 0.24, 0.20), 3.0)
		if audio != null: audio.play(audio.wav_hammer_slam, -3.5)


func _on_online_rush_fx(pid: int) -> void:
	if net == null or pid == net.local_peer_id(): return
	if audio != null: audio.play(audio.wav_rush, -4.5)
	if net.players.has(pid):
		_spawn_ring_3d((net.players[pid] as Dictionary)["pos"] as Vector3, Color(1.0, 0.20, 0.24), 3.0)


func _on_online_player_hit(victim_peer: int, _attacker_peer: int, hearts_left: int, caught: bool) -> void:
	if audio != null: audio.play(audio.wav_hammer_hit, -2.0)
	if net != null and victim_peer == net.local_peer_id():
		hearts = hearts_left
		invuln_timer = 4.2
		cam_shake = 0.36
		if caught:
			toast_requested.emit("你被猎手战锤击倒了！观战等待队友结局")
		else:
			toast_requested.emit("被战锤击中！剩余惊吓值 %d/%d，快跑！" % [hearts, MAX_HEARTS])
	elif net != null and net.players.has(victim_peer):
		var nm := String((net.players[victim_peer] as Dictionary).get("name", "玩家"))
		toast_requested.emit("%s 被战锤击中！%s" % [nm, "（已捕获！）" if caught else "（剩 %d♥）" % hearts_left])


func trigger_hammer_swing() -> bool:
	if mode != "hunter" or not active or round_over or walker == null or walker.is_climbing:
		return false
	if hammer_timer >= 0.0:
		return false
	hammer_timer = 0.0
	_hammer_slam_played = false
	_hammer_hit_ids.clear()
	if walker.get_speed() < 0.35 and cam != null:
		var cf := -cam.global_transform.basis.z; cf.y = 0.0
		if cf.length_squared() > 0.001:
			walker.facing_yaw = atan2(cf.x, cf.z)
	if audio != null:
		audio.play(audio.wav_hammer_windup, -2.5)
	if net != null and net.is_online():
		net.send_hammer_swing(walker.world_pos, walker.facing_yaw)
	return true


func trigger_blood_rush() -> bool:
	if mode != "hunter" or not active or round_over:
		return false
	if rush_timer > 0.0 or rush_cd > 0.0:
		return false
	rush_timer = RUSH_DURATION
	_rush_trail_t = 0.0
	if audio != null:
		audio.play(audio.wav_rush, -2.0)
	_spawn_ring_3d(walker.world_pos, Color(1.0, 0.18, 0.24), 3.4)
	if net != null and net.is_online():
		net.send_blood_rush()
	toast_requested.emit("血影疾驰！4s 内移速与爬梯大幅飙升！")
	return true


func get_rush_fov_bonus() -> float:
	return 9.5 if (mode == "hunter" and active and rush_timer > 0.0) else 0.0


func get_camera_shake() -> float:
	return cam_shake


func _on_player_hammer_slam_fx() -> void:
	var fwd := Vector3(sin(walker.facing_yaw), 0.0, cos(walker.facing_yaw))
	var impact := walker.world_pos + fwd * 1.45
	impact.y = CastleLayout.get_ground_y(impact)
	_spawn_ring_3d(impact, Color(1.0, 0.34, 0.18), 3.1)
	cam_shake = 0.22
	if audio != null:
		audio.play(audio.wav_hammer_slam, -2.5)


func _check_player_hammer_hits() -> void:
	if net != null and net.is_online():
		return # Host resolves hits authoritatively via CastleNetManager!
	var fwd := Vector3(sin(walker.facing_yaw), 0.0, cos(walker.facing_yaw))
	# 1. Smash fleeing / exposed masked guests in front cone!
	for a in actors:
		var aid: String = String(a["id"])
		if bool(a["caught"]) or String(a["state"]) == "hidden" or _hammer_hit_ids.has(aid):
			continue
		var ap: Vector3 = a["pos"]
		var d := ap.distance_to(walker.world_pos)
		var to_a := ap - walker.world_pos; to_a.y = 0.0
		var in_arc := (to_a.length() < 1.25) or (fwd.dot(to_a.normalized()) >= HAMMER_ARC_DOT)
		if d <= HAMMER_RANGE and absf(ap.y - walker.world_pos.y) <= 2.35 and in_arc:
			_hammer_hit_ids[aid] = true
			if audio != null: audio.play(audio.wav_hammer_hit, -1.5)
			_spawn_ring_3d(ap, Color(1.0, 0.16, 0.22), 3.6)
			cam_shake = 0.35
			_catch_actor(a)
	# 2. Smash closed hiding spots straight open to flush out hidden guests!
	for sp in hiding_spots:
		var sid: String = String(sp["id"])
		if _hammer_hit_ids.has("spot_" + sid):
			continue
		var sp_p: Vector3 = sp["pos"]
		var to_s := sp_p - walker.world_pos; to_s.y = 0.0
		if sp_p.distance_to(walker.world_pos) <= 2.35 and absf(sp_p.y - walker.world_pos.y) <= 1.8 and (to_s.length() < 1.1 or fwd.dot(to_s.normalized()) >= 0.35):
			var flushed_any := false
			for a in actors:
				if not bool(a["caught"]) and String(a["state"]) == "hidden" and String((a["target_spot"] as Dictionary)["id"]) == sid:
					flushed_any = true; break
			if flushed_any:
				_hammer_hit_ids["spot_" + sid] = true
				interact_with_spot(sp)


func _update_fp_hammer_viewmodel(swing_u: float) -> void:
	if cam == null:
		return
	if _fp_hammer_holder == null:
		_fp_hammer_holder = Node3D.new()
		_fp_hammer_holder.name = "FPHammerViewmodel"
		var hres := CastleMaskedActors.build_warhammer_mesh()
		var hroot: Node3D = hres["root"]
		hroot.scale = Vector3(0.50, 0.50, 0.50)
		hroot.rotation_degrees = Vector3(-16.0, 16.0, 10.0)
		_fp_hammer_holder.add_child(hroot)
		_fp_hammer_glow = hres["glow_mat"] as StandardMaterial3D
		cam.add_child(_fp_hammer_holder)
	var show_fp := (mode == "hunter" and active and walker != null and walker._first_person and not walker.is_climbing)
	_fp_hammer_holder.visible = show_fp
	if not show_fp:
		return
	if swing_u >= 0.0:
		if swing_u < 0.42:
			var w := smoothstep(0.0, 0.42, swing_u)
			_fp_hammer_holder.position = Vector3(lerpf(0.46, 0.50, w), lerpf(-0.56, -0.06, w), lerpf(-0.68, -0.48, w))
			_fp_hammer_holder.rotation_degrees = Vector3(lerpf(0.0, 48.0, w), lerpf(0.0, -18.0, w), lerpf(0.0, -24.0, w))
			if _fp_hammer_glow != null: _fp_hammer_glow.emission_energy_multiplier = lerpf(1.0, 6.5, w)
		elif swing_u < 0.56:
			var k := smoothstep(0.42, 0.56, swing_u)
			_fp_hammer_holder.position = Vector3(lerpf(0.50, 0.06, k), lerpf(-0.06, -0.60, k), lerpf(-0.48, -0.84, k))
			_fp_hammer_holder.rotation_degrees = Vector3(lerpf(48.0, -78.0, k), lerpf(-18.0, 22.0, k), lerpf(-24.0, 28.0, k))
			if _fp_hammer_glow != null: _fp_hammer_glow.emission_energy_multiplier = 7.8
		else:
			var r := smoothstep(0.56, 1.0, swing_u)
			_fp_hammer_holder.position = Vector3(lerpf(0.06, 0.46, r), lerpf(-0.60, -0.56, r), lerpf(-0.84, -0.68, r))
			_fp_hammer_holder.rotation_degrees = Vector3(lerpf(-78.0, 0.0, r), lerpf(22.0, 0.0, r), lerpf(28.0, 0.0, r))
			if _fp_hammer_glow != null: _fp_hammer_glow.emission_energy_multiplier = lerpf(5.0, 1.0, r)
	else:
		var bob := sin(elapsed * 6.5) * 0.015 if walker.get_speed() > 0.3 else sin(elapsed * 1.8) * 0.008
		_fp_hammer_holder.position = Vector3(0.46, -0.56 + bob, -0.68)
		_fp_hammer_holder.rotation_degrees = Vector3.ZERO
		if _fp_hammer_glow != null: _fp_hammer_glow.emission_energy_multiplier = 1.0 + sin(elapsed * 3.0) * 0.25


func try_pounce_catch() -> bool:
	return trigger_hammer_swing()


func _catch_actor(a: Dictionary) -> void:
	a["caught"] = true
	caught_count += 1
	(a["rig"]["root"] as Node3D).visible = false
	hitstop_timer = 0.08
	if audio != null: audio.play(audio.wav_catch_sting, -3.5)
	toast_requested.emit("捕获 %s！（%d/%d）" % [String(CastleMaskedActors.ACTOR_META[a["id"]]["name"]), caught_count, total_targets])
	if mode == "hunter" and caught_count >= total_targets:
		hitstop_timer = 0.0
		_finish_match(true)


func _on_player_caught() -> void:
	hearts = maxi(0, hearts - 1)
	invuln_timer = 4.2
	if audio != null: audio.play(audio.wav_catch_sting, -2.5)
	if hearts <= 0:
		_finish_match(false)
	else:
		toast_requested.emit("被红灯笼猎手惊吓！剩余惊吓值 %d/%d（猎手硬直，快逃！）" % [hearts, MAX_HEARTS])


func trigger_decoy() -> void:
	if not active or round_over or decoy_cd > 0.0:
		return
	decoy_cd = DECOY_COOLDOWN
	var fwd := -cam.global_transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
	var dpos := walker.world_pos + fwd * 5.2
	dpos.y = CastleLayout.get_ground_y(dpos)
	if audio != null: audio.play(audio.wav_decoy, -3.5)
	emit_noise(dpos, 24.0, "decoy", Color(1.0, 0.84, 0.42), false)
	toast_requested.emit("晃动酒杯掷出声东击西假声源！")


func on_bell_rung(bell_pos: Vector3) -> void:
	if not active or round_over: return
	bell_rings += 1
	emit_noise(bell_pos, 48.0, "bell", Color(1.0, 0.72, 0.30), false)
	if mode == "hunter":
		# Spook nearby targets into revealing sound cues!
		for a in actors:
			if not bool(a["caught"]) and String(a["state"]) == "hidden":
				a["cough_t"] = 0.4
	elif mode == "hider":
		for a in actors:
			if String(a["role"]) in ["hunter", "patrol"]:
				a["state"] = "alert"
				a["alert_pos"] = bell_pos
				a["alert_t"] = 9.0
				a["path"] = CastleLayout.find_path(nav_graph, a["pos"], bell_pos)


func emit_noise(pos: Vector3, radius: float, kind: String, col: Color, is_player_noise: bool) -> void:
	if is_player_noise and thunder_cover_timer > 0.0 and kind != "bell":
		return # Masked by rolling thunder!
	if audio != null and kind == "glass":
		audio.play(audio.wav_glass, -3.5)
	_spawn_ring_3d(pos, col, clampf(radius * 0.25, 1.8, 6.5))
	edge_ripples.append({"pos": pos, "age": 0.0, "max_age": 1.65, "col": col, "strength": 1.0})
	if mode == "hider" and is_player_noise and prep_timer <= 0.0:
		for a in actors:
			if String(a["role"]) in ["hunter", "patrol"]:
				if (a["pos"] as Vector3).distance_to(pos) <= radius + 1.5:
					a["state"] = "alert"; a["alert_pos"] = pos; a["alert_t"] = 5.5
					a["path"] = CastleLayout.find_path(nav_graph, a["pos"], pos)


func _spawn_footprint(pos: Vector3, yaw: float) -> void:
	var qm := QuadMesh.new(); qm.size = Vector2(0.26, 0.42)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = footprint_tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.68, 0.88, 1.0, 0.72)
	var mi := MeshInstance3D.new(); mi.mesh = qm; mi.material_override = m
	mi.position = pos + Vector3(0.0, 0.04, 0.0)
	mi.rotation = Vector3(-PI * 0.5, yaw, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx_container.add_child(mi)
	footprints.append({"node": mi, "mat": m, "age": 0.0, "max_age": 10.5})


func _spawn_ring_3d(pos: Vector3, col: Color, max_sz: float) -> void:
	var qm := QuadMesh.new(); qm.size = Vector2(1.0, 1.0)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = ring_tex
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new(); mi.mesh = qm; mi.material_override = m
	mi.position = pos + Vector3(0.0, 0.08, 0.0)
	mi.rotation_degrees = Vector3(-90, 0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx_container.add_child(mi)
	sound_ripples_3d.append({"node": mi, "mat": m, "age": 0.0, "max_age": 1.15, "max_sz": max_sz})


func _update_fx(delta: float) -> void:
	for i in range(footprints.size() - 1, -1, -1):
		var fp: Dictionary = footprints[i]
		fp["age"] = float(fp["age"]) + delta
		var frac := float(fp["age"]) / float(fp["max_age"])
		if frac >= 1.0:
			(fp["node"] as Node).queue_free(); footprints.remove_at(i)
		else:
			(fp["mat"] as StandardMaterial3D).albedo_color.a = (1.0 - frac) * 0.72
	for i in range(sound_ripples_3d.size() - 1, -1, -1):
		var sr: Dictionary = sound_ripples_3d[i]
		sr["age"] = float(sr["age"]) + delta
		var frac := float(sr["age"]) / float(sr["max_age"])
		if frac >= 1.0:
			(sr["node"] as Node).queue_free(); sound_ripples_3d.remove_at(i)
		else:
			var sc := lerpf(0.6, float(sr["max_sz"]), frac)
			(sr["node"] as Node3D).scale = Vector3(sc, sc, 1.0)
			(sr["mat"] as StandardMaterial3D).albedo_color.a = (1.0 - frac) * 0.85
	for i in range(edge_ripples.size() - 1, -1, -1):
		edge_ripples[i]["age"] = float(edge_ripples[i]["age"]) + delta
		if float(edge_ripples[i]["age"]) >= float(edge_ripples[i]["max_age"]):
			edge_ripples.remove_at(i)
	if _edge_ripple_ctrl != null:
		_edge_ripple_ctrl.ripples = edge_ripples
		_edge_ripple_ctrl.queue_redraw()


func _finish_match(win: bool) -> void:
	round_over = true
	active = false
	if is_hiding: exit_hiding()
	if audio != null:
		audio.set_heartbeat(0.0, false)
		audio.play(audio.wav_victory if win else audio.wav_defeat, -3.5)
	var is_new := false
	var wh := get_node_or_null("/root/WorldHub")
	if wh != null and wh.has_method("record_castle_match"):
		is_new = bool(wh.call("record_castle_match", mode, win, elapsed, caught_count if mode == "hunter" else hearts, lightning_reveals))

	if _result_panel != null and not _hud_hidden_cli:
		_result_open = true
		_result_panel.visible = true
		if mode == "hunter":
			_result_title.text = "午夜猎手 · 捕获胜利！" if win else "黎明将至 · 怪客隐入血雾"
			_result_body.text = "用时：%.1fs\n揪出怪客：%d / %d\n闪电显影抓现行：%d 次\n敲响钟楼大钟：%d 次\n%s" % [
				elapsed, caught_count, total_targets, lightning_reveals, bell_rings,
				"★ 新纪录已刻入 WorldHub 印章！" if is_new else "已保存至庄园战绩（user://vampire_castle_hunt.cfg）"
			]
		else:
			_result_title.text = "幽影潜夜者 · 存活至黎明！" if win else "血夜沦陷 · 惊吓值耗尽"
			_result_body.text = "存活时长：%.1fs\n剩余惊吓值：%d / %d\n敲响钟楼大钟：%d 次\n%s" % [
				elapsed, hearts, MAX_HEARTS, bell_rings,
				"★ 新纪录已刻入 WorldHub 印章！" if is_new else "已保存至庄园战绩（user://vampire_castle_hunt.cfg）"
			]


# ---------- Headless / Automated Probe Helpers ----------

func get_nearest_hiding_spot(pos: Vector3, max_d := 2.45) -> Dictionary:
	var best: Dictionary = {}
	var bd := max_d
	for sp in hiding_spots:
		var d := pos.distance_to(sp["pos"])
		if d < bd:
			bd = d; best = sp
	return best


func get_debug_snapshot() -> Dictionary:
	var alist := []
	for a in actors:
		alist.append({"id": a["id"], "role": a["role"], "state": a["state"], "caught": a["caught"], "pos": a["pos"]})
	return {
		"mode": mode, "active": active, "round_over": round_over, "time_left": time_left,
		"caught": caught_count, "hearts": hearts, "is_hiding": is_hiding,
		"thunder_cover": thunder_cover_timer, "actors": alist,
	}


func get_first_actor_node(idx := 0) -> Node3D:
	if idx >= 0 and idx < actors.size():
		return actors[idx]["rig"]["root"] as Node3D
	return null


# ---------- HUD & Gothic Modals ----------

func _make_style(bg: Color, border := Color(0.84, 0.62, 0.30, 0.72), rad := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(1); sb.set_corner_radius_all(rad)
	sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 8; sb.content_margin_bottom = 8
	return sb


func _btn(txt: String, cb: Callable) -> Button:
	var b := Button.new(); b.text = txt; b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
	b.add_theme_stylebox_override("normal", _make_style(Color(0.16, 0.06, 0.09, 0.92), Color(0.82, 0.62, 0.34, 0.68), 9))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.32, 0.10, 0.14, 0.98), Color(1.0, 0.82, 0.44, 0.98), 9))
	b.pressed.connect(cb)
	return b


func _build_ui() -> void:
	var peep_layer := CanvasLayer.new(); peep_layer.layer = 1; add_child(peep_layer)
	_hud_layer = CanvasLayer.new(); _hud_layer.layer = 15; add_child(_hud_layer)
	var root := Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud_layer.add_child(root)

	# Subtle crimson heartbeat edge vignette (behind UI text!)
	_vignette_rect = ColorRect.new(); _vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.color = Color(0.55, 0.04, 0.08, 0.0); _vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peep_layer.add_child(_vignette_rect)

	# Peephole hiding overlay (behind crisp top/bottom HUD!)
	_peep_overlay = PeepholeOverlay.new(); _peep_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_peep_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE; _peep_overlay.visible = false
	peep_layer.add_child(_peep_overlay)

	# Screen-edge directional sound ripples
	_edge_ripple_ctrl = EdgeRippleOverlay.new(); _edge_ripple_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge_ripple_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_edge_ripple_ctrl)

	# Top-center Match Objective Badge (crisp larger font!)
	_top_badge = PanelContainer.new()
	_top_badge.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.04, 0.06, 0.90), Color(0.92, 0.68, 0.34, 0.90), 12))
	_top_badge.anchor_left = 0.5; _top_badge.anchor_right = 0.5
	_top_badge.offset_left = -255; _top_badge.offset_right = 255
	_top_badge.offset_top = 12; _top_badge.offset_bottom = 86
	_top_badge.visible = false
	var tvb := VBoxContainer.new(); tvb.add_theme_constant_override("separation", 3)
	_lbl_badge = Label.new(); _lbl_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_badge.add_theme_font_size_override("font_size", 21)
	_lbl_badge.add_theme_color_override("font_color", Color(1.0, 0.93, 0.76))
	_lbl_sub = Label.new(); _lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sub.add_theme_font_size_override("font_size", 15)
	_lbl_sub.add_theme_color_override("font_color", Color(0.90, 0.86, 0.88))
	tvb.add_child(_lbl_badge); tvb.add_child(_lbl_sub)
	_top_badge.add_child(tvb); root.add_child(_top_badge)

	# Thunder cover indicator pill
	_thunder_bar = PanelContainer.new()
	_thunder_bar.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.14, 0.24, 0.92), Color(0.72, 0.88, 1.0, 0.96), 10))
	_thunder_bar.anchor_left = 0.5; _thunder_bar.anchor_right = 0.5
	_thunder_bar.offset_left = -215; _thunder_bar.offset_right = 215
	_thunder_bar.offset_top = 92; _thunder_bar.offset_bottom = 132
	var thl := Label.new(); thl.text = "⚡ 雷声掩护中 · 奔跑/碎玻璃静音！"
	thl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thl.add_theme_font_size_override("font_size", 16)
	thl.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0))
	_thunder_bar.add_child(thl); _thunder_bar.visible = false
	root.add_child(_thunder_bar)

	# Breath stamina bar (shown while hiding!)
	_breath_bar_wrap = PanelContainer.new()
	_breath_bar_wrap.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.03, 0.05, 0.86), Color(0.86, 0.70, 0.38, 0.78), 9))
	_breath_bar_wrap.anchor_left = 0.5; _breath_bar_wrap.anchor_right = 0.5
	_breath_bar_wrap.anchor_top = 1.0; _breath_bar_wrap.anchor_bottom = 1.0
	_breath_bar_wrap.offset_left = -160; _breath_bar_wrap.offset_right = 160
	_breath_bar_wrap.offset_top = -178; _breath_bar_wrap.offset_bottom = -142
	var bw_bg := ColorRect.new(); bw_bg.custom_minimum_size = Vector2(280, 14); bw_bg.color = Color(0.18, 0.10, 0.12)
	_breath_fill = ColorRect.new(); _breath_fill.size = Vector2(280, 14); _breath_fill.color = Color(0.56, 0.84, 0.98)
	bw_bg.add_child(_breath_fill); _breath_bar_wrap.add_child(bw_bg); _breath_bar_wrap.visible = false
	root.add_child(_breath_bar_wrap)

	# Mode Selector + Multiplayer Lobby Modal (larger crisp Gothic card!)
	_mode_modal = PanelContainer.new()
	_mode_modal.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.03, 0.05, 0.95), Color(0.92, 0.70, 0.34, 0.94), 16))
	_mode_modal.anchor_left = 0.5; _mode_modal.anchor_right = 0.5
	_mode_modal.anchor_top = 0.5; _mode_modal.anchor_bottom = 0.5
	_mode_modal.offset_left = -335; _mode_modal.offset_right = 335
	_mode_modal.offset_top = -188; _mode_modal.offset_bottom = 188
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 10)
	var mt := Label.new(); mt.text = "绯红庄园 · 血夜捉迷藏"
	mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mt.add_theme_font_size_override("font_size", 26)
	mt.add_theme_color_override("font_color", Color(1.0, 0.90, 0.66))
	mv.add_child(mt)

	# Single-player / Multiplayer Tab Switcher
	var tabs := HBoxContainer.new(); tabs.alignment = BoxContainer.ALIGNMENT_CENTER; tabs.add_theme_constant_override("separation", 10)
	_btn_tab_single = _btn("单人模式", func() -> void: _switch_modal_tab(false))
	_btn_tab_multi = _btn("联机大厅（Steam / ENet）", func() -> void: _switch_modal_tab(true))
	tabs.add_child(_btn_tab_single); tabs.add_child(_btn_tab_multi)
	mv.add_child(tabs)

	# --- SINGLE PLAYER TAB ---
	_single_box = VBoxContainer.new(); _single_box.add_theme_constant_override("separation", 10)
	var md := Label.new(); md.text = "三层大回环 · 玫瑰迷宫 · 碎玻璃花房 · 地下石棺地宫 · 钟楼大钟"
	md.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	md.add_theme_font_size_override("font_size", 14)
	md.add_theme_color_override("font_color", Color(0.84, 0.82, 0.86))
	_single_box.add_child(md)
	_single_box.add_child(_btn("抓人方 · 午夜猎手（120s 揪出 5 只面具怪客）", func() -> void: start_mode("hunter")))
	_single_box.add_child(_btn("躲藏方 · 潜夜者（120s 存活至黎明 · 6类藏身点）", func() -> void: start_mode("hider")))
	var phb := HBoxContainer.new(); phb.alignment = BoxContainer.ALIGNMENT_CENTER; phb.add_theme_constant_override("separation", 8)
	var plbl := Label.new(); plbl.text = "躲藏阵容："
	plbl.add_theme_font_size_override("font_size", 15); plbl.add_theme_color_override("font_color", Color(0.90, 0.84, 0.78))
	phb.add_child(plbl)
	for pcfg in [["1+4", "1猎+4友(推荐)"], ["1+1+3", "1猎+1副+3友"], ["2+3", "双猎包夹+3友"]]:
		var pid: String = String(pcfg[0])
		var pb := _btn(String(pcfg[1]), func() -> void: set_hider_preset(pid))
		pb.add_theme_font_size_override("font_size", 14)
		_preset_sel_btns.append(pb); phb.add_child(pb)
	_single_box.add_child(phb)
	_single_box.add_child(_btn("自由漫步（纯逛古堡 · 饮酒/睡觉/敲钟）", func() -> void: start_mode("roam")))
	mv.add_child(_single_box)

	# --- MULTIPLAYER LOBBY TAB (Steam P2P + ENet Direct!) ---
	_multi_box = VBoxContainer.new(); _multi_box.add_theme_constant_override("separation", 8); _multi_box.visible = false
	_lbl_steam_status = Label.new(); _lbl_steam_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_steam_status.add_theme_font_size_override("font_size", 13)
	_lbl_steam_status.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	_multi_box.add_child(_lbl_steam_status)
	var srow := HBoxContainer.new(); srow.alignment = BoxContainer.ALIGNMENT_CENTER; srow.add_theme_constant_override("separation", 8)
	_btn_steam_host = _btn("Steam 建房邀请好友", func() -> void:
		if net != null: net.host_steam())
	_btn_steam_invite = _btn("打开邀请弹窗", func() -> void:
		if net != null: net.open_steam_invite())
	srow.add_child(_btn_steam_host); srow.add_child(_btn_steam_invite)
	_multi_box.add_child(srow)

	var erow := HBoxContainer.new(); erow.alignment = BoxContainer.ALIGNMENT_CENTER; erow.add_theme_constant_override("separation", 8)
	_btn_enet_host = _btn("ENet 建房", func() -> void:
		if net != null: net.host_enet(CastleNetManager.DEFAULT_PORT))
	_ip_input = LineEdit.new(); _ip_input.text = "127.0.0.1"; _ip_input.custom_minimum_size = Vector2(150, 36)
	_ip_input.placeholder_text = "房主 IP"
	_btn_enet_join = _btn("加入房间", func() -> void:
		if net != null: net.join_enet(_ip_input.text, CastleNetManager.DEFAULT_PORT))
	erow.add_child(_btn_enet_host); erow.add_child(_ip_input); erow.add_child(_btn_enet_join)
	_multi_box.add_child(erow)

	_lbl_lobby_list = Label.new(); _lbl_lobby_list.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_lobby_list.add_theme_font_size_override("font_size", 15)
	_lbl_lobby_list.add_theme_color_override("font_color", Color(1.0, 0.92, 0.78))
	_lbl_lobby_list.text = "尚未加入房间（本机测试可填 127.0.0.1，跨网用 Steam 或 Tailscale）"
	_multi_box.add_child(_lbl_lobby_list)

	var arow := HBoxContainer.new(); arow.alignment = BoxContainer.ALIGNMENT_CENTER; arow.add_theme_constant_override("separation", 8)
	_btn_role_swap = _btn("切换阵营", func() -> void:
		if net != null: net.toggle_local_role())
	_btn_fill_ai = _btn("AI 补位：开", func() -> void:
		if net != null: net.set_fill_ai(not net.fill_ai))
	_btn_net_start = _btn("开始联机对局", func() -> void:
		if net != null: net.host_start_match())
	_btn_net_leave = _btn("退出房间", func() -> void:
		if net != null: net.leave_session())
	arow.add_child(_btn_role_swap); arow.add_child(_btn_fill_ai); arow.add_child(_btn_net_start); arow.add_child(_btn_net_leave)
	_multi_box.add_child(arow)
	mv.add_child(_multi_box)

	var tip := Label.new(); tip.text = "按键：G 模式/大厅 · 猎手左键/F 砸锤 · Q 血影加速(潜夜假声) · E 互动/爬梯"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", Color(0.82, 0.78, 0.80))
	mv.add_child(tip)
	_mode_modal.add_child(mv); _mode_modal.visible = false
	root.add_child(_mode_modal)
	_switch_modal_tab(false)

	# Results Modal
	_result_panel = PanelContainer.new()
	_result_panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.03, 0.05, 0.96), Color(0.94, 0.74, 0.36, 0.95), 16))
	_result_panel.anchor_left = 0.5; _result_panel.anchor_right = 0.5
	_result_panel.anchor_top = 0.5; _result_panel.anchor_bottom = 0.5
	_result_panel.offset_left = -265; _result_panel.offset_right = 265
	_result_panel.offset_top = -180; _result_panel.offset_bottom = 180
	var rv := VBoxContainer.new(); rv.add_theme_constant_override("separation", 12)
	_result_title = Label.new(); _result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 26)
	_result_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	_result_body = Label.new(); _result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_body.add_theme_font_size_override("font_size", 17)
	_result_body.add_theme_color_override("font_color", Color(0.92, 0.88, 0.86))
	rv.add_child(_result_title); rv.add_child(_result_body)
	rv.add_child(_btn("再来一局", func() -> void: start_mode(mode)))
	rv.add_child(_btn("切换模式", func() -> void: open_mode_selector()))
	rv.add_child(_btn("返回自由漫步", func() -> void: start_mode("roam")))
	_result_panel.add_child(rv); _result_panel.visible = false
	root.add_child(_result_panel)

	# Hunter Combat Skill Bar (compact right edge — zero overlap with narrow center prompt or dock!)
	_hunter_skill_bar = HBoxContainer.new()
	_hunter_skill_bar.add_theme_constant_override("separation", 8)
	_hunter_skill_bar.anchor_left = 1.0; _hunter_skill_bar.anchor_right = 1.0
	_hunter_skill_bar.anchor_top = 1.0; _hunter_skill_bar.anchor_bottom = 1.0
	_hunter_skill_bar.offset_left = -352; _hunter_skill_bar.offset_right = -16
	_hunter_skill_bar.offset_top = -140; _hunter_skill_bar.offset_bottom = -82
	_hunter_skill_bar.visible = false
	for scfg in [["ham", "左键/F 砸锤"], ["rush", "Q 血影疾驰"]]:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.04, 0.06, 0.92), Color(0.92, 0.56, 0.30, 0.88), 10))
		pc.custom_minimum_size = Vector2(158, 52)
		var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 4)
		var lb := Label.new(); lb.text = String(scfg[1])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 14)
		lb.add_theme_color_override("font_color", Color(1.0, 0.92, 0.78))
		var bg := ColorRect.new(); bg.custom_minimum_size = Vector2(130, 6); bg.color = Color(0.22, 0.12, 0.14)
		var fl := ColorRect.new(); fl.size = Vector2(130, 6); fl.color = Color(0.96, 0.36, 0.28)
		bg.add_child(fl); vb.add_child(lb); vb.add_child(bg); pc.add_child(vb)
		_hunter_skill_bar.add_child(pc)
		if String(scfg[0]) == "ham": _hammer_lbl = lb; _hammer_fill = fl
		else: _rush_lbl = lb; _rush_fill = fl
	root.add_child(_hunter_skill_bar)
	_refresh_preset_buttons()


func _switch_modal_tab(show_multi: bool) -> void:
	if _single_box != null: _single_box.visible = not show_multi
	if _multi_box != null: _multi_box.visible = show_multi
	if _btn_tab_single != null: _btn_tab_single.modulate = Color(1.0, 0.88, 0.48) if not show_multi else Color(0.75, 0.72, 0.76)
	if _btn_tab_multi != null: _btn_tab_multi.modulate = Color(1.0, 0.88, 0.48) if show_multi else Color(0.75, 0.72, 0.76)
	_refresh_multi_ui()


func _refresh_multi_ui() -> void:
	if _lbl_steam_status == null: return
	var sm := get_node_or_null("/root/SteamManager")
	var steam_ok := (sm != null and bool(sm.call("can_use_steam_p2p")))
	_lbl_steam_status.text = ("Steam P2P 已就绪（%s）· 点建房可直接弹出好友邀请" % String(sm.get("persona_name"))) if steam_ok else "提示：未检测到 GodotSteam 插件，可先用 ENet 直连/Tailscale；装插件后自动激活 Steam 邀请"
	if _btn_steam_host != null: _btn_steam_host.disabled = not steam_ok
	var is_on := (net != null and net.is_online())
	var is_h := (net != null and net.is_host())
	if _btn_steam_invite != null: _btn_steam_invite.disabled = not (is_on and net.backend == "steam")
	if _btn_role_swap != null: _btn_role_swap.disabled = not is_on
	if _btn_fill_ai != null:
		_btn_fill_ai.disabled = not (is_on and is_h)
		_btn_fill_ai.text = "AI 补位：" + ("开" if (net != null and net.fill_ai) else "关")
	if _btn_net_start != null: _btn_net_start.disabled = not (is_on and is_h)
	if _btn_net_leave != null: _btn_net_leave.disabled = not is_on
	if _lbl_lobby_list != null:
		if not is_on:
			_lbl_lobby_list.text = "尚未加入房间（本机测试填 127.0.0.1，跨网用 Steam 或 Tailscale）"
		else:
			var lines: Array[String] = []
			for k in net.players.keys():
				var pd: Dictionary = net.players[k]
				var tag := "猎手" if String(pd["role"]) == "hunter" else "潜夜者"
				var crown := "👑" if int(k) == 1 else ""
				lines.append("%s%s [%s]" % [crown, String(pd["name"]), tag])
			_lbl_lobby_list.text = ("房间成员（%d/%d）：" % [lines.size(), CastleNetManager.MAX_PLAYERS]) + " · ".join(lines)


func _refresh_preset_buttons() -> void:
	var order := ["1+4", "1+1+3", "2+3"]
	for i in range(mini(_preset_sel_btns.size(), order.size())):
		_preset_sel_btns[i].modulate = Color(1.0, 0.88, 0.48) if order[i] == hider_preset else Color(0.76, 0.74, 0.78)


func _refresh_hud() -> void:
	if _vignette_rect != null:
		_vignette_rect.color = Color(0.58, 0.04, 0.08, _vignette_alpha)
	if _thunder_bar != null:
		_thunder_bar.visible = (thunder_cover_timer > 0.05) and active
	if _breath_bar_wrap != null:
		_breath_bar_wrap.visible = (mode == "hider" and is_hiding)
		if _breath_fill != null:
			_breath_fill.size.x = 280.0 * clampf(breath_stamina, 0.0, 1.0)
			_breath_fill.color = Color(0.95, 0.36, 0.36) if breath_stamina < 0.25 else Color(0.56, 0.84, 0.98)
	if _lbl_badge != null:
		var mm := int(time_left) / 60
		var ss := int(time_left) % 60
		if mode == "hunter":
			_lbl_badge.text = "午夜猎手 · %02d:%02d · 已抓 %d/%d" % [mm, ss, caught_count, total_targets]
			_lbl_sub.text = "左键/F 战锤砸击 · Q 血影加速 · E 掀藏身点/爬梯 · 闪电显影 %d" % lightning_reveals
			if _hammer_fill != null and _hammer_lbl != null:
				if hammer_timer >= 0.0:
					var h_prog := clampf(hammer_timer / HAMMER_TOTAL, 0.0, 1.0)
					_hammer_fill.size.x = 130.0 * h_prog
					_hammer_fill.color = Color(1.0, 0.82, 0.28) if hammer_timer < HAMMER_WINDUP else Color(1.0, 0.24, 0.24)
					_hammer_lbl.text = "蓄力前摇…" if hammer_timer < HAMMER_WINDUP else "挥锤重击！"
				else:
					_hammer_fill.size.x = 130.0
					_hammer_fill.color = Color(0.96, 0.42, 0.28)
					_hammer_lbl.text = "左键/F 砸锤"
			if _rush_fill != null and _rush_lbl != null:
				if rush_timer > 0.0:
					_rush_fill.size.x = 130.0 * (rush_timer / RUSH_DURATION)
					_rush_fill.color = Color(1.0, 0.26, 0.34)
					_rush_lbl.text = "Q 疾驰 %.1fs" % rush_timer
				elif rush_cd > 0.0:
					_rush_fill.size.x = 130.0 * (1.0 - rush_cd / RUSH_COOLDOWN)
					_rush_fill.color = Color(0.55, 0.46, 0.48)
					_rush_lbl.text = "Q 冷却 %.0fs" % rush_cd
				else:
					_rush_fill.size.x = 130.0
					_rush_fill.color = Color(1.0, 0.72, 0.30)
					_rush_lbl.text = "Q 疾驰 [就绪]"
		else:
			var htxt := "♥".repeat(hearts) + "♡".repeat(MAX_HEARTS - hearts)
			var hunter_cnt := 0
			var peer_alive := 0
			var peer_total := 0
			for a in actors:
				var rl := String(a["role"])
				if rl in ["hunter", "patrol"]: hunter_cnt += 1
				elif rl == "peer":
					peer_total += 1
					if not bool(a["caught"]): peer_alive += 1
			if prep_timer > 0.0:
				_lbl_badge.text = "准备躲藏 · %02ds · %s" % [ceili(prep_timer), htxt]
				_lbl_sub.text = "只有红灯笼猎手(%d)抓人 · 青标是队友(%d/%d) · 快找藏身点！" % [hunter_cnt, peer_alive, peer_total]
			else:
				_lbl_badge.text = "潜夜者 · %02d:%02d · %s" % [mm, ss, htxt]
				var qtxt := ("Q 假声就绪" if decoy_cd <= 0.05 else "Q 冷却 %.0fs" % decoy_cd)
				_lbl_sub.text = "猎手 %d · 队友 %d/%d · %s · 距猎手 %.1fm" % [hunter_cnt, peer_alive, peer_total, qtxt, nearest_hunter_dist]
