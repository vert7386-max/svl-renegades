extends Node3D

# 《云巅雪境 · 缆车木屋》 (Expanded Multi-Route Alpine Ski Resort, Terrain Park, Nordic Cabin & Hot Spring)
# Pure cinematic PBR, zero combat, zero HP bars, independent 6th showcase scene connected to WorldHub.
# Features:
# - Preserved Summit Sanctuary: 2-Story Nordic A-Frame Cabin (fireplace marshmallow roasting, tea bar,
#   open stairs, 2F boutique bed & balcony), Outdoor Basalt Onsen (steam, ripples, spa soak), 3-stage Snowman
# - 390m (74m vertical drop) 3-Route Branching Alpine Ski Resort on unified zero-clip heightfield:
#     1. Main Route: Grand Cruiser (31m-38m wide S-curve, 24 Slalom Gates, 4 Kickers, Timber Viewing Gallery)
#     2. East Route: Backcountry Glade & Ice Cave (Powder Moguls, Glacier Snow Arch, Ravine Timber Bridge)
#     3. West Route: Terrain Park (Olympic Halfpipe, 3 Grind Rails/Funboxes, 3-Tier Big Air Jump Line)
# - Expanded Alpine Base Village: Finish Timing Arch, Live 3D Scoreboard, Warm Chalet Outpost, Campfire Lounge,
#   Frozen Ice Lake + Scenic Timber Boardwalk, Summit Express Fast-Return Kiosk, 3-Station Panoramic Gondola
# - Tricks & Combo System (180/360/540/720 spins, multi-style grabs, rail grind, carving & gate chains),
#   340-segment carve/footprint pool, dynamic FOV & surface audio, Free / Slalom / Park modes + WorldHub Seals!

const PRESETS := [
	{
		"name": "晴午阿尔卑斯",
		"sky_top": Color(0.14, 0.42, 0.84),
		"sky_hor": Color(0.68, 0.84, 0.96),
		"sky_gnd": Color(0.50, 0.64, 0.78),
		"sun_col": Color(1.0, 0.95, 0.86),
		"sun_eng": 1.08,
		"sun_rot": Vector3(-36.0, -44.0, 0.0),
		"amb_col": Color(0.42, 0.56, 0.78),
		"amb_eng": 0.52,
		"fog_col": Color(0.72, 0.84, 0.94),
		"fog_den": 0.00046,
		"aurora_a": 0.0,
		"star_a": 0.0,
		"cloud_col": Color(0.92, 0.95, 0.99),
		"snow_rate": 0.42,
		"exp": 0.82,
		"cabin_glow": 0.60,
	},
	{
		"name": "橘粉晚霞",
		"sky_top": Color(0.16, 0.20, 0.44),
		"sky_hor": Color(0.96, 0.54, 0.46),
		"sky_gnd": Color(0.28, 0.22, 0.34),
		"sun_col": Color(1.0, 0.62, 0.40),
		"sun_eng": 1.12,
		"sun_rot": Vector3(-13.0, -56.0, 0.0),
		"amb_col": Color(0.54, 0.42, 0.54),
		"amb_eng": 0.50,
		"fog_col": Color(0.78, 0.52, 0.50),
		"fog_den": 0.00054,
		"aurora_a": 0.20,
		"star_a": 0.34,
		"cloud_col": Color(0.96, 0.72, 0.68),
		"snow_rate": 0.68,
		"exp": 0.88,
		"cabin_glow": 1.25,
	},
	{
		"name": "星空极光雪夜",
		"sky_top": Color(0.02, 0.05, 0.13),
		"sky_hor": Color(0.07, 0.18, 0.28),
		"sky_gnd": Color(0.03, 0.06, 0.12),
		"sun_col": Color(0.66, 0.84, 1.0),
		"sun_eng": 0.70,
		"sun_rot": Vector3(-32.0, 38.0, 0.0),
		"amb_col": Color(0.18, 0.32, 0.48),
		"amb_eng": 0.58,
		"fog_col": Color(0.05, 0.11, 0.20),
		"fog_den": 0.00064,
		"aurora_a": 0.94,
		"star_a": 0.98,
		"cloud_col": Color(0.24, 0.38, 0.56),
		"snow_rate": 1.0,
		"exp": 1.12,
		"cabin_glow": 1.55,
	},
]

# Key preserved Summit coordinates + Expanded Base Village coordinates
const SUMMIT_Y := AlpineTracks.SUMMIT_Y
const BASE_Y := AlpineTracks.BASE_Y
const SLOPE_Z_TOP := AlpineTracks.SLOPE_Z_TOP
const SLOPE_Z_BOT := AlpineTracks.SLOPE_Z_BOT

const TERRACE_Y := 18.16
const TERRACE_MIN := Vector2(0.2, -51.0)
const TERRACE_MAX := Vector2(12.8, -39.6)
const FIREPIT_POS := Vector3(6.4, TERRACE_Y, -42.8)
const TENT_HERO_CENTER := Vector3(10.0, TERRACE_Y, -47.4)
const TENT_COMP_CENTER := Vector3(-2.4, SUMMIT_Y, -46.8)

const ONSEN_CENTER := Vector2(18.5, -44.0)
const ONSEN_R := 3.65
const ONSEN_WATER_Y := 17.88
const ONSEN_FLOOR_Y := 17.22

const PORTAL_POS := Vector3(-4.8, 18.0, -36.8)
const SNOWMAN_POS := Vector3(-7.6, 18.0, -33.0)
const RACK_POS := Vector3(-0.35, 18.0, -39.1)

const VIEWPOINTS := [
	{"label": "云巅热饮营地",   "pos": Vector3(5.8, 18.0, -35.6),                                           "yaw": 3.14,  "cam_yaw": 0.14,  "pitch": 0.16, "dist": 7.0},
	{"label": "单板出发",       "pos": Vector3(0.0, 18.0, -30.8),                                           "yaw": 0.0,   "cam_yaw": 3.14,  "pitch": 0.22, "dist": 5.4},
	{"label": "三线分叉",       "pos": Vector3(0.0, 11.4, 4.0),                                             "yaw": 0.0,   "cam_yaw": 3.14,  "pitch": 0.24, "dist": 7.0},
	{"label": "东线冰川洞",     "pos": Vector3(49.5, -16.0, 162.0),                                         "yaw": 0.0,   "cam_yaw": 3.14,  "pitch": 0.20, "dist": 6.4},
	{"label": "西线超级U池",    "pos": Vector3(-46.0, -8.0, 82.0),                                          "yaw": 0.0,   "cam_yaw": 3.14,  "pitch": 0.22, "dist": 6.8},
	{"label": "半程观景站",     "pos": Vector3(-21.5, AlpineTracks.MID_STATION_Y + 0.24, 576.8),            "yaw": 0.0,   "cam_yaw": 3.14,  "pitch": 0.18, "dist": 5.8},
	{"label": "下段双轨公园",   "pos": Vector3(-46.0, -130.0, 816.0),                                       "yaw": 0.0,   "cam_yaw": 3.14,  "pitch": 0.20, "dist": 6.6},
	{"label": "山脚冰湖广场",   "pos": Vector3(0.0, BASE_Y, SLOPE_Z_BOT + 12.0),                            "yaw": 0.0,   "cam_yaw": 3.14,  "pitch": 0.18, "dist": 6.6},
	{"label": "缆车上站",       "pos": Vector3(-17.5, 18.24, -35.2),                                        "yaw": 3.14,  "cam_yaw": 0.05,  "pitch": 0.18, "dist": 5.4},
	{"label": "山脚缆车站",     "pos": Vector3(-25.5, BASE_Y + 0.24, AlpineTracks.GONDOLA_LOW_XZ.y - 5.0),  "yaw": 0.0,   "cam_yaw": 3.14,  "pitch": 0.18, "dist": 5.6},
	{"label": "露天温泉",       "pos": Vector3(13.6, 18.0, -44.0),                                          "yaw": 1.57,  "cam_yaw": -1.52, "pitch": 0.20, "dist": 5.2},
	{"label": "尖顶露营帐篷",   "pos": Vector3(8.0, 18.16, -44.0),                                          "yaw": -2.4,  "cam_yaw": 0.62,  "pitch": 0.18, "dist": 5.2},
]

var _rng := RandomNumberGenerator.new()
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _cloud_mat: StandardMaterial3D
var _aurora_mats: Array[StandardMaterial3D] = []
var _star_mat: StandardMaterial3D
var _snow_particles: GPUParticles3D
var _cabin_lights: Array[OmniLight3D] = []
var _lantern_lights: Array[OmniLight3D] = []

# Fireplace, campfire & roasting
var _fire_light: OmniLight3D
var _fire_flames: Node3D
var _fire_sparks: GPUParticles3D
var _camp_flames: Node3D
var _camp_light: OmniLight3D
var _scoreboard_lbl: Label3D
var _roast_timer := 0.0
var _roast_active := false

# Onsen
var _onsen_ripples: Array[Dictionary] = []
var _onsen_tray: Node3D
var _onsen_water_mat: StandardMaterial3D
var _ripple_cd := 0.0

# Gondola 3-station panoramic cable car
var _gondolas: Array[Dictionary] = []
var _bullwheels: Array[MeshInstance3D] = []
var _gondola_t := 0.0
var _gondola_dir := 1.0
var _gondola_dwell := 0.0
var _riding_gondola := false
var _ride_idx := 0
var _ride_target_station := "top" # "top", "mid", "low"

# Snowboard gameplay, tricks & combos
var _play_mode := "free" # "free", "slalom", "park"
var _boarding := false
var _board_spd := 0.0
var _board_heading := 0.0
var _board_grab := 0.0
var _board_grab_style := 0
var _board_air := false
var _board_vy := 0.0
var _board_run_active := false
var _board_run_t := 0.0
var _board_best_t := 0.0
var _run_started_high := false
var _gates_cleared := 0
var _gate_streak := 0
var _slalom_gates: Array[Dictionary] = []
var _spray_l: GPUParticles3D
var _spray_r: GPUParticles3D
var _powder_spray: GPUParticles3D
var _spark_particles: GPUParticles3D
var _finish_bell_cd := 0.0
var _stars: Array[Dictionary] = []
var _stars_mm: MultiMesh
var _stars_collected := 0
var _star_streak := 0
var _star_streak_t := 0.0
var _star_burst: GPUParticles3D
var _mouse_steer_on := true
var _mouse_steer_armed := false

# Trick, spin, pitch-flip, bail-penalty, halfpipe, rail & combo state
var _air_time := 0.0
var _air_spin_accum := 0.0
var _air_spin_vel := 0.0
var _air_flip_accum := 0.0
var _air_flip_vel := 0.0
var _air_grab_time := 0.0
var _air_from_halfpipe := false
var _air_from_big_air := false
# Takeoff input lockouts: prevent held W (accelerate), Space (jump), or carving A/D from triggering accidental flips/grabs/spins!
var _air_lock_w := false
var _air_lock_up := false
var _air_lock_s := false
var _air_lock_down := false
var _air_lock_space := false
var _air_lock_steer_sign := 0
var _air_lock_steer_t := 0.0
var _board_spin_vis := 0.0
var _board_flip_vis := 0.0
var _bail_timer := 0.0
const BAIL_DURATION := 0.52
var _wipeout_count := 0
var _cam_shake := 0.0
var _bump_sfx_cd := 0.0
var _on_rail_idx := -1
var _rail_exit_cd := 0.0
var _rail_tick_t := 0.0
var _carve_last_sign := 0
var _carve_switch_cd := 0.0
var _hp_launch_cd := 0.0
var _kicker_launch_cd := 0.0
var _land_boost_timer := 0.0
var _grab_locked := false
var _trick_score := 0
var _combo_pts := 0
var _combo_mult := 0
var _combo_timer := 0.0
var _combo_last_text := ""
var _routes_touched: Array[String] = []
var _last_rank := ""

# Snowman progression (0..3)
var _snowman_stage := 0
var _snowman_parts: Array[Node3D] = []

# Footprints & carve trails ring buffer (expanded to 340 segments!)
var _tracks: Array[Dictionary] = []
var _track_idx := 0
var _last_track_pos := Vector3(999.0, 0.0, 999.0)
var _track_mat_foot: StandardMaterial3D
var _track_mat_carve: StandardMaterial3D
var _track_mat_powder: StandardMaterial3D

# Cozy extras
var _duvet_cover: MeshInstance3D
var _interactables: Array[Dictionary] = []
var _active_prompt := {}
var _preset_idx := 1 # Default: 橘粉晚霞!
var _vp_idx := 0
var _menu_open := false
var _first_person := false
var _sfx_on := true
var _bgm_on := false
var _toast_t := 0.0

# Walker & camera
var _walker: SnowWalker
var _cam: Camera3D
var _cam_yaw := 0.30
var _cam_pitch := 0.16
var _cam_dist := 5.6
var _orbit_drag := false

# Audio
var _fx_player: AudioStreamPlayer
var _fire_player: AudioStreamPlayer
var _onsen_player: AudioStreamPlayer
var _cable_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _star_player: AudioStreamPlayer
var _wav_chime: AudioStreamWAV
var _wav_star: AudioStreamWAV
var _wav_trick: AudioStreamWAV
var _wav_bail: AudioStreamWAV
var _wav_rail_hit: AudioStreamWAV
var _wav_bell: AudioStreamWAV
var _wav_crunch: AudioStreamWAV
var _wav_sip: AudioStreamWAV

# UI
var _status_lbl: Label
var _mode_btn: Button
var _mouse_btn: Button
var _trick_panel: PanelContainer
var _trick_lbl: Label
var _air_panel: PanelContainer
var _air_lbl: Label
var _air_style_ok: StyleBoxFlat
var _air_style_mid: StyleBoxFlat
var _air_style_warn: StyleBoxFlat
var _float_lbl: Label
var _float_t := 0.0
var _prompt_btn: Button
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _skip_btn: Button
var _menu_dim: ColorRect


func _ready() -> void:
	_rng.randomize()
	AlpineTracks.clear_colliders()
	_setup_env_and_sky()
	_cloud_mat = AlpineTracks.build_terrain_and_backdrop(self, _rng)
	AlpineTracks.build_routes_and_props(self, _interactables, _slalom_gates, _lantern_lights)
	AlpinePark.build_terrain_park(self, _lantern_lights)
	var base_refs := AlpinePark.build_base_village(self, _interactables, _lantern_lights)
	_scoreboard_lbl = base_refs.get("scoreboard_lbl")
	_camp_flames = base_refs.get("camp_flames")
	_camp_light = base_refs.get("camp_light")
	AlpinePark.build_gondola_system(self, _interactables, _gondolas, _bullwheels, _lantern_lights)
	var star_refs := AlpinePark.build_collectible_stars(self)
	_stars = star_refs["stars"]
	_stars_mm = star_refs["multimesh"]
	_build_summit_camp()
	_build_onsen()
	_build_snowman_zone()
	_build_track_pool()
	WorldHub.build_portal(self, "alpine", PORTAL_POS, 10.0)
	_interactables.append({"type": "portal", "pos": PORTAL_POS, "radius": 2.4, "label": WorldHub.get_portal_prompt("alpine")})

	_init_audio()
	_walker = SnowWalker.new()
	add_child(_walker)
	if WorldHub.saved_char_id != "":
		_walker.set_character(WorldHub.saved_char_id)
	_sfx_on = WorldHub.saved_sfx_on
	_walker.set_sfx_enabled(_sfx_on)
	_bgm_on = WorldHub.saved_bgm_on
	if _bgm_on and _bgm_player != null:
		_bgm_player.play()
	_walker.char_changed.connect(func(_id: String) -> void: _refresh_status())
	_walker.item_consumed.connect(_on_item_consumed)

	_setup_camera()
	_setup_snow_particles()
	_build_ui()
	_apply_preset(_preset_idx)
	_apply_viewpoint(0)
	_update_scoreboard_3d()
	_refresh_status()

	var arr_msg := WorldHub.consume_arrival_toast("alpine")
	if arr_msg != "":
		_show_toast(arr_msg)


func _exit_tree() -> void:
	for ap in [_fx_player, _star_player, _fire_player, _onsen_player, _cable_player, _bgm_player]:
		if ap != null:
			ap.stop()
			ap.stream = null


# ---------- Delegated Shared Heightfield Helpers (Backwards Compatible) ----------

static func slope_cx(z: float) -> float:
	return AlpineTracks.main_cx(z)


static func slope_base_y(z: float) -> float:
	return AlpineTracks.slope_base_y(z)


static func terrain_y(x: float, z: float) -> float:
	return AlpineTracks.terrain_y(x, z)


static func terrain_normal(x: float, z: float) -> Vector3:
	return AlpineTracks.terrain_normal(x, z)


func _get_ground_y(p: Vector3) -> float:
	# Summit Open-Air Après-Ski Bar & Glamping Terrace Deck + smooth front ramp
	if p.x >= TERRACE_MIN.x and p.x <= TERRACE_MAX.x and p.z >= TERRACE_MIN.y and p.z <= TERRACE_MAX.y:
		return TERRACE_Y
	if p.x >= TERRACE_MIN.x + 0.4 and p.x <= TERRACE_MAX.x - 0.4 and p.z > TERRACE_MAX.y and p.z <= TERRACE_MAX.y + 1.0:
		var pu := clampf((TERRACE_MAX.y + 1.0 - p.z) / 1.0, 0.0, 1.0)
		return lerpf(SUMMIT_Y, TERRACE_Y, pu)
	# Gondola 3 Station platforms (exact +0.24m platform tread — zero sinking feet!)
	if absf(p.x - AlpineTracks.GONDOLA_LOW_XZ.x) <= 4.0 and absf(p.z - AlpineTracks.GONDOLA_LOW_XZ.y) <= 4.35:
		return BASE_Y + 0.24
	if absf(p.x - AlpineTracks.GONDOLA_MID_XZ.x) <= 4.0 and absf(p.z - AlpineTracks.GONDOLA_MID_XZ.y) <= 4.35:
		return AlpineTracks.MID_STATION_Y + 0.24
	if absf(p.x - AlpineTracks.GONDOLA_TOP_XZ.x) <= 4.0 and absf(p.z - AlpineTracks.GONDOLA_TOP_XZ.y) <= 4.35:
		return SUMMIT_Y + 0.24
	# Base Village Scenic Timber Boardwalk Pier
	if p.x >= 9.6 and p.x <= 18.4 and p.z >= AlpinePark.PIER_Z - 1.5 and p.z <= AlpinePark.PIER_Z + 1.5:
		return BASE_Y + 0.14
	return AlpineTracks.safe_snow_y(p.x, p.z)


func _get_surface(p: Vector3) -> String:
	if p.x >= TERRACE_MIN.x and p.x <= TERRACE_MAX.x and p.z >= TERRACE_MIN.y and p.z <= TERRACE_MAX.y + 1.0:
		return "wood"
	if p.x >= 9.6 and p.x <= 18.4 and p.z >= AlpinePark.PIER_Z - 1.5 and p.z <= AlpinePark.PIER_Z + 1.5:
		return "wood"
	if AlpineTracks.bridge_deck_y(p.x, p.z) > -9000.0:
		return "wood"
	if Vector2(p.x, p.z).distance_to(ONSEN_CENTER) < ONSEN_R + 0.9:
		return "stone"
	if AlpineTracks.is_on_frozen_lake(p.x, p.z):
		return "ice"
	return "snow"


