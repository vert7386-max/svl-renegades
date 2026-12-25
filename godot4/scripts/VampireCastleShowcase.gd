extends Node3D

# Standalone Dark Oil-Painting Gothic Showcase:
# 《绯红庄园 · 血夜盛宴》 (Crimson Manor Banquet Hall & Velvet Bar)
# Zero combat, zero HP bars. Focuses on Chiaroscuro thunderstorm atmosphere,
# pushable iron/oak double doors, Velvet host NPC, drink ordering & silver chalice sipping.

const TEX_DIR := "res://assets/textures/castle/"
const HALL_Y := 0.20
const DAIS_Y := 0.36
const PORCH_Y := 0.14
const COURT_Y := 0.0
const BED_Y := 4.45
const STAIR_CX := -5.85
const STAIR_CZ := 3.10
const STAIR_R_IN := 0.28
const STAIR_R_OUT := 1.58
const STAIR_SWEEP := PI * 2.5

var _tex_cache := {}
var _mat_cache := {}

var _moon_light: DirectionalLight3D
var _fill_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _refl_probe: ReflectionProbe
var _rain_particles: GPUParticles3D
var _rain_west: GPUParticles3D
var _dust_particles: GPUParticles3D
var _ember_particles: GPUParticles3D

var _rose_mat: StandardMaterial3D
var _lancet_mats: Array[StandardMaterial3D] = []
var _flame_meshes: Array[MeshInstance3D] = []
var _flicker_lights: Array[Dictionary] = []
var _hearth_light: OmniLight3D
var _hearth_flames: Array[MeshInstance3D] = []

var _door_l_pivot: Node3D
var _door_r_pivot: Node3D
var _doors_open := false
var _door_ang := 0.0

# 2nd-floor Master Bedroom Suite doors, lamps, hearth & sleep UI
var _bed_door_l: Node3D
var _bed_door_r: Node3D
var _bed_door_open := false
var _bed_door_ang := 0.0
var _balc_door_l: Node3D
var _balc_door_r: Node3D
var _balc_door_open := false
var _balc_door_ang := 0.0
var _bed_lamps_on := true
var _bed_lamp_lights: Array[OmniLight3D] = []
var _bed_lamp_bulbs: Array[StandardMaterial3D] = []
var _bed_hearth_light: OmniLight3D
var _duvet_flat: Node3D
var _duvet_tucked: Node3D
var _rain_balc2: GPUParticles3D
var _sleep_panel: PanelContainer
var _sleep_panel_open := false
var _sleep_fade_rect: ColorRect
var _sleep_fade_t := -1.0
var _sleep_fade_swapped := false
var _bed_pt := Vector3(-4.15, BED_Y, 11.15)
var _bed_door_pt := Vector3(0.0, BED_Y, 7.50)
var _balc_door_pt := Vector3(0.0, BED_Y, 14.60)
var _lamp_pts: Array[Vector3] = [Vector3(-5.95, BED_Y, 9.45), Vector3(-5.95, BED_Y, 12.85)]

# Spectral unmanned wine altar: levitating gilded decanter + 3-tier silver goblet fountain tower
var _decanter_pivot: Node3D
var _decanter_halo: MeshInstance3D
var _decanter_wine_mat: StandardMaterial3D
var _pour_stream: MeshInstance3D
var _pour_stream_mat: StandardMaterial3D
var _pour_particles: GPUParticles3D
var _fountain_light: OmniLight3D
var _pour_timer := -1.0
var _pour_duration := 2.25
var _debug_pour := false
var _wav_pour: AudioStreamWAV

var _walker: CastleWalker
var _seats: Array[Dictionary] = []
var _bar_pt := Vector3(0.0, HALL_Y, -6.55)
var _door_pt := Vector3(0.0, HALL_Y, 7.50)

var _cam: Camera3D
var _cam_yaw := 0.0
var _cam_pitch := -0.09
var _cam_dist := 4.10
var _cam_pos := Vector3(0.0, 1.8, 9.0)
var _cam_dragging := false
var _free_fly := false
var _first_person := false

# Lightning & thunder state
var _lightning_timer := 4.5
var _lightning_flash := 0.0
var _lightning_double := false
var _thunder_delay := -1.0
var _current_preset := 0
var _current_view := 0

# Audio (BGM default OFF per user preference!)
var _sfx_on := true
var _bgm_on := false
var _sfx_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _fire_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _thunder_player: AudioStreamPlayer
var _wav_door_creak: AudioStreamWAV
var _wav_clink: AudioStreamWAV
var _wav_thunder: AudioStreamWAV

# UI
var _hud_layer: CanvasLayer
var _hud_root: Control
var _preset_btns: Array[Button] = []
var _view_btns: Array[Button] = []
var _btn_char: Button
var _btn_cam: Button
var _btn_sfx: Button
var _btn_bgm: Button
var _btn_run: Button
var _btn_drink: Button
var _lbl_status: Label
var _hunt_toast_lbl: Label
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

# Expansion + Dual-Mode Hide-and-Seek subsystems
var _exp_data := {}
var _hunt_audio: CastleHuntAudio
var _hunt: CastleHuntController
var _net: CastleNetManager
var _cli_net_host := false
var _cli_net_join := ""
var _cli_net_port := 28475
var _cli_net_name := ""
var _btn_mode: Button
var _bell_swing := 0.0
var _bell_vel := 0.0
var _press_down_ms := 0
var _press_drag_dist := 0.0
var _peek_yaw_off := 0.0
var _cli_mode := ""
var _cli_open_mode_modal := false

# CLI verification hooks
var _quit_after_frames := -1
var _frame_count := 0
var _hide_ui_cli := false
var _shot_special := ""
var _demo_char := "luna"

const DRINKS := [
	{"name": "猩红月露 · 夜莺酒庄", "price": "¥88", "col": Color(0.58, 0.05, 0.12)},
	{"name": "午夜玫瑰黑茶",       "price": "¥42", "col": Color(0.36, 0.11, 0.14)},
	{"name": "烬火肉桂热红酒",     "price": "¥68", "col": Color(0.66, 0.12, 0.09)},
	{"name": "苍月接骨木苏打",     "price": "¥46", "col": Color(0.46, 0.54, 0.78)},
]

const VIEWPOINTS := [
	{"name": "大厅",     "pos": Vector3(-0.75, HALL_Y, 4.95), "char_yaw": PI + 0.14,  "cam_yaw": -0.16, "cam_pitch": -0.02, "dist": 4.45},
	{"name": "吧台",     "pos": Vector3(1.95, HALL_Y, -5.05), "char_yaw": -2.42,      "cam_yaw": -0.34, "cam_pitch": -0.06, "dist": 3.55},
	{"name": "宴席",     "pos": Vector3(-3.35, HALL_Y, 1.85), "char_yaw": 1.05,       "cam_yaw": 0.92,  "cam_pitch": -0.12, "dist": 3.85},
	{"name": "壁炉",     "pos": Vector3(4.95, HALL_Y, -0.2),  "char_yaw": PI * 0.5,   "cam_yaw": -1.18, "cam_pitch": -0.06, "dist": 3.75},
	{"name": "铁门雨夜", "pos": Vector3(0.0, COURT_Y, 12.2),  "char_yaw": PI,         "cam_yaw": 0.24,  "cam_pitch": -0.04, "dist": 4.10},
]

