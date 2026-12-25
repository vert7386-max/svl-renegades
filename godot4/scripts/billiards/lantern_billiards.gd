class_name LanternBilliards
extends Node3D

## 《灯壶撞夜 · 盛世元宵大灯湖》独立子系统（40m × 44m 超巨型广场方湖 = 1,760㎡，原河道 8.6 倍）
## 运行时动态装配：
##   - 独立空间隔离坐标（默认放在 (260, 0, 0)），不破坏原《枕河灯巷》街景/商铺/传送亭
##   - 四周江南粉墙黛瓦回廊、四角飞檐灯塔、48 盏红绸宫灯、深蓝波光夜水
##   - 湖心八角琉璃亭岛（圆形高弹底座 R=3.2m + 防遮挡屋顶平滑淡出）
##   - 东西对称双石拱桥（各 14.5m 超宽通畅桥洞，首次穿过各奖 +1 杆）
##   - 成对发光荷塘漩涡传送门（青碧/琥珀双涡，保持 1.08× 速度射出 + 冷却防循环）
##   - 4–6 台烤串弹珠加速铁盘（×1.35 猛加速 + 火星 + 铁盘铛声 + 微顿帧）
##   - 大小混编 48/56/64 盏目标（巨型主灯/CP灯/油灯 + 轻巧暗灯 + 0.28× 超轻小酒坛）
##   - 高空大盘双视角切换（默认斜俯视 60–70% 湖面 + Tab 满湖全景上帝视角可直拉瞄准）
##   - 自带大湖烟花、对象池水波、2 段反弹预测线、拖拽滚轮调力、五声音阶 SFX 与极短顿帧

signal exited
signal firework_requested(world_z: float)
signal bridge_opacity_changed(alpha: float)
signal bridge_lights_boosted(active: bool)
signal big_moment(kind: String)

const SAVE_PATH := "user://lantern_billiards.cfg"
const BILLIARDS_LAYER := LanternBall.BILLIARDS_LAYER
const STAGE_NAMES := ["I · 八角初灯", "II · 双桥涡影", "III · 满湖鹊桥"]
const STAGE_STAR_TARGETS := [[900, 1700, 2600], [1150, 2150, 3250], [1400, 2600, 3900]]

# 超巨型广场方湖参数（局部坐标中心 (0, 0)，总面积 40m × 44m = 1,760㎡）
const LAKE_HALF_W := 20.0
const LAKE_HALF_L := 22.0
const LAKE_WIDTH := 40.0
const LAKE_LENGTH := 44.0
const WATER_Y := -0.78
const BALL_Y := -0.62

# 湖心八角琉璃亭岛
const PAVILION_RADIUS := 3.20

# 对称东西石拱桥（各跨 16.6m，中间留出 14.5m 超宽无阻挡通航桥洞！）
const BRIDGE_Z_MIN := -1.90
const BRIDGE_Z_MAX := 1.90
const BRIDGE_CENTER_Z := 0.0
const BRIDGE_PIER_RADIUS := 0.56

# 大小混编球体半径（直径：主灯 1.80m / CP 1.76m / 油灯 1.72m / 中灯 1.44m / 小灯 1.08m / 酒坛 1.00m）
const R_CUE := 0.90
const R_CP := 0.88
const R_OIL := 0.86
const R_NORM_BIG := 0.72
const R_NORM_SM := 0.54
const R_JAR := 0.50
const GRILL_RADIUS := 1.15
const WHIRLPOOL_RADIUS := 1.85

# 玩法与节奏（适配 40m 大湖，自然停稳约 2.8–3.5s，超时 5.0s + 空格秒停）
const INIT_SHOTS := 7
const MIN_LAUNCH_SPEED := 8.0
const MAX_LAUNCH_SPEED := 34.0
const MAX_BALL_SPEED := 36.0
const STOP_SPEED_EPS := 0.45
const SETTLE_HOLD_SEC := 0.08
const MAX_SHOT_WAIT_SEC := 5.0
const FAST_STOP_DAMP := 9.0
const DEFAULT_DAMP := 0.82

const MOON_ZONE_LOCAL := Vector2(0.0, -14.8)
const MOON_ZONE_RADIUS := 4.65
const OIL_BLAST_RADIUS := 6.80
const CP_MAGNET_GAP := 1.60
const SFX_COOLDOWN_SEC := 0.045

const PENTATONIC_HZ := [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33, 659.25, 783.99, 880.00]

enum PlayState { INACTIVE, AIMING, MOVING, SETTLING, ROUND_OVER }

var active := false
var state: PlayState = PlayState.INACTIVE
var sfx_enabled := true

# 玩法统计
var stage_idx := 0
var stage_best_scores := [0, 0, 0]
var stage_best_stars := [0, 0, 0]
var shots_left := INIT_SHOTS
var score := 0
var best_score := 0
var best_lit_pct := 0
var total_targets := 0
var lit_count := 0
var shot_combo := 0
var max_combo := 0
var cp_matches := 0
var moon_bonus_count := 0
var bridge_bonus_used := false
var west_bridge_done := false
var east_bridge_done := false
var shot_note_idx := 0
var _shot_elapsed := 0.0
var _settle_timer := 0.0
var _fast_stop_pressed := false
var _last_sfx_time := -10.0
var _last_pavilion_hit_ms := -9999
var _last_hit_pair_ms := {}
var _hitstop_gen := 0
var _anti_stuck_tween: Tween
var _cp_tweens: Array[Tween] = []
var _rng := RandomNumberGenerator.new()

# 场景节点
var _arena_root: Node3D
var _balls_root: Node3D
var _props_root: Node3D
var _cue_ball: LanternBall
var _balls: Array[LanternBall] = []
var _grill_bumpers: Array[Dictionary] = []
var _whirlpools: Array[Dictionary] = []
var _bridge_boost_grps: Array[Node3D] = []
var _bridge_mats: Array[StandardMaterial3D] = []
var _pavilion_top_mats: Array[StandardMaterial3D] = []
var _pavilion_glow_mats: Array[StandardMaterial3D] = []
var _pavilion_sparks: GPUParticles3D
var _pavilion_flash_t := 0.0
var _water_mat: ShaderMaterial
var _moon_shader_mat: ShaderMaterial
var _macro_lights: Array[OmniLight3D] = []
var _lake_lantern_mats: Array[StandardMaterial3D] = []

# 大湖自带烟花
var _fw_root: Node3D
var _fw_shells: Array[Dictionary] = []
var _fw_sparks: Array[Dictionary] = []

# 预测线与羁绊/漩涡连线
var _pred_mesh_inst: MeshInstance3D
var _pred_imm: ImmediateMesh
var _link_imm: ImmediateMesh
var _link_inst: MeshInstance3D
var _pred_dots: Array[MeshInstance3D] = []
var _slingshot_ring: MeshInstance3D
var _slingshot_mat: StandardMaterial3D
var _pred_shape: CylinderShape3D
var _wake_timer := 0.0

# 水波对象池
var _ripple_pool: Array[Dictionary] = []
var _ripple_cursor := 0

# 镜头控制（支持全自由 360° 右键旋转俯仰、中键/WASD 平移、滚轮超大范围缩放、C 回正、Tab 全景）
var _cam: Camera3D
var _prev_cam: Camera3D
var _free_cam_active := false
var _free_yaw := 0.0 # 无限制 360° 水平旋转（度）
var _free_pitch := 47.0 # 14° 贴水远眺 ↔ 88° 垂直俯视
var _free_dist := 24.0 # 6m 超近赏灯 ↔ 68m 远景俯瞰
var _free_focus := Vector2(0.0, 5.0) # 自由观察焦点（湖面 XZ）
var _cam_shake := 0.0
var _cam_smooth_pos := Vector3.ZERO
var _cam_smooth_look := Vector3.ZERO
var _cam_snap := true
var _overview_mode := false
var _bridge_alpha := 1.0
var _pavilion_alpha := 1.0
var _lmb_dragging := false
var _rmb_orbiting := false
var _mmb_panning := false
var _drag_start := Vector2.ZERO
var _drag_current := Vector2.ZERO
var _aim_dir := Vector3(0.0, 0.0, -1.0)
var _aim_power := 0.0
var _wheel_power_bias := 0.0

# 音频
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx := 0
var _wav_clack: AudioStreamWAV
var _wav_jar: AudioStreamWAV
var _wav_launch: AudioStreamWAV
var _wav_oil: AudioStreamWAV
var _wav_cp: AudioStreamWAV
var _wav_grill: AudioStreamWAV
var _wav_pavilion: AudioStreamWAV
var _wav_portal: AudioStreamWAV
var _wav_bridge: AudioStreamWAV
var _wav_victory: AudioStreamWAV
var _wav_fw_pop: AudioStreamWAV

# HUD
var _canvas: CanvasLayer
var _hud_root: Control
var _shots_row: HBoxContainer
var _lit_lbl: Label
var _score_lbl: Label
var _combo_lbl: Label
var _sfx_btn: Button
var _view_btn: Button
var _stop_btn: Button
var _stage_btns: Array[Button] = []
var _power_panel: PanelContainer
var _power_fill: ColorRect
var _power_lbl: Label
var _hint_panel: PanelContainer
var _popup_layer: Control
var _popups: Array[Dictionary] = []
var _summary_modal: PanelContainer
var _summary_title_lbl: Label
var _summary_stats_lbl: Label
var _summary_best_lbl: Label
var _next_stage_btn: Button


func _ready() -> void:
	_rng.randomize()
	# 与原《枕河灯巷》街景彻底空间隔离（260m 外独立大灯湖）
	position = Vector3(260.0, 0.0, 0.0)
	_load_save()
	_init_audio()
	_build_arena()
	_build_prediction_visuals()
	_build_ripple_pool()
	_build_camera()
	_build_hud()
	_arena_root.visible = false
	_hud_root.visible = false
	_canvas.visible = false
	set_process(false)
	set_physics_process(false)


func _exit_tree() -> void:
	force_cleanup()


func force_cleanup() -> void:
	_force_reset_time_scale()
	if _anti_stuck_tween != null and _anti_stuck_tween.is_valid():
		_anti_stuck_tween.kill()
	_kill_cp_tweens()
	_clear_fireworks()
	bridge_opacity_changed.emit(1.0)
	bridge_lights_boosted.emit(false)
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	if _cam != null:
		_cam.current = false


func _local_xz(n: Node3D) -> Vector2:
	var lp := n.position
	return Vector2(lp.x, lp.z)


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_score = int(cfg.get_value("grand_billiards", "best_score", 0))
	best_lit_pct = int(cfg.get_value("grand_billiards", "best_lit_pct", 0))
	for si in range(3):
		stage_best_scores[si] = int(cfg.get_value("grand_billiards", "stage_%d_score" % si, 0))
		stage_best_stars[si] = int(cfg.get_value("grand_billiards", "stage_%d_stars" % si, 0))


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH) # 保留原有小河道 [billiards] 段不破坏
	cfg.set_value("grand_billiards", "best_score", best_score)
	cfg.set_value("grand_billiards", "best_lit_pct", best_lit_pct)
	for si in range(3):
		cfg.set_value("grand_billiards", "stage_%d_score" % si, int(stage_best_scores[si]))
		cfg.set_value("grand_billiards", "stage_%d_stars" % si, int(stage_best_stars[si]))
	cfg.save(SAVE_PATH)


func apply_weather_style(preset: Dictionary) -> void:
	if _water_mat != null and preset.has("water_col"):
		var wc: Color = preset["water_col"]
		_water_mat.set_shader_parameter("base_color", Color(wc.r * 1.15, wc.g * 1.25, wc.b * 1.45, 1.0))
	var lmul := float(preset.get("lantern_mul", 1.0))
	for lm in _lake_lantern_mats:
		lm.emission_energy_multiplier = 2.0 * lmul


func select_stage(idx: int) -> void:
	stage_idx = clampi(idx, 0, STAGE_NAMES.size() - 1)
	if active:
		start_round()


# ---------- 公共入口 / 退出 ----------

func enter_game(host_cam: Camera3D, p_sfx_enabled: bool) -> void:
	_prev_cam = host_cam
	sfx_enabled = p_sfx_enabled
	active = true
	_arena_root.visible = true
	_canvas.visible = true
	_hud_root.visible = true
	_summary_modal.visible = false
	_hint_panel.visible = true
	_free_cam_active = false
	_free_yaw = 0.0
	_free_pitch = 47.0
	_free_dist = 24.0
	_free_focus = Vector2(0.0, 5.0)
	_mmb_panning = false
	_cam_shake = 0.0
	_cam_snap = true
	_overview_mode = false
	_bridge_alpha = 1.0
	_pavilion_alpha = 1.0
	_refresh_view_btn()
	if _cam != null:
		_cam.current = true
	set_process(true)
	set_physics_process(true)
	start_round()
	_update_camera(0.016)
	_refresh_sfx_btn()


func exit_game() -> void:
	if not active:
		return
	active = false
	state = PlayState.INACTIVE
	_lmb_dragging = false
	_rmb_orbiting = false
	_mmb_panning = false
	_wheel_power_bias = 0.0
	_force_reset_time_scale()
	if _anti_stuck_tween != null and _anti_stuck_tween.is_valid():
		_anti_stuck_tween.kill()
	_kill_cp_tweens()
	_clear_fireworks()
	_clear_prediction()
	if _link_imm != null:
		_link_imm.clear_surfaces()
	if _power_panel != null:
		_power_panel.visible = false
	if _stop_btn != null:
		_stop_btn.visible = false
	_clear_balls()
	_clear_popups()
	_set_bridge_alpha(1.0)
	_set_pavilion_alpha(1.0)
	_arena_root.visible = false
	_hud_root.visible = false
	_canvas.visible = false
	_summary_modal.visible = false
	bridge_opacity_changed.emit(1.0)
	bridge_lights_boosted.emit(false)
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	if _cam != null:
		_cam.current = false
	set_process(false)
	set_physics_process(false)
	exited.emit()


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled
	_refresh_sfx_btn()


func start_round() -> void:
	_force_reset_time_scale()
	if _anti_stuck_tween != null and _anti_stuck_tween.is_valid():
		_anti_stuck_tween.kill()
	_kill_cp_tweens()
	_clear_fireworks()
	_lmb_dragging = false
	_rmb_orbiting = false
	_mmb_panning = false
	_wheel_power_bias = 0.0
	_fast_stop_pressed = false
	shots_left = INIT_SHOTS
	score = 0
	shot_combo = 0
	max_combo = 0
	cp_matches = 0
	moon_bonus_count = 0
	bridge_bonus_used = false
	west_bridge_done = false
	east_bridge_done = false
	shot_note_idx = 0
	_shot_elapsed = 0.0
	_settle_timer = 0.0
	_last_pavilion_hit_ms = -9999
	_last_hit_pair_ms.clear()
	_summary_modal.visible = false
	_hint_panel.visible = true
	_cam_snap = true
	_free_yaw = 0.0
	_free_pitch = 47.0
	_free_dist = 24.0
	_free_cam_active = false
	_mmb_panning = false
	for bg in _bridge_boost_grps:
		bg.visible = false
	bridge_lights_boosted.emit(false)
	_clear_popups()
	_spawn_layout_for_stage(stage_idx)
	state = PlayState.AIMING
	_update_macro_lights()
	_refresh_hud()
	_update_power_bar()
	_spawn_popup("%s · %d 盏元宵大灯等你点亮！" % [String(STAGE_NAMES[stage_idx]), total_targets], Color(1.0, 0.88, 0.54))


## 供无头探针/外部脚本调用的精确发射接口
func shoot_with_direction(dir_xz: Vector3, power: float) -> bool:
	if not active or state != PlayState.AIMING or _cue_ball == null:
		return false
	var d := Vector3(dir_xz.x, 0.0, dir_xz.z)
	if d.length() < 0.001:
		return false
	d = d.normalized()
	var p := clampf(power, 0.05, 1.0)
	var spd := lerpf(MIN_LAUNCH_SPEED, MAX_LAUNCH_SPEED, p)
	_lmb_dragging = false
	_wheel_power_bias = 0.0
	_clear_prediction()
	_slingshot_ring.visible = false
	shots_left = maxi(0, shots_left - 1)
	shot_combo = 0
	shot_note_idx = 0
	_shot_elapsed = 0.0
	_settle_timer = 0.0
	_fast_stop_pressed = false
	_last_hit_pair_ms.clear()
	for b in _balls:
		if is_instance_valid(b) and not b.cp_merged:
			b.set_fast_stop(false, DEFAULT_DAMP)
	_cue_ball.linear_velocity = d * spd
	_play_sfx(_wav_launch, -4.5, lerpf(0.90, 1.24, p))
	_spawn_ripple(_cue_ball.global_position, Color(1.0, 0.78, 0.38), 3.4, 0.55)
	state = PlayState.MOVING
	_refresh_hud()
	return true


func trigger_fast_stop() -> void:
	if state != PlayState.MOVING:
		return
	_fast_stop_pressed = true
	for b in _balls:
		if is_instance_valid(b) and not b.cp_merged:
			b.set_fast_stop(true, FAST_STOP_DAMP)
	_spawn_popup("急刹收灯！", Color(0.82, 0.92, 1.0))


# ---------- 材质 & 基础网格助手 ----------