func _push_out_rect(p: Vector3, r: float, x0: float, x1: float, z0: float, z1: float) -> Vector3:
	if p.x > x0 - r and p.x < x1 + r and p.z > z0 - r and p.z < z1 + r:
		var dl := absf(p.x - (x0 - r)); var dr := absf(p.x - (x1 + r))
		var df := absf(p.z - (z1 + r)); var db := absf(p.z - (z0 - r))
		var mn := minf(minf(dl, dr), minf(df, db))
		if mn == df: p.z = z1 + r
		elif mn == db: p.z = z0 - r
		elif mn == dl: p.x = x0 - r
		else: p.x = x1 + r
	return p


func _push_out_circle(p: Vector3, r: float, cx: float, cz: float, cr: float) -> Vector3:
	var d := Vector2(p.x - cx, p.z - cz)
	var dist := d.length()
	var min_d := cr + r
	if dist < min_d:
		if dist < 0.001: d = Vector2(0.0, 1.0)
		else: d = d / dist
		p.x = cx + d.x * min_d; p.z = cz + d.y * min_d
	return p


func _resolve_xz(pos: Vector3, r: float) -> Vector3:
	var p := pos
	# Outer world bounds covering full 1,200m 3-route ski valley & Base Village
	p.x = clampf(p.x, -82.0 + r, 88.0 - r)
	p.z = clampf(p.z, -55.0 + r, SLOPE_Z_BOT + 54.0 - r)

	# Summit Open-Air Hot-Drink Bar, Firepit & Glowing Tipi Camp Colliders
	if p.z < -26.0:
		# Hot-drink bar counter & back shelf
		p = _push_out_rect(p, r, 1.15, 6.05, -48.05, -47.15)
		p = _push_out_rect(p, r, 1.25, 5.95, -49.85, -49.15)
		# Central stone firepit ring
		p = _push_out_circle(p, r, FIREPIT_POS.x, FIREPIT_POS.z, 1.05)
		# Companion Tipi tent solid footprint
		p = _push_out_circle(p, r, TENT_COMP_CENTER.x, TENT_COMP_CENTER.z, 1.72)
		# Hero Tipi tent back/side canvas shell (leaving wide SSW front doorway completely open!)
		if not _walker.is_sleeping:
			var td := Vector2(p.x - TENT_HERO_CENTER.x, p.z - TENT_HERO_CENTER.z)
			var tdist := td.length()
			var tang := atan2(td.y, td.x)
			# Entrance faces SSW toward firepit (angle = 1.955 rad, width ±0.64 rad)
			if absf(wrapf(tang - 1.955, -PI, PI)) > 0.64 and tdist > 1.85 and tdist < 2.65:
				var push_r := 2.68 if Vector2(_walker.world_pos.x, _walker.world_pos.z).distance_to(Vector2(TENT_HERO_CENTER.x, TENT_HERO_CENTER.z)) >= 2.25 else 1.82
				var tnd := td.normalized()
				p.x = TENT_HERO_CENTER.x + tnd.x * push_r; p.z = TENT_HERO_CENTER.z + tnd.y * push_r
		# Bar stools & camp chairs (unless sitting)
		if not _walker.is_sitting:
			for sx: float in [2.2, 3.6, 5.0]:
				p = _push_out_circle(p, r * 0.5, sx, -46.25, 0.28)
			p = _push_out_circle(p, r * 0.55, 4.1, -42.5, 0.40)
			p = _push_out_circle(p, r * 0.55, 8.6, -42.3, 0.40)
		p = _push_out_rect(p, r * 0.7, PORTAL_POS.x - 0.72, PORTAL_POS.x + 0.72, PORTAL_POS.z - 0.55, PORTAL_POS.z + 0.55)
		p = _push_out_circle(p, r, SNOWMAN_POS.x, SNOWMAN_POS.z, 0.62)
		p = _push_out_rect(p, r * 0.7, RACK_POS.x - 0.75, RACK_POS.x + 0.75, RACK_POS.z - 0.30, RACK_POS.z + 0.30)
		if not _walker.is_soaking:
			var od := Vector2(p.x - ONSEN_CENTER.x, p.z - ONSEN_CENTER.y)
			var dist := od.length()
			var ang := atan2(od.y, od.x)
			if absf(wrapf(ang - PI, -PI, PI)) > 0.36 and dist > ONSEN_R - 0.4 and dist < ONSEN_R + 0.75:
				var push_r := (ONSEN_R + 0.78) if Vector2(_walker.world_pos.x, _walker.world_pos.z).distance_to(ONSEN_CENTER) >= ONSEN_R else (ONSEN_R - 0.42)
				var nd := od.normalized()
				p.x = ONSEN_CENTER.x + nd.x * push_r; p.z = ONSEN_CENTER.y + nd.y * push_r

	# World-wide 3D architectural, pillar, tower, cave, bridge, tree & boulder colliders!
	var col_res := AlpineTracks.resolve_world_colliders(p, r)
	p = col_res["pos"]
	return p


# ---------- Material & Mesh Helpers ----------

