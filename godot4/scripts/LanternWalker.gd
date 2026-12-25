class_name LanternWalker
extends Node3D

# Standalone Jiangnan canal night-market walker controller.
# Pure cinematic PBR (no toon shader, no outlines).
# Reuses exact biomechanical 10-point Catmull-Rom gait, empty-handed lap seated pose,
# and FK lip-aligned eat/sip (F).
# Supports 6 distinct handheld snack & drink props that physically diminish across 4 bites/sips:
#   "skewer", "tanghulu", "cup", "bowl", "tray", "wrap"

signal char_changed(char_id: String)
signal item_consumed(bites_left: int, max_bites: int, finished: bool, kind: String)

const CHAR_ORDER := ["luna", "skyler", "velvet"]
const CHAR_SPECS := {
	"luna":   {"name": "Luna 露娜",     "glb": "res://assets/models/chars/luna.glb",   "height": 1.67},
	"skyler": {"name": "Skyler 斯凯勒", "glb": "res://assets/models/chars/skyler.glb", "height": 1.71},
	"velvet": {"name": "Velvet 薇薇特", "glb": "res://assets/models/chars/velvet.glb", "height": 1.65},
}

const WALK_SPEED := 2.40
const RUN_SPEED := 5.80
const MAX_BITES := 4
const EAT_DURATION := 1.40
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

var world_pos := Vector3(-1.1, 0.0, 12.8)
var vel := Vector3.ZERO
var vy := 0.0
var grounded := true
var facing_yaw := PI

var _stride_phase := 0.0
var _walk_w := 0.0
var _run_w := 0.0
var _turn_bank := 0.0
var _land_dip := 0.0
var _is_running_latch := false
var _first_person := false
var _surface_kind := "stone" # "stone", "wood", "bridge"
var _sfx_enabled := true

var is_sitting := false
var _seat_pos := Vector3.ZERO
var _seat_yaw := 0.0
var _seat_height := 0.46
var _sit_blend := 0.0

var _manual_eat_t := -1.0
var _eat_consumed := false
var _bites_left := 0
var _eat_blend := 0.0
var _holding_name := ""
var _holding_kind := "" # "skewer", "tanghulu", "cup", "bowl", "tray", "wrap"
var _holding_col := Color(0.76, 0.46, 0.24)
var _holding_accent := Color(0.95, 0.78, 0.42)
var _holding_bowl_col := Color(0.86, 0.88, 0.90)

var _hand_prop_root: Node3D
var _prop_pieces: Array[MeshInstance3D] = []
var _prop_liquid: MeshInstance3D

var _debug_phase := -1.0
var _debug_walk_w := -1.0
var _debug_run_w := 0.0
var _debug_eat := false

var _contact_shadow: MeshInstance3D
var _step_player: AudioStreamPlayer
var _eat_player: AudioStreamPlayer
var _wav_stone: AudioStreamWAV
var _wav_wood: AudioStreamWAV
var _wav_bridge: AudioStreamWAV
var _wav_sip: AudioStreamWAV
var _wav_bite: AudioStreamWAV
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
		if ap != null:
			ap.stop()
		var sk: Skeleton3D = loaded["skeleton"]
		skels[id] = sk
		bone_maps[id] = _build_bone_map(sk)
		_apply_locomotion_pose(id, 1.0, 0.0, 0.0, 0.0, 0.0)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(0.02, 0.03, 0.05, 0.52), Color(0.02, 0.03, 0.05, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.95, 0.5)
	gt.width = 64; gt.height = 64

	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = gt; sm.roughness = 1.0; sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_contact_shadow = MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(0.76, 0.76)
	_contact_shadow.mesh = qm; _contact_shadow.material_override = sm
	_contact_shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_contact_shadow.position = Vector3(0.0, 0.012, 0.0)
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)

	_hand_prop_root = Node3D.new()
	_hand_prop_root.visible = false
	add_child(_hand_prop_root)

	_init_audio()
	position = world_pos


