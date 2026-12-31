extends "res://docs/reviews/wildlife_motion_rollout/qa/fit_boneframe.gd"
var Sweep
const Combat = preload("res://scripts/entities/chieftain_combat.gd")
var picture := 0
var attacks_by_key := {}

func trial(key: String) -> void:
	Sweep=load("res://scripts/entities/player_combat_sweep.gd")
	if "--attack-only" in OS.get_cmdline_user_args():
		await attacks(key)
		return
	for part in ["Head", "Body", "Legs_FL", "Legs_HR", "Miss"]:
		await melee(key,part)
	await attacks(key)
	await clips(key)

func melee(key: String, part: String) -> void:
	var h: float = profiles[key].body_height_ref
	var a = spawn(key,station)
	_place(hero,nav.ground(station+Vector3.RIGHT*3.0))
	eye(a,h)
	await _frames(20)
	var surface: Node3D = a._contact.model if flag and a._contact.active else a._animal_pivot
	var zone := "Head" if part=="Miss" else part
	var marker:MeshInstance3D=marker_mesh(surface,zone)
	var aim := marker.to_global(marker.get_aabb().get_center())
	var axis: Vector3 = a.global_basis.x*(-1.0 if part=="Legs_HR" else 1.0)
	var side := axis*1.65
	if part=="Miss":aim.y=skin_ray(surface,aim+side,aim-side).top+0.08
	var start := aim+side
	var end := aim-side
	var ray := skin_ray(surface,start,end)
	var pc: Node = game.player_controller
	var c: Combat = pc._chieftain_combat
	c.finish_swing()
	c.stamina=100.0
	c.begin_windup(Basis.IDENTITY)
	c.release(GameData.WEAPON_DEFS["STONE_SPEAR"],8.0)
	var blade := PackedVector3Array([start,end])
	var before := PackedVector3Array([start+Vector3.UP*0.03,end+Vector3.UP*0.03])
	var hp:float=a.hp
	var predicted: Dictionary = Sweep.swing_contact(pc,a,before,blade)
	var label:=key.get_file()+" melee "+part
	var target_zone := -1 if part=="Miss" else (0 if part=="Head" else (1 if part=="Body" else 2))
	_check(predicted.get("zone",-1)==target_zone,label+" zone")
	_check(ray.hits==0 if part=="Miss" else ray.hits>0,label+" independent skinned triangle")
	Sweep.try_swing_contact(pc,a,start,before,blade)
	var once:float=hp-a.hp
	var kb:float=a._knockback_vel.length()
	Sweep.try_swing_contact(pc,a,start,before,blade)
	_check(is_equal_approx(hp-a.hp,once) and (once==0.0 if part=="Miss" else once>0.0),label+" game damage and one per swing")
	_check(kb==0.0 if part=="Miss" else kb>0.0,label+" knockback")
	print("MELEE ",label," triangles=",ray.hits," zone=",predicted.get("zone",-1)," damage=",once," knockback=",kb)
	c.finish_swing()
	for i in 24:
		await physics_frame
		eye(a,h)
		if movie and part in ["Body","Miss"] and i%2==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out_dir.path_join("melee-%04d.jpg"%picture),0.94)
			picture+=1
	a.queue_free()
	await _frames(3)

