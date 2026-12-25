extends Node3D

var arena: ArenaController
var player: PlayerRig
var cam: Camera3D
var bgm_player: AudioStreamPlayer
var nav_guide: WorldNavGuide

var enemies_root: Node3D
var vfx_root: Node3D
var projectiles: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var vfx_nodes: Array[Dictionary] = []

# Orbit / First-Person camera state
var cam_mode := "THIRD" # THIRD | FIRST
var cam_yaw := 0.0
var cam_pitch := 0.62
var fp_pitch := -0.04
var cam_dist := 18.5
var cam_focus := Vector3(0.0, 0.0, 4.0)
var dragging := false
var shake := 0.0

# Combat & Run State
var mode := "TITLE" # TITLE | PLAYING | LEVEL_UP | DIALOGUE | ENDED
var stage := 3
var hp := 120.0
var max_hp := 120.0
var xp := 0.0
var xp_next := 55.0
var level := 1
var ult := 45.0
var kills := 0
var wave := 1
var elapsed := 0.0
var boss_spawned := false
var spawn_timer := 0.0
var attack_timer := 0.0
var active_skill_cd := 0.0
var luna_combo_step := 0
var bullet_time_left := 0.0

# Roguelike modifiers
var damage_mult := 1.0
var fire_rate_mult := 1.0
var speed_mult := 1.0
var crit_chance := 0.12
var ult_mult := 1.0
var extra_butterflies := 0

# Style meter
var style_pts := 0.0
var style_hits := 0
var style_decay := 0.0

# UI references
var ui_theme: Theme
var hud_layer: CanvasLayer
var title_panel: PanelContainer
var battle_hud: Control
var upgrade_panel: PanelContainer
var end_panel: PanelContainer
var lbl_hp: Label
var bar_hp: ProgressBar
var lbl_lv: Label
var bar_xp: ProgressBar
var lbl_ult: Label
var bar_ult: ProgressBar
var lbl_stats: Label
var lbl_wave: Label
var lbl_style: Label
var lbl_boss: Label
var bar_boss: ProgressBar
var boss_box: Control
var lbl_toast: Label
var toast_timer := 0.0
var trio_dock: Control
var slot_buttons := {}
var upgrade_btns: Array[Button] = []
var pending_upgrades: Array[Dictionary] = []
var lbl_end_title: Label
var lbl_end_desc: Label
var bgm_enabled := false

# Open-world UI & story state
var btn_cam_mode: Button
var btn_time: Button
var btn_weather: Button
var btn_stage_sw: Button
var crosshair_lbl: Label
var quest_panel: PanelContainer
var lbl_quest_title: Label
var lbl_quest_body: Label
var lbl_quest_nav: Label
var compass_panel: PanelContainer
var lbl_compass: Label
var minimap: WorldMinimap
var interact_btn: Button
var dialogue_panel: PanelContainer
var lbl_dlg_speaker: Label
var lbl_dlg_text: Label
var dlg_next_btn: Button

var nearby_npc: StageNPC = null
var active_npc: StageNPC = null
var dlg_lines: Array[String] = []
var dlg_idx := 0
var dlg_on_finish: Callable = Callable()

var current_district := "圣托马斯 · 霓虹街区"
var active_quest_npc := ""
var active_quest: Dictionary = {}
var quest_progress := 0
var completed_quests: Dictionary = {}
var visited_pois: Dictionary = {}
var world_boss_defeated := false


func _ready() -> void:
	_setup_input_map()
	_build_theme()

	arena = ArenaController.new()
	add_child(arena)

	nav_guide = WorldNavGuide.new()
	nav_guide.name = "WorldNavGuide"
	add_child(nav_guide)

	enemies_root = Node3D.new()
	enemies_root.name = "Enemies"
	add_child(enemies_root)

	vfx_root = Node3D.new()
	vfx_root.name = "VFX"
	add_child(vfx_root)

	player = PlayerRig.new()
	player.switched.connect(_on_player_switched)
	add_child(player)

	cam = Camera3D.new()
	cam.fov = 52.0
	cam.near = 0.12
	cam.far = 360.0
	add_child(cam)

	bgm_player = AudioStreamPlayer.new()
	var stream := ResourceLoader.load("res://assets/audio/bgm_svl.mp3")
	if stream != null:
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		bgm_player.stream = stream
	bgm_player.volume_db = -8.0
	add_child(bgm_player)

	_build_hud()
	_show_title()
	var args := OS.get_cmdline_user_args()
	if "--svl-autostart" in args or "--svl-world" in args:
		var start_st := 3 if "--svl-world" in args else (2 if "--svl-stage2" in args else 1)
		start_run(start_st)
		for a in args:
			if a.begins_with("--svl-time="):
				arena.set_time_of_day(float(a.trim_prefix("--svl-time=")))
				arena.cycle_paused = true
			elif a.begins_with("--svl-weather="):
				arena.set_weather(a.trim_prefix("--svl-weather="))
		if "--svl-fp" in args:
			_set_cam_mode("FIRST")
		if "--svl-punchtest" in args:
			var dummy := _spawn_enemy("sentinel", player.position + Vector3(0.0, 0.0, -2.4))
			dummy.max_hp = 9999.0
			dummy.hp = 9999.0
			dummy.stun_timer = 30.0
			luna_combo_step = 1
			for a_p in args:
				if a_p.begins_with("--svl-punch-step="):
					luna_combo_step = int(a_p.trim_prefix("--svl-punch-step="))
			player.trigger_attack_pose(luna_combo_step, dummy.position)
			if "--svl-punch-freeze" in args:
				player.debug_freeze_attack_p = 0.50
				attack_timer = 99.0
			cam_yaw = -1.05 if luna_combo_step >= 1 else 1.05
			cam_pitch = 0.14
			cam_dist = 4.2
		if "--svl-navtest" in args:
			# Auto-accept Matilda's quest so road chevrons, beacon, and minimap route all display
			for n in arena.get_npcs():
				if n.npc_id == "mattilda":
					_accept_quest("mattilda", SVLData.NPCS["mattilda"]["quest"])
					break
			cam_yaw = 0.0
			cam_pitch = 0.30
			cam_dist = 7.5
		if "--svl-talk" in args:
			for n in arena.get_npcs():
				if n.npc_id == "mattilda":
					player.position = n.global_position + Vector3(3.0, 0.0, 2.0)
					_open_npc_dialogue(n)
					break
		for a in args:
			if a.begins_with("--svl-npc="):
				var nid := a.trim_prefix("--svl-npc=")
				for n in arena.get_npcs():
					if n.npc_id == nid:
						var side_off := Vector3(-2.8, 0.0, 2.2) if nid == "eddie" else Vector3(2.4, 0.0, 2.8)
						player.position = arena.clamp_to_arena(n.global_position + side_off, 1.0)
						cam_focus = n.global_position
						cam_yaw = -0.85 if nid == "eddie" else 0.45
						cam_pitch = 0.22
						cam_dist = 5.4
						_open_npc_dialogue(n)
						break


func _setup_input_map() -> void:
	var mappings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"dash": [KEY_SPACE],
		"skill_e": [KEY_E],
		"ult_q": [KEY_Q],
		"cam_reset": [KEY_R],
		"toggle_cam": [KEY_V],
		"interact": [KEY_F],
		"cycle_time": [KEY_T],
		"cycle_weather": [KEY_G],
		"char_1": [KEY_1],
		"char_2": [KEY_2],
		"char_3": [KEY_3],
	}
	for action in mappings.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in mappings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)


func _build_theme() -> void:
	ui_theme = Theme.new()
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Segoe UI"])
	sys_font.allow_system_fallback = true
	ui_theme.default_font = sys_font
	ui_theme.default_font_size = 15