const PRESETS := [
	{
		"name": "雷雨风暴",
		"sky_top": Color(0.04, 0.06, 0.14),
		"sky_hor": Color(0.11, 0.15, 0.28),
		"moon_col": Color(0.50, 0.66, 1.00),
		"moon_energy": 1.65,
		"fill_col": Color(0.24, 0.28, 0.48),
		"fill_energy": 0.34,
		"ambient_col": Color(0.16, 0.15, 0.24),
		"ambient_energy": 0.48,
		"fog_col": Color(0.08, 0.09, 0.16),
		"fog_dens": 0.016,
		"exposure": 1.08,
		"rose_emit": 1.55,
		"lancet_emit": 1.35,
		"candle_mult": 1.08,
		"rain": true,
		"lightning": true,
	},
	{
		"name": "血月夜雨",
		"sky_top": Color(0.12, 0.03, 0.06),
		"sky_hor": Color(0.32, 0.07, 0.10),
		"moon_col": Color(0.95, 0.32, 0.30),
		"moon_energy": 1.55,
		"fill_col": Color(0.38, 0.14, 0.20),
		"fill_energy": 0.32,
		"ambient_col": Color(0.24, 0.10, 0.14),
		"ambient_energy": 0.46,
		"fog_col": Color(0.18, 0.06, 0.09),
		"fog_dens": 0.018,
		"exposure": 1.06,
		"rose_emit": 1.95,
		"lancet_emit": 1.15,
		"candle_mult": 1.02,
		"rain": true,
		"lightning": false,
	},
	{
		"name": "烛影暖金",
		"sky_top": Color(0.06, 0.07, 0.15),
		"sky_hor": Color(0.18, 0.13, 0.18),
		"moon_col": Color(0.64, 0.72, 0.96),
		"moon_energy": 0.85,
		"fill_col": Color(0.46, 0.30, 0.20),
		"fill_energy": 0.38,
		"ambient_col": Color(0.24, 0.16, 0.12),
		"ambient_energy": 0.56,
		"fog_col": Color(0.14, 0.09, 0.09),
		"fog_dens": 0.011,
		"exposure": 1.14,
		"rose_emit": 1.35,
		"lancet_emit": 0.95,
		"candle_mult": 1.45,
		"rain": false,
		"lightning": false,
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
		elif arg == "--shot-bar":
			_shot_special = "bar"
		elif arg == "--shot-sit-sip":
			_shot_special = "sit_sip"
		elif arg == "--shot-door-rain":
			_shot_special = "door_rain"
		elif arg == "--shot-fireplace":
			_shot_special = "fireplace"
		elif arg == "--shot-pour":
			_shot_special = "pour"
		elif arg == "--shot-stairs":
			_shot_special = "stairs"
		elif arg == "--shot-overlook":
			_shot_special = "overlook"
		elif arg == "--shot-bedroom":
			_shot_special = "bedroom"
		elif arg == "--shot-sleep":
			_shot_special = "sleep"
		elif arg == "--shot-balcony2":
			_shot_special = "balcony2"
		elif arg == "--shot-vanity-sit":
			_shot_special = "vanity_sit"
		elif arg == "--shot-reading-sit":
			_shot_special = "reading_sit"
		elif arg.begins_with("--shot-exp="):
			_shot_special = "exp_" + arg.substr(11)
		elif arg.begins_with("--mode="):
			_cli_mode = arg.substr(7)
		elif arg == "--show-mode-menu":
			_cli_open_mode_modal = true
		elif arg == "--net-host":
			_cli_net_host = true
		elif arg.begins_with("--net-join="):
			_cli_net_join = arg.substr(11)
		elif arg.begins_with("--net-port="):
			_cli_net_port = int(arg.substr(11))
		elif arg.begins_with("--net-name="):
			_cli_net_name = arg.substr(11)

	get_viewport().msaa_3d = Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size(2048, true)

	_setup_env()
	_build_courtyard()
	_build_banquet_hall()
	_build_entrance_doors()
	_build_rose_window_and_bar()
	_build_banquet_table_and_chairs()
	_build_fireplace_and_gallery()
	_build_chandeliers()
	_build_spiral_staircase()
	_build_second_floor_bedroom()
	_build_atmosphere_particles()
	var exp_builder := CastleExpansionBuilder.new()
	_exp_data = exp_builder.build_all(self, _tex_cache, _mat_cache)
	for lm_e in _exp_data.get("lancet_mats", []):
		_lancet_mats.append(lm_e)
	for fl_e in _exp_data.get("flicker_lights", []):
		_flicker_lights.append(fl_e)
	for fm_e in _exp_data.get("flame_meshes", []):
		_flame_meshes.append(fm_e)
	WorldHub.build_portal(self, "castle", Vector3(5.15, HALL_Y, 5.20), -110.0)
	_init_audio()
	_hunt_audio = CastleHuntAudio.new()
	add_child(_hunt_audio)

	_walker = CastleWalker.new()
	add_child(_walker)
	var init_char := WorldHub.saved_char_id if WorldHub.saved_char_id != "" else _demo_char
	_walker.set_character(init_char)
	_sfx_on = WorldHub.saved_sfx_on; _walker.set_sfx_enabled(_sfx_on)
	_bgm_on = WorldHub.saved_bgm_on
	if _bgm_on and _bgm_player != null: _bgm_player.play()
	_walker.char_changed.connect(_on_char_changed)
	_walker.drink_sipped.connect(_on_drink_sipped)
	_walker.ladder_rung_step.connect(func() -> void:
		if _hunt_audio != null: _hunt_audio.play(_hunt_audio.wav_ladder_rung, -5.5, _rng.randf_range(0.92, 1.12)))

	_setup_camera()
	_build_ui()
	_hunt = CastleHuntController.new()
	add_child(_hunt)
	_hunt.setup(self, _walker, _cam, _hunt_audio, _exp_data, _get_doors_state, _ring_belfry_bell, _hide_ui_cli)
	_hunt.toast_requested.connect(_show_toast)
	_hunt.hide_state_changed.connect(func(h: bool, _sp: Dictionary) -> void:
		if h: _peek_yaw_off = 0.0
	)
	_hunt.mode_changed.connect(func(_m: String) -> void: _refresh_status())
	_net = CastleNetManager.new()
	_net.name = "CastleNetManager"
	add_child(_net)
	_net.setup(self, _walker, _hunt, _get_doors_state, func() -> Array: return _exp_data.get("toggle_lights", []))
	_hunt.set_net_manager(_net)
	_net.door_synced.connect(_apply_synced_door)
	_net.light_synced.connect(_apply_synced_light)
	_net.bell_synced.connect(_play_bell_local)
	_net.lightning_synced.connect(_trigger_lightning_local)
	_hunt_audio.set_sfx_enabled(_sfx_on)
	_apply_preset(cli_preset)
	_apply_viewpoint(cli_view)
	var arr_msg := WorldHub.consume_arrival_toast("castle")
	if arr_msg != "": _show_toast(arr_msg)
	if _cli_net_host:
		_net.host_enet(_cli_net_port, _cli_net_name)
		_hunt.open_mode_selector()
		_hunt.call("_switch_modal_tab", true)
	elif _cli_net_join != "":
		_net.join_enet(_cli_net_join, _cli_net_port, _cli_net_name)
		_hunt.open_mode_selector()
		_hunt.call("_switch_modal_tab", true)
	elif _cli_mode != "":
		_hunt.start_mode(_cli_mode, false)
	elif _cli_open_mode_modal:
		_hunt.open_mode_selector()
	elif _shot_special == "" and not _hide_ui_cli:
		_hunt.open_mode_selector()

	if _shot_special == "bar":
		_walker.place_at(Vector3(1.55, HALL_Y, -5.05), -2.52)
		_cam_yaw = -0.34
		_cam_pitch = -0.05
		_cam_dist = 3.55
	elif _shot_special == "pour":
		_debug_pour = true
		_pour_timer = 1.0
		_walker.place_at(Vector3(1.65, HALL_Y, -5.15), -2.55)
		_cam_yaw = -0.26
		_cam_pitch = -0.04
		_cam_dist = 3.45
		_walker.set_drink(DRINKS[0]["name"], DRINKS[0]["col"])
	elif _shot_special == "sit_sip":
		var st: Dictionary = _seats[0]
		_walker.set_drink(DRINKS[0]["name"], DRINKS[0]["col"])
		_walker.sit_on(st["pos"], st["yaw"], st["height"])
		_walker.set_debug_pose(-1.0, 0.0, true)
		_cam_yaw = 1.02
		_cam_pitch = -0.06
		_cam_dist = 2.45
	elif _shot_special == "door_rain":
		_doors_open = true
		_door_ang = 1.65
		_walker.place_at(Vector3(0.25, COURT_Y, 10.6), PI)
		_cam_yaw = 0.28
		_cam_pitch = -0.04
		_cam_dist = 4.2
	elif _shot_special == "fireplace":
		_walker.place_at(Vector3(5.6, HALL_Y, 0.8), 1.95)
		_cam_yaw = -1.32
		_cam_pitch = -0.06
		_cam_dist = 3.75
	elif _shot_special == "stairs":
		_walker.place_at(Vector3(-3.35, HALL_Y, 3.05), -PI * 0.5)
		_cam_yaw = 1.15
		_cam_pitch = 0.08
		_cam_dist = 4.65
	elif _shot_special == "overlook":
		_walker.place_at(Vector3(-0.85, BED_Y, 5.15), PI)
		_cam_yaw = 0.08
		_cam_pitch = -0.26
		_cam_dist = 1.95
	elif _shot_special == "bedroom":
		_bed_door_open = true
		_bed_door_ang = 1.62
		_walker.place_at(Vector3(-0.35, BED_Y, 9.25), -0.85)
		_cam_yaw = -0.78
		_cam_pitch = -0.08
		_cam_dist = 4.10
	elif _shot_special == "sleep":
		_walker.lie_on_bed(Vector3(-4.60, BED_Y + 0.77, 11.15), PI * 0.5)
		_sleep_panel_open = false
		if _duvet_flat != null: _duvet_flat.visible = false
		if _duvet_tucked != null: _duvet_tucked.visible = true
	elif _shot_special == "vanity_sit":
		var st_v: Dictionary = _seats[_seats.size() - 2]
		_walker.sit_on(st_v["pos"], st_v["yaw"], st_v["height"])
		_cam_yaw = -0.78
		_cam_pitch = -0.08
		_cam_dist = 2.45
	elif _shot_special == "reading_sit":
		var st_r: Dictionary = _seats[_seats.size() - 1]
		_walker.sit_on(st_r["pos"], st_r["yaw"], st_r["height"])
		_cam_yaw = -0.75
		_cam_pitch = -0.10
		_cam_dist = 2.65
	elif _shot_special == "balcony2":
		_balc_door_open = true
		_balc_door_ang = 1.62
		_walker.place_at(Vector3(0.0, BED_Y, 15.85), 0.0)
		_cam_yaw = 0.42
		_cam_pitch = -0.04
		_cam_dist = 3.85
	elif _shot_special.begins_with("exp_"):
		_setup_expansion_shot(_shot_special.substr(4))

	_update_camera(0.016)
	_refresh_status()
	if _hide_ui_cli:
		_hud_root.visible = false

	# One-time reflection probe bake once frame geometry is initialized
	_refl_probe = ReflectionProbe.new()
	_refl_probe.position = Vector3(0.0, 3.6, -1.5)
	_refl_probe.size = Vector3(22.0, 9.0, 22.0)
	_refl_probe.intensity = 0.72
	_refl_probe.enable_shadows = false
	_refl_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(_refl_probe)


# ---------- Texture & PBR Material Helpers ----------

func _load_tex(file: String) -> Texture2D:
	if _tex_cache.has(file):
		return _tex_cache[file]
	var path := TEX_DIR + file
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_p):
			var img := Image.load_from_file(abs_p)
			if img != null:
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
	_tex_cache[file] = tex
	return tex


func _pbr_mat(key: String, albedo_f: String, normal_f := "", rough_f := "", uv_scale := Vector2.ONE, rough_val := 0.75, metal := 0.0, n_scale := 1.0, tint := Color.WHITE) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	var at := _load_tex(albedo_f)
	if at != null:
		m.albedo_texture = at
	if normal_f != "":
		var nt := _load_tex(normal_f)
		if nt != null:
			m.normal_enabled = true
			m.normal_texture = nt
			m.normal_scale = n_scale
	if rough_f != "":
		var rt := _load_tex(rough_f)
		if rt != null:
			m.roughness_texture = rt
			m.roughness = 1.0
		else:
			m.roughness = rough_val
	else:
		m.roughness = rough_val
	m.metallic = metal
	m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_cache[key] = m
	return m


func _solid_mat(col: Color, rough := 0.65, metal := 0.0, emit_col := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_e
	return m


func _add_box(parent: Node, sz: Vector3, pos: Vector3, mat: Material, cast_sh := true, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs := 14, cast_sh := true, rot_deg := Vector3.ZERO) -> MeshInstance3D:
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


func _add_point_light(parent: Node, pos: Vector3, col: Color, energy: float, rng_m: float, flicker := false, sh := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = 1.45
	l.shadow_enabled = sh
	parent.add_child(l)
	if flicker:
		_flicker_lights.append({"light": l, "base": energy, "phase": _rng.randf_range(0.0, TAU)})
	return l


func _add_candle(parent: Node, pos: Vector3, h := 0.24, add_holder := true, gold_m: Material = null) -> void:
	if add_holder:
		var gm := gold_m if gold_m != null else _solid_mat(Color(0.82, 0.63, 0.30), 0.30, 0.88)
		_add_cyl(parent, 0.024, 0.046, 0.026, pos + Vector3(0, 0.013, 0), gm, 10, false)
	var wax_m := _solid_mat(Color(0.92, 0.86, 0.74), 0.72, 0.0)
	var base_y := pos.y + (0.026 if add_holder else 0.0)
	_add_cyl(parent, 0.014, 0.016, h, Vector3(pos.x, base_y + h * 0.5, pos.z), wax_m, 8, false)
	var fl_m := _solid_mat(Color(1.0, 0.82, 0.38), 0.2, 0.0, Color(1.0, 0.58, 0.18), 5.2)
	var fl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.017
	sm.height = 0.068
	sm.radial_segments = 8
	fl.mesh = sm
	fl.material_override = fl_m
	fl.position = Vector3(pos.x, base_y + h + 0.032, pos.z)
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(fl)
	_flame_meshes.append(fl)


func _add_candelabra(parent: Node, pos: Vector3, scale_f := 1.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_f
	var gold_m := _solid_mat(Color(0.84, 0.64, 0.28), 0.28, 0.90)
	_add_cyl(root, 0.04, 0.12, 0.05, Vector3(0, 0.025, 0), gold_m, 14, false)
	_add_cyl(root, 0.020, 0.034, 0.44, Vector3(0, 0.24, 0), gold_m, 12, false)
	# Center tall arm
	_add_candle(root, Vector3(0, 0.46, 0), 0.22, true, gold_m)
	# 4 curved-look radial arms
	for i in range(4):
		var a := float(i) * PI * 0.5 + PI * 0.25
		var dx := cos(a) * 0.19
		var dz := sin(a) * 0.19
		_add_box(root, Vector3(0.19, 0.018, 0.018), Vector3(dx * 0.5, 0.36, dz * 0.5), gold_m, false, Vector3(0, -rad_to_deg(a), 0))
		_add_cyl(root, 0.022, 0.016, 0.09, Vector3(dx, 0.40, dz), gold_m, 8, false)
		_add_candle(root, Vector3(dx, 0.44, dz), 0.17, true, gold_m)
	parent.add_child(root)


# ---------- World Environment & Chiaroscuro Oil-Painting Lighting ----------

func _setup_env() -> void:
	_world_env = WorldEnvironment.new()
	_env = Environment.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_curve = 0.22
	_sky_mat.ground_bottom_color = Color(0.03, 0.03, 0.05)
	_sky_mat.ground_horizon_color = Color(0.09, 0.11, 0.18)

	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_exposure = 1.08

	# Varnished oil-painting candlelight bloom & crisp shadow depth
	_env.glow_enabled = true
	_env.glow_intensity = 0.52
	_env.glow_bloom = 0.20
	_env.glow_hdr_threshold = 1.15
	_env.ssao_enabled = true
	_env.ssao_radius = 1.1
	_env.ssao_intensity = 1.55
	_env.ssr_enabled = true
	_env.ssr_max_steps = 40
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.25
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.09
	_env.adjustment_saturation = 1.08

	_world_env.environment = _env
	add_child(_world_env)

	# Slanting moonlight casting dramatic gothic lancet silhouettes across floor!
	_moon_light = DirectionalLight3D.new()
	_moon_light.rotation_degrees = Vector3(-28.0, -72.0, 0.0)
	_moon_light.shadow_enabled = true
	_moon_light.shadow_blur = 1.4
	_moon_light.directional_shadow_max_distance = 76.0
	add_child(_moon_light)

	# Subtle shadowless cold-indigo sky fill for painterly shadow readability
	_fill_light = DirectionalLight3D.new()
	_fill_light.rotation_degrees = Vector3(-42.0, 118.0, 0.0)
	_fill_light.shadow_enabled = false
	add_child(_fill_light)


func _apply_preset(idx: int) -> void:
	_current_preset = idx
	var p: Dictionary = PRESETS[idx]
	_sky_mat.sky_top_color = p["sky_top"]
	_sky_mat.sky_horizon_color = p["sky_hor"]
	_moon_light.light_color = p["moon_col"]
	_moon_light.light_energy = p["moon_energy"]
	_fill_light.light_color = p["fill_col"]
	_fill_light.light_energy = p["fill_energy"]
	_env.ambient_light_color = p["ambient_col"]
	_env.ambient_light_energy = p["ambient_energy"]
	_env.fog_light_color = p["fog_col"]
	_env.fog_density = p["fog_dens"]
	_env.tonemap_exposure = p["exposure"]
	if _rose_mat != null:
		_rose_mat.emission_energy_multiplier = p["rose_emit"]
	for lm in _lancet_mats:
		lm.emission_energy_multiplier = p["lancet_emit"]
	if _rain_particles != null:
		_rain_particles.emitting = p["rain"]
	if _rain_west != null:
		_rain_west.emitting = p["rain"]
	if _rain_balc2 != null:
		_rain_balc2.emitting = p["rain"]
	for re_raw in _exp_data.get("rain_emitters", []):
		(re_raw as GPUParticles3D).emitting = p["rain"]
	var bm_mat: StandardMaterial3D = _exp_data.get("blood_moon_mat")
	if bm_mat != null:
		if idx == 1:
			bm_mat.albedo_color = Color(0.98, 0.24, 0.22); bm_mat.emission = Color(0.96, 0.20, 0.18); bm_mat.emission_energy_multiplier = 3.1
		elif idx == 0:
			bm_mat.albedo_color = Color(0.84, 0.90, 1.0); bm_mat.emission = Color(0.68, 0.80, 1.0); bm_mat.emission_energy_multiplier = 2.6
		else:
			bm_mat.albedo_color = Color(0.99, 0.88, 0.66); bm_mat.emission = Color(0.96, 0.78, 0.48); bm_mat.emission_energy_multiplier = 2.2
	if _rain_player != null:
		if p["rain"] and _sfx_on and not _rain_player.playing:
			_rain_player.play()
		elif (not p["rain"] or not _sfx_on) and _rain_player.playing:
			_rain_player.stop()
	for i in range(_preset_btns.size()):
		_preset_btns[i].modulate = Color(1.0, 0.90, 0.65) if i == idx else Color(0.86, 0.84, 0.86)


# ---------- Stormy Wet Courtyard & Entry Balcony ----------

func _build_courtyard() -> void:
	var g := Node3D.new()
	g.name = "Courtyard"
	add_child(g)

	# Wet glistening dark slate flagstones outside
	var wet_stone_m := _pbr_mat("wet_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(7.0, 7.0), 0.24, 0.08, 1.35, Color(0.72, 0.76, 0.88))
	wet_stone_m.roughness = 0.22
	wet_stone_m.roughness_texture = null
	wet_stone_m.clearcoat_enabled = true
	wet_stone_m.clearcoat = 0.72
	wet_stone_m.clearcoat_roughness = 0.14

	var dry_stone_m := _pbr_mat("gothic_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(4.0, 2.0), 0.78, 0.0, 1.45)
	var iron_m := _solid_mat(Color(0.08, 0.08, 0.10), 0.44, 0.84)

	# Outer stormy courtyard ground + extended dark cliff plane
	_add_box(g, Vector3(36.0, 0.4, 28.0), Vector3(0.0, -0.20, 21.0), wet_stone_m, false)
	# Entry porch stone landing & wide step up into hall
	_add_box(g, Vector3(6.6, 0.14, 2.6), Vector3(0.0, 0.07, 8.75), dry_stone_m, true)
	# Exterior manor stone facade walls flanking porch (height 4.45 ONLY for 1F so 2F side doorways stay 100% open!)
	_add_box(g, Vector3(8.5, 4.45, 0.5), Vector3(-5.8, 2.225, 7.75), dry_stone_m)
	_add_box(g, Vector3(8.5, 4.45, 0.5), Vector3(5.8, 2.225, 7.75), dry_stone_m)
	# Pitched stone porch canopy cleanly supporting 2nd-floor bedroom suite!
	_add_box(g, Vector3(14.4, 0.24, 7.2), Vector3(0.0, BED_Y - 0.12, 11.05), dry_stone_m, true)
	for sx in [-6.7, -2.65, 2.65, 6.7]:
		_add_box(g, Vector3(0.52, BED_Y, 0.52), Vector3(sx, BED_Y * 0.5, 14.3 if absf(sx) > 4.0 else 10.1), dry_stone_m)
		if absf(sx) < 4.0:
			_build_wall_lantern(g, Vector3(sx * 0.82, 2.75, 8.15), iron_m)

	# Manor crest sign mounted cleanly BELOW 2F balcony floor sill!
	var crest_m := _pbr_mat("sign_crest", "sign_crest.png", "", "", Vector2.ONE, 0.45, 0.15)
	_add_box(g, Vector3(3.2, 0.90, 0.10), Vector3(0.0, 3.88, 14.72), crest_m, false)

	# Gothic balustrade & wrought-iron spiked fence surrounding balcony (open wide side gates z: 12.2..16.2 -> Rose Maze & Graveyard!)
	_add_box(g, Vector3(17.6, 0.86, 0.46), Vector3(0.0, 0.43, 17.5), dry_stone_m)
	_add_box(g, Vector3(0.46, 0.86, 4.7), Vector3(-8.8, 0.43, 9.85), dry_stone_m)
	_add_box(g, Vector3(0.46, 0.86, 1.4), Vector3(-8.8, 0.43, 16.9), dry_stone_m)
	_add_box(g, Vector3(0.46, 0.86, 4.7), Vector3(8.8, 0.43, 9.85), dry_stone_m)
	_add_box(g, Vector3(0.46, 0.86, 1.4), Vector3(8.8, 0.43, 16.9), dry_stone_m)
	for ix in range(-8, 9):
		if abs(ix) > 0:
			_add_cyl(g, 0.025, 0.025, 1.35, Vector3(float(ix) * 0.98, 1.48, 17.5), iron_m, 6, false)
	_add_box(g, Vector3(17.2, 0.06, 0.06), Vector3(0.0, 2.02, 17.5), iron_m, false)

	# Two gothic stone lamp pillars framing courtyard path
	for px in [-3.4, 3.4]:
		_add_box(g, Vector3(0.56, 1.85, 0.56), Vector3(px, 0.92, 13.8), dry_stone_m)
		_add_box(g, Vector3(0.68, 0.14, 0.68), Vector3(px, 1.90, 13.8), dry_stone_m)
		_build_wall_lantern(g, Vector3(px, 2.28, 13.8), iron_m)


func _build_wall_lantern(parent: Node, pos: Vector3, iron_m: Material) -> void:
	# Open 4-pillar iron cage so warm amber lantern glass shines brightly!
	var glass_m := _solid_mat(Color(1.0, 0.78, 0.42), 0.22, 0.0, Color(1.0, 0.62, 0.22), 4.8)
	_add_box(parent, Vector3(0.18, 0.26, 0.18), pos, glass_m, false)
	_add_box(parent, Vector3(0.28, 0.04, 0.28), pos + Vector3(0, 0.15, 0), iron_m, false)
	_add_box(parent, Vector3(0.26, 0.04, 0.26), pos + Vector3(0, -0.15, 0), iron_m, false)
	for cx in [-0.11, 0.11]:
		for cz in [-0.11, 0.11]:
			_add_box(parent, Vector3(0.032, 0.30, 0.032), pos + Vector3(cx, 0.0, cz), iron_m, false)
	_add_cyl(parent, 0.025, 0.24, 0.16, pos + Vector3(0, 0.24, 0), iron_m, 6, false)
	_add_point_light(parent, pos, Color(1.0, 0.64, 0.28), 2.8, 9.5, true, false)


# ---------- Grand Banquet Hall Architecture ----------

func _build_banquet_hall() -> void:
	var h := Node3D.new()
	h.name = "BanquetHall"
	add_child(h)

	var marble_m := _pbr_mat("marble_check", "marble_check_albedo.png", "marble_check_normal.png", "marble_check_rough.png", Vector2(0.36, 0.36), 0.28, 0.08, 0.85)
	marble_m.uv1_triplanar = true
	marble_m.uv1_world_triplanar = true
	marble_m.uv1_scale = Vector3(0.36, 0.36, 0.36)
	var carpet_m := _pbr_mat("velvet_carpet", "velvet_carpet_albedo.png", "velvet_carpet_normal.png", "", Vector2(1.0, 3.6), 0.92, 0.0, 0.75)
	var damask_m := _pbr_mat("damask", "damask_albedo.png", "damask_normal.png", "damask_rough.png", Vector2(6.5, 2.5), 0.80, 0.0, 0.52)
	var wood_m := _pbr_mat("dark_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(4.5, 1.2), 0.42, 0.04, 0.24)
	var stone_m := _pbr_mat("hall_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(3.0, 3.0), 0.80, 0.0, 0.78)
	var gold_m := _solid_mat(Color(0.76, 0.58, 0.26), 0.34, 0.86)
	var iron_m := _solid_mat(Color(0.10, 0.09, 0.12), 0.42, 0.82)

	# Main marble checkerboard floor (y = 0.20) split cleanly around Crypt Shaft hole (x: 6.85..8.05, z: -3.55..-2.35)!
	_add_box(h, Vector3(16.55, 0.20, 19.4), Vector3(-1.425, HALL_Y - 0.10, -2.0), marble_m, false) # West of shaft
	_add_box(h, Vector3(1.65, 0.20, 19.4), Vector3(8.875, HALL_Y - 0.10, -2.0), marble_m, false)   # East of shaft
	_add_box(h, Vector3(1.20, 0.20, 8.15), Vector3(7.45, HALL_Y - 0.10, -7.625), marble_m, false)  # North of shaft
	_add_box(h, Vector3(1.20, 0.20, 10.05), Vector3(7.45, HALL_Y - 0.10, 2.675), marble_m, false)  # South of shaft
	# Central crimson velvet runner carpet (slightly proud to avoid z-fighting)
	_add_box(h, Vector3(3.85, 0.016, 14.3), Vector3(0.0, HALL_Y + 0.008, 0.35), carpet_m, false)

	# Coffered dark wood ceiling raised cleanly for 2nd-floor suite & overlook!
	_add_box(h, Vector3(19.8, 0.36, 19.8), Vector3(0.0, 9.05, -2.0), wood_m, false)

	# South entrance wall: 1st-floor doorway (y: 0.2..4.15) AND 2nd-floor bedroom doorway (y: 4.45..7.55)!
	_add_box(h, Vector3(8.1, 9.0, 0.42), Vector3(-5.55, 4.6, 7.50), damask_m)
	_add_box(h, Vector3(8.1, 9.0, 0.42), Vector3(5.55, 4.6, 7.50), damask_m)
	_add_box(h, Vector3(3.2, 0.42, 0.42), Vector3(0.0, 4.30, 7.50), stone_m) # lintel separating 1F & 2F doorways
	_add_box(h, Vector3(3.2, 1.50, 0.42), Vector3(0.0, 8.30, 7.50), damask_m) # header above 2F bedroom doorway
	# Split lower wainscoting cleanly left/right of doorway!
	_add_box(h, Vector3(8.0, 1.55, 0.48), Vector3(-5.55, 0.98, 7.42), wood_m)
	_add_box(h, Vector3(8.0, 1.55, 0.48), Vector3(5.55, 0.98, 7.42), wood_m)
	_add_box(h, Vector3(0.28, 4.05, 0.64), Vector3(-1.62, 2.22, 7.50), stone_m)
	_add_box(h, Vector3(0.28, 4.05, 0.64), Vector3(1.62, 2.22, 7.50), stone_m)
	_add_box(h, Vector3(3.6, 0.38, 0.68), Vector3(0.0, 4.25, 7.50), stone_m)
	# 2F bedroom doorway carved surround
	_add_box(h, Vector3(0.24, 3.15, 0.58), Vector3(-1.44, BED_Y + 1.56, 7.50), stone_m)
	_add_box(h, Vector3(0.24, 3.15, 0.58), Vector3(1.44, BED_Y + 1.56, 7.50), stone_m)
	_add_box(h, Vector3(3.25, 0.28, 0.62), Vector3(0.0, BED_Y + 3.18, 7.50), stone_m)

	# North host/bar wall (behind rose window)
	_add_box(h, Vector3(19.4, 8.2, 0.44), Vector3(0.0, 4.2, -11.55), damask_m)
	_add_box(h, Vector3(19.2, 1.55, 0.48), Vector3(0.0, 0.98, -11.45), wood_m)

	# East fireplace wall (split cleanly for arches to East Crimson Gallery at z: -10.2..-7.8 & z: +2.45..+4.65!)
	_add_box(h, Vector3(0.44, 4.2, 19.4), Vector3(9.55, 6.2, -2.0), damask_m) # upper continuous wall
	_add_box(h, Vector3(0.44, 4.1, 1.35), Vector3(9.55, 2.15, -10.88), damask_m)
	_add_box(h, Vector3(0.44, 4.1, 10.25), Vector3(9.55, 2.15, -2.68), damask_m)
	_add_box(h, Vector3(0.44, 4.1, 2.85), Vector3(9.55, 2.15, 6.08), damask_m)
	_add_box(h, Vector3(0.44, 0.62, 2.45), Vector3(9.55, 3.89, -9.0), stone_m)
	_add_box(h, Vector3(0.44, 0.62, 2.25), Vector3(9.55, 3.89, 3.55), stone_m)
	_add_box(h, Vector3(0.50, 1.55, 1.35), Vector3(9.45, 0.98, -10.88), wood_m)
	_add_box(h, Vector3(0.50, 1.55, 10.25), Vector3(9.45, 0.98, -2.68), wood_m)
	_add_box(h, Vector3(0.50, 1.55, 2.85), Vector3(9.45, 0.98, 6.08), wood_m)
	# Split gold dado trim cleanly around East Gallery arches!
	_add_box(h, Vector3(0.52, 0.14, 1.35), Vector3(9.42, 1.78, -10.88), gold_m, false)
	_add_box(h, Vector3(0.52, 0.14, 10.25), Vector3(9.42, 1.78, -2.68), gold_m, false)
	_add_box(h, Vector3(0.52, 0.14, 2.85), Vector3(9.42, 1.78, 6.08), gold_m, false)

	# West stained-glass lancet wall (split cleanly for arches to West Gothic Library at z: -10.2..-7.8 & z: -1.25..+1.25!)
	_add_box(h, Vector3(0.44, 4.2, 19.4), Vector3(-9.55, 6.2, -2.0), damask_m) # upper continuous wall
	_add_box(h, Vector3(0.44, 4.1, 1.35), Vector3(-9.55, 2.15, -10.88), damask_m)
	_add_box(h, Vector3(0.44, 4.1, 6.55), Vector3(-9.55, 2.15, -4.52), damask_m)
	_add_box(h, Vector3(0.44, 4.1, 6.25), Vector3(-9.55, 2.15, 4.38), damask_m)
	_add_box(h, Vector3(0.44, 0.62, 2.45), Vector3(-9.55, 3.89, -9.0), stone_m)
	_add_box(h, Vector3(0.44, 0.62, 2.55), Vector3(-9.55, 3.89, 0.0), stone_m)
	_add_box(h, Vector3(0.50, 1.55, 1.35), Vector3(-9.45, 0.98, -10.88), wood_m)
	_add_box(h, Vector3(0.50, 1.55, 6.55), Vector3(-9.45, 0.98, -4.52), wood_m)
	_add_box(h, Vector3(0.50, 1.55, 6.25), Vector3(-9.45, 0.98, 4.38), wood_m)
	# Split gold dado trim cleanly around West Library arches!
	_add_box(h, Vector3(0.52, 0.14, 1.35), Vector3(-9.42, 1.78, -10.88), gold_m, false)
	_add_box(h, Vector3(0.52, 0.14, 6.55), Vector3(-9.42, 1.78, -4.52), gold_m, false)
	_add_box(h, Vector3(0.52, 0.14, 6.25), Vector3(-9.42, 1.78, 4.38), gold_m, false)
	# Carved stone arch jambs framing the 4 new side-wing arches!
	for ax in [-9.55, 9.55]:
		for az_pair in [[-10.2, -7.8], [-1.25, 1.25] if ax < 0.0 else [2.45, 4.65]]:
			_add_box(h, Vector3(0.58, 3.70, 0.24), Vector3(ax, 2.02, float(az_pair[0])), stone_m)
			_add_box(h, Vector3(0.58, 3.70, 0.24), Vector3(ax, 2.02, float(az_pair[1])), stone_m)

	var lancet_tex := _load_tex("lancet_glass.png")
	for wz in [-4.6, 4.4]:
		var lm := StandardMaterial3D.new()
		lm.albedo_texture = lancet_tex
		lm.roughness = 0.68
		lm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		lm.emission_enabled = true
		lm.emission_texture = lancet_tex
		lm.emission_energy_multiplier = 1.35
		_lancet_mats.append(lm)

		# Heavy Gothic window recess frame & sill
		_add_box(h, Vector3(0.26, 4.85, 2.55), Vector3(-9.26, 4.22, wz), lm, false)
		_add_box(h, Vector3(0.40, 5.10, 0.24), Vector3(-9.22, 4.22, wz - 1.32), stone_m)
		_add_box(h, Vector3(0.40, 5.10, 0.24), Vector3(-9.22, 4.22, wz + 1.32), stone_m)
		_add_box(h, Vector3(0.48, 0.22, 2.95), Vector3(-9.18, 1.74, wz), stone_m)
		# Pointed Gothic crown arch blocks
		_add_box(h, Vector3(0.42, 0.28, 1.55), Vector3(-9.20, 6.86, wz - 0.62), stone_m, true, Vector3(26.0, 0, 0))
		_add_box(h, Vector3(0.42, 0.28, 1.55), Vector3(-9.20, 6.86, wz + 0.62), stone_m, true, Vector3(-26.0, 0, 0))
		# Soft indigo moonlight spill bouncing off the lancet stained glass!
		_add_point_light(h, Vector3(-7.6, 3.8, wz), Color(0.42, 0.56, 0.96), 2.8, 12.5, false, false)

	# Fluted Gothic pilasters & ribbed overhead transverse stone arches
	for az in [-6.8, -2.2, 2.2, 6.4]:
		for sx in [-9.18, 9.18]:
			_add_box(h, Vector3(0.68, 7.85, 0.68), Vector3(sx, 4.10, az), stone_m)
			_add_box(h, Vector3(0.84, 0.26, 0.84), Vector3(sx, 7.60, az), stone_m)
			# Decorative antique brass sconce mounted halfway up each pillar
			if az != 6.4:
				var sign_x := -1.0 if sx > 0 else 1.0
				_add_box(h, Vector3(0.18, 0.26, 0.14), Vector3(sx + sign_x * 0.40, 2.75, az), gold_m, false)
				_add_candle(h, Vector3(sx + sign_x * 0.48, 2.88, az - 0.12), 0.19, true, gold_m)
				_add_candle(h, Vector3(sx + sign_x * 0.48, 2.88, az + 0.12), 0.19, true, gold_m)
				_add_point_light(h, Vector3(sx + sign_x * 0.72, 3.16, az), Color(1.0, 0.64, 0.28), 1.45, 7.5, true, false)
		# Overhead pointed arch beam spanning East <-> West
		_add_box(h, Vector3(18.6, 0.48, 0.52), Vector3(0.0, 7.82, az), stone_m, false)
		_add_box(h, Vector3(9.8, 0.34, 0.42), Vector3(-4.6, 7.42, az), stone_m, false, Vector3(0, 0, 8.0))
		_add_box(h, Vector3(9.8, 0.34, 0.42), Vector3(4.6, 7.42, az), stone_m, false, Vector3(0, 0, -8.0))
		# Dark wrought-iron tie accents
		_add_box(h, Vector3(18.4, 0.08, 0.08), Vector3(0.0, 6.80, az), iron_m, false)


# ---------- Heavy Pushable Carved Iron & Oak Double Doors ----------

func _build_entrance_doors() -> void:
	var oak_m := _pbr_mat("door_oak", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(1.0, 2.0), 0.48, 0.06, 0.28, Color(0.76, 0.66, 0.60))
	var iron_m := _solid_mat(Color(0.09, 0.09, 0.11), 0.38, 0.88)
	var gold_m := _solid_mat(Color(0.84, 0.66, 0.30), 0.28, 0.90)

	_door_l_pivot = Node3D.new()
	_door_l_pivot.position = Vector3(-1.48, HALL_Y, 7.50)
	add_child(_door_l_pivot)
	_build_single_door_leaf(_door_l_pivot, 0.74, oak_m, iron_m, gold_m, true)

	_door_r_pivot = Node3D.new()
	_door_r_pivot.position = Vector3(1.48, HALL_Y, 7.50)
	add_child(_door_r_pivot)
	_build_single_door_leaf(_door_r_pivot, -0.74, oak_m, iron_m, gold_m, false)


func _build_single_door_leaf(pivot: Node3D, cx: float, oak_m: Material, iron_m: Material, gold_m: Material, is_left: bool) -> void:
	_add_box(pivot, Vector3(1.46, 3.92, 0.16), Vector3(cx, 1.96, 0.0), oak_m)
	# Ornate wrought-iron strap hinges & central cross lattice
	for hy in [0.65, 1.95, 3.25]:
		_add_box(pivot, Vector3(1.38, 0.11, 0.20), Vector3(cx, hy, 0.0), iron_m, false)
	_add_box(pivot, Vector3(0.08, 3.6, 0.20), Vector3(cx, 1.96, 0.0), iron_m, false)
	# Ring knocker handles (both sides so visible from storm courtyard & hall!)
	var handle_x := cx + (0.48 if is_left else -0.48)
	for side_z in [-0.12, 0.12]:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.075
		tm.outer_radius = 0.10
		var ring := MeshInstance3D.new()
		ring.mesh = tm
		ring.material_override = gold_m
		ring.position = Vector3(handle_x, 1.38, side_z)
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(ring)


# ---------- Hero Rose Window, Velvet Bar & Wine Menu ----------

func _build_rose_window_and_bar() -> void:
	var b := Node3D.new()
	b.name = "BarAndRose"
	add_child(b)

	var marble_m := _pbr_mat("dais_marble", "marble_check_albedo.png", "marble_check_normal.png", "marble_check_rough.png", Vector2(4.0, 2.0), 0.24, 0.1, 0.9, Color(0.84, 0.78, 0.80))
	var wood_m := _pbr_mat("bar_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(3.0, 1.0), 0.38, 0.05, 0.24)
	var velvet_m := _solid_mat(Color(0.28, 0.032, 0.062), 0.88, 0.03)
	var gold_m := _solid_mat(Color(0.86, 0.66, 0.30), 0.28, 0.90)
	var stone_m := _pbr_mat("rose_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(2.0, 2.0), 0.76, 0.0, 1.3)

	# Raised marble dais behind bar
	_add_box(b, Vector3(13.6, 0.16, 4.15), Vector3(0.0, HALL_Y + 0.08, -9.45), marble_m, true)
	_add_box(b, Vector3(13.6, 0.08, 0.34), Vector3(0.0, HALL_Y + 0.04, -7.22), marble_m, false)

	# Colossal Stained-Glass Rose Window directly behind Velvet!
	var rtex := _load_tex("rose_window.png")
	_rose_mat = StandardMaterial3D.new()
	_rose_mat.albedo_texture = rtex
	_rose_mat.roughness = 0.72
	_rose_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_rose_mat.emission_enabled = true
	_rose_mat.emission_texture = rtex
	_rose_mat.emission_energy_multiplier = 1.55

	var rmesh := CylinderMesh.new()
	rmesh.top_radius = 2.38
	rmesh.bottom_radius = 2.38
	rmesh.height = 0.12
	rmesh.radial_segments = 36
	var rnode := MeshInstance3D.new()
	rnode.mesh = rmesh
	rnode.material_override = _rose_mat
	rnode.position = Vector3(0.0, 4.78, -11.28)
	rnode.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	rnode.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(rnode)

	# Carved stone torus surround frame for Rose Window
	var ftor := TorusMesh.new()
	ftor.inner_radius = 2.28
	ftor.outer_radius = 2.58
	ftor.rings = 36
	var fnode := MeshInstance3D.new()
	fnode.mesh = ftor
	fnode.material_override = stone_m
	fnode.position = Vector3(0.0, 4.78, -11.22)
	fnode.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	b.add_child(fnode)

	# Backlit crimson-blue rose halo light illuminating Velvet's hair & dress!
	_add_point_light(b, Vector3(0.0, 4.55, -9.85), Color(0.92, 0.34, 0.48), 3.6, 12.0, false, false)

	# Curved-feel Dark Mahogany & Tufted Velvet Bar Counter
	_add_box(b, Vector3(5.8, 0.96, 0.66), Vector3(0.0, DAIS_Y + 0.48, -7.75), wood_m)
	_add_box(b, Vector3(6.15, 0.10, 0.86), Vector3(0.0, DAIS_Y + 1.00, -7.75), marble_m) # bar top y = 1.36
	# Tufted crimson velvet front fascia + gold studs
	for ix in range(-2, 3):
		_add_box(b, Vector3(0.96, 0.72, 0.08), Vector3(float(ix) * 1.12, DAIS_Y + 0.48, -7.40), velvet_m, false)
	_add_cyl(b, 0.025, 0.025, 5.8, Vector3(0.0, HALL_Y + 0.22, -7.12), gold_m, 10, false, Vector3(0, 0, 90))

	# Bar countertop flanking gilded candelabras + centerpiece Spectral Goblet Fountain Tower & Levitating Decanter!
	_add_candelabra(b, Vector3(-2.35, DAIS_Y + 1.05, -7.75), 0.85)
	_add_candelabra(b, Vector3(2.35, DAIS_Y + 1.05, -7.75), 0.85)
	_add_point_light(b, Vector3(-2.35, DAIS_Y + 1.72, -7.55), Color(1.0, 0.64, 0.28), 1.85, 7.0, true, false)
	_add_point_light(b, Vector3(2.35, DAIS_Y + 1.72, -7.55), Color(1.0, 0.64, 0.28), 1.85, 7.0, true, false)
	_build_spectral_wine_altar(b, Vector3(0.0, DAIS_Y + 1.05, -7.75), gold_m)

	# Backlit Liquor & Wine Shelf behind Velvet (z = -10.85)
	_add_box(b, Vector3(5.2, 2.35, 0.42), Vector3(0.0, DAIS_Y + 1.18, -11.02), wood_m)
	var b_cols := [
		Color(0.62, 0.06, 0.14), Color(0.84, 0.48, 0.12),
		Color(0.14, 0.46, 0.26), Color(0.42, 0.08, 0.18),
	]
	for shelf_y in [DAIS_Y + 0.65, DAIS_Y + 1.25, DAIS_Y + 1.85]:
		_add_box(b, Vector3(4.9, 0.05, 0.36), Vector3(0.0, shelf_y, -10.84), gold_m, false)
		for bi in range(11):
			var bx := -2.1 + float(bi) * 0.42
			var bc: Color = b_cols[(bi + int(shelf_y * 10.0)) % b_cols.size()]
			var bm := _solid_mat(bc, 0.14, 0.12, bc, 0.45)
			_add_cyl(b, 0.036, 0.044, 0.28, Vector3(bx, shelf_y + 0.16, -10.82), bm, 8, false)
			_add_cyl(b, 0.016, 0.022, 0.10, Vector3(bx, shelf_y + 0.34, -10.82), bm, 8, false)
	_add_point_light(b, Vector3(0.0, DAIS_Y + 1.65, -10.35), Color(1.0, 0.56, 0.24), 2.3, 6.5, false, false)

	# Framed Victorian Gold-Foil Wine Menu cleanly spaced on right dais wall
	var menu_m := _pbr_mat("sign_wine_menu", "sign_wine_menu.png", "", "", Vector2.ONE, 0.48, 0.08)
	_add_box(b, Vector3(2.26, 1.50, 0.08), Vector3(4.35, 2.74, -11.24), gold_m, false)
	_add_box(b, Vector3(2.08, 1.34, 0.09), Vector3(4.35, 2.74, -11.22), menu_m, false)
	_add_point_light(b, Vector3(4.35, 3.68, -10.55), Color(1.0, 0.72, 0.36), 1.4, 5.2, false, false)

	# Open-front Gothic Bookcases flanking dais wings (clear of wine menu!)
	for wx in [-7.65, 7.65]:
		_add_box(b, Vector3(2.3, 3.4, 0.10), Vector3(wx, DAIS_Y + 1.70, -11.24), wood_m, false) # back panel
		_add_box(b, Vector3(0.10, 3.4, 0.54), Vector3(wx - 1.10, DAIS_Y + 1.70, -10.98), wood_m) # left side
		_add_box(b, Vector3(0.10, 3.4, 0.54), Vector3(wx + 1.10, DAIS_Y + 1.70, -10.98), wood_m) # right side
		_add_box(b, Vector3(2.38, 0.14, 0.60), Vector3(wx, DAIS_Y + 3.42, -10.98), wood_m, false) # cornice top
		for sy in [DAIS_Y + 0.68, DAIS_Y + 1.36, DAIS_Y + 2.04, DAIS_Y + 2.72]:
			_add_box(b, Vector3(2.14, 0.06, 0.50), Vector3(wx, sy, -10.98), wood_m, false)
			for ki in range(8):
				var bc := Color(0.42, 0.08, 0.10) if ki % 3 == 0 else (Color(0.16, 0.20, 0.32) if ki % 3 == 1 else Color(0.32, 0.22, 0.12))
				_add_box(b, Vector3(0.18, 0.38, 0.26), Vector3(wx - 0.84 + float(ki) * 0.24, sy + 0.22, -10.96), _solid_mat(bc, 0.78, 0.0), false)

	# 3 Sittable Tufted-Velvet Brass Bar Stools
	for sx in [-1.65, 0.0, 1.65]:
		var sp := Vector3(sx, HALL_Y, -6.58)
		_add_cyl(b, 0.22, 0.24, 0.04, sp + Vector3(0, 0.02, 0), gold_m, 14, false)
		_add_cyl(b, 0.036, 0.036, 0.60, sp + Vector3(0, 0.32, 0), gold_m, 10, false)
		_add_cyl(b, 0.22, 0.21, 0.10, sp + Vector3(0, 0.64, 0), velvet_m, 14, true)
		_seats.append({"pos": sp, "yaw": PI, "height": 0.66, "label": "高脚吧台椅"})


# ---------- Grand Banquet Long Table & High-Back Velvet Chairs ----------

func _build_banquet_table_and_chairs() -> void:
	var t := Node3D.new()
	t.name = "BanquetTable"
	add_child(t)

	var wood_m := _pbr_mat("table_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.0, 4.0), 0.36, 0.06, 0.22)
	var runner_m := _pbr_mat("table_runner", "velvet_carpet_albedo.png", "velvet_carpet_normal.png", "", Vector2(1.0, 2.2), 0.90, 0.0, 0.45)
	var velvet_m := _solid_mat(Color(0.28, 0.032, 0.062), 0.90, 0.02)
	var gold_m := _solid_mat(Color(0.84, 0.65, 0.28), 0.28, 0.90)
	var finial_m := _solid_mat(Color(0.62, 0.45, 0.19), 0.46, 0.78)
	var silver_m := _solid_mat(Color(0.86, 0.84, 0.82), 0.22, 0.90)
	var wine_m := _solid_mat(Color(0.56, 0.05, 0.12), 0.12, 0.06, Color(0.36, 0.03, 0.06), 0.22)

	# Heavy carved oak tabletop (top at y = 0.98)
	_add_box(t, Vector3(2.15, 0.10, 7.20), Vector3(0.0, HALL_Y + 0.76, 0.0), wood_m, true)
	_add_box(t, Vector3(1.10, 0.02, 7.26), Vector3(0.0, HALL_Y + 0.82, 0.0), runner_m, false)
	for lx in [-0.78, 0.78]:
		for lz in [-2.85, 0.0, 2.85]:
			_add_box(t, Vector3(0.18, 0.74, 0.18), Vector3(lx, HALL_Y + 0.37, lz), wood_m)
	# Ornate table stretcher beam
	_add_box(t, Vector3(0.14, 0.10, 6.2), Vector3(0.0, HALL_Y + 0.22, 0.0), wood_m, false)

	# 3 Towering 5-Branch Gilded Candelabras lighting the banquet centerpiece!
	for cz in [-2.2, 0.0, 2.2]:
		_add_candelabra(t, Vector3(0.0, HALL_Y + 0.83, cz), 1.0)
		_add_point_light(t, Vector3(0.0, HALL_Y + 1.56, cz), Color(1.0, 0.64, 0.26), 3.1, 10.5, true, false)

	# 8 High-Back Crimson Velvet Gothic Chairs + Place Settings (plates + silver goblets)
	for cz in [-2.4, -0.8, 0.8, 2.4]:
		for sx in [-1.52, 1.52]:
			var face_yaw := PI * 0.5 if sx < 0.0 else -PI * 0.5
			var cp := Vector3(sx, HALL_Y, cz)
			_build_gothic_chair(t, cp, face_yaw, wood_m, velvet_m, finial_m)
			_seats.append({"pos": cp, "yaw": face_yaw, "height": 0.48, "label": "天鹅绒宴椅"})

			# Dinner plate & brimming silver wine goblet in front of each seat
			var px: float = -0.74 if sx < 0.0 else 0.74
			_add_cyl(t, 0.14, 0.12, 0.018, Vector3(px, HALL_Y + 0.82, cz), silver_m, 14, false)
			var gx: float = -0.52 if sx < 0.0 else 0.52
			var gz: float = float(cz) + (0.18 if sx < 0.0 else -0.18)
			_add_cyl(t, 0.012, 0.036, 0.018, Vector3(gx, HALL_Y + 0.82, gz), silver_m, 10, false)
			_add_cyl(t, 0.008, 0.008, 0.08, Vector3(gx, HALL_Y + 0.86, gz), silver_m, 8, false)
			_add_cyl(t, 0.040, 0.020, 0.068, Vector3(gx, HALL_Y + 0.93, gz), silver_m, 12, false)
			_add_cyl(t, 0.036, 0.032, 0.010, Vector3(gx, HALL_Y + 0.96, gz), wine_m, 10, false)


func _build_gothic_chair(parent: Node, pos: Vector3, yaw: float, wood_m: Material, velvet_m: Material, gold_m: Material) -> void:
	var c := Node3D.new()
	c.position = pos
	c.rotation.y = yaw
	for lx in [-0.21, 0.21]:
		for lz in [-0.20, 0.20]:
			_add_box(c, Vector3(0.055, 0.46, 0.055), Vector3(lx, 0.23, lz), wood_m, false)
	_add_box(c, Vector3(0.50, 0.075, 0.48), Vector3(0.0, 0.47, 0.0), velvet_m, true)
	# Tall pointed gothic backrest behind local -Z (person sits facing +Z)
	_add_box(c, Vector3(0.48, 0.86, 0.07), Vector3(0.0, 0.90, -0.22), wood_m, true)
	_add_box(c, Vector3(0.38, 0.72, 0.08), Vector3(0.0, 0.90, -0.20), velvet_m, false)
	# Gold crest finial atop chair back
	_add_box(c, Vector3(0.14, 0.14, 0.07), Vector3(0.0, 1.38, -0.22), gold_m, false, Vector3(0, 0, 45))
	parent.add_child(c)


# ---------- Fireplace & Oil-Painting Gallery Wall ----------

func _build_fireplace_and_gallery() -> void:
	var f := Node3D.new()
	f.name = "FireplaceAndGallery"
	add_child(f)

	var stone_m := _pbr_mat("hearth_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(2.0, 2.0), 0.72, 0.0, 1.35, Color(0.68, 0.64, 0.66))
	var gold_m := _solid_mat(Color(0.84, 0.65, 0.28), 0.28, 0.90)
	var finial_m := _solid_mat(Color(0.62, 0.45, 0.19), 0.46, 0.78)
	var ash_m := _solid_mat(Color(0.08, 0.06, 0.06), 0.96, 0.0)
	var ember_m := _solid_mat(Color(0.28, 0.08, 0.04), 0.9, 0.0, Color(1.0, 0.34, 0.06), 2.4)

	# Monumental carved dark stone hearth centered on East wall (x = 9.0, z = -0.2)
	var hx := 8.85
	var hz := -0.2
	_add_box(f, Vector3(1.25, 0.18, 4.10), Vector3(hx - 0.18, HALL_Y + 0.09, hz), stone_m)
	_add_box(f, Vector3(1.05, 2.25, 0.72), Vector3(hx, HALL_Y + 1.25, hz - 1.55), stone_m)
	_add_box(f, Vector3(1.05, 2.25, 0.72), Vector3(hx, HALL_Y + 1.25, hz + 1.55), stone_m)
	_add_box(f, Vector3(1.25, 0.38, 4.18), Vector3(hx - 0.08, HALL_Y + 2.42, hz), stone_m) # wide mantle shelf
	_add_box(f, Vector3(0.75, 2.85, 3.25), Vector3(hx + 0.28, HALL_Y + 3.85, hz), stone_m) # chimney breast
	_add_box(f, Vector3(0.18, 1.95, 2.45), Vector3(hx + 0.24, HALL_Y + 1.15, hz), ash_m, false)
	# Brass fireplace fender trim & mantle candelabras
	_add_candelabra(f, Vector3(hx - 0.20, HALL_Y + 2.61, hz - 1.38), 0.75)
	_add_candelabra(f, Vector3(hx - 0.20, HALL_Y + 2.61, hz + 1.38), 0.75)

	# Logs + iron grate + soft flickering hearth flame particles (no egg blobs!)
	var iron_m := _solid_mat(Color(0.08, 0.08, 0.10), 0.45, 0.85)
	for gi in range(6):
		_add_box(f, Vector3(0.032, 0.44, 0.032), Vector3(hx - 0.36, HALL_Y + 0.38, hz - 0.72 + float(gi) * 0.29), iron_m, false)
	_add_box(f, Vector3(0.036, 0.038, 1.56), Vector3(hx - 0.36, HALL_Y + 0.34, hz), iron_m, false)
	_add_box(f, Vector3(0.036, 0.038, 1.56), Vector3(hx - 0.36, HALL_Y + 0.54, hz), iron_m, false)
	for li in [-0.45, 0.0, 0.45]:
		_add_cyl(f, 0.095, 0.105, 1.08, Vector3(hx + 0.04, HALL_Y + 0.28, hz + li * 0.62), ember_m, 8, false, Vector3(90, 12 * li, 0))
	# Soft radial flame texture for realistic rising orange/gold hearth fire
	var fgrad := Gradient.new()
	fgrad.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
	fgrad.colors = PackedColorArray([
		Color(1.0, 0.90, 0.46, 0.92),
		Color(1.0, 0.42, 0.08, 0.72),
		Color(0.65, 0.08, 0.02, 0.22),
		Color(0.18, 0.02, 0.01, 0.0),
	])
	var fgt := GradientTexture2D.new()
	fgt.gradient = fgrad
	fgt.fill = GradientTexture2D.FILL_RADIAL
	fgt.fill_from = Vector2(0.5, 0.65)
	fgt.fill_to = Vector2(0.95, 0.65)
	fgt.width = 64
	fgt.height = 64
	var fmat := StandardMaterial3D.new()
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.albedo_texture = fgt
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fmat.disable_receive_shadows = true
	var fp := GPUParticles3D.new()
	fp.position = Vector3(hx + 0.06, HALL_Y + 0.34, hz)
	fp.amount = 64
	fp.lifetime = 0.78
	fp.preprocess = 1.2
	var fpm := ParticleProcessMaterial.new()
	fpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fpm.emission_box_extents = Vector3(0.12, 0.06, 0.56)
	fpm.direction = Vector3(0.0, 1.0, 0.0)
	fpm.spread = 14.0
	fpm.gravity = Vector3(-0.08, 1.35, 0.0)
	fpm.initial_velocity_min = 0.35
	fpm.initial_velocity_max = 0.85
	fpm.scale_min = 0.65
	fpm.scale_max = 1.35
	fp.process_material = fpm
	var fq := QuadMesh.new()
	fq.size = Vector2(0.58, 0.78)
	fq.material = fmat
	fp.draw_pass_1 = fq
	fp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(fp)

	_hearth_light = _add_point_light(f, Vector3(hx - 0.85, HALL_Y + 1.25, hz), Color(1.0, 0.48, 0.16), 5.6, 15.0, false, true)

	# Two Gilded Framed Oil Paintings flanking fireplace (South painting shifted clear of East Gallery arch!)
	var paintings := [
		{"tex": "painting_moon_castle.png", "z": -5.05},
		{"tex": "painting_blood_rose.png",  "z": 6.10},
	]
	for p in paintings:
		var pm := _pbr_mat("paint_" + p["tex"], p["tex"], "", "", Vector2.ONE, 0.36, 0.05)
		_add_box(f, Vector3(0.10, 2.38, 1.94), Vector3(9.30, 3.65, p["z"]), gold_m, false)
		_add_box(f, Vector3(0.12, 2.16, 1.72), Vector3(9.28, 3.65, p["z"]), pm, false)
		_add_point_light(f, Vector3(8.55, 4.95, p["z"]), Color(1.0, 0.72, 0.36), 1.45, 5.2, false, false)


# ---------- Twin Wrought-Iron & Crystal Chandeliers ----------

func _build_chandeliers() -> void:
	var iron_m := _solid_mat(Color(0.08, 0.08, 0.10), 0.38, 0.86)
	var gold_m := _solid_mat(Color(0.84, 0.64, 0.28), 0.26, 0.90)
	var crys_m := _solid_mat(Color(0.95, 0.94, 0.98), 0.08, 0.12, Color(1.0, 0.84, 0.62), 1.25)

	for cz in [-2.6, 2.6]:
		var ch := Node3D.new()
		ch.position = Vector3(0.0, 5.05, cz)
		add_child(ch)
		_add_cyl(ch, 0.032, 0.032, 3.05, Vector3(0, 1.52, 0), iron_m, 8, false)
		# Lower & upper wrought-iron hoops
		for ring_cfg in [{"r": 1.15, "y": 0.0}, {"r": 0.68, "y": 0.56}]:
			var tm := TorusMesh.new()
			tm.inner_radius = ring_cfg["r"] - 0.045
			tm.outer_radius = ring_cfg["r"] + 0.045
			var rn := MeshInstance3D.new()
			rn.mesh = tm
			rn.material_override = iron_m
			rn.position.y = ring_cfg["y"]
			rn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ch.add_child(rn)
			var count := 8 if ring_cfg["r"] > 0.9 else 4
			for i in range(count):
				var a := float(i) * TAU / float(count)
				var rr: float = float(ring_cfg["r"])
				var px: float = cos(a) * rr
				var pz: float = sin(a) * rr
				_add_candle(ch, Vector3(px, float(ring_cfg["y"]) + 0.04, pz), 0.19, true, gold_m)
				# Hanging crystal teardrop prism
				var dp := MeshInstance3D.new()
				var dm := SphereMesh.new()
				dm.radius = 0.035
				dm.height = 0.12
				dp.mesh = dm
				dp.material_override = crys_m
				dp.position = Vector3(px, ring_cfg["y"] - 0.12, pz)
				dp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ch.add_child(dp)
		# Main warm overhead fill glow (no heavy shadow per candle — silky 60fps!)
		_add_point_light(ch, Vector3(0.0, -0.35, 0.0), Color(1.0, 0.68, 0.34), 4.2, 16.0, true, false)


func _build_spiral_staircase() -> void:
	# Luxury carved-walnut, crimson-velvet & wrought-iron spiral staircase rising to the 2F overlook!
	var s := Node3D.new()
	s.name = "SpiralStaircase"
	add_child(s)

	var wood_m := _pbr_mat("stair_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.0, 1.0), 0.40, 0.05, 0.24)
	var velvet_m := _solid_mat(Color(0.32, 0.04, 0.07), 0.90, 0.02)
	var iron_m := _solid_mat(Color(0.09, 0.09, 0.11), 0.38, 0.88)
	var gold_m := _solid_mat(Color(0.84, 0.65, 0.28), 0.28, 0.90)

	# Central turned walnut & gold column rising cleanly to balcony rail height
	_add_cyl(s, 0.23, 0.27, BED_Y + 0.95, Vector3(STAIR_CX, (BED_Y + 0.95) * 0.5 + 0.1, STAIR_CZ), wood_m, 16, true)
	_add_cyl(s, 0.31, 0.31, 0.10, Vector3(STAIR_CX, BED_Y + 1.05, STAIR_CZ), gold_m, 16, false)

	var steps := 25
	var rise := (BED_Y - HALL_Y) / float(steps)
	for i in range(steps):
		var a := float(i) * (STAIR_SWEEP / float(steps))
		var sy := HALL_Y + rise * float(i + 1)
		var step_node := Node3D.new()
		step_node.position = Vector3(STAIR_CX, sy, STAIR_CZ)
		step_node.rotation.y = -a # radial arm extends along +X at a = 0!
		s.add_child(step_node)

		var r_mid := (STAIR_R_IN + STAIR_R_OUT) * 0.5
		var span := STAIR_R_OUT - STAIR_R_IN
		# Thick carved oak tread + crimson velvet stair runner strip
		_add_box(step_node, Vector3(span, 0.08, 0.44), Vector3(r_mid, -0.04, 0.0), wood_m, true)
		_add_box(step_node, Vector3(span - 0.14, 0.016, 0.30), Vector3(r_mid, 0.008, 0.0), velvet_m, false)
		# Brass edge nosing & ornate outer wrought-iron baluster post
		_add_box(step_node, Vector3(0.03, 0.03, 0.32), Vector3(STAIR_R_OUT - 0.08, 0.01, 0.0), gold_m, false)
		_add_cyl(step_node, 0.022, 0.024, 0.96, Vector3(STAIR_R_OUT - 0.06, 0.48, 0.12), iron_m, 8, false)
		# Sleek dark wrought-iron handrail link segment with tiny brass cap accents
		if i < steps - 1:
			_add_box(step_node, Vector3(0.065, 0.055, 0.56), Vector3(STAIR_R_OUT - 0.06, 0.96 + rise * 0.5, 0.24), iron_m, false, Vector3(-rad_to_deg(atan2(rise, 0.50)), 0, 0))
	# Welcoming warm brass floor lantern at base of stairs
	_add_point_light(s, Vector3(STAIR_CX + 1.85, HALL_Y + 1.25, STAIR_CZ + 0.55), Color(1.0, 0.68, 0.32), 2.2, 6.8, true, false)
	_add_point_light(s, Vector3(STAIR_CX + 0.2, BED_Y + 1.5, STAIR_CZ + 1.1), Color(1.0, 0.68, 0.36), 1.8, 6.5, false, false)


func _build_second_floor_bedroom() -> void:
	# 1. Indoor Overlook Balcony (z: +4.60..+7.45, overlooking entire banquet hall & rose window!)
	var b2 := Node3D.new()
	b2.name = "SecondFloorSuite"
	add_child(b2)

	var wood_m := _pbr_mat("bed_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(4.0, 2.0), 0.42, 0.04, 0.24)
	var damask_m := _pbr_mat("bed_damask", "damask_albedo.png", "damask_normal.png", "damask_rough.png", Vector2(5.0, 2.0), 0.80, 0.0, 0.48)
	var carpet_m := _pbr_mat("bed_carpet", "velvet_carpet_albedo.png", "velvet_carpet_normal.png", "", Vector2(1.0, 2.4), 0.92, 0.0, 0.55)
	var stone_m := _pbr_mat("bed_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(3.0, 2.0), 0.78, 0.0, 0.85)
	var wet_stone_m := _pbr_mat("wet_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(7.0, 7.0), 0.24, 0.08, 1.35, Color(0.72, 0.76, 0.88))
	var velvet_m := _solid_mat(Color(0.32, 0.036, 0.068), 0.88, 0.03)
	var cream_m := _solid_mat(Color(0.92, 0.86, 0.78), 0.86, 0.0)
	var gold_m := _solid_mat(Color(0.84, 0.65, 0.28), 0.30, 0.88)
	var iron_m := _solid_mat(Color(0.09, 0.09, 0.11), 0.40, 0.86)
	var silk_m := _solid_mat(Color(0.46, 0.06, 0.11, 0.62), 0.65, 0.02)
	silk_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Indoor overlook floor slab & plush crimson corridor runner
	_add_box(b2, Vector3(14.4, 0.24, 2.95), Vector3(0.0, BED_Y - 0.12, 6.02), wood_m, true)
	_add_box(b2, Vector3(13.2, 0.018, 1.25), Vector3(0.0, BED_Y + 0.009, 6.18), carpet_m, false)

	# Carved Gothic balustrade facing North over banquet hall (leaving west stair landing open x: -6.9..-4.9!)
	_add_box(b2, Vector3(12.2, 0.12, 0.16), Vector3(1.15, BED_Y + 1.02, 4.62), gold_m, false)
	for rx in range(-4, 8):
		_add_box(b2, Vector3(0.08, 0.96, 0.08), Vector3(float(rx), BED_Y + 0.52, 4.62), iron_m, false)
	_add_box(b2, Vector3(0.18, 1.08, 0.18), Vector3(-4.95, BED_Y + 0.54, 4.62), wood_m)
	_add_box(b2, Vector3(0.18, 1.08, 0.18), Vector3(7.15, BED_Y + 0.54, 4.62), wood_m)

	# 2F Bedroom Double Doors (z = 7.50, x: -1.30..+1.30, y: BED_Y..BED_Y+3.08)
	_bed_door_l = Node3D.new()
	_bed_door_l.position = Vector3(-1.30, BED_Y, 7.50)
	add_child(_bed_door_l)
	_build_room_door_leaf(_bed_door_l, 0.65, 1.28, 3.05, wood_m, iron_m, gold_m, true)
	_bed_door_r = Node3D.new()
	_bed_door_r.position = Vector3(1.30, BED_Y, 7.50)
	add_child(_bed_door_r)
	_build_room_door_leaf(_bed_door_r, -0.65, 1.28, 3.05, wood_m, iron_m, gold_m, false)

	# 2. Enclosed Master Bedroom Suite (x: -7.0..+7.0, z: +7.50..+14.60, y: BED_Y..8.85)
	_add_box(b2, Vector3(14.4, 0.28, 7.45), Vector3(0.0, 8.85, 11.15), wood_m, false) # ceiling
	# West & East bedroom walls split cleanly for WIDE doorways at z: 8.15..9.75 -> Mirror Hall & Stargazing Study!
	for sx in [-7.05, 7.05]:
		_add_box(b2, Vector3(0.42, 4.55, 4.90), Vector3(sx, BED_Y + 2.25, 12.22), damask_m)
		_add_box(b2, Vector3(0.42, 4.55, 0.85), Vector3(sx, BED_Y + 2.25, 7.72), damask_m)
		_add_box(b2, Vector3(0.42, 1.50, 1.70), Vector3(sx, BED_Y + 3.80, 8.95), damask_m)
		_add_box(b2, Vector3(0.48, 1.25, 4.85), Vector3(sx + (0.09 if sx < 0 else -0.09), BED_Y + 0.62, 12.22), wood_m)
		_add_box(b2, Vector3(0.56, 3.05, 0.22), Vector3(sx, BED_Y + 1.52, 8.12), stone_m)
		_add_box(b2, Vector3(0.56, 3.05, 0.22), Vector3(sx, BED_Y + 1.52, 9.78), stone_m)
	# Warm crimson damask & walnut wainscot interior skin strictly clear of side doorways (ends at ±6.75)!
	for nx in [-4.05, 4.05]:
		_add_box(b2, Vector3(5.30, 4.45, 0.08), Vector3(nx, BED_Y + 2.22, 7.76), damask_m, false)
		_add_box(b2, Vector3(5.30, 1.25, 0.12), Vector3(nx, BED_Y + 0.62, 7.78), wood_m, false)
	# Plush bedroom central carpet runner connecting doorway -> rainy balcony!
	_add_box(b2, Vector3(2.90, 0.018, 6.75), Vector3(0.0, BED_Y + 0.009, 11.10), carpet_m, false)

	# South Exterior Wall with wide Arched French Balcony Doorway (x: -1.3..+1.3) + 2 flanking tall rain windows!
	_add_box(b2, Vector3(5.8, 4.55, 0.42), Vector3(-4.20, BED_Y + 2.25, 14.62), damask_m)
	_add_box(b2, Vector3(5.8, 4.55, 0.42), Vector3(4.20, BED_Y + 2.25, 14.62), damask_m)
	_add_box(b2, Vector3(2.8, 1.35, 0.42), Vector3(0.0, BED_Y + 3.85, 14.62), damask_m)
	var lancet_tex := _load_tex("lancet_glass.png")
	var win_m := StandardMaterial3D.new()
	win_m.albedo_texture = lancet_tex
	win_m.roughness = 0.68
	win_m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	win_m.emission_enabled = true
	win_m.emission_texture = lancet_tex
	win_m.emission_energy_multiplier = 1.05
	_lancet_mats.append(win_m)
	for wx in [-4.2, 4.2]:
		_add_box(b2, Vector3(1.85, 2.75, 0.16), Vector3(wx, BED_Y + 2.15, 14.48), win_m, false)
		_add_box(b2, Vector3(0.18, 2.90, 0.28), Vector3(wx - 0.98, BED_Y + 2.15, 14.48), stone_m)
		_add_box(b2, Vector3(0.18, 2.90, 0.28), Vector3(wx + 0.98, BED_Y + 2.15, 14.48), stone_m)
		_add_point_light(b2, Vector3(wx, BED_Y + 2.2, 13.7), Color(0.42, 0.56, 0.96), 1.65, 8.5, false, false)

	# French Balcony Glass Double Doors (open outward onto wet 2F balcony!)
	var glass_door_m := _solid_mat(Color(0.24, 0.34, 0.58, 0.38), 0.16, 0.10, Color(0.26, 0.38, 0.68), 0.32)
	glass_door_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_balc_door_l = Node3D.new()
	_balc_door_l.position = Vector3(-1.26, BED_Y, 14.60)
	add_child(_balc_door_l)
	_build_french_door_leaf(_balc_door_l, 0.63, wood_m, glass_door_m, gold_m, true)
	_balc_door_r = Node3D.new()
	_balc_door_r.position = Vector3(1.26, BED_Y, 14.60)
	add_child(_balc_door_r)
	_build_french_door_leaf(_balc_door_r, -0.63, wood_m, glass_door_m, gold_m, false)

	# Playable Rain-Drenched 2nd-Floor Gothic Balcony (OPEN West & East into Wrap-Around Veranda!)
	_add_box(b2, Vector3(8.6, 0.24, 2.85), Vector3(0.0, BED_Y - 0.12, 16.05), wet_stone_m, true)
	_add_box(b2, Vector3(8.6, 0.92, 0.22), Vector3(0.0, BED_Y + 0.46, 17.38), stone_m)
	for px in [-2.6, 2.6]:
		_build_wall_lantern(b2, Vector3(px, BED_Y + 1.25, 17.28), iron_m)

	# 3. WEST WING: Grand Victorian 4-Poster Canopy Bed (headboard at x = -6.72, bed center z = 11.15)
	_add_box(b2, Vector3(2.48, 0.42, 2.18), Vector3(-5.48, BED_Y + 0.21, 11.15), wood_m, true) # bedframe
	_add_box(b2, Vector3(2.38, 0.26, 2.04), Vector3(-5.48, BED_Y + 0.55, 11.15), cream_m, true) # plush mattress top y = BED_Y + 0.68

	# Awake state duvet: neatly folded across lower two-thirds of the bed
	_duvet_flat = Node3D.new()
	b2.add_child(_duvet_flat)
	_add_box(_duvet_flat, Vector3(1.42, 0.14, 2.10), Vector3(-4.96, BED_Y + 0.74, 11.15), velvet_m, false)
	_add_box(_duvet_flat, Vector3(0.16, 0.15, 2.12), Vector3(-5.66, BED_Y + 0.745, 11.15), cream_m, false)
	_add_box(_duvet_flat, Vector3(0.06, 0.155, 2.13), Vector3(-5.58, BED_Y + 0.748, 11.15), gold_m, false)

	# Sleeping state tucked-in tailored velvet duvet: clean crisp Victorian quilt covering collarbone (-5.58) past feet (-4.24)!
	_duvet_tucked = Node3D.new()
	_duvet_tucked.visible = false
	b2.add_child(_duvet_tucked)
	# Crisp plush velvet quilt covering full body cleanly up to y = BED_Y + 0.97 (zero shoe/hand poke!)
	_add_box(_duvet_tucked, Vector3(1.36, 0.30, 2.12), Vector3(-4.90, BED_Y + 0.82, 11.15), velvet_m, true)
	# Subtle quilted horizontal puff panels stitched across the velvet quilt
	for qx in [-5.32, -4.96, -4.60]:
		var seam := MeshInstance3D.new()
		var scm := CylinderMesh.new()
		scm.top_radius = 0.036
		scm.bottom_radius = 0.036
		scm.height = 2.08
		scm.radial_segments = 12
		seam.mesh = scm
		seam.material_override = velvet_m
		seam.position = Vector3(qx, BED_Y + 0.96, 11.15)
		seam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		seam.scale = Vector3(2.8, 1.0, 0.55)
		_duvet_tucked.add_child(seam)
	# Draped velvet skirt panels hanging neatly down over mattress sides & footboard
	_add_box(_duvet_tucked, Vector3(1.38, 0.32, 0.08), Vector3(-4.90, BED_Y + 0.67, 10.08), velvet_m, false)
	_add_box(_duvet_tucked, Vector3(1.38, 0.32, 0.08), Vector3(-4.90, BED_Y + 0.67, 12.22), velvet_m, false)
	_add_box(_duvet_tucked, Vector3(0.08, 0.32, 2.16), Vector3(-4.22, BED_Y + 0.67, 11.15), velvet_m, false)
	# Soft rounded turned-back cream sheet cuff & antique-gold embroidered trim across chest/collarbone
	var cuff_m := MeshInstance3D.new()
	var ccm := CylinderMesh.new()
	ccm.top_radius = 0.13
	ccm.bottom_radius = 0.13
	ccm.height = 2.12
	ccm.radial_segments = 16
	cuff_m.mesh = ccm
	cuff_m.material_override = cream_m
	cuff_m.position = Vector3(-5.58, BED_Y + 0.89, 11.15)
	cuff_m.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	cuff_m.scale = Vector3(1.25, 1.0, 0.72)
	_duvet_tucked.add_child(cuff_m)
	var trim_m := MeshInstance3D.new()
	var trm := CylinderMesh.new()
	trm.top_radius = 0.025
	trm.bottom_radius = 0.025
	trm.height = 2.14
	trm.radial_segments = 12
	trim_m.mesh = trm
	trim_m.material_override = gold_m
	trim_m.position = Vector3(-5.48, BED_Y + 0.96, 11.15)
	trim_m.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_duvet_tucked.add_child(trim_m)

	# Soft plump rounded pillows (no sharp box edges!)
	for pz in [10.48, 11.82]:
		var pl := MeshInstance3D.new()
		var psm := SphereMesh.new()
		psm.radius = 0.28
		psm.height = 0.56
		psm.radial_segments = 18
		psm.rings = 10
		pl.mesh = psm
		pl.material_override = cream_m
		pl.position = Vector3(-6.22, BED_Y + 0.76, pz)
		pl.rotation_degrees = Vector3(0.0, 0.0, -14.0)
		pl.scale = Vector3(0.95, 0.36, 1.25)
		b2.add_child(pl)
	var cpil := MeshInstance3D.new()
	var cpsm := SphereMesh.new()
	cpsm.radius = 0.30
	cpsm.height = 0.60
	cpsm.radial_segments = 18
	cpsm.rings = 10
	cpil.mesh = cpsm
	cpil.material_override = cream_m
	cpil.position = Vector3(-6.14, BED_Y + 0.74, 11.15)
	cpil.rotation_degrees = Vector3(0.0, 0.0, -8.0)
	cpil.scale = Vector3(0.92, 0.34, 1.22)
	b2.add_child(cpil)
	# Carved tall headboard & 4 walnut canopy posters with crimson silk drapes!
	_add_box(b2, Vector3(0.18, 1.85, 2.26), Vector3(-6.68, BED_Y + 1.15, 11.15), wood_m, true)
	for px in [-6.66, -4.28]:
		for pz in [10.08, 12.22]:
			_add_cyl(b2, 0.068, 0.082, 2.95, Vector3(px, BED_Y + 1.48, pz), wood_m, 10, true)
			_add_cyl(b2, 0.09, 0.04, 0.18, Vector3(px, BED_Y + 3.00, pz), gold_m, 8, false)
			# Tied-back translucent crimson silk bed curtains
			_add_cyl(b2, 0.18, 0.24, 2.55, Vector3(px + (0.10 if px < -5.5 else -0.10), BED_Y + 1.55, pz + (0.10 if pz < 11.0 else -0.10)), silk_m, 10, false)
	# Upper canopy frame + draped crimson valance
	_add_box(b2, Vector3(2.58, 0.16, 2.34), Vector3(-5.47, BED_Y + 2.92, 11.15), velvet_m, false)
	_add_box(b2, Vector3(2.62, 0.06, 2.38), Vector3(-5.47, BED_Y + 2.82, 11.15), gold_m, false)

	# Flanking Bedside Tables & Toggleable Warm Amber Lamps!
	for lz in [9.45, 12.85]:
		_add_box(b2, Vector3(0.62, 0.64, 0.62), Vector3(-6.22, BED_Y + 0.32, lz), wood_m)
		_add_cyl(b2, 0.04, 0.09, 0.28, Vector3(-6.22, BED_Y + 0.78, lz), gold_m, 10, false)
		var shade_m := _solid_mat(Color(1.0, 0.80, 0.44), 0.35, 0.0, Color(1.0, 0.60, 0.22), 2.8)
		_bed_lamp_bulbs.append(shade_m)
		_add_cyl(b2, 0.12, 0.20, 0.24, Vector3(-6.22, BED_Y + 0.98, lz), shade_m, 12, false)
		var ll := _add_point_light(b2, Vector3(-5.95, BED_Y + 1.15, lz), Color(1.0, 0.66, 0.30), 2.55, 7.6, false, false)
		_bed_lamp_lights.append(ll)

	# 4. EAST WING: Warm Bedroom Fireplace, Carved Vanity Mirror & Reading Nook
	var bhx := 6.28
	var bhz := 11.15
	_add_box(b2, Vector3(0.95, 0.14, 3.05), Vector3(bhx - 0.10, BED_Y + 0.07, bhz), stone_m)
	_add_box(b2, Vector3(0.82, 1.85, 0.56), Vector3(bhx, BED_Y + 1.00, bhz - 1.15), stone_m)
	_add_box(b2, Vector3(0.82, 1.85, 0.56), Vector3(bhx, BED_Y + 1.00, bhz + 1.15), stone_m)
	_add_box(b2, Vector3(1.02, 0.28, 3.12), Vector3(bhx - 0.06, BED_Y + 1.98, bhz), stone_m)
	_add_box(b2, Vector3(0.65, 2.50, 2.40), Vector3(bhx + 0.24, BED_Y + 3.25, bhz), stone_m)
	_add_box(b2, Vector3(0.16, 1.55, 1.75), Vector3(bhx + 0.20, BED_Y + 0.92, bhz), _solid_mat(Color(0.06, 0.04, 0.04), 0.96, 0.0), false)
	for gi in range(5):
		_add_box(b2, Vector3(0.028, 0.36, 0.028), Vector3(bhx - 0.26, BED_Y + 0.32, bhz - 0.52 + float(gi) * 0.26), iron_m, false)
	var bfp := GPUParticles3D.new()
	bfp.position = Vector3(bhx + 0.04, BED_Y + 0.28, bhz)
	bfp.amount = 42
	bfp.lifetime = 0.72
	bfp.preprocess = 1.0
	var bfpm := ParticleProcessMaterial.new()
	bfpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	bfpm.emission_box_extents = Vector3(0.10, 0.05, 0.42)
	bfpm.direction = Vector3(0.0, 1.0, 0.0)
	bfpm.spread = 14.0
	bfpm.gravity = Vector3(-0.06, 1.25, 0.0)
	bfpm.initial_velocity_min = 0.30
	bfpm.initial_velocity_max = 0.72
	bfp.process_material = bfpm
	var bgrad := Gradient.new()
	bgrad.offsets = PackedFloat32Array([0.0, 0.35, 0.80, 1.0])
	bgrad.colors = PackedColorArray([Color(1.0, 0.90, 0.46, 0.9), Color(1.0, 0.42, 0.08, 0.7), Color(0.65, 0.08, 0.02, 0.2), Color(0.18, 0.02, 0.01, 0.0)])
	var bgt := GradientTexture2D.new()
	bgt.gradient = bgrad
	bgt.fill = GradientTexture2D.FILL_RADIAL
	bgt.fill_from = Vector2(0.5, 0.65)
	bgt.fill_to = Vector2(0.95, 0.65)
	var bfmat := StandardMaterial3D.new()
	bfmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bfmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bfmat.albedo_texture = bgt
	bfmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bfmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var bfq := QuadMesh.new()
	bfq.size = Vector2(0.46, 0.64)
	bfq.material = bfmat
	bfp.draw_pass_1 = bfq
	bfp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b2.add_child(bfp)
	_bed_hearth_light = _add_point_light(b2, Vector3(bhx - 0.75, BED_Y + 0.98, bhz), Color(1.0, 0.50, 0.18), 3.6, 11.5, true, false)

	# Carved Open-Leg Vanity Table & Gilded Mirror (mounted clearly in front of bedroom North damask wall z = 8.08!)
	_add_box(b2, Vector3(1.86, 0.08, 0.64), Vector3(4.35, BED_Y + 0.78, 8.44), wood_m) # tabletop
	_add_box(b2, Vector3(1.76, 0.12, 0.56), Vector3(4.35, BED_Y + 0.68, 8.44), wood_m) # slim apron drawer (open kneehole underneath!)
	for vlx in [3.56, 5.14]:
		for vlz in [8.20, 8.68]:
			_add_box(b2, Vector3(0.09, 0.68, 0.09), Vector3(vlx, BED_Y + 0.34, vlz), wood_m, false)
	_add_box(b2, Vector3(0.18, 0.04, 0.04), Vector3(4.35, BED_Y + 0.68, 8.73), gold_m, false) # brass drawer pull
	# Gilded Mirror standing cleanly in front of North wall (antique silver sheen, softer glare)
	_add_box(b2, Vector3(1.14, 1.38, 0.08), Vector3(4.35, BED_Y + 1.54, 8.14), gold_m, false)
	_add_box(b2, Vector3(0.96, 1.22, 0.06), Vector3(4.35, BED_Y + 1.54, 8.17), _solid_mat(Color(0.62, 0.66, 0.74), 0.22, 0.88), false)
	_add_candle(b2, Vector3(3.75, BED_Y + 0.82, 8.40), 0.18, true, gold_m)
	_add_candle(b2, Vector3(4.95, BED_Y + 0.82, 8.40), 0.18, true, gold_m)
	_add_cyl(b2, 0.24, 0.24, 0.46, Vector3(4.35, BED_Y + 0.23, 9.02), velvet_m, 14, true)
	_seats.append({"pos": Vector3(4.35, BED_Y, 9.02), "yaw": PI, "height": 0.46, "label": "梳妆台丝绒凳"})

	# Cozy Reading Nook (South-East corner beside rain window!)
	var rug_m := _solid_mat(Color(0.28, 0.04, 0.07), 0.94, 0.0)
	_add_cyl(b2, 1.45, 1.45, 0.02, Vector3(4.35, BED_Y + 0.01, 13.05), rug_m, 24, false)
	var rc_pos := Vector3(4.35, BED_Y, 13.05)
	var rc_yaw := -2.42
	_build_gothic_chair(b2, rc_pos, rc_yaw, wood_m, velvet_m, gold_m)
	# Offset seated anchor slightly forward along chair facing so back & backpack clear the tall backrest!
	_seats.append({"pos": rc_pos + Vector3(sin(rc_yaw) * 0.08, 0.0, cos(rc_yaw) * 0.08), "yaw": rc_yaw, "height": 0.47, "label": "窗边阅读椅"})
	_add_cyl(b2, 0.34, 0.22, 0.56, Vector3(3.38, BED_Y + 0.28, 12.78), wood_m, 14, false)
	_add_candle(b2, Vector3(3.38, BED_Y + 0.56, 12.78), 0.16, true, gold_m)

	# Rain curtain strictly OUTSIDE the 2F French balcony doors!
	_rain_balc2 = _make_rain_box(Vector3(0.0, BED_Y + 5.8, 16.95), Vector3(5.6, 0.4, 1.85), 340)
	add_child(_rain_balc2)


func _build_room_door_leaf(pivot: Node3D, cx: float, w: float, h: float, wood_m: Material, iron_m: Material, gold_m: Material, is_left: bool) -> void:
	_add_box(pivot, Vector3(w, h, 0.14), Vector3(cx, h * 0.5, 0.0), wood_m)
	_add_box(pivot, Vector3(w - 0.12, 0.08, 0.18), Vector3(cx, 0.85, 0.0), iron_m, false)
	_add_box(pivot, Vector3(w - 0.12, 0.08, 0.18), Vector3(cx, h - 0.75, 0.0), iron_m, false)
	var hx := cx + (0.42 if is_left else -0.42)
	for sz in [-0.10, 0.10]:
		_add_cyl(pivot, 0.055, 0.055, 0.04, Vector3(hx, 1.15, sz), gold_m, 10, false, Vector3(90, 0, 0))


func _build_french_door_leaf(pivot: Node3D, cx: float, wood_m: Material, glass_m: Material, gold_m: Material, is_left: bool) -> void:
	_add_box(pivot, Vector3(1.22, 0.16, 0.12), Vector3(cx, 0.08, 0.0), wood_m)
	_add_box(pivot, Vector3(1.22, 0.16, 0.12), Vector3(cx, 2.94, 0.0), wood_m)
	_add_box(pivot, Vector3(0.14, 3.02, 0.12), Vector3(cx - 0.54, 1.51, 0.0), wood_m)
	_add_box(pivot, Vector3(0.14, 3.02, 0.12), Vector3(cx + 0.54, 1.51, 0.0), wood_m)
	_add_box(pivot, Vector3(0.96, 2.72, 0.04), Vector3(cx, 1.51, 0.0), glass_m, false)
	_add_box(pivot, Vector3(0.98, 0.06, 0.08), Vector3(cx, 1.51, 0.0), wood_m, false)
	_add_cyl(pivot, 0.045, 0.045, 0.05, Vector3(cx + (0.42 if is_left else -0.42), 1.12, -0.09), gold_m, 8, false, Vector3(90, 0, 0))


# ---------- Storm Rain, Candle Dust Motes & Hearth Embers ----------

func _build_atmosphere_particles() -> void:
	# 1. Pouring thunderstorm rain strictly OUTSIDE the 2F bedroom roof & courtyard porch!
	_rain_particles = _make_rain_box(Vector3(0.0, 9.2, 16.5), Vector3(10.5, 0.4, 1.9), 640)
	add_child(_rain_particles)
	# 2. Visible slanted rain streaks outside the tall West lancet stained-glass windows!
	_rain_west = _make_rain_box(Vector3(-12.2, 8.2, 0.0), Vector3(2.2, 0.4, 9.5), 260)
	add_child(_rain_west)

	# 3. Drifting warm oil-painting dust motes inside the banquet hall
	_dust_particles = GPUParticles3D.new()
	_dust_particles.position = Vector3(0.0, 3.0, -1.5)
	_dust_particles.amount = 140
	_dust_particles.lifetime = 8.0
	_dust_particles.preprocess = 4.0
	var dpm := ParticleProcessMaterial.new()
	dpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dpm.emission_box_extents = Vector3(8.0, 2.4, 7.6)
	dpm.gravity = Vector3(0.0, 0.02, 0.0)
	dpm.direction = Vector3(0.4, 0.3, 0.2)
	dpm.spread = 180.0
	dpm.initial_velocity_min = 0.05
	dpm.initial_velocity_max = 0.14
	dpm.scale_min = 0.6
	dpm.scale_max = 1.4
	_dust_particles.process_material = dpm
	var dq := SphereMesh.new()
	dq.radius = 0.015
	dq.height = 0.030
	var dqm := _solid_mat(Color(1.0, 0.84, 0.56), 1.0, 0.0, Color(1.0, 0.72, 0.36), 2.2)
	dq.material = dqm
	_dust_particles.draw_pass_1 = dq
	_dust_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust_particles)

	# 4. Tiny rising orange hearth sparks
	_ember_particles = GPUParticles3D.new()
	_ember_particles.position = Vector3(8.6, 0.72, -0.2)
	_ember_particles.amount = 36
	_ember_particles.lifetime = 2.6
	var epm := ParticleProcessMaterial.new()
	epm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	epm.emission_box_extents = Vector3(0.28, 0.14, 0.68)
	epm.gravity = Vector3(-0.08, 0.65, 0.0)
	epm.initial_velocity_min = 0.2
	epm.initial_velocity_max = 0.55
	epm.spread = 28.0
	_ember_particles.process_material = epm
	var es := SphereMesh.new()
	es.radius = 0.012
	es.height = 0.024
	es.material = _solid_mat(Color(1.0, 0.52, 0.16), 1.0, 0.0, Color(1.0, 0.44, 0.10), 4.8)
	_ember_particles.draw_pass_1 = es
	_ember_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ember_particles)


func _make_rain_box(pos: Vector3, extents: Vector3, amt: int) -> GPUParticles3D:
	var rp := GPUParticles3D.new()
	rp.position = pos
	rp.amount = amt
	rp.lifetime = 0.88
	rp.preprocess = 0.8
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0.18, -1.0, -0.05)
	pm.spread = 3.0
	pm.gravity = Vector3(0.0, -14.0, 0.0)
	pm.initial_velocity_min = 12.0
	pm.initial_velocity_max = 16.5
	rp.process_material = pm
	var qm := BoxMesh.new()
	qm.size = Vector3(0.010, 0.62, 0.010)
	var rm := StandardMaterial3D.new()
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.68, 0.78, 0.96, 0.34)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = rm
	rp.draw_pass_1 = qm
	rp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return rp


# ---------- Velvet Host NPC Behind the Crimson Bar ----------

func _build_spectral_wine_altar(parent: Node, base_pos: Vector3, gold_m: Material) -> void:
	# Unmanned Gothic centerpiece: 3-tier silver chalice pyramid + levitating gilded crystal decanter!
	var silver_m := _solid_mat(Color(0.88, 0.86, 0.84), 0.16, 0.94)
	var glass_m := _solid_mat(Color(0.86, 0.88, 0.96, 0.34), 0.08, 0.25)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var wine_m := _solid_mat(Color(0.62, 0.04, 0.12), 0.10, 0.08, Color(0.56, 0.04, 0.10), 0.95)
	_decanter_wine_mat = wine_m

	# Ornate brass-rimmed shallow crimson basin tray
	_add_cyl(parent, 0.44, 0.40, 0.028, base_pos + Vector3(0.0, 0.014, 0.0), gold_m, 24, false)
	_add_cyl(parent, 0.39, 0.39, 0.016, base_pos + Vector3(0.0, 0.026, 0.0), wine_m, 24, false)

	# Helper closure via local loop for 3-tier silver chalice pyramid (7 + 3 + 1 = 11 chalices!)
	var cup_offsets: Array[Vector3] = [Vector3(0.0, 0.032, 0.0)]
	for i in range(6):
		var a := float(i) * TAU / 6.0
		cup_offsets.append(Vector3(cos(a) * 0.175, 0.032, sin(a) * 0.175))
	for i in range(3):
		var a2 := float(i) * TAU / 3.0 + PI / 6.0
		cup_offsets.append(Vector3(cos(a2) * 0.095, 0.172, sin(a2) * 0.095))
	cup_offsets.append(Vector3(0.0, 0.312, 0.0)) # apex royal chalice!

	for idx in range(cup_offsets.size()):
		var cp: Vector3 = base_pos + cup_offsets[idx]
		var is_top := (idx == cup_offsets.size() - 1)
		var rim_m := gold_m if is_top else silver_m
		_add_cyl(parent, 0.016, 0.042, 0.018, cp + Vector3(0, 0.009, 0), silver_m, 10, false)
		_add_cyl(parent, 0.008, 0.008, 0.058, cp + Vector3(0, 0.044, 0), silver_m, 8, false)
		_add_cyl(parent, 0.054 if is_top else 0.046, 0.022, 0.068, cp + Vector3(0, 0.106, 0), silver_m, 14, false)
		_add_cyl(parent, 0.048 if is_top else 0.041, 0.042, 0.010, cp + Vector3(0, 0.138, 0), wine_m, 12, false)
		var tm := TorusMesh.new()
		tm.inner_radius = 0.049 if is_top else 0.042
		tm.outer_radius = 0.056 if is_top else 0.047
		var rmi := MeshInstance3D.new()
		rmi.mesh = tm
		rmi.material_override = rim_m
		rmi.position = cp + Vector3(0, 0.141, 0)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(rmi)

	# Ruby ambient glow lighting the silver tower from underneath
	_fountain_light = _add_point_light(parent, base_pos + Vector3(0.0, 0.62, 0.25), Color(0.96, 0.18, 0.28), 2.8, 6.2, false, false)

	# Subtle hovering crimson wine mist / droplets around the tower
	var mist_p := GPUParticles3D.new()
	mist_p.position = base_pos + Vector3(0.0, 0.28, 0.0)
	mist_p.amount = 28
	mist_p.lifetime = 1.6
	var mpm := ParticleProcessMaterial.new()
	mpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	mpm.emission_ring_radius = 0.26
	mpm.emission_ring_inner_radius = 0.08
	mpm.emission_ring_height = 0.10
	mpm.gravity = Vector3(0.0, 0.28, 0.0)
	mpm.initial_velocity_min = 0.04
	mpm.initial_velocity_max = 0.14
	mist_p.process_material = mpm
	var msm := SphereMesh.new()
	msm.radius = 0.010
	msm.height = 0.020
	msm.material = _solid_mat(Color(1.0, 0.30, 0.34), 0.2, 0.0, Color(0.96, 0.18, 0.22), 3.4)
	mist_p.draw_pass_1 = msm
	mist_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mist_p)

	# Orbiting antique-gold arcane halo ring right beneath the hovering decanter
	var htm := TorusMesh.new()
	htm.inner_radius = 0.19
	htm.outer_radius = 0.215
	htm.rings = 28
	_decanter_halo = MeshInstance3D.new()
	_decanter_halo.mesh = htm
	_decanter_halo.material_override = _solid_mat(Color(0.96, 0.72, 0.30), 0.22, 0.90, Color(0.96, 0.56, 0.16), 1.65)
	_decanter_halo.position = base_pos + Vector3(0.0, 0.76, 0.0)
	_decanter_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(_decanter_halo)

	# Levitating Gilded Crystal Decanter (tilts gracefully to pour on drink selection!)
	_decanter_pivot = Node3D.new()
	_decanter_pivot.position = base_pos + Vector3(0.0, 0.96, 0.0)
	parent.add_child(_decanter_pivot)

	# Carafe bulb (crystal shell + glowing ruby inner wine core)
	var bulb := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.135
	bsm.height = 0.205
	bsm.radial_segments = 18
	bulb.mesh = bsm
	bulb.material_override = glass_m
	bulb.position = Vector3(0.0, -0.02, 0.0)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decanter_pivot.add_child(bulb)

	var core := MeshInstance3D.new()
	var csm := SphereMesh.new()
	csm.radius = 0.108
	csm.height = 0.132
	core.mesh = csm
	core.material_override = wine_m
	core.position = Vector3(0.0, -0.045, 0.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decanter_pivot.add_child(core)

	# Decorative gilded waist band + tall neck + flared pouring spout
	var band := MeshInstance3D.new()
	var btm := TorusMesh.new()
	btm.inner_radius = 0.128
	btm.outer_radius = 0.142
	band.mesh = btm
	band.material_override = gold_m
	band.position = Vector3(0.0, -0.015, 0.0)
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decanter_pivot.add_child(band)
	_add_cyl(_decanter_pivot, 0.026, 0.056, 0.22, Vector3(0.0, 0.15, 0.0), glass_m, 14, false)
	_add_cyl(_decanter_pivot, 0.044, 0.028, 0.048, Vector3(0.0, 0.26, 0.0), gold_m, 14, false) # gold spout collar

	# Dynamic pouring crimson stream (visible only during pouring ceremony!)
	_pour_stream_mat = _solid_mat(Color(0.68, 0.04, 0.12, 0.90), 0.10, 0.08, Color(0.75, 0.06, 0.14), 1.8)
	_pour_stream_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pour_stream = MeshInstance3D.new()
	var psm := CylinderMesh.new()
	psm.top_radius = 0.011
	psm.bottom_radius = 0.018
	psm.height = 0.40
	psm.radial_segments = 10
	_pour_stream.mesh = psm
	_pour_stream.material_override = _pour_stream_mat
	_pour_stream.position = base_pos + Vector3(0.0, 0.64, 0.0)
	_pour_stream.visible = false
	_pour_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(_pour_stream)

	# Splash droplet particles at top chalice rim during pour
	_pour_particles = GPUParticles3D.new()
	_pour_particles.position = base_pos + Vector3(0.0, 0.45, 0.0)
	_pour_particles.amount = 32
	_pour_particles.lifetime = 0.55
	_pour_particles.emitting = false
	var ppm := ParticleProcessMaterial.new()
	ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
	ppm.direction = Vector3(0.0, 1.0, 0.0)
	ppm.spread = 48.0
	ppm.gravity = Vector3(0.0, -7.5, 0.0)
	ppm.initial_velocity_min = 0.65
	ppm.initial_velocity_max = 1.25
	_pour_particles.process_material = ppm
	var psp := SphereMesh.new()
	psp.radius = 0.011
	psp.height = 0.022
	psp.material = wine_m
	_pour_particles.draw_pass_1 = psp
	_pour_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(_pour_particles)


# ---------- Synthesized Audio (Rain, Thunder, Fire, Heavy Door Creak, Default-OFF Gothic Cello/Organ BGM) ----------

func _init_audio() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.volume_db = -5.0
	add_child(_sfx_player)

	_thunder_player = AudioStreamPlayer.new()
	_thunder_player.volume_db = -2.5
	add_child(_thunder_player)

	_rain_player = AudioStreamPlayer.new()
	_rain_player.stream = _bake_rain_loop()
	_rain_player.volume_db = -18.0
	add_child(_rain_player)

	_fire_player = AudioStreamPlayer.new()
	_fire_player.stream = _bake_fire_loop()
	_fire_player.volume_db = -24.0
	add_child(_fire_player)
	_fire_player.play()

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.stream = _bake_gothic_cello_organ_loop()
	_bgm_player.volume_db = -11.5
	add_child(_bgm_player) # stays paused/stopped until user presses B!

	_wav_door_creak = _bake_door_creak_wav()
	_wav_clink = _bake_clink_wav()
	_wav_pour = _bake_pour_wav()
	_wav_thunder = _bake_thunder_wav()


func _bake_wav(samples: PackedFloat32Array, sr: int, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var iv := int(clampf(samples[i], -0.96, 0.96) * 32767.0)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	return wav


func _bake_rain_loop() -> AudioStreamWAV:
	var sr := 22050
	var n := sr * 3
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	for i in range(n):
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, w, 0.16)
		buf[i] = lp * 0.42 + w * 0.08
	return _bake_wav(buf, sr, true)


func _bake_fire_loop() -> AudioStreamWAV:
	var sr := 22050
	var n := sr * 3
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	for i in range(n):
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, w, 0.04)
		var pop := (rng.randf_range(-1.0, 1.0) * 0.65) if rng.randf() > 0.9985 else 0.0
		buf[i] = lp * 0.35 + pop
	return _bake_wav(buf, sr, true)


func _bake_thunder_wav() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 3.4)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for i in range(n):
		var t := float(i) / float(sr)
		var env := minf(t / 0.12, 1.0) * exp(-t * 0.95) * (0.72 + 0.28 * sin(t * 9.5))
		var w := rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, w, 0.045)
		lp2 = lerpf(lp2, lp1, 0.055)
		buf[i] = (lp2 * 2.2 + sin(t * TAU * 42.0) * 0.12) * env
	return _bake_wav(buf, sr, false)


func _bake_door_creak_wav() -> AudioStreamWAV:
	# Heavy iron-oak medieval gate groan + gentle hinge creak
	var sr := 22050
	var n := int(sr * 1.15)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		var env := sin(minf(t / 0.15, 1.0) * PI * 0.5) * exp(-t * 1.8)
		var f := lerpf(62.0, 118.0, t / 1.15) + sin(t * 28.0) * 6.0
		phase += TAU * f / float(sr)
		var saw := fmod(phase / TAU, 1.0) * 2.0 - 1.0
		buf[i] = (saw * 0.22 + sin(phase * 2.0) * 0.18 + sin(phase * 0.5) * 0.28) * env
	return _bake_wav(buf, sr, false)


func _bake_pour_wav() -> AudioStreamWAV:
	# Soft bubbling wine-pour glug from levitating decanter into silver chalice
	var sr := 22050
	var n := int(sr * 1.45)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4141
	for i in range(n):
		var t := float(i) / float(sr)
		var env := smoothstep(0.0, 0.14, t) * smoothstep(1.45, 1.15, t)
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, w, 0.14 + 0.08 * sin(t * 22.0))
		var glug := sin(t * TAU * (210.0 + 95.0 * sin(t * 14.0) + 120.0 * (t / 1.45))) * 0.24
		buf[i] = (lp * 0.42 + glug) * env * 0.72
	return _bake_wav(buf, sr, false)


func _bake_clink_wav() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.45)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var env := exp(-t * 11.0)
		buf[i] = (sin(t * TAU * 2180.0) * 0.34 + sin(t * TAU * 3290.0) * 0.18) * env
	return _bake_wav(buf, sr, false)


func _bake_gothic_cello_organ_loop() -> AudioStreamWAV:
	# Slow haunting dark-Victorian cello & pipe-organ pad (Dm -> Bb -> Gm -> A)
	var sr := 22050
	var chord_dur := 4.0
	var chords := [
		[146.83, 174.61, 220.00, 73.42], # Dm
		[116.54, 146.83, 174.61, 58.27], # Bb
		[98.00,  146.83, 233.08, 49.00], # Gm
		[110.00, 164.81, 220.00, 55.00], # A
	]
	var total := int(sr * chord_dur * chords.size())
	var buf := PackedFloat32Array()
	buf.resize(total)
	for ci in range(chords.size()):
		var notes: Array = chords[ci]
		var start_i := int(ci * chord_dur * sr)
		var count := int(chord_dur * sr)
		for i in range(count):
			var t := float(i) / float(sr)
			var u := t / chord_dur
			var env := smoothstep(0.0, 0.22, u) * smoothstep(1.0, 0.78, u)
			var vib := 1.0 + sin(t * TAU * 4.6) * 0.004
			var s := 0.0
			for ni in range(notes.size()):
				var f: float = float(notes[ni]) * vib
				var amp := 0.22 if ni < 3 else 0.30
				# Warm bowed-cello + gentle organ overtone blend
				s += (sin(t * TAU * f) * 0.65 + sin(t * TAU * f * 2.0) * 0.22 + sin(t * TAU * f * 3.0) * 0.08) * amp
			buf[start_i + i] = s * env * 0.70
	return _bake_wav(buf, sr, true)


func _play_sfx(wav: AudioStreamWAV, vol_db := -5.0, pitch := 1.0) -> void:
	if _sfx_on and _sfx_player != null and wav != null:
		_sfx_player.stream = wav
		_sfx_player.volume_db = vol_db
		_sfx_player.pitch_scale = pitch
		_sfx_player.play()


# ---------- Camera & Collision ----------

func _setup_camera() -> void:
	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.near = 0.08
	_cam.far = 180.0
	add_child(_cam)


func _apply_viewpoint(idx: int) -> void:
	_current_view = idx
	var v: Dictionary = VIEWPOINTS[idx]
	if _walker.is_sitting:
		_walker.stand_up(v["pos"])
	_walker.place_at(v["pos"], v["char_yaw"])
	_cam_yaw = v["cam_yaw"]
	_cam_pitch = v["cam_pitch"]
	_cam_dist = v["dist"]
	_free_fly = false
	for i in range(_view_btns.size()):
		_view_btns[i].modulate = Color(1.0, 0.90, 0.65) if i == idx else Color(0.86, 0.84, 0.86)


func _get_doors_state() -> Dictionary:
	var dp: Dictionary = _exp_data.get("door_pivots", {})
	return {
		"main": _doors_open,
		"bed": _bed_door_open,
		"balc": _balc_door_open,
		"secret": bool((dp.get("secret", {}) as Dictionary).get("open", false)),
		"lib_side": bool((dp.get("lib_side", {}) as Dictionary).get("open", false)),
		"lib_north": bool((dp.get("lib_north", {}) as Dictionary).get("open", false)),
		"gal_side": bool((dp.get("gal_side", {}) as Dictionary).get("open", false)),
		"gal_north": bool((dp.get("gal_north", {}) as Dictionary).get("open", false)),
		"mir_balc": bool((dp.get("mir_balc", {}) as Dictionary).get("open", false)),
		"stu_balc": bool((dp.get("stu_balc", {}) as Dictionary).get("open", false)),
	}


func _ring_belfry_bell() -> void:
	if _net != null and _net.is_online():
		_net.send_ring_bell()
		return
	_play_bell_local()


func _play_bell_local() -> void:
	_bell_vel = 5.6
	if _hunt_audio != null:
		_hunt_audio.play(_hunt_audio.wav_bell, -1.5, _rng.randf_range(0.96, 1.03))
	if _hunt != null:
		_hunt.on_bell_rung(CastleLayout.BELL_ROPE_PT)
	_show_toast("青铜大钟嗡鸣响彻庄园！全图回荡")


func _apply_synced_door(did: String, is_open: bool) -> void:
	match did:
		"main": _doors_open = is_open
		"bed": _bed_door_open = is_open
		"balc": _balc_door_open = is_open
		_:
			var dcfg: Dictionary = _exp_data.get("door_pivots", {}).get(did, {})
			if not dcfg.is_empty(): dcfg["open"] = is_open
	if did == "secret" and _hunt_audio != null:
		_hunt_audio.play(_hunt_audio.wav_stone_grind, -3.5)
	else:
		_play_sfx(_wav_door_creak, -4.5, _rng.randf_range(0.95, 1.12))


func _apply_synced_light(ti: int, is_on: bool) -> void:
	var tls: Array = _exp_data.get("toggle_lights", [])
	if ti >= 0 and ti < tls.size():
		var tl: Dictionary = tls[ti]
		tl["on"] = is_on
		for l_raw in tl["lights"]:
			(l_raw as OmniLight3D).light_energy = float(tl["base_e"]) if is_on else 0.0
		for m_raw in tl["mats"]:
			(m_raw as StandardMaterial3D).emission_energy_multiplier = 2.4 if is_on else 0.0


func _trigger_lightning_local() -> void:
	_lightning_flash = 1.0
	_lightning_double = _rng.randf() > 0.4
	_thunder_delay = _rng.randf_range(0.55, 1.35)


func _get_ground_y(pos: Vector3) -> float:
	return CastleLayout.get_ground_y(pos)


func _get_surface(pos: Vector3) -> String:
	return CastleLayout.get_surface(pos)


func _resolve_xz(pos: Vector3, radius: float) -> Vector3:
	return CastleLayout.resolve_xz(pos, radius, _walker.world_pos, _get_doors_state())


func _update_camera(delta: float) -> void:
	if _free_fly:
		var move := Vector3.ZERO
		if Input.is_key_pressed(KEY_W): move -= _cam.global_transform.basis.z
		if Input.is_key_pressed(KEY_S): move += _cam.global_transform.basis.z
		if Input.is_key_pressed(KEY_A): move -= _cam.global_transform.basis.x
		if Input.is_key_pressed(KEY_D): move += _cam.global_transform.basis.x
		if Input.is_key_pressed(KEY_E): move.y += 1.0
		if Input.is_key_pressed(KEY_Q): move.y -= 1.0
		if move.length_squared() > 0.001:
			_cam_pos += move.normalized() * 5.2 * delta
		_cam.position = _cam_pos
		_cam.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
		return

	var rush_fov := _hunt.get_rush_fov_bonus() if _hunt != null else 0.0
	var target_fov := lerpf(52.0, 59.0, clampf(_walker.get_speed() / 5.85, 0.0, 1.0)) + rush_fov
	_cam.fov = lerpf(_cam.fov, target_fov, clampf(delta * 7.0, 0.0, 1.0))
	var shake_amp := _hunt.get_camera_shake() if _hunt != null else 0.0
	var shake_off := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0) * (shake_amp * 0.18) if shake_amp > 0.01 else Vector3.ZERO

	if _first_person:
		var eye_h := 1.18 if _walker.is_sitting else 1.54
		_cam.position = _walker.world_pos + Vector3(0.0, eye_h + _walker.get_stride_bob() * 0.4, 0.0) + shake_off
		_cam.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
		return

	if _walker.is_sleeping:
		var t_s := Time.get_ticks_msec() * 0.001
		# Unobstructed bedside camera INSIDE the 4-poster canopy framing pillow, face, warm lamp & tucked-in quilt!
		var sleep_cam := Vector3(-4.48 + sin(t_s * 0.22) * 0.14, BED_Y + 1.84, 12.18 + cos(t_s * 0.20) * 0.08)
		_cam.position = _cam.position.lerp(sleep_cam, clampf(delta * 4.0, 0.0, 1.0)) if _frame_count > 3 else sleep_cam
		_cam.look_at(Vector3(-5.48, BED_Y + 0.84, 11.15), Vector3.UP)
		return

	if _hunt != null and _hunt.is_hiding and not _hunt.hide_spot.is_empty():
		var hp: Vector3 = _hunt.hide_spot["hide_pos"]
		var pyaw: float = float(_hunt.hide_spot["peek_yaw"]) + clampf(_peek_yaw_off, -0.65, 0.65)
		_cam.position = hp
		_cam.rotation = Vector3(-0.04, pyaw, 0.0)
		return

	var pivot_h := 0.98 if _walker.is_sitting else 1.18
	var pivot := _walker.world_pos + Vector3(0.0, pivot_h, 0.0)
	var dir := Vector3(
		sin(_cam_yaw) * cos(_cam_pitch),
		-sin(_cam_pitch),
		cos(_cam_yaw) * cos(_cam_pitch)
	)
	var desired := pivot + dir * _cam_dist
	# Smooth analytic 3D spring-arm ray pullback against REAL solid walls (zero discontinuous doorway/corner snaps!)
	var clipped := CastleLayout.clip_camera_spring_arm(pivot, desired, _get_doors_state())
	var smooth := clampf(delta * 11.0, 0.0, 1.0)
	_cam.position = (_cam.position.lerp(clipped, smooth) if _frame_count > 3 else clipped) + shake_off
	_cam.look_at(pivot, Vector3.UP)
	# Hide own body inside narrow vertical ladder shafts so rungs & pursuers stay 100% unobstructed!
	var tight_shaft := _walker.is_climbing
	if tight_shaft and _hunt != null and not _hunt._player_hunter_rig.is_empty():
		(_hunt._player_hunter_rig["root"] as Node3D).visible = false
	elif tight_shaft:
		_walker.visible = false
	elif not _first_person and (_hunt == null or not _hunt.is_hiding):
		if _hunt != null and _hunt._use_hunter_skin:
			_walker.visible = false
		else:
			_walker.visible = true


# ---------- Per-Frame Simulation ----------

func _process(delta: float) -> void:
	_frame_count += 1
	var t := Time.get_ticks_msec() * 0.001

	# Animate heavy iron-oak double doors + 2F bedroom doors + balcony French doors smoothly!
	var tgt_ang := 1.68 if _doors_open else 0.0
	_door_ang = lerpf(_door_ang, tgt_ang, clampf(delta * 4.5, 0.0, 1.0))
	if _door_l_pivot != null: _door_l_pivot.rotation.y = _door_ang
	if _door_r_pivot != null: _door_r_pivot.rotation.y = -_door_ang

	_bed_door_ang = lerpf(_bed_door_ang, 1.62 if _bed_door_open else 0.0, clampf(delta * 5.0, 0.0, 1.0))
	if _bed_door_l != null: _bed_door_l.rotation.y = -_bed_door_ang # swing south into bedroom
	if _bed_door_r != null: _bed_door_r.rotation.y = _bed_door_ang

	_balc_door_ang = lerpf(_balc_door_ang, 1.62 if _balc_door_open else 0.0, clampf(delta * 5.0, 0.0, 1.0))
	if _balc_door_l != null: _balc_door_l.rotation.y = -_balc_door_ang # swing outward onto balcony
	if _balc_door_r != null: _balc_door_r.rotation.y = _balc_door_ang

	# Animate expansion doors & secret revolving bookcase smoothly!
	var dp: Dictionary = _exp_data.get("door_pivots", {})
	for did in dp.keys():
		var dcfg: Dictionary = dp[did]
		var targ := float(dcfg["swing"]) if bool(dcfg["open"]) else 0.0
		dcfg["ang"] = lerpf(float(dcfg["ang"]), targ, clampf(delta * 4.8, 0.0, 1.0))
		var da: float = float(dcfg["ang"])
		if dcfg["l"] != null: (dcfg["l"] as Node3D).rotation.y = -da if String(dcfg["type"]) == "single" else da
		if dcfg["r"] != null: (dcfg["r"] as Node3D).rotation.y = -da

	# Animate great bronze belfry bell spring oscillation!
	var bp: Node3D = _exp_data.get("bell_pivot")
	if bp != null:
		var ang := bp.rotation.z
		_bell_vel += (-ang * 14.0 - _bell_vel * 0.9) * delta
		bp.rotation.z += _bell_vel * delta

	# Subtle eerie portrait pupil glint shifting slightly during lightning!
	for pp in _exp_data.get("portrait_pupils", []):
		var pm: StandardMaterial3D = pp["mat"]
		var show_e := clampf(_lightning_flash * 1.15, 0.0, 1.0)
		pm.albedo_color.a = show_e * 0.85
		pm.emission_energy_multiplier = show_e * 3.8
		if show_e > 0.05:
			var dz := clampf((_walker.world_pos.z - float(pp["base_z"])) * 0.02, -0.05, 0.05)
			(pp["l"] as Node3D).position.z = float(pp["base_z"]) - 0.14 + dz
			(pp["r"] as Node3D).position.z = float(pp["base_z"]) + 0.14 + dz

	# Sleep eyelid-fade transition advancing weather preset!
	if _sleep_fade_t >= 0.0:
		_sleep_fade_t += delta
		var alpha := 0.0
		if _sleep_fade_t < 0.85:
			alpha = smoothstep(0.0, 0.85, _sleep_fade_t)
		elif _sleep_fade_t < 1.55:
			alpha = 1.0
			if not _sleep_fade_swapped:
				_sleep_fade_swapped = true
				_apply_preset((_current_preset + 1) % PRESETS.size())
				_play_sfx(_wav_clink, -6.0, 0.72)
		elif _sleep_fade_t < 2.45:
			alpha = 1.0 - smoothstep(1.55, 2.45, _sleep_fade_t)
		else:
			_sleep_fade_t = -1.0
			_sleep_fade_swapped = false
			_walker.wake_up(Vector3(-3.75, BED_Y, 11.15))
			_show_toast("一觉醒来 · 当前天气：%s" % PRESETS[_current_preset]["name"])
		if _sleep_fade_rect != null:
			_sleep_fade_rect.color.a = alpha

	# Candle & hearth organic flicker
	var cmult: float = float(PRESETS[_current_preset]["candle_mult"])
	for item in _flicker_lights:
		var l: OmniLight3D = item["light"]
		var base: float = item["base"]
		var ph: float = item["phase"]
		l.light_energy = base * cmult * (0.90 + 0.10 * sin(t * 7.2 + ph) + 0.06 * sin(t * 15.8 + ph * 1.7))
	for i in range(_flame_meshes.size()):
		var fm := _flame_meshes[i]
		var s := 0.90 + 0.16 * sin(t * 10.5 + float(i) * 1.7)
		fm.scale = Vector3(s, 0.92 + 0.24 * sin(t * 13.0 + float(i)), s)
	if _hearth_light != null:
		_hearth_light.light_energy = (5.4 * cmult) + 0.85 * sin(t * 9.3) + 0.45 * sin(t * 19.1)
	for i in range(_hearth_flames.size()):
		var hf := _hearth_flames[i]
		hf.scale = Vector3(0.95 + 0.12 * sin(t * 8.2 + i), 0.82 + 0.34 * sin(t * 12.6 + i * 1.3), 0.95)

	# Lightning flashes & delayed rolling thunder (Host-authoritative when online!)
	if PRESETS[_current_preset]["lightning"]:
		if _net == null or not _net.is_online() or _net.is_host():
			_lightning_timer -= delta
			if _lightning_timer <= 0.0:
				_lightning_timer = _rng.randf_range(6.5, 13.5)
				if _net != null and _net.is_online():
					_net.send_lightning()
				else:
					_trigger_lightning_local()
		if _thunder_delay >= 0.0:
			_thunder_delay -= delta
			if _thunder_delay <= 0.0:
				if _sfx_on and _thunder_player != null:
					_thunder_player.stream = _wav_thunder
					_thunder_player.pitch_scale = _rng.randf_range(0.86, 1.12)
					_thunder_player.volume_db = -1.5 if _walker.world_pos.z > 7.5 else -7.5
					_thunder_player.play()
		if _lightning_flash > 0.01:
			_lightning_flash = maxf(0.0, _lightning_flash - delta * 4.2)
			if _lightning_double and _lightning_flash < 0.32:
				_lightning_flash = 0.88
				_lightning_double = false
			var b: Dictionary = PRESETS[_current_preset]
			_moon_light.light_energy = b["moon_energy"] + _lightning_flash * 4.2
			_moon_light.light_color = b["moon_col"].lerp(Color(0.82, 0.90, 1.0), _lightning_flash * 0.72)
			_env.ambient_light_energy = b["ambient_energy"] + _lightning_flash * 0.48
			if _rose_mat != null:
				_rose_mat.emission_energy_multiplier = b["rose_emit"] + _lightning_flash * 2.2
			for lm in _lancet_mats:
				lm.emission_energy_multiplier = b["lancet_emit"] + _lightning_flash * 2.6
		else:
			var b2: Dictionary = PRESETS[_current_preset]
			_moon_light.light_energy = b2["moon_energy"]
			_moon_light.light_color = b2["moon_col"]
			_env.ambient_light_energy = b2["ambient_energy"]

	# Spatial rain & fireplace audio attenuation (louder outdoors / on 2F rainy balcony!)
	if _rain_player != null and _rain_player.playing:
		var outdoors := (_walker.world_pos.y < 2.85 and _walker.world_pos.z > 7.6) or (_walker.world_pos.y > 2.85 and _walker.world_pos.z > 14.55)
		var target_rdb := -8.5 if outdoors else (-20.0 if _walker.world_pos.y > 2.85 else -23.0)
		_rain_player.volume_db = lerpf(_rain_player.volume_db, target_rdb, clampf(delta * 4.0, 0.0, 1.0))
	if _fire_player != null and _fire_player.playing:
		var d_fire := minf(_walker.world_pos.distance_to(Vector3(8.5, HALL_Y, -0.2)), _walker.world_pos.distance_to(Vector3(6.2, BED_Y, 11.15)))
		var target_fdb := lerpf(-12.0, -34.0, clampf(d_fire / 11.0, 0.0, 1.0))
		_fire_player.volume_db = lerpf(_fire_player.volume_db, target_fdb, clampf(delta * 5.0, 0.0, 1.0))

	# Spectral Levitating Decanter & Goblet Tower animation (smooth hover + pouring ceremony!)
	if _decanter_pivot != null:
		var base_y := DAIS_Y + 1.05
		var tilt := 0.0
		var shift_x := 0.0
		var shift_y := 0.96 + sin(t * 1.55) * 0.055
		var pouring := false
		if _pour_timer >= 0.0:
			if not _debug_pour:
				_pour_timer += delta
			var p := 0.50 if _debug_pour else clampf(_pour_timer / _pour_duration, 0.0, 1.0)
			if p < 0.22:
				var e := smoothstep(0.0, 0.22, p)
				tilt = e * 1.88
				shift_x = e * 0.28
				shift_y = lerpf(0.96, 0.92, e)
			elif p < 0.74:
				tilt = 1.88 + sin(t * 7.5) * 0.04
				shift_x = 0.28
				shift_y = 0.92 + sin(t * 4.2) * 0.015
				pouring = true
			else:
				var e2 := smoothstep(0.74, 1.0, p)
				tilt = (1.0 - e2) * 1.88
				shift_x = (1.0 - e2) * 0.28
				shift_y = lerpf(0.92, 0.96, e2)
			if not _debug_pour and p >= 1.0:
				_pour_timer = -1.0
		_decanter_pivot.position = Vector3(shift_x, base_y + shift_y, -7.75)
		_decanter_pivot.rotation = Vector3(0.0, t * (0.28 if not pouring else 0.0), tilt)
		if _decanter_halo != null:
			_decanter_halo.rotation.y = -t * 0.65
			_decanter_halo.rotation.x = sin(t * 1.1) * 0.08
			_decanter_halo.position = Vector3(0.0, base_y + 0.74 + sin(t * 1.55) * 0.025, -7.75)
		if _pour_stream != null:
			_pour_stream.visible = pouring
			if pouring:
				var sc := 0.92 + 0.16 * sin(t * 28.0)
				_pour_stream.scale = Vector3(sc, 1.0, sc)
		if _pour_particles != null:
			_pour_particles.emitting = pouring
		if _fountain_light != null:
			_fountain_light.light_energy = (3.8 if pouring else 2.6) + 0.35 * sin(t * 3.1)

	# Toggle bed duvet smoothly between neatly-folded (awake) and tucked-over-body (sleeping)!
	if _duvet_flat != null:
		_duvet_flat.visible = not _walker.is_sleeping
	if _duvet_tucked != null:
		_duvet_tucked.visible = _walker.is_sleeping

	# Player locomotion input (camera-relative; W/S also climbs physical ladders!)
	var input_dir := Vector3.ZERO
	var climb_axis := 0.0
	var want_run := false
	var want_jump := false
	var modal_busy := _order_open or _sleep_panel_open or WorldHub.is_menu_open() or (_hunt != null and (_hunt.is_modal_open() or _hunt.is_hiding))
	if not _free_fly and not _walker.is_sitting and not _walker.is_sleeping and not modal_busy:
		var fwd := -_cam.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var right := _cam.global_transform.basis.x
		right.y = 0.0
		right = right.normalized()
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_dir += fwd; climb_axis += 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_dir -= fwd; climb_axis -= 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_dir -= right
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_dir += right
		if input_dir.length_squared() < 0.001:
			_double_tap_run = false
		want_run = Input.is_key_pressed(KEY_SHIFT) or _double_tap_run
		want_jump = Input.is_key_pressed(KEY_SPACE)

		# Gentle auto-mount if player walks directly inside either open physical ladder shaft!
		if _walker.can_auto_mount_ladder() and _walker.world_pos.y > -0.6 and _walker.world_pos.y < 1.0:
			var d_well := Vector2(_walker.world_pos.x - CastleLayout.WELL_TOP_PT.x, _walker.world_pos.z - CastleLayout.WELL_TOP_PT.z).length()
			var d_crypt := Vector2(_walker.world_pos.x - CastleLayout.CRYPT_TOP_PT.x, _walker.world_pos.z - CastleLayout.CRYPT_TOP_PT.z).length()
			if d_well < 0.56:
				_walker.mount_ladder(CastleLayout.get_ladder_by_id("well"), CastleLayout.COURT_Y - 0.08)
			elif d_crypt < 0.48:
				_walker.mount_ladder(CastleLayout.get_ladder_by_id("crypt"), CastleLayout.HALL_Y - 0.08)

	_walker.step_locomotion(delta, input_dir, want_run, want_jump, _get_ground_y, _resolve_xz, _get_surface, climb_axis)
	if _hunt != null:
		_hunt.step(delta, _lightning_flash, _get_doors_state(), want_run or _walker.is_run_cruise(), _walker.get_speed() > 0.25)
	_update_camera(delta)
	_update_prompts()

	if _toast_timer > 0.0:
		_toast_timer -= delta
	_refresh_status()

	if _quit_after_frames > 0 and _frame_count >= _quit_after_frames:
		get_tree().quit()


func _update_prompts() -> void:
	_active_prompt = {"type": "", "idx": -1, "label": ""}
	if _order_open or _sleep_panel_open or _free_fly or _sleep_fade_t >= 0.0 or WorldHub.is_menu_open() or (_hunt != null and _hunt.is_modal_open()):
		_prompt_panel.visible = false
		return

	if _hunt != null and _hunt.is_hiding:
		_active_prompt = {"type": "unhide", "idx": -1, "label": "E 离开「%s」 · 长按 Space 屏息" % String(_hunt.hide_spot.get("label", "藏身处"))}
	elif _walker.is_climbing:
		_active_prompt = {"type": "ladder_dismount", "idx": -1, "label": "W/S 上下攀爬（Shift 加速）· Space 跳下 · E 松手"}
	elif _walker.is_sleeping:
		_active_prompt = {"type": "wake", "idx": -1, "label": "E 起身 · 1 睡到下一天气 · 安静听雨小憩"}
	elif _walker.is_sitting:
		var lbl := "E 起身"
		if _walker.has_drink():
			lbl += "  ·  F 品饮 (%d/4)" % _walker.get_sips_left()
		_active_prompt = {"type": "stand", "idx": -1, "label": lbl}
	else:
		var wp := _walker.world_pos
		# Priority 1: Belfry great bell, physical climbable ladders, secret revolving bookcase
		if wp.distance_to(CastleLayout.BELL_ROPE_PT) < 2.85:
			_active_prompt = {"type": "bell", "idx": -1, "label": "E 拉响青铜大钟（全图巨响）"}
		elif wp.distance_to(CastleLayout.WELL_TOP_PT) < 2.75 and wp.y > -1.0:
			_active_prompt = {"type": "lad_well_top", "idx": -1, "label": "E 抓紧玫瑰古井铁梯（W/S 实体攀爬）"}
		elif wp.distance_to(CastleLayout.WELL_BOT_PT) < 2.55 and wp.y < -1.8:
			_active_prompt = {"type": "lad_well_bot", "idx": -1, "label": "E 爬上古井铁梯返回玫瑰迷宫"}
		elif wp.distance_to(CastleLayout.CRYPT_TOP_PT) < 2.50 and wp.y > -1.0:
			_active_prompt = {"type": "lad_crypt_top", "idx": -1, "label": "E 沿地宫铁梯实体攀爬下去"}
		elif wp.distance_to(CastleLayout.CRYPT_BOT_PT) < 2.55 and wp.y < -1.8:
			_active_prompt = {"type": "lad_crypt_bot", "idx": -1, "label": "E 爬上铁梯返回一楼宴会厅"}
		elif wp.distance_to(CastleLayout.SECRET_DOOR_PT) < 2.65:
			var s_open: bool = bool((_exp_data.get("door_pivots", {}).get("secret", {}) as Dictionary).get("open", false))
			_active_prompt = {"type": "exp_door_secret", "idx": -1, "label": "E " + ("合上书架暗门" if s_open else "推开假书架暗门（通往地下酒窖）")}
		# Priority 3: Wing exterior & balcony French doors
		if _active_prompt["type"] == "":
			var wdoors := [
				["lib_side", CastleLayout.LIB_SIDE_DOOR_PT, "西园玫瑰迷宫门"],
				["lib_north", CastleLayout.LIB_NORTH_DOOR_PT, "北廊后门"],
				["gal_side", CastleLayout.GAL_SIDE_DOOR_PT, "东园墓园侧门"],
				["gal_north", CastleLayout.GAL_NORTH_DOOR_PT, "东翼北后门"],
				["mir_balc", CastleLayout.MIRROR_BALC_DOOR_PT, "镜厅露台落地门"],
				["stu_balc", CastleLayout.STUDY_BALC_DOOR_PT, "观星书房露台门"],
			]
			for wd in wdoors:
				if wp.distance_to(wd[1] as Vector3) < 2.25:
					var wid: String = String(wd[0])
					var wo: bool = bool((_exp_data.get("door_pivots", {}).get(wid, {}) as Dictionary).get("open", false))
					_active_prompt = {"type": "exp_door_" + wid, "idx": -1, "label": "E " + ("关闭" if wo else "推开") + String(wd[2])}
					break
		# Priority 4: Hide/flush spots (in hunter or hider mode, or even roam preview!)
		if _active_prompt["type"] == "" and _hunt != null and _hunt.active:
			var sp := _hunt.get_nearest_hiding_spot(wp, 2.35)
			if not sp.is_empty():
				var verb := "掀开检查" if _hunt.mode == "hunter" else "藏入"
				_active_prompt = {"type": "hide_spot", "idx": hiding_spot_index(String(sp["id"])), "label": "E %s「%s」" % [verb, String(sp["label"])]}
		# Priority 5: Original hall/bedroom doors, bed, lamps, toggleable wing lights, bar, seats
		if _active_prompt["type"] == "":
			if wp.y > 2.85 and wp.y < 7.4:
				if wp.distance_to(_bed_door_pt) < 2.25:
					_active_prompt = {"type": "bed_door", "idx": -1, "label": "E " + ("关闭卧室木门" if _bed_door_open else "推开卧室木门")}
				elif wp.distance_to(_balc_door_pt) < 2.25:
					_active_prompt = {"type": "balc_door", "idx": -1, "label": "E " + ("关闭露台落地门" if _balc_door_open else "推开二楼雨夜露台门")}
				elif wp.distance_to(_bed_pt) < 2.20:
					_active_prompt = {"type": "bed", "idx": -1, "label": "E 躺上四柱大床入睡"}
				elif wp.distance_to(_lamp_pts[0]) < 1.55 or wp.distance_to(_lamp_pts[1]) < 1.55:
					_active_prompt = {"type": "lamps", "idx": -1, "label": "E " + ("关闭床头暖灯" if _bed_lamps_on else "开启床头暖灯")}
			elif wp.distance_to(Vector3(5.15, HALL_Y, 5.20)) < 2.35:
				_active_prompt = {"type": "portal", "idx": -1, "label": "E " + WorldHub.get_portal_prompt("castle")}
			elif wp.distance_to(_door_pt) < 2.15:
				_active_prompt = {"type": "door", "idx": -1, "label": "E " + ("关闭雕花铁门" if _doors_open else "推开雕花铁门")}
			elif wp.distance_to(_bar_pt) < 2.55:
				_active_prompt = {"type": "bar", "idx": -1, "label": "E 唤起秘酿酒台（悬浮自斟）"}
		if _active_prompt["type"] == "":
			var tls: Array = _exp_data.get("toggle_lights", [])
			for ti in range(tls.size()):
				var tl: Dictionary = tls[ti]
				if wp.distance_to(tl["pos"]) < 1.95:
					_active_prompt = {"type": "toggle_light", "idx": ti, "label": "E " + ("熄灭此间灯火" if bool(tl["on"]) else "点亮此间灯火")}
					break
		if _active_prompt["type"] == "":
			var best_d := 1.45
			var best_i := -1
			for i in range(_seats.size()):
				var d := wp.distance_to(_seats[i]["pos"])
				if d < best_d:
					best_d = d
					best_i = i
			if best_i >= 0:
				var sl := "E 落座（%s）" % _seats[best_i]["label"]
				if _walker.has_drink():
					sl += " · F 品饮"
				_active_prompt = {"type": "seat", "idx": best_i, "label": sl}
			elif _walker.has_drink():
				_active_prompt = {"type": "sip_hint", "idx": -1, "label": "F 举杯细饮 %s (%d/4)" % [_walker.get_drink_name(), _walker.get_sips_left()]}

	_prompt_panel.visible = (_active_prompt["type"] != "")
	if _prompt_panel.visible:
		_lbl_prompt.text = _active_prompt["label"]


func hiding_spot_index(sid: String) -> int:
	if _hunt == null: return -1
	for i in range(_hunt.hiding_spots.size()):
		if String(_hunt.hiding_spots[i]["id"]) == sid: return i
	return -1


func _handle_interact() -> void:
	if WorldHub.is_menu_open(): return
	if _order_open:
		_order_open = false
		_order_panel.visible = false
		return
	if _sleep_panel_open:
		_sleep_panel_open = false
		_sleep_panel.visible = false
		return
	var ptype: String = String(_active_prompt["type"])
	if ptype.begins_with("exp_door_"):
		var did := ptype.substr(9)
		var dcfg: Dictionary = _exp_data.get("door_pivots", {}).get(did, {})
		if not dcfg.is_empty():
			var next_open := not bool(dcfg["open"])
			if _net != null and _net.is_online():
				_net.send_toggle_door(did, next_open)
			else:
				_apply_synced_door(did, next_open)
				if did == "secret":
					_show_toast("假书架沉闷移开，露出通往地下酒窖的石阶！" if next_open else "假书架悄然合拢")
			if _hunt != null and _hunt.active:
				_hunt.emit_noise(_walker.world_pos, 10.5, "door", Color(0.95, 0.78, 0.46), true)
		return
	match ptype:
		"unhide":
			if _hunt != null: _hunt.exit_hiding()
		"hide_spot":
			var hi := int(_active_prompt["idx"])
			if _hunt != null and hi >= 0 and hi < _hunt.hiding_spots.size():
				_hunt.interact_with_spot(_hunt.hiding_spots[hi])
		"bell":
			_ring_belfry_bell()
		"ladder_dismount":
			if _walker.is_climbing and not _walker.climb_ladder.is_empty():
				var dd: Vector3 = _walker.climb_ladder["dismount_dir"]
				_walker.dismount_ladder(_walker.world_pos + dd * 0.72, _walker.facing_yaw + PI, 0.5)
		"lad_well_top":
			_walker.mount_ladder(CastleLayout.get_ladder_by_id("well"), CastleLayout.COURT_Y - 0.12)
			_show_toast("抓紧玫瑰古井铁梯 · 按 S 向下攀爬")
		"lad_well_bot":
			_walker.mount_ladder(CastleLayout.get_ladder_by_id("well"), CastleLayout.CELLAR_Y + 0.12)
			_show_toast("抓紧玫瑰古井铁梯 · 按 W 向上攀爬")
		"lad_crypt_top":
			_walker.mount_ladder(CastleLayout.get_ladder_by_id("crypt"), CastleLayout.HALL_Y - 0.12)
			_show_toast("抓紧地宫铁梯 · 按 S 向下攀爬")
		"lad_crypt_bot":
			_walker.mount_ladder(CastleLayout.get_ladder_by_id("crypt"), CastleLayout.CELLAR_Y + 0.12)
			_show_toast("抓紧地宫铁梯 · 按 W 向上攀爬")
		"toggle_light":
			var ti := int(_active_prompt["idx"])
			var tls: Array = _exp_data.get("toggle_lights", [])
			if ti >= 0 and ti < tls.size():
				var next_on := not bool((tls[ti] as Dictionary)["on"])
				if _net != null and _net.is_online():
					_net.send_toggle_light(ti, next_on)
				else:
					_apply_synced_light(ti, next_on)
				_show_toast("灯火已" + ("点亮" if next_on else "熄灭，阴影更深……"))
		"portal":
			WorldHub.open_selector("castle", _walker.active_id, _sfx_on, _bgm_on)
		"door":
			if _net != null and _net.is_online():
				_net.send_toggle_door("main", not _doors_open)
			else:
				_doors_open = not _doors_open
				_play_sfx(_wav_door_creak, -3.5, _rng.randf_range(0.92, 1.06))
				_show_toast("雕花铁门缓缓" + ("敞开，雷雨涌入..." if _doors_open else "闭合"))
		"bed_door":
			if _net != null and _net.is_online():
				_net.send_toggle_door("bed", not _bed_door_open)
			else:
				_bed_door_open = not _bed_door_open
				_play_sfx(_wav_door_creak, -5.0, 1.08)
				_show_toast("卧室橡木门已" + ("推开" if _bed_door_open else "轻掩"))
		"balc_door":
			if _net != null and _net.is_online():
				_net.send_toggle_door("balc", not _balc_door_open)
			else:
				_balc_door_open = not _balc_door_open
				_play_sfx(_wav_door_creak, -4.5, 1.12)
				_show_toast("二楼露台门已" + ("推开，夜雨拂面..." if _balc_door_open else "关上"))
		"lamps":
			_bed_lamps_on = not _bed_lamps_on
			for ll in _bed_lamp_lights:
				ll.light_energy = 2.55 if _bed_lamps_on else 0.0
			for bm in _bed_lamp_bulbs:
				bm.emission_energy_multiplier = 2.8 if _bed_lamps_on else 0.0
			_show_toast("床头暖灯已" + ("点亮" if _bed_lamps_on else "熄灭，留下壁炉与月光"))
		"bed":
			_walker.lie_on_bed(Vector3(-4.60, BED_Y + 0.77, 11.15), PI * 0.5)
			_sleep_panel_open = true
			_sleep_panel.visible = true
		"wake":
			_walker.wake_up(Vector3(-3.75, BED_Y, 11.15))
			_show_toast("轻缓起身")
		"bar":
			_order_open = true
			_order_panel.visible = true
		"seat":
			var st: Dictionary = _seats[_active_prompt["idx"]]
			_walker.sit_on(st["pos"], st["yaw"], st["height"])
		"stand":
			var out_p := _walker.world_pos + Vector3(0.0, 0.0, 0.85)
			if _walker.world_pos.y > 2.85:
				out_p = _walker.world_pos + Vector3(0.0, 0.0, 0.65) if _walker.world_pos.z < 10.5 else (_walker.world_pos + Vector3(sin(_walker.facing_yaw) * 0.72, 0.0, cos(_walker.facing_yaw) * 0.72))
			elif _walker.world_pos.z >= -5.8:
				out_p = _walker.world_pos + Vector3(-0.75 if _walker.world_pos.x < 0.0 else 0.75, 0.0, 0.0)
			_walker.stand_up(out_p)


func _select_drink(idx: int) -> void:
	var d: Dictionary = DRINKS[idx]
	_walker.set_drink(d["name"], d["col"])
	_order_open = false
	_order_panel.visible = false
	# Trigger spectral levitating decanter pouring ceremony tinted to chosen drink!
	_pour_timer = 0.0
	if _decanter_wine_mat != null:
		_decanter_wine_mat.albedo_color = d["col"]
		_decanter_wine_mat.emission = d["col"] * 0.85
	if _pour_stream_mat != null:
		_pour_stream_mat.albedo_color = Color(d["col"].r, d["col"].g, d["col"].b, 0.90)
		_pour_stream_mat.emission = d["col"] * 1.4
	if _fountain_light != null:
		_fountain_light.light_color = d["col"].lerp(Color.WHITE, 0.25)
	_play_sfx(_wav_pour, -4.5, _rng.randf_range(0.96, 1.05))
	_show_toast("醒酒器凌空倾注「%s」· 按 F 举杯细饮" % d["name"])


func _on_char_changed(_id: String) -> void:
	_refresh_status()


func _on_drink_sipped(sips_left: int, max_sips: int, finished: bool) -> void:
	if finished:
		_show_toast("银杯已饮尽，回到吧台按 E 可续杯")
	else:
		_show_toast("轻啜一口 · 剩余 %d/%d 口" % [sips_left, max_sips])


func _show_toast(msg: String) -> void:
	_toast_text = msg
	_toast_timer = 2.6


# ---------- Input Handling ----------

func _unhandled_input(event: InputEvent) -> void:
	if WorldHub.is_menu_open(): return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_press_down_ms = Time.get_ticks_msec()
				_press_drag_dist = 0.0
			else:
				if mb.button_index == MOUSE_BUTTON_LEFT and (Time.get_ticks_msec() - _press_down_ms < 260) and _press_drag_dist < 18.0:
					if _hunt != null and _hunt.mode == "hunter" and _hunt.active:
						_hunt.trigger_hammer_swing()
			_cam_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = clampf(_cam_dist - 0.35, 1.65, 7.5)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = clampf(_cam_dist + 0.35, 1.65, 7.5)
	elif event is InputEventMouseMotion and _cam_dragging:
		var mm := event as InputEventMouseMotion
		_press_drag_dist += mm.relative.length()
		if _hunt != null and _hunt.is_hiding:
			_peek_yaw_off = clampf(_peek_yaw_off - mm.relative.x * 0.0045, -0.65, 0.65)
		else:
			_cam_yaw -= mm.relative.x * 0.0055
			_cam_pitch = clampf(_cam_pitch - mm.relative.y * 0.0045, -0.78, 0.42)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if _order_open:
			if k >= KEY_1 and k <= KEY_4:
				_select_drink(k - KEY_1)
			elif k == KEY_ESCAPE or k == KEY_E:
				_order_open = false
				_order_panel.visible = false
			return
		if _sleep_panel_open:
			if k == KEY_1:
				_sleep_panel_open = false
				_sleep_panel.visible = false
				_sleep_fade_t = 0.0
				_sleep_fade_swapped = false
			elif k == KEY_2 or k == KEY_ESCAPE:
				_sleep_panel_open = false
				_sleep_panel.visible = false
			elif k == KEY_E or k == KEY_SPACE:
				_sleep_panel_open = false
				_sleep_panel.visible = false
				_walker.wake_up(Vector3(-3.75, BED_Y, 11.15))
			return
		if _walker.is_sleeping and (k == KEY_E or k == KEY_SPACE):
			_walker.wake_up(Vector3(-3.75, BED_Y, 11.15))
			return
		match k:
			KEY_G:
				if _hunt != null:
					if _hunt.is_modal_open(): _hunt.close_mode_selector()
					else: _hunt.open_mode_selector()
			KEY_ESCAPE:
				if _hunt != null and _hunt.is_modal_open():
					_hunt.close_mode_selector()
			KEY_Q:
				if _hunt != null and _hunt.active:
					if _hunt.mode == "hunter": _hunt.trigger_blood_rush()
					else: _hunt.trigger_decoy()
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
			KEY_F:
				if _hunt != null and _hunt.mode == "hunter" and _hunt.active:
					_hunt.trigger_hammer_swing()
				elif _walker.trigger_sip():
					pass
				elif not _walker.has_drink():
					_show_toast("手里还没有饮品，去无人秘酿酒台按 E 自斟")
			KEY_M: _toggle_sfx()
			KEY_B: _toggle_bgm()
			KEY_C:
				_free_fly = not _free_fly
				if _free_fly:
					_cam_pos = _cam.position
			KEY_H: _hud_root.visible = not _hud_root.visible
			KEY_W, KEY_UP:
				var now := Time.get_ticks_msec()
				if now - _last_w_tap_ms < 280:
					_double_tap_run = true
				_last_w_tap_ms = now


func _toggle_first_person() -> void:
	_first_person = not _first_person
	_walker.set_first_person(_first_person)
	_refresh_status()


func _toggle_run() -> void:
	var on := _walker.toggle_run_cruise()
	_show_toast("跑步巡航：" + ("开" if on else "关"))
	_refresh_status()


func _toggle_sfx() -> void:
	_sfx_on = not _sfx_on
	_walker.set_sfx_enabled(_sfx_on)
	if _hunt_audio != null: _hunt_audio.set_sfx_enabled(_sfx_on)
	if _sfx_on:
		if PRESETS[_current_preset]["rain"] and _rain_player != null:
			_rain_player.play()
		if _fire_player != null:
			_fire_player.play()
	else:
		if _rain_player != null: _rain_player.stop()
		if _fire_player != null: _fire_player.stop()
		if _thunder_player != null: _thunder_player.stop()
	_refresh_status()


func _toggle_bgm() -> void:
	_bgm_on = not _bgm_on
	if _bgm_player != null:
		if _bgm_on:
			_bgm_player.play()
			_show_toast("已开启低沉哥特大提琴 / 管风琴氛围乐")
		else:
			_bgm_player.stop()
			_show_toast("已静音弦乐氛围")
	_refresh_status()


# ---------- Frosted Gothic HUD ----------

func _make_style(bg: Color, border := Color(0.76, 0.58, 0.30, 0.52), radius := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _make_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color(0.97, 0.92, 0.84))
	b.add_theme_stylebox_override("normal", _make_style(Color(0.11, 0.06, 0.08, 0.84), Color(0.76, 0.56, 0.30, 0.52), 8))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.28, 0.10, 0.14, 0.95), Color(0.96, 0.74, 0.38, 0.92), 8))
	b.pressed.connect(cb)
	return b


func _build_ui() -> void:
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)

	# Top-left slender status pill (larger readable typography!)
	var top_p := PanelContainer.new()
	top_p.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.04, 0.06, 0.86), Color(0.84, 0.64, 0.34, 0.65), 11))
	top_p.position = Vector2(18, 16)
	_lbl_status = Label.new()
	_lbl_status.add_theme_font_size_override("font_size", 17)
	_lbl_status.add_theme_color_override("font_color", Color(0.98, 0.92, 0.80))
	top_p.add_child(_lbl_status)
	_hud_root.add_child(top_p)

	# Dedicated centered toast pill during active hunt matches (zero overlap with top-center badge!)
	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.05, 0.07, 0.90), Color(0.95, 0.72, 0.36, 0.85), 10))
	tp.anchor_left = 0.5; tp.anchor_right = 0.5
	tp.offset_left = -260; tp.offset_right = 260
	tp.offset_top = 92; tp.offset_bottom = 130
	tp.visible = false
	_hunt_toast_lbl = Label.new()
	_hunt_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hunt_toast_lbl.add_theme_font_size_override("font_size", 16)
	_hunt_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	tp.add_child(_hunt_toast_lbl)
	_hud_root.add_child(tp)

	# Center interaction prompt pill (bold, wide, impossible to miss!)
	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.05, 0.08, 0.93), Color(0.96, 0.76, 0.38, 0.95), 12))
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 1.0
	_prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -255
	_prompt_panel.offset_right = 255
	_prompt_panel.offset_top = -132
	_prompt_panel.offset_bottom = -78
	_lbl_prompt = Label.new()
	_lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_prompt.add_theme_font_size_override("font_size", 18)
	_lbl_prompt.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76))
	_prompt_panel.add_child(_lbl_prompt)
	_prompt_panel.visible = false
	_hud_root.add_child(_prompt_panel)

	# Wine Ordering Card (appears on E at bar)
	_order_panel = PanelContainer.new()
	_order_panel.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.04, 0.06, 0.95), Color(0.90, 0.70, 0.34, 0.92), 14))
	_order_panel.anchor_left = 0.5
	_order_panel.anchor_right = 0.5
	_order_panel.anchor_top = 0.5
	_order_panel.anchor_bottom = 0.5
	_order_panel.offset_left = -230
	_order_panel.offset_right = 230
	_order_panel.offset_top = -165
	_order_panel.offset_bottom = 165
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 10)
	var ot := Label.new()
	ot.text = "绯红庄园 · 无人秘酿酒台"
	ot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ot.add_theme_font_size_override("font_size", 22)
	ot.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48))
	ov.add_child(ot)
	for i in range(DRINKS.size()):
		var d: Dictionary = DRINKS[i]
		var idx := i
		ov.add_child(_make_btn("%d  %s   %s" % [i + 1, d["name"], d["price"]], func(): _select_drink(idx)))
	ov.add_child(_make_btn("Esc / E  收起", func():
		_order_open = false
		_order_panel.visible = false))
	_order_panel.add_child(ov)
	_order_panel.visible = false
	_hud_root.add_child(_order_panel)

	# Sleep Options Panel (appears when lying down on the 4-poster canopy bed!)
	_sleep_panel = PanelContainer.new()
	_sleep_panel.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.04, 0.06, 0.95), Color(0.90, 0.70, 0.34, 0.90), 14))
	_sleep_panel.anchor_left = 0.5
	_sleep_panel.anchor_right = 0.5
	_sleep_panel.anchor_top = 0.5
	_sleep_panel.anchor_bottom = 0.5
	_sleep_panel.offset_left = -220
	_sleep_panel.offset_right = 220
	_sleep_panel.offset_top = -125
	_sleep_panel.offset_bottom = 125
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	var st_lbl := Label.new()
	st_lbl.text = "绯红丝绒四柱大床"
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_lbl.add_theme_font_size_override("font_size", 22)
	st_lbl.add_theme_color_override("font_color", Color(0.96, 0.80, 0.46))
	sv.add_child(st_lbl)
	sv.add_child(_make_btn("1  闭眼入眠 · 睡到下一天气", func():
		_sleep_panel_open = false
		_sleep_panel.visible = false
		_sleep_fade_t = 0.0
		_sleep_fade_swapped = false))
	sv.add_child(_make_btn("2  安静听雨小憩（保留视角）", func():
		_sleep_panel_open = false
		_sleep_panel.visible = false))
	sv.add_child(_make_btn("E / Space  起身", func():
		_sleep_panel_open = false
		_sleep_panel.visible = false
		_walker.wake_up(Vector3(-3.75, BED_Y, 11.15))))
	_sleep_panel.add_child(sv)
	_sleep_panel.visible = false
	_hud_root.add_child(_sleep_panel)

	# Full-screen gentle eyelid fade overlay for weather-advancing sleep
	_sleep_fade_rect = ColorRect.new()
	_sleep_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sleep_fade_rect.color = Color(0.02, 0.01, 0.03, 0.0)
	_sleep_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_sleep_fade_rect)

	# Bottom dock bar (slightly taller for larger crisp labels!)
	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.04, 0.06, 0.86), Color(0.80, 0.60, 0.32, 0.58), 12))
	dock.anchor_left = 0.0
	dock.anchor_right = 1.0
	dock.anchor_top = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_left = 14
	dock.offset_right = -14
	dock.offset_top = -68
	dock.offset_bottom = -12
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER

	for i in range(PRESETS.size()):
		var pi := i
		var pb := _make_btn("%d %s" % [i + 1, PRESETS[i]["name"]], func(): _apply_preset(pi))
		_preset_btns.append(pb)
		hb.add_child(pb)
	hb.add_child(VSeparator.new())
	for i in range(VIEWPOINTS.size()):
		var vi := i
		var vb := _make_btn("F%d %s" % [i + 1, VIEWPOINTS[i]["name"]], func(): _apply_viewpoint(vi))
		_view_btns.append(vb)
		hb.add_child(vb)
	hb.add_child(VSeparator.new())
	_btn_char = _make_btn("Tab Luna", func(): _walker.cycle_character())
	_btn_cam = _make_btn("V 三称", _toggle_first_person)
	_btn_run = _make_btn("R 步行", _toggle_run)
	_btn_sfx = _make_btn("M 音效:开", _toggle_sfx)
	_btn_bgm = _make_btn("B 弦乐:关", _toggle_bgm)
	_btn_drink = _make_btn("F 品饮", func(): _walker.trigger_sip())
	_btn_drink.visible = false
	_btn_drink.modulate = Color(1.0, 0.86, 0.48)
	_btn_mode = _make_btn("G 玩法", func():
		if _hunt != null: _hunt.open_mode_selector())
	_btn_mode.modulate = Color(1.0, 0.68, 0.64)
	for b in [_btn_mode, _btn_char, _btn_cam, _btn_run, _btn_sfx, _btn_bgm, _btn_drink]:
		hb.add_child(b)

	dock.add_child(hb)
	_hud_root.add_child(dock)


