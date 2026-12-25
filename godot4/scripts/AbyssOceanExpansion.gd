class_name AbyssOceanExpansion
extends Node3D

# Modular deep-sea expansion for 《渊蓝温室 · 潮汐穹顶》 (AbyssDome)
# Preserves all original assets while expanding the 54m seabed basin into 5 wonder zones:
#   1. 维多利亚沉船秘舱 (North/NW) - open deck extension, anchor, brass bell, crates, swim-through ribs, lanternfish
#   2. 三连古海蚀石拱 & 铭文柱 (East) - 2 extra arches curving from the original arch, inscription pillars, coral rings, formation mantas, twin glowing sea turtles
#   3. 微光热泉裂谷 (SW) - layered volcanic canyon, black smokers, soft radial alpha plumes, functional updraft column
#   4. 幽蓝水母海沟 (SE) - sunken sapphire ridge trench, dense pulsing jelly colony, rare Golden-Veined Emperor Jellyfish
#   5. 穹顶外环 (Center) - clean sightline bollard + relic #5
# Also builds the 1F illuminated Glass Relic Display Case next to the central Bio-Tower.

const SEABED_Y := -1.20
const AbyssMarineFaunaScript := preload("res://scripts/AbyssMarineFauna.gd")
const ARCH1_POS := Vector3(16.5, -1.10, -13.5)
const ARCH1_ROT_Y := -35.0
const ARCH2_POS := Vector3(21.8, -1.10, -19.2)
const ARCH2_ROT_Y := -43.0
const ARCH3_POS := Vector3(27.8, -1.10, -24.4)
const ARCH3_ROT_Y := -49.0

const RIFT_CENTER := Vector3(-20.5, SEABED_Y, 16.5)
const TRENCH_CENTER := Vector3(19.5, SEABED_Y, 17.5)
const WRECK_BAY_POS := Vector3(-11.8, SEABED_Y, -24.0)
const DOME_RELIC_POS := Vector3(9.8, SEABED_Y, -13.6)

# Relic definitions (id, title, zone, world_pos, accent_color)
const RELIC_SPECS := [
	{"id": "wreck_bell",    "name": "沉船铜铃漂流瓶", "zone": "维多利亚沉船秘舱", "pos": Vector3(-10.4, 0.35, -22.2), "col": Color(0.98, 0.78, 0.36)},
	{"id": "arch_conch",    "name": "铭文海螺星图瓶", "zone": "三连古海蚀石拱",   "pos": Vector3(24.6, 0.70, -20.2),  "col": Color(0.36, 0.90, 0.98)},
	{"id": "rift_prism",    "name": "热泉棱镜矿晶瓶", "zone": "微光热泉裂谷",     "pos": Vector3(-19.2, 0.50, 14.8),  "col": Color(0.98, 0.62, 0.30)},
	{"id": "trench_amber",  "name": "渊蓝琥珀罗盘瓶", "zone": "幽蓝水母海沟",     "pos": Vector3(18.0, 0.45, 16.0),   "col": Color(0.68, 0.58, 1.00)},
	{"id": "dome_compass",  "name": "白潮首航纪念瓶", "zone": "穹顶外环北东",     "pos": Vector3(9.8, 0.25, -13.6),   "col": Color(0.42, 0.96, 0.84)},
]

var _rng := RandomNumberGenerator.new()
var _bio_glow_mats: Array[StandardMaterial3D] = []
var _bubble_tex: GradientTexture2D
var _manta_arch_list: Array[Dictionary] = []
var _turtle_list: Array[Dictionary] = []
var _trench_jellies: Array[Dictionary] = []
var _emperor_jelly: Node3D
var _emperor_mats: Array[StandardMaterial3D] = []
var _emperor_tentacles: Array[Node3D] = []
var _lanternfish_list: Array[Dictionary] = []
var _lanternfish_wake := 0.0
var _lanternfish_center := Vector3(-8.8, 1.85, -22.2)

# World relic nodes & 1F cabinet slots
var _relic_nodes := {}        # id -> Node3D (outdoor)
var _cabinet_slots := {}      # id -> {"relic": Node3D, "ring": MeshInstance3D, "light": OmniLight3D}
var _cabinet_title_label: Label3D
var _cabinet_pos := Vector3(4.65, 0.0, -1.95)
var _collected_relics: Dictionary = {} # id -> bool

# Collision records exported to submarine:
#   boxes: {"xf_inv": Transform3D, "half": Vector3}
#   cyls:  {"p0": Vector3, "p1": Vector3, "r": float}
#   ellipsoids: {"pos": Vector3, "radii": Vector3}
var solid_boxes: Array[Dictionary] = []
var solid_cyls: Array[Dictionary] = []
var solid_ellipsoids: Array[Dictionary] = []

# Thermal vent plume columns for functional updraft
var thermal_vents: Array[Dictionary] = [] # {"pos": Vector3, "r": float, "max_y": float, "strength": float}

# Key observation target anchors/nodes exposed to AbyssObservation
var target_wreck_school_anchor: Node3D
var target_trench_anchor: Node3D
var target_thermal_anchor: Node3D
var target_lanternfish_anchor: Node3D
var target_arch_center := Vector3(22.0, 2.8, -19.0)
var _fauna: Node3D


func build_all(rock_mat: Material, wood_mat: Material, bio_glow_out: Array[StandardMaterial3D]) -> void:
	_rng.seed = 202604
	_bio_glow_mats = bio_glow_out
	_bubble_tex = _make_soft_radial_tex(Color(0.82, 0.96, 1.0, 1.0), 64)

	_build_shipwreck_secret_bay(rock_mat, wood_mat)
	_build_three_stone_arches(rock_mat)
	_build_thermal_rift(rock_mat)
	_build_jellyfish_trench(rock_mat)
	_build_dome_ring_bollard(rock_mat)
	_build_rare_creatures()
	_fauna = AbyssMarineFaunaScript.new()
	_fauna.name = "AbyssMarineFauna"
	add_child(_fauna)
	_fauna.call("build_all", _bio_glow_mats)
	_build_world_relics()
	_build_1f_relic_cabinet()


func get_cabinet_pos() -> Vector3:
	return _cabinet_pos


func get_arch_mantas() -> Array[Dictionary]:
	return _manta_arch_list


func get_turtles() -> Array[Dictionary]:
	return _turtle_list


func get_emperor_jelly() -> Node3D:
	return _emperor_jelly


func get_lanternfish_anchor() -> Vector3:
	return target_lanternfish_anchor.global_position if target_lanternfish_anchor != null else _lanternfish_center


func get_lanternfish_wake() -> float:
	return _lanternfish_wake


func get_fauna() -> Node3D:
	return _fauna


func get_bonus_anchor(id: String) -> Dictionary:
	if _fauna != null and _fauna.has_method("get_bonus_anchor"):
		return _fauna.call("get_bonus_anchor", id)
	return {"pos": Vector3.ZERO, "valid": false}


func get_relic_world_pos(relic_id: String) -> Vector3:
	for sp in RELIC_SPECS:
		if String(sp["id"]) == relic_id:
			return sp["pos"]
	return Vector3.ZERO


func get_relic_spec(relic_id: String) -> Dictionary:
	for sp in RELIC_SPECS:
		if String(sp["id"]) == relic_id:
			return sp
	return {}


func is_relic_collected(relic_id: String) -> bool:
	return bool(_collected_relics.get(relic_id, false))


func sync_collected_relics(relic_ids: Array[String]) -> void:
	_collected_relics.clear()
	for rid in relic_ids:
		_collected_relics[rid] = true
	var count := 0
	for sp in RELIC_SPECS:
		var rid := String(sp["id"])
		var got := is_relic_collected(rid)
		if got:
			count += 1
		if _relic_nodes.has(rid):
			(_relic_nodes[rid] as Node3D).visible = not got
		if _cabinet_slots.has(rid):
			var slot: Dictionary = _cabinet_slots[rid]
			(slot["relic"] as Node3D).visible = got
			(slot["ring"] as MeshInstance3D).visible = not got
			var sl: OmniLight3D = slot["light"]
			sl.light_energy = 1.6 if got else 0.25
	if _cabinet_title_label != null:
		_cabinet_title_label.text = "深海遗物陈列 · %d / 5" % count


func sample_thermal_updraft(world_pos: Vector3) -> float:
	var boost := 0.0
	for v in thermal_vents:
		var vp: Vector3 = v["pos"]
		var r: float = float(v["r"])
		var max_y: float = float(v["max_y"])
		if world_pos.y >= vp.y - 0.5 and world_pos.y <= max_y:
			var d := Vector2(world_pos.x - vp.x, world_pos.z - vp.z).length()
			if d < r:
				var horiz_k := 1.0 - smoothstep(r * 0.25, r, d)
				var vert_k := 1.0 - smoothstep(max_y * 0.55, max_y, world_pos.y)
				boost = maxf(boost, horiz_k * vert_k * float(v["strength"]))
	return boost


