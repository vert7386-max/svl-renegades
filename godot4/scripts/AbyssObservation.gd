class_name AbyssObservation
extends CanvasLayer

# Complete Observation Gameplay Layer for 《渊蓝温室 · 潮汐穹顶》 「白潮号 / Lumina-01」:
#   - 10-entry Deep-Sea Codex (5 base + 3 rare + 2 easter eggs)
#   - Smooth 0.55s reticle focus lock-on -> emerald green -> Left Click / E capture
#   - C/B/A/S composition scoring (centering + distance + headlamp synergy + dynamic timing)
#   - Shutter flash vignette, soft underwater capture chime & animated score card popup
#   - 5 collectible relics / drift bottles (sonar ping markers + E scan pickup -> 1F cabinet sync)
#   - Minimal curved sci-fi FPV HUD & unobtrusive 3P HUD
#   - Cozy Roam (default) + Optional 90s Tidal Observation Challenge w/ result modal
#   - Persistent progress saved via WorldHub (user://abyss_dome_sub.cfg)

signal request_recall()
signal request_launch_and_challenge()
signal request_toggle_view()
signal request_toggle_lamp()
signal request_sonar()

const LOCK_TIME := 0.55
const SONAR_MARK_DURATION := 6.8
const CHALLENGE_DURATION := 90.0
const RELIC_PICKUP_DIST := 5.2

const CODEX_SPECS := [
	{"id": "whale",         "name": "座头鲸巡游",       "kind": "基础", "zone": "外海高空",       "ideal_min": 8.0,  "ideal_max": 28.0, "lamp_pref": -1, "hint": "仰望巨鲸滑翔穿过蓝雾"},
	{"id": "manta_arch",    "name": "蝠鲼编队穿拱",     "kind": "基础", "zone": "东侧三连石拱",   "ideal_min": 5.0,  "ideal_max": 22.0, "lamp_pref": -1, "hint": "等待蝠鲼编队穿行拱门"},
	{"id": "wreck_school",  "name": "沉船肋骨鱼群",     "kind": "基础", "zone": "北西沉船秘舱",   "ideal_min": 4.0,  "ideal_max": 18.0, "lamp_pref": 0,  "hint": "穿行沉船木肋间抓拍鱼群"},
	{"id": "jelly_trench",  "name": "水母海沟荧光群",   "kind": "基础", "zone": "东南水母海沟",   "ideal_min": 5.0,  "ideal_max": 22.0, "lamp_pref": 1,  "hint": "幽蓝荧光灯下拍摄海沟脉冲"},
	{"id": "thermal_plume", "name": "热泉发光泡柱",     "kind": "基础", "zone": "西南热泉裂谷",   "ideal_min": 5.0,  "ideal_max": 22.0, "lamp_pref": -1, "hint": "顺上升矿尘泡柱拍摄热泉"},
	{"id": "emperor_jelly", "name": "金纹皇水母",       "kind": "稀有", "zone": "东南水母海沟",   "ideal_min": 4.0,  "ideal_max": 16.0, "lamp_pref": 1,  "hint": "深夜荧光或幽蓝灯下更耀眼"},
	{"id": "glow_turtles",  "name": "双只发光海龟",     "kind": "稀有", "zone": "东侧三连石拱",   "ideal_min": 4.0,  "ideal_max": 16.0, "lamp_pref": -1, "hint": "同框捕捉两只发光海龟"},
	{"id": "lanternfish",   "name": "深海灯笼鱼微光群", "kind": "稀有", "zone": "北西沉船秘舱",   "ideal_min": 3.5,  "ideal_max": 15.0, "lamp_pref": 0,  "hint": "用暖金探照灯照进秘舱唤醒"},
	{"id": "wreck_relic",   "name": "沉船遗物/漂流瓶",  "kind": "彩蛋", "zone": "北西沉船秘舱",   "ideal_min": 2.5,  "ideal_max": 14.0, "lamp_pref": 0,  "hint": "释放声呐定位铜铃旁漂流瓶"},
	{"id": "across_glass",  "name": "隔窗对望",         "kind": "彩蛋", "zone": "穹顶北侧玻璃外", "ideal_min": 4.5,  "ideal_max": 18.0, "lamp_pref": -1, "hint": "游至二楼北窗外回望控制台上的自己"},
]

const BONUS_SPECS := [
	{"id": "whale_shark", "name": "星斑鲸鲨",       "kind": "奇遇", "zone": "外海深蓝航道",   "ideal_min": 6.0,  "ideal_max": 26.0, "lamp_pref": -1, "hint": "身披发光星斑的深海巨鲨"},
	{"id": "oarfish",     "name": "银辉皇带鱼",     "kind": "奇遇", "zone": "东侧深海丝带道", "ideal_min": 5.0,  "ideal_max": 22.0, "lamp_pref": -1, "hint": "顶着绯红羽冠的银光长带鱼"},
	{"id": "dumbo_octo",  "name": "幽光小飞象章鱼", "kind": "奇遇", "zone": "沉船礁石/海沟",  "ideal_min": 3.0,  "ideal_max": 15.0, "lamp_pref": 0,  "hint": "暖金灯光下会泛出害羞荧光"},
	{"id": "sea_angels",  "name": "幻彩海天使",     "kind": "奇遇", "zone": "热泉与西侧穹顶", "ideal_min": 2.5,  "ideal_max": 14.0, "lamp_pref": 1,  "hint": "幽蓝荧光灯可吸引海天使起舞"},
]

# References
var _cam: Camera3D
var _sub: Node
var _expansion: Node
var _whale_provider: Callable
var _player_head_provider: Callable
var _preset_getter: Callable
var _sfx_getter: Callable

# State
var codex_grades := {} # id -> {"grade": String, "score": int}
var bonus_grades := {} # id -> {"grade": String, "score": int}
var collected_relics: Array[String] = []
var best_challenge := 0

var challenge_active := false
var challenge_time_left := CHALLENGE_DURATION
var challenge_scores := {} # id -> int (best this run)
var challenge_s_count := 0
var challenge_total := 0

