@tool
class_name StageProp
extends Node3D

## Drop this node into a stage, pick a .glb in the Inspector and it shows up
## with the SVL toon + neon-rim look. (Plain .glb dragged in directly also works,
## it just keeps the default look.)

@export_file("*.glb") var glb_path := "":
	set(v):
		glb_path = v
		_reload()
@export var height := 3.0:
	set(v):
		height = v
		_reload()
@export var rim_color := Color("#ed70a7"):
	set(v):
		rim_color = v
		_reload()
@export_range(0.0, 2.0) var rim_intensity := 0.35:
	set(v):
		rim_intensity = v
		_reload()
@export_range(0.0, 0.01) var outline := 0.0:
	set(v):
		outline = v
		_reload()

var _model: Node3D


func _ready() -> void:
	_reload()


func _reload() -> void:
	if not is_inside_tree():
		return
	if _model != null:
		_model.queue_free()
		_model = null
	if glb_path == "":
		return
	var res := GlbHelper.load_model(glb_path, height, rim_color, rim_intensity, outline)
	_model = res["root"] as Node3D
	add_child(_model)
