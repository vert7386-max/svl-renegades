class_name SnowWalker
extends Node3D

# Standalone Alpine snow mountain walker & snowboarder controller (pure PBR, zero combat).
# Reuses biomechanical 10-point Catmull-Rom gait, empty-handed lap seated pose, and
# FK lip-aligned eat/sip (F), plus:
# - Playable Snowboard stance (sideways carving, leaning into turns, ollie + mid-air grab)
# - Onsen soak mode (relaxed posture, folded white towel on head, rosy blush cheeks)
# - Hot cocoa mug & color-changing marshmallow roasting skewer props
# - Crisp granular snow crunch & ski carve audio

signal char_changed(char_id: String)
signal item_consumed(bites_left: int, max_bites: int, finished: bool, kind: String)

const CHAR_ORDER := ["luna", "skyler", "velvet"]
const CHAR_SPECS := {
	"luna":   {"name": "Luna 露娜",     "glb": "res://assets/models/chars/luna.glb",   "height": 1.67},
	"skyler": {"name": "Skyler 斯凯勒", "glb": "res://assets/models/chars/skyler.glb", "height": 1.71},
	"velvet": {"name": "Velvet 薇薇特", "glb": "res://assets/models/chars/velvet.glb", "height": 1.65},
}

const WALK_SPEED := 2.35
const RUN_SPEED := 5.40
const MAX_BITES := 4
const EAT_DURATION := 1.35
const JUMP_VEL := 4.8
const GRAVITY := 14.0
const BODY_RADIUS := 0.30

const WALK_HIP_DEG   := [24.0, 18.0,  8.0, -2.0, -10.0, -14.0, -4.0, 14.0, 26.0, 25.0]
const WALK_KNEE_DEG  := [ 3.0, 18.0, 10.0,  3.0,   2.0,  16.0, 40.0, 58.0, 34.0,  8.0]
const WALK_ANKLE_DEG := [ 0.0,  4.0, -4.0, -8.0, -10.0,  12.0, 18.0,  5.0, -2.0, -1.0]
const WALK_ARM_DEG   := [-18.0, -20.0, -12.0, -2.0, 8.0, 18.0, 22.0, 16.0, 4.0, -10.0]
const WALK_ELBOW_DEG := [10.0,  8.0, 14.0, 22.0, 28.0,  34.0, 34.0, 26.0, 18.0, 12.0]

const RUN_HIP_DEG    := [28.0, 16.0,  0.0, -14.0, -19.0, -4.0,  24.0, 44.0, 42.0, 34.0]
const RUN_KNEE_DEG   := [18.0, 40.0, 32.0,  16.0,  30.0, 68.0, 104.0, 96.0, 52.0, 22.0]
const RUN_ANKLE_DEG  := [ 4.0,-12.0,-18.0,  -8.0,  22.0, 14.0,   4.0, -4.0, -6.0, -2.0]
const RUN_ARM_DEG    := [-24.0,-28.0,-16.0,   4.0,  22.0, 34.0,  32.0, 18.0, -2.0,-14.0]
const RUN_ELBOW_DEG  := [76.0, 74.0, 80.0,  86.0,  92.0, 94.0,  92.0, 86.0, 80.0, 78.0]

var active_id := "luna"
var rigs := {}
var anims := {}
var skels := {}
var bone_maps := {}

var world_pos := Vector3(0.0, 18.0, -35.0)
var vel := Vector3.ZERO
var vy := 0.0
var grounded := true
var facing_yaw := 0.0

var _stride_phase := 0.0
var _walk_w := 0.0
var _run_w := 0.0
var _turn_bank := 0.0
var _land_dip := 0.0
var _is_running_latch := false
var _first_person := false
var _in_gondola := false
var _surface_kind := "snow" # "snow", "wood", "stone"
var _sfx_enabled := true

# Mode states
var is_sitting := false
var is_sleeping := false
var is_soaking := false
var is_snowboarding := false
var is_roasting := false
var board_carve := 0.0
var board_grab := 0.0
var board_pitch := 0.0
var board_spin := 0.0
var board_flip := 0.0
var board_grind := false
var board_grab_style := 0
var _board_zone := "main"
var _crouch_t := 0.0
var _seat_pos := Vector3.ZERO
var _seat_yaw := 0.0
var _seat_height := 0.42
var _sit_blend := 0.0

# Hand props
var _manual_eat_t := -1.0
var _eat_consumed := false
var _bites_left := 0
var _eat_blend := 0.0
var _holding_name := ""
var _holding_kind := ""
var _roast_progress := 0.0
var _hand_prop_root: Node3D
var _prop_main: MeshInstance3D
var _prop_main_mat: StandardMaterial3D

# Accessories: snowboard, onsen towel & rosy blush
var _board_root: Node3D
var _towel_root: Node3D
var _blush_root: Node3D
var _contact_shadow: MeshInstance3D

# Audio
var _step_player: AudioStreamPlayer
var _eat_player: AudioStreamPlayer
var _carve_player: AudioStreamPlayer
var _grind_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _wav_snow: AudioStreamWAV
var _wav_wood: AudioStreamWAV
var _wav_stone: AudioStreamWAV
var _wav_ice: AudioStreamWAV
var _wav_sip: AudioStreamWAV
var _wav_carve: AudioStreamWAV
var _wav_powder: AudioStreamWAV
var _wav_ice_carve: AudioStreamWAV
var _wav_grind: AudioStreamWAV
var _wav_wind: AudioStreamWAV
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for id in CHAR_ORDER:
		var sp: Dictionary = CHAR_SPECS[id]
		var loaded := _load_pbr_character(sp["glb"], sp["height"])
		var root_node: Node3D = loaded["root"]
		root_node.visible = (id == active_id)
		add_child(root_node)
		rigs[id] = root_node
		var ap: AnimationPlayer = loaded["anim"]
		anims[id] = ap
		if ap != null: ap.stop()
		var sk: Skeleton3D = loaded["skeleton"]
		skels[id] = sk
		bone_maps[id] = _build_bone_map(sk)
		_apply_locomotion_pose(id, 1.0, 0.0, 0.0, 0.0, 0.0)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(0.08, 0.14, 0.24, 0.36), Color(0.08, 0.14, 0.24, 0.0)])
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.95, 0.5); gt.width = 64; gt.height = 64
	var sm := StandardMaterial3D.new(); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = gt; sm.roughness = 1.0; sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_contact_shadow = MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(0.76, 0.76)
	_contact_shadow.mesh = qm; _contact_shadow.material_override = sm
	_contact_shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_contact_shadow.position = Vector3(0.0, 0.015, 0.0)
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)

	_build_snowboard_mesh()
	_build_onsen_accessories()
	_hand_prop_root = Node3D.new(); _hand_prop_root.visible = false; add_child(_hand_prop_root)
	_init_audio()
	position = world_pos


func _exit_tree() -> void:
	for ap in [_step_player, _eat_player, _carve_player, _grind_player, _wind_player]:
		if ap != null:
			ap.stop()
			ap.stream = null


