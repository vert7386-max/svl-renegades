class_name AlpinePark
extends RefCounted

# Modular Builder & Physics Data for the 1,200m Alpine Mega-Resort:
#   1. West Mega Terrain Park: Twin Olympic Superpipes (170m + 160m), 8 Grind Rails/Funboxes (Upper + Lower Plazas),
#      6-Tier Super Big Air Jump Lines
#   2. Alpine Base Village (anchored cleanly at SLOPE_Z_BOT = 1170.0): Finish Timing Arch, Live 3D Scoreboard,
#      Warm Chalet Outpost, Campfire & 3 Benches, 6 Streetlamps, Frozen Ice Lake + Boardwalk Pier, Fast-Return Kiosk
#   3. 1.2km 3-Station Panoramic Gondola System (Lower -> Mid Transfer -> Upper) with 12 elevated steel towers & 8 cabins!

# 8 Grind Rails & Funboxes across Upper Rail Garden (z 290..412) & Lower Pro Rail Plaza (z 826..948)
const RAILS := [
	# Upper Rail Garden (after Superpipe I)
	{
		"name": "黄金直管滑竿",
		"x0": -51.0, "z0": 292.0,
		"x1": -51.0, "z1": 318.0,
		"h": 0.78, "width": 0.36, "kind": "rail",
		"col": Color(0.98, 0.72, 0.16),
	},
	{
		"name": "炫蓝飞跃雪盒",
		"x0": -41.5, "z0": 312.0,
		"x1": -41.5, "z1": 338.0,
		"h": 0.64, "width": 1.45, "kind": "box",
		"col": Color(0.22, 0.76, 0.98),
	},
	{
		"name": "绯红高速双轨",
		"x0": -49.5, "z0": 346.0,
		"x1": -47.5, "z1": 374.0,
		"h": 0.84, "width": 0.42, "kind": "rail",
		"col": Color(0.94, 0.24, 0.24),
	},
	{
		"name": "翡翠长距滑箱",
		"x0": -42.0, "z0": 380.0,
		"x1": -43.5, "z1": 408.0,
		"h": 0.68, "width": 1.40, "kind": "box",
		"col": Color(0.18, 0.84, 0.56),
	},
	# Lower Pro Rail Plaza (after Superpipe II)
	{
		"name": "晚霞彩虹巨盒",
		"x0": -51.0, "z0": 826.0,
		"x1": -50.0, "z1": 854.0,
		"h": 0.66, "width": 1.55, "kind": "box",
		"col": Color(0.98, 0.48, 0.24),
	},
	{
		"name": "铂金超长直轨",
		"x0": -41.5, "z0": 848.0,
		"x1": -41.5, "z1": 880.0,
		"h": 0.82, "width": 0.38, "kind": "rail",
		"col": Color(0.86, 0.92, 1.0),
	},
	{
		"name": "极光钴蓝双轨",
		"x0": -49.5, "z0": 886.0,
		"x1": -47.5, "z1": 916.0,
		"h": 0.86, "width": 0.44, "kind": "rail",
		"col": Color(0.32, 0.64, 1.0),
	},
	{
		"name": "巅峰黄金终极竿",
		"x0": -43.0, "z0": 918.0,
		"x1": -45.5, "z1": 948.0,
		"h": 0.84, "width": 0.40, "kind": "rail",
		"col": Color(1.0, 0.82, 0.24),
	},
]

# Base Village key coordinates (parameterized directly from AlpineTracks.SLOPE_Z_BOT!)
const FINISH_Z := AlpineTracks.SLOPE_Z_BOT + 4.0
const BASE_CHALET_CENTER := Vector3(-11.5, AlpineTracks.BASE_Y, AlpineTracks.SLOPE_Z_BOT + 33.0)
const CAMPFIRE_POS := Vector3(-3.0, AlpineTracks.BASE_Y, AlpineTracks.SLOPE_Z_BOT + 26.0)
const FAST_RETURN_POS := Vector3(-12.8, AlpineTracks.BASE_Y, AlpineTracks.SLOPE_Z_BOT + 14.5)
const SCOREBOARD_POS := Vector3(10.8, AlpineTracks.BASE_Y, AlpineTracks.SLOPE_Z_BOT + 14.5)
const PIER_Z := AlpineTracks.SLOPE_Z_BOT + 25.5

# Gondola elevated cable profile waypoints (t in [0.0=Lower, 0.5=Mid, 1.0=Upper])
static var _gondola_waypoints: Array[Dictionary] = []


# ---------- Rail Grinding Parametric Math ----------

static func rail_point_at(rail_idx: int, z: float) -> Vector3:
	var r: Dictionary = RAILS[rail_idx]
	var z0: float = r["z0"]
	var z1: float = r["z1"]
	var u := clampf((z - z0) / maxf(0.01, z1 - z0), 0.0, 1.0)
	var x := lerpf(float(r["x0"]), float(r["x1"]), u)
	var y0 := AlpineTracks.safe_snow_y(float(r["x0"]), z0) + float(r["h"])
	var y1 := AlpineTracks.safe_snow_y(float(r["x1"]), z1) + float(r["h"])
	return Vector3(x, lerpf(y0, y1, u), clampf(z, z0, z1))


static func find_grind_rail(pos: Vector3) -> int:
	for i in range(RAILS.size()):
		var r: Dictionary = RAILS[i]
		var z0: float = r["z0"]
		var z1: float = r["z1"]
		if pos.z < z0 - 0.6 or pos.z > z1 - 0.8:
			continue
		var rp := rail_point_at(i, pos.z)
		var lat_tol := maxf(1.30, float(r["width"]) * 0.5 + 0.92)
		if absf(pos.x - rp.x) <= lat_tol and pos.y >= rp.y - 0.95 and pos.y <= rp.y + 1.45:
			return i
	return -1


# ---------- Gondola 1.2km 3-Station Elevated Cable Curve ----------

static func _ensure_gondola_waypoints() -> void:
	if not _gondola_waypoints.is_empty():
		return
	# 3 stations (0.0, 0.5, 1.0) + 12 elevated steel towers across the 1,224m span!
	var ts := [0.0, 0.03, 0.11, 0.20, 0.30, 0.40, 0.47, 0.50, 0.53, 0.60, 0.70, 0.80, 0.89, 0.97, 1.0]
	var y_low := AlpineTracks.BASE_Y + 5.65
	var y_mid := AlpineTracks.MID_STATION_Y + 5.65
	var y_top := AlpineTracks.SUMMIT_Y + 5.65
	for i in range(ts.size()):
		var t: float = ts[i]
		var xz := AlpineTracks.gondola_xz(t)
		var gy := AlpineTracks.terrain_y(xz.x, xz.y)
		var cy := 0.0
		var is_station := false
		if i == 0:
			cy = y_low; is_station = true
		elif i == 7:
			cy = y_mid; is_station = true
		elif i == 14:
			cy = y_top; is_station = true
		else:
			var lin_y := lerpf(y_low, y_mid, t / 0.5) if t < 0.5 else lerpf(y_mid, y_top, (t - 0.5) / 0.5)
			var is_portal := (i == 1 or i == 6 or i == 8 or i == 13)
			var min_lift := 12.2 if is_portal else 17.5
			cy = maxf(lin_y + (4.0 if is_portal else 7.0), gy + min_lift)
		_gondola_waypoints.append({"t": t, "pos": Vector3(xz.x, cy, xz.y), "gy": gy, "station": is_station})


