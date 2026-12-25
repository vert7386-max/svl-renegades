class_name AlpineTracks
extends RefCounted

# Modular Alpine Mega-Resort Geography, Shared Analytic Heightfield & Terrain/Route Builder
# Powers the 1,200m (210m vertical drop) 3-route branching Alpine ski resort:
#   1. Main Route: Grand Super-Cruiser (32m-42m wide multi-turn S-curve, 54 slalom gates, 10 kickers, 3 timber galleries)
#   2. East Route: Backcountry Glade & Glacier Canyon (deep powder moguls, 2 luminous ice caves, 2 ravine timber bridges)
#   3. West Route: Mega Terrain Park (2 Olympic Superpipes, 8 Grind Rails/Funboxes, 6-Tier Super Big Air lines)

const SUMMIT_Y := 18.0
const BASE_Y := -192.0
const SLOPE_Z_TOP := -30.0
const SLOPE_Z_BOT := 1170.0 # Full 1,200m epic downhill descent!

const CABIN_1F_Y := 18.20
const CABIN_2F_Y := 21.80
const CABIN_MIN := Vector2(0.5, -51.5)
const CABIN_MAX := Vector2(12.5, -40.5)
const ONSEN_CENTER := Vector2(18.5, -44.0)
const ONSEN_R := 3.65
const ONSEN_WATER_Y := 17.88
const ONSEN_FLOOR_Y := 17.22

# Gondola 3-station straight-line horizontal path: Upper (-17.5, -40) -> Mid (-21.5, 572) -> Lower (-25.5, 1184)
const GONDOLA_TOP_XZ := Vector2(-17.5, -40.0)
const GONDOLA_MID_XZ := Vector2(-21.5, 572.0)
const GONDOLA_LOW_XZ := Vector2(-25.5, 1184.0)
const MID_STATION_Y := -87.4

# Frozen Alpine Ice Lake at Base Village (East-Southeast of Finish Plaza)
const LAKE_CENTER := Vector2(24.0, SLOPE_Z_BOT + 28.0)
const LAKE_RX := 15.5
const LAKE_RZ := 12.5
const LAKE_ICE_Y := BASE_Y - 0.06

# Terrain grid bounds (shared by mesh builder & exact triangle floor query — 1.20m x 1.67m crisp resolution!)
const GRID_X0 := -88.0
const GRID_X1 := 94.0
const GRID_Z0 := -64.0
const GRID_Z1 := 1236.0
const GRID_NX := 148
const GRID_NZ := 780

# West Terrain Park: Twin Olympic Superpipes (Halfpipe I & II) + Rails + 6-Tier Big Air!
const PARK_X := -46.0
const HP1_Z_START := 90.0
const HP1_Z_END := 260.0
const HP2_Z_START := 635.0
const HP2_Z_END := 795.0
# Keep backwards-compatible aliases pointing to Superpipe I
const HP_Z_START := HP1_Z_START
const HP_Z_END := HP1_Z_END
const HP_FLAT_HW := 3.2
const HP_WALL_W := 8.5
const HP_LIP_X_OFF := 11.7 # HP_FLAT_HW + HP_WALL_W

# Main Route 10 smooth cosine kickers rhythm-spaced down the 1,200m Grand Super-Cruiser
const MAIN_KICKERS := [
	{"z":   78.0, "dx":  5.4, "half_w": 3.2, "len": 12.5, "h": 0.95, "vy": 7.0, "big": false},
	{"z":  202.0, "dx": -5.8, "half_w": 3.3, "len": 13.0, "h": 1.02, "vy": 7.4, "big": false},
	{"z":  318.0, "dx":  5.6, "half_w": 3.3, "len": 13.5, "h": 1.06, "vy": 7.5, "big": false},
	{"z":  448.0, "dx": -5.4, "half_w": 3.4, "len": 14.0, "h": 1.12, "vy": 7.8, "big": false},
	{"z":  564.0, "dx":  0.0, "half_w": 4.2, "len": 15.0, "h": 1.20, "vy": 8.2, "big": false},
	{"z":  686.0, "dx": -5.6, "half_w": 3.4, "len": 14.0, "h": 1.14, "vy": 7.9, "big": false},
	{"z":  806.0, "dx":  5.8, "half_w": 3.5, "len": 14.5, "h": 1.18, "vy": 8.0, "big": false},
	{"z":  918.0, "dx": -5.2, "half_w": 3.5, "len": 14.5, "h": 1.16, "vy": 8.0, "big": false},
	{"z": 1024.0, "dx":  5.0, "half_w": 3.6, "len": 15.0, "h": 1.24, "vy": 8.3, "big": false},
	{"z": 1114.0, "dx":  0.0, "half_w": 4.5, "len": 16.0, "h": 1.32, "vy": 8.6, "big": false},
]

# West Terrain Park 6-Tier Super Big Air Jump Lines (Mid-Park Line A + Grand Finale Line B!)
const BIG_AIR_KICKERS := [
	{"z":  448.0, "x": PARK_X, "half_w": 4.8, "len": 19.5, "h": 1.55, "vy":  8.8, "big": true, "label": "BIG AIR I"},
	{"z":  508.0, "x": PARK_X, "half_w": 5.2, "len": 22.5, "h": 1.95, "vy":  9.9, "big": true, "label": "BIG AIR II"},
	{"z":  572.0, "x": PARK_X, "half_w": 5.6, "len": 25.5, "h": 2.35, "vy": 11.0, "big": true, "label": "BIG AIR III"},
	{"z":  982.0, "x": PARK_X, "half_w": 5.2, "len": 23.0, "h": 2.05, "vy": 10.2, "big": true, "label": "MEGA AIR IV"},
	{"z": 1046.0, "x": PARK_X, "half_w": 5.6, "len": 26.5, "h": 2.45, "vy": 11.3, "big": true, "label": "MEGA AIR V"},
	{"z": 1112.0, "x": PARK_X, "half_w": 6.0, "len": 29.0, "h": 2.75, "vy": 12.2, "big": true, "label": "SUPER FINALE VI"},
]

# East Backcountry Landmark Z ranges (2 Crystal Glacier Caves + 2 Ravine Timber Bridges!)
const CAVE1_Z0 := 175.0
const CAVE1_Z1 := 220.0
const CAVE2_Z0 := 640.0
const CAVE2_Z1 := 690.0
const BRIDGE1_Z0 := 375.0
const BRIDGE1_Z1 := 410.0
const BRIDGE2_Z0 := 920.0
const BRIDGE2_Z1 := 960.0
# Aliases for backwards compatibility
const CAVE_Z0 := CAVE1_Z0
const CAVE_Z1 := CAVE1_Z1
const BRIDGE_Z0 := BRIDGE1_Z0
const BRIDGE_Z1 := BRIDGE1_Z1

# Cached grid heights for O(1) exact triangle interpolation (guarantees zero visual mesh clipping!)
static var _grid_y: PackedFloat32Array = PackedFloat32Array()

# Fast Z-bucketed 3D architectural & obstacle collider registry (for BOTH snowboarding & walking!)
const COLLIDER_BUCKET_Z := 24.0
static var _collider_buckets: Dictionary = {}
static var _collider_count := 0


static func clear_colliders() -> void:
	_collider_buckets.clear()
	_collider_count = 0


static func get_collider_count() -> int:
	return _collider_count


static func _register_in_z_buckets(c: Dictionary, z_min: float, z_max: float) -> void:
	var b0 := int(floorf((z_min - 1.5) / COLLIDER_BUCKET_Z))
	var b1 := int(floorf((z_max + 1.5) / COLLIDER_BUCKET_Z))
	for b in range(b0, b1 + 1):
		if not _collider_buckets.has(b):
			_collider_buckets[b] = []
		(_collider_buckets[b] as Array).append(c)
	_collider_count += 1


static func add_cyl_collider(cx: float, cz: float, rad: float, y_min: float, y_max: float, kind := "solid") -> void:
	var c := {"shape": "cyl", "x": cx, "z": cz, "r": rad, "y0": y_min, "y1": y_max, "kind": kind}
	_register_in_z_buckets(c, cz - rad, cz + rad)


static func add_box_collider(cx: float, cz: float, hx: float, hz: float, y_min: float, y_max: float, yaw_rad := 0.0, kind := "solid") -> void:
	var ca := cos(yaw_rad)
	var sa := sin(yaw_rad)
	var ext_z := absf(sa) * hx + absf(ca) * hz
	var c := {"shape": "box", "x": cx, "z": cz, "hx": hx, "hz": hz, "y0": y_min, "y1": y_max, "ca": ca, "sa": sa, "kind": kind}
	_register_in_z_buckets(c, cz - ext_z, cz + ext_z)


static func resolve_world_colliders(pos: Vector3, actor_r: float, actor_h := 1.65) -> Dictionary:
	var p := pos
	var hit := false
	var hit_normal := Vector2.ZERO
	var hit_kind := ""
	var b := int(floorf(p.z / COLLIDER_BUCKET_Z))
	if not _collider_buckets.has(b):
		return {"pos": p, "hit": false, "normal": Vector2.ZERO, "kind": ""}
	var arr: Array = _collider_buckets[b]
	for _iter in range(2):
		for c_var in arr:
			var c: Dictionary = c_var
			if p.y + actor_h <= float(c["y0"]) or p.y >= float(c["y1"]):
				continue
			if String(c["shape"]) == "cyl":
				var dx := p.x - float(c["x"])
				var dz := p.z - float(c["z"])
				var min_d := float(c["r"]) + actor_r
				var d2 := dx * dx + dz * dz
				if d2 < min_d * min_d:
					var dist := sqrt(d2)
					var nx := 0.0
					var nz := 1.0
					if dist > 0.0005:
						nx = dx / dist; nz = dz / dist
					p.x = float(c["x"]) + nx * min_d
					p.z = float(c["z"]) + nz * min_d
					hit = true
					hit_normal = Vector2(nx, nz)
					var ck := String(c["kind"])
					if hit_kind == "" or hit_kind == "net":
						hit_kind = ck
			else:
				# Oriented 2D box in XZ plane (local = R(-yaw) * (p - center))
				var dx := p.x - float(c["x"])
				var dz := p.z - float(c["z"])
				var ca: float = c["ca"]
				var sa: float = c["sa"]
				var lx := dx * ca - dz * sa
				var lz := dx * sa + dz * ca
				var ex := float(c["hx"]) + actor_r
				var ez := float(c["hz"]) + actor_r
				if absf(lx) < ex and absf(lz) < ez:
					var px_pen := ex - absf(lx)
					var pz_pen := ez - absf(lz)
					var n_loc := Vector2.ZERO
					if px_pen < pz_pen:
						var sgn := 1.0 if lx >= 0.0 else -1.0
						lx = sgn * ex
						n_loc = Vector2(sgn, 0.0)
					else:
						var sgn := 1.0 if lz >= 0.0 else -1.0
						lz = sgn * ez
						n_loc = Vector2(0.0, sgn)
					# Transform back into world space: R(+yaw) * local
					p.x = float(c["x"]) + lx * ca + lz * sa
					p.z = float(c["z"]) - lx * sa + lz * ca
					hit = true
					hit_normal = Vector2(n_loc.x * ca + n_loc.y * sa, -n_loc.x * sa + n_loc.y * ca).normalized()
					var ck := String(c["kind"])
					if hit_kind == "" or hit_kind == "net":
						hit_kind = ck
	return {"pos": p, "hit": hit, "normal": hit_normal, "kind": hit_kind}


