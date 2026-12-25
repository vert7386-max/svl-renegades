class_name AbyssSubmarine
extends Node3D

# Sleek pearl-white sci-fi miniature deep-sea observation probe: 「白潮号 / Lumina-01」
# Procedural lofted teardrop PBR hull, crystal canopy dome with glowing iris lens & cockpit console,
# swept hydrofoil wings + micro-thruster pods, rear glowing cyan thruster ring + spinning prop,
# twin articulated underside headlamp scan arms, dorsal beacon, dynamic bubble wake (soft radial Alpha),
# Dual headlamps (L: Warm Gold / Bio-Blue UV), soft Fresnel Sonar Pulse (F),
# silky soft-damped movement, full SDF/box/capsule/ellipsoid collision sliding, and FPV / 3P spring camera.

signal bumped(pos: Vector3, strength: float)
signal sonar_triggered(origin: Vector3)
signal lamp_toggled(mode: int)

const SUB_RADIUS := 0.65
const HALL_R := 11.46
const DRUM_H := 7.45
const DOME_SCALE_Y := 0.68
const SEABED_Y := -1.20
const MAX_BASIN_R := 51.2
const MAX_DEPTH_Y := 19.6
const WATER_SURFACE_Y := 21.5

const SONAR_COOLDOWN := 3.5
const SONAR_DURATION := 2.4
const SONAR_MAX_R := 42.0

const DOCK_POS := Vector3(0.0, 4.95, -13.6)
const DOCK_YAW := 0.0 # Faces -Z (North out into deep sea)

var active := false
var fpv_mode := false
var lamp_mode := 0 # 0 = Warm Gold, 1 = Bio-Blue UV

var sub_pos := DOCK_POS
var vel := Vector3.ZERO
var yaw := DOCK_YAW
var pitch := -0.06
var cam_yaw := DOCK_YAW
var cam_pitch := -0.10
var cam_dist := 4.4
var fpv_fov := 56.0
var _smooth_cam_pos := Vector3(0.0, 5.6, -9.2)
var _smooth_look := DOCK_POS
var _cam_snap := true

var sonar_cd := 0.0
var sonar_active_t := -1.0
var _bump_sfx_cd := 0.0
var _in_updraft := 0.0
var _throttle_visual := 0.0
var _prop_angle := 0.0
var _time := 0.0

var _hull_root: Node3D
var _propeller: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _iris_pupil: Node3D
var _pod_l: Node3D
var _pod_r: Node3D
var _beacon_mat: StandardMaterial3D
var _thruster_ring_mat: StandardMaterial3D
var _spot_main: SpotLight3D
var _spot_arm_l: SpotLight3D
var _spot_arm_r: SpotLight3D
var _vol_cone_mat: ShaderMaterial
var _vol_cone: MeshInstance3D
var _wake_particles: GPUParticles3D
var _wake_mat: ParticleProcessMaterial
var _bump_particles: GPUParticles3D

var _sonar_sphere: MeshInstance3D
var _sonar_ring: MeshInstance3D
var _sonar_sphere_mat: ShaderMaterial
var _sonar_ring_mat: StandardMaterial3D

var _audio_player: AudioStreamPlayer
var _wav_sonar: AudioStreamWAV
var _wav_lamp: AudioStreamWAV
var _wav_bump: AudioStreamWAV
var _wav_launch: AudioStreamWAV
var _sfx_on := true

var _expansion: Node
var _cam: Camera3D


func _ready() -> void:
	_build_probe_model()
	_build_sonar_fx()
	_build_audio()
	position = DOCK_POS
	_hull_root.rotation = Vector3(0.0, 0.0, 0.0)


func bind(cam: Camera3D, expansion: Node) -> void:
	_cam = cam
	_expansion = expansion


func set_sfx_enabled(on: bool) -> void:
	_sfx_on = on


func is_active() -> bool:
	return active


func is_fpv() -> bool:
	return fpv_mode


func get_depth_m() -> float:
	return maxf(0.0, WATER_SURFACE_Y - sub_pos.y)


func get_dome_dist_m() -> float:
	return maxf(0.0, Vector2(sub_pos.x, sub_pos.z).length() - HALL_R)


func get_forward() -> Vector3:
	return (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3.FORWARD).normalized()


func get_updraft_strength() -> float:
	return _in_updraft


func get_sonar_cooldown() -> float:
	return maxf(0.0, sonar_cd)


func get_lamp_label() -> String:
	return "暖金探照灯" if lamp_mode == 0 else "幽蓝荧光灯"


func launch(start_pos := DOCK_POS, start_yaw := DOCK_YAW, start_pitch := -0.05) -> void:
	active = true
	sub_pos = start_pos
	yaw = start_yaw
	pitch = start_pitch
	cam_yaw = start_yaw
	cam_pitch = -0.10
	vel = Vector3.ZERO
	_cam_snap = true
	position = sub_pos
	if _sfx_on and _wav_launch != null:
		_play(_wav_launch, -8.5, 1.0)


func recall_to_dock() -> void:
	active = false
	fpv_mode = false
	vel = Vector3.ZERO
	# Leave Lumina-01 gracefully hovering just outside the North conservatory window if parked far away
	sub_pos = DOCK_POS
	yaw = DOCK_YAW
	pitch = -0.04
	position = sub_pos
	_hull_root.rotation = Vector3.ZERO
	if _spot_main != null:
		_spot_main.visible = false
	if _vol_cone != null:
		_vol_cone.visible = false


func set_fpv(enabled: bool) -> void:
	fpv_mode = enabled
	_hull_root.visible = not enabled
	_cam_snap = true


func toggle_view_mode() -> bool:
	set_fpv(not fpv_mode)
	return fpv_mode


func toggle_lamp() -> int:
	lamp_mode = 1 - lamp_mode
	_apply_lamp_visuals()
	if _sfx_on and _wav_lamp != null:
		_play(_wav_lamp, -9.0, 1.08 if lamp_mode == 1 else 0.94)
	lamp_toggled.emit(lamp_mode)
	return lamp_mode


func set_lamp_mode(mode: int) -> void:
	lamp_mode = clampi(mode, 0, 1)
	_apply_lamp_visuals()


func trigger_sonar() -> bool:
	if sonar_cd > 0.0:
		return false
	sonar_cd = SONAR_COOLDOWN
	sonar_active_t = 0.0
	if _sonar_sphere != null:
		_sonar_sphere.visible = true
		_sonar_sphere.global_position = sub_pos
		_sonar_sphere.scale = Vector3.ONE * 0.8
	if _sonar_ring != null:
		_sonar_ring.visible = true
		_sonar_ring.global_position = sub_pos
		_sonar_ring.scale = Vector3.ONE * 0.8
	if _sfx_on and _wav_sonar != null:
		_play(_wav_sonar, -7.5, 1.0)
	sonar_triggered.emit(sub_pos)
	return true


