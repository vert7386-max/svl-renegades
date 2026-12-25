extends Node

# Global WorldHub Autoload: Connects all 5 independent pure-PBR showcase scenes via
# bespoke themed physical portal kiosks (E interact) + 5-postcard travel selector modal
# + dreamy fade transition + persistent character & audio preferences.
#
# All 5 standalone .bat launchers remain untouched and work identically.

const CARD_DIR := "res://assets/textures/hub/"
const COAST_SAVE_PATH := "user://coralbay_regatta.cfg"
const SNACK_SAVE_PATH := "user://lantern_alley_bbq.cfg"
const CASTLE_SAVE_PATH := "user://vampire_castle_hunt.cfg"
const ABYSS_SAVE_PATH := "user://abyss_dome_sub.cfg"
const MIRAGE_SAVE_PATH := "user://mirage_temple.cfg"
const ALPINE_SAVE_PATH := "user://alpine_peak.cfg"

const SCENES := [
	{
		"id": "mirage",
		"title": "琉璃沙海 · 镜面光柱神殿",
		"portal_name": "鎏金日晷方尖碑亭",
		"tagline": "大漠冲沙 · 折射分光 · 绿洲复苏",
		"scene": "res://scenes/showcase/MirageTemple.tscn",
		"card": "card_mirage.png",
		"accent": Color(0.96, 0.72, 0.28),
	},
	{
		"id": "castle",
		"title": "绯红庄园 · 血夜盛宴",
		"portal_name": "鎏金落地镜门",
		"tagline": "古堡壁炉 · 血月长廊 · 阁楼卧室",
		"scene": "res://scenes/showcase/VampireCastle.tscn",
		"card": "card_castle.png",
		"accent": Color(0.86, 0.34, 0.38),
	},
	{
		"id": "abyss",
		"title": "渊蓝温室 · 潮汐穹顶",
		"portal_name": "黄铜潜水舱门",
		"tagline": "海底玻璃 · 巨鲸水母 · 空中悬桥",
		"scene": "res://scenes/showcase/AbyssDome.tscn",
		"card": "card_abyss.png",
		"accent": Color(0.28, 0.76, 0.94),
	},
	{
		"id": "snackstreet",
		"title": "枕河灯巷 · 烟火夜市",
		"portal_name": "朱漆灯笼旅亭",
		"tagline": "江南水巷 · 炭火烤串 · 放莲花灯",
		"scene": "res://scenes/showcase/LanternAlley.tscn",
		"card": "card_snackstreet.png",
		"accent": Color(0.96, 0.62, 0.28),
	},
	{
		"id": "coast",
		"title": "椰风白湾 · 汽艇竞速",
		"portal_name": "海岸白木邮亭",
		"tagline": "白沙碧海 · 汽艇加速 · 登高灯塔",
		"scene": "res://scenes/showcase/CoralBay.tscn",
		"card": "card_coast.png",
		"accent": Color(0.24, 0.78, 0.84),
	},
	{
		"id": "alpine",
		"title": "云巅雪境 · 缆车木屋",
		"portal_name": "雪山红白缆车邮亭",
		"tagline": "三线雪场 · 单板公园 · 缆车温泉",
		"scene": "res://scenes/showcase/AlpinePeak.tscn",
		"card": "card_alpine.png",
		"accent": Color(0.56, 0.80, 0.98),
	},
]

# Persistent cross-scene traveler state
var saved_char_id := ""
var saved_sfx_on := true
var saved_bgm_on := false
var last_scene_id := ""
var arriving_from_portal := false

# Persistent CoralBay Regatta progress (0=none, 1=bronze, 2=silver, 3=gold)
var coast_best_times := {"casual": -1.0, "advanced": -1.0}
var coast_best_scores := {"casual": 0, "advanced": 0}
var coast_best_cups := {"casual": 0, "advanced": 0}
var coast_sail_skin := "classic"

# Persistent LanternAlley BBQ Stall progress (0=none, 1..3 stars)
var snack_best_revenue := 0
var snack_best_stars := 0
var snack_coins := 0
var snack_stove_lv := 1
var snack_upgrades := {
	"lanterns": false,
	"umbrellas": false,
	"bridge_lights": false,
	"fireworks": false,
}

# Persistent VampireCastle Hide-and-Seek / Hunter progress (seals: hunter_won, hider_won)
var castle_hunter_wins := 0
var castle_hider_wins := 0
var castle_best_hunter_time := -1.0
var castle_best_reveals := 0
var castle_best_caught := 0

# Persistent AbyssDome Submarine Observation progress (seals: navigator >= 6 codex, naturalist = 10 codex + 5 relics)
var abyss_codex_grades := {}
var abyss_relics: Array[String] = []
var abyss_best_challenge := 0

# Persistent MirageTemple Optics & Oasis progress (seals: traveler >= 3 temples, oasis_caller = revived)
var mirage_solved_count := 0
var mirage_oasis_revived := false
var mirage_best_time := -1.0

# Persistent AlpinePeak Ski Resort progress (seals: rider = 300m+ run finished, king = all 3 routes + A/S or high score)
var alpine_best_time := -1.0
var alpine_best_trick_score := 0
var alpine_best_gates := 0
var alpine_best_rank := ""
var alpine_routes_cleared: Array[String] = []
var alpine_runs_finished := 0

var _menu_open := false
var _opened_frame := -1
var _transition_busy := false
var _current_scene_id := ""
var _card_cache := {}
var _shimmer_mats: Array[Dictionary] = []

var _canvas: CanvasLayer
var _modal_dim: ColorRect
var _cards_row: GridContainer
var _subtitle_lbl: Label
var _fade_rect: ColorRect
var _sfx_player: AudioStreamPlayer
var _wav_whoosh: AudioStreamWAV


func _ready() -> void:
	load_coast_progress()
	load_snack_progress()
	load_castle_progress()
	load_abyss_progress()
	load_mirage_progress()
	load_alpine_progress()
	_build_overlay()
	_init_audio()


func load_coast_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(COAST_SAVE_PATH) != OK:
		return
	for m in ["casual", "advanced"]:
		coast_best_times[m] = float(cfg.get_value("regatta", m + "_best_time", -1.0))
		coast_best_scores[m] = int(cfg.get_value("regatta", m + "_best_score", 0))
		coast_best_cups[m] = int(cfg.get_value("regatta", m + "_best_cup", 0))
	coast_sail_skin = String(cfg.get_value("regatta", "sail_skin", "classic"))


func save_coast_progress() -> void:
	var cfg := ConfigFile.new()
	for m in ["casual", "advanced"]:
		cfg.set_value("regatta", m + "_best_time", float(coast_best_times.get(m, -1.0)))
		cfg.set_value("regatta", m + "_best_score", int(coast_best_scores.get(m, 0)))
		cfg.set_value("regatta", m + "_best_cup", int(coast_best_cups.get(m, 0)))
	cfg.set_value("regatta", "sail_skin", coast_sail_skin)
	cfg.save(COAST_SAVE_PATH)


