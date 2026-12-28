extends "res://scripts/tools/verify_opening_cavern.gd"

func _wait_for_campaign() -> bool:
	if not await super._wait_for_campaign():
		return false
	var leader = state.get_faction_leader(0)
	var rig = leader._skinned_trial
	if not _check(rig != null and rig.normal_pilot, "Active Crag-Born chief"):
		return false
	var body: MeshInstance3D = rig.find_child("TribesmanMesh",true,false)
	var src_tris: int = rig._normal_source.get_faces().size() / 3
	print("PILOT LIVE ",leader.body_variant," ",leader.gender," ",leader.skin_tone," ",leader.face_preset," src=",src_tris," active=",body.mesh.get_faces().size()/3, " capsule ",leader._foot_shape.radius," ",leader._foot_shape.height)
	_check(src_tris==8492 and body.mesh.get_faces().size()<=8492*3 and leader.body_variant=="broad" and leader.gender==state.get_node("/root/GameData").Gender.MALE,"live chief mesh and sex")
	_check(leader.skin_tone=="dark" and leader.face_preset=="ochre_mask","creator look")
	return true
