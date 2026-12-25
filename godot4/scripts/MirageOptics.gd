class_name MirageOptics
extends Node3D

# Pure math + volumetric 3D beam-tracing optics engine for 《琉璃沙海 · 镜面光柱神殿》.
# Supports:
# - Color algebra: WHITE (sunlight), RED, BLUE, YELLOW, PURPLE (R+B), CYAN (B+Y), ORANGE (R+Y)
# - Elements: emitter, mirror (bronze reflector dish auto-bisects!), splitter (1->2 prism),
#             filter (dye pillar, optionally portable E pick/place!), mixer (color synthesis),
#             elevator_mirror (liftable 3D pitch mirror), receiver (sundial crystal stele)
# - Exact ray-AABB blocker intersection (zero beams clipping through stone walls!)
# - ±7° magnetic snap to valid unobstructed targets with chime/pulse signal
# - Fixed-point multi-pass trace with cycle guard (max depth & visited edge set)
# - Gentle H-key sundial hint arrow & ground dashed path guiding player to the next step

signal snap_locked(node_id: String, target_id: String, color_key: String)
signal receiver_lit(node_id: String, temple_id: int, color_key: String)
signal temple_solved(temple_id: int)
signal state_changed()

const SNAP_ANGLE_DEG := 7.0
const MAX_TRACE_PASSES := 6
const MAX_RAY_DEPTH := 12
const DEFAULT_MAX_RANGE := 46.0
const HUB_RADIUS := 0.85

const COLOR_HEX := {
	"WHITE": Color(1.00, 0.90, 0.60),
	"RED": Color(1.00, 0.24, 0.20),
	"BLUE": Color(0.22, 0.64, 1.00),
	"YELLOW": Color(1.00, 0.86, 0.14),
	"PURPLE": Color(0.86, 0.28, 1.00),
	"CYAN": Color(0.16, 0.96, 0.84),
	"ORANGE": Color(1.00, 0.56, 0.14),
}

const COLOR_NAMES := {
	"WHITE": "日光",
	"RED": "绯红",
	"BLUE": "湛蓝",
	"YELLOW": "鎏黄",
	"PURPLE": "紫晶",
	"CYAN": "青琉璃",
	"ORANGE": "琥珀",
}

var nodes: Dictionary = {}            # id -> Dictionary
var node_order: Array[String] = []
var sockets: Dictionary = {}          # socket_id -> Dictionary {pos, accepts_id, occupied_id, ring_mat}
var blockers: Array[Dictionary] = []  # {aabb: AABB, temple_id: int}
var pressure_plates: Dictionary = {}  # plate_id -> Dictionary {pos, radius, trigger_ids, active, mat, pad_mesh}
var temple_receivers: Dictionary = {} # temple_id -> Array[String]
var temple_solved_map: Dictionary = {} # temple_id -> bool

var carried_id := ""
var ground_height_fn: Callable = Callable()
var _beam_root: Node3D
var _hint_root: Node3D
var _hint_timer := 0.0
var _hint_target_node := ""
var _hint_pulse_mat: StandardMaterial3D
var _hint_arrow_mat: StandardMaterial3D

var _last_edges: Dictionary = {}      # "src->dst" -> true
var _last_lit: Dictionary = {}        # receiver_id -> bool
var _last_active_beams: Array[Dictionary] = [] # for probe assertions!

var _beam_pool: Array[Dictionary] = []
var _flare_pool: Array[Dictionary] = []
var _pulse_pool: Array[Dictionary] = []
var _flare_tex: GradientTexture2D
var _pulse_phase := 0.0

var _bronze_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D
var _stone_mat: StandardMaterial3D
var _dark_stone_mat: StandardMaterial3D
var _active_ring_mat: StandardMaterial3D
var _beam_core_mat_cache: Dictionary = {}
var _beam_halo_mat_cache: Dictionary = {}
var _flare_mat_cache: Dictionary = {}

# Visual link tracking for dynamic updates
var _temple_beams_active := false


func _ready() -> void:
	_build_shared_materials()
	_beam_root = Node3D.new()
	_beam_root.name = "VolumetricBeams"
	add_child(_beam_root)
	_hint_root = Node3D.new()
	_hint_root.name = "SundialHint"
	_hint_root.visible = false
	add_child(_hint_root)


func _build_shared_materials() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.28, 0.65, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 0.96, 0.86, 0.72),
		Color(1.0, 0.90, 0.70, 0.22),
		Color(1.0, 0.85, 0.60, 0.0),
	])
	_flare_tex = GradientTexture2D.new()
	_flare_tex.gradient = g
	_flare_tex.fill = GradientTexture2D.FILL_RADIAL
	_flare_tex.fill_from = Vector2(0.5, 0.5)
	_flare_tex.fill_to = Vector2(0.98, 0.5)
	_flare_tex.width = 64
	_flare_tex.height = 64

	_bronze_mat = _std_mat(Color(0.68, 0.50, 0.26), 0.30, 0.84)
	_gold_mat = _std_mat(Color(0.94, 0.76, 0.34), 0.22, 0.92)
	_stone_mat = _std_mat(Color(0.80, 0.68, 0.50), 0.82, 0.04)
	_dark_stone_mat = _std_mat(Color(0.36, 0.29, 0.22), 0.78, 0.08)
	_active_ring_mat = _std_mat(Color(1.0, 0.84, 0.42), 0.24, 0.30, Color(1.0, 0.78, 0.28), 1.4)

	_hint_pulse_mat = StandardMaterial3D.new()
	_hint_pulse_mat.albedo_color = Color(1.0, 0.92, 0.46, 0.88)
	_hint_pulse_mat.emission_enabled = true
	_hint_pulse_mat.emission = Color(1.0, 0.84, 0.26)
	_hint_pulse_mat.emission_energy_multiplier = 2.6
	_hint_pulse_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hint_pulse_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_hint_arrow_mat = _hint_pulse_mat.duplicate() as StandardMaterial3D


static func _std_mat(col: Color, rough := 0.55, metal := 0.0, emit_col := Color.BLACK, emit_e := 0.0, alpha := 1.0) -> StandardMaterial3D:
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


static func color_value(key: String) -> Color:
	return COLOR_HEX.get(key, COLOR_HEX["WHITE"]) as Color


static func color_label(key: String) -> String:
	return String(COLOR_NAMES.get(key, key))


static func dir_from_angles(yaw_deg: float, pitch_deg := 0.0) -> Vector3:
	var yr := deg_to_rad(yaw_deg)
	var pr := deg_to_rad(pitch_deg)
	var cp := cos(pr)
	return Vector3(sin(yr) * cp, sin(pr), cos(yr) * cp).normalized()


static func combine_colors(cols: Array[String]) -> String:
	var has_r := false
	var has_b := false
	var has_y := false
	var has_w := false
	var has_p := false
	var has_c := false
	var has_o := false
	for c in cols:
		match c:
			"RED": has_r = true
			"BLUE": has_b = true
			"YELLOW": has_y = true
			"WHITE": has_w = true
			"PURPLE": has_p = true
			"CYAN": has_c = true
			"ORANGE": has_o = true
	if has_p: return "PURPLE"
	if has_c: return "CYAN"
	if has_o: return "ORANGE"
	if has_r and has_b: return "PURPLE"
	if has_b and has_y: return "CYAN"
	if has_r and has_y: return "ORANGE"
	if has_r: return "RED"
	if has_b: return "BLUE"
	if has_y: return "YELLOW"
	if has_w: return "WHITE"
	return ""


# ---------- Registration API ----------

