class_name SandWalker
extends Node3D

# Desert & Glass-Temple explorer + Electric-Boost Sandboarder controller for 《琉璃沙海 · 镜面光柱神殿》.
# Reuses existing SVL protagonist GLBs (luna / skyler / velvet, Tab to switch),
# 10-point Catmull-Rom gait, zero camera stride bob (get_stride_bob() == 0.0), plus:
# - Sculpted Bronze-and-Turquoise-Glass Electric Hover-Sandboard w/ twin rear ion thrusters
# - Electric Turbo Acceleration (Shift while sandboarding!) w/ futuristic turbine hum audio
# - Multi-layer soft-radial Particle Drift-Tail (golden sand rooster-tail + cyan plasma jet + electric sparks!)
# - 3-point terrain-hugging hover clearance so board tips & boots NEVER clip into curved dunes!

signal char_changed(char_id: String)

const CHAR_ORDER := ["luna", "skyler", "velvet"]
const CHAR_SPECS := {
	"luna": {"name": "Luna 露娜", "glb": "res://assets/models/chars/luna.glb", "height": 1.67},
	"skyler": {"name": "Skyler 斯凯勒", "glb": "res://assets/models/chars/skyler.glb", "height": 1.71},
	"velvet": {"name": "Velvet 薇薇特", "glb": "res://assets/models/chars/velvet.glb", "height": 1.65},
}

const WALK_SPEED := 3.40
const RUN_SPEED := 6.80
const JUMP_VEL := 6.20
const GRAVITY := 15.5
const BODY_RADIUS := 0.36

const WALK_HIP_DEG := [24.0, 18.0, 8.0, -2.0, -10.0, -14.0, -4.0, 14.0, 26.0, 25.0]
const WALK_KNEE_DEG := [3.0, 18.0, 10.0, 3.0, 2.0, 16.0, 40.0, 58.0, 34.0, 8.0]
const WALK_ANKLE_DEG := [0.0, 4.0, -4.0, -8.0, -10.0, 12.0, 18.0, 5.0, -2.0, -1.0]
const WALK_ARM_DEG := [-18.0, -20.0, -12.0, -2.0, 8.0, 18.0, 22.0, 16.0, 4.0, -10.0]
const WALK_ELBOW_DEG := [10.0, 8.0, 14.0, 22.0, 28.0, 34.0, 34.0, 26.0, 18.0, 12.0]

const RUN_HIP_DEG := [28.0, 16.0, 0.0, -14.0, -19.0, -4.0, 24.0, 44.0, 42.0, 34.0]
const RUN_KNEE_DEG := [18.0, 40.0, 32.0, 16.0, 30.0, 68.0, 104.0, 96.0, 52.0, 22.0]
const RUN_ANKLE_DEG := [4.0, -12.0, -18.0, -8.0, 22.0, 14.0, 4.0, -4.0, -6.0, -2.0]
const RUN_ARM_DEG := [-24.0, -28.0, -16.0, 4.0, 22.0, 34.0, 32.0, 18.0, -2.0, -14.0]
const RUN_ELBOW_DEG := [76.0, 74.0, 80.0, 86.0, 92.0, 94.0, 92.0, 86.0, 80.0, 78.0]

var active_id := "luna"
var rigs: Dictionary = {}
var anims: Dictionary = {}
var skels: Dictionary = {}
var bone_maps: Dictionary = {}

var world_pos := Vector3(0.0, 2.0, 24.4)
var vel := Vector3.ZERO
var vy := 0.0
var grounded := true
var facing_yaw := PI

var is_sandboarding := false
var board_carve := 0.0
var board_pitch := 0.0
var board_drift_slip := 0.0
var board_boost_ratio := 0.0
var carrying_color_key := ""

var _stride_phase := 0.0
var _walk_w := 0.0
var _run_w := 0.0
var _turn_bank := 0.0
var _land_dip := 0.0
var _first_person := false
var _surface_kind := "sand"
var _sfx_enabled := true

var _board_root: Node3D
var _board_glow_mat: StandardMaterial3D
var _thruster_mat: StandardMaterial3D
var _thruster_flames: Array[MeshInstance3D] = []
var _thruster_light: OmniLight3D
var _carry_root: Node3D
var _carry_glass_mat: StandardMaterial3D
var _contact_shadow: MeshInstance3D

# Soft-radial multi-layer particle emitters (ZERO square quads!)
var _sand_spray: GPUParticles3D
var _spray_mat: ParticleProcessMaterial
var _water_spray: GPUParticles3D
var _water_spray_mat: ParticleProcessMaterial
var _splash_burst: GPUParticles3D
var _boost_plume: GPUParticles3D
var _boost_mat: ParticleProcessMaterial
var _drift_sparks: GPUParticles3D
var _spark_mat: ParticleProcessMaterial
var _on_water := false

var _step_player: AudioStreamPlayer
var _carve_player: AudioStreamPlayer
var _water_skim_player: AudioStreamPlayer
var _motor_player: AudioStreamPlayer
var _boost_sfx_player: AudioStreamPlayer
var _splash_player: AudioStreamPlayer
var _last_splash_msec := -1000
var _last_boost_sfx_msec := -1000
var _was_boosting := false
var _wav_sand: AudioStreamWAV
var _wav_stone: AudioStreamWAV
var _wav_water_step: AudioStreamWAV
var _wav_carve: AudioStreamWAV
var _wav_water_skim: AudioStreamWAV
var _wav_water_splash: AudioStreamWAV
var _wav_motor: AudioStreamWAV
var _wav_boost_ignite: AudioStreamWAV
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for id in CHAR_ORDER:
		var sp: Dictionary = CHAR_SPECS[id]
		var loaded := _load_pbr_character(String(sp["glb"]), float(sp["height"]))
		var root_node := loaded["root"] as Node3D
		root_node.visible = (id == active_id)
		add_child(root_node)
		rigs[id] = root_node
		var ap := loaded["anim"] as AnimationPlayer
		anims[id] = ap
		if ap != null:
			ap.stop()
		var sk := loaded["skeleton"] as Skeleton3D
		skels[id] = sk
		bone_maps[id] = _build_bone_map(sk)
		_apply_locomotion_pose(id, 1.0, 0.0, 0.0, 0.0, 0.0)

	_build_contact_shadow()
	_build_sandboard_mesh()
	_build_carry_prism()
	_build_sand_and_drift_particles()
	_init_audio()
	position = world_pos


func _make_mat(col: Color, rough := 0.42, metal := 0.0, emit_col := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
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


func _make_radial_tex(c_in: Color, c_mid: Color, c_out: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.40, 1.0])
	grad.colors = PackedColorArray([c_in, c_mid, c_out])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.98, 0.5)
	gt.width = 64
	gt.height = 64
	return gt


func _build_contact_shadow() -> void:
	var gt := _make_radial_tex(Color(0.18, 0.10, 0.04, 0.42), Color(0.18, 0.10, 0.04, 0.18), Color(0.18, 0.10, 0.04, 0.0))
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = gt
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_contact_shadow = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.88, 0.88)
	_contact_shadow.mesh = qm
	_contact_shadow.material_override = sm
	_contact_shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_contact_shadow.position = Vector3(0.0, 0.025, 0.0)
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)


