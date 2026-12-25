extends Node3D

# 《椰风白湾 · 汽艇竞速》 (One-Way Point-to-Point Arcade Motorboat & Nitro Boost Showcase)
# Pure cinematic PBR, zero natural wind, zero combat, zero backtracking loops!
# Features:
# - Sleek sculpted deep-V fiberglass sport motorboat w/ twin swiveling jet outboards & glowing nitro exhaust!
# - Direct throttle control (WASD) + Sport gear (Q) + Nitro Turbo Boost (Space / Shift) in BOTH cruise & race!
# - One-way scenic Start -> Volcanic Sea Arch -> Grand Triumph Finish sprints:
#     1. 休闲启航线 (~358m, glowing aqua-gold lane ribbon, buoy-rope borders, rings, stars, pads)
#     2. 进阶冲分杯 (~491m, tighter S-weaves, offset gold apex rings, risk-reward star arcs, bonus pads)
# - Juicy Score & Combo Multiplier (x1..x5, S/A/B/C rank, Gold/Silver/Bronze cup, pentatonic rising chimes!)
# - Lead Aqua-Gold Dolphin pacer swimming ahead along the track spline + G boat horn escort dolphins
# - 5 auto-collect Drift Bottles with soft vertical light pillars + 3 Trophy-unlocked procedural Hull Liveries
# - 3 Lighting Presets (1 碧海晴午 / 2 橘子海日落 / 3 月色潮汐+灯塔光柱)

const TEX_DIR := "res://assets/textures/coast/"

const MAIN_CENTER := Vector2(0.0, 0.0)
const LH_CENTER := Vector2(68.0, -48.0)
const BAR_CENTER := Vector2(72.0, 52.0)
const ARCH_CENTER := Vector2(-14.0, -72.0)
const ARCH_P1 := Vector2(-26.0, -72.0)
const ARCH_P2 := Vector2(-2.0, -72.0)

const LH_TOWER_Y := 1.65
const LH_TOP_Y := 9.20
const LH_STAIR_R_IN := 2.72
const LH_STAIR_R_OUT := 3.74
const LH_STAIR_A0 := PI         # West side facing Lighthouse pier
const LH_STAIR_SWEEP := 1.75 * PI
const LH_CUT_U_START := 1.20 * PI # Open stairwell cutout on top balcony [1.20*PI, 1.75*PI] -> >=2.0m headroom!

const TREATS := [
	{"name": "海盐海风甜筒", "kind": "cone",    "col": Color(0.76, 0.90, 0.96), "acc": Color(0.98, 0.96, 0.92)},
	{"name": "冰镇新鲜椰青", "kind": "coconut", "col": Color(0.95, 0.96, 0.92), "acc": Color(0.96, 0.42, 0.36)},
	{"name": "热带芒果冰沙", "kind": "bowl",    "col": Color(0.98, 0.78, 0.22), "acc": Color(0.98, 0.90, 0.62)},
	{"name": "海蓝气泡汽水", "kind": "cup",     "col": Color(0.24, 0.74, 0.96), "acc": Color(0.98, 0.98, 0.96)},
]

const BOTTLE_NOTES := [
	"愿你所到之处，皆有碧海与晴空。",
	"沿着海面流光箭头一路加速，冲过凯旋终点门！",
	"贴着弯心穿金色光环，得分是普通环的 3 倍！",
	"吃金星和光环攒满氮气，按 Space/Shift 涡轮喷射加速。",
	"拉响汽艇鸣笛，海豚会跃出浪花来伴游喔。",
]

# Sprint Race Signboard right beside Main Pier walkway (clear of dock center & polaroid)
const REGATTA_BOARD_POS := Vector3(24.8, 1.15, -1.55)

# Motorboat hull livery catalog (unlock checked against WorldHub trophy record, IDs kept save-compatible)
const SAIL_SKINS := [
	{"id": "classic",   "name": "海湾白蓝艇", "unlock_hint": "默认解锁"},
	{"id": "coral",     "name": "珊瑚晚霞艇", "unlock_hint": "获得铜杯（B 级）解锁"},
	{"id": "gold_star", "name": "曜夜鎏金艇", "unlock_hint": "获得金杯（S 级）或进阶银杯（A 级）解锁"},
]

# Scenic Northern Palm Islets flanking the one-way finish stretch (well outside float borders!)
const NORTH_ISLETS := [
	{"c": Vector2(-56.0, -168.0), "r_top": 7.4, "r_bot": 12.0, "h": 1.45, "palms": 3},
	{"c": Vector2(48.0,  -212.0), "r_top": 8.0, "r_bot": 13.0, "h": 1.50, "palms": 3},
	{"c": Vector2(44.0,  -308.0), "r_top": 7.6, "r_bot": 12.4, "h": 1.45, "palms": 3},
	{"c": Vector2(-58.0, -330.0), "r_top": 8.2, "r_bot": 13.2, "h": 1.55, "palms": 4},
]

# One-Way Point-to-Point Course Modes (South Start -> Arch -> Grand North Finish, NO backtracking!)
const RACE_MODES := {
	"casual": {
		"title": "休闲启航线",
		"desc": "单程 360m 氮气直冲终点 · 流光航道 + 金环海星轻松冲分",
		"pts": [
			Vector2(44.5, 56.0),
			Vector2(45.5, 12.0),
			Vector2(40.2, -30.0),
			Vector2(10.0, -45.0),
			Vector2(-14.0, -52.0),
			Vector2(-14.0, -72.0), # Volcanic Sea Arch!
			Vector2(-14.0, -118.0),
			Vector2(8.0, -164.0),
			Vector2(-14.0, -210.0),
			Vector2(-14.0, -252.0), # Grand Finish!
		],
		"s_score": 11500,
		"a_score": 6500,
		"b_score": 2600,
		"par_time": 20.0,
		"combo_window": 4.2,
	},
	"advanced": {
		"title": "进阶冲分杯",
		"desc": "单程 490m S弯高分线 · 更多金环/加速带 · 挑战 S 级！",
		"pts": [
			Vector2(44.5, 56.0),
			Vector2(45.5, 12.0),
			Vector2(40.2, -30.0),
			Vector2(10.0, -45.0),
			Vector2(-14.0, -52.0),
			Vector2(-14.0, -72.0), # Volcanic Sea Arch!
			Vector2(-14.0, -118.0),
			Vector2(10.0, -164.0),
			Vector2(-14.0, -212.0),
			Vector2(14.0, -264.0),
			Vector2(-16.0, -316.0),
			Vector2(-14.0, -365.0), # Championship Grand Finish!
		],
		"s_score": 16800,
		"a_score": 9800,
		"b_score": 4200,
		"par_time": 27.0,
		"combo_window": 3.4,
	},
}

const RACE_START_POS := Vector3(44.5, 0.0, 56.0)
const RACE_START_YAW := -0.02

const PRESETS := [
	{
		"name": "碧海晴午",
		"sky_top": Color(0.18, 0.56, 0.90),
		"sky_hor": Color(0.70, 0.88, 0.96),
		"sky_gnd": Color(0.16, 0.52, 0.68),
		"sun_col": Color(1.0, 0.96, 0.88),
		"sun_eng": 1.28,
		"sun_rot": Vector3(-44.0, -38.0, 0.0),
		"amb_col": Color(0.50, 0.68, 0.82),
		"amb_eng": 0.62,
		"fog_col": Color(0.68, 0.86, 0.94),
		"fog_den": 0.0020,
		"ocean_col": Color(0.06, 0.50, 0.62, 0.90),
		"beam_on": false,
		"fire_def": false,
		"exp": 0.88,
	},
	{
		"name": "橘子海日落",
		"sky_top": Color(0.24, 0.24, 0.48),
		"sky_hor": Color(0.98, 0.54, 0.30),
		"sky_gnd": Color(0.26, 0.16, 0.22),
		"sun_col": Color(1.0, 0.60, 0.30),
		"sun_eng": 1.42,
		"sun_rot": Vector3(-11.0, -68.0, 0.0),
		"amb_col": Color(0.62, 0.38, 0.36),
		"amb_eng": 0.56,
		"fog_col": Color(0.86, 0.52, 0.38),
		"fog_den": 0.0032,
		"ocean_col": Color(0.14, 0.32, 0.44, 0.92),
		"beam_on": true,
		"fire_def": true,
		"exp": 1.00,
	},
	{
		"name": "月色潮汐",
		"sky_top": Color(0.02, 0.06, 0.14),
		"sky_hor": Color(0.08, 0.18, 0.30),
		"sky_gnd": Color(0.02, 0.05, 0.10),
		"sun_col": Color(0.66, 0.80, 1.0),
		"sun_eng": 0.68,
		"sun_rot": Vector3(-34.0, 42.0, 0.0),
		"amb_col": Color(0.18, 0.28, 0.44),
		"amb_eng": 0.62,
		"fog_col": Color(0.05, 0.10, 0.20),
		"fog_den": 0.0036,
		"ocean_col": Color(0.03, 0.16, 0.28, 0.94),
		"beam_on": true,
		"fire_def": true,
		"exp": 1.12,
	},
]

const VIEWPOINTS := [
	{"label": "白沙海湾", "mode": "foot", "pos": Vector3(13.5, 1.60, 2.0),   "yaw": PI * 0.5,  "cam_yaw": -1.45, "pitch": 0.10, "dist": 4.4},
	{"label": "码头登船", "mode": "foot", "pos": Vector3(26.5, 1.15, 0.0),   "yaw": PI * 0.5,  "cam_yaw": -1.55, "pitch": 0.12, "dist": 4.6},
	{"label": "汽艇出海", "mode": "boat"},
	{"label": "灯塔岛",   "mode": "foot", "pos": Vector3(60.5, 1.72, -48.0), "yaw": PI * 0.5,  "cam_yaw": -1.50, "pitch": 0.16, "dist": 5.2},
	{"label": "灯塔顶层", "mode": "foot", "pos": Vector3(65.8, 9.20, -48.0), "yaw": -PI * 0.5, "cam_yaw": 1.55,  "pitch": 0.14, "dist": 4.4},
	{"label": "椰风沙洲", "mode": "foot", "pos": Vector3(65.5, 1.25, 52.0),  "yaw": PI * 0.5,  "cam_yaw": -1.35, "pitch": 0.10, "dist": 4.4},
]

# Docks: exact world rect + disembark spot
const DOCKS := [
	{"name": "白沙主港",   "min": Vector2(17.5, -2.1),  "max": Vector2(32.5, 2.1),   "y": 1.15, "land": Vector3(29.0, 1.15, 0.0),   "boat_spot": Vector3(37.5, 0.0, 0.0)},
	{"name": "灯塔礁岛",   "min": Vector2(52.0, -50.0), "max": Vector2(63.0, -46.0), "y": 1.15, "land": Vector3(57.5, 1.15, -48.0), "boat_spot": Vector3(47.2, 0.0, -48.0)},
	{"name": "椰风沙洲",   "min": Vector2(58.5, 50.0),  "max": Vector2(66.5, 54.0),  "y": 1.05, "land": Vector3(62.5, 1.05, 52.0),  "boat_spot": Vector3(54.0, 0.0, 52.0)},
]

var _rng := RandomNumberGenerator.new()
var _tex_cache := {}
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _ocean_mat: StandardMaterial3D
var _lh_beam_pivot: Node3D
var _lh_beam_mats: Array[StandardMaterial3D] = []
var _lh_spot: SpotLight3D

# Bonfire
var _bonfire_on := false
var _bonfire_flame: Node3D
var _bonfire_light: OmniLight3D
var _bonfire_sparks: GPUParticles3D
var _regatta_lamp_light: OmniLight3D

# Sport Motorboat & Twin Jet Boost State (Zero Natural Wind!)
var _boat_root: Node3D
var _boat_hull_mi: MeshInstance3D
var _boat_foredeck_mi: MeshInstance3D
var _boat_arch_accent_mi: MeshInstance3D
var _boat_helm: Node3D
var _throttle_lever: Node3D
var _outboard_l: Node3D
var _outboard_r: Node3D
var _outboard_cap_l: MeshInstance3D
var _outboard_cap_r: MeshInstance3D
var _jet_glow_mat: StandardMaterial3D
var _jet_flame_l: Node3D
var _jet_flame_r: Node3D
var _jet_flame_mat: StandardMaterial3D
var _dash_screen_mat: StandardMaterial3D
var _boat_pennant: MeshInstance3D
var _bow_lantern_node: Node3D
var _bow_lantern_bulb_mat: StandardMaterial3D
var _bow_lantern_light: OmniLight3D
var _wake_l: GPUParticles3D
var _wake_r: GPUParticles3D
var _wake_l_mat: ParticleProcessMaterial
var _wake_r_mat: ParticleProcessMaterial
var _spray_l: GPUParticles3D
var _spray_r: GPUParticles3D
var _rooster_l: GPUParticles3D
var _rooster_r: GPUParticles3D
var _drift_fan_l: GPUParticles3D
var _drift_fan_r: GPUParticles3D
var _drift_foam_l: GPUParticles3D
var _drift_foam_r: GPUParticles3D
var _drift_spark_l: GPUParticles3D
var _drift_spark_r: GPUParticles3D
var _drift_wing_l: MeshInstance3D
var _drift_wing_r: MeshInstance3D
var _drift_wing_mat: StandardMaterial3D
var _boost_light: OmniLight3D
var _boost_ring: MeshInstance3D
var _boost_ring_t := -1.0
var _wake_ribbon: MeshInstance3D
var _wake_ribbon_mat: StandardMaterial3D
var _horn_ring: MeshInstance3D
var _horn_ring_t := -1.0
var _boat_pos := Vector3(37.5, 0.0, 0.0)
var _boat_yaw := 0.0
var _boat_spd := 0.0
var _boat_heel := 0.0
var _boat_pitch := 0.0
var _drift_slip := 0.0
var _drift_amt := 0.0
var _drift_charge_t := 0.0
var _drift_boost_t := 0.0
var _cam_drift_lag := 0.0
var _cam_shake := 0.0
var _full_sail := true # Now means Sport/Full-Throttle gear (true=极速档, false=巡航档)
var _sailing := false
var _sail_cam_mode := 0 # 0 chase, 1 bow deck wave-cut, 2 high overview
var _horn_cooldown := 0.0
var _speed_boost_t := 0.0
var _steer_vis := 0.0
var _sail_skin_id := "classic"
var _sail_mats := {}
var _hull_accent_mats := {}
var _pennant_mats := {}
var _trim_mat: StandardMaterial3D

# Speed-Rush Airflow Streaks (ONLY active when driving fast / boosting — zero natural wind!)
var _speed_lines: GPUParticles3D
var _speed_line_mat: ParticleProcessMaterial

# Wildlife & environment animation
var _palms: Array[Dictionary] = []
var _dolphins: Array[Dictionary] = []
var _dolphin_escort_t := 0.0
var _gulls: Array[Dictionary] = []
var _buoy_gates: Array[Dictionary] = [] # First 6 classic buoys (0..5), index 6 = Golden Arch Ring, index 7 = Adv Buoy
var _arch_ring_node: Node3D
var _arch_ring_mat: StandardMaterial3D
var _arch_beacon_mat: StandardMaterial3D
var _speed_strips: Array[Dictionary] = []
var _bottles: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _seats: Array[Dictionary] = []
var _fireworks_root: Node3D
var _firework_timer := 0.0
var _firework_next_burst := 0.0

# Regatta One-Way Track & Scoring State
var _course_root: Node3D
var _lane_mat: StandardMaterial3D
var _course_samples: Array[Dictionary] = [] # {pos: Vector3, tan: Vector3, right: Vector3, dist: float, half_w: float}
var _course_len := 1.0
var _course_progress_m := 0.0
var _course_rings: Array[Dictionary] = []   # {node, pos, hit_r, pts, kind, done, ring_mat, phase}
var _course_stars: Array[Dictionary] = []   # {node, pos, pts, collected, phase}
var _course_pads: Array[Dictionary] = []    # {node, pos, len, chevs, cooldown}
var _lead_dolphin: Node3D
var _lead_dolphin_mat: StandardMaterial3D
var _finish_pos := Vector3(-14.0, 0.0, -252.0)
var _finish_right := Vector3(1.0, 0.0, 0.0)
var _finish_yaw := 0.0
var _race_active := false
var _race_mode := "casual"
var _race_time := 0.0
var _score := 0
var _score_rings := 0
var _score_stars := 0
var _score_pads := 0
var _rings_hit := 0
var _rings_total := 0
var _stars_hit := 0
var _stars_total := 0
var _combo := 0
var _max_combo := 0
var _combo_timer := 0.0
var _wind_energy := 85.0 # 0..100 Nitro Turbo Boost Energy (Space/Shift in cruise & race!)
var _dash_timer := 0.0
var _border_bump_cd := 0.0
var _score_pop_lbl: Label
var _score_pop_timer := 0.0
var _free_gates_cleared := 0
var _bottles_found := 0

# Walker & Camera
var _walker: CoastWalker
var _prev_walker_pos := Vector3.ZERO
var _cam: Camera3D
var _cam_yaw := -1.45
var _cam_pitch := 0.12
var _cam_dist := 4.4
var _cam_smooth_pos := Vector3.ZERO
var _cam_snap := true
var _dragging := false
var _first_person := false

# Polaroid Viewfinder
var _viewfinders: Array[Dictionary] = []
var _polaroid_active := false
var _polaroid_idx := -1
var _polaroid_yaw := 0.0
var _polaroid_pitch := 0.02
var _polaroid_fov := 40.0
var _polaroid_flash := 0.0
var _polaroid_overlay: Control
var _flash_rect: ColorRect
var _polaroid_stamp_lbl: Label

# Audio
var _sfx_on := true
var _bgm_on := false
var _sfx_player: AudioStreamPlayer
var _surf_player: AudioStreamPlayer
var _engine_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _wav_horn: AudioStreamWAV
var _wav_chime: AudioStreamWAV
var _wav_splash: AudioStreamWAV
var _wav_bell: AudioStreamWAV
var _wav_finish: AudioStreamWAV
var _wav_boost: AudioStreamWAV
var _wav_engine: AudioStreamWAV

# UI
var _preset_idx := 0
var _menu_open := false
var _race_menu_open := false
var _result_open := false
var _hud_root: Control
var _dock_bar: PanelContainer
var _status_lbl: Label
var _race_panel: PanelContainer
var _race_lbl: Label
var _energy_fill: ColorRect
var _energy_lbl: Label
var _compass_box: Control
var _compass_widget: BrassCompass
var _compass_info_lbl: Label
var _prog_fill: ColorRect
var _prompt_btn: Button
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer := 0.0
var _menu_panel: PanelContainer
var _race_menu_panel: PanelContainer
var _race_cas_best_lbl: Label
var _race_adv_best_lbl: Label
var _result_panel: PanelContainer
var _result_title_lbl: Label
var _result_body_lbl: Label
var _btn_char: Button
var _btn_cam: Button
var _btn_sail: Button
var _btn_skin: Button
var _btn_race: Button
var _btn_horn: Button
var _btn_sfx: Button
var _btn_bgm: Button
var _btn_eat: Button
var _active_prompt := {}


func _ready() -> void:
	_rng.seed = 20260718
	get_viewport().msaa_3d = Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size(2048, true)

	_setup_env()
	_build_ocean()
	_build_islands_and_docks()
	_build_sea_arch()
	_build_lighthouse()
	_build_beach_props_and_kiosk()
	_build_regatta_signboard()
	_build_motorboat()
	_build_speed_lines()
	_build_sea_activities()
	_build_wildlife()
	_build_polaroid_tripods()
	_course_root = Node3D.new(); _course_root.name = "OneWayCourse"; add_child(_course_root)
	_fireworks_root = Node3D.new(); _fireworks_root.name = "RegattaFireworks"; add_child(_fireworks_root)
	WorldHub.build_portal(self, "coast", Vector3(14.80, 1.60, -2.85), -32.0)
	_interactables.append({"type": "portal", "pos": Vector3(14.80, 1.60, -2.85), "radius": 2.4, "label": WorldHub.get_portal_prompt("coast")})
	_init_audio()

	_walker = CoastWalker.new()
	add_child(_walker)
	if WorldHub.saved_char_id != "": _walker.set_character(WorldHub.saved_char_id)
	_sfx_on = WorldHub.saved_sfx_on; _walker.set_sfx_enabled(_sfx_on)
	if not _sfx_on and _surf_player != null: _surf_player.stop()
	_bgm_on = WorldHub.saved_bgm_on
	if _bgm_on and _bgm_player != null: _bgm_player.play()
	_walker.char_changed.connect(func(_id: String) -> void: _refresh_status())
	_walker.item_consumed.connect(_on_item_consumed)

	_setup_camera()
	_build_ui()
	_load_saved_sail_skin()
	_apply_preset(0)
	_apply_viewpoint(0)
	_refresh_status()
	var arr_msg := WorldHub.consume_arrival_toast("coast")
	if arr_msg != "": _show_toast(arr_msg)


# ---------- Helpers ----------

func _load_tex(fname: String) -> Texture2D:
	if _tex_cache.has(fname): return _tex_cache[fname]
	var t: Texture2D = ResourceLoader.load(TEX_DIR + fname)
	_tex_cache[fname] = t
	return t