func _make_mat(col: Color, rough := 0.50, metal := 0.05, emit := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _add_box_mesh(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO, no_shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if no_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cyl_mesh(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, segs := 16, rot_deg := Vector3.ZERO, no_shadow := true) -> MeshInstance3D:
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
	if no_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_static_box(name_str: String, size: Vector3, pos: Vector3, bounce: float, friction := 0.0, tag := "wall") -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = name_str
	sb.position = pos
	sb.collision_layer = BILLIARDS_LAYER
	sb.collision_mask = BILLIARDS_LAYER
	sb.set_meta("billiards_tag", tag)
	var pmat := PhysicsMaterial.new()
	pmat.bounce = bounce
	pmat.friction = friction
	sb.physics_material_override = pmat
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	sb.add_child(cs)
	_arena_root.add_child(sb)
	return sb


# ---------- 构建 40m × 44m 盛世江南元宵大灯湖 ----------

func _build_arena() -> void:
	_arena_root = Node3D.new()
	_arena_root.name = "GrandLakeArena"
	add_child(_arena_root)

	_props_root = Node3D.new()
	_props_root.name = "StageProps"
	_arena_root.add_child(_props_root)

	_balls_root = Node3D.new()
	_balls_root.name = "Balls"
	_arena_root.add_child(_balls_root)

	_fw_root = Node3D.new()
	_fw_root.name = "LakeFireworks"
	_arena_root.add_child(_fw_root)

	# 1. 四块光滑 BoxShape3D 围栏（绝不用 Trimesh）
	var wall_h := 2.4
	var wall_t := 1.0
	_add_static_box("Wall_West", Vector3(wall_t, wall_h, LAKE_LENGTH + 2.0), Vector3(-LAKE_HALF_W - wall_t * 0.5, BALL_Y, 0.0), 0.86, 0.0, "wall")
	_add_static_box("Wall_East", Vector3(wall_t, wall_h, LAKE_LENGTH + 2.0), Vector3(LAKE_HALF_W + wall_t * 0.5, BALL_Y, 0.0), 0.86, 0.0, "wall")
	_add_static_box("Wall_Near", Vector3(LAKE_WIDTH + 2.0, wall_h, wall_t), Vector3(0.0, BALL_Y, LAKE_HALF_L + wall_t * 0.5), 0.78, 0.0, "wall")
	_add_static_box("Wall_Far",  Vector3(LAKE_WIDTH + 2.0, wall_h, wall_t), Vector3(0.0, BALL_Y, -LAKE_HALF_L - wall_t * 0.5), 0.94, 0.0, "wall")

	# 2. 湖面波光夜水 + 四周盛世江南回廊、粉墙黛瓦与四角灯塔
	_build_lake_water_and_scenery()

	# 3. 湖心八角琉璃亭岛（高弹圆形石台 + 飞檐八角亭顶淡出）
	_build_octagonal_pavilion()

	# 4. 东西对称双石拱桥 + 过桥感应区（各奖 +1 杆）
	_build_twin_bridges()

	# 5. 月影双倍圈（北湖正中）
	_build_moon_zone()

	# 6. 8 盏大范围宏观氛围灯（随点亮率渐明，绝无单球挂灯性能爆炸）
	_macro_lights.clear()
	for lx in [-11.5, 11.5]:
		for lz in [-15.5, -5.0, 5.5, 15.5]:
			var ol := OmniLight3D.new()
			ol.position = Vector3(lx, WATER_Y + 6.5, lz)
			ol.light_color = Color(1.0, 0.72, 0.38)
			ol.omni_range = 24.0
			ol.light_energy = 0.36
			ol.shadow_enabled = false
			_arena_root.add_child(ol)
			_macro_lights.append(ol)


func _build_lake_water_and_scenery() -> void:
	# 深蓝丝绸波光夜水 Shader（多频斜向流动水纹，告别规则斑点！）
	var water_mi := MeshInstance3D.new()
	water_mi.name = "GrandLakeWater"
	var wq := QuadMesh.new()
	wq.size = Vector2(LAKE_WIDTH + 2.0, LAKE_LENGTH + 2.0)
	water_mi.mesh = wq
	water_mi.position = Vector3(0.0, WATER_Y, 0.0)
	water_mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wsh := Shader.new()
	wsh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec4 base_color : source_color = vec4(0.028, 0.072, 0.128, 1.0);
uniform float time_val = 0.0;
void fragment() {
	vec2 p = UV * vec2(14.0, 18.0);
	float s1 = sin(p.y * 2.1 + sin(p.x * 0.9 + time_val * 0.55) * 1.4 - time_val * 0.72);
	float s2 = sin(p.y * 3.7 - p.x * 1.3 + time_val * 0.95) * 0.55;
	float s3 = cos(p.x * 2.8 + p.y * 1.6 - time_val * 0.48) * 0.35;
	float ripple = (s1 + s2 + s3) * 0.33;
	float crest = smoothstep(0.32, 0.78, ripple);
	vec2 c = UV * 2.0 - 1.0;
	float shore = smoothstep(0.70, 1.08, max(abs(c.x), abs(c.y)));
	float moon_glow = exp(-dot(c - vec2(0.0, -0.34), c - vec2(0.0, -0.34)) * 5.2);
	vec3 deep = base_color.rgb * mix(1.0, 0.62, shore);
	vec3 tint = deep + vec3(0.04, 0.10, 0.16) * crest + vec3(0.16, 0.14, 0.10) * moon_glow * 0.28 + vec3(0.14, 0.09, 0.04) * shore * 0.22;
	ALBEDO = tint;
	ROUGHNESS = mix(0.18, 0.08, crest);
	METALLIC = 0.34;
	EMISSION = vec3(0.03, 0.07, 0.13) * crest * 0.55 + vec3(0.08, 0.11, 0.18) * moon_glow * 0.18;
}
"""
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = wsh
	water_mi.material_override = _water_mat
	_arena_root.add_child(water_mi)

	var stone_m := _make_mat(Color(0.32, 0.33, 0.36), 0.72, 0.05)
	var quay_m := _make_mat(Color(0.42, 0.40, 0.38), 0.68, 0.04)
	var plaster_m := _make_mat(Color(0.76, 0.72, 0.68), 0.82, 0.02)
	var tile_m := _make_mat(Color(0.14, 0.16, 0.20), 0.56, 0.12)
	var wood_m := _make_mat(Color(0.30, 0.16, 0.10), 0.58, 0.04)
	var rail_glow := _make_mat(Color(1.0, 0.76, 0.34), 0.32, 0.25, Color(1.0, 0.64, 0.22), 1.35)
	var win_m := _make_mat(Color(1.0, 0.86, 0.54), 0.30, 0.0, Color(1.0, 0.76, 0.36), 1.45)
	var red_l_mat := _make_mat(Color(0.98, 0.24, 0.14), 0.36, 0.0, Color(1.0, 0.28, 0.12), 2.0)
	_lake_lantern_mats.clear()
	_lake_lantern_mats.append(red_l_mat)

	# 四周石质驳岸 + 宽阔环湖步道（6.5m 宽）
	var bank_y := WATER_Y + 0.55
	var bank_h := 1.45
	var prom_w := 7.0
	_add_box_mesh(_arena_root, Vector3(prom_w, bank_h, LAKE_LENGTH + prom_w * 2.0), Vector3(-LAKE_HALF_W - prom_w * 0.5, bank_y - bank_h * 0.5 + 0.22, 0.0), stone_m)
	_add_box_mesh(_arena_root, Vector3(prom_w, bank_h, LAKE_LENGTH + prom_w * 2.0), Vector3(LAKE_HALF_W + prom_w * 0.5, bank_y - bank_h * 0.5 + 0.22, 0.0), stone_m)
	_add_box_mesh(_arena_root, Vector3(LAKE_WIDTH, bank_h, prom_w), Vector3(0.0, bank_y - bank_h * 0.5 + 0.22, -LAKE_HALF_L - prom_w * 0.5), stone_m)
	_add_box_mesh(_arena_root, Vector3(LAKE_WIDTH, bank_h, prom_w), Vector3(0.0, bank_y - bank_h * 0.5 + 0.22, LAKE_HALF_L + prom_w * 0.5), stone_m)

	# 水线发光金边护栏（一眼看清反弹边界）
	_add_box_mesh(_arena_root, Vector3(0.18, 0.16, LAKE_LENGTH), Vector3(-LAKE_HALF_W + 0.05, WATER_Y + 0.14, 0.0), rail_glow)
	_add_box_mesh(_arena_root, Vector3(0.18, 0.16, LAKE_LENGTH), Vector3(LAKE_HALF_W - 0.05, WATER_Y + 0.14, 0.0), rail_glow)
	_add_box_mesh(_arena_root, Vector3(LAKE_WIDTH, 0.16, 0.18), Vector3(0.0, WATER_Y + 0.14, -LAKE_HALF_L + 0.05), rail_glow)
	_add_box_mesh(_arena_root, Vector3(LAKE_WIDTH, 0.16, 0.18), Vector3(0.0, WATER_Y + 0.14, LAKE_HALF_L - 0.05), rail_glow)

	# 四岸低矮朱木栏杆 + 成排红绸宫灯
	var l_mesh := SphereMesh.new()
	l_mesh.radius = 0.42
	l_mesh.height = 0.72
	for side_s in [-1.0, 1.0]:
		var s_f := float(side_s)
		var sx := s_f * (LAKE_HALF_W + 0.35)
		_add_box_mesh(_arena_root, Vector3(0.24, 0.24, LAKE_LENGTH + 0.8), Vector3(sx, bank_y + 0.92, 0.0), wood_m)
		for iz in range(-18, 19, 6):
			_add_box_mesh(_arena_root, Vector3(0.22, 1.15, 0.22), Vector3(sx, bank_y + 0.58, float(iz)), quay_m)
			if absf(float(iz)) > 2.2:
				_add_cyl_mesh(_arena_root, 0.06, 0.07, 2.35, Vector3(sx + s_f * 0.4, bank_y + 1.18, float(iz)), wood_m, 8)
				var lm := MeshInstance3D.new()
				lm.mesh = l_mesh
				lm.material_override = red_l_mat
				lm.position = Vector3(sx - s_f * 0.12, bank_y + 2.05, float(iz))
				lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_arena_root.add_child(lm)
	for end_s in [-1.0, 1.0]:
		var e_f := float(end_s)
		var sz := e_f * (LAKE_HALF_L + 0.35)
		_add_box_mesh(_arena_root, Vector3(LAKE_WIDTH + 0.8, 0.24, 0.24), Vector3(0.0, bank_y + 0.92, sz), wood_m)
		for ix in range(-16, 17, 6):
			_add_box_mesh(_arena_root, Vector3(0.22, 1.15, 0.22), Vector3(float(ix), bank_y + 0.58, sz), quay_m)
			_add_cyl_mesh(_arena_root, 0.06, 0.07, 2.35, Vector3(float(ix), bank_y + 1.18, sz + e_f * 0.4), wood_m, 8)
			var lm2 := MeshInstance3D.new()
			lm2.mesh = l_mesh
			lm2.material_override = red_l_mat
			lm2.position = Vector3(float(ix), bank_y + 2.05, sz - e_f * 0.12)
			lm2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_arena_root.add_child(lm2)

	# 粉墙黛瓦回廊（北/西/东高檐完整包围，南面略矮低矮长廊防挡斜俯视镜头！）
	_build_corridor_building(Vector3(0.0, bank_y, -LAKE_HALF_L - 5.2), LAKE_WIDTH + 10.0, 4.6, 5.2, true, plaster_m, tile_m, wood_m, win_m)
	_build_corridor_building(Vector3(-LAKE_HALF_W - 5.2, bank_y, 0.0), 4.6, LAKE_LENGTH + 6.0, 4.8, false, plaster_m, tile_m, wood_m, win_m)
	_build_corridor_building(Vector3(LAKE_HALF_W + 5.2, bank_y, 0.0), 4.6, LAKE_LENGTH + 6.0, 4.8, false, plaster_m, tile_m, wood_m, win_m)
	# 南侧低矮石台长廊檐影，避免遮挡镜头视线
	_add_box_mesh(_arena_root, Vector3(LAKE_WIDTH + 12.0, 1.2, 4.2), Vector3(0.0, bank_y + 0.5, LAKE_HALF_L + 6.0), plaster_m)
	_add_box_mesh(_arena_root, Vector3(LAKE_WIDTH + 13.0, 0.45, 5.0), Vector3(0.0, bank_y + 1.25, LAKE_HALF_L + 6.0), tile_m)

	# 四角飞檐灯塔（地标级远景锚点，收近湖角让斜俯视也一览壮丽剪影！）
	var pagoda_accent := _make_mat(Color(1.0, 0.80, 0.36), 0.25, 0.2, Color(1.0, 0.72, 0.26), 2.15)
	_lake_lantern_mats.append(pagoda_accent)
	for px in [-LAKE_HALF_W - 2.6, LAKE_HALF_W + 2.6]:
		for pz in [-LAKE_HALF_L - 2.6, LAKE_HALF_L + 2.6]:
			_build_corner_pagoda(Vector3(px, bank_y, pz), wood_m, tile_m, pagoda_accent)


func _build_corridor_building(center: Vector3, sx: float, sz: float, h: float, along_x: bool, plaster_m: Material, tile_m: Material, wood_m: Material, win_m: Material) -> void:
	_add_box_mesh(_arena_root, Vector3(sx, h, sz), center + Vector3(0.0, h * 0.5, 0.0), plaster_m)
	_add_box_mesh(_arena_root, Vector3(sx + 1.4, 0.75, sz + 1.4), center + Vector3(0.0, h + 0.32, 0.0), tile_m)
	_add_box_mesh(_arena_root, Vector3(sx * 0.96, 1.15, sz * 0.96), center + Vector3(0.0, h + 1.15, 0.0), tile_m)
	# 面向湖心的暖金花格窗（带木质十字窗棂，建筑细节更精致！）
	if along_x:
		for wx in range(-18, 19, 4):
			var wp := center + Vector3(float(wx), h * 0.54, sz * 0.5 + 0.08)
			_add_box_mesh(_arena_root, Vector3(1.85, 1.75, 0.14), wp, win_m)
			_add_box_mesh(_arena_root, Vector3(2.05, 0.13, 0.22), wp + Vector3(0.0, 0.0, 0.04), wood_m)
			_add_box_mesh(_arena_root, Vector3(0.13, 1.92, 0.22), wp + Vector3(0.0, 0.0, 0.04), wood_m)
			_add_box_mesh(_arena_root, Vector3(2.05, 0.14, 0.22), wp + Vector3(0.0, 0.90, 0.04), wood_m)
			_add_box_mesh(_arena_root, Vector3(2.05, 0.14, 0.22), wp + Vector3(0.0, -0.90, 0.04), wood_m)
	else:
		var face_dir := -1.0 if center.x > 0.0 else 1.0
		for wz in range(-18, 19, 4):
			var wp2 := center + Vector3(face_dir * (sx * 0.5 + 0.08), h * 0.54, float(wz))
			_add_box_mesh(_arena_root, Vector3(0.14, 1.75, 1.85), wp2, win_m)
			_add_box_mesh(_arena_root, Vector3(0.22, 0.13, 2.05), wp2 + Vector3(face_dir * 0.04, 0.0, 0.0), wood_m)
			_add_box_mesh(_arena_root, Vector3(0.22, 1.92, 0.13), wp2 + Vector3(face_dir * 0.04, 0.0, 0.0), wood_m)
			_add_box_mesh(_arena_root, Vector3(0.22, 0.14, 2.05), wp2 + Vector3(face_dir * 0.04, 0.90, 0.0), wood_m)
			_add_box_mesh(_arena_root, Vector3(0.22, 0.14, 2.05), wp2 + Vector3(face_dir * 0.04, -0.90, 0.0), wood_m)


func _build_corner_pagoda(pos: Vector3, wood_m: Material, tile_m: Material, glow_m: Material) -> void:
	var root := Node3D.new()
	root.position = pos
	_arena_root.add_child(root)
	_add_cyl_mesh(root, 2.35, 2.65, 1.4, Vector3(0.0, 0.7, 0.0), tile_m, 8)
	var cur_y := 1.4
	for tier in range(3):
		var sc := 1.0 - float(tier) * 0.20
		var body_h := 2.4 * sc
		_add_cyl_mesh(root, 1.55 * sc, 1.65 * sc, body_h, Vector3(0.0, cur_y + body_h * 0.5, 0.0), wood_m, 8)
		_add_cyl_mesh(root, 1.05 * sc, 1.12 * sc, body_h * 0.65, Vector3(0.0, cur_y + body_h * 0.5, 0.0), glow_m, 8)
		_add_cyl_mesh(root, 0.55 * sc, 3.05 * sc, 0.95 * sc, Vector3(0.0, cur_y + body_h + 0.35 * sc, 0.0), tile_m, 8)
		cur_y += body_h + 0.78 * sc
	_add_cyl_mesh(root, 0.04, 0.22, 1.8, Vector3(0.0, cur_y + 0.9, 0.0), glow_m, 10)


func _build_octagonal_pavilion() -> void:
	var sb := StaticBody3D.new()
	sb.name = "OctagonalPavilionIsland"
	sb.position = Vector3(0.0, BALL_Y, 0.0)
	sb.collision_layer = BILLIARDS_LAYER
	sb.collision_mask = BILLIARDS_LAYER
	sb.set_meta("billiards_tag", "pavilion")
	var pm := PhysicsMaterial.new()
	pm.bounce = 1.15
	pm.friction = 0.0
	sb.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = PAVILION_RADIUS
	cyl.height = 1.9
	cs.shape = cyl
	sb.add_child(cs)
	_arena_root.add_child(sb)

	var stone_base := _make_mat(Color(0.46, 0.48, 0.52), 0.58, 0.08)
	var rim_glow := _make_mat(Color(0.32, 0.94, 0.82), 0.26, 0.25, Color(0.24, 0.90, 0.76), 1.65)
	var pillar_m := _make_mat(Color(0.68, 0.16, 0.12), 0.38, 0.08)
	var roof_m := _make_mat(Color(0.10, 0.22, 0.26), 0.34, 0.28, Color(0.10, 0.34, 0.36), 0.28)
	var gold_m := _make_mat(Color(1.0, 0.80, 0.30), 0.24, 0.82, Color(1.0, 0.70, 0.20), 1.65)
	var core_l_m := _make_mat(Color(1.0, 0.88, 0.54), 0.22, 0.0, Color(1.0, 0.76, 0.30), 2.35)
	_pavilion_top_mats = [pillar_m, roof_m, gold_m, core_l_m]
	_pavilion_glow_mats = [rim_glow, gold_m, core_l_m]

	# 八角高弹石台底座（常亮不透明，确保碰撞边界永远清晰！）
	var base_y := WATER_Y - BALL_Y
	_add_cyl_mesh(sb, PAVILION_RADIUS * 0.98, PAVILION_RADIUS * 1.04, 0.85, Vector3(0.0, base_y + 0.35, 0.0), stone_base, 8)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = PAVILION_RADIUS * 0.94
	tm.outer_radius = PAVILION_RADIUS * 1.05
	tm.rings = 32
	ring.mesh = tm
	ring.material_override = rim_glow
	ring.position = Vector3(0.0, base_y + 0.28, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(ring)

	# 亭柱、重檐琉璃顶（平滑淡出防遮挡后方球！）
	var top_grp := Node3D.new()
	top_grp.position = Vector3(0.0, base_y + 0.75, 0.0)
	sb.add_child(top_grp)
	for i in range(8):
		var a := float(i) * TAU / 8.0 + PI / 8.0
		var px := cos(a) * (PAVILION_RADIUS * 0.76)
		var pz := sin(a) * (PAVILION_RADIUS * 0.76)
		_add_cyl_mesh(top_grp, 0.16, 0.18, 3.25, Vector3(px, 1.62, pz), pillar_m, 10)
		var lan := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.26
		lm.height = 0.44
		lan.mesh = lm
		lan.material_override = core_l_m
		lan.position = Vector3(cos(a) * (PAVILION_RADIUS * 0.92), 2.75, sin(a) * (PAVILION_RADIUS * 0.92))
		lan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top_grp.add_child(lan)
	_add_cyl_mesh(top_grp, 1.65, 4.15, 1.25, Vector3(0.0, 3.65, 0.0), roof_m, 8)
	_add_cyl_mesh(top_grp, 0.22, 2.35, 1.35, Vector3(0.0, 4.78, 0.0), roof_m, 8)
	var finial := MeshInstance3D.new()
	var fsm := SphereMesh.new()
	fsm.radius = 0.36
	fsm.height = 0.72
	finial.mesh = fsm
	finial.material_override = gold_m
	finial.position = Vector3(0.0, 5.65, 0.0)
	top_grp.add_child(finial)

	# 撞击金光火星粒子
	_pavilion_sparks = GPUParticles3D.new()
	_pavilion_sparks.position = Vector3(0.0, WATER_Y + 1.2, 0.0)
	_pavilion_sparks.amount = 28
	_pavilion_sparks.lifetime = 0.55
	_pavilion_sparks.one_shot = true
	_pavilion_sparks.explosiveness = 0.95
	_pavilion_sparks.emitting = false
	var pm_sp := ParticleProcessMaterial.new()
	pm_sp.direction = Vector3(0.0, 1.0, 0.0)
	pm_sp.spread = 82.0
	pm_sp.initial_velocity_min = 4.0
	pm_sp.initial_velocity_max = 8.5
	pm_sp.gravity = Vector3(0.0, -9.8, 0.0)
	_pavilion_sparks.process_material = pm_sp
	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.18)
	qm.material = _make_mat(Color(0.46, 1.0, 0.88), 0.2, 0.0, Color(0.40, 0.98, 0.84), 3.6)
	_pavilion_sparks.draw_pass_1 = qm
	_arena_root.add_child(_pavilion_sparks)


func _build_twin_bridges() -> void:
	_bridge_mats.clear()
	_bridge_boost_grps.clear()
	var bmat := _make_mat(Color(0.72, 0.70, 0.66), 0.66, 0.05)
	var rail_m := _make_mat(Color(0.56, 0.16, 0.12), 0.48, 0.06)
	var boost_m := _make_mat(Color(1.0, 0.86, 0.36), 0.22, 0.1, Color(1.0, 0.76, 0.24), 2.8)
	_bridge_mats.append(bmat)
	_bridge_mats.append(rail_m)

	var pier_m := _make_mat(Color(0.46, 0.48, 0.52), 0.70, 0.05)
	var brass_m := _make_mat(Color(0.88, 0.68, 0.28), 0.32, 0.82)

	for bi in range(2):
		var side := -1.0 if bi == 0 else 1.0
		var cx := side * 11.7 # 横跨 ±3.8 ↔ ±19.6（总长 15.8m，优雅衔接湖岸与八角石台！）
		var bname := "West" if bi == 0 else "East"
		var bnode := Node3D.new()
		bnode.name = "Bridge_%s" % bname
		_arena_root.add_child(bnode)

		# 13 段平滑石拱桥面（弧线舒缓、无悬空缝隙）
		var segs := 13
		var span := 16.4
		for si in range(segs):
			var u := (float(si) + 0.5) / float(segs)
			var lx := cx + (u - 0.5) * span
			var arch := sin(u * PI)
			var ly := WATER_Y + 0.72 + arch * 1.55
			var tilt := cos(u * PI) * 14.5
			_add_box_mesh(bnode, Vector3(span / float(segs) + 0.34, 0.36, 3.60), Vector3(lx, ly, BRIDGE_CENTER_Z), bmat, Vector3(0.0, 0.0, tilt))
			_add_box_mesh(bnode, Vector3(span / float(segs) + 0.28, 0.70, 0.20), Vector3(lx, ly + 0.52, BRIDGE_Z_MIN + 0.14), rail_m, Vector3(0.0, 0.0, tilt))
			_add_box_mesh(bnode, Vector3(span / float(segs) + 0.28, 0.70, 0.20), Vector3(lx, ly + 0.52, BRIDGE_Z_MAX - 0.14), rail_m, Vector3(0.0, 0.0, tilt))

		# 过桥奖励点亮的暖金串灯（默认隐藏，过桥瞬间亮起！）
		var boost_grp := Node3D.new()
		boost_grp.visible = false
		bnode.add_child(boost_grp)
		var g_sphere := SphereMesh.new()
		g_sphere.radius = 0.24
		g_sphere.height = 0.42
		for li in range(9):
			var lu := (float(li) + 0.5) / 9.0
			var lx := cx + (lu - 0.5) * span
			var ly := WATER_Y + 1.68 + sin(lu * PI) * 1.55
			for lz in [BRIDGE_Z_MIN + 0.14, BRIDGE_Z_MAX - 0.14]:
				var smi := MeshInstance3D.new()
				smi.mesh = g_sphere
				smi.material_override = boost_m
				smi.position = Vector3(lx, ly, lz)
				smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				boost_grp.add_child(smi)
		_bridge_boost_grps.append(boost_grp)

		# 仅在贴近湖岸与湖心亭两端设纤细桥墩，中间留出 14.5m 超大通畅水道！
		for px in [cx - 7.80, cx + 7.80]:
			var pier := StaticBody3D.new()
			pier.name = "BridgePier_%s" % bname
			pier.position = Vector3(px, BALL_Y, BRIDGE_CENTER_Z)
			pier.collision_layer = BILLIARDS_LAYER
			pier.collision_mask = BILLIARDS_LAYER
			pier.set_meta("billiards_tag", "pier")
			var ppm := PhysicsMaterial.new()
			ppm.bounce = 0.85
			ppm.friction = 0.0
			pier.physics_material_override = ppm
			var pcs := CollisionShape3D.new()
			var pcyl := CylinderShape3D.new()
			pcyl.radius = BRIDGE_PIER_RADIUS
			pcyl.height = 1.9
			pcs.shape = pcyl
			pier.add_child(pcs)
			_add_cyl_mesh(pier, BRIDGE_PIER_RADIUS * 0.94, BRIDGE_PIER_RADIUS * 1.04, 1.35, Vector3(0.0, 0.25, 0.0), pier_m, 14)
			var pring := MeshInstance3D.new()
			var ptm := TorusMesh.new()
			ptm.inner_radius = BRIDGE_PIER_RADIUS * 0.92
			ptm.outer_radius = BRIDGE_PIER_RADIUS * 1.04
			ptm.rings = 16
			pring.mesh = ptm
			pring.material_override = brass_m
			pring.position = Vector3(0.0, 0.06, 0.0)
			pier.add_child(pring)
			_arena_root.add_child(pier)

		# 过桥感应区（Area3D）
		var sensor := Area3D.new()
		sensor.name = "BridgeSensor_%s" % bname
		sensor.position = Vector3(cx, BALL_Y, BRIDGE_CENTER_Z)
		sensor.collision_layer = BILLIARDS_LAYER
		sensor.collision_mask = BILLIARDS_LAYER
		sensor.monitoring = true
		var scs := CollisionShape3D.new()
		var sbox := BoxShape3D.new()
		sbox.size = Vector3(14.0, 1.4, 0.95)
		scs.shape = sbox
		sensor.add_child(scs)
		sensor.body_entered.connect(_on_bridge_sensor_entered.bind(bi))
		_arena_root.add_child(sensor)


func _build_moon_zone() -> void:
	var moon_quad := MeshInstance3D.new()
	moon_quad.name = "MoonDoubleZone"
	var mq := QuadMesh.new()
	mq.size = Vector2(MOON_ZONE_RADIUS * 2.25, MOON_ZONE_RADIUS * 2.25)
	moon_quad.mesh = mq
	moon_quad.position = Vector3(MOON_ZONE_LOCAL.x, WATER_Y + 0.045, MOON_ZONE_LOCAL.y)
	moon_quad.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float time_val = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float outer_ring = smoothstep(0.92, 0.88, r) * smoothstep(0.79, 0.83, r);
	float inner_ring = smoothstep(0.68, 0.65, r) * smoothstep(0.60, 0.63, r);
	float dash = step(0.10, sin(ang * 14.0 + time_val * 1.4));
	float fill = smoothstep(0.86, 0.0, r) * 0.16;
	float pulse = 0.78 + 0.22 * sin(time_val * 2.5);
	float alpha = clamp((outer_ring * 0.95 + inner_ring * dash * 0.65 + fill) * pulse, 0.0, 1.0);
	ALBEDO = mix(vec3(0.72, 0.88, 1.0), vec3(1.0, 0.88, 0.44), outer_ring * 0.55);
	ALPHA = alpha;
}
"""
	_moon_shader_mat = ShaderMaterial.new()
	_moon_shader_mat.shader = sh
	moon_quad.material_override = _moon_shader_mat
	moon_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arena_root.add_child(moon_quad)


# ---------- 烤串加速铁盘 & 荷塘漩涡传送门 ----------

func _clear_stage_props() -> void:
	for ch in _props_root.get_children():
		ch.queue_free()
	_grill_bumpers.clear()
	_whirlpools.clear()


func _build_grill_bumper(bname: String, pos_xz: Vector2) -> void:
	var pos := Vector3(pos_xz.x, BALL_Y, pos_xz.y)
	var r := GRILL_RADIUS
	var sb := StaticBody3D.new()
	sb.name = bname
	sb.position = pos
	sb.collision_layer = BILLIARDS_LAYER
	sb.collision_mask = BILLIARDS_LAYER
	sb.set_meta("billiards_tag", "grill")
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.98
	pm.friction = 0.0
	sb.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 1.4
	cs.shape = cyl
	sb.add_child(cs)

	var wood_m := _make_mat(Color(0.24, 0.16, 0.10), 0.65)
	var iron_m := _make_mat(Color(0.14, 0.14, 0.16), 0.36, 0.88)
	var ember_m := _make_mat(Color(1.0, 0.32, 0.06), 0.32, 0.0, Color(1.0, 0.30, 0.04), 2.8)
	var ring_m := _make_mat(Color(1.0, 0.72, 0.22), 0.26, 0.84, Color(1.0, 0.58, 0.14), 1.75)
	var meat_m := _make_mat(Color(0.76, 0.32, 0.12), 0.38)
	var stick_m := _make_mat(Color(0.84, 0.70, 0.44), 0.72)

	_add_cyl_mesh(sb, r * 1.04, r * 0.96, 0.26, Vector3(0.0, WATER_Y - BALL_Y + 0.08, 0.0), wood_m, 20)
	_add_box_mesh(sb, Vector3(r * 1.18, 0.24, r * 1.02), Vector3(0.0, 0.14, 0.0), iron_m)
	_add_box_mesh(sb, Vector3(r * 0.98, 0.09, r * 0.80), Vector3(0.0, 0.25, 0.0), ember_m)
	for si in range(4):
		var sx := -r * 0.36 + float(si) * r * 0.24
		_add_cyl_mesh(sb, 0.022, 0.022, r * 1.06, Vector3(sx, 0.38, 0.0), stick_m, 8, Vector3(90.0, 0.0, 0.0))
		_add_box_mesh(sb, Vector3(0.15, 0.10, r * 0.48), Vector3(sx, 0.38, -0.05), meat_m)
	var bumper_ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r * 0.90
	tm.outer_radius = r * 1.05
	tm.rings = 24
	bumper_ring.mesh = tm
	bumper_ring.material_override = ring_m
	bumper_ring.position = Vector3(0.0, 0.12, 0.0)
	sb.add_child(bumper_ring)
	_props_root.add_child(sb)

	var sparks := GPUParticles3D.new()
	sparks.position = pos + Vector3(0.0, 0.48, 0.0)
	sparks.amount = 24
	sparks.lifetime = 0.48
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.emitting = false
	var pm_sp := ParticleProcessMaterial.new()
	pm_sp.direction = Vector3(0.0, 1.0, 0.0)
	pm_sp.spread = 72.0
	pm_sp.initial_velocity_min = 3.5
	pm_sp.initial_velocity_max = 7.2
	pm_sp.gravity = Vector3(0.0, -9.8, 0.0)
	sparks.process_material = pm_sp
	var qm := QuadMesh.new()
	qm.size = Vector2(0.16, 0.16)
	qm.material = _make_mat(Color(1.0, 0.72, 0.24), 0.2, 0.0, Color(1.0, 0.56, 0.14), 3.4)
	sparks.draw_pass_1 = qm
	_props_root.add_child(sparks)

	_grill_bumpers.append({"body": sb, "ring_mat": ring_m, "ember_mat": ember_m, "sparks": sparks, "pos_xz": pos_xz, "radius": r, "flash_t": 0.0})


func _build_whirlpool_pair(pos_a: Vector2, pos_b: Vector2) -> void:
	var colors := [Color(0.24, 0.92, 0.98), Color(1.0, 0.72, 0.24)]
	var positions := [pos_a, pos_b]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.24, 0.92, 0.98, 1.0);
uniform float time_val = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float spiral = sin(ang * 4.0 + r * 11.0 - time_val * 4.2);
	float band = smoothstep(0.95, 0.72, r) * smoothstep(0.12, 0.34, r);
	float swirl = band * (0.45 + 0.55 * smoothstep(-0.2, 0.8, spiral));
	float outer = smoothstep(0.98, 0.91, r) * smoothstep(0.84, 0.90, r);
	float core = smoothstep(0.32, 0.0, r) * 0.55;
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.98, 0.92), core + outer * 0.4);
	ALPHA = clamp(swirl * 0.82 + outer * 0.95 + core * 0.65, 0.0, 1.0);
}
"""
	for wi in range(2):
		var pxz: Vector2 = positions[wi]
		var col: Color = colors[wi]
		var area := Area3D.new()
		area.name = "Whirlpool_%s" % ("A" if wi == 0 else "B")
		area.position = Vector3(pxz.x, BALL_Y, pxz.y)
		area.collision_layer = BILLIARDS_LAYER
		area.collision_mask = BILLIARDS_LAYER
		area.monitoring = true
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = WHIRLPOOL_RADIUS * 0.86
		cyl.height = 1.4
		cs.shape = cyl
		area.add_child(cs)
		area.body_entered.connect(_on_whirlpool_entered.bind(wi))
		_props_root.add_child(area)

		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(WHIRLPOOL_RADIUS * 2.25, WHIRLPOOL_RADIUS * 2.25)
		mi.mesh = qm
		mi.position = Vector3(pxz.x, WATER_Y + 0.075, pxz.y)
		mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("tint", col)
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_props_root.add_child(mi)

		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = WHIRLPOOL_RADIUS * 0.90
		tm.outer_radius = WHIRLPOOL_RADIUS * 1.02
		tm.rings = 28
		rim.mesh = tm
		rim.material_override = _make_mat(col, 0.25, 0.1, col, 2.0)
		rim.position = Vector3(pxz.x, WATER_Y + 0.14, pxz.y)
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_props_root.add_child(rim)

		_whirlpools.append({"idx": wi, "pos_xz": pxz, "col": col, "mat": sm, "area": area})


# ---------- 大小混编三关阵型（48 / 56 / 64 盏） ----------

func _clear_balls() -> void:
	for b in _balls:
		if is_instance_valid(b):
			b.queue_free()
	_balls.clear()
	_cue_ball = null


func _is_spot_clear(pos_xz: Vector2, rad: float) -> bool:
	if absf(pos_xz.x) > LAKE_HALF_W - rad - 0.55:
		return false
	if absf(pos_xz.y) > LAKE_HALF_L - rad - 0.55:
		return false
	if pos_xz.length() < PAVILION_RADIUS + rad + 0.35:
		return false
	for g in _grill_bumpers:
		var gp: Vector2 = g["pos_xz"]
		if pos_xz.distance_to(gp) < float(g["radius"]) + rad + 0.35:
			return false
	for b in _balls:
		if is_instance_valid(b) and _local_xz(b).distance_to(pos_xz) < b.radius + rad + 0.18:
			return false
	return true


func _spawn_ball(kind: LanternBall.Kind, pos_xz: Vector2, rad: float, pair_id := 0, cp_col := Color(1.0, 0.40, 0.78)) -> LanternBall:
	var use_pos := pos_xz
	if not _is_spot_clear(use_pos, rad):
		for ring in range(1, 8):
			var dist := float(ring) * 0.48
			var found := false
			for ai in range(12):
				var a := float(ai) * TAU / 12.0
				var cand := pos_xz + Vector2(cos(a), sin(a)) * dist
				if _is_spot_clear(cand, rad):
					use_pos = cand
					found = true
					break
			if found:
				break
	var b := LanternBall.new()
	b.position = Vector3(use_pos.x, BALL_Y, use_pos.y)
	_balls_root.add_child(b)
	b.setup(kind, rad, BALL_Y, pair_id, cp_col, WATER_Y, DEFAULT_DAMP)
	b.collided.connect(_on_ball_collided)
	_balls.append(b)
	return b


func _spawn_arc(center: Vector2, arc_r: float, count: int, a0_deg: float, a1_deg: float, kind: LanternBall.Kind, rad: float) -> void:
	for i in range(count):
		var u := 0.5 if count == 1 else float(i) / float(count - 1)
		var a := deg_to_rad(lerpf(a0_deg, a1_deg, u))
		_spawn_ball(kind, center + Vector2(cos(a), sin(a)) * arc_r, rad)


func _spawn_layout_for_stage(idx: int) -> void:
	_clear_balls()
	_clear_stage_props()

	var rose := Color(1.0, 0.36, 0.78)
	var jade := Color(0.28, 0.94, 0.82)
	var gold := Color(1.0, 0.82, 0.24)

	# 先摆机关（烤串铁盘 & 漩涡传送门），确保球体生成自动避让
	match idx:
		1:
			# II · 双桥涡影：6 烤盘 + 对角中段漩涡
			for gp in [Vector2(-11.2, 8.4), Vector2(11.2, 8.4), Vector2(-11.2, -6.2), Vector2(11.2, -6.2), Vector2(-6.8, -15.6), Vector2(6.8, -15.6)]:
				_build_grill_bumper("GrillBumper", gp)
			_build_whirlpool_pair(Vector2(-14.8, 7.2), Vector2(14.8, -8.2))
		2:
			# III · 满湖鹊桥：6 烤盘 + 南北对角大跨度漩涡
			for gp in [Vector2(-11.4, 8.8), Vector2(11.4, 8.8), Vector2(-11.4, -7.0), Vector2(11.4, -7.0), Vector2(-7.8, -15.4), Vector2(7.8, -15.4)]:
				_build_grill_bumper("GrillBumper", gp)
			_build_whirlpool_pair(Vector2(-15.0, 11.8), Vector2(15.0, -11.8))
		_:
			# I · 八角初灯：4 烤盘 + 对角远近漩涡
			for gp in [Vector2(-10.8, 7.4), Vector2(10.8, 7.4), Vector2(-10.8, -7.8), Vector2(10.8, -7.8)]:
				_build_grill_bumper("GrillBumper", gp)
			_build_whirlpool_pair(Vector2(-14.2, 10.8), Vector2(14.2, -11.8))

	# 主灯（巨型 ~1.8m，位于南岸黄金发球位）
	_cue_ball = _spawn_ball(LanternBall.Kind.CUE, Vector2(0.0, 16.2), R_CUE)

	match idx:
		1:
			# ===== II · 双桥涡影（共 56 盏目标） =====
			# 南区紧凑保龄球箭阵（12）
			_spawn_ball(LanternBall.Kind.OIL, Vector2(0.0, 10.6), R_OIL)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(-1.60, 11.4), R_JAR)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(1.60, 11.4), R_JAR)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-1.85, 8.8), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(1.85, 8.8), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-5.4, 9.6), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(5.4, 9.6), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(-7.8, 12.4), R_JAR)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(7.8, 12.4), R_JAR)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-11.2, 13.6), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(11.2, 13.6), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(0.0, 6.2), R_NORM_BIG)
			# 左右桥口迎宾群（14）
			for sx in [-1.0, 1.0]:
				_spawn_ball(LanternBall.Kind.JAR, Vector2(sx * 7.2, 4.8), R_JAR)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 9.8, 3.6), R_NORM_BIG)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 12.8, 4.2), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 15.6, 3.4), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 8.4, -3.6), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 11.4, -3.2), R_NORM_BIG)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 15.2, -3.8), R_NORM_SM)
			# 湖心亭南北两翼（10）
			_spawn_arc(Vector2(0.0, 0.0), 5.6, 5, 210.0, 330.0, LanternBall.Kind.NORMAL, R_NORM_SM)
			_spawn_ball(LanternBall.Kind.OIL, Vector2(-6.6, -9.2), R_OIL)
			_spawn_ball(LanternBall.Kind.OIL, Vector2(6.6, -9.2), R_OIL)
			_spawn_ball(LanternBall.Kind.CP, Vector2(-12.2, -12.6), R_CP, 1, rose)
			_spawn_ball(LanternBall.Kind.CP, Vector2(-8.6, -12.0), R_CP, 1, rose)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(10.8, -13.4), R_NORM_BIG)
			# 北区月影双倍圈盛宴（14）+ 四角散灯（6）
			_spawn_ball(LanternBall.Kind.CP, Vector2(-2.2, -15.0), R_CP, 2, jade)
			_spawn_ball(LanternBall.Kind.CP, Vector2(2.2, -15.0), R_CP, 2, jade)
			_spawn_arc(MOON_ZONE_LOCAL, 3.8, 6, 20.0, 160.0, LanternBall.Kind.NORMAL, R_NORM_SM)
			_spawn_arc(MOON_ZONE_LOCAL, 3.8, 4, 210.0, 330.0, LanternBall.Kind.NORMAL, R_NORM_SM)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(-3.2, -18.8), R_JAR)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(3.2, -18.8), R_JAR)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-16.4, 15.8), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(16.4, 15.8), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-16.2, -17.6), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(16.2, -17.6), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-14.6, 11.4), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(14.6, 11.4), R_NORM_BIG)

		2:
			# ===== III · 满湖鹊桥（共 64 盏目标，3 对异色 CP + 4 油灯 + 10 小酒坛！） =====
			# 南区紧凑双羽开球阵（16）
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(0.0, 12.2), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(-1.45, 11.2), R_JAR)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(1.45, 11.2), R_JAR)
			_spawn_ball(LanternBall.Kind.OIL, Vector2(-2.95, 9.6), R_OIL)
			_spawn_ball(LanternBall.Kind.OIL, Vector2(2.95, 9.6), R_OIL)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(0.0, 9.6), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-6.6, 10.6), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(6.6, 10.6), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(-7.8, 13.8), R_JAR)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(7.8, 13.8), R_JAR)
			_spawn_ball(LanternBall.Kind.CP, Vector2(-2.4, 5.8), R_CP, 1, gold)
			_spawn_ball(LanternBall.Kind.CP, Vector2(2.4, 5.8), R_CP, 1, gold)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-11.4, 14.2), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(11.4, 14.2), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-15.4, 6.2), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(15.4, 6.2), R_NORM_SM)
			# 东西双桥夹道（16）
			for sx in [-1.0, 1.0]:
				_spawn_ball(LanternBall.Kind.JAR, Vector2(sx * 7.2, 4.6), R_JAR)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 10.2, 3.8), R_NORM_BIG)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 13.2, 4.0), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 16.0, 3.2), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.JAR, Vector2(sx * 7.6, -3.6), R_JAR)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 10.4, -3.2), R_NORM_BIG)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 13.4, -3.8), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 16.4, -3.4), R_NORM_SM)
			# 湖心北环玫瑰 CP 对 + 双油灯（12）
			_spawn_ball(LanternBall.Kind.CP, Vector2(-5.8, -7.8), R_CP, 2, rose)
			_spawn_ball(LanternBall.Kind.CP, Vector2(5.8, -7.8), R_CP, 2, rose)
			_spawn_ball(LanternBall.Kind.OIL, Vector2(-14.6, -10.4), R_OIL)
			_spawn_ball(LanternBall.Kind.OIL, Vector2(0.0, -7.2), R_OIL)
			_spawn_arc(Vector2(0.0, 0.0), 5.6, 4, 225.0, 315.0, LanternBall.Kind.NORMAL, R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-9.6, -11.6), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(9.6, -11.6), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-14.8, -16.8), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(14.8, -16.8), R_NORM_SM)
			# 北区月影翡翠 CP 盛典（20）
			_spawn_ball(LanternBall.Kind.CP, Vector2(-2.2, -14.8), R_CP, 3, jade)
			_spawn_ball(LanternBall.Kind.CP, Vector2(2.2, -14.8), R_CP, 3, jade)
			_spawn_arc(MOON_ZONE_LOCAL, 3.85, 8, 12.0, 168.0, LanternBall.Kind.NORMAL, R_NORM_SM)
			_spawn_arc(MOON_ZONE_LOCAL, 3.85, 6, 198.0, 342.0, LanternBall.Kind.NORMAL, R_NORM_SM)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(-3.4, -19.2), R_JAR)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(3.4, -19.2), R_JAR)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-16.8, 16.6), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(16.8, 16.6), R_NORM_SM)

		_:
			# ===== I · 八角初灯（共 48 盏目标，大湖开局爽爆！） =====
			# 前段紧凑保龄球箭阵（12，开球一杆爆亮大片！）
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(0.0, 11.4), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-0.92, 9.85), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(0.92, 9.85), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(-2.25, 9.25), R_JAR)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(2.25, 9.25), R_JAR)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(0.0, 8.20), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-1.55, 7.65), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(1.55, 7.65), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-6.6, 11.8), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(6.6, 11.8), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(-9.6, 13.8), R_JAR)
			_spawn_ball(LanternBall.Kind.JAR, Vector2(9.6, 13.8), R_JAR)
			# 东西对称桥洞引路灯（14）
			for sx in [-1.0, 1.0]:
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 7.8, 4.4), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 11.2, 3.8), R_NORM_BIG)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 14.8, 4.2), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 8.4, -3.8), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 11.6, -3.6), R_NORM_BIG)
				_spawn_ball(LanternBall.Kind.NORMAL, Vector2(sx * 15.2, -3.8), R_NORM_SM)
				_spawn_ball(LanternBall.Kind.JAR, Vector2(sx * 16.0, 8.2), R_JAR)
			# 湖心亭北半环（6）——把一盏油灯调入开球破冰爽区？保留双油灯北翼，另把前段阵尖换大油灯！
			_spawn_arc(Vector2(0.0, 0.0), 5.8, 4, 215.0, 325.0, LanternBall.Kind.NORMAL, R_NORM_SM)
			_spawn_ball(LanternBall.Kind.OIL, Vector2(-6.2, -9.8), R_OIL)
			_spawn_ball(LanternBall.Kind.OIL, Vector2(6.2, -9.8), R_OIL)
			# 北湖月影双倍圈 + 玫瑰 CP 对（16）
			_spawn_ball(LanternBall.Kind.CP, Vector2(-2.2, -14.8), R_CP, 1, rose)
			_spawn_ball(LanternBall.Kind.CP, Vector2(2.2, -14.8), R_CP, 1, rose)
			_spawn_arc(MOON_ZONE_LOCAL, 3.85, 6, 18.0, 162.0, LanternBall.Kind.NORMAL, R_NORM_SM)
			_spawn_arc(MOON_ZONE_LOCAL, 3.85, 4, 210.0, 330.0, LanternBall.Kind.NORMAL, R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-13.8, -16.2), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(13.8, -16.2), R_NORM_SM)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(-9.6, -15.6), R_NORM_BIG)
			_spawn_ball(LanternBall.Kind.NORMAL, Vector2(9.6, -15.6), R_NORM_BIG)

	total_targets = _balls.size() - 1
	_recount_lit()


func _recount_lit() -> void:
	var c := 0
	for b in _balls:
		if not is_instance_valid(b) or b.kind == LanternBall.Kind.CUE:
			continue
		if b.lit or b.cp_merged:
			c += 1
	lit_count = c


# ---------- 预测线与蓄力指示 ----------

func _build_prediction_visuals() -> void:
	_pred_shape = CylinderShape3D.new()
	_pred_shape.radius = R_CUE * 0.94
	_pred_shape.height = 0.55

	_pred_imm = ImmediateMesh.new()
	_pred_mesh_inst = MeshInstance3D.new()
	_pred_mesh_inst.name = "PredictionLines"
	_pred_mesh_inst.mesh = _pred_imm
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.vertex_color_use_as_albedo = true
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.no_depth_test = true
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pred_mesh_inst.material_override = pmat
	_pred_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arena_root.add_child(_pred_mesh_inst)

	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.vertex_color_use_as_albedo = true
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.no_depth_test = false # 水面漩涡/CP 引导线正常被亭顶与石桥遮挡，空间层次更真实！
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_link_imm = ImmediateMesh.new()
	_link_inst = MeshInstance3D.new()
	_link_inst.name = "AffinityAndPortalLinks"
	_link_inst.mesh = _link_imm
	_link_inst.material_override = lmat
	_link_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arena_root.add_child(_link_inst)

	_pred_dots.clear()
	for i in range(4):
		var dm := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.34
		sm.height = 0.24
		dm.mesh = sm
		dm.material_override = _make_mat(Color(1.0, 0.90, 0.44), 0.2, 0.0, Color(1.0, 0.84, 0.32), 2.5, 0.95)
		dm.visible = false
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arena_root.add_child(dm)
		_pred_dots.append(dm)

	_slingshot_mat = _make_mat(Color(1.0, 0.78, 0.24), 0.2, 0.0, Color(1.0, 0.72, 0.18), 2.3, 0.90)
	_slingshot_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = R_CUE * 1.18
	tm.outer_radius = R_CUE * 1.38
	tm.rings = 30
	_slingshot_ring.mesh = tm
	_slingshot_ring.material_override = _slingshot_mat
	_slingshot_ring.visible = false
	_slingshot_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arena_root.add_child(_slingshot_ring)


func _clear_prediction() -> void:
	if _pred_imm != null:
		_pred_imm.clear_surfaces()
	for d in _pred_dots:
		d.visible = false
	if _slingshot_ring != null:
		_slingshot_ring.visible = false


func _draw_dashed_ribbon(imm: ImmediateMesh, p0: Vector3, p1: Vector3, width: float, col: Color, dash_len := 1.05, gap_len := 0.62, y_val := WATER_Y + 0.36) -> void:
	var diff := p1 - p0
	diff.y = 0.0
	var total_len := diff.length()
	if total_len < 0.08:
		return
	var dir := diff / total_len
	var side := Vector3(-dir.z, 0.0, dir.x) * (width * 0.5)
	var dist := 0.0
	while dist < total_len:
		var seg_end := minf(dist + dash_len, total_len)
		var a := Vector3(p0.x + dir.x * dist, y_val, p0.z + dir.z * dist)
		var b := Vector3(p0.x + dir.x * seg_end, y_val, p0.z + dir.z * seg_end)
		var fade := 1.0 - (dist / maxf(total_len, 1.0)) * 0.38
		var c := Color(col.r, col.g, col.b, col.a * fade)
		imm.surface_set_color(c); imm.surface_add_vertex(a - side)
		imm.surface_set_color(c); imm.surface_add_vertex(a + side)
		imm.surface_set_color(c); imm.surface_add_vertex(b + side)
		imm.surface_set_color(c); imm.surface_add_vertex(a - side)
		imm.surface_set_color(c); imm.surface_add_vertex(b + side)
		imm.surface_set_color(c); imm.surface_add_vertex(b - side)
		dist = seg_end + gap_len


func _update_prediction_line() -> void:
	_clear_prediction()
	if not _lmb_dragging or state != PlayState.AIMING or _cue_ball == null or _aim_power < 0.02:
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return

	_slingshot_ring.visible = true
	_slingshot_ring.position = Vector3(_cue_ball.position.x, WATER_Y + 0.24, _cue_ball.position.z)
	var ring_sc := lerpf(1.0, 1.56, _aim_power)
	_slingshot_ring.scale = Vector3(ring_sc, 1.0, ring_sc)
	var charge_col := Color(1.0, 0.88, 0.36).lerp(Color(1.0, 0.30, 0.14), _aim_power)
	_slingshot_mat.albedo_color = charge_col
	_slingshot_mat.emission = charge_col

	var pos := _cue_ball.global_position
	pos.y = global_position.y + BALL_Y
	var dir := Vector3(_aim_dir.x, 0.0, _aim_dir.z).normalized()
	var remaining := lerpf(12.0, 42.0, _aim_power)
	var dot_i := 0
	var excl: Array[RID] = [_cue_ball.get_rid()]

	_pred_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for seg_i in range(3):
		if remaining < 0.6:
			break
		var qp := PhysicsShapeQueryParameters3D.new()
		qp.shape = _pred_shape
		qp.transform = Transform3D(Basis.IDENTITY, pos)
		qp.motion = dir * remaining
		qp.collision_mask = BILLIARDS_LAYER
		qp.exclude = excl
		var cast := space.cast_motion(qp)
		if cast.size() < 2 or cast[0] >= 0.999:
			_draw_dashed_ribbon(_pred_imm, pos - global_position, (pos + dir * remaining) - global_position, 0.24, charge_col)
			break
		var safe_f: float = maxf(0.0, cast[0])
		var hit_pos := pos + dir * (remaining * safe_f)
		hit_pos.y = pos.y
		var seg_col := charge_col if seg_i == 0 else (Color(1.0, 0.78, 0.44, 0.84) if seg_i == 1 else Color(0.76, 0.90, 1.0, 0.70))
		_draw_dashed_ribbon(_pred_imm, pos - global_position, hit_pos - global_position, 0.26 if seg_i == 0 else 0.20, seg_col)

		var qp_info := PhysicsShapeQueryParameters3D.new()
		qp_info.shape = _pred_shape
		qp_info.transform = Transform3D(Basis.IDENTITY, pos + dir * (remaining * maxf(safe_f, cast[1]) + 0.04))
		qp_info.collision_mask = BILLIARDS_LAYER
		qp_info.exclude = excl
		var info := space.get_rest_info(qp_info)
		if info.is_empty():
			var rq := PhysicsRayQueryParameters3D.create(pos, pos + dir * remaining, BILLIARDS_LAYER, excl)
			var rhit := space.intersect_ray(rq)
			if rhit.is_empty():
				break
			info = {"normal": rhit["normal"], "point": rhit["position"], "collider_id": rhit["collider_id"]}

		var n: Vector3 = info.get("normal", -dir)
		n.y = 0.0
		n = (-dir) if n.length() < 0.01 else n.normalized()

		if dot_i < _pred_dots.size():
			_pred_dots[dot_i].visible = true
			_pred_dots[dot_i].position = Vector3(hit_pos.x - global_position.x, WATER_Y + 0.40, hit_pos.z - global_position.z)
			dot_i += 1

		var cid := int(info.get("collider_id", 0))
		var col_obj: Object = instance_from_id(cid) if cid != 0 else null
		if col_obj is LanternBall:
			var knock_dir := (-n).normalized()
			var tp: Vector3 = (col_obj as LanternBall).position
			_draw_dashed_ribbon(_pred_imm, tp, tp + knock_dir * 6.5, 0.22, Color(0.56, 0.96, 0.88, 0.92), 0.90, 0.50)
			if dot_i < _pred_dots.size():
				_pred_dots[dot_i].visible = true
				_pred_dots[dot_i].position = Vector3(tp.x, WATER_Y + 0.40, tp.z)
				dot_i += 1
			var tangent := dir - n * dir.dot(n)
			if tangent.length() > 0.15:
				_draw_dashed_ribbon(_pred_imm, hit_pos - global_position, (hit_pos - global_position) + tangent.normalized() * 3.8, 0.16, Color(1.0, 0.90, 0.56, 0.58), 0.72, 0.48)
			break

		remaining -= remaining * safe_f
		dir = dir.bounce(n)
		dir.y = 0.0
		if dir.length() < 0.01:
			break
		dir = dir.normalized()
		pos = hit_pos + n * 0.06
	_pred_imm.surface_end()


# ---------- 对象池水波 ----------

func _build_ripple_pool() -> void:
	_ripple_pool.clear()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 ring_color : source_color = vec4(1.0, 0.85, 0.45, 1.0);
uniform float progress = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float rad = mix(0.14, 0.94, progress);
	float width = mix(0.18, 0.07, progress);
	float ring = smoothstep(rad + width, rad, r) * smoothstep(rad - width, rad, r);
	float alpha = ring * (1.0 - progress) * ring_color.a;
	ALBEDO = ring_color.rgb;
	ALPHA = alpha;
}
"""
	for i in range(36):
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.0, 1.0)
		mi.mesh = qm
		mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("progress", 1.0)
		mi.material_override = sm
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arena_root.add_child(mi)
		_ripple_pool.append({"node": mi, "mat": sm, "t": 1.0, "dur": 0.55, "max_scale": 3.2, "active": false})