func add_blocker_box(center: Vector3, size: Vector3, temple_id := 0) -> void:
	var half := size * 0.5
	blockers.append({
		"aabb": AABB(center - half, size),
		"temple_id": temple_id,
	})


func add_socket(socket_id: String, pos: Vector3, color_hint: String, accepts_id := "") -> void:
	var col := color_value(color_hint)
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var base_m := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.72
	bm.bottom_radius = 0.84
	bm.height = 0.16
	bm.radial_segments = 16
	base_m.mesh = bm
	base_m.material_override = _dark_stone_mat
	base_m.position = Vector3(0.0, 0.08, 0.0)
	root.add_child(base_m)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.76
	tm.rings = 24
	var rm := _std_mat(col, 0.25, 0.1, col, 1.3, 0.78)
	ring.mesh = tm
	ring.material_override = rm
	ring.position = Vector3(0.0, 0.18, 0.0)
	ring.scale = Vector3(1.0, 0.28, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	sockets[socket_id] = {
		"id": socket_id,
		"pos": pos,
		"accepts_id": accepts_id,
		"occupied_id": "",
		"color_hint": color_hint,
		"ring_mat": rm,
		"root": root,
	}


func add_pressure_plate(plate_id: String, pos: Vector3, radius: float, trigger_ids: Array[String], temple_id := 0) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var frame := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = radius + 0.24
	fm.bottom_radius = radius + 0.40
	fm.height = 0.16
	fm.radial_segments = 16
	frame.mesh = fm
	frame.material_override = _stone_mat
	frame.position = Vector3(0.0, 0.08, 0.0)
	root.add_child(frame)

	var pad := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = radius
	pm.bottom_radius = radius + 0.06
	pm.height = 0.14
	pm.radial_segments = 16
	var pmat := _std_mat(Color(0.28, 0.70, 0.92), 0.30, 0.28, Color(0.18, 0.62, 0.98), 0.85)
	pad.mesh = pm
	pad.material_override = pmat
	pad.position = Vector3(0.0, 0.22, 0.0)
	root.add_child(pad)

	var rune := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = radius * 0.56
	rm.outer_radius = radius * 0.68
	rm.rings = 24
	rune.mesh = rm
	rune.material_override = _gold_mat
	rune.position = Vector3(0.0, 0.30, 0.0)
	rune.scale = Vector3(1.0, 0.22, 1.0)
	rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rune)

	pressure_plates[plate_id] = {
		"id": plate_id,
		"pos": pos,
		"radius": radius + 0.4,
		"trigger_ids": trigger_ids,
		"temple_id": temple_id,
		"active": false,
		"mat": pmat,
		"pad_mesh": pad,
		"root": root,
	}


func add_optic_node(cfg: Dictionary) -> Dictionary:
	var id := String(cfg["id"])
	var typ := String(cfg["type"])
	var pos: Vector3 = cfg["pos"]
	var hub_h := float(cfg.get("hub_h", 1.40))
	var yaw := float(cfg.get("yaw_deg", 0.0))
	var pitch := float(cfg.get("pitch_deg", 0.0))
	var temple_id := int(cfg.get("temple_id", 0))
	var emit_color := String(cfg.get("color", "WHITE"))

	var root := Node3D.new()
	root.name = "Optic_" + id
	root.position = pos
	add_child(root)

	var turret := Node3D.new()
	turret.position = Vector3(0.0, hub_h, 0.0)
	root.add_child(turret)

	var rec_data := {
		"id": id,
		"type": typ,
		"temple_id": temple_id,
		"pos": pos,
		"hub_h": hub_h,
		"yaw_deg": yaw,
		"start_yaw_deg": yaw,
		"sol_yaw_deg": float(cfg.get("sol_yaw_deg", yaw)),
		"pitch_deg": pitch,
		"start_pitch_deg": pitch,
		"sol_pitch_deg": float(cfg.get("sol_pitch_deg", pitch)),
		"pitch_presets": cfg.get("pitch_presets", []),
		"rotatable": bool(cfg.get("rotatable", false)),
		"portable": bool(cfg.get("portable", false)),
		"socket_id": String(cfg.get("socket_id", "")),
		"start_socket_id": String(cfg.get("socket_id", "")),
		"sol_socket_id": String(cfg.get("sol_socket_id", "")),
		"emit_color": emit_color,
		"enabled": bool(cfg.get("enabled", true)),
		"start_enabled": bool(cfg.get("enabled", true)),
		"filter_color": String(cfg.get("filter_color", "WHITE")),
		"need_color": String(cfg.get("need_color", "ANY")),
		"out_offsets_deg": cfg.get("out_offsets_deg", [-45.0, 45.0]),
		"max_range": float(cfg.get("max_range", DEFAULT_MAX_RANGE)),
		"snap_targets": cfg.get("snap_targets", []), # optional whitelist; empty = any valid node
		"hint_text": String(cfg.get("hint_text", "")),
		"elev_min_y": float(cfg.get("elev_min_y", pos.y)),
		"elev_max_y": float(cfg.get("elev_max_y", pos.y)),
		"elevated": bool(cfg.get("elevated", true)),
		"start_elevated": bool(cfg.get("elevated", true)),
		"elev_target_y": float(cfg.get("elev_max_y", pos.y)) if bool(cfg.get("elevated", true)) else float(cfg.get("elev_min_y", pos.y)),
		"root": root,
		"turret": turret,
		"dish": null,
		"glow_mat": null,
		"base_ring_mat": null,
		"lit": false,
		"received_color": "",
		"lit_inputs": [],
		"snapped_out": false,
		"carried": false,
		"start_pos": pos,
	}

	_build_node_mesh(rec_data)

	nodes[id] = rec_data
	node_order.append(id)

	var sid := String(rec_data["socket_id"])
	if sid != "" and sockets.has(sid):
		sockets[sid]["occupied_id"] = id

	if typ == "receiver":
		if not temple_receivers.has(temple_id):
			temple_receivers[temple_id] = []
		(temple_receivers[temple_id] as Array).append(id)
		temple_solved_map[temple_id] = false

	_sync_turret_rotation(rec_data)
	return rec_data


