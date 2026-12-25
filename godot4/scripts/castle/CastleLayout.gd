class_name CastleLayout
extends RefCounted

# Single source of truth for the expanded Crimson Manor 3-story + cellar + 360-degree grounds layout.
# Contains exact coordinates, floor solvers, unbreakable Rect2 collision walls, camera spring-arm
# ray clipping, doors, hiding spots, glass zones, vertical transitions, and 98-node nav graph.

const CELLAR_Y := -4.20
const COURT_Y := 0.00
const PORCH_Y := 0.14
const HALL_Y := 0.20
const DAIS_Y := 0.36
const BED_Y := 4.45
const BELL_Y := 9.05

# Original West spiral staircase constants (preserved identically!)
const STAIR_CX := -5.85
const STAIR_CZ := 3.10
const STAIR_R_IN := 0.28
const STAIR_R_OUT := 1.58
const STAIR_SWEEP := PI * 2.5

# East Wing stone switchback staircase (1F East Gallery <-> 2F Stargazing Study)
const E_STAIR_MID_Y := 2.325
const E_STAIR_LO_X0 := 16.05
const E_STAIR_LO_X1 := 17.75
const E_STAIR_HI_X0 := 18.15
const E_STAIR_HI_X1 := 19.85
const E_STAIR_Z_BOT := 5.4   # bottom (HALL_Y) & top landing (BED_Y)
const E_STAIR_Z_TOP := -1.4  # joins mid-landing (z: -3.6 .. -1.4)
const E_STAIR_LAND_Z0 := -3.6

# West Library secret bookcase staircase (1F Library <-> Underground Wine Cellar)
const C_STAIR_X0 := -19.25
const C_STAIR_X1 := -17.45
const C_STAIR_Z_TOP := -7.6  # HALL_Y (behind secret revolving bookcase)
const C_STAIR_Z_BOT := 0.2   # CELLAR_Y

# 2F East Veranda exterior stone stair (2F Veranda <-> Bell Tower Platform)
# Shifted cleanly outside the x=20.20 (19.99..20.41) East outer manor wall!
const B_STAIR_X0 := 20.45
const B_STAIR_X1 := 22.25
const B_STAIR_Z_BOT := 10.2  # BED_Y
const B_STAIR_Z_TOP := 0.2   # BELL_Y (cleanly meets Bell Tower landing bridge z: -1.1..+1.3!)

# Interactive key anchor points (ladders aligned 100% vertically through real physical shafts!)
const WELL_TOP_PT := Vector3(-26.6, COURT_Y, -9.2)
const WELL_BOT_PT := Vector3(-26.6, CELLAR_Y, -9.2)
const CRYPT_TOP_PT := Vector3(7.45, HALL_Y, -2.95)
const CRYPT_BOT_PT := Vector3(7.45, CELLAR_Y, -2.95)
const SECRET_DOOR_PT := Vector3(-17.4, HALL_Y, -8.2)
const SECRET_DOOR_BOT_PT := Vector3(-18.35, CELLAR_Y, 0.8)
const BELL_ROPE_PT := Vector3(16.0, BELL_Y, -2.2)

const WELL_HOLE_X0 := -27.38
const WELL_HOLE_X1 := -25.82
const WELL_HOLE_Z0 := -9.98
const WELL_HOLE_Z1 := -8.42
const CRYPT_HOLE_X0 := 6.85
const CRYPT_HOLE_X1 := 8.05
const CRYPT_HOLE_Z0 := -3.55
const CRYPT_HOLE_Z1 := -2.35


static func get_ladders() -> Array[Dictionary]:
	return [
		{
			"id": "well",
			"label": "玫瑰古井铁梯",
			"shaft_pos": Vector3(-26.6, 0.0, -9.2),
			"climb_xz": Vector2(-26.6, -9.52),
			"bottom_y": CELLAR_Y,
			"top_y": COURT_Y,
			"top_exit": Vector3(-26.6, COURT_Y, -7.55),
			"top_exit_yaw": 0.0,
			"bot_exit": Vector3(-26.6, CELLAR_Y, -8.65),
			"bot_exit_yaw": 0.0,
			"face_yaw": PI, # faces north rungs (-Z)
			"dismount_dir": Vector3(0.0, 0.0, 1.0),
		},
		{
			"id": "crypt",
			"label": "地宫铁梯",
			"shaft_pos": Vector3(7.45, 0.0, -2.95),
			"climb_xz": Vector2(7.64, -2.95),
			"bottom_y": CELLAR_Y,
			"top_y": HALL_Y,
			"top_exit": Vector3(6.25, HALL_Y, -2.95),
			"top_exit_yaw": -PI * 0.5,
			"bot_exit": Vector3(6.35, CELLAR_Y, -2.95),
			"bot_exit_yaw": -PI * 0.5,
			"face_yaw": PI * 0.5, # faces east rungs (+X)
			"dismount_dir": Vector3(-1.0, 0.0, 0.0),
		},
	]


static func get_ladder_by_id(lid: String) -> Dictionary:
	for lad in get_ladders():
		if String(lad["id"]) == lid:
			return lad
	return {}

const LIB_SIDE_DOOR_PT := Vector3(-19.8, HALL_Y, 2.8)
const LIB_NORTH_DOOR_PT := Vector3(-14.8, HALL_Y, -11.55)
const GAL_SIDE_DOOR_PT := Vector3(20.2, HALL_Y, -7.6)
const GAL_NORTH_DOOR_PT := Vector3(14.8, HALL_Y, -11.55)
const MIRROR_BALC_DOOR_PT := Vector3(-12.8, BED_Y, 14.60)
const STUDY_BALC_DOOR_PT := Vector3(12.8, BED_Y, 14.60)