func _build_sandboard_mesh() -> void:
	# Sculpted Bronze-Glass Solar-Electric Hover-Sandboard w/ twin rear ion thrusters!
	_board_root = Node3D.new()
	_board_root.visible = false
	add_child(_board_root)

	var bronze_m := _make_mat(Color(0.76, 0.56, 0.24), 0.24, 0.88)
	var gold_m := _make_mat(Color(0.96, 0.80, 0.36), 0.20, 0.92)
	var dark_m := _make_mat(Color(0.16, 0.14, 0.12), 0.45, 0.65)
	_board_glow_mat = _make_mat(Color(0.16, 0.82, 0.92), 0.10, 0.16, Color(0.18, 0.92, 1.0), 1.6, 0.92)
	_thruster_mat = StandardMaterial3D.new()
	_thruster_mat.albedo_color = Color(0.55, 0.98, 1.0, 0.88)
	_thruster_mat.emission_enabled = true
	_thruster_mat.emission = Color(0.16, 0.92, 1.0)
	_thruster_mat.emission_energy_multiplier = 3.8
	_thruster_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_thruster_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_thruster_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	# Main bronze-rimmed board deck (local y=0.05..0.09)
	var deck := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.38, 0.036, 1.56)
	deck.mesh = bm
	deck.material_override = bronze_m
	deck.position = Vector3(0.0, 0.052, 0.0)
	_board_root.add_child(deck)

	# Luminous cyan-glass electric energy core spine
	var inlay := MeshInstance3D.new()
	var ibm := BoxMesh.new()
	ibm.size = Vector3(0.20, 0.042, 1.24)
	inlay.mesh = ibm
	inlay.material_override = _board_glow_mat
	inlay.position = Vector3(0.0, 0.054, 0.0)
	_board_root.add_child(inlay)

	# Swept upturned nose (+Z) & sculpted tail (-Z)
	for ez in [-0.84, 0.84]:
		var tip := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08 if ez > 0.0 else 0.14
		cm.bottom_radius = 0.19
		cm.height = 0.030
		cm.radial_segments = 14
		tip.mesh = cm
		tip.material_override = gold_m
		tip.position = Vector3(0.0, 0.092, ez)
		tip.rotation_degrees = Vector3(-24.0 if ez < 0.0 else 28.0, 0.0, 0.0)
		_board_root.add_child(tip)

	# Side gold edge rails
	for sx in [-0.19, 0.19]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.032, 0.048, 1.38)
		rail.mesh = rm
		rail.material_override = gold_m
		rail.position = Vector3(sx, 0.058, 0.0)
		_board_root.add_child(rail)

	# Twin rear bronze-and-ion electric turbine pods + animated exhaust cones!
	for sx in [-0.14, 0.14]:
		var pod := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.055; pm.bottom_radius = 0.068; pm.height = 0.34; pm.radial_segments = 12
		pod.mesh = pm; pod.material_override = dark_m
		pod.position = Vector3(sx, 0.072, -0.68)
		pod.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_board_root.add_child(pod)

		var ring := MeshInstance3D.new()
		var rtm := TorusMesh.new(); rtm.inner_radius = 0.052; rtm.outer_radius = 0.068; rtm.rings = 14
		ring.mesh = rtm; ring.material_override = _board_glow_mat
		ring.position = Vector3(sx, 0.072, -0.85)
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_board_root.add_child(ring)

		var flame := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.01; fm.bottom_radius = 0.058; fm.height = 0.65; fm.radial_segments = 10
		flame.mesh = fm; flame.material_override = _thruster_mat
		flame.position = Vector3(sx, 0.072, -1.18)
		flame.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visible = false
		_board_root.add_child(flame)
		_thruster_flames.append(flame)

	# Subtle electric cyan under-board thruster light
	_thruster_light = OmniLight3D.new()
	_thruster_light.position = Vector3(0.0, 0.12, -0.95)
	_thruster_light.light_color = Color(0.24, 0.92, 1.0)
	_thruster_light.light_energy = 0.0
	_thruster_light.omni_range = 5.5
	_board_root.add_child(_thruster_light)

	# Twin bindings aligned flush on top of deck
	for bz in [-0.26, 0.24]:
		var bnd := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(0.26, 0.036, 0.12)
		bnd.mesh = bbm
		bnd.material_override = dark_m
		bnd.position = Vector3(0.0, 0.082, bz)
		_board_root.add_child(bnd)


func _build_carry_prism() -> void:
	_carry_root = Node3D.new()
	_carry_root.visible = false
	_carry_root.position = Vector3(0.0, 1.02, 0.56)
	add_child(_carry_root)
	_carry_glass_mat = _make_mat(Color(0.22, 0.64, 1.0), 0.12, 0.10, Color(0.22, 0.64, 1.0), 1.6, 0.84)
	var slab := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.46, 0.52, 0.12)
	slab.mesh = sb
	slab.material_override = _carry_glass_mat
	_carry_root.add_child(slab)
	var bronze_m := _make_mat(Color(0.76, 0.56, 0.24), 0.28, 0.86)
	for sx in [-0.26, 0.26]:
		var bar := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(0.06, 0.58, 0.16)
		bar.mesh = bb
		bar.material_override = bronze_m
		bar.position = Vector3(sx, 0.0, 0.0)
		_carry_root.add_child(bar)


func _build_sand_and_drift_particles() -> void:
	# 1. Rooster-Tail Golden Sand Drift Spray (dense lateral plumes when carving/drifting!)
	var sand_gt := _make_radial_tex(Color(1.0, 0.88, 0.58, 0.78), Color(0.92, 0.72, 0.40, 0.38), Color(0.86, 0.64, 0.34, 0.0))
	var sand_draw := StandardMaterial3D.new()
	sand_draw.albedo_texture = sand_gt
	sand_draw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sand_draw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sand_draw.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sand_draw.vertex_color_use_as_albedo = true
	var sq := QuadMesh.new(); sq.size = Vector2(0.76, 0.76); sq.material = sand_draw

	_spray_mat = ParticleProcessMaterial.new()
	_spray_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_spray_mat.emission_box_extents = Vector3(0.28, 0.08, 0.48)
	_spray_mat.direction = Vector3(0.0, 0.58, -1.0)
	_spray_mat.spread = 32.0
	_spray_mat.initial_velocity_min = 2.0
	_spray_mat.initial_velocity_max = 5.4
	_spray_mat.gravity = Vector3(0.0, -3.4, 0.0)
	_spray_mat.scale_min = 0.75
	_spray_mat.scale_max = 1.85
	_spray_mat.color = Color(1.0, 0.88, 0.62, 0.92)

	_sand_spray = GPUParticles3D.new()
	_sand_spray.amount = 72
	_sand_spray.lifetime = 0.72
	_sand_spray.local_coords = false
	_sand_spray.emitting = false
	_sand_spray.process_material = _spray_mat
	_sand_spray.draw_pass_1 = sq
	_sand_spray.position = Vector3(0.0, 0.14, 0.0)
	_sand_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sand_spray)

	# 2. Electric-Cyan Ionic Turbo Jet Plume (from rear twin thrusters during Shift Boost!)
	var boost_gt := _make_radial_tex(Color(0.88, 1.0, 1.0, 0.96), Color(0.18, 0.90, 1.0, 0.58), Color(0.10, 0.52, 1.0, 0.0))
	var boost_draw := StandardMaterial3D.new()
	boost_draw.albedo_texture = boost_gt
	boost_draw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	boost_draw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	boost_draw.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	boost_draw.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	boost_draw.vertex_color_use_as_albedo = true
	var bq := QuadMesh.new(); bq.size = Vector2(0.54, 0.54); bq.material = boost_draw

	_boost_mat = ParticleProcessMaterial.new()
	_boost_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	_boost_mat.emission_sphere_radius = 0.16
	_boost_mat.direction = Vector3(0.0, 0.12, -1.0)
	_boost_mat.spread = 16.0
	_boost_mat.initial_velocity_min = 4.5
	_boost_mat.initial_velocity_max = 9.5
	_boost_mat.gravity = Vector3(0.0, 0.4, 0.0)
	_boost_mat.scale_min = 0.60
	_boost_mat.scale_max = 1.45
	_boost_mat.color = Color(0.32, 0.96, 1.0, 0.95)

	_boost_plume = GPUParticles3D.new()
	_boost_plume.amount = 64
	_boost_plume.lifetime = 0.42
	_boost_plume.local_coords = false
	_boost_plume.emitting = false
	_boost_plume.process_material = _boost_mat
	_boost_plume.draw_pass_1 = bq
	_boost_plume.position = Vector3(0.0, 0.16, 0.0)
	_boost_plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_boost_plume)

	# 3. High-Voltage Drift Tail Arc Sparks (whipping sideways out of the carving fishtail!)
	var spk_gt := _make_radial_tex(Color(1.0, 0.98, 0.78, 1.0), Color(0.36, 0.96, 1.0, 0.65), Color(0.18, 0.72, 1.0, 0.0))
	var spk_draw := StandardMaterial3D.new()
	spk_draw.albedo_texture = spk_gt
	spk_draw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spk_draw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spk_draw.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spk_draw.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spk_draw.vertex_color_use_as_albedo = true
	var pq := QuadMesh.new(); pq.size = Vector2(0.26, 0.26); pq.material = spk_draw

	_spark_mat = ParticleProcessMaterial.new()
	_spark_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_spark_mat.emission_box_extents = Vector3(0.24, 0.06, 0.36)
	_spark_mat.direction = Vector3(1.0, 0.55, -0.8)
	_spark_mat.spread = 34.0
	_spark_mat.initial_velocity_min = 3.5
	_spark_mat.initial_velocity_max = 8.2
	_spark_mat.gravity = Vector3(0.0, -5.0, 0.0)
	_spark_mat.scale_min = 0.55
	_spark_mat.scale_max = 1.35
	_spark_mat.color = Color(0.75, 0.98, 1.0, 1.0)

	_drift_sparks = GPUParticles3D.new()
	_drift_sparks.amount = 56
	_drift_sparks.lifetime = 0.48
	_drift_sparks.local_coords = false
	_drift_sparks.emitting = false
	_drift_sparks.process_material = _spark_mat
	_drift_sparks.draw_pass_1 = pq
	_drift_sparks.position = Vector3(0.0, 0.16, 0.0)
	_drift_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drift_sparks)

	# 4. Sparkling White-Aqua Hydrofoil Water Spray (replaces orange sand dust when skimming lakes!)
	var w_gt := _make_radial_tex(Color(0.96, 1.0, 1.0, 0.92), Color(0.42, 0.92, 1.0, 0.56), Color(0.22, 0.78, 0.96, 0.0))
	var w_draw := StandardMaterial3D.new()
	w_draw.albedo_texture = w_gt
	w_draw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	w_draw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	w_draw.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	w_draw.vertex_color_use_as_albedo = true
	var wq := QuadMesh.new(); wq.size = Vector2(0.58, 0.58); wq.material = w_draw

	_water_spray_mat = ParticleProcessMaterial.new()
	_water_spray_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_water_spray_mat.emission_box_extents = Vector3(0.32, 0.06, 0.52)
	_water_spray_mat.direction = Vector3(0.0, 0.72, -1.0)
	_water_spray_mat.spread = 38.0
	_water_spray_mat.initial_velocity_min = 2.6
	_water_spray_mat.initial_velocity_max = 6.8
	_water_spray_mat.gravity = Vector3(0.0, -7.8, 0.0)
	_water_spray_mat.scale_min = 0.55
	_water_spray_mat.scale_max = 1.45
	_water_spray_mat.color = Color(0.92, 0.99, 1.0, 0.92)

	_water_spray = GPUParticles3D.new()
	_water_spray.amount = 88
	_water_spray.lifetime = 0.62
	_water_spray.local_coords = false
	_water_spray.emitting = false
	_water_spray.process_material = _water_spray_mat
	_water_spray.draw_pass_1 = wq
	_water_spray.position = Vector3(0.0, 0.14, 0.0)
	_water_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water_spray)

	# 5. One-shot Splash Entry Burst (fires when plunging or landing into water!)
	var sp_mat := ParticleProcessMaterial.new()
	sp_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	sp_mat.emission_sphere_radius = 0.35
	sp_mat.direction = Vector3(0.0, 1.0, 0.0)
	sp_mat.spread = 68.0
	sp_mat.initial_velocity_min = 3.2
	sp_mat.initial_velocity_max = 6.8
	sp_mat.gravity = Vector3(0.0, -9.8, 0.0)
	sp_mat.scale_min = 0.60
	sp_mat.scale_max = 1.35
	sp_mat.color = Color(0.94, 0.99, 1.0, 0.96)
	_splash_burst = GPUParticles3D.new()
	_splash_burst.amount = 36
	_splash_burst.lifetime = 0.68
	_splash_burst.one_shot = true
	_splash_burst.explosiveness = 0.92
	_splash_burst.local_coords = false
	_splash_burst.emitting = false
	_splash_burst.process_material = sp_mat
	_splash_burst.draw_pass_1 = wq
	_splash_burst.position = Vector3(0.0, 0.16, 0.0)
	_splash_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_splash_burst)


