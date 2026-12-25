extends Node3D

# 《琉璃沙海 · 镜面光柱神殿》 (Mirage Temple — Dunes, Optics Puzzles & Oasis Revival)
# Pure procedural PBR + Forward+ showcase scene occupying slot #1 in WorldHub.
# Modular architecture:
# - MirageOptics.gd: Ray-traced volumetric beam engine, color mixing, ±7° snap, H hint
# - SandWalker.gd: Existing SVL protagonists (luna/skyler/velvet, Tab switch), bronze-glass sandboard
# - MirageTempleShowcase.gd (this file): Terrain, 5 progressive temples, 3 lighting presets,
#   oasis revival climax, wind-ring sandboard track, speedrun timer, audio & WorldHub integration

const PRESETS := [
	{
		"name": "金暮夕照",
		"sky_top": Color(0.18, 0.24, 0.48),
		"sky_hor": Color(0.96, 0.58, 0.30),
		"sky_gnd": Color(0.46, 0.28, 0.16),
		"sun_col": Color(1.00, 0.72, 0.40),
		"sun_eng": 1.38,
		"sun_rot": Vector3(-16.0, -48.0, 0.0),
		"amb_col": Color(0.62, 0.46, 0.38),
		"amb_eng": 0.48,
		"fog_col": Color(0.88, 0.58, 0.34),
		"fog_den": 0.0030,
		"aurora_a": 0.0,
		"star_a": 0.10,
		"dust_col": Color(1.00, 0.84, 0.50, 0.62),
		"exp": 0.86,
		"brazier_e": 1.6,
	},
	{
		"name": "炽午晴漠",
		"sky_top": Color(0.10, 0.44, 0.88),
		"sky_hor": Color(0.76, 0.86, 0.94),
		"sky_gnd": Color(0.72, 0.60, 0.42),
		"sun_col": Color(1.00, 0.96, 0.86),
		"sun_eng": 1.48,
		"sun_rot": Vector3(-48.0, -32.0, 0.0),
		"amb_col": Color(0.54, 0.68, 0.86),
		"amb_eng": 0.52,
		"fog_col": Color(0.88, 0.82, 0.68),
		"fog_den": 0.0018,
		"aurora_a": 0.0,
		"star_a": 0.0,
		"dust_col": Color(1.00, 0.94, 0.76, 0.42),
		"exp": 0.78,
		"brazier_e": 0.55,
	},
	{
		"name": "星河绿洲",
		"sky_top": Color(0.02, 0.05, 0.16),
		"sky_hor": Color(0.08, 0.24, 0.34),
		"sky_gnd": Color(0.03, 0.06, 0.12),
		"sun_col": Color(0.54, 0.82, 1.00),
		"sun_eng": 0.68,
		"sun_rot": Vector3(-34.0, 42.0, 0.0),
		"amb_col": Color(0.18, 0.36, 0.54),
		"amb_eng": 0.56,
		"fog_col": Color(0.05, 0.14, 0.24),
		"fog_den": 0.0024,
		"aurora_a": 0.92,
		"star_a": 1.00,
		"dust_col": Color(0.38, 0.96, 0.92, 0.72),
		"exp": 1.12,
		"brazier_e": 2.4,
	},
]

const VIEWPOINTS := [
	{"label": "太阳广场", "pos": Vector3(2.8, 2.0, 22.4), "yaw": -3.02, "cam_yaw": 0.10, "pitch": 0.20, "dist": 6.2},
	{"label": "一殿·启光", "pos": Vector3(28.2, 4.2, -3.5), "yaw": 1.57, "cam_yaw": -1.35, "pitch": 0.34, "dist": 9.5},
	{"label": "二殿·双影", "pos": Vector3(0.0, 4.6, 53.5), "yaw": PI, "cam_yaw": 0.0, "pitch": 0.36, "dist": 10.5},
	{"label": "三殿·绯蓝", "pos": Vector3(-53.5, 5.0, 0.0), "yaw": 1.57, "cam_yaw": -1.57, "pitch": 0.34, "dist": 11.0},
	{"label": "四殿·双层", "pos": Vector3(10.0, 5.4, -31.5), "yaw": 2.75, "cam_yaw": 0.38, "pitch": 0.28, "dist": 10.5},
	{"label": "沙脊滑道", "pos": Vector3(44.0, 7.2, 42.0), "yaw": -2.35, "cam_yaw": 0.78, "pitch": 0.22, "dist": 8.0},
]

# Key world geometry constants (exact shared source of truth for visuals + physics!)
const OASIS_ISLAND_R := 5.4
const OASIS_RIM_R := 16.5
const PLAZA_OUTER_R := 26.5
const PLAZA_Y := 2.0
const ISLAND_Y := 1.6
const OASIS_WATER_HIDDEN_Y := -1.85
const OASIS_WATER_FULL_Y := 0.78

const EXTRA_LAKES := [
	{"name": "NE", "x": 31.5, "z": -30.5, "r": 10.2, "aspect": 1.24, "rot": 0.42, "seed": 1.1, "floor_y": 1.65, "water_y": 3.55, "hidden_y": 0.90},
	{"name": "SE", "x": 32.0, "z": 30.0, "r": 11.4, "aspect": 1.18, "rot": -0.58, "seed": 2.6, "floor_y": 1.65, "water_y": 3.55, "hidden_y": 0.90},
	{"name": "SW", "x": -31.5, "z": 31.5, "r": 10.6, "aspect": 1.28, "rot": 0.85, "seed": 4.2, "floor_y": 1.65, "water_y": 3.55, "hidden_y": 0.90},
	{"name": "NW", "x": -32.0, "z": -30.5, "r": 11.0, "aspect": 1.20, "rot": -0.34, "seed": 5.7, "floor_y": 1.65, "water_y": 3.55, "hidden_y": 0.90},
]

const T1_CENTER := Vector2(38.0, 0.0)
const T1_Y := 4.2
const T2_CENTER := Vector2(0.0, 44.0)
const T2_Y := 4.6
const T3_CENTER := Vector2(-42.0, 0.0)
const T3_Y := 5.0
const T4_CENTER := Vector2(0.0, -44.0)
const T4_Y := 5.4
const T4_UPPER_Y := 10.6

const PORTAL_POS := Vector3(-4.2, 2.0, 22.2)
const PLAY_LIMIT := 88.0

var _rng := RandomNumberGenerator.new()
var _optics: MirageOptics
var _walker: SandWalker
var _cam: Camera3D
var _cam_yaw := 0.0
var _cam_pitch := 0.16
var _cam_dist := 7.6
var _orbit_drag := false
var _first_person := false
var _cam_override := false

# Environment & VFX
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _star_mat: StandardMaterial3D
var _aurora_mats: Array[StandardMaterial3D] = []
var _dust_particles: GPUParticles3D
var _dust_mat: StandardMaterial3D
var _firefly_particles: GPUParticles3D
var _brazier_lights: Array[OmniLight3D] = []
var _rune_mats: Array[StandardMaterial3D] = []

# Oasis revival & grand beams
var _sand_mat: ShaderMaterial
var _oasis_water: MeshInstance3D
var _oasis_water_mat: ShaderMaterial
var _extra_lake_meshes: Array[Dictionary] = []
var _water_ripple_pool: Array[Dictionary] = []
var _water_ripple_idx := 0
var _last_ripple_pos := Vector3(999.0, 0.0, 999.0)
var _was_in_water := false
var _oasis_target_y := OASIS_WATER_HIDDEN_Y
var _oasis_revived := false
var _oasis_revive_t := 0.0
var _palm_frond_mats: Array[StandardMaterial3D] = []
var _palm_crowns: Array[Node3D] = []
var _lotus_nodes: Array[Node3D] = []
var _extra_lotuses: Array[Dictionary] = []
var _oasis_trees_root: Node3D
var _oasis_trees: Array[Dictionary] = []
var _revived_tree_cyls: Array[Dictionary] = []
var _oasis_grass_mm: MultiMeshInstance3D
var _oasis_grass_mat: ShaderMaterial
var _oasis_flower_mm: MultiMeshInstance3D
var _oasis_flower_mat: ShaderMaterial
var _tower_seal_mats: Array[StandardMaterial3D] = []
var _grand_beams: Dictionary = {} # temple_id -> Node3D
var _sky_pillar: Node3D
var _ripple_rings: Array[Dictionary] = []

class MouseSteerReticle extends Control:
	var steer_val := 0.0
	var boost_on := false

	func _draw() -> void:
		var c := size * 0.5
		var col := Color(0.32, 1.0, 0.96, 0.90) if boost_on else Color(1.0, 0.88, 0.44, 0.88)
		var ring_col := Color(col.r, col.g, col.b, 0.42)
		var r := 22.0 + absf(steer_val) * 6.0
		draw_arc(c, r, 0.0, TAU, 32, ring_col, 2.2, true)
		draw_circle(c, 3.2, col)
		# Curved directional steering chevron pointing left/right proportional to steer_val!
		if absf(steer_val) > 0.04:
			var side := -1.0 if steer_val > 0.0 else 1.0 # steer>0 turns left (-X on screen), steer<0 turns right (+X)
			var tip := c + Vector2(side * (r + 12.0 + absf(steer_val) * 10.0), 0.0)
			var base := c + Vector2(side * (r + 2.0), 0.0)
			draw_line(c + Vector2(side * 6.0, 0.0), base, col, 2.4, true)
			var tri := PackedVector2Array([tip, base + Vector2(0.0, -7.0), base + Vector2(0.0, 7.0)])
			draw_colored_polygon(tri, col)
		else:
			# Straight-ahead upward chevron when centered in deadzone
			var tip := c + Vector2(0.0, -(r + 10.0))
			var tri := PackedVector2Array([tip, c + Vector2(-6.0, -(r + 1.0)), c + Vector2(6.0, -(r + 1.0))])
			draw_colored_polygon(tri, col)


# Sandboarding & Electric Turbo Boost + Wind-Ring Track
var _sprint_toggle := false
var _boarding := false
var _mouse_steer_enabled := true
var _mouse_steer_active := false
var _mouse_steer_pos := Vector2(680.0, 400.0)
var _mouse_steer_val := 0.0
var _mouse_steer_reticle: MouseSteerReticle
var _board_spd := 0.0
var _board_heading := PI
var _board_vy := 0.0
var _board_air := false
var _board_energy := 100.0
var _board_boosting := false
var _board_drift := 0.0
var _wind_rings: Array[Dictionary] = []
var _wind_ring_root: Node3D
var _wind_ring_shader_mat: ShaderMaterial
var _wind_boost_cd := 0.0
const TERRAIN_SPAN := 175.0
const TERRAIN_SEGS := 196
const SAND_TRAIL_LIFE := 3.8
const ENERGY_TRAIL_LIFE := 1.25
const TEMPLE_SHORT_NAMES := ["", "启光", "双影", "绯蓝", "双层", "太阳塔"]
const TEMPLE_FULL_NAMES := ["", "启光门厅", "双影回廊", "绯蓝密室", "流沙双层塔", "终局太阳神殿"]

var _terrain_heights: PackedFloat32Array = PackedFloat32Array()
var _temple_labels_3d: Dictionary = {} # tid -> Label3D
var _temple_chips: Dictionary = {}     # tid -> Button
var _sand_trail_pool: Array[Dictionary] = []
var _trail_idx := 0
var _energy_trail_pool: Array[Dictionary] = []
var _energy_trail_idx := 0
var _last_trail_pos := Vector3(999.0, 0.0, 999.0)
var _last_energy_pos := Vector3(999.0, 0.0, 999.0)

# Gameplay state & Speedrun timer
var _preset_idx := 0 # Default: 金暮夕照
var _vp_idx := 0
var _menu_open := false
var _sfx_on := true
var _bgm_on := false
var _speedrun_active := false
var _speedrun_time := 0.0
var _speedrun_best := -1.0
var _selected_node_id := ""
var _nearby_info: Dictionary = {}
var _toast_t := 0.0
var _temple_unlocked_t5 := false

# Solid obstacle AABBs / cylinders for player XZ collision
var _solid_boxes: Array[AABB] = []
var _solid_cyls: Array[Dictionary] = [] # {x, z, r, max_y}

# Audio
var _fx_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _wav_rotate: AudioStreamWAV
var _wav_snap: AudioStreamWAV
var _wav_temple: AudioStreamWAV
var _wav_oasis: AudioStreamWAV
var _wav_ring: AudioStreamWAV
var _wav_hint: AudioStreamWAV

# UI
var _status_lbl: Label
var _timer_lbl: Label
var _prompt_btn: Button
var _hint_btn: Button
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _menu_dim: ColorRect
var _rotate_bar: PanelContainer
var _rotate_lbl: Label
var _boost_panel: PanelContainer
var _boost_lbl: Label
var _boost_fill: ColorRect


func _ready() -> void:
	_rng.randomize()
	_setup_env_and_sky()
	_build_desert_terrain()
	_build_distant_dunes_and_ruins()
	_build_central_oasis_and_tower()
	_build_extra_lakes()
	_build_temple_structures()
	_build_oasis_flora()
	_build_wind_ring_track()
	_build_sand_trail_pool()

	_optics = MirageOptics.new()
	_optics.name = "MirageOptics"
	_optics.ground_height_fn = func(x: float, z: float) -> float: return float(_sample_terrain_mesh(x, z)["y"])
	add_child(_optics)
	_build_all_optics_puzzles()
	_optics.snap_locked.connect(_on_snap_locked)
	_optics.receiver_lit.connect(_on_receiver_lit)
	_optics.temple_solved.connect(_on_temple_solved)
	_optics.state_changed.connect(_refresh_status)
	_optics.trace_all(false)

	WorldHub.build_portal(self, "mirage", PORTAL_POS, 12.0)
	_solid_cyls.append({"x": PORTAL_POS.x, "z": PORTAL_POS.z, "r": 0.95, "max_y": 5.0})
	var p_lbl := _make_label_3d("✦ 跨地图传送门 (E)", PORTAL_POS + Vector3(0.0, 3.70, 0.0), 48, Color(0.56, 1.0, 0.96), 0.0086)
	p_lbl.name = "PortalLabel"
	var p_beam := _cyl(self, 0.16, 0.36, 10.5, PORTAL_POS + Vector3(0.0, 5.25, 0.0), _add_beam_mat(Color(0.24, 0.96, 0.90), 0.16, 1.4), 10, Vector3.ZERO, false)
	p_beam.name = "PortalBeacon"

	_init_audio()
	_walker = SandWalker.new()
	add_child(_walker)
	if WorldHub.saved_char_id != "":
		_walker.set_character(WorldHub.saved_char_id)
	_sfx_on = WorldHub.saved_sfx_on
	_bgm_on = WorldHub.saved_bgm_on
	_walker.set_sfx_enabled(_sfx_on)
	if _bgm_on and _bgm_player != null:
		_bgm_player.play()
	_walker.char_changed.connect(func(_id: String) -> void: _refresh_status())

	_setup_camera()
	_setup_particles()
	_build_ui()
	_load_saved_progress()
	_apply_preset(_preset_idx)
	_apply_viewpoint(0)
	_refresh_status()

	var arr_msg := WorldHub.consume_arrival_toast("mirage")
	if arr_msg != "":
		_show_toast(arr_msg)


# ---------- Continuous Desert Heightfield (Shared Ground Truth!) ----------

