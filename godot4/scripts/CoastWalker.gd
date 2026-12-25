class_name CoastWalker
extends Node3D

# Standalone tropical island walker controller (pure PBR, zero combat).
# Reuses exact biomechanical 10-point Catmull-Rom gait, empty-handed lap seated pose,
# FK lip-aligned eat/sip (F), and adds beach treats: "cone", "coconut", "cup", "bowl".
# Supports smooth boarding onto sailboat deck via set_aboard(true/false).

signal char_changed(char_id: String)
signal item_consumed(bites_left: int, max_bites: int, finished: bool, kind: String)

const CHAR_ORDER := ["luna", "skyler", "velvet"]
const CHAR_SPECS := {
	"luna":   {"name": "Luna 露娜",     "glb": "res://assets/models/chars/luna.glb",   "height": 1.67},
	"skyler": {"name": "Skyler 斯凯勒", "glb": "res://assets/models/chars/skyler.glb", "height": 1.71},
	"velvet": {"name": "Velvet 薇薇特", "glb": "res://assets/models/chars/velvet.glb", "height": 1.65},
}

const WALK_SPEED := 2.35
const RUN_SPEED := 5.50
const MAX_BITES := 4
const EAT_DURATION := 1.35
const JUMP_VEL := 4.4
const GRAVITY := 13.5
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

var world_pos := Vector3(14.0, 1.5, 4.0)
var vel := Vector3.ZERO
var vy := 0.0
var grounded := true
var facing_yaw := PI * 0.5

var _stride_phase := 0.0
var _walk_w := 0.0
var _run_w := 0.0
var _turn_bank := 0.0
var _land_dip := 0.0
var _is_running_latch := false
var _first_person := false
var _aboard := false
var _helm_mode := false
var _surface_kind := "sand" # "sand", "wood", "stone"
var _sfx_enabled := true

var is_sitting := false
var _seat_pos := Vector3.ZERO
var _seat_yaw := 0.0
var _seat_height := 0.42
var _sit_blend := 0.0

var _manual_eat_t := -1.0
var _eat_consumed := false
var _bites_left := 0
var _eat_blend := 0.0
var _holding_name := ""
var _holding_kind := ""
var _hand_prop_root: Node3D
var _prop_main: MeshInstance3D

var _contact_shadow: MeshInstance3D
var _step_player: AudioStreamPlayer
var _eat_player: AudioStreamPlayer
var _wav_sand: AudioStreamWAV
var _wav_wood: AudioStreamWAV
var _wav_stone: AudioStreamWAV
var _wav_sip: AudioStreamWAV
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
	grad.colors = PackedColorArray([Color(0.06, 0.08, 0.10, 0.42), Color(0.06, 0.08, 0.10, 0.0)])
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

	_hand_prop_root = Node3D.new(); _hand_prop_root.visible = false; add_child(_hand_prop_root)
	_init_audio()
	position = world_pos


