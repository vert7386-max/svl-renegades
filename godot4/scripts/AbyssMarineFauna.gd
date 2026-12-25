class_name AbyssMarineFauna
extends Node3D

# Rich procedural PBR deep-sea biodiversity expansion for 《渊蓝温室 · 潮汐穹顶》 (AbyssDome).
# Adds 7 visually distinct animated marine species strictly outside the conservatory glass dome
# and entry tunnel, harmoniously placed across all 5 seabed wonder zones:
#   1. 星斑鲸鲨 (Bioluminescent Whale Shark) — outer basin mid-high glide, starry dorsal spots, 2 remoras
#   2. 银辉皇带鱼 (Iridescent Oarfish) — 14-segment sinusoidal silver ribbon w/ glowing crimson crest
#   3. 幽光小飞象章鱼 (Abyssal Dumbo Octopuses ×2) — cute ear-flapping glowing octopuses w/ 8 waving arms
#   4. 远古发光鹦鹉螺群 (Chambered Nautiluses ×7) — spiral glowing shells gliding around East triple arches
#   5. 幻彩海天使群 (Clione / Sea Angels ×14) — fluttering translucent fairies w/ glowing core (drawn to Blue UV!)
#   6. 琉璃叶海龙群 (Leafy Sea Dragons ×8) — hovering golden/jade sea-dragons among North sea-lilies
#   7. 珊瑚热带微光鱼群 (Reef Clownfish & Regal Tangs ×30) — vivid orange-striped & royal-blue coral swimmers

var _rng := RandomNumberGenerator.new()
var _bio_glow_mats: Array[StandardMaterial3D] = []

# 1. Whale Shark
var _whale_shark: Node3D
var _ws_tail: Node3D
var _ws_remoras: Array[Dictionary] = []
var _ws_angle := 0.85

# 2. Iridescent Oarfish (14 articulated ribbon segments)
var _oarfish_root: Node3D
var _oarfish_segs: Array[Node3D] = []
var _oarfish_angle := -0.45

# 3. Abyssal Dumbo Octopuses (2)
var _octopuses: Array[Dictionary] = []

# 4. Chambered Nautiluses (7)
var _nautiluses: Array[Dictionary] = []

# 5. Sea Angels / Clione (14)
var _sea_angels: Array[Dictionary] = []

# 6. Leafy Sea Dragons (8)
var _sea_dragons: Array[Dictionary] = []

# 7. Reef Clownfish & Regal Tangs (30)
var _reef_fish: Array[Dictionary] = []


func build_all(bio_glow_out: Array[StandardMaterial3D]) -> void:
	_rng.seed = 20261224
	_bio_glow_mats = bio_glow_out

	_build_whale_shark()
	_build_oarfish()
	_build_dumbo_octopuses()
	_build_nautiluses()
	_build_sea_angels()
	_build_sea_dragons()
	_build_reef_fish()


func get_bonus_anchor(id: String) -> Dictionary:
	match id:
		"whale_shark":
			if _whale_shark != null:
				return {"pos": _whale_shark.global_position, "valid": true}
		"oarfish":
			if not _oarfish_segs.is_empty():
				return {"pos": _oarfish_segs[0].global_position, "valid": true}
		"dumbo_octo":
			if not _octopuses.is_empty():
				var n: Node3D = _octopuses[0]["node"]
				return {"pos": n.global_position, "valid": true}
		"sea_angels":
			if not _sea_angels.is_empty():
				var n: Node3D = _sea_angels[0]["node"]
				return {"pos": n.global_position, "valid": true}
	return {"pos": Vector3.ZERO, "valid": false}


func get_species_counts() -> Dictionary:
	return {
		"whale_shark": 1 if _whale_shark != null else 0,
		"oarfish": 1 if not _oarfish_segs.is_empty() else 0,
		"dumbo_octopuses": _octopuses.size(),
		"nautiluses": _nautiluses.size(),
		"sea_angels": _sea_angels.size(),
		"sea_dragons": _sea_dragons.size(),
		"reef_fish": _reef_fish.size(),
	}


# ---------- Material & Mesh Helpers ----------

