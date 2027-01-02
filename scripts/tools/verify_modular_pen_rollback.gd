extends "res://scripts/tools/verify_personal_party_review.gd"
const Pen=preload("res://scripts/core/modular_pen_review.gd")

func _run()->void:
	if not Stroke.isolated_user_data():quit(1);return
	var src:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source-save="):src=arg.trim_prefix("--source-save=")
	if not src.contains("m3pen-") or not FileAccess.file_exists(src):quit(1);return
	_state=root.get_node("GameState")
	_mount();await process_frame
	if _check(_state.load_game(src),"Independent process loaded isolated M3 save"):
		await _steps(12)
		var pens:Array=_state.get_faction_buildings(0,"ANIMAL_PEN",true)
		var pen:Node3D
		for p in pens:
			if p.pen_review_columns==2 and p.pen_review_rows==2:pen=p;break
		if _check(is_instance_valid(pen),"Explicit module metadata retained"):
			_check(pen.pen_review_gate_open,"Saved gate state retained")
			_check(Pen.applies(pen)==Pen.enabled() and is_instance_valid(pen.get_node_or_null("ModularPen"))==Pen.enabled(),"Flag alone switches modular shape without migration")
			var herd:Array=pen.get_herd()
			_check(herd.filter(func(a):return a.animal_type=="BOAR").size()==1 and herd.filter(func(a):return a.animal_type=="DEER").size()==1,"Same two native herd species, no duplicates")
			_check(Pen.capacity(pen,0)==(12 if Pen.enabled() else 6)+load("res://scripts/core/perk_system.gd").get_pen_extra_capacity(_state.factions[0]),"Restored active capacity matches flag")
			_check(_state.save_game("user://m3-rollback.json"),"Native resave keeps optional metadata")
	_unmount();await process_frame
	print("M3 PEN ROLLBACK ",_checks," checks, ",_failures," failures")
	quit(int(_failures!=0 or _checks<7))
