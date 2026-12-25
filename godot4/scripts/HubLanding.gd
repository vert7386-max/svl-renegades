extends Control

# SVL // 六境漫游 — Web & Desktop Landing Hub
# Opens straight into the 6 distinct playable 3D worlds using live postcard previews
# and WorldHub's persistent seals/records. Zero 3D warmup cost so the website feels instant.

const CARD_DIR := "res://assets/textures/hub/"
const LEGACY_MAIN_SCENE := "res://scenes/Main.tscn"

const GENRE_BADGES := {
	"mirage":      "光束解谜 · 冲沙",
	"castle":      "捉迷藏 · 心跳潜行",
	"abyss":       "潜艇探索 · 图鉴",
	"snackstreet": "烤串经营 · 爆单",
	"coast":       "汽艇竞速 · 夺杯",
	"alpine":      "三线滑雪 · 温泉",
}

var _stars: Array[Dictionary] = []
var _time := 0.0
var _sfx_btn: Button
var _bgm_btn: Button
var _sfx_on := true
var _bgm_on := false
var _launching := false


class StarfieldBg extends Control:
	var stars: Array[Dictionary] = []
	var t := 0.0

	func _draw() -> void:
		var sz := size
		# Deep midnight-to-indigo gradient bands
		var bands := 18
		var c_top := Color(0.04, 0.06, 0.11)
		var c_mid := Color(0.08, 0.11, 0.18)
		var c_bot := Color(0.11, 0.09, 0.15)
		for i in range(bands):
			var u := float(i) / float(bands)
			var col := c_top.lerp(c_mid, u * 1.4) if u < 0.55 else c_mid.lerp(c_bot, (u - 0.55) / 0.45)
			var y0 := u * sz.y
			var h := sz.y / float(bands) + 2.0
			draw_rect(Rect2(0.0, y0, sz.x, h), col)

		# Soft multi-ring radial nebula glows (no hard circle edge)
		var glows := [
			[Vector2(sz.x * 0.16, sz.y * 0.20), sz.x * 0.34, Color(0.95, 0.66, 0.24), 0.085],
			[Vector2(sz.x * 0.85, sz.y * 0.26), sz.x * 0.36, Color(0.24, 0.68, 0.94), 0.095],
			[Vector2(sz.x * 0.50, sz.y * 0.90), sz.x * 0.42, Color(0.86, 0.32, 0.44), 0.075],
		]
		for g in glows:
			var center: Vector2 = g[0]
			var max_r: float = float(g[1])
			var gc: Color = g[2]
			var max_a: float = float(g[3])
			var rings := 14
			for k in range(rings, 0, -1):
				var frac := float(k) / float(rings)
				var a := max_a * (1.0 - frac) * (1.0 - frac) * 0.42
				draw_circle(center, max_r * frac, Color(gc.r, gc.g, gc.b, a))

		# Twinkling stars
		for st in stars:
			var px: float = float(st["x"]) * sz.x
			var py: float = float(st["y"]) * sz.y
			var r: float = float(st["r"])
			var ph: float = float(st["p"])
			var sp: float = float(st["s"])
			var alpha: float = 0.22 + 0.58 * (0.5 + 0.5 * sin(t * sp + ph))
			var col: Color = st["c"]
			draw_circle(Vector2(px, py), r, Color(col.r, col.g, col.b, alpha))


var _bg: StarfieldBg


func _ready() -> void:
	_sfx_on = WorldHub.saved_sfx_on
	_bgm_on = WorldHub.saved_bgm_on

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261225
	var tints := [
		Color(1.0, 0.95, 0.82),
		Color(0.76, 0.90, 1.0),
		Color(1.0, 0.84, 0.66),
	]
	for _i in range(72):
		_stars.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(0.9, 2.3),
			"p": rng.randf_range(0.0, TAU),
			"s": rng.randf_range(0.7, 2.2),
			"c": tints[rng.randi() % tints.size()],
		})

	_bg = StarfieldBg.new()
	_bg.stars = _stars
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_build_ui()


