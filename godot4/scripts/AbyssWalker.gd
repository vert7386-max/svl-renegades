class_name AbyssWalker
extends Node3D

# Standalone grounded Victorian underwater conservatory walker controller.
# Pure cinematic PBR (no toon shader, no outlines).
# Reuses exact biomechanical 10-point Catmull-Rom gait, A-pose-cancelled running arms,
# natural empty-handed lap seated pose, and FK lip-aligned manual sip (F).
# Holds a tall fluted crystal glass tumbler with brass rim, straw & effervescent bubbles.

signal char_changed(char_id: String)
signal drink_sipped(sips_left: int, max_sips: int, finished: bool)

const CHAR_ORDER := ["luna", "skyler", "velvet"]
const CHAR_SPECS := {
	"luna":   {"name": "Luna 露娜",     "glb": "res://assets/models/chars/luna.glb",   "height": 1.67},
	"skyler": {"name": "Skyler 斯凯勒", "glb": "res://assets/models/chars/skyler.glb", "height": 1.71},
	"velvet": {"name": "Velvet 薇薇特", "glb": "res://assets/models/chars/velvet.glb", "height": 1.65},
}

const WALK_SPEED := 2.15
const RUN_SPEED := 5.20
const MAX_SIPS := 4
const SIP_DURATION := 1.45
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

var world_pos := Vector3(0.0, 0.0, 14.5)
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
var _surface_kind := "tile" # "tile", "wood", "glass"
var _sfx_enabled := true

var is_sitting := false
var _seat_pos := Vector3.ZERO
var _seat_yaw := 0.0
var _seat_height := 0.48
var _sit_blend := 0.0

var _manual_sip_t := -1.0
var _sip_consumed := false
var _sips_left := 0
var _sip_blend := 0.0
var _holding_drink := ""
var _holding_drink_col := Color(0.24, 0.62, 0.88)
var _hand_cup_node: Node3D
var _cup_liquid_mesh: MeshInstance3D
var _cup_liquid_mat: StandardMaterial3D
var _debug_phase := -1.0
var _debug_walk_w := -1.0
var _debug_run_w := 0.0
var _debug_sip := false

var _contact_shadow: MeshInstance3D
var _step_player: AudioStreamPlayer
var _sip_player: AudioStreamPlayer
var _wav_tile: AudioStreamWAV
var _wav_wood: AudioStreamWAV
var _wav_glass: AudioStreamWAV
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
		if ap != null:
			ap.stop()
		var sk: Skeleton3D = loaded["skeleton"]
		skels[id] = sk
		bone_maps[id] = _build_bone_map(sk)
		_apply_locomotion_pose(id, 1.0, 0.0, 0.0, 0.0, 0.0)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(0.01, 0.04, 0.08, 0.50), Color(0.01, 0.04, 0.08, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.95, 0.5)
	gt.width = 64
	gt.height = 64

	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = gt
	sm.roughness = 1.0
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_contact_shadow = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.76, 0.76)
	_contact_shadow.mesh = qm
	_contact_shadow.material_override = sm
	_contact_shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_contact_shadow.position = Vector3(0.0, 0.012, 0.0)
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)

	_init_audio()
	_build_glass_tumbler_prop()
	position = world_pos