func register_rock_ellipsoid(pos: Vector3, radii: Vector3) -> void:
	solid_ellipsoids.append({"pos": pos, "radii": radii})


func _make_soft_radial_tex(tint: Color, res := 64) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.30, 0.68, 1.0])
	g.colors = PackedColorArray([
		Color(tint.r, tint.g, tint.b, 0.92),
		Color(tint.r, tint.g, tint.b, 0.55),
		Color(tint.r * 0.85, tint.g * 0.92, tint.b, 0.16),
		Color(tint.r * 0.70, tint.g * 0.82, tint.b, 0.0),
	])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.98, 0.5)
	gt.width = res
	gt.height = res
	return gt


func _make_solid(col: Color, rough := 0.55, metal := 0.0, emit := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 0.995:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.001:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO, collide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if collide:
		solid_boxes.append({"node": mi, "half": sz * 0.5})
	return mi


func _add_cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs := 12, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cyl_collider(parent: Node3D, local_p0: Vector3, local_p1: Vector3, r: float) -> void:
	solid_cyls.append({"node": parent, "p0": local_p0, "p1": local_p1, "r": r})


func _register_original_wreck_and_arch() -> void:
	# Exact world-space collision volumes matching original AbyssDomeShowcase.gd shipwreck & arch #1
	var wr_dummy := Node3D.new()
	wr_dummy.position = Vector3(-5.5, -0.85, -20.5)
	wr_dummy.rotation_degrees = Vector3(6.0, 26.0, -14.0)
	add_child(wr_dummy)
	var hull_n := Node3D.new()
	hull_n.position = Vector3(0.0, 0.8, 0.0)
	wr_dummy.add_child(hull_n)
	solid_boxes.append({"node": hull_n, "half": Vector3(4.8, 0.8, 1.9)})
	# Tilted mainmast collider
	var mast_dir := Vector3(-sin(deg_to_rad(22.0)), cos(deg_to_rad(22.0)), 0.0)
	var mast_c := Vector3(-1.2, 5.2, 0.0)
	_add_cyl_collider(wr_dummy, mast_c - mast_dir * 4.8, mast_c + mast_dir * 4.8, 0.34)
	# Original stone arch #1 pillars + lintel (clear 4m × 5.4m swim-through!)
	var ar1 := Node3D.new()
	ar1.position = ARCH1_POS
	ar1.rotation_degrees = Vector3(0.0, ARCH1_ROT_Y, 0.0)
	add_child(ar1)
	for side_cfg in [
		{"pos": Vector3(-2.6, 3.1, 0.0), "half": Vector3(0.6, 3.1, 0.6)},
		{"pos": Vector3(2.6, 2.6, 0.0),  "half": Vector3(0.6, 2.6, 0.6)},
		{"pos": Vector3(0.0, 6.0, 0.0),  "half": Vector3(3.4, 0.55, 0.65)},
	]:
		var n := Node3D.new()
		n.position = side_cfg["pos"]
		ar1.add_child(n)
		solid_boxes.append({"node": n, "half": side_cfg["half"]})


# ---------- 1. Shipwreck Secret Bay (North / NW) ----------

func _build_shipwreck_secret_bay(rock_mat: Material, wood_mat: Material) -> void:
	_register_original_wreck_and_arch()
	var bay := Node3D.new()
	bay.name = "ShipwreckSecretBay"
	bay.position = WRECK_BAY_POS
	bay.rotation_degrees = Vector3(2.0, 32.0, 0.0)
	add_child(bay)

	var rust_m := _make_solid(Color(0.24, 0.16, 0.12), 0.86, 0.62)
	var brass_m := _make_solid(Color(0.76, 0.58, 0.26), 0.36, 0.84)
	var rope_m := _make_solid(Color(0.42, 0.34, 0.22), 0.92, 0.0)
	var warm_amber := _make_solid(Color(0.95, 0.66, 0.28, 0.72), 0.16, 0.0, Color(1.0, 0.66, 0.22), 1.15, 0.72)
	_bio_glow_mats.append(warm_amber)

	# Open weathered timber plank apron extending flush from seabed beside original wreck
	_add_box(bay, Vector3(11.6, 0.22, 6.8), Vector3(0.0, 0.08, 0.0), wood_mat, Vector3.ZERO, false)
	for pi in range(5):
		_add_box(bay, Vector3(0.32, 0.30, 6.6), Vector3(-4.6 + float(pi) * 2.3, 0.18, 0.0), wood_mat, Vector3(0.0, _rng.randf_range(-1.5, 1.5), 0.0), false)

	# 4 Wide Soaring Open Rib-Arches — submarine glides cleanly right down the middle! (6.2m wide × 5.2m tall!)
	for ri in range(4):
		var rx := -4.0 + float(ri) * 2.65
		for sz_v in [-1.0, 1.0]:
			var sz: float = float(sz_v)
			var rib_tilt: float = sz * 18.0
			_add_box(bay, Vector3(0.34, 4.9, 0.38), Vector3(rx, 2.35, sz * 3.05), wood_mat, Vector3(rib_tilt, 0.0, _rng.randf_range(-2.0, 2.0)), true)
			_add_box(bay, Vector3(0.36, 2.3, 0.36), Vector3(rx, 4.95, sz * 1.95), wood_mat, Vector3(sz * 48.0, 0.0, 0.0), true)
		if ri < 3:
			_add_box(bay, Vector3(2.8, 0.24, 0.32), Vector3(rx + 1.3, 5.45, 0.0), wood_mat, Vector3(0.0, 0.0, _rng.randf_range(-3.0, 3.0)), false)

	# Forged rusty iron Victorian anchor embedded beside the bay entrance + heavy chain links
	var anc := Node3D.new()
	anc.position = Vector3(4.8, 0.12, 3.85)
	anc.rotation_degrees = Vector3(14.0, -32.0, -24.0)
	bay.add_child(anc)
	_add_cyl(anc, 0.10, 0.12, 2.95, Vector3(0.0, 1.45, 0.0), rust_m, 10)
	_add_box(anc, Vector3(1.55, 0.16, 0.16), Vector3(0.0, 2.55, 0.0), rust_m)
	var fl_tm := TorusMesh.new()
	fl_tm.inner_radius = 0.72; fl_tm.outer_radius = 0.88; fl_tm.rings = 18
	var fluke := MeshInstance3D.new()
	fluke.mesh = fl_tm; fluke.material_override = rust_m
	fluke.position = Vector3(0.0, 0.65, 0.0); fluke.scale = Vector3(1.0, 0.65, 0.32)
	fluke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anc.add_child(fluke)
	for ci in range(7):
		var cl := MeshInstance3D.new()
		var ctm := TorusMesh.new()
		ctm.inner_radius = 0.11; ctm.outer_radius = 0.16; ctm.rings = 10
		cl.mesh = ctm; cl.material_override = rust_m
		cl.position = Vector3(4.2 - float(ci) * 0.34, 0.14 + float(ci) * 0.04, 3.45 - float(ci) * 0.18)
		cl.rotation_degrees = Vector3(90.0 if ci % 2 == 0 else 15.0, float(ci) * 28.0, 0.0)
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bay.add_child(cl)

	# Hanging Brass Ship's Bell on an arched teak davit beside Relic #1
	var bell_p := Vector3(1.65, 0.20, 2.25)
	_add_cyl(bay, 0.09, 0.12, 2.45, bell_p + Vector3(0.0, 1.22, 0.0), wood_mat, 8)
	_add_box(bay, Vector3(0.95, 0.14, 0.16), bell_p + Vector3(-0.36, 2.38, 0.0), wood_mat)
	_add_cyl(bay, 0.03, 0.03, 0.36, bell_p + Vector3(-0.66, 2.16, 0.0), rope_m, 6)
	_add_cyl(bay, 0.12, 0.30, 0.44, bell_p + Vector3(-0.66, 1.82, 0.0), brass_m, 16)
	var b_rim := MeshInstance3D.new()
	var br_m := TorusMesh.new(); br_m.inner_radius = 0.26; br_m.outer_radius = 0.33; br_m.rings = 16
	b_rim.mesh = br_m; b_rim.material_override = brass_m; b_rim.position = bell_p + Vector3(-0.66, 1.62, 0.0)
	b_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bay.add_child(b_rim)

	# Wooden cargo crates tucked neatly along the outer bay edges (zero obstruction in swim lane!)
	var crates := [
		{"pos": Vector3(-3.4, 0.56, -2.05), "sz": Vector3(1.15, 0.92, 0.95), "rot": Vector3(0, 14, -4)},
		{"pos": Vector3(-2.1, 0.44, -2.35), "sz": Vector3(0.84, 0.72, 0.78), "rot": Vector3(0, -18, 0)},
		{"pos": Vector3(3.1, 0.52, -2.10),  "sz": Vector3(1.05, 0.88, 0.92), "rot": Vector3(4, 28, 0)},
		{"pos": Vector3(-3.2, 0.46, 2.20),  "sz": Vector3(0.95, 0.78, 0.86), "rot": Vector3(0, -24, 3)},
	]
	for cr in crates:
		_add_box(bay, cr["sz"], cr["pos"], wood_mat, cr["rot"], true)
		_add_box(bay, (cr["sz"] as Vector3) + Vector3(0.06, -0.35, 0.06), cr["pos"], rust_m, cr["rot"], false)

	# Scattered glowing amber salvage lanterns / tiny mineral pearls near crates
	for gi in range(3):
		var sp := Vector3(-1.4 + float(gi) * 1.45, 0.34, -2.05 + float(gi % 2) * 0.4)
		var gm := MeshInstance3D.new()
		var gsm := SphereMesh.new(); gsm.radius = 0.14; gsm.height = 0.28
		gm.mesh = gsm; gm.material_override = warm_amber; gm.position = sp
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bay.add_child(gm)
	var bay_light := OmniLight3D.new()
	bay_light.position = Vector3(0.0, 2.5, 0.0)
	bay_light.light_color = Color(0.56, 0.80, 0.96)
	bay_light.light_energy = 1.65
	bay_light.omni_range = 14.0
	bay.add_child(bay_light)

	# Small sunken rock mounds framing outer wreck flanks
	for rp in [Vector3(-6.8, -0.1, -3.2), Vector3(6.2, -0.2, -3.6)]:
		var rmi := MeshInstance3D.new()
		var rsm := SphereMesh.new(); rsm.radius = 1.0; rsm.height = 2.0; rsm.radial_segments = 10; rsm.rings = 6
		rmi.mesh = rsm; rmi.material_override = rock_mat; rmi.position = rp
		rmi.scale = Vector3(2.2, 1.35, 1.9); rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bay.add_child(rmi)
		register_rock_ellipsoid(bay.to_global(rp), Vector3(2.2, 1.35, 1.9))

	# Dedicated observation anchor for wreck fish school
	target_wreck_school_anchor = Node3D.new()
	target_wreck_school_anchor.position = Vector3(0.0, 2.4, 0.0)
	bay.add_child(target_wreck_school_anchor)
	target_lanternfish_anchor = Node3D.new()
	target_lanternfish_anchor.position = Vector3(-0.2, 2.1, 0.2)
	bay.add_child(target_lanternfish_anchor)
	_lanternfish_center = bay.to_global(Vector3(-0.2, 2.1, 0.2))


# ---------- 2. Triple Ancient Stone Archways & Inscription Pillars (East) ----------

func _build_three_stone_arches(rock_mat: Material) -> void:
	var arches := Node3D.new()
	arches.name = "TripleStoneArches"
	add_child(arches)

	var glyph_cyan := _make_solid(Color(0.28, 0.90, 1.0), 0.26, 0.0, Color(0.22, 0.88, 1.0), 1.65)
	var glyph_gold := _make_solid(Color(0.98, 0.80, 0.42), 0.28, 0.12, Color(1.0, 0.76, 0.30), 1.35)
	var coral_pink := _make_solid(Color(0.90, 0.42, 0.66), 0.56, 0.0, Color(0.96, 0.42, 0.70), 1.15)
	var coral_mint := _make_solid(Color(0.26, 0.92, 0.76), 0.52, 0.0, Color(0.22, 0.94, 0.78), 1.15)
	_bio_glow_mats.append(glyph_cyan)
	_bio_glow_mats.append(glyph_gold)
	_bio_glow_mats.append(coral_pink)
	_bio_glow_mats.append(coral_mint)

	# Glowing coral accent rings flanking original Arch #1 (non-destructive)
	var a1_ring_host := Node3D.new()
	a1_ring_host.position = ARCH1_POS
	a1_ring_host.rotation_degrees = Vector3(0.0, ARCH1_ROT_Y, 0.0)
	arches.add_child(a1_ring_host)
	_add_coral_ring_accents(a1_ring_host, 2.55, 2.85, coral_mint, glyph_cyan)

	# New Arch #2 & Arch #3 continuing smoothly into a sweeping sea-eroded colonnade!
	for cfg in [
		{"pos": ARCH2_POS, "rot": ARCH2_ROT_Y, "h_l": 6.6, "h_r": 6.1, "lintel_y": 6.6, "tilt": 4.5, "c_mat": coral_pink, "g_mat": glyph_gold},
		{"pos": ARCH3_POS, "rot": ARCH3_ROT_Y, "h_l": 7.0, "h_r": 6.8, "lintel_y": 7.1, "tilt": -3.5, "c_mat": coral_mint, "g_mat": glyph_cyan},
	]:
		var ar := Node3D.new()
		ar.position = cfg["pos"]
		ar.rotation_degrees = Vector3(0.0, float(cfg["rot"]), 0.0)
		arches.add_child(ar)
		var hl: float = float(cfg["h_l"])
		var hr: float = float(cfg["h_r"])
		var ly: float = float(cfg["lintel_y"])
		_add_box(ar, Vector3(1.28, hl, 1.32), Vector3(-2.85, hl * 0.5, 0.0), rock_mat, Vector3.ZERO, true)
		_add_box(ar, Vector3(1.28, hr, 1.32), Vector3(2.85, hr * 0.5, 0.0), rock_mat, Vector3.ZERO, true)
		_add_box(ar, Vector3(7.45, 1.18, 1.42), Vector3(0.0, ly, 0.0), rock_mat, Vector3(0.0, 0.0, float(cfg["tilt"])), true)
		# Carved stone plinth shoulders
		_add_box(ar, Vector3(1.75, 0.58, 1.75), Vector3(-2.85, 0.25, 0.0), rock_mat)
		_add_box(ar, Vector3(1.75, 0.58, 1.75), Vector3(2.85, 0.25, 0.0), rock_mat)
		# Subtle sea-carved glowing inscription collar wrapping arch pillars
		for sx in [-2.85, 2.85]:
			_add_box(ar, Vector3(1.36, 0.14, 1.40), Vector3(sx, 2.35, 0.0), cfg["g_mat"])
			_add_box(ar, Vector3(1.36, 0.10, 1.40), Vector3(sx, 3.85, 0.0), cfg["g_mat"])
		_add_coral_ring_accents(ar, 2.85, 3.15, cfg["c_mat"], cfg["g_mat"])

		var al := OmniLight3D.new()
		al.position = Vector3(0.0, 4.4, 0.0)
		al.light_color = Color(0.36, 0.84, 0.98)
		al.light_energy = 1.8
		al.omni_range = 15.0
		ar.add_child(al)

	# 6 Carved Glowing Inscription Pillars (`铭文柱`) flanking the colonnade path
	var pillar_pts := [
		Vector3(13.2, SEABED_Y, -16.8), Vector3(19.0, SEABED_Y, -10.8),
		Vector3(19.1, SEABED_Y, -22.8), Vector3(24.8, SEABED_Y, -16.0),
		Vector3(24.8, SEABED_Y, -27.8), Vector3(30.4, SEABED_Y, -20.8),
	]
	for pi in range(pillar_pts.size()):
		var pp: Vector3 = pillar_pts[pi]
		var ph := 3.6 + float(pi % 3) * 0.65
		var pnode := Node3D.new()
		pnode.position = pp
		pnode.rotation_degrees = Vector3(_rng.randf_range(-4, 4), float(pi) * 35.0, _rng.randf_range(-4, 4))
		arches.add_child(pnode)
		_add_cyl(pnode, 0.44, 0.56, ph, Vector3(0.0, ph * 0.5, 0.0), rock_mat, 8)
		_add_cyl_collider(pnode, Vector3.ZERO, Vector3(0.0, ph, 0.0), 0.54)
		for gi in range(3):
			var gy := 0.85 + float(gi) * 0.88
			var g_mat: StandardMaterial3D = glyph_cyan if (pi + gi) % 2 == 0 else glyph_gold
			_add_cyl(pnode, 0.49, 0.49, 0.09, Vector3(0.0, gy, 0.0), g_mat, 8)
		# Tiny luminous crystal finial crowning the inscription pillar
		var cr := MeshInstance3D.new()
		var csm := SphereMesh.new(); csm.radius = 0.22; csm.height = 0.52; csm.radial_segments = 6; csm.rings = 3
		cr.mesh = csm; cr.material_override = glyph_cyan if pi % 2 == 0 else glyph_gold
		cr.position = Vector3(0.0, ph + 0.22, 0.0)
		cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pnode.add_child(cr)

	# Relic #2 stone plinth right beside pillar #4
	_add_cyl(arches, 0.52, 0.64, 1.35, Vector3(24.6, SEABED_Y + 0.68, -20.2), rock_mat, 10)
	_add_cyl_collider(arches, Vector3(24.6, SEABED_Y, -20.2), Vector3(24.6, SEABED_Y + 1.35, -20.2), 0.62)


func _add_coral_ring_accents(ar: Node3D, base_x: float, top_y: float, c_mat: StandardMaterial3D, g_mat: StandardMaterial3D) -> void:
	# Graceful bioluminescent coral torus wreath framing each arch opening
	var tm := TorusMesh.new()
	tm.inner_radius = 2.05; tm.outer_radius = 2.18; tm.rings = 28
	var ring := MeshInstance3D.new()
	ring.mesh = tm; ring.material_override = g_mat
	ring.position = Vector3(0.0, top_y, 0.0)
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ring.scale = Vector3(1.06, 1.0, 0.48)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ar.add_child(ring)
	for sx in [-base_x + 0.3, base_x - 0.3]:
		for ci in range(4):
			var cy := 0.9 + float(ci) * 1.15
			var cm := _add_cyl(ar, 0.05, 0.11, 0.68, Vector3(sx, cy, 0.55), c_mat, 7, Vector3(32.0, 0.0, -24.0 if sx < 0 else 24.0))
			cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------- 3. Micro-Glowing Hydrothermal Rift (SW) ----------

func _build_thermal_rift(rock_mat: Material) -> void:
	var rift := Node3D.new()
	rift.name = "HydrothermalRift"
	rift.position = RIFT_CENTER
	add_child(rift)

	var basalt_dark := _make_solid(Color(0.11, 0.14, 0.18), 0.94, 0.08)
	var fissure_glow := _make_solid(Color(0.16, 0.78, 0.86), 0.25, 0.0, Color(0.18, 0.84, 0.92), 1.85)
	var mineral_warm := _make_solid(Color(0.95, 0.62, 0.28), 0.32, 0.0, Color(1.0, 0.58, 0.22), 1.65)
	_bio_glow_mats.append(fissure_glow)
	_bio_glow_mats.append(mineral_warm)

	# Dark sunken basin disc sitting cleanly flush on seabed (zero z-fight)
	var floor_m := _make_solid(Color(0.05, 0.10, 0.16), 0.92, 0.04)
	_add_cyl(rift, 7.6, 8.6, 0.08, Vector3(0.0, 0.04, 0.0), floor_m, 24)
	# Glowing jagged geothermal crack ribbons across the basin center
	for fi in range(4):
		var fa := float(fi) * 0.78 + 0.22
		_add_box(rift, Vector3(6.8 - float(fi) * 0.8, 0.06, 0.26), Vector3(cos(fa) * 0.8, 0.09, sin(fa) * 0.8), fissure_glow if fi % 2 == 0 else mineral_warm, Vector3(0.0, rad_to_deg(fa), 0.0))

	# Raised layered basalt canyon rim sloping into surrounding seabed (frames visual depth!)
	for bi in range(14):
		var ba := float(bi) * TAU / 14.0
		# Leave a scenic SW & NE swim-in entrance gap so Lumina-01 sails right in smoothly
		if absf(wrapf(ba - 0.85, -PI, PI)) < 0.42 or absf(wrapf(ba + 2.30, -PI, PI)) < 0.42:
			continue
		var br := _rng.randf_range(6.6, 8.4)
		var sx := _rng.randf_range(1.6, 2.8)
		var sy := _rng.randf_range(1.1, 2.65)
		var sz := _rng.randf_range(1.6, 2.8)
		var rp := Vector3(cos(ba) * br, sy * 0.40, sin(ba) * br)
		var rmi := MeshInstance3D.new()
		var rsm := SphereMesh.new(); rsm.radius = 1.0; rsm.height = 2.0; rsm.radial_segments = 10; rsm.rings = 6
		rmi.mesh = rsm; rmi.material_override = basalt_dark if bi % 2 == 0 else rock_mat
		rmi.position = rp; rmi.scale = Vector3(sx, sy, sz)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rift.add_child(rmi)
		register_rock_ellipsoid(rift.to_global(rp), Vector3(sx, sy, sz))

	# Soft radial billboard material for mineral shimmer plumes (NO square solid quads!)
	var plume_mat := StandardMaterial3D.new()
	plume_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plume_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	plume_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plume_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	plume_mat.albedo_texture = _make_soft_radial_tex(Color(0.45, 0.94, 0.98, 1.0), 64)
	plume_mat.vertex_color_use_as_albedo = true
	plume_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var warm_plume_mat := plume_mat.duplicate() as StandardMaterial3D
	warm_plume_mat.albedo_texture = _make_soft_radial_tex(Color(1.0, 0.78, 0.42, 1.0), 64)

	var vent_cfgs := [
		{"pos": Vector3(0.0, 0.0, 0.0),   "h": 2.9, "r": 0.72, "warm": false, "str": 3.4},
		{"pos": Vector3(-2.6, 0.0, 1.8),  "h": 2.2, "r": 0.56, "warm": true,  "str": 2.6},
		{"pos": Vector3(2.4, 0.0, -1.6),  "h": 2.5, "r": 0.62, "warm": false, "str": 2.8},
		{"pos": Vector3(-1.4, 0.0, -2.8), "h": 1.8, "r": 0.48, "warm": true,  "str": 2.2},
		{"pos": Vector3(2.1, 0.0, 2.5),   "h": 2.0, "r": 0.52, "warm": false, "str": 2.4},
	]
	for vc in vent_cfgs:
		var vp: Vector3 = vc["pos"]
		var vh: float = float(vc["h"])
		var vr: float = float(vc["r"])
		var is_w: bool = bool(vc["warm"])
		_add_cyl(rift, vr * 0.42, vr * 1.15, vh, vp + Vector3(0.0, vh * 0.46, 0.0), basalt_dark, 9)
		_add_cyl_collider(rift, vp, vp + Vector3(0.0, vh, 0.0), vr * 0.78)
		# Glowing mineral lip crown at chimney throat
		var crown := MeshInstance3D.new()
		var ctm := TorusMesh.new(); ctm.inner_radius = vr * 0.24; ctm.outer_radius = vr * 0.46; ctm.rings = 14
		crown.mesh = ctm; crown.material_override = mineral_warm if is_w else fissure_glow
		crown.position = vp + Vector3(0.0, vh * 0.94, 0.0)
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rift.add_child(crown)

		# Soft rising mineral bubble & bioluminescent dust column
		var gp := GPUParticles3D.new()
		gp.position = vp + Vector3(0.0, vh + 0.1, 0.0)
		gp.amount = 54; gp.lifetime = 5.2; gp.preprocess = 3.5
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_radius = vr * 0.36; pm.emission_ring_inner_radius = 0.04
		pm.direction = Vector3(0.0, 1.0, 0.0); pm.spread = 14.0
		pm.gravity = Vector3(0.0, 0.38, 0.0)
		pm.initial_velocity_min = 1.4; pm.initial_velocity_max = 2.6
		pm.scale_min = 0.55; pm.scale_max = 1.45
		var cg := Gradient.new()
		cg.offsets = PackedFloat32Array([0.0, 0.22, 0.75, 1.0])
		cg.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.72), Color(0.85, 0.96, 1.0, 0.36), Color(0.7, 0.9, 1.0, 0.0)])
		var cgt := GradientTexture1D.new(); cgt.gradient = cg
		pm.color_ramp = cgt
		gp.process_material = pm
		var qm := QuadMesh.new(); qm.size = Vector2(0.56, 0.56)
		qm.material = warm_plume_mat if is_w else plume_mat
		gp.draw_pass_1 = qm
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rift.add_child(gp)

		# Register functional buoyant updraft zone
		thermal_vents.append({
			"pos": RIFT_CENTER + vp,
			"r": 4.2,
			"max_y": 11.8,
			"strength": float(vc["str"]),
		})

	var rift_light := OmniLight3D.new()
	rift_light.position = Vector3(0.0, 3.8, 0.0)
	rift_light.light_color = Color(0.32, 0.92, 0.98)
	rift_light.light_energy = 3.2
	rift_light.omni_range = 19.0
	rift.add_child(rift_light)
	var warm_l := OmniLight3D.new()
	warm_l.position = Vector3(-2.4, 2.8, 1.8)
	warm_l.light_color = Color(1.0, 0.68, 0.32)
	warm_l.light_energy = 2.4
	warm_l.omni_range = 14.0
	rift.add_child(warm_l)

	target_thermal_anchor = Node3D.new()
	target_thermal_anchor.position = Vector3(0.0, 4.6, 0.0)
	rift.add_child(target_thermal_anchor)