static func _smoothstep(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / maxf(e1 - e0, 0.0001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _pad_blend(x: float, z: float, cx: float, cz: float, hx: float, hz: float, feather: float) -> float:
	var dx := maxf(absf(x - cx) - hx, 0.0)
	var dz := maxf(absf(z - cz) - hz, 0.0)
	var d := sqrt(dx * dx + dz * dz)
	return 1.0 - _smoothstep(0.0, feather, d)


static func _lake_norm_dist(lk: Dictionary, x: float, z: float) -> float:
	var dx := x - float(lk["x"])
	var dz := z - float(lk["z"])
	var rot := float(lk["rot"])
	var cr := cos(rot)
	var sr := sin(rot)
	var lx := dx * cr + dz * sr
	var lz := (-dx * sr + dz * cr) / float(lk["aspect"])
	var ang := atan2(lz, lx)
	var sd := float(lk["seed"])
	var warp := 1.0 + 0.16 * sin(ang * 2.0 + sd) + 0.11 * cos(ang * 3.0 - sd * 1.4) + 0.05 * sin(ang * 5.0 + sd * 0.7)
	var rad := float(lk["r"]) * warp
	return sqrt(lx * lx + lz * lz) / maxf(rad, 1.0)


static func terrain_y(x: float, z: float) -> float:
	# Flowing barchan desert dunes base (smoothed around the inner temple ring so zero cliffs clip plazas/beams!)
	var r := sqrt(x * x + z * z)
	var inner_amp := lerpf(0.28, 1.0, _smoothstep(24.0, 56.0, r))
	var w1 := sin(x * 0.048 + z * 0.032) * 2.1 * inner_amp
	var w2 := cos(x * 0.035 - z * 0.056) * 1.8 * inner_amp
	var ridge := (1.0 - absf(sin(x * 0.026 + z * 0.042 + 0.6))) * 2.8 * inner_amp
	# Sweeping outer bowl lift so sandboarding inward toward the oasis feels blazing fast!
	var rim_lift := _smoothstep(42.0, 88.0, r) * 8.4
	var far_mountain := _smoothstep(84.0, 152.0, r) * (24.0 + 10.0 * absf(sin(atan2(z, x) * 3.5 + 0.8)))
	var h := 2.4 + w1 + w2 + ridge * 0.7 + rim_lift + far_mountain

	# 4 Natural organic irregular satellite oasis hollows (NE / SE / SW / NW) that flood into crystal lagoons on Revival!
	for lk in EXTRA_LAKES:
		var nd := _lake_norm_dist(lk, x, z)
		if nd < 1.48:
			var lw := 1.0 - _smoothstep(0.60, 1.48, nd)
			h = lerpf(h, float(lk["floor_y"]), lw)

	# Central oasis plaza ring & dry sunken basin (strictly flat out to 24.8, gentle feather to 31.2!)
	var plaza_w := 1.0 - _smoothstep(24.8, 31.2, r)
	if plaza_w > 0.0:
		var ch := PLAZA_Y
		if r < OASIS_RIM_R:
			var pit_u := _smoothstep(OASIS_ISLAND_R + 0.6, OASIS_RIM_R, r)
			var pit_y := lerpf(-1.65, PLAZA_Y, pit_u)
			if r <= OASIS_ISLAND_R + 2.4:
				var isl_u := _smoothstep(OASIS_ISLAND_R - 0.4, OASIS_ISLAND_R + 2.6, r)
				ch = lerpf(ISLAND_Y, pit_y, isl_u)
			else:
				ch = pit_y
		h = lerpf(h, ch, plaza_w)

	# Smooth 4-direction approach avenues from plaza rim (r=24.8) to temple slab fronts
	var plaza_guard := _smoothstep(24.8, 25.8, r)
	if plaza_guard > 0.0:
		if absf(z) <= 13.5 and x >= 24.2 and x <= 28.0:
			var u1 := clampf((x - 24.8) / 1.8, 0.0, 1.0)
			var aw1 := (1.0 - _smoothstep(8.0, 13.5, absf(z))) * plaza_guard
			h = lerpf(h, lerpf(PLAZA_Y - 0.08, T1_Y - 0.24, u1), aw1)
		if absf(x) <= 15.0 and z >= 24.2 and z <= 31.0:
			var u2 := clampf((z - 24.8) / 4.4, 0.0, 1.0)
			var aw2 := (1.0 - _smoothstep(9.0, 15.0, absf(x))) * plaza_guard
			h = lerpf(h, lerpf(PLAZA_Y - 0.08, T2_Y - 0.24, u2), aw2)
		if absf(z) <= 14.5 and x >= -30.0 and x <= -24.2:
			var u3 := clampf((-24.8 - x) / 3.8, 0.0, 1.0)
			var aw3 := (1.0 - _smoothstep(8.5, 14.5, absf(z))) * plaza_guard
			h = lerpf(h, lerpf(PLAZA_Y - 0.08, T3_Y - 0.24, u3), aw3)
		if absf(x) <= 15.5 and z >= -32.0 and z <= -24.2:
			var u4 := clampf((-24.8 - z) / 5.8, 0.0, 1.0)
			var aw4 := (1.0 - _smoothstep(9.5, 15.5, absf(x))) * plaza_guard
			h = lerpf(h, lerpf(PLAZA_Y - 0.08, T4_Y - 0.24, u4), aw4)

	# 4 Outer Temple Sandstone Terraces — sand pad sits cleanly -0.24m BELOW each stone slab top (T_Y) + wide 0.8m margin!
	var w1p := _pad_blend(x, z, T1_CENTER.x, T1_CENTER.y, 12.2, 12.2, 4.6) * plaza_guard
	if w1p > 0.0:
		h = lerpf(h, T1_Y - 0.24, w1p)
	var w2p := _pad_blend(x, z, 0.0, 42.8, 14.2, 14.4, 4.6) * plaza_guard
	if w2p > 0.0:
		h = lerpf(h, T2_Y - 0.24, w2p)
	var w3p := _pad_blend(x, z, T3_CENTER.x, T3_CENTER.y, 14.2, 13.7, 4.6) * plaza_guard
	if w3p > 0.0:
		h = lerpf(h, T3_Y - 0.24, w3p)
	var w4p := _pad_blend(x, z, T4_CENTER.x, T4_CENTER.y, 15.2, 14.2, 4.6) * plaza_guard
	if w4p > 0.0:
		h = lerpf(h, T4_Y - 0.24, w4p)

	# Guarantee ZERO sand poke-through above T_Y - 0.22 inside any temple slab + 0.6m perimeter!
	if absf(x - T1_CENTER.x) <= 12.1 and absf(z - T1_CENTER.y) <= 12.1:
		h = minf(h, T1_Y - 0.22)
	if absf(x) <= 14.1 and z >= 28.5 and z <= 57.1:
		h = minf(h, T2_Y - 0.22)
	if absf(x - T3_CENTER.x) <= 14.1 and absf(z - T3_CENTER.y) <= 13.6:
		h = minf(h, T3_Y - 0.22)
	if absf(x - T4_CENTER.x) <= 15.1 and absf(z - T4_CENTER.y) <= 14.1:
		h = minf(h, T4_Y - 0.22)

	# Guarantee ZERO sand poke-through across all 4 sandstone approach ramps (with smooth banked side flanks)!
	if x >= 23.6 and x <= 27.6 and absf(z) <= 8.2:
		var u1c := clampf((x - 24.4) / 2.4, 0.0, 1.0)
		var ry1 := lerpf(PLAZA_Y, T1_Y, u1c) - 0.24
		var b1 := 1.0 - _smoothstep(4.6, 8.2, absf(z))
		h = minf(h, lerpf(h, ry1, b1))
	if z >= 23.6 and z <= 30.0 and absf(x) <= 8.6:
		var u2c := clampf((z - 24.4) / 5.0, 0.0, 1.0)
		var ry2 := lerpf(PLAZA_Y, T2_Y, u2c) - 0.24
		var b2 := 1.0 - _smoothstep(5.0, 8.6, absf(x))
		h = minf(h, lerpf(h, ry2, b2))
	if x >= -29.6 and x <= -23.6 and absf(z) <= 8.2:
		var u3c := clampf((-24.4 - x) / 4.4, 0.0, 1.0)
		var ry3 := lerpf(PLAZA_Y, T3_Y, u3c) - 0.24
		var b3 := 1.0 - _smoothstep(4.6, 8.2, absf(z))
		h = minf(h, lerpf(h, ry3, b3))
	if z >= -31.6 and z <= -23.6 and absf(x) <= 8.6:
		var u4c := clampf((-24.4 - z) / 6.4, 0.0, 1.0)
		var ry4 := lerpf(PLAZA_Y, T4_Y, u4c) - 0.24
		var b4 := 1.0 - _smoothstep(5.0, 8.6, absf(x))
		h = minf(h, lerpf(h, ry4, b4))

	return h


static func deck_surface_y(x: float, z: float, cur_y: float) -> float:
	var best := -999.0
	# 1. Central Solar Tower Island & South Causeway Bridge (solid walkway across oasis pit!)
	var r := sqrt(x * x + z * z)
	if r <= OASIS_ISLAND_R - 0.1:
		best = maxf(best, ISLAND_Y + 0.16)
	if absf(x) <= 2.15 and z >= 4.7 and z <= 18.0:
		# Smoothly bridge from Island (1.76) up to South Plaza rim (2.00) over z in [15.6..18.0]
		var bu := clampf((z - 15.6) / 2.4, 0.0, 1.0)
		var by := lerpf(ISLAND_Y + 0.16, PLAZA_Y, bu)
		if cur_y >= by - 1.8:
			best = maxf(best, by)

	# 2. All 4 Outer Temple Sandstone Terrace Slabs (top EXACTLY at T_Y, sand pad sits -0.24m underneath!)
	if absf(x - T1_CENTER.x) <= 11.4 and absf(z - T1_CENTER.y) <= 11.4 and cur_y >= T1_Y - 1.6:
		best = maxf(best, T1_Y)
	if absf(x - T2_CENTER.x) <= 13.4 and z >= 29.2 and z <= 56.4 and cur_y >= T2_Y - 1.6:
		best = maxf(best, T2_Y)
	if absf(x - T3_CENTER.x) <= 13.4 and absf(z - T3_CENTER.y) <= 12.9 and cur_y >= T3_Y - 1.6:
		best = maxf(best, T3_Y)
	if absf(x - T4_CENTER.x) <= 14.4 and absf(z - T4_CENTER.y) <= 13.4 and cur_y >= T4_Y - 1.6:
		best = maxf(best, T4_Y)

	# 2b. Wide cardinal sandstone approach ramps linking Central Plaza (PLAZA_Y) to each temple slab!
	if absf(z) <= 4.4 and x >= 24.4 and x <= 26.8:
		var u1r := clampf((x - 24.4) / 2.4, 0.0, 1.0)
		var y1r := lerpf(PLAZA_Y, T1_Y, u1r)
		if cur_y >= y1r - 1.4:
			best = maxf(best, y1r)
	if absf(x) <= 4.8 and z >= 24.4 and z <= 29.4:
		var u2r := clampf((z - 24.4) / 5.0, 0.0, 1.0)
		var y2r := lerpf(PLAZA_Y, T2_Y, u2r)
		if cur_y >= y2r - 1.4:
			best = maxf(best, y2r)
	if absf(z) <= 4.4 and x >= -28.8 and x <= -24.4:
		var u3r := clampf((-24.4 - x) / 4.4, 0.0, 1.0)
		var y3r := lerpf(PLAZA_Y, T3_Y, u3r)
		if cur_y >= y3r - 1.4:
			best = maxf(best, y3r)
	if absf(x) <= 4.8 and z >= -30.8 and z <= -24.4:
		var u4r := clampf((-24.4 - z) / 6.4, 0.0, 1.0)
		var y4r := lerpf(PLAZA_Y, T4_Y, u4r)
		if cur_y >= y4r - 1.4:
			best = maxf(best, y4r)

	# 3. Temple 4 upper sandstone deck + east pressure-plate landing + wide walkable ramp!
	if x >= -7.4 and x <= 11.4 and z >= -58.2 and z <= -50.7:
		if cur_y >= T4_UPPER_Y - 1.9:
			best = maxf(best, T4_UPPER_Y)
	if x >= 5.3 and x <= 11.4 and z >= -51.0 and z <= -41.8:
		if cur_y >= T4_UPPER_Y - 1.9:
			best = maxf(best, T4_UPPER_Y)
	if x >= 5.9 and x <= 11.1 and z >= -42.6 and z <= -31.8:
		var ru := clampf((-32.0 - z) / 10.5, 0.0, 1.0)
		var ry := lerpf(T4_Y, T4_UPPER_Y, ru)
		if cur_y >= ry - 1.4:
			best = maxf(best, ry)
	return best


func _get_ceiling_y(p: Vector3) -> float:
	# Prevent jumping head through Temple 4 2F sandstone deck from underneath!
	var under_2f := (p.x >= -7.4 and p.x <= 11.4 and p.z >= -58.2 and p.z <= -50.7) or (p.x >= 5.3 and p.x <= 11.4 and p.z >= -51.0 and p.z <= -41.8)
	if under_2f and p.y < T4_UPPER_Y - 1.4:
		return T4_UPPER_Y - 2.18
	return 999.0


func _sample_terrain_mesh(x: float, z: float) -> Dictionary:
	# Exact barycentric lookup matching _build_desert_terrain() triangle diagonal split!
	if _terrain_heights.is_empty():
		return {"y": terrain_y(x, z), "normal": Vector3.UP}
	var step := (TERRAIN_SPAN * 2.0) / float(TERRAIN_SEGS)
	var stride := TERRAIN_SEGS + 1
	var fx := clampf((x + TERRAIN_SPAN) / step, 0.0, float(TERRAIN_SEGS) - 0.0001)
	var fz := clampf((z + TERRAIN_SPAN) / step, 0.0, float(TERRAIN_SEGS) - 0.0001)
	var ix := int(floorf(fx))
	var iz := int(floorf(fz))
	var u := fx - float(ix)
	var v := fz - float(iz)
	var h00 := _terrain_heights[iz * stride + ix]
	var h10 := _terrain_heights[iz * stride + ix + 1]
	var h01 := _terrain_heights[(iz + 1) * stride + ix]
	var h11 := _terrain_heights[(iz + 1) * stride + ix + 1]
	var x0 := -TERRAIN_SPAN + float(ix) * step
	var z0 := -TERRAIN_SPAN + float(iz) * step
	var v00 := Vector3(x0, h00, z0)
	var h: float
	var nrm: Vector3
	if u >= v:
		# Matches Triangle 1: (v00, v10, v11)
		h = h00 + u * (h10 - h00) + v * (h11 - h10)
		var v10 := Vector3(x0 + step, h10, z0)
		var v11 := Vector3(x0 + step, h11, z0 + step)
		nrm = (v11 - v00).cross(v10 - v00).normalized()
	else:
		# Matches Triangle 2: (v00, v11, v01)
		h = h00 + v * (h01 - h00) + u * (h11 - h01)
		var v11 := Vector3(x0 + step, h11, z0 + step)
		var v01 := Vector3(x0, h01, z0 + step)
		nrm = (v01 - v00).cross(v11 - v00).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	return {"y": h, "normal": nrm}


func _water_surface_at(x: float, z: float) -> float:
	if not _oasis_revived and _oasis_water == null:
		return -999.0
	var r := sqrt(x * x + z * z)
	# Central oasis lagoon (excludes dry center Solar Tower island!)
	if _oasis_water != null and _oasis_water.position.y > -1.55 and r <= OASIS_RIM_R + 0.25 and r >= OASIS_ISLAND_R - 0.15:
		return _oasis_water.position.y
	for i in range(EXTRA_LAKES.size()):
		if i >= _extra_lake_meshes.size():
			break
		var lm := _extra_lake_meshes[i]["node"] as MeshInstance3D
		if not lm.visible:
			continue
		var lk: Dictionary = EXTRA_LAKES[i]
		if _lake_norm_dist(lk, x, z) <= 1.12:
			return lm.position.y
	return -999.0


func _get_ground_y(p: Vector3) -> float:
	var ty := float(_sample_terrain_mesh(p.x, p.z)["y"])
	var dy := deck_surface_y(p.x, p.z, p.y)
	return maxf(ty, dy)


func _get_foot_support_y(p: Vector3) -> float:
	var gy := _get_ground_y(p)
	var wy := _water_surface_at(p.x, p.z)
	if wy > gy + 0.04:
		# Shallow wading lets boots step onto submerged sand; deep water keeps player floating waist-deep!
		var depth := wy - gy
		if depth > 0.78:
			return wy - 0.78 + sin(Time.get_ticks_msec() * 0.0028 + p.x * 0.4) * 0.04
	return gy


func _get_board_support_y(p: Vector3) -> float:
	var gy := _get_ground_y(p)
	var wy := _water_surface_at(p.x, p.z)
	if wy > gy + 0.02:
		# Electric hover-sandboard turns into a buoyant hydrofoil skimming smoothly on the water surface!
		return wy + 0.04 + sin(Time.get_ticks_msec() * 0.0062 + p.x * 0.5) * 0.028
	return gy


func _get_surface_kind(p: Vector3) -> String:
	var gy := _get_ground_y(p)
	var wy := _water_surface_at(p.x, p.z)
	if wy > gy + 0.04:
		return "water"
	var r := Vector2(p.x, p.z).length()
	if r < PLAZA_OUTER_R - 1.5:
		return "stone"
	if _pad_blend(p.x, p.z, T1_CENTER.x, T1_CENTER.y, 13.0, 12.0, 0.5) > 0.5:
		return "stone"
	if _pad_blend(p.x, p.z, T2_CENTER.x, 42.8, 14.0, 14.0, 0.5) > 0.5:
		return "stone"
	if _pad_blend(p.x, p.z, T3_CENTER.x, T3_CENTER.y, 15.0, 14.0, 0.5) > 0.5:
		return "stone"
	if _pad_blend(p.x, p.z, T4_CENTER.x, T4_CENTER.y, 16.0, 14.0, 0.5) > 0.5:
		return "stone"
	return "sand"


func _resolve_xz(pos: Vector3, radius: float) -> Vector3:
	var p := pos
	p.x = clampf(p.x, -PLAY_LIMIT, PLAY_LIMIT)
	p.z = clampf(p.z, -PLAY_LIMIT, PLAY_LIMIT)
	# Keep player from sinking into deep revived lagoon center accidentally (gentle rim curb at tower island)
	for bl in _solid_boxes:
		if p.y > bl.end.y - 0.15 or p.y + 1.6 < bl.position.y:
			continue
		var cx := clampf(p.x, bl.position.x, bl.end.x)
		var cz := clampf(p.z, bl.position.z, bl.end.z)
		var dx := p.x - cx
		var dz := p.z - cz
		var d2 := dx * dx + dz * dz
		if d2 < radius * radius:
			var d := sqrt(d2)
			if d > 0.0001:
				var push := (radius - d) / d
				p.x += dx * push
				p.z += dz * push
			else:
				p.z = bl.end.z + radius
	for cy in _solid_cyls:
		var min_y := float(cy.get("min_y", -99.0))
		if p.y > float(cy["max_y"]) or p.y + 1.65 < min_y:
			continue
		var dx := p.x - float(cy["x"])
		var dz := p.z - float(cy["z"])
		var min_r := float(cy["r"]) + radius
		var d2 := dx * dx + dz * dz
		if d2 < min_r * min_r:
			var d := sqrt(maxf(d2, 0.0001))
			p.x = float(cy["x"]) + dx / d * min_r
			p.z = float(cy["z"]) + dz / d * min_r

	# Prevent walking/sliding sideways into the solid underside of Temple 4's ramp!
	if p.z >= -42.5 - radius and p.z <= -32.2 and p.x >= 5.9 - radius and p.x <= 11.1 + radius:
		var ru := clampf((-32.0 - p.z) / 10.5, 0.0, 1.0)
		var ramp_y := lerpf(T4_Y, T4_UPPER_Y, ru)
		if p.y < ramp_y - 0.85:
			if absf(p.x - 5.9) < absf(p.x - 11.1):
				p.x = 5.9 - radius
			else:
				p.x = 11.1 + radius

	# Dynamic solid collision for all revived oasis trees (only active once sprouted!)
	if _oasis_revived:
		for tcy in _revived_tree_cyls:
			if p.y > float(tcy["max_y"]) or p.y + 1.65 < float(tcy["min_y"]):
				continue
			var tdx := p.x - float(tcy["x"])
			var tdz := p.z - float(tcy["z"])
			var tmin_r := float(tcy["r"]) + radius
			var td2 := tdx * tdx + tdz * tdz
			if td2 < tmin_r * tmin_r:
				var td := sqrt(maxf(td2, 0.0001))
				p.x = float(tcy["x"]) + tdx / td * tmin_r
				p.z = float(tcy["z"]) + tdz / td * tmin_r

	# Dynamic solid collision for all active non-carried Optic Pedestals (mirrors/splitters/filters/mixers)!
	if _optics != null:
		for id in _optics.node_order:
			var nd: Dictionary = _optics.nodes[id]
			if bool(nd["carried"]):
				continue
			var np: Vector3 = nd["pos"]
			var nh := float(nd["hub_h"]) + 0.85
			if p.y > np.y + nh or p.y + 1.65 < np.y - 0.35:
				continue
			var dx := p.x - np.x
			var dz := p.z - np.z
			var min_r := 0.72 + radius
			var d2 := dx * dx + dz * dz
			if d2 < min_r * min_r:
				var d := sqrt(maxf(d2, 0.0001))
				p.x = np.x + dx / d * min_r
				p.z = np.z + dz / d * min_r
	return p


# ---------- Environment, Sky & Lighting Presets ----------

func _setup_env_and_sky() -> void:
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_curve = 0.14
	_sky_mat.ground_curve = 0.12
	_sky_mat.sun_angle_max = 18.0
	_sky_mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = _sky_mat

	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.glow_enabled = true
	_env.glow_intensity = 0.56
	_env.glow_bloom = 0.22
	_env.glow_hdr_threshold = 0.92
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.22
	_env.ssao_enabled = true
	_env.ssao_radius = 1.4
	_env.ssao_intensity = 1.25
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR

	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 190.0
	_sun.directional_shadow_blend_splits = true
	add_child(_sun)

	# Star dome + sweeping desert Aurora ribbons for Starry Oasis preset & climax!
	_build_sky_aurora_and_stars()


func _build_sky_aurora_and_stars() -> void:
	_star_mat = StandardMaterial3D.new()
	_star_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.0)
	_star_mat.emission_enabled = true
	_star_mat.emission = Color(0.84, 0.94, 1.0)
	_star_mat.emission_energy_multiplier = 2.4
	_star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var star_root := Node3D.new()
	add_child(star_root)
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 1.1
	sm.radial_segments = 6
	sm.rings = 4
	var rng_s := RandomNumberGenerator.new()
	rng_s.seed = 202612
	for _i in range(180):
		var theta := rng_s.randf() * TAU
		var phi := rng_s.randf_range(0.18, 1.38)
		var rad := 260.0
		var st := MeshInstance3D.new()
		st.mesh = sm
		st.material_override = _star_mat
		st.position = Vector3(cos(theta) * cos(phi) * rad, sin(phi) * rad, sin(theta) * cos(phi) * rad)
		st.scale = Vector3.ONE * rng_s.randf_range(0.55, 1.65)
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star_root.add_child(st)

	# Curved Aurora ribbons overhead
	var a_colors: Array[Color] = [Color(0.16, 0.96, 0.78), Color(0.52, 0.42, 1.00)]
	for ai in range(2):
		var amat := StandardMaterial3D.new()
		amat.albedo_color = Color(a_colors[ai].r, a_colors[ai].g, a_colors[ai].b, 0.0)
		amat.emission_enabled = true
		amat.emission = a_colors[ai]
		amat.emission_energy_multiplier = 2.0
		amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		amat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		amat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_aurora_mats.append(amat)

		var st_tool := SurfaceTool.new()
		st_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var segs := 36
		var z_off := -120.0 + float(ai) * 42.0
		for si in range(segs):
			var u0 := float(si) / float(segs)
			var u1 := float(si + 1) / float(segs)
			var x0 := lerpf(-160.0, 160.0, u0)
			var x1 := lerpf(-160.0, 160.0, u1)
			var z0 := z_off + sin(u0 * TAU * 1.4 + float(ai)) * 28.0
			var z1 := z_off + sin(u1 * TAU * 1.4 + float(ai)) * 28.0
			var y0 := 76.0 + cos(u0 * PI * 2.0) * 14.0
			var y1 := 76.0 + cos(u1 * PI * 2.0) * 14.0
			var h_band := 26.0
			var v00 := Vector3(x0, y0, z0)
			var v10 := Vector3(x1, y1, z1)
			var v01 := Vector3(x0, y0 + h_band, z0 + 6.0)
			var v11 := Vector3(x1, y1 + h_band, z1 + 6.0)
			st_tool.set_uv(Vector2(u0, 0.0)); st_tool.add_vertex(v00)
			st_tool.set_uv(Vector2(u1, 0.0)); st_tool.add_vertex(v10)
			st_tool.set_uv(Vector2(u1, 1.0)); st_tool.add_vertex(v11)
			st_tool.set_uv(Vector2(u0, 0.0)); st_tool.add_vertex(v00)
			st_tool.set_uv(Vector2(u1, 1.0)); st_tool.add_vertex(v11)
			st_tool.set_uv(Vector2(u0, 1.0)); st_tool.add_vertex(v01)
		var ami := MeshInstance3D.new()
		ami.mesh = st_tool.commit()
		ami.material_override = amat
		ami.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ami)


func _apply_preset(idx: int) -> void:
	_preset_idx = posmod(idx, PRESETS.size())
	var p: Dictionary = PRESETS[_preset_idx]
	_sky_mat.sky_top_color = p["sky_top"]
	_sky_mat.sky_horizon_color = p["sky_hor"]
	_sky_mat.ground_horizon_color = p["sky_hor"]
	_sky_mat.ground_bottom_color = p["sky_gnd"]
	_sun.light_color = p["sun_col"]
	_sun.light_energy = float(p["sun_eng"])
	_sun.rotation_degrees = p["sun_rot"]
	_env.ambient_light_color = p["amb_col"]
	_env.ambient_light_energy = float(p["amb_eng"])
	_env.fog_light_color = p["fog_col"]
	_env.fog_density = float(p["fog_den"])
	_env.tonemap_exposure = float(p["exp"])
	if _star_mat != null:
		_star_mat.albedo_color.a = float(p["star_a"])
	for am in _aurora_mats:
		am.albedo_color.a = float(p["aurora_a"]) * 0.24
	if _dust_mat != null:
		_dust_mat.albedo_color = p["dust_col"]
	var be := float(p["brazier_e"])
	for bl in _brazier_lights:
		bl.light_energy = be
	for rm in _rune_mats:
		rm.emission_energy_multiplier = 2.6 if _preset_idx == 2 else 0.9
	_refresh_status()


# ---------- Terrain, Sand Shader & Distant Dunes ----------

func _make_sand_shader_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform float oasis_revive : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float r = length(wp.xz);
	// Crisp desert wind-ripple bands
	float rip = sin(wp.x * 1.65 + wp.z * 0.95 + sin(wp.z * 0.35) * 1.4) * 0.5 + 0.5;
	float micro = sin(wp.x * 7.8 - wp.z * 4.2) * 0.5 + 0.5;
	float macro = sin(wp.x * 0.055 + wp.z * 0.042) * 0.5 + 0.5;
	float patch = sin(wp.x * 0.14 - wp.z * 0.11 + cos(wp.x * 0.07)) * 0.5 + 0.5;

	vec3 warm_gold = vec3(0.86, 0.64, 0.35);
	vec3 amber_shadow = vec3(0.68, 0.44, 0.22);
	vec3 pale_crest = vec3(0.95, 0.78, 0.50);
	vec3 stone_col = vec3(0.76, 0.64, 0.48);
	vec3 cracked_mud = vec3(0.46, 0.34, 0.22);

	vec3 sand = mix(amber_shadow, warm_gold, macro * 0.7 + rip * 0.3);
	sand = mix(sand, pale_crest, smoothstep(0.65, 1.0, rip) * 0.22);

	// Blend cracked dry silt inside oasis pit before water rises!
	float pit_m = 1.0 - smoothstep(10.0, 16.5, r);
	float island_m = 1.0 - smoothstep(4.2, 6.2, r);
	vec3 silt = mix(cracked_mud, stone_col * 0.85, island_m);
	vec3 col = mix(sand, silt, pit_m * (1.0 - island_m) * 0.78);

	// Sandstone subtle tint on central plaza ring
	float plaza_m = smoothstep(15.0, 17.5, r) * (1.0 - smoothstep(24.5, 27.5, r));
	col = mix(col, stone_col, plaza_m * 0.55);

	// Satellite dry lakebed silt tint (before water floods in!)
	float lake_wet = 0.0;
	float d_ne = length(wp.xz - vec2(31.0, -31.0));
	float d_se = length(wp.xz - vec2(31.0, 31.0));
	float d_sw = length(wp.xz - vec2(-31.0, 31.0));
	float d_nw = length(wp.xz - vec2(-31.0, -31.0));
	float d_lk = min(min(d_ne, d_se), min(d_sw, d_nw));
	float lk_bed = 1.0 - smoothstep(6.5, 12.2, d_lk);
	lake_wet = 1.0 - smoothstep(8.2, 16.5, d_lk);
	col = mix(col, cracked_mud * 0.92, lk_bed * 0.68 * (1.0 - oasis_revive));

	// === MAGICAL OASIS REVIVAL WAVE: Desert transforms into lush emerald meadow! ===
	float wave_r = oasis_revive * 140.0;
	float rev_m = clamp((wave_r - r + 14.0) / 26.0, 0.0, 1.0) * smoothstep(0.0, 0.14, oasis_revive);
	float valley_m = 1.0 - smoothstep(74.0, 118.0, r);
	vec3 moss_deep = vec3(0.09, 0.34, 0.14);
	vec3 grass_mid = vec3(0.18, 0.54, 0.22);
	vec3 grass_sun = vec3(0.36, 0.68, 0.26);
	vec3 wet_shore = vec3(0.08, 0.38, 0.28);
	vec3 meadow = mix(moss_deep, grass_mid, macro * 0.55 + patch * 0.45);
	meadow = mix(meadow, grass_sun, smoothstep(0.45, 0.95, micro * 0.3 + patch * 0.7) * 0.55);
	meadow = mix(meadow, wet_shore, max(lake_wet, 1.0 - smoothstep(14.0, 21.0, r)) * 0.55);
	// Keep stone plaza rim & far mountain crests softly sunlit sandy-stone for contrast
	float grass_cov = rev_m * valley_m * (1.0 - plaza_m * 0.78) * (1.0 - island_m * 0.85);
	// Glowing turquoise-gold revival ripple leading edge!
	float edge_glow = exp(-pow((r - wave_r) / 6.5, 2.0)) * step(0.01, oasis_revive) * (1.0 - smoothstep(0.86, 1.0, oasis_revive));
	col = mix(col, meadow, clamp(grass_cov * 0.94, 0.0, 1.0));
	col = mix(col, vec3(0.28, 0.94, 0.78), edge_glow * 0.42);

	ALBEDO = col;
	// Subtle crystalline sand grain glints fade into dewy lush grass sheen on revival!
	float sparkle = pow(max(0.0, sin(wp.x * 23.0 + wp.z * 17.0) * sin(wp.x * 13.0 - wp.z * 29.0)), 14.0);
	float dew = clamp(grass_cov * 0.22 + lake_wet * oasis_revive * 0.28, 0.0, 0.45);
	ROUGHNESS = clamp(0.84 - sparkle * 0.45 * (1.0 - grass_cov) - rip * 0.08 - dew, 0.25, 0.94);
	METALLIC = sparkle * 0.16 * (1.0 - grass_cov);
	SPECULAR = 0.42 + micro * 0.08 + grass_cov * 0.12;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("oasis_revive", 0.0)
	_sand_mat = m
	return m


