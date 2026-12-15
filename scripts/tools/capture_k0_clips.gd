extends SceneTree
## K0 review clips. Same fixture as verify_held_melee.gd (seed 91723, standing warrior at 1.32 m), driven by
## scripted viewport mouse events while the movie maker records. Args: --cave, --view=tp|fp.
## Prints "CLIP <name> START <frame>" / "CLIP <name> END <frame>" (Engine.get_frames_drawn) and METRIC lines.
const Data = preload("res://scripts/core/game_data.gd")
const World = preload("res://scripts/core/world_layout.gd")
const Hollow = preload("res://scripts/systems/opening_cavern_layout.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")

var state: Node
var pc: Node
var leader: CharacterBody3D
var target: CharacterBody3D
var combat: RefCounted
var site: Vector3
var cave := "--cave" in OS.get_cmdline_user_args()
var view := "tp"
var tp_pitch := 35.0
var weapon := "STONE_SPEAR"
var failures := 0

var place_label := Label.new()
var mode_label := Label.new()
var step_label := Label.new()
var read_label := Label.new()
var frame_label := Label.new()
var mode_panel := PanelContainer.new()

var clip := ""
var segment := ""
var yaw0 := 0.0
var hp0 := 0.0
var last_hp := 0.0
var last_damage := 0.0
var last_force := 0.0
var last_speed := 0.0
var hit_count := 0
var motion_frame := -1
var hit_frame := -1
var lmb := false
var wall_note := ""
var leader_pos := Vector3.ZERO
var leader_yaw := 0.0
var target_pos := Vector3.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	if not Harness.isolated_user_data():
		push_error("Use isolated APPDATA and CHRIST_FALLOW_QA_APPDATA.")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="):
			view = arg.trim_prefix("--view=")
		if arg.begins_with("--pitch="):
			tp_pitch = float(arg.trim_prefix("--pitch="))
	seed(91723)
	state = root.get_node("GameState")
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if not state.start_new_campaign("Ada", "Training", Data.Lineage.CRAG_BORN, World.DEFAULT_ID, true, 91723, cave):
		push_error("FAIL Could not start range")
		quit(1)
		return
	if not cave:
		state.skip_awakening_guide()
	state.colony_simulation.auto_hysteresis = false
	state.set_diplomatic_state(0, 1, Data.DiplomaticState.AT_WAR)
	pc = state.player_controller
	combat = pc._chieftain_combat
	leader = state.get_faction_leader(0)
	site = state.ground_for_overhaul(state.valley_layout.camp_position(0) + Vector3(4, 0, 5))
	target = state.faction_controllers[1].spawn_colonist(site, Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
	target.set_physics_process(false)
	physics_frame.connect(_tick)
	target.equip_loadout("STONE_SPEAR", "NONE")
	if cave:
		state.opening_cavern()._enter(leader, pc)
		site = Hollow.ORIGIN + Vector3(0, 0.04, 46)
	else:
		for other in state.spatial_index.query_units_in_radius(site, 50.0):
			if other != leader and other != target:
				other.set_physics_process(false)
				if other.global_position.distance_to(site) < 10.0:
					Harness.place_unit(state, other, site + Vector3(15, 0, 0))
		for animal in state.spatial_index.query_wildlife_in_radius(site, 50.0):
			animal.set_physics_process(false)
	_build_overlay(scene)
	pc.follow_window_focus = false
	pc.k0_enabled = true
	pc.set_first_person(view == "fp")
	_default_layout()
	_reset()
	await _steps(30)
	var where := "Waking Hollow room 1" if cave else "Camp 0"
	var only_wall := "--only-wall" in OS.get_cmdline_user_args()
	for id in ([] if only_wall else ["UNARMED", "STONE_SPEAR"]):
		weapon = id
		await _comparison(where)
	if cave:
		for id in ["STONE_SPEAR", "UNARMED"]:
			weapon = id
			await _wall_clip(where, false)
		weapon = "STONE_SPEAR"
		await _wall_clip(where, true)
	else:
		weapon = "STONE_SPEAR"
		await _look_clip(where)
		await _threshold_clip(where)
	state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("K0 CAPTURE PASSED")
	else:
		push_error("K0 CAPTURE FAILED (%d)" % failures)
	quit(0 if failures == 0 else 1)


func _build_overlay(scene: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	scene.add_child(layer)
	var box := VBoxContainer.new()
	box.position = Vector2(24, 18)
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(box)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.05, 0.03, 0.78)
	style.set_content_margin_all(10)
	style.set_corner_radius_all(6)
	mode_panel.add_theme_stylebox_override("panel", style)
	mode_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_panel.add_child(inner)
	box.add_child(mode_panel)
	for pair in [[place_label, 22, Color("e8d9b8")], [mode_label, 34, Color("ffffff")], [step_label, 24, Color("ffd27a")]]:
		var l: Label = pair[0]
		l.add_theme_font_size_override("font_size", pair[1])
		l.add_theme_color_override("font_color", pair[2])
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color("120c06"))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(l)
	var rpanel := PanelContainer.new()
	var rstyle := StyleBoxFlat.new()
	rstyle.bg_color = Color(0.03, 0.04, 0.06, 0.72)
	rstyle.set_content_margin_all(8)
	rstyle.set_corner_radius_all(6)
	rpanel.add_theme_stylebox_override("panel", rstyle)
	rpanel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rpanel.position = Vector2(24, 172)
	layer.add_child(rpanel)
	read_label.add_theme_font_size_override("font_size", 22)
	read_label.add_theme_color_override("font_color", Color("e8f2ff"))
	read_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rpanel.add_child(read_label)
	frame_label.add_theme_font_size_override("font_size", 14)
	frame_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	frame_label.add_theme_constant_override("outline_size", 4)
	frame_label.add_theme_color_override("font_outline_color", Color("000000"))
	frame_label.position = Vector2(1480, 870)
	frame_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(frame_label)


