extends Node3D

# 《枕河灯巷 · 炭火烤串摊主》 (Pure-Keyboard 1–6 Charcoal Skewer Stall Showcase)
# Pure cinematic PBR, zero combat, zero mouse-drag dependency!
# Preserves Jiangnan canal, stone arch bridge, red lanterns, water reflections,
# lotus river lanterns (放莲花灯), and WorldPortal_snackstreet.
# Core gameplay loop:
#   - Walk up to the bridgehead Charcoal BBQ Stall and press E to enter Chef view (Esc packs up)
#   - 2 Modes: 晚市高峰 (90s rush, 1-3 star settlement + WorldHub vermilion seal) & 悠闲夜摊 (chill endless)
#   - 1-6: Load raw skewer / Flip (A/B independent cook progress + 180° hop) / Scrape burnt to bucket
#   - A/D (←/→): Switch raw ingredient (4 base + 大虾 Lv.2 + 脆皮年糕 Lv.3)
#   - Z / X / C: Brush honey sauce / Sprinkle cumin / Sprinkle chili (1x 微辣, 2x 特辣)
#   - Space: Wave palm fan (ember burst + 1.85x cook boost for 2.5s)
#   - F / Enter: Serve focused skewer to best matching queued customer (Luna / Skyler / Velvet)
#   - U: Copper-coin upgrades (visible 3D stove & street transforms!) · G: Fireworks · M SFX · B BGM

const TEX_DIR := "res://assets/textures/snackstreet/"

const STREET_X_MIN := -5.4
const STREET_X_MAX := 2.15
const STREET_Z_MIN := -15.4
const STREET_Z_MAX := 15.2
const CANAL_X_MIN := 2.2
const CANAL_X_MAX := 8.8
const EAST_X_MIN := 8.9
const EAST_X_MAX := 10.55
const WATER_Y := -0.78

const BRIDGE_Z_MIN := 0.2
const BRIDGE_Z_MAX := 3.8
const BRIDGE_X_MIN := 2.0
const BRIDGE_X_MAX := 9.0
const BRIDGE_PEAK := 1.05

const DECK2_Y := 3.80
const DECK2_X_MIN := -5.6
const DECK2_X_MAX := -1.0
const DECK2_Z_MIN := -8.4
const DECK2_Z_MAX := -1.8

const STAIR_X_MIN := -5.4
const STAIR_X_MAX := -3.7
const STAIR_Z_BOT := -14.0
const STAIR_Z_TOP := -8.4

const SHOP_X_MIN := -10.3
const SHOP_X_MAX := -5.5
const SHOP_Z_MIN := -8.3
const SHOP_Z_MAX := -2.1
const SHOP_DOOR_Z_MIN := -6.6
const SHOP_DOOR_Z_MAX := -3.8

# Relocated Skewer Shopfront tucked flush against West wall (aligned with Tea shop — wide open road!)
const STALL_CENTER := Vector3(-4.55, 0.0, 5.65)
const STALL_COL_MIN := Vector2(-5.25, 3.55)
const STALL_COL_MAX := Vector2(-3.88, 7.75)
const CHEF_STAND_POS := Vector3(-3.35, 0.0, 5.65)
const PORTAL_POS := Vector3(-4.35, 0.0, 11.20)
const LOTUS_BASKET_POS := Vector3(1.56, 0.0, 4.72)

const SLOT_LOCAL_X := [-1.05, -0.63, -0.21, 0.21, 0.63, 1.05]
const CUSTOMER_LOCAL_X := [-1.18, 0.0, 1.18]
const CUSTOMER_Z := 4.18
const CUSTOMER_SPECS := [
	{"id": "luna",    "name": "Luna",    "kind": "char", "h": 1.67, "fav": ["lamb", "corn"],       "spicy_bias": 0.45},
	{"id": "skyler",  "name": "Skyler",  "kind": "char", "h": 1.71, "fav": ["wing", "squid"],      "spicy_bias": 0.55},
	{"id": "velvet",  "name": "Velvet",  "kind": "char", "h": 1.65, "fav": ["shrimp", "ricecake"], "spicy_bias": 0.35},
	{"id": "eddie",   "name": "Eddie",   "kind": "npc",  "path": "res://assets/models/npcs/eddie.glb",   "h": 1.74, "fav": ["lamb", "squid"],    "spicy_bias": 0.85},
	{"id": "hughes",  "name": "Hughes",  "kind": "npc",  "path": "res://assets/models/npcs/hughes.glb",  "h": 1.76, "fav": ["lamb", "wing"],     "spicy_bias": 0.55},
	{"id": "matilda", "name": "Matilda", "kind": "npc",  "path": "res://assets/models/npcs/matilda.glb", "h": 1.66, "fav": ["corn", "ricecake"], "spicy_bias": 0.20},
	{"id": "radam",   "name": "Radam",   "kind": "npc",  "path": "res://assets/models/npcs/radam.glb",   "h": 1.74, "fav": ["squid", "shrimp"],  "spicy_bias": 0.65},
]
const CUSTOMER_NAMES := {
	"luna": "Luna 露娜", "skyler": "Skyler", "velvet": "Velvet",
	"eddie": "Eddie 艾迪", "hughes": "Hughes 休斯", "matilda": "Matilda 玛蒂", "radam": "Radam 拉达",
}

# Cooking math (tuned cozy-snappy & fair: ~6.2s generous golden window per side!)
const BASE_COOK_RATE := 0.052
const FAN_BOOST_MULT := 1.65
const FAN_BOOST_DUR := 2.50
const RUSH_DURATION := 90.0
const STAR_THRESHOLDS := [90, 180, 280] # 1★ / 2★ / 3★ 烟火老字号

const INGREDIENTS := [
	{"id": "lamb",     "name": "羊肉串",   "short": "羊肉", "spd": 1.00, "price": 12, "lv": 1, "raw_col": Color(0.84, 0.44, 0.40), "gold_col": Color(0.66, 0.30, 0.12)},
	{"id": "wing",     "name": "鸡翅",     "short": "鸡翅", "spd": 0.78, "price": 18, "lv": 1, "raw_col": Color(0.95, 0.76, 0.62), "gold_col": Color(0.76, 0.38, 0.10)},
	{"id": "squid",    "name": "鱿鱼须",   "short": "鱿鱼", "spd": 1.15, "price": 20, "lv": 1, "raw_col": Color(0.95, 0.88, 0.86), "gold_col": Color(0.78, 0.34, 0.24)},
	{"id": "corn",     "name": "甜玉米",   "short": "玉米", "spd": 0.85, "price": 14, "lv": 1, "raw_col": Color(0.98, 0.90, 0.44), "gold_col": Color(0.90, 0.62, 0.12)},
	{"id": "shrimp",   "name": "大虾",     "short": "大虾", "spd": 1.08, "price": 28, "lv": 2, "raw_col": Color(0.84, 0.76, 0.74), "gold_col": Color(0.94, 0.36, 0.18)},
	{"id": "ricecake", "name": "脆皮年糕", "short": "年糕", "spd": 0.90, "price": 22, "lv": 3, "raw_col": Color(0.98, 0.96, 0.90), "gold_col": Color(0.90, 0.66, 0.24)},
]

const UPGRADE_DEFS := [
	{"id": "lanterns",      "name": "满巷红灯笼加挂", "desc": "水巷双侧加挂成排红绸宫灯，灯影更暖更盛（点击免费开/关）"},
	{"id": "umbrellas",     "name": "沿河纸伞雅座",  "desc": "河畔展开 3 处朱柄油纸伞矮几雅座与地灯（点击免费开/关）"},
	{"id": "bridge_lights", "name": "古桥暖光串灯",  "desc": "石拱桥护栏拉满金暖串灯，倒映水面波光（点击免费开/关）"},
	{"id": "fireworks",     "name": "河岸大烟花炮筒", "desc": "架设东岸烟花架，开启后按 G 随时燃放水面倒影烟花"},
	{"id": "preset_cycle",  "name": "切换夜巷天色",  "desc": "一键在「黄昏蓝调 / 深夜灯影 / 雨后湿石」之间切换氛围"},
]

const PRESETS := [
	{
		"name": "黄昏蓝调",
		"sky_top": Color(0.08, 0.12, 0.24),
		"sky_hor": Color(0.52, 0.30, 0.30),
		"sky_gnd": Color(0.06, 0.08, 0.11),
		"sun_col": Color(1.0, 0.68, 0.44),
		"sun_eng": 0.78,
		"sun_rot": Vector3(-24.0, -52.0, 0.0),
		"amb_col": Color(0.24, 0.28, 0.42),
		"amb_eng": 0.56,
		"fog_col": Color(0.18, 0.18, 0.28),
		"fog_den": 0.010,
		"water_col": Color(0.05, 0.12, 0.16, 0.84),
		"stone_rough": 0.56,
		"lantern_mul": 0.92,
		"rain": false,
		"exp": 0.98,
	},
	{
		"name": "深夜灯影",
		"sky_top": Color(0.02, 0.04, 0.10),
		"sky_hor": Color(0.07, 0.11, 0.20),
		"sky_gnd": Color(0.02, 0.03, 0.05),
		"sun_col": Color(0.56, 0.68, 0.96),
		"sun_eng": 0.34,
		"sun_rot": Vector3(-42.0, 38.0, 0.0),
		"amb_col": Color(0.14, 0.18, 0.30),
		"amb_eng": 0.34,
		"fog_col": Color(0.04, 0.06, 0.12),
		"fog_den": 0.011,
		"water_col": Color(0.02, 0.06, 0.10, 0.86),
		"stone_rough": 0.56,
		"lantern_mul": 1.08,
		"rain": false,
		"exp": 0.96,
	},
	{
		"name": "雨后湿石",
		"sky_top": Color(0.08, 0.12, 0.18),
		"sky_hor": Color(0.24, 0.30, 0.36),
		"sky_gnd": Color(0.06, 0.08, 0.10),
		"sun_col": Color(0.68, 0.80, 0.94),
		"sun_eng": 0.50,
		"sun_rot": Vector3(-36.0, -28.0, 0.0),
		"amb_col": Color(0.18, 0.24, 0.32),
		"amb_eng": 0.44,
		"fog_col": Color(0.12, 0.16, 0.22),
		"fog_den": 0.014,
		"water_col": Color(0.04, 0.10, 0.14, 0.88),
		"stone_rough": 0.24,
		"lantern_mul": 1.02,
		"rain": true,
		"exp": 0.96,
	},
]

# ---------- Environment & Street Refs ----------
var _rng := RandomNumberGenerator.new()
var _tex_cache := {}
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _flagstone_mat: StandardMaterial3D
var _canal_mat: StandardMaterial3D
var _rain_particles: GPUParticles3D
var _activities_node: Node3D
var _lantern_glow_mat_lotus: StandardMaterial3D

var _lantern_mats: Array[StandardMaterial3D] = []
var _red_lantern_mats: Array[StandardMaterial3D] = []
var _lantern_lights: Array[Dictionary] = []
var _sway_lanterns: Array[Dictionary] = []
var _sway_banners: Array[Dictionary] = []
var _boats: Array[Dictionary] = []
var _vendors: Array[Dictionary] = []
var _visitors: Array[Dictionary] = []
var _stall_boxes: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _river_lanterns: Array[Dictionary] = []

# Upgrade 3D Groups
var _upg_lanterns_grp: Node3D
var _upg_umbrellas_grp: Node3D
var _upg_bridge_grp: Node3D
var _upg_fireworks_grp: Node3D
var _stove_lv2_grp: Node3D
var _stove_lv3_grp: Node3D
var _slot_lids: Array[Node3D] = []

# BBQ Stall 3D Props & Visuals
var _stall_root: Node3D
var _ember_mat: StandardMaterial3D
var _ember_light: OmniLight3D
var _coal_sparks: GPUParticles3D
var _fan_pivot: Node3D
var _fan_anim_t := 0.0
var _coin_box_pivot: Node3D
var _coin_box_t := 0.0
var _jar_pivots := {}       # "sauce"/"cumin"/"chili" -> Node3D
var _jar_anim_t := {"sauce": 0.0, "cumin": 0.0, "chili": 0.0}
var _basket_highlights := {} # ing_id -> MeshInstance3D
var _focus_ring_3d: Node3D
var _focus_ring_mat: StandardMaterial3D
var _bucket_world_pos := Vector3.ZERO
var _tray_world_pos: Array[Vector3] = []
var _grill_slot_anchors: Array[Node3D] = []
var _slot_smoke_mats: Array[StandardMaterial3D] = []
var _slot_smoke_parts: Array[GPUParticles3D] = []
var _slot_burst_parts: Array[GPUParticles3D] = []
var _flying_props: Array[Dictionary] = []
var _firework_shells: Array[Dictionary] = []
var _firework_sparks: Array[Dictionary] = []

# ---------- Walker & Camera ----------
var _walker: LanternWalker
var _cam: Camera3D
var _cam_yaw := 0.0
var _cam_pitch := 0.14
var _cam_dist := 4.8
var _cam_smooth_pos := Vector3.ZERO
var _cam_snap := true
var _dragging := false
var _first_person := false

# ---------- Progression & Persistent Economy ----------
var _coins := 0
var _stove_lv := 1
var _upgrades := {
	"lanterns": false,
	"umbrellas": false,
	"bridge_lights": false,
	"fireworks": false,
}
var _best_revenue := 0
var _best_stars := 0

# ---------- Core Cooking State (Legacy — safely decoupled from UI/interaction; stall 3D preserved) ----------
var _cooking := false
const BILLIARDS_KIOSK_POS := Vector3(1.42, 0.0, 9.00)
var _billiards: LanternBilliards
var _billiards_active := false
var _hidden_during_billiards: Array[Node3D] = []
var _saved_fog_den := 0.010
var _saved_shadow_dist := 48.0
var _bridge_mat: StandardMaterial3D
var _bridge_boost_grp: Node3D
var _boats_root: Node3D
var _game_mode := "rush" # "rush" (90s) | "chill" (endless)
var _mode_picker_open := false
var _upgrade_open := false
var _summary_open := false
var _round_active := false
var _round_time_left := RUSH_DURATION
var _round_revenue := 0
var _round_served := 0
var _round_perfect := 0
var _round_lost := 0
var _combo := 0
var _max_combo := 0
var _fever_active := false
var _fan_timer := 0.0
var _fan_cd := 0.0
var _selected_ing_idx := 0
var _focused_slot := 0
var _customer_spawn_cd := 0.4
var _last_summary := {}
var _firework_cd := 0.0
var _fever_pulse_phase := 0.0
var _last_lantern_mul := 1.05

# 6 Grill Slots
var _slots: Array[Dictionary] = []
# 3 Queued Customer Slots + 7-Character Rotating Rig Pool
var _customers: Array[Dictionary] = []
var _customer_rigs: Array[Dictionary] = [] # slot 0..2 active view ref + happy_t
var _customer_pool := {}                   # char_id -> rig dict
var _recent_customers: Array[String] = []
var _customer_deck: Array[Dictionary] = []
var _orders_spawned := 0

# ---------- Audio ----------
var _preset_idx := 0
var _sfx_on := true
var _bgm_on := false
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx := 0
var _canal_player: AudioStreamPlayer
var _sizzle_bed_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer

var _wav_drop: AudioStreamWAV
var _wav_flip: AudioStreamWAV
var _wav_sauce: AudioStreamWAV
var _wav_spice: AudioStreamWAV
var _wav_fan: AudioStreamWAV
var _wav_trash: AudioStreamWAV
var _wav_coin: AudioStreamWAV
var _wav_perfect: AudioStreamWAV
var _wav_fever: AudioStreamWAV
var _wav_fw_launch: AudioStreamWAV
var _wav_fw_burst: AudioStreamWAV
var _wav_chime: AudioStreamWAV
var _wav_buzz: AudioStreamWAV

# ---------- UI Refs ----------
var _hud_root: Control
var _roam_bar: PanelContainer
var _roam_status_lbl: Label
var _roam_status_panel: PanelContainer
var _prompt_btn: Button
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer := 0.0
var _btn_char: Button
var _btn_cam: Button
var _btn_run: Button
var _btn_eat: Button
var _btn_sfx: Button
var _btn_bgm: Button
var _active_prompt := {}
var _snack_menu_idx := 0
var _tea_menu_idx := 0
var _noodle_menu_idx := 0
var _dessert_menu_idx := 0

# Cooking UI
var _cook_hud: Control
var _top_hud_bar: PanelContainer
var _lbl_mode_timer: Label
var _lbl_coins: Label
var _lbl_revenue: Label
var _lbl_combo: Label
var _lbl_fan: Label
var _fever_banner: PanelContainer
var _fever_banner_lbl: Label
var _ing_strip: HBoxContainer
var _ing_cards: Array[Button] = []
var _slot_cards: Array[Dictionary] = []
var _btn_act_sauce: Button
var _btn_act_cumin: Button
var _btn_act_chili: Button
var _btn_act_fan: Button
var _btn_act_serve: Button
var _btn_act_fw: Button
var _btn_act_sfx: Button
var _btn_act_exit: Button
var _key_bar_lbl: Label
var _bubble_layer: Control
var _customer_bubbles: Array[Dictionary] = []
var _popup_layer: Control
var _popups: Array[Dictionary] = []

# Modals
var _mode_modal: PanelContainer
var _upgrade_modal: PanelContainer
var _upgrade_rows_box: VBoxContainer
var _upgrade_coins_lbl: Label
var _summary_modal: PanelContainer
var _summary_body_lbl: Label
var _summary_stars_lbl: Label
var _summary_title_lbl: Label


func _ready() -> void:
	_rng.seed = 20261224
	get_viewport().msaa_3d = Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	_fit_window_above_taskbar()

	_load_progress_from_hub()
	_init_slot_data()
	_setup_env()
	_build_ground_and_canal()
	_build_architecture()
	_build_bridge()
	_build_staircase_and_2f_terrace()
	_build_walkin_dessert_shop()
	_build_quiet_backdrop_shops()
	_build_bbq_stall()
	_build_canal_boats()
	_build_npcs_and_vendors()
	_build_lanterns_and_banners()
	_build_lotus_activity()
	_build_upgrade_groups()
	_build_rain_system()
	_build_billiards_entry_marker()
	var lb_scene := load("res://scenes/billiards/LanternBilliards.tscn") as PackedScene
	if lb_scene != null:
		_billiards = lb_scene.instantiate() as LanternBilliards
		add_child(_billiards)
		_billiards.exited.connect(_on_billiards_exited)
		_billiards.firework_requested.connect(_launch_firework_at_z)
		_billiards.bridge_opacity_changed.connect(set_bridge_opacity)
		_billiards.bridge_lights_boosted.connect(set_bridge_lights_boost)
		_billiards.big_moment.connect(_on_billiards_cheer)
	WorldHub.build_portal(self, "snackstreet", PORTAL_POS, 90.0)
	_interactables.append({"type": "billiards", "pos": BILLIARDS_KIOSK_POS, "radius": 2.40, "label": "开启《灯壶撞夜》· 河道发光桌球"})
	_interactables.append({"type": "bbq_shop", "pos": CHEF_STAND_POS, "radius": 2.25, "label": "炭火串铺 · 买串热宵夜暖暖身"})
	_interactables.append({"type": "tea_shop", "pos": Vector3(-3.25, 0.0, 1.0), "radius": 2.35, "label": "手作茶铺 · 来杯热茶暖手"})
	_interactables.append({"type": "noodle_shop", "pos": Vector3(0.10, 0.0, -5.6), "radius": 2.35, "label": "枕河面铺 · 吃碗热汤面"})
	_interactables.append({"type": "dessert_shop", "pos": Vector3(-7.95, 0.0, -3.6), "radius": 2.50, "label": "晚风甜汤铺 · 喝碗桂花甜汤"})
	_interactables.append({"type": "river_lantern", "pos": LOTUS_BASKET_POS, "radius": 1.48, "label": "放一盏莲花河灯许愿"})
	_interactables.append({"type": "portal", "pos": PORTAL_POS, "radius": 2.35, "label": WorldHub.get_portal_prompt("snackstreet")})

	_init_audio()
	_walker = LanternWalker.new()
	add_child(_walker)
	if WorldHub.saved_char_id != "":
		_walker.set_character(WorldHub.saved_char_id)
	_sfx_on = WorldHub.saved_sfx_on
	_walker.set_sfx_enabled(_sfx_on)
	if not _sfx_on and _canal_player != null:
		_canal_player.stop()
	_bgm_on = WorldHub.saved_bgm_on
	if _bgm_on and _bgm_player != null:
		_bgm_player.play()
	_walker.char_changed.connect(func(_id: String) -> void: _refresh_roam_status())
	_walker.item_consumed.connect(_on_walker_item_consumed)

	_setup_camera()
	_build_ui()
	_apply_preset(0)
	_apply_upgrades_visual()
	_spawn_at_bridgehead()
	_refresh_roam_status()
	_refresh_cook_hud()

	var arr_msg := WorldHub.consume_arrival_toast("snackstreet")
	if arr_msg != "":
		_show_toast(arr_msg)


func _load_progress_from_hub() -> void:
	WorldHub.load_snack_progress()
	_coins = WorldHub.snack_coins
	_stove_lv = clampi(WorldHub.snack_stove_lv, 1, 3)
	for k in ["lanterns", "umbrellas", "bridge_lights", "fireworks"]:
		_upgrades[k] = bool(WorldHub.snack_upgrades.get(k, false))
	_best_revenue = WorldHub.snack_best_revenue
	_best_stars = WorldHub.snack_best_stars


func _save_progress_to_hub() -> void:
	WorldHub.set_snack_economy(_coins, _stove_lv, _upgrades)


func _open_slot_count() -> int:
	return 6 if _stove_lv >= 2 else 4


func _golden_bounds() -> Vector2:
	if _stove_lv >= 3:
		return Vector2(0.52, 0.93)
	return Vector2(0.58, 0.90)


func _burn_threshold() -> float:
	return _golden_bounds().y


func _stove_speed_mult() -> float:
	return 1.10 if _stove_lv >= 3 else 1.00


func _init_slot_data() -> void:
	_slots.clear()
	for i in range(6):
		_slots.append({
			"idx": i,
			"ing_idx": -1,
			"cook_a": 0.0,
			"cook_b": 0.0,
			"side_up": 0, # 0 -> A on top (B faces coals & cooks), 1 -> B on top (A cooks)
			"sauce": false,
			"cumin": false,
			"chili": 0,   # 0=none, 1=微辣, 2=特辣
			"flip_t": 1.0,
			"flip_from_y": 0.0,
			"flip_to_y": 0.0,
			"node": null,
			"mesh_top_mats": [],
			"mesh_bot_mats": [],
			"cumin_nodes": [],
			"chili_nodes": [],
			"chili_extra_nodes": [],
			"last_state": "empty",
		})
	_customers.clear()
	for c in range(3):
		_customers.append({"active": false})


# ---------- Material & Mesh Helpers ----------

func _load_tex(fname: String) -> Texture2D:
	if _tex_cache.has(fname):
		return _tex_cache[fname]
	var tex: Texture2D = ResourceLoader.load(TEX_DIR + fname)
	_tex_cache[fname] = tex
	return tex