func _make_mat(col: Color, rough := 0.52, metal := 0.0, emit_strength := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_strength > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_strength
	return m


func _add_prop_mesh(mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh; mi.material_override = mat
	mi.position = pos; mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand_prop_root.add_child(mi)
	return mi


func set_item(item_name: String, kind: String, col: Color, accent := Color(0.95, 0.78, 0.42), bowl_col := Color(0.88, 0.90, 0.92)) -> void:
	for ch in _hand_prop_root.get_children():
		ch.queue_free()
	_prop_pieces.clear()
	_prop_liquid = null

	_holding_name = item_name
	_holding_kind = kind
	_holding_col = col
	_holding_accent = accent
	_holding_bowl_col = bowl_col
	_bites_left = MAX_BITES if item_name != "" else 0
	_manual_eat_t = -1.0
	_eat_consumed = false

	if item_name == "":
		_hand_prop_root.visible = false
		return

	var bamboo_m := _make_mat(Color(0.80, 0.66, 0.40), 0.72)
	var wood_m := _make_mat(Color(0.56, 0.36, 0.20), 0.65)
	var food_m := _make_mat(col, 0.42, 0.0, 0.06)
	var acc_m := _make_mat(accent, 0.46, 0.0, 0.08)

	match kind:
		"skewer":
			# Angled bamboo skewer w/ 4 sizzling glazed chunks that vanish one by one
			var st := CylinderMesh.new(); st.top_radius = 0.004; st.bottom_radius = 0.0045; st.height = 0.28; st.radial_segments = 6
			_add_prop_mesh(st, bamboo_m, Vector3(0.0, 0.11, 0.0), Vector3(0, 0, -10))
			for i in range(MAX_BITES):
				var bm := BoxMesh.new(); bm.size = Vector3(0.036, 0.030, 0.024)
				var u := 0.08 + float(i) * 0.038
				var mi := _add_prop_mesh(bm, food_m if i % 2 == 0 else acc_m, Vector3(sin(deg_to_rad(10.0)) * u, u, 0.0), Vector3(0, i * 28.0, -10))
				_prop_pieces.append(mi)
		"tanghulu":
			# Glossy sugar-coated hawthorn/strawberry stick w/ 4 candied berries
			var st := CylinderMesh.new(); st.top_radius = 0.0045; st.bottom_radius = 0.005; st.height = 0.30; st.radial_segments = 6
			_add_prop_mesh(st, bamboo_m, Vector3(0.0, 0.12, 0.0), Vector3(0, 0, -8))
			var glaze_m := _make_mat(col, 0.07, 0.06, 0.16)
			for i in range(MAX_BITES):
				var sm := SphereMesh.new(); sm.radius = 0.024; sm.height = 0.044; sm.radial_segments = 12; sm.rings = 8
				var u := 0.085 + float(i) * 0.044
				var mi := _add_prop_mesh(sm, glaze_m, Vector3(sin(deg_to_rad(8.0)) * u, u, 0.0), Vector3.ZERO)
				_prop_pieces.append(mi)
		"cup":
			# Frosted boba / iced lemon tea cup w/ pearls, lowering liquid & angled straw
			var cup_glass := _make_mat(Color(0.92, 0.96, 1.0), 0.14, 0.04, 0.0, 0.36)
			var lid_m := _make_mat(Color(0.96, 0.95, 0.92), 0.28, 0.0, 0.0, 0.72)
			var cm := CylinderMesh.new(); cm.top_radius = 0.042; cm.bottom_radius = 0.032; cm.height = 0.135; cm.radial_segments = 16
			_add_prop_mesh(cm, cup_glass, Vector3(0.0, 0.030, 0.0))
			var lm := CylinderMesh.new(); lm.top_radius = 0.039; lm.bottom_radius = 0.030; lm.height = 0.105; lm.radial_segments = 14
			_prop_liquid = _add_prop_mesh(lm, _make_mat(col, 0.18, 0.0, 0.18, 0.90), Vector3(0.0, 0.020, 0.0))
			# Bottom boba / fruit pieces
			var pm := _make_mat(accent, 0.24)
			for pi in range(5):
				var pa := float(pi) * TAU / 5.0
				var spm := SphereMesh.new(); spm.radius = 0.0085; spm.height = 0.017
				_add_prop_mesh(spm, pm, Vector3(cos(pa) * 0.016, -0.024, sin(pa) * 0.016))
			var cap := CylinderMesh.new(); cap.top_radius = 0.044; cap.bottom_radius = 0.044; cap.height = 0.012; cap.radial_segments = 16
			_add_prop_mesh(cap, lid_m, Vector3(0.0, 0.100, 0.0))
			var straw := CylinderMesh.new(); straw.top_radius = 0.0055; straw.bottom_radius = 0.0055; straw.height = 0.18; straw.radial_segments = 8
			_add_prop_mesh(straw, _make_mat(Color(0.24, 0.20, 0.18), 0.36), Vector3(0.008, 0.082, 0.006), Vector3(0, 0, -10))
		"bowl":
			# Porcelain noodle bowl / celadon sweet-soup bowl w/ lowering soup & toppings + chopsticks/spoon
			var bmat := _make_mat(bowl_col, 0.22, 0.06)
			var bm := CylinderMesh.new(); bm.top_radius = 0.084; bm.bottom_radius = 0.046; bm.height = 0.078; bm.radial_segments = 18
			_add_prop_mesh(bm, bmat, Vector3(0.0, 0.018, 0.0))
			var rim := TorusMesh.new(); rim.inner_radius = 0.078; rim.outer_radius = 0.086; rim.rings = 18; rim.ring_segments = 8
			_add_prop_mesh(rim, bmat, Vector3(0.0, 0.056, 0.0))
			var lm := CylinderMesh.new(); lm.top_radius = 0.074; lm.bottom_radius = 0.056; lm.height = 0.046; lm.radial_segments = 16
			_prop_liquid = _add_prop_mesh(lm, _make_mat(col, 0.18, 0.0, 0.16), Vector3(0.0, 0.032, 0.0))
			for ti in range(MAX_BITES):
				var ta := float(ti) * TAU / float(MAX_BITES) + 0.4
				var spm := SphereMesh.new(); spm.radius = 0.016; spm.height = 0.018
				_prop_pieces.append(_add_prop_mesh(spm, acc_m, Vector3(cos(ta) * 0.032, 0.056, sin(ta) * 0.032)))
			# Chopsticks resting across rim
			var cs := CylinderMesh.new(); cs.top_radius = 0.003; cs.bottom_radius = 0.004; cs.height = 0.19; cs.radial_segments = 6
			_add_prop_mesh(cs, wood_m, Vector3(0.030, 0.064, 0.01), Vector3(0, 0, 74))
			_add_prop_mesh(cs, wood_m, Vector3(0.030, 0.066, -0.01), Vector3(0, 0, 70))
		"tray":
			# Wooden/kraft boat tray w/ 4 golden takoyaki balls disappearing one by one
			var tray_m := _make_mat(Color(0.76, 0.58, 0.36), 0.78)
			var tm := BoxMesh.new(); tm.size = Vector3(0.115, 0.022, 0.088)
			_add_prop_mesh(tm, tray_m, Vector3(0.0, 0.008, 0.0))
			var pick := CylinderMesh.new(); pick.top_radius = 0.0022; pick.bottom_radius = 0.0022; pick.height = 0.11; pick.radial_segments = 6
			_add_prop_mesh(pick, bamboo_m, Vector3(0.038, 0.056, 0.024), Vector3(0, 0, -24))
			var offsets := [Vector3(-0.026, 0.030, -0.018), Vector3(0.024, 0.030, -0.018), Vector3(-0.026, 0.030, 0.018), Vector3(0.024, 0.030, 0.018)]
			for i in range(MAX_BITES):
				var sm := SphereMesh.new(); sm.radius = 0.022; sm.height = 0.040; sm.radial_segments = 12; sm.rings = 8
				_prop_pieces.append(_add_prop_mesh(sm, food_m if i % 2 == 0 else acc_m, offsets[i]))
		"wrap":
			# Crisp folded jianbing crepe in paper sleeve (shrinks across bites)
			var paper_m := _make_mat(Color(0.92, 0.88, 0.78), 0.85)
			var sleeve := CylinderMesh.new(); sleeve.top_radius = 0.044; sleeve.bottom_radius = 0.030; sleeve.height = 0.085; sleeve.radial_segments = 12
			_add_prop_mesh(sleeve, paper_m, Vector3(0.0, 0.010, 0.0))
			var wr := CylinderMesh.new(); wr.top_radius = 0.040; wr.bottom_radius = 0.028; wr.height = 0.115; wr.radial_segments = 12
			_prop_liquid = _add_prop_mesh(wr, food_m, Vector3(0.0, 0.042, 0.0))
			for i in range(MAX_BITES):
				var g := BoxMesh.new(); g.size = Vector3(0.020, 0.020, 0.014)
				_prop_pieces.append(_add_prop_mesh(g, acc_m, Vector3(-0.015 + float(i) * 0.010, 0.095, 0.016)))

	_update_prop_remaining()
	_hand_prop_root.visible = not _first_person


func _update_prop_remaining() -> void:
	var frac := clampf(float(_bites_left) / float(MAX_BITES), 0.0, 1.0)
	# Hide discrete tip-to-base pieces (skewer chunks / tanghulu berries / takoyaki / bowl toppings)
	for i in range(_prop_pieces.size()):
		if _prop_pieces[i] != null:
			_prop_pieces[i].visible = (i < _bites_left)
	# Scale liquid/wrap column smoothly
	if _prop_liquid != null:
		_prop_liquid.visible = _bites_left > 0
		var hs := maxf(0.14, frac)
		_prop_liquid.scale = Vector3(1.0, hs, 1.0)
		if _holding_kind == "cup":
			_prop_liquid.position.y = -0.032 + 0.0525 * hs
		elif _holding_kind == "bowl":
			_prop_liquid.position.y = 0.008 + 0.023 * hs
		elif _holding_kind == "wrap":
			_prop_liquid.position.y = -0.015 + 0.0575 * hs


func trigger_eat() -> bool:
	if _holding_name == "" or _bites_left <= 0:
		return false
	if _manual_eat_t >= 0.0:
		return false
	_manual_eat_t = 0.0
	_eat_consumed = false
	return true


func get_bites_left() -> int: return _bites_left
func has_item() -> bool: return _holding_name != ""
func get_item_name() -> String: return _holding_name
func get_item_kind() -> String: return _holding_kind
func is_running_latch() -> bool: return _is_running_latch
func set_run_latch(enabled: bool) -> void: _is_running_latch = enabled
func toggle_run_latch() -> bool:
	_is_running_latch = not _is_running_latch
	return _is_running_latch


func sit_on(seat_pos: Vector3, seat_yaw: float, seat_height: float) -> void:
	is_sitting = true
	_seat_pos = seat_pos; _seat_yaw = seat_yaw; _seat_height = seat_height
	world_pos = seat_pos; facing_yaw = seat_yaw
	vel = Vector3.ZERO; vy = 0.0; grounded = true


func stand_up(exit_pos: Vector3) -> void:
	if not is_sitting:
		return
	is_sitting = false; _sit_blend = 0.0
	var rig := rigs[active_id] as Node3D
	rig.rotation = Vector3(0.0, facing_yaw, 0.0)
	world_pos = exit_pos; position = world_pos


func set_debug_pose(phase: float, walk_w: float, eat := false, run_w := 0.0) -> void:
	_debug_phase = phase; _debug_walk_w = walk_w; _debug_run_w = run_w; _debug_eat = eat


static var _packed_cache := {}


static func load_extra_npc(res_path: String, target_height: float) -> Dictionary:
	var wrapper := Node3D.new()
	if not _packed_cache.has(res_path):
		_packed_cache[res_path] = ResourceLoader.load(res_path)
	var packed: Resource = _packed_cache[res_path]
	if packed == null or not (packed is PackedScene):
		push_warning("LanternWalker: failed to load " + res_path)
		return {"root": wrapper, "anim": null, "skeleton": null, "bones": {}}
	var model_root := (packed as PackedScene).instantiate() as Node3D
	wrapper.add_child(model_root)
	var aabb := GlbHelper._compute_local_aabb(model_root)
	if aabb.size.y > 0.001:
		var sf := target_height / aabb.size.y
		model_root.scale = Vector3.ONE * sf
		model_root.position.y = -aabb.position.y * sf
	_tune_pbr_recursive_static(model_root)
	var ap := GlbHelper._find_animation_player(model_root)
	if ap != null:
		ap.stop()
	var sk := GlbHelper._find_skeleton(model_root)
	return {"root": wrapper, "anim": ap, "skeleton": sk, "bones": _build_bone_map_static(sk)}


static func load_pbr_npc(char_id: String) -> Dictionary:
	var wrapper := Node3D.new()
	if not CHAR_SPECS.has(char_id):
		return {"root": wrapper, "anim": null, "skeleton": null, "bones": {}}
	var sp: Dictionary = CHAR_SPECS[char_id]
	var res_path := String(sp["glb"])
	var target_height := float(sp["height"])
	if not _packed_cache.has(res_path):
		_packed_cache[res_path] = ResourceLoader.load(res_path)
	var packed: Resource = _packed_cache[res_path]
	if packed == null or not (packed is PackedScene):
		push_warning("LanternWalker: failed to load " + res_path)
		return {"root": wrapper, "anim": null, "skeleton": null, "bones": {}}
	var model_root := (packed as PackedScene).instantiate() as Node3D
	wrapper.add_child(model_root)
	var aabb := GlbHelper._compute_local_aabb(model_root)
	if aabb.size.y > 0.001:
		var sf := target_height / aabb.size.y
		model_root.scale = Vector3.ONE * sf
		model_root.position.y = -aabb.position.y * sf
	_tune_pbr_recursive_static(model_root)
	var ap := GlbHelper._find_animation_player(model_root)
	if ap != null:
		ap.stop()
	var sk := GlbHelper._find_skeleton(model_root)
	return {"root": wrapper, "anim": ap, "skeleton": sk, "bones": _build_bone_map_static(sk)}


static func _tune_pbr_recursive_static(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.material_overlay = null
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var src := mi.get_active_material(s) as StandardMaterial3D
				if src != null:
					var dup := src.duplicate() as StandardMaterial3D
					dup.next_pass = null; dup.emission_enabled = false
					dup.metallic = minf(dup.metallic, 0.14)
					dup.roughness = maxf(dup.roughness, 0.68) if dup.roughness_texture == null else 0.82
					dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mi.set_surface_override_material(s, dup)
	for ch in node.get_children():
		_tune_pbr_recursive_static(ch)


static func _build_bone_map_static(sk: Skeleton3D) -> Dictionary:
	var m := {}
	if sk == null: return m
	for bname in ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]:
		var idx := sk.find_bone(bname)
		if idx >= 0: m[bname] = idx
	return m


static func apply_customer_pose(sk: Skeleton3D, bmap: Dictionary, t: float, phase: float, happy := false, wave := false) -> void:
	if sk == null: return
	var breath := sin(t * 2.0 + phase)
	var sway := sin(t * 0.85 + phase) * 0.03
	var set_b := func(bname: String, euler: Vector3) -> void:
		if bmap.has(bname):
			var idx: int = bmap[bname]
			sk.set_bone_pose_rotation(idx, Quaternion.from_euler(euler))
	set_b.call("Hips", Vector3(0.0, 0.0, sway * 0.5))
	set_b.call("Spine", Vector3(breath * 0.015, 0.0, -sway * 0.4))
	set_b.call("Chest", Vector3(breath * 0.016, 0.0, 0.0))
	set_b.call("Neck", Vector3(0.02 if happy else 0.0, sin(t * 0.7 + phase) * 0.08, 0.0))
	set_b.call("Head", Vector3((-0.08 * absf(sin(t * 8.0))) if happy else 0.0, sin(t * 0.65 + phase) * 0.12, 0.0))
	set_b.call("LeftUpperArm", Vector3(-0.14 - (0.55 if happy else 0.0), 0.0, -0.16 - (0.28 if happy else 0.0)))
	set_b.call("LeftLowerArm", Vector3(-0.22 - (0.85 if happy else 0.0), 0.0, -0.06))
	var r_wave := (-0.65 - sin(t * 9.0) * 0.25) if (wave or happy) else -0.14
	set_b.call("RightUpperArm", Vector3(r_wave, 0.0, 0.16 + (0.36 if (wave or happy) else 0.0)))
	set_b.call("RightLowerArm", Vector3(-0.95 if (wave or happy) else -0.22, 0.0, 0.06))
	set_b.call("LeftUpperLeg", Vector3(0.0, 0.0, 0.02))
	set_b.call("LeftLowerLeg", Vector3(0.03, 0.0, 0.0))
	set_b.call("LeftFoot", Vector3(-0.02, 0.0, 0.0))
	set_b.call("RightUpperLeg", Vector3(0.0, 0.0, -0.02))
	set_b.call("RightLowerLeg", Vector3(0.03, 0.0, 0.0))
	set_b.call("RightFoot", Vector3(-0.02, 0.0, 0.0))


func _load_pbr_character(res_path: String, target_height: float) -> Dictionary:
	var wrapper := Node3D.new()
	if not _packed_cache.has(res_path):
		_packed_cache[res_path] = ResourceLoader.load(res_path)
	var packed: Resource = _packed_cache[res_path]
	if packed == null or not (packed is PackedScene):
		push_warning("LanternWalker: failed to load " + res_path)
		return {"root": wrapper, "anim": null, "skeleton": null}
	var model_root := (packed as PackedScene).instantiate() as Node3D
	wrapper.add_child(model_root)
	var aabb := GlbHelper._compute_local_aabb(model_root)
	if aabb.size.y > 0.001:
		var sf := target_height / aabb.size.y
		model_root.scale = Vector3.ONE * sf
		model_root.position.y = -aabb.position.y * sf
	_tune_pbr_recursive(model_root)
	return {"root": wrapper, "anim": GlbHelper._find_animation_player(model_root), "skeleton": GlbHelper._find_skeleton(model_root)}


func _tune_pbr_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.material_overlay = null
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var src := mi.get_active_material(s) as StandardMaterial3D
				if src != null:
					var dup := src.duplicate() as StandardMaterial3D
					dup.next_pass = null; dup.emission_enabled = false
					dup.metallic = minf(dup.metallic, 0.14)
					dup.roughness = maxf(dup.roughness, 0.68) if dup.roughness_texture == null else 0.82
					dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mi.set_surface_override_material(s, dup)
	for ch in node.get_children():
		_tune_pbr_recursive(ch)


func _build_bone_map(sk: Skeleton3D) -> Dictionary:
	var m := {}
	if sk == null: return m
	for bname in ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]:
		var idx := sk.find_bone(bname)
		if idx >= 0: m[bname] = idx
	return m


func _set_bone(sk: Skeleton3D, bmap: Dictionary, bname: String, euler: Vector3, blend: float) -> void:
	if not bmap.has(bname): return
	var idx: int = bmap[bname]
	sk.set_bone_pose_rotation(idx, sk.get_bone_pose_rotation(idx).slerp(Quaternion.from_euler(euler), blend))


func set_character(char_id: String) -> void:
	if not CHAR_SPECS.has(char_id): return
	active_id = char_id
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = (not _first_person) and (id == active_id)
	var ap: AnimationPlayer = anims.get(active_id)
	if ap != null: ap.stop()
	_apply_locomotion_pose(active_id, 1.0, _walk_w, _run_w, _turn_bank, _land_dip)
	char_changed.emit(active_id)


func cycle_character() -> void:
	set_character(CHAR_ORDER[(CHAR_ORDER.find(active_id) + 1) % CHAR_ORDER.size()])


func set_first_person(enabled: bool) -> void:
	_first_person = enabled
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = (not _first_person) and (id == active_id)
	if _contact_shadow != null: _contact_shadow.visible = not _first_person
	if _hand_prop_root != null: _hand_prop_root.visible = (_holding_name != "") and (not _first_person)


func set_sfx_enabled(enabled: bool) -> void: _sfx_enabled = enabled
func toggle_run_cruise() -> bool: _is_running_latch = not _is_running_latch; return _is_running_latch
func is_run_cruise() -> bool: return _is_running_latch
func get_speed() -> float: return Vector2(vel.x, vel.z).length()
func get_stride_bob() -> float: return absf(sin(_stride_phase)) * (0.032 * _walk_w + 0.068 * _run_w)


func place_at(pos: Vector3, yaw: float) -> void:
	world_pos = pos; facing_yaw = yaw; vel = Vector3.ZERO; vy = 0.0; grounded = true; position = world_pos
	var rig: Node3D = rigs.get(active_id)
	if rig != null:
		rig.rotation = Vector3(0.0, facing_yaw, 0.0)
		rig.position = Vector3.ZERO


func step_locomotion(delta: float, input_dir: Vector3, want_run: bool, want_jump: bool, get_ground_y: Callable, resolve_xz: Callable, get_surface: Callable) -> void:
	var eat_target := 0.0
	if _holding_name != "":
		if _debug_eat:
			eat_target = 1.0
		elif _manual_eat_t >= 0.0:
			_manual_eat_t += delta
			var p := clampf(_manual_eat_t / EAT_DURATION, 0.0, 1.0)
			if p < 0.36:
				eat_target = sin((p / 0.36) * PI * 0.5)
			elif p < 0.72:
				eat_target = 1.0
				if not _eat_consumed and p >= 0.46:
					_eat_consumed = true
					_bites_left = maxi(0, _bites_left - 1)
					_update_prop_remaining()
					_emit_eat_sound()
					item_consumed.emit(_bites_left, MAX_BITES, _bites_left <= 0, _holding_kind)
			else:
				eat_target = cos(((p - 0.72) / 0.28) * PI * 0.5)
			if p >= 1.0:
				_manual_eat_t = -1.0
				if _bites_left <= 0:
					_holding_name = ""; _holding_kind = ""
					if _hand_prop_root != null: _hand_prop_root.visible = false
	_eat_blend = lerpf(_eat_blend, eat_target, clampf(delta * 14.0, 0.0, 1.0))

	if is_sitting:
		_sit_blend = lerpf(_sit_blend, 1.0, clampf(delta * 10.0, 0.0, 1.0))
		_walk_w = 0.0; _run_w = 0.0; vel = Vector3.ZERO; position = _seat_pos
		var srig := rigs[active_id] as Node3D
		srig.rotation = Vector3(0.0, _seat_yaw, 0.0)
		srig.position.y = (_seat_height - 0.82) * _sit_blend
		_apply_seated_pose(active_id, delta, _eat_blend)
		_update_prop_in_hand(active_id, srig, true, _eat_blend)
		if _contact_shadow != null: _contact_shadow.visible = false
		return

	if _contact_shadow != null and not _first_person: _contact_shadow.visible = true

	if _debug_phase >= 0.0:
		_stride_phase = _debug_phase; _walk_w = _debug_walk_w; _run_w = _debug_run_w; position = world_pos
		var drig := rigs[active_id] as Node3D
		drig.rotation = Vector3(0.0, facing_yaw, 0.0)
		_apply_locomotion_pose(active_id, 1.0, _walk_w, _run_w, 0.0, 0.0)
		drig.position.y = _compute_com_y_offset(_stride_phase, _walk_w, _run_w)
		_update_prop_in_hand(active_id, drig, false, _eat_blend)
		return

	var moving := input_dir.length_squared() > 0.002
	var run_active := want_run or _is_running_latch
	var target_spd := (RUN_SPEED if run_active else WALK_SPEED) if moving else 0.0
	var target_vel := (input_dir.normalized() * target_spd) if moving else Vector3.ZERO

	var accel := (14.5 if run_active else 11.5) if moving else 14.0
	vel.x = move_toward(vel.x, target_vel.x, accel * delta)
	vel.z = move_toward(vel.z, target_vel.z, accel * delta)

	var horiz_spd := Vector2(vel.x, vel.z).length()
	var prev_yaw := facing_yaw
	if horiz_spd > 0.14:
		facing_yaw = lerp_angle(facing_yaw, atan2(vel.x, vel.z), clampf(delta * (7.2 if run_active else 9.6), 0.0, 1.0))

	var yaw_delta := wrapf(facing_yaw - prev_yaw, -PI, PI)
	_turn_bank = lerpf(_turn_bank, clampf((yaw_delta / maxf(delta, 0.001)) * 0.030 * (horiz_spd / RUN_SPEED), -0.14, 0.14), clampf(delta * 8.0, 0.0, 1.0))

	world_pos.x += vel.x * delta; world_pos.z += vel.z * delta
	world_pos = resolve_xz.call(world_pos, BODY_RADIUS)
	_surface_kind = String(get_surface.call(world_pos))

	var ground_y := float(get_ground_y.call(world_pos))
	if want_jump and grounded:
		vy = JUMP_VEL; grounded = false; _emit_footstep_sound(0.62, true)

	if not grounded:
		vy -= GRAVITY * delta; world_pos.y += vy * delta
		if world_pos.y <= ground_y:
			world_pos.y = ground_y
			if vy < -1.8:
				_land_dip = clampf(absf(vy) * 0.042, 0.05, 0.16)
				_emit_footstep_sound(0.92, false)
			vy = 0.0; grounded = true
	else:
		world_pos.y = lerpf(world_pos.y, ground_y, clampf(delta * 18.0, 0.0, 1.0))
		if absf(world_pos.y - ground_y) < 0.005: world_pos.y = ground_y

	_land_dip = maxf(0.0, _land_dip - delta * 0.72)

	var t_walk := clampf(horiz_spd / WALK_SPEED, 0.0, 1.0)
	var t_run := clampf((horiz_spd - WALK_SPEED) / (RUN_SPEED - WALK_SPEED), 0.0, 1.0)
	t_walk *= (1.0 - t_run)
	_walk_w = lerpf(_walk_w, t_walk, clampf(delta * 11.0, 0.0, 1.0))
	_run_w = lerpf(_run_w, t_run, clampf(delta * 10.0, 0.0, 1.0))

	if grounded and horiz_spd > 0.06:
		var rad_per_m := lerpf(TAU / 1.56, TAU / 2.30, _run_w)
		var prev_u := fposmod(_stride_phase / TAU, 1.0)
		_stride_phase += horiz_spd * delta * rad_per_m
		var cur_u := fposmod(_stride_phase / TAU, 1.0)
		if (prev_u > 0.75 and cur_u < 0.25) or (prev_u < 0.5 and cur_u >= 0.5):
			_emit_footstep_sound(lerpf(0.42, 0.88, _run_w), false)
	elif not grounded:
		_stride_phase += delta * 2.2

	position = world_pos
	var rig := rigs[active_id] as Node3D
	rig.rotation.x = 0.0; rig.rotation.y = facing_yaw; rig.rotation.z = -_turn_bank
	var ap: AnimationPlayer = anims.get(active_id)
	if ap != null and ap.is_playing(): ap.stop()
	_apply_locomotion_pose(active_id, delta, _walk_w, _run_w, _turn_bank, _land_dip)

	rig.position.y = (_compute_com_y_offset(_stride_phase, _walk_w, _run_w) if grounded else 0.0) - _land_dip * 0.42
	_update_prop_in_hand(active_id, rig, false, _eat_blend)
	if _contact_shadow != null:
		var sc := lerpf(1.0, 0.65, clampf(maxf(0.0, world_pos.y - ground_y) / 1.4, 0.0, 1.0))
		_contact_shadow.position.y = ground_y - world_pos.y + 0.012
		_contact_shadow.scale = Vector3(sc, sc, sc)


func _update_prop_in_hand(char_id: String, rig: Node3D, seated: bool, eat_tilt := 0.0) -> void:
	if _hand_prop_root == null or _holding_name == "" or _first_person: return
	var sk: Skeleton3D = skels.get(char_id)
	var bmap: Dictionary = bone_maps.get(char_id, {})
	if sk == null or not bmap.has("RightHand"): return
	var bone_xform := sk.global_transform * sk.get_bone_global_pose(bmap["RightHand"])
	var lift := 0.022 if seated else 0.012
	if _holding_kind == "bowl": lift += 0.018
	_hand_prop_root.global_position = bone_xform.origin + Vector3(0.0, lift, 0.0)
	var tilt_x := -0.34 * eat_tilt if (_holding_kind == "cup" or _holding_kind == "bowl") else -0.52 * eat_tilt
	_hand_prop_root.rotation = Vector3(tilt_x, rig.rotation.y, 0.0)


func _sample_cyclic_deg(tbl: Array, u: float) -> float:
	var n: int = tbl.size()
	var x: float = fposmod(u, 1.0) * float(n)
	var i1: int = int(floorf(x)) % n
	var t: float = x - floorf(x)
	var p0: float = float(tbl[(i1 - 1 + n) % n]); var p1: float = float(tbl[i1])
	var p2: float = float(tbl[(i1 + 1) % n]); var p3: float = float(tbl[(i1 + 2) % n])
	var t2: float = t * t; var t3: float = t2 * t
	return deg_to_rad(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))


