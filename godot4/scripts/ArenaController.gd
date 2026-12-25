class_name ArenaController
extends Node3D

## Loads an editable stage scene (scenes/stages/*.tscn, root = StageLayout) and runs
## global ambience: environment, sweeping spotlights, dynamic Day-Night + Weather
## (when enabled by the stage), and optional runtime effects.

const STAGE_SCENES := {
	1: "res://scenes/stages/Stage1.tscn",
	2: "res://scenes/stages/Stage2.tscn",
	3: "res://scenes/stages/Stage3World.tscn",
}
const BAR_COUNT := 72
const NEON := [Color("#00e6a8"), Color("#ed70a7"), Color("#3b82f6"), Color("#a855f7")]
const WEATHER_ORDER := ["clear", "drizzle", "storm", "blood_moon"]
const WEATHER_LABELS := {
	"clear": "晴朗",
	"drizzle": "细雨",
	"storm": "暴雨",
	"blood_moon": "永夜血月",
}
const TIME_PRESETS := [
	{"hour": 6.5, "label": "晨曦"},
	{"hour": 12.5, "label": "晴昼"},
	{"hour": 17.75, "label": "黄昏"},
	{"hour": 21.5, "label": "霓虹夜"},
]

var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var sky_res: Sky
var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var stage_spots: Array[SpotLight3D] = []

var stage_node: Node3D
var layout: StageLayout
var fx_root: Node3D
var rain_drops: Array[MeshInstance3D] = []
var rain_mat: StandardMaterial3D
var spectrum_bar_nodes: Array[MeshInstance3D] = []
var floating_note_nodes: Array[Label3D] = []

var current_stage := 1
var time_of_day := 20.5
var weather := "drizzle"
var cycle_paused := false
var follow_target := Vector3.ZERO

var _t := 0.0
var _flash_timer := 6.0
var _flash_left := 0.0
var _key_base := 1.45
var _rain_half := Vector2(26.0, 26.0)
var _rain_center := Vector3.ZERO


func _ready() -> void:
	_build_environment()
	set_stage(3)


func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#05070f")

	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_curve = 0.14
	sky_mat.ground_curve = 0.06
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.15
	sky_res = Sky.new()
	sky_res.sky_material = sky_mat
	env.sky = sky_res

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#1b2138")
	env.ambient_light_energy = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.72
	env.glow_bloom = 0.28
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color("#0b0f1e")
	env.fog_density = 0.012
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.010
	env.volumetric_fog_albedo = Color("#3a4680")
	env.volumetric_fog_emission = Color("#0a1030")
	env.volumetric_fog_emission_energy = 0.3
	env.volumetric_fog_length = 90.0
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.0
	env.ssr_enabled = true
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.18
	world_env.environment = env
	add_child(world_env)

	key_light = DirectionalLight3D.new()
	key_light.light_color = Color("#dcebff")
	key_light.light_energy = _key_base
	key_light.shadow_enabled = true
	key_light.directional_shadow_max_distance = 115.0
	add_child(key_light)
	key_light.look_at_from_position(Vector3(10.0, 18.0, 10.0), Vector3.ZERO, Vector3.UP)

	fill_light = DirectionalLight3D.new()
	fill_light.light_color = Color("#ec4899")
	fill_light.light_energy = 0.55
	add_child(fill_light)
	fill_light.look_at_from_position(Vector3(-12.0, 8.0, -10.0), Vector3.ZERO, Vector3.UP)

	for i in 4:
		var a := float(i) / 4.0 * TAU
		var sp := SpotLight3D.new()
		sp.light_color = NEON[i]
		sp.light_energy = 1.6
		sp.spot_range = 38.0
		sp.spot_angle = 19.0
		sp.spot_attenuation = 0.8
		sp.light_volumetric_fog_energy = 1.4
		sp.position = Vector3(cos(a) * 15.0, 15.0, sin(a) * 15.0)
		add_child(sp)
		sp.look_at(Vector3.ZERO, Vector3.UP)
		stage_spots.append(sp)


func _scene_path_for(stage_id: int) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--svl-scene="):
			return a.trim_prefix("--svl-scene=")
	return STAGE_SCENES.get(stage_id, STAGE_SCENES[1])