func _load_pbr_character(res_path: String, target_height: float) -> Dictionary:
	var wrapper := Node3D.new()
	var packed: Resource = ResourceLoader.load(res_path)
	if packed == null or not (packed is PackedScene):
		return {"root": wrapper, "anim": null, "skeleton": null}
	var mr := (packed as PackedScene).instantiate() as Node3D
	wrapper.add_child(mr)
	var aabb := GlbHelper._compute_local_aabb(mr)
	if aabb.size.y > 0.001:
		var sf := target_height / aabb.size.y
		mr.scale = Vector3.ONE * sf
		mr.position.y = -aabb.position.y * sf
	_tune_pbr_recursive(mr)
	return {"root": wrapper, "anim": GlbHelper._find_animation_player(mr), "skeleton": GlbHelper._find_skeleton(mr)}


func _tune_pbr_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.material_overlay = null
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var src := mi.get_active_material(s) as StandardMaterial3D
				if src != null:
					var d := src.duplicate() as StandardMaterial3D
					d.next_pass = null
					d.emission_enabled = false
					d.metallic = minf(d.metallic, 0.14)
					d.roughness = maxf(d.roughness, 0.68) if d.roughness_texture == null else 0.82
					d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mi.set_surface_override_material(s, d)
	for ch in node.get_children():
		_tune_pbr_recursive(ch)


func _build_bone_map(sk: Skeleton3D) -> Dictionary:
	var m: Dictionary = {}
	if sk == null:
		return m
	for bn in ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]:
		var i := sk.find_bone(bn)
		if i >= 0:
			m[bn] = i
	return m


func _set_bone(sk: Skeleton3D, bmap: Dictionary, bn: String, euler: Vector3, blend: float) -> void:
	if not bmap.has(bn):
		return
	var i := int(bmap[bn])
	sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(Quaternion.from_euler(euler), blend))


func set_character(char_id: String) -> void:
	if not CHAR_SPECS.has(char_id):
		return
	active_id = char_id
	_sync_visibility()
	var ap := anims.get(active_id) as AnimationPlayer
	if ap != null:
		ap.stop()
	_apply_locomotion_pose(active_id, 1.0, _walk_w, _run_w, _turn_bank, _land_dip)
	char_changed.emit(active_id)


func cycle_character() -> void:
	set_character(CHAR_ORDER[(CHAR_ORDER.find(active_id) + 1) % CHAR_ORDER.size()])


func set_first_person(enabled: bool) -> void:
	_first_person = enabled
	_sync_visibility()


func set_sfx_enabled(e: bool) -> void:
	_sfx_enabled = e
	if not e:
		if _carve_player != null:
			_carve_player.stop()
		if _water_skim_player != null:
			_water_skim_player.stop()
		if _motor_player != null:
			_motor_player.stop()
		if _boost_sfx_player != null:
			_boost_sfx_player.stop()


func set_carrying_filter(color_key: String, col := Color.WHITE) -> void:
	carrying_color_key = color_key
	if _carry_glass_mat != null and color_key != "":
		_carry_glass_mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
		_carry_glass_mat.emission = col
	_sync_visibility()


func set_sandboarding(enabled: bool) -> void:
	is_sandboarding = enabled
	_sync_visibility()
	if not enabled:
		board_drift_slip = 0.0
		board_boost_ratio = 0.0
		_was_boosting = false
		if _carve_player != null:
			_carve_player.stop()
		if _water_skim_player != null:
			_water_skim_player.stop()
		if _motor_player != null:
			_motor_player.stop()
		if _boost_sfx_player != null:
			_boost_sfx_player.stop()
		if _sand_spray != null:
			_sand_spray.emitting = false
		if _water_spray != null:
			_water_spray.emitting = false
		if _boost_plume != null:
			_boost_plume.emitting = false
		if _drift_sparks != null:
			_drift_sparks.emitting = false
		if _thruster_light != null:
			_thruster_light.light_energy = 0.0
		for fl in _thruster_flames:
			fl.visible = false


func play_water_splash(strength := 1.0) -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_splash_msec < 280:
		return
	_last_splash_msec = now_ms
	if _splash_burst != null:
		_splash_burst.restart()
		_splash_burst.emitting = true
	if _sfx_enabled and _splash_player != null:
		_splash_player.stream = _wav_water_splash
		_splash_player.pitch_scale = _rng.randf_range(0.90, 1.08)
		_splash_player.volume_db = lerpf(-16.5, -8.5, clampf(strength, 0.0, 1.0))
		_splash_player.play()


