extends Node

signal resources_changed(faction_id: int)
signal time_changed(time_of_day: float, day_count: int, phase: int)
signal diplomacy_changed()
signal religion_changed(faction_id: int)
signal progression_changed(faction_id: int)
signal notification_pushed(message: String, severity: String)
signal raid_alert(attacker_faction_id: int, target_faction_id: int, message: String)
signal conquest_triggered(target_faction_id: int)
signal victory_achieved(reason: String)
signal defeat_triggered(reason: String)
signal leader_succeeded(new_leader_name: String)
signal game_started()
signal campaign_loaded()
signal title_requested()
signal arena_state_changed()
signal vassal_ultimatum_triggered(subject_faction_id: int)
signal daily_report_ready(report: Dictionary)
signal festival_changed()

const Data = preload("res://scripts/core/game_data.gd")
const BANDIT_GRACE_DURATION := GameData.DAY_LENGTH_SECONDS
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const CampaignStorage = preload("res://scripts/core/campaign_storage.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const DiplomacyConquestRules = preload("res://scripts/core/diplomacy_conquest_rules.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const ProgressionRules = preload("res://scripts/core/progression_rules.gd")
const ColonyUpkeep = preload("res://scripts/core/colony_upkeep.gd")
const RivalMounts = preload("res://scripts/core/rival_mounts.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const SpatialIndex = preload("res://scripts/core/spatial_index.gd")
const ValleyNavigation = preload("res://scripts/core/valley_navigation.gd")
const OverhaulNavigation = preload("res://scripts/core/overhaul_navigation.gd")
const PipelineWarmup = preload("res://scripts/systems/pipeline_warmup.gd")
const TerrainCache = preload("res://scripts/core/campaign_terrain_cache.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const MapExploration = preload("res://scripts/core/map_exploration.gd")
const MapAlerts = preload("res://scripts/core/map_alerts.gd")
const TravellingGroups = preload("res://scripts/core/travelling_groups.gd")
const AnimalRaids = preload("res://scripts/core/animal_raid_director.gd")
const NomadicRaids = preload("res://scripts/core/nomadic_raid_director.gd")
const PhysicalTierManager = preload("res://scripts/entities/physical_tier_manager.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const WildBandLife = preload("res://scripts/core/wild_band_life.gd")
const WorldPlacement = preload("res://scripts/core/world_placement.gd")
const ShrineRules = preload("res://scripts/core/shrine_rules.gd")
const DistanceRingRules = preload("res://scripts/core/distance_ring_rules.gd")
const ColonySimulation = preload("res://scripts/core/colony_simulation.gd")
const DailyCycle = preload("res://scripts/core/daily_cycle.gd")
const Festivals = preload("res://scripts/core/festival_system.gd")
const FestivalDressing = preload("res://scripts/systems/festival_dressing.gd")
const DailyReport = preload("res://scripts/core/daily_report.gd")
const ActivityRegistry = preload("res://scripts/core/activity_registry.gd")
const HousingSystem = preload("res://scripts/core/housing_system.gd")
const GenerationsSystem = preload("res://scripts/core/generations_system.gd")
const SocialSystem = preload("res://scripts/core/social_system.gd")
const FactionRegistry = preload("res://scripts/core/faction_registry.gd")
const SettlementRegistry = preload("res://scripts/core/settlement_registry.gd")
const VassalageRules = preload("res://scripts/core/vassalage_rules.gd")
const MigrationSystem = preload("res://scripts/systems/migration_system.gd")
const WorldHistory = preload("res://scripts/core/world_history.gd")
const WeatherSystem = preload("res://scripts/core/weather_system.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const ChieftainProfile = preload("res://scripts/core/chieftain_profile.gd")
const BattlePoints = preload("res://scripts/core/battle_points.gd")
const CAMPAIGN_SAVE_PATH := "user://christ_fallow_save.json"
const MAP_SIGHT_INTERVAL := 0.25
const SESSION_CAMPAIGN := "campaign"
const SESSION_CUSTOM_BATTLE := "custom_battle"
const CUSTOM_BATTLE_HOUR := 12.0
const CUSTOM_BATTLE_REFUSAL := "Custom battles are never saved, loaded or slept through."

## "campaign" or "custom_battle" (B0). A custom battle never reads or writes campaign saves, and its
## clock, raids, colony simulation, guide, daily reports, festivals and Chronicle stay off.
var session_kind: String = SESSION_CAMPAIGN
## The live custom battle's setup (cap, seed and both sides' armies), or {} outside one.
var custom_battle: Dictionary = {}

var game_active: bool = false
var is_paused: bool = false
var campaign_finished: bool = false
var victory_achieved_once: bool = false

var time_of_day: float = 7.5
var day_count: int = 1
var day_length_seconds: float = GameData.DAY_LENGTH_SECONDS
var current_phase: int = GameData.SchedulePhase.DAY_WORK
var is_exhausted: bool = false
var hours_awake: float = 0.0
var last_settled_day: int = 0
var daily_report: DailyReport = DailyReport.new()
var festival_state: Dictionary = Festivals.empty_state()
var festival_center := Vector3.ZERO
var festival_threat: Node3D
var festival_dressing: Node3D
var arena_intro: Node
var festival_cutscene: Node
var raid_parley_cutscene: Node
var _festival_scan_remaining := 0.0
var _festival_dawn_day := 0
var _shaman_blessing_remaining := 0.0
var activity_registry: ActivityRegistry = ActivityRegistry.new()
var social_system: SocialSystem = SocialSystem.new()
var faction_registry: FactionRegistry = FactionRegistry.new()
var settlement_registry: SettlementRegistry = SettlementRegistry.new()
var vassalage: VassalageRules = VassalageRules.new()
var migration_system: MigrationSystem = MigrationSystem.new()
var world_history: WorldHistory = WorldHistory.new()
var weather_system: WeatherSystem = WeatherSystem.new()
var bandit_grace_remaining: float = 0.0
var _grace_30s_warned: bool = false
var _grace_ended_announced: bool = false
var _militia_food := 0.0

var tutorial_step: int = 1
var tutorial_completed: bool = false
var tutorial_skipped: bool = false
var tutorial_harvested: bool = false
var tutorial_harvest_count: int = 0
var tutorial_assigned_role: bool = false
var tutorial_cleaved: bool = false
var tutorial_thrown: bool = false
var tutorial_ordered: bool = false
var builder_tip_shown: bool = false
var obsidian_cache_claimed := false
var campaign_seed: int = WorldPlacement.LEGACY_SEED
var shrines := ShrineRules.new()
var seasonal_deposits_collected: Dictionary = {}
var winter_encounter_year := -1
var signature_samples: Dictionary = {}
## Swing-harvested player node progress, {"pn:<n>": {hits_left, respawn_at_hour}}. A missing id is a full node.
const HarvestPieces = preload("res://scripts/core/harvest_pieces.gd")
const Pack = preload("res://scripts/core/chieftain_inventory.gd")
var chieftain_inventory := Pack.new()
const Ammo = preload("res://scripts/core/chieftain_ammo.gd")
var ammo := Ammo.new()

var harvest_pieces := HarvestPieces.new()
var player_resource_nodes: Dictionary = {}

var factions: Dictionary = {}
var diplomacy: Dictionary = {}
var warhorn_active: bool = false

var world_node: Node3D = null
var units_container: Node3D = null
var buildings_container: Node3D = null
var resources_container: Node3D = null
var wildlife_container: Node3D = null
var projectiles_container: Node3D = null

var spatial_index = SpatialIndex.new()
var valley_nav = ValleyNavigation.new()
var valley_layout := Layout.new()
var map_exploration := MapExploration.new()
var map_alerts := MapAlerts.new()
var travelling_groups := TravellingGroups.new()
var animal_raids := AnimalRaids.new()
var nomadic_raids := NomadicRaids.new()
var physical_tiers := PhysicalTierManager.new()
var colony_simulation := ColonySimulation.new()
var _terrain_cache := TerrainCache.new()
var _campaign_nav: OverhaulNavigation

var faction_controllers: Dictionary = {}
var player_controller: Node = null
var combat_command_system: Node = null
var _guest_unit: Node3D
var hud_controller: Control = null

var wild_bands: Dictionary = {}
var wild_band_reserves: Dictionary = {}
var wild_band_units: Dictionary = {}
var wild_band_rig_requests: Dictionary = {}
## Transient count of members who joined or left the band records since this campaign was started or loaded.
var wild_band_ledger: Dictionary = {}
var _next_unit_id: int = 1
var _next_livestock_id := 1
var _conquest_pending_factions: Dictionary = {}
var _revolt_stagger_cd: float = 0.0
var _guide_refresh_remaining := 0.0
var _map_sight_remaining := 0.0
var _paused_before_conquest := false
var _combat_music_timer: float = 0.0
var _pending_explore_music_state: String = ""
var _pending_explore_music_timer: float = 0.0
const HOME_MUSIC_RADIUS := 90.0
const REGION_MUSIC_HYSTERESIS_SEC := 3.0
const REGION_MUSIC_FADE_SEC := 3.0
const COMBAT_ENTER_FADE_SEC := 1.5
const COMBAT_EXIT_FADE_SEC := 3.0
const PRIORITY_MUSIC_FADE_SEC := 1.0
const IMMEDIATE_MUSIC_STATES := ["ARENA", "BOSS", "COMBAT", "CAVE", "FESTIVAL", "MOUNT"]
var psx_jitter_enabled: bool = true
var _knockback_rng := RandomNumberGenerator.new()
var _placement_seed_rng := RandomNumberGenerator.new()
var arena_bout: Dictionary = {}
var gauntlet_stage := 1
var arena_cooldown: float = 0.0


func reset_ammo() -> void:
	ammo.clear()
	if arena_bout.has("campaign_ammo"):
		arena_bout.campaign_ammo.clear()
	ammo = Ammo.new()


func _ready() -> void:
	_placement_seed_rng.randomize()
	randomize()
	travelling_groups.set_colony_simulation(colony_simulation)
	raid_alert.connect(_on_raid_alert_audio)


func _exit_tree() -> void:
	_terrain_cache.finish()
	if valley_nav is OverhaulNavigation and valley_nav != _campaign_nav:
		valley_nav.clear()
	if _campaign_nav != null:
		_campaign_nav.clear()


func _get_sound_manager() -> Node:
	return get_node_or_null("/root/SoundManager")


func is_combat_music_active() -> bool:
	return _combat_music_timer > 0.0


static func music_state_for_region(region_id: String) -> String:
	match region_id:
		"forest":
			return "EXPLORE_FOREST"
		"ridge":
			return "EXPLORE_RIDGE"
		"marsh":
			return "EXPLORE_MARSH"
		"peaks":
			return "EXPLORE_PEAKS"
		"badlands":
			return "EXPLORE_BADLANDS"
		"home":
			return "EXPLORE_HOME"
		"shore":
			return "EXPLORE_SHORE"
		"canyon":
			return "EXPLORE_CANYON"
		_:
			return "EXPLORE_LOWLAND"


func _music_focus_position() -> Vector3:
	var leader := get_faction_leader(0)
	if is_instance_valid(leader):
		return leader.global_position
	if valley_layout != null:
		return valley_layout.camp_position(0)
	return Vector3.ZERO


func _desired_campaign_music_state() -> String:
	if is_arena_bout_active():
		return "ARENA"
	var opening := opening_cavern()
	if opening != null and opening.is_active() and opening.boss_engaged():
		return "BOSS"
	if _is_boss_music_active():
		return "BOSS"
	if _combat_music_timer > 0.0:
		return "COMBAT"
	var interior := active_interior()
	if interior != null and interior.is_active():
		return "CAVE"
	if is_festival_day():
		return "FESTIVAL"
	if is_instance_valid(player_controller) and player_controller.is_mounted():
		return "MOUNT"
	if valley_layout == null or is_custom_battle():
		return "PEACE_DAY" if is_daytime() else "NIGHT"
	var focus := _music_focus_position()
	var camp := valley_layout.camp_position(0)
	var dx := focus.x - camp.x
	var dz := focus.z - camp.z
	if dx * dx + dz * dz <= HOME_MUSIC_RADIUS * HOME_MUSIC_RADIUS:
		return "PEACE_DAY" if is_daytime() else "NIGHT"
	var region_id: String = valley_layout.source.region_at(Vector2(focus.x, focus.z))
	return music_state_for_region(region_id)


func _is_boss_music_active() -> bool:
	var leader := get_faction_leader(0)
	if leader == null:
		return false
	for animal: Node in get_tree().get_nodes_in_group("wildlife"):
		if not is_instance_valid(animal):
			continue
		if animal.get("is_boss") != true and animal.get("regional_apex") != true:
			continue
		if animal.get("is_dead") == true or animal.get("_aggro_target") != leader:
			continue
		return true
	return false


func _music_fade_for_transition(from_state: String, to_state: String, override_seconds: float) -> float:
	if override_seconds >= 0.0:
		return override_seconds
	if to_state == "ARENA" or to_state == "BOSS":
		return PRIORITY_MUSIC_FADE_SEC
	if to_state == "COMBAT":
		return COMBAT_ENTER_FADE_SEC
	if from_state == "COMBAT":
		return COMBAT_EXIT_FADE_SEC
	return REGION_MUSIC_FADE_SEC


func _sync_campaign_music(fade_seconds: float = -1.0, delta: float = 0.0) -> void:
	if not game_active or campaign_finished:
		return
	var sm: Node = _get_sound_manager()
	if sm == null:
		return
	var desired := _desired_campaign_music_state()
	var active: String = sm.get_active_music_state()
	if active == desired:
		_pending_explore_music_state = ""
		_pending_explore_music_timer = 0.0
		return
	var is_day_night_flip := (active == "PEACE_DAY" and desired == "NIGHT") or (active == "NIGHT" and desired == "PEACE_DAY")
	var immediate := active.is_empty() or active == "TITLE" or active in IMMEDIATE_MUSIC_STATES \
		or desired in IMMEDIATE_MUSIC_STATES or is_day_night_flip or desired.is_empty()
	if not immediate and delta > 0.0:
		if _pending_explore_music_state != desired:
			_pending_explore_music_state = desired
			_pending_explore_music_timer = 0.0
			return
		_pending_explore_music_timer += delta
		if _pending_explore_music_timer < REGION_MUSIC_HYSTERESIS_SEC:
			return
	_pending_explore_music_state = ""
	_pending_explore_music_timer = 0.0
	var chosen_fade := _music_fade_for_transition(active, desired, fade_seconds)
	if desired.is_empty():
		sm.stop_music(chosen_fade)
	else:
		sm.set_music_state(desired, chosen_fade)


func clear_opening_combat_music() -> void:
	_combat_music_timer = 0.0
	_pending_explore_music_state = ""
	_pending_explore_music_timer = 0.0


func notify_combat_audio(duration: float = 14.0) -> void:
	if not game_active or campaign_finished or is_arena_bout_active():
		return
	_combat_music_timer = maxf(_combat_music_timer, duration)
	_sync_campaign_music(COMBAT_ENTER_FADE_SEC)


func _on_raid_alert_audio(_attacker_fid: int, target_fid: int, _msg: String) -> void:
	if target_fid == 0:
		notify_combat_audio(14.0)


var wound_visual_time := 0.0
var _pipeline_warmup: Node3D = null


## Builds the render pipelines for the world's materials during the first frames of a campaign.
func _start_pipeline_warmup() -> void:
	if is_instance_valid(_pipeline_warmup):
		_pipeline_warmup.queue_free()
	_pipeline_warmup = PipelineWarmup.start(world_node)


## True while the pipeline warm-up copies are still drawn. The title keeps its loading screen up until then.
func is_pipeline_warmup_pending() -> bool:
	return is_instance_valid(_pipeline_warmup) and _pipeline_warmup.is_pending()


func _physics_process(delta: float) -> void:
	if not game_active or is_paused or campaign_finished:
		return
	physical_tiers.step(self, delta)
	if Engine.get_physics_frames()%15==0:
		preload("res://scripts/core/smith_order_review.gd").reconcile(self)
		preload("res://scripts/core/worker_tool_review.gd").tick(self)
		var husbandry_review:bool="--earthroot-husbandry-review" in OS.get_cmdline_user_args()
		var raw_haul_review:bool="--earthroot-broken-haul-review" in OS.get_cmdline_user_args() and "--earthroot-hunt-review" in OS.get_cmdline_user_args()
		if husbandry_review and has_meta("earthroot_husbandry_review"):get_meta("earthroot_husbandry_review").reconcile()
		if (husbandry_review or raw_haul_review or ("--earthroot-lean-days-review" in OS.get_cmdline_user_args() and "--earthroot-hunt-review" in OS.get_cmdline_user_args())) and has_meta("earthroot_hunt_review"):get_meta("earthroot_hunt_review").reconcile()


func _process(delta: float) -> void:
	if _terrain_cache.pending():
		_terrain_cache.poll()
		_start_campaign_navigation()
	if _campaign_nav != null:
		_campaign_nav.poll()
	if valley_nav is OverhaulNavigation and valley_nav != _campaign_nav:
		valley_nav.poll()
	if not game_active or is_paused or campaign_finished:
		return

	wound_visual_time += delta
	_combat_music_timer = maxf(0.0, _combat_music_timer - delta)
	_revolt_stagger_cd = maxf(0.0, _revolt_stagger_cd - delta)
	if is_custom_battle():
		if custom_battle.has("sandbox"):
			ArenaRules.tick_bout(self, delta)
		_tick_custom_battle()
		return
	if is_world_held():
		_tick_held_opening(delta)
		return
	WildBands.tick(self)
	activity_registry.tick(delta)
	ArenaRules.tick_bout(self, delta)
	shrines.infestation.scan(self, delta)
	shrines.tick(self, delta)
	travelling_groups.tick(self, delta)
	if is_paused:
		return
	animal_raids.tick(self, delta)
	nomadic_raids.tick(self, delta)
	if is_paused:
		return
	colony_simulation.tick(self, delta)
	map_alerts.tick(delta, self)
	_guide_refresh_remaining -= delta
	if _guide_refresh_remaining <= 0.0:
		_guide_refresh_remaining = 0.35
		AwakeningGuide.advance(self)
		ProgressionRules.discover_places(self)
		if is_instance_valid(world_node) and world_node.has_method("visit_landmarks"):
			world_node.visit_landmarks(0.35)
	if map_exploration.enabled:
		_map_sight_remaining -= delta
		if _map_sight_remaining <= 0.0:
			_refresh_map_sight()

	_tick_peace_buffer(delta)

	var hours_per_sec := 24.0 / maxf(day_length_seconds, 30.0)
	var seconds_to_midnight := (24.0 - time_of_day) / hours_per_sec
	_accrue_militia_food(minf(delta, seconds_to_midnight))
	time_of_day += delta * hours_per_sec
	DailyCycle.advance_awake_clock(self, delta * hours_per_sec)
	if time_of_day >= 24.0:
		time_of_day -= 24.0
		day_count += 1
		_on_new_day()
		_accrue_militia_food(delta - seconds_to_midnight)

	var festival_dawn := sync_festival_dawn()
	_tick_festival(delta)
	if festival_dawn and is_festival_day():
		daily_report_ready.emit(daily_report.latest_report)

	var new_phase := get_schedule_phase(time_of_day)
	if new_phase != current_phase:
		current_phase = new_phase
		if current_phase == GameData.SchedulePhase.DUSK_HEARTH:
			push_log("Dusk falls. Tribesfolk gather at the Campfire for food and worship.", "info")
		elif current_phase == GameData.SchedulePhase.NIGHT_SLEEP:
			push_log("Night has arrived. Families rest in huts; watchtowers guard the dark.", "info")
		elif current_phase == GameData.SchedulePhase.DAY_WORK:
			if not is_festival_day():
				push_log("Dawn breaks on Day %d. Workers return to their duties." % day_count, "info")

	time_changed.emit(time_of_day, day_count, current_phase)
	_sync_campaign_music(-1.0, delta)


## The Waking Hollow holds the clock at 07:30 on Day 1: no time, Peace Buffer, raids, rival
## timers or colony simulation advance until the chieftain leaves the cave.
func _tick_held_opening(delta: float) -> void:
	_guide_refresh_remaining -= delta
	if _guide_refresh_remaining <= 0.0:
		_guide_refresh_remaining = 0.35
		AwakeningGuide.advance(self)
	if map_exploration.enabled:
		_map_sight_remaining -= delta
		if _map_sight_remaining <= 0.0:
			_refresh_map_sight()
	time_changed.emit(time_of_day, day_count, current_phase)
	_sync_campaign_music(-1.0, delta)


## Custom battles run no clock, Peace Buffer, raids, rival or band timers, colony simulation, guide,
## landmarks, festivals or daily accounting. Only the battle's own combat runs.
func _tick_custom_battle() -> void:
	var dt := get_process_delta_time()
	if map_exploration.enabled:
		_map_sight_remaining -= dt
		if _map_sight_remaining <= 0.0:
			_refresh_map_sight()
	_sync_campaign_music(-1.0, dt)


func spectating_battle() -> bool:
	return is_custom_battle() and custom_battle.get("spectate") == true


func is_custom_battle() -> bool:
	return session_kind == SESSION_CUSTOM_BATTLE


## Mounts a custom battle in the campaign scene that the caller has already added (CustomBattleSession).
func is_gauntlet_review() -> bool:
	return is_custom_battle() and "--gauntlet-review" in OS.get_cmdline_user_args() and custom_battle.get("gauntlet_mode") == "ochre_ring_g1"


var gauntlet_launch_hold := false


func start_custom_battle(setup: Dictionary) -> bool:
	if setup.has("gauntlet_mode") and not load("res://scripts/core/gauntlet_review.gd").valid_record(setup):
		return false
	if game_active:
		push_log("Return to the title before starting a custom battle.", "warning")
		return false
	if not is_instance_valid(world_node) or not world_node.has_method("populate_custom_battle"):
		push_log("The battlefield is unavailable.", "danger")
		return false
	if not _use_campaign_world():
		return false
	session_kind = SESSION_CUSTOM_BATTLE
	custom_battle = setup.duplicate(true)
	new_leader_profile = {}
	initialize_new_campaign("Chieftain", "Custom Battle", int(setup.get("lineage", GameData.Lineage.CRAG_BORN)), false)
	# The Chronicle and daily reports record nothing until the battle ends.
	world_history.suspended = true
	daily_report.suspended = true
	tutorial_skipped = true
	bandit_grace_remaining = 0.0
	_grace_30s_warned = true
	_grace_ended_announced = true
	time_of_day = CUSTOM_BATTLE_HOUR
	current_phase = get_schedule_phase(time_of_day)
	campaign_seed = maxi(1, int(setup.get("seed", 1)) % WorldPlacement.MAX_SEED)
	# Keeps the valley's Obsidian Cache out of the field; end_campaign() clears it again.
	obsidian_cache_claimed = true
	world_node.populate_custom_battle(valley_layout.camp_position(0))
	_refresh_map_sight()
	_start_pipeline_warmup()
	if is_instance_valid(hud_controller):
		hud_controller.activate_campaign()
	time_changed.emit(time_of_day, day_count, current_phase)
	_sync_campaign_music(0.8)
	return true


## Why an action is refused in the current session, or "" when it is allowed.
func custom_battle_refusal() -> String:
	return CUSTOM_BATTLE_REFUSAL if is_custom_battle() else ""


func opening_cavern() -> Node:
	if not is_instance_valid(world_node):
		return null
	var cavern: Variant = world_node.get("opening_cavern")
	return cavern as Node if is_instance_valid(cavern) else null


## Slot binding happens on the host. Actions never accept a client-supplied unit.
func actor_slot(actor: Node) -> int:
	if not is_instance_valid(actor):
		return 0
	if actor == commander(1):
		return 1
	return 2 if actor == commander(2) else 0


func nearest_player(point: Vector3) -> Node3D:
	var host := commander(1)
	if second_player_id() < 0:
		return host
	var guest := commander(2)
	if guest != null and (host == null or point.distance_squared_to(guest.global_position) < point.distance_squared_to(host.global_position)):
		return guest
	return host


func actor_focus(actor: Node3D) -> Vector3:
	var interior := interior_at(actor.global_position)
	if interior != null and interior.is_active():
		return interior.map_focus()
	return actor.global_position


func action_allowed(actor: Node) -> bool:
	return (game_active and not is_paused and not campaign_finished and actor_slot(actor) > 0
		and not actor.is_dead and not actor.is_wounded and not actor.is_out_of_commission())


func rally_for_slot(slot: int, destination: Vector3) -> String:
	if is_gauntlet_review():
		return "No warband in the ring."
	if not action_allowed(commander(slot)) or spectating_battle():
		return "Commander unavailable."
	return combat_command_system.for_slot(slot).issue_rally(destination)


func order_for_slot(slot: int, order: int) -> bool:
	if is_gauntlet_review():
		return false
	var actor := commander(slot)
	if not is_instance_valid(actor) or not game_active or campaign_finished or not GameData.SQUAD_ORDER_NAMES.has(order) or spectating_battle():
		return false
	if slot == 1 and not is_paused and not is_custom_battle():
		var hollow := opening_cavern()
		if is_instance_valid(hollow) and is_instance_valid(hollow.story) and combat_command_system.selected_warrior_class < 0:
			if hollow.story.give_order(order) and combat_command_system.get_squad_status().get("selected_count", -1) == 0:
				return true
	combat_command_system.for_slot(slot).issue_player_order(order)
	if slot == 1:
		note_awakening_order()
	return true


func actor_interact(controller: Node) -> void:
	if not action_allowed(controller.leader_unit):
		return
	if is_custom_battle():
		if controller == player_controller and not controller.is_mounted() and not controller.is_build_mode and not spectating_battle():
			var spear := ammo.nearest(self, controller.leader_unit)
			if spear != null:
				ammo.recover(controller.leader_unit, spear)
				return
		push_log(CUSTOM_BATTLE_REFUSAL, "warning")
		return
	controller.resolve_interaction()


func actor_place(controller: Node, screen_pos: Vector2) -> void:
	var actor: Node3D = controller.leader_unit
	if action_allowed(actor) and not is_custom_battle() and interior_at(actor.global_position) == null:
		controller.resolve_placement(screen_pos)


func actor_attack(controller: Node, intent: String, aim: Vector2 = Vector2.INF) -> void:
	if is_gauntlet_review() and (gauntlet_launch_hold or arena_bout.has("verdict") or intent in ["throw", "held_shot_press", "held_shot_release"]):
		return
	if not action_allowed(controller.leader_unit) or spectating_battle():
		return
	match intent:
		"press": controller._begin_directional_attack(aim)
		"release": controller._release_directional_attack()
		"throw": controller._try_throw_javelin()
		"held_shot_press": controller._begin_held_shot(aim)
		"held_shot_release": controller._release_held_shot()
		"solid_left_press": controller._solid_arm_input(0, true)
		"solid_left_release": controller._solid_arm_input(0, false)
		"solid_right_press": controller._solid_arm_input(1, true)
		"solid_right_release": controller._solid_arm_input(1, false)


## True while the opening cavern holds the valley clock and simulation.
func is_world_held() -> bool:
	var cavern := opening_cavern()
	if cavern == null or not cavern.holds_world():
		return false
	if second_player_id() < 0:
		return true
	for slot in [1, 2]:
		var actor := commander(slot)
		if actor != null and interior_at(actor.global_position) != cavern:
			return false
	return true


## The isolated interior the chieftain is in (the Waking Hollow or Hollow Jaw), else Hollow Jaw's
## manager, which reports itself inactive. Null before the world exists.
func active_interior(actor: Node3D = null) -> Node:
	if not is_instance_valid(actor):
		actor = commander(1)
	if is_instance_valid(actor):
		var inside := interior_at(actor.global_position)
		if inside != null:
			return inside
	elif opening_cavern() != null and opening_cavern().is_active():
		return opening_cavern()
	if not is_instance_valid(world_node):
		return null
	var cave: Variant = world_node.get("cave_expedition")
	return cave as Node if is_instance_valid(cave) and not cave.is_active() else null


## The interior manager that owns a world point, or null when the point is in the valley.
func interior_at(point: Vector3) -> Node:
	var cavern := opening_cavern()
	if cavern != null and cavern.is_cave_position(point):
		return cavern
	if not is_instance_valid(world_node):
		return null
	var cave: Variant = world_node.get("cave_expedition")
	if is_instance_valid(cave) and cave.is_cave_position(point):
		return cave as Node
	return null


func _tick_peace_buffer(delta: float) -> void:
	if not is_raid_grace_active():
		return
	bandit_grace_remaining = maxf(0.0, bandit_grace_remaining - delta)
	if bandit_grace_remaining <= 0.0 and not _grace_ended_announced:
		_grace_ended_announced = true
		push_log("Peace Buffer ended! Feral Cavemen and rival raiders now prowl the valley.", "danger")
	elif bandit_grace_remaining > 0.0 and bandit_grace_remaining <= 30.0 and not _grace_30s_warned:
		_grace_30s_warned = true
		push_log("30s left in Peace Buffer — arm at least one Warrior ([C] Colony) before bandits emerge!", "warning")


func _accrue_militia_food(seconds: float) -> void:
	if seconds <= 0.0 or not warhorn_active or not factions.has(0):
		return
	var volunteers := 0
	for unit in get_faction_units(0, true):
		if unit._is_warhorn_militia() and not unit.is_arena_combatant and not unit.is_out_of_commission():
			volunteers += 1
	var extra_per_day := ColonyUpkeep.warrior_ration(factions[0]) - ColonyUpkeep.CIVILIAN_FOOD
	_militia_food += extra_per_day * float(volunteers) * seconds / maxf(day_length_seconds, 30.0)


func get_schedule_phase(hour: float) -> int:
	if hour >= 6.0 and hour < 18.0:
		return GameData.SchedulePhase.DAY_WORK
	elif hour >= 18.0 and hour < 21.0:
		return GameData.SchedulePhase.DUSK_HEARTH
	else:
		return GameData.SchedulePhase.NIGHT_SLEEP


func is_daytime() -> bool:
	return time_of_day >= 6.0 and time_of_day < 18.5


func is_raid_grace_active() -> bool:
	return bandit_grace_remaining > 0.0


func allocate_unit_id() -> int:
	var id := _next_unit_id
	_next_unit_id += 1
	return id


func allocate_livestock_id() -> int:
	var id := _next_livestock_id
	_next_livestock_id += 1
	return id


func roll_knockback(chance: float) -> bool:
	return chance > 0.0 and _knockback_rng.randf() < chance


func set_map_fog_enabled(enabled: bool) -> void:
	if not game_active or map_exploration.enabled == enabled:
		return
	map_exploration.enabled = enabled
	if enabled:
		_refresh_map_sight()
	else:
		map_exploration.clear_sight()


func notify_map_alert(kind: String, pos: Vector3, label: String = "") -> void:
	if not game_active or campaign_finished:
		return
	map_alerts.record(kind, pos, label, is_arena_bout_active())


func _refresh_map_sight() -> void:
	if map_exploration.enabled:
		map_exploration.update_sight(get_faction_units(0), get_faction_buildings(0, "WATCHTOWER", true))
		var cave := active_interior()
		if cave != null and cave.is_active():
			map_exploration.update_cave_sight(cave.map_focus())
		map_exploration.update_last_known_camps(self)
		var guest := commander(2)
		if guest != null and interior_at(guest.global_position) != null:
			map_exploration.update_cave_sight(actor_focus(guest))
		_map_sight_remaining = MAP_SIGHT_INTERVAL


func begin_campaign_preparation() -> void:
	_terrain_cache.begin(valley_layout.source)


func campaign_preparation_pending() -> bool:
	return _terrain_cache.pending() or (_campaign_nav != null and not _campaign_nav.is_ready())


func _start_campaign_navigation() -> void:
	if _terrain_cache.heightfield != null and _campaign_nav == null:
		_campaign_nav = OverhaulNavigation.new()
		_campaign_nav.configure_overhaul(valley_layout.source, _terrain_cache.heightfield)


func _use_campaign_world() -> bool:
	# Title entry prepares off-thread. Direct callers can still mount the scene and start it.
	if _terrain_cache.heightfield == null and _terrain_cache.error == OK:
		begin_campaign_preparation()
		_terrain_cache.finish()
	if _terrain_cache.heightfield == null:
		push_log("Crown Ridges terrain could not be prepared (%s)." % error_string(_terrain_cache.error), "danger")
		return false
	_start_campaign_navigation()
	_campaign_nav.finish_initial_build()
	if not _campaign_nav.is_ready():
		push_log("Crown Ridges navigation could not be prepared.", "danger")
		return false
	if valley_nav is OverhaulNavigation and valley_nav != _campaign_nav:
		valley_nav.clear()
	valley_nav = _campaign_nav
	valley_layout = Layout.new(_terrain_cache.heightfield)
	return true


## The Chieftain chosen on Create Your Chieftain, read when the world spawns the leader. {} keeps the old leader.
var new_leader_profile: Dictionary = {}


func start_new_campaign(leader_name: String, tribe_name: String, lineage: int, layout_id: String = Layout.DEFAULT_ID, map_fog: bool = true, seed_value: int = 0, opening_cavern_start: bool = false, profile: Dictionary = {}) -> bool:
	if is_custom_battle():
		push_log("Return to the title before starting a campaign.", "warning")
		return false
	if not is_instance_valid(world_node) or not world_node.has_method("populate_new_world"):
		push_log("The campaign world is unavailable.", "danger")
		return false
	if not Layout.has_layout(layout_id):
		push_log("Unknown valley layout.", "danger")
		return false
	if not _use_campaign_world():
		return false
	lineage = ChieftainProfile.command_line_lineage(OS.get_cmdline_user_args(), lineage)
	if has_meta("earthroot_raid_loot"):load("res://scripts/core/raid_loot_review.gd").clear(self)
	if has_meta("earthroot_polity_review"):remove_meta("earthroot_polity_review")
	if has_meta("earthroot_husbandry_review"):
		get_meta("earthroot_husbandry_review").clear_world()
		remove_meta("earthroot_husbandry_review")
	if has_meta("earthroot_hunt_review"):
		get_meta("earthroot_hunt_review").clear_world()
		remove_meta("earthroot_hunt_review")
	initialize_new_campaign(leader_name, tribe_name, lineage, map_fog)
	campaign_seed = mini(seed_value, WorldPlacement.MAX_SEED) if seed_value > 0 else _placement_seed_rng.randi_range(1, WorldPlacement.MAX_SEED)
	factions[5]["camp_position"] = WorldPlacement.nomad_camp(valley_nav, valley_layout, campaign_seed)
	shrines.generate(self)
	new_leader_profile = ChieftainProfile.with_command_line(profile, OS.get_cmdline_user_args())
	# The starter attire chosen on Create Your Chieftain dresses the tribe from the first spawn.
	if new_leader_profile.has("tribal_attire"):
		factions[0]["tribal_attire"] = str(new_leader_profile["tribal_attire"])
	world_node.populate_new_world()
	var chieftain: Node = get_faction_leader(0)
	if ChieftainProfile.has_command_line(OS.get_cmdline_user_args()) and chieftain != null:
		print("QA Chieftain from the command line: body %s, gender %d, voice %s, lineage %s, skin %s, face %s, attire %s" % [chieftain.body_variant, chieftain.gender, chieftain.voice_id, GameData.Lineage.keys()[int(chieftain.lineage)], chieftain.skin_tone, chieftain.face_preset, tribal_attire()])
	if opening_cavern_start and opening_cavern() != null:
		opening_cavern().begin_new_campaign(get_faction_leader(0) as Node3D, player_controller)
	WildBands.seed_bands(self)
	WildBands.warm_models(self)
	world_node.sync_wild_band_forage()
	ProgressionRules.seed_existing_milestones(self)
	_refresh_map_sight()
	_start_pipeline_warmup()
	AwakeningGuide.advance(self)
	if is_instance_valid(hud_controller):
		hud_controller.activate_campaign()
	_sync_campaign_music(0.8)
	if opening_cavern() == null or not opening_cavern().is_pending():
		var prefs: Node = get_node_or_null("/root/Preferences")
		var interact_key: String = prefs.keybind_text("interact") if prefs != null else "E"
		push_log("Pick up loose sticks, stones, flint and berries with [%s]. Swing [RMB] at the blazed tree or chalk-marked rock to fell it: fists work, a club or spear works faster." % interact_key, "info")
	return true


func initialize_new_campaign(leader_name: String, tribe_name: String, lineage: int, map_fog: bool = true) -> void:
	wild_bands.clear()
	wild_band_reserves.clear()
	wild_band_units.clear()
	wild_band_rig_requests.clear()
	wild_band_ledger.clear()
	if is_instance_valid(arena_intro):
		arena_intro.finish()
	_reset_festival()
	_knockback_rng.randomize()
	campaign_seed = WorldPlacement.LEGACY_SEED
	shrines.reset()
	map_exploration.reset(valley_layout.ground_size, {"enabled": map_fog})
	map_alerts.clear()
	_map_sight_remaining = 0.0
	game_active = true
	is_paused = false
	campaign_finished = false
	victory_achieved_once = false
	warhorn_active = false
	_combat_music_timer = 0.0
	_pending_explore_music_state = ""
	_pending_explore_music_timer = 0.0
	arena_bout = {}
	gauntlet_stage = 1
	arena_cooldown = 0.0
	_paused_before_conquest = false
	_guide_refresh_remaining = 0.0
	_next_unit_id = 1
	_next_livestock_id = 1
	time_of_day = 7.5
	day_count = 1
	current_phase = GameData.SchedulePhase.DAY_WORK
	is_exhausted = false
	hours_awake = 0.0
	last_settled_day = 0
	daily_report.reset()
	activity_registry.clear()
	social_system.clear()
	faction_registry.reset()
	settlement_registry.reset()
	vassalage.reset()
	migration_system.reset()
	world_history.reset()
	weather_system.reset()
	bandit_grace_remaining = BANDIT_GRACE_DURATION
	_militia_food = 0.0
	_grace_30s_warned = false
	_grace_ended_announced = false
	tutorial_step = 1
	tutorial_completed = false
	tutorial_skipped = false
	tutorial_harvested = false
	tutorial_harvest_count = 0
	tutorial_assigned_role = false
	tutorial_cleaved = false
	tutorial_thrown = false
	tutorial_ordered = false
	builder_tip_shown = false
	obsidian_cache_claimed = false
	signature_samples.clear()
	seasonal_deposits_collected.clear()
	chieftain_inventory.clear()
	reset_ammo()
	harvest_pieces.clear()
	player_resource_nodes.clear()
	winter_encounter_year = -1
	travelling_groups.reset()
	animal_raids.reset()
	nomadic_raids.reset()
	colony_simulation.reset()
	_revolt_stagger_cd = 0.0
	factions.clear()
	diplomacy.clear()
	_conquest_pending_factions.clear()

	# Faction 0: Player Tribe (starts un-founded in the wild until Campfire is placed)
	factions[0] = {
		"id": 0,
		"name": tribe_name if not tribe_name.strip_edges().is_empty() else "Fallow Chosen",
		"leader_name": leader_name if not leader_name.strip_edges().is_empty() else "Enoch",
		"ai_personality": GameData.AIPersonality.PLAYER,
		"personality_name": "Enlightened Leader",
		"primary_lineage": lineage,
		"player_slots": {},
		"weapon_specialty": GameData.WarriorClass.SPEARMAN,
		"patron_god": GameData.PatronGod.NONE,
		"tenets": [],
		"tech_tier": 1,
		"level": 1,
		"xp": 0.0,
		"xp_by_source": {},
		"skill_points": 0,
		"perks": {},
		"is_founded": false,
		"is_defeated": false,
		"camp_position": valley_layout.camp_position(0),
		"tribal_attire": GameData.DEFAULT_TRIBAL_ATTIRE,
		"captured_cavemen": 0,
		"blessing_cooldown": 0.0,
		"resources": {
			"food": 35.0,
			"wood": 28.0,
			"stone": 18.0,
			"flint": 10.0,
			"hide": 8.0,
			"bone": 4.0,
			"fiber": 6.0, "obsidian": 0.0,
			"faith": 5.0,
		},
		"stockpile": {
			"spears": 0,
			"knives": 0,
			"bows": 0,
			"clubs": 0,
			"javelins": 0,
			"armor": 0,
			"wooden_clubs": 0,
			"slings": 0,
			"crude_javelins": 0, "flint_javelins": 0,
			"animal_tooth_javelins": 0, "dino_tooth_javelins": 0,
			"leaf_slings": 0, "reinforced_slings": 0,
			"crude_knives": 0, "crafted_flint_knives": 0,
			"bone_knives": 0, "obsidian_knives": 0,
			"crude_cleavers": 0, "flint_cleavers": 0,
			"crafted_flint_cleavers": 0, "bone_cleavers": 0,
			"crude_spears": 0, "animal_tooth_spears": 0, "dino_tooth_spears": 0,
			"crude_clubs": 0, "stone_clubs": 0, "barbed_bone_clubs": 0,
			"great_spears": 0,
			"obsidian_cleavers": 0,
			"hide_tunic": 0,
			"pelt_mantle": 0,
			"obsidian_plate": 0,
		},
		"craft_queue": [],
	}

	# Factions 1..4: Rival Tribes, Faction 5: Nomadic Cavemen, Faction 6: Outcast Rebels
	for fid in GameData.RIVAL_PRESETS.keys():
		var preset: Dictionary = GameData.RIVAL_PRESETS[fid]
		var is_feral := int(fid) == 5
		var is_rebel := int(fid) == 6
		factions[fid] = {
			"id": fid,
			"name": preset["name"],
			"leader_name": preset["leader_name"],
			"ai_personality": preset["personality"],
			"personality_name": preset["personality_name"],
			"primary_lineage": preset["lineage"],
			"weapon_specialty": preset["specialty"],
			"patron_god": preset["god"],
			"tenets": preset["tenets"].duplicate(),
			"tech_tier": 1,
			"level": 1,
			"xp": 0.0,
			"xp_by_source": {},
			"skill_points": 0,
			"perks": {},
			"is_founded": (not is_feral and not is_rebel),
			"is_defeated": false,
			"camp_position": valley_layout.camp_position(fid),
			"captured_cavemen": 0,
			"blessing_cooldown": 0.0,
			"resources": {
				"food": 75.0,
				"wood": 65.0,
				"stone": 50.0,
				"flint": 30.0,
				"hide": 25.0,
				"bone": 15.0,
				"fiber": 6.0, "obsidian": 0.0,
				"faith": 20.0,
			},
			"stockpile": {
				"spears": 4,
				"knives": 4,
				"bows": 4,
				"clubs": 3,
				"javelins": 3,
				"armor": 3,
				"crude_javelins": 0, "flint_javelins": 0,
				"animal_tooth_javelins": 0, "dino_tooth_javelins": 0,
				"leaf_slings": 0, "reinforced_slings": 0,
				"crude_knives": 0, "crafted_flint_knives": 0,
				"bone_knives": 0, "obsidian_knives": 0,
				"crude_cleavers": 0, "flint_cleavers": 0,
				"crafted_flint_cleavers": 0, "bone_cleavers": 0,
				"crude_spears": 0, "animal_tooth_spears": 0, "dino_tooth_spears": 0,
				"crude_clubs": 0, "stone_clubs": 0, "barbed_bone_clubs": 0,
				"great_spears": 0,
				"obsidian_cleavers": 0,
				"hide_tunic": 0,
				"pelt_mantle": 0,
				"obsidian_plate": 0,
			},
			"craft_queue": [],
		}
		if not is_feral and not is_rebel and valley_layout != null and valley_layout.source != null:
			var r_camp: Vector3 = factions[fid]["camp_position"]
			var r_reg: String = valley_layout.source.region_at(Vector2(r_camp.x, r_camp.z))
			var sig_res: String = GameData.signature_resource_for(r_reg)
			if not sig_res.is_empty():
				factions[fid]["resources"][sig_res] = 6.0

	DiplomacyConquestRules.initialize_diplomacy(self)
	settlement_registry.initialize_from_factions(self)

	if is_instance_valid(combat_command_system):
		combat_command_system.restore_from_save({})
	game_started.emit()
	resources_changed.emit(0)
	diplomacy_changed.emit()


func _on_new_day() -> void:
	var settled_day: int = maxi(1, day_count - 1)
	last_settled_day = maxi(last_settled_day, settled_day)
	if is_instance_valid(world_node) and world_node.has_method("spawn_daily_wanderers"):
		world_node.spawn_daily_wanderers(day_count)
	refresh_player_nodes()
	for faction: Dictionary in factions.values():
		faction.erase("nomad_hires_today")
	DiplomacyConquestRules.on_new_day(self)
	ColonyUpkeep.charge_day(self, _militia_food)
	_militia_food = 0.0
	shrines.infestation.midnight(self)
	daily_report.finalize_day(self, settled_day)
	GenerationsSystem.on_new_day(self)
	weather_system.roll_for_day(campaign_seed, day_count, get_season_index())
	if weather_system.is_raining():
		var wname := weather_system.get_weather_name()
		daily_report.record_event("%s arrived across the valley (crops grow faster, wet ground aids stealth)." % wname)
		push_log("Weather: %s rolls over the valley." % wname, "info")
	migration_system.on_new_day(self)
	WildBandLife.on_new_day(self)


func get_settled_faction_ids(include_player: bool = false, active_only: bool = false) -> Array[int]:
	return FactionRegistry.get_settled_faction_ids(self, include_player, active_only)


func set_vassal_tribute_rate(subject_fid: int, new_rate: float) -> bool:
	return vassalage.set_tribute_rate(self, subject_fid, new_rate)


func resolve_vassal_ultimatum(subject_fid: int, response: String) -> Dictionary:
	return vassalage.resolve_ultimatum(self, subject_fid, response)


func continue_after_victory() -> void:
	if not game_active:
		return
	victory_achieved_once = true
	campaign_finished = false
	is_paused = false
	push_log("Your civilization continues writing its history in the Living Valley!", "success")


func sync_festival_dawn() -> bool:
	var previous: String = festival_state["active_festival_id"]
	var date := DailyCycle.dawn_day(day_count, time_of_day)
	if date == _festival_dawn_day:
		return false
	_festival_dawn_day = date
	festival_state = Festivals.snapshot(self)
	if previous == str(festival_state["active_festival_id"]):
		return false
	festival_threat = null
	_festival_scan_remaining = 0.0
	FestivalDressing.refresh(self)
	if not is_festival_day():
		for unit: Node in get_faction_units(0, true):
			if unit._festival_attending:
				unit._festival_attending = false
				unit.relax_activity = ""
	else:
		push_log("%s begins at the hearth." % festival_name(), "info")
	festival_changed.emit()
	return true


func _tick_festival(delta: float) -> void:
	if is_festival_day():
		_festival_scan_remaining -= delta
		if _festival_scan_remaining <= 0.0:
			_festival_scan_remaining = 0.20
			FestivalDressing.refresh(self)
			festival_threat = Festivals.nearby_hostile(self, festival_center, Festivals.DEFENSE_RADIUS)
	_shaman_blessing_remaining -= delta
	if _shaman_blessing_remaining <= 0.0:
		_shaman_blessing_remaining = Festivals.BLESSING_INTERVAL
		Festivals.pulse_blessing(self)


func _reset_festival() -> void:
	if is_instance_valid(festival_cutscene):
		festival_cutscene.finish(false)
	FestivalDressing.clear(self)
	festival_state = Festivals.empty_state()
	festival_threat = null
	festival_center = Vector3.ZERO
	_festival_scan_remaining = 0.0
	_festival_dawn_day = 0
	_shaman_blessing_remaining = 0.0


func is_festival_day() -> bool:
	return not str(festival_state["active_festival_id"]).is_empty()


func festival_name() -> String:
	var spec: Dictionary = Festivals.FESTIVALS.get(festival_state["active_festival_id"], {})
	return str(spec.get("name", ""))


func festival_buff(id: String, standard: float, blessed: float) -> float:
	return Festivals.score(self, id, standard, blessed)


func festival_ceremony_reason() -> String:
	if not game_active or not is_festival_day():
		return "There is no festival today."
	if festival_state["ceremony_completed"] == true:
		return "Today's ceremony has already been held."
	if is_paused or campaign_finished or is_arena_bout_active() or not shrines.active.is_empty() or not _conquest_pending_factions.is_empty():
		return "Finish the current event before beginning the ceremony."
	if Festivals.nearby_hostile(self, festival_center, Festivals.DEFENSE_RADIUS) != null:
		return "Defend the settlement before beginning the ceremony."
	if festival_host() == null:
		return "An adult tribesperson must be available to lead the ceremony."
	return ""


func can_interact_with_festival(leader: Node3D) -> bool:
	if not is_instance_valid(leader) or not leader.is_leader or leader.faction_id != 0 or not is_festival_day() or festival_state["ceremony_completed"] == true:
		return false
	for type in ["SACRED_TOTEM", "CAMPFIRE"]:
		for building: Node3D in get_faction_buildings(0, type, true):
			if building.global_position.distance_squared_to(festival_center) <= Festivals.DEFENSE_RADIUS ** 2 \
					and building.global_position.distance_squared_to(leader.global_position) <= Festivals.INTERACT_RADIUS ** 2:
				return true
	return false


func festival_host() -> Node3D:
	return Festivals.host(self)


func festival_day_label() -> String:
	const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
	var date := DailyCycle.dawn_day(day_count, time_of_day) - 1
	var season := floori(float(posmod(date, DailyCycle.DAYS_PER_YEAR)) / DailyCycle.DAYS_PER_SEASON)
	return "%s Day %d" % [SEASONS[season], posmod(date, DailyCycle.DAYS_PER_SEASON) + 1]


func consecration_reason(unit: Node) -> String:
	return Festivals.consecration_reason(self, unit)


func can_consecrate_shaman(unit: Node) -> bool:
	return consecration_reason(unit).is_empty()


func consecrate_shaman(unit: Node) -> bool:
	return Festivals.consecrate(self, unit)


func get_season_index() -> int:
	return floori(float(posmod(maxi(1, day_count) - 1, DailyCycle.DAYS_PER_YEAR)) / DailyCycle.DAYS_PER_SEASON)


func get_season_name() -> String:
	const NAMES := ["Spring", "Summer", "Autumn", "Winter"]
	return NAMES[get_season_index()]


func get_weather_name() -> String:
	return weather_system.get_weather_name() if weather_system != null else "Clear"


func is_raining() -> bool:
	return weather_system != null and weather_system.is_raining()


func sleep_until_dawn(autosave_path: String = "") -> Dictionary:
	if is_testing_combat():
		return {"ok": false, "reason": "Finish practice first."}
	if is_custom_battle():
		push_log(CUSTOM_BATTLE_REFUSAL, "warning")
		return {"ok": false, "reason": CUSTOM_BATTLE_REFUSAL}
	var res: Dictionary = DailyCycle.execute_sleep_transition(self, autosave_path)
	if bool(res.get("ok", false)) and not daily_report.latest_report.is_empty():
		daily_report_ready.emit(daily_report.latest_report)
	return res


func get_daily_food_cost(faction_id: int) -> float:
	var faction: Dictionary = factions.get(faction_id, {})
	var members: Array = get_faction_units(faction_id, true)
	if colony_simulation.is_simplified(faction_id):
		members.append_array(colony_simulation.get_members(faction_id))
	if travelling_groups != null:
		for gid: int in travelling_groups.groups:
			var g: Dictionary = travelling_groups.groups[gid]
			if g.get("finished") != true and int(g["home_fid"]) == faction_id:
				for m in g.get("members", []):
					members.append(m)
	return ColonyUpkeep.campaign_food_required(self, faction_id, faction, members, ColonyUpkeep.trained_mounts(self, faction_id), _militia_food)


func _deliver_tribute(faction_id: int) -> void:
	DiplomacyConquestRules.deliver_tribute(self, faction_id)


func get_diplomatic_key(a: int, b: int) -> String:
	return DiplomacyConquestRules.get_diplomatic_key(a, b)


func get_diplomatic_state(a: int, b: int) -> int:
	return DiplomacyConquestRules.get_diplomatic_state(self, a, b)


func get_truce_days(a: int, b: int) -> float:
	return DiplomacyConquestRules.get_truce_days(self, a, b)


func has_truce(a: int, b: int) -> bool:
	return DiplomacyConquestRules.has_truce(self, a, b)


func begin_truce(a: int, b: int) -> void:
	DiplomacyConquestRules.begin_truce(self, a, b)


func is_treaty_ally(a: int, b: int) -> bool:
	return DiplomacyConquestRules.is_treaty_ally(self, a, b)


func is_settled_rival(faction_id: int) -> bool:
	return DiplomacyConquestRules.is_settled_rival(self, faction_id)


func faction_color(fid: int) -> Color:
	return FactionRegistry.faction_color(self, fid)


func nearby_rival_leader(origin: Vector3) -> Node:
	if is_custom_battle():
		return null
	return DiplomacyConquestRules.nearby_rival_leader(self, origin)


func set_diplomatic_state(a: int, b: int, state: int) -> bool:
	return DiplomacyConquestRules.set_diplomatic_state(self, a, b, state)


func modify_opinion(a: int, b: int, delta: int) -> void:
	DiplomacyConquestRules.modify_opinion(self, a, b, delta)


func get_diplomatic_opinion_breakdown(fid_a: int, fid_b: int) -> Dictionary:
	return DiplomacyConquestRules.get_diplomatic_opinion_breakdown(self, fid_a, fid_b)


func get_diplomatic_opinion(a: int, b: int) -> int:
	return DiplomacyConquestRules.get_diplomatic_opinion(self, a, b)


func is_hostile(a: int, b: int) -> bool:
	return DiplomacyConquestRules.is_hostile(self, a, b)


func get_trade_offer(target_fid: int) -> Dictionary:
	return DiplomacyConquestRules.get_trade_offer(self, target_fid)


func execute_trade(target_fid: int) -> int:
	return DiplomacyConquestRules.execute_trade(self, target_fid)


func can_trigger_revolt() -> bool:
	if _revolt_stagger_cd <= 0.0:
		_revolt_stagger_cd = 20.0
		return true
	return false


func get_average_morale(faction_id: int = 0) -> float:
	var units := get_faction_units(faction_id, true)
	if units.is_empty():
		return 100.0
	var total := 0.0
	for u in units:
		total += float(u.get("morale"))
	return total / float(units.size())


func found_rebel_faction(defector: Node) -> void:
	DiplomacyConquestRules.found_rebel_faction(self, defector)


## The player tribe's attire (C0, Job 10). Saves from before Job 10 have no key and take the default.
func tribal_attire() -> String:
	var tribe: Dictionary = factions.get(0, {})
	var attire: Variant = tribe.get("tribal_attire", GameData.DEFAULT_TRIBAL_ATTIRE)
	return attire if attire is String and GameData.TRIBAL_ATTIRES.has(attire) else GameData.DEFAULT_TRIBAL_ATTIRE


## The attire a unit wears: every member of the player's tribe, Chieftain included. Captives (faction -3),
## outsiders and Cave-Kin, whose curated body is their lineage look, keep their own clothes.
func tribal_attire_for(unit: Node) -> String:
	if not is_instance_valid(unit) or int(unit.get("faction_id")) != 0 or not str(unit.get("cave_kin_id")).is_empty() 			or not str(unit.get("archetype")).is_empty():
		return ""
	return tribal_attire()


## Changes the tribe's attire and redresses every member. Returns false for an unknown attire.
func set_tribal_attire(attire: String) -> bool:
	if not GameData.TRIBAL_ATTIRES.has(attire) or not factions.has(0):
		return false
	if factions[0].get("tribal_attire") == attire:
		return true
	factions[0]["tribal_attire"] = attire
	for unit in get_faction_units(0):
		if is_instance_valid(unit) and not unit.is_dead:
			unit._rebuild_visual()
	return true


func has_tenet(faction_id: int, tenet_id: String) -> bool:
	if not factions.has(faction_id):
		return false
	return Data.tenets_of(factions[faction_id]).has(tenet_id)


func note_awakening_order() -> void:
	# The Waking Hollow's command tutorial watches the same orders (Follow, then Hold).
	var cavern := opening_cavern()
	if cavern != null and is_instance_valid(combat_command_system):
		cavern.note_order(int(combat_command_system.last_issued_order))
	if tutorial_step == 5 and not tutorial_completed and not tutorial_skipped:
		tutorial_ordered = true
		AwakeningGuide.advance(self)
		if is_instance_valid(hud_controller):
			hud_controller.refresh_awakening_guide()


func skip_awakening_guide() -> void:
	if not game_active or tutorial_skipped or tutorial_completed:
		return
	var cavern := opening_cavern()
	if cavern != null and cavern.holds_world():
		cavern.skip_opening()
		tutorial_skipped = true
		push_log("Tutorial skipped. The Waking Hollow's spear, shield, Level 2 and first follower are yours; the Peace Buffer starts now.", "info")
		return
	tutorial_skipped = true
	push_log("Tutorial skipped. Peace Buffer remains active until bandits arrive.", "info")


func set_manual_pause(paused: bool) -> bool:
	if gauntlet_launch_hold and not paused:
		return false
	if not game_active or campaign_finished or not _conquest_pending_factions.is_empty():
		return false
	is_paused = paused
	return true


func is_testing_combat() -> bool:
	return arena_bout.get("card", {}).has("sandbox")


func is_arena_bout_active() -> bool:
	return bool(arena_bout.get("active", false))


func get_arena_status() -> Dictionary:
	var arena: Node3D = ArenaRules.get_arena_building(self)
	return {
		"has_arena": arena != null,
		"arena_pos": arena.global_position if arena != null else Vector3.ZERO,
		"active": is_arena_bout_active(),
		"cooldown": arena_cooldown,
		"mode": str(arena_bout.get("mode", "")),
		"tier_id": int(arena_bout.get("tier_id", 0)),
		"elapsed": float(arena_bout.get("elapsed", 0.0)),
		"combatant_ids": arena_bout.get("combatant_ids", []).duplicate(),
		"opponent_count": ArenaRules.count_living_opponents(arena_bout),
	}


func start_arena_bout(mode: String, tier_id: int, fighter_ids: Array) -> bool:
	return ArenaRules.start_bout(self, mode, tier_id, fighter_ids)


func forfeit_arena_bout() -> void:
	ArenaRules.forfeit_bout(self)


func assign_player_rider(animal: Node, rider: Node) -> bool:
	if not game_active or is_paused or campaign_finished or not GroundRiding.can_offer_bond(animal) \
			or not is_instance_valid(rider) or rider.has_meta("personal_party_duty") or rider.bonded_mount_id != 0 \
			or not GroundRiding.eligible(rider, animal) or not GroundRiding.available(rider):
		return false
	if not preload("res://scripts/core/deer_saddle_review.gd").prepare_bond(self,animal,rider):
		return false
	GroundRiding.link(rider, animal)
	push_log("%s is bonded to %s." % [rider.unit_name, animal.animal_name], "info")
	return true


func release_player_rider(animal: Node) -> bool:
	if not game_active or is_paused or campaign_finished or not is_instance_valid(animal) or animal.owner_faction != 0 \
			or not is_instance_valid(animal._bonded_rider):
		return false
	if animal._bonded_rider.airborne:
		push_log("%s must land first." % animal._bonded_rider.unit_name, "warning")
		return false
	GroundRiding.release(animal._bonded_rider)
	return true


## Slot 1 follows succession. Slot 2 is a stable campaign unit, never a peer ID.
func second_player_id() -> int:
	return int(factions.get(0, {}).get("player_slots", {}).get("2", {}).get("unit_id", -1))


func commander(slot: int) -> Node3D:
	if slot == 1:
		return get_faction_leader(0)
	if slot == 2 and second_player_id() > 0:
		if not is_instance_valid(_guest_unit) or _guest_unit.unit_id != second_player_id() or _guest_unit.get_parent() != units_container:
			_guest_unit = null
			for unit in get_faction_units(0):
				if unit.unit_id == second_player_id():
					_guest_unit = unit
					break
		if is_instance_valid(_guest_unit) and _guest_unit.faction_id == 0 and not (_guest_unit.is_wounded or _guest_unit.is_dead or _guest_unit.is_leader):
			return _guest_unit
	return null


func register_second_player(unit: Node, token_hash: String) -> bool:
	if not game_active or is_custom_battle() or second_player_id() > 0 or not can_assign_player_role(unit):
		return false
	if unit.role != GameData.Role.WARRIOR or token_hash.length() != 64 or not token_hash.is_valid_hex_number(false):
		return false
	if not unit.scout_task.is_empty() or unit.get_parent() != units_container:
		return false
	combat_command_system.finish_reform(unit)
	unit.squad_order = GameData.SquadOrder.HOLD
	unit.hold_position = unit.global_position
	factions[0].player_slots = {"2": {"unit_id": unit.unit_id, "token_hash": token_hash, "name": unit.unit_name}}
	return true


func can_transfer_warrior(unit: Node) -> bool:
	return (second_player_id() > 0 and not is_custom_battle() and can_assign_player_role(unit)
		and unit.get_parent() == units_container and unit.role == GameData.Role.WARRIOR and unit.scout_task.is_empty())


func transfer_warrior(unit: Node, slot: int) -> bool:
	if not can_transfer_warrior(unit) or unit.commander_slot == slot or commander(slot) == null:
		return false
	var old: Node = combat_command_system.for_slot(unit.commander_slot)
	var target: Node = combat_command_system.for_slot(slot)
	old.finish_reform(unit)
	old._follow_frame = -1
	target._follow_frame = -1
	unit.clear_combat_target()
	unit.commander_slot = slot
	unit.squad_order = GameData.SquadOrder.FOLLOW
	unit.fire_at_will = target.global_fire_at_will
	unit._nav_revision = -1
	return true


func can_assign_player_role(unit: Node) -> bool:
	return _can_assign_colony_role(unit) and unit.faction_id == 0 and unit.unit_id != second_player_id()


func _can_assign_colony_role(unit: Node) -> bool:
	return (
		is_instance_valid(unit) and not unit.is_queued_for_deletion() and not unit.has_meta("party_id") and not unit.has_meta("liberated_resident")
		and factions.has(unit.faction_id)
		and not (unit.is_leader or unit.is_child or unit.is_dead or unit.is_wounded or unit.is_revolting)
		and not unit.is_arena_combatant and not unit.is_out_of_commission() and not unit.airborne
	)


func assign_player_role(unit: Node, role: int, warrior_class: int = -1) -> bool:
	if not can_assign_player_role(unit) or not GameData.ROLE_NAMES.has(role):
		return false
	if warrior_class != -1 and not GameData.WARRIOR_CLASS_NAMES.has(warrior_class):
		return false
	if not assign_colony_role(unit, role, warrior_class):
		return false
	AwakeningGuide.advance(self)
	if is_instance_valid(hud_controller) and hud_controller.has_method("refresh_awakening_guide"):
		hud_controller.refresh_awakening_guide()
	return true


func assign_colony_role(unit: Node, role: int, warrior_class: int = -1) -> bool:
	if not _can_assign_colony_role(unit) or (unit.faction_id == 0 and unit.unit_id == second_player_id()):
		return false
	var faction_id: int = unit.faction_id
	var armed := false
	if role == GameData.Role.WARRIOR and unit.role != GameData.Role.WARRIOR:
		if get_faction_units(faction_id, true).size() > get_housing_capacity(faction_id):
			if faction_id == 0:
				push_log("Provide a bed for every tribesperson before recruiting another warrior.", "warning")
			return false
		if str(unit.equipped_weapon_id) in ["", "UNARMED"]:
			var target_class: int = warrior_class if warrior_class >= 0 else unit.warrior_class
			var weapon_id := GameData.resolve_default_weapon_id(role, target_class, false, false)
			if not _exchange_gear(faction_id, GameData.WEAPON_DEFS[weapon_id], {}):
				return false
			unit.weapon_tier = int(factions[faction_id]["tech_tier"])
			unit.equip_loadout(weapon_id)
			armed = true
	unit.set_role_and_class(role, warrior_class)
	if armed:
		resources_changed.emit(faction_id)
	return true


func select_player_patron(patron: int) -> void:
	if not Data.FAITH_ENABLED or not factions.has(0) or not GameData.GOD_DATA.has(patron) or patron == GameData.PatronGod.NONE:
		return
	var prev_patron: int = int(factions[0].get("patron_god", GameData.PatronGod.NONE))
	factions[0]["patron_god"] = patron
	for unit in get_faction_units(0):
		unit.recalculate_stats(false)
	if prev_patron == GameData.PatronGod.KRAG_UL or patron == GameData.PatronGod.KRAG_UL:
		for b in get_faction_buildings(0):
			if b.has_method("recalculate_max_hp"):
				b.recalculate_max_hp(true)
	religion_changed.emit(0)
	push_log("Your tribe now worships %s." % GameData.GOD_DATA[patron]["name"], "success")


func set_player_tenet(tenet: String, adopted: bool) -> void:
	if not Data.FAITH_ENABLED or not factions.has(0) or not GameData.TENET_DATA.has(tenet):
		return
	var tenets: Array = factions[0]["tenets"]
	if adopted and not tenets.has(tenet):
		if tenets.size() >= 2 or tenets.has(GameData.TENET_DATA[tenet]["opposing"]):
			return
		tenets.append(tenet)
	elif not adopted and tenets.has(tenet):
		tenets.erase(tenet)
	else:
		return
	religion_changed.emit(0)


func add_resource(faction_id: int, res_key: String, amount: float, provenance: String = "PRODUCTION") -> void:
	if not factions.has(faction_id):
		return
	# Job 29: deferred Faith neither grows nor drains; a save's stored value waits unchanged.
	if res_key == "faith" and not Data.FAITH_ENABLED:
		return
	var res: Dictionary = factions[faction_id]["resources"]
	res[res_key] = maxf(0.0, float(res.get(res_key, 0.0)) + amount)
	if amount > 0.0:
		daily_report.record_gain(faction_id, res_key, amount, provenance)
	elif amount < 0.0:
		daily_report.record_spend(faction_id, res_key, -amount)
	if faction_id == 0:
		resources_changed.emit(faction_id)


func can_claim_obsidian_cache(leader: Node3D) -> bool:
	if obsidian_cache_claimed or valley_layout.obsidian_cache_position == null or not game_active or is_paused or campaign_finished:
		return false
	if not is_instance_valid(leader) or not leader.is_inside_tree() \
			or leader.global_position.distance_squared_to(valley_layout.obsidian_cache_position) > Layout.SCAN_RANGE_OBSIDIAN_CACHE ** 2:
		return false
	return leader.is_leader and leader.faction_id == 0 and not leader.is_dead \
		and not leader.is_arena_combatant and not leader.is_out_of_commission()


func claim_obsidian_cache(leader: Node3D) -> bool:
	if not is_instance_valid(world_node) or not can_claim_obsidian_cache(leader):
		return false
	obsidian_cache_claimed = true
	world_node.sync_obsidian_cache()
	chieftain_inventory.receive(self, leader, "flint", GameData.OBSIDIAN_CACHE_FLINT)
	chieftain_inventory.receive(self, leader, "obsidian", GameData.OBSIDIAN_CACHE_STONE)
	var layout = valley_layout.source
	ProgressionRules.discover_landmark(self, layout.item_by_id(layout.landmarks, "obsidian_cache"))
	push_log("Opened the Obsidian Cache and recovered %d Flint and %d Obsidian." % [
		GameData.OBSIDIAN_CACHE_FLINT, GameData.OBSIDIAN_CACHE_STONE,
	], "success")
	return true


func collect_seasonal_deposit(leader: Node3D, deposit: Node3D) -> bool:
	if not game_active or is_paused or campaign_finished or not is_instance_valid(leader) or actor_slot(leader) == 0 \
			or not is_instance_valid(deposit) or deposit.get_parent() != resources_container \
			or leader.global_position.distance_to(deposit.global_position) >= Layout.SCAN_RANGE_HARVEST:
		return false
	var id: String = deposit.get_meta("deposit_id", "")
	if not Seasonal.active(id, get_season_index(), seasonal_deposits_collected):
		return false
	var data: Array = Seasonal.DEPOSITS[id]
	seasonal_deposits_collected[id] = true
	chieftain_inventory.receive(self, leader, data[1], 5.0)
	push_log("Gathered %s." % data[0], "success")
	return true


## Restores every player node whose respawn hour has passed, with its standing body and a grow-in. The clock tick,
## midnight, sleeping until dawn and the harvest authority call it; a restore rebuilds the nodes from the same state.
func refresh_player_nodes() -> Array[String]:
	var restored := PlayerGathering.refresh(self)
	if is_instance_valid(world_node) and world_node.has_method("sync_player_node"):
		for id: String in restored:
			world_node.sync_player_node(id, false, Vector3.ZERO, true)
	return restored


## The one authority for player node harvesting, by swing or by hand: it checks the claim, removes the action's power
## and grants the yield together, so a second claim on a felled or picked-up node returns nothing. Trees and rocks take
## a weapon or fists; loose pickups take PlayerGathering.HAND_TOOL. Returns {ok, reason} or the action's outcome.
func harvest_player_node(node_id: String, harvester: Node3D, tool_id: String) -> Dictionary:
	if not game_active or is_paused or campaign_finished or is_world_held():
		return {"ok": false, "reason": "inactive"}
	if not is_instance_valid(harvester) or harvester.get("is_dead") == true or int(harvester.get("faction_id")) != 0:
		return {"ok": false, "reason": "harvester"}
	if second_player_id() > 0 and (actor_slot(harvester) == 0 or interior_at(harvester.global_position) != null):
		return {"ok": false, "reason": "harvester"}
	if not PlayerGathering.is_known_id(node_id) or not is_instance_valid(world_node) or not world_node.has_method("player_node"):
		return {"ok": false, "reason": "unknown"}
	var node: Node3D = world_node.player_node(node_id)
	if node == null or not node.is_inside_tree():
		return {"ok": false, "reason": "unknown"}
	if harvester.global_position.distance_to(node.global_position) > PlayerGathering.MAX_HARVEST_DISTANCE:
		return {"ok": false, "reason": "distance"}
	var power := PlayerGathering.strike_power(node_id, tool_id)
	if power <= 0:
		return {"ok": false, "reason": "method"}
	refresh_player_nodes()
	var before := PlayerGathering.hits_left(self, node_id)
	if before <= 0:
		return {"ok": false, "reason": "felled"}
	var node_class := PlayerGathering.node_class(node_id)
	var data := PlayerGathering.class_data(node_class)
	var full := PlayerGathering.strength(node_id)
	var after := maxi(0, before - power)
	var yields := PlayerGathering.yields_between(full, before, after)
	if yields > 0 and not data.hand and harvest_pieces.pieces.size() >= HarvestPieces.LIMIT:
		push_log("Collect loose materials before breaking off more.", "warning")
		return {"ok": false, "reason": "full"}
	var amount := float(data["yield"]) * float(yields) * DailyCycle.tired_yield(self)
	if data.hand and amount > 0.0 and not chieftain_inventory.can_receive_field(self, harvester, str(data.resource), amount):
		push_log("Pack full. Deposit your supplies before collecting more.", "warning")
		return {"ok": false, "reason": "full"}
	player_resource_nodes[node_id] = {
		"hits_left": after,
		"respawn_at_hour": PlayerGathering.absolute_hour(self) + float(data["respawn_hours"]) if after == 0 else 0.0,
	}
	if amount > 0.0:
		if data.hand:
			chieftain_inventory.receive_field(self, harvester, str(data["resource"]), amount)
			if harvester == get_faction_leader(0):
				ammo.gather(harvester, node_class)
		else:
			harvest_pieces.drop(self, data.resource, amount, node.global_position, harvester.global_position)
	world_node.sync_player_node(node_id, true, node.global_position - harvester.global_position)
	return {
		"ok": true, "node_id": node_id, "node_class": node_class, "power": power, "hits_left": after,
		"felled": after == 0, "granted": amount > 0.0, "resource": str(data["resource"]), "amount": amount,
	}


func collect_signature_sample(leader: Node3D, deposit: Node3D) -> bool:
	if not game_active or is_paused or campaign_finished or not is_instance_valid(leader) or actor_slot(leader) == 0:
		return false
	if not is_instance_valid(deposit) or deposit.get_parent() != resources_container \
			or leader.global_position.distance_to(deposit.global_position) >= Layout.SCAN_RANGE_HARVEST:
		return false
	var resource: String = str(deposit.get_meta("signature_resource", ""))
	if not GameData.SIGNATURE_RESOURCES.has(resource) or signature_samples.has(resource):
		return false
	signature_samples[resource] = true
	chieftain_inventory.receive(self, leader, resource, GameData.SIGNATURE_SAMPLE_AMOUNT)
	push_log("Collected %d %s." % [int(GameData.SIGNATURE_SAMPLE_AMOUNT), GameData.resource_label(resource)], "success")
	return true


func get_perk_rank(faction_id: int, perk_id: String) -> int:
	if not factions.has(faction_id):
		return 0
	return PerkSystem.get_perk_rank(factions[faction_id], perk_id)


func is_building_unlocked(faction_id: int, building_type: String) -> bool:
	if not factions.has(faction_id):
		return false
	return PerkSystem.is_building_unlocked(factions[faction_id], building_type)


func get_building_lock_reason(faction_id: int, building_type: String) -> String:
	if not factions.has(faction_id):
		return ""
	return PerkSystem.get_building_lock_reason(factions[faction_id], building_type)


func get_max_population_cap(_faction_id: int) -> int:
	return ColonyUpkeep.POPULATION_CEILING


func recruit_wanderer(unit: Node) -> bool:
	if not is_instance_valid(unit) or unit.faction_id != -1 or unit.is_dead:
		return false
	if get_faction_units(0, true).size() >= get_max_population_cap(0):
		return false
	unit.convert_to_faction(0, false)
	award_xp(0, 5.0, "Wanderer recruitment")
	return true


func award_construction_xp(faction_id: int, building_type: String) -> void:
	var amount := float(ProgressionRules.FIRST_BUILDING_XP.get(building_type, 18.0))
	award_milestone_xp(faction_id, "building:" + building_type, amount, "First construction")


func award_milestone_xp(faction_id: int, milestone: String, amount: float, source: String) -> bool:
	if faction_id == 5 or not factions.has(faction_id):
		return false
	var faction: Dictionary = factions[faction_id]
	var milestones: Dictionary = faction.get("xp_milestones", {})
	if milestones.has(milestone):
		return false
	milestones[milestone] = true
	faction["xp_milestones"] = milestones
	award_xp(faction_id, amount, source)
	return true


func award_xp(faction_id: int, amount: float, source: String = "Other") -> void:
	if amount <= 0.0 or not is_finite(amount) or faction_id == 5 or not factions.has(faction_id):
		return
	if not DailyCycle.gains_xp(self, faction_id):
		return
	amount *= DistanceRingRules.xp_multiplier(self, faction_id)
	if faction_id == 0 and source == "Combat victory":
		amount *= 1.0 + festival_buff("bones", 0.20, 0.35)
	if source.is_empty():
		source = "Other"
	var fdata: Dictionary = factions[faction_id]
	var totals: Dictionary = fdata.get("xp_by_source", {})
	totals[source] = float(totals.get(source, 0.0)) + amount
	fdata["xp_by_source"] = totals
	var lvl: int = PerkSystem.get_level(fdata)
	if lvl >= PerkSystem.MAX_LEVEL:
		fdata["level"] = PerkSystem.MAX_LEVEL
		fdata["xp"] = 0.0
		return
	var xp: float = PerkSystem.get_xp(fdata) + amount
	var leveled_up := false
	while lvl < PerkSystem.MAX_LEVEL:
		var req: float = PerkSystem.xp_for_next_level(lvl)
		if xp < req:
			break
		xp -= req
		lvl += 1
		fdata["skill_points"] = PerkSystem.get_skill_points(fdata) + 1
		leveled_up = true
		var leader: Node = get_faction_leader(faction_id)
		if leader != null and is_instance_valid(leader):
			leader.heal(30.0)
			if faction_id == 0 and leader is Node3D:
				CombatVFX.spawn_damage_popup(leader as Node3D, "LEVEL UP! Lv.%d" % lvl, Color(1.0, 0.90, 0.32), 1.35, 2.6)
		if faction_id == 0:
			push_log("LEVEL UP! Your tribe reached Level %d (+1 Skill Point — open Tribe Menu → Perks)!" % lvl, "success")
	if lvl >= PerkSystem.MAX_LEVEL:
		xp = 0.0
	fdata["level"] = lvl
	fdata["xp"] = xp
	if leveled_up and faction_id == 0:
		var sm: Node = _get_sound_manager()
		if sm != null:
			sm.play_ui_sfx("level_up", 0.02)
		AwakeningGuide.advance(self)
		if is_instance_valid(hud_controller):
			hud_controller.refresh_awakening_guide()
	if leveled_up and faction_id in [1, 2, 3, 4, 6]:
		_auto_spend_rival_perks(faction_id)
	progression_changed.emit(faction_id)


func _auto_spend_rival_perks(faction_id: int) -> void:
	if not factions.has(faction_id) or faction_id == 0 or faction_id == 5:
		return
	var guard := 0
	while PerkSystem.get_skill_points(factions[faction_id]) > 0 and guard < 16:
		guard += 1
		var next_perk: String = PerkSystem.pick_rival_perk(factions[faction_id])
		if next_perk.is_empty() or not unlock_perk(faction_id, next_perk, true):
			break


func unlock_perk(faction_id: int, perk_id: String, silent: bool = false) -> bool:
	if not factions.has(faction_id):
		return false
	var fdata: Dictionary = factions[faction_id]
	if not PerkSystem.can_unlock_perk(fdata, perk_id):
		return false
	if typeof(fdata.get("perks")) != TYPE_DICTIONARY:
		fdata["perks"] = {}
	var perks: Dictionary = fdata["perks"]
	var new_rank: int = PerkSystem.get_perk_rank(fdata, perk_id) + 1
	perks[perk_id] = new_rank
	fdata["skill_points"] = PerkSystem.get_skill_points(fdata) - 1
	for unit in get_faction_units(faction_id, true):
		unit.recalculate_stats(false)
	for b in get_faction_buildings(faction_id, "", false):
		if b.has_method("recalculate_max_hp"):
			b.recalculate_max_hp(true)
	if faction_id == 0 and not silent:
		var perk_name: String = str(PerkSystem.PERK_DEFINITIONS[perk_id]["name"])
		push_log("Unlocked %s (Rank %d)!" % [perk_name, new_rank], "success")
	progression_changed.emit(faction_id)
	if faction_id == 0:
		resources_changed.emit(0)
	return true


func apply_recruit_perks(faction_id: int, unit: Node) -> void:
	if not is_instance_valid(unit) or not factions.has(faction_id) or faction_id == 5:
		return
	var fdata: Dictionary = factions[faction_id]
	var target_mult: float = PerkSystem.get_recruit_stat_mult(fdata)
	var prev_val: Variant = unit.get("_recruit_perks_mult")
	var prev_mult: float = float(prev_val) if prev_val != null else 1.0
	if target_mult > prev_mult + 0.001:
		var ratio: float = target_mult / maxf(prev_mult, 1.0)
		unit.base_hp_stat = clampf(float(unit.base_hp_stat) * ratio, 60.0, 220.0)
		unit.base_melee_stat = clampf(float(unit.base_melee_stat) * ratio, 6.0, 35.0)
		unit.base_ranged_stat = clampf(float(unit.base_ranged_stat) * ratio, 6.0, 35.0)
		unit.set("_recruit_perks_mult", target_mult)
		var morale_bonus: float = PerkSystem.get_recruit_morale_bonus(fdata)
		if morale_bonus > 0.0 and float(unit.morale) < 100.0:
			unit.morale = clampf(float(unit.morale) + morale_bonus, 0.0, 100.0)
	var start_rank: int = PerkSystem.get_recruit_starting_rank(fdata)
	if start_rank > 0 and not bool(unit.get("is_child")):
		unit.melee_rank = maxi(int(unit.melee_rank), start_rank)
		unit.ranged_rank = maxi(int(unit.ranged_rank), start_rank)
	unit.recalculate_stats(true)
	if PerkSystem.has_battle_veterans(fdata) and int(unit.role) == GameData.Role.WARRIOR:
		unit.try_equip_from_stockpile()


func get_nomad_hires_remaining(faction_id: int = 0) -> int:
	var faction: Dictionary = factions.get(faction_id, {})
	return maxi(0, PerkSystem.NOMAD_HIRES_PER_DAY - int(faction.get("nomad_hires_today", 0)))


func hire_nomad_villager(faction_id: int = 0) -> Node:
	if not factions.has(faction_id):
		return null
	var fdata: Dictionary = factions[faction_id]
	if PerkSystem.get_level(fdata) < PerkSystem.NOMAD_HIRE_LEVEL:
		if faction_id == 0:
			push_log("Hiring Nomad Villagers requires Tribal Level %d." % PerkSystem.NOMAD_HIRE_LEVEL, "warning")
		return null
	if not has_building(faction_id, "CAMPFIRE", true):
		if faction_id == 0:
			push_log("Light a Tribal Campfire first to hire Nomad Villagers!", "warning")
		return null
	if get_nomad_hires_remaining(faction_id) <= 0:
		if faction_id == 0:
			push_log("Today’s nomad hires are full. Hiring opens again at midnight.", "warning")
		return null
	var cur_pop: int = get_faction_units(faction_id, true).size()
	var cap: int = mini(get_housing_capacity(faction_id), get_max_population_cap(faction_id))
	if cur_pop >= cap:
		if faction_id == 0:
			push_log("Build more Sleeping Huts or upgrade Hearth capacity before hiring!", "warning")
		return null
	var fc: Node = faction_controllers.get(faction_id)
	if not is_instance_valid(fc) or not is_instance_valid(units_container):
		return null
	var cost: int = PerkSystem.get_hire_nomad_cost(fdata)
	if not spend_resources(faction_id, {"food": cost}):
		if faction_id == 0:
			push_log("Need %d Food to hire a Nomad Villager." % cost, "warning")
		return null
	var camp_pos: Vector3 = fdata["camp_position"]
	var pos := camp_pos + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
	var lin: int = int(fdata.get("primary_lineage", GameData.Lineage.CRAG_BORN))
	var gender := GameData.Gender.MALE if randf() < 0.5 else GameData.Gender.FEMALE
	var unit: Node = fc.spawn_colonist(pos, lin, gender, GameData.Role.FORAGER, false, false)
	if unit != null:
		apply_recruit_perks(faction_id, unit)
		fdata["nomad_hires_today"] = int(fdata.get("nomad_hires_today", 0)) + 1
		award_xp(faction_id, 5.0, "Nomad hire")
		if faction_id == 0:
			push_log("Hired nomad villager %s (%s)!" % [str(unit.get("unit_name")), GameData.LINEAGE_DATA[lin]["short_name"]], "success")
	return unit


func equip_unit_weapon(unit: Node, weapon_id: String) -> bool:
	if not preload("res://scripts/core/party_gear_review.gd").permit(self,unit,"equipped_weapon_id",weapon_id):
		return false
	if not _can_equip_player_unit(unit) or not GameData.WEAPON_DEFS.has(weapon_id):
		return false
	if weapon_id == unit.selected_weapon_id():
		return true
	var wdef: Dictionary = GameData.WEAPON_DEFS[weapon_id]
	var cave: Variant = world_node.get("cave_expedition") if is_instance_valid(world_node) else null
	if is_instance_valid(cave) and cave.is_hand_l_loaned(unit) and wdef.get("uses_both_hands") == true:
		push_log("Hand.L is loaned to the cave torch until you leave the chamber.", "warning")
		return false
	if not _exchange_gear(0, wdef, GameData.WEAPON_DEFS.get(unit.equipped_weapon_id, {})):
		return false
	unit.weapon_tier = int(factions[0]["tech_tier"])
	var extra := {}
	if wdef.get("uses_both_hands") == true:
		var previous: Dictionary = GameData.OFFHAND_DEFS.get(unit.equipped_offhand_id, {})
		_exchange_gear(0, GameData.OFFHAND_DEFS["NONE"], previous)
		extra["equipped_offhand_id"] = "NONE"
	unit.equip_loadout(weapon_id, "__KEEP__", extra)
	resources_changed.emit(0)
	push_log("Equipped %s with %s." % [str(unit.get("unit_name")), str(wdef["name"])], "info")
	return true


func equip_unit_armor(unit: Node, armor_id: String) -> bool:
	if not preload("res://scripts/core/party_gear_review.gd").permit(self,unit,"equipped_armor_id",armor_id):
		return false
	if not _can_equip_player_unit(unit) or not GameData.ARMOR_DEFS.has(armor_id):
		return false
	# An explicit unarmored choice also opts out of later automatic armor assignment.
	if armor_id == unit.get_equipped_armor_id() and (armor_id != "NONE" or unit.equipped_armor_id == "NONE"):
		return true
	var adef: Dictionary = GameData.ARMOR_DEFS[armor_id]
	if not _exchange_gear(0, adef, GameData.ARMOR_DEFS.get(unit.equipped_armor_id, {})):
		return false
	unit.equip_loadout("__KEEP__", armor_id)
	preload("res://scripts/core/army_upkeep_review.gd").bind_issued(self,unit,armor_id)
	resources_changed.emit(0)
	if armor_id == "NONE":
		push_log("Unequipped armor from %s." % str(unit.get("unit_name")), "info")
	else:
		push_log("Equipped %s with %s." % [str(unit.get("unit_name")), str(adef["name"])], "info")
	return true


func equip_unit_item(unit: Node, field: String, item_id: String) -> bool:
	if field == "equipped_weapon_id":
		return equip_unit_weapon(unit, item_id)
	if field == "equipped_armor_id":
		return equip_unit_armor(unit, item_id)
	var party_gear = preload("res://scripts/core/party_gear_review.gd")
	if not party_gear.permit(self,unit,field,item_id):
		return false
	if not _can_equip_player_unit(unit) or (not unit.is_leader and not party_gear.applies(unit)) or not field in GameData.EXTRA_EQUIPMENT_SLOTS:
		return false
	var catalog: Dictionary = GameData.EQUIPMENT_SLOTS[field]["defs"]
	if not catalog.has(item_id):
		return false
	var next: Dictionary = catalog[item_id]
	var cave: Variant = world_node.get("cave_expedition") if is_instance_valid(world_node) else null
	if field == "equipped_offhand_id" and item_id == "TORCH" and (not is_instance_valid(cave) or not cave.is_active()):
		push_log("The cave torch is loaned at Hollow Jaw Bone Cave.", "info")
		return false
	if field == "equipped_offhand_id" and is_instance_valid(cave) and cave.is_hand_l_loaned(unit) and item_id != "TORCH":
		push_log("Hand.L is loaned to the cave torch until you leave the chamber.", "warning")
		return false
	var weapon: Dictionary = GameData.WEAPON_DEFS.get(unit.selected_weapon_id(), {})
	if field == "equipped_offhand_id" and item_id != "NONE" and weapon.get("uses_both_hands") == true:
		return false
	var previous_id: String = unit.get(field)
	if previous_id == item_id:
		return true
	if not _exchange_gear(0, next, catalog.get(previous_id, {})):
		return false
	unit.equip_loadout("__KEEP__", "__KEEP__", {field: item_id})
	resources_changed.emit(0)
	return true


func can_upgrade_tribesman_gear(unit: Node) -> Dictionary:
	if preload("res://scripts/core/party_gear_review.gd").applies(unit):
		return {"ok":false,"reason":"Party tier-kit purchases held for custody review; use individual depot exchange."}
	if not _is_player_gear_candidate(unit) or unit.is_leader or unit.is_out_of_commission() or unit.is_arena_combatant or unit.is_arena_opponent:
		return {"ok": false, "reason": "Only available to active adult tribesmen."}
	var tier: int = unit.gear_upgrade_tier + 1
	if tier > 3:
		return {"ok": false, "reason": "Gear is at the highest tier."}
	var level: int = BattlePoints.TIER_LEVELS[tier]
	var rank: int = BattlePoints.TIER_RANKS[tier]
	var costs: Dictionary = [
		{"wood": 8, "stone": 5, "hide": 4},
		{"wood": 6, "flint": 5, "bone": 6, "hide": 5},
		{"flint": 10, "bone": 9, "hide": 8, "obsidian": 2},
	][tier - 1]
	# The same kits are the Custom Battles presets T1-T3.
	var kit := BattlePoints.tier_kit(int(unit.warrior_class), tier)
	var reason := ""
	if unit.unit_level < level and maxi(int(unit.melee_rank), int(unit.ranged_rank)) < rank:
		reason = "Requires unit level %d or combat rank %d." % [level, rank]
	elif int(factions[0]["tech_tier"]) < tier:
		reason = "Requires tribal tech tier %d." % tier
	elif not can_afford(0, costs):
		var missing := PackedStringArray()
		var resources: Dictionary = factions[0]["resources"]
		for key: String in costs:
			var shortage := float(costs[key]) - float(resources.get(key, 0.0))
			if shortage > 0.0:
				missing.append("%s %s" % [str(snappedf(shortage, 0.01)), key])
		reason = "Missing %s." % ", ".join(missing)
	return {"ok": reason.is_empty(), "reason": reason, "tier": tier, "costs": costs, "kit": kit}


func upgrade_tribesman_gear(unit: Node) -> bool:
	var upgrade := can_upgrade_tribesman_gear(unit)
	if upgrade["ok"] != true or not spend_resources(0, upgrade["costs"], false, false):
		return false
	var tier: int = upgrade["tier"]
	var kit: Dictionary = upgrade["kit"]
	unit.gear_upgrade_tier = tier
	unit.weapon_tier = tier
	unit.equip_loadout(kit["equipped_weapon_id"], kit["equipped_armor_id"], kit)
	resources_changed.emit(0)
	push_log("%s equipped a tier %d kit." % [unit.unit_name, tier], "success")
	return true


func upgrade_all_eligible_tribesmen() -> int:
	var count := 0
	for unit: Node in get_faction_units(0):
		if upgrade_tribesman_gear(unit):
			count += 1
	return count


func _can_equip_player_unit(unit: Node) -> bool:
	if is_testing_combat() and unit == get_faction_leader(0):
		return false
	return _is_player_gear_candidate(unit) and (unit.is_leader or unit.gear_upgrade_tier == 0)


func _is_player_gear_candidate(unit: Node) -> bool:
	return (is_instance_valid(unit) and unit.is_inside_tree() and not unit.is_queued_for_deletion()
		and unit.has_method("equip_loadout") and unit.get("faction_id") == 0 and factions.has(0)
		and not unit.is_dead and not unit.is_child)


func _exchange_gear(faction_id: int, next: Dictionary, previous: Dictionary) -> bool:
	var fdata: Dictionary = factions[faction_id]
	var min_tier: int = int(next["min_tier"])
	if int(fdata["tech_tier"]) < min_tier:
		if faction_id == 0:
			push_log("Requires %s to equip %s." % [GameData.TECH_TIER_NAMES[min_tier], next["name"]], "warning")
		return false
	var stock_key: String = next["stock_key"]
	var stock: Dictionary = fdata["stockpile"]
	if stock_key != "":
		if int(stock.get(stock_key, 0)) <= 0:
			if faction_id == 0:
				var recipe: Dictionary = GameData.CRAFT_RECIPES.get(stock_key, {})
				var station := "Weapon Bench or Crafting Pit" if recipe.get("weapon_bench") == true else "Crafting Pit"
				push_log("No %s in stockpile. Craft one at the %s." % [next["name"], station], "warning")
			return false
		stock[stock_key] = int(stock[stock_key]) - 1
	var old_key: String = previous.get("stock_key", "")
	if old_key != "":
		stock[old_key] = int(stock.get(old_key, 0)) + 1
	return true


func building_cost_multiplier(faction_id: int) -> float:
	var tenet := 0.8 if has_tenet(faction_id, "ANCESTRAL_STONE") else 1.0
	return tenet * PerkSystem.get_building_cost_mult(factions[faction_id])


func can_afford(faction_id: int, costs: Dictionary, is_building: bool = false) -> bool:
	if not factions.has(faction_id):
		return false
	var res: Dictionary = factions[faction_id]["resources"]
	var discount := building_cost_multiplier(faction_id) if is_building else 1.0
	for k in costs.keys():
		var req := float(costs[k])
		if k == "wood" or k == "stone":
			req = ceilf(req * discount)
		if float(res.get(k, 0.0)) < req:
			return false
	return true


func spend_resources(faction_id: int, costs: Dictionary, is_building: bool = false, notify: bool = true) -> bool:
	if not can_afford(faction_id, costs, is_building):
		return false
	var res: Dictionary = factions[faction_id]["resources"]
	var discount := building_cost_multiplier(faction_id) if is_building else 1.0
	for k in costs.keys():
		var req := float(costs[k])
		if k == "wood" or k == "stone":
			req = ceilf(req * discount)
		res[k] = maxf(0.0, float(res.get(k, 0.0)) - req)
		daily_report.record_spend(faction_id, str(k), req)
	if faction_id == 0 and notify:
		resources_changed.emit(faction_id)
	return true


func get_faction_buildings(faction_id: int, building_type: String = "", constructed_only: bool = false) -> Array:
	if spatial_index.is_populated():
		return spatial_index.get_faction_buildings(faction_id, building_type, constructed_only)
	var result := []
	if buildings_container == null:
		return result
	for b in buildings_container.get_children():
		if not is_instance_valid(b):
			continue
		if b.get("faction_id") != faction_id:
			continue
		if b.get("hp") <= 0.0:
			continue
		if building_type != "" and b.get("building_type") != building_type:
			continue
		if constructed_only and not b.get("is_constructed"):
			continue
		result.append(b)
	return result


func nearby_weapon_bench(leader: Node3D) -> Node3D:
	if not game_active or is_paused or campaign_finished or not is_instance_valid(leader) or not leader.is_leader \
			or leader.faction_id != 0 or leader._mounted or leader.is_out_of_commission() or leader.is_arena_combatant:
		return null
	var nearest: Node3D
	var best_distance := 4.0 * 4.0
	for bench: Node3D in get_faction_buildings(0, "WEAPON_BENCH", true):
		var distance := leader.global_position.distance_squared_to(bench.global_position)
		if distance <= best_distance:
			nearest = bench
			best_distance = distance
	return nearest


func has_building(faction_id: int, building_type: String, constructed_only: bool = true) -> bool:
	if colony_simulation.is_simplified(faction_id):
		return colony_simulation.has_building(faction_id, building_type, constructed_only)
	return get_faction_buildings(faction_id, building_type, constructed_only).size() > 0


func get_faction_units(faction_id: int, alive_only: bool = true) -> Array:
	if alive_only and spatial_index.is_populated():
		return spatial_index.get_faction_units(faction_id)
	var result := []
	if units_container == null:
		return result
	for u in units_container.get_children():
		if not is_instance_valid(u):
			continue
		if u.get("faction_id") != faction_id:
			continue
		if alive_only and (u.get("is_dead") or u.get("hp") <= 0.0):
			continue
		result.append(u)
	return result


func get_faction_leader(faction_id: int) -> Node:
	if spatial_index.is_populated():
		return spatial_index.get_faction_leader(faction_id)
	for u in get_faction_units(faction_id, true):
		if u.get("is_leader"):
			return u
	return null


func get_faction_world_anchor(faction_id: int) -> Vector3:
	if faction_id == 0:
		var cave := active_interior()
		if cave != null and cave.is_active():
			return cave.map_focus()
	var leader := get_faction_leader(faction_id) as Node3D
	if is_instance_valid(leader):
		return leader.global_position
	return valley_layout.camp_position(faction_id) if valley_layout != null and faction_id >= 0 else Vector3.ZERO


## Rebuilds the spatial index and navigation grid from the live world containers.
func rebuild_spatial_systems() -> void:
	if not is_instance_valid(world_node):
		clear_spatial_systems()
		return
	spatial_index.rebuild_from_world(world_node)
	valley_nav.rebuild_from_world(world_node)


func clear_spatial_systems() -> void:
	physical_tiers.clear()
	spatial_index.clear()
	if valley_nav == _campaign_nav and _campaign_nav != null:
		_campaign_nav.clear_campaign_obstacles()
	else:
		valley_nav.clear()


func get_overhaul_navigation() -> OverhaulNavigation:
	var nav := valley_nav as OverhaulNavigation
	return nav if nav != null and nav.is_ready() else null


func ground_for_overhaul(point: Vector3) -> Vector3:
	var nav := get_overhaul_navigation()
	return nav.ground(point) if nav != null else point


func get_housing_capacity(faction_id: int) -> int:
	if colony_simulation.is_simplified(faction_id):
		return colony_simulation.housing_capacity(self, faction_id)
	var cap := 2
	var faction: Dictionary = factions.get(faction_id, {})
	for b in get_faction_buildings(faction_id, "", true):
		var b_type: String = b.get("building_type")
		if GameData.BUILDINGS.has(b_type):
			cap += int(GameData.BUILDINGS[b_type]["housing"]) + PerkSystem.get_extra_housing(faction, b_type)
	return cap


func get_faction_military_power(faction_id: int) -> float:
	var power := colony_simulation.military_power(faction_id) if colony_simulation.is_simplified(faction_id) else 0.0
	for u in get_faction_units(faction_id, true):
		if u.get("role") == GameData.Role.WARRIOR or u.get("is_leader"):
			power += float(u.get("max_hp")) * 0.4 + float(u.get("attack_damage")) * 3.0 + RivalMounts.unit_power(u)
	if travelling_groups != null:
		for gid: int in travelling_groups.groups:
			var g: Dictionary = travelling_groups.groups[gid]
			if g.get("finished") != true and int(g["home_fid"]) == faction_id:
				for ms in g.get("members", []):
					var md: Dictionary = ms
					if int(md.get("role", 0)) == GameData.Role.WARRIOR or bool(md.get("is_leader", false)):
						var attack := float(md.get("base_melee_stat", 14.0))
						power += float(md.get("base_hp_stat", 100.0)) * 0.4 + attack * 3.0 + RivalMounts.record_power(md, attack)
	return power


func trigger_conquest_if_eligible(target_faction_id: int, attacker_faction_id: int) -> void:
	# Custom battles have no conquest; B5 (Job 20) owns their result.
	if is_custom_battle():
		return
	DiplomacyConquestRules.trigger_conquest_if_eligible(self, target_faction_id, attacker_faction_id)


func ensure_rival_leader(faction_id: int) -> Node:
	return DiplomacyConquestRules.ensure_rival_leader(self, faction_id)


func restore_rival_leadership() -> void:
	DiplomacyConquestRules.restore_rival_leadership(self)


func _mark_faction_eliminated_by_third_party(target_faction_id: int, attacker_faction_id: int) -> void:
	DiplomacyConquestRules.mark_faction_eliminated_by_third_party(self, target_faction_id, attacker_faction_id)


func resolve_conquest(target_faction_id: int, choice: String, recruit_unit_ids: Array = []) -> void:
	DiplomacyConquestRules.resolve_conquest(self, target_faction_id, choice, recruit_unit_ids)


func check_victory_conditions() -> void:
	if is_custom_battle():
		return
	DiplomacyConquestRules.check_victory_conditions(self)


func push_log(msg: String, severity: String = "info") -> void:
	notification_pushed.emit(msg, severity)


func save_game(path: String = CAMPAIGN_SAVE_PATH) -> bool:
	if is_testing_combat():
		push_log("Finish practice before saving.", "warning")
		return false
	var guest := commander(2)
	if guest != null and interior_at(guest.global_position) != null:
		push_log("Wait for the second player to return outside before saving.", "warning")
		return false
	if is_custom_battle():
		push_log(CUSTOM_BATTLE_REFUSAL, "warning")
		return false
	if is_instance_valid(raid_parley_cutscene):
		push_log("Finish the raid parley before saving.", "warning")
		return false
	if is_instance_valid(arena_intro):
		return false
	if is_instance_valid(festival_cutscene):
		push_log("Finish the festival ceremony before saving.", "warning")
		return false
	if not game_active or not is_instance_valid(world_node):
		push_log("There is no active campaign to save.", "warning")
		return false
	# A colony part-way through its staged release is saved as live entities.
	colony_simulation.finish_pending_releases(self)
	var units_data := []
	var player_leader_id := 0
	if units_container != null:
		for u in units_container.get_children():
			if is_instance_valid(u) and not u.is_queued_for_deletion() and not u.get("is_dead") and not ArenaRules.is_opponent(u) and not ShrineRules.is_opponent(u):
				var u_data: Dictionary = u.serialize()
				if arena_bout.get("return_points", {}).has(u.unit_id):
					u_data["pos"] = CampaignSave.pack_position(arena_bout.return_points[u.unit_id])
				u_data["is_arena_combatant"] = false
				units_data.append(u_data)
				if u.faction_id == 0 and u.is_leader:
					player_leader_id = u.unit_id

	var buildings_data := []
	if buildings_container != null:
		for b in buildings_container.get_children():
			if is_instance_valid(b) and not b.is_queued_for_deletion() and b.get("hp") > 0.0:
				buildings_data.append(b.serialize())

	var wildlife_data := []
	if wildlife_container != null:
		for animal in wildlife_container.get_children():
			if is_instance_valid(animal) and not animal.is_queued_for_deletion() and not animal.get("is_dead") and not ArenaRules.is_opponent(animal) and not ShrineRules.is_opponent(animal):
				wildlife_data.append(animal.serialize())

	var saved_factions := factions.duplicate(true)
	for fid in saved_factions.keys():
		var faction: Dictionary = saved_factions[fid]
		faction["camp_position"] = CampaignSave.pack_position(faction["camp_position"])
		var fc: Node = faction_controllers.get(int(fid))
		if is_instance_valid(fc) and fc.has_method("serialize"):
			var fc_state: Dictionary = fc.serialize()
			for k in fc_state.keys():
				faction[k] = fc_state[k]

	var player_ctrl_data: Dictionary = {}
	if is_instance_valid(player_controller) and player_controller.has_method("serialize"):
		player_ctrl_data = player_controller.serialize()
		if saved_factions.has(0):
			saved_factions[0]["blessing_cooldown"] = float(player_ctrl_data.get("blessing_cooldown", 0.0))

	var save_payload := {
		"version": CampaignSave.VERSION,
		"valley_layout_id": valley_layout.id,
		"campaign_seed": campaign_seed,
		"gauntlet_stage": gauntlet_stage,
		"day_length_seconds": GameData.DAY_LENGTH_SECONDS,
		"time_of_day": time_of_day,
		"day_count": day_count,
		"militia_food": _militia_food,
		"warhorn_active": warhorn_active,
		"pending_conquests": _conquest_pending_factions.keys(),
		"bandit_grace_remaining": bandit_grace_remaining,
		"tutorial_step": tutorial_step,
		"tutorial_completed": tutorial_completed,
		"tutorial_skipped": tutorial_skipped,
		"tutorial_harvested": tutorial_harvested,
		"tutorial_harvest_count": tutorial_harvest_count,
		"tutorial_assigned_role": tutorial_assigned_role,
		"tutorial_cleaved": tutorial_cleaved,
		"tutorial_thrown": tutorial_thrown,
		"tutorial_ordered": tutorial_ordered,
		"builder_tip_shown": builder_tip_shown,
		"combat_commands": combat_command_system.serialize() if is_instance_valid(combat_command_system) else {
			"selected_warrior_class": -1, "last_issued_order": GameData.SquadOrder.FOLLOW, "global_fire_at_will": true,
		},
		"player_controller": player_ctrl_data,
		"factions": saved_factions,
		"diplomacy": diplomacy,
		"units": units_data,
		"buildings": buildings_data,
		"wildlife": wildlife_data,
		"wild_bands": WildBands.pack(self),
	}
	if not shrines.sites.is_empty():
		save_payload["shrines"] = shrines.serialize()
		if not shrines.infestation.fronts.is_empty():
			save_payload["infestation"] = shrines.infestation.serialize()
	if is_instance_valid(world_node):
		var cave: Variant = world_node.get("cave_expedition")
		if is_instance_valid(cave):
			var cave_data: Dictionary = cave.serialize()
			if not cave_data.is_empty():
				save_payload["cave_expedition"] = cave_data
		var cavern := opening_cavern()
		if cavern != null:
			var opening_data: Dictionary = cavern.serialize()
			if not opening_data.is_empty():
				save_payload["opening_cavern"] = opening_data
	if player_leader_id > 0:
		save_payload["player_leader_id"] = player_leader_id
	if obsidian_cache_claimed:
		save_payload["obsidian_cache_claimed"] = true
	if not seasonal_deposits_collected.is_empty():
		save_payload["seasonal_deposits_collected"] = seasonal_deposits_collected
	var campaign_ammo: RefCounted = arena_bout.get("campaign_ammo", ammo)
	save_payload["ammunition"] = campaign_ammo.snapshot(projectiles_container)
	save_payload["chieftain_inventory"] = chieftain_inventory.snapshot()
	if not harvest_pieces.pieces.is_empty():
		save_payload["harvest_pieces"] = harvest_pieces.snapshot()
	if not player_resource_nodes.is_empty():
		save_payload["player_resource_nodes"] = player_resource_nodes.duplicate(true)
	if winter_encounter_year >= 0:
		save_payload["winter_encounter_year"] = winter_encounter_year
	if not signature_samples.is_empty():
		save_payload["signature_samples"] = signature_samples
	if not travelling_groups.groups.is_empty():
		save_payload["travelling_groups"] = travelling_groups.serialize()
	if not colony_simulation.colonies.is_empty():
		save_payload["colony_simulation"] = colony_simulation.serialize()
	if is_exhausted:
		save_payload["is_exhausted"] = true
	if hours_awake > 0.0:
		save_payload["hours_awake"] = snappedf(hours_awake, 0.05)
	if last_settled_day > 0:
		save_payload["last_settled_day"] = last_settled_day
	save_payload["festival_state"] = Festivals.snapshot(self)
	save_payload["animal_raid"] = animal_raids.serialize()
	save_payload["nomadic_raid"] = nomadic_raids.serialize()
	var dr_data: Dictionary = daily_report.serialize()
	if not (dr_data.get("latest_report", {}) as Dictionary).is_empty() or not (dr_data.get("events", []) as Array).is_empty():
		save_payload["daily_report"] = dr_data
	if not social_system.records.is_empty():
		save_payload["social_relationships"] = social_system.serialize()
	save_payload["faction_registry"] = faction_registry.serialize()
	if not settlement_registry.sites.is_empty():
		save_payload["settlement_registry"] = settlement_registry.serialize()
	if not vassalage.vassals.is_empty():
		save_payload["vassalage"] = vassalage.serialize()
	if migration_system.last_founding_day > -10:
		save_payload["migration_system"] = migration_system.serialize()
	if not world_history.entries.is_empty():
		save_payload["world_history"] = world_history.serialize()
	if weather_system != null:
		save_payload["weather"] = weather_system.serialize()
	if victory_achieved_once:
		save_payload["victory_achieved_once"] = true
	_refresh_map_sight()
	var exploration := map_exploration.serialize()
	if not exploration.is_empty():
		save_payload["map_exploration"] = exploration

	if "--earthroot-hunt-review" in OS.get_cmdline_user_args() and has_meta("earthroot_hunt_review"):
		var hunt_packet:Dictionary=get_meta("earthroot_hunt_review").snapshot()
		if hunt_packet.is_empty():
			push_log("Hunt review cargo snapshot invalid; save refused.","danger")
			return false
		save_payload["earthroot_hunt_review"]=hunt_packet
	if has_meta("earthroot_raid_loot"):
		if "--earthroot-raid-loot-review" not in OS.get_cmdline_user_args():return false
		save_payload["earthroot_raid_loot"]=load("res://scripts/core/raid_loot_review.gd").snapshot(self)
	if has_meta("earthroot_polity_review"):
		if "--earthroot-polity-review" not in OS.get_cmdline_user_args():return false
		save_payload["earthroot_polity_review"]=load("res://scripts/core/earthroot_polity_review.gd").snapshot(self)
	if not CampaignStorage.write_snapshot(path, save_payload):
		push_log("Failed to save game to %s" % path, "danger")
		return false
	push_log("Campaign saved (Day %d)." % day_count, "success")
	return true


func read_campaign_save(path: String = CAMPAIGN_SAVE_PATH) -> Dictionary:
	return CampaignStorage.read_snapshot(path)


func load_game(path: String = CAMPAIGN_SAVE_PATH) -> bool:
	if is_testing_combat():
		push_log("Finish practice before loading.", "warning")
		return false
	if is_custom_battle():
		push_log(CUSTOM_BATTLE_REFUSAL, "warning")
		return false
	if is_instance_valid(raid_parley_cutscene):
		return false
	var result := read_campaign_save(path)
	if result.has("error"):
		push_log(result["error"], "warning" if result.get("missing", false) else "danger")
		return false
	var parsed: Dictionary = result["data"]
	if not is_instance_valid(world_node) or not world_node.has_method("restore_from_save"):
		push_log("The campaign world is unavailable.", "danger")
		return false
	if not _use_campaign_world():
		return false

	var starting_campaign := not game_active or campaign_finished
	if is_instance_valid(arena_intro):
		arena_intro.finish()
	_reset_festival()
	reset_ammo()
	if has_meta("earthroot_raid_loot"):load("res://scripts/core/raid_loot_review.gd").clear(self)
	if has_meta("earthroot_polity_review"):remove_meta("earthroot_polity_review")
	if has_meta("earthroot_husbandry_review"):
		get_meta("earthroot_husbandry_review").clear_world()
		remove_meta("earthroot_husbandry_review")
	if has_meta("earthroot_hunt_review"):
		get_meta("earthroot_hunt_review").clear_world()
		remove_meta("earthroot_hunt_review")
	_apply_campaign_snapshot(parsed)

	world_node.restore_from_save(parsed, starting_campaign)
	if parsed.has("earthroot_raid_loot"):load("res://scripts/core/raid_loot_review.gd").restore(self,parsed.earthroot_raid_loot)
	if parsed.has("earthroot_polity_review"):load("res://scripts/core/earthroot_polity_review.gd").restore(self,parsed.earthroot_polity_review)
	if "--earthroot-hunt-review" in OS.get_cmdline_user_args() and parsed.has("earthroot_hunt_review"):
		var review:RefCounted=preload("res://scripts/core/hunt_review_coordinator.gd").new()
		review.setup(self)
		if not review.restore_snapshot(parsed["earthroot_hunt_review"]):
			push_log("Hunt review cargo restoration failed.","danger")
			return false
		set_meta("earthroot_hunt_review",review)
	harvest_pieces.restore(self, parsed.get("harvest_pieces", []))
	chieftain_inventory.restore(self, parsed.get("chieftain_inventory", {}))
	ammo.restore(self, parsed.get("ammunition", {}))
	if ammo.spears == 0 and is_instance_valid(get_faction_leader(0)):
		get_faction_leader(0).recalculate_stats(false, true)
	if not parsed.has("wild_bands"):
		WildBands.seed_bands(self)
	WildBands.warm_models(self)
	world_node.sync_wild_band_forage()
	FestivalDressing.refresh(self)
	ProgressionRules.seed_existing_milestones(self)
	_refresh_map_sight()
	_start_pipeline_warmup()
	if is_instance_valid(combat_command_system):
		combat_command_system.restore_from_save(parsed.get("combat_commands", {}))

	if starting_campaign:
		game_started.emit()
	campaign_loaded.emit()
	festival_changed.emit()
	_sync_campaign_music(0.8)
	if not _conquest_pending_factions.is_empty():
		is_paused = true
		conquest_triggered.emit(_conquest_pending_factions.keys()[0])
	else:
		nomadic_raids.show_pending(self)
	time_changed.emit(time_of_day, day_count, current_phase)
	resources_changed.emit(0)
	diplomacy_changed.emit()
	religion_changed.emit(0)
	progression_changed.emit(0)
	arena_state_changed.emit()
	push_log("Campaign loaded (Day %d)." % day_count, "success")
	return true


func _apply_campaign_snapshot(parsed: Dictionary) -> void:
	_knockback_rng.randomize()
	campaign_seed = int(parsed.get("campaign_seed", WorldPlacement.LEGACY_SEED))
	gauntlet_stage = int(parsed.get("gauntlet_stage", 1))
	shrines.restore(self, parsed.get("shrines"))
	shrines.infestation.restore(parsed.get("infestation", {}))
	map_exploration.reset(valley_layout.ground_size, parsed.get("map_exploration", {"enabled": true}))
	map_alerts.clear()
	_map_sight_remaining = 0.0
	game_active = true
	is_paused = false
	_combat_music_timer = 0.0
	_pending_explore_music_state = ""
	_pending_explore_music_timer = 0.0
	arena_bout = {}
	arena_cooldown = 0.0
	if is_instance_valid(player_controller):
		player_controller.set_arena_spectate(false)
	_paused_before_conquest = false
	_guide_refresh_remaining = 0.0
	campaign_finished = false
	_conquest_pending_factions.clear()
	for target_id in parsed.get("pending_conquests", []):
		_conquest_pending_factions[int(target_id)] = true
	_revolt_stagger_cd = 0.0
	time_of_day = float(parsed.get("time_of_day", 7.5))
	day_count = int(parsed.get("day_count", 1))
	festival_state = parsed.get("festival_state", Festivals.empty_state())
	festival_state = Festivals.snapshot(self)
	_militia_food = float(parsed.get("militia_food", 0.0))
	current_phase = get_schedule_phase(time_of_day)
	is_exhausted = bool(parsed.get("is_exhausted", false))
	hours_awake = clampf(float(parsed.get("hours_awake", 0.0)), 0.0, 24.0)
	last_settled_day = maxi(0, int(parsed.get("last_settled_day", maxi(0, day_count - 1))))
	daily_report.restore(parsed.get("daily_report", {}))
	activity_registry.clear()
	social_system.restore(parsed.get("social_relationships", {}))
	victory_achieved_once = bool(parsed.get("victory_achieved_once", false))
	warhorn_active = bool(parsed.get("warhorn_active", false))
	bandit_grace_remaining = float(parsed.get("bandit_grace_remaining", 0.0))
	_grace_30s_warned = bandit_grace_remaining <= 30.0
	_grace_ended_announced = bandit_grace_remaining <= 0.0
	tutorial_step = int(parsed.get("tutorial_step", 1))
	tutorial_completed = bool(parsed.get("tutorial_completed", false))
	tutorial_skipped = bool(parsed.get("tutorial_skipped", false))
	tutorial_harvested = bool(parsed.get("tutorial_harvested", false))
	tutorial_harvest_count = int(parsed.get("tutorial_harvest_count", 3 if tutorial_harvested else 0))
	tutorial_assigned_role = bool(parsed.get("tutorial_assigned_role", false))
	tutorial_cleaved = bool(parsed.get("tutorial_cleaved", false))
	tutorial_thrown = bool(parsed.get("tutorial_thrown", false))
	tutorial_ordered = bool(parsed.get("tutorial_ordered", false))
	builder_tip_shown = bool(parsed.get("builder_tip_shown", false))
	obsidian_cache_claimed = bool(parsed.get("obsidian_cache_claimed", false))
	signature_samples = (parsed.get("signature_samples", {}) as Dictionary).duplicate()
	seasonal_deposits_collected = (parsed.get("seasonal_deposits_collected", {}) as Dictionary).duplicate()
	player_resource_nodes = (parsed.get("player_resource_nodes", {}) as Dictionary).duplicate(true)
	winter_encounter_year = int(parsed.get("winter_encounter_year", -1))
	factions = parsed["factions"]
	for fid in factions.keys():
		var fstock: Dictionary = factions[fid].get("stockpile", {})
		for opt_key in CampaignSave.OPTIONAL_STOCKPILE_FIELDS:
			if not fstock.has(opt_key):
				fstock[opt_key] = 0
	diplomacy = parsed["diplomacy"]
	faction_registry.restore(parsed.get("faction_registry"), factions)
	settlement_registry.restore(parsed.get("settlement_registry"), self)
	vassalage.restore(parsed.get("vassalage"))
	migration_system.restore(parsed.get("migration_system"))
	world_history.restore(parsed.get("world_history"))
	weather_system.restore(parsed.get("weather", {}))
	animal_raids.restore(parsed.get("animal_raid", {}), parsed["wildlife"])
	nomadic_raids.restore(parsed.get("nomadic_raid", {}))

	_next_livestock_id = 1
	for animal: Dictionary in parsed["wildlife"]:
		_next_livestock_id = maxi(_next_livestock_id, int(animal.get("livestock_id", 0)) + 1)
	wild_band_units.clear()
	wild_band_rig_requests.clear()
	wild_band_ledger.clear()
	var band_save: Dictionary = parsed.get("wild_bands", {})
	wild_bands = band_save.get("bands", {})
	wild_band_reserves = band_save.get("reserves", {})
	_next_unit_id = 1
	for band: Dictionary in wild_bands.values():
		for member: Dictionary in band["members"]:
			_next_unit_id = maxi(_next_unit_id, int(member["unit_id"]) + 1)
	for unit in parsed["units"]:
		_next_unit_id = maxi(_next_unit_id, int(unit.get("unit_id", 0)) + 1)
	# Personal Barrius is outside the workforce unit array. Reserve his v5 ID
	# before world population allocates transient cave actors.
	var opening_save: Dictionary = parsed.get("opening_cavern", {})
	_next_unit_id = maxi(_next_unit_id, int(opening_save.get("guide_unit_id",0)) + 1)
	if opening_save.get("pen_stage") == "party":
		_next_unit_id = maxi(_next_unit_id, int(opening_save.get("captive_unit_id", 0)) + 1)
	var tg_saved: Dictionary = parsed.get("travelling_groups", {}).get("groups", {})
	for g_key in tg_saved:
		var g_dict: Dictionary = tg_saved[g_key]
		var tribute_mount: Dictionary = g_dict.get("tribute_mount", {})
		_next_livestock_id = maxi(_next_livestock_id, int(tribute_mount.get("livestock_id", 0)) + 1)
		for m in g_dict.get("members", []):
			_next_unit_id = maxi(_next_unit_id, int((m as Dictionary).get("unit_id", 0)) + 1)
			_next_livestock_id = maxi(_next_livestock_id, int((m as Dictionary).get("bonded_mount_id", 0)) + 1)
	var cs_saved: Dictionary = parsed.get("colony_simulation", {})
	for c_key in cs_saved:
		var c_dict: Dictionary = cs_saved[c_key]
		for m in c_dict.get("members", []):
			_next_unit_id = maxi(_next_unit_id, int((m as Dictionary).get("unit_id", 0)) + 1)
			_next_livestock_id = maxi(_next_livestock_id, int((m as Dictionary).get("bonded_mount_id", 0)) + 1)
	var restored_ids := {}
	for unit in parsed["units"]:
		var id := int(unit.get("unit_id", 0))
		if id <= 0 or restored_ids.has(id):
			id = allocate_unit_id()
		unit["unit_id"] = id
		restored_ids[id] = true


func is_chieftain_trial_active() -> bool:
	var status: Dictionary = get_arena_status()
	return status.get("active", false) == true and str(status.get("mode", "")) == "CHIEFTAIN"


func end_campaign() -> void:
	gauntlet_launch_hold = false
	if has_meta("earthroot_raid_loot"):load("res://scripts/core/raid_loot_review.gd").clear(self)
	if has_meta("earthroot_polity_review"):remove_meta("earthroot_polity_review")
	if has_meta("earthroot_husbandry_review"):
		get_meta("earthroot_husbandry_review").clear_world();remove_meta("earthroot_husbandry_review")
	if has_meta("earthroot_hunt_review"):
		get_meta("earthroot_hunt_review").clear_world();remove_meta("earthroot_hunt_review")
	if is_instance_valid(raid_parley_cutscene):
		raid_parley_cutscene.finish()
	if is_instance_valid(arena_intro):
		arena_intro.finish()
	_reset_festival()
	clear_spatial_systems()
	if valley_nav is OverhaulNavigation:
		valley_nav = ValleyNavigation.new()
	valley_layout = Layout.new()
	map_exploration.reset(valley_layout.ground_size)
	map_alerts.clear()
	obsidian_cache_claimed = false
	signature_samples.clear()
	seasonal_deposits_collected.clear()
	chieftain_inventory.clear()
	reset_ammo()
	harvest_pieces.clear()
	player_resource_nodes.clear()
	winter_encounter_year = -1
	campaign_seed = WorldPlacement.LEGACY_SEED
	shrines.reset()
	travelling_groups.reset()
	animal_raids.reset()
	nomadic_raids.reset()
	colony_simulation.reset()
	is_exhausted = false
	hours_awake = 0.0
	last_settled_day = 0
	daily_report.reset()
	activity_registry.clear()
	social_system.clear()
	faction_registry.reset()
	settlement_registry.reset()
	vassalage.reset()
	migration_system.reset()
	world_history.reset()
	weather_system.reset()
	victory_achieved_once = false
	_map_sight_remaining = 0.0
	game_active = false
	is_paused = false
	campaign_finished = false
	warhorn_active = false
	_combat_music_timer = 0.0
	_pending_explore_music_state = ""
	_pending_explore_music_timer = 0.0
	arena_bout = {}
	gauntlet_stage = 1
	arena_cooldown = 0.0
	var sm: Node = _get_sound_manager()
	if sm != null:
		sm.stop_voices()
		sm.set_music_state("TITLE", 0.4)
	factions.clear()
	diplomacy.clear()
	faction_controllers.clear()
	_conquest_pending_factions.clear()
	wild_bands.clear()
	wild_band_reserves.clear()
	wild_band_units.clear()
	wild_band_rig_requests.clear()
	wild_band_ledger.clear()
	session_kind = SESSION_CAMPAIGN
	custom_battle = {}
	tutorial_skipped = false
	bandit_grace_remaining = 0.0
	time_of_day = 7.5
	day_count = 1
	current_phase = GameData.SchedulePhase.DAY_WORK
	world_node = null
	units_container = null
	buildings_container = null
	resources_container = null
	wildlife_container = null
	projectiles_container = null
	_guest_unit = null
	combat_command_system = null
	player_controller = null
	hud_controller = null