func _compute_com_y_offset(phase: float, w_w: float, r_w: float) -> float:
	var u_l := fposmod(phase / TAU, 1.0); var u_r := fposmod(u_l + 0.5, 1.0)
	var mt := clampf(w_w + r_w, 0.0, 1.0)
	if mt < 0.001: return 0.0
	var nw := w_w / mt; var nr := r_w / mt
	var lh := _sample_cyclic_deg(WALK_HIP_DEG, u_l) * nw + _sample_cyclic_deg(RUN_HIP_DEG, u_l) * nr
	var lk := _sample_cyclic_deg(WALK_KNEE_DEG, u_l) * nw + _sample_cyclic_deg(RUN_KNEE_DEG, u_l) * nr
	var rh := _sample_cyclic_deg(WALK_HIP_DEG, u_r) * nw + _sample_cyclic_deg(RUN_HIP_DEG, u_r) * nr
	var rk := _sample_cyclic_deg(WALK_KNEE_DEG, u_r) * nw + _sample_cyclic_deg(RUN_KNEE_DEG, u_r) * nr
	var reach_l := 0.40 * cos(-lh) + 0.40 * cos(-lh + lk)
	var reach_r := 0.40 * cos(-rh) + 0.40 * cos(-rh + rk)
	return clampf((maxf(reach_l, reach_r) - 0.80) * mt, -0.10, 0.01) + maxf(0.0, sin((u_l - 0.28) * TAU * 2.0)) * 0.068 * r_w