func _build_node_mesh(d: Dictionary) -> void:
	var root := d["root"] as Node3D
	var turret := d["turret"] as Node3D
	var typ := String(d["type"])
	var hub_h := float(d["hub_h"])
	var glow_col := color_value(String(d["emit_color"]))

	# Heavy sandstone pedestal scaled cleanly to hub_h (strictly grounded at local y=0!)
	var ped_h := maxf(0.60, hub_h - 0.34)
	var ped_base := MeshInstance3D.new()
	var pb := CylinderMesh.new()
	pb.top_radius = 0.62
	pb.bottom_radius = 0.78
	pb.height = 0.24
	pb.radial_segments = 8
	ped_base.mesh = pb
	ped_base.material_override = _dark_stone_mat
	ped_base.position = Vector3(0.0, 0.12, 0.0)
	root.add_child(ped_base)

	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.34
	sm.bottom_radius = 0.44
	sm.height = ped_h
	sm.radial_segments = 8
	shaft.mesh = sm
	shaft.material_override = _stone_mat
	shaft.position = Vector3(0.0, 0.20 + ped_h * 0.5, 0.0)
	root.add_child(shaft)

	# Brass rotatable collar ring
	var collar_mat := _gold_mat.duplicate() as StandardMaterial3D
	if bool(d["rotatable"]) or bool(d["portable"]):
		collar_mat.emission_enabled = true
		collar_mat.emission = Color(1.0, 0.80, 0.30)
		collar_mat.emission_energy_multiplier = 0.32
	var collar := MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = 0.38
	cm.outer_radius = 0.48
	cm.rings = 16
	collar.mesh = cm
	collar.material_override = collar_mat
	collar.position = Vector3(0.0, hub_h - 0.26, 0.0)
	collar.scale = Vector3(1.0, 0.36, 1.0)
	root.add_child(collar)
	d["base_ring_mat"] = collar_mat

	match typ:
		"emitter":
			var emit_m := _std_mat(glow_col, 0.14, 0.08, glow_col, 2.5 if bool(d["enabled"]) else 0.18)
			d["glow_mat"] = emit_m
			var housing := MeshInstance3D.new()
			var hb := BoxMesh.new()
			hb.size = Vector3(0.68, 0.72, 0.68)
			housing.mesh = hb
			housing.material_override = _bronze_mat
			turret.add_child(housing)
			var orb := MeshInstance3D.new()
			var om := SphereMesh.new()
			om.radius = 0.28
			om.height = 0.56
			om.radial_segments = 16
			orb.mesh = om
			orb.material_override = emit_m
			orb.position = Vector3(0.0, 0.0, 0.18)
			turret.add_child(orb)
			_add_direction_vane(turret, glow_col)

		"mirror", "elevator_mirror":
			var is_elev := (typ == "elevator_mirror")
			# Mirror swivel cradle + bronze angled dish that auto-bisects rays visually!
			var dish_pivot := Node3D.new()
			dish_pivot.name = "MirrorDish"
			turret.add_child(dish_pivot)
			var frame := MeshInstance3D.new()
			var fm := CylinderMesh.new()
			fm.top_radius = 0.56
			fm.bottom_radius = 0.56
			fm.height = 0.09
			fm.radial_segments = 18
			frame.mesh = fm
			frame.material_override = _std_mat(Color(0.28, 0.64, 0.88), 0.24, 0.86) if is_elev else _gold_mat
			frame.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			dish_pivot.add_child(frame)
			var glass := MeshInstance3D.new()
			var gm := CylinderMesh.new()
			gm.top_radius = 0.45
			gm.bottom_radius = 0.45
			gm.height = 0.11
			gm.radial_segments = 18
			var gmat := _std_mat(Color(0.86, 0.94, 1.0) if is_elev else Color(0.98, 0.92, 0.76), 0.08, 0.92, Color(0.32, 0.76, 1.0) if is_elev else Color(1.0, 0.86, 0.50), 0.42)
			glass.mesh = gm
			glass.material_override = gmat
			glass.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			dish_pivot.add_child(glass)
			d["dish"] = dish_pivot
			d["glow_mat"] = gmat
			# Crisp brass aiming vane & arrow pointing straight along outgoing ray!
			_add_direction_vane(turret, Color(0.36, 0.84, 1.0) if is_elev else Color(1.0, 0.86, 0.44))
			# Floating decorative side brackets
			for sx in [-0.50, 0.50]:
				var arm := MeshInstance3D.new()
				var ab := BoxMesh.new()
				ab.size = Vector3(0.08, 0.46, 0.14)
				arm.mesh = ab
				arm.material_override = _bronze_mat
				arm.position = Vector3(sx, -0.06, 0.0)
				turret.add_child(arm)

		"splitter":
			var sp_m := _std_mat(Color(0.88, 0.96, 1.0), 0.08, 0.16, Color(0.76, 0.90, 1.0), 0.95, 0.84)
			d["glow_mat"] = sp_m
			var prism := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.06
			pm.bottom_radius = 0.52
			pm.height = 0.86
			pm.radial_segments = 3
			prism.mesh = pm
			prism.material_override = sp_m
			prism.position = Vector3(0.0, 0.08, 0.0)
			turret.add_child(prism)
			# Dual brass outlet pointers showing exact split angles!
			var offs: Array = d["out_offsets_deg"]
			for ov in offs:
				var od := float(ov)
				var arm_n := Node3D.new()
				arm_n.rotation_degrees = Vector3(0.0, od, 0.0)
				turret.add_child(arm_n)
				_add_direction_vane(arm_n, Color(1.0, 0.92, 0.62), 0.72)

		"filter":
			var fc := color_value(String(d["filter_color"]))
			var fm := _std_mat(fc, 0.10, 0.10, fc, 1.45, 0.78)
			d["glow_mat"] = fm
			var slab := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(0.74, 0.92, 0.18)
			slab.mesh = sb
			slab.material_override = fm
			turret.add_child(slab)
			for sx in [-0.41, 0.41]:
				var post := MeshInstance3D.new()
				var pb2 := BoxMesh.new()
				pb2.size = Vector3(0.09, 1.02, 0.24)
				post.mesh = pb2
				post.material_override = _bronze_mat
				post.position = Vector3(sx, 0.0, 0.0)
				turret.add_child(post)
			_add_direction_vane(turret, fc)
			if bool(d["portable"]):
				# Handle ring indicating E pick up / place!
				var hring := MeshInstance3D.new()
				var htm := TorusMesh.new()
				htm.inner_radius = 0.22
				htm.outer_radius = 0.27
				htm.rings = 16
				hring.mesh = htm
				hring.material_override = _gold_mat
				hring.position = Vector3(0.0, 0.62, 0.0)
				hring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				turret.add_child(hring)

		"mixer":
			var mm := _std_mat(Color(0.92, 0.88, 0.98), 0.10, 0.12, Color(0.84, 0.78, 1.0), 0.60, 0.88)
			d["glow_mat"] = mm
			var core := MeshInstance3D.new()
			var om := SphereMesh.new()
			om.radius = 0.42
			om.height = 0.84
			om.radial_segments = 16
			core.mesh = om
			core.material_override = mm
			turret.add_child(core)
			for rot_a in [Vector3(25.0, 0.0, 0.0), Vector3(-25.0, 90.0, 90.0)]:
				var gr := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.50
				tm.outer_radius = 0.56
				tm.rings = 24
				gr.mesh = tm
				gr.material_override = _gold_mat
				gr.rotation_degrees = rot_a
				turret.add_child(gr)
			_add_direction_vane(turret, Color(0.94, 0.74, 1.0))

		"receiver":
			var nc := String(d["need_color"])
			var rc := color_value("WHITE" if nc == "ANY" else nc)
			var rm := _std_mat(rc.darkened(0.32), 0.18, 0.16, rc, 0.35)
			d["glow_mat"] = rm
			# Tall sundial crystal obelisk stele
			var cry := MeshInstance3D.new()
			var cr_m := CylinderMesh.new()
			cr_m.top_radius = 0.05
			cr_m.bottom_radius = 0.44
			cr_m.height = 1.24
			cr_m.radial_segments = 6
			cry.mesh = cr_m
			cry.material_override = rm
			cry.position = Vector3(0.0, 0.22, 0.0)
			turret.add_child(cry)
			var halo := MeshInstance3D.new()
			var hm := TorusMesh.new()
			hm.inner_radius = 0.58
			hm.outer_radius = 0.68
			hm.rings = 24
			halo.mesh = hm
			halo.material_override = _std_mat(rc, 0.25, 0.45, rc, 0.90)
			halo.position = Vector3(0.0, 0.08, 0.0)
			halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			turret.add_child(halo)


