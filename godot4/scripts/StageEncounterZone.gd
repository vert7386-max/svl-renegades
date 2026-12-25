@tool
class_name StageEncounterZone
extends Marker3D

## Regional enemy encounter hotspot for open-world exploration.
## When the player enters `trigger_radius`, the configured enemy pack spawns.
## Once cleared, the area turns peaceful for `respawn_seconds` (or permanently if <= 0).

@export var zone_id := "mansion_alley"
@export var zone_name := "老洋房后巷裂隙"
@export var trigger_radius := 16.0:
	set(v):
		trigger_radius = maxf(3.0, v)
		_rebuild()
@export var leash_radius := 32.0
@export var stalkers := 3
@export var casters := 1
@export var sentinels := 0
@export var boss_kind := "" # "" | "boss" | "arbiter"
@export var difficulty_wave := 1
@export var respawn_seconds := 50.0 # <= 0 means never respawns once cleared

# Runtime state managed by CombatDirector
var state := "READY" # READY | ACTIVE | CLEARED
var respawn_timer := 0.0
var spawned_enemies: Array[EnemyEntity] = []

var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _label: Label3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _ring != null:
		_ring.queue_free()
		_ring = null
	if _label != null:
		_label.queue_free()
		_label = null

	var is_boss_zone := boss_kind != ""
	var r := 4.4 if is_boss_zone else 2.6
	var torus := TorusMesh.new()
	torus.inner_radius = r - 0.22
	torus.outer_radius = r
	torus.rings = 40
	torus.ring_segments = 8
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(0.95, 0.2, 0.42, 0.78) if is_boss_zone else Color(0.75, 0.28, 0.96, 0.65)
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = _ring_mat
	_ring.position.y = 0.06
	add_child(_ring)

	_label = Label3D.new()
	_label.text = ("☠ " if is_boss_zone else "⚠ ") + zone_name
	_label.font_size = 54 if is_boss_zone else 40
	_label.pixel_size = 0.011
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.shaded = false
	_label.modulate = Color("#fb7185") * 1.7 if is_boss_zone else Color("#d8b4fe") * 1.4
	_label.outline_modulate = Color("#080910")
	_label.outline_size = 12
	_label.position.y = 3.6 if is_boss_zone else 2.6
	add_child(_label)


func set_visual_state(new_state: String) -> void:
	state = new_state
	if _ring_mat == null:
		return
	var is_boss_zone := boss_kind != ""
	match state:
		"READY":
			_ring_mat.albedo_color = Color(0.95, 0.2, 0.42, 0.78) if is_boss_zone else Color(0.75, 0.28, 0.96, 0.65)
			if _label != null:
				_label.visible = true
				_label.text = ("☠ " if is_boss_zone else "⚠ ") + zone_name
				_label.modulate = Color("#fb7185") * 1.7 if is_boss_zone else Color("#d8b4fe") * 1.4
		"ACTIVE":
			_ring_mat.albedo_color = Color(1.0, 0.24, 0.35, 0.92)
			if _label != null:
				_label.visible = true
				_label.text = "⚔ 战斗中 · " + zone_name
				_label.modulate = Color("#fda4af") * 1.8
		"CLEARED":
			_ring_mat.albedo_color = Color(0.0, 0.9, 0.66, 0.32)
			if _label != null:
				_label.visible = true
				_label.text = "✓ 已净化 · " + zone_name
				_label.modulate = Color("#5eead4") * 1.2


func get_enemy_pack() -> Array[String]:
	var pack: Array[String] = []
	for i in stalkers:
		pack.append("stalker")
	for i in casters:
		pack.append("caster")
	for i in sentinels:
		pack.append("sentinel")
	if boss_kind != "":
		pack.append(boss_kind)
	return pack


func reset_zone() -> void:
	spawned_enemies.clear()
	respawn_timer = 0.0
	set_visual_state("READY")


func _process(delta: float) -> void:
	if _ring != null and not Engine.is_editor_hint():
		_ring.rotation.y += delta * (1.8 if state == "ACTIVE" else 0.5)
