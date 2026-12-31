extends RefCounted
## Qualified contact poses with isolated review gates and an explicit legacy rollback.
## The actor still owns travel, attack timing and damage.
const Selection = preload("res://scripts/entities/wildlife_contact_selection.gd")
const HitZones = preload("res://scripts/entities/wildlife_hit_zones.gd")
const Builder = preload("res://scripts/core/world_mesh_builder.gd")
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const TYPES := {"earthroot_highlands/corsac_fox": "WOLF", "earthroot_highlands/steppe_bison": "BOAR"}
const PILOT2_TYPES := {"earthroot_highlands/european_mouflon": "DEER", "earthroot_highlands/wild_yak": "BOAR"}
const ROLLOUT_BATCHES := {
	"--wildlife-rollout-b18-hold-wild-turkey": {"sunbough_forest/wild_turkey": "DEER"},
	"--wildlife-rollout-b18": {},
	"--wildlife-rollout-b17-hold-bearded-vulture": {"splitstone_canyon/bearded_vulture": "DEER"},
	"--wildlife-rollout-b17-hold-canyon-wren": {"splitstone_canyon/canyon_wren": "DEER"},
	"--wildlife-rollout-b17-hold-microraptor": {"sunbough_forest/microraptor": "DEER"},
	"--wildlife-rollout-b17-hold-tawny-owl": {"sunbough_forest/tawny_owl": "DEER"},
	"--wildlife-rollout-b17": {},
	"--wildlife-rollout-b16-hold-alpine-chough": {"crown_peaks/alpine_chough": "DEER"},
	"--wildlife-rollout-b16-hold-golden-eagle": {"crown_peaks/golden_eagle": "DEER"},
	"--wildlife-rollout-b16-hold-common-kestrel": {"earthroot_highlands/common_kestrel": "DEER"},
	"--wildlife-rollout-b16-hold-great-bustard": {"earthroot_highlands/great_bustard": "DEER"},
	"--wildlife-rollout-b16": {},
	"--wildlife-rollout-b15-hold-heterodontosaurus": {"sunbough_forest/heterodontosaurus": "DEER"},
	"--wildlife-rollout-b15-hold-sinosauropteryx": {"sunbough_forest/sinosauropteryx": "DEER"},
	"--wildlife-rollout-b15": {},
	"--wildlife-rollout-b14-hold-coelophysis": {"splitstone_canyon/coelophysis": "DEER"},
	"--wildlife-rollout-b14": {"splitstone_canyon/dilophosaurus": "SABERTOOTH", "splitstone_canyon/therizinosaurus": "SLATEBACK_BOAR", "sunbough_forest/allosaurus": "SABERTOOTH"},
	"--wildlife-rollout-b13": {"crown_peaks/cryolophosaurus": "SABERTOOTH", "earthroot_highlands/albertosaurus": "SABERTOOTH", "earthroot_highlands/pachycephalosaurus": "SLATEBACK_BOAR", "splitstone_canyon/acrocanthosaurus": "SABERTOOTH"},
	"--wildlife-rollout-b12-hold-mesopithecus": {"sunbough_forest/mesopithecus": "DEER"},
	"--wildlife-rollout-b12": {"sunbough_forest/pine_marten": "DEER", "sunbough_forest/red_squirrel": "DEER"},
	"--wildlife-rollout-b11-hold-ringtail": {"splitstone_canyon/ringtail": "DEER"},
	"--wildlife-rollout-b11": {"splitstone_canyon/megalania": "REEDJAW", "splitstone_canyon/rock_hyrax": "DEER", "sunbough_forest/european_badger": "BOAR"},
	"--wildlife-rollout-b10-hold-chuckwalla": {"splitstone_canyon/chuckwalla": "DEER"},
	"--wildlife-rollout-b10": {"crown_peaks/himalayan_marmot": "DEER", "earthroot_highlands/european_ground_squirrel": "DEER", "splitstone_canyon/leptictidium": "DEER"},
	"--wildlife-rollout-b09-hold-chalicotherium": {"sunbough_forest/chalicotherium": "BOAR"},
	"--wildlife-rollout-b09": {"sunbough_forest/gigantopithecus": "CAVE_BEAR", "sunbough_forest/stegosaurus_mossplate": "SLATEBACK_BOAR", "crown_peaks/giant_pika": "DEER"},
	"--wildlife-rollout-b08": {"splitstone_canyon/amargasaurus": "MAMMOTH", "splitstone_canyon/kentrosaurus": "SLATEBACK_BOAR", "sunbough_forest/american_mastodon": "MAMMOTH", "sunbough_forest/brachiosaurus_fernback": "MAMMOTH"},
	"--wildlife-rollout-b07": {"earthroot_highlands/diplodocus": "MAMMOTH", "earthroot_highlands/iguanodon": "BOAR", "earthroot_highlands/paraceratherium": "MAMMOTH", "earthroot_highlands/styracosaurus": "SLATEBACK_BOAR"},
	"--wildlife-rollout-b06": {"earthroot_highlands/toxodon": "SLATEBACK_BOAR", "sunbough_forest/sivatherium": "BOAR", "crown_peaks/edmontosaurus": "BOAR", "earthroot_highlands/ankylosaurus": "SLATEBACK_BOAR"},
	"--wildlife-rollout-b05": {"splitstone_canyon/daeodon": "SLATEBACK_BOAR", "sunbough_forest/brown_bear": "CAVE_BEAR", "crown_peaks/bootherium": "SLATEBACK_BOAR", "earthroot_highlands/titanohyrax": "SLATEBACK_BOAR"},
	"--wildlife-rollout-b04": {"earthroot_highlands/homotherium": "SABERTOOTH", "splitstone_canyon/cougar": "SABERTOOTH", "sunbough_forest/eurasian_lynx": "SABERTOOTH", "splitstone_canyon/arctodus": "CAVE_BEAR"},
	"--wildlife-rollout-b03": {"splitstone_canyon/cave_hyena": "WOLF", "splitstone_canyon/golden_jackal": "WOLF", "sunbough_forest/amphicyon": "WOLF", "crown_peaks/cave_lion": "SABERTOOTH"},
	"--wildlife-rollout-b02": {"crown_peaks/broad_fronted_moose": "DEER", "earthroot_highlands/plains_zebra": "DEER", "sunbough_forest/roe_deer": "DEER"},
	"--wildlife-rollout-b02-hold-macrauchenia": {"splitstone_canyon/macrauchenia": "DEER"},
	"--wildlife-rollout-b01-hold-saiga": {"earthroot_highlands/saiga": "DEER"},
	"--wildlife-rollout-b01": {"earthroot_highlands/irish_elk": "DEER", "splitstone_canyon/desert_bighorn_sheep": "DEER", "crown_peaks/harrington_goat": "DEER"}
}
# Only exact main-PC qualified routes. Held and later submitted species stay legacy.
const DEFAULT_TYPES := {
	"earthroot_highlands/corsac_fox": "WOLF",
	"earthroot_highlands/steppe_bison": "BOAR",
	"earthroot_highlands/european_mouflon": "DEER",
	"earthroot_highlands/wild_yak": "BOAR",
	"splitstone_canyon/desert_bighorn_sheep": "DEER",
	"crown_peaks/harrington_goat": "DEER",
	"crown_peaks/broad_fronted_moose": "DEER",
	"earthroot_highlands/plains_zebra": "DEER",
	"splitstone_canyon/cave_hyena": "WOLF",
	"splitstone_canyon/golden_jackal": "WOLF",
	"sunbough_forest/amphicyon": "WOLF",
	"crown_peaks/cave_lion": "SABERTOOTH",
	"earthroot_highlands/homotherium": "SABERTOOTH",
	"splitstone_canyon/cougar": "SABERTOOTH",
	"sunbough_forest/eurasian_lynx": "SABERTOOTH",
	"splitstone_canyon/arctodus": "CAVE_BEAR",
	"splitstone_canyon/daeodon": "SLATEBACK_BOAR",
	"sunbough_forest/brown_bear": "CAVE_BEAR",
	"crown_peaks/bootherium": "SLATEBACK_BOAR",
	"earthroot_highlands/titanohyrax": "SLATEBACK_BOAR",
	"earthroot_highlands/toxodon": "SLATEBACK_BOAR",
	"sunbough_forest/sivatherium": "BOAR",
	"crown_peaks/edmontosaurus": "BOAR",
	"earthroot_highlands/ankylosaurus": "SLATEBACK_BOAR",
	"earthroot_highlands/diplodocus": "MAMMOTH",
	"earthroot_highlands/iguanodon": "BOAR",
	"earthroot_highlands/paraceratherium": "MAMMOTH",
	"earthroot_highlands/styracosaurus": "SLATEBACK_BOAR",
	"splitstone_canyon/amargasaurus": "MAMMOTH",
	"splitstone_canyon/kentrosaurus": "SLATEBACK_BOAR",
	"sunbough_forest/american_mastodon": "MAMMOTH",
	"sunbough_forest/brachiosaurus_fernback": "MAMMOTH",
	"sunbough_forest/gigantopithecus": "CAVE_BEAR",
	"sunbough_forest/stegosaurus_mossplate": "SLATEBACK_BOAR",
	"crown_peaks/giant_pika": "DEER",
	"splitstone_canyon/leptictidium": "DEER",
	"splitstone_canyon/rock_hyrax": "DEER",
	"sunbough_forest/european_badger": "BOAR",
	"splitstone_canyon/megalania": "REEDJAW",
	"sunbough_forest/red_squirrel": "DEER",
	"earthroot_highlands/albertosaurus": "SABERTOOTH",
	"earthroot_highlands/pachycephalosaurus": "SLATEBACK_BOAR",
	"splitstone_canyon/acrocanthosaurus": "SABERTOOTH",
	"splitstone_canyon/dilophosaurus": "SABERTOOTH",
	"splitstone_canyon/therizinosaurus": "SLATEBACK_BOAR",
	"sunbough_forest/allosaurus": "SABERTOOTH",
}
const LEGACY_FLAG := "--legacy-wildlife-contact"
const RANGE_SQ := 32.0 * 32.0
static var profiles: Dictionary
static var frame := -1
static var used := 0
var zones := HitZones.new()
var _legacy_markers: Dictionary[MeshInstance3D, MeshInstance3D] = {}
var profile: Dictionary
var model: Node3D
var rig: Skeleton3D
var player: AnimationPlayer
var skins: Array[MeshInstance3D] = []
var body := -1
var legs: Array[Dictionary] = []
var floor_gap := INF
var facing := Vector3.ZERO
var phase := 0.0
var offset := 0.0
var lateral_offset := 0.0
var previous := Vector3.INF
var active := false
var invalid := false
var queries := 0
var recovering := false
var hit_remaining := 0.0


