extends RefCounted
## P2: story-owned native actor while protected; exactly the same actor transfers to the ordinary roster.
const FLAG := "--named-party-companions-review"
const Data = preload("res://scripts/core/game_data.gd")
const Party = preload("res://scripts/core/personal_party_review.gd")

static func enabled() -> bool:
	return Party.enabled() and FLAG in OS.get_cmdline_user_args()

static func native_member(state, id: int, key: String) -> Node3D:
	if id <= 0 or not is_instance_valid(state.units_container):
		return null
	for u in state.units_container.get_children():
		if int(u.get("unit_id")) == id and str(u.get("named_companion_key")) == key and not u.is_dead:
			return u
	return null

static func mark_locked(unit, key: String, order: int) -> void:
	unit.named_companion_key = key
	unit.set_meta("story_party_locked",true)
	unit.set_meta("party_id",key)
	unit.set_meta("personal_party_duty",true)
	unit.personal_party_order = order
	unit.personal_party_returning = false
	unit.set_physics_process(false)
	unit._unregister_from_index()
	unit.collision_layer = 0
	unit.collision_mask = 0
	if is_instance_valid(unit._hp_bg):
		unit._hp_bg.hide()
	if is_instance_valid(unit._hp_fill):
		unit._hp_fill.hide()
	if is_instance_valid(unit._state_label):
		unit._state_label.hide()

static func adopt_guide(story) -> void:
	if not enabled() or story.cavern.guide_released or not is_instance_valid(story.companion) or story.companion.has_meta("story_party_locked"):
		return
	var original: Node3D = story.companion
	var actor := CharacterBody3D.new()
	actor.set_script(load("res://scripts/entities/human_unit.gd"))
	actor.name = "KouUghNative"
	story.add_child(actor)
	if story.cavern.guide_unit_id <= 0:
		story.cavern.guide_unit_id = GameState.allocate_unit_id()
	actor.setup({"unit_id":story.cavern.guide_unit_id,"unit_name":"Kou-ugh","named_companion_key":"kou_ugh","lineage":Data.Lineage.CRAG_BORN,"gender":Data.Gender.MALE,"faction_id":0,"original_faction_id":0,"role":Data.Role.FORAGER,"pos":original.global_position,"_preserve_cave_position":true,"appearance_seed":4402,"age_years":55,"body_variant":"broad","face_preset":"ash_brow","equipped_weapon_id":"UNARMED","equipped_armor_id":"NONE","equipped_offhand_id":"NONE","base_hp_stat":100.0,"base_melee_stat":12.0,"base_ranged_stat":10.0,"morale":80.0})
	actor.rotation = original.rotation
	var original_scale := original.scale
	if is_instance_valid(actor._skinned_trial):
		actor.remove_child(actor._skinned_trial)
		actor._skinned_trial.queue_free()
	if is_instance_valid(actor._visual_root):
		actor.remove_child(actor._visual_root)
		actor._visual_root.queue_free()
		actor._visual_root = null
	original.reparent(actor,false)
	original.position = Vector3.ZERO
	original.rotation = Vector3.ZERO
	original.scale = original_scale
	actor._skinned_trial = original
	story.companion = actor
	mark_locked(actor,"kou_ugh",1)

static func accept_healer(story) -> void:
	if enabled() and is_instance_valid(story.rescue.member):
		var member = story.rescue.member
		mark_locked(member,"barrius_of_ugh",2)

# The explicit opening skip already grants Barrius through the native path.
# Transfer that exact actor into protected party duty, never spawn a second one.
static func on_explicit_skip(room) -> void:
	if not enabled() or not is_instance_valid(room.story) or room.story.beat != "joined":
		return
	var story = room.story
	adopt_guide(story)
	var healer = room.follower_unit()
	if is_instance_valid(healer) and not healer.has_meta("story_party_locked"):
		story.rescue.member = healer
		story.rescue.stage = "party"
		story.rescue.protected_profile = story.rescue.profile(healer)
		healer.reparent(story,true)
		mark_locked(healer,"barrius_of_ugh",2)
	room.founding_pending = false
	story.regroup_at_exit()

static func gate(room) -> bool:
	return enabled() and room.left_cave and not room.active and not room.founding_pending and room.boss_defeated and room.tribesman_taken and GameState.factions.get(0,{}).get("is_founded",false) and not GameState.get_faction_buildings(0,"CAMPFIRE",true).is_empty()

static func _release(unit, healer: bool) -> bool:
	if not is_instance_valid(unit) or not unit.has_meta("story_party_locked") or not is_instance_valid(GameState.units_container):
		return false
	if "--p2-diagnostic" in OS.get_cmdline_user_args():
		print("P2 release before ",unit.unit_name," id=",unit.unit_id," order=",unit.personal_party_order," duty=",unit.has_meta("personal_party_duty"))
	unit.remove_meta("story_party_locked")
	unit.set_meta("party_id","personal:%d"%unit.unit_id)
	unit.original_faction_id = 0
	unit.faction_id = 0
	unit.feral_state = ""
	unit.collision_layer = 1
	unit.collision_mask = 1
	unit.reparent(GameState.units_container,true)
	unit.velocity = Vector3.ZERO
	if healer:
		# Existing healer's aid becomes ordinary native shaman proximity/settlement behavior.
		unit.role = Data.Role.SHAMAN
	unit._register_in_index()
	unit.set_physics_process(true)
	unit._update_hp_bar()
	GameState.spatial_index.update_unit(unit)
	if "--p2-diagnostic" in OS.get_cmdline_user_args():
		print("P2 release after ",unit.unit_name," order=",unit.personal_party_order," duty=",unit.has_meta("personal_party_duty")," indexed=",unit._index_registered)
	return true

static func tick(story) -> void:
	var room=story.cavern
	if not gate(room) or story.filming or GameState.is_paused:
		return
	if not room.healer_released and story.rescue.stage == "party" and _release(story.rescue.member,true):
		room.healer_released = true
		story.rescue.trail.clear()
		GameState.push_log("Barrius is ready for regular party or settlement duties.","success")
	if (room.guide_warning_complete or room.state == "skipped") and not room.guide_released and _release(story.companion,false):
		room.guide_released = true
		story.trail.clear()
		GameState.push_log("Kou-ugh is ready for regular party or settlement duties.","success")