# ---------- 4. Sapphire Bioluminescent Jellyfish Trench (SE) ----------

func _build_jellyfish_trench(rock_mat: Material) -> void:
	var tr := Node3D.new()
	tr.name = "JellyfishTrench"
	tr.position = TRENCH_CENTER
	add_child(tr)

	var abyss_floor := _make_solid(Color(0.03, 0.06, 0.16), 0.94, 0.02, Color(0.06, 0.24, 0.56), 0.45)
	_bio_glow_mats.append(abyss_floor)
	_add_cyl(tr, 8.8, 9.6, 0.07, Vector3(0.0, 0.035, 0.0), abyss_floor, 28)

	# Soft bioluminescent trench glow ring inlaid into sand
	var glow_ring := MeshInstance3D.new()
	var gtm := TorusMesh.new(); gtm.inner_radius = 6.0; gtm.outer_radius = 6.45; gtm.rings = 32
	var grm := _make_solid(Color(0.18, 0.72, 1.0, 0.45), 0.2, 0.0, Color(0.22, 0.78, 1.0), 1.5, 0.45)
	_bio_glow_mats.append(grm)
	glow_ring.mesh = gtm; glow_ring.material_override = grm; glow_ring.position.y = 0.08
	glow_ring.scale = Vector3(1.0, 0.25, 1.0)
	glow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tr.add_child(glow_ring)

	# Sculpted surrounding indigo ridge rocks framing the sunken trench
	for ri in range(12):
		var ra := float(ri) * TAU / 12.0
		if absf(wrapf(ra + 2.35, -PI, PI)) < 0.45:
			continue # Clean approach corridor from conservatory
		var rr := _rng.randf_range(7.8, 9.8)
		var sx := _rng.randf_range(1.6, 2.9)
		var sy := _rng.randf_range(1.0, 2.4)
		var sz := _rng.randf_range(1.6, 2.9)
		var rp := Vector3(cos(ra) * rr, sy * 0.36, sin(ra) * rr)
		var rmi := MeshInstance3D.new()
		var rsm := SphereMesh.new(); rsm.radius = 1.0; rsm.height = 2.0; rsm.radial_segments = 10; rsm.rings = 6
		rmi.mesh = rsm; rmi.material_override = rock_mat
		rmi.position = rp; rmi.scale = Vector3(sx, sy, sz)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tr.add_child(rmi)
		register_rock_ellipsoid(tr.to_global(rp), Vector3(sx, sy, sz))

	# Soft floating bioluminescent spore dust motes inside the trench
	var spore := GPUParticles3D.new()
	spore.position = Vector3(0.0, 2.4, 0.0)
	spore.amount = 64; spore.lifetime = 6.5; spore.preprocess = 3.5
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spm.emission_box_extents = Vector3(6.8, 3.8, 6.8)
	spm.gravity = Vector3(0.0, 0.08, 0.0)
	spm.initial_velocity_min = 0.08; spm.initial_velocity_max = 0.25
	spm.spread = 180.0
	spore.process_material = spm
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.albedo_texture = _make_soft_radial_tex(Color(0.38, 0.88, 1.0, 1.0), 48)
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var sqm := QuadMesh.new(); sqm.size = Vector2(0.28, 0.28); sqm.material = smat
	spore.draw_pass_1 = sqm; spore.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tr.add_child(spore)

	# Dense pulsing colony of 18 glowing jellyfish drifting gracefully in the trench!
	var j_cols := [Color(0.24, 0.86, 1.0), Color(0.62, 0.48, 1.0), Color(0.38, 1.0, 0.84), Color(0.96, 0.48, 0.82)]
	for ji in range(18):
		var jn := _create_jelly_mesh(j_cols[ji % j_cols.size()], _rng.randf_range(0.85, 1.55), 1.45)
		tr.add_child(jn)
		_trench_jellies.append({
			"node": jn,
			"r": _rng.randf_range(1.6, 6.2),
			"angle": _rng.randf_range(0.0, TAU),
			"speed": _rng.randf_range(0.10, 0.24) * (1.0 if ji % 2 == 0 else -1.0),
			"base_y": _rng.randf_range(1.8, 7.6),
			"phase": _rng.randf_range(0.0, TAU),
			"base_sc": _rng.randf_range(0.85, 1.55),
		})

	var tl := OmniLight3D.new()
	tl.position = Vector3(0.0, 4.8, 0.0)
	tl.light_color = Color(0.34, 0.72, 1.0)
	tl.light_energy = 3.1
	tl.omni_range = 20.0
	tr.add_child(tl)

	target_trench_anchor = Node3D.new()
	target_trench_anchor.position = Vector3(0.0, 4.2, 0.0)
	tr.add_child(target_trench_anchor)


