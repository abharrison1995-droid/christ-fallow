extends "res://docs/reviews/reedwater_visual_activation_31/verify_reedwater.gd"
## Repeat the live chase with a fresh actor and reset target on every trial.
## Log actual damage ticks for comparison across separate legacy and pilot runs.

func visual_trial(key: String, enabled: bool) -> void:
	for trial in 3:
		seed(3719 + trial)
		var a = spawn(key, station)
		hero.hp = hero.max_hp
		_place(hero, nav.ground(station + Vector3.BACK * 45))
		await _frames(16)
		_check(a._animal_pivot.get_child(0).scene_file_path == (Art.PILOT[key] if enabled else Catalog.glb_path_for(key)), key + " chase visual")
		_place(hero, nav.ground(a.global_position + Vector3.FORWARD * 12))
		a._set_aggro_target(hero)
		var hp: float = hero.hp
		var ticks: Array[int] = []
		var locomotion := 0
		var attack_frames := 0
		for tick in 190:
			await physics_frame
			if a._bite_player.current_animation in [&"Walk", &"Run"] and a.velocity.length() > 0.3:
				locomotion += 1
			if a._bite_player.current_animation == a._attack_clip:
				attack_frames += 1
			if hero.hp < hp:
				ticks.append(tick)
				hp = hero.hp
		_check(locomotion > 0 and not ticks.is_empty(), key + " real chase and damage")
		print("REEDWATER CHASE ", key, " trial=", trial, " clip=", a._attack_clip, " locomotion=", locomotion, " attack_frames=", attack_frames, " damage_ticks=", ticks, " hp=", hero.hp)
		a.queue_free()
		await _frames(5)
