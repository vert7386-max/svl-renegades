class_name CastleWalker
extends Node3D

# Standalone grounded Gothic manor walker controller.
# Pure dark oil-painting PBR (no toon shader, no outlines).
# Reuses exact biomechanical gait & A-pose-cancelled running arms.
# Holds a gilded/silver gothic chalice with visible wine liquid drop on manual sip (F).

signal char_changed(char_id: String)
signal drink_sipped(sips_left: int, max_sips: int, finished: bool)
signal ladder_rung_step()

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

# Published human sagittal-plane gait tables (10 samples: 0%, 10%, ..., 90% cycle; 0% = Heel/Foot Strike).
# Conventions: Hip(+fwd), Knee(+back), Ankle(+toes down / -toes up), Arm(+fwd), Elbow(+bend fwd).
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

var world_pos := Vector3(0.0, 0.20, 4.9)
var vel := Vector3.ZERO
var vy := 0.0
var grounded := true
var facing_yaw := PI

var _stride_phase := 0.0
var _walk_w := 0.0
var _run_w := 0.0
var _turn_bank := 0.0
var _land_dip := 0.0
var _prev_sin := 0.0
var _is_running_latch := false
var _first_person := false
var _surface_kind := "stone" # "stone", "carpet", "wet_stone"
var _sfx_enabled := true

# Seated / sleeping / climbing / chalice-sipping state
var speed_mult := 1.0
var is_sitting := false
var is_sleeping := false
var is_climbing := false
var climb_ladder: Dictionary = {}
var climb_phase := 0.0
var _climb_prev_rung := -999
var _ladder_dismount_cd := 0.0
var _bed_pos := Vector3.ZERO
var _bed_yaw := 0.0
var _seat_pos := Vector3.ZERO
var _seat_yaw := 0.0
var _seat_height := 0.50
var _sit_blend := 0.0
var _manual_sip_t := -1.0
var _sip_consumed := false
var _sips_left := 0
var _sip_blend := 0.0
var _holding_drink := ""
var _holding_drink_col := Color(0.56, 0.07, 0.14)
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
var _wav_stone: AudioStreamWAV
var _wav_carpet: AudioStreamWAV
var _wav_wet_stone: AudioStreamWAV
var _wav_sip: AudioStreamWAV
var _rng := RandomNumberGenerator.new()

var demo_mode := ""
var demo_dir := Vector3(0.0, 0.0, -1.0)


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
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(0.02, 0.01, 0.03, 0.56))
	grad.set_offset(1, 1.0)
	grad.set_color(1, Color(0.02, 0.01, 0.03, 0.0))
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
	qm.size = Vector2(0.78, 0.78)
	_contact_shadow.mesh = qm
	_contact_shadow.material_override = sm
	_contact_shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_contact_shadow.position = Vector3(0.0, 0.012, 0.0)
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)

	_init_audio()
	_build_chalice_prop()
	position = world_pos