# ---------- 5. Clean Dome Outer Ring Relic Bollard ----------

func _build_dome_ring_bollard(rock_mat: Material) -> void:
	var b := Node3D.new()
	b.position = DOME_RELIC_POS
	add_child(b)
	_add_cyl(b, 0.56, 0.72, 1.05, Vector3(0.0, 0.52, 0.0), rock_mat, 10)
	_add_cyl_collider(b, Vector3.ZERO, Vector3(0.0, 1.05, 0.0), 0.70)
	var trim := _make_solid(Color(0.36, 0.90, 0.96), 0.28, 0.12, Color(0.28, 0.88, 1.0), 1.35)
	_bio_glow_mats.append(trim)
	_add_cyl(b, 0.60, 0.60, 0.08, Vector3(0.0, 0.98, 0.0), trim, 12)


# ---------- 3 New Rare Wonders + Arch Formation Mantas ----------

func _create_jelly_mesh(col: Color, sc: float, emit_e := 1.25) -> Node3D:
	var jn := Node3D.new()
	jn.scale = Vector3.ONE * sc
	var bm := _make_solid(Color(col.r, col.g, col.b, 0.64), 0.12, 0.0, col, emit_e, 0.64)
	_bio_glow_mats.append(bm)
	var bell := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.34; sm.height = 0.38; sm.radial_segments = 16; sm.rings = 8; sm.is_hemisphere = true
	bell.mesh = sm; bell.material_override = bm
	bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jn.add_child(bell)
	for ti in range(6):
		var ta := float(ti) * TAU / 6.0
		var tr := 0.15 if ti > 0 else 0.0
		_add_cyl(jn, 0.013, 0.004, 0.95 + (0.25 if ti == 0 else 0.0), Vector3(cos(ta) * tr, -0.48, sin(ta) * tr), bm, 6)
	return jn