func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = ui_theme
	hud_layer.add_child(root)

	# --- Title Screen ---
	title_panel = _make_card_panel(Vector2(720, 470))
	root.add_child(title_panel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 12)
	title_panel.add_child(tv)

	var k_lbl := Label.new()
	k_lbl.text = "GODOT 4 EDITION // OUT OF ORDER RENEGADES"
	k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k_lbl.modulate = Color("#a8ec45")
	tv.add_child(k_lbl)

	var h_lbl := Label.new()
	h_lbl.text = "S·V·L 秩序外叛逃"
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.add_theme_font_size_override("font_size", 36)
	tv.add_child(h_lbl)

	var q_lbl := Label.new()
	q_lbl.text = "“我们的叛逃，不是打破世界，而是在世界的裂缝里，种出带刺的花。”\n操作：WASD 移动 · 鼠标拖拽转视角 · V 切换第一/三人称 · F 与 NPC 对话 · T/G 切换昼夜天气 · Space 闪避 · 1/2/3 切人 · E 主动技 · Q 大招"
	q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(q_lbl)

	var b_world := Button.new()
	b_world.text = "🌆 进入开放世界 · 圣托马斯霓虹街区（自由探索 · NPC剧情 · 昼夜天气）"
	b_world.custom_minimum_size = Vector2(560, 54)
	b_world.pressed.connect(func() -> void: start_run(3))
	tv.add_child(b_world)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	tv.add_child(btn_row)

	var b_s1 := Button.new()
	b_s1.text = "竞技场 L1 · 暴雨霓虹天台"
	b_s1.custom_minimum_size = Vector2(260, 44)
	b_s1.pressed.connect(func() -> void: start_run(1))
	btn_row.add_child(b_s1)

	var b_s2 := Button.new()
	b_s2.text = "竞技场 L2 · 巨型黑胶舞台"
	b_s2.custom_minimum_size = Vector2(260, 44)
	b_s2.pressed.connect(func() -> void: start_run(2))
	btn_row.add_child(b_s2)

	# --- Battle HUD ---
	battle_hud = Control.new()
	battle_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	battle_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_hud.visible = false
	root.add_child(battle_hud)

	# Top-Left Status Panel (~3x original area)
	var top_box := PanelContainer.new()
	top_box.position = Vector2(16, 14)
	top_box.custom_minimum_size = Vector2(512, 224)
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.04, 0.06, 0.12, 0.86)
	tsb.border_color = Color(0.0, 0.9, 0.66, 0.50)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(12)
	tsb.set_content_margin_all(14)
	top_box.add_theme_stylebox_override("panel", tsb)
	battle_hud.add_child(top_box)
	var tb_v := VBoxContainer.new()
	tb_v.add_theme_constant_override("separation", 8)
	top_box.add_child(tb_v)

	lbl_wave = Label.new()
	lbl_wave.add_theme_font_size_override("font_size", 21)
	lbl_wave.clip_text = true
	tb_v.add_child(lbl_wave)

	var hp_pair := _make_bar_row("HP", Color("#ef4444"))
	tb_v.add_child(hp_pair["row"])
	bar_hp = hp_pair["bar"]
	lbl_hp = hp_pair["lbl"]

	var xp_pair := _make_bar_row("等级", Color("#22c55e"))
	tb_v.add_child(xp_pair["row"])
	bar_xp = xp_pair["bar"]
	lbl_lv = xp_pair["lbl"]

	var ult_pair := _make_bar_row("Q共振", Color("#3b82f6"))
	tb_v.add_child(ult_pair["row"])
	bar_ult = ult_pair["bar"]
	lbl_ult = ult_pair["lbl"]

	lbl_stats = Label.new()
	lbl_stats.modulate = Color("#a8ec45")
	lbl_stats.add_theme_font_size_override("font_size", 19)
	tb_v.add_child(lbl_stats)

	# Top-Center Navigation Compass Banner (centered in the clear 524px gap between top-left and top-right panels!)
	compass_panel = PanelContainer.new()
	compass_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	compass_panel.position = Vector2(-230, 14)
	compass_panel.custom_minimum_size = Vector2(460, 56)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.05, 0.07, 0.14, 0.88)
	csb.border_color = Color(1.0, 0.85, 0.18, 0.80)
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(24)
	csb.set_content_margin_all(10)
	compass_panel.add_theme_stylebox_override("panel", csb)
	compass_panel.visible = false
	battle_hud.add_child(compass_panel)
	lbl_compass = Label.new()
	lbl_compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_compass.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_compass.modulate = Color("#fde047")
	lbl_compass.add_theme_font_size_override("font_size", 24)
	compass_panel.add_child(lbl_compass)

	# Top-Right Controls Grid (~3x original area, 2 neat rows so center stays clear)
	var tr_h := GridContainer.new()
	tr_h.columns = 3
	tr_h.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_h.position = Vector2(-548, 14)
	tr_h.custom_minimum_size = Vector2(532, 118)
	tr_h.add_theme_constant_override("h_separation", 8)
	tr_h.add_theme_constant_override("v_separation", 8)
	battle_hud.add_child(tr_h)

	btn_cam_mode = Button.new()
	btn_cam_mode.text = "👁 第三人称[V]"
	btn_cam_mode.custom_minimum_size = Vector2(172, 54)
	btn_cam_mode.add_theme_font_size_override("font_size", 21)
	btn_cam_mode.pressed.connect(func() -> void: _toggle_cam_mode())
	tr_h.add_child(btn_cam_mode)

	btn_time = Button.new()
	btn_time.text = "☀ 昼夜 [T]"
	btn_time.custom_minimum_size = Vector2(172, 54)
	btn_time.add_theme_font_size_override("font_size", 21)
	btn_time.pressed.connect(func() -> void:
		if arena.has_day_night():
			var label := arena.cycle_time_preset()
			_show_toast("🕒 时间已切换：%s" % label, 1.8)
	)
	tr_h.add_child(btn_time)

	btn_weather = Button.new()
	btn_weather.text = "🌧 天气 [G]"
	btn_weather.custom_minimum_size = Vector2(172, 54)
	btn_weather.add_theme_font_size_override("font_size", 21)
	btn_weather.pressed.connect(func() -> void:
		if arena.has_day_night():
			var label := arena.cycle_weather()
			_show_toast("🌦 天气已切换：%s" % label, 1.8)
	)
	tr_h.add_child(btn_weather)

	var b_bgm := Button.new()
	b_bgm.text = "♪ BGM: 关"
	b_bgm.custom_minimum_size = Vector2(172, 54)
	b_bgm.add_theme_font_size_override("font_size", 21)
	b_bgm.pressed.connect(func() -> void:
		bgm_enabled = not bgm_enabled
		b_bgm.text = "♪ BGM: 开" if bgm_enabled else "♪ BGM: 关"
		if bgm_enabled:
			if not bgm_player.playing:
				bgm_player.play()
		else:
			bgm_player.stop()
	)
	tr_h.add_child(b_bgm)

	btn_stage_sw = Button.new()
	btn_stage_sw.text = "切换地图"
	btn_stage_sw.custom_minimum_size = Vector2(172, 54)
	btn_stage_sw.add_theme_font_size_override("font_size", 21)
	btn_stage_sw.pressed.connect(func() -> void:
		var next_st := 1 if stage == 3 else (2 if stage == 1 else 3)
		start_run(next_st)
	)
	tr_h.add_child(btn_stage_sw)

	# Open-world Quest Tracker panel (~3x original area, below top_box)
	quest_panel = PanelContainer.new()
	quest_panel.position = Vector2(16, 250)
	quest_panel.custom_minimum_size = Vector2(512, 186)
	var qsb := StyleBoxFlat.new()
	qsb.bg_color = Color(0.04, 0.06, 0.12, 0.85)
	qsb.border_color = Color(0.98, 0.8, 0.08, 0.65)
	qsb.set_border_width_all(2)
	qsb.set_corner_radius_all(12)
	qsb.set_content_margin_all(16)
	quest_panel.add_theme_stylebox_override("panel", qsb)
	quest_panel.visible = false
	battle_hud.add_child(quest_panel)
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 8)
	quest_panel.add_child(qv)
	lbl_quest_title = Label.new()
	lbl_quest_title.modulate = Color("#facc15")
	lbl_quest_title.add_theme_font_size_override("font_size", 26)
	lbl_quest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qv.add_child(lbl_quest_title)
	lbl_quest_body = Label.new()
	lbl_quest_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_quest_body.add_theme_font_size_override("font_size", 22)
	qv.add_child(lbl_quest_body)
	lbl_quest_nav = Label.new()
	lbl_quest_nav.modulate = Color("#38bdf8")
	lbl_quest_nav.add_theme_font_size_override("font_size", 22)
	lbl_quest_nav.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qv.add_child(lbl_quest_nav)

	# Open-world Minimap (308x308 = 2.99x original 178x178 area!)
	minimap = WorldMinimap.new()
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-324, 196)
	minimap.custom_minimum_size = Vector2(308, 308)
	minimap.size = Vector2(308, 308)
	minimap.visible = false
	battle_hud.add_child(minimap)

	# First-Person subtle center crosshair
	crosshair_lbl = Label.new()
	crosshair_lbl.text = "+"
	crosshair_lbl.set_anchors_preset(Control.PRESET_CENTER)
	crosshair_lbl.position = Vector2(-10, -14)
	crosshair_lbl.custom_minimum_size = Vector2(20, 28)
	crosshair_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair_lbl.modulate = Color(0.0, 0.95, 0.72, 0.85)
	crosshair_lbl.add_theme_font_size_override("font_size", 22)
	crosshair_lbl.visible = false
	battle_hud.add_child(crosshair_lbl)

	# NPC Interact Prompt (bottom-center above Trio Dock)
	interact_btn = Button.new()
	interact_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interact_btn.position = Vector2(-240, -176)
	interact_btn.custom_minimum_size = Vector2(480, 54)
	interact_btn.add_theme_font_size_override("font_size", 24)
	interact_btn.visible = false
	interact_btn.pressed.connect(func() -> void:
		if nearby_npc != null and mode == "PLAYING":
			_open_npc_dialogue(nearby_npc)
	)
	battle_hud.add_child(interact_btn)

	# --- Story Dialogue Panel (~1/9 screen subtitle presence) ---
	dialogue_panel = PanelContainer.new()
	dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.position = Vector2(-560, -274)
	dialogue_panel.custom_minimum_size = Vector2(1120, 246)
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.04, 0.05, 0.11, 0.94)
	dsb.border_color = Color(0.0, 0.9, 0.66, 0.85)
	dsb.set_border_width_all(2)
	dsb.set_corner_radius_all(16)
	dsb.set_content_margin_all(24)
	dialogue_panel.add_theme_stylebox_override("panel", dsb)
	dialogue_panel.visible = false
	root.add_child(dialogue_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	dialogue_panel.add_child(dv)
	lbl_dlg_speaker = Label.new()
	lbl_dlg_speaker.add_theme_font_size_override("font_size", 32)
	dv.add_child(lbl_dlg_speaker)
	lbl_dlg_text = Label.new()
	lbl_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_dlg_text.custom_minimum_size = Vector2(1060, 120)
	lbl_dlg_text.add_theme_font_size_override("font_size", 42)
	lbl_dlg_text.add_theme_constant_override("line_spacing", 8)
	dv.add_child(lbl_dlg_text)
	var dlg_foot := HBoxContainer.new()
	dlg_foot.alignment = BoxContainer.ALIGNMENT_END
	dv.add_child(dlg_foot)
	dlg_next_btn = Button.new()
	dlg_next_btn.text = "继续 [空格 / F / 点击]"
	dlg_next_btn.add_theme_font_size_override("font_size", 22)
	dlg_next_btn.custom_minimum_size = Vector2(280, 46)
	dlg_next_btn.pressed.connect(func() -> void: _advance_dialogue())
	dlg_foot.add_child(dlg_next_btn)

	# Style indicator top-right below controls (~3x visual presence)
	lbl_style = Label.new()
	lbl_style.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lbl_style.position = Vector2(-340, 138)
	lbl_style.custom_minimum_size = Vector2(320, 52)
	lbl_style.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_style.add_theme_font_size_override("font_size", 38)
	lbl_style.add_theme_constant_override("outline_size", 7)
	lbl_style.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.92))
	battle_hud.add_child(lbl_style)

	# Boss bar top-center (below compass bar)
	boss_box = VBoxContainer.new()
	boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_box.position = Vector2(-240, 136)
	boss_box.custom_minimum_size = Vector2(480, 56)
	boss_box.visible = false
	battle_hud.add_child(boss_box)

	lbl_boss = Label.new()
	lbl_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_boss.add_theme_font_size_override("font_size", 22)
	lbl_boss.add_theme_constant_override("outline_size", 6)
	lbl_boss.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.92))
	boss_box.add_child(lbl_boss)
	bar_boss = ProgressBar.new()
	bar_boss.show_percentage = false
	bar_boss.custom_minimum_size = Vector2(480, 20)
	boss_box.add_child(bar_boss)

	# Bottom Trio Dock (~3x original button area: 296x92 vs 170x52)
	trio_dock = HBoxContainer.new()
	trio_dock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	trio_dock.position = Vector2(-460, -110)
	trio_dock.custom_minimum_size = Vector2(920, 96)
	(trio_dock as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	trio_dock.add_theme_constant_override("separation", 16)
	battle_hud.add_child(trio_dock)

	for id in SVLData.ORDER:
		var m: Dictionary = SVLData.MEMBERS[id]
		var btn := Button.new()
		btn.text = "[%s] %s · %s" % [m["key"], m["name"], m["role"]]
		btn.custom_minimum_size = Vector2(296, 92)
		btn.add_theme_font_size_override("font_size", 26)
		btn.pressed.connect(func() -> void:
			if mode == "PLAYING":
				player.select_member(id, true)
		)
		trio_dock.add_child(btn)
		slot_buttons[id] = btn

	# Toast Banner (explicitly bounded inside center gap so long Chinese lines wrap cleanly!)
	lbl_toast = Label.new()
	lbl_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_toast.offset_left = -245.0
	lbl_toast.offset_right = 245.0
	lbl_toast.offset_top = 80.0
	lbl_toast.offset_bottom = 148.0
	lbl_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast.add_theme_font_size_override("font_size", 21)
	lbl_toast.add_theme_constant_override("outline_size", 6)
	lbl_toast.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.94))
	lbl_toast.visible = false
	battle_hud.add_child(lbl_toast)

	# --- Level Up Panel ---
	upgrade_panel = _make_card_panel(Vector2(640, 330))
	upgrade_panel.visible = false
	root.add_child(upgrade_panel)
	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 12)
	upgrade_panel.add_child(uv)
	var uh := Label.new()
	uh.text = "信念共振升级 · 选择 1 项强化（按 1 / 2 / 3 或点击）"
	uh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	uh.add_theme_font_size_override("font_size", 22)
	uv.add_child(uh)
	for i in 3:
		var ub := Button.new()
		ub.custom_minimum_size = Vector2(580, 64)
		var idx := i
		ub.pressed.connect(func() -> void: _pick_upgrade(idx))
		uv.add_child(ub)
		upgrade_btns.append(ub)

	# --- End Panel ---
	end_panel = _make_card_panel(Vector2(540, 260))
	end_panel.visible = false
	root.add_child(end_panel)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 14)
	end_panel.add_child(ev)
	lbl_end_title = Label.new()
	lbl_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_end_title.add_theme_font_size_override("font_size", 28)
	ev.add_child(lbl_end_title)
	lbl_end_desc = Label.new()
	lbl_end_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(lbl_end_desc)
	var b_re := Button.new()
	b_re.text = "再来一局"
	b_re.custom_minimum_size = Vector2(200, 46)
	b_re.pressed.connect(func() -> void: start_run(stage))
	ev.add_child(b_re)