func _weapon_name() -> String:
	return "Fists" if weapon == "UNARMED" else "Stone Spear"


func _set_mode(k0: bool, text: String) -> void:
	var style: StyleBoxFlat = mode_panel.get_theme_stylebox("panel")
	style.border_color = Color("4fb0ff") if k0 else Color("ff9a3c")
	style.set_border_width_all(4)
	mode_label.text = text
	mode_label.add_theme_color_override("font_color", Color("9fd6ff") if k0 else Color("ffc48a"))


func _set_step(text: String) -> void:
	segment = text
	step_label.text = text
	motion_frame = -1
	hit_frame = -1


## Per physics tick: target flash, damage bookkeeping and the readout line.
func _tick() -> void:
	if not is_instance_valid(target) or state.is_paused:
		return
	target._update_hit_flash(1.0 / Engine.physics_ticks_per_second)
	frame_label.text = "frame %d" % Engine.get_frames_drawn()
	if target.hp < last_hp - 0.001:
		last_damage = last_hp - target.hp
		last_force = combat.force
		last_speed = combat.held.speed if combat.held != null else 0.0
		hit_count += 1
		hit_frame = Engine.get_physics_frames()
		var lag := hit_frame - motion_frame if motion_frame >= 0 else -1
		print("METRIC clip=%s view=%s weapon=%s seg=\"%s\" hit=%d damage=%.2f force=%.3f tip_speed=%.2f frames_from_input=%d look_deg=%.2f stamina=%.1f" % [
			clip, view, weapon, segment, hit_count, last_damage, last_force, last_speed, lag, absf(pc.cam_yaw - yaw0), combat.stamina])
	last_hp = target.hp
	var held: bool = combat.held != null
	var parts := PackedStringArray()
	parts.append("LMB %s" % ("HELD" if lmb else "up"))
	parts.append("hits %d" % hit_count)
	if hit_count > 0:
		parts.append("last hit: dmg %.1f  force %.2f%s" % [last_damage, last_force, ("  tip %.1f m/s" % last_speed) if last_speed > 0.0 else ""])
	if held:
		parts.append("tip now %.1f m/s" % combat.held.speed)
	parts.append("camera turned %.1f°" % absf(pc.cam_yaw - yaw0))
	if combat.contact_closed and combat.impact_kind == "ROCK":
		parts.append("ROCK: stroke closed until release")
	elif pc._attack_cd > 0.0:
		parts.append("cooldown %.2f s" % pc._attack_cd)
	if not wall_note.is_empty():
		parts.append(wall_note)
	read_label.text = "   ·   ".join(parts)


func _default_layout() -> void:
	leader_pos = site
	leader_yaw = 0.0
	target_pos = site + Vector3.FORWARD * 1.32
	if not cave:
		target_pos = state.ground_for_overhaul(target_pos)