func add_look_delta(dx: float, dy: float) -> void:
	var sens := 0.0038 if fpv_mode else 0.0046
	cam_yaw -= dx * sens
	cam_pitch = clampf(cam_pitch - dy * sens, -0.78, 0.72)
	if fpv_mode:
		yaw = cam_yaw
		pitch = cam_pitch


func add_zoom_delta(scroll_dir: float) -> void:
	if fpv_mode:
		fpv_fov = clampf(fpv_fov - scroll_dir * 4.5, 26.0, 68.0)
	else:
		cam_dist = clampf(cam_dist - scroll_dir * 0.45, 2.35, 9.2)


func place_pose_for_probe(pos: Vector3, new_yaw: float, new_pitch := -0.05, c_yaw := 999.0, c_pitch := -0.08, c_dist := 4.4) -> void:
	sub_pos = _resolve_collisions(pos).pos
	yaw = new_yaw
	pitch = new_pitch
	cam_yaw = new_yaw if c_yaw > 900.0 else c_yaw
	cam_pitch = c_pitch
	cam_dist = c_dist
	vel = Vector3.ZERO
	_cam_snap = true
	position = sub_pos
	_hull_root.rotation = Vector3(pitch, yaw, 0.0)


# ---------- Procedural Ceramic-White Sci-Fi Probe Modeling ----------

func _make_mat(col: Color, rough := 0.35, metal := 0.0, emit := Color.BLACK, emit_e := 0.0, alpha := 1.0, clearcoat := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if clearcoat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = clearcoat
		m.clearcoat_roughness = 0.08
	if alpha < 0.995:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.001:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


func _make_soft_radial_tex(tint: Color, res := 64) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.34, 0.72, 1.0])
	g.colors = PackedColorArray([
		Color(tint.r, tint.g, tint.b, 0.90),
		Color(tint.r, tint.g, tint.b, 0.48),
		Color(tint.r, tint.g, tint.b, 0.12),
		Color(tint.r, tint.g, tint.b, 0.0),
	])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.98, 0.5)
	gt.width = res
	gt.height = res
	return gt