static func get_hiding_spots() -> Array[Dictionary]:
	return [
		{"id": "bed_master", "kind": "bed", "label": "四柱大床被窝", "zone": "二楼 · 主卧", "pos": Vector3(-4.15, BED_Y, 11.15), "hide_pos": Vector3(-4.90, BED_Y + 0.92, 11.15), "exit_pos": Vector3(-3.45, BED_Y, 11.15), "peek_yaw": PI * 0.5, "floor": "second", "near_window": true},
		{"id": "ward_mirror_1", "kind": "wardrobe", "label": "镜厅雕花衣柜", "zone": "二楼 · 镜厅衣帽间", "pos": Vector3(-10.2, BED_Y, 13.0), "hide_pos": Vector3(-10.2, BED_Y + 1.15, 13.82), "exit_pos": Vector3(-10.2, BED_Y, 12.6), "peek_yaw": 0.0, "floor": "second", "near_window": false},
		{"id": "ward_mirror_2", "kind": "wardrobe", "label": "黑胡桃木大衣柜", "zone": "二楼 · 镜厅衣帽间", "pos": Vector3(-14.6, BED_Y, 13.0), "hide_pos": Vector3(-14.6, BED_Y + 1.15, 13.82), "exit_pos": Vector3(-14.6, BED_Y, 12.6), "peek_yaw": 0.0, "floor": "second", "near_window": false},
		{"id": "ward_mirror_3", "kind": "wardrobe", "label": "西墙鎏金衣柜", "zone": "二楼 · 镜厅衣帽间", "pos": Vector3(-16.9, BED_Y, 9.6), "hide_pos": Vector3(-17.85, BED_Y + 1.15, 9.6), "exit_pos": Vector3(-16.5, BED_Y, 9.6), "peek_yaw": PI * 0.5, "floor": "second", "near_window": false},
		{"id": "ward_study_1", "kind": "wardrobe", "label": "星图藏书柜", "zone": "二楼 · 观星书房", "pos": Vector3(10.4, BED_Y, 13.0), "hide_pos": Vector3(10.4, BED_Y + 1.15, 13.82), "exit_pos": Vector3(10.4, BED_Y, 12.6), "peek_yaw": 0.0, "floor": "second", "near_window": true},
		{"id": "curtain_study", "kind": "curtain", "label": "观星绒帘", "zone": "二楼 · 观星书房", "pos": Vector3(15.6, BED_Y, 13.3), "hide_pos": Vector3(15.6, BED_Y + 1.25, 14.08), "exit_pos": Vector3(15.6, BED_Y, 12.85), "peek_yaw": 0.0, "floor": "second", "near_window": true},
		{"id": "curtain_gal_1", "kind": "curtain", "label": "猩红天鹅绒幕布", "zone": "一楼 · 猩红画廊", "pos": Vector3(11.0, HALL_Y, -5.8), "hide_pos": Vector3(10.22, HALL_Y + 1.25, -5.8), "exit_pos": Vector3(11.35, HALL_Y, -5.8), "peek_yaw": PI * 0.5, "floor": "ground", "near_window": false},
		{"id": "curtain_gal_2", "kind": "curtain", "label": "礼拜堂丝绒幕布", "zone": "一楼 · 猩红画廊", "pos": Vector3(11.0, HALL_Y, -0.8), "hide_pos": Vector3(10.22, HALL_Y + 1.25, -0.8), "exit_pos": Vector3(11.35, HALL_Y, -0.8), "peek_yaw": PI * 0.5, "floor": "ground", "near_window": false},
		{"id": "curtain_gal_3", "kind": "curtain", "label": "东墙画廊垂幕", "zone": "一楼 · 猩红画廊", "pos": Vector3(18.7, HALL_Y, -5.4), "hide_pos": Vector3(19.55, HALL_Y + 1.25, -5.4), "exit_pos": Vector3(18.35, HALL_Y, -5.4), "peek_yaw": -PI * 0.5, "floor": "ground", "near_window": true},
		{"id": "curtain_lib", "kind": "curtain", "label": "书阁暗红帷幕", "zone": "一楼 · 哥特图书馆", "pos": Vector3(-11.0, HALL_Y, 5.2), "hide_pos": Vector3(-10.25, HALL_Y + 1.25, 5.2), "exit_pos": Vector3(-11.45, HALL_Y, 5.2), "peek_yaw": -PI * 0.5, "floor": "ground", "near_window": true},
		{"id": "ward_lib", "kind": "wardrobe", "label": "古籍秘柜", "zone": "一楼 · 哥特图书馆", "pos": Vector3(-14.6, HALL_Y, 6.2), "hide_pos": Vector3(-14.6, HALL_Y + 1.15, 6.90), "exit_pos": Vector3(-14.6, HALL_Y, 5.7), "peek_yaw": 0.0, "floor": "ground", "near_window": false},
		{"id": "sarc_1", "kind": "sarcophagus", "label": "纹章石棺", "zone": "地下 · 石棺地宫", "pos": Vector3(1.5, CELLAR_Y, -4.4), "hide_pos": Vector3(1.5, CELLAR_Y + 0.85, -5.8), "exit_pos": Vector3(1.5, CELLAR_Y, -4.1), "peek_yaw": PI, "floor": "cellar", "near_window": false},
		{"id": "sarc_2", "kind": "sarcophagus", "label": "月影石棺", "zone": "地下 · 石棺地宫", "pos": Vector3(6.5, CELLAR_Y, -4.4), "hide_pos": Vector3(6.5, CELLAR_Y + 0.85, -5.8), "exit_pos": Vector3(6.5, CELLAR_Y, -4.1), "peek_yaw": PI, "floor": "cellar", "near_window": false},
		{"id": "sarc_3", "kind": "sarcophagus", "label": "裂纹石棺", "zone": "地下 · 石棺地宫", "pos": Vector3(1.5, CELLAR_Y, 1.5), "hide_pos": Vector3(1.5, CELLAR_Y + 0.85, 0.2), "exit_pos": Vector3(1.5, CELLAR_Y, 1.8), "peek_yaw": PI, "floor": "cellar", "near_window": false},
		{"id": "sarc_4", "kind": "sarcophagus", "label": "猩红圣徒石棺", "zone": "地下 · 石棺地宫", "pos": Vector3(6.5, CELLAR_Y, 1.5), "hide_pos": Vector3(6.5, CELLAR_Y + 0.85, 0.2), "exit_pos": Vector3(6.5, CELLAR_Y, 1.8), "peek_yaw": PI, "floor": "cellar", "near_window": false},
		{"id": "barrel_1", "kind": "barrel", "label": "巨型橡木桶死角", "zone": "地下 · 拱顶酒窖", "pos": Vector3(-5.2, CELLAR_Y, -7.2), "hide_pos": Vector3(-5.2, CELLAR_Y + 1.05, -8.35), "exit_pos": Vector3(-5.2, CELLAR_Y, -6.7), "peek_yaw": PI, "floor": "cellar", "near_window": false},
		{"id": "barrel_2", "kind": "barrel", "label": "陈酿酒桶后方", "zone": "地下 · 拱顶酒窖", "pos": Vector3(-10.8, CELLAR_Y, -7.2), "hide_pos": Vector3(-10.8, CELLAR_Y + 1.05, -8.35), "exit_pos": Vector3(-10.8, CELLAR_Y, -6.7), "peek_yaw": PI, "floor": "cellar", "near_window": false},
		{"id": "barrel_3", "kind": "barrel", "label": "空置橡木酒桶", "zone": "地下 · 拱顶酒窖", "pos": Vector3(-11.2, CELLAR_Y, 1.4), "hide_pos": Vector3(-11.2, CELLAR_Y + 1.05, 2.25), "exit_pos": Vector3(-11.2, CELLAR_Y, 0.9), "peek_yaw": 0.0, "floor": "cellar", "near_window": false},
		{"id": "hedge_maze_1", "kind": "hedge", "label": "迷雾玫瑰树篱", "zone": "西园 · 玫瑰迷宫", "pos": Vector3(-22.8, COURT_Y, 10.6), "hide_pos": Vector3(-22.8, COURT_Y + 1.05, 11.45), "exit_pos": Vector3(-22.8, COURT_Y, 10.1), "peek_yaw": 0.0, "floor": "ground", "near_window": true},
		{"id": "hedge_maze_2", "kind": "hedge", "label": "喷泉旁玫瑰花丛", "zone": "西园 · 玫瑰迷宫", "pos": Vector3(-30.9, COURT_Y, 3.0), "hide_pos": Vector3(-31.9, COURT_Y + 1.05, 3.0), "exit_pos": Vector3(-30.55, COURT_Y, 3.0), "peek_yaw": -PI * 0.5, "floor": "ground", "near_window": true},
		{"id": "hedge_maze_3", "kind": "hedge", "label": "古井旁荆棘丛", "zone": "西园 · 玫瑰迷宫", "pos": Vector3(-23.2, COURT_Y, -7.8), "hide_pos": Vector3(-23.2, COURT_Y + 1.05, -8.55), "exit_pos": Vector3(-23.2, COURT_Y, -7.2), "peek_yaw": PI, "floor": "ground", "near_window": true},
		{"id": "hedge_glass", "kind": "hedge", "label": "花房藤蔓暗角", "zone": "东园 · 碎玻璃花房", "pos": Vector3(30.2, COURT_Y, -6.5), "hide_pos": Vector3(30.7, COURT_Y + 1.05, -7.35), "exit_pos": Vector3(29.6, COURT_Y, -6.2), "peek_yaw": 0.0, "floor": "ground", "near_window": true},
	]


static func get_glass_zones() -> Array[Rect2]:
	return [Rect2(24.0, -7.2, 6.8, 3.6), Rect2(24.2, -1.6, 6.4, 5.8)]


static func get_library_shelves() -> Array[Rect2]:
	return [
		Rect2(-13.0, -6.4, 0.72, 3.8),
		Rect2(-13.0, 0.8, 0.72, 3.4),
		Rect2(-15.5, -6.4, 0.72, 3.8),
		Rect2(-15.5, 0.8, 0.72, 3.4),
	]


static func get_maze_hedges() -> Array[Rect2]:
	return [
		Rect2(-32.8, 12.6, 7.6, 0.75),
		Rect2(-23.2, 12.6, 5.2, 0.75),
		Rect2(-32.8, -11.4, 10.6, 0.75),
		Rect2(-29.8, 6.6, 6.4, 0.75),
		Rect2(-29.8, -0.6, 2.4, 0.75),
		Rect2(-25.4, -0.6, 2.4, 0.75),
		Rect2(-30.0, 1.2, 0.75, 4.4),
		Rect2(-23.6, 1.2, 0.75, 2.6),
		Rect2(-32.2, -5.8, 3.8, 0.75),
		Rect2(-25.0, -5.8, 3.6, 0.75),
		Rect2(-29.6, -9.6, 0.75, 2.8),
		Rect2(-21.8, 7.6, 0.75, 4.2),
	]


static func get_cellar_barrel_racks() -> Array[Rect2]:
	return [
		Rect2(-13.8, -5.2, 1.7, 3.0),
		Rect2(-9.6, -5.2, 1.7, 3.0),
		Rect2(-5.4, -5.2, 1.7, 3.0),
		Rect2(-13.8, -0.4, 1.7, 2.0),
		Rect2(-7.8, -0.4, 1.7, 2.0),
	]


static func get_sarcophagus_rects() -> Array[Rect2]:
	return [
		Rect2(0.85, -7.0, 1.30, 2.25),
		Rect2(5.85, -7.0, 1.30, 2.25),
		Rect2(0.85, -1.0, 1.30, 2.25),
		Rect2(5.85, -1.0, 1.30, 2.25),
	]


# ---------- Shared Exact Wall Rects (Unbreakable Collision + Smooth Camera Spring-Arm!) ----------