func _spawn_ripple(world_pos: Vector3, col: Color, max_scale := 3.4, dur := 0.58) -> void:
	if _ripple_pool.is_empty():
		return
	var r: Dictionary = _ripple_pool[_ripple_cursor]
	_ripple_cursor = (_ripple_cursor + 1) % _ripple_pool.size()
	var n: MeshInstance3D = r["node"]
	n.global_position = Vector3(world_pos.x, global_position.y + WATER_Y + 0.08, world_pos.z)
	n.scale = Vector3.ONE * 0.6
	n.visible = true
	var sm: ShaderMaterial = r["mat"]
	sm.set_shader_parameter("ring_color", col)
	sm.set_shader_parameter("progress", 0.0)
	r["t"] = 0.0
	r["dur"] = dur
	r["max_scale"] = max_scale
	r["active"] = true


func _update_ripples(delta: float) -> void:
	for r in _ripple_pool:
		if not bool(r["active"]):
			continue
		var nt := float(r["t"]) + delta
		var dur := float(r["dur"])
		if nt >= dur:
			r["active"] = false
			(r["node"] as MeshInstance3D).visible = false
			continue
		r["t"] = nt
		var prog := nt / dur
		var sc := lerpf(0.65, float(r["max_scale"]), prog)
		(r["node"] as MeshInstance3D).scale = Vector3(sc, sc, 1.0)
		(r["mat"] as ShaderMaterial).set_shader_parameter("progress", prog)