func _make_mat(col: Color, rough := 0.48, metal := 0.0, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough; m.metallic = metal
	if alpha < 0.99: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0: m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = emit_e
	return m


func _build_snowboard_mesh() -> void:
	_board_root = Node3D.new()
	_board_root.visible = false
	add_child(_board_root)
	var deck_m := _make_mat(Color(0.11, 0.44, 0.64), 0.24, 0.16)
	var base_m := _make_mat(Color(0.14, 0.17, 0.22), 0.26, 0.28)
	var stripe_m := _make_mat(Color(0.96, 0.44, 0.22), 0.28, 0.10)
	var cream_m := _make_mat(Color(0.96, 0.96, 0.98), 0.30, 0.06)
	var bind_m := _make_mat(Color(0.14, 0.15, 0.18), 0.56, 0.24)
	var strap_m := _make_mat(Color(0.94, 0.42, 0.20), 0.48, 0.12)

	# Seamless curved twin-tip Alpine snowboard (+Z = upward-rockered NOSE, -Z = upward-rockered TAIL!)
	var n_seg := 32
	var half_len := 0.78
	var thick := 0.022
	var z_pts := PackedFloat32Array()
	var y_pts := PackedFloat32Array()
	var hw_pts := PackedFloat32Array()
	for i in range(n_seg + 1):
		var u := float(i) / float(n_seg) * 2.0 - 1.0 # -1 (tail) .. +1 (nose)
		var z := u * half_len
		var au := absf(u)
		# Smooth UPWARD rocker kick on both tail (-Z) and nose (+Z, slightly longer/higher nose kick!)
		var rocker := 0.0
		if au > 0.62:
			var kt := (au - 0.62) / 0.38
			rocker = kt * kt * (0.095 if u > 0.0 else 0.075)
		# Authentic sidecut waist (0.268m center, 0.304m shoulders, silky rounded oval tips)
		var hw := 0.134 + 0.018 * clampf(au / 0.68, 0.0, 1.0)
		if au > 0.68:
			var rt := clampf((au - 0.68) / 0.32, 0.0, 1.0)
			hw *= sqrt(maxf(0.004, 1.0 - rt * rt))
		z_pts.append(z); y_pts.append(rocker); hw_pts.append(hw)

	var st_top := SurfaceTool.new(); st_top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_side := SurfaceTool.new(); st_side.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(n_seg):
		var z0 := z_pts[i]; var y0 := y_pts[i]; var w0 := hw_pts[i]
		var z1 := z_pts[i + 1]; var y1 := y_pts[i + 1]; var w1 := hw_pts[i + 1]
		var tl0 := Vector3( w0, y0 + thick, z0); var tr0 := Vector3(-w0, y0 + thick, z0)
		var tl1 := Vector3( w1, y1 + thick, z1); var tr1 := Vector3(-w1, y1 + thick, z1)
		var bl0 := Vector3( w0, y0, z0);         var br0 := Vector3(-w0, y0, z0)
		var bl1 := Vector3( w1, y1, z1);         var br1 := Vector3(-w1, y1, z1)
		# Top deck (+Y normal)
		st_top.add_vertex(tl0); st_top.add_vertex(tl1); st_top.add_vertex(tr1)
		st_top.add_vertex(tl0); st_top.add_vertex(tr1); st_top.add_vertex(tr0)
		# Bottom glide base (-Y normal)
		st_side.add_vertex(bl0); st_side.add_vertex(br1); st_side.add_vertex(bl1)
		st_side.add_vertex(bl0); st_side.add_vertex(br0); st_side.add_vertex(br1)
		# Steel side edges (+X and -X)
		st_side.add_vertex(bl0); st_side.add_vertex(bl1); st_side.add_vertex(tl1)
		st_side.add_vertex(bl0); st_side.add_vertex(tl1); st_side.add_vertex(tl0)
		st_side.add_vertex(br0); st_side.add_vertex(tr1); st_side.add_vertex(br1)
		st_side.add_vertex(br0); st_side.add_vertex(tr0); st_side.add_vertex(tr1)
	st_top.generate_normals(); st_side.generate_normals()
	var top_mi := MeshInstance3D.new(); top_mi.mesh = st_top.commit(); top_mi.material_override = deck_m
	_board_root.add_child(top_mi)
	var side_mi := MeshInstance3D.new(); side_mi.mesh = st_side.commit(); side_mi.material_override = base_m
	_board_root.add_child(side_mi)

	# Bold center racing stripe + crisp white nose chevron pointing FORWARD (+Z nose!)
	var stripe := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(0.11, 0.004, 0.94)
	stripe.mesh = sm; stripe.material_override = stripe_m; stripe.position = Vector3(0, thick + 0.0025, 0.02)
	_board_root.add_child(stripe)
	for side: float in [-1.0, 1.0]:
		var chev := MeshInstance3D.new(); var chm := BoxMesh.new(); chm.size = Vector3(0.036, 0.004, 0.14)
		chev.mesh = chm; chev.material_override = cream_m
		chev.position = Vector3(side * 0.042, thick + 0.004, 0.44)
		chev.rotation_degrees = Vector3(0.0, -side * 34.0, 0.0)
		_board_root.add_child(chev)

	# Two authentic duck-stance snowboard bindings (Regular stance: heels on +X, toes on -X!)
	# Front binding at +0.23 (+Z nose), Rear binding at -0.23 (-Z tail) matching exact foot stance!
	for binfo in [{"z": 0.23, "ang": 10.0}, {"z": -0.23, "ang": -10.0}]:
		var bnode := Node3D.new()
		bnode.position = Vector3(0.0, thick, float(binfo["z"]))
		bnode.rotation_degrees = Vector3(0.0, float(binfo["ang"]), 0.0)
		_board_root.add_child(bnode)
		# Baseplate
		var bp := MeshInstance3D.new(); var bpm := BoxMesh.new(); bpm.size = Vector3(0.25, 0.022, 0.13)
		bp.mesh = bpm; bp.material_override = bind_m; bp.position = Vector3(0.0, 0.011, 0.0); bnode.add_child(bp)
		# Ergonomic HEEL highback on +X (cleanly cradling behind rider's ankle/calf!)
		var hb := MeshInstance3D.new(); var hbm := BoxMesh.new(); hbm.size = Vector3(0.024, 0.145, 0.115)
		hb.mesh = hbm; hb.material_override = bind_m
		hb.position = Vector3(0.118, 0.088, 0.0); hb.rotation_degrees = Vector3(0.0, 0.0, -10.0); bnode.add_child(hb)
		# Closed arch ankle strap (top pad + two side anchor arms down to baseplate) + toe cap strap
		var ast := MeshInstance3D.new(); var astm := BoxMesh.new(); astm.size = Vector3(0.056, 0.020, 0.132)
		ast.mesh = astm; ast.material_override = strap_m; ast.position = Vector3(0.01, 0.086, 0.0); bnode.add_child(ast)
		for sz: float in [-0.062, 0.062]:
			var arm := MeshInstance3D.new(); var armm := BoxMesh.new(); armm.size = Vector3(0.036, 0.072, 0.016)
			arm.mesh = armm; arm.material_override = bind_m; arm.position = Vector3(0.01, 0.048, sz); bnode.add_child(arm)
		var tst := MeshInstance3D.new(); var tstm := BoxMesh.new(); tstm.size = Vector3(0.042, 0.018, 0.128)
		tst.mesh = tstm; tst.material_override = bind_m; tst.position = Vector3(-0.082, 0.054, 0.0); bnode.add_child(tst)


func _build_onsen_accessories() -> void:
	_towel_root = Node3D.new(); _towel_root.visible = false; add_child(_towel_root)
	var towel_m := _make_mat(Color(0.97, 0.96, 0.93), 0.92)
	var band_m := _make_mat(Color(0.84, 0.36, 0.30), 0.88)
	var tm := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.19, 0.042, 0.12)
	tm.mesh = bm; tm.material_override = towel_m; _towel_root.add_child(tm)
	var roll := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.022; cm.bottom_radius = 0.022; cm.height = 0.20; cm.radial_segments = 10
	roll.mesh = cm; roll.material_override = towel_m; roll.position = Vector3(0, 0.01, -0.055); roll.rotation_degrees = Vector3(0, 0, 90); _towel_root.add_child(roll)
	var st := MeshInstance3D.new(); var stm := BoxMesh.new(); stm.size = Vector3(0.194, 0.045, 0.02)
	st.mesh = stm; st.material_override = band_m; st.position = Vector3(0, 0.002, 0.035); _towel_root.add_child(st)

	_blush_root = Node3D.new(); _blush_root.visible = false; add_child(_blush_root)
	var blush_m := _make_mat(Color(0.98, 0.42, 0.44), 0.85, 0.0, 0.22, 0.48)
	for sx in [-0.058, 0.058]:
		var ch := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = 0.020; q.height = 0.012; q.radial_segments = 10
		ch.mesh = q; ch.material_override = blush_m; ch.position = Vector3(sx, -0.015, 0.095); ch.scale = Vector3(1.2, 0.65, 0.35); _blush_root.add_child(ch)