func _mat(col: Color, rough := 0.58, metal := 0.0, emit_col := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	return AlpineTracks.mat(col, rough, metal, emit_col, emit_e, alpha)


func _box(p: Node3D, sz: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	return AlpineTracks.box(p, sz, pos, m, rot, shadow)


func _cyl(p: Node3D, tr: float, br: float, h: float, pos: Vector3, m: Material, segs := 14, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	return AlpineTracks.cyl(p, tr, br, h, pos, m, segs, rot, shadow)


func _sphere(p: Node3D, rad: float, pos: Vector3, m: Material, scale_v := Vector3.ONE, segs := 14, shadow := true) -> MeshInstance3D:
	return AlpineTracks.sphere(p, rad, pos, m, scale_v, segs, shadow)


# ---------- Sky, Lights, Aurora & Starfield ----------

func _setup_env_and_sky() -> void:
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_curve = 0.22; _sky_mat.ground_curve = 0.14
	var sky := Sky.new(); sky.sky_material = _sky_mat
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY; _env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.glow_enabled = true; _env.glow_intensity = 0.42; _env.glow_bloom = 0.16; _env.glow_hdr_threshold = 1.05
	_env.fog_enabled = true
	var we := WorldEnvironment.new(); we.environment = _env; add_child(we)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true; _sun.directional_shadow_max_distance = 220.0
	add_child(_sun)

	# Expanded twinkling starfield dome encircling the entire 1,300m mega-resort
	var star_img := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	star_img.fill(Color(0, 0, 0, 0))
	for i in range(960):
		var sx := _rng.randi_range(0, 511); var sy := _rng.randi_range(0, 145)
		var b := _rng.randf_range(0.55, 1.0)
		star_img.set_pixel(sx, sy, Color(b, b * 0.96, 1.0, b))
	var stex := ImageTexture.create_from_image(star_img)
	_star_mat = StandardMaterial3D.new()
	_star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	_star_mat.albedo_texture = stex; _star_mat.albedo_color = Color(1, 1, 1, 0.4)
	var sd := MeshInstance3D.new(); var sdm := SphereMesh.new(); sdm.radius = 1480.0; sdm.height = 2960.0
	sd.mesh = sdm; sd.material_override = _star_mat; sd.position = Vector3(0.0, -60.0, 585.0)
	sd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sd)

	# Grand Aurora Borealis ribbons arching over the 1,200m ski valley & distant peaks
	var a_cols := [Color(0.18, 0.96, 0.66), Color(0.28, 0.80, 1.0), Color(0.68, 0.42, 0.98)]
	var a_img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	for py in range(32):
		var v := float(py) / 31.0
		var vy := sin(v * PI) * (1.0 - v * 0.35)
		for px in range(64):
			var u := float(px) / 63.0
			var vx := sin(u * PI)
			var wave := 0.72 + 0.28 * sin(u * TAU * 3.0 + v * 1.8)
			a_img.set_pixel(px, py, Color(1, 1, 1, clampf(vx * vx * vy * wave, 0.0, 1.0)))
	var a_tex := ImageTexture.create_from_image(a_img)
	for ai in range(3):
		var am := StandardMaterial3D.new()
		am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		am.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		am.cull_mode = BaseMaterial3D.CULL_DISABLED
		am.albedo_texture = a_tex
		am.albedo_color = Color(a_cols[ai].r, a_cols[ai].g, a_cols[ai].b, 0.2)
		_aurora_mats.append(am)
		var rib := MeshInstance3D.new()
		var pm := QuadMesh.new(); pm.size = Vector2(1050.0 - ai * 70.0, 190.0 + ai * 28.0); pm.subdivide_width = 24
		rib.mesh = pm; rib.material_override = am
		rib.position = Vector3(-42.0 + ai * 46.0, 58.0 + ai * 28.0, 1260.0 + ai * 65.0)
		rib.rotation_degrees = Vector3(12.0, 180.0 + (ai - 1) * 18.0, 0.0)
		rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rib)


func _apply_preset(idx: int) -> void:
	_preset_idx = posmod(idx, PRESETS.size())
	var pr: Dictionary = PRESETS[_preset_idx]
	_sky_mat.sky_top_color = pr["sky_top"]
	_sky_mat.sky_horizon_color = pr["sky_hor"]
	_sky_mat.ground_horizon_color = pr["sky_hor"].darkened(0.18)
	_sky_mat.ground_bottom_color = pr["sky_gnd"]
	_sun.light_color = pr["sun_col"]; _sun.light_energy = pr["sun_eng"]; _sun.rotation_degrees = pr["sun_rot"]
	_env.ambient_light_color = pr["amb_col"]; _env.ambient_light_energy = pr["amb_eng"]
	_env.fog_light_color = pr["fog_col"]; _env.fog_density = pr["fog_den"]
	_env.tonemap_exposure = pr["exp"]
	if _cloud_mat != null: _cloud_mat.albedo_color = pr["cloud_col"]
	if _star_mat != null: _star_mat.albedo_color = Color(1, 1, 1, float(pr["star_a"]))
	var a_cols := [Color(0.18, 0.96, 0.66), Color(0.28, 0.80, 1.0), Color(0.68, 0.42, 0.98)]
	for ai in range(_aurora_mats.size()):
		var ac: Color = a_cols[ai]
		_aurora_mats[ai].albedo_color = Color(ac.r, ac.g, ac.b, float(pr["aurora_a"]) * 0.68)
	var cg: float = pr["cabin_glow"]
	for cl in _cabin_lights: cl.light_energy = 2.6 * cg
	for ll in _lantern_lights: ll.light_energy = 1.9 * maxf(0.55, cg)
	if _snow_particles != null:
		_snow_particles.amount_ratio = float(pr["snow_rate"])
	_refresh_status()


# ---------- Open-Air Alpine Hot-Drink Bar + Glowing Tipi Glamping Camp ----------

func _build_summit_camp() -> void:
	var camp := Node3D.new()
	camp.name = "SummitApresSkiCamp"
	add_child(camp)

	var timber_m := _mat(Color(0.44, 0.28, 0.16), 0.76)
	var dark_m := _mat(Color(0.22, 0.15, 0.10), 0.72)
	var deck_m := _mat(Color(0.52, 0.35, 0.21), 0.68)
	var roof_m := _mat(Color(0.18, 0.20, 0.24), 0.72)
	var snow_m := _mat(Color(0.95, 0.97, 1.0), 0.56)
	var stone_m := _mat(Color(0.36, 0.38, 0.42), 0.88)
	var brass_m := _mat(Color(0.90, 0.70, 0.30), 0.26, 0.84)
	var copper_m := _mat(Color(0.84, 0.44, 0.24), 0.28, 0.80)
	var cream_m := _mat(Color(0.96, 0.93, 0.86), 0.86)
	var canvas_glow := _mat(Color(0.97, 0.92, 0.82), 0.86, 0.0, Color(1.0, 0.72, 0.34), 0.32)
	var accent_canvas := _mat(Color(0.82, 0.32, 0.22), 0.84, 0.0, Color(0.96, 0.44, 0.20), 0.20)
	var bulb_m := _mat(Color(1.0, 0.88, 0.56), 0.12, 0.0, Color(1.0, 0.78, 0.38), 3.0)
	var red_m := _mat(Color(0.82, 0.22, 0.20), 0.42)
	var quilt_m := _mat(Color(0.74, 0.28, 0.26), 0.92)
	var throw_m := _mat(Color(0.86, 0.66, 0.32), 0.92)

	# 1. Wide Open Snow-Dusted Oak Timber Terrace Deck (zero enclosed walls, 360° mountain view!)
	var tcx := (TERRACE_MIN.x + TERRACE_MAX.x) * 0.5
	var tcz := (TERRACE_MIN.y + TERRACE_MAX.y) * 0.5
	var tcw := TERRACE_MAX.x - TERRACE_MIN.x
	var tcd := TERRACE_MAX.y - TERRACE_MIN.y
	# Stone curb foundation strictly 8cm BELOW oak plank deck top (zero coplanar z-fighting!)
	_box(camp, Vector3(tcw + 0.55, 0.24, tcd + 0.55), Vector3(tcx, SUMMIT_Y - 0.04, tcz), stone_m)
	_box(camp, Vector3(tcw, 0.14, tcd), Vector3(tcx, TERRACE_Y - 0.07, tcz), deck_m)
	# Full-width welcoming front step deck
	_box(camp, Vector3(tcw - 0.8, 0.10, 1.0), Vector3(tcx, SUMMIT_Y + 0.05, TERRACE_MAX.y + 0.48), timber_m)

	# 4 Tall Timber String-Light Posts (4.35m high so fairy garlands drape high above the bar sign!)
	var posts := [
		Vector3(TERRACE_MIN.x + 0.35, TERRACE_Y, TERRACE_MAX.y - 0.35),
		Vector3(TERRACE_MAX.x - 0.35, TERRACE_Y, TERRACE_MAX.y - 0.35),
		Vector3(TERRACE_MIN.x + 0.35, TERRACE_Y, TERRACE_MIN.y + 0.35),
		Vector3(TERRACE_MAX.x - 0.35, TERRACE_Y, TERRACE_MIN.y + 0.35),
	]
	for pp in posts:
		_cyl(camp, 0.09, 0.11, 4.35, pp + Vector3(0.0, 2.17, 0.0), dark_m, 8)
		_sphere(camp, 0.12, pp + Vector3(0.0, 4.40, 0.0), bulb_m, Vector3.ONE, 8, false)
		AlpineTracks.add_cyl_collider(pp.x, pp.z, 0.16, TERRACE_Y - 0.4, TERRACE_Y + 4.5, "pillar")
	var spans := [[0, 1], [1, 3], [0, 2], [2, 3]]
	for sp in spans:
		var a: Vector3 = posts[int(sp[0])] + Vector3(0.0, 4.22, 0.0)
		var b: Vector3 = posts[int(sp[1])] + Vector3(0.0, 4.22, 0.0)
		for bi in range(11):
			var u := float(bi) / 10.0
			var droop := sin(u * PI) * 0.38
			_sphere(camp, 0.075, a.lerp(b, u) - Vector3(0.0, droop, 0.0), bulb_m, Vector3.ONE, 8, false)

	# 2. Open-Air Alpine Hot-Drink Bar Pavilion (x = 3.6, z = -48.2, open all sides!)
	var bar_x := 3.6
	var bar_z := -48.2
	for px: float in [bar_x - 2.65, bar_x + 2.65]:
		for pz: float in [bar_z - 1.55, bar_z + 1.55]:
			_cyl(camp, 0.12, 0.14, 3.10, Vector3(px, TERRACE_Y + 1.55, pz), dark_m, 10)
			AlpineTracks.add_cyl_collider(px, pz, 0.20, TERRACE_Y - 0.4, TERRACE_Y + 3.4, "pillar")
	# Snow-capped pitched timber bar canopy
	for side: float in [-1.0, 1.0]:
		var bp := _box(camp, Vector3(6.4, 0.18, 2.45), Vector3(bar_x, TERRACE_Y + 3.52, bar_z + side * 1.02), roof_m, Vector3(side * 22.0, 0.0, 0.0))
		_box(bp, Vector3(6.45, 0.20, 2.48), Vector3(0.0, 0.19, 0.0), snow_m, Vector3.ZERO, false)
	_box(camp, Vector3(6.5, 0.20, 0.30), Vector3(bar_x, TERRACE_Y + 3.98, bar_z), dark_m)
	# Rustic glowing bar sign suspended cleanly below front eaves
	_box(camp, Vector3(4.6, 0.62, 0.12), Vector3(bar_x, TERRACE_Y + 2.86, bar_z + 1.62), dark_m)
	var b_lbl := Label3D.new()
	b_lbl.text = "云巅热饮雪景吧 · APRÈS-SKI BAR"
	b_lbl.position = Vector3(bar_x, TERRACE_Y + 2.86, bar_z + 1.72)
	b_lbl.font_size = 34
	b_lbl.pixel_size = 0.0075
	b_lbl.outline_size = 5
	b_lbl.modulate = Color(1.0, 0.92, 0.68)
	camp.add_child(b_lbl)
	# Oak & brass front bar counter + back bar shelf
	_box(camp, Vector3(4.8, 0.96, 0.82), Vector3(bar_x, TERRACE_Y + 0.48, -47.55), timber_m)
	_box(camp, Vector3(5.0, 0.08, 0.96), Vector3(bar_x, TERRACE_Y + 0.99, -47.55), brass_m)
	_box(camp, Vector3(4.6, 0.90, 0.56), Vector3(bar_x, TERRACE_Y + 0.45, -49.45), timber_m)
	_box(camp, Vector3(4.7, 0.07, 0.64), Vector3(bar_x, TERRACE_Y + 0.93, -49.45), deck_m)
	# Copper Hot Cocoa Boiler + Brass Ginger Tea Urn + Ceramic Mugs
	_cyl(camp, 0.18, 0.21, 0.46, Vector3(2.4, TERRACE_Y + 1.26, -47.55), copper_m, 14)
	_sphere(camp, 0.18, Vector3(2.4, TERRACE_Y + 1.50, -47.55), brass_m, Vector3(1.0, 0.55, 1.0), 12)
	_cyl(camp, 0.16, 0.19, 0.40, Vector3(4.6, TERRACE_Y + 1.23, -47.55), brass_m, 14)
	_sphere(camp, 0.16, Vector3(4.6, TERRACE_Y + 1.44, -47.55), copper_m, Vector3(1.0, 0.55, 1.0), 12)
	for mi in range(5):
		var mx := lerpf(2.9, 4.1, float(mi) / 4.0)
		_cyl(camp, 0.052, 0.046, 0.12, Vector3(mx, TERRACE_Y + 1.09, -47.42), red_m if mi % 2 == 0 else cream_m, 10, Vector3.ZERO, false)
	# Warm glowing bottles on back bar shelf
	for bi in range(6):
		var bx := lerpf(1.8, 5.4, float(bi) / 5.0)
		var bcol := Color(0.92, 0.64, 0.22) if bi % 2 == 0 else Color(0.76, 0.28, 0.20)
		_cyl(camp, 0.04, 0.065, 0.28, Vector3(bx, TERRACE_Y + 1.11, -49.45), _mat(bcol, 0.22, 0.05, bcol, 0.28), 8, Vector3.ZERO, false)
	# 3 Hanging warm bar pendant lights
	for lx: float in [2.0, 3.6, 5.2]:
		_cyl(camp, 0.02, 0.02, 0.55, Vector3(lx, TERRACE_Y + 3.05, -47.55), dark_m, 6, Vector3.ZERO, false)
		_sphere(camp, 0.14, Vector3(lx, TERRACE_Y + 2.72, -47.55), bulb_m, Vector3(1.0, 1.15, 1.0), 10, false)
	var bar_l := OmniLight3D.new(); bar_l.position = Vector3(bar_x, TERRACE_Y + 2.55, -47.55)
	bar_l.light_color = Color(1.0, 0.80, 0.48); bar_l.light_energy = 2.6; bar_l.omni_range = 13.5
	camp.add_child(bar_l); _cabin_lights.append(bar_l)
	# 3 Bar Stools facing the open snow bar (with footrest ring & exact 0.575m top alignment!)
	for sx: float in [2.2, 3.6, 5.0]:
		var sp := Vector3(sx, TERRACE_Y, -46.25)
		_cyl(camp, 0.23, 0.23, 0.07, sp + Vector3(0.0, 0.54, 0.0), deck_m, 14)
		_cyl(camp, 0.045, 0.055, 0.54, sp + Vector3(0.0, 0.27, 0.0), dark_m, 8)
		_cyl(camp, 0.18, 0.20, 0.05, sp + Vector3(0.0, 0.025, 0.0), dark_m, 10)
		var fr := TorusMesh.new(); fr.inner_radius = 0.15; fr.outer_radius = 0.175; fr.rings = 14
		var frmi := MeshInstance3D.new(); frmi.mesh = fr; frmi.material_override = brass_m
		frmi.position = sp + Vector3(0.0, 0.19, 0.0); camp.add_child(frmi)
		_interactables.append({"type": "sit", "pos": sp, "yaw": PI, "h": 0.575, "radius": 1.35, "label": "坐上吧台高脚凳喝热饮"})
	_interactables.append({"type": "cocoa", "pos": Vector3(2.4, TERRACE_Y, -46.8), "radius": 1.85, "label": "在热饮吧点一杯热可可（F 慢饮）"})
	_interactables.append({"type": "tea", "pos": Vector3(4.6, TERRACE_Y, -46.8), "radius": 1.85, "label": "在热饮吧泡一杯高山姜茶（F 慢饮）"})

	# 3. Central Open-Air Stone Firepit & Marshmallow Roasting Circle (x = 6.4, z = -42.8)
	var fp := Node3D.new(); fp.position = FIREPIT_POS; camp.add_child(fp)
	for ri in range(14):
		var a := float(ri) * TAU / 14.0
		_sphere(fp, 0.24, Vector3(cos(a) * 0.92, 0.14, sin(a) * 0.92), stone_m, Vector3(1.18, 0.72, 1.08), 9, false)
	for li in range(4):
		var a := float(li) * TAU / 4.0 + 0.35
		_cyl(fp, 0.075, 0.09, 0.92, Vector3(cos(a) * 0.22, 0.20, sin(a) * 0.22), dark_m, 7, Vector3(76, rad_to_deg(a), 0))
	_fire_flames = Node3D.new(); _fire_flames.position = Vector3(0.0, 0.32, 0.0); fp.add_child(_fire_flames)
	for fi in range(3):
		_cyl(_fire_flames, 0.02, 0.20 - fi * 0.03, 0.68 - fi * 0.10, Vector3((fi - 1) * 0.11, 0.26, (1 - fi) * 0.08),
			_mat(Color(1.0, 0.56 + fi * 0.14, 0.14), 0.2, 0.0, Color(1.0, 0.52, 0.12), 3.6), 10, Vector3.ZERO, false)
	_fire_light = OmniLight3D.new(); _fire_light.position = Vector3(0.0, 1.15, 0.0)
	_fire_light.light_color = Color(1.0, 0.62, 0.24); _fire_light.light_energy = 3.2; _fire_light.omni_range = 14.0
	fp.add_child(_fire_light)
	_fire_sparks = _make_particles(FIREPIT_POS + Vector3(0.0, 0.52, 0.0), Color(1.0, 0.74, 0.28, 0.90), 18, 0.09, Vector3(0, 1.45, 0), 0.32, 1.05)
	_interactables.append({"type": "roast", "pos": FIREPIT_POS + Vector3(0.0, 0.0, 1.55), "radius": 2.4, "label": "在山顶篝火旁烤棉花糖（白 → 金黄！）"})
	# 2 Ergonomic Wool-Cushioned Camp Lounge Chairs flanking the firepit (zero leg/backrest clipping!)
	for cinfo in [
		{"pos": Vector3(4.1, TERRACE_Y, -42.5), "yaw": 1.35},
		{"pos": Vector3(8.6, TERRACE_Y, -42.3), "yaw": -1.35},
	]:
		var cpos: Vector3 = cinfo["pos"]; var cyaw: float = cinfo["yaw"]
		var ch := Node3D.new(); ch.position = cpos; ch.rotation = Vector3(0, cyaw, 0); camp.add_child(ch)
		# Seat depth 0.50m (z in [-0.25, +0.25]), seat top = 0.37 + 0.07 = 0.44m!
		_box(ch, Vector3(0.78, 0.14, 0.50), Vector3(0, 0.37, 0.0), cream_m)
		# Backrest cleanly behind seat (-0.28) with gentle backward recline (-12°)
		_box(ch, Vector3(0.78, 0.62, 0.12), Vector3(0, 0.68, -0.29), cream_m, Vector3(-12, 0, 0))
		_box(ch, Vector3(0.68, 0.14, 0.10), Vector3(0, 0.51, -0.22), throw_m, Vector3(-12, 0, 0))
		for lx: float in [-0.32, 0.32]:
			for lz: float in [-0.20, 0.20]:
				_box(ch, Vector3(0.075, 0.34, 0.075), Vector3(lx, 0.17, lz), dark_m)
		var sit_fwd := Vector3(sin(cyaw), 0.0, cos(cyaw)) * 0.04
		_interactables.append({"type": "sit", "pos": cpos + sit_fwd, "yaw": cyaw, "h": 0.44, "radius": 1.65, "label": "坐下烤火看雪谷远景"})

	# 4. Hero Warm-Lit Nordic Tipi Glamping Tent (open SSW doorway + cozy quilted bed inside!)
	_build_tipi_tent(camp, TENT_HERO_CENTER, 2.45, 4.55, 1.955, true, canvas_glow, accent_canvas, timber_m, bulb_m)
	var bed := Node3D.new(); bed.position = TENT_HERO_CENTER + Vector3(0.18, 0.0, -0.18); bed.rotation_degrees = Vector3(0.0, -22.0, 0.0); camp.add_child(bed)
	# Round plush rug + cozy floor futon bed + quilted duvet + mushroom lamp inside the glowing tipi!
	_cyl(bed, 1.92, 1.92, 0.03, Vector3(0.0, 0.015, 0.0), _mat(Color(0.86, 0.80, 0.72), 0.95), 24, Vector3.ZERO, false)
	_box(bed, Vector3(1.68, 0.24, 1.96), Vector3(0.0, 0.14, 0.0), cream_m)
	for px: float in [-0.42, 0.42]:
		_sphere(bed, 0.28, Vector3(px, 0.34, -0.68), cream_m, Vector3(1.32, 0.42, 0.80), 12)
	_sphere(bed, 0.19, Vector3(0.42, 0.42, -0.48), throw_m, Vector3(1.22, 0.50, 0.42), 10)
	var duvet_root := MeshInstance3D.new()
	duvet_root.mesh = BoxMesh.new(); (duvet_root.mesh as BoxMesh).size = Vector3(1.76, 0.18, 1.32)
	duvet_root.material_override = quilt_m; duvet_root.position = Vector3(0.0, 0.34, 0.30); bed.add_child(duvet_root)
	_duvet_cover = duvet_root
	for qi in range(4):
		_cyl(duvet_root, 0.085, 0.085, 1.76, Vector3(0.0, 0.04, -0.40 + float(qi) * 0.27), quilt_m, 10, Vector3(0, 0, 90))
	_cyl(duvet_root, 0.09, 0.09, 1.80, Vector3(0.0, 0.08, -0.66), _mat(Color(0.95, 0.93, 0.88), 0.88), 10, Vector3(0, 0, 90))
	# Glowing bedside mushroom lantern inside the Tipi
	_cyl(bed, 0.05, 0.07, 0.20, Vector3(1.12, 0.12, -0.45), cream_m, 10)
	_sphere(bed, 0.16, Vector3(1.12, 0.26, -0.45), bulb_m, Vector3(1.15, 0.62, 1.15), 12, false)
	var tent_l := OmniLight3D.new(); tent_l.position = TENT_HERO_CENTER + Vector3(0.0, 2.35, 0.0)
	tent_l.light_color = Color(1.0, 0.78, 0.42); tent_l.light_energy = 2.8; tent_l.omni_range = 10.5
	camp.add_child(tent_l); _cabin_lights.append(tent_l)
	_interactables.append({"type": "bed", "pos": TENT_HERO_CENTER + Vector3(-0.75, 0.0, 1.65), "radius": 2.4, "label": "钻进暖灯帐篷盖厚被子看雪"})

	# 5. Companion Glowing Glamping Tipi on West Snow Bank (-2.4, 18.0, -46.8) + Firewood Stack
	_build_tipi_tent(camp, TENT_COMP_CENTER, 1.82, 3.65, 1.25, false, canvas_glow, accent_canvas, timber_m, bulb_m)
	var tent2_l := OmniLight3D.new(); tent2_l.position = TENT_COMP_CENTER + Vector3(0.0, 1.85, 0.0)
	tent2_l.light_color = Color(1.0, 0.74, 0.38); tent2_l.light_energy = 2.2; tent2_l.omni_range = 8.5
	camp.add_child(tent2_l); _cabin_lights.append(tent2_l)
	# Cozy stacked firewood rack beside companion tipi
	var fw := Node3D.new(); fw.position = TENT_COMP_CENTER + Vector3(1.85, 0.0, 1.25); camp.add_child(fw)
	for lx: float in [-0.45, 0.45]:
		_box(fw, Vector3(0.07, 0.85, 0.42), Vector3(lx, 0.42, 0.0), dark_m)
	for row in range(3):
		for col in range(4):
			_cyl(fw, 0.065, 0.07, 0.48, Vector3(-0.30 + float(col) * 0.20, 0.14 + float(row) * 0.15, 0.0), timber_m, 7, Vector3(90, 0, 0))

	# 6. Preserved Snow-Side Snowboard Rack (west of terrace)
	_box(self, Vector3(1.4, 0.16, 0.52), Vector3(RACK_POS.x, SUMMIT_Y + 0.08, RACK_POS.z), dark_m)
	_box(self, Vector3(0.28, 1.38, 0.04), Vector3(RACK_POS.x - 0.34, SUMMIT_Y + 0.78, RACK_POS.z), _mat(Color(0.14, 0.52, 0.72), 0.30), Vector3(-10, 0, 0))
	_box(self, Vector3(0.28, 1.38, 0.04), Vector3(RACK_POS.x + 0.34, SUMMIT_Y + 0.78, RACK_POS.z), _mat(Color(0.92, 0.42, 0.24), 0.30), Vector3(-10, 0, 0))
	_interactables.append({"type": "board_toggle", "pos": Vector3(RACK_POS.x, SUMMIT_Y, RACK_POS.z + 1.15), "radius": 2.1, "label": "切换单板滑雪模式"})


func _build_tipi_tent(parent: Node3D, center: Vector3, rad: float, height: float, door_ang: float, open_front: bool, canvas_m: Material, trim_m: Material, pole_m: Material, bulb_m: Material) -> void:
	var root := Node3D.new()
	root.position = center
	parent.add_child(root)
	# Conical open-front canvas built as exact seamless smooth SurfaceTool mesh (double-sided so warm interior glows!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 24
	var gap_half := 0.42 if open_front else 0.22
	var apex := Vector3(0.0, height, 0.0)
	for i in range(segs):
		var a0 := float(i) * TAU / float(segs)
		var a1 := float(i + 1) * TAU / float(segs)
		var am := (a0 + a1) * 0.5
		var in_door := absf(wrapf(am - door_ang, -PI, PI)) < gap_half
		var p0 := Vector3(cos(a0) * rad, 0.02, sin(a0) * rad)
		var p1 := Vector3(cos(a1) * rad, 0.02, sin(a1) * rad)
		if in_door:
			# Keep upper triangular hood above doorway (top 40% of cone!)
			var h0 := p0.lerp(apex, 0.56)
			var h1 := p1.lerp(apex, 0.56)
			st.add_vertex(h0); st.add_vertex(h1); st.add_vertex(apex)
		else:
			st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(apex)
	st.generate_normals()
	var cm := (canvas_m as StandardMaterial3D).duplicate() as StandardMaterial3D
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = cm
	root.add_child(mi)

	# Decorative terracotta alpine lower accent band around tent skirt (except doorway!)
	var band_st := SurfaceTool.new()
	band_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs):
		var a0 := float(i) * TAU / float(segs)
		var a1 := float(i + 1) * TAU / float(segs)
		var am := (a0 + a1) * 0.5
		if absf(wrapf(am - door_ang, -PI, PI)) < gap_half:
			continue
		var r_out := rad + 0.025
		var r_hi := lerpf(r_out, 0.025, 0.22)
		var y_hi := height * 0.22
		var b0 := Vector3(cos(a0) * r_out, 0.03, sin(a0) * r_out)
		var b1 := Vector3(cos(a1) * r_out, 0.03, sin(a1) * r_out)
		var t0 := Vector3(cos(a0) * r_hi, y_hi, sin(a0) * r_hi)
		var t1 := Vector3(cos(a1) * r_hi, y_hi, sin(a1) * r_hi)
		band_st.add_vertex(b0); band_st.add_vertex(b1); band_st.add_vertex(t1)
		band_st.add_vertex(b0); band_st.add_vertex(t1); band_st.add_vertex(t0)
	band_st.generate_normals()
	var tm_dup := (trim_m as StandardMaterial3D).duplicate() as StandardMaterial3D
	tm_dup.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bmi := MeshInstance3D.new(); bmi.mesh = band_st.commit(); bmi.material_override = tm_dup
	bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bmi)

	# 8 Real Crossed Pinewood Tipi Poles emerging gracefully through the crown!
	var pole_len := sqrt(rad * rad + height * height) + 0.85
	for pi in range(8):
		var a := float(pi) * TAU / 8.0 + 0.2
		var base_p := Vector3(cos(a) * (rad + 0.04), 0.0, sin(a) * (rad + 0.04))
		var top_p := Vector3(-cos(a) * 0.28, height + 0.72, -sin(a) * 0.28)
		var mid_p := (base_p + top_p) * 0.5
		var p_cyl := _cyl(root, 0.036, 0.048, pole_len, mid_p, pole_m, 7)
		p_cyl.look_at(center + top_p, Vector3.UP)
		p_cyl.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	# Warm glowing hanging apex camp lantern inside + doorway warm hanging bulb!
	_sphere(root, 0.14, Vector3(0.0, height * 0.62, 0.0), bulb_m, Vector3(1.0, 1.25, 1.0), 10, false)
	var d_pos := Vector3(cos(door_ang) * (rad * 0.58), height * 0.48, sin(door_ang) * (rad * 0.58))
	_sphere(root, 0.10, d_pos, bulb_m, Vector3.ONE, 8, false)


# ---------- Preserved Outdoor Basalt Hot Spring (Onsen) ----------

func _build_onsen() -> void:
	var rock_m := _mat(Color(0.24, 0.25, 0.28), 0.84)
	var snow_m := _mat(Color(0.95, 0.97, 1.0), 0.58)
	var lantern_m := _mat(Color(1.0, 0.78, 0.40), 0.20, 0.0, Color(1.0, 0.68, 0.26), 2.5)

	_onsen_water_mat = _mat(Color(0.20, 0.64, 0.74), 0.08, 0.14, Color(0.14, 0.48, 0.58), 0.34, 0.84)
	_cyl(self, ONSEN_R - 0.12, ONSEN_R - 0.12, 0.08, Vector3(ONSEN_CENTER.x, ONSEN_WATER_Y, ONSEN_CENTER.y), _onsen_water_mat, 32, Vector3.ZERO, false)

	for ri in range(22):
		var a := float(ri) * TAU / 22.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.32: continue
		var rx := ONSEN_CENTER.x + cos(a) * (ONSEN_R + 0.08)
		var rz := ONSEN_CENTER.y + sin(a) * (ONSEN_R + 0.08)
		var rr := _rng.randf_range(0.62, 0.96)
		_sphere(self, rr, Vector3(rx, SUMMIT_Y + rr * 0.06, rz), rock_m, Vector3(1.22, 0.64, 1.14), 12)
		_sphere(self, rr * 0.72, Vector3(rx, SUMMIT_Y + rr * 0.38, rz), snow_m, Vector3(1.08, 0.30, 0.98), 10, false)
	_box(self, Vector3(1.15, 0.22, 1.65), Vector3(ONSEN_CENTER.x - ONSEN_R - 0.30, SUMMIT_Y - 0.12, ONSEN_CENTER.y), rock_m)

	_make_particles(Vector3(ONSEN_CENTER.x, ONSEN_WATER_Y + 0.15, ONSEN_CENTER.y), Color(0.95, 0.98, 1.0, 0.34), 24, 1.65, Vector3(0, 0.85, 0), 2.2, 3.6)

	for li in range(4):
		var la := float(li) * TAU / 4.0 + 0.72
		var lx := ONSEN_CENTER.x + cos(la) * (ONSEN_R + 1.15)
		var lz := ONSEN_CENTER.y + sin(la) * (ONSEN_R + 1.15)
		_cyl(self, 0.18, 0.24, 0.78, Vector3(lx, SUMMIT_Y + 0.39, lz), rock_m, 6)
		_box(self, Vector3(0.32, 0.30, 0.32), Vector3(lx, SUMMIT_Y + 0.92, lz), lantern_m, Vector3.ZERO, false)
		_cyl(self, 0.08, 0.46, 0.26, Vector3(lx, SUMMIT_Y + 1.20, lz), rock_m, 6)
		_cyl(self, 0.06, 0.44, 0.14, Vector3(lx, SUMMIT_Y + 1.32, lz), snow_m, 6, Vector3.ZERO, false)
		var ol := OmniLight3D.new(); ol.position = Vector3(lx, SUMMIT_Y + 1.0, lz)
		ol.light_color = Color(1.0, 0.76, 0.42); ol.light_energy = 1.9; ol.omni_range = 8.5
		add_child(ol); _lantern_lights.append(ol)

	_onsen_tray = Node3D.new()
	_onsen_tray.position = Vector3(ONSEN_CENTER.x + 1.05, ONSEN_WATER_Y + 0.03, ONSEN_CENTER.y - 0.65)
	add_child(_onsen_tray)
	_cyl(_onsen_tray, 0.38, 0.35, 0.06, Vector3.ZERO, _mat(Color(0.56, 0.36, 0.20), 0.66), 14)
	_cyl(_onsen_tray, 0.05, 0.09, 0.24, Vector3(-0.10, 0.14, -0.04), _mat(Color(0.95, 0.94, 0.90), 0.28), 10)
	_cyl(_onsen_tray, 0.05, 0.045, 0.10, Vector3(0.11, 0.08, 0.06), _mat(Color(0.76, 0.24, 0.20), 0.30), 10)

	_interactables.append({"type": "onsen", "pos": Vector3(ONSEN_CENTER.x - ONSEN_R + 0.35, SUMMIT_Y, ONSEN_CENTER.y), "radius": 2.6, "label": "泡露天雪景温泉（头顶毛巾 + 温酒）"})