func get_stride_bob() -> float:
	return 0.0


func _sync_visibility() -> void:
	var vis := not _first_person
	for id in CHAR_ORDER:
		(rigs[id] as Node3D).visible = vis and (id == active_id)
	if _contact_shadow != null:
		_contact_shadow.visible = vis
	if _board_root != null:
		_board_root.visible = vis and is_sandboarding
	if _carry_root != null:
		_carry_root.visible = vis and (carrying_color_key != "")


func place_at(pos: Vector3, yaw: float) -> void:
	world_pos = pos
	facing_yaw = yaw
	vel = Vector3.ZERO
	vy = 0.0
	grounded = true
	position = world_pos
	var rig := rigs.get(active_id) as Node3D
	if rig != null:
		rig.rotation = Vector3(0.0, facing_yaw, 0.0)
		rig.position = Vector3.ZERO


func step_locomotion(delta: float, input_dir: Vector3, want_run: bool, want_jump: bool, get_ground_y: Callable, resolve_xz: Callable, get_surface: Callable, get_ceiling_y: Callable = Callable()) -> void:
	if is_sandboarding:
		return
	var moving := input_dir.length_squared() > 0.002
	var spd_target := (RUN_SPEED if want_run else WALK_SPEED)
	_surface_kind = String(get_surface.call(world_pos))
	if _surface_kind == "water":
		spd_target *= 0.72 # Authentic wading drag in water!
	var tv := (input_dir.normalized() * spd_target) if moving else Vector3.ZERO
	vel.x = move_toward(vel.x, tv.x, (18.0 if want_run else 14.0) * delta if moving else 16.5 * delta)
	vel.z = move_toward(vel.z, tv.z, (18.0 if want_run else 14.0) * delta if moving else 16.5 * delta)
	var spd := Vector2(vel.x, vel.z).length()
	var prev_yaw := facing_yaw
	if spd > 0.14:
		facing_yaw = lerp_angle(facing_yaw, atan2(vel.x, vel.z), clampf(delta * (8.5 if want_run else 10.5), 0.0, 1.0))
	_turn_bank = lerpf(_turn_bank, clampf((wrapf(facing_yaw - prev_yaw, -PI, PI) / maxf(delta, 0.001)) * 0.028 * (spd / RUN_SPEED), -0.14, 0.14), clampf(delta * 9.0, 0.0, 1.0))

	world_pos.x += vel.x * delta
	world_pos.z += vel.z * delta
	world_pos = resolve_xz.call(world_pos, BODY_RADIUS)
	_surface_kind = String(get_surface.call(world_pos))
	var gy := float(get_ground_y.call(world_pos))
	if want_jump and grounded:
		vy = JUMP_VEL
		grounded = false
		_emit_step(0.65, true)
	if not grounded:
		vy -= GRAVITY * delta
		world_pos.y += vy * delta
		if get_ceiling_y.is_valid():
			var cy := float(get_ceiling_y.call(world_pos))
			if world_pos.y > cy:
				world_pos.y = cy
				vy = minf(vy, 0.0)
		if world_pos.y <= gy:
			world_pos.y = gy
			if vy < -2.0:
				_land_dip = clampf(absf(vy) * 0.036, 0.04, 0.15)
				_emit_step(0.85, false)
			vy = 0.0
			grounded = true
	else:
		world_pos.y = lerpf(world_pos.y, gy, clampf(delta * 20.0, 0.0, 1.0))
		if absf(world_pos.y - gy) < 0.006:
			world_pos.y = gy
	_land_dip = maxf(0.0, _land_dip - delta * 0.72)

	var tw := clampf(spd / WALK_SPEED, 0.0, 1.0)
	var tr := clampf((spd - WALK_SPEED) / (RUN_SPEED - WALK_SPEED), 0.0, 1.0)
	_walk_w = lerpf(_walk_w, tw * (1.0 - tr), clampf(delta * 11.0, 0.0, 1.0))
	_run_w = lerpf(_run_w, tr, clampf(delta * 10.0, 0.0, 1.0))
	if grounded and spd > 0.10:
		var pu := fposmod(_stride_phase / TAU, 1.0)
		_stride_phase += spd * delta * lerpf(TAU / 1.72, TAU / 2.60, _run_w)
		var cu := fposmod(_stride_phase / TAU, 1.0)
		if (pu > 0.75 and cu < 0.25) or (pu < 0.5 and cu >= 0.5):
			_emit_step(lerpf(0.38, 0.80, _run_w), false)
	elif not grounded:
		_stride_phase += delta * 2.2

	position = world_pos
	var rig := rigs[active_id] as Node3D
	rig.rotation = Vector3(0.0, facing_yaw, -_turn_bank)
	var ap := anims.get(active_id) as AnimationPlayer
	if ap != null and ap.is_playing():
		ap.stop()
	_apply_locomotion_pose(active_id, delta, _walk_w, _run_w, _turn_bank, _land_dip)
	rig.position.y = (_compute_com_y_offset(_stride_phase, _walk_w, _run_w) if grounded else 0.0) - _land_dip * 0.36
	if _carry_root != null and carrying_color_key != "":
		_carry_root.rotation = Vector3(0.0, facing_yaw, 0.0)
		_carry_root.position = Vector3(sin(facing_yaw) * 0.54, 1.08 + sin(Time.get_ticks_msec() * 0.004) * 0.04, cos(facing_yaw) * 0.54)
	if _contact_shadow != null:
		var sc := lerpf(1.0, 0.62, clampf(maxf(0.0, world_pos.y - gy) / 1.8, 0.0, 1.0))
		_contact_shadow.position.y = gy - world_pos.y + 0.025
		_contact_shadow.scale = Vector3(sc, sc, sc)
	if _sand_spray != null:
		_sand_spray.emitting = (grounded and _surface_kind == "sand" and spd > 4.2)
		if _sand_spray.emitting:
			_spray_mat.direction = Vector3(-sin(facing_yaw), 0.48, -cos(facing_yaw))
	if _water_spray != null:
		_water_spray.emitting = (grounded and _surface_kind == "water" and spd > 0.8)
		if _water_spray.emitting:
			_water_spray.position = Vector3(0.0, 0.18, 0.0)
			_water_spray_mat.direction = Vector3(-sin(facing_yaw), 0.72, -cos(facing_yaw))
			_water_spray_mat.initial_velocity_min = 1.1
			_water_spray_mat.initial_velocity_max = clampf(spd * 0.65, 1.8, 3.8)