func _build_desert_terrain() -> void:
	# High-res continuous playable basin + outer mountain dunes (196x196 quads) with cached heights
	# so EVERY footstep, sandboard hover point & fading trail matches rendered triangles to 0.000m!
	var stride := TERRAIN_SEGS + 1
	_terrain_heights.resize(stride * stride)
	var step := (TERRAIN_SPAN * 2.0) / float(TERRAIN_SEGS)
	for iz in range(stride):
		var z := -TERRAIN_SPAN + float(iz) * step
		for ix in range(stride):
			var x := -TERRAIN_SPAN + float(ix) * step
			_terrain_heights[iz * stride + ix] = terrain_y(x, z)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(TERRAIN_SEGS):
		var z0 := -TERRAIN_SPAN + float(iz) * step
		var z1 := z0 + step
		for ix in range(TERRAIN_SEGS):
			var x0 := -TERRAIN_SPAN + float(ix) * step
			var x1 := x0 + step
			var v00 := Vector3(x0, _terrain_heights[iz * stride + ix], z0)
			var v10 := Vector3(x1, _terrain_heights[iz * stride + ix + 1], z0)
			var v01 := Vector3(x0, _terrain_heights[(iz + 1) * stride + ix], z1)
			var v11 := Vector3(x1, _terrain_heights[(iz + 1) * stride + ix + 1], z1)
			st.set_uv(Vector2(float(ix) / float(TERRAIN_SEGS), float(iz) / float(TERRAIN_SEGS)))
			st.add_vertex(v00)
			st.add_vertex(v10)
			st.add_vertex(v11)
			st.add_vertex(v00)
			st.add_vertex(v11)
			st.add_vertex(v01)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "DesertTerrain"
	mi.mesh = st.commit()
	mi.material_override = _make_sand_shader_mat()
	add_child(mi)


func _build_distant_dunes_and_ruins() -> void:
	# Distant sculpted monolith arches & giant weathered obelisk silhouettes (horizon framing!)
	var rock_m := _std_mat(Color(0.68, 0.50, 0.34), 0.90)
	var gold_m := _std_mat(Color(0.86, 0.68, 0.32), 0.28, 0.85)
	for i in range(10):
		var ang := float(i) * TAU / 10.0 + 0.32
		var dist := 96.0 + float(i % 3) * 14.0
		var rx := cos(ang) * dist
		var rz := sin(ang) * dist
		var ry := float(_sample_terrain_mesh(rx, rz)["y"]) - 5.5
		var h := 16.0 + float(i % 4) * 5.5
		_cyl(self, 0.9, 3.4, h, Vector3(rx, ry + h * 0.5, rz), rock_m, 4, Vector3(0.0, rad_to_deg(ang), 0.0))
		if i % 2 == 0:
			_cyl(self, 0.2, 1.0, 2.4, Vector3(rx, ry + h + 1.0, rz), gold_m, 4, Vector3(0.0, rad_to_deg(ang), 0.0))


# ---------- Central Oasis Bowl, Palm Grove & Sundial Solar Tower ----------

func _build_central_oasis_and_tower() -> void:
	var stone_m := _std_mat(Color(0.82, 0.70, 0.50), 0.80)
	var trim_m := _std_mat(Color(0.46, 0.36, 0.26), 0.72)
	var gold_m := _std_mat(Color(0.94, 0.76, 0.34), 0.22, 0.90)
	var bronze_m := _std_mat(Color(0.68, 0.50, 0.24), 0.30, 0.86)

	# Sandstone inlaid plaza curb ring around the oasis rim (slightly offset to avoid z-fighting!)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = OASIS_RIM_R - 0.5
	tm.outer_radius = OASIS_RIM_R + 1.4
	tm.rings = 48
	rim.mesh = tm
	rim.material_override = stone_m
	rim.position = Vector3(0.0, PLAZA_Y + 0.06, 0.0)
	rim.scale = Vector3(1.0, 0.28, 1.0)
	add_child(rim)

	# Walkway stone causeway solidly anchored down into the oasis basin (zero floating!)
	_box(self, Vector3(4.2, 3.96, 13.0), Vector3(0.0, ISLAND_Y + 0.16 - 1.98, 11.4), stone_m)
	# Island octagonal pedestal slab anchored deep into pit floor
	_cyl(self, OASIS_ISLAND_R - 0.1, OASIS_ISLAND_R + 0.8, 3.8, Vector3(0.0, ISLAND_Y - 1.82, 0.0), trim_m, 16)
	_cyl(self, OASIS_ISLAND_R - 0.2, OASIS_ISLAND_R - 0.1, 0.18, Vector3(0.0, ISLAND_Y + 0.07, 0.0), stone_m, 16)

	# Monumental Sundial Solar Tower!
	var tower := Node3D.new()
	tower.name = "SundialSolarTower"
	add_child(tower)
	_cyl(tower, 2.35, 3.30, 12.2, Vector3(0.0, ISLAND_Y + 6.1, 0.0), stone_m, 8)
	_solid_cyls.append({"x": 0.0, "z": 0.0, "r": 2.95, "max_y": 16.0})
	# Stepped gilded sun rings around tower shaft
	for ry in [5.5, 9.6, 12.4]:
		var sr := MeshInstance3D.new()
		var stm := TorusMesh.new()
		stm.inner_radius = 2.45 if ry < 10.0 else 2.8
		stm.outer_radius = 2.82 if ry < 10.0 else 3.25
		stm.rings = 32
		sr.mesh = stm
		sr.material_override = gold_m
		sr.position = Vector3(0.0, ISLAND_Y + ry, 0.0)
		sr.scale = Vector3(1.0, 0.28, 1.0)
		tower.add_child(sr)
	# Great tilted Sundial Armillary Rings at the crown!
	for rdeg in [Vector3(24.0, 0.0, 0.0), Vector3(-18.0, 90.0, 28.0)]:
		var ar := MeshInstance3D.new()
		var atm := TorusMesh.new()
		atm.inner_radius = 4.1
		atm.outer_radius = 4.45
		atm.rings = 40
		ar.mesh = atm
		ar.material_override = gold_m
		ar.position = Vector3(0.0, ISLAND_Y + 14.8, 0.0)
		ar.rotation_degrees = rdeg
		tower.add_child(ar)
	# Towering Sun Needle Apex
	_cyl(tower, 0.16, 1.2, 6.2, Vector3(0.0, ISLAND_Y + 15.6, 0.0), bronze_m, 6)
	# Luminous rune strips on the 4 cardinal sides showing Temple 1-4 activation!
	var card_dirs := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
	for ti in range(4):
		var rm := _std_mat(Color(0.38, 0.30, 0.22), 0.28, 0.20, Color(1.0, 0.80, 0.28), 0.12)
		_tower_seal_mats.append(rm)
		var cd: Vector3 = card_dirs[ti]
		var strip := _box(tower, Vector3(0.45, 7.6, 0.26), cd * 2.75 + Vector3(0.0, ISLAND_Y + 6.4, 0.0), rm, Vector3(0.0, rad_to_deg(atan2(cd.x, cd.z)), 0.0))
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Glowing Monumental Sky Pillar rising cleanly from the Armillary Crown Apex!
	_sky_pillar = Node3D.new()
	_sky_pillar.visible = false
	add_child(_sky_pillar)
	var sp_core := _cyl(_sky_pillar, 0.65, 1.05, 140.0, Vector3(0.0, ISLAND_Y + 84.8, 0.0), _add_beam_mat(Color(0.88, 0.42, 1.0), 1.0, 4.0), 16, Vector3.ZERO, false)
	var sp_halo := _cyl(_sky_pillar, 2.0, 2.5, 140.0, Vector3(0.0, ISLAND_Y + 84.8, 0.0), _add_beam_mat(Color(0.24, 0.96, 0.90), 0.24, 1.9), 18, Vector3.ZERO, false)
	var sp_orb := MeshInstance3D.new()
	var sp_sm := SphereMesh.new(); sp_sm.radius = 2.1; sp_sm.height = 4.2; sp_sm.radial_segments = 16
	sp_orb.mesh = sp_sm; sp_orb.material_override = _add_beam_mat(Color(1.0, 0.92, 0.72), 0.78, 3.2)
	sp_orb.position = Vector3(0.0, ISLAND_Y + 14.8, 0.0); sp_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky_pillar.add_child(sp_orb)
	sp_core.name = "Core"; sp_halo.name = "Halo"

	# Crystal-clear organic Oasis Water Sheet (starts hidden below dry silt floor, rises smoothly to y=0.78 on Climax!)
	_oasis_water_mat = _make_organic_water_mat(Vector2.ZERO, OASIS_RIM_R + 0.4, false)
	_oasis_water = MeshInstance3D.new()
	_oasis_water.mesh = _build_subdivided_disc_mesh(OASIS_RIM_R + 0.4, 56, 10)
	_oasis_water.material_override = _oasis_water_mat
	_oasis_water.position = Vector3(0.0, OASIS_WATER_HIDDEN_Y, 0.0)
	_oasis_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_oasis_water)

	# 14 Date Palms around Oasis Rim (dry brown-amber -> lush emerald green on Revival!)
	var brazier_pts := [Vector2(-9.5, 15.8), Vector2(9.5, 15.8), Vector2(-13.5, -13.5), Vector2(13.5, -13.5)]
	var trunk_m := _std_mat(Color(0.46, 0.32, 0.20), 0.88)
	for pi in range(14):
		var a := float(pi) * TAU / 14.0 + 0.14
		# Keep South Tower causeway & Temple 5 mirror lanes clear!
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.48:
			continue
		var pr := OASIS_RIM_R + 1.9 + float(pi % 2) * 1.4
		var px := cos(a) * pr
		var pz := sin(a) * pr
		# Keep plaza braziers completely clear of palm trunks!
		var hit_brazier := false
		for bp2 in brazier_pts:
			if Vector2(px, pz).distance_to(bp2) < 2.2:
				hit_brazier = true
				break
		if hit_brazier:
			continue
		var py := float(_sample_terrain_mesh(px, pz)["y"]) - 0.12
		var ph := 4.8 + float(pi % 3) * 1.1
		var pnode := Node3D.new()
		pnode.position = Vector3(px, py, pz)
		pnode.rotation_degrees = Vector3(0.0, rad_to_deg(-a), _rng.randf_range(-6.0, 6.0))
		add_child(pnode)
		_cyl(pnode, 0.18, 0.34, ph, Vector3(0.0, ph * 0.5, 0.0), trunk_m, 7)
		_solid_cyls.append({"x": px, "z": pz, "r": 0.36, "min_y": py - 0.5, "max_y": py + ph})
		var crown := Node3D.new()
		crown.position = Vector3(0.0, ph, 0.0)
		pnode.add_child(crown)
		var fm := _std_mat(Color(0.56, 0.40, 0.20), 0.78) # Starts dry!
		_palm_frond_mats.append(fm)
		_palm_crowns.append(crown)
		# Coconut cluster at crown heart
		var nut_m := _std_mat(Color(0.38, 0.24, 0.12), 0.76)
		for ni in range(3):
			var na := float(ni) * TAU / 3.0
			var nut := MeshInstance3D.new()
			var nsm := SphereMesh.new(); nsm.radius = 0.16; nsm.height = 0.28; nsm.radial_segments = 8
			nut.mesh = nsm; nut.material_override = nut_m; nut.position = Vector3(cos(na) * 0.22, -0.18, sin(na) * 0.22)
			crown.add_child(nut)
		# Two lush arched tiers of tapered palm fronds!
		for fi in range(8):
			var fa := float(fi) * TAU / 8.0
			var f_arm := Node3D.new()
			f_arm.rotation_degrees = Vector3(0.0, rad_to_deg(fa), 0.0)
			crown.add_child(f_arm)
			# Upper arching frond segment + drooping tapered tip
			_box(f_arm, Vector3(0.46, 0.05, 1.65), Vector3(0.0, 0.14, 0.82), fm, Vector3(-12.0, 0.0, 0.0))
			_box(f_arm, Vector3(0.32, 0.04, 1.55), Vector3(0.0, -0.22, 2.15), fm, Vector3(30.0, 0.0, 0.0))
		for fi2 in range(5):
			var fa2 := float(fi2) * TAU / 5.0 + 0.35
			var f_arm2 := Node3D.new()
			f_arm2.rotation_degrees = Vector3(0.0, rad_to_deg(fa2), 0.0)
			crown.add_child(f_arm2)
			_box(f_arm2, Vector3(0.34, 0.04, 1.25), Vector3(0.0, 0.44, 0.56), fm, Vector3(-34.0, 0.0, 0.0))

	# 18 Glowing Oasis Lotus Flowers (hidden until water rises!)
	var petal_m := _std_mat(Color(1.0, 0.58, 0.78), 0.30, 0.0, Color(1.0, 0.48, 0.72), 1.4)
	var core_m := _std_mat(Color(1.0, 0.92, 0.42), 0.20, 0.0, Color(1.0, 0.86, 0.30), 2.2)
	var pad_m := _std_mat(Color(0.14, 0.58, 0.34), 0.52)
	for li in range(18):
		var la := float(li) * TAU / 18.0 + 0.08
		var lr := 7.6 + float(li % 3) * 2.4
		var lnode := Node3D.new()
		lnode.position = Vector3(cos(la) * lr, OASIS_WATER_FULL_Y, sin(la) * lr)
		lnode.scale = Vector3.ONE * 0.001
		lnode.visible = false
		add_child(lnode)
		_cyl(lnode, 0.55, 0.55, 0.05, Vector3.ZERO, pad_m, 12, Vector3.ZERO, false)
		for pti in range(6):
			var pa := float(pti) * TAU / 6.0
			_box(lnode, Vector3(0.18, 0.08, 0.38), Vector3(sin(pa) * 0.22, 0.08, cos(pa) * 0.22), petal_m, Vector3(-28.0, rad_to_deg(pa), 0.0), false)
		var lc := MeshInstance3D.new()
		var lsm := SphereMesh.new(); lsm.radius = 0.14; lsm.height = 0.24
		lc.mesh = lsm; lc.material_override = core_m; lc.position = Vector3(0.0, 0.16, 0.0)
		lc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lnode.add_child(lc)
		_lotus_nodes.append(lnode)

	# 4 Flaming Warm Braziers around Central Plaza
	for bp in [Vector3(-9.5, PLAZA_Y, 15.8), Vector3(9.5, PLAZA_Y, 15.8), Vector3(-13.5, PLAZA_Y, -13.5), Vector3(13.5, PLAZA_Y, -13.5)]:
		_build_brazier(bp)


func _build_brazier(pos: Vector3) -> void:
	var bronze_m := _std_mat(Color(0.56, 0.40, 0.20), 0.36, 0.80)
	var flame_m := _std_mat(Color(1.0, 0.72, 0.26), 0.20, 0.0, Color(1.0, 0.56, 0.14), 3.4)
	_cyl(self, 0.42, 0.58, 0.92, pos + Vector3(0.0, 0.46, 0.0), bronze_m, 8)
	_cyl(self, 0.62, 0.34, 0.30, pos + Vector3(0.0, 1.02, 0.0), bronze_m, 8)
	var f := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.04; cm.bottom_radius = 0.32; cm.height = 0.78; cm.radial_segments = 8
	f.mesh = cm; f.material_override = flame_m; f.position = pos + Vector3(0.0, 1.48, 0.0)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	var ol := OmniLight3D.new()
	ol.position = pos + Vector3(0.0, 1.85, 0.0)
	ol.light_color = Color(1.0, 0.68, 0.30)
	ol.light_energy = 1.6
	ol.omni_range = 13.0
	add_child(ol)
	_brazier_lights.append(ol)
	_solid_cyls.append({"x": pos.x, "z": pos.z, "r": 0.62, "min_y": pos.y - 0.5, "max_y": pos.y + 2.2})


# ---------- 4 Outer Temple Architecture & 100m Grand Beams ----------

func _build_temple_structures() -> void:
	var stone_m := _std_mat(Color(0.84, 0.70, 0.50), 0.80)
	var trim_m := _std_mat(Color(0.48, 0.36, 0.24), 0.72)
	var gold_m := _std_mat(Color(0.94, 0.76, 0.34), 0.22, 0.88)
	var rune_m := _std_mat(Color(0.24, 0.92, 0.94), 0.22, 0.1, Color(0.20, 0.88, 0.94), 0.9)
	_rune_mats.append(rune_m)

	# Deep-skirted sandstone terrace slabs: top sits EXACTLY at T_Y, sand pad sits -0.24m below!
	# T2 extends north to z=29.2 so t2_rec_l / t2_rec_r (z=31.0) sit 1.8m solidly inside the stone slab!
	_box(self, Vector3(22.8, 3.2, 22.8), Vector3(T1_CENTER.x, T1_Y - 1.60, T1_CENTER.y), stone_m)
	_box(self, Vector3(26.8, 3.2, 27.2), Vector3(T2_CENTER.x, T2_Y - 1.60, 42.8), stone_m)
	_box(self, Vector3(26.8, 3.2, 25.8), Vector3(T3_CENTER.x, T3_Y - 1.60, T3_CENTER.y), stone_m)
	_box(self, Vector3(28.8, 3.2, 26.8), Vector3(T4_CENTER.x, T4_Y - 1.60, T4_CENTER.y), stone_m)

	# 4 Wide sandstone approach ramps linking Central Plaza (PLAZA_Y) smoothly onto each temple slab!
	_build_approach_ramp(Vector3(24.4, PLAZA_Y, 0.0), Vector3(26.8, T1_Y, 0.0), 8.8, stone_m, trim_m)
	_build_approach_ramp(Vector3(0.0, PLAZA_Y, 24.4), Vector3(0.0, T2_Y, 29.4), 9.6, stone_m, trim_m)
	_build_approach_ramp(Vector3(-24.4, PLAZA_Y, 0.0), Vector3(-28.8, T3_Y, 0.0), 8.8, stone_m, trim_m)
	_build_approach_ramp(Vector3(0.0, PLAZA_Y, -24.4), Vector3(0.0, T4_Y, -30.8), 9.6, stone_m, trim_m)

	# Temple 1 Architectural Blockers & Gateway Columns
	_add_temple_blocker(Vector3(39.0, T1_Y + 2.4, -2.0), Vector3(2.6, 4.8, 7.6), trim_m, 1)
	for gz in [-9.2, 9.2]:
		_build_column(Vector3(27.5, T1_Y, gz), 6.2, stone_m, gold_m)
	_build_brazier(Vector3(27.8, T1_Y, -5.2))
	_build_brazier(Vector3(27.8, T1_Y, 5.2))
	_build_temple_spire(1, Vector3(48.1, T1_Y, -8.0), Color(1.0, 0.88, 0.42))

	# Temple 2 Twin Obelisk Blockers & Colonnade
	_add_temple_blocker(Vector3(-4.5, T2_Y + 2.2, 35.5), Vector3(1.8, 4.4, 1.8), trim_m, 2)
	_add_temple_blocker(Vector3(4.5, T2_Y + 2.2, 35.5), Vector3(1.8, 4.4, 1.8), trim_m, 2)
	for gx in [-12.0, 12.0]:
		_build_column(Vector3(gx, T2_Y, 49.5), 6.8, stone_m, gold_m)
		_build_column(Vector3(gx, T2_Y, 33.0), 6.4, stone_m, gold_m)
	_build_brazier(Vector3(-4.5, T2_Y, 51.5))
	_build_brazier(Vector3(4.5, T2_Y, 51.5))
	_build_temple_spire(2, Vector3(0.0, T2_Y, 32.0), Color(1.0, 0.84, 0.36))

	# Temple 3 Central Crimson-Sapphire Blocker & Sanctum Pillars
	_add_temple_blocker(Vector3(-42.0, T3_Y + 2.2, 0.0), Vector3(2.6, 4.4, 4.0), trim_m, 3)
	for gz in [-10.5, 10.5]:
		_build_column(Vector3(-52.0, T3_Y, gz), 6.4, stone_m, gold_m)
		_build_column(Vector3(-31.0, T3_Y, gz), 6.4, stone_m, gold_m)
	_build_brazier(Vector3(-30.5, T3_Y, -4.5))
	_build_brazier(Vector3(-30.5, T3_Y, 4.5))
	_build_temple_spire(3, Vector3(-29.7, T3_Y, 0.0), Color(0.86, 0.32, 1.0))

	# Temple 4 Two-Story Sandstone Deck, East Plate Landing & Walkable Ramp!
	# Main 2F deck: x in [-7.2, 11.2], z in [-58.0, -50.9] (recessed south edge so rising blue beam clears lip cleanly!), top y = 10.6
	_box(self, Vector3(18.4, 0.45, 7.1), Vector3(2.0, T4_UPPER_Y - 0.225, -54.45), stone_m)
	_box(self, Vector3(18.8, 0.22, 7.5), Vector3(2.0, T4_UPPER_Y - 0.48, -54.45), trim_m)
	# Support pillars under 2F deck (staying clear of beam line x=-3, z=-44..-52!)
	for px in [-6.5, 2.0, 10.2]:
		_build_column(Vector3(px, T4_Y, -51.7), T4_UPPER_Y - T4_Y - 0.4, stone_m, gold_m)
		_build_column(Vector3(px, T4_Y, -57.2), T4_UPPER_Y - T4_Y - 0.4, stone_m, gold_m)
	# East plate landing deck: x in [5.5, 11.2], z in [-50.9, -42.0]
	_box(self, Vector3(5.7, 0.45, 8.9), Vector3(8.35, T4_UPPER_Y - 0.225, -46.45), stone_m)
	_build_column(Vector3(10.2, T4_Y, -42.8), T4_UPPER_Y - T4_Y - 0.4, stone_m, gold_m)
	_build_column(Vector3(6.2, T4_Y, -42.8), T4_UPPER_Y - T4_Y - 0.4, stone_m, gold_m)
	# Wide smooth walkable sandstone ramp mathematically flush at both ends (zero wedge lip!)
	var r_dz := 10.5
	var r_dy := T4_UPPER_Y - T4_Y
	var r_len := sqrt(r_dz * r_dz + r_dy * r_dy)
	var r_rad := atan2(r_dy, r_dz)
	var r_ang := rad_to_deg(r_rad)
	var half_t := 0.22
	var ramp_mid := Vector3(8.5, (T4_Y + T4_UPPER_Y) * 0.5 - half_t * cos(r_rad), -37.25 - half_t * sin(r_rad))
	_box(self, Vector3(5.0, half_t * 2.0, r_len), ramp_mid, stone_m, Vector3(r_ang, 0.0, 0.0))
	# Stepped masonry support piers strictly BENEATH the sloped ramp underside (zero poke-through & blocks stray beams!)
	_box(self, Vector3(4.6, 3.8, 2.2), Vector3(8.5, T4_Y + 1.9, -41.4), trim_m)
	_box(self, Vector3(4.6, 2.4, 2.4), Vector3(8.5, T4_Y + 1.2, -39.0), trim_m)
	_box(self, Vector3(4.6, 1.2, 2.2), Vector3(8.5, T4_Y + 0.6, -36.6), trim_m)
	_pending_blockers.append({"center": Vector3(8.5, T4_Y + 1.9, -41.4), "size": Vector3(4.6, 3.8, 2.2), "temple_id": 4})
	_pending_blockers.append({"center": Vector3(8.5, T4_Y + 1.2, -39.0), "size": Vector3(4.6, 2.4, 2.4), "temple_id": 4})
	# Decorative ramp curb rails aligned flush with top ramp surface
	for rx in [6.1, 10.9]:
		_box(self, Vector3(0.24, 0.42, r_len), Vector3(rx, (T4_Y + T4_UPPER_Y) * 0.5 + 0.12 * cos(r_rad), -37.25 + 0.12 * sin(r_rad)), trim_m, Vector3(r_ang, 0.0, 0.0))
	# Decorative framing pier (blocks stray diagonal beam, leaves light well totally clear!)
	_add_temple_blocker(Vector3(-6.8, T4_Y + 2.4, -40.8), Vector3(2.2, 4.8, 2.2), trim_m, 4)
	_build_temple_spire(4, Vector3(1.0, T4_UPPER_Y, -57.15), Color(0.18, 0.96, 0.86))

	# Small sandstone rune marker strips + crisp numbered direction plaques pointing to Temples 1-4!
	var card_info := [
		{"dir": Vector3(1, 0, 0), "txt": "① 东 · 启光门厅"},
		{"dir": Vector3(0, 0, 1), "txt": "② 南 · 双影回廊"},
		{"dir": Vector3(-1, 0, 0), "txt": "③ 西 · 绯蓝密室"},
		{"dir": Vector3(0, 0, -1), "txt": "④ 北 · 流沙双层塔"},
	]
	for ci in card_info:
		var dir_v: Vector3 = ci["dir"]
		var mp: Vector3 = dir_v * 22.4 + Vector3(0.0, PLAZA_Y + 0.04, 0.0)
		var ry := rad_to_deg(atan2(dir_v.x, dir_v.z))
		var rs := _box(self, Vector3(0.55, 0.06, 3.6), mp, rune_m, Vector3(0.0, ry, 0.0), false)
		rs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dl := _make_label_3d(String(ci["txt"]), dir_v * 23.4 + Vector3(0.0, PLAZA_Y + 0.95, 0.0), 44, Color(1.0, 0.94, 0.72), 0.0082)
		dl.name = "PlazaDirLabel"
	_build_temple_3d_labels()