func _build_chalice_prop() -> void:
	# Ornate silver & gold gothic wine chalice held by stem
	_hand_cup_node = Node3D.new()
	_hand_cup_node.visible = false

	var silver_m := StandardMaterial3D.new()
	silver_m.albedo_color = Color(0.84, 0.82, 0.80)
	silver_m.metallic = 0.86
	silver_m.roughness = 0.24

	var gold_m := StandardMaterial3D.new()
	gold_m.albedo_color = Color(0.86, 0.68, 0.34)
	gold_m.metallic = 0.88
	gold_m.roughness = 0.28

	_cup_liquid_mat = StandardMaterial3D.new()
	_cup_liquid_mat.albedo_color = _holding_drink_col
	_cup_liquid_mat.roughness = 0.12
	_cup_liquid_mat.metallic = 0.08
	_cup_liquid_mat.emission_enabled = true
	_cup_liquid_mat.emission = Color(0.45, 0.05, 0.08)
	_cup_liquid_mat.emission_energy_multiplier = 0.28

	# Base
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.012
	bm.bottom_radius = 0.036
	bm.height = 0.022
	bm.radial_segments = 14
	base.mesh = bm
	base.material_override = silver_m
	base.position.y = -0.056
	_hand_cup_node.add_child(base)

	# Slender stem with gilded center knop
	var stem := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.007
	sm.bottom_radius = 0.007
	sm.height = 0.072
	sm.radial_segments = 10
	stem.mesh = sm
	stem.material_override = silver_m
	stem.position.y = -0.012
	_hand_cup_node.add_child(stem)

	var knop := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.013
	km.height = 0.020
	km.radial_segments = 12
	knop.mesh = km
	knop.material_override = gold_m
	knop.position.y = -0.010
	_hand_cup_node.add_child(knop)

	# Flared goblet bowl
	var bowl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.044
	cm.bottom_radius = 0.022
	cm.height = 0.072
	cm.radial_segments = 16
	bowl.mesh = cm
	bowl.material_override = silver_m
	bowl.position.y = 0.056
	_hand_cup_node.add_child(bowl)

	# Gold lip rim
	var rim := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.041
	rm.outer_radius = 0.046
	rm.rings = 16
	rm.ring_segments = 8
	rim.mesh = rm
	rim.material_override = gold_m
	rim.position.y = 0.092
	_hand_cup_node.add_child(rim)

	# Deep ruby wine liquid disc (drops across 4 sips)
	var liq := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.040
	lm.bottom_radius = 0.036
	lm.height = 0.008
	lm.radial_segments = 14
	liq.mesh = lm
	liq.material_override = _cup_liquid_mat
	liq.position.y = 0.088
	_hand_cup_node.add_child(liq)
	_cup_liquid_mesh = liq

	add_child(_hand_cup_node)


func set_drink(drink_name: String, liquid_col: Color) -> void:
	_holding_drink = drink_name
	_holding_drink_col = liquid_col
	_sips_left = MAX_SIPS if drink_name != "" else 0
	_manual_sip_t = -1.0
	_sip_consumed = false
	if _cup_liquid_mat != null:
		_cup_liquid_mat.albedo_color = liquid_col
		_cup_liquid_mat.emission = liquid_col * 0.55
	_update_liquid_level()
	if _hand_cup_node != null:
		_hand_cup_node.visible = (drink_name != "") and (not _first_person)


func _update_liquid_level() -> void:
	if _cup_liquid_mesh == null:
		return
	var frac := clampf(float(_sips_left) / float(MAX_SIPS), 0.0, 1.0)
	_cup_liquid_mesh.visible = _sips_left > 0
	_cup_liquid_mesh.position.y = lerpf(0.032, 0.088, frac)
	var r := lerpf(0.58, 1.0, frac)
	_cup_liquid_mesh.scale = Vector3(r, 1.0, r)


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
	world_pos = Vector3(seat_pos.x, seat_pos.y, seat_pos.z)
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


func lie_on_bed(bed_pos: Vector3, head_yaw: float) -> void:
	is_sitting = false
	is_sleeping = true
	_bed_pos = bed_pos
	_bed_yaw = head_yaw
	world_pos = bed_pos
	facing_yaw = head_yaw
	vel = Vector3.ZERO
	vy = 0.0
	grounded = true
	position = bed_pos
	if _hand_cup_node != null:
		_hand_cup_node.visible = false
	if _contact_shadow != null:
		_contact_shadow.visible = false


func wake_up(exit_pos: Vector3) -> void:
	if not is_sleeping:
		return
	is_sleeping = false
	var rig := rigs[active_id] as Node3D
	rig.rotation = Vector3(0.0, facing_yaw, 0.0)
	rig.position = Vector3.ZERO
	world_pos = exit_pos
	position = exit_pos
	if _hand_cup_node != null and _holding_drink != "" and not _first_person:
		_hand_cup_node.visible = true
	if _contact_shadow != null and not _first_person:
		_contact_shadow.visible = true


func set_debug_pose(phase: float, walk_w: float, sip := false, run_w := 0.0) -> void:
	_debug_phase = phase
	_debug_walk_w = walk_w
	_debug_run_w = run_w
	_debug_sip = sip