func _add_direction_vane(parent: Node3D, col: Color, dist := 0.64) -> void:
	var shaft := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.07, 0.07, dist)
	shaft.mesh = sb
	var vm := _std_mat(col, 0.20, 0.50, col, 1.25)
	shaft.material_override = vm
	shaft.position = Vector3(0.0, -0.34, dist * 0.5 + 0.12)
	parent.add_child(shaft)
	var tip := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01
	cm.bottom_radius = 0.14
	cm.height = 0.26
	cm.radial_segments = 4
	tip.mesh = cm
	tip.material_override = vm
	tip.position = Vector3(0.0, -0.34, dist + 0.24)
	tip.rotation_degrees = Vector3(90.0, 45.0, 0.0)
	parent.add_child(tip)


func _sync_turret_rotation(d: Dictionary) -> void:
	var turret := d["turret"] as Node3D
	var yaw := deg_to_rad(float(d["yaw_deg"]))
	var pitch := deg_to_rad(float(d["pitch_deg"]))
	turret.rotation = Vector3(-pitch, yaw, 0.0)


func get_node_hub_pos(id: String) -> Vector3:
	if not nodes.has(id):
		return Vector3.ZERO
	var d: Dictionary = nodes[id]
	var r := d["root"] as Node3D
	return r.position + Vector3(0.0, float(d["hub_h"]), 0.0)


# ---------- Interactive Controls ----------

func rotate_node(id: String, delta_deg: float) -> bool:
	if not nodes.has(id):
		return false
	var d: Dictionary = nodes[id]
	if not bool(d["rotatable"]) or bool(d["carried"]):
		return false
	d["yaw_deg"] = fposmod(float(d["yaw_deg"]) + delta_deg, 360.0)
	_sync_turret_rotation(d)
	trace_all(true)
	state_changed.emit()
	return true


func cycle_pitch(id: String) -> bool:
	if not nodes.has(id):
		return false
	var d: Dictionary = nodes[id]
	var presets: Array = d["pitch_presets"]
	if presets.is_empty():
		return false
	var cur := float(d["pitch_deg"])
	var best_idx := 0
	var best_diff := 999.0
	for i in range(presets.size()):
		var diff := absf(float(presets[i]) - cur)
		if diff < best_diff:
			best_diff = diff
			best_idx = i
	var next_idx := (best_idx + 1) % presets.size()
	d["pitch_deg"] = float(presets[next_idx])
	_sync_turret_rotation(d)
	trace_all(true)
	state_changed.emit()
	return true


func set_node_angles(id: String, yaw_deg: float, pitch_deg := -999.0) -> void:
	if not nodes.has(id):
		return
	var d: Dictionary = nodes[id]
	d["yaw_deg"] = fposmod(yaw_deg, 360.0)
	if pitch_deg > -900.0:
		d["pitch_deg"] = pitch_deg
	_sync_turret_rotation(d)


func set_node_enabled(id: String, enabled: bool) -> void:
	if not nodes.has(id):
		return
	var d: Dictionary = nodes[id]
	d["enabled"] = enabled
	var gm := d["glow_mat"] as StandardMaterial3D
	if gm != null and String(d["type"]) == "emitter":
		gm.emission_energy_multiplier = 2.6 if enabled else 0.16


func pickup_node(id: String) -> bool:
	if carried_id != "" or not nodes.has(id):
		return false
	var d: Dictionary = nodes[id]
	if not bool(d["portable"]):
		return false
	var old_sid := String(d["socket_id"])
	if old_sid != "" and sockets.has(old_sid):
		sockets[old_sid]["occupied_id"] = ""
	d["socket_id"] = ""
	d["carried"] = true
	carried_id = id
	(d["root"] as Node3D).visible = false
	trace_all(true)
	state_changed.emit()
	return true


func place_carried_in_socket(socket_id: String) -> bool:
	if carried_id == "" or not sockets.has(socket_id):
		return false
	var sock: Dictionary = sockets[socket_id]
	if String(sock["occupied_id"]) != "":
		return false
	var acc := String(sock["accepts_id"])
	if acc != "" and acc != carried_id:
		return false
	var d: Dictionary = nodes[carried_id]
	var sp: Vector3 = sock["pos"]
	d["pos"] = sp
	d["socket_id"] = socket_id
	d["carried"] = false
	var r := d["root"] as Node3D
	r.position = sp
	r.visible = true
	sock["occupied_id"] = carried_id
	carried_id = ""
	trace_all(true)
	state_changed.emit()
	return true


func trigger_plate(plate_id: String) -> bool:
	if not pressure_plates.has(plate_id):
		return false
	var pl: Dictionary = pressure_plates[plate_id]
	if bool(pl["active"]):
		return false
	pl["active"] = true
	var pm := pl["mat"] as StandardMaterial3D
	pm.albedo_color = Color(0.28, 1.0, 0.78)
	pm.emission = Color(0.24, 1.0, 0.80)
	pm.emission_energy_multiplier = 2.4
	(pl["pad_mesh"] as MeshInstance3D).position.y = 0.14
	var tids: Array = pl["trigger_ids"]
	for tid_v in tids:
		var tid := String(tid_v)
		if nodes.has(tid):
			nodes[tid]["elevated"] = true
			nodes[tid]["elev_target_y"] = float(nodes[tid]["elev_max_y"])
	state_changed.emit()
	return true


func step_dynamic(delta: float, player_pos: Vector3) -> void:
	_pulse_phase += delta
	# Smooth elevator mirror vertical movement + re-trace only while moving
	var moved := false
	for id in node_order:
		var d: Dictionary = nodes[id]
		if String(d["type"]) == "elevator_mirror":
			var r := d["root"] as Node3D
			var ty := float(d["elev_target_y"])
			if absf(r.position.y - ty) > 0.01:
				r.position.y = move_toward(r.position.y, ty, delta * 2.2)
				d["pos"] = r.position
				moved = true
	if moved:
		trace_all(true)

	# Check pressure plates automatically!
	for pid in pressure_plates:
		var pl: Dictionary = pressure_plates[pid]
		if not bool(pl["active"]):
			var pp: Vector3 = pl["pos"]
			var hd := Vector2(player_pos.x - pp.x, player_pos.z - pp.z).length()
			if hd <= float(pl["radius"]) and absf(player_pos.y - pp.y) < 1.35:
				trigger_plate(pid)

	# Animate traveling light pulses along active beams
	for item in _pulse_pool:
		var mesh := item["node"] as MeshInstance3D
		if mesh.visible:
			var a: Vector3 = item["a"]
			var b: Vector3 = item["b"]
			var seg_len: float = float(item["len"])
			var u := fposmod(_pulse_phase * 2.2 / maxf(seg_len, 1.5) + float(item["phase"]), 1.0)
			mesh.position = a.lerp(b, u)

	# Animate Sundial Hint pulsing
	if _hint_timer > 0.0:
		_hint_timer -= delta
		var alpha := clampf(_hint_timer / 1.2, 0.0, 1.0)
		var pulse := 0.65 + 0.35 * sin(_pulse_phase * 7.5)
		_hint_pulse_mat.albedo_color.a = 0.85 * alpha * pulse
		_hint_pulse_mat.emission_energy_multiplier = 2.6 * pulse
		_hint_arrow_mat.albedo_color.a = 0.92 * alpha
		if _hint_timer <= 0.0:
			_hint_root.visible = false


# ---------- Exact Ray-AABB & Ray-Sphere Intersection ----------

static func ray_aabb_t(orig: Vector3, dir: Vector3, aabb: AABB, max_dist: float) -> float:
	var tmin := 0.0
	var tmax := max_dist
	for axis in range(3):
		var o := orig[axis]
		var d := dir[axis]
		var bmin := aabb.position[axis]
		var bmax := aabb.end[axis]
		if absf(d) < 0.00001:
			if o < bmin or o > bmax:
				return -1.0
		else:
			var inv := 1.0 / d
			var t1 := (bmin - o) * inv
			var t2 := (bmax - o) * inv
			if t1 > t2:
				var tmp := t1; t1 = t2; t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return -1.0
	return tmin if tmin >= 0.0 else -1.0


