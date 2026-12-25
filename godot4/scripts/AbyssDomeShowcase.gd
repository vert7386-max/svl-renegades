extends Node3D

# Standalone Cinematic PBR Showcase v2:
# 《渊蓝温室 · 潮汐穹顶》 (Abyssal Conservatory & Jellyfish Bio-Tower)
# Completely distinct from VampireCastle:
# - Kew-style high drum (7.45m) glass conservatory (zero 2F glass seam or floodline!)
# - Giant central glowing Cylindrical Jellyfish Bio-Tower rising through 2F skybridge
# - Compact circular Victorian brass Siphon Coffee Island
# - 240° open curved 2F Botanical Skybridge + hanging fern baskets + Glass Bubble Lounge Pod
# - Interactive 2F Brass Periscope (zoomed ocean view) & Ship's Helm (sweeps twin searchlights!)
# - Exterior Deep-Sea Wonders: Giant gliding Humpback Whale w/ song, 20 pulsing Jellyfish,
#   72 schooling Fish, 5 flapping Manta Rays (strictly outside glass!), Sunken Shipwreck Ruins
#   & swaying glowing Sea-Lily Garden, twin volumetric Searchlight Beams.

const TEX_DIR := "res://assets/textures/abyss/"
const HALL_R := 11.4
const DRUM_H := 7.45 # Strictly above the entire 2F skybridge & bubble lounge pod!
const AbyssOceanExpansionScript := preload("res://scripts/AbyssOceanExpansion.gd")
const AbyssSubmarineScript := preload("res://scripts/AbyssSubmarine.gd")
const AbyssObservationScript := preload("res://scripts/AbyssObservation.gd")
const HALL_Y := 0.0
const DECK2_Y := 4.25
const SKY_R_IN := 4.65
const SKY_R_OUT := 7.55
const STAIR_CX := 6.15
const STAIR_CZ := 3.15
const STAIR_R_IN := 0.28
const STAIR_R_OUT := 1.54
const STAIR_SWEEP := PI * 1.5

var _tex_cache := {}
var _mat_cache := {}

var _sun_light: DirectionalLight3D
var _fill_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _water_surface_mat: StandardMaterial3D
var _caustic_mat: StandardMaterial3D
var _lamp_lights: Array[OmniLight3D] = []
var _bio_glow_mats: Array[StandardMaterial3D] = []

# Doors (1F Entry Glass Tunnel)
var _entry_door_l: Node3D
var _entry_door_r: Node3D
var _entry_open := false
var _entry_ang := 0.0
var _entry_door_pt := Vector3(0.0, HALL_Y, 11.05)

# Compact Circular Siphon Island Bar (NW quadrant)
var _bar_center := Vector3(-4.8, HALL_Y, -5.2)
var _siphon_liq_mat: StandardMaterial3D
var _siphon_stream: MeshInstance3D
var _siphon_stream_mat: StandardMaterial3D
var _siphon_light: OmniLight3D
var _brew_timer := -1.0
var _brew_duration := 2.30
var _debug_brew := false

# 2F Interactive Console: Deep-Sea Periscope & Brass Ship's Helm (North skybridge arc)
var _periscope_pt := Vector3(-1.35, DECK2_Y, -6.35)
var _helm_pt := Vector3(1.35, DECK2_Y, -6.35)
var _helm_wheel: Node3D
var _helm_spin := 0.0
var _periscope_active := false
var _peri_yaw := PI
var _peri_pitch := -0.06
var _searchlight_yaw := 0.0
var _searchlight_auto := true
var _searchlight_pivots: Array[Node3D] = []
var _searchlight_overlay: Control

# Animated Deep-Sea Ecology
var _fish_list: Array[Dictionary] = []
var _manta_list: Array[Dictionary] = []
var _tower_jellies: Array[Dictionary] = []
var _ext_jellies: Array[Dictionary] = []
var _sea_lilies: Array[Dictionary] = []
var _whale_root: Node3D
var _whale_fluke: Node3D
var _whale_angle := -1.85
var _whale_song_timer := 26.0

# Modular Submarine Exploration Expansion
var _expansion: Node3D
var _sub: Node3D
var _obs: CanvasLayer
var _sub_btn_bar: HBoxContainer
var _btn_launch_sub: Button
var _btn_open_codex: Button
var _dock_panel: PanelContainer
var _lmb_down := false
var _lmb_drag_dist := 0.0
var _rmb_down := false
var _last_sub_recall_walker_pos := Vector3(1.35, DECK2_Y, -5.80)

# Walker & Seats
var _walker: AbyssWalker
var _seats: Array[Dictionary] = []

# Camera
var _cam: Camera3D
var _cam_yaw := 0.0
var _cam_pitch := -0.04
var _cam_dist := 4.15
var _cam_pos := Vector3(0.0, 2.0, 16.0)
var _cam_look_smooth := Vector3.ZERO
var _cam_snap := true
var _cam_dragging := false
var _free_fly := false
var _first_person := false

# Audio (SFX ON, Ambient Piano/Harp BGM default OFF)
var _sfx_on := true
var _bgm_on := false
var _sfx_player: AudioStreamPlayer
var _ocean_player: AudioStreamPlayer
var _whale_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _wav_airlock: AudioStreamWAV
var _wav_brew: AudioStreamWAV
var _wav_helm: AudioStreamWAV
var _wav_whale: AudioStreamWAV

# Presets & Viewpoints
var _current_preset := 0
var _current_view := 0

# UI
var _hud_layer: CanvasLayer
var _hud_root: Control
var _preset_btns: Array[Button] = []
var _view_btns: Array[Button] = []
var _btn_char: Button
var _btn_cam: Button
var _btn_run: Button
var _btn_sfx: Button
var _btn_bgm: Button
var _btn_drink: Button
var _lbl_status: Label
var _lbl_prompt: Label
var _prompt_panel: PanelContainer
var _order_panel: PanelContainer
var _order_open := false
var _active_prompt := {"type": "", "idx": -1, "label": ""}
var _toast_text := ""
var _toast_timer := 0.0
var _last_w_tap_ms := 0
var _double_tap_run := false
var _rng := RandomNumberGenerator.new()

# CLI verification hooks
var _quit_after_frames := -1
var _frame_count := 0
var _hide_ui_cli := false
var _shot_special := ""
var _demo_char := "luna"

const DRINKS := [
	{"name": "潮汐海盐冷萃",     "price": "¥48", "col": Color(0.28, 0.16, 0.10)},
	{"name": "珊瑚西柚气泡饮",   "price": "¥42", "col": Color(0.92, 0.38, 0.36)},
	{"name": "幽蓝蝶豆花拿铁",   "price": "¥46", "col": Color(0.26, 0.46, 0.90)},
	{"name": "琥珀桂花气泡茶",   "price": "¥38", "col": Color(0.88, 0.62, 0.22)},
]

const VIEWPOINTS := [
	{"name": "玻璃隧道", "pos": Vector3(0.0, HALL_Y, 14.4),   "char_yaw": PI,     "cam_yaw": 0.14,  "cam_pitch": 0.06,  "dist": 3.45},
	{"name": "水母生态塔", "pos": Vector3(-3.4, HALL_Y, 5.4),  "char_yaw": 2.52,   "cam_yaw": -0.44, "cam_pitch": 0.06,  "dist": 4.25},
	{"name": "虹吸圆吧", "pos": Vector3(-3.0, HALL_Y, -3.5),  "char_yaw": -2.35,  "cam_yaw": 0.72,  "cam_pitch": -0.02, "dist": 2.75},
	{"name": "空中悬桥", "pos": Vector3(0.0, DECK2_Y, -6.1),  "char_yaw": PI,     "cam_yaw": 0.22,  "cam_pitch": 0.02,  "dist": 3.15},
	{"name": "气泡休息舱", "pos": Vector3(-5.8, DECK2_Y, 0.72), "char_yaw": -1.42,  "cam_yaw": -1.95, "cam_pitch": -0.10, "dist": 2.15},
]

const PRESETS := [
	{
		"name": "蓝调暮海",
		"sky_top": Color(0.04, 0.09, 0.24),
		"sky_hor": Color(0.16, 0.20, 0.38),
		"sun_col": Color(0.68, 0.72, 1.00),
		"sun_energy": 1.65,
		"fill_col": Color(0.28, 0.36, 0.62),
		"fill_energy": 0.56,
		"amb_col": Color(0.14, 0.24, 0.40),
		"amb_energy": 0.64,
		"fog_col": Color(0.06, 0.15, 0.30),
		"fog_dens": 0.014,
		"exposure": 1.12,
		"lamp_mult": 1.05,
		"caustic_col": Color(0.32, 0.74, 0.96, 0.24),
		"water_col": Color(0.38, 0.42, 0.72, 0.44),
		"bio_mult": 1.05,
	},
	{
		"name": "深夜荧光",
		"sky_top": Color(0.01, 0.03, 0.09),
		"sky_hor": Color(0.03, 0.09, 0.20),
		"sun_col": Color(0.24, 0.58, 0.95),
		"sun_energy": 0.78,
		"fill_col": Color(0.12, 0.28, 0.48),
		"fill_energy": 0.36,
		"amb_col": Color(0.06, 0.14, 0.26),
		"amb_energy": 0.48,
		"fog_col": Color(0.02, 0.07, 0.18),
		"fog_dens": 0.018,
		"exposure": 1.10,
		"lamp_mult": 1.25,
		"caustic_col": Color(0.16, 0.96, 0.98, 0.38),
		"water_col": Color(0.08, 0.32, 0.56, 0.42),
		"bio_mult": 2.45,
	},
	{
		"name": "晨光透海",
		"sky_top": Color(0.14, 0.46, 0.66),
		"sky_hor": Color(0.42, 0.76, 0.84),
		"sun_col": Color(0.86, 0.98, 1.00),
		"sun_energy": 2.35,
		"fill_col": Color(0.42, 0.72, 0.82),
		"fill_energy": 0.76,
		"amb_col": Color(0.26, 0.54, 0.64),
		"amb_energy": 0.78,
		"fog_col": Color(0.18, 0.48, 0.62),
		"fog_dens": 0.010,
		"exposure": 1.16,
		"lamp_mult": 0.55,
		"caustic_col": Color(0.56, 0.96, 1.00, 0.34),
		"water_col": Color(0.52, 0.90, 0.98, 0.38),
		"bio_mult": 0.62,
	},
]


func _ready() -> void:
	_rng.randomize()
	var cli_preset := 0
	var cli_view := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--preset="):
			cli_preset = clampi(int(arg.substr(9)), 0, PRESETS.size() - 1)
		elif arg.begins_with("--shot="):
			cli_view = clampi(int(arg.substr(7)), 0, VIEWPOINTS.size() - 1)
		elif arg.begins_with("--quit-after="):
			_quit_after_frames = int(arg.substr(13))
		elif arg == "--hide-ui":
			_hide_ui_cli = true
		elif arg.begins_with("--char="):
			_demo_char = arg.substr(7)
		elif arg == "--shot-dome":
			_shot_special = "dome"
		elif arg == "--shot-bar":
			_shot_special = "bar"
		elif arg == "--shot-skybridge":
			_shot_special = "skybridge"
		elif arg == "--shot-bubble":
			_shot_special = "bubble"
		elif arg == "--shot-periscope":
			_shot_special = "periscope"
		elif arg == "--shot-whale":
			_shot_special = "whale"
		elif arg == "--shot-shipwreck":
			_shot_special = "shipwreck"

	get_viewport().msaa_3d = Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size(2048, true)

	_setup_env()
	_build_seabed_shipwreck_and_ocean()
	_expansion = AbyssOceanExpansionScript.new()
	_expansion.name = "AbyssOceanExpansion"
	add_child(_expansion)
	_expansion.call("build_all", _mat_cache.get("reef_rock"), _mat_cache.get("wreck_wood"), _bio_glow_mats)
	if has_meta("pending_rocks"):
		for rk in (get_meta("pending_rocks") as Array):
			_expansion.call("register_rock_ellipsoid", rk["pos"], rk["radii"])
		remove_meta("pending_rocks")
	_build_entry_tunnel()
	_build_glass_dome_hall()
	_build_jellyfish_biotower()
	_build_circular_siphon_bar()
	_build_spiral_staircase()
	_build_2f_skybridge_and_bubble_pod()
	_build_exterior_searchlights()
	_build_marine_life()
	WorldHub.build_portal(self, "abyss", Vector3(-5.05, HALL_Y, 5.55), 122.0)
	_init_audio()

	_walker = AbyssWalker.new()
	add_child(_walker)
	var init_char := WorldHub.saved_char_id if WorldHub.saved_char_id != "" else _demo_char
	_walker.set_character(init_char)
	_sfx_on = WorldHub.saved_sfx_on; _walker.set_sfx_enabled(_sfx_on)
	if not _sfx_on and _ocean_player != null: _ocean_player.stop()
	if not _sfx_on and _whale_player != null: _whale_player.stop()
	_bgm_on = WorldHub.saved_bgm_on
	if _bgm_on and _bgm_player != null: _bgm_player.play()
	_walker.char_changed.connect(_on_char_changed)
	_walker.drink_sipped.connect(_on_drink_sipped)

	_setup_camera()
	_sub = AbyssSubmarineScript.new()
	_sub.name = "Lumina01Submarine"
	add_child(_sub)
	_sub.call("bind", _cam, _expansion)
	_sub.call("set_sfx_enabled", _sfx_on)
	_sub.connect("sonar_triggered", func(_p: Vector3):
		if _obs != null: _obs.call("on_sonar_triggered")
	)
	_sub.connect("lamp_toggled", func(mode: int):
		_show_toast("头灯切换：" + ("幽蓝荧光灯（吸引鱼群与水母）" if mode == 1 else "暖金探照灯（照亮沉船与灯笼鱼）"))
	)

	_obs = AbyssObservationScript.new()
	_obs.name = "AbyssObservation"
	add_child(_obs)
	_obs.call("bind_sources", _cam, _sub, _expansion,
		func() -> Vector3: return _whale_root.global_position if _whale_root != null else Vector3(0, 11.4, -24.5),
		func() -> Vector3: return _walker.world_pos + Vector3(0.0, 1.32, 0.0),
		func() -> int: return _current_preset,
		func() -> bool: return _sfx_on
	)
	_obs.connect("request_recall", _recall_submarine)
	_obs.connect("request_launch_and_challenge", func():
		if not bool(_sub.call("is_active")): _launch_submarine()
		_obs.call("start_challenge")
	)
	_obs.connect("request_toggle_view", func(): _sub.call("toggle_view_mode"))
	_obs.connect("request_toggle_lamp", func(): _sub.call("toggle_lamp"))
	_obs.connect("request_sonar", func(): _sub.call("trigger_sonar"))

	_build_ui()
	_apply_preset(cli_preset)
	_apply_viewpoint(cli_view)
	var arr_msg := WorldHub.consume_arrival_toast("abyss")
	if arr_msg != "": _show_toast(arr_msg)

	if _shot_special == "dome":
		_walker.place_at(Vector3(-3.4, HALL_Y, 5.4), 2.52)
		_cam_yaw = -0.44; _cam_pitch = 0.08; _cam_dist = 4.35
	elif _shot_special == "bar":
		_debug_brew = true; _brew_timer = 1.0
		_walker.place_at(Vector3(-3.0, HALL_Y, -3.5), -2.35)
		_walker.set_drink(DRINKS[2]["name"], DRINKS[2]["col"])
		_set_siphon_tint(DRINKS[2]["col"])
		_cam_yaw = 0.72; _cam_pitch = -0.02; _cam_dist = 2.75
	elif _shot_special == "skybridge":
		_walker.place_at(Vector3(0.2, DECK2_Y, -6.1), PI)
		_cam_yaw = 0.34; _cam_pitch = 0.02; _cam_dist = 3.25
	elif _shot_special == "bubble":
		_walker.sit_on(_seats[_seats.size() - 1]["pos"], _seats[_seats.size() - 1]["yaw"], _seats[_seats.size() - 1]["height"])
		_cam_yaw = -2.05; _cam_pitch = -0.10; _cam_dist = 2.25
	elif _shot_special == "periscope":
		_walker.place_at(_periscope_pt + Vector3(0.0, 0.0, 0.45), PI)
		_walker.set_first_person(true)
		_periscope_active = true
		_peri_yaw = 0.0; _peri_pitch = 0.06 # yaw=0 faces NORTH (-Z) straight at whale & shipwreck!
		_whale_angle = -1.55
		if _searchlight_overlay != null: _searchlight_overlay.visible = true
	elif _shot_special == "whale":
		_walker.place_at(Vector3(0.0, DECK2_Y, -6.0), PI)
		_whale_angle = -1.55
		_cam_yaw = 0.10; _cam_pitch = -0.22; _cam_dist = 3.25
	elif _shot_special == "shipwreck":
		_walker.place_at(Vector3(0.0, HALL_Y, -8.5), PI)
		_cam_yaw = 0.0; _cam_pitch = -0.02; _cam_dist = 2.25
	_cam_snap = true
	_update_camera(0.016)
	_refresh_status()
	if _hide_ui_cli:
		_hud_root.visible = false


