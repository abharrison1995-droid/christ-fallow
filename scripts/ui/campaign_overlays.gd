extends Control

signal cover_requested
signal uncover_requested
signal modal_state_changed

const Data = preload("res://scripts/core/game_data.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const Overlay = preload("res://scripts/ui/menu_overlay.gd")
const Settings = preload("res://scripts/ui/settings_screen.gd")
const Portraits = preload("res://scripts/ui/villager_portraits.gd")
const Generations = preload("res://scripts/core/generations_system.gd")
const DialogueBox = preload("res://scripts/ui/dialogue_box.gd")

var _pause_screen: Control
var _settings: Control
var _confirmation: Control
var _dialogue: Control
var _confirmation_from_pause := false
var _pause_status: Label
var _pause_settings: Button
var _pause_resume: Button
var _pause_checkpoint: Button
var _pause_save: Button
var _pause_load: Button
var _conquest_first_choice: Button
var _results_action: Button

var _conquest_panel: Control
var _conquest_label: Label = null
var _conquest_target_fid: int = -1

var _recruit_panel: Control
var _recruit_subtitle: Label = null
var _recruit_count_label: Label = null
var _recruit_list: VBoxContainer = null
var _recruit_target_fid: int = -1
var _recruit_selected_ids: Array[int] = []
var _recruit_checks: Dictionary = {}
var _recruit_back: Button
var _recruit_confirm: Button

var _daily_report_panel: Control
var _daily_report_box: VBoxContainer = null
var _daily_report_auto_cb: CheckBox = null

var _endgame_panel: Control
var _endgame_body: Label = null
var _continue_victory_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_pause_screen()
	_build_conquest_modal()
	_build_recruit_modal()
	_build_daily_report_modal()
	_build_endgame_modal()
	GameState.conquest_triggered.connect(_on_conquest_triggered)
	GameState.victory_achieved.connect(_on_victory)
	GameState.defeat_triggered.connect(_on_defeat)
	if GameState.has_signal("daily_report_ready"):
		GameState.daily_report_ready.connect(_on_daily_report_ready)


func blocks_world_input() -> bool:
	return is_pause_visible() or captures_gameplay_shortcuts()


func captures_gameplay_shortcuts() -> bool:
	return _settings != null or _confirmation != null or is_instance_valid(_dialogue) or _conquest_panel.visible \
		or (_recruit_panel != null and _recruit_panel.visible) \
		or (_daily_report_panel != null and _daily_report_panel.visible) \
		or _endgame_panel.visible


func dismiss_confirmation() -> bool:
	if _daily_report_panel != null and _daily_report_panel.visible:
		close_daily_report()
		return true
	if _confirmation == null:
		return false
	_close_confirmation()
	return true


## The open dialogue box, or null.
func dialogue() -> Control:
	return _dialogue if is_instance_valid(_dialogue) else null


## Opens a dialogue box (DialogueBox spec). Any earlier box is closed first.
func open_dialogue(spec: Dictionary) -> Control:
	close_dialogue()
	if spec.has("lesson"):
		_dialogue = preload("res://scripts/ui/hollow_lesson.gd").new()
	else:
		_dialogue = preload("res://scripts/ui/sandbox_builder.gd").new() if spec.get("sandbox") == true else DialogueBox.new()
	add_child(_dialogue)
	_dialogue.open(spec)
	_dialogue.closed.connect(close_dialogue)
	modal_state_changed.emit()
	return _dialogue


func close_dialogue() -> void:
	if not is_instance_valid(_dialogue):
		_dialogue = null
		return
	var box := _dialogue
	_dialogue = null
	remove_child(box)
	box.queue_free()
	modal_state_changed.emit()


## Number keys and Esc for an open dialogue box.
func handle_dialogue_key(event: InputEventKey) -> bool:
	return is_instance_valid(_dialogue) and _dialogue.handle_key(event)


func is_pause_visible() -> bool:
	return _pause_screen.visible


func reset() -> void:
	_clear_settings()
	_close_confirmation()
	close_dialogue()
	_pause_screen.hide()
	_endgame_panel.hide()
	_conquest_panel.hide()
	if _recruit_panel != null:
		_recruit_panel.hide()
	if _daily_report_panel != null:
		_daily_report_panel.hide()
	_conquest_target_fid = -1
	_recruit_target_fid = -1
	_recruit_selected_ids.clear()


func _build_pause_screen() -> void:
	_pause_screen = Overlay.new()
	add_child(_pause_screen)
	_pause_screen.setup("Campaign Paused", Vector2(530, 495))
	_pause_screen.hide()
	_pause_resume = _pause_action("Resume Campaign", toggle_pause, &"PrimaryButton")
	_pause_save = _pause_action("Save Campaign   F9", save_campaign)
	_pause_load = _pause_action("Load Campaign", _confirm_load)
	_pause_checkpoint = _pause_action("Return to Last Checkpoint", return_to_checkpoint)
	_pause_checkpoint.hide()
	_pause_settings = _pause_action("Settings", _open_settings)
	_pause_action("Return to Title", _confirm_title)
	_pause_status = Look.label("", &"QuietLabel")
	_pause_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_screen.content.add_child(_pause_status)


func _pause_action(caption: String, action: Callable, style: StringName = &"MenuButtonRow") -> Button:
	var button := Look.button(caption, action, style)
	button.custom_minimum_size.y = 46
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pause_screen.content.add_child(button)
	return button


## Waking Hollow only: resume, then put the chieftain back at the start of the furthest room reached.
func return_to_checkpoint() -> void:
	var cavern: Node = GameState.opening_cavern()
	if cavern == null or not cavern.is_active():
		return
	if _pause_screen.visible:
		toggle_pause()
	cavern.return_to_checkpoint()


func save_campaign() -> void:
	if GameState.save_game():
		_pause_status.text = "Campaign saved."
	else:
		_pause_status.text = "The campaign could not be saved."


func set_pause_status(message: String) -> void:
	if _pause_status != null:
		_pause_status.text = message


func quick_load_campaign() -> bool:
	if GameState.load_game():
		return true
	if is_pause_visible() and not GameState.is_custom_battle():
		var result: Dictionary = GameState.read_campaign_save()
		set_pause_status(str(result.get("error", "The campaign could not be loaded.")))
	return false


func _open_settings() -> void:
	_pause_screen.hide()
	_settings = Settings.new()
	_settings.closed.connect(func():
		_clear_settings()
		_pause_screen.show()
		_pause_resume.grab_focus()
	)
	add_child(_settings)


func _clear_settings() -> void:
	if _settings != null:
		remove_child(_settings)
		_settings.queue_free()
		_settings = null


func _confirm_load() -> void:
	var result := GameState.read_campaign_save()
	if result.has("error"):
		_pause_status.text = result["error"]
		return
	_show_confirmation("Load Campaign", "Load your save and discard progress made since it was written?", "Load Campaign", func():
		if not GameState.load_game():
			_pause_status.text = "The campaign could not be loaded."
	)


func _confirm_title() -> void:
	var warning := "End this battle? Your campaign save will stay unchanged." if GameState.is_custom_battle() else "Progress since your last save will be lost."
	_show_confirmation("Return to Title", warning, "Return to Title", _return_to_title)


func confirm_shrine(id: String, leader: Node3D) -> void:
	var offer: Dictionary = GameState.shrines.offer(GameState, id)
	if id == GameState.shrines.camp.ID:
		var brief := "Danger %d   /   Reward +%d Food\n\nA willing human worshipper throws javelins. Spare the possessed villager. Kill the masked demon to free them. Stay within 60 m.\n\nBring your party, a shield and supplies. Recruit fighters at home if you need help." % [offer.danger, offer.reward]
		_show_confirmation(offer.title, brief, "Raid camp", func(): GameState.shrines.start(GameState, id, leader), 410.0, "Prepare first")
		return
	var message := "Danger tier %d  ·  Shrine tier %d\nReward   %d Tribal XP + %s\n\n%s Stay within 60 m." % [
		offer["danger"], offer["site_rank"], offer["xp"], offer["reward_label"], offer["objective"]]
	if offer.event == "possession":
		message = "Danger tier %d  ·  End local pressure\n\n%s Stay within 60 m." % [offer.danger, offer.objective]
	_show_confirmation(offer["title"], message, "Activate Shrine", func(): GameState.shrines.start(GameState, id, leader), 330.0)


func confirm_opening_skip(action: Callable) -> void:
	_show_confirmation("Skip the Waking Hollow?",
		"You'll be moved outside with the spear and shield, Level 2 and one follower. This can't be undone.",
		"Skip the cave", action, 250.0, "Keep playing")


func _show_confirmation(title: String, message: String, caption: String, action: Callable, height: float = 260.0, cancel_caption: String = "Cancel") -> void:
	_confirmation_from_pause = _pause_screen.visible
	_pause_screen.hide()
	_confirmation = Overlay.new()
	add_child(_confirmation)
	_confirmation.setup(title, Vector2(570, height))
	var description := Look.label(message, &"QuietLabel")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirmation.content.add_child(description)
	var cancel := Look.button(cancel_caption, _close_confirmation)
	_confirmation.footer.add_child(cancel)
	_confirmation.footer.add_child(Look.button(caption, func():
		_close_confirmation()
		action.call()
	, &"PrimaryButton"))
	cancel.grab_focus()


func _close_confirmation() -> void:
	if _confirmation == null:
		return
	remove_child(_confirmation)
	_confirmation.queue_free()
	_confirmation = null
	if _confirmation_from_pause:
		_pause_screen.show()
		_pause_resume.grab_focus()


func _return_to_title() -> void:
	if not GameState.title_requested.get_connections().is_empty():
		GameState.title_requested.emit()
	else:
		GameState.end_campaign()
		get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")


func _build_conquest_modal() -> void:
	_conquest_panel = Overlay.new()
	add_child(_conquest_panel)
	_conquest_panel.setup("The Fallen Tribe", Vector2(700, 455))
	_conquest_panel.hide()
	_conquest_label = Look.label("", &"QuietLabel")
	_conquest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_conquest_panel.content.add_child(_conquest_label)
	var choices := [
		["Disband & Recruit Survivors", "Dissolve the tribe, loot stockpiles, selectively recruit up to 3 survivors, and leave persistent ruins.", "DISBAND"],
		["Make a Tributary", "Establish an autonomous Vassal Tribe paying % production tribute each day.", "TRIBUTARY"],
		["Assimilate Survivors", "Bring their remaining people and structures directly into your tribe.", "ASSIMILATE"],
	]
	for choice in choices:
		var key: String = choice[2]
		var button := Look.button(choice[0], func(): _finish_conquest(key), &"MenuButtonRow")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_conquest_panel.content.add_child(button)
		_conquest_panel.content.add_child(Look.label(choice[1], &"QuietLabel", 14))
		if _conquest_first_choice == null:
			_conquest_first_choice = button


func _on_conquest_triggered(target_fid: int) -> void:
	if not GameState.factions.has(target_fid):
		return
	_clear_settings()
	_close_confirmation()
	close_daily_report()
	if _recruit_panel != null:
		_recruit_panel.hide()
	_pause_screen.hide()
	cover_requested.emit()
	_conquest_target_fid = target_fid
	var faction: Dictionary = GameState.factions[target_fid]
	_conquest_label.text = "%s has fallen. Decide the fate of the settlement." % faction["name"]
	_conquest_panel.show()
	_conquest_first_choice.grab_focus()


func _finish_conquest(choice: String) -> void:
	var target_fid := _conquest_target_fid
	_conquest_panel.hide()
	if choice == "DISBAND" and target_fid > 0:
		var survivors: Array = GameState.get_faction_units(target_fid, true)
		if not survivors.is_empty():
			_open_recruit_modal(target_fid, survivors)
			return
	_conquest_target_fid = -1
	if target_fid > 0:
		GameState.resolve_conquest(target_fid, choice)
	if GameState.campaign_finished or _conquest_panel.visible:
		return
	if GameState.is_paused:
		_pause_screen.show()
		_pause_resume.grab_focus()
	else:
		uncover_requested.emit()


func _build_recruit_modal() -> void:
	_recruit_panel = Overlay.new()
	add_child(_recruit_panel)
	_recruit_panel.setup("Recruit Fallen Tribe Survivors", Vector2(740, 560))
	_recruit_panel.hide()

	_recruit_subtitle = Look.label("", &"QuietLabel", 14)
	_recruit_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_recruit_panel.content.add_child(_recruit_subtitle)

	_recruit_count_label = Look.label("Selected: 0 / 3", &"SectionTitle", 15)
	_recruit_count_label.add_theme_color_override("font_color", Look.ink(Look.GOLD))
	_recruit_panel.content.add_child(_recruit_count_label)

	_recruit_list = VBoxContainer.new()
	_recruit_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recruit_list.add_theme_constant_override("separation", 8)
	_recruit_panel.content.add_child(_recruit_list)

	_recruit_back = Look.button("Back", func():
		_recruit_panel.hide()
		_conquest_target_fid = _recruit_target_fid
		_recruit_target_fid = -1
		_conquest_panel.show()
		if _conquest_first_choice != null:
			_conquest_first_choice.grab_focus()
	)
	_recruit_panel.footer.add_child(_recruit_back)
	_recruit_confirm = Look.button("Confirm Disband & Recruit", confirm_disband_recruit, &"PrimaryButton")
	_recruit_panel.footer.add_child(_recruit_confirm)


func open_nomadic_recruitment(survivors: Array) -> void:
	close_daily_report()
	cover_requested.emit()
	_open_recruit_modal(GameData.NOMADIC_FACTION_ID, survivors)


func _open_recruit_modal(target_fid: int, survivors: Array) -> void:
	var nomads := target_fid == GameData.NOMADIC_FACTION_ID
	_recruit_panel.title_label.text = "Recruit Nomadic Survivors" if nomads else "Recruit Fallen Tribe Survivors"
	_recruit_back.visible = not nomads
	_recruit_confirm.text = "Confirm Survivors" if nomads else "Confirm Disband & Recruit"
	_recruit_target_fid = target_fid
	_recruit_selected_ids.clear()
	_recruit_checks.clear()
	for child in _recruit_list.get_children():
		_recruit_list.remove_child(child)
		child.queue_free()

	var fname: String = str(GameState.factions.get(target_fid, {}).get("name", "Fallen Tribe"))
	var free_beds: int = maxi(0, GameState.get_housing_capacity(0) - GameState.get_faction_units(0, true).size())
	var max_pick := mini(3, free_beds if nomads else maxi(free_beds, 1))
	if nomads:
		_recruit_subtitle.text = "The warband has broken. You can welcome up to %d survivors. Anyone you leave behind will go free." % max_pick
	else:
		_recruit_subtitle.text = "%s is disbanding. Choose up to %d survivor%s to join your tribe (unselected survivors scatter as roaming nomads)." % [
			fname, max_pick, "" if max_pick == 1 else "s",
		]

	for u in survivors:
		if not is_instance_valid(u) or u.get("is_dead") == true:
			continue
		var uid: int = int(u.get("unit_id"))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Look.card_style(false, 8))
		_recruit_list.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var p_tex: Texture2D = Portraits.get_portrait(u)
		if p_tex != null:
			var pic := TextureRect.new()
			pic.texture = p_tex
			pic.custom_minimum_size = Vector2(128, 128) if nomads else Vector2(48, 48)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(pic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var lin_id: int = int(u.get("lineage"))
		var lin_name: String = str(GameData.LINEAGE_DATA.get(lin_id, {}).get("short_name", "Tribesperson"))
		var stage_name: String = Generations.life_stage_name(int(u.get("life_stage")))
		var role_name: String = str(GameData.Role.keys()[clampi(int(u.get("role")), 0, GameData.Role.size() - 1)]).capitalize()
		var header := Look.label("%s  ·  Age %d (%s)  ·  Lv.%d" % [str(u.get("unit_name")), int(u.get("age_years")), stage_name, int(u.get("unit_level"))])
		info.add_child(header)
		var traits_arr: Array = u.get("personality_traits") if u.get("personality_traits") is Array else []
		var traits_str := ", ".join(traits_arr) if not traits_arr.is_empty() else "Steady"
		info.add_child(Look.label("%s  ·  %s  ·  Traits: %s" % [lin_name, role_name, traits_str], &"QuietLabel", 12))

		var pick_btn := Button.new()
		pick_btn.toggle_mode = true
		pick_btn.custom_minimum_size = Vector2(104, 34)
		pick_btn.text = "Select"
		pick_btn.disabled = max_pick == 0
		pick_btn.toggled.connect(func(on: bool):
			if on:
				if _recruit_selected_ids.size() >= max_pick:
					pick_btn.set_pressed_no_signal(false)
					return
				if not _recruit_selected_ids.has(uid):
					_recruit_selected_ids.append(uid)
				pick_btn.text = "Selected"
			else:
				_recruit_selected_ids.erase(uid)
				pick_btn.text = "Select"
			_recruit_count_label.text = "Selected: %d / %d" % [_recruit_selected_ids.size(), max_pick]
		)
		row.add_child(pick_btn)
		_recruit_checks[uid] = pick_btn
		if not nomads and _recruit_selected_ids.size() < max_pick and not (u.get("is_child") == true):
			pick_btn.button_pressed = true

	_recruit_count_label.text = "Selected: %d / %d" % [_recruit_selected_ids.size(), max_pick]
	_recruit_panel.show()
	if nomads:
		_recruit_confirm.grab_focus()


func confirm_disband_recruit() -> void:
	var target_fid := _recruit_target_fid
	var chosen := _recruit_selected_ids.duplicate()
	_recruit_target_fid = -1
	_conquest_target_fid = -1
	_recruit_selected_ids.clear()
	_recruit_panel.hide()
	if target_fid == GameData.NOMADIC_FACTION_ID:
		GameState.nomadic_raids.resolve(GameState, chosen)
	elif target_fid > 0:
		GameState.resolve_conquest(target_fid, "DISBAND", chosen)
	if GameState.campaign_finished or _conquest_panel.visible:
		return
	if GameState.is_paused:
		_pause_screen.show()
		_pause_resume.grab_focus()
	else:
		uncover_requested.emit()


func _build_daily_report_modal() -> void:
	_daily_report_panel = Overlay.new()
	add_child(_daily_report_panel)
	_daily_report_panel.setup("Morning Tribal Report", Vector2(680, 520))
	_daily_report_panel.hide()

	_daily_report_box = VBoxContainer.new()
	_daily_report_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_daily_report_box.add_theme_constant_override("separation", 8)
	_daily_report_panel.content.add_child(_daily_report_box)

	_daily_report_auto_cb = CheckBox.new()
	_daily_report_auto_cb.text = "Show each morning"
	_daily_report_auto_cb.button_pressed = bool(Preferences.get_value("auto_daily_report"))
	_daily_report_auto_cb.toggled.connect(func(on: bool):
		Preferences.set_value("auto_daily_report", on)
		Preferences.save()
	)
	_daily_report_panel.footer.add_child(_daily_report_auto_cb)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_daily_report_panel.footer.add_child(spacer)

	var begin_btn := Look.button("Begin Day", close_daily_report, &"PrimaryButton")
	_daily_report_panel.footer.add_child(begin_btn)


func _on_daily_report_ready(report: Dictionary) -> void:
	if not bool(Preferences.get_value("auto_daily_report")):
		return
	if _pause_screen.visible or _conquest_panel.visible or _endgame_panel.visible or _settings != null or _confirmation != null or _recruit_panel.visible:
		return
	open_daily_report(report)


func open_daily_report(report: Dictionary = {}) -> void:
	var r: Dictionary = report if not report.is_empty() else GameState.daily_report.latest_report
	for child in _daily_report_box.get_children():
		_daily_report_box.remove_child(child)
		child.queue_free()

	if _daily_report_auto_cb != null:
		_daily_report_auto_cb.set_pressed_no_signal(bool(Preferences.get_value("auto_daily_report")))

	var forecast := Look.label("Dawn of Day %d  ·  %s  ·  Weather: %s" % [GameState.day_count, GameState.get_season_name(), GameState.get_weather_name()], &"SectionTitle", 16)
	forecast.add_theme_color_override("font_color", Look.ink(Look.GOLD))
	_daily_report_box.add_child(forecast)

	if GameState.is_festival_day():
		var festival_card := PanelContainer.new()
		festival_card.add_theme_stylebox_override("panel", Look.card_style(true, 12))
		_daily_report_box.add_child(festival_card)
		var festival_text := VBoxContainer.new()
		festival_card.add_child(festival_text)
		var festival_title := Look.label(GameState.festival_name(), &"SectionTitle", 18)
		festival_title.add_theme_color_override("font_color", Look.ink(Look.GOLD))
		festival_text.add_child(festival_title)
		var announcement := "Your tribe gathers at the hearth for a day of rest and celebration."
		var host := GameState.festival_host()
		if GameState.festival_state["ceremony_completed"] == true:
			announcement += " The ceremony has been held."
		elif is_instance_valid(host) and host.get("is_shaman") == true:
			announcement += " Shaman %s will lead the rite." % str(host.unit_name)
		else:
			announcement += " The tribe will lead the rite. Consecrate an Elder Shaman to unlock its full blessing."
		var festival_detail := Look.label(announcement, &"QuietLabel", 14)
		festival_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		festival_detail.add_theme_color_override("font_color", Look.ink(Look.BONE))
		festival_text.add_child(festival_detail)

	if r.is_empty():
		_daily_report_box.add_child(Look.label("No previous day settled yet. Rest at a Sleeping Hut or Campfire after dusk to settle the day's ledger.", &"QuietLabel", 14))
	else:
		var pop_line := "Day %d Settled  ·  Population %d/%d  ·  Average Morale %.0f%%" % [
			int(r.get("day", GameState.day_count - 1)), int(r.get("population", 0)),
			int(r.get("housing", 0)), float(r.get("average_morale", 100.0)),
		]
		if int(r.get("homeless", 0)) > 0:
			pop_line += "  ·  %d Homeless" % int(r.get("homeless", 0))
		_daily_report_box.add_child(Look.label(pop_line, &"QuietLabel", 14))

		var eco: Dictionary = r.get("economy", {})
		var eco_card := PanelContainer.new()
		eco_card.add_theme_stylebox_override("panel", Look.card_style(false, 10))
		_daily_report_box.add_child(eco_card)
		var evb := VBoxContainer.new()
		evb.add_theme_constant_override("separation", 4)
		eco_card.add_child(evb)
		evb.add_child(Look.label("Production vs. Upkeep", &"SectionTitle", 14))
		for rk in Data.active_resource_keys():
			var item: Dictionary = eco.get(rk, {"produced": 0.0, "consumed": 0.0, "net": 0.0})
			var prod: float = float(item.get("produced", 0.0))
			var cons: float = float(item.get("consumed", 0.0))
			var net: float = float(item.get("net", 0.0))
			if is_zero_approx(prod) and is_zero_approx(cons) and rk != "food":
				continue
			var line := Look.label("%s:  +%.0f produced  /  -%.0f used  (Net %+.0f)" % [str(rk).capitalize(), prod, cons, net], &"QuietLabel", 13)
			if net < 0.0:
				line.add_theme_color_override("font_color", Look.ink(Look.DANGER))
			elif net > 0.0:
				line.add_theme_color_override("font_color", Look.ink(Color(0.55, 0.86, 0.62)))
			evb.add_child(line)

		var evs: Array = r.get("events", [])
		if not evs.is_empty():
			_daily_report_box.add_child(Look.label("Tribal Events", &"SectionTitle", 14))
			for s in evs:
				var el := Look.label("• " + str(s), &"QuietLabel", 13)
				el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_daily_report_box.add_child(el)

	# Fog-gated Valley News from WorldHistory
	var news := _fog_gated_valley_news(4)
	if not news.is_empty():
		_daily_report_box.add_child(Look.label("Valley News (Known Lands)", &"SectionTitle", 14))
		for n in news:
			var nl := Look.label("• Day %d: %s" % [int(n.get("day", 1)), str(n.get("summary", ""))], &"QuietLabel", 13)
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_daily_report_box.add_child(nl)

	_daily_report_panel.show()


func close_daily_report() -> void:
	if _daily_report_panel != null and _daily_report_panel.visible:
		_daily_report_panel.hide()


func _fog_gated_valley_news(limit: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if GameState.world_history == null:
		return out
	var fog_on: bool = GameState.map_exploration != null and GameState.map_exploration.enabled
	var hidden_names: Array[String] = []
	if fog_on:
		for fid in GameState.factions:
			if int(fid) <= 0 or int(fid) == 5:
				continue
			var fdata: Dictionary = GameState.factions[fid]
			var camp: Vector3 = fdata.get("camp_position", Vector3.ZERO)
			if not GameState.map_exploration.is_explored(camp):
				hidden_names.append(str(fdata.get("name", "")))
	var recent: Array[Dictionary] = GameState.world_history.recent(16)
	for i in range(recent.size() - 1, -1, -1):
		var entry: Dictionary = recent[i]
		var txt: String = str(entry.get("summary", ""))
		var hidden := false
		for hname in hidden_names:
			if not hname.is_empty() and hname in txt:
				hidden = true
				break
		if not hidden:
			out.append(entry)
			if out.size() >= limit:
				break
	return out


func _build_endgame_modal() -> void:
	_endgame_panel = Overlay.new()
	add_child(_endgame_panel)
	_endgame_panel.setup("", Vector2(640, 320))
	_endgame_panel.hide()
	_endgame_body = Look.label("", &"QuietLabel")
	_endgame_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_endgame_panel.content.add_child(_endgame_body)
	_continue_victory_btn = Look.button("Continue Living in the Valley", _on_continue_after_victory, &"PrimaryButton")
	_continue_victory_btn.hide()
	_endgame_panel.footer.add_child(_continue_victory_btn)
	_results_action = Look.button("Return to Title", _return_to_title, &"MenuButtonRow")
	_endgame_panel.footer.add_child(_results_action)


func _on_continue_after_victory() -> void:
	_endgame_panel.hide()
	GameState.continue_after_victory()
	uncover_requested.emit()


func _on_victory(reason: String) -> void:
	if _continue_victory_btn != null:
		_continue_victory_btn.show()
	_show_results("The Valley United", reason, Look.GOLD)


func _on_defeat(reason: String) -> void:
	if _continue_victory_btn != null:
		_continue_victory_btn.hide()
	_show_results("The Tribe Has Fallen", reason, Look.DANGER)


func _show_results(title: String, reason: String, color: Color) -> void:
	_clear_settings()
	_close_confirmation()
	close_daily_report()
	if _recruit_panel != null:
		_recruit_panel.hide()
	_pause_screen.hide()
	_conquest_panel.hide()
	cover_requested.emit()
	_endgame_panel.title_label.text = title
	_endgame_panel.title_label.add_theme_color_override("font_color", Look.ink(color))
	_endgame_body.text = reason
	_endgame_panel.show()
	_results_action.grab_focus()


func toggle_pause() -> void:
	if _conquest_panel.visible or (_recruit_panel != null and _recruit_panel.visible) or GameState.campaign_finished or _settings != null or _confirmation != null:
		return
	close_daily_report()
	var resume := _pause_screen.visible
	if not GameState.set_manual_pause(not resume):
		return
	if resume:
		_pause_screen.hide()
		uncover_requested.emit()
	else:
		cover_requested.emit()
		_pause_status.text = ""
		var cavern: Node = GameState.opening_cavern()
		_pause_checkpoint.visible = cavern != null and cavern.is_active()
		# Custom battles (B0) never save or load; GameState refuses the F9 and F10 routes too.
		_pause_settings.visible = not GameState.is_custom_battle()
		_pause_screen.title_label.text = "Battle Paused" if GameState.is_custom_battle() else "Campaign Paused"
		_pause_resume.text = "Resume Battle" if GameState.is_custom_battle() else "Resume Campaign"
		_pause_save.disabled = GameState.is_custom_battle()
		_pause_load.disabled = GameState.is_custom_battle()
		_pause_screen.show()
		_pause_resume.grab_focus()