func _pbr_mat(albedo: String, normal := "", rough := "", uv := Vector2.ONE, r_val := 0.72, metal := 0.0, norm_sc := 1.0, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = tint
	if albedo != "": m.albedo_texture = _load_tex(albedo)
	if normal != "": m.normal_enabled = true; m.normal_texture = _load_tex(normal); m.normal_scale = norm_sc
	if rough != "": m.roughness_texture = _load_tex(rough)
	m.roughness = r_val; m.metallic = metal; m.uv1_scale = Vector3(uv.x, uv.y, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _solid_mat(col: Color, rough := 0.55, metal := 0.0, emit_col := Color.BLACK, emit_eng := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough; m.metallic = metal
	if alpha < 0.99: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_eng > 0.0: m.emission_enabled = true; m.emission = emit_col; m.emission_energy_multiplier = emit_eng
	return m


func _add_box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, shadow := true, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


func _add_cyl(p: Node3D, tr: float, br: float, h: float, pos: Vector3, mat: Material, segs := 14, shadow := true, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = tr; cm.bottom_radius = br; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


func _add_quad_art(p: Node3D, sz: Vector2, pos: Vector3, tex_name: String, rot := Vector3.ZERO, emit_eng := 0.22) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = sz
	var m := StandardMaterial3D.new(); var tx := _load_tex(tex_name)
	m.albedo_texture = tx; m.roughness = 0.44; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emit_eng > 0.0: m.emission_enabled = true; m.emission_texture = tx; m.emission_energy_multiplier = emit_eng
	mi.mesh = qm; mi.material_override = m; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(mi); return mi


func _add_light(p: Node3D, pos: Vector3, col: Color, eng: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = pos; l.light_color = col; l.light_energy = eng; l.omni_range = rng; l.omni_attenuation = 1.45
	p.add_child(l); return l


func _add_segment_bar(p: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material, segs := 6) -> MeshInstance3D:
	var diff := b - a
	var length := diff.length()
	if length < 0.001: return null
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = radius; cm.bottom_radius = radius; cm.height = length; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat; mi.position = (a + b) * 0.5
	var up := diff / length
	var ref := Vector3.FORWARD if absf(up.y) > 0.98 else Vector3.UP
	var x_axis := up.cross(ref).normalized()
	var z_axis := x_axis.cross(up).normalized()
	mi.basis = Basis(x_axis, up, z_axis)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


func _build_annular_sector_mesh(r_in: float, r_out: float, y_top: float, thickness: float, a_start: float, a_end: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yb := y_top - thickness
	var add_tri := func(v0: Vector3, v1: Vector3, v2: Vector3) -> void:
		st.add_vertex(v0); st.add_vertex(v1); st.add_vertex(v2)
	for i in range(segs):
		var a0 := lerpf(a_start, a_end, float(i) / float(segs))
		var a1 := lerpf(a_start, a_end, float(i + 1) / float(segs))
		var c0 := cos(a0); var s0 := sin(a0); var c1 := cos(a1); var s1 := sin(a1)
		var it0 := Vector3(c0 * r_in, y_top, s0 * r_in); var ot0 := Vector3(c0 * r_out, y_top, s0 * r_out)
		var it1 := Vector3(c1 * r_in, y_top, s1 * r_in); var ot1 := Vector3(c1 * r_out, y_top, s1 * r_out)
		var ib0 := Vector3(c0 * r_in, yb, s0 * r_in);    var ob0 := Vector3(c0 * r_out, yb, s0 * r_out)
		var ib1 := Vector3(c1 * r_in, yb, s1 * r_in);    var ob1 := Vector3(c1 * r_out, yb, s1 * r_out)
		# Top (+Y) & bottom (-Y)
		add_tri.call(it0, ot1, ot0); add_tri.call(it0, it1, ot1)
		add_tri.call(ib0, ob0, ob1); add_tri.call(ib0, ob1, ib1)
		# Outer rim (+r) & inner rim (-r)
		add_tri.call(ot0, ob1, ot1); add_tri.call(ot0, ob0, ob1)
		add_tri.call(it0, it1, ib1); add_tri.call(it0, ib1, ib0)
		if i == 0:
			add_tri.call(it0, ob0, ib0); add_tri.call(it0, ot0, ob0)
		if i == segs - 1:
			add_tri.call(it1, ib1, ob1); add_tri.call(it1, ob1, ot1)
	st.generate_normals()
	return st.commit()


# ---------- Environment & Presets ----------

func _setup_env() -> void:
	_sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new(); sky.sky_material = _sky_mat
	_env = Environment.new(); _env.background_mode = Environment.BG_SKY; _env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.glow_enabled = true; _env.glow_intensity = 0.42; _env.glow_bloom = 0.18; _env.glow_hdr_threshold = 0.96
	_env.fog_enabled = true; _env.fog_sky_affect = 0.28
	_env.ssao_enabled = true; _env.ssao_radius = 0.85; _env.ssao_intensity = 0.95
	var we := WorldEnvironment.new(); we.environment = _env; add_child(we)

	_sun = DirectionalLight3D.new(); _sun.shadow_enabled = true; _sun.shadow_blur = 1.4; _sun.directional_shadow_max_distance = 120.0
	add_child(_sun)


func _apply_preset(idx: int) -> void:
	_preset_idx = clampi(idx, 0, PRESETS.size() - 1)
	var p: Dictionary = PRESETS[_preset_idx]
	_sky_mat.sky_top_color = p["sky_top"]; _sky_mat.sky_horizon_color = p["sky_hor"]
	_sky_mat.ground_horizon_color = p["sky_hor"]; _sky_mat.ground_bottom_color = p["sky_gnd"]
	_sun.light_color = p["sun_col"]; _sun.light_energy = p["sun_eng"]; _sun.rotation_degrees = p["sun_rot"]
	_env.ambient_light_color = p["amb_col"]; _env.ambient_light_energy = p["amb_eng"]
	_env.fog_light_color = p["fog_col"]; _env.fog_density = p["fog_den"]
	_env.tonemap_exposure = p["exp"]
	if _ocean_mat != null: _ocean_mat.albedo_color = p["ocean_col"]
	var beam_on := bool(p["beam_on"])
	if _lh_beam_pivot != null: _lh_beam_pivot.visible = beam_on
	if _lh_spot != null: _lh_spot.visible = beam_on
	if _regatta_lamp_light != null:
		_regatta_lamp_light.light_energy = 1.6 if beam_on else 0.35
	_set_bonfire(bool(p["fire_def"]), true)
	_refresh_status()


# ---------- Shared Ocean Wave Height ----------

func _wave_y(x: float, z: float, t: float) -> float:
	return sin(t * 1.42 + x * 0.09 + z * 0.07) * 0.12 + sin(t * 2.15 - x * 0.06 + z * 0.11) * 0.055


# ---------- Ocean & Islands (Exact Single Source of Truth Matching Visual Frustum + Grass Top!) ----------

func _get_island_specs() -> Array:
	var list := [
		{"c": MAIN_CENTER, "r_top": 17.5, "r_bot": 26.8, "h": 1.60, "palms": 9, "grass_r": 11.2},
		{"c": LH_CENTER,   "r_top": 9.8,  "r_bot": 16.0, "h": 1.65, "palms": 4, "grass_r": 6.8},
		{"c": BAR_CENTER,  "r_top": 8.6,  "r_bot": 14.2, "h": 1.25, "palms": 4, "grass_r": 0.0},
	]
	for ni in NORTH_ISLETS:
		list.append({"c": ni["c"], "r_top": ni["r_top"], "r_bot": ni["r_bot"], "h": ni["h"], "palms": ni["palms"], "grass_r": float(ni["r_top"]) * 0.58})
	return list


func _island_height(x: float, z: float) -> float:
	var h := -1.8
	var p := Vector2(x, z)
	for cfg in _get_island_specs():
		var c: Vector2 = cfg["c"]
		var r_top: float = float(cfg["r_top"])
		var r_bot: float = float(cfg["r_bot"])
		var hh: float = float(cfg["h"])
		var d := p.distance_to(c)
		if d < r_bot + 0.05:
			# Exact linear cone frustum matching _add_cyl(r_top, r_bot, hh+1.4, (hh-1.4)*0.5)
			var hs := hh if d <= r_top else lerpf(hh, -1.4, clampf((d - r_top) / maxf(r_bot - r_top, 0.001), 0.0, 1.0))
			h = maxf(h, hs)
		var gr := float(cfg["grass_r"])
		if gr > 0.1:
			# Exact grass disc centered at (c.x - 1.2, c.y - 0.8), top = hh + 0.07!
			var gc := Vector2(c.x - 1.2, c.y - 0.8)
			var dg := p.distance_to(gc)
			if dg <= gr + 1.5:
				var hg := (hh + 0.07) if dg <= gr else lerpf(hh + 0.07, hh - 0.03, clampf((dg - gr) / 1.5, 0.0, 1.0))
				h = maxf(h, hg)
	return h


func _build_ocean() -> void:
	var o := Node3D.new(); o.name = "OceanAndReef"; add_child(o)
	# Expanded lagoon floor & ocean surface covering the full 475m one-way finish stretch!
	_add_box(o, Vector3(780, 0.5, 780), Vector3(16, -2.1, -110), _solid_mat(Color(0.26, 0.64, 0.62), 0.92), false)
	_ocean_mat = StandardMaterial3D.new()
	_ocean_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ocean_mat.albedo_color = Color(0.06, 0.52, 0.64, 0.90)
	_ocean_mat.roughness = 0.08; _ocean_mat.metallic = 0.16
	_ocean_mat.normal_enabled = true; _ocean_mat.normal_texture = _load_tex("ocean_normal.png"); _ocean_mat.normal_scale = 0.44
	_ocean_mat.uv1_scale = Vector3(62.0, 62.0, 1.0)
	_add_box(o, Vector3(780, 0.04, 780), Vector3(16, 0.0, -110), _ocean_mat, false)


func _build_islands_and_docks() -> void:
	var isl := Node3D.new(); isl.name = "TropicalIslands"; add_child(isl)
	var sand_m := _pbr_mat("sand_albedo.png", "sand_normal.png", "sand_rough.png", Vector2(10.0, 10.0), 0.92, 0.0, 1.35, Color(0.95, 0.90, 0.80))
	var wood_m := _pbr_mat("pier_wood_albedo.png", "pier_wood_normal.png", "pier_wood_rough.png", Vector2(2.0, 6.0), 0.68)
	var grass_m := _solid_mat(Color(0.32, 0.60, 0.30), 0.92)
	var foam_m := _solid_mat(Color(0.95, 0.98, 1.0), 0.45, 0.0, Color(0.86, 0.96, 1.0), 0.25, 0.55)

	# Build sculpted smooth circular island mounds from shared _get_island_specs() single source of truth!
	var isl_list := _get_island_specs()
	for cfg in isl_list:
		var c: Vector2 = cfg["c"]
		var hh: float = float(cfg["h"])
		_add_cyl(isl, float(cfg["r_top"]), float(cfg["r_bot"]), hh + 1.4, Vector3(c.x, (hh - 1.4) * 0.5, c.y), sand_m, 32, true)
		# Gentle white shoreline surf foam ring!
		var fr := TorusMesh.new(); fr.inner_radius = float(cfg["r_bot"]) - 1.6; fr.outer_radius = float(cfg["r_bot"]) + 0.5; fr.rings = 32; fr.ring_segments = 6
		var fmi := MeshInstance3D.new(); fmi.mesh = fr; fmi.material_override = foam_m
		fmi.position = Vector3(c.x, 0.06, c.y); fmi.scale = Vector3(1.0, 0.14, 1.0)
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; isl.add_child(fmi)
		if float(cfg["grass_r"]) > 0.1:
			_add_cyl(isl, float(cfg["grass_r"]), float(cfg["grass_r"]) + 1.5, 0.10, Vector3(c.x - 1.2, hh + 0.02, c.y - 0.8), grass_m, 24, false)
		# Curved tropical coconut palm trees around perimeter!
		var np: int = int(cfg["palms"])
		for pi in range(np):
			var pa := float(pi) * TAU / float(np) + 0.45
			var pr := float(cfg["r_top"]) - _rng.randf_range(2.2, 5.0)
			var px := c.x + cos(pa) * pr; var pz := c.y + sin(pa) * pr
			# Keep clear of pier approaches & lighthouse tower center (lean palms outward radially!)
			if Vector2(px, pz).distance_to(Vector2(21.0, 0.0)) < 5.0: continue
			if Vector2(px, pz).distance_to(LH_CENTER) < 7.4: continue
			var outward_yaw := atan2(cos(pa), sin(pa))
			_build_palm_tree(isl, Vector3(px, hh, pz), _rng.randf_range(5.6, 8.2), outward_yaw)

	# Build 3 Wooden Docking Piers from DOCKS single-source-of-truth!
	for d in DOCKS:
		var mn: Vector2 = d["min"]; var mx: Vector2 = d["max"]; var dy: float = float(d["y"])
		var cx := (mn.x + mx.x) * 0.5; var cz := (mn.y + mx.y) * 0.5
		var sx := mx.x - mn.x; var sz := mx.y - mn.y
		_add_box(isl, Vector3(sx, 0.22, sz), Vector3(cx, dy - 0.11, cz), wood_m, true)
		# Timber pilings into turquoise water + mooring bollards
		var np_x := maxi(2, int(sx / 3.8))
		for xi in range(np_x + 1):
			var px := lerpf(mn.x + 0.4, mx.x - 0.4, float(xi) / float(np_x))
			for pz in [mn.y + 0.28, mx.y - 0.28]:
				_add_cyl(isl, 0.16, 0.18, dy + 1.8, Vector3(px, (dy - 1.2) * 0.5, pz), wood_m, 8, true)
		_add_cyl(isl, 0.14, 0.14, 0.52, Vector3(mx.x - 0.35, dy + 0.26, mn.y + 0.35), _solid_mat(Color(0.32, 0.22, 0.14), 0.72), 8)
		_add_cyl(isl, 0.14, 0.14, 0.52, Vector3(mx.x - 0.35, dy + 0.26, mx.y - 0.35), _solid_mat(Color(0.32, 0.22, 0.14), 0.72), 8)
	# Crisp Main Pier signboard (QuadMesh mounted cleanly in FRONT of post facing beach!)
	_add_box(isl, Vector3(0.16, 2.2, 0.16), Vector3(20.6, 2.1, -2.05), wood_m)
	_add_quad_art(isl, Vector2(2.35, 0.68), Vector3(20.44, 2.95, -2.05), "sign_dock.png", Vector3(0, -90, 0), 0.22)


func _build_palm_tree(parent: Node3D, base_pos: Vector3, height: float, lean_ang: float) -> void:
	var trunk_m := _solid_mat(Color(0.46, 0.34, 0.22), 0.86)
	var frond_m := _solid_mat(Color(0.20, 0.54, 0.22), 0.72)
	var coco_m := _solid_mat(Color(0.38, 0.24, 0.12), 0.76)
	var pt := Node3D.new(); pt.position = base_pos; pt.rotation.y = lean_ang; parent.add_child(pt)
	var segs := 6; var cur := Vector3.ZERO
	for si in range(segs):
		var sh := height / float(segs)
		var tilt := 0.12 + float(si) * 0.06
		var seg_node := _add_cyl(pt, 0.22 - float(si) * 0.02, 0.26 - float(si) * 0.02, sh + 0.12, cur + Vector3(0.0, sh * 0.5, sin(tilt) * sh * 0.3), trunk_m, 8, true, Vector3(rad_to_deg(tilt), 0, 0))
		seg_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		cur += Vector3(0.0, cos(tilt) * sh, sin(tilt) * sh)
	var crown := Node3D.new(); crown.position = cur; pt.add_child(crown)
	for ci in range(3):
		var ca := float(ci) * TAU / 3.0
		var cm := MeshInstance3D.new(); var csm := SphereMesh.new(); csm.radius = 0.16; csm.height = 0.30
		cm.mesh = csm; cm.material_override = coco_m; cm.position = Vector3(cos(ca) * 0.22, -0.18, sin(ca) * 0.22); crown.add_child(cm)
	for fi in range(8):
		var fa := float(fi) * TAU / 8.0
		var fp := Node3D.new(); fp.rotation.y = fa; crown.add_child(fp)
		_add_box(fp, Vector3(0.82, 0.07, 2.95), Vector3(0.0, 0.14, 1.42), frond_m, true, Vector3(-20.0, 0, 0))
		_add_box(fp, Vector3(0.56, 0.06, 1.70), Vector3(0.0, -0.58, 3.15), frond_m, false, Vector3(-46.0, 0, 0))
	_palms.append({"crown": crown, "phase": _rng.randf_range(0, TAU)})


# ---------- Natural Volcanic Sea Arch (Sail Straight Through!) ----------

func _build_sea_arch() -> void:
	var ar := Node3D.new(); ar.name = "SeaArch"; add_child(ar)
	var rock_m := _pbr_mat("rock_albedo.png", "rock_normal.png", "", Vector2(4.0, 4.0), 0.90, 0.0, 1.6)
	var green_m := _solid_mat(Color(0.22, 0.48, 0.24), 0.88)
	# Twin rugged volcanic pillars (12m wide channel between them!)
	_add_cyl(ar, 4.2, 6.2, 16.0, Vector3(ARCH_P1.x, 6.2, ARCH_P1.y), rock_m, 14, true)
	_add_cyl(ar, 4.0, 6.0, 15.0, Vector3(ARCH_P2.x, 5.8, ARCH_P2.y), rock_m, 14, true)
	# Smoothly curved stone bridge arch high overhead (15 overlapping tangent-aligned segments, ~12m clearance!)
	var span := ARCH_P2.x - ARCH_P1.x
	for i in range(15):
		var u := float(i) / 14.0
		var ax := lerpf(ARCH_P1.x, ARCH_P2.x, u)
		var ay := 11.6 + sin(u * PI) * 4.5
		var dy_du := cos(u * PI) * PI * 4.5
		var slop := rad_to_deg(atan2(dy_du, span))
		_add_box(ar, Vector3(3.2, 3.0, 6.4), Vector3(ax, ay, ARCH_CENTER.y), rock_m, true, Vector3(0, 0, slop))
	_add_cyl(ar, 5.4, 6.4, 0.7, Vector3(ARCH_CENTER.x, 17.6, ARCH_CENTER.y), green_m, 12, false)


# ---------- Walkable Red-and-White Lighthouse w/ Rotating Volumetric Searchlight ----------

func _lh_u_rad(dl: Vector2) -> float:
	return fposmod(atan2(dl.y, dl.x) - LH_STAIR_A0, TAU)


func _lh_stair_y_from_u(u_rad: float) -> float:
	return lerpf(LH_TOWER_Y, LH_TOP_Y, clampf(u_rad / LH_STAIR_SWEEP, 0.0, 1.0))


func _lh_stair_y(ang: float) -> float:
	return _lh_stair_y_from_u(fposmod(ang - LH_STAIR_A0, TAU))


func _is_in_lh_cutout(lr: float, u_rad: float) -> bool:
	return lr >= LH_STAIR_R_IN - 0.12 and u_rad >= LH_CUT_U_START and u_rad < LH_STAIR_SWEEP - 0.005


func _build_lighthouse() -> void:
	var lh := Node3D.new(); lh.name = "Lighthouse"; lh.position = Vector3(LH_CENTER.x, 0.0, LH_CENTER.y); add_child(lh)
	var white_m := _solid_mat(Color(0.95, 0.94, 0.90), 0.56)
	white_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var red_m := _solid_mat(Color(0.76, 0.18, 0.16), 0.52)
	var iron_m := _solid_mat(Color(0.14, 0.16, 0.18), 0.42, 0.80)
	var brass_m := _solid_mat(Color(0.84, 0.68, 0.34), 0.28, 0.86)
	var copper_m := _solid_mat(Color(0.62, 0.34, 0.22), 0.38, 0.72)
	var glass_m := _solid_mat(Color(0.98, 0.92, 0.68), 0.12, 0.0, Color(1.0, 0.88, 0.56), 2.1, 0.72)
	var warm_bulb_m := _solid_mat(Color(1.0, 0.90, 0.60), 0.15, 0.0, Color(1.0, 0.78, 0.38), 2.8)

	# Striped masonry tower bands (base 1.65 -> top 9.20)
	var bands := 5; var bh := (LH_TOP_Y - LH_TOWER_Y) / float(bands)
	for bi in range(bands):
		var br := lerpf(2.65, 2.15, float(bi) / float(bands))
		var tr := lerpf(2.65, 2.15, float(bi + 1) / float(bands))
		_add_cyl(lh, tr, br, bh, Vector3(0.0, LH_TOWER_Y + (float(bi) + 0.5) * bh, 0.0), white_m if bi % 2 == 0 else red_m, 24, true)

	# Panoramic top viewing balcony deck (y = 9.20) with TRUE open stairwell cutout [1.20*PI, 1.75*PI]!
	var inner_deck := MeshInstance3D.new()
	inner_deck.mesh = _build_annular_sector_mesh(1.55, 2.70, LH_TOP_Y, 0.30, 0.0, TAU, 32)
	inner_deck.material_override = white_m; inner_deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; lh.add_child(inner_deck)
	var outer_deck := MeshInstance3D.new()
	outer_deck.mesh = _build_annular_sector_mesh(2.68, 3.88, LH_TOP_Y, 0.30, LH_STAIR_A0 + LH_STAIR_SWEEP, LH_STAIR_A0 + TAU + LH_CUT_U_START, 28)
	outer_deck.material_override = white_m; outer_deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; lh.add_child(outer_deck)
	# Crisp brass threshold strip marking exact top-of-stairs descent gate!
	var thresh_a := LH_STAIR_A0 + LH_STAIR_SWEEP
	var thresh_mi := MeshInstance3D.new()
	thresh_mi.mesh = _build_annular_sector_mesh(2.74, 3.74, LH_TOP_Y + 0.015, 0.04, thresh_a - 0.03, thresh_a + 0.09, 4)
	thresh_mi.material_override = brass_m; thresh_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lh.add_child(thresh_mi)

	# Balcony outer safety railing + continuous curved handrail + far-edge cutout guard + inner cutout guard
	var rail_r := 3.76
	var rail_y := LH_TOP_Y + 1.02
	var rail_start := LH_STAIR_A0 + LH_STAIR_SWEEP
	var rail_end := LH_STAIR_A0 + TAU + LH_CUT_U_START
	var r_segs := 24
	var prev_top := Vector3.ZERO
	for ri in range(r_segs + 1):
		var ra := lerpf(rail_start, rail_end, float(ri) / float(r_segs))
		var post_b := Vector3(cos(ra) * rail_r, LH_TOP_Y, sin(ra) * rail_r)
		var post_t := Vector3(cos(ra) * rail_r, rail_y, sin(ra) * rail_r)
		if ri % 2 == 0 or ri == r_segs:
			_add_cyl(lh, 0.045, 0.045, 1.02, (post_b + post_t) * 0.5, iron_m, 6, false)
		if ri > 0:
			_add_segment_bar(lh, prev_top, post_t, 0.042, iron_m, 6)
			_add_segment_bar(lh, Vector3(prev_top.x, LH_TOP_Y + 0.50, prev_top.z), Vector3(post_t.x, LH_TOP_Y + 0.50, post_t.z), 0.024, iron_m, 5)
		prev_top = post_t
	# Inner guardrail along stairwell cutout so walkers next to glass room never step sideways off drop
	var in_r := 2.70; var cut_a0 := LH_STAIR_A0 + LH_CUT_U_START; var cut_a1 := LH_STAIR_A0 + LH_STAIR_SWEEP
	var ir_segs := 10; var prev_in := Vector3.ZERO
	for ri in range(ir_segs + 1):
		var ra := lerpf(cut_a0, cut_a1, float(ri) / float(ir_segs))
		var ib := Vector3(cos(ra) * in_r, LH_TOP_Y, sin(ra) * in_r)
		var it := Vector3(cos(ra) * in_r, rail_y, sin(ra) * in_r)
		if ri % 2 == 0 or ri == ir_segs:
			_add_cyl(lh, 0.04, 0.04, 1.02, (ib + it) * 0.5, iron_m, 6, false)
		if ri > 0:
			_add_segment_bar(lh, prev_in, it, 0.036, iron_m, 6)
			_add_segment_bar(lh, Vector3(prev_in.x, LH_TOP_Y + 0.50, prev_in.z), Vector3(it.x, LH_TOP_Y + 0.50, it.z), 0.022, iron_m, 5)
		prev_in = it
	# Radial end-rail sealing the far side (1.20*PI) of the cutout!
	var end_in := Vector3(cos(cut_a0) * in_r, rail_y, sin(cut_a0) * in_r)
	var end_out := Vector3(cos(cut_a0) * rail_r, rail_y, sin(cut_a0) * rail_r)
	_add_segment_bar(lh, end_in, end_out, 0.040, iron_m, 6)
	_add_segment_bar(lh, end_in - Vector3(0, 0.52, 0), end_out - Vector3(0, 0.52, 0), 0.024, iron_m, 5)
	# Twin glowing brass bollard lanterns flanking the top-of-stairs exit gate so way down is unmistakable!
	for gr in [in_r + 0.02, rail_r - 0.02]:
		var gp := Vector3(cos(cut_a1) * gr, LH_TOP_Y + 1.02, sin(cut_a1) * gr)
		_add_cyl(lh, 0.075, 0.09, 0.14, gp + Vector3(0, 0.07, 0), brass_m, 8, false)
		_add_cyl(lh, 0.08, 0.08, 0.18, gp + Vector3(0, 0.23, 0), warm_bulb_m, 8, false)
		_add_cyl(lh, 0.02, 0.12, 0.10, gp + Vector3(0, 0.37, 0), copper_m, 8, false)
	_add_light(lh, Vector3(cos(cut_a1) * 3.23, LH_TOP_Y + 1.65, sin(cut_a1) * 3.23), Color(1.0, 0.84, 0.50), 1.8, 7.5)

	# Lantern glass room w/ iron window mullions, gallery ring & crimson dome cap
	_add_cyl(lh, 1.64, 1.64, 1.85, Vector3(0.0, LH_TOP_Y + 0.92, 0.0), glass_m, 18, false)
	for mi in range(8):
		var ma := float(mi) * TAU / 8.0
		_add_cyl(lh, 0.045, 0.045, 1.88, Vector3(cos(ma) * 1.67, LH_TOP_Y + 0.94, sin(ma) * 1.67), iron_m, 6, false)
	_add_cyl(lh, 1.82, 1.76, 0.14, Vector3(0.0, LH_TOP_Y + 1.86, 0.0), iron_m, 20, false)
	_add_cyl(lh, 0.12, 1.98, 1.25, Vector3(0.0, LH_TOP_Y + 2.52, 0.0), red_m, 18, true)
	_add_cyl(lh, 0.04, 0.12, 0.55, Vector3(0.0, LH_TOP_Y + 3.35, 0.0), brass_m, 8, false)

	# Rotating volumetric lighthouse searchlight beam!
	_lh_beam_pivot = Node3D.new(); _lh_beam_pivot.position = Vector3(0.0, LH_TOP_Y + 1.05, 0.0); lh.add_child(_lh_beam_pivot)
	var grad := Gradient.new(); grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	grad.colors = PackedColorArray([Color(1.0, 0.92, 0.62, 0.28), Color(1.0, 0.92, 0.62, 0.0), Color(1.0, 0.92, 0.62, 0.0)])
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill_from = Vector2(0.5, 0.0); gt.fill_to = Vector2(0.5, 1.0)
	var bmat := StandardMaterial3D.new(); bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_texture = gt; bmat.cull_mode = BaseMaterial3D.CULL_DISABLED; bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_lh_beam_mats.append(bmat)
	for sgn in [-1.0, 1.0]:
		var cone := CylinderMesh.new(); cone.top_radius = 0.45; cone.bottom_radius = 5.4; cone.height = 56.0; cone.radial_segments = 18; cone.cap_top = false; cone.cap_bottom = false
		var cmi := MeshInstance3D.new(); cmi.mesh = cone; cmi.material_override = bmat
		cmi.position = Vector3(0.0, 0.0, sgn * 28.0); cmi.rotation_degrees = Vector3(sgn * -90.0, 0.0, 0.0)
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _lh_beam_pivot.add_child(cmi)
	_lh_spot = SpotLight3D.new(); _lh_spot.light_color = Color(1.0, 0.92, 0.66); _lh_spot.light_energy = 8.0
	_lh_spot.spot_range = 64.0; _lh_spot.spot_angle = 26.0; _lh_beam_pivot.add_child(_lh_spot)

	# Coastal freestanding wrought-iron & brass harbor lantern post at stair entrance (replaces plain wall block!)
	var lp := Node3D.new(); lp.position = Vector3(-4.25, LH_TOWER_Y, 1.05); lh.add_child(lp)
	_add_cyl(lp, 0.22, 0.28, 0.30, Vector3(0.0, 0.15, 0.0), iron_m, 8, true)
	_add_cyl(lp, 0.11, 0.16, 0.55, Vector3(0.0, 0.56, 0.0), iron_m, 8, true)
	_add_cyl(lp, 0.055, 0.085, 2.25, Vector3(0.0, 1.92, 0.0), iron_m, 8, true)
	_add_cyl(lp, 0.12, 0.10, 0.09, Vector3(0.0, 3.04, 0.0), brass_m, 8, false)
	# Curved gooseneck bracket reaching over first stair landing
	_add_segment_bar(lp, Vector3(0.0, 2.86, 0.0), Vector3(0.45, 3.22, -0.35), 0.032, iron_m, 6)
	_add_segment_bar(lp, Vector3(0.45, 3.22, -0.35), Vector3(0.76, 3.12, -0.58), 0.030, iron_m, 6)
	_add_segment_bar(lp, Vector3(0.0, 2.48, 0.0), Vector3(0.42, 3.02, -0.32), 0.020, brass_m, 5)
	# Hexagonal brass-caged glass harbor lantern housing
	var lc := Vector3(0.76, 2.74, -0.58)
	_add_cyl(lp, 0.025, 0.025, 0.22, lc + Vector3(0, 0.34, 0), iron_m, 6, false)
	_add_cyl(lp, 0.03, 0.24, 0.16, lc + Vector3(0, 0.20, 0), copper_m, 6, false)
	_add_cyl(lp, 0.16, 0.13, 0.30, lc, warm_bulb_m, 6, false)
	_add_cyl(lp, 0.14, 0.10, 0.08, lc - Vector3(0, 0.19, 0), brass_m, 6, false)
	for ci in range(6):
		var ca := float(ci) * TAU / 6.0
		_add_segment_bar(lp, lc + Vector3(cos(ca) * 0.16, 0.14, sin(ca) * 0.16), lc + Vector3(cos(ca) * 0.13, -0.16, sin(ca) * 0.13), 0.012, brass_m, 4)
	_add_light(lh, Vector3(-3.49, LH_TOWER_Y + 2.74, 0.47), Color(1.0, 0.80, 0.46), 2.1, 13.5)
	_add_light(lh, Vector3(0.0, LH_TOWER_Y + 5.2, -4.6), Color(0.95, 0.86, 0.68), 1.8, 12.0)

	# Solid Outer Spiral Staircase wrapping Lighthouse (26 steps + continuous outer handrail & stringer beam!)
	var n_steps := 26
	var rc := (LH_STAIR_R_IN + LH_STAIR_R_OUT) * 0.5
	var hr_r := LH_STAIR_R_OUT - 0.04
	var prev_hr := Vector3.ZERO; var prev_mid := Vector3.ZERO; var prev_st := Vector3.ZERO
	for si in range(n_steps):
		var u := (float(si) + 0.5) / float(n_steps)
		var ang := LH_STAIR_A0 + u * LH_STAIR_SWEEP
		var sy := lerpf(LH_TOWER_Y, LH_TOP_Y, u)
		_add_box(lh, Vector3(LH_STAIR_R_OUT - LH_STAIR_R_IN + 0.16, 0.14, 0.98), Vector3(cos(ang) * rc, sy - 0.07, sin(ang) * rc), iron_m, true, Vector3(0, -rad_to_deg(ang), 0))
		var post_b := Vector3(cos(ang) * hr_r, sy - 0.06, sin(ang) * hr_r)
		var post_t := Vector3(cos(ang) * hr_r, sy + 0.98, sin(ang) * hr_r)
		var post_m := Vector3(cos(ang) * hr_r, sy + 0.48, sin(ang) * hr_r)
		_add_cyl(lh, 0.036, 0.036, 1.04, (post_b + post_t) * 0.5, white_m, 6, false)
		if si > 0:
			_add_segment_bar(lh, prev_hr, post_t, 0.040, iron_m, 6)
			_add_segment_bar(lh, prev_mid, post_m, 0.022, white_m, 5)
			_add_segment_bar(lh, prev_st, post_b, 0.055, iron_m, 6)
		prev_hr = post_t; prev_mid = post_m; prev_st = post_b
	# Join top stair rail smoothly into balcony arrival bollard!
	var top_end := Vector3(cos(cut_a1) * hr_r, rail_y, sin(cut_a1) * hr_r)
	_add_segment_bar(lh, prev_hr, top_end, 0.040, iron_m, 6)
	_add_segment_bar(lh, prev_mid, Vector3(top_end.x, LH_TOP_Y + 0.50, top_end.z), 0.022, white_m, 5)


# ---------- Beach Props: Thatched Drink Kiosk, Loungers, Hammock & Bonfire ----------

func _build_beach_props_and_kiosk() -> void:
	var bp := Node3D.new(); bp.name = "BeachProps"; add_child(bp)
	var wood_m := _pbr_mat("pier_wood_albedo.png", "pier_wood_normal.png", "pier_wood_rough.png", Vector2(2.0, 2.0), 0.68)
	var thatch_m := _pbr_mat("thatch_albedo.png", "thatch_normal.png", "", Vector2(2.0, 2.0), 0.90)
	var fabric_w := _solid_mat(Color(0.96, 0.94, 0.88), 0.80)
	var fabric_b := _solid_mat(Color(0.22, 0.66, 0.78), 0.78)

	# 1. Thatched Tropical Drink Kiosk (椰风冷饮站, Main Island (10.0, 1.60, -7.5))
	var k := Node3D.new(); k.position = Vector3(10.0, 1.60, -7.5); k.rotation.y = -0.35; bp.add_child(k)
	_add_box(k, Vector3(2.8, 0.96, 1.45), Vector3(0.0, 0.48, 0.0), wood_m, true)
	_add_box(k, Vector3(3.0, 0.08, 1.65), Vector3(0.0, 0.98, 0.0), fabric_w, true)
	for px in [-1.25, 1.25]:
		for pz in [-0.62, 0.62]:
			_add_cyl(k, 0.075, 0.085, 2.65, Vector3(px, 1.32, pz), wood_m, 8, true)
	_add_cyl(k, 0.16, 2.55, 1.35, Vector3(0.0, 3.20, 0.0), thatch_m, 12, true)
	_add_quad_art(k, Vector2(2.35, 0.72), Vector3(0.0, 2.28, 0.84), "sign_kiosk.png", Vector3.ZERO, 0.28)
	_add_light(k, Vector3(0.0, 2.15, 0.45), Color(1.0, 0.82, 0.52), 1.85, 7.5)
	_interactables.append({"type": "kiosk", "pos": Vector3(10.0, 1.60, -5.8), "radius": 2.4, "label": "去椰风冷饮站点海盐甜筒 / 冰椰青"})

	# 2. Beach Loungers & Sun Umbrella facing ocean
	for lz in [6.2, 9.0]:
		var lg := Node3D.new(); lg.position = Vector3(14.5, 1.60, lz); lg.rotation.y = PI * 0.5; bp.add_child(lg)
		_add_box(lg, Vector3(0.76, 0.10, 1.85), Vector3(0.0, 0.34, 0.0), wood_m, true)
		_add_box(lg, Vector3(0.72, 0.08, 1.20), Vector3(0.0, 0.42, 0.30), fabric_b, false)
		_add_box(lg, Vector3(0.72, 0.08, 0.68), Vector3(0.0, 0.58, -0.56), fabric_w, false, Vector3(28, 0, 0))
		_seats.append({"pos": Vector3(14.5, 1.60, lz), "yaw": PI * 0.5, "height": 0.42, "label": "躺在沙滩椅上吹海风"})
	_add_cyl(bp, 0.04, 0.04, 2.55, Vector3(14.5, 2.85, 7.6), wood_m, 8, false)
	_add_cyl(bp, 0.10, 1.95, 0.58, Vector3(14.5, 3.95, 7.6), fabric_w, 16, true)

	# 3. Driftwood Beach Bonfire (沙滩篝火, Main Island (11.5, 1.60, 7.6))
	var bf := Node3D.new(); bf.position = Vector3(11.5, 1.60, 7.6); bp.add_child(bf)
	for li in range(5):
		var la := float(li) * TAU / 5.0
		_add_cyl(bf, 0.06, 0.07, 0.85, Vector3(cos(la) * 0.22, 0.16, sin(la) * 0.22), _solid_mat(Color(0.32, 0.22, 0.14), 0.9), 7, true, Vector3(cos(la) * 65, 0, sin(la) * 65))
	_bonfire_flame = Node3D.new(); bf.add_child(_bonfire_flame)
	_add_cyl(_bonfire_flame, 0.04, 0.28, 0.72, Vector3(0.0, 0.42, 0.0), _solid_mat(Color(1.0, 0.52, 0.12), 0.2, 0.0, Color(1.0, 0.42, 0.08), 3.8, 0.9), 10, false)
	_bonfire_light = _add_light(bf, Vector3(0.0, 0.95, 0.0), Color(1.0, 0.58, 0.22), 4.2, 13.0)
	_bonfire_sparks = GPUParticles3D.new(); _bonfire_sparks.position = Vector3(0.0, 0.55, 0.0); _bonfire_sparks.amount = 26; _bonfire_sparks.lifetime = 1.8
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.25
	pm.direction = Vector3(0, 1, 0); pm.spread = 28.0; pm.gravity = Vector3(0, 0.45, 0); pm.initial_velocity_min = 0.8; pm.initial_velocity_max = 1.6
	_bonfire_sparks.process_material = pm; var spm := SphereMesh.new(); spm.radius = 0.03; spm.height = 0.06
	spm.material = _solid_mat(Color(1.0, 0.8, 0.3), 0.2, 0.0, Color(1.0, 0.65, 0.2), 3.2)
	_bonfire_sparks.draw_pass_1 = spm; _bonfire_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bf.add_child(_bonfire_sparks)
	_interactables.append({"type": "bonfire", "pos": Vector3(11.5, 1.60, 7.6), "radius": 2.4, "label": "点燃 / 熄灭沙滩篝火"})


# ---------- Main Pier Regatta Race Signboard (Press E to Start!) ----------

func _build_regatta_signboard() -> void:
	var rs := Node3D.new(); rs.name = "RegattaSignboard"; rs.position = REGATTA_BOARD_POS; add_child(rs)
	var wood_m := _pbr_mat("pier_wood_albedo.png", "pier_wood_normal.png", "pier_wood_rough.png", Vector2(1.5, 1.5), 0.66)
	var navy_m := _solid_mat(Color(0.08, 0.24, 0.36), 0.48)
	var brass_m := _solid_mat(Color(0.88, 0.72, 0.34), 0.26, 0.86)
	var cream_m := _solid_mat(Color(0.97, 0.94, 0.86), 0.56)
	var coral_m := _solid_mat(Color(0.90, 0.32, 0.24), 0.52)
	var bulb_m := _solid_mat(Color(1.0, 0.90, 0.60), 0.16, 0.0, Color(1.0, 0.82, 0.42), 1.15)

	# Twin timber posts anchored cleanly on pier deck north edge (wider frame for crisp CJK text!)
	for sx in [-0.96, 0.96]:
		_add_box(rs, Vector3(0.12, 2.42, 0.12), Vector3(sx, 1.21, 0.0), wood_m, true)
		_add_cyl(rs, 0.08, 0.09, 0.10, Vector3(sx, 2.45, 0.0), brass_m, 10, false)
	# Framed marine-blue signboard facing +Z pier walkway
	_add_box(rs, Vector3(2.02, 1.12, 0.10), Vector3(0.0, 1.72, 0.0), brass_m, true)
	_add_box(rs, Vector3(1.88, 0.98, 0.12), Vector3(0.0, 1.72, 0.0), navy_m, false)
	# Slanted weathered timber gable cap
	_add_box(rs, Vector3(2.26, 0.10, 0.56), Vector3(0.0, 2.38, 0.0), wood_m, true)
	# Decorative crossed mini-oars (with tiny blades!) on left post flank
	for sgno in [-1.0, 1.0]:
		var oar := Node3D.new(); oar.position = Vector3(-1.20, 1.66, 0.02); oar.rotation_degrees = Vector3(0, 0, sgno * 24.0); rs.add_child(oar)
		_add_box(oar, Vector3(0.04, 0.86, 0.03), Vector3.ZERO, cream_m if sgno < 0.0 else coral_m, false)
		_add_box(oar, Vector3(0.11, 0.24, 0.03), Vector3(0.0, 0.34, 0.0), cream_m if sgno < 0.0 else coral_m, false)
	# Hanging brass ship's starting bell on right bracket!
	_add_segment_bar(rs, Vector3(1.00, 2.02, 0.0), Vector3(1.28, 2.02, 0.0), 0.024, brass_m, 6)
	_add_cyl(rs, 0.05, 0.13, 0.20, Vector3(1.26, 1.88, 0.0), brass_m, 12, false)
	# Warm lantern bulb tucked cleanly above gable cap (bright at sunset/night, gentle at noon!)
	_add_cyl(rs, 0.055, 0.055, 0.10, Vector3(0.0, 2.29, 0.20), bulb_m, 8, false)
	_regatta_lamp_light = _add_light(rs, Vector3(0.0, 2.32, 0.45), Color(1.0, 0.86, 0.56), 0.45, 5.2)
	# Crisp fluttering checkered race pennant atop left post
	_add_box(rs, Vector3(0.025, 0.58, 0.025), Vector3(-0.96, 2.74, 0.0), brass_m, false)
	_add_box(rs, Vector3(0.50, 0.24, 0.03), Vector3(-0.70, 2.88, 0.0), coral_m, false)
	# Crisp Label3D comfortably framed on both front (+Z) & back (-Z) faces
	for sgn in [1.0, -1.0]:
		var lbl := Label3D.new()
		lbl.text = "单程汽艇冲刺\n休闲 360m · 进阶 490m\n[E] 选线开冲"
		lbl.font_size = 30
		lbl.line_spacing = 6.0
		lbl.pixel_size = 0.0040
		lbl.modulate = Color(1.0, 0.94, 0.78)
		lbl.outline_modulate = Color(0.04, 0.12, 0.18)
		lbl.outline_size = 8
		lbl.position = Vector3(0.0, 1.72, sgn * 0.082)
		lbl.rotation_degrees = Vector3(0.0, 0.0 if sgn > 0.0 else 180.0, 0.0)
		rs.add_child(lbl)
	_interactables.append({"type": "regatta", "pos": Vector3(REGATTA_BOARD_POS.x, 1.15, -0.35), "radius": 3.2, "label": "单程汽艇冲刺赛（休闲/进阶冲分）"})


func _set_bonfire(on: bool, silent := false) -> void:
	_bonfire_on = on
	if _bonfire_flame != null: _bonfire_flame.visible = on
	if _bonfire_light != null: _bonfire_light.visible = on
	if _bonfire_sparks != null: _bonfire_sparks.emitting = on
	if not silent: _show_toast("已点燃暖暖的沙滩篝火 🔥" if on else "已熄灭沙滩篝火")


# ---------- Procedural Fiberglass Hull Livery & Pennant Textures ----------

func _make_hull_material(skin_id: String) -> StandardMaterial3D:
	var w := 512; var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	match skin_id:
		"coral":
			# Glossy Sunset Coral-Red & Cream Chevron Racing Hull!
			for y in range(h):
				var v := float(y) / float(h)
				for x in range(w):
					var u := float(x) / float(w)
					var col := Color(0.97, 0.94, 0.89)
					var band := absf(v - 0.5)
					if band < 0.14:
						col = Color(0.93, 0.28, 0.22)
					elif band < 0.20:
						col = Color(0.99, 0.64, 0.26)
					elif band < 0.24:
						col = Color(0.14, 0.18, 0.24)
					# Dynamic side racing chevron slash
					if absf(fposmod(u * 2.5 + band * 1.4, 1.0) - 0.5) < 0.06 and band < 0.34 and u > 0.12 and u < 0.88:
						col = Color(0.99, 0.82, 0.32)
					img.set_pixel(x, y, col)
		"gold_star":
			# Midnight Sapphire Metallic Hull w/ Gilded Gold Racing Stripes & Specular Pinlines!
			for y in range(h):
				var v := float(y) / float(h)
				for x in range(w):
					var u := float(x) / float(w)
					var band := absf(v - 0.5)
					var col := Color(0.06, 0.11, 0.26).lerp(Color(0.13, 0.20, 0.42), 1.0 - minf(band * 2.0, 1.0))
					if band < 0.055 or (band > 0.13 and band < 0.165) or (band > 0.36 and band < 0.39):
						col = Color(0.99, 0.80, 0.32)
					elif u > 0.18 and u < 0.82 and absf(band - 0.26) < 0.015:
						col = Color(0.32, 0.90, 0.96)
					img.set_pixel(x, y, col)
		_:
			# Classic Marine White & Electric Ocean-Blue Racing Hull!
			for y in range(h):
				var v := float(y) / float(h)
				for x in range(w):
					var u := float(x) / float(w)
					var band := absf(v - 0.5)
					var col := Color(0.96, 0.97, 0.99)
					if band < 0.11:
						col = Color(0.08, 0.42, 0.78)
					elif band < 0.16:
						col = Color(0.18, 0.80, 0.92)
					elif band > 0.40:
						col = Color(0.12, 0.22, 0.34)
					if absf(fposmod(u * 2.0 + band * 1.1, 1.0) - 0.5) < 0.04 and band < 0.22 and u > 0.2 and u < 0.8:
						col = Color(0.98, 0.99, 1.0)
					img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.22 if skin_id != "gold_star" else 0.16
	m.metallic = 0.18 if skin_id != "gold_star" else 0.48
	m.clearcoat_enabled = true; m.clearcoat = 0.85; m.clearcoat_roughness = 0.12
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if skin_id == "gold_star":
		m.emission_enabled = true; m.emission_texture = tex; m.emission_energy_multiplier = 0.28
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _make_hull_accent_mat(skin_id: String) -> StandardMaterial3D:
	if skin_id == "coral":
		return _solid_mat(Color(0.93, 0.30, 0.22), 0.22, 0.28)
	elif skin_id == "gold_star":
		return _solid_mat(Color(0.96, 0.76, 0.26), 0.18, 0.82, Color(0.98, 0.78, 0.28), 0.25)
	return _solid_mat(Color(0.10, 0.46, 0.84), 0.22, 0.26)


func _make_pennant_material(skin_id: String) -> StandardMaterial3D:
	var w := 128; var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v := float(y) / float(h)
		for x in range(w):
			var u := float(x) / float(w)
			var col := Color(0.10, 0.56, 0.90)
			if u > 0.78: col = Color(0.98, 0.99, 1.0)
			if skin_id == "coral":
				col = Color(0.98, 0.68, 0.32) if v < 0.34 else (Color(0.98, 0.95, 0.88) if v < 0.67 else Color(0.92, 0.34, 0.26))
			elif skin_id == "gold_star":
				if u < 0.28: col = Color(0.98, 0.80, 0.28)
				elif u < 0.56: col = Color(0.94, 0.36, 0.34)
				elif u < 0.80: col = Color(0.24, 0.82, 0.84)
				else: col = Color(0.98, 0.96, 0.88)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new(); m.albedo_texture = tex; m.roughness = 0.50; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if skin_id == "gold_star":
		m.emission_enabled = true; m.emission_texture = tex; m.emission_energy_multiplier = 0.36
	return m


func _build_pennant_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(0.0, 0.20, 0.0))
	st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(0.0, -0.20, 0.0))
	st.set_uv(Vector2(1, 0.5)); st.add_vertex(Vector3(0.0, 0.0, 1.45))
	st.generate_normals()
	return st.commit()


func _make_wake_ribbon_texture() -> ImageTexture:
	var w := 128; var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v := float(y) / float(h - 1) # 0=stern, 1=far tail
		var fade_v := smoothstep(0.0, 0.08, v) * pow(1.0 - v, 1.25)
		var spread := lerpf(0.14, 0.38, v)
		for x in range(w):
			var u := float(x) / float(w - 1)
			var dx := absf(u - 0.5)
			var crest := exp(-pow((dx - spread) / (0.065 + v * 0.055), 2.0))
			var center_froth := exp(-pow(dx / (0.14 + v * 0.08), 2.0)) * 0.52
			var edge_soft := smoothstep(0.50, 0.38, dx)
			var a := clampf((crest * 0.78 + center_froth) * fade_v * edge_soft, 0.0, 0.72)
			img.set_pixel(x, y, Color(0.95, 0.99, 1.0, a))
	return ImageTexture.create_from_image(img)


# ---------- Playable Sculpted Deep-V Sport Motorboat w/ Twin Jet Outboards & Nitro Boost ----------

func _build_speedboat_hull_mesh() -> ArrayMesh:
	# Cross-sections from stern (z=+3.05) to razor-sharp flared bow (z=-4.15)
	# Each station: [z, half_w_top, half_w_chine, y_gunwale, y_chine, y_keel]
	var stations := [
		[ 3.05, 1.18, 1.04, 0.90, 0.16, -0.14],
		[ 1.65, 1.28, 1.10, 0.94, 0.12, -0.20],
		[ 0.15, 1.30, 1.06, 0.98, 0.12, -0.22],
		[-1.35, 1.14, 0.86, 1.04, 0.18, -0.16],
		[-2.75, 0.68, 0.42, 1.12, 0.28, -0.02],
		[-4.15, 0.06, 0.02, 1.22, 0.52,  0.40],
	]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
		st.set_uv(ua); st.add_vertex(a); st.set_uv(ub); st.add_vertex(b); st.set_uv(uc); st.add_vertex(c)
		st.set_uv(ua); st.add_vertex(a); st.set_uv(uc); st.add_vertex(c); st.set_uv(ud); st.add_vertex(d)
	for i in range(stations.size() - 1):
		var s0: Array = stations[i]; var s1: Array = stations[i + 1]
		var z0 := float(s0[0]); var z1 := float(s1[0])
		var u0 := float(i) / float(stations.size() - 1)
		var u1 := float(i + 1) / float(stations.size() - 1)
		var gt0 := float(s0[1]); var ch0 := float(s0[2]); var yg0 := float(s0[3]); var yc0 := float(s0[4]); var yk0 := float(s0[5])
		var gt1 := float(s1[1]); var ch1 := float(s1[2]); var yg1 := float(s1[3]); var yc1 := float(s1[4]); var yk1 := float(s1[5])
		# Starboard side (gunwale -> chine -> keel)
		var sg0 := Vector3(gt0, yg0, z0); var sg1 := Vector3(gt1, yg1, z1)
		var sc0 := Vector3(ch0, yc0, z0); var sc1 := Vector3(ch1, yc1, z1)
		var k0 := Vector3(0.0, yk0, z0);  var k1 := Vector3(0.0, yk1, z1)
		add_quad.call(sg0, sc0, sc1, sg1, Vector2(u0, 0.25), Vector2(u0, 0.72), Vector2(u1, 0.72), Vector2(u1, 0.25))
		add_quad.call(sc0, k0, k1, sc1, Vector2(u0, 0.72), Vector2(u0, 0.96), Vector2(u1, 0.96), Vector2(u1, 0.72))
		# Port side (mirror -X)
		var pg0 := Vector3(-gt0, yg0, z0); var pg1 := Vector3(-gt1, yg1, z1)
		var pc0 := Vector3(-ch0, yc0, z0); var pc1 := Vector3(-ch1, yc1, z1)
		add_quad.call(pg1, pc1, pc0, pg0, Vector2(u1, 0.25), Vector2(u1, 0.72), Vector2(u0, 0.72), Vector2(u0, 0.25))
		add_quad.call(pc1, k1, k0, pc0, Vector2(u1, 0.72), Vector2(u1, 0.96), Vector2(u0, 0.96), Vector2(u0, 0.72))
	# Close stern transom at z=+3.05
	var st_r: Array = stations[0]
	var zt := float(st_r[0]); var gtw := float(st_r[1]); var chw := float(st_r[2]); var ygt := float(st_r[3]); var yct := float(st_r[4]); var ykt := float(st_r[5])
	var tl := Vector3(-gtw, ygt, zt); var tr := Vector3(gtw, ygt, zt)
	var cl := Vector3(-chw, yct, zt); var cr := Vector3(chw, yct, zt)
	var kt := Vector3(0.0, ykt, zt)
	add_quad.call(tl, tr, cr, cl, Vector2(0.0, 0.2), Vector2(1.0, 0.2), Vector2(1.0, 0.75), Vector2(0.0, 0.75))
	st.set_uv(Vector2(0.0, 0.75)); st.add_vertex(cl); st.set_uv(Vector2(1.0, 0.75)); st.add_vertex(cr); st.set_uv(Vector2(0.5, 0.98)); st.add_vertex(kt)
	st.generate_normals()
	return st.commit()


func _build_foredeck_mesh() -> ArrayMesh:
	# Sleek curved fiberglass racing bow deck sealing from windshield (z=-0.10) to pointed nose (z=-4.15)
	var stations := [
		[-0.10, 1.26, 0.98],
		[-1.35, 1.12, 1.07],
		[-2.75, 0.67, 1.16],
		[-4.15, 0.06, 1.22],
	]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(stations.size() - 1):
		var s0: Array = stations[i]; var s1: Array = stations[i + 1]
		var z0 := float(s0[0]); var w0 := float(s0[1]); var y0 := float(s0[2])
		var z1 := float(s1[0]); var w1 := float(s1[1]); var y1 := float(s1[2])
		var crown0 := 0.14 if i < 2 else 0.07
		var crown1 := 0.14 if i < 1 else (0.07 if i < 2 else 0.01)
		var u0 := float(i) / float(stations.size() - 1); var u1 := float(i + 1) / float(stations.size() - 1)
		var l0 := Vector3(-w0, y0, z0); var c0 := Vector3(0.0, y0 + crown0, z0); var r0 := Vector3(w0, y0, z0)
		var l1 := Vector3(-w1, y1, z1); var c1 := Vector3(0.0, y1 + crown1, z1); var r1 := Vector3(w1, y1, z1)
		st.set_uv(Vector2(u0, 0.05)); st.add_vertex(l0); st.set_uv(Vector2(u0, 0.50)); st.add_vertex(c0); st.set_uv(Vector2(u1, 0.50)); st.add_vertex(c1)
		st.set_uv(Vector2(u0, 0.05)); st.add_vertex(l0); st.set_uv(Vector2(u1, 0.50)); st.add_vertex(c1); st.set_uv(Vector2(u1, 0.05)); st.add_vertex(l1)
		st.set_uv(Vector2(u0, 0.50)); st.add_vertex(c0); st.set_uv(Vector2(u0, 0.95)); st.add_vertex(r0); st.set_uv(Vector2(u1, 0.95)); st.add_vertex(r1)
		st.set_uv(Vector2(u0, 0.50)); st.add_vertex(c0); st.set_uv(Vector2(u1, 0.95)); st.add_vertex(r1); st.set_uv(Vector2(u1, 0.50)); st.add_vertex(c1)
	st.generate_normals()
	return st.commit()


func _build_motorboat() -> void:
	_boat_root = Node3D.new(); _boat_root.name = "SportMotorboat"; _boat_root.position = _boat_pos; add_child(_boat_root)
	for sk in ["classic", "coral", "gold_star"]:
		_sail_mats[sk] = _make_hull_material(sk)
		_hull_accent_mats[sk] = _make_hull_accent_mat(sk)
		_pennant_mats[sk] = _make_pennant_material(sk)
	_trim_mat = _solid_mat(Color(0.10, 0.46, 0.84), 0.22, 0.28)
	var white_fib := _solid_mat(Color(0.95, 0.96, 0.98), 0.24, 0.14)
	var dark_eva := _solid_mat(Color(0.15, 0.18, 0.22), 0.78, 0.04)
	var teak_m := _pbr_mat("pier_wood_albedo.png", "pier_wood_normal.png", "pier_wood_rough.png", Vector2(2.0, 2.0), 0.56)
	var chrome_m := _solid_mat(Color(0.86, 0.90, 0.94), 0.16, 0.92)
	var obsidian_m := _solid_mat(Color(0.09, 0.11, 0.15), 0.26, 0.45)
	var leather_m := _solid_mat(Color(0.92, 0.93, 0.95), 0.62)
	var glass_m := _solid_mat(Color(0.14, 0.44, 0.58), 0.08, 0.18, Color(0.10, 0.34, 0.46), 0.20, 0.52)
	glass_m.cull_mode = BaseMaterial3D.CULL_DISABLED

	# 1. Sculpted Deep-V Fiberglass Hull & Flared Racing Foredeck!
	_boat_hull_mi = MeshInstance3D.new(); _boat_hull_mi.mesh = _build_speedboat_hull_mesh()
	_boat_hull_mi.material_override = _sail_mats["classic"]
	_boat_hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; _boat_root.add_child(_boat_hull_mi)
	_boat_foredeck_mi = MeshInstance3D.new(); _boat_foredeck_mi.mesh = _build_foredeck_mesh()
	_boat_foredeck_mi.material_override = _sail_mats["classic"]
	_boat_foredeck_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; _boat_root.add_child(_boat_foredeck_mi)

	# Crisp side gunwale coaming pads + recessed cockpit deck + rear swim platform
	_add_box(_boat_root, Vector3(2.26, 0.10, 3.00), Vector3(0.0, 0.56, 1.48), dark_eva, true)
	for sx in [-1.14, 1.14]:
		_add_box(_boat_root, Vector3(0.24, 0.16, 3.12), Vector3(sx, 0.96, 1.46), white_fib, true)
		_add_box(_boat_root, Vector3(0.08, 0.06, 3.14), Vector3(sx + (0.12 if sx > 0 else -0.12), 1.00, 1.46), chrome_m, false)
	# Rear teak swim platform extending past transom
	_add_box(_boat_root, Vector3(2.28, 0.14, 0.72), Vector3(0.0, 0.44, 3.36), teak_m, true)

	# 2. Center Helm Console, Tilted Sport Steering Wheel & Dynamic Throttle Lever!
	_add_box(_boat_root, Vector3(0.92, 0.68, 0.56), Vector3(0.0, 0.90, 0.34), white_fib, true)
	_add_box(_boat_root, Vector3(0.96, 0.08, 0.62), Vector3(0.0, 1.24, 0.36), obsidian_m, false)
	_dash_screen_mat = _solid_mat(Color(0.22, 0.88, 1.0), 0.12, 0.0, Color(0.18, 0.84, 1.0), 1.35)
	_add_box(_boat_root, Vector3(0.68, 0.19, 0.04), Vector3(0.0, 1.18, 0.61), _dash_screen_mat, false, Vector3(-28, 0, 0))
	# Sport 3-spoke steering wheel tilted toward skipper!
	_boat_helm = Node3D.new(); _boat_helm.position = Vector3(0.0, 1.18, 0.74); _boat_helm.rotation_degrees = Vector3(-22, 0, 0); _boat_root.add_child(_boat_helm)
	var wm := TorusMesh.new(); wm.inner_radius = 0.20; wm.outer_radius = 0.25; wm.rings = 20
	var wmi := MeshInstance3D.new(); wmi.mesh = wm; wmi.material_override = obsidian_m; wmi.rotation_degrees = Vector3(90, 0, 0); _boat_helm.add_child(wmi)
	_add_cyl(_boat_helm, 0.05, 0.06, 0.12, Vector3(0, 0, -0.05), chrome_m, 10, false, Vector3(90, 0, 0))
	for sa in [0.0, 120.0, 240.0]:
		_add_box(_boat_helm, Vector3(0.036, 0.42, 0.032), Vector3.ZERO, chrome_m, false, Vector3(0, 0, sa))
	# Throttle control box & animated forward-rocking lever!
	_add_box(_boat_root, Vector3(0.14, 0.16, 0.28), Vector3(0.54, 1.06, 0.56), obsidian_m, false)
	_throttle_lever = Node3D.new(); _throttle_lever.position = Vector3(0.54, 1.12, 0.56); _boat_root.add_child(_throttle_lever)
	_add_cyl(_throttle_lever, 0.016, 0.018, 0.26, Vector3(0, 0.13, 0), chrome_m, 8, false)
	_add_box(_throttle_lever, Vector3(0.12, 0.05, 0.05), Vector3(0, 0.27, 0), _trim_mat, false)

	# Sleek Rear Racing Sunpad Bench & Sporty Bolster Backrest (well behind skipper at z=1.22!)
	_add_box(_boat_root, Vector3(1.94, 0.28, 0.72), Vector3(0.0, 0.78, 2.52), leather_m, true)
	_add_box(_boat_root, Vector3(1.96, 0.12, 0.14), Vector3(0.0, 0.94, 2.86), _trim_mat, false)
	_add_box(_boat_root, Vector3(1.88, 0.34, 0.16), Vector3(0.0, 0.96, 2.12), leather_m, true)
	# Twin sporty side bolster armrests flanking skipper
	for sx in [-0.74, 0.74]:
		_add_box(_boat_root, Vector3(0.32, 0.22, 0.68), Vector3(sx, 0.78, 1.24), obsidian_m, false)
		_add_box(_boat_root, Vector3(0.28, 0.10, 0.64), Vector3(sx, 0.92, 1.24), _trim_mat, false)

	# 3. Wrap-Around Smoked Tinted Sport Windshield w/ Brushed Chrome Frame!
	_add_box(_boat_root, Vector3(1.96, 0.48, 0.05), Vector3(0.0, 1.22, -0.02), glass_m, false, Vector3(-34, 0, 0))
	_add_box(_boat_root, Vector3(2.02, 0.045, 0.065), Vector3(0.0, 1.43, 0.13), chrome_m, false)
	for sx in [-1.04, 1.04]:
		var side_w := _add_box(_boat_root, Vector3(0.045, 0.42, 0.92), Vector3(sx, 1.20, 0.46), glass_m, false, Vector3(0, 0, -14 if sx < 0 else 14))
		side_w.rotation_degrees.x = -6.0
		_add_segment_bar(_boat_root, Vector3(sx * 0.97, 1.43, 0.13), Vector3(sx * 1.02, 1.06, 0.92), 0.026, chrome_m, 6)

	# 4. Sleek Twin-Leg Radar Arch / Wake Tower + Nav Lights + Trailing Racing Pennant!
	for sx in [-1.08, 1.08]:
		_add_segment_bar(_boat_root, Vector3(sx, 1.02, 1.88), Vector3(sx * 0.94, 2.38, 1.28), 0.075, white_fib, 8)
		_add_segment_bar(_boat_root, Vector3(sx, 1.02, 1.44), Vector3(sx * 0.94, 2.38, 1.28), 0.045, chrome_m, 8)
	_boat_arch_accent_mi = _add_box(_boat_root, Vector3(2.12, 0.14, 0.34), Vector3(0.0, 2.40, 1.28), _hull_accent_mats["classic"], true)
	# Port red & Starboard green navigation lights + white masthead beacon
	_add_cyl(_boat_root, 0.045, 0.045, 0.09, Vector3(-0.98, 2.49, 1.22), _solid_mat(Color(1.0, 0.22, 0.18), 0.1, 0.0, Color(1.0, 0.22, 0.18), 2.4), 8, false)
	_add_cyl(_boat_root, 0.045, 0.045, 0.09, Vector3(0.98, 2.49, 1.22), _solid_mat(Color(0.18, 1.0, 0.44), 0.1, 0.0, Color(0.18, 1.0, 0.44), 2.4), 8, false)
	_add_cyl(_boat_root, 0.025, 0.025, 0.46, Vector3(0.0, 2.68, 1.28), chrome_m, 6, false)
	_boat_pennant = MeshInstance3D.new()
	_boat_pennant.mesh = _build_pennant_mesh()
	_boat_pennant.material_override = _pennant_mats["classic"]
	_boat_pennant.position = Vector3(0.0, 2.74, 1.30)
	_boat_pennant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boat_root.add_child(_boat_pennant)

	# 5. Twin Swiveling Transom Outboard / Jet Drives w/ Triple-Layer Explosive Nitro Flame Plumes!
	_jet_glow_mat = _solid_mat(Color(0.18, 0.90, 1.0), 0.06, 0.0, Color(0.08, 0.84, 1.0), 2.4)
	_jet_flame_mat = _solid_mat(Color(0.10, 0.80, 1.0), 0.04, 0.0, Color(0.06, 0.72, 1.0), 5.4, 0.88)
	var flame_mid_m := _solid_mat(Color(0.32, 0.96, 1.0), 0.04, 0.0, Color(0.18, 0.92, 1.0), 6.0, 0.90)
	var flame_core_m := _solid_mat(Color(1.0, 0.92, 0.56), 0.04, 0.0, Color(1.0, 0.78, 0.24), 6.8, 0.95)
	var eng_parts := []
	for sgn in [-1.0, 1.0]:
		var en := Node3D.new(); en.position = Vector3(sgn * 0.56, 0.62, 3.22); _boat_root.add_child(en)
		_add_box(en, Vector3(0.44, 0.72, 0.62), Vector3(0, 0.24, 0.12), obsidian_m, true)
		var cap := _add_box(en, Vector3(0.46, 0.18, 0.64), Vector3(0, 0.62, 0.10), _hull_accent_mats["classic"], true)
		_add_cyl(en, 0.14, 0.16, 0.64, Vector3(0, -0.22, 0.16), obsidian_m, 10, true)
		# Glowing rear jet exhaust nozzle ring!
		var noz_t := TorusMesh.new(); noz_t.inner_radius = 0.095; noz_t.outer_radius = 0.145; noz_t.rings = 16
		var noz_mi := MeshInstance3D.new(); noz_mi.mesh = noz_t; noz_mi.material_override = _jet_glow_mat
		noz_mi.position = Vector3(0, 0.08, 0.44); noz_mi.rotation_degrees = Vector3(90, 0, 0); en.add_child(noz_mi)
		# Dynamic Triple-Layer Nitro Exhaust Flame Cone (outer cyan + bright aqua + golden-white plasma core!)
		var f_grp := Node3D.new(); f_grp.position = Vector3(0, 0.08, 0.46); f_grp.visible = false; en.add_child(f_grp)
		var fc := CylinderMesh.new(); fc.top_radius = 0.22; fc.bottom_radius = 0.015; fc.height = 2.95; fc.radial_segments = 12
		var fmi := MeshInstance3D.new(); fmi.mesh = fc; fmi.material_override = _jet_flame_mat
		fmi.position = Vector3(0, 0.0, 1.48); fmi.rotation_degrees = Vector3(90, 0, 0)
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f_grp.add_child(fmi)
		var fm2 := CylinderMesh.new(); fm2.top_radius = 0.15; fm2.bottom_radius = 0.012; fm2.height = 2.15; fm2.radial_segments = 12
		var fm2i := MeshInstance3D.new(); fm2i.mesh = fm2; fm2i.material_override = flame_mid_m
		fm2i.position = Vector3(0, 0.0, 1.08); fm2i.rotation_degrees = Vector3(90, 0, 0)
		fm2i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f_grp.add_child(fm2i)
		var fci := CylinderMesh.new(); fci.top_radius = 0.09; fci.bottom_radius = 0.01; fci.height = 1.45; fci.radial_segments = 10
		var fcmi := MeshInstance3D.new(); fcmi.mesh = fci; fcmi.material_override = flame_core_m
		fcmi.position = Vector3(0, 0.0, 0.72); fcmi.rotation_degrees = Vector3(90, 0, 0)
		fcmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f_grp.add_child(fcmi)
		eng_parts.append({"n": en, "cap": cap, "fl": f_grp})
	_outboard_l = eng_parts[0]["n"]; _outboard_cap_l = eng_parts[0]["cap"]; _jet_flame_l = eng_parts[0]["fl"]
	_outboard_r = eng_parts[1]["n"]; _outboard_cap_r = eng_parts[1]["cap"]; _jet_flame_r = eng_parts[1]["fl"]
	_boost_light = _add_light(_boat_root, Vector3(0.0, 0.95, 4.35), Color(0.28, 0.94, 1.0), 0.0, 22.0)

	# 6. Dual Sleek Bow LED Headlights (bright especially on 曜夜鎏金艇!)
	_bow_lantern_node = Node3D.new(); _bow_lantern_node.position = Vector3(0.0, 0.96, -3.55); _boat_root.add_child(_bow_lantern_node)
	_bow_lantern_bulb_mat = _solid_mat(Color(0.92, 0.98, 1.0), 0.10, 0.0, Color(0.76, 0.94, 1.0), 1.0)
	for sx in [-0.34, 0.34]:
		_add_box(_bow_lantern_node, Vector3(0.24, 0.08, 0.16), Vector3(sx, 0.0, 0.0), _bow_lantern_bulb_mat, false)
	_bow_lantern_light = _add_light(_bow_lantern_node, Vector3(0, 0.10, -0.45), Color(0.92, 0.96, 1.0), 0.6, 22.0)

	# 7. World-Space Wake, Dual Rooster-Tails, Bow Spray & Dramatic Drift Water-Curtain / Foam Arcs / Sparks!
	var wl := _make_wake_emitter(Vector3(-1.02, 0.08, 3.45), 72, 1.75, 1.18)
	_wake_l = wl["p"]; _wake_l_mat = wl["pm"]
	var wr := _make_wake_emitter(Vector3(1.02, 0.08, 3.45), 72, 1.75, 1.18)
	_wake_r = wr["p"]; _wake_r_mat = wr["pm"]
	_rooster_l = _make_rooster_emitter(Vector3(-0.56, 0.20, 3.92))
	_rooster_r = _make_rooster_emitter(Vector3(0.56, 0.20, 3.92))
	_spray_l = _make_spray_emitter(Vector3(-1.18, 0.26, -1.25), -1.0)
	_spray_r = _make_spray_emitter(Vector3(1.18, 0.26, -1.25), 1.0)
	_drift_fan_l = _make_drift_fan_emitter(Vector3(-1.26, 0.16, 1.85), -1.0)
	_drift_fan_r = _make_drift_fan_emitter(Vector3(1.26, 0.16, 1.85), 1.0)
	_drift_foam_l = _make_drift_foam_emitter(Vector3(-1.18, 0.06, 2.75))
	_drift_foam_r = _make_drift_foam_emitter(Vector3(1.18, 0.06, 2.75))
	_drift_spark_l = _make_drift_spark_emitter(Vector3(-1.28, 0.24, 2.25), -1.0)
	_drift_spark_r = _make_drift_spark_emitter(Vector3(1.28, 0.24, 2.25), 1.0)
	# Sweeping feathered arcing water-curtain spray wings flaring off the outer chine during hard drifts!
	_drift_wing_mat = StandardMaterial3D.new()
	_drift_wing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_drift_wing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drift_wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_drift_wing_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_drift_wing_mat.albedo_texture = _make_drift_wing_texture()
	_drift_wing_l = _build_drift_wing_mesh(-1.0)
	_drift_wing_r = _build_drift_wing_mesh(1.0)

	# Dynamic feathered twin V-foam trailing ribbon behind transom!
	var w_st := SurfaceTool.new(); w_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	w_st.set_uv(Vector2(0.0, 0.0)); w_st.add_vertex(Vector3(-1.95, 0.0, 0.0))
	w_st.set_uv(Vector2(1.0, 0.0)); w_st.add_vertex(Vector3(1.95, 0.0, 0.0))
	w_st.set_uv(Vector2(0.0, 1.0)); w_st.add_vertex(Vector3(-6.2, 0.0, 19.5))
	w_st.set_uv(Vector2(1.0, 0.0)); w_st.add_vertex(Vector3(1.95, 0.0, 0.0))
	w_st.set_uv(Vector2(1.0, 1.0)); w_st.add_vertex(Vector3(6.2, 0.0, 19.5))
	w_st.set_uv(Vector2(0.0, 1.0)); w_st.add_vertex(Vector3(-6.2, 0.0, 19.5))
	w_st.generate_normals()
	_wake_ribbon_mat = StandardMaterial3D.new()
	_wake_ribbon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wake_ribbon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wake_ribbon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wake_ribbon_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_wake_ribbon_mat.albedo_texture = _make_wake_ribbon_texture()
	_wake_ribbon = MeshInstance3D.new(); _wake_ribbon.mesh = w_st.commit(); _wake_ribbon.material_override = _wake_ribbon_mat
	_wake_ribbon.position = Vector3(0.0, 0.06, 3.20); _wake_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boat_root.add_child(_wake_ribbon)

	# Expanding acoustic boat horn ripple ring & Nitro Ignition Shockwave Ring!
	var htm := TorusMesh.new(); htm.inner_radius = 1.6; htm.outer_radius = 1.95; htm.rings = 32
	_horn_ring = MeshInstance3D.new(); _horn_ring.mesh = htm
	_horn_ring.material_override = _solid_mat(Color(1.0, 0.95, 0.78), 0.2, 0.0, Color(1.0, 0.88, 0.56), 1.8, 0.0)
	_horn_ring.position = Vector3(0, 0.25, -2.0); _horn_ring.visible = false; _horn_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_horn_ring)
	var btm := TorusMesh.new(); btm.inner_radius = 0.85; btm.outer_radius = 1.18; btm.rings = 32
	_boost_ring = MeshInstance3D.new(); _boost_ring.mesh = btm
	_boost_ring.material_override = _solid_mat(Color(0.32, 0.98, 1.0), 0.1, 0.0, Color(0.20, 0.92, 1.0), 3.6, 0.0)
	_boost_ring.visible = false; _boost_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_boost_ring)


func _make_drift_wing_texture() -> ImageTexture:
	var w := 128; var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v := float(y) / float(h - 1) # 0=hull base, 1=outer crest
		var arch := sin(v * PI)
		for x in range(w):
			var u := float(x) / float(w - 1) # 0=forward edge, 1=rear tail
			var streak := 0.72 + 0.28 * sin(u * 26.0 + v * 9.0)
			var fade_u := smoothstep(0.0, 0.16, u) * pow(1.0 - u, 0.95)
			var fade_v := smoothstep(0.0, 0.12, v) * pow(1.0 - v, 0.65)
			var a := clampf((arch * 0.85 + 0.15) * streak * fade_u * fade_v * 0.88, 0.0, 0.82)
			var col := Color(0.72, 0.99, 1.0).lerp(Color(1.0, 1.0, 1.0), v * 0.75)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)


func _build_drift_wing_mesh(side_sgn: float) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 8; var cols := 10
	for i in range(rows):
		var v0 := float(i) / float(rows); var v1 := float(i + 1) / float(rows)
		for j in range(cols):
			var u0 := float(j) / float(cols); var u1 := float(j + 1) / float(cols)
			var p00 := Vector3(side_sgn * (1.05 + v0 * 6.4 + u0 * 1.8), 0.12 + sin(v0 * PI) * (2.45 + u0 * 1.35), -0.8 + u0 * 8.6 + v0 * 4.0)
			var p10 := Vector3(side_sgn * (1.05 + v0 * 6.4 + u1 * 1.8), 0.12 + sin(v0 * PI) * (2.45 + u1 * 1.35), -0.8 + u1 * 8.6 + v0 * 4.0)
			var p01 := Vector3(side_sgn * (1.05 + v1 * 6.4 + u0 * 1.8), 0.12 + sin(v1 * PI) * (2.45 + u0 * 1.35), -0.8 + u0 * 8.6 + v1 * 4.0)
			var p11 := Vector3(side_sgn * (1.05 + v1 * 6.4 + u1 * 1.8), 0.12 + sin(v1 * PI) * (2.45 + u1 * 1.35), -0.8 + u1 * 8.6 + v1 * 4.0)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
	st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = _drift_wing_mat
	mi.visible = false; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boat_root.add_child(mi); return mi


func _make_drift_fan_emitter(local_pos: Vector3, side_sgn: float) -> GPUParticles3D:
	# Huge arcing white-aqua water curtain blasting sideways when whipping the stern!
	var p := GPUParticles3D.new(); p.position = local_pos; p.amount = 110; p.lifetime = 0.48; p.emitting = false; p.local_coords = false
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(0.22, 0.14, 1.25)
	pm.direction = Vector3(side_sgn * 1.20, 0.68, 0.55); pm.spread = 18.0; pm.gravity = Vector3(0, -11.5, 0)
	pm.initial_velocity_min = 6.0; pm.initial_velocity_max = 10.5
	pm.scale_min = 0.55; pm.scale_max = 1.05
	p.process_material = pm
	var grad := Gradient.new(); grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	grad.colors = PackedColorArray([Color(0.95, 1.0, 1.0, 0.48), Color(0.68, 0.96, 1.0, 0.20), Color(0.88, 0.99, 1.0, 0.0)])
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.98, 0.5); gt.width = 48; gt.height = 48
	var qm := QuadMesh.new(); qm.size = Vector2(0.68, 0.68)
	var fm := StandardMaterial3D.new(); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.albedo_texture = gt
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = fm; p.draw_pass_1 = qm; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boat_root.add_child(p); return p


