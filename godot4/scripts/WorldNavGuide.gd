class_name WorldNavGuide
extends Node3D

## Open-world 3D wayfinding system for Stage 3 (St. Thomas Neon District).
## Routes cleanly along the city street grid around buildings, renders:
##   1. Animated glowing chevron arrows along the road path
##   2. A tall translucent sky-pillar beacon at the objective
##   3. A floating pointer chevron hovering outside the player's foot ring

const CHEVRON_COUNT := 16
const CHEVRON_SPACING := 3.6
const ROAD_NODES := [
	Vector2(-35.0, 46.0),  # 0: SW Mansion / South St
	Vector2(0.0, 46.0),    # 1: South Ave
	Vector2(35.0, 46.0),   # 2: SE Star Store / South St
	Vector2(-35.0, 0.0),   # 3: West St / Central Ave
	Vector2(0.0, 0.0),     # 4: Central Vinyl Plaza
	Vector2(35.0, 0.0),    # 5: East St / Central Ave
	Vector2(-35.0, -38.0), # 6: NW Alley / North St
	Vector2(0.0, -38.0),   # 7: North Ave / Skybridge
	Vector2(35.0, -38.0),  # 8: NE Corner / North St
	Vector2(0.0, -56.0),   # 9: Abandoned Livehouse
	Vector2(35.0, 20.0),   # 10: Moonshine Cafe corner
	Vector2(-35.0, 20.0),  # 11: West Apartments
]
const ROAD_EDGES := [
	[0, 1], [1, 2],
	[3, 4], [4, 5],
	[6, 7], [7, 8],
	[0, 11], [11, 3], [3, 6],
	[1, 4], [4, 7], [7, 9],
	[2, 10], [10, 5], [5, 8],
]

var _chevrons: Array[Node3D] = []
var _chev_mats: Array[StandardMaterial3D] = []
var _beacon_root: Node3D
var _beacon_mat: StandardMaterial3D
var _beacon_ring: MeshInstance3D
var _player_arrow: Node3D
var _t := 0.0
var _active := false
var _last_path := PackedVector3Array()


func _ready() -> void:
	_build_visuals()
	set_nav_active(false)


func _build_visuals() -> void:
	# Pool of V-shaped glowing street chevron arrows
	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.28, 0.06, 1.32)
	for i in CHEVRON_COUNT:
		var holder := Node3D.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.85, 0.16, 0.88)
		var l_wing := MeshInstance3D.new()
		l_wing.mesh = wing_mesh
		l_wing.material_override = mat
		l_wing.position = Vector3(-0.36, 0.0, -0.32)
		l_wing.rotation.y = -0.68
		var r_wing := MeshInstance3D.new()
		r_wing.mesh = wing_mesh
		r_wing.material_override = mat
		r_wing.position = Vector3(0.36, 0.0, -0.32)
		r_wing.rotation.y = 0.68
		holder.add_child(l_wing)
		holder.add_child(r_wing)
		holder.visible = false
		add_child(holder)
		_chevrons.append(holder)
		_chev_mats.append(mat)

	# Tall vertical objective beacon pillar
	_beacon_root = Node3D.new()
	var pillar := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.25
	cyl.bottom_radius = 0.62
	cyl.height = 56.0
	cyl.radial_segments = 24
	pillar.mesh = cyl
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_beacon_mat.albedo_color = Color(1.0, 0.84, 0.18, 0.22)
	pillar.material_override = _beacon_mat
	pillar.position.y = 28.0
	_beacon_root.add_child(pillar)

	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 1.35
	ring_m.outer_radius = 1.72
	ring_m.rings = 32
	ring_m.ring_segments = 8
	var r_mat := StandardMaterial3D.new()
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.albedo_color = Color(1.0, 0.88, 0.25, 0.92)
	_beacon_ring = MeshInstance3D.new()
	_beacon_ring.mesh = ring_m
	_beacon_ring.material_override = r_mat
	_beacon_ring.position.y = 0.22
	_beacon_root.add_child(_beacon_ring)
	_beacon_root.visible = false
	add_child(_beacon_root)

	# Sleek pointer floating outside player's foot halo
	_player_arrow = Node3D.new()
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(1.0, 0.88, 0.18, 1.0) * 1.4
	var p_tip := MeshInstance3D.new()
	var tip_m := PrismMesh.new()
	tip_m.size = Vector3(0.62, 0.78, 0.16)
	p_tip.mesh = tip_m
	p_tip.material_override = pmat
	p_tip.rotation.x = PI * 0.5
	p_tip.rotation.z = PI
	p_tip.position = Vector3(0.0, 0.16, 1.55)
	_player_arrow.add_child(p_tip)
	_player_arrow.visible = false
	add_child(_player_arrow)