func set_stage(stage_id: int) -> void:
	current_stage = stage_id if STAGE_SCENES.has(stage_id) else 1
	if stage_node != null:
		stage_node.queue_free()
		stage_node = null
		layout = null
	if fx_root != null:
		fx_root.queue_free()
		fx_root = null
	rain_drops.clear()
	rain_mat = null
	spectrum_bar_nodes.clear()
	floating_note_nodes.clear()

	var path := _scene_path_for(current_stage)
	var packed := ResourceLoader.load(path) as PackedScene
	if packed == null:
		push_error("ArenaController: cannot load stage scene " + path)
		return
	stage_node = packed.instantiate() as Node3D
	add_child(stage_node)
	layout = stage_node as StageLayout
	if layout == null:
		push_error("ArenaController: stage root must use StageLayout.gd: " + path)
		return
	layout.rebuild_cache()
	time_of_day = layout.start_time_of_day
	weather = layout.start_weather if WEATHER_LABELS.has(layout.start_weather) else "drizzle"
	follow_target = layout.get_player_start()
	_apply_look()
	_build_fx()
	if layout.enable_day_night:
		_apply_day_night_and_weather()


func _apply_look() -> void:
	var env := world_env.environment
	if layout.enable_day_night:
		env.background_mode = Environment.BG_SKY
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = layout.background_color
		env.ambient_light_color = layout.ambient_color
		env.fog_light_color = layout.fog_color
		env.fog_density = 0.012
		env.volumetric_fog_albedo = layout.volumetric_fog_color
		env.volumetric_fog_density = 0.010
		env.glow_intensity = layout.glow_intensity
		_key_base = layout.key_light_energy
		key_light.light_color = Color("#dcebff")
		key_light.light_energy = _key_base
		key_light.look_at_from_position(Vector3(10.0, 18.0, 10.0), Vector3.ZERO, Vector3.UP)
	for sp in stage_spots:
		sp.light_energy = layout.spot_energy


func _build_fx() -> void:
	fx_root = Node3D.new()
	fx_root.name = "RuntimeFX"
	add_child(fx_root)
	var poly := layout.get_polygon_cached()
	var center := layout.get_center()
	var radius := layout.get_bounds_radius()

	if layout.edge_glow and poly.size() >= 3:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = layout.edge_glow_color * 1.6
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var seg := b - a
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(seg.length() + 0.18, 0.08, 0.18)
			mi.mesh = bm
			mi.material_override = mat
			var mid := (a + b) * 0.5
			mi.position = Vector3(mid.x, 0.04, mid.y)
			mi.rotation.y = -atan2(seg.y, seg.x)
			fx_root.add_child(mi)

	# Rain / weather particle pool (built for rain stages OR dynamic weather stages)
	if layout.rain or layout.enable_day_night:
		if layout.open_world:
			_rain_center = follow_target
			_rain_half = Vector2(26.0, 26.0)
		else:
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for p in poly:
				lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
				hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
			if poly.size() < 3:
				lo = Vector2(-20.0, -20.0)
				hi = Vector2(20.0, 20.0)
			_rain_center = Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.y + hi.y) * 0.5)
			_rain_half = (hi - lo) * 0.5 + Vector2(4.0, 4.0)
		var drop_mesh := BoxMesh.new()
		drop_mesh.size = Vector3(0.028, 0.72, 0.028)
		rain_mat = StandardMaterial3D.new()
		rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rain_mat.albedo_color = Color(0.6, 0.85, 1.0, 0.42)
		var count := 200 if layout.enable_day_night else 160
		for i in count:
			var d := MeshInstance3D.new()
			d.mesh = drop_mesh
			d.material_override = rain_mat
			d.position = Vector3(_rain_center.x + randf_range(-_rain_half.x, _rain_half.x), randf_range(0.5, 18.0), _rain_center.z + randf_range(-_rain_half.y, _rain_half.y))
			d.rotation.z = 0.08
			fx_root.add_child(d)
			rain_drops.append(d)

	if layout.spectrum_bars:
		for i in BAR_COUNT:
			var ang := float(i) / float(BAR_COUNT) * TAU
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.95, 1.0, 0.95)
			bar.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var hue := fmod(0.42 + float(i) / float(BAR_COUNT) * 0.5, 1.0)
			mat.albedo_color = Color.from_hsv(hue, 0.7, 1.0) * 1.6
			bar.material_override = mat
			bar.position = center + Vector3(cos(ang) * (radius + 5.5), 0.0, sin(ang) * (radius + 5.5))
			bar.rotation.y = -ang
			fx_root.add_child(bar)
			spectrum_bar_nodes.append(bar)

	if layout.floating_notes:
		var glyphs := ["♪", "♫", "♩", "♬"]
		for i in 18:
			var n := Label3D.new()
			n.text = glyphs[i % 4]
			n.font_size = 180
			n.pixel_size = 0.02
			n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			n.shaded = false
			var col: Color = NEON[i % 4]
			n.modulate = col * 2.0
			n.outline_modulate = col * 0.35
			n.outline_size = 18
			var ang := randf_range(0.0, TAU)
			var d := randf_range(radius + 3.0, radius + 22.0)
			n.position = center + Vector3(cos(ang) * d, randf_range(2.0, 16.0), sin(ang) * d)
			fx_root.add_child(n)
			floating_note_nodes.append(n)