func _make_label_3d(txt: String, pos: Vector3, font_px: int, col: Color, pix_size: float) -> Label3D:
	var lb := Label3D.new()
	lb.text = txt
	lb.position = pos
	lb.font_size = font_px
	lb.pixel_size = pix_size
	lb.modulate = col
	lb.outline_size = 12
	lb.outline_modulate = Color(0.10, 0.06, 0.02, 0.94)
	lb.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lb.no_depth_test = false
	lb.shaded = false
	add_child(lb)
	return lb


func _build_temple_3d_labels() -> void:
	# Unmistakable high-visibility temple number banners above all 5 temples!
	_temple_labels_3d[1] = _make_label_3d("第 1 殿 · 启光门厅", Vector3(T1_CENTER.x, T1_Y + 10.0, T1_CENTER.y), 92, Color(1.0, 0.92, 0.62), 0.022)
	_temple_labels_3d[2] = _make_label_3d("第 2 殿 · 双影回廊", Vector3(T2_CENTER.x, T2_Y + 10.6, T2_CENTER.y), 92, Color(1.0, 0.90, 0.58), 0.022)
	_temple_labels_3d[3] = _make_label_3d("第 3 殿 · 绯蓝密室", Vector3(T3_CENTER.x, T3_Y + 10.4, T3_CENTER.y), 92, Color(0.94, 0.76, 1.0), 0.022)
	_temple_labels_3d[4] = _make_label_3d("第 4 殿 · 流沙双层塔", Vector3(T4_CENTER.x, T4_UPPER_Y + 9.6, -50.0), 92, Color(0.58, 0.98, 0.94), 0.022)
	_temple_labels_3d[5] = _make_label_3d("第 5 殿 · 太阳塔 (0/4)", Vector3(0.0, ISLAND_Y + 19.8, 0.0), 84, Color(1.0, 0.88, 0.52), 0.020)


func _build_approach_ramp(a: Vector3, b: Vector3, width: float, stone_m: Material, trim_m: Material) -> void:
	var diff := b - a
	var h_len := sqrt(diff.x * diff.x + diff.z * diff.z)
	var s_len := diff.length()
	var fwd := Vector3(diff.x, 0.0, diff.z) / maxf(h_len, 0.001)
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	var z_axis := diff / maxf(s_len, 0.001)
	var y_axis := z_axis.cross(right).normalized()
	if y_axis.y < 0.0:
		y_axis = -y_axis
	var b_mat := Basis(right, y_axis, z_axis)
	var th := 2.6
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, th, s_len + 0.16)
	slab.mesh = bm
	slab.material_override = stone_m
	slab.position = (a + b) * 0.5 - y_axis * (th * 0.5)
	slab.basis = b_mat
	add_child(slab)
	for sx in [-1.0, 1.0]:
		var curb := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.36, 0.24, s_len + 0.16)
		curb.mesh = cm
		curb.material_override = trim_m
		curb.position = (a + b) * 0.5 + right * (sx * (width * 0.5 - 0.18)) + y_axis * 0.10
		curb.basis = b_mat
		add_child(curb)


func _build_column(base_pos: Vector3, h: float, stone_m: Material, gold_m: Material) -> void:
	_cyl(self, 0.65, 0.80, h, base_pos + Vector3(0.0, h * 0.5, 0.0), stone_m, 10)
	_box(self, Vector3(1.85, 0.34, 1.85), base_pos + Vector3(0.0, 0.17, 0.0), stone_m)
	_box(self, Vector3(1.75, 0.30, 1.75), base_pos + Vector3(0.0, h - 0.15, 0.0), gold_m)
	_solid_cyls.append({"x": base_pos.x, "z": base_pos.z, "r": 0.78, "min_y": base_pos.y - 0.4, "max_y": base_pos.y + h})


func _add_temple_blocker(center: Vector3, size: Vector3, mat: Material, temple_id: int) -> void:
	# Sculpted Nabataean sandstone pylon with stepped base, gilded cornice & carved sun band!
	_box(self, size, center, mat)
	var gold_m := _std_mat(Color(0.92, 0.74, 0.32), 0.26, 0.86)
	var stone_m := _std_mat(Color(0.84, 0.70, 0.50), 0.80)
	_box(self, Vector3(size.x + 0.38, 0.36, size.z + 0.38), Vector3(center.x, center.y - size.y * 0.5 + 0.18, center.z), stone_m)
	_box(self, Vector3(size.x + 0.42, 0.28, size.z + 0.42), Vector3(center.x, center.y + size.y * 0.5 - 0.14, center.z), stone_m)
	_box(self, Vector3(size.x + 0.18, 0.16, size.z + 0.18), Vector3(center.x, center.y + size.y * 0.22, center.z), gold_m)
	# Register collision both for player movement & beam ray-casting!
	var half := size * 0.5
	_solid_boxes.append(AABB(center - half, size))
	_pending_blockers.append({"center": center, "size": size, "temple_id": temple_id})


var _pending_blockers: Array[Dictionary] = []


func _build_temple_spire(temple_id: int, base_pos: Vector3, beam_col: Color) -> void:
	# Towering skyward obelisk beam launcher connecting each temple to the Central Solar Tower!
	var target := Vector3(0.0, ISLAND_Y + 14.8, 0.0)
	var origin := base_pos + Vector3(0.0, 7.6, 0.0)
	var bronze_m := _std_mat(Color(0.68, 0.50, 0.24), 0.28, 0.86)
	_cyl(self, 0.24, 0.78, 7.6, base_pos + Vector3(0.0, 3.8, 0.0), bronze_m, 6)
	_solid_cyls.append({"x": base_pos.x, "z": base_pos.z, "r": 0.78, "min_y": base_pos.y - 0.4, "max_y": base_pos.y + 7.6})

	var gb_root := Node3D.new()
	gb_root.name = "GrandBeam_T%d" % temple_id
	gb_root.visible = false
	add_child(gb_root)

	var v := target - origin
	var dist := v.length()
	var mid := (origin + target) * 0.5
	gb_root.position = mid
	gb_root.basis = Basis.looking_at(v / dist, Vector3.UP)

	var core := _cyl(gb_root, 0.26, 0.26, dist, Vector3.ZERO, _add_beam_mat(beam_col, 1.0, 3.8), 10, Vector3(90.0, 0.0, 0.0), false)
	var halo := _cyl(gb_root, 0.68, 0.68, dist, Vector3.ZERO, _add_beam_mat(beam_col, 0.24, 1.9), 12, Vector3(90.0, 0.0, 0.0), false)
	core.name = "Core"; halo.name = "Halo"
	_grand_beams[temple_id] = gb_root


func _add_beam_mat(col: Color, alpha: float, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha) if alpha < 0.99 else col.lerp(Color.WHITE, 0.45)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


# ---------- Exact 5-Temple Optics Puzzle Configuration ----------

func _build_all_optics_puzzles() -> void:
	for pb in _pending_blockers:
		_optics.add_blocker_box(pb["center"], pb["size"], int(pb["temple_id"]))

	# === Temple 1: 启光门厅 (Tutorial · 2 Bronze Mirrors around stone barrier) ===
	_optics.add_optic_node({"id": "t1_emit", "type": "emitter", "temple_id": 1, "pos": Vector3(28.0, T1_Y, 0.0), "yaw_deg": 90.0, "color": "WHITE"})
	_optics.add_optic_node({"id": "t1_m1", "type": "mirror", "temple_id": 1, "pos": Vector3(33.0, T1_Y, 0.0), "yaw_deg": 135.0, "sol_yaw_deg": 180.0, "rotatable": true, "hint_text": "一殿指引：按 Q/T 或滚轮转动第 1 面青铜镜，把日光引向北方第 2 面镜！"})
	_optics.add_optic_node({"id": "t1_m2", "type": "mirror", "temple_id": 1, "pos": Vector3(33.0, T1_Y, -8.0), "yaw_deg": 135.0, "sol_yaw_deg": 90.0, "rotatable": true, "hint_text": "一殿指引：转动第 2 面青铜镜对准东方日晷晶碑！"})
	_optics.add_optic_node({"id": "t1_rec", "type": "receiver", "temple_id": 1, "pos": Vector3(46.0, T1_Y, -8.0), "need_color": "WHITE"})

	# === Temple 2: 双影回廊 (Crystal Splitter + Dual Altars) ===
	_optics.add_optic_node({"id": "t2_emit", "type": "emitter", "temple_id": 2, "pos": Vector3(0.0, T2_Y, 52.0), "yaw_deg": 180.0, "color": "WHITE"})
	_optics.add_optic_node({"id": "t2_split", "type": "splitter", "temple_id": 2, "pos": Vector3(0.0, T2_Y, 44.0), "out_offsets_deg": [-45.0, 45.0], "yaw_deg": 120.0, "sol_yaw_deg": 180.0, "rotatable": true, "hint_text": "二殿指引：转动中央水晶分光棱镜，将光一分为二射向左右两面铜镜！"})
	_optics.add_optic_node({"id": "t2_m1", "type": "mirror", "temple_id": 2, "pos": Vector3(-8.0, T2_Y, 36.0), "yaw_deg": 240.0, "sol_yaw_deg": 180.0, "rotatable": true, "hint_text": "二殿指引：转动左侧铜镜对准左祭坛！"})
	_optics.add_optic_node({"id": "t2_m2", "type": "mirror", "temple_id": 2, "pos": Vector3(8.0, T2_Y, 36.0), "yaw_deg": 135.0, "sol_yaw_deg": 180.0, "rotatable": true, "hint_text": "二殿指引：转动右侧铜镜对准右祭坛！"})
	_optics.add_optic_node({"id": "t2_rec_l", "type": "receiver", "temple_id": 2, "pos": Vector3(-8.0, T2_Y, 31.0), "need_color": "WHITE"})
	_optics.add_optic_node({"id": "t2_rec_r", "type": "receiver", "temple_id": 2, "pos": Vector3(8.0, T2_Y, 31.0), "need_color": "WHITE"})

	# === Temple 3: 绯蓝密室 (Color Filters + Portable Socket + RED+BLUE=PURPLE Mixer!) ===
	_optics.add_optic_node({"id": "t3_emit", "type": "emitter", "temple_id": 3, "pos": Vector3(-52.0, T3_Y, 0.0), "yaw_deg": 90.0, "color": "WHITE"})
	_optics.add_optic_node({"id": "t3_split", "type": "splitter", "temple_id": 3, "pos": Vector3(-48.0, T3_Y, 0.0), "out_offsets_deg": [-45.0, 45.0], "yaw_deg": 45.0, "sol_yaw_deg": 90.0, "rotatable": true, "hint_text": "三殿指引：转动分光棱镜，同时照亮北侧绯红柱与南侧湛蓝石槽！"})
	_optics.add_socket("t3_sock_b", Vector3(-43.0, T3_Y, 5.0), "BLUE", "t3_filter_b")
	_optics.add_socket("t3_sock_spare", Vector3(-41.0, T3_Y, 10.0), "BLUE", "t3_filter_b")
	_optics.add_optic_node({"id": "t3_filter_r", "type": "filter", "temple_id": 3, "pos": Vector3(-43.0, T3_Y, -5.0), "filter_color": "RED", "emit_color": "RED", "yaw_deg": 45.0, "sol_yaw_deg": 90.0, "rotatable": true, "hint_text": "三殿指引：转动绯红滤色柱对准东北角铜镜！"})
	_optics.add_optic_node({"id": "t3_filter_b", "type": "filter", "temple_id": 3, "pos": Vector3(-41.0, T3_Y, 10.0), "socket_id": "t3_sock_spare", "sol_socket_id": "t3_sock_b", "portable": true, "filter_color": "BLUE", "emit_color": "BLUE", "yaw_deg": 90.0, "sol_yaw_deg": 90.0, "rotatable": true})
	_optics.add_optic_node({"id": "t3_mr", "type": "mirror", "temple_id": 3, "pos": Vector3(-36.0, T3_Y, -5.0), "yaw_deg": 45.0, "sol_yaw_deg": 0.0, "rotatable": true, "hint_text": "三殿指引：把绯红光束折射向南边的混色水晶！"})
	_optics.add_optic_node({"id": "t3_mb", "type": "mirror", "temple_id": 3, "pos": Vector3(-36.0, T3_Y, 5.0), "yaw_deg": 135.0, "sol_yaw_deg": 180.0, "rotatable": true, "hint_text": "三殿指引：把湛蓝光束折射向北边的混色水晶！"})
	_optics.add_optic_node({"id": "t3_mix", "type": "mixer", "temple_id": 3, "pos": Vector3(-36.0, T3_Y, 0.0), "yaw_deg": 90.0, "sol_yaw_deg": 90.0, "rotatable": true})
	_optics.add_optic_node({"id": "t3_rec", "type": "receiver", "temple_id": 3, "pos": Vector3(-32.2, T3_Y, 0.0), "need_color": "PURPLE"})

	# === Temple 4: 流沙双层塔 (3D Lift Mirror + Pitch Tilt + BLUE+YELLOW=CYAN!) ===
	_optics.add_optic_node({"id": "t4_emit", "type": "emitter", "temple_id": 4, "pos": Vector3(-9.0, T4_Y, -36.0), "hub_h": 1.4, "yaw_deg": 90.0, "color": "WHITE"})
	_optics.add_optic_node({"id": "t4_m1", "type": "mirror", "temple_id": 4, "pos": Vector3(-3.0, T4_Y, -36.0), "hub_h": 1.4, "yaw_deg": 135.0, "sol_yaw_deg": 180.0, "rotatable": true, "hint_text": "四殿指引：转动一层铜镜，将日光射向北方湛蓝滤色柱！"})
	_optics.add_optic_node({"id": "t4_fb", "type": "filter", "temple_id": 4, "pos": Vector3(-3.0, T4_Y, -40.0), "hub_h": 1.4, "filter_color": "BLUE", "emit_color": "BLUE", "yaw_deg": 180.0, "rotatable": false})
	_optics.add_optic_node({"id": "t4_elev", "type": "elevator_mirror", "temple_id": 4, "pos": Vector3(-3.0, T4_Y - 2.8, -44.0), "elev_min_y": T4_Y - 2.8, "elev_max_y": T4_Y, "elevated": false, "hub_h": 1.4, "yaw_deg": 180.0, "sol_yaw_deg": 180.0, "pitch_deg": 0.0, "sol_pitch_deg": 30.0, "pitch_presets": [0.0, 15.0, 30.0, 45.0], "rotatable": true, "hint_text": "四殿指引：按 Z/E 切换升降聚光台仰角至 30°，把蓝光斜射上二层！"})
	_optics.add_pressure_plate("t4_plate", Vector3(8.2, T4_UPPER_Y, -44.8), 1.25, ["t4_elev"], 4)
	_optics.add_optic_node({"id": "t4_up", "type": "mirror", "temple_id": 4, "pos": Vector3(-3.0, T4_UPPER_Y, -52.0), "hub_h": 1.65, "yaw_deg": 135.0, "sol_yaw_deg": 90.0, "rotatable": true, "hint_text": "四殿指引：转动二层折光镜对准东方混色水晶！"})
	_optics.add_optic_node({"id": "t4_emit2", "type": "emitter", "temple_id": 4, "pos": Vector3(9.0, T4_UPPER_Y, -52.0), "hub_h": 1.65, "yaw_deg": 270.0, "color": "WHITE"})
	_optics.add_optic_node({"id": "t4_fy", "type": "filter", "temple_id": 4, "pos": Vector3(5.0, T4_UPPER_Y, -52.0), "hub_h": 1.65, "filter_color": "YELLOW", "emit_color": "YELLOW", "yaw_deg": 270.0, "rotatable": false})
	_optics.add_optic_node({"id": "t4_mix", "type": "mixer", "temple_id": 4, "pos": Vector3(1.0, T4_UPPER_Y, -52.0), "hub_h": 1.65, "yaw_deg": 180.0, "sol_yaw_deg": 180.0, "rotatable": true})
	_optics.add_optic_node({"id": "t4_rec", "type": "receiver", "temple_id": 4, "pos": Vector3(1.0, T4_UPPER_Y, -54.8), "hub_h": 1.65, "need_color": "CYAN"})

	# === Temple 5: 终局太阳神殿 (Grand Convergence unlocked once Temples 1-4 light the Tower!) ===
	_optics.add_optic_node({"id": "t5_emit_a", "type": "emitter", "temple_id": 5, "pos": Vector3(-6.8, PLAZA_Y, 23.2), "hub_h": 1.4, "yaw_deg": 180.0, "color": "RED", "enabled": false})
	_optics.add_optic_node({"id": "t5_emit_b", "type": "emitter", "temple_id": 5, "pos": Vector3(6.8, PLAZA_Y, 23.2), "hub_h": 1.4, "yaw_deg": 180.0, "color": "BLUE", "enabled": false})
	_optics.add_optic_node({"id": "t5_m1", "type": "mirror", "temple_id": 5, "pos": Vector3(-6.8, PLAZA_Y, 19.2), "hub_h": 1.4, "yaw_deg": 45.0, "sol_yaw_deg": 90.0, "rotatable": true, "hint_text": "终局指引：转动左侧汇聚铜镜对准中央混色水晶！"})
	_optics.add_optic_node({"id": "t5_m2", "type": "mirror", "temple_id": 5, "pos": Vector3(6.8, PLAZA_Y, 19.2), "hub_h": 1.4, "yaw_deg": 315.0, "sol_yaw_deg": 270.0, "rotatable": true, "hint_text": "终局指引：转动右侧汇聚铜镜对准中央混色水晶！"})
	_optics.add_optic_node({"id": "t5_mix", "type": "mixer", "temple_id": 5, "pos": Vector3(0.0, PLAZA_Y, 19.2), "hub_h": 1.4, "yaw_deg": 180.0, "sol_yaw_deg": 180.0, "rotatable": true})
	_optics.add_optic_node({"id": "t5_rec", "type": "receiver", "temple_id": 5, "pos": Vector3(0.0, ISLAND_Y + 0.16, 4.2), "hub_h": 1.64, "need_color": "PURPLE"})


# ---------- Luminous Sandboard Wind-Ring Circuit (Unlocks on Oasis Revival!) ----------

func _make_organic_water_mat(center_xz: Vector2, rad: float, feather_edge: bool) -> ShaderMaterial:
	var wsh := Shader.new()
	wsh.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_never;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform float time_s = 0.0;
