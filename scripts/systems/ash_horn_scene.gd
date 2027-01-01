extends RefCounted
## A camera pass over the live encounter. The cavern owns health, combat and victory.
const Bar = preload("res://scripts/ui/boss_health_bar.gd")
const QUESTION := "why we’re yet to take the vow?"
const WINDUP := 6.25
const END := 8.45

var rising := false
var stopped := false
var elapsed := 0.0
var boss: CharacterBody3D
var body: Node3D
var pool: MeshInstance3D
var light: OmniLight3D
var bar: Control
var pause_button: Button
var face: Vector3
var side: Vector3
var chief_yaw: float
var suspended_pose: SkeletonModifier3D
var weapon_y: float
var revealed := false


func begin(story, second: bool) -> void:
	rising = second
	boss = story.cavern._boss
	body = boss.get_node("AshHornBody")
	face = -boss.global_basis.z.normalized()
	side = face.cross(Vector3.UP)
	chief_yaw = story.chief.rotation.y
	# The Jolt pose tap would redraw the frozen combat stance over the idle
	# turn. Suspend only its rendering override while simulation is locked.
	var physical: Node3D = story.chief._physical_body
	if not rising and is_instance_valid(physical) and is_instance_valid(physical.tap) and physical.tap.active:
		suspended_pose = physical.tap
		suspended_pose.active = false
	weapon_y = boss._skinned_trial.position.y
	story.fade.color = Color.TRANSPARENT
	for item in [boss._hp_bg, boss._hp_fill, boss._selection_ring, GameState.player_controller.get_tutorial_beacon()]:
		if is_instance_valid(item) and item.visible:
			story.hidden.append(item)
			item.hide()
	if story.transition_review:
		pause_button = story.film_pause_button
	else:
		pause_button = Button.new()
		pause_button.text = "Pause"
		story.layer.add_child(pause_button)
		pause_button.position = Vector2(32,24)
		pause_button.pressed.connect(toggle_pause)
	bar = Bar.new()
	story.layer.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.anchor_left = 0.23
	bar.anchor_right = 0.77
	bar.offset_top = 50
	bar.offset_bottom = 116
	light = OmniLight3D.new()
	light.omni_range = 6
	light.light_color = Color(1, 0.54, 0.26)
	story.camera.add_child(light)
	light.position.z = -1.2
	if not rising:
		pool = story.lava_pool(story)
		pool.global_position = boss.global_position + Vector3.UP * 0.045
		story.holding = false
		story.trail.clear()
		var at: Vector3 = story.chief.global_position
		for offset in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT]:
			var point: Vector3 = at + offset * 1.5
			if story.cavern.is_valid_saved_actor_position(point):
				story.companion.global_position = story.cavern._safe_interior_position(point)
				break
	else:
		# The killing stroke can leave the chieftain directly between lens and mask.
		for actor in [story.chief, story.companion]:
			if actor.visible:
				story.hidden.append(actor)
				actor.hide()
		elapsed = story.cavern.Boss.RISE_SECONDS - story.cavern.Boss.state_of(boss).timer
	advance(story, 0.0)


func toggle_pause() -> void:
	stopped = not stopped
	pause_button.text = "Resume" if stopped else "Pause"


func _boss_shot(story, distance: float, height: float, target: float) -> void:
	var focus := boss.global_position + Vector3.UP * target
	var eye := boss.global_position + face * distance + side * 0.75 + Vector3.UP * height
	# The mask can fall against any wall. Stop the lens short of stone.
	var hit: Dictionary = story.cavern.rock_hit(focus, eye)
	if not hit.is_empty():
		eye = focus.lerp(hit.position, 0.85)
	if eye.distance_squared_to(focus) < 0.35:
		eye = focus + Vector3(0.1, 2.0, 0.2)
	story.camera.global_position = eye
	story.camera.look_at(focus)


func _reveal(story, name: String, tell: String, weight: float) -> void:
	bar.present(name, 1, boss.hp / maxf(boss.max_hp, 1.0) if not rising else 1.0, tell)
	bar.pivot_offset = bar.size * 0.5
	bar.scale = Vector2.ONE * (1.18 if story.calm else lerpf(1.0, 1.18, weight))