func set_nav_active(enabled: bool) -> void:
	_active = enabled
	if not enabled:
		_beacon_root.visible = false
		_player_arrow.visible = false
		for c in _chevrons:
			c.visible = false
		_last_path = PackedVector3Array()


func get_last_path() -> PackedVector3Array:
	return _last_path


func _nearest_road_node(pt: Vector2) -> int:
	var best := 0
	var best_d := INF
	for i in ROAD_NODES.size():
		var d: float = pt.distance_to(ROAD_NODES[i])
		var d2: float = d * d
		if d2 < best_d:
			best_d = d2
			best = i
	return best


func compute_street_path(from_pos: Vector3, to_pos: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a := Vector2(from_pos.x, from_pos.z)
	var b := Vector2(to_pos.x, to_pos.z)
	out.append(Vector3(from_pos.x, 0.14, from_pos.z))
	if a.distance_to(b) <= 18.0:
		out.append(Vector3(to_pos.x, 0.14, to_pos.z))
		return out

	var start_idx := _nearest_road_node(a)
	var goal_idx := _nearest_road_node(b)
	if start_idx == goal_idx:
		out.append(Vector3(to_pos.x, 0.14, to_pos.z))
		return out

	# Dijkstra on the compact 12-node city road graph
	var n := ROAD_NODES.size()
	var dist := PackedFloat32Array()
	var prev := PackedInt32Array()
	var visited := PackedByteArray()
	dist.resize(n)
	prev.resize(n)
	visited.resize(n)
	for i in n:
		dist[i] = INF
		prev[i] = -1
		visited[i] = 0
	dist[start_idx] = 0.0

	for _step in n:
		var u := -1
		var bd := INF
		for i in n:
			if visited[i] == 0 and dist[i] < bd:
				bd = dist[i]
				u = i
		if u == -1 or u == goal_idx:
			break
		visited[u] = 1
		for e in ROAD_EDGES:
			var v := -1
			if int(e[0]) == u:
				v = int(e[1])
			elif int(e[1]) == u:
				v = int(e[0])
			if v == -1 or visited[v] == 1:
				continue
			var u_pt: Vector2 = ROAD_NODES[u]
			var v_pt: Vector2 = ROAD_NODES[v]
			var w: float = u_pt.distance_to(v_pt)
			if dist[u] + w < dist[v]:
				dist[v] = dist[u] + w
				prev[v] = u

	var rev := PackedInt32Array()
	var cur := goal_idx
	while cur != -1:
		rev.append(cur)
		cur = prev[cur]
	rev.reverse()

	for i in rev.size():
		var np: Vector2 = ROAD_NODES[rev[i]]
		# Skip redundant backtrack node right behind player
		if i == 0 and rev.size() > 1:
			var nxt: Vector2 = ROAD_NODES[rev[1]]
			if (nxt - a).dot(np - a) < 0.0 and a.distance_to(np) < 16.0:
				continue
		out.append(Vector3(np.x, 0.14, np.y))
	out.append(Vector3(to_pos.x, 0.14, to_pos.z))
	return out


func update_guide(delta: float, player_pos: Vector3, target_pos: Vector3, is_first_person: bool, accent: Color = Color("#facc15")) -> Vector3:
	_t += delta
	if target_pos == Vector3.INF:
		set_nav_active(false)
		return Vector3.ZERO
	_active = true

	var path := compute_street_path(player_pos, target_pos)
	_last_path = path

	# Update vertical beacon pillar at destination (fades cleanly when player gets close!)
	var dist_total := Vector2(target_pos.x - player_pos.x, target_pos.z - player_pos.z).length()
	var near_fade := clampf((dist_total - 4.0) / 14.0, 0.08, 1.0)
	_beacon_root.visible = true
	_beacon_root.position = Vector3(target_pos.x, 0.0, target_pos.z)
	var pulse := (0.18 + 0.10 * sin(_t * 3.8)) * near_fade
	_beacon_mat.albedo_color = Color(accent.r * 1.4, accent.g * 1.4, accent.b * 1.4, pulse)
	if _beacon_ring != null:
		var rs := 0.92 + 0.22 * (0.5 + 0.5 * sin(_t * 4.5))
		_beacon_ring.scale = Vector3(rs, 1.0, rs)
		_beacon_ring.position.y = 0.22 + fmod(_t * 1.8, 2.8)
		_beacon_ring.visible = dist_total > 4.5

	# Compute immediate next waypoint direction
	var next_pt := target_pos
	for i in range(1, path.size()):
		if Vector2(path[i].x - player_pos.x, path[i].z - player_pos.z).length() > 3.2:
			next_pt = path[i]
			break
	var dir_to_next := next_pt - player_pos
	dir_to_next.y = 0.0
	if dir_to_next.length_squared() > 0.01:
		dir_to_next = dir_to_next.normalized()
	else:
		dir_to_next = Vector3.FORWARD

	# Foot-ring pointer arrow (shown in 3rd-person when > 4m away)
	_player_arrow.visible = (not is_first_person) and dist_total > 4.2
	_player_arrow.position = Vector3(player_pos.x, 0.08 + sin(_t * 5.0) * 0.04, player_pos.z)
	_player_arrow.rotation.y = atan2(dir_to_next.x, dir_to_next.z)

	# Sample animated chevron markers along street path
	var scroll := fmod(_t * 5.2, CHEVRON_SPACING)
	var cursor_dist := 2.6 + scroll
	var seg_idx := 0
	var seg_start_d := 0.0
	var chev_idx := 0

	while chev_idx < CHEVRON_COUNT and seg_idx < path.size() - 1:
		var p0 := path[seg_idx]
		var p1 := path[seg_idx + 1]
		var seg_vec := p1 - p0
		var seg_len := Vector2(seg_vec.x, seg_vec.z).length()
		if seg_len < 0.05:
			seg_idx += 1
			continue
		if cursor_dist <= seg_start_d + seg_len:
			var frac := (cursor_dist - seg_start_d) / seg_len
			var pos := p0.lerp(p1, frac)
			var c_node := _chevrons[chev_idx]
			c_node.visible = true
			c_node.position = Vector3(pos.x, 0.14, pos.z)
			c_node.rotation.y = atan2(seg_vec.x, seg_vec.z)
			var wave := 0.52 + 0.45 * sin(_t * 7.0 - float(chev_idx) * 0.72)
			var fade := clampf(1.0 - float(chev_idx) / float(CHEVRON_COUNT + 2), 0.25, 1.0)
			_chev_mats[chev_idx].albedo_color = Color(accent.r * 1.65, accent.g * 1.65, accent.b * 1.65, wave * fade)
			chev_idx += 1
			cursor_dist += CHEVRON_SPACING
		else:
			seg_start_d += seg_len
			seg_idx += 1

	for i in range(chev_idx, CHEVRON_COUNT):
		_chevrons[i].visible = false

	return dir_to_next