func update_sandboard_visual(delta: float, spd: float, carve: float, pitch_rad: float, air: bool, ground_y: float, hover_lift := 0.08, boosting := false, on_water := false) -> void:
	_on_water = on_water
	board_carve = lerpf(board_carve, carve, clampf(delta * 10.0, 0.0, 1.0))
	board_pitch = lerpf(board_pitch, pitch_rad, clampf(delta * 14.0, 0.0, 1.0))
	# Stylish fishtail drift slip when carving at speed!
	var drift_intensity := clampf(absf(board_carve) * clampf((spd - 4.0) / 10.0, 0.0, 1.0), 0.0, 1.0)
	var target_slip := board_carve * 0.44 * drift_intensity
	board_drift_slip = lerpf(board_drift_slip, target_slip, clampf(delta * 9.5, 0.0, 1.0))
	board_boost_ratio = lerpf(board_boost_ratio, 1.0 if boosting else 0.0, clampf(delta * 12.0, 0.0, 1.0))

	position = world_pos
	var board_yaw := facing_yaw + board_drift_slip
	var eff_lift := hover_lift + (0.04 if boosting else 0.0)
	if _board_root != null:
		_board_root.visible = is_sandboarding and (not _first_person)
		_board_root.rotation = Vector3(board_pitch, board_yaw, -board_carve * 0.36)
		_board_root.position = Vector3(0.0, eff_lift, 0.0)
	if _board_glow_mat != null:
		var pulse := 1.0 + 0.25 * sin(Time.get_ticks_msec() * 0.025) * board_boost_ratio
		_board_glow_mat.emission_energy_multiplier = lerpf(1.3, 4.4, clampf(spd / 20.0 + board_boost_ratio * 0.65, 0.0, 1.0)) * pulse
	# Twin electric thruster exhaust flares!
	for fl in _thruster_flames:
		var show_f := is_sandboarding and (not _first_person) and (boosting or spd > 8.5)
		fl.visible = show_f
		if show_f:
			var flicker := 0.88 + 0.24 * sin(Time.get_ticks_msec() * 0.045)
			var fl_len := lerpf(0.45, 1.75, board_boost_ratio) * flicker
			fl.scale = Vector3(lerpf(0.7, 1.25, board_boost_ratio), fl_len, lerpf(0.7, 1.25, board_boost_ratio))
	if _thruster_light != null:
		_thruster_light.light_energy = lerpf(0.4, 2.8, board_boost_ratio) if is_sandboarding else 0.0

	var rig := rigs[active_id] as Node3D
	# Plant boots squarely on the board deck bindings (ZERO clipping into board or sand!)
	rig.rotation = Vector3(board_pitch * 0.48, board_yaw + 1.15, -board_carve * 0.30)
	rig.position.y = eff_lift + 0.095 - clampf(absf(board_carve) * 0.03, 0.0, 0.03) + (0.03 if air else 0.0)
	var ap := anims.get(active_id) as AnimationPlayer
	if ap != null and ap.is_playing():
		ap.stop()
	_apply_sandboard_pose(active_id, delta, board_carve, air, board_boost_ratio)
	if _carry_root != null and carrying_color_key != "":
		_carry_root.rotation = Vector3(0.0, facing_yaw, 0.0)
		_carry_root.position = Vector3(sin(facing_yaw) * 0.52, eff_lift + 1.18, cos(facing_yaw) * 0.52)
	if _contact_shadow != null:
		_contact_shadow.visible = not _first_person
		_contact_shadow.position.y = ground_y - world_pos.y + 0.025
		var air_sc := lerpf(1.0, 0.55, clampf(maxf(0.0, world_pos.y - ground_y) / 3.2, 0.0, 1.0))
		_contact_shadow.scale = Vector3(1.20 * air_sc, 1.95 * air_sc, 1.0)

	# Tail position in local space behind the sliding board!
	var tail_dir := Vector3(-sin(board_yaw), 0.0, -cos(board_yaw))
	var right_dir := Vector3(cos(board_yaw), 0.0, -sin(board_yaw))
	var tail_local := tail_dir * 0.78 + Vector3(0.0, eff_lift + 0.08, 0.0)

	# 1. Rooster-tail sand spray (on sand) OR sparkling white-aqua hydrofoil water spray (on lakes!)
	if _sand_spray != null:
		var spray_on := (not air) and (not _on_water) and spd > 1.8
		_sand_spray.emitting = spray_on
		_sand_spray.position = tail_local
		if spray_on:
			var side_kick := right_dir * (-board_carve * (1.15 + drift_intensity * 1.15))
			_spray_mat.direction = (tail_dir + side_kick + Vector3(0.0, 0.58 + drift_intensity * 0.35, 0.0)).normalized()
			_spray_mat.initial_velocity_min = lerpf(1.8, 4.2, drift_intensity)
			_spray_mat.initial_velocity_max = clampf(spd * 0.42 + drift_intensity * 4.2, 2.6, 10.5)
			_spray_mat.scale_max = lerpf(1.4, 2.35, drift_intensity)
	if _water_spray != null:
		var w_on := (not air) and _on_water and spd > 1.2
		_water_spray.emitting = w_on
		_water_spray.position = tail_local
		if w_on:
			var w_side := right_dir * (-board_carve * (1.45 + drift_intensity * 1.35))
			_water_spray_mat.direction = (tail_dir + w_side + Vector3(0.0, 0.78 + drift_intensity * 0.32, 0.0)).normalized()
			_water_spray_mat.initial_velocity_min = lerpf(2.4, 4.8, drift_intensity)
			_water_spray_mat.initial_velocity_max = clampf(spd * 0.48 + drift_intensity * 4.5, 3.2, 11.2)
			_water_spray_mat.scale_max = lerpf(1.15, 1.95, drift_intensity)

	# 2. Electric-cyan ionic boost plasma tail!
	if _boost_plume != null:
		var b_on := is_sandboarding and (boosting or spd > 13.5)
		_boost_plume.emitting = b_on
		_boost_plume.position = tail_local + tail_dir * 0.18
		if b_on:
			var slip_side := right_dir * (-board_carve * 0.65)
			_boost_mat.direction = (tail_dir * 1.4 + slip_side + Vector3(0.0, 0.16, 0.0)).normalized()
			_boost_mat.initial_velocity_max = lerpf(5.5, 13.5, board_boost_ratio)

	# 3. High-voltage drift-tail arc sparks!
	if _drift_sparks != null:
		var spk_on := is_sandboarding and (not air) and (not _on_water) and (drift_intensity > 0.22 or (boosting and spd > 9.0))
		_drift_sparks.emitting = spk_on
		_drift_sparks.position = tail_local
		if spk_on:
			var whip_side := right_dir * (-board_carve * 1.55)
			_spark_mat.direction = (tail_dir + whip_side + Vector3(0.0, 0.68, 0.0)).normalized()
			_spark_mat.initial_velocity_max = lerpf(5.0, 11.5, maxf(drift_intensity, board_boost_ratio))

	# Audio: Crisp sparkling hydrofoil spray, warm sand carve, punchy EV hover-turbine & turbo ignition surge!
	var boost_edge := boosting and (not _was_boosting)
	_was_boosting = boosting
	if boost_edge and _sfx_enabled and is_sandboarding and _boost_sfx_player != null:
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_boost_sfx_msec >= 650:
			_last_boost_sfx_msec = now_ms
			_boost_sfx_player.stream = _wav_boost_ignite
			_boost_sfx_player.pitch_scale = _rng.randf_range(0.96, 1.05)
			_boost_sfx_player.volume_db = -12.5
			_boost_sfx_player.play()

	var carve_active := _sfx_enabled and (not air) and (not _on_water) and spd > 1.6
	var water_active := _sfx_enabled and (not air) and _on_water and spd > 1.4
	var motor_active := _sfx_enabled and is_sandboarding and (boosting or spd > 3.5)
	var spd_blend := clampf(spd / 20.0 + drift_intensity * 0.25, 0.0, 1.0)
	_fade_loop_player(
		_carve_player,
		carve_active,
		lerpf(-32.0, -16.0, spd_blend),
		lerpf(0.80, 1.12, clampf(spd / 22.0 + drift_intensity * 0.14, 0.0, 1.0)),
		delta
	)
	_fade_loop_player(
		_water_skim_player,
		water_active,
		lerpf(-28.0, -13.0, spd_blend),
		lerpf(0.84, 1.14, clampf(spd / 22.0 + drift_intensity * 0.14, 0.0, 1.0)),
		delta
	)
	var motor_intensity := clampf(board_boost_ratio * 0.72 + (spd / 26.0) * 0.30, 0.0, 1.0)
	_fade_loop_player(
		_motor_player,
		motor_active,
		lerpf(-30.0, -14.5, motor_intensity),
		lerpf(0.84, 1.34, clampf((spd / 26.0) * 0.45 + board_boost_ratio * 0.55, 0.0, 1.0)),
		delta
	)


func _sample_deg(tbl: Array, u: float) -> float:
	var n := tbl.size()
	var x := fposmod(u, 1.0) * float(n)
	var i1 := int(floorf(x)) % n
	var t := x - floorf(x)
	var p0 := float(tbl[(i1 - 1 + n) % n])
	var p1 := float(tbl[i1])
	var p2 := float(tbl[(i1 + 1) % n])
	var p3 := float(tbl[(i1 + 2) % n])
	return deg_to_rad(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))