var locked_id := ""
var locked_progress := 0.0
var locked_dist := 0.0
var locked_screen_pos := Vector2.ZERO
var nearby_relic_id := ""
var sonar_reveal_t := 0.0
var _flash_alpha := 0.0
var _score_card_t := 0.0
var _last_lock_id := ""

var codex_open := false
var result_open := false
var _hud_visible := true

# Audio
var _audio: AudioStreamPlayer
var _wav_shutter: AudioStreamWAV
var _wav_relic: AudioStreamWAV
var _wav_lock: AudioStreamWAV
var _wav_finish: AudioStreamWAV

# UI Nodes
var _canvas_draw: Control # FPV curved arcs, reticle, sonar pips
var _sub_bar: PanelContainer
var _lbl_sub_info: Label
var _lbl_mode_badge: Label
var _btn_view: Button
var _btn_lamp: Button
var _btn_sonar: Button
var _btn_codex: Button
var _btn_challenge: Button
var _btn_return: Button
var _relic_prompt: PanelContainer
var _lbl_relic_prompt: Label
var _flash_rect: ColorRect

var _score_card: PanelContainer
var _lbl_sc_grade: Label
var _lbl_sc_title: Label
var _lbl_sc_sub: Label

var _codex_modal: PanelContainer
var _codex_grid: GridContainer
var _codex_header: Label
var _codex_relics_row: HBoxContainer
var _codex_seals_lbl: Label

var _result_modal: PanelContainer
var _lbl_res_body: Label


class SubHudCanvas extends Control:
	var obs: AbyssObservation
	func _draw() -> void:
		if obs == null:
			return
		obs._draw_overlay(self)


func _ready() -> void:
	layer = 40
	_load_from_worldhub()
	_init_audio()
	_build_ui()


func bind_sources(cam: Camera3D, sub: Node, expansion: Node, whale_fn: Callable, player_head_fn: Callable, preset_fn: Callable, sfx_fn: Callable) -> void:
	_cam = cam
	_sub = sub
	_expansion = expansion
	_whale_provider = whale_fn
	_player_head_provider = player_head_fn
	_preset_getter = preset_fn
	_sfx_getter = sfx_fn
	if _expansion != null and _expansion.has_method("sync_collected_relics"):
		_expansion.call("sync_collected_relics", collected_relics)


func _load_from_worldhub() -> void:
	var wh := get_node_or_null("/root/WorldHub")
	if wh == null:
		return
	if wh.has_method("load_abyss_progress"):
		wh.call("load_abyss_progress")
	if "abyss_codex_grades" in wh:
		codex_grades = (wh.get("abyss_codex_grades") as Dictionary).duplicate(true)
	if "abyss_relics" in wh:
		collected_relics.clear()
		for r in (wh.get("abyss_relics") as Array):
			collected_relics.append(String(r))
	if "abyss_best_challenge" in wh:
		best_challenge = int(wh.get("abyss_best_challenge"))


func _save_to_worldhub() -> void:
	var wh := get_node_or_null("/root/WorldHub")
	if wh != null and wh.has_method("record_abyss_progress"):
		wh.call("record_abyss_progress", codex_grades, collected_relics, best_challenge)


func set_hud_visible(v: bool) -> void:
	_hud_visible = v
	var sub_on := (_sub != null and bool(_sub.call("is_active")))
	_canvas_draw.visible = v and sub_on
	_sub_bar.visible = v and sub_on


func on_sonar_triggered() -> void:
	sonar_reveal_t = SONAR_MARK_DURATION


func start_challenge() -> void:
	challenge_active = true
	challenge_time_left = CHALLENGE_DURATION
	challenge_scores.clear()
	challenge_s_count = 0
	challenge_total = 0
	result_open = false
	_result_modal.visible = false
	codex_open = false
	_codex_modal.visible = false
	_refresh_sub_bar()


func stop_challenge_to_roam() -> void:
	challenge_active = false
	result_open = false
	_result_modal.visible = false
	_refresh_sub_bar()


func toggle_codex() -> void:
	codex_open = not codex_open
	if codex_open:
		_score_card.visible = false
		_score_card_t = 0.0
		_rebuild_codex_ui()
	_codex_modal.visible = codex_open


func hide_score_card() -> void:
	_score_card_t = 0.0
	if _score_card != null:
		_score_card.visible = false


func close_modals() -> bool:
	if result_open:
		result_open = false
		_result_modal.visible = false
		return true
	if codex_open:
		codex_open = false
		_codex_modal.visible = false
		return true
	return false


func is_modal_open() -> bool:
	return codex_open or result_open


func get_codex_count() -> int:
	return codex_grades.size()


func get_relic_count() -> int:
	return collected_relics.size()


func _get_target_world_pos(id: String) -> Dictionary:
	# Returns {"pos": Vector3, "valid": bool}
	match id:
		"whale":
			if _whale_provider.is_valid():
				return {"pos": _whale_provider.call(), "valid": true}
		"manta_arch":
			if _expansion != null:
				var mantas: Array = _expansion.call("get_arch_mantas")
				if not mantas.is_empty():
					var mn: Node3D = mantas[0]["node"]
					return {"pos": mn.global_position, "valid": true}
		"wreck_school":
			if _expansion != null and _expansion.target_wreck_school_anchor != null:
				return {"pos": _expansion.target_wreck_school_anchor.global_position, "valid": true}
		"jelly_trench":
			if _expansion != null and _expansion.target_trench_anchor != null:
				return {"pos": _expansion.target_trench_anchor.global_position, "valid": true}
		"thermal_plume":
			if _expansion != null and _expansion.target_thermal_anchor != null:
				return {"pos": _expansion.target_thermal_anchor.global_position, "valid": true}
		"emperor_jelly":
			if _expansion != null:
				var ej: Node3D = _expansion.call("get_emperor_jelly")
				if ej != null:
					return {"pos": ej.global_position, "valid": true}
		"glow_turtles":
			if _expansion != null:
				var ts: Array = _expansion.call("get_turtles")
				if ts.size() >= 2:
					var p0 := (ts[0]["node"] as Node3D).global_position
					var p1 := (ts[1]["node"] as Node3D).global_position
					return {"pos": (p0 + p1) * 0.5, "valid": true}
		"lanternfish":
			if _expansion != null:
				return {"pos": _expansion.call("get_lanternfish_anchor"), "valid": true}
		"wreck_relic":
			if _expansion != null:
				return {"pos": _expansion.call("get_relic_world_pos", "wreck_bell"), "valid": true}
		"across_glass":
			if _player_head_provider.is_valid():
				return {"pos": _player_head_provider.call(), "valid": true}
		"whale_shark", "oarfish", "dumbo_octo", "sea_angels":
			if _expansion != null and _expansion.has_method("get_bonus_anchor"):
				return _expansion.call("get_bonus_anchor", id)
	return {"pos": Vector3.ZERO, "valid": false}