# ---------- Preserved 3-Stage Build-a-Snowman Spot ----------

func _build_snowman_zone() -> void:
	var snow_m := _mat(Color(0.97, 0.98, 1.0), 0.56)
	var coal_m := _mat(Color(0.10, 0.10, 0.12), 0.85)
	var carrot_m := _mat(Color(0.96, 0.44, 0.12), 0.58)
	var scarf_m := _mat(Color(0.84, 0.18, 0.18), 0.84)
	var hat_m := _mat(Color(0.16, 0.16, 0.20), 0.72)

	var base := Node3D.new(); base.position = SNOWMAN_POS; add_child(base)
	_sphere(base, 0.62, Vector3(0, 0.05, 0), snow_m, Vector3(1.15, 0.32, 1.15), 14, false)

	var s1 := Node3D.new(); s1.visible = false; base.add_child(s1)
	_sphere(s1, 0.52, Vector3(0, 0.46, 0), snow_m, Vector3.ONE, 16)
	_sphere(s1, 0.38, Vector3(0, 1.12, 0), snow_m, Vector3.ONE, 16)
	_snowman_parts.append(s1)

	var s2 := Node3D.new(); s2.visible = false; base.add_child(s2)
	_sphere(s2, 0.26, Vector3(0, 1.62, 0), snow_m, Vector3.ONE, 14)
	for ex in [-0.08, 0.08]:
		_sphere(s2, 0.032, Vector3(ex, 1.68, 0.22), coal_m, Vector3.ONE, 8)
	for by in [1.05, 1.24]:
		_sphere(s2, 0.038, Vector3(0, by, 0.35), coal_m, Vector3.ONE, 8)
	_snowman_parts.append(s2)

	var s3 := Node3D.new(); s3.visible = false; base.add_child(s3)
	_cyl(s3, 0.008, 0.042, 0.24, Vector3(0, 1.62, 0.34), carrot_m, 8, Vector3(90, 0, 0))
	var sc_t := TorusMesh.new(); sc_t.inner_radius = 0.20; sc_t.outer_radius = 0.27; sc_t.rings = 14
	var smi := MeshInstance3D.new(); smi.mesh = sc_t; smi.material_override = scarf_m; smi.position = Vector3(0, 1.40, 0); s3.add_child(smi)
	_box(s3, Vector3(0.11, 0.34, 0.05), Vector3(0.16, 1.24, 0.28), scarf_m, Vector3(0, 0, -14))
	_cyl(s3, 0.28, 0.28, 0.05, Vector3(0, 1.84, 0), hat_m, 14)
	_cyl(s3, 0.17, 0.19, 0.28, Vector3(0, 1.98, 0), hat_m, 14)
	_cyl(s3, 0.025, 0.032, 0.52, Vector3(-0.48, 1.20, 0), _mat(Color(0.36, 0.24, 0.14), 0.85), 6, Vector3(0, 0, 62))
	_cyl(s3, 0.025, 0.032, 0.52, Vector3( 0.48, 1.20, 0), _mat(Color(0.36, 0.24, 0.14), 0.85), 6, Vector3(0, 0, -62))
	_snowman_parts.append(s3)

	_interactables.append({"type": "snowman", "pos": SNOWMAN_POS, "radius": 2.4, "label": "滚雪球 · 堆雪人！（1/3）"})


# ---------- Expanded 520-Segment Real-Time Snow Footprints & Carve Trails ----------

func _build_track_pool() -> void:
	_track_mat_foot = _mat(Color(0.62, 0.72, 0.88), 0.90, 0.0, Color.BLACK, 0.0, 0.48)
	_track_mat_carve = _mat(Color(0.54, 0.70, 0.92), 0.84, 0.0, Color.BLACK, 0.0, 0.62)
	_track_mat_powder = _mat(Color(0.70, 0.80, 0.94), 0.92, 0.0, Color.BLACK, 0.0, 0.56)
	for i in range(520):
		var mi := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.24, 0.40)
		mi.mesh = qm; mi.material_override = _track_mat_foot
		mi.visible = false; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_tracks.append({"node": mi, "age": 99.0, "is_carve": false})


func _stamp_track(pos: Vector3, yaw: float, is_carve: bool, powder := false) -> void:
	var item: Dictionary = _tracks[_track_idx]
	_track_idx = (_track_idx + 1) % _tracks.size()
	var mi := item["node"] as MeshInstance3D
	mi.visible = true
	var n := terrain_normal(pos.x, pos.z)
	mi.position = Vector3(pos.x, AlpineTracks.safe_snow_y(pos.x, pos.z) + 0.048, pos.z)
	var b := AlpineTracks.basis_from_normal(n, yaw)
	mi.basis = b * Basis(Vector3.RIGHT, -PI * 0.5)
	if is_carve:
		mi.scale = Vector3(1.55 if powder else 1.22, 2.55 if powder else 2.40, 1.0)
		mi.material_override = _track_mat_powder if powder else _track_mat_carve
	else:
		mi.scale = Vector3(0.78, 0.85, 1.0)
		mi.material_override = _track_mat_foot
	item["age"] = 0.0
	item["is_carve"] = is_carve


func _make_particles(pos: Vector3, col: Color, amt: int, size_f: float, dir: Vector3, spread_r: float, life: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.position = pos; gp.amount = amt; gp.lifetime = life
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(spread_r, 0.12, spread_r)
	pm.direction = dir.normalized(); pm.spread = 28.0
	pm.initial_velocity_min = dir.length() * 0.6; pm.initial_velocity_max = dir.length() * 1.25
	pm.gravity = Vector3(0, 0.18, 0)
	pm.scale_min = size_f * 0.65; pm.scale_max = size_f * 1.35
	var fg := Gradient.new()
	fg.offsets = PackedFloat32Array([0.0, 0.28, 0.72, 1.0])
	fg.colors = PackedColorArray([Color(col.r, col.g, col.b, 0.0), col, Color(col.r, col.g, col.b, col.a * 0.65), Color(col.r, col.g, col.b, 0.0)])
	var fgt := GradientTexture1D.new(); fgt.gradient = fg
	pm.color_ramp = fgt
	gp.process_material = pm
	var rg := Gradient.new()
	rg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	rg.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
	var rgt := GradientTexture2D.new(); rgt.gradient = rg; rgt.fill = GradientTexture2D.FILL_RADIAL
	rgt.fill_from = Vector2(0.5, 0.5); rgt.fill_to = Vector2(0.98, 0.5); rgt.width = 64; rgt.height = 64
	var qm := QuadMesh.new(); qm.size = Vector2(1.0, 1.0)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1, 1, 1, 1); m.albedo_texture = rgt
	m.vertex_color_use_as_albedo = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	qm.material = m; gp.draw_pass_1 = qm; add_child(gp); return gp


func _setup_snow_particles() -> void:
	_snow_particles = GPUParticles3D.new()
	_snow_particles.amount = 380; _snow_particles.lifetime = 5.5
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28.0, 10.0, 28.0)
	pm.direction = Vector3(0.28, -1.0, 0.18); pm.spread = 24.0
	pm.initial_velocity_min = 1.6; pm.initial_velocity_max = 3.2
	pm.gravity = Vector3(0, -0.4, 0)
	_snow_particles.process_material = pm
	var sm := SphereMesh.new(); sm.radius = 0.055; sm.height = 0.11; sm.radial_segments = 6
	sm.material = _mat(Color(1.0, 1.0, 1.0), 0.5, 0.0, Color(0.92, 0.96, 1.0), 0.25, 0.85)
	_snow_particles.draw_pass_1 = sm; add_child(_snow_particles)

	_spray_l = _make_particles(Vector3.ZERO, Color(0.96, 0.98, 1.0, 0.74), 28, 0.30, Vector3(-1.6, 1.2, -1.9), 0.20, 0.48)
	_spray_r = _make_particles(Vector3.ZERO, Color(0.96, 0.98, 1.0, 0.74), 28, 0.30, Vector3( 1.6, 1.2, -1.9), 0.20, 0.48)
	_powder_spray = _make_particles(Vector3.ZERO, Color(0.98, 0.99, 1.0, 0.68), 44, 0.62, Vector3(0.0, 1.6, -2.4), 0.55, 0.75)
	_spark_particles = _make_particles(Vector3.ZERO, Color(1.0, 0.80, 0.26, 0.95), 26, 0.14, Vector3(0.0, 1.4, -2.2), 0.16, 0.32)
	_spray_l.emitting = false; _spray_r.emitting = false; _powder_spray.emitting = false; _spark_particles.emitting = false

	_star_burst = _make_particles(Vector3.ZERO, Color(1.0, 0.88, 0.30, 0.98), 22, 0.22, Vector3(0.0, 2.2, 0.0), 0.38, 0.55)
	_star_burst.one_shot = true
	_star_burst.explosiveness = 0.94
	_star_burst.emitting = false


# ---------- Audio ----------

func _init_audio() -> void:
	_fx_player = AudioStreamPlayer.new(); _fx_player.volume_db = -6.0; add_child(_fx_player)
	_star_player = AudioStreamPlayer.new(); _star_player.volume_db = -7.0; add_child(_star_player)
	_wav_chime = _bake_tone([587.33, 880.0], 0.34)
	_wav_star = _bake_tone([1046.5, 1318.5, 1568.0], 0.28)
	_wav_trick = _bake_tone([659.25, 987.77, 1318.5], 0.46)
	_wav_bail = _bake_bail_wav()
	_wav_rail_hit = _bake_tone([820.0, 1260.0], 0.18)
	_wav_bell = _bake_tone([523.25, 659.25, 783.99, 1046.5], 0.85)
	_wav_crunch = _bake_noise_loop(0.32, 0.40, 0.25)
	_wav_sip = _bake_noise_loop(0.30, 0.24, 0.22)

	_fire_player = AudioStreamPlayer.new(); _fire_player.volume_db = -30.0
	_fire_player.stream = _bake_noise_loop(2.0, 0.16, 0.42, true); add_child(_fire_player)
	_onsen_player = AudioStreamPlayer.new(); _onsen_player.volume_db = -30.0
	_onsen_player.stream = _bake_noise_loop(2.0, 0.22, 0.32, true); add_child(_onsen_player)
	_cable_player = AudioStreamPlayer.new(); _cable_player.volume_db = -30.0
	_cable_player.stream = _bake_tone([110.0, 165.0], 1.6, true); add_child(_cable_player)
	_bgm_player = AudioStreamPlayer.new(); _bgm_player.volume_db = -14.0
	_bgm_player.stream = _bake_winter_bgm(); add_child(_bgm_player)