func _compute_com_y_offset(phase: float, ww: float, rw: float) -> float:
	var ul := fposmod(phase / TAU, 1.0)
	var ur := fposmod(ul + 0.5, 1.0)
	var mt := clampf(ww + rw, 0.0, 1.0)
	if mt < 0.001:
		return 0.0
	var nw := ww / mt
	var nr := rw / mt
	var lh := _sample_deg(WALK_HIP_DEG, ul) * nw + _sample_deg(RUN_HIP_DEG, ul) * nr
	var lk := _sample_deg(WALK_KNEE_DEG, ul) * nw + _sample_deg(RUN_KNEE_DEG, ul) * nr
	var rh := _sample_deg(WALK_HIP_DEG, ur) * nw + _sample_deg(RUN_HIP_DEG, ur) * nr
	var rk := _sample_deg(WALK_KNEE_DEG, ur) * nw + _sample_deg(RUN_KNEE_DEG, ur) * nr
	return clampf((maxf(0.40 * cos(-lh) + 0.40 * cos(-lh + lk), 0.40 * cos(-rh) + 0.40 * cos(-rh + rk)) - 0.80) * mt, -0.10, 0.01) + maxf(0.0, sin((ul - 0.28) * TAU * 2.0)) * 0.055 * rw


func _apply_sandboard_pose(char_id: String, delta: float, carve: float, air: bool, boost_r := 0.0) -> void:
	var sk := skels.get(char_id) as Skeleton3D
	if sk == null:
		return
	var bm: Dictionary = bone_maps.get(char_id, {})
	var bl := clampf(delta * 14.0, 0.0, 1.0)
	var crouch := (0.20 if air else 0.08) + boost_r * 0.18
	_set_bone(sk, bm, "Hips", Vector3(0.12 + crouch, -0.18, carve * 0.16), bl)
	_set_bone(sk, bm, "Spine", Vector3(0.18 + boost_r * 0.22, -0.32, carve * 0.18), bl)
	_set_bone(sk, bm, "Chest", Vector3(0.12 + boost_r * 0.12, -0.24, 0.0), bl)
	_set_bone(sk, bm, "Neck", Vector3(-0.10 - boost_r * 0.14, 0.44, 0.0), bl)
	_set_bone(sk, bm, "Head", Vector3(-0.10 - boost_r * 0.14, 0.56, 0.0), bl)
	_set_bone(sk, bm, "LeftUpperLeg", Vector3(-0.36 - crouch, 0.06, -0.22), bl)
	_set_bone(sk, bm, "LeftLowerLeg", Vector3(0.62 + crouch * 1.4, 0.0, 0.0), bl)
	_set_bone(sk, bm, "LeftFoot", Vector3(-0.18, 0.0, 0.0), bl)
	_set_bone(sk, bm, "RightUpperLeg", Vector3(-0.32 - crouch, -0.06, 0.22), bl)
	_set_bone(sk, bm, "RightLowerLeg", Vector3(0.56 + crouch * 1.3, 0.0, 0.0), bl)
	_set_bone(sk, bm, "RightFoot", Vector3(-0.18, 0.0, 0.0), bl)
	var arm_lift := -0.44 if air else (-0.28 if boost_r > 0.3 else -0.16)
	_set_bone(sk, bm, "LeftUpperArm", Vector3(arm_lift, 0.0, -0.96 + carve * 0.24), bl)
	_set_bone(sk, bm, "LeftLowerArm", Vector3(-0.28, 0.0, -0.16), bl)
	_set_bone(sk, bm, "RightUpperArm", Vector3(arm_lift, 0.0, 0.96 + carve * 0.24), bl)
	_set_bone(sk, bm, "RightLowerArm", Vector3(-0.28, 0.0, 0.16), bl)