func _build_glass_tumbler_prop() -> void:
	# Tall fluted Victorian crystal tumbler with brass collar & bent glass straw
	_hand_cup_node = Node3D.new()
	_hand_cup_node.visible = false

	var glass_m := StandardMaterial3D.new()
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.albedo_color = Color(0.86, 0.96, 1.0, 0.36)
	glass_m.roughness = 0.08
	glass_m.metallic = 0.14

	var brass_m := StandardMaterial3D.new()
	brass_m.albedo_color = Color(0.86, 0.70, 0.34)
	brass_m.metallic = 0.88
	brass_m.roughness = 0.26

	_cup_liquid_mat = StandardMaterial3D.new()
	_cup_liquid_mat.albedo_color = _holding_drink_col
	_cup_liquid_mat.roughness = 0.14
	_cup_liquid_mat.metallic = 0.05
	_cup_liquid_mat.emission_enabled = true
	_cup_liquid_mat.emission = _holding_drink_col * 0.45
	_cup_liquid_mat.emission_energy_multiplier = 0.38

	# Weighted crystal foot
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.032
	bm.bottom_radius = 0.034
	bm.height = 0.018
	bm.radial_segments = 14
	base.mesh = bm
	base.material_override = brass_m
	base.position.y = -0.048
	_hand_cup_node.add_child(base)

	# Tall glass cylinder
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.038
	cm.bottom_radius = 0.031
	cm.height = 0.142
	cm.radial_segments = 16
	body.mesh = cm
	body.material_override = glass_m
	body.position.y = 0.030
	_hand_cup_node.add_child(body)

	# Brass lip collar ring
	var rim := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.036
	rm.outer_radius = 0.041
	rm.rings = 16
	rm.ring_segments = 8
	rim.mesh = rm
	rim.material_override = brass_m
	rim.position.y = 0.100
	_hand_cup_node.add_child(rim)

	# Visible glowing ocean beverage column (drops across 4 sips!)
	var liq := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.033
	lm.bottom_radius = 0.028
	lm.height = 0.115
	lm.radial_segments = 14
	liq.mesh = lm
	liq.material_override = _cup_liquid_mat
	liq.position.y = 0.022
	_hand_cup_node.add_child(liq)
	_cup_liquid_mesh = liq

	# Delicate brass drinking straw rising cleanly from center
	var straw := MeshInstance3D.new()
	var stm := CylinderMesh.new()
	stm.top_radius = 0.0036
	stm.bottom_radius = 0.0036
	stm.height = 0.17
	stm.radial_segments = 8
	straw.mesh = stm
	straw.material_override = brass_m
	straw.position = Vector3(0.010, 0.068, 0.008)
	straw.rotation_degrees = Vector3(0.0, 0.0, -10.0)
	_hand_cup_node.add_child(straw)

	add_child(_hand_cup_node)


func set_drink(drink_name: String, liquid_col: Color) -> void:
	_holding_drink = drink_name
	_holding_drink_col = liquid_col
	_sips_left = MAX_SIPS if drink_name != "" else 0
	_manual_sip_t = -1.0
	_sip_consumed = false
	if _cup_liquid_mat != null:
		_cup_liquid_mat.albedo_color = liquid_col
		_cup_liquid_mat.emission = liquid_col * 0.50
	_update_liquid_level()
	if _hand_cup_node != null:
		_hand_cup_node.visible = (drink_name != "") and (not _first_person)


func _update_liquid_level() -> void:
	if _cup_liquid_mesh == null:
		return
	var frac := clampf(float(_sips_left) / float(MAX_SIPS), 0.0, 1.0)
	_cup_liquid_mesh.visible = _sips_left > 0
	var h_scale := maxf(0.12, frac)
	_cup_liquid_mesh.scale = Vector3(1.0, h_scale, 1.0)
	_cup_liquid_mesh.position.y = -0.036 + 0.0575 * h_scale


func trigger_sip() -> bool:
	if _holding_drink == "" or _sips_left <= 0:
		return false
	if _manual_sip_t >= 0.0:
		return false
	_manual_sip_t = 0.0
	_sip_consumed = false
	return true


func get_sips_left() -> int:
	return _sips_left


func has_drink() -> bool:
	return _holding_drink != ""


func get_drink_name() -> String:
	return _holding_drink


func sit_on(seat_pos: Vector3, seat_yaw: float, seat_height: float) -> void:
	is_sitting = true
	_seat_pos = seat_pos
	_seat_yaw = seat_yaw
	_seat_height = seat_height
	world_pos = seat_pos
	facing_yaw = seat_yaw
	vel = Vector3.ZERO
	vy = 0.0
	grounded = true


func stand_up(exit_pos: Vector3) -> void:
	if not is_sitting:
		return
	is_sitting = false
	_sit_blend = 0.0
	var rig := rigs[active_id] as Node3D
	rig.rotation = Vector3(0.0, facing_yaw, 0.0)
	world_pos = exit_pos
	position = world_pos


func set_debug_pose(phase: float, walk_w: float, sip := false, run_w := 0.0) -> void:
	_debug_phase = phase
	_debug_walk_w = walk_w
	_debug_run_w = run_w
	_debug_sip = sip


