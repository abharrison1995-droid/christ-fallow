extends "res://scripts/tools/verify_physical_combat.gd"
## Real live campaign combat lane, all three available shield IDs. Verify
## fitted visual purchase and geometry clearance, not just a model import.
const SHIELD_ROWS := {
	"WOOD_SHIELD": ["res://assets/models/gear/wood_shield.glb", "wood_shield", 0.016],
	"BONE_SHIELD": ["res://assets/models/gear/bone_shield.glb", "bone_shield", 0.016],
	"HIDE_BUCKLER": ["res://assets/models/gear/spearman/hide_buckler.glb", "hide_buckler", -0.089],
}

func _verify_p2() -> void:
	var legacy := "--legacy-shield-art" in OS.get_cmdline_user_args()
	for id: String in SHIELD_ROWS:
		_reset_lane("STONE_SPEAR", true, 3.2)
		leader.equip_loadout("STONE_SPEAR", "NONE", {"equipped_offhand_id":id})
		await _steps(18)
		_check(leader.get_equipped_offhand_id()==id,id+" actual equipped shield")
		_check_grip(id,"rest",legacy)
		await _p2_photo(id+"-rest")
		_mouse_btn(MOUSE_BUTTON_LEFT,true)
		await _steps(18)
		_check(combat.solid.is_arm_active(0),id+" active guard arm")
		_check_grip(id,"guard",legacy)
		await _p2_photo(id+"-guard")
		await _rear_photo(id,legacy)
		_mouse_btn(MOUSE_BUTTON_LEFT,false)
		await _steps(18)
		_check_grip(id,"return",legacy)
		await _p2_photo(id+"-return")
		pc.set_first_person(false)
		await _steps(8)
		_check_tp(id,legacy)
		await _p2_photo(id+"-thirdperson")
		_release_inputs()

func _expected(id: String, legacy: bool) -> String:
	return SHIELD_ROWS[id][0] if legacy else "res://assets/models/gear/activation_shields/"+SHIELD_ROWS[id][1]+"_gripfit.glb"

func _check_grip(id: String, beat: String, legacy: bool) -> void:
	var vm: Node = pc._fp_viewmodel
	var holder: Node3D = vm._offhand_mount
	_check(holder!=null and holder.get_child_count()>0, id+" "+beat+" offhand in FP")
	if holder==null or holder.get_child_count()==0:
		return
	var model: Node3D=holder.get_child(0)
	var hand: MeshInstance3D=vm._left_pivot.get_meta("hand")
	var grip:=model.find_child("Grip",true,false) as Node3D
	var aim: Vector3=grip.global_position if grip!=null else holder.to_global(vm._shield_handle)
	_check(model.scene_file_path==_expected(id,legacy) and holder.is_visible_in_tree(),id+" "+beat+" exact rendered shield")
	var err:=hand.global_position.distance_to(aim)
	_check(err<0.002,id+" "+beat+" palm seated on handle")
	if grip!=null:
		_check(absf(hand.global_basis.x.normalized().dot(grip.global_basis.y.normalized()))>0.99,id+" "+beat+" fingers across handle axis")
	if not legacy:
		var board_plane:float=SHIELD_ROWS[id][2]
		var min_z:=INF
		var max_z:=-INF
		var min_x:=INF
		var max_x:=-INF
		for i in hand.mesh.get_surface_count():
			var arr: Array=hand.mesh.surface_get_arrays(i)
			for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
				var pt:=model.to_local(hand.to_global(v))
				min_z=minf(min_z,pt.z);max_z=maxf(max_z,pt.z)
				min_x=minf(min_x,pt.x);max_x=maxf(max_x,pt.x)
		var clearance: float=(min_z-board_plane if id=="HIDE_BUCKLER" else board_plane-max_z)*model.global_basis.z.length()
		_check(grip!=null and clearance>0.005,id+" "+beat+" hand clears board rear plane")
		_check(max_x-min_x<0.225,id+" "+beat+" hand spans the widened handle")
		print("FP_SHIELD ",id," ",beat," err_m=",err," clearance_m=",clearance," hand_span_model=",max_x-min_x)
	else:
		print("FP_SHIELD_LEGACY ",id," ",beat," err_m=",err)

func _check_tp(id: String, legacy: bool) -> void:
	var rig: Skeleton3D=leader._skinned_trial._skeleton
	var slot:=rig.get_node_or_null("Offhand") as BoneAttachment3D
	_check(slot!=null and slot.get_child_count()>0,id+" third person offhand")
	if slot==null or slot.get_child_count()==0:
		return
	var model:=slot.get_child(0) as Node3D
	_check(model.scene_file_path==_expected(id,legacy),id+" exact rendered third-person shield")
	if not legacy:
		var grip:=model.find_child("Grip",true,false) as Node3D
		var rest:=rig.get_bone_global_rest(rig.find_bone("Hand.L")).basis.inverse()
		var expected:=slot.to_global(rest*Vector3(0.012,-0.054,-0.006))
		_check(grip!=null and grip.global_position.distance_to(expected)<0.002,id+" third-person anchor at original purchase")
		print("TP_SHIELD ",id," err_m=",grip.global_position.distance_to(expected) if grip!=null else INF)

func _rear_photo(id: String, legacy: bool) -> void:
	var vm: Node=pc._fp_viewmodel
	var model: Node3D=vm._offhand_mount.get_child(0)
	var grip:=model.find_child("Grip",true,false) as Node3D
	var at: Vector3=grip.global_position if grip!=null else vm._offhand_mount.to_global(vm._shield_handle)
	var observer:=Camera3D.new()
	root.add_child(observer)
	observer.fov=54.0
	observer.near=0.015
	observer.cull_mask=pc.camera.cull_mask
	var back:=model.global_basis.z.normalized()*(1.0 if id=="HIDE_BUCKLER" else -1.0)
	observer.global_position=at+back*.42+model.global_basis.x.normalized()*.30+Vector3.UP*.13
	observer.look_at(at)
	observer.current=true
	await _p2_photo(id+"-rear")
	pc.camera.current=true
	observer.queue_free()