static func get_gondola_cable_pos(t: float) -> Vector3:
	_ensure_gondola_waypoints()
	var ct := clampf(t, 0.0, 1.0)
	for i in range(_gondola_waypoints.size() - 1):
		var a: Dictionary = _gondola_waypoints[i]
		var b: Dictionary = _gondola_waypoints[i + 1]
		var ta: float = a["t"]
		var tb: float = b["t"]
		if ct <= tb or i == _gondola_waypoints.size() - 2:
			var u := clampf((ct - ta) / maxf(0.0001, tb - ta), 0.0, 1.0)
			var pa: Vector3 = a["pos"]
			var pb: Vector3 = b["pos"]
			var sag := 0.0
			if not (bool(a["station"]) and bool(b["station"])):
				sag = sin(u * PI) * 0.30
			return pa.lerp(pb, u) - Vector3(0.0, sag, 0.0)
	return (_gondola_waypoints[0]["pos"] as Vector3)


# ---------- 1. Build West Mega Terrain Park (2 Superpipes, 8 Rails/Boxes & 6-Tier Super Big Air) ----------

static func _build_halfpipe_decor(park: Node3D, z_start: float, z_end: float, accent_a: Material, accent_b: Material, banner_m: Material, dark_steel: Material, glow_m: Material, lantern_lights: Array[OmniLight3D]) -> void:
	var hp_segs := 24
	for si in range(hp_segs):
		var z0 := lerpf(z_start + 12.0, z_end - 12.0, float(si) / float(hp_segs))
		var z1 := lerpf(z_start + 12.0, z_end - 12.0, float(si + 1) / float(hp_segs))
		var zm := (z0 + z1) * 0.5
		for side: float in [-1.0, 1.0]:
			var lx := AlpineTracks.PARK_X + side * (AlpineTracks.HP_LIP_X_OFF + 0.35)
			var y0 := AlpineTracks.safe_snow_y(lx, z0)
			var y1 := AlpineTracks.safe_snow_y(lx, z1)
			var ym := (y0 + y1) * 0.5
			var pitch := rad_to_deg(atan2(y0 - y1, z1 - z0))
			AlpineTracks.box(park, Vector3(0.45, 0.10, maxf(0.2, (z1 - z0) - 0.03)), Vector3(lx, ym + 0.06, zm), accent_a if si % 2 == 0 else accent_b, Vector3(pitch, 0.0, 0.0), false)
			var fx := AlpineTracks.PARK_X + side * (AlpineTracks.HP_LIP_X_OFF + 1.55)
			var fy := AlpineTracks.safe_snow_y(fx, zm)
			AlpineTracks.box(park, Vector3(0.10, 0.92, (z1 - z0) - 0.25), Vector3(fx, fy + 0.54, zm), banner_m if si % 2 == 0 else accent_b, Vector3(pitch, 0.0, 0.0), false)
			AlpineTracks.add_box_collider(fx, zm, 0.16, (z1 - z0) * 0.5, fy - 0.5, fy + 1.15, 0.0, "net")
		if si % 5 == 1:
			for side: float in [-1.0, 1.0]:
				var mx := AlpineTracks.PARK_X + side * (AlpineTracks.HP_LIP_X_OFF + 2.2)
				var my := AlpineTracks.safe_snow_y(mx, zm)
				AlpineTracks.cyl(park, 0.12, 0.16, 7.8, Vector3(mx, my + 3.9, zm), dark_steel, 8, Vector3.ZERO, false)
				AlpineTracks.add_cyl_collider(mx, zm, 0.22, my - 0.5, my + 8.0, "pillar")
				AlpineTracks.box(park, Vector3(0.55, 0.42, 1.35), Vector3(mx - side * 0.35, my + 7.6, zm), glow_m, Vector3(0.0, 0.0, side * 24.0), false)
				var fl := OmniLight3D.new()
				fl.position = Vector3(mx - side * 1.4, my + 7.2, zm)
				fl.light_color = Color(0.86, 0.94, 1.0)
				fl.light_energy = 2.4
				fl.omni_range = 24.0
				park.add_child(fl)
				lantern_lights.append(fl)