func _mat(col: Color, rough := 0.45, metal := 0.05, emit := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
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


func _sphere(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, sc := Vector3.ONE, rot_deg := Vector3.ZERO, segs := 14, rings := 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r; sm.height = h; sm.radial_segments = segs; sm.rings = rings
	mi.mesh = sm; mi.material_override = mat
	mi.position = pos; mi.scale = sc; mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO, segs := 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat
	mi.position = pos; mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat
	mi.position = pos; mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _tunnel_clearance_y(px: float, pz: float, raw_y: float, pad_y := 1.4) -> float:
	if pz < 9.2 or pz > 21.6:
		return raw_y
	var z_b := smoothstep(9.2, 11.2, pz) * smoothstep(21.6, 19.4, pz)
	var x_b := 1.0 - smoothstep(3.4, 6.2, absf(px))
	var k := z_b * x_b
	if k <= 0.0:
		return raw_y
	return maxf(raw_y, lerpf(raw_y, 4.6 + pad_y, k))


# ---------- 1. Bioluminescent Whale Shark (星斑鲸鲨) ----------

func _build_whale_shark() -> void:
	# Nose faces local -Z!
	_whale_shark = Node3D.new()
	_whale_shark.name = "BiolumWhaleShark"
	add_child(_whale_shark)

	var top_m := _mat(Color(0.08, 0.19, 0.32), 0.36, 0.14, Color(0.10, 0.34, 0.56), 0.35)
	var belly_m := _mat(Color(0.76, 0.86, 0.94), 0.52, 0.04)
	var spot_m := _mat(Color(0.68, 0.96, 1.0), 0.18, 0.0, Color(0.46, 0.92, 1.0), 2.15)
	var eye_m := _mat(Color(0.04, 0.08, 0.14), 0.12, 0.4)
	_bio_glow_mats.append(spot_m)

	# Broad streamlined whale-shark torso (-Z head -> +Z peduncle)
	_sphere(_whale_shark, 1.25, 7.6, Vector3(0.0, 0.0, 0.0), top_m, Vector3(1.12, 1.0, 0.72), Vector3(90.0, 0.0, 0.0), 20, 12)
	_sphere(_whale_shark, 1.15, 7.0, Vector3(0.0, -0.34, 0.08), belly_m, Vector3(0.98, 1.0, 0.44), Vector3(90.0, 0.0, 0.0), 16, 8)
	# Sleek wide whale-shark snout smoothly blended into head
	_sphere(_whale_shark, 0.90, 2.2, Vector3(0.0, -0.06, -2.75), top_m, Vector3(1.06, 0.48, 0.92), Vector3.ZERO, 16, 8)
	for sx_v in [-1.0, 1.0]:
		var sx: float = float(sx_v)
		_sphere(_whale_shark, 0.085, 0.17, Vector3(sx * 0.96, 0.03, -2.95), eye_m)
		# Swept pectoral shark fins
		_sphere(_whale_shark, 1.0, 2.0, Vector3(sx * 2.15, -0.36, -0.85), top_m, Vector3(1.95, 0.09, 0.68), Vector3(0.0, sx * -24.0, sx * -10.0), 12, 6)
		# Pelvic fins
		_sphere(_whale_shark, 0.52, 1.0, Vector3(sx * 0.82, -0.38, 1.65), top_m, Vector3(0.88, 0.08, 0.42), Vector3(0.0, sx * -20.0, sx * -8.0), 8, 4)

	# Tall triangular dorsal fin + small rear dorsal
	_sphere(_whale_shark, 0.55, 1.45, Vector3(0.0, 1.15, 0.55), top_m, Vector3(0.18, 1.15, 0.68), Vector3(-24.0, 0.0, 0.0), 10, 6)
	_sphere(_whale_shark, 0.25, 0.62, Vector3(0.0, 0.68, 2.55), top_m, Vector3(0.16, 0.95, 0.52), Vector3(-22.0, 0.0, 0.0), 8, 5)

	# Signature glowing checkerboard starry spots sitting flush ON TOP of exact torso ellipsoid!
	var ax := 1.40; var ay := 0.90; var az := 3.80
	for zi in range(9):
		var zp := -2.45 + float(zi) * 0.60
		var z_term := (zp / az) * (zp / az)
		var max_x := ax * sqrt(maxf(0.04, 1.0 - z_term)) * 0.78
		for xi in range(-2, 3):
			var xf := (float(xi) / 2.2) * max_x
			var x_term := (xf / ax) * (xf / ax)
			var rem := 1.0 - x_term - z_term
			if rem > 0.04:
				var yf := ay * sqrt(rem) + 0.025
				var spot_r := 0.088 if (zi + xi) % 2 == 0 else 0.062
				_sphere(_whale_shark, spot_r, spot_r * 0.45, Vector3(xf, yf, zp), spot_m, Vector3.ONE, Vector3.ZERO, 8, 4)

	# Articulated sweeping vertical crescent caudal tail fin!
	_ws_tail = Node3D.new()
	_ws_tail.position = Vector3(0.0, 0.0, 3.45)
	_whale_shark.add_child(_ws_tail)
	_cyl(_ws_tail, 0.26, 0.56, 2.1, Vector3(0.0, 0.0, 0.85), top_m, Vector3(90.0, 0.0, 0.0), 10)
	_sphere(_ws_tail, 0.68, 2.4, Vector3(0.0, 0.86, 2.15), top_m, Vector3(0.12, 1.25, 0.44), Vector3(-34.0, 0.0, 0.0), 10, 5)
	_sphere(_ws_tail, 0.52, 1.65, Vector3(0.0, -0.58, 1.98), top_m, Vector3(0.12, 1.05, 0.36), Vector3(36.0, 0.0, 0.0), 10, 5)

	# 2 sleek companion remora fish gliding beneath the whale shark
	var rem_m := _mat(Color(0.46, 0.76, 0.90), 0.32, 0.24, Color(0.24, 0.66, 0.88), 0.55)
	for ri in range(2):
		var rn := Node3D.new()
		_sphere(rn, 0.09, 0.62, Vector3.ZERO, rem_m, Vector3(0.65, 1.0, 0.55), Vector3(90.0, 0.0, 0.0), 8, 5)
		_box(rn, Vector3(0.02, 0.20, 0.18), Vector3(0.0, 0.0, 0.34), rem_m)
		_whale_shark.add_child(rn)
		_ws_remoras.append({"node": rn, "side": -1.35 if ri == 0 else 1.35, "z": -0.3 + float(ri) * 0.9, "ph": float(ri) * 2.2})


# ---------- 2. Iridescent Oarfish (银辉皇带鱼 — 14-Segment Sinusoidal Ribbon) ----------

func _build_oarfish() -> void:
	_oarfish_root = Node3D.new()
	_oarfish_root.name = "IridescentOarfish"
	add_child(_oarfish_root)

	var silver_m := _mat(Color(0.86, 0.94, 1.0), 0.14, 0.86, Color(0.42, 0.82, 1.0), 0.65)
	var crest_m := _mat(Color(1.0, 0.34, 0.42), 0.24, 0.08, Color(1.0, 0.28, 0.38), 2.45)
	var fin_m := _mat(Color(1.0, 0.48, 0.56, 0.78), 0.25, 0.0, Color(1.0, 0.36, 0.48), 1.65, 0.78)
	_bio_glow_mats.append(crest_m)
	_bio_glow_mats.append(fin_m)

	var seg_count := 16
	for i in range(seg_count):
		var sn := Node3D.new()
		_oarfish_root.add_child(sn)
		var u := float(i) / float(seg_count - 1)
		var taper := lerpf(1.0, 0.20, u * u)
		# Sleek overlapping metallic silver ribbon segment (no bead gaps!)
		_sphere(sn, 0.24 * taper, 1.38, Vector3.ZERO, silver_m, Vector3(0.30, 1.0, 1.30), Vector3(90.0, 0.0, 0.0), 10, 6)
		# Seamless continuous glowing crimson dorsal silk fin running full length!
		_sphere(sn, 0.22 * taper, 1.32, Vector3(0.0, 0.28 * taper, 0.0), fin_m, Vector3(0.09, 1.0, 0.95), Vector3(90.0, 0.0, 0.0), 8, 5)
		if i == 0:
			# Iconic regal scarlet crown plumes sweeping back over brow!
			for pi in range(4):
				var pl_h := 1.05 - float(pi) * 0.16
				_cyl(sn, 0.012, 0.032, pl_h, Vector3(0.0, 0.42 + pl_h * 0.35, -0.10 + float(pi) * 0.12), crest_m, Vector3(-36.0 - float(pi) * 8.0, 0.0, 0.0), 6)
			# Two long delicate glowing crimson oar-like pelvic feelers
			for sx_v in [-1.0, 1.0]:
				var sx: float = float(sx_v)
				_cyl(sn, 0.010, 0.022, 1.45, Vector3(sx * 0.18, -0.58, 0.18), crest_m, Vector3(48.0, 0.0, sx * -14.0), 6)
			# Luminous sapphire eyes
			var eye_m := _mat(Color(0.96, 0.94, 0.56), 0.1, 0.2, Color(1.0, 0.90, 0.45), 1.8)
			for sx_v in [-1.0, 1.0]:
				_sphere(sn, 0.065, 0.13, Vector3(float(sx_v) * 0.11, 0.08, -0.34), eye_m, Vector3.ONE, Vector3.ZERO, 8, 5)
		_oarfish_segs.append(sn)


# ---------- 3. Abyssal Dumbo Octopuses ×2 (幽光小飞象章鱼) ----------

func _build_dumbo_octopuses() -> void:
	var cfgs := [
		{"center": Vector3(-13.4, 2.2, -16.8), "col": Color(0.98, 0.64, 0.84), "glow": Color(1.0, 0.56, 0.86), "sc": 1.15, "r": 2.4},
		{"center": Vector3(13.8, 2.8, 19.2),   "col": Color(0.56, 0.84, 1.00), "glow": Color(0.42, 0.88, 1.00), "sc": 1.05, "r": 2.8},
	]
	for ci in range(cfgs.size()):
		var c: Dictionary = cfgs[ci]
		var col: Color = c["col"]
		var glow: Color = c["glow"]
		var body_m := _mat(Color(col.r, col.g, col.b, 0.82), 0.16, 0.04, glow, 0.95, 0.82)
		var dot_m := _mat(Color(1.0, 0.96, 0.84), 0.12, 0.0, glow.lightened(0.25), 2.35)
		var eye_m := _mat(Color(0.04, 0.06, 0.10), 0.06, 0.35)
		_bio_glow_mats.append(dot_m)

		var root := Node3D.new()
		root.scale = Vector3.ONE * float(c["sc"])
		add_child(root)
		# Cute plump gelatinous dome mantle
		_sphere(root, 0.56, 1.12, Vector3(0.0, 0.36, 0.0), body_m, Vector3(1.0, 1.05, 0.95), Vector3.ZERO, 16, 10)
		# Cute dark shiny eyes on front face (-Z)
		for sx_v in [-1.0, 1.0]:
			var sx: float = float(sx_v)
			_sphere(root, 0.088, 0.17, Vector3(sx * 0.24, 0.18, -0.48), eye_m, Vector3.ONE, Vector3.ZERO, 10, 6)
			_sphere(root, 0.028, 0.056, Vector3(sx * 0.22, 0.22, -0.56), dot_m, Vector3.ONE, Vector3.ZERO, 6, 4)

		# Signature flapping "Dumbo" ear-like mantle fins!
		var ear_l := Node3D.new(); ear_l.position = Vector3(-0.48, 0.52, 0.0); root.add_child(ear_l)
		_sphere(ear_l, 0.42, 0.84, Vector3(-0.34, 0.0, 0.02), body_m, Vector3(1.05, 0.14, 0.62), Vector3.ZERO, 10, 5)
		var ear_r := Node3D.new(); ear_r.position = Vector3(0.48, 0.52, 0.0); root.add_child(ear_r)
		_sphere(ear_r, 0.42, 0.84, Vector3(0.34, 0.0, 0.02), body_m, Vector3(1.05, 0.14, 0.62), Vector3.ZERO, 10, 5)

		# 8 graceful webbed waving tentacles studded with glowing suction pearls
		var arms: Array[Node3D] = []
		for ai in range(8):
			var a := float(ai) * TAU / 8.0
			var arm := Node3D.new()
			arm.position = Vector3(cos(a) * 0.36, -0.05, sin(a) * 0.36)
			arm.rotation.y = -a
			root.add_child(arm)
			_cyl(arm, 0.095, 0.042, 0.88, Vector3(0.14, -0.38, 0.0), body_m, Vector3(0.0, 0.0, 22.0), 8)
			_sphere(arm, 0.048, 0.096, Vector3(0.28, -0.78, 0.0), dot_m, Vector3.ONE, Vector3.ZERO, 6, 4)
			arms.append(arm)

		_octopuses.append({
			"node": root,
			"ear_l": ear_l,
			"ear_r": ear_r,
			"arms": arms,
			"body_mat": body_m,
			"center": c["center"],
			"r": float(c["r"]),
			"phase": float(ci) * 2.7,
		})


# ---------- 4. Bioluminescent Chambered Nautiluses ×7 (远古发光鹦鹉螺) ----------

func _build_nautiluses() -> void:
	var shell_m := _mat(Color(0.94, 0.86, 0.72), 0.34, 0.12, Color(0.92, 0.72, 0.42), 0.52)
	var stripe_m := _mat(Color(0.26, 0.90, 0.96), 0.20, 0.10, Color(0.22, 0.92, 1.0), 1.95)
	var tent_m := _mat(Color(0.92, 0.68, 0.58), 0.55, 0.0, Color(0.96, 0.62, 0.48), 0.75)
	_bio_glow_mats.append(stripe_m)

	var base_pts := [
		Vector3(15.2, 2.2, -16.0), Vector3(19.6, 3.4, -14.2), Vector3(23.5, 2.6, -22.2),
		Vector3(26.4, 4.2, -18.8), Vector3(29.2, 3.0, -26.0), Vector3(18.0, 4.6, -21.0),
		Vector3(24.0, 5.1, -15.4),
	]
	for ni in range(base_pts.size()):
		var n := Node3D.new()
		var sc := _rng.randf_range(0.76, 1.12)
		n.scale = Vector3.ONE * sc
		add_child(n)
		# Coiled chambered shell (torus + inner core whorl + flush glowing cyan chamber ribs)
		var tm := TorusMesh.new(); tm.inner_radius = 0.15; tm.outer_radius = 0.46; tm.rings = 26
		var sh := MeshInstance3D.new(); sh.mesh = tm; sh.material_override = shell_m
		sh.rotation_degrees = Vector3(0.0, 90.0, 0.0); sh.scale = Vector3(1.0, 1.0, 0.72)
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(sh)
		_sphere(n, 0.24, 0.48, Vector3(0.0, 0.0, 0.0), shell_m, Vector3(0.72, 1.0, 1.0), Vector3.ZERO, 12, 8)
		# Flush concentric cyan glow chamber stripes hugging the shell spiral cleanly
		var rib_tm := TorusMesh.new(); rib_tm.inner_radius = 0.26; rib_tm.outer_radius = 0.31; rib_tm.rings = 22
		for sx_v in [-0.14, 0.14]:
			var rm := MeshInstance3D.new(); rm.mesh = rib_tm; rm.material_override = stripe_m
			rm.position = Vector3(float(sx_v), 0.0, 0.0); rm.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			rm.scale = Vector3(0.85, 0.85, 0.45); rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(rm)
		# Soft waving cluster of trailing cirrus tentacles (+Z trailing side)
		var t_piv := Node3D.new(); t_piv.position = Vector3(0.0, -0.14, 0.32); n.add_child(t_piv)
		for ti in range(7):
			var tx := (float(ti) - 3.0) * 0.055
			var ty := -0.06 + (float(ti % 2) * 0.06)
			_cyl(t_piv, 0.014, 0.005, 0.56, Vector3(tx, ty, 0.24), tent_m, Vector3(82.0, tx * 28.0, 0.0), 5)

		_nautiluses.append({
			"node": n,
			"t_piv": t_piv,
			"center": base_pts[ni],
			"r": _rng.randf_range(1.6, 3.2),
			"spd": _rng.randf_range(0.24, 0.46) * (1.0 if ni % 2 == 0 else -1.0),
			"phase": _rng.randf_range(0.0, TAU),
		})


# ---------- 5. Translucent Sea Angels / Clione ×14 (幻彩海天使) ----------

func _build_sea_angels() -> void:
	var body_cols := [Color(0.62, 0.90, 1.0), Color(0.94, 0.74, 1.0), Color(0.58, 1.0, 0.88)]
	var heart_m := _mat(Color(1.0, 0.56, 0.38), 0.12, 0.0, Color(1.0, 0.48, 0.28), 2.8)
	_bio_glow_mats.append(heart_m)

	for i in range(14):
		var c: Color = body_cols[i % body_cols.size()]
		var bm := _mat(Color(c.r, c.g, c.b, 0.56), 0.10, 0.0, c, 1.45, 0.56)
		_bio_glow_mats.append(bm)
		var an := Node3D.new()
		an.scale = Vector3.ONE * _rng.randf_range(0.72, 1.15)
		add_child(an)
		# Delicate tapered translucent fairy body + tiny glowing coral heart + dual horn buds
		_sphere(an, 0.13, 0.62, Vector3(0.0, 0.0, 0.0), bm, Vector3(0.85, 1.0, 0.85), Vector3.ZERO, 10, 6)
		_sphere(an, 0.11, 0.22, Vector3(0.0, 0.28, 0.0), bm, Vector3.ONE, Vector3.ZERO, 8, 5)
		_sphere(an, 0.062, 0.14, Vector3(0.0, 0.06, 0.0), heart_m, Vector3.ONE, Vector3.ZERO, 8, 5)
		for sx_v in [-1.0, 1.0]:
			var sx: float = float(sx_v)
			_cyl(an, 0.008, 0.022, 0.12, Vector3(sx * 0.055, 0.39, 0.0), bm, Vector3(0.0, 0.0, sx * -18.0), 5)
		# Fluttering fairy wing paddles!
		var wl := Node3D.new(); wl.position = Vector3(-0.09, 0.14, 0.0); an.add_child(wl)
		_sphere(wl, 0.18, 0.36, Vector3(-0.18, 0.0, 0.0), bm, Vector3(1.15, 0.14, 0.52), Vector3.ZERO, 8, 4)
		var wr := Node3D.new(); wr.position = Vector3(0.09, 0.14, 0.0); an.add_child(wr)
		_sphere(wr, 0.18, 0.36, Vector3(0.18, 0.0, 0.0), bm, Vector3(1.15, 0.14, 0.52), Vector3.ZERO, 8, 4)

		# Cluster half near SW hydrothermal rift shimmer & half gracefully outside West/North dome glass
		var in_rift := (i < 7)
		var base_c := Vector3(-16.5, 4.8, 12.2) if in_rift else Vector3(-15.5, 5.2, -7.5)
		_sea_angels.append({
			"node": an,
			"wl": wl,
			"wr": wr,
			"center": base_c + Vector3(_rng.randf_range(-4.5, 4.5), _rng.randf_range(-1.6, 2.8), _rng.randf_range(-4.5, 4.5)),
			"phase": _rng.randf_range(0.0, TAU),
			"spd": _rng.randf_range(0.55, 1.05),
		})


# ---------- 6. Leafy Luminous Sea Dragons ×8 (琉璃叶海龙) ----------

func _build_sea_dragons() -> void:
	var body_cols := [Color(0.98, 0.76, 0.34), Color(0.32, 0.94, 0.78)]
	for i in range(8):
		var col: Color = body_cols[i % body_cols.size()]
		var bm := _mat(col, 0.28, 0.12, col, 1.15)
		var leaf_m := _mat(Color(col.r, col.g, col.b, 0.68), 0.18, 0.0, col.lightened(0.20), 1.65, 0.68)
		_bio_glow_mats.append(leaf_m)

		var dr := Node3D.new()
		dr.scale = Vector3.ONE * _rng.randf_range(0.85, 1.25)
		add_child(dr)
		# Curved upright seahorse/dragon S-spine + slender tubular snout
		_sphere(dr, 0.11, 0.44, Vector3(0.0, 0.18, 0.0), bm, Vector3(0.75, 1.0, 0.92), Vector3(-14.0, 0.0, 0.0), 10, 6)
		_cyl(dr, 0.055, 0.088, 0.38, Vector3(0.0, 0.50, -0.06), bm, Vector3(20.0, 0.0, 0.0), 8)
		_sphere(dr, 0.085, 0.22, Vector3(0.0, 0.66, -0.15), bm, Vector3(0.75, 0.85, 1.15), Vector3.ZERO, 8, 5)
		_cyl(dr, 0.022, 0.036, 0.26, Vector3(0.0, 0.64, -0.32), bm, Vector3(84.0, 0.0, 0.0), 6)
		# Coiled curling prehensile lower tail
		_cyl(dr, 0.065, 0.028, 0.44, Vector3(0.0, -0.18, 0.06), bm, Vector3(-24.0, 0.0, 0.0), 8)
		var tail_tip := MeshInstance3D.new()
		var ttm := TorusMesh.new(); ttm.inner_radius = 0.06; ttm.outer_radius = 0.095; ttm.rings = 14
		tail_tip.mesh = ttm; tail_tip.material_override = bm
		tail_tip.position = Vector3(0.0, -0.40, 0.02); tail_tip.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		tail_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dr.add_child(tail_tip)
		# Flowing leafy bioluminescent frond fins along back & belly!
		for fi in range(5):
			var fy := -0.18 + float(fi) * 0.20
			_sphere(dr, 0.16, 0.34, Vector3(0.0, fy, 0.16), leaf_m, Vector3(0.14, 0.45, 1.15), Vector3(-18.0 + float(fi) * 8.0, 0.0, 0.0), 6, 4)

		var ang := -PI * 0.82 + float(i) * (PI * 0.62 / 7.0)
		var r := _rng.randf_range(14.6, 19.2)
		_sea_dragons.append({
			"node": dr,
			"base": Vector3(cos(ang) * r, _rng.randf_range(1.6, 4.4), sin(ang) * r),
			"phase": _rng.randf_range(0.0, TAU),
			"yaw": _rng.randf_range(0.0, TAU),
		})


# ---------- 7. Vibrant Reef Clownfish & Regal Tangs ×30 (珊瑚热带微光鱼群) ----------

func _build_reef_fish() -> void:
	var clown_org := _mat(Color(1.0, 0.42, 0.14), 0.28, 0.06, Color(1.0, 0.40, 0.12), 0.72)
	var clown_wht := _mat(Color(0.96, 0.97, 0.99), 0.24, 0.04, Color(0.90, 0.96, 1.0), 0.42)
	var tang_blu := _mat(Color(0.14, 0.46, 0.98), 0.26, 0.14, Color(0.16, 0.56, 1.0), 0.82)
	var tang_yel := _mat(Color(1.0, 0.84, 0.22), 0.22, 0.06, Color(1.0, 0.82, 0.20), 1.15)
	_bio_glow_mats.append(clown_org)
	_bio_glow_mats.append(tang_blu)

	var body_sm := SphereMesh.new(); body_sm.radius = 0.09; body_sm.height = 0.30; body_sm.radial_segments = 10; body_sm.rings = 6
	var stripe_cm := CylinderMesh.new(); stripe_cm.top_radius = 0.072; stripe_cm.bottom_radius = 0.072; stripe_cm.height = 0.055; stripe_cm.radial_segments = 10
	var tail_bm := BoxMesh.new(); tail_bm.size = Vector3(0.018, 0.15, 0.13)

	var clusters := [
		{"center": Vector3(17.8, 1.6, -15.0), "r": 3.4, "clown": true,  "cnt": 10}, # East Arch #1 coral
		{"center": Vector3(-7.8, 1.9, -18.5), "r": 3.8, "clown": false, "cnt": 10}, # NW Wreck coral
		{"center": Vector3(12.2, 2.1, -11.5), "r": 3.0, "clown": true,  "cnt": 10}, # NE Dome coral ring
	]
	for cl in clusters:
		var is_c: bool = bool(cl["clown"])
		var cnt: int = int(cl["cnt"])
		var cc: Vector3 = cl["center"]
		var cr: float = float(cl["r"])
		for i in range(cnt):
			var fn := Node3D.new()
			var b := MeshInstance3D.new(); b.mesh = body_sm
			b.material_override = clown_org if is_c else tang_blu
			b.rotation_degrees = Vector3(90.0, 0.0, 0.0); b.scale = Vector3(0.42, 1.35, 0.86)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fn.add_child(b)
			if is_c:
				for sz_v in [-0.04, 0.06]:
					var st := MeshInstance3D.new(); st.mesh = stripe_cm; st.material_override = clown_wht
					st.position = Vector3(0.0, 0.0, float(sz_v)); st.rotation_degrees = Vector3(90.0, 0.0, 0.0)
					st.scale = Vector3(0.55, 1.0, 1.12); st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					fn.add_child(st)
			var tail := MeshInstance3D.new(); tail.mesh = tail_bm
			tail.material_override = clown_org if is_c else tang_yel
			tail.position = Vector3(0.0, 0.0, 0.21)
			tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fn.add_child(tail)
			fn.scale = Vector3.ONE * _rng.randf_range(0.82, 1.28)
			add_child(fn)
			_reef_fish.append({
				"node": fn,
				"tail": tail,
				"center": cc,
				"r": _rng.randf_range(1.1, cr),
				"y_off": _rng.randf_range(-0.6, 1.8),
				"ang": _rng.randf_range(0.0, TAU),
				"spd": _rng.randf_range(0.45, 0.88) * (1.0 if i % 2 == 0 else -1.0),
				"phase": _rng.randf_range(0.0, TAU),
			})


# ---------- Per-Frame Smooth Animation ----------

func update(delta: float, t: float, sub_active: bool, sub_pos: Vector3, sub_fwd: Vector3, lamp_mode: int) -> void:
	var vortex_pt := sub_pos + sub_fwd * 3.8

	# 1. Starry Bioluminescent Whale Shark (graceful counter-orbit to humpback whale, r = 30.5m, y = 8.4m)
	_ws_angle -= delta * 0.046
	if _whale_shark != null:
		var wx := cos(_ws_angle) * 30.5
		var wz := sin(_ws_angle) * 30.5
		var wy := _tunnel_clearance_y(wx, wz, 8.4 + sin(t * 0.36) * 0.95, 2.2)
		var next_a := _ws_angle - 0.025
		var nx := cos(next_a) * 30.5
		var nz := sin(next_a) * 30.5
		var ny := _tunnel_clearance_y(nx, nz, 8.4 + sin((t + 0.4) * 0.36) * 0.95, 2.2)
		_whale_shark.position = Vector3(wx, wy, wz)
		_whale_shark.look_at(Vector3(nx, ny, nz), Vector3.UP)
		if _ws_tail != null:
			_ws_tail.rotation.y = sin(t * 1.45) * 0.26
		for rm in _ws_remoras:
			var rn: Node3D = rm["node"]
			var ph := float(rm["ph"])
			rn.position = Vector3(float(rm["side"]) + sin(t * 1.6 + ph) * 0.14, -0.78 + cos(t * 1.3 + ph) * 0.10, float(rm["z"]))

	# 2. 16-Segment Undulating Silver Oarfish Ribbon (seamless silk overlap!)
	_oarfish_angle += delta * 0.095
	var n_seg := _oarfish_segs.size()
	for si in range(n_seg):
		var lag := float(si) * 0.025
		var a := _oarfish_angle - lag
		var r := 24.5 + sin(a * 2.0) * 4.2
		var ox := cos(a) * r + sin(t * 2.4 - float(si) * 0.55) * 0.42
		var oz := sin(a) * r + cos(t * 2.4 - float(si) * 0.55) * 0.42
		var oy := _tunnel_clearance_y(ox, oz, 6.2 + sin(a * 3.0 + t * 0.5) * 1.65, 1.4)
		var a_nxt := a + 0.02
		var r_nxt := 24.5 + sin(a_nxt * 2.0) * 4.2
		var nx := cos(a_nxt) * r_nxt + sin(t * 2.4 - float(si) * 0.55 + 0.12) * 0.42
		var nz := sin(a_nxt) * r_nxt + cos(t * 2.4 - float(si) * 0.55 + 0.12) * 0.42
		var ny := _tunnel_clearance_y(nx, nz, 6.2 + sin(a_nxt * 3.0 + t * 0.5) * 1.65, 1.4)
		var sn := _oarfish_segs[si]
		sn.position = Vector3(ox, oy, oz)
		sn.look_at(Vector3(nx, ny, nz), Vector3.UP)

	# 3. Abyssal Dumbo Octopuses (flapping cute ears + waving 8 arms + warm-lamp blush glow!)
	for oct in _octopuses:
		var node: Node3D = oct["node"]
		var ph := float(oct["phase"])
		var cc: Vector3 = oct["center"]
		var r := float(oct["r"])
		var a := t * 0.24 + ph
		var ox := cc.x + cos(a) * r
		var oz := cc.z + sin(a) * r
		var oy := cc.y + sin(t * 0.85 + ph) * 0.65
		node.position = Vector3(ox, oy, oz)
		node.rotation = Vector3(sin(t * 0.8 + ph) * 0.12, -a + PI * 0.5, cos(t * 0.7 + ph) * 0.08)
		var flap := sin(t * 3.2 + ph) * 0.55
		(oct["ear_l"] as Node3D).rotation.z = flap
		(oct["ear_r"] as Node3D).rotation.z = -flap
		var arms: Array = oct["arms"]
		for ai in range(arms.size()):
			(arms[ai] as Node3D).rotation.z = sin(t * 2.4 + ph + float(ai) * 0.75) * 0.22
		# Shy shimmer when Warm Gold headlamp illuminates it
		var bm: StandardMaterial3D = oct["body_mat"]
		var lit := sub_active and lamp_mode == 0 and node.global_position.distance_to(sub_pos) < 16.0
		bm.emission_energy_multiplier = lerpf(bm.emission_energy_multiplier, 2.25 if lit else 0.95, clampf(delta * 3.0, 0.0, 1.0))

	# 4. Chambered Bioluminescent Nautiluses (retrograde jet-bobbing around East triple arches)
	for nt in _nautiluses:
		var node: Node3D = nt["node"]
		var cc: Vector3 = nt["center"]
		var a := t * float(nt["spd"]) + float(nt["phase"])
		var r := float(nt["r"])
		var nx := cc.x + cos(a) * r
		var nz := cc.z + sin(a) * r
		var ny := cc.y + sin(t * 1.1 + float(nt["phase"])) * 0.42
		node.position = Vector3(nx, ny, nz)
		node.rotation = Vector3(sin(t * 1.6 + float(nt["phase"])) * 0.10, -a + (0.0 if float(nt["spd"]) > 0.0 else PI), 0.0)
		(nt["t_piv"] as Node3D).rotation.x = sin(t * 3.8 + float(nt["phase"])) * 0.16

	# 5. Translucent Sea Angels / Clione (fluttering wings + drawn gracefully to Bio-Blue UV lamp!)
	for sa in _sea_angels:
		var node: Node3D = sa["node"]
		var ph := float(sa["phase"])
		var cc: Vector3 = sa["center"]
		var spd := float(sa["spd"])
		var tgt := cc + Vector3(cos(t * spd + ph) * 1.4, sin(t * spd * 1.3 + ph) * 0.75, sin(t * spd * 0.8 + ph) * 1.4)
		if sub_active and lamp_mode == 1 and tgt.distance_to(vortex_pt) < 18.0:
			tgt = vortex_pt + Vector3(cos(t * 1.8 + ph) * 1.8, sin(t * 1.4 + ph) * 0.9, sin(t * 1.8 + ph) * 1.8)
		if Vector2(tgt.x, tgt.z).length() < 12.6:
			var od := Vector2(tgt.x, tgt.z).normalized() * 12.6
			tgt.x = od.x; tgt.z = od.y
		if not sa.has("cur_pos"):
			sa["cur_pos"] = tgt; node.position = tgt
		else:
			var cp: Vector3 = (sa["cur_pos"] as Vector3).lerp(tgt, clampf(delta * 2.4, 0.0, 1.0))
			sa["cur_pos"] = cp; node.position = cp
		node.rotation = Vector3(0.12 * sin(t * 1.4 + ph), t * 0.5 + ph, 0.10 * cos(t * 1.2 + ph))
		var wf := sin(t * 7.8 + ph) * 0.72
		(sa["wl"] as Node3D).rotation.z = wf
		(sa["wr"] as Node3D).rotation.z = -wf

	# 6. Leafy Sea Dragons (serene hovering sway among North sea-lilies)
	for sd in _sea_dragons:
		var node: Node3D = sd["node"]
		var ph := float(sd["phase"])
		var bp: Vector3 = sd["base"]
		node.position = bp + Vector3(sin(t * 0.45 + ph) * 0.65, sin(t * 0.75 + ph) * 0.36, cos(t * 0.38 + ph) * 0.65)
		node.rotation = Vector3(sin(t * 0.8 + ph) * 0.09, float(sd["yaw"]) + sin(t * 0.32 + ph) * 0.55, cos(t * 0.7 + ph) * 0.08)

	# 7. Vibrant Reef Clownfish & Regal Tangs (darting around coral clusters + Bio-Blue UV vortex!)
	for rf in _reef_fish:
		var node: Node3D = rf["node"]
		var ph := float(rf["phase"])
		var cc: Vector3 = rf["center"]
		var a := float(rf["ang"]) + t * float(rf["spd"])
		var tgt := cc + Vector3(cos(a) * float(rf["r"]), float(rf["y_off"]) + sin(t * 1.8 + ph) * 0.32, sin(a) * float(rf["r"]))
		var attracted := false
		if sub_active and lamp_mode == 1 and tgt.distance_to(vortex_pt) < 16.0:
			var sa2 := t * 2.4 + ph
			tgt = vortex_pt + Vector3(cos(sa2) * 1.65, sin(sa2 * 0.8) * 0.75, sin(sa2) * 1.65)
			if Vector2(tgt.x, tgt.z).length() < 12.6:
				var od := Vector2(tgt.x, tgt.z).normalized() * 12.6
				tgt.x = od.x; tgt.z = od.y
			attracted = true
		if not rf.has("cur_pos"):
			rf["cur_pos"] = tgt; node.position = tgt
		else:
			var prev_p: Vector3 = rf["cur_pos"]
			var cp := prev_p.lerp(tgt, clampf(delta * (3.2 if attracted else 2.2), 0.0, 1.0))
			rf["cur_pos"] = cp; node.position = cp
			var diff := cp - prev_p
			if diff.length_squared() > 0.00008:
				node.rotation.y = atan2(-diff.x, -diff.z)
		(rf["tail"] as MeshInstance3D).rotation.y = sin(t * (13.0 if attracted else 10.0) + ph) * 0.42