func _make_hull_decal_tex() -> ImageTexture:
	# Clean aerospace L-01 stencil decal on ceramic white flank
	var img := Image.create(128, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var line_c := Color(0.24, 0.62, 0.78, 0.88)
	var grey_c := Color(0.32, 0.38, 0.44, 0.82)
	for x in range(8, 120):
		img.set_pixel(x, 38, line_c)
		img.set_pixel(x, 39, line_c)
	# Crisp blocky geometric "01" chevron stripe bars
	for y in range(10, 32):
		for x in range(12, 20): img.set_pixel(x, y, line_c)
		for x in range(28, 34): img.set_pixel(x, y, grey_c)
	for x in range(12, 28):
		img.set_pixel(x, 31, line_c)
		img.set_pixel(x, 30, line_c)
	# Three micro status dots
	for di in range(3):
		var cx := 48 + di * 14
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dy * dy <= 9:
					img.set_pixel(cx + dx, 22 + dy, line_c if di == 0 else grey_c)
	# "01" silhouette right side
	for y in range(10, 32):
		for x in range(88, 93): img.set_pixel(x, y, grey_c)
		for x in range(101, 106): img.set_pixel(x, y, grey_c)
		for x in range(113, 118): img.set_pixel(x, y, line_c)
	for x in range(88, 106):
		img.set_pixel(x, 10, grey_c); img.set_pixel(x, 11, grey_c)
		img.set_pixel(x, 30, grey_c); img.set_pixel(x, 31, grey_c)
	return ImageTexture.create_from_image(img)


func _build_teardrop_hull_mesh() -> ArrayMesh:
	# Smooth sculpted aerospace teardrop lathe along Z (-Z nose dome opening to +Z tapered tail duct)
	var profile := [
		# [z_coord, radius_x, radius_y, y_offset]
		Vector4(-0.56, 0.43, 0.40, 0.00),
		Vector4(-0.48, 0.49, 0.45, 0.01),
		Vector4(-0.30, 0.56, 0.50, 0.02),
		Vector4(-0.08, 0.59, 0.52, 0.03),
		Vector4(0.16,  0.57, 0.50, 0.02),
		Vector4(0.42,  0.50, 0.44, 0.01),
		Vector4(0.68,  0.40, 0.36, 0.00),
		Vector4(0.92,  0.30, 0.29, 0.00),
		Vector4(1.08,  0.24, 0.24, 0.00),
	]
	var rings := profile.size()
	var segs := 32
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(rings - 1):
		var p0: Vector4 = profile[r]
		var p1: Vector4 = profile[r + 1]
		for s in range(segs):
			var a0 := float(s) * TAU / float(segs)
			var a1 := float(s + 1) * TAU / float(segs)
			var v00 := Vector3(cos(a0) * p0.y, sin(a0) * p0.z + p0.w, p0.x)
			var v01 := Vector3(cos(a1) * p0.y, sin(a1) * p0.z + p0.w, p0.x)
			var v10 := Vector3(cos(a0) * p1.y, sin(a0) * p1.z + p1.w, p1.x)
			var v11 := Vector3(cos(a1) * p1.y, sin(a1) * p1.z + p1.w, p1.x)
			st.set_uv(Vector2(float(s) / float(segs), float(r) / float(rings - 1))); st.add_vertex(v00)
			st.set_uv(Vector2(float(s + 1) / float(segs), float(r + 1) / float(rings - 1))); st.add_vertex(v11)
			st.set_uv(Vector2(float(s + 1) / float(segs), float(r) / float(rings - 1))); st.add_vertex(v01)
			st.set_uv(Vector2(float(s) / float(segs), float(r) / float(rings - 1))); st.add_vertex(v00)
			st.set_uv(Vector2(float(s) / float(segs), float(r + 1) / float(rings - 1))); st.add_vertex(v10)
			st.set_uv(Vector2(float(s + 1) / float(segs), float(r + 1) / float(rings - 1))); st.add_vertex(v11)
	st.generate_normals()
	return st.commit()


func _add_cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, segs := 16, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; mi.position = pos; mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _build_probe_model() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "Lumina01Hull"
	add_child(_hull_root)

	# Premium pearl ceramic-white + light titanium grey seam accents + brushed dark titanium + brass trims
	var ceramic_m := _make_mat(Color(0.95, 0.97, 0.99), 0.16, 0.08, Color(0.84, 0.92, 0.98), 0.06, 1.0, 0.88)
	var seam_m := _make_mat(Color(0.68, 0.74, 0.79), 0.36, 0.42)
	var dark_ti := _make_mat(Color(0.14, 0.18, 0.23), 0.34, 0.84)
	var brass_m := _make_mat(Color(0.86, 0.70, 0.38), 0.26, 0.90)
	var canopy_glass := _make_mat(Color(0.68, 0.90, 0.98, 0.22), 0.04, 0.12, Color(0.24, 0.72, 0.90), 0.10, 0.22, 1.0)
	canopy_glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	_thruster_ring_mat = _make_mat(Color(0.26, 0.92, 1.0), 0.10, 0.0, Color(0.18, 0.88, 1.0), 2.8)
	_beacon_mat = _make_mat(Color(0.56, 0.96, 1.0), 0.12, 0.0, Color(0.36, 0.92, 1.0), 2.4)
	var hud_strip_m := _make_mat(Color(0.22, 0.88, 1.0), 0.12, 0.0, Color(0.18, 0.86, 1.0), 2.2)

	# 1. Sculpted Pearl-White Teardrop Main Body
	var hull_mi := MeshInstance3D.new()
	hull_mi.mesh = _build_teardrop_hull_mesh()
	hull_mi.material_override = ceramic_m
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_hull_root.add_child(hull_mi)

	# Subtle recessed light-grey aerospace panel seam rings
	for sr_cfg in [
		{"z": -0.55, "r": 0.43, "sy": 0.92, "mat": dark_ti, "thick": 0.040},
		{"z": -0.22, "r": 0.56, "sy": 0.90, "mat": seam_m,  "thick": 0.015},
		{"z": 0.22,  "r": 0.55, "sy": 0.89, "mat": seam_m,  "thick": 0.015},
		{"z": 0.64,  "r": 0.41, "sy": 0.90, "mat": seam_m,  "thick": 0.018},
	]:
		var tm := TorusMesh.new()
		var rad := float(sr_cfg["r"])
		var th := float(sr_cfg["thick"])
		tm.inner_radius = rad - th * 0.5
		tm.outer_radius = rad + th * 0.5
		tm.rings = 32
		var rmi := MeshInstance3D.new()
		rmi.mesh = tm; rmi.material_override = sr_cfg["mat"]
		rmi.position = Vector3(0.0, 0.02, float(sr_cfg["z"]))
		rmi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rmi.scale = Vector3(1.0, float(sr_cfg["sy"]), 1.0)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hull_root.add_child(rmi)

	# Side stenciled hull markings (L-01)
	var decal_m := StandardMaterial3D.new()
	decal_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	decal_m.albedo_texture = _make_hull_decal_tex()
	decal_m.roughness = 0.25
	for sx in [-1.0, 1.0]:
		var dm := MeshInstance3D.new()
		var qm := QuadMesh.new(); qm.size = Vector2(0.42, 0.16)
		dm.mesh = qm; dm.material_override = decal_m
		dm.position = Vector3(sx * 0.57, 0.11, 0.10)
		dm.rotation_degrees = Vector3(0.0, 90.0 * sx, 0.0)
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hull_root.add_child(dm)

	# 2. Large Curved Transparent Front Canopy Dome + Interior Cockpit + Cyan Iris Eye!
	var bulkhead := _add_cyl(_hull_root, 0.41, 0.41, 0.08, Vector3(0.0, 0.01, -0.44), dark_ti, 28, Vector3(90.0, 0.0, 0.0))
	bulkhead.scale = Vector3(1.0, 0.90, 1.0)
	# Cockpit faint curved glowing instrument strip inside dome
	_add_box(_hull_root, Vector3(0.42, 0.036, 0.022), Vector3(0.0, -0.17, -0.54), hud_strip_m, Vector3(-18.0, 0.0, 0.0))
	_add_box(_hull_root, Vector3(0.13, 0.022, 0.018), Vector3(-0.17, -0.11, -0.53), _make_mat(Color(1.0, 0.80, 0.36), 0.1, 0.0, Color(1.0, 0.72, 0.24), 1.8))
	_add_box(_hull_root, Vector3(0.13, 0.022, 0.018), Vector3(0.17, -0.11, -0.53), hud_strip_m)

	# Signature Cyan Pupil-Style Observation Camera Lens inside front canopy
	_iris_pupil = Node3D.new()
	_iris_pupil.position = Vector3(0.0, 0.04, -0.55)
	_hull_root.add_child(_iris_pupil)
	_add_cyl(_iris_pupil, 0.19, 0.21, 0.14, Vector3(0.0, 0.0, 0.02), dark_ti, 20, Vector3(90.0, 0.0, 0.0))
	var lens_bezel := MeshInstance3D.new()
	var lbm := TorusMesh.new(); lbm.inner_radius = 0.135; lbm.outer_radius = 0.165; lbm.rings = 24
	lens_bezel.mesh = lbm; lens_bezel.material_override = brass_m
	lens_bezel.position = Vector3(0.0, 0.0, -0.05); lens_bezel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_iris_pupil.add_child(lens_bezel)
	var iris_outer := MeshInstance3D.new()
	var ism := SphereMesh.new(); ism.radius = 0.13; ism.height = 0.14; ism.radial_segments = 20; ism.rings = 8
	iris_outer.mesh = ism
	iris_outer.material_override = _make_mat(Color(0.08, 0.62, 0.86), 0.08, 0.2, Color(0.18, 0.86, 1.0), 2.4)
	iris_outer.position = Vector3(0.0, 0.0, -0.04); iris_outer.scale = Vector3(1.0, 1.0, 0.55)
	_iris_pupil.add_child(iris_outer)
	var pupil := MeshInstance3D.new()
	var psm := SphereMesh.new(); psm.radius = 0.056; psm.height = 0.08
	pupil.mesh = psm; pupil.material_override = _make_mat(Color(0.02, 0.08, 0.14), 0.05, 0.6)
	pupil.position = Vector3(0.0, 0.0, -0.09)
	_iris_pupil.add_child(pupil)

	# Large crystal front dome hemisphere (sleek flush seating!)
	var canopy := MeshInstance3D.new()
	var csm := SphereMesh.new(); csm.radius = 0.43; csm.height = 0.86; csm.radial_segments = 32; csm.rings = 14; csm.is_hemisphere = true
	canopy.mesh = csm; canopy.material_override = canopy_glass
	canopy.position = Vector3(0.0, 0.01, -0.55)
	canopy.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	canopy.scale = Vector3(1.0, 0.88, 0.91)
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull_root.add_child(canopy)

	# 3. Sleek Dorsal Fin & Soft Pulsing Beacon Lamp on Top
	var fin := _add_box(_hull_root, Vector3(0.065, 0.28, 0.72), Vector3(0.0, 0.53, 0.22), ceramic_m, Vector3(-18.0, 0.0, 0.0))
	fin.scale = Vector3(1.0, 1.0, 1.0)
	_add_box(_hull_root, Vector3(0.072, 0.04, 0.52), Vector3(0.0, 0.58, 0.30), seam_m, Vector3(-18.0, 0.0, 0.0))
	_add_cyl(_hull_root, 0.032, 0.048, 0.08, Vector3(0.0, 0.68, 0.34), dark_ti, 12)
	var beacon := MeshInstance3D.new()
	var bsm := SphereMesh.new(); bsm.radius = 0.048; bsm.height = 0.096
	beacon.mesh = bsm; beacon.material_override = _beacon_mat
	beacon.position = Vector3(0.0, 0.74, 0.34)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull_root.add_child(beacon)

	# 4. Symmetric Swept Hydrofoil Stabilizer Wings + Articulated Side Micro-Thruster Pods
	for sx in [-1.0, 1.0]:
		var wing := _add_box(_hull_root, Vector3(0.56, 0.055, 0.36), Vector3(sx * 0.68, -0.02, 0.24), ceramic_m, Vector3(0.0, sx * -18.0, sx * -6.0))
		wing.scale = Vector3(1.0, 0.9, 1.0)
		_add_box(_hull_root, Vector3(0.50, 0.025, 0.07), Vector3(sx * 0.68, -0.005, 0.14), seam_m, Vector3(0.0, sx * -18.0, sx * -6.0))
		# Small wingtip thruster nacelle pod
		var pod := Node3D.new()
		pod.position = Vector3(sx * 0.90, -0.06, 0.28)
		_hull_root.add_child(pod)
		_add_cyl(pod, 0.085, 0.072, 0.34, Vector3.ZERO, dark_ti, 14, Vector3(90.0, 0.0, 0.0))
		var p_ring := MeshInstance3D.new()
		var ptm := TorusMesh.new(); ptm.inner_radius = 0.060; ptm.outer_radius = 0.082; ptm.rings = 16
		p_ring.mesh = ptm; p_ring.material_override = _thruster_ring_mat
		p_ring.position = Vector3(0.0, 0.0, 0.17); p_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		p_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pod.add_child(p_ring)
		if sx < 0.0: _pod_l = pod
		else: _pod_r = pod

	# 5. Rear Sculpted Ducted Thruster Ring & Spinning 4-Blade Propeller!
	_add_cyl(_hull_root, 0.27, 0.31, 0.22, Vector3(0.0, 0.0, 1.12), dark_ti, 24, Vector3(90.0, 0.0, 0.0))
	var duct_outer := MeshInstance3D.new()
	var dtm := TorusMesh.new(); dtm.inner_radius = 0.24; dtm.outer_radius = 0.31; dtm.rings = 28
	duct_outer.mesh = dtm; duct_outer.material_override = ceramic_m
	duct_outer.position = Vector3(0.0, 0.0, 1.18); duct_outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_hull_root.add_child(duct_outer)
	var glow_ring := MeshInstance3D.new()
	var gtm := TorusMesh.new(); gtm.inner_radius = 0.21; gtm.outer_radius = 0.255; gtm.rings = 28
	glow_ring.mesh = gtm; glow_ring.material_override = _thruster_ring_mat
	glow_ring.position = Vector3(0.0, 0.0, 1.24); glow_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	glow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull_root.add_child(glow_ring)

	_propeller = Node3D.new()
	_propeller.position = Vector3(0.0, 0.0, 1.18)
	_hull_root.add_child(_propeller)
	_add_cyl(_propeller, 0.055, 0.055, 0.14, Vector3.ZERO, brass_m, 12, Vector3(90.0, 0.0, 0.0))
	for bi in range(4):
		var ba := float(bi) * 90.0
		var bl := _add_box(_propeller, Vector3(0.085, 0.22, 0.018), Vector3(0.0, 0.0, 0.0).rotated(Vector3.BACK, deg_to_rad(ba)), seam_m, Vector3(0.0, 26.0, ba))
		bl.position = Vector3(cos(deg_to_rad(ba + 90.0)) * 0.11, sin(deg_to_rad(ba + 90.0)) * 0.11, 0.0)

	# 6. Underside Twin Articulated Scan / Headlamp Short Arms
	for sx in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(sx * 0.34, -0.34, -0.32)
		_hull_root.add_child(arm)
		_add_cyl(arm, 0.036, 0.042, 0.28, Vector3(0.0, -0.06, -0.10), dark_ti, 10, Vector3(68.0, 0.0, 0.0))
		_add_cyl(arm, 0.068, 0.054, 0.14, Vector3(0.0, -0.12, -0.26), ceramic_m, 14, Vector3(90.0, 0.0, 0.0))
		var rim := MeshInstance3D.new()
		var rtm := TorusMesh.new(); rtm.inner_radius = 0.052; rtm.outer_radius = 0.070; rtm.rings = 16
		rim.mesh = rtm; rim.material_override = brass_m
		rim.position = Vector3(0.0, -0.12, -0.33); rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		arm.add_child(rim)
		var lens := MeshInstance3D.new()
		var lsm := SphereMesh.new(); lsm.radius = 0.052; lsm.height = 0.05
		lens.mesh = lsm; lens.material_override = _make_mat(Color(1.0, 0.90, 0.65), 0.08, 0.0, Color(1.0, 0.84, 0.48), 3.6)
		lens.position = Vector3(0.0, -0.12, -0.34)
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lens.name = "LampLens"
		arm.add_child(lens)
		if sx < 0.0: _arm_l = arm
		else: _arm_r = arm

	# 7. Real Dual Headlamps (SpotLight3D) + Soft Radial Fade Volumetric Beam Cone!
	_spot_main = SpotLight3D.new()
	_spot_main.position = Vector3(0.0, -0.12, -0.68)
	_spot_main.spot_range = 34.0
	_spot_main.spot_angle = 36.0
	_spot_main.spot_attenuation = 1.05
	_spot_main.shadow_enabled = false
	_hull_root.add_child(_spot_main)
	# Also attach small mirror spots on the arms for close-range scan glow
	_spot_arm_l = SpotLight3D.new(); _spot_arm_l.position = Vector3(-0.34, -0.44, -0.65); _spot_arm_l.spot_range = 14.0; _spot_arm_l.spot_angle = 28.0; _hull_root.add_child(_spot_arm_l)
	_spot_arm_r = SpotLight3D.new(); _spot_arm_r.position = Vector3(0.34, -0.44, -0.65); _spot_arm_r.spot_range = 14.0; _spot_arm_r.spot_angle = 28.0; _hull_root.add_child(_spot_arm_r)

	# Ultra-smooth volumetric light cone shader (strictly NaN-safe across Vulkan/AMD/NVIDIA: never pow(0, e)!)
	var vsh := Shader.new()
	vsh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.88, 0.62, 0.16);