func _pbr_mat(albedo: String, normal := "", rough := "", uv := Vector2.ONE, r_val := 0.72, metal := 0.0, norm_sc := 1.0, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	if albedo != "":
		m.albedo_texture = _load_tex(albedo)
	if normal != "":
		m.normal_enabled = true
		m.normal_texture = _load_tex(normal)
		m.normal_scale = norm_sc
	if rough != "":
		m.roughness_texture = _load_tex(rough)
	m.roughness = r_val
	m.metallic = metal
	m.uv1_scale = Vector3(uv.x, uv.y, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _solid_mat(col: Color, rough := 0.55, metal := 0.0, emit_col := Color.BLACK, emit_eng := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_eng > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_eng
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, shadow := true, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, segs := 12, shadow := true, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_sphere(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, shadow := false, segs := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = h
	sm.radial_segments = segs
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_quad_art(parent: Node3D, size: Vector2, pos: Vector3, tex_name: String, rot_deg := Vector3.ZERO, double_sided := false, emit_eng := 0.22) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	var m := StandardMaterial3D.new()
	var tex := _load_tex(tex_name)
	m.albedo_texture = tex
	m.roughness = 0.42
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if emit_eng > 0.0:
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = emit_eng
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.mesh = qm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_point_light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng_m: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = 1.45
	l.shadow_enabled = shadow
	parent.add_child(l)
	return l


func _make_puff_particles(parent: Node3D, pos: Vector3, amount: int, col: Color, radius: float, up_vel: float, lifetime: float, one_shot := false, p_size := 0.24) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	if one_shot:
		p.explosiveness = 0.92
		p.emitting = false
	else:
		p.preprocess = 1.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 46.0 if one_shot else 22.0
	pm.gravity = Vector3(0.08, 0.24 if not one_shot else -1.8, 0.04)
	pm.initial_velocity_min = up_vel * 0.65
	pm.initial_velocity_max = up_vel * 1.25
	pm.scale_min = 0.65
	pm.scale_max = 1.45
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(p_size, p_size)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([col, Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.95, 0.5)
	gt.width = 32
	gt.height = 32
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = gt
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = m
	p.draw_pass_1 = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


# ---------- Environment & Presets ----------

func _setup_env() -> void:
	_sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.glow_enabled = true
	_env.glow_intensity = 0.28
	_env.glow_bloom = 0.12
	_env.glow_hdr_threshold = 1.15
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.32
	_env.ssao_enabled = true
	_env.ssao_radius = 0.9
	_env.ssao_intensity = 1.1
	_env.ssr_enabled = true
	_env.ssr_max_steps = 48
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.5
	_sun.directional_shadow_max_distance = 48.0
	add_child(_sun)


func _apply_preset(idx: int) -> void:
	_preset_idx = clampi(idx, 0, PRESETS.size() - 1)
	var p: Dictionary = PRESETS[_preset_idx]
	_sky_mat.sky_top_color = p["sky_top"]
	_sky_mat.sky_horizon_color = p["sky_hor"]
	_sky_mat.ground_horizon_color = p["sky_hor"]
	_sky_mat.ground_bottom_color = p["sky_gnd"]
	_sun.light_color = p["sun_col"]
	_sun.light_energy = p["sun_eng"]
	_sun.rotation_degrees = p["sun_rot"]
	_env.ambient_light_color = p["amb_col"]
	_env.ambient_light_energy = p["amb_eng"]
	_env.fog_light_color = p["fog_col"]
	_saved_fog_den = float(p["fog_den"])
	_env.fog_density = minf(_saved_fog_den * 0.42, 0.0055) if _billiards_active else _saved_fog_den
	_env.tonemap_exposure = p["exp"]
	if _flagstone_mat != null:
		_flagstone_mat.roughness = p["stone_rough"]
	if _canal_mat != null:
		_canal_mat.albedo_color = p["water_col"]
	_last_lantern_mul = float(p["lantern_mul"])
	_sync_lantern_intensity(0.0)
	if _billiards != null:
		_billiards.apply_weather_style(p)
	if _rain_particles != null:
		_rain_particles.emitting = bool(p["rain"])
	_refresh_roam_status()


func _sync_lantern_intensity(t: float) -> void:
	var fever_boost := 1.0
	if _fever_active:
		fever_boost = 1.14 + sin(t * 6.5) * 0.06
	var lmul := _last_lantern_mul * fever_boost
	for lm in _lantern_mats:
		lm.emission_energy_multiplier = 1.75 * lmul
	for rlm in _red_lantern_mats:
		rlm.emission_energy_multiplier = 1.85 * lmul * (1.14 if _fever_active else 1.0)
	for ld in _lantern_lights:
		(ld["light"] as OmniLight3D).light_energy = float(ld["base"]) * lmul


# ---------- Preserved Jiangnan Environment ----------

func _build_ground_and_canal() -> void:
	var g := Node3D.new()
	g.name = "GroundAndCanal"
	add_child(g)
	_flagstone_mat = _pbr_mat("flagstone_albedo.png", "flagstone_normal.png", "flagstone_rough.png", Vector2(4.0, 14.0), 0.50, 0.04, 1.35)
	var stone_wall := _pbr_mat("flagstone_albedo.png", "flagstone_normal.png", "flagstone_rough.png", Vector2(8.0, 1.5), 0.78, 0.0, 1.15, Color(0.68, 0.70, 0.72))
	var wood_m := _pbr_mat("dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(4.0, 1.0), 0.56)

	_add_box(g, Vector3(8.0, 0.4, 34.0), Vector3(-1.8, -0.2, 0.0), _flagstone_mat, false)
	_add_box(g, Vector3(0.45, 1.9, 34.0), Vector3(2.22, -0.78, 0.0), stone_wall, true)
	_add_box(g, Vector3(0.45, 1.9, 34.0), Vector3(8.78, -0.78, 0.0), stone_wall, true)
	_add_box(g, Vector3(2.6, 0.4, 34.0), Vector3(10.1, -0.2, 0.0), _flagstone_mat, false)
	_add_box(g, Vector3(6.8, 0.3, 38.0), Vector3(5.5, -1.70, 0.0), _solid_mat(Color(0.05, 0.08, 0.09), 0.96), false)

	_canal_mat = StandardMaterial3D.new()
	_canal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_canal_mat.albedo_color = Color(0.05, 0.12, 0.16, 0.84)
	_canal_mat.roughness = 0.05
	_canal_mat.metallic = 0.28
	_canal_mat.normal_enabled = true
	_canal_mat.normal_texture = _load_tex("canal_normal.png")
	_canal_mat.normal_scale = 0.34
	_canal_mat.uv1_scale = Vector3(2.5, 10.0, 1.0)
	_add_box(g, Vector3(6.6, 0.04, 38.0), Vector3(5.5, WATER_Y, 0.0), _canal_mat, false)

	for seg in [[-15.2, -0.1], [4.1, 15.2]]:
		var z0: float = seg[0]
		var z1: float = seg[1]
		var zlen := z1 - z0
		var zc := (z0 + z1) * 0.5
		for rx in [2.22, 8.78]:
			_add_box(g, Vector3(0.18, 0.82, 0.18), Vector3(rx, 0.41, z0 + 0.1), stone_wall)
			_add_box(g, Vector3(0.18, 0.82, 0.18), Vector3(rx, 0.41, z1 - 0.1), stone_wall)
			_add_box(g, Vector3(0.12, 0.09, zlen), Vector3(rx, 0.72, zc), wood_m)
			_add_box(g, Vector3(0.10, 0.07, zlen), Vector3(rx, 0.34, zc), wood_m)
			var n_posts := int(zlen / 2.6)
			for pi in range(1, n_posts):
				var pz := z0 + zlen * (float(pi) / float(n_posts))
				_add_box(g, Vector3(0.14, 0.80, 0.14), Vector3(rx, 0.40, pz), stone_wall)


func _build_architecture() -> void:
	var a := Node3D.new()
	a.name = "JiangnanArchitecture"
	add_child(a)
	var plaster_m := _pbr_mat("plaster_albedo.png", "plaster_normal.png", "plaster_rough.png", Vector2(2.0, 2.0), 0.88)
	var tile_m := _pbr_mat("roof_tile_albedo.png", "roof_tile_normal.png", "roof_tile_rough.png", Vector2(3.5, 2.0), 0.68, 0.05, 1.5)
	var wood_m := _pbr_mat("dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.0, 2.0), 0.56)
	var win_glow := _solid_mat(Color(1.0, 0.80, 0.46), 0.45, 0.0, Color(1.0, 0.72, 0.34), 1.45)

	var west_segs := [[-16.0, -6.6, 6.2], [-3.8, 16.0, 6.2]]
	for ws in west_segs:
		var z0: float = ws[0]
		var z1: float = ws[1]
		var h: float = ws[2]
		_add_box(a, Vector3(0.42, h, z1 - z0), Vector3(-5.8, h * 0.5, (z0 + z1) * 0.5), plaster_m, true)
		_add_box(a, Vector3(3.8, h, z1 - z0), Vector3(-7.9, h * 0.5, (z0 + z1) * 0.5), plaster_m, false)
	_add_box(a, Vector3(0.42, 3.0, 2.8), Vector3(-5.8, 4.7, -5.2), plaster_m, true)

	for ez in [[-16.0, -14.25, 3.75], [-1.7, 16.0, 3.75]]:
		var z0: float = ez[0]
		var z1: float = ez[1]
		_add_box(a, Vector3(2.2, 0.14, z1 - z0), Vector3(-4.85, ez[2], (z0 + z1) * 0.5), tile_m, true, Vector3(0, 0, -22.0))
	_add_box(a, Vector3(2.6, 0.18, 32.2), Vector3(-5.25, 6.55, 0.0), tile_m, true, Vector3(0, 0, -20.0))

	for gz in [-15.8, -8.6, -1.6, 6.8, 15.8]:
		_add_box(a, Vector3(3.8, 1.35, 0.44), Vector3(-7.4, 6.9, gz), plaster_m)
		_add_box(a, Vector3(4.1, 0.18, 0.62), Vector3(-7.4, 7.62, gz), tile_m)
		_add_box(a, Vector3(2.4, 0.90, 0.44), Vector3(-8.2, 8.05, gz), plaster_m)
		_add_box(a, Vector3(2.7, 0.16, 0.60), Vector3(-8.2, 8.56, gz), tile_m)

	for wz in [-12.2, 1.0, 5.2, 9.8, 13.0]:
		_add_box(a, Vector3(0.08, 1.35, 1.55), Vector3(-5.56, 4.95, wz), win_glow, false)
		_add_box(a, Vector3(0.14, 1.48, 0.10), Vector3(-5.54, 4.95, wz - 0.78), wood_m, false)
		_add_box(a, Vector3(0.14, 1.48, 0.10), Vector3(-5.54, 4.95, wz + 0.78), wood_m, false)
		_add_box(a, Vector3(0.14, 0.10, 1.66), Vector3(-5.54, 4.25, wz), wood_m, false)
		_add_box(a, Vector3(0.14, 0.10, 1.66), Vector3(-5.54, 5.65, wz), wood_m, false)
		_add_box(a, Vector3(0.12, 1.35, 0.06), Vector3(-5.53, 4.95, wz), wood_m, false)

	var dado_m := _pbr_mat("flagstone_albedo.png", "flagstone_normal.png", "flagstone_rough.png", Vector2(8.0, 1.0), 0.74, 0.0, 1.2, Color(0.56, 0.58, 0.62))
	_add_box(a, Vector3(0.14, 0.68, 9.4), Vector3(-5.56, 0.34, -11.3), dado_m, false)
	_add_box(a, Vector3(0.14, 0.68, 19.6), Vector3(-5.56, 0.34, 6.0), dado_m, false)
	for px in [-14.2, -11.0, -8.8, -1.6, 2.8, 8.6, 11.8, 14.8]:
		_add_box(a, Vector3(0.20, 3.65, 0.22), Vector3(-5.52, 1.82, px), wood_m, false)
	for wz in [-12.6, 10.2, 13.3]:
		_add_box(a, Vector3(0.08, 1.42, 1.72), Vector3(-5.56, 1.82, wz), win_glow, false)
		_add_box(a, Vector3(0.14, 1.54, 0.10), Vector3(-5.52, 1.82, wz - 0.86), wood_m, false)
		_add_box(a, Vector3(0.14, 1.54, 0.10), Vector3(-5.52, 1.82, wz + 0.86), wood_m, false)
		_add_box(a, Vector3(0.14, 0.10, 1.82), Vector3(-5.52, 1.08, wz), wood_m, false)
		_add_box(a, Vector3(0.14, 0.10, 1.82), Vector3(-5.52, 2.56, wz), wood_m, false)
		_add_box(a, Vector3(0.12, 1.42, 0.06), Vector3(-5.51, 1.82, wz), wood_m, false)
		_add_box(a, Vector3(0.12, 0.06, 1.72), Vector3(-5.51, 1.82, wz), wood_m, false)

	for wz in [-6.5, -3.7]:
		_add_box(a, Vector3(0.08, 1.25, 1.45), Vector3(-5.56, 5.05, wz), win_glow, false)
		_add_box(a, Vector3(0.14, 1.38, 0.10), Vector3(-5.52, 5.05, wz - 0.72), wood_m, false)
		_add_box(a, Vector3(0.14, 1.38, 0.10), Vector3(-5.52, 5.05, wz + 0.72), wood_m, false)
		_add_box(a, Vector3(0.12, 1.25, 0.06), Vector3(-5.51, 5.05, wz), wood_m, false)
		_add_box(a, Vector3(0.12, 0.06, 1.45), Vector3(-5.51, 5.05, wz), wood_m, false)

	# East Bank Water-Pavilion Houses
	_add_box(a, Vector3(3.4, 5.8, 30.0), Vector3(12.5, 2.9, 0.0), plaster_m, true)
	_add_box(a, Vector3(2.0, 0.16, 30.4), Vector3(10.75, 3.65, 0.0), tile_m, true, Vector3(0, 0, 22.0))
	_add_box(a, Vector3(2.2, 0.18, 30.6), Vector3(11.15, 6.15, 0.0), tile_m, true, Vector3(0, 0, 20.0))
	for gz in [-14.0, -5.8, 2.0, 9.6, 14.2]:
		_add_box(a, Vector3(3.8, 1.25, 0.42), Vector3(12.6, 6.45, gz), plaster_m)
		_add_box(a, Vector3(4.1, 0.18, 0.58), Vector3(12.6, 7.12, gz), tile_m)
	for wz in [-11.5, -7.8, -3.5, 0.2, 5.8, 9.5, 12.6]:
		for wy in [1.95, 4.65]:
			_add_box(a, Vector3(0.08, 1.28, 1.50), Vector3(10.78, wy, wz), win_glow, false)
			_add_box(a, Vector3(0.14, 1.40, 0.10), Vector3(10.75, wy, wz - 0.75), wood_m, false)
			_add_box(a, Vector3(0.14, 1.40, 0.10), Vector3(10.75, wy, wz + 0.75), wood_m, false)
			_add_box(a, Vector3(0.12, 1.28, 0.06), Vector3(10.74, wy, wz), wood_m, false)
			_add_box(a, Vector3(0.12, 0.06, 1.50), Vector3(10.74, wy, wz), wood_m, false)

	# North & South Paifang Entrance Archways
	for pz in [-15.2, 15.6]:
		var pa := Node3D.new()
		pa.position = Vector3(-1.4, 0.0, pz)
		a.add_child(pa)
		for px in [-2.95, 2.95]:
			_add_box(pa, Vector3(0.46, 5.2, 0.46), Vector3(px, 2.6, 0.0), wood_m)
			_add_box(pa, Vector3(0.68, 0.55, 0.68), Vector3(px, 0.28, 0.0), _solid_mat(Color(0.42, 0.44, 0.46), 0.78))
		_add_box(pa, Vector3(6.6, 0.52, 0.52), Vector3(0.0, 4.45, 0.0), wood_m)
		_add_box(pa, Vector3(7.4, 0.22, 1.65), Vector3(0.0, 5.38, 0.0), tile_m, true, Vector3(12.0, 0, 0))
		_add_box(pa, Vector3(7.4, 0.22, 1.65), Vector3(0.0, 5.38, 0.0), tile_m, true, Vector3(-12.0, 0, 0))
		var face_dir := 0.0 if pz < 0.0 else 180.0
		_add_quad_art(pa, Vector2(3.4, 0.92), Vector3(0.0, 4.55, 0.28 if pz < 0.0 else -0.28), "sign_paifang.png", Vector3(0, face_dir, 0), true, 0.42)

	# Distant Canal-Bend Closing Walls & Moon
	var dist_l_mat := _solid_mat(Color(1.0, 0.72, 0.34), 0.3, 0.0, Color(1.0, 0.62, 0.22), 2.8)
	_lantern_mats.append(dist_l_mat)
	for bz in [-20.5, 20.5]:
		var sgn := 1.0 if bz < 0.0 else -1.0
		_add_box(a, Vector3(24.0, 6.2, 2.2), Vector3(3.2, 2.8, bz), plaster_m, false)
		_add_box(a, Vector3(25.2, 0.26, 3.2), Vector3(3.2, 5.95, bz + sgn * 0.4), tile_m, false, Vector3(sgn * 18.0, 0, 0))
		_add_box(a, Vector3(25.0, 0.22, 2.4), Vector3(3.2, 3.35, bz + sgn * 1.1), tile_m, false, Vector3(sgn * 20.0, 0, 0))
		for wx in [-3.5, 1.0, 4.8, 8.6]:
			for wy in [1.75, 4.55]:
				_add_box(a, Vector3(1.55, 1.25, 0.12), Vector3(wx, wy, bz + sgn * 1.12), win_glow, false)
				_add_box(a, Vector3(0.08, 1.32, 0.16), Vector3(wx, wy, bz + sgn * 1.15), wood_m, false)
		for lx in [2.6, 5.5, 8.0]:
			_add_sphere(a, 0.26, 0.56, Vector3(lx, 2.95, bz + sgn * 1.55), dist_l_mat)
		var dl := _add_point_light(a, Vector3(5.5, 2.6, bz + sgn * 2.2), Color(1.0, 0.66, 0.30), 3.4, 15.0, false)
		_lantern_lights.append({"light": dl, "base": 3.4})

	_add_sphere(a, 1.65, 3.3, Vector3(6.2, 11.4, -31.0), _solid_mat(Color(1.0, 0.96, 0.84), 0.2, 0.0, Color(1.0, 0.92, 0.72), 1.85), false, 20)


func _bridge_deck_y(px: float) -> float:
	var u := clampf((px - BRIDGE_X_MIN) / (BRIDGE_X_MAX - BRIDGE_X_MIN), 0.0, 1.0)
	return sin(u * PI) * BRIDGE_PEAK


func _build_bridge() -> void:
	var b := Node3D.new()
	b.name = "StoneArchBridge"
	add_child(b)
	_bridge_mat = _pbr_mat("flagstone_albedo.png", "flagstone_normal.png", "flagstone_rough.png", Vector2(2.0, 2.0), 0.68, 0.0, 1.25, Color(0.84, 0.86, 0.88)).duplicate() as StandardMaterial3D
	var steps := 22
	var dx := (BRIDGE_X_MAX - BRIDGE_X_MIN) / float(steps)
	for i in range(steps):
		var x0 := BRIDGE_X_MIN + float(i) * dx
		var xm := x0 + dx * 0.5
		var y0 := _bridge_deck_y(x0)
		var y1 := _bridge_deck_y(x0 + dx)
		var ym := (y0 + y1) * 0.5
		var slope_deg := rad_to_deg(atan2(y1 - y0, dx))
		_add_box(b, Vector3(dx + 0.08, 0.36, 3.55), Vector3(xm, ym - 0.18, 2.0), _bridge_mat, true, Vector3(0, 0, slope_deg))
		if ym + 0.15 > 0.1:
			for sz in [0.28, 3.72]:
				_add_box(b, Vector3(dx + 0.04, 0.88, 0.24), Vector3(xm, ym + 0.44, sz), _bridge_mat, true, Vector3(0, 0, slope_deg))
				if i % 3 == 0:
					_add_box(b, Vector3(0.24, 1.08, 0.28), Vector3(xm, ym + 0.54, sz), _bridge_mat, true)
	# 过桥顺风临时高亮串灯（独立于升级存档）
	_bridge_boost_grp = Node3D.new()
	_bridge_boost_grp.name = "BridgeBreezeBoostLights"
	_bridge_boost_grp.visible = false
	var boost_m := _solid_mat(Color(1.0, 0.88, 0.40), 0.22, 0.1, Color(1.0, 0.80, 0.24), 3.4)
	for bi in range(13):
		var bx := lerpf(BRIDGE_X_MIN + 0.25, BRIDGE_X_MAX - 0.25, float(bi) / 12.0)
		var by := _bridge_deck_y(bx) + 1.02
		for bz in [0.28, 3.72]:
			_add_sphere(_bridge_boost_grp, 0.105, 0.20, Vector3(bx, by, bz), boost_m, false, 8)
	b.add_child(_bridge_boost_grp)


func _stair_y(pz: float) -> float:
	var u := clampf((pz - STAIR_Z_BOT) / (STAIR_Z_TOP - STAIR_Z_BOT), 0.0, 1.0)
	return u * DECK2_Y


func _build_staircase_and_2f_terrace() -> void:
	var st := Node3D.new()
	st.name = "StairAnd2FTerrace"
	add_child(st)
	var wood_m := _pbr_mat("dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.5, 2.5), 0.52)
	var tile_m := _pbr_mat("roof_tile_albedo.png", "roof_tile_normal.png", "roof_tile_rough.png", Vector2(3.0, 2.0), 0.68, 0.05, 1.4)

	var n_steps := 18
	var dz := (STAIR_Z_TOP - STAIR_Z_BOT) / float(n_steps)
	var dy := DECK2_Y / float(n_steps)
	var stair_cx := (STAIR_X_MIN + STAIR_X_MAX) * 0.5
	var stair_w := STAIR_X_MAX - STAIR_X_MIN
	for i in range(n_steps):
		var zc := STAIR_Z_BOT + (float(i) + 0.5) * dz
		var yt := (float(i) + 1.0) * dy
		_add_box(st, Vector3(stair_w, 0.10, dz + 0.04), Vector3(stair_cx, yt - 0.05, zc), wood_m, true)
		_add_box(st, Vector3(0.10, 0.90, 0.08), Vector3(STAIR_X_MAX - 0.06, yt + 0.45, zc), wood_m, false)
	var run := STAIR_Z_TOP - STAIR_Z_BOT
	var slen := sqrt(run * run + DECK2_Y * DECK2_Y)
	var sang := -rad_to_deg(atan2(DECK2_Y, run))
	_add_box(st, Vector3(0.12, 0.28, slen), Vector3(STAIR_X_MAX - 0.05, DECK2_Y * 0.5 - 0.12, (STAIR_Z_BOT + STAIR_Z_TOP) * 0.5), wood_m, true, Vector3(sang, 0, 0))
	_add_box(st, Vector3(0.14, 0.10, slen), Vector3(STAIR_X_MAX - 0.05, DECK2_Y * 0.5 + 0.88, (STAIR_Z_BOT + STAIR_Z_TOP) * 0.5), wood_m, true, Vector3(sang, 0, 0))
	_add_box(st, Vector3(0.12, 0.28, slen), Vector3(STAIR_X_MIN + 0.05, DECK2_Y * 0.5 - 0.12, (STAIR_Z_BOT + STAIR_Z_TOP) * 0.5), wood_m, true, Vector3(sang, 0, 0))
	_add_box(st, Vector3(0.16, DECK2_Y * 0.5, run * 0.5), Vector3(STAIR_X_MAX, DECK2_Y * 0.25, STAIR_Z_TOP - run * 0.25), wood_m, true)

	var tw := DECK2_X_MAX - DECK2_X_MIN
	var tl := DECK2_Z_MAX - DECK2_Z_MIN
	var tcx := (DECK2_X_MIN + DECK2_X_MAX) * 0.5
	var tcz := (DECK2_Z_MIN + DECK2_Z_MAX) * 0.5
	_add_box(st, Vector3(tw, 0.22, tl), Vector3(tcx, DECK2_Y - 0.11, tcz), wood_m, true)
	for pz in [-8.25, -1.95]:
		_add_box(st, Vector3(0.24, DECK2_Y, 0.24), Vector3(DECK2_X_MAX - 0.16, DECK2_Y * 0.5, pz), wood_m, true)
		_add_box(st, Vector3(0.22, 3.0, 0.22), Vector3(DECK2_X_MAX - 0.16, DECK2_Y + 1.5, pz), wood_m, true)
	_add_box(st, Vector3(0.26, 0.30, tl), Vector3(DECK2_X_MAX - 0.16, DECK2_Y - 0.24, tcz), wood_m, true)
	_add_box(st, Vector3(tw + 0.65, 0.16, tl + 0.55), Vector3(tcx + 0.1, DECK2_Y + 2.95, tcz), tile_m, true, Vector3(0, 0, -10.0))

	_add_box(st, Vector3(0.14, 0.10, tl), Vector3(DECK2_X_MAX - 0.08, DECK2_Y + 0.92, tcz), wood_m)
	_add_box(st, Vector3(0.10, 0.08, tl), Vector3(DECK2_X_MAX - 0.08, DECK2_Y + 0.42, tcz), wood_m)
	for i in range(11):
		_add_box(st, Vector3(0.08, 0.92, 0.08), Vector3(DECK2_X_MAX - 0.08, DECK2_Y + 0.46, DECK2_Z_MIN + 0.3 + float(i) * 0.6), wood_m, false)
	_add_box(st, Vector3(tw, 0.10, 0.14), Vector3(tcx, DECK2_Y + 0.92, DECK2_Z_MAX - 0.08), wood_m)
	for i in range(8):
		_add_box(st, Vector3(0.08, 0.92, 0.08), Vector3(DECK2_X_MIN + 0.3 + float(i) * 0.58, DECK2_Y + 0.46, DECK2_Z_MAX - 0.08), wood_m, false)
	var nw := DECK2_X_MAX - STAIR_X_MAX
	_add_box(st, Vector3(nw, 0.10, 0.14), Vector3((STAIR_X_MAX + DECK2_X_MAX) * 0.5, DECK2_Y + 0.92, DECK2_Z_MIN + 0.08), wood_m)
	for i in range(5):
		_add_box(st, Vector3(0.08, 0.92, 0.08), Vector3(STAIR_X_MAX + 0.25 + float(i) * 0.55, DECK2_Y + 0.46, DECK2_Z_MIN + 0.08), wood_m, false)


func _build_walkin_dessert_shop() -> void:
	var s := Node3D.new()
	s.name = "SweetSoupShop"
	add_child(s)
	var plaster_m := _pbr_mat("plaster_albedo.png", "plaster_normal.png", "plaster_rough.png", Vector2(2.0, 2.0), 0.86)
	var wood_m := _pbr_mat("dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.0, 2.0), 0.54)
	var floor_m := _pbr_mat("flagstone_albedo.png", "flagstone_normal.png", "flagstone_rough.png", Vector2(2.5, 2.5), 0.58, 0.0, 1.0, Color(0.92, 0.84, 0.72))

	_add_box(s, Vector3(5.2, 0.4, 6.6), Vector3(-8.0, -0.2, -5.2), floor_m, false)
	_add_box(s, Vector3(0.32, 3.6, 6.6), Vector3(-10.5, 1.8, -5.2), plaster_m, true)
	_add_box(s, Vector3(5.2, 3.6, 0.32), Vector3(-8.0, 1.8, -8.4), plaster_m, true)
	_add_box(s, Vector3(5.2, 3.6, 0.32), Vector3(-8.0, 1.8, -2.0), plaster_m, true)
	_add_box(s, Vector3(5.2, 0.24, 6.6), Vector3(-8.0, 3.55, -5.2), wood_m, true)
	_add_box(s, Vector3(0.24, 3.2, 0.24), Vector3(-5.6, 1.6, SHOP_DOOR_Z_MIN), wood_m)
	_add_box(s, Vector3(0.24, 3.2, 0.24), Vector3(-5.6, 1.6, SHOP_DOOR_Z_MAX), wood_m)
	_add_box(s, Vector3(0.30, 0.26, 3.1), Vector3(-5.6, 3.15, -5.2), wood_m)
	_add_quad_art(s, Vector2(2.35, 0.66), Vector3(-5.42, 3.22, -5.2), "sign_dessert.png", Vector3(0, 90, 0), false, 0.24)
	_add_quad_art(s, Vector2(1.15, 1.55), Vector3(-10.30, 1.95, -6.55), "poster_ink.png", Vector3(0, 90, 0), false, 0.14)
	_add_box(s, Vector3(1.15, 0.92, 2.4), Vector3(-9.15, 0.46, -3.6), wood_m, true)
	var dmat_m := _solid_mat(Color(0.96, 0.72, 0.40), 0.85, 0.0, Color(1.0, 0.62, 0.24), 0.36, 0.56)
	_add_box(s, Vector3(0.66, 0.015, 1.55), Vector3(-8.00, 0.01, -3.6), dmat_m, false)
	var d_keeper := _create_npc_figure(Color(0.62, 0.36, 0.44), Color(0.24, 0.16, 0.18), false)
	d_keeper.position = Vector3(-9.90, 0.0, -3.6)
	d_keeper.rotation.y = PI * 0.5
	s.add_child(d_keeper)
	_vendors.append({"node": d_keeper, "arm": d_keeper.get_node("Arm"), "phase": _rng.randf_range(0, TAU)})
	_stall_boxes.append({"min": Vector2(-9.9, -4.95), "max": Vector2(-8.35, -2.25)})
	_add_point_light(s, Vector3(-7.6, 2.75, -5.2), Color(1.0, 0.74, 0.40), 1.6, 8.0, false)


func _build_quiet_backdrop_shops() -> void:
	# Quiet atmospheric Jiangnan storefronts tucked away from the bridgehead — ZERO prompts or clutter!
	var st := Node3D.new()
	st.name = "BackdropStorefronts"
	add_child(st)
	var wood_m := _pbr_mat("dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.0, 2.0), 0.56)
	var tile_m := _pbr_mat("roof_tile_albedo.png", "roof_tile_normal.png", "roof_tile_rough.png", Vector2(2.0, 1.0), 0.68)
	var iron_m := _solid_mat(Color(0.14, 0.14, 0.16), 0.42, 0.80)

	# Quiet Tea storefront (West, z: -0.6..2.6)
	var te := Node3D.new()
	te.position = Vector3(-4.55, 0.0, 1.0)
	st.add_child(te)
	_add_box(te, Vector3(1.18, 0.92, 2.9), Vector3(0.0, 0.46, 0.0), wood_m, true)
	_add_box(te, Vector3(1.32, 0.07, 3.05), Vector3(0.0, 0.95, 0.0), _solid_mat(Color(0.76, 0.70, 0.60), 0.44), true)
	for pz in [-1.35, 1.35]:
		_add_box(te, Vector3(0.11, 2.65, 0.11), Vector3(0.56, 1.32, pz), wood_m)
	_add_box(te, Vector3(2.0, 0.14, 3.25), Vector3(0.04, 2.76, 0.0), tile_m, true, Vector3(0, 0, -12.0))
	_add_quad_art(te, Vector2(1.9, 0.54), Vector3(0.98, 2.15, 0.0), "sign_tea.png", Vector3(0, 90, 0), false, 0.22)
	_add_point_light(te, Vector3(0.65, 1.9, 0.0), Color(1.0, 0.82, 0.56), 1.0, 5.2, false)
	var tea_mat := _solid_mat(Color(0.60, 0.92, 0.62), 0.85, 0.0, Color(0.46, 0.88, 0.52), 0.34, 0.52)
	_add_box(te, Vector3(0.66, 0.015, 1.65), Vector3(1.05, 0.01, 0.0), tea_mat, false)
	_stall_boxes.append({"min": Vector2(-5.2, -0.55), "max": Vector2(-3.88, 2.55)})

	# Interactable Noodle storefront down north riverside (East edge, z: -7.4..-3.8)
	var nd := Node3D.new()
	nd.position = Vector3(1.35, 0.0, -5.6)
	st.add_child(nd)
	_add_box(nd, Vector3(1.18, 0.90, 3.2), Vector3(0.0, 0.45, 0.0), wood_m, true)
	_add_box(nd, Vector3(1.30, 0.07, 3.35), Vector3(0.0, 0.93, 0.0), _solid_mat(Color(0.32, 0.22, 0.16), 0.42), true)
	for pz in [-1.5, 1.5]:
		_add_box(nd, Vector3(0.10, 2.6, 0.10), Vector3(-0.52, 1.30, pz), wood_m)
		_add_box(nd, Vector3(0.10, 2.6, 0.10), Vector3(0.52, 1.30, pz), wood_m)
	_add_box(nd, Vector3(1.85, 0.14, 3.55), Vector3(-0.08, 2.74, 0.0), tile_m, true, Vector3(0, 0, 12.0))
	_add_quad_art(nd, Vector2(2.0, 0.56), Vector3(-0.98, 2.15, 0.0), "sign_noodle.png", Vector3(0, -90, 0), false, 0.22)
	_add_cyl(nd, 0.34, 0.26, 0.32, Vector3(-0.10, 1.12, -0.52), iron_m, 14, false)
	_make_puff_particles(nd, Vector3(-0.10, 1.35, -0.52), 14, Color(0.95, 0.95, 1.0, 0.16), 0.22, 0.48, 2.4, false, 0.32)
	_add_point_light(nd, Vector3(-0.55, 1.95, 0.0), Color(1.0, 0.76, 0.44), 1.15, 5.8, false)
	var nd_mat := _solid_mat(Color(1.0, 0.74, 0.38), 0.85, 0.0, Color(1.0, 0.62, 0.22), 0.36, 0.52)
	_add_box(nd, Vector3(0.66, 0.015, 1.65), Vector3(-1.05, 0.01, 0.0), nd_mat, false)
	_stall_boxes.append({"min": Vector2(0.68, -7.28), "max": Vector2(2.02, -3.92)})


# ---------- Centerpiece Bridgehead 【炭火烧烤长摊】 ----------

func _build_bbq_stall() -> void:
	_stall_root = Node3D.new()
	_stall_root.name = "HeroBBQStall"
	_stall_root.position = STALL_CENTER
	_stall_root.rotation.y = PI * 0.5 # 靠西墙朝东面向河道，完全不挡路
	add_child(_stall_root)

	var wood_m := _pbr_mat("dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.0, 1.0), 0.52)
	var counter_top_m := _solid_mat(Color(0.24, 0.16, 0.11), 0.38, 0.04)
	var bamboo_m := _solid_mat(Color(0.76, 0.60, 0.34), 0.72)
	var brass_m := _solid_mat(Color(0.88, 0.68, 0.28), 0.26, 0.88)
	var iron_m := _solid_mat(Color(0.14, 0.14, 0.16), 0.40, 0.84)
	var grate_m := _solid_mat(Color(0.32, 0.30, 0.30), 0.34, 0.86)
	var red_m := _solid_mat(Color(0.72, 0.16, 0.12), 0.44, 0.08)
	var tile_m := _pbr_mat("roof_tile_albedo.png", "roof_tile_normal.png", "roof_tile_rough.png", Vector2(3.0, 1.0), 0.66)

	# 1. Main Long Timber Counter (4.00m wide x 1.18m deep x 0.94m high)
	_add_box(_stall_root, Vector3(4.00, 0.90, 1.12), Vector3(0.0, 0.45, 0.0), wood_m, true)
	_add_box(_stall_root, Vector3(4.12, 0.08, 1.24), Vector3(0.0, 0.94, 0.0), counter_top_m, true)
	# Vermilion apron trims & bronze corner brackets
	_add_box(_stall_root, Vector3(4.04, 0.08, 1.16), Vector3(0.0, 0.12, 0.0), iron_m, false)
	for cx in [-1.96, 1.96]:
		for cz in [-0.52, 0.52]:
			_add_box(_stall_root, Vector3(0.08, 0.88, 0.08), Vector3(cx, 0.48, cz), red_m, false)
	# Front South signage plaque (visible when walking from spawn!)
	_add_quad_art(_stall_root, Vector2(2.05, 0.58), Vector3(0.0, 0.54, 0.58), "sign_skewer.png", Vector3(0, 0, 0), false, 0.48)
	# Subtle warm stepping mat on chef side showing exact E-interact spot
	var mat_m := _solid_mat(Color(0.96, 0.62, 0.24), 0.85, 0.0, Color(1.0, 0.56, 0.18), 0.42, 0.52)
	_add_box(_stall_root, Vector3(1.90, 0.015, 0.68), Vector3(0.0, 0.01, 1.12), mat_m, false)

	# 2. High open-frame side posts + decorative hanging mini-lanterns (OPEN CENTER so camera is 100% clear!)
	for sx in [-1.96, 1.96]:
		_add_box(_stall_root, Vector3(0.11, 2.75, 0.11), Vector3(sx, 1.375, -0.46), wood_m, true)
		_add_box(_stall_root, Vector3(0.14, 0.10, 0.45), Vector3(sx, 2.68, -0.28), red_m, false)
		var mini_l := _solid_mat(Color(1.0, 0.30, 0.18), 0.32, 0.0, Color(1.0, 0.34, 0.14), 2.8)
		_red_lantern_mats.append(mini_l)
		_add_sphere(_stall_root, 0.14, 0.32, Vector3(sx, 2.38, -0.06), mini_l)
		_add_cyl(_stall_root, 0.06, 0.06, 0.04, Vector3(sx, 2.54, -0.06), brass_m, 8, false)
	# Overhead high north-edge eaves beam (high at y=2.86, z=-0.65 — framed above customers' heads!)
	_add_box(_stall_root, Vector3(4.25, 0.14, 0.22), Vector3(0.0, 2.74, -0.46), wood_m, true)
	_add_box(_stall_root, Vector3(4.45, 0.12, 0.90), Vector3(0.0, 2.94, -0.62), tile_m, true, Vector3(-16.0, 0, 0))
	for lx in [-1.25, 0.0, 1.25]:
		var hl := _solid_mat(Color(1.0, 0.36, 0.20), 0.32, 0.0, Color(1.0, 0.36, 0.14), 2.6)
		_red_lantern_mats.append(hl)
		_add_cyl(_stall_root, 0.01, 0.01, 0.22, Vector3(lx, 2.56, -0.46), iron_m, 6, false)
		_add_sphere(_stall_root, 0.13, 0.28, Vector3(lx, 2.36, -0.46), hl)

	# 3. Long Cast-Iron Charcoal Grill Trough (2.78m x 0.62m)
	_add_box(_stall_root, Vector3(2.82, 0.18, 0.62), Vector3(0.0, 1.07, 0.06), iron_m, true)
	_add_box(_stall_root, Vector3(2.86, 0.04, 0.06), Vector3(0.0, 1.18, 0.36), grate_m, false)
	_add_box(_stall_root, Vector3(2.86, 0.04, 0.06), Vector3(0.0, 1.18, -0.24), grate_m, false)
	# Glowing ember bed + discrete charcoal lumps
	_ember_mat = _solid_mat(Color(1.0, 0.34, 0.06), 0.42, 0.0, Color(1.0, 0.28, 0.04), 3.4)
	_add_box(_stall_root, Vector3(2.62, 0.06, 0.48), Vector3(0.0, 1.12, 0.06), _ember_mat, false)
	for ci in range(18):
		var cx := -1.22 + float(ci) * 0.144
		var cz := 0.06 + sin(float(ci) * 2.1) * 0.14
		var col_c := Color(0.18, 0.10, 0.08) if ci % 3 == 0 else Color(0.95, 0.26, 0.05)
		var em_e := 0.0 if ci % 3 == 0 else 2.2
		_add_box(_stall_root, Vector3(0.11, 0.05, 0.09), Vector3(cx, 1.16, cz), _solid_mat(col_c, 0.78, 0.0, col_c, em_e), false, Vector3(12, ci * 35.0, 8))

	# Grate rails across all 6 slots
	for gi in range(13):
		var gx := -1.26 + float(gi) * 0.21
		_add_box(_stall_root, Vector3(0.014, 0.016, 0.56), Vector3(gx, 1.19, 0.06), grate_m, false)
	# Cross-support bars separating slots 0..5 clearly
	for sx_i in range(7):
		var bx := -1.26 + float(sx_i) * 0.42
		_add_box(_stall_root, Vector3(0.024, 0.032, 0.58), Vector3(bx, 1.195, 0.06), iron_m, false)

	# Hollow 4-Edge Golden Focus Frame (keeps glowing coals & skewer crystal clear inside!)
	_focus_ring_mat = _solid_mat(Color(1.0, 0.84, 0.26), 0.24, 0.2, Color(1.0, 0.78, 0.16), 2.1, 0.95)
	_focus_ring_3d = Node3D.new()
	_focus_ring_3d.position = Vector3(SLOT_LOCAL_X[0], 1.21, 0.06)
	_add_box(_focus_ring_3d, Vector3(0.41, 0.018, 0.022), Vector3(0, 0, -0.275), _focus_ring_mat, false)
	_add_box(_focus_ring_3d, Vector3(0.41, 0.018, 0.022), Vector3(0, 0, 0.275), _focus_ring_mat, false)
	_add_box(_focus_ring_3d, Vector3(0.022, 0.018, 0.56), Vector3(-0.195, 0, 0), _focus_ring_mat, false)
	_add_box(_focus_ring_3d, Vector3(0.022, 0.018, 0.56), Vector3(0.195, 0, 0), _focus_ring_mat, false)
	_stall_root.add_child(_focus_ring_3d)
	_focus_ring_3d.visible = false

	# Slot anchors, per-slot wispy smoke & burst particles, and lids for slots 4-5 (Lv.1 locked!)
	_slot_lids.clear()
	_grill_slot_anchors.clear()
	_slot_smoke_parts.clear()
	_slot_smoke_mats.clear()
	_slot_burst_parts.clear()
	for i in range(6):
		var sx: float = SLOT_LOCAL_X[i]
		var anc := Node3D.new()
		anc.position = Vector3(sx, 1.26, 0.06)
		_stall_root.add_child(anc)
		_grill_slot_anchors.append(anc)

		var smoke := _make_puff_particles(_stall_root, Vector3(sx, 1.33, 0.06), 8, Color(0.96, 0.92, 0.84, 0.14), 0.06, 0.48, 1.15, false, 0.13)
		smoke.emitting = false
		_slot_smoke_parts.append(smoke)
		var qm := smoke.draw_pass_1 as QuadMesh
		_slot_smoke_mats.append(qm.material as StandardMaterial3D)

		var burst := _make_puff_particles(_stall_root, Vector3(sx, 1.30, 0.06), 12, Color(1.0, 0.84, 0.36, 0.80), 0.10, 1.05, 0.48, true, 0.075)
		_slot_burst_parts.append(burst)

		if i >= 4:
			var lid := Node3D.new()
			lid.position = Vector3(sx, 1.215, 0.06)
			_add_box(lid, Vector3(0.40, 0.036, 0.54), Vector3.ZERO, wood_m, true)
			_add_box(lid, Vector3(0.28, 0.02, 0.08), Vector3(0, 0.028, 0), brass_m, false)
			_stall_root.add_child(lid)
			_slot_lids.append(lid)

	# Upgrade Stove Lv.2 brass trim rim (visible when _stove_lv >= 2)
	_stove_lv2_grp = Node3D.new()
	_stove_lv2_grp.visible = false
	_add_box(_stove_lv2_grp, Vector3(2.88, 0.05, 0.05), Vector3(0.0, 1.205, 0.37), brass_m, false)
	_add_box(_stove_lv2_grp, Vector3(2.88, 0.05, 0.05), Vector3(0.0, 1.205, -0.25), brass_m, false)
	for side_x in [-1.43, 1.43]:
		_add_box(_stove_lv2_grp, Vector3(0.05, 0.05, 0.67), Vector3(side_x, 1.205, 0.06), brass_m, false)
	_stall_root.add_child(_stove_lv2_grp)

	# Upgrade Stove Lv.3 open-center twin side warming racks & red palace corner lanterns (NEVER blocks customer faces!)
	_stove_lv3_grp = Node3D.new()
	_stove_lv3_grp.visible = false
	for side_x in [-1.42, 1.42]:
		_add_cyl(_stove_lv3_grp, 0.025, 0.028, 0.78, Vector3(side_x, 1.59, -0.22), brass_m, 10, false)
		var g_lm := _solid_mat(Color(0.96, 0.16, 0.10), 0.28, 0.0, Color(0.98, 0.18, 0.08), 2.1)
		_red_lantern_mats.append(g_lm)
		_add_sphere(_stove_lv3_grp, 0.092, 0.21, Vector3(side_x, 2.02, -0.22), g_lm)
		_add_cyl(_stove_lv3_grp, 0.045, 0.045, 0.028, Vector3(side_x, 2.13, -0.22), brass_m, 8, false)
		# Sleek low side brass warming wing trays (left & right corners, wide open center!)
		var wing_x: float = float(side_x) + (0.20 if float(side_x) < 0.0 else -0.20)
		_add_box(_stove_lv3_grp, Vector3(0.42, 0.022, 0.18), Vector3(wing_x, 1.42, -0.22), brass_m, false)
		for bi in range(3):
			_add_box(_stove_lv3_grp, Vector3(0.012, 0.018, 0.20), Vector3(wing_x - 0.12 + float(bi) * 0.12, 1.43, -0.22), grate_m, false)
	# Twin glowing back crimson ember strip along rim
	_add_box(_stove_lv3_grp, Vector3(2.84, 0.028, 0.04), Vector3(0.0, 1.23, -0.25), brass_m, false)
	_stall_root.add_child(_stove_lv3_grp)

	# Ember light + rising ambient charcoal sparks
	_ember_light = _add_point_light(_stall_root, Vector3(0.0, 1.52, 0.10), Color(1.0, 0.44, 0.14), 2.35, 6.4, false)
	_coal_sparks = _make_puff_particles(_stall_root, Vector3(0.0, 1.24, 0.06), 28, Color(1.0, 0.62, 0.18, 0.72), 1.05, 1.25, 0.65, false, 0.040)

	# 4. Left Prep Zone: Bamboo Ingredient Baskets (竹筐备料) + 3 Seasoning Jars (调料罐)
	_basket_highlights.clear()
	for bi in range(4):
		var bx := -1.68 + float(bi % 2) * 0.34 - 0.16
		var bz := -0.14 + float(bi / 2) * 0.30
		var ing: Dictionary = INGREDIENTS[bi]
		_add_cyl(_stall_root, 0.14, 0.12, 0.12, Vector3(bx, 1.04, bz), bamboo_m, 10, false)
		_add_sphere(_stall_root, 0.10, 0.09, Vector3(bx, 1.10, bz), _solid_mat(ing["raw_col"], 0.46), false, 8)
		var ring_m := _solid_mat(Color(1.0, 0.80, 0.24), 0.30, 0.0, Color(1.0, 0.72, 0.16), 1.65, 0.92)
		var hl := _add_cyl(_stall_root, 0.155, 0.155, 0.018, Vector3(bx, 1.11, bz), ring_m, 12, false)
		hl.visible = (bi == 0)
		_basket_highlights[String(ing["id"])] = hl

	# Front-left 3 Seasoning Jars: Z 蜜汁酱 / X 孜然 / C 辣椒
	var jar_specs := [
		{"key": "sauce", "x": -1.78, "z": 0.42, "col": Color(0.56, 0.22, 0.05), "lid": Color(0.84, 0.62, 0.22)},
		{"key": "cumin", "x": -1.56, "z": 0.42, "col": Color(0.76, 0.56, 0.14), "lid": Color(0.88, 0.76, 0.34)},
		{"key": "chili", "x": -1.34, "z": 0.42, "col": Color(0.78, 0.12, 0.08), "lid": Color(0.90, 0.26, 0.16)},
	]
	for js in jar_specs:
		var piv := Node3D.new()
		piv.position = Vector3(float(js["x"]), 1.05, float(js["z"]))
		_stall_root.add_child(piv)
		_add_cyl(piv, 0.065, 0.072, 0.14, Vector3.ZERO, _solid_mat(Color(0.68, 0.60, 0.50), 0.44), 10, false)
		_add_cyl(piv, 0.068, 0.068, 0.032, Vector3(0, 0.08, 0), _solid_mat(js["lid"], 0.32), 10, false)
		_add_cyl(piv, 0.056, 0.056, 0.04, Vector3(0, 0.035, 0), _solid_mat(js["col"], 0.38), 10, false)
		_jar_pivots[String(js["key"])] = piv

	# 5. Right Prep Zone: Bamboo Coin Box (竹筒钱匣), Palm Fan (蒲扇), Discard Bucket (废料桶)
	_coin_box_pivot = Node3D.new()
	_coin_box_pivot.position = Vector3(1.66, 1.08, 0.30)
	_stall_root.add_child(_coin_box_pivot)
	_add_cyl(_coin_box_pivot, 0.11, 0.12, 0.22, Vector3.ZERO, bamboo_m, 12, false)
	_add_cyl(_coin_box_pivot, 0.115, 0.115, 0.028, Vector3(0, 0.09, 0), brass_m, 12, false)
	_add_box(_coin_box_pivot, Vector3(0.09, 0.02, 0.024), Vector3(0, 0.115, 0), iron_m, false)

	_fan_pivot = Node3D.new()
	_fan_pivot.position = Vector3(1.64, 1.10, -0.14)
	_stall_root.add_child(_fan_pivot)
	_add_cyl(_fan_pivot, 0.014, 0.016, 0.28, Vector3(0.0, 0.0, 0.12), wood_m, 6, false, Vector3(90, 0, 0))
	_add_cyl(_fan_pivot, 0.16, 0.16, 0.018, Vector3(0.0, 0.0, -0.12), bamboo_m, 14, false)

	# Discard Bucket right on floor beside right flank
	var bkt_local := Vector3(2.22, 0.0, 0.42)
	_bucket_world_pos = STALL_CENTER + bkt_local + Vector3(0, 0.44, 0)
	_add_cyl(_stall_root, 0.22, 0.17, 0.46, bkt_local + Vector3(0, 0.23, 0), wood_m, 12, true)
	_add_cyl(_stall_root, 0.226, 0.226, 0.036, bkt_local + Vector3(0, 0.36, 0), iron_m, 12, false)
	_add_cyl(_stall_root, 0.19, 0.19, 0.02, bkt_local + Vector3(0, 0.42, 0), _solid_mat(Color(0.08, 0.07, 0.07), 0.96), 10, false)

	# 6. Customer-side Wooden Serving Trays (食客排队木盘区)
	_tray_world_pos.clear()
	for ci in range(3):
		var tx: float = CUSTOMER_LOCAL_X[ci]
		var tray_pos := Vector3(tx, 1.00, -0.44)
		_add_box(_stall_root, Vector3(0.46, 0.028, 0.28), tray_pos, bamboo_m, false)
		_add_box(_stall_root, Vector3(0.48, 0.02, 0.03), tray_pos + Vector3(0, 0.02, -0.135), wood_m, false)
		_add_box(_stall_root, Vector3(0.48, 0.02, 0.03), tray_pos + Vector3(0, 0.02, 0.135), wood_m, false)
		_tray_world_pos.append(STALL_CENTER + tray_pos + Vector3(0, 0.06, 0))

	_stall_boxes.append({"min": STALL_COL_MIN, "max": STALL_COL_MAX})
	# Include discard bucket tucked cleanly beside shop's north edge (never in walkway)
	_stall_boxes.append({"min": Vector2(-4.40, 3.15), "max": Vector2(-3.88, 3.65)})
	# Friendly shopkeeper behind the skewer shop counter facing East toward passersby
	var bbq_keeper := _create_npc_figure(Color(0.56, 0.24, 0.16), Color(0.20, 0.16, 0.14), false)
	bbq_keeper.position = Vector3(-5.25, 0.0, 5.65)
	bbq_keeper.rotation.y = PI * 0.5
	add_child(bbq_keeper)
	_vendors.append({"node": bbq_keeper, "arm": bbq_keeper.get_node("Arm"), "phase": _rng.randf_range(0, TAU)})

	# Build 7-Character Customer Rig Pool (Luna / Skyler / Velvet + Eddie / Hughes / Matilda / Radam)
	_customer_pool.clear()
	for spec in CUSTOMER_SPECS:
		var cid := String(spec["id"])
		var loaded: Dictionary = LanternWalker.load_pbr_npc(cid) if String(spec["kind"]) == "char" else LanternWalker.load_extra_npc(String(spec["path"]), float(spec["h"]))
		var root_n: Node3D = loaded["root"]
		root_n.rotation.y = 0.0
		root_n.visible = false
		add_child(root_n)
		_customer_pool[cid] = {
			"id": cid,
			"kind": String(spec["kind"]),
			"root": root_n,
			"skeleton": loaded["skeleton"],
			"bones": loaded["bones"],
		}
	_customer_rigs.clear()
	for ci in range(3):
		var bp := Vector3(STALL_CENTER.x + CUSTOMER_LOCAL_X[ci], 0.0, CUSTOMER_Z)
		_customer_rigs.append({
			"char_id": "",
			"root": null,
			"skeleton": null,
			"bones": {},
			"kind": "char",
			"base_pos": bp,
			"happy_t": 0.0,
		})


func _build_skewer_3d(ing_idx: int) -> Dictionary:
	var ing: Dictionary = INGREDIENTS[ing_idx]
	var id := String(ing["id"])
	var root := Node3D.new()
	var bamboo_m := _solid_mat(Color(0.84, 0.70, 0.44), 0.72)
	var top_mat := _solid_mat(ing["raw_col"], 0.56)
	var bot_mat := _solid_mat(ing["raw_col"], 0.56)
	var cumin_mat := _solid_mat(Color(0.88, 0.68, 0.18), 0.68)
	var chili_mat := _solid_mat(Color(0.92, 0.16, 0.08), 0.48)

	# Bamboo stick pointing along local +Z (toward chef handle!)
	_add_cyl(root, 0.006, 0.007, 0.46, Vector3(0.0, 0.0, 0.02), bamboo_m, 6, false, Vector3(90, 0, 0))

	var cumin_nodes: Array[Node3D] = []
	var chili_nodes: Array[Node3D] = []
	var chili_extra: Array[Node3D] = []

	var add_dual_piece := func(mesh: Mesh, p: Vector3, rot := Vector3.ZERO) -> void:
		var top_mi := MeshInstance3D.new()
		top_mi.mesh = mesh
		top_mi.material_override = top_mat
		top_mi.position = p + Vector3(0, 0.011, 0)
		top_mi.rotation_degrees = rot
		top_mi.scale = Vector3(1.0, 0.55, 1.0)
		top_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(top_mi)

		var bot_mi := MeshInstance3D.new()
		bot_mi.mesh = mesh
		bot_mi.material_override = bot_mat
		bot_mi.position = p + Vector3(0, -0.011, 0)
		bot_mi.rotation_degrees = rot
		bot_mi.scale = Vector3(1.0, 0.55, 1.0)
		bot_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bot_mi)

	match id:
		"lamb":
			for k in range(4):
				var bm := BoxMesh.new()
				bm.size = Vector3(0.068, 0.052, 0.050)
				add_dual_piece.call(bm, Vector3(0, 0, -0.14 + float(k) * 0.068), Vector3(0, k * 14.0, 0))
		"wing":
			# Twin plump chicken wings on dual skewers
			_add_cyl(root, 0.005, 0.005, 0.44, Vector3(0.04, 0.0, 0.02), bamboo_m, 6, false, Vector3(90, 0, 0))
			for wz in [-0.08, 0.02]:
				var sm := SphereMesh.new()
				sm.radius = 0.058
				sm.height = 0.072
				add_dual_piece.call(sm, Vector3(0.018, 0, wz), Vector3(0, 12, 0))
				var bm := BoxMesh.new()
				bm.size = Vector3(0.11, 0.048, 0.048)
				add_dual_piece.call(bm, Vector3(0.012, 0, wz + 0.036), Vector3(0, -18, 0))
		"squid":
			for k in range(4):
				var cm := CylinderMesh.new()
				cm.top_radius = 0.020
				cm.bottom_radius = 0.028
				cm.height = 0.095
				add_dual_piece.call(cm, Vector3(sin(float(k) * 1.3) * 0.018, 0, -0.13 + float(k) * 0.062), Vector3(0, k * 35.0, 90))
		"corn":
			for k in range(4):
				var cm := CylinderMesh.new()
				cm.top_radius = 0.044
				cm.bottom_radius = 0.046
				cm.height = 0.046
				add_dual_piece.call(cm, Vector3(0, 0, -0.13 + float(k) * 0.060), Vector3(90, 0, 0))
		"shrimp":
			for k in range(3):
				var tm := TorusMesh.new()
				tm.inner_radius = 0.022
				tm.outer_radius = 0.046
				tm.rings = 10
				add_dual_piece.call(tm, Vector3(0.0, 0, -0.12 + float(k) * 0.088), Vector3(0, 0, 0))
		_:
			# ricecake
			for k in range(4):
				var bm := BoxMesh.new()
				bm.size = Vector3(0.072, 0.044, 0.046)
				add_dual_piece.call(bm, Vector3(0, 0, -0.135 + float(k) * 0.065), Vector3(0, 0, 0))

	# Seasoning flake dots on BOTH faces so flipping keeps seasoning clear!
	for sgn_y in [1.0, -1.0]:
		for fi in range(5):
			var pz := -0.13 + float(fi) * 0.056
			var px := (-0.022 if fi % 2 == 0 else 0.022)
			var c_dot := _add_box(root, Vector3(0.016, 0.010, 0.016), Vector3(px, sgn_y * 0.032, pz), cumin_mat, false)
			c_dot.visible = false
			cumin_nodes.append(c_dot)
			var r_dot := _add_box(root, Vector3(0.018, 0.011, 0.018), Vector3(-px * 0.9, sgn_y * 0.033, pz + 0.014), chili_mat, false)
			r_dot.visible = false
			chili_nodes.append(r_dot)
			var rx_dot := _add_box(root, Vector3(0.020, 0.013, 0.020), Vector3(px * 0.4, sgn_y * 0.035, pz - 0.010), chili_mat, false)
			rx_dot.visible = false
			chili_extra.append(rx_dot)

	return {
		"node": root,
		"top_mats": [top_mat],
		"bot_mats": [bot_mat],
		"cumin_nodes": cumin_nodes,
		"chili_nodes": chili_nodes,
		"chili_extra_nodes": chili_extra,
	}


# ---------- Moored Boats, NPCs, Lanterns, River Lotus Lanterns & Upgrades ----------

func _build_canal_boats() -> void:
	var c := Node3D.new()
	c.name = "CanalBoats"
	add_child(c)
	_boats_root = c
	var hull_m := _solid_mat(Color(0.14, 0.10, 0.08), 0.56)
	var canopy_m := _solid_mat(Color(0.24, 0.20, 0.16), 0.78)
	var l_mat := _solid_mat(Color(1.0, 0.78, 0.42), 0.3, 0.0, Color(1.0, 0.62, 0.20), 2.8)
	_lantern_mats.append(l_mat)
	for cfg in [{"pos": Vector3(5.35, WATER_Y + 0.08, -7.2), "yaw": 0.08}, {"pos": Vector3(5.75, WATER_Y + 0.08, 9.2), "yaw": -0.10}]:
		var bn := Node3D.new()
		bn.position = cfg["pos"]
		bn.rotation.y = float(cfg["yaw"])
		c.add_child(bn)
		_add_box(bn, Vector3(1.45, 0.34, 4.4), Vector3(0.0, 0.10, 0.0), hull_m, true)
		_add_box(bn, Vector3(1.22, 0.28, 0.85), Vector3(0.0, 0.22, -2.35), hull_m, true, Vector3(-16, 0, 0))
		_add_box(bn, Vector3(1.22, 0.28, 0.85), Vector3(0.0, 0.22, 2.35), hull_m, true, Vector3(16, 0, 0))
		_add_cyl(bn, 0.72, 0.72, 2.15, Vector3(0.0, 0.52, 0.0), canopy_m, 12, true, Vector3(90, 0, 0))
		_add_cyl(bn, 0.025, 0.03, 1.35, Vector3(0.0, 0.86, 2.15), hull_m, 6, false, Vector3(24, 0, 0))
		_add_sphere(bn, 0.15, 0.38, Vector3(0.0, 1.18, 2.48), l_mat)
		var bl := _add_point_light(bn, Vector3(0.0, 1.18, 2.48), Color(1.0, 0.68, 0.30), 2.4, 8.5, false)
		_lantern_lights.append({"light": bl, "base": 2.4})
		_boats.append({"node": bn, "base_y": (cfg["pos"] as Vector3).y, "phase": _rng.randf_range(0, TAU)})


func _create_npc_figure(robe_col: Color, hat_col: Color, carry_lantern := false) -> Node3D:
	var n := Node3D.new()
	var body_m := _solid_mat(robe_col, 0.78)
	var sash_m := _solid_mat(Color(0.18, 0.14, 0.12), 0.85)
	var skin_m := _solid_mat(Color(0.90, 0.76, 0.66), 0.72)
	var hat_m := _solid_mat(hat_col, 0.78)
	_add_cyl(n, 0.15, 0.20, 0.94, Vector3(0.0, 0.82, 0.0), body_m, 12, true)
	_add_cyl(n, 0.175, 0.175, 0.09, Vector3(0.0, 0.84, 0.0), sash_m, 12, false)
	_add_cyl(n, 0.075, 0.08, 0.42, Vector3(-0.085, 0.21, 0.0), sash_m, 8, false)
	_add_cyl(n, 0.075, 0.08, 0.42, Vector3(0.085, 0.21, 0.0), sash_m, 8, false)
	_add_sphere(n, 0.115, 0.23, Vector3(0.0, 1.44, 0.0), skin_m, false, 10)
	_add_cyl(n, 0.03, 0.24, 0.11, Vector3(0.0, 1.56, 0.0), hat_m, 12, false)
	var arm := Node3D.new()
	arm.name = "Arm"
	arm.position = Vector3(0.20, 1.16, 0.0)
	n.add_child(arm)
	_add_cyl(arm, 0.048, 0.044, 0.38, Vector3(0.0, -0.16, 0.12), body_m, 8, false, Vector3(58, 0, 0))
	if carry_lantern:
		var lm := _solid_mat(Color(1.0, 0.78, 0.40), 0.3, 0.0, Color(1.0, 0.62, 0.20), 2.5)
		_lantern_mats.append(lm)
		_add_cyl(arm, 0.012, 0.012, 0.38, Vector3(0.0, -0.14, 0.42), hat_m, 6, false, Vector3(72, 0, 0))
		_add_sphere(arm, 0.11, 0.26, Vector3(0.0, -0.28, 0.56), lm)
	return n


func _build_npcs_and_vendors() -> void:
	var npcs := Node3D.new()
	npcs.name = "VendorsAndVisitors"
	add_child(npcs)
	# Keep quiet shopkeepers behind backdrop noodle & tea shops only (none near our hero BBQ stall!)
	var v_cfgs := [
		{"pos": Vector3(-5.15, 0.0, 1.0),  "yaw": PI * 0.5,  "col": Color(0.18, 0.38, 0.46), "hat": Color(0.16, 0.18, 0.22)},
		{"pos": Vector3(1.88, 0.0, -5.6),  "yaw": -PI * 0.5, "col": Color(0.42, 0.34, 0.22), "hat": Color(0.24, 0.18, 0.14)},
	]
	for vc in v_cfgs:
		var vn := _create_npc_figure(vc["col"], vc["hat"], false)
		vn.position = vc["pos"]
		vn.rotation.y = float(vc["yaw"])
		npcs.add_child(vn)
		_vendors.append({"node": vn, "arm": vn.get_node("Arm"), "phase": _rng.randf_range(0, TAU)})

	# Strolling East-bank lantern visitors & north-alley visitor (keeps BBQ plaza clear!)
	var w_cfgs := [
		{"x": -0.95, "z0": -12.0, "z1": -0.8, "spd": 0.80, "dir": 1.0,  "col": Color(0.24, 0.32, 0.46), "lan": true},
		{"x": 9.75,  "z0": -11.0, "z1": 11.0, "spd": 0.72, "dir": 1.0,  "col": Color(0.28, 0.38, 0.36), "lan": true},
		{"x": 9.75,  "z0": -11.0, "z1": 11.0, "spd": 0.65, "dir": -1.0, "col": Color(0.38, 0.30, 0.44), "lan": true},
	]
	for wc in w_cfgs:
		var wn := _create_npc_figure(wc["col"], Color(0.16, 0.14, 0.14), bool(wc["lan"]))
		var start_z := lerpf(float(wc["z0"]), float(wc["z1"]), _rng.randf())
		wn.position = Vector3(float(wc["x"]), 0.0, start_z)
		npcs.add_child(wn)
		_visitors.append({"node": wn, "x": float(wc["x"]), "z": start_z, "z0": float(wc["z0"]), "z1": float(wc["z1"]), "spd": float(wc["spd"]), "dir": float(wc["dir"]), "phase": _rng.randf_range(0, TAU)})


func _build_lanterns_and_banners() -> void:
	var ln := Node3D.new()
	ln.name = "LanternsAndBanners"
	add_child(ln)
	# 3. Also nudge default red/amber street lantern glow slightly warmer & richer (less white blowout)
	var red_m := _solid_mat(Color(0.96, 0.20, 0.12), 0.38, 0.0, Color(0.98, 0.22, 0.10), 1.85)
	var amber_m := _solid_mat(Color(1.0, 0.68, 0.28), 0.38, 0.0, Color(1.0, 0.58, 0.20), 1.75)
	var cap_m := _solid_mat(Color(0.22, 0.14, 0.10), 0.65)
	_red_lantern_mats.append(red_m)
	_lantern_mats.append(amber_m)

	var rope_m := _solid_mat(Color(0.10, 0.08, 0.08), 0.85)
	for sz in [-12.5, -8.5, -3.5, 1.5, 6.2, 10.8, 13.8]:
		var l_y := 4.15 if (sz < -1.5 and sz > -8.6) else 3.98
		_add_box(ln, Vector3(6.8, 0.03, 0.03), Vector3(-1.8, l_y, sz), rope_m, false)
		for lx in [-3.8, -1.8, 0.2]:
			var is_red := int(absf(sz + lx)) % 2 == 0
			var piv := Node3D.new()
			piv.position = Vector3(lx, l_y, sz)
			ln.add_child(piv)
			_add_cyl(piv, 0.012, 0.012, 0.34, Vector3(0, -0.17, 0), rope_m, 6, false)
			_add_sphere(piv, 0.21, 0.48, Vector3(0, -0.52, 0), red_m if is_red else amber_m, false, 10)
			_add_cyl(piv, 0.10, 0.10, 0.05, Vector3(0, -0.29, 0), cap_m, 10, false)
			_add_cyl(piv, 0.09, 0.09, 0.05, Vector3(0, -0.75, 0), cap_m, 10, false)
			_sway_lanterns.append({"node": piv, "phase": _rng.randf_range(0, TAU)})
		var ol := _add_point_light(ln, Vector3(-1.8, l_y - 0.5, sz), Color(1.0, 0.68, 0.36), 2.1, 10.5, false)
		_lantern_lights.append({"light": ol, "base": 2.1})

	for ez in [-11.5, -6.5, -1.5, 4.5, 9.0, 12.8]:
		var piv := Node3D.new()
		piv.position = Vector3(10.05, 3.25, ez)
		ln.add_child(piv)
		_add_sphere(piv, 0.24, 0.54, Vector3(0, -0.35, 0), amber_m if int(absf(ez)) % 2 == 0 else red_m, false, 10)
		_sway_lanterns.append({"node": piv, "phase": _rng.randf_range(0, TAU)})
		var el := _add_point_light(ln, Vector3(9.45, 2.9, ez), Color(1.0, 0.62, 0.28), 2.6, 12.0, false)
		_lantern_lights.append({"light": el, "base": 2.6})

	# Swaying Skewer Cloth Banner tucked neatly at north corner of the West-wall shopfront
	var piv_b := Node3D.new()
	piv_b.position = Vector3(-3.98, 2.74, 3.55)
	ln.add_child(piv_b)
	_add_box(piv_b, Vector3(0.56, 0.04, 0.04), Vector3.ZERO, cap_m, false)
	_add_quad_art(piv_b, Vector2(0.52, 1.05), Vector3(0.0, -0.56, 0.0), "banner_skewer.png", Vector3.ZERO, true, 0.36)
	_sway_banners.append({"node": piv_b, "phase": _rng.randf_range(0, TAU)})


func _build_lotus_activity() -> void:
	_activities_node = Node3D.new()
	_activities_node.name = "LotusAndFireworks"
	add_child(_activities_node)
	var basket_m := _solid_mat(Color(0.68, 0.52, 0.30), 0.80)
	_lantern_glow_mat_lotus = _solid_mat(Color(0.98, 0.46, 0.62), 0.36, 0.0, Color(0.98, 0.38, 0.54), 1.55)

	var lb := Node3D.new()
	lb.position = LOTUS_BASKET_POS
	_activities_node.add_child(lb)
	_add_cyl(lb, 0.32, 0.24, 0.40, Vector3(0, 0.20, 0), basket_m, 12, true)
	for i in range(3):
		var la := float(i) * TAU / 3.0
		_add_cyl(lb, 0.11, 0.08, 0.08, Vector3(cos(la) * 0.11, 0.44, sin(la) * 0.11), _lantern_glow_mat_lotus, 8, false)
	_add_point_light(lb, Vector3(0.0, 0.72, 0.0), Color(1.0, 0.52, 0.62), 0.85, 3.8, false)


func _build_upgrade_groups() -> void:
	var red_m := _solid_mat(Color(0.96, 0.14, 0.09), 0.36, 0.0, Color(0.98, 0.16, 0.08), 1.75)
	var gold_m := _solid_mat(Color(0.98, 0.74, 0.26), 0.30, 0.25, Color(0.98, 0.66, 0.18), 1.85)
	var wood_m := _pbr_mat("dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.0, 2.0), 0.56)
	var paper_m := _solid_mat(Color(0.86, 0.26, 0.16), 0.70, 0.0, Color(0.92, 0.36, 0.18), 0.28)
	var rope_m := _solid_mat(Color(0.12, 0.09, 0.08), 0.85)
	_red_lantern_mats.append(red_m)

	# 1. 满巷红灯笼加挂 (flanks BOTH sides of the lane so center night sky stays open for fireworks!)
	_upg_lanterns_grp = Node3D.new()
	_upg_lanterns_grp.name = "Upgrade_ExtraLanterns"
	_upg_lanterns_grp.visible = false
	add_child(_upg_lanterns_grp)
	for sz in [-14.0, -10.4, -6.2, -1.2, 3.8, 8.6, 12.2]:
		for lx in [-4.55, 1.45]:
			var piv := Node3D.new()
			piv.position = Vector3(lx, 3.58, sz)
			_upg_lanterns_grp.add_child(piv)
			_add_cyl(piv, 0.01, 0.01, 0.28, Vector3(0, -0.14, 0), rope_m, 6, false)
			_add_sphere(piv, 0.21, 0.48, Vector3(0, -0.44, 0), red_m, false, 10)
			_add_cyl(piv, 0.09, 0.09, 0.05, Vector3(0, -0.22, 0), gold_m, 8, false)
			_add_cyl(piv, 0.08, 0.08, 0.05, Vector3(0, -0.68, 0), gold_m, 8, false)
			_sway_lanterns.append({"node": piv, "phase": _rng.randf_range(0, TAU)})
		var el := _add_point_light(_upg_lanterns_grp, Vector3(-1.8, 3.05, sz), Color(1.0, 0.36, 0.16), 0.68, 9.5, false)
		_lantern_lights.append({"light": el, "base": 0.68})

	# 2. 沿河纸伞雅座 (3 riverside oiled-paper umbrella seating sets along North & side bank!)
	_upg_umbrellas_grp = Node3D.new()
	_upg_umbrellas_grp.name = "Upgrade_RiversideUmbrellas"
	_upg_umbrellas_grp.visible = false
	add_child(_upg_umbrellas_grp)
	for uz in [-12.2, -9.4, 12.6]:
		var ux := 0.92 if uz < 0.0 else 0.85
		var un := Node3D.new()
		un.position = Vector3(ux, 0.0, uz)
		_upg_umbrellas_grp.add_child(un)
		_add_box(un, Vector3(0.84, 0.07, 0.84), Vector3(0, 0.62, 0), wood_m, true)
		_add_cyl(un, 0.04, 0.04, 2.35, Vector3(0, 1.18, 0), wood_m, 8, false)
		_add_cyl(un, 0.08, 1.12, 0.34, Vector3(0, 2.32, 0), paper_m, 14, true)
		for sz_off in [-0.62, 0.62]:
			_add_box(un, Vector3(0.36, 0.06, 0.36), Vector3(0, 0.40, sz_off), wood_m, true)
		_add_sphere(un, 0.085, 0.13, Vector3(0, 0.72, 0), gold_m)
		_add_point_light(un, Vector3(0, 1.25, 0), Color(1.0, 0.68, 0.30), 0.72, 5.2, false)

	# 3. 古桥暖光串灯 (warm golden fairy lights draping both arches of Stone Arch Bridge!)
	_upg_bridge_grp = Node3D.new()
	_upg_bridge_grp.name = "Upgrade_BridgeLights"
	_upg_bridge_grp.visible = false
	add_child(_upg_bridge_grp)
	for bi in range(15):
		var bx := lerpf(BRIDGE_X_MIN + 0.15, BRIDGE_X_MAX - 0.15, float(bi) / 14.0)
		var by := _bridge_deck_y(bx) + 0.96
		for bz in [0.28, 3.72]:
			_add_sphere(_upg_bridge_grp, 0.085, 0.16, Vector3(bx, by, bz), gold_m, false, 8)
		if bi % 3 == 1:
			var bl := _add_point_light(_upg_bridge_grp, Vector3(bx, by + 0.15, 2.0), Color(1.0, 0.74, 0.32), 0.92, 8.5, false)
			_lantern_lights.append({"light": bl, "base": 0.92})

	# 4. 河岸大烟花炮筒 (East-bank ornate firework mortar rack -> unlocks G!)
	_upg_fireworks_grp = Node3D.new()
	_upg_fireworks_grp.name = "Upgrade_FireworkRack"
	_upg_fireworks_grp.visible = false
	add_child(_upg_fireworks_grp)
	var rack_pos := Vector3(9.35, 0.0, -0.8)
	var rn := Node3D.new()
	rn.position = rack_pos
	_upg_fireworks_grp.add_child(rn)
	_add_box(rn, Vector3(0.75, 0.16, 1.80), Vector3(0, 0.08, 0), wood_m, true)
	for mi in range(3):
		var mz := -0.52 + float(mi) * 0.52
		_add_cyl(rn, 0.12, 0.13, 0.85, Vector3(0, 0.55, mz), red_m, 12, true)
		_add_cyl(rn, 0.135, 0.135, 0.07, Vector3(0, 0.82, mz), gold_m, 12, false)
	_add_point_light(rn, Vector3(-0.35, 1.25, 0), Color(1.0, 0.70, 0.30), 2.0, 7.0, false)


func _apply_upgrades_visual() -> void:
	if _stove_lv2_grp != null:
		_stove_lv2_grp.visible = (_stove_lv >= 2)
	if _stove_lv3_grp != null:
		_stove_lv3_grp.visible = (_stove_lv >= 3)
	for i in range(_slot_lids.size()):
		_slot_lids[i].visible = (_stove_lv < 2)
	if _upg_lanterns_grp != null:
		_upg_lanterns_grp.visible = bool(_upgrades["lanterns"])
	if _upg_umbrellas_grp != null:
		_upg_umbrellas_grp.visible = bool(_upgrades["umbrellas"])
	if _upg_bridge_grp != null:
		_upg_bridge_grp.visible = bool(_upgrades["bridge_lights"])
	if _upg_fireworks_grp != null:
		_upg_fireworks_grp.visible = bool(_upgrades["fireworks"])


func _build_rain_system() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.position = Vector3(1.5, 9.5, 0.0)
	_rain_particles.amount = 520
	_rain_particles.lifetime = 1.15
	_rain_particles.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(11.0, 0.5, 16.0)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 3.0
	pm.gravity = Vector3(0, -12.0, 0)
	pm.initial_velocity_min = 9.0
	pm.initial_velocity_max = 12.0
	_rain_particles.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(0.015, 0.65, 0.015)
	bm.material = _solid_mat(Color(0.78, 0.90, 1.0), 0.1, 0.0, Color(0.68, 0.84, 1.0), 0.58, 0.48)
	_rain_particles.draw_pass_1 = bm
	_rain_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain_particles)


# ---------- Procedural Audio Engine ----------

func _init_audio() -> void:
	_sfx_pool.clear()
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)
	_canal_player = AudioStreamPlayer.new()
	_canal_player.stream = _bake_canal_ambience()
	_canal_player.volume_db = -20.0
	add_child(_canal_player)
	_canal_player.play()

	_sizzle_bed_player = AudioStreamPlayer.new()
	_sizzle_bed_player.stream = _bake_sizzle_loop()
	_sizzle_bed_player.volume_db = -26.0
	add_child(_sizzle_bed_player)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.stream = _bake_jiangnan_bgm()
	_bgm_player.volume_db = -13.0
	add_child(_bgm_player)

	_wav_drop = _bake_drop_sizzle()
	_wav_flip = _bake_flip()
	_wav_sauce = _bake_sauce_brush()
	_wav_spice = _bake_spice_shake()
	_wav_fan = _bake_fan_whoosh()
	_wav_trash = _bake_trash_clunk()
	_wav_coin = _bake_coin_clink()
	_wav_perfect = _bake_perfect_chime()
	_wav_fever = _bake_fever_drum()
	_wav_fw_launch = _bake_fw_launch()
	_wav_fw_burst = _bake_fw_burst()
	_wav_chime = _bake_simple_chime()
	_wav_buzz = _bake_soft_buzz()


func _bake_wav(samples: PackedFloat32Array, sr: int, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var iv := int(clampf(samples[i], -0.96, 0.96) * 32767.0)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = sr
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w


func _bake_canal_ambience() -> AudioStreamWAV:
	var sr := 22050
	var n := sr * 4
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in range(n):
		var t := float(i) / float(sr)
		lp1 = lerpf(lp1, rng.randf_range(-1, 1), 0.05)
		lp2 = lerpf(lp2, lp1, 0.06)
		buf[i] = lp2 * 1.15 * (0.68 + 0.32 * sin(t * TAU * 0.25))
	return _bake_wav(buf, sr, true)


func _bake_sizzle_loop() -> AudioStreamWAV:
	var sr := 22050
	var n := sr * 2
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3031
	var prev := 0.0
	for i in range(n):
		var raw := rng.randf_range(-1, 1)
		var hp := raw - prev * 0.72
		prev = raw
		var crackle := 1.0 if rng.randf() < 0.008 else 0.0
		buf[i] = (hp * 0.16 + raw * crackle * 0.42)
	return _bake_wav(buf, sr, true)


func _bake_drop_sizzle() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.50)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4041
	var prev := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var raw := rng.randf_range(-1, 1)
		var hp := raw - prev * 0.65
		prev = raw
		var env := smoothstep(0.0, 0.025, t) * exp(-t * 4.2)
		buf[i] = hp * env * 0.46
	return _bake_wav(buf, sr)


func _bake_flip() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.20)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4042
	for i in range(n):
		var t := float(i) / float(sr)
		var clack := sin(t * TAU * 860.0) * exp(-t * 36.0) * 0.34
		var snap := rng.randf_range(-1, 1) * exp(-pow((t - 0.04) / 0.018, 2.0)) * 0.30
		buf[i] = clack + snap
	return _bake_wav(buf, sr)


func _bake_sauce_brush() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.28)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4043
	for i in range(n):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.16 + 0.18 * sin(t / 0.28 * PI))
		buf[i] = lp * sin(t / 0.28 * PI) * 0.48
	return _bake_wav(buf, sr)


func _bake_spice_shake() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.26)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4044
	var prev := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var raw := rng.randf_range(-1, 1)
		var hp := raw - prev * 0.80
		prev = raw
		var e1 := exp(-pow((t - 0.05) / 0.020, 2.0))
		var e2 := exp(-pow((t - 0.15) / 0.022, 2.0)) * 0.85
		buf[i] = hp * (e1 + e2) * 0.42
	return _bake_wav(buf, sr)


func _bake_fan_whoosh() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.46)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4045
	for i in range(n):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.10 + 0.16 * sin(t / 0.46 * PI))
		var e := sin(t / 0.46 * PI)
		buf[i] = lp * e * 0.65 + sin(t * TAU * lerpf(150.0, 90.0, t / 0.46)) * e * 0.10
	return _bake_wav(buf, sr)


func _bake_trash_clunk() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.26)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		buf[i] = sin(t * TAU * lerpf(210.0, 92.0, t / 0.26)) * exp(-t * 15.0) * 0.52
	return _bake_wav(buf, sr)


func _bake_coin_clink() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.40)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var v := sin(t * TAU * 1568.0) * exp(-t * 11.0) * 0.28
		if t > 0.065:
			var t2 := t - 0.065
			v += sin(t2 * TAU * 2093.0) * exp(-t2 * 9.0) * 0.30
		buf[i] = v
	return _bake_wav(buf, sr)


func _bake_perfect_chime() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.65)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes := [587.33, 783.99, 1046.50, 1174.66]
	for i in range(n):
		var t := float(i) / float(sr)
		var v := 0.0
		for ni in range(notes.size()):
			var t0 := float(ni) * 0.055
			if t > t0:
				var dt := t - t0
				v += sin(dt * TAU * float(notes[ni])) * exp(-dt * 6.5) * 0.24
		buf[i] = v
	return _bake_wav(buf, sr)