func _load_pbr_character(res_path: String, target_height: float) -> Dictionary:
	var wrapper := Node3D.new()
	var packed: Resource = ResourceLoader.load(res_path)
	if packed == null or not (packed is PackedScene):
		push_warning("AbyssWalker: failed to load " + res_path)
		return {"root": wrapper, "anim": null, "skeleton": null}
	var model_root := (packed as PackedScene).instantiate() as Node3D
	wrapper.add_child(model_root)
	var aabb := GlbHelper._compute_local_aabb(model_root)
	if aabb.size.y > 0.001:
		var sf := target_height / aabb.size.y
		model_root.scale = Vector3.ONE * sf
		model_root.position.y = -aabb.position.y * sf
	_tune_pbr_recursive(model_root)
	return {
		"root": wrapper,
		"anim": GlbHelper._find_animation_player(model_root),
		"skeleton": GlbHelper._find_skeleton(model_root),
	}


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
					dup.next_pass = null
					dup.emission_enabled = false
					dup.metallic = minf(dup.metallic, 0.14)
					if dup.roughness_texture == null:
						dup.roughness = maxf(dup.roughness, 0.68)
					else:
						dup.roughness = 0.82
					dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mi.set_surface_override_material(s, dup)
	for ch in node.get_children():
		_tune_pbr_recursive(ch)


func _build_bone_map(sk: Skeleton3D) -> Dictionary:
	var m := {}
	if sk == null:
		return m
	for bname in ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]:
		var idx := sk.find_bone(bname)
		if idx >= 0:
			m[bname] = idx
	return m


func _set_bone(sk: Skeleton3D, bmap: Dictionary, bname: String, euler: Vector3, blend: float) -> void:
	if not bmap.has(bname):
		return
	var idx: int = bmap[bname]
	var cur := sk.get_bone_pose_rotation(idx)
	sk.set_bone_pose_rotation(idx, cur.slerp(Quaternion.from_euler(euler), blend))


func set_character(char_id: String) -> void:
	if not CHAR_SPECS.has(char_id):
		return
	active_id = char_id
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = (not _first_person) and (id == active_id)
	var ap: AnimationPlayer = anims.get(active_id)
	if ap != null:
		ap.stop()
	_apply_locomotion_pose(active_id, 1.0, _walk_w, _run_w, _turn_bank, _land_dip)
	char_changed.emit(active_id)


func cycle_character() -> void:
	var idx := CHAR_ORDER.find(active_id)
	set_character(CHAR_ORDER[(idx + 1) % CHAR_ORDER.size()])


func set_first_person(enabled: bool) -> void:
	_first_person = enabled
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = (not _first_person) and (id == active_id)
	if _contact_shadow != null:
		_contact_shadow.visible = not _first_person
	if _hand_cup_node != null:
		_hand_cup_node.visible = (_holding_drink != "") and (not _first_person)


func set_sfx_enabled(enabled: bool) -> void:
	_sfx_enabled = enabled


func toggle_run_cruise() -> bool:
	_is_running_latch = not _is_running_latch
	return _is_running_latch


func is_run_cruise() -> bool:
	return _is_running_latch


func get_speed() -> float:
	return Vector2(vel.x, vel.z).length()


func get_stride_bob() -> float:
	return absf(sin(_stride_phase)) * (0.032 * _walk_w + 0.068 * _run_w)


func place_at(pos: Vector3, yaw: float) -> void:
	world_pos = pos
	facing_yaw = yaw
	vel = Vector3.ZERO
	vy = 0.0
	grounded = true
	position = world_pos
	var rig: Node3D = rigs.get(active_id)
	if rig != null:
		rig.rotation = Vector3(0.0, facing_yaw, 0.0)
		rig.position = Vector3.ZERO