static func get_ground_wall_rects(doors: Dictionary) -> Array[Rect2]:
	var walls: Array[Rect2] = []
	var main_open: bool = bool(doors.get("main", false))
	var lib_side_open: bool = bool(doors.get("lib_side", false))
	var lib_north_open: bool = bool(doors.get("lib_north", false))
	var gal_side_open: bool = bool(doors.get("gal_side", false))
	var gal_north_open: bool = bool(doors.get("gal_north", false))
	# South facade (z = 7.50)
	walls.append(Rect2(-20.0, 7.25, 18.52, 0.50))
	walls.append(Rect2(1.48, 7.25, 18.92, 0.50))
	if not main_open: walls.append(Rect2(-1.48, 7.25, 2.96, 0.50))
	# North facade (z = -11.55)
	walls.append(Rect2(-20.0, -11.80, 4.10, 0.50))
	if not lib_north_open: walls.append(Rect2(-15.9, -11.80, 2.20, 0.50))
	walls.append(Rect2(-13.7, -11.80, 27.40, 0.50))
	if not gal_north_open: walls.append(Rect2(13.7, -11.80, 2.20, 0.50))
	walls.append(Rect2(15.9, -11.80, 4.50, 0.50))
	# West exterior wall (x = -19.80, door z: 1.7..3.9)
	walls.append(Rect2(-20.05, -11.80, 0.50, 13.50))
	if not lib_side_open: walls.append(Rect2(-20.05, 1.70, 0.50, 2.20))
	walls.append(Rect2(-20.05, 3.90, 0.50, 3.85))
	# East exterior wall (x = +20.20, door z: -8.7..-6.5)
	walls.append(Rect2(19.95, -11.80, 0.50, 3.10))
	if not gal_side_open: walls.append(Rect2(19.95, -8.70, 0.50, 2.20))
	walls.append(Rect2(19.95, -6.50, 0.50, 14.25))
	# West Banquet Hall partition wall (x = -9.55, arches z: -10.2..-7.8 & -1.25..+1.25)
	walls.append(Rect2(-9.80, -11.55, 0.50, 1.35))
	walls.append(Rect2(-9.80, -7.80, 0.50, 6.55))
	walls.append(Rect2(-9.80, 1.25, 0.50, 6.25))
	# East Banquet Hall partition wall (x = +9.55, arches z: -10.2..-7.8 & +2.45..+4.65)
	walls.append(Rect2(9.30, -11.55, 0.50, 1.35))
	walls.append(Rect2(9.30, -7.80, 0.50, 10.25))
	walls.append(Rect2(9.30, 4.65, 0.50, 2.85))
	# Front courtyard balustrade (open side gates z: 12.2..16.2)
	walls.append(Rect2(-9.05, 17.25, 18.10, 0.52))
	walls.append(Rect2(-9.05, 7.50, 0.50, 4.70))
	walls.append(Rect2(-9.05, 16.20, 0.50, 1.50))
	walls.append(Rect2(8.55, 7.50, 0.50, 4.70))
	walls.append(Rect2(8.55, 16.20, 0.50, 1.50))
	# East Gallery colonnade pillars
	for pz_v in [-6.8, -2.6, 1.6, 5.4]:
		var pz: float = float(pz_v)
		walls.append(Rect2(14.67, pz - 0.28, 0.56, 0.56))
	return walls


static func get_second_floor_wall_rects(doors: Dictionary) -> Array[Rect2]:
	var walls: Array[Rect2] = []
	var bed_open: bool = bool(doors.get("bed", false))
	var balc_open: bool = bool(doors.get("balc", false))
	var mir_balc_open: bool = bool(doors.get("mir_balc", false))
	var stu_balc_open: bool = bool(doors.get("stu_balc", false))
	# North outer walls (z = 4.55)
	walls.append(Rect2(-18.75, 4.35, 9.20, 0.45))   # Mirror hall north wall
	walls.append(Rect2(-9.55, 4.45, 2.50, 0.30))    # Overlook west rail
	walls.append(Rect2(-4.95, 4.45, 12.10, 0.30))   # Center overlook rail (leaves West spiral -7.05..-4.95 open!)
	walls.append(Rect2(7.05, 4.45, 2.50, 0.30))     # Overlook east rail
	walls.append(Rect2(9.55, 4.35, 6.45, 0.45))     # Study north wall
	# West & East outer room walls (East wall unified cleanly at x = 20.20!)
	walls.append(Rect2(-18.76, 4.40, 0.45, 10.40))
	walls.append(Rect2(19.98, -4.11, 0.45, 18.91))
	# Center Overlook <-> Master Bedroom wall (z = 7.50)
	walls.append(Rect2(-7.05, 7.28, 5.75, 0.45))
	if not bed_open: walls.append(Rect2(-1.30, 7.28, 2.60, 0.45))
	walls.append(Rect2(1.30, 7.28, 5.75, 0.45))
	# Bedroom <-> Mirror Hall & Study (x = ±7.05, open at z: 4.9..7.2 & z: 8.15..9.75!)
	walls.append(Rect2(-7.26, 7.20, 0.44, 0.95))
	walls.append(Rect2(-7.26, 9.75, 0.44, 4.90))
	walls.append(Rect2(6.82, 7.20, 0.44, 0.95))
	walls.append(Rect2(6.82, 9.75, 0.44, 4.90))
	# South French door facade (z = 14.62)
	walls.append(Rect2(-18.75, 14.40, 4.85, 0.45))
	if not mir_balc_open: walls.append(Rect2(-13.90, 14.40, 2.20, 0.45))
	walls.append(Rect2(-11.70, 14.40, 10.44, 0.45))
	if not balc_open: walls.append(Rect2(-1.26, 14.40, 2.52, 0.45))
	walls.append(Rect2(1.26, 14.40, 10.44, 0.45))
	if not stu_balc_open: walls.append(Rect2(11.70, 14.40, 2.20, 0.45))
	walls.append(Rect2(13.90, 14.40, 6.53, 0.45))
	# Veranda outer parapet rails (East parapet starts at B_STAIR bottom z=10.15!)
	walls.append(Rect2(-21.7, 17.25, 44.3, 0.35))
	walls.append(Rect2(-21.65, -2.0, 0.35, 19.6))
	walls.append(Rect2(22.25, 10.15, 0.35, 7.45))
	# East stairwell inner walls (aligned with visual x=15.72 & z=-3.90)
	walls.append(Rect2(15.51, -4.11, 0.42, 8.91))
	walls.append(Rect2(15.51, -4.11, 4.91, 0.42))
	return walls


static func get_cellar_wall_rects() -> Array[Rect2]:
	var walls: Array[Rect2] = [
		Rect2(-19.75, -10.05, 32.0, 0.50), # main cellar north wall
		Rect2(-19.75, 2.95, 32.0, 0.50),   # main cellar south wall
		# West cellar wall leaves OPEN archway at z: -9.85..-7.85 into the Well Brick Tunnel!
		Rect2(-19.75, -7.85, 0.50, 11.30),
		Rect2(11.75, -10.05, 0.50, 13.5),  # east crypt wall
		Rect2(-2.28, -9.80, 0.56, 5.60),   # cellar/crypt partition north
		Rect2(-2.28, -1.00, 0.56, 4.20),   # cellar/crypt partition south
		# Retaining wall + low under-stair solid volume beneath Library secret stair
		Rect2(-17.46, -7.80, 0.24, 8.20),
		Rect2(-19.55, -7.80, 2.25, 5.80),
		# Brick tunnel connecting NW wine cellar directly beneath the physical Rose Maze Well!
		Rect2(-28.25, -10.75, 9.00, 0.35), # tunnel north wall (inner face -10.40)
		Rect2(-28.25, -8.00, 8.70, 0.32),  # tunnel south wall (inner face -8.00)
		Rect2(-28.25, -10.75, 0.42, 3.10), # tunnel west end wall (inner face -27.83)
	]
	for rk in get_cellar_barrel_racks(): walls.append(rk)
	for sr in get_sarcophagus_rects(): walls.append(sr)
	return walls


# ---------- Ground/Floor Height Solver (Seamless 4-Level + 3 Stairs!) ----------