func _bake_fever_drum() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.90)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var d1 := sin(t * TAU * lerpf(150.0, 58.0, minf(t / 0.25, 1.0))) * exp(-t * 8.5) * 0.55
		var d2 := 0.0
		if t > 0.16:
			var t2 := t - 0.16
			d2 = sin(t2 * TAU * lerpf(165.0, 62.0, minf(t2 / 0.28, 1.0))) * exp(-t2 * 7.5) * 0.55
		var gong := sin(maxf(0, t - 0.32) * TAU * 523.25) * exp(-maxf(0, t - 0.32) * 3.0) * (0.24 if t > 0.32 else 0.0)
		buf[i] = d1 + d2 + gong
	return _bake_wav(buf, sr)


func _bake_fw_launch() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.72)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6060
	for i in range(n):
		var t := float(i) / float(sr)
		var u := t / 0.72
		var wh := sin(t * TAU * lerpf(420.0, 1480.0, u)) * (1.0 - u) * 0.22
		var tail := rng.randf_range(-1, 1) * (1.0 - u * 0.5) * 0.12
		buf[i] = wh + tail
	return _bake_wav(buf, sr)


func _bake_fw_burst() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.85)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6061
	for i in range(n):
		var t := float(i) / float(sr)
		var boom := sin(t * TAU * lerpf(120.0, 38.0, minf(t / 0.4, 1.0))) * exp(-t * 6.5) * 0.48
		var crack := rng.randf_range(-1, 1) * exp(-t * 3.4) * (0.36 if t < 0.18 else 0.22)
		buf[i] = boom + crack
	return _bake_wav(buf, sr)