varying float v_t;
void vertex() {
	v_t = clamp((7.0 - VERTEX.y) / 14.0, 0.0, 1.0);
}
void fragment() {
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.001, 1.0);
	float edge = ndv * ndv * smoothstep(0.05, 0.35, ndv);
	float inv_t = clamp(1.0 - v_t, 0.0, 1.0);
	float len_fade = inv_t * inv_t * smoothstep(0.0, 0.12, v_t) * smoothstep(0.0, 0.18, inv_t);
	ALBEDO = beam_color.rgb;
	ALPHA = clamp(beam_color.a * edge * len_fade, 0.0, 0.45);
}
"""
	_vol_cone_mat = ShaderMaterial.new()
	_vol_cone_mat.shader = vsh
	_vol_cone_mat.set_shader_parameter("beam_color", Color(1.0, 0.88, 0.60, 0.18))

	_vol_cone = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22; cm.bottom_radius = 2.85; cm.height = 14.0; cm.radial_segments = 32
	cm.cap_top = false; cm.cap_bottom = false
	_vol_cone.mesh = cm; _vol_cone.material_override = _vol_cone_mat
	_vol_cone.position = Vector3(0.0, -0.32, -7.55)
	_vol_cone.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_vol_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull_root.add_child(_vol_cone)

	# 8. Dynamic Thruster Bubble Wake (STRICTLY soft radial Alpha texture — zero square quads!)
	var wake_tex := _make_soft_radial_tex(Color(0.76, 0.96, 1.0, 1.0), 64)
	var bmat := StandardMaterial3D.new()
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	bmat.albedo_texture = wake_tex
	bmat.vertex_color_use_as_albedo = true
	bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_wake_particles = GPUParticles3D.new()
	_wake_particles.position = Vector3(0.0, 0.0, 1.32)
	_wake_particles.amount = 68; _wake_particles.lifetime = 1.6; _wake_particles.local_coords = false
	_wake_mat = ParticleProcessMaterial.new()
	_wake_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	_wake_mat.emission_ring_radius = 0.19; _wake_mat.emission_ring_inner_radius = 0.05
	_wake_mat.direction = Vector3(0.0, 0.0, 1.0); _wake_mat.spread = 22.0
	_wake_mat.gravity = Vector3(0.0, 0.35, 0.0)
	_wake_mat.initial_velocity_min = 0.45; _wake_mat.initial_velocity_max = 1.45
	_wake_mat.scale_min = 0.32; _wake_mat.scale_max = 0.92
	var wg := Gradient.new()
	wg.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	wg.colors = PackedColorArray([Color(0.65, 0.95, 1.0, 0.72), Color(0.55, 0.88, 1.0, 0.42), Color(0.42, 0.80, 1.0, 0.0)])
	var wgt := GradientTexture1D.new(); wgt.gradient = wg; _wake_mat.color_ramp = wgt
	_wake_particles.process_material = _wake_mat
	var wqm := QuadMesh.new(); wqm.size = Vector2(0.22, 0.22); wqm.material = bmat
	_wake_particles.draw_pass_1 = wqm
	_wake_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull_root.add_child(_wake_particles)

	# Soft bump bubble puff (one-shot on collision slide)
	_bump_particles = GPUParticles3D.new()
	_bump_particles.one_shot = true; _bump_particles.explosiveness = 0.88
	_bump_particles.amount = 18; _bump_particles.lifetime = 0.95; _bump_particles.emitting = false
	var bpm := ParticleProcessMaterial.new()
	bpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; bpm.emission_sphere_radius = 0.35
	bpm.spread = 180.0; bpm.initial_velocity_min = 0.8; bpm.initial_velocity_max = 2.0
	bpm.gravity = Vector3(0.0, 0.55, 0.0); bpm.color_ramp = wgt
	_bump_particles.process_material = bpm
	var bqm := QuadMesh.new(); bqm.size = Vector2(0.18, 0.18); bqm.material = bmat
	_bump_particles.draw_pass_1 = bqm
	_bump_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bump_particles)

	_apply_lamp_visuals()


func _apply_lamp_visuals() -> void:
	var is_blue := (lamp_mode == 1)
	var col := Color(0.24, 0.82, 1.0) if is_blue else Color(1.0, 0.86, 0.56)
	var cone_col := Color(0.20, 0.84, 1.0, 0.50) if is_blue else Color(1.0, 0.88, 0.62, 0.44)
	if _spot_main != null:
		_spot_main.light_color = col
		_spot_main.light_energy = 11.5 if is_blue else 12.0
		_spot_main.spot_angle = 42.0 if is_blue else 34.0
		_spot_main.visible = active
	for s in [_spot_arm_l, _spot_arm_r]:
		if s != null:
			s.light_color = col
			s.light_energy = 4.2
			s.visible = active
	if _vol_cone_mat != null:
		_vol_cone_mat.set_shader_parameter("beam_color", Color(0.20, 0.86, 1.0, 0.24) if is_blue else Color(1.0, 0.88, 0.60, 0.22))
	if _vol_cone != null:
		_vol_cone.visible = active and (not fpv_mode)
	for arm in [_arm_l, _arm_r]:
		if arm != null:
			var lens := arm.get_node_or_null("LampLens") as MeshInstance3D
			if lens != null:
				var lm := lens.material_override as StandardMaterial3D
				if lm != null:
					lm.albedo_color = col
					lm.emission = col
					lm.emission_energy_multiplier = 3.8


# ---------- Soft Fresnel Sonar Pulse Wave ----------

func _build_sonar_fx() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform float alpha_mult : hint_range(0.0, 1.0) = 0.0;
uniform vec4 pulse_color : source_color = vec4(0.24, 0.90, 1.0, 1.0);
void fragment() {
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 3.0);
	float scan = 0.65 + 0.35 * sin(VERTEX.y * 14.0);
	ALBEDO = pulse_color.rgb;
	ALPHA = (rim * 0.85 + 0.05) * scan * alpha_mult;
}
"""
	_sonar_sphere_mat = ShaderMaterial.new()
	_sonar_sphere_mat.shader = sh
	_sonar_sphere_mat.set_shader_parameter("alpha_mult", 0.0)
	_sonar_sphere_mat.set_shader_parameter("pulse_color", Color(0.24, 0.90, 1.0, 1.0))

	_sonar_sphere = MeshInstance3D.new()
	var ssm := SphereMesh.new(); ssm.radius = 1.0; ssm.height = 2.0; ssm.radial_segments = 32; ssm.rings = 16
	_sonar_sphere.mesh = ssm; _sonar_sphere.material_override = _sonar_sphere_mat
	_sonar_sphere.visible = false; _sonar_sphere.top_level = true
	_sonar_sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sonar_sphere)

	_sonar_ring_mat = _make_mat(Color(0.36, 0.96, 1.0, 0.0), 0.1, 0.0, Color(0.24, 0.92, 1.0), 2.8, 0.0)
	_sonar_ring = MeshInstance3D.new()
	var rtm := TorusMesh.new(); rtm.inner_radius = 0.96; rtm.outer_radius = 1.02; rtm.rings = 48
	_sonar_ring.mesh = rtm; _sonar_ring.material_override = _sonar_ring_mat
	_sonar_ring.scale = Vector3(1.0, 0.18, 1.0)
	_sonar_ring.visible = false; _sonar_ring.top_level = true
	_sonar_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sonar_ring)


