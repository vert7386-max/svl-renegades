extends SceneTree

## One-time generator for the template stages. Run:
##   Godot --headless --path godot4 -s tools/bake_stages.gd
## It writes scenes/stages/Stage1.tscn and Stage2.tscn which you then edit by hand in the editor.
## (Re-running overwrites your edits to those two files, so copy a stage before customising!)

const NEON := [Color("#00e6a8"), Color("#ed70a7"), Color("#3b82f6"), Color("#a855f7")]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://scenes/stages")
	_save(_stage1(), "res://scenes/stages/Stage1.tscn")
	_save(_stage2(), "res://scenes/stages/Stage2.tscn")
	print("BAKE DONE")
	quit(0)


func _save(root: Node3D, path: String) -> void:
	_own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("pack failed %s: %d" % [path, err])
		return
	err = ResourceSaver.save(ps, path)
	print("saved ", path, " err=", err)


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


func _box(parent: Node, nm: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_mk(parent, mi, nm)
	return mi


func _marker(parent: Node, nm: String, pos: Vector3) -> Marker3D:
	var m := Marker3D.new()
	m.position = pos
	m.gizmo_extents = 0.8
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


func _layout_root(nm: String) -> Node3D:
	var root := Node3D.new()
	root.name = nm
	root.set_script(load("res://scripts/StageLayout.gd"))
	return root


func _bounds(root: Node3D, pts: Array) -> void:
	var b := Node3D.new()
	_mk(root, b, "Bounds")
	for i in pts.size():
		var p: Vector2 = pts[i]
		_marker(b, "P%02d" % i, Vector3(p.x, 0.0, p.y))


func _sign(parent: Node, nm: String, text: String, pos: Vector3, col: Color) -> void:
	var holder := Node3D.new()
	holder.position = pos
	var d := (Vector3.ZERO - pos)
	d.y = 0.0
	d = d.normalized()
	holder.rotation.y = atan2(d.x, d.z)
	_mk(parent, holder, nm)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("#0d1220")
	_box(holder, "Post", Vector3(0.25, 5.5, 0.25), Vector3(0.0, 2.75, 0.0), pm)
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 220
	lbl.pixel_size = 0.016
	lbl.modulate = col * 2.2
	lbl.outline_modulate = col * 0.4
	lbl.outline_size = 24
	lbl.shaded = false
	lbl.double_sided = true
	lbl.position = Vector3(0.0, 6.4, 0.0)
	_mk(holder, lbl, "Text")
	var sl := OmniLight3D.new()
	sl.light_color = col
	sl.light_energy = 1.1
	sl.omni_range = 11.0
	sl.position = Vector3(0.0, 6.0, 1.5)
	_mk(holder, sl, "Glow")


func _prop(parent: Node, nm: String, glb: String, h: float, col: Color, rim: float, pos: Vector3, face_center: bool) -> void:
	var p := StageProp.new()
	p.glb_path = glb
	p.height = h
	p.rim_color = col
	p.rim_intensity = rim
	p.position = pos
	if face_center:
		var d := (Vector3.ZERO - pos)
		d.y = 0.0
		d = d.normalized()
		p.rotation.y = atan2(-d.x, -d.z)
	_mk(parent, p, nm)


# ------------------------------------------------------------------ Stage 1
func _stage1() -> Node3D:
	var root := _layout_root("Stage1Rooftop")
	root.set("stage_title", "暴雨霓虹天台")
	root.set("rain", true)
	root.set("lightning", true)
	root.set("spectrum_bars", false)
	root.set("floating_notes", false)
	root.set("edge_glow_color", Color("#3b82f6"))

	_bounds(root, [Vector2(-16, -13.5), Vector2(16, -13.5), Vector2(19, -10.5), Vector2(19, 10.5),
		Vector2(16, 13.5), Vector2(-16, 13.5), Vector2(-19, 10.5), Vector2(-19, -10.5)])
	_marker(root, "PlayerStart", Vector3(0.0, 0.0, 5.0))
	var sp := Node3D.new()
	_mk(root, sp, "EnemySpawns")
	var spawns := [Vector3(-16, 0, -12), Vector3(-6, 0, -12.5), Vector3(6, 0, -12.5), Vector3(16, 0, -12),
		Vector3(-18, 0, 0), Vector3(18, 0, 0), Vector3(-16, 0, 12), Vector3(-6, 0, 12.5), Vector3(6, 0, 12.5), Vector3(16, 0, 12)]
	for i in spawns.size():
		_marker(sp, "S%02d" % i, spawns[i])
	_marker(root, "BossSpawn", Vector3(0.0, 0.0, -9.0))

	var deco := Node3D.new()
	_mk(root, deco, "Decor")

	# Wet slab
	var slab_mat := StandardMaterial3D.new()
	slab_mat.albedo_color = Color("#0c111d")
	slab_mat.metallic = 0.25
	slab_mat.roughness = 0.1
	_box(deco, "RoofSlab", Vector3(46.0, 0.6, 34.0), Vector3(0.0, -0.3, 0.0), slab_mat)

	# Parapet walls
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color("#10162a")
	wall_mat.roughness = 0.5
	_box(deco, "ParapetN", Vector3(46.0, 1.0, 0.6), Vector3(0.0, 0.5, -17.0), wall_mat)
	_box(deco, "ParapetS", Vector3(46.0, 1.0, 0.6), Vector3(0.0, 0.5, 17.0), wall_mat)
	_box(deco, "ParapetW", Vector3(0.6, 1.0, 34.0), Vector3(-23.0, 0.5, 0.0), wall_mat)
	_box(deco, "ParapetE", Vector3(0.6, 1.0, 34.0), Vector3(23.0, 0.5, 0.0), wall_mat)

	# Painted guide lines
	var white := _unshaded(Color(0.9, 0.93, 1.0) * 0.25)
	_box(deco, "LaneLong", Vector3(40.0, 0.01, 0.12), Vector3(0.0, 0.015, 0.0), white)
	_box(deco, "LaneShort", Vector3(0.12, 0.01, 28.0), Vector3(0.0, 0.015, 0.0), white)
	_ring(deco, "HelipadRing", 8.0 - 0.06, 8.0 + 0.06, Color(0.9, 0.93, 1.0) * 0.35, Vector3(0.0, 0.02, 0.0))
	_ring(deco, "HelipadRingOuter", 12.0 - 0.06, 12.0 + 0.06, Color(0.9, 0.93, 1.0) * 0.35, Vector3(0.0, 0.02, 0.0))

	# Skyline
	var sky := Node3D.new()
	_mk(deco, sky, "Skyline")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	for i in 46:
		var ang := (float(i) / 46.0) * TAU + rng.randf_range(-0.04, 0.04)
		var dist := rng.randf_range(42.0, 70.0)
		var w := rng.randf_range(3.5, 7.5)
		var h := rng.randf_range(14.0, 46.0)
		var tm := StandardMaterial3D.new()
		tm.albedo_color = Color("#0a0e1a")
		tm.roughness = 0.6
		var tower := _box(sky, "Tower%02d" % i, Vector3(w, h, w), Vector3(cos(ang) * dist, h * 0.5 - 14.0, sin(ang) * dist), tm)
		tower.rotation.y = -ang
		for s in rng.randi_range(2, 5):
			var c: Color = NEON[rng.randi() % 4]
			_box(tower, "Win%d" % s, Vector3(0.12, rng.randf_range(0.5, 1.4), w * 0.8),
				Vector3(-w * 0.5 - 0.02, rng.randf_range(-h * 0.4, h * 0.45), 0.0), _unshaded(c * rng.randf_range(0.8, 2.0)))

	# Signs
	var signs := Node3D.new()
	_mk(deco, signs, "Signs")
	var sdefs := [["SVL", Vector3(-15, 0, -19.5)], ["LIVE", Vector3(-5, 0, -19.5)], ["RIOT", Vector3(5, 0, -19.5)], ["夜", Vector3(15, 0, -19.5)],
		["V", Vector3(-25.5, 0, -5)], ["音", Vector3(25.5, 0, 5)], ["LUNA", Vector3(-8, 0, 19.5)], ["SKYLER", Vector3(8, 0, 19.5)]]
	for i in sdefs.size():
		_sign(signs, "Sign%d" % i, sdefs[i][0], sdefs[i][1], NEON[i % 4])

	# Clutter
	var clutter := Node3D.new()
	_mk(deco, clutter, "Clutter")
	var acs := [Vector3(-21.5, 0, -15.5), Vector3(-14, 0, -15.8), Vector3(6, 0, -15.7), Vector3(21.8, 0, -14),
		Vector3(22, 0, 6), Vector3(-22, 0, 2), Vector3(-9, 0, 16), Vector3(15, 0, 16)]
	for i in acs.size():
		var am := StandardMaterial3D.new()
		am.albedo_color = Color("#161c2c")
		am.metallic = 0.4
		am.roughness = 0.5
		var sz := Vector3(rng.randf_range(1.6, 2.6), rng.randf_range(0.9, 1.6), rng.randf_range(1.2, 1.8))
		_box(clutter, "AC%d" % i, sz, acs[i] + Vector3(0, sz.y * 0.5, 0), am)
	for i in 2:
		var tank := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.5
		cm.bottom_radius = 1.5
		cm.height = 3.2
		tank.mesh = cm
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color("#1a2236")
		tmat.metallic = 0.5
		tmat.roughness = 0.45
		tank.material_override = tmat
		tank.position = Vector3(-21.0 if i == 0 else 21.5, 1.6, 12.5)
		_mk(clutter, tank, "WaterTank%d" % i)
	var mast_mat := StandardMaterial3D.new()
	mast_mat.albedo_color = Color("#0d1220")
	_box(clutter, "AntennaMast", Vector3(0.18, 11.0, 0.18), Vector3(-22.0, 5.5, -8.0), mast_mat)
	var beacon := OmniLight3D.new()
	beacon.light_color = Color("#ff2a4a")
	beacon.light_energy = 3.0
	beacon.omni_range = 9.0
	beacon.position = Vector3(-22.0, 11.2, -8.0)
	_mk(clutter, beacon, "AntennaBeacon")

	# Amp flags (StageProp = toon look)
	var props := Node3D.new()
	_mk(deco, props, "Props")
	var amps := [Vector3(-21, 0, -15), Vector3(21, 0, -15), Vector3(-21, 0, 15), Vector3(21, 0, 15)]
	for i in amps.size():
		_prop(props, "Amp%d" % i, "res://assets/models/props/prop_svl_amp_flag.glb", 3.6, Color("#ed70a7"), 0.35, amps[i], true)
	return root


# ------------------------------------------------------------------ Stage 2
func _stage2() -> Node3D:
	var root := _layout_root("Stage2VinylStage")
	root.set("stage_title", "巨型黑胶舞台")
	root.set("background_color", Color("#0a0416"))
	root.set("ambient_color", Color("#1a1030"))
	root.set("fog_color", Color("#0d0618"))
	root.set("volumetric_fog_color", Color("#7a3a9a"))
	root.set("glow_intensity", 0.95)
	root.set("key_light_energy", 1.0)
	root.set("spot_energy", 2.6)
	root.set("rain", false)
	root.set("lightning", false)
	root.set("spectrum_bars", true)
	root.set("floating_notes", true)

	var pts := []
	for i in 24:
		var a := float(i) / 24.0 * TAU
		pts.append(Vector2(cos(a) * 21.8, sin(a) * 21.8))
	_bounds(root, pts)
	_marker(root, "PlayerStart", Vector3(0.0, 0.0, 6.0))
	var sp := Node3D.new()
	_mk(root, sp, "EnemySpawns")
	for i in 12:
		var a := float(i) / 12.0 * TAU + 0.26
		_marker(sp, "S%02d" % i, Vector3(cos(a) * 17.0, 0.0, sin(a) * 17.0))
	_marker(root, "BossSpawn", Vector3(0.0, 0.0, -14.0))
	var sanct := StageSanctuary.new()
	sanct.position = Vector3(0.0, 0.0, -4.5)
	_mk(root, sanct, "Sanctuary")

	var deco := Node3D.new()
	_mk(root, deco, "Decor")
	var disc := CylinderMesh.new()
	disc.top_radius = 23.0
	disc.bottom_radius = 23.0
	disc.height = 0.6
	disc.radial_segments = 96
	var vmat := ShaderMaterial.new()
	vmat.shader = load("res://shaders/svl_vinyl.gdshader")
	vmat.set_shader_parameter("disc_radius", 23.0)
	var disc_inst := MeshInstance3D.new()
	disc_inst.mesh = disc
	disc_inst.material_override = vmat
	disc_inst.position.y = -0.3
	_mk(deco, disc_inst, "VinylDisc")

	# Tonearm
	var arm_mat := StandardMaterial3D.new()
	arm_mat.albedo_color = Color("#9aa4c4")
	arm_mat.metallic = 0.9
	arm_mat.roughness = 0.25
	var pivot := Node3D.new()
	pivot.position = Vector3(35.0, 3.2, 9.0)
	pivot.rotation.y = 0.28
	_mk(deco, pivot, "Tonearm")
	_box(pivot, "Arm", Vector3(15.0, 0.4, 0.55), Vector3(-7.5, 0.0, 0.0), arm_mat)
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color("#10131e")
	_box(pivot, "Head", Vector3(1.6, 0.5, 1.0), Vector3(-15.4, -0.2, 0.0), hm)
	var cw := MeshInstance3D.new()
	var cb := CylinderMesh.new()
	cb.top_radius = 1.4
	cb.bottom_radius = 1.4
	cb.height = 4.0
	cw.mesh = cb
	cw.material_override = arm_mat
	cw.position = Vector3(0.0, -2.0, 0.0)
	_mk(pivot, cw, "Counterweight")
	var needle := OmniLight3D.new()
	needle.light_color = Color("#ff3d6e")
	needle.light_energy = 3.0
	needle.omni_range = 7.0
	needle.position = Vector3(-15.4, -0.8, 0.0)
	_mk(pivot, needle, "NeedleLight")
	return root