# ---------- 自带大湖烟花 ----------

func _launch_lake_firework(local_x: float, local_z: float) -> void:
	if _fw_root == null:
		return
	var bx := clampf(local_x, -LAKE_HALF_W + 4.0, LAKE_HALF_W - 4.0)
	var bz := clampf(local_z, -LAKE_HALF_L + 4.0, LAKE_HALF_L - 4.0)
	var palette := [
		Color(1.0, 0.36, 0.32),
		Color(1.0, 0.86, 0.28),
		Color(0.32, 0.94, 0.98),
		Color(1.0, 0.48, 0.84),
		Color(0.52, 1.0, 0.58),
	]
	var col: Color = palette[_rng.randi() % palette.size()]
	var sm := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.26
	sph.height = 0.52
	sm.mesh = sph
	sm.material_override = _make_mat(col, 0.2, 0.0, col, 4.2)
	sm.position = Vector3(bx, WATER_Y + 0.5, bz)
	_fw_root.add_child(sm)
	_fw_shells.append({
		"node": sm,
		"pos": Vector3(bx, WATER_Y + 0.5, bz),
		"target_y": _rng.randf_range(8.5, 13.5),
		"vy": _rng.randf_range(14.0, 18.0),
		"col": col,
	})


func _update_fireworks(delta: float) -> void:
	for i in range(_fw_shells.size() - 1, -1, -1):
		var sh: Dictionary = _fw_shells[i]
		var pos: Vector3 = sh["pos"]
		pos.y += float(sh["vy"]) * delta
		sh["pos"] = pos
		var nd: MeshInstance3D = sh["node"]
		nd.position = pos
		if pos.y >= float(sh["target_y"]):
			var col: Color = sh["col"]
			nd.queue_free()
			_fw_shells.remove_at(i)
			_burst_lake_firework(pos, col)
	for i in range(_fw_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _fw_sparks[i]
		var age := float(sp["age"]) + delta
		var life := float(sp["life"])
		var nd: MeshInstance3D = sp["node"]
		if age >= life or not is_instance_valid(nd):
			if is_instance_valid(nd): nd.queue_free()
			_fw_sparks.remove_at(i)
			continue
		sp["age"] = age
		var vel: Vector3 = sp["vel"]
		vel.y -= 7.8 * delta
		vel *= maxf(0.0, 1.0 - delta * 0.85)
		sp["vel"] = vel
		nd.position += vel * delta
		var s := 1.0 - age / life
		nd.scale = Vector3.ONE * maxf(0.08, s)


func _burst_lake_firework(pos: Vector3, col: Color) -> void:
	_play_sfx(_wav_fw_pop, -5.0, _rng.randf_range(0.90, 1.15))
	var mat := _make_mat(col, 0.2, 0.0, col, 3.8)
	var sph := SphereMesh.new()
	sph.radius = 0.20
	sph.height = 0.40
	for _k in range(28):
		var th := _rng.randf_range(0.0, TAU)
		var ph := _rng.randf_range(-0.4, 1.35)
		var spd := _rng.randf_range(4.5, 11.5)
		var vel := Vector3(cos(th) * cos(ph) * spd, sin(ph) * spd + 1.5, sin(th) * cos(ph) * spd)
		var mi := MeshInstance3D.new()
		mi.mesh = sph
		mi.material_override = mat
		mi.position = pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fw_root.add_child(mi)
		_fw_sparks.append({"node": mi, "vel": vel, "age": 0.0, "life": _rng.randf_range(0.85, 1.45)})


func _clear_fireworks() -> void:
	for sh in _fw_shells:
		var n: Node = sh.get("node")
		if is_instance_valid(n): n.queue_free()
	_fw_shells.clear()
	for sp in _fw_sparks:
		var n: Node = sp.get("node")
		if is_instance_valid(n): n.queue_free()
	_fw_sparks.clear()


# ---------- 碰撞、连环传火、CP 撮合、油灯爆燃、烤盘、湖心亭、双桥、漩涡 ----------

func _on_ball_collided(ball: LanternBall, other: Node) -> void:
	if not active or state != PlayState.MOVING:
		return
	var now_ms := Time.get_ticks_msec()
	var id_a := ball.get_instance_id()
	var id_b := other.get_instance_id()
	var pair_key := "%d_%d" % [mini(id_a, id_b), maxi(id_a, id_b)]
	if now_ms - int(_last_hit_pair_ms.get(pair_key, -999)) < 75:
		return
	_last_hit_pair_ms[pair_key] = now_ms

	if other is LanternBall:
		var ob := other as LanternBall
		if ob.cp_merged or ball.cp_merged:
			return
		var mid := (ball.global_position + ob.global_position) * 0.5
		_spawn_ripple(mid, Color(1.0, 0.86, 0.46), 3.0, 0.48)

		var lit_new := false
		if ball.lit and not ob.lit:
			if ob.set_lit(true):
				lit_new = true
				_on_lantern_lit(ob)
		elif ob.lit and not ball.lit:
			if ball.set_lit(true):
				lit_new = true
				_on_lantern_lit(ball)

		if ball.kind == LanternBall.Kind.JAR or ob.kind == LanternBall.Kind.JAR:
			_play_sfx(_wav_jar, -5.0, _pentatonic_pitch(shot_note_idx) * 1.15)
		else:
			_play_pentatonic_hit(lit_new)

		if ball.kind == LanternBall.Kind.CP and ob.kind == LanternBall.Kind.CP and ball.pair_id == ob.pair_id:
			_trigger_cp_merge(ball, ob)
			return

		if ball.kind == LanternBall.Kind.OIL and not ball.oil_detonated and (ob.lit or ob.kind == LanternBall.Kind.JAR):
			_trigger_oil_blast(ball)
		elif ob.kind == LanternBall.Kind.OIL and not ob.oil_detonated and (ball.lit or ball.kind == LanternBall.Kind.JAR):
			_trigger_oil_blast(ob)
		return

	if other is StaticBody3D:
		var tag := String(other.get_meta("billiards_tag", "wall"))
		match tag:
			"grill":
				var v := ball.linear_velocity
				v.y = 0.0
				var spd := maxf(v.length() * 1.35, 14.0)
				spd = minf(spd, MAX_BALL_SPEED)
				var normal := (ball.position - (other as Node3D).position)
				normal.y = 0.0
				if v.length() > 0.25:
					ball.linear_velocity = v.normalized() * spd
				elif normal.length() > 0.01:
					ball.linear_velocity = normal.normalized() * spd
				score += 20
				_flash_grill_bumper(other)
				_spawn_ripple(ball.global_position, Color(1.0, 0.42, 0.14), 4.4, 0.54)
				_play_sfx(_wav_grill, -4.0, randf_range(0.95, 1.14))
				_trigger_hitstop()
				_cam_shake = maxf(_cam_shake, 0.30)
				_spawn_popup("烤盘弹射 ×1.35！+20", Color(1.0, 0.56, 0.22))
				_refresh_hud()
			"pavilion":
				var pv := ball.linear_velocity
				pv.y = 0.0
				var out_n := Vector3(ball.position.x, 0.0, ball.position.z).normalized()
				var pspd := clampf(maxf(pv.length() * 1.12, 11.5), 11.5, MAX_BALL_SPEED)
				ball.linear_velocity = out_n * pspd if pv.length() < 0.5 else (pv.normalized() * 0.65 + out_n * 0.35).normalized() * pspd
				if now_ms - _last_pavilion_hit_ms > 900:
					_last_pavilion_hit_ms = now_ms
					score += 35
					_pavilion_flash_t = 0.65
					if _pavilion_sparks != null:
						_pavilion_sparks.restart()
					_spawn_ripple(global_position + Vector3(0.0, WATER_Y, 0.0), Color(0.32, 0.96, 0.84), 10.5, 0.72)
					_play_sfx(_wav_pavilion, -3.5, randf_range(0.96, 1.08))
					_trigger_hitstop()
					_cam_shake = maxf(_cam_shake, 0.36)
					_spawn_popup("湖心琉璃亭鸣 +35！", Color(0.46, 1.0, 0.88))
					_refresh_hud()
			_:
				_play_pentatonic_hit(false)
				_spawn_ripple(ball.global_position, Color(0.84, 0.90, 1.0, 0.75), 2.2, 0.40)


func _on_whirlpool_entered(body: Node, portal_idx: int) -> void:
	if not active or state != PlayState.MOVING or _whirlpools.size() < 2:
		return
	if not (body is LanternBall):
		return
	var b := body as LanternBall
	if b.cp_merged or b.portal_cd > 0.0:
		return
	var dest_idx := 1 - portal_idx
	var dest_xz: Vector2 = _whirlpools[dest_idx]["pos_xz"]
	var v := b.linear_velocity
	v.y = 0.0
	var spd := clampf(maxf(v.length() * 1.08, 13.0), 13.0, MAX_BALL_SPEED)
	var out_dir: Vector3 = v.normalized() if v.length() > 0.5 else Vector3(-dest_xz.x, 0.0, -dest_xz.y).normalized()
	# 若出口指向贴墙方向，轻柔折回湖心以免卡死在边界
	var test_pos := dest_xz + Vector2(out_dir.x, out_dir.z) * (WHIRLPOOL_RADIUS + b.radius + 1.2)
	if absf(test_pos.x) > LAKE_HALF_W - 1.2:
		out_dir.x = -out_dir.x
	if absf(test_pos.y) > LAKE_HALF_L - 1.2:
		out_dir.z = -out_dir.z
	out_dir = out_dir.normalized()

	var src_xz: Vector2 = _whirlpools[portal_idx]["pos_xz"]
	_spawn_ripple(global_position + Vector3(src_xz.x, WATER_Y, src_xz.y), _whirlpools[portal_idx]["col"], 6.4, 0.65)
	var exit_xz := dest_xz + Vector2(out_dir.x, out_dir.z) * (WHIRLPOOL_RADIUS + b.radius + 0.45)
	exit_xz.x = clampf(exit_xz.x, -LAKE_HALF_W + b.radius + 0.6, LAKE_HALF_W - b.radius - 0.6)
	exit_xz.y = clampf(exit_xz.y, -LAKE_HALF_L + b.radius + 0.6, LAKE_HALF_L - b.radius - 0.6)
	b.position = Vector3(exit_xz.x, BALL_Y, exit_xz.y)
	b.linear_velocity = out_dir * spd
	b.portal_cd = 0.72
	_spawn_ripple(global_position + Vector3(exit_xz.x, WATER_Y, exit_xz.y), _whirlpools[dest_idx]["col"], 6.8, 0.65)
	score += 25
	_play_sfx(_wav_portal, -3.5, randf_range(0.95, 1.12))
	_spawn_popup("漩涡跃迁 +25！", Color(0.42, 0.96, 1.0))
	if b.kind == LanternBall.Kind.CUE:
		big_moment.emit("portal")
	_refresh_hud()


func _on_bridge_sensor_entered(body: Node, bridge_idx: int) -> void:
	if not active or state != PlayState.MOVING:
		return
	if not (body is LanternBall):
		return
	if bridge_idx == 0 and west_bridge_done:
		return
	if bridge_idx == 1 and east_bridge_done:
		return
	if bridge_idx == 0:
		west_bridge_done = true
	else:
		east_bridge_done = true
	bridge_bonus_used = true
	shots_left += 1
	score += 50
	if bridge_idx < _bridge_boost_grps.size():
		_bridge_boost_grps[bridge_idx].visible = true
	bridge_lights_boosted.emit(true)
	var b_pos := Vector3(-11.5 if bridge_idx == 0 else 11.5, WATER_Y, BRIDGE_CENTER_Z)
	_play_sfx(_wav_bridge, -3.5, 1.0 + float(bridge_idx) * 0.08)
	_spawn_ripple(global_position + b_pos, Color(1.0, 0.86, 0.40), 7.8, 0.82)
	_spawn_popup("%s顺风 +1 杆！" % ("西桥" if bridge_idx == 0 else "东桥"), Color(1.0, 0.90, 0.42))
	if west_bridge_done and east_bridge_done:
		_launch_lake_firework(0.0, -4.0)
	_refresh_hud()


func _on_lantern_lit(ball: LanternBall) -> void:
	shot_combo += 1
	if shot_combo > max_combo:
		max_combo = shot_combo
	var base_pts := 25
	match ball.kind:
		LanternBall.Kind.JAR: base_pts = 30
		LanternBall.Kind.CP: base_pts = 45
		LanternBall.Kind.OIL: base_pts = 40
	score += base_pts + mini(shot_combo - 1, 14) * 5
	_recount_lit()
	_update_macro_lights()
	_spawn_ripple(ball.global_position, Color(1.0, 0.72, 0.44), 3.6, 0.52)
	if shot_combo == 5:
		_cam_shake = maxf(_cam_shake, 0.24)
		big_moment.emit("combo")
		_spawn_popup("连环传火 ×5！", Color(1.0, 0.84, 0.32))
	elif shot_combo >= 8 and shot_combo % 2 == 0:
		_cam_shake = maxf(_cam_shake, 0.30)
		_spawn_popup("火树银花 ×%d！" % shot_combo, Color(1.0, 0.72, 0.28))
	_refresh_hud()


func _trigger_cp_merge(a: LanternBall, b: LanternBall) -> void:
	if a.cp_merged or b.cp_merged:
		return
	a.set_lit(false)
	b.set_lit(false)
	a.cp_merged = true
	b.cp_merged = true
	a.freeze = true
	b.freeze = true
	a.collision_layer = 0
	a.collision_mask = 0
	b.collision_layer = 0
	b.collision_mask = 0

	cp_matches += 1
	score += 220
	var center := (a.position + b.position) * 0.5
	center.y = BALL_Y

	_recount_lit()
	_update_macro_lights()
	_play_sfx(_wav_cp, -2.5, 1.0)
	_trigger_hitstop()
	_cam_shake = maxf(_cam_shake, 0.50)
	_spawn_ripple(global_position + center, Color(1.0, 0.42, 0.82), 9.5, 0.90)
	_launch_lake_firework(center.x, center.z)
	firework_requested.emit(center.z)
	big_moment.emit("cp")
	_spawn_popup("姻缘撮合 +220！", Color(1.0, 0.56, 0.88))

	_radial_shockwave(center, 8.2, 16.5)

	var asc := create_tween()
	asc.set_parallel(true)
	for pair_ball in [a, b]:
		var target_top := center + Vector3(0.0, 10.5, 0.0)
		asc.tween_property(pair_ball, "position", target_top, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		asc.tween_property(pair_ball, "rotation:y", pair_ball.rotation.y + TAU * 2.5, 1.35)
		asc.tween_property(pair_ball, "scale", Vector3.ONE * 0.25, 1.35)
	asc.chain().tween_callback(a.hide)
	asc.parallel().tween_callback(b.hide)
	_cp_tweens.append(asc)
	_refresh_hud()


func _kill_cp_tweens() -> void:
	for tw in _cp_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_cp_tweens.clear()


func _trigger_oil_blast(oil: LanternBall) -> void:
	if oil.oil_detonated:
		return
	oil.oil_detonated = true
	if not oil.lit:
		oil.set_lit(true)
		_on_lantern_lit(oil)
	var center := oil.position
	center.y = BALL_Y
	_play_sfx(_wav_oil, -3.0, randf_range(0.95, 1.08))
	_trigger_hitstop()
	_cam_shake = maxf(_cam_shake, 0.44)
	_spawn_ripple(global_position + center, Color(1.0, 0.46, 0.14), OIL_BLAST_RADIUS * 2.0, 0.78)
	_spawn_popup("油灯爆燃 · 点亮一片！", Color(1.0, 0.58, 0.22))
	_radial_shockwave(center, OIL_BLAST_RADIUS, 18.0)


func _radial_shockwave(center_local: Vector3, radius: float, strength: float) -> void:
	for b in _balls:
		if not is_instance_valid(b) or b.cp_merged:
			continue
		var diff := b.position - center_local
		diff.y = 0.0
		var dist := diff.length()
		if dist < 0.01 or dist > radius:
			continue
		var push_dir := diff / dist
		var falloff := 1.0 - (dist / radius) * 0.55
		b.apply_central_impulse(push_dir * strength * falloff)
		if not b.lit:
			if b.set_lit(true):
				_on_lantern_lit(b)


func _flash_grill_bumper(body: Node) -> void:
	for g in _grill_bumpers:
		if g["body"] == body:
			g["flash_t"] = 0.42
			var sp: GPUParticles3D = g.get("sparks")
			if sp != null:
				sp.restart()
			break


func _update_macro_lights() -> void:
	var ratio := float(lit_count) / float(maxi(1, total_targets))
	for ol in _macro_lights:
		ol.light_energy = lerpf(0.36, 0.96, ratio)


# ---------- 五声音阶 SFX + 极短顿帧 ----------

func _pentatonic_pitch(idx: int) -> float:
	var ci := clampi(idx, 0, PENTATONIC_HZ.size() - 1)
	return float(PENTATONIC_HZ[ci]) / 392.00


func _play_pentatonic_hit(bright := false) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if now - _last_sfx_time < SFX_COOLDOWN_SEC:
		return
	_last_sfx_time = now
	var pitch := _pentatonic_pitch(shot_note_idx)
	_play_sfx(_wav_clack, -4.5 if bright else -8.0, pitch)
	shot_note_idx = mini(shot_note_idx + 1, PENTATONIC_HZ.size() - 1)


func _trigger_hitstop() -> void:
	_hitstop_gen += 1
	var my_gen := _hitstop_gen
	Engine.time_scale = 0.25
	var tmr := get_tree().create_timer(0.042, true, false, true)
	tmr.timeout.connect(_on_hitstop_timeout.bind(my_gen))


func _on_hitstop_timeout(gen: int) -> void:
	if _hitstop_gen == gen:
		Engine.time_scale = 1.0


func _force_reset_time_scale() -> void:
	_hitstop_gen += 1
	Engine.time_scale = 1.0


# ---------- 主循环 ----------

func _physics_process(delta: float) -> void:
	if not active:
		return

	# 温柔软磁吸：同色 CP 灯接近且速度适中时轻轻牵引合体
	for i in range(_balls.size()):
		var a := _balls[i]
		if not is_instance_valid(a) or a.kind != LanternBall.Kind.CP or a.cp_merged:
			continue
		for j in range(i + 1, _balls.size()):
			var b := _balls[j]
			if not is_instance_valid(b) or b.kind != LanternBall.Kind.CP or b.cp_merged or b.pair_id != a.pair_id:
				continue
			var d := b.position - a.position
			d.y = 0.0
			var dist := d.length()
			var gap := dist - (a.radius + b.radius)
			if gap < CP_MAGNET_GAP and dist > 0.05 and a.linear_velocity.length() < 6.5 and b.linear_velocity.length() < 6.5:
				var pull := d.normalized() * 8.5 * delta
				a.apply_central_impulse(pull)
				b.apply_central_impulse(-pull)

	if state == PlayState.MOVING:
		_shot_elapsed += delta
		if _shot_elapsed >= MAX_SHOT_WAIT_SEC and not _fast_stop_pressed:
			_fast_stop_pressed = true
			for b in _balls:
				if is_instance_valid(b) and not b.cp_merged:
					b.set_fast_stop(true, 8.2)
		if _shot_elapsed > 0.25:
			var all_slow := true
			for b in _balls:
				if is_instance_valid(b) and not b.cp_merged and not b.freeze:
					if b.linear_velocity.length() >= STOP_SPEED_EPS:
						all_slow = false
						break
			if all_slow:
				state = PlayState.SETTLING
				_settle_timer = 0.0
				for b in _balls:
					if is_instance_valid(b) and not b.cp_merged:
						b.set_fast_stop(true, 12.0)
	elif state == PlayState.SETTLING:
		_settle_timer += delta
		if _settle_timer >= SETTLE_HOLD_SEC:
			_finish_current_shot()


func _finish_current_shot() -> void:
	for b in _balls:
		if is_instance_valid(b) and not b.cp_merged:
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
			b.set_fast_stop(false, DEFAULT_DAMP)

	_recount_lit()
	_update_macro_lights()
	_refresh_hud()

	if lit_count >= total_targets:
		_finish_round(true)
		return
	if shots_left <= 0:
		_finish_round(false)
		return

	_apply_anti_stuck_tween()
	state = PlayState.AIMING
	_refresh_hud()


func _apply_anti_stuck_tween() -> void:
	if _cue_ball == null or not is_instance_valid(_cue_ball):
		return
	var p := _cue_ball.position
	var nx := p.x
	var nz := p.z
	var needs_nudge := false

	if nx < -LAKE_HALF_W + 1.55:
		nx = -LAKE_HALF_W + 2.15
		needs_nudge = true
	elif nx > LAKE_HALF_W - 1.55:
		nx = LAKE_HALF_W - 2.15
		needs_nudge = true
	if nz > LAKE_HALF_L - 1.55:
		nz = LAKE_HALF_L - 2.15
		needs_nudge = true
	elif nz < -LAKE_HALF_L + 1.55:
		nz = -LAKE_HALF_L + 2.15
		needs_nudge = true

	# 若停在桥洞正下方 -> 轻柔推向近侧桥外开阔处
	if absf(nx) > 3.0 and nz >= BRIDGE_Z_MIN - 0.8 and nz <= BRIDGE_Z_MAX + 0.8:
		nz = BRIDGE_Z_MAX + 1.65 if nz >= 0.0 else BRIDGE_Z_MIN - 1.65
		needs_nudge = true

	if needs_nudge:
		var target := Vector3(nx, BALL_Y, nz)
		if _anti_stuck_tween != null and _anti_stuck_tween.is_valid():
			_anti_stuck_tween.kill()
		_anti_stuck_tween = create_tween()
		_anti_stuck_tween.tween_property(_cue_ball, "position", target, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_spawn_popup("顺水回中！", Color(0.84, 0.94, 1.0))


func _finish_round(all_clear: bool) -> void:
	state = PlayState.ROUND_OVER
	_clear_prediction()
	_clear_popups()
	_lmb_dragging = false
	_wheel_power_bias = 0.0

	moon_bonus_count = 0
	for b in _balls:
		if not is_instance_valid(b) or b.kind == LanternBall.Kind.CUE or b.cp_merged:
			continue
		if b.lit:
			var d := Vector2(b.position.x - MOON_ZONE_LOCAL.x, b.position.z - MOON_ZONE_LOCAL.y).length()
			if d <= MOON_ZONE_RADIUS:
				moon_bonus_count += 1
				score += 60

	if all_clear:
		score += 400 + shots_left * 90
		_play_sfx(_wav_victory, -2.5, 1.0)
		_launch_lake_firework(-9.0, -8.0)
		_launch_lake_firework(9.0, -8.0)
		_launch_lake_firework(0.0, -15.0)
		big_moment.emit("victory")
		_spawn_popup("满湖大吉！万灯齐明！", Color(1.0, 0.88, 0.32))
	else:
		_play_sfx(_wav_pavilion, -3.5, 0.90)

	var lit_pct := int(round(100.0 * float(lit_count) / float(maxi(1, total_targets))))
	var star_req: Array = STAGE_STAR_TARGETS[stage_idx]
	var stars := 3 if (all_clear or score >= int(star_req[2])) else (2 if score >= int(star_req[1]) else (1 if score >= int(star_req[0]) else 0))
	var is_new := false
	if score > int(stage_best_scores[stage_idx]):
		stage_best_scores[stage_idx] = score
		is_new = true
	if stars > int(stage_best_stars[stage_idx]):
		stage_best_stars[stage_idx] = stars
	if score > best_score:
		best_score = score
		is_new = true
	if lit_pct > best_lit_pct:
		best_lit_pct = lit_pct
	_save_progress()

	_hint_panel.visible = false
	if _power_panel != null: _power_panel.visible = false
	if _stop_btn != null: _stop_btn.visible = false
	var star_txt := "★".repeat(stars) + "☆".repeat(3 - stars)
	_summary_title_lbl.text = "%s · %s" % ["满湖大吉！" if all_clear else "夜深收灯", star_txt]
	_summary_stats_lbl.text = (
		"关卡：%s（40m × 44m 大灯湖）\n" % String(STAGE_NAMES[stage_idx])
		+ "点亮率：%d/%d（%d%%）  ·  最高连击：×%d\n" % [lit_count, total_targets, lit_pct, max_combo]
		+ "姻缘撮合：%d 对  ·  水中捞月（×2）：%d 盏\n" % [cp_matches, moon_bonus_count]
		+ "本局总分：%d 分" % score
	)
	_summary_best_lbl.text = ("★ 新纪录！" if is_new else "本关最佳：") + " %d 分 · 全场最高 %d 分 (%d%%)" % [int(stage_best_scores[stage_idx]), best_score, best_lit_pct]
	if _next_stage_btn != null:
		_next_stage_btn.visible = (stage_idx < STAGE_NAMES.size() - 1)
	_summary_modal.visible = true
	_refresh_hud()


func _process(delta: float) -> void:
	if not active:
		return
	var t := Time.get_ticks_msec() * 0.001
	if _water_mat != null:
		_water_mat.set_shader_parameter("time_val", t)
	if _moon_shader_mat != null:
		_moon_shader_mat.set_shader_parameter("time_val", t)
	for wp in _whirlpools:
		(wp["mat"] as ShaderMaterial).set_shader_parameter("time_val", t)

	if _pavilion_flash_t > 0.0:
		_pavilion_flash_t = maxf(0.0, _pavilion_flash_t - delta)
		var boost := (_pavilion_flash_t / 0.65) * 3.0
		for pm in _pavilion_glow_mats:
			pm.emission_energy_multiplier = 1.65 + boost
	else:
		for pm in _pavilion_glow_mats:
			pm.emission_energy_multiplier = 1.65

	for g in _grill_bumpers:
		var ft := float(g["flash_t"])
		if ft > 0.0:
			ft = maxf(0.0, ft - delta)
			g["flash_t"] = ft
			(g["ring_mat"] as StandardMaterial3D).emission_energy_multiplier = 1.75 + (ft / 0.42) * 3.2
			(g["ember_mat"] as StandardMaterial3D).emission_energy_multiplier = 2.8 + (ft / 0.42) * 3.0

	_update_ripples(delta)
	_update_fireworks(delta)
	_update_popups(delta)
	_update_affinity_and_portal_links(t)
	_process_free_cam_keys(delta)
	_update_camera(delta)
	_update_power_bar()
	if _stop_btn != null:
		_stop_btn.visible = (active and state == PlayState.MOVING)
	if state == PlayState.MOVING:
		_wake_timer -= delta
		if _wake_timer <= 0.0:
			_wake_timer = 0.14
			for b in _balls:
				if is_instance_valid(b) and not b.cp_merged and b.linear_velocity.length() > 7.2:
					var wcol := Color(1.0, 0.72, 0.36, 0.50) if b.lit else Color(0.68, 0.84, 1.0, 0.36)
					_spawn_ripple(b.global_position, wcol, 2.2, 0.38)
	if state == PlayState.AIMING and _lmb_dragging:
		_update_prediction_line()


func _update_affinity_and_portal_links(t: float) -> void:
	if _link_imm == null:
		return
	_link_imm.clear_surfaces()
	var began := false
	# 1. 同色 CP 灯羁绊虚线（大湖拉宽识别距离到 12m）
	for i in range(_balls.size()):
		var a := _balls[i]
		if not is_instance_valid(a) or a.kind != LanternBall.Kind.CP or a.cp_merged:
			continue
		for j in range(i + 1, _balls.size()):
			var b := _balls[j]
			if not is_instance_valid(b) or b.kind != LanternBall.Kind.CP or b.cp_merged or b.pair_id != a.pair_id:
				continue
			var d := (b.position - a.position)
			d.y = 0.0
			var dist := d.length()
			if dist > 0.3 and dist <= 12.0:
				if not began:
					_link_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
					began = true
				var pulse := 0.54 + 0.34 * sin(t * 5.0 + float(a.pair_id))
				_draw_dashed_ribbon(_link_imm, a.position, b.position, 0.14, Color(a.cp_color.r, a.cp_color.g, a.cp_color.b, pulse), 0.75, 0.55, WATER_Y + 0.34)
	# 2. 漩涡传送门柔和青金引导虚线
	if _whirlpools.size() >= 2:
		if not began:
			_link_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			began = true
		var pa: Vector2 = _whirlpools[0]["pos_xz"]
		var pb: Vector2 = _whirlpools[1]["pos_xz"]
		var wp_pulse := 0.24 + 0.16 * sin(t * 3.2)
		_draw_dashed_ribbon(_link_imm, Vector3(pa.x, 0.0, pa.y), Vector3(pb.x, 0.0, pb.y), 0.16, Color(0.42, 0.92, 0.96, wp_pulse), 1.0, 1.4, WATER_Y + 0.24)
	if began:
		_link_imm.surface_end()


func _update_power_bar() -> void:
	if _power_panel == null:
		return
	var show_p := active and state == PlayState.AIMING and _lmb_dragging
	_power_panel.visible = show_p
	if not show_p:
		return
	var p := clampf(_aim_power, 0.0, 1.0)
	_power_fill.size = Vector2(260.0 * p, 14.0)
	var col := Color(0.58, 0.88, 1.0) if p < 0.35 else (Color(1.0, 0.82, 0.28) if p < 0.72 else Color(1.0, 0.34, 0.18))
	_power_fill.color = col
	var tag := "松手取消" if p < 0.04 else ("轻推微调" if p < 0.38 else ("中力反弹" if p < 0.75 else "满力爆射！"))
	var wheel_note := " (滚轮)" if absf(_wheel_power_bias) > 0.01 else ""
	_power_lbl.text = "蓄力 %d%% · %s%s" % [int(round(p * 100.0)), tag, wheel_note]
	_power_lbl.add_theme_color_override("font_color", col)


# ---------- 全自由视角（360°旋转/俯仰/平移/缩放）+ 双视角预设 ----------

func _engage_free_cam_from_current() -> void:
	if _free_cam_active:
		return
	var offset := _cam_smooth_pos - _cam_smooth_look
	var dist := maxf(offset.length(), 6.0)
	var horiz := Vector2(offset.x, offset.z).length()
	_free_focus = Vector2(clampf(_cam_smooth_look.x, -28.0, 28.0), clampf(_cam_smooth_look.z, -30.0, 30.0))
	_free_dist = clampf(dist, 6.0, 68.0)
	_free_pitch = clampf(rad_to_deg(atan2(offset.y, maxf(horiz, 0.001))), 14.0, 88.0)
	_free_yaw = rad_to_deg(atan2(offset.x, offset.z))
	_overview_mode = false
	_free_cam_active = true
	_refresh_view_btn()


func reset_camera_view() -> void:
	_free_cam_active = false
	_overview_mode = false
	_free_yaw = 0.0
	_free_pitch = 47.0
	_free_dist = 24.0
	_cam_snap = false
	_refresh_view_btn()
	_spawn_popup("视角已回正（跟随主灯）", Color(0.92, 0.96, 1.0))


func _process_free_cam_keys(delta: float) -> void:
	var move_x := 0.0
	var move_z := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_z += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_z -= 1.0
	if absf(move_x) < 0.01 and absf(move_z) < 0.01:
		return
	_engage_free_cam_from_current()
	var yaw_rad := deg_to_rad(_free_yaw)
	var right_xz := Vector2(cos(yaw_rad), -sin(yaw_rad))
	var fwd_xz := Vector2(-sin(yaw_rad), -cos(yaw_rad))
	var dir := (right_xz * move_x + fwd_xz * move_z).normalized()
	var fast := 1.8 if (Input.is_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_SHIFT)) else 1.0
	var spd := clampf(_free_dist * 0.85, 8.0, 42.0) * fast
	_free_focus += dir * spd * delta
	_free_focus.x = clampf(_free_focus.x, -28.0, 28.0)
	_free_focus.y = clampf(_free_focus.y, -30.0, 30.0)


func toggle_overview_mode() -> void:
	_free_cam_active = false
	_overview_mode = not _overview_mode
	_cam_snap = false
	_refresh_view_btn()
	_spawn_popup("满湖全景上帝视角（可直拉瞄准或随便拖拽）" if _overview_mode else "高空斜俯视跟拍视角", Color(0.92, 0.96, 1.0))


func _refresh_view_btn() -> void:
	if _view_btn != null:
		_view_btn.text = "斜俯视 [Tab]" if _overview_mode else "全览 [Tab]"


func _set_bridge_alpha(a: float) -> void:
	var ca := clampf(a, 0.18, 1.0)
	for m in _bridge_mats:
		var c := m.albedo_color
		m.albedo_color = Color(c.r, c.g, c.b, ca)
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if ca >= 0.99 else BaseMaterial3D.TRANSPARENCY_ALPHA


func _set_pavilion_alpha(a: float) -> void:
	var ca := clampf(a, 0.18, 1.0)
	for m in _pavilion_top_mats:
		var c := m.albedo_color
		m.albedo_color = Color(c.r, c.g, c.b, ca)
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if ca >= 0.99 else BaseMaterial3D.TRANSPARENCY_ALPHA


func _build_camera() -> void:
	_cam = Camera3D.new()
	_cam.name = "GrandLakeCamera"
	_cam.fov = 60.0
	_cam.near = 0.2
	_cam.far = 280.0
	_cam.current = false
	add_child(_cam)
	_cam.current = false


func _update_camera(delta: float) -> void:
	if _cam == null or _cue_ball == null or not is_instance_valid(_cue_ball):
		return
	var target_pos: Vector3
	var target_look: Vector3
	var target_fov := 60.0
	var cue_p := _cue_ball.position

	if _free_cam_active:
		# 完全自由视角：保持用户任意旋转(360°)、俯仰(14°–88°)、平移、缩放(6–68m)，绝不抢镜头！
		var yaw_rad := deg_to_rad(_free_yaw)
		var pitch_rad := deg_to_rad(_free_pitch)
		var offset := Vector3(sin(yaw_rad) * cos(pitch_rad), sin(pitch_rad), cos(yaw_rad) * cos(pitch_rad)) * _free_dist
		target_look = Vector3(_free_focus.x, BALL_Y, _free_focus.y)
		target_pos = target_look + offset
		target_pos.y = maxf(target_pos.y, WATER_Y + 1.2)
		target_fov = 60.0
	elif state == PlayState.ROUND_OVER:
		target_pos = Vector3(-16.0, 26.5, 29.0)
		target_look = Vector3(0.0, BALL_Y, -2.0)
		target_fov = 58.0
	elif _overview_mode:
		# 满湖全景上帝视角：40m × 44m 完整收录，无死角直接拉杆！
		target_pos = Vector3(0.0, 46.0, 19.5)
		target_look = Vector3(0.0, BALL_Y, -0.5)
		target_fov = 58.0
	elif state == PlayState.AIMING:
		# 默认高空斜俯视：清晰看到 60–70% 宏大大灯湖！
		var base_dist := 22.0
		var pitch_rad := deg_to_rad(47.0)
		var back := Vector3(0.0, sin(pitch_rad), cos(pitch_rad)) * base_dist
		target_look = Vector3(lerpf(cue_p.x, 0.0, 0.56), BALL_Y, clampf(cue_p.z - 11.0, -14.0, 9.0))
		target_pos = Vector3(lerpf(cue_p.x, 0.0, 0.40), BALL_Y, cue_p.z) + back
		target_pos.x = clampf(target_pos.x, -21.0, 21.0)
		target_pos.z = clampf(target_pos.z, -12.0, 31.5)
		target_pos.y = clampf(target_pos.y, 11.0, 30.0)
	else:
		# 智能包围盒跟拍：同时容纳主灯与所有高速球，绝不跟丢远球！
		var min_x := cue_p.x
		var max_x := cue_p.x
		var min_z := cue_p.z
		var max_z := cue_p.z
		for b in _balls:
			if is_instance_valid(b) and not b.cp_merged and b.linear_velocity.length() > 0.65:
				var p := b.position
				min_x = minf(min_x, p.x); max_x = maxf(max_x, p.x)
				min_z = minf(min_z, p.z); max_z = maxf(max_z, p.z)
		var span := maxf(max_z - min_z, (max_x - min_x) * 0.85)
		var mid_x := (min_x + max_x) * 0.5
		var mid_z := (min_z + max_z) * 0.5
		target_fov = clampf(60.0 + span * 0.24, 60.0, 68.0)
		var cam_h := clampf(19.0 + span * 0.58, 19.0, 42.0)
		var cam_back := clampf(16.0 + span * 0.36, 16.0, 26.0)
		target_look = Vector3(clampf(mid_x * 0.55, -10.0, 10.0), BALL_Y, clampf(mid_z - 1.5, -14.0, 12.0))
		target_pos = Vector3(clampf(mid_x * 0.45, -18.0, 18.0), cam_h, clampf(mid_z + cam_back, -8.0, 32.0))

	_cam.fov = lerpf(_cam.fov, target_fov, clampf(delta * 5.8, 0.0, 1.0)) if not _cam_snap else target_fov
	if _cam_snap:
		_cam_smooth_pos = target_pos
		_cam_smooth_look = target_look
		_cam_snap = false
	else:
		var spd := 16.0 if _free_cam_active else (8.0 if state == PlayState.AIMING else 5.2)
		_cam_smooth_pos = _cam_smooth_pos.lerp(target_pos, clampf(delta * spd, 0.0, 1.0))
		_cam_smooth_look = _cam_smooth_look.lerp(target_look, clampf(delta * spd, 0.0, 1.0))

	var shake_off := Vector3.ZERO
	if _cam_shake > 0.0:
		_cam_shake = maxf(0.0, _cam_shake - delta * 2.1)
		shake_off = Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), 0.0) * (_cam_shake * 0.85)

	_cam.global_position = global_position + _cam_smooth_pos + shake_off
	_cam.look_at(global_position + _cam_smooth_look, Vector3.UP)

	# 桥体与八角亭顶智能半透明淡出（自由低角度赏景时保留完整亭顶更美，俯视/高空时自动淡出防挡球）
	var high_view := _overview_mode or (_free_cam_active and _free_pitch >= 62.0)
	var fade_bridge := high_view or (cue_p.z < BRIDGE_Z_MAX + 3.2 and absf(cue_p.x) > 2.5)
	var fade_pav := high_view or (cue_p.z < 5.5 and absf(cue_p.x) < 6.2)
	if state == PlayState.MOVING:
		for b in _balls:
			if not is_instance_valid(b) or b.cp_merged: continue
			if not fade_bridge and b.position.z < BRIDGE_Z_MAX + 2.2:
				fade_bridge = true
			if not fade_pav and Vector2(b.position.x, b.position.z).length() < 7.2:
				fade_pav = true
			if fade_bridge and fade_pav:
				break
	var wb := 0.22 if fade_bridge else 1.0
	if absf(wb - _bridge_alpha) > 0.005:
		_bridge_alpha = lerpf(_bridge_alpha, wb, clampf(delta * 10.0, 0.0, 1.0))
		_set_bridge_alpha(_bridge_alpha)
	var wp := 0.20 if fade_pav else 1.0
	if absf(wp - _pavilion_alpha) > 0.005:
		_pavilion_alpha = lerpf(_pavilion_alpha, wp, clampf(delta * 10.0, 0.0, 1.0))
		_set_pavilion_alpha(_pavilion_alpha)


