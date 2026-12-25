class_name EnemyEntity
extends Node3D

signal died(enemy: EnemyEntity)
signal hit_player(dmg: int)
signal fired_orb(origin: Vector3, vel: Vector3, dmg: int, color: Color)
signal boss_phase2(enemy_type: String)

var enemy_type := "stalker"
var is_boss := false
var max_hp := 60.0
var hp := 60.0
var move_speed := 3.8
var contact_dmg := 10
var phase := 1

var model_node: Node3D
var hp_fill: MeshInstance3D
var hp_mat: StandardMaterial3D
var frozen_timer := 0.0
var stun_timer := 0.0
var hit_flash := 0.0
var attack_cd := 1.4
var telegraph_timer := 0.0
var telegraph_max := 1.15
var telegraph_pos := Vector3.ZERO
var telegraph_ring: MeshInstance3D
var home_zone: StageEncounterZone = null
var home_pos := Vector3.ZERO
var leash_radius := 0.0


func setup(kind: String, wave: int, stage: int) -> void:
	enemy_type = kind
	is_boss = kind == "boss" or kind == "arbiter"
	var mult := (1.0 + (wave - 1) * 0.25) * (1.25 if stage == 2 else 1.0)

	var glb_path := "res://assets/models/props/enemy_stalker.glb"
	var h := 1.65
	var rim := Color("#a855f7")
	match kind:
		"caster":
			glb_path = "res://assets/models/props/enemy_caster.glb"
			h = 1.9
			max_hp = 54.0 * mult
			move_speed = 2.9
			contact_dmg = 12
			rim = Color("#3b82f6")
		"sentinel":
			glb_path = "res://assets/models/props/enemy_sentinel.glb"
			h = 2.45
			max_hp = 155.0 * mult
			move_speed = 2.5
			contact_dmg = 18
			rim = Color("#ed70a7")
		"boss":
			glb_path = "res://assets/models/props/enemy_boss.glb"
			h = 4.0
			max_hp = 1350.0 * (1.15 if stage == 2 else 1.0)
			move_speed = 3.2
			contact_dmg = 24
			rim = Color("#e11d48")
		"arbiter":
			glb_path = "res://assets/models/props/enemy_arbiter.glb"
			h = 4.4
			max_hp = 1850.0
			move_speed = 3.4
			contact_dmg = 28
			rim = Color("#3b82f6")
		_:
			max_hp = 48.0 * mult
			move_speed = 4.1
			contact_dmg = 10

	hp = max_hp
	var res := GlbHelper.load_model(glb_path, h, rim, 0.75 if is_boss else 0.45, 0.0055 if is_boss else 0.0042)
	model_node = res["root"] as Node3D
	add_child(model_node)

	# Floating 3D HP bar above enemy
	var bar_w := 1.8 if is_boss else 0.95
	var bg := MeshInstance3D.new()
	var bg_mesh := BoxMesh.new()
	bg_mesh.size = Vector3(bar_w, 0.11, 0.04)
	bg.mesh = bg_mesh
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color("#111827")
	bg.material_override = bg_mat
	bg.position = Vector3(0.0, h + 0.35, 0.0)
	add_child(bg)

	hp_fill = MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(bar_w - 0.04, 0.08, 0.05)
	hp_fill.mesh = fill_mesh
	hp_mat = StandardMaterial3D.new()
	hp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hp_mat.albedo_color = Color("#f43f5e") if is_boss else Color("#22c55e")
	hp_fill.material_override = hp_mat
	hp_fill.position = Vector3(0.0, h + 0.35, 0.0)
	add_child(hp_fill)

	if is_boss:
		var torus := TorusMesh.new()
		torus.inner_radius = 4.1
		torus.outer_radius = 4.45
		torus.rings = 36
		var t_mat := StandardMaterial3D.new()
		t_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		t_mat.albedo_color = Color("#fb7185") * 2.1
		telegraph_ring = MeshInstance3D.new()
		telegraph_ring.mesh = torus
		telegraph_ring.material_override = t_mat
		telegraph_ring.visible = false
		add_child(telegraph_ring)


