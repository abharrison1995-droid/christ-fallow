extends RefCounted
## Intact Grand Arena collision shell shared by settlement buildings and the fitting scene.
## Local +Z is the south gate. The north gate opens onto -Z.
const SECTORS := 24
const STEP := TAU / SECTORS
const RADIUS := 16.25
const GATE_Z := 16.3
const ENTRY_WIDTH := 4.0
const ENTRY_HEIGHT := 3.78

var _gates: Dictionary = {}
var _panels: Dictionary = {}


func mount(intact: Node3D) -> StaticBody3D:
	var shell := StaticBody3D.new()
	shell.name = "PitBoundary"
	intact.add_child(shell)
	# The raised gallery is inside the existing envelope. Match the landing
	# tops to both markers without extending collision over the fight floor.
	var north := intact.find_child("GalleryApproachNorth_0", true, false) as Node3D
	var south := intact.find_child("GalleryApproachSouth_0", true, false) as Node3D
	if north != null and south != null:
		var a := intact.to_local(north.global_position)
		var b := intact.to_local(south.global_position)
		_box(shell, Vector3(1.6, 0.55, absf(a.z - b.z) + 1.4), (a + b) * 0.5 - Vector3.UP * 0.275)
	# Closed wedges follow the batter of the outside wall and meet at each seam.
	for index in SECTORS:
		if index % (SECTORS / 2) == 0:
			continue
		var points := PackedVector3Array()
		for edge in [-0.5, 0.5]:
			# Give gallery seams a small overlap so exact boundary rays cannot
			# pass between convex hulls. Keep both gate edges unchanged.
			var angle := (index + float(edge)) * STEP
			var neighbor := index + (1 if edge > 0 else -1)
			if north != null and south != null and neighbor % (SECTORS / 2) != 0:
				angle += signf(edge) * 0.0005
			var radial := Vector3.BACK.rotated(Vector3.UP, angle)
			for section in [Vector2(RADIUS,-0.65), Vector2(16.4,2.05), Vector2(19.8,3.18), Vector2(21.2,-0.65)]:
				points.append(radial * section.x + Vector3.UP * section.y)
		var wedge := ConvexPolygonShape3D.new()
		wedge.points = points
		_shape(shell, wedge, Vector3.ZERO)
	var floor_shape := CylinderShape3D.new()
	floor_shape.radius = RADIUS
	floor_shape.height = 0.65
	_shape(shell, floor_shape, Vector3.DOWN * 0.325)
	for sign_z in [-1, 1]:
		var prefix := "South" if sign_z == 1 else "North"
		var panel := intact.get_node(prefix + "Gate") as Node3D
		var offset: Vector3 = Vector3.BACK * (GATE_Z * sign_z)
		for sign_x in [-1, 1]:
			_box(shell, Vector3(0.92,5.2,0.92), offset + Vector3(2.46*sign_x,2.6,0))
		_box(shell, Vector3(6.8,0.92,0.92), offset + Vector3.UP * (ENTRY_HEIGHT+0.46))
		_panels[prefix] = panel
		_gates[prefix] = _box(shell, Vector3(ENTRY_WIDTH,ENTRY_HEIGHT,0.38), offset + Vector3.UP * (ENTRY_HEIGHT/2))
		var ramp := _box(shell, Vector3(ENTRY_WIDTH,0.24,5.5), Vector3(0,-0.46,18.74*sign_z))
		ramp.rotation.x = sign_z * atan(0.68/5.2)
	return shell


func set_open(side: String, opened: bool) -> void:
	var collider: CollisionShape3D = _gates[side]
	var panel: Node3D = _panels[side]
	collider.disabled = opened
	panel.visible = not opened


func _box(body: StaticBody3D, size: Vector3, point: Vector3) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	return _shape(body, box, point)


func _shape(body: StaticBody3D, shape: Shape3D, point: Vector3) -> CollisionShape3D:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = point
	body.add_child(collider)
	return collider