static func enabled(actor) -> bool:
	return Selection.enabled(actor.regional_species, actor.animal_type, OS.get_cmdline_user_args(),
		DEFAULT_TYPES, TYPES, PILOT2_TYPES, ROLLOUT_BATCHES, LEGACY_FLAG)


func _vector(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _bind(actor) -> bool:
	if profiles.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/entities/wildlife_contact_profiles.json"))
		if not data is Dictionary:
			return false
		profiles = data
	profile = profiles.get(actor.regional_species, {})
	var path := "res://assets/models/regional_review/%s.glb" % actor.regional_species
	if profile.is_empty() or not ResourceLoader.exists(path):
		return false
	model = Builder._instantiate_model(path)
	if model == null:
		return false
	model.hide()
	actor._visual_root.add_child(model)
	# Keep legacy BoneAttachment3D children (including lodged projectiles) visible.
	for mesh: MeshInstance3D in actor._animal_pivot.find_children("*", "MeshInstance3D", true, false):
		if mesh.visible and mesh.skin != null:
			skins.append(mesh)
	if skins.is_empty():
		return false
	Builder._apply_psx_glb_materials(model)
	rig = model.find_child("Skeleton3D", true, false) as Skeleton3D
	player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not rig or not player:
		return false
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Never mutate an imported clip shared by another instance.
	var loops := AnimationLibrary.new()
	# A procedural-only source does not contain its named attack clip.
	# Keep its original attack fallback; do not invent a new attack or
	# prevent the qualified locomotion and incoming-contact rig from binding.
	var clips: Array = ["Idle", profile.walk_clip, profile.run_clip, "Hit"]
	if actor._bite_player.has_animation(actor._attack_clip):
		clips.append(actor._attack_clip)
	for clip in clips:
		if loops.has_animation(clip):
			continue
		if not player.has_animation(clip):
			return false
		var anim := player.get_animation(clip)
		if clip in ["Idle", profile.walk_clip, profile.run_clip] and anim.loop_mode == Animation.LOOP_NONE:
			anim = anim.duplicate() as Animation
			anim.loop_mode = Animation.LOOP_LINEAR
		loops.add_animation(clip, anim)
	player.remove_animation_library(&"")
	player.add_animation_library(&"", loops)
	body = rig.find_bone("Body")
	if body < 0:
		return false
	for spec: Dictionary in profile.legs:
		var u := rig.find_bone(spec.upper)
		var l := rig.find_bone(spec.lower)
		var f := rig.find_bone(spec.foot)
		var endpoint: bool = bool(spec.get("endpoint_sole", false))
		if mini(u, mini(l, f)) < 0 or rig.get_bone_parent(l) != u or (f != l if endpoint else rig.get_bone_parent(f) != l):
			return false
		var hip := rig.get_bone_global_rest(u).origin
		var knee := rig.get_bone_global_rest(l).origin - hip
		# Birds have no separate foot pivot. A verified lower-bone skin-local sole is the endpoint.
		var endpoint_rest := rig.get_bone_global_rest(f) * _vector(spec.sole_local) if endpoint else rig.get_bone_global_rest(f).origin
		var axis := (endpoint_rest - hip).normalized()
		legs.append({"u":u, "l":l, "f":f, "endpoint_sole":endpoint, "bend":knee.slide(axis), "sole":_vector(spec.sole_local),
			"foot":rig.get_bone_global_rest(f).basis, "rest":_vector(spec.rest_sole) * Vector3(1,0,1),
			"a":spec.lengths[0], "b":spec.lengths[1], "length":spec.lengths[0]+spec.lengths[1],
			"target":Vector3.ZERO, "stance":true, "time":0.0, "reach":0.0})
	var expected_legs := 2 if profile.get("rig_family","quad") in ["biped","bird"] else 4
	if legs.size() != expected_legs or not _bind_zones(actor._hit_zones):
		return false
	if actor.regional_species == "earthroot_highlands/corsac_fox" and profile.sha256 == "df3a137f8497a553ff7e7caa6b876d503fdc290581db16fcc1d48f5b2d316beb":
		# The preserved original hind markers are centred behind the new
		# articulated thigh in idle. Re-centre only these two runtime proxies
		# using medians of the actual >55% weighted Hind vertices. Preserve
		# marker orientation, dimensions, semantic zone and original GLB.
		for marker in zones._markers:
			if marker.name == "HitZone_Legs_HL":
				marker.position = Vector3(0.0178, 0.0925, -0.0109)
			elif marker.name == "HitZone_Legs_HR":
				marker.position = Vector3(-0.0256, 0.0701, 0.0245)
	# Pilot 2 uses measured bone-local centres on the approved imported rig.
	# No edits to GLB marker geometry, semantic zones or the reaction rig.
	if actor.regional_species in PILOT2_TYPES or profile.has("marker_centres"):
		var centres: Dictionary = profile.get("marker_centres", {})
		for marker in zones._markers:
			if centres.has(str(marker.name)):
				marker.position = _vector(centres[str(marker.name)])
	return true


func _bind_zones(legacy: HitZones) -> bool:
	# Each GLB supplies its own oriented bounds and local offset. Pair by
	# attachment name and bone, never by import order or skeleton index.
	zones.bind(model)
	if zones._markers.size() != 6 or legacy._markers.size() != 6:
		return false
	for marker in zones._markers:
		var mount := marker.get_parent() as BoneAttachment3D
		if mount == null or mount.get_parent() != rig:
			return false
		for other in legacy._markers:
			if other.name != marker.name:
				continue
			var source := other.get_parent() as BoneAttachment3D
			if source == null or source.get_parent() != legacy._skeleton or source.bone_name != mount.bone_name:
				return false
			_legacy_markers[marker] = other
			break
	return _legacy_markers.size() == 6


func first_contact(from: Vector3, to: Vector3) -> Dictionary:
	var hit := zones.first_contact(from, to)
	if not hit.is_empty():
		# The shot calls take_damage (which restores the original rig) before
		# embedding. Preserve both the world hit and its bone-local frame.
		var marker: MeshInstance3D = hit.marker
		hit["impact_frame"] = marker.get_parent().global_transform.affine_inverse()
	return hit


func reaction_hit(hit: Dictionary) -> Dictionary:
	if not hit.has("impact_frame"):
		return hit
	var marker: MeshInstance3D = _legacy_markers[hit.marker]
	var remap: Transform3D = marker.get_parent().global_transform * hit.impact_frame
	return hit.merged({"marker":marker, "point":remap * Vector3(hit.point), "rotation":remap.basis}, true)


func _transfer_arrows(to_pilot: bool) -> void:
	# Preserve the impact in the paired bone frame, even if the visible
	# proxy was re-centred. The old collision proxy is not an impact anchor.
	for marker in _legacy_markers:
		var pilot := marker.get_parent()
		var legacy := _legacy_markers[marker].get_parent()
		var source := legacy if to_pilot else pilot
		for child in source.get_children():
			if child.is_in_group("stuck_projectile"):
				child.reparent(pilot if to_pilot else legacy, false)


# A hit does not invalidate the visible rig. Suspend foot anchors while the
# existing actor owns knockback, recovery, attack clocks and all damage.
func begin_hit() -> void:
	if not active:
		reset()
		return
	recovering = true
	hit_remaining = player.get_animation("Hit").length
	previous = Vector3.INF
	floor_gap = INF
	phase = 0.0
	offset = 0.0


func _reaction_pose(actor, dt: float) -> void:
	hit_remaining = maxf(0.0, hit_remaining - dt)
	var source: AnimationPlayer = actor._bite_player
	var attacking: bool = source != null and source.current_animation == actor._attack_clip and source.is_playing()
	var clip: StringName = &"Hit"
	if attacking:
		clip = actor._attack_clip
	elif hit_remaining <= 0.0:
		var speed: float = Vector2(actor.velocity.x, actor.velocity.z).length()
		clip = &"Idle" if speed <= 0.3 else (profile.run_clip if speed >= profile.roam * profile.run_switch else profile.walk_clip)
	if player.current_animation != clip or (clip == &"Hit" and hit_remaining >= player.get_animation("Hit").length - dt - 0.0001):
		player.play(clip, 0.08)
	player.speed_scale = 1.0
	if attacking:
		# The source clock is authoritative, including contact and recovery.
		var source_length := source.current_animation_length
		if source_length > 0.0:
			player.seek(clampf(source.current_animation_position / source_length, 0.0, 1.0) * player.get_animation(clip).length, true)
	else:
		player.advance(dt)
	# Preserve the root offset at first impact and ease to neutral while
	# suspended; no root-motion writes to the physics actor.
	model.position.y = move_toward(model.position.y, 0.0, dt * 1.8)
	model.basis = model.basis.slerp(Basis.IDENTITY, minf(1.0, dt * 9.0))


func reset() -> void:
	if active:
		_transfer_arrows(false)
		for skin in skins:
			skin.show()
		model.hide()
		player.stop()
		active = false
	previous = Vector3.INF
	floor_gap = INF
	phase = 0.0
	offset = 0.0
	recovering = false
	hit_remaining = 0.0
	lateral_offset = 0.0


func _curve(speed: float, points: Array) -> float:
	var lo := 0.0
	var index := 0
	for hi: float in [profile.slow, profile.roam, profile.chase]:
		if speed <= hi:
			return lerpf(points[index], points[index+1], (speed-lo)/(hi-lo))
		lo = hi
		index += 1
	return points[3]


func update(actor, nav, dt: float) -> void:
	queries = 0
	var tick := Engine.get_physics_frames()
	if frame != tick:
		frame = tick
		used = 0
	if invalid or nav == null or dt <= 0.0 or dt > 0.05 or actor.is_dead or actor.rider_unit_id > 0 \
			or actor._bite_player == null \
			or actor.is_rare_alpha or actor.regional_apex or actor.is_arena_opponent or actor.flight != null:
		reset()
		return
	var busy_pose: bool = actor._bite_remaining > 0 or actor._hit_flash_timer > 0 or actor._knockback_vel.length_squared() > 0.04 \
		or actor._bite_player.current_animation not in [&"Walk", &"Run", &"Idle"]
	if recovering and (busy_pose or hit_remaining > 0.0 or used >= 12):
		_reaction_pose(actor, dt)
		return
	if busy_pose or used >= 12:
		reset()
		return
	used += 1
	var at: Vector3 = actor.global_position
	queries = 1
	# The controller adds vertical velocity to follow a walkable grade. Verify
	# the vertical component against the actual heightfield tangent.
	var surface: Vector3 = nav.ground(at)
	var span := 0.32 if actor.animal_type == "WOLF" else 0.72
	var right: Vector3 = nav.ground(at + Vector3.RIGHT*span)-nav.ground(at - Vector3.RIGHT*span)
	var back: Vector3 = nav.ground(at + Vector3.BACK*span)-nav.ground(at - Vector3.BACK*span)
	queries += 4
	var normal := back.cross(right).normalized()
	var gap := at.y-surface.y
	# The capsule on a slope rests above the heightfield centre. Reuse
	# only a witnessed floor offset, with continuous tangential travel.
	if previous.is_finite() and at.distance_to(previous) > maxf(0.45, dt * actor.move_speed * 1.8):
		reset()
	if actor.is_on_floor():
		floor_gap = gap
	if absf(gap) > 0.09 or normal.y < 0.8 or (not actor.is_on_floor() and (absf(gap-floor_gap) > 0.003 or absf(normal.dot(actor.velocity)) > 0.25)):
		if recovering:
			_reaction_pose(actor, dt)
		else:
			reset()
		return
	if model == null and not _bind(actor):
		if model != null:
			model.get_parent().remove_child(model)
			model.queue_free()
		invalid = true
		return
	var local_normal: Vector3 = actor.global_basis.inverse()*normal
	model.basis = Basis(Quaternion(Vector3.UP,local_normal))
	model.position.y = surface.y-at.y
	# A controller can reverse in one tick. Turn the skin around the root
	# while each foot releases its existing anchor through the normal gait.
	var heading: Vector3 = actor.global_basis.z
	if active and not recovering:
		var yaw := heading.signed_angle_to(facing, Vector3.UP)
		var residual := move_toward(yaw, 0.0, dt * 14.0)
		model.basis *= Basis(Vector3.UP, residual)
		facing = heading.rotated(Vector3.UP, residual)
	else:
		facing = heading
	var realign := not previous.is_finite()
	var velocity: Vector3 = actor.velocity if not previous.is_finite() else (at-previous)/dt
	previous = at
	velocity.y = 0.0
	var speed := velocity.length()
	var cadence := _curve(speed, profile.cadence)
	var duty := _curve(speed, profile.duty)
	phase = fposmod(phase + cadence * dt, 1.0)
	var clip: String = profile.run_clip if speed >= profile.roam * profile.run_switch else profile.walk_clip
	if speed <= 0.3:
		clip = "Idle"
	if player.current_animation != clip:
		player.play(clip, 0.12 if active else 0.0)
	player.speed_scale = 1.0 if clip == "Idle" else clampf(cadence*player.get_animation(clip).length, 0.65, 1.85)
	player.advance(dt)
	_targets(nav, velocity, speed, dt, cadence, duty, realign)
	# A single tilted body cannot follow a ledge. Relinquish the pose rather
	# than stretching a planted limb across a discontinuity.
	for leg in legs:
		if (leg.stance and absf(normal.dot(leg.target - surface)) > profile.body_height_ref * 0.085) \
				or (nav.contact_flags(leg.target) & (Terrain.CLIFF | Terrain.DEEP_WATER | Terrain.LAVA | Terrain.OUTSIDE)) != 0:
			if recovering:
				previous = Vector3.INF
				_reaction_pose(actor, dt)
			else:
				reset()
			return
	_pose(speed, dt)
	recovering = false
	if not active:
		_transfer_arrows(true)
		for skin in skins:
			skin.hide()
	model.show()
	active = true


func _targets(nav, velocity: Vector3, speed: float, dt: float, cadence: float, duty: float, realign: bool) -> void:
	var moving := speed > 0.12
	var gallop := smoothstep(profile.roam, profile.chase, speed)
	var busy := legs.any(func(x): return not x.stance)
	# Pilot 2: abrupt grounded turns must retain at least one support hoof.
	var minimum_support: int = int(profile.get("low_speed_support", 0)) if speed <= profile.roam * 1.15 else 0
	var support := 0
	if minimum_support > 0:
		for planted in legs:
			if planted.stance:
				support += 1
	# If a fast yaw reversal leaves one far-reaching support hoof,
	# finish the most advanced swing early instead of stretching the
	# old anchor or allowing all four hooves to leave the floor.
	var touchdown := -1
	if minimum_support > 0 and active and not realign and moving and support == 1:
		var urgency := 0.0
		var progress := -1.0
		for j in legs.size():
			var l := legs[j]
			if l.stance:
				urgency = ((model.to_global(l.rest)-Vector3(l.target))*Vector3(1,0,1)).length()/l.length
			else:
				var fraction: float = l.time/l.duration
				if fraction > progress:
					progress = fraction
					touchdown = j
		if touchdown >= 0 and (urgency > 0.4 and progress > 0.5 or urgency > 0.58):
			var landing := legs[touchdown]
			var rest := model.to_global(landing.rest)
			var local_step := (Vector3(landing.target)-rest)*Vector3(1,0,1)
			landing.target = nav.ground(rest+local_step.limit_length(landing.length*0.38))
			queries += 1
			landing.stance = true
			landing.time = 0.0
			support += 1
		else:
			touchdown = -1
	for j in legs.size():
		var leg := legs[j]
		var rest := model.to_global(leg.rest)
		var length: float = leg.length
		if not active or realign:
			leg.target = nav.ground(rest)
			queries += 1
			leg.stance = true
			leg.time = 0.0
			continue
		leg.time += dt
		# Two hind feet alternate half a stride apart; keep the quadruped gait intact.
		var shift := j*0.5 if legs.size()==2 else (j*0.25 if profile.body_height_ref > 1.0 else lerpf(j*0.25, [0.5,0.0,0.62,0.12][j], gallop))
		var gap := ((rest - Vector3(leg.target))*Vector3(1,0,1)).length()
		var step := fposmod(phase+shift,1.0)
		var release: bool = moving and (step >= duty or gap > length*0.52)
		if j != touchdown and leg.stance and (minimum_support == 0 or support > minimum_support) and (release or (not moving and not busy and gap > length*0.045)):
			support -= 1
			leg.stance = false
			leg.time = 0.0
			leg.start = model.to_local(leg.target)
			leg.start = leg.rest+(leg.start-leg.rest).limit_length(length*0.45)
			leg.duration = clampf((1.0-step)/cadence,dt,0.48) if moving else clampf(0.22+length*0.13,0.25,0.5)
			leg.lift = length*(0.22+0.1*minf(1.0,speed/profile.chase)) if moving else length*0.12
			busy = true
		if not leg.stance:
			var t := minf(1.0,leg.time/leg.duration)
			var end := rest + (velocity*duty/(2*cadence)).limit_length(length*0.43)
			var foot := model.to_global(leg.start).lerp(end,smoothstep(0,1,t))
			leg.target = nav.ground(foot)+Vector3.UP*leg.lift*pow(sin(PI*t),2)
			queries += 1
			if t >= 1.0:
				support += 1
				leg.stance = true
				leg.time = 0.0


func _pose(speed: float, dt: float) -> void:
	var h: float = profile.body_height_ref
	var drop := -h*_curve(speed,[0.0,0.05,0.075,0.093])+h*0.012*sin(phase*TAU*2)*minf(1.0,speed/profile.slow)
	offset = move_toward(offset,drop,dt*h*1.25)
	var parent := rig.get_bone_parent(body)
	var basis := rig.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	var rest := rig.get_bone_rest(body).origin
	var up := basis.inverse()*rig.global_basis.inverse()*Vector3.UP
	# Modest ab/adduction towards the actual stance foot for a biped.
	var balance := Vector3.ZERO
	if legs.size()==2:
		var planted := legs.filter(func(leg):return leg.stance)
		var lateral_goal:float=float(planted[0].rest.x)*0.16 if planted.size()==1 else 0.0
		lateral_offset=move_toward(lateral_offset,lateral_goal,dt*h*1.25)
		balance=basis.inverse()*Vector3.RIGHT*lateral_offset
	rig.set_bone_pose_position(body,rest+up*offset+balance)
	var extra := 0.0
	for leg in legs:
		if leg.stance:
			var hip := rig.to_global(rig.get_bone_global_pose(leg.u).origin)
			var foot_offset:Vector3 = Vector3.ZERO if leg.endpoint_sole else rig.global_basis*leg.foot*leg.sole
			var diff: Vector3 = leg.target-foot_offset-hip
			var space: float = pow(leg.length*0.997,2)-diff.x*diff.x-diff.z*diff.z
			if space > 0:
				extra = minf(extra,diff.y+sqrt(space))
	rig.set_bone_pose_position(body,rest+up*(offset+maxf(extra,-h*0.09))+balance)
	var rotation := rig.get_bone_global_pose(body).basis*rig.get_bone_global_rest(body).basis.inverse()
	for leg in legs:
		_solve(leg,rotation)


func _rotate(index: int, direction: Vector3, target: Vector3) -> void:
	var world := rig.get_bone_global_pose(index).basis.get_rotation_quaternion()
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(index)).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(index,parent.inverse()*Quaternion(direction.normalized(),target.normalized())*world)