func _make_card_panel(sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.position = -sz * 0.5
	p.custom_minimum_size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.11, 0.94)
	sb.border_color = Color(0.0, 0.9, 0.66, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(24)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _make_bar_row(tag: String, col: Color) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = tag
	l.custom_minimum_size = Vector2(76, 28)
	l.add_theme_font_size_override("font_size", 22)
	row.add_child(l)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(236, 22)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = col
	fill_sb.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill_sb)
	row.add_child(bar)
	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(142, 28)
	val_lbl.add_theme_font_size_override("font_size", 21)
	row.add_child(val_lbl)
	return {"row": row, "bar": bar, "lbl": val_lbl}


func _show_title() -> void:
	mode = "TITLE"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	title_panel.visible = true
	battle_hud.visible = false
	upgrade_panel.visible = false
	dialogue_panel.visible = false
	end_panel.visible = false


func start_run(target_stage: int) -> void:
	stage = target_stage if target_stage in [1, 2, 3] else 3
	arena.set_stage(stage)
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	bullet_time_left = 0.0

	for c in enemies_root.get_children():
		c.queue_free()
	for p in projectiles:
		if is_instance_valid(p["node"]):
			p["node"].queue_free()
	projectiles.clear()
	for pk in pickups:
		if is_instance_valid(pk["node"]):
			pk["node"].queue_free()
	pickups.clear()

	var is_world := arena.is_open_world()
	max_hp = 160.0 if is_world else (150.0 if stage == 2 else 120.0)
	hp = max_hp
	xp = 0.0
	xp_next = 85.0 if is_world else 75.0
	level = 2 if is_world else (3 if stage == 2 else 1)
	ult = 50.0 if is_world else (60.0 if stage == 2 else 45.0)
	kills = 0
	wave = 1
	elapsed = 0.0
	boss_spawned = false
	spawn_timer = 1.2
	attack_timer = 0.1
	active_skill_cd = 0.0
	damage_mult = 1.15 if is_world else (1.3 if stage == 2 else 1.0)
	fire_rate_mult = 1.1 if is_world else (1.15 if stage == 2 else 1.0)
	speed_mult = 1.22 if is_world else (1.1 if stage == 2 else 1.0)
	crit_chance = 0.14 if is_world else 0.12
	ult_mult = 1.0
	extra_butterflies = 0
	style_pts = 0.0
	style_hits = 0
	boss_box.visible = false

	# Reset open-world progression
	nearby_npc = null
	active_npc = null
	dlg_lines.clear()
	dialogue_panel.visible = false
	interact_btn.visible = false
	current_district = "老洋房 · 圣托马斯街区" if is_world else SVLData.STAGES[stage]["title"]
	active_quest_npc = ""
	active_quest = {}
	quest_progress = 0
	completed_quests.clear()
	visited_pois.clear()
	world_boss_defeated = false
	for z in arena.get_encounters():
		z.reset_zone()
	_refresh_npc_badges()

	player.reset_run()
	player.position = arena.get_player_start()
	arena.set_follow_target(player.position)
	cam_focus = player.position
	_set_cam_mode("THIRD")
	if is_world:
		cam_yaw = 0.22
		cam_pitch = 0.22
		cam_dist = 6.2
		fp_pitch = -0.02
	else:
		cam_yaw = 0.0
		cam_pitch = 0.62
		cam_dist = 18.5
		fp_pitch = -0.04

	btn_time.visible = arena.has_day_night()
	btn_weather.visible = arena.has_day_night()
	quest_panel.visible = is_world
	compass_panel.visible = is_world
	minimap.visible = is_world
	if nav_guide != null:
		nav_guide.set_nav_active(is_world)
	if trio_dock != null:
		trio_dock.visible = true
	btn_stage_sw.text = "切竞技场 L1" if stage == 3 else ("切黑胶 L2" if stage == 1 else "回大世界")

	mode = "PLAYING"
	title_panel.visible = false
	end_panel.visible = false
	upgrade_panel.visible = false
	battle_hud.visible = true

	if bgm_enabled and bgm_player.stream != null and not bgm_player.playing:
		bgm_player.play()

	if is_world:
		_show_toast("🌆 欢迎来到圣托马斯霓虹街区 · 按 [V] 切换第一/三人称 · 去前方找「玛蒂尔达奶奶」按 [F] 对话", 4.5)
	else:
		for i in (5 if stage == 1 else 6):
			_spawn_enemy("caster" if stage == 2 and i >= 4 else "stalker")
		_show_toast("L%d 启动 · 按 1/2/3 连携切换 · Space 极限闪避触发子弹时间！" % stage, 3.2)
	_sync_hud()