# --------------------------------------------------------------- day-night & weather
func set_follow_target(pos: Vector3) -> void:
	follow_target = pos


func set_time_of_day(hour: float) -> void:
	time_of_day = fposmod(hour, 24.0)
	if layout != null and layout.enable_day_night:
		_apply_day_night_and_weather()


func cycle_time_preset() -> String:
	var best_idx := 0
	for i in TIME_PRESETS.size():
		if time_of_day < float(TIME_PRESETS[i]["hour"]) - 0.5:
			best_idx = i
			break
		if i == TIME_PRESETS.size() - 1:
			best_idx = 0
	var p: Dictionary = TIME_PRESETS[best_idx]
	set_time_of_day(float(p["hour"]))
	return "%s (%02d:%02d)" % [p["label"], int(time_of_day), int(fmod(time_of_day, 1.0) * 60.0)]


func set_weather(new_weather: String) -> void:
	if WEATHER_LABELS.has(new_weather):
		weather = new_weather
		if layout != null and layout.enable_day_night:
			_apply_day_night_and_weather()


func cycle_weather() -> String:
	var idx := WEATHER_ORDER.find(weather)
	weather = WEATHER_ORDER[(idx + 1) % WEATHER_ORDER.size()]
	if layout != null and layout.enable_day_night:
		_apply_day_night_and_weather()
	return str(WEATHER_LABELS[weather])


func get_time_weather_text() -> String:
	var hh := int(time_of_day)
	var mm := int(fmod(time_of_day, 1.0) * 60.0)
	var period := "深夜" if (time_of_day >= 20.0 or time_of_day < 5.0) else ("晨曦" if time_of_day < 8.0 else ("晴昼" if time_of_day < 16.5 else "黄昏"))
	return "%02d:%02d %s · %s" % [hh, mm, period, WEATHER_LABELS.get(weather, weather)]


func _sample_sky_palette(h: float) -> Dictionary:
	# 4 keyframes: 00/24 night, 06.5 dawn, 12.5 noon, 17.75 dusk
	var stops := [
		{"h": 0.0,  "top": Color("#060a1c"), "hor": Color("#162146"), "amb": Color("#263154"), "sun": Color("#9ec4ff"), "ke": 0.98, "night": 1.0},
		{"h": 5.0,  "top": Color("#0a0f26"), "hor": Color("#212650"), "amb": Color("#2a3258"), "sun": Color("#a8cbff"), "ke": 1.02, "night": 0.95},
		{"h": 6.8,  "top": Color("#2e3c78"), "hor": Color("#f59e72"), "amb": Color("#554c6e"), "sun": Color("#ffd09b"), "ke": 1.35, "night": 0.35},
		{"h": 12.0, "top": Color("#2a68b8"), "hor": Color("#9fd4ff"), "amb": Color("#5e769c"), "sun": Color("#fff8ea"), "ke": 1.75, "night": 0.0},
		{"h": 16.2, "top": Color("#2d5a9e"), "hor": Color("#95c0ec"), "amb": Color("#59698c"), "sun": Color("#ffeed4"), "ke": 1.60, "night": 0.1},
		{"h": 18.0, "top": Color("#261a4a"), "hor": Color("#f06478"), "amb": Color("#583556"), "sun": Color("#ff9166"), "ke": 1.25, "night": 0.55},
		{"h": 20.0, "top": Color("#080c22"), "hor": Color("#1a244c"), "amb": Color("#263156"), "sun": Color("#9ac0ff"), "ke": 1.02, "night": 0.95},
		{"h": 24.0, "top": Color("#060a1c"), "hor": Color("#162146"), "amb": Color("#263154"), "sun": Color("#9ec4ff"), "ke": 0.98, "night": 1.0},
	]
	for i in stops.size() - 1:
		var a: Dictionary = stops[i]
		var b: Dictionary = stops[i + 1]
		if h >= float(a["h"]) and h <= float(b["h"]):
			var f := clampf((h - float(a["h"])) / maxf(0.001, float(b["h"]) - float(a["h"])), 0.0, 1.0)
			return {
				"top": (a["top"] as Color).lerp(b["top"], f),
				"hor": (a["hor"] as Color).lerp(b["hor"], f),
				"amb": (a["amb"] as Color).lerp(b["amb"], f),
				"sun": (a["sun"] as Color).lerp(b["sun"], f),
				"ke": lerpf(float(a["ke"]), float(b["ke"]), f),
				"night": lerpf(float(a["night"]), float(b["night"]), f),
			}
	return stops[0]


