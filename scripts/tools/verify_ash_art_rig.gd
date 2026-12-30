extends "res://scripts/tools/verify_catalogue30.gd"
func _run() -> void:
	var models: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/entities/demons30.json"))
	for id: String in ["AshHorn_Tribal_Demon","AshHorn_Ascendant"]:
		var row: Dictionary=models[id]
		_check(FileAccess.get_sha256(row.scene)==row.sha256,id+" exact hash")
		var a:=Trial._instantiate_original(row.original)
		var b:=Trial._instantiate_original(row.scene)
		if not _check(a!=null and b!=null,id+" scenes"):
			continue
		_check_rig(id,row,a,b,0.00003)
		a.free();b.free()
	print("ASH FORM AUDIT clips=",clips," failures=",failures," max_axis=",max_axis_error," max_origin=",max_origin_error)
	quit(0 if failures==0 else 1)
