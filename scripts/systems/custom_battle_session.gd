extends Node
## Owns a mounted custom battle underneath the title scene (B0, Job 19). It mirrors CampaignSession
## but never reads or writes the campaign save: GameState.session_kind is "custom_battle" while it is
## mounted, and Return to Title tears it down through GameState.end_campaign().
##
## B0 placeholder: the battle is the cleared Crown Ridges field with the player's Chieftain and a
## banner listing both sides' random-filled armies. Job 20 adds the builder, the armies and the AI.

signal title_restored

const Battlefield := preload("res://scenes/main.tscn")
const BattlePoints = preload("res://scripts/core/battle_points.gd")
const BattleFill = preload("res://scripts/core/battle_fill.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
## Offsets the CPU side's fill seed from the player's so the two armies differ.
const CPU_SEED_OFFSET := 7919

var _battle: Node
var _banner: CanvasLayer
var _returning := false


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
	if not result.has("player"):
		result["player"] = BattleFill.random_fill(cap, seed_value)
	if not result.has("cpu"):
		result["cpu"] = BattleFill.random_fill(cap, seed_value + CPU_SEED_OFFSET)
	return result


func launch(setup: Dictionary = {}) -> bool:
	if is_instance_valid(_battle) or _returning or GameState.game_active:
		return false
	var battle_setup := default_setup(setup)
	GameState.begin_campaign_preparation()
	while GameState.campaign_preparation_pending():
		await get_tree().process_frame
	_battle = Battlefield.instantiate()
	add_child(_battle)
	if not GameState.start_custom_battle(battle_setup):
		_dispose()
		return false
	_show_banner()
	return true


func return_to_title() -> void:
	if _returning or not is_instance_valid(_battle):
		return
	_returning = true
	_finish_return.call_deferred()


func _finish_return() -> void:
	_dispose()
	_returning = false
	title_restored.emit()


func _dispose() -> void:
	if is_instance_valid(_banner):
		remove_child(_banner)
		_banner.queue_free()
	_banner = null
	remove_child(_battle)
	_battle.queue_free()
	_battle = null
	GameState.end_campaign()


func _exit_tree() -> void:
	if is_instance_valid(_battle):
		GameState.end_campaign()


## Placeholder until Job 20: a ledger card with both armies and the way back to the title.
func _show_banner() -> void:
	_banner = CanvasLayer.new()
	_banner.name = "CustomBattleBanner"
	# Under the HUD's UILayer (3) so the pause menu covers it.
	_banner.layer = 2
	add_child(_banner)
	var card := PanelContainer.new()
	card.name = "Card"
	card.theme = Look.create_bone_ledger()
	card.add_theme_stylebox_override("panel", Look.panel(Look.LEDGER_MAT, Color("3c2d1f"), 8, 2))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.offset_left = -300.0
	card.offset_right = 300.0
	card.offset_top = 96.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(card)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 4)
	card.add_child(stack)
	stack.add_child(Look.label("CUSTOM BATTLE", &"SectionTitle", 22))
	stack.add_child(Look.label("Placeholder field: the armies, the CPU Chieftain and the fight arrive in Job 20.", &"QuietLabel", 14))
	var setup: Dictionary = GameState.custom_battle
	for side: Array in [["Your army", "player"], ["CPU army", "cpu"]]:
		var army: Dictionary = setup.get(side[1], {})
		var line := Look.label("%s: %s" % [side[0], army_line(army)], &"", 15)
		line.name = "%sLine" % str(side[1]).capitalize()
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(line)
	stack.add_child(Look.label("Saving, loading and sleep are off. Pause (Esc) → Return to Title ends the battle.", &"QuietLabel", 13))
	_hide_campaign_objective()


## The campaign objective bar ("place your Tribal Campfire", "Raiders Active") means nothing on a
## battlefield. Hide it here, and again whenever a HUD toggle shows it, without touching the HUD.
## The HUD and this connection are freed together when the battle scene goes.
func _hide_campaign_objective() -> void:
	var hud: Control = GameState.hud_controller
	if hud == null:
		return
	var panel: Variant = hud.get("_objective_panel")
	if not (panel is Control):
		return
	var objective: Control = panel
	objective.visible = false
	objective.visibility_changed.connect(func() -> void:
		if GameState.is_custom_battle() and is_instance_valid(objective) and objective.visible:
			objective.set_deferred("visible", false))


## "Chieftain T1 · 7 warriors · Spent 595 of 600 · 5 left".
static func army_line(army: Dictionary) -> String:
	if army.is_empty():
		return "none"
	return "Chieftain T%d · %d warriors · %s" % [int(army.get("chieftain_tier", 0)), int(army.get("units", 0)), BattleFill.summary(army)]