func _add_pm(mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
	mi.position = pos; mi.rotation_degrees = rot_deg; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand_prop_root.add_child(mi); return mi


func set_item(item_name: String, kind: String, col: Color, accent := Color(1.0, 0.95, 0.85)) -> void:
	for ch in _hand_prop_root.get_children(): ch.queue_free()
	_prop_main = null; _prop_main_mat = null
	_holding_name = item_name; _holding_kind = kind
	_roast_progress = 0.0; is_roasting = false
	_bites_left = MAX_BITES if item_name != "" else 0
	_manual_eat_t = -1.0; _eat_consumed = false
	if item_name == "": _hand_prop_root.visible = false; return

	match kind:
		"cocoa":
			var mug := CylinderMesh.new(); mug.top_radius = 0.044; mug.bottom_radius = 0.038; mug.height = 0.098; mug.radial_segments = 14
			_add_pm(mug, _make_mat(col, 0.32), Vector3(0.0, 0.035, 0.0))
			var handle := TorusMesh.new(); handle.inner_radius = 0.018; handle.outer_radius = 0.026; handle.rings = 10
			_add_pm(handle, _make_mat(col, 0.32), Vector3(0.046, 0.035, 0.0), Vector3(0, 0, 90))
			var liq := CylinderMesh.new(); liq.top_radius = 0.039; liq.bottom_radius = 0.036; liq.height = 0.012; liq.radial_segments = 12
			_prop_main_mat = _make_mat(accent, 0.22, 0.0, 0.08)
			_prop_main = _add_pm(liq, _prop_main_mat, Vector3(0.0, 0.078, 0.0))
			for mx in [-0.012, 0.014, 0.0]:
				var mm := SphereMesh.new(); mm.radius = 0.009; mm.height = 0.014; mm.radial_segments = 8
				_add_pm(mm, _make_mat(Color(0.99, 0.97, 0.92), 0.72), Vector3(mx, 0.087, mx * 0.6))
		"skewer":
			# Bamboo stick + plump marshmallow that toasts from white -> golden brown!
			var stk := CylinderMesh.new(); stk.top_radius = 0.004; stk.bottom_radius = 0.005; stk.height = 0.42; stk.radial_segments = 6
			_add_pm(stk, _make_mat(Color(0.76, 0.60, 0.38), 0.78), Vector3(0.0, 0.04, 0.17), Vector3(82, 0, 0))
			var ms := CylinderMesh.new(); ms.top_radius = 0.028; ms.bottom_radius = 0.028; ms.height = 0.056; ms.radial_segments = 14
			_prop_main_mat = _make_mat(Color(0.99, 0.98, 0.95), 0.80)
			_prop_main = _add_pm(ms, _prop_main_mat, Vector3(0.0, 0.068, 0.34), Vector3(82, 0, 0))
		"sake":
			var cup := CylinderMesh.new(); cup.top_radius = 0.032; cup.bottom_radius = 0.022; cup.height = 0.048; cup.radial_segments = 12
			_add_pm(cup, _make_mat(col, 0.28), Vector3(0.0, 0.022, 0.0))
			var liq := CylinderMesh.new(); liq.top_radius = 0.028; liq.bottom_radius = 0.024; liq.height = 0.008; liq.radial_segments = 12
			_prop_main_mat = _make_mat(accent, 0.12, 0.0, 0.10, 0.85)
			_prop_main = _add_pm(liq, _prop_main_mat, Vector3(0.0, 0.042, 0.0))
	_update_prop_scale()
	_hand_prop_root.visible = (not _first_person) and (not _in_gondola)


func set_roast_progress(p: float) -> void:
	_roast_progress = clampf(p, 0.0, 1.0)
	if _holding_kind == "skewer" and _prop_main_mat != null:
		var c: Color
		if _roast_progress < 0.68:
			c = Color(0.99, 0.98, 0.95).lerp(Color(0.90, 0.62, 0.26), _roast_progress / 0.68)
		else:
			c = Color(0.90, 0.62, 0.26).lerp(Color(0.32, 0.18, 0.09), (_roast_progress - 0.68) / 0.32)
		_prop_main_mat.albedo_color = c
		_prop_main_mat.emission_enabled = _roast_progress > 0.2
		_prop_main_mat.emission = Color(1.0, 0.56, 0.20)
		_prop_main_mat.emission_energy_multiplier = _roast_progress * 0.25


func get_roast_progress() -> float: return _roast_progress


func _update_prop_scale() -> void:
	if _prop_main == null: return
	var f := clampf(float(_bites_left) / float(MAX_BITES), 0.0, 1.0)
	_prop_main.visible = _bites_left > 0
	var s := maxf(0.28, f)
	_prop_main.scale = Vector3(s, s, s) if _holding_kind == "skewer" else Vector3(1.0, s, 1.0)


func trigger_eat() -> bool:
	if _holding_name == "" or _bites_left <= 0 or _manual_eat_t >= 0.0: return false
	_manual_eat_t = 0.0; _eat_consumed = false; return true


func trigger_crouch() -> void: _crouch_t = 0.72
func get_bites_left() -> int: return _bites_left
func has_item() -> bool: return _holding_name != ""
func get_item_name() -> String: return _holding_name
func get_item_kind() -> String: return _holding_kind


func set_snowboarding(enabled: bool) -> void:
	is_snowboarding = enabled
	board_spin = 0.0
	board_flip = 0.0
	board_grind = false
	if _board_root != null:
		_board_root.visible = enabled and (not _first_person) and (not _in_gondola)
	if not enabled:
		var rig: Node3D = rigs.get(active_id)
		if rig != null:
			rig.rotation = Vector3(0.0, facing_yaw, 0.0)
			rig.position = Vector3.ZERO
		if _carve_player != null: _carve_player.stop()
		if _grind_player != null: _grind_player.stop()
		if _wind_player != null: _wind_player.stop()


func set_in_gondola(inside: bool) -> void:
	_in_gondola = inside
	_sync_visibility()


func set_soaking(soaking: bool, seat_pos := Vector3.ZERO, seat_yaw := 0.0) -> void:
	is_soaking = soaking
	if soaking:
		is_sitting = true; is_sleeping = false
		_seat_pos = seat_pos; _seat_yaw = seat_yaw; _seat_height = 0.34
		world_pos = seat_pos; facing_yaw = seat_yaw; vel = Vector3.ZERO; vy = 0.0; grounded = true
	else:
		is_sitting = false; _sit_blend = 0.0
	_sync_visibility()


func sit_on(seat_pos: Vector3, seat_yaw: float, seat_height: float, sleeping := false) -> void:
	is_sitting = true; is_sleeping = sleeping; is_soaking = false
	_seat_pos = seat_pos; _seat_yaw = seat_yaw; _seat_height = seat_height
	world_pos = seat_pos; facing_yaw = seat_yaw; vel = Vector3.ZERO; vy = 0.0; grounded = true
	_sync_visibility()


func stand_up(exit_pos: Vector3) -> void:
	if not is_sitting and not is_soaking and not is_sleeping: return
	is_sitting = false; is_sleeping = false; is_soaking = false; _sit_blend = 0.0
	var rig := rigs[active_id] as Node3D; rig.rotation = Vector3(0.0, facing_yaw, 0.0); rig.position = Vector3.ZERO
	world_pos = exit_pos; position = world_pos
	_sync_visibility()


func _sync_visibility() -> void:
	var vis := (not _first_person) and (not _in_gondola)
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = vis and (id == active_id)
	if _contact_shadow != null: _contact_shadow.visible = vis and (not is_sitting) and (not is_soaking)
	if _hand_prop_root != null: _hand_prop_root.visible = vis and (_holding_name != "")
	if _board_root != null: _board_root.visible = vis and is_snowboarding
	if _towel_root != null: _towel_root.visible = vis and is_soaking
	if _blush_root != null: _blush_root.visible = vis and is_soaking


func _load_pbr_character(res_path: String, target_height: float) -> Dictionary:
	var wrapper := Node3D.new()
	var packed: Resource = ResourceLoader.load(res_path)
	if packed == null or not (packed is PackedScene): return {"root": wrapper, "anim": null, "skeleton": null}
	var mr := (packed as PackedScene).instantiate() as Node3D
	wrapper.add_child(mr)
	var aabb := GlbHelper._compute_local_aabb(mr)
	if aabb.size.y > 0.001:
		var sf := target_height / aabb.size.y; mr.scale = Vector3.ONE * sf; mr.position.y = -aabb.position.y * sf
	_tune_pbr_recursive(mr)
	return {"root": wrapper, "anim": GlbHelper._find_animation_player(mr), "skeleton": GlbHelper._find_skeleton(mr)}


func _tune_pbr_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; mi.material_overlay = null
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var src := mi.get_active_material(s) as StandardMaterial3D
				if src != null:
					var d := src.duplicate() as StandardMaterial3D
					d.next_pass = null; d.emission_enabled = false; d.metallic = minf(d.metallic, 0.14)
					d.roughness = maxf(d.roughness, 0.68) if d.roughness_texture == null else 0.82
					d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mi.set_surface_override_material(s, d)
	for ch in node.get_children(): _tune_pbr_recursive(ch)


func _build_bone_map(sk: Skeleton3D) -> Dictionary:
	var m := {}; if sk == null: return m
	for bn in ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]:
		var i := sk.find_bone(bn); if i >= 0: m[bn] = i
	return m


func _set_bone(sk: Skeleton3D, bmap: Dictionary, bn: String, euler: Vector3, blend: float) -> void:
	if not bmap.has(bn): return
	var i: int = bmap[bn]; sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(Quaternion.from_euler(euler), blend))


func set_character(char_id: String) -> void:
	if not CHAR_SPECS.has(char_id): return
	active_id = char_id
	_sync_visibility()
	var ap: AnimationPlayer = anims.get(active_id); if ap != null: ap.stop()
	_apply_locomotion_pose(active_id, 1.0, _walk_w, _run_w, _turn_bank, _land_dip)
	char_changed.emit(active_id)