func _solve(leg: Dictionary, rotation: Basis) -> void:
	var hip := rig.get_bone_global_pose(leg.u).origin
	var knee := rig.get_bone_global_pose(leg.l).origin
	var foot_offset:Vector3 = Vector3.ZERO if leg.endpoint_sole else leg.foot*leg.sole
	var delta: Vector3 = rig.to_local(leg.target)-foot_offset-hip
	var distance := delta.length()
	if distance < 0.00001:
		return
	var axis := delta/distance
	var d := clampf(distance,absf(leg.a-leg.b)+0.001,leg.length*0.999)
	leg.reach = absf(d-distance)
	var projection: float = (leg.a*leg.a-leg.b*leg.b+d*d)/(2*d)
	var bend := (rotation*Vector3(leg.bend)).slide(axis)
	if bend.length_squared() < 0.00000001:
		bend = axis.cross(Vector3.RIGHT)
	var desired := axis*projection+bend.normalized()*sqrt(maxf(0,leg.a*leg.a-projection*projection))
	_rotate(leg.u,knee-hip,desired)
	knee = rig.get_bone_global_pose(leg.l).origin
	if leg.endpoint_sole:
		var sole_now:Vector3 = rig.get_bone_global_pose(leg.l)*Vector3(leg.sole)
		_rotate(leg.l,sole_now-knee,hip+axis*d-knee)
	else:
		_rotate(leg.l,rig.get_bone_global_pose(leg.f).origin-knee,hip+axis*d-knee)
		rig.set_bone_pose_rotation(leg.f,rig.get_bone_global_pose(leg.l).basis.get_rotation_quaternion().inverse()*leg.foot.get_rotation_quaternion())
