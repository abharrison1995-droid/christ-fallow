extends "res://scripts/ui/drawers/feature_drawer.gd"

const Data = preload("res://scripts/core/game_data.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const FactionRegistry = preload("res://scripts/core/faction_registry.gd")
const VassalageRules = preload("res://scripts/core/vassalage_rules.gd")

var _selected_faction: int = 1
var _highlighted_faction: int = -1
var _raid_feedback_fid: int = -1
var _raid_feedback_text: String = ""
var _raid_feedback_color: Color = Look.MUTED


func _init() -> void:
	title = "Valley Diplomacy"


func reset_campaign_state() -> void:
	_selected_faction = 1
	_highlighted_faction = -1
	_raid_feedback_fid = -1
	_raid_feedback_text = ""
	_raid_feedback_color = Look.MUTED


func select_faction(faction_id: int) -> void:
	_highlighted_faction = -1
	if _selected_faction != faction_id:
		_selected_faction = faction_id
		_raid_feedback_fid = -1
		_raid_feedback_text = ""


func focus_faction(faction_id: int) -> void:
	select_faction(faction_id)
	_highlighted_faction = faction_id
	refresh()
	_scroll_to_focused_faction.call_deferred(faction_id)


func _scroll_to_focused_faction(faction_id: int) -> void:
	if not is_inside_tree():
		return
	var target_key := "faction:%d" % faction_id
	for control in find_children("*", "BaseButton", true, false):
		if control.get_meta("drawer_focus", "") == target_key:
			var btn := control as BaseButton
			if scroll_host != null:
				scroll_host.ensure_control_visible(btn)
			if btn.is_visible_in_tree() and not btn.disabled:
				btn.grab_focus()
			return
	if scroll_host != null:
		scroll_host.scroll_vertical = 0


func build_content() -> void:
	var player_pow: float = GameState.get_faction_military_power(0)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	self.add_child(columns)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 235
	columns.add_child(list)

	var valid_factions: Array[int] = GameState.get_settled_faction_ids(false, false)
	if GameState.factions.has(5):
		valid_factions.append(5)

	if not valid_factions.has(_selected_faction):
		_selected_faction = valid_factions[0] if not valid_factions.is_empty() else 1
		_raid_feedback_fid = -1
		_raid_feedback_text = ""

	for fid in valid_factions:
		var fdata: Dictionary = GameState.factions[fid]
		var col: Color = FactionRegistry.faction_color(GameState, fid)
		var target: int = fid
		var button := Look.button(fdata["name"], func():
			select_faction(target)
			refresh()
		)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.theme_type_variation = &"ListRow"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.button_pressed = target == _selected_faction
		tag(button, "faction:%d" % target)
		list.add_child(button)
		if target != _selected_faction:
			continue
		var highlighted := target == _highlighted_faction
		var card := _card(columns, Look.GOLD if highlighted else col.darkened(0.2))
		if highlighted:
			var style := Look.card_style(true, 15)
			style.set_border_width_all(2)
			style.border_width_left = 4
			card.add_theme_stylebox_override("panel", style)

		var vb := VBoxContainer.new()
		card.add_child(vb)

		var lin_key: int = int(fdata.get("primary_lineage", GameData.Lineage.CRAG_BORN))
		var god_key: int = int(fdata.get("patron_god", GameData.PatronGod.NONE))
		var lin_name: String = GameData.LINEAGE_DATA.get(lin_key, GameData.LINEAGE_DATA[GameData.Lineage.CRAG_BORN])["short_name"]
		var god_name: String = GameData.GOD_DATA.get(god_key, GameData.GOD_DATA[GameData.PatronGod.NONE])["name"]
		var state_val := GameState.get_diplomatic_state(0, fid)
		var state_str := _relation_name(fid, state_val, fdata["is_defeated"])
		var opinion := GameState.get_diplomatic_opinion(0, fid)

		var title_lbl := Label.new()
		title_lbl.text = fdata["name"]
		title_lbl.theme_type_variation = &"SectionTitle"
		title_lbl.add_theme_color_override("font_color", Look.ink(col.lightened(0.25)))
		vb.add_child(title_lbl)
		var relation := Look.label("%s   ·   Opinion %+d" % [state_str, opinion])
		vb.add_child(relation)
		var leadership := Look.label(_describe_leader(fid), &"QuietLabel")
		leadership.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(leadership)
		if Data.FAITH_ENABLED:
			vb.add_child(Look.label("%s   ·   %s   ·   Lv. %d (%d Perks)" % [lin_name, god_name, PerkSystem.get_level(fdata), PerkSystem.get_total_perk_ranks(fdata)], &"QuietLabel"))
		else:
			vb.add_child(Look.label("%s   ·   Lv. %d (%d Perks)" % [lin_name, PerkSystem.get_level(fdata), PerkSystem.get_total_perk_ranks(fdata)], &"QuietLabel"))

		var spec_lbl := Label.new()
		var preset: Dictionary = GameData.RIVAL_PRESETS.get(fid, {})
		if fid != 5:
			var breakdown: Dictionary = GameState.get_diplomatic_opinion_breakdown(0, fid)
			var god_mod: int = int(breakdown.get("god", 0))
			var tenet_mod: int = int(breakdown.get("tenets", 0))
			var offering_mod: int = int(breakdown.get("peaceful_offering", 0))
			var rel_mod: int = int(breakdown.get("actions", 0))
			var bound_mod: int = int(breakdown.get("state_bound", 0))
			var total_op: int = int(breakdown.get("total", opinion))
			var parts := PackedStringArray()
			if Data.FAITH_ENABLED:
				parts.append("God: %+d" % god_mod)
				parts.append("Tenets: %+d" % tenet_mod)
			if offering_mod != 0:
				parts.append("Peaceful Offering: %+d" % offering_mod)
			parts.append("Gifts/Actions: %+d" % rel_mod)
			if bound_mod != 0:
				var bound_label := "War Bound" if state_val == GameData.DiplomaticState.AT_WAR else ("Ally Bound" if state_val == GameData.DiplomaticState.ALLIED else "State Bound")
				parts.append("%s: %+d" % [bound_label, bound_mod])
			var cap_mod: int = total_op - (god_mod + tenet_mod + offering_mod + rel_mod + bound_mod)
			if cap_mod != 0:
				parts.append("Cap: %+d" % cap_mod)
			var rival_pow: float = GameState.get_faction_military_power(fid)
			spec_lbl.text = "%s | Units: %d | Strength: %d (Yours: %d) | Opinion Breakdown [%s]" % [
				str(preset.get("personality_desc", "")), GameState.get_faction_units(fid, true).size(), int(rival_pow), int(player_pow), ", ".join(parts)
			]
		else:
			spec_lbl.text = "%s | Living Raiders: %d" % [str(preset.get("personality_desc", "")), GameState.get_faction_units(fid, true).size()]
		spec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		vb.add_child(spec_lbl)

		if GameState.is_settled_rival(fid) and GameState.get_faction_leader(fid) != null:
			_add_diplomacy_actions(vb, fid, fdata, state_val)


func _relation_name(faction_id: int, state: int, defeated: bool) -> String:
	if defeated:
		return "Defeated"
	if GameState.has_truce(0, faction_id):
		return "Truce · %d d left" % ceili(GameState.get_truce_days(0, faction_id))
	match state:
		GameData.DiplomaticState.TRIBUTARY: return "Tributary"
		GameData.DiplomaticState.ALLIED: return "Allied"
		GameData.DiplomaticState.AT_WAR: return "At war"
	return "Neutral"


func _describe_leader(faction_id: int) -> String:
	if faction_id == 5:
		return "Nomadic raiders"
	var representative := GameState.get_faction_leader(faction_id) as Node3D
	var identity: Array = FactionRegistry.leader_identity(GameState, faction_id)
	var title := ""
	var rep_pos := Vector3.ZERO
	if representative != null:
		title = "%s %s · %s" % [identity[0], representative.unit_name, identity[1]]
		rep_pos = representative.global_position
	elif GameState.colony_simulation != null and GameState.colony_simulation.is_simplified(faction_id):
		var info: Dictionary = GameState.colony_simulation.leader_info(faction_id)
		if info.is_empty():
			return "No living representative"
		title = "%s %s · %s" % [identity[0], str(info.get("unit_name", "")), identity[1]]
		rep_pos = GameState.factions[faction_id].get("camp_position", Vector3.ZERO)
	else:
		return "No living representative"
	var player := GameState.get_faction_leader(0) as Node3D
	if player == null:
		return title
	var offset := rep_pos - player.global_position
	var directions := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var sector := posmod(roundi(atan2(offset.x, -offset.z) / (TAU / 8.0)), directions.size())
	return "%s · %d m %s" % [title, roundi(Vector2(offset.x, offset.z).length()), directions[sector]]


func _find_war_enemy(ally_id: int) -> int:
	for enemy_id in GameState.get_settled_faction_ids(false, true):
		if enemy_id == ally_id or not GameState.factions.has(enemy_id):
			continue
		if GameState.is_settled_rival(enemy_id) and GameState.is_hostile(0, enemy_id) and not GameState.has_truce(ally_id, enemy_id):
			return enemy_id
	return -1


func _add_diplomacy_actions(vb: VBoxContainer, target_id: int, fdata: Dictionary, state_val: int) -> void:
	# O15B/O15C Vassalage management: Loyalty, Tribute Rate (5%-50%), and Independence Ultimatum
	if state_val == GameData.DiplomaticState.TRIBUTARY and GameState.vassalage != null and GameState.vassalage.is_vassal(target_id, 0):
		var vrec: Dictionary = GameState.vassalage.get_vassal_record(target_id)
		var loy: float = float(vrec.get("loyalty", 62.0))
		var rate: float = float(vrec.get("tribute_rate", 0.20))
		var band: String = VassalageRules.loyalty_band(loy)
		var v_lbl := Look.label("Vassal Loyalty: %.0f%% (%s)   ·   Production Tribute: %d%%" % [loy, band, roundi(rate * 100.0)])
		v_lbl.add_theme_color_override("font_color", Look.ink(Look.DANGER if loy < 30.0 else (Look.GOLD if loy < 60.0 else Look.MOSS)))
		vb.add_child(v_lbl)
		var rate_row := HBoxContainer.new()
		rate_row.add_theme_constant_override("separation", 8)
		vb.add_child(rate_row)
		var dec_b := Button.new()
		dec_b.text = "Lower Tribute (-5%)"
		dec_b.disabled = rate <= VassalageRules.TRIBUTE_RATE_MIN + 0.001
		dec_b.pressed.connect(func():
			GameState.set_vassal_tribute_rate(target_id, rate - 0.05)
			refresh()
		)
		rate_row.add_child(dec_b)
		var inc_b := Button.new()
		inc_b.text = "Raise Tribute (+5%)"
		inc_b.disabled = rate >= VassalageRules.TRIBUTE_RATE_MAX - 0.001
		inc_b.pressed.connect(func():
			GameState.set_vassal_tribute_rate(target_id, rate + 0.05)
			refresh()
		)
		rate_row.add_child(inc_b)
		if bool(vrec.get("ultimatum_pending", false)):
			var ult_lbl := Look.label("INDEPENDENCE ULTIMATUM PENDING — Choose your response:", &"SectionTitle", 15)
			ult_lbl.add_theme_color_override("font_color", Look.ink(Look.DANGER))
			vb.add_child(ult_lbl)
			var ult_row := GridContainer.new()
			ult_row.columns = 2
			vb.add_child(ult_row)
			for resp in [
				["Lower Tribute (-10%)", "LOWER_TRIBUTE"],
				["Send Food Relief (25F)", "SEND_GIFT"],
				["Grant Independence", "GRANT_INDEPENDENCE"],
				["Refuse & Fight", "REFUSE_AND_FIGHT"],
			]:
				var rkey: String = resp[1]
				var rb := Button.new()
				rb.text = resp[0]
				rb.pressed.connect(func():
					GameState.resolve_vassal_ultimatum(target_id, rkey)
					refresh()
				)
				ult_row.add_child(rb)

	var act_row := GridContainer.new()
	act_row.columns = 2
	vb.add_child(act_row)

	var gift_b := Button.new()
	gift_b.text = "Send Gift (20F, 15W)"
	gift_b.pressed.connect(func():
		if GameState.combat_command_system:
			GameState.combat_command_system.send_gift(target_id)
	)
	tag(gift_b, "gift")
	act_row.add_child(gift_b)

	var offer: Dictionary = GameState.get_trade_offer(target_id)
	var goods: Dictionary = offer.get("goods", {"flint": 10.0})
	var goods_parts := PackedStringArray()
	for gk: String in goods:
		goods_parts.append("%.0f %s" % [float(goods[gk]), GameData.resource_label(gk)])
	var trade_b := Button.new()
	trade_b.text = "Trade (15F, 15W → %s)%s" % [", ".join(goods_parts), "" if bool(offer.get("in_person", false)) else " · Visit [E]"]
	trade_b.disabled = not bool(offer.get("valid", false)) or not bool(offer.get("in_person", false))
	trade_b.pressed.connect(func():
		if GameState.combat_command_system:
			GameState.combat_command_system.propose_trade(target_id)
			refresh()
	)
	tag(trade_b, "trade")
	act_row.add_child(trade_b)

	var preach_b := Button.new()
	preach_b.text = "Preach Faith (15 Faith)"
	preach_b.pressed.connect(func():
		if GameState.combat_command_system:
			GameState.combat_command_system.preach_religion(target_id)
	)
	tag(preach_b, "preach")
	preach_b.visible = Data.FAITH_ENABLED
	act_row.add_child(preach_b)

	var raid_feedback_lbl: Label = null
	if GameState.is_treaty_ally(0, target_id):
		raid_feedback_lbl = Look.label("", &"QuietLabel", 14)
		raid_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var ready_enemy_id: int = _find_war_enemy(target_id)
		if _raid_feedback_fid == target_id and not _raid_feedback_text.is_empty():
			raid_feedback_lbl.text = _raid_feedback_text
			raid_feedback_lbl.add_theme_color_override("font_color", Look.ink(_raid_feedback_color))
		elif ready_enemy_id > 0:
			raid_feedback_lbl.text = "War target ready: %s." % str(GameState.factions[ready_enemy_id]["name"])
			raid_feedback_lbl.add_theme_color_override("font_color", Look.ink(Look.MUTED))
		else:
			raid_feedback_lbl.text = "You are not currently at war with any rival tribe."
			raid_feedback_lbl.add_theme_color_override("font_color", Look.ink(Look.MUTED))

		var call_b := Button.new()
		call_b.text = "Call Ally to Raid War Enemies"
		call_b.pressed.connect(func():
			var enemy_id: int = _find_war_enemy(target_id)
			if enemy_id > 0:
				var enemy_name: String = str(GameState.factions[enemy_id]["name"])
				_raid_feedback_fid = target_id
				_raid_feedback_text = "Called %s to raid %s." % [str(fdata["name"]), enemy_name]
				_raid_feedback_color = Look.MOSS
				if is_instance_valid(raid_feedback_lbl):
					raid_feedback_lbl.text = _raid_feedback_text
					raid_feedback_lbl.add_theme_color_override("font_color", Look.ink(_raid_feedback_color))
				if GameState.combat_command_system:
					GameState.combat_command_system.call_ally_to_war(target_id, enemy_id)
			else:
				_raid_feedback_fid = target_id
				_raid_feedback_text = "You have no active tribal wars to call %s into." % str(fdata["name"])
				_raid_feedback_color = Look.GOLD
				if is_instance_valid(raid_feedback_lbl):
					raid_feedback_lbl.text = _raid_feedback_text
					raid_feedback_lbl.add_theme_color_override("font_color", Look.ink(_raid_feedback_color))
				GameState.push_log(_raid_feedback_text, "info")
		)
		tag(call_b, "call")
		act_row.add_child(call_b)
	else:
		var ally_b := Button.new()
		ally_b.text = "Propose Alliance (Need +35)"
		ally_b.pressed.connect(func():
			if GameState.combat_command_system:
				GameState.combat_command_system.propose_alliance(target_id)
		)
		tag(ally_b, "ally")
		act_row.add_child(ally_b)

	if state_val == GameData.DiplomaticState.AT_WAR:
		var peace_b := Button.new()
		peace_b.text = "Offer Peace (25F, 15 Flint)"
		peace_b.pressed.connect(func():
			if GameState.combat_command_system:
				GameState.combat_command_system.offer_peace_tribute(target_id)
		)
		tag(peace_b, "peace")
		act_row.add_child(peace_b)
	else:
		var war_b := Button.new()
		war_b.text = "Declare War"
		war_b.disabled = GameState.has_truce(0, target_id)
		war_b.pressed.connect(func():
			if GameState.combat_command_system:
				GameState.combat_command_system.declare_war(target_id)
		)
		tag(war_b, "war")
		act_row.add_child(war_b)

	if raid_feedback_lbl != null:
		vb.add_child(raid_feedback_lbl)
