extends Node
## Owns a mounted custom battle underneath the title scene (B0, Job 19). It mirrors CampaignSession
## but never reads or writes the campaign save: GameState.session_kind is "custom_battle" while it is
## mounted, and Return to Title tears it down through GameState.end_campaign().

signal builder_requested(setup: Dictionary)
signal rematch_requested(setup: Dictionary)
signal title_restored

const Arena = preload("res://scripts/core/arena_rules.gd")
const Sandbox = preload("res://scripts/core/combat_sandbox.gd")
const Gauntlet = preload("res://scripts/core/gauntlet_review.gd")
const Field = preload("res://scripts/systems/battle_field.gd")
const Battlefield := preload("res://scenes/main.tscn")
const BattlePoints = preload("res://scripts/core/battle_points.gd")
const BattleFill = preload("res://scripts/core/battle_fill.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
const OchreHud = preload("res://scripts/ui/ochre_hud.gd")
## Offsets the CPU side's fill seed from the player's so the two armies differ.
const CPU_SEED_OFFSET := 7919

var results: Dictionary = {}
var _setup: Dictionary
var _casualties: Dictionary = {}
var _raid_refresh := 0.0
var _battle: Node
var _banner: CanvasLayer
var _returning := false
var _gauntlet_attempt := 1
var _gauntlet_fp := false
var _gauntlet_retry := false
var _generation := 0
var _preparing := false


func _ready() -> void:
	GameState.title_requested.connect(return_to_title)


func is_mounted() -> bool:
	return is_instance_valid(_battle)


## The battle setup: the cap, the seed, and both sides' armies. Missing fields take the defaults:
## the provisional default cap and a random fill for each side from the seed.
static func default_setup(setup: Dictionary = {}) -> Dictionary:
	var result := setup.duplicate(true)
	var cap := BattlePoints.clamp_cap(int(result.get("cap", BattlePoints.DEFAULT_CAP)))
	var seed_value := int(result.get("seed", 0))
	if seed_value <= 0:
		seed_value = randi_range(1, 999999)
	result["cap"] = cap
	result["seed"] = seed_value
	if result.has("sandbox"):
		result.player = {"chieftain_tier": 0, "counts": {}, "units": 0}
		result.cpu = result.player.duplicate(true)
		result.spectate = false
		return result
	if not result.has("player"):
		result["player"] = BattleFill.random_fill(cap, seed_value)
	if not result.has("cpu"):
		result["cpu"] = BattleFill.random_fill(cap, seed_value + CPU_SEED_OFFSET)
	return result


func launch(setup: Dictionary = {}) -> bool:
	if is_instance_valid(_battle) or _returning or _preparing or GameState.game_active:
		return false
	if setup.has("gauntlet_mode") and not Gauntlet.valid(setup):
		return false
	if setup.has("sandbox") and not Sandbox.valid(setup.sandbox):
		return false
	var marked := setup.has("gauntlet_mode")
	var battle_setup := default_setup(Gauntlet.setup() if marked else setup)
	if marked:
		battle_setup.gauntlet_attempt = _gauntlet_attempt if _gauntlet_retry else 1
	else:
		_gauntlet_attempt = 1
		_gauntlet_fp = false
	_gauntlet_retry = false
	for side in ["player", "cpu"]:
		var cost := BattlePoints.army_cost(battle_setup[side])
		if cost < 0 or cost > battle_setup.cap:
			return false
	_preparing = true
	_generation += 1
	var generation := _generation
	GameState.begin_campaign_preparation()
	while GameState.campaign_preparation_pending():
		await get_tree().process_frame
		if generation != _generation or not is_inside_tree():
			_preparing = false
			return false
	_preparing = false
	_battle = Battlefield.instantiate()
	add_child(_battle)
	if not GameState.start_custom_battle(battle_setup):
		_dispose()
		return false
	if battle_setup.has("sandbox") and not Arena.start_sandbox(GameState, null, battle_setup.sandbox):
		_dispose()
		return false
	if Gauntlet.active(GameState):
		var fighters: Array = GameState.arena_bout.get("combatant_ids", [])
		var rivals: Array = GameState.arena_bout.get("opponent_nodes", [])
		if fighters.size() != 1 or rivals.size() != 1 or not is_instance_valid(rivals[0]):
			_dispose()
			return false
		GameState.gauntlet_launch_hold = true
		GameState.set_manual_pause(true)
		_gauntlet_attempt = battle_setup.gauntlet_attempt
		if _gauntlet_attempt == 1 and is_instance_valid(GameState.player_controller):
			_gauntlet_fp = GameState.player_controller.is_first_person
		GameState.arena_bout.gauntlet_controller = GameState.player_controller
		GameState.arena_bout.gauntlet_hero = GameState.get_faction_leader(0)
	_setup = battle_setup.duplicate(true)
	for fid in [0, 1]:
		for unit in GameState.get_faction_units(fid):
			unit.battle_casualty.connect(_record_loss.bind(fid, unit.get_instance_id()))
	_raid_refresh = 0.0
	return true


func generation() -> int:
	return _generation


func begin_gauntlet_play(expected_generation: int) -> void:
	if expected_generation != _generation or not is_mounted() or not Gauntlet.active(GameState) or not _setup.has("gauntlet_mode") or not GameState.gauntlet_launch_hold:
		return
	GameState.gauntlet_launch_hold = false
	GameState.set_manual_pause(false)
	var pc = GameState.player_controller
	if is_instance_valid(pc):
		pc.set_first_person(_gauntlet_fp)
		pc.sync_mouse_capture()


func return_to_title() -> void:
	if _returning or not is_instance_valid(_battle):
		return
	_returning = true
	_finish_return.call_deferred()


func _finish_return() -> void:
	_dispose()
	_gauntlet_attempt = 1
	_gauntlet_retry = false
	_gauntlet_fp = false
	_returning = false
	title_restored.emit()


func _dispose() -> void:
	_generation += 1
	# Detached nodes were owned by this disposable bout, not campaign data.
	if _setup.has("gauntlet_mode"):
		var bout: Dictionary = GameState.arena_bout
		for actor in [bout.get("gauntlet_hero"), bout.get("gauntlet_controller"), bout.get("arena")] + bout.get("opponent_nodes", []):
			if is_instance_valid(actor) and not actor.is_queued_for_deletion() and actor.get_parent() == null:
				actor.queue_free()
	_setup = {}
	_casualties.clear()
	results = {}
	if is_instance_valid(_banner):
		remove_child(_banner)
		_banner.queue_free()
	_banner = null
	if is_instance_valid(_battle):
		if _battle.get_parent() == self:
			remove_child(_battle)
		_battle.queue_free()
	_battle = null
	GameState.end_campaign()


func _exit_tree() -> void:
	if is_instance_valid(_battle):
		GameState.end_campaign()


func _physics_process(delta: float) -> void:
	if not is_mounted() or _returning or _banner != null or not GameState.is_custom_battle():
		return
	if Gauntlet.active(GameState):
		var bout: Dictionary = GameState.arena_bout
		if GameState.gauntlet_launch_hold:
			return
		if not bout.is_empty() and not bout.get("show_result", false):
			Arena.poll_gauntlet_lifecycle(GameState,bout)
		# Only the arena's latched terminal transition may publish a result; never launch data.
		if not bout.get("show_result", false):
			if bout.is_empty():
				return_to_title()
			return
		var result: String = bout.get("gauntlet_result", "void")
		if not result in ["win", "loss", "draw", "void"]:
			result = "void"
		results = {"gauntlet_result": result, "attempt": _gauntlet_attempt}
		var pc = GameState.player_controller
		if bout.has("was_fp"):
			_gauntlet_fp = bool(bout.was_fp)
		elif is_instance_valid(pc):
			_gauntlet_fp = pc.is_first_person
		GameState.set_manual_pause(true)
		_battle.process_mode = Node.PROCESS_MODE_DISABLED
		if is_instance_valid(GameState.hud_controller):
			GameState.hud_controller.hide()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var panel := preload("res://scripts/ui/arena_result.gd").new()
		_banner = panel
		add_child(panel)
		panel.show_verdict(Gauntlet.title(result), {"Retry": _restart.bind(true), "Leave": return_to_title}, true,
			"Attempt %d  •  Campaign unchanged" % _setup.gauntlet_attempt)
		return
	if _setup.has("sandbox"):
		if not GameState.custom_battle.has("sandbox_result"):
			return
		var outcome_id: int = GameState.custom_battle.sandbox_result
		results = {"winner": outcome_id}
		GameState.custom_battle.winner = outcome_id
		var verdict := preload("res://scripts/ui/arena_result.gd").new()
		_banner = verdict
		add_child(verdict)
		verdict.show_verdict("Practice won" if outcome_id == 0 else "Practice knockout", {
			"Rematch": _restart.bind(true), "Back to Builder": _restart.bind(false), "Back to Title": return_to_title
		})
		return
	var left := GameState.get_faction_leader(0)
	var right := GameState.get_faction_leader(1)
	if left == null or right == null:
		var winner := outcome(left == null, right == null)
		results = _snapshot(winner)
		GameState.custom_battle["winner"] = winner
		GameState.set_manual_pause(true)
		_battle.process_mode = Node.PROCESS_MODE_DISABLED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_show_banner(winner)
		return
	if not GameState.is_paused:
		_raid_refresh -= delta
		if _raid_refresh <= 0.0:
			Field.direct_raids()
			_raid_refresh = 0.5


## Called only once at least one Chieftain has fallen.
static func outcome(first_fell: bool, second_fell: bool) -> int:
	return -1 if first_fell and second_fell else (1 if first_fell else 0)


## Wounding followed by bleed-out counts once, even if the body disappears.
func _record_loss(attacker: int, fid: int, instance: int) -> void:
	if results.is_empty() and not _casualties.has(instance):
		_casualties[instance] = {"side": fid, "attacker": attacker}


func _snapshot(winner: int) -> Dictionary:
	var armies := []
	for side in ["player", "cpu"]:
		armies.append({"casualties": 0, "survivors": int(_setup[side].units) + 1, "kos": 0})
	for loss in _casualties.values():
		armies[loss.side].casualties += 1
		armies[loss.side].survivors -= 1
		if loss.attacker == 1 - loss.side:
			armies[loss.attacker].kos += 1
	return {"winner": winner, "armies": armies}


func _show_banner(winner: int) -> void:
	# Job 36: the results card stands alone; the frozen battle's HUD drops away behind it.
	if is_instance_valid(GameState.hud_controller):
		GameState.hud_controller.hide()
	_banner = CanvasLayer.new()
	_banner.name = "CustomBattleBanner"
	_banner.layer = 10
	add_child(_banner)
	var center := CenterContainer.new()
	_banner.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Job 36 (A7): the results card is a limestone slab with the tally, a Barlow verdict and tabular figures.
	var card := PanelContainer.new()
	card.theme = Look.create_bone_ledger()
	card.add_theme_stylebox_override("panel", BuildSkin.slab_style())
	center.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	card.add_child(stack)
	var sides := ["First army", "Second army"] if GameState.spectating_battle() else ["Player", "CPU"]
	var title := "Draw" if winner < 0 else "%s wins" % sides[winner]
	if _setup.has("sandbox"):
		title = "Practice won" if winner == 0 else "Practice knockout"
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	stack.add_child(head)
	var mark := TextureRect.new()
	mark.texture = BuildSkin.TALLY
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(46, 42)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(mark)
	var verdict := Look.label(title, &"", 36)
	verdict.uppercase = true
	BuildSkin.style_text(verdict, BuildSkin.display_font(), 36, BuildSkin.INK)
	head.add_child(verdict)
	var rule := TextureRect.new()
	rule.texture = BuildSkin.DIVIDER
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_SCALE
	rule.custom_minimum_size.y = 5
	rule.modulate = Color(1, 1, 1, 0.42)
	stack.add_child(rule)
	var table := GridContainer.new()
	table.columns = 4
	table.add_theme_constant_override("h_separation", 34)
	table.add_theme_constant_override("v_separation", 6)
	stack.add_child(table)
	for header in ["Army", "Casualties", "Survivors", "KOs"]:
		var caption := Look.label(header, &"", 17)
		caption.uppercase = true
		BuildSkin.style_text(caption, BuildSkin.display_font(false), 17, BuildSkin.HEADING_INK)
		table.add_child(caption)
	table.visible = not _setup.has("sandbox")
	for fid in ([] if _setup.has("sandbox") else [0, 1]):
		var row: Dictionary = results.armies[fid]
		for value in [sides[fid], row.casualties, row.survivors, row.kos]:
			var cell := Look.label(str(value), &"", 22)
			BuildSkin.style_text(cell, OchreHud.tabular_bold() if value is int else BuildSkin.display_font(), 22, BuildSkin.INK)
			if value is int:
				cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			table.add_child(cell)
	var note := Look.label("Includes Chieftains. KOs count enemies downed.", &"", 16)
	if _setup.has("sandbox"):
		note.text = "Combat Test Sandbox · No campaign rewards or losses"
	BuildSkin.style_text(note, Look.body_font(), 16, Look.LEDGER_MUTED)
	stack.add_child(note)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	stack.add_child(actions)
	var rematch := Look.button("Rematch", _restart.bind(true), &"PrimaryButton")
	rematch.add_theme_font_override("font", BuildSkin.display_font())
	rematch.add_theme_font_size_override("font_size", 20)
	for button in [rematch, Look.button("Back to Builder", _restart.bind(false), &"SootButton"),
			Look.button("Back to Title", return_to_title, &"SootButton")]:
		button.custom_minimum_size = Vector2(150, 42)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)
	rematch.grab_focus()


func _restart(rematch: bool) -> void:
	if _returning:
		return
	_returning = true
	_finish_restart.call_deferred(rematch)


func _finish_restart(rematch: bool) -> void:
	var setup := _setup.duplicate(true)
	if setup.has("gauntlet_mode"):
		_gauntlet_attempt += 1
		_gauntlet_retry = true
		setup = Gauntlet.setup()
	_dispose()
	_returning = false
	if rematch:
		rematch_requested.emit(setup)
	else:
		builder_requested.emit(setup)