# ---------- Per-Frame Simulation & Soft-Damped Physics ----------

func step(delta: float, input_enabled: bool, target_lock_world := Vector3.ZERO, has_lock := false) -> void:
	_time += delta
	if sonar_cd > 0.0:
		sonar_cd = maxf(0.0, sonar_cd - delta)
	if _bump_sfx_cd > 0.0:
		_bump_sfx_cd = maxf(0.0, _bump_sfx_cd - delta)

	# Update expanding sonar pulse wave
	if sonar_active_t >= 0.0:
		sonar_active_t += delta
		var u := clampf(sonar_active_t / SONAR_DURATION, 0.0, 1.0)
		var ease_r := lerpf(0.8, SONAR_MAX_R, 1.0 - pow(1.0 - u, 2.2))
		var fade := smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.25, u)
		if _sonar_sphere != null:
			_sonar_sphere.scale = Vector3.ONE * ease_r
			_sonar_sphere_mat.set_shader_parameter("alpha_mult", fade * 0.62)
		if _sonar_ring != null:
			_sonar_ring.scale = Vector3(ease_r, 0.22, ease_r)
			_sonar_ring_mat.albedo_color.a = fade * 0.72
		if u >= 1.0:
			sonar_active_t = -1.0
			if _sonar_sphere != null: _sonar_sphere.visible = false
			if _sonar_ring != null: _sonar_ring.visible = false

	if not active:
		# Parked idle gentle breathing outside North dome glass
		var bob_y := sin(_time * 1.1) * 0.14
		position = DOCK_POS + Vector3(0.0, bob_y, 0.0)
		_hull_root.visible = true
		_hull_root.rotation = Vector3(sin(_time * 0.7) * 0.025, DOCK_YAW, sin(_time * 0.5) * 0.03)
		_prop_angle += delta * 4.5
		if _propeller != null: _propeller.rotation.z = _prop_angle
		if _beacon_mat != null: _beacon_mat.emission_energy_multiplier = 1.6 + 0.9 * sin(_time * 2.6)
		if _thruster_ring_mat != null: _thruster_ring_mat.emission_energy_multiplier = 1.55 + 0.35 * sin(_time * 2.1)
		if _wake_mat != null: _wake_mat.initial_velocity_max = 0.55
		return

	# Active pilot control (relative to camera heading, buttery damped feel!)
	var fwd_h := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var right_h := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	var want_dir := Vector3.ZERO
	var vert := 0.0
	if input_enabled:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): want_dir += fwd_h
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): want_dir -= fwd_h
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): want_dir -= right_h
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): want_dir += right_h
		if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_Q): vert += 1.0
		if Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_C): vert -= 1.0

	var target_vel := Vector3.ZERO
	if want_dir.length_squared() > 0.001:
		target_vel += want_dir.normalized() * 6.8
	target_vel.y += vert * 4.4

	# Functional Hydrothermal Rift Updraft buoyancy!
	_in_updraft = 0.0
	if _expansion != null and _expansion.has_method("sample_thermal_updraft"):
		_in_updraft = float(_expansion.call("sample_thermal_updraft", sub_pos))
		if _in_updraft > 0.05:
			target_vel.y += _in_updraft

	var accel := 4.8 if target_vel.length_squared() > 0.01 else 3.2
	vel = vel.lerp(target_vel, clampf(delta * accel, 0.0, 1.0))

	var raw_next := sub_pos + vel * delta
	var res := _resolve_collisions(raw_next)
	sub_pos = res.pos
	if res.hit and res.push_len > 0.008:
		# Smoothly remove inward velocity component so sliding along glass feels silk-smooth
		var n: Vector3 = res.normal
		var vn := vel.dot(n)
		if vn < 0.0:
			vel -= n * (vn * 1.15)
		if _bump_sfx_cd <= 0.0 and res.push_len > 0.02:
			_bump_sfx_cd = 0.45
			if _bump_particles != null:
				_bump_particles.restart()
				_bump_particles.emitting = true
			if _sfx_on and _wav_bump != null:
				_play(_wav_bump, -13.0, randf_range(0.88, 1.12))
			bumped.emit(sub_pos, res.push_len)

	# Smoothly orient submarine nose toward camera look (in 3P feels natural for aiming headlamp & shutter!)
	yaw = lerp_angle(yaw, cam_yaw, clampf(delta * 5.2, 0.0, 1.0))
	var climb_pitch := clampf(vel.y * 0.055, -0.30, 0.30)
	pitch = lerpf(pitch, cam_pitch * 0.72 + climb_pitch * 0.35, clampf(delta * 5.0, 0.0, 1.0))
	var bank_roll := clampf(-vel.dot(right_h) * 0.042, -0.22, 0.22)

	position = sub_pos
	_hull_root.rotation = Vector3(pitch, yaw, bank_roll)
	_hull_root.visible = not fpv_mode

	# Visual feedback: thruster glow, prop spin, bubble wake, articulated lamp arms & iris pupil!
	var spd := vel.length()
	_throttle_visual = lerpf(_throttle_visual, clampf(spd / 6.8, 0.0, 1.0), clampf(delta * 6.0, 0.0, 1.0))
	_prop_angle += delta * lerpf(6.5, 34.0, _throttle_visual)
	if _propeller != null: _propeller.rotation.z = _prop_angle
	if _thruster_ring_mat != null:
		_thruster_ring_mat.emission_energy_multiplier = lerpf(1.7, 4.6, _throttle_visual)
	if _beacon_mat != null:
		_beacon_mat.emission_energy_multiplier = 1.8 + 1.0 * sin(_time * 3.0)
	if _wake_mat != null:
		_wake_mat.initial_velocity_min = lerpf(0.28, 1.2, _throttle_visual)
		_wake_mat.initial_velocity_max = lerpf(0.75, 2.8, _throttle_visual)
	if _pod_l != null and _pod_r != null:
		var pod_tilt := clampf(-vel.y * 0.12, -0.45, 0.45)
		_pod_l.rotation.x = pod_tilt; _pod_r.rotation.x = pod_tilt
	if _arm_l != null and _arm_r != null:
		var scan_s := sin(_time * 1.4) * 0.07
		var arm_p := clampf(cam_pitch * 0.25, -0.25, 0.25)
		_arm_l.rotation = Vector3(arm_p + scan_s * 0.5, 0.08 + scan_s, 0.0)
		_arm_r.rotation = Vector3(arm_p - scan_s * 0.5, -0.08 - scan_s, 0.0)
	if _iris_pupil != null and has_lock:
		var local_t := _hull_root.to_local(target_lock_world)
		_iris_pupil.position = Vector3(clampf(local_t.x * 0.015, -0.04, 0.04), 0.04 + clampf(local_t.y * 0.015, -0.04, 0.04), -0.55)
	elif _iris_pupil != null:
		_iris_pupil.position = _iris_pupil.position.lerp(Vector3(0.0, 0.04, -0.55), clampf(delta * 5.0, 0.0, 1.0))

	if _spot_main != null: _spot_main.visible = true
	if _vol_cone != null: _vol_cone.visible = not fpv_mode
	for s in [_spot_arm_l, _spot_arm_r]:
		if s != null: s.visible = true

	_update_camera(delta)