func get_coast_best_trophy() -> int:
	return maxi(int(coast_best_cups.get("casual", 0)), int(coast_best_cups.get("advanced", 0)))


func get_coast_trophy_for_mode(mode: String) -> int:
	return int(coast_best_cups.get(mode, 0))


func get_coast_best_time(mode: String) -> float:
	return float(coast_best_times.get(mode, -1.0))


func get_coast_best_score(mode: String) -> int:
	return int(coast_best_scores.get(mode, 0))


func record_coast_race(mode: String, time_sec: float, cup: int, score := 0) -> bool:
	var prev_t := float(coast_best_times.get(mode, -1.0))
	var prev_s := int(coast_best_scores.get(mode, 0))
	var prev_c := int(coast_best_cups.get(mode, 0))
	var is_new_time := (prev_t < 0.0) or (time_sec < prev_t)
	var is_new_score := score > prev_s
	if is_new_time:
		coast_best_times[mode] = time_sec
	if is_new_score:
		coast_best_scores[mode] = score
	if cup > prev_c:
		coast_best_cups[mode] = cup
	save_coast_progress()
	return is_new_score or (score == 0 and is_new_time)


func set_coast_sail_skin(skin_id: String) -> void:
	coast_sail_skin = skin_id
	save_coast_progress()


func load_snack_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SNACK_SAVE_PATH) != OK:
		return
	snack_best_revenue = int(cfg.get_value("bbq", "best_revenue", 0))
	snack_best_stars = int(cfg.get_value("bbq", "best_stars", 0))
	snack_coins = int(cfg.get_value("bbq", "coins", 0))
	snack_stove_lv = clampi(int(cfg.get_value("bbq", "stove_lv", 1)), 1, 3)
	for k in ["lanterns", "umbrellas", "bridge_lights", "fireworks"]:
		snack_upgrades[k] = bool(cfg.get_value("bbq", "upg_" + k, false))


func save_snack_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("bbq", "best_revenue", snack_best_revenue)
	cfg.set_value("bbq", "best_stars", snack_best_stars)
	cfg.set_value("bbq", "coins", snack_coins)
	cfg.set_value("bbq", "stove_lv", snack_stove_lv)
	for k in ["lanterns", "umbrellas", "bridge_lights", "fireworks"]:
		cfg.set_value("bbq", "upg_" + k, bool(snack_upgrades.get(k, false)))
	cfg.save(SNACK_SAVE_PATH)


func get_snack_best_stars() -> int:
	return snack_best_stars


func get_snack_best_revenue() -> int:
	return snack_best_revenue


func record_snack_round(revenue: int, stars: int) -> bool:
	var is_new := revenue > snack_best_revenue
	if is_new:
		snack_best_revenue = revenue
	if stars > snack_best_stars:
		snack_best_stars = stars
	save_snack_progress()
	return is_new


func set_snack_economy(coins: int, stove_lv: int, upgrades: Dictionary) -> void:
	snack_coins = maxi(0, coins)
	snack_stove_lv = clampi(stove_lv, 1, 3)
	for k in ["lanterns", "umbrellas", "bridge_lights", "fireworks"]:
		snack_upgrades[k] = bool(upgrades.get(k, false))
	save_snack_progress()


func load_castle_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CASTLE_SAVE_PATH) != OK:
		return
	castle_hunter_wins = int(cfg.get_value("hunt", "hunter_wins", 0))
	castle_hider_wins = int(cfg.get_value("hunt", "hider_wins", 0))
	castle_best_hunter_time = float(cfg.get_value("hunt", "best_hunter_time", -1.0))
	castle_best_reveals = int(cfg.get_value("hunt", "best_reveals", 0))
	castle_best_caught = int(cfg.get_value("hunt", "best_caught", 0))


func save_castle_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("hunt", "hunter_wins", castle_hunter_wins)
	cfg.set_value("hunt", "hider_wins", castle_hider_wins)
	cfg.set_value("hunt", "best_hunter_time", castle_best_hunter_time)
	cfg.set_value("hunt", "best_reveals", castle_best_reveals)
	cfg.set_value("hunt", "best_caught", castle_best_caught)
	cfg.save(CASTLE_SAVE_PATH)


func record_castle_match(mode_name: String, win: bool, time_sec: float, score_val: int, reveals: int) -> bool:
	var is_new := false
	if mode_name == "hunter":
		if score_val > castle_best_caught:
			castle_best_caught = score_val
			is_new = true
		if reveals > castle_best_reveals:
			castle_best_reveals = reveals
		if win:
			castle_hunter_wins += 1
			if castle_best_hunter_time < 0.0 or time_sec < castle_best_hunter_time:
				castle_best_hunter_time = time_sec
				is_new = true
	elif mode_name == "hider" and win:
		if castle_hider_wins == 0:
			is_new = true
		castle_hider_wins += 1
	save_castle_progress()
	return is_new


func load_abyss_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ABYSS_SAVE_PATH) != OK:
		return
	abyss_best_challenge = int(cfg.get_value("abyss", "best_challenge", 0))
	abyss_codex_grades.clear()
	var keys: PackedStringArray = cfg.get_section_keys("codex") if cfg.has_section("codex") else PackedStringArray()
	for k in keys:
		var g_val := String(cfg.get_value("codex", k, ""))
		var sc_val := int(cfg.get_value("codex_score", k, 0)) if cfg.has_section("codex_score") else 0
		if g_val != "":
			abyss_codex_grades[String(k)] = {"grade": g_val, "score": sc_val}
	abyss_relics.clear()
	var raw_relics: Variant = cfg.get_value("abyss", "relics", PackedStringArray())
	if raw_relics is PackedStringArray or raw_relics is Array:
		for r in raw_relics:
			var rs := String(r)
			if rs != "" and not abyss_relics.has(rs):
				abyss_relics.append(rs)


func save_abyss_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("abyss", "best_challenge", abyss_best_challenge)
	cfg.set_value("abyss", "relics", PackedStringArray(abyss_relics))
	for k in abyss_codex_grades:
		var rec: Dictionary = abyss_codex_grades[k]
		cfg.set_value("codex", String(k), String(rec.get("grade", "C")))
		cfg.set_value("codex_score", String(k), int(rec.get("score", 0)))
	cfg.save(ABYSS_SAVE_PATH)


func get_abyss_codex_count() -> int:
	return abyss_codex_grades.size()


func get_abyss_relic_count() -> int:
	return abyss_relics.size()


func has_abyss_navigator_seal() -> bool:
	return abyss_codex_grades.size() >= 6


func has_abyss_naturalist_seal() -> bool:
	return abyss_codex_grades.size() >= 10 and abyss_relics.size() >= 5