static func build_terrain_park(parent: Node3D, lantern_lights: Array[OmniLight3D]) -> void:
	var park := Node3D.new()
	park.name = "WestTerrainPark"
	parent.add_child(park)

	var wood_m := AlpineTracks.mat(Color(0.44, 0.28, 0.16), 0.74)
	var steel_m := AlpineTracks.mat(Color(0.76, 0.80, 0.86), 0.22, 0.88)
	var dark_steel := AlpineTracks.mat(Color(0.22, 0.25, 0.30), 0.45, 0.78)
	var orange_m := AlpineTracks.mat(Color(0.96, 0.48, 0.12), 0.36)
	var cyan_m := AlpineTracks.mat(Color(0.20, 0.78, 0.98), 0.28, 0.12, Color(0.18, 0.72, 0.96), 0.55)
	var magenta_m := AlpineTracks.mat(Color(0.94, 0.30, 0.72), 0.28, 0.12, Color(0.92, 0.26, 0.70), 0.55)
	var red_m := AlpineTracks.mat(Color(0.90, 0.20, 0.20), 0.36)
	var banner_m := AlpineTracks.mat(Color(0.12, 0.18, 0.28), 0.55)
	var glow_m := AlpineTracks.mat(Color(0.96, 0.94, 1.0), 0.16, 0.0, Color(0.84, 0.94, 1.0), 2.4)

	# Terrain Park Entrance Arch (z = 76.0) + Lower Pro Park Arch (z = 625.0)
	for ainfo in [
		{"z": 76.0,  "txt": "TERRAIN PARK · 1200m 极限单板公园 · 上段超级U型池", "col": orange_m},
		{"z": 625.0, "txt": "PRO CANYON PARK · 下段极光U型池 & 终极6连跳台", "col": magenta_m},
	]:
		var ez: float = ainfo["z"]
		var ex := AlpineTracks.PARK_X
		var ey := AlpineTracks.terrain_y(ex, ez)
		for sx: float in [-7.8, 7.8]:
			var py := AlpineTracks.terrain_y(ex + sx, ez)
			AlpineTracks.cyl(park, 0.18, 0.20, 5.4, Vector3(ex + sx, py + 2.7, ez), dark_steel, 10)
			AlpineTracks.add_cyl_collider(ex + sx, ez, 0.28, py - 0.6, py + 5.5, "pillar")
		AlpineTracks.box(park, Vector3(16.6, 0.85, 0.34), Vector3(ex, ey + 5.0, ez), ainfo["col"])
		AlpineTracks.box(park, Vector3(15.8, 0.12, 0.38), Vector3(ex, ey + 4.54, ez), cyan_m, Vector3.ZERO, false)
		var p_lbl := Label3D.new()
		p_lbl.text = String(ainfo["txt"])
		p_lbl.position = Vector3(ex, ey + 5.02, ez - 0.22)
		p_lbl.rotation_degrees = Vector3(0, 180, 0)
		p_lbl.font_size = 36
		p_lbl.pixel_size = 0.009
		p_lbl.modulate = Color(1.0, 0.98, 0.92)
		park.add_child(p_lbl)

	# Twin Olympic Superpipes (170m Upper Pipe + 160m Lower Pro Pipe!)
	_build_halfpipe_decor(park, AlpineTracks.HP1_Z_START, AlpineTracks.HP1_Z_END, cyan_m, orange_m, banner_m, dark_steel, glow_m, lantern_lights)
	_build_halfpipe_decor(park, AlpineTracks.HP2_Z_START, AlpineTracks.HP2_Z_END, cyan_m, magenta_m, banner_m, dark_steel, glow_m, lantern_lights)

	# 8 Grind Rails & Funboxes across Upper & Lower Park Plazas
	for ri in range(RAILS.size()):
		var r: Dictionary = RAILS[ri]
		var z0: float = r["z0"]
		var z1: float = r["z1"]
		var p0 := rail_point_at(ri, z0)
		var p1 := rail_point_at(ri, z1)
		var mid := (p0 + p1) * 0.5
		var d := p1 - p0
		var r_len := d.length()
		var paint_m := AlpineTracks.mat(r["col"], 0.30, 0.65, (r["col"] as Color) * 0.45, 0.35)

		var entry_y := AlpineTracks.safe_snow_y(p0.x, z0 - 2.0)
		AlpineTracks.box(park, Vector3(float(r["width"]) + 0.9, 0.05, 0.42), Vector3(p0.x, entry_y + 0.04, z0 - 2.0), paint_m, Vector3.ZERO, false)

		if String(r["kind"]) == "box":
			var bx := AlpineTracks.box(park, Vector3(float(r["width"]), 0.14, r_len), mid - Vector3(0.0, 0.07, 0.0), steel_m)
			bx.look_at(p1 - Vector3(0.0, 0.07, 0.0), Vector3.UP)
			var sk_h := float(r["h"]) + 0.26
			var sk_y := 0.14 + sk_h * 0.5
			var skirt := AlpineTracks.box(park, Vector3(float(r["width"]) - 0.08, sk_h, r_len - 0.15), mid - Vector3(0.0, sk_y, 0.0), paint_m)
			skirt.look_at(p1 - Vector3(0.0, sk_y, 0.0), Vector3.UP)
			var cope := AlpineTracks.box(park, Vector3(0.14, 0.04, r_len + 0.02), mid + Vector3(0.0, 0.02, 0.0), steel_m, Vector3.ZERO, false)
			cope.look_at(p1 + Vector3(0.0, 0.02, 0.0), Vector3.UP)
		else:
			for ox: float in [-0.11, 0.11]:
				var bar := AlpineTracks.cyl(park, 0.048, 0.048, r_len, mid + Vector3(ox, -0.02, 0.0), steel_m, 10)
				bar.look_at(p1 + Vector3(ox, -0.02, 0.0), Vector3.UP)
				bar.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			var spine := AlpineTracks.box(park, Vector3(0.28, 0.08, r_len - 0.1), mid - Vector3(0.0, 0.09, 0.0), paint_m)
			spine.look_at(p1 - Vector3(0.0, 0.09, 0.0), Vector3.UP)
			for li in range(6):
				var lz := lerpf(z0 + 0.7, z1 - 0.7, float(li) / 5.0)
				var lp := rail_point_at(ri, lz)
				var gy := AlpineTracks.terrain_y(lp.x, lz)
				var leg_h := maxf(0.4, lp.y - gy + 0.15)
				AlpineTracks.box(park, Vector3(0.14, leg_h, 0.14), Vector3(lp.x, gy + leg_h * 0.5 - 0.12, lz), paint_m)
				AlpineTracks.box(park, Vector3(0.66, 0.08, 0.24), Vector3(lp.x, gy + 0.02, lz), dark_steel, Vector3.ZERO, false)

		var tag_p := Vector3(p0.x + float(r["width"]) * 0.5 + 1.4, AlpineTracks.safe_snow_y(p0.x + float(r["width"]) * 0.5 + 1.4, z0), z0)
		AlpineTracks.cyl(park, 0.06, 0.07, 1.9, tag_p + Vector3(0, 0.95, 0), dark_steel, 6, Vector3.ZERO, false)
		AlpineTracks.add_cyl_collider(tag_p.x, tag_p.z, 0.16, tag_p.y - 0.4, tag_p.y + 2.2, "pillar")
		var rlbl := Label3D.new()
		rlbl.text = String(r["name"])
		rlbl.position = tag_p + Vector3(0, 2.05, 0)
		rlbl.rotation_degrees = Vector3(0, 180, 0)
		rlbl.font_size = 28
		rlbl.pixel_size = 0.008
		rlbl.modulate = (r["col"] as Color).lightened(0.35)
		park.add_child(rlbl)

	# 6-Tier Super Big Air Jump Lines (Mid-Park Line A + Grand Finale Line B!)
	for ki in range(AlpineTracks.BIG_AIR_KICKERS.size()):
		var k: Dictionary = AlpineTracks.BIG_AIR_KICKERS[ki]
		var kx: float = k["x"]
		var kz: float = k["z"]
		var hw: float = k["half_w"]
		var kl: float = k["len"]
		var lip_z := kz + kl * 0.14
		var ly := AlpineTracks.safe_snow_y(kx, lip_z)
		var tier_col := red_m if (ki % 3 == 2) else (orange_m if (ki % 3 == 1) else cyan_m)
		var strip := AlpineTracks.box(park, Vector3(hw * 1.72, 0.06, 0.58), Vector3(kx, ly + 0.05, lip_z), tier_col, Vector3.ZERO, false)
		strip.basis = AlpineTracks.basis_from_normal(AlpineTracks.terrain_normal(kx, lip_z), 0.0)
		for side: float in [-1.0, 1.0]:
			var fx := kx + side * (hw + 1.2)
			var fy := AlpineTracks.safe_snow_y(fx, lip_z)
			AlpineTracks.cyl(park, 0.07, 0.09, 4.4, Vector3(fx, fy + 2.2, lip_z), dark_steel, 8, Vector3.ZERO, false)
			AlpineTracks.add_cyl_collider(fx, lip_z, 0.18, fy - 0.5, fy + 4.5, "pillar")
			AlpineTracks.box(park, Vector3(0.08, 1.40, 0.98), Vector3(fx, fy + 3.60, lip_z + 0.48), tier_col, Vector3.ZERO, false)
		var land_z := kz + kl * 0.56
		for side: float in [-1.0, 1.0]:
			var lx := kx + side * (hw + 1.4)
			var lgy := AlpineTracks.safe_snow_y(lx, land_z)
			AlpineTracks.cyl(park, 0.08, 0.10, 2.2, Vector3(lx, lgy + 1.1, land_z), wood_m, 8, Vector3.ZERO, false)
			AlpineTracks.add_cyl_collider(lx, land_z, 0.20, lgy - 0.5, lgy + 2.4, "pillar")
			AlpineTracks.box(park, Vector3(0.28, 0.28, 0.28), Vector3(lx, lgy + 2.25, land_z), cyan_m, Vector3.ZERO, false)
		var bl := Label3D.new()
		bl.text = String(k["label"])
		bl.position = Vector3(kx + hw + 2.6, AlpineTracks.safe_snow_y(kx + hw + 2.6, lip_z) + 3.5, lip_z)
		bl.rotation_degrees = Vector3(0, 180, 0)
		bl.font_size = 36
		bl.pixel_size = 0.009
		bl.modulate = Color(1.0, 0.92, 0.65)
		park.add_child(bl)


# ---------- 2. Build Expanded Alpine Base Village Plaza (at z = 1170..1224) ----------