func _reset() -> void:
	pc.reset_cooldowns()
	pc._fp_viewmodel.reset_pose()
	combat.cancel()
	state._knockback_rng.seed = 91723
	pc.third_person_combat_look = true
	pc._first_person_cursor = false
	pc._look_needs_resume = false
	pc.cam_distance = 5.5
	pc.target_cam_distance = 5.5
	# Raised from the verifier's 16 degrees so the opponent shows past the Chieftain's shoulder.
	pc.cam_pitch = tp_pitch
	pc.cam_yaw = leader_yaw
	pc.fp_pitch = 0.0
	leader.equip_loadout(weapon, "NONE", {"equipped_offhand_id": "NONE"})
	leader.global_position = leader_pos
	leader.velocity = Vector3.ZERO
	leader.rotation.y = deg_to_rad(leader_yaw)
	state.spatial_index.update_unit(leader)
	Harness.steady_reaction_target(target, 2000.0)
	target.armor = 0.0
	target.global_position = target_pos
	var to_leader := leader_pos - target_pos
	target.rotation.y = atan2(-to_leader.x, -to_leader.z)
	target._knockback_vel = Vector3.ZERO
	state.spatial_index.update_unit(target)
	pc.camera_pivot.global_position = leader_pos + Vector3.UP
	pc._update_camera(0.0)
	pc._refresh_look_hud()
	yaw0 = pc.cam_yaw
	last_hp = target.hp
	hp0 = target.hp
	last_damage = 0.0
	last_force = 0.0
	last_speed = 0.0
	hit_count = 0


func _button(down: bool) -> void:
	lmb = down
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = root.get_visible_rect().get_center()
	event.pressed = down
	root.push_input(event, true)


func _move(x: float, y: float = 0.0) -> void:
	if motion_frame < 0:
		motion_frame = Engine.get_physics_frames()
	var event := InputEventMouseMotion.new()
	event.relative = Vector2(x, y)
	event.position = root.get_visible_rect().get_center()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if lmb else 0
	root.push_input(event, true)


## Spread a mouse move evenly across several physics ticks (one event per tick).
func _glide(x: float, frames: int, y: float = 0.0) -> void:
	for i in frames:
		_move(x / frames, y / frames)
		await physics_frame


func _begin(name: String, place: String) -> void:
	clip = name
	place_label.text = "%s  ·  %s  ·  %s" % [place, "First person" if pc.is_first_person else "Third person", _weapon_name()]
	print("CLIP %s START %d" % [clip, Engine.get_frames_drawn()])


func _end() -> void:
	await process_frame
	print("CLIP %s END %d" % [clip, Engine.get_frames_drawn()])


func _comparison(place: String) -> void:
	_default_layout()
	var name := "%s-%s-%s" % ["hollow" if cave else "camp", view, "fists" if weapon == "UNARMED" else "spear"]
	pc.k0_enabled = false
	_reset()
	wall_note = ""
	_set_mode(false, "CLASSIC  ·  click and release")
	_set_step("1/5  Classic click-thrust")
	await _steps(4)
	_begin(name, place)
	await _steps(30)
	_button(true)
	motion_frame = Engine.get_physics_frames()
	await _steps(6)
	_button(false)
	motion_frame = Engine.get_physics_frames()
	await _steps(66)
	_expect(hit_count == 1, name + " classic hit")
	# K0 slow push.
	pc.k0_enabled = true
	_reset()
	_set_mode(true, "K0  ·  hold left mouse and sweep left")
	_set_step("2/5  K0 slow push (3 px per tick, about 180 px/s)")
	await _steps(24)
	_button(true)
	await _steps(12)
	for i in 70:
		_move(-3)
		await physics_frame
		if hit_count > 0:
			break
	var slow_force := last_force
	_expect(hit_count == 1, name + " slow push hit")
	_set_step("2/5  K0 slow push: contact, then hold still")
	await _steps(36)
	_button(false)
	await _steps(24)
	# Sharp sweep, hold past contact, return stroke.
	_reset()
	_set_step("3/5  K0 sharp sweep (110 px in 3 ticks)")
	await _steps(18)
	_button(true)
	await _steps(4)
	await _glide(-110, 3)
	for i in 12:
		if hit_count > 0:
			break
		await physics_frame
	_expect(hit_count == 1 and last_force > slow_force, name + " sharp sweep hits harder than slow push")
	await _steps(14)
	_set_step("4/5  Holding still past contact (button still down)")
	await _steps(60)
	_expect(hit_count == 1, name + " no repeat credit while holding")
	_set_step("5/5  Return stroke: swing well clear, wait out cooldown, reverse")
	await _glide(-190, 12)
	await _steps(30)
	motion_frame = -1
	await _glide(235, 6)
	for i in 20:
		if hit_count > 1:
			break
		await physics_frame
	_expect(hit_count == 2, name + " return stroke hits again")
	await _steps(30)
	_button(false)
	_set_step("5/5  Released: arm lowers, normal look returns")
	await _steps(45)
	await _end()