func _bake_simple_chime() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.42)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		buf[i] = sin(t * TAU * 659.25) * exp(-t * 6.0) * 0.25
	return _bake_wav(buf, sr)


func _bake_soft_buzz() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.22)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		buf[i] = sin(t * TAU * 185.0) * exp(-t * 14.0) * 0.28
	return _bake_wav(buf, sr)


func _bake_jiangnan_bgm() -> AudioStreamWAV:
	var sr := 22050
	var notes := [293.66, 329.63, 392.0, 440.0, 523.25, 440.0, 392.0, 329.63, 293.66, 440.0, 392.0, 329.63, 261.63, 293.66, 329.63, 293.66]
	var step_s := 0.85
	var total := int(sr * step_s * notes.size())
	var buf := PackedFloat32Array()
	buf.resize(total)
	for ni in range(notes.size()):
		var f: float = float(notes[ni])
		var start := int(float(ni) * step_s * sr)
		for k in range(int(sr * 1.4)):
			var idx := start + k
			if idx >= total:
				break
			var t := float(k) / float(sr)
			buf[idx] += (sin(t * TAU * f) * 0.62 + sin(t * TAU * f * 2.0) * 0.18) * minf(t / 0.015, 1.0) * exp(-t * 2.1) * 0.22
	return _bake_wav(buf, sr, true)


