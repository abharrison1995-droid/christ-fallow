extends SubViewport
## A one-shot portrait studio (C2, Job 13): renders a unit's own gameplay rig, with its body, skin tone, face paint
## and the tribe's attire, as a 128 px headshot. VillagerPortraits caches the result per look, so each look renders
## once. The studio has its own world and frees itself after the capture.

const CragBornTrial = preload("res://scripts/entities/crag_born_trial.gd")
const PORTRAIT_SIZE := 128
## The player's Chieftain is mirrored the way HumanUnitVisuals mirrors the live rig.
const LEADER_HAND_AXIS := Vector3(-1.0, 1.0, 1.0)
## Frames to let the pose and materials settle before the capture, and the most to wait for one.
const SETTLE_FRAMES := 3
const GIVE_UP_FRAMES := 30
## Above the Head bone, in rest metres: the middle of the face.
const FACE_LIFT := 0.07
## Orthographic height of the headshot in rest metres: head, crown and the top of the shoulders.
const FRAME_HEIGHT := 0.56
const BORDER := Color("e6bc5c")

var _rig: Node3D
var _camera: Camera3D
var _target: Dictionary = {}
var _key := ""
var _frames := 0


## The unit's rig for its portrait, or null for a body the gameplay rigs do not cover.
static func build_rig(unit: Node) -> Node3D:
	var lineage: int = (Engine.get_main_loop() as SceneTree).root.get_node("GameData").resolve_effective_lineage(int(unit.get("lineage")), unit.get("is_caveman") == true)
	if not CragBornTrial.supports_lineage(lineage):
		return null
	var is_child: bool = unit.get("is_child") == true
	var variant := CragBornTrial.select_body_variant(int(unit.get("gender")), is_child, int(unit.get("unit_id")),
		str(unit.get("body_variant")))
	var rig := CragBornTrial.new()
	var trim: Color = GameData.FACTION_COLORS.get(int(unit.get("faction_id")), GameData.NEUTRAL_UNIT_COLOR)
	var gs := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameState")
	var attire: String = gs.tribal_attire_for(unit) if gs != null else ""
	# The unit's own kit, so a Chieftain wears the leader's headdress and a villager their work clothes.
	var kit: String = unit.call("_get_class_key") if unit.has_method("_get_class_key") else "FORAGER"
	if not CragBornTrial.supports_kit(kit, is_child):
		kit = "FORAGER"
	if not rig.setup_kit(MeshFactory, trim, variant, kit, lineage, "", false, attire,
			str(unit.get("skin_tone")), str(unit.get("face_preset")),
			CragBornTrial.pilot_body(lineage, variant, unit.get("is_leader") == true, int(unit.get("unit_id"))) if unit.get("faction_id") == 0 else ""):
		rig.free()
		return null
	if unit.get("is_leader") == true:
		rig.set_rig_scale(rig._base_scale * LEADER_HAND_AXIS)
	rig.equip_gear(MeshFactory, "UNARMED", "NONE", 1)
	return rig


## Starts the render. The finished texture lands in target[key]. Returns false when nothing can render.
func begin(rig: Node3D, key: String, target: Dictionary, background: Color) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if rig == null or tree == null or DisplayServer.get_name() == "headless":
		if rig != null:
			rig.free()
		return false
	_rig = rig
	_key = key
	_target = target
	name = "LivePortraitStudio"
	size = Vector2i(PORTRAIT_SIZE, PORTRAIT_SIZE)
	own_world_3d = true
	world_3d = World3D.new()
	transparent_bg = false
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	process_mode = Node.PROCESS_MODE_ALWAYS
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = background
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("becbbd")
	environment.environment.ambient_light_energy = 0.78
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, 152, 0)
	sun.light_color = Color("ffd4a3")
	sun.light_energy = 1.15
	add_child(sun)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_camera)
	add_child(_rig)
	tree.root.add_child(self)
	return true


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 1:
		_frame_head()
		return
	if _frames < SETTLE_FRAMES:
		return
	var image := get_texture().get_image()
	if image != null and not image.is_empty():
		image.convert(Image.FORMAT_RGBA8)
		for i in range(PORTRAIT_SIZE):
			for edge in [0, 1, PORTRAIT_SIZE - 2, PORTRAIT_SIZE - 1]:
				image.set_pixel(i, edge, BORDER)
				image.set_pixel(edge, i, BORDER)
		_target[_key] = ImageTexture.create_from_image(image)
	elif _frames < GIVE_UP_FRAMES:
		return
	queue_free()


## Points the camera at the face, a little off the front so the paint and the profile both read.
func _frame_head() -> void:
	_rig.call("update_locomotion", 0.0, 0.0, false)
	var skeleton: Skeleton3D = _rig.get("_skeleton")
	var height := absf(_rig.scale.y) if _rig.scale.y != 0.0 else 1.0
	var focus := _rig.global_position + Vector3.UP * 1.72 * height
	if skeleton != null and skeleton.find_bone("Head") >= 0:
		var head := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head")).origin
		focus = head + Vector3.UP * FACE_LIFT * height
	_camera.size = FRAME_HEIGHT * height
	_camera.position = focus + Vector3(0.55, 0.12, -1.8)
	_camera.look_at(focus)