func _make_drift_foam_emitter(local_pos: Vector3) -> GPUParticles3D:
	# Dense overlapping turquoise-white S-drift wake trail painted across the water!
	var p := GPUParticles3D.new(); p.position = local_pos; p.amount = 140; p.lifetime = 0.72; p.emitting = false; p.local_coords = false
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.24
	pm.direction = Vector3(0.0, 0.02, 1.0); pm.spread = 8.0; pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.4; pm.initial_velocity_max = 0.9
	pm.scale_min = 0.65; pm.scale_max = 1.15
	p.process_material = pm
	var grad := Gradient.new(); grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([Color(0.58, 1.0, 0.96, 0.34), Color(0.84, 0.99, 1.0, 0.14), Color(0.92, 0.99, 1.0, 0.0)])
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.98, 0.5); gt.width = 48; gt.height = 48
	var qm := QuadMesh.new(); qm.size = Vector2(0.82, 0.82)
	var fm := StandardMaterial3D.new(); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.albedo_texture = gt
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = fm; p.draw_pass_1 = qm; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boat_root.add_child(p); return p


func _make_drift_spark_emitter(local_pos: Vector3, side_sgn: float) -> GPUParticles3D:
	# Energetic golden-cyan drift-charge sparks flying off the outside chine during power-slides!
	var p := GPUParticles3D.new(); p.position = local_pos; p.amount = 24; p.lifetime = 0.42; p.emitting = false; p.local_coords = false
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.18
	pm.direction = Vector3(side_sgn * 0.95, 0.52, 0.65); pm.spread = 28.0; pm.gravity = Vector3(0, -5.5, 0)
	pm.initial_velocity_min = 4.2; pm.initial_velocity_max = 8.4
	p.process_material = pm
	var sm := SphereMesh.new(); sm.radius = 0.065; sm.height = 0.13
	sm.material = _solid_mat(Color(1.0, 0.90, 0.34), 0.1, 0.0, Color(1.0, 0.80, 0.22), 4.5)
	p.draw_pass_1 = sm; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boat_root.add_child(p); return p


