@tool
class_name StageLayout
extends Node3D

## Root script of every stage scene (scenes/stages/*.tscn).
##
## Child nodes the game looks for (all optional, create them in the editor):
##   Bounds        (Node3D)  -> its Marker3D children, in order, form the walkable polygon (y is ignored)
##   PlayerStart   (Marker3D)
##   EnemySpawns   (Node3D)  -> Marker3D children = places enemies appear (arena wave stages)
##   BossSpawn     (Marker3D)
##   Sanctuary     (StageSanctuary) -> optional buff zone (x2 ult / cooldown)
##   Any descendant StageObstacle / StageNPC / StagePOI / StageEncounterZone is auto-discovered!

@export var stage_title := ""
@export var open_world := false
@export_group("Day-Night & Weather")
@export var enable_day_night := false
@export_range(0.0, 24.0) var start_time_of_day := 20.0
@export var day_cycle_speed := 0.22 # in-game hours per real second
@export_enum("clear", "drizzle", "storm", "blood_moon") var start_weather := "drizzle"
@export_group("Look")
@export var background_color := Color("#05070f")
@export var ambient_color := Color("#1b2138")
@export var fog_color := Color("#0b0f1e")
@export var volumetric_fog_color := Color("#3a4680")
@export var glow_intensity := 0.72
@export var key_light_energy := 1.45
@export var spot_energy := 1.6
@export_group("Runtime effects")
@export var rain := true
@export var lightning := true
@export var spectrum_bars := false
@export var floating_notes := false
@export var edge_glow := true
@export var edge_glow_color := Color("#3b82f6")
@export_group("Editor")
@export var show_bounds_in_editor := true

var _poly := PackedVector2Array()
var _centroid := Vector2.ZERO
var _obstacles: Array[StageObstacle] = []
var _npcs: Array[StageNPC] = []
var _pois: Array[StagePOI] = []
var _encounters: Array[StageEncounterZone] = []
var _bounds_mesh: MeshInstance3D
var _im: ImmediateMesh


func _ready() -> void:
	if Engine.is_editor_hint():
		_im = ImmediateMesh.new()
		_bounds_mesh = MeshInstance3D.new()
		_bounds_mesh.mesh = _im
		_bounds_mesh.top_level = true
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.9, 0.1)
		m.no_depth_test = true
		_bounds_mesh.material_override = m
		add_child(_bounds_mesh)
	else:
		rebuild_cache()


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() or _im == null:
		return
	_im.clear_surfaces()
	if not show_bounds_in_editor:
		return
	var poly := get_polygon()
	if poly.size() < 2:
		return
	_im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for p in poly:
		_im.surface_add_vertex(Vector3(p.x, 0.2, p.y))
	_im.surface_add_vertex(Vector3(poly[0].x, 0.2, poly[0].y))
	_im.surface_end()


func get_polygon() -> PackedVector2Array:
	var pts := PackedVector2Array()
	var b := get_node_or_null("Bounds")
	if b == null:
		return pts
	for c in b.get_children():
		if c is Node3D:
			var p := (c as Node3D).global_position
			pts.append(Vector2(p.x, p.z))
	return pts


func rebuild_cache() -> void:
	_poly = get_polygon()
	_centroid = Vector2.ZERO
	if _poly.size() > 0:
		for p in _poly:
			_centroid += p
		_centroid /= float(_poly.size())
	_obstacles.clear()
	_npcs.clear()
	_pois.clear()
	_encounters.clear()
	_collect_nodes(self)


func _collect_nodes(node: Node) -> void:
	if node is StageObstacle:
		_obstacles.append(node as StageObstacle)
	elif node is StageNPC:
		_npcs.append(node as StageNPC)
	elif node is StagePOI:
		_pois.append(node as StagePOI)
	elif node is StageEncounterZone:
		_encounters.append(node as StageEncounterZone)
	for c in node.get_children():
		_collect_nodes(c)


func get_obstacles() -> Array[StageObstacle]:
	return _obstacles


func get_npcs() -> Array[StageNPC]:
	return _npcs


func get_pois() -> Array[StagePOI]:
	return _pois


