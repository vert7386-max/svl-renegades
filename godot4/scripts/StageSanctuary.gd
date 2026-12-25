@tool
class_name StageSanctuary
extends Marker3D

## Buff zone: standing inside doubles ult charge and cooldown speed.
## Drag it anywhere, change `radius` in the Inspector.

@export var radius := 5.6:
	set(v):
		radius = v
		_rebuild()
@export var ring_color := Color("#38bdf8"):
	set(v):
		ring_color = v
		_rebuild()

var _ring: MeshInstance3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _ring != null:
		_ring.queue_free()
		_ring = null
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(0.1, radius - 0.35)
	torus.outer_radius = radius
	torus.rings = 48
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = ring_color * 2.1
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = mat
	_ring.position.y = 0.06
	add_child(_ring)


func _process(delta: float) -> void:
	if _ring != null and not Engine.is_editor_hint():
		_ring.rotation.y -= delta * 0.9