static func get_ground_y(pos: Vector3) -> float:
	# 1. Bell Tower platform & Exterior Belfry Stone Stair
	if pos.y > 4.0:
		if pos.x >= B_STAIR_X0 - 0.30 and pos.x <= B_STAIR_X1 + 0.30 and pos.z >= B_STAIR_Z_TOP - 0.45 and pos.z <= B_STAIR_Z_BOT + 0.45:
			var t_b := clampf((B_STAIR_Z_BOT - pos.z) / (B_STAIR_Z_BOT - B_STAIR_Z_TOP), 0.0, 1.0)
			var h_b := lerpf(BED_Y, BELL_Y, t_b)
			if pos.y > h_b - 1.55: return h_b
		if pos.y > 7.2 and pos.x >= 11.8 and pos.x <= 22.45 and pos.z >= -6.8 and pos.z <= 2.3:
			return BELL_Y

	# 2. West Spiral Staircase (exact tread-top sync, tight outer halo, zero invisible air floor!)
	var rel := Vector2(pos.x - STAIR_CX, pos.z - STAIR_CZ)
	var dist := rel.length()
	if pos.y > 3.60 and pos.x >= -7.45 and pos.x <= -4.55 and pos.z >= 4.18 and pos.z <= 5.25:
		return BED_Y
	if dist >= STAIR_R_IN - 0.16 and dist <= STAIR_R_OUT + 0.16 and pos.y > -0.2 and pos.y < 6.0:
		var a := fposmod(atan2(rel.y, rel.x), TAU)
		var tread_off := 0.04 # matches step i top = HALL_Y + rise*(i+1) in VampireCastleShowcase
		var h0 := HALL_Y + ((a / STAIR_SWEEP) + tread_off) * (BED_Y - HALL_Y)
		var best_h := h0
		var best_d := absf(h0 - pos.y)
		if a <= PI * 0.85:
			var h1 := HALL_Y + (((a + TAU) / STAIR_SWEEP) + tread_off) * (BED_Y - HALL_Y)
			if absf(h1 - pos.y) < best_d:
				best_h = h1; best_d = absf(h1 - pos.y)
		if a >= TAU - 0.35:
			var hm := HALL_Y + (((a - TAU) / STAIR_SWEEP) + tread_off) * (BED_Y - HALL_Y)
			if absf(hm - pos.y) < best_d:
				best_h = hm; best_d = absf(hm - pos.y)
		if best_d < 1.15:
			return clampf(best_h, HALL_Y, BED_Y)

	# 3. East Wing Stone Switchback Staircase
	if pos.y > -0.5 and pos.y < 5.6 and pos.x >= E_STAIR_LO_X0 - 0.25 and pos.x <= E_STAIR_HI_X1 + 0.25:
		if pos.z >= E_STAIR_LAND_Z0 - 0.25 and pos.z <= E_STAIR_Z_TOP + 0.25:
			if absf(pos.y - E_STAIR_MID_Y) < 1.65: return E_STAIR_MID_Y
		elif pos.z > E_STAIR_Z_TOP and pos.z <= E_STAIR_Z_BOT + 0.45:
			var t_e := clampf((E_STAIR_Z_BOT - pos.z) / (E_STAIR_Z_BOT - E_STAIR_Z_TOP), 0.0, 1.0)
			if pos.x < 17.95:
				var h_lo := lerpf(HALL_Y, E_STAIR_MID_Y, t_e)
				if absf(pos.y - h_lo) < 1.55: return h_lo
			else:
				var h_hi := lerpf(BED_Y, E_STAIR_MID_Y, t_e)
				if absf(pos.y - h_hi) < 1.55: return h_hi

	# 4. West Library Secret Bookcase Staircase (HALL_Y <-> CELLAR_Y)
	if pos.x >= C_STAIR_X0 - 0.25 and pos.x <= C_STAIR_X1 + 0.25 and pos.z >= C_STAIR_Z_TOP - 0.50 and pos.z <= C_STAIR_Z_BOT + 0.50:
		var t_c := clampf((pos.z - C_STAIR_Z_TOP) / (C_STAIR_Z_BOT - C_STAIR_Z_TOP), 0.0, 1.0)
		var h_c := lerpf(HALL_Y, CELLAR_Y, t_c)
		if absf(pos.y - h_c) < 2.25: return h_c

	if pos.y < -1.8: return CELLAR_Y
	if pos.y > 2.85 and pos.x >= -21.8 and pos.x <= 22.55 and pos.z >= -2.2 and pos.z <= 17.6:
		# Do NOT create an invisible glass floor over the open Banquet Hall / spiral staircase hole (z < 4.50)!
		if pos.z >= 4.50 or pos.x < -7.05 or pos.x > 7.15 or (pos.x >= E_STAIR_LO_X0 - 0.2 and pos.x <= E_STAIR_HI_X1 + 0.2):
			return BED_Y
	if pos.z >= -11.55 and pos.z <= 7.50 and pos.x >= -19.85 and pos.x <= 20.25:
		if pos.z < -7.30 and absf(pos.x) < 6.8: return DAIS_Y
		return HALL_Y
	if pos.z > 7.50 and pos.z <= 9.95 and absf(pos.x) < 3.25: return PORCH_Y
	return COURT_Y


static func get_surface(pos: Vector3) -> String:
	if pos.y < -1.8 or pos.y > 7.4: return "wet_stone"
	if pos.y > 2.85:
		if pos.z > 14.65 or pos.x < -18.55 or pos.x > 20.30: return "wet_stone"
		if (absf(pos.x) < 1.45 and pos.z > 7.75) or (pos.z > 5.55 and pos.z < 6.80): return "carpet"
		return "stone"
	if pos.z > 7.55 or pos.z < -11.60 or pos.x < -19.85 or pos.x > 20.25:
		for rz in get_glass_zones():
			if rz.has_point(Vector2(pos.x, pos.z)): return "glass"
		return "wet_stone"
	if absf(pos.x) < 1.92 and pos.z > -6.65 and pos.z < 7.45: return "carpet"
	if pos.x > 10.6 and pos.x < 15.6 and pos.z > -10.8 and pos.z < 6.5: return "carpet"
	return "stone"


static func get_zone_name(pos: Vector3) -> String:
	if pos.y < -1.8: return "地下 · 石棺地宫" if pos.x > -2.0 else "地下 · 拱顶酒窖"
	if pos.y > 7.4: return "钟楼观景台"
	if pos.y > 2.85:
		if pos.z > 14.65 or pos.x < -18.55 or pos.x > 20.30: return "二楼 · 外环露台"
		if pos.x < -7.05: return "二楼 · 镜厅衣帽间"
		if pos.x > 7.05: return "二楼 · 观星书房"
		return "二楼 · 挑廊" if pos.z < 7.50 else "二楼 · 主卧套房"
	if pos.z >= -11.55 and pos.z <= 7.50:
		if pos.x < -9.55 and pos.x >= -19.85: return "一楼 · 哥特图书馆"
		if pos.x > 9.55 and pos.x <= 20.25: return "一楼 · 猩红画廊"
		if pos.x >= -9.55 and pos.x <= 9.55: return "一楼 · 宴会大厅"
	if pos.x < -19.8: return "西园 · 迷雾玫瑰迷宫"
	if pos.x > 20.2:
		if pos.z >= -8.8 and pos.z <= 5.8 and pos.x >= 22.8 and pos.x <= 32.0: return "东园 · 碎玻璃花房"
		return "东园 · 月下墓园"
	return "北侧 · 玫瑰窗后廊" if pos.z < -11.55 else "前庭 · 雕花铁门"


static func _push_out_rect(p: Vector3, r: Rect2, radius: float, prev: Vector3) -> Vector3:
	var gr := r.grow(radius)
	# 1. Swept anti-tunneling segment check: never let fast movement skip straight through a thin wall!
	var a2 := Vector2(prev.x, prev.z)
	var b2 := Vector2(p.x, p.z)
	if (not gr.has_point(a2)) and a2.distance_squared_to(b2) > 0.0001:
		var th := _ray_rect_t(a2, b2, gr)
		if th >= 0.0 and th <= 1.0:
			var hit := a2.lerp(b2, maxf(0.0, th - 0.015))
			p.x = hit.x; p.z = hit.y
			return p
	# 2. Overlap push-out fallback if already touching/inside grown rect
	var x0 := gr.position.x
	var x1 := gr.end.x
	var z0 := gr.position.y
	var z1 := gr.end.y
	if p.x > x0 and p.x < x1 and p.z > z0 and p.z < z1:
		var dl := absf(p.x - x0)
		var dr := absf(x1 - p.x)
		var dt := absf(p.z - z0)
		var db := absf(z1 - p.z)
		var m := minf(minf(dl, dr), minf(dt, db))
		if m == dl and prev.x <= x1: p.x = x0
		elif m == dr and prev.x >= x0: p.x = x1
		elif m == dt and prev.z <= z1: p.z = z0
		else: p.z = z1
	return p