func _build_rare_creatures() -> void:
	var rc := Node3D.new()
	rc.name = "RareMarineLife"
	add_child(rc)

	# RARE #1: 金纹皇水母 (Golden-Veined Emperor Jellyfish in SE Trench!)
	_emperor_jelly = Node3D.new()
	_emperor_jelly.position = TRENCH_CENTER + Vector3(0.0, 4.9, 0.0)
	rc.add_child(_emperor_jelly)

	_emperor_jelly.scale = Vector3.ONE * 1.18
	var emp_shell := _make_solid(Color(1.0, 0.84, 0.36, 0.62), 0.10, 0.16, Color(1.0, 0.70, 0.18), 2.25, 0.62)
	var emp_core := _make_solid(Color(1.0, 0.95, 0.68, 0.92), 0.08, 0.0, Color(1.0, 0.86, 0.32), 3.4, 0.92)
	var emp_trim := _make_solid(Color(1.0, 0.82, 0.28), 0.16, 0.82, Color(1.0, 0.78, 0.24), 2.85)
	_emperor_mats = [emp_shell, emp_core, emp_trim]

	var bell_m := SphereMesh.new()
	bell_m.radius = 1.15; bell_m.height = 1.48; bell_m.radial_segments = 24; bell_m.rings = 12; bell_m.is_hemisphere = true
	var bell := MeshInstance3D.new()
	bell.mesh = bell_m; bell.material_override = emp_shell
	bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_emperor_jelly.add_child(bell)

	var core_m := SphereMesh.new(); core_m.radius = 0.52; core_m.height = 0.68; core_m.radial_segments = 16; core_m.rings = 8
	var core := MeshInstance3D.new(); core.mesh = core_m; core.material_override = emp_core
	core.position.y = 0.18; core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_emperor_jelly.add_child(core)

	# Gilded crown halo ring + 8 radial golden meridian veins over bell!
	var rim_tm := TorusMesh.new(); rim_tm.inner_radius = 1.06; rim_tm.outer_radius = 1.18; rim_tm.rings = 32
	var rim := MeshInstance3D.new(); rim.mesh = rim_tm; rim.material_override = emp_trim
	rim.position.y = 0.02; rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_emperor_jelly.add_child(rim)
	for vi in range(8):
		var va := float(vi) * TAU / 8.0
		var v_pivot := Node3D.new(); v_pivot.rotation.y = va
		_emperor_jelly.add_child(v_pivot)
		var vtm := TorusMesh.new(); vtm.inner_radius = 0.92; vtm.outer_radius = 0.97; vtm.rings = 18
		var vr := MeshInstance3D.new(); vr.mesh = vtm; vr.material_override = emp_trim
		vr.rotation_degrees = Vector3(90.0, 0.0, 0.0); vr.scale = Vector3(1.16, 0.72, 0.52)
		vr.position.y = 0.08; vr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v_pivot.add_child(vr)

	# 12 long flowing articulated golden ribbon tentacles
	for ti in range(12):
		var ta := float(ti) * TAU / 12.0
		var tr := 0.72 if ti % 2 == 0 else 0.36
		var t_root := Node3D.new()
		t_root.position = Vector3(cos(ta) * tr, -0.02, sin(ta) * tr)
		_emperor_jelly.add_child(t_root)
		var len_t := 3.15 if ti % 2 == 0 else 4.25
		_add_cyl(t_root, 0.032, 0.008, len_t * 0.55, Vector3(0.0, -len_t * 0.275, 0.0), emp_shell, 6)
		var tip := Node3D.new(); tip.position = Vector3(0.0, -len_t * 0.55, 0.0); t_root.add_child(tip)
		_add_cyl(tip, 0.018, 0.004, len_t * 0.45, Vector3(0.0, -len_t * 0.225, 0.0), emp_core, 6)
		t_root.set_meta("tip", tip)
		t_root.set_meta("phase", float(ti) * 0.65)
		_emperor_tentacles.append(t_root)

	var emp_l := OmniLight3D.new()
	emp_l.position = Vector3(0.0, 0.2, 0.0)
	emp_l.light_color = Color(1.0, 0.80, 0.36)
	emp_l.light_energy = 2.8
	emp_l.omni_range = 12.0
	_emperor_jelly.add_child(emp_l)

	# RARE #2: 双只发光海龟 (Twin Bioluminescent Sea Turtles gliding around East triple arches!)
	var t_shell_m := _make_solid(Color(0.10, 0.32, 0.38), 0.32, 0.16, Color(0.18, 0.82, 0.86), 0.65)
	var t_scute_m := _make_solid(Color(0.32, 0.96, 0.88), 0.18, 0.08, Color(0.28, 0.98, 0.92), 1.95)
	var t_skin_m := _make_solid(Color(0.18, 0.44, 0.46), 0.54, 0.04, Color(0.16, 0.56, 0.62), 0.32)
	_bio_glow_mats.append(t_scute_m)
	for ti in range(2):
		var tn := _build_glow_turtle(t_shell_m, t_scute_m, t_skin_m, 1.18 if ti == 0 else 0.94)
		rc.add_child(tn)
		_turtle_list.append({
			"node": tn,
			"phase": float(ti) * 0.85,
			"offset_r": 0.0 if ti == 0 else 1.85,
			"offset_y": 0.0 if ti == 0 else -0.65,
		})

	# RARE #3: 深海灯笼鱼微光群 (18 lanternfish emerging from Shipwreck Secret Bay under Warm Gold headlamp!)
	var lf_body := _make_solid(Color(0.18, 0.24, 0.36), 0.35, 0.22, Color(0.42, 0.56, 0.78), 0.25)
	var lf_lure := _make_solid(Color(1.0, 0.86, 0.42), 0.10, 0.0, Color(1.0, 0.80, 0.32), 3.4)
	var f_sm := SphereMesh.new(); f_sm.radius = 0.095; f_sm.height = 0.24; f_sm.radial_segments = 8; f_sm.rings = 5
	var lure_sm := SphereMesh.new(); lure_sm.radius = 0.038; lure_sm.height = 0.076; lure_sm.radial_segments = 8; lure_sm.rings = 4
	for li in range(18):
		var fn := Node3D.new()
		var bm := MeshInstance3D.new(); bm.mesh = f_sm; bm.material_override = lf_body
		bm.rotation_degrees = Vector3(90.0, 0.0, 0.0); bm.scale = Vector3(0.68, 1.35, 0.82)
		fn.add_child(bm)
		# Delicate arched glowing bioluminescent esca lure overhanging brow!
		_add_cyl(fn, 0.006, 0.008, 0.20, Vector3(0.0, 0.11, -0.14), lf_body, 5, Vector3(48.0, 0.0, 0.0))
		var lure := MeshInstance3D.new(); lure.mesh = lure_sm; lure.material_override = lf_lure
		lure.position = Vector3(0.0, 0.16, -0.22)
		lure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fn.add_child(lure)
		# Soft fin tail
		_add_box(fn, Vector3(0.015, 0.14, 0.14), Vector3(0.0, 0.0, 0.18), lf_body)
		rc.add_child(fn)
		_lanternfish_list.append({
			"node": fn,
			"lure_mat": lf_lure,
			"ang": float(li) * TAU / 18.0,
			"r": _rng.randf_range(0.85, 2.55),
			"y_off": _rng.randf_range(-0.65, 1.05),
			"speed": _rng.randf_range(0.65, 1.15),
			"phase": _rng.randf_range(0.0, TAU),
		})

	# Formation of 3 majestic Manta Rays looping gracefully STRAIGHT THROUGH the 3 stone arches!
	var m_top := _make_solid(Color(0.09, 0.17, 0.30), 0.32, 0.16, Color(0.18, 0.56, 0.82), 0.65)
	var m_bel := _make_solid(Color(0.76, 0.88, 0.96), 0.52, 0.04)
	_bio_glow_mats.append(m_top)
	for mi in range(3):
		var mn := _build_arch_manta(m_top, m_bel, 1.24 if mi == 0 else 1.04)
		rc.add_child(mn)
		_manta_arch_list.append({
			"node": mn,
			"wl": mn.get_meta("wl"),
			"wr": mn.get_meta("wr"),
			"t_off": float(mi) * 0.085,
			"lat": (0.0 if mi == 0 else (-1.25 if mi == 1 else 1.25)),
			"vert": (0.0 if mi == 0 else 0.55),
			"phase": float(mi) * 1.4,
		})


