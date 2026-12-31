extends "res://docs/reviews/splitstone_visual_activation_31/verify.gd"
## Exercise the normal contact policy on the selected base, including rollback.
const Contact = preload("res://scripts/entities/wildlife_contact.gd")

func visual_trial(key: String, enabled: bool) -> void:
	var a = spawn(key, station)
	var expected_contact: bool = Contact.enabled({"regional_species": key, "animal_type": a.animal_type})
	flag = expected_contact
	_place(hero, nav.ground(station + Vector3.BACK * 50))
	cam.global_position = station + Vector3(0, 6, 50)
	cam.look_at(station)
	await _frames(15)
	var base_path: String = Art.PILOT[key] if enabled else Catalog.glb_path_for(key)
	_check(a._animal_pivot.get_child(0).scene_file_path == base_path, key + " far base")
	_check((a._contact != null) == expected_contact, key + " existing contact policy")
	_check(a._contact == null or not a._contact.active, key + " far contact released")
	_place(hero, nav.ground(station + Vector3.BACK * 8))
	cam.global_position = station + Vector3(0, 4, 8)
	cam.look_at(station)
	await _frames(20)
	if expected_contact:
		_check(a._contact != null and a._contact.active, key + " near contact active")
		if a._contact != null and a._contact.active:
			_check(a._contact.model.scene_file_path == Routes.spec(key.get_file()).scene, key + " same reviewed contact scene")
			_check(a._contact.model.is_visible_in_tree(), key + " contact visible")
			_check(not a._contact.skins.any(func(m): return m.is_visible_in_tree()), key + " base skin hidden only while active")
	else:
		_check(a._contact == null, key + " no unqualified contact")
	a.take_damage(1.0, hero, 0)
	await _frames(3)
	_check(a._hit_flash_timer > 0, key + " real hit reaction")
	if expected_contact:
		_check(a._contact != null and a._contact.active and a._contact.recovering and a._contact.player.current_animation == &"Hit", key + " contact hit pose")
	await _frames(45)
	_place(hero, nav.ground(station + Vector3.BACK * 50))
	cam.global_position = station + Vector3(0, 6, 50)
	cam.look_at(station)
	await _frames(15)
	_check(a._contact == null or not a._contact.active, key + " contact released after recovery")
	_check(a._animal_pivot.get_child(0).scene_file_path == base_path, key + " recovered base path")
	a.take_damage(a.hp + a.armor + 10000.0, hero, 0)
	await _frames(8)
	_check(a.is_dead and (a._contact == null or not a._contact.active), key + " death restores base")
	_check(a._animal_pivot.get_child(0).scene_file_path == base_path and a._death_fall_blend > 0, key + " base death fall")
	print("SPLITSTONE COEXIST ", key, " base=", base_path, " contact=", expected_contact, " death=", a.is_dead)
	a.queue_free()
	await _frames(4)
	if "--transitions-only" in OS.get_cmdline_user_args(): return
	_place(hero, nav.ground(station + Vector3.BACK * 45))
	for pose in ["idle", "walk", "stop"]:
		for part in ["Head", "Body", "Legs_FL", "Legs_FR", "Legs_HL", "Legs_HR", "Miss"]:
			await fire(key, pose, part)
	for part in ["Head", "Body", "Legs_FL", "Legs_HR", "Miss"]:
		await melee(key, part)
	await attacks(key)
