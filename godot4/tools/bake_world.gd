extends SceneTree

## Generates the editable Open-World City District scene:
##   res://scenes/stages/Stage3World.tscn  (160m x 160m St. Thomas Neon District)
## Run once via:
##   Godot --headless --path godot4 -s tools/bake_world.gd

const NEON := [Color("#00e6a8"), Color("#ed70a7"), Color("#3b82f6"), Color("#a855f7"), Color("#f59e0b")]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://scenes/stages")
	var root := _build_world()
	_own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("pack failed Stage3World: %d" % err)
		quit(1)
		return
	err = ResourceSaver.save(ps, "res://scenes/stages/Stage3World.tscn")
	print("saved res://scenes/stages/Stage3World.tscn err=", err)
	quit(0)


func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		c.owner = root
		_own(c, root)


func _mk(parent: Node, n: Node, nm: String = "") -> Node:
	if nm != "":
		n.name = nm
	parent.add_child(n)
	return n


func _unshaded(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


func _std(col: Color, rough: float = 0.5, metal: float = 0.2, emi: Color = Color.BLACK, emi_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emi_e > 0.0:
		m.emission_enabled = true
		m.emission = emi
		m.emission_energy_multiplier = emi_e
	return m


func _box(parent: Node, nm: String, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_mk(parent, mi, nm)
	return mi


func _marker(parent: Node, nm: String, pos: Vector3) -> Marker3D:
	var m := Marker3D.new()
	m.position = pos
	m.gizmo_extents = 1.0
	_mk(parent, m, nm)
	return m


func _ring(parent: Node, nm: String, r_in: float, r_out: float, col: Color, pos: Vector3) -> void:
	var t := TorusMesh.new()
	t.inner_radius = r_in
	t.outer_radius = r_out
	t.rings = 64
	t.ring_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.material_override = _unshaded(col)
	mi.position = pos
	_mk(parent, mi, nm)


func _sign_label(parent: Node, nm: String, text: String, pos: Vector3, rot_y: float, col: Color, px_size: float = 0.010, fsize: int = 110) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = fsize
	lbl.pixel_size = px_size
	lbl.modulate = col * 1.45
	lbl.outline_modulate = Color("#070912")
	lbl.outline_size = 16
	lbl.shaded = false
	lbl.double_sided = true
	lbl.position = pos
	lbl.rotation.y = rot_y
	_mk(parent, lbl, nm)
	return lbl


func _prop(parent: Node, nm: String, glb: String, h: float, col: Color, rim: float, pos: Vector3, rot_y: float) -> void:
	var p := StageProp.new()
	p.glb_path = glb
	p.height = h
	p.rim_color = col
	p.rim_intensity = rim
	p.position = pos
	p.rotation.y = rot_y
	_mk(parent, p, nm)


## Builds a solid city building with matching StageObstacle collision footprint + neon trim & windows.
func _building(parent: Node, nm: String, center: Vector3, sz: Vector3, wall_col: Color, accent: Color, sign_text: String = "", sign_face: String = "S") -> StageObstacle:
	var obs := StageObstacle.new()
	obs.position = Vector3(center.x, 0.0, center.z)
	obs.footprint = Vector2(sz.x, sz.z)
	_mk(parent, obs, nm)

	# Sidewalk base pad slightly wider than building
	_box(obs, "Sidewalk", Vector3(sz.x + 2.4, 0.14, sz.z + 2.4), Vector3(0.0, 0.07, 0.0), _std(Color("#242e48"), 0.65, 0.12))

	# Main body
	_box(obs, "Body", sz, Vector3(0.0, sz.y * 0.5, 0.0), _std(wall_col, 0.58, 0.25))

	# Upper rooftop cap & neon roof cornice
	_box(obs, "RoofTrim", Vector3(sz.x + 0.4, 0.45, sz.z + 0.4), Vector3(0.0, sz.y + 0.2, 0.0), _std(wall_col.darkened(0.25), 0.5, 0.35))
	var glow_mat := _unshaded(accent * 1.75)
	_box(obs, "NeonTopN", Vector3(sz.x + 0.5, 0.16, 0.16), Vector3(0.0, sz.y - 0.35, -sz.z * 0.5 - 0.08), glow_mat)
	_box(obs, "NeonTopS", Vector3(sz.x + 0.5, 0.16, 0.16), Vector3(0.0, sz.y - 0.35, sz.z * 0.5 + 0.08), glow_mat)
	_box(obs, "NeonTopW", Vector3(0.16, 0.16, sz.z + 0.5), Vector3(-sz.x * 0.5 - 0.08, sz.y - 0.35, 0.0), glow_mat)
	_box(obs, "NeonTopE", Vector3(0.16, 0.16, sz.z + 0.5), Vector3(sz.x * 0.5 + 0.08, sz.y - 0.35, 0.0), glow_mat)

	# Glowing horizontal window strips on all 4 facades
	var win_mat := _unshaded(accent.lerp(Color("#fff3d6"), 0.45) * 1.25)
	var floors := maxi(2, int(sz.y / 3.4))
	for f in range(1, floors):
		var wy := float(f) * 3.1
		if wy > sz.y - 1.4:
			break
		_box(obs, "WinS%d" % f, Vector3(sz.x * 0.74, 0.85, 0.08), Vector3(0.0, wy, sz.z * 0.5 + 0.04), win_mat)
		_box(obs, "WinN%d" % f, Vector3(sz.x * 0.74, 0.85, 0.08), Vector3(0.0, wy, -sz.z * 0.5 - 0.04), win_mat)
		_box(obs, "WinE%d" % f, Vector3(0.08, 0.85, sz.z * 0.74), Vector3(sz.x * 0.5 + 0.04, wy, 0.0), win_mat)
		_box(obs, "WinW%d" % f, Vector3(0.08, 0.85, sz.z * 0.74), Vector3(-sz.x * 0.5 - 0.04, wy, 0.0), win_mat)

	# Ground-level storefront tinted glass band (glossy + subtle neon glow, never washed out)
	var shop_mat := _std(wall_col.darkened(0.25), 0.12, 0.65, accent, 0.38)
	if sign_face == "E":
		_box(obs, "Storefront", Vector3(0.12, 2.4, sz.z * 0.65), Vector3(sz.x * 0.5 + 0.05, 1.4, 0.0), shop_mat)
	elif sign_face == "W":
		_box(obs, "Storefront", Vector3(0.12, 2.4, sz.z * 0.65), Vector3(-sz.x * 0.5 - 0.05, 1.4, 0.0), shop_mat)
	elif sign_face == "N":
		_box(obs, "Storefront", Vector3(sz.x * 0.65, 2.4, 0.12), Vector3(0.0, 1.4, -sz.z * 0.5 - 0.05), shop_mat)
	else:
		_box(obs, "Storefront", Vector3(sz.x * 0.65, 2.4, 0.12), Vector3(0.0, 1.4, sz.z * 0.5 + 0.05), shop_mat)

	# Optional facade neon sign
	if sign_text != "":
		var spos := Vector3(0.0, minf(sz.y - 1.5, 5.2), sz.z * 0.5 + 0.45)
		var srot := 0.0
		match sign_face:
			"N":
				spos = Vector3(0.0, minf(sz.y - 1.5, 5.2), -sz.z * 0.5 - 0.45)
				srot = PI
			"E":
				spos = Vector3(sz.x * 0.5 + 0.45, minf(sz.y - 1.5, 5.2), 0.0)
				srot = PI * 0.5
			"W":
				spos = Vector3(-sz.x * 0.5 - 0.45, minf(sz.y - 1.5, 5.2), 0.0)
				srot = -PI * 0.5
		_sign_label(obs, "Sign", sign_text, spos, srot, accent, 0.0095, 105)
	return obs


func _streetlamp(parent: Node, nm: String, pos: Vector3, col: Color, with_light: bool) -> void:
	var holder := Node3D.new()
	holder.position = pos
	_mk(parent, holder, nm)
	var pole_mat := _std(Color("#121826"), 0.4, 0.7)
	_box(holder, "Pole", Vector3(0.18, 6.2, 0.18), Vector3(0.0, 3.1, 0.0), pole_mat)
	_box(holder, "LampHead", Vector3(0.75, 0.18, 0.75), Vector3(0.0, 6.25, 0.0), _unshaded(col * 2.2))
	if with_light:
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 2.0
		l.omni_range = 14.0
		l.position = Vector3(0.0, 5.8, 0.0)
		_mk(holder, l, "Light")


func _npc(parent: Node, id: String, nm: String, role: String, col: Color, pos: Vector3, rot_y: float = 0.0, glb: String = "", height: float = 1.76) -> void:
	var n := StageNPC.new()
	n.npc_id = id
	n.display_name = nm
	n.role_tag = role
	n.accent_color = col
	if glb != "":
		n.glb_path = glb
		n.model_height = height
	n.position = pos
	n.rotation.y = rot_y
	_mk(parent, n, "NPC_" + id)


func _poi(parent: Node, id: String, nm: String, tag: String, pos: Vector3, radius: float, col: Color, beacon: bool = true) -> void:
	var p := StagePOI.new()
	p.poi_id = id
	p.poi_name = nm
	p.district_tag = tag
	p.radius = radius
	p.beacon_color = col
	p.show_beacon = beacon
	p.position = pos
	_mk(parent, p, "POI_" + id)


func _encounter(parent: Node, id: String, nm: String, pos: Vector3, trig_r: float, st: int, ca: int, se: int, boss: String, diff: int, respawn: float) -> void:
	var z := StageEncounterZone.new()
	z.zone_id = id
	z.zone_name = nm
	z.trigger_radius = trig_r
	z.leash_radius = trig_r + 16.0
	z.stalkers = st
	z.casters = ca
	z.sentinels = se
	z.boss_kind = boss
	z.difficulty_wave = diff
	z.respawn_seconds = respawn
	z.position = pos
	_mk(parent, z, "Zone_" + id)


func _build_world() -> Node3D:
	var root := Node3D.new()
	root.name = "Stage3StThomasWorld"
	root.set_script(load("res://scripts/StageLayout.gd"))
	root.set("stage_title", "圣托马斯 · 霓虹街区")
	root.set("open_world", true)
	root.set("enable_day_night", true)
	root.set("start_time_of_day", 20.5)
	root.set("day_cycle_speed", 0.20)
	root.set("start_weather", "drizzle")
	root.set("background_color", Color("#050814"))
	root.set("ambient_color", Color("#1b233d"))
	root.set("fog_color", Color("#0b1022"))
	root.set("volumetric_fog_color", Color("#405292"))
	root.set("glow_intensity", 0.78)
	root.set("key_light_energy", 1.35)
	root.set("spot_energy", 1.8)
	root.set("rain", true)
	root.set("lightning", false)
	root.set("spectrum_bars", false)
	root.set("floating_notes", false)
	root.set("edge_glow", true)
	root.set("edge_glow_color", Color("#00e6a8"))

	# Outer 160m x 160m walkable city bounds
	var b := Node3D.new()
	_mk(root, b, "Bounds")
	var bpts := [Vector2(-78, -78), Vector2(78, -78), Vector2(78, 78), Vector2(-78, 78)]
	for i in bpts.size():
		_marker(b, "P%02d" % i, Vector3(bpts[i].x, 0.0, bpts[i].y))

	# Player starts on West Street looking North past Old Mansion & Matilda toward the neon skyline
	_marker(root, "PlayerStart", Vector3(-34.0, 0.0, 56.0))
	_marker(root, "BossSpawn", Vector3(0.0, 0.0, -58.0))

	# Sanctuary buff ring at Central Vinyl Plaza
	var sanct := StageSanctuary.new()
	sanct.radius = 5.4
	sanct.ring_color = Color("#38bdf8")
	sanct.position = Vector3(0.0, 0.0, -6.5)
	_mk(root, sanct, "Sanctuary")

	# --------------------------------------------------------- Story NPCs
	var npcs := Node3D.new()
	_mk(root, npcs, "NPCs")
	_npc(npcs, "mattilda", "玛蒂尔达奶奶", "老洋房房东 · 初代贝斯手", Color("#c9b8ff"), Vector3(-40.0, 0.0, 48.0), PI * 0.42, "res://assets/models/npcs/matilda.glb", 1.74)
	_npc(npcs, "eddie", "埃迪·陈", "星轨便利店 · 故障美学传教士", Color("#a8ec45"), Vector3(37.5, 0.0, 48.0), -PI * 0.5, "res://assets/models/npcs/eddie.glb", 1.84)
	_npc(npcs, "hughes", "修斯·兰开斯特", "学生会主席 · 番茄教神父", Color("#e6e9ff"), Vector3(-13.5, 0.0, 14.5), PI * 0.25, "res://assets/models/npcs/hughes.glb", 1.98)
	_npc(npcs, "radam", "月见拉达姆", "Λ-07 · 漏洞战术顾问", Color("#ff9bd8"), Vector3(-13.5, 0.0, -24.5), PI * 0.2, "res://assets/models/npcs/radam.glb", 1.62)

	# --------------------------------------------------------- District POIs
	var pois := Node3D.new()
	_mk(root, pois, "POIs")
	_poi(pois, "mansion", "老洋房 · SL 阁楼工坊", "西南住宅街", Vector3(-38.0, 0.0, 50.0), 12.0, Color("#c9b8ff"), true)
	_poi(pois, "star_store", "星轨便利店 (137SVL)", "东南商业街", Vector3(36.0, 0.0, 50.0), 11.0, Color("#00e6a8"), true)
	_poi(pois, "moonshine", "Moonshine 咖啡馆", "东街转角", Vector3(42.0, 0.0, 20.0), 10.0, Color("#f59e0b"), true)
	_poi(pois, "vinyl_plaza", "黑胶中心广场", "圣托马斯市中心", Vector3(0.0, 0.0, 0.0), 19.0, Color("#ed70a7"), false)
	_poi(pois, "neon_alley", "霓虹涂鸦暗巷", "西北旧街区", Vector3(-36.0, 0.0, -48.0), 13.0, Color("#a855f7"), true)
	_poi(pois, "livehouse", "废弃 Livehouse 场馆", "北区废墟舞台", Vector3(0.0, 0.0, -56.0), 16.0, Color("#fb7185"), true)

	# --------------------------------------------------------- Regional Encounters
	var encs := Node3D.new()
	_mk(root, encs, "Encounters")
	_encounter(encs, "mansion_alley", "老洋房后巷裂隙", Vector3(-35.0, 0.0, 18.0), 15.0, 4, 1, 0, "", 1, 45.0)
	_encounter(encs, "south_avenue", "南大道阴影巡逻", Vector3(0.0, 0.0, 50.0), 15.0, 3, 1, 0, "", 1, 45.0)
	_encounter(encs, "east_market", "星轨商业街夜影", Vector3(33.0, 0.0, 32.0), 14.0, 4, 2, 0, "", 2, 50.0)
	_encounter(encs, "plaza_west", "黑胶广场西侧裂隙", Vector3(-28.0, 0.0, -12.0), 15.0, 4, 2, 1, "", 2, 55.0)
	_encounter(encs, "plaza_east", "黑胶广场东侧裂隙", Vector3(28.0, 0.0, -12.0), 15.0, 4, 2, 1, "", 2, 55.0)
	_encounter(encs, "neon_alley_pack", "霓虹暗巷精锐小队", Vector3(-36.0, 0.0, -48.0), 16.0, 3, 2, 2, "", 3, 60.0)
	_encounter(encs, "livehouse_boss", "废弃 Livehouse · 领主巢穴", Vector3(0.0, 0.0, -58.0), 18.0, 0, 2, 0, "boss", 3, 0.0)

	# --------------------------------------------------------- Decor & City Blocks
	var decor := Node3D.new()
	_mk(root, decor, "Decor")

	# Wet asphalt base ground (190m x 190m)
	_box(decor, "CityGround", Vector3(196.0, 0.6, 196.0), Vector3(0.0, -0.3, 0.0), _std(Color("#151c2e"), 0.16, 0.22))

	# Main avenues & road markings
	var roads := Node3D.new()
	_mk(decor, roads, "Roads")
	var asphalt := _std(Color("#111726"), 0.12, 0.24)
	_box(roads, "AveNS", Vector3(18.0, 0.02, 152.0), Vector3(0.0, 0.01, 0.0), asphalt)
	_box(roads, "AveEW", Vector3(152.0, 0.02, 18.0), Vector3(0.0, 0.01, 0.0), asphalt)
	_box(roads, "StreetW", Vector3(11.0, 0.02, 148.0), Vector3(-35.0, 0.01, 0.0), asphalt)
	_box(roads, "StreetE", Vector3(11.0, 0.02, 148.0), Vector3(35.0, 0.01, 0.0), asphalt)
	_box(roads, "StreetS", Vector3(148.0, 0.02, 11.0), Vector3(0.0, 0.01, 46.0), asphalt)
	_box(roads, "StreetN", Vector3(148.0, 0.02, 11.0), Vector3(0.0, 0.01, -38.0), asphalt)

	# Glowing road centerlines
	var lane_yellow := _unshaded(Color("#facc15") * 0.75)
	var lane_cyan := _unshaded(Color("#00e6a8") * 0.65)
	for z_off in [-64.0, -52.0, -40.0, -28.0, 28.0, 40.0, 52.0, 64.0]:
		_box(roads, "DashNS_%d" % int(z_off + 100), Vector3(0.24, 0.02, 5.2), Vector3(0.0, 0.025, z_off), lane_yellow)
	for x_off in [-64.0, -52.0, -40.0, -28.0, 28.0, 40.0, 52.0, 64.0]:
		_box(roads, "DashEW_%d" % int(x_off + 100), Vector3(5.2, 0.02, 0.24), Vector3(x_off, 0.025, 0.0), lane_cyan)

	# Crosswalk stripes around central plaza entrances
	var stripe_mat := _unshaded(Color("#e2e8f0") * 0.5)
	for s in range(-3, 4):
		var off := float(s) * 2.1
		_box(roads, "CrossN%d" % (s + 4), Vector3(0.95, 0.02, 3.6), Vector3(off, 0.025, -22.5), stripe_mat)
		_box(roads, "CrossS%d" % (s + 4), Vector3(0.95, 0.02, 3.6), Vector3(off, 0.025, 22.5), stripe_mat)
		_box(roads, "CrossW%d" % (s + 4), Vector3(3.6, 0.02, 0.95), Vector3(-22.5, 0.025, off), stripe_mat)
		_box(roads, "CrossE%d" % (s + 4), Vector3(3.6, 0.02, 0.95), Vector3(22.5, 0.025, off), stripe_mat)

	# --------------------------------------------------------- Central Vinyl Plaza
	var plaza := Node3D.new()
	_mk(decor, plaza, "CentralVinylPlaza")
	var disc := CylinderMesh.new()
	disc.top_radius = 18.5
	disc.bottom_radius = 18.5
	disc.height = 0.08
	disc.radial_segments = 96
	var vmat := ShaderMaterial.new()
	vmat.shader = load("res://shaders/svl_vinyl.gdshader")
	vmat.set_shader_parameter("disc_radius", 18.5)
	vmat.set_shader_parameter("label_radius", 2.8)
	var disc_inst := MeshInstance3D.new()
	disc_inst.mesh = disc
	disc_inst.material_override = vmat
	disc_inst.position.y = 0.03
	_mk(plaza, disc_inst, "PlazaVinylDisc")
	_ring(plaza, "PlazaOuterRing", 18.6, 19.0, Color("#00e6a8") * 1.5, Vector3(0.0, 0.06, 0.0))

	# 4 SVL Amp Flags ringing the plaza
	for i in 4:
		var ang := float(i) * PI * 0.5 + PI * 0.25
		var pos := Vector3(cos(ang) * 18.8, 0.0, sin(ang) * 18.8)
		_prop(plaza, "PlazaAmp%d" % i, "res://assets/models/props/prop_svl_amp_flag.glb", 3.6, Color("#ed70a7"), 0.4, pos, atan2(-pos.x, -pos.z))

	# --------------------------------------------------------- Solid City Buildings (all StageObstacles!)
	var bld := Node3D.new()
	_mk(decor, bld, "Buildings")

	# 1. Old Mansion (SW — Matilda & SVL Attic Workshop)
	var mansion := _building(bld, "OldMansion_SL", Vector3(-55.0, 0.0, 52.0), Vector3(22.0, 13.0, 18.0), Color("#1e1830"), Color("#c9b8ff"), "SVL // 老洋房工坊", "E")
	_box(mansion, "AtticGable", Vector3(14.0, 4.2, 12.0), Vector3(0.0, 15.1, 0.0), _std(Color("#241b3a"), 0.55, 0.2))
	_prop(mansion, "MansionAmp", "res://assets/models/props/prop_svl_amp_flag.glb", 3.2, Color("#c9b8ff"), 0.45, Vector3(12.2, 0.0, -5.0), PI * 0.5)

	# 2. Star-Track Convenience Store (SE — Eddie Chen, 137SVL)
	var store := _building(bld, "StarConvenienceStore", Vector3(52.0, 0.0, 52.0), Vector3(20.0, 9.0, 16.0), Color("#13222b"), Color("#00e6a8"), "137SVL · 星轨便利店", "W")
	_box(store, "Vending1", Vector3(1.1, 2.2, 1.4), Vector3(-10.7, 1.1, 3.0), _unshaded(Color("#00e6a8") * 1.1))
	_box(store, "Vending2", Vector3(1.1, 2.2, 1.4), Vector3(-10.7, 1.1, 5.0), _unshaded(Color("#ed70a7") * 1.1))

	# 3. Moonshine Café (East Street — Luna family café)
	var cafe := _building(bld, "MoonshineCafe", Vector3(57.0, 0.0, 20.0), Vector3(18.0, 11.0, 14.0), Color("#26191e"), Color("#f59e0b"), "MOONSHINE CAFÉ", "W")
	_box(cafe, "Awning", Vector3(2.8, 0.35, 11.0), Vector3(-10.2, 3.2, 0.0), _std(Color("#8a2b3d"), 0.6, 0.1, Color("#f59e0b"), 0.35))

	# 4. Surrounding Urban Blocks
	_building(bld, "WestApartments", Vector3(-55.0, 0.0, 20.0), Vector3(18.0, 16.0, 14.0), Color("#141a2b"), Color("#3b82f6"), "ST. THOMAS APT", "E")
	_building(bld, "NWTenement", Vector3(-56.0, 0.0, -22.0), Vector3(18.0, 22.0, 16.0), Color("#121728"), Color("#a855f7"), "GLITCH // 夜", "E")
	_building(bld, "NWArcade", Vector3(-56.0, 0.0, -58.0), Vector3(20.0, 18.0, 16.0), Color("#1a142c"), Color("#ed70a7"), "RIOT ARCADE", "E")
	_building(bld, "NECyberOffice", Vector3(56.0, 0.0, -22.0), Vector3(20.0, 25.0, 16.0), Color("#10192b"), Color("#38bdf8"), "SKY // TOWER", "W")
	_building(bld, "NERecordDepot", Vector3(56.0, 0.0, -58.0), Vector3(20.0, 15.0, 16.0), Color("#181529"), Color("#00e6a8"), "VINYL DEPOT", "W")
	_building(bld, "SouthWestShop", Vector3(-19.0, 0.0, 62.0), Vector3(12.0, 12.0, 14.0), Color("#161b2c"), Color("#ed70a7"), "LUNA GYM", "E")
	_building(bld, "SouthEastShop", Vector3(19.0, 0.0, 62.0), Vector3(12.0, 14.0, 14.0), Color("#141b2e"), Color("#3b82f6"), "TOMATO CLUB", "W")

	# 5. Elevated Cyber Skybridge spanning North Avenue (you walk UNDER it!)
	var bridge := Node3D.new()
	_mk(bld, bridge, "CyberSkybridge")
	var pier_w := StageObstacle.new()
	pier_w.position = Vector3(-13.0, 0.0, -34.0)
	pier_w.footprint = Vector2(2.4, 2.4)
	_mk(bridge, pier_w, "PierW")
	_box(pier_w, "Mesh", Vector3(2.4, 8.2, 2.4), Vector3(0.0, 4.1, 0.0), _std(Color("#151c2e"), 0.4, 0.6))
	var pier_e := StageObstacle.new()
	pier_e.position = Vector3(13.0, 0.0, -34.0)
	pier_e.footprint = Vector2(2.4, 2.4)
	_mk(bridge, pier_e, "PierE")
	_box(pier_e, "Mesh", Vector3(2.4, 8.2, 2.4), Vector3(0.0, 4.1, 0.0), _std(Color("#151c2e"), 0.4, 0.6))
	_box(bridge, "Deck", Vector3(30.0, 0.9, 4.6), Vector3(0.0, 7.6, -34.0), _std(Color("#12192c"), 0.4, 0.6))
	_box(bridge, "RailS", Vector3(30.0, 1.3, 0.18), Vector3(0.0, 8.6, -31.8), _unshaded(Color("#00e6a8") * 1.4))
	_box(bridge, "RailN", Vector3(30.0, 1.3, 0.18), Vector3(0.0, 8.6, -36.2), _unshaded(Color("#ed70a7") * 1.4))
	_sign_label(bridge, "SignLivehouse", "↑ 废弃 LIVEHOUSE · 永夜裂隙", Vector3(0.0, 9.6, -31.5), 0.0, Color("#fb7185"), 0.014, 130)

	# 6. North Abandoned Livehouse Arena Backdrop + Gothic Arches
	var lh := _building(bld, "AbandonedLivehouseWall", Vector3(0.0, 0.0, -74.0), Vector3(34.0, 13.5, 4.0), Color("#151024"), Color("#fb7185"), "SVL // 废弃 LIVEHOUSE", "S")
	_ring(lh, "StageFloorRing", 11.5, 12.1, Color("#fb7185") * 1.8, Vector3(0.0, 0.05, 16.0))
	_prop(decor, "LivehouseArchW", "res://assets/models/props/prop_gothic_arch.glb", 9.0, Color("#a855f7"), 0.55, Vector3(-16.5, 0.0, -58.0), PI * 0.5)
	_prop(decor, "LivehouseArchE", "res://assets/models/props/prop_gothic_arch.glb", 9.0, Color("#fb7185"), 0.55, Vector3(16.5, 0.0, -58.0), -PI * 0.5)

	# --------------------------------------------------------- Cyber Streetlamps
	var lamps := Node3D.new()
	_mk(decor, lamps, "Streetlamps")
	var lamp_defs := [
		[Vector3(-11, 0, 26), Color("#00e6a8"), true], [Vector3(11, 0, 26), Color("#ed70a7"), true],
		[Vector3(-11, 0, 44), Color("#3b82f6"), false], [Vector3(11, 0, 44), Color("#00e6a8"), false],
		[Vector3(-11, 0, -24), Color("#a855f7"), true], [Vector3(11, 0, -24), Color("#fb7185"), true],
		[Vector3(-11, 0, -48), Color("#fb7185"), true], [Vector3(11, 0, -48), Color("#a855f7"), true],
		[Vector3(-26, 0, 11), Color("#00e6a8"), false], [Vector3(-26, 0, -11), Color("#3b82f6"), false],
		[Vector3(26, 0, 11), Color("#f59e0b"), true], [Vector3(26, 0, -11), Color("#38bdf8"), false],
		[Vector3(-39, 0, 36), Color("#c9b8ff"), true], [Vector3(39, 0, 36), Color("#00e6a8"), true],
		[Vector3(-39, 0, -34), Color("#ed70a7"), false], [Vector3(39, 0, -34), Color("#38bdf8"), false],
	]
	for i in lamp_defs.size():
		var ld: Array = lamp_defs[i]
		_streetlamp(lamps, "Lamp%02d" % i, ld[0], ld[1], ld[2])

	# --------------------------------------------------------- Distant Metropolis Skyline
	var sky := Node3D.new()
	_mk(decor, sky, "DistantSkyline")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 56:
		var ang := (float(i) / 56.0) * TAU + rng.randf_range(-0.03, 0.03)
		var dist := rng.randf_range(96.0, 138.0)
		var w := rng.randf_range(6.5, 13.0)
		var h := rng.randf_range(26.0, 78.0)
		var tower := _box(sky, "SkyTower%02d" % i, Vector3(w, h, w), Vector3(cos(ang) * dist, h * 0.5 - 6.0, sin(ang) * dist), _std(Color("#090d1a"), 0.65, 0.2))
		tower.rotation.y = -ang
		for s in rng.randi_range(2, 5):
			var c: Color = NEON[rng.randi() % NEON.size()]
			_box(tower, "Glow%d" % s, Vector3(0.2, rng.randf_range(0.9, 2.2), w * 0.78),
				Vector3(-w * 0.5 - 0.05, rng.randf_range(-h * 0.35, h * 0.44), 0.0), _unshaded(c * rng.randf_range(0.9, 2.0)))

	return root
