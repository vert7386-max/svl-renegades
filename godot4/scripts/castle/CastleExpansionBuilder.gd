class_name CastleExpansionBuilder
extends RefCounted

# Builds the full ultra-large 3-story + underground + 360-degree grounds expansion
# around the original Crimson Manor Banquet Hall & Master Bedroom Suite.
# Every coordinate aligns 1:1 with CastleLayout.

var _host: Node3D
var _tex_cache: Dictionary
var _mat_cache: Dictionary
var _rng := RandomNumberGenerator.new()

# Returned interactive handles
var door_pivots := {}            # id -> {type: "double"/"single"/"secret", l: Node3D, r: Node3D, ang: float, open: bool, swing: float}
var hide_nodes := {}             # spot_id -> {kind, door_l, door_r, lid, curtain, open_amt: float, target_open: float}
var toggle_lights := []          # Array[{pos: Vector3, zone: String, lights: Array[OmniLight3D], mats: Array[StandardMaterial3D], on: bool, base_e: float}]
var lancet_mats: Array[StandardMaterial3D] = []
var flicker_lights: Array[Dictionary] = []
var flame_meshes: Array[MeshInstance3D] = []
var portrait_pupils: Array[Dictionary] = [] # subtle lightning pupil shift!
var bell_pivot: Node3D
var blood_moon_mesh: MeshInstance3D
var blood_moon_mat: StandardMaterial3D
var glass_shard_mats: Array[StandardMaterial3D] = []
var rain_emitters: Array[GPUParticles3D] = []
var mist_emitters: Array[GPUParticles3D] = []

const TEX_DIR := "res://assets/textures/castle/"
const CELLAR_Y := CastleLayout.CELLAR_Y
const COURT_Y := CastleLayout.COURT_Y
const HALL_Y := CastleLayout.HALL_Y
const BED_Y := CastleLayout.BED_Y
const BELL_Y := CastleLayout.BELL_Y


func build_all(host: Node3D, tex_cache: Dictionary, mat_cache: Dictionary) -> Dictionary:
	_host = host
	_tex_cache = tex_cache
	_mat_cache = mat_cache
	_rng.seed = 18881

	var root := Node3D.new()
	root.name = "ManorExpansion"
	_host.add_child(root)

	_build_sky_blood_moon(root)
	_build_outer_grounds_and_fences(root)
	_build_west_rose_maze(root)
	_build_east_graveyard_and_glasshouse(root)
	_build_north_back_promenade(root)
	_build_west_wing_library(root)
	_build_east_wing_gallery_and_chapel(root)
	_build_underground_cellar_and_crypt(root)
	_build_second_floor_wings_and_veranda(root)
	_build_bell_tower(root)
	_build_all_hiding_spot_props(root)
	_build_extra_reflection_probes(root)

	return {
		"root": root,
		"door_pivots": door_pivots,
		"hide_nodes": hide_nodes,
		"toggle_lights": toggle_lights,
		"lancet_mats": lancet_mats,
		"flicker_lights": flicker_lights,
		"flame_meshes": flame_meshes,
		"portrait_pupils": portrait_pupils,
		"bell_pivot": bell_pivot,
		"blood_moon_mesh": blood_moon_mesh,
		"blood_moon_mat": blood_moon_mat,
		"glass_shard_mats": glass_shard_mats,
		"rain_emitters": rain_emitters,
	}


# ---------- Material & Geometry Helpers ----------

func _load_tex(file: String) -> Texture2D:
	if _tex_cache.has(file):
		return _tex_cache[file]
	var path := TEX_DIR + file
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_p):
			var img := Image.load_from_file(abs_p)
			if img != null:
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
	_tex_cache[file] = tex
	return tex


func _pbr_mat(key: String, albedo_f: String, normal_f := "", rough_f := "", uv_scale := Vector2.ONE, rough_val := 0.75, metal := 0.0, n_scale := 1.0, tint := Color.WHITE) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	var at := _load_tex(albedo_f)
	if at != null: m.albedo_texture = at
	if normal_f != "":
		var nt := _load_tex(normal_f)
		if nt != null:
			m.normal_enabled = true; m.normal_texture = nt; m.normal_scale = n_scale
	if rough_f != "":
		var rt := _load_tex(rough_f)
		if rt != null:
			m.roughness_texture = rt; m.roughness = 1.0
		else:
			m.roughness = rough_val
	else:
		m.roughness = rough_val
	m.metallic = metal
	m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_cache[key] = m
	return m


func _solid_mat(col: Color, rough := 0.65, metal := 0.0, emit_col := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough; m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true; m.emission = emit_col; m.emission_energy_multiplier = emit_e
	return m


func _radial_tex(inner: Color, outer: Color, sz := 64) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([inner, Color(inner.r, inner.g, inner.b, inner.a * 0.42), outer])
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.98, 0.5)
	gt.width = sz; gt.height = sz
	return gt


func _box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, cast_sh := true, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


func _cyl(p: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs := 12, cast_sh := true, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


func _sphere(p: Node3D, r: float, h: float, pos: Vector3, mat: Material, segs := 14, cast_sh := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new()
	sm.radius = r; sm.height = h; sm.radial_segments = segs; sm.rings = maxi(6, segs / 2)
	mi.mesh = sm; mi.material_override = mat; mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


func _light(p: Node3D, pos: Vector3, col: Color, energy: float, rng_m: float, flicker := false, sh := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos; l.light_color = col; l.light_energy = energy
	l.omni_range = rng_m; l.omni_attenuation = 1.38; l.shadow_enabled = sh
	p.add_child(l)
	if flicker:
		flicker_lights.append({"light": l, "base": energy, "phase": _rng.randf_range(0.0, TAU)})
	return l


func _candle(p: Node3D, pos: Vector3, h := 0.22, gold_m: Material = null) -> void:
	var gm := gold_m if gold_m != null else _solid_mat(Color(0.84, 0.65, 0.30), 0.30, 0.88)
	_cyl(p, 0.025, 0.048, 0.026, pos + Vector3(0, 0.013, 0), gm, 10, false)
	_cyl(p, 0.014, 0.016, h, pos + Vector3(0, 0.026 + h * 0.5, 0), _solid_mat(Color(0.92, 0.86, 0.74), 0.74), 8, false)
	var fl := _sphere(p, 0.017, 0.068, pos + Vector3(0, 0.026 + h + 0.032, 0), _solid_mat(Color(1.0, 0.84, 0.40), 0.2, 0.0, Color(1.0, 0.58, 0.18), 5.0), 8, false)
	flame_meshes.append(fl)


func _lantern(p: Node3D, pos: Vector3, iron_m: Material, col := Color(1.0, 0.64, 0.28), energy := 2.6, rng_m := 9.5) -> OmniLight3D:
	var gm := _solid_mat(col.lerp(Color.WHITE, 0.35), 0.22, 0.0, col, 4.2)
	_box(p, Vector3(0.18, 0.26, 0.18), pos, gm, false)
	_box(p, Vector3(0.28, 0.04, 0.28), pos + Vector3(0, 0.15, 0), iron_m, false)
	_box(p, Vector3(0.26, 0.04, 0.26), pos + Vector3(0, -0.15, 0), iron_m, false)
	for cx in [-0.11, 0.11]:
		for cz in [-0.11, 0.11]:
			_box(p, Vector3(0.03, 0.30, 0.03), pos + Vector3(cx, 0, cz), iron_m, false)
	_cyl(p, 0.025, 0.24, 0.15, pos + Vector3(0, 0.24, 0), iron_m, 6, false)
	return _light(p, pos, col, energy, rng_m, true, false)


func _mist_patch(p: Node3D, pos: Vector3, extents: Vector3, col: Color, amt := 28) -> GPUParticles3D:
	var mp := GPUParticles3D.new()
	mp.position = pos; mp.amount = amt; mp.lifetime = 7.5; mp.preprocess = 4.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.gravity = Vector3(0.0, 0.015, 0.0)
	pm.direction = Vector3(1.0, 0.0, 0.3); pm.spread = 180.0
	pm.initial_velocity_min = 0.08; pm.initial_velocity_max = 0.22
	pm.scale_min = 0.85; pm.scale_max = 1.65
	mp.process_material = pm
	var qm := QuadMesh.new(); qm.size = Vector2(3.6, 1.9)
	var mm := StandardMaterial3D.new()
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mm.albedo_texture = _radial_tex(col, Color(col.r, col.g, col.b, 0.0), 64)
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = mm
	mp.draw_pass_1 = qm
	mp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mp)
	mist_emitters.append(mp)
	return mp


func _rain_box(p: Node3D, pos: Vector3, extents: Vector3, amt: int) -> GPUParticles3D:
	var rp := GPUParticles3D.new()
	rp.position = pos; rp.amount = amt; rp.lifetime = 0.90; rp.preprocess = 0.8
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0.16, -1.0, -0.05); pm.spread = 3.0
	pm.gravity = Vector3(0.0, -14.0, 0.0)
	pm.initial_velocity_min = 12.0; pm.initial_velocity_max = 16.5
	rp.process_material = pm
	var qm := QuadMesh.new(); qm.size = Vector2(0.018, 0.66)
	var rm := StandardMaterial3D.new()
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_texture = _radial_tex(Color(0.72, 0.82, 0.98, 0.42), Color(0.55, 0.68, 0.92, 0.0), 32)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	qm.material = rm
	rp.draw_pass_1 = qm
	rp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(rp)
	rain_emitters.append(rp)
	return rp


func _make_lancet_mat(emit_e := 1.15) -> StandardMaterial3D:
	var tex := _load_tex("lancet_glass.png")
	var lm := StandardMaterial3D.new()
	lm.albedo_texture = tex; lm.roughness = 0.68
	lm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	lm.emission_enabled = true; lm.emission_texture = tex
	lm.emission_energy_multiplier = emit_e
	lancet_mats.append(lm)
	return lm


func _add_swing_double_door(parent: Node3D, id: String, center: Vector3, yaw_deg: float, half_w: float, h: float, wood_m: Material, iron_m: Material, gold_m: Material, is_glass := false) -> void:
	var grp := Node3D.new()
	grp.position = center; grp.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(grp)
	var glass_m := _solid_mat(Color(0.28, 0.38, 0.62, 0.36), 0.14, 0.12, Color(0.28, 0.42, 0.72), 0.38, 0.36)
	var lp := Node3D.new(); lp.position = Vector3(-half_w, 0.0, 0.0); grp.add_child(lp)
	var rp := Node3D.new(); rp.position = Vector3(half_w, 0.0, 0.0); grp.add_child(rp)
	for pair in [[lp, half_w * 0.5, true], [rp, -half_w * 0.5, false]]:
		var piv: Node3D = pair[0]; var cx: float = float(pair[1]); var is_l: bool = bool(pair[2])
		if is_glass:
			_box(piv, Vector3(half_w - 0.06, 0.14, 0.10), Vector3(cx, 0.07, 0.0), wood_m, false)
			_box(piv, Vector3(half_w - 0.06, 0.14, 0.10), Vector3(cx, h - 0.07, 0.0), wood_m, false)
			_box(piv, Vector3(0.12, h, 0.10), Vector3(cx - half_w * 0.42, h * 0.5, 0.0), wood_m, false)
			_box(piv, Vector3(0.12, h, 0.10), Vector3(cx + half_w * 0.42, h * 0.5, 0.0), wood_m, false)
			_box(piv, Vector3(half_w - 0.24, h - 0.28, 0.04), Vector3(cx, h * 0.5, 0.0), glass_m, false)
		else:
			_box(piv, Vector3(half_w - 0.03, h, 0.14), Vector3(cx, h * 0.5, 0.0), wood_m, true)
			_box(piv, Vector3(half_w - 0.14, 0.08, 0.18), Vector3(cx, 0.72, 0.0), iron_m, false)
			_box(piv, Vector3(half_w - 0.14, 0.08, 0.18), Vector3(cx, h - 0.72, 0.0), iron_m, false)
		var hx := cx + (half_w * 0.34 if is_l else -half_w * 0.34)
		for sz in [-0.10, 0.10]:
			_cyl(piv, 0.045, 0.045, 0.04, Vector3(hx, 1.12, sz), gold_m, 8, false, Vector3(90, 0, 0))
	door_pivots[id] = {"type": "double", "l": lp, "r": rp, "ang": 0.0, "open": false, "swing": 1.60}


func _register_toggle_light(zone: String, pos: Vector3, light: OmniLight3D, bulb_mat: StandardMaterial3D, base_e: float) -> void:
	toggle_lights.append({"zone": zone, "pos": pos, "lights": [light], "mats": [bulb_mat] if bulb_mat != null else [], "on": true, "base_e": base_e})


# ---------- Sky Blood Moon ----------

func _build_sky_blood_moon(root: Node3D) -> void:
	blood_moon_mat = _solid_mat(Color(0.98, 0.34, 0.28), 0.9, 0.0, Color(0.96, 0.28, 0.22), 2.8)
	blood_moon_mesh = _sphere(root, 7.6, 15.2, Vector3(-16.0, 34.0, 74.0), blood_moon_mat, 28, false)
	# Subtle halo glow behind moon
	var halo_m := StandardMaterial3D.new()
	halo_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_m.albedo_texture = _radial_tex(Color(0.95, 0.24, 0.22, 0.45), Color(0.45, 0.04, 0.08, 0.0), 64)
	var hq := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(38.0, 38.0)
	hq.mesh = qm; hq.material_override = halo_m; hq.position = Vector3(-16.0, 34.0, 75.5)
	hq.rotation_degrees = Vector3(16.0, 180.0, 0.0)
	hq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hq)