static func build_base_village(parent: Node3D, interactables: Array[Dictionary], lantern_lights: Array[OmniLight3D]) -> Dictionary:
	var base := Node3D.new()
	base.name = "AlpineBaseVillage"
	parent.add_child(base)

	var by := AlpineTracks.BASE_Y
	var zb := AlpineTracks.SLOPE_Z_BOT
	var wood_m := AlpineTracks.mat(Color(0.46, 0.29, 0.16), 0.74)
	var dark_m := AlpineTracks.mat(Color(0.24, 0.16, 0.10), 0.72)
	var stone_m := AlpineTracks.mat(Color(0.40, 0.42, 0.46), 0.86)
	var red_m := AlpineTracks.mat(Color(0.84, 0.20, 0.18), 0.40)
	var cream_m := AlpineTracks.mat(Color(0.95, 0.93, 0.88), 0.56)
	var roof_m := AlpineTracks.mat(Color(0.18, 0.20, 0.24), 0.72)
	var snow_m := AlpineTracks.mat(Color(0.96, 0.98, 1.0), 0.56)
	var gold_m := AlpineTracks.mat(Color(0.96, 0.78, 0.30), 0.28, 0.60, Color(1.0, 0.78, 0.28), 0.45)
	var lamp_m := AlpineTracks.mat(Color(1.0, 0.86, 0.54), 0.18, 0.0, Color(1.0, 0.76, 0.34), 2.5)
	var steel_m := AlpineTracks.mat(Color(0.22, 0.25, 0.30), 0.48, 0.76)

	# A. Grand Finish Timing Arch (x = 0, z = FINISH_Z = 1174.0)
	var fz := FINISH_Z
	for side: float in [-8.0, 8.0]:
		AlpineTracks.cyl(base, 0.22, 0.26, 5.4, Vector3(side, by + 2.7, fz), wood_m, 10)
		AlpineTracks.cyl(base, 0.36, 0.42, 0.45, Vector3(side, by + 0.22, fz), stone_m, 10)
		AlpineTracks.add_cyl_collider(side, fz, 0.42, by - 0.5, by + 5.5, "pillar")
	AlpineTracks.box(base, Vector3(17.4, 0.92, 0.44), Vector3(0.0, by + 5.06, fz), red_m)
	AlpineTracks.box(base, Vector3(16.8, 0.12, 0.48), Vector3(0.0, by + 4.54, fz), gold_m, Vector3.ZERO, false)
	AlpineTracks.box(base, Vector3(17.6, 0.22, 0.62), Vector3(0.0, by + 5.62, fz), snow_m, Vector3.ZERO, false)
	var f_lbl := Label3D.new()
	f_lbl.text = "ALPINE 1200m · 终点计时拱门 FINISH"
	f_lbl.position = Vector3(0.0, by + 5.08, fz - 0.26)
	f_lbl.rotation_degrees = Vector3(0, 180, 0)
	f_lbl.font_size = 44
	f_lbl.pixel_size = 0.0085
	f_lbl.modulate = Color(1.0, 0.97, 0.88)
	base.add_child(f_lbl)
	for side_sgn: float in [-1.0, 1.0]:
		for bi in range(4):
			var bx := side_sgn * (9.8 + float(bi) * 1.65)
			var bmat := red_m if bi % 2 == 0 else cream_m
			AlpineTracks.cyl(base, 0.42, 0.42, 1.48, Vector3(bx, by + 0.44, fz + 2.4), bmat, 14, Vector3(0, 0, 90))
			AlpineTracks.cyl(base, 0.055, 0.055, 1.05, Vector3(bx, by + 0.52, fz + 2.95), steel_m, 8)
		AlpineTracks.add_box_collider(side_sgn * 12.28, fz + 2.55, 3.25, 0.56, by - 0.5, by + 1.05, 0.0, "net")

	# B. Live 3D Physical Wooden Scoreboard Pavilion
	var sb := Node3D.new()
	sb.position = SCOREBOARD_POS
	sb.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	base.add_child(sb)
	AlpineTracks.add_box_collider(SCOREBOARD_POS.x, SCOREBOARD_POS.z, 2.95, 0.55, by - 0.5, by + 4.4, deg_to_rad(-14.0), "building")
	for sx: float in [-2.6, 2.6]:
		AlpineTracks.cyl(sb, 0.14, 0.16, 4.1, Vector3(sx, 2.05, 0.0), wood_m, 10)
	AlpineTracks.box(sb, Vector3(5.6, 2.65, 0.24), Vector3(0.0, 2.45, 0.0), AlpineTracks.mat(Color(0.08, 0.11, 0.16), 0.65))
	AlpineTracks.box(sb, Vector3(5.85, 0.20, 0.34), Vector3(0.0, 3.82, 0.0), wood_m)
	AlpineTracks.box(sb, Vector3(5.85, 0.20, 0.34), Vector3(0.0, 1.08, 0.0), wood_m)
	AlpineTracks.box(sb, Vector3(6.2, 0.22, 1.05), Vector3(0.0, 4.12, 0.0), roof_m)
	AlpineTracks.box(sb, Vector3(6.3, 0.18, 1.12), Vector3(0.0, 4.30, 0.0), snow_m, Vector3.ZERO, false)
	var sb_title := Label3D.new()
	sb_title.text = "云巅 1200m 大雪场 · 实时成绩榜"
	sb_title.position = Vector3(0.0, 3.35, -0.20)
	sb_title.rotation_degrees = Vector3(0, 180, 0)
	sb_title.font_size = 34
	sb_title.pixel_size = 0.0085
	sb_title.outline_size = 6
	sb_title.modulate = Color(1.0, 0.88, 0.44)
	sb.add_child(sb_title)
	var sb_body := Label3D.new()
	sb_body.text = "本趟用时：--.-s   旗门：0 / 54\n特技总分：0 pts   评级：--\n路线探索：0 / 3"
	sb_body.position = Vector3(0.0, 2.25, -0.20)
	sb_body.rotation_degrees = Vector3(0, 180, 0)
	sb_body.font_size = 28
	sb_body.pixel_size = 0.0085
	sb_body.outline_size = 5
	sb_body.modulate = Color(0.94, 0.98, 1.0)
	sb.add_child(sb_body)
	var sbl := OmniLight3D.new()
	sbl.position = Vector3(0.0, 3.6, -1.2)
	sbl.light_color = Color(1.0, 0.84, 0.52)
	sbl.light_energy = 1.6
	sbl.omni_range = 8.0
	sb.add_child(sbl)
	lantern_lights.append(sbl)

	# C. Warm Alpine Base Chalet Outpost (暖炉木屋驿站)
	var ch := Node3D.new()
	ch.position = BASE_CHALET_CENTER
	ch.rotation_degrees = Vector3(0.0, 18.0, 0.0)
	base.add_child(ch)
	AlpineTracks.add_box_collider(BASE_CHALET_CENTER.x, BASE_CHALET_CENTER.z, 4.45, 3.45, by - 0.5, by + 6.4, deg_to_rad(18.0), "building")
	AlpineTracks.box(ch, Vector3(8.8, 0.42, 6.8), Vector3(0.0, 0.21, 0.0), stone_m)
	AlpineTracks.box(ch, Vector3(8.2, 3.4, 6.2), Vector3(0.0, 2.1, 0.0), wood_m)
	for side: float in [-1.0, 1.0]:
		var rp := AlpineTracks.box(ch, Vector3(5.45, 0.24, 7.6), Vector3(side * 2.28, 4.95, 0.0), roof_m, Vector3(0, 0, -side * 32.0))
		AlpineTracks.box(rp, Vector3(5.52, 0.24, 7.64), Vector3(0, 0.25, 0), snow_m, Vector3.ZERO, false)
	AlpineTracks.box(ch, Vector3(0.46, 0.34, 7.72), Vector3(0.0, 6.46, 0.0), dark_m)
	AlpineTracks.box(ch, Vector3(0.56, 0.22, 7.80), Vector3(0.0, 6.72, 0.0), snow_m, Vector3.ZERO, false)
	var win_glow := AlpineTracks.mat(Color(1.0, 0.84, 0.52), 0.16, 0.0, Color(1.0, 0.72, 0.30), 1.65)
	for wx: float in [-2.2, 2.2]:
		AlpineTracks.box(ch, Vector3(1.85, 1.45, 0.08), Vector3(wx, 2.15, -3.16), win_glow, Vector3.ZERO, false)
		AlpineTracks.box(ch, Vector3(2.04, 0.12, 0.14), Vector3(wx, 2.90, -3.17), dark_m)
		AlpineTracks.box(ch, Vector3(2.04, 0.12, 0.16), Vector3(wx, 1.40, -3.17), dark_m)
		AlpineTracks.box(ch, Vector3(0.08, 1.50, 0.14), Vector3(wx, 2.15, -3.18), dark_m)
	AlpineTracks.box(ch, Vector3(1.55, 2.45, 0.10), Vector3(0.0, 1.64, -3.14), dark_m)
	AlpineTracks.box(ch, Vector3(8.6, 0.16, 2.0), Vector3(0.0, 3.55, -3.95), roof_m, Vector3(12, 0, 0))
	AlpineTracks.box(ch, Vector3(8.7, 0.14, 2.05), Vector3(0.0, 3.69, -3.95), snow_m, Vector3(12, 0, 0), false)
	AlpineTracks.box(ch, Vector3(0.85, 6.4, 0.85), Vector3(-2.8, 3.6, 1.8), stone_m)
	var ch_lbl := Label3D.new()
	ch_lbl.text = "山脚暖炉木屋驿站 · ALPINE LODGE"
	ch_lbl.position = Vector3(0.0, 3.92, -3.92)
	ch_lbl.rotation_degrees = Vector3(0, 180, 0)
	ch_lbl.font_size = 30
	ch_lbl.pixel_size = 0.008
	ch_lbl.modulate = Color(1.0, 0.95, 0.82)
	ch.add_child(ch_lbl)
	var chl := OmniLight3D.new()
	chl.position = Vector3(0.0, 3.1, -4.4)
	chl.light_color = Color(1.0, 0.78, 0.44)
	chl.light_energy = 2.4
	chl.omni_range = 14.0
	ch.add_child(chl)
	lantern_lights.append(chl)
	interactables.append({
		"type": "cocoa",
		"pos": BASE_CHALET_CENTER + Vector3(1.2, 0.0, -4.2),
		"radius": 2.6,
		"label": "在山脚驿站领一杯热可可（F 慢饮）",
	})

	# D. Outdoor Stone Campfire Lounge + 3 Ergonomic Slatted Timber Benches
	var cf := Node3D.new()
	cf.position = CAMPFIRE_POS
	base.add_child(cf)
	AlpineTracks.add_cyl_collider(CAMPFIRE_POS.x, CAMPFIRE_POS.z, 1.15, by - 0.5, by + 1.8, "rock")
	for ri in range(12):
		var a := float(ri) * TAU / 12.0
		AlpineTracks.sphere(cf, 0.24, Vector3(cos(a) * 0.95, 0.14, sin(a) * 0.95), stone_m, Vector3(1.2, 0.7, 1.1), 8, false)
	for li in range(4):
		var a := float(li) * TAU / 4.0 + 0.3
		AlpineTracks.cyl(cf, 0.075, 0.09, 0.92, Vector3(cos(a) * 0.22, 0.20, sin(a) * 0.22), dark_m, 7, Vector3(76, rad_to_deg(a), 0))
	var camp_flames := Node3D.new()
	camp_flames.position = Vector3(0.0, 0.32, 0.0)
	cf.add_child(camp_flames)
	for fi in range(3):
		AlpineTracks.cyl(camp_flames, 0.02, 0.22 - fi * 0.03, 0.72 - fi * 0.10, Vector3((fi - 1) * 0.12, 0.28, (1 - fi) * 0.08),
			AlpineTracks.mat(Color(1.0, 0.56 + fi * 0.14, 0.14), 0.2, 0.0, Color(1.0, 0.50, 0.12), 3.6), 9, Vector3.ZERO, false)
	var camp_light := OmniLight3D.new()
	camp_light.position = Vector3(0.0, 1.15, 0.0)
	camp_light.light_color = Color(1.0, 0.62, 0.24)
	camp_light.light_energy = 3.2
	camp_light.omni_range = 15.0
	cf.add_child(camp_light)
	lantern_lights.append(camp_light)

	for bi in range(3):
		var ang := deg_to_rad(-40.0 + float(bi) * 110.0)
		var bpos := CAMPFIRE_POS + Vector3(cos(ang) * 3.2, 0.0, sin(ang) * 3.2)
		var byaw := atan2(CAMPFIRE_POS.x - bpos.x, CAMPFIRE_POS.z - bpos.z)
		var bn := Node3D.new()
		bn.position = bpos
		bn.rotation = Vector3(0.0, byaw, 0.0)
		base.add_child(bn)
		for lx: float in [-0.78, 0.78]:
			AlpineTracks.box(bn, Vector3(0.10, 0.41, 0.44), Vector3(lx, 0.205, 0.0), steel_m)
		for si in range(3):
			AlpineTracks.box(bn, Vector3(1.88, 0.06, 0.14), Vector3(0, 0.42, -0.15 + float(si) * 0.155), wood_m)
		for lx: float in [-0.78, 0.78]:
			AlpineTracks.box(bn, Vector3(0.08, 0.44, 0.07), Vector3(lx, 0.62, -0.25), steel_m, Vector3(-12, 0, 0))
		AlpineTracks.box(bn, Vector3(1.88, 0.32, 0.07), Vector3(0, 0.72, -0.27), wood_m, Vector3(-12, 0, 0))
		var sit_fwd := Vector3(sin(byaw), 0.0, cos(byaw)) * 0.05
		interactables.append({"type": "sit", "pos": bpos + sit_fwd, "yaw": byaw, "h": 0.45, "radius": 2.0, "label": "坐在营地篝火旁烤火歇脚"})

	# E. Fast-Return Express Lift Kiosk in open Base Plaza
	var fk := Node3D.new()
	fk.position = FAST_RETURN_POS
	fk.rotation_degrees = Vector3(0.0, 16.0, 0.0)
	base.add_child(fk)
	AlpineTracks.add_cyl_collider(FAST_RETURN_POS.x, FAST_RETURN_POS.z, 0.42, by - 0.5, by + 3.4, "pillar")
	AlpineTracks.cyl(fk, 0.14, 0.16, 2.8, Vector3(0.0, 1.4, 0.0), wood_m, 10)
	AlpineTracks.box(fk, Vector3(3.1, 1.24, 0.22), Vector3(0.0, 2.48, 0.0), AlpineTracks.mat(Color(0.12, 0.46, 0.78), 0.38, 0.12, Color(0.18, 0.56, 0.94), 0.32))
	AlpineTracks.box(fk, Vector3(3.26, 0.16, 0.38), Vector3(0.0, 3.16, 0.0), snow_m, Vector3.ZERO, false)
	var flbl := Label3D.new()
	flbl.text = "⚡ 快速传送回山顶\n一键重滑 (H)"
	flbl.position = Vector3(0.0, 2.48, -0.18)
	flbl.rotation_degrees = Vector3(0, 180, 0)
	flbl.font_size = 32
	flbl.pixel_size = 0.0085
	flbl.outline_size = 5
	flbl.modulate = Color(1.0, 0.98, 0.88)
	fk.add_child(flbl)
	interactables.append({
		"type": "summit_warp",
		"pos": FAST_RETURN_POS,
		"radius": 2.8,
		"label": "一键速返山顶出发台（直接再滑一趟！）",
	})

	# F. Smooth Rounded Alpine Streetlamp Posts around Base Plaza
	var lamp_positions := [
		Vector3(-9.2, by, zb + 14.0), Vector3(6.8, by, zb + 16.0),
		Vector3(-18.5, by, zb + 18.0), Vector3(8.5, by, zb + 32.0),
		Vector3(-4.5, by, zb + 38.0), Vector3(14.5, by, zb + 39.0),
	]
	for lp in lamp_positions:
		AlpineTracks.cyl(base, 0.075, 0.105, 3.4, lp + Vector3(0.0, 1.7, 0.0), steel_m, 10)
		AlpineTracks.cyl(base, 0.22, 0.28, 0.28, lp + Vector3(0.0, 0.14, 0.0), stone_m, 10)
		AlpineTracks.add_cyl_collider(lp.x, lp.z, 0.28, by - 0.5, by + 3.9, "pillar")
		AlpineTracks.sphere(base, 0.22, lp + Vector3(0.0, 3.52, 0.0), lamp_m, Vector3(1.0, 1.15, 1.0), 12, false)
		AlpineTracks.cyl(base, 0.06, 0.34, 0.16, lp + Vector3(0.0, 3.78, 0.0), dark_m, 10, Vector3.ZERO, false)
		var pl := OmniLight3D.new()
		pl.position = lp + Vector3(0.0, 3.45, 0.0)
		pl.light_color = Color(1.0, 0.82, 0.50)
		pl.light_energy = 1.8
		pl.omni_range = 13.5
		base.add_child(pl)
		lantern_lights.append(pl)

	# G. Frozen Alpine Ice Lake + Scenic Timber Boardwalk Pier
	var ice_mat := AlpineTracks.mat(Color(0.58, 0.84, 0.98), 0.06, 0.18, Color(0.24, 0.56, 0.82), 0.24, 0.88)
	var lake_disk := AlpineTracks.cyl(base, 1.0, 1.0, 0.08, Vector3(AlpineTracks.LAKE_CENTER.x, AlpineTracks.LAKE_ICE_Y - 0.04, AlpineTracks.LAKE_CENTER.y), ice_mat, 36, Vector3.ZERO, false)
	lake_disk.scale = Vector3(AlpineTracks.LAKE_RX, 1.0, AlpineTracks.LAKE_RZ)
	lake_disk.name = "FrozenAlpineLake"
	for bi in range(14):
		var a := lerpf(-0.45 * PI, 0.72 * PI, float(bi) / 13.0)
		var rx := AlpineTracks.LAKE_CENTER.x + cos(a) * (AlpineTracks.LAKE_RX + 0.5)
		var rz := AlpineTracks.LAKE_CENTER.y + sin(a) * (AlpineTracks.LAKE_RZ + 0.5)
		var rr := 0.75 + 0.35 * sin(float(bi) * 1.9)
		AlpineTracks.sphere(base, rr, Vector3(rx, by + rr * 0.18, rz), stone_m, Vector3(1.2, 0.65, 1.1), 10, false)
		AlpineTracks.sphere(base, rr * 0.76, Vector3(rx, by + rr * 0.52, rz), snow_m, Vector3(1.05, 0.28, 0.95), 8, false)
		AlpineTracks.add_cyl_collider(rx, rz, rr * 0.95, by - 0.5, by + rr * 0.9, "rock")
	var pier_y := by + 0.14
	AlpineTracks.box(base, Vector3(8.6, 0.14, 2.8), Vector3(14.0, pier_y - 0.07, PIER_Z), wood_m)
	for px: float in [10.4, 12.6, 15.0, 17.6]:
		for pz: float in [PIER_Z - 1.25, PIER_Z + 1.25]:
			AlpineTracks.cyl(base, 0.09, 0.10, 1.35, Vector3(px, pier_y + 0.42, pz), dark_m, 8)
	AlpineTracks.box(base, Vector3(8.2, 0.08, 0.10), Vector3(14.0, pier_y + 1.04, PIER_Z - 1.25), dark_m)
	AlpineTracks.box(base, Vector3(8.2, 0.08, 0.10), Vector3(14.0, pier_y + 1.04, PIER_Z + 1.25), dark_m)
	AlpineTracks.add_box_collider(14.0, PIER_Z - 1.25, 4.1, 0.14, pier_y - 0.4, pier_y + 1.3, 0.0, "rail")
	AlpineTracks.add_box_collider(14.0, PIER_Z + 1.25, 4.1, 0.14, pier_y - 0.4, pier_y + 1.3, 0.0, "rail")
	AlpineTracks.cyl(base, 0.08, 0.10, 2.1, Vector3(17.9, pier_y + 1.05, PIER_Z - 1.25), dark_m, 8)
	AlpineTracks.sphere(base, 0.16, Vector3(17.9, pier_y + 2.18, PIER_Z - 1.25), lamp_m, Vector3.ONE, 10, false)

	return {
		"scoreboard_lbl": sb_body,
		"camp_flames": camp_flames,
		"camp_light": camp_light,
	}