func _spec_by_id(id: String) -> Dictionary:
	for sp in CODEX_SPECS:
		if String(sp["id"]) == id:
			return sp
	for sp in BONUS_SPECS:
		if String(sp["id"]) == id:
			return sp
	return {}


func _is_bonus_id(id: String) -> bool:
	for sp in BONUS_SPECS:
		if String(sp["id"]) == id:
			return true
	return false


# ---------- Capture / Scoring / Relic Collection ----------

func try_interact_or_capture() -> bool:
	# Priority 1: nearby uncollected relic scan!
	if nearby_relic_id != "":
		return collect_relic(nearby_relic_id)
	# Priority 2: capture currently locked target (or forgiving snap at >= 0.35 progress)
	if locked_id != "" and locked_progress >= 0.32:
		return capture_target(locked_id)
	return false


func collect_relic(rid: String) -> bool:
	if rid == "" or collected_relics.has(rid):
		return false
	collected_relics.append(rid)
	if _expansion != null and _expansion.has_method("sync_collected_relics"):
		_expansion.call("sync_collected_relics", collected_relics)
	_save_to_worldhub()
	_play_sfx(_wav_relic, -6.5, 1.0)
	var sp: Dictionary = _expansion.call("get_relic_spec", rid) if _expansion != null else {}
	var rname := String(sp.get("name", rid))
	_show_score_card("遗物", "已回收 · " + rname, "返回一楼水母塔旁展柜可欣赏 (%d/5)" % collected_relics.size(), Color(0.98, 0.80, 0.36))
	_flash_alpha = 0.42
	nearby_relic_id = ""
	if codex_open:
		_rebuild_codex_ui()
	return true


func capture_target(id: String) -> bool:
	if _cam == null or _sub == null:
		return false
	var sp := _spec_by_id(id)
	if sp.is_empty():
		return false
	var t_info := _get_target_world_pos(id)
	if not bool(t_info["valid"]):
		return false
	var target_pos: Vector3 = t_info["pos"]
	var dist := _cam.global_position.distance_to(target_pos)
	var vp := get_viewport().get_visible_rect().size
	var center := vp * 0.5
	var s_pos := _cam.unproject_position(target_pos)
	var screen_off := s_pos.distance_to(center)

	# 1. Centering (0..35)
	var c_score := int(round(clampf(1.0 - screen_off / 210.0, 0.0, 1.0) * 35.0))
	# 2. Ideal Distance (0..25)
	var d_min: float = float(sp["ideal_min"])
	var d_max: float = float(sp["ideal_max"])
	var d_score := 25
	if dist < d_min:
		d_score = int(round(clampf(dist / maxf(d_min, 0.1), 0.3, 1.0) * 25.0))
	elif dist > d_max:
		d_score = int(round(clampf(1.0 - (dist - d_max) / 22.0, 0.15, 1.0) * 25.0))
	# 3. Headlamp synergy (0..20)
	var lamp_mode: int = int(_sub.get("lamp_mode"))
	var pref: int = int(sp["lamp_pref"])
	var notes: Array[String] = []
	var l_score := 12
	if pref == -1:
		l_score = 16 if dist < 24.0 else 10
	elif lamp_mode == pref:
		l_score = 20
		notes.append("幽蓝灯加持" if lamp_mode == 1 else "暖金灯照射")
	else:
		l_score = 8
	# 4. Dynamic / Timing / Egg bonus (0..20)
	var b_score := 12
	var preset_idx := int(_preset_getter.call()) if _preset_getter.is_valid() else 0
	if id == "across_glass":
		var sp_p: Vector3 = _sub.get("sub_pos")
		if sp_p.z < -12.0 and sp_p.y > 2.2 and sp_p.y < 9.2:
			b_score = 20; notes.append("隔窗构图绝佳")
		else:
			b_score = 8
	elif id == "lanternfish" and _expansion != null:
		var wk := float(_expansion.call("get_lanternfish_wake"))
		if wk > 0.55:
			b_score = 20; notes.append("灯笼鱼群已唤醒")
		else:
			b_score = 10
	elif id == "emperor_jelly":
		if preset_idx == 1 or lamp_mode == 1:
			b_score = 20; notes.append("流金荧光绽放")
	elif id == "glow_turtles" and _expansion != null:
		var ts: Array = _expansion.call("get_turtles")
		if ts.size() >= 2:
			var p0 := _cam.unproject_position((ts[0]["node"] as Node3D).global_position)
			var p1 := _cam.unproject_position((ts[1]["node"] as Node3D).global_position)
			if p0.distance_to(p1) < 360.0:
				b_score = 20; notes.append("双龟同框")
	elif id == "manta_arch":
		b_score = 18; notes.append("穿拱动态")
	elif id == "wreck_relic" and sonar_reveal_t > 0.0:
		b_score = 20; notes.append("声呐精准定位")
	elif not codex_grades.has(id):
		b_score = 18; notes.append("首次收录")

	if c_score >= 28: notes.insert(0, "居中极佳")
	if d_score >= 23: notes.append("距感完美")

	var total := clampi(c_score + d_score + l_score + b_score, 20, 100)
	var grade := "S" if total >= 86 else ("A" if total >= 70 else ("B" if total >= 52 else "C"))
	var g_col := Color(1.0, 0.84, 0.30) if grade == "S" else (Color(0.36, 0.92, 1.0) if grade == "A" else (Color(0.76, 0.88, 0.96) if grade == "B" else Color(0.68, 0.72, 0.76)))

	var is_bonus := _is_bonus_id(id)
	# Update persistent codex record or bonus encounter record (keep highest score per target)
	if is_bonus:
		var prev_b: Dictionary = bonus_grades.get(id, {})
		if total > int(prev_b.get("score", -1)):
			bonus_grades[id] = {"grade": grade, "score": total}
		notes.append("深海奇遇抓拍")
	else:
		var prev: Dictionary = codex_grades.get(id, {})
		if total > int(prev.get("score", -1)):
			codex_grades[id] = {"grade": grade, "score": total}
			_save_to_worldhub()

	# Update active 90s challenge score
	if challenge_active:
		var prev_run := int(challenge_scores.get(id, 0))
		if total > prev_run:
			challenge_scores[id] = total
		challenge_total = 0
		challenge_s_count = 0
		for cid in challenge_scores:
			var sc_v := int(challenge_scores[cid])
			challenge_total += sc_v
			if sc_v >= 86:
				challenge_s_count += 1

	_flash_alpha = 0.62
	_play_sfx(_wav_shutter, -5.5, 1.06 if grade == "S" else 1.0)
	var breakdown := " · ".join(notes.slice(0, 3)) if not notes.is_empty() else "已记录图鉴"
	_show_score_card(grade + " 级", "%s  %d分" % [String(sp["name"]), total], breakdown, g_col)
	if codex_open:
		_rebuild_codex_ui()
	return true