# ---------- Route Splines & Elevation ----------

static func gondola_xz(t: float) -> Vector2:
	return GONDOLA_LOW_XZ.lerp(GONDOLA_TOP_XZ, clampf(t, 0.0, 1.0))


static func gondola_x_at_z(z: float) -> float:
	var t := clampf((GONDOLA_LOW_XZ.y - z) / (GONDOLA_LOW_XZ.y - GONDOLA_TOP_XZ.y), 0.0, 1.0)
	return lerpf(GONDOLA_LOW_XZ.x, GONDOLA_TOP_XZ.x, t)


static func slope_base_y(z: float) -> float:
	if z <= SLOPE_Z_TOP:
		return SUMMIT_Y
	if z >= SLOPE_Z_BOT:
		return BASE_Y
	var u := clampf((z - SLOPE_Z_TOP) / (SLOPE_Z_BOT - SLOPE_Z_TOP), 0.0, 1.0)
	# Smooth multi-terrace Alpine grade: exhilarating sustained drop with gentle scenic rollovers!
	var ease_u := 0.56 * u + 0.44 * (u * u * (3.0 - 2.0 * u))
	var wave := sin(u * TAU * 3.0) * 1.45 * sin(u * PI)
	return lerpf(SUMMIT_Y, BASE_Y, ease_u) + wave


static func main_cx(z: float) -> float:
	if z <= SLOPE_Z_TOP or z >= SLOPE_Z_BOT:
		return 0.0
	var u := clampf((z - SLOPE_Z_TOP) / (SLOPE_Z_BOT - SLOPE_Z_TOP), 0.0, 1.0)
	# Grand sweeping 3.5-cycle Alpine S-curve down the 1,200m valley!
	return -sin(u * TAU * 3.5) * 12.2 * pow(sin(u * PI), 0.72)


static func main_half_w(z: float) -> float:
	var u := clampf((z - SLOPE_Z_TOP) / (SLOPE_Z_BOT - SLOPE_Z_TOP), 0.0, 1.0)
	var fork_boost := 4.8 * smoothstep(-10.0, 18.0, z) * (1.0 - smoothstep(38.0, 68.0, z))
	return 16.0 + 3.8 * sin(u * PI) + fork_boost


static func east_cx(z: float) -> float:
	var ue := clampf((z + 28.0) / (SLOPE_Z_BOT + 28.0), 0.0, 1.0)
	var s := sin(ue * PI)
	return lerpf(16.0, 15.0, ue) + 39.0 * pow(maxf(0.0, s), 0.52) + sin(ue * TAU * 5.0) * 5.8 * s


static func east_half_w(_z: float) -> float:
	return 11.2


static func west_cx(z: float) -> float:
	if z < 74.0:
		return lerpf(-10.0, PARK_X, smoothstep(10.0, 74.0, z))
	if z <= 1126.0:
		return PARK_X
	return lerpf(PARK_X, -14.0, smoothstep(1126.0, SLOPE_Z_BOT, z))


static func west_half_w(z: float) -> float:
	if (z >= HP1_Z_START - 6.0 and z <= HP1_Z_END + 6.0) or (z >= HP2_Z_START - 6.0 and z <= HP2_Z_END + 6.0):
		return 14.8
	return 13.5


# ---------- Feature Height Offsets ----------

static func halfpipe_envelope(z: float) -> float:
	var e1 := smoothstep(HP1_Z_START, HP1_Z_START + 14.0, z) * (1.0 - smoothstep(HP1_Z_END - 14.0, HP1_Z_END, z))
	var e2 := smoothstep(HP2_Z_START, HP2_Z_START + 14.0, z) * (1.0 - smoothstep(HP2_Z_END - 14.0, HP2_Z_END, z))
	return maxf(e1, e2)


static func halfpipe_offset(x: float, z: float) -> float:
	var env := halfpipe_envelope(z)
	if env <= 0.001:
		return 0.0
	var adx := absf(x - PARK_X)
	if adx >= 18.8:
		return 0.0
	var profile := 0.0
	if adx <= HP_FLAT_HW:
		profile = -1.40
	elif adx <= HP_LIP_X_OFF:
		var t := (adx - HP_FLAT_HW) / HP_WALL_W
		profile = -1.40 + 4.55 * pow(t, 2.15)
	elif adx <= 14.0:
		profile = 3.15
	else:
		profile = 3.15 * (1.0 - smoothstep(14.0, 18.8, adx))
	return profile * env


static func _cosine_ramp(x: float, z: float, kx: float, kz: float, hw: float, kl: float, kh: float) -> float:
	var dz := z - (kz - kl * 0.5)
	if dz < 0.0 or dz > kl:
		return 0.0
	var dx := absf(x - kx)
	if dx > hw:
		return 0.0
	var sx := 1.0 - smoothstep(hw * 0.54, hw, dx)
	var u := dz / kl
	var ramp := 0.0
	if u < 0.65:
		var ru := u / 0.65
		ramp = 0.5 - 0.5 * cos(ru * PI)
	else:
		var lu := (u - 0.65) / 0.35
		ramp = 0.5 + 0.5 * cos(lu * PI)
	return kh * ramp * sx


static func kicker_offset(x: float, z: float) -> float:
	var best := 0.0
	for k in MAIN_KICKERS:
		var kz: float = k["z"]
		var kx: float = main_cx(kz) + float(k["dx"])
		best = maxf(best, _cosine_ramp(x, z, kx, kz, float(k["half_w"]), float(k["len"]), float(k["h"])))
	for k in BIG_AIR_KICKERS:
		best = maxf(best, _cosine_ramp(x, z, float(k["x"]), float(k["z"]), float(k["half_w"]), float(k["len"]), float(k["h"])))
	return best


static func mogul_offset(x: float, z: float) -> float:
	if z < 32.0 or z > SLOPE_Z_BOT - 32.0:
		return 0.0
	var ecx := east_cx(z)
	var dx := absf(x - ecx)
	if dx > 10.4:
		return 0.0
	# Smoothly flatten inside both glacier caves & both ravine bridges
	var c1 := 1.0 - smoothstep(CAVE1_Z0 - 8.0, CAVE1_Z0 + 2.0, z) * (1.0 - smoothstep(CAVE1_Z1 - 2.0, CAVE1_Z1 + 8.0, z))
	var c2 := 1.0 - smoothstep(CAVE2_Z0 - 8.0, CAVE2_Z0 + 2.0, z) * (1.0 - smoothstep(CAVE2_Z1 - 2.0, CAVE2_Z1 + 8.0, z))
	var b1 := 1.0 - smoothstep(BRIDGE1_Z0 - 8.0, BRIDGE1_Z0 + 2.0, z) * (1.0 - smoothstep(BRIDGE1_Z1 - 2.0, BRIDGE1_Z1 + 8.0, z))
	var b2 := 1.0 - smoothstep(BRIDGE2_Z0 - 8.0, BRIDGE2_Z0 + 2.0, z) * (1.0 - smoothstep(BRIDGE2_Z1 - 2.0, BRIDGE2_Z1 + 8.0, z))
	var lat := 1.0 - smoothstep(5.8, 10.4, dx)
	var lon := smoothstep(32.0, 48.0, z) * (1.0 - smoothstep(SLOPE_Z_BOT - 48.0, SLOPE_Z_BOT - 32.0, z))
	var w := lat * lon * c1 * c2 * b1 * b2
	if w <= 0.001:
		return 0.0
	var wave := 0.5 + 0.5 * sin(z * 0.36 + sin(x * 0.30) * 1.3) * cos((x - ecx) * 0.50)
	return 0.44 * wave * w