# ---------- 2b. Collectible Golden Alpine Stars across all 3 1,200m Routes ----------

static func _build_star_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var indices := PackedInt32Array()
	var pts := 5
	var r_out := 0.56
	var r_in := 0.24
	var depth := 0.16
	var ring: Array[Vector3] = []
	for i in range(pts * 2):
		var ang := -PI * 0.5 + float(i) * PI / float(pts)
		var r := r_out if (i % 2 == 0) else r_in
		ring.append(Vector3(cos(ang) * r, -sin(ang) * r, 0.0))
	var f_apex := Vector3(0.0, 0.0, depth)
	var b_apex := Vector3(0.0, 0.0, -depth)
	var n_pts := ring.size()
	for i in range(n_pts):
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % n_pts]
		# Front faceted wedge facing +Z
		var fn := (b - a).cross(f_apex - a).normalized()
		if fn.dot(Vector3.BACK) < 0.0: fn = -fn
		var fb := verts.size()
		verts.append(f_apex); verts.append(a); verts.append(b)
		norms.append(fn); norms.append(fn); norms.append(fn)
		if (b - f_apex).cross(a - f_apex).dot(fn) >= 0.0:
			indices.append(fb); indices.append(fb + 1); indices.append(fb + 2)
		else:
			indices.append(fb); indices.append(fb + 2); indices.append(fb + 1)
		# Back faceted wedge facing -Z
		var bn := (b - a).cross(b_apex - a).normalized()
		if bn.dot(Vector3.FORWARD) < 0.0: bn = -bn
		var bb := verts.size()
		verts.append(b_apex); verts.append(a); verts.append(b)
		norms.append(bn); norms.append(bn); norms.append(bn)
		if (b - b_apex).cross(a - b_apex).dot(bn) >= 0.0:
			indices.append(bb); indices.append(bb + 1); indices.append(bb + 2)
		else:
			indices.append(bb); indices.append(bb + 2); indices.append(bb + 1)
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts; arr[Mesh.ARRAY_NORMAL] = norms; arr[Mesh.ARRAY_INDEX] = indices
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