func _bake_bail_wav() -> AudioStreamWAV:
	# Heavy snow impact thump + descending wipeout fail tone!
	var sr := 22050; var n := int(sr * 0.52); var d := PackedByteArray(); d.resize(n * 2)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 8089
	for i in range(n):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.14)
		var thud := sin(t * TAU * lerpf(135.0, 48.0, clampf(t / 0.24, 0.0, 1.0))) * exp(-t * 9.0) * 0.55
		var buzz := sin(t * TAU * lerpf(240.0, 118.0, clampf(t / 0.45, 0.0, 1.0))) * exp(-t * 4.5) * 0.24
		var snow_poof := lp * exp(-t * 6.5) * 0.45
		var iv := int(clampf(thud + buzz + snow_poof, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = d
	return w


func _bake_tone(freqs: Array, dur: float, loop := false) -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * dur); var d := PackedByteArray(); d.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(sr); var v := 0.0
		for fi in range(freqs.size()):
			var f: float = float(freqs[fi])
			var env := 1.0 if loop else exp(-(maxf(0.0, t - fi * 0.045)) * 4.8)
			v += sin(t * TAU * f) * env * (0.28 / float(freqs.size()))
		var iv := int(clampf(v, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = d
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n
	return w


func _bake_noise_loop(dur: float, lp_k: float, amp: float, loop := false) -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * dur); var d := PackedByteArray(); d.resize(n * 2)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 2027
	for i in range(n):
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), lp_k)
		var pop := 0.25 if (loop and rng.randf() < 0.0012) else 0.0
		var iv := int(clampf((lp + pop) * amp, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = d
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n
	return w


func _bake_winter_bgm() -> AudioStreamWAV:
	var sr := 22050; var notes := [523.25, 659.25, 783.99, 659.25, 587.33, 493.88, 392.0, 493.88]
	var step_s := 0.72; var n := int(sr * step_s * notes.size()); var d := PackedByteArray(); d.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(sr); var idx := int(t / step_s) % notes.size(); var lt := fmod(t, step_s)
		var v := (sin(t * TAU * notes[idx]) + sin(t * TAU * notes[idx] * 2.0) * 0.25) * exp(-lt * 3.8) * 0.22
		var iv := int(clampf(v, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n; w.data = d; return w


func _play_fx(wav: AudioStreamWAV, db := -6.0) -> void:
	if _sfx_on and _fx_player != null and wav != null:
		_fx_player.stream = wav; _fx_player.volume_db = db; _fx_player.play()


# ---------- Process Loop ----------

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _finish_bell_cd > 0.0: _finish_bell_cd = maxf(0.0, _finish_bell_cd - delta)
	if _rail_exit_cd > 0.0: _rail_exit_cd = maxf(0.0, _rail_exit_cd - delta)
	if _carve_switch_cd > 0.0: _carve_switch_cd = maxf(0.0, _carve_switch_cd - delta)
	if _hp_launch_cd > 0.0: _hp_launch_cd = maxf(0.0, _hp_launch_cd - delta)
	if _kicker_launch_cd > 0.0: _kicker_launch_cd = maxf(0.0, _kicker_launch_cd - delta)
	if _land_boost_timer > 0.0: _land_boost_timer = maxf(0.0, _land_boost_timer - delta)
	if _star_streak_t > 0.0:
		_star_streak_t = maxf(0.0, _star_streak_t - delta)
		if _star_streak_t <= 0.0: _star_streak = 0
	if _bump_sfx_cd > 0.0: _bump_sfx_cd = maxf(0.0, _bump_sfx_cd - delta)

	_update_stars(t)

	_update_gondola(delta)

	if _fire_flames != null:
		_fire_flames.scale = Vector3(1.0 + sin(t * 14.0) * 0.08, 0.94 + sin(t * 19.0) * 0.14, 1.0)
	if _fire_light != null:
		_fire_light.light_energy = 3.0 + sin(t * 11.0) * 0.42
	if _camp_flames != null:
		_camp_flames.scale = Vector3(1.0 + sin(t * 12.5) * 0.09, 0.92 + sin(t * 17.5) * 0.16, 1.0)
	if _camp_light != null:
		_camp_light.light_energy = 3.1 + sin(t * 9.5) * 0.48
	if _onsen_tray != null:
		_onsen_tray.position.y = ONSEN_WATER_Y + 0.03 + sin(t * 1.6) * 0.014
		_onsen_tray.rotation = Vector3(sin(t * 1.1) * 0.03, t * 0.10, cos(t * 1.3) * 0.03)
	var a_cols := [Color(0.18, 0.96, 0.66), Color(0.28, 0.80, 1.0), Color(0.68, 0.42, 0.98)]
	for ai in range(_aurora_mats.size()):
		var ac: Color = a_cols[ai]
		var base_a: float = float(PRESETS[_preset_idx]["aurora_a"]) * 0.68
		_aurora_mats[ai].albedo_color = Color(ac.r, ac.g, ac.b, maxf(0.0, base_a * (0.80 + 0.20 * sin(t * (0.35 + ai * 0.12) + ai))))

	for i in range(_onsen_ripples.size() - 1, -1, -1):
		var rp: Dictionary = _onsen_ripples[i]
		rp["age"] = float(rp["age"]) + delta
		var rmi := rp["node"] as MeshInstance3D
		var rm := rp["mat"] as StandardMaterial3D
		var u: float = float(rp["age"]) / 1.9
		if u >= 1.0:
			rmi.queue_free(); _onsen_ripples.remove_at(i)
		else:
			rmi.scale = Vector3(lerpf(0.28, 1.9, u), 0.15, lerpf(0.28, 1.9, u))
			rm.albedo_color.a = (1.0 - u) * 0.55

	# Age & fade 520-segment snow footprints / carve tracks (24s persistence!)
	for tr in _tracks:
		var age: float = float(tr["age"])
		if age < 24.0:
			tr["age"] = age + delta
			var mi := tr["node"] as MeshInstance3D
			if age + delta >= 24.0: mi.visible = false

	# Combo decay & auto-settlement (PAUSE countdown while airborne or grinding rails so combos never cash out mid-trick!)
	if _combo_timer > 0.0 and not (_boarding and (_board_air or _on_rail_idx >= 0)):
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_bank_combo()
	_update_combo_hud(delta)

	# Marshmallow roasting tick at open summit stone firepit
	if _roast_active and _walker.get_item_kind() == "skewer":
		if _walker.world_pos.distance_to(FIREPIT_POS) < 2.8:
			_roast_timer = clampf(_roast_timer + delta * 0.24, 0.0, 1.0)
			_walker.set_roast_progress(_roast_timer)
			if _roast_timer >= 0.62 and _roast_timer - delta * 0.24 < 0.62:
				_show_toast("棉花糖烤至金黄酥香啦！按 F 趁热吃~")
				_play_fx(_wav_chime, -10.0)
		else:
			_roast_active = false; _walker.is_roasting = false

	# Input & physics
	var input_dir := Vector3.ZERO; var want_run := false; var want_jump := false
	if not _riding_gondola and not _boarding and not _menu_open and not WorldHub.is_menu_open():
		var f := Vector3(-sin(_cam_yaw), 0.0, -cos(_cam_yaw)); var r := Vector3(cos(_cam_yaw), 0.0, -sin(_cam_yaw))
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_dir += f
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_dir -= f
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_dir -= r
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_dir += r
		want_run = Input.is_key_pressed(KEY_SHIFT)
		want_jump = Input.is_key_pressed(KEY_SPACE)

	if _boarding:
		_step_snowboard(delta)
	elif not _riding_gondola:
		_walker.step_locomotion(delta, input_dir, want_run, want_jump, Callable(self, "_get_ground_y"), Callable(self, "_resolve_xz"), Callable(self, "_get_surface"))
		if _walker.grounded and not _walker.is_sitting and not _walker.is_soaking and _get_surface(_walker.world_pos) == "snow":
			if _walker.world_pos.distance_to(_last_track_pos) > 0.56:
				_stamp_track(_walker.world_pos, _walker.facing_yaw, false, false)
				_last_track_pos = _walker.world_pos
		if _walker.is_soaking:
			_ripple_cd -= delta
			if _ripple_cd <= 0.0:
				_ripple_cd = 1.25
				_spawn_ripple(_walker.world_pos)

	_update_ambient_audio()

	if _snow_particles != null and _cam != null:
		_snow_particles.global_position = _cam.global_position + Vector3(0.0, 4.5, 0.0)

	_update_camera(delta)
	_update_prompts()
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0 and _toast_panel != null: _toast_panel.visible = false


# ---------- 3-Station Panoramic Gondola System ----------

func _update_gondola(delta: float) -> void:
	var speed := 0.022
	if _gondola_dwell > 0.0:
		_gondola_dwell -= delta
	else:
		_gondola_t += _gondola_dir * speed * delta
		if _gondola_t >= 1.0:
			_gondola_t = 1.0; _gondola_dir = -1.0; _gondola_dwell = 2.4
			if _riding_gondola and _ride_target_station == "top": _finish_gondola_ride("top")
		elif _gondola_t <= 0.0:
			_gondola_t = 0.0; _gondola_dir = 1.0; _gondola_dwell = 2.4
			if _riding_gondola and _ride_target_station == "low": _finish_gondola_ride("low")
	for bw in _bullwheels:
		bw.rotation.y += delta * (0.0 if _gondola_dwell > 0.0 else 0.72 * _gondola_dir)
	for gi in range(_gondolas.size()):
		var g: Dictionary = _gondolas[gi]
		var tt := 0.0
		if gi == _ride_idx and _riding_gondola:
			tt = _gondola_t
		else:
			var raw_t := fposmod(_gondola_t + float(g["phase"]), 1.0)
			tt = raw_t if int(g["dir_sign"]) > 0 else (1.0 - raw_t)
		var cp := AlpinePark.get_gondola_cable_pos(tt)
		var gn := g["node"] as Node3D
		# Hanger top sits at +2.52 above cabin origin -> cabin center = cable_y - 2.52!
		gn.position = Vector3(cp.x + float(g["ox"]), cp.y - 2.52, cp.z)


func _board_gondola(from_station: String) -> void:
	_walker.stand_up(_walker.world_pos)
	if _boarding: _set_boarding(false)
	_riding_gondola = true
	_ride_idx = 0
	if from_station == "top":
		_ride_target_station = "low"
		_gondola_t = 1.0; _gondola_dir = -1.0
	elif from_station == "mid":
		_ride_target_station = "top"
		_gondola_t = 0.50; _gondola_dir = 1.0
	else:
		_ride_target_station = "top"
		_gondola_t = 0.0; _gondola_dir = 1.0
	_gondola_dwell = 0.0
	_walker.set_in_gondola(true)
	if _skip_btn != null: _skip_btn.visible = true
	_cam_pitch = 0.16
	_cam_yaw = 0.0 if from_station == "top" else PI
	_show_toast("全景缆车启程！拖动鼠标 360° 俯瞰三大雪道 · 按 E 直达终点站")
	_play_fx(_wav_chime, -8.0)


func _finish_gondola_ride(dest_station: String) -> void:
	_riding_gondola = false
	if _skip_btn != null: _skip_btn.visible = false
	_walker.set_in_gondola(false)
	var dest := Vector3(AlpineTracks.GONDOLA_TOP_XZ.x, SUMMIT_Y + 0.24, AlpineTracks.GONDOLA_TOP_XZ.y + 4.8)
	var yaw := 0.0
	var sname := "云巅木屋缆车站"
	if dest_station == "low":
		dest = Vector3(AlpineTracks.GONDOLA_LOW_XZ.x, BASE_Y + 0.24, AlpineTracks.GONDOLA_LOW_XZ.y - 4.8)
		yaw = PI
		sname = "山脚营地缆车站"
	elif dest_station == "mid":
		dest = Vector3(AlpineTracks.GONDOLA_MID_XZ.x, AlpineTracks.MID_STATION_Y + 0.24, AlpineTracks.GONDOLA_MID_XZ.y + 4.8)
		sname = "中段观景换乘站"
	_walker.place_at(dest, yaw)
	_cam_yaw = PI if dest_station != "low" else 0.0
	_show_toast("已抵达【%s】！" % sname)
	_play_fx(_wav_chime, -8.0)


# ---------- Modes, Instant Summit Warp & Boarding Setup ----------

func _warp_to_summit_start(auto_board := true, mode := "") -> void:
	if _riding_gondola:
		_riding_gondola = false
		if _skip_btn != null: _skip_btn.visible = false
		_walker.set_in_gondola(false)
	if mode != "":
		_play_mode = mode
	_walker.stand_up(Vector3(0.0, SUMMIT_Y, SLOPE_Z_TOP - 0.8))
	if _play_mode == "park":
		var pz := 16.0
		var px := AlpineTracks.west_cx(pz)
		_walker.place_at(Vector3(px, AlpineTracks.safe_snow_y(px, pz) + 0.07, pz), -0.32)
	else:
		_walker.place_at(Vector3(0.0, SUMMIT_Y + 0.07, SLOPE_Z_TOP + 0.4), 0.0)
	_last_track_pos = _walker.world_pos
	_reset_stars()
	if auto_board:
		_set_boarding(true, false)
		if _play_mode == "park":
			_board_heading = -0.35
			_board_spd = 9.0
			_show_toast("1200m 极限单板公园赛开始！双超级U型池 · 8条滑竿 · 6连大跳台！")
		elif _play_mode == "slalom":
			_board_spd = 7.5
			_show_toast("1200m 旗门竞速挑战开始！全速穿越 %d 道旗门冲向山脚终点！" % _slalom_gates.size())
		else:
			_show_toast("已闪回云巅出发门！1200m 超级三线雪道自由畅滑~")
	else:
		_set_boarding(false)
		_show_toast("已一键回到云巅出发台！")
	_refresh_status()


func _cycle_play_mode() -> void:
	var order := ["free", "slalom", "park"]
	var ni := (order.find(_play_mode) + 1) % order.size()
	_play_mode = order[ni]
	if _play_mode == "free":
		_show_toast("已切换为【自由畅滑漫游】模式：三线雪道/木屋/温泉/缆车随心玩~")
	else:
		_warp_to_summit_start(true, _play_mode)
	_refresh_status()


func _set_boarding(enabled: bool, auto_reposition := true) -> void:
	_boarding = enabled
	_walker.set_snowboarding(enabled)
	if enabled:
		_walker.stand_up(_walker.world_pos)
		var on_slope_now := _walker.world_pos.z >= SLOPE_Z_TOP and _walker.world_pos.z <= SLOPE_Z_BOT + 2.0
		_board_spd = 6.2 if (auto_reposition or on_slope_now) else 3.2
		if auto_reposition and _walker.world_pos.z < SLOPE_Z_TOP - 2.0:
			_walker.place_at(Vector3(slope_cx(SLOPE_Z_TOP), SUMMIT_Y + 0.07, SLOPE_Z_TOP + 0.5), 0.0)
			_board_heading = 0.0
			_reset_stars()
		else:
			var cur_yaw := wrapf(_walker.facing_yaw, -PI, PI)
			_board_heading = clampf(cur_yaw, -1.15, 1.15) if on_slope_now else cur_yaw
			var g_now := _get_ground_y(_walker.world_pos)
			if _walker.world_pos.y < g_now + 0.07:
				_walker.world_pos.y = g_now + 0.07
		_board_vy = 0.0; _board_air = false
		_board_run_active = false; _board_run_t = 0.0; _run_started_high = (_walker.world_pos.z <= 48.0)
		_gates_cleared = 0; _gate_streak = 0
		_trick_score = 0; _combo_pts = 0; _combo_mult = 0; _combo_timer = 0.0; _combo_last_text = ""
		_wipeout_count = 0; _bail_timer = 0.0; _cam_shake = 0.0
		_reset_air_trick_state()
		_on_rail_idx = -1; _rail_exit_cd = 0.0; _routes_touched.clear()
		_cam_yaw = _board_heading + PI
		_cam_pitch = 0.24; _cam_dist = 5.6
		for g in _slalom_gates:
			g["cleared"] = false
			(g["mat"] as StandardMaterial3D).albedo_color = g["orig_col"]
			(g["mat"] as StandardMaterial3D).emission_enabled = false
		_show_toast("单板已唤起！鼠标左右移/A-D 控方向 · 吃路边金星连击 · S 后空翻/松开再按W 前空翻 · G 抓板")
		_play_fx(_wav_chime, -8.0)
	else:
		# Do NOT let dismounting mid-air or during a wipeout exploit-bank an unlanded combo!
		if not _board_air and _bail_timer <= 0.0:
			_bank_combo()
		else:
			_combo_pts = 0; _combo_mult = 0; _combo_timer = 0.0; _combo_last_text = ""
		_spray_l.emitting = false; _spray_r.emitting = false
		_powder_spray.emitting = false; _spark_particles.emitting = false
		_board_run_active = false
		_bail_timer = 0.0
		_land_boost_timer = 0.0
		_grab_locked = false
		_on_rail_idx = -1
		if _trick_panel != null: _trick_panel.visible = false
		if _air_panel != null: _air_panel.visible = false
		_refresh_status()


func _reset_air_trick_state(keep_vis := false) -> void:
	_air_time = 0.0
	_air_spin_accum = 0.0
	_air_spin_vel = 0.0
	_air_flip_accum = 0.0
	_air_flip_vel = 0.0
	_air_grab_time = 0.0
	_board_grab = 0.0
	_grab_locked = false
	if not keep_vis:
		_board_spin_vis = 0.0
		_board_flip_vis = 0.0
	_air_from_halfpipe = false
	_air_from_big_air = false
	# Snapshot keys held at takeoff so accelerating (W), jumping (Space), or carving (A/D) off a lip NEVER causes unintended wipeouts!
	_air_lock_w = Input.is_key_pressed(KEY_W)
	_air_lock_up = Input.is_key_pressed(KEY_UP)
	_air_lock_s = Input.is_key_pressed(KEY_S)
	_air_lock_down = Input.is_key_pressed(KEY_DOWN)
	_air_lock_space = Input.is_key_pressed(KEY_SPACE)
	var st := (1 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0) - (1 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0)
	_air_lock_steer_sign = st
	_air_lock_steer_t = 0.45 if st != 0 else 0.0


# ---------- Trick & Combo Helpers ----------

func _add_combo(pts: int, label_txt: String) -> void:
	_combo_pts += pts
	_combo_mult = mini(12, _combo_mult + 1)
	_combo_timer = 4.2
	_combo_last_text = label_txt
	_spawn_float_text("%s  +%d" % [label_txt, pts])


func _bank_combo() -> void:
	if _combo_pts <= 0:
		return
	var gained := _combo_pts * maxi(1, _combo_mult)
	_trick_score += gained
	_spawn_float_text("连招结算！+%d pts (×%d)" % [gained, maxi(1, _combo_mult)])
	_combo_pts = 0
	_combo_mult = 0
	_combo_timer = 0.0
	_combo_last_text = ""
	_play_fx(_wav_trick, -9.0)
	_refresh_status()


func _spawn_float_text(txt: String, is_danger := false) -> void:
	if _float_lbl == null: return
	_float_lbl.text = txt
	_float_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32) if is_danger else Color(1.0, 0.90, 0.42))
	_float_lbl.visible = true
	_float_t = 2.05 if is_danger else 1.65


func _update_combo_hud(delta: float) -> void:
	if _trick_panel != null and _trick_lbl != null:
		if _boarding:
			_trick_panel.visible = true
			var c_txt := ("  |  连招 %s: %d ×%d" % [_combo_last_text, _combo_pts, _combo_mult]) if _combo_pts > 0 else ""
			var spd_kmh := int(_board_spd * 3.6)
			var total_m := int(SLOPE_Z_BOT - SLOPE_Z_TOP)
			var cur_m := clampi(int(roundf(_walker.world_pos.z - SLOPE_Z_TOP)), 0, total_m)
			var mode_info := ""
			if _play_mode == "slalom":
				mode_info = "旗门 %d/%d · %.1fs" % [_gates_cleared, _slalom_gates.size(), _board_run_t]
			elif _play_mode == "park":
				mode_info = "公园特技 %d pts" % _trick_score
			else:
				mode_info = "特技 %d pts · 旗门 %d/%d" % [_trick_score, _gates_cleared, _slalom_gates.size()]
			var fall_txt := (" · 摔%d" % _wipeout_count) if _wipeout_count > 0 else ""
			var star_txt := "★ %d/%d" % [_stars_collected, _stars.size()]
			_trick_lbl.text = "⚡ %d km/h  |  %dm/%dm  |  %s  |  %s%s%s" % [spd_kmh, cur_m, total_m, star_txt, mode_info, fall_txt, c_txt]
		else:
			_trick_panel.visible = false
	# Live Altitude-Aware Mid-Air Dual-Axis Attitude & Safe-Landing Indicator Pill!
	if _air_panel != null and _air_lbl != null:
		var active_air := _boarding and _board_air and (absf(_air_spin_accum) > 0.22 or absf(_air_flip_accum) > 0.22 or _board_grab > 0.1 or _air_grab_time > 0.05)
		if active_air:
			_air_panel.visible = true
			var cur_p := _walker.world_pos
			var air_h := maxf(0.0, cur_p.y - (_get_ground_y(cur_p) + 0.07))
			var descending := _board_vy < -0.35
			var near_ground := (descending and air_h < 3.4) or air_h < 1.35
			var flip_err := absf(wrapf(_air_flip_accum, -PI, PI))
			var spin_err := absf(wrapf(_air_spin_accum, -PI * 0.5, PI * 0.5))
			var flip_bad := absf(_air_flip_accum) > 0.90 and flip_err > 1.75
			var spin_bad := absf(_air_spin_accum) > 0.90 and spin_err > 1.42
			var grab_bad := false
			var bits: Array[String] = []
			bits.append("%s %.1fm" % ["⬇" if descending else "⬆", air_h])
			if absf(_air_spin_accum) > 0.22:
				bits.append("🌀 转体 %d°" % int(roundf(rad_to_deg(absf(_air_spin_accum)))))
			if absf(_air_flip_accum) > 0.22:
				bits.append("🔄 %s %d°" % ["前空翻" if _air_flip_accum > 0.0 else "后空翻", int(roundf(rad_to_deg(absf(_air_flip_accum))))])
			if _board_grab > 0.35:
				bits.append("✋ 抓板中")
			elif _air_grab_time >= 0.14:
				bits.append("✋ 抓板✓")
			var any_unready := flip_bad or spin_bad or grab_bad
			if any_unready and near_ground:
				var why := "即将落地·空翻未翻正!" if flip_bad else "即将落地·转体偏斜!"
				bits.append("⚠ " + why)
				_air_panel.add_theme_stylebox_override("panel", _air_style_warn)
				_air_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.86))
			elif any_unready:
				var tip := "空翻/转体中 · 松手自动找平"
				bits.append("✨ " + tip)
				_air_panel.add_theme_stylebox_override("panel", _air_style_mid)
				_air_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.78))
			else:
				bits.append("✅ 姿态回正 · 稳健落地")
				_air_panel.add_theme_stylebox_override("panel", _air_style_ok)
				_air_lbl.add_theme_color_override("font_color", Color(0.84, 1.0, 0.90))
			_air_lbl.text = "  |  ".join(bits)
		else:
			_air_panel.visible = false
	if _toast_panel != null:
		var t_top := 146.0 if (_air_panel != null and _air_panel.visible) else 104.0
		_toast_panel.offset_top = t_top
		_toast_panel.offset_bottom = t_top + 40.0
	if _float_lbl != null and _float_t > 0.0:
		_float_t -= delta
		var u := clampf(1.0 - _float_t / 1.85, 0.0, 1.0)
		var base_fy := 196.0 if (_toast_panel != null and _toast_panel.visible and _air_panel != null and _air_panel.visible) else 160.0
		_float_lbl.offset_top = base_fy - u * 22.0
		_float_lbl.modulate.a = clampf(_float_t * 1.4, 0.0, 1.0)
		if _float_t <= 0.0:
			_float_lbl.visible = false


func _reset_stars() -> void:
	_stars_collected = 0
	_star_streak = 0
	_star_streak_t = 0.0
	if _stars_mm == null: return
	for i in range(_stars.size()):
		_stars[i]["collected"] = false
		_stars_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, _stars[i]["pos"] as Vector3))


func _update_stars(t: float) -> void:
	if _stars_mm == null or _stars.is_empty(): return
	for i in range(_stars.size()):
		var st: Dictionary = _stars[i]
		if bool(st["collected"]):
			continue
		var bp: Vector3 = st["pos"]
		var ph: float = float(st["phase"])
		var b := Basis(Vector3.UP, t * 2.2 + ph)
		_stars_mm.set_instance_transform(i, Transform3D(b, bp + Vector3(0.0, sin(t * 2.8 + ph) * 0.14, 0.0)))


func _check_star_pickups(p: Vector3) -> void:
	if _stars_mm == null or _stars.is_empty(): return
	var rider_c := p + Vector3(0.0, 0.95, 0.0)
	for i in range(_stars.size()):
		var st: Dictionary = _stars[i]
		if bool(st["collected"]): continue
		var sp: Vector3 = st["pos"]
		if absf(sp.z - rider_c.z) > 2.6: continue
		if sp.distance_squared_to(rider_c) <= 4.6: # ~2.14m generous exhilarating pickup radius!
			st["collected"] = true
			_stars_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), sp))
			_stars_collected += 1
			_star_streak = mini(12, _star_streak + 1)
			_star_streak_t = 3.2
			var bonus := 100 + (_star_streak - 1) * 15
			_add_combo(bonus, "★ 吃星 %d/%d" % [_stars_collected, _stars.size()])
			if _star_burst != null:
				_star_burst.global_position = sp
				_star_burst.restart()
				_star_burst.emitting = true
			if _sfx_on and _star_player != null and _wav_star != null:
				_star_player.stream = _wav_star
				_star_player.pitch_scale = clampf(0.92 + float(_star_streak - 1) * 0.065, 0.92, 1.56)
				_star_player.play()


func _compute_mouse_steer() -> float:
	if not _mouse_steer_on or not _mouse_steer_armed or _orbit_drag or _menu_open or WorldHub.is_menu_open():
		return 0.0
	var vp := get_viewport()
	if vp == null: return 0.0
	var sz := vp.get_visible_rect().size
	if sz.x < 10.0 or sz.y < 10.0: return 0.0
	var mp := vp.get_mouse_position()
	# Ignore cursor resting outside viewport or hovering top/bottom UI bars!
	if mp.x < 2.0 or mp.x > sz.x - 2.0 or mp.y < 58.0 or mp.y > sz.y - 46.0:
		return 0.0
	var nx := clampf((mp.x - sz.x * 0.5) / (sz.x * 0.36), -1.0, 1.0)
	if absf(nx) <= 0.10:
		return 0.0
	var mag := (absf(nx) - 0.10) / 0.90
	# Negative sign aligns screen Left (nx < 0) -> +steer (Left carve), Right (nx > 0) -> -steer (Right carve)!
	return -signf(nx) * (mag * (0.45 + 0.55 * mag))


# ---------- Upgraded Multi-Route Snowboard Physics (Halfpipe + Rails + Big Air + Tricks) ----------