static func _connector_dist(x: float, z: float) -> float:
	var best := 999.0
	# 1. Upper East & West Fork Connectors (z 4..68)
	if z >= 4.0 and z <= 68.0:
		var m_r := main_cx(z) + main_half_w(z) * 0.38
		var e_c := east_cx(z)
		if x >= m_r - 2.0 and x <= e_c + 4.0:
			var z_pad := maxf(0.0, maxf(10.0 - z, z - 56.0))
			best = minf(best, z_pad - 3.8)
		var m_l := main_cx(z) - main_half_w(z) * 0.38
		var w_c := west_cx(z)
		if x <= m_l + 2.0 and x >= w_c - 4.0:
			var z_pad2 := maxf(0.0, maxf(14.0 - z, z - 62.0))
			best = minf(best, z_pad2 - 3.8)
	# 2. Upper-Mid East <-> Main Connector (z 255..295, south of Ice Cave I)
	if z >= 250.0 and z <= 300.0:
		var u := clampf((z - 258.0) / 30.0, 0.0, 1.0)
		var ccx := lerpf(east_cx(258.0), main_cx(288.0) + 6.0, u)
		var z_pad := maxf(0.0, maxf(258.0 - z, z - 288.0))
		best = minf(best, maxf(absf(x - ccx) - 7.2, z_pad - 2.2))
	# 3. Upper-Mid West <-> Main Connector (z 262..294, south of Halfpipe I!)
	if z >= 258.0 and z <= 298.0:
		var u := clampf((z - 264.0) / 26.0, 0.0, 1.0)
		var ccx := lerpf(PARK_X + 6.0, main_cx(290.0) - 6.0, u)
		var z_pad := maxf(0.0, maxf(264.0 - z, z - 290.0))
		best = minf(best, maxf(absf(x - ccx) - 7.0, z_pad - 2.2))
	# 4. Mid-Mountain East <-> Main Connector (z 580..625, near Mid Gondola Panorama!)
	if z >= 575.0 and z <= 630.0:
		var u := clampf((z - 584.0) / 32.0, 0.0, 1.0)
		var ccx := lerpf(east_cx(584.0), main_cx(616.0) + 6.0, u)
		var z_pad := maxf(0.0, maxf(584.0 - z, z - 616.0))
		best = minf(best, maxf(absf(x - ccx) - 7.2, z_pad - 2.2))
	# 5. Mid-Mountain West <-> Main Connector (z 592..628, between Big Air III & Halfpipe II!)
	if z >= 588.0 and z <= 632.0:
		var u := clampf((z - 594.0) / 26.0, 0.0, 1.0)
		var ccx := lerpf(PARK_X + 6.0, main_cx(620.0) - 6.0, u)
		var z_pad := maxf(0.0, maxf(594.0 - z, z - 620.0))
		best = minf(best, maxf(absf(x - ccx) - 7.0, z_pad - 2.2))
	# 6. Lower-Mountain East <-> Main & West <-> Main Connectors (z 798..838, south of Halfpipe II)
	if z >= 794.0 and z <= 844.0:
		var ue := clampf((z - 800.0) / 30.0, 0.0, 1.0)
		var ecx2 := lerpf(east_cx(800.0), main_cx(830.0) + 6.0, ue)
		var zpe := maxf(0.0, maxf(800.0 - z, z - 830.0))
		best = minf(best, maxf(absf(x - ecx2) - 7.2, zpe - 2.2))
		var uw := clampf((z - 800.0) / 26.0, 0.0, 1.0)
		var wcx2 := lerpf(PARK_X + 6.0, main_cx(826.0) - 6.0, uw)
		var zpw := maxf(0.0, maxf(800.0 - z, z - 826.0))
		best = minf(best, maxf(absf(x - wcx2) - 7.0, zpw - 2.2))
	return best


# ---------- Exact Unified Heightfield ----------

static func terrain_y(x: float, z: float) -> float:
	# 1. Summit Plateau (z <= -30.0) — 100% preserved baseline for Summit Camp, Onsen, Snowman, Upper Gondola!
	if z <= SLOPE_Z_TOP:
		var od := Vector2(x, z).distance_to(ONSEN_CENTER)
		if od < ONSEN_R + 0.5:
			var blend := clampf((od - (ONSEN_R - 0.7)) / 1.2, 0.0, 1.0)
			return lerpf(ONSEN_FLOOR_Y, SUMMIT_Y, blend)
		var north_bank := maxf(0.0, (-56.0 - z) * 0.28)
		var side_bank := maxf(0.0, (absf(x) - 32.0) * 0.22)
		return SUMMIT_Y + north_bank + side_bank * 0.65

	# 2. Expanded Alpine Base Village Plaza (z >= SLOPE_Z_BOT = 1170.0)
	if z >= SLOPE_Z_BOT:
		var lx := (x - LAKE_CENTER.x) / LAKE_RX
		var lz := (z - LAKE_CENTER.y) / LAKE_RZ
		var ld := sqrt(lx * lx + lz * lz)
		var lake_dip := 0.0
		if ld < 1.15:
			lake_dip = -0.34 * (1.0 - smoothstep(0.82, 1.15, ld))
		var west_b := maxf(0.0, (-40.0 - x) * 0.22)
		var east_b := maxf(0.0, (x - 52.0) * 0.22)
		var south_b := maxf(0.0, (z - (SLOPE_Z_BOT + 50.0)) * 0.24)
		return BASE_Y + lake_dip + west_b + east_b + south_b

	# 3. 1,200m Multi-Route Alpine Mega-Resort Valley
	var sy := slope_base_y(z)
	var d_main := absf(x - main_cx(z)) - main_half_w(z)
	var d_east := absf(x - east_cx(z)) - east_half_w(z)
	var d_west := absf(x - west_cx(z)) - west_half_w(z) if z >= 8.0 else 999.0
	var d_conn := _connector_dist(x, z)
	var min_d := minf(minf(d_main, d_east), minf(d_west, d_conn))

	var end_fade := smoothstep(SLOPE_Z_TOP, SLOPE_Z_TOP + 18.0, z) * (1.0 - smoothstep(SLOPE_Z_BOT - 22.0, SLOPE_Z_BOT, z))
	var bank := 0.0
	if min_d > 0.0:
		bank = (smoothstep(0.0, 14.0, min_d) * 5.6 + maxf(0.0, min_d - 14.0) * 0.26) * end_fade

	# Ravine gullies under both East Backcountry timber bridges!
	var ravine_dip := 0.0
	for br_pair in [[BRIDGE1_Z0, BRIDGE1_Z1], [BRIDGE2_Z0, BRIDGE2_Z1]]:
		var bz0: float = float(br_pair[0])
		var bz1: float = float(br_pair[1])
		if z > bz0 - 4.0 and z < bz1 + 4.0:
			var edx := absf(x - east_cx(z))
			if edx < 14.5:
				var r_lon := smoothstep(bz0 + 1.5, bz0 + 8.5, z) * (1.0 - smoothstep(bz1 - 8.5, bz1 - 1.5, z))
				var r_lat := 1.0 - smoothstep(5.5, 14.0, edx)
				ravine_dip = minf(ravine_dip, -2.8 * r_lon * r_lat)

	var h := sy + bank + kicker_offset(x, z) + halfpipe_offset(x, z) + mogul_offset(x, z) + ravine_dip

	# Smooth plateau pad for Mid-Mountain Gondola Station at (-21.5, 572.0)
	var mdx := absf(x - GONDOLA_MID_XZ.x)
	var mdz := absf(z - GONDOLA_MID_XZ.y)
	if mdx < 9.5 and mdz < 10.5:
		var mx_w := 1.0 - smoothstep(4.6, 9.5, mdx)
		var mz_w := 1.0 - smoothstep(5.2, 10.5, mdz)
		h = lerpf(h, MID_STATION_Y, mx_w * mz_w)

	return h


static func terrain_normal(x: float, z: float) -> Vector3:
	var h := 0.48
	var dx := terrain_y(x + h, z) - terrain_y(x - h, z)
	var dz := terrain_y(x, z + h) - terrain_y(x, z - h)
	return Vector3(-dx, 2.0 * h, -dz).normalized()


static func _single_bridge_deck_y(x: float, z: float, bz0: float, bz1: float) -> float:
	if z < bz0 or z > bz1:
		return -9999.0
	var bx := east_cx((bz0 + bz1) * 0.5)
	if absf(x - bx) > 4.4:
		return -9999.0
	var u := clampf((z - bz0) / (bz1 - bz0), 0.0, 1.0)
	var y0 := slope_base_y(bz0) + 0.08
	var y1 := slope_base_y(bz1) + 0.08
	var arch := sin(u * PI) * 0.42
	return lerpf(y0, y1, u) + arch


static func bridge_deck_y(x: float, z: float) -> float:
	var b1 := _single_bridge_deck_y(x, z, BRIDGE1_Z0, BRIDGE1_Z1)
	if b1 > -9000.0:
		return b1
	return _single_bridge_deck_y(x, z, BRIDGE2_Z0, BRIDGE2_Z1)


static func is_on_frozen_lake(x: float, z: float) -> bool:
	if z < SLOPE_Z_BOT - 2.0:
		return false
	var lx := (x - LAKE_CENTER.x) / LAKE_RX
	var lz := (z - LAKE_CENTER.y) / LAKE_RZ
	return (lx * lx + lz * lz) <= 0.98


static func get_zone(x: float, z: float) -> String:
	if z <= SLOPE_Z_TOP:
		return "summit"
	if z >= SLOPE_Z_BOT:
		if is_on_frozen_lake(x, z):
			return "ice"
		return "base"
	if bridge_deck_y(x, z) > -9000.0:
		return "wood"
	if ((z >= HP1_Z_START and z <= HP1_Z_END) or (z >= HP2_Z_START and z <= HP2_Z_END)) and absf(x - PARK_X) <= HP_LIP_X_OFF + 1.5:
		return "halfpipe"
	if z >= 18.0 and absf(x - west_cx(z)) <= west_half_w(z) + 1.0:
		return "park"
	if absf(x - east_cx(z)) <= east_half_w(z) + 1.0:
		return "powder"
	if absf(x - main_cx(z)) <= main_half_w(z) + 1.0:
		return "main"
	return "offpiste"


static func get_route_id(x: float, z: float) -> String:
	if z < 65.0 or z > SLOPE_Z_BOT - 40.0:
		return ""
	var zn := get_zone(x, z)
	if zn == "main":
		return "main"
	if zn == "powder" or zn == "wood":
		return "east"
	if zn == "halfpipe" or zn == "park":
		return "west"
	return ""


# Exact triangle height of the generated ArrayMesh (matches vertex grid & diagonal split!)
static func mesh_surface_y(x: float, z: float) -> float:
	if _grid_y.is_empty():
		return terrain_y(x, z)
	var fx := clampf((x - GRID_X0) / (GRID_X1 - GRID_X0), 0.0, 0.99999) * float(GRID_NX)
	var fz := clampf((z - GRID_Z0) / (GRID_Z1 - GRID_Z0), 0.0, 0.99999) * float(GRID_NZ)
	var ix := clampi(int(floorf(fx)), 0, GRID_NX - 1)
	var iz := clampi(int(floorf(fz)), 0, GRID_NZ - 1)
	var tx := fx - float(ix)
	var tz := fz - float(iz)
	var stride := GRID_NX + 1
	var y00 := _grid_y[iz * stride + ix]
	var y10 := _grid_y[iz * stride + ix + 1]
	var y01 := _grid_y[(iz + 1) * stride + ix]
	var y11 := _grid_y[(iz + 1) * stride + ix + 1]
	if tx >= tz:
		return y00 + tx * (y10 - y00) + tz * (y11 - y10)
	return y00 + tz * (y01 - y00) + tx * (y11 - y01)


