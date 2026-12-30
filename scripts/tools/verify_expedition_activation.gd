extends "res://scripts/tools/verify_cave_expedition.gd"

## Independent expected route list. Do not use the resolver itself as oracle.
const BASE := "res://assets/models/cave/wildlife/"
const EXPECTED := {
	"cave_lion_alpha": "res://assets/models/wildlife/review30/hollow_jaw_cave_lion.scn",
	"cave_hyena_den": "res://assets/models/wildlife/review30/hollow_jaw_cave_hyena.scn",
	"entrance_hyena": "res://assets/models/wildlife/review30/hollow_jaw_cave_hyena.scn",
	"hall_hyena": "res://assets/models/wildlife/review30/hollow_jaw_cave_hyena.scn",
	"flood_hyena": "res://assets/models/wildlife/review30/hollow_jaw_cave_hyena.scn",
	"alpha_hyena": "res://assets/models/wildlife/review30/hollow_jaw_cave_hyena.scn",
	"cave_bear_alpha": "res://assets/models/review_or8/bears/hollow_jaw_brown_bear.glb",
	"salamander": "res://assets/models/geometry62/hollow/hollow_jaw_cave_salamander.glb",
	"giant_bat": "res://assets/models/geometry62/hollow/hollow_jaw_giant_bat.glb",
}
const KIN := {"deeproot_listener":"deeproot_woman","gloomcap_tender":"gloomcap_man","gloomcap_child":"gloomcap_child"}

func _routes(cave: Node, stage: String) -> void:
	var legacy := "--legacy-expedition-art" in OS.get_cmdline_user_args()
	for id: String in EXPECTED:
		var actor: Node = cave._find_cave_actor(id)
		if not _check(is_instance_valid(actor), stage+" live "+id):
			continue
		var target: String = cave.CAVE_ACTOR_CATALOG[id].path if legacy else EXPECTED[id]
		var model: Node = actor._animal_pivot.get_child(0)
		_check(actor.cave_visual_path==target and model.scene_file_path==target and model.is_visible_in_tree(),stage+" rendered "+id)
		print("CAVE_ART ",stage," ",id," ",model.scene_file_path," ",FileAccess.get_sha256(target))
	for id: String in KIN:
		var unit: Node = cave._find_cave_kin(id)
		if not _check(is_instance_valid(unit) and is_instance_valid(unit._skinned_trial),stage+" kin "+id):
			continue
		var target: String = ("res://assets/models/cave/deep_dwellers/" if legacy else "res://assets/models/final_four/kin/")+KIN[id]+".glb"
		var body: Node = unit._skinned_trial.get_child(0)
		_check(body.scene_file_path==target,stage+" kin body "+id)
		print("CAVE_KIN ",stage," ",id," ",body.scene_file_path," ",FileAccess.get_sha256(target))
	var counts := {}
	for n: Node in cave._interior.find_children("*","Node3D",true,false):
		if n.scene_file_path.contains("/final_four/caves/") or n.scene_file_path.contains("/review_or8/props/"):
			counts[n.scene_file_path] = counts.get(n.scene_file_path,0)+1
	print("CAVE_PROPS ",stage," ",counts)
	_check(counts.is_empty() if legacy else counts.size()>=10,stage+" actual approved cave prop routes")

func _verify_cave_play(leader: CharacterBody3D, controller: Node, cave: Node) -> void:
	_routes(cave,"entry")
	await super._verify_cave_play(leader, controller, cave)

func _check_restored(at: Vector3, fuel: float, empty: bool, path: String) -> void:
	super._check_restored(at,fuel,empty,path)
	_routes(state.world_node.cave_expedition,path)