func _make_rooster_emitter(local_pos: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.position = local_pos; p.amount = 42; p.lifetime = 0.78; p.emitting = false; p.local_coords = false
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.16
	pm.direction = Vector3(0.0, 0.36, 1.0); pm.spread = 13.0; pm.gravity = Vector3(0, -6.5, 0)
	pm.initial_velocity_min = 4.8; pm.initial_velocity_max = 9.0
	pm.scale_min = 0.58; pm.scale_max = 1.35
	p.process_material = pm
	var grad := Gradient.new(); grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	grad.colors = PackedColorArray([Color(0.84, 0.99, 1.0, 0.62), Color(0.94, 0.99, 1.0, 0.26), Color(0.94, 0.99, 1.0, 0.0)])
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.98, 0.5); gt.width = 40; gt.height = 40
	var qm := QuadMesh.new(); qm.size = Vector2(0.72, 0.72)
	var fm := StandardMaterial3D.new(); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.albedo_texture = gt
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = fm; p.draw_pass_1 = qm; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boat_root.add_child(p); return p


func _make_wake_emitter(local_pos: Vector3, amount := 48, life := 1.45, quad_sz := 1.05) -> Dictionary:
	var p := GPUParticles3D.new(); p.position = local_pos; p.amount = amount; p.lifetime = life; p.emitting = false; p.local_coords = false
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.24
	pm.direction = Vector3(0, 0.04, 1); pm.spread = 14.0; pm.gravity = Vector3(0, -0.15, 0)
	pm.initial_velocity_min = 0.8; pm.initial_velocity_max = 2.0
	pm.scale_min = 0.55; pm.scale_max = 1.15
	p.process_material = pm
	var grad := Gradient.new(); grad.offsets = PackedFloat32Array([0.0, 0.38, 1.0])
	grad.colors = PackedColorArray([Color(0.95, 0.99, 1.0, 0.34), Color(0.92, 0.98, 1.0, 0.14), Color(0.92, 0.98, 1.0, 0.0)])
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.98, 0.5); gt.width = 48; gt.height = 48
	var qm := QuadMesh.new(); qm.size = Vector2(quad_sz, quad_sz)
	var fm := StandardMaterial3D.new(); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.albedo_texture = gt
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = fm; p.draw_pass_1 = qm; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boat_root.add_child(p)
	return {"p": p, "pm": pm}


func _make_spray_emitter(local_pos: Vector3, side_sgn: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.position = local_pos; p.amount = 30; p.lifetime = 0.58; p.emitting = false
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(0.14, 0.10, 0.65)
	pm.direction = Vector3(side_sgn * 0.72, 0.48, 0.58); pm.spread = 22.0; pm.gravity = Vector3(0, -6.2, 0)
	pm.initial_velocity_min = 1.8; pm.initial_velocity_max = 3.8
	p.process_material = pm
	var grad := Gradient.new(); grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(0.96, 1.0, 1.0, 0.46), Color(0.94, 0.99, 1.0, 0.18), Color(0.94, 0.99, 1.0, 0.0)])
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.98, 0.5); gt.width = 32; gt.height = 32
	var qm := QuadMesh.new(); qm.size = Vector2(0.52, 0.52)
	var fm := StandardMaterial3D.new(); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.albedo_texture = gt
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = fm; p.draw_pass_1 = qm; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boat_root.add_child(p); return p


# ---------- Forward Speed-Rush Airflow Lines (NO natural wind! Only active at high speed / boost!) ----------

func _build_speed_lines() -> void:
	_speed_lines = GPUParticles3D.new(); _speed_lines.name = "BoatSpeedLines"
	_speed_lines.position = Vector3(_boat_pos.x, 2.0, _boat_pos.z)
	_speed_lines.amount = 28; _speed_lines.lifetime = 0.55; _speed_lines.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(11.0, 2.4, 8.0)
	pm.direction = Vector3(0.0, 0.0, 1.0); pm.spread = 1.5; pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 24.0; pm.initial_velocity_max = 36.0
	_speed_line_mat = pm
	_speed_lines.process_material = pm
	var bm := BoxMesh.new(); bm.size = Vector3(0.024, 0.018, 2.8)
	bm.material = _solid_mat(Color(0.76, 0.98, 1.0), 0.1, 0.0, Color(0.52, 0.96, 1.0), 1.0, 0.24)
	_speed_lines.draw_pass_1 = bm; _speed_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_speed_lines)


# ---------- Sea Activities: 6 Buoy Gates, 4 Fish Schools, 5 Drift Bottles ----------

func _build_nautical_buoy(parent: Node3D, local_pos: Vector3, body_mat: Material, lens_mat: Material, halo_mat: Material, white_mat: Material, iron_mat: Material, brass_mat: Material, foam_mat: Material) -> Node3D:
	var b := Node3D.new(); b.position = local_pos; parent.add_child(b)
	# Gentle waterline foam collar
	var fm := TorusMesh.new(); fm.inner_radius = 0.86; fm.outer_radius = 1.18; fm.rings = 20; fm.ring_segments = 6
	var fmi := MeshInstance3D.new(); fmi.mesh = fm; fmi.material_override = foam_mat
	fmi.position.y = 0.04; fmi.scale = Vector3(1.0, 0.16, 1.0); fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.add_child(fmi)
	# Weighted steel marine hull skirt, painted stripe & riveted fender collar
	_add_cyl(b, 0.86, 0.72, 0.52, Vector3(0.0, 0.18, 0.0), body_mat, 14, true)
	_add_cyl(b, 0.92, 0.92, 0.14, Vector3(0.0, 0.48, 0.0), iron_mat, 14, false)
	_add_cyl(b, 0.62, 0.84, 0.56, Vector3(0.0, 0.82, 0.0), body_mat, 14, true)
	_add_cyl(b, 0.72, 0.78, 0.22, Vector3(0.0, 0.78, 0.0), white_mat, 14, false)
	_add_cyl(b, 0.62, 0.62, 0.09, Vector3(0.0, 1.12, 0.0), iron_mat, 14, false)
	# Tapered 4-legged steel lattice tower + horizontal collar braces
	for li in range(4):
		var la := float(li) * TAU / 4.0 + PI * 0.25
		_add_segment_bar(b, Vector3(cos(la) * 0.46, 1.14, sin(la) * 0.46), Vector3(cos(la) * 0.21, 3.00, sin(la) * 0.21), 0.036, body_mat, 6)
	for cy_r in [Vector2(1.76, 0.37), Vector2(2.42, 0.29)]:
		var tm := TorusMesh.new(); tm.inner_radius = cy_r.y - 0.03; tm.outer_radius = cy_r.y + 0.025; tm.rings = 16
		var cmi := MeshInstance3D.new(); cmi.mesh = tm; cmi.material_override = white_mat
		cmi.position.y = cy_r.x; cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.add_child(cmi)
	# Top service gallery platform, brass Fresnel beacon housing & copper dome cap
	_add_cyl(b, 0.34, 0.28, 0.12, Vector3(0.0, 3.04, 0.0), iron_mat, 10, false)
	_add_cyl(b, 0.22, 0.24, 0.10, Vector3(0.0, 3.14, 0.0), brass_mat, 10, false)
	_add_cyl(b, 0.20, 0.20, 0.42, Vector3(0.0, 3.38, 0.0), lens_mat, 10, false)
	for ci in range(4):
		var ca := float(ci) * TAU / 4.0
		_add_segment_bar(b, Vector3(cos(ca) * 0.23, 3.16, sin(ca) * 0.23), Vector3(cos(ca) * 0.23, 3.60, sin(ca) * 0.23), 0.016, brass_mat, 4)
	_add_cyl(b, 0.04, 0.30, 0.20, Vector3(0.0, 3.68, 0.0), brass_mat, 10, false)
	_add_cyl(b, 0.015, 0.025, 0.36, Vector3(0.0, 3.92, 0.0), iron_mat, 6, false)
	# Subtle slim pulsing beacon ring around the Fresnel lens
	var hm := TorusMesh.new(); hm.inner_radius = 0.36; hm.outer_radius = 0.395; hm.rings = 22
	var hmi := MeshInstance3D.new(); hmi.mesh = hm; hmi.material_override = halo_mat
	hmi.position.y = 3.38; hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.add_child(hmi)
	return b


func _build_gate_beacon(parent: Node3D, mat: Material) -> MeshInstance3D:
	var bm := CylinderMesh.new(); bm.top_radius = 0.25; bm.bottom_radius = 1.6; bm.height = 18.0; bm.radial_segments = 14; bm.cap_top = false; bm.cap_bottom = false
	var mi := MeshInstance3D.new(); mi.mesh = bm; mi.material_override = mat
	mi.position = Vector3(0.0, 9.0, 0.0); mi.visible = false; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); return mi


func _build_sea_activities() -> void:
	var sa := Node3D.new(); sa.name = "SeaActivities"; add_child(sa)
	var hull_red_m := _solid_mat(Color(0.84, 0.24, 0.20), 0.46, 0.18)
	var lens_amber_m := _solid_mat(Color(1.0, 0.62, 0.32), 0.14, 0.0, Color(1.0, 0.48, 0.20), 2.6)
	var halo_amber_m := _solid_mat(Color(1.0, 0.72, 0.42), 0.20, 0.0, Color(1.0, 0.56, 0.24), 1.5, 0.38)
	var white_m := _solid_mat(Color(0.95, 0.94, 0.90), 0.52)
	var iron_m := _solid_mat(Color(0.16, 0.19, 0.22), 0.44, 0.78)
	var brass_m := _solid_mat(Color(0.86, 0.70, 0.34), 0.28, 0.85)
	var foam_m := _solid_mat(Color(0.95, 0.99, 1.0), 0.42, 0.0, Color(0.86, 0.96, 1.0), 0.22, 0.48)

	# Vertical gradient texture for soft gate beacons & drift bottle light pillars
	var bgrad := Gradient.new(); bgrad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	bgrad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.28), Color(1.0, 1.0, 1.0, 0.10), Color(1.0, 1.0, 1.0, 0.0)])
	var bgt := GradientTexture2D.new(); bgt.gradient = bgrad; bgt.fill_from = Vector2(0.5, 1.0); bgt.fill_to = Vector2(0.5, 0.0)

	# 1. 6 Classic Nautical Buoy Gates (indices 0..5) + Golden Sea Arch Ring (6) + Advanced Chicane Buoy (7)
	var gate_cfgs := [
		{"pos": Vector3(38.0, 0.0, -24.0), "yaw": 0.08,  "kind": "buoy"}, # 0: East bay launch
		{"pos": Vector3(42.0, 0.0, -48.0), "yaw": 0.42,  "kind": "buoy"}, # 1: Lighthouse strait
		{"pos": Vector3(-14.0, 0.0, -96.0),"yaw": 0.0,   "kind": "buoy"}, # 2: North approach straight to Arch
		{"pos": Vector3(-38.0, 0.0, 22.0), "yaw": -0.45, "kind": "buoy"}, # 3: West palm beach sweep
		{"pos": Vector3(38.0, 0.0, 44.0),  "yaw": 1.15,  "kind": "buoy"}, # 4: South Sunset Sandbar channel
		{"pos": Vector3(46.0, 0.0, 16.0),  "yaw": -0.25, "kind": "buoy"}, # 5: Finish Gate facing Main Pier!
		{"pos": Vector3(-14.0, 0.0, -72.0),"yaw": 0.0,   "kind": "arch"}, # 6: Golden Sprint Ring inside Volcanic Sea Arch!
		{"pos": Vector3(16.0, 0.0, -88.0), "yaw": 1.25,  "kind": "adv"},  # 7: Extra chicane buoy for Advanced Cup
	]
	for gi in range(gate_cfgs.size()):
		var gc: Dictionary = gate_cfgs[gi]
		var gp: Vector3 = gc["pos"]; var gy: float = float(gc["yaw"]); var kind := String(gc["kind"])
		var gn := Node3D.new(); gn.position = gp; gn.rotation.y = gy; sa.add_child(gn)
		var b_mat := hull_red_m.duplicate() as StandardMaterial3D
		var l_mat := lens_amber_m.duplicate() as StandardMaterial3D
		var h_mat := halo_amber_m.duplicate() as StandardMaterial3D
		var beac_mat := StandardMaterial3D.new()
		beac_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beac_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		beac_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beac_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beac_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		beac_mat.albedo_color = Color(1.0, 0.86, 0.34, 0.78)
		beac_mat.albedo_texture = bgt
		var beacon := _build_gate_beacon(gn, beac_mat)
		var buoys := []
		if kind == "arch":
			# Monumental glowing Golden Sprint Ring framed cleanly inside the 12m Volcanic Sea Arch!
			_arch_ring_node = Node3D.new(); _arch_ring_node.position = Vector3(0.0, 5.4, 0.0); gn.add_child(_arch_ring_node)
			_arch_ring_mat = _solid_mat(Color(1.0, 0.82, 0.28), 0.22, 0.82, Color(1.0, 0.76, 0.22), 2.35)
			var tm := TorusMesh.new(); tm.inner_radius = 4.55; tm.outer_radius = 4.98; tm.rings = 40; tm.ring_segments = 14
			var rmi := MeshInstance3D.new(); rmi.mesh = tm; rmi.material_override = _arch_ring_mat
			rmi.rotation_degrees = Vector3(90, 0, 0); rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_arch_ring_node.add_child(rmi)
			# Inner pulsing champagne shimmer ring
			var tm2 := TorusMesh.new(); tm2.inner_radius = 4.22; tm2.outer_radius = 4.38; tm2.rings = 36
			var rmi2 := MeshInstance3D.new(); rmi2.mesh = tm2; rmi2.material_override = h_mat
			rmi2.rotation_degrees = Vector3(90, 0, 0); rmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_arch_ring_node.add_child(rmi2)
			# Decorative golden crown emblem studs around the sprint ring
			for si in range(8):
				var sa2 := float(si) * TAU / 8.0
				_add_cyl(_arch_ring_node, 0.14, 0.22, 0.34, Vector3(cos(sa2) * 5.05, sin(sa2) * 5.05, 0.0), brass_m, 8, false, Vector3(0, 0, rad_to_deg(sa2) - 90.0))
			_arch_beacon_mat = beac_mat
			l_mat = _arch_ring_mat
			b_mat = _arch_ring_mat
		else:
			for sx in [-5.8, 5.8]:
				buoys.append(_build_nautical_buoy(gn, Vector3(sx, 0.0, 0.0), b_mat, l_mat, h_mat, white_m, iron_m, brass_m, foam_m))
			if kind == "adv":
				gn.visible = false # Only shown during Advanced Sail Cup!
		_buoy_gates.append({
			"node": gn, "pos": gp, "kind": kind, "body_mat": b_mat, "lens_mat": l_mat,
			"halo_mat": h_mat, "beacon": beacon, "beacon_mat": beac_mat, "buoys": buoys,
			"phase": float(gi) * 1.1, "done": false, "is_finish": (gi == 5),
		})

	# 2. 3 Emerald Downwind Speed Strips (shown during Advanced Sail Cup!)
	var strip_cfgs := [
		{"pos": Vector3(40.0, 0.0, -36.0), "to": Vector3(42.0, 0.0, -48.0), "len": 13.0},
		{"pos": Vector3(-14.0, 0.0, -84.0), "to": Vector3(-14.0, 0.0, -72.0), "len": 13.0},
		{"pos": Vector3(-27.0, 0.0, -24.0), "to": Vector3(-38.0, 0.0, 22.0),  "len": 15.0},
	]
	for si in range(strip_cfgs.size()):
		var sc: Dictionary = strip_cfgs[si]
		var sp: Vector3 = sc["pos"]; var sto: Vector3 = sc["to"]; var slen: float = float(sc["len"])
		var dv := sto - sp; var syaw := atan2(-dv.x, -dv.z)
		var sn := Node3D.new(); sn.position = sp; sn.rotation.y = syaw; sn.visible = false; sa.add_child(sn)
		var sm := _solid_mat(Color(0.18, 0.94, 0.72), 0.16, 0.0, Color(0.16, 0.98, 0.76), 1.9, 0.36)
		_add_box(sn, Vector3(4.8, 0.04, slen), Vector3(0.0, 0.06, 0.0), sm, false)
		var chev_m := _solid_mat(Color(0.76, 1.0, 0.92), 0.12, 0.0, Color(0.48, 1.0, 0.84), 2.8, 0.78)
		var chevs := []
		for ci in range(4):
			var cn := Node3D.new(); sn.add_child(cn)
			_add_box(cn, Vector3(0.32, 0.05, 1.95), Vector3(-0.78, 0.10, 0.0), chev_m, false, Vector3(0, -38, 0))
			_add_box(cn, Vector3(0.32, 0.05, 1.95), Vector3(0.78, 0.10, 0.0), chev_m, false, Vector3(0, 38, 0))
			chevs.append(cn)
		_speed_strips.append({"node": sn, "pos": sp, "len": slen, "chevs": chevs, "cooldown": 0.0})

	# 3. 5 Auto-Collect Floating Drift Bottles w/ Soft Vertical Light Pillars!
	var bot_m := _solid_mat(Color(0.44, 0.92, 0.74), 0.14, 0.06, Color(0.42, 0.96, 0.76), 1.35, 0.82)
	var cork_m := _solid_mat(Color(0.66, 0.48, 0.28), 0.86)
	var b_pos := [Vector3(36.0, 0.0, -12.0), Vector3(44.0, 0.0, -36.0), Vector3(4.0, 0.0, -64.0), Vector3(56.0, 0.0, 12.0), Vector3(44.0, 0.0, 36.0)]
	for i in range(b_pos.size()):
		var bn := Node3D.new(); bn.position = b_pos[i]; sa.add_child(bn)
		_add_cyl(bn, 0.14, 0.22, 0.62, Vector3(0.0, 0.22, 0.0), bot_m, 10, false, Vector3(26, 0, 14))
		_add_cyl(bn, 0.09, 0.09, 0.16, Vector3(0.08, 0.50, 0.08), cork_m, 8, false, Vector3(26, 0, 14))
		var tm := TorusMesh.new(); tm.inner_radius = 0.78; tm.outer_radius = 0.94; tm.rings = 18
		var gl := MeshInstance3D.new(); gl.mesh = tm; gl.material_override = _solid_mat(Color(1.0, 0.90, 0.52), 0.2, 0.0, Color(1.0, 0.84, 0.40), 1.9, 0.62)
		gl.position.y = 0.08; bn.add_child(gl)
		# Soft translucent vertical beacon pillar visible across the bay!
		var pil_m := StandardMaterial3D.new()
		pil_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pil_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pil_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pil_m.cull_mode = BaseMaterial3D.CULL_DISABLED
		pil_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		pil_m.albedo_color = Color(0.58, 0.98, 0.86, 0.72)
		pil_m.albedo_texture = bgt
		var pm := CylinderMesh.new(); pm.top_radius = 0.08; pm.bottom_radius = 0.62; pm.height = 11.5; pm.radial_segments = 14; pm.cap_top = false; pm.cap_bottom = false
		var pmi := MeshInstance3D.new(); pmi.mesh = pm; pmi.material_override = pil_m
		pmi.position.y = 5.75; pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bn.add_child(pmi)
		_bottles.append({"node": bn, "pillar_mat": pil_m, "pos": b_pos[i], "collected": false, "note": BOTTLE_NOTES[i % BOTTLE_NOTES.size()]})


# ---------- Leaping Dolphins & Circling Seabirds ----------

func _build_wildlife() -> void:
	var wl := Node3D.new(); wl.name = "Wildlife"; add_child(wl)
	var dol_m := _solid_mat(Color(0.32, 0.46, 0.58), 0.26, 0.08)
	var gull_m := _solid_mat(Color(0.96, 0.96, 0.96), 0.65)
	for i in range(3):
		var dn := Node3D.new(); wl.add_child(dn)
		var bm := MeshInstance3D.new(); var ssm := SphereMesh.new(); ssm.radius = 0.34; ssm.height = 1.9
		bm.mesh = ssm; bm.material_override = dol_m; bm.rotation_degrees = Vector3(90, 0, 0); dn.add_child(bm)
		_add_box(dn, Vector3(0.10, 0.44, 0.34), Vector3(0, 0.34, 0.05), dol_m, false)
		var dp := Vector3(36.0 + cos(float(i) * 2.1) * (12.0 + float(i) * 3.0), 0.0, -34.0 + sin(float(i) * 2.1) * (12.0 + float(i) * 3.0))
		dn.position = dp
		_dolphins.append({
			"node": dn, "center": Vector3(36.0, 0.0, -34.0), "r": 12.0 + float(i) * 3.0,
			"ang": float(i) * 2.1, "phase": float(i) * 1.6, "cur_pos": dp,
			"escort_side": (-1.0 if i == 0 else (1.0 if i == 1 else -1.0)),
			"escort_back": (-1.8 if i == 0 else (0.5 if i == 1 else 4.2)),
		})
	for i in range(8):
		var gn := Node3D.new(); wl.add_child(gn)
		var wl_m := _add_box(gn, Vector3(1.15, 0.05, 0.24), Vector3(-0.55, 0, 0), gull_m, false)
		var wr_m := _add_box(gn, Vector3(1.15, 0.05, 0.24), Vector3(0.55, 0, 0), gull_m, false)
		_gulls.append({"node": gn, "wl": wl_m, "wr": wr_m, "r": _rng.randf_range(20.0, 46.0), "y": _rng.randf_range(16.5, 24.0), "ang": _rng.randf_range(0, TAU), "spd": _rng.randf_range(0.18, 0.34)})


# ---------- Retro Polaroid Viewfinders (Main Pier & Lighthouse Balcony) ----------

func _build_polaroid_tripods() -> void:
	var vp := Node3D.new(); vp.name = "PolaroidViewfinders"; add_child(vp)
	var wood_m := _solid_mat(Color(0.32, 0.20, 0.12), 0.50); var brass_m := _solid_mat(Color(0.86, 0.70, 0.34), 0.28, 0.85)
	var cfgs := [
		{"pos": Vector3(29.8, 1.15, 1.45), "yaw": -PI * 0.5, "label": "使用码头拍立得观景机（定格白帆碧海）"},
		{"pos": Vector3(65.4, LH_TOP_Y, -48.0), "yaw": PI * 0.5, "label": "使用灯塔拍立得观景机（俯瞰整片珊瑚湾）"},
	]
	for i in range(cfgs.size()):
		var c: Dictionary = cfgs[i]
		var tr := Node3D.new(); tr.position = c["pos"]; tr.rotation.y = float(c["yaw"]); vp.add_child(tr)
		for li in range(3):
			var la := float(li) * TAU / 3.0
			_add_cyl(tr, 0.022, 0.018, 1.38, Vector3(cos(la) * 0.18, 0.64, sin(la) * 0.18), wood_m, 6, false, Vector3(sin(la) * 14, 0, -cos(la) * 14))
		_add_box(tr, Vector3(0.24, 0.22, 0.18), Vector3(0.0, 1.36, 0.0), wood_m, true)
		_add_cyl(tr, 0.075, 0.085, 0.16, Vector3(0.0, 1.36, -0.14), brass_m, 14, false, Vector3(90, 0, 0))
		_viewfinders.append({"pos": c["pos"], "yaw": float(c["yaw"])})
		_interactables.append({"type": "polaroid", "idx": i, "pos": c["pos"], "radius": 1.8, "label": c["label"]})


# ---------- Audio (Gentle Ocean Surf, Brass Foghorn, Chime, Default-OFF Acoustic BGM) ----------

func _init_audio() -> void:
	_sfx_player = AudioStreamPlayer.new(); _sfx_player.volume_db = -6.0; add_child(_sfx_player)
	_surf_player = AudioStreamPlayer.new(); _surf_player.stream = _bake_surf_loop(); _surf_player.volume_db = -19.5; add_child(_surf_player); _surf_player.play()
	_engine_player = AudioStreamPlayer.new(); _engine_player.stream = _bake_engine_loop(); _engine_player.volume_db = -30.0; add_child(_engine_player)
	_bgm_player = AudioStreamPlayer.new(); _bgm_player.stream = _bake_island_ukulele_loop(); _bgm_player.volume_db = -13.0; add_child(_bgm_player)
	_wav_horn = _bake_horn_wav()
	_wav_chime = _bake_chime_wav()
	_wav_splash = _bake_splash_wav()
	_wav_bell = _bake_ship_bell_wav()
	_wav_finish = _bake_finish_fanfare_wav()
	_wav_boost = _bake_boost_wav()


func _bake_wav(samples: PackedFloat32Array, sr: int, loop := false) -> AudioStreamWAV:
	var d := PackedByteArray(); d.resize(samples.size() * 2)
	for i in range(samples.size()):
		var iv := int(clampf(samples[i], -0.96, 0.96) * 32767.0); d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = d
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = samples.size()
	return w


func _bake_surf_loop() -> AudioStreamWAV:
	var sr := 22050; var n := sr * 5; var b := PackedFloat32Array(); b.resize(n); var lp1 := 0.0; var lp2 := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 303
	for i in range(n):
		var t := float(i) / float(sr); lp1 = lerpf(lp1, rng.randf_range(-1, 1), 0.05); lp2 = lerpf(lp2, lp1, 0.05)
		b[i] = lp2 * 1.25 * (0.45 + 0.55 * pow(0.5 + 0.5 * sin(t * TAU * 0.2), 1.8))
	return _bake_wav(b, sr, true)


func _bake_horn_wav() -> AudioStreamWAV:
	var sr := 22050; var dur := 1.45; var n := int(sr * dur); var b := PackedFloat32Array(); b.resize(n)
	for i in range(n):
		var t := float(i) / float(sr); var env := smoothstep(0.0, 0.14, t) * smoothstep(dur, dur - 0.35, t)
		b[i] = (sin(t * TAU * 146.8) * 0.58 + sin(t * TAU * 220.0) * 0.32) * env * 0.44
	return _bake_wav(b, sr, false)


func _bake_chime_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 0.65); var b := PackedFloat32Array(); b.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		b[i] = (sin(t * TAU * 523.25) * exp(-t * 5.0) + (sin(maxf(0, t - 0.11) * TAU * 783.99) * exp(-maxf(0, t - 0.11) * 5.2) if t > 0.11 else 0.0)) * 0.32
	return _bake_wav(b, sr, false)


func _bake_splash_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 0.52); var b := PackedFloat32Array(); b.resize(n); var rng := RandomNumberGenerator.new(); rng.seed = 444
	for i in range(n):
		var t := float(i) / float(sr); b[i] = rng.randf_range(-1, 1) * sin(minf(t / 0.08, 1.0) * PI * 0.5) * exp(-t * 5.5) * 0.42
	return _bake_wav(b, sr, false)


func _bake_ship_bell_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 1.05); var b := PackedFloat32Array(); b.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var strike := minf(t / 0.004, 1.0)
		var s := sin(t * TAU * 622.25) * exp(-t * 3.8) * 0.45
		s += sin(t * TAU * 1244.5) * exp(-t * 5.0) * 0.24
		s += sin(t * TAU * 1860.0) * exp(-t * 6.8) * 0.14
		s += sin(t * TAU * 2560.0) * exp(-t * 9.5) * 0.08
		b[i] = s * strike * 0.65
	return _bake_wav(b, sr, false)


func _bake_finish_fanfare_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 2.1); var b := PackedFloat32Array(); b.resize(n)
	var hits := [0.0, 0.24, 0.48, 0.72]
	var freqs := [523.25, 659.25, 783.99, 1046.5]
	for i in range(n):
		var t := float(i) / float(sr)
		var v := 0.0
		for hi in range(hits.size()):
			var t0 := float(hits[hi])
			if t >= t0:
				var dt := t - t0
				var f := float(freqs[hi])
				v += (sin(dt * TAU * f) * 0.48 + sin(dt * TAU * f * 2.0) * 0.18 + sin(dt * TAU * f * 3.0) * 0.08) * minf(dt / 0.006, 1.0) * exp(-dt * 2.5)
		b[i] = v * 0.36
	return _bake_wav(b, sr, false)