func step_locomotion(delta: float, input_dir: Vector3, want_run: bool, want_jump: bool, get_ground_y: Callable, resolve_xz: Callable, get_surface: Callable) -> void:
	var sip_target := 0.0
	if _holding_drink != "":
		if _debug_sip:
			sip_target = 1.0
		elif _manual_sip_t >= 0.0:
			_manual_sip_t += delta
			var p := clampf(_manual_sip_t / SIP_DURATION, 0.0, 1.0)
			if p < 0.36:
				sip_target = sin((p / 0.36) * PI * 0.5)
			elif p < 0.72:
				sip_target = 1.0
				if not _sip_consumed and p >= 0.44:
					_sip_consumed = true
					_sips_left = maxi(0, _sips_left - 1)
					_update_liquid_level()
					_emit_sip_sound()
					drink_sipped.emit(_sips_left, MAX_SIPS, _sips_left <= 0)
			else:
				sip_target = cos(((p - 0.72) / 0.28) * PI * 0.5)
			if p >= 1.0:
				_manual_sip_t = -1.0
				if _sips_left <= 0:
					_holding_drink = ""
					if _hand_cup_node != null:
						_hand_cup_node.visible = false
	_sip_blend = lerpf(_sip_blend, sip_target, clampf(delta * 14.0, 0.0, 1.0))

	if is_sitting:
		_sit_blend = lerpf(_sit_blend, 1.0, clampf(delta * 10.0, 0.0, 1.0))
		_walk_w = 0.0
		_run_w = 0.0
		vel = Vector3.ZERO
		position = _seat_pos
		var srig := rigs[active_id] as Node3D
		srig.rotation = Vector3(0.0, _seat_yaw, 0.0)
		srig.position.y = (_seat_height - 0.82) * _sit_blend
		_apply_seated_pose(active_id, delta, _sip_blend)
		_update_cup_in_right_hand(active_id, srig, true, _sip_blend)
		if _contact_shadow != null:
			_contact_shadow.visible = false
		return

	if _contact_shadow != null and not _first_person:
		_contact_shadow.visible = true

	if _debug_phase >= 0.0:
		_stride_phase = _debug_phase
		_walk_w = _debug_walk_w
		_run_w = _debug_run_w
		position = world_pos
		var drig := rigs[active_id] as Node3D
		drig.rotation = Vector3(0.0, facing_yaw, 0.0)
		_apply_locomotion_pose(active_id, 1.0, _walk_w, _run_w, 0.0, 0.0)
		drig.position.y = _compute_com_y_offset(_stride_phase, _walk_w, _run_w)
		_update_cup_in_right_hand(active_id, drig, false, _sip_blend)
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
		var target_yaw := atan2(vel.x, vel.z)
		var turn_rate := 7.2 if run_active else 9.6
		facing_yaw = lerp_angle(facing_yaw, target_yaw, clampf(delta * turn_rate, 0.0, 1.0))

	var yaw_delta := wrapf(facing_yaw - prev_yaw, -PI, PI)
	var bank_target := clampf((yaw_delta / maxf(delta, 0.001)) * 0.030 * (horiz_spd / RUN_SPEED), -0.14, 0.14)
	_turn_bank = lerpf(_turn_bank, bank_target, clampf(delta * 8.0, 0.0, 1.0))

	world_pos.x += vel.x * delta
	world_pos.z += vel.z * delta
	world_pos = resolve_xz.call(world_pos, BODY_RADIUS)
	_surface_kind = String(get_surface.call(world_pos))

	var ground_y := float(get_ground_y.call(world_pos))
	if want_jump and grounded:
		vy = JUMP_VEL
		grounded = false
		_emit_footstep_sound(0.62, true)

	if not grounded:
		vy -= GRAVITY * delta
		world_pos.y += vy * delta
		if world_pos.y <= ground_y:
			world_pos.y = ground_y
			if vy < -1.8:
				_land_dip = clampf(absf(vy) * 0.042, 0.05, 0.16)
				_emit_footstep_sound(0.92, false)
			vy = 0.0
			grounded = true
	else:
		world_pos.y = lerpf(world_pos.y, ground_y, clampf(delta * 18.0, 0.0, 1.0))
		if absf(world_pos.y - ground_y) < 0.005:
			world_pos.y = ground_y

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
			_emit_footstep_sound(lerpf(0.44, 0.92, _run_w), false)
	elif not grounded:
		_stride_phase += delta * 2.2

	position = world_pos
	var rig := rigs[active_id] as Node3D
	rig.rotation.x = 0.0
	rig.rotation.y = facing_yaw
	rig.rotation.z = -_turn_bank

	var ap: AnimationPlayer = anims.get(active_id)
	if ap != null and ap.is_playing():
		ap.stop()
	_apply_locomotion_pose(active_id, delta, _walk_w, _run_w, _turn_bank, _land_dip)

	var com_y := _compute_com_y_offset(_stride_phase, _walk_w, _run_w) if grounded else 0.0
	rig.position.y = com_y - _land_dip * 0.42
	_update_cup_in_right_hand(active_id, rig, false, _sip_blend)
	if _contact_shadow != null:
		var height_above := maxf(0.0, world_pos.y - ground_y)
		var sc := lerpf(1.0, 0.65, clampf(height_above / 1.4, 0.0, 1.0))
		_contact_shadow.position.y = ground_y - world_pos.y + 0.012
		_contact_shadow.scale = Vector3(sc, sc, sc)


