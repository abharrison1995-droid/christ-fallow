extends "res://scripts/ui/drawers/feature_drawer.gd"
const Party = preload("res://scripts/core/personal_party_review.gd")
const Gear = preload("res://scripts/core/party_gear_review.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Portraits = preload("res://scripts/ui/villager_portraits.gd")
var _rows := {}
var _ids: Array = []

func _init() -> void:
	title="Personal Party"

func reset_campaign_state() -> void:
	_rows.clear()
	_ids.clear()

func build_content() -> void:
	_rows.clear()
	_ids.clear()
	var members:=Party.members(GameState)
	var intro:=Look.label("%d / 4 companions | Separate from the Warband and settlement jobs."%members.size(),&"QuietLabel",18)
	intro.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(intro)
	if members.is_empty():
		add_child(Look.label("No current companions. Invite an eligible resident from their inspector.",&"QuietLabel",17))
		return
	for u in members:
		var uid:int=u.unit_id
		_ids.append(uid)
		var card:=_card(self)
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",14)
		card.add_child(row)
		var portrait:=TextureRect.new()
		portrait.custom_minimum_size=Vector2(72,86)
		portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(portrait)
		Portraits.set_portrait(portrait,u)
		var box:=VBoxContainer.new()
		box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(box)
		var name:=Look.label(str(u.unit_name),&"SectionTitle",22)
		box.add_child(name)
		var info:=Look.label("",&"QuietLabel",16)
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(info)
		var health:=ProgressBar.new()
		health.show_percentage=false
		health.custom_minimum_size.y=10
		box.add_child(health)
		var details:=Look.label("",&"QuietLabel",16)
		details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(details)
		var action:=Look.button("Inspect member",func():
			for actual in Party.members(GameState):
				if actual.unit_id==uid:
					inspect_requested.emit(actual)
					return)
		tag(action,"party:%d"%uid)
		action.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		_rows[uid]={"info":info,"health":health,"details":details,"action":action,"portrait":portrait}
		_sync(u)

func _sync(u) -> void:
	var r:Dictionary=_rows.get(u.unit_id,{})
	if r.is_empty():
		return
	var phase:String="Protected story duty" if u.has_meta("story_party_locked") else ("Wounded" if u.is_wounded else ("Returning home" if u.personal_party_returning else str(u.party_tactical_order).capitalize()))
	if Party.roster_link_enabled() and not Gear.enabled() and not u.has_meta("story_party_locked") and not u.is_wounded and not u.personal_party_returning and not "--personal-party-orders-review" in OS.get_cmdline_user_args():
		phase="Following"
	if not u.is_wounded and Party.blocked_return(GameState,u):
		phase="No home available - inspect to recall"
	if not u.is_wounded and u.hp<=u.max_hp*0.3:
		phase+=" | Low HP"
	var mode:String="" if u.has_meta("story_party_locked") or not "--personal-party-orders-review" in OS.get_cmdline_user_args() else " | "+str(u.party_combat_mode).capitalize()
	r.info.text="%s | Level %d | HP %d/%d\n%s%s"%[Data.ROLE_NAMES.get(u.role,"Resident"),u.unit_level,ceili(u.hp),ceili(u.max_hp),phase,mode]
	r.health.max_value=maxf(1.0,u.max_hp)
	r.health.value=maxf(0.0,u.hp)
	var home:Node3D=Party.home(GameState,u)
	var home_label:="No assigned home" if not is_instance_valid(home) else ("Assigned sleeping hut" if home.building_type=="SLEEPING_HUT" else "Settlement hearth")
	var weapon:String=str(Data.WEAPON_DEFS.get(u.get_equipped_weapon_id(),{}).get("name","Unarmed"))
	var armor:String=str(Data.ARMOR_DEFS.get(u.get_equipped_armor_id(),{}).get("name","Unarmoured"))
	var offhand:String=str(Data.OFFHAND_DEFS.get(u.equipped_offhand_id,{}).get("name","None"))
	var items:PackedStringArray=[weapon,armor,offhand]
	for field in ["equipped_head_id","equipped_legs_id","equipped_feet_id"]:
		var item_id:String=u.get_equipment_id(field)
		if not item_id.is_empty() and item_id!="NONE":
			items.append(str(Data.EQUIPMENT_SLOTS[field].defs.get(item_id,{}).get("name",item_id)))
	var gear_status:String=Gear.status(GameState,u)
	var can_issue:bool=Gear.applies(u) and not u.has_meta("story_party_locked") and not u.is_wounded
	if Party.roster_link_enabled() and not Gear.enabled():
		gear_status="Party equipment issue unavailable"
	r.details.text="Home: %s\nGear: %s\n%s"%[home_label," | ".join(items),gear_status]
	r.action.text="Inspect member" if (not can_issue and Party.roster_link_enabled()) or u.has_meta("story_party_locked") or u.is_wounded else "Inspect / equip"

func update_live_values() -> void:
	var members:=Party.members(GameState)
	var ids:Array=members.map(func(u):return u.unit_id)
	if ids!=_ids:
		refresh()
		return
	for u in members:
		_sync(u)