func _show_score_card(badge: String, title: String, sub: String, col: Color) -> void:
	_lbl_sc_grade.text = badge
	_lbl_sc_grade.add_theme_color_override("font_color", col)
	_lbl_sc_title.text = title
	_lbl_sc_sub.text = sub
	_score_card.visible = true
	_score_card_t = 3.5


# ---------- Per-Frame Update ----------

func update(delta: float) -> void:
	var sub_on := (_sub != null and bool(_sub.call("is_active")))
	_canvas_draw.visible = _hud_visible and sub_on
	_sub_bar.visible = _hud_visible and sub_on

	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.2)
		_flash_rect.color.a = _flash_alpha
	if _score_card_t > 0.0:
		_score_card_t -= delta
		if _score_card_t <= 0.0:
			_score_card.visible = false
	if sonar_reveal_t > 0.0:
		sonar_reveal_t = maxf(0.0, sonar_reveal_t - delta)

	if challenge_active and not result_open:
		challenge_time_left = maxf(0.0, challenge_time_left - delta)
		if challenge_time_left <= 0.0:
			_finish_challenge()

	if not sub_on or _cam == null:
		_relic_prompt.visible = false
		locked_id = ""
		locked_progress = 0.0
		nearby_relic_id = ""
		return

	# Check nearby uncollected relic pickup
	var sp: Vector3 = _sub.get("sub_pos")
	var best_rid := ""
	var best_rd := RELIC_PICKUP_DIST
	if _expansion != null:
		for rspec in _expansion.RELIC_SPECS:
			var rid := String(rspec["id"])
			if collected_relics.has(rid):
				continue
			var rp: Vector3 = rspec["pos"]
			var d := sp.distance_to(rp)
			if d < best_rd:
				best_rd = d
				best_rid = rid
	nearby_relic_id = best_rid
	if nearby_relic_id != "" and _expansion != null:
		var rinfo: Dictionary = _expansion.call("get_relic_spec", nearby_relic_id)
		_lbl_relic_prompt.text = "E 扫描回收遗物：%s（%.1fm）" % [String(rinfo.get("name", "")), best_rd]
		_relic_prompt.visible = _hud_visible and not is_modal_open()
	else:
		_relic_prompt.visible = false

	# Focus Lock-On scan (pick closest target inside center reticle radius!)
	var vp := get_viewport().get_visible_rect().size
	var center := vp * 0.5
	var lock_radius := 135.0
	var cand_id := ""
	var cand_score := 99999.0
	var cand_dist := 0.0
	var cand_spos := center
	var cam_fwd := -_cam.global_transform.basis.z

	var all_targets: Array = []
	all_targets.append_array(CODEX_SPECS)
	all_targets.append_array(BONUS_SPECS)
	for cspec in all_targets:
		var cid := String(cspec["id"])
		var t_info := _get_target_world_pos(cid)
		if not bool(t_info["valid"]):
			continue
		var wp: Vector3 = t_info["pos"]
		# For across_glass, require submarine to be outside the dome glass looking inward!
		if cid == "across_glass":
			if sp.z > -11.5 or sp.y < 1.8 or sp.y > 10.5:
				continue
		var to_t := wp - _cam.global_position
		var dist := to_t.length()
		if dist < 1.0 or dist > 48.0:
			continue
		if cam_fwd.dot(to_t.normalized()) < 0.55:
			continue
		var s_pos := _cam.unproject_position(wp)
		var off := s_pos.distance_to(center)
		if off <= lock_radius:
			var metric := off + dist * 0.45
			if metric < cand_score:
				cand_score = metric
				cand_id = cid
				cand_dist = dist
				cand_spos = s_pos

	if cand_id != "" and not is_modal_open():
		if cand_id != locked_id:
			locked_id = cand_id
			locked_progress = 0.0
			_last_lock_id = ""
		else:
			locked_progress = minf(1.0, locked_progress + delta / LOCK_TIME)
			if locked_progress >= 1.0 and _last_lock_id != locked_id:
				_last_lock_id = locked_id
				_play_sfx(_wav_lock, -12.0, 1.08)
		locked_dist = cand_dist
		locked_screen_pos = cand_spos
	else:
		locked_id = ""
		locked_progress = maxf(0.0, locked_progress - delta * 3.0)
		_last_lock_id = ""

	_refresh_sub_bar()
	_canvas_draw.queue_redraw()