func _unhandled_input(event: InputEvent) -> void:
	if mode == "LEVEL_UP" and event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_1:
			_pick_upgrade(0)
		elif event.physical_keycode == KEY_2:
			_pick_upgrade(1)
		elif event.physical_keycode == KEY_3:
			_pick_upgrade(2)
		return

	if mode == "DIALOGUE":
		if event is InputEventKey and event.pressed and not event.echo:
			var k := (event as InputEventKey).physical_keycode
			if k == KEY_SPACE or k == KEY_ENTER or k == KEY_F or k == KEY_E:
				_advance_dialogue()
			elif k == KEY_ESCAPE:
				_close_dialogue()
		return

	if mode != "PLAYING":
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).physical_keycode == KEY_ESCAPE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			dragging = mb.pressed
			if cam_mode == "FIRST" and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif cam_mode == "FIRST" and mb.button_index == MOUSE_BUTTON_RIGHT and not mb.pressed:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and cam_mode == "THIRD":
			cam_dist = clampf(cam_dist - 1.0, 3.0, 26.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and cam_mode == "THIRD":
			cam_dist = clampf(cam_dist + 1.0, 3.0, 26.0)
	elif event is InputEventMouseMotion and (dragging or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		var mm := event as InputEventMouseMotion
		cam_yaw -= mm.relative.x * 0.0062
		if cam_mode == "FIRST":
			fp_pitch = clampf(fp_pitch - mm.relative.y * 0.0048, -1.08, 1.08)
		else:
			cam_pitch = clampf(cam_pitch + mm.relative.y * 0.0052, 0.14, 1.32)

	if event.is_action_pressed("toggle_cam"):
		_toggle_cam_mode()
	elif event.is_action_pressed("interact") and nearby_npc != null:
		_open_npc_dialogue(nearby_npc)
	elif event.is_action_pressed("cycle_time") and arena.has_day_night():
		var t_lbl := arena.cycle_time_preset()
		_show_toast("🕒 时间已切换：%s" % t_lbl, 1.8)
	elif event.is_action_pressed("cycle_weather") and arena.has_day_night():
		var w_lbl := arena.cycle_weather()
		_show_toast("🌦 天气已切换：%s" % w_lbl, 1.8)
	elif event.is_action_pressed("char_1"):
		player.select_member("luna", true)
	elif event.is_action_pressed("char_2"):
		player.select_member("skyler", true)
	elif event.is_action_pressed("char_3"):
		player.select_member("velvet", true)
	elif event.is_action_pressed("cam_reset"):
		cam_yaw = 0.22 if arena.is_open_world() else 0.0
		cam_pitch = 0.22 if arena.is_open_world() else 0.62
		cam_dist = 6.2 if arena.is_open_world() else 18.5
		fp_pitch = -0.02
		_show_toast("视角已重置", 1.4)
	elif event.is_action_pressed("dash"):
		if player.try_dash(_get_input_dir(), 1.0):
			_spawn_ring_vfx(player.position, SVLData.MEMBERS[player.active_id]["color"], 2.2)
			for e in _get_enemies():
				if e.is_threatening(player.position):
					_trigger_extreme_dodge()
					break
	elif event.is_action_pressed("skill_e"):
		_trigger_active_skill()
	elif event.is_action_pressed("ult_q") and ult >= 100.0:
		_trigger_trio_ult()


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			lbl_toast.visible = false

	_tick_vfx(delta)

	if mode == "DIALOGUE":
		_update_camera(delta)
		_sync_hud()
		return

	if mode != "PLAYING":
		var t := Time.get_ticks_msec() * 0.00025
		var c := arena.get_player_start() if arena.is_open_world() else Vector3.ZERO
		cam.look_at_from_position(c + Vector3(sin(t) * 20.0, 14.5, cos(t) * 20.0), c + Vector3(0.0, 1.5, 0.0), Vector3.UP)
		return

	if bullet_time_left > 0.0:
		var real_dt := delta / maxf(0.1, Engine.time_scale)
		bullet_time_left -= real_dt
		if bullet_time_left <= 0.0:
			Engine.time_scale = 1.0

	elapsed += delta
	var is_world := arena.is_open_world()

	if not is_world:
		var target_wave := 1 if elapsed < 25.0 else (2 if elapsed < 55.0 else (3 if elapsed < 85.0 else (4 if elapsed < 115.0 else 5)))
		if target_wave > wave:
			wave = target_wave
			if wave == 5 and not boss_spawned:
				boss_spawned = true
				_spawn_enemy(SVLData.STAGES[stage]["boss_type"])
				_show_toast("🔥 BOSS 降临：%s" % SVLData.STAGES[stage]["boss_name"], 3.5)
			else:
				_show_toast("L%d · WAVE %d 来袭！" % [stage, wave], 2.0)

	# Sanctuary bonus (Stage 2 & Open-World Central Plaza)
	if arena.is_in_sanctuary(player.position):
		ult = minf(100.0, ult + delta * 6.5 * ult_mult)
		active_skill_cd = maxf(0.0, active_skill_cd - delta * 0.5)

	player.tick_player(delta, Vector3(0.0, 0.0, -1.0) if "--svl-walktest" in OS.get_cmdline_user_args() else _get_input_dir(), speed_mult, arena)
	if cam_mode == "FIRST":
		player.facing_yaw = atan2(-sin(cam_yaw), -cos(cam_yaw))
	arena.set_follow_target(player.position)

	# Check near-threat during dash window
	if player.dash_timer > 0.0 and not player.extreme_dodge_used:
		for e in _get_enemies():
			if e.is_threatening(player.position):
				_trigger_extreme_dodge()
				break

	# Auto attack loop
	active_skill_cd = maxf(0.0, active_skill_cd - delta)
	attack_timer -= delta
	if attack_timer <= 0.0:
		var interval: float = SVLData.MEMBERS[player.active_id]["attack_interval"] / fire_rate_mult
		attack_timer = interval
		_perform_auto_attack()

	# Regional encounters (open world) OR wave spawner (arena)
	if is_world:
		_tick_open_world(delta)
	else:
		spawn_timer -= delta
		if spawn_timer <= 0.0 and enemies_root.get_child_count() < 26:
			spawn_timer = maxf(1.2, 3.0 - wave * 0.35)
			var roll := randf()
			var kind := "sentinel" if (wave >= 3 and roll < 0.18) else ("caster" if (wave >= 2 and roll < 0.45) else "stalker")
			_spawn_enemy(kind)

	# Tick enemies
	var active_boss: EnemyEntity = null
	for e in _get_enemies():
		e.tick_enemy(delta, player.position, arena)
		if e.is_boss and e.hp > 0.0:
			active_boss = e
	if active_boss != null:
		boss_box.visible = true
		lbl_boss.text = "BOSS // %s%s" % [SVLData.STAGES[stage]["boss_name"], " [二阶段狂暴]" if active_boss.phase >= 2 else ""]
		bar_boss.max_value = active_boss.max_hp
		bar_boss.value = active_boss.hp
	else:
		boss_box.visible = false

	_tick_projectiles(delta)
	_tick_pickups(delta)

	# Style decay
	style_decay -= delta
	if style_decay <= 0.0 and style_pts > 0.0:
		style_pts = maxf(0.0, style_pts - delta * 8.0)

	_update_camera(delta)
	_sync_hud()


func _update_camera(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 2.5)
	if cam_mode == "FIRST":
		var moving := player.velocity.length() > 0.5
		var bob := sin(Time.get_ticks_msec() * 0.011) * 0.055 if moving else sin(Time.get_ticks_msec() * 0.0025) * 0.012
		var eye := player.position + Vector3(randf_range(-shake, shake) * 0.3, 1.64 + bob, randf_range(-shake, shake) * 0.3)
		var cp := cos(fp_pitch)
		var fwd := Vector3(-sin(cam_yaw) * cp, sin(fp_pitch), -cos(cam_yaw) * cp)
		cam.look_at_from_position(eye, eye + fwd * 10.0, Vector3.UP)
	else:
		cam_focus = cam_focus.lerp(player.position, clampf(delta * 9.0, 0.0, 1.0))
		var horiz := cos(cam_pitch) * cam_dist
		var cam_pos := Vector3(
			cam_focus.x + sin(cam_yaw) * horiz + randf_range(-shake, shake),
			1.38 + sin(cam_pitch) * cam_dist,
			cam_focus.z + cos(cam_yaw) * horiz + randf_range(-shake, shake)
		)
		cam.look_at_from_position(cam_pos, cam_focus + Vector3(0.0, 1.38, 0.0), Vector3.UP)


func _set_cam_mode(new_mode: String) -> void:
	cam_mode = "FIRST" if new_mode == "FIRST" else "THIRD"
	var is_fp := cam_mode == "FIRST"
	player.set_first_person(is_fp)
	cam.fov = 72.0 if is_fp else 52.0
	if not is_fp:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if crosshair_lbl != null:
		crosshair_lbl.visible = is_fp
	if btn_cam_mode != null:
		btn_cam_mode.text = "👁 第一人称[V]" if is_fp else "👁 第三人称[V]"


func _toggle_cam_mode() -> void:
	_set_cam_mode("FIRST" if cam_mode == "THIRD" else "THIRD")
	_show_toast("👁 已切换至 %s（右键拖拽环顾四周）" % ("第一人称视角" if cam_mode == "FIRST" else "第三人称跟随视角"), 2.0)


func _get_input_dir() -> Vector3:
	var right_in := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var fwd_in := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	if absf(right_in) < 0.01 and absf(fwd_in) < 0.01:
		return Vector3.ZERO
	var sy := sin(cam_yaw)
	var cy := cos(cam_yaw)
	return Vector3(right_in * cy - fwd_in * sy, 0.0, -right_in * sy - fwd_in * cy)


func _perform_auto_attack() -> void:
	var list := _get_enemies()
	if list.is_empty():
		return
	var target := _find_nearest_enemy(player.position)
	if target == null:
		return
	if arena.is_open_world() and player.position.distance_to(target.position) > 18.0:
		return

	var m: Dictionary = SVLData.MEMBERS[player.active_id]
	var base_dmg: float = m["base_damage"] * damage_mult

	if player.active_id == "luna":
		var dist := player.position.distance_to(target.position)
		if dist > 4.6:
			return
		var hit_step := luna_combo_step
		player.trigger_attack_pose(hit_step, target.position)
		luna_combo_step = (luna_combo_step + 1) % 3
		var mult := 1.65 if hit_step == 2 else (1.18 if hit_step == 1 else 1.0)
		_spawn_ring_vfx(target.position, Color("#ed70a7") if hit_step < 2 else Color("#f59e0b"), 3.1 if hit_step == 2 else 2.0)
		if hit_step == 2:
			shake = minf(0.8, shake + 0.16)
		for e in list:
			if e.position.distance_to(player.position) <= 4.4:
				_damage_enemy(e, base_dmg * mult)
				if hit_step == 2:
					e.stun_timer = maxf(e.stun_timer, 0.45)
	elif player.active_id == "skyler":
		player.trigger_attack_pose(0, target.position)
		var dir := (target.position - player.position)
		dir.y = 0.0
		dir = dir.normalized()
		for spread in [-0.24, 0.0, 0.24]:
			var shot_dir := dir.rotated(Vector3.UP, spread)
			_spawn_projectile(player.position + Vector3(0.0, 1.0, 0.0), shot_dir * 18.0, base_dmg * 0.85, Color("#00e6a8"), false, false)
	else:
		player.trigger_attack_pose(0, target.position)
		var count := 2 + extra_butterflies
		for i in count:
			var ang := float(i) * 0.45 - 0.3
			var dir := (target.position - player.position).normalized().rotated(Vector3.UP, ang)
			_spawn_projectile(player.position + Vector3(0.0, 1.2, 0.0), dir * 13.5, base_dmg * 0.8, Color("#3b82f6"), false, true)


func _on_player_switched(new_id: String, with_strike: bool) -> void:
	if not with_strike or mode != "PLAYING":
		return
	var col: Color = SVLData.MEMBERS[new_id]["color"]
	_spawn_ring_vfx(player.position, col, 6.5)
	shake = minf(1.0, shake + 0.35)
	for e in _get_enemies():
		if e.position.distance_to(player.position) <= 7.0:
			_damage_enemy(e, 75.0 * damage_mult)
			if new_id == "luna":
				e.stun_timer = maxf(e.stun_timer, 1.0)
	_show_toast("⚡ 连携登场 · %s · %s" % [SVLData.MEMBERS[new_id]["name"], SVLData.MEMBERS[new_id]["quote"]], 2.2)


func _trigger_active_skill() -> void:
	if active_skill_cd > 0.0:
		return
	var m: Dictionary = SVLData.MEMBERS[player.active_id]
	active_skill_cd = m["skill_cd"]
	_spawn_ring_vfx(player.position, m["color"], 8.5)
	shake = minf(1.0, shake + 0.45)

	if player.active_id == "luna":
		hp = minf(max_hp, hp + 18.0)
		for e in _get_enemies():
			if e.position.distance_to(player.position) <= 8.5:
				_damage_enemy(e, 145.0 * damage_mult)
				e.stun_timer = maxf(e.stun_timer, 1.4)
		_show_toast("💥 [E] LM-07 裂地连打震荡 · 击晕并回复 18 HP", 2.0)
	elif player.active_id == "skyler":
		for e in _get_enemies():
			if e.position.distance_to(player.position) <= 13.0:
				_damage_enemy(e, 115.0 * damage_mult)
				e.frozen_timer = maxf(e.frozen_timer, 2.2)
		_show_toast("📸 [E] SKY 相机快门定格 · 全场强控冻结", 2.0)
	else:
		var t := _find_nearest_enemy(player.position)
		if t != null:
			player.position = arena.clamp_to_arena(t.position - Vector3(0.0, 0.0, 1.2))
		hp = minf(max_hp, hp + 14.0)
		for e in _get_enemies():
			if e.position.distance_to(player.position) <= 9.0:
				_damage_enemy(e, 125.0 * damage_mult)
		_show_toast("⭐ [E] 星星贴纸瞬移落雷 · 血月虹吸回血", 2.0)


func _trigger_trio_ult() -> void:
	ult = 0.0
	shake = 0.85
	player.invuln_timer = maxf(player.invuln_timer, 2.0)
	_spawn_ring_vfx(player.position, Color("#00e6a8"), 15.0)
	_spawn_ring_vfx(player.position + Vector3(0.0, 0.3, 0.0), Color("#ed70a7"), 12.0)
	hp = minf(max_hp, hp + 35.0)
	for e in _get_enemies():
		if e.position.distance_to(player.position) <= 17.5:
			_damage_enemy(e, 260.0 * damage_mult)
			e.stun_timer = maxf(e.stun_timer, 1.2)
	_show_toast("🎸 S·V·L 终极三重共振合奏 · 《绷带与蝴蝶》全屏爆发！", 2.8)


func _trigger_extreme_dodge() -> void:
	player.extreme_dodge_used = true
	player.invuln_timer = maxf(player.invuln_timer, 1.0)
	player.refresh_swap_strikes()
	ult = minf(100.0, ult + 15.0)
	bullet_time_left = 0.52
	Engine.time_scale = 0.25
	_spawn_ring_vfx(player.position, Color("#38bdf8"), 5.5)
	_show_toast("⚡ 极限闪避！子弹时间启动 + 全员连携冷却已刷新！", 2.0)


func _damage_enemy(enemy: EnemyEntity, dmg: float) -> void:
	var is_crit := randf() < crit_chance
	var final_dmg := dmg * (1.7 if is_crit else 1.0)
	style_hits += 1
	style_pts = minf(100.0, style_pts + 6.5)
	style_decay = 2.6
	ult = minf(100.0, ult + 1.4 * ult_mult)
	enemy.take_damage(final_dmg)


func _spawn_enemy(kind: String, custom_pos: Vector3 = Vector3.INF, zone: StageEncounterZone = null, diff_wave: int = -1) -> EnemyEntity:
	var e := EnemyEntity.new()
	if custom_pos != Vector3.INF:
		e.position = arena.clamp_to_arena(custom_pos, 0.9)
	else:
		e.position = arena.pick_enemy_spawn(kind == "boss" or kind == "arbiter", player.position)
	if zone != null:
		e.home_zone = zone
		e.home_pos = zone.global_position
		e.leash_radius = zone.leash_radius
	e.setup(kind, diff_wave if diff_wave > 0 else wave, stage)
	e.died.connect(_on_enemy_died)
	e.hit_player.connect(_on_player_damaged)
	e.fired_orb.connect(func(origin: Vector3, vel: Vector3, d: int, col: Color) -> void:
		_spawn_projectile(origin, vel, float(d), col, true, false)
	)
	e.boss_phase2.connect(func(_bt: String) -> void:
		_show_toast("🩸 警告：BOSS 血量低于 50%，已进入狂暴二阶段！", 3.0)
		shake = 0.65
	)
	enemies_root.add_child(e)
	return e


func _on_enemy_died(e: EnemyEntity) -> void:
	kills += 1
	ult = minf(100.0, ult + (9.0 if e.enemy_type == "sentinel" else 4.2) * ult_mult)
	_spawn_pickup(e.position, randf() < (0.24 if arena.is_open_world() else 0.14))

	if arena.is_open_world():
		if not active_quest.is_empty():
			var qtype: String = str(active_quest.get("type", ""))
			if qtype == "kill":
				quest_progress = mini(int(active_quest.get("count", 1)), quest_progress + 1)
				if quest_progress >= int(active_quest.get("count", 1)):
					_show_toast("✨ 任务目标达成！返回找 NPC 交付任务", 2.8)
					_refresh_npc_badges()
			elif qtype == "boss" and e.is_boss:
				quest_progress = 1
				_show_toast("🏆 夜影领主已击败！回去向「月见拉达姆」汇报！", 3.5)
				_refresh_npc_badges()
		if e.is_boss:
			world_boss_defeated = true
			_show_toast("🎸 废弃 Livehouse 领主净化完成！继续自由探索街区！", 3.5)
	elif e.is_boss:
		_end_run(true)


func _on_player_damaged(dmg: int) -> void:
	if player.invuln_timer > 0.0 or mode != "PLAYING":
		return
	var reduced := int(maxf(1.0, float(dmg) * (0.70 if player.active_id == "luna" else 1.0)))
	hp = maxf(0.0, hp - float(reduced))
	player.invuln_timer = 0.78
	style_pts = maxf(0.0, style_pts - 18.0)
	shake = minf(1.0, shake + 0.32)
	if hp <= 0.0:
		_end_run(false)


func _spawn_projectile(origin: Vector3, vel: Vector3, dmg: float, col: Color, is_enemy: bool, homing: bool) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.24 if not is_enemy else 0.32
	sphere.height = sphere.radius * 2.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = sphere
	mi.material_override = mat
	mi.position = origin
	vfx_root.add_child(mi)
	projectiles.append({
		"node": mi,
		"vel": vel,
		"dmg": dmg,
		"is_enemy": is_enemy,
		"homing": homing,
		"life": 2.4,
	})


func _tick_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p["life"] -= delta
		var node := p["node"] as Node3D
		if not is_instance_valid(node) or p["life"] <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			projectiles.remove_at(i)
			continue

		if p["homing"] and not p["is_enemy"]:
			var target := _find_nearest_enemy(node.position)
			if target != null:
				var want := (target.position + Vector3(0.0, 0.9, 0.0) - node.position).normalized() * 14.0
				p["vel"] = (p["vel"] as Vector3).lerp(want, clampf(delta * 5.5, 0.0, 1.0))

		node.position += (p["vel"] as Vector3) * delta

		if p["is_enemy"]:
			if node.position.distance_to(player.position + Vector3(0.0, 0.9, 0.0)) <= 1.05:
				_on_player_damaged(int(p["dmg"]))
				node.queue_free()
				projectiles.remove_at(i)
		else:
			var hit_done := false
			for e in _get_enemies():
				if node.position.distance_to(e.position + Vector3(0.0, 0.9, 0.0)) <= (1.8 if e.is_boss else 1.15):
					_damage_enemy(e, p["dmg"])
					hit_done = true
					break
			if hit_done:
				node.queue_free()
				projectiles.remove_at(i)


func _spawn_pickup(pos: Vector3, is_heal: bool) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.56
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = (Color("#fb7185") if is_heal else Color("#22d3ee")) * 1.8
	var mi := MeshInstance3D.new()
	mi.mesh = sphere
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.45, pos.z)
	vfx_root.add_child(mi)
	pickups.append({"node": mi, "is_heal": is_heal, "val": 24.0 if is_heal else 20.0})


func _tick_pickups(delta: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var pk: Dictionary = pickups[i]
		var node := pk["node"] as Node3D
		if not is_instance_valid(node):
			pickups.remove_at(i)
			continue
		var d := node.position.distance_to(player.position + Vector3(0.0, 0.45, 0.0))
		if d < 4.5:
			node.position = node.position.lerp(player.position + Vector3(0.0, 0.45, 0.0), clampf(delta * 10.0, 0.0, 1.0))
		if d < 1.0:
			if pk["is_heal"]:
				hp = minf(max_hp, hp + pk["val"])
			else:
				_grant_xp(pk["val"])
			node.queue_free()
			pickups.remove_at(i)


## Seamless non-blocking automatic level-up (replaces interrupting upgrade modal)
func _apply_auto_level_up() -> void:
	var gained := 0
	var got_butterfly := false
	while xp >= xp_next:
		xp -= xp_next
		level += 1
		gained += 1
		xp_next = roundf(xp_next * 1.28 + 18.0)

		# Balanced per-level automatic stat growth
		damage_mult += 0.12
		max_hp += 18.0
		hp = minf(max_hp, hp + 28.0)
		fire_rate_mult = minf(2.40, fire_rate_mult + 0.04)
		speed_mult = minf(1.65, speed_mult + 0.02)
		crit_chance = minf(0.65, crit_chance + 0.025)
		ult_mult = minf(2.20, ult_mult + 0.04)
		ult = minf(100.0, ult + 12.0)

		# Milestone bonus every 3 levels
		if level % 3 == 0 and extra_butterflies < 6:
			extra_butterflies += 1
			max_hp += 20.0
			hp = minf(max_hp, hp + 40.0)
			got_butterfly = true

	if gained > 0:
		_spawn_ring_vfx(player.position, Color("#facc15"), 7.2)
		var b_txt := " · 蝴蝶+1" if got_butterfly else ""
		_show_toast("⬆ LV.%d 自动强化！攻击+%d%% · 生命上限+%d · 攻速+%d%% · 暴击+%.1f%%%s" % [
			level, gained * 12, gained * 18 + (20 if got_butterfly else 0), gained * 4, gained * 2.5, b_txt
		], 3.0)


func _open_upgrade_modal() -> void:
	_apply_auto_level_up()


func _pick_upgrade(idx: int) -> void:
	if idx < 0 or idx >= pending_upgrades.size():
		return
	var up: Dictionary = pending_upgrades[idx]
	match up["id"]:
		"dmg":
			damage_mult *= 1.24
		"rate":
			fire_rate_mult *= 1.18
		"speed":
			speed_mult *= 1.14
		"crit":
			crit_chance = minf(0.85, crit_chance + 0.14)
			ult_mult *= 1.20
		"tomato":
			max_hp += 35.0
			hp = minf(max_hp, hp + 45.0)
		"butterfly":
			extra_butterflies += 2
	upgrade_panel.visible = false
	mode = "PLAYING"
	_show_toast("已激活强化：%s" % up["title"], 2.2)


func _spawn_ring_vfx(pos: Vector3, col: Color, target_scale: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.7
	torus.outer_radius = 1.0
	torus.rings = 28
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r * 1.8, col.g * 1.8, col.b * 1.8, 0.85)
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.15, pos.z)
	mi.scale = Vector3.ONE * 0.25
	vfx_root.add_child(mi)
	vfx_nodes.append({"node": mi, "mat": mat, "life": 0.34, "max": 0.34, "scale": target_scale})


func _tick_vfx(delta: float) -> void:
	for i in range(vfx_nodes.size() - 1, -1, -1):
		var v: Dictionary = vfx_nodes[i]
		v["life"] -= delta
		var mi := v["node"] as MeshInstance3D
		if not is_instance_valid(mi) or v["life"] <= 0.0:
			if is_instance_valid(mi):
				mi.queue_free()
			vfx_nodes.remove_at(i)
			continue
		var prog: float = 1.0 - (float(v["life"]) / float(v["max"]))
		mi.scale = Vector3.ONE * lerpf(0.25, float(v["scale"]), prog)
		(v["mat"] as StandardMaterial3D).albedo_color.a = (1.0 - prog) * 0.85


func _end_run(victory: bool) -> void:
	mode = "ENDED"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.time_scale = 1.0
	battle_hud.visible = false
	upgrade_panel.visible = false
	dialogue_panel.visible = false
	lbl_end_title.text = ("第 %d 层通关！SVL 演出胜利！" % stage) if victory else "防线失守，重新登台！"
	lbl_end_desc.text = "LAYER 0%d · 击破 %d 只夜影 · 达成 LV.%d · 累计连击 %d HIT" % [stage, kills, level, style_hits]
	end_panel.visible = true


# --------------------------------------------------------------- Open-world encounters, POIs & SVL story quests
func _tick_open_world(delta: float) -> void:
	# 1. Check regional encounters
	for z in arena.get_encounters():
		if not is_instance_valid(z):
			continue
		var dist := player.position.distance_to(z.global_position)
		if z.state == "READY" and dist <= z.trigger_radius:
			z.set_visual_state("ACTIVE")
			z.spawned_enemies.clear()
			var pack := z.get_enemy_pack()
			for i in pack.size():
				var ang := (float(i) / maxf(1.0, float(pack.size()))) * TAU
				var rad := 0.0 if pack[i] == "boss" or pack[i] == "arbiter" else randf_range(2.5, 5.8)
				var sp := z.global_position + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
				var en := _spawn_enemy(pack[i], sp, z, z.difficulty_wave)
				z.spawned_enemies.append(en)
			_spawn_ring_vfx(z.global_position, Color("#fb7185") if z.boss_kind != "" else Color("#a855f7"), 8.0)
			_show_toast("⚔ 遭遇区域夜影：%s" % z.zone_name, 2.4)
		elif z.state == "ACTIVE":
			var alive: Array[EnemyEntity] = []
			for en in z.spawned_enemies:
				if is_instance_valid(en) and en.hp > 0.0:
					alive.append(en)
			z.spawned_enemies = alive
			if alive.is_empty():
				z.set_visual_state("CLEARED")
				z.respawn_timer = z.respawn_seconds
				ult = minf(100.0, ult + 18.0)
				_grant_xp(32.0 if z.boss_kind == "" else 160.0)
				_spawn_ring_vfx(z.global_position, Color("#00e6a8"), 9.5)
				_show_toast("✨ 区域净化完成：%s（可以安心继续探索）" % z.zone_name, 2.8)
		elif z.state == "CLEARED" and z.respawn_seconds > 0.0:
			z.respawn_timer -= delta
			if z.respawn_timer <= 0.0 and dist > z.trigger_radius + 10.0:
				z.set_visual_state("READY")

	# 2. Check district POIs
	for poi in arena.get_pois():
		if not is_instance_valid(poi):
			continue
		if poi.contains_point(player.position):
			if current_district != poi.poi_name:
				current_district = poi.poi_name
				_show_toast("📍 抵达地标：%s · %s" % [poi.poi_name, poi.district_tag], 2.2)
			if not visited_pois.has(poi.poi_id):
				visited_pois[poi.poi_id] = true
			if not active_quest.is_empty() and str(active_quest.get("type", "")) == "visit":
				if str(active_quest.get("poi", "")) == poi.poi_id and quest_progress < 1:
					quest_progress = 1
					_show_toast("✨ 探索目标达成：%s！返回找 NPC 汇报！" % poi.poi_name, 3.0)
					_refresh_npc_badges()

	# 3. Nearest interactive NPC
	var best_npc: StageNPC = null
	var best_d := 9999.0
	for n in arena.get_npcs():
		if not is_instance_valid(n):
			continue
		var d := player.position.distance_to(n.global_position)
		if d <= n.interact_radius and d < best_d:
			best_d = d
			best_npc = n
	nearby_npc = best_npc
	if nearby_npc != null:
		interact_btn.visible = true
		interact_btn.text = "💬 按 [F] 与 %s 对话" % nearby_npc.display_name
	else:
		interact_btn.visible = false

	# 4. Update 3D road-aware wayfinding guide (chevrons, sky pillar, foot pointer)
	if nav_guide != null:
		var obj := _get_objective_target()
		var target_pos: Vector3 = obj["pos"]
		var nav_col := Color("#fb7185") if (not active_quest.is_empty() and str(active_quest.get("type", "")) == "boss") else Color("#facc15")
		nav_guide.update_guide(delta, player.position, target_pos, cam_mode == "FIRST", nav_col)


func _grant_xp(amount: float) -> void:
	xp += amount
	if xp >= xp_next:
		_apply_auto_level_up()


func _is_quest_ready_to_turn_in() -> bool:
	if active_quest.is_empty():
		return false
	var qtype: String = str(active_quest.get("type", ""))
	if qtype == "kill":
		return quest_progress >= int(active_quest.get("count", 1))
	return quest_progress >= 1


func _next_available_npc_id() -> String:
	for id in ["mattilda", "eddie", "hughes", "radam"]:
		var data: Dictionary = SVLData.NPCS[id]
		var q: Dictionary = data["quest"]
		var qid: String = str(q["id"])
		if completed_quests.has(qid):
			continue
		var req: String = str(data.get("requires", ""))
		if req == "" or completed_quests.has(req):
			return id
	return ""


func _refresh_npc_badges() -> void:
	if not arena.is_open_world():
		return
	for n in arena.get_npcs():
		if not is_instance_valid(n) or not SVLData.NPCS.has(n.npc_id):
			continue
		var data: Dictionary = SVLData.NPCS[n.npc_id]
		var q: Dictionary = data["quest"]
		var qid: String = str(q["id"])
		var req: String = str(data.get("requires", ""))
		if completed_quests.has(qid):
			n.set_quest_badge("", Color.WHITE)
		elif active_quest_npc == n.npc_id:
			if _is_quest_ready_to_turn_in():
				n.set_quest_badge("?", Color("#22c55e"))
			else:
				n.set_quest_badge("…", Color("#38bdf8"))
		elif active_quest.is_empty() and (req == "" or completed_quests.has(req)):
			n.set_quest_badge("!", Color("#facc15"))
		else:
			n.set_quest_badge("", Color.WHITE)


func _open_npc_dialogue(npc: StageNPC) -> void:
	if not SVLData.NPCS.has(npc.npc_id):
		return
	active_npc = npc
	var face_vec := player.position - npc.global_position
	face_vec.y = 0.0
	if face_vec.length_squared() > 0.01:
		npc.rotation.y = atan2(face_vec.x, face_vec.z)
	var data: Dictionary = SVLData.NPCS[npc.npc_id]
	var q: Dictionary = data["quest"]
	var qid: String = str(q["id"])
	var req: String = str(data.get("requires", ""))
	var lines: Array = []
	dlg_on_finish = Callable()

	if completed_quests.has(qid):
		lines = data["after"]
	elif active_quest_npc == npc.npc_id:
		if _is_quest_ready_to_turn_in():
			lines = data["done"]
			dlg_on_finish = func() -> void: _complete_active_quest(data)
		else:
			lines = data["waiting"]
	elif active_quest.is_empty() and (req == "" or completed_quests.has(req)):
		lines = data["intro"]
		dlg_on_finish = func() -> void: _accept_quest(npc.npc_id, q)
	else:
		lines = ["目前先去处理手头的委托吧，办完再来找我聊聊！"]

	dlg_lines.clear()
	for s in lines:
		dlg_lines.append(str(s))
	dlg_idx = 0
	mode = "DIALOGUE"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	interact_btn.visible = false
	if trio_dock != null:
		trio_dock.visible = false
	var c: Color = data.get("color", Color.WHITE)
	lbl_dlg_speaker.text = "%s  //  %s" % [data["name"], data["title"]]
	lbl_dlg_speaker.modulate = c
	lbl_dlg_text.text = dlg_lines[0] if not dlg_lines.is_empty() else ""
	dialogue_panel.visible = true


func _advance_dialogue() -> void:
	dlg_idx += 1
	if dlg_idx < dlg_lines.size():
		lbl_dlg_text.text = dlg_lines[dlg_idx]
		return
	var cb := dlg_on_finish
	_close_dialogue()
	if cb.is_valid():
		cb.call()


func _close_dialogue() -> void:
	dialogue_panel.visible = false
	dlg_lines.clear()
	dlg_on_finish = Callable()
	active_npc = null
	if trio_dock != null:
		trio_dock.visible = true
	if mode == "DIALOGUE":
		mode = "PLAYING"


func _accept_quest(npc_id: String, q: Dictionary) -> void:
	active_quest_npc = npc_id
	active_quest = q.duplicate()
	quest_progress = 0
	var qtype: String = str(q.get("type", ""))
	if qtype == "visit" and visited_pois.has(str(q.get("poi", ""))):
		quest_progress = 1
	elif qtype == "boss" and world_boss_defeated:
		quest_progress = 1
	_refresh_npc_badges()
	_show_toast("📜 接取剧情任务：%s — %s" % [q["title"], q["desc"]], 3.0)


func _complete_active_quest(npc_data: Dictionary) -> void:
	var q: Dictionary = npc_data["quest"]
	completed_quests[str(q["id"])] = true
	var r_hp := float(q.get("reward_hp", 0))
	var r_xp := float(q.get("reward_xp", 0))
	if r_hp > 0.0:
		max_hp += 15.0
		hp = minf(max_hp, hp + r_hp)
	active_quest_npc = ""
	active_quest = {}
	quest_progress = 0
	_refresh_npc_badges()
	_show_toast("🎉 任务完成：%s（生命恢复 +%d · 经验 +%d）" % [q["title"], int(r_hp), int(r_xp)], 3.4)
	if r_xp > 0.0:
		_grant_xp(r_xp)


func _get_objective_target() -> Dictionary:
	# Returns {"pos": Vector3, "label": String} for HUD compass & minimap
	if not arena.is_open_world():
		return {"pos": Vector3.INF, "label": ""}
	if not active_quest.is_empty():
		if _is_quest_ready_to_turn_in():
			for n in arena.get_npcs():
				if n.npc_id == active_quest_npc:
					return {"pos": n.global_position, "label": "交付：%s" % n.display_name}
		var qtype: String = str(active_quest.get("type", ""))
		if qtype == "visit":
			var pid: String = str(active_quest.get("poi", ""))
			for p in arena.get_pois():
				if p.poi_id == pid:
					return {"pos": p.global_position, "label": p.poi_name}
		elif qtype == "boss":
			for z in arena.get_encounters():
				if z.boss_kind != "":
					return {"pos": z.global_position, "label": z.zone_name}
		else:
			# Nearest non-cleared regular encounter zone
			var best_z: StageEncounterZone = null
			var best_d := INF
			for z in arena.get_encounters():
				if z.boss_kind == "" and z.state != "CLEARED":
					var d := player.position.distance_to(z.global_position)
					if d < best_d:
						best_d = d
						best_z = z
			if best_z != null:
				return {"pos": best_z.global_position, "label": best_z.zone_name}
	else:
		var next_id := _next_available_npc_id()
		if next_id != "":
			for n in arena.get_npcs():
				if n.npc_id == next_id:
					return {"pos": n.global_position, "label": "对话：%s" % n.display_name}
	return {"pos": Vector3.INF, "label": "自由探索圣托马斯街区"}


func _sync_hud() -> void:
	var mins := int(elapsed / 60.0)
	var secs := int(fmod(elapsed, 60.0))
	if arena.is_open_world():
		var tw := arena.get_time_weather_text()
		var sanct := " [共鸣×2]" if arena.is_in_sanctuary(player.position) else ""
		lbl_wave.text = "%s · %s%s" % [tw, current_district, sanct]
		var obj := _get_objective_target()
		var obj_pos: Vector3 = obj["pos"]
		if not active_quest.is_empty():
			var qtype: String = str(active_quest.get("type", ""))
			var prog_txt := ""
			if _is_quest_ready_to_turn_in():
				prog_txt = "【已完成 · 返回交付】"
			elif qtype == "kill":
				prog_txt = "(%d / %d)" % [quest_progress, int(active_quest.get("count", 1))]
			else:
				prog_txt = "(进行中)"
			lbl_quest_title.text = "📜 %s %s" % [active_quest["title"], prog_txt]
			lbl_quest_body.text = str(active_quest["desc"])
		elif completed_quests.size() >= 4:
			lbl_quest_title.text = "🏆 第一章剧情全部完成"
			lbl_quest_body.text = "可以继续探索街区、体验昼夜天气与第一人称漫步。"
		else:
			lbl_quest_title.text = "✦ 主线线索"
			lbl_quest_body.text = "寻找带有「!」标记的 SVL 伙伴对话"
		if obj_pos != Vector3.INF:
			var dist := int(player.position.distance_to(obj_pos))
			var next_dir := obj_pos - player.position
			var path_pts := nav_guide.get_last_path() if nav_guide != null else PackedVector3Array()
			for pi in range(1, path_pts.size()):
				var cand := Vector2(path_pts[pi].x - player.position.x, path_pts[pi].z - player.position.z)
				if cand.length() > 3.2:
					next_dir = Vector3(cand.x, 0.0, cand.y)
					break
			var arrow_glyph := _relative_arrow_glyph(next_dir)
			lbl_quest_nav.text = "🧭 %s %s · 约 %dm" % [arrow_glyph, obj["label"], dist]
			if compass_panel != null:
				compass_panel.visible = true
				lbl_compass.text = "%s  %s  ·  %dm" % [arrow_glyph, obj["label"], dist]
		else:
			lbl_quest_nav.text = "🧭 %s" % obj["label"]
			if compass_panel != null:
				compass_panel.visible = false
		if minimap != null:
			var nav_pts := nav_guide.get_last_path() if nav_guide != null else PackedVector3Array()
			minimap.update_state(arena, player.position, cam_yaw, obj_pos, nav_pts)
	else:
		lbl_wave.text = "L%d · WAVE %d/5 · %02d:%02d%s" % [stage, wave, mins, secs, " [共鸣×2]" if arena.is_in_sanctuary(player.position) else ""]
		if compass_panel != null:
			compass_panel.visible = false
	bar_hp.max_value = max_hp
	bar_hp.value = hp
	lbl_hp.text = "%d/%d" % [int(hp), int(max_hp)]
	bar_xp.max_value = xp_next
	bar_xp.value = xp
	lbl_lv.text = "LV.%d (%d杀)" % [level, kills]
	bar_ult.max_value = 100.0
	bar_ult.value = ult
	lbl_ult.text = "%d%%" % int(ult)
	if lbl_stats != null:
		lbl_stats.text = "攻×%.2f · 速×%.2f · 暴击%d%% · 蝶+%d" % [damage_mult, fire_rate_mult, int(round(crit_chance * 100.0)), extra_butterflies]

	var rank := "SSS" if style_pts >= 85.0 else ("S" if style_pts >= 65.0 else ("A" if style_pts >= 42.0 else ("B" if style_pts >= 20.0 else "C")))
	lbl_style.text = "%s · %d HIT" % [rank, style_hits]

	for id in SVLData.ORDER:
		var btn: Button = slot_buttons[id]
		var cd: float = player.swap_cds[id]
		btn.modulate = Color.WHITE if id == player.active_id else Color(0.75, 0.78, 0.85, 0.85)
		if cd > 0.0:
			btn.text = "[%s] %.1fs" % [SVLData.MEMBERS[id]["name"], cd]
		else:
			btn.text = "[%s] %s ⚡" % [SVLData.MEMBERS[id]["key"], SVLData.MEMBERS[id]["name"]]


func _relative_arrow_glyph(world_dir: Vector3) -> String:
	var flat := Vector2(world_dir.x, world_dir.z)
	if flat.length_squared() < 0.01:
		return "↑"
	flat = flat.normalized()
	var cam_fwd := Vector2(-sin(cam_yaw), -cos(cam_yaw)).normalized()
	var cam_right := Vector2(-cam_fwd.y, cam_fwd.x)
	var f_dot := flat.dot(cam_fwd)
	var r_dot := flat.dot(cam_right)
	var ang := atan2(r_dot, f_dot) # 0=front, +PI/2=right, -PI/2=left
	var sector := int(round(ang / (PI * 0.25)))
	match sector:
		0: return "↑"
		1: return "↗"
		2: return "→"
		3: return "↘"
		-1: return "↖"
		-2: return "←"
		-3: return "↙"
		_: return "↓"


func _show_toast(msg: String, dur: float) -> void:
	lbl_toast.text = msg
	lbl_toast.visible = true
	toast_timer = dur


func _get_enemies() -> Array[EnemyEntity]:
	var out: Array[EnemyEntity] = []
	for c in enemies_root.get_children():
		if c is EnemyEntity:
			out.append(c as EnemyEntity)
	return out


func _find_nearest_enemy(from: Vector3) -> EnemyEntity:
	var best: EnemyEntity = null
	var best_d := 99999.0
	for e in _get_enemies():
		var d := from.distance_to(e.position)
		if d < best_d:
			best_d = d
			best = e
	return best
