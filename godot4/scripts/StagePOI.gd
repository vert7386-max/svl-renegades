@tool
class_name StagePOI
extends Marker3D

## District landmark / Point of Interest.
## Used for district arrival banners and "visit" quest objectives.

@export var poi_id := "moonshine"
@export var poi_name := "Moonshine 咖啡馆":
	set(v):
		poi_name = v
		_rebuild()
@export var district_tag := "商业街东段"
@export var radius := 9.0:
	set(v):
		radius = maxf(1.5, v)
		_rebuild()
@export var beacon_color := Color("#00e6a8"):
	set(v):
		beacon_color = v
		_rebuild()
@export var show_beacon := true:
	set(v):
		show_beacon = v
		_rebuild()

var _visual_root: Node3D
var _ring: MeshInstance3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _visual_root != null:
		_visual_root.queue_free()
		_visual_root = null
	if not show_beacon:
		return
	_visual_root = Node3D.new()
	add_child(_visual_root)

	var torus := TorusMesh.new()
	torus.inner_radius = maxf(0.4, minf(radius * 0.35, 2.8))
	torus.outer_radius = torus.inner_radius + 0.16
	torus.rings = 40
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(beacon_color.r * 1.6, beacon_color.g * 1.6, beacon_color.b * 1.6, 0.72)
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = mat
	_ring.position.y = 0.05
	_visual_root.add_child(_ring)

	var lbl := Label3D.new()
	lbl.text = "◆ " + poi_name
	lbl.font_size = 36
	lbl.pixel_size = 0.0085
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.shaded = false
	lbl.modulate = beacon_color * 1.3
	lbl.outline_modulate = Color("#070910")
	lbl.outline_size = 10
	lbl.position.y = 4.6
	_visual_root.add_child(lbl)


func contains_point(pos: Vector3) -> bool:
	var dx := pos.x - global_position.x
	var dz := pos.z - global_position.z
	return dx * dx + dz * dz <= radius * radius


func _process(delta: float) -> void:
	if _ring != null and not Engine.is_editor_hint():
		_ring.rotation.y += delta * 0.6