static func safe_snow_y(x: float, z: float) -> float:
	var ay := terrain_y(x, z)
	var my := mesh_surface_y(x, z)
	var by := bridge_deck_y(x, z)
	var res := maxf(ay, my)
	if by > res:
		res = by
	if is_on_frozen_lake(x, z):
		res = maxf(res, LAKE_ICE_Y)
	return res


static func basis_from_normal(n: Vector3, yaw: float) -> Basis:
	var up := n.normalized()
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := up.cross(fwd)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	fwd = right.cross(up).normalized()
	return Basis(right, up, fwd)


# ---------- Material & Mesh Helpers ----------

static func mat(col: Color, rough := 0.58, metal := 0.0, emit_col := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_e
	return m


static func box(p: Node3D, sz: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi


static func cyl(p: Node3D, tr: float, br: float, h: float, pos: Vector3, m: Material, segs := 14, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = tr
	cm.bottom_radius = br
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi


static func sphere(p: Node3D, rad: float, pos: Vector3, m: Material, scale_v := Vector3.ONE, segs := 14, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = segs
	sm.rings = maxi(8, segs / 2)
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.scale = scale_v
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi


# ---------- Terrain Mesh, Sea of Clouds, Distant Peaks & GPU-Instanced Pine Forests ----------

static func build_terrain_and_backdrop(parent: Node3D, rng: RandomNumberGenerator) -> StandardMaterial3D:
	var stride := GRID_NX + 1
	var vcount := stride * (GRID_NZ + 1)
	_grid_y.resize(vcount)

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	verts.resize(vcount)
	norms.resize(vcount)
	cols.resize(vcount)
	uvs.resize(vcount)

	for iz in range(GRID_NZ + 1):
		var vz := float(iz) / float(GRID_NZ)
		var pz := lerpf(GRID_Z0, GRID_Z1, vz)
		var row_off := iz * stride
		for ix in range(GRID_NX + 1):
			var ux := float(ix) / float(GRID_NX)
			var px := lerpf(GRID_X0, GRID_X1, ux)
			var py := terrain_y(px, pz)
			var idx := row_off + ix
			_grid_y[idx] = py
			verts[idx] = Vector3(px, py, pz)
			norms[idx] = terrain_normal(px, pz)
			uvs[idx] = Vector2(px * 0.10, pz * 0.10)

			var col := Color(0.95, 0.97, 1.0)
			if pz <= SLOPE_Z_TOP:
				if Vector2(px, pz).distance_to(ONSEN_CENTER) < ONSEN_R + 0.15:
					col = Color(0.24, 0.28, 0.32)
			elif pz >= SLOPE_Z_BOT:
				var lx := (px - LAKE_CENTER.x) / LAKE_RX
				var lz := (pz - LAKE_CENTER.y) / LAKE_RZ
				if lx * lx + lz * lz < 1.06:
					col = Color(0.26, 0.48, 0.66)
				else:
					col = Color(0.92, 0.95, 0.99)
			else:
				var zn := get_zone(px, pz)
				if zn == "main":
					var band := 0.015 * sin(px * 1.6)
					col = Color(0.87 + band, 0.93 + band, 0.99)
				elif zn == "halfpipe":
					var adx := absf(px - PARK_X)
					if adx > HP_FLAT_HW + 1.0 and adx < HP_LIP_X_OFF + 0.8:
						col = Color(0.80, 0.89, 0.99)
					else:
						col = Color(0.86, 0.94, 1.0)
				elif zn == "park":
					col = Color(0.88, 0.93, 0.99)
				elif zn == "powder":
					col = Color(0.97, 0.985, 1.0)
			cols[idx] = col

	var indices := PackedInt32Array()
	indices.resize(GRID_NX * GRID_NZ * 6)
	var ptr := 0
	for iz in range(GRID_NZ):
		var r0 := iz * stride
		var r1 := (iz + 1) * stride
		for ix in range(GRID_NX):
			var i00 := r0 + ix
			var i10 := i00 + 1
			var i01 := r1 + ix
			var i11 := i01 + 1
			indices[ptr] = i00; ptr += 1
			indices[ptr] = i10; ptr += 1
			indices[ptr] = i11; ptr += 1
			indices[ptr] = i00; ptr += 1
			indices[ptr] = i11; ptr += 1
			indices[ptr] = i01; ptr += 1

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var snow_m := StandardMaterial3D.new()
	snow_m.vertex_color_use_as_albedo = true
	snow_m.roughness = 0.62
	snow_m.metallic = 0.02
	snow_m.rim_enabled = true
	snow_m.rim = 0.34
	snow_m.rim_tint = 0.28
	var tmi := MeshInstance3D.new()
	tmi.name = "AlpineTerrainMesh"
	tmi.mesh = am
	tmi.material_override = snow_m
	tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tmi)

	# Sea of Clouds: STRICTLY >= 24m BELOW BASE_Y (-192.0 -> plane at -218.0, puffs <= -210.0)
	# AND strictly outside the entire 1,200m ski valley & Base Village XZ envelope!
	var valley_cz := (SLOPE_Z_TOP + SLOPE_Z_BOT) * 0.5
	var cloud_mat := mat(Color(0.98, 0.78, 0.74), 0.95, 0.0, Color.BLACK, 0.0, 0.94)
	var cloud_plane := cyl(parent, 1650.0, 1650.0, 1.0, Vector3(0.0, BASE_Y - 26.0, valley_cz), cloud_mat, 40, Vector3.ZERO, false)
	cloud_plane.name = "SeaOfClouds"
	for ci in range(96):
		var a := float(ci) * TAU / 96.0 + rng.randf_range(-0.04, 0.04)
		var rx := rng.randf_range(210.0, 560.0)
		var rz := rng.randf_range(700.0, 1020.0)
		var cx := cos(a) * rx
		var cz := sin(a) * rz + valley_cz
		# Strict XZ exclusion around full 1,200m ski valley & base plaza!
		if absf(cx) < 122.0 and cz > -96.0 and cz < SLOPE_Z_BOT + 100.0:
			continue
		var pr := rng.randf_range(24.0, 36.0)
		var sy := 0.18 # max puff top height = center.y + 6.5 <= BASE_Y - 17.5!
		var puff := sphere(parent, pr, Vector3(cx, rng.randf_range(BASE_Y - 30.0, BASE_Y - 24.5), cz), cloud_mat, Vector3(1.85, sy, 1.45), 10, false)
		puff.name = "CloudPuff"

	# 56 Colossal Alpine Mountain Ridges encircling the full 1,300m valley!
	var rock_m := mat(Color(0.24, 0.29, 0.38), 0.90)
	var cap_m := mat(Color(0.91, 0.95, 1.0), 0.64)
	for pi in range(56):
		var ang := float(pi) * TAU / 56.0 + rng.randf_range(-0.03, 0.03)
		var rx := rng.randf_range(340.0, 520.0)
		var rz := rng.randf_range(790.0, 990.0)
		var px := cos(ang) * rx
		var pz := sin(ang) * rz + valley_cz
		var ph := rng.randf_range(210.0, 380.0)
		var pr := rng.randf_range(72.0, 130.0)
		var peak := Node3D.new()
		peak.position = Vector3(px, BASE_Y - 32.0, pz)
		peak.rotation_degrees = Vector3(0.0, rng.randf() * 360.0, 0.0)
		parent.add_child(peak)
		cyl(peak, 3.6, pr, ph, Vector3(0, ph * 0.5, 0), rock_m, 6, Vector3.ZERO, false)
		cyl(peak, 2.2, pr * 0.54, ph * 0.46, Vector3(0, ph * 0.79, 0), cap_m, 6, Vector3.ZERO, false)
		for sp: float in [-1.0, 1.0]:
			var sh := ph * rng.randf_range(0.55, 0.78)
			var sr := pr * rng.randf_range(0.50, 0.68)
			cyl(peak, 2.0, sr, sh, Vector3(sp * pr * 0.44, sh * 0.5, rng.randf_range(-10.0, 10.0)), rock_m, 5, Vector3(0, sp * 28.0, 0), false)
			cyl(peak, 1.3, sr * 0.50, sh * 0.42, Vector3(sp * pr * 0.44, sh * 0.80, 0), cap_m, 5, Vector3(0, sp * 28.0, 0), false)

	# GPU-Instanced MultiMesh Snow-Draped Alpine Pine Forest (1,150+ pines in 9 draw calls!)
	_build_alpine_forest(parent, rng)
	return cloud_mat


static func _make_multimesh_layer(parent: Node3D, mesh: Mesh, m: Material, xforms: Array[Transform3D]) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)


static func _build_alpine_forest(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var trunk_m := mat(Color(0.28, 0.19, 0.13), 0.88)
	var pine_m := mat(Color(0.08, 0.22, 0.17), 0.84)
	var pcap_m := mat(Color(0.92, 0.95, 0.99), 0.62)
	var rock_m := mat(Color(0.32, 0.35, 0.40), 0.88)
	var trees_root := Node3D.new()
	trees_root.name = "AlpineForest"
	parent.add_child(trees_root)

	var trunk_xf: Array[Transform3D] = []
	var tier_xf: Array = [[], [], [], []]
	var cap_xf: Array = [[], [], [], []]

	for _ti in range(1350):
		var tx := rng.randf_range(GRID_X0 + 4.0, GRID_X1 - 4.0)
		var tz := rng.randf_range(GRID_Z0 + 6.0, GRID_Z1 - 8.0)
		# Keep Summit plateau around camp/onsen/start/gondola clear
		if tz <= SLOPE_Z_TOP + 2.5 and tx > -25.0 and tx < 28.0 and tz > -56.0:
			continue
		# Keep Base Village plaza & lake clear
		if tz >= SLOPE_Z_BOT - 3.0 and tx > -38.0 and tx < 50.0 and tz < SLOPE_Z_BOT + 54.0:
			continue
		# Keep Gondola full corridor & Mid-Station pad clear!
		var gx := gondola_x_at_z(tz)
		if absf(tx - gx) < 7.2 and tz > -48.0 and tz < GONDOLA_LOW_XZ.y + 12.0:
			continue
		if absf(tx - GONDOLA_MID_XZ.x) < 10.5 and absf(tz - GONDOLA_MID_XZ.y) < 11.5:
			continue
		# Keep Main Cruiser groomed slope clear
		if tz > SLOPE_Z_TOP - 2.0 and tz < SLOPE_Z_BOT + 3.0 and absf(tx - main_cx(tz)) < main_half_w(tz) + 2.4:
			continue
		# Keep West Terrain Park & Superpipes clear
		if tz > 6.0 and tz < SLOPE_Z_BOT + 3.0 and absf(tx - west_cx(tz)) < west_half_w(tz) + 3.2:
			continue
		# Keep connectors clear
		if _connector_dist(tx, tz) < 2.4:
			continue
		# In East Backcountry Glade: keep central 6.8m ski flow line + caves + bridges clear!
		if tz > -26.0 and tz < SLOPE_Z_BOT + 2.0:
			var edx := absf(tx - east_cx(tz))
			if edx < 6.8:
				continue
			if (tz > CAVE1_Z0 - 8.0 and tz < CAVE1_Z1 + 8.0 and edx < 14.0) or (tz > CAVE2_Z0 - 8.0 and tz < CAVE2_Z1 + 8.0 and edx < 14.0):
				continue
			if (tz > BRIDGE1_Z0 - 8.0 and tz < BRIDGE1_Z1 + 8.0 and edx < 12.0) or (tz > BRIDGE2_Z0 - 8.0 and tz < BRIDGE2_Z1 + 8.0 and edx < 12.0):
				continue

		var ty := terrain_y(tx, tz) - 0.14
		var sc := rng.randf_range(0.88, 1.65)
		var yaw := rng.randf() * TAU
		var base_b := Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc, sc))
		trunk_xf.append(Transform3D(base_b, Vector3(tx, ty + 0.82 * sc, tz)))
		add_cyl_collider(tx, tz, 0.28 * sc, ty - 0.5, ty + 5.8 * sc, "tree")
		for li in range(4):
			var ly := (1.78 + float(li) * 0.96) * sc
			(tier_xf[li] as Array).append(Transform3D(base_b, Vector3(tx, ty + ly, tz)))
			(cap_xf[li] as Array).append(Transform3D(base_b, Vector3(tx, ty + ly + 0.56 * sc, tz)))

	var tr_cm := CylinderMesh.new(); tr_cm.top_radius = 0.14; tr_cm.bottom_radius = 0.24; tr_cm.height = 1.65; tr_cm.radial_segments = 6
	_make_multimesh_layer(trees_root, tr_cm, trunk_m, trunk_xf)
	for li in range(4):
		var lr := 1.78 - float(li) * 0.34
		var p_cm := CylinderMesh.new(); p_cm.top_radius = 0.08; p_cm.bottom_radius = lr; p_cm.height = 1.55; p_cm.radial_segments = 7
		var c_cm := CylinderMesh.new(); c_cm.top_radius = 0.06; c_cm.bottom_radius = lr * 0.90; c_cm.height = 0.44; c_cm.radial_segments = 7
		var t_arr: Array[Transform3D] = []
		var c_arr: Array[Transform3D] = []
		for xf in tier_xf[li]: t_arr.append(xf as Transform3D)
		for xf in cap_xf[li]: c_arr.append(xf as Transform3D)
		_make_multimesh_layer(trees_root, p_cm, pine_m, t_arr)
		_make_multimesh_layer(trees_root, c_cm, pcap_m, c_arr)

	# Scenic frosted alpine boulders flanking East Backcountry Glade canyon walls (MultiMesh batched!)
	var rock_xf: Array[Transform3D] = []
	var rcap_xf: Array[Transform3D] = []
	for bi in range(68):
		var bz := lerpf(24.0, SLOPE_Z_BOT - 30.0, float(bi) / 67.0)
		if (bz > CAVE1_Z0 - 6.0 and bz < CAVE1_Z1 + 6.0) or (bz > CAVE2_Z0 - 6.0 and bz < CAVE2_Z1 + 6.0):
			continue
		if (bz > BRIDGE1_Z0 - 6.0 and bz < BRIDGE1_Z1 + 6.0) or (bz > BRIDGE2_Z0 - 6.0 and bz < BRIDGE2_Z1 + 6.0):
			continue
		var side := -1.0 if bi % 2 == 0 else 1.0
		var bx := east_cx(bz) + side * rng.randf_range(8.8, 12.0)
		if _connector_dist(bx, bz) < 2.2:
			continue
		var by := terrain_y(bx, bz)
		var br := rng.randf_range(1.25, 2.45)
		var rb := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.25 * br, 0.72 * br, 1.10 * br))
		var cb := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.89 * br, 0.23 * br, 0.79 * br))
		rock_xf.append(Transform3D(rb, Vector3(bx, by + br * 0.18, bz)))
		rcap_xf.append(Transform3D(cb, Vector3(bx, by + br * 0.58, bz)))
		add_cyl_collider(bx, bz, br * 0.96, by - 0.6, by + br * 1.05, "rock")
	var r_sm := SphereMesh.new(); r_sm.radius = 1.0; r_sm.height = 2.0; r_sm.radial_segments = 10; r_sm.rings = 6
	_make_multimesh_layer(trees_root, r_sm, rock_m, rock_xf)
	_make_multimesh_layer(trees_root, r_sm, pcap_m, rcap_xf)