func _play_sfx(wav: AudioStreamWAV, vol_db := -6.0, pitch := 1.0) -> void:
	if not _sfx_on or wav == null or _sfx_pool.is_empty():
		return
	var p := _sfx_pool[_sfx_pool_idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()
	p.stream = wav
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


# ---------- Camera, Collision & Ground ----------

func _setup_camera() -> void:
	_cam = Camera3D.new()
	_cam.fov = 56.0
	_cam.near = 0.08
	_cam.far = 140.0
	add_child(_cam)
	_cam.current = true


func _spawn_at_bridgehead() -> void:
	_walker.place_at(Vector3(-1.30, 0.0, 10.35), PI)
	_cam_yaw = -0.14
	_cam_pitch = 0.14
	_cam_dist = 4.6
	_cam_snap = true


func _get_ground_y(pos: Vector3) -> float:
	if pos.x >= BRIDGE_X_MIN and pos.x <= BRIDGE_X_MAX and pos.z >= BRIDGE_Z_MIN and pos.z <= BRIDGE_Z_MAX:
		return _bridge_deck_y(pos.x)
	if pos.x >= STAIR_X_MIN and pos.x <= STAIR_X_MAX and pos.z >= STAIR_Z_BOT and pos.z <= STAIR_Z_TOP:
		return _stair_y(pos.z)
	if _walker != null and _walker.world_pos.y > 1.9:
		if pos.x >= DECK2_X_MIN and pos.x <= DECK2_X_MAX and pos.z >= DECK2_Z_MIN and pos.z <= DECK2_Z_MAX:
			return DECK2_Y
	return 0.0


func _get_surface(pos: Vector3) -> String:
	if pos.x >= BRIDGE_X_MIN and pos.x <= BRIDGE_X_MAX and pos.z >= BRIDGE_Z_MIN and pos.z <= BRIDGE_Z_MAX:
		return "bridge"
	if (_walker != null and _walker.world_pos.y > 1.9) or (pos.x >= STAIR_X_MIN and pos.x <= STAIR_X_MAX and pos.z >= STAIR_Z_BOT and pos.z <= STAIR_Z_TOP):
		return "wood"
	return "stone"


func _resolve_xz(pos: Vector3, r: float) -> Vector3:
	var p := pos
	var cur := _walker.world_pos if _walker != null else pos
	var is_2f := (cur.y > 2.2)

	var cur_on_stair := (cur.z >= STAIR_Z_BOT - 0.25 and cur.z <= STAIR_Z_TOP + 0.15 and cur.x >= STAIR_X_MIN - 0.15 and cur.x <= STAIR_X_MAX + 0.15)
	var target_on_stair := (p.z >= STAIR_Z_BOT - 0.20 and p.z <= STAIR_Z_TOP + 0.15 and p.x >= STAIR_X_MIN - 0.10 and p.x <= STAIR_X_MAX + 0.10)
	if (cur_on_stair and (cur.y > 0.02 or p.z >= STAIR_Z_BOT)) or (target_on_stair and (is_2f or p.z <= STAIR_Z_BOT + 0.65)):
		p.x = clampf(p.x, STAIR_X_MIN + 0.14 + r, STAIR_X_MAX - 0.14 - r)
		return p

	if is_2f:
		p.x = clampf(p.x, DECK2_X_MIN + 0.22 + r, DECK2_X_MAX - 0.22 - r)
		p.z = minf(p.z, DECK2_Z_MAX - 0.22 - r)
		var in_stair_mouth := (p.x >= STAIR_X_MIN + 0.05 and p.x <= STAIR_X_MAX - 0.05)
		if not in_stair_mouth and p.z < DECK2_Z_MIN + 0.22 + r:
			p.z = DECK2_Z_MIN + 0.22 + r
		return p

	var in_shop_now := (cur.x < -5.5)
	var in_door := (p.z >= SHOP_DOOR_Z_MIN + r * 0.5 and p.z <= SHOP_DOOR_Z_MAX - r * 0.5)
	if in_shop_now or (p.x < -5.5 and in_door):
		p.x = maxf(p.x, SHOP_X_MIN + r)
		p.z = clampf(p.z, SHOP_Z_MIN + r, SHOP_Z_MAX - r)
		if in_shop_now and not in_door and p.x > SHOP_X_MAX - r:
			p.x = SHOP_X_MAX - r
		for sb in _stall_boxes:
			p = _push_out_box(p, sb["min"], sb["max"], r)
		return p

	var on_bridge_now := (cur.x > 2.15 and cur.x < 8.85)
	var in_bridge_approach := (p.z >= BRIDGE_Z_MIN + 0.25 and p.z <= BRIDGE_Z_MAX - 0.25)
	var crossing_from_east := (cur.x >= 8.85 and p.x < EAST_X_MIN + r and in_bridge_approach)
	var crossing_from_west := (cur.x <= 2.15 and p.x > STREET_X_MAX - r and in_bridge_approach)
	if on_bridge_now or crossing_from_east or crossing_from_west:
		p.z = clampf(p.z, BRIDGE_Z_MIN + 0.42 + r, BRIDGE_Z_MAX - 0.42 - r)
		return p

	if cur.x >= 8.85:
		p.x = clampf(p.x, EAST_X_MIN + r, EAST_X_MAX - r)
		p.z = clampf(p.z, -13.6 + r, 13.6 - r)
		return p

	p.z = clampf(p.z, STREET_Z_MIN + r, STREET_Z_MAX - r)
	if not in_bridge_approach:
		p.x = minf(p.x, STREET_X_MAX - r)
	if not in_door:
		p.x = maxf(p.x, STREET_X_MIN + r)
	if cur.x > STAIR_X_MAX + 0.1 and p.z > STAIR_Z_BOT + 0.55 and p.z < STAIR_Z_TOP and p.x < STAIR_X_MAX + r and p.y < 0.2:
		p.x = STAIR_X_MAX + r
	for sb in _stall_boxes:
		p = _push_out_box(p, sb["min"], sb["max"], r)
	if not in_bridge_approach:
		p.x = minf(p.x, STREET_X_MAX - r)
	if not in_door:
		p.x = maxf(p.x, STREET_X_MIN + r)
	return p


func _push_out_box(p: Vector3, bmin: Vector2, bmax: Vector2, r: float) -> Vector3:
	if p.x > bmin.x - r and p.x < bmax.x + r and p.z > bmin.y - r and p.z < bmax.y + r:
		var dl := absf(p.x - (bmin.x - r))
		var dr := absf((bmax.x + r) - p.x)
		var dt := absf(p.z - (bmin.y - r))
		var db := absf((bmax.y + r) - p.z)
		var m := minf(minf(dl, dr), minf(dt, db))
		if m == dl: p.x = bmin.x - r
		elif m == dr: p.x = bmax.x + r
		elif m == dt: p.z = bmin.y - r
		else: p.z = bmax.y + r
	return p


func _update_camera(delta: float) -> void:
	if _cam == null or _walker == null:
		return
	if _cooking:
		# Crisp angled chef top-down view framing 6 grill slots + 3 customers + bridge clear of larger bottom HUD!
		_cam.fov = 58.0
		var chef_cam := Vector3(-2.22, 2.52, 7.90)
		var look_tgt := Vector3(-2.06, 0.98, 4.58)
		if _cam_snap:
			_cam_smooth_pos = chef_cam
			_cam_snap = false
		else:
			_cam_smooth_pos = _cam_smooth_pos.lerp(chef_cam, clampf(delta * 8.0, 0.0, 1.0))
		_cam.global_position = _cam_smooth_pos
		_cam.look_at(look_tgt, Vector3.UP)
		return

	_cam.fov = 54.0
	if _first_person:
		_cam.global_position = _walker.world_pos + Vector3(0.0, 1.54 + _walker.get_stride_bob() * 0.4, 0.0)
		_cam.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
		return

	var target := _walker.world_pos + Vector3(0.0, 1.32, 0.0)
	var back := Vector3(sin(_cam_yaw) * cos(_cam_pitch), sin(_cam_pitch), cos(_cam_yaw) * cos(_cam_pitch)) * _cam_dist
	var desired := target + back
	desired.y = maxf(desired.y, _get_ground_y(desired) + 0.45)
	if desired.x < -5.35 and _walker.world_pos.x < -5.35:
		desired.x = clampf(desired.x, -10.1, -5.7)
		desired.y = minf(desired.y, 3.25)
	elif desired.y > 2.6 and desired.y < 4.0 and _walker.world_pos.y < 2.2:
		desired.y = minf(desired.y, 3.35)
	if _cam_snap:
		_cam_smooth_pos = desired
		_cam_snap = false
	else:
		_cam_smooth_pos = _cam_smooth_pos.lerp(desired, clampf(delta * 10.0, 0.0, 1.0))
	_cam.global_position = _cam_smooth_pos
	_cam.look_at(target, Vector3.UP)


# ---------- Core Cooking Logic ----------

func _open_mode_picker() -> void:
	_mode_picker_open = true
	if _mode_modal != null:
		_mode_modal.visible = true
	if _prompt_btn != null:
		_prompt_btn.visible = false


func _close_mode_picker() -> void:
	_mode_picker_open = false
	if _mode_modal != null:
		_mode_modal.visible = false


func enter_stall_mode(mode: String) -> void:
	_close_mode_picker()
	_summary_open = false
	if _summary_modal != null:
		_summary_modal.visible = false
	_upgrade_open = false
	if _upgrade_modal != null:
		_upgrade_modal.visible = false

	_game_mode = mode
	_cooking = true
	_round_active = true
	_round_time_left = RUSH_DURATION
	_round_revenue = 0
	_round_served = 0
	_round_perfect = 0
	_round_lost = 0
	_combo = 0
	_max_combo = 0
	_fever_active = false
	_fan_timer = 0.0
	_fan_cd = 0.0
	_focused_slot = 0
	_selected_ing_idx = clampi(_selected_ing_idx, 0, _unlocked_ing_count() - 1)
	_walker.place_at(CHEF_STAND_POS, PI)
	_walker.set_first_person(true)
	_cam_snap = true

	_clear_grill_slots()
	_clear_customers()
	_spawn_customer_in_slot(0)
	_spawn_customer_in_slot(1)
	_customer_spawn_cd = 1.6

	if _roam_bar != null:
		_roam_bar.visible = false
	if _roam_status_panel != null:
		_roam_status_panel.visible = false
	if _prompt_btn != null:
		_prompt_btn.visible = false
	if _cook_hud != null:
		_cook_hud.visible = true
	if _focus_ring_3d != null:
		_focus_ring_3d.visible = true
	_update_focus_ring_3d()
	_update_basket_highlights()
	_rebuild_ing_strip()
	_refresh_cook_hud()
	_play_sfx(_wav_drop, -7.0, 1.05)
	_show_toast("点顾客选菜/出餐 · 点炉槽上架/翻面 · 点下方按钮刷料（键盘 1–6 / Z X C / F 同效）" if mode == "rush" else "悠闲夜摊开张！鼠标点点点或键盘都能轻松烤串")


func exit_stall_mode() -> void:
	_cooking = false
	_round_active = false
	_fever_active = false
	_mode_picker_open = false
	_upgrade_open = false
	_summary_open = false
	if _mode_modal != null: _mode_modal.visible = false
	if _upgrade_modal != null: _upgrade_modal.visible = false
	if _summary_modal != null: _summary_modal.visible = false
	if _cook_hud != null: _cook_hud.visible = false
	if _focus_ring_3d != null: _focus_ring_3d.visible = false
	if _sizzle_bed_player != null: _sizzle_bed_player.stop()
	for cb in _customer_bubbles:
		(cb["panel"] as Control).visible = false
	for cr in _customer_rigs:
		if cr["root"] != null:
			(cr["root"] as Node3D).visible = false
	for cid in _customer_pool.keys():
		(_customer_pool[cid]["root"] as Node3D).visible = false
	_walker.set_first_person(_first_person)
	_walker.place_at(Vector3(-1.85, 0.0, 8.20), PI)
	_cam_yaw = 0.0
	_cam_pitch = 0.14
	_cam_dist = 4.6
	_cam_snap = true
	if _roam_bar != null: _roam_bar.visible = true
	if _roam_status_panel != null: _roam_status_panel.visible = true
	_refresh_roam_status()
	_sync_lantern_intensity(Time.get_ticks_msec() * 0.001)
	_show_toast("已收摊，可自由逛水巷 · 放河灯 · 进传送亭")


func _unlocked_ing_count() -> int:
	var n := 0
	for ing in INGREDIENTS:
		if int(ing["lv"]) <= _stove_lv:
			n += 1
	return n


func _clear_grill_slots() -> void:
	for s in _slots:
		if s["node"] != null and is_instance_valid(s["node"]):
			(s["node"] as Node3D).queue_free()
		s["node"] = null
		s["ing_idx"] = -1
		s["cook_a"] = 0.0
		s["cook_b"] = 0.0
		s["side_up"] = 0
		s["sauce"] = false
		s["cumin"] = false
		s["chili"] = 0
		s["flip_t"] = 1.0
		s["mesh_top_mats"] = []
		s["mesh_bot_mats"] = []
		s["cumin_nodes"] = []
		s["chili_nodes"] = []
		s["chili_extra_nodes"] = []
		s["last_state"] = "empty"
	for sp in _slot_smoke_parts:
		sp.emitting = false


func _clear_customers() -> void:
	# Reset deck cleanly when clearing customers? Keep cycling across rounds for maximum variety!
	_orders_spawned = 0
	for i in range(3):
		_customers[i] = {"active": false}
		if i < _customer_rigs.size():
			var cr: Dictionary = _customer_rigs[i]
			if cr["root"] != null:
				(cr["root"] as Node3D).visible = false
			cr["char_id"] = ""
			cr["root"] = null
			cr["happy_t"] = 0.0
		if i < _customer_bubbles.size():
			(_customer_bubbles[i]["panel"] as Control).visible = false


func _pick_next_customer_spec() -> Dictionary:
	var in_use := {}
	for i in range(3):
		var c: Dictionary = _customers[i]
		if bool(c.get("active", false)):
			in_use[String(c["char_id"])] = true
		elif i < _customer_rigs.size() and String(_customer_rigs[i]["char_id"]) != "" and float(_customer_rigs[i]["happy_t"]) > 0.0:
			in_use[String(_customer_rigs[i]["char_id"])] = true
	if _customer_deck.is_empty():
		var fresh_bag: Array[Dictionary] = []
		for sp in CUSTOMER_SPECS:
			fresh_bag.append(sp)
		for idx in range(fresh_bag.size() - 1, 0, -1):
			var j := _rng.randi() % (idx + 1)
			var tmp: Dictionary = fresh_bag[idx]
			fresh_bag[idx] = fresh_bag[j]
			fresh_bag[j] = tmp
		_customer_deck = fresh_bag
	for di in range(_customer_deck.size()):
		var cand: Dictionary = _customer_deck[di]
		if not in_use.has(String(cand["id"])):
			_customer_deck.remove_at(di)
			return cand
	for sp2 in CUSTOMER_SPECS:
		if not in_use.has(String(sp2["id"])):
			return sp2
	return CUSTOMER_SPECS[0]


func _spawn_customer_in_slot(ci: int) -> void:
	var spec := _pick_next_customer_spec()
	var cid := String(spec["id"])
	_orders_spawned += 1

	# Favor character's favorite unlocked ingredient (65% chance)
	var unlocked_idxs: Array[int] = []
	var fav_idxs: Array[int] = []
	var fav_list: Array = spec["fav"]
	for i in range(_unlocked_ing_count()):
		unlocked_idxs.append(i)
		if fav_list.has(String(INGREDIENTS[i]["id"])):
			fav_idxs.append(i)
	var ing_idx: int = fav_idxs[_rng.randi() % fav_idxs.size()] if (not fav_idxs.is_empty() and _rng.randf() < 0.65) else unlocked_idxs[_rng.randi() % unlocked_idxs.size()]

	# Simpler, friendlier seasoning tickets! First 3 orders want just 1 seasoning; later mostly 1-2.
	var want_sauce := false
	var want_cumin := false
	var want_chili := 0
	var spicy_bias := float(spec["spicy_bias"])
	if _orders_spawned <= 3:
		var pick := _rng.randi() % 3
		if pick == 0: want_sauce = true
		elif pick == 1: want_cumin = true
		else: want_chili = 1
	else:
		var complexity := _rng.randf()
		if complexity < 0.42:
			var pick1 := _rng.randi() % 3
			if pick1 == 0: want_sauce = true
			elif pick1 == 1: want_cumin = true
			else: want_chili = 2 if _rng.randf() < spicy_bias * 0.45 else 1
		elif complexity < 0.84:
			want_sauce = _rng.randf() < 0.72
			want_cumin = _rng.randf() < 0.72
			if not want_sauce or not want_cumin:
				want_chili = 2 if _rng.randf() < spicy_bias * 0.50 else 1
		else:
			want_sauce = true
			want_cumin = true
			want_chili = 2 if _rng.randf() < spicy_bias else 1

	var pat_max := 180.0 if _game_mode == "chill" else _rng.randf_range(58.0, 76.0)
	_customers[ci] = {
		"active": true,
		"char_id": cid,
		"ing_idx": ing_idx,
		"sauce": want_sauce,
		"cumin": want_cumin,
		"chili": want_chili,
		"patience": pat_max,
		"patience_max": pat_max,
		"enter_t": 0.0,
	}
	var rig_slot: Dictionary = _customer_rigs[ci]
	if rig_slot["root"] != null:
		(rig_slot["root"] as Node3D).visible = false
	var pooled: Dictionary = _customer_pool[cid]
	var rn: Node3D = pooled["root"]
	rig_slot["char_id"] = cid
	rig_slot["root"] = rn
	rig_slot["skeleton"] = pooled["skeleton"]
	rig_slot["bones"] = pooled["bones"]
	rig_slot["kind"] = String(pooled["kind"])
	rig_slot["happy_t"] = 0.0
	rn.visible = true
	rn.rotation = Vector3.ZERO
	rn.position = (rig_slot["base_pos"] as Vector3) + Vector3(0.0, 0.0, -0.55)


func _slot_state(cook_val: float) -> String:
	var gb := _golden_bounds()
	if cook_val < 0.36: return "raw"
	if cook_val < gb.x: return "light"
	if cook_val < gb.y: return "golden"
	return "burnt"


func _is_slot_burnt(s: Dictionary) -> bool:
	var bt := _burn_threshold()
	return float(s["cook_a"]) >= bt or float(s["cook_b"]) >= bt


func _is_slot_both_golden(s: Dictionary) -> bool:
	return _slot_state(float(s["cook_a"])) == "golden" and _slot_state(float(s["cook_b"])) == "golden"


func _press_slot_key(idx: int) -> void:
	if not _cooking or _mode_picker_open or _upgrade_open or _summary_open:
		return
	if idx < 0 or idx >= 6:
		return
	if idx >= _open_slot_count():
		_play_sfx(_wav_buzz, -8.0, 0.95)
		_show_toast("炉槽 %d 未解锁！按 U 升级「铜边六格炉」即可全开 1–6" % (idx + 1))
		return

	_focused_slot = idx
	_update_focus_ring_3d()
	var s: Dictionary = _slots[idx]
	if int(s["ing_idx"]) < 0:
		# Empty -> load selected raw ingredient!
		var vis := _build_skewer_3d(_selected_ing_idx)
		var anc: Node3D = _grill_slot_anchors[idx]
		var n: Node3D = vis["node"]
		n.position = Vector3(0, 0.14, 0)
		anc.add_child(n)
		s["ing_idx"] = _selected_ing_idx
		s["cook_a"] = 0.0
		s["cook_b"] = 0.0
		s["side_up"] = 0
		s["sauce"] = false
		s["cumin"] = false
		s["chili"] = 0
		s["flip_t"] = 0.35
		s["flip_from_y"] = 0.0
		s["flip_to_y"] = 0.0
		s["node"] = n
		s["mesh_top_mats"] = vis["top_mats"]
		s["mesh_bot_mats"] = vis["bot_mats"]
		s["cumin_nodes"] = vis["cumin_nodes"]
		s["chili_nodes"] = vis["chili_nodes"]
		s["chili_extra_nodes"] = vis["chili_extra_nodes"]
		s["last_state"] = "raw"
		_trigger_slot_burst(idx, Color(1.0, 0.94, 0.78, 0.85))
		_play_sfx(_wav_drop, -5.5, _rng.randf_range(0.95, 1.08))
		_spawn_popup(idx, "上架 %s" % String(INGREDIENTS[_selected_ing_idx]["short"]), Color(1.0, 0.92, 0.72))
	elif _is_slot_burnt(s):
		# Burnt -> scrape into discard bucket!
		var old_n: Node3D = s["node"]
		var start_p := _grill_slot_anchors[idx].global_position
		if old_n != null and is_instance_valid(old_n):
			old_n.reparent(_activities_node)
			_flying_props.append({"node": old_n, "start": start_p, "end": _bucket_world_pos, "t": 0.0, "dur": 0.38, "arc": 0.55})
		s["node"] = null
		s["ing_idx"] = -1
		s["cook_a"] = 0.0
		s["cook_b"] = 0.0
		s["sauce"] = false
		s["cumin"] = false
		s["chili"] = 0
		s["last_state"] = "empty"
		_slot_smoke_parts[idx].emitting = false
		_round_lost += 1
		_combo = 0
		_fever_active = false
		_play_sfx(_wav_trash, -5.0, _rng.randf_range(0.94, 1.06))
		_spawn_popup(idx, "已清焦入桶", Color(0.76, 0.76, 0.78))
	else:
		# Cooking -> flip A/B sides w/ 180° springy flip-hop!
		s["side_up"] = 1 - int(s["side_up"])
		s["flip_t"] = 0.0
		s["flip_from_y"] = 0.0 if int(s["side_up"]) == 1 else PI
		s["flip_to_y"] = PI if int(s["side_up"]) == 1 else TAU
		_trigger_slot_burst(idx, Color(1.0, 0.80, 0.34, 0.90))
		_play_sfx(_wav_flip, -5.0, _rng.randf_range(0.96, 1.12))
	_refresh_cook_hud()


func _cycle_ingredient(dir: int) -> void:
	if not _cooking or _mode_picker_open or _upgrade_open or _summary_open:
		return
	var cnt := _unlocked_ing_count()
	_selected_ing_idx = (_selected_ing_idx + dir + cnt) % cnt
	_update_basket_highlights()
	_refresh_cook_hud()
	_play_sfx(_wav_flip, -14.0, 1.35 if dir > 0 else 1.20)


func _apply_seasoning(kind: String) -> void:
	if not _cooking or _mode_picker_open or _upgrade_open or _summary_open:
		return
	var s: Dictionary = _slots[_focused_slot]
	if int(s["ing_idx"]) < 0:
		_show_toast("先按 %d 上一串烤肉，再调料吧！" % (_focused_slot + 1))
		_play_sfx(_wav_buzz, -10.0, 1.0)
		return
	if _is_slot_burnt(s):
		_show_toast("这串已经焦黑啦，按 %d 铲进废料桶" % (_focused_slot + 1))
		return
	_jar_anim_t[kind] = 0.28
	match kind:
		"sauce":
			s["sauce"] = true
			_trigger_slot_burst(_focused_slot, Color(0.94, 0.56, 0.14, 0.95))
			_play_sfx(_wav_sauce, -4.5, _rng.randf_range(0.95, 1.06))
			_spawn_popup(_focused_slot, "+蜜汁酱", Color(1.0, 0.78, 0.32))
		"cumin":
			s["cumin"] = true
			_trigger_slot_burst(_focused_slot, Color(0.96, 0.80, 0.24, 0.95))
			_play_sfx(_wav_spice, -5.0, _rng.randf_range(0.96, 1.08))
			_spawn_popup(_focused_slot, "+孜然", Color(0.98, 0.88, 0.42))
		"chili":
			var cur_c := int(s["chili"])
			if cur_c >= 2:
				_spawn_popup(_focused_slot, "已特辣!", Color(1.0, 0.38, 0.24))
				_play_sfx(_wav_spice, -6.5, 1.25)
			else:
				s["chili"] = cur_c + 1
				_trigger_slot_burst(_focused_slot, Color(1.0, 0.24, 0.12, 0.95))
				_play_sfx(_wav_spice, -4.5, 1.15 if cur_c == 1 else 1.0)
				_spawn_popup(_focused_slot, "+微辣" if int(s["chili"]) == 1 else "++特辣!", Color(1.0, 0.36, 0.22))
	_update_skewer_visual(s)
	_refresh_cook_hud()


func _fan_coals() -> void:
	if not _cooking or _mode_picker_open or _upgrade_open or _summary_open:
		return
	if _fan_cd > 0.0:
		return
	_fan_timer = FAN_BOOST_DUR
	_fan_cd = 0.38
	_fan_anim_t = 0.48
	_play_sfx(_wav_fan, -3.5, _rng.randf_range(0.96, 1.06))
	for i in range(_open_slot_count()):
		if int(_slots[i]["ing_idx"]) >= 0:
			_trigger_slot_burst(i, Color(1.0, 0.56, 0.14, 0.95))
	_refresh_cook_hud()


func _find_best_matching_customer(s: Dictionary) -> int:
	var ing_idx := int(s["ing_idx"])
	var best_idx := -1
	var best_score := -1
	for i in range(3):
		var c: Dictionary = _customers[i]
		if not bool(c.get("active", false)):
			continue
		if int(c["ing_idx"]) != ing_idx:
			continue
		var exact := (bool(c["sauce"]) == bool(s["sauce"]) and bool(c["cumin"]) == bool(s["cumin"]) and int(c["chili"]) == int(s["chili"]))
		var urgency := 100 - int(float(c["patience"]) / maxf(float(c["patience_max"]), 1.0) * 100.0)
		var sc := (200 if exact else 0) + urgency
		if sc > best_score:
			best_score = sc
			best_idx = i
	return best_idx


func _serve_focused_slot() -> void:
	if not _cooking or _mode_picker_open or _upgrade_open or _summary_open:
		return
	var s: Dictionary = _slots[_focused_slot]
	# Quality-of-life: if focused slot is empty, auto-pick a ready golden skewer matching a customer!
	if int(s["ing_idx"]) < 0:
		for fi in range(_open_slot_count()):
			var cand: Dictionary = _slots[fi]
			if int(cand["ing_idx"]) >= 0 and not _is_slot_burnt(cand) and _is_slot_both_golden(cand) and _find_best_matching_customer(cand) >= 0:
				_focused_slot = fi
				_update_focus_ring_3d()
				s = cand
				break
	if int(s["ing_idx"]) < 0:
		_show_toast("当前聚焦槽 %d 是空的，先按 %d 上串吧！" % [_focused_slot + 1, _focused_slot + 1])
		_play_sfx(_wav_buzz, -10.0, 1.0)
		return
	if _is_slot_burnt(s):
		_show_toast("焦黑不能上桌！按 %d 铲进废料桶清空" % (_focused_slot + 1))
		_play_sfx(_wav_buzz, -8.0, 0.86)
		return
	if float(s["cook_a"]) < 0.36 or float(s["cook_b"]) < 0.36:
		_show_toast("还没烤熟呢！记得按 %d 翻面把两面烤到金黄" % (_focused_slot + 1))
		_play_sfx(_wav_buzz, -9.0, 1.05)
		return
	var ci := _find_best_matching_customer(s)
	if ci < 0:
		_show_toast("暂无食客点【%s】，请先对照上方小票！" % String(INGREDIENTS[int(s["ing_idx"])]["name"]))
		_play_sfx(_wav_buzz, -8.5, 0.96)
		return

	var c: Dictionary = _customers[ci]
	var ing: Dictionary = INGREDIENTS[int(s["ing_idx"])]
	var base_price := int(ing["price"])
	var both_gold := _is_slot_both_golden(s)
	var season_diff := (1 if bool(c["sauce"]) != bool(s["sauce"]) else 0) + (1 if bool(c["cumin"]) != bool(s["cumin"]) else 0) + (1 if int(c["chili"]) != int(s["chili"]) else 0)
	var season_ok := (season_diff == 0)

	var was_fever := _fever_active
	var mult := 1.0
	var quality_msg := ""
	var pop_col := Color(0.98, 0.92, 0.72)

	if both_gold and season_ok:
		_combo += 1
		_max_combo = maxi(_max_combo, _combo)
		_round_perfect += 1
		mult = 1.35
		quality_msg = "金签 · 外焦里嫩！"
		pop_col = Color(1.0, 0.86, 0.24)
		if _combo >= 3:
			_fever_active = true
			var tip_mul := 1.50 if _combo == 3 else (1.75 if _combo == 4 else 2.00)
			mult *= tip_mul
			quality_msg = "金签爆单 ×%.2f!" % tip_mul
	elif both_gold and season_diff == 1:
		mult = 1.10
		quality_msg = "香喷喷 · 差一点调料"
		pop_col = Color(0.98, 0.84, 0.44)
	elif both_gold:
		_combo = 0
		_fever_active = false
		mult = 0.95
		quality_msg = "火候绝佳 · 调料偏了"
		pop_col = Color(0.98, 0.82, 0.44)
	else:
		_combo = 0
		_fever_active = false
		mult = 0.80
		quality_msg = "微熟出餐"
		pop_col = Color(0.86, 0.86, 0.76)

	var pay := maxi(8, int(round(float(base_price) * mult)))
	_coins += pay
	_round_revenue += pay
	_round_served += 1
	_save_progress_to_hub()

	# Animate skewer flying onto customer wooden tray!
	var old_n: Node3D = s["node"]
	var start_p := _grill_slot_anchors[_focused_slot].global_position
	if old_n != null and is_instance_valid(old_n):
		old_n.reparent(_activities_node)
		_flying_props.append({"node": old_n, "start": start_p, "end": _tray_world_pos[ci], "t": 0.0, "dur": 0.34, "arc": 0.48, "linger": 0.35})

	s["node"] = null
	s["ing_idx"] = -1
	s["cook_a"] = 0.0
	s["cook_b"] = 0.0
	s["sauce"] = false
	s["cumin"] = false
	s["chili"] = 0
	s["last_state"] = "empty"
	_slot_smoke_parts[_focused_slot].emitting = false
	_coin_box_t = 0.36

	# Customer joy & cycle out
	_customer_rigs[ci]["happy_t"] = 0.65
	_customers[ci]["active"] = false
	_customer_spawn_cd = minf(_customer_spawn_cd, 0.75)

	_spawn_popup(_focused_slot, "%s +%d文" % [quality_msg, pay], pop_col)
	if both_gold and season_ok:
		_play_sfx(_wav_perfect, -4.0, clampf(1.0 + float(_combo - 1) * 0.06, 1.0, 1.32))
		_play_sfx(_wav_coin, -6.5, 1.12)
		if _fever_active and not was_fever:
			_play_sfx(_wav_fever, -3.5, 1.0)
			_show_toast("巷口爆单！！连续 3 单金签，红灯高照小费 ×1.5–×2.0！")
	else:
		_play_sfx(_wav_coin, -5.0, 1.0)
	_refresh_cook_hud()


func _finish_rush_round() -> void:
	_round_active = false
	_summary_open = true
	var stars := 0
	if _round_revenue >= STAR_THRESHOLDS[2]: stars = 3
	elif _round_revenue >= STAR_THRESHOLDS[1]: stars = 2
	elif _round_revenue >= STAR_THRESHOLDS[0]: stars = 1

	var is_new := WorldHub.record_snack_round(_round_revenue, stars)
	_best_revenue = WorldHub.snack_best_revenue
	_best_stars = WorldHub.snack_best_stars
	_last_summary = {"revenue": _round_revenue, "stars": stars, "served": _round_served, "perfect": _round_perfect, "max_combo": _max_combo, "new_best": is_new}

	if stars >= 3:
		_play_sfx(_wav_fever, -3.0, 1.08)
		if bool(_upgrades["fireworks"]):
			_launch_firework(true)
	else:
		_play_sfx(_wav_perfect if stars >= 1 else _wav_chime, -4.0, 1.0)

	if _summary_title_lbl != null:
		_summary_title_lbl.text = "晚市打烊 · 结算榜单"
	if _summary_stars_lbl != null:
		var s_txt := ("★".repeat(stars)) + ("☆".repeat(3 - stars))
		var rank_txt := "烟火老字号！" if stars == 3 else ("夜市名摊" if stars == 2 else ("初露锋芒" if stars == 1 else "再接再厉"))
		_summary_stars_lbl.text = "%s   %s" % [s_txt, rank_txt]
		_summary_stars_lbl.add_theme_color_override("font_color", Color(1.0, 0.34, 0.24) if stars == 3 else Color(1.0, 0.84, 0.34))
	if _summary_body_lbl != null:
		var seal_note := "\n\n【朱红印章已盖】打开传送亭 3×2 明信片即可查看！" if stars == 3 else ("\n\n差 %d 文解锁三星朱红「烟火老字号」印章" % (STAR_THRESHOLDS[2] - _round_revenue))
		_summary_body_lbl.text = "本局营业额：%d 文%s\n历史最佳：%d 文  |  当前钱匣：%d 文\n出餐：%d 单  |  金签：%d 单  |  最高连击：%d%s" % [
			_round_revenue, "（新纪录!）" if is_new else "",
			_best_revenue, _coins, _round_served, _round_perfect, _max_combo, seal_note
		]
	if _summary_modal != null:
		_summary_modal.visible = true
	_refresh_cook_hud()


# ---------- Upgrades & Fireworks ----------

func _toggle_upgrade_panel() -> void:
	if _mode_picker_open or _summary_open:
		return
	_upgrade_open = not _upgrade_open
	if _upgrade_open:
		_rebuild_upgrade_modal()
	if _upgrade_modal != null:
		_upgrade_modal.visible = _upgrade_open
	_refresh_eat_btn()


func _buy_upgrade_by_index(idx: int) -> void:
	if idx < 0 or idx >= UPGRADE_DEFS.size():
		return
	var def: Dictionary = UPGRADE_DEFS[idx]
	var uid := String(def["id"])
	if uid == "preset_cycle":
		_apply_preset((_preset_idx + 1) % PRESETS.size())
		_play_sfx(_wav_chime, -5.0, 1.08)
		_show_toast("已切换至【%s】氛围！" % String(PRESETS[_preset_idx]["name"]))
	else:
		_upgrades[uid] = not bool(_upgrades[uid])
		_apply_upgrades_visual()
		_save_progress_to_hub()
		var on := bool(_upgrades[uid])
		_play_sfx(_wav_fever if (uid == "fireworks" and on) else _wav_chime, -4.0, 1.12 if on else 0.88)
		if uid == "fireworks" and on:
			_show_toast("河岸大烟花炮筒已架好！随时按 G 燃放倒映水面的彩色烟花！")
			_launch_firework(true)
		else:
			_show_toast("【%s】已%s！" % [String(def["name"]), "开启点亮" if on else "收起"])
	_rebuild_upgrade_modal()
	_refresh_roam_status()


func _launch_firework(free_celebration := false) -> void:
	if not bool(_upgrades["fireworks"]) and not free_celebration:
		_show_toast("先按 U 开启「河岸大烟花炮筒」（免费开关）即可燃放！")
		_play_sfx(_wav_buzz, -9.0, 1.0)
		return
	if _firework_cd > 0.0 and not free_celebration:
		return
	_firework_cd = 0.65
	var burst_x := _rng.randf_range(3.6, 7.6)
	var burst_z := _rng.randf_range(-9.5, -3.0)
	var burst_y := _rng.randf_range(4.2, 6.2)
	var palette := [
		Color(1.0, 0.36, 0.32),
		Color(1.0, 0.84, 0.28),
		Color(0.32, 0.92, 0.98),
		Color(1.0, 0.48, 0.84),
		Color(0.48, 1.0, 0.56),
	]
	var col: Color = palette[_rng.randi() % palette.size()]
	var shell := _add_sphere(_activities_node, 0.14, 0.28, Vector3(burst_x, 0.6, burst_z), _solid_mat(col, 0.2, 0.0, col, 4.2))
	_firework_shells.append({
		"node": shell,
		"pos": Vector3(burst_x, 0.6, burst_z),
		"target_y": burst_y,
		"vy": _rng.randf_range(7.2, 9.0),
		"col": col,
	})
	_play_sfx(_wav_fw_launch, -5.0, _rng.randf_range(0.95, 1.12))
	if _cooking:
		for c in _customers:
			if bool(c.get("active", false)):
				c["patience"] = minf(float(c["patience_max"]), float(c["patience"]) + float(c["patience_max"]) * 0.10)
	_show_toast("烟花升空！彩光倒映枕河水面（食客耐心微涨）" if _cooking else "烟花绽放夜空！")


func _explode_firework(origin: Vector3, col: Color) -> void:
	_play_sfx(_wav_fw_burst, -3.5, _rng.randf_range(0.92, 1.08))
	var light := _add_point_light(_activities_node, origin, col, 14.0, 26.0, false)
	var count := 22
	var sparks: Array[Dictionary] = []
	for i in range(count):
		var theta := _rng.randf_range(0.0, TAU)
		var phi := _rng.randf_range(-PI * 0.45, PI * 0.45)
		var spd := _rng.randf_range(2.2, 4.6)
		var dir := Vector3(cos(phi) * cos(theta), sin(phi), cos(phi) * sin(theta))
		var sc := col.lerp(Color(1.0, 0.96, 0.80), _rng.randf_range(0.0, 0.38))
		var sp := _add_sphere(_activities_node, 0.11, 0.22, origin, _solid_mat(sc, 0.2, 0.0, sc, 4.8))
		sparks.append({"node": sp, "vel": dir * spd, "pos": origin})
	_firework_sparks.append({"light": light, "sparks": sparks, "t": 0.0, "dur": 1.65})


# ---------- Per-Frame Updates ----------

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _canal_mat != null:
		_canal_mat.uv1_offset.y = t * 0.035

	_sync_lantern_intensity(t)

	for sl in _sway_lanterns:
		(sl["node"] as Node3D).rotation.z = sin(t * 1.45 + float(sl["phase"])) * 0.08
	for sb in _sway_banners:
		(sb["node"] as Node3D).rotation.x = sin(t * 1.85 + float(sb["phase"])) * 0.12
	for b in _boats:
		var bn: Node3D = b["node"]
		bn.position.y = float(b["base_y"]) + sin(t * 1.05 + float(b["phase"])) * 0.055
		bn.rotation.z = sin(t * 0.85 + float(b["phase"])) * 0.032
	for v in _vendors:
		(v["arm"] as Node3D).rotation.x = sin(t * 2.8 + float(v["phase"])) * 0.24
	for vis in _visitors:
		var z: float = float(vis["z"]) + float(vis["spd"]) * float(vis["dir"]) * delta
		if z > float(vis["z1"]): z = float(vis["z1"]); vis["dir"] = -1.0
		elif z < float(vis["z0"]): z = float(vis["z0"]); vis["dir"] = 1.0
		vis["z"] = z
		var wn: Node3D = vis["node"]
		wn.position = Vector3(float(vis["x"]), absf(sin(t * 5.2 + float(vis["phase"]))) * 0.03, z)
		wn.rotation.y = 0.0 if float(vis["dir"]) > 0.0 else PI

	for rl in _river_lanterns:
		var rn: Node3D = rl["node"]
		rn.position.z -= float(rl["speed"]) * delta
		rn.position.x += sin(t * 0.9 + float(rl["phase"])) * 0.08 * delta
		rn.position.y = WATER_Y + 0.08 + sin(t * 1.6 + float(rl["phase"])) * 0.03
		if rn.position.z < -17.5:
			rn.position.z = 16.5

	_update_stall_props_anim(delta, t)
	_update_flying_props(delta)
	_update_fireworks(delta)
	_update_popups(delta)
	if _firework_cd > 0.0:
		_firework_cd = maxf(0.0, _firework_cd - delta)

	if _billiards_active:
		pass
	elif _cooking:
		_step_cooking(delta, t)
	else:
		var input_dir := Vector3.ZERO
		var want_run := false
		var want_jump := false
		if not _mode_picker_open and not _upgrade_open and not WorldHub.is_menu_open():
			var fwd := Vector3(-sin(_cam_yaw), 0.0, -cos(_cam_yaw))
			var rgt := Vector3(cos(_cam_yaw), 0.0, -sin(_cam_yaw))
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_dir += fwd
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_dir -= fwd
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_dir += rgt
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_dir -= rgt
			want_run = Input.is_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_SHIFT)
			want_jump = Input.is_key_pressed(KEY_SPACE)
		_walker.step_locomotion(delta, input_dir, want_run, want_jump, Callable(self, "_get_ground_y"), Callable(self, "_resolve_xz"), Callable(self, "_get_surface"))
		_update_prompt()

	if not _billiards_active:
		_update_camera(delta)
	if _cooking and not _billiards_active:
		_update_customer_bubbles()

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func _update_stall_props_anim(delta: float, t: float) -> void:
	# Ember glow breathes brightly on fan boost or fever (rich orange-red, never blown white!)
	if _ember_mat != null and _ember_light != null:
		var base_e := 2.6
		if _fan_timer > 0.0:
			base_e = 4.2
		elif _fever_active:
			base_e = 3.5
		var flick := sin(t * 9.5) * 0.32 + sin(t * 17.0) * 0.16
		_ember_mat.emission_energy_multiplier = base_e + flick
		_ember_light.light_energy = (base_e * 0.72) + flick * 0.25
	if _coal_sparks != null:
		_coal_sparks.speed_scale = 2.4 if _fan_timer > 0.0 else (1.5 if _fever_active else 0.85)
		_coal_sparks.amount_ratio = 0.90 if (_fan_timer > 0.0 or _fever_active) else 0.30
	if _fan_pivot != null:
		if _fan_anim_t > 0.0:
			_fan_anim_t = maxf(0.0, _fan_anim_t - delta)
			var u := 1.0 - (_fan_anim_t / 0.48)
			_fan_pivot.position = Vector3(lerpf(1.64, 0.25, sin(u * PI)), 1.24 + sin(u * PI) * 0.14, -0.02 + sin(u * PI) * 0.35)
			_fan_pivot.rotation_degrees = Vector3(sin(u * TAU * 2.5) * 28.0, 20.0, sin(u * TAU * 2.5) * 32.0)
		else:
			_fan_pivot.position = Vector3(1.64, 1.10, -0.14)
			_fan_pivot.rotation_degrees = Vector3.ZERO
	if _coin_box_pivot != null:
		if _coin_box_t > 0.0:
			_coin_box_t = maxf(0.0, _coin_box_t - delta)
			var u := _coin_box_t / 0.36
			_coin_box_pivot.position.y = 1.08 + absf(sin(u * TAU * 1.5)) * 0.08
			_coin_box_pivot.rotation.z = sin(u * TAU * 3.0) * 0.14
		else:
			_coin_box_pivot.position.y = 1.08
			_coin_box_pivot.rotation.z = 0.0
	for jk in ["sauce", "cumin", "chili"]:
		var jt := float(_jar_anim_t[jk])
		if jt > 0.0:
			jt = maxf(0.0, jt - delta)
			_jar_anim_t[jk] = jt
			var piv: Node3D = _jar_pivots.get(jk)
			if piv != null:
				var u := jt / 0.28
				piv.position.y = 1.05 + sin(u * PI) * 0.16
				piv.rotation.z = sin(u * PI) * 0.28
		else:
			var piv2: Node3D = _jar_pivots.get(jk)
			if piv2 != null:
				piv2.position.y = 1.05
				piv2.rotation.z = 0.0
	if _focus_ring_3d != null and _focus_ring_3d.visible and _focus_ring_mat != null:
		var s: Dictionary = _slots[_focused_slot]
		if int(s["ing_idx"]) >= 0 and _is_slot_both_golden(s):
			_focus_ring_mat.albedo_color = Color(1.0, 0.88, 0.24, 0.95)
			_focus_ring_mat.emission = Color(1.0, 0.78, 0.14)
			_focus_ring_mat.emission_energy_multiplier = 2.0 + sin(t * 8.0) * 0.5
		else:
			_focus_ring_mat.albedo_color = Color(1.0, 0.82, 0.34, 0.90)
			_focus_ring_mat.emission = Color(1.0, 0.72, 0.24)
			_focus_ring_mat.emission_energy_multiplier = 1.35 + sin(t * 4.5) * 0.3