func record_abyss_progress(codex_grades: Dictionary, relics: Array[String], challenge_score: int) -> bool:
	var is_new := false
	for k in codex_grades:
		var ks := String(k)
		var rec: Dictionary = codex_grades[k]
		var prev: Dictionary = abyss_codex_grades.get(ks, {})
		if int(rec.get("score", 0)) > int(prev.get("score", -1)):
			abyss_codex_grades[ks] = {"grade": String(rec.get("grade", "C")), "score": int(rec.get("score", 0))}
			is_new = true
	for r in relics:
		var rs := String(r)
		if rs != "" and not abyss_relics.has(rs):
			abyss_relics.append(rs)
			is_new = true
	if challenge_score > abyss_best_challenge:
		abyss_best_challenge = challenge_score
		is_new = true
	save_abyss_progress()
	return is_new


func load_mirage_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(MIRAGE_SAVE_PATH) != OK:
		return
	mirage_solved_count = clampi(int(cfg.get_value("mirage", "solved_count", 0)), 0, 5)
	mirage_oasis_revived = bool(cfg.get_value("mirage", "oasis_revived", false))
	mirage_best_time = float(cfg.get_value("mirage", "best_time", -1.0))


func save_mirage_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("mirage", "solved_count", mirage_solved_count)
	cfg.set_value("mirage", "oasis_revived", mirage_oasis_revived)
	cfg.set_value("mirage", "best_time", mirage_best_time)
	cfg.save(MIRAGE_SAVE_PATH)


func has_mirage_traveler_seal() -> bool:
	return mirage_solved_count >= 3


func has_mirage_oasis_seal() -> bool:
	return mirage_oasis_revived


func record_mirage_progress(solved_count: int, oasis_revived: bool, best_time_sec := -1.0) -> bool:
	var is_new := false
	if solved_count > mirage_solved_count:
		mirage_solved_count = clampi(solved_count, 0, 5)
		is_new = true
	if oasis_revived and not mirage_oasis_revived:
		mirage_oasis_revived = true
		is_new = true
	if best_time_sec > 0.0 and (mirage_best_time < 0.0 or best_time_sec < mirage_best_time):
		mirage_best_time = best_time_sec
		is_new = true
	save_mirage_progress()
	return is_new


func load_alpine_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ALPINE_SAVE_PATH) != OK:
		return
	alpine_best_time = float(cfg.get_value("alpine", "best_time", -1.0))
	alpine_best_trick_score = int(cfg.get_value("alpine", "best_trick_score", 0))
	alpine_best_gates = int(cfg.get_value("alpine", "best_gates", 0))
	alpine_best_rank = String(cfg.get_value("alpine", "best_rank", ""))
	alpine_runs_finished = int(cfg.get_value("alpine", "runs_finished", 0))
	alpine_routes_cleared.clear()
	var raw_routes: Variant = cfg.get_value("alpine", "routes_cleared", PackedStringArray())
	if raw_routes is PackedStringArray or raw_routes is Array:
		for r in raw_routes:
			var rs := String(r)
			if rs != "" and not alpine_routes_cleared.has(rs):
				alpine_routes_cleared.append(rs)


func save_alpine_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("alpine", "best_time", alpine_best_time)
	cfg.set_value("alpine", "best_trick_score", alpine_best_trick_score)
	cfg.set_value("alpine", "best_gates", alpine_best_gates)
	cfg.set_value("alpine", "best_rank", alpine_best_rank)
	cfg.set_value("alpine", "runs_finished", alpine_runs_finished)
	cfg.set_value("alpine", "routes_cleared", PackedStringArray(alpine_routes_cleared))
	cfg.save(ALPINE_SAVE_PATH)


func has_alpine_rider_seal() -> bool:
	return alpine_runs_finished >= 1


func has_alpine_king_seal() -> bool:
	var high_rank := (alpine_best_rank == "A" or alpine_best_rank == "S")
	return alpine_routes_cleared.size() >= 3 and (high_rank or alpine_best_trick_score >= 3000 or alpine_best_gates >= 18)


func _alpine_rank_val(r: String) -> int:
	match r:
		"S": return 4
		"A": return 3
		"B": return 2
		"C": return 1
		_: return 0


func record_alpine_run(time_sec: float, trick_score: int, gates: int, rank: String, routes: Array, finished_run := true) -> bool:
	var is_new := false
	if finished_run:
		if alpine_runs_finished == 0:
			is_new = true
		alpine_runs_finished += 1
	if time_sec > 0.0 and (alpine_best_time < 0.0 or time_sec < alpine_best_time):
		alpine_best_time = time_sec
		is_new = true
	if trick_score > alpine_best_trick_score:
		alpine_best_trick_score = trick_score
		is_new = true
	if gates > alpine_best_gates:
		alpine_best_gates = gates
		is_new = true
	if _alpine_rank_val(rank) > _alpine_rank_val(alpine_best_rank):
		alpine_best_rank = rank
		is_new = true
	for r in routes:
		var rs := String(r)
		if rs != "" and not alpine_routes_cleared.has(rs):
			alpine_routes_cleared.append(rs)
			is_new = true
	save_alpine_progress()
	return is_new


class AlpineSeal extends Control:
	var seal_title := "云巅御雪者"
	var seal_sub := "阿尔卑斯"
	var accent := Color(0.54, 0.88, 1.0, 0.98)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		draw_circle(c, r + 2.5, Color(0.03, 0.08, 0.16, 0.88))
		draw_arc(c, r, 0.0, TAU, 32, accent, 2.5, true)
		draw_arc(c, r - 4.8, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.80), 1.2, true)
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(0.0, c.y - 8.0), "❄", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, accent)
			draw_string(font, Vector2(0.0, c.y + 7.0), seal_title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(0.95, 0.98, 1.0))
			draw_string(font, Vector2(0.0, c.y + 19.0), seal_sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, accent.lightened(0.24))


class MirageSeal extends Control:
	var seal_title := "逐光旅人"
	var seal_sub := "沙海印章"
	var accent := Color(0.98, 0.78, 0.30, 0.98)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		draw_circle(c, r + 2.5, Color(0.10, 0.06, 0.02, 0.86))
		draw_arc(c, r, 0.0, TAU, 32, accent, 2.5, true)
		draw_arc(c, r - 4.8, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.78), 1.2, true)
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(0.0, c.y - 8.0), "☀", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, accent)
			draw_string(font, Vector2(0.0, c.y + 7.0), seal_title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(1.0, 0.95, 0.82))
			draw_string(font, Vector2(0.0, c.y + 19.0), seal_sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, accent.lightened(0.22))


class AbyssSeal extends Control:
	var seal_title := "深海领航员"
	var seal_sub := "图鉴印章"
	var accent := Color(0.32, 0.88, 1.0, 0.96)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		draw_circle(c, r + 2.5, Color(0.02, 0.08, 0.14, 0.86))
		draw_arc(c, r, 0.0, TAU, 32, accent, 2.4, true)
		draw_arc(c, r - 4.8, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.78), 1.2, true)
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(0.0, c.y - 8.0), "◈", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, accent)
			draw_string(font, Vector2(0.0, c.y + 7.0), seal_title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(0.92, 0.98, 1.0))
			draw_string(font, Vector2(0.0, c.y + 19.0), seal_sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, accent.lightened(0.22))