func _look_clip(place: String) -> void:
	_default_layout()
	var name := "camp-%s-look" % view
	pc.k0_enabled = true
	_reset()
	wall_note = ""
	_set_mode(false, "NORMAL LOOK  ·  no button")
	_set_step("Same 110 px mouse move, button up")
	await _steps(4)
	_begin(name, place)
	await _steps(30)
	await _glide(-110, 6)
	print("METRIC clip=%s view=%s seg=\"free look\" look_deg=%.2f" % [clip, view, absf(pc.cam_yaw - yaw0)])
	await _steps(50)
	_reset()
	_set_mode(true, "K0 HOLD  ·  look damped to 18%")
	_set_step("Same 110 px mouse move, left button held")
	await _steps(30)
	_button(true)
	await _steps(4)
	await _glide(-110, 6)
	print("METRIC clip=%s view=%s seg=\"held look\" look_deg=%.2f" % [clip, view, absf(pc.cam_yaw - yaw0)])
	await _steps(50)
	_button(false)
	await _steps(30)
	await _end()


func _threshold_clip(place: String) -> void:
	_default_layout()
	var name := "camp-%s-threshold" % view
	pc.k0_enabled = true
	_reset()
	wall_note = ""
	_set_mode(true, "K0  ·  below the 0.8 m/s tip-speed floor")
	_set_step("Creeping 0.5 px per tick through the opponent: no hit")
	await _steps(4)
	_begin(name, place)
	await _steps(24)
	_button(true)
	await _steps(6)
	for i in 230:
		_move(-0.5)
		await physics_frame
	_expect(hit_count == 0, name + " creep does no damage")
	_set_step("Release, reset, then the same path at 3 px per tick")
	_button(false)
	await _steps(20)
	_reset()
	await _steps(12)
	_button(true)
	await _steps(6)
	for i in 50:
		_move(-3)
		await physics_frame
		if hit_count > 0:
			break
	_expect(hit_count == 1, name + " 3 px push hits")
	await _steps(36)
	_button(false)
	await _steps(30)
	await _end()


## Find a near-vertical rock face around room one. shell = false: a face the blade test can see (front face, as
## strike_obstacle queries with hit_back_faces = false). shell = true: the room's own Splitstone shell wall.
## Also logs how much of the room's rock is back-face only from the room centre.
func _find_wall(shell: bool) -> Dictionary:
	var space := leader.get_world_3d().direct_space_state
	var chest := site + Vector3.UP * 1.25
	var best := {}
	var best_score := -INF
	var both := 0
	var back_only := 0
	var names := {}
	for i in 72:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 72.0)
		var q := PhysicsRayQueryParameters3D.create(chest, chest + dir * 14.0, 3, [leader.get_rid(), target.get_rid()])
		var any := space.intersect_ray(q)
		q.hit_back_faces = false
		var front := space.intersect_ray(q)
		if not any.is_empty():
			names[str((any.collider as Node).name)] = true
			if front.is_empty() or (front.position as Vector3).distance_to(any.position) > 0.05:
				back_only += 1
			else:
				both += 1
		var hit := any if shell else front
		if hit.is_empty() or not hit.collider is StaticBody3D or hit.collider.has_method("take_damage"):
			continue
		if shell and not str((hit.collider as Node).name).begins_with("HollowStone"):
			continue
		var n: Vector3 = hit.normal
		if absf(n.y) > 0.3:
			continue
		n = Vector3(n.x, 0, n.z).normalized()
		if n.dot(dir) > 0.0:
			n = -n
		var dist := chest.distance_to(hit.position)
		if dist < 2.6:
			continue
		var score := -n.dot(dir) * 2.0 - dist * 0.1
		if score > best_score:
			best_score = score
			best = {"position": hit.position, "normal": n, "distance": dist, "name": str((hit.collider as Node).name)}
	print("METRIC room_rays=72 first_hit_front_face=%d first_hit_back_face_only=%d colliders=%s chosen=%s" % [both, back_only, ",".join(PackedStringArray(names.keys())), best.get("name", "none")])
	return best


func _floor(point: Vector3) -> Vector3:
	var space := leader.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.5, point + Vector3.DOWN * 4.0, 3, [leader.get_rid(), target.get_rid()])
	var hit := space.intersect_ray(q)
	return hit.position if not hit.is_empty() else point