static func resolve_xz(pos: Vector3, radius: float, prev_pos: Vector3, doors: Dictionary) -> Vector3:
	var p := pos
	var secret_open: bool = bool(doors.get("secret", false))

	# ---- LEVEL 3: BELL TOWER PLATFORM ----
	if p.y > 7.2:
		if p.x >= B_STAIR_X0 - 0.15 and p.x <= B_STAIR_X1 + 0.15 and p.z >= B_STAIR_Z_TOP - 0.35 and p.z <= B_STAIR_Z_BOT + 0.35:
			p.x = clampf(p.x, B_STAIR_X0 + radius, B_STAIR_X1 - radius - 0.08)
			if p.z < B_STAIR_Z_TOP:
				p.z = maxf(p.z, -1.05 + radius)
			return p
		var on_bridge := (p.z > -1.05 and p.z < 1.25)
		var max_x := (B_STAIR_X1 - radius - 0.08) if on_bridge else (20.02 - radius)
		p.x = clampf(p.x, 12.25 + radius, max_x)
		if p.x > 20.15:
			p.z = clampf(p.z, -1.05 + radius, 1.25 - radius)
		else:
			p.z = clampf(p.z, -6.35 + radius, 1.85 - radius)
		return p

	# ---- LEVEL -1: UNDERGROUND WINE CELLAR & CRYPT ----
	if p.y < -1.8:
		if p.x < -17.35 and prev_pos.x < -17.35 and p.z < 0.35 and p.z > -7.8:
			p.x = clampf(p.x, C_STAIR_X0 + radius * 0.9, C_STAIR_X1 - radius * 0.9)
			return p
		for wr in get_cellar_wall_rects():
			p = _push_out_rect(p, wr, radius, prev_pos)
		var in_well_tunnel := (p.z <= -8.00 and p.z >= -10.50)
		var min_x := (-27.80 + radius) if in_well_tunnel else (-19.25 + radius)
		p.x = clampf(p.x, min_x, 11.72 - radius)
		var min_z := (-10.38 + radius) if p.x < -19.25 else (-9.52 + radius)
		var max_z := (-8.04 - radius) if p.x < -19.25 else (2.92 - radius)
		p.z = clampf(p.z, min_z, max_z)
		return p

	# ---- UNIFIED WEST SPIRAL STAIRCASE CONTAINMENT (zero y=2.85..3.20 gap, wider smooth 1.02m corridor!) ----
	var sp_rel := Vector2(p.x - STAIR_CX, p.z - STAIR_CZ)
	var sp_d := sp_rel.length()
	var prev_sp_d := Vector2(prev_pos.x - STAIR_CX, prev_pos.z - STAIR_CZ).length()
	if (sp_d <= STAIR_R_OUT + 0.22 or prev_sp_d <= STAIR_R_OUT + 0.16) and p.y > HALL_Y + 0.28 and p.y < BED_Y - 0.12:
		var sp_in := STAIR_R_IN + 0.16   # 0.44m (clears 0.27m turned walnut column smoothly!)
		var sp_out := STAIR_R_OUT - 0.12 # 1.46m (clears 1.52m iron balusters smoothly -> 1.02m corridor!)
		var sn := (sp_rel / maxf(sp_d, 0.001)) if sp_d > 0.001 else Vector2(1.0, 0.0)
		if sp_d < sp_in:
			p.x = STAIR_CX + sn.x * sp_in
			p.z = STAIR_CZ + sn.y * sp_in
		elif sp_d > sp_out:
			# Allow clean south step-off onto 2F Overlook opening when near top!
			if not (p.y > BED_Y - 0.55 and p.z >= 4.15 and p.x >= -6.78 and p.x <= -5.22):
				p.x = STAIR_CX + sn.x * sp_out
				p.z = STAIR_CZ + sn.y * sp_out
		return p

	# ---- LEVEL 2: OVERLOOK, BEDROOM, MIRROR HALL, STUDY, VERANDA ----
	if p.y > 2.85:
		if (p.y > 4.70 or prev_pos.x >= B_STAIR_X0 - 0.05) and p.x >= B_STAIR_X0 - 0.15 and p.x <= B_STAIR_X1 + 0.15 and p.z >= B_STAIR_Z_TOP - 0.25 and p.z <= B_STAIR_Z_BOT + 0.45:
			p.x = clampf(p.x, B_STAIR_X0 + radius, B_STAIR_X1 - radius - 0.08)
			return p
		if prev_pos.x >= E_STAIR_LO_X0 - 0.05 and prev_pos.x <= E_STAIR_HI_X1 + 0.05 and p.x >= E_STAIR_LO_X0 - 0.15 and p.x <= E_STAIR_HI_X1 + 0.15 and p.z <= E_STAIR_Z_BOT + 0.2 and p.z >= E_STAIR_LAND_Z0 - 0.15:
			p.x = clampf(p.x, E_STAIR_LO_X0 + radius, E_STAIR_HI_X1 - radius)
			p.z = maxf(p.z, E_STAIR_LAND_Z0 + radius)
			return p
		# Prevent walking off spiral top edge back into open stairwell abyss!
		if p.y >= BED_Y - 0.12 and sp_d < STAIR_R_OUT + 0.18 and p.z < 4.35:
			var sn2 := (sp_rel / maxf(sp_d, 0.001)) if sp_d > 0.001 else Vector2(0.0, 1.0)
			if sp_d < STAIR_R_IN + 0.16:
				p.x = STAIR_CX + sn2.x * (STAIR_R_IN + 0.16)
				p.z = STAIR_CZ + sn2.y * (STAIR_R_IN + 0.16)
			elif sp_d > STAIR_R_OUT - 0.12:
				p.x = STAIR_CX + sn2.x * (STAIR_R_OUT - 0.12)
				p.z = STAIR_CZ + sn2.y * (STAIR_R_OUT - 0.12)
			return p
		for wr in get_second_floor_wall_rects(doors):
			p = _push_out_rect(p, wr, radius, prev_pos)
		p = _push_out_rect(p, Rect2(-6.75, 9.95, 2.60, 2.40), radius, prev_pos)
		p = _push_out_rect(p, Rect2(5.75, 9.85, 1.25, 2.90), radius, prev_pos)
		p = _push_out_rect(p, Rect2(11.6, 8.6, 1.85, 1.05), radius, prev_pos)
		p.x = clampf(p.x, -21.4 + radius, 22.35 - radius)
		p.z = clampf(p.z, -2.0 + radius, 17.2 - radius)
		return p

	# ---- LEVEL 1: BANQUET HALL, LIBRARY, GALLERY & GROUNDS ----
	var rel := Vector2(p.x - STAIR_CX, p.z - STAIR_CZ)
	var d := rel.length()
	if d < STAIR_R_IN + 0.22 and p.y > HALL_Y - 0.1 and p.y < BED_Y + 0.5:
		var n := (rel / maxf(d, 0.001)) if d > 0.001 else Vector2(1, 0)
		p.x = STAIR_CX + n.x * (STAIR_R_IN + 0.22)
		p.z = STAIR_CZ + n.y * (STAIR_R_IN + 0.22)

	if prev_pos.x >= E_STAIR_LO_X0 - 0.05 and prev_pos.x <= E_STAIR_HI_X1 + 0.05 and p.x >= E_STAIR_LO_X0 - 0.15 and p.x <= E_STAIR_HI_X1 + 0.15 and p.z >= E_STAIR_LAND_Z0 and p.z <= E_STAIR_Z_BOT + 0.1 and p.y > 0.75:
		if p.z <= E_STAIR_Z_TOP + 0.08:
			# Mid-landing is OPEN full width so player can cross between lower & upper flights!
			p.x = clampf(p.x, E_STAIR_LO_X0 + radius, E_STAIR_HI_X1 - radius)
		elif p.x < 17.95:
			p.x = clampf(p.x, E_STAIR_LO_X0 + radius, E_STAIR_LO_X1 - radius)
		else:
			p.x = clampf(p.x, E_STAIR_HI_X0 + radius, E_STAIR_HI_X1 - radius)
		p.z = maxf(p.z, E_STAIR_LAND_Z0 + radius)
		return p

	if secret_open and p.x >= C_STAIR_X0 - 0.1 and p.x <= C_STAIR_X1 + 0.1 and p.z >= C_STAIR_Z_TOP - 0.25 and p.z <= C_STAIR_Z_BOT and prev_pos.x < -17.15:
		p.x = clampf(p.x, C_STAIR_X0 + radius * 0.9, C_STAIR_X1 - radius * 0.9)
		return p

	for wr in get_ground_wall_rects(doors):
		p = _push_out_rect(p, wr, radius, prev_pos)
	p = _push_out_rect(p, Rect2(-1.18, -3.72, 2.36, 7.44), radius, prev_pos)
	p = _push_out_rect(p, Rect2(-3.05, -8.25, 6.10, 1.00), radius, prev_pos)
	p = _push_out_rect(p, Rect2(8.15, -2.35, 1.40, 4.30), radius, prev_pos)
	for sh in get_library_shelves(): p = _push_out_rect(p, sh, radius, prev_pos)
	if not secret_open: p = _push_out_rect(p, Rect2(-19.6, -7.8, 2.35, 7.8), radius, prev_pos)
	for hg in get_maze_hedges(): p = _push_out_rect(p, hg, radius, prev_pos)

	var frel := Vector2(p.x - (-26.6), p.z - 3.2)
	if frel.length() < 1.95 + radius:
		var fn := frel.normalized() if frel.length() > 0.001 else Vector2(1, 0)
		p.x = -26.6 + fn.x * (1.95 + radius); p.z = 3.2 + fn.y * (1.95 + radius)

	# Hollow Rose Maze Well curb (N/W/E walls solid, SOUTH opening allows walking straight onto physical ladder!)
	p = _push_out_rect(p, Rect2(WELL_HOLE_X0 - 0.34, WELL_HOLE_Z0 - 0.34, 2.24, 0.34), radius, prev_pos) # North curb
	p = _push_out_rect(p, Rect2(WELL_HOLE_X0 - 0.34, WELL_HOLE_Z0, 0.34, 1.80), radius, prev_pos)        # West curb
	p = _push_out_rect(p, Rect2(WELL_HOLE_X1, WELL_HOLE_Z0, 0.34, 1.80), radius, prev_pos)               # East curb
	# Crypt shaft safety guard rails (N/S/E solid, WEST opening leads straight onto physical iron ladder!)
	p = _push_out_rect(p, Rect2(CRYPT_HOLE_X0, CRYPT_HOLE_Z0 - 0.16, 1.32, 0.18), radius, prev_pos)
	p = _push_out_rect(p, Rect2(CRYPT_HOLE_X0, CRYPT_HOLE_Z1, 1.32, 0.18), radius, prev_pos)
	p = _push_out_rect(p, Rect2(CRYPT_HOLE_X1, CRYPT_HOLE_Z0 - 0.16, 0.18, 1.52), radius, prev_pos)

	# East Glasshouse walls (open doorways: South z=5.5, North z=-8.5, West x=23.2 z=-1.5!)
	p = _push_out_rect(p, Rect2(23.0, 5.32, 3.0, 0.36), radius, prev_pos)
	p = _push_out_rect(p, Rect2(28.8, 5.32, 3.0, 0.36), radius, prev_pos)
	p = _push_out_rect(p, Rect2(23.0, -8.68, 3.0, 0.36), radius, prev_pos)
	p = _push_out_rect(p, Rect2(28.8, -8.68, 3.0, 0.36), radius, prev_pos)
	p = _push_out_rect(p, Rect2(23.02, -8.68, 0.36, 5.75), radius, prev_pos)
	p = _push_out_rect(p, Rect2(23.02, -0.05, 0.36, 5.70), radius, prev_pos)
	p = _push_out_rect(p, Rect2(31.42, -8.68, 0.36, 14.36), radius, prev_pos)

	p.x = clampf(p.x, -33.2 + radius, 33.4 - radius)
	p.z = clampf(p.z, -20.2 + radius, 22.8 - radius)
	return p