func _update_camera(delta: float) -> void:
	if _cam == null:
		return
	if fpv_mode:
		_cam.fov = lerpf(_cam.fov, fpv_fov, clampf(delta * 9.0, 0.0, 1.0))
		var fwd := get_forward()
		var eye := sub_pos + fwd * 0.52 + Vector3(0.0, 0.06, 0.0)
		_cam.position = eye
		_cam.rotation = Vector3(cam_pitch, cam_yaw, 0.0)
		return

	_cam.fov = lerpf(_cam.fov, lerpf(56.0, 62.0, _throttle_visual), clampf(delta * 6.0, 0.0, 1.0))
	var back := Vector3(sin(cam_yaw) * cos(cam_pitch), -sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch))
	var desired := sub_pos + back * cam_dist + Vector3(0.0, 0.85, 0.0)
	# Keep camera outside glass dome & above seabed sand!
	var cam_res := _resolve_collisions(desired, 0.25)
	desired = cam_res.pos
	desired.y = maxf(desired.y, SEABED_Y + 0.45)

	var look_pt := sub_pos + Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw)) * 0.85 + Vector3(0.0, 0.14, 0.0)
	if _cam_snap:
		_smooth_cam_pos = desired
		_smooth_look = look_pt
		_cam_snap = false
	else:
		_smooth_cam_pos = _smooth_cam_pos.lerp(desired, clampf(delta * 7.8, 0.0, 1.0))
		_smooth_look = _smooth_look.lerp(look_pt, clampf(delta * 10.5, 0.0, 1.0))
	_cam.position = _smooth_cam_pos
	_cam.look_at(_smooth_look, Vector3.UP)