func _step_cooking(delta: float, t: float) -> void:
	var paused := (_upgrade_open or _summary_open or _mode_picker_open or WorldHub.is_menu_open())
	if _fan_cd > 0.0:
		_fan_cd = maxf(0.0, _fan_cd - delta)
	if not paused and _round_active:
		if _fan_timer > 0.0:
			_fan_timer = maxf(0.0, _fan_timer - delta)
		if _game_mode == "rush":
			_round_time_left = maxf(0.0, _round_time_left - delta)
			if _round_time_left <= 0.0:
				_finish_rush_round()
				return

		var active_cooking := 0
		var mode_cook_mul := 0.76 if _game_mode == "chill" else 1.00
		var fan_mul := FAN_BOOST_MULT if _fan_timer > 0.0 else 1.00
		var st_mul := _stove_speed_mult()
		for i in range(_open_slot_count()):
			var s: Dictionary = _slots[i]
			var ing_idx := int(s["ing_idx"])
			if ing_idx < 0:
				continue
			active_cooking += 1
			var spd := float(INGREDIENTS[ing_idx]["spd"]) * BASE_COOK_RATE * fan_mul * st_mul * mode_cook_mul
			# Active face facing DOWN against the charcoal cooks!
			if int(s["side_up"]) == 0:
				s["cook_b"] = minf(1.0, float(s["cook_b"]) + spd * delta)
			else:
				s["cook_a"] = minf(1.0, float(s["cook_a"]) + spd * delta)
			# Subtle radiant warmth also gently warms the top face slightly (10%)
			if int(s["side_up"]) == 0:
				s["cook_a"] = minf(1.0, float(s["cook_a"]) + spd * 0.08 * delta)
			else:
				s["cook_b"] = minf(1.0, float(s["cook_b"]) + spd * 0.08 * delta)

			_update_skewer_visual(s)
			_update_slot_smoke(i, s)

			# Animate 180° springy flip-hop!
			var n: Node3D = s["node"]
			if n != null and is_instance_valid(n):
				var ft := float(s["flip_t"])
				if ft < 0.30:
					ft = minf(0.30, ft + delta)
					s["flip_t"] = ft
					var u := ft / 0.30
					var ease_u := 1.0 - pow(1.0 - u, 3.0)
					var overshoot := sin(u * PI) * 0.14 if u > 0.7 else 0.0
					n.position.y = sin(u * PI) * 0.16
					n.rotation.z = lerpf(float(s["flip_from_y"]), float(s["flip_to_y"]), ease_u) + overshoot
				else:
					n.position.y = 0.0
					n.rotation.z = 0.0 if int(s["side_up"]) == 0 else PI

		# Sizzle loop volume/pitch reflects live grill heat & fever!
		if _sizzle_bed_player != null:
			if _sfx_on and active_cooking > 0:
				if not _sizzle_bed_player.playing:
					_sizzle_bed_player.play()
				var target_db := -20.0 + minf(float(active_cooking) * 1.4, 7.0) + (3.5 if _fan_timer > 0.0 else 0.0) + (2.5 if _fever_active else 0.0)
				_sizzle_bed_player.volume_db = lerpf(_sizzle_bed_player.volume_db, target_db, delta * 8.0)
				_sizzle_bed_player.pitch_scale = 1.18 if (_fan_timer > 0.0 or _fever_active) else 0.98
			elif _sizzle_bed_player.playing:
				_sizzle_bed_player.stop()

		# Customer queue spawn & patience ticking (supports both rigged girls & static PBR NPCs!)
		var active_custs := 0
		for ci in range(3):
			var c: Dictionary = _customers[ci]
			var rig: Dictionary = _customer_rigs[ci]
			var rn: Node3D = rig["root"]
			if rn == null:
				continue
			var is_rigged := (String(rig["kind"]) == "char")
			if float(rig["happy_t"]) > 0.0:
				rig["happy_t"] = maxf(0.0, float(rig["happy_t"]) - delta)
				var ht := float(rig["happy_t"])
				rn.position = (rig["base_pos"] as Vector3) + Vector3(0.0, absf(sin(ht * 16.0)) * 0.16, 0.0)
				if is_rigged:
					LanternWalker.apply_customer_pose(rig["skeleton"], rig["bones"], t, float(ci) * 1.8, true, true)
				else:
					rn.rotation = Vector3(0.0, sin(ht * 10.0) * 0.18, sin(ht * 14.0) * 0.08)
				if ht <= 0.0:
					rn.visible = false
					rn.rotation = Vector3.ZERO
					rig["char_id"] = ""
					rig["root"] = null
			elif bool(c.get("active", false)):
				active_custs += 1
				var et := minf(1.0, float(c["enter_t"]) + delta * 3.0)
				c["enter_t"] = et
				var low_pat := float(c["patience"]) / float(c["patience_max"]) < 0.25
				var idle_bob := absf(sin(t * 2.2 + float(ci) * 1.4)) * 0.018
				rn.position = (rig["base_pos"] as Vector3) + Vector3(0.0, idle_bob, lerpf(-0.55, 0.0, et))
				if is_rigged:
					LanternWalker.apply_customer_pose(rig["skeleton"], rig["bones"], t, float(ci) * 1.8, false, low_pat)
				else:
					rn.rotation = Vector3(0.0, sin(t * 0.9 + float(ci) * 1.6) * 0.07, sin(t * 6.5) * (0.045 if low_pat else 0.010))
				c["patience"] = float(c["patience"]) - delta
				if float(c["patience"]) <= 0.0:
					c["active"] = false
					rn.visible = false
					rn.rotation = Vector3.ZERO
					rig["char_id"] = ""
					rig["root"] = null
					_combo = 0
					_fever_active = false
					_round_lost += 1
					_show_toast("%s 等太久走掉啦！" % String(CUSTOMER_NAMES[String(c["char_id"])]))
					_play_sfx(_wav_buzz, -7.5, 0.85)
		if active_custs < 3:
			_customer_spawn_cd -= delta
			if _customer_spawn_cd <= 0.0:
				for ci in range(3):
					if not bool(_customers[ci].get("active", false)) and float(_customer_rigs[ci]["happy_t"]) <= 0.0:
						_spawn_customer_in_slot(ci)
						break
				_customer_spawn_cd = _rng.randf_range(1.6, 2.8) if _game_mode == "rush" else 2.2

	_refresh_cook_hud()


func _update_skewer_visual(s: Dictionary) -> void:
	var ing_idx := int(s["ing_idx"])
	if ing_idx < 0:
		return
	var ing: Dictionary = INGREDIENTS[ing_idx]
	var raw_c: Color = ing["raw_col"]
	var gold_c: Color = ing["gold_col"]
	var gb := _golden_bounds()

	var color_for_cook := func(cv: float) -> Color:
		if cv < 0.36:
			return raw_c.lerp(raw_c.lightened(0.08), cv / 0.36)
		if cv < gb.x:
			return raw_c.lerp(gold_c, (cv - 0.36) / maxf(gb.x - 0.36, 0.01))
		if cv < gb.y:
			return gold_c.lerp(gold_c.darkened(0.18), (cv - gb.x) / maxf(gb.y - gb.x, 0.01))
		return gold_c.darkened(0.25).lerp(Color(0.08, 0.06, 0.05), clampf((cv - gb.y) / 0.12, 0.0, 1.0))

	var top_val := float(s["cook_a"])
	var bot_val := float(s["cook_b"])
	var glazed := bool(s["sauce"])
	for tm in (s["mesh_top_mats"] as Array):
		var m := tm as StandardMaterial3D
		var c := color_for_cook.call(top_val) as Color
		if glazed and top_val < gb.y:
			c = c.lerp(Color(0.66, 0.24, 0.04), 0.34)
		m.albedo_color = c
		m.roughness = 0.16 if glazed else (0.36 if top_val >= gb.x and top_val < gb.y else 0.62)
	for bm in (s["mesh_bot_mats"] as Array):
		var m2 := bm as StandardMaterial3D
		var c2 := color_for_cook.call(bot_val) as Color
		if glazed and bot_val < gb.y:
			c2 = c2.lerp(Color(0.66, 0.24, 0.04), 0.34)
		m2.albedo_color = c2
		m2.roughness = 0.16 if glazed else (0.36 if bot_val >= gb.x and bot_val < gb.y else 0.62)

	for cn in (s["cumin_nodes"] as Array):
		(cn as Node3D).visible = bool(s["cumin"])
	for rn in (s["chili_nodes"] as Array):
		(rn as Node3D).visible = int(s["chili"]) >= 1
	for exn in (s["chili_extra_nodes"] as Array):
		(exn as Node3D).visible = int(s["chili"]) >= 2


func _update_slot_smoke(idx: int, s: Dictionary) -> void:
	var sp := _slot_smoke_parts[idx]
	var max_v := maxf(float(s["cook_a"]), float(s["cook_b"]))
	var st := _slot_state(max_v)
	var m := _slot_smoke_mats[idx]
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	if st == "burnt":
		sp.emitting = true
		grad.colors = PackedColorArray([Color(0.08, 0.07, 0.07, 0.44), Color(0.08, 0.07, 0.07, 0.0)])
	elif _is_slot_both_golden(s):
		sp.emitting = true
		grad.colors = PackedColorArray([Color(1.0, 0.92, 0.68, 0.20), Color(1.0, 0.88, 0.60, 0.0)])
	elif max_v >= 0.36:
		sp.emitting = true
		grad.colors = PackedColorArray([Color(0.95, 0.96, 1.0, 0.12), Color(0.95, 0.96, 1.0, 0.0)])
	else:
		sp.emitting = false
		return
	var gt := m.albedo_texture as GradientTexture2D
	if gt != null:
		gt.gradient = grad


func _trigger_slot_burst(idx: int, col: Color) -> void:
	var p := _slot_burst_parts[idx]
	var qm := p.draw_pass_1 as QuadMesh
	var m := qm.material as StandardMaterial3D
	var gt := m.albedo_texture as GradientTexture2D
	if gt != null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 1.0])
		g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, 0.0)])
		gt.gradient = g
	p.restart()
	p.emitting = true


func _update_focus_ring_3d() -> void:
	if _focus_ring_3d != null:
		_focus_ring_3d.position = Vector3(SLOT_LOCAL_X[_focused_slot], 1.21, 0.06)


func _update_basket_highlights() -> void:
	var active_id := String(INGREDIENTS[_selected_ing_idx]["id"])
	for k in _basket_highlights.keys():
		(_basket_highlights[k] as MeshInstance3D).visible = (k == active_id)


func _update_flying_props(delta: float) -> void:
	for i in range(_flying_props.size() - 1, -1, -1):
		var fp: Dictionary = _flying_props[i]
		fp["t"] = float(fp["t"]) + delta
		var dur := float(fp["dur"])
		var linger := float(fp.get("linger", 0.0))
		var u := clampf(float(fp["t"]) / dur, 0.0, 1.0)
		var n: Node3D = fp["node"]
		if not is_instance_valid(n):
			_flying_props.remove_at(i)
			continue
		if u < 1.0:
			var p3: Vector3 = (fp["start"] as Vector3).lerp(fp["end"] as Vector3, u)
			p3.y += sin(u * PI) * float(fp["arc"])
			n.global_position = p3
			n.rotation.x += delta * 10.0
		elif float(fp["t"]) >= dur + linger:
			n.queue_free()
			_flying_props.remove_at(i)


func _update_fireworks(delta: float) -> void:
	for i in range(_firework_shells.size() - 1, -1, -1):
		var sh: Dictionary = _firework_shells[i]
		var pos: Vector3 = sh["pos"]
		pos.y += float(sh["vy"]) * delta
		sh["vy"] = float(sh["vy"]) - 3.6 * delta
		sh["pos"] = pos
		var n: Node3D = sh["node"]
		n.position = pos
		if pos.y >= float(sh["target_y"]) or float(sh["vy"]) <= 0.5:
			var col: Color = sh["col"]
			n.queue_free()
			_firework_shells.remove_at(i)
			_explode_firework(pos, col)
	for i in range(_firework_sparks.size() - 1, -1, -1):
		var fw: Dictionary = _firework_sparks[i]
		fw["t"] = float(fw["t"]) + delta
		var u := float(fw["t"]) / float(fw["dur"])
		var light: OmniLight3D = fw["light"]
		if is_instance_valid(light):
			light.light_energy = maxf(0.0, 14.0 * (1.0 - u))
		for sp in (fw["sparks"] as Array):
			var sd: Dictionary = sp
			var sn: Node3D = sd["node"]
			var v: Vector3 = sd["vel"]
			v.y -= 2.8 * delta
			v *= (1.0 - delta * 1.1)
			sd["vel"] = v
			var p: Vector3 = sd["pos"] + v * delta
			sd["pos"] = p
			if is_instance_valid(sn):
				sn.position = p
				sn.scale = Vector3.ONE * maxf(0.05, 1.0 - u * 0.92)
		if u >= 1.0:
			if is_instance_valid(light):
				light.queue_free()
			for sp in (fw["sparks"] as Array):
				var sn2: Node3D = sp["node"]
				if is_instance_valid(sn2):
					sn2.queue_free()
			_firework_sparks.remove_at(i)


func _spawn_popup(slot_idx: int, txt: String, col: Color) -> void:
	if _popup_layer == null or _cam == null:
		return
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.96))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var wp := _grill_slot_anchors[clampi(slot_idx, 0, 5)].global_position + Vector3(0.0, 0.22, 0.0)
	var sp := _cam.unproject_position(wp)
	var row_shift := float((slot_idx % 2) * 28)
	lbl.position = Vector2(sp.x - 85.0, sp.y - 24.0 - row_shift)
	lbl.size = Vector2(170.0, 30.0)
	_popup_layer.add_child(lbl)
	_popups.append({"node": lbl, "t": 0.0, "dur": 0.95})


func _update_popups(delta: float) -> void:
	for i in range(_popups.size() - 1, -1, -1):
		var pp: Dictionary = _popups[i]
		pp["t"] = float(pp["t"]) + delta
		var u := float(pp["t"]) / float(pp["dur"])
		var lbl := pp["node"] as Label
		lbl.position.y -= 42.0 * delta
		lbl.modulate.a = clampf(1.0 - maxf(0.0, u - 0.55) / 0.45, 0.0, 1.0)
		if u >= 1.0:
			lbl.queue_free()
			_popups.remove_at(i)


# ---------- Free-Roam Prompts & Interactions ----------

func _update_prompt() -> void:
	_active_prompt = {}
	var best_d := 999.0
	for it in _interactables:
		var d := _walker.world_pos.distance_to(it["pos"])
		if d < float(it["radius"]) and d < best_d:
			best_d = d
			_active_prompt = it
	if _prompt_btn != null:
		_prompt_btn.visible = (not _active_prompt.is_empty()) and (not _cooking) and (not _mode_picker_open) and (not _upgrade_open) and (not WorldHub.is_menu_open())
		if _prompt_btn.visible:
			_prompt_btn.text = "E · " + String(_active_prompt["label"])


func _trigger_interact() -> void:
	if WorldHub.is_menu_open() or _upgrade_open or _mode_picker_open:
		return
	if _active_prompt.is_empty():
		return
	match String(_active_prompt.get("type", "")):
		"billiards":
			enter_billiards_mode()
		"bbq_shop":
			_interact_bbq_shop()
		"tea_shop":
			_interact_tea_shop()
		"noodle_shop":
			_interact_noodle_shop()
		"dessert_shop":
			_interact_dessert_shop()
		"bbq_stall":
			pass # 旧烤串玩法已安全解耦停用
		"river_lantern":
			_release_river_lantern()
		"portal":
			WorldHub.open_selector("snackstreet", _walker.active_id, _sfx_on, _bgm_on)


func _release_river_lantern() -> void:
	if _river_lanterns.size() >= 12:
		var old: Dictionary = _river_lanterns.pop_front()
		(old["node"] as Node3D).queue_free()
	var ln := Node3D.new()
	ln.position = Vector3(_rng.randf_range(3.3, 4.5), WATER_Y + 0.08, _rng.randf_range(4.1, 6.2))
	_activities_node.add_child(ln)
	_add_cyl(ln, 0.20, 0.14, 0.06, Vector3.ZERO, _solid_mat(Color(0.32, 0.56, 0.36), 0.65), 10, false)
	_add_cyl(ln, 0.13, 0.09, 0.15, Vector3(0, 0.10, 0), _lantern_glow_mat_lotus, 8, false)
	_add_point_light(ln, Vector3(0, 0.26, 0), Color(1.0, 0.58, 0.66), 1.3, 4.2, false)
	_river_lanterns.append({"node": ln, "speed": _rng.randf_range(0.32, 0.52), "phase": _rng.randf_range(0, TAU)})
	_play_sfx(_wav_chime, -5.5, 1.15)
	var wishes := ["愿灯火可亲，万事顺遂", "愿炭火不熄，烟火常伴", "愿所求皆所愿，所行化坦途", "愿平安喜乐，夜夜好眠"]
	_show_toast("莲花河灯入水 · %s（共 %d 盏）" % [String(wishes[_rng.randi() % wishes.size()]), _river_lanterns.size()])


# ---------- Input ----------

func _unhandled_input(event: InputEvent) -> void:
	if WorldHub.is_menu_open():
		return
	if _billiards_active:
		if event is InputEventKey and event.pressed and not event.echo:
			var bkc := (event as InputEventKey).keycode
			if bkc == KEY_F11:
				_toggle_fullscreen()
				get_viewport().set_input_as_handled()
			elif bkc == KEY_M:
				_toggle_sfx()
				get_viewport().set_input_as_handled()
			elif bkc == KEY_B:
				_toggle_bgm()
				get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if _cooking:
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and not _mode_picker_open and not _upgrade_open and not _summary_open:
				_handle_grill_click_3d(mb.position)
				return
		else:
			if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
				_dragging = mb.pressed
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_cam_dist = clampf(_cam_dist - 0.35, 2.0, 7.5)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_cam_dist = clampf(_cam_dist + 0.35, 2.0, 7.5)
	elif event is InputEventMouseMotion and _dragging and not _cooking:
		var mm := event as InputEventMouseMotion
		_cam_yaw -= mm.relative.x * 0.006
		_cam_pitch = clampf(_cam_pitch + mm.relative.y * 0.005, -0.35, 0.65)
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if _handle_key_pressed(kc):
			get_viewport().set_input_as_handled()


func _select_ingredient(idx: int) -> void:
	if not _cooking or _mode_picker_open or _upgrade_open or _summary_open:
		return
	if idx < 0 or idx >= _unlocked_ing_count():
		_play_sfx(_wav_buzz, -10.0, 0.95)
		_show_toast("升级炭炉（点右下「升级」或按 U）即可解锁！")
		return
	_selected_ing_idx = idx
	_update_basket_highlights()
	_refresh_cook_hud()
	_play_sfx(_wav_flip, -14.0, 1.30)


func _on_customer_bubble_clicked(ci: int) -> void:
	if not _cooking or _mode_picker_open or _upgrade_open or _summary_open:
		return
	if ci < 0 or ci >= 3:
		return
	var c: Dictionary = _customers[ci]
	if not bool(c.get("active", false)):
		return
	var want_ing := int(c["ing_idx"])
	# Try serving focused slot if matching & cooked, else any golden/cooked matching slot!
	var pick_slot := -1
	var fs: Dictionary = _slots[_focused_slot]
	if int(fs["ing_idx"]) == want_ing and not _is_slot_burnt(fs) and float(fs["cook_a"]) >= 0.36 and float(fs["cook_b"]) >= 0.36:
		pick_slot = _focused_slot
	else:
		for si in range(_open_slot_count()):
			var cand: Dictionary = _slots[si]
			if int(cand["ing_idx"]) == want_ing and not _is_slot_burnt(cand) and _is_slot_both_golden(cand):
				pick_slot = si
				break
		if pick_slot < 0:
			for si2 in range(_open_slot_count()):
				var cand2: Dictionary = _slots[si2]
				if int(cand2["ing_idx"]) == want_ing and not _is_slot_burnt(cand2) and float(cand2["cook_a"]) >= 0.36 and float(cand2["cook_b"]) >= 0.36:
					pick_slot = si2
					break
	if pick_slot >= 0:
		_focused_slot = pick_slot
		_update_focus_ring_3d()
		_serve_focused_slot()
		return
	# Otherwise auto-select that customer's requested raw ingredient for effortless mouse play!
	_selected_ing_idx = want_ing
	_update_basket_highlights()
	_refresh_cook_hud()
	_play_sfx(_wav_flip, -12.0, 1.25)
	_show_toast("已选中【%s】· 点任意空炉槽（或按 1–6）上架烤制！" % String(INGREDIENTS[want_ing]["name"]))


func _handle_grill_click_3d(screen_pos: Vector2) -> void:
	if _cam == null:
		return
	var ro := _cam.project_ray_origin(screen_pos)
	var rd := _cam.project_ray_normal(screen_pos)
	if absf(rd.y) < 0.001:
		return
	# Intersect horizontal grill grate plane (y = 1.26)
	var t_hit := (1.26 - ro.y) / rd.y
	if t_hit <= 0.0:
		return
	var hit := ro + rd * t_hit
	var local_x := hit.x - STALL_CENTER.x
	var local_z := hit.z - (STALL_CENTER.z + 0.06)
	if absf(local_z) <= 0.42 and local_x >= -1.28 and local_x <= 1.28:
		var slot_idx := clampi(int(floor((local_x + 1.26) / 0.42)), 0, 5)
		_press_slot_key(slot_idx)
		return
	# Check clicking the customer figures directly!
	var t_cust := (1.15 - ro.y) / rd.y
	if t_cust > 0.0:
		var hit_c := ro + rd * t_cust
		if absf(hit_c.z - CUSTOMER_Z) < 0.55:
			for ci in range(3):
				var cx: float = STALL_CENTER.x + CUSTOMER_LOCAL_X[ci]
				if absf(hit_c.x - cx) < 0.48:
					_on_customer_bubble_clicked(ci)
					return