func cycle_character() -> void: set_character(CHAR_ORDER[(CHAR_ORDER.find(active_id) + 1) % CHAR_ORDER.size()])


func set_first_person(enabled: bool) -> void:
	_first_person = enabled
	_sync_visibility()


func set_sfx_enabled(e: bool) -> void:
	_sfx_enabled = e
	if not e:
		if _carve_player != null: _carve_player.stop()
		if _grind_player != null: _grind_player.stop()
		if _wind_player != null: _wind_player.stop()


func toggle_run_cruise() -> bool: _is_running_latch = not _is_running_latch; return _is_running_latch
func is_run_cruise() -> bool: return _is_running_latch
func get_stride_bob() -> float: return 0.0


func place_at(pos: Vector3, yaw: float) -> void:
	world_pos = pos; facing_yaw = yaw; vel = Vector3.ZERO; vy = 0.0; grounded = true; position = world_pos
	var rig: Node3D = rigs.get(active_id)
	if rig != null: rig.rotation = Vector3(0.0, facing_yaw, 0.0); rig.position = Vector3.ZERO


func update_snowboard_visual(delta: float, spd: float, carve: float, pitch_rad: float, grab: float, air: bool, spin_rad := 0.0, grind := false, zone := "main", grab_style := 0, flip_rad := 0.0, bail_t := 0.0) -> void:
	board_carve = lerpf(board_carve, carve, clampf(delta * 10.0, 0.0, 1.0))
	board_pitch = lerpf(board_pitch, pitch_rad, clampf(delta * 12.0, 0.0, 1.0))
	board_grab = lerpf(board_grab, grab, clampf(delta * 12.0, 0.0, 1.0))
	board_spin = spin_rad
	board_flip = flip_rad
	board_grind = grind
	board_grab_style = grab_style
	_board_zone = zone
	position = world_pos
	var grind_yaw := 1.05 if grind else 0.0
	var base_yaw := facing_yaw + grind_yaw + (0.0 if (grind or air or bail_t > 0.01) else board_carve * 0.14)
	var board_roll := 0.0 if (grind or air or bail_t > 0.01) else -board_carve * 0.34
	var board_drop := 0.0 if grind else -0.038
	var rig := rigs[active_id] as Node3D
	var ap: AnimationPlayer = anims.get(active_id); if ap != null and ap.is_playing(): ap.stop()

	if bail_t > 0.001:
		# Dramatic snow wipeout tumble (bail_t: 1.0 -> 0.35 sprawled slide on snow, 0.35 -> 0.0 pop back up!)
		var fall_w := smoothstep(0.0, 0.38, bail_t)
		var tumble_yaw := sin(bail_t * PI * 1.6) * 0.55 * fall_w
		var bail_frame := Basis.from_euler(Vector3(board_pitch + fall_w * 0.22, base_yaw + tumble_yaw, fall_w * 1.18))
		var bail_pos := Vector3(0.0, 0.14 * fall_w + board_drop * (1.0 - fall_w), 0.0)
		if _board_root != null:
			_board_root.visible = is_snowboarding and (not _first_person) and (not _in_gondola)
			_board_root.basis = bail_frame
			_board_root.position = bail_pos
		rig.basis = bail_frame * Basis(Vector3.UP, -PI * 0.5)
		rig.position = bail_pos + bail_frame.y * (-0.02 - 0.06 * fall_w) + bail_frame.x * -0.025
		_apply_wipeout_pose(active_id, delta, fall_w)
	else:
		# Dual-axis aerial spin (Y) + frontflip/backflip (X) pivoted cleanly around rider's Center of Mass (0.78m)!
		var base_frame := Basis.from_euler(Vector3(board_pitch, base_yaw, board_roll))
		var trick_rot := Basis(Vector3.UP, board_spin) * Basis(Vector3.RIGHT, board_flip)
		var board_basis := base_frame * trick_rot
		var com_pivot := base_frame.y * 0.78 - board_basis.y * 0.78
		var b_pos := Vector3(0.0, board_drop, 0.0) + com_pivot
		if _board_root != null:
			_board_root.visible = is_snowboarding and (not _first_person) and (not _in_gondola)
			_board_root.basis = board_basis
			_board_root.position = b_pos
		var rider_roll := 0.0 if (grind or air) else -board_carve * 0.28
		var rider_base := Basis.from_euler(Vector3(board_pitch, base_yaw, rider_roll))
		var rider_frame := rider_base * trick_rot
		var r_com := rider_base.y * 0.78 - rider_frame.y * 0.78
		rig.basis = rider_frame * Basis(Vector3.UP, -PI * 0.5)
		var flip_tuck := clampf(absf(sin(board_flip * 0.5)), 0.0, 1.0) if air else 0.0
		# Drop hips toward board when crouching/grabbing/tucking so BOTH boots stay 100% locked inside bindings!
		var feet_h := -0.022 - clampf(absf(board_carve) * 0.025, 0.0, 0.025) - board_grab * 0.28 - flip_tuck * 0.13 + (-0.018 if grind else (0.015 if air else 0.0))
		rig.position = Vector3(0.0, board_drop, 0.0) + r_com + rider_frame.y * feet_h + rider_frame.x * -0.025
		_apply_snowboard_pose(active_id, delta, board_carve, board_grab, air, grind, grab_style, flip_tuck)
	if _contact_shadow != null:
		_contact_shadow.visible = (not _first_person) and (not _in_gondola) and (not grind)
		_contact_shadow.scale = Vector3(1.1, 1.8, 1.1)
	if _sfx_enabled and grind and bail_t <= 0.001 and _grind_player != null:
		if _carve_player != null and _carve_player.playing: _carve_player.stop()
		if not _grind_player.playing: _grind_player.play()
		_grind_player.volume_db = lerpf(-14.0, -7.5, clampf(spd / 18.0, 0.0, 1.0))
		_grind_player.pitch_scale = lerpf(0.92, 1.18, clampf(spd / 20.0, 0.0, 1.0))
	else:
		if _grind_player != null and _grind_player.playing: _grind_player.stop()
		if _sfx_enabled and not air and bail_t <= 0.001 and spd > 1.0 and _carve_player != null:
			var want_stream := _wav_powder if zone == "powder" else (_wav_ice_carve if (zone == "ice" or zone == "halfpipe") else _wav_carve)
			if _carve_player.stream != want_stream:
				_carve_player.stream = want_stream
			if not _carve_player.playing: _carve_player.play()
			_carve_player.volume_db = lerpf(-22.0, -8.0, clampf(spd / 20.0 + absf(carve) * 0.35, 0.0, 1.0))
			_carve_player.pitch_scale = lerpf(0.84, 1.32, clampf(spd / 22.0 + absf(carve) * 0.25, 0.0, 1.0))
		elif _carve_player != null and _carve_player.playing:
			_carve_player.stop()
	if _sfx_enabled and spd > 8.5 and _wind_player != null:
		if not _wind_player.playing: _wind_player.play()
		var wu := clampf((spd - 8.5) / 18.0, 0.0, 1.0)
		_wind_player.volume_db = lerpf(-30.0, -11.0, wu)
		_wind_player.pitch_scale = lerpf(0.85, 1.35, wu)
	elif _wind_player != null and _wind_player.playing:
		_wind_player.stop()