func _build_glow_turtle(shell_m: Material, scute_m: Material, skin_m: Material, sc: float) -> Node3D:
	var tn := Node3D.new()
	tn.scale = Vector3.ONE * sc
	# Sleek domed carapace (-Z forward)
	var cm := SphereMesh.new(); cm.radius = 0.62; cm.height = 1.56; cm.radial_segments = 14; cm.rings = 8
	var car := MeshInstance3D.new(); car.mesh = cm; car.material_override = shell_m
	car.rotation_degrees = Vector3(90.0, 0.0, 0.0); car.scale = Vector3(1.0, 1.05, 0.42)
	car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tn.add_child(car)
	# Luminous geometric carapace glow plates
	for sp in [
		Vector3(0.0, 0.25, -0.22), Vector3(0.0, 0.27, 0.08), Vector3(0.0, 0.21, 0.36),
		Vector3(-0.32, 0.19, -0.05), Vector3(0.32, 0.19, -0.05),
		Vector3(-0.26, 0.17, 0.24), Vector3(0.26, 0.17, 0.24),
	]:
		var pl := MeshInstance3D.new()
		var psm := SphereMesh.new(); psm.radius = 0.14; psm.height = 0.06; psm.radial_segments = 6; psm.rings = 3
		pl.mesh = psm; pl.material_override = scute_m; pl.position = sp
		pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tn.add_child(pl)
	# Head & eyes
	var hd := MeshInstance3D.new()
	var hsm := SphereMesh.new(); hsm.radius = 0.18; hsm.height = 0.42; hsm.radial_segments = 10; hsm.rings = 6
	hd.mesh = hsm; hd.material_override = skin_m
	hd.position = Vector3(0.0, 0.02, -0.88); hd.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	hd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tn.add_child(hd)
	# Sweeping articulated pectoral flippers!
	var fl_l := Node3D.new(); fl_l.position = Vector3(-0.46, 0.0, -0.34); tn.add_child(fl_l)
	var fl_r := Node3D.new(); fl_r.position = Vector3(0.46, 0.0, -0.34); tn.add_child(fl_r)
	var fsm := SphereMesh.new(); fsm.radius = 1.0; fsm.height = 2.0; fsm.radial_segments = 10; fsm.rings = 5
	var f1 := MeshInstance3D.new(); f1.mesh = fsm; f1.material_override = skin_m
	f1.position = Vector3(-0.56, 0.0, 0.18); f1.rotation_degrees = Vector3(0.0, 26.0, 0.0); f1.scale = Vector3(0.68, 0.06, 0.22)
	f1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fl_l.add_child(f1)
	var f2 := MeshInstance3D.new(); f2.mesh = fsm; f2.material_override = skin_m
	f2.position = Vector3(0.56, 0.0, 0.18); f2.rotation_degrees = Vector3(0.0, -26.0, 0.0); f2.scale = Vector3(0.68, 0.06, 0.22)
	f2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fl_r.add_child(f2)
	# Rear steering paddles
	for sx in [-0.26, 0.26]:
		var rf := MeshInstance3D.new(); rf.mesh = fsm; rf.material_override = skin_m
		rf.position = Vector3(sx, -0.02, 0.72); rf.rotation_degrees = Vector3(0.0, -sx * 60.0, 0.0); rf.scale = Vector3(0.24, 0.04, 0.16)
		rf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; tn.add_child(rf)
	tn.set_meta("fl_l", fl_l)
	tn.set_meta("fl_r", fl_r)
	return tn