func _load_pbr_character(res_path: String, target_height: float) -> Dictionary:
	var wrapper := Node3D.new()
	var packed: Resource = ResourceLoader.load(res_path)
	if packed == null or not (packed is PackedScene):
		push_warning("CastleWalker: failed to load " + res_path)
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


func set_surface(kind: String) -> void:
	_surface_kind = kind


func set_sfx_enabled(enabled: bool) -> void:
	_sfx_enabled = enabled


func toggle_run_cruise() -> bool:
	_is_running_latch = not _is_running_latch
	return _is_running_latch


func is_run_cruise() -> bool:
	return _is_running_latch


func get_char_label() -> String:
	return CHAR_SPECS[active_id]["name"]


func get_speed() -> float:
	return Vector2(vel.x, vel.z).length()


func get_stride_bob() -> float:
	return absf(sin(_stride_phase)) * (0.032 * _walk_w + 0.068 * _run_w)


func can_auto_mount_ladder() -> bool:
	return _ladder_dismount_cd <= 0.0 and not is_climbing and not is_sitting and not is_sleeping


func mount_ladder(lad: Dictionary, start_y: float) -> void:
	is_sitting = false
	is_sleeping = false
	is_climbing = true
	climb_ladder = lad
	var cxz: Vector2 = lad["climb_xz"]
	var by := float(lad["bottom_y"])
	var ty := float(lad["top_y"])
	world_pos = Vector3(cxz.x, clampf(start_y, by, ty), cxz.y)
	facing_yaw = float(lad["face_yaw"])
	vel = Vector3.ZERO
	vy = 0.0
	grounded = false
	position = world_pos
	_climb_prev_rung = int(floorf(world_pos.y / 0.36))
	if _contact_shadow != null: _contact_shadow.visible = false


func dismount_ladder(exit_pos: Vector3, exit_yaw: float, initial_vy := 0.0) -> void:
	if not is_climbing:
		return
	is_climbing = false
	climb_ladder = {}
	_ladder_dismount_cd = 0.55
	world_pos = exit_pos
	facing_yaw = exit_yaw
	vel = Vector3.ZERO
	vy = initial_vy
	grounded = absf(initial_vy) < 0.01
	position = world_pos
	var rig := rigs[active_id] as Node3D
	if rig != null:
		rig.rotation = Vector3(0.0, facing_yaw, 0.0)
		rig.position = Vector3.ZERO
	if _contact_shadow != null and not _first_person: _contact_shadow.visible = true


func place_at(pos: Vector3, yaw: float) -> void:
	is_climbing = false
	climb_ladder = {}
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