uniform vec2 center_xz = vec2(0.0);
uniform float lake_r = 12.0;
uniform float feather_on = 1.0;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 0.9 + time_s * 1.9) * 0.025 + cos(wp.z * 0.8 - time_s * 1.55) * 0.022;
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// True hardware scene depth -> Beer-Lambert depth absorption + lacy shoreline foam kiss!
	float raw_d = texture(depth_tex, SCREEN_UV).x;
	vec4 bg_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_d, 1.0);
	bg_view.xyz /= max(bg_view.w, 0.0001);
	float water_depth = clamp(VERTEX.z - bg_view.z, 0.0, 6.0);

	// Multi-directional organic wave normals for glistening wet sunlight reflections
	float w1 = sin(wp.x * 1.15 + wp.z * 0.68 + time_s * 1.85);
	float w2 = sin(wp.x * -0.82 + wp.z * 1.24 - time_s * 1.42);
	float w3 = cos(wp.x * 2.45 + wp.z * -1.95 + time_s * 2.35);
	float w4 = sin(wp.x * 4.2 + wp.z * 3.1 - time_s * 2.9);
	vec3 n_pert = normalize(vec3((w1 * 0.55 - w3 * 0.35 + w4 * 0.18) * 0.11, 1.0, (w2 * 0.55 + w3 * 0.35 - w4 * 0.18) * 0.11));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_pert, 0.0)).xyz);

	// Animated sunlit water caustics web (visible clearly through shallow crystal water!)
	float c1 = sin(wp.x * 1.7 + wp.z * 1.05 + w2 * 1.2 + time_s * 1.45);
	float c2 = cos(wp.x * -1.4 + wp.z * 1.85 + w1 * 1.0 - time_s * 1.22);
	float caustic = pow(clamp(1.0 - abs(c1 + c2) * 0.55, 0.0, 1.0), 3.4);

	float uv_r = clamp(length(UV * 2.0 - vec2(1.0)), 0.0, 1.0);
	float outer_fade = mix(1.0, smoothstep(0.0, 0.14, 1.0 - uv_r), feather_on);
	float d_norm = clamp(water_depth / 2.2, 0.0, 1.0);
	float fres = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.6);

	vec3 shallow_c = vec3(0.08, 0.58, 0.54);
	vec3 deep_c = vec3(0.02, 0.19, 0.38);
	vec3 col = mix(shallow_c, deep_c, smoothstep(0.0, 1.0, d_norm));
	col += vec3(0.22, 0.56, 0.50) * caustic * (1.0 - d_norm * 0.58) * 0.42;

	// Crisp animated shoreline foam kissing wet sand banks!
	float foam_wave = sin(wp.x * 3.8 + wp.z * 3.2 - time_s * 2.8) * 0.5 + 0.5;
	float shore_foam = (1.0 - smoothstep(0.03, 0.34 + foam_wave * 0.14, water_depth)) * smoothstep(0.0, 0.03, water_depth);
	col = mix(col, vec3(0.92, 0.99, 1.0), shore_foam * 0.85);
	col = mix(col, vec3(0.68, 0.92, 1.0), fres * 0.65);

	ALBEDO = col;
	EMISSION = vec3(0.02, 0.10, 0.14) * (0.28 + caustic * 0.38) + vec3(0.24, 0.34, 0.38) * shore_foam * 0.32;
	float depth_alpha = smoothstep(0.0, 0.22, water_depth) * mix(0.46, 0.86, d_norm);
	ALPHA = clamp(max(depth_alpha, shore_foam * 0.82) * outer_fade, 0.0, 0.90);
	ROUGHNESS = 0.038 + shore_foam * 0.35;
	METALLIC = 0.06;
	SPECULAR = 0.92;
}
"""
	var m := ShaderMaterial.new()
	m.shader = wsh
	m.set_shader_parameter("center_xz", center_xz)
	m.set_shader_parameter("lake_r", rad)
	m.set_shader_parameter("feather_on", 1.0 if feather_edge else 0.0)
	return m


func _build_subdivided_disc_mesh(radius: float, segs: int, rings: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ri in range(rings):
		var r0 := radius * float(ri) / float(rings)
		var r1 := radius * float(ri + 1) / float(rings)
		for si in range(segs):
			var a0 := float(si) * TAU / float(segs)
			var a1 := float(si + 1) * TAU / float(segs)
			var p00 := Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
			var p10 := Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
			var p01 := Vector3(cos(a0) * r1, 0.0, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)
			var u00 := Vector2(0.5, 0.5) + Vector2(cos(a0), sin(a0)) * (0.5 * float(ri) / float(rings))
			var u10 := Vector2(0.5, 0.5) + Vector2(cos(a1), sin(a1)) * (0.5 * float(ri) / float(rings))
			var u01 := Vector2(0.5, 0.5) + Vector2(cos(a0), sin(a0)) * (0.5 * float(ri + 1) / float(rings))
			var u11 := Vector2(0.5, 0.5) + Vector2(cos(a1), sin(a1)) * (0.5 * float(ri + 1) / float(rings))
			st.set_uv(u00); st.add_vertex(p00)
			st.set_uv(u01); st.add_vertex(p01)
			st.set_uv(u11); st.add_vertex(p11)
			if ri > 0:
				st.set_uv(u00); st.add_vertex(p00)
				st.set_uv(u11); st.add_vertex(p11)
				st.set_uv(u10); st.add_vertex(p10)
	st.generate_normals()
	return st.commit()


func _build_organic_lake_mesh(lk: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 64
	var rings := 8
	var rot := float(lk["rot"])
	var cr := cos(rot)
	var sr := sin(rot)
	var asp := float(lk["aspect"])
	var sd := float(lk["seed"])
	var r0_max := float(lk["r"]) * 1.16
	for ri in range(rings):
		var f0 := float(ri) / float(rings)
		var f1 := float(ri + 1) / float(rings)
		for i in range(segs):
			var a0 := float(i) * TAU / float(segs)
			var a1 := float(i + 1) * TAU / float(segs)
			var w0 := 1.0 + 0.16 * sin(a0 * 2.0 + sd) + 0.11 * cos(a0 * 3.0 - sd * 1.4) + 0.05 * sin(a0 * 5.0 + sd * 0.7)
			var w1 := 1.0 + 0.16 * sin(a1 * 2.0 + sd) + 0.11 * cos(a1 * 3.0 - sd * 1.4) + 0.05 * sin(a1 * 5.0 + sd * 0.7)
			var p00 := Vector3((cos(a0) * r0_max * w0 * f0) * cr - (sin(a0) * r0_max * w0 * asp * f0) * sr, 0.0, (cos(a0) * r0_max * w0 * f0) * sr + (sin(a0) * r0_max * w0 * asp * f0) * cr)
			var p10 := Vector3((cos(a1) * r0_max * w1 * f0) * cr - (sin(a1) * r0_max * w1 * asp * f0) * sr, 0.0, (cos(a1) * r0_max * w1 * f0) * sr + (sin(a1) * r0_max * w1 * asp * f0) * cr)
			var p01 := Vector3((cos(a0) * r0_max * w0 * f1) * cr - (sin(a0) * r0_max * w0 * asp * f1) * sr, 0.0, (cos(a0) * r0_max * w0 * f1) * sr + (sin(a0) * r0_max * w0 * asp * f1) * cr)
			var p11 := Vector3((cos(a1) * r0_max * w1 * f1) * cr - (sin(a1) * r0_max * w1 * asp * f1) * sr, 0.0, (cos(a1) * r0_max * w1 * f1) * sr + (sin(a1) * r0_max * w1 * asp * f1) * cr)
			var u00 := Vector2(0.5 + cos(a0) * 0.5 * f0, 0.5 + sin(a0) * 0.5 * f0)
			var u10 := Vector2(0.5 + cos(a1) * 0.5 * f0, 0.5 + sin(a1) * 0.5 * f0)
			var u01 := Vector2(0.5 + cos(a0) * 0.5 * f1, 0.5 + sin(a0) * 0.5 * f1)
			var u11 := Vector2(0.5 + cos(a1) * 0.5 * f1, 0.5 + sin(a1) * 0.5 * f1)
			st.set_uv(u00); st.add_vertex(p00)
			st.set_uv(u01); st.add_vertex(p01)
			st.set_uv(u11); st.add_vertex(p11)
			if ri > 0:
				st.set_uv(u00); st.add_vertex(p00)
				st.set_uv(u11); st.add_vertex(p11)
				st.set_uv(u10); st.add_vertex(p10)
	st.generate_normals()
	return st.commit()


func _build_extra_lakes() -> void:
	# 4 Organic irregular turquoise oasis lagoons tucked into the NE/SE/SW/NW valleys!
	var petal_m := _std_mat(Color(1.0, 0.62, 0.82), 0.28, 0.0, Color(1.0, 0.50, 0.74), 1.4)
	var core_m := _std_mat(Color(1.0, 0.92, 0.44), 0.20, 0.0, Color(1.0, 0.86, 0.30), 2.1)
	var pad_m := _std_mat(Color(0.12, 0.56, 0.30), 0.50)

	for lk in EXTRA_LAKES:
		var cx := float(lk["x"])
		var cz := float(lk["z"])
		var lr := float(lk["r"])
		var hy := float(lk["hidden_y"])
		var wy := float(lk["water_y"])
		var lm := _make_organic_water_mat(Vector2(cx, cz), lr, true)

		var mi := MeshInstance3D.new()
		mi.name = "ExtraLake_" + String(lk["name"])
		mi.mesh = _build_organic_lake_mesh(lk)
		mi.material_override = lm
		mi.position = Vector3(cx, hy, cz)
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_extra_lake_meshes.append({"node": mi, "mat": lm, "hidden_y": hy, "water_y": wy})

		# 4 Glowing floating lotus blossoms per organic lagoon!
		for li in range(4):
			var la := float(li) * TAU / 4.0 + 0.45
			var dr := lr * 0.42
			var lnode := Node3D.new()
			lnode.position = Vector3(cx + cos(la) * dr, wy, cz + sin(la) * dr)
			lnode.scale = Vector3.ONE * 0.001
			lnode.visible = false
			add_child(lnode)
			_cyl(lnode, 0.52, 0.52, 0.05, Vector3.ZERO, pad_m, 10, Vector3.ZERO, false)
			for pti in range(6):
				var pa := float(pti) * TAU / 6.0
				_box(lnode, Vector3(0.16, 0.07, 0.36), Vector3(sin(pa) * 0.21, 0.08, cos(pa) * 0.21), petal_m, Vector3(-26.0, rad_to_deg(pa), 0.0), false)
			var lc := MeshInstance3D.new()
			var lsm := SphereMesh.new(); lsm.radius = 0.13; lsm.height = 0.22
			lc.mesh = lsm; lc.material_override = core_m; lc.position = Vector3(0.0, 0.15, 0.0)
			lc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lnode.add_child(lc)
			_extra_lotuses.append({"node": lnode, "lake_idx": _extra_lake_meshes.size() - 1, "phase": float(li) * 1.4})


func _is_clear_for_flora(x: float, z: float, tree_mode: bool) -> bool:
	var r := sqrt(x * x + z * z)
	# Keep central plaza pavers, oasis pit & outer far cliffs clear
	var pad := 1.8 if tree_mode else 0.7
	if r < OASIS_RIM_R + (2.0 if tree_mode else 0.8) or r > 86.0:
		return false
	if r < PLAZA_OUTER_R - (0.2 if tree_mode else 1.2):
		return false
	# Keep all 4 temple slabs & approach ramps clear!
	if absf(x - T1_CENTER.x) < 11.4 + pad and absf(z - T1_CENTER.y) < 11.4 + pad: return false
	if absf(x - T2_CENTER.x) < 13.4 + pad and z > 29.2 - pad and z < 56.4 + pad: return false
	if absf(x - T3_CENTER.x) < 13.4 + pad and absf(z - T3_CENTER.y) < 12.9 + pad: return false
	if absf(x - T4_CENTER.x) < 14.4 + pad and absf(z - T4_CENTER.y) < 13.4 + pad: return false
	# Keep cardinal approach ramps clear!
	if x > 23.0 and x < 28.0 and absf(z) < 6.0 + pad: return false
	if z > 23.0 and z < 31.0 and absf(x) < 6.5 + pad: return false
	if x < -23.0 and x > -30.0 and absf(z) < 6.0 + pad: return false
	if z < -23.0 and z > -32.0 and absf(x) < 6.5 + pad: return false
	# Keep Portal & Temple 5 mirrors clear!
	if Vector2(x, z).distance_to(Vector2(PORTAL_POS.x, PORTAL_POS.z)) < 3.4: return false
	# Keep inside of all 4 organic satellite lakes (plus shore buffer) dry of trees & grass!
	for lk in EXTRA_LAKES:
		var nd := _lake_norm_dist(lk, x, z)
		if nd < (1.26 if tree_mode else 1.18):
			return false
		if nd < 1.55 and float(_sample_terrain_mesh(x, z)["y"]) < float(lk["water_y"]) + 0.18:
			return false
	# Keep outer wind-ring flight circuit (r = 67.5 + sin(a*4)*3.5) clear of tree trunks!
	if tree_mode:
		for wi in range(12):
			var wa := float(wi) * TAU / 12.0
			var wrr := 67.5 + sin(wa * 4.0) * 3.5
			if Vector2(x - cos(wa) * wrr, z - sin(wa) * wrr).length() < 4.8:
				return false
	return true


func _build_oasis_flora() -> void:
	# 1. Sprouting Oasis Forest (~44 lush Date Palms + Acacia Canopy Trees rising from earth on Revival!)
	_oasis_trees_root = Node3D.new()
	_oasis_trees_root.name = "RevivedOasisForest"
	_oasis_trees_root.visible = false
	add_child(_oasis_trees_root)

	var trunk_m := _std_mat(Color(0.42, 0.28, 0.16), 0.88)
	var nut_m := _std_mat(Color(0.36, 0.22, 0.10), 0.78)
	var palm_m := _std_mat(Color(0.14, 0.60, 0.24), 0.68)
	var canopy_dark := _std_mat(Color(0.10, 0.44, 0.18), 0.78)
	var canopy_bright := _std_mat(Color(0.24, 0.64, 0.24), 0.72)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261225
	var tree_pts: Array[Vector2] = []

	# Dense lush ring encircling each of the 4 new satellite lakes (6-7 trees per lake!)
	for lk in EXTRA_LAKES:
		var cx := float(lk["x"])
		var cz := float(lk["z"])
		var lr := float(lk["r"])
		for ti in range(7):
			var a := float(ti) * TAU / 7.0 + rng.randf_range(-0.22, 0.22)
			var rr := lr + rng.randf_range(2.2, 5.2)
			var tx := cx + cos(a) * rr
			var tz := cz + sin(a) * rr
			if _is_clear_for_flora(tx, tz, true):
				tree_pts.append(Vector2(tx, tz))

	# Additional outer oasis valley groves framing the temples & wind-ring circuit!
	var attempts := 0
	while tree_pts.size() < 48 and attempts < 260:
		attempts += 1
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(34.0, 74.0)
		var tx := cos(ang) * dist
		var tz := sin(ang) * dist
		if not _is_clear_for_flora(tx, tz, true):
			continue
		var ok := true
		for prev in tree_pts:
			if prev.distance_to(Vector2(tx, tz)) < 5.2:
				ok = false
				break
		if ok:
			tree_pts.append(Vector2(tx, tz))

	for i in range(tree_pts.size()):
		var pt := tree_pts[i]
		var ty := float(_sample_terrain_mesh(pt.x, pt.y)["y"]) - 0.16
		var tn := Node3D.new()
		tn.position = Vector3(pt.x, ty, pt.y)
		tn.rotation_degrees = Vector3(rng.randf_range(-4.0, 4.0), rng.randf() * 360.0, rng.randf_range(-4.0, 4.0))
		tn.scale = Vector3.ONE * 0.001
		_oasis_trees_root.add_child(tn)
		var target_s := rng.randf_range(0.88, 1.32)

		if i % 2 == 0:
			# Arched Oasis Date Palm
			var ph := rng.randf_range(4.8, 7.2)
			_cyl(tn, 0.18, 0.34, ph, Vector3(0.0, ph * 0.5, 0.0), trunk_m, 7, Vector3.ZERO, false)
			var crown := Node3D.new()
			crown.position = Vector3(0.0, ph, 0.0)
			tn.add_child(crown)
			for ni in range(3):
				var na := float(ni) * TAU / 3.0
				var nut := MeshInstance3D.new()
				var nsm := SphereMesh.new(); nsm.radius = 0.15; nsm.height = 0.26; nsm.radial_segments = 8
				nut.mesh = nsm; nut.material_override = nut_m; nut.position = Vector3(cos(na) * 0.20, -0.16, sin(na) * 0.20)
				nut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				crown.add_child(nut)
			for fi in range(8):
				var fa := float(fi) * TAU / 8.0
				var f_arm := Node3D.new()
				f_arm.rotation_degrees = Vector3(0.0, rad_to_deg(fa), 0.0)
				crown.add_child(f_arm)
				_box(f_arm, Vector3(0.46, 0.05, 1.65), Vector3(0.0, 0.14, 0.82), palm_m, Vector3(-12.0, 0.0, 0.0), false)
				_box(f_arm, Vector3(0.32, 0.04, 1.55), Vector3(0.0, -0.22, 2.15), palm_m, Vector3(30.0, 0.0, 0.0), false)
			for fi2 in range(5):
				var fa2 := float(fi2) * TAU / 5.0 + 0.35
				var f_arm2 := Node3D.new()
				f_arm2.rotation_degrees = Vector3(0.0, rad_to_deg(fa2), 0.0)
				crown.add_child(f_arm2)
				_box(f_arm2, Vector3(0.34, 0.04, 1.25), Vector3(0.0, 0.44, 0.56), palm_m, Vector3(-34.0, 0.0, 0.0), false)
			_revived_tree_cyls.append({"x": pt.x, "z": pt.y, "r": 0.38 * target_s, "min_y": ty - 0.5, "max_y": ty + ph * target_s})
		else:
			# Lush Oasis Acacia / Canopy Tree (warm broad layered green crown!)
			var th := rng.randf_range(3.6, 5.2)
			_cyl(tn, 0.18, 0.36, th, Vector3(0.0, th * 0.5, 0.0), trunk_m, 7, Vector3.ZERO, false)
			for bi in range(3):
				var ba := float(bi) * TAU / 3.0 + rng.randf_range(-0.3, 0.3)
				var bpos := Vector3(cos(ba) * 0.95, th - 0.25 + float(bi % 2) * 0.35, sin(ba) * 0.95)
				_cyl(tn, 0.08, 0.14, 1.8, bpos * 0.5 + Vector3(0.0, th * 0.38, 0.0), trunk_m, 5, Vector3(sin(ba) * 32.0, 0.0, -cos(ba) * 32.0), false)
				var puff := MeshInstance3D.new()
				var psm := SphereMesh.new(); psm.radius = rng.randf_range(1.15, 1.55); psm.height = rng.randf_range(1.05, 1.35); psm.radial_segments = 10; psm.rings = 6
				puff.mesh = psm
				puff.material_override = canopy_dark if bi % 2 == 0 else canopy_bright
				puff.position = bpos + Vector3(0.0, 0.55, 0.0)
				puff.scale = Vector3(1.22, 0.62, 1.22)
				puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tn.add_child(puff)
			var top_c := MeshInstance3D.new()
			var tsm := SphereMesh.new(); tsm.radius = 1.65; tsm.height = 1.35; tsm.radial_segments = 10; tsm.rings = 6
			top_c.mesh = tsm; top_c.material_override = canopy_bright
			top_c.position = Vector3(0.0, th + 0.95, 0.0); top_c.scale = Vector3(1.32, 0.58, 1.32)
			top_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tn.add_child(top_c)
			_revived_tree_cyls.append({"x": pt.x, "z": pt.y, "r": 0.40 * target_s, "min_y": ty - 0.5, "max_y": ty + (th + 2.0) * target_s})

		var delay := clampf((pt.length() - 16.0) / 88.0, 0.0, 0.58)
		_oasis_trees.append({"node": tn, "target_s": target_s, "delay": delay, "phase": rng.randf() * TAU})

	# 2. Delicate Silky Meadow Grass Tufts (2,200 MultiMesh instances, GPU wind sway + outward growth wave!)
	var g_st := SurfaceTool.new()
	g_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bi in range(6):
		var ba := float(bi) * TAU / 6.0
		var side := Vector3(cos(ba), 0.0, sin(ba)) * 0.068
		var lean := Vector3(-sin(ba), 0.0, cos(ba)) * 0.16
		var bl := -side
		var br := side
		var tip := lean + Vector3(0.0, 0.38 + float(bi % 3) * 0.09, 0.0)
		g_st.set_uv(Vector2(0.0, 0.0)); g_st.add_vertex(bl)
		g_st.set_uv(Vector2(1.0, 0.0)); g_st.add_vertex(br)
		g_st.set_uv(Vector2(0.5, 1.0)); g_st.add_vertex(tip)
	g_st.generate_normals()
	var grass_mesh := g_st.commit()

	var gsh := Shader.new()
	gsh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float oasis_revive : hint_range(0.0, 1.0) = 0.0;
uniform float time_s = 0.0;

void vertex() {
	vec3 orig = MODEL_MATRIX[3].xyz;
	float r = length(orig.xz);
	float wave = oasis_revive * 145.0;
	float g = clamp((wave - r + 10.0) / 22.0, 0.0, 1.0) * smoothstep(0.0, 0.08, oasis_revive);
	float spring = g * (1.0 + sin(g * 3.14159) * 0.14);
	VERTEX *= spring;
	float sway = sin(time_s * 2.2 + orig.x * 0.38 + orig.z * 0.30) * 0.09 * UV.y * g;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.45;
}

void fragment() {
	vec3 base_c = vec3(0.07, 0.34, 0.12);
	vec3 tip_c = vec3(0.36, 0.78, 0.25);
	ALBEDO = mix(base_c, tip_c, clamp(UV.y * 1.15, 0.0, 1.0));
	ROUGHNESS = 0.68;
}
"""
	_oasis_grass_mat = ShaderMaterial.new()
	_oasis_grass_mat.shader = gsh
	_oasis_grass_mat.set_shader_parameter("oasis_revive", 0.0)

	var grass_pts: Array[Vector2] = []
	# Dense shoreline grass around central oasis + all 4 new satellite lakes (strictly on dry emerald bank!)
	for _gi in range(360):
		var a := rng.randf() * TAU
		var rr := rng.randf_range(OASIS_RIM_R + 1.4, OASIS_RIM_R + 9.2)
		var gx := cos(a) * rr
		var gz := sin(a) * rr
		if _is_clear_for_flora(gx, gz, false):
			grass_pts.append(Vector2(gx, gz))
	for lk in EXTRA_LAKES:
		var cx := float(lk["x"])
		var cz := float(lk["z"])
		var lr := float(lk["r"])
		for _li in range(180):
			var a := rng.randf() * TAU
			var rr := rng.randf_range(lr + 1.2, lr + 8.8)
			var gx := cx + cos(a) * rr
			var gz := cz + sin(a) * rr
			if _is_clear_for_flora(gx, gz, false):
				grass_pts.append(Vector2(gx, gz))
	# Broad sweeping meadow tufts across the whole basin!
	var g_att := 0
	while grass_pts.size() < 2200 and g_att < 4800:
		g_att += 1
		var a := rng.randf() * TAU
		var rr := rng.randf_range(25.5, 82.0)
		var gx := cos(a) * rr
		var gz := sin(a) * rr
		if _is_clear_for_flora(gx, gz, false):
			grass_pts.append(Vector2(gx, gz))

	var g_mm := MultiMesh.new()
	g_mm.transform_format = MultiMesh.TRANSFORM_3D
	g_mm.mesh = grass_mesh
	g_mm.instance_count = grass_pts.size()
	for i in range(grass_pts.size()):
		var pt := grass_pts[i]
		var gy := float(_sample_terrain_mesh(pt.x, pt.y)["y"]) - 0.02
		var s := rng.randf_range(0.75, 1.22)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.78, 1.18), s))
		g_mm.set_instance_transform(i, Transform3D(b, Vector3(pt.x, gy, pt.y)))

	_oasis_grass_mm = MultiMeshInstance3D.new()
	_oasis_grass_mm.name = "OasisGrassMeadow"
	_oasis_grass_mm.multimesh = g_mm
	_oasis_grass_mm.material_override = _oasis_grass_mat
	_oasis_grass_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_oasis_grass_mm.visible = false
	add_child(_oasis_grass_mm)

	# 3. Delicate Blooming Wildflowers (380 MultiMesh oasis blooms nestled inside the grass!)
	var f_mesh := SphereMesh.new()
	f_mesh.radius = 0.095
	f_mesh.height = 0.11
	f_mesh.radial_segments = 6
	f_mesh.rings = 4
	var fsh := Shader.new()
	fsh.code = """
shader_type spatial;
render_mode diffuse_burley;
uniform float oasis_revive : hint_range(0.0, 1.0) = 0.0;
uniform float time_s = 0.0;
varying vec3 v_col;

void vertex() {
	vec3 orig = MODEL_MATRIX[3].xyz;
	float r = length(orig.xz);
	float wave = oasis_revive * 138.0;
	float g = clamp((wave - r + 4.0) / 20.0, 0.0, 1.0) * smoothstep(0.18, 0.30, oasis_revive);
	VERTEX *= g;
	VERTEX.y += sin(time_s * 2.4 + orig.x) * 0.025 * g;
	v_col = COLOR.rgb;
}

void fragment() {
	ALBEDO = v_col;
	EMISSION = v_col * 0.32;
	ROUGHNESS = 0.45;
}
"""
	_oasis_flower_mat = ShaderMaterial.new()
	_oasis_flower_mat.shader = fsh
	_oasis_flower_mat.set_shader_parameter("oasis_revive", 0.0)

	var flower_palette := [
		Color(1.0, 0.54, 0.78),
		Color(1.0, 0.88, 0.32),
		Color(0.62, 0.86, 1.0),
		Color(0.98, 0.94, 0.86),
	]
	var f_count := mini(380, grass_pts.size())
	var f_mm := MultiMesh.new()
	f_mm.transform_format = MultiMesh.TRANSFORM_3D
	f_mm.use_colors = true
	f_mm.mesh = f_mesh
	f_mm.instance_count = f_count
	for i in range(f_count):
		var pt := grass_pts[i]
		var gy := float(_sample_terrain_mesh(pt.x, pt.y)["y"]) + rng.randf_range(0.20, 0.34)
		var b := Basis().scaled(Vector3.ONE * rng.randf_range(0.75, 1.25))
		f_mm.set_instance_transform(i, Transform3D(b, Vector3(pt.x, gy, pt.y)))
		f_mm.set_instance_color(i, flower_palette[i % flower_palette.size()])

	_oasis_flower_mm = MultiMeshInstance3D.new()
	_oasis_flower_mm.name = "OasisWildflowers"
	_oasis_flower_mm.multimesh = f_mm
	_oasis_flower_mm.material_override = _oasis_flower_mat
	_oasis_flower_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_oasis_flower_mm.visible = false
	add_child(_oasis_flower_mm)