# ---------- Main Route Props, Safety Nets, 54 Slalom Gates, Signposts, 3 Galleries, 2 Caves & 2 Bridges ----------

static func _is_east_opening(z: float) -> bool:
	return (z > 4.0 and z < 60.0) or (z > 254.0 and z < 294.0) or (z > 578.0 and z < 624.0) or (z > 796.0 and z < 838.0)


static func _is_west_opening(z: float) -> bool:
	return (z > 8.0 and z < 66.0) or (z > 260.0 and z < 296.0) or (z > 590.0 and z < 628.0) or (z > 796.0 and z < 834.0)


static func build_routes_and_props(parent: Node3D, interactables: Array[Dictionary], slalom_gates: Array[Dictionary], lantern_lights: Array[OmniLight3D]) -> void:
	var wood_m := mat(Color(0.46, 0.29, 0.16), 0.74)
	var dark_m := mat(Color(0.24, 0.16, 0.10), 0.72)
	var red_m := mat(Color(0.88, 0.22, 0.20), 0.42)
	var blue_m := mat(Color(0.18, 0.52, 0.90), 0.42)
	var green_m := mat(Color(0.16, 0.64, 0.42), 0.44)
	var orange_m := mat(Color(0.96, 0.52, 0.14), 0.42)
	var gold_m := mat(Color(0.98, 0.80, 0.24), 0.28, 0.45, Color(1.0, 0.80, 0.28), 0.55)
	var net_m := mat(Color(0.92, 0.40, 0.14), 0.65, 0.0, Color.BLACK, 0.0, 0.58)
	var neon_m := mat(Color(1.0, 0.86, 0.50), 0.25, 0.0, Color(1.0, 0.78, 0.36), 1.5)
	var snow_m := mat(Color(0.96, 0.98, 1.0), 0.56)

	var props_root := Node3D.new()
	props_root.name = "AlpineRouteProps"
	parent.add_child(props_root)

	# 1. Summit Snowboard Drop-In Arch (z = -30.0)
	var sx := main_cx(SLOPE_Z_TOP)
	for side: float in [-4.2, 4.2]:
		cyl(props_root, 0.16, 0.18, 4.0, Vector3(sx + side, SUMMIT_Y + 2.0, SLOPE_Z_TOP), wood_m, 10)
		add_cyl_collider(sx + side, SLOPE_Z_TOP, 0.24, SUMMIT_Y - 0.8, SUMMIT_Y + 4.1, "pillar")
	box(props_root, Vector3(9.4, 0.62, 0.32), Vector3(sx, SUMMIT_Y + 3.72, SLOPE_Z_TOP), red_m)
	box(props_root, Vector3(8.7, 0.10, 0.36), Vector3(sx, SUMMIT_Y + 3.38, SLOPE_Z_TOP), neon_m, Vector3.ZERO, false)
	var s_lbl := Label3D.new()
	s_lbl.text = "云巅阿尔卑斯 · 1200m 三线大雪场出发门"
	s_lbl.position = Vector3(sx, SUMMIT_Y + 3.74, SLOPE_Z_TOP - 0.20)
	s_lbl.rotation_degrees = Vector3(0, 180, 0)
	s_lbl.font_size = 40
	s_lbl.pixel_size = 0.0085
	s_lbl.modulate = Color(1.0, 0.97, 0.88)
	props_root.add_child(s_lbl)
	interactables.append({"type": "board_toggle", "pos": Vector3(sx, SUMMIT_Y, SLOPE_Z_TOP - 1.2), "radius": 3.0, "label": "穿上单板出发滑雪！"})

	# 2. Iconic Alpine Fork & Mid-Mountain Crossroads Signposts
	_build_signpost(props_root, Vector3(main_cx(14.0) + 13.0, terrain_y(main_cx(14.0) + 13.0, 14.0), 14.0),
		"← 东线 · 1200m 密林粉雪道\n双冰川雪拱洞 · 双峡谷木桥", green_m, wood_m, -16.0)
	_build_signpost(props_root, Vector3(main_cx(14.0) - 13.0, terrain_y(main_cx(14.0) - 13.0, 14.0), 14.0),
		"西线 · 极限单板公园 →\n双U型池 · 8滑竿 · 6连大跳台", orange_m, wood_m, 16.0)
	_build_signpost(props_root, Vector3(main_cx(10.0), terrain_y(main_cx(10.0), 10.0), 10.0),
		"主线 · 1200m 全景超级蓝道\n54旗门 · 10跳台 · 3观景木廊", blue_m, wood_m, 0.0, true)
	# Halfway milestone overhead banner at z = 570m (600m / 1200m mark!)
	_build_signpost(props_root, Vector3(main_cx(570.0), terrain_y(main_cx(570.0), 570.0), 570.0),
		"HALFWAY · 600m / 1200m 半程冲刺\n前方：下半程高速大弯 + 超级跳台！", red_m, wood_m, 0.0, true)
	# Crossroads connector signs (z = 264, 594, 800)
	for cz: float in [264.0, 594.0, 800.0]:
		var mex := east_cx(cz) - 7.8
		_build_signpost(props_root, Vector3(mex, terrain_y(mex, cz), cz), "汇回主线蓝道 →", blue_m, wood_m, 34.0)
		var mwx := PARK_X + 10.8
		_build_signpost(props_root, Vector3(mwx, terrain_y(mwx, cz), cz), "← 汇回主线蓝道\n前方：滑竿 + 大跳台", blue_m, wood_m, -32.0)

	# 3. Continuous Gap-Free Orange Safety Netting along full 1,200m Main Cruiser (batched MultiMesh posts + net!)
	var fence_segs := 160
	var post_xf: Array[Transform3D] = []
	var net_xf: Array[Transform3D] = []
	for iz in range(fence_segs + 1):
		var z := lerpf(SLOPE_Z_TOP + 2.0, SLOPE_Z_BOT - 3.0, float(iz) / float(fence_segs))
		var cx := main_cx(z)
		var hw := main_half_w(z)
		for side: float in [-1.0, 1.0]:
			if side > 0.0 and _is_east_opening(z):
				continue
			if side < 0.0 and _is_west_opening(z):
				continue
			var px := cx + side * (hw + 0.55)
			var py := terrain_y(px, z)
			post_xf.append(Transform3D(Basis.IDENTITY, Vector3(px, py + 0.58, z)))
			if iz < fence_segs:
				var nz := lerpf(SLOPE_Z_TOP + 2.0, SLOPE_Z_BOT - 3.0, float(iz + 1) / float(fence_segs))
				if side > 0.0 and _is_east_opening(nz):
					continue
				if side < 0.0 and _is_west_opening(nz):
					continue
				var npx := main_cx(nz) + side * (main_half_w(nz) + 0.55)
				var npy := terrain_y(npx, nz)
				var p0 := Vector3(px, py + 0.60, z)
				var p1 := Vector3(npx, npy + 0.60, nz)
				var d := p1 - p0
				var seg_b := Transform3D(Basis.IDENTITY, (p0 + p1) * 0.5).looking_at(p1, Vector3.UP).basis
				seg_b = seg_b.scaled_local(Vector3(1.0, 1.0, maxf(0.2, d.length() - 0.06)))
				net_xf.append(Transform3D(seg_b, (p0 + p1) * 0.5))
				var net_yaw := atan2(d.x, d.z)
				add_box_collider((p0.x + p1.x) * 0.5, (p0.z + p1.z) * 0.5, 0.14, d.length() * 0.52, minf(py, npy) - 0.5, maxf(py, npy) + 1.15, net_yaw, "net")
	var post_cm := CylinderMesh.new(); post_cm.top_radius = 0.055; post_cm.bottom_radius = 0.06; post_cm.height = 1.20; post_cm.radial_segments = 6
	var net_bm := BoxMesh.new(); net_bm.size = Vector3(0.04, 0.64, 1.0)
	_make_multimesh_layer(props_root, post_cm, wood_m, post_xf)
	_make_multimesh_layer(props_root, net_bm, net_m, net_xf)

	# 4. 54 Slalom Flag Gates sweeping rhythmically down the entire 1,200m Grand Super-Cruiser!
	var gate_count := 54
	for gi in range(gate_count):
		var gz := lerpf(-12.0, SLOPE_Z_BOT - 14.0, float(gi) / float(gate_count - 1))
		var alt := -4.6 if (gi % 2 == 0) else 4.6
		var gx := main_cx(gz) + alt
		var gy := terrain_y(gx, gz)
		var flag_m := (red_m if gi % 2 == 0 else blue_m).duplicate() as StandardMaterial3D
		var g_root := Node3D.new()
		g_root.position = Vector3(gx, gy, gz)
		props_root.add_child(g_root)
		for side: float in [-3.5, 3.5]:
			cyl(g_root, 0.05, 0.06, 2.75, Vector3(side, 1.38, 0.0), flag_m, 7, Vector3.ZERO, false)
			box(g_root, Vector3(0.95, 0.48, 0.04), Vector3(side + (-0.48 if side > 0.0 else 0.48), 2.38, 0.0), flag_m, Vector3.ZERO, false)
		var ribbon := box(g_root, Vector3(6.8, 0.04, 0.05), Vector3(0, 0.06, 0.0), flag_m, Vector3.ZERO, false)
		slalom_gates.append({
			"pos": Vector3(gx, gy, gz),
			"hw": 4.0,
			"cleared": false,
			"mat": flag_m,
			"gold_m": gold_m,
			"orig_col": flag_m.albedo_color,
			"ribbon": ribbon,
		})

	# 5. Main Kicker lip markers aligned flush to exact terrain normal (all 10 kickers!)
	for k in MAIN_KICKERS:
		var kz: float = k["z"]
		var kx: float = main_cx(kz) + float(k["dx"])
		var kl: float = k["len"]
		var lip_z := kz + kl * 0.14
		var ly := safe_snow_y(kx, lip_z)
		var strip := box(props_root, Vector3(float(k["half_w"]) * 1.68, 0.05, 0.46), Vector3(kx, ly + 0.04, lip_z), red_m, Vector3.ZERO, false)
		strip.basis = basis_from_normal(terrain_normal(kx, lip_z), 0.0)

	# 6. Scenic Alpine Timber Viewing Gallery Arches along the 1,200m Main Super-Cruiser (Upper + Lower!)
	_build_viewing_gallery(props_root, 185.0, 4, wood_m, dark_m, snow_m, neon_m, lantern_lights)
	_build_viewing_gallery(props_root, 945.0, 5, wood_m, dark_m, snow_m, neon_m, lantern_lights)

	# 7. East Backcountry Twin Crystal Glacier Ice Caves (Upper Cave I + Lower Deep Glacier Cave II!)
	_build_east_ice_cave(props_root, CAVE1_Z0, CAVE1_Z1, "EastGlacierIceCave1", lantern_lights)
	_build_east_ice_cave(props_root, CAVE2_Z0, CAVE2_Z1, "EastGlacierIceCave2", lantern_lights)

	# 8. East Backcountry Twin Ravine Timber Bridges (Upper Gorge Bridge I + Lower Canyon Bridge II!)
	_build_east_bridge(props_root, BRIDGE1_Z0, BRIDGE1_Z1, "EastRavineBridge1", wood_m, dark_m, snow_m, neon_m, lantern_lights)
	_build_east_bridge(props_root, BRIDGE2_Z0, BRIDGE2_Z1, "EastRavineBridge2", wood_m, dark_m, snow_m, neon_m, lantern_lights)