func _finish_challenge() -> void:
	challenge_active = false
	var is_new := challenge_total > best_challenge
	if is_new:
		best_challenge = challenge_total
	_save_to_worldhub()
	_play_sfx(_wav_finish, -6.0, 1.0)
	_lbl_res_body.text = (
		"本轮总分：%d 分%s\n" +
		"拍摄收录：%d / 10 项\n" +
		"S 级佳作：%d 项\n" +
		"累计遗物：%d / 5 件\n" +
		"历史最佳：%d 分"
	) % [
		challenge_total,
		"（新纪录！）" if is_new else "",
		challenge_scores.size(),
		challenge_s_count,
		collected_relics.size(),
		best_challenge,
	]
	result_open = true
	_result_modal.visible = true
	_score_card.visible = false
	_score_card_t = 0.0
	_refresh_sub_bar()


# ---------- Custom Crisp Vector HUD Overlay (Curved FPV Arcs, Reticle, Sonar Pips) ----------

func _draw_overlay(c: Control) -> void:
	if _sub == null or _cam == null:
		return
	var sz := c.size
	var center := sz * 0.5
	var fpv := bool(_sub.call("is_fpv"))
	var font := ThemeDB.fallback_font

	# 1. Minimal Sci-Fi Curved FPV Glass Bezel & Arcs (unobtrusive, crystal clear!)
	if fpv:
		var edge_col := Color(0.32, 0.88, 1.0, 0.34)
		var faint := Color(0.56, 0.90, 1.0, 0.14)
		# Subtle inner peripheral vignette rings
		c.draw_arc(center, minf(sz.x, sz.y) * 0.58, 0.0, TAU, 72, faint, 24.0, true)
		# Curved left & right aerospace horizon arcs
		c.draw_arc(center, 275.0, PI - 0.52, PI + 0.52, 32, edge_col, 2.0, true)
		c.draw_arc(center, 275.0, -0.52, 0.52, 32, edge_col, 2.0, true)
		# Fine curved glass canopy ticks
		for ti in range(-3, 4):
			var a := float(ti) * 0.14
			var p1 := center + Vector2(cos(a), sin(a)) * 275.0
			var p2 := center + Vector2(cos(a), sin(a)) * 286.0
			c.draw_line(p1, p2, edge_col, 1.5, true)
			var p3 := center + Vector2(-cos(a), sin(a)) * 275.0
			var p4 := center + Vector2(-cos(a), sin(a)) * 286.0
			c.draw_line(p3, p4, edge_col, 1.5, true)

	# 2. Subtle Center Reticle & Focus Lock-On Brackets (cyan -> emerald green!)
	var ready := (locked_id != "" and locked_progress >= 1.0)
	var r_col := Color(0.32, 1.0, 0.58, 0.95) if ready else (Color(0.56, 0.94, 1.0, 0.84) if locked_id != "" else Color(0.84, 0.96, 1.0, 0.42))
	var box_r := lerpf(48.0, 30.0, locked_progress) if locked_id != "" else 24.0
	var seg := 11.0
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := center + Vector2(sx * box_r, sy * box_r)
			c.draw_line(corner, corner + Vector2(-sx * seg, 0.0), r_col, 2.0, true)
			c.draw_line(corner, corner + Vector2(0.0, -sy * seg), r_col, 2.0, true)
	c.draw_circle(center, 2.2, r_col)

	if locked_id != "" and font != null:
		var sp := _spec_by_id(locked_id)
		var tag := "%s · %.1fm" % [String(sp.get("name", locked_id)), locked_dist]
		var state_txt := "已锁定 · 左键 / E 拍摄" if ready else "对焦中… %d%%" % int(locked_progress * 100.0)
		c.draw_arc(center, 38.0, -PI * 0.5, -PI * 0.5 + TAU * locked_progress, 28, r_col, 2.4, true)
		c.draw_string(font, Vector2(center.x - 140.0, center.y + box_r + 22.0), tag, HORIZONTAL_ALIGNMENT_CENTER, 280.0, 14, Color(0.96, 0.99, 1.0))
		c.draw_string(font, Vector2(center.x - 140.0, center.y + box_r + 40.0), state_txt, HORIZONTAL_ALIGNMENT_CENTER, 280.0, 12, r_col)

	# 3. Sonar Ping Diegetic Markers (de-cluttered & anti-overlap!)
	if sonar_reveal_t > 0.0 and font != null:
		var alpha := clampf(sonar_reveal_t / 1.5, 0.0, 1.0)
		var cam_fwd := -_cam.global_transform.basis.z
		var markers: Array[Dictionary] = []
		for cspec in CODEX_SPECS:
			var cid := String(cspec["id"])
			if codex_grades.has(cid) or cid == locked_id:
				continue
			var ti := _get_target_world_pos(cid)
			if not bool(ti["valid"]): continue
			var wp: Vector3 = ti["pos"]
			var to_t := wp - _cam.global_position
			if cam_fwd.dot(to_t.normalized()) < 0.14: continue
			var sp2 := _cam.unproject_position(wp)
			if locked_id != "" and sp2.distance_to(center) < 120.0: continue
			sp2.x = clampf(sp2.x, 76.0, sz.x - 76.0)
			sp2.y = clampf(sp2.y, 78.0, sz.y - 116.0)
			var is_rare := String(cspec["kind"]) != "基础"
			markers.append({
				"pos": sp2,
				"label": "%s %.0fm" % [String(cspec["name"]), to_t.length()],
				"col": Color(1.0, 0.84, 0.36, alpha) if is_rare else Color(0.32, 0.94, 1.0, alpha),
				"r": 8.0,
			})
		for bspec in BONUS_SPECS:
			var bid := String(bspec["id"])
			if bonus_grades.has(bid) or bid == locked_id:
				continue
			var ti := _get_target_world_pos(bid)
			if not bool(ti["valid"]): continue
			var wp: Vector3 = ti["pos"]
			var to_t := wp - _cam.global_position
			if to_t.length() > 38.0 or cam_fwd.dot(to_t.normalized()) < 0.18: continue
			var sp2 := _cam.unproject_position(wp)
			if locked_id != "" and sp2.distance_to(center) < 120.0: continue
			sp2.x = clampf(sp2.x, 76.0, sz.x - 76.0)
			sp2.y = clampf(sp2.y, 78.0, sz.y - 116.0)
			markers.append({
				"pos": sp2,
				"label": "奇遇·%s %.0fm" % [String(bspec["name"]), to_t.length()],
				"col": Color(1.0, 0.68, 0.88, alpha),
				"r": 7.5,
			})
		if _expansion != null:
			for rspec in _expansion.RELIC_SPECS:
				var rid := String(rspec["id"])
				if collected_relics.has(rid): continue
				var wp: Vector3 = rspec["pos"]
				var to_t := wp - _cam.global_position
				if cam_fwd.dot(to_t.normalized()) < 0.14: continue
				var sp2 := _cam.unproject_position(wp)
				if locked_id != "" and sp2.distance_to(center) < 105.0: continue
				sp2.x = clampf(sp2.x, 76.0, sz.x - 76.0)
				sp2.y = clampf(sp2.y, 78.0, sz.y - 116.0)
				markers.append({
					"pos": sp2,
					"label": "遗物 %.0fm" % to_t.length(),
					"col": Color(1.0, 0.64, 0.30, alpha),
					"r": 9.0,
				})
		# Gentle vertical label repulsion so nearby markers never stack or overlap!
		for mi in range(markers.size()):
			for mj in range(mi + 1, markers.size()):
				var p1: Vector2 = markers[mi]["pos"]
				var p2: Vector2 = markers[mj]["pos"]
				if absf(p1.x - p2.x) < 118.0 and absf(p1.y - p2.y) < 28.0:
					p2.y = clampf(p1.y - 28.0 if p2.y <= p1.y else p1.y + 28.0, 76.0, sz.y - 112.0)
					markers[mj]["pos"] = p2
		for mk in markers:
			var mp: Vector2 = mk["pos"]
			var mc: Color = mk["col"]
			_draw_diamond(c, mp, float(mk["r"]), mc)
			c.draw_string(font, mp + Vector2(-78.0, -12.0), String(mk["label"]), HORIZONTAL_ALIGNMENT_CENTER, 156.0, 11, mc)


