extends "res://scripts/tools/verify_q3c.gd"
## Native unassisted rival, scripted real viewport control only. No teleports, damage or disabled actor.
func _exercise() -> void:
	press(_shell._title,"Start")
	await frames(6)
	press(_shell._title,"Gauntlet")
	await frames(3)
	press(_shell._page,"Enter the ring")
	await wait_launch()
	if not check(_game.is_gauntlet_review() and _game.is_arena_bout_active(),"Native live duel ready"):return
	var session:Node=_shell._battle_session
	var hero:Node=_game.get_faction_leader(0)
	var rival:Node=_game.arena_bout.opponent_nodes[0]
	var pc:Node=_game.player_controller
	# Real configurable POV and target-lock controls, matched existing jab test path.
	if not pc.is_first_person:key(_prefs.get_keybind("pov_toggle"))
	await frames(6)
	key(_prefs.get_keybind("target_lock"))
	var start_hp:float=rival.hp
	var accepted:=0
	var counted:=0
	var last_hp:float=rival.hp
	for attempt in range(65):
		if _game.arena_bout.has("verdict"):break
		if not is_instance_valid(hero) or not is_instance_valid(rival):break
		if not pc.target_lock.engaged():key(_prefs.get_keybind("target_lock"))
		# Let the native AI approach and recover. No change to either actor's state.
		if hero.global_position.distance_to(rival.global_position)>1.2 or hero.knocked_down or hero.is_out_of_commission():
			for i in range(40):await physics_frame
			continue
		Harness.arm(self,true)
		for i in range(10):await physics_frame
		for i in range(12):
			if _game.arena_bout.has("verdict"):break
			Harness.drag_arm(self,Vector2(-3,-14))
			await physics_frame
		Harness.arm(self,false)
		for i in range(20):await physics_frame
		if rival.hp<last_hp:
			accepted+=1
			if pc._chieftain_combat.solid!=null and pc._chieftain_combat.solid.hit_count>0:counted+=1
			print("G1R LIVE PLAYER HP attempt=",attempt," rival old=",last_hp," new=",rival.hp," hero hp=",hero.hp)
			last_hp=rival.hp
			if accepted==1:await screenshot("g1r-live-player-contact")
	print("G1R LIVE PLAY SUMMARY player accepts=",accepted," solid hits observed=",counted," rival ",start_hp," -> ",rival.hp," result=",_game.arena_bout.get("gauntlet_result","unresolved"))
	check(accepted>0 and counted>0,"Actual native live player contact accepted")
	if _game.arena_bout.has("verdict"):
		for i in range(200):
			await process_frame
			if is_instance_valid(session._banner):break
		check(session.results.get("gauntlet_result")=="win","Native win achieved through actual scripted player input")
		await screenshot("g1r-live-player-result")
		if is_instance_valid(session._banner):press(session._banner,"Leave")
	else:
		check(false,"Native win not achieved within finite live input budget")
		session.return_to_title()
	await frames(12)
	check(not _game.game_active and not FileAccess.file_exists(_game.CAMPAIGN_SAVE_PATH),"Live play isolated cleanup")