static func _build_signpost(parent: Node3D, pos: Vector3, txt: String, board_m: Material, wood_m: Material, yaw_deg: float, overhead := false) -> void:
	if overhead:
		var arch := Node3D.new()
		arch.position = Vector3(main_cx(pos.z), terrain_y(main_cx(pos.z), pos.z), pos.z)
		parent.add_child(arch)
		for sx: float in [-12.6, 12.6]:
			var py_off := terrain_y(arch.position.x + sx, pos.z) - arch.position.y
			cyl(arch, 0.18, 0.22, 6.4, Vector3(sx, py_off + 3.1, 0.0), wood_m, 8)
			var p_wy := arch.position.y + py_off
			add_cyl_collider(arch.position.x + sx, pos.z, 0.28, p_wy - 0.8, p_wy + 6.4, "pillar")
		box(arch, Vector3(26.0, 0.42, 0.34), Vector3(0.0, 6.12, 0.0), wood_m)
		box(arch, Vector3(10.2, 1.44, 0.24), Vector3(0.0, 5.14, 0.0), board_m)
		var lbl := Label3D.new()
		lbl.text = txt
		lbl.position = Vector3(0.0, 5.14, -0.18)
		lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		lbl.font_size = 38
		lbl.pixel_size = 0.009
		lbl.outline_size = 6
		lbl.modulate = Color(1.0, 0.98, 0.92)
		arch.add_child(lbl)
		return
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(root)
	cyl(root, 0.12, 0.14, 3.6, Vector3(0.0, 1.8, 0.0), wood_m, 8)
	add_cyl_collider(pos.x, pos.z, 0.22, pos.y - 0.8, pos.y + 3.8, "pillar")
	box(root, Vector3(4.8, 1.52, 0.18), Vector3(0.0, 2.95, 0.0), board_m)
	box(root, Vector3(4.98, 0.14, 0.26), Vector3(0.0, 3.76, 0.0), wood_m)
	var sl := Label3D.new()
	sl.text = txt
	sl.position = Vector3(0.0, 2.95, -0.14)
	sl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	sl.font_size = 34
	sl.pixel_size = 0.009
	sl.outline_size = 6
	sl.modulate = Color(1.0, 0.98, 0.92)
	root.add_child(sl)