func _step_snowboard(delta: float) -> void:
	if _menu_open or WorldHub.is_menu_open(): return
	var kb_steer := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): kb_steer += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): kb_steer -= 1.0
	# Mouse steers seamlessly on the snow (keyboard A/D overrides cleanly, and mid-air stays A/D only so cursor never triggers accidental spins!)
	var steer := kb_steer
	if not _board_air and _on_rail_idx < 0 and absf(kb_steer) < 0.05:
		steer = _compute_mouse_steer()
	var want_tuck := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var want_brake := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var want_jump := Input.is_key_pressed(KEY_SPACE)
	var want_grab := Input.is_key_pressed(KEY_G)

	var p := _walker.world_pos
	var zone := AlpineTracks.get_zone(p.x, p.z)
	var rid := AlpineTracks.get_route_id(p.x, p.z)
	if rid != "" and not _routes_touched.has(rid):
		_routes_touched.append(rid)

	var on_slope := p.z >= SLOPE_Z_TOP and p.z <= SLOPE_Z_BOT + 2.0
	if on_slope and not _board_run_active:
		_board_run_active = true
		_board_run_t = 0.0
		_run_started_high = (p.z <= 48.0)
	if _board_run_active:
		_board_run_t += delta

	# --- 0. Wipeout Bail Tumble & Recovery Stun (Penalty after failed flip / spin / late grab!) ---
	if _bail_timer > 0.0:
		_bail_timer = maxf(0.0, _bail_timer - delta)
		_board_spd = maxf(0.0, _board_spd - 6.8 * delta)
		p.x += sin(_board_heading) * _board_spd * delta
		p.z += cos(_board_heading) * _board_spd * delta
		p.x = clampf(p.x, -78.0, 84.0)
		p.z = clampf(p.z, -54.0, SLOPE_Z_BOT + 50.0)
		var b_col := AlpineTracks.resolve_world_colliders(p, 0.44, 1.65)
		p = b_col["pos"]
		if bool(b_col["hit"]):
			_board_spd *= 0.45
		p = _resolve_xz(p, 0.42)
		var b_gy := _get_ground_y(p)
		p.y = b_gy + 0.07
		var b_gy_ah := _get_ground_y(Vector3(p.x + sin(_board_heading) * 0.9, p.y, p.z + cos(_board_heading) * 0.9))
		var b_pitch := atan2(b_gy - b_gy_ah, 0.9)
		_walker.world_pos = p; _walker.facing_yaw = _board_heading; _walker.grounded = true
		_walker.update_snowboard_visual(delta, _board_spd, 0.0, b_pitch, 0.0, false, 0.0, false, zone, 0, 0.0, _bail_timer / BAIL_DURATION)
		_spray_l.emitting = _bail_timer > 0.45
		_spray_l.global_position = p + Vector3(-0.35, 0.22, 0.0)
		_spray_r.emitting = _bail_timer > 0.45
		_spray_r.global_position = p + Vector3(0.35, 0.22, 0.0)
		_powder_spray.emitting = _bail_timer > 0.35
		_powder_spray.global_position = p + Vector3(0.0, 0.35, 0.0)
		_spark_particles.emitting = false
		_cam_yaw = lerp_angle(_cam_yaw, _board_heading + PI, clampf(delta * 4.5, 0.0, 1.0))
		return

	# --- A. Magnetic Rail Grinding Mode ---
	if _on_rail_idx >= 0:
		var r: Dictionary = AlpinePark.RAILS[_on_rail_idx]
		_board_spd = clampf(maxf(_board_spd, 11.5) + (1.8 if want_tuck else -0.4) * delta, 9.5, 22.0)
		p.z += _board_spd * delta
		var rp := AlpinePark.rail_point_at(_on_rail_idx, p.z)
		p.x = lerpf(p.x, rp.x, clampf(delta * 18.0, 0.0, 1.0))
		p.y = rp.y + 0.045
		_board_heading = lerpf(_board_heading, atan2(float(r["x1"]) - float(r["x0"]), float(r["z1"]) - float(r["z0"])), clampf(delta * 10.0, 0.0, 1.0))
		_rail_tick_t += delta
		if _rail_tick_t >= 0.22:
			_rail_tick_t = 0.0
			_add_combo(75, "滑竿平衡 " + String(r["name"]))
		if want_jump:
			_on_rail_idx = -1
			_rail_exit_cd = 0.45
			_board_air = true
			_board_vy = 6.8
			_reset_air_trick_state()
			_play_fx(_wav_crunch, -9.0)
		elif p.z >= float(r["z1"]) - 0.25:
			_on_rail_idx = -1
			_rail_exit_cd = 0.35
			_board_air = true
			_board_vy = 3.2
			_reset_air_trick_state()
		_walker.world_pos = p; _walker.facing_yaw = _board_heading; _walker.grounded = (_on_rail_idx >= 0)
		_walker.update_snowboard_visual(delta, _board_spd, steer, 0.08, 0.0, _on_rail_idx < 0, 0.0, _on_rail_idx >= 0, zone, 0, 0.0, 0.0)
		_spray_l.emitting = false; _spray_r.emitting = false; _powder_spray.emitting = false
		_spark_particles.emitting = true
		_spark_particles.global_position = p + Vector3(0.0, 0.06, 0.0)
		_check_star_pickups(p)
		_cam_yaw = lerp_angle(_cam_yaw, _board_heading + PI, clampf(delta * 4.8, 0.0, 1.0))
		return

	_spark_particles.emitting = false

	# --- B. Steering, Speed, Zone Feel & Halfpipe Wall Gravity ---
	if not _board_air:
		if on_slope:
			_board_heading = clampf(_board_heading + steer * delta * 1.95, -1.22, 1.22)
		else:
			# Full 360° carving on flat Summit Plateau & Base Village Ice Lake!
			_board_heading = wrapf(_board_heading + steer * delta * 2.15, -PI, PI)
		# Carving streak detection at high speed
		if absf(steer) > 0.65 and _board_spd > 10.5 and _carve_switch_cd <= 0.0:
			var sgn := 1 if steer > 0.0 else -1
			if _carve_last_sign != 0 and sgn != _carve_last_sign:
				_add_combo(90, "高速刻滑 Carving")
				_carve_switch_cd = 0.95
			_carve_last_sign = sgn
	else:
		# Responsive Dual-Axis Mid-Air Trick Control with Takeoff-Key Lockout & Spot-the-Landing Assist!
		#   A/D (Left/Right) = Yaw Spin (180/360/540/720°) — 0.20s carve lockout prevents accidental lip spin
		#   W/S (Up/Down)    = Pitch Flip (+W Frontflip / -S Backflip) — held W from accelerating NEVER auto-flips!
		#   Holding Grab (G / fresh Space) tucks tighter and boosts spin/flip speed +18%!
		# Note: trajectory heading stays LOCKED in mid-air so spinning A/D never drifts you off-course into trees!
		_air_time += delta

		# Clear takeoff locks as soon as the player releases the held ground key
		if not Input.is_key_pressed(KEY_W): _air_lock_w = false
		if not Input.is_key_pressed(KEY_UP): _air_lock_up = false
		if not Input.is_key_pressed(KEY_S): _air_lock_s = false
		if not Input.is_key_pressed(KEY_DOWN): _air_lock_down = false
		if not Input.is_key_pressed(KEY_SPACE): _air_lock_space = false
		var cur_steer_sign := (1 if steer > 0.2 else (-1 if steer < -0.2 else 0))
		if cur_steer_sign != _air_lock_steer_sign:
			_air_lock_steer_sign = 0
			_air_lock_steer_t = 0.0
		elif _air_lock_steer_t > 0.0:
			_air_lock_steer_t = maxf(0.0, _air_lock_steer_t - delta)

		var tuck_boost := 1.18 if _board_grab > 0.5 else 1.0

		var air_h_assist := maxf(0.0, p.y - (_get_ground_y(p) + 0.07))
		var low_desc := (_board_vy < -0.25 and air_h_assist < 2.6)

		# 1. Yaw Spin (A/D): smoother readable speed + generous spot-landing alignment!
		var spin_cmd := 0.0
		if absf(steer) > 0.2 and (_air_lock_steer_t <= 0.0 or cur_steer_sign != _air_lock_steer_sign):
			spin_cmd = steer
		if absf(spin_cmd) > 0.2:
			_air_spin_vel = move_toward(_air_spin_vel, spin_cmd * 6.4 * tuck_boost, 42.0 * delta)
		else:
			_air_spin_vel = move_toward(_air_spin_vel, 0.0, 108.0 * delta)
		_air_spin_accum += _air_spin_vel * delta
		if absf(spin_cmd) <= 0.2 and absf(_air_spin_accum) > 0.12:
			var spin_rem := wrapf(_air_spin_accum, -PI * 0.5, PI * 0.5)
			if absf(spin_rem) < 1.32 or low_desc:
				_air_spin_accum -= signf(spin_rem) * minf(absf(spin_rem), (10.5 if low_desc else 7.2) * delta)
		_board_spin_vis = _air_spin_accum

		# 2. Pitch Flip (W/S or Up/Down): smoother flip + generous upright assist!
		var want_front := (Input.is_key_pressed(KEY_W) and not _air_lock_w) or (Input.is_key_pressed(KEY_UP) and not _air_lock_up)
		var want_back := (Input.is_key_pressed(KEY_S) and not _air_lock_s) or (Input.is_key_pressed(KEY_DOWN) and not _air_lock_down)
		var flip_cmd := (1.0 if want_front else 0.0) - (1.0 if want_back else 0.0)
		if absf(flip_cmd) > 0.2:
			_air_flip_vel = move_toward(_air_flip_vel, flip_cmd * 6.6 * tuck_boost, 44.0 * delta)
		else:
			_air_flip_vel = move_toward(_air_flip_vel, 0.0, 112.0 * delta)
		_air_flip_accum += _air_flip_vel * delta
		if absf(flip_cmd) <= 0.2 and absf(_air_flip_accum) > 0.12:
			var flip_rem := wrapf(_air_flip_accum, -PI, PI)
			if absf(flip_rem) < 1.72 or low_desc:
				_air_flip_accum -= signf(flip_rem) * minf(absf(flip_rem), (10.0 if low_desc else 6.8) * delta)
		_board_flip_vis = _air_flip_accum

	if _board_air:
		# Preserve horizontal jump momentum in mid-air (so S Backflip NEVER brakes mid-air & W Frontflip NEVER rockets forward!)
		_board_spd = maxf(0.0, _board_spd - 0.28 * delta)
	else:
		var max_spd := 28.0 if want_tuck else 23.2
		var slope_acc := 0.0
		if zone == "ice":
			slope_acc = -0.65 + (3.2 if want_tuck else 0.0) - (5.2 if want_brake else 0.0)
			max_spd = 18.0
		elif on_slope:
			var powder_drag := -1.8 if zone == "powder" else 0.0
			if zone == "powder": max_spd = 23.5 if want_tuck else 20.2
			elif zone == "halfpipe": max_spd = 29.0 if want_tuck else 24.6
			slope_acc = 6.9 + powder_drag + (5.4 if want_tuck else 0.0) - (10.5 if want_brake else 0.0)
		else:
			slope_acc = (-7.8 if p.z > SLOPE_Z_BOT + 4.0 else -3.8) + (4.2 if want_tuck else 0.0) - (10.0 if want_brake else 0.0)
		if _land_boost_timer > 0.0:
			max_spd = maxf(max_spd, 30.0)
		_board_spd = clampf(_board_spd + slope_acc * delta, 0.0, max_spd)
		if want_tuck and not on_slope and zone != "ice":
			_board_spd = maxf(_board_spd, 5.2)

	# Halfpipe curved wall natural pull toward pipe center + rhythmic lip launch!
	if zone == "halfpipe" and not _board_air:
		var dx_hp := p.x - AlpineTracks.PARK_X
		var adx := absf(dx_hp)
		if adx > AlpineTracks.HP_FLAT_HW:
			var wall_t := clampf((adx - AlpineTracks.HP_FLAT_HW) / AlpineTracks.HP_WALL_W, 0.0, 1.0)
			# Subtle centripetal pull back into pipe floor if not steering hard up wall
			_board_heading = clampf(_board_heading - signf(dx_hp) * wall_t * delta * 1.15, -1.22, 1.22)
			var going_up_wall := (dx_hp * sin(_board_heading) > 0.12)
			if wall_t > 0.64 and _board_spd > 7.5 and _hp_launch_cd <= 0.0 and (going_up_wall or want_jump):
				_board_air = true
				_board_vy = clampf(6.8 + _board_spd * 0.18, 7.2, 10.8)
				_hp_launch_cd = 0.85
				_reset_air_trick_state()
				_air_from_halfpipe = true
				# Gentle inward kick back into the halfpipe bowl!
				_board_heading = clampf(-signf(dx_hp) * 0.32, -0.75, 0.75)
				_play_fx(_wav_crunch, -8.0)
				_spawn_float_text("U 型池冲墙腾空！A/D转体 · S后空翻/松开再按W前空翻 · G抓板")

	# --- B2. Swept Sub-Stepped 3D Building, Pillar, Tower, Cave, Bridge, Tree & Net Collision Solver! ---
	# Sub-stepping <= 0.22m makes tunneling through thin pillars/walls IMPOSSIBLE even at 100 km/h!
	var prev_z := p.z
	var step_dist := _board_spd * delta
	var sub_n := clampi(int(ceilf(step_dist / 0.22)), 1, 8)
	var sub_dt := delta / float(sub_n)
	var col_hit := false
	var col_normal := Vector2.ZERO
	var col_kind := ""
	for _si in range(sub_n):
		p.x += sin(_board_heading) * _board_spd * sub_dt
		p.z += cos(_board_heading) * _board_spd * sub_dt
		p.x = clampf(p.x, -78.0, 84.0)
		p.z = clampf(p.z, -54.0, SLOPE_Z_BOT + 50.0)
		var col_res := AlpineTracks.resolve_world_colliders(p, 0.44, 1.65)
		p = col_res["pos"]
		if bool(col_res["hit"]):
			col_hit = true
			col_normal = col_res["normal"]
			col_kind = String(col_res["kind"])
		if p.z < -26.0:
			var pre_s := p
			p = _resolve_xz(p, 0.42)
			var sd := Vector2(p.x - pre_s.x, p.z - pre_s.z)
			if sd.length_squared() > 0.0004:
				col_hit = true
				col_normal = sd.normalized()
				if col_kind == "": col_kind = "building"
		if col_hit:
			break
	if col_hit:
		var move_v := Vector2(sin(_board_heading), cos(_board_heading))
		var impact_dot := -move_v.dot(col_normal)
		# Slide/deflect heading cleanly away from obstacle so player NEVER gets stuck or clips inside!
		var slide_v := (move_v - col_normal * minf(0.0, move_v.dot(col_normal)) * 1.18)
		if slide_v.length_squared() > 0.02:
			var new_h := atan2(slide_v.x, slide_v.y)
			_board_heading = clampf(new_h, -1.22, 1.22) if on_slope else wrapf(new_h, -PI, PI)
		elif col_normal.length_squared() > 0.01:
			var bounce_h := atan2(col_normal.x, col_normal.y)
			_board_heading = clampf(bounce_h, -1.22, 1.22) if on_slope else wrapf(bounce_h, -PI, PI)
		if col_kind == "net":
			# Forgiving elastic bounce off soft ski safety netting / padded bumpers!
			_board_spd *= 0.80
			if _bump_sfx_cd <= 0.0:
				_play_fx(_wav_crunch, -7.5)
				_bump_sfx_cd = 0.35
		elif impact_dot >= 0.78 and _board_spd >= 20.5 and not _board_air and _bail_timer <= 0.0:
			# Only an ultra-high-speed dead-on headfirst slam (> 74 km/h) triggers a wipeout!
			var obs_name := "建筑立柱" if col_kind == "pillar" else ("雪松树干" if col_kind == "tree" else ("山石障碍" if col_kind == "rock" else ("护栏" if col_kind == "rail" else "建筑墙体")))
			_walker.world_pos = p
			_trigger_bail("高速正撞%s摔倒！" % obs_name)
			return
		else:
			# Forgiving glancing brush -> smoothly deflect aside keeping 78% speed!
			_board_spd *= 0.78
			if _bump_sfx_cd <= 0.0:
				_play_fx(_wav_crunch, -6.5)
				_bump_sfx_cd = 0.35

	# --- C. Enter Rail Grind Check (requires upright AND reasonably aligned board — upside-down/sideways won't snap!) ---
	var r_spin_err := absf(wrapf(_air_spin_accum, -PI * 0.5, PI * 0.5))
	if _rail_exit_cd <= 0.0 and p.x < -34.0 and absf(wrapf(_air_flip_accum, -PI, PI)) < 0.90 and r_spin_err < 0.72:
		var r_idx := AlpinePark.find_grind_rail(p)
		if r_idx >= 0 and _board_spd > 4.5:
			_on_rail_idx = r_idx
			_rail_tick_t = 0.0
			_board_air = false
			_board_vy = 0.0
			_reset_air_trick_state()
			_play_fx(_wav_rail_hit, -7.0)
			_add_combo(120, "上竿！" + String(AlpinePark.RAILS[r_idx]["name"]))
			return

	# --- D. Vertical Physics, Kickers & Exact Zero-Clipping Floor (supports wooden decks/platforms/piers too!) ---
	var gy := _get_ground_y(p)
	var floor_clear := gy + 0.07
	var gy_ahead := _get_ground_y(Vector3(p.x + sin(_board_heading) * 0.9, p.y, p.z + cos(_board_heading) * 0.9))
	var pitch_rad := atan2(gy - gy_ahead, 0.9)

	if want_jump and not _board_air:
		var pop_vy := 6.8
		var popped_big := false
		# Reward timing Space Ollie on a kicker ramp with extra vertical pop!
		if _kicker_launch_cd <= 0.0:
			for k in AlpineTracks.MAIN_KICKERS:
				var kz: float = k["z"]; var kx: float = AlpineTracks.main_cx(kz) + float(k["dx"])
				if absf(p.x - kx) < float(k["half_w"]) and absf(p.z - kz) < float(k["len"]) * 0.48:
					pop_vy = maxf(pop_vy, float(k["vy"]) + 1.35)
					_kicker_launch_cd = 0.75
					break
			for k in AlpineTracks.BIG_AIR_KICKERS:
				var kz: float = k["z"]; var kx: float = float(k["x"])
				if absf(p.x - kx) < float(k["half_w"]) and absf(p.z - kz) < float(k["len"]) * 0.48:
					pop_vy = maxf(pop_vy, float(k["vy"]) + 1.45)
					_kicker_launch_cd = 0.85
					popped_big = true
					break
		_board_vy = pop_vy; _board_air = true
		_reset_air_trick_state()
		if popped_big:
			_air_from_big_air = true
		_play_fx(_wav_crunch, -10.0)

	# Smooth launch near Main & 6-Tier Super Big Air kicker lips (swept prev_z -> p.z crossing catches high-speed/low-FPS!)
	if not _board_air and _kicker_launch_cd <= 0.0 and _board_spd > 5.2:
		for k in AlpineTracks.MAIN_KICKERS:
			var kz: float = k["z"]; var kx: float = AlpineTracks.main_cx(kz) + float(k["dx"])
			var lip_z := kz + float(k["len"]) * 0.14
			var crossed := (prev_z <= lip_z + 1.35 and p.z >= lip_z - 1.55)
			if absf(p.x - kx) < float(k["half_w"]) * 0.96 and crossed:
				_board_vy = maxf(_board_vy, float(k["vy"]))
				_board_air = true; _kicker_launch_cd = 0.75
				_reset_air_trick_state()
				_play_fx(_wav_crunch, -8.5)
				break
		if not _board_air:
			for k in AlpineTracks.BIG_AIR_KICKERS:
				var kz: float = k["z"]; var kx: float = float(k["x"])
				var lip_z := kz + float(k["len"]) * 0.14
				var crossed := (prev_z <= lip_z + 1.55 and p.z >= lip_z - 1.75)
				if absf(p.x - kx) < float(k["half_w"]) * 0.96 and crossed:
					_board_vy = maxf(_board_vy, float(k["vy"]))
					_board_air = true; _kicker_launch_cd = 0.85
					_reset_air_trick_state()
					_air_from_big_air = true
					_play_fx(_wav_crunch, -7.5)
					_spawn_float_text(String(k["label"]) + " 大跳台腾空！A/D转体 · S后空翻/松开再按W前空翻 · G抓板")
					break

	if _board_air:
		_board_vy -= 12.6 * delta
		p.y += _board_vy * delta
		# Mid-air grab via G OR a fresh Space press after releasing jump Space (MUST release before landing!)
		var do_grab := want_grab or (want_jump and not _air_lock_space and _air_time > 0.08)
		if do_grab:
			_board_grab = 1.0
			_air_grab_time += delta
			if not _grab_locked:
				_grab_locked = true
				_board_grab_style = 1 if steer > 0.2 else (2 if want_tuck else 0)
		else:
			_board_grab = 0.0
			_grab_locked = false
		if p.y <= floor_clear:
			p.y = floor_clear
			_board_air = false
			_board_vy = 0.0
			_settle_air_trick()
	else:
		_board_grab = 0.0
		_board_spin_vis = lerpf(_board_spin_vis, 0.0, clampf(delta * 16.0, 0.0, 1.0))
		_board_flip_vis = lerpf(_board_flip_vis, 0.0, clampf(delta * 16.0, 0.0, 1.0))
		# Snap UP instantaneously over snow rises (zero clipping into kickers/halfpipe/moguls!)
		p.y = maxf(floor_clear, lerpf(p.y, floor_clear, clampf(delta * 22.0, 0.0, 1.0)))

	_walker.world_pos = p; _walker.facing_yaw = _board_heading; _walker.grounded = not _board_air
	_walker.update_snowboard_visual(delta, _board_spd, steer, pitch_rad if not _board_air else -0.10, _board_grab, _board_air, _board_spin_vis, false, zone, _board_grab_style, _board_flip_vis, _bail_timer / BAIL_DURATION)

	# Carve trails & zone-differentiated snow spray particles!
	var spray := (not _board_air) and _board_spd > 3.2 and (absf(steer) > 0.15 or want_brake or zone == "powder")
	var is_pow := (zone == "powder")
	_spray_l.emitting = spray and (not is_pow) and steer < 0.2
	_spray_l.global_position = p + Vector3(-0.35, 0.16, 0.0)
	_spray_r.emitting = spray and (not is_pow) and steer > -0.2
	_spray_r.global_position = p + Vector3( 0.35, 0.16, 0.0)
	_powder_spray.emitting = (not _board_air) and is_pow and _board_spd > 4.0
	_powder_spray.global_position = p + Vector3(0.0, 0.26, 0.0)
	if not _board_air and zone != "ice" and zone != "wood" and p.distance_to(_last_track_pos) > 0.62:
		_stamp_track(p, _board_heading, true, is_pow)
		_last_track_pos = p

	# 24 Slalom Gates scoring + Gate Streak!
	for g in _slalom_gates:
		if g["cleared"]: continue
		var gp: Vector3 = g["pos"]
		if absf(p.z - gp.z) < 1.35 and absf(p.x - gp.x) < float(g["hw"]):
			g["cleared"] = true
			_gates_cleared += 1
			_gate_streak += 1
			var gm := g["mat"] as StandardMaterial3D
			gm.albedo_color = Color(0.98, 0.80, 0.24)
			gm.emission_enabled = true
			gm.emission = Color(1.0, 0.82, 0.26)
			gm.emission_energy_multiplier = 0.88
			_add_combo(160 + mini(_gate_streak, 10) * 15, "旗门 %d/%d" % [_gates_cleared, _slalom_gates.size()])
			_play_fx(_wav_chime, -7.0)
			_refresh_status()

	# Collectible Golden Alpine Stars along all 3 routes & airborne jump arcs!
	_check_star_pickups(p)

	# Finish Timing Arch crossing (z = 364.0) -> Rank + 3D Scoreboard + WorldHub Save!
	if _board_run_active and p.z >= AlpinePark.FINISH_Z and _finish_bell_cd <= 0.0:
		_on_finish_run()

	# Smooth auto-follow chase camera while snowboarding
	_cam_yaw = lerp_angle(_cam_yaw, _board_heading + PI, clampf(delta * 4.5, 0.0, 1.0))
	if p.z >= AlpinePark.FINISH_Z + 12.0 and _board_spd < 0.45 and zone != "ice":
		_set_boarding(false)