func _build_wind_ring_track() -> void:
	# Sleek Gilded Bronze & Animated Cyan Vortex Boost Gates along a clear outer circuit (r=64..71m)!
	_wind_ring_root = Node3D.new()
	_wind_ring_root.visible = false
	add_child(_wind_ring_root)

	var vsh := Shader.new()
	vsh.code = """
shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never;
uniform float time_s = 0.0;

void fragment() {
	float seg = sin(UV.x * 37.6991 - time_s * 6.0) * 0.5 + 0.5;
	float pulse = smoothstep(0.25, 0.90, seg);
	vec3 c_cyan = vec3(0.18, 0.96, 0.94);
	vec3 c_gold = vec3(1.0, 0.86, 0.42);
	ALBEDO = mix(c_cyan, c_gold, pulse * 0.42);
	ALPHA = 0.30 + pulse * 0.65;
}
"""
	_wind_ring_shader_mat = ShaderMaterial.new()
	_wind_ring_shader_mat.shader = vsh

	var gold_m := _std_mat(Color(0.92, 0.74, 0.32), 0.24, 0.88)
	var bronze_m := _std_mat(Color(0.58, 0.42, 0.20), 0.34, 0.82)
	var stone_m := _std_mat(Color(0.76, 0.64, 0.46), 0.82)
	var glow_fin_m := _std_mat(Color(0.28, 0.96, 0.94), 0.14, 0.12, Color(0.20, 0.94, 0.92), 2.4, 0.92)
	var veil_tex := _make_soft_radial_tex(Color(0.22, 0.96, 0.92, 0.34), Color(0.10, 0.72, 0.96, 0.0))
	var veil_m := StandardMaterial3D.new()
	veil_m.albedo_texture = veil_tex
	veil_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veil_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	veil_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	veil_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	for i in range(12):
		var a := float(i) * TAU / 12.0
		var rr := 67.5 + sin(a * 4.0) * 3.5
		var rx := cos(a) * rr
		var rz := sin(a) * rr
		var ry := float(_sample_terrain_mesh(rx, rz)["y"]) + 3.05
		var tangent := Vector3(-sin(a), 0.0, cos(a)).normalized()

		var rn := Node3D.new()
		rn.position = Vector3(rx, ry, rz)
		rn.basis = Basis.looking_at(tangent, Vector3.UP)
		_wind_ring_root.add_child(rn)

		# 1. Outer sculpted gilded bronze frame ring
		var outer_r := MeshInstance3D.new()
		var otm := TorusMesh.new()
		otm.inner_radius = 2.74
		otm.outer_radius = 3.02
		otm.rings = 36
		otm.ring_segments = 16
		outer_r.mesh = otm
		outer_r.material_override = gold_m
		outer_r.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rn.add_child(outer_r)

		# 2. Inner animated spinning cyan/gold energy vortex ring (dashed light chase!)
		var spin_n := Node3D.new()
		rn.add_child(spin_n)
		var inner_r := MeshInstance3D.new()
		var itm := TorusMesh.new()
		itm.inner_radius = 2.28
		itm.outer_radius = 2.52
		itm.rings = 36
		itm.ring_segments = 12
		inner_r.mesh = itm
		inner_r.material_override = _wind_ring_shader_mat
		inner_r.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		inner_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spin_n.add_child(inner_r)

		# 3. 4 radial bronze & cyan energy booster fins pointing inward
		for fi in range(4):
			var fa := float(fi) * PI * 0.5 + PI * 0.25
			var fin_n := Node3D.new()
			fin_n.rotation_degrees = Vector3(0.0, 0.0, rad_to_deg(fa))
			rn.add_child(fin_n)
			_box(fin_n, Vector3(0.20, 0.58, 0.34), Vector3(0.0, 2.54, 0.0), bronze_m, Vector3.ZERO, false)
			_box(fin_n, Vector3(0.09, 0.42, 0.22), Vector3(0.0, 2.34, 0.0), glow_fin_m, Vector3.ZERO, false)

		# 4. Soft airy radial wind-veil center shimmer + floating directional chevron
		var veil := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(4.6, 4.6)
		veil.mesh = qm
		veil.material_override = veil_m
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rn.add_child(veil)
		for sx in [-1.0, 1.0]:
			_box(rn, Vector3(0.14, 0.68, 0.14), Vector3(sx * 0.22, 0.12, 0.0), glow_fin_m, Vector3(0.0, 0.0, sx * 36.0), false)

		# 5. Deeply anchored stepped stone & gilded bronze wing pylons (zero floating on slopes!)
		for sx in [-2.88, 2.88]:
			_cyl(rn, 0.18, 0.36, 5.4, Vector3(sx, -2.8, 0.0), stone_m, 6, Vector3.ZERO, false)
			_box(rn, Vector3(0.66, 0.22, 0.66), Vector3(sx, -0.32, 0.0), gold_m, Vector3.ZERO, false)

		_wind_rings.append({"node": rn, "spin": spin_n, "pos": Vector3(rx, ry, rz), "cd": 0.0, "pulse": 0.0})


func _build_sand_trail_pool() -> void:
	# 1. Fading soft elliptical sand carve groove (each slot has its own material so alpha fades cleanly to 0!)
	var gt := _make_soft_radial_tex(Color(0.56, 0.36, 0.18, 1.0), Color(0.56, 0.36, 0.18, 0.0))
	var qm := QuadMesh.new()
	qm.size = Vector2(0.72, 1.18)
	for _i in range(64):
		var tm := StandardMaterial3D.new()
		tm.albedo_texture = gt
		tm.albedo_color = Color(1.0, 1.0, 1.0, 0.42)
		tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.roughness = 0.95
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = tm
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_sand_trail_pool.append({"node": mi, "mat": tm, "age": 0.0, "life": SAND_TRAIL_LIFE, "base_a": 0.42, "base_e": 0.0})

	# 2. Fading glowing Electric-Cyan Drift & Turbo Energy Wake Pool!
	var egt := _make_soft_radial_tex(Color(0.45, 0.98, 1.0, 1.0), Color(0.14, 0.78, 1.0, 0.0))
	var eqm := QuadMesh.new()
	eqm.size = Vector2(0.64, 1.55)
	for _j in range(48):
		var em := StandardMaterial3D.new()
		em.albedo_texture = egt
		em.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
		em.emission_enabled = true
		em.emission = Color(0.22, 0.94, 1.0)
		em.emission_energy_multiplier = 2.6
		em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var emi := MeshInstance3D.new()
		emi.mesh = eqm
		emi.material_override = em
		emi.visible = false
		emi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(emi)
		_energy_trail_pool.append({"node": emi, "mat": em, "age": 0.0, "life": ENERGY_TRAIL_LIFE, "base_a": 0.85, "base_e": 2.6})

	# 3. Delicate Soft-Feathered Concentric Water Ripple Rings Pool (radial alpha gradient, zero solid hoops!)
	var rip_grad := Gradient.new()
	rip_grad.offsets = PackedFloat32Array([0.0, 0.56, 0.72, 0.84, 1.0])
	rip_grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(0.88, 0.98, 1.0, 0.0),
		Color(0.95, 1.0, 1.0, 0.85),
		Color(0.76, 0.96, 1.0, 0.25),
		Color(0.70, 0.94, 1.0, 0.0),
	])
	var rip_tex := GradientTexture2D.new()
	rip_tex.gradient = rip_grad
	rip_tex.fill = GradientTexture2D.FILL_RADIAL
	rip_tex.fill_from = Vector2(0.5, 0.5)
	rip_tex.fill_to = Vector2(0.99, 0.5)
	rip_tex.width = 64
	rip_tex.height = 64
	var rip_qm := QuadMesh.new()
	rip_qm.size = Vector2(1.0, 1.0)
	for _k in range(24):
		var rm := StandardMaterial3D.new()
		rm.albedo_texture = rip_tex
		rm.albedo_color = Color(1.0, 1.0, 1.0, 0.46)
		rm.emission_enabled = true
		rm.emission = Color(0.68, 0.95, 1.0)
		rm.emission_energy_multiplier = 0.28
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		rm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var rmi := MeshInstance3D.new()
		rmi.mesh = rip_qm
		rmi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		rmi.material_override = rm
		rmi.visible = false
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rmi)
		_water_ripple_pool.append({"node": rmi, "mat": rm, "age": 0.0, "life": 0.95, "s0": 0.85, "s1": 4.4})


func _drop_water_ripple(pos: Vector3, scale_mul := 1.0) -> void:
	var wy := _water_surface_at(pos.x, pos.z)
	if wy < -100.0 or _water_ripple_pool.is_empty():
		return
	var rec: Dictionary = _water_ripple_pool[_water_ripple_idx]
	_water_ripple_idx = (_water_ripple_idx + 1) % _water_ripple_pool.size()
	var mi := rec["node"] as MeshInstance3D
	var rm := rec["mat"] as StandardMaterial3D
	mi.position = Vector3(pos.x, wy + 0.045, pos.z)
	rec["s0"] = 0.85 * scale_mul
	rec["s1"] = 4.6 * scale_mul
	mi.scale = Vector3(float(rec["s0"]), float(rec["s0"]), 1.0)
	rm.albedo_color.a = 0.48
	rec["age"] = 0.0
	mi.visible = true


func _align_trail_basis(nrm: Vector3, heading: float) -> Basis:
	var y_axis := nrm.normalized()
	var fwd := Vector3(sin(heading), 0.0, cos(heading))
	var x_axis := y_axis.cross(fwd)
	if x_axis.length_squared() < 0.0001:
		x_axis = Vector3.RIGHT
	x_axis = x_axis.normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	# QuadMesh lies in local XY facing +Z -> rotate local +Z onto exact terrain normal (+Y of basis)!
	return Basis(x_axis, -z_axis, y_axis)


func _drop_sand_trail(pos: Vector3, heading: float) -> void:
	var rec: Dictionary = _sand_trail_pool[_trail_idx]
	_trail_idx = (_trail_idx + 1) % _sand_trail_pool.size()
	var mi := rec["node"] as MeshInstance3D
	var mat := rec["mat"] as StandardMaterial3D
	var sample := _sample_terrain_mesh(pos.x, pos.z)
	var nrm: Vector3 = sample["normal"]
	var h0 := maxf(float(sample["y"]), deck_surface_y(pos.x, pos.z, pos.y))
	mi.position = Vector3(pos.x, h0, pos.z) + nrm * 0.055
	mi.basis = _align_trail_basis(nrm, heading)
	mi.scale = Vector3.ONE
	mat.albedo_color.a = float(rec["base_a"])
	rec["age"] = 0.0
	mi.visible = true


func _drop_energy_trail(pos: Vector3, heading: float, slip_yaw: float) -> void:
	var rec: Dictionary = _energy_trail_pool[_energy_trail_idx]
	_energy_trail_idx = (_energy_trail_idx + 1) % _energy_trail_pool.size()
	var mi := rec["node"] as MeshInstance3D
	var mat := rec["mat"] as StandardMaterial3D
	var draw_yaw := heading + slip_yaw
	var sample := _sample_terrain_mesh(pos.x, pos.z)
	var nrm: Vector3 = sample["normal"]
	var h0 := maxf(float(sample["y"]), deck_surface_y(pos.x, pos.z, pos.y))
	mi.position = Vector3(pos.x, h0, pos.z) + nrm * 0.095
	mi.basis = _align_trail_basis(nrm, draw_yaw)
	mi.scale = Vector3.ONE
	mat.albedo_color.a = float(rec["base_a"])
	mat.emission_energy_multiplier = float(rec["base_e"])
	rec["age"] = 0.0
	mi.visible = true


func _update_fading_trails(delta: float) -> void:
	for rec in _sand_trail_pool:
		var mi := rec["node"] as MeshInstance3D
		if not mi.visible:
			continue
		var age := float(rec["age"]) + delta
		var life := float(rec["life"])
		if age >= life:
			mi.visible = false
			rec["age"] = life
		else:
			rec["age"] = age
			var u := 1.0 - (age / life)
			var mat := rec["mat"] as StandardMaterial3D
			mat.albedo_color.a = float(rec["base_a"]) * (u * u)
	for rec2 in _energy_trail_pool:
		var mi2 := rec2["node"] as MeshInstance3D
		if not mi2.visible:
			continue
		var age2 := float(rec2["age"]) + delta
		var life2 := float(rec2["life"])
		if age2 >= life2:
			mi2.visible = false
			rec2["age"] = life2
		else:
			rec2["age"] = age2
			var u2 := 1.0 - (age2 / life2)
			var mat2 := rec2["mat"] as StandardMaterial3D
			mat2.albedo_color.a = float(rec2["base_a"]) * (u2 * u2)
			mat2.emission_energy_multiplier = float(rec2["base_e"]) * u2
			mi2.scale = Vector3(lerpf(0.28, 1.0, u2), 1.0, 1.0)
	for rec3 in _water_ripple_pool:
		var mi3 := rec3["node"] as MeshInstance3D
		if not mi3.visible:
			continue
		var age3 := float(rec3["age"]) + delta
		var life3 := float(rec3["life"])
		if age3 >= life3:
			mi3.visible = false
			rec3["age"] = life3
		else:
			rec3["age"] = age3
			var prog := age3 / life3
			var sc := lerpf(float(rec3["s0"]), float(rec3["s1"]), 1.0 - pow(1.0 - prog, 2.0))
			mi3.scale = Vector3(sc, sc, 1.0)
			(rec3["mat"] as StandardMaterial3D).albedo_color.a = 0.48 * pow(1.0 - prog, 1.8)


func _clear_all_trails() -> void:
	for rec in _sand_trail_pool:
		(rec["node"] as MeshInstance3D).visible = false
		rec["age"] = float(rec["life"])
	for rec2 in _energy_trail_pool:
		(rec2["node"] as MeshInstance3D).visible = false
		rec2["age"] = float(rec2["life"])
	for rec3 in _water_ripple_pool:
		(rec3["node"] as MeshInstance3D).visible = false
		rec3["age"] = float(rec3["life"])
	_trail_idx = 0
	_energy_trail_idx = 0
	_water_ripple_idx = 0
	_last_trail_pos = Vector3(999.0, 0.0, 999.0)
	_last_energy_pos = Vector3(999.0, 0.0, 999.0)
	_last_ripple_pos = Vector3(999.0, 0.0, 999.0)
	_was_in_water = false


# ---------- Atmospheric Soft Radial Dust & Oasis Fireflies ----------

func _make_soft_radial_tex(inner: Color, outer: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([inner, Color(inner.r, inner.g, inner.b, inner.a * 0.45), outer])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.98, 0.5)
	gt.width = 64
	gt.height = 64
	return gt


func _setup_particles() -> void:
	# Ambient golden sand dust motes (NO square quads!)
	_dust_mat = StandardMaterial3D.new()
	_dust_mat.albedo_texture = _make_soft_radial_tex(Color(1.0, 0.90, 0.62, 0.72), Color(1.0, 0.85, 0.50, 0.0))
	_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_dust_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var dq := QuadMesh.new()
	dq.size = Vector2(0.28, 0.28)
	dq.material = _dust_mat
	var dpm := ParticleProcessMaterial.new()
	dpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dpm.emission_box_extents = Vector3(26.0, 8.0, 26.0)
	dpm.direction = Vector3(1.0, 0.08, 0.25)
	dpm.spread = 22.0
	dpm.initial_velocity_min = 0.8
	dpm.initial_velocity_max = 2.4
	dpm.gravity = Vector3.ZERO
	_dust_particles = GPUParticles3D.new()
	_dust_particles.amount = 110
	_dust_particles.lifetime = 5.5
	_dust_particles.process_material = dpm
	_dust_particles.draw_pass_1 = dq
	_dust_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust_particles)

	# Glowing Oasis Fireflies (activate during Climax!)
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = _make_soft_radial_tex(Color(0.68, 1.0, 0.86, 0.95), Color(0.24, 0.96, 0.82, 0.0))
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var fq := QuadMesh.new(); fq.size = Vector2(0.42, 0.42); fq.material = fm
	var fpm := ParticleProcessMaterial.new()
	fpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	fpm.emission_sphere_radius = 18.0
	fpm.direction = Vector3(0.0, 1.0, 0.0)
	fpm.spread = 90.0
	fpm.initial_velocity_min = 0.3
	fpm.initial_velocity_max = 0.9
	fpm.gravity = Vector3.ZERO
	_firefly_particles = GPUParticles3D.new()
	_firefly_particles.amount = 85
	_firefly_particles.lifetime = 4.6
	_firefly_particles.process_material = fpm
	_firefly_particles.draw_pass_1 = fq
	_firefly_particles.position = Vector3(0.0, 3.8, 0.0)
	_firefly_particles.emitting = false
	_firefly_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_firefly_particles)


# ---------- Puzzle Event Callbacks & Oasis Climax ----------

func _on_snap_locked(_src: String, _dst: String, _col: String) -> void:
	_play_fx(_wav_snap, -6.5)


func _on_receiver_lit(_rid: String, tid: int, col_key: String) -> void:
	_play_fx(_wav_snap, -4.5)
	_show_toast("✨ 水晶接收碑点亮！（%s · 第 %d 殿）" % [MirageOptics.color_label(col_key), tid])


func _on_temple_solved(tid: int) -> void:
	if tid >= 1 and tid <= 4:
		if _grand_beams.has(tid):
			(_grand_beams[tid] as Node3D).visible = true
		var sm := _tower_seal_mats[tid - 1]
		var beam_cols: Array[Color] = [Color(1.0, 0.88, 0.42), Color(1.0, 0.84, 0.36), Color(0.86, 0.32, 1.0), Color(0.18, 0.96, 0.86)]
		var beam_c: Color = beam_cols[tid - 1]
		sm.albedo_color = beam_c
		sm.emission = beam_c
		sm.emission_energy_multiplier = 3.2
		_play_fx(_wav_temple, -3.0)
		var titles: Array[String] = ["", "启光门厅", "双影回廊", "绯蓝密室", "流沙双层塔"]
		_show_toast("🏛 第 %d 殿「%s」已唤醒！巨型光柱直贯太阳塔！" % [tid, titles[tid]])
		if _optics.get_outer_solved_count() >= 4 and not _temple_unlocked_t5:
			_unlock_temple_5()
	elif tid == 5:
		_trigger_oasis_revival()
	_save_progress()
	_refresh_status()


func _unlock_temple_5() -> void:
	_temple_unlocked_t5 = true
	_optics.set_node_enabled("t5_emit_a", true)
	_optics.set_node_enabled("t5_emit_b", true)
	_optics.trace_all(true)
	_show_toast("🌞 四殿光脉齐聚中央太阳塔！回广场完成最后 2 步合束，唤醒绿洲！")


func _trigger_oasis_revival() -> void:
	if _oasis_revived:
		return
	_oasis_revived = true
	_oasis_revive_t = 0.0
	_oasis_target_y = OASIS_WATER_FULL_Y
	_sky_pillar.visible = true
	_firefly_particles.emitting = true
	_wind_ring_root.visible = true
	for lnode in _lotus_nodes:
		lnode.visible = true
	for lk_rec in _extra_lake_meshes:
		(lk_rec["node"] as MeshInstance3D).visible = true
	for el_rec in _extra_lotuses:
		(el_rec["node"] as Node3D).visible = true
	if _oasis_trees_root != null:
		_oasis_trees_root.visible = true
	if _oasis_grass_mm != null:
		_oasis_grass_mm.visible = true
	if _oasis_flower_mm != null:
		_oasis_flower_mm.visible = true
	_apply_preset(2) # Transform dramatically into Starry Oasis Aurora!
	_play_fx(_wav_oasis, -2.5)
	if _speedrun_active:
		_speedrun_active = false
		if _speedrun_best < 0.0 or _speedrun_time < _speedrun_best:
			_speedrun_best = _speedrun_time
		_show_toast("🏆 绿洲复苏！速通完成：%.1fs（评级 %s）· 5 座湖泊蓄水、林海青草绽放！" % [_speedrun_time, _grade_for_time(_speedrun_time)])
	else:
		_show_toast("🌿 琉璃绿洲全面复苏！5 座碧湖蓄水 + 树木青草繁茂绽放 + 星河风环开启！")
	_save_progress()


func _grade_for_time(t: float) -> String:
	if t <= 95.0: return "S"
	if t <= 150.0: return "A"
	if t <= 220.0: return "B"
	return "C"


func _save_progress() -> void:
	WorldHub.record_mirage_progress(_optics.get_temple_solved_count(), _oasis_revived, _speedrun_best)


func _load_saved_progress() -> void:
	_speedrun_best = WorldHub.mirage_best_time


func start_speedrun() -> void:
	_optics.reset_all()
	_oasis_revived = false
	_oasis_revive_t = 0.0
	_oasis_target_y = OASIS_WATER_HIDDEN_Y
	_oasis_water.position.y = OASIS_WATER_HIDDEN_Y
	_sky_pillar.visible = false
	_firefly_particles.emitting = false
	_wind_ring_root.visible = false
	_temple_unlocked_t5 = false
	for ti in [1, 2, 3, 4]:
		if _grand_beams.has(ti):
			(_grand_beams[ti] as Node3D).visible = false
		var sm := _tower_seal_mats[ti - 1]
		sm.albedo_color = Color(0.38, 0.30, 0.22)
		sm.emission_energy_multiplier = 0.12
	for fm in _palm_frond_mats:
		fm.albedo_color = Color(0.56, 0.40, 0.20)
	for ln in _lotus_nodes:
		ln.visible = false
		ln.scale = Vector3.ONE * 0.001
	for lk_rec in _extra_lake_meshes:
		var lm := lk_rec["node"] as MeshInstance3D
		lm.visible = false
		lm.position.y = float(lk_rec["hidden_y"])
	for el_rec in _extra_lotuses:
		var en := el_rec["node"] as Node3D
		en.visible = false
		en.scale = Vector3.ONE * 0.001
	if _oasis_trees_root != null:
		_oasis_trees_root.visible = false
	for tr in _oasis_trees:
		(tr["node"] as Node3D).scale = Vector3.ONE * 0.001
	if _oasis_grass_mm != null:
		_oasis_grass_mm.visible = false
	if _oasis_flower_mm != null:
		_oasis_flower_mm.visible = false
	if _sand_mat != null:
		_sand_mat.set_shader_parameter("oasis_revive", 0.0)
	if _oasis_grass_mat != null:
		_oasis_grass_mat.set_shader_parameter("oasis_revive", 0.0)
	if _oasis_flower_mat != null:
		_oasis_flower_mat.set_shader_parameter("oasis_revive", 0.0)
	_speedrun_active = true
	_speedrun_time = 0.0
	_clear_all_trails()
	_apply_preset(0)
	_apply_viewpoint(0)
	_show_toast("⏱ 光脉速通挑战开始！点亮全部 5 座神殿唤醒绿洲（S 级 ≤ 95s）")
	_refresh_status()


# ---------- Main Simulation Loop ----------

func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

	if _speedrun_active and not WorldHub.is_menu_open() and not _menu_open:
		_speedrun_time += delta
		if _timer_lbl != null:
			_timer_lbl.visible = true
			_timer_lbl.text = "⏱ 速通计时  %.1fs" % _speedrun_time
	elif _timer_lbl != null and not _speedrun_active:
		_timer_lbl.visible = _speedrun_best > 0.0
		if _timer_lbl.visible:
			_timer_lbl.text = "最佳速通  %.1fs (%s)" % [_speedrun_best, _grade_for_time(_speedrun_best)]

	if _walker != null and not WorldHub.is_menu_open() and not _menu_open:
		_step_player(delta)
		_optics.step_dynamic(delta, _walker.world_pos)
		_update_nearby_interact()
		if _dust_particles != null:
			_dust_particles.position = _walker.world_pos + Vector3(0.0, 2.5, 0.0)

	_update_oasis_animation(delta)
	_update_fading_trails(delta)
	_update_wind_rings(delta)
	_update_camera(delta)
	_update_ambient_audio()