# ---------- Robust Anti-Clipping Collision Solver ----------

func _resolve_collisions(p_in: Vector3, pad := SUB_RADIUS) -> Dictionary:
	var p := p_in
	var hit := false
	var max_push := 0.0
	var last_n := Vector3.UP

	# 1. Basin outer wall & vertical surface/seabed bounds
	var r2 := Vector2(p.x, p.z).length()
	if r2 > MAX_BASIN_R:
		var cl := Vector2(p.x, p.z).normalized() * MAX_BASIN_R
		max_push = maxf(max_push, r2 - MAX_BASIN_R)
		last_n = Vector3(-cl.x, 0.0, -cl.y).normalized()
		p.x = cl.x; p.z = cl.y; hit = true
	if p.y < SEABED_Y + pad + 0.12:
		max_push = maxf(max_push, (SEABED_Y + pad + 0.12) - p.y)
		p.y = SEABED_Y + pad + 0.12; last_n = Vector3.UP; hit = true
	if p.y > MAX_DEPTH_Y:
		max_push = maxf(max_push, p.y - MAX_DEPTH_Y)
		p.y = MAX_DEPTH_Y; last_n = Vector3.DOWN; hit = true

	# 2. Central Glass Conservatory Drum + Oblate Ellipsoid Dome
	var dome_r := HALL_R + pad + 0.20
	var d_xz := Vector2(p.x, p.z).length()
	if p.y <= DRUM_H + 0.15:
		if d_xz < dome_r:
			var n2 := Vector2(p.x, p.z) / maxf(d_xz, 0.001)
			max_push = maxf(max_push, dome_r - d_xz)
			p.x = n2.x * dome_r; p.z = n2.y * dome_r
			last_n = Vector3(n2.x, 0.0, n2.y); hit = true
	else:
		var a := dome_r
		var b := HALL_R * DOME_SCALE_Y + pad + 0.20
		var dy := p.y - DRUM_H
		var val := (d_xz / a) * (d_xz / a) + (dy / b) * (dy / b)
		if val < 1.0:
			var s := 1.0 / maxf(sqrt(val), 0.001)
			var np := Vector3(p.x * s, DRUM_H + dy * s, p.z * s)
			max_push = maxf(max_push, np.distance_to(p))
			last_n = (np - p).normalized()
			p = np; hit = true

	# 3. South Entry Glass Tunnel (x ∈ [-2.55, 2.55], z ∈ [10.6, 19.1], y ∈ [-1.5, 4.15])
	var t_min := Vector3(-2.55 - pad, -1.6, 10.6 - pad)
	var t_max := Vector3(2.55 + pad, 4.15 + pad, 19.1 + pad)
	if p.x > t_min.x and p.x < t_max.x and p.y > t_min.y and p.y < t_max.y and p.z > t_min.z and p.z < t_max.z:
		var d_left := p.x - t_min.x
		var d_right := t_max.x - p.x
		var d_top := t_max.y - p.y
		var d_south := t_max.z - p.z
		var m := minf(minf(d_left, d_right), minf(d_top, d_south))
		max_push = maxf(max_push, m)
		if m == d_top:
			p.y = t_max.y; last_n = Vector3.UP
		elif m == d_left:
			p.x = t_min.x; last_n = Vector3.LEFT
		elif m == d_right:
			p.x = t_max.x; last_n = Vector3.RIGHT
		else:
			p.z = t_max.z; last_n = Vector3.BACK
		hit = true

	# 4. World Props from AbyssOceanExpansion (oriented boxes, cylinders/masts, basalt boulders)
	if _expansion != null:
		for bx in _expansion.solid_boxes:
			var node: Node3D = bx["node"]
			if not is_instance_valid(node): continue
			var xf := node.global_transform
			var local_p := xf.affine_inverse() * p
			var h: Vector3 = bx["half"]
			var pad_h := h + Vector3.ONE * pad
			if absf(local_p.x) < pad_h.x and absf(local_p.y) < pad_h.y and absf(local_p.z) < pad_h.z:
				var dx := pad_h.x - absf(local_p.x)
				var dy2 := pad_h.y - absf(local_p.y)
				var dz := pad_h.z - absf(local_p.z)
				var mp := minf(minf(dx, dy2), dz)
				var ln := Vector3.ZERO
				if mp == dx:
					local_p.x = signf(local_p.x if local_p.x != 0.0 else 1.0) * pad_h.x
					ln = Vector3(signf(local_p.x), 0.0, 0.0)
				elif mp == dy2:
					local_p.y = signf(local_p.y if local_p.y != 0.0 else 1.0) * pad_h.y
					ln = Vector3(0.0, signf(local_p.y), 0.0)
				else:
					local_p.z = signf(local_p.z if local_p.z != 0.0 else 1.0) * pad_h.z
					ln = Vector3(0.0, 0.0, signf(local_p.z))
				p = xf * local_p
				last_n = (xf.basis * ln).normalized()
				max_push = maxf(max_push, mp); hit = true

		for cy in _expansion.solid_cyls:
			var node: Node3D = cy["node"]
			if not is_instance_valid(node): continue
			var a_w := node.global_transform * (cy["p0"] as Vector3)
			var b_w := node.global_transform * (cy["p1"] as Vector3)
			var ab := b_w - a_w
			var t := clampf((p - a_w).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var q := a_w + ab * t
			var diff := p - q
			var min_d := float(cy["r"]) + pad
			var dist := diff.length()
			if dist < min_d:
				var nn := (diff / dist) if dist > 0.001 else Vector3.UP
				max_push = maxf(max_push, min_d - dist)
				p = q + nn * min_d; last_n = nn; hit = true

		for el in _expansion.solid_ellipsoids:
			var cp: Vector3 = el["pos"]
			var rad: Vector3 = el["radii"]
			var er := Vector3(rad.x + pad, rad.y + pad, rad.z + pad)
			var rel := (p - cp)
			var nr := Vector3(rel.x / maxf(er.x, 0.1), rel.y / maxf(er.y, 0.1), rel.z / maxf(er.z, 0.1))
			var l := nr.length()
			if l < 1.0:
				var push_dir := (nr / maxf(l, 0.001))
				var np := cp + Vector3(push_dir.x * er.x, push_dir.y * er.y, push_dir.z * er.z)
				max_push = maxf(max_push, np.distance_to(p))
				last_n = (np - cp).normalized()
				p = np; hit = true

	# Final vertical & basin safety clamp so boulder pushes can never drive sub beneath the seabed!
	if p.y < SEABED_Y + pad + 0.12:
		p.y = SEABED_Y + pad + 0.12; last_n = Vector3.UP; hit = true
	if p.y > MAX_DEPTH_Y:
		p.y = MAX_DEPTH_Y; last_n = Vector3.DOWN; hit = true

	return {"pos": p, "hit": hit, "push_len": max_push, "normal": last_n}


# ---------- Submarine SFX ----------

func _build_audio() -> void:
	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)
	_wav_sonar = _bake_sonar_wav()
	_wav_lamp = _bake_lamp_wav()
	_wav_bump = _bake_bump_wav()
	_wav_launch = _bake_launch_wav()