func _handle_key_pressed(kc: int) -> bool:
	# Global audio & fullscreen toggles always work!
	if kc == KEY_F11:
		_toggle_fullscreen()
		return true
	if kc == KEY_M:
		_toggle_sfx()
		return true
	if kc == KEY_B:
		_toggle_bgm()
		return true

	# Modal routing first
	if _mode_picker_open:
		if kc == KEY_ESCAPE: _close_mode_picker(); return true
		if kc == KEY_1 or kc == KEY_ENTER: enter_stall_mode("rush"); return true
		if kc == KEY_2: enter_stall_mode("chill"); return true
		return true

	if _summary_open:
		if kc == KEY_ESCAPE: exit_stall_mode(); return true
		if kc == KEY_1 or kc == KEY_ENTER: enter_stall_mode("rush"); return true
		if kc == KEY_2: enter_stall_mode("chill"); return true
		if kc == KEY_U: _summary_open = false; _summary_modal.visible = false; _toggle_upgrade_panel(); return true
		return true

	if _upgrade_open:
		if kc == KEY_ESCAPE or kc == KEY_U: _toggle_upgrade_panel(); return true
		if kc >= KEY_1 and kc <= KEY_5: _buy_upgrade_by_index(kc - KEY_1); return true
		return true

	if kc == KEY_U:
		_toggle_upgrade_panel()
		return true
	if kc == KEY_G:
		_launch_firework(false)
		return true

	if _cooking:
		if kc == KEY_ESCAPE: exit_stall_mode(); return true
		if kc >= KEY_1 and kc <= KEY_6: _press_slot_key(kc - KEY_1); return true
		if kc == KEY_A or kc == KEY_LEFT: _cycle_ingredient(-1); return true
		if kc == KEY_D or kc == KEY_RIGHT: _cycle_ingredient(1); return true
		if kc == KEY_Z: _apply_seasoning("sauce"); return true
		if kc == KEY_X: _apply_seasoning("cumin"); return true
		if kc == KEY_C: _apply_seasoning("chili"); return true
		if kc == KEY_SPACE: _fan_coals(); return true
		if kc == KEY_F or kc == KEY_ENTER: _serve_focused_slot(); return true
		return false

	# Free-roam controls
	match kc:
		KEY_E: _trigger_interact(); return true
		KEY_F: _trigger_eat_snack(); return true
		KEY_R: _toggle_run_mode(); return true
		KEY_1: _apply_preset(0); return true
		KEY_2: _apply_preset(1); return true
		KEY_3: _apply_preset(2); return true
		KEY_TAB: _walker.cycle_character(); return true
		KEY_V: _toggle_first_person(); return true
		KEY_H:
			if _hud_root != null: _hud_root.visible = not _hud_root.visible
			return true
	return false


func _toggle_run_mode() -> void:
	if _walker == null:
		return
	var r := _walker.toggle_run_latch()
	_refresh_roam_status()
	_show_toast("已切换为【奔跑】模式（再按 R 切回慢走）" if r else "已切换为【慢走】模式（按住 Shift 或按 R 可奔跑）")


func _trigger_eat_snack() -> void:
	if _walker == null or not _walker.has_item():
		return
	if _walker.trigger_eat():
		_refresh_eat_btn()


func _on_walker_item_consumed(bites_left: int, _max_bites: int, finished: bool, kind: String) -> void:
	var verb := "喝" if kind == "cup" else "吃"
	if finished:
		_show_toast("全部%s完啦！满意地擦擦嘴，烟火气暖到心底～" % verb)
	else:
		_show_toast("真香！再%s一口（%s 还剩 %d 口 · 按 F 继续%s）" % [verb, _walker.get_item_name(), bites_left, verb])
	_refresh_eat_btn()


func _refresh_eat_btn() -> void:
	if _btn_eat == null or _walker == null:
		return
	var show_eat := _walker.has_item() and (not _billiards_active) and (not _cooking) and (not _upgrade_open) and (not WorldHub.is_menu_open())
	_btn_eat.visible = show_eat
	if show_eat:
		var verb := "喝一口" if _walker.get_item_kind() == "cup" else "吃一口"
		_btn_eat.text = "F · %s【%s】 (%d/4)" % [verb, _walker.get_item_name(), _walker.get_bites_left()]


func _toggle_first_person() -> void:
	_first_person = not _first_person
	_walker.set_first_person(_first_person)
	_refresh_roam_status()


func _toggle_sfx() -> void:
	_sfx_on = not _sfx_on
	_walker.set_sfx_enabled(_sfx_on)
	if _canal_player != null:
		if _sfx_on: _canal_player.play()
		else: _canal_player.stop()
	if not _sfx_on and _sizzle_bed_player != null:
		_sizzle_bed_player.stop()
	if _billiards != null:
		_billiards.set_sfx_enabled(_sfx_on)
	_refresh_roam_status()
	_refresh_cook_hud()


func _toggle_bgm() -> void:
	_bgm_on = not _bgm_on
	if _bgm_player != null:
		if _bgm_on:
			_bgm_player.play()
			_show_toast("已开启江南五声古筝轻音乐")
		else:
			_bgm_player.stop()
			_show_toast("已静音背景音乐")
	_refresh_roam_status()


# ---------- UI Construction ----------

func _make_style(bg: Color, border := Color(0.86, 0.70, 0.42, 0.56), radius := 10, bw := 1, px := 12, py := 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = px
	sb.content_margin_right = px
	sb.content_margin_top = py
	sb.content_margin_bottom = py
	return sb


func _make_btn(text: String, cb: Callable, font_sz := 13) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
	b.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.11, 0.10, 0.88)))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.32, 0.20, 0.14, 0.96), Color(0.98, 0.80, 0.44, 0.95)))
	b.pressed.connect(cb)
	return b


func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_hud_root)

	# --- Free-Roam Top Badge & Dock (Enlarged crisp 1360x800 UI) ---
	_roam_status_panel = PanelContainer.new()
	_roam_status_panel.position = Vector2(20, 16)
	_roam_status_panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.06, 0.06, 0.86), Color(0.92, 0.74, 0.42, 0.72), 12, 2, 18, 9))
	_hud_root.add_child(_roam_status_panel)
	_roam_status_lbl = Label.new()
	_roam_status_lbl.add_theme_font_size_override("font_size", 17)
	_roam_status_lbl.add_theme_color_override("font_color", Color(0.99, 0.94, 0.84))
	_roam_status_panel.add_child(_roam_status_lbl)

	_prompt_btn = Button.new()
	_prompt_btn.focus_mode = Control.FOCUS_NONE
	_prompt_btn.visible = false
	_prompt_btn.add_theme_font_size_override("font_size", 24)
	_prompt_btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	_prompt_btn.add_theme_stylebox_override("normal", _make_style(Color(0.22, 0.11, 0.07, 0.95), Color(1.0, 0.82, 0.44, 0.98), 16, 2, 24, 12))
	_prompt_btn.add_theme_stylebox_override("hover", _make_style(Color(0.40, 0.21, 0.10, 0.99), Color(1.0, 0.92, 0.58, 1.0), 16, 2, 24, 12))
	_prompt_btn.pressed.connect(_trigger_interact)
	_prompt_btn.anchor_left = 0.5
	_prompt_btn.anchor_right = 0.5
	_prompt_btn.anchor_top = 0.72
	_prompt_btn.anchor_bottom = 0.72
	_prompt_btn.offset_left = -305.0
	_prompt_btn.offset_right = 305.0
	_prompt_btn.offset_top = -34.0
	_prompt_btn.offset_bottom = 34.0
	_hud_root.add_child(_prompt_btn)

	_btn_eat = Button.new()
	_btn_eat.focus_mode = Control.FOCUS_NONE
	_btn_eat.visible = false
	_btn_eat.add_theme_font_size_override("font_size", 20)
	_btn_eat.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	_btn_eat.add_theme_stylebox_override("normal", _make_style(Color(0.32, 0.14, 0.08, 0.94), Color(1.0, 0.72, 0.34, 0.94), 14, 2, 18, 8))
	_btn_eat.add_theme_stylebox_override("hover", _make_style(Color(0.48, 0.22, 0.12, 0.98), Color(1.0, 0.86, 0.46, 1.0), 14, 2, 18, 8))
	_btn_eat.pressed.connect(_trigger_eat_snack)
	_btn_eat.anchor_left = 0.5
	_btn_eat.anchor_right = 0.5
	_btn_eat.anchor_top = 1.0
	_btn_eat.anchor_bottom = 1.0
	_btn_eat.offset_left = -195.0
	_btn_eat.offset_right = 195.0
	_btn_eat.offset_top = -126.0
	_btn_eat.offset_bottom = -78.0
	_hud_root.add_child(_btn_eat)

	_roam_bar = PanelContainer.new()
	_roam_bar.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.06, 0.06, 0.88), Color(0.90, 0.74, 0.44, 0.65), 14, 2, 12, 8))
	_roam_bar.anchor_left = 0.5
	_roam_bar.anchor_right = 0.5
	_roam_bar.anchor_top = 1.0
	_roam_bar.anchor_bottom = 1.0
	_roam_bar.offset_left = -660.0
	_roam_bar.offset_right = 660.0
	_roam_bar.offset_top = -68.0
	_roam_bar.offset_bottom = -10.0
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_roam_bar.add_child(hb)
	for i in range(PRESETS.size()):
		hb.add_child(_make_btn("%d %s" % [i + 1, String(PRESETS[i]["name"])], func() -> void: _apply_preset(i), 15))
	hb.add_child(_make_btn("E 灯壶撞夜", enter_billiards_mode, 16))
	hb.add_child(_make_btn("U 街景装扮", _toggle_upgrade_panel, 16))
	hb.add_child(_make_btn("G 放烟花", func() -> void: _launch_firework(false), 16))
	_btn_run = _make_btn("R 慢走", _toggle_run_mode, 16)
	_btn_char = _make_btn("Tab Luna", func() -> void: _walker.cycle_character(), 15)
	_btn_cam = _make_btn("V 三称", _toggle_first_person, 15)
	_btn_sfx = _make_btn("M 音效:开", _toggle_sfx, 15)
	_btn_bgm = _make_btn("B 琴声:关", _toggle_bgm, 15)
	for b in [_btn_run, _btn_char, _btn_cam, _btn_sfx, _btn_bgm]:
		hb.add_child(b)
	_hud_root.add_child(_roam_bar)

	# --- Cooking Mode HUD ---
	_build_cook_hud()

	# --- Toast Notification Pill ---
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.05, 0.05, 0.92), Color(0.98, 0.80, 0.42, 0.88), 14, 2, 22, 10))
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.105
	_toast_panel.anchor_bottom = 0.105
	_toast_panel.offset_left = -420.0
	_toast_panel.offset_right = 420.0
	_toast_panel.offset_top = -26.0
	_toast_panel.offset_bottom = 26.0
	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 20)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76))
	_toast_panel.add_child(_toast_lbl)
	_hud_root.add_child(_toast_panel)

	# --- Mode Picker, Upgrade Panel, Summary Modal ---
	_build_mode_modal()
	_build_upgrade_modal()
	_build_summary_modal()


func _build_cook_hud() -> void:
	_cook_hud = Control.new()
	_cook_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cook_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cook_hud.visible = false
	_hud_root.add_child(_cook_hud)

	# Floating customer ticket bubbles layer
	_bubble_layer = Control.new()
	_bubble_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bubble_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cook_hud.add_child(_bubble_layer)

	_customer_bubbles.clear()
	for ci in range(3):
		var bp := PanelContainer.new()
		bp.visible = false
		bp.mouse_filter = Control.MOUSE_FILTER_STOP
		bp.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		bp.custom_minimum_size = Vector2(214, 92)
		bp.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.05, 0.04, 0.94), Color(0.96, 0.78, 0.42, 0.90), 13, 2, 11, 7))
		var ci_cap := ci
		bp.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_on_customer_bubble_clicked(ci_cap)
		)
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 4)
		bp.add_child(vb)
		var l1 := Label.new()
		l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l1.add_theme_font_size_override("font_size", 17)
		l1.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l1)
		var l2 := Label.new()
		l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l2.add_theme_font_size_override("font_size", 15)
		l2.add_theme_color_override("font_color", Color(1.0, 0.80, 0.32))
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l2)
		var bar_bg := ColorRect.new()
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_bg.custom_minimum_size = Vector2(188, 11)
		bar_bg.color = Color(0.20, 0.15, 0.13, 0.95)
		vb.add_child(bar_bg)
		var bar_fg := ColorRect.new()
		bar_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_fg.size = Vector2(188, 11)
		bar_fg.color = Color(0.30, 0.88, 0.42)
		bar_bg.add_child(bar_fg)
		_bubble_layer.add_child(bp)
		_customer_bubbles.append({"panel": bp, "l1": l1, "l2": l2, "bar_bg": bar_bg, "bar_fg": bar_fg})

	# Floating golden serve popups layer
	_popup_layer = Control.new()
	_popup_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cook_hud.add_child(_popup_layer)

	# Top Telemetry Bar (larger, crisp at a glance!)
	_top_hud_bar = PanelContainer.new()
	_top_hud_bar.position = Vector2(18, 12)
	_top_hud_bar.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.05, 0.05, 0.90), Color(0.94, 0.74, 0.38, 0.82), 12, 2, 18, 9))
	_cook_hud.add_child(_top_hud_bar)
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 22)
	_top_hud_bar.add_child(thb)
	_lbl_mode_timer = Label.new()
	_lbl_mode_timer.add_theme_font_size_override("font_size", 18)
	_lbl_mode_timer.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	thb.add_child(_lbl_mode_timer)
	_lbl_revenue = Label.new()
	_lbl_revenue.add_theme_font_size_override("font_size", 18)
	_lbl_revenue.add_theme_color_override("font_color", Color(0.99, 0.84, 0.34))
	thb.add_child(_lbl_revenue)
	_lbl_coins = Label.new()
	_lbl_coins.add_theme_font_size_override("font_size", 18)
	_lbl_coins.add_theme_color_override("font_color", Color(0.98, 0.76, 0.42))
	thb.add_child(_lbl_coins)
	_lbl_combo = Label.new()
	_lbl_combo.add_theme_font_size_override("font_size", 18)
	_lbl_combo.add_theme_color_override("font_color", Color(1.0, 0.46, 0.32))
	thb.add_child(_lbl_combo)
	_lbl_fan = Label.new()
	_lbl_fan.add_theme_font_size_override("font_size", 16)
	_lbl_fan.add_theme_color_override("font_color", Color(0.96, 0.70, 0.32))
	thb.add_child(_lbl_fan)

	# Fever banner (top-right!)
	_fever_banner = PanelContainer.new()
	_fever_banner.visible = false
	_fever_banner.anchor_left = 1.0
	_fever_banner.anchor_right = 1.0
	_fever_banner.offset_left = -318.0
	_fever_banner.offset_right = -18.0
	_fever_banner.offset_top = 12.0
	_fever_banner.offset_bottom = 58.0
	_fever_banner.add_theme_stylebox_override("panel", _make_style(Color(0.58, 0.10, 0.08, 0.95), Color(1.0, 0.86, 0.30, 1.0), 12, 2, 16, 8))
	_fever_banner_lbl = Label.new()
	_fever_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fever_banner_lbl.add_theme_font_size_override("font_size", 18)
	_fever_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.44))
	_fever_banner.add_child(_fever_banner_lbl)
	_cook_hud.add_child(_fever_banner)

	# Bottom panel stack: Clickable Ingredient Strip + Clickable 6-Slot Cards + Big Action Buttons!
	var bot := VBoxContainer.new()
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_theme_constant_override("separation", 6)
	bot.anchor_left = 0.5
	bot.anchor_right = 0.5
	bot.anchor_top = 1.0
	bot.anchor_bottom = 1.0
	bot.offset_left = -666.0
	bot.offset_right = 666.0
	bot.offset_top = -238.0
	bot.offset_bottom = -8.0
	_cook_hud.add_child(bot)

	# Ingredient selector strip (clickable buttons OR A/D keys!)
	var ing_wrap := PanelContainer.new()
	ing_wrap.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.05, 0.05, 0.90), Color(0.86, 0.68, 0.38, 0.70), 11, 1, 12, 5))
	bot.add_child(ing_wrap)
	_ing_strip = HBoxContainer.new()
	_ing_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_ing_strip.add_theme_constant_override("separation", 8)
	ing_wrap.add_child(_ing_strip)
	_rebuild_ing_strip()

	# 6 Big Clickable Grill Slot Cards (click card OR press 1–6!)
	var slots_row := HBoxContainer.new()
	slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_row.add_theme_constant_override("separation", 9)
	bot.add_child(slots_row)
	_slot_cards.clear()
	for i in range(6):
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.custom_minimum_size = Vector2(214, 120)
		card.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.06, 0.05, 0.92), Color(0.55, 0.44, 0.34, 0.78), 12, 2, 12, 7))
		var si_cap := i
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_press_slot_key(si_cap)
		)
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var head := Label.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_font_size_override("font_size", 16)
		head.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
		vb.add_child(head)

		var bar_a_bg := ColorRect.new()
		bar_a_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_a_bg.custom_minimum_size = Vector2(182, 20)
		bar_a_bg.color = Color(0.18, 0.14, 0.12, 0.96)
		vb.add_child(bar_a_bg)
		var bar_a_gold := ColorRect.new()
		bar_a_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_a_gold.color = Color(1.0, 0.82, 0.22, 0.34)
		bar_a_bg.add_child(bar_a_gold)
		var bar_a_fg := ColorRect.new()
		bar_a_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_a_fg.size = Vector2(0, 20)
		bar_a_bg.add_child(bar_a_fg)
		var bar_a_lbl := Label.new()
		bar_a_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_a_lbl.size = Vector2(182, 20)
		bar_a_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bar_a_lbl.add_theme_font_size_override("font_size", 12)
		bar_a_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
		bar_a_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.95))
		bar_a_lbl.add_theme_constant_override("outline_size", 3)
		bar_a_lbl.position = Vector2(5, 0)
		bar_a_bg.add_child(bar_a_lbl)

		var bar_b_bg := ColorRect.new()
		bar_b_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_b_bg.custom_minimum_size = Vector2(182, 20)
		bar_b_bg.color = Color(0.18, 0.14, 0.12, 0.96)
		vb.add_child(bar_b_bg)
		var bar_b_gold := ColorRect.new()
		bar_b_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_b_gold.color = Color(1.0, 0.82, 0.22, 0.34)
		bar_b_bg.add_child(bar_b_gold)
		var bar_b_fg := ColorRect.new()
		bar_b_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_b_fg.size = Vector2(0, 20)
		bar_b_bg.add_child(bar_b_fg)
		var bar_b_lbl := Label.new()
		bar_b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_b_lbl.size = Vector2(182, 20)
		bar_b_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bar_b_lbl.add_theme_font_size_override("font_size", 12)
		bar_b_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
		bar_b_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.95))
		bar_b_lbl.add_theme_constant_override("outline_size", 3)
		bar_b_lbl.position = Vector2(5, 0)
		bar_b_bg.add_child(bar_b_lbl)

		var foot := Label.new()
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_theme_font_size_override("font_size", 14)
		foot.add_theme_color_override("font_color", Color(0.99, 0.86, 0.52))
		vb.add_child(foot)

		slots_row.add_child(card)
		_slot_cards.append({
			"panel": card,
			"head": head,
			"bar_a_gold": bar_a_gold,
			"bar_a_fg": bar_a_fg,
			"bar_a_lbl": bar_a_lbl,
			"bar_b_gold": bar_b_gold,
			"bar_b_fg": bar_b_fg,
			"bar_b_lbl": bar_b_lbl,
			"foot": foot,
		})

	# Big Clickable Action Buttons Bar (100% mouse + keyboard parity!)
	var act_bar := PanelContainer.new()
	act_bar.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.04, 0.04, 0.94), Color(0.88, 0.70, 0.38, 0.76), 11, 1, 12, 6))
	bot.add_child(act_bar)
	var ahb := HBoxContainer.new()
	ahb.alignment = BoxContainer.ALIGNMENT_CENTER
	ahb.add_theme_constant_override("separation", 10)
	act_bar.add_child(ahb)

	_btn_act_sauce = _make_btn("刷蜜汁酱 [Z]", func() -> void: _apply_seasoning("sauce"), 16)
	_btn_act_sauce.custom_minimum_size = Vector2(146, 40)
	_btn_act_sauce.add_theme_stylebox_override("normal", _make_style(Color(0.42, 0.20, 0.06, 0.96), Color(0.98, 0.70, 0.24, 0.92), 10, 2, 12, 6))

	_btn_act_cumin = _make_btn("撒孜然 [X]", func() -> void: _apply_seasoning("cumin"), 16)
	_btn_act_cumin.custom_minimum_size = Vector2(138, 40)
	_btn_act_cumin.add_theme_stylebox_override("normal", _make_style(Color(0.36, 0.26, 0.07, 0.96), Color(0.96, 0.84, 0.32, 0.92), 10, 2, 12, 6))

	_btn_act_chili = _make_btn("撒辣椒 [C]", func() -> void: _apply_seasoning("chili"), 16)
	_btn_act_chili.custom_minimum_size = Vector2(148, 40)
	_btn_act_chili.add_theme_stylebox_override("normal", _make_style(Color(0.46, 0.10, 0.08, 0.96), Color(1.0, 0.36, 0.24, 0.94), 10, 2, 12, 6))

	_btn_act_fan = _make_btn("扇火催熟 [空格]", _fan_coals, 16)
	_btn_act_fan.custom_minimum_size = Vector2(168, 40)
	_btn_act_fan.add_theme_stylebox_override("normal", _make_style(Color(0.44, 0.18, 0.06, 0.96), Color(1.0, 0.62, 0.20, 0.94), 10, 2, 12, 6))

	_btn_act_serve = _make_btn("一键出餐 [F]", _serve_focused_slot, 16)
	_btn_act_serve.custom_minimum_size = Vector2(158, 40)
	_btn_act_serve.add_theme_stylebox_override("normal", _make_style(Color(0.12, 0.34, 0.18, 0.96), Color(0.44, 0.94, 0.56, 0.94), 10, 2, 12, 6))

	var btn_upg := _make_btn("升级街景 [U]", _toggle_upgrade_panel, 15)
	btn_upg.custom_minimum_size = Vector2(138, 40)
	_btn_act_fw = _make_btn("烟花 [G]", func() -> void: _launch_firework(false), 15)
	_btn_act_fw.custom_minimum_size = Vector2(118, 40)
	_btn_act_sfx = _make_btn("音效 [M]", _toggle_sfx, 14)
	_btn_act_sfx.custom_minimum_size = Vector2(106, 40)
	_btn_act_exit = _make_btn("收摊 [Esc]", exit_stall_mode, 14)
	_btn_act_exit.custom_minimum_size = Vector2(110, 40)

	for b in [_btn_act_sauce, _btn_act_cumin, _btn_act_chili, _btn_act_fan, _btn_act_serve, btn_upg, _btn_act_fw, _btn_act_sfx, _btn_act_exit]:
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ahb.add_child(b)


func _rebuild_ing_strip() -> void:
	if _ing_strip == null:
		return
	for ch in _ing_strip.get_children():
		ch.queue_free()
	_ing_cards.clear()
	var hint := Label.new()
	hint.text = "选菜 [A/D]："
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.98, 0.84, 0.50))
	_ing_strip.add_child(hint)
	for i in range(INGREDIENTS.size()):
		var ing: Dictionary = INGREDIENTS[i]
		var unlocked := int(ing["lv"]) <= _stove_lv
		var i_cap := i
		var btn := _make_btn(
			("%s %d文" % [String(ing["name"]), int(ing["price"])]) if unlocked else ("%s (Lv.%d)" % [String(ing["short"]), int(ing["lv"])]),
			func() -> void: _select_ingredient(i_cap),
			15
		)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86) if unlocked else Color(0.54, 0.50, 0.48))
		_ing_strip.add_child(btn)
		_ing_cards.append(btn)
	var tip := Label.new()
	tip.text = "  |  鼠标直点顾客/炉槽/按钮即可玩！"
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", Color(0.84, 0.92, 0.78))
	_ing_strip.add_child(tip)


func _build_mode_modal() -> void:
	_mode_modal = PanelContainer.new()
	_mode_modal.visible = false
	_mode_modal.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.06, 0.05, 0.96), Color(0.98, 0.78, 0.38, 0.92), 16, 2, 26, 22))
	_mode_modal.anchor_left = 0.5
	_mode_modal.anchor_right = 0.5
	_mode_modal.anchor_top = 0.5
	_mode_modal.anchor_bottom = 0.5
	_mode_modal.offset_left = -245.0
	_mode_modal.offset_right = 245.0
	_mode_modal.offset_top = -155.0
	_mode_modal.offset_bottom = 155.0
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_mode_modal.add_child(vb)

	var t := Label.new()
	t.text = "枕河炭火烧烤 · 选择营业模式"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	vb.add_child(t)

	var sub := Label.new()
	sub.text = "纯键盘 1–6 上串/翻面/清焦 · A/D 换菜 · Z/X/C 调料 · Space 扇火 · F 出餐"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.86, 0.80, 0.70))
	vb.add_child(sub)

	var b1 := _make_btn("1  晚市高峰（90秒挑战 · 冲三星「烟火老字号」印章）", func() -> void: enter_stall_mode("rush"), 15)
	b1.custom_minimum_size = Vector2(430, 50)
	vb.add_child(b1)
	var b2 := _make_btn("2  悠闲夜摊（不限时 · 慢节奏解压烤串赚铜钱）", func() -> void: enter_stall_mode("chill"), 15)
	b2.custom_minimum_size = Vector2(430, 50)
	vb.add_child(b2)
	var b3 := _make_btn("Esc 返回漫步", _close_mode_picker, 13)
	vb.add_child(b3)
	_hud_root.add_child(_mode_modal)


func _build_upgrade_modal() -> void:
	_upgrade_modal = PanelContainer.new()
	_upgrade_modal.visible = false
	_upgrade_modal.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.06, 0.05, 0.96), Color(0.98, 0.78, 0.36, 0.94), 18, 2, 28, 22))
	_upgrade_modal.anchor_left = 0.5
	_upgrade_modal.anchor_right = 0.5
	_upgrade_modal.anchor_top = 0.5
	_upgrade_modal.anchor_bottom = 0.5
	_upgrade_modal.offset_left = -360.0
	_upgrade_modal.offset_right = 360.0
	_upgrade_modal.offset_top = -290.0
	_upgrade_modal.offset_bottom = 290.0
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_upgrade_modal.add_child(vb)

	var t := Label.new()
	t.text = "灯巷夜游 · 街景装扮与天色"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 26)
	t.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	vb.add_child(t)

	_upgrade_coins_lbl = Label.new()
	_upgrade_coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_coins_lbl.add_theme_font_size_override("font_size", 17)
	_upgrade_coins_lbl.add_theme_color_override("font_color", Color(0.99, 0.80, 0.38))
	vb.add_child(_upgrade_coins_lbl)

	_upgrade_rows_box = VBoxContainer.new()
	_upgrade_rows_box.add_theme_constant_override("separation", 10)
	vb.add_child(_upgrade_rows_box)

	var close_b := _make_btn("按 1–5 即刻切换  ·  U / Esc 关闭", _toggle_upgrade_panel, 17)
	vb.add_child(close_b)
	_hud_root.add_child(_upgrade_modal)


func _rebuild_upgrade_modal() -> void:
	if _upgrade_rows_box == null:
		return
	var bb_best := _billiards.best_score if _billiards != null else 0
	var bb_pct := _billiards.best_lit_pct if _billiards != null else 0
	_upgrade_coins_lbl.text = "当前天色：【%s】  |  灯壶撞夜最高 %d 分（%d%%）  |  全部免费随心开关" % [String(PRESETS[_preset_idx]["name"]), bb_best, bb_pct]
	for ch in _upgrade_rows_box.get_children():
		ch.queue_free()
	for i in range(UPGRADE_DEFS.size()):
		var def: Dictionary = UPGRADE_DEFS[i]
		var uid := String(def["id"])
		var label_txt := ""
		var active_flag := false
		if uid == "preset_cycle":
			label_txt = "%d  %s  （当前：%s）" % [i + 1, String(def["name"]), String(PRESETS[_preset_idx]["name"])]
			active_flag = true
		else:
			active_flag = bool(_upgrades[uid])
			label_txt = "%d  %s — %s" % [i + 1, String(def["name"]), "已点亮 ✓（点击收起）" if active_flag else "未开启（点击免费点亮）"]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.10, 0.08, 0.92), Color(0.94, 0.76, 0.36, 0.88) if active_flag else Color(0.66, 0.52, 0.36, 0.55), 12, 2 if active_flag else 1, 14, 9))
		var rvb := VBoxContainer.new()
		rvb.add_theme_constant_override("separation", 4)
		row.add_child(rvb)
		var btn := _make_btn(label_txt, func() -> void: _buy_upgrade_by_index(i), 18)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if active_flag and uid != "preset_cycle":
			btn.add_theme_color_override("font_color", Color(0.56, 0.96, 0.64))
		elif uid == "preset_cycle":
			btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50))
		rvb.add_child(btn)
		var desc := Label.new()
		desc.text = String(def["desc"])
		desc.add_theme_font_size_override("font_size", 14)
		desc.add_theme_color_override("font_color", Color(0.88, 0.82, 0.72))
		rvb.add_child(desc)
		_upgrade_rows_box.add_child(row)