func _step_player(delta: float) -> void:
	var f_in := 0.0
	var r_in := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): f_in += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): f_in -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): r_in += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): r_in -= 1.0
	var want_jump := Input.is_key_pressed(KEY_SPACE)
	# R is a pure on-foot sprint toggle state (never triggers/boosts sandboard F!). Shift sprints on foot & boosts sandboard.
	var want_boost := Input.is_key_pressed(KEY_SHIFT)
	var want_run := want_boost or _sprint_toggle

	var cam_fwd := Vector3(-sin(_cam_yaw), 0.0, -cos(_cam_yaw))
	var cam_right := Vector3(cos(_cam_yaw), 0.0, -sin(_cam_yaw))
	var move_dir := (cam_fwd * f_in + cam_right * r_in)

	if _boarding:
		_step_sandboard(delta, f_in, r_in, want_jump, want_boost)
	else:
		_board_boosting = false
		_board_energy = minf(100.0, _board_energy + delta * 35.0)
		_walker.step_locomotion(delta, move_dir, want_run, want_jump, Callable(self, "_get_foot_support_y"), Callable(self, "_resolve_xz"), Callable(self, "_get_surface_kind"), Callable(self, "_get_ceiling_y"))
		var in_w := (_get_surface_kind(_walker.world_pos) == "water")
		if in_w and not _was_in_water:
			_walker.play_water_splash(0.85)
			_drop_water_ripple(_walker.world_pos, 1.15)
			_last_ripple_pos = _walker.world_pos
		elif in_w and Vector2(_walker.vel.x, _walker.vel.z).length() > 0.45 and _walker.world_pos.distance_to(_last_ripple_pos) > 0.65:
			_drop_water_ripple(_walker.world_pos, 0.68)
			_last_ripple_pos = _walker.world_pos
		_was_in_water = in_w
	_update_boost_hud()


func _set_boarding(enabled: bool) -> void:
	_boarding = enabled
	_board_boosting = false
	_walker.set_sandboarding(enabled)
	if enabled:
		_board_heading = _walker.facing_yaw
		_board_spd = maxf(8.0, Vector2(_walker.vel.x, _walker.vel.z).length() * 1.45)
		_board_vy = 0.0
		_board_air = false
		_mouse_steer_active = false
		_mouse_steer_val = 0.0
		_show_toast("⚡ 电动冲沙板启动！移动鼠标或 A/D 指引方向 · Shift 加速 · G 开关鼠标 · F 下板")
	else:
		_mouse_steer_active = false
		_mouse_steer_val = 0.0
		_walker.vel = Vector3(sin(_board_heading), 0.0, cos(_board_heading)) * minf(_board_spd, 4.0)
	_update_boost_hud()
	_refresh_status()


func _step_sandboard(delta: float, f_in: float, r_in: float, want_jump: bool, want_boost := false) -> void:
	var steer := -r_in
	var m_steer := 0.0
	if _mouse_steer_enabled and _mouse_steer_active and (not _orbit_drag) and absf(r_in) < 0.05 and (not _menu_open) and (not WorldHub.is_menu_open()):
		var vp_sz := get_viewport().get_visible_rect().size
		var nx := clampf((_mouse_steer_pos.x / maxf(vp_sz.x, 1.0) - 0.5) * 2.0, -1.0, 1.0)
		if absf(nx) > 0.08:
			var mag := pow((absf(nx) - 0.08) / 0.92, 1.25)
			m_steer = -signf(nx) * clampf(mag, 0.0, 1.0)
		steer = m_steer
	_mouse_steer_val = m_steer
	var drifting := absf(steer) > 0.25 and _board_spd > 5.5 and (not _board_air)
	_board_drift = lerpf(_board_drift, 1.0 if drifting else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	_board_heading += steer * delta * (2.10 if not _board_air else 1.30)
	if (not _orbit_drag) and (not _first_person) and _board_spd > 2.0 and _mouse_steer_enabled and _mouse_steer_active and absf(r_in) < 0.05:
		_cam_yaw = lerp_angle(_cam_yaw, _board_heading + PI, clampf(delta * 2.8, 0.0, 1.0))
	var fwd := Vector3(sin(_board_heading), 0.0, cos(_board_heading))
	var p := _walker.world_pos
	var h_cur := _get_ground_y(p)
	var h_ahead := _get_ground_y(p + fwd * 1.8)
	var slope := (h_cur - h_ahead) / 1.8 # Positive = downhill!

	# Electric Turbo Boost (Shift): surges powerfully even uphill/flat; drifts recharge energy fast!
	var can_boost := want_boost and _board_energy > (1.0 if _board_boosting else 10.0)
	_board_boosting = can_boost
	if _board_boosting:
		_board_energy = maxf(0.0, _board_energy - delta * 22.0)
	else:
		var regen := 32.0 + (26.0 if drifting else 0.0)
		_board_energy = minf(100.0, _board_energy + delta * regen)

	var max_spd := 27.5 if _board_boosting else 18.8
	var thrust := (26.5 if _board_boosting else 0.0) + maxf(f_in, 0.0) * 11.5 + minf(f_in, 0.0) * 14.0
	var accel := slope * 15.0 + thrust
	var drag := 0.56 if _get_surface_kind(p) == "sand" else 0.95
	if _board_boosting:
		drag *= 0.45
	_board_spd = clampf(_board_spd + accel * delta - _board_spd * drag * delta * 0.44, 0.0, max_spd)
	if not _board_boosting and absf(f_in) < 0.05 and slope < 0.02:
		_board_spd = maxf(0.0, _board_spd - delta * 2.6)
	if _wind_boost_cd > 0.0:
		_wind_boost_cd -= delta

	var next_p := p + fwd * _board_spd * delta
	next_p = _resolve_xz(next_p, SandWalker.BODY_RADIUS)
	var surf_k := _get_surface_kind(next_p)
	var on_water := (surf_k == "water")
	var gy := _get_board_support_y(next_p)

	if want_jump and not _board_air:
		_board_vy = 7.6 + _board_spd * 0.14
		_board_air = true
	if _board_air:
		_board_vy -= 15.8 * delta
		next_p.y += _board_vy * delta
		var cy := _get_ceiling_y(next_p)
		if next_p.y > cy:
			next_p.y = cy
			_board_vy = minf(_board_vy, 0.0)
		if next_p.y <= gy:
			next_p.y = gy
			if on_water and _board_vy < -2.2:
				_walker.play_water_splash(clampf(absf(_board_vy) / 10.0, 0.6, 1.2))
				_drop_water_ripple(next_p, 1.55)
				_last_ripple_pos = next_p
			_board_vy = 0.0
			_board_air = false
	else:
		if gy < next_p.y - 0.65 and _board_spd > 9.0:
			_board_air = true
			_board_vy = clampf(_board_spd * 0.18, 1.4, 4.2)
		else:
			next_p.y = gy

	var active_on_water := on_water and (not _board_air)
	if active_on_water and not _was_in_water:
		_walker.play_water_splash(clampf(_board_spd / 16.0, 0.65, 1.25))
		_drop_water_ripple(next_p, 1.45)
		_last_ripple_pos = next_p
	_was_in_water = active_on_water

	# 5-point terrain/water tangent sampling (front/back + left/right board edges) so drifting never clips!
	var right_v := Vector3(cos(_board_heading), 0.0, -sin(_board_heading))
	var h_f := _get_board_support_y(next_p + fwd * 0.85)
	var h_b := _get_board_support_y(next_p - fwd * 0.85)
	var h_l := _get_board_support_y(next_p - right_v * 0.34)
	var h_r := _get_board_support_y(next_p + right_v * 0.34)
	var hover_lift := maxf(0.09, maxf(maxf(h_f, h_b), maxf(h_l, h_r)) - gy + 0.08)
	var pitch_rad := clampf(atan2(h_b - h_f, 1.70), -0.45, 0.45) if not _board_air else clampf(-_board_vy * 0.04, -0.35, 0.35)

	_walker.world_pos = next_p
	_walker.facing_yaw = _board_heading
	_walker.grounded = not _board_air
	_walker.update_sandboard_visual(delta, _board_spd, steer, pitch_rad, _board_air, gy, hover_lift, _board_boosting, active_on_water)

	# Leave carved sand wake OR sparkling concentric water ripple rings + white hydrofoil foam!
	if not _board_air and _board_spd > 2.2:
		if active_on_water:
			if next_p.distance_to(_last_ripple_pos) > 1.45:
				_drop_water_ripple(next_p, lerpf(0.75, 1.18, clampf(_board_spd / 22.0, 0.0, 1.0)))
				_last_ripple_pos = next_p
			if next_p.distance_to(_last_energy_pos) > 0.65:
				_drop_energy_trail(next_p - fwd * 0.55, _board_heading, _walker.board_drift_slip)
				_last_energy_pos = next_p
		else:
			if surf_k == "sand" and next_p.distance_to(_last_trail_pos) > 0.72:
				_drop_sand_trail(next_p, _board_heading + _walker.board_drift_slip * 0.5)
				_last_trail_pos = next_p
			if (_board_boosting or drifting) and next_p.distance_to(_last_energy_pos) > 0.65:
				var tail_p := next_p - fwd * 0.55
				_drop_energy_trail(tail_p, _board_heading, _walker.board_drift_slip)
				_last_energy_pos = next_p


func _update_boost_hud() -> void:
	if _boost_panel == null:
		return
	var hud_vis := _boarding and (not _menu_open) and (not WorldHub.is_menu_open())
	_boost_panel.visible = hud_vis
	if _mouse_steer_reticle != null:
		var ret_vis := hud_vis and _mouse_steer_enabled and _mouse_steer_active and (not _orbit_drag)
		_mouse_steer_reticle.visible = ret_vis
		if ret_vis:
			_mouse_steer_reticle.position = _mouse_steer_pos - _mouse_steer_reticle.size * 0.5
			_mouse_steer_reticle.steer_val = _mouse_steer_val
			_mouse_steer_reticle.boost_on = _board_boosting
			_mouse_steer_reticle.queue_redraw()
	if not _boost_panel.visible:
		return
	var state_s := "⚡ 涡轮加速中!" if _board_boosting else ("🌀 甩尾充能中" if _board_drift > 0.4 else ("🖱 鼠标引导中" if (_mouse_steer_enabled and _mouse_steer_active) else "⚡ Shift 电动加速"))
	_boost_lbl.text = "%s  ·  %.1f m/s" % [state_s, _board_spd]
	_boost_fill.size.x = 280.0 * clampf(_board_energy / 100.0, 0.0, 1.0)
	_boost_fill.color = Color(0.32, 1.0, 0.96) if _board_boosting else Color(0.98, 0.80, 0.32)


func _update_oasis_animation(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _oasis_water_mat != null:
		_oasis_water_mat.set_shader_parameter("time_s", t)
	for lk_rec in _extra_lake_meshes:
		(lk_rec["mat"] as ShaderMaterial).set_shader_parameter("time_s", t)
	if _oasis_grass_mat != null:
		_oasis_grass_mat.set_shader_parameter("time_s", t)
	if _oasis_flower_mat != null:
		_oasis_flower_mat.set_shader_parameter("time_s", t)
	if _oasis_revived:
		_oasis_revive_t = minf(_oasis_revive_t + delta / 4.2, 1.0)
		var ease_t := 1.0 - pow(1.0 - _oasis_revive_t, 3.0)
		_oasis_water.position.y = lerpf(OASIS_WATER_HIDDEN_Y, OASIS_WATER_FULL_Y, ease_t)
		if _sand_mat != null:
			_sand_mat.set_shader_parameter("oasis_revive", ease_t)
		if _oasis_grass_mat != null:
			_oasis_grass_mat.set_shader_parameter("oasis_revive", ease_t)
		if _oasis_flower_mat != null:
			_oasis_flower_mat.set_shader_parameter("oasis_revive", ease_t)
		# Fill all 4 outer satellite oasis lakes smoothly!
		for lk_rec2 in _extra_lake_meshes:
			var lnode2 := lk_rec2["node"] as MeshInstance3D
			lnode2.position.y = lerpf(float(lk_rec2["hidden_y"]), float(lk_rec2["water_y"]), ease_t)
		# Bloom floating lotus blossoms on the 4 satellite lakes!
		for el_rec in _extra_lotuses:
			var en := el_rec["node"] as Node3D
			var lk_d: Dictionary = _extra_lake_meshes[int(el_rec["lake_idx"])]
			var es := lerpf(0.01, 1.0, clampf((_oasis_revive_t - 0.25) / 0.55, 0.0, 1.0))
			en.scale = Vector3.ONE * es
			en.position.y = (lk_d["node"] as MeshInstance3D).position.y + 0.04 + sin(t * 2.0 + float(el_rec["phase"])) * 0.04
		# Sprout ~48 oasis palms & acacia canopy trees in an outward wave with gentle elastic spring!
		for tr in _oasis_trees:
			var tn := tr["node"] as Node3D
			var prog := clampf((_oasis_revive_t - float(tr["delay"])) / 0.48, 0.0, 1.0)
			var pop := prog * (1.0 + sin(prog * PI) * 0.14)
			var ts := float(tr["target_s"]) * maxf(0.001, pop)
			tn.scale = Vector3(ts, ts * lerpf(0.45, 1.0, prog), ts)
			tn.rotation.z = sin(t * 1.15 + float(tr["phase"])) * 0.025 * prog
		# Palm trees burst from dry brown to lush oasis emerald!
		var dry_c := Color(0.56, 0.40, 0.20)
		var lush_c := Color(0.16, 0.64, 0.26)
		for i in range(_palm_frond_mats.size()):
			_palm_frond_mats[i].albedo_color = dry_c.lerp(lush_c, ease_t)
			var cr := _palm_crowns[i]
			cr.rotation.z = sin(t * 1.4 + float(i)) * 0.055
		# Glowing lotus blossoms unfurl atop the lagoon!
		for i in range(_lotus_nodes.size()):
			var ln := _lotus_nodes[i]
			var s := lerpf(0.01, 1.0, clampf((_oasis_revive_t - float(i) * 0.025) / 0.55, 0.0, 1.0))
			ln.scale = Vector3.ONE * s
			ln.position.y = _oasis_water.position.y + 0.04 + sin(t * 2.1 + float(i)) * 0.04
	elif absf(_oasis_water.position.y - _oasis_target_y) > 0.01:
		_oasis_water.position.y = move_toward(_oasis_water.position.y, _oasis_target_y, delta * 2.0)


func _update_wind_rings(delta: float) -> void:
	if not _oasis_revived or _wind_ring_root == null or not _wind_ring_root.visible:
		return
	var t := Time.get_ticks_msec() * 0.001
	if _wind_ring_shader_mat != null:
		_wind_ring_shader_mat.set_shader_parameter("time_s", t)
	for i in range(_wind_rings.size()):
		var wr: Dictionary = _wind_rings[i]
		var spin_n := wr.get("spin") as Node3D
		if spin_n != null:
			spin_n.rotation.z = t * 1.35 + float(i) * 0.5
		var rn := wr["node"] as Node3D
		var p_amt := float(wr.get("pulse", 0.0))
		if p_amt > 0.0:
			p_amt = maxf(0.0, p_amt - delta * 2.5)
			wr["pulse"] = p_amt
			rn.scale = Vector3.ONE * (1.0 + sin(p_amt * PI) * 0.18)
		else:
			rn.scale = Vector3.ONE
		var cd := float(wr["cd"])
		if cd > 0.0:
			wr["cd"] = maxf(0.0, cd - delta)
			continue
		var rp: Vector3 = wr["pos"]
		if _walker.world_pos.distance_to(rp) < 4.0:
			wr["cd"] = 4.0
			wr["pulse"] = 1.0
			if not _boarding:
				_set_boarding(true)
			_board_spd = minf(_board_spd + 9.5, 27.5)
			_board_energy = minf(100.0, _board_energy + 65.0)
			_wind_boost_cd = 1.6
			_play_fx(_wav_ring, -5.0)
			_show_toast("💨 风涡推进门加速！冲沙极速 %.0f m/s" % _board_spd)


# ---------- Proximity Interactions (Mirror Rotate, Portable Filter, Portal) ----------

func _update_nearby_interact() -> void:
	_nearby_info = {}
	_selected_node_id = ""
	var wp := _walker.world_pos

	# 1. WorldHub Portal Kiosk
	if wp.distance_to(PORTAL_POS) < 2.8:
		_nearby_info = {"type": "portal", "label": "E · " + WorldHub.get_portal_prompt("mirage")}
	else:
		# 2. Empty valid socket if carrying a portable filter!
		if _optics.carried_id != "":
			for sid in _optics.sockets:
				var sock: Dictionary = _optics.sockets[sid]
				if String(sock["occupied_id"]) == "" and wp.distance_to(sock["pos"]) < 2.8:
					_nearby_info = {"type": "place_socket", "id": sid, "label": "安放琉璃滤色柱到发光石槽 (E)"}
					break
		# 3. Closest rotatable or portable optic node
		if _nearby_info.is_empty():
			var best_d := 3.6
			for id in _optics.node_order:
				var d: Dictionary = _optics.nodes[id]
				if bool(d["carried"]):
					continue
				if not bool(d["rotatable"]) and not bool(d["portable"]):
					continue
				var dist := wp.distance_to(d["pos"])
				if dist < best_d:
					best_d = dist
					_selected_node_id = id
					var typ := String(d["type"])
					var tid_p := int(d["temple_id"])
					var pfx := "【第 %d 殿】" % tid_p if tid_p > 0 else ""
					if bool(d["portable"]):
						_nearby_info = {"type": "pickup", "id": id, "label": "%s拾取「%s滤色柱」 (E) · 或 Q/T 旋转" % [pfx, MirageOptics.color_label(String(d["filter_color"]))]}
					elif typ == "elevator_mirror":
						_nearby_info = {"type": "pitch", "id": id, "label": "%s切换仰角（当前 %.0f°）(E/Z) · Q/T 转向" % [pfx, float(d["pitch_deg"])]}
					else:
						_nearby_info = {"type": "optic", "id": id, "label": "%sQ / T 或滚轮 旋转「%s」（%.0f°）" % [pfx, _node_cn_name(typ), float(d["yaw_deg"])]}

	if _prompt_btn != null:
		_prompt_btn.visible = (not _nearby_info.is_empty()) and (not _menu_open) and (not WorldHub.is_menu_open())
		if _prompt_btn.visible:
			_prompt_btn.text = String(_nearby_info["label"])
	if _rotate_bar != null:
		_rotate_bar.visible = (_selected_node_id != "") and (not _menu_open) and (not WorldHub.is_menu_open())
		if _rotate_bar.visible:
			var d2: Dictionary = _optics.nodes[_selected_node_id]
			var sn := " · ✓ 已吸附" if bool(d2["snapped_out"]) else ""
			var pit_s := " · 仰角 %.0f°" % float(d2["pitch_deg"]) if String(d2["type"]) == "elevator_mirror" else ""
			_rotate_lbl.text = "%s  偏航 %.0f°%s%s" % [_node_cn_name(String(d2["type"])), float(d2["yaw_deg"]), pit_s, sn]


func _node_cn_name(typ: String) -> String:
	match typ:
		"mirror": return "青铜反射镜"
		"splitter": return "水晶分光棱镜"
		"filter": return "琉璃滤色柱"
		"mixer": return "混色水晶"
		"elevator_mirror": return "升降聚光台"
		_: return "光学器"


func _trigger_interact() -> void:
	if WorldHub.is_menu_open() or _nearby_info.is_empty():
		return
	match String(_nearby_info.get("type", "")):
		"portal":
			WorldHub.open_selector("mirage", _walker.active_id, _sfx_on, _bgm_on)
		"pickup":
			var id := String(_nearby_info["id"])
			var d: Dictionary = _optics.nodes[id]
			var fk := String(d["filter_color"])
			if _optics.pickup_node(id):
				_walker.set_carrying_filter(fk, MirageOptics.color_value(fk))
				_play_fx(_wav_rotate, -6.0)
				_show_toast("已拾取「%s滤色柱」，送到发光蓝色石槽旁按 E 放下！" % MirageOptics.color_label(fk))
		"place_socket":
			var sid := String(_nearby_info["id"])
			if _optics.place_carried_in_socket(sid):
				_walker.set_carrying_filter("")
				_play_fx(_wav_snap, -5.0)
				_show_toast("滤色柱稳稳嵌入石槽！光路已接通~")
		"pitch":
			var pid := String(_nearby_info["id"])
			if _optics.cycle_pitch(pid):
				_play_fx(_wav_rotate, -6.0)
				var pd: Dictionary = _optics.nodes[pid]
				_show_toast("升降聚光台仰角已调整为 %.0f°！" % float(pd["pitch_deg"]))
		"optic":
			_rotate_selected(15.0)


func _rotate_selected(delta_deg: float) -> void:
	if _selected_node_id == "":
		return
	if _optics.rotate_node(_selected_node_id, delta_deg):
		_play_fx(_wav_rotate, -9.0)
		_refresh_status()


# ---------- Camera & Input ----------

func _setup_camera() -> void:
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.far = 620.0
	add_child(_cam)


func _update_camera(delta: float) -> void:
	if _cam == null or _walker == null or _cam_override:
		return
	var target := _walker.world_pos + Vector3(0.0, 1.52, 0.0)
	if _first_person:
		_cam.global_position = target
		var look_d := Vector3(-sin(_cam_yaw) * cos(_cam_pitch), -sin(_cam_pitch), -cos(_cam_yaw) * cos(_cam_pitch))
		_cam.look_at(target + look_d * 10.0, Vector3.UP)
		return
	var eff_dist := _cam_dist + (minf(_board_spd * 0.14, 2.8) if _boarding else 0.0)
	var off := Vector3(sin(_cam_yaw) * cos(_cam_pitch), sin(_cam_pitch), cos(_cam_yaw) * cos(_cam_pitch)) * eff_dist
	var desired := target + off
	desired.y = maxf(desired.y, maxf(_get_ground_y(desired), _water_surface_at(desired.x, desired.z)) + 0.85)
	# Camera anti-clipping: pull forward if solid blocker pylon or tower interrupts target->desired ray!
	var cam_vec := desired - target
	var cam_len := cam_vec.length()
	if cam_len > 0.4:
		var cam_dir := cam_vec / cam_len
		var best_t := cam_len
		for bl in _solid_boxes:
			var t := MirageOptics.ray_aabb_t(target, cam_dir, bl, best_t)
			if t >= 0.0 and t < best_t:
				best_t = maxf(0.8, t - 0.35)
		desired = target + cam_dir * best_t
		desired.y = maxf(desired.y, maxf(_get_ground_y(desired), _water_surface_at(desired.x, desired.z)) + 0.72)
	# Dynamic speed FOV surge during electric turbo boost!
	var want_fov := 58.0 + (clampf((_board_spd - 8.0) / 18.0, 0.0, 1.0) * 12.5 if _boarding else 0.0)
	_cam.fov = lerpf(_cam.fov, want_fov, clampf(delta * 7.5, 0.0, 1.0))
	_cam.global_position = _cam.global_position.lerp(desired, clampf(delta * 10.5, 0.0, 1.0))
	_cam.look_at(target, Vector3.UP)


func _apply_viewpoint(idx: int) -> void:
	_cam_override = false
	_vp_idx = posmod(idx, VIEWPOINTS.size())
	var vp: Dictionary = VIEWPOINTS[_vp_idx]
	if _boarding:
		_set_boarding(false)
	var vpos: Vector3 = vp["pos"]
	vpos.y = _get_ground_y(vpos)
	_walker.place_at(vpos, float(vp["yaw"]))
	_cam_yaw = float(vp["cam_yaw"])
	_cam_pitch = float(vp["pitch"])
	_cam_dist = float(vp["dist"])
	_refresh_status()


func _unhandled_input(event: InputEvent) -> void:
	if WorldHub.is_menu_open():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbit_drag = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if _selected_node_id != "":
				_rotate_selected(15.0)
			else:
				_cam_dist = maxf(3.2, _cam_dist - 0.7)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if _selected_node_id != "":
				_rotate_selected(-15.0)
			else:
				_cam_dist = minf(22.0, _cam_dist + 0.7)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _orbit_drag:
			_cam_yaw -= mm.relative.x * 0.0055
			_cam_pitch = clampf(_cam_pitch + mm.relative.y * 0.0045, -0.18, 0.92)
		elif _boarding and _mouse_steer_enabled:
			var vp_sz := get_viewport().get_visible_rect().size
			if mm.position.y >= 132.0 and mm.position.y <= vp_sz.y - 54.0:
				_mouse_steer_pos = mm.position
				_mouse_steer_active = true
			else:
				_mouse_steer_active = false
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		match kc:
			KEY_1: _apply_preset(0)
			KEY_2: _apply_preset(1)
			KEY_3: _apply_preset(2)
			KEY_Q: _rotate_selected(-15.0)
			KEY_T: _rotate_selected(15.0)
			KEY_R:
				_sprint_toggle = not _sprint_toggle
				_refresh_status()
				_show_toast("🏃 奔跑模式：已开启（再按 R 切回步行）" if _sprint_toggle else "🚶 奔跑模式：已关闭")
			KEY_Z:
				if _selected_node_id != "" and _optics.cycle_pitch(_selected_node_id):
					_play_fx(_wav_rotate, -6.0)
			KEY_E: _trigger_interact()
			KEY_F: _set_boarding(not _boarding)
			KEY_G:
				_mouse_steer_enabled = not _mouse_steer_enabled
				if not _mouse_steer_enabled:
					_mouse_steer_active = false
					_mouse_steer_val = 0.0
				_show_toast("🖱 滑板鼠标引导：已开启（移动鼠标控制方向）" if _mouse_steer_enabled else "⌨ 滑板鼠标引导：已关闭（纯 A/D 转向）")
			KEY_H:
				var msg := _optics.show_sundial_hint(_walker.world_pos)
				_play_fx(_wav_hint, -8.0)
				_show_toast("🧭 " + msg)
			KEY_V: _apply_viewpoint(_vp_idx + 1)
			KEY_C:
				_first_person = not _first_person
				_walker.set_first_person(_first_person)
			KEY_TAB: _walker.cycle_character()
			KEY_M:
				_sfx_on = not _sfx_on
				_walker.set_sfx_enabled(_sfx_on)
				_refresh_status()
			KEY_B:
				_bgm_on = not _bgm_on
				if _bgm_on and _bgm_player != null:
					_bgm_player.play()
				elif _bgm_player != null:
					_bgm_player.stop()
				_refresh_status()
			KEY_ESCAPE:
				if _menu_open:
					_menu_open = false
					_menu_dim.visible = false


# ---------- Procedural Desert Audio & BGM ----------

func _init_audio() -> void:
	_fx_player = AudioStreamPlayer.new()
	_fx_player.volume_db = -6.0
	add_child(_fx_player)
	_wind_player = AudioStreamPlayer.new()
	_wind_player.volume_db = -22.0
	_wind_player.stream = _bake_desert_wind_loop()
	add_child(_wind_player)
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -14.0
	_bgm_player.stream = _bake_desert_bgm()
	add_child(_bgm_player)
	_wav_rotate = _bake_stone_scrape()
	_wav_snap = _bake_chime_chord([587.33, 880.0, 1174.66], 0.55)
	_wav_temple = _bake_chime_chord([293.66, 440.0, 587.33, 880.0, 1174.66], 1.45)
	_wav_oasis = _bake_oasis_chord()
	_wav_ring = _bake_chime_chord([659.25, 987.77, 1318.5], 0.42)
	_wav_hint = _bake_chime_chord([523.25, 783.99], 0.35)


func _update_ambient_audio() -> void:
	if _wind_player == null:
		return
	if not _sfx_on:
		if _wind_player.playing:
			_wind_player.stop()
		return
	if not _wind_player.playing:
		_wind_player.play()
	_wind_player.volume_db = -18.0 if _boarding else -25.0


func _play_fx(st: AudioStreamWAV, db := -6.0) -> void:
	if not _sfx_on or _fx_player == null or st == null:
		return
	_fx_player.stream = st
	_fx_player.volume_db = db
	_fx_player.play()


func _bake_desert_wind_loop() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 2.5)
	var d := PackedByteArray(); d.resize(n * 2)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 4421
	for i in range(n):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.06)
		var gust := 0.55 + 0.45 * sin(t * TAU * 0.4)
		var iv := int(clampf(lp * gust * 0.42, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n; w.data = d
	return w


func _bake_stone_scrape() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.16)
	var d := PackedByteArray(); d.resize(n * 2)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 5511
	for i in range(n):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.24)
		var v := (lp * 0.6 + sin(t * TAU * 125.0) * 0.4) * exp(-t * 24.0) * 0.52
		var iv := int(clampf(v, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = d
	return w


func _bake_chime_chord(freqs: Array, dur: float) -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * dur)
	var d := PackedByteArray(); d.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(sr)
		var v := 0.0
		for fi in range(freqs.size()):
			var f := float(freqs[fi])
			var t0 := float(fi) * 0.055
			if t > t0:
				var dt := t - t0
				v += sin(dt * TAU * f) * exp(-dt * 4.2) * (0.24 / sqrt(float(freqs.size())))
		var iv := int(clampf(v, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = d
	return w


func _bake_oasis_chord() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 2.4)
	var d := PackedByteArray(); d.resize(n * 2)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 8181
	var notes := [261.63, 329.63, 392.00, 523.25, 659.25, 783.99, 1046.5]
	for i in range(n):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.16)
		var water := lp * sin(minf(t / 2.2, 1.0) * PI) * 0.24
		var v := water
		for ni in range(notes.size()):
			var t0 := float(ni) * 0.09
			if t > t0:
				var dt := t - t0
				v += sin(dt * TAU * float(notes[ni])) * exp(-dt * 2.1) * 0.14
		var iv := int(clampf(v, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = d
	return w


func _bake_desert_bgm() -> AudioStreamWAV:
	# Gentle Phrygian desert harp/pad loop
	var sr := 22050
	var dur := 8.0
	var n := int(sr * dur)
	var d := PackedByteArray(); d.resize(n * 2)
	var scale_f := [293.66, 311.13, 369.99, 392.00, 440.00, 466.16, 587.33]
	for i in range(n):
		var t := float(i) / float(sr)
		var pad := (sin(t * TAU * 146.83) + sin(t * TAU * 220.0) * 0.6) * 0.08 * (0.7 + 0.3 * sin(t * TAU / dur))
		var beat := int(floorf(t * 2.0))
		var bt := fposmod(t, 0.5)
		var note := float(scale_f[(beat * 3 + 1) % scale_f.size()])
		var pluck := sin(bt * TAU * note) * exp(-bt * 6.0) * 0.14
		var iv := int(clampf(pad + pluck, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n; w.data = d
	return w


# ---------- Clean Desert Gold HUD ----------

func _style(bg: Color, border: Color, bw := 1, rad := 12, px := 14, py := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border
	s.set_border_width_all(bw); s.set_corner_radius_all(rad)
	s.content_margin_left = px; s.content_margin_right = px
	s.content_margin_top = py; s.content_margin_bottom = py
	return s


func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	# Top-left status pill (big, readable!)
	var top_p := PanelContainer.new()
	top_p.position = Vector2(18, 12)
	top_p.add_theme_stylebox_override("panel", _style(Color(0.10, 0.07, 0.04, 0.84), Color(0.96, 0.78, 0.36, 0.72), 2, 14, 18, 9))
	cl.add_child(top_p)
	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 19)
	_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	top_p.add_child(_status_lbl)

	# Enlarged clickable ①-⑤ Temple Number Progress Strip right below top-left status pill!
	var t_row := HBoxContainer.new()
	t_row.position = Vector2(18, 68)
	t_row.add_theme_constant_override("separation", 8)
	cl.add_child(t_row)
	var vp_for_temple := [0, 1, 2, 3, 4, 0] # temple_id 1..4 -> viewpoint 1..4, temple 5 -> viewpoint 0
	var temple_ids: Array[int] = [1, 2, 3, 4, 5]
	for tid in temple_ids:
		var cb_t := Button.new()
		cb_t.focus_mode = Control.FOCUS_NONE
		cb_t.text = "%d %s" % [tid, TEMPLE_SHORT_NAMES[tid]]
		cb_t.custom_minimum_size = Vector2(0, 46)
		cb_t.add_theme_font_size_override("font_size", 19)
		cb_t.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80))
		cb_t.add_theme_stylebox_override("normal", _style(Color(0.10, 0.07, 0.04, 0.84), Color(0.88, 0.72, 0.40, 0.62), 2, 14, 16, 7))
		cb_t.add_theme_stylebox_override("hover", _style(Color(0.22, 0.15, 0.06, 0.96), Color(1.0, 0.88, 0.48), 2, 14, 16, 7))
		var target_vp := int(vp_for_temple[tid])
		cb_t.pressed.connect(func() -> void: _apply_viewpoint(target_vp))
		t_row.add_child(cb_t)
		_temple_chips[tid] = cb_t

	# Speedrun Timer pill (pushed cleanly below Row 2!)
	_timer_lbl = Label.new()
	_timer_lbl.position = Vector2(22, 126)
	_timer_lbl.add_theme_font_size_override("font_size", 20)
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	_timer_lbl.visible = false
	cl.add_child(_timer_lbl)

	# Top-right TWO-ROW toolbar so every button gets BIG 21px bold text with ZERO overlap at 1360×800!
	var bar_v := VBoxContainer.new()
	bar_v.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar_v.offset_left = -640; bar_v.offset_right = -18; bar_v.offset_top = 12; bar_v.offset_bottom = 122
	bar_v.add_theme_constant_override("separation", 8)
	cl.add_child(bar_v)

	var bar1 := HBoxContainer.new()
	bar1.alignment = BoxContainer.ALIGNMENT_END
	bar1.add_theme_constant_override("separation", 8)
	bar_v.add_child(bar1)
	for i in range(PRESETS.size()):
		var b := _mini_btn("%d %s" % [i + 1, String(PRESETS[i]["name"])])
		var idx := i
		b.pressed.connect(func() -> void: _apply_preset(idx))
		bar1.add_child(b)

	var bar2 := HBoxContainer.new()
	bar2.alignment = BoxContainer.ALIGNMENT_END
	bar2.add_theme_constant_override("separation", 8)
	bar_v.add_child(bar2)
	_hint_btn = _mini_btn("🧭 指引 (H)")
	_hint_btn.pressed.connect(func() -> void:
		_show_toast("🧭 " + _optics.show_sundial_hint(_walker.world_pos))
		_play_fx(_wav_hint, -8.0)
	)
	bar2.add_child(_hint_btn)
	var p_btn := _mini_btn("✦ 传送门")
	p_btn.pressed.connect(func() -> void: WorldHub.open_selector("mirage", _walker.active_id, _sfx_on, _bgm_on))
	bar2.add_child(p_btn)
	var v_btn := _mini_btn("神殿跳转 (V)")
	v_btn.pressed.connect(func() -> void: _apply_viewpoint(_vp_idx + 1))
	bar2.add_child(v_btn)
	var m_btn := _mini_btn("菜单")
	m_btn.pressed.connect(func() -> void: _menu_open = not _menu_open; _menu_dim.visible = _menu_open)
	bar2.add_child(m_btn)

	# Bottom-center rotate helper chip (big, readable!)
	_rotate_bar = PanelContainer.new()
	_rotate_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_rotate_bar.offset_left = -330; _rotate_bar.offset_right = 330
	_rotate_bar.offset_top = -196; _rotate_bar.offset_bottom = -134
	_rotate_bar.add_theme_stylebox_override("panel", _style(Color(0.10, 0.08, 0.04, 0.90), Color(0.98, 0.80, 0.36, 0.84), 2, 18, 18, 8))
	_rotate_bar.visible = false
	cl.add_child(_rotate_bar)
	var rhb := HBoxContainer.new()
	rhb.alignment = BoxContainer.ALIGNMENT_CENTER
	rhb.add_theme_constant_override("separation", 14)
	_rotate_bar.add_child(rhb)
	var qb := _mini_btn("◀ Q -15°")
	qb.pressed.connect(func() -> void: _rotate_selected(-15.0))
	rhb.add_child(qb)
	_rotate_lbl = Label.new()
	_rotate_lbl.add_theme_font_size_override("font_size", 19)
	_rotate_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	rhb.add_child(_rotate_lbl)
	var rb := _mini_btn("T +15° ▶")
	rb.pressed.connect(func() -> void: _rotate_selected(15.0))
	rhb.add_child(rb)

	# Bottom-center BIG bold E-interact button
	_prompt_btn = Button.new()
	_prompt_btn.focus_mode = Control.FOCUS_NONE
	_prompt_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_btn.offset_left = -320; _prompt_btn.offset_right = 320
	_prompt_btn.offset_top = -124; _prompt_btn.offset_bottom = -58
	_prompt_btn.add_theme_font_size_override("font_size", 22)
	_prompt_btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	_prompt_btn.add_theme_stylebox_override("normal", _style(Color(0.14, 0.09, 0.04, 0.92), Color(0.98, 0.80, 0.36, 0.95), 2, 30, 24, 10))
	_prompt_btn.add_theme_stylebox_override("hover", _style(Color(0.24, 0.16, 0.06, 0.98), Color(1.0, 0.90, 0.56, 1.0), 2, 30, 24, 10))
	_prompt_btn.pressed.connect(_trigger_interact)
	_prompt_btn.visible = false
	cl.add_child(_prompt_btn)

	# Toast banner (placed cleanly below both top rows!)
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -400; _toast_panel.offset_right = 400; _toast_panel.offset_top = 132; _toast_panel.offset_bottom = 188
	_toast_panel.add_theme_stylebox_override("panel", _style(Color(0.12, 0.08, 0.04, 0.94), Color(0.98, 0.80, 0.36, 0.90), 2, 16, 22, 10))
	_toast_panel.visible = false
	cl.add_child(_toast_panel)
	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 20)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_toast_panel.add_child(_toast_lbl)

	# Electric Boost Energy Meter (bottom-right, big!)
	_boost_panel = PanelContainer.new()
	_boost_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_boost_panel.offset_left = -336; _boost_panel.offset_right = -18
	_boost_panel.offset_top = -132; _boost_panel.offset_bottom = -56
	_boost_panel.add_theme_stylebox_override("panel", _style(Color(0.06, 0.10, 0.14, 0.92), Color(0.28, 0.92, 0.98, 0.90), 2, 16, 16, 10))
	_boost_panel.visible = false
	cl.add_child(_boost_panel)
	var bvb := VBoxContainer.new(); bvb.add_theme_constant_override("separation", 7)
	_boost_panel.add_child(bvb)
	_boost_lbl = Label.new()
	_boost_lbl.text = "⚡ Shift 电动加速 · 0.0 m/s"
	_boost_lbl.add_theme_font_size_override("font_size", 18)
	_boost_lbl.add_theme_color_override("font_color", Color(0.86, 0.98, 1.0))
	bvb.add_child(_boost_lbl)
	var track_bg := ColorRect.new()
	track_bg.custom_minimum_size = Vector2(280, 14)
	track_bg.color = Color(0.12, 0.16, 0.22, 0.95)
	bvb.add_child(track_bg)
	_boost_fill = ColorRect.new()
	_boost_fill.custom_minimum_size = Vector2(280, 14)
	_boost_fill.size = Vector2(280, 14)
	_boost_fill.color = Color(0.32, 1.0, 0.96)
	track_bg.add_child(_boost_fill)

	# Mouse-guided sandboard directional reticle (non-blocking overlay)
	_mouse_steer_reticle = MouseSteerReticle.new()
	_mouse_steer_reticle.size = Vector2(96, 96)
	_mouse_steer_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mouse_steer_reticle.visible = false
	cl.add_child(_mouse_steer_reticle)

	# Bottom compact key hint pill (big, crisp!)
	var fp := PanelContainer.new()
	fp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	fp.offset_left = -630; fp.offset_right = 630; fp.offset_top = -46; fp.offset_bottom = -6
	fp.add_theme_stylebox_override("panel", _style(Color(0.08, 0.06, 0.03, 0.78), Color(0.94, 0.80, 0.48, 0.38), 1, 14, 18, 5))
	cl.add_child(fp)
	var foot := Label.new()
	foot.text = "WASD 移动 · R 切换奔跑 · F 冲沙板(鼠标/A/D导向·Shift加速·G开关鼠标) · Q/T/滚轮 转镜 · E 交互 · C 视角 · H 指引 · Tab 换人"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 16)
	foot.add_theme_color_override("font_color", Color(1.0, 0.95, 0.86, 0.98))
	fp.add_child(foot)

	# Quick menu modal (Viewpoints + Speedrun Challenge Reset!)
	_menu_dim = ColorRect.new(); _menu_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_dim.color = Color(0.04, 0.03, 0.02, 0.68); _menu_dim.visible = false; cl.add_child(_menu_dim)
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); _menu_dim.add_child(cc)
	var mp := PanelContainer.new()
	mp.add_theme_stylebox_override("panel", _style(Color(0.12, 0.08, 0.04, 0.96), Color(0.94, 0.78, 0.42), 2, 18, 28, 22))
	cc.add_child(mp)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 12); mp.add_child(vb)
	var mt := Label.new(); mt.text = "琉璃沙海 · 神殿快捷菜单"; mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mt.add_theme_font_size_override("font_size", 26); mt.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78)); vb.add_child(mt)
	var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); vb.add_child(g)
	for vi in range(VIEWPOINTS.size()):
		var b := _mini_btn(String(VIEWPOINTS[vi]["label"])); b.custom_minimum_size = Vector2(180, 52)
		var v_id := vi
		b.pressed.connect(func() -> void: _menu_open = false; _menu_dim.visible = false; _apply_viewpoint(v_id))
		g.add_child(b)
	var sr_btn := _mini_btn("⏱ 一键重置 5 殿并开启光脉速通挑战")
	sr_btn.custom_minimum_size = Vector2(560, 54)
	sr_btn.pressed.connect(func() -> void: _menu_open = false; _menu_dim.visible = false; start_speedrun())
	vb.add_child(sr_btn)
	var hub_btn := _mini_btn("✦ 打开旅途明信片传送界面")
	hub_btn.custom_minimum_size = Vector2(560, 52)
	hub_btn.pressed.connect(func() -> void: _menu_open = false; _menu_dim.visible = false; WorldHub.open_selector("mirage", _walker.active_id, _sfx_on, _bgm_on))
	vb.add_child(hub_btn)
	var cb := _mini_btn("关闭 (Esc)")
	cb.custom_minimum_size = Vector2(560, 50)
	cb.pressed.connect(func() -> void: _menu_open = false; _menu_dim.visible = false)
	vb.add_child(cb)