func _draw_diamond(c: Control, p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([
		p + Vector2(0, -r), p + Vector2(r, 0),
		p + Vector2(0, r), p + Vector2(-r, 0), p + Vector2(0, -r),
	])
	c.draw_polyline(pts, col, 2.0, true)


# ---------- UI Construction ----------

func _make_style(bg: Color, border := Color(0.46, 0.84, 0.96, 0.48), radius := 10, pad_x := 12, pad_y := 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(1); sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x; sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y; sb.content_margin_bottom = pad_y
	return sb


func _make_btn(txt: String, cb: Callable, min_w := 0) -> Button:
	var b := Button.new(); b.text = txt; b.focus_mode = Control.FOCUS_NONE
	if min_w > 0: b.custom_minimum_size = Vector2(min_w, 32)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	b.add_theme_stylebox_override("normal", _make_style(Color(0.04, 0.14, 0.24, 0.82), Color(0.38, 0.78, 0.92, 0.48), 8, 10, 5))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.10, 0.28, 0.42, 0.94), Color(0.96, 0.82, 0.46, 0.90), 8, 10, 5))
	b.pressed.connect(cb)
	return b


func _build_ui() -> void:
	# 1. Vector canvas overlay
	_canvas_draw = SubHudCanvas.new()
	_canvas_draw.obs = self
	_canvas_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas_draw.visible = false
	add_child(_canvas_draw)

	# 2. Delicate Shutter Flash Overlay
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(0.86, 0.98, 1.0, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)

	# 3. Bottom Compact Submarine Control Dock
	_sub_bar = PanelContainer.new()
	_sub_bar.add_theme_stylebox_override("panel", _make_style(Color(0.03, 0.10, 0.18, 0.84), Color(0.42, 0.84, 0.96, 0.56), 12, 14, 8))
	_sub_bar.anchor_left = 0.0; _sub_bar.anchor_right = 1.0; _sub_bar.anchor_top = 1.0; _sub_bar.anchor_bottom = 1.0
	_sub_bar.offset_left = 18; _sub_bar.offset_right = -18; _sub_bar.offset_top = -64; _sub_bar.offset_bottom = -16
	_sub_bar.visible = false
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 7); hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_lbl_mode_badge = Label.new()
	_lbl_mode_badge.add_theme_font_size_override("font_size", 12)
	_lbl_mode_badge.add_theme_color_override("font_color", Color(0.46, 0.94, 1.0))
	hb.add_child(_lbl_mode_badge)
	hb.add_child(VSeparator.new())
	_lbl_sub_info = Label.new()
	_lbl_sub_info.add_theme_font_size_override("font_size", 12)
	_lbl_sub_info.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	hb.add_child(_lbl_sub_info)
	hb.add_child(VSeparator.new())
	_btn_view = _make_btn("V 第三人称", func(): request_toggle_view.emit())
	_btn_lamp = _make_btn("L 暖金灯", func(): request_toggle_lamp.emit())
	_btn_sonar = _make_btn("F 声呐", func(): request_sonar.emit())
	_btn_codex = _make_btn("J 图鉴 0/10", toggle_codex)
	_btn_challenge = _make_btn("开启90s挑战", func():
		if challenge_active: stop_challenge_to_roam()
		else: start_challenge()
	)
	_btn_return = _make_btn("Esc 返航温室", func(): request_recall.emit())
	_btn_return.modulate = Color(1.0, 0.90, 0.66)
	for b in [_btn_view, _btn_lamp, _btn_sonar, _btn_codex, _btn_challenge, _btn_return]:
		hb.add_child(b)
	_sub_bar.add_child(hb)
	add_child(_sub_bar)

	# 4. Relic Scan Prompt
	_relic_prompt = PanelContainer.new()
	_relic_prompt.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.14, 0.22, 0.92), Color(0.98, 0.78, 0.34, 0.94), 10))
	_relic_prompt.anchor_left = 0.5; _relic_prompt.anchor_right = 0.5; _relic_prompt.anchor_top = 1.0; _relic_prompt.anchor_bottom = 1.0
	_relic_prompt.offset_left = -220; _relic_prompt.offset_right = 220; _relic_prompt.offset_top = -114; _relic_prompt.offset_bottom = -74
	_lbl_relic_prompt = Label.new(); _lbl_relic_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_relic_prompt.add_theme_font_size_override("font_size", 14)
	_lbl_relic_prompt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.70))
	_relic_prompt.add_child(_lbl_relic_prompt); _relic_prompt.visible = false
	add_child(_relic_prompt)

	# 5. Photo Capture Score Card (Upper Right)
	_score_card = PanelContainer.new()
	_score_card.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.12, 0.22, 0.92), Color(0.46, 0.88, 1.0, 0.78), 12, 16, 12))
	_score_card.anchor_left = 1.0; _score_card.anchor_right = 1.0; _score_card.anchor_top = 0.0; _score_card.anchor_bottom = 0.0
	_score_card.offset_left = -316; _score_card.offset_right = -18; _score_card.offset_top = 64; _score_card.offset_bottom = 152
	_score_card.visible = false
	var shb := HBoxContainer.new(); shb.add_theme_constant_override("separation", 14)
	_lbl_sc_grade = Label.new(); _lbl_sc_grade.add_theme_font_size_override("font_size", 28); _lbl_sc_grade.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shb.add_child(_lbl_sc_grade)
	var svb := VBoxContainer.new(); svb.add_theme_constant_override("separation", 2)
	_lbl_sc_title = Label.new(); _lbl_sc_title.add_theme_font_size_override("font_size", 15); _lbl_sc_title.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
	_lbl_sc_sub = Label.new(); _lbl_sc_sub.add_theme_font_size_override("font_size", 12); _lbl_sc_sub.add_theme_color_override("font_color", Color(0.72, 0.88, 0.96))
	svb.add_child(_lbl_sc_title); svb.add_child(_lbl_sc_sub)
	shb.add_child(svb)
	_score_card.add_child(shb)
	add_child(_score_card)

	# 6. Codex Modal (`J`)
	_codex_modal = PanelContainer.new()
	_codex_modal.add_theme_stylebox_override("panel", _make_style(Color(0.03, 0.09, 0.16, 0.96), Color(0.46, 0.84, 0.96, 0.82), 16, 22, 18))
	_codex_modal.anchor_left = 0.5; _codex_modal.anchor_right = 0.5; _codex_modal.anchor_top = 0.5; _codex_modal.anchor_bottom = 0.5
	_codex_modal.offset_left = -430; _codex_modal.offset_right = 430; _codex_modal.offset_top = -255; _codex_modal.offset_bottom = 255
	_codex_modal.visible = false
	var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 12)
	_codex_header = Label.new(); _codex_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_codex_header.add_theme_font_size_override("font_size", 20); _codex_header.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	cv.add_child(_codex_header)
	_codex_seals_lbl = Label.new(); _codex_seals_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_codex_seals_lbl.add_theme_font_size_override("font_size", 12); _codex_seals_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.46))
	cv.add_child(_codex_seals_lbl)
	_codex_grid = GridContainer.new(); _codex_grid.columns = 2
	_codex_grid.add_theme_constant_override("h_separation", 12); _codex_grid.add_theme_constant_override("v_separation", 8)
	cv.add_child(_codex_grid)
	var r_title := Label.new(); r_title.text = "深海遗物 / 漂流瓶（收集后陈列于一楼水母塔旁玻璃展柜）"
	r_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_title.add_theme_font_size_override("font_size", 12); r_title.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	cv.add_child(r_title)
	_codex_relics_row = HBoxContainer.new(); _codex_relics_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_codex_relics_row.add_theme_constant_override("separation", 10)
	cv.add_child(_codex_relics_row)
	var foot := HBoxContainer.new(); foot.alignment = BoxContainer.ALIGNMENT_CENTER; foot.add_theme_constant_override("separation", 12)
	foot.add_child(_make_btn("开启 90s 观察挑战", func(): request_launch_and_challenge.emit(), 160))
	foot.add_child(_make_btn("关闭图鉴 (J / Esc)", func(): codex_open = false; _codex_modal.visible = false, 150))
	cv.add_child(foot)
	_codex_modal.add_child(cv)
	add_child(_codex_modal)

	# 7. 90s Challenge Result Modal
	_result_modal = PanelContainer.new()
	_result_modal.add_theme_stylebox_override("panel", _make_style(Color(0.03, 0.10, 0.19, 0.96), Color(0.98, 0.82, 0.42, 0.90), 16, 26, 20))
	_result_modal.anchor_left = 0.5; _result_modal.anchor_right = 0.5; _result_modal.anchor_top = 0.5; _result_modal.anchor_bottom = 0.5
	_result_modal.offset_left = -220; _result_modal.offset_right = 220; _result_modal.offset_top = -155; _result_modal.offset_bottom = 155
	_result_modal.visible = false
	var rv := VBoxContainer.new(); rv.add_theme_constant_override("separation", 14)
	var rt := Label.new(); rt.text = "90s 潮汐观察挑战 · 结算"
	rt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rt.add_theme_font_size_override("font_size", 20); rt.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	rv.add_child(rt)
	_lbl_res_body = Label.new(); _lbl_res_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_res_body.add_theme_font_size_override("font_size", 15); _lbl_res_body.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	rv.add_child(_lbl_res_body)
	var rh := HBoxContainer.new(); rh.alignment = BoxContainer.ALIGNMENT_CENTER; rh.add_theme_constant_override("separation", 10)
	rh.add_child(_make_btn("再来一局", func(): start_challenge(), 100))
	rh.add_child(_make_btn("切回治愈漫游", func(): stop_challenge_to_roam(), 115))
	rh.add_child(_make_btn("返航温室", func(): stop_challenge_to_roam(); request_recall.emit(), 95))
	rv.add_child(rh)
	_result_modal.add_child(rv)
	add_child(_result_modal)


