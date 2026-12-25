class_name LanternBall
extends RigidBody3D

## 《灯壶撞夜》锁平面物理球体
## 全部置于空闲的 billiards_layer (第 8 层, bit = 128)，死锁在水面 Y 平面内。
## 支持 5 类场上物体的可视化区分与点亮动画；外部可通过 set_visual_override() 替换为任意 3D 模型。

signal collided(ball: LanternBall, other: Node)

const BILLIARDS_LAYER := 1 << 7 # 3D physics layer 8 ("billiards_layer")
const DEFAULT_MAX_SPEED := 36.0

enum Kind {
	CUE,    ## 主灯（玩家母球，常亮，巨型 ~1.8m）
	NORMAL, ## 普通暗灯（撞亮传火，支持大小混编）
	CP,     ## 姻缘 CP 灯（同色相撞撮合，巨型 ~1.76m）
	JAR,    ## 浮水小酒坛（超轻 0.28x 主灯质量，撞飞扫亮大片）
	OIL,    ## 火折油灯（撞爆 6.8m 径向冲击波，巨型 ~1.72m）
}

var kind: Kind = Kind.NORMAL
var radius := 0.72
var plane_y := -0.62
var water_y := -0.78
var lit := false
var pair_id := 0
var cp_color := Color(1.0, 0.40, 0.78)
var cp_merged := false
var oil_detonated := false
var base_mass := 1.0
var is_in_moon_zone := false
var portal_cd := 0.0
var max_speed := DEFAULT_MAX_SPEED

var _visual_root: Node3D
var _visual_base_y := 0.0
var _core_mat: StandardMaterial3D
var _petal_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _halo_node: Node3D
var _lit_tween: Tween
var _flame_node: Node3D
var _pulse_phase := 0.0
var _default_damp := 0.72
var _fast_stop_active := false


func setup(p_kind: Kind, p_radius: float, p_plane_y: float, p_pair_id := 0, p_cp_color := Color(1.0, 0.40, 0.78), p_water_y := -0.78, p_default_damp := 0.72) -> void:
	kind = p_kind
	radius = p_radius
	plane_y = p_plane_y
	water_y = p_water_y
	pair_id = p_pair_id
	cp_color = p_cp_color
	_default_damp = p_default_damp
	_visual_base_y = (water_y - plane_y) + radius * 0.165
	_pulse_phase = float(get_instance_id() % 97) * 0.13

	collision_layer = BILLIARDS_LAYER
	collision_mask = BILLIARDS_LAYER
	axis_lock_linear_y = true
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	gravity_scale = 0.0
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 6
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = _default_damp
	angular_damp = 1.4

	var pmat := PhysicsMaterial.new()
	pmat.bounce = 0.88
	pmat.friction = 0.04
	physics_material_override = pmat

	var size_ratio := clampf(radius / 0.72, 0.55, 1.50)
	match kind:
		Kind.CUE:
			mass = 1.80
			lit = true
		Kind.JAR:
			mass = 1.80 * 0.28 # 超轻浮水小酒坛：一撞就满湖乱飞！
			lit = false
		Kind.CP:
			mass = 1.25
			lit = false
		Kind.OIL:
			mass = 1.35
			lit = false
		_:
			mass = 0.92 * size_ratio
			lit = false
	base_mass = mass

	var col_shape := CollisionShape3D.new()
	col_shape.name = "CylinderCollider"
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = maxf(0.85, radius * 1.15)
	col_shape.shape = cyl
	add_child(col_shape)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	_visual_root.position.y = _visual_base_y
	add_child(_visual_root)
	_build_default_visual()

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


## 外部模型替换接口：可将任意制作好的 GLB / 场景实例挂入并自动匹配球体缩放
func set_visual_override(custom_visual: Node3D, fit_scale := 1.0) -> void:
	if _visual_root == null:
		return
	for ch in _visual_root.get_children():
		ch.queue_free()
	custom_visual.scale = Vector3.ONE * fit_scale
	_visual_root.add_child(custom_visual)