func _update_cup_in_right_hand(char_id: String, rig: Node3D, seated: bool, sip_tilt := 0.0) -> void:
	if _hand_cup_node == null or _holding_drink == "" or _first_person:
		return
	var sk: Skeleton3D = skels.get(char_id)
	var bmap: Dictionary = bone_maps.get(char_id, {})
	if sk == null or not bmap.has("RightHand"):
		return
	var h_idx: int = bmap["RightHand"]
	var bone_xform := sk.global_transform * sk.get_bone_global_pose(h_idx)
	_hand_cup_node.global_position = bone_xform.origin + Vector3(0.0, 0.020 if seated else 0.010, 0.0)
	_hand_cup_node.rotation = Vector3(-0.42 * sip_tilt, rig.rotation.y, 0.0)


func _sample_cyclic_deg(tbl: Array, u: float) -> float:
	var n: int = tbl.size()
	var x: float = fposmod(u, 1.0) * float(n)
	var i1: int = int(floorf(x)) % n
	var t: float = x - floorf(x)
	var i0: int = (i1 - 1 + n) % n
	var i2: int = (i1 + 1) % n
	var i3: int = (i1 + 2) % n
	var p0: float = float(tbl[i0])
	var p1: float = float(tbl[i1])
	var p2: float = float(tbl[i2])
	var p3: float = float(tbl[i3])
	var t2: float = t * t
	var t3: float = t2 * t
	var val: float = 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
	return deg_to_rad(val)


func _compute_com_y_offset(phase: float, w_w: float, r_w: float) -> float:
	var u_l := fposmod(phase / TAU, 1.0)
	var u_r := fposmod(u_l + 0.5, 1.0)
	var move_total := clampf(w_w + r_w, 0.0, 1.0)
	if move_total < 0.001:
		return 0.0
	var norm_w := w_w / move_total
	var norm_r := r_w / move_total
	var lh := _sample_cyclic_deg(WALK_HIP_DEG, u_l) * norm_w + _sample_cyclic_deg(RUN_HIP_DEG, u_l) * norm_r
	var lk := _sample_cyclic_deg(WALK_KNEE_DEG, u_l) * norm_w + _sample_cyclic_deg(RUN_KNEE_DEG, u_l) * norm_r
	var rh := _sample_cyclic_deg(WALK_HIP_DEG, u_r) * norm_w + _sample_cyclic_deg(RUN_HIP_DEG, u_r) * norm_r
	var rk := _sample_cyclic_deg(WALK_KNEE_DEG, u_r) * norm_w + _sample_cyclic_deg(RUN_KNEE_DEG, u_r) * norm_r
	var reach_l := 0.40 * cos(-lh) + 0.40 * cos(-lh + lk)
	var reach_r := 0.40 * cos(-rh) + 0.40 * cos(-rh + rk)
	var stance_drop := (maxf(reach_l, reach_r) - 0.80) * move_total
	var float_env := maxf(0.0, sin((u_l - 0.28) * TAU * 2.0))
	return clampf(stance_drop, -0.10, 0.01) + float_env * 0.068 * r_w