class CrimsonSeal extends Control:
	var seal_title := "午夜猎手"
	var seal_sub := "绯红印章"
	var accent := Color(0.92, 0.24, 0.28, 0.96)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		draw_circle(c, r + 2.5, Color(0.12, 0.02, 0.04, 0.86))
		draw_arc(c, r, 0.0, TAU, 32, accent, 2.4, true)
		draw_arc(c, r - 4.8, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.78), 1.2, true)
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(0.0, c.y - 8.0), "♛", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, accent)
			draw_string(font, Vector2(0.0, c.y + 7.0), seal_title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(0.99, 0.90, 0.78))
			draw_string(font, Vector2(0.0, c.y + 19.0), seal_sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, accent.lightened(0.25))


class VermilionSeal extends Control:
	var best_revenue := 0

	func _draw() -> void:
		var rect := Rect2(Vector2(3, 3), size - Vector2(6, 6))
		var inner := Rect2(Vector2(7, 7), size - Vector2(14, 14))
		var red := Color(0.84, 0.14, 0.12, 0.96)
		var bg := Color(0.14, 0.03, 0.02, 0.84)
		var gold_txt := Color(0.99, 0.88, 0.72, 0.98)
		draw_rect(rect, bg, true)
		draw_rect(rect, red, false, 3.0)
		draw_rect(inner, Color(red.r, red.g, red.b, 0.86), false, 1.3)
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(0.0, 21.0), "★★★", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(0.99, 0.78, 0.28))
			draw_string(font, Vector2(0.0, 39.0), "烟火", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, gold_txt)
			draw_string(font, Vector2(0.0, 56.0), "老字号", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, gold_txt)
			if best_revenue > 0:
				draw_string(font, Vector2(0.0, 69.0), "%d文" % best_revenue, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(0.98, 0.76, 0.62))


class PostmarkStamp extends Control:
	var cup_level := 3
	var label_txt := "金杯邮戳"
	var sub_txt := "汽艇赛"

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		var col := Color(0.99, 0.85, 0.30, 0.98) if cup_level >= 3 else (Color(0.86, 0.92, 0.99, 0.98) if cup_level == 2 else Color(0.92, 0.62, 0.34, 0.98))
		var bg := Color(0.08, 0.06, 0.02, 0.82) if cup_level >= 3 else (Color(0.06, 0.10, 0.16, 0.82) if cup_level == 2 else Color(0.12, 0.06, 0.03, 0.82))
		# Soft postal ink backing disc
		draw_circle(c, r + 3.5, bg)
		# Outer & inner brass/foil stamp rings
		draw_arc(c, r, 0.0, TAU, 36, col, 2.8, true)
		draw_arc(c, r - 5.5, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.82), 1.4, true)
		# Crisp center star + Chinese cup label
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(0.0, c.y - 8.0), "★", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, col)
			draw_string(font, Vector2(0.0, c.y + 8.0), label_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, col)
			draw_string(font, Vector2(0.0, c.y + 21.0), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(col.r, col.g, col.b, 0.92))


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	# Subtle breathing shimmer on active portal panes & floor indicator rings
	for i in range(_shimmer_mats.size() - 1, -1, -1):
		var item: Dictionary = _shimmer_mats[i]
		var raw_node = item["node"]
		var raw_mat = item["mat"]
		if not is_instance_valid(raw_node) or not is_instance_valid(raw_mat):
			_shimmer_mats.remove_at(i)
			continue
		var mat := raw_mat as StandardMaterial3D
		var base_e: float = float(item["base_e"])
		var amp: float = float(item["amp"])
		var spd: float = float(item["spd"])
		mat.emission_energy_multiplier = base_e + sin(t * spd) * amp
	if _fade_rect != null and _fade_rect.color.a > 0.0 and not _transition_busy:
		_fade_rect.color.a = maxf(0.0, _fade_rect.color.a - delta * 2.0)


func is_menu_open() -> bool:
	return _menu_open or _transition_busy


func get_scene_meta(scene_id: String) -> Dictionary:
	for s in SCENES:
		if String(s["id"]) == scene_id:
			return s
	return SCENES[0]


func get_portal_prompt(scene_id: String) -> String:
	var meta := get_scene_meta(scene_id)
	return "进入「%s」· 穿梭 %d 大场景" % [String(meta["portal_name"]), SCENES.size()]


func save_traveler_state(char_id: String, sfx_on: bool, bgm_on: bool) -> void:
	saved_char_id = char_id
	saved_sfx_on = sfx_on
	saved_bgm_on = bgm_on


func consume_arrival_toast(scene_id: String) -> String:
	_current_scene_id = scene_id
	if arriving_from_portal:
		arriving_from_portal = false
		var meta := get_scene_meta(scene_id)
		return "✨ 已通过传送亭抵达【%s】" % String(meta["title"])
	return ""


func open_selector(current_id: String, char_id := "", sfx_on := true, bgm_on := false) -> void:
	if _transition_busy:
		return
	_current_scene_id = current_id
	if char_id != "":
		save_traveler_state(char_id, sfx_on, bgm_on)
	_rebuild_cards()
	_menu_open = true
	_opened_frame = Engine.get_process_frames()
	_modal_dim.visible = true


func close_selector() -> void:
	_menu_open = false
	if _modal_dim != null:
		_modal_dim.visible = false


func travel_to(target_id: String) -> void:
	if _transition_busy:
		return
	if target_id == _current_scene_id:
		close_selector()
		return
	var meta := get_scene_meta(target_id)
	var target_path := String(meta["scene"])
	if not ResourceLoader.exists(target_path):
		return
	close_selector()
	_transition_busy = true
	last_scene_id = _current_scene_id
	arriving_from_portal = true
	if saved_sfx_on and _sfx_player != null and _wav_whoosh != null:
		_sfx_player.stream = _wav_whoosh
		_sfx_player.play()
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.36).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(target_path)
	)
	tw.tween_interval(0.18)
	tw.tween_property(_fade_rect, "color:a", 0.0, 0.46).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_transition_busy = false
	)


func _unhandled_input(event: InputEvent) -> void:
	if not _menu_open or Engine.get_process_frames() <= _opened_frame:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE or kc == KEY_E:
			close_selector()
			get_viewport().set_input_as_handled()
		elif kc >= KEY_1 and kc <= KEY_6:
			var idx := kc - KEY_1
			if idx >= 0 and idx < SCENES.size():
				travel_to(String(SCENES[idx]["id"]))
				get_viewport().set_input_as_handled()


# ---------- Shared 5-Postcard Travel Selector UI ----------