# ---------- Smooth Spring-Arm Camera Ray Clipper (Eliminates Doorway/Corner Snaps!) ----------

static func clip_camera_spring_arm(pivot: Vector3, desired: Vector3, doors: Dictionary) -> Vector3:
	var walls: Array[Rect2] = []
	var ceil_y := 40.0
	var floor_y := -5.0
	var foot_y := pivot.y - 1.18
	var on_secret_chute := (pivot.x >= C_STAIR_X0 - 0.20 and pivot.x <= C_STAIR_X1 + 0.20 and pivot.z >= C_STAIR_Z_TOP - 0.50 and pivot.z <= C_STAIR_Z_BOT + 0.50 and foot_y < 0.6)
	var on_spiral := (Vector2(pivot.x - STAIR_CX, pivot.z - STAIR_CZ).length() <= STAIR_R_OUT + 0.65 and foot_y > HALL_Y + 0.15 and foot_y < BED_Y - 0.08)
	var on_east_stair := (pivot.x >= E_STAIR_LO_X0 - 0.30 and pivot.x <= E_STAIR_HI_X1 + 0.30 and pivot.z >= E_STAIR_LAND_Z0 - 0.30 and pivot.z <= E_STAIR_Z_BOT + 0.40 and foot_y < BED_Y - 0.08)
	var on_belfry_stair := (pivot.x >= B_STAIR_X0 - 0.40 and pivot.x <= B_STAIR_X1 + 0.40 and pivot.z >= B_STAIR_Z_TOP - 0.40 and pivot.z <= B_STAIR_Z_BOT + 0.40 and foot_y > BED_Y + 0.15)
	var in_well_shaft := (pivot.x >= WELL_HOLE_X0 - 0.25 and pivot.x <= WELL_HOLE_X1 + 0.25 and pivot.z >= WELL_HOLE_Z0 - 0.25 and pivot.z <= WELL_HOLE_Z1 + 0.25 and foot_y < COURT_Y - 0.10)
	var in_crypt_shaft := (pivot.x >= CRYPT_HOLE_X0 - 0.25 and pivot.x <= CRYPT_HOLE_X1 + 0.25 and pivot.z >= CRYPT_HOLE_Z0 - 0.25 and pivot.z <= CRYPT_HOLE_Z1 + 0.25 and foot_y < HALL_Y - 0.10)
	if in_well_shaft or in_crypt_shaft:
		# Clean unobstructed vertical shaft camera inside narrow well/crypt ladder opening!
		var ddir := Vector2(0.0, 1.0) if in_well_shaft else Vector2(-1.0, 0.0)
		var sh_c := Vector2(-26.6, -9.2) if in_well_shaft else Vector2(7.45, -2.95)
		var out_sh := Vector3(sh_c.x + ddir.x * 0.62, pivot.y + 0.85, sh_c.y + ddir.y * 0.62)
		out_sh.y = clampf(out_sh.y, CELLAR_Y + 1.05, HALL_Y + 2.35)
		return out_sh
	if on_secret_chute:
		walls = [Rect2(-19.75, -10.05, 0.50, 13.5), Rect2(-17.46, -7.80, 0.24, 8.20)]
		ceil_y = 3.85
		floor_y = CELLAR_Y + 0.35
	elif on_spiral:
		# Keep camera smoothly inside the double-height Banquet Hall while climbing spiral (ZERO snap to y=4.87!)
		walls = get_ground_wall_rects(doors)
		ceil_y = 8.45
		floor_y = HALL_Y + 0.35
	elif on_east_stair:
		walls = [Rect2(15.51, -4.11, 0.42, 8.91), Rect2(15.51, -4.11, 4.91, 0.42), Rect2(19.98, -4.11, 0.45, 18.91)]
		ceil_y = 8.45
		floor_y = HALL_Y + 0.35
	elif on_belfry_stair:
		ceil_y = 22.0
		floor_y = BED_Y + 0.35
	elif foot_y < -1.8:
		walls = get_cellar_wall_rects()
		ceil_y = -1.32 if pivot.x < -19.25 else -0.68
		floor_y = CELLAR_Y + 0.35
	elif foot_y > 7.2:
		ceil_y = 22.0
		floor_y = BELL_Y + 0.45
	elif foot_y > 2.85:
		walls = get_second_floor_wall_rects(doors)
		ceil_y = 8.45
		floor_y = BED_Y + 0.42
	else:
		walls = get_ground_wall_rects(doors)
		# Only low ceiling in side wings when camera is inside wings
		if pivot.z >= -11.55 and pivot.z <= 7.50 and pivot.x >= -19.85 and pivot.x <= 20.25:
			ceil_y = 8.45 if absf(pivot.x) < 9.55 else 3.92
		floor_y = HALL_Y + 0.35 if (pivot.z <= 7.50 and absf(pivot.x) <= 20.2) else COURT_Y + 0.35

	var a2 := Vector2(pivot.x, pivot.z)
	var b2 := Vector2(desired.x, desired.z)
	var best_t := 1.0
	for wr in walls:
		# Ignore low furniture boxes/railings so camera glides cleanly over railings/beds
		if wr.size.x < 0.36 and wr.size.y < 0.36: continue
		if wr.position.y >= 17.0 or (pivot.y > 2.85 and wr.position.y <= 4.50 and wr.size.y <= 0.32): continue
		var t_hit := _ray_rect_t(a2, b2, wr.grow(0.18))
		if t_hit >= 0.0 and t_hit < best_t:
			best_t = t_hit
	best_t = clampf(best_t - 0.04, 0.16, 1.0)
	var out := pivot.lerp(desired, best_t)
	# Never let camera sink beneath ANY stair tread behind the player (skip while climbing spiral under 2F overlook!)
	var step_floor_y := HALL_Y if on_spiral else get_ground_y(Vector3(out.x, pivot.y, out.z))
	out.y = clampf(out.y, maxf(floor_y, step_floor_y + 0.52), ceil_y)
	return out