func _trigger_bail(reason: String) -> void:
	var lost_combo := _combo_pts * maxi(1, _combo_mult)
	_combo_pts = 0
	_combo_mult = 0
	_combo_timer = 0.0
	_combo_last_text = ""
	_gate_streak = 0
	var pen := mini(80, _trick_score)
	_trick_score -= pen
	_board_spd = maxf(_board_spd * 0.58, 7.5)
	_bail_timer = BAIL_DURATION
	_wipeout_count += 1
	_cam_shake = 0.28
	_play_fx(_wav_bail, -3.5)
	if lost_combo > 0 and pen > 0:
		_spawn_float_text("💥 %s  连招-%d 清零 · 扣%d分！" % [reason, lost_combo, pen], true)
	elif lost_combo > 0:
		_spawn_float_text("💥 %s  未结算连招 -%d 清零！" % [reason, lost_combo], true)
	elif pen > 0:
		_spawn_float_text("💥 %s  摔倒减速 · 扣%d分！" % [reason, pen], true)
	else:
		_spawn_float_text("💥 %s  摔倒大幅减速！" % reason, true)
	_reset_air_trick_state()
	_refresh_status()


func _settle_air_trick() -> void:
	# 1. Forgiving Arcade Landing Verification (only severe upside-down / near-90° sideways slams wipe out!)
	var flip_err := absf(wrapf(_air_flip_accum, -PI, PI)) # 0 = upright, PI = upside-down
	var spin_err := absf(wrapf(_air_spin_accum, -PI * 0.5, PI * 0.5)) # 0 = 0°/180°/360° aligned
	var attempted_flip := absf(_air_flip_accum) > 0.90 # > 51°
	var attempted_spin := absf(_air_spin_accum) > 0.90 # > 51°
	var holding_grab := (_board_grab > 0.35 and _air_grab_time >= 0.16)

	if attempted_flip and flip_err > 1.75:
		_trigger_bail("前空翻倒扣摔倒！" if _air_flip_accum > 0.0 else "后空翻倒扣摔倒！")
		return
	if attempted_spin and spin_err > 1.42:
		_trigger_bail("横板急刹摔倒！")
		return

	# 2. Clean Landing -> Score Spins, Flips, Cork Combos, Grabs & Landing Precision Bonus!
	_play_fx(_wav_crunch, -8.0)
	var half_turns := int(roundf(absf(_air_spin_accum) / PI))
	var full_flips := int(roundf(absf(_air_flip_accum) / TAU))
	var pts := 0
	var parts: Array[String] = []
	if full_flips >= 1:
		var dir_name := "前空翻" if _air_flip_accum > 0.0 else "后空翻"
		var f_lbl := dir_name if full_flips == 1 else ("%d周%s" % [full_flips, dir_name])
		parts.append(f_lbl)
		pts += 460 if full_flips == 1 else (1150 if full_flips == 2 else 2000)
	if half_turns >= 1:
		var deg := half_turns * 180
		parts.append("%d° 转体" % deg)
		pts += 180 if half_turns == 1 else (420 if half_turns == 2 else (760 if half_turns == 3 else 1200))
	if full_flips >= 1 and half_turns >= 1:
		parts.append("极限复合 Cork!")
		pts += 360
	if _air_grab_time >= 0.14:
		var g_names := ["Indy 抓板", "Method 抓板", "Tail 抓板"]
		parts.append(g_names[_board_grab_style % g_names.size()])
		pts += int(160.0 + minf(_air_grab_time, 1.2) * 180.0)
	if _air_from_halfpipe and _air_time >= 0.45:
		parts.append("U池飞跃")
		pts += 220
	elif _air_from_big_air and _air_time >= 0.55:
		parts.append("大跳台腾空")
		pts += 280
	elif pts == 0 and _air_time >= 0.58:
		parts.append("高空滞空")
		pts += 120

	if pts > 0:
		var did_trick := attempted_flip or attempted_spin or _air_grab_time >= 0.14
		var sketchy := did_trick and ((attempted_flip and flip_err > 0.88) or (attempted_spin and spin_err > 0.82) or holding_grab)
		var perfect := did_trick and (not holding_grab and flip_err < 0.45 and spin_err < 0.45 and pts >= 180)
		var suffix := ""
		if sketchy:
			pts = int(float(pts) * 0.78)
			_board_spd *= 0.93
			_cam_shake = maxf(_cam_shake, 0.10)
			suffix = " (擦雪稳住 ×0.78)" if holding_grab else " (险些摔倒 ×0.78)"
		elif perfect:
			pts = int(float(pts) * 1.25)
			_board_spd = minf(_board_spd + 2.2, 30.0)
			_land_boost_timer = 1.6
			suffix = " · 完美落地!"
		_add_combo(pts, " + ".join(parts) + suffix)
		_play_fx(_wav_trick, -8.5)
	# Brief ground-contact grace prevents instant Halfpipe auto-relaunch on touchdown frame
	_hp_launch_cd = maxf(_hp_launch_cd, 0.28)
	# Preserve tiny residual landing angle so visual smoothly eases flat onto snow over ~0.12s (zero 1-frame snap!)
	_board_flip_vis = wrapf(_air_flip_accum, -PI, PI)
	_board_spin_vis = wrapf(_air_spin_accum, -PI * 0.5, PI * 0.5)
	_reset_air_trick_state(true)


func _compute_run_rank() -> String:
	var score_r := _trick_score
	if _play_mode == "slalom":
		if _gates_cleared >= 42 and _board_run_t <= 76.0 and _wipeout_count == 0: return "S"
		if _gates_cleared >= 30 and _board_run_t <= 92.0: return "A"
		if _gates_cleared >= 16: return "B"
		return "C"
	if _play_mode == "park":
		if _wipeout_count == 0 and score_r >= 7500: return "S"
		if score_r >= 4200: return "A"
		if score_r >= 1800: return "B"
		return "C"
	if _wipeout_count == 0 and (score_r >= 9000 or (_gates_cleared >= 36 and score_r >= 4000)): return "S"
	if score_r >= 5000 or _gates_cleared >= 26: return "A"
	if score_r >= 2000 or _gates_cleared >= 12: return "B"
	return "C"


func _on_finish_run() -> void:
	_board_run_active = false
	_finish_bell_cd = 6.0
	_bank_combo()
	if _board_best_t <= 0.0 or _board_run_t < _board_best_t:
		_board_best_t = _board_run_t
	_last_rank = _compute_run_rank()
	var full_300m := _run_started_high
	if full_300m:
		var is_new := WorldHub.record_alpine_run(_board_run_t, _trick_score, _gates_cleared, _last_rank, _routes_touched, true)
		var seal_hint := ""
		if WorldHub.has_alpine_king_seal():
			seal_hint = " · 🏆 解锁【粉雪全能王】印章！"
		elif WorldHub.has_alpine_rider_seal() and is_new:
			seal_hint = " · ❄ 解锁【云巅御雪者】印章！"
		_show_toast("抵达山脚终点！评级 %s · 用时 %.1fs · 旗门 %d/%d · 特技 %d%s" % [_last_rank, _board_run_t, _gates_cleared, _slalom_gates.size(), _trick_score, seal_hint])
	else:
		_show_toast("抵达终点！评级 %s · 特技 %d pts · 按 H 键一键重返山顶再刷！" % [_last_rank, _trick_score])
	_play_fx(_wav_bell, -4.0)
	_update_scoreboard_3d()
	_refresh_status()


func _update_scoreboard_3d() -> void:
	if _scoreboard_lbl == null: return
	var bt := ("%.1fs" % WorldHub.alpine_best_time) if WorldHub.alpine_best_time > 0.0 else "--.-s"
	var cur_t := ("%.1fs" % _board_run_t) if _board_run_t > 0.1 else bt
	var rnk := _last_rank if _last_rank != "" else (WorldHub.alpine_best_rank if WorldHub.alpine_best_rank != "" else "--")
	var sc := maxi(_trick_score, WorldHub.alpine_best_trick_score)
	var gt := maxi(_gates_cleared, WorldHub.alpine_best_gates)
	_scoreboard_lbl.text = "本趟/最佳用时：%s / %s\n旗门：%d / %d   特技：%d pts\n评级：%s   三线探索：%d / 3" % [cur_t, bt, gt, _slalom_gates.size(), sc, rnk, WorldHub.alpine_routes_cleared.size()]


func _spawn_ripple(pos: Vector3) -> void:
	var tm := TorusMesh.new(); tm.inner_radius = 0.36; tm.outer_radius = 0.44; tm.rings = 22
	var rm := _mat(Color(0.92, 0.98, 1.0), 0.2, 0.0, Color(0.76, 0.96, 1.0), 0.32, 0.55)
	var mi := MeshInstance3D.new(); mi.mesh = tm; mi.material_override = rm
	mi.position = Vector3(pos.x, ONSEN_WATER_Y + 0.05, pos.z); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_onsen_ripples.append({"node": mi, "mat": rm, "age": 0.0})


func _update_ambient_audio() -> void:
	if not _sfx_on:
		for ap in [_fire_player, _onsen_player, _cable_player]:
			if ap != null and ap.playing: ap.stop()
		return
	var p: Vector3 = _walker.world_pos if not _riding_gondola else (_gondolas[_ride_idx]["node"] as Node3D).position
	var fd := minf(p.distance_to(FIREPIT_POS), p.distance_to(AlpinePark.CAMPFIRE_POS))
	if _fire_player != null:
		if not _fire_player.playing: _fire_player.play()
		_fire_player.volume_db = lerpf(-13.0, -48.0, clampf((fd - 2.0) / 15.0, 0.0, 1.0))
	var od: float = p.distance_to(Vector3(ONSEN_CENTER.x, ONSEN_WATER_Y, ONSEN_CENTER.y))
	if _onsen_player != null:
		if not _onsen_player.playing: _onsen_player.play()
		_onsen_player.volume_db = lerpf(-15.0, -48.0, clampf((od - 2.5) / 14.0, 0.0, 1.0))
	if _cable_player != null:
		if _riding_gondola:
			if not _cable_player.playing: _cable_player.play()
			_cable_player.volume_db = -22.0
		elif _cable_player.playing:
			_cable_player.stop()


# ---------- Camera & Input ----------

func _setup_camera() -> void:
	_cam = Camera3D.new(); _cam.fov = 56.0; _cam.far = 2400.0; add_child(_cam)


func _update_camera(delta: float) -> void:
	if _cam == null: return
	# Smooth dynamic speed FOV when boarding!
	var want_fov := 56.0
	if _boarding:
		want_fov = lerpf(56.0, 68.5, clampf((_board_spd - 8.0) / 18.0, 0.0, 1.0))
	_cam.fov = lerpf(_cam.fov, want_fov, clampf(delta * 5.0, 0.0, 1.0))

	if _riding_gondola:
		var gn := _gondolas[_ride_idx]["node"] as Node3D
		var eye := gn.global_position + Vector3(0.0, 0.62, 0.0)
		_cam.global_position = eye
		var dir := Vector3(-sin(_cam_yaw) * cos(_cam_pitch), -sin(_cam_pitch), -cos(_cam_yaw) * cos(_cam_pitch))
		_cam.look_at(eye + dir * 12.0, Vector3.UP)
		return
	var target := _walker.world_pos + Vector3(0.0, 1.38, 0.0)
	if _walker.is_soaking: target = _walker.world_pos + Vector3(0.0, 0.72, 0.0)
	elif _walker.is_sleeping: target = _walker.world_pos + Vector3(0.0, 0.65, 0.0)
	if _first_person:
		_cam.global_position = target
		var look_d := Vector3(-sin(_cam_yaw) * cos(_cam_pitch), -sin(_cam_pitch), -cos(_cam_yaw) * cos(_cam_pitch))
		_cam.look_at(target + look_d * 8.0, Vector3.UP)
		return

	# Open-air panoramic camera (keeps above snow/terrace terrain cleanly with zero wall obstruction!)
	var off := Vector3(sin(_cam_yaw) * cos(_cam_pitch), sin(_cam_pitch), cos(_cam_yaw) * cos(_cam_pitch)) * _cam_dist
	var desired := target + off
	if _cam_shake > 0.0:
		_cam_shake = maxf(0.0, _cam_shake - delta * 1.45)
		var sh := _cam_shake * _cam_shake * 0.85
		desired += Vector3(_rng.randf_range(-sh, sh), _rng.randf_range(-sh, sh), _rng.randf_range(-sh, sh))
	desired.y = maxf(desired.y, _get_ground_y(desired) + 0.62)
	_cam.global_position = _cam.global_position.lerp(desired, clampf(delta * 12.5, 0.0, 1.0))
	_cam.look_at(target, Vector3.UP)


func _update_prompts() -> void:
	_active_prompt = {}
	if _riding_gondola:
		_prompt_btn.visible = false; return
	if _walker.is_sitting or _walker.is_soaking or _walker.is_sleeping:
		_active_prompt = {"type": "stand", "label": ("起身离开温泉" if _walker.is_soaking else ("掀被子起床" if _walker.is_sleeping else "起身站起来"))}
	elif _boarding:
		# Even on snowboard at low speed, approaching a Gondola station or Fast-Return kiosk offers direct E boarding!
		var board_special := {}
		if _board_spd < 9.5:
			var best_sd := 999.0
			for it in _interactables:
				var it_t := String(it.get("type", ""))
				if it_t == "gondola_board" or it_t == "summit_warp":
					var d := _walker.world_pos.distance_to(it["pos"])
					if d <= float(it["radius"]) and d < best_sd:
						best_sd = d; board_special = it
		_active_prompt = board_special if not board_special.is_empty() else {"type": "board_toggle", "label": "收起单板改为步行"}
	else:
		var best_d := 999.0
		for it in _interactables:
			var d := _walker.world_pos.distance_to(it["pos"])
			if d <= float(it["radius"]) and d < best_d:
				best_d = d; _active_prompt = it
		# Instant E Snowboard Summon ANYWHERE when not next to another interactable!
		if _active_prompt.is_empty():
			_active_prompt = {"type": "board_toggle", "label": "随时唤起单板开始滑雪"}
	if _prompt_btn != null:
		_prompt_btn.visible = (not _active_prompt.is_empty()) and (not _menu_open) and (not WorldHub.is_menu_open())
		if _prompt_btn.visible: _prompt_btn.text = "E · " + String(_active_prompt["label"])