func _apply_locomotion_pose(char_id: String, delta: float, ww: float, rw: float, bank: float, dip: float) -> void:
	var sk := skels.get(char_id) as Skeleton3D
	if sk == null:
		return
	var bm: Dictionary = bone_maps.get(char_id, {})
	var bl := clampf(delta * 16.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var br := sin(t * 2.0)
	var iw := maxf(0.0, 1.0 - ww - rw)
	var isw := sin(t * 0.72) * iw
	var air := 0.0 if grounded else 1.0
	var mt := clampf(ww + rw, 0.0, 1.0)
	var nw := ww / maxf(mt, 0.0001)
	var nr := rw / maxf(mt, 0.0001)
	var ul := fposmod(_stride_phase / TAU, 1.0)
	var ur := fposmod(ul + 0.5, 1.0)
	var lh := (_sample_deg(WALK_HIP_DEG, ul) * nw + _sample_deg(RUN_HIP_DEG, ul) * nr) * mt
	var rh := (_sample_deg(WALK_HIP_DEG, ur) * nw + _sample_deg(RUN_HIP_DEG, ur) * nr) * mt
	var lk := (_sample_deg(WALK_KNEE_DEG, ul) * nw + _sample_deg(RUN_KNEE_DEG, ul) * nr) * mt
	var rk := (_sample_deg(WALK_KNEE_DEG, ur) * nw + _sample_deg(RUN_KNEE_DEG, ur) * nr) * mt
	var la := (_sample_deg(WALK_ANKLE_DEG, ul) * nw + _sample_deg(RUN_ANKLE_DEG, ul) * nr) * mt
	var ra := (_sample_deg(WALK_ANKLE_DEG, ur) * nw + _sample_deg(RUN_ANKLE_DEG, ur) * nr) * mt
	var lad := (_sample_deg(WALK_ARM_DEG, ul - 0.03) * nw + _sample_deg(RUN_ARM_DEG, ul - 0.03) * nr) * mt
	var rad := (_sample_deg(WALK_ARM_DEG, ur - 0.03) * nw + _sample_deg(RUN_ARM_DEG, ur - 0.03) * nr) * mt
	var led := (_sample_deg(WALK_ELBOW_DEG, ul - 0.05) * nw + _sample_deg(RUN_ELBOW_DEG, ul - 0.05) * nr) * mt
	var red := (_sample_deg(WALK_ELBOW_DEG, ur - 0.05) * nw + _sample_deg(RUN_ELBOW_DEG, ur - 0.05) * nr) * mt
	var carrying := 1.0 if carrying_color_key != "" else 0.0
	var c_ph := cos(ul * TAU)
	var s_ph := sin(ul * TAU)
	var hy := -c_ph * (0.075 * ww + 0.14 * rw)
	var hrl := s_ph * (0.038 * ww + 0.048 * rw) + isw * 0.018
	var lean := 0.04 * ww + 0.16 * rw + dip * 0.60
	_set_bone(sk, bm, "LeftShoulder", Vector3(0.0, c_ph * (0.03 * ww + 0.06 * rw), -0.02), bl)
	_set_bone(sk, bm, "RightShoulder", Vector3(0.0, -c_ph * (0.03 * ww + 0.06 * rw), 0.02), bl)
	_set_bone(sk, bm, "LeftUpperArm", Vector3(lerpf(-lad - 0.22 * air, -0.78, carrying), 0.0, -0.14 - br * 0.008 - 0.14 * ww - 0.22 * rw), bl)
	_set_bone(sk, bm, "RightUpperArm", Vector3(lerpf(-rad - 0.22 * air, -0.78, carrying), 0.0, 0.14 + br * 0.008 + 0.14 * ww + 0.22 * rw), bl)
	_set_bone(sk, bm, "LeftLowerArm", Vector3(lerpf(-0.10 * iw - led, -1.05, carrying), 0.0, -0.06 - 0.24 * ww - 0.36 * rw), bl)
	_set_bone(sk, bm, "RightLowerArm", Vector3(lerpf(-0.10 * iw - red, -1.05, carrying), 0.0, 0.06 + 0.24 * ww + 0.36 * rw), bl)
	_set_bone(sk, bm, "Hips", Vector3(lean * 0.18, hy, hrl), bl)
	_set_bone(sk, bm, "Spine", Vector3(br * 0.012 + lean * 0.45, -hy * 0.85, -hrl * 0.5 + bank * 0.38), bl)
	_set_bone(sk, bm, "Chest", Vector3(br * 0.014 + lean * 0.32, -hy * 0.72, -hrl * 0.3), bl)
	_set_bone(sk, bm, "Neck", Vector3(-lean * 0.48 - br * 0.008, hy * 0.4, 0.0), bl)
	_set_bone(sk, bm, "Head", Vector3(-lean * 0.40 - br * 0.008, hy * 0.25 + isw * 0.03, 0.0), bl)
	_set_bone(sk, bm, "LeftUpperLeg", Vector3(-lh - 0.30 * air, 0.0, 0.02 * isw), bl)
	_set_bone(sk, bm, "LeftLowerLeg", Vector3(lk + dip * 1.05 + 0.40 * air, 0.0, 0.0), bl)
	_set_bone(sk, bm, "LeftFoot", Vector3(la, 0.0, 0.0), bl)
	_set_bone(sk, bm, "RightUpperLeg", Vector3(-rh - 0.14 * air, 0.0, -0.02 * isw), bl)
	_set_bone(sk, bm, "RightLowerLeg", Vector3(rk + dip * 1.05 + 0.24 * air, 0.0, 0.0), bl)
	_set_bone(sk, bm, "RightFoot", Vector3(ra, 0.0, 0.0), bl)


func _init_audio() -> void:
	_step_player = AudioStreamPlayer.new()
	_step_player.volume_db = -10.0
	add_child(_step_player)
	_wav_sand = _bake_sand_step_wav()
	_wav_stone = _bake_stone_step_wav()
	_wav_water_step = _bake_water_step_wav()

	_carve_player = AudioStreamPlayer.new()
	_carve_player.volume_db = -48.0
	add_child(_carve_player)
	_wav_carve = _bake_carve_loop()
	_carve_player.stream = _wav_carve

	_water_skim_player = AudioStreamPlayer.new()
	_water_skim_player.volume_db = -48.0
	add_child(_water_skim_player)
	_wav_water_skim = _bake_water_skim_loop()
	_water_skim_player.stream = _wav_water_skim

	_splash_player = AudioStreamPlayer.new()
	_splash_player.volume_db = -14.0
	add_child(_splash_player)
	_wav_water_splash = _bake_water_splash_wav()

	_motor_player = AudioStreamPlayer.new()
	_motor_player.volume_db = -48.0
	add_child(_motor_player)
	_wav_motor = _bake_electric_motor_loop()
	_motor_player.stream = _wav_motor

	_boost_sfx_player = AudioStreamPlayer.new()
	_boost_sfx_player.volume_db = -12.5
	add_child(_boost_sfx_player)
	_wav_boost_ignite = _bake_boost_ignite_wav()


func _fade_loop_player(player: AudioStreamPlayer, active: bool, target_db: float, target_pitch: float, delta: float) -> void:
	if player == null:
		return
	var goal_db := target_db if active else -48.0
	if active and not player.playing:
		player.volume_db = -44.0
		player.pitch_scale = target_pitch
		player.play()
	if player.playing:
		var rate := 8.5 if active else 12.0
		player.volume_db = lerpf(player.volume_db, goal_db, clampf(delta * rate, 0.0, 1.0))
		player.pitch_scale = lerpf(player.pitch_scale, target_pitch, clampf(delta * 7.5, 0.0, 1.0))
		if (not active) and player.volume_db <= -46.0:
			player.stop()


func _crossfade_loop_pcm(samples: PackedFloat32Array, fade_cnt: int) -> PackedByteArray:
	# Caller provides (loop_len + fade_cnt) contiguous samples; blends overflow tail [loop_len..] into head [0..fade_cnt-1]
	# so out[loop_len-1] -> out[0] is sample-exact continuous with zero seam or click!
	var out_cnt := samples.size() - fade_cnt
	if fade_cnt <= 0 or out_cnt <= fade_cnt:
		out_cnt = samples.size()
		fade_cnt = 0
	var data := PackedByteArray()
	data.resize(out_cnt * 2)
	for i in range(out_cnt):
		var v := samples[i]
		if i < fade_cnt:
			var w := 0.5 - 0.5 * cos(float(i + 1) / float(fade_cnt + 1) * PI)
			v = lerpf(samples[out_cnt + i], v, w)
		var iv := int(clampf(v, -0.92, 0.92) * 32767.0)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	return data


func _bake_sand_step_wav() -> AudioStreamWAV:
	var sr := 22050
	var cnt := int(sr * 0.20)
	var data := PackedByteArray()
	data.resize(cnt * 2)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7731
	for i in range(cnt):
		var u := float(i) / float(cnt)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.28)
		var env := sin(minf(u / 0.28, 1.0) * PI * 0.5) * exp(-u * 3.6)
		var iv := int(clampf(lp * env * 0.62, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = data
	return w


func _bake_stone_step_wav() -> AudioStreamWAV:
	var sr := 22050
	var cnt := int(sr * 0.14)
	var data := PackedByteArray()
	data.resize(cnt * 2)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3319
	for i in range(cnt):
		var t := float(i) / float(sr)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.34)
		var s := (sin(t * TAU * 230.0 * exp(-t * 16.0)) * 0.55 + lp * 0.45) * exp(-t * 48.0) * 0.52
		var iv := int(clampf(s, -0.95, 0.95) * 32767.0)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = data
	return w


func _bake_carve_loop() -> AudioStreamWAV:
	# Warm, velvety low-passed sand swoosh (no harsh high-frequency static hiss!)
	var sr := 22050
	var cnt := int(sr * 1.6)
	var fc := int(sr * 0.18)
	var samples := PackedFloat32Array()
	samples.resize(cnt + fc)
	var lp_a := 0.0; var lp_b := 0.0; var lp_c := 0.0
	var rng := RandomNumberGenerator.new(); rng.seed = 9042
	for i in range(cnt + fc):
		var t := float(i) / float(sr)
		var n := rng.randf_range(-1.0, 1.0)
		lp_a = lerpf(lp_a, n, 0.14)
		lp_b = lerpf(lp_b, lp_a, 0.14)
		lp_c = lerpf(lp_c, n, 0.06)
		var body := lp_b * 0.72 + lp_c * 0.55
		var mod := 0.86 + 0.14 * sin(t * TAU * 1.25)
		samples[i] = body * mod * 0.82
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = cnt
	w.data = _crossfade_loop_pcm(samples, fc)
	return w


func _bake_electric_motor_loop() -> AudioStreamWAV:
	# Punchy sci-fi twin-turbine electric drive (muscular sub/fifth + chorus octave + warm EV inverter edge + jet air!)
	var sr := 22050
	var cnt := int(sr * 1.5)
	var fc := int(sr * 0.16)
	var samples := PackedFloat32Array()
	samples.resize(cnt + fc)
	var j1 := 0.0; var j2 := 0.0; var jl := 0.0
	var rng := RandomNumberGenerator.new(); rng.seed = 4189
	for i in range(cnt + fc):
		var t := float(i) / float(sr)
		# All integer cycle counts over 1.5s: 72->108, 108->162, 144->216, 146->219, 216->324, 288->432, 432->648
		var sub := sin(t * TAU * 72.0) * 0.30
		var fifth := sin(t * TAU * 108.0) * 0.18
		var oct_a := sin(t * TAU * 144.0) * 0.14
		var oct_b := sin(t * TAU * 146.0) * 0.09
		var drive := sin(t * TAU * 216.0) * 0.10
		var edge := sin(t * TAU * 288.0) * 0.065
		var whir := sin(t * TAU * 432.0) * 0.032
		var elec := sub + fifth + oct_a + oct_b + drive + edge + whir
		var elec_warm := elec / (1.0 + absf(elec) * 0.55) * 1.15
		var n := rng.randf_range(-1.0, 1.0)
		j1 = lerpf(j1, n, 0.22)
		j2 = lerpf(j2, j1, 0.22)
		jl = lerpf(jl, j2, 0.06)
		var jet_air := j2 - jl
		var pulse := 0.90 + 0.10 * sin(t * TAU * 4.0)
		var raw := elec_warm * pulse + jet_air * 0.85
		samples[i] = raw / (1.0 + absf(raw) * 0.28) * 0.78
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = cnt
	w.data = _crossfade_loop_pcm(samples, fc)
	return w


func _bake_boost_ignite_wav() -> AudioStreamWAV:
	# Exciting electric turbo ignition surge: rising turbine sweep + airy jet burst (warm, punchy, non-piercing!)
	var sr := 22050
	var cnt := int(sr * 0.44)
	var data := PackedByteArray()
	data.resize(cnt * 2)
	var phase := 0.0
	var lp1 := 0.0; var lp2 := 0.0; var low := 0.0
	var rng := RandomNumberGenerator.new(); rng.seed = 2077
	for i in range(cnt):
		var u := float(i) / float(cnt)
		var freq := lerpf(95.0, 360.0, pow(u, 0.72))
		phase += TAU * freq / float(sr)
		var tone := sin(phase) * 0.34 + sin(phase * 1.5) * 0.20 + sin(phase * 2.0) * 0.12
		var tone_warm := tone / (1.0 + absf(tone) * 0.50) * 1.25
		var n := rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, n, 0.30)
		lp2 = lerpf(lp2, lp1, 0.28)
		low = lerpf(low, lp2, 0.07)
		var whoosh := (lp2 - low) * 1.15
		var env := sin(minf(u / 0.14, 1.0) * PI * 0.5) * exp(-u * 3.1)
		var s := (tone_warm + whoosh * 0.72) * env * 0.84
		var iv := int(clampf(s, -0.92, 0.92) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = data
	return w


func _bake_water_step_wav() -> AudioStreamWAV:
	# Crisp, bouncy liquid wade step w/ twin sparkling bubbles (zero feedback HP ringing!)
	var sr := 22050
	var cnt := int(sr * 0.26)
	var data := PackedByteArray()
	data.resize(cnt * 2)
	var lp1 := 0.0; var lp2 := 0.0; var low := 0.0
	var ph1 := 0.0; var ph2 := 0.0
	var rng := RandomNumberGenerator.new(); rng.seed = 6421
	for i in range(cnt):
		var u := float(i) / float(cnt)
		var t := float(i) / float(sr)
		var n := rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, n, 0.28)
		lp2 = lerpf(lp2, lp1, 0.26)
		low = lerpf(low, lp2, 0.08)
		var swish := lp2 - low * 0.65
		ph1 += TAU * lerpf(320.0, 680.0, minf(u * 2.0, 1.0)) / float(sr)
		var b1 := sin(ph1) * exp(-u * 14.0) * 0.20
		var b2 := 0.0
		if t > 0.07:
			var u2 := (t - 0.07) / 0.19
			ph2 += TAU * lerpf(510.0, 960.0, minf(u2 * 1.8, 1.0)) / float(sr)
			b2 = sin(ph2) * exp(-u2 * 13.0) * 0.14
		var env := sin(minf(u / 0.14, 1.0) * PI * 0.5) * exp(-u * 4.4)
		var s := (swish * 1.25 + b1 + b2) * env * 0.80
		var iv := int(clampf(s, -0.92, 0.92) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = data
	return w


func _bake_water_skim_loop() -> AudioStreamWAV:
	# Crisp, refreshing crystal-lake hydrofoil spray: warm body + clear mid ribbon + band-limited 1-2kHz sparkle + real droplet plips!
	var sr := 22050
	var cnt := int(sr * 2.0)
	var fc := int(sr * 0.22)
	var loop_dur := 2.0
	var samples := PackedFloat32Array()
	samples.resize(cnt + fc)
	var b1 := 0.0; var b2 := 0.0; var b3 := 0.0
	var m1 := 0.0; var m2 := 0.0
	var s1 := 0.0; var s2 := 0.0
	var rng := RandomNumberGenerator.new(); rng.seed = 8127
	# Deterministic sparkling droplet bursts sprinkled smoothly across the 2.0s loop
	var drops: Array[Dictionary] = []
	for di in range(16):
		drops.append({
			"t0": (float(di) + rng.randf_range(0.10, 0.85)) * (loop_dur / 16.0),
			"f0": rng.randf_range(620.0, 1260.0),
			"amp": rng.randf_range(0.08, 0.16),
			"dec": rng.randf_range(30.0, 46.0),
		})
	for i in range(cnt + fc):
		var t := float(i) / float(sr)
		var tm := fposmod(t, loop_dur)
		var n := rng.randf_range(-1.0, 1.0)
		# Full liquid body (~160Hz triple LP)
		b1 = lerpf(b1, n, 0.055)
		b2 = lerpf(b2, b1, 0.055)
		b3 = lerpf(b3, b2, 0.065)
		# Clear splashing ribbon (~250-650Hz)
		m1 = lerpf(m1, n, 0.15)
		m2 = lerpf(m2, m1, 0.15)
		var mid := m2 - b3
		# Crisp refreshing spray sparkle (~900-1900Hz band-limited bell; steeply cut above ~3kHz!)
		s1 = lerpf(s1, n, 0.34)
		s2 = lerpf(s2, s1, 0.34)
		var sparkle := s2 - m2
		# Sparkling water droplet pings (periodic modulo 2.0s so tail crossfades seamlessly!)
		var drop_sum := 0.0
		for dr in drops:
			var dt := tm - float(dr["t0"])
			if dt < 0.0:
				dt += loop_dur
			if dt >= 0.0 and dt < 0.12:
				var f0 := float(dr["f0"])
				var inst_phase := TAU * (f0 * dt + f0 * 0.65 * (dt * dt * 4.5))
				drop_sum += sin(inst_phase) * exp(-dt * float(dr["dec"])) * float(dr["amp"])
		var swell := 0.80 + 0.14 * sin(t * TAU * 1.0) + 0.06 * sin(t * TAU * 2.5)
		var raw := (b3 * 0.92 + mid * 0.95 + sparkle * 0.42 + drop_sum * 0.65) * swell * 1.25
		samples[i] = raw / (1.0 + absf(raw) * 0.32) * 0.78
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = cnt
	w.data = _crossfade_loop_pcm(samples, fc)
	return w


func _bake_water_splash_wav() -> AudioStreamWAV:
	# Crisp refreshing water plunge: sparkling spray burst + resonant plop + 3 trailing droplets!
	var sr := 22050
	var cnt := int(sr * 0.48)
	var data := PackedByteArray()
	data.resize(cnt * 2)
	var lp1 := 0.0; var lp2 := 0.0; var sub_lp := 0.0
	var plop_ph := 0.0
	var d_t0 := [0.06, 0.15, 0.24]
	var d_f0 := [580.0, 780.0, 470.0]
	var d_amp := [0.16, 0.12, 0.10]
	var rng := RandomNumberGenerator.new(); rng.seed = 5509
	for i in range(cnt):
		var u := float(i) / float(cnt)
		var t := float(i) / float(sr)
		var n := rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, n, 0.30)
		lp2 = lerpf(lp2, lp1, 0.28)
		sub_lp = lerpf(sub_lp, lp2, 0.06)
		var spray := lp2 - sub_lp * 0.55
		plop_ph += TAU * lerpf(320.0, 105.0, pow(u, 0.65)) / float(sr)
		var plop := sin(plop_ph) * exp(-u * 8.5) * 0.28
		var drops := 0.0
		for di in range(3):
			var dt := t - float(d_t0[di])
			if dt >= 0.0 and dt < 0.16:
				var f0 := float(d_f0[di])
				drops += sin(TAU * (f0 * dt + f0 * 0.55 * (dt * dt * 4.0))) * exp(-dt * 28.0) * float(d_amp[di])
		var env := sin(minf(u / 0.10, 1.0) * PI * 0.5) * exp(-u * 3.8)
		var s := (spray * 1.18 + plop) * env * 0.78 + drops * 0.72
		var iv := int(clampf(s, -0.92, 0.92) * 32767.0)
		data[i * 2] = iv & 0xFF; data[i * 2 + 1] = (iv >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = sr; w.stereo = false; w.data = data
	return w


func _emit_step(strength: float, is_jump: bool) -> void:
	if not _sfx_enabled or _step_player == null:
		return
	if _surface_kind == "water":
		_step_player.stream = _wav_water_step
		_step_player.pitch_scale = _rng.randf_range(0.90, 1.08) * (1.06 if is_jump else 1.0)
		_step_player.volume_db = lerpf(-18.0, -9.5, clampf(strength, 0.0, 1.0))
	elif _surface_kind == "stone":
		_step_player.stream = _wav_stone
		_step_player.pitch_scale = _rng.randf_range(0.90, 1.14) * (1.16 if is_jump else 1.0)
		_step_player.volume_db = lerpf(-16.0, -6.0, clampf(strength, 0.0, 1.0))
	else:
		_step_player.stream = _wav_sand
		_step_player.pitch_scale = _rng.randf_range(0.90, 1.14) * (1.16 if is_jump else 1.0)
		_step_player.volume_db = lerpf(-16.0, -6.0, clampf(strength, 0.0, 1.0))
	_step_player.play()
