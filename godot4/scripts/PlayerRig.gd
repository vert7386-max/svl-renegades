class_name PlayerRig
extends CharacterBody3D

signal switched(new_id: String, with_strike: bool)

var active_id := "luna"
var rigs := {}
var anims := {}
var skels := {}
var bone_maps := {}
var _walk_phase := 0.0
var _move_blend := 0.0
var _attack_timer := 0.0
var _attack_dur := 0.36
var _attack_combo := 0
var _attack_char := "luna"
var _attack_override_yaw := 0.0
var debug_freeze_attack_p := -1.0
var halo_mat: StandardMaterial3D
var halo_ring: MeshInstance3D
var facing_yaw := 0.0

var dash_timer := 0.0
var dash_cd := 0.0
var dash_dir := Vector3.FORWARD
var invuln_timer := 0.0
var attack_recoil := 0.0
var swap_cds := {"luna": 0.0, "skyler": 0.0, "velvet": 0.0}
var extreme_dodge_used := false
var first_person := false


func _ready() -> void:
	for id in SVLData.ORDER:
		var m: Dictionary = SVLData.MEMBERS[id]
		var res := GlbHelper.load_model(m["glb"], 1.88, m["color"], 0.65, 0.0045)
		var node := res["root"] as Node3D
		node.visible = id == active_id
		add_child(node)
		rigs[id] = node
		anims[id] = res["anim"]
		var sk: Skeleton3D = res.get("skeleton")
		skels[id] = sk
		bone_maps[id] = _build_bone_map(sk)
		var ap: AnimationPlayer = anims[id]
		if ap != null:
			ap.stop()
		_apply_natural_pose(id, 1.0, 0.0)

	# Ground halo ring matching active character color
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.88
	torus.rings = 32
	torus.ring_segments = 8
	halo_mat = StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.albedo_color = SVLData.MEMBERS[active_id]["color"] * 1.8
	halo_ring = MeshInstance3D.new()
	halo_ring.mesh = torus
	halo_ring.material_override = halo_mat
	halo_ring.position.y = 0.04
	add_child(halo_ring)


func reset_run() -> void:
	position = Vector3(0.0, 0.0, 4.0)
	velocity = Vector3.ZERO
	dash_timer = 0.0
	dash_cd = 0.0
	invuln_timer = 0.0
	attack_recoil = 0.0
	for id in SVLData.ORDER:
		swap_cds[id] = 0.0
	select_member("luna", false)


func select_member(char_id: String, allow_strike: bool = true) -> bool:
	if not SVLData.MEMBERS.has(char_id):
		return false
	if char_id == active_id and allow_strike:
		return false

	var with_strike: bool = allow_strike and float(swap_cds[char_id]) <= 0.0
	if with_strike:
		swap_cds[char_id] = 4.0
		invuln_timer = maxf(invuln_timer, 0.45)

	active_id = char_id
	for id in SVLData.ORDER:
		(rigs[id] as Node3D).visible = (not first_person) and (id == active_id)
	var ap_new: AnimationPlayer = anims.get(active_id)
	if ap_new != null:
		ap_new.stop()
	_apply_natural_pose(active_id, 1.0, _move_blend)

	var c: Color = SVLData.MEMBERS[active_id]["color"]
	if halo_mat != null:
		halo_mat.albedo_color = c * 1.8
	switched.emit(active_id, with_strike)
	return with_strike


func set_first_person(enabled: bool) -> void:
	first_person = enabled
	for id in SVLData.ORDER:
		if rigs.has(id):
			(rigs[id] as Node3D).visible = (not first_person) and (id == active_id)
	if halo_ring != null:
		halo_ring.visible = not first_person


func refresh_swap_strikes() -> void:
	for id in SVLData.ORDER:
		swap_cds[id] = 0.0


func trigger_attack_pose(combo_step: int = 0, target_pos: Vector3 = Vector3.INF) -> void:
	attack_recoil = 1.0
	_attack_char = active_id
	_attack_combo = combo_step
	_attack_dur = 0.38 if active_id == "luna" else (0.34 if active_id == "skyler" else 0.42)
	if active_id == "luna" and combo_step == 2:
		_attack_dur = 0.46
	_attack_timer = _attack_dur
	if target_pos != Vector3.INF:
		var look_v := target_pos - position
		look_v.y = 0.0
		if look_v.length_squared() > 0.04:
			_attack_override_yaw = atan2(look_v.x, look_v.z)
			facing_yaw = _attack_override_yaw
	var ap: AnimationPlayer = anims.get(active_id)
	if ap != null and ap.is_playing():
		ap.stop()