func _load_card(fname: String) -> Texture2D:
	if _card_cache.has(fname):
		return _card_cache[fname]
	var path := CARD_DIR + fname
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = ResourceLoader.load(path)
	_card_cache[fname] = tex
	return tex


func _make_style(bg: Color, border: Color, bw := 1, rad := 14, pad_x := 16, pad_y := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(bw); sb.set_corner_radius_all(rad)
	sb.content_margin_left = pad_x; sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y; sb.content_margin_bottom = pad_y
	return sb


func _build_overlay() -> void:
	_canvas = CanvasLayer.new()
	_canvas.layer = 95
	add_child(_canvas)

	_modal_dim = ColorRect.new()
	_modal_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_dim.color = Color(0.03, 0.05, 0.08, 0.72)
	_modal_dim.visible = false
	_canvas.add_child(_modal_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_dim.add_child(center)

	var card_shell := PanelContainer.new()
	card_shell.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.10, 0.14, 0.96), Color(0.92, 0.78, 0.48, 0.85), 2, 18, 24, 20))
	center.add_child(card_shell)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card_shell.add_child(vb)

	var title := Label.new()
	title.text = "旅途明信片 · 选择下一站"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.99, 0.94, 0.80))
	vb.add_child(title)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.text = "点击任意明信片或按数字键 1–%d 启程 · 角色与音效设置自动延续 · Esc 关闭" % SCENES.size()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 13)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.76, 0.82, 0.88))
	vb.add_child(_subtitle_lbl)

	_cards_row = GridContainer.new()
	_cards_row.columns = 3
	_cards_row.add_theme_constant_override("h_separation", 14)
	_cards_row.add_theme_constant_override("v_separation", 12)
	vb.add_child(_cards_row)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(foot)
	var close_btn := Button.new()
	close_btn.text = "暂不出发（Esc）"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(200, 38)
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.add_theme_color_override("font_color", Color(0.96, 0.94, 0.90))
	close_btn.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.18, 0.24, 0.92), Color(0.76, 0.80, 0.86, 0.50), 1, 10, 14, 6))
	close_btn.add_theme_stylebox_override("hover", _make_style(Color(0.22, 0.28, 0.36, 0.98), Color(0.96, 0.84, 0.54, 0.90), 1, 10, 14, 6))
	close_btn.pressed.connect(close_selector)
	foot.add_child(close_btn)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.03, 0.04, 0.06, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_fade_rect)