func _bake_boost_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 0.65); var b := PackedFloat32Array(); b.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 808
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.16 + 0.18 * (t / 0.65))
		var tone := sin(t * TAU * lerpf(240.0, 760.0, t / 0.65)) * 0.28
		b[i] = (lp * 0.44 + tone) * sin(minf(t / 0.65, 1.0) * PI) * 0.68
	return _bake_wav(b, sr, false)


func _bake_engine_loop() -> AudioStreamWAV:
	var sr := 22050; var dur := 1.0; var n := int(sr * dur); var b := PackedFloat32Array(); b.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 909
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		# Smooth twin-outboard marine hum (harmonic 54Hz + 108Hz + soft exhaust pulse)
		var pulse := 0.72 + 0.28 * sin(t * TAU * 18.0)
		var tone := sin(t * TAU * 54.0) * 0.36 + sin(t * TAU * 108.0) * 0.22 + sin(t * TAU * 162.0) * 0.09
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.08)
		b[i] = (tone * pulse + lp * 0.18) * 0.38
	return _bake_wav(b, sr, true)


func _bake_island_ukulele_loop() -> AudioStreamWAV:
	var sr := 22050; var notes := [261.63, 329.63, 392.0, 523.25, 392.0, 329.63, 293.66, 392.0, 329.63, 440.0, 392.0, 261.63]
	var sd := 0.72; var tot := int(sr * sd * notes.size()); var b := PackedFloat32Array(); b.resize(tot)
	for ni in range(notes.size()):
		var f: float = float(notes[ni]); var s0 := int(float(ni) * sd * sr)
		for k in range(int(sr * 1.1)):
			if s0 + k >= tot: break
			var t := float(k) / float(sr)
			b[s0 + k] += (sin(t * TAU * f) * 0.65 + sin(t * TAU * f * 2.0) * 0.14) * minf(t / 0.012, 1.0) * exp(-t * 2.8) * 0.22
	return _bake_wav(b, sr, true)


func _play_sfx(w: AudioStreamWAV, db := -6.0, pitch := 1.0) -> void:
	if _sfx_on and _sfx_player != null and w != null:
		_sfx_player.stream = w; _sfx_player.volume_db = db; _sfx_player.pitch_scale = pitch; _sfx_player.play()


# ---------- Ground Height, Surface & Bulletproof Collision ----------

func _get_ground_y(pos: Vector3) -> float:
	# 1. Docks NEVER pull character below the visible sand/grass mound height!
	var ih := _island_height(pos.x, pos.z)
	for d in DOCKS:
		var mn: Vector2 = d["min"]; var mx: Vector2 = d["max"]
		if pos.x >= mn.x and pos.x <= mx.x and pos.z >= mn.y and pos.z <= mx.y:
			return maxf(float(d["y"]), ih)
	# 2. Lighthouse top balcony & solid spiral staircase (with true open stairwell cutout [1.20*PI, 1.75*PI]!)
	var dl := Vector2(pos.x - LH_CENTER.x, pos.z - LH_CENTER.y)
	var lr := dl.length()
	var u_rad := _lh_u_rad(dl)
	if _walker != null and _walker.world_pos.y > 7.8 and lr <= 4.05:
		if not _is_in_lh_cutout(lr, u_rad):
			return LH_TOP_Y
		# Inside stairwell cutout: smoothly descend/ascend the spiral steps!
		return _lh_stair_y_from_u(u_rad)
	if lr >= LH_STAIR_R_IN - 0.18 and lr <= LH_STAIR_R_OUT + 0.22 and u_rad <= LH_STAIR_SWEEP + 0.06:
		var sy := _lh_stair_y_from_u(u_rad)
		var cur_y := _walker.world_pos.y if _walker != null else LH_TOWER_Y
		if absf(cur_y - sy) < 1.65 or (u_rad < 0.22 and cur_y < LH_TOWER_Y + 1.2):
			return sy
	return maxf(0.15, _island_height(pos.x, pos.z))


func _get_surface(pos: Vector3) -> String:
	var ih := _island_height(pos.x, pos.z)
	for d in DOCKS:
		var mn: Vector2 = d["min"]; var mx: Vector2 = d["max"]
		if pos.x >= mn.x and pos.x <= mx.x and pos.z >= mn.y and pos.z <= mx.y and float(d["y"]) >= ih - 0.02:
			return "wood"
	if Vector2(pos.x - LH_CENTER.x, pos.z - LH_CENTER.y).length() < 4.2: return "stone"
	return "sand"


func _ret_xz(p: Vector3) -> Vector3:
	_prev_walker_pos = p
	return p


func _resolve_xz(pos: Vector3, r: float) -> Vector3:
	var p := pos
	var cur := _prev_walker_pos
	if cur == Vector3.ZERO or cur.distance_squared_to(pos) > 4.0:
		cur = pos
	var cur_dl := Vector2(cur.x - LH_CENTER.x, cur.z - LH_CENTER.y)
	var cur_lr := cur_dl.length()
	var cur_u := _lh_u_rad(cur_dl)
	var dl := Vector2(p.x - LH_CENTER.x, p.z - LH_CENTER.y)
	var lr := dl.length()
	var p_u := _lh_u_rad(dl)
	var r_in_s := LH_STAIR_R_IN + 0.12 + r * 0.5
	var r_out_s := LH_STAIR_R_OUT - 0.16 - r * 0.5

	# 1. Spiral staircase (walking UP or DOWN through cutout!)
	var cur_sy := _lh_stair_y_from_u(cur_u)
	var on_stair := (cur_lr >= LH_STAIR_R_IN - 0.08 and cur_lr <= LH_STAIR_R_OUT + 0.25 and cur_u <= LH_STAIR_SWEEP + 0.04 and (cur.y > LH_TOWER_Y + 0.22 or cur_u >= 0.08) and absf(cur.y - cur_sy) < 1.35)
	if on_stair:
		# Near top arrival gate (u >= 1.70*PI), allow smooth exit onto solid balcony!
		if p_u >= LH_STAIR_SWEEP - 0.01 and cur_u >= LH_STAIR_SWEEP - 0.22:
			var cl_r := clampf(lr, 1.80 + r, 3.56 - r)
			var n := dl / maxf(lr, 0.001)
			p.x = LH_CENTER.x + n.x * cl_r; p.z = LH_CENTER.y + n.y * cl_r
			return _ret_xz(p)
		# Near bottom of stair (u <= 0.12), allow clean exit onto Lighthouse grass!
		if cur_u <= 0.14 and (p_u > 1.85 * PI or lr > LH_STAIR_R_OUT + 0.1):
			return _ret_xz(p)
		# Stay cleanly between inner masonry tower & outer continuous handrail
		var cl_r := clampf(lr, r_in_s, r_out_s)
		var n := dl / maxf(lr, 0.001)
		p.x = LH_CENTER.x + n.x * cl_r; p.z = LH_CENTER.y + n.y * cl_r
		return _ret_xz(p)

	# 2. Lighthouse top balcony deck safety railings (cutout opens ONLY at top gate u = 1.75*PI!)
	if cur.y > 7.8 and cur_lr <= 4.35:
		# Stepping from balcony straight into open stair arrival gate -> transition onto stairs!
		if _is_in_lh_cutout(lr, p_u) and p_u >= LH_STAIR_SWEEP - 0.26 and cur_u >= LH_STAIR_SWEEP - 0.10:
			var cl_r := clampf(lr, r_in_s, r_out_s)
			var n := dl / maxf(lr, 0.001)
			p.x = LH_CENTER.x + n.x * cl_r; p.z = LH_CENTER.y + n.y * cl_r
			return _ret_xz(p)
		# Prevent walking off the inner cutout railing edge (1.20*PI .. 1.73*PI)
		if cur_lr < LH_STAIR_R_IN + 0.02 and p_u >= LH_CUT_U_START - 0.04 and p_u < LH_STAIR_SWEEP - 0.08 and lr > 2.42:
			var cl := dl.normalized() * 2.42
			p.x = LH_CENTER.x + cl.x; p.z = LH_CENTER.y + cl.y
		# Prevent dropping sideways across far cutout end-rail at u = 1.20*PI (check tight up to inner rail!)
		if cur_u < LH_CUT_U_START and p_u >= LH_CUT_U_START - 0.02 and p_u < LH_STAIR_SWEEP and lr > 2.38:
			var hold_a := LH_STAIR_A0 + LH_CUT_U_START - 0.04
			var hr := clampf(lr, 1.80 + r, 3.56 - r)
			p.x = LH_CENTER.x + cos(hold_a) * hr; p.z = LH_CENTER.y + sin(hold_a) * hr
		# Outer balcony rail & central glass lantern room wall
		dl = Vector2(p.x - LH_CENTER.x, p.z - LH_CENTER.y); lr = dl.length()
		if lr > 3.56 - r:
			var cl := dl.normalized() * (3.56 - r)
			p.x = LH_CENTER.x + cl.x; p.z = LH_CENTER.y + cl.y
		if lr < 1.80 + r:
			var cl := dl.normalized() * (1.80 + r)
			p.x = LH_CENTER.x + cl.x; p.z = LH_CENTER.y + cl.y
		return _ret_xz(p)

	# 3. Keep off central Lighthouse masonry tower on 1F (stair entry at u ≈ 0.0 stays wide open!)
	if lr < 2.75 + r:
		var n := dl / maxf(lr, 0.001)
		p.x = LH_CENTER.x + n.x * (2.75 + r); p.z = LH_CENTER.y + n.y * (2.75 + r)
		return _ret_xz(p)
	# 4. Allow standing cleanly anywhere on the 3 wooden docks!
	for d in DOCKS:
		var mn: Vector2 = d["min"]; var mx: Vector2 = d["max"]
		if p.x >= mn.x and p.x <= mx.x and p.z >= mn.y + r * 0.5 and p.z <= mx.y - r * 0.5:
			return _ret_xz(p)
	# 5. Keep walkers inside dry island sand (stay out of deep ocean!)
	if _island_height(p.x, p.z) < 0.25:
		return _ret_xz(cur)
	return _ret_xz(p)


func _is_boat_water_safe(x: float, z: float) -> bool:
	if _island_height(x, z) > -0.35: return false
	if Vector2(x, z).distance_to(ARCH_P1) < 7.8: return false
	if Vector2(x, z).distance_to(ARCH_P2) < 7.8: return false
	for d in DOCKS:
		var mn: Vector2 = d["min"]; var mx: Vector2 = d["max"]
		if x > mn.x - 1.8 and x < mx.x + 1.8 and z > mn.y - 2.0 and z < mx.y + 2.0:
			return false
	return true


func _nearest_boat_hazard_normal(x: float, z: float) -> Vector2:
	var best_pen := -9999.0
	var best_n := Vector2(1.0, 0.0)
	var p := Vector2(x, z)
	# Islands (Main + Lighthouse + Sandbar + Northern Scenic Islets)
	var hazard_circles := [[MAIN_CENTER, 23.2], [LH_CENTER, 13.8], [BAR_CENTER, 12.1]]
	for ni in NORTH_ISLETS:
		hazard_circles.append([ni["c"], float(ni["r_top"]) + (float(ni["r_bot"]) - float(ni["r_top"])) * 0.58])
	for ic in hazard_circles:
		var c: Vector2 = ic[0]; var r: float = float(ic[1])
		var d: Vector2 = p - c; var dist: float = d.length()
		var pen: float = r - dist
		if pen > best_pen:
			best_pen = pen
			best_n = (d / dist) if dist > 0.001 else Vector2(1.0, 0.0)
	# Volcanic Sea Arch twin pillars
	for ap in [ARCH_P1, ARCH_P2]:
		var apv: Vector2 = ap
		var d: Vector2 = p - apv
		var dist: float = d.length()
		var pen: float = 8.1 - dist
		if pen > best_pen:
			best_pen = pen
			best_n = (d / dist) if dist > 0.001 else Vector2(1.0, 0.0)
	# Wooden docks (expanded AABB)
	for dc in DOCKS:
		var mn: Vector2 = (dc["min"] as Vector2) - Vector2(2.0, 2.2)
		var mx: Vector2 = (dc["max"] as Vector2) + Vector2(2.0, 2.2)
		var cx := clampf(x, mn.x, mx.x); var cz := clampf(z, mn.y, mx.y)
		var inside := (x >= mn.x and x <= mx.x and z >= mn.y and z <= mx.y)
		if inside:
			var dl := x - mn.x; var dr := mx.x - x; var dt := z - mn.y; var db := mx.y - z
			var m := minf(minf(dl, dr), minf(dt, db))
			if m > best_pen:
				best_pen = m
				best_n = Vector2(-1, 0) if m == dl else (Vector2(1, 0) if m == dr else (Vector2(0, -1) if m == dt else Vector2(0, 1)))
		else:
			var diff := Vector2(x - cx, z - cz)
			var pen := 0.25 - diff.length()
			if pen > best_pen:
				best_pen = pen
				best_n = diff.normalized() if diff.length() > 0.001 else Vector2(1.0, 0.0)
	return best_n


func _resolve_boat_pos(cur: Vector3, cand: Vector3) -> Dictionary:
	if _is_boat_water_safe(cand.x, cand.z):
		return {"pos": cand, "hit": false}
	# Smooth wall-sliding: try single-axis slide first
	if _is_boat_water_safe(cand.x, cur.z):
		return {"pos": Vector3(cand.x, 0.0, cur.z), "hit": true}
	if _is_boat_water_safe(cur.x, cand.z):
		return {"pos": Vector3(cur.x, 0.0, cand.z), "hit": true}
	# Tangent projection slide along outward hazard normal + gentle push off shoreline/pier
	var n := _nearest_boat_hazard_normal(cand.x, cand.z)
	var disp := Vector2(cand.x - cur.x, cand.z - cur.z)
	var into := disp.dot(n)
	if into < 0.0: disp -= n * into
	var slid := Vector3(cur.x + disp.x + n.x * 0.14, 0.0, cur.z + disp.y + n.y * 0.14)
	slid.x = clampf(slid.x, -210.0, 240.0); slid.z = clampf(slid.z, -410.0, 210.0)
	if _is_boat_water_safe(slid.x, slid.z):
		return {"pos": slid, "hit": true}
	var push := Vector3(cur.x + n.x * 0.22, 0.0, cur.z + n.y * 0.22)
	if _is_boat_water_safe(push.x, push.z):
		return {"pos": push, "hit": true}
	return {"pos": cur, "hit": true}


# ---------- Camera ----------

func _setup_camera() -> void:
	# Expand camera far clip so Grand Finish Arch & northern islets stay crisp!
	_cam = Camera3D.new(); _cam.fov = 58.0; _cam.near = 0.1; _cam.far = 520.0; add_child(_cam)


func _update_camera(delta: float) -> void:
	if _cam == null or _walker == null: return
	if _polaroid_active and _polaroid_idx >= 0:
		var vf: Dictionary = _viewfinders[_polaroid_idx]
		var fwd := Vector3(-sin(_polaroid_yaw), 0.0, -cos(_polaroid_yaw))
		_cam.fov = _polaroid_fov
		_cam.global_position = (vf["pos"] as Vector3) + Vector3(0.0, 1.66, 0.0) + fwd * 0.45
		_cam.rotation = Vector3(_polaroid_pitch, _polaroid_yaw, 0.0)
		return

	if _sailing:
		var spd_norm := clampf(absf(_boat_spd) / 40.0, 0.0, 1.0)
		var boost_on := (_speed_boost_t > 0.0 or _dash_timer > 0.0 or _drift_boost_t > 0.0)
		var boost_fov := 14.5 if (_speed_boost_t > 0.0 or _dash_timer > 0.0) else (8.0 if _drift_boost_t > 0.0 else 0.0)
		var shk := Vector3.ZERO
		if _cam_shake > 0.002:
			shk = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0) * _cam_shake
		if _sail_cam_mode == 1: # Bow wave-cut 1st-person over sculpted pointed foredeck!
			_cam.fov = lerpf(_cam.fov, 66.0 + spd_norm * 9.5 + boost_fov, clampf(delta * 7.0, 0.0, 1.0))
			var bow_local := Vector3(0.0, 1.96, -0.78)
			_cam.global_position = _boat_root.to_global(bow_local) + shk * 0.45
			_cam.rotation = Vector3(-0.04 + _cam_pitch * 0.4, _boat_yaw + _drift_slip * 0.14 + _cam_yaw * 0.3, _boat_heel * 0.28)
			return
		elif _sail_cam_mode == 2: # High overview showing full boat wake & curving drift S-trails
			_cam.fov = lerpf(_cam.fov, 60.0 + spd_norm * 4.5 + boost_fov * 0.35, clampf(delta * 5.0, 0.0, 1.0))
			var desired := _boat_pos + Vector3(sin(_boat_yaw + _cam_yaw) * 24.0, 19.0, cos(_boat_yaw + _cam_yaw) * 24.0)
			_cam_smooth_pos = desired if _cam_snap else _cam_smooth_pos.lerp(desired, clampf(delta * 6.5, 0.0, 1.0))
			_cam_snap = false; _cam.global_position = _cam_smooth_pos; _cam.look_at(_boat_pos + Vector3(0, 1.6, 0), Vector3.UP)
			return
		else: # Low-slung thrilling speedboat chase cam w/ drift swing lag & boost warp shake!
			_cam.fov = lerpf(_cam.fov, 59.0 + spd_norm * 9.5 + boost_fov, clampf(delta * 7.5, 0.0, 1.0))
			var look_ahead := Vector3(-sin(_boat_yaw), 0.0, -cos(_boat_yaw)) * (5.5 if _race_active else 2.8)
			var tgt := _boat_pos + look_ahead + Vector3(0.0, 1.55, 0.0)
			var ang := _boat_yaw + _cam_drift_lag + _cam_yaw * 0.65
			var dist := 11.2 + spd_norm * 2.8 + (1.4 if boost_on else 0.0)
			var desired := _boat_pos + Vector3(sin(ang) * dist, 4.05 + _cam_pitch * 3.8, cos(ang) * dist)
			_cam_smooth_pos = desired if _cam_snap else _cam_smooth_pos.lerp(desired, clampf(delta * 10.5, 0.0, 1.0))
			_cam_snap = false; _cam.global_position = _cam_smooth_pos + shk; _cam.look_at(tgt + shk * 0.35, Vector3.UP)
			return

	_cam.fov = 54.0
	if _first_person:
		_cam.global_position = _walker.world_pos + Vector3(0.0, 1.54 + _walker.get_stride_bob() * 0.4, 0.0)
		_cam.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0); return
	var target := _walker.world_pos + Vector3(0.0, 1.32, 0.0)
	var desired := target + Vector3(sin(_cam_yaw) * cos(_cam_pitch), sin(_cam_pitch), cos(_cam_yaw) * cos(_cam_pitch)) * _cam_dist
	desired.y = maxf(desired.y, maxf(0.35, _island_height(desired.x, desired.z) + 0.55))
	_cam_smooth_pos = desired if _cam_snap else _cam_smooth_pos.lerp(desired, clampf(delta * 10.0, 0.0, 1.0))
	_cam_snap = false; _cam.global_position = _cam_smooth_pos; _cam.look_at(target, Vector3.UP)


# ---------- Direct Motorboat Physics & Nitro Turbo Boost (Zero Natural Wind!) ----------

func _step_simulation(delta: float, steer_override := 0.0, throttle_override := 0.0, use_override := false) -> void:
	var t := Time.get_ticks_msec() * 0.001

	if _lane_mat != null and _race_active:
		_lane_mat.uv1_offset.y -= delta * (2.25 if (_dash_timer > 0.0 or _speed_boost_t > 0.0) else 1.35)

	# Calm ambient tide ripple on water shader + gentle scenic palm idle motion (ZERO gameplay wind!)
	if _ocean_mat != null:
		_ocean_mat.uv1_offset += Vector3(0.010, -0.012, 0.0) * delta * 0.42
	if _lh_beam_pivot != null and _lh_beam_pivot.visible:
		_lh_beam_pivot.rotation.y = t * 0.55
	for pm in _palms:
		(pm["crown"] as Node3D).rotation.z = sin(t * 1.15 + float(pm["phase"])) * 0.025

	# Dolphins: ambient loop OR joyful wave-leaping escort after G Brass Foghorn!
	if _dolphin_escort_t > 0.0:
		_dolphin_escort_t = maxf(0.0, _dolphin_escort_t - delta)
	var b_fwd := Vector3(-sin(_boat_yaw), 0.0, -cos(_boat_yaw))
	var b_right := Vector3(cos(_boat_yaw), 0.0, -sin(_boat_yaw))
	for dl in _dolphins:
		var dn: Node3D = dl["node"]
		var cur_p: Vector3 = dl["cur_pos"]
		var target_xz := Vector3.ZERO
		var leap := 0.0
		var ph: float = float(dl["phase"])
		if _dolphin_escort_t > 0.0:
			var side_d: float = float(dl["escort_side"]) * (5.2 + sin(t * 1.8 + ph) * 1.2)
			var back_d: float = float(dl["escort_back"])
			target_xz = Vector3(_boat_pos.x, 0.0, _boat_pos.z) + b_right * side_d - b_fwd * back_d
			var safe_d := _is_boat_water_safe(target_xz.x, target_xz.z)
			leap = (maxf(-1.05, sin(t * 3.1 + ph) * 2.55 - 0.35)) if safe_d else -1.8
		else:
			var ang: float = float(dl["ang"]) + t * 0.36
			var c: Vector3 = dl["center"]
			target_xz = c + Vector3(cos(ang) * float(dl["r"]), 0.0, sin(ang) * float(dl["r"]))
			leap = maxf(-1.2, sin(t * 1.55 + ph) * 2.2 - 0.6)
		cur_p.x = lerpf(cur_p.x, target_xz.x, clampf(delta * (2.6 if _dolphin_escort_t > 0.0 else 4.0), 0.0, 1.0))
		cur_p.z = lerpf(cur_p.z, target_xz.z, clampf(delta * (2.6 if _dolphin_escort_t > 0.0 else 4.0), 0.0, 1.0))
		var move_v := Vector2(target_xz.x - cur_p.x, target_xz.z - cur_p.z)
		var d_yaw := _boat_yaw if (_dolphin_escort_t > 0.0 and move_v.length() < 1.5) else atan2(-move_v.x, -move_v.y)
		if _dolphin_escort_t <= 0.0:
			d_yaw = -(float(dl["ang"]) + t * 0.36)
		cur_p.y = leap + _wave_y(cur_p.x, cur_p.z, t)
		dl["cur_pos"] = cur_p
		dn.position = cur_p
		dn.rotation = Vector3(-cos(t * (3.1 if _dolphin_escort_t > 0.0 else 1.55) + ph) * 0.55, d_yaw, 0.0)

	for g in _gulls:
		var ang: float = float(g["ang"]) + t * float(g["spd"])
		var gn: Node3D = g["node"]
		gn.position = Vector3(cos(ang) * float(g["r"]) + 24.0, float(g["y"]) + sin(t * 1.2 + ang) * 0.9, sin(ang) * float(g["r"]) - 18.0)
		gn.rotation.y = -ang
		var fl := sin(t * 5.2 + ang) * 0.38
		(g["wl"] as MeshInstance3D).rotation.z = fl; (g["wr"] as MeshInstance3D).rotation.z = -fl

	# Drift bottles bob on wave + pulsing light pillars
	for bot in _bottles:
		if not bool(bot["collected"]):
			var bp: Vector3 = bot["pos"]
			var bn: Node3D = bot["node"]
			bn.position.y = _wave_y(bp.x, bp.z, t)
			bn.rotation.y = sin(t * 0.8 + bp.x) * 0.25
			(bot["pillar_mat"] as StandardMaterial3D).albedo_color = Color(0.58, 0.98, 0.86, 0.52 + sin(t * 2.4 + bp.z) * 0.22)

	# Emerald Speed Strips chevron animation
	for sp in _speed_strips:
		sp["cooldown"] = maxf(0.0, float(sp["cooldown"]) - delta)
		if (sp["node"] as Node3D).visible:
			var slen := float(sp["len"])
			var chevs: Array = sp["chevs"]
			for ci in range(chevs.size()):
				var u := fposmod(float(ci) / float(chevs.size()) + t * 0.72, 1.0)
				(chevs[ci] as Node3D).position.z = lerpf(slen * 0.45, -slen * 0.45, u)

	# Buoy Gates & Golden Sea Arch pulsing
	for gi in range(_buoy_gates.size()):
		var bg: Dictionary = _buoy_gates[gi]
		var gn: Node3D = bg["node"]
		if not gn.visible: continue
		var ph: float = float(bg["phase"])
		var pulse := 1.0 + sin(t * 2.6 + ph) * 0.32
		(bg["beacon"] as MeshInstance3D).visible = false
		if String(bg["kind"]) == "arch":
			if not _race_active:
				_arch_ring_mat.emission_energy_multiplier = 2.1 * pulse
				_arch_ring_node.rotation.z = sin(t * 0.75) * 0.04
		else:
			(bg["lens_mat"] as StandardMaterial3D).emission_energy_multiplier = (2.5 if bool(bg["done"]) else 2.0) * pulse
			var buoys: Array = bg["buoys"]
			for bi in range(buoys.size()):
				var bn: Node3D = buoys[bi]
				var bp := ph + float(bi) * 1.4
				bn.position.y = _wave_y(bn.global_position.x, bn.global_position.z, t) * 0.85
				bn.rotation = Vector3(sin(t * 1.2 + bp) * 0.06, 0.0, cos(t * 1.0 + bp) * 0.06)

	# Foghorn acoustic expanding ring & Nitro Ignition Shockwave Ring
	if _horn_ring_t >= 0.0:
		_horn_ring_t += delta
		var p := _horn_ring_t / 1.35
		if p >= 1.0:
			_horn_ring_t = -1.0; _horn_ring.visible = false
		else:
			_horn_ring.visible = true
			var sc := lerpf(1.0, 9.5, p)
			_horn_ring.scale = Vector3(sc, 0.35, sc)
			(_horn_ring.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.94, 0.74, (1.0 - p) * 0.65)
	if _boost_ring_t >= 0.0 and _boost_ring != null:
		_boost_ring_t += delta
		var bp := _boost_ring_t / 0.45
		if bp >= 1.0:
			_boost_ring_t = -1.0; _boost_ring.visible = false
		else:
			_boost_ring.visible = true
			var bsc := lerpf(0.85, 5.2, bp)
			_boost_ring.scale = Vector3(bsc, bsc, 0.55)
			(_boost_ring.material_override as StandardMaterial3D).albedo_color = Color(0.32, 0.98, 1.0, (1.0 - bp) * 0.85)

	# Course Rings, Stars, Emerald Pads & Lead Aqua-Gold Dolphin animation!
	if _race_active and _course_samples.size() > 2:
		for rg in _course_rings:
			var rn: Node3D = rg["node"]
			if not bool(rg["done"]):
				var ph: float = float(rg["phase"])
				if String(rg["kind"]) != "arch":
					rn.rotation.z = sin(t * 1.6 + ph) * 0.05
		for st in _course_stars:
			if not bool(st["collected"]):
				var sn: Node3D = st["node"]
				var sp: Vector3 = st["pos"]
				sn.rotation.y += delta * 2.6
				sn.position.y = 1.65 + sin(t * 3.2 + float(st["phase"])) * 0.25 + _wave_y(sp.x, sp.z, t) * 0.4
		for pd in _course_pads:
			pd["cooldown"] = maxf(0.0, float(pd["cooldown"]) - delta)
			var slen := float(pd["len"])
			var chevs: Array = pd["chevs"]
			for ci in range(chevs.size()):
				var u := fposmod(float(ci) / float(chevs.size()) + t * 0.95, 1.0)
				(chevs[ci] as Node3D).position.z = lerpf(slen * 0.45, -slen * 0.45, u)
		if _lead_dolphin != null and is_instance_valid(_lead_dolphin):
			var lp := _sample_course_at_dist(minf(_course_progress_m + 18.0, _course_len))
			var lpos: Vector3 = lp["pos"]
			var ltan: Vector3 = lp["tan"]
			var leap_l := maxf(-0.45, sin(t * 3.6) * 2.15 - 0.15)
			_lead_dolphin.position = Vector3(lpos.x, leap_l + _wave_y(lpos.x, lpos.z, t), lpos.z)
			_lead_dolphin.rotation = Vector3(-cos(t * 3.6) * 0.52, atan2(-ltan.x, -ltan.z), 0.0)

	# Finish Fireworks bursts!
	if _firework_timer > 0.0:
		_firework_timer -= delta
		_firework_next_burst -= delta
		if _firework_next_burst <= 0.0:
			_firework_next_burst = 0.55
			var fw_base := _finish_pos + Vector3(_rng.randf_range(-14.0, 14.0), _rng.randf_range(12.0, 24.0), _rng.randf_range(-8.0, 10.0))
			_spawn_firework_burst(fw_base)

	# Direct Motorboat Engine Throttle, Supercharged Nitro Boost & Power-Slide Drift!
	_horn_cooldown = maxf(0.0, _horn_cooldown - delta)
	_speed_boost_t = maxf(0.0, _speed_boost_t - delta)
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_drift_boost_t = maxf(0.0, _drift_boost_t - delta)
	_border_bump_cd = maxf(0.0, _border_bump_cd - delta)
	_cam_shake = maxf(0.0, _cam_shake - delta * 0.85)
	if _score_pop_timer > 0.0:
		_score_pop_timer -= delta
		if _score_pop_timer <= 0.0 and _score_pop_lbl != null:
			_score_pop_lbl.visible = false
	if _race_active and _combo > 0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo = 0

	# Nitro energy auto-recharges generously in free cruise and gently trickles during races!
	if _dash_timer <= 0.0:
		var recharge := 6.5 if _race_active else 22.0
		_wind_energy = minf(100.0, _wind_energy + recharge * delta)

	var steer := 0.0; var throttle := 0.0
	var want_dash := (not use_override and (Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_SHIFT)))
	if _sailing and not _polaroid_active and not _race_menu_open and not _result_open and not WorldHub.is_menu_open():
		if want_dash and _dash_timer <= 0.14 and _wind_energy >= 22.0:
			_trigger_wind_dash()
		if use_override:
			steer = clampf(steer_override, -1.0, 1.0)
			throttle = clampf(throttle_override, -0.6, 1.0)
		else:
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): throttle += 1.0
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): throttle -= 0.55
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): steer += 1.0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): steer -= 1.0
			# Auto-cruise forward gently during a race if player only steers or triggers boost!
			if _race_active and absf(throttle) < 0.01:
				throttle = 0.94
		var nitro_on := (_speed_boost_t > 0.0 or _dash_timer > 0.0)
		var boost_on := nitro_on or (_drift_boost_t > 0.0)
		if boost_on and throttle >= 0.0:
			throttle = 1.0
		var sport_gear := _full_sail or _race_active or boost_on
		var max_spd := (21.0 if sport_gear else 16.5) if _race_active else (24.0 if sport_gear else 17.5)
		if nitro_on:
			max_spd = 36.5 if _race_active else 42.0
		elif _drift_boost_t > 0.0:
			max_spd *= 1.24
		var accel := ((58.0 if nitro_on else (42.0 if _drift_boost_t > 0.0 else 30.0)) if absf(throttle) > 0.01 else 10.0) * delta
		_boat_spd = move_toward(_boat_spd, throttle * max_spd, accel)
		if nitro_on:
			_cam_shake = maxf(_cam_shake, 0.055)
		# Power-Slide Drift physics: rear swings outward while bow bites sharply into curve!
		var drifting_now := absf(_boat_spd) > 10.5 and absf(steer) > 0.22
		var slip_tgt := steer if drifting_now else 0.0
		_drift_slip = lerpf(_drift_slip, slip_tgt, clampf(delta * (5.2 if drifting_now else 6.8), 0.0, 1.0))
		_drift_amt = absf(_drift_slip)
		if _drift_amt > 0.45 and _boat_spd > 11.0:
			_drift_charge_t += delta
			_wind_energy = minf(100.0, _wind_energy + 18.0 * delta)
		else:
			if _drift_charge_t >= 0.55 and _boat_spd > 11.0:
				_drift_boost_t = 0.72
				_cam_shake = maxf(_cam_shake, 0.14)
				_play_sfx(_wav_boost, -4.5, 1.32)
				if _race_active:
					_pop_score("🌀 甩尾出弯加速！", Color(1.0, 0.90, 0.38))
				else:
					_show_toast("🌀 甩尾出弯涡轮加速！")
			_drift_charge_t = maxf(0.0, _drift_charge_t - delta * 3.0)
		var turn_rate := ((2.08 if _full_sail else 2.40) if _race_active else (1.92 if sport_gear else 2.28)) * (1.16 if _drift_amt > 0.35 else 1.0)
		if absf(_boat_spd) > 0.1 or absf(steer) > 0.01:
			_boat_yaw += steer * turn_rate * delta
		var prev_boat_pos := _boat_pos
		var fwd := Vector3(-sin(_boat_yaw), 0.0, -cos(_boat_yaw))
		var right_v := Vector3(cos(_boat_yaw), 0.0, -sin(_boat_yaw))
		# Lateral tail-slide skid perpendicular to boat heading (outer stern drifts smoothly!)
		var skid_v := right_v * (_drift_slip * minf(_boat_spd, 26.0) * 0.22)
		var cand := _boat_pos + (fwd * _boat_spd + skid_v) * delta
		cand.x = clampf(cand.x, -210.0, 240.0); cand.z = clampf(cand.z, -410.0, 210.0)
		var res := _resolve_boat_pos(prev_boat_pos, cand)
		_boat_pos = res["pos"]
		if bool(res["hit"]):
			_boat_spd *= 0.80
		if _race_active:
			_race_time += delta
			_enforce_course_borders_and_progress(prev_boat_pos, _boat_pos)
			_check_course_pickups(prev_boat_pos, _boat_pos)
		else:
			_check_buoy_gates(prev_boat_pos, _boat_pos)
		_check_drift_bottles()
	else:
		_boat_spd = move_toward(_boat_spd, 0.0, 8.0 * delta)
		_drift_slip = lerpf(_drift_slip, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		_drift_amt = absf(_drift_slip)
		_drift_charge_t = 0.0
	_steer_vis = lerpf(_steer_vis, steer, clampf(delta * 11.0, 0.0, 1.0))
	_cam_drift_lag = lerpf(_cam_drift_lag, _drift_slip * 0.24, clampf(delta * 4.5, 0.0, 1.0))

	# Planing V-Hull Wave Bobbing, Aggressive Bow-Lift Pitch & Tail-Whip Drift Yaw!
	var wave_c := _wave_y(_boat_pos.x, _boat_pos.z, t)
	var b_fwd2 := Vector3(-sin(_boat_yaw), 0.0, -cos(_boat_yaw))
	var wave_f := _wave_y(_boat_pos.x + b_fwd2.x * 2.4, _boat_pos.z + b_fwd2.z * 2.4, t)
	var wave_b := _wave_y(_boat_pos.x - b_fwd2.x * 2.4, _boat_pos.z - b_fwd2.z * 2.4, t)
	var wave_pitch := atan2(wave_f - wave_b, 4.8) * 0.50
	var spd_ratio := clampf(absf(_boat_spd) / 34.0, 0.0, 1.3)
	var wake_boost := (_speed_boost_t > 0.0 or _dash_timer > 0.0 or _drift_boost_t > 0.0)
	var nitro_glow := (_speed_boost_t > 0.0 or _dash_timer > 0.0)
	var target_pitch := wave_pitch + spd_ratio * 0.085 + (0.095 if nitro_glow else (0.045 if wake_boost else 0.0))
	_boat_pitch = lerpf(_boat_pitch, target_pitch, clampf(delta * 6.5, 0.0, 1.0))
	var target_heel := (_steer_vis * 0.17 + _drift_slip * 0.10) * clampf(spd_ratio + 0.22, 0.0, 1.0)
	_boat_heel = lerpf(_boat_heel, clampf(target_heel, -0.32, 0.32), clampf(delta * 7.2, 0.0, 1.0))
	_boat_root.position = _boat_pos + Vector3(0.0, wave_c, 0.0)
	_boat_root.rotation = Vector3(_boat_pitch, _boat_yaw + _drift_slip * 0.29, _boat_heel + sin(t * 1.1) * 0.015)

	# Steering wheel, dynamic throttle lever, swiveling outboard jets & racing pennant!
	if _boat_helm != null: _boat_helm.rotation.z = _steer_vis * 1.10
	if _throttle_lever != null:
		var thr_ang := -0.68 if wake_boost else (-0.42 * maxf(0.0, throttle) + 0.35 * maxf(0.0, -throttle))
		_throttle_lever.rotation.x = lerpf(_throttle_lever.rotation.x, thr_ang, clampf(delta * 10.0, 0.0, 1.0))
	if _outboard_l != null: _outboard_l.rotation.y = -_steer_vis * 0.36
	if _outboard_r != null: _outboard_r.rotation.y = -_steer_vis * 0.36
	if _boat_pennant != null:
		_boat_pennant.rotation.y = sin(t * (9.0 + spd_ratio * 12.0)) * (0.06 + spd_ratio * 0.12)
	if _dash_screen_mat != null:
		_dash_screen_mat.emission = Color(1.0, 0.72, 0.24) if wake_boost else Color(0.18, 0.84, 1.0)
		_dash_screen_mat.emission_energy_multiplier = 2.6 if wake_boost else (1.1 + spd_ratio * 0.8)

	# Twin Jet Exhaust Glow, Triple-Layer Flame Plumes & Wake Illumination!
	if _jet_glow_mat != null:
		if wake_boost:
			_jet_glow_mat.albedo_color = Color(0.72, 1.0, 1.0); _jet_glow_mat.emission = Color(0.28, 0.98, 1.0); _jet_glow_mat.emission_energy_multiplier = 5.4 if nitro_glow else 3.6
		else:
			_jet_glow_mat.albedo_color = Color(0.24, 0.88, 1.0); _jet_glow_mat.emission = Color(0.16, 0.80, 1.0); _jet_glow_mat.emission_energy_multiplier = 1.0 + spd_ratio * 2.0
	if _boost_light != null:
		_boost_light.light_energy = (5.2 if nitro_glow else (2.4 if wake_boost else 0.0)) + _drift_amt * 1.6
		_boost_light.light_color = Color(1.0, 0.86, 0.34) if (_drift_charge_t >= 0.55 and not nitro_glow) else Color(0.24, 0.96, 1.0)
	var fl_pulse := 1.0 + sin(t * 58.0) * 0.22
	for fl in [_jet_flame_l, _jet_flame_r]:
		if fl != null:
			fl.visible = wake_boost
			if wake_boost:
				var f_len := (1.58 if nitro_glow else 1.02) * fl_pulse
				fl.scale = Vector3(1.15 if nitro_glow else 0.85, 1.15 if nitro_glow else 0.85, f_len)

	# Forward-aligned Speed-Rush Airflow Lines (fiercer on Nitro Boost!)
	if _speed_lines != null:
		var show_lines := _sailing and (wake_boost or absf(_boat_spd) > 25.0)
		_speed_lines.emitting = show_lines
		if show_lines:
			_speed_lines.position = _boat_pos + Vector3(0.0, 2.2, 0.0)
			_speed_lines.rotation.y = _boat_yaw
			if _speed_line_mat != null:
				_speed_line_mat.initial_velocity_min = 34.0 if not nitro_glow else 52.0
				_speed_line_mat.initial_velocity_max = 46.0 if not nitro_glow else 72.0

	# Sync visible skipper behind steering wheel (hidden in bow 1st-person cam!)
	if _walker != null and _sailing and _sail_cam_mode != 1:
		var helm_xf := _boat_root.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.61, 1.24))
		_walker.set_helm_mode(true)
		_walker.update_helm_pose(helm_xf, _steer_vis, delta)

	# High-Speed Wake, Twin Rooster Tails, V-Ribbon & HUGE Power-Slide Drift Water Curtains!
	var show_wake := absf(_boat_spd) > 1.0
	if _wake_l != null:
		_wake_l.emitting = show_wake
		_wake_l_mat.initial_velocity_max = lerpf(1.6, 4.4, spd_ratio)
		_wake_l_mat.scale_max = lerpf(0.9, 1.55, spd_ratio) + (0.42 if wake_boost else 0.0)
	if _wake_r != null:
		_wake_r.emitting = show_wake
		_wake_r_mat.initial_velocity_max = lerpf(1.6, 4.4, spd_ratio)
		_wake_r_mat.scale_max = lerpf(0.9, 1.55, spd_ratio) + (0.42 if wake_boost else 0.0)
	if _rooster_l != null: _rooster_l.emitting = _sailing and (wake_boost or spd_ratio > 0.34)
	if _rooster_r != null: _rooster_r.emitting = _sailing and (wake_boost or spd_ratio > 0.34)
	# Turning left (_drift_slip > 0) swings the right stern side outward → huge starboard water fan!
	var fan_r_on := _sailing and _drift_slip > 0.24
	var fan_l_on := _sailing and _drift_slip < -0.24
	if _drift_fan_r != null: _drift_fan_r.emitting = fan_r_on
	if _drift_fan_l != null: _drift_fan_l.emitting = fan_l_on
	if _drift_wing_r != null:
		_drift_wing_r.visible = fan_r_on
		if fan_r_on:
			var wf := clampf((_drift_slip - 0.18) / 0.82, 0.2, 1.0)
			_drift_wing_r.scale = Vector3(wf * 1.15, wf * (1.0 + sin(t * 28.0) * 0.08), 0.9 + spd_ratio * 0.35)
	if _drift_wing_l != null:
		_drift_wing_l.visible = fan_l_on
		if fan_l_on:
			var wf := clampf((-_drift_slip - 0.18) / 0.82, 0.2, 1.0)
			_drift_wing_l.scale = Vector3(wf * 1.15, wf * (1.0 + sin(t * 28.0) * 0.08), 0.9 + spd_ratio * 0.35)
	if _drift_foam_l != null: _drift_foam_l.emitting = _sailing and _drift_amt > 0.22
	if _drift_foam_r != null: _drift_foam_r.emitting = _sailing and _drift_amt > 0.22
	if _drift_spark_r != null: _drift_spark_r.emitting = _sailing and _drift_slip > 0.45
	if _drift_spark_l != null: _drift_spark_l.emitting = _sailing and _drift_slip < -0.45
	if _wake_ribbon != null:
		_wake_ribbon.visible = show_wake
		var rw := lerpf(0.75, 1.55, spd_ratio) + (0.36 if wake_boost else 0.0) + _drift_amt * 0.35
		var rl := lerpf(0.55, 1.55, spd_ratio) + (0.38 if wake_boost else 0.0)
		_wake_ribbon.scale = Vector3(rw, 1.0, rl)
		_wake_ribbon.rotation.y = -_drift_slip * 0.32
		_wake_ribbon_mat.albedo_color = Color(0.46, 1.0, 0.96, 0.96) if nitro_glow else (Color(0.68, 1.0, 0.94, 0.88) if wake_boost else Color(1.0, 1.0, 1.0, 0.48 + spd_ratio * 0.44))
	var carving := absf(_boat_spd) > 4.5 and absf(_steer_vis) > 0.20
	if _spray_l != null: _spray_l.emitting = wake_boost or fan_l_on or (carving and _steer_vis < -0.18) or spd_ratio > 0.62
	if _spray_r != null: _spray_r.emitting = wake_boost or fan_r_on or (carving and _steer_vis > 0.18) or spd_ratio > 0.62

	# Dynamic Marine Outboard Engine Hum + Drift Water-Rip Volume + Surf Audio!
	if _surf_player != null and _sfx_on:
		_surf_player.volume_db = lerpf(-20.5, -10.5, clampf(spd_ratio * 0.8 + _drift_amt * 0.55, 0.0, 1.0) if _sailing else 0.0)
	if _engine_player != null:
		if _sailing and _sfx_on:
			if not _engine_player.playing: _engine_player.play()
			_engine_player.pitch_scale = lerpf(0.68, 1.52, spd_ratio) + (0.58 if nitro_glow else (0.28 if wake_boost else 0.0))
			_engine_player.volume_db = lerpf(-21.0, -9.0, clampf(spd_ratio + (0.35 if wake_boost else 0.0), 0.0, 1.0))
		elif _engine_player.playing:
			_engine_player.stop()