static func _ray_rect_t(a: Vector2, b: Vector2, r: Rect2) -> float:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	var p := [-d.x, d.x, -d.y, d.y]
	var q := [a.x - r.position.x, r.end.x - a.x, a.y - r.position.y, r.end.y - a.y]
	for i in range(4):
		var pi: float = float(p[i])
		var qi: float = float(q[i])
		if absf(pi) < 0.00001:
			if qi < 0.0: return -1.0
		else:
			var rt := qi / pi
			if pi < 0.0:
				if rt > t1: return -1.0
				if rt > t0: t0 = rt
			else:
				if rt < t0: return -1.0
				if rt < t1: t1 = rt
	return t0 if (t0 <= t1 and t0 > 0.001) else -1.0


static func build_nav_graph() -> Dictionary:
	var nodes: Dictionary = {
		"c_front": Vector3(0.0, COURT_Y, 12.2), "c_south": Vector3(0.0, COURT_Y, 16.0),
		"c_porch": Vector3(0.0, PORCH_Y, 8.6), "c_w_gate": Vector3(-8.8, COURT_Y, 14.2),
		"c_e_gate": Vector3(8.8, COURT_Y, 14.2), "c_apron_s": Vector3(0.0, COURT_Y, 19.6),
		"c_apron_w": Vector3(-16.0, COURT_Y, 18.8), "c_apron_e": Vector3(16.0, COURT_Y, 18.8),
		"m_se": Vector3(-20.8, COURT_Y, 14.4), "m_s_gap": Vector3(-24.2, COURT_Y, 10.6),
		"m_s_outer": Vector3(-24.2, COURT_Y, 14.4), "m_f_e": Vector3(-21.8, COURT_Y, 4.4),
		"m_f_se": Vector3(-22.6, COURT_Y, 8.6), "m_f_ne": Vector3(-21.8, COURT_Y, -2.6),
		"m_f_s": Vector3(-26.6, COURT_Y, 8.6), "m_f_sw": Vector3(-31.2, COURT_Y, 8.6),
		"m_f_w": Vector3(-31.2, COURT_Y, 3.2), "m_f_nw": Vector3(-31.2, COURT_Y, -2.6),
		"m_f_n": Vector3(-26.4, COURT_Y, -2.6), "m_lib_door": Vector3(-21.2, COURT_Y, 2.8),
		"m_well": Vector3(-26.6, COURT_Y, -7.55), "m_ne": Vector3(-21.4, COURT_Y, -7.2),
		"m_n_out": Vector3(-21.0, COURT_Y, -14.2),
		"n_lib": Vector3(-14.8, COURT_Y, -14.0), "n_mid": Vector3(0.0, COURT_Y, -15.2),
		"n_gal": Vector3(14.8, COURT_Y, -14.0), "n_e_cor": Vector3(22.0, COURT_Y, -14.0),
		"g_sw": Vector3(21.6, COURT_Y, 14.2), "g_s": Vector3(27.4, COURT_Y, 8.8),
		"g_in_s": Vector3(27.4, COURT_Y, 2.8), "g_in_c": Vector3(27.4, COURT_Y, -1.5),
		"g_in_n": Vector3(27.4, COURT_Y, -6.2), "g_n": Vector3(27.4, COURT_Y, -12.0),
		"g_gal_door": Vector3(21.6, COURT_Y, -7.6), "g_w_side": Vector3(21.3, COURT_Y, -1.8),
		"h_door": Vector3(0.0, HALL_Y, 5.8), "h_sw": Vector3(-3.6, HALL_Y, 5.2),
		"h_se": Vector3(3.6, HALL_Y, 5.2), "h_w_mid": Vector3(-5.0, HALL_Y, 0.0),
		"h_e_mid": Vector3(5.0, HALL_Y, 0.0), "h_nw": Vector3(-4.5, HALL_Y, -5.8),
		"h_ne": Vector3(4.5, HALL_Y, -5.8), "h_bar": Vector3(0.0, HALL_Y, -5.6),
		"h_arch_nw": Vector3(-8.2, HALL_Y, -9.0), "h_arch_w": Vector3(-8.2, HALL_Y, 0.0),
		"h_arch_ne": Vector3(8.2, HALL_Y, -9.0), "h_arch_e": Vector3(8.2, HALL_Y, 3.55),
		"h_crypt_grate": Vector3(6.25, HALL_Y, -2.95), "h_sp_base": Vector3(-3.7, HALL_Y, 3.1),
		"l_arch_nw": Vector3(-11.0, HALL_Y, -9.0), "l_arch_w": Vector3(-11.0, HALL_Y, 0.0),
		"l_n_aisle": Vector3(-14.2, HALL_Y, -8.8), "l_mid": Vector3(-14.2, HALL_Y, -1.2),
		"l_s_aisle": Vector3(-14.2, HALL_Y, 5.2), "l_w_door": Vector3(-18.2, HALL_Y, 2.8),
		"l_n_door": Vector3(-14.8, HALL_Y, -10.4), "l_secret": Vector3(-18.35, HALL_Y, -8.0),
		"l_w_far": Vector3(-17.2, HALL_Y, -1.4),
		"e_arch_ne": Vector3(11.0, HALL_Y, -9.0), "e_arch_e": Vector3(11.0, HALL_Y, 3.55),
		"e_chapel": Vector3(13.0, HALL_Y, -8.8), "e_mid": Vector3(13.6, HALL_Y, -1.5),
		"e_s": Vector3(13.6, HALL_Y, 4.6), "e_st_pre": Vector3(13.6, HALL_Y, 6.4),
		"e_door": Vector3(18.6, HALL_Y, -7.6),
		"e_n_door": Vector3(14.8, HALL_Y, -10.4), "e_st_bot": Vector3(16.90, HALL_Y, 6.4),
		"e_st_mid": Vector3(17.95, E_STAIR_MID_Y, -2.5),
		"u_st_bot": Vector3(-18.35, CELLAR_Y, 0.8), "u_well": Vector3(-26.6, CELLAR_Y, -8.65),
		"u_tun_mid": Vector3(-21.8, CELLAR_Y, -8.90), "u_w_corner": Vector3(-15.8, CELLAR_Y, -8.8),
		"u_w_s": Vector3(-15.5, CELLAR_Y, 1.4), "u_w_n": Vector3(-11.5, CELLAR_Y, -7.2),
		"u_w_gap": Vector3(-10.8, CELLAR_Y, -1.3), "u_w_mid": Vector3(-6.6, CELLAR_Y, -1.3),
		"u_w_e": Vector3(-2.9, CELLAR_Y, -2.6), "u_w_s2": Vector3(-10.8, CELLAR_Y, 2.0),
		"u_arch": Vector3(-2.0, CELLAR_Y, -2.6), "u_e_c": Vector3(3.8, CELLAR_Y, -2.6),
		"u_e_n": Vector3(3.8, CELLAR_Y, -8.2), "u_e_s": Vector3(3.8, CELLAR_Y, 1.8),
		"u_crypt": Vector3(6.35, CELLAR_Y, -2.95),
		"f2_sp_top": Vector3(-5.85, BED_Y, 5.4), "f2_ov_c": Vector3(0.0, BED_Y, 6.0),
		"f2_ov_e": Vector3(5.6, BED_Y, 6.0), "f2_bed_door": Vector3(0.0, BED_Y, 8.2),
		"f2_bed_c": Vector3(0.0, BED_Y, 11.4), "f2_bed_w": Vector3(-2.8, BED_Y, 11.2),
		"f2_bed_nw": Vector3(-5.6, BED_Y, 8.95), "f2_bed_ne": Vector3(5.6, BED_Y, 8.95),
		"f2_balc": Vector3(0.0, BED_Y, 15.8), "f2_mir_ov": Vector3(-9.2, BED_Y, 6.0),
		"f2_mir_c": Vector3(-12.8, BED_Y, 9.8), "f2_mir_s": Vector3(-12.8, BED_Y, 13.0),
		"f2_mir_w": Vector3(-16.4, BED_Y, 9.8), "f2_mir_balc": Vector3(-12.8, BED_Y, 16.0),
		"f2_stu_ov": Vector3(9.2, BED_Y, 6.0), "f2_stu_c": Vector3(12.8, BED_Y, 11.4),
		"f2_stu_e": Vector3(17.8, BED_Y, 11.4), "f2_st_top": Vector3(19.00, BED_Y, 6.2),
		"f2_stu_balc": Vector3(12.8, BED_Y, 16.0), "f2_ver_e": Vector3(21.35, BED_Y, 15.6),
		"f2_ver_ebot": Vector3(21.35, BED_Y, 10.6), "f2_ver_w": Vector3(-19.8, BED_Y, 15.6),
		"bt_top": Vector3(21.35, BELL_Y, 0.2), "bt_bell": Vector3(16.0, BELL_Y, -2.2),
	}
	var pairs := [
		["c_porch", "c_front"], ["c_front", "c_south"], ["c_south", "c_w_gate"], ["c_south", "c_e_gate"],
		["c_w_gate", "m_se"], ["c_e_gate", "g_sw"], ["c_apron_w", "c_apron_s"], ["c_apron_s", "c_apron_e"],
		["c_apron_w", "m_se"], ["c_apron_e", "g_sw"], ["m_se", "m_s_outer"], ["m_s_outer", "m_s_gap"],
		["m_s_gap", "m_f_s"], ["m_s_gap", "m_f_se"], ["m_f_se", "m_f_s"], ["m_f_se", "m_f_e"],
		["m_f_s", "m_f_sw"], ["m_f_sw", "m_f_w"], ["m_f_w", "m_f_nw"], ["m_f_nw", "m_f_n"],
		["m_f_e", "m_lib_door"], ["m_f_e", "m_f_ne"], ["m_f_ne", "m_f_n"], ["m_f_n", "m_well"], ["m_well", "m_ne"],
		["m_ne", "m_n_out"], ["m_n_out", "n_lib"], ["n_lib", "n_mid"], ["n_mid", "n_gal"],
		["n_gal", "n_e_cor"], ["n_e_cor", "g_n"], ["n_e_cor", "g_gal_door"], ["g_sw", "g_s"],
		["g_s", "g_in_s"], ["g_in_s", "g_in_c"], ["g_in_c", "g_in_n"], ["g_in_n", "g_n"],
		["g_in_c", "g_w_side"], ["g_w_side", "g_gal_door"], ["g_w_side", "g_sw"],
		["c_porch", "h_door"], ["m_lib_door", "l_w_door"], ["n_lib", "l_n_door"],
		["g_gal_door", "e_door"], ["n_gal", "e_n_door"],
		["h_door", "h_sw"], ["h_door", "h_se"], ["h_sw", "h_sp_base"], ["h_sw", "h_w_mid"],
		["h_se", "h_e_mid"], ["h_se", "h_arch_e"], ["h_w_mid", "h_arch_w"], ["h_w_mid", "h_nw"],
		["h_e_mid", "h_ne"], ["h_e_mid", "h_crypt_grate"], ["h_nw", "h_bar"], ["h_ne", "h_bar"],
		["h_nw", "h_arch_nw"], ["h_ne", "h_arch_ne"],
		["h_arch_nw", "l_arch_nw"], ["h_arch_w", "l_arch_w"], ["h_arch_ne", "e_arch_ne"], ["h_arch_e", "e_arch_e"],
		["l_arch_nw", "l_n_aisle"], ["l_n_aisle", "l_n_door"], ["l_n_aisle", "l_secret"], ["l_n_aisle", "l_mid"],
		["l_arch_w", "l_mid"], ["l_mid", "l_w_far"], ["l_w_far", "l_w_door"], ["l_mid", "l_s_aisle"], ["l_s_aisle", "l_w_door"],
		["e_arch_ne", "e_chapel"], ["e_chapel", "e_n_door"], ["e_chapel", "e_door"], ["e_chapel", "e_mid"],
		["e_door", "e_mid"], ["e_mid", "e_s"], ["e_arch_e", "e_s"], ["e_s", "e_st_pre"], ["e_st_pre", "e_st_bot"],
		["h_sp_base", "f2_sp_top"], ["e_st_bot", "e_st_mid"], ["e_st_mid", "f2_st_top"],
		["l_secret", "u_st_bot"], ["m_well", "u_well"], ["h_crypt_grate", "u_crypt"],
		["f2_ver_ebot", "bt_top"], ["bt_top", "bt_bell"],
		["u_st_bot", "u_w_s"], ["u_w_s", "u_w_s2"], ["u_w_s2", "u_w_gap"],
		["u_well", "u_tun_mid"], ["u_tun_mid", "u_w_corner"], ["u_w_corner", "u_w_n"],
		["u_w_n", "u_w_gap"], ["u_w_gap", "u_w_mid"], ["u_w_mid", "u_w_e"], ["u_w_e", "u_arch"], ["u_arch", "u_e_c"], ["u_e_c", "u_e_n"], ["u_e_c", "u_e_s"], ["u_e_c", "u_crypt"],
		["f2_sp_top", "f2_ov_c"], ["f2_ov_c", "f2_ov_e"], ["f2_ov_c", "f2_bed_door"],
		["f2_sp_top", "f2_mir_ov"], ["f2_ov_e", "f2_stu_ov"],
		["f2_bed_door", "f2_bed_c"], ["f2_bed_door", "f2_bed_nw"], ["f2_bed_door", "f2_bed_ne"],
		["f2_bed_c", "f2_bed_w"], ["f2_bed_c", "f2_balc"], ["f2_bed_nw", "f2_mir_c"],
		["f2_mir_ov", "f2_mir_c"], ["f2_mir_c", "f2_mir_w"], ["f2_mir_c", "f2_mir_s"], ["f2_mir_s", "f2_mir_balc"],
		["f2_bed_ne", "f2_stu_c"], ["f2_stu_ov", "f2_stu_c"], ["f2_stu_c", "f2_stu_e"],
		["f2_stu_e", "f2_st_top"], ["f2_stu_c", "f2_stu_balc"], ["f2_balc", "f2_mir_balc"],
		["f2_balc", "f2_stu_balc"], ["f2_mir_balc", "f2_ver_w"], ["f2_stu_balc", "f2_ver_e"], ["f2_ver_e", "f2_ver_ebot"],
	]
	var edges: Dictionary = {}
	for k in nodes.keys(): edges[k] = []
	for pair in pairs:
		(edges[String(pair[0])] as Array).append(String(pair[1]))
		(edges[String(pair[1])] as Array).append(String(pair[0]))
	return {"nodes": nodes, "edges": edges}


