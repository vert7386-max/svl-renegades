class_name CastleMaskedActors
extends Node3D

# Builds & animates all 5 bespoke procedural PBR masked manor characters (NO old protagonist GLBs!):
# 1. plague_doctor   — 鸟嘴医生面具 (long ivory beak mask, brass goggles, black wide-brim hat, oiled coat)
# 2. porcelain_doll  — 破碎瓷娃娃面具 (cracked alabaster mask, hooded velvet shawl, ruffled collar, ribbons)
# 3. ram_carved      — 羊角木雕面具 (carved ebony wood mask, curved ridged horns, hooded robe, rune staff)
# 4. silver_masque   — 银丝舞会面具 (gold-trimmed silver Venetian half-mask, feather plume, goblet, tailcoat)
# 5. iron_hunter     — 猩红十字铁面具 / 吸血鬼猎手 (forged steel lattice grate, crimson cross, swinging red fan-lantern!)

const ACTOR_IDS := ["plague_doctor", "porcelain_doll", "ram_carved", "silver_masque", "iron_hunter"]
const ACTOR_META := {
	"plague_doctor": {"name": "鸟嘴医生", "desc": "谨慎·偏好暗道与书阁", "accent": Color(0.76, 0.80, 0.70)},
	"porcelain_doll": {"name": "破碎瓷娃娃", "desc": "胆小·易受惊爱躲衣柜", "accent": Color(0.92, 0.82, 0.84)},
	"ram_carved": {"name": "羊角木雕", "desc": "大胆·常换点或敲钟引敌", "accent": Color(0.86, 0.64, 0.34)},
	"silver_masque": {"name": "银丝舞会", "desc": "流连酒台画廊·晃杯造声", "accent": Color(0.84, 0.34, 0.44)},
	"iron_hunter": {"name": "猩红铁面猎手", "desc": "提红光扇形提灯·主追捕者", "accent": Color(0.96, 0.22, 0.26)},
}


