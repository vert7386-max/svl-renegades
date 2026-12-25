class_name WorldMinimap
extends Control

## Open-world city radar minimap with live road-routed navigation line.

var arena: ArenaController
var player_pos := Vector3.ZERO
var look_yaw := 0.0
var objective_pos := Vector3.INF
var nav_path := PackedVector3Array()
var world_half := 82.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_state(a: ArenaController, p_pos: Vector3, yaw: float, obj_pos: Vector3, path: PackedVector3Array = PackedVector3Array()) -> void:
	arena = a
	player_pos = p_pos
	look_yaw = yaw
	objective_pos = obj_pos
	nav_path = path
	queue_redraw()


func _to_map(wx: float, wz: float) -> Vector2:
	var pad := 14.0
	var inner := size - Vector2(pad * 2.0, pad * 2.0)
	var u := clampf((wx + world_half) / (world_half * 2.0), 0.0, 1.0)
	var v := clampf((wz + world_half) / (world_half * 2.0), 0.0, 1.0)
	return Vector2(pad + u * inner.x, pad + v * inner.y)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.12, 0.88), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.9, 0.66, 0.65), false, 3.0)

	if arena == null or not arena.is_open_world():
		return

	var pad := 14.0
	var sx := (size.x - pad * 2.0) / (world_half * 2.0)
	var sz := (size.y - pad * 2.0) / (world_half * 2.0)

	# Road grid (matches Stage3World avenues)
	var road_col := Color(0.18, 0.25, 0.38, 0.85)
	for rx in [-35.0, 0.0, 35.0]:
		var p_top := _to_map(rx, -78.0)
		var p_bot := _to_map(rx, 78.0)
		draw_line(p_top, p_bot, road_col, 10.0 if rx == 0.0 else 6.5)
	for rz in [-38.0, 0.0, 46.0]:
		var p_l := _to_map(-78.0, rz)
		var p_r := _to_map(78.0, rz)
		draw_line(p_l, p_r, road_col, 10.0 if rz == 0.0 else 6.5)

	# Central Vinyl Plaza disc
	var c := _to_map(0.0, 0.0)
	var plaza_r := 18.5 * sx
	draw_circle(c, plaza_r, Color(0.93, 0.44, 0.65, 0.26))
	draw_arc(c, plaza_r, 0.0, TAU, 36, Color(0.0, 0.9, 0.66, 0.72), 2.5)

	# Building obstacles
	for obs in arena.get_obstacles():
		if not is_instance_valid(obs):
			continue
		var mp := _to_map(obs.global_position.x, obs.global_position.z)
		var rw := maxf(4.0, obs.footprint.x * sx)
		var rh := maxf(4.0, obs.footprint.y * sz)
		draw_rect(Rect2(mp - Vector2(rw * 0.5, rh * 0.5), Vector2(rw, rh)), Color(0.24, 0.32, 0.48, 0.92), true)
		draw_rect(Rect2(mp - Vector2(rw * 0.5, rh * 0.5), Vector2(rw, rh)), Color(0.45, 0.58, 0.80, 0.45), false, 1.0)

	# Live routed street guide line
	if nav_path.size() >= 2:
		var pts := PackedVector2Array()
		for p in nav_path:
			pts.append(_to_map(p.x, p.z))
		draw_polyline(pts, Color(1.0, 0.86, 0.18, 0.95), 4.0, true)

	# Encounter zones
	for z in arena.get_encounters():
		if not is_instance_valid(z):
			continue
		var mp := _to_map(z.global_position.x, z.global_position.z)
		var col := Color("#fb7185") if z.boss_kind != "" else Color("#c084fc")
		if z.state == "CLEARED":
			col = Color(0.0, 0.9, 0.66, 0.55)
		elif z.state == "ACTIVE":
			col = Color("#ef4444")
		draw_circle(mp, 8.5 if z.boss_kind != "" else 5.8, col)

	# NPCs (bright gold dots)
	for npc in arena.get_npcs():
		if not is_instance_valid(npc):
			continue
		var mp := _to_map(npc.global_position.x, npc.global_position.z)
		draw_circle(mp, 6.2, Color("#facc15"))
		draw_arc(mp, 6.2, 0.0, TAU, 16, Color("#0a0d16"), 1.5)

	# Active objective pulsing ring
	if objective_pos != Vector3.INF:
		var om := _to_map(objective_pos.x, objective_pos.z)
		var pulse := 10.5 + 3.5 * sin(Time.get_ticks_msec() * 0.008)
		draw_arc(om, pulse, 0.0, TAU, 24, Color("#facc15"), 3.0)

	# Player position & look direction arrow
	var pm := _to_map(player_pos.x, player_pos.z)
	var fwd := Vector2(-sin(look_yaw), -cos(look_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([
		pm + fwd * 12.0,
		pm - fwd * 7.5 + right * 7.5,
		pm - fwd * 7.5 - right * 7.5,
	])
	draw_colored_polygon(tri, Color("#38bdf8"))
	draw_circle(pm, 3.6, Color.WHITE)
