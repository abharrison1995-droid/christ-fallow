extends "res://scripts/tools/verify_settlement_assets.gd"

const EXTRA := ["SLEEPING_HUT","STORAGE_PIT","SKY_ROOST","PALISADE_WALL","STANDING_STONE_GATE","WATCHTOWER"]
var chosen := {}

func _run() -> void:
	_state = root.get_node("GameState")
	_factory = root.get_node("MeshFactory")
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().begins_with(scratch+"/"),"Isolated test"):
		quit(1)
		return
	var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/review_or8/buildings.json"))
	var builder: Script = load("res://scripts/core/world_mesh_builder.gd")
	for key: String in rows:
		var parts := key.split("/")
		if parts[0] in EXTRA and (parts.size()==2 or parts[1]=="Tier_1"):
			chosen[parts[0]]=rows[key].scene
	_check(chosen.size()==EXTRA.size(),"Six exact approved routes for isolated probe")
	await _verify_campaign_buildings(EXTRA,"extra")
	print("EXTRA BUILDING ACTIVATION completed; issues=",_issues.size())
	quit(0 if _issues.is_empty() else 1)

func _place(kind: String, point: Vector3) -> Node:
	# Fund the disposable fixture before each legal placement. The previous
	# six-building run consumed its original single small resource grant.
	var resources: Dictionary = _state.factions[0]["resources"]
	for resource: String in Data.BUILDINGS[kind]["costs"]:
		resources[resource] = maxf(float(resources.get(resource,0)),float(Data.BUILDINGS[kind]["costs"][resource])+100.0)
	return super._place(kind,point)

func _report_visible(building: Node) -> void:
	_check(building._visual_root.scene_file_path==chosen[building.building_type],"Exact selected "+building.building_type)
	super._report_visible(building)
