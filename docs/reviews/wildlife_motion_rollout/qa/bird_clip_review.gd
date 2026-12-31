extends "res://docs/reviews/wildlife_motion_rollout/qa/inspect.gd"
## Actual imported asset clip review, not live flight or attack authority.
var pair_index:=0
const Builder=preload("res://scripts/core/world_mesh_builder.gd")
func _hide_markers(model:Node3D)->void:
	for marker in model.find_children("HitZone_*","MeshInstance3D",true,false):
		marker.hide()

func _save_frame(model:Node3D,player:AnimationPlayer,name:String,t:float,idx:int,side:String,extent:float)->bool:
	if not player.has_animation(name):
		return false
	var anim:=player.get_animation(name)
	model.show()
	player.play(name)
	player.advance(0.0)
	player.seek(anim.length*t,true)
	cam.global_position=model.global_position+Vector3(2.0,1.2,-1.5)*extent
	cam.look_at(model.global_position+Vector3.UP*extent*0.4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out_dir.path_join("bird-%04d-%s.jpg"%[idx,side]),0.94)
	model.hide()
	return true

func trial(key:String)->void:
	var legacy:=load("res://assets/models/wildlife/regional/"+key+".glb").instantiate() as Node3D
	var candidate:=load("res://assets/models/regional_review/"+key+".glb").instantiate() as Node3D
	game.world_node.add_child(legacy)
	game.world_node.add_child(candidate)
	legacy.global_position=nav.ground(station)
	candidate.global_position=legacy.global_position
	Builder._apply_psx_glb_materials(legacy)
	Builder._apply_psx_glb_materials(candidate)
	_hide_markers(legacy)
	_hide_markers(candidate)
	var a:=legacy.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var b:=candidate.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if not _check(a!=null and b!=null,key+" two real imported clips"):return
	a.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	b.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	legacy.hide()
	candidate.hide()
	var p:Dictionary=profiles[key]
	var h:float=p.review_camera_extent
	var names:Array[String]=[]
	for name in a.get_animation_list():
		if name!="RESET":names.append(name)
	for name in b.get_animation_list():
		if name!="RESET" and not name in names:names.append(name)
	for name in names:
		var original:=a.has_animation(name)
		var candidate_has:=b.has_animation(name)
		_check(candidate_has,key+" approved clip present "+name)
		var length_old:float=a.get_animation(name).length if original else -1.
		var length_new:float=b.get_animation(name).length if candidate_has else -1.
		if original and candidate_has:_check(absf(length_old-length_new)<0.0001,key+" exact original duration "+name)
		print("BIRD_CLIP ",key," ",name," original=",original," candidate=",candidate_has," start=",pair_index," len_old=",length_old," len_new=",length_new)
		for i in range(31):
			var t:=i/30.0
			if original:await _save_frame(legacy,a,name,t,pair_index,"legacy",h)
			if candidate_has:await _save_frame(candidate,b,name,t,pair_index,"candidate",h)
			pair_index+=1
	legacy.queue_free()
	candidate.queue_free()
	await _frames(3)