func _refresh_status() -> void:
	if _lbl_status == null:
		return
	var pname: String = PRESETS[_current_preset]["name"]
	var zname: String = CastleLayout.get_zone_name(_walker.world_pos)
	var txt := "%s · %s" % [zname, pname]
	var show_top_toast := (_toast_timer > 0.0 and _toast_text != "")
	if _hunt != null and _hunt.active:
		if _hunt_toast_lbl != null:
			_hunt_toast_lbl.text = _toast_text
			(_hunt_toast_lbl.get_parent() as Control).visible = show_top_toast
	else:
		if _hunt_toast_lbl != null:
			(_hunt_toast_lbl.get_parent() as Control).visible = false
		if show_top_toast:
			txt += "  |  " + _toast_text
		elif _walker.has_drink():
			txt += "  |  🍷 %s (%d/4)" % [_walker.get_drink_name(), _walker.get_sips_left()]
		else:
			txt += "  |  G 捉迷藏 · E 互动 · Q 假声"
	_lbl_status.text = txt
	if _btn_mode != null and _hunt != null:
		_btn_mode.text = "G 猎手" if _hunt.mode == "hunter" else ("G 潜夜" if _hunt.mode == "hider" else "G 玩法")
	if _btn_char != null:
		_btn_char.text = "Tab " + _walker.active_id.capitalize()
	if _btn_cam != null:
		_btn_cam.text = "V 一称" if _first_person else "V 三称"
	if _btn_run != null:
		_btn_run.text = "R 奔跑" if _walker.is_run_cruise() else "R 步行"
	if _btn_sfx != null:
		_btn_sfx.text = "M 音效:开" if _sfx_on else "M 音效:关"
	if _btn_bgm != null:
		_btn_bgm.text = "B 弦乐:开" if _bgm_on else "B 弦乐:关"
	if _btn_drink != null:
		_btn_drink.visible = _walker.has_drink()
		if _btn_drink.visible:
			_btn_drink.text = "F 品饮 (%d/4)" % _walker.get_sips_left()