func _build_arch_manta(m_top: Material, m_bel: Material, sc: float) -> Node3D:
	var mn := Node3D.new()
	mn.scale = Vector3.ONE * sc
	var bm := SphereMesh.new(); bm.radius = 0.52; bm.height = 1.60; bm.radial_segments = 12; bm.rings = 6
	var body := MeshInstance3D.new(); body.mesh = bm; body.material_override = m_top
	body.rotation_degrees = Vector3(90.0, 0.0, 0.0); body.scale = Vector3(1.1, 1.32, 0.26)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mn.add_child(body)
	var belly := MeshInstance3D.new(); belly.mesh = bm; belly.material_override = m_bel
	belly.position.y = -0.06; belly.rotation_degrees = Vector3(90.0, 0.0, 0.0); belly.scale = Vector3(0.95, 1.18, 0.15)
	belly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mn.add_child(belly)
	var wsm := SphereMesh.new(); wsm.radius = 1.0; wsm.height = 2.0; wsm.radial_segments = 10; wsm.rings = 5
	var wl := Node3D.new(); wl.position = Vector3(0.32, 0.0, 0.0); mn.add_child(wl)
	var wlm := MeshInstance3D.new(); wlm.mesh = wsm; wlm.material_override = m_top
	wlm.position = Vector3(1.15, 0.0, -0.08); wlm.rotation_degrees = Vector3(0.0, -16.0, 0.0); wlm.scale = Vector3(1.36, 0.055, 0.70)
	wlm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wl.add_child(wlm)
	var wr := Node3D.new(); wr.position = Vector3(-0.32, 0.0, 0.0); mn.add_child(wr)
	var wrm := MeshInstance3D.new(); wrm.mesh = wsm; wrm.material_override = m_top
	wrm.position = Vector3(-1.15, 0.0, -0.08); wrm.rotation_degrees = Vector3(0.0, 16.0, 0.0); wrm.scale = Vector3(1.36, 0.055, 0.70)
	wrm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wr.add_child(wrm)
	_add_cyl(mn, 0.015, 0.05, 2.2, Vector3(0.0, 0.0, -1.75), m_top, 6, Vector3(90.0, 0.0, 0.0))
	mn.set_meta("wl", wl)
	mn.set_meta("wr", wr)
	return mn


# ---------- 5 World Drift Bottles / Relics & 1F Glass Display Case ----------

func _build_relic_model(col: Color, scale_val := 1.0) -> Node3D:
	var rn := Node3D.new()
	rn.scale = Vector3.ONE * scale_val
	var glass_m := _make_solid(Color(col.r * 0.55 + 0.45, col.g * 0.55 + 0.45, col.b * 0.55 + 0.45, 0.46), 0.08, 0.16, col, 0.72, 0.46)
	var cork_m := _make_solid(Color(0.76, 0.58, 0.34), 0.68, 0.22)
	var core_m := _make_solid(col, 0.12, 0.10, col, 3.2)
	_add_cyl(rn, 0.13, 0.15, 0.36, Vector3(0.0, 0.0, 0.0), glass_m, 16)
	_add_cyl(rn, 0.065, 0.13, 0.16, Vector3(0.0, 0.24, 0.0), glass_m, 16)
	_add_cyl(rn, 0.070, 0.062, 0.085, Vector3(0.0, 0.34, 0.0), cork_m, 12)
	var orb := MeshInstance3D.new()
	var osm := SphereMesh.new(); osm.radius = 0.095; osm.height = 0.22; osm.radial_segments = 12; osm.rings = 8
	orb.mesh = osm; orb.material_override = core_m; orb.position = Vector3(0.0, -0.02, 0.0)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rn.add_child(orb)
	return rn


func _build_world_relics() -> void:
	var rr := Node3D.new()
	rr.name = "DeepSeaRelics"
	add_child(rr)
	for sp in RELIC_SPECS:
		var rid := String(sp["id"])
		var col: Color = sp["col"]
		var holder := Node3D.new()
		holder.position = sp["pos"]
		holder.set_meta("base_y", (sp["pos"] as Vector3).y)
		rr.add_child(holder)
		var mdl := _build_relic_model(col, 1.35)
		mdl.rotation_degrees = Vector3(12.0, 0.0, -10.0)
		holder.add_child(mdl)
		# Soft subtle luminous halo ring beneath floating drift bottle
		var halo := MeshInstance3D.new()
		var htm := TorusMesh.new(); htm.inner_radius = 0.26; htm.outer_radius = 0.31; htm.rings = 20
		halo.mesh = htm; halo.material_override = _make_solid(Color(col.r, col.g, col.b, 0.55), 0.12, 0.0, col, 1.8, 0.55)
		halo.position.y = -0.34; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(halo)
		var l := OmniLight3D.new()
		l.light_color = col; l.light_energy = 1.6; l.omni_range = 5.5
		holder.add_child(l)
		_relic_nodes[rid] = holder