func _apply_locomotion_pose(char_id: String, delta: float, w_w: float, r_w: float, bank: float, dip: float) -> void:
	var sk: Skeleton3D = skels.get(char_id)
	if sk == null:
		return
	var bmap: Dictionary = bone_maps.get(char_id, {})
	var blend := clampf(delta * 16.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var breath := sin(t * 2.05)
	var idle_w := maxf(0.0, 1.0 - w_w - r_w)
	var idle_sway := sin(t * 0.72) * idle_w
	var air_w := 0.0 if grounded else 1.0
	var sip := _sip_blend
	var move_total := clampf(w_w + r_w, 0.0, 1.0)
	var norm_w := w_w / maxf(move_total, 0.0001)
	var norm_r := r_w / maxf(move_total, 0.0001)

	var u_l := fposmod(_stride_phase / TAU, 1.0)
	var u_r := fposmod(u_l + 0.5, 1.0)

	var l_hip := (_sample_cyclic_deg(WALK_HIP_DEG, u_l) * norm_w + _sample_cyclic_deg(RUN_HIP_DEG, u_l) * norm_r) * move_total
	var r_hip := (_sample_cyclic_deg(WALK_HIP_DEG, u_r) * norm_w + _sample_cyclic_deg(RUN_HIP_DEG, u_r) * norm_r) * move_total
	var l_knee := (_sample_cyclic_deg(WALK_KNEE_DEG, u_l) * norm_w + _sample_cyclic_deg(RUN_KNEE_DEG, u_l) * norm_r) * move_total
	var r_knee := (_sample_cyclic_deg(WALK_KNEE_DEG, u_r) * norm_w + _sample_cyclic_deg(RUN_KNEE_DEG, u_r) * norm_r) * move_total
	var l_ank := (_sample_cyclic_deg(WALK_ANKLE_DEG, u_l) * norm_w + _sample_cyclic_deg(RUN_ANKLE_DEG, u_l) * norm_r) * move_total
	var r_ank := (_sample_cyclic_deg(WALK_ANKLE_DEG, u_r) * norm_w + _sample_cyclic_deg(RUN_ANKLE_DEG, u_r) * norm_r) * move_total

	var l_arm_drv := (_sample_cyclic_deg(WALK_ARM_DEG, u_l - 0.03) * norm_w + _sample_cyclic_deg(RUN_ARM_DEG, u_l - 0.03) * norm_r) * move_total
	var r_arm_drv := (_sample_cyclic_deg(WALK_ARM_DEG, u_r - 0.03) * norm_w + _sample_cyclic_deg(RUN_ARM_DEG, u_r - 0.03) * norm_r) * move_total
	var l_elb_drv := (_sample_cyclic_deg(WALK_ELBOW_DEG, u_l - 0.05) * norm_w + _sample_cyclic_deg(RUN_ELBOW_DEG, u_l - 0.05) * norm_r) * move_total
	var r_elb_drv := (_sample_cyclic_deg(WALK_ELBOW_DEG, u_r - 0.05) * norm_w + _sample_cyclic_deg(RUN_ELBOW_DEG, u_r - 0.05) * norm_r) * move_total

	var hold_r := 1.0 if (_holding_drink != "") else 0.0
	var l_arm_x := -l_arm_drv - 0.25 * air_w
	var r_arm_base_x := lerpf(-r_arm_drv - 0.25 * air_w, -0.60, hold_r * (1.0 - r_w * 0.35))
	var r_arm_x := lerpf(r_arm_base_x, -1.05, sip)

	var l_elb := -0.10 * idle_w - l_elb_drv
	var r_elb_base := lerpf(-0.10 * idle_w - r_elb_drv, -1.28, hold_r * (1.0 - r_w * 0.35))
	var r_elb := lerpf(r_elb_base, -1.95, sip)

	var l_fwd_frac := clampf(l_arm_drv / 0.85, 0.0, 1.0)
	var r_fwd_frac := clampf(r_arm_drv / 0.85, 0.0, 1.0)
	var l_arm_y := -(0.06 * w_w + 0.14 * r_w) * l_fwd_frac
	var r_arm_y := lerpf((0.06 * w_w + 0.14 * r_w) * r_fwd_frac, 0.80, sip)
	var l_arm_z := -0.14 - breath * 0.008 - 0.14 * w_w - 0.22 * r_w + 0.04 * air_w
	var r_arm_z_base := 0.14 + breath * 0.008 + 0.14 * w_w + 0.22 * r_w - 0.04 * air_w
	var r_arm_z := lerpf(lerpf(r_arm_z_base, 0.34, hold_r * (1.0 - r_w * 0.35)), 0.58, sip)
	var l_elb_z := -0.06 - 0.28 * w_w - 0.40 * r_w
	var r_elb_z := lerpf(lerpf(0.06 + 0.28 * w_w + 0.40 * r_w, 0.44, hold_r * (1.0 - r_w * 0.35)), 0.52, sip)

	var c_phase := cos(u_l * TAU)
	var s_phase := sin(u_l * TAU)
	var hip_yaw := -c_phase * (0.075 * w_w + 0.14 * r_w)
	var hip_roll := s_phase * (0.038 * w_w + 0.048 * r_w) + idle_sway * 0.020
	var torso_lean := 0.04 * w_w + 0.16 * r_w + dip * 0.65

	_set_bone(sk, bmap, "LeftShoulder", Vector3(0.0, c_phase * (0.032 * w_w + 0.065 * r_w), -0.02), blend)
	_set_bone(sk, bmap, "RightShoulder", Vector3(-0.10 * sip, lerpf(-c_phase * (0.032 * w_w + 0.065 * r_w), -0.15, sip), lerpf(0.02, 0.04, sip)), blend)
	_set_bone(sk, bmap, "LeftUpperArm", Vector3(l_arm_x, l_arm_y, l_arm_z), blend)
	_set_bone(sk, bmap, "RightUpperArm", Vector3(r_arm_x, r_arm_y, r_arm_z), blend)
	_set_bone(sk, bmap, "LeftLowerArm", Vector3(l_elb, 0.0, l_elb_z), blend)
	_set_bone(sk, bmap, "RightLowerArm", Vector3(r_elb, 0.0, r_elb_z), blend)
	_set_bone(sk, bmap, "LeftHand", Vector3(0.10 * sin((u_l - 0.12) * TAU) * move_total - 0.14 * r_w, 0.0, -0.03), blend)
	_set_bone(sk, bmap, "RightHand", Vector3(0.10 * sin((u_r - 0.12) * TAU) * move_total - 0.14 * r_w, 0.0, 0.03), blend)

	_set_bone(sk, bmap, "Hips", Vector3(torso_lean * 0.18, hip_yaw, hip_roll), blend)
	_set_bone(sk, bmap, "Spine", Vector3(breath * 0.012 + torso_lean * 0.48 - 0.02 * sip, -hip_yaw * 0.85, -hip_roll * 0.50 + bank * 0.38), blend)
	_set_bone(sk, bmap, "Chest", Vector3(breath * 0.014 + torso_lean * 0.34 - 0.02 * sip, -hip_yaw * 0.72, -hip_roll * 0.30), blend)
	_set_bone(sk, bmap, "Neck", Vector3(-torso_lean * 0.52 - breath * 0.008 - 0.06 * sip, hip_yaw * 0.40, 0.0), blend)
	_set_bone(sk, bmap, "Head", Vector3(-torso_lean * 0.44 - breath * 0.008 - 0.08 * sip, hip_yaw * 0.25 + idle_sway * 0.035, 0.0), blend)

	_set_bone(sk, bmap, "LeftUpperLeg", Vector3(-l_hip - 0.32 * air_w, 0.0, 0.02 * idle_sway), blend)
	_set_bone(sk, bmap, "LeftLowerLeg", Vector3(l_knee + dip * 1.10 + 0.42 * air_w, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "LeftFoot", Vector3(l_ank, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightUpperLeg", Vector3(-r_hip - 0.14 * air_w, 0.0, -0.02 * idle_sway), blend)
	_set_bone(sk, bmap, "RightLowerLeg", Vector3(r_knee + dip * 1.10 + 0.24 * air_w, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightFoot", Vector3(r_ank, 0.0, 0.0), blend)


func _apply_seated_pose(char_id: String, delta: float, sip: float) -> void:
	var sk: Skeleton3D = skels.get(char_id)
	if sk == null:
		return
	var bmap: Dictionary = bone_maps.get(char_id, {})
	var blend := clampf(delta * 10.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var breath := sin(t * 1.9)
	var has_cup := (_holding_drink != "")

	_set_bone(sk, bmap, "Hips", Vector3(-0.02, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Spine", Vector3(0.02 + breath * 0.012, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Chest", Vector3(0.02 + breath * 0.012, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Neck", Vector3(-0.03 - 0.06 * sip, sin(t * 0.45) * 0.05, 0.0), blend)
	_set_bone(sk, bmap, "Head", Vector3(-0.03 - 0.08 * sip, sin(t * 0.45) * 0.07, 0.0), blend)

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
	if has_cup:
		_set_bone(sk, bmap, "RightShoulder", Vector3(-0.10 * sip, -0.15 * sip, lerpf(0.02, 0.04, sip)), blend)
		_set_bone(sk, bmap, "RightUpperArm", Vector3(lerpf(-0.56, -1.05, sip), lerpf(0.16, 0.80, sip), lerpf(0.32, 0.58, sip)), blend)
		_set_bone(sk, bmap, "RightLowerArm", Vector3(lerpf(-1.02, -1.95, sip), 0.0, lerpf(0.36, 0.52, sip)), blend)
		_set_bone(sk, bmap, "RightHand", Vector3(0.0, 0.0, 0.0), blend)
	else:
		_set_bone(sk, bmap, "RightShoulder", Vector3(0.0, 0.0, 0.02), blend)
		_set_bone(sk, bmap, "RightUpperArm", Vector3(-0.42, 0.18, 0.34), blend)
		_set_bone(sk, bmap, "RightLowerArm", Vector3(-0.76, 0.0, 0.38), blend)
		_set_bone(sk, bmap, "RightHand", Vector3(0.10, 0.0, 0.0), blend)


func _init_audio() -> void:
	_step_player = AudioStreamPlayer.new()
	_step_player.volume_db = -5.5
	add_child(_step_player)
	_wav_tile = _bake_step_wav(280.0, 0.44, 52.0, 0.24)
	_wav_wood = _bake_step_wav(145.0, 0.48, 56.0, 0.06)
	_wav_glass = _bake_step_wav(380.0, 0.30, 62.0, 0.32)
	_sip_player = AudioStreamPlayer.new()
	_sip_player.volume_db = -6.5
	add_child(_sip_player)
	_wav_sip = _bake_sip_wav()


func _bake_step_wav(base_freq: float, noise_mix: float, decay: float, echo_amt: float) -> AudioStreamWAV:
	var sr := 22050
	var count := int(sr * 0.18)
	var data := PackedByteArray()
	data.resize(count * 2)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(base_freq * 13.0)
	for i in range(count):
		var t := float(i) / float(sr)
		var env := exp(-t * decay)
		var tap := sin(t * TAU * base_freq * exp(-t * 14.0)) * (1.0 - noise_mix * 0.45)
		var rn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, rn, 0.30 if base_freq > 220.0 else 0.18)
		var s := (tap + lp * noise_mix) * env * 0.65
		var echo_i := i - int(sr * 0.068)
		if echo_amt > 0.0 and echo_i >= 0:
			s += buf[echo_i] * echo_amt
		buf[i] = s
	for i in range(count):
		var iv := int(clampf(buf[i], -0.96, 0.96) * 32767.0)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav


func _bake_sip_wav() -> AudioStreamWAV:
	var sr := 22050
	var count := int(sr * 0.42)
	var data := PackedByteArray()
	data.resize(count * 2)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 6262
	for i in range(count):
		var t := float(i) / float(sr)
		var w := 0.0
		if t < 0.28:
			var env := sin((t / 0.28) * PI)
			var n := rng.randf_range(-1.0, 1.0)
			lp = lerpf(lp, n, 0.22 + 0.14 * (t / 0.28))
			w = (lp * 0.56 + sin(t * TAU * lerpf(460.0, 790.0, t / 0.28)) * 0.08) * env * 0.52
		else:
			var t2 := t - 0.28
			w = sin(t2 * TAU * lerpf(310.0, 140.0, t2 / 0.14)) * exp(-t2 * 30.0) * 0.24
		var iv := int(clampf(w, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav


func _emit_sip_sound() -> void:
	if _sfx_enabled and _sip_player != null and _wav_sip != null:
		_sip_player.stream = _wav_sip
		_sip_player.pitch_scale = _rng.randf_range(0.96, 1.05)
		_sip_player.play()


func _emit_footstep_sound(strength: float, is_jump: bool) -> void:
	if not _sfx_enabled or _step_player == null:
		return
	match _surface_kind:
		"wood":
			_step_player.stream = _wav_wood
		"glass":
			_step_player.stream = _wav_glass
		_:
			_step_player.stream = _wav_tile
	var p := _rng.randf_range(0.92, 1.12)
	if is_jump:
		p *= 1.15
	_step_player.pitch_scale = p
	_step_player.volume_db = lerpf(-16.0, -4.0, clampf(strength, 0.0, 1.0))
	_step_player.play()