static func ray_sphere_t(orig: Vector3, dir: Vector3, center: Vector3, radius: float, max_dist: float) -> float:
	var oc := orig - center
	var b := oc.dot(dir)
	var c := oc.dot(oc) - radius * radius
	var disc := b * b - c
	if disc < 0.0:
		return -1.0
	var t := -b - sqrt(disc)
	if t >= 0.15 and t <= max_dist:
		return t
	return -1.0


func _is_blocked(orig: Vector3, target: Vector3) -> bool:
	var v := target - orig
	var dist := v.length()
	if dist < 0.1:
		return false
	var dir := v / dist
	for bl in blockers:
		var t := ray_aabb_t(orig, dir, bl["aabb"] as AABB, dist - 0.15)
		if t >= 0.0:
			return true
	return false


func _cast_beam(src_id: String, orig: Vector3, base_dir: Vector3, max_range: float) -> Dictionary:
	var best_dir := base_dir.normalized()
	var snapped_id := ""
	var best_ang := SNAP_ANGLE_DEG + 0.01

	# 1. Check ±7° magnetic snap against valid unobstructed optic nodes (nearest in-cone wins!)
	var src_d: Dictionary = nodes[src_id]
	var allow_list: Array = src_d["snap_targets"]
	var best_dist := INF
	for dst_id in node_order:
		if dst_id == src_id:
			continue
		var dst: Dictionary = nodes[dst_id]
		if bool(dst["carried"]):
			continue
		if String(dst["type"]) == "emitter":
			continue
		if not allow_list.is_empty() and not allow_list.has(dst_id):
			continue
		if allow_list.is_empty() and int(src_d["temple_id"]) != 0 and int(dst["temple_id"]) != int(src_d["temple_id"]):
			continue
		var hub := get_node_hub_pos(dst_id)
		var to_h := hub - orig
		var dist := to_h.length()
		if dist < 0.4 or dist > max_range:
			continue
		var cand_dir := to_h / dist
		var ang := rad_to_deg(acos(clampf(base_dir.normalized().dot(cand_dir), -1.0, 1.0)))
		if ang <= SNAP_ANGLE_DEG:
			# Prefer nearer node along the beam; if nearly same distance, prefer smaller angle!
			var better := (dist < best_dist - 0.5) or (absf(dist - best_dist) <= 0.5 and ang < best_ang)
			if better and not _is_blocked(orig, hub):
				best_ang = ang
				best_dist = dist
				best_dir = cand_dir
				snapped_id = dst_id

	# 2. Trace against all blockers
	var hit_t := max_range
	var hit_id := ""
	var hit_pos := orig + best_dir * max_range
	for bl in blockers:
		var t := ray_aabb_t(orig, best_dir, bl["aabb"] as AABB, hit_t)
		if t >= 0.0 and t < hit_t:
			hit_t = t
			hit_pos = orig + best_dir * t

	# 3. Trace against ALL optic hubs so a beam NEVER passes through a closer optic node!
	for dst_id in node_order:
		if dst_id == src_id:
			continue
		var dst: Dictionary = nodes[dst_id]
		if bool(dst["carried"]) or String(dst["type"]) == "emitter":
			continue
		var hub := get_node_hub_pos(dst_id)
		var t := -1.0
		if dst_id == snapped_id:
			t = orig.distance_to(hub)
			if t > hit_t + 0.05:
				t = -1.0
		else:
			t = ray_sphere_t(orig, best_dir, hub, HUB_RADIUS, hit_t)
		if t >= 0.0 and t < hit_t:
			hit_t = t
			hit_pos = hub
			hit_id = dst_id

	# 4. Stop beams cleanly against sand dunes / terrain slopes (never pierce hills!)
	if ground_height_fn.is_valid() and hit_t > 0.75:
		var march_end := hit_t - (0.35 if hit_id != "" else 0.0)
		var step := 0.45
		var t_cur := 0.65
		var prev_t := 0.65
		var prev_clear := true
		while t_cur <= march_end:
			var mp := orig + best_dir * t_cur
			var gy := float(ground_height_fn.call(mp.x, mp.z))
			var clear := (mp.y - gy) > 0.08
			if not clear and prev_clear:
				var lo := prev_t
				var hi := t_cur
				for _ri in range(4):
					var mid := (lo + hi) * 0.5
					var mid_p := orig + best_dir * mid
					var mid_gy := float(ground_height_fn.call(mid_p.x, mid_p.z))
					if (mid_p.y - mid_gy) > 0.08:
						lo = mid
					else:
						hi = mid
				hit_t = lo
				hit_pos = orig + best_dir * hit_t
				hit_id = ""
				break
			prev_t = t_cur
			prev_clear = clear
			t_cur += step

	return {
		"src": src_id,
		"dst": hit_id,
		"snapped": snapped_id != "" and hit_id == snapped_id,
		"orig": orig,
		"end": hit_pos,
		"dir": best_dir,
	}


# ---------- Fixed-Point Multi-Pass Solver ----------