# ---------- Helpers ----------

func _load_tex(fname: String) -> Texture2D:
	if _tex_cache.has(fname):
		return _tex_cache[fname]
	var tex: Texture2D = ResourceLoader.load(TEX_DIR + fname)
	_tex_cache[fname] = tex
	return tex


func _pbr_mat(key: String, alb: String, nrm: String, rgh: String, uv := Vector2.ONE, rough_val := 0.72, metal_val := 0.0, n_scale := 0.8, tint := Color.WHITE) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	if alb != "": m.albedo_texture = _load_tex(alb)
	if nrm != "":
		m.normal_enabled = true
		m.normal_texture = _load_tex(nrm)
		m.normal_scale = n_scale
	if rgh != "": m.roughness_texture = _load_tex(rgh)
	m.roughness = rough_val
	m.metallic = metal_val
	m.uv1_scale = Vector3(uv.x, uv.y, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_cache[key] = m
	return m


func _solid_mat(col: Color, rough := 0.65, metal := 0.0, emit := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.001:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


func _add_box(parent: Node, size: Vector3, pos: Vector3, mat: Material, cast_sh := true, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs := 16, cast_sh := true, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_quad_art(parent: Node, size: Vector2, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_point_light(parent: Node, pos: Vector3, col: Color, energy: float, rng_m: float, sh := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = 1.35
	l.shadow_enabled = sh
	l.set_meta("base_e", energy)
	parent.add_child(l)
	_lamp_lights.append(l)
	return l


# ---------- Environment & Presets ----------

func _setup_env() -> void:
	_world_env = WorldEnvironment.new()
	_env = Environment.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_curve = 0.25
	_sky_mat.ground_bottom_color = Color(0.01, 0.04, 0.10)
	_sky_mat.ground_horizon_color = Color(0.05, 0.14, 0.28)
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_exposure = 1.12
	_env.glow_enabled = true
	_env.glow_intensity = 0.48
	_env.glow_bloom = 0.18
	_env.glow_hdr_threshold = 1.15
	_env.ssao_enabled = true
	_env.ssao_radius = 1.05
	_env.ssao_intensity = 1.38
	_env.ssr_enabled = true
	_env.ssr_max_steps = 28
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.42
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.06
	_env.adjustment_saturation = 1.10
	_world_env.environment = _env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	_sun_light.shadow_enabled = true
	_sun_light.shadow_blur = 1.5
	_sun_light.directional_shadow_max_distance = 44.0
	add_child(_sun_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.rotation_degrees = Vector3(-35.0, -145.0, 0.0)
	_fill_light.shadow_enabled = false
	add_child(_fill_light)


func _apply_preset(idx: int) -> void:
	_current_preset = idx
	var p: Dictionary = PRESETS[idx]
	_sky_mat.sky_top_color = p["sky_top"]
	_sky_mat.sky_horizon_color = p["sky_hor"]
	_sun_light.light_color = p["sun_col"]
	_sun_light.light_energy = p["sun_energy"]
	_fill_light.light_color = p["fill_col"]
	_fill_light.light_energy = p["fill_energy"]
	_env.ambient_light_color = p["amb_col"]
	_env.ambient_light_energy = p["amb_energy"]
	_env.fog_light_color = p["fog_col"]
	_env.fog_density = p["fog_dens"]
	_env.tonemap_exposure = p["exposure"]
	var lmult: float = float(p["lamp_mult"])
	for l in _lamp_lights:
		l.light_energy = float(l.get_meta("base_e", l.light_energy)) * lmult
	if _caustic_mat != null: _caustic_mat.albedo_color = p["caustic_col"]
	if _water_surface_mat != null:
		_water_surface_mat.albedo_color = p["water_col"]
		_water_surface_mat.emission = Color(p["water_col"].r, p["water_col"].g, p["water_col"].b)
	for bm in _bio_glow_mats:
		bm.emission_energy_multiplier = float(p["bio_mult"])
	for i in range(_preset_btns.size()):
		_preset_btns[i].modulate = Color(0.68, 0.94, 1.0) if i == idx else Color(0.84, 0.86, 0.90)


# ---------- Deep Seabed, Sunken Shipwreck Ruins & Glowing Sea-Lily Garden ----------

func _build_seabed_shipwreck_and_ocean() -> void:
	var s := Node3D.new()
	s.name = "SeabedAndShipwreck"
	add_child(s)

	var seabed_m := _pbr_mat("seabed", "seabed_albedo.png", "seabed_normal.png", "seabed_rough.png", Vector2(14.0, 14.0), 0.90, 0.0, 1.35, Color(0.46, 0.62, 0.72))
	_add_cyl(s, 54.0, 54.0, 0.8, Vector3(0.0, -1.6, 0.0), seabed_m, 36, false)

	var rock_m := _pbr_mat("reef_rock", "seabed_albedo.png", "seabed_normal.png", "seabed_rough.png", Vector2(3.0, 3.0), 0.92, 0.0, 1.35, Color(0.28, 0.38, 0.48))
	var wreck_wood := _pbr_mat("wreck_wood", "teak_albedo.png", "teak_normal.png", "teak_rough.png", Vector2(2.0, 2.0), 0.88, 0.0, 0.85, Color(0.40, 0.36, 0.32))
	var coral_cols := [Color(0.20, 0.68, 0.78), Color(0.72, 0.36, 0.56), Color(0.28, 0.84, 0.68), Color(0.44, 0.56, 0.96)]

	# Layered organic basalt boulders & coral clusters strictly outside dome & South entry tunnel!
	for i in range(28):
		var a := float(i) * TAU / 28.0 + _rng.randf_range(-0.1, 0.1)
		var r := _rng.randf_range(16.0, 28.5)
		var px := cos(a) * r
		var pz := sin(a) * r
		var sx := _rng.randf_range(1.5, 3.4)
		var sz := _rng.randf_range(1.5, 3.4)
		var ry := _rng.randf_range(0.85, 2.5)
		var b_rad := maxf(sx, sz)
		if absf(px) < (4.5 + b_rad) and pz > (9.5 - b_rad) and pz < (20.8 + b_rad):
			continue
		# Keep the 5 deep-sea wonder corridors clear of random boulders
		var p2 := Vector2(px, pz)
		if p2.distance_to(Vector2(-11.8, -24.0)) < (8.5 + b_rad): continue
		if p2.distance_to(Vector2(-5.5, -20.5)) < (6.5 + b_rad): continue
		if p2.distance_to(Vector2(16.5, -13.5)) < (6.0 + b_rad): continue
		if p2.distance_to(Vector2(21.8, -19.2)) < (6.5 + b_rad): continue
		if p2.distance_to(Vector2(27.8, -24.4)) < (6.5 + b_rad): continue
		if p2.distance_to(Vector2(-20.5, 16.5)) < (9.5 + b_rad): continue
		if p2.distance_to(Vector2(19.5, 17.5)) < (10.5 + b_rad): continue
		if p2.distance_to(Vector2(9.8, -13.6)) < (3.6 + b_rad): continue
		if p2.distance_to(Vector2(0.0, -13.6)) < (4.0 + b_rad): continue
		var bld := MeshInstance3D.new()
		var bsm := SphereMesh.new()
		bsm.radius = 1.0; bsm.height = 2.0; bsm.radial_segments = 10; bsm.rings = 6
		bld.mesh = bsm; bld.material_override = rock_m
		bld.position = Vector3(px, -1.25 + ry * 0.45, pz)
		bld.scale = Vector3(sx, ry, sz)
		bld.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(bld)
		var pr: Array = get_meta("pending_rocks", [])
		pr.append({"pos": bld.position, "radii": bld.scale})
		set_meta("pending_rocks", pr)
		if i % 2 == 0:
			var cc: Color = coral_cols[i % coral_cols.size()]
			var cm := _solid_mat(cc, 0.68, 0.0, cc * 0.9, 1.0)
			_bio_glow_mats.append(cm)
			for ci in range(3):
				var ca := _rng.randf_range(0.0, TAU)
				_add_cyl(s, 0.08, 0.15, _rng.randf_range(0.6, 1.5), Vector3(px + cos(ca) * 0.7, -0.75 + ry * 0.72, pz + sin(ca) * 0.7), cm, 7, false, Vector3(_rng.randf_range(-24, 24), 0, _rng.randf_range(-24, 24)))

	# Record initial boulders into _expansion once _expansion exists (handled in _ready via metadata list)
	if not has_meta("pending_rocks"):
		set_meta("pending_rocks", [])
	# Sunken Victorian Shipwreck Ruins (North/North-West seabed, clearly visible through dome & 2F Periscope!)
	var wr := Node3D.new()
	wr.position = Vector3(-5.5, -0.85, -20.5)
	wr.rotation_degrees = Vector3(6.0, 26.0, -14.0)
	s.add_child(wr)
	_add_box(wr, Vector3(9.6, 1.6, 3.8), Vector3(0.0, 0.8, 0.0), wreck_wood, false) # weathered hull keel
	for rib_i in range(6):
		var rx := -3.8 + float(rib_i) * 1.5
		_add_box(wr, Vector3(0.28, 3.2, 0.34), Vector3(rx, 2.2, -1.7), wreck_wood, false, Vector3(-16.0, 0, 0))
		_add_box(wr, Vector3(0.28, 3.2, 0.34), Vector3(rx, 2.2, 1.7), wreck_wood, false, Vector3(16.0, 0, 0))
	# Broken tilted mainmast & crow's nest + weathered bowsprit
	_add_cyl(wr, 0.22, 0.32, 9.8, Vector3(-1.2, 5.2, 0.0), wreck_wood, 10, false, Vector3(0, 0, 22.0))
	_add_box(wr, Vector3(5.2, 0.24, 0.26), Vector3(-2.1, 7.6, 0.0), wreck_wood, false, Vector3(0, 0, -18.0))
	_add_cyl(wr, 0.14, 0.22, 5.4, Vector3(6.4, 2.1, 0.0), wreck_wood, 8, false, Vector3(0, 0, -72.0))

	# Ancient sunken stone archway on East seabed
	var ar := Node3D.new()
	ar.position = Vector3(16.5, -1.1, -13.5)
	ar.rotation_degrees = Vector3(0, -35.0, 0)
	s.add_child(ar)
	_add_box(ar, Vector3(1.2, 6.2, 1.2), Vector3(-2.6, 3.1, 0.0), rock_m, false)
	_add_box(ar, Vector3(1.2, 5.2, 1.2), Vector3(2.6, 2.6, 0.0), rock_m, false)
	_add_box(ar, Vector3(6.8, 1.1, 1.3), Vector3(0.0, 6.0, 0.0), rock_m, false, Vector3(0, 0, -6.0))

	# Swaying Bioluminescent Sea-Lily / Crinoid Garden ringing the shipwreck & North glass!
	var lily_colors := [Color(0.24, 0.90, 0.88), Color(0.54, 0.72, 1.0), Color(0.92, 0.56, 0.82)]
	for li in range(36):
		var la := -PI * 0.88 + float(li) * (PI * 0.76 / 35.0) + _rng.randf_range(-0.08, 0.08)
		var lr := _rng.randf_range(13.8, 19.5)
		var lnode := Node3D.new()
		lnode.position = Vector3(cos(la) * lr, -1.2, sin(la) * lr)
		var lcol: Color = lily_colors[li % lily_colors.size()]
		var lmat := _solid_mat(lcol, 0.55, 0.0, lcol, 1.25)
		_bio_glow_mats.append(lmat)
		var lh := _rng.randf_range(1.6, 3.6)
		_add_cyl(lnode, 0.04, 0.07, lh, Vector3(0.0, lh * 0.5, 0.0), rock_m, 6, false)
		var bloom := MeshInstance3D.new()
		var bsm := SphereMesh.new()
		bsm.radius = 0.28; bsm.height = 0.20; bsm.radial_segments = 8
		bloom.mesh = bsm; bloom.material_override = lmat
		bloom.position = Vector3(0.0, lh, 0.0)
		bloom.scale = Vector3(1.2, 0.55, 1.2)
		lnode.add_child(bloom)
		s.add_child(lnode)
		_sea_lilies.append({"node": lnode, "phase": _rng.randf_range(0.0, TAU)})

	# Rising deep-sea bubble columns outside dome & tunnel
	for bi in range(8):
		var ba := float(bi) * TAU / 8.0 + 0.35
		var bpx := cos(ba) * 14.0
		var bpz := sin(ba) * 14.0
		if absf(bpx) < 4.0 and bpz > 9.5 and bpz < 20.5:
			continue
		var bp := GPUParticles3D.new()
		bp.position = Vector3(bpx, -0.8, bpz)
		bp.amount = 30; bp.lifetime = 5.5; bp.preprocess = 3.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_radius = 0.55; pm.emission_ring_inner_radius = 0.1
		pm.direction = Vector3(0, 1, 0); pm.spread = 8.0; pm.gravity = Vector3(0, 0.55, 0)
		pm.initial_velocity_min = 1.6; pm.initial_velocity_max = 2.8
		bp.process_material = pm
		var sm := SphereMesh.new()
		sm.radius = 0.06; sm.height = 0.12
		var bmat := _solid_mat(Color(0.76, 0.94, 1.0, 0.44), 0.1, 0.0, Color(0.45, 0.82, 1.0), 0.65)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.material = bmat
		bp.draw_pass_1 = sm; bp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(bp)

	# Shimmering overhead ocean water surface
	_water_surface_mat = StandardMaterial3D.new()
	_water_surface_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water_surface_mat.albedo_color = Color(0.38, 0.42, 0.72, 0.44)
	_water_surface_mat.albedo_texture = _load_tex("caustics.png")
	_water_surface_mat.uv1_scale = Vector3(6.0, 6.0, 1.0)
	_water_surface_mat.emission_enabled = true
	_water_surface_mat.emission = Color(0.32, 0.46, 0.76)
	_water_surface_mat.emission_energy_multiplier = 0.65
	_water_surface_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_water_surface_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wmi := MeshInstance3D.new()
	var wpm := PlaneMesh.new()
	wpm.size = Vector2(110.0, 110.0)
	wmi.mesh = wpm; wmi.material_override = _water_surface_mat
	wmi.position = Vector3(0.0, 21.5, 0.0)
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(wmi)


# ---------- 1F Entry Glass Tunnel ----------

func _build_entry_tunnel() -> void:
	var t := Node3D.new()
	t.name = "EntryGlassTunnel"
	add_child(t)

	var teak_m := _pbr_mat("teak", "teak_albedo.png", "teak_normal.png", "teak_rough.png", Vector2(2.0, 5.0), 0.44, 0.04, 0.40)
	var brass_m := _solid_mat(Color(0.84, 0.66, 0.30), 0.28, 0.88)
	var iron_m := _solid_mat(Color(0.11, 0.14, 0.18), 0.42, 0.82)
	var glass_m := _solid_mat(Color(0.42, 0.72, 0.86, 0.16), 0.12, 0.08)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.cull_mode = BaseMaterial3D.CULL_DISABLED

	_add_box(t, Vector3(4.8, 0.32, 8.2), Vector3(0.0, -0.16, 14.9), teak_m, true)
	for sx in [-2.32, 2.32]:
		_add_box(t, Vector3(0.16, 0.12, 8.2), Vector3(sx, 0.06, 14.9), brass_m, false)

	for gz in [11.6, 13.4, 15.2, 17.0, 18.6]:
		var tm := TorusMesh.new()
		tm.inner_radius = 2.32; tm.outer_radius = 2.50; tm.rings = 28
		var arch := MeshInstance3D.new()
		arch.mesh = tm; arch.material_override = iron_m
		arch.position = Vector3(0.0, 1.35, gz); arch.rotation_degrees = Vector3(90, 0, 0)
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(arch)
		if gz < 18.2:
			for sx in [-2.18, 2.18]:
				_add_cyl(t, 0.08, 0.08, 0.16, Vector3(sx, 1.85, gz), _solid_mat(Color(1.0, 0.84, 0.50), 0.2, 0.0, Color(1.0, 0.68, 0.28), 3.4), 10, false)
				_add_point_light(t, Vector3(sx * 0.82, 1.88, gz), Color(1.0, 0.72, 0.38), 1.55, 6.0, false)

	var cy := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.40; cm.bottom_radius = 2.40; cm.height = 7.8; cm.radial_segments = 24
	cy.mesh = cm; cy.material_override = glass_m
	cy.position = Vector3(0.0, 1.35, 14.9); cy.rotation_degrees = Vector3(90, 0, 0)
	cy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(cy)
	_add_box(t, Vector3(5.2, 4.2, 0.30), Vector3(0.0, 2.0, 18.8), iron_m, false)

	_add_box(t, Vector3(1.5, 4.1, 0.36), Vector3(-1.95, 2.05, 11.05), iron_m)
	_add_box(t, Vector3(1.5, 4.1, 0.36), Vector3(1.95, 2.05, 11.05), iron_m)
	_add_box(t, Vector3(2.8, 1.15, 0.36), Vector3(0.0, 3.55, 11.05), iron_m)
	var crest_m := _pbr_mat("sign_crest", "sign_abyss_crest.png", "", "", Vector2.ONE, 0.38, 0.18)
	_add_box(t, Vector3(2.36, 0.62, 0.06), Vector3(0.0, 3.16, 11.30), brass_m, false)
	_add_quad_art(t, Vector2(2.26, 0.56), Vector3(0.0, 3.16, 11.34), crest_m)

	_entry_door_l = Node3D.new()
	_entry_door_l.position = Vector3(-1.22, 0.0, 11.05)
	add_child(_entry_door_l)
	_build_watertight_door_leaf(_entry_door_l, 0.61, 1.20, 2.95, brass_m, iron_m, glass_m, true)
	_entry_door_r = Node3D.new()
	_entry_door_r.position = Vector3(1.22, 0.0, 11.05)
	add_child(_entry_door_r)
	_build_watertight_door_leaf(_entry_door_r, -0.61, 1.20, 2.95, brass_m, iron_m, glass_m, false)


func _build_watertight_door_leaf(pivot: Node3D, cx: float, w: float, h: float, brass_m: Material, iron_m: Material, glass_m: Material, is_left: bool) -> void:
	_add_box(pivot, Vector3(w, 0.18, 0.12), Vector3(cx, 0.09, 0.0), iron_m)
	_add_box(pivot, Vector3(w, 0.18, 0.12), Vector3(cx, h - 0.09, 0.0), iron_m)
	_add_box(pivot, Vector3(0.14, h, 0.12), Vector3(cx - w * 0.44, h * 0.5, 0.0), brass_m)
	_add_box(pivot, Vector3(0.14, h, 0.12), Vector3(cx + w * 0.44, h * 0.5, 0.0), brass_m)
	_add_box(pivot, Vector3(w - 0.24, h - 0.34, 0.04), Vector3(cx, h * 0.5, 0.0), glass_m, false)
	var hx := cx + (0.36 if is_left else -0.36)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.08; tm.outer_radius = 0.11
	for sz in [-0.09, 0.09]:
		var hm := MeshInstance3D.new()
		hm.mesh = tm; hm.material_override = brass_m
		hm.position = Vector3(hx, 1.22, sz); hm.rotation_degrees = Vector3(90, 0, 0)
		pivot.add_child(hm)


# ---------- Grand Circular High-Drum Glass Conservatory Dome (NO 2F Seam!) ----------

func _build_glass_dome_hall() -> void:
	var d := Node3D.new()
	d.name = "ConservatoryDome"
	add_child(d)

	var floor_m := _pbr_mat("floor_mosaic", "floor_mosaic_albedo.png", "floor_mosaic_normal.png", "floor_mosaic_rough.png", Vector2(7.0, 7.0), 0.58, 0.04, 0.40)
	var brass_m := _solid_mat(Color(0.84, 0.66, 0.30), 0.28, 0.88)
	var iron_m := _solid_mat(Color(0.11, 0.14, 0.18), 0.42, 0.84)
	# Ultra-clear architectural conservatory glass (low alpha so zero milky blue fogline!)
	var glass_m := _solid_mat(Color(0.46, 0.78, 0.90, 0.07), 0.08, 0.06)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.cull_mode = BaseMaterial3D.CULL_DISABLED

	_add_cyl(d, HALL_R + 0.55, HALL_R + 0.85, 0.8, Vector3(0.0, -0.40, 0.0), floor_m, 40, true)
	for br in [4.2, 7.8, 11.0]:
		var tm := TorusMesh.new()
		tm.inner_radius = br - 0.06; tm.outer_radius = br + 0.06; tm.rings = 48
		var rm := MeshInstance3D.new()
		rm.mesh = tm; rm.material_override = brass_m; rm.position.y = 0.012
		rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(rm)

	_caustic_mat = StandardMaterial3D.new()
	_caustic_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_caustic_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_caustic_mat.albedo_color = Color(0.32, 0.74, 0.96, 0.24)
	_caustic_mat.albedo_texture = _load_tex("caustics.png")
	_caustic_mat.uv1_scale = Vector3(5.0, 5.0, 1.0)
	_caustic_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cmesh := MeshInstance3D.new()
	var cpm := CylinderMesh.new()
	cpm.top_radius = HALL_R - 0.3; cpm.bottom_radius = HALL_R - 0.3; cpm.height = 0.01; cpm.radial_segments = 36
	cmesh.mesh = cpm; cmesh.material_override = _caustic_mat; cmesh.position.y = 0.016
	cmesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(cmesh)

	# Full-height 7.45m drum -> ZERO seam anywhere near 2nd-floor skybridge or loungers!
	var drum_mi := MeshInstance3D.new()
	var dcm := CylinderMesh.new()
	dcm.top_radius = HALL_R + 0.06; dcm.bottom_radius = HALL_R + 0.06
	dcm.height = DRUM_H; dcm.radial_segments = 36; dcm.cap_top = false; dcm.cap_bottom = false
	drum_mi.mesh = dcm; drum_mi.material_override = glass_m; drum_mi.position.y = DRUM_H * 0.5
	drum_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(drum_mi)

	var dome_mi := MeshInstance3D.new()
	var dsm := SphereMesh.new()
	dsm.radius = HALL_R + 0.06; dsm.height = (HALL_R + 0.06) * 2.0
	dsm.radial_segments = 36; dsm.rings = 16; dsm.is_hemisphere = true
	dome_mi.mesh = dsm; dome_mi.material_override = glass_m
	dome_mi.position.y = DRUM_H; dome_mi.scale = Vector3(1.0, 0.68, 1.0)
	dome_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(dome_mi)

	# 16 Soaring Vertical Pillars rotated +11.25 deg so doors sit symmetrically between ribs
	for i in range(16):
		var a := (float(i) + 0.5) * TAU / 16.0
		var rib_root := Node3D.new()
		rib_root.rotation.y = a
		d.add_child(rib_root)
		_add_box(rib_root, Vector3(0.20, DRUM_H, 0.24), Vector3(HALL_R, DRUM_H * 0.5, 0.0), brass_m if i % 2 == 0 else iron_m, false)
		for seg in range(7):
			var t0 := float(seg) / 7.0 * (PI * 0.48)
			var t1 := float(seg + 1) / 7.0 * (PI * 0.48)
			var tm_mid := (t0 + t1) * 0.5
			var px := cos(tm_mid) * HALL_R
			var py := DRUM_H + sin(tm_mid) * HALL_R * 0.68
			var seg_len := (t1 - t0) * HALL_R * 0.94
			_add_box(rib_root, Vector3(0.16, seg_len, 0.22), Vector3(px, py, 0.0), iron_m, false, Vector3(0, 0, rad_to_deg(tm_mid) + 12.0))
		if i % 4 == 2:
			var lx := cos(a) * 8.2
			var lz := sin(a) * 8.2
			_add_cyl(d, 0.02, 0.02, 6.2, Vector3(lx, 9.2, lz), brass_m, 6, false)
			_add_cyl(d, 0.16, 0.22, 0.28, Vector3(lx, 6.05, lz), _solid_mat(Color(1.0, 0.86, 0.52), 0.18, 0.0, Color(1.0, 0.72, 0.30), 3.6), 10, false)
			_add_point_light(d, Vector3(lx, 5.8, lz), Color(1.0, 0.76, 0.42), 2.9, 13.5, false)

	# Upper horizontal rings strictly ABOVE 2F headroom (y >= 7.45m!)
	for h_cfg in [{"r": HALL_R, "y": DRUM_H, "m": brass_m}, {"r": HALL_R * cos(0.55), "y": DRUM_H + sin(0.55) * HALL_R * 0.68, "m": iron_m}, {"r": HALL_R * cos(1.05), "y": DRUM_H + sin(1.05) * HALL_R * 0.68, "m": brass_m}]:
		var rr: float = float(h_cfg["r"])
		var htm := TorusMesh.new()
		htm.inner_radius = rr - 0.09; htm.outer_radius = rr + 0.09; htm.rings = 40
		var hm := MeshInstance3D.new()
		hm.mesh = htm; hm.material_override = h_cfg["m"]; hm.position.y = float(h_cfg["y"])
		hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(hm)

	for i in range(24):
		var a := float(i) * TAU / 24.0
		var wx := cos(a) * (HALL_R - 0.10)
		var wz := sin(a) * (HALL_R - 0.10)
		if wz > 9.6 and absf(wx) < 2.6:
			continue
		_add_box(d, Vector3(0.32, 0.62, 3.05), Vector3(wx, 0.31, wz), iron_m, false, Vector3(0, -rad_to_deg(a), 0))


# ---------- Hero Landmark: Giant Cylindrical Glowing Jellyfish Bio-Tower ----------

func _build_jellyfish_biotower() -> void:
	var jt := Node3D.new()
	jt.name = "JellyfishBioTower"
	add_child(jt)

	var stone_m := _pbr_mat("tower_stone", "floor_mosaic_albedo.png", "floor_mosaic_normal.png", "floor_mosaic_rough.png", Vector2(2.0, 1.0), 0.54, 0.04, 0.42)
	var brass_m := _solid_mat(Color(0.86, 0.68, 0.32), 0.26, 0.90)
	var soil_m := _solid_mat(Color(0.12, 0.11, 0.10), 0.96, 0.0)
	var water_col := _solid_mat(Color(0.08, 0.44, 0.68, 0.28), 0.08, 0.05, Color(0.12, 0.58, 0.86), 0.45)
	water_col.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_col.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Base lush circular fern planter skirt wrapping the glowing tank (r = 2.45..3.35)
	_add_cyl(jt, 3.35, 3.42, 0.44, Vector3(0.0, 0.22, 0.0), stone_m, 32, true)
	_add_cyl(jt, 3.12, 3.12, 0.46, Vector3(0.0, 0.23, 0.0), soil_m, 28, false)
	var rim_tm := TorusMesh.new()
	rim_tm.inner_radius = 3.24; rim_tm.outer_radius = 3.44; rim_tm.rings = 36
	var rm := MeshInstance3D.new()
	rm.mesh = rim_tm; rm.material_override = brass_m; rm.position.y = 0.45
	jt.add_child(rm)

	# Glowing 7.45m tall crystal cylinder column soaring through 2F open skybridge!
	var col_r := 2.25
	var col_h := 7.45
	_add_cyl(jt, col_r, col_r, col_h, Vector3(0.0, 0.44 + col_h * 0.5, 0.0), water_col, 28, false)
	# Brass vertical column mullions & observation rings
	for i in range(8):
		var a := float(i) * TAU / 8.0
		_add_cyl(jt, 0.055, 0.055, col_h, Vector3(cos(a) * (col_r + 0.06), 0.44 + col_h * 0.5, sin(a) * (col_r + 0.06)), brass_m, 8, false)
	for ry in [0.46, 2.8, 5.2, 7.88]:
		var btm := TorusMesh.new()
		btm.inner_radius = col_r; btm.outer_radius = col_r + 0.14; btm.rings = 36
		var rmi := MeshInstance3D.new()
		rmi.mesh = btm; rmi.material_override = brass_m; rmi.position.y = ry
		jt.add_child(rmi)

	# Ambient glowing cyan & lavender uplights bathing the jellyfish column
	_add_point_light(jt, Vector3(0.0, 2.2, 0.0), Color(0.28, 0.86, 1.0), 3.4, 11.0, false)
	_add_point_light(jt, Vector3(0.0, 6.2, 0.0), Color(0.56, 0.62, 1.0), 2.8, 10.5, false)

	# Internal rising bubble column
	var bp := GPUParticles3D.new()
	bp.position = Vector3(0.0, 0.6, 0.0)
	bp.amount = 65; bp.lifetime = 4.6; bp.preprocess = 3.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_radius = 1.65; pm.emission_ring_inner_radius = 0.25
	pm.direction = Vector3(0, 1, 0); pm.spread = 4.0; pm.gravity = Vector3(0, 0.4, 0)
	pm.initial_velocity_min = 1.1; pm.initial_velocity_max = 2.0
	bp.process_material = pm
	var bsm := SphereMesh.new()
	bsm.radius = 0.036; bsm.height = 0.072
	bsm.material = _solid_mat(Color(0.84, 0.96, 1.0, 0.68), 0.1, 0.0, Color(0.56, 0.90, 1.0), 1.4)
	bp.draw_pass_1 = bsm; bp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jt.add_child(bp)

	# 14 Pulsing Bioluminescent Jellyfish drifting inside the Bio-Tower!
	var j_cols := [Color(0.32, 0.94, 1.0), Color(0.76, 0.56, 1.0), Color(1.0, 0.58, 0.78), Color(0.42, 1.0, 0.82)]
	for ji in range(14):
		var col: Color = j_cols[ji % j_cols.size()]
		var jn := _create_jellyfish(col, _rng.randf_range(0.55, 0.95))
		jt.add_child(jn)
		_tower_jellies.append({
			"node": jn,
			"r": _rng.randf_range(0.35, 1.55),
			"angle": _rng.randf_range(0.0, TAU),
			"speed": _rng.randf_range(0.18, 0.36) * (1.0 if ji % 2 == 0 else -1.0),
			"base_y": _rng.randf_range(1.2, 6.9),
			"phase": _rng.randf_range(0.0, TAU),
		})

	# Delicate curved fern fronds & glowing moss tufts ringing the tower base!
	var fern_m := StandardMaterial3D.new()
	fern_m.albedo_texture = _load_tex("fern_frond.png")
	fern_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fern_m.alpha_scissor_threshold = 0.45
	fern_m.cull_mode = BaseMaterial3D.CULL_DISABLED; fern_m.roughness = 0.72
	for fi in range(28):
		var fa := float(fi) * TAU / 28.0
		var fr := _rng.randf_range(2.55, 3.05)
		var qm := QuadMesh.new()
		var fh := _rng.randf_range(0.85, 1.38)
		qm.size = Vector2(fh * 0.54, fh)
		var fm := MeshInstance3D.new()
		fm.mesh = qm; fm.material_override = fern_m
		fm.position = Vector3(cos(fa) * fr, 0.44 + fh * 0.34, sin(fa) * fr)
		fm.rotation_degrees = Vector3(_rng.randf_range(-34, -18), -rad_to_deg(fa) + 90.0, 0.0)
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jt.add_child(fm)


func _create_jellyfish(col: Color, sc: float) -> Node3D:
	var jn := Node3D.new()
	jn.scale = Vector3.ONE * sc
	var bm := _solid_mat(Color(col.r, col.g, col.b, 0.62), 0.14, 0.0, col, 1.25)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bio_glow_mats.append(bm)
	var bell := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.30; sm.height = 0.34; sm.radial_segments = 14; sm.rings = 8; sm.is_hemisphere = true
	bell.mesh = sm; bell.material_override = bm
	bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jn.add_child(bell)
	# Trailing delicate luminous tentacles
	for ti in range(5):
		var ta := float(ti) * TAU / 5.0
		var tr := 0.12 if ti > 0 else 0.0
		_add_cyl(jn, 0.012, 0.004, 0.85 + (0.2 if ti == 0 else 0.0), Vector3(cos(ta) * tr, -0.44, sin(ta) * tr), bm, 6, false)
	return jn


# ---------- Compact Circular Victorian Brass Siphon Coffee Island ----------

func _build_circular_siphon_bar() -> void:
	var b := Node3D.new()
	b.name = "CircularSiphonBar"
	b.position = _bar_center
	add_child(b)

	var teak_m := _pbr_mat("bar_teak", "teak_albedo.png", "teak_normal.png", "teak_rough.png", Vector2(2.0, 1.0), 0.40, 0.04, 0.38)
	var marble_m := _solid_mat(Color(0.88, 0.90, 0.90), 0.24, 0.04)
	var brass_m := _solid_mat(Color(0.86, 0.68, 0.32), 0.24, 0.90)
	var glass_m := _solid_mat(Color(0.82, 0.94, 1.0, 0.34), 0.08, 0.18)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var velvet_m := _solid_mat(Color(0.10, 0.36, 0.46), 0.88, 0.02)

	_siphon_liq_mat = _solid_mat(Color(0.28, 0.16, 0.10), 0.12, 0.06, Color(0.55, 0.34, 0.18), 0.85)
	_siphon_stream_mat = _solid_mat(Color(0.28, 0.16, 0.10, 0.92), 0.10, 0.05, Color(0.60, 0.38, 0.22), 1.45)
	_siphon_stream_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Sleek round café kiosk island (completely different silhouette from rectangular manor bar!)
	_add_cyl(b, 1.38, 1.44, 0.98, Vector3(0, 0.49, 0), teak_m, 24, true)
	_add_cyl(b, 1.56, 1.52, 0.09, Vector3(0, 1.02, 0), marble_m, 24, true)
	var ftm := TorusMesh.new()
	ftm.inner_radius = 1.48; ftm.outer_radius = 1.56; ftm.rings = 28
	var fr := MeshInstance3D.new()
	fr.mesh = ftm; fr.material_override = brass_m; fr.position.y = 0.22
	b.add_child(fr)

	# Glowing central Brass-and-Glass Siphon Brewer atop the island
	var sp := Vector3(0.0, 1.06, 0.0)
	_add_cyl(b, 0.36, 0.40, 0.06, sp + Vector3(0, 0.03, 0), brass_m, 18, false)
	for sx in [-0.22, 0.22]:
		_add_cyl(b, 0.028, 0.028, 0.88, sp + Vector3(sx, 0.48, 0), brass_m, 10, false)
	_add_box(b, Vector3(0.56, 0.045, 0.045), sp + Vector3(0, 0.88, 0), brass_m, false)
	var globe := MeshInstance3D.new()
	var gsm := SphereMesh.new()
	gsm.radius = 0.18; gsm.height = 0.34
	globe.mesh = gsm; globe.material_override = glass_m; globe.position = sp + Vector3(0, 0.66, 0)
	b.add_child(globe)
	var core := MeshInstance3D.new()
	var csm := SphereMesh.new()
	csm.radius = 0.145; csm.height = 0.20
	core.mesh = csm; core.material_override = _siphon_liq_mat; core.position = sp + Vector3(0, 0.60, 0)
	b.add_child(core)
	_add_cyl(b, 0.056, 0.048, 0.18, sp + Vector3(0, 0.15, 0), glass_m, 14, false)
	_add_cyl(b, 0.050, 0.044, 0.11, sp + Vector3(0, 0.12, 0), _siphon_liq_mat, 14, false)

	_siphon_stream = MeshInstance3D.new()
	var stm := CylinderMesh.new()
	stm.top_radius = 0.011; stm.bottom_radius = 0.016; stm.height = 0.32
	_siphon_stream.mesh = stm; _siphon_stream.material_override = _siphon_stream_mat
	_siphon_stream.position = sp + Vector3(0, 0.36, 0); _siphon_stream.visible = false
	b.add_child(_siphon_stream)
	_siphon_light = _add_point_light(b, sp + Vector3(0, 0.72, 0.35), Color(1.0, 0.78, 0.42), 2.8, 7.5, false)

	# 4 radial sittable stools encircling the round island!
	for i in range(4):
		var a := float(i) * PI * 0.5 + PI * 0.25
		var local_sp := Vector3(cos(a) * 1.98, 0.0, sin(a) * 1.98)
		_add_cyl(b, 0.18, 0.24, 0.04, local_sp + Vector3(0, 0.02, 0), brass_m, 12, false)
		_add_cyl(b, 0.036, 0.036, 0.60, local_sp + Vector3(0, 0.32, 0), brass_m, 10, false)
		_add_cyl(b, 0.22, 0.21, 0.10, local_sp + Vector3(0, 0.64, 0), velvet_m, 14, true)
		var face_yaw := atan2(-local_sp.x, -local_sp.z)
		_seats.append({"pos": _bar_center + local_sp, "yaw": face_yaw, "height": 0.64, "label": "虹吸圆吧高脚椅"})

	# Crisp QuadMesh standing café menu board angled toward center
	var menu_m := _pbr_mat("sign_menu", "sign_tidal_menu.png", "", "", Vector2.ONE, 0.36, 0.10)
	var mroot := Node3D.new()
	mroot.position = Vector3(-1.55, 1.92, -1.55)
	mroot.rotation_degrees = Vector3(0.0, 42.0, 0.0)
	b.add_child(mroot)
	_add_box(mroot, Vector3(1.64, 1.12, 0.07), Vector3.ZERO, brass_m, false)
	_add_quad_art(mroot, Vector2(1.52, 1.02), Vector3(0.0, 0.0, 0.042), menu_m)
	_add_cyl(b, 0.035, 0.035, 1.55, Vector3(-1.55, 0.78, -1.55), brass_m, 8, false)


# ---------- East-Side Single-Sweep Brass Spiral Staircase ----------

func _build_spiral_staircase() -> void:
	var s := Node3D.new()
	s.name = "BrassSpiralStaircase"
	add_child(s)

	var teak_m := _pbr_mat("stair_teak", "teak_albedo.png", "teak_normal.png", "teak_rough.png", Vector2(2.0, 1.0), 0.40, 0.04, 0.36)
	var brass_m := _solid_mat(Color(0.84, 0.66, 0.30), 0.28, 0.88)
	var iron_m := _solid_mat(Color(0.11, 0.14, 0.18), 0.42, 0.84)

	_add_cyl(s, 0.22, 0.26, DECK2_Y + 0.98, Vector3(STAIR_CX, (DECK2_Y + 0.98) * 0.5, STAIR_CZ), brass_m, 16, true)
	var steps := 24
	var rise := DECK2_Y / float(steps)
	for i in range(steps):
		var a := float(i) * (STAIR_SWEEP / float(steps))
		var sy := rise * float(i + 1)
		var sn := Node3D.new()
		sn.position = Vector3(STAIR_CX, sy, STAIR_CZ)
		sn.rotation.y = -a
		s.add_child(sn)
		var r_mid := (STAIR_R_IN + STAIR_R_OUT) * 0.5
		var span := STAIR_R_OUT - STAIR_R_IN
		_add_box(sn, Vector3(span, 0.075, 0.44), Vector3(r_mid, -0.038, 0.0), teak_m, true)
		_add_box(sn, Vector3(span, 0.025, 0.04), Vector3(r_mid, 0.005, 0.20), brass_m, false)
		_add_cyl(sn, 0.022, 0.024, 0.98, Vector3(STAIR_R_OUT - 0.06, 0.49, 0.12), iron_m, 8, false)
		if i < steps - 1:
			_add_box(sn, Vector3(0.062, 0.052, 0.58), Vector3(STAIR_R_OUT - 0.06, 0.98 + rise * 0.5, 0.22), brass_m, false, Vector3(-rad_to_deg(atan2(rise, 0.50)), 0, 0))
	_add_point_light(s, Vector3(STAIR_CX - 1.5, 1.4, STAIR_CZ + 0.5), Color(1.0, 0.76, 0.42), 2.1, 7.2, false)


# ---------- 2F Open 240° Circular Botanical Skybridge, Hanging Baskets, Bubble Pod & Consoles ----------

func _build_2f_skybridge_and_bubble_pod() -> void:
	var f2 := Node3D.new()
	f2.name = "CircularSkybridge2F"
	add_child(f2)

	var teak_m := _pbr_mat("sky_teak", "teak_albedo.png", "teak_normal.png", "teak_rough.png", Vector2(2.0, 1.0), 0.42, 0.04, 0.36)
	var brass_m := _solid_mat(Color(0.86, 0.68, 0.32), 0.26, 0.88)
	var iron_m := _solid_mat(Color(0.11, 0.14, 0.18), 0.42, 0.84)
	var pod_glass := _solid_mat(Color(0.46, 0.84, 0.96, 0.18), 0.08, 0.08)
	pod_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pod_glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Build sweeping 240° curved skybridge arc (angles 0.22 -> -PI - 0.20, spanning East stair landing -> North console -> West bubble pod!)
	var segs := 28
	var a_start := 0.24 # slightly south of +X right next to spiral stair landing at z=1.65!
	var a_end := -PI - 0.24 # sweeps counter-clockwise over -Z (North) down past -X (West)!
	var r_mid := (SKY_R_IN + SKY_R_OUT) * 0.5
	var width := SKY_R_OUT - SKY_R_IN
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a := lerpf(a_start, a_end, (t0 + t1) * 0.5)
		var arc_len := absf(a_end - a_start) / float(segs) * SKY_R_OUT * 1.06
		var seg_node := Node3D.new()
		seg_node.position = Vector3(cos(a) * r_mid, DECK2_Y - 0.12, sin(a) * r_mid)
		seg_node.rotation.y = -a
		f2.add_child(seg_node)
		# Teak deck plank slab
		_add_box(seg_node, Vector3(width, 0.24, arc_len), Vector3.ZERO, teak_m, true)
		# Inner & outer brass handrails & slim wrought-iron balusters
		_add_box(seg_node, Vector3(0.08, 0.08, arc_len + 0.04), Vector3(-width * 0.5 + 0.08, 1.06, 0.0), brass_m, false)
		_add_box(seg_node, Vector3(0.08, 0.08, arc_len + 0.04), Vector3(width * 0.5 - 0.08, 1.06, 0.0), brass_m, false)
		if i % 2 == 0:
			_add_cyl(seg_node, 0.024, 0.024, 0.96, Vector3(-width * 0.5 + 0.08, 0.58, 0.0), iron_m, 6, false)
			_add_cyl(seg_node, 0.024, 0.024, 0.96, Vector3(width * 0.5 - 0.08, 0.58, 0.0), iron_m, 6, false)
		# Graceful support columns down to 1F floor every 7 segments
		if i % 7 == 0:
			_add_cyl(f2, 0.10, 0.12, DECK2_Y, Vector3(cos(a) * (r_mid + 0.65), DECK2_Y * 0.5, sin(a) * (r_mid + 0.65)), iron_m, 10, true)

	# Hanging Botanical Planter Baskets suspended from upper dome ring above the skybridge!
	var fern_m := StandardMaterial3D.new()
	fern_m.albedo_texture = _load_tex("fern_frond.png")
	fern_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fern_m.alpha_scissor_threshold = 0.45; fern_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for hi in range(6):
		var ha := -0.4 - float(hi) * 0.48
		var hp := Vector3(cos(ha) * 6.0, DECK2_Y + 2.85, sin(ha) * 6.0)
		_add_cyl(f2, 0.015, 0.015, 2.5, hp + Vector3(0, 1.25, 0), brass_m, 6, false)
		_add_cyl(f2, 0.40, 0.24, 0.28, hp, brass_m, 12, false)
		for fi in range(6):
			var fa := float(fi) * TAU / 6.0
			var fm := MeshInstance3D.new()
			var qm := QuadMesh.new(); qm.size = Vector2(0.42, 0.85)
			fm.mesh = qm; fm.material_override = fern_m
			fm.position = hp + Vector3(cos(fa) * 0.28, -0.18, sin(fa) * 0.28)
			fm.rotation_degrees = Vector3(135.0, -rad_to_deg(fa) + 90.0, 0.0)
			f2.add_child(fm)

	# 2F West Glass Bubble Lounge Pod + Glowing Round Beanbag Loungers!
	var bp := Vector3(-6.05, DECK2_Y, 0.0)
	var bubble := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 2.05; bsm.height = 3.2; bsm.radial_segments = 24; bsm.rings = 12; bsm.is_hemisphere = true
	bubble.mesh = bsm; bubble.material_override = pod_glass
	bubble.position = bp + Vector3(0.0, 0.02, 0.0)
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f2.add_child(bubble)
	var b_rim := TorusMesh.new()
	b_rim.inner_radius = 1.98; b_rim.outer_radius = 2.08; b_rim.rings = 32
	var brm := MeshInstance3D.new()
	brm.mesh = b_rim; brm.material_override = brass_m; brm.position = bp + Vector3(0, 0.05, 0)
	f2.add_child(brm)
	# Two cozy glowing beanbag loungers (sittable!)
	var bag_col := _solid_mat(Color(0.20, 0.72, 0.78), 0.78, 0.0, Color(0.14, 0.62, 0.74), 0.45)
	_bio_glow_mats.append(bag_col)
	for lz in [-0.72, 0.72]:
		var bg := MeshInstance3D.new()
		var gsm := SphereMesh.new(); gsm.radius = 0.52; gsm.height = 0.68
		bg.mesh = gsm; bg.material_override = bag_col
		bg.position = bp + Vector3(0.0, 0.24, lz)
		bg.scale = Vector3(1.1, 0.72, 1.0)
		f2.add_child(bg)
		_seats.append({"pos": bp + Vector3(0.0, 0.0, lz), "yaw": -PI * 0.5, "height": 0.42, "label": "发光气泡懒人沙发"})
	_add_point_light(f2, bp + Vector3(0.0, 1.45, 0.0), Color(0.56, 0.92, 1.0), 1.9, 6.2, false)

	# 2F North Interactive Console: Brass Deep-Sea Periscope & Ship's Helm Wheel!
	# 1. Periscope (-1.35, DECK2_Y, -6.35)
	_add_cyl(f2, 0.14, 0.22, 1.32, _periscope_pt + Vector3(0, 0.66, 0), brass_m, 14, true)
	_add_box(f2, Vector3(0.46, 0.18, 0.28), _periscope_pt + Vector3(0, 1.38, -0.04), iron_m, false)
	_add_cyl(f2, 0.08, 0.08, 0.18, _periscope_pt + Vector3(-0.14, 1.38, 0.12), brass_m, 10, false, Vector3(90, 0, 0))
	_add_cyl(f2, 0.08, 0.08, 0.18, _periscope_pt + Vector3(0.14, 1.38, 0.12), brass_m, 10, false, Vector3(90, 0, 0))

	# 2. Ship's Helm Wheel (+1.35, DECK2_Y, -6.35) sweeping twin exterior searchlights!
	_add_box(f2, Vector3(0.46, 1.05, 0.36), _helm_pt + Vector3(0, 0.52, 0), iron_m, true)
	_helm_wheel = Node3D.new()
	_helm_wheel.position = _helm_pt + Vector3(0, 1.12, 0.24)
	f2.add_child(_helm_wheel)
	var htm := TorusMesh.new()
	htm.inner_radius = 0.42; htm.outer_radius = 0.47; htm.rings = 24
	var hrm := MeshInstance3D.new()
	hrm.mesh = htm; hrm.material_override = brass_m; hrm.rotation_degrees = Vector3(90, 0, 0)
	_helm_wheel.add_child(hrm)
	for sp_i in range(8):
		var sa := float(sp_i) * TAU / 8.0
		_add_cyl(_helm_wheel, 0.025, 0.025, 1.12, Vector3.ZERO, brass_m, 8, false, Vector3(0, 0, rad_to_deg(sa)))
	# Soft warm overhead console lamp so player stands clearly visible through North glass (「隔窗对望」!)
	_add_point_light(f2, _helm_pt + Vector3(0.0, 1.95, 0.68), Color(1.0, 0.88, 0.68), 2.6, 5.5, false)


# ---------- Twin Articulated Exterior Searchlights & Volumetric Beams ----------

func _build_exterior_searchlights() -> void:
	var sl := Node3D.new()
	sl.name = "ExteriorSearchlights"
	add_child(sl)

	var brass_m := _solid_mat(Color(0.84, 0.66, 0.30), 0.28, 0.88)
	# Soft volumetric Fresnel cone shader (strictly NaN-safe: no pow(0, e)!)
	var sl_sh := Shader.new()
	sl_sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(0.68, 0.94, 1.0, 0.16);
varying float v_t;
void vertex() {
	v_t = clamp((12.0 - VERTEX.y) / 24.0, 0.0, 1.0);
}
void fragment() {
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.001, 1.0);
	float edge = ndv * ndv * smoothstep(0.05, 0.35, ndv);
	float inv_t = clamp(1.0 - v_t, 0.0, 1.0);
	float len_fade = inv_t * inv_t * smoothstep(0.0, 0.10, v_t) * smoothstep(0.0, 0.18, inv_t);
	ALBEDO = beam_color.rgb;
	ALPHA = clamp(beam_color.a * edge * len_fade, 0.0, 0.42);
}
"""
	var cone_m := ShaderMaterial.new()
	cone_m.shader = sl_sh
	cone_m.set_shader_parameter("beam_color", Color(0.66, 0.94, 1.0, 0.16))

	for sx in [-8.2, 8.2]:
		var piv := Node3D.new()
		piv.position = Vector3(sx, 6.2, -9.2)
		sl.add_child(piv)
		_add_cyl(piv, 0.36, 0.26, 0.68, Vector3(0, 0, -0.25), brass_m, 14, false, Vector3(90, 0, 0))
		# Soft additive volumetric beam shaft sweeping straight into deep ocean!
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.36; cm.bottom_radius = 3.8; cm.height = 24.0; cm.radial_segments = 28
		cm.cap_top = false; cm.cap_bottom = false
		cone.mesh = cm; cone.material_override = cone_m
		cone.position = Vector3(0, -1.6, -12.2)
		cone.rotation_degrees = Vector3(82.0, 0, 0)
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(cone)
		# Real SpotLight3D illuminating shipwreck & sea-lilies!
		var sp := SpotLight3D.new()
		sp.light_color = Color(0.72, 0.94, 1.0)
		sp.light_energy = 8.5
		sp.spot_range = 34.0
		sp.spot_angle = 22.0
		sp.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
		piv.add_child(sp)
		_searchlight_pivots.append(piv)


# ---------- Deep-Sea Ecology: Giant Whale, Exterior Jellyfish, Fish, Manta Rays ----------

func _build_marine_life() -> void:
	var ml := Node3D.new()
	ml.name = "MarineLife"
	add_child(ml)

	# 1. GIANT GLIDING HUMPBACK WHALE (r = 25m, y = 11.4m, clearly outside dome & visible in sky + Periscope!)
	var w_top := _solid_mat(Color(0.08, 0.16, 0.28), 0.44, 0.08, Color(0.14, 0.38, 0.62), 0.28)
	var w_belly := _solid_mat(Color(0.56, 0.68, 0.78), 0.60, 0.02)
	_whale_root = Node3D.new()
	_whale_root.scale = Vector3.ONE * 1.15
	ml.add_child(_whale_root)
	var wb := MeshInstance3D.new()
	var wbm := SphereMesh.new(); wbm.radius = 2.0; wbm.height = 12.0; wbm.radial_segments = 16; wbm.rings = 10
	wb.mesh = wbm; wb.material_override = w_top
	wb.rotation_degrees = Vector3(90, 0, 0); wb.scale = Vector3(1.1, 1.1, 0.85)
	_whale_root.add_child(wb)
	var wbel := MeshInstance3D.new()
	wbel.mesh = wbm; wbel.material_override = w_belly
	wbel.position.y = -0.45; wbel.rotation_degrees = Vector3(90, 0, 0); wbel.scale = Vector3(0.95, 1.0, 0.55)
	_whale_root.add_child(wbel)
	# Tapered sweeping organic pectoral whale flippers
	for side in [-1.0, 1.0]:
		var flp := MeshInstance3D.new()
		var fsm := SphereMesh.new(); fsm.radius = 1.0; fsm.height = 2.0; fsm.radial_segments = 12; fsm.rings = 6
		flp.mesh = fsm; flp.material_override = w_top
		flp.position = Vector3(side * 3.15, -0.55, 1.35)
		flp.rotation_degrees = Vector3(0.0, side * 26.0, side * -12.0)
		flp.scale = Vector3(2.8, 0.11, 0.72)
		_whale_root.add_child(flp)
	# Articulated tail peduncle + sleek curved horizontal fluke tail!
	_whale_fluke = Node3D.new()
	_whale_fluke.position = Vector3(0.0, 0.0, -5.8)
	_add_cyl(_whale_fluke, 0.55, 1.25, 3.8, Vector3(0, 0, -1.6), w_top, 10, false, Vector3(90, 0, 0))
	var flk := MeshInstance3D.new()
	var flkm := SphereMesh.new(); flkm.radius = 1.0; flkm.height = 2.0; flkm.radial_segments = 12; flkm.rings = 6
	flk.mesh = flkm; flk.material_override = w_top
	flk.position = Vector3(0.0, 0.0, -3.55)
	flk.scale = Vector3(3.15, 0.09, 0.92)
	_whale_fluke.add_child(flk)
	_whale_root.add_child(_whale_fluke)

	# 2. 20 Exterior Pulsing Bioluminescent Jellyfish strictly outside glass drum (r = 14..20m!)
	var j_cols := [Color(0.32, 0.94, 1.0), Color(0.76, 0.56, 1.0), Color(1.0, 0.58, 0.78)]
	for ji in range(20):
		var jn := _create_jellyfish(j_cols[ji % j_cols.size()], _rng.randf_range(1.15, 1.95))
		ml.add_child(jn)
		_ext_jellies.append({
			"node": jn,
			"r": _rng.randf_range(14.0, 20.5),
			"angle": _rng.randf_range(0.0, TAU),
			"speed": _rng.randf_range(0.04, 0.09) * (1.0 if ji % 2 == 0 else -1.0),
			"base_y": _rng.randf_range(2.4, 10.5),
			"phase": _rng.randf_range(0.0, TAU),
		})

	# 3. 72 Sleek Silver-Cyan Schooling Fish (r = 13.8..18.8)
	var fish_mat := _solid_mat(Color(0.56, 0.80, 0.94), 0.28, 0.30, Color(0.20, 0.56, 0.78), 0.38)
	_bio_glow_mats.append(fish_mat)
	var fish_body_m := SphereMesh.new(); fish_body_m.radius = 0.085; fish_body_m.height = 0.34; fish_body_m.radial_segments = 8; fish_body_m.rings = 5
	var tail_m := BoxMesh.new(); tail_m.size = Vector3(0.016, 0.16, 0.14)
	for s_idx in range(3):
		var base_r := 13.8 + float(s_idx) * 2.1
		var base_y := 2.2 + float(s_idx) * 2.6
		var speed := (0.14 + float(s_idx) * 0.04) * (1.0 if s_idx % 2 == 0 else -1.0)
		for i in range(24):
			var fn := Node3D.new()
			var b := MeshInstance3D.new()
			b.mesh = fish_body_m; b.material_override = fish_mat
			b.rotation_degrees = Vector3(90, 0, 0); b.scale = Vector3(0.28, 1.55, 0.62)
			fn.add_child(b)
			var tail := MeshInstance3D.new()
			tail.mesh = tail_m; tail.material_override = fish_mat
			tail.position = Vector3(0, 0, -0.24); tail.rotation_degrees = Vector3(24, 0, 0)
			fn.add_child(tail)
			fn.scale = Vector3.ONE * _rng.randf_range(0.75, 1.38)
			ml.add_child(fn)
			_fish_list.append({"node": fn, "tail": tail, "r": base_r + _rng.randf_range(-1.2, 1.2), "y": base_y + _rng.randf_range(-1.1, 1.1), "angle": float(s_idx) * 2.1 + _rng.randf_range(-0.45, 0.45), "speed": speed * _rng.randf_range(0.92, 1.08), "phase": _rng.randf_range(0, TAU)})

	# 4. 5 Majestic Flapping Manta Rays STRICTLY outside dome glass (r >= 16.5 OR y >= 13.8!)
	var manta_top := _solid_mat(Color(0.08, 0.14, 0.24), 0.36, 0.12, Color(0.14, 0.34, 0.56), 0.34)
	var manta_belly := _solid_mat(Color(0.74, 0.82, 0.90), 0.56, 0.04)
	_bio_glow_mats.append(manta_top)
	var m_cfgs := [
		{"r": 8.0,  "y": 14.5, "spd": 0.12,  "a": -1.5, "sc": 1.38},
		{"r": 16.5, "y": 8.6,  "spd": -0.09, "a": 2.4,  "sc": 1.18},
		{"r": 17.5, "y": 6.4,  "spd": 0.10,  "a": -1.55,"sc": 1.32},
		{"r": 16.8, "y": 4.9,  "spd": -0.11, "a": 0.25, "sc": 1.08},
		{"r": 18.0, "y": 7.2,  "spd": 0.08,  "a": -0.95,"sc": 1.22},
	]
	for mc in m_cfgs:
		var mn := Node3D.new()
		mn.scale = Vector3.ONE * float(mc["sc"])
		var body := MeshInstance3D.new()
		var bm := SphereMesh.new(); bm.radius = 0.55; bm.height = 1.65
		body.mesh = bm; body.material_override = manta_top; body.rotation_degrees = Vector3(90, 0, 0); body.scale = Vector3(1.1, 1.35, 0.28)
		mn.add_child(body)
		var belly := MeshInstance3D.new()
		belly.mesh = bm; belly.material_override = manta_belly; belly.position.y = -0.06; belly.rotation_degrees = Vector3(90, 0, 0); belly.scale = Vector3(0.95, 1.2, 0.16)
		mn.add_child(belly)
		var wl := Node3D.new(); wl.position = Vector3(0.35, 0, 0)
		var wlm := MeshInstance3D.new(); var wsm := SphereMesh.new(); wsm.radius = 1.0; wsm.height = 2.0; wsm.radial_segments = 10; wsm.rings = 5
		wlm.mesh = wsm; wlm.material_override = manta_top
		wlm.position = Vector3(1.18, 0.0, -0.10); wlm.rotation_degrees = Vector3(0, -16, 0); wlm.scale = Vector3(1.38, 0.055, 0.72)
		wl.add_child(wlm); mn.add_child(wl)
		var wr := Node3D.new(); wr.position = Vector3(-0.35, 0, 0)
		var wrm := MeshInstance3D.new(); wrm.mesh = wsm; wrm.material_override = manta_top
		wrm.position = Vector3(-1.18, 0.0, -0.10); wrm.rotation_degrees = Vector3(0, 16, 0); wrm.scale = Vector3(1.38, 0.055, 0.72)
		wr.add_child(wrm); mn.add_child(wr)
		_add_cyl(mn, 0.015, 0.055, 2.25, Vector3(0, 0, -1.85), manta_top, 6, false, Vector3(90, 0, 0))
		ml.add_child(mn)
		_manta_list.append({"node": mn, "wl": wl, "wr": wr, "r": float(mc["r"]), "y": float(mc["y"]), "speed": float(mc["spd"]), "angle": float(mc["a"]), "phase": _rng.randf_range(0, TAU)})


# ---------- Audio (Ocean Ambience, Whale Song, Airlock, Brew, Helm Ratchet, Default-OFF Piano) ----------

func _init_audio() -> void:
	_sfx_player = AudioStreamPlayer.new(); _sfx_player.volume_db = -5.5; add_child(_sfx_player)
	_ocean_player = AudioStreamPlayer.new(); _ocean_player.stream = _bake_ocean_loop(); _ocean_player.volume_db = -14.5; add_child(_ocean_player); _ocean_player.play()
	_whale_player = AudioStreamPlayer.new(); _whale_player.volume_db = -34.0; add_child(_whale_player)
	_bgm_player = AudioStreamPlayer.new(); _bgm_player.stream = _bake_ethereal_piano_harp_loop(); _bgm_player.volume_db = -10.5; add_child(_bgm_player)
	_wav_airlock = _bake_airlock_wav()
	_wav_brew = _bake_brew_wav()
	_wav_helm = _bake_helm_wav()
	_wav_whale = _bake_whale_song_wav()


func _bake_wav(samples: PackedFloat32Array, sr: int, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray(); data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var iv := int(clampf(samples[i], -0.96, 0.96) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = sr; wav.stereo = false; wav.data = data
	if loop: wav.loop_mode = AudioStreamWAV.LOOP_FORWARD; wav.loop_end = samples.size()
	return wav


func _bake_ocean_loop() -> AudioStreamWAV:
	var sr := 22050; var n := sr * 4; var buf := PackedFloat32Array(); buf.resize(n)
	var lp1 := 0.0; var lp2 := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 808
	for i in range(n):
		var t := float(i) / float(sr); var w := rng.randf_range(-1, 1)
		lp1 = lerpf(lp1, w, 0.05); lp2 = lerpf(lp2, lp1, 0.06)
		buf[i] = lp2 * 1.42 * (0.65 + 0.35 * sin(t * TAU * 0.25))
	return _bake_wav(buf, sr, true)


func _bake_whale_song_wav() -> AudioStreamWAV:
	# Ethereal, airy distant whale lullaby — gentle high-mid harmonic sigh with ZERO booming sub-bass rattle!
	var sr := 22050; var dur := 5.6; var n := int(sr * dur); var buf := PackedFloat32Array(); buf.resize(n)
	var phase := 0.0; var lp1 := 0.0; var lp2 := 0.0
	for i in range(n):
		var t := float(i) / float(sr); var u := t / dur
		var env := smoothstep(0.0, 0.36, u) * smoothstep(1.0, 0.50, u)
		# Gentle melodic falling sigh (196 -> 162 -> 148 Hz) with tiny tender vibrato
		var freq := lerpf(196.0, 148.0, smoothstep(0.08, 0.92, u)) + sin(t * 1.8) * 1.4
		phase += TAU * freq / float(sr)
		var raw := (sin(phase) * 0.68 + sin(phase * 1.5) * 0.14) * env * 0.24
		lp1 = lerpf(lp1, raw, 0.045); lp2 = lerpf(lp2, lp1, 0.045)
		buf[i] = lp2
	return _bake_wav(buf, sr, false)


func _bake_helm_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 0.48); var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var click := sin(t * TAU * 280.0) * exp(-fmod(t, 0.12) * 42.0) * 0.34
		buf[i] = click + sin(t * TAU * 92.0) * exp(-t * 6.5) * 0.28
	return _bake_wav(buf, sr, false)


func _bake_airlock_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 0.85); var buf := PackedFloat32Array(); buf.resize(n)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 909
	for i in range(n):
		var t := float(i) / float(sr); var env := sin(minf(t / 0.12, 1.0) * PI * 0.5) * exp(-t * 2.8)
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.32)
		buf[i] = (lp * 0.48 + sin(t * TAU * 195.0) * exp(-t * 24.0) * 0.45) * env
	return _bake_wav(buf, sr, false)


func _bake_brew_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 1.45); var buf := PackedFloat32Array(); buf.resize(n)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 1212
	for i in range(n):
		var t := float(i) / float(sr); var env := smoothstep(0.0, 0.12, t) * smoothstep(1.45, 1.15, t)
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.18 + 0.08 * sin(t * 18.0))
		buf[i] = (lp * 0.36 + sin(t * TAU * (280.0 + 135.0 * sin(t * 16.0))) * 0.22) * env * 0.72
	return _bake_wav(buf, sr, false)


func _bake_ethereal_piano_harp_loop() -> AudioStreamWAV:
	var sr := 22050; var chord_dur := 3.6
	var chords := [[174.61, 220.0, 261.63, 329.63], [196.0, 246.94, 293.66, 329.63], [164.81, 196.0, 246.94, 293.66], [220.0, 261.63, 329.63, 392.0]]
	var total := int(sr * chord_dur * chords.size()); var buf := PackedFloat32Array(); buf.resize(total)
	for ci in range(chords.size()):
		var notes: Array = chords[ci]; var start_i := int(ci * chord_dur * sr); var count := int(chord_dur * sr)
		for ni in range(notes.size()):
			var f: float = float(notes[ni]); var onset := int(float(ni) * 0.52 * sr)
			for i in range(onset, count):
				var t := float(i - onset) / float(sr)
				buf[start_i + i] += (sin(t * TAU * f) * 0.58 + sin(t * TAU * f * 2.0) * 0.18) * minf(t / 0.025, 1.0) * exp(-t * 1.15) * 0.24
	return _bake_wav(buf, sr, true)


func _play_sfx(wav: AudioStreamWAV, vol_db := -5.0, pitch := 1.0) -> void:
	if _sfx_on and _sfx_player != null and wav != null:
		_sfx_player.stream = wav; _sfx_player.volume_db = vol_db; _sfx_player.pitch_scale = pitch; _sfx_player.play()


# ---------- Camera, Ground Height & Collision ----------

func _setup_camera() -> void:
	_cam = Camera3D.new(); _cam.fov = 54.0; _cam.near = 0.08; _cam.far = 180.0; add_child(_cam)


func _apply_viewpoint(idx: int) -> void:
	_current_view = idx; _periscope_active = false
	_walker.set_first_person(_first_person)
	if _searchlight_overlay != null: _searchlight_overlay.visible = false
	var v: Dictionary = VIEWPOINTS[idx]
	if _walker.is_sitting: _walker.stand_up(v["pos"])
	_walker.place_at(v["pos"], v["char_yaw"])
	_cam_yaw = v["cam_yaw"]; _cam_pitch = v["cam_pitch"]; _cam_dist = v["dist"]; _cam_snap = true; _free_fly = false
	for i in range(_view_btns.size()):
		_view_btns[i].modulate = Color(0.68, 0.94, 1.0) if i == idx else Color(0.84, 0.86, 0.90)


func _get_ground_y(pos: Vector3) -> float:
	# 1. Spiral staircase single-sweep solver (a = 0 -> 1.5*PI landing cleanly on 2F East skybridge!)
	var rel := Vector2(pos.x - STAIR_CX, pos.z - STAIR_CZ)
	var dist := rel.length()
	if dist >= STAIR_R_IN - 0.14 and dist <= STAIR_R_OUT + 0.28:
		var a := fposmod(atan2(rel.y, rel.x), TAU)
		if a <= STAIR_SWEEP + 0.28:
			var h := (clampf(a, 0.0, STAIR_SWEEP) / STAIR_SWEEP) * DECK2_Y
			if absf(h - pos.y) < 1.35:
				return clampf(h, HALL_Y, DECK2_Y)
	if pos.y > 2.65: return DECK2_Y
	return HALL_Y


func _get_surface(pos: Vector3) -> String:
	if pos.y > 2.65: return "wood"
	if pos.z > 11.05: return "wood"
	return "tile"


func _resolve_xz(pos: Vector3, radius: float) -> Vector3:
	var p := pos

	# 0. Solid Spiral Staircase Guardrails (inner pillar + outer brass handrail!)
	var sr := Vector2(p.x - STAIR_CX, p.z - STAIR_CZ)
	var sd := sr.length()
	var s_ang := fposmod(atan2(sr.y, sr.x), TAU)
	if p.y > 0.35 and p.y < DECK2_Y - 0.40 and sd < STAIR_R_OUT + 0.65:
		var n := (sr / maxf(sd, 0.001)) if sd > 0.001 else Vector2(1, 0)
		var r_min := STAIR_R_IN + radius
		var r_max := STAIR_R_OUT - 0.12 - radius
		if sd < r_min:
			p.x = STAIR_CX + n.x * r_min; p.z = STAIR_CZ + n.y * r_min
		elif sd > r_max:
			var ok_bot := (p.y < 0.72 and (s_ang < 0.45 or s_ang > TAU - 0.35))
			var ok_top := (p.y > DECK2_Y - 0.72 and s_ang >= STAIR_SWEEP - 0.45 and s_ang <= STAIR_SWEEP + 0.45)
			if not ok_bot and not ok_top:
				p.x = STAIR_CX + n.x * r_max; p.z = STAIR_CZ + n.y * r_max
		return p

	if sd < STAIR_R_IN + radius and p.y < DECK2_Y + 0.9:
		var n0 := (sr / maxf(sd, 0.001)) if sd > 0.001 else Vector2(1, 0)
		p.x = STAIR_CX + n0.x * (STAIR_R_IN + radius); p.z = STAIR_CZ + n0.y * (STAIR_R_IN + radius)

	# 1. 2F Open 240° Circular Skybridge Polar Guardrail Clamp!
	if p.y > 2.65:
		var d2 := Vector2(p.x, p.z)
		var r2 := d2.length()
		var ang2 := atan2(p.z, p.x) # [-PI .. PI]
		# Allow walking off onto top stair landing mouth (x: 5.0..7.5, z: 1.0..2.8)
		var on_stair_gate := (p.x > 5.1 and p.x < 7.4 and p.z > 0.9 and p.z < 2.9)
		if on_stair_gate:
			return p
		var r_lo := SKY_R_IN + 0.12 + radius
		var r_hi := SKY_R_OUT - 0.12 - radius
		# Inside West bubble pod extends outer rail slightly to x = -7.8
		if absf(p.z) < 1.65 and p.x < -5.2:
			r_hi = 7.65 - radius
		if r2 < r_lo:
			var cl := d2.normalized() * r_lo
			p.x = cl.x; p.z = cl.y
		elif r2 > r_hi:
			var cl := d2.normalized() * r_hi
			p.x = cl.x; p.z = cl.y
		# Stop at South open bridge ends (around z > 1.25 on West side)
		if p.x < 0.0 and p.z > 1.35 - radius:
			p.z = 1.35 - radius
		return p

	# 2. 1F Glass Tunnel <-> Grand Dome seamless threshold
	var in_entry_lane := (_entry_open and absf(p.x) < 1.12 - radius)
	if p.z > 11.05:
		p.x = clampf(p.x, -2.15 + radius, 2.15 - radius)
		p.z = minf(p.z, 18.2 - radius)
		if not in_entry_lane and p.z < 11.45:
			p.z = 11.45
		return p

	var d_orig := Vector2(p.x, p.z).length()
	if d_orig > HALL_R - 0.55 - radius:
		var ang := atan2(p.z, p.x)
		if not (in_entry_lane and p.z > 9.4):
			p.x = cos(ang) * (HALL_R - 0.55 - radius); p.z = sin(ang) * (HALL_R - 0.55 - radius)

	# Central Jellyfish Bio-Tower planter skirt exclusion
	var d_cen := Vector2(p.x, p.z).length()
	if d_cen < 3.42 + radius:
		var n2 := Vector2(p.x, p.z) / maxf(d_cen, 0.001)
		p.x = n2.x * (3.42 + radius); p.z = n2.y * (3.42 + radius)

	# Circular Siphon Coffee Island exclusion
	var dv := Vector2(p.x - _bar_center.x, p.z - _bar_center.z)
	var dd := dv.length()
	if dd < 1.56 + radius:
		var bn := dv / maxf(dd, 0.001)
		p.x = _bar_center.x + bn.x * (1.56 + radius); p.z = _bar_center.z + bn.y * (1.56 + radius)

	# 1F Relic Glass Display Cabinet exclusion (4.65, 0.0, -1.95)
	if _expansion != null and p.y < 2.3:
		var cab_p: Vector3 = _expansion.call("get_cabinet_pos")
		var dcx := p.x - cab_p.x
		var dcz := p.z - cab_p.z
		var cr := 1.28 + radius
		if Vector2(dcx, dcz).length() < cr:
			var cn := Vector2(dcx, dcz).normalized()
			p.x = cab_p.x + cn.x * cr; p.z = cab_p.z + cn.y * cr

	return p


func _update_camera(delta: float) -> void:
	# Interactive 2F Deep-Sea Periscope Telephoto Mode!
	if _periscope_active:
		_cam.fov = lerpf(_cam.fov, 32.0, clampf(delta * 8.0, 0.0, 1.0))
		_cam.position = _periscope_pt + Vector3(0.0, 1.56, -0.82)
		_cam.rotation = Vector3(_peri_pitch, _peri_yaw, 0.0)
		return

	if _free_fly:
		var move := Vector3.ZERO
		if Input.is_key_pressed(KEY_W): move -= _cam.global_transform.basis.z
		if Input.is_key_pressed(KEY_S): move += _cam.global_transform.basis.z
		if Input.is_key_pressed(KEY_A): move -= _cam.global_transform.basis.x
		if Input.is_key_pressed(KEY_D): move += _cam.global_transform.basis.x
		if Input.is_key_pressed(KEY_E): move.y += 1.0
		if Input.is_key_pressed(KEY_Q): move.y -= 1.0
		if move.length_squared() > 0.001: _cam_pos += move.normalized() * 5.2 * delta
		_cam.position = _cam_pos; _cam.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
		return

	var target_fov := lerpf(54.0, 61.0, clampf(_walker.get_speed() / 5.5, 0.0, 1.0))
	_cam.fov = lerpf(_cam.fov, target_fov, clampf(delta * 7.0, 0.0, 1.0))
	if _first_person:
		_cam.position = _walker.world_pos + Vector3(0.0, (1.16 if _walker.is_sitting else 1.54) + _walker.get_stride_bob() * 0.4, 0.0)
		_cam.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
		return

	var pivot := _walker.world_pos + Vector3(0.0, 0.96 if _walker.is_sitting else 1.12, 0.0)
	var dir := Vector3(sin(_cam_yaw) * cos(_cam_pitch), -sin(_cam_pitch), cos(_cam_yaw) * cos(_cam_pitch))
	var desired := pivot + dir * _cam_dist
	desired.y = maxf(desired.y, _walker.world_pos.y + 0.45)

	if _walker.world_pos.z > 9.95:
		var tw := smoothstep(9.95, 12.1, _walker.world_pos.z)
		var x_lim := lerpf(HALL_R - 1.1, 1.90, tw)
		desired.x = clampf(desired.x, -x_lim, x_lim)
		desired.z = minf(desired.z, 18.25)
		desired.y = clampf(desired.y, 0.55, lerpf(6.5, 3.15, tw))
	else:
		var d_xy := Vector2(desired.x, desired.z)
		if d_xy.length() > HALL_R - 0.95:
			var cl := d_xy.normalized() * (HALL_R - 0.95)
			desired.x = cl.x; desired.z = cl.y

	if _cam_snap or _frame_count <= 2:
		_cam.position = desired; _cam_look_smooth = pivot; _cam_snap = false
	else:
		_cam.position = _cam.position.lerp(desired, clampf(delta * 7.5, 0.0, 1.0))
		_cam_look_smooth = _cam_look_smooth.lerp(pivot, clampf(delta * 10.5, 0.0, 1.0))
	_cam.look_at(_cam_look_smooth, Vector3.UP)


# ---------- Per-Frame Simulation ----------

func _tunnel_clearance_y(px: float, pz: float, raw_y: float, safe_x: float, blend_x: float, bottom_drop: float) -> float:
	# Smoothly guides exterior swimming creatures over the South entry tunnel & steel airlock endcap (top y=4.10)
	if pz < 9.5 or pz > 21.4:
		return raw_y
	var z_blend := smoothstep(9.5, 11.0, pz) * smoothstep(21.4, 19.5, pz)
	var x_blend := 1.0 - smoothstep(safe_x, safe_x + blend_x, absf(px))
	var k := z_blend * x_blend
	if k <= 0.0:
		return raw_y
	var min_safe_y := 4.50 + bottom_drop
	return maxf(raw_y, lerpf(raw_y, min_safe_y, k))


func _process(delta: float) -> void:
	_frame_count += 1
	var t := Time.get_ticks_msec() * 0.001

	if _caustic_mat != null: _caustic_mat.uv1_offset = Vector3(t * 0.025, t * 0.018, 0.0)
	if _water_surface_mat != null: _water_surface_mat.uv1_offset = Vector3(-t * 0.022, t * 0.016, 0.0)

	_entry_ang = lerpf(_entry_ang, 1.62 if _entry_open else 0.0, clampf(delta * 4.5, 0.0, 1.0))
	if _entry_door_l != null: _entry_door_l.rotation.y = _entry_ang
	if _entry_door_r != null: _entry_door_r.rotation.y = -_entry_ang

	# Sweeping Twin Exterior Searchlights + Brass Helm Wheel rotation
	if _searchlight_auto:
		_searchlight_yaw = sin(t * 0.35) * 0.52
	for i in range(_searchlight_pivots.size()):
		_searchlight_pivots[i].rotation.y = lerpf(_searchlight_pivots[i].rotation.y, _searchlight_yaw + (0.14 if i == 0 else -0.14), clampf(delta * 4.0, 0.0, 1.0))
	if _helm_wheel != null:
		_helm_wheel.rotation.z = lerpf(_helm_wheel.rotation.z, _helm_spin, clampf(delta * 6.0, 0.0, 1.0))

	var sub_on := (_sub != null and bool(_sub.call("is_active")))
	var sub_pos: Vector3 = _sub.get("sub_pos") if _sub != null else Vector3.ZERO
	var sub_fwd: Vector3 = _sub.call("get_forward") if _sub != null else Vector3.FORWARD
	var lamp_m: int = int(_sub.get("lamp_mode")) if _sub != null else 0

	# Pulse & drift 14 Jellyfish inside Bio-Tower + 20 exterior glowing Jellyfish (+ Blue UV gentle attraction!)
	for j in _tower_jellies:
		var ang: float = float(j["angle"]) + t * float(j["speed"])
		var r: float = float(j["r"])
		var ph: float = float(j["phase"])
		var pulse := 1.0 + 0.14 * sin(t * 2.1 + ph)
		var jn: Node3D = j["node"]
		jn.position = Vector3(cos(ang) * r, float(j["base_y"]) + sin(t * 0.72 + ph) * 0.45, sin(ang) * r)
		jn.scale = Vector3(pulse, 1.0 / pulse, pulse) * 0.72

	var vortex_pt := sub_pos + sub_fwd * 4.0
	for ej in _ext_jellies:
		var ang: float = float(ej["angle"]) + t * float(ej["speed"])
		var r: float = float(ej["r"])
		var ph: float = float(ej["phase"])
		var pulse := 1.0 + 0.16 * sin(t * 1.85 + ph)
		var jx := cos(ang) * r
		var jz := sin(ang) * r
		var jy := _tunnel_clearance_y(jx, jz, float(ej["base_y"]) + sin(t * 0.55 + ph) * 0.75, 3.25, 2.4, 1.65)
		var tgt_j := Vector3(jx, jy, jz)
		if sub_on and lamp_m == 1 and tgt_j.distance_to(vortex_pt) < 15.0:
			var swirl := Vector3(cos(t * 1.2 + ph) * 2.1, sin(t * 0.9 + ph) * 1.1, sin(t * 1.2 + ph) * 2.1)
			tgt_j = vortex_pt + swirl
			if Vector2(tgt_j.x, tgt_j.z).length() < 12.6:
				var out_d := Vector2(tgt_j.x, tgt_j.z).normalized() * 12.6
				tgt_j.x = out_d.x; tgt_j.z = out_d.y
		var jn: Node3D = ej["node"]
		if not ej.has("cur_pos"):
			jn.position = tgt_j; ej["cur_pos"] = tgt_j
		else:
			var cp: Vector3 = (ej["cur_pos"] as Vector3).lerp(tgt_j, clampf(delta * 1.6, 0.0, 1.0))
			ej["cur_pos"] = cp; jn.position = cp
		jn.scale = Vector3(pulse, 1.0 / pulse, pulse) * 1.35

	# Sway seabed glowing sea-lilies
	for sl in _sea_lilies:
		var ln: Node3D = sl["node"]
		ln.rotation.z = sin(t * 1.15 + float(sl["phase"])) * 0.12

	# Giant Gliding Humpback Whale + soft distance-attenuated distant whale lullaby!
	_whale_angle += delta * (0.0 if _shot_special == "periscope" or _shot_special == "whale" else 0.068)
	if _whale_root != null:
		_whale_root.position = Vector3(cos(_whale_angle) * 24.5, 11.4 + sin(t * 0.45) * 1.1, sin(_whale_angle) * 24.5)
		_whale_root.rotation = Vector3(sin(t * 0.45) * 0.06, -_whale_angle, -0.06)
	if _whale_fluke != null:
		_whale_fluke.rotation.x = sin(t * 1.25) * 0.28
	if _whale_player != null:
		if not _sfx_on:
			if _whale_player.playing: _whale_player.stop()
		else:
			var listener := sub_pos if sub_on else _walker.world_pos
			var wd := listener.distance_to(_whale_root.global_position) if _whale_root != null else 40.0
			var glass_damp := 0.0 if sub_on else -7.5
			var dist_db := lerpf(-22.0, -40.0, clampf((wd - 8.0) / 36.0, 0.0, 1.0)) + glass_damp
			_whale_player.volume_db = -80.0 if wd > 54.0 else dist_db
			_whale_song_timer -= delta
			if _whale_song_timer <= 0.0:
				_whale_song_timer = _rng.randf_range(62.0, 95.0)
				if wd <= 50.0:
					_whale_player.stream = _wav_whale; _whale_player.play()

	# Schooling Fish (+ Blue UV glowing vortex swirl!) & Flapping Manta Rays
	for f in _fish_list:
		var ang: float = float(f["angle"]) + t * float(f["speed"])
		var fx := cos(ang) * float(f["r"])
		var fz := sin(ang) * float(f["r"])
		var fy := _tunnel_clearance_y(fx, fz, float(f["y"]) + sin(t * 1.4 + float(f["phase"])) * 0.35, 3.05, 1.8, 0.45)
		var tgt_f := Vector3(fx, fy, fz)
		var attracted := false
		if sub_on and lamp_m == 1 and tgt_f.distance_to(vortex_pt) < 19.0:
			var sa := t * 2.2 + float(f["phase"])
			var sr := 1.4 + fmod(float(f["phase"]), 1.8)
			tgt_f = vortex_pt + Vector3(cos(sa) * sr, sin(sa * 0.7) * 0.85, sin(sa) * sr)
			if Vector2(tgt_f.x, tgt_f.z).length() < 12.5:
				var od := Vector2(tgt_f.x, tgt_f.z).normalized() * 12.5
				tgt_f.x = od.x; tgt_f.z = od.y
			attracted = true
		var fn: Node3D = f["node"]
		if not f.has("cur_pos"):
			fn.position = tgt_f; f["cur_pos"] = tgt_f
		else:
			var prev_p: Vector3 = f["cur_pos"]
			var cur_p := prev_p.lerp(tgt_f, clampf(delta * (3.6 if attracted else 1.8), 0.0, 1.0))
			f["cur_pos"] = cur_p; fn.position = cur_p
			if attracted and (cur_p - prev_p).length_squared() > 0.0001:
				fn.rotation.y = atan2((cur_p - prev_p).x, (cur_p - prev_p).z)
			else:
				fn.rotation.y = -ang + (0.0 if float(f["speed"]) >= 0.0 else PI)
		(f["tail"] as MeshInstance3D).rotation.y = sin(t * (12.0 if attracted else 9.5) + float(f["phase"])) * 0.38

	for m in _manta_list:
		var ang: float = float(m["angle"]) + t * float(m["speed"])
		var mx := cos(ang) * float(m["r"])
		var mz := sin(ang) * float(m["r"])
		var my := _tunnel_clearance_y(mx, mz, float(m["y"]) + sin(t * 0.8 + float(m["phase"])) * 0.65, 5.2, 2.8, 1.85)
		var mn: Node3D = m["node"]
		mn.position = Vector3(mx, my, mz)
		var dir_sign := 1.0 if float(m["speed"]) >= 0.0 else -1.0
		mn.rotation = Vector3(sin(t * 0.8 + float(m["phase"])) * 0.08, -ang + (0.0 if dir_sign > 0.0 else PI), -0.14 * dir_sign)
		var flap := sin(t * 1.85 + float(m["phase"])) * 0.36
		(m["wl"] as Node3D).rotation.z = flap; (m["wr"] as Node3D).rotation.z = -flap

	# Siphon Coffee Brewing Ceremony
	var brewing := false
	if _brew_timer >= 0.0:
		if not _debug_brew: _brew_timer += delta
		var p := 0.50 if _debug_brew else clampf(_brew_timer / _brew_duration, 0.0, 1.0)
		brewing = (p > 0.14 and p < 0.82)
		if not _debug_brew and p >= 1.0: _brew_timer = -1.0
	if _siphon_stream != null:
		_siphon_stream.visible = brewing
		if brewing:
			var sc := 0.90 + 0.18 * sin(t * 26.0)
			_siphon_stream.scale = Vector3(sc, 1.0, sc)

	# Update Ocean Expansion (rare creatures, arch mantas, twin turtles, emperor jelly, lanternfish, relics)
	if _expansion != null:
		_expansion.call("update", delta, t, _current_preset, sub_on, sub_pos, sub_fwd, lamp_m)

	var obs_modal := (_obs != null and bool(_obs.call("is_modal_open")))
	if sub_on:
		var has_lck := (_obs != null and String(_obs.get("locked_id")) != "")
		var lck_wp := Vector3.ZERO
		if has_lck and _obs != null:
			var t_inf: Dictionary = _obs.call("_get_target_world_pos", String(_obs.get("locked_id")))
			if bool(t_inf.get("valid", false)):
				lck_wp = t_inf["pos"]
		_walker.step_locomotion(delta, Vector3.ZERO, false, false, _get_ground_y, _resolve_xz, _get_surface)
		_sub.call("step", delta, (not obs_modal and not WorldHub.is_menu_open()), lck_wp, has_lck)
		if _obs != null: _obs.call("update", delta)
		if _prompt_panel != null: _prompt_panel.visible = false
	else:
		var input_dir := Vector3.ZERO; var want_run := false; var want_jump := false
		if not _free_fly and not _walker.is_sitting and not _order_open and not _periscope_active and not obs_modal and not WorldHub.is_menu_open():
			var fwd := -_cam.global_transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
			var right := _cam.global_transform.basis.x; right.y = 0.0; right = right.normalized()
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_dir += fwd
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_dir -= fwd
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_dir -= right
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_dir += right
			if input_dir.length_squared() < 0.001: _double_tap_run = false
			want_run = Input.is_key_pressed(KEY_SHIFT) or _double_tap_run
			want_jump = Input.is_key_pressed(KEY_SPACE)

		_walker.step_locomotion(delta, input_dir, want_run, want_jump, _get_ground_y, _resolve_xz, _get_surface)
		_sub.call("step", delta, false)
		_update_camera(delta)
		if _obs != null: _obs.call("update", delta)
		_update_prompts()
	if _toast_timer > 0.0: _toast_timer -= delta
	_refresh_status()
	if _quit_after_frames > 0 and _frame_count >= _quit_after_frames: get_tree().quit()


func _update_prompts() -> void:
	_active_prompt = {"type": "", "idx": -1, "label": ""}
	if _order_open or _free_fly or WorldHub.is_menu_open(): _prompt_panel.visible = false; return
	if _periscope_active:
		_active_prompt = {"type": "exit_peri", "idx": -1, "label": "鼠标拖拽观察深海 · U 放出白潮号探测器 · E / Esc 退出"}
	elif _walker.is_sitting:
		var lbl := "E 起身"
		if _walker.has_drink(): lbl += "  ·  F 品饮 (%d/4)" % _walker.get_sips_left()
		_active_prompt = {"type": "stand", "idx": -1, "label": lbl}
	else:
		var wp := _walker.world_pos
		if wp.y > 2.65 and wp.distance_to(_periscope_pt) < 1.85:
			_active_prompt = {"type": "periscope", "idx": -1, "label": "E 使用黄铜潜望镜  ·  U 放出白潮号探测器"}
		elif wp.y > 2.65 and wp.distance_to(_helm_pt) < 1.85:
			_active_prompt = {"type": "helm", "idx": -1, "label": "E 放出「白潮号」深海探测器  ·  G 转动探照灯"}
		elif _expansion != null and wp.y < 2.65 and wp.distance_to(_expansion.call("get_cabinet_pos")) < 2.35:
			_active_prompt = {"type": "cabinet", "idx": -1, "label": "E 查看深海遗物展柜与观察图鉴"}
		elif wp.y < 2.65 and wp.distance_to(Vector3(-5.05, HALL_Y, 5.55)) < 2.35:
			_active_prompt = {"type": "portal", "idx": -1, "label": "E " + WorldHub.get_portal_prompt("abyss")}
		elif wp.y < 2.65 and wp.distance_to(_entry_door_pt) < 2.25:
			_active_prompt = {"type": "entry_door", "idx": -1, "label": "E " + ("关闭水密玻璃门" if _entry_open else "推开水密玻璃门")}
		elif wp.y < 2.65 and wp.distance_to(_bar_center) < 2.95:
			_active_prompt = {"type": "bar", "idx": -1, "label": "E 启动圆形虹吸吧台（海洋特调）"}
		if _active_prompt["type"] == "":
			var best_d := 1.45; var best_i := -1
			for i in range(_seats.size()):
				var d := wp.distance_to(_seats[i]["pos"])
				if d < best_d: best_d = d; best_i = i
			if best_i >= 0:
				_active_prompt = {"type": "seat", "idx": best_i, "label": "E 落座（%s）" % _seats[best_i]["label"]}
			elif _walker.has_drink():
				_active_prompt = {"type": "sip_hint", "idx": -1, "label": "F 举杯细饮 %s (%d/4)" % [_walker.get_drink_name(), _walker.get_sips_left()]}
	_prompt_panel.visible = (_active_prompt["type"] != "")
	if _prompt_panel.visible: _lbl_prompt.text = _active_prompt["label"]


func _handle_interact() -> void:
	if WorldHub.is_menu_open(): return
	if _order_open: _order_open = false; _order_panel.visible = false; return
	if _periscope_active:
		_periscope_active = false
		_walker.set_first_person(_first_person)
		if _searchlight_overlay != null: _searchlight_overlay.visible = false
		_cam_snap = true
		return
	match _active_prompt["type"]:
		"portal":
			WorldHub.open_selector("abyss", _walker.active_id, _sfx_on, _bgm_on)
		"entry_door":
			_entry_open = not _entry_open
			_play_sfx(_wav_airlock, -4.0, _rng.randf_range(0.95, 1.06))
			_show_toast("水密玻璃门" + ("气压开启，欢迎进入水母温室" if _entry_open else "缓缓合拢"))
		"periscope":
			_periscope_active = true
			_walker.set_first_person(true)
			_peri_yaw = 0.0; _peri_pitch = 0.04
			if _searchlight_overlay != null: _searchlight_overlay.visible = true
			_play_sfx(_wav_helm, -6.0, 1.25)
		"helm":
			_launch_submarine()
		"cabinet":
			if _obs != null: _obs.call("toggle_codex")
		"bar":
			_order_open = true; _order_panel.visible = true
		"seat":
			var st: Dictionary = _seats[_active_prompt["idx"]]
			_walker.sit_on(st["pos"], st["yaw"], st["height"])
		"stand":
			var out_p := _walker.world_pos + Vector3(sin(_walker.facing_yaw + PI) * 0.78, 0.0, cos(_walker.facing_yaw + PI) * 0.78)
			_walker.stand_up(out_p)


func _set_siphon_tint(col: Color) -> void:
	if _siphon_liq_mat != null: _siphon_liq_mat.albedo_color = col; _siphon_liq_mat.emission = col * 0.90
	if _siphon_stream_mat != null: _siphon_stream_mat.albedo_color = Color(col.r, col.g, col.b, 0.92); _siphon_stream_mat.emission = col * 1.4
	if _siphon_light != null: _siphon_light.light_color = col.lerp(Color.WHITE, 0.35)


func _select_drink(idx: int) -> void:
	var d: Dictionary = DRINKS[idx]
	_walker.set_drink(d["name"], d["col"]); _set_siphon_tint(d["col"])
	_order_open = false; _order_panel.visible = false; _brew_timer = 0.0
	_play_sfx(_wav_brew, -4.2, _rng.randf_range(0.96, 1.05))
	_show_toast("圆形虹吸壶现萃「%s」· 按 F 举杯细饮" % d["name"])


func _on_char_changed(_id: String) -> void: _refresh_status()
func _on_drink_sipped(sips_left: int, max_sips: int, finished: bool) -> void:
	_show_toast("杯中特调已饮尽，回到吧台按 E 可续杯" if finished else "轻啜一口 · 剩余 %d/%d 口" % [sips_left, max_sips])
func _show_toast(msg: String) -> void: _toast_text = msg; _toast_timer = 2.6


# ---------- Input ----------

func _launch_submarine() -> void:
	if _sub == null or bool(_sub.call("is_active")): return
	if _walker.is_sitting: _walker.stand_up(_helm_pt + Vector3(0.0, 0.0, 0.55))
	_last_sub_recall_walker_pos = _walker.world_pos if _walker.world_pos.y > 2.65 else (_helm_pt + Vector3(0.0, 0.0, 0.55))
	_periscope_active = false; _order_open = false; _free_fly = false
	if _order_panel != null: _order_panel.visible = false
	if _searchlight_overlay != null: _searchlight_overlay.visible = false
	# Keep player avatar VISIBLE standing behind the 2F North brass helm for the 「隔窗对望」 egg!
	_walker.place_at(_helm_pt + Vector3(0.0, 0.0, 0.55), PI)
	_walker.set_first_person(false)
	_sub.call("launch")
	if _dock_panel != null: _dock_panel.visible = false
	if _btn_launch_sub != null: _btn_launch_sub.visible = false
	_show_toast("已放出「白潮号 / Lumina-01」· WASD 平移 · Space/Shift 升降 · L 换灯 · F 声呐 · Esc 返航")


func _recall_submarine() -> void:
	if _sub == null or not bool(_sub.call("is_active")): return
	_sub.call("recall_to_dock")
	if _obs != null:
		_obs.call("close_modals")
		_obs.call("hide_score_card")
	_walker.place_at(_last_sub_recall_walker_pos, PI)
	_walker.set_first_person(_first_person)
	_cam_snap = true
	if _dock_panel != null: _dock_panel.visible = true
	if _btn_launch_sub != null: _btn_launch_sub.visible = true
	_show_toast("白潮号已返航泊位 · 收集遗物已自动陈列于一楼水母塔旁展柜")


func _spin_searchlight_helm() -> void:
	_searchlight_auto = false
	_searchlight_yaw = wrapf(_searchlight_yaw + 0.62, -1.15, 1.15)
	if absf(_searchlight_yaw) > 0.95: _searchlight_yaw = -0.85
	_helm_spin += PI * 0.65
	_play_sfx(_wav_helm, -4.5, _rng.randf_range(0.94, 1.08))
	_show_toast("转动黄铜舵轮，探照灯扫向沉船遗迹海域")


func _unhandled_input(event: InputEvent) -> void:
	if WorldHub.is_menu_open(): return
	var sub_on := (_sub != null and bool(_sub.call("is_active")))
	var obs_modal := (_obs != null and bool(_obs.call("is_modal_open")))

	if sub_on:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_lmb_down = true; _lmb_drag_dist = 0.0
				else:
					if _lmb_down and _lmb_drag_dist <= 7.0 and not obs_modal:
						_obs.call("try_interact_or_capture")
					_lmb_down = false
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_rmb_down = mb.pressed
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and not obs_modal:
				_sub.call("add_zoom_delta", 1.0)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and not obs_modal:
				_sub.call("add_zoom_delta", -1.0)
		elif event is InputEventMouseMotion and not obs_modal:
			var mm := event as InputEventMouseMotion
			if _lmb_down:
				_lmb_drag_dist += mm.relative.length()
				if _lmb_drag_dist > 5.0:
					_sub.call("add_look_delta", mm.relative.x, mm.relative.y)
			elif _rmb_down:
				_sub.call("add_look_delta", mm.relative.x, mm.relative.y)
		elif event is InputEventKey and event.pressed and not event.echo:
			var k := (event as InputEventKey).keycode
			if k == KEY_ESCAPE:
				if _obs != null and bool(_obs.call("close_modals")): return
				_recall_submarine(); return
			if k == KEY_J:
				if _obs != null: _obs.call("toggle_codex"); return
			if obs_modal:
				return
			match k:
				KEY_1: _apply_preset(0)
				KEY_2: _apply_preset(1)
				KEY_3: _apply_preset(2)
				KEY_V, KEY_TAB: _sub.call("toggle_view_mode")
				KEY_L: _sub.call("toggle_lamp")
				KEY_F: _sub.call("trigger_sonar")
				KEY_E: _obs.call("try_interact_or_capture")
				KEY_M: _toggle_sfx()
				KEY_B: _toggle_bgm()
				KEY_H:
					var nv := not _hud_root.visible
					_hud_root.visible = nv
					if _obs != null: _obs.call("set_hud_visible", nv)
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT: _cam_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP: _cam_dist = clampf(_cam_dist - 0.35, 1.65, 8.2)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN: _cam_dist = clampf(_cam_dist + 0.35, 1.65, 8.2)
	elif event is InputEventMouseMotion and _cam_dragging:
		var mm := event as InputEventMouseMotion
		if _periscope_active:
			_peri_yaw -= mm.relative.x * 0.0035
			_peri_pitch = clampf(_peri_pitch - mm.relative.y * 0.0030, -0.35, 0.45)
		else:
			_cam_yaw -= mm.relative.x * 0.0055
			_cam_pitch = clampf(_cam_pitch - mm.relative.y * 0.0045, -0.78, 0.56)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if obs_modal:
			if k == KEY_ESCAPE or k == KEY_J or k == KEY_E: _obs.call("close_modals")
			return
		if _periscope_active and (k == KEY_ESCAPE or k == KEY_E):
			_handle_interact(); return
		if _periscope_active and k == KEY_U:
			_launch_submarine(); return
		if _order_open:
			if k >= KEY_1 and k <= KEY_4: _select_drink(k - KEY_1)
			elif k == KEY_ESCAPE or k == KEY_E: _order_open = false; _order_panel.visible = false
			return
		match k:
			KEY_1: _apply_preset(0)
			KEY_2: _apply_preset(1)
			KEY_3: _apply_preset(2)
			KEY_F1: _apply_viewpoint(0)
			KEY_F2: _apply_viewpoint(1)
			KEY_F3: _apply_viewpoint(2)
			KEY_F4: _apply_viewpoint(3)
			KEY_F5: _apply_viewpoint(4)
			KEY_TAB: _walker.cycle_character()
			KEY_V: _toggle_first_person()
			KEY_R: _toggle_run()
			KEY_E: _handle_interact()
			KEY_U: _launch_submarine()
			KEY_G: _spin_searchlight_helm()
			KEY_J:
				if _obs != null: _obs.call("toggle_codex")
			KEY_F:
				if not _walker.trigger_sip() and not _walker.has_drink(): _show_toast("去一楼圆形虹吸吧台按 E 点单")
			KEY_M: _toggle_sfx()
			KEY_B: _toggle_bgm()
			KEY_C:
				_free_fly = not _free_fly
				if _free_fly: _cam_pos = _cam.position
			KEY_H:
				var nv := not _hud_root.visible
				_hud_root.visible = nv
				if _obs != null: _obs.call("set_hud_visible", nv)
			KEY_W, KEY_UP:
				var now := Time.get_ticks_msec()
				if now - _last_w_tap_ms < 280: _double_tap_run = true
				_last_w_tap_ms = now


func _toggle_first_person() -> void: _first_person = not _first_person; _walker.set_first_person(_first_person); _refresh_status()
func _toggle_run() -> void: _show_toast("跑步巡航：" + ("开" if _walker.toggle_run_cruise() else "关")); _refresh_status()
func _toggle_sfx() -> void:
	_sfx_on = not _sfx_on; _walker.set_sfx_enabled(_sfx_on)
	if _sub != null: _sub.call("set_sfx_enabled", _sfx_on)
	if _ocean_player != null:
		if _sfx_on: _ocean_player.play()
		else: _ocean_player.stop()
	if not _sfx_on and _whale_player != null:
		_whale_player.stop()
	_refresh_status()
func _toggle_bgm() -> void:
	_bgm_on = not _bgm_on
	if _bgm_player != null:
		if _bgm_on: _bgm_player.play(); _show_toast("已开启空灵海底钢琴 / 竖琴氛围乐")
		else: _bgm_player.stop(); _show_toast("已静音背景音乐")
	_refresh_status()


# ---------- HUD & Brass Periscope Reticle Overlay ----------

func _make_style(bg: Color, border := Color(0.56, 0.80, 0.86, 0.48), radius := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new(); sb.bg_color = bg; sb.border_color = border; sb.set_border_width_all(1); sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 6; sb.content_margin_bottom = 6; return sb


func _make_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new(); b.text = txt; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.92, 0.96, 0.98))
	b.add_theme_stylebox_override("normal", _make_style(Color(0.05, 0.13, 0.20, 0.78), Color(0.46, 0.72, 0.80, 0.42), 7))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.12, 0.28, 0.38, 0.92), Color(0.84, 0.72, 0.40, 0.86), 7))
	b.pressed.connect(cb); return b


func _build_ui() -> void:
	_hud_layer = CanvasLayer.new(); add_child(_hud_layer)

	# Delicate Brass Periscope Reticle Overlay (hidden unless using periscope!)
	_searchlight_overlay = Control.new()
	_searchlight_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_searchlight_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_searchlight_overlay.visible = false
	var hline := ColorRect.new(); hline.color = Color(0.92, 0.76, 0.42, 0.42)
	hline.anchor_left = 0.2; hline.anchor_right = 0.8; hline.anchor_top = 0.5; hline.anchor_bottom = 0.5; hline.offset_top = -1; hline.offset_bottom = 1
	_searchlight_overlay.add_child(hline)
	var vline := ColorRect.new(); vline.color = Color(0.92, 0.76, 0.42, 0.42)
	vline.anchor_top = 0.2; vline.anchor_bottom = 0.8; vline.anchor_left = 0.5; vline.anchor_right = 0.5; vline.offset_left = -1; vline.offset_right = 1
	_searchlight_overlay.add_child(vline)
	var peri_tag := Label.new(); peri_tag.text = "深海潜望镜 · 2.1×  |  搜寻巨鲸与沉船遗迹"
	peri_tag.add_theme_font_size_override("font_size", 15); peri_tag.add_theme_color_override("font_color", Color(0.96, 0.84, 0.52))
	peri_tag.position = Vector2(24, 62); _searchlight_overlay.add_child(peri_tag)
	_hud_layer.add_child(_searchlight_overlay)

	_hud_root = Control.new(); _hud_root.set_anchors_preset(Control.PRESET_FULL_RECT); _hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud_layer.add_child(_hud_root)

	var top_p := PanelContainer.new(); top_p.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.10, 0.18, 0.76), Color(0.56, 0.80, 0.88, 0.46), 9)); top_p.position = Vector2(18, 16)
	_lbl_status = Label.new(); _lbl_status.add_theme_font_size_override("font_size", 13); _lbl_status.add_theme_color_override("font_color", Color(0.90, 0.96, 0.98))
	top_p.add_child(_lbl_status); _hud_root.add_child(top_p)

	# Sleek top-right action pills for launching Lumina-01 submarine & viewing Deep-Sea Codex
	_sub_btn_bar = HBoxContainer.new()
	_sub_btn_bar.anchor_left = 1.0; _sub_btn_bar.anchor_right = 1.0; _sub_btn_bar.anchor_top = 0.0; _sub_btn_bar.anchor_bottom = 0.0
	_sub_btn_bar.offset_left = -380; _sub_btn_bar.offset_right = -18; _sub_btn_bar.offset_top = 16; _sub_btn_bar.offset_bottom = 52
	_sub_btn_bar.alignment = BoxContainer.ALIGNMENT_END
	_sub_btn_bar.add_theme_constant_override("separation", 8)
	_btn_open_codex = _make_btn("J 图鉴 0/10", func(): if _obs != null: _obs.call("toggle_codex"))
	_btn_launch_sub = _make_btn("U 放出探测器", _launch_submarine)
	_btn_launch_sub.modulate = Color(0.68, 0.96, 1.0)
	_sub_btn_bar.add_child(_btn_open_codex)
	_sub_btn_bar.add_child(_btn_launch_sub)
	_hud_root.add_child(_sub_btn_bar)

	_prompt_panel = PanelContainer.new(); _prompt_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.14, 0.22, 0.88), Color(0.86, 0.70, 0.36, 0.88), 10))
	_prompt_panel.anchor_left = 0.5; _prompt_panel.anchor_right = 0.5; _prompt_panel.anchor_top = 1.0; _prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -240; _prompt_panel.offset_right = 240; _prompt_panel.offset_top = -114; _prompt_panel.offset_bottom = -74
	_lbl_prompt = Label.new(); _lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _lbl_prompt.add_theme_font_size_override("font_size", 15); _lbl_prompt.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
	_prompt_panel.add_child(_lbl_prompt); _prompt_panel.visible = false; _hud_root.add_child(_prompt_panel)

	_order_panel = PanelContainer.new(); _order_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.14, 0.22, 0.94), Color(0.86, 0.70, 0.36, 0.88), 12))
	_order_panel.anchor_left = 0.5; _order_panel.anchor_right = 0.5; _order_panel.anchor_top = 0.5; _order_panel.anchor_bottom = 0.5
	_order_panel.offset_left = -185; _order_panel.offset_right = 185; _order_panel.offset_top = -135; _order_panel.offset_bottom = 135
	var ov := VBoxContainer.new(); ov.add_theme_constant_override("separation", 8)
	var ot := Label.new(); ot.text = "潮汐温室 · 圆形虹吸特调"; ot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ot.add_theme_font_size_override("font_size", 16); ot.add_theme_color_override("font_color", Color(0.96, 0.84, 0.52)); ov.add_child(ot)
	for i in range(DRINKS.size()):
		var d: Dictionary = DRINKS[i]; var idx := i
		ov.add_child(_make_btn("%d  %s   %s" % [i + 1, d["name"], d["price"]], func(): _select_drink(idx)))
	ov.add_child(_make_btn("Esc / E  收起", func(): _order_open = false; _order_panel.visible = false))
	_order_panel.add_child(ov); _order_panel.visible = false; _hud_root.add_child(_order_panel)

	var dock := PanelContainer.new(); _dock_panel = dock; dock.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.10, 0.18, 0.82), Color(0.56, 0.80, 0.88, 0.46), 11))
	dock.anchor_left = 0.0; dock.anchor_right = 1.0; dock.anchor_top = 1.0; dock.anchor_bottom = 1.0
	dock.offset_left = 18; dock.offset_right = -18; dock.offset_top = -62; dock.offset_bottom = -16
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 6); hb.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in range(PRESETS.size()):
		var pi := i; var pb := _make_btn("%d %s" % [i + 1, PRESETS[i]["name"]], func(): _apply_preset(pi))
		_preset_btns.append(pb); hb.add_child(pb)
	hb.add_child(VSeparator.new())
	for i in range(VIEWPOINTS.size()):
		var vi := i; var vb := _make_btn("F%d %s" % [i + 1, VIEWPOINTS[i]["name"]], func(): _apply_viewpoint(vi))
		_view_btns.append(vb); hb.add_child(vb)
	hb.add_child(VSeparator.new())
	_btn_char = _make_btn("Tab Luna", func(): _walker.cycle_character())
	_btn_cam = _make_btn("V 三称", _toggle_first_person)
	_btn_run = _make_btn("R 步行", _toggle_run)
	_btn_sfx = _make_btn("M 音效:开", _toggle_sfx)
	_btn_bgm = _make_btn("B 琴声:关", _toggle_bgm)
	_btn_drink = _make_btn("F 品饮", func(): _walker.trigger_sip())
	_btn_drink.visible = false; _btn_drink.modulate = Color(0.98, 0.88, 0.56)
	for b in [_btn_char, _btn_cam, _btn_run, _btn_sfx, _btn_bgm, _btn_drink]: hb.add_child(b)
	dock.add_child(hb); _hud_root.add_child(dock)


func _refresh_status() -> void:
	if _lbl_status == null: return
	var sub_on := (_sub != null and bool(_sub.call("is_active")))
	var txt := "白潮号 · Lumina-01 · %s" % PRESETS[_current_preset]["name"] if sub_on else "渊蓝温室 · %s" % PRESETS[_current_preset]["name"]
	if _toast_timer > 0.0 and _toast_text != "": txt += "  |  " + _toast_text
	elif sub_on: txt += "  |  WASD 平移 · Space/Shift 升降 · 拖拽转向 · 左键/E 拍摄"
	elif _walker.has_drink(): txt += "  |  %s (%d/4) · 按 F 举杯" % [_walker.get_drink_name(), _walker.get_sips_left()]
	else: txt += "  |  WASD 漫步 · E 推门/虹吸/潜望镜/舵轮放艇"
	_lbl_status.text = txt
	if _btn_open_codex != null and _obs != null:
		_btn_open_codex.text = "J 图鉴 %d/10 · 遗物 %d/5" % [int(_obs.call("get_codex_count")), int(_obs.call("get_relic_count"))]
	if _btn_launch_sub != null: _btn_launch_sub.visible = not sub_on
	if _btn_char != null: _btn_char.text = "Tab " + _walker.active_id.capitalize()
	if _btn_cam != null: _btn_cam.text = "V 一称" if _first_person else "V 三称"
	if _btn_run != null: _btn_run.text = "R 奔跑" if _walker.is_run_cruise() else "R 步行"
	if _btn_sfx != null: _btn_sfx.text = "M 音效:开" if _sfx_on else "M 音效:关"
	if _btn_bgm != null: _btn_bgm.text = "B 琴声:开" if _bgm_on else "B 琴声:关"
	if _btn_drink != null:
		_btn_drink.visible = _walker.has_drink()
		if _btn_drink.visible: _btn_drink.text = "F 品饮 (%d/4)" % _walker.get_sips_left()
