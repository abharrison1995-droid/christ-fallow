extends "res://scripts/tools/verify_earthroot_raid_camps.gd"
const Loot=preload("res://scripts/core/raid_loot_review.gd")
const Status=preload("res://scripts/core/raid_diplomatic_status_review.gd")
var record_at_load:Dictionary={}
var ground_at_load:=false
func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--raid-cold-source","")
	if not _check(Harness.isolated_user_data() and Loot.recovery_enabled() and source.is_absolute_path() and source.contains("earthrootraidcamps_r4_") and FileAccess.file_exists(source),"Actual native R4 stranded source"):quit(1);return
	state=root.get_node("GameState");housing=load("res://scripts/core/housing_system.gd")
	state.set_meta("household_review_enabled",true)
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	var expected:Dictionary=raw.earthroot_raid_loot.records.values()[0]
	if not _check(expected.phase=="held" and expected.recovery.status=="stranded" and float(expected.amount)==5.0,"Actual stranded five-Food payload, not created by test"):quit(1);return
	state.set_meta("earthroot_raid_pair",{"attacker":int(expected.home),"defender":int(expected.victim),"origin_site":expected.origin_site,"target_site":expected.target_site})
	await _cold_two_camps(source)
	if failures:quit(1);return
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	var r:Dictionary=Loot.packet(state).records[str(int(expected.id))]
	_check(not record_at_load.is_empty() and record_at_load.phase=="held" and record_at_load.recovery.status=="stranded" and int(record_at_load.recovery.drops)==int(expected.recovery.drops) and int(record_at_load.recovery.recoveries)==int(expected.recovery.recoveries) and Loot.vec(record_at_load.position).distance_to(Loot.vec(expected.position))<.001,"Native exact stranded receipt, original position and drop history at load")
	_check(ground_at_load,"Actual ground prop at saved original held position")
	var before:float=state.factions[int(r.home)].resources.food
	var report:String=Status.loot(state,r,int(r.home))
	var victim:String=Status.loot(state,r,int(r.victim))
	_check("Stranded" in report and "5 Food, not in stores" in report and "Last receipt position" in report,"Actual stranded receipt shows status, amount and last recorded position")
	_check("destination unconfirmed" in victim and not "position" in victim and Status.loot(state,r,0).is_empty(),"Victim status limited; unrelated player receives no hidden location")
	_check(is_equal_approx(before,float(state.factions[int(r.home)].resources.food)),"Status read cannot credit Food")
	print("PARTICIPANT REVIEW: ",report)
	var layer:=CanvasLayer.new();root.add_child(layer);layer.layer=50
	var panel:=PanelContainer.new();panel.position=Vector2(16,70);panel.custom_minimum_size.x=590
	var style:=StyleBoxFlat.new();style.bg_color=Color("171411");style.border_color=Color("ba984b");style.set_border_width_all(1);style.set_corner_radius_all(5);style.content_margin_left=14;style.content_margin_right=14;style.content_margin_top=12;style.content_margin_bottom=12
	panel.add_theme_stylebox_override("panel",style);layer.add_child(panel);panel.size.x=590
	var label:=Label.new();label.text="REVIEW ONLY / OWNER RECEIPT\n"+report;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.add_theme_font_size_override("font_size",16);panel.add_child(label)
	var old:Dictionary=r.duplicate(true)
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(out.path_join("stranded-owner-status.png"))==OK,"Rendered participant-only status board")
	_check(r==old,"Display leaves the persisted receipt intact")
	layer.queue_free()
	var other:float=state.daily_report._ensure_faction(int(r.home)).non_prod_in.food
	_check(not Loot.recover(state,{},r,null,null) and not Loot.deliver(state,{},r,null) and is_equal_approx(before,float(state.factions[int(r.home)].resources.food)),"Wrong/no replacement cannot recover or deliver")
	await _steps(240)
	_check(r.phase=="held" and r.recovery.status=="stranded" and float(r.amount)==5.0 and is_equal_approx(other,float(state.daily_report._ensure_faction(int(r.home)).non_prod_in.food)),"No phantom return/credit during native activity")
	_check(state.get_meta("earthroot_raid_review_events",[]).filter(func(e):return e.kind in ["loot_recovered","loot_delivered"]).is_empty(),"No automatic receipt replay")
	_check(state.save_game() and state.read_campaign_save().has("data"),"Native stranded receipt re-saved exactly")
	print("R4 STRANDED CONTINUE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
func _capture_loaded_camps()->void:
	super._capture_loaded_camps()
	var p:Dictionary=Loot.packet(state)
	if p.is_empty():return
	var r:Dictionary=p.records.values()[0];record_at_load=r.duplicate(true)
	var prop:Variant=state.get_meta(Loot.PROPS,{}).get(str(int(r.id)))
	ground_at_load=is_instance_valid(prop) and prop.global_position.distance_to(Loot.vec(r.position)+Vector3.UP*.13)<.06