# ---------- 输入处理（全自由拖拽旋转/平移/缩放 + 拖拽滚轮调力） ----------

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			exit_game()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_SPACE and state == PlayState.MOVING:
			trigger_fast_stop()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_TAB:
			toggle_overview_mode()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_C:
			reset_camera_view()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_R:
			start_round()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if _lmb_dragging and state == PlayState.AIMING:
				_wheel_power_bias = clampf(_wheel_power_bias + 0.10, -0.80, 1.0)
				_update_aim_from_drag()
				_update_power_bar()
				return
			_engage_free_cam_from_current()
			_free_dist = clampf(_free_dist - maxf(1.2, _free_dist * 0.14), 6.0, 68.0)
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if _lmb_dragging and state == PlayState.AIMING:
				_wheel_power_bias = clampf(_wheel_power_bias - 0.10, -0.80, 1.0)
				_update_aim_from_drag()
				_update_power_bar()
				return
			_engage_free_cam_from_current()
			_free_dist = clampf(_free_dist + maxf(1.2, _free_dist * 0.14), 6.0, 68.0)
			return
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mmb_panning = mb.pressed
			if mb.pressed:
				_engage_free_cam_from_current()
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and _lmb_dragging:
				_lmb_dragging = false
				_aim_power = 0.0
				_wheel_power_bias = 0.0
				_clear_prediction()
				return
			_rmb_orbiting = mb.pressed
			if mb.pressed:
				_engage_free_cam_from_current()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and state == PlayState.AIMING:
			if mb.pressed:
				_lmb_dragging = true
				_drag_start = mb.position
				_drag_current = mb.position
				_aim_power = 0.0
				_wheel_power_bias = 0.0
			else:
				if _lmb_dragging:
					_lmb_dragging = false
					var launch_p := _aim_power
					_wheel_power_bias = 0.0
					if launch_p >= 0.04:
						shoot_with_direction(_aim_dir, launch_p)
					else:
						_clear_prediction()

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _rmb_orbiting and not _lmb_dragging:
			_engage_free_cam_from_current()
			_free_yaw = wrapf(_free_yaw - mm.relative.x * 0.28, -180.0, 180.0)
			_free_pitch = clampf(_free_pitch + mm.relative.y * 0.24, 14.0, 88.0)
			return
		if _mmb_panning and not _lmb_dragging:
			_engage_free_cam_from_current()
			var yaw_rad := deg_to_rad(_free_yaw)
			var right_xz := Vector2(cos(yaw_rad), -sin(yaw_rad))
			var fwd_xz := Vector2(-sin(yaw_rad), -cos(yaw_rad))
			var pan_k := _free_dist * 0.00165
			_free_focus += (-right_xz * mm.relative.x + fwd_xz * mm.relative.y) * pan_k
			_free_focus.x = clampf(_free_focus.x, -28.0, 28.0)
			_free_focus.y = clampf(_free_focus.y, -30.0, 30.0)
			return
		if _lmb_dragging and state == PlayState.AIMING:
			_drag_current = mm.position
			_update_aim_from_drag()