func step_locomotion(delta: float, input_dir: Vector3, want_run: bool, want_jump: bool, get_ground_y: Callable, resolve_xz: Callable, get_surface: Callable, climb_axis := 0.0) -> void:
	_ladder_dismount_cd = maxf(0.0, _ladder_dismount_cd - delta)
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

	if is_sleeping:
		_walk_w = 0.0
		_run_w = 0.0
		vel = Vector3.ZERO
		position = _bed_pos
		var brig := rigs[active_id] as Node3D
		brig.rotation = Vector3(-PI * 0.5, _bed_yaw, 0.0)
		brig.position = Vector3(0.0, 0.02, 0.0)
		_apply_sleeping_pose(active_id, delta)
		if _contact_shadow != null:
			_contact_shadow.visible = false
		return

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

	if is_climbing and not climb_ladder.is_empty():
		var cxz: Vector2 = climb_ladder["climb_xz"]
		var by := float(climb_ladder["bottom_y"])
		var ty := float(climb_ladder["top_y"])
		var run_c := want_run or _is_running_latch
		var cspd := (4.15 if run_c else 2.75) * speed_mult
		if climb_axis < -0.1:
			cspd = (4.55 if run_c else 2.95) * speed_mult
		world_pos.x = cxz.x
		world_pos.z = cxz.y
		facing_yaw = float(climb_ladder["face_yaw"])
		var dy := climb_axis * cspd * delta
		world_pos.y += dy
		vel = Vector3(0.0, climb_axis * cspd, 0.0)
		_walk_w = 0.0; _run_w = 0.0
		if absf(climb_axis) > 0.1:
			climb_phase += climb_axis * cspd * delta * 6.5
			var rung_i := int(floorf(world_pos.y / 0.36))
			if rung_i != _climb_prev_rung:
				_climb_prev_rung = rung_i
				ladder_rung_step.emit()
		if world_pos.y >= ty + 0.06 and climb_axis > 0.1:
			dismount_ladder(climb_ladder["top_exit"], float(climb_ladder["top_exit_yaw"]), 0.0)
			return
		if world_pos.y <= by - 0.06 and climb_axis < -0.1:
			dismount_ladder(climb_ladder["bot_exit"], float(climb_ladder["bot_exit_yaw"]), 0.0)
			return
		if want_jump:
			var dd: Vector3 = climb_ladder["dismount_dir"]
			dismount_ladder(world_pos + dd * 0.72, facing_yaw + PI, 1.5)
			return
		world_pos.y = clampf(world_pos.y, by, ty)
		position = world_pos
		var crig := rigs[active_id] as Node3D
		crig.rotation = Vector3(0.0, facing_yaw, 0.0)
		crig.position = Vector3.ZERO
		_apply_climbing_pose(active_id, delta, climb_phase)
		return

	if _contact_shadow != null and not _first_person:
		_contact_shadow.visible = true

	if _debug_phase >= 0.0:
		_stride_phase = _debug_phase
		_walk_w = _debug_walk_w
		_run_w = _debug_run_w
		position = world_pos
		var drig := rigs[active_id] as Node3D
		drig.rotation.y = facing_yaw
		drig.rotation.z = 0.0
		_apply_locomotion_pose(active_id, 1.0, _walk_w, _run_w, 0.0, 0.0)
		drig.position.y = _compute_com_y_offset(_stride_phase, _walk_w, _run_w)
		_update_cup_in_right_hand(active_id, drig, false, _sip_blend)
		return

	if demo_mode == "walk":
		input_dir = demo_dir
		want_run = false
	elif demo_mode == "run":
		input_dir = demo_dir
		want_run = true

	var moving := input_dir.length_squared() > 0.002
	var run_active := want_run or _is_running_latch
	var target_spd := ((RUN_SPEED if run_active else WALK_SPEED) * speed_mult) if moving else 0.0
	var target_vel := (input_dir.normalized() * target_spd) if moving else Vector3.ZERO

	var accel := ((16.5 if run_active else 12.5) * maxf(1.0, speed_mult)) if moving else 15.0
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
		# Real stride lengths: ~1.56m/cycle walk (0.78m/step), ~2.30m/cycle run (1.15m/step)
		var rad_per_m := lerpf(TAU / 1.56, TAU / 2.30, _run_w)
		var prev_u := fposmod(_stride_phase / TAU, 1.0)
		_stride_phase += horiz_spd * delta * rad_per_m
		var cur_u := fposmod(_stride_phase / TAU, 1.0)
		# Trigger footstep SFX right at actual heel/foot strike (u = 0.0 Left, u = 0.5 Right)!
		if (prev_u > 0.75 and cur_u < 0.25) or (prev_u < 0.5 and cur_u >= 0.5):
			var amp := lerpf(0.45, 0.94, _run_w)
			_emit_footstep_sound(amp, false)
	elif not grounded:
		_stride_phase += delta * 2.2

	position = world_pos
	var rig := rigs[active_id] as Node3D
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
	_hand_cup_node.rotation = Vector3(-0.48 * sip_tilt, rig.rotation.y, 0.0)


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
	# Smooth Catmull-Rom cubic interpolation for organic human acceleration/deceleration
	var t2: float = t * t
	var t3: float = t2 * t
	var val: float = 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
	return deg_to_rad(val)


