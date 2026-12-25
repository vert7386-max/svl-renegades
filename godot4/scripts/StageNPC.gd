@tool
class_name StageNPC
extends Node3D

## Placeable story NPC for open-world exploration.
## npc_id matches a key in SVLData.NPCS.

@export var npc_id := "mattilda"
@export var display_name := "玛蒂尔达奶奶":
	set(v):
		display_name = v
		_rebuild()
@export var role_tag := "老洋房房东":
	set(v):
		role_tag = v
		_rebuild()
@export var accent_color := Color("#c9b8ff"):
	set(v):
		accent_color = v
		_rebuild()
@export_file("*.glb") var glb_path := "":
	set(v):
		glb_path = v
		_rebuild()
@export var model_height := 1.78:
	set(v):
		model_height = maxf(0.5, v)
		_rebuild()
@export var interact_radius := 4.4

var _visual_root: Node3D
var _body_pivot: Node3D
var _badge_label: Label3D
var _halo_ring: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _visual_root != null:
		_visual_root.queue_free()
		_visual_root = null
	_visual_root = Node3D.new()
	add_child(_visual_root)

	# Glowing ground ring indicating interactive NPC
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.90
	torus.rings = 32
	torus.ring_segments = 8
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = accent_color * 1.7
	_halo_ring = MeshInstance3D.new()
	_halo_ring.mesh = torus
	_halo_ring.material_override = ring_mat
	_halo_ring.position.y = 0.05
	_visual_root.add_child(_halo_ring)

	_body_pivot = Node3D.new()
	_visual_root.add_child(_body_pivot)

	var top_y := 1.9
	if glb_path != "" and ResourceLoader.exists(glb_path):
		var res := GlbHelper.load_model(glb_path, model_height, accent_color, 0.55, 0.0042)
		var model := res["root"] as Node3D
		_body_pivot.add_child(model)
		var ap := res["anim"] as AnimationPlayer
		if ap != null:
			var clips: PackedStringArray = res["clips"]
			for pref in ["idle", "Idle", "stand", "breathing"]:
				for c in clips:
					if str(c).findn(pref) != -1:
						ap.play(c)
						break
		top_y = model_height + 0.15
	else:
		# Stylized placeholder silhouette until a custom .glb is assigned
		var body_mesh := CapsuleMesh.new()
		body_mesh.radius = 0.34
		body_mesh.height = 1.28
		var body_mat := StandardMaterial3D.new()
		body_mat.albedo_color = Color("#181c2e").lerp(accent_color, 0.35)
		body_mat.emission_enabled = true
		body_mat.emission = accent_color
		body_mat.emission_energy_multiplier = 0.32
		var body := MeshInstance3D.new()
		body.mesh = body_mesh
		body.material_override = body_mat
		body.position.y = 0.82
		_body_pivot.add_child(body)

		var collar := MeshInstance3D.new()
		var cm := TorusMesh.new()
		cm.inner_radius = 0.24
		cm.outer_radius = 0.36
		collar.mesh = cm
		var cmat := StandardMaterial3D.new()
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.albedo_color = accent_color * 1.6
		collar.material_override = cmat
		collar.position.y = 1.32
		_body_pivot.add_child(collar)

		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.24
		hm.height = 0.48
		head.mesh = hm
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color("#f3e7e2")
		head.material_override = hmat
		head.position.y = 1.64
		_body_pivot.add_child(head)

	# Soft local accent light so NPC stands out at night
	var light := OmniLight3D.new()
	light.light_color = accent_color
	light.light_energy = 1.25
	light.omni_range = 6.5
	light.position.y = top_y
	_visual_root.add_child(light)

	# Overhead nameplate
	var name_lbl := Label3D.new()
	name_lbl.text = "%s\n[%s]" % [display_name, role_tag]
	name_lbl.font_size = 32
	name_lbl.pixel_size = 0.0066
	name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_lbl.shaded = false
	name_lbl.modulate = Color.WHITE
	name_lbl.outline_modulate = Color("#080b14")
	name_lbl.outline_size = 8
	name_lbl.position.y = top_y + 0.42
	_visual_root.add_child(name_lbl)

	# Quest status indicator (! / ? / ...)
	_badge_label = Label3D.new()
	_badge_label.text = "!"
	_badge_label.font_size = 76
	_badge_label.pixel_size = 0.009
	_badge_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge_label.shaded = false
	_badge_label.modulate = Color("#facc15") * 1.7
	_badge_label.outline_modulate = Color("#090b12")
	_badge_label.outline_size = 12
	_badge_label.position.y = top_y + 1.02
	_visual_root.add_child(_badge_label)


func set_quest_badge(text: String, col: Color = Color("#facc15")) -> void:
	if _badge_label == null:
		return
	_badge_label.text = text
	_badge_label.visible = text != ""
	_badge_label.modulate = col * 1.7


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _body_pivot != null:
		_body_pivot.position.y = sin(_t * 2.4) * 0.05
	if _halo_ring != null:
		_halo_ring.rotation.y += delta * 1.1
	if _badge_label != null and _badge_label.visible:
		_badge_label.position.y = (model_height + 1.17 if glb_path != "" else 2.92) + sin(_t * 4.2) * 0.12