func _refresh_sub_bar() -> void:
	if _sub == null: return
	var depth := float(_sub.call("get_depth_m"))
	var d_dome := float(_sub.call("get_dome_dist_m"))
	var cd := float(_sub.call("get_sonar_cooldown"))
	var up := float(_sub.call("get_updraft_strength"))
	var sonar_txt := "声呐就绪" if cd <= 0.01 else "冷却 %.1fs" % cd
	var up_txt := " · ↑热泉托举" if up > 0.25 else ""
	_lbl_sub_info.text = "深 %.1fm · 距穹顶 %.1fm · %s%s" % [depth, d_dome, sonar_txt, up_txt]
	if challenge_active:
		_lbl_mode_badge.text = "挑战 %.1fs · %d分" % [challenge_time_left, challenge_total]
		_lbl_mode_badge.add_theme_color_override("font_color", Color(1.0, 0.80, 0.36))
		_btn_challenge.text = "退出挑战"
	else:
		_lbl_mode_badge.text = "治愈漫游 · 无限电量"
		_lbl_mode_badge.add_theme_color_override("font_color", Color(0.46, 0.94, 1.0))
		_btn_challenge.text = "开启90s挑战"
	_btn_view.text = "V 舱内FPV" if bool(_sub.call("is_fpv")) else "V 第三人称"
	_btn_lamp.text = "L " + String(_sub.call("get_lamp_label"))
	_btn_codex.text = "J 图鉴 %d/10" % codex_grades.size()
	_btn_sonar.modulate = Color(0.56, 0.96, 1.0) if cd <= 0.01 else Color(0.72, 0.78, 0.82)