func _process(delta: float) -> void:
	_time += delta
	if _bg != null:
		_bg.t = _time
		_bg.queue_redraw()


func _make_style(bg: Color, border: Color, bw := 1, rad := 16, pad_x := 14, pad_y := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _load_card(fname: String) -> Texture2D:
	var path := CARD_DIR + fname
	if not ResourceLoader.exists(path):
		return null
	var res := ResourceLoader.load(path)
	if res is Texture2D:
		return res as Texture2D
	return null


func _count_unlocked_seals() -> Vector2i:
	var got := 0
	if WorldHub.has_mirage_traveler_seal(): got += 1
	if WorldHub.has_mirage_oasis_seal(): got += 1
	if WorldHub.castle_hunter_wins > 0: got += 1
	if WorldHub.castle_hider_wins > 0: got += 1
	if WorldHub.has_abyss_navigator_seal(): got += 1
	if WorldHub.has_abyss_naturalist_seal(): got += 1
	if WorldHub.get_snack_best_stars() >= 3: got += 1
	if WorldHub.get_coast_best_trophy() > 0: got += 1
	if WorldHub.has_alpine_rider_seal(): got += 1
	if WorldHub.has_alpine_king_seal(): got += 1
	return Vector2i(got, 10)


func _status_text_for(sid: String) -> String:
	match sid:
		"mirage":
			if WorldHub.has_mirage_oasis_seal(): return "绿洲已复苏"
			if WorldHub.mirage_solved_count > 0: return "已解 %d/5 神殿" % WorldHub.mirage_solved_count
		"castle":
			if WorldHub.castle_hunter_wins > 0 and WorldHub.castle_hider_wins > 0: return "双模通关"
			if WorldHub.castle_hunter_wins > 0: return "猎手已胜"
			if WorldHub.castle_hider_wins > 0: return "潜夜已存活"
		"abyss":
			var c := WorldHub.get_abyss_codex_count()
			if c > 0: return "图鉴 %d/10 · 遗物 %d/5" % [c, WorldHub.get_abyss_relic_count()]
		"snackstreet":
			var st := WorldHub.get_snack_best_stars()
			if st > 0: return "%d星摊主 · ¥%d" % [st, WorldHub.get_snack_best_revenue()]
		"coast":
			var cup := WorldHub.get_coast_best_trophy()
			if cup >= 3: return "金杯得主"
			if cup == 2: return "银杯得主"
			if cup == 1: return "铜杯得主"
		"alpine":
			if WorldHub.has_alpine_king_seal(): return "粉雪全能王"
			if WorldHub.has_alpine_rider_seal(): return "御雪已通关"
	return "点击出发"


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 18)
	margin.add_child(root_v)

	# --- Header ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root_v.add_child(header)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 4)
	header.add_child(title_v)

	var eyebrow := Label.new()
	eyebrow.text = "OUT OF ORDER RENEGADES  //  SVL"
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", Color(0.96, 0.78, 0.40, 0.88))
	title_v.add_child(eyebrow)

	var title := Label.new()
	title.text = "秩序外叛逃 · 六境漫游"
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.99, 0.96, 0.90))
	title_v.add_child(title)

	var sub := Label.new()
	sub.text = "六座独立 3D 微世界 · 六种完全不同的核心玩法 · 点击明信片或按 1–6 直接进入"
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.76, 0.83, 0.92, 0.92))
	title_v.add_child(sub)

	var right_h := HBoxContainer.new()
	right_h.alignment = BoxContainer.ALIGNMENT_END
	right_h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_h.add_theme_constant_override("separation", 10)
	header.add_child(right_h)

	var seals := _count_unlocked_seals()
	var seal_pill := PanelContainer.new()
	seal_pill.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.16, 0.22, 0.85), Color(0.96, 0.78, 0.40, 0.55), 1, 999, 14, 7))
	var seal_lbl := Label.new()
	seal_lbl.text = "邮戳成就  %d / %d" % [seals.x, seals.y]
	seal_lbl.add_theme_font_size_override("font_size", 13)
	seal_lbl.add_theme_color_override("font_color", Color(0.99, 0.88, 0.56))
	seal_pill.add_child(seal_lbl)
	right_h.add_child(seal_pill)

	_sfx_btn = Button.new()
	_sfx_btn.focus_mode = Control.FOCUS_NONE
	_sfx_btn.custom_minimum_size = Vector2(96, 36)
	_sfx_btn.pressed.connect(func() -> void:
		_sfx_on = not _sfx_on
		WorldHub.saved_sfx_on = _sfx_on
		_refresh_audio_btns()
	)
	right_h.add_child(_sfx_btn)

	_bgm_btn = Button.new()
	_bgm_btn.focus_mode = Control.FOCUS_NONE
	_bgm_btn.custom_minimum_size = Vector2(96, 36)
	_bgm_btn.pressed.connect(func() -> void:
		_bgm_on = not _bgm_on
		WorldHub.saved_bgm_on = _bgm_on
		_refresh_audio_btns()
	)
	right_h.add_child(_bgm_btn)
	_refresh_audio_btns()

	# --- 3x2 Postcard Grid ---
	var grid_wrap := CenterContainer.new()
	grid_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(grid_wrap)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 18)
	grid_wrap.add_child(grid)

	for i in range(WorldHub.SCENES.size()):
		var s: Dictionary = WorldHub.SCENES[i]
		grid.add_child(_build_card(i, s))

	# --- Footer ---
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	root_v.add_child(footer)

	var hint := Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.text = "操作提示：WASD 移动 · 鼠标右键拖拽旋转视角 · Tab 切换主角 · 靠近场景内传送亭按 E 随时换图 · M 音效 · B 音乐"
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.68, 0.76, 0.86, 0.86))
	footer.add_child(hint)

	if ResourceLoader.exists(LEGACY_MAIN_SCENE):
		var legacy_btn := Button.new()
		legacy_btn.focus_mode = Control.FOCUS_NONE
		legacy_btn.text = "旧版战斗模式"
		legacy_btn.add_theme_font_size_override("font_size", 12)
		legacy_btn.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
		legacy_btn.add_theme_stylebox_override("normal", _make_style(Color(0.11, 0.14, 0.19, 0.65), Color(0.45, 0.54, 0.68, 0.35), 1, 10, 12, 6))
		legacy_btn.add_theme_stylebox_override("hover", _make_style(Color(0.18, 0.22, 0.30, 0.90), Color(0.86, 0.90, 0.98, 0.65), 1, 10, 12, 6))
		legacy_btn.pressed.connect(func() -> void:
			if not _launching:
				_launching = true
				get_tree().change_scene_to_file(LEGACY_MAIN_SCENE)
		)
		footer.add_child(legacy_btn)