func _trigger_interact() -> void:
	if WorldHub.is_menu_open(): return
	if _riding_gondola:
		_finish_gondola_ride(_ride_target_station); return
	if _active_prompt.is_empty(): return
	match String(_active_prompt.get("type", "")):
		"portal":
			WorldHub.open_selector("alpine", _walker.active_id, _sfx_on, _bgm_on)
		"stand":
			var ex := _walker.world_pos + Vector3(0.0, 0.0, 0.6)
			if _walker.is_soaking: ex = Vector3(ONSEN_CENTER.x - ONSEN_R - 0.6, SUMMIT_Y, ONSEN_CENTER.y)
			elif _walker.is_sleeping: ex = TENT_HERO_CENTER + Vector3(-0.85, 0.0, 1.95)
			_walker.stand_up(ex); _roast_active = false; _walker.is_roasting = false
		"gondola_board":
			_board_gondola(String(_active_prompt.get("station", "low")))
		"summit_warp":
			_warp_to_summit_start(true)
		"board_toggle":
			if _boarding and (_board_air or _bail_timer > 0.0):
				_show_toast("空中或摔倒翻滚中无法收起单板！")
			else:
				_set_boarding(not _boarding, false)
		"sit":
			_walker.sit_on(_active_prompt["pos"], float(_active_prompt["yaw"]), float(_active_prompt["h"]))
		"cocoa":
			_walker.set_item("热可可", "cocoa", Color(0.76, 0.24, 0.20), Color(0.38, 0.20, 0.10))
			_play_fx(_wav_sip, -8.0); _show_toast("拿到一杯冒热气的热可可！按 F 慢饮~")
		"tea":
			_walker.set_item("高山姜茶", "cocoa", Color(0.92, 0.76, 0.32), Color(0.74, 0.44, 0.14))
			_play_fx(_wav_sip, -8.0); _show_toast("拿到一杯暖身姜茶！按 F 慢饮~")
		"roast":
			if _walker.get_item_kind() != "skewer":
				_roast_timer = 0.0
				_walker.set_item("烤棉花糖", "skewer", Color(0.99, 0.98, 0.95))
			_roast_active = not _roast_active; _walker.is_roasting = _roast_active
			_show_toast("把棉花糖伸向火边烘烤中…变金黄后按 F 吃掉！" if _roast_active else "收起棉花糖签，按 F 可吃一口~")
		"onsen":
			_walker.set_soaking(true, Vector3(ONSEN_CENTER.x - 0.55, ONSEN_WATER_Y - 0.36, ONSEN_CENTER.y), -1.55)
			_walker.set_item("温热清酒", "sake", Color(0.94, 0.92, 0.88), Color(0.96, 0.94, 0.84))
			_spawn_ripple(_walker.world_pos)
			_show_toast("泡进露天雪景温泉啦~ 头顶毛巾 + 温酒（F 小酌）")
		"bed":
			# Exact aligned pillow position inside the glowing Hero Tipi tent!
			_walker.sit_on(TENT_HERO_CENTER + Vector3(-0.48, 0.20, 0.33), deg_to_rad(-22.0), 0.20, true)
			_show_toast("钻进暖灯露营帐篷拉起厚被子看雪… 按 E 起床")
		"snowman":
			_walker.trigger_crouch()
			_play_fx(_wav_crunch, -7.0)
			if _snowman_stage < 3:
				_snowman_parts[_snowman_stage].visible = true
				_snowman_stage += 1
				var msgs := ["滚好了雪人的大圆身体！", "装上雪人头和煤球眼睛！", "胡萝卜鼻子、红围巾和礼帽完成啦！"]
				_show_toast(msgs[_snowman_stage - 1])
				_play_fx(_wav_chime, -8.0)
				_active_prompt["label"] = ("雪人完工啦！（点击可重堆或滚雪球）" if _snowman_stage >= 3 else "继续堆雪人！（%d/3）" % (_snowman_stage + 1))
			else:
				_show_toast("雪人冲你微笑中！再抓一把雪球滚着玩~")
	_refresh_status()


func _on_item_consumed(left: int, max_b: int, finished: bool, _kind: String) -> void:
	if finished: _show_toast("喝完/吃完啦！身上暖洋洋的~")
	else: _show_toast("美味一口！还剩 %d/%d 口" % [left, max_b])


func _apply_viewpoint(idx: int) -> void:
	_vp_idx = posmod(idx, VIEWPOINTS.size())
	var vp: Dictionary = VIEWPOINTS[_vp_idx]
	if _riding_gondola:
		_riding_gondola = false
		if _skip_btn != null: _skip_btn.visible = false
		_walker.set_in_gondola(false)
	if _boarding: _set_boarding(false)
	_float_t = 0.0
	if _float_lbl != null: _float_lbl.visible = false
	var pos: Vector3 = vp["pos"]
	# Snap outdoor slope viewpoints precisely onto terrain!
	if pos.z > SLOPE_Z_TOP + 1.0 and pos.z < SLOPE_Z_BOT - 1.0 and absf(pos.x - AlpineTracks.GONDOLA_MID_XZ.x) > 4.5:
		pos.y = AlpineTracks.safe_snow_y(pos.x, pos.z)
	_walker.stand_up(pos)
	_walker.place_at(pos, float(vp["yaw"]))
	_cam_yaw = float(vp["cam_yaw"]); _cam_pitch = float(vp["pitch"]); _cam_dist = float(vp["dist"])
	_last_track_pos = _walker.world_pos
	_refresh_status()


func _unhandled_input(event: InputEvent) -> void:
	if WorldHub.is_menu_open(): return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbit_drag = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_cam_dist = maxf(2.6, _cam_dist - 0.5)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_cam_dist = minf(14.0, _cam_dist + 0.5)
	elif event is InputEventMouseMotion:
		_mouse_steer_armed = true
		if _orbit_drag:
			var mm := event as InputEventMouseMotion
			_cam_yaw -= mm.relative.x * 0.0055
			_cam_pitch = clampf(_cam_pitch + mm.relative.y * 0.0045, -0.25, 0.85)
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		match kc:
			KEY_1: _apply_preset(0)
			KEY_2: _apply_preset(1)
			KEY_3: _apply_preset(2)
			KEY_E: _trigger_interact()
			KEY_F:
				if _walker.trigger_eat(): _show_toast("慢品「%s」…" % _walker.get_item_name())
			KEY_H: _warp_to_summit_start(true)
			KEY_T: _warp_to_summit_start(true, "slalom")
			KEY_P: _warp_to_summit_start(true, "park")
			KEY_V: _apply_viewpoint(_vp_idx + 1)
			KEY_C:
				_first_person = not _first_person; _walker.set_first_person(_first_person)
			KEY_R:
				var on := _walker.toggle_run_cruise()
				_show_toast("奔跑巡航已开启" if on else "已切回散步速度")
			KEY_TAB: _walker.cycle_character()
			KEY_Q:
				_mouse_steer_on = not _mouse_steer_on
				_refresh_status()
				_show_toast("🖱 鼠标方向操控已开启（左右移鼠控制转弯，A/D可随时接管）" if _mouse_steer_on else "🖱 鼠标方向操控已关闭（纯键盘 A/D 控方向）")
			KEY_M:
				_sfx_on = not _sfx_on; _walker.set_sfx_enabled(_sfx_on); _refresh_status()
			KEY_B:
				_bgm_on = not _bgm_on
				if _bgm_on: _bgm_player.play()
				else: _bgm_player.stop()
				_refresh_status()
			KEY_ESCAPE:
				if _menu_open: _menu_open = false; _menu_dim.visible = false


# ---------- Clean Uncluttered UI ----------

func _style(bg: Color, border: Color, bw := 1, rad := 12, px := 14, py := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border
	s.set_border_width_all(bw); s.set_corner_radius_all(rad)
	s.content_margin_left = px; s.content_margin_right = px; s.content_margin_top = py; s.content_margin_bottom = py
	return s


func _build_ui() -> void:
	var cl := CanvasLayer.new(); add_child(cl)

	# Top-left compact title & telemetry pill
	var top_p := PanelContainer.new()
	top_p.position = Vector2(18, 16)
	top_p.add_theme_stylebox_override("panel", _style(Color(0.06, 0.10, 0.16, 0.78), Color(0.92, 0.80, 0.50, 0.55), 1, 12, 16, 8))
	cl.add_child(top_p)
	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	top_p.add_child(_status_lbl)

	# Top-right compact quick bar: Lighting + Mode + Instant Summit + Viewpoint + Menu
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.offset_left = -640; bar.offset_right = -18; bar.offset_top = 16; bar.offset_bottom = 52
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 6)
	cl.add_child(bar)
	var short_presets := ["1 晴午", "2 晚霞", "3 极光"]
	for i in range(PRESETS.size()):
		var b := _mini_btn(short_presets[i])
		var idx := i; b.pressed.connect(func() -> void: _apply_preset(idx))
		bar.add_child(b)
	_mode_btn = _mini_btn("🎿 自由")
	_mode_btn.pressed.connect(_cycle_play_mode)
	bar.add_child(_mode_btn)
	_mouse_btn = _mini_btn("🖱 鼠控")
	_mouse_btn.pressed.connect(func() -> void:
		_mouse_steer_on = not _mouse_steer_on
		_refresh_status()
		_show_toast("🖱 鼠标方向操控已开启（左右移鼠控制转弯）" if _mouse_steer_on else "🖱 鼠标方向操控已关闭（纯键盘 A/D）")
	)
	bar.add_child(_mouse_btn)
	var warp_btn := _mini_btn("⚡ 回山顶(H)")
	warp_btn.pressed.connect(func() -> void: _warp_to_summit_start(true))
	bar.add_child(warp_btn)
	var v_btn := _mini_btn("📍 景点(V)")
	v_btn.pressed.connect(func() -> void: _apply_viewpoint(_vp_idx + 1))
	bar.add_child(v_btn)
	var m_btn := _mini_btn("菜单")
	m_btn.pressed.connect(func() -> void: _menu_open = not _menu_open; _menu_dim.visible = _menu_open)
	bar.add_child(m_btn)

	# Compact snowboarding speed/distance/combo pill (only shown when boarding!)
	_trick_panel = PanelContainer.new()
	_trick_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_trick_panel.offset_left = -390; _trick_panel.offset_right = 390
	_trick_panel.offset_top = 60; _trick_panel.offset_bottom = 96
	_trick_panel.add_theme_stylebox_override("panel", _style(Color(0.06, 0.11, 0.18, 0.84), Color(0.46, 0.84, 1.0, 0.72), 1, 14, 16, 6))
	_trick_panel.visible = false
	cl.add_child(_trick_panel)
	_trick_lbl = Label.new()
	_trick_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trick_lbl.add_theme_font_size_override("font_size", 14)
	_trick_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	_trick_panel.add_child(_trick_lbl)

	# Mid-air dual-axis attitude & safe-landing warning pill (appears only while airborne performing tricks!)
	_air_style_ok = _style(Color(0.05, 0.16, 0.12, 0.88), Color(0.28, 0.94, 0.60, 0.90), 2, 14, 16, 6)
	_air_style_mid = _style(Color(0.07, 0.13, 0.22, 0.88), Color(0.96, 0.80, 0.36, 0.88), 2, 14, 16, 6)
	_air_style_warn = _style(Color(0.24, 0.06, 0.06, 0.92), Color(1.0, 0.36, 0.30, 0.96), 2, 14, 16, 6)
	_air_panel = PanelContainer.new()
	_air_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_air_panel.offset_left = -350; _air_panel.offset_right = 350
	_air_panel.offset_top = 102; _air_panel.offset_bottom = 138
	_air_panel.add_theme_stylebox_override("panel", _air_style_ok)
	_air_panel.visible = false
	cl.add_child(_air_panel)
	_air_lbl = Label.new()
	_air_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_air_lbl.add_theme_font_size_override("font_size", 14)
	_air_lbl.add_theme_color_override("font_color", Color(0.90, 1.0, 0.94))
	_air_panel.add_child(_air_lbl)

	# Lightweight floating trick popup (fades smoothly upward, zero screen clutter!)
	_float_lbl = Label.new()
	_float_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_float_lbl.offset_left = -220; _float_lbl.offset_right = 220
	_float_lbl.offset_top = 112; _float_lbl.offset_bottom = 148
	_float_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_float_lbl.add_theme_font_size_override("font_size", 20)
	_float_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	_float_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.14, 0.90))
	_float_lbl.add_theme_constant_override("outline_size", 5)
	_float_lbl.visible = false
	cl.add_child(_float_lbl)

	# Bottom-center BIG bold gold E-interact button
	_prompt_btn = Button.new()
	_prompt_btn.focus_mode = Control.FOCUS_NONE
	_prompt_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_btn.offset_left = -240; _prompt_btn.offset_right = 240
	_prompt_btn.offset_top = -98; _prompt_btn.offset_bottom = -40
	_prompt_btn.add_theme_font_size_override("font_size", 20)
	_prompt_btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	_prompt_btn.add_theme_stylebox_override("normal", _style(Color(0.08, 0.12, 0.18, 0.90), Color(0.98, 0.80, 0.36, 0.95), 2, 28, 22, 10))
	_prompt_btn.add_theme_stylebox_override("hover", _style(Color(0.18, 0.24, 0.32, 0.98), Color(1.0, 0.90, 0.54, 1.0), 2, 28, 22, 10))
	_prompt_btn.pressed.connect(_trigger_interact)
	_prompt_btn.visible = false
	cl.add_child(_prompt_btn)

	# Gondola Skip button
	_skip_btn = Button.new()
	_skip_btn.text = "跳过行程直达终点站 (E)"
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_skip_btn.offset_left = -150; _skip_btn.offset_right = 150; _skip_btn.offset_top = -92; _skip_btn.offset_bottom = -46
	_skip_btn.add_theme_font_size_override("font_size", 16)
	_skip_btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	_skip_btn.add_theme_stylebox_override("normal", _style(Color(0.72, 0.18, 0.16, 0.92), Color(0.98, 0.84, 0.48), 2, 22, 16, 8))
	_skip_btn.pressed.connect(func() -> void: _finish_gondola_ride(_ride_target_station))
	_skip_btn.visible = false
	cl.add_child(_skip_btn)

	# Toast banner
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -310; _toast_panel.offset_right = 310; _toast_panel.offset_top = 104; _toast_panel.offset_bottom = 146
	_toast_panel.add_theme_stylebox_override("panel", _style(Color(0.08, 0.12, 0.18, 0.90), Color(0.96, 0.78, 0.36, 0.85), 1, 14, 18, 8))
	_toast_panel.visible = false
	cl.add_child(_toast_panel)
	_toast_lbl = Label.new(); _toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 15); _toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_toast_panel.add_child(_toast_lbl)

	# Compact bottom hint pill
	var fp := PanelContainer.new()
	fp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	fp.offset_left = -460; fp.offset_right = 460; fp.offset_top = -32; fp.offset_bottom = -6
	fp.add_theme_stylebox_override("panel", _style(Color(0.05, 0.08, 0.14, 0.72), Color(0.85, 0.88, 0.94, 0.25), 1, 10, 12, 3))
	cl.add_child(fp)
	var foot := Label.new()
	foot.text = "E 唤起/收板 · 鼠标/A-D 控方向(Q开关鼠控) · 空中 A/D转体 · S后空翻/松开再按W前空翻 · G抓板 · H回山顶"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0, 0.95))
	fp.add_child(foot)

	# Quick viewpoint & challenge modal
	_menu_dim = ColorRect.new(); _menu_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_dim.color = Color(0.02, 0.04, 0.08, 0.65); _menu_dim.visible = false; cl.add_child(_menu_dim)
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); _menu_dim.add_child(cc)
	var mp := PanelContainer.new(); mp.add_theme_stylebox_override("panel", _style(Color(0.08, 0.12, 0.18, 0.96), Color(0.92, 0.78, 0.44), 2, 16, 22, 18)); cc.add_child(mp)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 10); mp.add_child(vb)
	var mt := Label.new(); mt.text = "云巅阿尔卑斯大雪场 · 快捷传送与挑战"; mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mt.add_theme_font_size_override("font_size", 20); mt.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78)); vb.add_child(mt)
	var ch_row := HBoxContainer.new(); ch_row.alignment = BoxContainer.ALIGNMENT_CENTER; ch_row.add_theme_constant_override("separation", 8); vb.add_child(ch_row)
	var b_free := _mini_btn("🎿 自由畅滑漫游"); b_free.pressed.connect(func() -> void: _menu_open = false; _menu_dim.visible = false; _warp_to_summit_start(true, "free")); ch_row.add_child(b_free)
	var b_sl := _mini_btn("⏱ 旗门竞速挑战 (T)"); b_sl.pressed.connect(func() -> void: _menu_open = false; _menu_dim.visible = false; _warp_to_summit_start(true, "slalom")); ch_row.add_child(b_sl)
	var b_pk := _mini_btn("🏂 单板公园特技赛 (P)"); b_pk.pressed.connect(func() -> void: _menu_open = false; _menu_dim.visible = false; _warp_to_summit_start(true, "park")); ch_row.add_child(b_pk)
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); vb.add_child(g)
	for vi in range(VIEWPOINTS.size()):
		var b := _mini_btn(String(VIEWPOINTS[vi]["label"])); b.custom_minimum_size = Vector2(126, 36)
		var v_id := vi; b.pressed.connect(func() -> void: _menu_open = false; _menu_dim.visible = false; _apply_viewpoint(v_id))
		g.add_child(b)
	var cb := _mini_btn("关闭 (Esc)"); cb.pressed.connect(func() -> void: _menu_open = false; _menu_dim.visible = false); vb.add_child(cb)


func _mini_btn(txt: String) -> Button:
	var b := Button.new(); b.text = txt; b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	b.add_theme_stylebox_override("normal", _style(Color(0.08, 0.12, 0.18, 0.84), Color(0.86, 0.78, 0.56, 0.60), 1, 10, 12, 6))
	b.add_theme_stylebox_override("hover", _style(Color(0.18, 0.26, 0.36, 0.96), Color(0.98, 0.84, 0.44), 1, 10, 12, 6))
	return b


func _show_toast(msg: String) -> void:
	if _toast_lbl == null or _toast_panel == null: return
	_toast_lbl.text = msg; _toast_panel.visible = true; _toast_t = 3.5


func _refresh_status() -> void:
	if _status_lbl == null or _walker == null: return
	var pr_name := String(PRESETS[_preset_idx]["name"])
	var c_name := String(SnowWalker.CHAR_SPECS[_walker.active_id]["name"])
	var m_name := "自由" if _play_mode == "free" else ("旗门赛" if _play_mode == "slalom" else "公园赛")
	if _mode_btn != null:
		_mode_btn.text = "🎿 %s" % m_name
	if _mouse_btn != null:
		_mouse_btn.text = "🖱 鼠控:%s" % ("开" if _mouse_steer_on else "关")
	var extra := " · 单板(★%d/%d)" % [_stars_collected, _stars.size()] if _boarding else (" · 雪人%d/3 · %d/3道" % [_snowman_stage, WorldHub.alpine_routes_cleared.size()])
	var au := "音:%s 乐:%s" % ["开" if _sfx_on else "关", "开" if _bgm_on else "关"]
	_status_lbl.text = "云巅大雪场 | %s | %s%s | %s" % [pr_name, c_name, extra, au]