func _apply_day_night_and_weather() -> void:
	if world_env == null or world_env.environment == null:
		return
	var env := world_env.environment
	var pal := _sample_sky_palette(time_of_day)
	var top_col: Color = pal["top"]
	var hor_col: Color = pal["hor"]
	var amb_col: Color = pal["amb"]
	var sun_col: Color = pal["sun"]
	var ke: float = pal["ke"]
	var night_f: float = pal["night"]

	var fog_d := 0.0045
	var vfog_d := 0.006
	var glow_i := lerpf(0.45, 0.85, night_f)

	match weather:
		"clear":
			fog_d = 0.0032
			vfog_d = 0.004
		"drizzle":
			top_col = top_col.lerp(Color("#12192e"), 0.32)
			hor_col = hor_col.lerp(Color("#2a3758"), 0.35)
			amb_col = amb_col.lerp(Color("#232d48"), 0.3)
			ke *= 0.88
			fog_d = 0.0065
			vfog_d = 0.0085
		"storm":
			top_col = top_col.lerp(Color("#080c18"), 0.58)
			hor_col = hor_col.lerp(Color("#18223a"), 0.55)
			amb_col = amb_col.lerp(Color("#182034"), 0.5)
			ke *= 0.72
			fog_d = 0.0105
			vfog_d = 0.0125
			glow_i += 0.12
		"blood_moon":
			top_col = Color("#180414")
			hor_col = Color("#7a102f")
			amb_col = Color("#3a1228")
			sun_col = Color("#ff4d73")
			ke = 1.05
			night_f = 1.0
			fog_d = 0.0085
			vfog_d = 0.013
			glow_i = 1.05

	sky_mat.sky_top_color = top_col
	sky_mat.sky_horizon_color = hor_col
	sky_mat.ground_bottom_color = top_col.darkened(0.45)
	sky_mat.ground_horizon_color = hor_col.darkened(0.25)

	env.ambient_light_color = amb_col
	env.ambient_light_energy = lerpf(1.15, 0.95, night_f)
	env.fog_light_color = hor_col.darkened(0.38)
	env.fog_density = fog_d
	env.volumetric_fog_albedo = hor_col.lerp(Color("#3a4680"), 0.45)
	env.volumetric_fog_density = vfog_d
	env.glow_intensity = glow_i

	# Rotate sun/moon across sky dome
	var day_phase := ((time_of_day - 6.0) / 24.0) * TAU
	var elev := absf(sin(day_phase)) * 0.95 + 0.32
	var az := cos(day_phase) * 1.4 + 0.5
	var light_dir := Vector3(cos(az) * cos(elev), sin(elev), sin(az) * cos(elev)).normalized()
	key_light.look_at_from_position(light_dir * 35.0, Vector3.ZERO, Vector3.UP)
	key_light.light_color = sun_col
	_key_base = ke
	if _flash_left <= 0.0:
		key_light.light_energy = _key_base

	fill_light.light_color = Color("#fb7185") if weather == "blood_moon" else Color("#ec4899").lerp(Color("#7dd3fc"), 1.0 - night_f)
	fill_light.light_energy = lerpf(0.32, 0.58, night_f)

	for sp in stage_spots:
		sp.light_energy = layout.spot_energy * lerpf(0.15, 1.15, night_f)

	# Adjust rain / blood-moon mote pool
	if rain_mat != null and not rain_drops.is_empty():
		var active_count := 0
		if weather == "drizzle":
			active_count = mini(100, rain_drops.size())
			rain_mat.albedo_color = Color(0.65, 0.86, 1.0, 0.34)
		elif weather == "storm":
			active_count = rain_drops.size()
			rain_mat.albedo_color = Color(0.72, 0.9, 1.0, 0.52)
		elif weather == "blood_moon":
			active_count = mini(80, rain_drops.size())
			rain_mat.albedo_color = Color(1.0, 0.25, 0.45, 0.65)
		for i in rain_drops.size():
			rain_drops[i].visible = i < active_count
			if weather == "blood_moon":
				rain_drops[i].scale = Vector3(2.8, 0.22, 2.8)
				rain_drops[i].rotation.z = 0.0
			else:
				rain_drops[i].scale = Vector3.ONE
				rain_drops[i].rotation.z = 0.14 if weather == "storm" else 0.06


# --------------------------------------------------------------- queries
func is_open_world() -> bool:
	return layout != null and layout.open_world