func _rebuild_cards() -> void:
	for ch in _cards_row.get_children():
		ch.queue_free()
	for i in range(SCENES.size()):
		var s: Dictionary = SCENES[i]
		var sid := String(s["id"])
		var is_cur := (sid == _current_scene_id)
		var accent: Color = s["accent"]

		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(268, 224)
		var n_border := Color(0.98, 0.82, 0.42, 0.98) if is_cur else Color(accent.r, accent.g, accent.b, 0.55)
		var n_bg := Color(0.12, 0.15, 0.19, 0.96) if not is_cur else Color(0.16, 0.15, 0.11, 0.98)
		btn.add_theme_stylebox_override("normal", _make_style(n_bg, n_border, 3 if is_cur else 1, 14, 10, 10))
		btn.add_theme_stylebox_override("hover", _make_style(Color(0.18, 0.22, 0.28, 1.0), Color(0.99, 0.86, 0.48, 1.0), 2, 14, 10, 10))
		btn.pressed.connect(func() -> void: travel_to(sid))

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 6)
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 10; cv.offset_right = -10; cv.offset_top = 10; cv.offset_bottom = -10
		btn.add_child(cv)

		var tex_r := TextureRect.new()
		tex_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_r.texture = _load_card(String(s["card"]))
		tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_r.custom_minimum_size = Vector2(246, 130)
		cv.add_child(tex_r)

		# Overlay tilted circular stamps & seals per showcase!
		if sid == "mirage" and (has_mirage_traveler_seal() or has_mirage_oasis_seal()):
			if has_mirage_traveler_seal():
				var ms1 := MirageSeal.new()
				ms1.seal_title = "逐光旅人"
				ms1.seal_sub = "%d/5神殿" % mirage_solved_count
				ms1.accent = Color(0.99, 0.78, 0.30, 0.98)
				ms1.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ms1.size = Vector2(68, 68)
				ms1.position = Vector2(6.0, 4.0)
				ms1.pivot_offset = Vector2(34, 34); ms1.rotation = 0.14
				tex_r.add_child(ms1)
			if has_mirage_oasis_seal():
				var ms2 := MirageSeal.new()
				ms2.seal_title = "绿洲唤潮者"
				ms2.seal_sub = ("%.0fs" % mirage_best_time) if mirage_best_time > 0.0 else "五殿归光"
				ms2.accent = Color(0.24, 0.94, 0.84, 0.98)
				ms2.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ms2.size = Vector2(70, 70)
				ms2.position = Vector2(246.0 - 74.0, 4.0)
				ms2.pivot_offset = Vector2(35, 35); ms2.rotation = -0.15
				tex_r.add_child(ms2)
		elif sid == "coast":
			var best_cup := get_coast_best_trophy()
			if best_cup > 0:
				var st := PostmarkStamp.new()
				st.cup_level = best_cup
				st.label_txt = "金杯邮戳" if best_cup >= 3 else ("银杯邮戳" if best_cup == 2 else "铜杯邮戳")
				var best_adv_s := get_coast_best_score("advanced")
				var best_cas_s := get_coast_best_score("casual")
				var top_score := maxi(best_adv_s, best_cas_s)
				var best_adv := get_coast_best_time("advanced")
				var best_cas := get_coast_best_time("casual")
				var show_t := best_adv if (get_coast_trophy_for_mode("advanced") >= best_cup and best_adv > 0.0) else best_cas
				st.sub_txt = ("%d分" % top_score) if top_score > 0 else ((" %.1fs" % show_t) if show_t > 0.0 else "椰风冲刺")
				st.mouse_filter = Control.MOUSE_FILTER_IGNORE
				st.size = Vector2(76, 76)
				st.position = Vector2(246.0 - 78.0, 4.0)
				st.pivot_offset = Vector2(38, 38)
				st.rotation = -0.20
				tex_r.add_child(st)
		elif sid == "snackstreet" and get_snack_best_stars() >= 3:
			var seal := VermilionSeal.new()
			seal.best_revenue = get_snack_best_revenue()
			seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			seal.size = Vector2(78, 78)
			seal.position = Vector2(246.0 - 82.0, 5.0)
			seal.pivot_offset = Vector2(39, 39)
			seal.rotation = 0.14
			tex_r.add_child(seal)
		elif sid == "abyss" and (has_abyss_navigator_seal() or has_abyss_naturalist_seal()):
			if has_abyss_navigator_seal():
				var ab1 := AbyssSeal.new()
				ab1.seal_title = "深海领航员"
				ab1.seal_sub = "%d/10图鉴" % get_abyss_codex_count()
				ab1.accent = Color(0.34, 0.90, 1.0, 0.98)
				ab1.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ab1.size = Vector2(68, 68)
				ab1.position = Vector2(6.0, 4.0)
				ab1.pivot_offset = Vector2(34, 34); ab1.rotation = 0.14
				tex_r.add_child(ab1)
			if has_abyss_naturalist_seal():
				var ab2 := AbyssSeal.new()
				ab2.seal_title = "渊蓝博物学家"
				ab2.seal_sub = ("%d分" % abyss_best_challenge) if abyss_best_challenge > 0 else "全图鉴+遗物"
				ab2.accent = Color(1.0, 0.84, 0.34, 0.98)
				ab2.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ab2.size = Vector2(70, 70)
				ab2.position = Vector2(246.0 - 74.0, 4.0)
				ab2.pivot_offset = Vector2(35, 35); ab2.rotation = -0.15
				tex_r.add_child(ab2)
		elif sid == "castle" and (castle_hunter_wins > 0 or castle_hider_wins > 0):
			if castle_hunter_wins > 0:
				var cs1 := CrimsonSeal.new()
				cs1.seal_title = "午夜猎手"
				cs1.seal_sub = ("%.0fs" % castle_best_hunter_time) if castle_best_hunter_time > 0.0 else ("%d胜" % castle_hunter_wins)
				cs1.accent = Color(0.96, 0.28, 0.32, 0.98)
				cs1.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cs1.size = Vector2(68, 68)
				cs1.position = Vector2(246.0 - 72.0, 4.0)
				cs1.pivot_offset = Vector2(34, 34); cs1.rotation = -0.16
				tex_r.add_child(cs1)
			if castle_hider_wins > 0:
				var cs2 := CrimsonSeal.new()
				cs2.seal_title = "幽影潜夜者"
				cs2.seal_sub = "%d次存活" % castle_hider_wins
				cs2.accent = Color(0.68, 0.80, 1.0, 0.98)
				cs2.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cs2.size = Vector2(68, 68)
				cs2.position = Vector2(6.0, 4.0)
				cs2.pivot_offset = Vector2(34, 34); cs2.rotation = 0.15
				tex_r.add_child(cs2)
		elif sid == "alpine" and (has_alpine_rider_seal() or has_alpine_king_seal()):
			if has_alpine_rider_seal():
				var al1 := AlpineSeal.new()
				al1.seal_title = "云巅御雪者"
				al1.seal_sub = ("%.1fs" % alpine_best_time) if alpine_best_time > 0.0 else ("%d/3雪道" % alpine_routes_cleared.size())
				al1.accent = Color(0.50, 0.88, 1.0, 0.98)
				al1.mouse_filter = Control.MOUSE_FILTER_IGNORE
				al1.size = Vector2(68, 68)
				al1.position = Vector2(6.0, 4.0)
				al1.pivot_offset = Vector2(34, 34); al1.rotation = 0.14
				tex_r.add_child(al1)
			if has_alpine_king_seal():
				var al2 := AlpineSeal.new()
				al2.seal_title = "粉雪全能王"
				al2.seal_sub = ("%s · %d分" % [alpine_best_rank if alpine_best_rank != "" else "A", alpine_best_trick_score]) if alpine_best_trick_score > 0 else "三线全通"
				al2.accent = Color(1.0, 0.84, 0.34, 0.98)
				al2.mouse_filter = Control.MOUSE_FILTER_IGNORE
				al2.size = Vector2(70, 70)
				al2.position = Vector2(246.0 - 74.0, 4.0)
				al2.pivot_offset = Vector2(35, 35); al2.rotation = -0.15
				tex_r.add_child(al2)

		var idx_lbl := Label.new()
		idx_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		idx_lbl.text = ("%d · 当前所在" % (i + 1)) if is_cur else ("%d · %s" % [i + 1, String(s["portal_name"])])
		idx_lbl.add_theme_font_size_override("font_size", 11)
		idx_lbl.add_theme_color_override("font_color", Color(0.99, 0.86, 0.48) if is_cur else accent.lightened(0.28))
		cv.add_child(idx_lbl)

		var t_lbl := Label.new()
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_lbl.text = String(s["title"])
		t_lbl.add_theme_font_size_override("font_size", 16)
		t_lbl.add_theme_color_override("font_color", Color(0.99, 0.96, 0.90))
		cv.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d_lbl.text = String(s["tagline"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.add_theme_color_override("font_color", Color(0.76, 0.82, 0.88))
		cv.add_child(d_lbl)

		_cards_row.add_child(btn)


# ---------- Gentle Transition Chime Audio ----------

func _init_audio() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.volume_db = -7.0
	add_child(_sfx_player)
	var sr := 22050
	var dur := 0.72
	var n := int(sr * dur)
	var d := PackedByteArray(); d.resize(n * 2)
	var notes := [392.0, 493.88, 587.33, 783.99]
	for i in range(n):
		var t := float(i) / float(sr)
		var v := 0.0
		for ni in range(notes.size()):
			var t0 := float(ni) * 0.065
			if t > t0:
				var dt := t - t0
				v += sin(dt * TAU * float(notes[ni])) * exp(-dt * 5.2) * 0.22
		var iv := int(clampf(v, -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	_wav_whoosh = AudioStreamWAV.new()
	_wav_whoosh.format = AudioStreamWAV.FORMAT_16_BITS
	_wav_whoosh.mix_rate = sr; _wav_whoosh.stereo = false; _wav_whoosh.data = d


# ---------- Bespoke 3D Themed Portal Kiosks (One Per World!) ----------

func _mat(col: Color, rough := 0.50, metal := 0.0, emit_col := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough; m.metallic = metal
	if alpha < 0.99: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true; m.emission = emit_col; m.emission_energy_multiplier = emit_e
	return m


func _box(p: Node3D, sz: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = m; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


func _cyl(p: Node3D, tr: float, br: float, h: float, pos: Vector3, m: Material, segs := 14, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = tr; cm.bottom_radius = br; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = m; mi.position = pos; mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi); return mi


func _track_shimmer(node: Node3D, mat: StandardMaterial3D, base_e: float, amp: float, spd: float) -> void:
	_shimmer_mats.append({"node": node, "mat": mat, "base_e": base_e, "amp": amp, "spd": spd})


func build_portal(parent: Node3D, scene_id: String, pos: Vector3, yaw_deg := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "WorldPortal_" + scene_id
	root.position = pos
	root.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(root)

	var meta := get_scene_meta(scene_id)
	var accent: Color = meta["accent"]
	var ring_m := _mat(Color(0.98, 0.86, 0.48), 0.25, 0.2, accent.lerp(Color(1.0, 0.88, 0.48), 0.55), 1.45, 0.58)
	var tm := TorusMesh.new(); tm.inner_radius = 0.92; tm.outer_radius = 1.00; tm.rings = 28
	var rmi := MeshInstance3D.new(); rmi.mesh = tm; rmi.material_override = ring_m
	rmi.position = Vector3(0.0, 0.03, 0.18); rmi.scale = Vector3(1.0, 0.22, 1.0)
	rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(rmi)
	_track_shimmer(root, ring_m, 1.35, 0.48, 2.2)

	var glass_glow := _mat(accent.darkened(0.08), 0.16, 0.08, accent, 0.58, 0.80)
	_track_shimmer(root, glass_glow, 0.56, 0.18, 1.8)

	match scene_id:
		"mirage":
			# Gilded bronze sundial obelisk portal kiosk!
			var sand_m := _mat(Color(0.84, 0.70, 0.48), 0.78, 0.04)
			var bronze_m := _mat(Color(0.68, 0.48, 0.22), 0.28, 0.86)
			var gold_m := _mat(Color(0.96, 0.78, 0.34), 0.20, 0.92)
			var crystal_m := _mat(Color(0.26, 0.94, 0.88), 0.12, 0.15, Color(0.22, 0.92, 0.88), 2.2, 0.90)
			_box(root, Vector3(1.68, 0.18, 1.08), Vector3(0.0, 0.09, 0.0), sand_m)
			_box(root, Vector3(1.42, 0.08, 0.86), Vector3(0.0, 0.22, 0.0), bronze_m)
			# Twin tapered golden obelisk piers flanking luminous sun portal
			for sx in [-0.62, 0.62]:
				_cyl(root, 0.10, 0.18, 2.38, Vector3(sx, 1.42, 0.0), sand_m, 4, Vector3(0.0, 45.0, 0.0))
				_cyl(root, 0.02, 0.12, 0.34, Vector3(sx, 2.78, 0.0), gold_m, 4, Vector3(0.0, 45.0, 0.0))
				_box(root, Vector3(0.28, 0.08, 0.28), Vector3(sx, 1.38, 0.0), gold_m, Vector3.ZERO, false)
			# Sun portal glass pane
			_box(root, Vector3(0.98, 2.12, 0.08), Vector3(0.0, 1.34, -0.02), glass_glow, Vector3.ZERO, false)
			# Crown lintel + tilted armillary sundial ring + floating turquoise prism finial
			_box(root, Vector3(1.70, 0.20, 0.36), Vector3(0.0, 2.58, 0.0), bronze_m)
			_box(root, Vector3(1.44, 0.08, 0.42), Vector3(0.0, 2.70, 0.0), gold_m, Vector3.ZERO, false)
			var sun_ring := TorusMesh.new(); sun_ring.inner_radius = 0.44; sun_ring.outer_radius = 0.50; sun_ring.rings = 24
			var srmi := MeshInstance3D.new(); srmi.mesh = sun_ring; srmi.material_override = gold_m
			srmi.position = Vector3(0.0, 3.16, 0.0); srmi.rotation_degrees = Vector3(24.0, 0.0, 0.0); root.add_child(srmi)
			_cyl(root, 0.02, 0.18, 0.38, Vector3(0.0, 3.16, 0.0), crystal_m, 4, Vector3(0.0, 45.0, 0.0), false)
			_cyl(root, 0.18, 0.02, 0.24, Vector3(0.0, 2.86, 0.0), crystal_m, 4, Vector3(0.0, 45.0, 0.0), false)
			var l := OmniLight3D.new(); l.position = Vector3(0.0, 2.15, 0.85); l.light_color = Color(1.0, 0.82, 0.44); l.light_energy = 1.9; l.omni_range = 7.2; root.add_child(l)
		"castle":
			# Tall Gothic gilded baroque standing mirror door
			var gold_m := _mat(Color(0.86, 0.66, 0.28), 0.26, 0.88)
			var dark_m := _mat(Color(0.14, 0.10, 0.12), 0.55, 0.25)
			var candle_m := _mat(Color(1.0, 0.86, 0.52), 0.15, 0.0, Color(1.0, 0.72, 0.30), 2.8)
			_box(root, Vector3(1.62, 0.14, 0.72), Vector3(0, 0.07, 0), dark_m)
			for sx in [-0.66, 0.66]:
				_cyl(root, 0.08, 0.10, 2.28, Vector3(sx, 1.24, 0.0), gold_m, 10)
				_box(root, Vector3(0.24, 0.08, 0.28), Vector3(sx * 1.12, 1.48, 0.16), gold_m, Vector3.ZERO, false)
				_cyl(root, 0.03, 0.03, 0.18, Vector3(sx * 1.12, 1.60, 0.16), _mat(Color(0.96, 0.92, 0.84), 0.5), 6, Vector3.ZERO, false)
				_cyl(root, 0.025, 0.025, 0.07, Vector3(sx * 1.12, 1.72, 0.16), candle_m, 6, Vector3.ZERO, false)
			for i in range(11):
				var a0 := lerpf(0.0, PI, float(i) / 11.0)
				var a1 := lerpf(0.0, PI, float(i + 1) / 11.0)
				var am := (a0 + a1) * 0.5
				_box(root, Vector3(0.24, 0.12, 0.16), Vector3(cos(am) * 0.66, 2.34 + sin(am) * 0.58, 0.0), gold_m, Vector3(0, 0, rad_to_deg(am) - 90.0))
			_box(root, Vector3(1.18, 2.20, 0.08), Vector3(0, 1.24, -0.02), glass_glow, Vector3.ZERO, false)
			_cyl(root, 0.58, 0.58, 0.08, Vector3(0, 2.34, -0.02), glass_glow, 18, Vector3(90, 0, 0), false)
			var l := OmniLight3D.new(); l.position = Vector3(0, 1.85, 0.85); l.light_color = Color(1.0, 0.74, 0.48); l.light_energy = 1.6; l.omni_range = 6.5; root.add_child(l)
		"abyss":
			# Riveted brushed-brass circular diving airlock hatch!
			var brass_m := _mat(Color(0.82, 0.64, 0.30), 0.28, 0.86)
			var steel_m := _mat(Color(0.16, 0.22, 0.28), 0.40, 0.78)
			_box(root, Vector3(1.75, 0.18, 0.85), Vector3(0, 0.09, 0), steel_m)
			var ht := TorusMesh.new(); ht.inner_radius = 0.78; ht.outer_radius = 0.98; ht.rings = 24
			var hmi := MeshInstance3D.new(); hmi.mesh = ht; hmi.material_override = brass_m
			hmi.position = Vector3(0, 1.24, 0.0); hmi.rotation_degrees = Vector3(90, 0, 0); root.add_child(hmi)
			_cyl(root, 0.80, 0.80, 0.14, Vector3(0, 1.24, -0.02), glass_glow, 22, Vector3(90, 0, 0), false)
			for ri in range(8):
				var ra := float(ri) * TAU / 8.0
				_cyl(root, 0.035, 0.035, 0.16, Vector3(cos(ra) * 0.88, 1.24 + sin(ra) * 0.88, 0.06), steel_m, 6, Vector3(90, 0, 0), false)
			# Small decorative brass spoked wheel on right flank
			var wh := Node3D.new(); wh.position = Vector3(0.95, 1.18, 0.16); root.add_child(wh)
			var wt := TorusMesh.new(); wt.inner_radius = 0.20; wt.outer_radius = 0.24; wt.rings = 14
			var wmi := MeshInstance3D.new(); wmi.mesh = wt; wmi.material_override = brass_m; wmi.rotation_degrees = Vector3(90, 0, 0); wh.add_child(wmi)
			for sa in [0.0, 60.0, 120.0]:
				_box(wh, Vector3(0.03, 0.44, 0.03), Vector3.ZERO, brass_m, Vector3(0, 0, sa), false)
			var l := OmniLight3D.new(); l.position = Vector3(0, 1.45, 0.85); l.light_color = Color(0.42, 0.88, 1.0); l.light_energy = 1.9; l.omni_range = 7.0; root.add_child(l)
		"snackstreet":
			# Jiangnan vermilion-and-timber lantern travel pavilion!
			var red_m := _mat(Color(0.68, 0.18, 0.14), 0.46, 0.06)
			var dark_m := _mat(Color(0.18, 0.14, 0.13), 0.62)
			var tile_m := _mat(Color(0.16, 0.18, 0.22), 0.56)
			var gold_m := _mat(Color(0.92, 0.74, 0.34), 0.30, 0.72)
			var lant_m := _mat(Color(1.0, 0.76, 0.38), 0.28, 0.0, Color(1.0, 0.62, 0.22), 2.3)
			_box(root, Vector3(1.52, 0.16, 1.18), Vector3(0, 0.08, 0), _mat(Color(0.44, 0.44, 0.46), 0.86))
			for px in [-0.58, 0.58]:
				_cyl(root, 0.065, 0.075, 2.26, Vector3(px, 1.24, 0.0), red_m, 10)
			_box(root, Vector3(1.08, 1.95, 0.08), Vector3(0, 1.18, -0.02), glass_glow, Vector3.ZERO, false)
			_box(root, Vector3(1.36, 0.14, 0.20), Vector3(0, 2.24, 0.0), gold_m, Vector3.ZERO, false)
			# Layered Jiangnan tiled gable canopy + hanging silk lantern
			_box(root, Vector3(1.92, 0.14, 1.48), Vector3(0, 2.46, 0.0), tile_m)
			_cyl(root, 0.18, 1.05, 0.46, Vector3(0, 2.74, 0.0), tile_m, 4, Vector3(0, 45, 0))
			_cyl(root, 0.14, 0.14, 0.32, Vector3(0, 2.02, 0.42), lant_m, 12, Vector3.ZERO, false)
			var l := OmniLight3D.new(); l.position = Vector3(0, 2.00, 0.82); l.light_color = Color(1.0, 0.72, 0.36); l.light_energy = 1.4; l.omni_range = 6.0; root.add_child(l)
		"alpine":
			# Swiss red-and-white timber alpine cable-car post kiosk w/ thick snow cap!
			var red_m := _mat(Color(0.78, 0.18, 0.16), 0.44, 0.12)
			var cream_m := _mat(Color(0.95, 0.93, 0.88), 0.56)
			var timber_m := _mat(Color(0.36, 0.23, 0.14), 0.78)
			var snow_m := _mat(Color(0.96, 0.98, 1.0), 0.56)
			var lamp_m := _mat(Color(1.0, 0.86, 0.56), 0.20, 0.0, Color(1.0, 0.76, 0.36), 2.5)
			_box(root, Vector3(1.52, 0.16, 1.18), Vector3(0, 0.08, 0), timber_m)
			for px in [-0.56, 0.56]:
				_box(root, Vector3(0.14, 2.24, 0.14), Vector3(px, 1.24, 0), red_m)
				_box(root, Vector3(0.16, 0.36, 0.16), Vector3(px, 1.24, 0), cream_m, Vector3.ZERO, false)
			_box(root, Vector3(1.06, 1.94, 0.08), Vector3(0, 1.16, -0.02), glass_glow, Vector3.ZERO, false)
			_box(root, Vector3(1.42, 0.22, 0.24), Vector3(0, 2.30, 0), cream_m)
			_box(root, Vector3(1.88, 0.14, 1.44), Vector3(0, 2.48, 0), red_m)
			_cyl(root, 0.14, 1.08, 0.44, Vector3(0, 2.74, 0), red_m, 4, Vector3(0, 45, 0))
			_cyl(root, 0.12, 1.04, 0.42, Vector3(0, 2.81, 0), snow_m, 4, Vector3(0, 45, 0), false)
			_cyl(root, 0.09, 0.09, 0.20, Vector3(0, 2.08, 0.46), lamp_m, 10, Vector3.ZERO, false)
			var l := OmniLight3D.new(); l.position = Vector3(0, 2.00, 0.85); l.light_color = Color(1.0, 0.82, 0.52); l.light_energy = 1.6; l.omni_range = 7.0; root.add_child(l)
		_:
			# Crisp white & sea-blue coastal wooden post kiosk (CoralBay)
			var white_m := _mat(Color(0.95, 0.94, 0.90), 0.50)
			var blue_m := _mat(Color(0.16, 0.48, 0.64), 0.46)
			var brass_m := _mat(Color(0.86, 0.70, 0.34), 0.28, 0.82)
			var bulb_m := _mat(Color(1.0, 0.88, 0.58), 0.18, 0.0, Color(1.0, 0.78, 0.38), 2.4)
			_box(root, Vector3(1.38, 0.14, 1.08), Vector3(0, 0.07, 0), _mat(Color(0.56, 0.44, 0.30), 0.78))
			for px in [-0.54, 0.54]:
				_box(root, Vector3(0.12, 2.18, 0.12), Vector3(px, 1.22, 0), white_m)
			_box(root, Vector3(1.04, 1.94, 0.08), Vector3(0, 1.15, -0.02), glass_glow, Vector3.ZERO, false)
			_box(root, Vector3(1.32, 0.24, 0.22), Vector3(0, 2.26, 0), blue_m)
			_box(root, Vector3(1.62, 0.12, 1.32), Vector3(0, 2.44, 0), blue_m)
			_cyl(root, 0.12, 0.96, 0.38, Vector3(0, 2.68, 0), white_m, 4, Vector3(0, 45, 0))
			_cyl(root, 0.08, 0.08, 0.18, Vector3(0, 2.94, 0), bulb_m, 10, Vector3.ZERO, false)
			_cyl(root, 0.02, 0.12, 0.10, Vector3(0, 3.06, 0), brass_m, 8, Vector3.ZERO, false)
			var l := OmniLight3D.new(); l.position = Vector3(0, 2.10, 0.78); l.light_color = Color(1.0, 0.88, 0.62); l.light_energy = 1.2; l.omni_range = 5.5; root.add_child(l)

	return root