static func _mat(col: Color, rough := 0.65, metal := 0.0, emit_col := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough; m.metallic = metal
	if alpha < 0.99: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true; m.emission = emit_col; m.emission_energy_multiplier = emit_e
	return m


static func _box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO, sh := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


static func _cyl(p: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs := 12, rot := Vector3.ZERO, sh := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


static func _sph(p: Node3D, r: float, h: float, pos: Vector3, mat: Material, segs := 14, rot := Vector3.ZERO, sh := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new()
	sm.radius = r; sm.height = h; sm.radial_segments = segs; sm.rings = maxi(6, segs / 2)
	mi.mesh = sm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


static func build_actor(actor_id: String, with_lantern_beam := false) -> Dictionary:
	var root := Node3D.new()
	root.name = "Masked_" + actor_id

	var hips := Node3D.new(); hips.position = Vector3(0.0, 0.88, 0.0); root.add_child(hips)
	var torso := Node3D.new(); torso.position = Vector3(0.0, 0.08, 0.0); hips.add_child(torso)
	var head := Node3D.new(); head.position = Vector3(0.0, 0.45, 0.0); torso.add_child(head)
	var cloak := Node3D.new(); cloak.position = Vector3(0.0, 0.44, -0.06); torso.add_child(cloak)
	var l_arm := Node3D.new(); l_arm.position = Vector3(-0.26, 0.40, 0.0); torso.add_child(l_arm)
	var r_arm := Node3D.new(); r_arm.position = Vector3(0.26, 0.40, 0.0); torso.add_child(r_arm)
	var l_leg := Node3D.new(); l_leg.position = Vector3(-0.11, 0.0, 0.0); hips.add_child(l_leg)
	var r_leg := Node3D.new(); r_leg.position = Vector3(0.11, 0.0, 0.0); hips.add_child(r_leg)

	var rim_mats: Array[StandardMaterial3D] = []
	var leather_m := _mat(Color(0.10, 0.08, 0.08), 0.56, 0.08)
	var brass_m := _mat(Color(0.84, 0.66, 0.30), 0.28, 0.88)
	var silver_m := _mat(Color(0.86, 0.86, 0.90), 0.20, 0.92)
	var bone_m := _mat(Color(0.92, 0.88, 0.80), 0.52, 0.04)

	var coat_col := Color(0.11, 0.11, 0.13)
	var trim_col := Color(0.48, 0.08, 0.12)
	match actor_id:
		"plague_doctor": coat_col = Color(0.09, 0.10, 0.10); trim_col = Color(0.46, 0.10, 0.12)
		"porcelain_doll": coat_col = Color(0.18, 0.14, 0.22); trim_col = Color(0.76, 0.62, 0.68)
		"ram_carved": coat_col = Color(0.16, 0.10, 0.08); trim_col = Color(0.76, 0.56, 0.24)
		"silver_masque": coat_col = Color(0.32, 0.05, 0.10); trim_col = Color(0.86, 0.72, 0.38)
		"iron_hunter": coat_col = Color(0.13, 0.14, 0.17); trim_col = Color(0.68, 0.08, 0.12)

	var coat_m := _mat(coat_col, 0.78, 0.06)
	var trim_m := _mat(trim_col, 0.55, 0.18)
	var mask_m := bone_m.duplicate() as StandardMaterial3D
	rim_mats.append(coat_m); rim_mats.append(mask_m)

	# --- Shared sculpted torso, layered coat skirt, cloak, boots & arms ---
	_cyl(torso, 0.19, 0.16, 0.46, Vector3(0, 0.23, 0), coat_m, 12)
	_cyl(torso, 0.24, 0.18, 0.10, Vector3(0, 0.42, 0), trim_m, 12) # shoulder collar/capelet edge
	_cyl(hips, 0.18, 0.31, 0.54, Vector3(0, -0.22, 0), coat_m, 12) # flared trench/robe coat skirt
	_box(hips, Vector3(0.36, 0.06, 0.28), Vector3(0, 0.04, 0), leather_m, Vector3.ZERO, false) # belt
	_box(hips, Vector3(0.10, 0.08, 0.04), Vector3(0, 0.04, 0.15), brass_m, Vector3.ZERO, false) # belt buckle
	# Brass shoulder clasps & sculpted neck joining head cleanly to collar (zero floating head!)
	_cyl(torso, 0.072, 0.088, 0.16, Vector3(0, 0.48, 0.0), leather_m, 10, Vector3.ZERO, false)
	for sx in [-0.20, 0.20]:
		_sph(torso, 0.065, 0.09, Vector3(sx, 0.44, 0.02), brass_m, 8, Vector3.ZERO, false)
	# Layered flowing cloak behind back (-Z) — dark outer mantle + subtle inner trim lining
	_box(cloak, Vector3(0.48, 0.96, 0.045), Vector3(0, -0.46, -0.10), coat_m, Vector3(7.0, 0, 0), true)
	_box(cloak, Vector3(0.42, 0.05, 0.052), Vector3(0, -0.90, -0.15), trim_m, Vector3(7.0, 0, 0), false)
	_box(cloak, Vector3(0.32, 0.06, 0.06), Vector3(0, -0.06, -0.12), leather_m, Vector3(7.0, 0, 0), false)
	# Arms & gloved hands
	for arm in [l_arm, r_arm]:
		_cyl(arm, 0.058, 0.048, 0.34, Vector3(0, -0.16, 0), coat_m, 8)
		_cyl(arm, 0.048, 0.040, 0.26, Vector3(0, -0.42, 0.02), coat_m, 8, Vector3(-12, 0, 0))
		_sph(arm, 0.042, 0.085, Vector3(0, -0.56, 0.05), leather_m, 8, Vector3.ZERO, false)
	# Articulated legs & tall buckled leather boots
	for leg in [l_leg, r_leg]:
		_cyl(leg, 0.072, 0.058, 0.44, Vector3(0, -0.22, 0), coat_m, 8)
		_cyl(leg, 0.060, 0.055, 0.38, Vector3(0, -0.60, 0), leather_m, 8)
		_box(leg, Vector3(0.11, 0.09, 0.22), Vector3(0, -0.82, 0.05), leather_m, Vector3.ZERO, true)

	# --- Bespoke Head & Mask Sculpt per Character ---
	var lantern_pivot: Node3D = null
	var lantern_spot: SpotLight3D = null
	var lantern_cone: MeshInstance3D = null
	var prop_pivot: Node3D = null
	var hammer_pivot: Node3D = null
	var hammer_glow_mat: StandardMaterial3D = null
	var red_glow_mat: StandardMaterial3D = null

	match actor_id:
		"plague_doctor":
			# Hooded black cowl + iconic long curved ivory beak mask + recessed brass goggles + wide-brim hat!
			_sph(head, 0.135, 0.28, Vector3(0, 0.14, 0), leather_m, 12)
			_sph(head, 0.125, 0.24, Vector3(0, 0.13, 0.05), mask_m, 12) # white faceplate
			_cyl(head, 0.022, 0.078, 0.28, Vector3(0, 0.09, 0.24), mask_m, 10, Vector3(102, 0, 0)) # long beak!
			# Brass-rimmed dark goggles
			for ex in [-0.048, 0.048]:
				_cyl(head, 0.036, 0.036, 0.03, Vector3(ex, 0.17, 0.145), brass_m, 10, Vector3(90, 0, 0), false)
				_cyl(head, 0.026, 0.026, 0.034, Vector3(ex, 0.17, 0.148), _mat(Color(0.06, 0.12, 0.10), 0.12, 0.6), 8, Vector3(90, 0, 0), false)
			# Wide-brim leather hat + crimson ribbon band
			_cyl(head, 0.34, 0.36, 0.028, Vector3(0, 0.26, 0), leather_m, 18)
			_cyl(head, 0.13, 0.15, 0.18, Vector3(0, 0.36, 0), leather_m, 14)
			_cyl(head, 0.155, 0.155, 0.04, Vector3(0, 0.29, 0), trim_m, 14, Vector3.ZERO, false)
			# Leather satchel & glowing emerald apothecary vial
			_box(hips, Vector3(0.10, 0.18, 0.22), Vector3(-0.24, -0.08, -0.04), leather_m, Vector3(0, 0, 10), false)
			prop_pivot = Node3D.new(); prop_pivot.position = Vector3(0, -0.56, 0.08); r_arm.add_child(prop_pivot)
			_cyl(prop_pivot, 0.028, 0.038, 0.11, Vector3.ZERO, _mat(Color(0.28, 0.86, 0.56, 0.82), 0.12, 0.1, Color(0.22, 0.82, 0.48), 1.6, 0.82), 8, Vector3.ZERO, false)

		"porcelain_doll":
			# Smaller graceful silhouette + cracked alabaster porcelain mask + velvet hooded shawl + ruffled collar!
			root.scale = Vector3(0.92, 0.92, 0.92)
			mask_m.albedo_color = Color(0.96, 0.92, 0.92); mask_m.roughness = 0.24
			_sph(head, 0.14, 0.29, Vector3(0, 0.15, -0.02), coat_m, 12) # velvet hood
			_sph(head, 0.125, 0.24, Vector3(0, 0.14, 0.06), mask_m, 14) # glossy porcelain face
			# Delicate painted dark eye hollows & subtle hairline crack lines (eerie elegance, zero jump-scare!)
			var ink_m := _mat(Color(0.06, 0.04, 0.06), 0.4)
			for ex in [-0.046, 0.046]:
				_sph(head, 0.022, 0.034, Vector3(ex, 0.16, 0.168), ink_m, 8, Vector3.ZERO, false)
			_box(head, Vector3(0.008, 0.11, 0.008), Vector3(0.046, 0.10, 0.174), _mat(Color(0.18, 0.08, 0.10), 0.5), Vector3(0, 0, -18), false)
			_box(head, Vector3(0.006, 0.07, 0.006), Vector3(-0.06, 0.20, 0.162), _mat(Color(0.18, 0.08, 0.10), 0.5), Vector3(0, 0, 26), false)
			_sph(head, 0.022, 0.022, Vector3(-0.07, 0.11, 0.158), _mat(Color(0.76, 0.30, 0.36), 0.7), 6, Vector3.ZERO, false) # blush
			_sph(head, 0.022, 0.022, Vector3(0.07, 0.11, 0.158), _mat(Color(0.76, 0.30, 0.36), 0.7), 6, Vector3.ZERO, false)
			# Pleated ivory lace ruffle collar
			_cyl(torso, 0.22, 0.25, 0.06, Vector3(0, 0.48, 0), _mat(Color(0.92, 0.88, 0.84), 0.85), 14, Vector3.ZERO, false)
			# Ribbons hanging from cloak hood
			for rx in [-0.10, 0.10]:
				_box(cloak, Vector3(0.035, 0.42, 0.02), Vector3(rx, -0.18, -0.14), trim_m, Vector3(8, 0, rx * 45.0), false)

		"ram_carved":
			# Carved dark-ebony wooden mask + gracefully swept ridged ram horns + bone rune staff!
			var wood_dark := _mat(Color(0.16, 0.11, 0.09), 0.72, 0.05)
			var horn_m := _mat(Color(0.24, 0.17, 0.12), 0.66, 0.06)
			rim_mats.append(wood_dark)
			_sph(head, 0.145, 0.30, Vector3(0, 0.16, -0.02), coat_m, 12) # tall robe hood
			_box(head, Vector3(0.18, 0.25, 0.12), Vector3(0, 0.14, 0.09), wood_dark, Vector3(-6, 0, 0)) # angular carved mask
			# Golden carved rune sigils & faintly glowing amber eye slits
			_box(head, Vector3(0.018, 0.14, 0.016), Vector3(0, 0.16, 0.155), brass_m, Vector3.ZERO, false)
			for ex in [-0.046, 0.046]:
				_box(head, Vector3(0.038, 0.016, 0.018), Vector3(ex, 0.17, 0.156), _mat(Color(1.0, 0.72, 0.28), 0.2, 0.0, Color(1.0, 0.56, 0.16), 2.4), Vector3.ZERO, false)
			# Sweeping curved ram horns (3 segmented arcs per side!)
			for sx in [-1.0, 1.0]:
				_cyl(head, 0.034, 0.048, 0.16, Vector3(sx * 0.11, 0.26, 0.04), horn_m, 8, Vector3(-18, 0, -sx * 48))
				_cyl(head, 0.026, 0.034, 0.18, Vector3(sx * 0.20, 0.30, -0.05), horn_m, 8, Vector3(-56, sx * 22, -sx * 76))
				_cyl(head, 0.014, 0.026, 0.16, Vector3(sx * 0.22, 0.20, -0.14), horn_m, 8, Vector3(-108, sx * 12, -sx * 28))
			# Wooden rune staff in right hand
			prop_pivot = Node3D.new(); prop_pivot.position = Vector3(0, -0.45, 0.08); r_arm.add_child(prop_pivot)
			_cyl(prop_pivot, 0.022, 0.026, 1.55, Vector3(0, 0.18, 0.05), wood_dark, 8)
			_cyl(prop_pivot, 0.08, 0.05, 0.14, Vector3(0, 0.98, 0.05), brass_m, 8, Vector3.ZERO, false)
			_sph(prop_pivot, 0.055, 0.11, Vector3(0, 1.06, 0.05), _mat(Color(1.0, 0.68, 0.24), 0.2, 0.0, Color(1.0, 0.56, 0.14), 2.8), 8, Vector3.ZERO, false)

		"silver_masque":
			# Filigree gold-rimmed Venetian silver half-mask + tall crimson plume + burgundy velvet tailcoat + gilded wine goblet!
			_sph(head, 0.125, 0.24, Vector3(0, 0.14, 0.0), _mat(Color(0.14, 0.10, 0.12), 0.62), 12)
			_box(head, Vector3(0.22, 0.11, 0.10), Vector3(0, 0.16, 0.10), silver_m, Vector3.ZERO, false) # half mask!
			_box(head, Vector3(0.23, 0.022, 0.11), Vector3(0, 0.21, 0.10), brass_m, Vector3.ZERO, false) # gold filigree brow
			# Tall dramatic feather plume
			_box(head, Vector3(0.032, 0.34, 0.10), Vector3(0.11, 0.34, -0.02), _mat(Color(0.86, 0.16, 0.24), 0.72), Vector3(-22, 0, -24), false)
			# Crisp white cravat
			_box(torso, Vector3(0.10, 0.18, 0.06), Vector3(0, 0.38, 0.18), bone_m, Vector3.ZERO, false)
			# Gilded wine goblet held forward in right hand
			prop_pivot = Node3D.new(); prop_pivot.position = Vector3(0, -0.50, 0.10); r_arm.add_child(prop_pivot)
			_cyl(prop_pivot, 0.008, 0.032, 0.09, Vector3(0, 0.0, 0.02), brass_m, 8, Vector3.ZERO, false)
			_cyl(prop_pivot, 0.048, 0.022, 0.08, Vector3(0, 0.08, 0.02), silver_m, 10, Vector3.ZERO, false)
			_cyl(prop_pivot, 0.042, 0.038, 0.015, Vector3(0, 0.115, 0.02), _mat(Color(0.76, 0.06, 0.14), 0.12, 0.08, Color(0.68, 0.06, 0.12), 1.4), 10, Vector3.ZERO, false)

		"iron_hunter":
			# Towering Vampire Hunter! Steel lattice grate faceplate, embossed crimson cross, glowing eyes,
			# broad pauldrons, heavy charcoal greatcoat, AND swaying crimson fan-lantern casting real SpotLight3D + volumetric cone!
			root.scale = Vector3(1.08, 1.08, 1.08)
			var steel_m := _mat(Color(0.24, 0.26, 0.30), 0.34, 0.88)
			var cross_m := _mat(Color(0.84, 0.10, 0.14), 0.30, 0.42, Color(0.76, 0.08, 0.12), 1.15)
			red_glow_mat = _mat(Color(1.0, 0.20, 0.22), 0.18, 0.0, Color(1.0, 0.14, 0.18), 4.6)
			# Forged iron helm + lattice grate + crimson cross!
			_sph(head, 0.145, 0.29, Vector3(0, 0.15, 0.0), steel_m, 12)
			_box(head, Vector3(0.21, 0.26, 0.10), Vector3(0, 0.13, 0.11), steel_m)
			for gx in [-0.06, 0.0, 0.06]:
				_box(head, Vector3(0.014, 0.22, 0.02), Vector3(gx, 0.13, 0.168), leather_m, Vector3.ZERO, false)
			# Crimson Cross emblem across iron faceplate
			_box(head, Vector3(0.028, 0.22, 0.026), Vector3(0, 0.13, 0.172), cross_m, Vector3.ZERO, false)
			_box(head, Vector3(0.16, 0.028, 0.026), Vector3(0, 0.17, 0.172), cross_m, Vector3.ZERO, false)
			# Faint crimson eyes shining behind grate!
			for ex in [-0.044, 0.044]:
				_box(head, Vector3(0.032, 0.016, 0.014), Vector3(ex, 0.16, 0.164), red_glow_mat, Vector3.ZERO, false)
			# Broad hunter pauldrons & wide-brim tricorn/inquisitor hat
			for sx in [-0.26, 0.26]:
				_box(torso, Vector3(0.16, 0.10, 0.28), Vector3(sx, 0.44, 0.0), steel_m, Vector3(0, 0, -sx * 45.0))
			_cyl(head, 0.30, 0.34, 0.032, Vector3(0, 0.27, 0), leather_m, 14)
			_cyl(head, 0.14, 0.16, 0.15, Vector3(0, 0.35, 0), leather_m, 12)

			# Hanging Red-Glass Lantern on LEFT hand so RIGHT hand swings the Gothic Warhammer!
			lantern_pivot = Node3D.new(); lantern_pivot.position = Vector3(-0.04, -0.52, 0.22); l_arm.add_child(lantern_pivot)
			_cyl(lantern_pivot, 0.016, 0.016, 0.14, Vector3(0, -0.04, 0), steel_m, 6, Vector3.ZERO, false)
			_box(lantern_pivot, Vector3(0.18, 0.26, 0.18), Vector3(0, -0.22, 0), red_glow_mat, Vector3.ZERO, false)
			_box(lantern_pivot, Vector3(0.24, 0.04, 0.24), Vector3(0, -0.08, 0), steel_m, Vector3.ZERO, false)
			_box(lantern_pivot, Vector3(0.24, 0.04, 0.24), Vector3(0, -0.36, 0), steel_m, Vector3.ZERO, false)

			# Heavy Gothic Executioner Warhammer in RIGHT hand!
			var h_res := build_warhammer_mesh(steel_m, leather_m, brass_m)
			hammer_pivot = Node3D.new(); hammer_pivot.position = Vector3(0.02, -0.52, 0.12); r_arm.add_child(hammer_pivot)
			hammer_pivot.add_child(h_res["root"] as Node3D)
			hammer_glow_mat = h_res["glow_mat"] as StandardMaterial3D
			if with_lantern_beam:
				lantern_spot = SpotLight3D.new()
				lantern_spot.position = Vector3(0.0, 1.32, 0.42)
				lantern_spot.rotation_degrees = Vector3(-16.0, 180.0, 0.0) # shines forward (+Z)!
				lantern_spot.light_color = Color(1.0, 0.22, 0.24)
				lantern_spot.light_energy = 7.8
				lantern_spot.spot_range = 12.5
				lantern_spot.spot_angle = 36.0
				lantern_spot.shadow_enabled = false
				root.add_child(lantern_spot)
				# Soft gradient red lantern fan sector projected flat on floor ahead of hunter!
				var g_cone := Gradient.new()
				g_cone.offsets = PackedFloat32Array([0.0, 0.45, 0.85, 1.0])
				g_cone.colors = PackedColorArray([Color(1.0, 0.16, 0.20, 0.42), Color(1.0, 0.12, 0.16, 0.20), Color(0.85, 0.08, 0.12, 0.05), Color(0.8, 0.05, 0.08, 0.0)])
				var gt_cone := GradientTexture2D.new()
				gt_cone.gradient = g_cone; gt_cone.fill = GradientTexture2D.FILL_RADIAL
				gt_cone.fill_from = Vector2(0.5, 0.08); gt_cone.fill_to = Vector2(0.5, 0.98)
				gt_cone.width = 96; gt_cone.height = 96
				var cone_m := StandardMaterial3D.new()
				cone_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				cone_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				cone_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				cone_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				cone_m.albedo_texture = gt_cone
				var cqm := QuadMesh.new(); cqm.size = Vector2(4.6, 7.2)
				lantern_cone = MeshInstance3D.new(); lantern_cone.mesh = cqm; lantern_cone.material_override = cone_m
				lantern_cone.position = Vector3(0.0, 0.055, 3.6)
				lantern_cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
				lantern_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(lantern_cone)

	# Grounded contact shadow disc
	var grad := Gradient.new()
	grad.set_offset(0, 0.0); grad.set_color(0, Color(0.01, 0.01, 0.02, 0.56))
	grad.set_offset(1, 1.0); grad.set_color(1, Color(0.01, 0.01, 0.02, 0.0))
	var gt := GradientTexture2D.new(); gt.gradient = grad; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.95, 0.5); gt.width = 48; gt.height = 48
	var sm := StandardMaterial3D.new(); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = gt; sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var qm := QuadMesh.new(); qm.size = Vector2(0.84, 0.84)
	var shadow_d := MeshInstance3D.new(); shadow_d.mesh = qm; shadow_d.material_override = sm
	shadow_d.rotation_degrees = Vector3(-90, 0, 0); shadow_d.position = Vector3(0, 0.018, 0)
	shadow_d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shadow_d)

	return {
		"id": actor_id,
		"root": root,
		"hips": hips,
		"torso": torso,
		"head": head,
		"cloak": cloak,
		"l_arm": l_arm,
		"r_arm": r_arm,
		"l_leg": l_leg,
		"r_leg": r_leg,
		"lantern_pivot": lantern_pivot,
		"lantern_spot": lantern_spot,
		"lantern_cone": lantern_cone,
		"prop_pivot": prop_pivot,
		"hammer_pivot": hammer_pivot,
		"hammer_glow_mat": hammer_glow_mat,
		"rim_mats": rim_mats,
		"red_glow_mat": red_glow_mat,
	}


static func build_warhammer_mesh(steel_m: StandardMaterial3D = null, leather_m: StandardMaterial3D = null, brass_m: StandardMaterial3D = null) -> Dictionary:
	var hroot := Node3D.new(); hroot.name = "GothicWarhammer"
	var st_m := steel_m if steel_m != null else _mat(Color(0.22, 0.24, 0.29), 0.32, 0.90)
	var lt_m := leather_m if leather_m != null else _mat(Color(0.11, 0.08, 0.07), 0.62, 0.08)
	var br_m := brass_m if brass_m != null else _mat(Color(0.84, 0.66, 0.30), 0.26, 0.90)
	var ebony_m := _mat(Color(0.14, 0.09, 0.07), 0.56, 0.06)
	var glow_m := _mat(Color(0.95, 0.16, 0.20), 0.18, 0.10, Color(1.0, 0.14, 0.18), 0.9)
	# Long heavy shaft rising from grip origin (0,0,0) -> +Y
	_cyl(hroot, 0.026, 0.032, 1.24, Vector3(0.0, 0.38, 0.0), ebony_m, 10, Vector3.ZERO, true)
	for gy in [-0.14, 0.0, 0.14]:
		_cyl(hroot, 0.033, 0.033, 0.045, Vector3(0.0, gy, 0.0), lt_m, 10, Vector3.ZERO, false)
	_cyl(hroot, 0.042, 0.012, 0.12, Vector3(0.0, -0.26, 0.0), br_m, 8, Vector3.ZERO, false)
	_cyl(hroot, 0.056, 0.040, 0.14, Vector3(0.0, 0.84, 0.0), br_m, 10, Vector3.ZERO, false)
	# Heavy dual-face wrought-iron hammerhead
	_box(hroot, Vector3(0.24, 0.24, 0.44), Vector3(0.0, 0.98, 0.0), st_m, Vector3.ZERO, true)
	for sz in [-0.23, 0.23]:
		_box(hroot, Vector3(0.27, 0.27, 0.05), Vector3(0.0, 0.98, sz), br_m, Vector3.ZERO, true)
		_box(hroot, Vector3(0.20, 0.20, 0.025), Vector3(0.0, 0.98, sz + (0.03 if sz > 0.0 else -0.03)), glow_m, Vector3.ZERO, false)
	for sx in [-0.125, 0.125]:
		_box(hroot, Vector3(0.02, 0.16, 0.32), Vector3(sx, 0.98, 0.0), glow_m, Vector3.ZERO, false)
	_cyl(hroot, 0.008, 0.048, 0.20, Vector3(0.0, 1.18, 0.0), st_m, 6, Vector3.ZERO, true)
	hroot.rotation_degrees = Vector3(28.0, 0.0, 0.0) # upright forward carry (clear of ground!)
	return {"root": hroot, "glow_mat": glow_m}


static func animate_actor(rig: Dictionary, state: String, phase: float, t_sec: float, alert := 0.0, swing_u := -1.0) -> void:
	var hips: Node3D = rig["hips"]
	var torso: Node3D = rig["torso"]
	var head: Node3D = rig["head"]
	var cloak: Node3D = rig["cloak"]
	var l_arm: Node3D = rig["l_arm"]
	var r_arm: Node3D = rig["r_arm"]
	var l_leg: Node3D = rig["l_leg"]
	var r_leg: Node3D = rig["r_leg"]
	var id: String = String(rig["id"])

	var s := sin(phase)
	var c := cos(phase)
	match state:
		"walk", "prowl":
			hips.position.y = 0.88 + absf(s) * 0.032
			torso.rotation = Vector3(0.06 + alert * 0.08, -c * 0.08, 0.0)
			head.rotation = Vector3(-0.04, sin(t_sec * 1.4) * 0.14, 0.0)
			l_leg.rotation.x = -s * 0.42
			r_leg.rotation.x = s * 0.42
			l_arm.rotation.x = -0.58 if id == "iron_hunter" else (s * 0.34)
			r_arm.rotation.x = -0.95 if id == "iron_hunter" else (-s * 0.30)
			cloak.rotation.x = 0.14 + absf(s) * 0.08
		"run", "flee":
			hips.position.y = 0.86 + absf(s) * 0.065
			torso.rotation = Vector3(0.24, -c * 0.14, 0.0)
			head.rotation = Vector3(-0.16, sin(t_sec * 5.0) * 0.10, 0.0)
			l_leg.rotation.x = -s * 0.82
			r_leg.rotation.x = s * 0.82
			l_arm.rotation.x = -0.76 if id == "iron_hunter" else (s * 0.68)
			r_arm.rotation.x = -1.08 if id == "iron_hunter" else (-s * 0.68)
			cloak.rotation.x = 0.38 + absf(s) * 0.16
		"climb":
			hips.position.y = 0.88 + absf(s) * 0.04
			torso.rotation = Vector3(0.10, s * 0.06, 0.0)
			head.rotation = Vector3(-0.28, 0.0, 0.0)
			l_arm.rotation = Vector3(-2.15 + s * 0.48, 0.0, -0.18)
			r_arm.rotation = Vector3(-2.15 - s * 0.48, 0.0, 0.18)
			l_leg.rotation.x = -0.55 - s * 0.45
			r_leg.rotation.x = -0.55 + s * 0.45
			cloak.rotation.x = 0.10
		"startled":
			hips.position.y = 0.96 + absf(sin(t_sec * 16.0)) * 0.05
			torso.rotation = Vector3(-0.18, sin(t_sec * 20.0) * 0.08, 0.0)
			head.rotation = Vector3(-0.10, sin(t_sec * 24.0) * 0.18, 0.0)
			l_arm.rotation = Vector3(-1.35, 0.0, -0.35)
			r_arm.rotation = Vector3(-1.35, 0.0, 0.35)
			l_leg.rotation.x = 0.28
			r_leg.rotation.x = -0.22
			cloak.rotation.x = 0.26
		"look_around":
			hips.position.y = 0.88 + sin(t_sec * 2.2) * 0.012
			torso.rotation = Vector3(0.05, sin(t_sec * 1.1) * 0.16, 0.0)
			head.rotation = Vector3(0.02, sin(t_sec * 2.1) * 0.58, 0.0)
			l_arm.rotation.x = -0.62 if id == "iron_hunter" else 0.08
			r_arm.rotation.x = -0.28 if id == "iron_hunter" else 0.08
			l_leg.rotation.x = 0.0
			r_leg.rotation.x = 0.0
			cloak.rotation.x = 0.06
		"crouch_hide":
			hips.position.y = 0.62
			torso.rotation = Vector3(0.28, 0.0, 0.0)
			head.rotation = Vector3(-0.18, sin(t_sec * 1.2) * 0.22, 0.0)
			l_arm.rotation.x = -0.52
			r_arm.rotation.x = -0.52
			l_leg.rotation.x = -0.78
			r_leg.rotation.x = -0.78
			cloak.rotation.x = 0.08
		_: # idle
			hips.position.y = 0.88 + sin(t_sec * 2.0) * 0.014
			torso.rotation = Vector3(0.02, 0.0, 0.0)
			head.rotation = Vector3(0.0, sin(t_sec * 0.9) * 0.20, 0.0)
			l_arm.rotation.x = -0.56 if id == "iron_hunter" else 0.04
			r_arm.rotation.x = -0.92 if id == "iron_hunter" else (-0.28 if id == "silver_masque" else 0.04)
			l_leg.rotation.x = 0.0
			r_leg.rotation.x = 0.0
			cloak.rotation.x = 0.05 + sin(t_sec * 1.5) * 0.03

	if state != "climb" and state != "startled":
		r_arm.rotation.y = 0.0; r_arm.rotation.z = 0.0
		l_arm.rotation.y = 0.0; l_arm.rotation.z = 0.0

	# --- Layered Warhammer Overhead Smash (upright carry -> high overhead windup -> chest/waist slam, zero floor clip!) ---
	var hp: Node3D = rig.get("hammer_pivot")
	var hg: StandardMaterial3D = rig.get("hammer_glow_mat")
	if hp != null:
		hp.visible = (state != "climb")
		if swing_u >= 0.0 and swing_u <= 1.0:
			var arm_x := -0.92
			var arm_z := 0.0
			var ty := 0.0
			var tx := 0.0
			var h_pitch := 28.0
			var glow_e := 0.9
			if swing_u < 0.42:
				var w := smoothstep(0.0, 0.42, swing_u)
				arm_x = lerpf(-0.92, -2.68, w)
				arm_z = lerpf(0.0, 0.36, w)
				ty = lerpf(0.0, 0.46, w)
				tx = lerpf(0.0, -0.20, w)
				h_pitch = lerpf(28.0, 12.0, w)
				glow_e = lerpf(0.9, 6.8, w)
			elif swing_u < 0.56:
				var k := smoothstep(0.42, 0.56, swing_u)
				arm_x = lerpf(-2.68, -0.82, k)
				arm_z = lerpf(0.36, -0.18, k)
				ty = lerpf(0.46, -0.42, k)
				tx = lerpf(-0.20, 0.32, k)
				h_pitch = lerpf(12.0, 96.0, k)
				glow_e = 7.8
			else:
				var r := smoothstep(0.56, 1.0, swing_u)
				arm_x = lerpf(-0.82, -0.92, r)
				arm_z = lerpf(-0.18, 0.0, r)
				ty = lerpf(-0.42, 0.0, r)
				tx = lerpf(0.32, 0.0, r)
				h_pitch = lerpf(96.0, 28.0, r)
				glow_e = lerpf(5.0, 0.9, r)
			r_arm.rotation.x = arm_x
			r_arm.rotation.z = arm_z
			torso.rotation.y += ty
			torso.rotation.x += tx
			hp.rotation_degrees = Vector3(h_pitch, 0.0, 0.0)
			if hg != null: hg.emission_energy_multiplier = glow_e
		else:
			hp.rotation_degrees = Vector3(28.0, 0.0, 0.0)
			if hg != null: hg.emission_energy_multiplier = 0.9 + sin(t_sec * 3.0) * 0.25

	# Hide flat red floor lantern sector cone while climbing ladders!
	var lcone: MeshInstance3D = rig.get("lantern_cone")
	if lcone != null:
		lcone.visible = (state != "climb")

	var lp: Node3D = rig["lantern_pivot"]
	if lp != null:
		lp.rotation = Vector3(0.55 + sin(t_sec * 2.8) * 0.14, 0.0, cos(t_sec * 2.2) * 0.12)


static func set_lightning_highlight(rig: Dictionary, strength: float) -> void:
	var mats: Array = rig["rim_mats"]
	for m_raw in mats:
		var m := m_raw as StandardMaterial3D
		if strength > 0.02:
			m.emission_enabled = true
			m.emission = Color(0.76, 0.88, 1.0)
			m.emission_energy_multiplier = strength * 1.65
		else:
			m.emission_enabled = false
			m.emission_energy_multiplier = 0.0
