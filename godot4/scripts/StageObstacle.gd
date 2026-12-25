@tool
class_name StageObstacle
extends Node3D

## Solid rectangular footprint on the Y=0 walkable plane.
## Place under any building/wall node (or make this the building root) so players
## and enemies slide cleanly around it instead of clipping through.

@export var footprint := Vector2(12.0, 12.0):
	set(v):
		footprint = Vector2(maxf(0.2, v.x), maxf(0.2, v.y))
		_redraw_editor()
@export var show_in_editor := true:
	set(v):
		show_in_editor = v
		_redraw_editor()

var _im: ImmediateMesh
var _preview: MeshInstance3D


func _ready() -> void:
	if Engine.is_editor_hint():
		_im = ImmediateMesh.new()
		_preview = MeshInstance3D.new()
		_preview.mesh = _im
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("#38bdf8")
		mat.no_depth_test = true
		_preview.material_override = mat
		add_child(_preview)
		_redraw_editor()


func _redraw_editor() -> void:
	if not Engine.is_editor_hint() or _im == null:
		return
	_im.clear_surfaces()
	if not show_in_editor:
		return
	var hx := footprint.x * 0.5
	var hz := footprint.y * 0.5
	_im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	_im.surface_add_vertex(Vector3(-hx, 0.25, -hz))
	_im.surface_add_vertex(Vector3(hx, 0.25, -hz))
	_im.surface_add_vertex(Vector3(hx, 0.25, hz))
	_im.surface_add_vertex(Vector3(-hx, 0.25, hz))
	_im.surface_add_vertex(Vector3(-hx, 0.25, -hz))
	_im.surface_end()


## Push a world-space point outside this obstacle's rotated 2D box + margin.
func resolve_point(pos: Vector3, margin: float) -> Vector3:
	var local := to_local(Vector3(pos.x, global_position.y, pos.z))
	var hx := footprint.x * 0.5 + margin
	var hz := footprint.y * 0.5 + margin
	if absf(local.x) >= hx or absf(local.z) >= hz:
		return pos
	var dx := hx - absf(local.x)
	var dz := hz - absf(local.z)
	if dx < dz:
		local.x = hx if local.x >= 0.0 else -hx
	else:
		local.z = hz if local.z >= 0.0 else -hz
	var world_out := to_global(local)
	return Vector3(world_out.x, pos.y, world_out.z)