func trace_all(emit_fx := true) -> void:
	# Reset visual/logical receive state
	var prev_edges := _last_edges.duplicate()
	var prev_lit := _last_lit.duplicate()
	var new_edges: Dictionary = {}
	var segments: Array[Dictionary] = []
	var mirror_in_dirs: Dictionary = {} # node_id -> Vector3
	var mirror_out_dirs: Dictionary = {} # node_id -> Vector3
	var mixer_inputs: Dictionary = {}   # node_id -> Array[String]
	var mixer_prev_out: Dictionary = {} # fixed-point comparison

	for id in node_order:
		var d: Dictionary = nodes[id]
		d["lit"] = false
		d["received_color"] = ""
		d["lit_inputs"] = []
		d["snapped_out"] = false
		if String(d["type"]) == "mixer":
			mixer_prev_out[id] = ""

	# Fixed-point iterations let mixers gather 2+ colored inputs and propagate synthesized colors!
	for _pass_i in range(MAX_TRACE_PASSES):
		segments.clear()
		new_edges.clear()
		mirror_in_dirs.clear()
		mirror_out_dirs.clear()
		mixer_inputs.clear()
		for id in node_order:
			var nd: Dictionary = nodes[id]
			nd["lit"] = false
			nd["received_color"] = ""
			nd["lit_inputs"] = []
			nd["snapped_out"] = false

		var queue: Array[Dictionary] = []
		for id in node_order:
			var d: Dictionary = nodes[id]
			if String(d["type"]) == "emitter" and bool(d["enabled"]) and not bool(d["carried"]):
				queue.append({
					"src": id,
					"color": String(d["emit_color"]),
					"dir": dir_from_angles(float(d["yaw_deg"]), float(d["pitch_deg"])),
					"depth": 0,
					"visited": {id: true},
				})

		var step_count := 0
		while not queue.is_empty() and step_count < 160:
			step_count += 1
			var ray: Dictionary = queue.pop_front()
			var src_id := String(ray["src"])
			var col_key := String(ray["color"])
			var dir: Vector3 = ray["dir"]
			var depth := int(ray["depth"])
			var visited: Dictionary = ray["visited"]
			if depth >= MAX_RAY_DEPTH:
				continue

			var src_d: Dictionary = nodes[src_id]
			var orig := get_node_hub_pos(src_id)
			var hit := _cast_beam(src_id, orig, dir, float(src_d["max_range"]))
			var dst_id := String(hit["dst"])
			var snapped := bool(hit["snapped"])
			if snapped:
				src_d["snapped_out"] = true
			if not mirror_out_dirs.has(src_id):
				mirror_out_dirs[src_id] = hit["dir"]

			segments.append({
				"src": src_id,
				"dst": dst_id,
				"color": col_key,
				"a": hit["orig"],
				"b": hit["end"],
				"snapped": snapped,
			})
			if dst_id == "":
				continue
			new_edges[src_id + "->" + dst_id] = true

			var dst: Dictionary = nodes[dst_id]
			if not mirror_in_dirs.has(dst_id):
				mirror_in_dirs[dst_id] = -(hit["dir"] as Vector3)

			var dtyp := String(dst["type"])
			if dtyp == "receiver":
				var need := String(dst["need_color"])
				dst["received_color"] = col_key
				if need == "ANY" or need == col_key:
					dst["lit"] = true
				continue

			if dtyp == "mixer":
				if not mixer_inputs.has(dst_id):
					mixer_inputs[dst_id] = []
				var arr: Array = mixer_inputs[dst_id]
				if not arr.has(col_key):
					arr.append(col_key)
				dst["lit_inputs"] = arr.duplicate()
				var combined := _combine_untyped(arr)
				dst["received_color"] = combined
				dst["lit"] = (combined != "")
				continue

			if visited.has(dst_id):
				continue
			var next_visited := visited.duplicate()
			next_visited[dst_id] = true

			match dtyp:
				"mirror", "elevator_mirror":
					queue.append({
						"src": dst_id,
						"color": col_key,
						"dir": dir_from_angles(float(dst["yaw_deg"]), float(dst["pitch_deg"])),
						"depth": depth + 1,
						"visited": next_visited,
					})
				"filter":
					var out_col := String(dst["filter_color"])
					queue.append({
						"src": dst_id,
						"color": out_col,
						"dir": dir_from_angles(float(dst["yaw_deg"]), float(dst["pitch_deg"])),
						"depth": depth + 1,
						"visited": next_visited,
					})
				"splitter":
					var offs: Array = dst["out_offsets_deg"]
					for ov in offs:
						queue.append({
							"src": dst_id,
							"color": col_key,
							"dir": dir_from_angles(float(dst["yaw_deg"]) + float(ov), float(dst["pitch_deg"])),
							"depth": depth + 1,
							"visited": next_visited,
						})

		# Propagate mixer outputs once all inputs in this pass are gathered!
		var changed := false
		for mid in mixer_prev_out:
			var arr2: Array = mixer_inputs.get(mid, [])
			var synth := _combine_untyped(arr2)
			if synth != String(mixer_prev_out[mid]):
				mixer_prev_out[mid] = synth
				changed = true

		# Emit rays out of every active mixer using its synthesized color!
		for mid in mixer_prev_out:
			var synth2 := String(mixer_prev_out[mid])
			if synth2 == "":
				continue
			var md: Dictionary = nodes[mid]
			if bool(md["carried"]):
				continue
			var m_orig := get_node_hub_pos(mid)
			var m_dir := dir_from_angles(float(md["yaw_deg"]), float(md["pitch_deg"]))
			var m_hit := _cast_beam(mid, m_orig, m_dir, float(md["max_range"]))
			var m_dst := String(m_hit["dst"])
			if bool(m_hit["snapped"]):
				md["snapped_out"] = true
			segments.append({
				"src": mid,
				"dst": m_dst,
				"color": synth2,
				"a": m_hit["orig"],
				"b": m_hit["end"],
				"snapped": bool(m_hit["snapped"]),
			})
			if m_dst != "":
				new_edges[mid + "->" + m_dst] = true
				var mdst: Dictionary = nodes[m_dst]
				if String(mdst["type"]) == "receiver":
					mdst["received_color"] = synth2
					var need2 := String(mdst["need_color"])
					if need2 == "ANY" or need2 == synth2:
						mdst["lit"] = true

		if not changed:
			break

	_last_active_beams = segments
	_update_visuals(segments, mirror_in_dirs, mirror_out_dirs)

	# Emit signals for new snaps, newly lit receivers & solved temples
	var new_lit: Dictionary = {}
	for id in node_order:
		var nd2: Dictionary = nodes[id]
		if String(nd2["type"]) == "receiver":
			new_lit[id] = bool(nd2["lit"])

	if emit_fx:
		for ek in new_edges:
			if not prev_edges.has(ek):
				var parts := String(ek).split("->")
				if parts.size() == 2:
					var sd_node: Dictionary = nodes.get(parts[0], {})
					if bool(sd_node.get("snapped_out", false)):
						snap_locked.emit(parts[0], parts[1], String(sd_node.get("received_color", "WHITE")))
		for rid in new_lit:
			if bool(new_lit[rid]) and not bool(prev_lit.get(rid, false)):
				var rd: Dictionary = nodes[rid]
				receiver_lit.emit(rid, int(rd["temple_id"]), String(rd["received_color"]))

	for tid_v in temple_receivers:
		var tid := int(tid_v)
		var rids: Array = temple_receivers[tid]
		var all_ok := not rids.is_empty()
		for rid_v in rids:
			if not bool(nodes[String(rid_v)]["lit"]):
				all_ok = false
				break
		var was_solved := bool(temple_solved_map.get(tid, false))
		temple_solved_map[tid] = all_ok
		if emit_fx and all_ok and not was_solved:
			temple_solved.emit(tid)

	_last_edges = new_edges
	_last_lit = new_lit


func _combine_untyped(arr: Array) -> String:
	var typed: Array[String] = []
	for v in arr:
		typed.append(String(v))
	return combine_colors(typed)