func _update_aim_from_drag() -> void:
	var dv := _drag_current - _drag_start
	var len_px := dv.length()
	var vp_h := maxf(get_viewport().get_visible_rect().size.y, 600.0)
	var min_drag := clampf(vp_h * 0.02, 12.0, 28.0)
	var max_drag := clampf(vp_h * 0.18, 130.0, 290.0)
	if len_px < min_drag or _cam == null:
		if _wheel_power_bias > 0.04 and _cam != null:
			_aim_power = clampf(_wheel_power_bias, 0.04, 1.0)
		else:
			_aim_power = 0.0
			_clear_prediction()
		return
	var basis := _cam.global_transform.basis
	var cam_right := Vector3(basis.x.x, 0.0, basis.x.z).normalized()
	var cam_fwd := Vector3(-basis.z.x, 0.0, -basis.z.z).normalized()
	var dir := (-cam_right * dv.x + cam_fwd * dv.y)
	if dir.length() < 0.001:
		_aim_power = 0.0
		return
	_aim_dir = dir.normalized()
	var base_p := clampf((len_px - min_drag) / (max_drag - min_drag), 0.04, 1.0)
	_aim_power = clampf(base_p + _wheel_power_bias, 0.04, 1.0)


# ---------- 极简古风 HUD ----------

