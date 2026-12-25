class_name GlbHelper
extends RefCounted

static var _rim_shader: Shader = preload("res://shaders/svl_neon_rim.gdshader")
static var _toon_shader: Shader = preload("res://shaders/svl_toon.gdshader")
static var _outline_shader: Shader = preload("res://shaders/svl_outline.gdshader")


static func load_model(res_path: String, target_height: float, rim_color: Color = Color.TRANSPARENT, rim_intensity: float = 0.0, outline_width: float = 0.0) -> Dictionary:
	var wrapper := Node3D.new()
	var packed: Resource = ResourceLoader.load(res_path)
	if packed == null or not (packed is PackedScene):
		push_warning("GlbHelper: Failed to load GLB PackedScene at " + res_path)
		return {"root": wrapper, "anim": null, "clips": PackedStringArray()}

	var instance: Node = (packed as PackedScene).instantiate()
	if not (instance is Node3D):
		wrapper.add_child(instance)
		return {"root": wrapper, "anim": null, "clips": PackedStringArray()}

	var model_root := instance as Node3D
	wrapper.add_child(model_root)

	var aabb := _compute_local_aabb(model_root)
	if aabb.size.y > 0.001:
		var scale_factor := target_height / aabb.size.y
		model_root.scale = Vector3.ONE * scale_factor
		model_root.position.y = -aabb.position.y * scale_factor

	_apply_toon_recursive(model_root, outline_width, {})

	if rim_intensity > 0.0:
		var mat := ShaderMaterial.new()
		mat.shader = _rim_shader
		mat.set_shader_parameter("rim_color", rim_color)
		mat.set_shader_parameter("rim_intensity", rim_intensity)
		_apply_rim_recursive(model_root, mat)

	var anim_player := _find_animation_player(model_root)
	var skeleton := _find_skeleton(model_root)
	var clips := PackedStringArray()
	if anim_player != null:
		clips = anim_player.get_animation_list()

	return {
		"root": wrapper,
		"anim": anim_player,
		"skeleton": skeleton,
		"clips": clips,
	}


static func _compute_local_aabb(root: Node3D) -> AABB:
	var state := {"has_bounds": false, "aabb": AABB()}
	_collect_aabb_recursive(root, Transform3D.IDENTITY, state)
	return state["aabb"]


static func _collect_aabb_recursive(node: Node, parent_xform: Transform3D, state: Dictionary) -> void:
	var current_xform := parent_xform
	if node is Node3D:
		current_xform = parent_xform * (node as Node3D).transform

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var local_box := mi.get_aabb()
			for i in 8:
				var corner := current_xform * local_box.get_endpoint(i)
				if not state["has_bounds"]:
					state["aabb"] = AABB(corner, Vector3.ZERO)
					state["has_bounds"] = true
				else:
					state["aabb"] = (state["aabb"] as AABB).expand(corner)

	for child in node.get_children():
		_collect_aabb_recursive(child, current_xform, state)


static func _apply_rim_recursive(node: Node, overlay_mat: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_overlay = overlay_mat
	for child in node.get_children():
		_apply_rim_recursive(child, overlay_mat)


static func _make_toon_material(src: StandardMaterial3D, outline_width: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _toon_shader
	m.set_shader_parameter("albedo_color", src.albedo_color)
	if src.albedo_texture != null:
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("use_tex", true)
	if src.emission_enabled:
		m.set_shader_parameter("emission_color", src.emission)
		m.set_shader_parameter("emission_energy", src.emission_energy_multiplier)
	if outline_width > 0.0:
		var o := ShaderMaterial.new()
		o.shader = _outline_shader
		o.set_shader_parameter("outline_width", outline_width)
		m.next_pass = o
	return m


static func _apply_toon_recursive(node: Node, outline_width: float, cache: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var src := mi.get_active_material(s) as StandardMaterial3D
				if src == null:
					continue
				if not cache.has(src):
					cache[src] = _make_toon_material(src, outline_width)
				mi.set_surface_override_material(s, cache[src])
	for child in node.get_children():
		_apply_toon_recursive(child, outline_width, cache)


static func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


static func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