static func _build_viewing_gallery(parent: Node3D, z_center: float, rib_count: int, wood_m: Material, dark_m: Material, snow_m: Material, neon_m: Material, lantern_lights: Array[OmniLight3D]) -> void:
	var hw := main_half_w(z_center) - 0.8
	var gal := Node3D.new()
	gal.name = "ViewingGalleryArch_%d" % int(z_center)
	parent.add_child(gal)

	var span_z := float(rib_count - 1) * 6.5
	for ri in range(rib_count):
		var gz := z_center - span_z * 0.5 + float(ri) * 6.5
		var gcx := main_cx(gz)
		var y_l := terrain_y(gcx - hw, gz)
		var y_r := terrain_y(gcx + hw, gz)
		var y_mid := maxf(y_l, y_r)
		for sx: float in [-hw, hw]:
			var py := terrain_y(gcx + sx, gz)
			box(gal, Vector3(0.55, 8.8, 0.55), Vector3(gcx + sx, py + 4.2, gz), wood_m)
			add_box_collider(gcx + sx, gz, 0.32, 0.32, py - 0.8, py + 8.8, 0.0, "pillar")
			var b_dir := -1.0 if sx > 0.0 else 1.0
			# Right-hand rule around +Z: -b_dir rotates brace top INWARD from vertical pillar flush UP into the rafter beam!
			box(gal, Vector3(0.32, 3.05, 0.32), Vector3(gcx + sx + b_dir * 1.02, py + 7.22, gz), dark_m, Vector3(0, 0, -b_dir * 42.0))
		var span := hw * 2.0 + 1.4
		var rafter_l := span * 0.50 - 0.32
		var ang_r := deg_to_rad(11.0)
		var off_x := span * 0.25 + 0.14
		var beam_y := y_mid + 9.45
		box(gal, Vector3(rafter_l, 0.46, 0.54), Vector3(gcx - off_x, beam_y, gz), wood_m, Vector3(0, 0, 11.0))
		box(gal, Vector3(rafter_l, 0.46, 0.54), Vector3(gcx + off_x, beam_y, gz), wood_m, Vector3(0, 0, -11.0))
		var sn_off := 0.35
		box(gal, Vector3(rafter_l + 0.10, 0.24, 0.68), Vector3(gcx - off_x - sin(ang_r) * sn_off, beam_y + cos(ang_r) * sn_off, gz), snow_m, Vector3(0, 0, 11.0), false)
		box(gal, Vector3(rafter_l + 0.10, 0.24, 0.68), Vector3(gcx + off_x + sin(ang_r) * sn_off, beam_y + cos(ang_r) * sn_off, gz), snow_m, Vector3(0, 0, -11.0), false)
		box(gal, Vector3(0.82, 0.62, 0.72), Vector3(gcx, y_mid + 11.08, gz), dark_m)
		box(gal, Vector3(0.92, 0.24, 0.80), Vector3(gcx, y_mid + 11.50, gz), snow_m, Vector3.ZERO, false)
		if ri == 0 or ri == rib_count - 1:
			for lx: float in [-hw + 0.5, hw - 0.5]:
				var ly := terrain_y(gcx + lx, gz) + 5.6
				box(gal, Vector3(0.30, 0.44, 0.30), Vector3(gcx + lx, ly, gz), neon_m, Vector3.ZERO, false)
				var ol := OmniLight3D.new()
				ol.position = Vector3(gcx + lx, ly - 0.3, gz)
				ol.light_color = Color(1.0, 0.80, 0.46)
				ol.light_energy = 2.0
				ol.omni_range = 16.0
				gal.add_child(ol)
				lantern_lights.append(ol)


static func _push_oriented_quad(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, indices: PackedInt32Array,
		p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3,
		n00: Vector3, n10: Vector3, n11: Vector3, n01: Vector3,
		c00: Color, c10: Color, c11: Color, c01: Color, want_n: Vector3) -> void:
	var base := verts.size()
	verts.append(p00); verts.append(p10); verts.append(p11); verts.append(p01)
	norms.append(n00); norms.append(n10); norms.append(n11); norms.append(n01)
	cols.append(c00); cols.append(c10); cols.append(c11); cols.append(c01)
	# Godot 4 front-face normal points along (c - a) x (b - a)
	if (p11 - p00).cross(p10 - p00).dot(want_n) >= 0.0:
		indices.append(base); indices.append(base + 1); indices.append(base + 2)
		indices.append(base); indices.append(base + 2); indices.append(base + 3)
	else:
		indices.append(base); indices.append(base + 2); indices.append(base + 1)
		indices.append(base); indices.append(base + 3); indices.append(base + 2)


static func _build_east_ice_cave(parent: Node3D, z0: float, z1: float, cname: String, lantern_lights: Array[OmniLight3D]) -> void:
	# Single seamless watertight OPAQUE glacial ice vault (zero overlapping ribs, zero alpha-sort flicker, zero floating icicles!)
	var cave := Node3D.new()
	cave.name = cname
	parent.add_child(cave)

	var z_segs := 24
	var a_segs := 22
	var rx_in := 7.4
	var ry_in := 7.8
	var wall_t := 2.65
	var a_lo := -0.18 # flare bases slightly below snow floor so walls seat solidly in canyon terrain!
	var a_hi := PI + 0.18

	var inner_pts: Array = []
	var outer_pts: Array = []
	var inner_cols: Array = []
	var outer_cols: Array = []

	for iz in range(z_segs + 1):
		var uz := float(iz) / float(z_segs)
		var gz := lerpf(z0, z1, uz)
		var cx := east_cx(gz)
		var gy := terrain_y(cx, gz)
		var ip_row: Array[Vector3] = []
		var op_row: Array[Vector3] = []
		var ic_row: Array[Color] = []
		var oc_row: Array[Color] = []
		for ia in range(a_segs + 1):
			var ua := float(ia) / float(a_segs)
			var ang := lerpf(a_lo, a_hi, ua)
			var ca := cos(ang)
			var sa := sin(ang)
			# Subtle organic glacial scalloping (consistent across inner/outer walls so zero intersections!)
			var wave := 0.24 * sin(uz * TAU * 4.0 + ang * 3.0) + 0.16 * cos(uz * TAU * 6.0 - ang * 4.0)
			var end_flare := 0.45 * (pow(maxf(0.0, 1.0 - uz * 4.0), 2.0) + pow(maxf(0.0, (uz - 0.75) * 4.0), 2.0))
			var irx := rx_in + wave + end_flare
			var iry := ry_in + wave * 0.75 + end_flare * 0.65
			var ip := Vector3(cx + ca * irx, gy + sa * iry, gz)
			var outer_snow_bulge := 0.95 * pow(maxf(0.0, sa), 1.4) + 0.35 * sin(uz * TAU * 3.5 + ang * 5.0)
			var orx := irx + wall_t + (1.0 - maxf(0.0, sa)) * 1.15
			var ory := iry + wall_t * 0.85 + outer_snow_bulge
			var op := Vector3(cx + ca * orx, gy + sa * ory, gz)
			# Rich glacial color gradient: deep sapphire near wall bases -> luminous cyan crystal mid-vault -> pale frost crest
			var ice_band := 0.5 + 0.5 * sin(uz * TAU * 5.0 + ang * 4.0)
			var h_t := clampf(sa, 0.0, 1.0)
			var base_ic := Color(0.18, 0.46, 0.74).lerp(Color(0.46, 0.80, 0.96), h_t * 0.82 + ice_band * 0.18)
			if ia % 2 == 1 and iz % 2 == 0:
				base_ic = base_ic.lightened(0.06)
			# Outer shell: frost rock lower walls -> thick crisp snow mantle on top!
			var snow_blend := smoothstep(0.28, 0.70, sa)
			var base_oc := Color(0.28, 0.35, 0.44).lerp(Color(0.92, 0.96, 1.0), snow_blend)
			ip_row.append(ip); op_row.append(op); ic_row.append(base_ic); oc_row.append(base_oc)
		inner_pts.append(ip_row); outer_pts.append(op_row); inner_cols.append(ic_row); outer_cols.append(oc_row)

	# Build seamless watertight inner ice mesh (separate material from snow-draped outer shell for crisp glacier look!)
	var iv := PackedVector3Array(); var ino := PackedVector3Array(); var ic := PackedColorArray(); var ii := PackedInt32Array()
	var ov := PackedVector3Array(); var ono := PackedVector3Array(); var oc := PackedColorArray(); var oi := PackedInt32Array()

	for iz in range(z_segs):
		var gz0 := lerpf(z0, z1, float(iz) / float(z_segs))
		var gz1 := lerpf(z0, z1, float(iz + 1) / float(z_segs))
		var c0 := Vector3(east_cx(gz0), terrain_y(east_cx(gz0), gz0), gz0)
		var c1 := Vector3(east_cx(gz1), terrain_y(east_cx(gz1), gz1), gz1)
		for ia in range(a_segs):
			# Inner vault quad (flat-faceted crystalline look with inward-pointing normal!)
			var ip00: Vector3 = inner_pts[iz][ia]
			var ip10: Vector3 = inner_pts[iz][ia + 1]
			var ip11: Vector3 = inner_pts[iz + 1][ia + 1]
			var ip01: Vector3 = inner_pts[iz + 1][ia]
			var ic_mid: Vector3 = (c0 + c1) * 0.5
			var in_want: Vector3 = (ic_mid - (ip00 + ip10 + ip11 + ip01) * 0.25).normalized()
			var in_fn: Vector3 = (ip11 - ip00).cross(ip10 - ip00).normalized()
			if in_fn.dot(in_want) < 0.0:
				in_fn = -in_fn
			_push_oriented_quad(iv, ino, ic, ii, ip00, ip10, ip11, ip01,
				in_fn, in_fn, in_fn, in_fn,
				inner_cols[iz][ia], inner_cols[iz][ia + 1], inner_cols[iz + 1][ia + 1], inner_cols[iz + 1][ia], in_want)

			# Outer glacier rock/snow ridge quad (smooth outward normals!)
			var op00: Vector3 = outer_pts[iz][ia]
			var op10: Vector3 = outer_pts[iz][ia + 1]
			var op11: Vector3 = outer_pts[iz + 1][ia + 1]
			var op01: Vector3 = outer_pts[iz + 1][ia]
			var on00: Vector3 = (op00 - c0).normalized()
			var on10: Vector3 = (op10 - c0).normalized()
			var on11: Vector3 = (op11 - c1).normalized()
			var on01: Vector3 = (op01 - c1).normalized()
			var on_want: Vector3 = (on00 + on10 + on11 + on01).normalized()
			_push_oriented_quad(ov, ono, oc, oi, op00, op10, op11, op01,
				on00, on10, on11, on01,
				outer_cols[iz][ia], outer_cols[iz][ia + 1], outer_cols[iz + 1][ia + 1], outer_cols[iz + 1][ia], on_want)

	# Closed thick portal arch rings at entrance (iz = 0, facing -Z) & exit (iz = z_segs, facing +Z)!
	# Inner edge luminous glacier cyan -> outer edge frosted alpine rock/snow for natural organic thickness!
	for end_idx: int in [0, z_segs]:
		var want_z := Vector3(0.0, 0.0, -1.0 if end_idx == 0 else 1.0)
		for ia in range(a_segs):
			var ip0: Vector3 = inner_pts[end_idx][ia]
			var ip1: Vector3 = inner_pts[end_idx][ia + 1]
			var op0: Vector3 = outer_pts[end_idx][ia]
			var op1: Vector3 = outer_pts[end_idx][ia + 1]
			var ic0: Color = (inner_cols[end_idx][ia] as Color).lerp(Color(0.62, 0.88, 1.0), 0.30)
			var ic1: Color = (inner_cols[end_idx][ia + 1] as Color).lerp(Color(0.62, 0.88, 1.0), 0.30)
			var oc0: Color = (outer_cols[end_idx][ia] as Color).lerp(Color(0.34, 0.56, 0.78), 0.35)
			var oc1: Color = (outer_cols[end_idx][ia + 1] as Color).lerp(Color(0.34, 0.56, 0.78), 0.35)
			_push_oriented_quad(iv, ino, ic, ii, ip0, ip1, op1, op0,
				want_z, want_z, want_z, want_z,
				ic0, ic1, oc1, oc0, want_z)

	var inner_am := ArrayMesh.new()
	var i_arr := []; i_arr.resize(Mesh.ARRAY_MAX)
	i_arr[Mesh.ARRAY_VERTEX] = iv; i_arr[Mesh.ARRAY_NORMAL] = ino; i_arr[Mesh.ARRAY_COLOR] = ic; i_arr[Mesh.ARRAY_INDEX] = ii
	inner_am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, i_arr)
	var ice_vault_m := StandardMaterial3D.new()
	ice_vault_m.vertex_color_use_as_albedo = true
	ice_vault_m.roughness = 0.34
	ice_vault_m.metallic = 0.04
	ice_vault_m.metallic_specular = 0.34
	ice_vault_m.emission_enabled = true
	ice_vault_m.emission = Color(0.18, 0.56, 0.84)
	ice_vault_m.emission_energy_multiplier = 0.28
	var inner_mi := MeshInstance3D.new()
	inner_mi.name = "GlacierInnerVault"
	inner_mi.mesh = inner_am
	inner_mi.material_override = ice_vault_m
	inner_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cave.add_child(inner_mi)

	var outer_am := ArrayMesh.new()
	var o_arr := []; o_arr.resize(Mesh.ARRAY_MAX)
	o_arr[Mesh.ARRAY_VERTEX] = ov; o_arr[Mesh.ARRAY_NORMAL] = ono; o_arr[Mesh.ARRAY_COLOR] = oc; o_arr[Mesh.ARRAY_INDEX] = oi
	outer_am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o_arr)
	var outer_m := StandardMaterial3D.new()
	outer_m.vertex_color_use_as_albedo = true
	outer_m.roughness = 0.72
	outer_m.metallic = 0.02
	var outer_mi := MeshInstance3D.new()
	outer_mi.name = "GlacierOuterRidge"
	outer_mi.mesh = outer_am
	outer_mi.material_override = outer_m
	outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cave.add_child(outer_mi)

	# Solid wall colliders matching the seamless inner curve tightly (keeps central tunnel [-7.1..+7.1] open, blocks 8.6m rock wall!)
	for ri in range(12):
		var gz := lerpf(z0, z1, float(ri) / 11.0)
		var cx := east_cx(gz)
		var gy := terrain_y(cx, gz)
		for side: float in [-1.0, 1.0]:
			add_cyl_collider(cx + side * 9.0, gz, 2.0, gy - 1.5, gy + 7.5, "rock")

	# Opaque Crystal Icicles hanging strictly from the upper horizontal vault (zero side-wall wedge clipping, zero floating caps!)
	var icicle_m := mat(Color(0.68, 0.90, 1.0), 0.24, 0.06, Color(0.28, 0.72, 0.96), 0.34)
	var ic_cm := CylinderMesh.new(); ic_cm.top_radius = 0.19; ic_cm.bottom_radius = 0.015; ic_cm.height = 1.0; ic_cm.radial_segments = 7
	var ic_scaled_xf: Array[Transform3D] = []
	for ri in range(1, z_segs, 2):
		var gz := lerpf(z0, z1, float(ri) / float(z_segs))
		for ia in [7, 9, 11, 13, 15]:
			if ((ri + ia) % 3) == 0:
				continue
			var vp: Vector3 = inner_pts[ri][ia]
			var ilen := 1.00 + 0.56 * absf(sin(float(ri * 7 + ia * 13) * 0.37))
			var rad_s := 0.76 + 0.42 * absf(cos(float(ri * 5 + ia * 3) * 0.41))
			var b := Basis.IDENTITY.scaled_local(Vector3(rad_s, ilen, rad_s))
			var embed_top := vp.y + 0.42
			ic_scaled_xf.append(Transform3D(b, Vector3(vp.x, embed_top - ilen * 0.5, gz)))
	_make_multimesh_layer(cave, ic_cm, icicle_m, ic_scaled_xf)

	# Soft luminous cyan glacier lights lowered to tunnel midpoint (zero blown-out white specular blotches!)
	for li in [4, 12, 20]:
		var gz := lerpf(z0, z1, float(li) / float(z_segs))
		var cx := east_cx(gz)
		var gy := terrain_y(cx, gz)
		var cl := OmniLight3D.new()
		cl.position = Vector3(cx, gy + 3.4, gz)
		cl.light_color = Color(0.42, 0.84, 1.0)
		cl.light_energy = 1.65
		cl.omni_range = 24.0
		cave.add_child(cl)
		lantern_lights.append(cl)