func advance(story, delta: float) -> bool:
	# Hit labels may be added after take_damage has already started the shot.
	if rising:
		for popup in story.get_tree().get_nodes_in_group("combat_popups"):
			if popup.visible:
				story.hidden.append(popup)
				popup.hide()
	if stopped:
		return false
	elapsed += delta
	var rules = story.cavern.Boss
	if rising:
		var p := clampf(elapsed / rules.RISE_SECONDS, 0.0, 1.0)
		# Store the remaining time on the original boss for v5 save/restore.
		rules.state_of(boss).timer = maxf(0.001, rules.RISE_SECONDS - elapsed)
		body.rise(p, delta)
		light.light_energy = 3.0
		_boss_shot(story, 4.8 if story.calm else lerpf(3.1, 5.8, smoothstep(0.2, 0.78, p)), 1.45, 1.48)
		if p >= 0.72:
			_reveal(story, rules.ASCENDANT, "", smoothstep(0.72, 0.98, p))
		return p >= 1.0
	var t := elapsed
	var rise := smoothstep(0.5, 2.35, t)
	var heat := smoothstep(0.0, 0.85, t) * (1.0 - smoothstep(2.3, 3.4, t))
	pool.scale = Vector3.ONE * maxf(0.001, 1.9 * heat)
	pool.visible = heat > 0.0
	light.light_energy = 2.3 + heat * 5.0
	body.position.y = (rise - 1.0) * 2.7
	boss._skinned_trial.position.y = weapon_y + body.position.y
	if t < 4.1:
		body._play("Roar" if t < 2.5 else "Idle_Breathe", delta)
		_boss_shot(story, 4.5 if story.calm else lerpf(5.2, 3.05, rise), 1.65, lerpf(0.18, 1.32, rise))
		story.caption.text = QUESTION if t >= 2.25 else ""
	elif t < WINDUP:
		story.caption.text = ""
		var a: Vector3 = story.chief.global_position
		var b: Vector3 = story.companion.global_position
		var axis := (b - a).normalized()
		var turn := smoothstep(4.1, 4.85, t)
		# Turn only the visible rig. The live physics body retains its combat facing.
		var yaw := lerp_angle(chief_yaw, atan2(-axis.x, -axis.z), turn)
		story.chief._skinned_trial.transform = story.original_pose.rotated(Vector3.UP, yaw - chief_yaw)
		story.companion.rotation.y = lerp_angle(atan2(face.x, face.z), atan2(axis.x, axis.z), turn)
		var pan := smoothstep(4.75, 5.75, t)
		if story.calm:
			pan = roundf(pan)
		var focus := a.lerp(b, pan) + Vector3.UP * 1.5
		story.camera.global_position = focus + Vector3.RIGHT * 1.95 + Vector3.UP * 0.06 + Vector3.BACK * 0.22
		story.camera.look_at(focus)
		story.companion.update_action("ELDER_IDLE", 0.0, delta, false)
		story.chief._skinned_trial.update_action("IDLE", 0.0, delta, false)
	else:
		if not revealed:
			revealed = true
			rules.engage(story.cavern, boss)
			GameState._sync_campaign_music()
		var zoom := smoothstep(WINDUP, END - 0.3, t)
		story.caption.text = "fool" if t < 7.65 else ""
		body._play("Roar", delta)
		_boss_shot(story, 3.5 if story.calm else lerpf(4.5, 3.2, zoom), 1.35, 1.45)
		_reveal(story, rules.DISPLAY_NAME, "Shockwave", zoom)
	return t >= END


func release(story) -> void:
	if is_instance_valid(suspended_pose):
		suspended_pose.active = true
	if is_instance_valid(pool):
		if pool.is_inside_tree():
			story.remove_child(pool)
			pool.queue_free()
	if is_instance_valid(body) and not rising:
		body.position.y = 0
		boss._skinned_trial.position.y = weapon_y