# ---------- Extended Grounds & 360 Perimeter Iron Fence ----------

func _build_outer_grounds_and_fences(root: Node3D) -> void:
	var g := Node3D.new(); g.name = "OuterGrounds"; root.add_child(g)
	var wet_stone_m := _pbr_mat("wet_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(7.0, 7.0), 0.24, 0.08, 1.35, Color(0.72, 0.76, 0.88))
	var moss_m := _pbr_mat("moss_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(12.0, 10.0), 0.84, 0.0, 1.25, Color(0.42, 0.48, 0.46))
	var stone_m := _pbr_mat("gothic_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(4.0, 2.0), 0.78, 0.0, 1.45)
	var iron_m := _solid_mat(Color(0.08, 0.08, 0.10), 0.44, 0.84)

	# Huge wet slate grounds strictly OUTSIDE the manor footprint (ZERO lid blocking WestLibrary secret cellar stair OR Rose Maze well shaft!)
	# West Rose Maze split cleanly around Well shaft hole (x: -27.38..-25.82, z: -9.98..-8.42)
	_box(g, Vector3(18.62, 0.36, 54.0), Vector3(-36.69, -0.22, 1.5), moss_m, false)    # Far west (x: -46.0..-27.38)
	_box(g, Vector3(6.02, 0.36, 54.0), Vector3(-22.81, -0.22, 1.5), moss_m, false)     # East of well (x: -25.82..-19.80)
	_box(g, Vector3(1.56, 0.36, 15.52), Vector3(-26.60, -0.22, -17.74), moss_m, false) # North of well (z: -25.5..-9.98)
	_box(g, Vector3(1.56, 0.36, 36.92), Vector3(-26.60, -0.22, 10.04), moss_m, false)  # South of well (z: -8.42..+28.5)
	_box(g, Vector3(25.8, 0.36, 54.0), Vector3(33.1, -0.22, 1.5), moss_m, false)       # East Graveyard (x: +20.20..+46.0)
	_box(g, Vector3(42.0, 0.36, 15.0), Vector3(0.0, -0.22, -19.05), wet_stone_m, false) # North Back Promenade (z: -26.55..-11.55)
	_box(g, Vector3(2.8, 0.36, 21.0), Vector3(-18.6, -0.22, 18.0), moss_m, false)    # SW corner filler south of manor wall
	_box(g, Vector3(2.8, 0.36, 21.0), Vector3(18.9, -0.22, 18.0), moss_m, false)     # SE corner filler south of manor wall
	# Stone garden paths connecting courtyard <-> maze <-> north promenade <-> graveyard
	_box(g, Vector3(13.0, 0.04, 2.8), Vector3(-15.0, 0.0, 14.2), wet_stone_m, false)
	_box(g, Vector3(13.0, 0.04, 2.8), Vector3(15.0, 0.0, 14.2), wet_stone_m, false)
	_box(g, Vector3(44.0, 0.04, 3.0), Vector3(0.0, 0.0, -14.8), wet_stone_m, false)
	# Courtyard west/east arch pillar frames flanking open gates z: 12.2..16.2!
	for sx in [-8.8, 8.8]:
		for gz in [12.0, 16.4]:
			_box(g, Vector3(0.76, 2.55, 0.76), Vector3(sx, 1.27, gz), stone_m)
			_box(g, Vector3(0.92, 0.16, 0.92), Vector3(sx, 2.60, gz), stone_m)
		_lantern(g, Vector3(sx, 2.95, 12.0), iron_m, Color(1.0, 0.66, 0.30), 2.1, 8.5)

	# Perimeter Estate Wall & Wrought-Iron Spikes
	var segs := [
		[Vector3(68.0, 0.95, 0.55), Vector3(0.0, 0.47, 23.2)],  # South
		[Vector3(68.0, 0.95, 0.55), Vector3(0.0, 0.47, -20.6)], # North
		[Vector3(0.55, 0.95, 44.2), Vector3(-33.6, 0.47, 1.3)], # West
		[Vector3(0.55, 0.95, 44.2), Vector3(33.8, 0.47, 1.3)],  # East
	]
	for sg in segs:
		_box(g, sg[0], sg[1], stone_m, false)
	# Iron spikes along perimeter
	for ix in range(-32, 34, 4):
		_cyl(g, 0.03, 0.03, 1.5, Vector3(float(ix), 1.65, 23.2), iron_m, 6, false)
		_cyl(g, 0.03, 0.03, 1.5, Vector3(float(ix), 1.65, -20.6), iron_m, 6, false)
	for iz in range(-20, 24, 4):
		_cyl(g, 0.03, 0.03, 1.5, Vector3(-33.6, 1.65, float(iz)), iron_m, 6, false)
		_cyl(g, 0.03, 0.03, 1.5, Vector3(33.8, 1.65, float(iz)), iron_m, 6, false)


# ---------- West Side: Misty Rose Maze Garden ----------

func _build_west_rose_maze(root: Node3D) -> void:
	var m := Node3D.new(); m.name = "RoseMazeGarden"; root.add_child(m)
	var hedge_m := _solid_mat(Color(0.08, 0.16, 0.10), 0.92, 0.0)
	var hedge_top_m := _solid_mat(Color(0.11, 0.21, 0.12), 0.88, 0.0)
	var rose_r := _solid_mat(Color(0.68, 0.08, 0.16), 0.62, 0.0, Color(0.55, 0.06, 0.12), 0.35)
	var rose_w := _solid_mat(Color(0.88, 0.84, 0.86), 0.58, 0.0, Color(0.66, 0.72, 0.88), 0.24)
	var stone_m := _pbr_mat("gothic_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(2.0, 2.0), 0.78, 0.0, 1.3)
	var water_m := _solid_mat(Color(0.12, 0.20, 0.32, 0.82), 0.08, 0.15, Color(0.18, 0.30, 0.52), 0.25, 0.82)
	var iron_m := _solid_mat(Color(0.09, 0.09, 0.11), 0.42, 0.85)

	# Chest-high boxwood hedges (h = 1.48m) matching CastleLayout collision rects!
	var leaf_m := _pbr_mat("hedge_leaf", "gothic_stone_albedo.png", "gothic_stone_normal.png", "", Vector2(3.0, 1.0), 0.92, 0.0, 0.6, Color(0.14, 0.30, 0.16))
	var leaf_top_m := _pbr_mat("hedge_top", "gothic_stone_albedo.png", "gothic_stone_normal.png", "", Vector2(3.0, 1.0), 0.90, 0.0, 0.5, Color(0.18, 0.36, 0.18))
	for rect in CastleLayout.get_maze_hedges():
		var cx := rect.position.x + rect.size.x * 0.5
		var cz := rect.position.y + rect.size.y * 0.5
		_box(m, Vector3(rect.size.x, 1.46, rect.size.y), Vector3(cx, 0.73, cz), leaf_m, true)
		_box(m, Vector3(rect.size.x + 0.08, 0.16, rect.size.y + 0.08), Vector3(cx, 1.46, cz), leaf_top_m, false)
		# Organic scalloped foliage clusters & vivid blooming crimson/ivory roses on BOTH sides!
		var span := maxf(rect.size.x, rect.size.y)
		var count := maxi(3, int(span / 1.15))
		for i in range(count):
			var u := (float(i) + 0.5) / float(count) - 0.5
			var along_x := rect.size.x >= rect.size.y
			var rx := cx + (u * rect.size.x if along_x else 0.0)
			var rz := cz + (u * rect.size.y if not along_x else 0.0)
			_sphere(m, 0.34, 0.22, Vector3(rx, 1.46, rz), leaf_top_m, 8, false)
			for side_v in [-1.0, 1.0]:
				var side: float = float(side_v)
				var off_bush: float = side * 0.35
				var off_rose: float = side * 0.37
				_sphere(m, 0.16, 0.22, Vector3(rx + (0.0 if along_x else off_bush), _rng.randf_range(0.55, 1.28), rz + (off_bush if along_x else 0.0)), leaf_top_m, 7, false)
				_sphere(m, 0.075, 0.11, Vector3(rx + (0.0 if along_x else off_rose), _rng.randf_range(0.58, 1.28), rz + (off_rose if along_x else 0.0)), rose_r if (i + int(side > 0.0)) % 3 != 0 else rose_w, 7, false)

	# Centerpiece Tiered Stone Rose Fountain at (-26.6, 0.0, 3.2)
	var fp := Vector3(-26.6, COURT_Y, 3.2)
	_cyl(m, 1.92, 2.02, 0.44, fp + Vector3(0, 0.22, 0), stone_m, 24, true)
	_cyl(m, 1.72, 1.72, 0.12, fp + Vector3(0, 0.40, 0), water_m, 24, false)
	_cyl(m, 0.26, 0.42, 1.35, fp + Vector3(0, 0.85, 0), stone_m, 14, true)
	_cyl(m, 0.88, 0.32, 0.22, fp + Vector3(0, 1.48, 0), stone_m, 18, true)
	_cyl(m, 0.16, 0.22, 0.85, fp + Vector3(0, 1.95, 0), stone_m, 12, true)
	# Rose statue finial + cool moonlit lantern glow
	_sphere(m, 0.24, 0.52, fp + Vector3(0, 2.50, 0), stone_m, 12, true)
	_light(m, fp + Vector3(0, 2.35, 0), Color(0.72, 0.84, 1.0), 4.6, 16.0, false, false)
	_mist_patch(m, fp + Vector3(0, 0.95, 0), Vector3(1.1, 0.4, 1.1), Color(0.68, 0.78, 0.94, 0.14), 16)

	# OPEN physical stone well shaft at (-26.6, 0.0, -9.2) connecting straight down into Underground Well Tunnel!
	var wp := CastleLayout.WELL_TOP_PT
	var wood_m_w := _pbr_mat("dark_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png")
	# Hollow N/W/E stone curb walls (SOUTH entry wide open toward m_well so player walks straight onto ladder!)
	_box(m, Vector3(2.24, 0.92, 0.34), wp + Vector3(0.0, 0.46, -0.95), stone_m, true)   # North curb
	_box(m, Vector3(0.34, 0.92, 1.80), wp + Vector3(-0.95, 0.46, -0.05), stone_m, true) # West curb
	_box(m, Vector3(0.34, 0.92, 1.80), wp + Vector3(0.95, 0.46, -0.05), stone_m, true)  # East curb
	_box(m, Vector3(1.56, 0.14, 0.36), wp + Vector3(0.0, 0.07, 0.92), stone_m, false)   # South threshold step
	# Subterranean vertical brick shaft walls dropping from y = 0.0 down to tunnel ceiling y = -1.00!
	_box(m, Vector3(1.90, 1.24, 0.24), wp + Vector3(0.0, -0.52, -0.90), stone_m, false)
	_box(m, Vector3(1.90, 1.24, 0.24), wp + Vector3(0.0, -0.52, 0.90), stone_m, false)
	_box(m, Vector3(0.24, 1.24, 1.80), wp + Vector3(-0.90, -0.52, 0.0), stone_m, false)
	_box(m, Vector3(0.24, 1.24, 1.80), wp + Vector3(0.90, -0.52, 0.0), stone_m, false)
	# Raised canopy posts & roof (y = 3.10 = generous climb-out headroom!)
	for sx in [-0.95, 0.95]:
		_box(m, Vector3(0.14, 2.30, 0.14), wp + Vector3(sx, 2.02, -0.05), wood_m_w, true)
	_box(m, Vector3(2.45, 0.18, 1.70), wp + Vector3(0.0, 3.16, -0.05), stone_m, true)
	_cyl(m, 0.055, 0.055, 1.9, wp + Vector3(0, 2.55, -0.68), wood_m_w, 8, false, Vector3(0, 0, 90))
	# REAL continuous physical climbable Well Ladder rising from CELLAR_Y (-4.20) up to y = +1.18!
	var lad_n_z := wp.z - 0.68 # flush against north shaft wall (-9.88)
	var lad_h := 1.18 - CELLAR_Y
	for lx in [-0.28, 0.28]:
		_box(m, Vector3(0.075, lad_h, 0.075), Vector3(wp.x + lx, CELLAR_Y + lad_h * 0.5, lad_n_z), wood_m_w, true)
	var w_rungs := int(floorf((lad_h - 0.30) / 0.34))
	for ri in range(w_rungs):
		_box(m, Vector3(0.56, 0.048, 0.048), Vector3(wp.x, CELLAR_Y + 0.34 + float(ri) * 0.34, lad_n_z + 0.02), iron_m, false)
	# Soft moonbeam glow guiding eye into the well shaft
	_lantern(m, wp + Vector3(0.95, 2.35, 0.55), iron_m, Color(0.76, 0.88, 1.0), 2.8, 10.5)

	# Perimeter maze lamps & misty fog beds
	for lp in [Vector3(-21.8, 2.1, 4.4), Vector3(-24.2, 2.1, 12.6), Vector3(-31.0, 2.1, -2.5)]:
		_cyl(m, 0.08, 0.11, 2.0, Vector3(lp.x, 1.0, lp.z), iron_m, 8, false)
		_lantern(m, lp, iron_m, Color(0.92, 0.62, 0.38), 2.0, 8.5)
	_mist_patch(m, Vector3(-26.8, 0.58, 2.8), Vector3(5.6, 0.32, 8.2), Color(0.56, 0.64, 0.80, 0.09), 26)


# ---------- East Side: Moonlit Graveyard & Shattered Glasshouse ----------

func _build_east_graveyard_and_glasshouse(root: Node3D) -> void:
	var e := Node3D.new(); e.name = "GraveyardAndGlasshouse"; root.add_child(e)
	var stone_m := _pbr_mat("grave_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(1.5, 1.5), 0.84, 0.0, 1.4, Color(0.64, 0.66, 0.74))
	var iron_m := _solid_mat(Color(0.08, 0.09, 0.11), 0.38, 0.86)
	var dead_wood_m := _solid_mat(Color(0.14, 0.11, 0.10), 0.94, 0.0)
	var glass_m := _solid_mat(Color(0.46, 0.64, 0.88, 0.18), 0.06, 0.25, Color(0.28, 0.44, 0.74), 0.06, 0.18)
	var shard_m := _solid_mat(Color(0.80, 0.92, 1.0, 0.82), 0.04, 0.45, Color(0.52, 0.72, 1.0), 0.42, 0.82)
	glass_shard_mats.append(shard_m)

	# Tilted weathered tombstones & Gothic crosses scattered around East yard (clear of paths & glasshouse!)
	var graves := [
		Vector3(23.5, 0, 10.6), Vector3(26.2, 0, 11.4), Vector3(30.4, 0, 10.2), Vector3(32.0, 0, 7.6),
		Vector3(22.0, 0, 6.8), Vector3(32.2, 0, 1.8), Vector3(32.4, 0, -4.4), Vector3(31.0, 0, -11.4),
		Vector3(24.6, 0, -12.6), Vector3(28.8, 0, 15.2), Vector3(24.2, 0, 16.4),
	]
	for i in range(graves.size()):
		var gp: Vector3 = graves[i]
		var tilt := Vector3(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-22.0, 22.0), _rng.randf_range(-12.0, 12.0))
		if i % 3 == 0:
			var cross := Node3D.new(); cross.position = gp; cross.rotation_degrees = tilt; e.add_child(cross)
			_box(cross, Vector3(0.46, 0.16, 0.28), Vector3(0, 0.08, 0), stone_m, true)
			_box(cross, Vector3(0.16, 1.35, 0.14), Vector3(0, 0.72, 0), stone_m, true)
			_box(cross, Vector3(0.66, 0.14, 0.14), Vector3(0, 1.04, 0), stone_m, true)
		else:
			_box(e, Vector3(0.58, _rng.randf_range(0.85, 1.25), 0.16), gp + Vector3(0, 0.50, 0), stone_m, true, tilt)

	# Gnarled dead trees silhouetting against the blood moon
	for tp in [Vector3(31.6, 0, 13.8), Vector3(32.4, 0, -9.8), Vector3(22.6, 0, -15.8), Vector3(-31.2, 0, -13.8)]:
		_cyl(e, 0.16, 0.36, 4.6, tp + Vector3(0, 2.3, 0), dead_wood_m, 7, true, Vector3(4, 0, -5))
		_cyl(e, 0.05, 0.14, 2.4, tp + Vector3(-0.7, 4.3, 0.2), dead_wood_m, 6, false, Vector3(12, 0, 46))
		_cyl(e, 0.04, 0.12, 2.1, tp + Vector3(0.8, 4.8, -0.3), dead_wood_m, 6, false, Vector3(-18, 0, -38))

	# Playable Shattered Glasshouse / Conservatory (x: 23.2..31.6, z: -8.5..5.5)
	var gh := Node3D.new(); gh.name = "Glasshouse"; e.add_child(gh)
	_box(gh, Vector3(8.4, 0.08, 14.0), Vector3(27.4, 0.02, -1.5), _pbr_mat("wet_stone", "gothic_stone_albedo.png"), false)
	# Corner iron columns & mid-rib trusses
	for pz in [-8.5, -5.0, -1.5, 2.0, 5.5]:
		for px in [23.2, 31.6]:
			_box(gh, Vector3(0.18, 3.85, 0.18), Vector3(px, 1.92, pz), iron_m, true)
		# Pitched iron roof rafters
		_box(gh, Vector3(4.9, 0.12, 0.12), Vector3(25.3, 4.55, pz), iron_m, false, Vector3(0, 0, 22.0))
		_box(gh, Vector3(4.9, 0.12, 0.12), Vector3(29.5, 4.55, pz), iron_m, false, Vector3(0, 0, -22.0))
	# Ridge beam
	_box(gh, Vector3(0.16, 0.16, 14.2), Vector3(27.4, 5.45, -1.5), iron_m, false)
	# Low stone kneewall + mullioned Victorian glass panels (open at South z=5.5, North z=-8.5, West x=23.2 z=-1.5!)
	for px in [23.2, 31.6]:
		for pz in [-6.75, -3.25, 0.25, 3.75]:
			if px == 23.2 and pz > -3.5 and pz < 0.5:
				continue # West doorway!
			_box(gh, Vector3(0.16, 0.65, 3.4), Vector3(px, 0.32, pz), stone_m)
			if not (px == 31.6 and pz > -0.5 and pz < 1.5): # jagged broken pane gap
				_box(gh, Vector3(0.05, 3.05, 3.25), Vector3(px, 2.22, pz), glass_m, false)
				# Thin Victorian iron mullion cross-bars!
				for my in [1.45, 2.45]:
					_box(gh, Vector3(0.07, 0.04, 3.32), Vector3(px, my, pz), iron_m, false)
				_box(gh, Vector3(0.07, 3.08, 0.04), Vector3(px, 2.22, pz - 1.08), iron_m, false)
				_box(gh, Vector3(0.07, 3.08, 0.04), Vector3(px, 2.22, pz + 1.08), iron_m, false)
	# Roof glass sheets (some deliberately missing = shattered conservatory!)
	for pz in [-6.75, -3.25, 3.75]:
		_box(gh, Vector3(4.65, 0.04, 3.30), Vector3(25.3, 4.58, pz), glass_m, false, Vector3(0, 0, 22.0))
	for pz in [-6.75, 0.25]:
		_box(gh, Vector3(4.65, 0.04, 3.30), Vector3(29.5, 4.58, pz), glass_m, false, Vector3(0, 0, -22.0))
	# South & North front framing walls flanking wide open center doorway
	for pz in [-8.5, 5.5]:
		for sx in [24.6, 30.2]:
			_box(gh, Vector3(2.8, 0.65, 0.16), Vector3(sx, 0.32, pz), stone_m)
			_box(gh, Vector3(2.6, 3.05, 0.05), Vector3(sx, 2.22, pz), glass_m, false)
			for my in [1.45, 2.45]:
				_box(gh, Vector3(2.65, 0.04, 0.07), Vector3(sx, my, pz), iron_m, false)
			_box(gh, Vector3(0.04, 3.08, 0.07), Vector3(sx, 2.22, pz), iron_m, false)

	# Glistening triangular Shattered Glass Shards scattered on floor matching CastleLayout.get_glass_zones()!
	for rz in CastleLayout.get_glass_zones():
		for si in range(44):
			var gx := _rng.randf_range(rz.position.x + 0.15, rz.end.x - 0.15)
			var gz := _rng.randf_range(rz.position.y + 0.15, rz.end.y - 0.15)
			var sr := _rng.randf_range(0.06, 0.20)
			var sh_mi := _cyl(gh, sr, sr * 0.92, 0.012, Vector3(gx, 0.068, gz), shard_m, 3, false, Vector3(_rng.randf_range(-4, 4), _rng.randf_range(0, 360), _rng.randf_range(-4, 4)))
			sh_mi.scale = Vector3(_rng.randf_range(0.6, 1.5), 1.0, _rng.randf_range(0.5, 1.4))
	# Overgrown planter pedestals & twisted dead ferns inside conservatory corners
	for pc in [Vector3(24.1, 0, -7.6), Vector3(30.6, 0, 4.6), Vector3(24.1, 0, 4.6)]:
		_cyl(gh, 0.34, 0.26, 0.56, pc + Vector3(0, 0.28, 0), stone_m, 10, true)
		_sphere(gh, 0.42, 0.58, pc + Vector3(0, 0.72, 0), _solid_mat(Color(0.09, 0.20, 0.12), 0.90), 8, false)

	# Overgrown moonlit ivy pillars & glowing pale conservatory light
	_light(gh, Vector3(27.4, 4.0, -1.5), Color(0.56, 0.74, 1.0), 3.6, 15.0, false, false)
	_lantern(gh, Vector3(24.0, 2.4, 5.9), iron_m, Color(1.0, 0.68, 0.36), 2.4, 9.5)
	_lantern(gh, Vector3(24.0, 2.4, -8.9), iron_m, Color(1.0, 0.68, 0.36), 2.4, 9.5)
	_mist_patch(e, Vector3(27.4, 0.60, 1.0), Vector3(5.8, 0.35, 9.5), Color(0.52, 0.62, 0.80, 0.15), 32)


# ---------- North Back Promenade & Exterior Rose Window Buttresses ----------

func _build_north_back_promenade(root: Node3D) -> void:
	var n := Node3D.new(); n.name = "NorthPromenade"; root.add_child(n)
	var stone_m := _pbr_mat("gothic_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(3.0, 3.0), 0.78, 0.0, 1.35)
	var iron_m := _solid_mat(Color(0.08, 0.08, 0.10), 0.44, 0.85)
	# Glowing exterior rose window silhouette on back of manor (z = -11.82)
	var rtex := _load_tex("rose_window.png")
	var ext_rm := StandardMaterial3D.new()
	ext_rm.albedo_texture = rtex; ext_rm.emission_enabled = true; ext_rm.emission_texture = rtex
	ext_rm.emission_energy_multiplier = 1.15
	lancet_mats.append(ext_rm)
	_cyl(n, 2.32, 2.32, 0.12, Vector3(0.0, 4.78, -11.80), ext_rm, 32, false, Vector3(90, 0, 0))
	# Twin gothic flying buttresses framing the rear facade!
	for bx in [-4.6, 4.6, -9.6, 9.6]:
		_box(n, Vector3(0.85, 8.8, 1.35), Vector3(bx, 4.4, -12.3), stone_m, true)
		_box(n, Vector3(1.05, 0.35, 1.65), Vector3(bx, 8.8, -12.3), stone_m, false)
	for lx in [-14.8, 0.0, 14.8]:
		_lantern(n, Vector3(lx, 2.75, -12.15), iron_m, Color(1.0, 0.62, 0.30), 2.5, 10.5)
	_mist_patch(n, Vector3(0.0, 0.60, -15.5), Vector3(16.0, 0.35, 2.6), Color(0.56, 0.56, 0.78, 0.14), 28)


# ---------- 1F West Wing: Gothic Library ----------

func _build_west_wing_library(root: Node3D) -> void:
	var w := Node3D.new(); w.name = "WestLibrary"; root.add_child(w)
	var wood_m := _pbr_mat("dark_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(4.0, 2.0), 0.42, 0.04, 0.24)
	var damask_m := _pbr_mat("damask", "damask_albedo.png", "damask_normal.png", "damask_rough.png", Vector2(6.0, 2.2), 0.80, 0.0, 0.50)
	var stone_m := _pbr_mat("gothic_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(3.0, 2.0), 0.78, 0.0, 1.2)
	var gold_m := _solid_mat(Color(0.84, 0.65, 0.28), 0.30, 0.88)
	var iron_m := _solid_mat(Color(0.09, 0.09, 0.11), 0.40, 0.86)
	var lib_floor_m := _pbr_mat("lib_wood_floor", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(5.0, 6.0), 0.38, 0.05, 0.30, Color(0.76, 0.62, 0.54))

	# Floor slab (x: -19.8..-9.55, z: -11.55..+7.50) with CLEAN stair opening x: -19.55..-17.35, z: -7.8..+0.4!
	_box(w, Vector3(7.80, 0.22, 19.1), Vector3(-13.45, HALL_Y - 0.11, -2.02), lib_floor_m, false)
	_box(w, Vector3(2.45, 0.22, 7.10), Vector3(-18.58, HALL_Y - 0.11, 3.95), lib_floor_m, false) # south of stair
	_box(w, Vector3(2.45, 0.22, 3.85), Vector3(-18.58, HALL_Y - 0.11, -9.68), lib_floor_m, false) # north of stair

	# Ceiling (supports 2F West Mirror Hall floor above!)
	_box(w, Vector3(10.5, 0.28, 19.4), Vector3(-14.7, 4.30, -2.02), wood_m, false)
	# South exterior wall
	_box(w, Vector3(10.5, 4.35, 0.42), Vector3(-14.7, 2.25, 7.50), damask_m)
	# North exterior wall with doorway at x = -14.8 (-15.9..-13.7)!
	_box(w, Vector3(3.9, 4.35, 0.42), Vector3(-17.85, 2.25, -11.55), damask_m)
	_box(w, Vector3(4.15, 4.35, 0.42), Vector3(-11.62, 2.25, -11.55), damask_m)
	_box(w, Vector3(2.2, 1.35, 0.42), Vector3(-14.8, 3.72, -11.55), damask_m)
	_add_swing_double_door(w, "lib_north", Vector3(-14.8, HALL_Y, -11.55), 0.0, 1.06, 2.90, wood_m, iron_m, gold_m)

	# West exterior wall (x = -19.8) with doorway to Rose Maze at z = +2.8 (1.7..3.9)!
	_box(w, Vector3(0.42, 4.35, 13.25), Vector3(-19.8, 2.25, -4.92), damask_m)
	_box(w, Vector3(0.42, 4.35, 3.60), Vector3(-19.8, 2.25, 5.70), damask_m)
	_box(w, Vector3(0.42, 1.35, 2.2), Vector3(-19.8, 3.72, 2.8), damask_m)
	_add_swing_double_door(w, "lib_side", Vector3(-19.8, HALL_Y, 2.8), 90.0, 1.06, 2.90, wood_m, iron_m, gold_m)

	# Glowing stained-glass lancets along West exterior wall
	var lm := _make_lancet_mat(1.20)
	for wz in [-6.5, -2.0, 5.8]:
		_box(w, Vector3(0.22, 3.0, 1.55), Vector3(-19.56, 2.35, wz), lm, false)
		_light(w, Vector3(-18.2, 2.4, wz), Color(0.42, 0.56, 0.96), 1.8, 9.0, false, false)

	# Tall towering Gothic bookshelves matching CastleLayout.get_library_shelves()!
	for rect in CastleLayout.get_library_shelves():
		_build_bookshelf_block(w, Vector3(rect.position.x + rect.size.x * 0.5, HALL_Y, rect.position.y + rect.size.y * 0.5), rect.size.y, wood_m, gold_m)

	# Reading table & glowing emerald/amber banker lamps (toggleable!)
	_box(w, Vector3(1.4, 0.08, 2.6), Vector3(-14.2, HALL_Y + 0.78, -1.2), wood_m)
	for lx in [-14.75, -13.65]:
		for lz in [-2.25, -0.15]:
			_box(w, Vector3(0.10, 0.76, 0.10), Vector3(lx, HALL_Y + 0.38, lz), wood_m, false)
	var shade_m := _solid_mat(Color(0.26, 0.78, 0.42), 0.25, 0.0, Color(0.32, 0.88, 0.46), 2.4)
	_cyl(w, 0.10, 0.16, 0.18, Vector3(-14.2, HALL_Y + 1.06, -1.2), shade_m, 10, false)
	var lib_l := _light(w, Vector3(-14.2, HALL_Y + 1.35, -1.2), Color(0.76, 0.94, 0.62), 2.4, 9.5, false, false)
	_register_toggle_light("library", Vector3(-14.2, HALL_Y, -1.2), lib_l, shade_m, 2.4)

	# Warm overhead library chandelier lamps
	for lz in [-8.2, -1.2, 5.0]:
		_lantern(w, Vector3(-12.2 if lz != -1.2 else -16.8, 3.35, lz), iron_m, Color(1.0, 0.68, 0.32), 2.3, 10.0)

	# Interactive SECRET REVOLVING BOOKCASE DOOR at (-17.4, HALL_Y, -7.8) covering stair hole to Wine Cellar!
	var sec_piv := Node3D.new(); sec_piv.position = Vector3(-19.35, HALL_Y, -7.75); w.add_child(sec_piv)
	_box(sec_piv, Vector3(1.95, 2.95, 0.40), Vector3(0.98, 1.48, 0.0), wood_m, true)
	for sy in [0.6, 1.25, 1.9, 2.5]:
		for bi in range(6):
			var bc := Color(0.46, 0.09, 0.10) if bi % 2 == 0 else Color(0.18, 0.22, 0.34)
			_box(sec_piv, Vector3(0.22, 0.40, 0.44), Vector3(0.26 + float(bi) * 0.28, sy, 0.0), _solid_mat(bc, 0.8), false)
	var rune_m := _solid_mat(Color(1.0, 0.72, 0.30), 0.25, 0.8, Color(1.0, 0.56, 0.16), 2.8)
	_box(sec_piv, Vector3(0.12, 0.38, 0.48), Vector3(1.38, 1.25, 0.0), rune_m, false)
	# Swing outward (+1.68 = north into open library alcove, clear of steps!)
	door_pivots["secret"] = {"type": "single", "l": sec_piv, "r": null, "ang": 0.0, "open": false, "swing": -1.68}

	# Clean walkable stone stairs descending straight down from Library secret door -> Underground Wine Cellar!
	var steps := 18
	for si in range(steps):
		var t := float(si) / float(steps - 1)
		var sz := lerpf(CastleLayout.C_STAIR_Z_TOP, CastleLayout.C_STAIR_Z_BOT, t)
		var sy := lerpf(HALL_Y, CELLAR_Y, t)
		_box(w, Vector3(1.88, 0.24, 0.56), Vector3(-18.40, sy - 0.12, sz), stone_m, true)
	# East stairwell retaining wall ends flush AT HALL_Y (0.20) — zero stub sticking above Library floor!
	_box(w, Vector3(0.22, 4.40, 8.20), Vector3(-17.34, -2.00, -3.70), stone_m, true)
	# Hang stairwell lantern high inside open headroom chute (clear of heads!) + bottom exit glow!
	_lantern(w, Vector3(-18.35, 0.72, -2.8), iron_m, Color(1.0, 0.62, 0.28), 2.8, 10.5)
	_lantern(w, Vector3(-18.35, CELLAR_Y + 2.65, 1.55), iron_m, Color(1.0, 0.62, 0.28), 2.4, 9.5)


func _build_bookshelf_block(parent: Node3D, center: Vector3, length_z: float, wood_m: Material, gold_m: Material) -> void:
	var shelf_wood_m := _pbr_mat("shelf_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.0, 2.0), 0.56, 0.04, 0.20, Color(0.76, 0.56, 0.44))
	_box(parent, Vector3(0.68, 3.45, length_z), center + Vector3(0, 1.72, 0), shelf_wood_m, true)
	_box(parent, Vector3(0.82, 0.14, length_z + 0.12), center + Vector3(0, 3.48, 0), shelf_wood_m, false)
	var rows := [0.65, 1.32, 2.00, 2.68]
	var cols := [Color(0.48, 0.09, 0.11), Color(0.16, 0.21, 0.36), Color(0.36, 0.24, 0.13), Color(0.24, 0.11, 0.22), Color(0.16, 0.28, 0.20)]
	var count := maxi(6, int(length_z / 0.24))
	for ry in rows:
		_box(parent, Vector3(0.78, 0.05, length_z), center + Vector3(0, ry - 0.02, 0), shelf_wood_m, false)
		for ki in range(count):
			var bz := -length_z * 0.44 + (float(ki) / maxf(1.0, float(count - 1))) * (length_z * 0.88)
			var bh := _rng.randf_range(0.30, 0.44)
			var bc: Color = cols[(ki + int(ry * 10.0)) % cols.size()]
			_box(parent, Vector3(0.75, bh, 0.16), center + Vector3(0, ry + bh * 0.5, bz), _solid_mat(bc, 0.76), false)
	_box(parent, Vector3(0.83, 0.04, length_z - 0.06), center + Vector3(0, 1.28, 0), gold_m, false)


# ---------- 1F East Wing: Crimson Gallery, Little Chapel & East Switchback Stair ----------

func _build_east_wing_gallery_and_chapel(root: Node3D) -> void:
	var e := Node3D.new(); e.name = "EastGallery"; root.add_child(e)
	var marble_m := _pbr_mat("marble_check", "marble_check_albedo.png", "marble_check_normal.png", "marble_check_rough.png", Vector2(5.0, 6.0), 0.28, 0.08, 0.85)
	var carpet_m := _pbr_mat("velvet_carpet", "velvet_carpet_albedo.png", "velvet_carpet_normal.png", "", Vector2(1.0, 4.0), 0.92, 0.0, 0.65)
	var damask_m := _pbr_mat("damask", "damask_albedo.png", "damask_normal.png", "damask_rough.png", Vector2(6.0, 2.2), 0.80, 0.0, 0.50)
	var wood_m := _pbr_mat("dark_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(3.0, 1.2), 0.42, 0.04, 0.24)
	var stone_m := _pbr_mat("gothic_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(3.0, 2.0), 0.78, 0.0, 1.25)
	var gold_m := _solid_mat(Color(0.84, 0.65, 0.28), 0.28, 0.90)
	var iron_m := _solid_mat(Color(0.09, 0.09, 0.11), 0.40, 0.86)
	var velvet_m := _solid_mat(Color(0.38, 0.04, 0.07), 0.88, 0.03)

	# Floor & runner
	_box(e, Vector3(10.8, 0.22, 19.1), Vector3(14.9, HALL_Y - 0.11, -2.02), marble_m, false)
	_box(e, Vector3(2.8, 0.016, 16.5), Vector3(13.0, HALL_Y + 0.008, -2.0), carpet_m, false)
	# Ceiling with opening ONLY for East Switchback Stair upper flight (x: 15.93..20.0, z: -3.69..5.4)!
	_box(e, Vector3(6.28, 0.28, 19.4), Vector3(12.64, 4.30, -2.02), wood_m, false)
	_box(e, Vector3(4.5, 0.28, 8.2), Vector3(18.1, 4.30, -7.65), wood_m, false) # north of stairwell
	_box(e, Vector3(4.5, 0.28, 2.4), Vector3(18.1, 4.30, 6.6), wood_m, false)   # south landing edge
	# Enclose East Switchback Stairwell cleanly up to 2F ceiling height (y = 8.95) — zero sky gap, zero overlap with B_STAIR!
	_box(e, Vector3(0.42, 4.85, 11.4), Vector3(20.20, 6.55, 1.8), damask_m) # East upper exterior stairwell wall (x: 19.99..20.41)
	_box(e, Vector3(4.80, 4.85, 0.42), Vector3(17.95, 6.55, -3.9), damask_m) # North stairwell end wall
	_box(e, Vector3(0.42, 4.85, 8.8), Vector3(15.72, 6.55, 0.4), damask_m) # West inner stairwell divider wall (x: 15.51..15.93)
	_box(e, Vector3(4.90, 0.28, 11.6), Vector3(17.96, 8.85, 1.8), wood_m, false) # Stairwell roof slab flush to x=20.41!
	_lantern(e, Vector3(17.9, 6.2, 1.2), iron_m, Color(1.0, 0.66, 0.30), 2.8, 11.0)
	_lantern(e, Vector3(15.32, 3.05, 4.4), iron_m, Color(1.0, 0.68, 0.32), 2.6, 10.5)

	# South exterior wall
	_box(e, Vector3(10.8, 4.35, 0.42), Vector3(14.9, 2.25, 7.50), damask_m)
	# North wall with doorway at x = +14.8 (13.7..15.9)
	_box(e, Vector3(4.15, 4.35, 0.42), Vector3(11.62, 2.25, -11.55), damask_m)
	_box(e, Vector3(4.45, 4.35, 0.42), Vector3(18.08, 2.25, -11.55), damask_m)
	_box(e, Vector3(2.2, 1.35, 0.42), Vector3(14.8, 3.72, -11.55), damask_m)
	_add_swing_double_door(e, "gal_north", Vector3(14.8, HALL_Y, -11.55), 0.0, 1.06, 2.90, wood_m, iron_m, gold_m)

	# East exterior wall (x = 20.2) with side door to Graveyard at z = -7.6 (-8.7..-6.5)!
	_box(e, Vector3(0.42, 4.35, 3.0), Vector3(20.2, 2.25, -10.1), damask_m)
	_box(e, Vector3(0.42, 4.35, 14.1), Vector3(20.2, 2.25, 0.55), damask_m)
	_box(e, Vector3(0.42, 1.35, 2.2), Vector3(20.2, 3.72, -7.6), damask_m)
	_add_swing_double_door(e, "gal_side", Vector3(20.2, HALL_Y, -7.6), 90.0, 1.06, 2.90, wood_m, iron_m, gold_m)

	# Fluted colonnade stone pillars down the gallery bay
	for pz in [-6.8, -2.6, 1.6, 5.4]:
		_box(e, Vector3(0.56, 4.10, 0.56), Vector3(14.95, HALL_Y + 2.05, pz), stone_m, true)
		_box(e, Vector3(0.72, 0.18, 0.72), Vector3(14.95, HALL_Y + 4.02, pz), stone_m, false)

	# Little Chapel Altar at north-east bay (12.8, HALL_Y, -9.8)
	_box(e, Vector3(2.4, 0.92, 0.85), Vector3(12.8, HALL_Y + 0.46, -10.0), stone_m, true)
	_box(e, Vector3(2.5, 0.06, 0.95), Vector3(12.8, HALL_Y + 0.95, -10.0), velvet_m, false)
	_box(e, Vector3(0.10, 1.15, 0.10), Vector3(12.8, HALL_Y + 1.56, -10.2), gold_m, false)
	_box(e, Vector3(0.64, 0.10, 0.10), Vector3(12.8, HALL_Y + 1.72, -10.2), gold_m, false)
	_candle(e, Vector3(12.0, HALL_Y + 0.98, -10.0), 0.24, gold_m)
	_candle(e, Vector3(13.6, HALL_Y + 0.98, -10.0), 0.24, gold_m)
	var chap_l := _light(e, Vector3(12.8, HALL_Y + 1.65, -9.2), Color(1.0, 0.42, 0.30), 2.8, 10.5, true, false)
	_register_toggle_light("chapel", Vector3(12.8, HALL_Y, -9.4), chap_l, null, 2.8)

	# Special Oil Portraits (subtle eye/pupil tracking shift on lightning!)
	var paint_files := ["painting_blood_rose.png", "painting_moon_castle.png", "painting_blood_rose.png"]
	var paint_zs := [-6.2, -1.6, 2.4]
	for pi in range(paint_zs.size()):
		var pm := _pbr_mat("gp_" + paint_files[pi], paint_files[pi], "", "", Vector2.ONE, 0.36, 0.05)
		var pz: float = paint_zs[pi]
		_box(e, Vector3(0.10, 2.15, 1.65), Vector3(9.86, 2.38, pz), gold_m, false)
		_box(e, Vector3(0.12, 1.92, 1.44), Vector3(9.88, 2.38, pz), pm, false)
		# Subtle crimson pinpoint glint eyes (invisible unless lightning strikes!)
		var em := _solid_mat(Color(1.0, 0.20, 0.24, 0.0), 0.2, 0.0, Color(1.0, 0.14, 0.20), 0.0, 0.0)
		var el := _sphere(e, 0.025, 0.05, Vector3(9.96, 2.66, pz - 0.14), em, 6, false)
		var er := _sphere(e, 0.025, 0.05, Vector3(9.96, 2.66, pz + 0.14), em, 6, false)
		portrait_pupils.append({"l": el, "r": er, "mat": em, "base_z": pz})
	_lantern(e, Vector3(13.2, 3.25, -4.2), iron_m, Color(1.0, 0.56, 0.30), 2.5, 10.5)
	_lantern(e, Vector3(13.2, 3.25, 3.8), iron_m, Color(1.0, 0.62, 0.32), 2.4, 10.0)

	# SECOND VERTICAL STAIRCASE: East Wing Stone Switchback Staircase (1F <-> 2F!)
	var n_st := 12
	for si in range(n_st):
		var t := float(si) / float(n_st - 1)
		var sz := lerpf(CastleLayout.E_STAIR_Z_BOT, CastleLayout.E_STAIR_Z_TOP, t)
		var sy_lo := lerpf(HALL_Y, CastleLayout.E_STAIR_MID_Y, t)
		_box(e, Vector3(1.68, 0.22, 0.64), Vector3(16.90, sy_lo - 0.11, sz), stone_m, true)
		_box(e, Vector3(1.10, 0.016, 0.44), Vector3(16.90, sy_lo + 0.008, sz), carpet_m, false)
		var sy_hi := lerpf(BED_Y, CastleLayout.E_STAIR_MID_Y, t)
		_box(e, Vector3(1.68, 0.22, 0.64), Vector3(19.00, sy_hi - 0.11, sz), stone_m, true)
		_box(e, Vector3(1.10, 0.016, 0.44), Vector3(19.00, sy_hi + 0.008, sz), carpet_m, false)
		# Sleek central vertical balusters flanking flights (no floating solid barrier!)
		_box(e, Vector3(0.06, 0.92, 0.06), Vector3(17.95, sy_hi + 0.46, sz), iron_m, false)
		if si % 2 == 0:
			_box(e, Vector3(0.06, 0.88, 0.06), Vector3(17.95, sy_lo + 0.44, sz), iron_m, false)
	# Mid landing slab + grounded stone support columns + sloped central iron handrail
	_box(e, Vector3(3.96, 0.26, 2.30), Vector3(17.96, CastleLayout.E_STAIR_MID_Y - 0.13, -2.50), stone_m, true)
	for cx in [16.10, 19.82]:
		_box(e, Vector3(0.32, CastleLayout.E_STAIR_MID_Y - HALL_Y, 0.32), Vector3(cx, (CastleLayout.E_STAIR_MID_Y + HALL_Y) * 0.5, -3.45), stone_m, true)
	var span_e := CastleLayout.E_STAIR_Z_BOT - CastleLayout.E_STAIR_Z_TOP
	var rise_e := BED_Y - CastleLayout.E_STAIR_MID_Y
	var len_e := sqrt(span_e * span_e + rise_e * rise_e)
	_box(e, Vector3(0.08, 0.06, len_e), Vector3(17.95, (BED_Y + CastleLayout.E_STAIR_MID_Y) * 0.5 + 0.92, (CastleLayout.E_STAIR_Z_BOT + CastleLayout.E_STAIR_Z_TOP) * 0.5), iron_m, false, Vector3(-rad_to_deg(atan2(rise_e, span_e)), 0, 0))
	_box(e, Vector3(0.08, 0.06, len_e), Vector3(17.95, (HALL_Y + CastleLayout.E_STAIR_MID_Y) * 0.5 + 0.88, (CastleLayout.E_STAIR_Z_BOT + CastleLayout.E_STAIR_Z_TOP) * 0.5), iron_m, false, Vector3(rad_to_deg(atan2(rise_e, span_e)), 0, 0))
	_lantern(e, Vector3(17.95, CastleLayout.E_STAIR_MID_Y + 2.05, -2.8), iron_m, Color(1.0, 0.66, 0.30), 2.8, 10.5)


# ---------- Underground Vaulted Wine Cellar & Sarcophagus Crypt ----------

func _build_underground_cellar_and_crypt(root: Node3D) -> void:
	var u := Node3D.new(); u.name = "UndergroundCellar"; root.add_child(u)
	var stone_m := _pbr_mat("cellar_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(8.0, 4.0), 0.80, 0.0, 1.5, Color(0.56, 0.52, 0.58))
	var oak_m := _pbr_mat("barrel_oak", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(2.0, 1.5), 0.62, 0.04, 0.38, Color(0.76, 0.52, 0.36))
	var iron_m := _solid_mat(Color(0.11, 0.10, 0.12), 0.45, 0.84)
	var sarc_m := _solid_mat(Color(0.32, 0.30, 0.34), 0.84, 0.04)

	# Floor & ceiling vault (x: -19.5..+12.0, z: -9.8..+3.2)
	# Ceiling leaves West secret stair chute (x: -19.55..-17.35) AND Crypt shaft hole (x: 6.85..8.05, z: -3.55..-2.35) CLEAR!
	_box(u, Vector3(31.8, 0.32, 13.4), Vector3(-3.75, CELLAR_Y - 0.16, -3.3), stone_m, false)
	_box(u, Vector3(24.125, 0.36, 13.4), Vector3(-5.2125, -0.35, -3.3), stone_m, false) # West of crypt hole
	_box(u, Vector3(4.025, 0.36, 13.4), Vector3(10.0625, -0.35, -3.3), stone_m, false) # East of crypt hole
	_box(u, Vector3(1.20, 0.36, 6.45), Vector3(7.45, -0.35, -6.775), stone_m, false)    # North of crypt hole
	_box(u, Vector3(1.20, 0.36, 5.75), Vector3(7.45, -0.35, 0.525), stone_m, false)     # South of crypt hole
	# Perimeter subterranean walls (West wall leaves OPEN archway z: -9.85..-7.85 into Well Brick Tunnel!)
	_box(u, Vector3(31.8, 4.1, 0.45), Vector3(-3.75, CELLAR_Y + 2.0, -9.8), stone_m)
	_box(u, Vector3(31.8, 4.1, 0.45), Vector3(-3.75, CELLAR_Y + 2.0, 3.2), stone_m)
	_box(u, Vector3(0.45, 4.1, 11.25), Vector3(-19.55, CELLAR_Y + 2.0, -2.22), stone_m) # z: -7.85..+3.40
	_box(u, Vector3(0.45, 4.1, 13.4), Vector3(12.0, CELLAR_Y + 2.0, -3.3), stone_m)

	# --- SUBTERRANEAN BRICK WELL TUNNEL (connects NW wine cellar x=-19.55 directly under Rose Maze Well x=-26.6!) ---
	_box(u, Vector3(9.0, 0.32, 3.2), Vector3(-23.8, CELLAR_Y - 0.16, -9.20), stone_m, false) # floor
	_box(u, Vector3(9.0, 0.34, 0.35), Vector3(-23.8, -1.00, -10.58), stone_m, false)         # north ceiling trim
	# Tunnel ceiling split cleanly around Well shaft hole (x: -27.38..-25.82, z: -9.98..-8.42)!
	_box(u, Vector3(0.87, 0.32, 2.80), Vector3(-27.815, -1.00, -9.20), stone_m, false)       # west of hole
	_box(u, Vector3(6.42, 0.32, 2.80), Vector3(-22.61, -1.00, -9.20), stone_m, false)        # east of hole
	_box(u, Vector3(1.56, 0.32, 0.62), Vector3(-26.60, -1.00, -10.29), stone_m, false)       # north of hole
	_box(u, Vector3(1.56, 0.32, 0.62), Vector3(-26.60, -1.00, -8.11), stone_m, false)        # south of hole
	# Tunnel perimeter brick walls
	_box(u, Vector3(9.0, 3.40, 0.35), Vector3(-23.8, CELLAR_Y + 1.70, -10.58), stone_m, true)
	_box(u, Vector3(8.7, 3.40, 0.32), Vector3(-23.9, CELLAR_Y + 1.70, -7.84), stone_m, true)
	_box(u, Vector3(0.42, 3.40, 3.10), Vector3(-28.04, CELLAR_Y + 1.70, -9.20), stone_m, true)
	# Vaulted arch ribs along well tunnel
	for tx in [-20.0, -22.2, -24.4]:
		_box(u, Vector3(0.28, 0.32, 2.75), Vector3(tx, -1.28, -9.20), stone_m, false)
	# Mount tunnel lantern high on NORTH wall (clear sightline down tunnel!) & soften/skip boxy mist patch
	_lantern(u, Vector3(-22.4, CELLAR_Y + 2.55, -10.18), iron_m, Color(0.92, 0.80, 0.56), 2.8, 10.5)
	_light(u, Vector3(-26.6, CELLAR_Y + 2.80, -9.00), Color(0.60, 0.80, 1.0), 3.8, 12.0, false, false)

	# Partition wall separating Wine Cellar (west) & Sarcophagus Crypt (east), arch gap z: -4.2..-1.0!
	_box(u, Vector3(0.55, 4.0, 5.6), Vector3(-2.0, CELLAR_Y + 2.0, -7.0), stone_m)
	_box(u, Vector3(0.55, 4.0, 4.2), Vector3(-2.0, CELLAR_Y + 2.0, 1.1), stone_m)
	_box(u, Vector3(0.58, 1.1, 3.2), Vector3(-2.0, CELLAR_Y + 3.45, -2.6), stone_m)

	# Overhead gothic vault ribs
	for rx in range(-15, 11, 5):
		_box(u, Vector3(0.46, 0.55, 13.0), Vector3(float(rx), -0.68, -3.3), stone_m, false)

	# Hanging rusted iron chains in the Crypt!
	for cx in [0.5, 4.2, 8.2, -6.5, -12.0]:
		for cz in [-6.8, 0.8]:
			_cyl(u, 0.022, 0.022, 2.35, Vector3(cx, -1.75, cz), iron_m, 6, false)
			_cyl(u, 0.09, 0.09, 0.04, Vector3(cx, -2.95, cz), iron_m, 8, false, Vector3(90, 0, 0))

	# Giant Oak Wine Barrel Racks matching CastleLayout.get_cellar_barrel_racks()!
	for rk in CastleLayout.get_cellar_barrel_racks():
		var cx := rk.position.x + rk.size.x * 0.5
		var cz := rk.position.y + rk.size.y * 0.5
		_box(u, Vector3(rk.size.x, 0.24, rk.size.y), Vector3(cx, CELLAR_Y + 0.12, cz), oak_m, true)
		var bcount := 2 if rk.size.y > 2.2 else 1
		for bi in range(bcount):
			var bz := rk.position.y + (float(bi) + 0.5) * (rk.size.y / float(bcount))
			_cyl(u, 0.64, 0.64, 1.56, Vector3(cx, CELLAR_Y + 0.90, bz), oak_m, 14, true, Vector3(0, 0, 90))
			for hx in [-0.52, 0.0, 0.52]:
				_cyl(u, 0.66, 0.66, 0.08, Vector3(cx + hx, CELLAR_Y + 0.90, bz), iron_m, 14, false, Vector3(0, 0, 90))

	# --- PHYSICAL CLIMBABLE CRYPT IRON LADDER SHAFT at (7.45, -2.95) (HALL_Y <-> CELLAR_Y!) ---
	var cp := Vector3(7.45, 0.0, -2.95)
	# Vertical brick shaft collar lining between cellar ceiling (-0.53) and 1F floor (+0.20)
	_box(u, Vector3(1.36, 0.78, 0.14), cp + Vector3(0.0, -0.18, -0.66), stone_m, false)
	_box(u, Vector3(1.36, 0.78, 0.14), cp + Vector3(0.0, -0.18, 0.66), stone_m, false)
	_box(u, Vector3(0.14, 0.78, 1.36), cp + Vector3(0.66, -0.18, 0.0), stone_m, false)
	_box(u, Vector3(0.14, 0.78, 1.36), cp + Vector3(-0.66, -0.18, 0.0), stone_m, false)
	# Continuous physical wrought-iron ladder bolted against EAST inner shaft wall (x = 7.97)
	var clad_x := cp.x + 0.52
	var clad_h := 1.24 - CELLAR_Y
	for lz in [-0.28, 0.28]:
		_box(u, Vector3(0.07, clad_h, 0.07), Vector3(clad_x, CELLAR_Y + clad_h * 0.5, cp.z + lz), iron_m, true)
	var c_rungs := int(floorf((clad_h - 0.30) / 0.34))
	for ri in range(c_rungs):
		_box(u, Vector3(0.048, 0.048, 0.56), Vector3(clad_x - 0.02, CELLAR_Y + 0.34 + float(ri) * 0.34, cp.z), iron_m, false)
	# 1F safety railing around N/S/E sides (leaving WEST entry completely wide open!) + open hinged iron grate leaf!
	_box(u, Vector3(1.32, 0.07, 0.07), Vector3(cp.x, HALL_Y + 0.96, cp.z - 0.64), iron_m, false)
	_box(u, Vector3(1.32, 0.07, 0.07), Vector3(cp.x, HALL_Y + 0.96, cp.z + 0.64), iron_m, false)
	_box(u, Vector3(0.07, 0.07, 1.32), Vector3(cp.x + 0.64, HALL_Y + 0.96, cp.z), iron_m, false)
	for rx in [cp.x - 0.60, cp.x, cp.x + 0.64]:
		for rz in [cp.z - 0.64, cp.z + 0.64]:
			_box(u, Vector3(0.07, 0.98, 0.07), Vector3(rx, HALL_Y + 0.49, rz), iron_m, false)
	# Hinged iron grate folded cleanly upright outside EAST rail (zero blocking inside ladder opening!)
	var grate_open := Node3D.new(); grate_open.position = Vector3(cp.x + 0.72, HALL_Y + 0.06, cp.z); grate_open.rotation_degrees = Vector3(0.0, 0.0, -94.0); u.add_child(grate_open)
	_box(grate_open, Vector3(1.12, 0.06, 1.12), Vector3(-0.56, 0.0, 0.0), iron_m, false)
	for gi in range(-2, 3):
		_box(grate_open, Vector3(1.04, 0.08, 0.045), Vector3(-0.56, 0.01, float(gi) * 0.22), sarc_m, false)
	_light(u, cp + Vector3(-0.95, CELLAR_Y + 2.55, 0.55), Color(1.0, 0.62, 0.30), 3.2, 11.0, false, false)

	# Subterranean moody warm amber torches & crimson crypt braziers
	_lantern(u, Vector3(-13.5, CELLAR_Y + 2.35, -2.6), iron_m, Color(1.0, 0.56, 0.24), 2.8, 11.5)
	_lantern(u, Vector3(-6.2, CELLAR_Y + 2.35, -2.6), iron_m, Color(1.0, 0.58, 0.26), 2.8, 11.5)
	_lantern(u, Vector3(3.8, CELLAR_Y + 2.45, -2.6), iron_m, Color(1.0, 0.32, 0.28), 3.1, 13.0)
	_lantern(u, Vector3(9.4, CELLAR_Y + 2.35, -2.6), iron_m, Color(1.0, 0.50, 0.24), 2.6, 10.5)
	_mist_patch(u, Vector3(3.8, CELLAR_Y + 0.50, -2.6), Vector3(5.8, 0.28, 4.5), Color(0.46, 0.36, 0.52, 0.09), 20)
	_mist_patch(u, Vector3(-10.0, CELLAR_Y + 0.50, -2.6), Vector3(6.2, 0.28, 4.5), Color(0.38, 0.42, 0.56, 0.08), 16)
	_lantern(u, Vector3(-10.8, CELLAR_Y + 2.15, -5.8), iron_m, Color(1.0, 0.62, 0.28), 2.4, 9.5)


# ---------- 2F West Mirror Hall, East Stargazing Study & Wrap-Around Veranda ----------

func _build_second_floor_wings_and_veranda(root: Node3D) -> void:
	var f2 := Node3D.new(); f2.name = "SecondFloorWings"; root.add_child(f2)
	var wood_m := _pbr_mat("dark_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png", Vector2(4.0, 2.0), 0.42, 0.04, 0.24)
	var damask_m := _pbr_mat("damask", "damask_albedo.png", "damask_normal.png", "damask_rough.png", Vector2(5.0, 2.0), 0.80, 0.0, 0.48)
	var stone_m := _pbr_mat("gothic_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(3.0, 2.0), 0.78, 0.0, 1.2)
	var wet_stone_m := _pbr_mat("wet_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(6.0, 3.0), 0.22, 0.08, 1.3, Color(0.72, 0.76, 0.88))
	var gold_m := _solid_mat(Color(0.86, 0.68, 0.30), 0.26, 0.92)
	var iron_m := _solid_mat(Color(0.09, 0.09, 0.11), 0.40, 0.86)
	var mirror_m := _solid_mat(Color(0.76, 0.80, 0.88), 0.05, 0.98)

	# --- 2F WEST: MIRROR HALL & DRESSING ROOM (x: -18.55..-7.05, z: 4.6..14.6) ---
	_box(f2, Vector3(11.6, 0.22, 10.2), Vector3(-12.8, BED_Y - 0.11, 9.6), wood_m, true)
	_box(f2, Vector3(11.6, 0.28, 10.2), Vector3(-12.8, 8.85, 9.6), wood_m, false)
	_box(f2, Vector3(0.42, 4.5, 10.2), Vector3(-18.55, BED_Y + 2.25, 9.6), damask_m)
	# South exterior wall with French balcony door at x = -12.8!
	_box(f2, Vector3(4.5, 4.5, 0.42), Vector3(-16.3, BED_Y + 2.25, 14.62), damask_m)
	_box(f2, Vector3(4.6, 4.5, 0.42), Vector3(-9.35, BED_Y + 2.25, 14.62), damask_m)
	_box(f2, Vector3(2.4, 1.35, 0.42), Vector3(-12.8, BED_Y + 3.82, 14.62), damask_m)
	_add_swing_double_door(f2, "mir_balc", Vector3(-12.8, BED_Y, 14.60), 0.0, 1.08, 2.95, wood_m, iron_m, gold_m, true)
	# Enclose North wall of 2F West Mirror Hall (x: -18.55..-9.55, z: 4.55) with glowing lancet stained glass!
	_box(f2, Vector3(9.1, 4.5, 0.42), Vector3(-14.05, BED_Y + 2.25, 4.55), damask_m)
	_box(f2, Vector3(9.0, 1.25, 0.12), Vector3(-14.05, BED_Y + 0.62, 4.78), wood_m, false)
	var mir_lm := _make_lancet_mat(1.10)
	for mx in [-16.0, -11.8]:
		_box(f2, Vector3(1.55, 2.75, 0.14), Vector3(mx, BED_Y + 2.35, 4.74), mir_lm, false)
	# Overlook railing along z = 4.62 (only between x: -9.55..-7.05 inner overlook gap!)
	_box(f2, Vector3(2.5, 0.12, 0.16), Vector3(-8.3, BED_Y + 1.02, 4.62), gold_m, false)
	for rx in range(-9, -7):
		_box(f2, Vector3(0.08, 0.96, 0.08), Vector3(float(rx), BED_Y + 0.52, 4.62), iron_m, false)

	# 3 Towering Ornate Gilded Standing Mirrors catching reflections (west mirror clear of ward_mirror_3 exit!)
	var mirrors := [
		{"pos": Vector3(-9.8, BED_Y, 9.8), "yaw": -28.0},
		{"pos": Vector3(-12.8, BED_Y, 7.65), "yaw": 0.0},
		{"pos": Vector3(-15.4, BED_Y, 8.25), "yaw": 28.0},
	]
	for mc in mirrors:
		var mn := Node3D.new(); mn.position = mc["pos"]; mn.rotation_degrees = Vector3(0, float(mc["yaw"]), 0); f2.add_child(mn)
		_box(mn, Vector3(1.65, 2.55, 0.14), Vector3(0, 1.32, 0), gold_m, true)
		_box(mn, Vector3(1.38, 2.28, 0.08), Vector3(0, 1.32, 0.05), mirror_m, false)
		_box(mn, Vector3(1.75, 0.16, 0.52), Vector3(0, 0.08, 0.0), wood_m, false)
	var mir_l := _light(f2, Vector3(-12.8, BED_Y + 2.8, 10.6), Color(1.0, 0.72, 0.44), 2.8, 12.0, true, false)
	_register_toggle_light("mirror_hall", Vector3(-12.8, BED_Y, 10.6), mir_l, null, 2.8)

	# --- 2F EAST: STARGAZING STUDY (x: 7.05..20.20, z: 4.6..14.6; East wall flush with stairwell at x=20.20!) ---
	_box(f2, Vector3(13.15, 0.22, 9.20), Vector3(13.62, BED_Y - 0.11, 10.10), wood_m, true) # z: 5.50..14.70
	_box(f2, Vector3(10.95, 0.22, 1.00), Vector3(12.52, BED_Y - 0.11, 5.00), wood_m, true) # x: 7.05..18.0, z: 4.50..5.50
	_box(f2, Vector3(13.15, 0.28, 10.2), Vector3(13.62, 8.85, 9.6), wood_m, false)
	_box(f2, Vector3(0.42, 4.5, 7.2), Vector3(20.20, BED_Y + 2.25, 11.10), damask_m) # z: 7.50..14.70 (joins EastGallery wall!)
	# South wall with panoramic Blood-Moon arched window + French door at x = +12.8!
	_box(f2, Vector3(4.6, 4.5, 0.42), Vector3(9.35, BED_Y + 2.25, 14.62), damask_m)
	_box(f2, Vector3(6.4, 4.5, 0.42), Vector3(17.20, BED_Y + 2.25, 14.62), damask_m)
	_box(f2, Vector3(2.4, 1.35, 0.42), Vector3(12.8, BED_Y + 3.82, 14.62), damask_m)
	_add_swing_double_door(f2, "stu_balc", Vector3(12.8, BED_Y, 14.60), 0.0, 1.08, 2.95, wood_m, iron_m, gold_m, true)
	var moon_win_m := _solid_mat(Color(0.84, 0.26, 0.28, 0.34), 0.10, 0.10, Color(0.92, 0.24, 0.26), 0.72, 0.34)
	_box(f2, Vector3(2.45, 3.0, 0.12), Vector3(16.6, BED_Y + 2.15, 14.48), moon_win_m, false)
	lancet_mats.append(moon_win_m)

	# Enclose North wall of 2F East Stargazing Study (x: 9.55..15.85, z: 4.55) with crimson night window!
	_box(f2, Vector3(6.4, 4.5, 0.42), Vector3(12.75, BED_Y + 2.25, 4.55), damask_m)
	_box(f2, Vector3(6.3, 1.25, 0.12), Vector3(12.75, BED_Y + 0.62, 4.78), wood_m, false)
	_box(f2, Vector3(1.85, 2.75, 0.14), Vector3(12.75, BED_Y + 2.35, 4.74), moon_win_m, false)
	# Overlook railing along z = 4.62 (x: 7.05..9.55 inner edge!)
	_box(f2, Vector3(2.5, 0.12, 0.16), Vector3(8.3, BED_Y + 1.02, 4.62), gold_m, false)
	for rx in range(8, 10):
		_box(f2, Vector3(0.08, 0.96, 0.08), Vector3(float(rx), BED_Y + 0.52, 4.62), iron_m, false)

	# Giant Brass Refractor Telescope aimed up toward the Blood Moon!
	var tel := Node3D.new(); tel.position = Vector3(16.8, BED_Y, 12.2); f2.add_child(tel)
	for li in range(3):
		var a := float(li) * TAU / 3.0
		_cyl(tel, 0.032, 0.042, 1.38, Vector3(cos(a) * 0.32, 0.65, sin(a) * 0.32), wood_m, 8, true, Vector3(-sin(a) * 18.0, 0, cos(a) * 18.0))
	_cyl(tel, 0.06, 0.11, 1.95, Vector3(0.0, 1.50, 0.35), gold_m, 16, true, Vector3(-58.0, -28.0, 0.0))
	_light(f2, Vector3(16.8, BED_Y + 2.4, 13.0), Color(0.95, 0.36, 0.34), 2.4, 10.5, false, false)

	# Study writing desk + Antique Brass Armillary Globe
	_box(f2, Vector3(1.85, 0.09, 1.02), Vector3(12.5, BED_Y + 0.78, 9.1), wood_m, true)
	for lx in [11.7, 13.3]:
		for lz in [8.7, 9.5]:
			_box(f2, Vector3(0.10, 0.76, 0.10), Vector3(lx, BED_Y + 0.38, lz), wood_m, false)
	_cyl(f2, 0.10, 0.16, 0.12, Vector3(12.9, BED_Y + 0.88, 9.1), gold_m, 12, false)
	_sphere(f2, 0.24, 0.48, Vector3(12.9, BED_Y + 1.18, 9.1), _solid_mat(Color(0.24, 0.34, 0.48), 0.38, 0.28), 16, false)
	var stu_l := _light(f2, Vector3(12.2, BED_Y + 1.38, 9.1), Color(1.0, 0.70, 0.36), 2.5, 10.5, true, false)
	_register_toggle_light("study", Vector3(12.2, BED_Y, 9.1), stu_l, null, 2.5)

	# --- 2F WRAP-AROUND OUTER VERANDA (connects West Mirror Hall <-> Front Balcony <-> East Study -> Belfry Stair!) ---
	_box(f2, Vector3(16.4, 0.24, 2.85), Vector3(-12.4, BED_Y - 0.12, 16.05), wet_stone_m, true)
	_box(f2, Vector3(18.25, 0.24, 2.85), Vector3(13.33, BED_Y - 0.12, 16.05), wet_stone_m, true)
	_box(f2, Vector3(16.4, 0.92, 0.22), Vector3(-12.4, BED_Y + 0.46, 17.38), stone_m)
	_box(f2, Vector3(18.25, 0.92, 0.22), Vector3(13.33, BED_Y + 0.46, 17.38), stone_m)
	# Side gallery catwalks overlooking Rose Maze & Graveyard
	_box(f2, Vector3(2.9, 0.24, 18.8), Vector3(-20.1, BED_Y - 0.12, 8.0), wet_stone_m, true)
	_box(f2, Vector3(0.22, 0.92, 18.8), Vector3(-21.45, BED_Y + 0.46, 8.0), stone_m)
	# East veranda terrace ends cleanly at B_STAIR bottom (z=10.2) — ZERO parapet slicing through stair steps!
	_box(f2, Vector3(2.45, 0.24, 7.45), Vector3(21.23, BED_Y - 0.12, 13.72), wet_stone_m, true)
	_box(f2, Vector3(0.22, 0.92, 7.45), Vector3(22.36, BED_Y + 0.46, 13.72), stone_m)
	for lx in [-16.0, -8.5, 8.5, 16.0]:
		_lantern(f2, Vector3(lx, BED_Y + 1.25, 17.28), iron_m, Color(1.0, 0.68, 0.34), 2.1, 8.5)
	_rain_box(f2, Vector3(-12.8, BED_Y + 5.8, 16.9), Vector3(5.6, 0.4, 1.8), 220)
	_rain_box(f2, Vector3(12.8, BED_Y + 5.8, 16.9), Vector3(5.6, 0.4, 1.8), 220)

	# Exterior East Stone Staircase climbing cleanly OUTSIDE x=20.20 manor wall (x: 20.45..22.25, y: 4.45 -> 9.05)!
	var bst := 18
	for si in range(bst):
		var t := float(si) / float(bst - 1)
		var sz := lerpf(CastleLayout.B_STAIR_Z_BOT, CastleLayout.B_STAIR_Z_TOP, t)
		var sy := lerpf(BED_Y, BELL_Y, t)
		_box(f2, Vector3(1.80, 0.24, 0.60), Vector3(21.35, sy - 0.12, sz), stone_m, true)
		_box(f2, Vector3(0.08, 0.96, 0.08), Vector3(22.18, sy + 0.48, sz), iron_m, false)
	# Sloped outer wrought-iron handrail + grounded stone support columns under stair & landing bridge!
	var b_span := CastleLayout.B_STAIR_Z_BOT - CastleLayout.B_STAIR_Z_TOP
	var b_rise := BELL_Y - BED_Y
	var b_len := sqrt(b_span * b_span + b_rise * b_rise)
	_box(f2, Vector3(0.08, 0.07, b_len), Vector3(22.18, (BED_Y + BELL_Y) * 0.5 + 0.96, (CastleLayout.B_STAIR_Z_BOT + CastleLayout.B_STAIR_Z_TOP) * 0.5), iron_m, false, Vector3(rad_to_deg(atan2(b_rise, b_span)), 0, 0))
	_box(f2, Vector3(0.38, BED_Y, 0.38), Vector3(22.15, BED_Y * 0.5, 10.2), stone_m, true)
	_box(f2, Vector3(0.38, (BED_Y + BELL_Y) * 0.5, 0.38), Vector3(22.15, (BED_Y + BELL_Y) * 0.25, 5.2), stone_m, true)
	_box(f2, Vector3(0.38, BELL_Y, 0.38), Vector3(22.15, BELL_Y * 0.5, -0.95), stone_m, true)
	# Bell Tower Arrival Bridge Landing slab connecting B_STAIR top (20.45..22.25) flush into Bell Tower (20.15)!
	_box(f2, Vector3(2.20, 0.34, 2.40), Vector3(21.25, BELL_Y - 0.17, 0.10), stone_m, true)
	_box(f2, Vector3(2.20, 1.00, 0.24), Vector3(21.25, BELL_Y + 0.50, -1.06), stone_m, true)
	_box(f2, Vector3(0.24, 1.00, 1.50), Vector3(22.26, BELL_Y + 0.50, -0.35), stone_m, true)
	_lantern(f2, Vector3(22.26, BELL_Y + 1.55, -0.96), iron_m, Color(1.0, 0.56, 0.28), 2.6, 11.0)


# ---------- Bell Tower Platform & Interactive Bronze Great Bell ----------

func _build_bell_tower(root: Node3D) -> void:
	var bt := Node3D.new(); bt.name = "BellTower"; root.add_child(bt)
	var stone_m := _pbr_mat("bell_stone_wall", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(2.2, 0.65), 0.78, 0.0, 1.2)
	var floor_stone_m := _pbr_mat("bell_stone_floor", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(3.5, 3.5), 0.78, 0.0, 1.2)
	var wood_m := _pbr_mat("dark_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png")
	var bronze_m := _solid_mat(Color(0.56, 0.42, 0.22), 0.34, 0.88)
	var iron_m := _solid_mat(Color(0.09, 0.09, 0.11), 0.40, 0.86)

	# Platform floor slab (x: 12.0..20.3, z: -6.6..2.1, y = BELL_Y = 9.05)
	_box(bt, Vector3(8.3, 0.36, 8.7), Vector3(16.15, BELL_Y - 0.18, -2.25), floor_stone_m, true)
	# Parapet walls (leave wide East opening at z: -0.9..+1.1 for stair arrival!)
	_box(bt, Vector3(8.3, 1.05, 0.34), Vector3(16.15, BELL_Y + 0.52, -6.48), stone_m)
	_box(bt, Vector3(8.3, 1.05, 0.34), Vector3(16.15, BELL_Y + 0.52, 1.98), stone_m)
	_box(bt, Vector3(0.34, 1.05, 8.7), Vector3(12.12, BELL_Y + 0.52, -2.25), stone_m)
	_box(bt, Vector3(0.34, 1.05, 5.4), Vector3(20.18, BELL_Y + 0.52, -3.75), stone_m)

	# 4 Corner Gothic Belfry Stone Columns + Pyramidal Spire Canopy (SE lantern mounted OUTSIDE pillar so stair exit is 100% clear!)
	for px in [12.35, 19.95]:
		for pz in [-6.25, 1.75]:
			_box(bt, Vector3(0.82, 5.8, 0.82), Vector3(px, BELL_Y + 2.9, pz), stone_m, true)
			var l_off_z := -0.62 if pz > 0 else 0.62
			if px > 19.0 and pz > 0: l_off_z = 0.62 # keep East stair entry completely clear!
			_lantern(bt, Vector3(px, BELL_Y + 2.35, pz + l_off_z), iron_m, Color(1.0, 0.62, 0.26), 2.8, 12.5)
	# Cross oak beam carrying the Great Bronze Bell
	_box(bt, Vector3(8.4, 0.38, 0.42), Vector3(16.15, BELL_Y + 4.85, -2.25), wood_m, true)
	_cyl(bt, 0.25, 6.3, 3.6, Vector3(16.15, BELL_Y + 7.55, -2.25), stone_m, 4, true, Vector3(0, 45, 0))
	_cyl(bt, 0.06, 0.08, 1.6, Vector3(16.15, BELL_Y + 9.95, -2.25), iron_m, 8, false)

	# Articulated Swinging Bronze Great Bell + pull rope!
	bell_pivot = Node3D.new()
	bell_pivot.position = Vector3(16.0, BELL_Y + 4.65, -2.25)
	bt.add_child(bell_pivot)
	_box(bell_pivot, Vector3(0.65, 0.22, 0.22), Vector3(0, -0.05, 0), wood_m, false)
	_cyl(bell_pivot, 0.34, 0.92, 1.48, Vector3(0, -0.92, 0), bronze_m, 20, true)
	_cyl(bell_pivot, 0.96, 1.04, 0.20, Vector3(0, -1.68, 0), bronze_m, 20, false)
	_sphere(bell_pivot, 0.16, 0.32, Vector3(0, -1.78, 0), iron_m, 10, false) # clapper
	_cyl(bt, 0.024, 0.024, 2.7, Vector3(16.8, BELL_Y + 2.0, -2.25), _solid_mat(Color(0.58, 0.46, 0.30), 0.92), 6, false)
	_light(bt, Vector3(16.0, BELL_Y + 3.2, -2.25), Color(1.0, 0.72, 0.38), 3.2, 14.0, false, false)


# ---------- Build Interactive Hiding Spot Props (All 6 Classes!) ----------

func _build_all_hiding_spot_props(root: Node3D) -> void:
	var hgrp := Node3D.new(); hgrp.name = "HidingSpots"; root.add_child(hgrp)
	var wood_m := _pbr_mat("dark_wood", "dark_wood_albedo.png", "dark_wood_normal.png", "dark_wood_rough.png")
	var velvet_m := _solid_mat(Color(0.36, 0.036, 0.068), 0.90, 0.02)
	var gold_m := _solid_mat(Color(0.84, 0.65, 0.28), 0.28, 0.88)
	var stone_m := _pbr_mat("sarc_stone", "gothic_stone_albedo.png", "gothic_stone_normal.png", "gothic_stone_rough.png", Vector2(1.4, 1.2), 0.78, 0.0, 1.45, Color(0.68, 0.64, 0.68))
	var hedge_m := _solid_mat(Color(0.08, 0.18, 0.11), 0.90, 0.0)
	var rose_m := _solid_mat(Color(0.72, 0.08, 0.16), 0.58, 0.0, Color(0.52, 0.06, 0.10), 0.28)

	for sp in CastleLayout.get_hiding_spots():
		var id: String = String(sp["id"])
		var kind: String = String(sp["kind"])
		var hp: Vector3 = sp["hide_pos"]
		var pyaw: float = float(sp["peek_yaw"])
		var entry := {"kind": kind, "door_l": null, "door_r": null, "lid": null, "curtain": null, "open_amt": 0.0, "target_open": 0.0}

		match kind:
			"wardrobe":
				var wn := Node3D.new(); wn.position = Vector3(hp.x, (sp["pos"] as Vector3).y, hp.z); wn.rotation.y = pyaw + PI; hgrp.add_child(wn)
				_box(wn, Vector3(1.52, 2.38, 0.12), Vector3(0, 1.19, -0.44), wood_m, true) # back
				_box(wn, Vector3(0.12, 2.38, 0.92), Vector3(-0.72, 1.19, 0), wood_m, true)
				_box(wn, Vector3(0.12, 2.38, 0.92), Vector3(0.72, 1.19, 0), wood_m, true)
				_box(wn, Vector3(1.62, 0.16, 1.02), Vector3(0, 2.40, 0), wood_m, true)
				_box(wn, Vector3(1.48, 0.10, 0.90), Vector3(0, 0.05, 0), wood_m, false)
				var dl := Node3D.new(); dl.position = Vector3(-0.68, 0.0, 0.44); wn.add_child(dl)
				var dr := Node3D.new(); dr.position = Vector3(0.68, 0.0, 0.44); wn.add_child(dr)
				_box(dl, Vector3(0.67, 2.22, 0.08), Vector3(0.34, 1.18, 0), wood_m, false)
				_box(dl, Vector3(0.05, 0.14, 0.12), Vector3(0.56, 1.18, 0.03), gold_m, false)
				_box(dr, Vector3(0.67, 2.22, 0.08), Vector3(-0.34, 1.18, 0), wood_m, false)
				_box(dr, Vector3(0.05, 0.14, 0.12), Vector3(-0.56, 1.18, 0.03), gold_m, false)
				entry["door_l"] = dl; entry["door_r"] = dr
			"curtain":
				var cn := Node3D.new(); cn.position = Vector3(hp.x, (sp["pos"] as Vector3).y, hp.z); cn.rotation.y = pyaw + PI; hgrp.add_child(cn)
				_box(cn, Vector3(1.45, 0.08, 0.10), Vector3(0, 2.75, 0.46), gold_m, false) # brass curtain rod
				var drape := Node3D.new(); drape.position = Vector3(0, 0, 0.46); cn.add_child(drape)
				for di in range(5):
					var dx := -0.52 + float(di) * 0.26
					_cyl(drape, 0.13, 0.15, 2.72, Vector3(dx, 1.36, 0.0), velvet_m, 8, false)
				entry["curtain"] = drape
			"sarcophagus":
				var sn := Node3D.new(); sn.position = Vector3(hp.x, CELLAR_Y, hp.z); hgrp.add_child(sn)
				# Hollow carved stone base + sliding slab lid!
				_box(sn, Vector3(1.26, 0.72, 2.22), Vector3(0, 0.36, 0), stone_m, true)
				_box(sn, Vector3(0.92, 0.42, 1.88), Vector3(0, 0.56, 0), _solid_mat(Color(0.06, 0.05, 0.07), 0.96), false)
				var lid := Node3D.new(); lid.position = Vector3(0, 0.78, 0); sn.add_child(lid)
				_box(lid, Vector3(1.34, 0.16, 2.30), Vector3(0, 0.08, 0), stone_m, true)
				_box(lid, Vector3(0.14, 0.08, 1.25), Vector3(0, 0.18, 0), gold_m, false)
				_box(lid, Vector3(0.68, 0.08, 0.14), Vector3(0, 0.18, -0.25), gold_m, false)
				entry["lid"] = lid
			"barrel":
				var bn := Node3D.new(); bn.position = Vector3(hp.x, CELLAR_Y, hp.z); hgrp.add_child(bn)
				_cyl(bn, 0.56, 0.62, 1.35, Vector3(0, 0.68, 0), _pbr_mat("barrel_oak", "dark_wood_albedo.png"), 12, true)
				_cyl(bn, 0.60, 0.60, 0.06, Vector3(0, 0.34, 0), _solid_mat(Color(0.10, 0.10, 0.12), 0.4, 0.85), 12, false)
				_cyl(bn, 0.60, 0.60, 0.06, Vector3(0, 1.04, 0), _solid_mat(Color(0.10, 0.10, 0.12), 0.4, 0.85), 12, false)
			"hedge":
				var hn := Node3D.new(); hn.position = Vector3(hp.x, COURT_Y, hp.z); hgrp.add_child(hn)
				_sphere(hn, 0.92, 1.55, Vector3(-0.35, 0.72, 0.0), hedge_m, 10, true)
				_sphere(hn, 0.86, 1.48, Vector3(0.42, 0.68, 0.15), hedge_m, 10, true)
				for ri in range(4):
					_sphere(hn, 0.11, 0.18, Vector3(-0.5 + float(ri) * 0.34, 0.92 + float(ri % 2) * 0.25, 0.68), rose_m, 7, false)
			"bed":
				pass # Reuses existing 4-poster canopy bed in VampireCastleShowcase!
		hide_nodes[id] = entry


func _build_extra_reflection_probes(root: Node3D) -> void:
	for cfg in [
		{"pos": Vector3(-12.8, BED_Y + 2.2, 9.6), "sz": Vector3(12.0, 4.6, 10.6), "int": 0.92}, # Mirror Hall glossy mirrors!
		{"pos": Vector3(-14.6, HALL_Y + 2.2, -2.0), "sz": Vector3(11.0, 4.4, 19.0), "int": 0.58}, # West Library
		{"pos": Vector3(14.9, HALL_Y + 2.2, -2.0), "sz": Vector3(11.0, 4.4, 19.0), "int": 0.65},  # East Gallery
		{"pos": Vector3(-3.0, CELLAR_Y + 2.0, -3.3), "sz": Vector3(31.0, 4.2, 13.0), "int": 0.45}, # Cellar
	]:
		var rp := ReflectionProbe.new()
		rp.position = cfg["pos"]; rp.size = cfg["sz"]; rp.intensity = float(cfg["int"])
		rp.enable_shadows = false; rp.update_mode = ReflectionProbe.UPDATE_ONCE
		root.add_child(rp)