func step_locomotion(delta: float, input_dir: Vector3, want_run: bool, want_jump: bool, get_ground_y: Callable, resolve_xz: Callable, get_surface: Callable) -> void:
	if _in_gondola or is_snowboarding: return
	if _crouch_t > 0.0: _crouch_t = maxf(0.0, _crouch_t - delta)
	var eat_t := 0.0
	if _holding_name != "" and _manual_eat_t >= 0.0:
		_manual_eat_t += delta
		var p := clampf(_manual_eat_t / EAT_DURATION, 0.0, 1.0)
		if p < 0.36: eat_t = sin((p / 0.36) * PI * 0.5)
		elif p < 0.72:
			eat_t = 1.0
			if not _eat_consumed and p >= 0.46:
				_eat_consumed = true; _bites_left = maxi(0, _bites_left - 1); _update_prop_scale()
				if _sfx_enabled and _eat_player != null:
					_eat_player.stream = _wav_sip; _eat_player.pitch_scale = _rng.randf_range(0.95, 1.08); _eat_player.play()
				item_consumed.emit(_bites_left, MAX_BITES, _bites_left <= 0, _holding_kind)
		else: eat_t = cos(((p - 0.72) / 0.28) * PI * 0.5)
		if p >= 1.0:
			_manual_eat_t = -1.0
			if _bites_left <= 0:
				_holding_name = ""; _holding_kind = ""; _hand_prop_root.visible = false
	_eat_blend = lerpf(_eat_blend, eat_t, clampf(delta * 14.0, 0.0, 1.0))

	if is_sitting or is_soaking or is_sleeping:
		_sit_blend = lerpf(_sit_blend, 1.0, clampf(delta * 10.0, 0.0, 1.0))
		_walk_w = 0.0; _run_w = 0.0; vel = Vector3.ZERO; position = _seat_pos
		var sr := rigs[active_id] as Node3D
		if is_sleeping:
			# Tilt slightly upward (-0.46*PI) so head rests naturally on pillow while feet stay tucked cleanly under duvet!
			sr.rotation = Vector3(-PI * 0.46, _seat_yaw, 0.0)
			sr.position = Vector3(0.0, 0.0, 0.0)
			_apply_sleeping_pose(active_id, delta)
		else:
			sr.rotation = Vector3(0.0, _seat_yaw, 0.0)
			# Exact glute/thigh clearance: soaking sinks naturally into onsen (-0.82); chairs/stools/benches sit flush on top (-0.705)!
			var y_off := (_seat_height - 0.82) if is_soaking else (_seat_height - 0.705)
			sr.position = Vector3(0.0, y_off * _sit_blend, 0.0)
			_apply_seated_pose(active_id, delta, _eat_blend, is_soaking)
			_update_prop_in_hand(active_id, sr, true, _eat_blend)
			if is_soaking: _update_head_accessories(active_id)
		if _contact_shadow != null: _contact_shadow.visible = false
		return

	if _contact_shadow != null and not _first_person: _contact_shadow.visible = true
	var moving := input_dir.length_squared() > 0.002 and _crouch_t <= 0.05
	var run_a := want_run or _is_running_latch
	var tv := (input_dir.normalized() * (RUN_SPEED if run_a else WALK_SPEED)) if moving else Vector3.ZERO
	vel.x = move_toward(vel.x, tv.x, (14.5 if run_a else 11.5) * delta if moving else 14.0 * delta)
	vel.z = move_toward(vel.z, tv.z, (14.5 if run_a else 11.5) * delta if moving else 14.0 * delta)
	var spd := Vector2(vel.x, vel.z).length()
	var prev_yaw := facing_yaw
	if spd > 0.14: facing_yaw = lerp_angle(facing_yaw, atan2(vel.x, vel.z), clampf(delta * (7.2 if run_a else 9.6), 0.0, 1.0))
	_turn_bank = lerpf(_turn_bank, clampf((wrapf(facing_yaw - prev_yaw, -PI, PI) / maxf(delta, 0.001)) * 0.030 * (spd / RUN_SPEED), -0.14, 0.14), clampf(delta * 8.0, 0.0, 1.0))

	world_pos.x += vel.x * delta; world_pos.z += vel.z * delta
	world_pos = resolve_xz.call(world_pos, BODY_RADIUS)
	_surface_kind = String(get_surface.call(world_pos))
	var gy := float(get_ground_y.call(world_pos))
	if want_jump and grounded: vy = JUMP_VEL; grounded = false; _emit_step(0.60, true)
	if not grounded:
		vy -= GRAVITY * delta; world_pos.y += vy * delta
		if world_pos.y <= gy:
			world_pos.y = gy
			if vy < -1.8: _land_dip = clampf(absf(vy) * 0.042, 0.05, 0.16); _emit_step(0.88, false)
			vy = 0.0; grounded = true
	else:
		world_pos.y = lerpf(world_pos.y, gy, clampf(delta * 18.0, 0.0, 1.0))
		if absf(world_pos.y - gy) < 0.005: world_pos.y = gy
	_land_dip = maxf(0.0, _land_dip - delta * 0.72)

	var tw := clampf(spd / WALK_SPEED, 0.0, 1.0); var tr := clampf((spd - WALK_SPEED) / (RUN_SPEED - WALK_SPEED), 0.0, 1.0)
	_walk_w = lerpf(_walk_w, tw * (1.0 - tr), clampf(delta * 11.0, 0.0, 1.0))
	_run_w = lerpf(_run_w, tr, clampf(delta * 10.0, 0.0, 1.0))
	if grounded and spd > 0.06:
		var pu := fposmod(_stride_phase / TAU, 1.0); _stride_phase += spd * delta * lerpf(TAU / 1.56, TAU / 2.30, _run_w); var cu := fposmod(_stride_phase / TAU, 1.0)
		if (pu > 0.75 and cu < 0.25) or (pu < 0.5 and cu >= 0.5): _emit_step(lerpf(0.36, 0.80, _run_w), false)
	elif not grounded: _stride_phase += delta * 2.2

	position = world_pos
	var rig := rigs[active_id] as Node3D; rig.rotation = Vector3(0.0, facing_yaw, -_turn_bank)
	var ap: AnimationPlayer = anims.get(active_id); if ap != null and ap.is_playing(): ap.stop()
	var cr := clampf(_crouch_t / 0.28, 0.0, 1.0) if _crouch_t > 0.0 else 0.0
	_apply_locomotion_pose(active_id, delta, _walk_w, _run_w, _turn_bank, _land_dip + cr * 0.34)
	rig.position.y = (_compute_com_y_offset(_stride_phase, _walk_w, _run_w) if grounded else 0.0) - _land_dip * 0.42 - cr * 0.24
	_update_prop_in_hand(active_id, rig, false, _eat_blend)
	if _contact_shadow != null:
		var sc := lerpf(1.0, 0.65, clampf(maxf(0.0, world_pos.y - gy) / 1.4, 0.0, 1.0))
		_contact_shadow.position.y = gy - world_pos.y + 0.015; _contact_shadow.scale = Vector3(sc, sc, sc)


func _update_head_accessories(char_id: String) -> void:
	var sk: Skeleton3D = skels.get(char_id); var bm: Dictionary = bone_maps.get(char_id, {})
	if sk == null or not bm.has("Head"): return
	var hx := sk.global_transform * sk.get_bone_global_pose(bm["Head"])
	if _towel_root != null:
		_towel_root.global_position = hx.origin + Vector3(0.0, 0.225, 0.0)
		_towel_root.rotation = Vector3(0.0, _seat_yaw, 0.0)
	if _blush_root != null:
		_blush_root.global_position = hx.origin + Vector3(0.0, 0.095, 0.0)
		_blush_root.rotation = Vector3(0.0, _seat_yaw, 0.0)


func _update_prop_in_hand(char_id: String, rig: Node3D, seated: bool, eat_t := 0.0) -> void:
	if _hand_prop_root == null or _holding_name == "" or _first_person or _in_gondola: return
	var sk: Skeleton3D = skels.get(char_id); var bm: Dictionary = bone_maps.get(char_id, {})
	if sk == null or not bm.has("RightHand"): return
	var bx := sk.global_transform * sk.get_bone_global_pose(bm["RightHand"])
	_hand_prop_root.global_position = bx.origin + Vector3(0.0, 0.022 if seated else 0.012, 0.0)
	_hand_prop_root.rotation = Vector3(-0.34 * eat_t if not is_roasting else 0.14, rig.rotation.y, 0.0)


func _sample_deg(tbl: Array, u: float) -> float:
	var n := tbl.size(); var x := fposmod(u, 1.0) * float(n); var i1 := int(floorf(x)) % n; var t := x - floorf(x)
	var p0 := float(tbl[(i1 - 1 + n) % n]); var p1 := float(tbl[i1]); var p2 := float(tbl[(i1 + 1) % n]); var p3 := float(tbl[(i1 + 2) % n])
	return deg_to_rad(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))


func _compute_com_y_offset(phase: float, ww: float, rw: float) -> float:
	var ul := fposmod(phase / TAU, 1.0); var ur := fposmod(ul + 0.5, 1.0); var mt := clampf(ww + rw, 0.0, 1.0)
	if mt < 0.001: return 0.0
	var nw := ww / mt; var nr := rw / mt
	var lh := _sample_deg(WALK_HIP_DEG, ul) * nw + _sample_deg(RUN_HIP_DEG, ul) * nr; var lk := _sample_deg(WALK_KNEE_DEG, ul) * nw + _sample_deg(RUN_KNEE_DEG, ul) * nr
	var rh := _sample_deg(WALK_HIP_DEG, ur) * nw + _sample_deg(RUN_HIP_DEG, ur) * nr; var rk := _sample_deg(WALK_KNEE_DEG, ur) * nw + _sample_deg(RUN_KNEE_DEG, ur) * nr
	return clampf((maxf(0.40 * cos(-lh) + 0.40 * cos(-lh + lk), 0.40 * cos(-rh) + 0.40 * cos(-rh + rk)) - 0.80) * mt, -0.10, 0.01) + maxf(0.0, sin((ul - 0.28) * TAU * 2.0)) * 0.068 * rw