func take_damage(amount: float) -> bool:
	if hp <= 0.0:
		return false
	hp = maxf(0.0, hp - amount)
	hit_flash = 0.14
	if hp_fill != null:
		var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		hp_fill.scale.x = maxf(0.01, ratio)

	if is_boss and phase == 1 and hp > 0.0 and hp <= max_hp * 0.5:
		phase = 2
		move_speed *= 1.24
		boss_phase2.emit(enemy_type)

	if hp <= 0.0:
		died.emit(self)
		queue_free()
		return true
	return false


func is_threatening(player_pos: Vector3) -> bool:
	if position.distance_to(player_pos) <= (4.0 if is_boss else 2.6):
		return true
	if is_boss and telegraph_timer > 0.0 and telegraph_pos.distance_to(player_pos) <= 4.7:
		return true
	return false


func tick_enemy(delta: float, player_pos: Vector3, arena: ArenaController) -> void:
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		if model_node != null:
			model_node.scale = Vector3.ONE * (1.0 + hit_flash * 0.45)

	if frozen_timer > 0.0:
		frozen_timer = maxf(0.0, frozen_timer - delta)
		return
	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
		return

	var to_player := player_pos - position
	to_player.y = 0.0
	var dist := to_player.length()

	# Open-world leash: if player leaves this encounter area, return toward home_pos
	if leash_radius > 0.0:
		var from_home := player_pos - home_pos
		from_home.y = 0.0
		if from_home.length() > leash_radius:
			var back := home_pos - position
			back.y = 0.0
			if back.length() > 1.5:
				var bdir := back.normalized()
				position += bdir * move_speed * 0.85 * delta
				position = arena.clamp_to_arena(position, 0.9)
				if model_node != null:
					model_node.rotation.y = lerp_angle(model_node.rotation.y, atan2(bdir.x, bdir.z), clampf(delta * 6.0, 0.0, 1.0))
			return

	if dist > 0.01:
		var dir := to_player / dist
		if model_node != null:
			model_node.rotation.y = lerp_angle(model_node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 8.0, 0.0, 1.0))

		var stop_dist := 7.8 if enemy_type == "caster" else 1.25
		if dist > stop_dist and telegraph_timer <= 0.0:
			position += dir * move_speed * delta
			position = arena.clamp_to_arena(position, 0.9)

	# Caster ranged orbs
	if enemy_type == "caster":
		attack_cd -= delta
		if attack_cd <= 0.0 and dist < 17.5:
			attack_cd = 2.4
			var shot_dir := (player_pos - position).normalized()
			fired_orb.emit(position + Vector3(0.0, 1.1, 0.0), shot_dir * 9.5, 11, Color("#60a5fa"))

	# Boss slam telegraph + Phase 2 radial barrage
	if is_boss:
		if telegraph_timer > 0.0:
			telegraph_timer -= delta
			if telegraph_ring != null:
				telegraph_ring.global_position = Vector3(telegraph_pos.x, 0.08, telegraph_pos.z)
				var prog := 1.0 - clampf(telegraph_timer / telegraph_max, 0.0, 1.0)
				telegraph_ring.scale = Vector3.ONE * (0.65 + prog * 0.4)
			if telegraph_timer <= 0.0:
				if telegraph_ring != null:
					telegraph_ring.visible = false
				if player_pos.distance_to(telegraph_pos) <= 4.6:
					hit_player.emit(int(contact_dmg * 1.45))
				if phase >= 2:
					var count := 10 if enemy_type == "arbiter" else 8
					for k in count:
						var a := (float(k) / float(count)) * TAU
						fired_orb.emit(position + Vector3(0.0, 1.2, 0.0), Vector3(cos(a), 0.0, sin(a)) * 10.5, 13, Color("#fb7185"))
		else:
			attack_cd -= delta
			if attack_cd <= 0.0:
				attack_cd = 2.8 if phase >= 2 else 3.8
				telegraph_max = 0.95 if phase >= 2 else 1.25
				telegraph_timer = telegraph_max
				telegraph_pos = Vector3(player_pos.x, 0.0, player_pos.z)
				if telegraph_ring != null:
					telegraph_ring.visible = true
					telegraph_ring.global_position = Vector3(telegraph_pos.x, 0.08, telegraph_pos.z)

	# Contact check
	var hit_r := 1.9 if is_boss else 1.15
	if dist <= hit_r:
		hit_player.emit(contact_dmg)