func _bake_wav(samples: PackedFloat32Array, sr: int) -> AudioStreamWAV:
	var d := PackedByteArray(); d.resize(samples.size() * 2)
	for i in range(samples.size()):
		var iv := int(clampf(samples[i], -0.95, 0.95) * 32767.0)
		d[i * 2] = iv & 0xFF; d[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = d
	return w


func _bake_sonar_wav() -> AudioStreamWAV:
	# Soft glassy crystalline underwater ping (gentle, serene, never piercing!)
	var sr := 22050; var dur := 1.8; var n := int(sr * dur); var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var env := minf(t / 0.018, 1.0) * exp(-t * 2.6)
		var ping := (sin(t * TAU * 740.0) * 0.56 + sin(t * TAU * 1110.0) * 0.22) * env
		var echo := 0.0
		if t > 0.34:
			var t2 := t - 0.34
			echo = sin(t2 * TAU * 736.0) * minf(t2 / 0.02, 1.0) * exp(-t2 * 3.1) * 0.20
		buf[i] = (ping + echo) * 0.42
	return _bake_wav(buf, sr)


func _bake_lamp_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 0.16); var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		buf[i] = sin(t * TAU * lerpf(520.0, 820.0, t / 0.16)) * exp(-t * 26.0) * 0.35
	return _bake_wav(buf, sr)


func _bake_bump_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 0.28); var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		buf[i] = sin(t * TAU * lerpf(135.0, 68.0, t / 0.28)) * exp(-t * 14.0) * 0.44
	return _bake_wav(buf, sr)


func _bake_launch_wav() -> AudioStreamWAV:
	var sr := 22050; var n := int(sr * 0.65); var buf := PackedFloat32Array(); buf.resize(n)
	for i in range(n):
		var t := float(i) / float(sr)
		var env := smoothstep(0.0, 0.08, t) * exp(-t * 3.6)
		buf[i] = (sin(t * TAU * lerpf(210.0, 440.0, t / 0.65)) * 0.38 + sin(t * TAU * 660.0) * exp(-t * 6.0) * 0.18) * env
	return _bake_wav(buf, sr)


func _play(wav: AudioStreamWAV, vol_db := -8.0, pitch_s := 1.0) -> void:
	if _audio_player != null and wav != null:
		_audio_player.stream = wav; _audio_player.volume_db = vol_db; _audio_player.pitch_scale = pitch_s; _audio_player.play()