func _mini_btn(txt: String) -> Button:
	var b := Button.new(); b.text = txt; b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	b.add_theme_stylebox_override("normal", _style(Color(0.14, 0.09, 0.04, 0.88), Color(0.94, 0.78, 0.42, 0.72), 2, 16, 18, 8))
	b.add_theme_stylebox_override("hover", _style(Color(0.24, 0.16, 0.07, 0.98), Color(1.0, 0.88, 0.48), 2, 16, 18, 8))
	return b


func _show_toast(msg: String) -> void:
	if _toast_lbl == null or _toast_panel == null:
		return
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_t = 3.8


func _refresh_status() -> void:
	if _status_lbl == null or _walker == null or _optics == null:
		return
	var pr := String(PRESETS[_preset_idx]["name"])
	var cn := String(SandWalker.CHAR_SPECS[_walker.active_id]["name"])
	var sc := _optics.get_temple_solved_count()
	var mode_s := " · 冲沙" if _boarding else (" · 奔跑" if _sprint_toggle else (" · 绿洲" if _oasis_revived else ""))
	var au := "音%s 乐%s" % ["开" if _sfx_on else "关", "开" if _bgm_on else "关"]
	_status_lbl.text = "琉璃沙海 | %s | %s | %d/5%s | %s" % [pr, cn, sc, mode_s, au]
	_update_temple_indicators()


func _update_temple_indicators() -> void:
	if _optics == null:
		return
	var outer_done := _optics.get_outer_solved_count()
	var accent_cols: Array[Color] = [
		Color(1.0, 0.88, 0.42),
		Color(1.0, 0.84, 0.36),
		Color(0.88, 0.44, 1.0),
		Color(0.28, 0.96, 0.88),
		Color(0.42, 1.0, 0.86),
	]
	var temple_ids: Array[int] = [1, 2, 3, 4, 5]
	for tid in temple_ids:
		var solved := _optics.is_temple_solved(tid)
		var locked: bool = (tid == 5 and outer_done < 4)
		var ac: Color = accent_cols[tid - 1]
		if _temple_labels_3d.has(tid):
			var lb := _temple_labels_3d[tid] as Label3D
			if solved:
				lb.text = "✓ 第 %d 殿 · %s" % [tid, "绿洲已复苏" if tid == 5 else "已唤醒"]
				lb.modulate = ac
			elif locked:
				lb.text = "第 5 殿 · 太阳塔 (%d/4)" % outer_done
				lb.modulate = Color(0.92, 0.82, 0.62)
			else:
				lb.text = "第 %d 殿 · %s" % [tid, TEMPLE_FULL_NAMES[tid]]
				lb.modulate = Color(1.0, 0.95, 0.80) if tid < 5 else Color(1.0, 0.78, 0.96)
		if _temple_chips.has(tid):
			var ch := _temple_chips[tid] as Button
			if solved:
				ch.text = "✓ %d %s" % [tid, TEMPLE_SHORT_NAMES[tid]]
				ch.add_theme_color_override("font_color", ac.lightened(0.20))
				ch.add_theme_stylebox_override("normal", _style(Color(0.10, 0.14, 0.10, 0.92), ac, 2, 14, 16, 7))
			elif locked:
				ch.text = "5 %s(%d/4)" % [TEMPLE_SHORT_NAMES[tid], outer_done]
				ch.add_theme_color_override("font_color", Color(0.76, 0.72, 0.66))
				ch.add_theme_stylebox_override("normal", _style(Color(0.08, 0.07, 0.06, 0.76), Color(0.54, 0.48, 0.40, 0.50), 2, 14, 16, 7))
			else:
				ch.text = "%d %s" % [tid, TEMPLE_SHORT_NAMES[tid]]
				ch.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
				ch.add_theme_stylebox_override("normal", _style(Color(0.14, 0.09, 0.04, 0.88), Color(0.96, 0.78, 0.36, 0.78), 2, 14, 16, 7))


# ---------- Mesh Helpers ----------

func _std_mat(col: Color, rough := 0.55, metal := 0.0, emit_col := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough; m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true; m.emission = emit_col; m.emission_energy_multiplier = emit_e
	return m


func _box(p: Node3D, sz: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = m; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


func _cyl(p: Node3D, tr: float, br: float, h: float, pos: Vector3, m: Material, segs := 14, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = tr; cm.bottom_radius = br; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = m; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


# ---------- Automated Probe Inspection Getters ----------

func get_optics() -> MirageOptics:
	return _optics


func get_walker() -> SandWalker:
	return _walker


func is_oasis_revived() -> bool:
	return _oasis_revived


func get_oasis_water_y() -> float:
	return _oasis_water.position.y if _oasis_water != null else -99.0


func set_camera_override(pos: Vector3, look_at_pos: Vector3, fov := 56.0) -> void:
	_cam_override = true
	_cam.fov = fov
	_cam.global_position = pos
	_cam.look_at(look_at_pos, Vector3.UP)


func clear_camera_override() -> void:
	_cam_override = false