func try_dash(move_dir: Vector3, dash_cd_mult: float = 1.0) -> bool:
	if dash_cd > 0.0 or dash_timer > 0.0:
		return false
	dash_timer = 0.22
	dash_cd = 1.55 * dash_cd_mult
	invuln_timer = maxf(invuln_timer, 0.36)
	extreme_dodge_used = false
	if move_dir.length_squared() > 0.01:
		dash_dir = move_dir.normalized()
	else:
		dash_dir = Vector3(sin(facing_yaw), 0.0, cos(facing_yaw)).normalized()
	return true


func tick_player(delta: float, input_dir: Vector3, speed_mult: float, arena: ArenaController) -> void:
	dash_cd = maxf(0.0, dash_cd - delta)
	invuln_timer = maxf(0.0, invuln_timer - delta)
	attack_recoil = maxf(0.0, attack_recoil - delta * 4.0)
	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)
	for id in SVLData.ORDER:
		swap_cds[id] = maxf(0.0, swap_cds[id] - delta)

	var base_speed: float = SVLData.MEMBERS[active_id]["speed"]
	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - delta)
		velocity = dash_dir * (base_speed * speed_mult * 2.7)
		facing_yaw = atan2(dash_dir.x, dash_dir.z)
	elif input_dir.length_squared() > 0.001:
		var dir := input_dir.normalized()
		velocity = dir * (base_speed * speed_mult)
		facing_yaw = lerp_angle(facing_yaw, atan2(dir.x, dir.z), clampf(delta * 14.0, 0.0, 1.0))
	else:
		velocity = velocity.move_toward(Vector3.ZERO, delta * 36.0)

	position += velocity * delta
	position = arena.clamp_to_arena(position, 1.1)
	position.y = 0.0

	var rig := rigs[active_id] as Node3D
	rig.rotation.y = facing_yaw
	var speed_ratio := clampf(velocity.length() / maxf(1.0, base_speed * speed_mult), 0.0, 1.2)
	_move_blend = lerpf(_move_blend, 1.0 if speed_ratio > 0.08 else 0.0, clampf(delta * 10.0, 0.0, 1.0))
	if _move_blend > 0.02:
		_walk_phase += delta * (8.4 + speed_ratio * 2.4)

	var ap: AnimationPlayer = anims.get(active_id)
	if ap != null and ap.is_playing():
		ap.stop()
	_apply_natural_pose(active_id, delta, _move_blend)

	var atk_hop := 0.0
	if debug_freeze_attack_p >= 0.0:
		atk_hop = _apply_attack_pose(active_id, debug_freeze_attack_p, 1.0)
	elif _attack_timer > 0.0:
		var atk_p := 1.0 - (_attack_timer / maxf(0.05, _attack_dur))
		atk_hop = _apply_attack_pose(active_id, atk_p, delta)

	var step_bob := absf(sin(_walk_phase)) * 0.048 * _move_blend
	rig.position.y = step_bob + atk_hop + (0.04 if active_id == "velvet" else 0.0)
	rig.rotation.x = 0.0
	if halo_ring != null:
		halo_ring.rotation.y += delta * 1.6


func _build_bone_map(sk: Skeleton3D) -> Dictionary:
	var m := {}
	if sk == null:
		return m
	for bname in ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]:
		var idx := sk.find_bone(bname)
		if idx >= 0:
			m[bname] = idx
	return m


func _set_bone_rot(sk: Skeleton3D, bmap: Dictionary, bname: String, euler: Vector3, blend: float) -> void:
	if not bmap.has(bname):
		return
	var idx: int = bmap[bname]
	var target := Quaternion.from_euler(euler)
	var cur := sk.get_bone_pose_rotation(idx)
	sk.set_bone_pose_rotation(idx, cur.slerp(target, blend))


