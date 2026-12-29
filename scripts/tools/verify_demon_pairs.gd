extends SceneTree
## Isolated rig and animation checks. No campaign spawns or encounter registration.

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var pairs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/demons/preview_pairs.json"))
	var paths := {}
	var animations := 0
	for id in ["BAPHOMET", "BEELZEBUB", "LAND_LEVIATHAN", "LEGION", "PAZUZU", "AMMIT"]:
		var forms: Array = pairs.get(id, [])
		_check(forms.size() == 2, id)
		for form: Dictionary in forms:
			var path: String = form.scene
			_check(FileAccess.get_sha256(path) == form.sha256, path)
			paths[path] = true
			var scene := load(path) as PackedScene
			if scene == null:
				_check(false, path)
				continue
			var actor := scene.instantiate() as Node3D
			root.add_child(actor)
			var rigs := actor.find_children("*", "Skeleton3D", true, false)
			var players := actor.find_children("*", "AnimationPlayer", true, false)
			_check(rigs.size() == 1 and rigs[0].get_bone_count() == int(form.joints), path + " skeleton")
			_check(players.size() == 1, path + " player")
			if players.size() == 1:
				var player := players[0] as AnimationPlayer
				for clip: String in form.clips:
					if not player.has_animation(clip):
						_check(false, path + " missing " + clip)
						continue
					var anim := player.get_animation(clip)
					_check(anim.length > 0.0 and anim.get_track_count() > 0, path + " empty " + clip)
					player.play(clip)
					player.seek(anim.length * 0.5, true)
					await process_frame
					animations += 1
			print(id, " ", path, " ", form.clips)
			actor.free()
	_check(paths.size() == 12 and pairs.size() == 6, "Expected six unique pairs")
	if failures == 0:
		print("DEMON PAIR VERIFICATION PASSED clips=", animations)
	quit(0 if failures == 0 else 1)