func _wall_clip(place: String, shell: bool) -> void:
	var name := "hollow-%s-%s-%s" % [view, "shellwall" if shell else "rock", "fists" if weapon == "UNARMED" else "spear"]
	var thing := "room wall" if shell else "standing rock"
	var reach := 1.75 if weapon == "UNARMED" else 2.55
	_default_layout()
	leader_pos = site
	_reset()
	await _steps(4)
	var wall := _find_wall(shell)
	if wall.is_empty():
		_expect(false, name + " found a wall")
		return
	var n: Vector3 = wall.normal
	var d := reach * 0.74
	var wall_point: Vector3 = wall.position
	var stand := _floor(Vector3(wall_point.x, site.y, wall_point.z) + n * d)
	var into := -n
	# Classic faces the rock squarely.
	leader_pos = stand
	leader_yaw = rad_to_deg(atan2(-into.x, -into.z))
	var side := into.rotated(Vector3.UP, deg_to_rad(-80.0))
	target_pos = _floor(stand + side * 3.0)
	pc.k0_enabled = false
	_reset()
	await _steps(6)
	var space := leader.get_world_3d().direct_space_state
	var eye: float = leader.get_eye_height()
	var chest: Vector3 = leader.global_position + Vector3.UP * (eye * 0.76)
	var probe := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + into * 4.0, 3, [leader.get_rid(), target.get_rid()]))
	var probe_dist: float = chest.distance_to(probe.position) if not probe.is_empty() else -1.0
	print("METRIC clip=%s wall=%s wall_ray_distance=%.2f planned=%.2f reach=%.2f" % [name, wall["name"], probe_dist, d, reach])
	wall_note = "%s %.1f m ahead" % [thing, probe_dist]
	_set_mode(false, "CLASSIC  ·  click-thrust at the %s" % thing)
	_set_step("1/3  Classic thrust, %s %.1f m ahead (reach %.2f m)" % [thing, probe_dist, reach])
	_begin(name, place)
	await _steps(30)
	_button(true)
	await _steps(6)
	_button(false)
	var rock := false
	var facing := 999.0
	for i in 50:
		await physics_frame
		rock = rock or combat.impact_kind == "ROCK"
		if combat.blade.size() == 2 and facing > 900.0:
			var fwd: Vector3 = -combat.swing_basis.z
			facing = rad_to_deg(atan2(-fwd.x, -fwd.z))
	print("METRIC clip=%s seg=classic rock=%s facing_deg=%.1f wanted_deg=%.1f" % [name, rock, facing, leader_yaw])
	await _steps(16)
	# K0: turn 45 degrees right so the sweep starts in open air and runs into the rock on the left.
	var k0_dir := into.rotated(Vector3.UP, deg_to_rad(-45.0))
	leader_yaw = rad_to_deg(atan2(-k0_dir.x, -k0_dir.z))
	pc.k0_enabled = true
	_reset()
	_probe_fan(name, reach)
	wall_note = "%s 45° to the left" % thing
	_set_mode(true, "K0  ·  sweep left into the %s" % thing)
	_set_step("2/3  K0 sweep starts in open air and runs into the %s" % thing)
	await _steps(30)
	_button(true)
	await _steps(4)
	var closed_at := -1
	for i in 30:
		_move(-8)
		await physics_frame
		if combat.contact_closed and combat.impact_kind == "ROCK":
			closed_at = i
			break
	var stopped: bool = combat.contact_closed and combat.impact_kind == "ROCK"
	print("METRIC clip=%s seg=k0 rock_closed=%s after_ticks=%d aim_x=%.2f" % [name, stopped, closed_at,
		combat.held.aim.x if combat.held != null else 99.0])
	if not shell:
		_expect(stopped, name + " K0 stops on rock")
	await _steps(20)
	_set_step("3/3  Pushing further does nothing until release" if stopped else "3/3  No rock contact: the blade carries on into the %s" % thing)
	await _glide(-90, 20)
	await _steps(30)
	_button(false)
	_set_step("3/3  Released: arm lowers")
	await _steps(40)
	await _end()


func _probe_fan(name: String, reach: float) -> void:
	var space := leader.get_world_3d().direct_space_state
	var eye: float = leader.get_eye_height()
	var chest: Vector3 = leader.global_position + Vector3.UP * (eye * 0.76)
	var basis := Basis(Vector3.UP, deg_to_rad(leader_yaw))
	for deg in range(-30, 61, 5):
		var dir: Vector3 = basis * Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(deg))
		var q := PhysicsRayQueryParameters3D.create(chest, chest + dir * reach, 3, [leader.get_rid()])
		q.hit_back_faces = false
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			print("PROBE %s deg=%d none" % [name, deg])
		else:
			var c: Object = hit.collider
			print("PROBE %s deg=%d dist=%.2f class=%s name=%s ny=%.2f dmg=%s" % [name, deg, chest.distance_to(hit.position), c.get_class(), (c as Node).name, (hit.normal as Vector3).y, c.has_method("take_damage")])


func _expect(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error("FAIL " + label)