func _on_body_entered(body: Node) -> void:
	if cp_merged:
		return
	collided.emit(self, body)


func _physics_process(delta: float) -> void:
	if cp_merged:
		return
	if portal_cd > 0.0:
		portal_cd = maxf(0.0, portal_cd - delta)
	# 双重保险锁死 Y 平面与速度上限，杜绝穿墙或起飞
	var gp := global_position
	if absf(gp.y - plane_y) > 0.002:
		gp.y = plane_y
		global_position = gp
	var v := linear_velocity
	v.y = 0.0
	var spd := v.length()
	if spd > max_speed:
		v = v * (max_speed / spd)
		spd = max_speed
	linear_velocity = v

	# 渐进尾刹：高速顺滑穿越大湖，低速迅速收停（自然停稳约 2.9–3.6s）
	if not _fast_stop_active:
		if spd < 1.0:
			linear_damp = 6.8
		elif spd < 2.6:
			linear_damp = 3.2
		else:
			linear_damp = _default_damp

	# 轻微视觉呼吸/浮动（贴合水面高度，仅动 VisualRoot，不影响碰撞体平面）
	var t := Time.get_ticks_msec() * 0.001 + _pulse_phase
	if _visual_root != null:
		_visual_root.position.y = _visual_base_y + sin(t * 2.4) * 0.022
	if _halo_node != null:
		_halo_node.rotation.y += delta * (1.8 if lit else 0.7)
	if _flame_node != null:
		var fl := 0.92 + sin(t * 14.0) * 0.14
		_flame_node.scale = Vector3(fl, 0.95 + cos(t * 19.0) * 0.18, fl)


func set_fast_stop(enabled: bool, damp_val := 8.0) -> void:
	_fast_stop_active = enabled
	linear_damp = damp_val if enabled else _default_damp


func set_lit(animate := true) -> bool:
	if lit or cp_merged:
		return false
	lit = true
	_apply_lit_visual(animate)
	return true


func reset_ball_visual_lit_state(p_lit: bool) -> void:
	lit = p_lit
	_apply_lit_visual(false)