static func nearest_nav_node(graph: Dictionary, pos: Vector3) -> String:
	var nodes: Dictionary = graph["nodes"]
	var best_id := "h_door"
	var best_d := 1e9
	for k in nodes.keys():
		var np: Vector3 = nodes[k]
		var score := Vector2(np.x - pos.x, np.z - pos.z).length() + absf(np.y - pos.y) * 2.8
		if score < best_d:
			best_d = score; best_id = String(k)
	return best_id


static func find_path(graph: Dictionary, from_pos: Vector3, to_pos: Vector3) -> Array[Vector3]:
	var nodes: Dictionary = graph["nodes"]
	var edges: Dictionary = graph["edges"]
	var start := nearest_nav_node(graph, from_pos)
	var goal := nearest_nav_node(graph, to_pos)
	if start == goal: return [to_pos]
	var dist := {start: 0.0}
	var prev := {}
	var open: Array[String] = [start]
	var visited := {}
	while not open.is_empty():
		var best_i := 0
		var best_f := 1e9
		var gp: Vector3 = nodes[goal]
		for i in range(open.size()):
			var cid: String = open[i]
			var f := float(dist.get(cid, 1e9)) + (nodes[cid] as Vector3).distance_to(gp)
			if f < best_f: best_f = f; best_i = i
		var cur: String = open[best_i]
		open.remove_at(best_i)
		if cur == goal: break
		if visited.has(cur): continue
		visited[cur] = true
		var cp: Vector3 = nodes[cur]
		for n_raw in edges.get(cur, []):
			var nid := String(n_raw)
			if visited.has(nid): continue
			var nd := float(dist[cur]) + cp.distance_to(nodes[nid] as Vector3)
			if nd < float(dist.get(nid, 1e9)):
				dist[nid] = nd; prev[nid] = cur
				if not open.has(nid): open.append(nid)
	var rev: Array[Vector3] = []
	if not prev.has(goal): return [to_pos]
	var step := goal
	while step != start:
		rev.append(nodes[step] as Vector3)
		if not prev.has(step): break
		step = String(prev[step])
	rev.reverse(); rev.append(to_pos)
	return rev


static func is_los_blocked(a: Vector3, b: Vector3) -> bool:
	if absf(a.y - b.y) > 2.4: return true
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	if a.y < -1.8:
		for rk in get_cellar_barrel_racks():
			if _ray_rect_t(a2, b2, rk) >= 0.0: return true
		return false
	if a.y > 2.85 and a.y < 7.4:
		for wr in get_second_floor_wall_rects({}):
			if _ray_rect_t(a2, b2, wr) >= 0.0: return true
		return false
	for hg in get_maze_hedges():
		if _ray_rect_t(a2, b2, hg) >= 0.0: return true
	for sh in get_library_shelves():
		if _ray_rect_t(a2, b2, sh) >= 0.0: return true
	for wr in get_ground_wall_rects({"main": true, "lib_side": true, "lib_north": true, "gal_side": true, "gal_north": true}):
		if _ray_rect_t(a2, b2, wr) >= 0.0: return true
	return false