func _build_1f_relic_cabinet() -> void:
	var cab := Node3D.new()
	cab.name = "RelicDisplayCabinet1F"
	cab.position = _cabinet_pos
	cab.rotation_degrees = Vector3(0.0, 112.0, 0.0)
	add_child(cab)

	var brass_m := _make_solid(Color(0.86, 0.68, 0.32), 0.24, 0.90)
	var slate_m := _make_solid(Color(0.10, 0.14, 0.20), 0.56, 0.36)
	var velvet_m := _make_solid(Color(0.06, 0.18, 0.28), 0.88, 0.02)
	var glass_m := _make_solid(Color(0.72, 0.92, 1.0, 0.10), 0.04, 0.10, Color(0.24, 0.68, 0.86), 0.10, 0.10)
	glass_m.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Sleek curved-edge brass & slate museum display plinth (2.35m × 0.72m × 0.94m)
	_add_box(cab, Vector3(2.38, 0.14, 0.76), Vector3(0.0, 0.07, 0.0), brass_m)
	_add_box(cab, Vector3(2.26, 0.76, 0.66), Vector3(0.0, 0.50, 0.0), slate_m)
	_add_box(cab, Vector3(2.36, 0.08, 0.74), Vector3(0.0, 0.92, 0.0), brass_m)
	_add_box(cab, Vector3(2.16, 0.05, 0.58), Vector3(0.0, 0.97, 0.0), velvet_m)

	# Clear glass vitrine hood + corner brass mullions + top light canopy
	_add_box(cab, Vector3(2.22, 1.06, 0.62), Vector3(0.0, 1.52, 0.0), glass_m)
	for sx in [-1.11, 1.11]:
		for sz in [-0.31, 0.31]:
			_add_cyl(cab, 0.026, 0.026, 1.08, Vector3(sx, 1.52, sz), brass_m, 8)
	_add_box(cab, Vector3(2.34, 0.10, 0.72), Vector3(0.0, 2.09, 0.0), brass_m)
	_add_box(cab, Vector3(2.14, 0.04, 0.52), Vector3(0.0, 2.03, 0.0), _make_solid(Color(0.72, 0.92, 1.0), 0.18, 0.0, Color(0.46, 0.84, 1.0), 1.05))

	# Clean floating nameplate header above vitrine (faces outward +Z!)
	_cabinet_title_label = Label3D.new()
	_cabinet_title_label.text = "深海遗物陈列 · 0 / 5"
	_cabinet_title_label.font_size = 42
	_cabinet_title_label.pixel_size = 0.0042
	_cabinet_title_label.double_sided = false
	_cabinet_title_label.modulate = Color(0.96, 0.88, 0.58)
	_cabinet_title_label.outline_size = 6
	_cabinet_title_label.outline_modulate = Color(0.03, 0.08, 0.14, 0.92)
	_cabinet_title_label.position = Vector3(0.0, 2.34, 0.22)
	cab.add_child(_cabinet_title_label)

	# 5 individual specimen pedestals inside the vitrine
	for i in range(RELIC_SPECS.size()):
		var sp: Dictionary = RELIC_SPECS[i]
		var rid := String(sp["id"])
		var col: Color = sp["col"]
		var px := -0.84 + float(i) * 0.42
		_add_cyl(cab, 0.11, 0.13, 0.16, Vector3(px, 1.07, 0.0), brass_m, 14)

		# Empty holographic placeholder ring when uncollected
		var ring := MeshInstance3D.new()
		var rtm := TorusMesh.new(); rtm.inner_radius = 0.095; rtm.outer_radius = 0.112; rtm.rings = 16
		ring.mesh = rtm
		ring.material_override = _make_solid(Color(col.r, col.g, col.b, 0.35), 0.2, 0.0, col, 0.95, 0.35)
		ring.position = Vector3(px, 1.18, 0.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cab.add_child(ring)

		# Collected glowing miniature bottle relic
		var mdl := _build_relic_model(col, 0.72)
		mdl.position = Vector3(px, 1.38, 0.0)
		mdl.visible = false
		cab.add_child(mdl)

		var sl := OmniLight3D.new()
		sl.position = Vector3(px, 1.88, 0.12)
		sl.light_color = col
		sl.light_energy = 0.25
		sl.omni_range = 1.65
		cab.add_child(sl)

		_cabinet_slots[rid] = {"relic": mdl, "ring": ring, "light": sl}


# ---------- Per-Frame Animation & Headlamp Synergy ----------

func update(delta: float, t: float, preset_idx: int, sub_active: bool, sub_pos: Vector3, sub_fwd: Vector3, lamp_mode: int) -> void:
	# preset_idx: 0 = blue dusk, 1 = night glow, 2 = morning light
	# lamp_mode: 0 = warm gold, 1 = blue UV
	var uv_boost := 1.0
	if preset_idx == 1:
		uv_boost *= 1.65
	if sub_active and lamp_mode == 1:
		var d_emp := sub_pos.distance_to(_emperor_jelly.global_position)
		if d_emp < 24.0:
			uv_boost *= 1.55

	# 1. Golden-Veined Emperor Jellyfish hovering majestically inside SE trench
	if _emperor_jelly != null:
		var emp_pulse := 1.0 + 0.14 * sin(t * 1.45)
		var emp_p := TRENCH_CENTER + Vector3(sin(t * 0.28) * 1.9, 5.1 + sin(t * 0.42) * 0.95, cos(t * 0.22) * 1.9)
		_emperor_jelly.position = emp_p
		_emperor_jelly.scale = Vector3(emp_pulse, 1.0 / emp_pulse, emp_pulse) * 1.08
		_emperor_jelly.rotation = Vector3(sin(t * 0.42) * 0.08, t * 0.14, cos(t * 0.35) * 0.08)
		for em_i in range(_emperor_mats.size()):
			var base_e := 1.65 if em_i == 0 else (2.55 if em_i == 1 else 2.15)
			_emperor_mats[em_i].emission_energy_multiplier = base_e * uv_boost
		for tn in _emperor_tentacles:
			var ph := float(tn.get_meta("phase", 0.0))
			tn.rotation.x = sin(t * 1.65 + ph) * 0.14
			tn.rotation.z = cos(t * 1.35 + ph) * 0.12
			var tip := tn.get_meta("tip") as Node3D
			if tip != null:
				tip.rotation.x = sin(t * 1.85 + ph - 0.8) * 0.22

	# 2. SE Trench Jellyfish Colony
	for ej in _trench_jellies:
		var jn: Node3D = ej["node"]
		var ang := float(ej["angle"]) + t * float(ej["speed"])
		var r := float(ej["r"])
		var ph := float(ej["phase"])
		var bsc := float(ej["base_sc"])
		var p := 1.0 + 0.16 * sin(t * 1.8 + ph)
		jn.position = Vector3(cos(ang) * r, float(ej["base_y"]) + sin(t * 0.6 + ph) * 0.65, sin(ang) * r)
		jn.scale = Vector3(p, 1.0 / p, p) * bsc

	# 3. Triple-Arch Formation Manta Rays (smooth closed spline threading ALL 3 arches!)
	var arch_wps := [
		Vector3(12.2, 3.2, -9.2),
		Vector3(16.5, 3.3, -13.5),
		Vector3(21.8, 3.5, -19.2),
		Vector3(27.8, 3.8, -24.4),
		Vector3(33.2, 4.4, -27.5),
		Vector3(35.8, 6.8, -19.5),
		Vector3(29.0, 7.6, -11.8),
		Vector3(19.5, 6.0, -7.8),
	]
	var n_wp := arch_wps.size()
	for m in _manta_arch_list:
		var u := fposmod(t * 0.048 + float(m["t_off"]), 1.0)
		var pos_now := _sample_closed_catmull(arch_wps, u, n_wp)
		var pos_nxt := _sample_closed_catmull(arch_wps, fposmod(u + 0.015, 1.0), n_wp)
		var fwd := (pos_nxt - pos_now).normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		var mn: Node3D = m["node"]
		mn.position = pos_now + side * float(m["lat"]) + Vector3(0.0, float(m["vert"]) + sin(t * 0.9 + float(m["phase"])) * 0.35, 0.0)
		mn.look_at(mn.position - fwd, Vector3.UP)
		var flap := sin(t * 1.9 + float(m["phase"])) * 0.36
		(m["wl"] as Node3D).rotation.z = flap
		(m["wr"] as Node3D).rotation.z = -flap

	# 4. Twin Luminous Sea Turtles gracefully looping around East arches
	for trt in _turtle_list:
		var ph := float(trt["phase"])
		var a := t * 0.16 + ph
		var tx := 20.6 + cos(a) * (6.2 + float(trt["offset_r"]))
		var tz := -16.2 + sin(a * 2.0) * 4.4
		var ty := 3.8 + float(trt["offset_y"]) + sin(t * 0.55 + ph) * 0.68
		var a2 := a + 0.04
		var tx2 := 20.6 + cos(a2) * (6.2 + float(trt["offset_r"]))
		var tz2 := -16.2 + sin(a2 * 2.0) * 4.4
		var ty2 := 3.8 + float(trt["offset_y"]) + sin(t * 0.55 + 0.02 + ph) * 0.68
		var tn: Node3D = trt["node"]
		var cur_p := Vector3(tx, ty, tz)
		var nxt_p := Vector3(tx2, ty2, tz2)
		tn.position = cur_p
		tn.look_at(nxt_p, Vector3.UP)
		var stroke := sin(t * 2.1 + ph) * 0.38
		var fl_l := tn.get_meta("fl_l") as Node3D
		var fl_r := tn.get_meta("fl_r") as Node3D
		fl_l.rotation.z = stroke
		fl_r.rotation.z = -stroke

	# 5. Deep-Sea Lanternfish School waking when Warm Gold headlamp illuminates Shipwreck Secret Bay!
	var want_wake := 0.18
	if sub_active and lamp_mode == 0:
		var to_bay := _lanternfish_center - sub_pos
		var d_bay := to_bay.length()
		if d_bay < 24.0 and sub_fwd.dot(to_bay.normalized()) > 0.38:
			want_wake = 1.0
	_lanternfish_wake = lerpf(_lanternfish_wake, want_wake, clampf(delta * 2.2, 0.0, 1.0))

	for lf in _lanternfish_list:
		var fn: Node3D = lf["node"]
		var spd := float(lf["speed"]) * lerpf(0.28, 1.0, _lanternfish_wake)
		var ang := float(lf["ang"]) + t * spd
		var rad := lerpf(0.95, float(lf["r"]) * 1.45, _lanternfish_wake)
		var px := _lanternfish_center.x + cos(ang) * rad
		var pz := _lanternfish_center.z + sin(ang) * rad
		var py := _lanternfish_center.y + float(lf["y_off"]) * lerpf(0.35, 1.0, _lanternfish_wake) + sin(t * 1.4 + float(lf["phase"])) * 0.35
		fn.position = Vector3(px, py, pz)
		fn.rotation.y = PI - ang
		var lm: StandardMaterial3D = lf["lure_mat"]
		lm.emission_energy_multiplier = lerpf(0.85, 4.2, _lanternfish_wake)

	# 6. Gentle bobbing & spinning on uncollected world relics + collected display case bottles
	for rid in _relic_nodes:
		var hn: Node3D = _relic_nodes[rid]
		if hn.visible:
			hn.position.y = float(hn.get_meta("base_y", 0.4)) + sin(t * 1.6 + float(rid.hash() % 10)) * 0.12
			hn.rotation.y = t * 0.55
	for rid in _cabinet_slots:
		var slot: Dictionary = _cabinet_slots[rid]
		var rmdl: Node3D = slot["relic"]
		if rmdl.visible:
			rmdl.rotation.y = t * 0.45

	if _fauna != null and _fauna.has_method("update"):
		_fauna.call("update", delta, t, sub_active, sub_pos, sub_fwd, lamp_mode)


func _sample_closed_catmull(pts: Array, u: float, n: int) -> Vector3:
	var x := fposmod(u, 1.0) * float(n)
	var i1 := int(floorf(x)) % n
	var s := x - floorf(x)
	var i0 := (i1 - 1 + n) % n
	var i2 := (i1 + 1) % n
	var i3 := (i1 + 2) % n
	var p0: Vector3 = pts[i0]
	var p1: Vector3 = pts[i1]
	var p2: Vector3 = pts[i2]
	var p3: Vector3 = pts[i3]
	var s2 := s * s
	var s3 := s2 * s
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s3)