func _compute_com_y_offset(phase: float, w_w: float, r_w: float) -> float:
	# Floor-pinning vertical COM curve derived from real stance leg geometry!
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
	# Scaled thigh/shin lengths (~0.40m each -> 0.80m total); negative hip flex - knee back
	var reach_l := 0.40 * cos(-lh) + 0.40 * cos(-lh + lk)
	var reach_r := 0.40 * cos(-rh) + 0.40 * cos(-rh + rk)
	var stance_drop := (maxf(reach_l, reach_r) - 0.80) * move_total
	# Add soft aerial float lift during run's flight phase (u ~ 0.42 & 0.92)!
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

	# 1. Sample true biomechanical cyclic curves (Left = u_l, Right = u_r = u_l + 0.5)
	var l_hip := (_sample_cyclic_deg(WALK_HIP_DEG, u_l) * norm_w + _sample_cyclic_deg(RUN_HIP_DEG, u_l) * norm_r) * move_total
	var r_hip := (_sample_cyclic_deg(WALK_HIP_DEG, u_r) * norm_w + _sample_cyclic_deg(RUN_HIP_DEG, u_r) * norm_r) * move_total
	var l_knee := (_sample_cyclic_deg(WALK_KNEE_DEG, u_l) * norm_w + _sample_cyclic_deg(RUN_KNEE_DEG, u_l) * norm_r) * move_total
	var r_knee := (_sample_cyclic_deg(WALK_KNEE_DEG, u_r) * norm_w + _sample_cyclic_deg(RUN_KNEE_DEG, u_r) * norm_r) * move_total
	var l_ank := (_sample_cyclic_deg(WALK_ANKLE_DEG, u_l) * norm_w + _sample_cyclic_deg(RUN_ANKLE_DEG, u_l) * norm_r) * move_total
	var r_ank := (_sample_cyclic_deg(WALK_ANKLE_DEG, u_r) * norm_w + _sample_cyclic_deg(RUN_ANKLE_DEG, u_r) * norm_r) * move_total

	# Arms slightly trail pelvis (~3% cycle lag) for organic overlapping inertia!
	var l_arm_drv := (_sample_cyclic_deg(WALK_ARM_DEG, u_l - 0.03) * norm_w + _sample_cyclic_deg(RUN_ARM_DEG, u_l - 0.03) * norm_r) * move_total
	var r_arm_drv := (_sample_cyclic_deg(WALK_ARM_DEG, u_r - 0.03) * norm_w + _sample_cyclic_deg(RUN_ARM_DEG, u_r - 0.03) * norm_r) * move_total
	var l_elb_drv := (_sample_cyclic_deg(WALK_ELBOW_DEG, u_l - 0.05) * norm_w + _sample_cyclic_deg(RUN_ELBOW_DEG, u_l - 0.05) * norm_r) * move_total
	var r_elb_drv := (_sample_cyclic_deg(WALK_ELBOW_DEG, u_r - 0.05) * norm_w + _sample_cyclic_deg(RUN_ELBOW_DEG, u_r - 0.05) * norm_r) * move_total

	# 2. Arms: A-pose (~29 deg) cancelled on Z FIRST in YXZ Euler order!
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

	# 3. Pelvis & Spine Counter-Rotation (SIGN FIXED: -Y moves LEFT hip +X FORWARD +Z!)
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
	# Soft trailing wrist lag (~5% behind forearm)
	_set_bone(sk, bmap, "LeftHand", Vector3(0.10 * sin((u_l - 0.12) * TAU) * move_total - 0.14 * r_w, 0.0, -0.03), blend)
	_set_bone(sk, bmap, "RightHand", Vector3(0.10 * sin((u_r - 0.12) * TAU) * move_total - 0.14 * r_w, 0.0, 0.03), blend)

	_set_bone(sk, bmap, "Hips", Vector3(torso_lean * 0.18, hip_yaw, hip_roll), blend)
	_set_bone(sk, bmap, "Spine", Vector3(breath * 0.012 + torso_lean * 0.48 - 0.02 * sip, -hip_yaw * 0.85, -hip_roll * 0.50 + bank * 0.38), blend)
	_set_bone(sk, bmap, "Chest", Vector3(breath * 0.014 + torso_lean * 0.34 - 0.02 * sip, -hip_yaw * 0.72, -hip_roll * 0.30), blend)
	_set_bone(sk, bmap, "Neck", Vector3(-torso_lean * 0.52 - breath * 0.008 - 0.06 * sip, hip_yaw * 0.40, 0.0), blend)
	_set_bone(sk, bmap, "Head", Vector3(-torso_lean * 0.44 - breath * 0.008 - 0.08 * sip, hip_yaw * 0.25 + idle_sway * 0.035, 0.0), blend)

	# 4. Legs (Right-hand rule verified: -X swings thigh forward, +X bends knee back, +X tilts toes down!)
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

	# Natural relaxed knees & flat grounded ankles (slight inward tuck, no awkward stiff hover!)
	_set_bone(sk, bmap, "LeftUpperLeg", Vector3(-1.46, 0.08, -0.05), blend)
	_set_bone(sk, bmap, "LeftLowerLeg", Vector3(1.42, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "LeftFoot", Vector3(0.04, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightUpperLeg", Vector3(-1.46, -0.08, 0.05), blend)
	_set_bone(sk, bmap, "RightLowerLeg", Vector3(1.42, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightFoot", Vector3(0.04, 0.0, 0.0), blend)

	# Hands rest softly down on thighs/lap when empty-handed; only lift right arm when holding chalice!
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


func _apply_sleeping_pose(char_id: String, delta: float) -> void:
	var sk: Skeleton3D = skels.get(char_id)
	if sk == null:
		return
	var bmap: Dictionary = bone_maps.get(char_id, {})
	var blend := clampf(delta * 8.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var breath := sin(t * 1.15) # slow deep restful sleep breathing!

	_set_bone(sk, bmap, "Hips", Vector3(0.0, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Spine", Vector3(breath * 0.022, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Chest", Vector3(breath * 0.028, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Neck", Vector3(0.05, 0.12, 0.0), blend)
	_set_bone(sk, bmap, "Head", Vector3(0.06 + breath * 0.012, 0.16, 0.06), blend)

	# Relaxed legs gently stretched underneath the puffy crimson velvet quilt
	_set_bone(sk, bmap, "LeftUpperLeg", Vector3(-0.04, 0.0, -0.04), blend)
	_set_bone(sk, bmap, "LeftLowerLeg", Vector3(0.06, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "LeftFoot", Vector3(0.16, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightUpperLeg", Vector3(-0.05, 0.0, 0.05), blend)
	_set_bone(sk, bmap, "RightLowerLeg", Vector3(0.10, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightFoot", Vector3(0.18, 0.0, 0.0), blend)

	# Arms tucked neatly beside torso cleanly under the pulled-up quilt (zero clipping!)
	_set_bone(sk, bmap, "LeftShoulder", Vector3(0.0, 0.0, -0.02), blend)
	_set_bone(sk, bmap, "LeftUpperArm", Vector3(-0.02, 0.0, -0.26), blend)
	_set_bone(sk, bmap, "LeftLowerArm", Vector3(-0.10, 0.0, -0.24), blend)
	_set_bone(sk, bmap, "RightShoulder", Vector3(0.0, 0.0, 0.02), blend)
	_set_bone(sk, bmap, "RightUpperArm", Vector3(-0.02, 0.0, 0.26), blend)
	_set_bone(sk, bmap, "RightLowerArm", Vector3(-0.10, 0.0, 0.24), blend)


func _apply_climbing_pose(char_id: String, delta: float, phase: float) -> void:
	var sk: Skeleton3D = skels.get(char_id)
	if sk == null: return
	var bmap: Dictionary = bone_maps.get(char_id, {})
	var blend := clampf(delta * 14.0, 0.0, 1.0)
	var s := sin(phase)
	_set_bone(sk, bmap, "Hips", Vector3(0.08, s * 0.06, 0.0), blend)
	_set_bone(sk, bmap, "Spine", Vector3(0.06, -s * 0.06, 0.0), blend)
	_set_bone(sk, bmap, "Chest", Vector3(0.06, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Neck", Vector3(-0.22, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "Head", Vector3(-0.28, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "LeftUpperArm", Vector3(-2.15 + s * 0.48, 0.0, -0.18), blend)
	_set_bone(sk, bmap, "LeftLowerArm", Vector3(-0.42 - maxf(0.0, s) * 0.35, 0.0, -0.10), blend)
	_set_bone(sk, bmap, "RightUpperArm", Vector3(-2.15 - s * 0.48, 0.0, 0.18), blend)
	_set_bone(sk, bmap, "RightLowerArm", Vector3(-0.42 - maxf(0.0, -s) * 0.35, 0.0, 0.10), blend)
	_set_bone(sk, bmap, "LeftUpperLeg", Vector3(-0.55 - s * 0.42, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "LeftLowerLeg", Vector3(0.68 + maxf(0.0, s) * 0.38, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightUpperLeg", Vector3(-0.55 + s * 0.42, 0.0, 0.0), blend)
	_set_bone(sk, bmap, "RightLowerLeg", Vector3(0.68 + maxf(0.0, -s) * 0.38, 0.0, 0.0), blend)


func _init_audio() -> void:
	_step_player = AudioStreamPlayer.new()
	_step_player.volume_db = -5.5
	add_child(_step_player)
	_wav_stone = _bake_step_wav(290.0, 0.42, 48.0, 0.0, 0.35)      # crisp echoing marble tap
	_wav_carpet = _bake_step_wav(105.0, 0.58, 68.0, 0.0, 0.0)      # plush muffled velvet thud
	_wav_wet_stone = _bake_step_wav(210.0, 0.38, 44.0, 0.65, 0.22) # wet rain flagstones
	_sip_player = AudioStreamPlayer.new()
	_sip_player.volume_db = -6.5
	add_child(_sip_player)
	_wav_sip = _bake_sip_wav()


func _bake_step_wav(base_freq: float, noise_mix: float, decay: float, wet_mix: float, echo_amt: float) -> AudioStreamWAV:
	var sr := 22050
	var count := int(sr * 0.20)
	var data := PackedByteArray()
	data.resize(count * 2)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(base_freq * 19.0 + wet_mix * 130.0)
	for i in range(count):
		var t := float(i) / float(sr)
		var env := exp(-t * decay)
		var tap := sin(t * TAU * base_freq * exp(-t * 14.0)) * (1.0 - noise_mix * 0.45)
		var rn := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, rn, 0.34 if base_freq > 200.0 else 0.14)
		var splash := rn * exp(-t * 22.0) * wet_mix * 0.65
		var s := (tap + lp * noise_mix + splash) * env * 0.68
		var echo_i := i - int(sr * 0.075)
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
	var count := int(sr * 0.44)
	var data := PackedByteArray()
	data.resize(count * 2)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7777
	for i in range(count):
		var t := float(i) / float(sr)
		var w := 0.0
		if t < 0.28:
			var env := sin((t / 0.28) * PI)
			var n := rng.randf_range(-1.0, 1.0)
			lp = lerpf(lp, n, 0.20 + 0.16 * (t / 0.28))
			w = (lp * 0.56 + sin(t * TAU * lerpf(460.0, 780.0, t / 0.28)) * 0.08) * env * 0.52
		else:
			var t2 := t - 0.28
			w = sin(t2 * TAU * lerpf(310.0, 138.0, t2 / 0.16)) * exp(-t2 * 30.0) * 0.24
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
		"wet_stone":
			_step_player.stream = _wav_wet_stone
		"carpet":
			_step_player.stream = _wav_carpet
		_:
			_step_player.stream = _wav_stone
	var p := _rng.randf_range(0.90, 1.12)
	if is_jump:
		p *= 1.15
	_step_player.pitch_scale = p
	_step_player.volume_db = lerpf(-15.5, -3.5, clampf(strength, 0.0, 1.0))
	_step_player.play()