func _build_summary_modal() -> void:
	_summary_modal = PanelContainer.new()
	_summary_modal.visible = false
	_summary_modal.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.05, 0.05, 0.97), Color(1.0, 0.80, 0.34, 0.95), 18, 2, 28, 22))
	_summary_modal.anchor_left = 0.5
	_summary_modal.anchor_right = 0.5
	_summary_modal.anchor_top = 0.5
	_summary_modal.anchor_bottom = 0.5
	_summary_modal.offset_left = -255.0
	_summary_modal.offset_right = 255.0
	_summary_modal.offset_top = -185.0
	_summary_modal.offset_bottom = 185.0
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_summary_modal.add_child(vb)

	_summary_title_lbl = Label.new()
	_summary_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_title_lbl.add_theme_font_size_override("font_size", 22)
	_summary_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	vb.add_child(_summary_title_lbl)

	_summary_stars_lbl = Label.new()
	_summary_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_stars_lbl.add_theme_font_size_override("font_size", 28)
	vb.add_child(_summary_stars_lbl)

	_summary_body_lbl = Label.new()
	_summary_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_body_lbl.add_theme_font_size_override("font_size", 15)
	_summary_body_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
	vb.add_child(_summary_body_lbl)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	hb.add_child(_make_btn("1 再战晚市", func() -> void: enter_stall_mode("rush"), 14))
	hb.add_child(_make_btn("2 悠闲夜摊", func() -> void: enter_stall_mode("chill"), 14))
	hb.add_child(_make_btn("U 升级街景", func() -> void: _summary_open = false; _summary_modal.visible = false; _toggle_upgrade_panel(), 14))
	hb.add_child(_make_btn("Esc 收摊", exit_stall_mode, 14))
	_hud_root.add_child(_summary_modal)


# ---------- UI Updates ----------

func _show_toast(msg: String) -> void:
	if _toast_lbl == null or _toast_panel == null:
		return
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_timer = 2.8


func _refresh_roam_status() -> void:
	if _roam_status_lbl != null:
		var bb_best := _billiards.best_score if _billiards != null else 0
		var bb_pct := _billiards.best_lit_pct if _billiards != null else 0
		var run_tag := "奔跑中" if (_walker != null and _walker.is_running_latch()) else "Shift/R 奔跑"
		_roam_status_lbl.text = "枕河灯巷 · %s  |  灯壶最高 %d分 (%d%%)  |  %s" % [
			String(PRESETS[_preset_idx]["name"]), bb_best, bb_pct, run_tag
		]
	if _btn_run != null and _walker != null:
		var rl := _walker.is_running_latch()
		_btn_run.text = "R 奔跑:开" if rl else "R 慢走"
		_btn_run.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36) if rl else Color(0.98, 0.94, 0.86))
	if _btn_char != null: _btn_char.text = "Tab " + _walker.active_id.capitalize()
	if _btn_cam != null: _btn_cam.text = "V 一称" if _first_person else "V 三称"
	if _btn_sfx != null: _btn_sfx.text = "M 音效:开" if _sfx_on else "M 音效:关"
	if _btn_bgm != null: _btn_bgm.text = "B 琴声:开" if _bgm_on else "B 琴声:关"
	_refresh_eat_btn()


func _refresh_cook_hud() -> void:
	if _cook_hud == null or not _cooking:
		return
	if _lbl_mode_timer != null:
		if _game_mode == "rush":
			var sec := int(ceil(_round_time_left))
			_lbl_mode_timer.text = "晚市高峰  %02d:%02d" % [sec / 60, sec % 60]
			_lbl_mode_timer.add_theme_color_override("font_color", Color(1.0, 0.36, 0.28) if sec <= 15 else Color(1.0, 0.94, 0.78))
		else:
			_lbl_mode_timer.text = "悠闲夜摊 · 不限时"
			_lbl_mode_timer.add_theme_color_override("font_color", Color(0.62, 0.96, 0.74))
	if _lbl_revenue != null:
		_lbl_revenue.text = "本局 %d文 (三星 %d)" % [_round_revenue, STAR_THRESHOLDS[2]]
	if _lbl_coins != null:
		_lbl_coins.text = "钱匣 %d文 | 炉 Lv.%d" % [_coins, _stove_lv]
	if _lbl_combo != null:
		_lbl_combo.text = "连击 %d" % _combo
	if _lbl_fan != null:
		_lbl_fan.text = ("蒲扇催火 %.1fs" % _fan_timer) if _fan_timer > 0.0 else "Space 催火就绪"
		_lbl_fan.add_theme_color_override("font_color", Color(1.0, 0.86, 0.24) if _fan_timer > 0.0 else Color(0.90, 0.72, 0.44))
	if _fever_banner != null:
		_fever_banner.visible = _fever_active
		if _fever_active:
			var tip_mul := 1.50 if _combo == 3 else (1.75 if _combo == 4 else 2.00)
			_fever_banner_lbl.text = "巷口爆单 · 连击 %d · 小费 ×%.2f" % [_combo, tip_mul]

	# Highlight selected ingredient button
	for i in range(_ing_cards.size()):
		var b := _ing_cards[i]
		var sel := (i == _selected_ing_idx)
		b.add_theme_stylebox_override("normal", _make_style(
			Color(0.42, 0.20, 0.08, 0.98) if sel else Color(0.12, 0.08, 0.07, 0.88),
			Color(1.0, 0.86, 0.26, 1.0) if sel else Color(0.46, 0.36, 0.28, 0.56),
			9, 3 if sel else 1, 14, 5
		))

	# Update 6 Big Grill Slot Cards (188x20 A/B gauges w/ inline text!)
	var gb := _golden_bounds()
	var open_n := _open_slot_count()
	var col_for_state := func(st: String) -> Color:
		match st:
			"raw": return Color(0.92, 0.54, 0.54)
			"light": return Color(0.96, 0.82, 0.34)
			"golden": return Color(1.0, 0.72, 0.12)
			_: return Color(0.32, 0.22, 0.20)
	var state_cn := func(st: String) -> String:
		match st:
			"raw": return "生"
			"light": return "微熟"
			"golden": return "金黄!"
			_: return "焦黑"

	var t_pulse := Time.get_ticks_msec() * 0.007
	for i in range(6):
		var sc: Dictionary = _slot_cards[i]
		var panel: PanelContainer = sc["panel"]
		var head: Label = sc["head"]
		var foot: Label = sc["foot"]
		var ga: ColorRect = sc["bar_a_gold"]
		var fa: ColorRect = sc["bar_a_fg"]
		var la: Label = sc["bar_a_lbl"]
		var gbr: ColorRect = sc["bar_b_gold"]
		var fb: ColorRect = sc["bar_b_fg"]
		var lb: Label = sc["bar_b_lbl"]
		ga.position = Vector2(gb.x * 182.0, 0.0)
		ga.size = Vector2((gb.y - gb.x) * 182.0, 20.0)
		gbr.position = Vector2(gb.x * 182.0, 0.0)
		gbr.size = Vector2((gb.y - gb.x) * 182.0, 20.0)

		var is_focus := (i == _focused_slot)
		if i >= open_n:
			head.text = "[%d] 未开放 (Lv.2)" % (i + 1)
			head.add_theme_color_override("font_color", Color(0.68, 0.62, 0.58))
			la.text = "A"
			lb.text = "B"
			foot.text = "按 U 升级铜边六格炉"
			fa.size = Vector2(0, 20)
			fb.size = Vector2(0, 20)
			panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.06, 0.06, 0.72), Color(0.36, 0.30, 0.26, 0.50), 12, 1, 12, 8))
			continue

		var s: Dictionary = _slots[i]
		var ing_idx := int(s["ing_idx"])
		if ing_idx < 0:
			head.text = "[%d] 空槽 · 按 %d 上架" % [i + 1, i + 1]
			head.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78) if is_focus else Color(0.84, 0.78, 0.70))
			la.text = "A"
			lb.text = "B"
			foot.text = "放入：%s" % String(INGREDIENTS[_selected_ing_idx]["name"])
			fa.size = Vector2(0, 20)
			fb.size = Vector2(0, 20)
			panel.add_theme_stylebox_override("panel", _make_style(
				Color(0.15, 0.10, 0.07, 0.92) if is_focus else Color(0.08, 0.06, 0.05, 0.86),
				Color(1.0, 0.84, 0.34, 0.98) if is_focus else Color(0.46, 0.38, 0.30, 0.64),
				12, 3 if is_focus else 1, 12, 8
			))
			continue

		var ing: Dictionary = INGREDIENTS[ing_idx]
		var ca := float(s["cook_a"])
		var cb := float(s["cook_b"])
		var sa: String = state_cn.call(_slot_state(ca))
		var sb: String = state_cn.call(_slot_state(cb))
		var both_gold := _is_slot_both_golden(s)
		var burnt := _is_slot_burnt(s)
		var cooking_side := int(s["side_up"]) # 0 -> B is cooking down, 1 -> A is cooking down
		var active_val := cb if cooking_side == 0 else ca
		var warn_flip := (not burnt and not both_gold and active_val >= 0.78) or (not burnt and not both_gold and active_val >= gb.x and (ca if cooking_side == 0 else cb) < gb.x)

		if burnt:
			head.text = "[%d] %s · 已焦黑!" % [i + 1, String(ing["short"])]
			head.add_theme_color_override("font_color", Color(1.0, 0.42, 0.34))
		elif both_gold:
			head.text = "[%d] %s · F出餐!" % [i + 1, String(ing["short"])]
			head.add_theme_color_override("font_color", Color(1.0, 0.92, 0.32))
		elif warn_flip:
			head.text = "[%d] %s · 快翻面!" % [i + 1, String(ing["short"])]
			head.add_theme_color_override("font_color", Color(1.0, 0.56, 0.24))
		else:
			head.text = "[%d] %s · %s" % [i + 1, String(ing["short"]), "烤B面" if cooking_side == 0 else "烤A面"]
			head.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))

		fa.size = Vector2(clampf(ca, 0.0, 1.0) * 182.0, 20.0)
		fa.color = col_for_state.call(_slot_state(ca))
		la.text = ("🔥A %s" if cooking_side == 1 and not burnt else "A %s") % sa
		fb.size = Vector2(clampf(cb, 0.0, 1.0) * 182.0, 20.0)
		fb.color = col_for_state.call(_slot_state(cb))
		lb.text = ("🔥B %s" if cooking_side == 0 and not burnt else "B %s") % sb

		var tags: Array[String] = []
		if bool(s["sauce"]): tags.append("酱")
		if bool(s["cumin"]): tags.append("孜")
		if int(s["chili"]) == 1: tags.append("微辣")
		elif int(s["chili"]) >= 2: tags.append("特辣")
		var t_str := ("+" .join(tags)) if not tags.is_empty() else "原味"
		foot.text = ("按 %d 清焦入桶" % (i + 1)) if burnt else ("调料：%s" % t_str)

		var bcol := Color(0.98, 0.24, 0.20, 0.98) if burnt else (Color(1.0, 0.86, 0.20, 0.82 + sin(t_pulse) * 0.18) if both_gold else (Color(1.0, 0.46, 0.18, 0.85 + sin(t_pulse * 1.4) * 0.15) if warn_flip else (Color(1.0, 0.82, 0.34, 0.98) if is_focus else Color(0.56, 0.44, 0.34, 0.76))))
		var bg := Color(0.26, 0.14, 0.06, 0.96) if both_gold else (Color(0.20, 0.08, 0.07, 0.95) if burnt else (Color(0.16, 0.10, 0.07, 0.94) if is_focus else Color(0.09, 0.06, 0.05, 0.90)))
		panel.add_theme_stylebox_override("panel", _make_style(bg, bcol, 12, 3 if (is_focus or both_gold or warn_flip or burnt) else 1, 12, 8))

	# Sync dynamic state on tactile action buttons!
	var fs: Dictionary = _slots[_focused_slot]
	var has_sk := int(fs["ing_idx"]) >= 0 and not _is_slot_burnt(fs)
	if _btn_act_chili != null:
		var clv := int(fs["chili"]) if has_sk else 0
		_btn_act_chili.text = ("微辣再+ [C]" if clv == 1 else ("已特辣 [C]" if clv >= 2 else "撒辣椒 [C]"))
	if _btn_act_fan != null:
		_btn_act_fan.text = ("催火 %.1fs" % _fan_timer) if _fan_timer > 0.0 else "扇火催熟 [空格]"
	if _btn_act_serve != null:
		var ready_gold := has_sk and _is_slot_both_golden(fs) and _find_best_matching_customer(fs) >= 0
		_btn_act_serve.text = "金签出餐! [F]" if ready_gold else "一键出餐 [F]"
		_btn_act_serve.add_theme_stylebox_override("normal", _make_style(
			Color(0.54, 0.34, 0.06, 0.98) if ready_gold else Color(0.12, 0.34, 0.18, 0.96),
			Color(1.0, 0.88, 0.24, 1.0) if ready_gold else Color(0.44, 0.94, 0.56, 0.94),
			10, 3 if ready_gold else 2, 12, 6
		))
	if _btn_act_fw != null:
		_btn_act_fw.text = "放烟花 [G]" if bool(_upgrades["fireworks"]) else "烟花(U购)"
	if _btn_act_sfx != null:
		_btn_act_sfx.text = "音效:开" if _sfx_on else "音效:关"


func _update_customer_bubbles() -> void:
	if _cam == null:
		return
	var focus_s: Dictionary = _slots[_focused_slot]
	var best_ci := -1
	if int(focus_s["ing_idx"]) >= 0 and not _is_slot_burnt(focus_s):
		best_ci = _find_best_matching_customer(focus_s)
	for ci in range(3):
		var c: Dictionary = _customers[ci]
		var cb: Dictionary = _customer_bubbles[ci]
		var panel: PanelContainer = cb["panel"]
		var rig: Dictionary = _customer_rigs[ci]
		if not bool(c.get("active", false)) or rig["root"] == null:
			panel.visible = false
			continue
		var wp := (rig["root"] as Node3D).global_position + Vector3(0.0, 2.08, 0.0)
		if _cam.is_position_behind(wp):
			panel.visible = false
			continue
		var sp := _cam.unproject_position(wp)
		panel.visible = true
		panel.position = Vector2(sp.x - 107.0, maxf(104.0, sp.y - 44.0))
		var ing: Dictionary = INGREDIENTS[int(c["ing_idx"])]
		var l1: Label = cb["l1"]
		var l2: Label = cb["l2"]
		var bar_fg: ColorRect = cb["bar_fg"]
		var is_match := (ci == best_ci)
		var short_nm := String(CUSTOMER_NAMES[String(c["char_id"])]).split(" ")[0]
		l1.text = ("%s · %s %s" % [short_nm, String(ing["short"]), "[点我出餐]" if is_match else ""])
		var tags: Array[String] = []
		if bool(c["sauce"]): tags.append("酱")
		if bool(c["cumin"]): tags.append("孜然")
		if int(c["chili"]) == 1: tags.append("微辣")
		elif int(c["chili"]) >= 2: tags.append("特辣")
		l2.text = "+".join(tags) if not tags.is_empty() else "原味"
		var frac := clampf(float(c["patience"]) / maxf(float(c["patience_max"]), 1.0), 0.0, 1.0)
		bar_fg.size = Vector2(188.0 * frac, 11.0)
		bar_fg.color = Color(0.28, 0.88, 0.42) if frac > 0.5 else (Color(0.98, 0.72, 0.20) if frac > 0.25 else Color(0.98, 0.26, 0.20))
		panel.add_theme_stylebox_override("panel", _make_style(
			Color(0.22, 0.12, 0.06, 0.96) if is_match else Color(0.08, 0.06, 0.05, 0.94),
			Color(1.0, 0.86, 0.22, 1.0) if is_match else Color(0.86, 0.68, 0.36, 0.80),
			13, 3 if is_match else 2, 11, 7
		))


# ---------- 《灯壶撞夜》最小侵入挂载 ----------

func _build_billiards_entry_marker() -> void:
	var mk := Node3D.new()
	mk.name = "BilliardsEntryMarker"
	mk.position = BILLIARDS_KIOSK_POS
	add_child(mk)
	var wood_m := _pbr_mat("dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(1.0, 1.0), 0.52)
	var brass_m := _solid_mat(Color(0.92, 0.72, 0.30), 0.28, 0.82, Color(1.0, 0.72, 0.22), 0.95)
	var lotus_m := _solid_mat(Color(1.0, 0.44, 0.32), 0.28, 0.0, Color(1.0, 0.42, 0.20), 2.4)
	_add_cyl(mk, 0.07, 0.09, 1.35, Vector3(0.0, 0.675, 0.0), wood_m, 10, true)
	_add_box(mk, Vector3(0.54, 0.08, 0.54), Vector3(0.0, 1.34, 0.0), wood_m, false)
	_add_sphere(mk, 0.18, 0.30, Vector3(0.0, 1.54, 0.0), lotus_m, false, 12)
	_add_cyl(mk, 0.24, 0.24, 0.03, Vector3(0.0, 1.40, 0.0), brass_m, 14, false)
	var ring_m := _solid_mat(Color(1.0, 0.80, 0.32), 0.30, 0.0, Color(1.0, 0.72, 0.20), 1.45, 0.82)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.58
	torus.outer_radius = 0.70
	torus.rings = 24
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = torus
	ring_mi.material_override = ring_m
	ring_mi.position = Vector3(0.0, 0.03, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mk.add_child(ring_mi)
	_add_point_light(mk, Vector3(0.0, 1.75, 0.0), Color(1.0, 0.68, 0.34), 0.85, 4.2, false)


func _interact_bbq_shop() -> void:
	_play_sfx(_wav_drop, -5.5, _rng.randf_range(0.95, 1.12))
	_play_sfx(_wav_coin, -8.5, _rng.randf_range(1.05, 1.18))
	if _coal_sparks != null:
		_coal_sparks.restart()
	var snacks := [
		{"name": "孜然羊肉串", "kind": "skewer",   "col": Color(0.76, 0.34, 0.16), "acc": Color(0.94, 0.28, 0.12), "line": "外焦里嫩滋滋冒油"},
		{"name": "蜜汁烤鸡翅", "kind": "skewer",   "col": Color(0.82, 0.44, 0.14), "acc": Color(0.96, 0.78, 0.34), "line": "刷满蜜汁香到舔手指"},
		{"name": "脆皮辣年糕", "kind": "skewer",   "col": Color(0.96, 0.88, 0.62), "acc": Color(0.92, 0.24, 0.14), "line": "外脆里糯趁热咬一口"},
		{"name": "糖霜山楂串", "kind": "tanghulu", "col": Color(0.90, 0.14, 0.18), "acc": Color(1.0, 0.88, 0.86),  "line": "冰脆酸甜解腻又开胃"},
	]
	var item: Dictionary = snacks[_snack_menu_idx % snacks.size()]
	_snack_menu_idx += 1
	if _walker != null:
		_walker.set_item(String(item["name"]), String(item["kind"]), item["col"], item["acc"])
		_walker.trigger_eat() # 买到手立刻抬手先咬第一口！
		_refresh_eat_btn()
	_show_toast("买到【%s】· %s！（按 F 或点下方按钮继续吃）" % [String(item["name"]), String(item["line"])])


func _interact_tea_shop() -> void:
	_play_sfx(_wav_chime, -6.5, _rng.randf_range(1.06, 1.22))
	_play_sfx(_wav_coin, -8.5, _rng.randf_range(1.08, 1.20))
	var drinks := [
		{"name": "桂花乌龙茶",   "col": Color(0.76, 0.56, 0.22), "acc": Color(0.96, 0.84, 0.38), "line": "清甜桂香扑鼻，喝一口暖手"},
		{"name": "青提冰柠茶",   "col": Color(0.46, 0.84, 0.42), "acc": Color(0.88, 0.96, 0.46), "line": "酸甜清爽，逛巷解腻神器"},
		{"name": "黑糖波霸鲜奶", "col": Color(0.86, 0.72, 0.52), "acc": Color(0.18, 0.12, 0.10), "line": "醇厚奶香配软糯波霸"},
	]
	var item: Dictionary = drinks[_tea_menu_idx % drinks.size()]
	_tea_menu_idx += 1
	if _walker != null:
		_walker.set_item(String(item["name"]), "cup", item["col"], item["acc"])
		_walker.trigger_eat()
		_refresh_eat_btn()
	_show_toast("买到【%s】· %s！（按 F 或点下方按钮继续喝）" % [String(item["name"]), String(item["line"])])


func _interact_noodle_shop() -> void:
	_play_sfx(_wav_sauce, -6.0, _rng.randf_range(0.96, 1.08))
	_play_sfx(_wav_coin, -8.5, _rng.randf_range(1.02, 1.15))
	var bowls := [
		{"name": "苏式阳春面", "col": Color(0.76, 0.48, 0.22), "acc": Color(0.32, 0.68, 0.30), "bowl": Color(0.90, 0.92, 0.94), "line": "清汤细面洒满葱花，滚烫舒心"},
		{"name": "红烧牛肉面", "col": Color(0.56, 0.22, 0.10), "acc": Color(0.44, 0.20, 0.10), "bowl": Color(0.88, 0.86, 0.80), "line": "大块卤肉浓汤挂面，满口满足"},
		{"name": "蟹粉小馄饨", "col": Color(0.88, 0.66, 0.28), "acc": Color(0.98, 0.82, 0.56), "bowl": Color(0.82, 0.90, 0.88), "line": "皮薄馅鲜，汤底飘着蛋皮紫菜"},
	]
	var item: Dictionary = bowls[_noodle_menu_idx % bowls.size()]
	_noodle_menu_idx += 1
	if _walker != null:
		_walker.set_item(String(item["name"]), "bowl", item["col"], item["acc"], item["bowl"])
		_walker.trigger_eat()
		_refresh_eat_btn()
	_show_toast("端到【%s】· %s！（按 F 或点下方按钮继续吃）" % [String(item["name"]), String(item["line"])])


func _interact_dessert_shop() -> void:
	_play_sfx(_wav_chime, -5.5, _rng.randf_range(1.12, 1.28))
	_play_sfx(_wav_coin, -8.5, _rng.randf_range(1.10, 1.22))
	var soups := [
		{"name": "酒酿桂花丸子", "col": Color(0.94, 0.88, 0.72), "acc": Color(0.98, 0.96, 0.90), "bowl": Color(0.76, 0.88, 0.84), "line": "糯米小圆子绵软清甜"},
		{"name": "杨枝甘露",     "col": Color(0.98, 0.72, 0.18), "acc": Color(0.98, 0.42, 0.34), "bowl": Color(0.94, 0.92, 0.88), "line": "芒果西柚交融，清凉回甘"},
		{"name": "冰糖银耳羹",   "col": Color(0.96, 0.82, 0.54), "acc": Color(0.86, 0.24, 0.20), "bowl": Color(0.80, 0.88, 0.86), "line": "胶质滑润，配一颗甜红枣"},
	]
	var item: Dictionary = soups[_dessert_menu_idx % soups.size()]
	_dessert_menu_idx += 1
	if _walker != null:
		_walker.set_item(String(item["name"]), "bowl", item["col"], item["acc"], item["bowl"])
		_walker.trigger_eat()
		_refresh_eat_btn()
	_show_toast("端到【%s】· %s！（按 F 或点下方按钮继续吃）" % [String(item["name"]), String(item["line"])])


func _on_billiards_cheer(_kind: String) -> void:
	if _walker == null or not is_instance_valid(_walker):
		return
	var base_y := _walker.world_pos.y
	var tw := create_tween()
	tw.tween_property(_walker, "position:y", base_y + 0.42, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_walker, "position:y", base_y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func enter_billiards_mode() -> void:
	if _billiards == null or _billiards_active:
		return
	if _cooking:
		exit_stall_mode()
	_close_mode_picker()
	if _upgrade_open:
		_toggle_upgrade_panel()
	if _summary_open:
		_summary_open = false
		if _summary_modal != null: _summary_modal.visible = false
	_billiards_active = true
	_dragging = false
	if _roam_bar != null: _roam_bar.visible = false
	if _roam_status_panel != null: _roam_status_panel.visible = false
	if _prompt_btn != null: _prompt_btn.visible = false
	if _btn_eat != null: _btn_eat.visible = false
	if _toast_panel != null: _toast_panel.visible = false
	if _boats_root != null: _boats_root.visible = false
	for rl in _river_lanterns:
		var rn: Node3D = rl["node"]
		if is_instance_valid(rn): rn.visible = false
	# 进入独立 40m × 44m 大灯湖：隐藏原街景 Node3D，消除灯笼渗光并最大化帧率
	_hidden_during_billiards.clear()
	for ch in get_children():
		if ch is Node3D and ch != _billiards and ch != _sun:
			var n3 := ch as Node3D
			if n3.visible:
				n3.visible = false
				_hidden_during_billiards.append(n3)
	_saved_fog_den = _env.fog_density
	_saved_shadow_dist = _sun.directional_shadow_max_distance
	_env.fog_density = minf(_saved_fog_den * 0.42, 0.0055)
	_sun.directional_shadow_max_distance = 120.0
	_billiards.apply_weather_style(PRESETS[_preset_idx])
	_billiards.enter_game(_cam, _sfx_on)


func _on_billiards_exited() -> void:
	_billiards_active = false
	_dragging = false
	_cam_snap = true
	for n3 in _hidden_during_billiards:
		if is_instance_valid(n3):
			n3.visible = true
	_hidden_during_billiards.clear()
	_env.fog_density = _saved_fog_den
	_sun.directional_shadow_max_distance = _saved_shadow_dist
	set_bridge_opacity(1.0)
	set_bridge_lights_boost(false)
	if _boats_root != null: _boats_root.visible = true
	for rl in _river_lanterns:
		var rn: Node3D = rl["node"]
		if is_instance_valid(rn): rn.visible = true
	if _roam_bar != null: _roam_bar.visible = true
	if _roam_status_panel != null: _roam_status_panel.visible = true
	_refresh_roam_status()
	_update_prompt()
	if _cam != null:
		_cam.current = true


func set_bridge_opacity(alpha: float) -> void:
	if _bridge_mat == null:
		return
	var a := clampf(alpha, 0.16, 1.0)
	_bridge_mat.albedo_color = Color(0.84, 0.86, 0.88, a)
	if a >= 0.99:
		_bridge_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	else:
		_bridge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func set_bridge_lights_boost(active_boost: bool) -> void:
	if _bridge_boost_grp != null:
		_bridge_boost_grp.visible = active_boost


func _launch_firework_at_z(world_z: float) -> void:
	# 独立大灯湖自带湖面烟花，不再向 260m 外的旧街巷发烟花
	if _billiards_active or _activities_node == null:
		return
	var burst_x := _rng.randf_range(3.8, 7.2)
	var burst_z := clampf(world_z, -16.5, 4.0)
	var burst_y := _rng.randf_range(4.2, 6.2)
	var palette := [
		Color(1.0, 0.36, 0.32),
		Color(1.0, 0.84, 0.28),
		Color(0.32, 0.92, 0.98),
		Color(1.0, 0.48, 0.84),
		Color(0.48, 1.0, 0.56),
	]
	var col: Color = palette[_rng.randi() % palette.size()]
	var shell := _add_sphere(_activities_node, 0.15, 0.30, Vector3(burst_x, 0.2, burst_z), _solid_mat(col, 0.2, 0.0, col, 4.2))
	_firework_shells.append({
		"node": shell,
		"pos": Vector3(burst_x, 0.2, burst_z),
		"target_y": burst_y,
		"vy": _rng.randf_range(7.8, 9.6),
		"col": col,
	})
	_play_sfx(_wav_fw_launch, -5.0, _rng.randf_range(0.95, 1.12))


func _fit_window_above_taskbar() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return
	var scr := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(scr)
	var win_sz := DisplayServer.window_get_size_with_decorations()
	var client_sz := DisplayServer.window_get_size()
	var deco := win_sz - client_sz
	var target_client := client_sz
	if win_sz.y > usable.size.y - 12:
		target_client.y = maxi(600, usable.size.y - deco.y - 16)
	if win_sz.x > usable.size.x - 12:
		target_client.x = maxi(960, usable.size.x - deco.x - 16)
	if target_client != client_sz:
		DisplayServer.window_set_size(target_client)
		win_sz = target_client + deco
	var pos_x := usable.position.x + maxi(0, (usable.size.x - win_sz.x) / 2)
	var pos_y := usable.position.y + maxi(4, (usable.size.y - win_sz.y) / 2 - 12)
	pos_y = mini(pos_y, usable.end.y - win_sz.y - 4)
	DisplayServer.window_set_position(Vector2i(pos_x, maxi(usable.position.y, pos_y)))


func _toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_fit_window_above_taskbar()
		_show_toast("已切回窗口模式（自动避开任务栏 · F11 可再全屏）")
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_show_toast("已切换全屏模式（再按 F11 退出全屏）")


func _exit_tree() -> void:
	if _billiards != null and is_instance_valid(_billiards):
		_billiards.force_cleanup()