func _make_mat(col: Color, rough := 0.48, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(col.r, col.g, col.b, alpha); m.roughness = rough
	if alpha < 0.99: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0: m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = emit_e
	return m


func _add_pm(mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
	mi.position = pos; mi.rotation_degrees = rot_deg; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand_prop_root.add_child(mi); return mi


func set_item(item_name: String, kind: String, col: Color, accent := Color(1.0, 0.95, 0.85)) -> void:
	for ch in _hand_prop_root.get_children(): ch.queue_free()
	_prop_main = null
	_holding_name = item_name; _holding_kind = kind
	_bites_left = MAX_BITES if item_name != "" else 0
	_manual_eat_t = -1.0; _eat_consumed = false
	if item_name == "": _hand_prop_root.visible = false; return

	match kind:
		"cone":
			# Sea-salt waffle ice-cream cone!
			var cm := CylinderMesh.new(); cm.top_radius = 0.036; cm.bottom_radius = 0.008; cm.height = 0.11; cm.radial_segments = 12
			_add_pm(cm, _make_mat(Color(0.84, 0.64, 0.36), 0.78), Vector3(0.0, 0.015, 0.0))
			var sm := SphereMesh.new(); sm.radius = 0.044; sm.height = 0.088; sm.radial_segments = 14
			_prop_main = _add_pm(sm, _make_mat(col, 0.34, 0.08), Vector3(0.0, 0.095, 0.0))
		"coconut":
			# Fresh chilled green coconut w/ umbrella straw!
			var sm := SphereMesh.new(); sm.radius = 0.064; sm.height = 0.125; sm.radial_segments = 14
			_add_pm(sm, _make_mat(Color(0.32, 0.56, 0.24), 0.72), Vector3(0.0, 0.035, 0.0))
			var top := CylinderMesh.new(); top.top_radius = 0.038; top.bottom_radius = 0.042; top.height = 0.02; top.radial_segments = 12
			_prop_main = _add_pm(top, _make_mat(Color(0.95, 0.96, 0.92), 0.3), Vector3(0.0, 0.092, 0.0))
			var st := CylinderMesh.new(); st.top_radius = 0.004; st.bottom_radius = 0.004; st.height = 0.14; st.radial_segments = 6
			_add_pm(st, _make_mat(accent, 0.35), Vector3(0.012, 0.135, 0.0), Vector3(0, 0, -14))
		"cup":
			# Sparkling blue ocean soda / mango smoothie w/ straw
			var gm := CylinderMesh.new(); gm.top_radius = 0.042; gm.bottom_radius = 0.032; gm.height = 0.135; gm.radial_segments = 14
			_add_pm(gm, _make_mat(Color(0.92, 0.98, 1.0), 0.14, 0.0, 0.36), Vector3(0.0, 0.032, 0.0))
			var lm := CylinderMesh.new(); lm.top_radius = 0.038; lm.bottom_radius = 0.030; lm.height = 0.105; lm.radial_segments = 14
			_prop_main = _add_pm(lm, _make_mat(col, 0.16, 0.18, 0.88), Vector3(0.0, 0.022, 0.0))
			var st := CylinderMesh.new(); st.top_radius = 0.005; st.bottom_radius = 0.005; st.height = 0.175; st.radial_segments = 6
			_add_pm(st, _make_mat(accent, 0.35), Vector3(0.010, 0.088, 0.005), Vector3(0, 0, -10))
		"bowl":
			var bm := CylinderMesh.new(); bm.top_radius = 0.072; bm.bottom_radius = 0.044; bm.height = 0.068; bm.radial_segments = 14
			_add_pm(bm, _make_mat(Color(0.96, 0.95, 0.90), 0.3), Vector3(0.0, 0.02, 0.0))
			var sm := SphereMesh.new(); sm.radius = 0.062; sm.height = 0.08; sm.radial_segments = 14
			_prop_main = _add_pm(sm, _make_mat(col, 0.36, 0.12), Vector3(0.0, 0.062, 0.0))
	_update_prop_scale()
	_hand_prop_root.visible = (not _first_person) and (not _aboard)


func _update_prop_scale() -> void:
	if _prop_main == null: return
	var f := clampf(float(_bites_left) / float(MAX_BITES), 0.0, 1.0)
	_prop_main.visible = _bites_left > 0
	var s := maxf(0.24, f)
	_prop_main.scale = Vector3(s, s, s) if _holding_kind == "cone" or _holding_kind == "bowl" else Vector3(1.0, s, 1.0)


func trigger_eat() -> bool:
	if _holding_name == "" or _bites_left <= 0 or _manual_eat_t >= 0.0: return false
	_manual_eat_t = 0.0; _eat_consumed = false; return true


func get_bites_left() -> int: return _bites_left
func has_item() -> bool: return _holding_name != ""
func get_item_name() -> String: return _holding_name


func set_aboard(aboard: bool) -> void:
	_aboard = aboard
	if not aboard:
		_helm_mode = false
		rotation = Vector3.ZERO
	var show := (not _first_person) and ((not _aboard) or _helm_mode)
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = show and (id == active_id)
	if _contact_shadow != null: _contact_shadow.visible = (not _first_person) and (not _aboard)
	if _hand_prop_root != null: _hand_prop_root.visible = (_holding_name != "") and (not _first_person) and (not _aboard)


func set_helm_mode(enabled: bool) -> void:
	_helm_mode = enabled
	_aboard = enabled
	if not enabled:
		rotation = Vector3.ZERO
	var show := (not _first_person) and ((not _aboard) or _helm_mode)
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = show and (id == active_id)
	if _contact_shadow != null: _contact_shadow.visible = (not _first_person) and (not _aboard)
	if _hand_prop_root != null: _hand_prop_root.visible = (_holding_name != "") and (not _first_person) and (not _aboard)


func update_helm_pose(deck_xform: Transform3D, steer: float, delta: float) -> void:
	if not _helm_mode: return
	global_transform = deck_xform
	var rig := rigs.get(active_id) as Node3D
	if rig != null:
		rig.position = Vector3.ZERO
		rig.rotation = Vector3(0.0, PI, -steer * 0.08)
	var ap: AnimationPlayer = anims.get(active_id)
	if ap != null and ap.is_playing(): ap.stop()
	var sk: Skeleton3D = skels.get(active_id)
	if sk == null: return
	var bm: Dictionary = bone_maps.get(active_id, {})
	var bl := clampf(delta * 10.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var br := sin(t * 2.0)
	# Braced sport-motorboat helm stance behind steering wheel facing -Z forward
	_set_bone(sk, bm, "Hips", Vector3(0.14, 0.0, steer * 0.08), bl)
	_set_bone(sk, bm, "Spine", Vector3(0.16 + br * 0.010, steer * 0.14, -steer * 0.09), bl)
	_set_bone(sk, bm, "Chest", Vector3(0.12 + br * 0.010, steer * 0.12, -steer * 0.04), bl)
	_set_bone(sk, bm, "Neck", Vector3(-0.14, -steer * 0.09 + sin(t * 0.6) * 0.04, 0.0), bl)
	_set_bone(sk, bm, "Head", Vector3(-0.14, -steer * 0.09 + sin(t * 0.6) * 0.05, 0.0), bl)
	_set_bone(sk, bm, "LeftUpperLeg", Vector3(-0.26, 0.06, -0.09), bl)
	_set_bone(sk, bm, "LeftLowerLeg", Vector3(0.42, 0.0, 0.0), bl)
	_set_bone(sk, bm, "LeftFoot", Vector3(-0.16, 0.0, 0.0), bl)
	_set_bone(sk, bm, "RightUpperLeg", Vector3(-0.26, -0.06, 0.09), bl)
	_set_bone(sk, bm, "RightLowerLeg", Vector3(0.42, 0.0, 0.0), bl)
	_set_bone(sk, bm, "RightFoot", Vector3(-0.16, 0.0, 0.0), bl)
	# Hands gripping the tilted sport steering wheel tightly
	_set_bone(sk, bm, "LeftUpperArm", Vector3(-0.92 + steer * 0.14, -0.14, -0.16), bl)
	_set_bone(sk, bm, "LeftLowerArm", Vector3(-0.52, 0.0, -0.12), bl)
	_set_bone(sk, bm, "RightUpperArm", Vector3(-0.92 - steer * 0.14, 0.14, 0.16), bl)
	_set_bone(sk, bm, "RightLowerArm", Vector3(-0.52, 0.0, 0.12), bl)


func sit_on(seat_pos: Vector3, seat_yaw: float, seat_height: float) -> void:
	is_sitting = true; _seat_pos = seat_pos; _seat_yaw = seat_yaw; _seat_height = seat_height
	world_pos = seat_pos; facing_yaw = seat_yaw; vel = Vector3.ZERO; vy = 0.0; grounded = true


func stand_up(exit_pos: Vector3) -> void:
	if not is_sitting: return
	is_sitting = false; _sit_blend = 0.0
	var rig := rigs[active_id] as Node3D; rig.rotation = Vector3(0.0, facing_yaw, 0.0)
	world_pos = exit_pos; position = world_pos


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
	var show := (not _first_person) and ((not _aboard) or _helm_mode)
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = show and (id == active_id)
	var ap: AnimationPlayer = anims.get(active_id); if ap != null: ap.stop()
	_apply_locomotion_pose(active_id, 1.0, _walk_w, _run_w, _turn_bank, _land_dip)
	char_changed.emit(active_id)


func cycle_character() -> void: set_character(CHAR_ORDER[(CHAR_ORDER.find(active_id) + 1) % CHAR_ORDER.size()])


func set_first_person(enabled: bool) -> void:
	_first_person = enabled
	var show := (not _first_person) and ((not _aboard) or _helm_mode)
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = show and (id == active_id)
	if _contact_shadow != null: _contact_shadow.visible = (not _first_person) and (not _aboard)
	if _hand_prop_root != null: _hand_prop_root.visible = (_holding_name != "") and (not _first_person) and (not _aboard)


func set_sfx_enabled(e: bool) -> void: _sfx_enabled = e
func toggle_run_cruise() -> bool: _is_running_latch = not _is_running_latch; return _is_running_latch
func is_run_cruise() -> bool: return _is_running_latch
func get_stride_bob() -> float: return absf(sin(_stride_phase)) * (0.032 * _walk_w + 0.068 * _run_w)


func place_at(pos: Vector3, yaw: float) -> void:
	world_pos = pos; facing_yaw = yaw; vel = Vector3.ZERO; vy = 0.0; grounded = true; position = world_pos
	var rig: Node3D = rigs.get(active_id)
	if rig != null: rig.rotation = Vector3(0.0, facing_yaw, 0.0); rig.position = Vector3.ZERO


func step_locomotion(delta: float, input_dir: Vector3, want_run: bool, want_jump: bool, get_ground_y: Callable, resolve_xz: Callable, get_surface: Callable) -> void:
	if _aboard: return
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

	if is_sitting:
		_sit_blend = lerpf(_sit_blend, 1.0, clampf(delta * 10.0, 0.0, 1.0))
		_walk_w = 0.0; _run_w = 0.0; vel = Vector3.ZERO; position = _seat_pos
		var sr := rigs[active_id] as Node3D; sr.rotation = Vector3(0.0, _seat_yaw, 0.0); sr.position.y = (_seat_height - 0.82) * _sit_blend
		_apply_seated_pose(active_id, delta, _eat_blend); _update_prop_in_hand(active_id, sr, true, _eat_blend)
		if _contact_shadow != null: _contact_shadow.visible = false
		return

	if _contact_shadow != null and not _first_person: _contact_shadow.visible = true
	var moving := input_dir.length_squared() > 0.002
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
	_apply_locomotion_pose(active_id, delta, _walk_w, _run_w, _turn_bank, _land_dip)
	rig.position.y = (_compute_com_y_offset(_stride_phase, _walk_w, _run_w) if grounded else 0.0) - _land_dip * 0.42
	_update_prop_in_hand(active_id, rig, false, _eat_blend)
	if _contact_shadow != null:
		var sc := lerpf(1.0, 0.65, clampf(maxf(0.0, world_pos.y - gy) / 1.4, 0.0, 1.0))
		_contact_shadow.position.y = gy - world_pos.y + 0.015; _contact_shadow.scale = Vector3(sc, sc, sc)


func _update_prop_in_hand(char_id: String, rig: Node3D, seated: bool, eat_t := 0.0) -> void:
	if _hand_prop_root == null or _holding_name == "" or _first_person or _aboard: return
	var sk: Skeleton3D = skels.get(char_id); var bm: Dictionary = bone_maps.get(char_id, {})
	if sk == null or not bm.has("RightHand"): return
	var bx := sk.global_transform * sk.get_bone_global_pose(bm["RightHand"])
	_hand_prop_root.global_position = bx.origin + Vector3(0.0, 0.022 if seated else 0.012, 0.0)
	_hand_prop_root.rotation = Vector3(-0.38 * eat_t, rig.rotation.y, 0.0)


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
	_set_bone(sk, bm, "RightUpperArm", Vector3(lerpf(lerpf(-rad - 0.25 * air, -0.60, hr * (1.0 - rw * 0.35)), -1.05, eat), lerpf((0.06 * ww + 0.14 * rw) * clampf(rad / 0.85, 0, 1), 0.78, eat), lerpf(lerpf(0.14 + br * 0.008 + 0.14 * ww + 0.22 * rw - 0.04 * air, 0.34, hr * (1.0 - rw * 0.35)), 0.56, eat)), bl)
	_set_bone(sk, bm, "LeftLowerArm", Vector3(-0.10 * iw - led, 0, -0.06 - 0.28 * ww - 0.40 * rw), bl)
	_set_bone(sk, bm, "RightLowerArm", Vector3(lerpf(lerpf(-0.10 * iw - red, -1.28, hr * (1.0 - rw * 0.35)), -1.94, eat), 0, lerpf(lerpf(0.06 + 0.28 * ww + 0.40 * rw, 0.44, hr * (1.0 - rw * 0.35)), 0.52, eat)), bl)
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


func _apply_seated_pose(char_id: String, delta: float, eat: float) -> void:
	var sk: Skeleton3D = skels.get(char_id); if sk == null: return
	var bm: Dictionary = bone_maps.get(char_id, {}); var bl := clampf(delta * 10.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001; var br := sin(t * 1.9); var hi := (_holding_name != "")
	_set_bone(sk, bm, "Hips", Vector3(-0.08, 0, 0), bl)
	_set_bone(sk, bm, "Spine", Vector3(-0.18 + br * 0.012, 0, 0), bl)
	_set_bone(sk, bm, "Chest", Vector3(-0.06 + br * 0.012, 0, 0), bl)
	_set_bone(sk, bm, "Neck", Vector3(0.08 - 0.06 * eat, sin(t * 0.45) * 0.05, 0), bl)
	_set_bone(sk, bm, "Head", Vector3(0.08 - 0.08 * eat, sin(t * 0.45) * 0.07, 0), bl)
	_set_bone(sk, bm, "LeftUpperLeg", Vector3(-1.42, 0.08, -0.05), bl); _set_bone(sk, bm, "LeftLowerLeg", Vector3(1.18, 0, 0), bl); _set_bone(sk, bm, "LeftFoot", Vector3(0.04, 0, 0), bl)
	_set_bone(sk, bm, "RightUpperLeg", Vector3(-1.42, -0.08, 0.05), bl); _set_bone(sk, bm, "RightLowerLeg", Vector3(1.18, 0, 0), bl); _set_bone(sk, bm, "RightFoot", Vector3(0.04, 0, 0), bl)
	_set_bone(sk, bm, "LeftUpperArm", Vector3(-0.42, -0.18, -0.34), bl); _set_bone(sk, bm, "LeftLowerArm", Vector3(-0.76, 0, -0.38), bl)
	if hi:
		_set_bone(sk, bm, "RightUpperArm", Vector3(lerpf(-0.56, -1.05, eat), lerpf(0.16, 0.78, eat), lerpf(0.32, 0.56, eat)), bl)
		_set_bone(sk, bm, "RightLowerArm", Vector3(lerpf(-1.02, -1.94, eat), 0, lerpf(0.36, 0.52, eat)), bl)
	else:
		_set_bone(sk, bm, "RightUpperArm", Vector3(-0.42, 0.18, 0.34), bl); _set_bone(sk, bm, "RightLowerArm", Vector3(-0.76, 0, 0.38), bl)


func _init_audio() -> void:
	_step_player = AudioStreamPlayer.new(); _step_player.volume_db = -7.0; add_child(_step_player)
	_wav_sand = _bake_step_wav(95.0, 0.85, 36.0)
	_wav_wood = _bake_step_wav(148.0, 0.44, 54.0)
	_wav_stone = _bake_step_wav(250.0, 0.40, 52.0)
	_eat_player = AudioStreamPlayer.new(); _eat_player.volume_db = -7.0; add_child(_eat_player)
	_wav_sip = _bake_sip_wav()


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
	_step_player.stream = _wav_wood if _surface_kind == "wood" else (_wav_stone if _surface_kind == "stone" else _wav_sand)
	_step_player.pitch_scale = _rng.randf_range(0.92, 1.12) * (1.15 if is_jump else 1.0)
	_step_player.volume_db = lerpf(-16.0, -6.0, clampf(strength, 0.0, 1.0))
	_step_player.play()