func _make_style(bg: Color, border := Color(0.92, 0.74, 0.42, 0.62), radius := 12, bw := 1, px := 14, py := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = px
	s.content_margin_right = px
	s.content_margin_top = py
	s.content_margin_bottom = py
	return s


func _build_hud() -> void:
	_canvas = CanvasLayer.new()
	_canvas.layer = 12
	add_child(_canvas)

	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_hud_root)

	# 左上：状态牌
	var top_left := PanelContainer.new()
	top_left.position = Vector2(20, 18)
	top_left.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.06, 0.06, 0.86), Color(0.94, 0.74, 0.38, 0.74), 12, 1, 16, 10))
	_hud_root.add_child(top_left)
	var v_tl := VBoxContainer.new()
	v_tl.add_theme_constant_override("separation", 6)
	top_left.add_child(v_tl)

	var h_title := HBoxContainer.new()
	h_title.add_theme_constant_override("separation", 12)
	v_tl.add_child(h_title)
	var t_lbl := Label.new()
	t_lbl.text = "灯壶大湖"
	t_lbl.add_theme_font_size_override("font_size", 22)
	t_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56))
	h_title.add_child(t_lbl)
	_lit_lbl = Label.new()
	_lit_lbl.add_theme_font_size_override("font_size", 19)
	_lit_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	h_title.add_child(_lit_lbl)
	_score_lbl = Label.new()
	_score_lbl.add_theme_font_size_override("font_size", 19)
	_score_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	h_title.add_child(_score_lbl)

	var h_shots := HBoxContainer.new()
	h_shots.add_theme_constant_override("separation", 8)
	v_tl.add_child(h_shots)
	var sh_lbl := Label.new()
	sh_lbl.text = "余杆"
	sh_lbl.add_theme_font_size_override("font_size", 15)
	sh_lbl.add_theme_color_override("font_color", Color(0.92, 0.84, 0.68))
	h_shots.add_child(sh_lbl)
	_shots_row = HBoxContainer.new()
	_shots_row.add_theme_constant_override("separation", 6)
	h_shots.add_child(_shots_row)
	_combo_lbl = Label.new()
	_combo_lbl.add_theme_font_size_override("font_size", 15)
	_combo_lbl.add_theme_color_override("font_color", Color(1.0, 0.66, 0.42))
	h_shots.add_child(_combo_lbl)

	# 右上：回正 + 全览 + 音效 + 退出
	var top_right := HBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -430.0
	top_right.offset_right = -18.0
	top_right.offset_top = 18.0
	top_right.offset_bottom = 58.0
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", 6)
	_hud_root.add_child(top_right)

	var reset_btn := Button.new()
	reset_btn.text = "回正 [C]"
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.add_theme_font_size_override("font_size", 14)
	reset_btn.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	reset_btn.add_theme_stylebox_override("normal", _make_style(Color(0.12, 0.14, 0.16, 0.88), Color(0.76, 0.84, 0.92, 0.72), 10, 1, 9, 6))
	reset_btn.add_theme_stylebox_override("hover", _make_style(Color(0.22, 0.26, 0.30, 0.96), Color(0.92, 0.96, 1.0, 0.96), 10, 1, 9, 6))
	reset_btn.pressed.connect(reset_camera_view)
	top_right.add_child(reset_btn)

	_view_btn = Button.new()
	_view_btn.text = "全览 [Tab]"
	_view_btn.focus_mode = Control.FOCUS_NONE
	_view_btn.add_theme_font_size_override("font_size", 14)
	_view_btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	_view_btn.add_theme_stylebox_override("normal", _make_style(Color(0.10, 0.14, 0.18, 0.88), Color(0.58, 0.82, 1.0, 0.72), 10, 1, 10, 6))
	_view_btn.add_theme_stylebox_override("hover", _make_style(Color(0.18, 0.26, 0.34, 0.96), Color(0.76, 0.92, 1.0, 0.96), 10, 1, 10, 6))
	_view_btn.pressed.connect(toggle_overview_mode)
	top_right.add_child(_view_btn)

	_sfx_btn = Button.new()
	_sfx_btn.focus_mode = Control.FOCUS_NONE
	_sfx_btn.add_theme_font_size_override("font_size", 14)
	_sfx_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80))
	_sfx_btn.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.06, 0.06, 0.86), Color(0.90, 0.72, 0.40, 0.68), 10, 1, 10, 6))
	_sfx_btn.pressed.connect(func() -> void:
		sfx_enabled = not sfx_enabled
		_refresh_sfx_btn()
	)
	top_right.add_child(_sfx_btn)

	var exit_btn := Button.new()
	exit_btn.text = "返回 [Esc]"
	exit_btn.focus_mode = Control.FOCUS_NONE
	exit_btn.add_theme_font_size_override("font_size", 14)
	exit_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
	exit_btn.add_theme_stylebox_override("normal", _make_style(Color(0.22, 0.09, 0.07, 0.92), Color(0.96, 0.68, 0.36, 0.82), 10, 1, 12, 6))
	exit_btn.add_theme_stylebox_override("hover", _make_style(Color(0.38, 0.14, 0.10, 0.96), Color(1.0, 0.84, 0.48, 0.96), 10, 1, 12, 6))
	exit_btn.pressed.connect(exit_game)
	top_right.add_child(exit_btn)

	# 顶部中央：三关卡快速切换条
	var stage_bar := PanelContainer.new()
	stage_bar.anchor_left = 0.5
	stage_bar.anchor_right = 0.5
	stage_bar.offset_left = -280.0
	stage_bar.offset_right = 240.0
	stage_bar.offset_top = 18.0
	stage_bar.offset_bottom = 58.0
	stage_bar.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.06, 0.06, 0.86), Color(0.92, 0.74, 0.42, 0.62), 12, 1, 8, 5))
	_hud_root.add_child(stage_bar)
	var st_hb := HBoxContainer.new()
	st_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	st_hb.add_theme_constant_override("separation", 6)
	stage_bar.add_child(st_hb)
	_stage_btns.clear()
	for si in range(STAGE_NAMES.size()):
		var sb := Button.new()
		sb.text = String(STAGE_NAMES[si])
		sb.focus_mode = Control.FOCUS_NONE
		sb.add_theme_font_size_override("font_size", 14)
		sb.add_theme_stylebox_override("normal", _make_style(Color(0.16, 0.12, 0.10, 0.88), Color(0.76, 0.60, 0.36, 0.55), 9, 1, 10, 5))
		sb.add_theme_stylebox_override("hover", _make_style(Color(0.32, 0.20, 0.12, 0.96), Color(1.0, 0.84, 0.44, 0.92), 9, 1, 10, 5))
		sb.pressed.connect(select_stage.bind(si))
		st_hb.add_child(sb)
		_stage_btns.append(sb)

	# 蓄力进度条
	_power_panel = PanelContainer.new()
	_power_panel.visible = false
	_power_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_panel.anchor_left = 0.5
	_power_panel.anchor_right = 0.5
	_power_panel.anchor_top = 1.0
	_power_panel.anchor_bottom = 1.0
	_power_panel.offset_left = -155.0
	_power_panel.offset_right = 155.0
	_power_panel.offset_top = -114.0
	_power_panel.offset_bottom = -64.0
	_power_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.04, 0.05, 0.88), Color(0.96, 0.78, 0.38, 0.78), 12, 1, 16, 8))
	_hud_root.add_child(_power_panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 5)
	_power_panel.add_child(pv)
	_power_lbl = Label.new()
	_power_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_power_lbl.add_theme_font_size_override("font_size", 15)
	pv.add_child(_power_lbl)
	var bar_bg := ColorRect.new()
	bar_bg.custom_minimum_size = Vector2(260.0, 14.0)
	bar_bg.color = Color(0.20, 0.16, 0.16, 0.90)
	pv.add_child(bar_bg)
	_power_fill = ColorRect.new()
	_power_fill.size = Vector2(0.0, 14.0)
	_power_fill.color = Color(1.0, 0.82, 0.28)
	bar_bg.add_child(_power_fill)

	# 飞行时可点击快停按钮
	_stop_btn = Button.new()
	_stop_btn.text = "立刻收杆 [空格]"
	_stop_btn.visible = false
	_stop_btn.focus_mode = Control.FOCUS_NONE
	_stop_btn.add_theme_font_size_override("font_size", 18)
	_stop_btn.add_theme_color_override("font_color", Color(0.14, 0.07, 0.03))
	_stop_btn.add_theme_stylebox_override("normal", _make_style(Color(1.0, 0.78, 0.32, 0.96), Color(1.0, 0.92, 0.64), 12, 2, 20, 8))
	_stop_btn.add_theme_stylebox_override("hover", _make_style(Color(1.0, 0.88, 0.48), Color(1.0, 0.96, 0.78), 12, 2, 20, 8))
	_stop_btn.anchor_left = 0.5
	_stop_btn.anchor_right = 0.5
	_stop_btn.anchor_top = 1.0
	_stop_btn.anchor_bottom = 1.0
	_stop_btn.offset_left = -110.0
	_stop_btn.offset_right = 110.0
	_stop_btn.offset_top = -108.0
	_stop_btn.offset_bottom = -64.0
	_stop_btn.pressed.connect(trigger_fast_stop)
	_hud_root.add_child(_stop_btn)

	# 底部极简操作提示条
	_hint_panel = PanelContainer.new()
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.anchor_left = 0.5
	_hint_panel.anchor_right = 0.5
	_hint_panel.anchor_top = 1.0
	_hint_panel.anchor_bottom = 1.0
	_hint_panel.offset_left = -560.0
	_hint_panel.offset_right = 560.0
	_hint_panel.offset_top = -54.0
	_hint_panel.offset_bottom = -14.0
	_hint_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.05, 0.06, 0.84), Color(0.92, 0.74, 0.42, 0.60), 12, 1, 18, 8))
	_hud_root.add_child(_hint_panel)
	var hint_lbl := Label.new()
	hint_lbl.text = "左键拖发射(按住滚轮调力)  |  右键360°旋转俯仰  |  中键/WASD平移  |  滚轮缩放  |  C回正  |  Tab全景"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 16)
	hint_lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.80))
	_hint_panel.add_child(hint_lbl)

	# 飘字层
	_popup_layer = Control.new()
	_popup_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_popup_layer)

	# 结算弹窗
	_summary_modal = PanelContainer.new()
	_summary_modal.visible = false
	_summary_modal.anchor_left = 0.5
	_summary_modal.anchor_right = 0.5
	_summary_modal.anchor_top = 0.5
	_summary_modal.anchor_bottom = 0.5
	_summary_modal.offset_left = -245.0
	_summary_modal.offset_right = 245.0
	_summary_modal.offset_top = -160.0
	_summary_modal.offset_bottom = 160.0
	_summary_modal.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.05, 0.06, 0.94), Color(0.98, 0.78, 0.36, 0.92), 16, 2, 26, 22))
	_hud_root.add_child(_summary_modal)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 12)
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	_summary_modal.add_child(sv)

	_summary_title_lbl = Label.new()
	_summary_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_title_lbl.add_theme_font_size_override("font_size", 28)
	_summary_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	sv.add_child(_summary_title_lbl)

	_summary_stats_lbl = Label.new()
	_summary_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_stats_lbl.add_theme_font_size_override("font_size", 17)
	_summary_stats_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
	sv.add_child(_summary_stats_lbl)

	_summary_best_lbl = Label.new()
	_summary_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_best_lbl.add_theme_font_size_override("font_size", 15)
	_summary_best_lbl.add_theme_color_override("font_color", Color(1.0, 0.74, 0.42))
	sv.add_child(_summary_best_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	sv.add_child(btn_row)

	_next_stage_btn = Button.new()
	_next_stage_btn.text = "下一关"
	_next_stage_btn.focus_mode = Control.FOCUS_NONE
	_next_stage_btn.add_theme_font_size_override("font_size", 17)
	_next_stage_btn.add_theme_color_override("font_color", Color(0.12, 0.06, 0.03))
	_next_stage_btn.add_theme_stylebox_override("normal", _make_style(Color(1.0, 0.68, 0.30), Color(1.0, 0.90, 0.58), 10, 1, 22, 8))
	_next_stage_btn.add_theme_stylebox_override("hover", _make_style(Color(1.0, 0.78, 0.42), Color(1.0, 0.96, 0.74), 10, 1, 22, 8))
	_next_stage_btn.pressed.connect(func() -> void: select_stage((stage_idx + 1) % STAGE_NAMES.size()))
	btn_row.add_child(_next_stage_btn)

	var again_btn := Button.new()
	again_btn.text = "再来一局"
	again_btn.focus_mode = Control.FOCUS_NONE
	again_btn.add_theme_font_size_override("font_size", 17)
	again_btn.add_theme_color_override("font_color", Color(0.12, 0.06, 0.03))
	again_btn.add_theme_stylebox_override("normal", _make_style(Color(0.98, 0.78, 0.32), Color(1.0, 0.92, 0.62), 10, 1, 22, 8))
	again_btn.add_theme_stylebox_override("hover", _make_style(Color(1.0, 0.86, 0.44), Color(1.0, 0.96, 0.76), 10, 1, 22, 8))
	again_btn.pressed.connect(start_round)
	btn_row.add_child(again_btn)

	var back_btn := Button.new()
	back_btn.text = "返回逛巷"
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.add_theme_font_size_override("font_size", 17)
	back_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.80))
	back_btn.add_theme_stylebox_override("normal", _make_style(Color(0.20, 0.11, 0.09, 0.95), Color(0.90, 0.68, 0.40, 0.72), 10, 1, 22, 8))
	back_btn.add_theme_stylebox_override("hover", _make_style(Color(0.32, 0.16, 0.12, 0.98), Color(1.0, 0.84, 0.48, 0.92), 10, 1, 22, 8))
	back_btn.pressed.connect(exit_game)
	btn_row.add_child(back_btn)


