extends "res://docs/reviews/wildlife_contact_handoff/qa/inspect.gd"
## Same runtime fixtures, but hit reactions must stay on the visible rig.
func extra() -> void:
	var best:=0.0
	var lane:=station
	for x in range(-120,121,4):
		for z in range(-120,121,4):
			var p: Vector3=nav.ground(station+Vector3(x,0,z))
			var end: Vector3=nav.ground(p+Vector3.FORWARD*9)
			var rise: float=(end.y-p.y)/9.0
			if rise>best and rise<0.39 and nav.can_traverse(p,end) and game.world_node.footprint_obstruction(p,1.5).is_empty():
				best=rise
				lane=p
	print("LANE ",lane," grade ",best)
	for key in IDS:
		var a=spawn(key,lane)
		eye(a,profiles[key].body_height_ref)
		await _frames(35)
		a._roam_target=lane+Vector3.FORWARD*9
		for i in 166:
			await physics_frame
			eye(a,profiles[key].body_height_ref)
			sample(a,key,"slope",i)
		print("SLOPE ",key," from ",lane," to ",a.global_position)
		a.queue_free()
		await _frames(3)
	for key in IDS:
		var a=spawn(key,station)
		var h: float=profiles[key].body_height_ref
		eye(a,h)
		await _frames(15)
		var old_root=a._visual_root
		_place_wild(a,nav.ground(station+Vector3.RIGHT*410))
		await _frames(8)
		_check(a._visual_root==null and a._contact==null,"Unloaded "+key)
		_place_wild(a,nav.ground(station))
		await _frames(16)
		_check(not is_instance_valid(old_root) and a._visual_root!=null and (not flag or a._contact.active),"Remounted "+key)
		var home: Vector3=nav.ground(station+Vector3(11,0,0))
		_place(hero,home)
		var aim: Vector3=a.projectile_hit_center()
		var hp: float=a.hp
		var high := aim + Vector3.UP * (h+1.0)
		Shot.spawn(hero,0,high+Vector3.RIGHT*4,high,9,35,"ARROW")
		await _frames(14)
		_check(a.hp == hp and not a.projectile_contact(high+Vector3.RIGHT*4,high-Vector3.RIGHT*4), "Miss above "+key)
		Shot.spawn(hero,0,aim+Vector3.RIGHT*4,aim,9,35,"ARROW")
		var hit:=false
		var hit_visual:=true
		var attack_visual:=true
		var attacked:=false
		var took:=false
		var start_hp: float=hero.hp
		var count:=0
		var clip: String=a._attack_clip
		var resumed := false
		var embedded_visible := true
		var previous_hp := start_hp
		var attacks: Array[int] = []
		for i in 224:
			await physics_frame
			eye(a,h)
			if a._hit_flash_timer>0:
				hit=true
				hit_visual=hit_visual and (not flag or (a._contact.active and a._contact.recovering and a._contact.model.is_visible_in_tree() and a._contact.skins.all(func(m): return not m.visible)))
			if a._bite_player.current_animation==clip:
				attacked=true
				attack_visual=attack_visual and (not flag or (a._contact.active == a._contact.recovering))
			if attacked and a._bite_remaining <= 0 and a._bite_player.current_animation != clip and (not flag or a._contact.active):
				resumed = true
			if a._embedded_projectiles != null:
				for shaft in a._embedded_projectiles._visuals:
					embedded_visible = embedded_visible and shaft.is_visible_in_tree()
			if hero.hp<previous_hp:
				attacks.append(i)
				previous_hp=hero.hp
				took=true
			if a.velocity.length()>a.move_speed*0.8:
				if sample(a,key,"run",i):count+=1
			if movie and i%2==0 and i<132:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(out_dir.path_join("%s-chase-%03d.jpg"%[key.get_file(),i]),0.94)
		print("COMBAT ",key," attack=",clip," shot=",hp-a.hp," leader loss=",start_hp-hero.hp," run=",count," impacts=",attacks," cooldown=",a._attack_cd)
		_check(hit and hp>a.hp and hit_visual,"Projectile reaction "+key)
		_check(attacked and took and attack_visual,"Attack contact "+key)
		_check(resumed and embedded_visible, "Recovery and attachment visibility "+key)
		a.queue_free()
		await _frames(5)
		_place(hero,nav.ground(station+Vector3.BACK*45))
	await zone_shots()
	await obstacles()
	for i in 2:
		var a=spawn(IDS[i],station+Vector3.RIGHT*i*5)
		eye(a,1.3)
	await _frames(10)
	var ids: Array=[]
	for a in game.wildlife_container.get_children():
		if a.regional_species in IDS:ids.append(a.regional_species)
	ids.sort()
	_check(game.save_game(),"Real campaign save")
	_check(game.load_game(),"Real campaign load")
	await _frames(20)
	var result: Array=[]
	for a in game.wildlife_container.get_children():
		if a.regional_species in IDS:result.append(a.regional_species)
	result.sort()
	print("RESTORE ",ids," -> ",result)
	_check(ids==result and result.size()>=2,"Stable species")

# Stage one real stone footprint and use an existing authored cliff boundary.