func attacks(key: String) -> void:
	# Independent disposable encounter start; no HP changes during the chase.
	if not _check(not hero.is_dead,key+" live staged target"):return
	hero.hp=hero.max_hp
	var a = spawn(key,station)
	var h: float = profiles[key].body_height_ref
	_place(hero,nav.ground(station+Vector3.BACK*2.0))
	eye(a,h)
	await _frames(16)
	var dest:Vector3=nav.ground(a.global_position+Vector3.FORWARD*12.)
	_place(hero,dest)
	# Controlled target, not a change to flee or aggression policy.
	a._set_aggro_target(hero)
	var run_ticks:=0
	var attack_ticks:=0
	var damage_ticks:Array[int]=[]
	var previous_hp:float=hero.hp
	var authored: bool = a._bite_player.has_animation(a._attack_clip)
	attacks_by_key[key]=str(a._attack_clip) if authored else ""
	var original_cd:float=a._attack_cooldown
	var original_windup:float=a._attack_windup
	var first_anim_tick:=-1
	for i in 190:
		await physics_frame
		eye(a,h)
		if a.velocity.length()>=a.move_speed*0.72:
			if sample(a,key,"run",i):run_ticks+=1
		if authored and a._bite_player.current_animation==a._attack_clip:
			if first_anim_tick<0:
				first_anim_tick=i
				_check(not flag or not a._contact.active,"Attack authority "+key)
			attack_ticks+=1
		if hero.hp < previous_hp:
			damage_ticks.append(i)
			print("CONTACT_EVENT ",key," tick=",i," clip_time=",a._bite_player.current_animation_position," skin_to_target_capsule=",skin_capsule_gap(a._animal_pivot,hero))
			previous_hp=hero.hp
		if movie and i%2==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out_dir.path_join("attack-%04d.jpg"%picture),0.94)
			picture+=1
	print("ATTACK ",key," clip=",a._attack_clip," authored=",authored," raw_cd=",original_cd," raw_windup=",original_windup," run_ticks=",run_ticks," attack_ticks=",attack_ticks," first_clip=",first_anim_tick," damage_ticks=",damage_ticks," hp=",hero.hp)
	_check(damage_ticks.size()>0 and (not authored or attack_ticks>0),key+" actual chase/attack damage")
	if not authored:print("HELD ",key," no source authored attack, original fallback timer=",a._attack_anim_timer," active_clip=",a._bite_player.current_animation)
	_check(not flag or run_ticks>0,key+" candidate run")
	_check(a._attack_cooldown==original_cd and a._attack_windup==original_windup,key+" attack constants unchanged")
	a.queue_free()
	await _frames(3)

func clips(key: String) -> void:
	var h: float = profiles[key].body_height_ref
	var file := "res://assets/models/regional_review/"+key+".glb"
	var model := load(file).instantiate() as Node3D
	game.world_node.add_child(model)
	model.global_position=nav.ground(station)
	var player := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var required := ["Idle",profiles[key].walk_clip,"Hit","Death"]
	if not profiles[key].run_clip in required:required.append(profiles[key].run_clip)
	if not str(attacks_by_key[key]).is_empty():required.append(attacks_by_key[key])
	else:print("HELD ",key," no source authored attack; existing procedural fallback only")
	for optional in ["Jump","Pounce","JumpAttack","FlightLoop","Glide","Takeoff","Land","Soar","Hover","GlideLoop","GlideLand","Hop","TalonStrike","ForagePeck","ScavengePeck","Display","Sing"]:
		if player.has_animation(optional) and not optional in required:required.append(optional)
	for name in required:
		if not _check(player.has_animation(name),key+" imported "+name):continue
		var anim:=player.get_animation(name)
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play(name)
		player.advance(0.0)
		print("CLIP ",key," ",name," seconds=",anim.length," loop=",anim.loop_mode)
		for j in 31:
			player.seek(anim.length*j/30.0,true)
			cam.global_position=model.global_position+Vector3(1.8,1.1,-1.3)*h
			cam.look_at(model.global_position+Vector3.UP*h*0.5)
			if movie:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(out_dir.path_join("clip-%04d.jpg"%picture),0.94)
				picture+=1
	model.queue_free()
	await _frames(3)


# Approximate contact gap from sampled visible skinned vertices to the
# existing character capsule. This is a diagnostic, not the damage rule.
func skin_capsule_gap(surface: Node3D, target: Node3D) -> float:
	var shapes:=target.find_children("*","CollisionShape3D",false,false)
	var cap: CollisionShape3D
	for candidate in shapes:
		if candidate.shape is CapsuleShape3D and not candidate.disabled:
			cap=candidate
			break
	if cap==null:return INF
	var shape:=cap.shape as CapsuleShape3D
	var axis:=maxf(0.,shape.height*0.5-shape.radius)
	var gap:=INF
	for m: MeshInstance3D in surface.find_children("*","MeshInstance3D",true,false):
		if m.skin==null or not m.is_visible_in_tree():continue
		for vertex in m.bake_mesh_from_current_skeleton_pose().get_faces():
			var local:=cap.to_local(m.to_global(vertex))
			gap=minf(gap,local.distance_to(Vector3(0,clampf(local.y,-axis,axis),0))-shape.radius)
	return gap