func _apply_natural_pose(char_id: String, delta: float, move_w: float) -> void:
	var sk: Skeleton3D = skels.get(char_id)
	if sk == null:
		return
	var bmap: Dictionary = bone_maps.get(char_id, {})
	var blend := clampf(delta * 14.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var breath := sin(t * 2.1)
	var swing := sin(_walk_phase)
	var l_knee := (0.08 + maxf(0.0, sin(_walk_phase - 1.15)) * 0.72) * move_w
	var r_knee := (0.08 + maxf(0.0, -sin(_walk_phase - 1.15)) * 0.72) * move_w

	# Relaxed downward hanging arms with clean torso clearance; lively natural opposite swing while walking
	_set_bone_rot(sk, bmap, "LeftShoulder", Vector3(0.0, -swing * 0.06 * move_w, -0.02), blend)
	_set_bone_rot(sk, bmap, "RightShoulder", Vector3(0.0, swing * 0.06 * move_w, 0.02), blend)
	_set_bone_rot(sk, bmap, "LeftUpperArm", Vector3(swing * 0.58 * move_w, 0.0, -0.24 - breath * 0.012), blend)
	_set_bone_rot(sk, bmap, "RightUpperArm", Vector3(-swing * 0.58 * move_w, 0.0, 0.24 + breath * 0.012), blend)
	_set_bone_rot(sk, bmap, "LeftLowerArm", Vector3(-0.08 - (0.10 + maxf(0.0, -swing) * 0.42) * move_w, 0.0, 0.02), blend)
	_set_bone_rot(sk, bmap, "RightLowerArm", Vector3(-0.08 - (0.10 + maxf(0.0, swing) * 0.42) * move_w, 0.0, -0.02), blend)
	_set_bone_rot(sk, bmap, "LeftHand", Vector3(0.0, 0.0, -0.04), blend)
	_set_bone_rot(sk, bmap, "RightHand", Vector3(0.0, 0.0, 0.04), blend)

	# Natural hip sway, torso counter-twist & calm breathing
	_set_bone_rot(sk, bmap, "Hips", Vector3(0.0, swing * 0.11 * move_w, -swing * 0.045 * move_w), blend)
	_set_bone_rot(sk, bmap, "Spine", Vector3(breath * 0.014 + 0.06 * move_w, -swing * 0.09 * move_w, swing * 0.025 * move_w), blend)
	_set_bone_rot(sk, bmap, "Chest", Vector3(breath * 0.014, -swing * 0.07 * move_w, 0.0), blend)
	_set_bone_rot(sk, bmap, "Neck", Vector3(-breath * 0.01 - 0.02 * move_w, swing * 0.03 * move_w, 0.0), blend)
	_set_bone_rot(sk, bmap, "Head", Vector3(-breath * 0.01 - 0.02 * move_w, swing * 0.05 * move_w, 0.0), blend)

	# Full natural walking leg stride + phase-shifted knee bend
	_set_bone_rot(sk, bmap, "LeftUpperLeg", Vector3(-swing * 0.58 * move_w, 0.0, 0.0), blend)
	_set_bone_rot(sk, bmap, "LeftLowerLeg", Vector3(l_knee, 0.0, 0.0), blend)
	_set_bone_rot(sk, bmap, "LeftFoot", Vector3(-0.14 * maxf(0.0, -swing) * move_w, 0.0, 0.0), blend)
	_set_bone_rot(sk, bmap, "RightUpperLeg", Vector3(swing * 0.58 * move_w, 0.0, 0.0), blend)
	_set_bone_rot(sk, bmap, "RightLowerLeg", Vector3(r_knee, 0.0, 0.0), blend)
	_set_bone_rot(sk, bmap, "RightFoot", Vector3(-0.14 * maxf(0.0, swing) * move_w, 0.0, 0.0), blend)


## Fluid procedural full-body attack animation (boxing 3-hit combo, guitar strum, vampire sweep).
## Uses wind-up -> explosive snap -> brief impact hold -> smooth recovery envelope.
func _apply_attack_pose(char_id: String, p: float, delta: float) -> float:
	var sk: Skeleton3D = skels.get(char_id)
	if sk == null:
		return 0.0
	var bmap: Dictionary = bone_maps.get(char_id, {})

	# Envelope: wind = anticipation (-1..0), strike = 0..1 forward snap, rec = smooth fade
	var wind := 0.0
	var strike := 0.0
	if p < 0.20:
		wind = sin((p / 0.20) * PI * 0.5)
	elif p < 0.42:
		var t := (p - 0.20) / 0.22
		wind = 1.0 - t
		strike = 1.0 - pow(1.0 - t, 3.0)
	elif p < 0.62:
		strike = 1.0
	else:
		var t := (p - 0.62) / 0.38
		strike = 1.0 - t * t * (3.0 - 2.0 * t)

	var blend := clampf(delta * 26.0, 0.28, 1.0)
	var hop := 0.0

	if char_id == "luna":
		# 3-hit crisp boxing combo with natural ~30deg hip/shoulder kinetic chain!
		if _attack_combo == 0:
			# Left Jab (snap lead arm straight out, right hand guards chin)
			_set_bone_rot(sk, bmap, "Hips", Vector3(0.06 * strike, -0.18 * strike + 0.12 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "Spine", Vector3(0.10 * strike - 0.04 * wind, -0.18 * strike + 0.14 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "Chest", Vector3(0.05 * strike, -0.16 * strike + 0.12 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "Head", Vector3(-0.06 * strike, 0.34 * strike - 0.16 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "LeftShoulder", Vector3(-0.14 * strike, -0.18 * strike + 0.12 * wind, 0.06 * strike), blend)
			_set_bone_rot(sk, bmap, "LeftUpperArm", Vector3(-1.50 * strike + 0.22 * wind, -0.14 * strike, 0.06 * strike - 0.16 * wind), blend)
			_set_bone_rot(sk, bmap, "LeftLowerArm", Vector3(-0.08 * strike - 1.32 * wind, 0.0, 0.0), blend)
			# Right high guard protecting chin
			_set_bone_rot(sk, bmap, "RightUpperArm", Vector3(-0.74 * (strike + wind * 0.6), 0.14, 0.20), blend)
			_set_bone_rot(sk, bmap, "RightLowerArm", Vector3(-1.58, 0.0, -0.18), blend)
			# Athletic boxing stance
			_set_bone_rot(sk, bmap, "LeftUpperLeg", Vector3(-0.28 * strike, 0.0, 0.0), blend)
			_set_bone_rot(sk, bmap, "LeftLowerLeg", Vector3(0.26 * strike, 0.0, 0.0), blend)
			_set_bone_rot(sk, bmap, "RightUpperLeg", Vector3(0.24 * strike, 0.0, 0.0), blend)
			_set_bone_rot(sk, bmap, "RightLowerLeg", Vector3(0.16 * strike, 0.0, 0.0), blend)
		elif _attack_combo == 1:
			# Right Cross (clean ~33deg hip/torso twist driving right arm straight forward)
			_set_bone_rot(sk, bmap, "Hips", Vector3(0.08 * strike, 0.22 * strike - 0.16 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "Spine", Vector3(0.14 * strike - 0.05 * wind, 0.20 * strike - 0.16 * wind, 0.04 * strike), blend)
			_set_bone_rot(sk, bmap, "Chest", Vector3(0.06 * strike, 0.16 * strike - 0.12 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "Head", Vector3(-0.08 * strike, -0.38 * strike + 0.20 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "RightShoulder", Vector3(-0.16 * strike, 0.20 * strike - 0.14 * wind, -0.06 * strike), blend)
			_set_bone_rot(sk, bmap, "RightUpperArm", Vector3(-1.54 * strike + 0.28 * wind, 0.16 * strike, -0.06 * strike + 0.18 * wind), blend)
			_set_bone_rot(sk, bmap, "RightLowerArm", Vector3(-0.06 * strike - 1.40 * wind, 0.0, 0.0), blend)
			# Left hand pulled neatly to guard
			_set_bone_rot(sk, bmap, "LeftUpperArm", Vector3(-0.72 * (strike + wind * 0.6), -0.16, -0.18), blend)
			_set_bone_rot(sk, bmap, "LeftLowerArm", Vector3(-1.54, 0.0, 0.18), blend)
			_set_bone_rot(sk, bmap, "LeftUpperLeg", Vector3(-0.32 * strike, 0.0, 0.0), blend)
			_set_bone_rot(sk, bmap, "LeftLowerLeg", Vector3(0.32 * strike, 0.0, 0.0), blend)
			_set_bone_rot(sk, bmap, "RightUpperLeg", Vector3(0.28 * strike, 0.0, 0.0), blend)
			_set_bone_rot(sk, bmap, "RightLowerLeg", Vector3(0.18 * strike, 0.0, 0.0), blend)
		else:
			# Rising Power Uppercut (dip -> explode forward-upward cleanly in front of chin!)
			hop = maxf(0.0, strike) * 0.10
			_set_bone_rot(sk, bmap, "Hips", Vector3(0.22 * wind - 0.06 * strike, 0.18 * strike - 0.22 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "Spine", Vector3(0.28 * wind - 0.10 * strike, 0.20 * strike - 0.22 * wind, -0.06 * strike), blend)
			_set_bone_rot(sk, bmap, "Chest", Vector3(0.12 * wind - 0.08 * strike, 0.16 * strike - 0.16 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "Head", Vector3(-0.16 * wind + 0.06 * strike, -0.34 * strike + 0.22 * wind, 0.0), blend)
			_set_bone_rot(sk, bmap, "RightShoulder", Vector3(-0.18 * strike, 0.20 * strike, -0.08 * strike), blend)
			_set_bone_rot(sk, bmap, "RightUpperArm", Vector3(-1.72 * strike + 0.45 * wind, 0.18 * strike, 0.08 * strike + 0.24 * wind), blend)
			_set_bone_rot(sk, bmap, "RightLowerArm", Vector3(-0.98 * strike - 1.15 * wind, 0.0, 0.20 * strike), blend)
			_set_bone_rot(sk, bmap, "LeftUpperArm", Vector3(-0.62 * strike + 0.28 * wind, -0.14, -0.22), blend)
			_set_bone_rot(sk, bmap, "LeftLowerArm", Vector3(-1.38, 0.0, 0.16), blend)
			_set_bone_rot(sk, bmap, "LeftUpperLeg", Vector3(-0.46 * wind + 0.14 * strike, 0.0, 0.0), blend)
			_set_bone_rot(sk, bmap, "LeftLowerLeg", Vector3(0.56 * wind + 0.12 * strike, 0.0, 0.0), blend)
			_set_bone_rot(sk, bmap, "RightUpperLeg", Vector3(-0.30 * wind - 0.18 * strike, 0.0, 0.0), blend)
			_set_bone_rot(sk, bmap, "RightLowerLeg", Vector3(0.50 * wind + 0.12 * strike, 0.0, 0.0), blend)
	elif char_id == "skyler":
		# Dynamic rock guitar strumming motion releasing neon soundwaves
		var strum := sin(p * PI * 2.0)
		_set_bone_rot(sk, bmap, "Hips", Vector3(-0.04 * strike, -0.28 * strike, 0.05 * strum), blend)
		_set_bone_rot(sk, bmap, "Spine", Vector3(-0.08 * strike, -0.18 * strike, 0.04 * strum), blend)
		_set_bone_rot(sk, bmap, "Chest", Vector3(-0.06 * strike, -0.14 * strike, 0.0), blend)
		_set_bone_rot(sk, bmap, "Head", Vector3(0.14 * strum * strike, 0.28 * strike, 0.0), blend)
		# Left fret arm extended across body
		_set_bone_rot(sk, bmap, "LeftUpperArm", Vector3(-1.02 * strike, 0.28 * strike, 0.36 * strike), blend)
		_set_bone_rot(sk, bmap, "LeftLowerArm", Vector3(-0.76 * strike, 0.0, 0.18 * strike), blend)
		# Right strumming arm sweeping briskly
		_set_bone_rot(sk, bmap, "RightUpperArm", Vector3(-0.78 * strike + strum * 0.26, -0.22 * strike, 0.14 + strum * 0.24), blend)
		_set_bone_rot(sk, bmap, "RightLowerArm", Vector3(-1.18 + strum * 0.44, 0.0, -0.18), blend)
	else:
		# Velvet: graceful gothic vampire conductor arc casting homing butterflies
		hop = maxf(0.0, strike) * 0.08
		_set_bone_rot(sk, bmap, "Spine", Vector3(-0.06 * strike + 0.06 * wind, 0.26 * strike - 0.18 * wind, 0.0), blend)
		_set_bone_rot(sk, bmap, "Chest", Vector3(-0.05 * strike, 0.22 * strike - 0.16 * wind, 0.0), blend)
		_set_bone_rot(sk, bmap, "RightUpperArm", Vector3(-1.32 * strike + 0.18 * wind, 0.25 * strike, -0.58 * strike + 0.20 * wind), blend)
		_set_bone_rot(sk, bmap, "RightLowerArm", Vector3(-0.28 * strike - 0.65 * wind, 0.0, -0.12), blend)
		_set_bone_rot(sk, bmap, "LeftUpperArm", Vector3(-0.45 * strike, -0.18, 0.38 * strike), blend)
		_set_bone_rot(sk, bmap, "LeftLowerArm", Vector3(-0.42 * strike, 0.0, 0.10), blend)

	return hop


func _play_clip_if_present(char_id: String, candidates: Array[String]) -> void:
	var ap: AnimationPlayer = anims.get(char_id)
	if ap == null:
		return
	var anim_list := ap.get_animation_list()
	for name in candidates:
		for actual in anim_list:
			if actual.to_lower().contains(name.to_lower()):
				if ap.current_animation != actual:
					ap.play(actual, 0.12)
				return