func _apply_wipeout_pose(char_id: String, delta: float, fall_w: float) -> void:
	var sk: Skeleton3D = skels.get(char_id); if sk == null: return
	var bm: Dictionary = bone_maps.get(char_id, {}); var bl := clampf(delta * 16.0, 0.0, 1.0)
	_set_bone(sk, bm, "Hips", Vector3(0.32 * fall_w, 0.0, 0.14 * fall_w), bl)
	_set_bone(sk, bm, "Spine", Vector3(0.45 * fall_w, 0.15 * fall_w, -0.18 * fall_w), bl)
	_set_bone(sk, bm, "Chest", Vector3(0.28 * fall_w, 0.12 * fall_w, 0.0), bl)
	_set_bone(sk, bm, "Neck", Vector3(0.24 * fall_w, 0.10 * fall_w, 0.0), bl)
	_set_bone(sk, bm, "Head", Vector3(0.22 * fall_w, 0.14 * fall_w, 0.0), bl)
	_set_bone(sk, bm, "LeftUpperLeg", Vector3(-0.46 * fall_w, 0.10, 0.25), bl)
	_set_bone(sk, bm, "LeftLowerLeg", Vector3(0.84 * fall_w, 0.0, -0.14), bl)
	_set_bone(sk, bm, "LeftFoot", Vector3(-0.24, 0.0, -0.10), bl)
	_set_bone(sk, bm, "RightUpperLeg", Vector3(-0.42 * fall_w, -0.10, -0.25), bl)
	_set_bone(sk, bm, "RightLowerLeg", Vector3(0.76 * fall_w, 0.0, 0.14), bl)
	_set_bone(sk, bm, "RightFoot", Vector3(-0.24, 0.0, 0.10), bl)
	_set_bone(sk, bm, "LeftUpperArm", Vector3(-0.85 * fall_w, 0.25, 0.95 * fall_w), bl)
	_set_bone(sk, bm, "LeftLowerArm", Vector3(-0.55 * fall_w, 0.0, 0.25), bl)
	_set_bone(sk, bm, "RightUpperArm", Vector3(-1.05 * fall_w, -0.25, -0.78 * fall_w), bl)
	_set_bone(sk, bm, "RightLowerArm", Vector3(-0.68 * fall_w, 0.0, -0.25), bl)


func _apply_snowboard_pose(char_id: String, delta: float, carve: float, grab: float, air: bool, grind := false, grab_style := 0, flip_tuck := 0.0) -> void:
	var sk: Skeleton3D = skels.get(char_id); if sk == null: return
	var bm: Dictionary = bone_maps.get(char_id, {}); var bl := clampf(delta * 14.0, 0.0, 1.0)
	var crouch := 0.18 if grind else ((0.12 + flip_tuck * 0.26) if air else 0.0)
	var style_twist := 0.26 if (grab > 0.1 and grab_style == 1) else (-0.22 if (grab > 0.1 and grab_style == 2) else 0.0)
	# Pelvis stays squarely aligned over board centerline (Hips.y = 0) so BOTH boots sit symmetrically inside the bindings!
	# Upper spine, chest, neck & head twist cleanly +Y to look straight DOWNHILL (+Z) over leading left shoulder!
	_set_bone(sk, bm, "Hips", Vector3(0.08 + crouch * 0.55 + grab * 0.42, 0.0 + style_twist * grab, -carve * 0.06), bl)
	_set_bone(sk, bm, "Spine", Vector3(0.12 + crouch * 0.50 + grab * 0.46, 0.28 + style_twist * 0.5 * grab, -carve * 0.10), bl)
	_set_bone(sk, bm, "Chest", Vector3(0.08 + flip_tuck * 0.18 + grab * 0.26, 0.28, -carve * 0.06), bl)
	_set_bone(sk, bm, "Neck", Vector3(-0.08 - grab * 0.24, 0.40, 0.0), bl)
	_set_bone(sk, bm, "Head", Vector3(-0.06 - grab * 0.22, 0.46, 0.0), bl)
	# Athletic wide duck-stance legs: deep compact grab tuck pulls board right up to rider's hand!
	_set_bone(sk, bm, "LeftUpperLeg", Vector3(-0.34 - crouch * 1.15 - grab * 0.72, 0.10, 0.25), bl)
	_set_bone(sk, bm, "LeftLowerLeg", Vector3(0.62 + crouch * 1.35 + grab * 1.18, 0.0, -0.14), bl)
	_set_bone(sk, bm, "LeftFoot", Vector3(-0.24, 0.0, -0.10), bl)
	_set_bone(sk, bm, "RightUpperLeg", Vector3(-0.34 - crouch * 1.15 - grab * 0.68, -0.10, -0.25), bl)
	_set_bone(sk, bm, "RightLowerLeg", Vector3(0.62 + crouch * 1.35 + grab * 1.12, 0.0, 0.14), bl)
	_set_bone(sk, bm, "RightFoot", Vector3(-0.24, 0.0, 0.10), bl)
	# Relaxed athletic snowboard balance arms (+Z lifts Left arm out over nose, -Z lifts Right arm out over tail)!
	var arm_l := 0.86 if grind else (0.48 + (0.28 if air else 0.0) + carve * 0.14)
	var arm_r := -0.86 if grind else (-0.52 - (0.28 if air else 0.0) + carve * 0.14)
	if grab_style == 1 and grab > 0.1:
		# Method grab: leading left hand reaches cleanly down to board edge, trailing right hand raised stylishly!
		_set_bone(sk, bm, "LeftUpperArm", Vector3(lerpf(-0.22, -1.42, grab), -0.18 * grab, lerpf(arm_l, -0.22, grab)), bl)
		_set_bone(sk, bm, "LeftLowerArm", Vector3(lerpf(-0.48, -0.32, grab), 0.0, -0.10), bl)
		_set_bone(sk, bm, "RightUpperArm", Vector3(-0.32 * grab, -0.14, lerpf(arm_r, -1.16, grab)), bl)
		_set_bone(sk, bm, "RightLowerArm", Vector3(-0.36, 0.0, -0.16), bl)
	else:
		# Indy / Tail grab: trailing right hand reaches cleanly down to board edge, leading left arm balances!
		_set_bone(sk, bm, "LeftUpperArm", Vector3(-0.22, 0.14, lerpf(arm_l, 1.08, grab)), bl)
		_set_bone(sk, bm, "LeftLowerArm", Vector3(-0.48, 0.0, 0.16), bl)
		_set_bone(sk, bm, "RightUpperArm", Vector3(lerpf(-0.18, -1.42, grab), 0.18 * grab, lerpf(arm_r, 0.22, grab)), bl)
		_set_bone(sk, bm, "RightLowerArm", Vector3(lerpf(-0.52, -0.32, grab), 0.0, 0.10), bl)


