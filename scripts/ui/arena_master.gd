extends RefCounted
## The master offers two separate competitions. Keep the last reply as the Esc path.
const HEADSHOT = preload("res://assets/ui/portraits/04-earthroot-highlands/flint_clasp_man.png")
const Rules = preload("res://scripts/core/arena_rules.gd")
const Grand = preload("res://scripts/core/grand_bouts.gd")


static func open(arena) -> void:
	var leader := GameState.get_faction_leader(0)
	if not Grand.at_master(arena, leader) or GameState.is_arena_bout_active():
		return
	var card := Grand.gauntlet(GameState.gauntlet_stage)
	var reason := "Rest for %ds." % ceili(GameState.arena_cooldown) if GameState.arena_cooldown > 0 else ""
	var line := "The Gauntlet is yours alone. For a friendly bout, step into the ring or choose a fighter to watch."
	if not reason.is_empty():
		line = reason
	GameState.hud_controller.open_dialogue({"bounds": Vector2(720, 590), "portrait": HEADSHOT, "title": "Grand Arena", "name": "Arena Master", "line": line,
		"replies": [
			{"text": card.name, "action": Rules.start_grand.bind(GameState, arena, leader), "disabled_reason": reason},
			{"text": "Exhibition · Participate", "action": _pick.bind(arena, leader, 0), "disabled_reason": reason},
			{"text": "Exhibition · Spectate", "action": _pick.bind(arena, null, 0), "disabled_reason": reason},
			{"text": "Combat Test Sandbox", "action": _sandbox.bind(arena), "disabled_reason": reason},
			{"text": "Leave"}]})


static func _sandbox(arena) -> void:
	GameState.hud_controller.open_dialogue({"sandbox": true, "host": arena})


static func _pick(arena, fighter, page: int) -> void:
	var candidates := []
	for unit in GameState.get_faction_units(0, true):
		if unit != fighter and not unit.is_leader and Rules._check_fighter_eligibility(unit, true).ok:
			candidates.append(unit)
	if fighter != null:
		for animal in GameState.wildlife_container.get_children():
			if animal.get("owner_faction") == 0 and Grand.eligible_mount(animal):
				candidates.append(animal)
	var replies := []
	if page * 2 >= candidates.size():
		page = 0
	for i in range(page * 2, mini(page * 2 + 2, candidates.size())):
		var actor: Node = candidates[i]
		var label := str(actor.animal_type).capitalize() if actor.get("animal_type") != null else str(actor.unit_name)
		var action := _pick.bind(arena, actor, 0) if fighter == null else Rules.start_grand.bind(GameState, arena, fighter, actor)
		replies.append({"text": label, "action": action})
	if candidates.size() > 2:
		replies.append({"text": "More fighters", "action": _pick.bind(arena, fighter, page + 1)})
	replies.append({"text": "Back", "action": open.bind(arena)})
	var line := "Choose a tribesman to watch." if fighter == null else "Choose a sparring opponent for %s. Your tribe and mounts are safe." % fighter.unit_name
	if candidates.is_empty():
		line = "No eligible fighters are available."
	GameState.hud_controller.open_dialogue({"bounds": Vector2(720, 590), "portrait": HEADSHOT, "title": "Friendly exhibition", "name": "Arena Master", "line": line, "replies": replies})
