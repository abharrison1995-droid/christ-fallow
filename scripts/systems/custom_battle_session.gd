extends Node
## Owns a mounted custom battle underneath the title scene (B0, Job 19). It mirrors CampaignSession
## but never reads or writes the campaign save: GameState.session_kind is "custom_battle" while it is
## mounted, and Return to Title tears it down through GameState.end_campaign().

signal builder_requested(setup: Dictionary)
signal rematch_requested(setup: Dictionary)
signal title_restored

const Field = preload("res://scripts/systems/battle_field.gd")
const Battlefield := preload("res://scenes/main.tscn")
const BattlePoints = preload("res://scripts/core/battle_points.gd")
const BattleFill = preload("res://scripts/core/battle_fill.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
## Offsets the CPU side's fill seed from the player's so the two armies differ.
const CPU_SEED_OFFSET := 7919

var results: Dictionary = {}
var _setup: Dictionary
var _casualties: Dictionary = {}
var _raid_refresh := 0.0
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
	for side in ["player", "cpu"]:
		var cost := BattlePoints.army_cost(battle_setup[side])
		if cost < 0 or cost > battle_setup.cap:
			return false
	GameState.begin_campaign_preparation()
	while GameState.campaign_preparation_pending():
		await get_tree().process_frame
	_battle = Battlefield.instantiate()
	add_child(_battle)
	if not GameState.start_custom_battle(battle_setup):
		_dispose()
		return false
	_setup = battle_setup.duplicate(true)
	for fid in [0, 1]:
		for unit in GameState.get_faction_units(fid):
			unit.battle_casualty.connect(_record_loss.bind(fid, unit.get_instance_id()))
	_raid_refresh = 0.0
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
	_setup = {}
	_casualties.clear()
	results = {}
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


func _physics_process(delta: float) -> void:
	if not is_mounted() or _returning or _banner != null or not GameState.is_custom_battle():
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
	_banner = CanvasLayer.new()
	_banner.name = "CustomBattleBanner"
	_banner.layer = 10
	add_child(_banner)
	var center := CenterContainer.new()
	_banner.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.theme = Look.create_bone_ledger()
	center.add_child(card)
	var stack := VBoxContainer.new()
	card.add_child(stack)
	var sides := ["First army", "Second army"] if GameState.spectating_battle() else ["Player", "CPU"]
	var title := "Draw" if winner < 0 else "%s wins" % sides[winner]
	stack.add_child(Look.label(title, &"SectionTitle", 32))
	var table := GridContainer.new()
	table.columns = 4
	table.add_theme_constant_override("h_separation", 28)
	stack.add_child(table)
	for header in ["Army", "Casualties", "Survivors", "KOs"]:
		table.add_child(Look.label(header, &"QuietLabel", 20))
	for fid in [0, 1]:
		var row: Dictionary = results.armies[fid]
		for value in [sides[fid], row.casualties, row.survivors, row.kos]:
			table.add_child(Look.label(str(value), &"SectionTitle", 22))
	stack.add_child(Look.label("Includes Chieftains. KOs count enemies downed.", &"QuietLabel", 17))
	var rematch := Look.button("Rematch", _restart.bind(true))
	stack.add_child(rematch)
	stack.add_child(Look.button("Back to Builder", _restart.bind(false)))
	stack.add_child(Look.button("Back to Title", return_to_title))
	rematch.grab_focus()


func _restart(rematch: bool) -> void:
	if _returning:
		return
	_returning = true
	_finish_restart.call_deferred(rematch)


func _finish_restart(rematch: bool) -> void:
	var setup := _setup.duplicate(true)
	_dispose()
	_returning = false
	if rematch:
		rematch_requested.emit(setup)
	else:
		builder_requested.emit(setup)