func _process(delta: float) -> void:
	_step_simulation(delta)

	# On-foot locomotion
	var input_dir := Vector3.ZERO; var want_run := false; var want_jump := false
	if not _sailing and not _polaroid_active and not _menu_open and not _race_menu_open and not _result_open and not WorldHub.is_menu_open():
		var f := Vector3(-sin(_cam_yaw), 0.0, -cos(_cam_yaw)); var r := Vector3(cos(_cam_yaw), 0.0, -sin(_cam_yaw))
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_dir += f
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_dir -= f
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_dir += r
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_dir -= r
		want_run = Input.is_key_pressed(KEY_SHIFT); want_jump = Input.is_key_pressed(KEY_SPACE)
		if _walker.is_sitting and (input_dir.length_squared() > 0.01 or want_jump):
			_walker.stand_up(_walker.world_pos + Vector3(0.75 * sin(_walker.facing_yaw), 0.0, 0.75 * cos(_walker.facing_yaw)))
	_walker.step_locomotion(delta, input_dir, want_run, want_jump, Callable(self, "_get_ground_y"), Callable(self, "_resolve_xz"), Callable(self, "_get_surface"))

	if _polaroid_flash > 0.0:
		_polaroid_flash = maxf(0.0, _polaroid_flash - delta * 2.8)
		if _flash_rect != null: _flash_rect.color = Color(1, 0.98, 0.94, _polaroid_flash)
	_update_camera(delta)
	_update_prompt()
	_refresh_hud_live()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null: _toast_panel.visible = false


# ---------- One-Way Point-to-Point Course Generator & Scoring System ----------

func _make_lane_chevron_texture() -> ImageTexture:
	var w := 256; var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v := float(y) / float(h - 1)
		for x in range(w):
			var u := float(x) / float(w - 1)
			var dx := absf(u - 0.5)
			# Crisp translucent sea-lane base + glowing coral-gold borders + scrolling white-aqua chevrons!
			var border := exp(-pow((dx - 0.455) / 0.025, 2.0))
			var inner_glow := smoothstep(0.49, 0.25, dx) * 0.20
			var edge_fade := smoothstep(0.50, 0.46, dx)
			# Forward-pointing chevron stripe repeating 2x along V (pointing toward -V / forward!)
			var cv := fposmod(v * 2.0 + dx * 1.45, 1.0)
			var chev := smoothstep(0.28, 0.14, absf(cv - 0.5)) * smoothstep(0.38, 0.06, dx) * 0.85
			var col := Color(0.18, 0.88, 0.86)
			if border > 0.25:
				col = col.lerp(Color(1.0, 0.88, 0.44), clampf(border, 0.0, 1.0))
			if chev > 0.20:
				col = col.lerp(Color(0.94, 1.0, 0.98), clampf(chev, 0.0, 1.0))
			var a := clampf((inner_glow + border * 0.62 + chev * 0.58) * edge_fade, 0.0, 0.82)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)