func _apply_locomotion_pose(char_id: String, delta: float, w_w: float, r_w: float, bank: float, dip: float) -> void:
	var sk: Skeleton3D = skels.get(char_id)
	if sk == null: return
	var bmap: Dictionary = bone_maps.get(char_id, {})
	var blend := clampf(delta * 16.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var breath := sin(t * 2.05)
	var idle_w := maxf(0.0, 1.0 - w_w - r_w)
	var idle_sway := sin(t * 0.72) * idle_w
	var air_w := 0.0 if grounded else 1.0
	var eat := _eat_blend
	var mt := clampf(w_w + r_w, 0.0, 1.0)
	var nw := w_w / maxf(mt, 0.0001); var nr := r_w / maxf(mt, 0.0001)
	var u_l := fposmod(_stride_phase / TAU, 1.0); var u_r := fposmod(u_l + 0.5, 1.0)

	var l_hip := (_sample_cyclic_deg(WALK_HIP_DEG, u_l) * nw + _sample_cyclic_deg(RUN_HIP_DEG, u_l) * nr) * mt
	var r_hip := (_sample_cyclic_deg(WALK_HIP_DEG, u_r) * nw + _sample_cyclic_deg(RUN_HIP_DEG, u_r) * nr) * mt
	var l_knee := (_sample_cyclic_deg(WALK_KNEE_DEG, u_l) * nw + _sample_cyclic_deg(RUN_KNEE_DEG, u_l) * nr) * mt
	var r_knee := (_sample_cyclic_deg(WALK_KNEE_DEG, u_r) * nw + _sample_cyclic_deg(RUN_KNEE_DEG, u_r) * nr) * mt
	var l_ank := (_sample_cyclic_deg(WALK_ANKLE_DEG, u_l) * nw + _sample_cyclic_deg(RUN_ANKLE_DEG, u_l) * nr) * mt
	var r_ank := (_sample_cyclic_deg(WALK_ANKLE_DEG, u_r) * nw + _sample_cyclic_deg(RUN_ANKLE_DEG, u_r) * nr) * mt
	var l_arm_drv := (_sample_cyclic_deg(WALK_ARM_DEG, u_l - 0.03) * nw + _sample_cyclic_deg(RUN_ARM_DEG, u_l - 0.03) * nr) * mt
	var r_arm_drv := (_sample_cyclic_deg(WALK_ARM_DEG, u_r - 0.03) * nw + _sample_cyclic_deg(RUN_ARM_DEG, u_r - 0.03) * nr) * mt
	var l_elb_drv := (_sample_cyclic_deg(WALK_ELBOW_DEG, u_l - 0.05) * nw + _sample_cyclic_deg(RUN_ELBOW_DEG, u_l - 0.05) * nr) * mt
	var r_elb_drv := (_sample_cyclic_deg(WALK_ELBOW_DEG, u_r - 0.05) * nw + _sample_cyclic_deg(RUN_ELBOW_DEG, u_r - 0.05) * nr) * mt

	var hold_r := 1.0 if (_holding_name != "") else 0.0
	var l_arm_x := -l_arm_drv - 0.25 * air_w
	var r_arm_x := lerpf(lerpf(-r_arm_drv - 0.25 * air_w, -0.60, hold_r * (1.0 - r_w * 0.35)), -1.05, eat)
	var l_elb := -0.10 * idle_w - l_elb_drv
	var r_elb := lerpf(lerpf(-0.10 * idle_w - r_elb_drv, -1.28, hold_r * (1.0 - r_w * 0.35)), -1.94, eat)
	var l_fwd := clampf(l_arm_drv / 0.85, 0.0, 1.0); var r_fwd := clampf(r_arm_drv / 0.85, 0.0, 1.0)
	var l_arm_y := -(0.06 * w_w + 0.14 * r_w) * l_fwd
	var r_arm_y := lerpf((0.06 * w_w + 0.14 * r_w) * r_fwd, 0.78, eat)
	var l_arm_z := -0.14 - breath * 0.008 - 0.14 * w_w - 0.22 * r_w + 0.04 * air_w
	var r_arm_z := lerpf(lerpf(0.14 + breath * 0.008 + 0.14 * w_w + 0.22 * r_w - 0.04 * air_w, 0.34, hold_r * (1.0 - r_w * 0.35)), 0.56, eat)
	var l_elb_z := -0.06 - 0.28 * w_w - 0.40 * r_w
	var r_elb_z := lerpf(lerpf(0.06 + 0.28 * w_w + 0.40 * r_w, 0.44, hold_r * (1.0 - r_w * 0.35)), 0.52, eat)

	var c_ph := cos(u_l * TAU); var s_ph := sin(u_l * TAU)
	var hip_yaw := -c_ph * (0.075 * w_w + 0.14 * r_w)
	var hip_roll := s_ph * (0.038 * w_w + 0.048 * r_w) + idle_sway * 0.020
	var lean := 0.04 * w_w + 0.16 * r_w + dip * 0.65

	_set_bone(sk, bmap, "LeftShoulder", Vector3(0.0, c_ph * (0.032 * w_w + 0.065 * r_w), -0.02), blend)
	_set_bone(sk, bmap, "RightShoulder", Vector3(-0.10 * eat, lerpf(-c_ph * (0.032 * w_w + 0.065 * r_w), -0.15, eat), lerpf(0.02, 0.04, eat)), blend)
	_set_bone(sk, bmap, "LeftUpperArm", Vector3(l_arm_x, l_arm_y, l_arm_z), blend)
	_set_bone(sk, bmap, "RightUpperArm", Vector3(r_arm_x, r_arm_y, r_arm_z), blend)
	_set_bone(sk, bmap, "LeftLowerArm", Vector3(l_elb, 0.0, l_elb_z), blend)
	_set_bone(sk, bmap, "RightLowerArm", Vector3(r_elb, 0.0, r_elb_z), blend)
	_set_bone(sk, bmap, "LeftHand", Vector3(0.10 * sin((u_l - 0.12) * TAU) * mt - 0.14 * r_w, 0.0, -0.03), blend)
	_set_bone(sk, bmap, "RightHand", Vector3(0.10 * sin((u_r - 0.12) * TAU) * mt - 0.14 * r_w, 0.0, 0.03), blend)

	_set_bone(sk, bmap, "Hips", Vector3(lean * 0.18, hip_yaw, hip_roll), blend)
	_set_bone(sk, bmap, "Spine", Vector3(breath * 0.012 + lean * 0.48 - 0.02 * eat, -hip_yaw * 0.85, -hip_roll * 0.50 + bank * 0.38), blend)
	_set_bone(sk, bmap, "Chest", Vector3(breath * 0.014 + lean * 0.34 - 0.02 * eat, -hip_yaw * 0.72, -hip_roll * 0.30), blend)
	_set_bone(sk, bmap, "Neck", Vector3(-lean * 0.52 - breath * 0.008 - 0.06 * eat, hip_yaw * 0.40, 0.0), blend)
	_set_bone(sk, bmap, "Head", Vector3(-lean * 0.44 - breath * 0.008 - 0.08 * eat, hip_yaw * 0.25 + idle_sway * 0.035, 0.0), blend)

	_set_bone(sk, bmap, "LeftUpperLeg", Vector3(-l_hip - 0.32 * air_w, 0.0, 0.02 * idle_sway), blend)
	_set_bone(sk, bmap, "LeftLowerLeg", Vector3(l_knee + dip * 1.10 + 0.42 * air_w, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "LeftFoot", Vector3(l_ank, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightUpperLeg", Vector3(-r_hip - 0.14 * air_w, 0.0, -0.02 * idle_sway), blend)
	_set_bone(sk, bmap, "RightLowerLeg", Vector3(r_knee + dip * 1.10 + 0.24 * air_w, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightFoot", Vector3(r_ank, 0.0, 0.0), blend)


func _apply_seated_pose(char_id: String, delta: float, eat: float) -> void:
	var sk: Skeleton3D = skels.get(char_id)
	if sk == null: return
	var bmap: Dictionary = bone_maps.get(char_id, {})
	var blend := clampf(delta * 10.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var breath := sin(t * 1.9)
	var has_it := (_holding_name != "")

	_set_bone(sk, bmap, "Hips", Vector3(-0.02, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Spine", Vector3(0.02 + breath * 0.012, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Chest", Vector3(0.02 + breath * 0.012, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Neck", Vector3(-0.03 - 0.06 * eat, sin(t * 0.45) * 0.05, 0.0), blend)
	_set_bone(sk, bmap, "Head", Vector3(-0.03 - 0.08 * eat, sin(t * 0.45) * 0.07, 0.0), blend)

	_set_bone(sk, bmap, "LeftUpperLeg", Vector3(-1.46, 0.08, -0.05), blend)
	_set_bone(sk, bmap, "LeftLowerLeg", Vector3(1.42, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "LeftFoot", Vector3(0.04, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightUpperLeg", Vector3(-1.46, -0.08, 0.05), blend)
	_set_bone(sk, bmap, "RightLowerLeg", Vector3(1.42, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightFoot", Vector3(0.04, 0.0, 0.0), blend)

	_set_bone(sk, bmap, "LeftShoulder", Vector3(0.0, 0.0, -0.02), blend)
	_set_bone(sk, bmap, "LeftUpperArm", Vector3(-0.42, -0.18, -0.34), blend)
	_set_bone(sk, bmap, "LeftLowerArm", Vector3(-0.76, 0.0, -0.38), blend)
	_set_bone(sk, bmap, "LeftHand", Vector3(0.10, 0.0, 0.0), blend)
	if has_it:
		_set_bone(sk, bmap, "RightShoulder", Vector3(-0.10 * eat, -0.15 * eat, lerpf(0.02, 0.04, eat)), blend)
		_set_bone(sk, bmap, "RightUpperArm", Vector3(lerpf(-0.56, -1.05, eat), lerpf(0.16, 0.78, eat), lerpf(0.32, 0.56, eat)), blend)
		_set_bone(sk, bmap, "RightLowerArm", Vector3(lerpf(-1.02, -1.94, eat), 0.0, lerpf(0.36, 0.52, eat)), blend)
		_set_bone(sk, bmap, "RightHand", Vector3(0.0, 0.0, 0.0), blend)
	else:
		_set_bone(sk, bmap, "RightShoulder", Vector3(0.0, 0.0, 0.02), blend)
		_set_bone(sk, bmap, "RightUpperArm", Vector3(-0.42, 0.18, 0.34), blend)
		_set_bone(sk, bmap, "RightLowerArm", Vector3(-0.76, 0.0, 0.38), blend)
		_set_bone(sk, bmap, "RightHand", Vector3(0.10, 0.0, 0.0), blend)


func _init_audio() -> void:
	_step_player = AudioStreamPlayer.new(); _step_player.volume_db = -6.0; add_child(_step_player)
	_wav_stone = _bake_step_wav(245.0, 0.42, 54.0, 0.18)
	_wav_wood = _bake_step_wav(145.0, 0.46, 56.0, 0.06)
	_wav_bridge = _bake_step_wav(300.0, 0.38, 50.0, 0.24)
	_eat_player = AudioStreamPlayer.new(); _eat_player.volume_db = -7.0; add_child(_eat_player)
	_wav_sip = _bake_sip_wav()
	_wav_bite = _bake_bite_wav()


func _bake_step_wav(base_freq: float, noise_mix: float, decay: float, echo_amt: float) -> AudioStreamWAV:
	var sr := 22050; var count := int(sr * 0.18); var data := PackedByteArray(); data.resize(count * 2)
	var buf := PackedFloat32Array(); buf.resize(count); var lp := 0.0
	var rng := RandomNumberGenerator.new(); rng.seed = int(base_freq * 17.0)
	for i in range(count):
		var t := float(i) / float(sr); var env := exp(-t * decay)
		var tap := sin(t * TAU * base_freq * exp(-t * 14.0)) * (1.0 - noise_mix * 0.45)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.28 if base_freq > 200.0 else 0.18)
		var s := (tap + lp * noise_mix) * env * 0.62
		var ei := i - int(sr * 0.068)
		if echo_amt > 0.0 and ei >= 0: s += buf[ei] * echo_amt
		buf[i] = s
	for i in range(count):
		var iv := int(clampf(buf[i], -0.96, 0.96) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = sr; wav.stereo = false; wav.data = data
	return wav


func _bake_sip_wav() -> AudioStreamWAV:
	var sr := 22050; var count := int(sr * 0.40); var data := PackedByteArray(); data.resize(count * 2)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = 7171
	for i in range(count):
		var t := float(i) / float(sr); var w := 0.0
		if t < 0.26:
			var env := sin((t / 0.26) * PI)
			lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.22 + 0.14 * (t / 0.26))
			w = (lp * 0.52 + sin(t * TAU * lerpf(440.0, 720.0, t / 0.26)) * 0.06) * env * 0.46
		else:
			var t2 := t - 0.26
			w = sin(t2 * TAU * lerpf(280.0, 140.0, t2 / 0.14)) * exp(-t2 * 30.0) * 0.20
		var iv := int(clampf(w, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = sr; wav.stereo = false; wav.data = data
	return wav


func _bake_bite_wav() -> AudioStreamWAV:
	# Gentle crisp double-crunch bite sound for skewers, tanghulu, takoyaki & wrap
	var sr := 22050; var count := int(sr * 0.34); var data := PackedByteArray(); data.resize(count * 2)
	var rng := RandomNumberGenerator.new(); rng.seed = 8383
	for i in range(count):
		var t := float(i) / float(sr)
		var b1 := exp(-pow((t - 0.06) / 0.022, 2.0))
		var b2 := exp(-pow((t - 0.19) / 0.028, 2.0)) * 0.65
		var w := rng.randf_range(-1.0, 1.0) * (b1 + b2) * 0.42
		var iv := int(clampf(w, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = sr; wav.stereo = false; wav.data = data
	return wav


func _emit_eat_sound() -> void:
	if not _sfx_enabled or _eat_player == null: return
	_eat_player.stream = _wav_sip if (_holding_kind == "cup" or _holding_kind == "bowl") else _wav_bite
	_eat_player.pitch_scale = _rng.randf_range(0.95, 1.06)
	_eat_player.play()


func _emit_footstep_sound(strength: float, is_jump: bool) -> void:
	if not _sfx_enabled or _step_player == null: return
	match _surface_kind:
		"wood": _step_player.stream = _wav_wood
		"bridge": _step_player.stream = _wav_bridge
		_: _step_player.stream = _wav_stone
	_step_player.pitch_scale = _rng.randf_range(0.92, 1.12) * (1.15 if is_jump else 1.0)
	_step_player.volume_db = lerpf(-16.0, -5.0, clampf(strength, 0.0, 1.0))
	_step_player.play()