func _update_visuals(segments: Array[Dictionary], in_dirs: Dictionary, out_dirs: Dictionary) -> void:
	# 1. Update optic node materials & auto-bisect concave mirror dishes!
	for id in node_order:
		var d: Dictionary = nodes[id]
		var typ := String(d["type"])
		var gm := d["glow_mat"] as StandardMaterial3D
		if gm != null:
			match typ:
				"receiver":
					var lit := bool(d["lit"])
					var nc := String(d["need_color"])
					var col := color_value(String(d["received_color"]) if lit else ("WHITE" if nc == "ANY" else nc))
					gm.albedo_color = col if lit else col.darkened(0.38)
					gm.emission = col
					gm.emission_energy_multiplier = 3.2 if lit else 0.35
				"mixer":
					var rc := String(d["received_color"])
					if rc != "":
						var mc := color_value(rc)
						gm.albedo_color = mc
						gm.emission = mc
						gm.emission_energy_multiplier = 2.6
					else:
						gm.albedo_color = Color(0.92, 0.88, 0.98, 0.86)
						gm.emission = Color(0.84, 0.78, 1.0)
						gm.emission_energy_multiplier = 0.45
				"mirror", "elevator_mirror":
					gm.emission_energy_multiplier = 1.45 if bool(d["snapped_out"]) else 0.42
				"emitter":
					gm.emission_energy_multiplier = 2.8 if bool(d["enabled"]) else 0.16

		# Dynamic physical mirror normal bisection!
		if (typ == "mirror" or typ == "elevator_mirror") and d["dish"] != null:
			var dish := d["dish"] as Node3D
			if in_dirs.has(id) and out_dirs.has(id):
				var vin: Vector3 = in_dirs[id]
				var vout: Vector3 = out_dirs[id]
				var nrm := (vin + vout)
				if nrm.length_squared() > 0.01:
					nrm = nrm.normalized()
					# Convert world normal to turret local space
					var turret := d["turret"] as Node3D
					var loc_n := turret.global_basis.inverse() * nrm if is_inside_tree() else turret.basis.inverse() * nrm
					if loc_n.length_squared() > 0.001:
						var q := Quaternion(Vector3.BACK, loc_n.normalized())
						dish.basis = Basis(q)
				else:
					dish.basis = Basis.IDENTITY
			else:
				dish.basis = Basis.IDENTITY

	# 2. Ensure volumetric beam pool capacity
	var need_n := segments.size()
	while _beam_pool.size() < need_n:
		_beam_pool.append(_create_beam_entry())
		_flare_pool.append(_create_flare_entry())
		_pulse_pool.append(_create_pulse_entry())

	for i in range(_beam_pool.size()):
		var b_entry: Dictionary = _beam_pool[i]
		var f_entry: Dictionary = _flare_pool[i]
		var p_entry: Dictionary = _pulse_pool[i]
		var active := i < need_n
		(b_entry["root"] as Node3D).visible = active
		(f_entry["node"] as MeshInstance3D).visible = active
		(p_entry["node"] as MeshInstance3D).visible = active
		if not active:
			continue

		var seg: Dictionary = segments[i]
		var a: Vector3 = seg["a"]
		var b: Vector3 = seg["b"]
		var col_key := String(seg["color"])
		var snapped := bool(seg["snapped"])
		var vec := b - a
		var length := vec.length()
		if length < 0.05:
			(b_entry["root"] as Node3D).visible = false
			(f_entry["node"] as MeshInstance3D).visible = false
			(p_entry["node"] as MeshInstance3D).visible = false
			continue

		var br := b_entry["root"] as Node3D
		var dir := vec / length
		var is_surface_hit := (String(seg["dst"]) == "")
		var b_vis := (b - dir * 0.14) if (is_surface_hit and length > 0.30) else b
		var vis_len := maxf(0.05, a.distance_to(b_vis))
		var mid := (a + b_vis) * 0.5
		br.position = mid
		var up := Vector3.UP if absf(dir.y) < 0.96 else Vector3.RIGHT
		br.basis = Basis.looking_at(dir, up)

		var core := b_entry["core"] as MeshInstance3D
		var halo := b_entry["halo"] as MeshInstance3D
		var thick_mul := 1.28 if snapped else 1.0
		# CylinderMesh height axis is LOCAL Y (rotated 90° X to align with Z), so scale Y by length!
		core.scale = Vector3(thick_mul, vis_len, thick_mul)
		halo.scale = Vector3(thick_mul * 1.20, vis_len, thick_mul * 1.20)
		core.material_override = _get_beam_core_mat(col_key)
		halo.material_override = _get_beam_halo_mat(col_key)

		var fn := f_entry["node"] as MeshInstance3D
		fn.position = (b - dir * 0.18) if (is_surface_hit and length > 0.30) else b
		fn.scale = Vector3.ONE * (1.28 if snapped else 0.85)
		fn.material_override = _get_flare_mat(col_key)

		var pn := p_entry["node"] as MeshInstance3D
		p_entry["a"] = a
		p_entry["b"] = b_vis
		p_entry["len"] = vis_len
		pn.material_override = _get_beam_core_mat(col_key)


func _create_beam_entry() -> Dictionary:
	var root := Node3D.new()
	_beam_root.add_child(root)

	var core_m := CylinderMesh.new()
	core_m.top_radius = 0.075
	core_m.bottom_radius = 0.075
	core_m.height = 1.0
	core_m.radial_segments = 10
	var core := MeshInstance3D.new()
	core.mesh = core_m
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)

	var halo_m := CylinderMesh.new()
	halo_m.top_radius = 0.22
	halo_m.bottom_radius = 0.22
	halo_m.height = 1.0
	halo_m.radial_segments = 12
	var halo := MeshInstance3D.new()
	halo.mesh = halo_m
	halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)

	return {"root": root, "core": core, "halo": halo}


func _create_flare_entry() -> Dictionary:
	var qm := QuadMesh.new()
	qm.size = Vector2(1.45, 1.45)
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_root.add_child(mi)
	return {"node": mi}


func _create_pulse_entry() -> Dictionary:
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	sm.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_root.add_child(mi)
	return {"node": mi, "a": Vector3.ZERO, "b": Vector3.ZERO, "len": 1.0, "phase": fposmod(float(_pulse_pool.size()) * 0.37, 1.0)}


func _get_beam_core_mat(col_key: String) -> StandardMaterial3D:
	if _beam_core_mat_cache.has(col_key):
		return _beam_core_mat_cache[col_key] as StandardMaterial3D
	var c := color_value(col_key)
	var m := StandardMaterial3D.new()
	m.albedo_color = c.lerp(Color.WHITE, 0.55)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 4.2
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_core_mat_cache[col_key] = m
	return m


func _get_beam_halo_mat(col_key: String) -> StandardMaterial3D:
	if _beam_halo_mat_cache.has(col_key):
		return _beam_halo_mat_cache[col_key] as StandardMaterial3D
	var c := color_value(col_key)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, 0.30)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.8
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_halo_mat_cache[col_key] = m
	return m


func _get_flare_mat(col_key: String) -> StandardMaterial3D:
	if _flare_mat_cache.has(col_key):
		return _flare_mat_cache[col_key] as StandardMaterial3D
	var c := color_value(col_key)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, 0.92)
	m.albedo_texture = _flare_tex
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 3.4
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	_flare_mat_cache[col_key] = m
	return m


# ---------- H-Key Sundial Hint Guide ----------