func _apply_locomotion_pose(char_id: String, delta: float, ww: float, rw: float, bank: float, dip: float) -> void:
	var sk: Skeleton3D = skels.get(char_id); if sk == null: return
	var bm: Dictionary = bone_maps.get(char_id, {}); var bl := clampf(delta * 16.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001; var br := sin(t * 2.05); var iw := maxf(0.0, 1.0 - ww - rw); var isw := sin(t * 0.72) * iw
	var air := 0.0 if grounded else 1.0; var eat := _eat_blend; var mt := clampf(ww + rw, 0.0, 1.0)
	var nw := ww / maxf(mt, 0.0001); var nr := rw / maxf(mt, 0.0001); var ul := fposmod(_stride_phase / TAU, 1.0); var ur := fposmod(ul + 0.5, 1.0)
	var lh := (_sample_deg(WALK_HIP_DEG, ul) * nw + _sample_deg(RUN_HIP_DEG, ul) * nr) * mt; var rh := (_sample_deg(WALK_HIP_DEG, ur) * nw + _sample_deg(RUN_HIP_DEG, ur) * nr) * mt
	var lk := (_sample_deg(WALK_KNEE_DEG, ul) * nw + _sample_deg(RUN_KNEE_DEG, ul) * nr) * mt; var rk := (_sample_deg(WALK_KNEE_DEG, ur) * nw + _sample_deg(RUN_KNEE_DEG, ur) * nr) * mt
	var la := (_sample_deg(WALK_ANKLE_DEG, ul) * nw + _sample_deg(RUN_ANKLE_DEG, ul) * nr) * mt; var ra := (_sample_deg(WALK_ANKLE_DEG, ur) * nw + _sample_deg(RUN_ANKLE_DEG, ur) * nr) * mt
	var lad := (_sample_deg(WALK_ARM_DEG, ul - 0.03) * nw + _sample_deg(RUN_ARM_DEG, ul - 0.03) * nr) * mt; var rad := (_sample_deg(WALK_ARM_DEG, ur - 0.03) * nw + _sample_deg(RUN_ARM_DEG, ur - 0.03) * nr) * mt
	var led := (_sample_deg(WALK_ELBOW_DEG, ul - 0.05) * nw + _sample_deg(RUN_ELBOW_DEG, ul - 0.05) * nr) * mt; var red := (_sample_deg(WALK_ELBOW_DEG, ur - 0.05) * nw + _sample_deg(RUN_ELBOW_DEG, ur - 0.05) * nr) * mt
	var hr := 1.0 if _holding_name != "" else 0.0
	var c_ph := cos(ul * TAU); var s_ph := sin(ul * TAU); var hy := -c_ph * (0.075 * ww + 0.14 * rw); var hrl := s_ph * (0.038 * ww + 0.048 * rw) + isw * 0.020; var lean := 0.04 * ww + 0.16 * rw + dip * 0.65
	_set_bone(sk, bm, "LeftShoulder", Vector3(0, c_ph * (0.032 * ww + 0.065 * rw), -0.02), bl)
	_set_bone(sk, bm, "RightShoulder", Vector3(-0.10 * eat, lerpf(-c_ph * (0.032 * ww + 0.065 * rw), -0.15, eat), lerpf(0.02, 0.04, eat)), bl)
	_set_bone(sk, bm, "LeftUpperArm", Vector3(-lad - 0.25 * air, -(0.06 * ww + 0.14 * rw) * clampf(lad / 0.85, 0, 1), -0.14 - br * 0.008 - 0.14 * ww - 0.22 * rw + 0.04 * air), bl)
	var ru_x := lerpf(lerpf(-rad - 0.25 * air, -0.78 if is_roasting else -0.60, hr * (1.0 - rw * 0.35)), -1.05, eat)
	_set_bone(sk, bm, "RightUpperArm", Vector3(ru_x, lerpf((0.06 * ww + 0.14 * rw) * clampf(rad / 0.85, 0, 1), 0.78, eat), lerpf(lerpf(0.14 + br * 0.008 + 0.14 * ww + 0.22 * rw - 0.04 * air, 0.34, hr * (1.0 - rw * 0.35)), 0.56, eat)), bl)
	_set_bone(sk, bm, "LeftLowerArm", Vector3(-0.10 * iw - led, 0, -0.06 - 0.28 * ww - 0.40 * rw), bl)
	_set_bone(sk, bm, "RightLowerArm", Vector3(lerpf(lerpf(-0.10 * iw - red, -0.82 if is_roasting else -1.28, hr * (1.0 - rw * 0.35)), -1.94, eat), 0, lerpf(lerpf(0.06 + 0.28 * ww + 0.40 * rw, 0.44, hr * (1.0 - rw * 0.35)), 0.52, eat)), bl)
	_set_bone(sk, bm, "LeftHand", Vector3(0.10 * sin((ul - 0.12) * TAU) * mt - 0.14 * rw, 0, -0.03), bl)
	_set_bone(sk, bm, "RightHand", Vector3(0.10 * sin((ur - 0.12) * TAU) * mt - 0.14 * rw, 0, 0.03), bl)
	_set_bone(sk, bm, "Hips", Vector3(lean * 0.18, hy, hrl), bl)
	_set_bone(sk, bm, "Spine", Vector3(br * 0.012 + lean * 0.48 - 0.02 * eat, -hy * 0.85, -hrl * 0.5 + bank * 0.38), bl)
	_set_bone(sk, bm, "Chest", Vector3(br * 0.014 + lean * 0.34 - 0.02 * eat, -hy * 0.72, -hrl * 0.3), bl)
	_set_bone(sk, bm, "Neck", Vector3(-lean * 0.52 - br * 0.008 - 0.06 * eat, hy * 0.4, 0), bl)
	_set_bone(sk, bm, "Head", Vector3(-lean * 0.44 - br * 0.008 - 0.08 * eat, hy * 0.25 + isw * 0.035, 0), bl)
	_set_bone(sk, bm, "LeftUpperLeg", Vector3(-lh - 0.32 * air, 0, 0.02 * isw), bl)
	_set_bone(sk, bm, "LeftLowerLeg", Vector3(lk + dip * 1.1 + 0.42 * air, 0, 0), bl)
	_set_bone(sk, bm, "LeftFoot", Vector3(la, 0, 0), bl)
	_set_bone(sk, bm, "RightUpperLeg", Vector3(-rh - 0.14 * air, 0, -0.02 * isw), bl)
	_set_bone(sk, bm, "RightLowerLeg", Vector3(rk + dip * 1.1 + 0.24 * air, 0, 0), bl)
	_set_bone(sk, bm, "RightFoot", Vector3(ra, 0, 0), bl)


func _apply_seated_pose(char_id: String, delta: float, eat: float, soaking := false) -> void:
	var sk: Skeleton3D = skels.get(char_id); if sk == null: return
	var bm: Dictionary = bone_maps.get(char_id, {}); var bl := clampf(delta * 10.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001; var br := sin(t * 1.7); var hi := (_holding_name != "")
	if soaking:
		# Relaxed spa-recline hot spring soak: leaning comfortably back, arms resting open, knees relaxed apart!
		_set_bone(sk, bm, "Hips", Vector3(-0.28, 0.0, 0.0), bl)
		_set_bone(sk, bm, "Spine", Vector3(-0.18 + br * 0.015, sin(t * 0.35) * 0.03, 0.0), bl)
		_set_bone(sk, bm, "Chest", Vector3(-0.14 + br * 0.015, 0.0, 0.0), bl)
		_set_bone(sk, bm, "Neck", Vector3(0.16 - 0.06 * eat, sin(t * 0.42) * 0.08, 0.0), bl)
		_set_bone(sk, bm, "Head", Vector3(0.10 - 0.08 * eat, sin(t * 0.42) * 0.10, sin(t * 0.28) * 0.05), bl)
		_set_bone(sk, bm, "LeftUpperLeg", Vector3(-1.12, 0.32, -0.18), bl)
		_set_bone(sk, bm, "LeftLowerLeg", Vector3(0.76, 0.0, 0.0), bl)
		_set_bone(sk, bm, "LeftFoot", Vector3(0.24, 0.0, 0.0), bl)
		_set_bone(sk, bm, "RightUpperLeg", Vector3(-1.06, -0.30, 0.18), bl)
		_set_bone(sk, bm, "RightLowerLeg", Vector3(0.84, 0.0, 0.0), bl)
		_set_bone(sk, bm, "RightFoot", Vector3(0.24, 0.0, 0.0), bl)
		_set_bone(sk, bm, "LeftUpperArm", Vector3(-0.18, -0.36, -0.92), bl)
		_set_bone(sk, bm, "LeftLowerArm", Vector3(-0.46, 0.0, -0.22), bl)
		if hi:
			_set_bone(sk, bm, "RightUpperArm", Vector3(lerpf(-0.52, -1.05, eat), lerpf(0.22, 0.78, eat), lerpf(0.42, 0.56, eat)), bl)
			_set_bone(sk, bm, "RightLowerArm", Vector3(lerpf(-1.08, -1.94, eat), 0.0, lerpf(0.32, 0.52, eat)), bl)
		else:
			_set_bone(sk, bm, "RightUpperArm", Vector3(-0.18, 0.36, 0.92), bl)
			_set_bone(sk, bm, "RightLowerArm", Vector3(-0.46, 0.0, 0.22), bl)
		return
	_set_bone(sk, bm, "Hips", Vector3(0.0, 0, 0), bl)
	_set_bone(sk, bm, "Spine", Vector3(-0.05 + br * 0.012, 0, 0), bl)
	_set_bone(sk, bm, "Chest", Vector3(-0.03 + br * 0.012, 0, 0), bl)
	_set_bone(sk, bm, "Neck", Vector3(0.04 - 0.06 * eat, sin(t * 0.45) * 0.05, 0), bl)
	_set_bone(sk, bm, "Head", Vector3(0.04 - 0.08 * eat, sin(t * 0.45) * 0.07, 0), bl)
	_set_bone(sk, bm, "LeftUpperLeg", Vector3(-1.58, 0.06, -0.04), bl); _set_bone(sk, bm, "LeftLowerLeg", Vector3(1.52, 0, 0), bl); _set_bone(sk, bm, "LeftFoot", Vector3(0.04, 0, 0), bl)
	_set_bone(sk, bm, "RightUpperLeg", Vector3(-1.58, -0.06, 0.04), bl); _set_bone(sk, bm, "RightLowerLeg", Vector3(1.52, 0, 0), bl); _set_bone(sk, bm, "RightFoot", Vector3(0.04, 0, 0), bl)
	_set_bone(sk, bm, "LeftUpperArm", Vector3(-0.42, -0.18, -0.34), bl); _set_bone(sk, bm, "LeftLowerArm", Vector3(-0.76, 0, -0.38), bl)
	if hi:
		_set_bone(sk, bm, "RightUpperArm", Vector3(lerpf(-0.78 if is_roasting else -0.56, -1.05, eat), lerpf(0.16, 0.78, eat), lerpf(0.32, 0.56, eat)), bl)
		_set_bone(sk, bm, "RightLowerArm", Vector3(lerpf(-0.74 if is_roasting else -1.02, -1.94, eat), 0, lerpf(0.36, 0.52, eat)), bl)
	else:
		_set_bone(sk, bm, "RightUpperArm", Vector3(-0.42, 0.18, 0.34), bl); _set_bone(sk, bm, "RightLowerArm", Vector3(-0.76, 0, 0.38), bl)


func _apply_sleeping_pose(char_id: String, delta: float) -> void:
	var sk: Skeleton3D = skels.get(char_id); if sk == null: return
	var bm: Dictionary = bone_maps.get(char_id, {}); var bl := clampf(delta * 8.0, 0.0, 1.0)
	var br := sin(Time.get_ticks_msec() * 0.0014)
	_set_bone(sk, bm, "Hips", Vector3(0, 0, 0), bl)
	_set_bone(sk, bm, "Spine", Vector3(br * 0.014, 0, 0), bl)
	_set_bone(sk, bm, "Chest", Vector3(br * 0.018, 0, 0), bl)
	_set_bone(sk, bm, "Head", Vector3(0.14, 0.22, 0.08), bl)
	_set_bone(sk, bm, "LeftUpperArm", Vector3(-0.18, 0, -0.16), bl)
	_set_bone(sk, bm, "RightUpperArm", Vector3(-0.22, 0, 0.20), bl)
	_set_bone(sk, bm, "LeftLowerArm", Vector3(-0.42, 0, 0), bl)
	_set_bone(sk, bm, "RightLowerArm", Vector3(-0.34, 0, 0), bl)
	_set_bone(sk, bm, "LeftUpperLeg", Vector3(-0.02, 0, -0.05), bl)
	_set_bone(sk, bm, "RightUpperLeg", Vector3(-0.02, 0, 0.05), bl)
	_set_bone(sk, bm, "LeftLowerLeg", Vector3(0.06, 0, 0), bl)
	_set_bone(sk, bm, "RightLowerLeg", Vector3(0.06, 0, 0), bl)
	# Point toes flat/down under blanket so shoes NEVER poke through the duvet!
	_set_bone(sk, bm, "LeftFoot", Vector3(0.88, 0, 0), bl)
	_set_bone(sk, bm, "RightFoot", Vector3(0.88, 0, 0), bl)


func _init_audio() -> void:
	_step_player = AudioStreamPlayer.new(); _step_player.volume_db = -7.0; add_child(_step_player)
	_wav_snow = _bake_snow_wav()
	_wav_wood = _bake_step_wav(148.0, 0.44, 54.0)
	_wav_stone = _bake_step_wav(250.0, 0.40, 52.0)
	_wav_ice = _bake_step_wav(680.0, 0.55, 42.0)
	_eat_player = AudioStreamPlayer.new(); _eat_player.volume_db = -7.0; add_child(_eat_player)
	_wav_sip = _bake_sip_wav()
	_carve_player = AudioStreamPlayer.new(); _carve_player.volume_db = -14.0; add_child(_carve_player)
	_wav_carve = _bake_carve_loop(0.38, 0.48, 6612)
	_wav_powder = _bake_carve_loop(0.18, 0.54, 7731)
	_wav_ice_carve = _bake_carve_loop(0.62, 0.44, 8821)
	_carve_player.stream = _wav_carve
	_grind_player = AudioStreamPlayer.new(); _grind_player.volume_db = -12.0; add_child(_grind_player)
	_wav_grind = _bake_grind_loop()
	_grind_player.stream = _wav_grind
	_wind_player = AudioStreamPlayer.new(); _wind_player.volume_db = -26.0; add_child(_wind_player)
	_wav_wind = _bake_wind_loop()
	_wind_player.stream = _wav_wind


func _bake_snow_wav() -> AudioStreamWAV:
	# Crisp high-mid granular snow crunch!
	var sr := 22050; var cnt := int(sr * 0.20); var data := PackedByteArray(); data.resize(cnt * 2)
	var lp := 0.0; var hp := 0.0; var prev := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 4471
	for i in range(cnt):
		var t := float(i) / float(sr); var u := t / 0.20
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.42); hp = lp - prev; prev = lp
		var env := sin(minf(u / 0.25, 1.0) * PI * 0.5) * exp(-u * 3.8)
		var crunch := (hp * 1.15 + lp * 0.38) * (0.65 + 0.35 * sin(t * 95.0)) * env * 0.72
		var iv := int(clampf(crunch, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = data; return w


func _bake_carve_loop(lp_k := 0.38, amp := 0.48, seed_v := 6612) -> AudioStreamWAV:
	var sr := 22050; var cnt := int(sr * 1.2); var data := PackedByteArray(); data.resize(cnt * 2)
	var lp := 0.0; var prev := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = seed_v
	for i in range(cnt):
		var t := float(i) / float(sr)
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, lp_k); var bp := lp - prev; prev = lp
		var edge := 0.75 + 0.25 * sin(t * TAU * 2.5)
		var iv := int(clampf(bp * edge * amp, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = cnt; w.data = data; return w


func _bake_grind_loop() -> AudioStreamWAV:
	# Crisp metallic rail grind hiss + resonant steel shimmer!
	var sr := 22050; var cnt := int(sr * 0.9); var data := PackedByteArray(); data.resize(cnt * 2)
	var lp := 0.0; var prev := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 5150
	for i in range(cnt):
		var t := float(i) / float(sr)
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.65); var hp := lp - prev; prev = lp
		var ring := sin(t * TAU * 920.0) * 0.14 + sin(t * TAU * 1480.0) * 0.10 + sin(t * TAU * 2340.0) * 0.06
		var v := (hp * 0.42 + ring) * (0.82 + 0.18 * sin(t * TAU * 6.0))
		var iv := int(clampf(v, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = cnt; w.data = data; return w


func _bake_wind_loop() -> AudioStreamWAV:
	# Smooth alpine high-speed wind rush!
	var sr := 22050; var cnt := int(sr * 1.6); var data := PackedByteArray(); data.resize(cnt * 2)
	var lp := 0.0; var lp2 := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 3141
	for i in range(cnt):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.12)
		lp2 = lerpf(lp2, lp, 0.20)
		var swell := 0.72 + 0.28 * sin(t * TAU * 0.625)
		var iv := int(clampf(lp2 * swell * 0.75, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = cnt; w.data = data; return w


func _bake_step_wav(f: float, nm: float, dec: float) -> AudioStreamWAV:
	var sr := 22050; var cnt := int(sr * 0.16); var data := PackedByteArray(); data.resize(cnt * 2)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = int(f * 13.0)
	for i in range(cnt):
		var t := float(i) / float(sr); lp = lerpf(lp, rng.randf_range(-1, 1), 0.22 if f < 130.0 else 0.30)
		var iv := int(clampf((sin(t * TAU * f * exp(-t * 14.0)) * (1.0 - nm * 0.5) + lp * nm) * exp(-t * dec) * 0.55, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = data; return w


func _bake_sip_wav() -> AudioStreamWAV:
	var sr := 22050; var cnt := int(sr * 0.36); var data := PackedByteArray(); data.resize(cnt * 2)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 9191
	for i in range(cnt):
		var t := float(i) / float(sr); lp = lerpf(lp, rng.randf_range(-1, 1), 0.24)
		var iv := int(clampf(lp * sin(minf(t / 0.30, 1.0) * PI) * 0.38, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = data; return w


func _emit_step(strength: float, is_jump: bool) -> void:
	if not _sfx_enabled or _step_player == null: return
	_step_player.stream = _wav_wood if _surface_kind == "wood" else (_wav_stone if _surface_kind == "stone" else (_wav_ice if _surface_kind == "ice" else _wav_snow))
	_step_player.pitch_scale = _rng.randf_range(0.90, 1.14) * (1.15 if is_jump else 1.0)
	_step_player.volume_db = lerpf(-15.0, -5.5, clampf(strength, 0.0, 1.0))
	_step_player.play()
