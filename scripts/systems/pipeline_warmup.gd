extends Node3D
## Draws one small copy of each distinct mesh format and material variant in the live world a few centimetres
## in front of the camera for a few frames after a campaign starts or loads. Vulkan then builds those pipelines
## behind the loading screen, not the first time a building stage, unit kit or region comes into view.
## The world scan only copies MeshInstance3D references to avoid new GPU buffers during campaign reload.
## Regional dressing warms its own props. Custom battles also stage a small set of transient combat effects.
## Loaded with preload, no class_name.

const WARM_FRAMES := 4
## Frames to wait before collecting. A reload frees the old world's GPU buffers a few frames after its nodes,
## and the new world allocates its own in that time, so collecting later keeps the copies out of that peak.
const SETTLE_FRAMES := 4
const MAX_ITEMS := 1024
const ROW := 32

var _frames := 0
var _settle := 0
var _world: Node = null
var _items := 0
var _seen := {}
var _material_keys := {}


## Starts a warm-up under parent, or returns null without a rendering device, as in headless runs.
static func start(parent: Node) -> Node3D:
	if RenderingServer.get_rendering_device() == null or parent == null:
		return null
	var warm: Node3D = (load("res://scripts/systems/pipeline_warmup.gd") as GDScript).new()
	warm.name = "PipelineWarmup"
	# The title waits on is_pending(), so the warm-up must run even if the tree is paused.
	warm.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(warm)
	warm._world = parent
	warm._settle = SETTLE_FRAMES
	return warm


func is_pending() -> bool:
	return _settle > 0 or _frames > 0


func item_count() -> int:
	return _items


func _collect(world: Node) -> void:
	for node: Node in world.find_children("*", "MeshInstance3D", true, false):
		if is_ancestor_of(node):
			continue
		_add_mesh(node as MeshInstance3D)
	const Effects = preload("res://scripts/core/combat_vfx.gd")
	if GameState.is_custom_battle():
		Effects.warm_battle_effects(self)
	else:
		Effects.warm_melee_effects(self)
		# The first rival construction may be outside the camera. Its translucent
		# material is absent from the finished buildings in the initial scan.
		add_child(MeshFactory.build_building_mesh("FORAGER_LODGE", Color.WHITE, true))
	_seen.clear()
	_material_keys.clear()
	_frames = WARM_FRAMES if _items > 0 else 0
	_place()


func _process(_delta: float) -> void:
	if _settle > 0:
		_settle -= 1
		if _settle == 0:
			_collect(_world)
			_world = null
			if _frames <= 0:
				_finish()
		return
	if _frames <= 0:
		return
	_frames -= 1
	if _frames > 0:
		_place()
		return
	_finish()


# A frame counter rather than an await, so a reload that frees the world mid-warm-up frees these copies too.
func _finish() -> void:
	get_parent().remove_child(self)
	queue_free()


func _place() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		global_transform = Transform3D(camera.global_basis.scaled(Vector3.ONE * 0.01),
			camera.global_position - camera.global_basis.z * 0.6)


func _add_mesh(source: MeshInstance3D) -> void:
	if _items >= MAX_ITEMS or source.mesh == null:
		return
	var key := _surface_keys(source)
	if key.is_empty() or _seen.has(key):
		return
	_seen[key] = true
	var copy := MeshInstance3D.new()
	copy.mesh = source.mesh
	copy.material_override = source.material_override
	for slot in range(source.mesh.get_surface_count()):
		copy.set_surface_override_material(slot, source.get_surface_override_material(slot))
	copy.cast_shadow = source.cast_shadow
	copy.transparency = source.transparency
	copy.position = Vector3(float(_items % ROW) - ROW * 0.5, float(_items / ROW) - 16.0, 0.0)
	add_child(copy)
	_items += 1


## One key per drawn surface: the mesh format and primitive with the material's shader variant.
func _surface_keys(source: MeshInstance3D) -> String:
	var mesh := source.mesh
	var parts := PackedStringArray([str(int(source.cast_shadow)), str(source.transparency > 0.0)])
	var array_mesh := mesh as ArrayMesh
	for slot in range(mesh.get_surface_count()):
		var material: Material = source.material_override
		if material == null:
			material = source.get_surface_override_material(slot)
		if material == null:
			material = mesh.surface_get_material(slot)
		var format := "%d/%d" % [array_mesh.surface_get_format(slot), array_mesh.surface_get_primitive_type(slot)] \
			if array_mesh != null else mesh.get_class()
		parts.append(format + ":" + _material_key(material))
	return "|".join(parts) if parts.size() > 2 else ""


## Materials that differ only in colours, numbers or which texture is bound share a shader. The key keeps the
## class, every flag and mode, and which texture slots are filled.
func _material_key(material: Material) -> String:
	if material == null:
		return "none"
	var id := material.get_instance_id()
	if _material_keys.has(id):
		return _material_keys[id]
	var key := material.get_class()
	if material is ShaderMaterial:
		var shader := (material as ShaderMaterial).shader
		key += str(shader.get_instance_id() if shader != null else 0)
	else:
		var parts := PackedStringArray([key])
		for property: Dictionary in material.get_property_list():
			if int(property["usage"]) & PROPERTY_USAGE_STORAGE == 0:
				continue
			match int(property["type"]):
				TYPE_BOOL, TYPE_INT:
					parts.append(str(material.get(property["name"])))
				TYPE_OBJECT:
					parts.append("1" if material.get(property["name"]) != null else "0")
		key = ",".join(parts)
	if material.next_pass != null:
		key += ">" + _material_key(material.next_pass)
	_material_keys[id] = key
	return key
