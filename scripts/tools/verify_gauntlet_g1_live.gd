extends "res://scripts/tools/verify_q3c.gd"
## Fully live native rival, no damage injection, target immobilization, teleport or custom combat logic.
func _exercise() -> void:
	press(_shell._title,"Start")
	await frames(6)
	press(_shell._title,"Gauntlet")
	await frames(3)
	press(_shell._page,"Enter the ring")
	await wait_launch()
	var session:Node=_shell._battle_session
	if not check(_game.is_gauntlet_review() and _game.is_arena_bout_active(),"Actual live unarmed G1 duel"):return
	var hero:Node=_game.get_faction_leader(0)
	var rival:Node=_game.arena_bout.opponent_nodes[0]
	var hp:float=hero.hp
	var first_hp:float=hp
	var accepted:=0
	var with_native_swing:=0
	var prev_swing:RefCounted=null
	var initial_xp:float=_game.factions[0].xp
	var initial_train:float=hero.training_xp
	var rival_train:float=rival.training_xp
	var before_stock:Dictionary=_game.factions[0].stockpile.duplicate(true)
	# Player deliberately provides no attack input: live AI must approach and act under the game rules.
	for tick in range(5400):
		await physics_frame
		if not is_instance_valid(hero) or not is_instance_valid(rival):break
		var active:RefCounted=rival._npc_melee_swing
		if hero.hp<hp or (not hero.is_arena_combatant and not _game.arena_bout.get("show_result",false) and hero.hp!=hp):
			accepted+=1
			if active!=null or prev_swing!=null:with_native_swing+=1
			print("G1R LIVE HP tick=",tick," old=",hp," new=",hero.hp," native swing observed=",active!=null or prev_swing!=null)
			hp=hero.hp
		prev_swing=active
		if _game.arena_bout.has("verdict"):break
	print("G1R LIVE SUMMARY hits=",accepted," observed native swing=",with_native_swing," first_hp=",first_hp," final_hp=",hero.hp," result=",_game.arena_bout.get("gauntlet_result","unresolved")," rival training ",rival_train," -> ",rival.training_xp)
	check(accepted>0,"Native active AI inflicted real HP change without fixture")
	check(_game.factions[0].xp==initial_xp and hero.training_xp==initial_train and _game.factions[0].stockpile==before_stock,"No player campaign XP/training/stock conversion during live duel")
	if _game.arena_bout.has("verdict"):
		for tick in range(200):
			await process_frame
			if is_instance_valid(session._banner):break
		check(session.results.get("gauntlet_result")=="loss","Naturally completed loss uses native KO result")
		await screenshot("g1r-natural-loss")
		if is_instance_valid(session._banner):press(session._banner,"Leave")
	else:
		check(false,"Native natural loss did not finish within bounded 90s simulation")
		session.return_to_title()
	await frames(12)
	check(not _game.game_active and not FileAccess.file_exists(_game.CAMPAIGN_SAVE_PATH),"Live duel leaves clean campaign slot")
