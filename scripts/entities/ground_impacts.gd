extends Node3D
## World-local cosmetic ring. Reuse the exact flight model, with no new collision bodies.
const LIMIT := 48
const LIFE := 16.0
const PUFF := 0.32
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")

var _cursor := 0
var _ages := PackedFloat32Array()
var _dust: MultiMesh


static func land(shot: Node3D, model: Node3D, tip: float) -> void:
	var nav := GameState.get_overhaul_navigation()
	if nav == null or nav.contact_flags(shot.global_position) & (Terrain.DEEP_WATER | Terrain.SHALLOWS | Terrain.LAVA | Terrain.OUTSIDE):
		return
	var parent := GameState.world_node
	if not is_instance_valid(parent):
		return
	var pool := parent.get_node_or_null("GroundImpacts")
	if pool == null:
		pool = new()
		pool.name = "GroundImpacts"
		parent.add_child(pool)
	pool.place(shot, model, tip)


func _ready() -> void:
	var grain := SphereMesh.new()
	grain.radial_segments = 6
	grain.rings = 3
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color("bc9469", 0.52)
	earth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grain.material = earth
	_dust = MultiMesh.new()
	_dust.transform_format = MultiMesh.TRANSFORM_3D
	_dust.mesh = grain
	_dust.instance_count = 6
	for i in 6:
		var angle := i * 2.4
		var offset := Vector3(cos(angle), 0.4 + 0.24 * (i % 3), sin(angle))
		_dust.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(1, 0.38, 1)), offset))


func place(shot: Node3D, model: Node3D, tip: float) -> void:
	if _cursor == _ages.size():
		var slot := Node3D.new()
		add_child(slot)
		var puff := MultiMeshInstance3D.new()
		puff.multimesh = _dust
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slot.add_child(puff)
		_ages.append(0.0)
	var holder := get_child(_cursor) as Node3D
	var key := "%s_%s_%s" % [shot.proj_type, shot.tier, shot._weapon.get("id", "")]
	if holder.get_child_count() == 2 and holder.get_child(1).name != key:
		var old := holder.get_child(1)
		holder.remove_child(old)
		old.queue_free()
	if holder.get_child_count() == 1:
		model.reparent(holder, false)
		model.name = key
	var direction: Vector3 = shot.velocity.normalized()
	direction.y = minf(direction.y, -0.42)
	direction = direction.normalized()
	var up := Vector3.UP if absf(direction.y) < 0.999 else Vector3.RIGHT
	holder.global_transform = Transform3D(Basis.looking_at(direction, up), shot.global_position)
	var prop := holder.get_child(1) as Node3D
	prop.position.z = tip
	if shot.proj_type == "SLING_STONE":
		prop.global_position += Vector3.UP * 0.055
	holder.get_child(0).hide()
	holder.show()
	_ages[_cursor] = 0.0
	_cursor = (_cursor + 1) % LIMIT
	set_process(true)


func _process(delta: float) -> void:
	if GameState.is_paused or GameState.campaign_finished or not GameState.game_active:
		return
	var active := false
	for i in _ages.size():
		if _ages[i] >= LIFE:
			continue
		var slot := get_child(i) as Node3D
		var age := _ages[i] + delta
		if _ages[i] <= PUFF:
			var puff := slot.get_child(0) as Node3D
			puff.visible = age < PUFF
			var t := minf(age / PUFF, 1.0)
			puff.global_basis = Basis.IDENTITY.scaled(Vector3(0.09 + 0.18 * t, 0.15 * (1.0 - t) + 0.001, 0.09 + 0.18 * t))
		_ages[i] = age
		slot.visible = age < LIFE
		active = active or slot.visible
	set_process(active)