func show_sundial_hint(player_pos: Vector3) -> String:
	var target_info := find_next_hint_step()
	for ch in _hint_root.get_children():
		ch.queue_free()
	if target_info.is_empty():
		_hint_root.visible = false
		return "全部 5 座神殿均已点亮！绿洲已复苏，尽情冲沙畅游吧~"

	var tpos: Vector3 = target_info["pos"]
	var tmsg := String(target_info["msg"])
	var sol_dir: Vector3 = target_info["sol_dir"]

	# Glowing ground halo around target optic/plate/socket
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.05
	tm.outer_radius = 1.24
	tm.rings = 28
	ring.mesh = tm
	ring.material_override = _hint_pulse_mat
	ring.position = tpos + Vector3(0.0, 0.14, 0.0)
	ring.scale = Vector3(1.0, 0.24, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hint_root.add_child(ring)

	# Recommended direction arrow above target if rotating/aiming
	if sol_dir.length_squared() > 0.1:
		var arrow_root := Node3D.new()
		arrow_root.position = tpos + Vector3(0.0, 2.35, 0.0)
		arrow_root.basis = Basis.looking_at(sol_dir.normalized(), Vector3.UP)
		_hint_root.add_child(arrow_root)
		var ash := MeshInstance3D.new()
		var ab := BoxMesh.new()
		ab.size = Vector3(0.14, 0.12, 1.45)
		ash.mesh = ab
		ash.material_override = _hint_arrow_mat
		ash.position = Vector3(0.0, 0.0, -0.85)
		ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow_root.add_child(ash)
		var ac := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = 0.30
		cm.height = 0.56
		cm.radial_segments = 4
		ac.mesh = cm
		ac.material_override = _hint_arrow_mat
		ac.position = Vector3(0.0, 0.0, -1.80)
		ac.rotation_degrees = Vector3(-90.0, 45.0, 0.0)
		ac.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow_root.add_child(ac)

	# Dotted breadcrumb stepping stones from player toward target!
	var diff := tpos - player_pos
	var dist := Vector2(diff.x, diff.z).length()
	var dots := clampi(int(dist / 2.2), 2, 18)
	for i in range(1, dots):
		var u := float(i) / float(dots)
		var dp := player_pos.lerp(tpos, u)
		dp.y = lerpf(player_pos.y, tpos.y, u) + 0.32
		var dm := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.18
		sm.bottom_radius = 0.22
		sm.height = 0.08
		sm.radial_segments = 10
		dm.mesh = sm
		dm.material_override = _hint_pulse_mat
		dm.position = dp
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hint_root.add_child(dm)

	_hint_timer = 7.5
	_hint_root.visible = true
	return tmsg


func find_next_hint_step() -> Dictionary:
	for tid in [1, 2, 3, 4, 5]:
		if bool(temple_solved_map.get(tid, false)):
			continue
		# Special note for Temple 5 waiting on outer temples
		if tid == 5 and get_outer_solved_count() < 4:
			continue
		# 1. Check pressure plates for this temple
		for pid in pressure_plates:
			var pl: Dictionary = pressure_plates[pid]
			if int(pl["temple_id"]) == tid and not bool(pl["active"]):
				return {
					"node_id": pid,
					"temple_id": tid,
					"pos": pl["pos"],
					"sol_dir": Vector3.ZERO,
					"msg": "第 %d 殿指引：沿斜坡登上二层平台，踩下发光蓝石踏板升起聚光台！" % tid,
				}
		# 2. Check portable filters not yet in solution socket
		for id in node_order:
			var d: Dictionary = nodes[id]
			if int(d["temple_id"]) != tid:
				continue
			if bool(d["portable"]):
				var sol_s := String(d["sol_socket_id"])
				if sol_s != "" and String(d["socket_id"]) != sol_s:
					if carried_id == id and sockets.has(sol_s):
						return {
							"node_id": sol_s,
							"temple_id": tid,
							"pos": sockets[sol_s]["pos"],
							"sol_dir": Vector3.ZERO,
							"msg": "第 %d 殿指引：把怀中的琉璃滤色柱安放到发光石槽中（E）！" % tid,
						}
					return {
						"node_id": id,
						"temple_id": tid,
						"pos": d["pos"],
						"sol_dir": Vector3.ZERO,
						"msg": "第 %d 殿指引：靠近琉璃滤色柱按 E 拾取，搬到发光空石槽！" % tid,
					}
		# 3. Check rotatable/pitch-adjustable nodes not matching sol_yaw/sol_pitch
		for id in node_order:
			var d2: Dictionary = nodes[id]
			if int(d2["temple_id"]) != tid or not bool(d2["rotatable"]):
				continue
			var y_err := absf(wrapf(float(d2["yaw_deg"]) - float(d2["sol_yaw_deg"]), -180.0, 180.0))
			var p_err := absf(float(d2["pitch_deg"]) - float(d2["sol_pitch_deg"]))
			if y_err > 5.0 or p_err > 6.0:
				var msg := String(d2["hint_text"])
				if msg == "":
					if p_err > 6.0 and y_err <= 5.0:
						msg = "第 %d 殿指引：切换这座聚光台的仰角（E/Z），把光束射向二层折光镜！" % tid
					else:
						msg = "第 %d 殿指引：转动此处青铜镜柱（Q/T 或滚轮），对准金色箭头方向！" % tid
				return {
					"node_id": id,
					"temple_id": tid,
					"pos": d2["pos"],
					"sol_dir": dir_from_angles(float(d2["sol_yaw_deg"]), float(d2["sol_pitch_deg"])),
					"msg": msg,
				}
	return {}


# ---------- Queries, Reset & Probe Helpers ----------

func get_temple_solved_count() -> int:
	var c := 0
	for tid in [1, 2, 3, 4, 5]:
		if bool(temple_solved_map.get(tid, false)):
			c += 1
	return c


func get_outer_solved_count() -> int:
	var c := 0
	for tid in [1, 2, 3, 4]:
		if bool(temple_solved_map.get(tid, false)):
			c += 1
	return c


func is_temple_solved(tid: int) -> bool:
	return bool(temple_solved_map.get(tid, false))


func get_active_beam_count() -> int:
	return _last_active_beams.size()


func get_active_beams() -> Array[Dictionary]:
	return _last_active_beams


func get_node_dict(id: String) -> Dictionary:
	return nodes.get(id, {})


func solve_temple_for_test(tid: int) -> void:
	for pid in pressure_plates:
		var pl: Dictionary = pressure_plates[pid]
		if int(pl["temple_id"]) == tid and not bool(pl["active"]):
			trigger_plate(pid)
	for id in node_order:
		var d: Dictionary = nodes[id]
		if int(d["temple_id"]) != tid:
			continue
		if String(d["type"]) == "elevator_mirror":
			d["elevated"] = true
			d["elev_target_y"] = float(d["elev_max_y"])
			var r := d["root"] as Node3D
			r.position.y = float(d["elev_max_y"])
			d["pos"] = r.position
		if bool(d["portable"]):
			var sol_s := String(d["sol_socket_id"])
			if sol_s != "" and sockets.has(sol_s):
				var old_s := String(d["socket_id"])
				if old_s != "" and sockets.has(old_s):
					sockets[old_s]["occupied_id"] = ""
				var sp: Vector3 = sockets[sol_s]["pos"]
				d["pos"] = sp
				d["socket_id"] = sol_s
				d["carried"] = false
				(d["root"] as Node3D).position = sp
				(d["root"] as Node3D).visible = true
				sockets[sol_s]["occupied_id"] = id
				if carried_id == id:
					carried_id = ""
		d["yaw_deg"] = float(d["sol_yaw_deg"])
		d["pitch_deg"] = float(d["sol_pitch_deg"])
		_sync_turret_rotation(d)
	trace_all(true)


func reset_all() -> void:
	carried_id = ""
	for sid in sockets:
		sockets[sid]["occupied_id"] = ""
	for pid in pressure_plates:
		var pl: Dictionary = pressure_plates[pid]
		pl["active"] = false
		var pm := pl["mat"] as StandardMaterial3D
		pm.albedo_color = Color(0.28, 0.70, 0.92)
		pm.emission = Color(0.18, 0.62, 0.98)
		pm.emission_energy_multiplier = 0.85
		(pl["pad_mesh"] as MeshInstance3D).position.y = 0.22
	for id in node_order:
		var d: Dictionary = nodes[id]
		d["carried"] = false
		d["yaw_deg"] = float(d["start_yaw_deg"])
		d["pitch_deg"] = float(d["start_pitch_deg"])
		d["enabled"] = bool(d["start_enabled"])
		d["elevated"] = bool(d["start_elevated"])
		d["elev_target_y"] = float(d["elev_max_y"]) if bool(d["start_elevated"]) else float(d["elev_min_y"])
		d["pos"] = d["start_pos"]
		d["socket_id"] = String(d["start_socket_id"])
		var r := d["root"] as Node3D
		r.position = d["start_pos"]
		r.visible = true
		if String(d["socket_id"]) != "" and sockets.has(String(d["socket_id"])):
			sockets[String(d["socket_id"])]["occupied_id"] = id
		if String(d["type"]) == "emitter":
			set_node_enabled(id, bool(d["start_enabled"]))
		_sync_turret_rotation(d)
	for tid_v in temple_receivers:
		temple_solved_map[int(tid_v)] = false
	_last_edges.clear()
	_last_lit.clear()
	_hint_timer = 0.0
	_hint_root.visible = false
	trace_all(false)
	state_changed.emit()