func get_encounters() -> Array[StageEncounterZone]:
	return _encounters


func get_polygon_cached() -> PackedVector2Array:
	return _poly


func get_bounds_radius() -> float:
	var r := 12.0
	for p in _poly:
		r = maxf(r, p.distance_to(_centroid))
	return r


func get_center() -> Vector3:
	return Vector3(_centroid.x, 0.0, _centroid.y)


func get_player_start() -> Vector3:
	var n := get_node_or_null("PlayerStart") as Node3D
	if n != null:
		return Vector3(n.global_position.x, 0.0, n.global_position.z)
	return get_center()


func _nearest_on_boundary(p: Vector2) -> Vector2:
	var best := _poly[0]
	var best_d := INF
	for i in _poly.size():
		var a := _poly[i]
		var b := _poly[(i + 1) % _poly.size()]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := p.distance_squared_to(q)
		if d < best_d:
			best_d = d
			best = q
	return best


func clamp_point(pos: Vector3, margin: float) -> Vector3:
	var out := pos
	# 1. Push out of building / prop obstacles (two passes handle corners cleanly)
	if not _obstacles.is_empty():
		for _pass in 2:
			for obs in _obstacles:
				if is_instance_valid(obs):
					out = obs.resolve_point(out, margin)

	# 2. Clamp inside outer walkable polygon
	if _poly.size() < 3:
		return out
	var p := Vector2(out.x, out.z)
	var inside := Geometry2D.is_point_in_polygon(p, _poly)
	var q := _nearest_on_boundary(p)
	var d := p.distance_to(q)
	if inside and d >= margin:
		return out
	var dir := Vector2.ZERO
	if inside:
		dir = (p - q).normalized() if d > 0.0001 else (_centroid - q).normalized()
	else:
		dir = (q - p).normalized()
	var r := q + dir * margin
	if not Geometry2D.is_point_in_polygon(r, _poly):
		r = q.lerp(_centroid, 0.12)
	return Vector3(r.x, out.y, r.y)


func random_point_inside(min_dist_from: Vector3 = Vector3.INF, min_dist: float = 0.0) -> Vector3:
	if _poly.size() < 3:
		return get_center()
	var lo := _poly[0]
	var hi := _poly[0]
	for p in _poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for i in 40:
		var c := Vector2(randf_range(lo.x, hi.x), randf_range(lo.y, hi.y))
		if not Geometry2D.is_point_in_polygon(c, _poly):
			continue
		var v := Vector3(c.x, 0.0, c.y)
		if min_dist_from != Vector3.INF and v.distance_to(min_dist_from) < min_dist:
			continue
		return clamp_point(v, 1.5)
	return get_center()


func pick_enemy_spawn(is_boss: bool, avoid: Vector3) -> Vector3:
	if is_boss:
		var bs := get_node_or_null("BossSpawn") as Node3D
		if bs != null:
			return Vector3(bs.global_position.x, 0.0, bs.global_position.z)
	var holder := get_node_or_null("EnemySpawns")
	var cands: Array[Vector3] = []
	if holder != null:
		for c in holder.get_children():
			if c is Node3D:
				var gp := (c as Node3D).global_position
				cands.append(Vector3(gp.x, 0.0, gp.z))
	if cands.is_empty():
		return random_point_inside(avoid, 10.0)
	var far: Array[Vector3] = []
	for v in cands:
		if v.distance_to(avoid) >= 7.0:
			far.append(v)
	var pool := far if not far.is_empty() else cands
	var pick: Vector3 = pool[randi() % pool.size()]
	pick += Vector3(randf_range(-1.2, 1.2), 0.0, randf_range(-1.2, 1.2))
	return clamp_point(pick, 0.9)


func get_sanctuary() -> Node3D:
	return get_node_or_null("Sanctuary") as Node3D


func is_in_sanctuary(pos: Vector3) -> bool:
	var s := get_sanctuary()
	if s == null:
		return false
	var r: float = s.get("radius") if s.get("radius") != null else 5.6
	var dx := pos.x - s.global_position.x
	var dz := pos.z - s.global_position.z
	return dx * dx + dz * dz <= r * r