func _apply_lit_visual(animate: bool) -> void:
	if _core_mat == null:
		return
	if _lit_tween != null and _lit_tween.is_valid():
		_lit_tween.kill()

	var target_core_col: Color
	var target_petal_col: Color
	var peak_e := 3.5
	var rest_e := 2.0
	match kind:
		Kind.CUE:
			target_core_col = Color(1.0, 0.90, 0.48)
			target_petal_col = Color(0.98, 0.28, 0.16)
			peak_e = 3.2
			rest_e = 1.65
		Kind.CP:
			target_core_col = Color(1.0, 0.78, 0.90)
			target_petal_col = cp_color
			peak_e = 3.4
			rest_e = 1.70
		Kind.JAR:
			target_core_col = Color(1.0, 0.68, 0.26)
			target_petal_col = Color(0.86, 0.36, 0.16)
			peak_e = 2.8
			rest_e = 1.35
		Kind.OIL:
			target_core_col = Color(1.0, 0.50, 0.12)
			target_petal_col = Color(0.98, 0.24, 0.06)
			peak_e = 3.6
			rest_e = 1.85
		_:
			target_core_col = Color(1.0, 0.84, 0.44)
			target_petal_col = Color(0.98, 0.38, 0.46)
			peak_e = 3.0
			rest_e = 1.45

	if not lit:
		match kind:
			Kind.JAR:
				_petal_mat.albedo_color = Color(0.46, 0.36, 0.28)
				_petal_mat.emission = Color(0.32, 0.24, 0.18)
				_petal_mat.emission_energy_multiplier = 0.08
				_core_mat.emission = Color(0.68, 0.22, 0.18)
				_core_mat.emission_energy_multiplier = 0.25
			Kind.CP:
				_petal_mat.albedo_color = cp_color.lerp(Color(0.36, 0.32, 0.44), 0.35)
				_petal_mat.emission = cp_color
				_petal_mat.emission_energy_multiplier = 0.55
				_core_mat.emission = cp_color
				_core_mat.emission_energy_multiplier = 0.75
			Kind.OIL:
				_petal_mat.albedo_color = Color(0.76, 0.24, 0.12)
				_petal_mat.emission = Color(1.0, 0.34, 0.08)
				_petal_mat.emission_energy_multiplier = 0.95
				_core_mat.emission = Color(1.0, 0.62, 0.16)
				_core_mat.emission_energy_multiplier = 1.65
			_:
				_petal_mat.albedo_color = Color(0.34, 0.42, 0.54)
				_petal_mat.emission = Color(0.32, 0.48, 0.68)
				_petal_mat.emission_energy_multiplier = 0.12
				_core_mat.emission = Color(0.36, 0.50, 0.72)
				_core_mat.emission_energy_multiplier = 0.12
		if _ring_mat != null:
			_ring_mat.emission_energy_multiplier = 0.35 if kind == Kind.CP else 0.12
		return

	_petal_mat.albedo_color = target_petal_col
	_petal_mat.emission = target_petal_col
	_core_mat.albedo_color = target_core_col
	_core_mat.emission = target_core_col

	if not animate:
		_petal_mat.emission_energy_multiplier = rest_e
		_core_mat.emission_energy_multiplier = rest_e * 1.15
		if _ring_mat != null:
			_ring_mat.emission_energy_multiplier = 2.1
		return

	_petal_mat.emission_energy_multiplier = 0.15
	_core_mat.emission_energy_multiplier = 0.25
	_lit_tween = create_tween()
	_lit_tween.set_parallel(true)
	_lit_tween.tween_property(_petal_mat, "emission_energy_multiplier", peak_e, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_lit_tween.tween_property(_core_mat, "emission_energy_multiplier", peak_e * 1.2, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_lit_tween.chain().tween_property(_petal_mat, "emission_energy_multiplier", rest_e, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lit_tween.parallel().tween_property(_core_mat, "emission_energy_multiplier", rest_e * 1.15, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _ring_mat != null:
		_lit_tween.parallel().tween_property(_ring_mat, "emission_energy_multiplier", 2.2, 0.20)
	if _visual_root != null:
		var pop := create_tween()
		pop.tween_property(_visual_root, "scale", Vector3(1.16, 1.18, 1.16), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(_visual_root, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _make_mat(col: Color, rough := 0.42, metal := 0.05, emit := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0 or emit != Color.BLACK:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_lotus_base(parent: Node3D, s: float, leaf_col: Color, petal_mat: StandardMaterial3D, core_mat: StandardMaterial3D, petal_count := 8) -> void:
	# 荷叶浮盘（复用原莲花灯剪影并等比放大至匹配半径）
	var pad_mesh := CylinderMesh.new()
	pad_mesh.top_radius = s * 0.96
	pad_mesh.bottom_radius = s * 0.80
	pad_mesh.height = s * 0.14
	pad_mesh.radial_segments = 16
	_add_mesh(parent, pad_mesh, _make_mat(leaf_col, 0.62, 0.0), Vector3(0.0, -s * 0.16, 0.0))

	# 两圈花瓣（上扬层次感）
	var pm := BoxMesh.new()
	pm.size = Vector3(s * 0.34, s * 0.07, s * 0.50)
	for ring_i in range(2):
		var n := petal_count
		var tilt := 28.0 if ring_i == 0 else 52.0
		var r_off := s * (0.50 if ring_i == 0 else 0.36)
		var y_off := s * (0.04 if ring_i == 0 else 0.12)
		var ang_off := 0.0 if ring_i == 0 else (PI / float(n))
		for i in range(n):
			var a := ang_off + float(i) * TAU / float(n)
			var p := Vector3(sin(a) * r_off, y_off, cos(a) * r_off)
			_add_mesh(parent, pm, petal_mat, p, Vector3(-tilt, rad_to_deg(a), 0.0))

	# 灯芯圆灯罩
	var cup := CylinderMesh.new()
	cup.top_radius = s * 0.36
	cup.bottom_radius = s * 0.28
	cup.height = s * 0.36
	cup.radial_segments = 12
	_add_mesh(parent, cup, core_mat, Vector3(0.0, s * 0.14, 0.0))


func _build_default_visual() -> void:
	var s := radius
	match kind:
		Kind.CUE:
			_petal_mat = _make_mat(Color(1.0, 0.34, 0.22), 0.32, 0.05, Color(1.0, 0.30, 0.16), 2.6)
			_core_mat = _make_mat(Color(1.0, 0.94, 0.62), 0.20, 0.0, Color(1.0, 0.88, 0.44), 3.2)
			_ring_mat = _make_mat(Color(1.0, 0.82, 0.28), 0.24, 0.82, Color(1.0, 0.78, 0.22), 2.2)
			_build_lotus_base(_visual_root, s, Color(0.24, 0.48, 0.32), _petal_mat, _core_mat, 10)
			# 主灯专属旋转金环 + 顶珠
			_halo_node = Node3D.new()
			_halo_node.position = Vector3(0.0, s * 0.06, 0.0)
			_visual_root.add_child(_halo_node)
			var torus := TorusMesh.new()
			torus.inner_radius = s * 0.98
			torus.outer_radius = s * 1.10
			torus.rings = 24
			_add_mesh(_halo_node, torus, _ring_mat, Vector3(0.0, 0.0, 0.0))
			var gem := SphereMesh.new()
			gem.radius = s * 0.18
			gem.height = s * 0.36
			_add_mesh(_visual_root, gem, _core_mat, Vector3(0.0, s * 0.40, 0.0))

		Kind.CP:
			_petal_mat = _make_mat(cp_color, 0.34, 0.05, cp_color, 0.55)
			_core_mat = _make_mat(Color(1.0, 0.90, 0.96), 0.24, 0.0, cp_color, 0.75)
			_ring_mat = _make_mat(cp_color, 0.22, 0.15, cp_color, 1.35)
			_build_lotus_base(_visual_root, s, Color(0.32, 0.40, 0.42), _petal_mat, _core_mat, 8)
			# 醒目同色飘带环（一眼辨识 CP 配对）
			_halo_node = Node3D.new()
			_halo_node.position = Vector3(0.0, s * 0.28, 0.0)
			_visual_root.add_child(_halo_node)
			var tr := TorusMesh.new()
			tr.inner_radius = s * 0.78
			tr.outer_radius = s * 0.90
			tr.rings = 20
			_add_mesh(_halo_node, tr, _ring_mat, Vector3.ZERO, Vector3(12.0, 0.0, 0.0))
			# 双条丝绸飘带
			var rib := BoxMesh.new()
			rib.size = Vector3(s * 0.12, s * 0.03, s * 0.58)
			_add_mesh(_halo_node, rib, _ring_mat, Vector3(s * 0.72, 0.08, s * 0.22), Vector3(-16.0, 28.0, 0.0))
			_add_mesh(_halo_node, rib, _ring_mat, Vector3(-s * 0.72, 0.08, -s * 0.22), Vector3(16.0, 28.0, 0.0))

		Kind.JAR:
			# 浮水小酒坛（粗陶圆腹 + 红布封口 + 木托圈）
			_petal_mat = _make_mat(Color(0.46, 0.36, 0.28), 0.68, 0.06, Color(0.32, 0.24, 0.18), 0.08)
			_core_mat = _make_mat(Color(0.86, 0.18, 0.14), 0.58, 0.0, Color(0.68, 0.22, 0.18), 0.25)
			var tray := CylinderMesh.new()
			tray.top_radius = s * 0.86
			tray.bottom_radius = s * 0.78
			tray.height = s * 0.12
			_add_mesh(_visual_root, tray, _make_mat(Color(0.34, 0.24, 0.16), 0.76), Vector3(0.0, -s * 0.16, 0.0))
			var belly := SphereMesh.new()
			belly.radius = s * 0.62
			belly.height = s * 0.96
			_add_mesh(_visual_root, belly, _petal_mat, Vector3(0.0, s * 0.20, 0.0))
			var neck := CylinderMesh.new()
			neck.top_radius = s * 0.28
			neck.bottom_radius = s * 0.34
			neck.height = s * 0.28
			_add_mesh(_visual_root, neck, _petal_mat, Vector3(0.0, s * 0.68, 0.0))
			var cloth := CylinderMesh.new()
			cloth.top_radius = s * 0.32
			cloth.bottom_radius = s * 0.38
			cloth.height = s * 0.22
			_add_mesh(_visual_root, cloth, _core_mat, Vector3(0.0, s * 0.82, 0.0))
			var label := BoxMesh.new()
			label.size = Vector3(s * 0.32, s * 0.30, s * 0.06)
			_add_mesh(_visual_root, label, _make_mat(Color(0.96, 0.84, 0.56), 0.72, 0.0, Color(0.88, 0.72, 0.36), 0.15), Vector3(0.0, s * 0.24, s * 0.59))

		Kind.OIL:
			# 火折油灯（橘红铜盘 + 跳动火苗）
			_petal_mat = _make_mat(Color(0.76, 0.24, 0.12), 0.36, 0.35, Color(1.0, 0.34, 0.08), 0.95)
			_core_mat = _make_mat(Color(1.0, 0.62, 0.16), 0.22, 0.0, Color(1.0, 0.58, 0.14), 1.65)
			_ring_mat = _make_mat(Color(1.0, 0.42, 0.10), 0.28, 0.4, Color(1.0, 0.38, 0.06), 1.1)
			var brass := _make_mat(Color(0.78, 0.56, 0.22), 0.32, 0.82)
			var bowl := CylinderMesh.new()
			bowl.top_radius = s * 0.84
			bowl.bottom_radius = s * 0.56
			bowl.height = s * 0.36
			_add_mesh(_visual_root, bowl, _petal_mat, Vector3(0.0, -s * 0.04, 0.0))
			var rim := TorusMesh.new()
			rim.inner_radius = s * 0.76
			rim.outer_radius = s * 0.88
			rim.rings = 18
			_add_mesh(_visual_root, rim, brass, Vector3(0.0, s * 0.16, 0.0))
			_flame_node = Node3D.new()
			_flame_node.position = Vector3(0.0, s * 0.22, 0.0)
			_visual_root.add_child(_flame_node)
			var cone := CylinderMesh.new()
			cone.top_radius = 0.02
			cone.bottom_radius = s * 0.42
			cone.height = s * 0.90
			_add_mesh(_flame_node, cone, _core_mat, Vector3(0.0, s * 0.36, 0.0))
			var inner_f := SphereMesh.new()
			inner_f.radius = s * 0.28
			inner_f.height = s * 0.52
			_add_mesh(_flame_node, inner_f, _make_mat(Color(1.0, 0.94, 0.56), 0.2, 0.0, Color(1.0, 0.90, 0.42), 2.8), Vector3(0.0, s * 0.22, 0.0))

		_:
			# 普通暗灯（高空俯视清晰冷青轮廓 + 微发光环 -> 撞亮瞬间变粉金温暖荷灯）
			_petal_mat = _make_mat(Color(0.38, 0.50, 0.66), 0.46, 0.0, Color(0.36, 0.56, 0.80), 0.24)
			_core_mat = _make_mat(Color(0.48, 0.62, 0.82), 0.40, 0.0, Color(0.42, 0.64, 0.92), 0.30)
			_ring_mat = _make_mat(Color(0.48, 0.72, 0.96), 0.32, 0.0, Color(0.44, 0.68, 0.96), 0.38)
			_build_lotus_base(_visual_root, s, Color(0.18, 0.34, 0.26), _petal_mat, _core_mat, 8)
			var outline := TorusMesh.new()
			outline.inner_radius = s * 0.88
			outline.outer_radius = s * 0.98
			outline.rings = 16
			_add_mesh(_visual_root, outline, _ring_mat, Vector3(0.0, -s * 0.06, 0.0))