static func _build_east_bridge(parent: Node3D, z0_b: float, z1_b: float, bname: String, wood_m: Material, dark_m: Material, snow_m: Material, neon_m: Material, lantern_lights: Array[OmniLight3D]) -> void:
	var br := Node3D.new()
	br.name = bname
	parent.add_child(br)
	var bx := east_cx((z0_b + z1_b) * 0.5)
	var by_lo := minf(_single_bridge_deck_y(bx, z0_b, z0_b, z1_b), _single_bridge_deck_y(bx, z1_b, z0_b, z1_b))
	var by_hi := maxf(_single_bridge_deck_y(bx, z0_b, z0_b, z1_b), _single_bridge_deck_y(bx, z1_b, z0_b, z1_b)) + 0.5
	for side: float in [-4.2, 4.2]:
		add_box_collider(bx + side, (z0_b + z1_b) * 0.5, 0.22, (z1_b - z0_b) * 0.5, by_lo - 0.6, by_hi + 1.6, 0.0, "rail")
	var segs := 22
	var seg_l := (z1_b - z0_b) / float(segs)
	for si in range(segs):
		var z0 := z0_b + float(si) * seg_l
		var z1 := z0 + seg_l
		var zm := (z0 + z1) * 0.5
		var y0 := _single_bridge_deck_y(bx, z0, z0_b, z1_b)
		var y1 := _single_bridge_deck_y(bx, z1, z0_b, z1_b)
		var ym := (y0 + y1) * 0.5
		var pitch := rad_to_deg(atan2(y0 - y1, seg_l))
		var chord := sqrt(seg_l * seg_l + (y1 - y0) * (y1 - y0))
		# Crisp non-overlapping chamfered planks over dark structural under-beam (zero coplanar z-fighting!)
		box(br, Vector3(8.6, 0.16, maxf(0.2, chord - 0.05)), Vector3(bx, ym - 0.08, zm), wood_m, Vector3(pitch, 0.0, 0.0))
		box(br, Vector3(8.2, 0.18, chord - 0.02), Vector3(bx, ym - 0.25, zm), dark_m, Vector3(pitch, 0.0, 0.0))
		for side: float in [-4.2, 4.2]:
			box(br, Vector3(0.24, 0.24, maxf(0.2, chord - 0.02)), Vector3(bx + side, ym + 0.12, zm), dark_m, Vector3(pitch, 0.0, 0.0))
			if si % 3 == 0:
				cyl(br, 0.10, 0.12, 1.35, Vector3(bx + side, ym + 0.65, zm), dark_m, 7)
				if si < segs - 1:
					var rz1 := minf(z1_b, z0 + seg_l * 3.0)
					var ry1 := _single_bridge_deck_y(bx, rz1, z0_b, z1_b)
					var rlen := sqrt((rz1 - z0) * (rz1 - z0) + (ry1 - y0) * (ry1 - y0))
					var rpitch := rad_to_deg(atan2(y0 - ry1, rz1 - z0))
					box(br, Vector3(0.16, 0.14, maxf(0.2, rlen - 0.06)), Vector3(bx + side, (y0 + ry1) * 0.5 + 1.15, (z0 + rz1) * 0.5), wood_m, Vector3(rpitch, 0.0, 0.0))
			if si == 4 or si == 10 or si == 16:
				var gy := terrain_y(bx + side * 0.82, zm)
				var deck_bot := ym - 0.34
				var ph := maxf(0.8, deck_bot - gy + 0.4)
				cyl(br, 0.20, 0.24, ph, Vector3(bx + side * 0.82, deck_bot - ph * 0.5, zm), dark_m, 8)
		if si == 0 or si == segs - 1:
			for side: float in [-4.2, 4.2]:
				cyl(br, 0.12, 0.14, 2.6, Vector3(bx + side, ym + 1.3, zm), dark_m, 8)
				box(br, Vector3(0.32, 0.36, 0.32), Vector3(bx + side, ym + 2.68, zm), neon_m, Vector3.ZERO, false)
				box(br, Vector3(0.46, 0.12, 0.46), Vector3(bx + side, ym + 2.90, zm), snow_m, Vector3.ZERO, false)
				var ol := OmniLight3D.new()
				ol.position = Vector3(bx + side, ym + 2.6, zm)
				ol.light_color = Color(1.0, 0.78, 0.42)
				ol.light_energy = 1.9
				ol.omni_range = 12.0
				br.add_child(ol)
				lantern_lights.append(ol)