func _catmull_rom_2d(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t; var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _build_course_samples(pts: Array) -> void:
	_course_samples.clear()
	var dense: Array[Vector2] = []
	var n := pts.size()
	for i in range(n - 1):
		var p0: Vector2 = pts[maxi(0, i - 1)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(n - 1, i + 2)]
		var segs := 14
		for s in range(segs):
			dense.append(_catmull_rom_2d(p0, p1, p2, p3, float(s) / float(segs)))
	dense.append(pts[n - 1] as Vector2)

	var acc := 0.0
	for i in range(dense.size()):
		if i > 0:
			acc += dense[i].distance_to(dense[i - 1])
		var prev_p: Vector2 = dense[maxi(0, i - 1)]
		var next_p: Vector2 = dense[mini(dense.size() - 1, i + 1)]
		var d2 := (next_p - prev_p).normalized()
		var tan3 := Vector3(d2.x, 0.0, d2.y)
		var right3 := Vector3(-d2.y, 0.0, d2.x) # +X when heading North (0,0,-1)!
		var p2 := dense[i]
		# Smoothly taper lane half-width inside the 12m Volcanic Sea Arch gap (strictly >7.8m pillar margin!)
		var d_arch := p2.distance_to(ARCH_CENTER)
		var hw := lerpf(4.05, 9.2, smoothstep(8.0, 26.0, d_arch))
		_course_samples.append({
			"pos": Vector3(p2.x, 0.0, p2.y),
			"tan": tan3,
			"right": right3,
			"dist": acc,
			"half_w": hw,
		})
	_course_len = maxf(acc, 1.0)
	_finish_pos = _course_samples[-1]["pos"]
	_finish_right = _course_samples[-1]["right"]
	var ft: Vector3 = _course_samples[-1]["tan"]
	_finish_yaw = atan2(-ft.x, -ft.z)


func _sample_course_at_dist(dist_m: float) -> Dictionary:
	var d := clampf(dist_m, 0.0, _course_len)
	for i in range(_course_samples.size() - 1):
		var a: Dictionary = _course_samples[i]
		var b: Dictionary = _course_samples[i + 1]
		var da := float(a["dist"]); var db := float(b["dist"])
		if d >= da and d <= db:
			var u := inverse_lerp(da, maxf(db, da + 0.001), d)
			return {
				"pos": (a["pos"] as Vector3).lerp(b["pos"] as Vector3, u),
				"tan": ((a["tan"] as Vector3).lerp(b["tan"] as Vector3, u)).normalized(),
				"right": ((a["right"] as Vector3).lerp(b["right"] as Vector3, u)).normalized(),
				"half_w": lerpf(float(a["half_w"]), float(b["half_w"]), u),
				"dist": d,
			}
	return _course_samples[-1]


func _clear_course() -> void:
	if _course_root != null:
		for ch in _course_root.get_children():
			ch.queue_free()
	_course_rings.clear()
	_course_stars.clear()
	_course_pads.clear()
	_lead_dolphin = null
	_lane_mat = null


func _make_star_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	var n := 5
	for i in range(n * 2):
		var a := float(i) * PI / float(n) - PI * 0.5
		var r := 1.05 if (i % 2 == 0) else 0.45
		pts.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
	var fz := Vector3(0.0, 0.0, 0.28)
	var bz := Vector3(0.0, 0.0, -0.28)
	for i in range(n * 2):
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[(i + 1) % (n * 2)]
		st.add_vertex(fz); st.add_vertex(p1); st.add_vertex(p0)
		st.add_vertex(bz); st.add_vertex(p0); st.add_vertex(p1)
	st.generate_normals()
	return st.commit()


func _make_checker_texture() -> ImageTexture:
	var w := 256; var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var black := ((x / 16) + (y / 16)) % 2 == 0
			img.set_pixel(x, y, Color(0.06, 0.12, 0.18) if black else Color(0.99, 0.96, 0.88))
	return ImageTexture.create_from_image(img)


func _build_course(mode: String) -> void:
	_clear_course()
	if _course_root == null: return
	var cfg: Dictionary = RACE_MODES[mode]
	_build_course_samples(cfg["pts"])
	var is_adv := (mode == "advanced")

	# 1. Continuous Flowing Glowing Aqua-Gold Sea-Lane Ribbon!
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(_course_samples.size() - 1):
		var a: Dictionary = _course_samples[i]; var b: Dictionary = _course_samples[i + 1]
		var pa: Vector3 = a["pos"]; var ra: Vector3 = a["right"]; var hwa := float(a["half_w"])
		var pb: Vector3 = b["pos"]; var rb: Vector3 = b["right"]; var hwb := float(b["half_w"])
		var va := float(a["dist"]) / 18.0; var vb := float(b["dist"]) / 18.0
		var al := pa - ra * hwa + Vector3(0, 0.08, 0)
		var ar := pa + ra * hwa + Vector3(0, 0.08, 0)
		var bl := pb - rb * hwb + Vector3(0, 0.08, 0)
		var br := pb + rb * hwb + Vector3(0, 0.08, 0)
		st.set_uv(Vector2(0, va)); st.add_vertex(al)
		st.set_uv(Vector2(1, va)); st.add_vertex(ar)
		st.set_uv(Vector2(0, vb)); st.add_vertex(bl)
		st.set_uv(Vector2(1, va)); st.add_vertex(ar)
		st.set_uv(Vector2(1, vb)); st.add_vertex(br)
		st.set_uv(Vector2(0, vb)); st.add_vertex(bl)
	st.generate_normals()
	var lane_tex := _make_lane_chevron_texture()
	_lane_mat = StandardMaterial3D.new()
	_lane_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lane_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_lane_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_lane_mat.albedo_texture = lane_tex
	_lane_mat.emission_enabled = true; _lane_mat.emission_texture = lane_tex; _lane_mat.emission_energy_multiplier = 1.15
	var lane_mi := MeshInstance3D.new(); lane_mi.mesh = st.commit(); lane_mi.material_override = _lane_mat
	lane_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_course_root.add_child(lane_mi)

	# 2. Floating Buoy-Rope & Pennant Side Borders along the full track!
	var rope_m := _solid_mat(Color(0.96, 0.94, 0.86), 0.72)
	var float_coral := _solid_mat(Color(0.96, 0.36, 0.26), 0.42, 0.0, Color(0.96, 0.32, 0.20), 0.35)
	var float_white := _solid_mat(Color(0.98, 0.97, 0.94), 0.46)
	var float_gold := _solid_mat(Color(1.0, 0.82, 0.30), 0.28, 0.65, Color(1.0, 0.76, 0.24), 0.85)
	var prev_l := Vector3.ZERO; var prev_r := Vector3.ZERO
	var step_m := 13.0
	var b_idx := 0
	var d_walk := 6.0
	while d_walk < _course_len - 4.0:
		var sp := _sample_course_at_dist(d_walk)
		var cp: Vector3 = sp["pos"]; var cr: Vector3 = sp["right"]; var hw := float(sp["half_w"])
		var lp := cp - cr * (hw + 0.35) + Vector3(0, 0.20, 0)
		var rp := cp + cr * (hw + 0.35) + Vector3(0, 0.20, 0)
		var fm := float_coral if (b_idx % 2 == 0) else float_white
		for side_p in [lp, rp]:
			var sm := SphereMesh.new(); sm.radius = 0.42; sm.height = 0.76
			var mi := MeshInstance3D.new(); mi.mesh = sm; mi.material_override = fm; mi.position = side_p
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _course_root.add_child(mi)
			if b_idx % 2 == 0 and cp.distance_to(Vector3(ARCH_CENTER.x, 0, ARCH_CENTER.y)) > 15.0:
				_add_cyl(_course_root, 0.03, 0.035, 1.45, side_p + Vector3(0, 0.75, 0), float_white, 6, false)
				_add_box(_course_root, Vector3(0.03, 0.38, 0.68), side_p + Vector3(0, 1.28, 0.26), float_gold if (b_idx % 4 == 0) else float_coral, false)
		if b_idx > 0:
			_add_segment_bar(_course_root, prev_l, lp, 0.055, rope_m, 5)
			_add_segment_bar(_course_root, prev_r, rp, 0.055, rope_m, 5)
		prev_l = lp; prev_r = rp
		d_walk += step_m
		b_idx += 1

	# 3. Checkered Start Arch & Monumental Grand Triumph Finish Arch!
	var chk_tex := _make_checker_texture()
	var chk_m := StandardMaterial3D.new(); chk_m.albedo_texture = chk_tex; chk_m.cull_mode = BaseMaterial3D.CULL_DISABLED; chk_m.roughness = 0.42
	chk_m.uv1_scale = Vector3(3.0, 1.0, 1.0)
	chk_m.emission_enabled = true; chk_m.emission_texture = chk_tex; chk_m.emission_energy_multiplier = 0.25
	var brass_m := _solid_mat(Color(0.92, 0.74, 0.32), 0.24, 0.85, Color(0.96, 0.78, 0.30), 0.55)
	var cream_m := _solid_mat(Color(0.98, 0.96, 0.90), 0.48)
	# Start Gate (raised cleanly to y=11.4 so track ribbon & view stay crystal clear!)
	var ss := _sample_course_at_dist(4.0)
	var s_tan: Vector3 = ss["tan"]
	var sn := Node3D.new(); sn.position = ss["pos"]; sn.rotation.y = atan2(-s_tan.x, -s_tan.z); _course_root.add_child(sn)
	for sx in [-10.0, 10.0]:
		_add_cyl(sn, 0.34, 0.50, 12.2, Vector3(sx, 6.1, 0), cream_m, 10, true)
		_add_cyl(sn, 0.48, 0.48, 0.65, Vector3(sx, 12.4, 0), float_coral, 10, false)
	_add_box(sn, Vector3(20.6, 1.55, 0.24), Vector3(0, 11.4, 0), chk_m, false)

	# Monumental Grand Triumph Finish Gate!
	var fn := Node3D.new(); fn.position = _finish_pos; fn.rotation.y = _finish_yaw; _course_root.add_child(fn)
	for sx in [-10.8, 10.8]:
		_add_cyl(fn, 0.55, 0.82, 13.8, Vector3(sx, 6.9, 0), cream_m, 12, true)
		_add_cyl(fn, 0.88, 0.88, 0.7, Vector3(sx, 4.0, 0), float_coral, 12, false)
		_add_cyl(fn, 0.88, 0.88, 0.7, Vector3(sx, 9.6, 0), brass_m, 12, false)
		_add_cyl(fn, 0.14, 0.76, 1.8, Vector3(sx, 14.6, 0), brass_m, 12, false)
	_add_box(fn, Vector3(22.4, 2.35, 0.32), Vector3(0, 12.2, 0), chk_m, false)
	_add_box(fn, Vector3(21.4, 0.10, 4.2), Vector3(0, 0.12, 0), _solid_mat(Color(1.0, 0.86, 0.32), 0.2, 0.0, Color(1.0, 0.80, 0.24), 2.2, 0.75), false)
	var flbl := Label3D.new(); flbl.text = "★ 终点 FINISH ★"
	flbl.font_size = 76; flbl.pixel_size = 0.022
	flbl.modulate = Color(1.0, 0.92, 0.38); flbl.outline_modulate = Color(0.06, 0.14, 0.22); flbl.outline_size = 16
	flbl.position = Vector3(0, 15.6, 0.2); fn.add_child(flbl)

	# 4. Scoring Rings (Cyan Easy +100 / Gold Offset Apex +250 / Sea Arch Giant Gold +500)!
	var arch_dist := -1.0
	var best_ad := 9999.0
	for cs in _course_samples:
		var dd := (cs["pos"] as Vector3).distance_to(Vector3(ARCH_CENTER.x, 0, ARCH_CENTER.y))
		if dd < best_ad: best_ad = dd; arch_dist = float(cs["dist"])

	var ring_spacing := 34.0 if not is_adv else 30.0
	var r_d := 28.0
	var r_i := 0
	var cyan_base := _solid_mat(Color(0.28, 0.90, 1.0), 0.18, 0.2, Color(0.18, 0.84, 1.0), 1.9, 0.88)
	var gold_base := _solid_mat(Color(1.0, 0.82, 0.26), 0.16, 0.8, Color(1.0, 0.74, 0.18), 2.6, 0.94)
	while r_d < _course_len - 24.0:
		# Skip near Sea Arch where the giant Arch Golden Ring lives!
		if absf(r_d - arch_dist) < 20.0:
			r_d += ring_spacing
			continue
		var sp := _sample_course_at_dist(r_d)
		var cp: Vector3 = sp["pos"]; var ct: Vector3 = sp["tan"]; var cr: Vector3 = sp["right"]; var hw := float(sp["half_w"])
		var is_gold := (r_i % 2 == 1)
		var side_off := ((1.0 if (r_i % 4 == 1) else -1.0) * minf(hw * 0.64, 5.8)) if is_gold else 0.0
		var rpos := cp + cr * side_off
		var rn := Node3D.new(); rn.position = rpos + Vector3(0, 4.4, 0); rn.rotation.y = atan2(-ct.x, -ct.z); _course_root.add_child(rn)
		var rm := (gold_base if is_gold else cyan_base).duplicate() as StandardMaterial3D
		var tm := TorusMesh.new(); tm.inner_radius = 3.55 if is_gold else 4.05; tm.outer_radius = 3.92 if is_gold else 4.40; tm.rings = 32; tm.ring_segments = 10
		var rmi := MeshInstance3D.new(); rmi.mesh = tm; rmi.material_override = rm
		rmi.rotation_degrees = Vector3(90, 0, 0); rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rn.add_child(rmi)
		if is_gold:
			_add_cyl(rn, 0.0, 0.48, 0.95, Vector3(0, 4.65, 0), rm, 6, false)
		_course_rings.append({
			"node": rn, "pos": Vector3(rpos.x, 0.0, rpos.z), "hit_r": 4.2 if is_gold else 4.9,
			"pts": 300 if is_gold else 100, "kind": "gold" if is_gold else "cyan",
			"done": false, "ring_mat": rm, "phase": float(r_i) * 0.9,
		})
		r_i += 1
		r_d += ring_spacing

	# Giant Volcanic Sea Arch Golden Ring (+500!)
	var a_rm := gold_base.duplicate() as StandardMaterial3D
	_course_rings.append({
		"node": _arch_ring_node, "pos": Vector3(ARCH_CENTER.x, 0.0, ARCH_CENTER.y), "hit_r": 6.6,
		"pts": 500, "kind": "arch", "done": false, "ring_mat": _arch_ring_mat, "phase": 0.0,
	})
	_arch_ring_mat.albedo_color = Color(1.0, 0.84, 0.28); _arch_ring_mat.emission = Color(1.0, 0.78, 0.22); _arch_ring_mat.emission_energy_multiplier = 3.0
	if a_rm == null: pass
	_rings_total = _course_rings.size()

	# 5. Emerald Speed Chevron Pads (+150 + Turbo Dash + +38% Nitro Energy!)
	var pad_fracs := [0.16, 0.48, 0.76] if not is_adv else [0.13, 0.34, 0.56, 0.74, 0.89]
	var pad_m := _solid_mat(Color(0.14, 0.94, 0.70), 0.16, 0.0, Color(0.14, 0.98, 0.76), 1.9, 0.44)
	var chev_m := _solid_mat(Color(0.84, 1.0, 0.94), 0.12, 0.0, Color(0.54, 1.0, 0.86), 2.8, 0.88)
	for pf in pad_fracs:
		var pd := float(pf) * _course_len
		var sp := _sample_course_at_dist(pd)
		var pt: Vector3 = sp["tan"]; var pp: Vector3 = sp["pos"]
		var slen := 14.0
		var pn := Node3D.new(); pn.position = pp; pn.rotation.y = atan2(-pt.x, -pt.z); _course_root.add_child(pn)
		_add_box(pn, Vector3(5.2, 0.04, slen), Vector3(0.0, 0.10, 0.0), pad_m, false)
		var chevs := []
		for ci in range(4):
			var cn := Node3D.new(); pn.add_child(cn)
			_add_box(cn, Vector3(0.34, 0.05, 2.0), Vector3(-0.84, 0.14, 0.0), chev_m, false, Vector3(0, -38, 0))
			_add_box(cn, Vector3(0.34, 0.05, 2.0), Vector3(0.84, 0.14, 0.0), chev_m, false, Vector3(0, 38, 0))
			chevs.append(cn)
		_course_pads.append({"node": pn, "pos": pp, "len": slen, "chevs": chevs, "cooldown": 0.0})

	# 6. Golden Spinning Sea Stars (+60 each, enticing curves & straight chains!)
	var star_mesh := _make_star_mesh()
	var star_m := _solid_mat(Color(1.0, 0.86, 0.24), 0.18, 0.86, Color(1.0, 0.76, 0.18), 2.4)
	var star_d := 16.0
	var s_i := 0
	var star_step := 18.0 if not is_adv else 15.0
	while star_d < _course_len - 18.0:
		var sp := _sample_course_at_dist(star_d)
		var cp: Vector3 = sp["pos"]; var cr: Vector3 = sp["right"]; var hw := float(sp["half_w"])
		# Sweeping sine ribbon of stars rewarding active left-right carving!
		var off_u := sin(float(s_i) * 0.92 + 0.5) * minf(hw * 0.72, 6.4)
		var spos := cp + cr * off_u
		var smi := MeshInstance3D.new(); smi.mesh = star_mesh; smi.material_override = star_m
		smi.position = Vector3(spos.x, 1.65, spos.z); smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_course_root.add_child(smi)
		_course_stars.append({"node": smi, "pos": spos, "pts": 60, "collected": false, "phase": float(s_i) * 0.7})
		star_d += star_step
		s_i += 1
	_stars_total = _course_stars.size()

	# 7. Lead Aqua-Gold Dolphin Pacer leaping 18m ahead down the track!
	_lead_dolphin = Node3D.new(); _course_root.add_child(_lead_dolphin)
	_lead_dolphin_mat = _solid_mat(Color(0.32, 0.96, 0.88), 0.18, 0.25, Color(0.24, 0.96, 0.84), 1.45)
	var dbm := MeshInstance3D.new(); var dsm := SphereMesh.new(); dsm.radius = 0.42; dsm.height = 2.3
	dbm.mesh = dsm; dbm.material_override = _lead_dolphin_mat; dbm.rotation_degrees = Vector3(90, 0, 0); _lead_dolphin.add_child(dbm)
	_add_box(_lead_dolphin, Vector3(0.12, 0.52, 0.40), Vector3(0, 0.40, 0.05), _lead_dolphin_mat, false)


func _play_combo_chime(combo: int) -> void:
	var scale := [1.0, 1.122, 1.260, 1.498, 1.682, 2.0, 2.245]
	var p := float(scale[mini(maxi(0, combo - 1), scale.size() - 1)])
	_play_sfx(_wav_chime, -3.5, p)


func _pop_score(txt: String, col := Color(1.0, 0.94, 0.54)) -> void:
	if _score_pop_lbl == null: return
	_score_pop_lbl.text = txt
	_score_pop_lbl.add_theme_color_override("font_color", col)
	_score_pop_lbl.visible = true
	_score_pop_timer = 1.25
	if _toast_panel != null and _race_active:
		_toast_panel.visible = false; _toast_timer = 0.0


func _award_combo_points(base_pts: int, kind_tag: String, label: String, col: Color) -> void:
	var win := float(RACE_MODES[_race_mode]["combo_window"])
	_combo = (_combo + 1) if _combo_timer > 0.0 else 1
	_max_combo = maxi(_max_combo, _combo)
	_combo_timer = win
	var mult := clampi(1 + (_combo - 1) / 3, 1, 5)
	var gained := base_pts * mult
	_score += gained
	match kind_tag:
		"ring": _score_rings += gained
		"star": _score_stars += gained
		"pad": _score_pads += gained
	var m_txt := (" ×%d!" % mult) if mult >= 2 else ""
	_pop_score("+%d %s%s" % [gained, label, m_txt], col)


func _trigger_wind_dash() -> void:
	_wind_energy = maxf(0.0, _wind_energy - 22.0)
	_dash_timer = 1.50
	_boat_spd = maxf(_boat_spd, 26.5) # Explosive instant punch-in-the-seat ignition impulse!
	_cam_shake = 0.24
	_boost_ring_t = 0.0
	if _boost_ring != null:
		var back := Vector3(sin(_boat_yaw), 0.0, cos(_boat_yaw))
		_boost_ring.position = _boat_pos + back * 3.8 + Vector3(0.0, 0.72, 0.0)
		_boost_ring.rotation = Vector3(PI * 0.5, _boat_yaw, 0.0)
	_play_sfx(_wav_boost, -1.8, 1.18)
	if _race_active:
		_pop_score("⚡ 暴走氮气弹射！", Color(0.42, 1.0, 0.96))
	else:
		_show_toast("⚡ 暴走氮气弹射加速！")


func _enforce_course_borders_and_progress(prev_p: Vector3, cur_p: Vector3) -> void:
	if _course_samples.size() < 2: return
	# Continuous closest-segment projection so forward progress NEVER snaps backward on curves!
	var best_d := 99999.0
	var best_pt := cur_p
	var best_tan := Vector3(0, 0, -1)
	var best_right := Vector3(1, 0, 0)
	var best_hw := 9.0
	var best_dist_m := _course_progress_m
	var p2 := Vector2(cur_p.x, cur_p.z)
	for i in range(_course_samples.size() - 1):
		var a: Dictionary = _course_samples[i]; var b: Dictionary = _course_samples[i + 1]
		var pa: Vector3 = a["pos"]; var pb: Vector3 = b["pos"]
		var a2 := Vector2(pa.x, pa.z); var ab := Vector2(pb.x - pa.x, pb.z - pa.z)
		var u := clampf((p2 - a2).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var q2 := a2 + ab * u
		var d := p2.distance_to(q2)
		if d < best_d:
			best_d = d
			best_pt = Vector3(q2.x, 0.0, q2.y)
			best_tan = ((a["tan"] as Vector3).lerp(b["tan"] as Vector3, u)).normalized()
			best_right = ((a["right"] as Vector3).lerp(b["right"] as Vector3, u)).normalized()
			best_hw = lerpf(float(a["half_w"]), float(b["half_w"]), u)
			best_dist_m = lerpf(float(a["dist"]), float(b["dist"]), u)
	_course_progress_m = maxf(_course_progress_m, best_dist_m)
	var off := (cur_p - best_pt).dot(best_right)
	# Silky perpendicular-only cushion rail preserves 100% forward speed along the tangent!
	if absf(off) > best_hw - 0.55:
		var sgn := signf(off)
		var clamped := cur_p - best_right * (off - sgn * (best_hw - 0.68))
		_boat_pos = Vector3(clamped.x, 0.0, clamped.z)
		var tan_yaw := atan2(-best_tan.x, -best_tan.z)
		_boat_yaw = lerp_angle(_boat_yaw, tan_yaw, 0.14)
		if _border_bump_cd <= 0.0:
			_border_bump_cd = 0.70
			_boat_spd *= 0.90
			if _combo > 1:
				_combo = 0; _combo_timer = 0.0
				_pop_score("擦到浮球护栏 · 连击重置", Color(1.0, 0.62, 0.44))
				_play_sfx(_wav_splash, -7.5, 0.9)

	# Check Grand Triumph Finish Crossing (dist >= 98% of course OR crossing finish line!)
	var fin_d := cur_p.distance_to(_finish_pos)
	if _course_progress_m >= _course_len - 5.0 or (fin_d < 13.5 and prev_p.z > _finish_pos.z):
		_finish_race()


func _check_course_pickups(prev_p: Vector3, cur_p: Vector3) -> void:
	# 1. Scoring Rings
	for rg in _course_rings:
		if bool(rg["done"]): continue
		if _seg_dist_xz(prev_p, cur_p, rg["pos"]) <= float(rg["hit_r"]):
			rg["done"] = true
			_rings_hit += 1
			_wind_energy = minf(100.0, _wind_energy + 22.0)
			var k := String(rg["kind"])
			var pts := int(rg["pts"])
			var rm: StandardMaterial3D = rg["ring_mat"]
			if rm != null:
				rm.albedo_color = Color(0.28, 1.0, 0.68); rm.emission = Color(0.20, 0.98, 0.62); rm.emission_energy_multiplier = 3.2
			if k == "arch":
				_play_sfx(_wav_bell, -2.5, 1.15)
				_award_combo_points(pts, "ring", "石拱门黄金大环", Color(1.0, 0.92, 0.36))
			elif k == "gold":
				_play_sfx(_wav_bell, -3.5, 1.28)
				_award_combo_points(pts, "ring", "黄金弯心环", Color(1.0, 0.88, 0.32))
			else:
				_play_combo_chime(_combo + 1)
				_award_combo_points(pts, "ring", "穿环", Color(0.46, 0.96, 1.0))

	# 2. Golden Sea Stars (crisp rewarding pickup radius — rewards weaving!)
	for st in _course_stars:
		if bool(st["collected"]): continue
		if _seg_dist_xz(prev_p, cur_p, st["pos"]) <= 3.6:
			st["collected"] = true
			(st["node"] as Node3D).visible = false
			_stars_hit += 1
			_wind_energy = minf(100.0, _wind_energy + 14.0)
			_play_combo_chime(_combo + 1)
			_spawn_bottle_sparkle((st["pos"] as Vector3) + Vector3(0.0, 1.4, 0.0))
			_award_combo_points(int(st["pts"]), "star", "金星", Color(1.0, 0.92, 0.42))

	# 3. Emerald Speed Chevron Pads!
	for pd in _course_pads:
		if float(pd["cooldown"]) > 0.0: continue
		if _seg_dist_xz(prev_p, cur_p, pd["pos"]) <= 5.4:
			pd["cooldown"] = 3.0
			_speed_boost_t = 2.25
			_wind_energy = minf(100.0, _wind_energy + 38.0)
			_play_sfx(_wav_boost, -3.0, 1.10)
			_award_combo_points(150, "pad", "翡翠加速带", Color(0.42, 1.0, 0.86))


func _seg_dist_xz(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var ap := Vector2(p.x - a.x, p.z - a.z)
	var len_sq := ab.length_squared()
	var t := clampf(ap.dot(ab) / maxf(len_sq, 0.0001), 0.0, 1.0)
	return (ap - ab * t).length()


func _set_gate_visual(gi: int, state: String) -> void:
	var bg: Dictionary = _buoy_gates[gi]
	if String(bg["kind"]) == "arch":
		if state == "done":
			_arch_ring_mat.albedo_color = Color(0.28, 0.96, 0.68)
			_arch_ring_mat.emission = Color(0.18, 0.94, 0.62)
		elif state == "next":
			_arch_ring_mat.albedo_color = Color(1.0, 0.88, 0.34)
			_arch_ring_mat.emission = Color(1.0, 0.78, 0.24)
		else:
			_arch_ring_mat.albedo_color = Color(1.0, 0.80, 0.30)
			_arch_ring_mat.emission = Color(0.96, 0.72, 0.22)
		return
	var b_mat := bg["body_mat"] as StandardMaterial3D
	var l_mat := bg["lens_mat"] as StandardMaterial3D
	var h_mat := bg["halo_mat"] as StandardMaterial3D
	if state == "done":
		b_mat.albedo_color = Color(0.14, 0.62, 0.44)
		l_mat.albedo_color = Color(0.32, 1.0, 0.68); l_mat.emission = Color(0.22, 0.98, 0.60)
		h_mat.albedo_color = Color(0.36, 1.0, 0.72, 0.56); h_mat.emission = Color(0.24, 0.96, 0.64)
	elif state == "next":
		b_mat.albedo_color = Color(0.98, 0.72, 0.18)
		l_mat.albedo_color = Color(1.0, 0.90, 0.38); l_mat.emission = Color(1.0, 0.80, 0.22)
		h_mat.albedo_color = Color(1.0, 0.88, 0.42, 0.68); h_mat.emission = Color(1.0, 0.78, 0.24)
	else:
		b_mat.albedo_color = Color(0.84, 0.24, 0.20)
		l_mat.albedo_color = Color(1.0, 0.62, 0.32); l_mat.emission = Color(1.0, 0.48, 0.20)
		h_mat.albedo_color = Color(1.0, 0.72, 0.42, 0.38); h_mat.emission = Color(1.0, 0.56, 0.24)


func _check_drift_bottles() -> void:
	for i in range(_bottles.size()):
		var b: Dictionary = _bottles[i]
		if not bool(b["collected"]) and _boat_pos.distance_to(b["pos"]) < 6.4:
			_collect_bottle(i)


func _check_buoy_gates(prev_p: Vector3, cur_p: Vector3) -> void:
	# Free-cruise joyful buoy passing!
	for gi in range(_buoy_gates.size()):
		var bg: Dictionary = _buoy_gates[gi]
		if not (bg["node"] as Node3D).visible: continue
		if not bool(bg["done"]):
			var hit_r := 6.6 if String(bg["kind"]) == "arch" else 8.0
			if _seg_dist_xz(prev_p, cur_p, bg["pos"]) <= hit_r:
				bg["done"] = true
				_free_gates_cleared += 1
				_set_gate_visual(gi, "done")
				_play_sfx(_wav_bell, -4.5, 1.05 + float(mini(_free_gates_cleared, 6)) * 0.05)
				var tag := "穿过火山石拱门黄金环！" if String(bg["kind"]) == "arch" else "穿过航标门！"
				_show_toast("%s 自由巡航 %d/7 🚤" % [tag, _free_gates_cleared])
				_refresh_status()


func _spawn_firework_burst(pos: Vector3) -> void:
	var p := GPUParticles3D.new(); p.position = pos; p.one_shot = true; p.explosiveness = 0.96
	p.amount = 48; p.lifetime = 1.45; p.emitting = true
	var cols := [Color(1.0, 0.86, 0.34), Color(1.0, 0.44, 0.38), Color(0.36, 0.96, 0.88), Color(1.0, 0.96, 0.90)]
	var c: Color = cols[_rng.randi() % cols.size()]
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.25
	pm.direction = Vector3(0, 1, 0); pm.spread = 180.0; pm.gravity = Vector3(0, -4.2, 0)
	pm.initial_velocity_min = 4.5; pm.initial_velocity_max = 10.5
	p.process_material = pm
	var sm := SphereMesh.new(); sm.radius = 0.14; sm.height = 0.28
	sm.material = _solid_mat(c, 0.15, 0.0, c, 4.2)
	p.draw_pass_1 = sm; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fireworks_root.add_child(p)
	var fl := _add_light(_fireworks_root, pos, c, 5.5, 28.0)
	var tw := create_tween()
	tw.tween_property(fl, "light_energy", 0.0, 0.85)
	tw.tween_callback(func() -> void:
		if is_instance_valid(fl): fl.queue_free()
	)
	get_tree().create_timer(2.2).timeout.connect(func() -> void:
		if is_instance_valid(p): p.queue_free()
	)


func _open_race_menu() -> void:
	_race_menu_open = true
	_menu_open = false; if _menu_panel != null: _menu_panel.visible = false
	_result_open = false; if _result_panel != null: _result_panel.visible = false
	if _race_cas_best_lbl != null:
		_race_cas_best_lbl.text = _format_best_line("casual")
	if _race_adv_best_lbl != null:
		_race_adv_best_lbl.text = _format_best_line("advanced")
	if _race_menu_panel != null:
		_race_menu_panel.visible = true


func _close_race_menu() -> void:
	_race_menu_open = false
	if _race_menu_panel != null: _race_menu_panel.visible = false


func _format_best_line(mode: String) -> String:
	var bs := WorldHub.get_coast_best_score(mode)
	var bt := WorldHub.get_coast_best_time(mode)
	var cup := WorldHub.get_coast_trophy_for_mode(mode)
	var m: Dictionary = RACE_MODES[mode]
	var thr := "S/金 ≥%d · A/银 ≥%d · B/铜 ≥%d" % [int(m["s_score"]), int(m["a_score"]), int(m["b_score"])]
	if bs <= 0:
		return "暂无成绩 · %s" % thr
	return "最高 %d分（%s · %.1fs） · %s" % [bs, _cup_label(cup), maxf(0.0, bt), thr]


func _cup_label(cup: int) -> String:
	return "金杯 🏆" if cup >= 3 else ("银杯 🥈" if cup == 2 else ("铜杯 🥉" if cup == 1 else "完赛"))


func _rank_label(mode: String, sc: int) -> String:
	var m: Dictionary = RACE_MODES[mode]
	if sc >= int(m["s_score"]): return "S"
	if sc >= int(m["a_score"]): return "A"
	if sc >= int(m["b_score"]): return "B"
	return "C"


func _start_race(mode: String) -> void:
	if not RACE_MODES.has(mode): return
	_close_race_menu()
	_result_open = false; if _result_panel != null: _result_panel.visible = false
	_race_active = true
	_race_mode = mode
	_race_time = 0.0
	_score = 0; _score_rings = 0; _score_stars = 0; _score_pads = 0
	_rings_hit = 0; _stars_hit = 0
	_combo = 0; _max_combo = 0; _combo_timer = 0.0
	_wind_energy = 70.0; _dash_timer = 0.0; _speed_boost_t = 0.0
	_course_progress_m = 0.0; _border_bump_cd = 0.0

	# Hide old free-cruise buoy gates cleanly during one-way sprint!
	for gi in range(_buoy_gates.size()):
		if gi != 6: (_buoy_gates[gi]["node"] as Node3D).visible = false
	for sp in _speed_strips:
		(sp["node"] as Node3D).visible = false

	_build_course(mode)
	var start_sp := _sample_course_at_dist(0.0)
	var s_tan: Vector3 = start_sp["tan"]
	_boat_pos = start_sp["pos"]
	_boat_yaw = atan2(-s_tan.x, -s_tan.z)
	_boat_spd = 14.0 # Instant roaring motorboat launch!
	_full_sail = true
	_sailing = true
	_sail_cam_mode = 0
	_cam_yaw = 0.0; _cam_pitch = 0.06; _cam_snap = true
	_walker.set_helm_mode(true)
	_walker.set_first_person(false)

	_play_sfx(_wav_bell, -3.0, 1.0)
	_show_toast("🚀 沿流光航道全速冲刺！按住 Space/Shift 氮气涡轮加速 · 偏线吃金环/金星拿 S 级！")
	_refresh_status()


func _finish_race() -> void:
	_race_active = false
	var m: Dictionary = RACE_MODES[_race_mode]
	var time_bonus := maxi(0, int(round((float(m["par_time"]) - _race_time) * 50.0)))
	var combo_bonus := _max_combo * 50
	var total_score := _score + time_bonus + combo_bonus
	var rank := _rank_label(_race_mode, total_score)
	var cup := 3 if rank == "S" else (2 if rank == "A" else (1 if rank == "B" else 0))

	var prev_unlocked := _get_unlocked_skins()
	var is_new := WorldHub.record_coast_race(_race_mode, _race_time, cup, total_score)
	var now_unlocked := _get_unlocked_skins()
	var newly_unlocked_names := []
	for sk in SAIL_SKINS:
		var sid := String(sk["id"])
		if now_unlocked.has(sid) and not prev_unlocked.has(sid):
			newly_unlocked_names.append(String(sk["name"]))
	_firework_timer = 5.0
	_firework_next_burst = 0.05
	_spawn_firework_burst(_finish_pos + Vector3(0, 15.0, 0.0))
	_play_sfx(_wav_finish, -2.5, 1.0)

	var unlock_line := ("\n✨ 解锁新艇装：%s（按 L 切换）" % ", ".join(newly_unlocked_names)) if newly_unlocked_names.size() > 0 else ""
	var new_tag := "  ·  新纪录！" if is_new else ""
	var postmark_line := "\n📮 传送亭明信片已加盖%s邮戳（%d分）" % [("金杯" if cup >= 3 else ("银杯" if cup == 2 else "铜杯")), WorldHub.get_coast_best_score(_race_mode)] if cup >= 1 else ""
	if _result_title_lbl != null:
		_result_title_lbl.text = "%s · %s 级 · %s" % [String(m["title"]), rank, _cup_label(cup)]
	if _result_body_lbl != null:
		_result_body_lbl.text = (
			"总分：%d 分%s   |   用时：%.2fs\n" +
			"穿环 (%d/%d)：+%d   ·   金星 (%d/%d)：+%d   ·   加速带：+%d\n" +
			"最高连击 (%d)：+%d   ·   速度奖：+%d\n" +
			"历史最高：%d 分   (S ≥%d / A ≥%d / B ≥%d)%s%s"
		) % [
			total_score, new_tag, _race_time,
			_rings_hit, _rings_total, _score_rings, _stars_hit, _stars_total, _score_stars, _score_pads,
			_max_combo, combo_bonus, time_bonus,
			WorldHub.get_coast_best_score(_race_mode), int(m["s_score"]), int(m["a_score"]), int(m["b_score"]),
			unlock_line, postmark_line
		]
	_result_open = true
	if _toast_panel != null: _toast_panel.visible = false; _toast_timer = 0.0
	if _score_pop_lbl != null: _score_pop_lbl.visible = false
	if _result_panel != null: _result_panel.visible = true
	_refresh_status()


func _cancel_race_to_cruise() -> void:
	_race_active = false
	_result_open = false; if _result_panel != null: _result_panel.visible = false
	if _score_pop_lbl != null: _score_pop_lbl.visible = false
	_clear_course()
	# Restore free-cruise bay buoys & bring boat neatly back off Main Pier if far north
	for gi in range(_buoy_gates.size()):
		if gi != 7: (_buoy_gates[gi]["node"] as Node3D).visible = true
		_buoy_gates[gi]["done"] = false
		_set_gate_visual(gi, "idle")
	if _boat_pos.z < -120.0:
		_boat_pos = DOCKS[0]["boat_spot"]; _boat_yaw = 0.0; _boat_spd = 0.0
	_free_gates_cleared = 0
	_refresh_status()


# ---------- Motorboat Hull Livery Unlock & Switching ----------

func _get_unlocked_skins() -> Array[String]:
	var res: Array[String] = ["classic"]
	var best_any := WorldHub.get_coast_best_trophy()
	var adv_cup := WorldHub.get_coast_trophy_for_mode("advanced")
	if best_any >= 1:
		res.append("coral")
	if best_any >= 3 or adv_cup >= 2:
		res.append("gold_star")
	return res


func _get_skin_name(skin_id: String) -> String:
	for sk in SAIL_SKINS:
		if String(sk["id"]) == skin_id: return String(sk["name"])
	return "海湾白蓝艇"


func _load_saved_sail_skin() -> void:
	var saved := WorldHub.coast_sail_skin
	if _get_unlocked_skins().has(saved):
		_apply_sail_skin(saved, true)
	else:
		_apply_sail_skin("classic", true)


func _apply_sail_skin(skin_id: String, silent := false) -> void:
	_sail_skin_id = skin_id
	WorldHub.set_coast_sail_skin(skin_id)
	if _boat_hull_mi != null and _sail_mats.has(skin_id):
		_boat_hull_mi.material_override = _sail_mats[skin_id]
	if _boat_foredeck_mi != null and _sail_mats.has(skin_id):
		_boat_foredeck_mi.material_override = _sail_mats[skin_id]
	if _hull_accent_mats.has(skin_id):
		var am: StandardMaterial3D = _hull_accent_mats[skin_id]
		if _boat_arch_accent_mi != null: _boat_arch_accent_mi.material_override = am
		if _outboard_cap_l != null: _outboard_cap_l.material_override = am
		if _outboard_cap_r != null: _outboard_cap_r.material_override = am
	if _boat_pennant != null and _pennant_mats.has(skin_id):
		_boat_pennant.material_override = _pennant_mats[skin_id]
	if _trim_mat != null:
		if skin_id == "coral":
			_trim_mat.albedo_color = Color(0.93, 0.30, 0.22)
		elif skin_id == "gold_star":
			_trim_mat.albedo_color = Color(0.96, 0.76, 0.26)
		else:
			_trim_mat.albedo_color = Color(0.10, 0.46, 0.84)
	# Dual LED bow headlights burn brightest on 曜夜鎏金艇!
	var is_star := (skin_id == "gold_star")
	if _bow_lantern_bulb_mat != null:
		_bow_lantern_bulb_mat.emission_energy_multiplier = 3.4 if is_star else 1.0
	if _bow_lantern_light != null:
		_bow_lantern_light.light_energy = 3.4 if is_star else 0.6
	if not silent:
		_play_sfx(_wav_chime, -5.0, 1.2)
		_show_toast("🚤 已切换汽艇涂装：【%s】" % _get_skin_name(skin_id))
	_refresh_status()


func _cycle_sail_skin() -> void:
	var unlocked := _get_unlocked_skins()
	if unlocked.size() <= 1:
		_show_toast("涂装暂仅解锁【海湾白蓝艇】 · 获铜杯解锁珊瑚晚霞艇，金杯/进阶银杯解锁曜夜鎏金艇")
		return
	var idx := unlocked.find(_sail_skin_id)
	var next_id := unlocked[(idx + 1) % unlocked.size()]
	_apply_sail_skin(next_id, false)


func _update_prompt() -> void:
	_active_prompt = {}
	if _sailing:
		# Drift bottles now auto-collect on contact — only show E prompt when docking at a pier!
		if not _race_active:
			for di in range(DOCKS.size()):
				var d: Dictionary = DOCKS[di]
				if _boat_pos.distance_to(d["boat_spot"]) < 14.5:
					_active_prompt = {"type": "disembark", "idx": di, "label": "靠岸下船 → " + String(d["name"])}
					break
	elif not _polaroid_active:
		if _walker.is_sitting:
			_active_prompt = {"type": "stand", "label": "起身离开沙滩椅"}
		else:
			var best_d := 999.0
			for it in _interactables:
				var d := _walker.world_pos.distance_to(it["pos"])
				if d < float(it["radius"]) and d < best_d:
					best_d = d; _active_prompt = it
			# Allow boarding from pier end unless standing right at Regatta Signboard or Polaroid tripod
			var ap_type := String(_active_prompt.get("type", ""))
			var keep_local := (ap_type == "regatta") or (ap_type == "polaroid" and best_d < 1.35)
			if not keep_local and _walker.world_pos.distance_to(_boat_pos) < 11.2:
				_active_prompt = {"type": "board", "label": "登上疾风汽艇 · 破浪出发"}
			if _active_prompt.is_empty():
				for sd in _seats:
					var d := _walker.world_pos.distance_to(sd["pos"])
					if d < 1.5 and d < best_d: best_d = d; _active_prompt = {"type": "seat", "seat": sd, "label": sd["label"]}
	if _prompt_btn != null:
		_prompt_btn.visible = (not _active_prompt.is_empty()) and (not _menu_open) and (not _race_menu_open) and (not _result_open) and (not _polaroid_active) and (not WorldHub.is_menu_open())
		if _prompt_btn.visible: _prompt_btn.text = "E · " + String(_active_prompt["label"])


func _trigger_interact() -> void:
	if WorldHub.is_menu_open(): return
	if _polaroid_active: _exit_polaroid(); return
	if _active_prompt.is_empty(): return
	match String(_active_prompt.get("type", "")):
		"portal": WorldHub.open_selector("coast", _walker.active_id, _sfx_on, _bgm_on)
		"regatta": _open_race_menu()
		"board": _enter_boat()
		"disembark": _exit_boat(int(_active_prompt["idx"]))
		"bonfire": _set_bonfire(not _bonfire_on)
		"kiosk": _menu_open = true; _menu_panel.visible = true
		"seat":
			var sd: Dictionary = _active_prompt["seat"]
			_walker.sit_on(sd["pos"], float(sd["yaw"]), float(sd["height"]))
			_show_toast("惬意躺下吹海风，按 F 吃冷饮或 E 起身")
		"stand": _walker.stand_up(_walker.world_pos + Vector3(0.75 * sin(_walker.facing_yaw), 0.0, 0.75 * cos(_walker.facing_yaw)))
		"polaroid": _enter_polaroid(int(_active_prompt["idx"]))


func _enter_boat() -> void:
	_sailing = true; _sail_cam_mode = 0; _cam_yaw = 0.0; _cam_pitch = 0.08; _cam_snap = true
	_full_sail = true
	_wind_energy = maxf(_wind_energy, 85.0)
	_walker.set_helm_mode(true)
	_walker.set_first_person(false)
	_play_sfx(_wav_splash, -6.0, 1.0)
	_show_toast("已登艇！WASD 操控 · Space/Shift 暴走加速 · 长按转弯甩尾充能 · G 汽笛唤海豚 · T 开竞速")
	_refresh_status()


func _exit_boat(dock_idx: int) -> void:
	var d: Dictionary = DOCKS[dock_idx]
	_sailing = false; _boat_spd = 0.0
	if _race_active: _cancel_race_to_cruise()
	_walker.set_aboard(false)
	_walker.set_first_person(_first_person)
	_walker.place_at(d["land"], -PI * 0.5)
	_prev_walker_pos = d["land"]
	_cam_yaw = 1.45; _cam_pitch = 0.12; _cam_dist = 4.4; _cam_snap = true
	_show_toast("已靠岸【%s】！" % String(d["name"]))
	_refresh_status()


func _spawn_bottle_sparkle(pos: Vector3) -> void:
	var p := GPUParticles3D.new(); p.position = pos; p.one_shot = true; p.explosiveness = 0.94
	p.amount = 18; p.lifetime = 0.68; p.emitting = true
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.35
	pm.direction = Vector3(0, 1, 0); pm.spread = 58.0; pm.gravity = Vector3(0, -3.5, 0)
	pm.initial_velocity_min = 1.6; pm.initial_velocity_max = 3.4
	p.process_material = pm
	var sm := SphereMesh.new(); sm.radius = 0.055; sm.height = 0.11
	sm.material = _solid_mat(Color(0.56, 1.0, 0.88), 0.15, 0.0, Color(0.46, 0.98, 0.84), 2.4)
	p.draw_pass_1 = sm; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fireworks_root.add_child(p)
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if is_instance_valid(p): p.queue_free()
	)


func _collect_bottle(idx: int) -> void:
	var b: Dictionary = _bottles[idx]
	b["collected"] = true; (b["node"] as Node3D).visible = false; _bottles_found += 1
	_play_sfx(_wav_chime, -4.0, 1.12)
	_spawn_bottle_sparkle((b["pos"] as Vector3) + Vector3(0.0, 0.9, 0.0))
	_show_toast("✨ 捞起漂流瓶 %d/5：「%s」" % [_bottles_found, String(b["note"])])
	_refresh_status()


func _order_treat(idx: int) -> void:
	var tr: Dictionary = TREATS[idx]
	_walker.set_item(String(tr["name"]), String(tr["kind"]), tr["col"], tr["acc"])
	_menu_open = false; _menu_panel.visible = false
	_play_sfx(_wav_chime, -6.0, 1.12)
	_show_toast("拿到【%s】！按 F 逐口享用" % String(tr["name"]))
	_refresh_status()


func _on_item_consumed(left: int, max_b: int, fin: bool, _k: String) -> void:
	_show_toast("吃光啦，超清爽！" if fin else "海风配冷饮！还剩 %d/%d 口" % [left, max_b])
	_refresh_status()


func _sound_horn() -> void:
	if _horn_cooldown > 0.0: return
	_horn_cooldown = 1.6
	_play_sfx(_wav_horn, -4.5, 1.0)
	_horn_ring_t = 0.0
	if _horn_ring != null:
		_horn_ring.position = _boat_pos + Vector3(0.0, 0.25, 0.0)
	_dolphin_escort_t = 11.0
	_show_toast("呜——！汽艇鸣笛响起，海豚跃浪伴游而来！🐬")


func _enter_polaroid(idx: int) -> void:
	var vf: Dictionary = _viewfinders[idx]
	_polaroid_idx = idx; _polaroid_active = true; _polaroid_yaw = float(vf["yaw"]); _polaroid_pitch = 0.02; _polaroid_fov = 40.0
	_walker.set_first_person(true)
	_polaroid_overlay.visible = true; _dock_bar.visible = false; _prompt_btn.visible = false
	if _lh_beam_pivot != null and idx == 1: _lh_beam_pivot.visible = false
	_show_toast("拖拽调整构图 · 空格拍照闪光 · E/Esc 退出")


func _exit_polaroid() -> void:
	_polaroid_active = false; _polaroid_idx = -1
	_walker.set_first_person(_first_person)
	_polaroid_overlay.visible = false; _dock_bar.visible = true
	if _lh_beam_pivot != null: _lh_beam_pivot.visible = bool(PRESETS[_preset_idx]["beam_on"])


func _apply_viewpoint(idx: int) -> void:
	if _polaroid_active: _exit_polaroid()
	_close_race_menu()
	var vp: Dictionary = VIEWPOINTS[clampi(idx, 0, VIEWPOINTS.size() - 1)]
	if String(vp["mode"]) == "boat":
		_enter_boat(); return
	if _race_active: _cancel_race_to_cruise()
	if _sailing: _sailing = false; _walker.set_aboard(false); _walker.set_first_person(_first_person)
	if _walker.is_sitting: _walker.stand_up(_walker.world_pos)
	_walker.place_at(vp["pos"], float(vp["yaw"]))
	_prev_walker_pos = vp["pos"]
	_cam_yaw = float(vp["cam_yaw"]); _cam_pitch = float(vp["pitch"]); _cam_dist = float(vp["dist"]); _cam_snap = true
	_refresh_status()


# ---------- Input ----------

func _unhandled_input(event: InputEvent) -> void:
	if WorldHub.is_menu_open(): return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT: _dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			if _polaroid_active: _polaroid_fov = clampf(_polaroid_fov - 3.0, 22.0, 62.0)
			else: _cam_dist = clampf(_cam_dist - 0.4, 2.0, 8.5)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if _polaroid_active: _polaroid_fov = clampf(_polaroid_fov + 3.0, 22.0, 62.0)
			else: _cam_dist = clampf(_cam_dist + 0.4, 2.0, 8.5)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		if _polaroid_active:
			_polaroid_yaw -= mm.relative.x * 0.0045; _polaroid_pitch = clampf(_polaroid_pitch - mm.relative.y * 0.0038, -0.35, 0.42)
		else:
			_cam_yaw -= mm.relative.x * 0.006; _cam_pitch = clampf(_cam_pitch + mm.relative.y * 0.005, -0.35, 0.65)
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if _menu_open:
			if kc == KEY_ESCAPE: _menu_open = false; _menu_panel.visible = false; return
			if kc >= KEY_1 and kc <= KEY_4: _order_treat(kc - KEY_1); return
		if _race_menu_open:
			if kc == KEY_ESCAPE: _close_race_menu(); return
			if kc == KEY_1: _start_race("casual"); return
			if kc == KEY_2: _start_race("advanced"); return
		if _result_open:
			if kc == KEY_ESCAPE: _cancel_race_to_cruise(); return
			if kc == KEY_1 or kc == KEY_R: _start_race(_race_mode); return
			if kc == KEY_2: _start_race("advanced" if _race_mode == "casual" else "casual"); return
		if _polaroid_active:
			if kc == KEY_ESCAPE or kc == KEY_E: _exit_polaroid(); return
			if kc == KEY_SPACE:
				_polaroid_flash = 0.90; _play_sfx(_wav_chime, -5.0, 1.4)
				_polaroid_stamp_lbl.text = "已定格 · 椰风白湾 · " + PRESETS[_preset_idx]["name"]; return
		match kc:
			KEY_1: _apply_preset(0)
			KEY_2: _apply_preset(1)
			KEY_3: _apply_preset(2)
			KEY_F1: _apply_viewpoint(0)
			KEY_F2: _apply_viewpoint(1)
			KEY_F3: _apply_viewpoint(2)
			KEY_F4: _apply_viewpoint(3)
			KEY_F5: _apply_viewpoint(4)
			KEY_F6: _apply_viewpoint(5)
			KEY_E: _trigger_interact()
			KEY_T: _open_race_menu()
			KEY_L: _cycle_sail_skin()
			KEY_Q:
				if _sailing: _full_sail = not _full_sail; _show_toast("引擎档位：" + ("极速档！" if _full_sail else "巡航档")); _refresh_status()
			KEY_G: _sound_horn()
			KEY_F:
				if not _sailing and not _walker.trigger_eat(): _show_toast("手里还没拿冷饮，去椰风冷饮站按 E 点一份")
			KEY_TAB: _walker.cycle_character()
			KEY_V:
				if _sailing:
					_sail_cam_mode = (_sail_cam_mode + 1) % 3; _cam_snap = true
					_walker.set_helm_mode(_sail_cam_mode != 1)
					_walker.set_first_person(_sail_cam_mode == 1)
					_show_toast(["艇尾追随视角", "艇头劈浪视角", "高空俯视视角"][_sail_cam_mode])
				else:
					_first_person = not _first_person; _walker.set_first_person(_first_person)
				_refresh_status()
			KEY_SPACE:
				if _sailing and _dash_timer <= 0.12 and _wind_energy >= 24.0:
					_trigger_wind_dash()
			KEY_R:
				if _sailing and _race_active: _start_race(_race_mode)
				elif _sailing: _open_race_menu()
				else: _show_toast("跑步巡航：" + ("开" if _walker.toggle_run_cruise() else "关"))
			KEY_M: _toggle_sfx()
			KEY_B: _toggle_bgm()
			KEY_H: _hud_root.visible = not _hud_root.visible


func _toggle_sfx() -> void:
	_sfx_on = not _sfx_on; _walker.set_sfx_enabled(_sfx_on)
	if _sfx_on: _surf_player.play()
	else:
		_surf_player.stop()
		if _engine_player != null: _engine_player.stop()
	_refresh_status()
func _toggle_bgm() -> void:
	_bgm_on = not _bgm_on
	if _bgm_on: _bgm_player.play(); _show_toast("已开启海岛尤克里里轻音乐")
	else: _bgm_player.stop(); _show_toast("已静音背景音乐")
	_refresh_status()


# ---------- UI (Digital Speedometer + Heading Compass + Nitro Bar + Modals + Gold E Button) ----------

class BrassCompass extends Control:
	var speed_kt := 0.0
	var boost_on := false
	var boat_yaw := 0.0
	var has_target := false
	var target_angle := 0.0
	var accent_col := Color(0.28, 0.94, 1.0)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		var bezel := Color(0.32, 0.88, 1.0, 0.96) if boost_on else Color(0.82, 0.72, 0.44, 0.94)
		var ring_bg := Color(0.14, 0.24, 0.30, 0.90)
		# Crisp dark marine speed dial + brushed bezel
		draw_circle(c, r + 4.0, Color(0.03, 0.09, 0.14, 0.88))
		draw_arc(c, r + 3.5, 0.0, TAU, 48, bezel, 2.8, true)
		# Speed arc gauge (240° sweep from bottom-left 150° to bottom-right 390° = 0..64 kt!)
		var a0 := deg_to_rad(135.0)
		var sweep := deg_to_rad(270.0)
		draw_arc(c, r - 6.0, a0, a0 + sweep, 40, ring_bg, 6.0, true)
		var frac := clampf(speed_kt / 86.0, 0.0, 1.0)
		if frac > 0.01:
			var sp_col := Color(0.42, 1.0, 0.92) if boost_on else (Color(1.0, 0.78, 0.28) if frac > 0.68 else accent_col)
			draw_arc(c, r - 6.0, a0, a0 + sweep * frac, 40, sp_col, 6.5, true)
		# Redline turbo zone indicator ticks near top-right
		for ti in range(13):
			var u := float(ti) / 12.0
			var ta := a0 + sweep * u
			var d := Vector2(cos(ta), sin(ta))
			var major := (ti % 3 == 0)
			var tcol := Color(1.0, 0.48, 0.30, 0.88) if u >= 0.74 else Color(0.86, 0.92, 0.96, 0.68)
			draw_line(c + d * (r - (16.0 if major else 12.5)), c + d * (r - 9.0), tcol, 2.0 if major else 1.2, true)
		# Center numeric speed readout!
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(c.x - 36, c.y + 4), "%d" % int(round(speed_kt)), HORIZONTAL_ALIGNMENT_CENTER, 72, 24, Color(0.98, 1.0, 1.0) if not boost_on else Color(0.46, 1.0, 0.94))
			draw_string(font, Vector2(c.x - 24, c.y + 20), "KT", HORIZONTAL_ALIGNMENT_CENTER, 48, 10, Color(0.72, 0.90, 0.96, 0.88))
			draw_string(font, Vector2(c.x - 10, c.y - r + 24), "北", HORIZONTAL_ALIGNMENT_CENTER, 20, 9, Color(0.86, 0.78, 0.56, 0.65))
		# Outer rim heading pip (crimson-gold) & Finish Gate waypoint pip (bright gold)!
		var bd := Vector2(-sin(boat_yaw), -cos(boat_yaw))
		draw_circle(c + bd * (r + 1.0), 3.4, Color(0.98, 0.38, 0.30, 0.95))
		if has_target:
			var td := Vector2(-sin(target_angle), -cos(target_angle))
			var tp := Vector2(-td.y, td.x)
			var p_tip := c + td * (r + 1.0)
			draw_colored_polygon(PackedVector2Array([
				p_tip + td * 5.0,
				p_tip - td * 7.5 + tp * 5.2,
				p_tip - td * 7.5 - tp * 5.2,
			]), Color(1.0, 0.88, 0.30, 1.0))


func _make_style(bg: Color, border := Color(0.56, 0.86, 0.90, 0.54), radius := 10, pad_x := 8, pad_y := 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new(); sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(1); sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x; sb.content_margin_right = pad_x; sb.content_margin_top = pad_y; sb.content_margin_bottom = pad_y
	return sb


func _make_btn(text: String, cb: Callable, fs := 12) -> Button:
	var b := Button.new(); b.text = text; b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs); b.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	b.add_theme_stylebox_override("normal", _make_style(Color(0.06, 0.16, 0.22, 0.84), Color(0.56, 0.86, 0.90, 0.54), 10, 7, 5))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.12, 0.34, 0.44, 0.94), Color(0.76, 0.96, 1.0, 0.90), 10, 7, 5))
	b.pressed.connect(cb); return b