func _refresh_audio_btns() -> void:
	for pair in [[_sfx_btn, _sfx_on, "音效: 开", "音效: 关"], [_bgm_btn, _bgm_on, "音乐: 开", "音乐: 关"]]:
		var btn: Button = pair[0]
		var on: bool = pair[1]
		btn.text = pair[2] if on else pair[3]
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", Color(0.99, 0.95, 0.86) if on else Color(0.65, 0.70, 0.78))
		btn.add_theme_stylebox_override("normal", _make_style(
			Color(0.16, 0.20, 0.26, 0.88) if on else Color(0.10, 0.12, 0.16, 0.72),
			Color(0.95, 0.78, 0.42, 0.60) if on else Color(0.40, 0.46, 0.54, 0.40),
			1, 10, 10, 6
		))
		btn.add_theme_stylebox_override("hover", _make_style(Color(0.22, 0.27, 0.35, 0.96), Color(0.99, 0.85, 0.48, 0.90), 1, 10, 10, 6))


func _build_card(idx: int, s: Dictionary) -> Button:
	var sid := String(s["id"])
	var accent: Color = s["accent"]

	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(396, 268)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pivot_offset = Vector2(198, 134)

	var normal_sb := _make_style(Color(0.09, 0.12, 0.17, 0.90), Color(accent.r, accent.g, accent.b, 0.48), 2, 18, 12, 12)
	var hover_sb := _make_style(Color(0.13, 0.17, 0.24, 0.98), Color(accent.r, accent.g, accent.b, 0.98).lightened(0.18), 2, 18, 12, 12)
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)

	btn.mouse_entered.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2(1.022, 1.022), 0.14).set_trans(Tween.TRANS_SINE)
	)
	btn.mouse_exited.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)
	)
	btn.pressed.connect(func() -> void: _launch_world(sid))

	var cv := VBoxContainer.new()
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_theme_constant_override("separation", 10)
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	cv.offset_left = 12
	cv.offset_right = -12
	cv.offset_top = 12
	cv.offset_bottom = -14
	btn.add_child(cv)

	var img_box := PanelContainer.new()
	img_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img_box.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	img_box.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.11, 1.0), Color(0, 0, 0, 0), 0, 12, 0, 0))
	img_box.custom_minimum_size = Vector2(372, 162)
	cv.add_child(img_box)

	var tex_r := TextureRect.new()
	tex_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_r.texture = _load_card(String(s["card"]))
	tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	img_box.add_child(tex_r)

	# Genre pill (top-left of card art)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.12, 0.78), Color(accent.r, accent.g, accent.b, 0.72), 1, 999, 10, 4))
	badge.position = Vector2(10, 10)
	var b_lbl := Label.new()
	b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_lbl.text = "%d · %s" % [idx + 1, String(GENRE_BADGES.get(sid, "3D 探索"))]
	b_lbl.add_theme_font_size_override("font_size", 11)
	b_lbl.add_theme_color_override("font_color", accent.lightened(0.40))
	badge.add_child(b_lbl)
	tex_r.add_child(badge)

	# Title & tagline row
	var t_row := HBoxContainer.new()
	t_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(t_row)

	var t_lbl := Label.new()
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.text = String(s["title"])
	t_lbl.add_theme_font_size_override("font_size", 18)
	t_lbl.add_theme_color_override("font_color", Color(0.99, 0.96, 0.90))
	t_row.add_child(t_lbl)

	var st_lbl := Label.new()
	st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_lbl.text = _status_text_for(sid)
	st_lbl.add_theme_font_size_override("font_size", 12)
	st_lbl.add_theme_color_override("font_color", accent.lightened(0.28))
	t_row.add_child(st_lbl)

	var d_lbl := Label.new()
	d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_lbl.text = String(s["tagline"])
	d_lbl.add_theme_font_size_override("font_size", 13)
	d_lbl.add_theme_color_override("font_color", Color(0.74, 0.81, 0.90))
	cv.add_child(d_lbl)

	return btn


func _launch_world(sid: String) -> void:
	if _launching:
		return
	_launching = true
	WorldHub.save_traveler_state(WorldHub.saved_char_id, _sfx_on, _bgm_on)
	WorldHub.travel_to(sid)


func _unhandled_input(event: InputEvent) -> void:
	if _launching or WorldHub.is_menu_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		var idx := -1
		match kc:
			KEY_1: idx = 0
			KEY_2: idx = 1
			KEY_3: idx = 2
			KEY_4: idx = 3
			KEY_5: idx = 4
			KEY_6: idx = 5
		if idx >= 0 and idx < WorldHub.SCENES.size():
			_launch_world(String(WorldHub.SCENES[idx]["id"]))
		elif kc == KEY_M:
			_sfx_on = not _sfx_on
			WorldHub.saved_sfx_on = _sfx_on
			_refresh_audio_btns()
		elif kc == KEY_B:
			_bgm_on = not _bgm_on
			WorldHub.saved_bgm_on = _bgm_on
			_refresh_audio_btns()