static func build_collectible_stars(parent: Node3D) -> Dictionary:
	var stars: Array[Dictionary] = []
	var push_star := func(pos: Vector3, route: String) -> void:
		stars.append({
			"pos": pos,
			"phase": float(stars.size()) * 0.58,
			"collected": false,
			"route": route,
		})

	# 1. Main Grand Super-Cruiser: flowing S-curve ribbons + mid-air kicker jump arcs!
	for gi in range(38):
		var gz := lerpf(-14.0, AlpineTracks.SLOPE_Z_BOT - 24.0, float(gi) / 37.0)
		var sway := sin(float(gi) * 0.62) * 3.8
		var gx := AlpineTracks.main_cx(gz) + sway
		push_star.call(Vector3(gx, AlpineTracks.safe_snow_y(gx, gz) + 1.18, gz), "main")
	for ki in [1, 3, 5, 7, 9]:
		var k: Dictionary = AlpineTracks.MAIN_KICKERS[ki]
		var kz: float = k["z"]
		var kl: float = k["len"]
		var kx: float = AlpineTracks.main_cx(kz) + float(k["dx"])
		for ai in range(3):
			var u := float(ai) / 2.0
			var az := kz + kl * (0.28 + u * 0.65)
			var arch := 1.45 + sin(u * PI) * 1.95
			push_star.call(Vector3(kx, AlpineTracks.safe_snow_y(kx, az) + arch, az), "main")

	# 2. East Backcountry Glade: powder curves, Ice Caves I & II crystal ribbons, Ravine Bridges I & II!
	for ei in range(26):
		var ez := lerpf(38.0, AlpineTracks.SLOPE_Z_BOT - 40.0, float(ei) / 25.0)
		var ex := AlpineTracks.east_cx(ez) + sin(float(ei) * 0.9) * 1.8
		var ey := AlpineTracks.bridge_deck_y(ex, ez)
		if ey < -9000.0:
			ey = AlpineTracks.safe_snow_y(ex, ez)
		push_star.call(Vector3(ex, ey + 1.20, ez), "east")
	for cz_pair in [[AlpineTracks.CAVE1_Z0 + 6.0, AlpineTracks.CAVE1_Z1 - 6.0], [AlpineTracks.CAVE2_Z0 + 6.0, AlpineTracks.CAVE2_Z1 - 6.0]]:
		for ci in range(4):
			var cz := lerpf(float(cz_pair[0]), float(cz_pair[1]), float(ci) / 3.0)
			var cx := AlpineTracks.east_cx(cz)
			push_star.call(Vector3(cx, AlpineTracks.safe_snow_y(cx, cz) + 1.25, cz), "east")
	for bz_pair in [[AlpineTracks.BRIDGE1_Z0 + 5.0, AlpineTracks.BRIDGE1_Z1 - 5.0], [AlpineTracks.BRIDGE2_Z0 + 5.0, AlpineTracks.BRIDGE2_Z1 - 5.0]]:
		for bi in range(3):
			var bz := lerpf(float(bz_pair[0]), float(bz_pair[1]), float(bi) / 2.0)
			var bx := AlpineTracks.east_cx((float(bz_pair[0]) + float(bz_pair[1])) * 0.5)
			var bdy := AlpineTracks.bridge_deck_y(bx, bz)
			push_star.call(Vector3(bx, (bdy if bdy > -9000.0 else AlpineTracks.safe_snow_y(bx, bz)) + 1.25, bz), "east")

	# 3. West Mega Terrain Park: Superpipe lip bonus stars, Rail arpeggio trails & Big Air sky arcs!
	for hp_pair in [[AlpineTracks.HP1_Z_START + 22.0, AlpineTracks.HP1_Z_END - 22.0], [AlpineTracks.HP2_Z_START + 20.0, AlpineTracks.HP2_Z_END - 20.0]]:
		for hi in range(6):
			var hz := lerpf(float(hp_pair[0]), float(hp_pair[1]), float(hi) / 5.0)
			var side := -1.0 if hi % 2 == 0 else 1.0
			var hx := AlpineTracks.PARK_X + side * (AlpineTracks.HP_FLAT_HW + AlpineTracks.HP_WALL_W * 0.62)
			push_star.call(Vector3(hx, AlpineTracks.safe_snow_y(hx, hz) + 1.45, hz), "west")
	for r_idx in [0, 1, 4, 7]:
		var r: Dictionary = RAILS[r_idx]
		for si in range(3):
			var sz := lerpf(float(r["z0"]) + 3.0, float(r["z1"]) - 3.0, float(si) / 2.0)
			var rp := rail_point_at(r_idx, sz)
			push_star.call(rp + Vector3(0.0, 1.15, 0.0), "west")
	for bi in [1, 2, 4, 5]:
		var k: Dictionary = AlpineTracks.BIG_AIR_KICKERS[bi]
		var kx: float = float(k["x"])
		var kz: float = float(k["z"])
		var kl: float = float(k["len"])
		for ai in range(3):
			var u := float(ai) / 2.0
			var az := kz + kl * (0.28 + u * 0.65)
			var arch := 1.75 + sin(u * PI) * 2.55
			push_star.call(Vector3(kx, AlpineTracks.safe_snow_y(kx, az) + arch, az), "west")

	# Rich saturated amber-gold so stars gleam unmistakably against bright daylight snow, ice caves & aurora nights!
	var star_m := AlpineTracks.mat(Color(1.0, 0.66, 0.04), 0.22, 0.62, Color(1.0, 0.52, 0.02), 1.02)
	star_m.rim_enabled = true
	star_m.rim = 0.48
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _build_star_mesh()
	mm.instance_count = stars.size()
	for i in range(stars.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, stars[i]["pos"] as Vector3))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "AlpineCollectibleStars"
	mmi.multimesh = mm
	mmi.material_override = star_m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)

	return {"stars": stars, "multimesh": mm}