func _rebuild_codex_ui() -> void:
	_codex_header.text = "深海观察图鉴  %d / 10   ·   遗物  %d / 5   ·   90s 最佳  %d 分" % [codex_grades.size(), collected_relics.size(), best_challenge]
	var nav_ok := codex_grades.size() >= 6
	var nat_ok := codex_grades.size() >= 10 and collected_relics.size() >= 5
	_codex_seals_lbl.text = "印章：%s 深海领航员 (≥6图鉴)   |   %s 渊蓝博物学家 (10图鉴+5遗物)   |   深海奇遇 %d / 4" % ["★" if nav_ok else "☆", "★" if nat_ok else "☆", bonus_grades.size()]

	for ch in _codex_grid.get_children():
		ch.queue_free()
	for sp in CODEX_SPECS:
		var cid := String(sp["id"])
		var rec: Dictionary = codex_grades.get(cid, {})
		var got := not rec.is_empty()
		var kind := String(sp["kind"])
		var border_c := Color(0.98, 0.80, 0.34, 0.78) if (got and String(rec["grade"]) == "S") else (Color(0.36, 0.82, 0.96, 0.65) if got else Color(0.28, 0.42, 0.54, 0.42))
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(394, 54)
		card.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.14, 0.24, 0.92 if got else 0.62), border_c, 8, 12, 6))
		var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10)
		var vb := VBoxContainer.new(); vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		title.text = "[%s] %s · %s" % [kind, String(sp["name"]), String(sp["zone"])]
		title.add_theme_font_size_override("font_size", 13)
		title.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0) if got else Color(0.68, 0.78, 0.86))
		var hint := Label.new(); hint.text = String(sp["hint"])
		hint.add_theme_font_size_override("font_size", 11)
		hint.add_theme_color_override("font_color", Color(0.60, 0.78, 0.88))
		vb.add_child(title); vb.add_child(hint)
		hb.add_child(vb)
		var g_lbl := Label.new()
		g_lbl.text = ("%s · %d" % [String(rec["grade"]), int(rec["score"])]) if got else "未记录"
		g_lbl.add_theme_font_size_override("font_size", 14)
		g_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34) if (got and String(rec["grade"]) == "S") else (Color(0.42, 0.92, 1.0) if got else Color(0.48, 0.58, 0.66)))
		hb.add_child(g_lbl)
		card.add_child(hb)
		_codex_grid.add_child(card)

	for ch in _codex_relics_row.get_children():
		ch.queue_free()
	if _expansion != null:
		for rspec in _expansion.RELIC_SPECS:
			var rid := String(rspec["id"])
			var got := collected_relics.has(rid)
			var col: Color = rspec["col"]
			var badge := PanelContainer.new()
			badge.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.16, 0.26, 0.90 if got else 0.50), col if got else Color(0.32, 0.44, 0.54, 0.42), 8, 8, 5))
			var rl := Label.new()
			rl.text = ("◆ " if got else "◇ ") + String(rspec["name"])
			rl.add_theme_font_size_override("font_size", 11)
			rl.add_theme_color_override("font_color", col.lightened(0.28) if got else Color(0.56, 0.66, 0.74))
			badge.add_child(rl)
			_codex_relics_row.add_child(badge)


# ---------- Audio ----------

func _init_audio() -> void:
	_audio = AudioStreamPlayer.new()
	add_child(_audio)
	_wav_shutter = _bake_shutter_wav()
	_wav_relic = _bake_chime_wav([523.25, 659.25, 783.99, 1046.5], 0.75)
	_wav_lock = _bake_chime_wav([880.0], 0.16)
	_wav_finish = _bake_chime_wav([392.0, 523.25, 659.25, 783.99], 1.1)


func _bake_wav(samples: PackedFloat32Array, sr: int) -> AudioStreamWAV:
	var d := PackedByteArray(); d.resize(samples.size() * 2)
	for i in range(samples.size()):
		var iv := int(clampf(samples[i], -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = d
	return w


func _bake_shutter_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 0.28); var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var click := sin(t * TAU * 1240.0) * exp(-t * 48.0) * 0.42
		var confirm := sin(t * TAU * 660.0) * minf(t / 0.015, 1.0) * exp(-t * 11.0) * 0.34
		buf[i] = click + confirm
	return _bake_wav(buf, sr)


func _bake_chime_wav(notes: Array, dur: float) -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * dur); var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr); var v := 0.0
		for ni in range(notes.size()):
			var t0 := float(ni) * 0.08
			if t >= t0:
				var dt := t - t0
				v += sin(dt * TAU * float(notes[ni])) * exp(-dt * 5.8) * 0.26
		buf[i] = v
	return _bake_wav(buf, sr)


func _play_sfx(wav: AudioStreamWAV, vol_db := -7.0, pitch_s := 1.0) -> void:
	var on := bool(_sfx_getter.call()) if _sfx_getter.is_valid() else true
	if on and _audio != null and wav != null:
		_audio.stream = wav; _audio.volume_db = vol_db; _audio.pitch_scale = pitch_s; _audio.play()