func _refresh_sfx_btn() -> void:
	if _sfx_btn != null:
		_sfx_btn.text = "M 音效:开" if sfx_enabled else "M 音效:关"


func _refresh_hud() -> void:
	for si in range(_stage_btns.size()):
		var active_s := (si == stage_idx)
		var b := _stage_btns[si]
		var stars := int(stage_best_stars[si])
		b.text = String(STAGE_NAMES[si]) + ((" " + "★".repeat(stars)) if stars > 0 else "")
		b.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42) if active_s else Color(0.92, 0.86, 0.76))
		b.add_theme_stylebox_override("normal", _make_style(
			Color(0.32, 0.18, 0.08, 0.96) if active_s else Color(0.14, 0.10, 0.09, 0.86),
			Color(1.0, 0.82, 0.36, 0.98) if active_s else Color(0.70, 0.56, 0.36, 0.50),
			9, 2 if active_s else 1, 10, 5
		))
	if _lit_lbl != null:
		_lit_lbl.text = "点亮 %d/%d" % [lit_count, total_targets]
	if _score_lbl != null:
		_score_lbl.text = "%d 分" % score
	if _combo_lbl != null:
		_combo_lbl.text = ("  ·  连击 ×%d" % shot_combo) if shot_combo >= 2 else ""

	if _shots_row != null:
		for ch in _shots_row.get_children():
			ch.queue_free()
		var display_n := maxi(INIT_SHOTS, shots_left)
		for i in range(display_n):
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(16, 16)
			var is_lit := i < shots_left
			var col := Color(1.0, 0.74, 0.28) if is_lit else Color(0.28, 0.24, 0.24, 0.65)
			var bcol := Color(1.0, 0.92, 0.56) if is_lit else Color(0.46, 0.40, 0.38, 0.5)
			dot.add_theme_stylebox_override("panel", _make_style(col, bcol, 8, 1, 0, 0))
			_shots_row.add_child(dot)


func _spawn_popup(msg: String, col: Color) -> void:
	if _popup_layer == null:
		return
	var is_combo := msg.begins_with("连环传火") or msg.begins_with("火树银花")
	if is_combo:
		for i in range(_popups.size() - 1, -1, -1):
			var prev: Dictionary = _popups[i]
			if bool(prev.get("is_combo", false)):
				var pn: Control = prev["node"]
				if is_instance_valid(pn): pn.queue_free()
				_popups.remove_at(i)
	while _popups.size() >= 3:
		var old: Dictionary = _popups.pop_front()
		var onode: Control = old["node"]
		if is_instance_valid(onode): onode.queue_free()

	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.04, 0.05, 0.78), Color(col.r, col.g, col.b, 0.72), 12, 1, 16, 4))
	var lbl := Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", col)
	pill.add_child(lbl)
	pill.custom_minimum_size = Vector2(280.0, 32.0)
	_popup_layer.add_child(pill)
	_popups.append({"node": pill, "t": 0.0, "dur": 1.40, "is_combo": is_combo})
	_relayout_popups()


func _relayout_popups() -> void:
	var vp_cx := get_viewport().get_visible_rect().size.x * 0.5
	for i in range(_popups.size()):
		var pill: Control = _popups[i]["node"]
		if not is_instance_valid(pill): continue
		pill.position = Vector2(vp_cx - maxf(pill.size.x, 280.0) * 0.5, 72.0 + float(i) * 40.0)


func _update_popups(delta: float) -> void:
	var vp_cx := get_viewport().get_visible_rect().size.x * 0.5
	var changed := false
	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		var nt := float(p["t"]) + delta
		var dur := float(p["dur"])
		var pill: Control = p["node"]
		if not is_instance_valid(pill) or nt >= dur:
			if is_instance_valid(pill): pill.queue_free()
			_popups.remove_at(i)
			changed = true
			continue
		p["t"] = nt
		var prog := nt / dur
		pill.modulate.a = clampf(1.0 - maxf(0.0, (prog - 0.58) / 0.42), 0.0, 1.0)
		pill.position = Vector2(vp_cx - maxf(pill.size.x, 280.0) * 0.5, 72.0 + float(i) * 40.0 - prog * 12.0)
	if changed:
		_relayout_popups()


func _clear_popups() -> void:
	for p in _popups:
		var lbl: Node = p["node"]
		if is_instance_valid(lbl): lbl.queue_free()
	_popups.clear()


# ---------- 程序化五声音阶与特效音效 ----------

func _init_audio() -> void:
	_sfx_pool.clear()
	for i in range(10):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)
	_wav_clack = _bake_tone(392.0, 0.24, 9.0, 0.34, true)
	_wav_jar = _bake_tone(523.25, 0.22, 12.0, 0.28, false)
	_wav_launch = _bake_sweep(170.0, 540.0, 0.18, 0.26)
	_wav_oil = _bake_noise_boom(0.50, 88.0)
	_wav_cp = _bake_chord([523.25, 659.25, 783.99, 1046.5], 0.90)
	_wav_grill = _bake_grill_clang()
	_wav_pavilion = _bake_chord([293.66, 440.0, 587.33, 880.0], 0.72)
	_wav_portal = _bake_sweep(680.0, 1180.0, 0.28, 0.26)
	_wav_bridge = _bake_chord([392.0, 523.25, 659.25], 0.55)
	_wav_victory = _bake_chord([293.66, 392.0, 440.0, 587.33, 783.99], 1.25)
	_wav_fw_pop = _bake_noise_boom(0.40, 125.0)


func _bake_wav(samples: PackedFloat32Array, sr := 22050) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav


func _bake_tone(freq: float, dur: float, decay: float, amp: float, chime: bool) -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * dur)
	var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var env := minf(t / 0.005, 1.0) * exp(-t * decay)
		var over := sin(t * TAU * freq * 2.0) * 0.28 + (sin(t * TAU * freq * 3.0) * 0.12 if chime else 0.0)
		buf[i] = (sin(t * TAU * freq) * 0.72 + over) * env * amp
	return _bake_wav(buf, sr)


func _bake_sweep(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * dur)
	var buf := PackedFloat32Array(); buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(sr)
		phase += TAU * lerpf(f0, f1, t / dur) / float(sr)
		buf[i] = sin(phase) * sin(PI * t / dur) * amp
	return _bake_wav(buf, sr)


func _bake_noise_boom(dur: float, f_low: float) -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * dur)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 42
	for i in range(n):
		var t := float(i) / float(sr)
		buf[i] = sin(t * TAU * lerpf(f_low * 1.4, f_low * 0.45, t / dur)) * exp(-t * 5.2) * 0.56 + rng.randf_range(-1.0, 1.0) * exp(-t * 7.5) * 0.30
	return _bake_wav(buf, sr)


func _bake_grill_clang() -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * 0.28)
	var buf := PackedFloat32Array(); buf.resize(n)
	var rng := RandomNumberGenerator.new(); rng.seed = 88
	for i in range(n):
		var t := float(i) / float(sr)
		var clang := (sin(t * TAU * 440.0) * 0.45 + sin(t * TAU * 712.0) * 0.25) * exp(-t * 11.0)
		var sizz := rng.randf_range(-1.0, 1.0) * exp(-t * 13.0) * 0.26
		buf[i] = (clang + sizz) * 0.45
	return _bake_wav(buf, sr)


func _bake_chord(freqs: Array, dur: float) -> AudioStreamWAV:
	var sr := 22050
	var n := int(sr * dur)
	var buf := PackedFloat32Array(); buf.resize(n)
	for fi in range(freqs.size()):
		var f := float(freqs[fi])
		var delay_s := float(fi) * 0.045
		for i in range(n):
			var t := float(i) / float(sr) - delay_s
			if t < 0.0: continue
			buf[i] += sin(t * TAU * f) * exp(-t * 3.6) * (0.28 / float(freqs.size()) * 2.0)
	return _bake_wav(buf, sr)


func _play_sfx(wav: AudioStreamWAV, vol_db := -5.0, pitch := 1.0) -> void:
	if not sfx_enabled or wav == null or _sfx_pool.is_empty():
		return
	var p := _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = wav
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()