# ---------- 3. Upgraded 1.2km 3-Station Panoramic Gondola System ----------

static func build_gondola_system(parent: Node3D, interactables: Array[Dictionary], gondolas: Array[Dictionary], bullwheels: Array[MeshInstance3D], lantern_lights: Array[OmniLight3D]) -> void:
	_gondola_waypoints.clear()
	_ensure_gondola_waypoints()
	var g_root := Node3D.new()
	g_root.name = "PanoramicGondolaSystem"
	parent.add_child(g_root)

	var steel_m := AlpineTracks.mat(Color(0.24, 0.28, 0.34), 0.44, 0.78)
	var red_m := AlpineTracks.mat(Color(0.80, 0.18, 0.16), 0.36, 0.22)
	var cream_m := AlpineTracks.mat(Color(0.96, 0.94, 0.88), 0.42)
	var wood_m := AlpineTracks.mat(Color(0.46, 0.30, 0.18), 0.74)
	var glass_m := AlpineTracks.mat(Color(0.76, 0.92, 1.0), 0.08, 0.12, Color.BLACK, 0.0, 0.26)
	var glow_m := AlpineTracks.mat(Color(1.0, 0.84, 0.56), 0.20, 0.0, Color(1.0, 0.76, 0.40), 1.9)
	var conc_m := AlpineTracks.mat(Color(0.44, 0.45, 0.48), 0.84)
	var snow_m := AlpineTracks.mat(Color(0.95, 0.97, 1.0), 0.56)

	var stations := [
		{"xz": AlpineTracks.GONDOLA_LOW_XZ, "y": AlpineTracks.BASE_Y,        "label": "山脚营地缆车站", "kind": "low", "prompt": "乘全景缆车直上云巅山顶！"},
		{"xz": AlpineTracks.GONDOLA_MID_XZ, "y": AlpineTracks.MID_STATION_Y, "label": "半程观景换乘站 (600m)", "kind": "mid", "prompt": "从半程换乘站乘缆车直达山顶！"},
		{"xz": AlpineTracks.GONDOLA_TOP_XZ, "y": AlpineTracks.SUMMIT_Y,      "label": "云巅营地缆车站", "kind": "top", "prompt": "乘全景缆车俯瞰 1200m 雪谷下山"},
	]
	for st_info in stations:
		var sxz: Vector2 = st_info["xz"]
		var sy: float = st_info["y"]
		var skind := String(st_info["kind"])
		var st := Node3D.new()
		st.position = Vector3(sxz.x, sy, sxz.y)
		g_root.add_child(st)
		AlpineTracks.box(st, Vector3(8.0, 0.24, 8.6), Vector3(0.0, 0.12, 0.0), conc_m)
		AlpineTracks.box(st, Vector3(8.2, 1.8, 8.8), Vector3(0.0, -0.90, 0.0), conc_m)
		for px: float in [-3.6, 3.6]:
			for pz: float in [-3.8, 3.8]:
				AlpineTracks.box(st, Vector3(0.26, 6.7, 0.26), Vector3(px, 3.59, pz), wood_m)
				AlpineTracks.add_box_collider(sxz.x + px, sxz.y + pz, 0.22, 0.22, sy - 0.5, sy + 7.2, 0.0, "pillar")
		AlpineTracks.box(st, Vector3(8.8, 0.30, 9.2), Vector3(0.0, 6.98, 0.0), red_m)
		AlpineTracks.box(st, Vector3(8.9, 0.20, 9.3), Vector3(0.0, 7.22, 0.0), snow_m, Vector3.ZERO, false)
		var l := OmniLight3D.new()
		l.position = Vector3(0.0, 6.0, 0.0)
		l.light_color = Color(1.0, 0.82, 0.52)
		l.light_energy = 2.0
		l.omni_range = 13.0
		st.add_child(l)
		lantern_lights.append(l)
		var bw := AlpineTracks.cyl(st, 1.55, 1.55, 0.26, Vector3(0.0, 5.65, 0.0), steel_m, 18)
		bullwheels.append(bw)
		var sign_l := Label3D.new()
		sign_l.text = String(st_info["label"])
		sign_l.position = Vector3(0.0, 6.98, 4.78 if skind == "low" else -4.78)
		if skind != "low":
			sign_l.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		sign_l.font_size = 38
		sign_l.pixel_size = 0.009
		sign_l.outline_size = 6
		sign_l.modulate = Color(1.0, 0.97, 0.88)
		st.add_child(sign_l)
		var ring_m := AlpineTracks.mat(Color(0.98, 0.84, 0.34), 0.22, 0.15, Color(1.0, 0.80, 0.28), 1.45, 0.78)
		var b_torus := TorusMesh.new(); b_torus.inner_radius = 1.45; b_torus.outer_radius = 1.62; b_torus.rings = 28
		var rmi := MeshInstance3D.new(); rmi.mesh = b_torus; rmi.material_override = ring_m
		rmi.position = Vector3(0.0, 0.27, 0.0); rmi.scale = Vector3(1.0, 0.22, 1.0)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st.add_child(rmi)
		var b_totem := Node3D.new()
		b_totem.position = Vector3(4.55, 0.0, -2.0 if skind == "low" else 2.0)
		b_totem.rotation_degrees = Vector3(0.0, 58.0 if skind == "low" else 122.0, 0.0)
		st.add_child(b_totem)
		AlpineTracks.cyl(b_totem, 0.08, 0.10, 2.35, Vector3(0, 1.18, 0), wood_m, 8)
		AlpineTracks.box(b_totem, Vector3(2.55, 0.96, 0.16), Vector3(0, 2.08, 0), red_m)
		AlpineTracks.add_cyl_collider(sxz.x + b_totem.position.x, sxz.y + b_totem.position.z, 0.26, sy - 0.5, sy + 2.8, "pillar")
		var blbl := Label3D.new()
		blbl.text = "🚡 缆车上车点\n走上站台按 E 上山" if skind != "top" else "🚡 缆车上车点\n走上站台按 E 下山"
		blbl.position = Vector3(0, 2.08, 0.14)
		blbl.font_size = 28; blbl.pixel_size = 0.0075; blbl.outline_size = 5
		blbl.modulate = Color(1.0, 0.97, 0.88)
		b_totem.add_child(blbl)
		var blbl_back := blbl.duplicate() as Label3D
		blbl_back.position = Vector3(0, 2.08, -0.14); blbl_back.rotation_degrees = Vector3(0, 180, 0)
		b_totem.add_child(blbl_back)
		interactables.append({
			"type": "gondola_board",
			"pos": Vector3(sxz.x, sy + 0.24, sxz.y),
			"radius": 7.2,
			"station": skind,
			"label": String(st_info["prompt"]),
		})

	# Dual steel track & haul cables across all 15 waypoints (1,224m full line!)
	for i in range(_gondola_waypoints.size() - 1):
		var pa: Vector3 = _gondola_waypoints[i]["pos"]
		var pb: Vector3 = _gondola_waypoints[i + 1]["pos"]
		for ox: float in [-1.55, 1.55]:
			var a := pa + Vector3(ox, 0.0, 0.0)
			var b := pb + Vector3(ox, 0.0, 0.0)
			var cab := AlpineTracks.cyl(g_root, 0.056, 0.056, a.distance_to(b), (a + b) * 0.5, steel_m, 8, Vector3.ZERO, false)
			cab.look_at(b, Vector3.UP)
			cab.rotate_object_local(Vector3.RIGHT, PI * 0.5)

	# 12 Tall Steel Lattice Support Towers at non-station waypoints
	for i in range(_gondola_waypoints.size()):
		var wp: Dictionary = _gondola_waypoints[i]
		if bool(wp["station"]):
			continue
		var cp: Vector3 = wp["pos"]
		var gy: float = wp["gy"]
		var h := maxf(10.5, cp.y - gy + 0.65)
		var tw := Node3D.new()
		tw.position = Vector3(cp.x, gy - 0.5, cp.z)
		g_root.add_child(tw)
		AlpineTracks.add_box_collider(cp.x, cp.z, 1.02, 0.30, gy - 0.6, cp.y + 0.5, 0.0, "pillar")
		for sx: float in [-0.78, 0.78]:
			AlpineTracks.box(tw, Vector3(0.26, h + 0.5, 0.26), Vector3(sx, h * 0.5, 0.0), steel_m)
		for bi in range(3):
			var bh := h * (0.24 + float(bi) * 0.26)
			AlpineTracks.box(tw, Vector3(1.65, 0.14, 0.16), Vector3(0.0, bh, 0.0), steel_m, Vector3.ZERO, false)
		AlpineTracks.box(tw, Vector3(4.8, 0.34, 0.42), Vector3(0.0, h - 0.15, 0.0), red_m)
		for ox: float in [-1.55, 1.55]:
			AlpineTracks.cyl(tw, 0.32, 0.32, 0.18, Vector3(ox, h + 0.05, 0.0), steel_m, 10, Vector3(0, 0, 90), false)

	# 8 Glass Panoramic Gondola Cabins spaced cleanly along the 1.2km dual lines!
	for gi in range(8):
		var ox := -1.55 if (gi % 2 == 0) else 1.55
		var phase := float(gi / 2) * 0.25
		var g := Node3D.new()
		g_root.add_child(g)
		AlpineTracks.box(g, Vector3(0.10, 1.45, 0.10), Vector3(0, 1.85, 0), steel_m)
		AlpineTracks.box(g, Vector3(0.42, 0.16, 0.85), Vector3(0, 2.52, 0), steel_m)
		AlpineTracks.box(g, Vector3(1.96, 0.14, 1.96), Vector3(0, -0.78, 0), steel_m)
		AlpineTracks.box(g, Vector3(1.96, 0.42, 1.96), Vector3(0, -0.50, 0), red_m)
		AlpineTracks.box(g, Vector3(2.04, 0.16, 2.04), Vector3(0, 1.18, 0), cream_m)
		AlpineTracks.box(g, Vector3(1.88, 1.48, 1.88), Vector3(0, 0.38, 0), glass_m, Vector3.ZERO, false)
		for cx: float in [-0.90, 0.90]:
			for cz: float in [-0.90, 0.90]:
				AlpineTracks.box(g, Vector3(0.08, 1.62, 0.08), Vector3(cx, 0.38, cz), red_m)
		AlpineTracks.box(g, Vector3(1.56, 0.10, 0.42), Vector3(0, -0.18, -0.58), wood_m)
		AlpineTracks.box(g, Vector3(1.56, 0.10, 0.42), Vector3(0, -0.18,  0.58), wood_m)
		AlpineTracks.cyl(g, 0.16, 0.16, 0.08, Vector3(0, 1.06, 0), glow_m, 10, Vector3.ZERO, false)
		var gl := OmniLight3D.new()
		gl.position = Vector3(0, 0.85, 0)
		gl.light_color = Color(1.0, 0.84, 0.56)
		gl.light_energy = 1.4
		gl.omni_range = 6.5
		g.add_child(gl)
		gondolas.append({"node": g, "ox": ox, "dir_sign": (1 if gi % 2 == 0 else -1), "phase": phase})
