extends PanelContainer
## Small, passive world-space context card. No focus capture, no interaction
## authority and no work when a home is not the actual aim target.
const Look=preload("res://scripts/ui/fallow_theme.gd")
const Households=preload("res://scripts/ui/drawers/colony_drawer_households.gd")
const Housing=preload("res://scripts/core/housing_system.gd")
const Portraits=preload("res://scripts/ui/villager_portraits.gd")
const DWELL_MS:=180
var _home_id:=0
var _entered_at:=0
var _last_sample:=0
var _signature:=""
var _body:VBoxContainer


func _ready()->void:
	name="HouseholdPeek"
	theme=Look.create_bone_ledger()
	var style:=Look.card_style(false,12)
	style.set_corner_radius_all(6)
	style.bg_color=Color("1d1b18")
	style.border_color=Color("65543c")
	add_theme_stylebox_override("panel",style)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	custom_minimum_size=Vector2(278,0)
	hide()


func reset()->void:
	hide()
	_home_id=0
	_signature=""


func sync_target(hut:Node3D,key:String,screen:Vector2,vp:Vector2)->void:
	if not is_instance_valid(hut) or hut.get("is_destroyed")==true:
		reset()
		return
	var now:=Time.get_ticks_msec()
	if hut.get_instance_id()!=_home_id:
		reset()
		_home_id=hut.get_instance_id()
		_entered_at=now
	if now-_entered_at<DWELL_MS:
		return
	if not visible or now-_last_sample>250:
		var sig:=Households.home_signature(hut)+"|"+key
		if sig!=_signature:
			_rebuild(hut,key)
			_signature=sig
		_last_sample=now
	show()
	var desired:=get_combined_minimum_size()
	size=desired
	var at:=screen+Vector2(24,-desired.y*0.5)
	if at.x+desired.x>vp.x-14:
		at.x=screen.x-desired.x-24
	position=at.clamp(Vector2(14,92),Vector2(maxf(14,vp.x-desired.x-14),maxf(92,vp.y-desired.y-82)))


func _rebuild(hut:Node3D,key:String)->void:
	if is_instance_valid(_body):
		remove_child(_body)
		_body.queue_free()
	_body=VBoxContainer.new()
	_body.add_theme_constant_override("separation",7)
	add_child(_body)
	var members:=Households.home_members(hut)
	var usable:=Housing.rest_slots(GameState,hut,0).filter(func(p):return p.is_finite()).size()
	var top:=HBoxContainer.new()
	_body.add_child(top)
	var title:=Look.label("Home",&"SectionTitle",19)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Look.label("%d/%d beds"%[members.size(),usable],&"QuietLabel",16))
	var line:=HSeparator.new()
	_body.add_child(line)
	if members.is_empty():
		_body.add_child(Look.label("Available for a household",&"QuietLabel",14))
	for i in mini(2,members.size()):
		var u:Node=members[i]
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",9)
		_body.add_child(row)
		var pic:=TextureRect.new()
		pic.custom_minimum_size=Vector2(46,46)
		pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		Portraits.set_portrait(pic,u)
		row.add_child(pic)
		Households.refresh_individual_portrait(pic,u)
		var details:=VBoxContainer.new()
		details.add_theme_constant_override("separation",1)
		row.add_child(details)
		details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		details.add_child(Look.label(str(u.unit_name),&"",17))
		details.add_child(Look.label("Lv. %d  |  %s"%[u.unit_level,Households._profession_label(u)],&"QuietLabel",15))
	if members.size()>2:
		_body.add_child(Look.label("+%d more residents"%(members.size()-2),&"QuietLabel",15))
	var bottom:=Label.new()
	bottom.text="[%s]  View household"%key
	bottom.add_theme_font_override("font",Look.body_bold_font())
	bottom.add_theme_font_size_override("font_size",16)
	bottom.add_theme_color_override("font_color",Look.GOLD_INK)
	_body.add_child(bottom)
	for c in _body.find_children("*","Control",true,false):
		c.mouse_filter=Control.MOUSE_FILTER_IGNORE
		c.focus_mode=Control.FOCUS_NONE