func _build_ui() -> void:
	var cl := CanvasLayer.new(); add_child(cl)
	_hud_root = Control.new(); _hud_root.set_anchors_preset(Control.PRESET_FULL_RECT); _hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(_hud_root)

	# Polaroid instant frame (opaque cream paper!)
	_polaroid_overlay = Control.new(); _polaroid_overlay.set_anchors_preset(Control.PRESET_FULL_RECT); _polaroid_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE; _polaroid_overlay.visible = false; _hud_root.add_child(_polaroid_overlay)
	var bc := Color(0.97, 0.95, 0.90, 1.0)
	var tb := ColorRect.new(); tb.color = bc; tb.anchor_right = 1.0; tb.offset_bottom = 42.0; _polaroid_overlay.add_child(tb)
	var bb := ColorRect.new(); bb.color = bc; bb.anchor_top = 1.0; bb.anchor_right = 1.0; bb.anchor_bottom = 1.0; bb.offset_top = -90.0; _polaroid_overlay.add_child(bb)
	var lb := ColorRect.new(); lb.color = bc; lb.anchor_bottom = 1.0; lb.offset_right = 108.0; _polaroid_overlay.add_child(lb)
	var rb := ColorRect.new(); rb.color = bc; rb.anchor_left = 1.0; rb.anchor_right = 1.0; rb.anchor_bottom = 1.0; rb.offset_left = -108.0; _polaroid_overlay.add_child(rb)
	_polaroid_stamp_lbl = Label.new(); _polaroid_stamp_lbl.text = "椰风白湾 · 碧海疾驰  |  拖拽构图 · 空格拍照 · E/Esc 退出"
	_polaroid_stamp_lbl.add_theme_font_size_override("font_size", 22); _polaroid_stamp_lbl.add_theme_color_override("font_color", Color(0.16, 0.24, 0.28))
	_polaroid_stamp_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); _polaroid_stamp_lbl.offset_top = -62.0; _polaroid_stamp_lbl.offset_bottom = -22.0; _polaroid_stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_polaroid_overlay.add_child(_polaroid_stamp_lbl)
	_flash_rect = ColorRect.new(); _flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT); _flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; _flash_rect.color = Color(1, 1, 1, 0); _polaroid_overlay.add_child(_flash_rect)

	var sp := PanelContainer.new(); sp.position = Vector2(18, 16); sp.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.14, 0.20, 0.82))); _hud_root.add_child(sp)
	_status_lbl = Label.new(); _status_lbl.add_theme_font_size_override("font_size", 14); _status_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0)); sp.add_child(_status_lbl)

	# Active Sprint Score Card + Nitro Turbo Bar (also shown in free-cruise boating!)
	_race_panel = PanelContainer.new(); _race_panel.position = Vector2(18, 54); _race_panel.visible = false
	var rps := _make_style(Color(0.05, 0.16, 0.24, 0.90), Color(0.42, 0.92, 1.0, 0.90), 12, 12, 8); rps.set_border_width_all(2)
	_race_panel.add_theme_stylebox_override("panel", rps)
	var rvb := VBoxContainer.new(); rvb.add_theme_constant_override("separation", 6); _race_panel.add_child(rvb)
	_race_lbl = Label.new(); _race_lbl.add_theme_font_size_override("font_size", 15); _race_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	rvb.add_child(_race_lbl)
	var bar_bg := ColorRect.new(); bar_bg.color = Color(0.04, 0.10, 0.14, 0.92); bar_bg.custom_minimum_size = Vector2(280, 14)
	_energy_fill = ColorRect.new(); _energy_fill.color = Color(0.24, 0.94, 0.98, 0.95); _energy_fill.size = Vector2(150, 14)
	bar_bg.add_child(_energy_fill)
	_energy_lbl = Label.new(); _energy_lbl.text = "氮气加速 [Space / Shift]"; _energy_lbl.add_theme_font_size_override("font_size", 11)
	_energy_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_energy_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.14))
	_energy_lbl.add_theme_constant_override("outline_size", 4)
	_energy_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_energy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _energy_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar_bg.add_child(_energy_lbl); rvb.add_child(bar_bg)
	_hud_root.add_child(_race_panel)

	# Crisp floating Score Popup above center action!
	_score_pop_lbl = Label.new(); _score_pop_lbl.visible = false
	_score_pop_lbl.anchor_left = 0.5; _score_pop_lbl.anchor_right = 0.5; _score_pop_lbl.anchor_top = 0.21; _score_pop_lbl.anchor_bottom = 0.21
	_score_pop_lbl.offset_left = -220.0; _score_pop_lbl.offset_right = 220.0; _score_pop_lbl.offset_top = -18.0; _score_pop_lbl.offset_bottom = 18.0
	_score_pop_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_pop_lbl.add_theme_font_size_override("font_size", 24)
	_score_pop_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.08, 0.14))
	_score_pop_lbl.add_theme_constant_override("outline_size", 6)
	_hud_root.add_child(_score_pop_lbl)

	# Top-Right Brass Nautical Wind & Course Progress Dial!
	_compass_box = Control.new()
	_compass_box.anchor_left = 1.0; _compass_box.anchor_right = 1.0
	_compass_box.offset_left = -192.0; _compass_box.offset_right = -16.0; _compass_box.offset_top = 14.0; _compass_box.offset_bottom = 226.0
	_compass_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_widget = BrassCompass.new()
	_compass_widget.position = Vector2(30.0, 0.0); _compass_widget.size = Vector2(116.0, 116.0)
	_compass_widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_box.add_child(_compass_widget)
	var cp_panel := PanelContainer.new(); cp_panel.position = Vector2(0.0, 120.0); cp_panel.size = Vector2(176.0, 74.0)
	cp_panel.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.12, 0.18, 0.86), Color(0.86, 0.70, 0.34, 0.82), 10, 8, 6))
	var cp_vb := VBoxContainer.new(); cp_vb.add_theme_constant_override("separation", 4); cp_panel.add_child(cp_vb)
	_compass_info_lbl = Label.new(); _compass_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compass_info_lbl.add_theme_font_size_override("font_size", 12); _compass_info_lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	cp_vb.add_child(_compass_info_lbl)
	var prog_bg := ColorRect.new(); prog_bg.color = Color(0.10, 0.18, 0.24, 0.92); prog_bg.custom_minimum_size = Vector2(154, 7)
	_prog_fill = ColorRect.new(); _prog_fill.color = Color(1.0, 0.86, 0.30, 0.96); _prog_fill.size = Vector2(0, 7)
	prog_bg.add_child(_prog_fill); cp_vb.add_child(prog_bg)
	_compass_box.add_child(cp_panel)
	_hud_root.add_child(_compass_box)

	# Large, unmistakable gold-bordered E interact button (480x58, 20px!)
	_prompt_btn = Button.new(); _prompt_btn.focus_mode = Control.FOCUS_NONE; _prompt_btn.visible = false
	_prompt_btn.add_theme_font_size_override("font_size", 20); _prompt_btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	var pn := _make_style(Color(0.06, 0.20, 0.28, 0.94), Color(0.98, 0.82, 0.44, 0.96), 14); pn.set_border_width_all(2)
	var ph := _make_style(Color(0.12, 0.36, 0.46, 0.98), Color(1.0, 0.92, 0.60, 1.0), 14); ph.set_border_width_all(2)
	_prompt_btn.add_theme_stylebox_override("normal", pn); _prompt_btn.add_theme_stylebox_override("hover", ph)
	_prompt_btn.pressed.connect(_trigger_interact)
	_prompt_btn.anchor_left = 0.5; _prompt_btn.anchor_right = 0.5; _prompt_btn.anchor_top = 0.75; _prompt_btn.anchor_bottom = 0.75
	_prompt_btn.offset_left = -240.0; _prompt_btn.offset_right = 240.0; _prompt_btn.offset_top = -29.0; _prompt_btn.offset_bottom = 29.0
	_hud_root.add_child(_prompt_btn)

	_toast_panel = PanelContainer.new(); _toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.14, 0.20, 0.92), Color(0.66, 0.92, 0.96, 0.78), 14, 18, 8))
	_toast_panel.anchor_left = 0.5; _toast_panel.anchor_right = 0.5; _toast_panel.anchor_top = 0.15; _toast_panel.anchor_bottom = 0.15
	_toast_panel.offset_left = -330.0; _toast_panel.offset_right = 330.0; _toast_panel.offset_top = -23.0; _toast_panel.offset_bottom = 23.0
	_toast_lbl = Label.new(); _toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 17); _toast_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.86))
	_toast_panel.add_child(_toast_lbl); _hud_root.add_child(_toast_panel)

	var modal_sb := _make_style(Color(0.04, 0.13, 0.20, 0.96), Color(0.96, 0.80, 0.38, 0.94), 18, 30, 26); modal_sb.set_border_width_all(2)

	# Drink kiosk ordering card (uniform large modal scale)
	_menu_panel = PanelContainer.new(); _menu_panel.visible = false
	_menu_panel.add_theme_stylebox_override("panel", modal_sb)
	_menu_panel.anchor_left = 0.5; _menu_panel.anchor_right = 0.5; _menu_panel.anchor_top = 0.5; _menu_panel.anchor_bottom = 0.5
	_menu_panel.offset_left = -280.0; _menu_panel.offset_right = 280.0; _menu_panel.offset_top = -235.0; _menu_panel.offset_bottom = 235.0
	var mv := VBoxContainer.new(); mv.alignment = BoxContainer.ALIGNMENT_CENTER; mv.add_theme_constant_override("separation", 14); _menu_panel.add_child(mv)
	var mt := Label.new(); mt.text = "椰风冷饮站 · 选一份清凉"; mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; mt.add_theme_font_size_override("font_size", 28); mt.add_theme_color_override("font_color", Color(0.99, 0.92, 0.70)); mv.add_child(mt)
	for i in range(TREATS.size()):
		var b := _make_btn("%d  %s" % [i + 1, String(TREATS[i]["name"])], func() -> void: _order_treat(i), 20)
		b.custom_minimum_size = Vector2(460, 58); mv.add_child(b)
	var mc_row := HBoxContainer.new(); mc_row.alignment = BoxContainer.ALIGNMENT_CENTER; mv.add_child(mc_row)
	var mc_btn := _make_btn("Esc 关闭", func() -> void: _menu_open = false; _menu_panel.visible = false, 18)
	mc_btn.custom_minimum_size = Vector2(240, 48); mc_row.add_child(mc_btn)
	_hud_root.add_child(_menu_panel)

	# Sprint Dual-Mode Picker Card (uniform 780x490 grand modal)
	_race_menu_panel = PanelContainer.new(); _race_menu_panel.visible = false
	_race_menu_panel.add_theme_stylebox_override("panel", modal_sb)
	_race_menu_panel.anchor_left = 0.5; _race_menu_panel.anchor_right = 0.5; _race_menu_panel.anchor_top = 0.5; _race_menu_panel.anchor_bottom = 0.5
	_race_menu_panel.offset_left = -390.0; _race_menu_panel.offset_right = 390.0; _race_menu_panel.offset_top = -245.0; _race_menu_panel.offset_bottom = 245.0
	var rv := VBoxContainer.new(); rv.alignment = BoxContainer.ALIGNMENT_CENTER; rv.add_theme_constant_override("separation", 15); _race_menu_panel.add_child(rv)
	var rt := Label.new(); rt.text = "🏁 椰风白湾 · 单程汽艇冲刺"; rt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rt.add_theme_font_size_override("font_size", 30); rt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.66)); rv.add_child(rt)
	var bc_btn := _make_btn("1  休闲启航线（360m 单程 · 穿环吃星冲终点）", func() -> void: _start_race("casual"), 21)
	bc_btn.custom_minimum_size = Vector2(690, 64); rv.add_child(bc_btn)
	_race_cas_best_lbl = Label.new(); _race_cas_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_race_cas_best_lbl.add_theme_font_size_override("font_size", 16); _race_cas_best_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.94)); rv.add_child(_race_cas_best_lbl)
	var ba_btn := _make_btn("2  进阶冲分杯（490m S弯 · 金环+加速带高分挑战）", func() -> void: _start_race("advanced"), 21)
	ba_btn.custom_minimum_size = Vector2(690, 64); rv.add_child(ba_btn)
	_race_adv_best_lbl = Label.new(); _race_adv_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_race_adv_best_lbl.add_theme_font_size_override("font_size", 16); _race_adv_best_lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.86)); rv.add_child(_race_adv_best_lbl)
	var rh := Label.new(); rh.text = "无风阻直驱油门 · 偏线吃金环/金星攒连击 · Space/Shift 暴走加速 · 转弯甩尾充能"; rh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rh.add_theme_font_size_override("font_size", 15); rh.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56)); rv.add_child(rh)
	var rhb := HBoxContainer.new(); rhb.alignment = BoxContainer.ALIGNMENT_CENTER; rhb.add_theme_constant_override("separation", 18); rv.add_child(rhb)
	if _btn_skin == null: pass
	var b_sk := _make_btn("切换涂装 (L)", _cycle_sail_skin, 18); b_sk.custom_minimum_size = Vector2(220, 52); rhb.add_child(b_sk)
	var b_cl := _make_btn("继续自由巡航 (Esc)", _close_race_menu, 18); b_cl.custom_minimum_size = Vector2(250, 52); rhb.add_child(b_cl)
	_hud_root.add_child(_race_menu_panel)

	# Finish Results Score Breakdown Card (uniform 780x470 grand modal!)
	_result_panel = PanelContainer.new(); _result_panel.visible = false
	_result_panel.add_theme_stylebox_override("panel", modal_sb)
	_result_panel.anchor_left = 0.5; _result_panel.anchor_right = 0.5; _result_panel.anchor_top = 0.5; _result_panel.anchor_bottom = 0.5
	_result_panel.offset_left = -390.0; _result_panel.offset_right = 390.0; _result_panel.offset_top = -235.0; _result_panel.offset_bottom = 235.0
	var resv := VBoxContainer.new(); resv.alignment = BoxContainer.ALIGNMENT_CENTER; resv.add_theme_constant_override("separation", 22); _result_panel.add_child(resv)
	_result_title_lbl = Label.new(); _result_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title_lbl.add_theme_font_size_override("font_size", 34); _result_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.46)); resv.add_child(_result_title_lbl)
	_result_body_lbl = Label.new(); _result_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_body_lbl.add_theme_font_size_override("font_size", 19); _result_body_lbl.add_theme_constant_override("line_spacing", 8); _result_body_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0)); resv.add_child(_result_body_lbl)
	var rbh := HBoxContainer.new(); rbh.alignment = BoxContainer.ALIGNMENT_CENTER; rbh.add_theme_constant_override("separation", 18); resv.add_child(rbh)
	var b_re := _make_btn("1 再来一局", func() -> void: _start_race(_race_mode), 19); b_re.custom_minimum_size = Vector2(195, 56); rbh.add_child(b_re)
	var b_sw := _make_btn("2 换模式挑战", func() -> void: _start_race("advanced" if _race_mode == "casual" else "casual"), 19); b_sw.custom_minimum_size = Vector2(215, 56); rbh.add_child(b_sw)
	var b_ex := _make_btn("Esc 自由巡航", _cancel_race_to_cruise, 19); b_ex.custom_minimum_size = Vector2(215, 56); rbh.add_child(b_ex)
	_hud_root.add_child(_result_panel)

	var bar := PanelContainer.new(); bar.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.14, 0.20, 0.82)))
	_dock_bar = bar
	bar.anchor_left = 0.5; bar.anchor_right = 0.5; bar.anchor_top = 1.0; bar.anchor_bottom = 1.0
	bar.offset_left = -666.0; bar.offset_right = 666.0; bar.offset_top = -54.0; bar.offset_bottom = -12.0
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 4); hb.alignment = BoxContainer.ALIGNMENT_CENTER; bar.add_child(hb)
	for i in range(PRESETS.size()):
		hb.add_child(_make_btn("%d %s" % [i + 1, String(PRESETS[i]["name"])], func() -> void: _apply_preset(i)))
	for i in range(VIEWPOINTS.size()):
		hb.add_child(_make_btn("F%d %s" % [i + 1, String(VIEWPOINTS[i]["label"])], func() -> void: _apply_viewpoint(i)))
	_btn_char = _make_btn("Tab Luna", func() -> void: _walker.cycle_character())
	_btn_cam = _make_btn("V 视角", func() -> void:
		if _sailing:
			_sail_cam_mode = (_sail_cam_mode + 1) % 3; _cam_snap = true
			_walker.set_helm_mode(_sail_cam_mode != 1)
			_walker.set_first_person(_sail_cam_mode == 1)
		else:
			_first_person = not _first_person; _walker.set_first_person(_first_person)
		_refresh_status()
	)
	_btn_sail = _make_btn("Q 极速", func() -> void: _full_sail = not _full_sail; _refresh_status())
	_btn_skin = _make_btn("L 涂装", _cycle_sail_skin)
	_btn_race = _make_btn("T 竞速", _open_race_menu)
	_btn_horn = _make_btn("G 汽笛", _sound_horn)
	_btn_sfx = _make_btn("M 音效:开", _toggle_sfx)
	_btn_bgm = _make_btn("B 琴声:关", _toggle_bgm)
	_btn_eat = _make_btn("F 吃喝", func() -> void: _walker.trigger_eat())
	for b in [_btn_char, _btn_cam, _btn_sail, _btn_skin, _btn_race, _btn_horn, _btn_sfx, _btn_bgm, _btn_eat]: hb.add_child(b)
	_hud_root.add_child(bar)


func _show_toast(msg: String) -> void:
	if _toast_lbl == null or _toast_panel == null: return
	_toast_lbl.text = msg; _toast_panel.visible = true; _toast_timer = 3.2


func _refresh_hud_live() -> void:
	var spd_kt := absf(_boat_spd) * 1.94384
	var nitro_on := (_speed_boost_t > 0.0 or _dash_timer > 0.0)
	var boost_on := nitro_on or (_drift_boost_t > 0.0)
	if _compass_box != null:
		_compass_box.visible = (not _polaroid_active) and (not _result_open) and _sailing
	if _compass_widget != null:
		_compass_widget.speed_kt = spd_kt
		_compass_widget.boost_on = boost_on
		_compass_widget.boat_yaw = _boat_yaw
		if _race_active:
			var dv := _finish_pos - _boat_pos
			_compass_widget.has_target = true
			_compass_widget.target_angle = atan2(-dv.x, -dv.z)
		else:
			_compass_widget.has_target = false
		_compass_widget.queue_redraw()
	if _compass_info_lbl != null:
		var spd_tag := "氮气暴走!" if nitro_on else ("甩尾加速!" if _drift_boost_t > 0.0 else ("甩尾充能" if _drift_amt > 0.45 else ("极速档" if (_full_sail or _race_active) else "巡航档")))
		var pct := int(round((_course_progress_m / maxf(_course_len, 1.0)) * 100.0)) if _race_active else 0
		var kmh := spd_kt * 1.852
		var top_line := ("进度 %d%% · 距终点 %.0fm" % [pct, maxf(0.0, _course_len - _course_progress_m)]) if _race_active else ("双发喷射 · %s" % spd_tag)
		_compass_info_lbl.text = "%s\n%.0f km/h (%s)" % [top_line, kmh, spd_tag]
		_compass_info_lbl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.96) if nitro_on else (Color(1.0, 0.90, 0.36) if (_drift_boost_t > 0.0 or _drift_amt > 0.45) else (Color(1.0, 0.86, 0.44) if _full_sail else Color(0.76, 0.94, 1.0))))
	if _prog_fill != null:
		var frac := clampf(_course_progress_m / maxf(_course_len, 1.0), 0.0, 1.0) if _race_active else clampf(spd_kt / 86.0, 0.0, 1.0)
		_prog_fill.size.x = 154.0 * frac
		_prog_fill.color = Color(0.42, 1.0, 0.96, 0.96) if boost_on else (Color(1.0, 0.86, 0.30, 0.96) if _race_active else Color(0.28, 0.88, 1.0, 0.92))
	if _race_panel != null:
		_race_panel.visible = _sailing and (not _polaroid_active) and (not _result_open)
		if _race_lbl != null:
			if _race_active:
				var mult := clampi(1 + (_combo - 1) / 3, 1, 5) if _combo > 0 else 1
				var combo_s := ("  连击×%d (%d)" % [mult, _combo]) if _combo > 0 else ""
				var mins := int(_race_time) / 60
				var secs := fmod(_race_time, 60.0)
				_race_lbl.text = "得分 %d%s  |  %02d:%04.1f  |  环 %d/%d  星 %d/%d" % [
					_score, combo_s, mins, secs, _rings_hit, _rings_total, _stars_hit, _stars_total
				]
			else:
				_race_lbl.text = "自由巡航  ·  长按转弯甩尾充能  ·  T 竞速"
		if _energy_fill != null:
			_energy_fill.size.x = 280.0 * clampf(_wind_energy / 100.0, 0.0, 1.0)
			_energy_fill.color = Color(0.42, 1.0, 0.96, 0.98) if boost_on else (Color(1.0, 0.88, 0.34, 0.98) if _drift_amt > 0.45 else (Color(0.24, 0.90, 1.0, 0.95) if _wind_energy >= 22.0 else Color(0.32, 0.56, 0.68, 0.85)))
		if _energy_lbl != null:
			_energy_lbl.text = "⚡ 暴走氮气喷射中！" if nitro_on else ("🌀 甩尾充能中 (+18%/s)!" if _drift_amt > 0.45 else ("⚡ 甩尾出弯加速中！" if _drift_boost_t > 0.0 else (("按住 Space/Shift 氮气加速 (%d%%)" % int(_wind_energy)) if _wind_energy >= 22.0 else ("氮气充能中 (%d%%)" % int(_wind_energy)))))


func _refresh_status() -> void:
	if _status_lbl != null:
		var mode := ("疾风汽艇 · %s" % _get_skin_name(_sail_skin_id)) if _sailing else "港湾漫步"
		var best_cup := WorldHub.get_coast_best_trophy()
		var cup_tag := (" · " + _cup_label(best_cup)) if best_cup > 0 else ""
		var hold := (" | 手持:%s(%d/4)" % [_walker.get_item_name(), _walker.get_bites_left()]) if (not _sailing and _walker.has_item()) else ""
		_status_lbl.text = "椰风白湾 · %s · %s  |  漂流瓶 %d/5%s%s" % [String(PRESETS[_preset_idx]["name"]), mode, _bottles_found, cup_tag, hold]
	if _btn_char != null: _btn_char.text = "Tab " + _walker.active_id.capitalize()
	if _btn_cam != null:
		_btn_cam.text = ("V " + ["艇尾", "艇头", "俯视"][_sail_cam_mode]) if _sailing else ("V 一称" if _first_person else "V 三称")
	if _btn_sail != null: _btn_sail.visible = _sailing; _btn_sail.text = "Q 极速" if _full_sail else "Q 巡航"
	if _btn_skin != null: _btn_skin.visible = _sailing; _btn_skin.text = "L 涂装"
	if _btn_race != null: _btn_race.visible = true; _btn_race.text = "T 重赛" if _race_active else "T 竞速"
	if _btn_horn != null: _btn_horn.visible = _sailing
	if _btn_sfx != null: _btn_sfx.text = "M 音效:开" if _sfx_on else "M 音效:关"
	if _btn_bgm != null: _btn_bgm.text = "B 琴声:开" if _bgm_on else "B 琴声:关"
	if _btn_eat != null: _btn_eat.visible = (not _sailing) and _walker.has_item()
	_refresh_hud_live()