func _setup_expansion_shot(tag: String) -> void:
	match tag:
		"rose_maze":
			_walker.place_at(Vector3(-23.2, COURT_Y, 6.2), -2.2)
			_cam_yaw = 0.65; _cam_pitch = -0.14; _cam_dist = 6.2
		"graveyard":
			_walker.place_at(Vector3(24.6, COURT_Y, 6.6), -2.6)
			_cam_yaw = -0.45; _cam_pitch = -0.10; _cam_dist = 6.4
		"glasshouse":
			_walker.place_at(Vector3(27.4, COURT_Y, 2.2), PI)
			_cam_yaw = 0.25; _cam_pitch = -0.08; _cam_dist = 5.4
		"library":
			var sec: Dictionary = _exp_data.get("door_pivots", {}).get("secret", {})
			if not sec.is_empty(): sec["open"] = true; sec["ang"] = 1.65
			_walker.place_at(Vector3(-16.2, HALL_Y, -5.2), -2.4)
			_cam_yaw = 0.52; _cam_pitch = -0.06; _cam_dist = 3.8
		"gallery":
			_walker.place_at(Vector3(13.2, HALL_Y, 2.8), 2.8)
			_cam_yaw = -0.45; _cam_pitch = -0.06; _cam_dist = 4.9
		"cellar":
			_walker.place_at(Vector3(-3.8, CastleLayout.CELLAR_Y, -2.6), -PI * 0.5)
			_cam_yaw = 0.95; _cam_pitch = -0.04; _cam_dist = 5.6
		"crypt":
			_walker.place_at(Vector3(4.2, CastleLayout.CELLAR_Y, -2.6), 0.5)
			_cam_yaw = -0.55; _cam_pitch = -0.12; _cam_dist = 5.2
		"mirror_hall":
			_walker.place_at(Vector3(-12.8, BED_Y, 10.6), PI)
			_cam_yaw = 0.22; _cam_pitch = -0.04; _cam_dist = 3.2
		"study":
			_walker.place_at(Vector3(14.8, BED_Y, 10.8), 0.35)
			_cam_yaw = -0.65; _cam_pitch = -0.06; _cam_dist = 3.2
		"bell_tower":
			_walker.place_at(Vector3(16.0, CastleLayout.BELL_Y, -0.4), PI)
			_cam_yaw = 0.36; _cam_pitch = -0.22; _cam_dist = 6.2
		"actors":
			# Dramatic front-lit lineup of all 5 bespoke masked characters cleanly in front of the Banquet Table!
			var grp := Node3D.new(); grp.name = "ActorsLineup"; add_child(grp)
			var ids := CastleMaskedActors.ACTOR_IDS
			for i in range(ids.size()):
				var rig := CastleMaskedActors.build_actor(ids[i], ids[i] == "iron_hunter")
				var rn: Node3D = rig["root"]
				rn.position = Vector3(-2.6 + float(i) * 1.30, HALL_Y, 4.45)
				rn.rotation.y = 0.0
				grp.add_child(rn)
				CastleMaskedActors.animate_actor(rig, "idle", 0.0, 0.5)
			_add_point_light(grp, Vector3(0.0, HALL_Y + 2.4, 6.2), Color(1.0, 0.88, 0.72), 4.8, 14.0, false, false)
			_walker.visible = false
			_free_fly = true
			_cam_pos = Vector3(0.0, HALL_Y + 1.55, 7.18)
			_cam_yaw = 0.0; _cam_pitch = -0.05
			_cam.fov = 66.0
		"hunter_hud":
			_hunt.start_mode("hunter", false)
			_walker.place_at(Vector3(-0.6, HALL_Y, 4.4), PI)
			_cam_yaw = 0.14; _cam_pitch = -0.06; _cam_dist = 3.2
		"hider_chase":
			_hunt.start_mode("hider", false)
			_walker.place_at(Vector3(-0.8, HALL_Y, 4.0), PI)
			if not _hunt.actors.is_empty():
				var ha: Dictionary = _hunt.actors[0]
				ha["pos"] = Vector3(0.8, HALL_Y, 0.2)
				ha["yaw"] = 0.0
				ha["state"] = "chase"
				var rn: Node3D = ha["rig"]["root"]
				rn.position = ha["pos"]; rn.rotation.y = 0.0
			_cam_yaw = -0.22; _cam_pitch = -0.05; _cam_dist = 2.85
		"peephole":
			_hunt.start_mode("hider", false)
			var sp: Dictionary = _hunt.hiding_spots[1] # Mirror Hall wardrobe!
			_hunt.interact_with_spot(sp)
			if not _hunt.actors.is_empty():
				var ha2: Dictionary = _hunt.actors[0]
				ha2["pos"] = Vector3(-10.2, BED_Y, 9.6)
				ha2["yaw"] = 0.0
				var rn2: Node3D = ha2["rig"]["root"]
				rn2.position = ha2["pos"]; rn2.rotation.y = 0.0
		"mode_menu":
			_hunt.open_mode_selector()
		_:
			pass