func has_day_night() -> bool:
	return layout != null and layout.enable_day_night


func is_in_sanctuary(pos: Vector3) -> bool:
	return layout != null and layout.is_in_sanctuary(pos)


func clamp_to_arena(pos: Vector3, margin: float = 1.1) -> Vector3:
	if layout == null:
		return pos
	return layout.clamp_point(pos, margin)


func get_player_start() -> Vector3:
	return layout.get_player_start() if layout != null else Vector3.ZERO


func pick_enemy_spawn(is_boss: bool, avoid: Vector3) -> Vector3:
	if layout == null:
		return Vector3(randf_range(-10.0, 10.0), 0.0, randf_range(-10.0, 10.0))
	return layout.pick_enemy_spawn(is_boss, avoid)


func get_npcs() -> Array[StageNPC]:
	return layout.get_npcs() if layout != null else []


func get_pois() -> Array[StagePOI]:
	return layout.get_pois() if layout != null else []


func get_encounters() -> Array[StageEncounterZone]:
	return layout.get_encounters() if layout != null else []


func get_obstacles() -> Array[StageObstacle]:
	return layout.get_obstacles() if layout != null else []


func get_bounds_polygon() -> PackedVector2Array:
	return layout.get_polygon_cached() if layout != null else PackedVector2Array()


# --------------------------------------------------------------- ambience
func _process(delta: float) -> void:
	_t += delta
	for i in stage_spots.size():
		var a := _t * 0.35 + float(i) / float(stage_spots.size()) * TAU
		var c := layout.get_center() if layout != null else Vector3.ZERO
		var target := c + Vector3(cos(a * 1.3) * 9.0, 0.0, sin(a * 0.9) * 9.0)
		stage_spots[i].look_at(target, Vector3.UP)

	if layout == null:
		return

	if layout.enable_day_night:
		if not cycle_paused:
			time_of_day = fposmod(time_of_day + delta * layout.day_cycle_speed, 24.0)
		_apply_day_night_and_weather()

	# Animate rain / blood-moon ash following player in open world
	if layout.open_world:
		_rain_center = follow_target
	var fall_speed := 30.0 if weather == "storm" else (20.0 if weather == "drizzle" else -2.2)
	if not layout.enable_day_night:
		fall_speed = 26.0
	for d in rain_drops:
		if not d.visible:
			continue
		d.position.y -= delta * fall_speed
		if fall_speed > 0.0 and d.position.y < 0.0:
			d.position = Vector3(_rain_center.x + randf_range(-_rain_half.x, _rain_half.x), randf_range(13.0, 19.0), _rain_center.z + randf_range(-_rain_half.y, _rain_half.y))
		elif fall_speed < 0.0 and d.position.y > 16.0:
			d.position = Vector3(_rain_center.x + randf_range(-_rain_half.x, _rain_half.x), randf_range(0.4, 2.5), _rain_center.z + randf_range(-_rain_half.y, _rain_half.y))
		elif layout.open_world:
			# Keep rain curtain centered around moving player
			if absf(d.position.x - _rain_center.x) > _rain_half.x + 2.0:
				d.position.x = _rain_center.x + randf_range(-_rain_half.x, _rain_half.x)
			if absf(d.position.z - _rain_center.z) > _rain_half.y + 2.0:
				d.position.z = _rain_center.z + randf_range(-_rain_half.y, _rain_half.y)

	var do_lightning := (layout.enable_day_night and weather == "storm") or (not layout.enable_day_night and layout.lightning)
	if do_lightning:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_flash_left = 0.20
			_flash_timer = randf_range(6.0, 13.0)
		if _flash_left > 0.0:
			_flash_left -= delta
			key_light.light_energy = _key_base + (4.5 if int(_flash_left * 40.0) % 2 == 0 else 1.2)
		else:
			key_light.light_energy = _key_base
	elif not layout.enable_day_night:
		key_light.light_energy = _key_base

	if not spectrum_bar_nodes.is_empty():
		var beat := pow(maxf(0.0, sin(_t * TAU * 2.0)), 4.0)
		for i in spectrum_bar_nodes.size():
			var h := 1.5 + (sin(_t * 3.1 + float(i) * 0.55) * 0.5 + 0.5) * 4.0 + beat * (3.0 + sin(float(i) * 1.7) * 2.0)
			spectrum_bar_nodes[i].scale.y = h
			spectrum_bar_nodes[i].position.y = h * 0.5 - 0.6
	for n in floating_note_nodes:
		n.position.y += delta * 1.4
		if n.position.y > 18.0:
			n.position.y = 1.5
