extends Node3D

const Calendar = preload("res://scripts/core/daily_cycle.gd")
const Weather = preload("res://scripts/core/weather_system.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const Wildlife = preload("res://scripts/entities/wildlife_entity.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const Terrain = preload("res://scripts/core/overhaul_chunked_terrain.gd")
const Appearance = preload("res://scripts/core/overhaul_terrain_appearance.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const RegionalWildlife = preload("res://scripts/core/regional_wildlife_catalog.gd")
const Sites = preload("res://scripts/systems/world_sites.gd")
const RegionalDressing = preload("res://scripts/systems/regional_dressing.gd")
const FordBed = preload("res://scripts/core/ford_bed.gd")
const DistanceRingRules = preload("res://scripts/core/distance_ring_rules.gd")
const SettlementProps = preload("res://scripts/systems/settlement_props.gd")
const CaveExpedition = preload("res://scripts/systems/cave_expedition.gd")
const OpeningCavern = preload("res://scripts/systems/opening_cavern.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
const RIG_SCRIPT := "res://scripts/entities/crag_born_trial.gd"

enum LightPhase { DAWN, DAY, DUSK, NIGHT }

var _sun_light: DirectionalLight3D = null
var _world_env: WorldEnvironment = null
var _surface_environment: Environment
var _cave_environment: Environment
var _cave_lighting_active := false
var _sky_mat: ProceduralSkyMaterial = null
var _rain_particles: GPUParticles3D = null
var _flight_wind_particles: GPUParticles3D
var _weather_blend: float = 0.0
var _last_weather_type: int = -1
var _psx_layer: CanvasLayer = null
var _psx_rect: ColorRect = null
var _brightness_mult: float = 1.25
var _terrain: Terrain
var _terrain_material: ShaderMaterial
var _appearance: Appearance
var _world_sites: Sites
var _regional_dressing: RegionalDressing
var _resource_seed := -1
var _resource_rng := RandomNumberGenerator.new()
var _resource_models: Dictionary = {}
## Seeded resource node templates: the visual plus its solid body and the tribe's stake.
var _seeded_models: Dictionary = {}
## Streamed solid footprints of the regional dressing, built with the terrain.
var _solid_props: SolidProps
var _light_phase := -1
var freeze_daylight := false
var _obsidian_cache: Node3D
var _obsidian_cache_prompt: Label3D
var _season := -1
var _seasonal_props: Dictionary = {}
var _seasonal_deposits: Dictionary = {}
var _signature_deposits: Dictionary = {}
## Live player gathering nodes by stable id, and the respawn check clock.
var _player_nodes: Dictionary = {}
var _player_node_refresh := 0.0
var cave_expedition: Node
var opening_cavern: Node


func _ready() -> void:
	GameState.world_node = self
	_setup_containers()
	cave_expedition = CaveExpedition.new()
	cave_expedition.name = "CaveExpedition"
	add_child(cave_expedition)
	opening_cavern = OpeningCavern.new()
	opening_cavern.name = "OpeningCavern"
	add_child(opening_cavern)
	_setup_environment()
	_setup_psx_post_process()
	Preferences.changed.connect(_apply_visual_preferences)
	_apply_visual_preferences()


func _exit_tree() -> void:
	for model: Node3D in _resource_models.values():
		model.free()
	_resource_models.clear()


func _apply_visual_preferences() -> void:
	_psx_layer.visible = bool(Preferences.get_value("psx"))
	GameState.psx_jitter_enabled = _psx_layer.visible
	set_brightness_multiplier(float(Preferences.get_value("brightness")))


func toggle_psx_filter() -> bool:
	if _psx_layer != null:
		_psx_layer.visible = not _psx_layer.visible
		GameState.psx_jitter_enabled = _psx_layer.visible
		return _psx_layer.visible
	return false


func is_psx_filter_enabled() -> bool:
	return _psx_layer != null and _psx_layer.visible


func set_brightness_multiplier(mult: float) -> void:
	_brightness_mult = clampf(mult, 0.85, 1.85)
	if _psx_rect != null and _psx_rect.material is ShaderMaterial:
		(_psx_rect.material as ShaderMaterial).set_shader_parameter("brightness_boost", _brightness_mult)
	if _surface_environment != null:
		_surface_environment.ambient_light_energy = 0.68 * (_brightness_mult / 1.25)


func get_brightness_multiplier() -> float:
	return _brightness_mult


func set_cave_lighting(active: bool) -> void:
	_cave_lighting_active = active
	if _world_env != null:
		_world_env.environment = _cave_environment if active else _surface_environment
	if _sun_light != null:
		_sun_light.visible = not active
	if active and _rain_particles != null:
		_rain_particles.emitting = false
	if active and _flight_wind_particles != null:
		_flight_wind_particles.emitting = false
		_flight_wind_particles.amount_ratio = 0.0


func _setup_psx_post_process() -> void:
	_psx_layer = CanvasLayer.new()
	_psx_layer.name = "PSXPostLayer"
	_psx_layer.layer = 1
	add_child(_psx_layer)

	_psx_rect = ColorRect.new()
	_psx_rect.name = "PSXFilterRect"
	_psx_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_psx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := load("res://scripts/shaders/psx_diablo_post.gdshader") as Shader
	if shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("brightness_boost", _brightness_mult)
		_psx_rect.material = mat
	_psx_layer.add_child(_psx_rect)


func _setup_containers() -> void:
	var c_names := ["Units", "Buildings", "Resources", "Wildlife", "Projectiles", "Factions"]
	for cname in c_names:
		var node := Node3D.new()
		node.name = cname
		add_child(node)

	GameState.units_container = get_node("Units")
	GameState.buildings_container = get_node("Buildings")
	GameState.resources_container = get_node("Resources")
	GameState.wildlife_container = get_node("Wildlife")
	GameState.projectiles_container = get_node("Projectiles")


func _setup_environment() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	# The procedural gradient supplies broad ambient light and reflections.
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.24, 0.28, 0.36)
	_sky_mat.sky_horizon_color = Color(0.50, 0.44, 0.38)
	_sky_mat.ground_bottom_color = Color(0.18, 0.16, 0.14)
	sky.sky_material = _sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.68
	env.fog_enabled = true
	env.fog_light_color = Color(0.36, 0.32, 0.28)
	env.fog_density = 0.0032
	env.glow_enabled = false
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18
	_surface_environment = env
	_world_env.environment = env
	add_child(_world_env)
	_cave_environment = Environment.new()
	_cave_environment.background_mode = Environment.BG_COLOR
	_cave_environment.background_color = Color("07090c")
	_cave_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_cave_environment.ambient_light_color = Color("52606a")
	_cave_environment.ambient_light_energy = 0.095
	_cave_environment.fog_enabled = false
	_cave_environment.glow_enabled = false

	_sun_light = DirectionalLight3D.new()
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun_light.directional_shadow_max_distance = 70.0
	_sun_light.directional_shadow_fade_start = 0.78
	_sun_light.light_energy = 1.42
	_sun_light.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	add_child(_sun_light)
	_setup_rain_particles()
	_setup_flight_wind_particles()


func _setup_rain_particles() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "RainParticles"
	_rain_particles.amount = 180
	_rain_particles.lifetime = 0.72
	_rain_particles.emitting = false
	_rain_particles.visibility_aabb = AABB(Vector3(-22.0, -14.0, -22.0), Vector3(44.0, 28.0, 44.0))
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(16.0, 1.5, 16.0)
	pmat.direction = Vector3(0.10, -1.0, 0.05)
	pmat.spread = 3.5
	pmat.initial_velocity_min = 24.0
	pmat.initial_velocity_max = 31.0
	pmat.gravity = Vector3(0.0, -9.8, 0.0)
	_rain_particles.process_material = pmat
	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.62, 0.025)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.76, 0.84, 0.92, 0.42)
	drop.material = dmat
	_rain_particles.draw_pass_1 = drop
	add_child(_rain_particles)


func _setup_flight_wind_particles() -> void:
	var particles := GPUParticles3D.new()
	particles.name = "FlightWindParticles"
	particles.amount = 90
	particles.amount_ratio = 0.0
	particles.lifetime = 0.55
	particles.emitting = false
	particles.visibility_aabb = AABB(Vector3(-26, -18, -26), Vector3(52, 36, 52))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(8.0, 4.0, 8.0)
	process.gravity = Vector3.ZERO
	process.spread = 6.0
	process.color = Color(0.85, 0.91, 0.97, 0.26)
	process.scale_min = 0.6
	process.scale_max = 1.35
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.24, Color.WHITE)
	fade.add_point(0.62, Color.WHITE)
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	particles.process_material = process

	var streak := BoxMesh.new()
	streak.size = Vector3(0.017, 0.68, 0.017)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	streak.material = material
	particles.draw_pass_1 = streak
	_flight_wind_particles = particles
	add_child(particles)


func _update_flight_wind_particles(camera_at: Vector3) -> void:
	var player: Node = GameState.player_controller
	if _cave_lighting_active:
		_flight_wind_particles.emitting = false
		_flight_wind_particles.amount_ratio = 0.0
		return
	var flow: Vector3 = player.flight_airflow() if is_instance_valid(player) else Vector3.ZERO
	_flight_wind_particles.emitting = not flow.is_zero_approx()
	if not _flight_wind_particles.emitting:
		return
	var direction := flow.normalized()
	var strength := flow.length()
	var motion := 0.5 if Preferences.get_value("reduced_motion") == true else 1.0
	_flight_wind_particles.global_position = camera_at - direction * 5.0
	_flight_wind_particles.amount_ratio = lerpf(0.28, 1.0, strength) * motion
	var process: ParticleProcessMaterial = _flight_wind_particles.process_material
	process.direction = direction
	process.initial_velocity_min = lerpf(10.0, 19.0, strength) * motion
	process.initial_velocity_max = lerpf(15.0, 27.0, strength) * motion


func _update_weather_visuals(camera_at: Vector3, delta: float) -> void:
	var target_rain: float = 0.0
	var wtype: int = 0
	if GameState.game_active and GameState.weather_system != null:
		wtype = int(GameState.weather_system.weather_type)
		target_rain = float(GameState.weather_system.rain_intensity)
	_weather_blend = lerpf(_weather_blend, target_rain, clampf(delta * 2.2, 0.0, 1.0))
	if _rain_particles != null:
		var reduced: bool = Preferences.get_value("reduced_motion") == true
		_rain_particles.global_position = camera_at + Vector3(0.0, 14.0, 0.0)
		_rain_particles.emitting = GameState.game_active and target_rain > 0.05 and not _cave_lighting_active
		_rain_particles.amount_ratio = clampf((0.45 if reduced else 1.0) * maxf(target_rain, _weather_blend), 0.1, 1.0)
	if SoundManager != null and SoundManager.has_method("set_rain_intensity"):
		SoundManager.set_rain_intensity(_weather_blend if (GameState.game_active and not GameState.is_paused and not _cave_lighting_active) else 0.0)
	if wtype != _last_weather_type:
		_last_weather_type = wtype
		_light_phase = -1 # Refresh sky/sun tint smoothly for new weather band


func _process(delta: float) -> void:
	if is_instance_valid(_terrain):
		var leader := GameState.get_faction_leader(0) as Node3D
		var focus := leader.global_position if leader != null else GameState.valley_layout.camp_position(0)
		var camera := get_viewport().get_camera_3d()
		var camera_at := camera.global_position if camera != null else focus
		var interior: Node = GameState.active_interior()
		if interior != null and interior.is_active():
			focus = interior.map_focus()
			camera_at = focus
		_terrain.stream(camera_at, focus)
		focus_solid_props(Vector3.INF if interior != null and interior.is_active() else (leader.global_position if leader != null else Vector3.INF))
		if not _cave_lighting_active:
			_appearance.apply_haze(_world_env.environment, Vector2(camera_at.x, camera_at.z), delta)
		_update_weather_visuals(camera_at, delta)
		_update_flight_wind_particles(camera_at)
		if not _cave_lighting_active and _world_env != null and _world_env.environment != null and _weather_blend > 0.02:
			_world_env.environment.fog_density = lerpf(_world_env.environment.fog_density, 0.0068, _weather_blend * 0.45)
		if GameState.game_active:
			_refresh_season()
			_refresh_player_nodes(delta)
			_regional_dressing.update_ambience(GameState.valley_layout, focus, delta)
			var season := GameState.get_season_index()
			_regional_dressing.ambience.update_season(season,
				GameState.weather_system.weather_type == Weather.WeatherType.STORM,
				floori(float(GameState.day_count - 1) / Calendar.DAYS_PER_YEAR), delta)
	if freeze_daylight or _sun_light == null or _sky_mat == null:
		return
	var t := GameState.time_of_day
	var sun_angle := ((t - 6.0) / 24.0) * 360.0
	_sun_light.rotation_degrees = Vector3(
		-clampf(sin(deg_to_rad(sun_angle)) * 65.0 + 18.0, 12.0, 80.0), sun_angle * 0.45, 0.0
	)

	var phase := LightPhase.NIGHT
	if t >= 6.0 and t < 8.5:
		phase = LightPhase.DAWN
	elif t >= 8.5 and t < 17.5:
		phase = LightPhase.DAY
	elif t >= 17.5 and t < 20.5:
		phase = LightPhase.DUSK
	if phase == _light_phase:
		return
	_light_phase = phase

	match phase:
		LightPhase.DAWN:
			_sun_light.light_color = Color(1.0, 0.72, 0.52)
			_sun_light.light_energy = 1.10
			_sky_mat.sky_top_color = Color(0.24, 0.24, 0.34)
			_sky_mat.sky_horizon_color = Color(0.62, 0.40, 0.30)
		LightPhase.DAY:
			_sun_light.light_color = Color(0.98, 0.92, 0.80)
			_sun_light.light_energy = 1.42
			_sky_mat.sky_top_color = Color(0.25, 0.34, 0.44)
			_sky_mat.sky_horizon_color = Color(0.54, 0.50, 0.44)
		LightPhase.DUSK:
			_sun_light.light_color = Color(1.0, 0.54, 0.32)
			_sun_light.light_energy = 0.95
			_sky_mat.sky_top_color = Color(0.20, 0.16, 0.28)
			_sky_mat.sky_horizon_color = Color(0.64, 0.32, 0.20)
		LightPhase.NIGHT:
			_sun_light.light_color = Color(0.52, 0.62, 0.88)
			_sun_light.light_energy = 0.58
			_sky_mat.sky_top_color = Color(0.08, 0.10, 0.18)
			_sky_mat.sky_horizon_color = Color(0.18, 0.20, 0.30)
	if GameState.weather_system != null and int(GameState.weather_system.weather_type) > 0:
		var ov := 0.35 if int(GameState.weather_system.weather_type) == 1 else (0.58 if int(GameState.weather_system.weather_type) == 2 else 0.76)
		_sun_light.light_color = _sun_light.light_color.lerp(Color(0.68, 0.74, 0.82), ov)
		_sun_light.light_energy *= (1.0 - ov * 0.42)
		_sky_mat.sky_top_color = _sky_mat.sky_top_color.lerp(Color(0.24, 0.28, 0.33), ov)
		_sky_mat.sky_horizon_color = _sky_mat.sky_horizon_color.lerp(Color(0.42, 0.46, 0.50), ov)


func _ensure_terrain(focus: Vector3) -> void:
	if not is_instance_valid(_terrain):
		var layout := GameState.valley_layout
		var geography := Node3D.new()
		geography.name = "Terrain"
		add_child(geography)
		_appearance = Appearance.new(layout.source, RegionalDressing.has_visuals())
		_terrain = Terrain.new()
		_terrain.name = "Chunks"
		geography.add_child(_terrain)
		var ford_beds := FordBed.beds(layout)
		_terrain_material = _appearance.surface(MeshFactory.get_gritty_texture("ground"), layout, ford_beds)
		_terrain.start(layout.heightfield, _terrain_material)
		_appearance.add_water(geography)
		_add_riverbank_reeds(geography, layout)
		_add_landmarks(geography, layout)
		_world_sites = Sites.new()
		_world_sites.name = "WorldSites"
		geography.add_child(_world_sites)
		_world_sites.build_landmarks(layout)
		_regional_dressing = RegionalDressing.new()
		_regional_dressing.name = "RegionalDressing"
		geography.add_child(_regional_dressing)
		_regional_dressing.build(layout, GameState.valley_nav, ford_beds)
		_solid_props = SolidProps.new()
		_solid_props.name = "SolidProps"
		geography.add_child(_solid_props)
		_solid_props.set_records(_regional_dressing.solids)
	_terrain.prepare_spawn_floor(focus)


func _add_landmarks(terrain: Node3D, layout: Layout) -> void:
	_obsidian_cache = null
	_obsidian_cache_prompt = null
	if layout.obsidian_cache_position == null:
		return
	var landmarks := Node3D.new()
	landmarks.name = "Landmarks"
	terrain.add_child(landmarks)
	for point in layout.antler_beacon_positions:
		var beacon := StaticBody3D.new()
		beacon.name = "AntlerBeacon"
		beacon.position = point
		beacon.rotation.y = layout.river_frame(point).basis.get_euler().y
		beacon.set_meta("navigation_radius", Layout.ANTLER_BEACON_RADIUS)
		beacon.collision_mask = 0
		var base := CylinderShape3D.new()
		base.radius = Layout.ANTLER_BEACON_RADIUS
		base.height = 1.6
		var collider := CollisionShape3D.new()
		collider.shape = base
		collider.position.y = base.height * 0.5
		beacon.add_child(collider)
		var beacon_model := MeshFactory.build_environment_mesh("antler_beacon")
		if beacon_model == null:
			beacon_model = MeshFactory.build_resource_node_mesh("STONE")
		beacon.add_child(beacon_model)
		landmarks.add_child(beacon, true)

	_obsidian_cache = Node3D.new()
	_obsidian_cache.name = "ObsidianCache"
	_obsidian_cache.position = layout.obsidian_cache_position
	_obsidian_cache.rotation_degrees.y = -30.0
	var cache_model := MeshFactory.build_environment_mesh("landmark_obsidian_cache")
	if cache_model == null:
		cache_model = MeshFactory.build_environment_mesh("obsidian_cache")
	if cache_model == null:
		cache_model = MeshFactory.build_resource_node_mesh("FLINT")
	_obsidian_cache.add_child(cache_model)
	_obsidian_cache_prompt = Label3D.new()
	_obsidian_cache_prompt.name = "Prompt"
	_obsidian_cache_prompt.text = "[E] Open Obsidian Cache"
	_obsidian_cache_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_obsidian_cache_prompt.font_size = 32
	_obsidian_cache_prompt.outline_size = 6
	_obsidian_cache_prompt.pixel_size = 0.009
	_obsidian_cache_prompt.position.y = 0.95
	_obsidian_cache_prompt.hide()
	_obsidian_cache.add_child(_obsidian_cache_prompt)
	landmarks.add_child(_obsidian_cache)


func _add_riverbank_reeds(terrain: Node3D, layout: Layout) -> void:
	var template := MeshFactory.build_environment_mesh("riverbank_reeds")
	if template == null:
		return
	var beds := Node3D.new()
	beds.name = "RiverbankReeds"
	terrain.add_child(beds)
	var rng := RandomNumberGenerator.new()
	rng.seed = layout.source.height_seed
	for ford in layout.river_crossings():
		var distance := float(ford["distance"]) - layout.river_length * 0.5 + float(ford["half_width"]) + 16.0
		for patch_index in range(3):
			var at := layout.river_point(distance + patch_index * 8.0)
			var across := layout.river_frame(at).basis.x
			for side in [-1.0, 1.0]:
				var point: Vector3 = at + across * side * (layout.river_width * 0.5 + rng.randf_range(-0.3, 0.8))
				var patch := template.duplicate(0) as Node3D
				patch.position = layout.heightfield.ground(point)
				patch.rotation.y = rng.randf_range(0.0, TAU)
				patch.scale = Vector3.ONE * rng.randf_range(0.75, 1.25)
				beds.add_child(patch)
	template.free()


func sync_obsidian_cache() -> void:
	if is_instance_valid(_obsidian_cache):
		_obsidian_cache.visible = not GameState.obsidian_cache_claimed
		_obsidian_cache_prompt.hide()


func set_obsidian_cache_prompt(show_prompt: bool) -> void:
	if is_instance_valid(_obsidian_cache_prompt) and _obsidian_cache_prompt.visible != show_prompt:
		_obsidian_cache_prompt.visible = show_prompt


func update_signature_prompts(leader: Node3D) -> void:
	var interact_key: String = Preferences.keybind_text("interact")
	for id: String in _seasonal_deposits:
		var landmark: Node3D = _seasonal_deposits[id]
		if not is_instance_valid(landmark):
			continue
		var prompt := landmark.get_node_or_null("Prompt") as Label3D
		if prompt == null:
			continue
		var gather_text := "[%s] Gather %s" % [interact_key, Seasonal.DEPOSITS[id][0]]
		if prompt.text != gather_text:
			prompt.text = gather_text
		prompt.visible = is_instance_valid(leader) and Seasonal.active(id, GameState.get_season_index(),
			GameState.seasonal_deposits_collected) and leader.global_position.distance_squared_to(landmark.global_position) < Layout.SCAN_RANGE_HARVEST ** 2
	for resource: String in _signature_deposits:
		var deposit: Node3D = _signature_deposits[resource]
		if not is_instance_valid(deposit):
			continue
		var prompt := deposit.get_node_or_null("Prompt") as Label3D
		if prompt == null:
			continue
		var collect_text := "[%s] Collect %s" % [interact_key, GameData.resource_label(resource)]
		if prompt.text != collect_text:
			prompt.text = collect_text
		prompt.visible = is_instance_valid(leader) and not GameState.signature_samples.has(resource) \
			and leader.global_position.distance_squared_to(deposit.global_position) < Layout.SCAN_RANGE_HARVEST ** 2


func populate_new_world() -> void:
	if is_instance_valid(cave_expedition):
		cave_expedition.reset()
	if is_instance_valid(opening_cavern):
		opening_cavern.reset()
	_ensure_terrain(GameState.valley_layout.camp_position(0))
	_world_sites.build_shrines(GameState)
	sync_obsidian_cache()
	if is_instance_valid(GameState.player_controller):
		GameState.player_controller.attach_leader(null)
	_clear_dynamic_world()
	load(RIG_SCRIPT).warm_gear()
	_create_faction_controllers()
	_spawn_resources_and_caves()
	_spawn_wildlife()
	_spawn_player_awakening()
	_spawn_rival_colonies()
	GameState.rebuild_spatial_systems()


func _clear_containers(containers: Array) -> void:
	for container in containers:
		if container != null:
			for c in container.get_children():
				container.remove_child(c)
				c.queue_free()


func _clear_dynamic_world() -> void:
	CombatVFX.clear_combat_cues(self)
	_signature_deposits.clear()
	_seasonal_deposits.clear()
	_seasonal_props.clear()
	_player_nodes.clear()
	SolidProps.clear_node_obstacles()
	_season = -1
	_clear_containers([
		GameState.units_container,
		GameState.buildings_container,
		GameState.resources_container,
		GameState.wildlife_container,
		GameState.projectiles_container,
		get_node_or_null("Factions"),
	])
	GameState.faction_controllers.clear()
	GameState.clear_spatial_systems()


func _create_faction_controllers() -> void:
	var fc_script := load("res://scripts/systems/faction_controller.gd")
	var f_node := get_node("Factions")
	var fids: Array[int] = [0, 1, 2, 3, 4, 5, 6]
	for raw_fid in GameState.factions.keys():
		var fid_i: int = int(raw_fid)
		if fid_i >= 0 and not fids.has(fid_i):
			fids.append(fid_i)
	fids.sort()
	for fid in fids:
		var fc := Node.new()
		fc.name = "Faction_%d" % fid
		fc.set_script(fc_script)
		f_node.add_child(fc)
		fc.setup(fid)
		GameState.faction_controllers[fid] = fc


func _spawn_resources_and_caves() -> void:
	var layout := GameState.valley_layout
	_resource_seed = GameState.campaign_seed
	_resource_rng.seed = layout.source.height_seed
	# The opening economy uses the established deposits and haul distances at all five settlements.
	_spawn_resource_cluster(layout.camp_position(0), 14.0, 28.0, [6, 4, 3, 5], "", true)
	_spawn_resource_cluster(layout.camp_position(1), 24.0, 40.0, [6, 6, 4, 4], "", true)
	_spawn_resource_cluster(layout.camp_position(2), 24.0, 40.0, [8, 4, 4, 5], "", true)
	_spawn_resource_cluster(layout.camp_position(3), 24.0, 40.0, [8, 4, 3, 5], "", true)
	_spawn_resource_cluster(layout.camp_position(4), 24.0, 40.0, [6, 5, 3, 6], "", true)

	if _resource_seed != Placement.LEGACY_SEED:
		_resource_rng.seed = Placement.seeded_rng(_resource_seed, "resources").seed

	for region in layout.source.regions:
		var at := layout.at(region["at"])
		var counts: Array = [6, 3, 2, 2] if _resource_seed == Placement.LEGACY_SEED else Placement.RESOURCE_COUNTS[region["id"]]
		var region_id: String = "" if _resource_seed == Placement.LEGACY_SEED else region["id"]
		_spawn_resource_cluster(at, 80.0, 250.0, counts, region_id)
	for site in layout.source.points_of_interest:
		if site["kind"] == "resource":
			var region_id: String = "" if _resource_seed == Placement.LEGACY_SEED else site["region"]
			_spawn_resource_cluster(layout.at(site["at"]), 9.0, 22.0, [1, 1, 1, 1], region_id)
	for site in layout.source.landmarks:
		if site["kind"] == "cave":
			_world_sites.spawn_cave(site, layout, GameState.resources_container)
	_spawn_signature_deposits(layout)
	_spawn_seasonal_sites(layout)
	place_player_nodes()
	_season = -1


func _seasonal_anchor(layout: Layout, region_id: String, offset: float = 0.0) -> Vector3:
	var region: Dictionary = layout.source.item_by_id(layout.source.regions, region_id)
	var anchor: Vector2 = region["at"]
	for site: Dictionary in layout.source.outposts:
		if site["region"] == region_id:
			anchor = site["at"]
			break
	return _signature_ground(layout, anchor + Vector2(offset, 0.0), region_id)


func _spawn_seasonal_sites(layout: Layout) -> void:
	var index := 0
	for id: String in Seasonal.DEPOSITS:
		var data: Array = Seasonal.DEPOSITS[id]
		var position := _seasonal_anchor(layout, data[2], -24.0 - float(index) * 4.0)
		index += 1
		if position == Vector3.INF:
			continue
		var landmark := Seasonal.model(id)
		landmark.name = id
		landmark.position = position
		landmark.set_meta("node_type", "SEASONAL_DEPOSIT")
		landmark.set_meta("deposit_id", id)
		var label := Label3D.new()
		label.name = "Prompt"
		label.position.y = 1.55
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 26
		label.outline_size = 6
		label.pixel_size = 0.009
		label.text = "[%s] Gather %s" % [Preferences.keybind_text("interact"), data[0]]
		label.hide()
		landmark.add_child(label)
		GameState.resources_container.add_child(landmark)
		_seasonal_deposits[id] = landmark
	for entry: Array in [["blossom_thicket", "forest", 0], ["leaf_drift_line", "forest", 2],
			["snow_drifts", "peaks", 3], ["snow_drifts", "ridge", 3]]:
		var position := _seasonal_anchor(layout, entry[1], 26.0)
		if position == Vector3.INF:
			continue
		var prop := Seasonal.model(entry[0])
		prop.position = position
		prop.set_meta("season", entry[2])
		prop.set_meta("node_type", "SEASONAL_SCENERY")
		prop.hide()
		GameState.resources_container.add_child(prop)
		_seasonal_props[prop.get_instance_id()] = prop


func _refresh_season() -> void:
	var next := GameState.get_season_index()
	if next == _season:
		return
	_season = next
	if _terrain_material != null:
		_terrain_material.set_shader_parameter("winter_snow_enabled", next == 3)
	for node: Node3D in GameState.resources_container.get_children():
		Seasonal.swap_resource(node, next)
	for node in player_nodes():
		PlayerGathering.sync_season(node, next)
	for prop: Node3D in _seasonal_props.values():
		prop.visible = next == int(prop.get_meta("season"))
	if next == 3:
		_spawn_winter_encounters()


func refresh_settlement_props_around(changed_building: Node3D) -> void:
	if not is_instance_valid(changed_building) or GameState.buildings_container == null:
		return
	var changed_radius := 0.0
	if changed_building.has_method("_nav_footprint_radius"):
		changed_radius = float(changed_building.call("_nav_footprint_radius"))
	for candidate: Node in GameState.buildings_container.get_children():
		if not is_instance_valid(candidate) or not candidate.has_method("refresh_settlement_props"):
			continue
		if candidate.get("is_constructed") != true or candidate.get("is_destroyed") == true:
			continue
		var other := candidate as Node3D
		if other == null:
			continue
		var other_type: String = str(other.get("building_type"))
		var between := other.global_position - changed_building.global_position
		between.y = 0.0
		if other != changed_building:
			var refresh_radius: float = SettlementProps.max_slot_radius(other_type) + changed_radius + 6.0
			if between.length() > refresh_radius:
				continue
		other.call("refresh_settlement_props")


func refresh_all_settlement_props() -> void:
	if GameState.buildings_container == null:
		return
	for candidate: Node in GameState.buildings_container.get_children():
		if candidate.has_method("refresh_settlement_props") and candidate.get("is_constructed") == true \
			and candidate.get("is_destroyed") != true:
			candidate.call("refresh_settlement_props")


func _spawn_winter_encounters() -> void:
	var year := floori(float(GameState.day_count - 1) / Calendar.DAYS_PER_YEAR)
	if GameState.winter_encounter_year >= year:
		return
	var positions: Array[Vector3] = []
	for region: String in Seasonal.WINTER_REGIONS:
		var position := _seasonal_anchor(GameState.valley_layout, region, 56.0)
		if position == Vector3.INF:
			return
		positions.append(position)
	GameState.winter_encounter_year = year
	for i in Seasonal.WINTER_TYPES.size():
		var species: String = Seasonal.WINTER_TYPES[i]
		var existing := GameState.wildlife_container.get_children().any(
			func(animal: Node) -> bool: return not animal.is_dead and animal.animal_type == species)
		if existing:
			continue
		var animal := _spawn_animal(species, positions[i])
		if i == 0:
			GameState.weather_system.promote_rare_alpha(animal)


func _spawn_signature_deposits(layout: Layout) -> void:
	for resource: String in GameData.SIGNATURE_RESOURCES:
		var definition: Dictionary = GameData.SIGNATURE_RESOURCES[resource]
		var region: Dictionary = layout.source.item_by_id(layout.source.regions, definition["region"])
		var anchor: Vector2 = region["at"]
		for site in layout.source.outposts:
			if site["region"] == region["id"]:
				anchor = site["at"]
				break
		var point := _signature_ground(layout, anchor, str(region["id"]))
		if point == Vector3.INF:
			push_warning("No dry signature deposit site in " + str(region["name"]))
			continue
		var deposit := MeshFactory.build_environment_mesh("resource_" + resource)
		if deposit == null:
			deposit = MeshFactory.build_resource_node_mesh(str(definition["model"]))
		deposit.position = point
		deposit.set_meta("node_type", "SIGNATURE_DEPOSIT")
		deposit.set_meta("signature_resource", resource)
		var prompt := Label3D.new()
		prompt.name = "Prompt"
		prompt.text = "[E] Collect %s" % GameData.resource_label(resource)
		prompt.position.y = 2.15
		prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		prompt.font_size = 28
		prompt.outline_size = 6
		prompt.pixel_size = 0.009
		prompt.hide()
		deposit.add_child(prompt)
		GameState.resources_container.add_child(deposit)
		_signature_deposits[resource] = deposit


func _signature_ground(layout: Layout, anchor: Vector2, region: String) -> Vector3:
	var nav := GameState.get_overhaul_navigation()
	for radius: float in [18.0, 34.0, 60.0, 100.0]:
		for sector in range(16):
			var xz := anchor + Vector2.from_angle(float(sector) * TAU / 16.0) * radius
			if layout.source.region_at(xz) != region:
				continue
			var point := layout.at(xz)
			if (nav.terrain_flags(nav.world_to_cell(point)) & (Walkability.BLOCKING | Walkability.SHALLOWS)) == 0:
				return point
	return Vector3.INF


func _spawn_resource_cluster(center: Vector3, min_r: float, max_r: float, counts: Array, region: String = "", opening: bool = false) -> void:
	var types := ["TREE", "STONE", "FLINT", "BERRY_BUSH"]
	for type in range(types.size()):
		for i in range(counts[type]):
			var point := _dry_spawn_point(center, min_r, max_r) if opening or _resource_seed == Placement.LEGACY_SEED else Placement.dry_point(
				GameState.valley_nav, GameState.valley_layout, center, min_r, max_r, _resource_rng, region)
			if point != Vector3.INF:
				_spawn_resource_node(types[type], point)


func _dry_spawn_point(center: Vector3, min_r: float, max_r: float) -> Vector3:
	var nav := GameState.get_overhaul_navigation()
	for attempt in range(16):
		var angle := _resource_rng.randf_range(0.0, TAU)
		var distance := _resource_rng.randf_range(min_r, max_r)
		var point := center + Vector3(cos(angle), 0.0, sin(angle)) * distance
		if (nav.terrain_flags(nav.world_to_cell(point)) & (Walkability.BLOCKING | Walkability.SHALLOWS)) == 0:
			return nav.ground(point)
	return Vector3.INF


func _resource_template(ntype: String) -> Node3D:
	if not _resource_models.has(ntype):
		var tmpl := MeshFactory.build_resource_node_mesh(ntype)
		var vis_end := 380.0 if ntype == "TREE" else (180.0 if ntype in ["BERRY_BUSH", "FLINT", "STONE"] else 0.0)
		var hide_shadow := ntype == "FLINT" or ntype == "BERRY_BUSH"
		if vis_end > 0.0 or hide_shadow:
			for child in tmpl.find_children("*", "MeshInstance3D", true, false):
				var mi := child as MeshInstance3D
				if vis_end > 0.0:
					mi.visibility_range_end = vis_end
				if hide_shadow:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_resource_models[ntype] = tmpl
	return _resource_models[ntype] as Node3D


## A seeded node's model with its solid body and, on the tribe's trees, rocks and flint, an ochre-banded stake.
func _seeded_template(ntype: String) -> Node3D:
	if not _seeded_models.has(ntype):
		var tmpl := _resource_template(ntype).duplicate(0) as Node3D
		var body := SolidProps.node_body(ntype)
		if body != null:
			tmpl.add_child(body)
		if ntype in ["TREE", "STONE", "FLINT"]:
			tmpl.add_child(_tribe_stake(ntype))
		_seeded_models[ntype] = tmpl
	return _seeded_models[ntype] as Node3D


## The tribe stakes the trees, rocks and flint its workers keep, so the Chieftain can tell them from player nodes.
func _tribe_stake(ntype: String) -> Node3D:
	var stake := Node3D.new()
	stake.name = "TribeStake"
	stake.set_meta("season_keep", true)
	stake.position = {"TREE": Vector3(0.72, 0.0, 0.26), "STONE": Vector3(1.62, 0.0, 0.34), "FLINT": Vector3(1.05, 0.0, 0.22)}[ntype]
	stake.rotation_degrees = Vector3(0.0, 0.0, -7.0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.40, 0.28, 0.17)
	wood.roughness = 0.95
	var ochre := StandardMaterial3D.new()
	ochre.albedo_color = Color(0.68, 0.20, 0.10)
	ochre.roughness = 0.9
	var hide_mat := StandardMaterial3D.new()
	hide_mat.albedo_color = Color(0.80, 0.70, 0.52)
	hide_mat.roughness = 0.95
	var pole := CylinderMesh.new()
	pole.top_radius = 0.03
	pole.bottom_radius = 0.05
	pole.height = 1.0
	pole.radial_segments = 6
	pole.material = wood
	var band := CylinderMesh.new()
	band.top_radius = 0.055
	band.bottom_radius = 0.058
	band.height = 0.16
	band.radial_segments = 6
	band.material = ochre
	var strip := BoxMesh.new()
	strip.size = Vector3(0.02, 0.32, 0.11)
	strip.material = hide_mat
	for part: Array in [[pole, Vector3(0.0, 0.48, 0.0)], [band, Vector3(0.0, 0.78, 0.0)], [strip, Vector3(0.06, 0.62, 0.0)]]:
		var piece := MeshInstance3D.new()
		piece.mesh = part[0]
		piece.position = part[1]
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.visibility_range_end = 120.0
		stake.add_child(piece)
	return stake


func _spawn_resource_node(ntype: String, pos: Vector3) -> void:
	var n := _seeded_template(ntype).duplicate(0) as Node3D
	n.set_meta("seasonal_pick", abs(hash(Vector2i(roundi(pos.x), roundi(pos.z)))))
	n.position = pos
	n.rotation_degrees.y = _resource_rng.randf_range(0.0, 360.0)
	n.set_meta("node_type", ntype)
	# Seeded trees, rocks and flint feed the tribe's workers and never run out. The Chieftain swings at player nodes.
	if ntype in ["TREE", "STONE", "FLINT"]:
		n.set_meta("npc_only", true)
	GameState.resources_container.add_child(n)
	# Villagers and animals walk around the node's own body, as the Chieftain does.
	var body := n.get_node_or_null("SolidBody") as StaticBody3D
	if body != null:
		SolidProps.add_node_obstacle(body)


## Places the player gathering nodes beside camp 0 from their own seeded stream and shows their saved state.
## A Waking Hollow mouth keeps them off its cleared approach. Safe to call again: it rebuilds the same nodes.
func place_player_nodes(mouth: Vector3 = Vector3.INF, mouth_yaw: float = 0.0) -> void:
	for node: Node3D in _player_nodes.values():
		if is_instance_valid(node):
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.queue_free()
	_player_nodes.clear()
	if GameState.resources_container == null or GameState.valley_layout == null:
		return
	PlayerGathering.refresh(GameState)
	var spots: Dictionary = PlayerGathering.positions(GameState, mouth, mouth_yaw)
	for spec: Dictionary in PlayerGathering.NODES:
		var id: String = spec["id"]
		if not spots.has(id):
			continue
		var data := PlayerGathering.class_data(str(spec["class"]))
		var model := _resource_template(str(data["model"])).duplicate(0) as Node3D
		var yaw := deg_to_rad(float(posmod(("%d:%s" % [GameState.campaign_seed, id]).hash(), 360)))
		var node := PlayerGathering.build_node(id, model, spots[id], yaw)
		GameState.resources_container.add_child(node)
		_player_nodes[id] = node
		PlayerGathering.sync_visual(node, GameState)
		PlayerGathering.sync_season(node, GameState.get_season_index())
	var bodies: Array = []
	for node: Node3D in _player_nodes.values():
		bodies.append(node.get_node_or_null("SolidBody"))
	SolidProps.set_live_nodes(bodies)


## Streams the dressing's solid bodies around the Chieftain. Vector3.INF drops them, as inside a cave.
func focus_solid_props(point: Vector3) -> void:
	if is_instance_valid(_solid_props):
		_solid_props.focus(point)


func solid_props() -> SolidProps:
	return _solid_props if is_instance_valid(_solid_props) else null


## The reason a building footprint cannot stand here because of trees, rocks or resource nodes, or "".
func footprint_obstruction(point: Vector3, radius: float) -> String:
	if is_instance_valid(_solid_props) and _solid_props.overlaps(point, radius):
		return "Trees or rocks are in the way. Choose open ground."
	if GameState.resources_container != null:
		for child: Node in GameState.resources_container.get_children():
			var node := child as Node3D
			if node == null or node.is_queued_for_deletion():
				continue
			var kind := str(node.get_meta("node_type", ""))
			if not SolidProps.NODE_PLACEMENT_RADIUS.has(kind):
				continue
			var reach: float = radius + float(SolidProps.NODE_PLACEMENT_RADIUS[kind])
			var flat := Vector2(node.global_position.x - point.x, node.global_position.z - point.z)
			if flat.length_squared() < reach * reach:
				return "A tree, rock or deposit is in the way. Choose open ground."
	return ""


func player_node(id: String) -> Node3D:
	var node: Node3D = _player_nodes.get(id)
	return node if is_instance_valid(node) and not node.is_queued_for_deletion() else null


func player_nodes() -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	for id: String in _player_nodes:
		var node := player_node(id)
		if node != null:
			nodes.append(node)
	return nodes


func sync_player_node(id: String, animate: bool = false, away: Vector3 = Vector3.ZERO) -> void:
	var node := player_node(id)
	if node != null:
		PlayerGathering.sync_visual(node, GameState, animate, away)


func _refresh_player_nodes(delta: float) -> void:
	_player_node_refresh -= delta
	if _player_node_refresh > 0.0 or GameState.player_resource_nodes.is_empty():
		return
	_player_node_refresh = 1.0
	for id: String in PlayerGathering.refresh(GameState):
		sync_player_node(id)


func _spawn_wildlife() -> void:
	var layout := GameState.valley_layout
	var rng := Placement.seeded_rng(GameState.campaign_seed, "herds")
	for territory in layout.wildlife_territories():
		var center := layout.at(territory[1])
		var region := layout.source.region_at(territory[1])
		var herd := Placement.dry_point(GameState.valley_nav, layout, center, 4.0, 35.0, rng, region)
		if herd == Vector3.INF:
			continue
		for i in range(territory[2]):
			var point := Placement.dry_point(GameState.valley_nav, layout, herd, 2.0, 13.0, rng, region)
			if point != Vector3.INF:
				var animal := _spawn_animal(territory[0], point)
				animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, point)))
	_spawn_regional_apexes()
	_spawn_mount_wildlife()
	_spawn_regional_fauna()


func _spawn_regional_fauna() -> void:
	var layout := GameState.valley_layout
	if layout == null or layout.source == null:
		return
	var rng := Placement.seeded_rng(GameState.campaign_seed, "regional fauna")
	for region_data: Dictionary in layout.source.regions:
		var region_id: String = str(region_data["id"])
		var center := layout.at(region_data["at"])
		var picks: Array[Dictionary] = RegionalWildlife.pick_region_fauna(region_id, rng, 2)
		for pick in picks:
			var point := Placement.dry_point(GameState.valley_nav, layout, center, 55.0, 230.0, rng, region_id)
			if point == Vector3.INF:
				continue
			var animal := _spawn_animal(str(pick["base_type"]), point, str(pick["key"]))
			animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, point)))


func _spawn_mount_wildlife() -> void:
	var layout := GameState.valley_layout
	var nav := GameState.get_overhaul_navigation()
	var rng := Placement.seeded_rng(GameState.campaign_seed, "triceratops herds")
	for region: String in Placement.TRICERATOPS_HERDS:
		var center := layout.at(Placement.TRICERATOPS_HERDS[region])
		for i in range(Placement.TRICERATOPS_PER_HERD):
			var point := Placement.dry_point(nav, layout, center, 4.0, 15.0, rng, region)
			if point != Vector3.INF:
				var animal := _spawn_animal("TRICERATOPS", point)
				animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, point)))
	for site in Placement.flyer_nests(nav, layout, GameState.campaign_seed, Layout.SCAN_RANGE_LIVESTOCK):
		var point: Vector3 = site["position"]
		_spawn_animal(site["species"], point)


func _spawn_regional_apexes(include_embercrest: bool = true) -> void:
	var layout := GameState.valley_layout
	for region: String in Placement.APEXES:
		var profile: Array = Placement.APEXES[region]
		if not include_embercrest and profile[0] == "EMBERCREST_RAPTOR":
			continue
		var center := layout.at(profile[1])
		if not Placement.is_dry(GameState.valley_nav, center) or layout.source.region_at(profile[1]) != region:
			var rng := Placement.seeded_rng(0, region)
			center = Placement.dry_point(GameState.valley_nav, layout, center, 0.0, 140.0, rng, region)
		if center == Vector3.INF:
			push_warning("No dry apex lair in " + region)
			continue
		var animal := _spawn_animal(profile[0], center)
		animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, center)))


func _spawn_animal(animal_type: String, pos: Vector3, regional_species: String = "", cave_actor_id: String = "") -> CharacterBody3D:
	var animal := Wildlife.new()
	if not cave_actor_id.is_empty() and CaveExpedition.CAVE_ACTOR_CATALOG.has(cave_actor_id):
		animal.cave_actor_id = cave_actor_id
		animal.cave_visual_path = CaveExpedition.visual_path_for_actor(cave_actor_id)
	GameState.wildlife_container.add_child(animal)
	animal.setup(animal_type, pos, regional_species)
	return animal


func _spawn_player_awakening() -> void:
	var fc0 = GameState.faction_controllers[0]
	var f0: Dictionary = GameState.factions[0]
	var start_pos: Vector3 = f0["camp_position"]
	var leader = fc0.spawn_colonist(start_pos, f0["primary_lineage"], GameData.Gender.MALE, GameData.Role.WARRIOR, true, false, false, f0["leader_name"])

	if GameState.player_controller != null:
		GameState.player_controller.setup(leader)

	spawn_daily_wanderers(1)


func spawn_daily_wanderers(day: int) -> void:
	var layout := GameState.valley_layout
	var origin := layout.camp_position(0)
	var rng := Placement.seeded_rng(GameState.campaign_seed, "wanderers:%d" % day)
	var spread := Placement.wanderer_range(day)
	var lineages: Array = [GameState.factions[0]["primary_lineage"], GameState.factions[0]["primary_lineage"],
		GameData.Lineage.ASH_WALKER, GameData.Lineage.FEN_TIDAL, GameData.Lineage.STALKER, GameData.Lineage.CRAG_BORN]
	if day > 1:
		# Keep the wilderness population bounded even in campaigns that never recruit.
		var waiting := GameState.get_faction_units(-1).size()
		if waiting >= 24:
			return
		lineages = [GameData.PLAYABLE_LINEAGES[rng.randi_range(0, GameData.PLAYABLE_LINEAGES.size() - 1)],
			GameData.PLAYABLE_LINEAGES[rng.randi_range(0, GameData.PLAYABLE_LINEAGES.size() - 1)]]
	var picked: Array[Vector3] = []
	var zone := layout.source.awakening_area if day == 1 else Rect2()
	var u_script := load("res://scripts/entities/human_unit.gd")
	for i in range(lineages.size()):
		for attempt in range(16):
			var point := Placement.dry_point(GameState.valley_nav, layout, origin, spread.x, spread.y, rng, "", zone)
			if point == Vector3.INF or not picked.all(func(at: Vector3) -> bool: return at.distance_squared_to(point) > 2.5 ** 2):
				continue
			if day == 1 and not GameState.valley_nav.can_traverse(origin, point):
				continue
			if day > 1 and layout.source.colonies.any(func(camp: Dictionary) -> bool:
					return Vector2(point.x, point.z).distance_squared_to(camp["at"]) < 90.0 ** 2):
				continue
			picked.append(point)
			var unit := CharacterBody3D.new()
			unit.set_script(u_script)
			GameState.units_container.add_child(unit)
			unit.setup({"faction_id": -1, "pos": point, "hold_position": point, "feral_state": "roaming",
				"gender": GameData.Gender.FEMALE if i % 2 == 0 else GameData.Gender.MALE,
				"lineage": lineages[i], "role": GameData.Role.FORAGER})
			break


func visit_landmarks(delta: float) -> void:
	if is_instance_valid(_world_sites):
		_world_sites.visit_landmarks(GameState, delta)


func landmark_movement_multiplier(unit: Node3D) -> float:
	return _world_sites.movement_multiplier(unit.global_position) if is_instance_valid(_world_sites) else 1.0


func update_shrine_prompt(leader: Node3D) -> void:
	if is_instance_valid(_world_sites):
		_world_sites.update_shrines(GameState, leader)


func shrine_interact_position(id: String) -> Vector3:
	return _world_sites.interact_position(id)


func flash_shrine(id: String) -> void:
	_world_sites.flash_shrine(id)


func shrine_fanfare(id: String, kind: String, region_id: String) -> Dictionary:
	return _world_sites.shrine_fanfare(id, kind, region_id)


func spawn_shrine_animal(species: String, point: Vector3) -> CharacterBody3D:
	return _spawn_animal(species, point)


func _spawn_rival_colonies() -> void:
	var spacing := GameState.valley_layout.rival_building_spacing
	for fid in range(1, 5):
		var fdata: Dictionary = GameState.factions[fid]
		var fc = GameState.faction_controllers[fid]
		var camp: Vector3 = fdata["camp_position"]
		var lin: int = int(fdata["primary_lineage"])
		var spec: int = int(fdata["weapon_specialty"])
		var ring: String = DistanceRingRules.faction_ring(GameState, fid)
		var ring_bonus: Dictionary = DistanceRingRules.starting_rival_bonus(ring)

		# Core buildings
		fc.spawn_building("CAMPFIRE", camp, 0.0, true)
		fc.spawn_building("SACRED_TOTEM", camp + Vector3(0.0, 0.0, -6.0) * spacing, 0.0, true)
		fc.spawn_building("SLEEPING_HUT", camp + Vector3(-8.0, 0.0, -3.0) * spacing, 0.4, true)
		fc.spawn_building("SLEEPING_HUT", camp + Vector3(8.0, 0.0, -3.0) * spacing, -0.4, true)
		for h_i in range(int(ring_bonus["huts"])):
			fc.spawn_building("SLEEPING_HUT", camp + Vector3(0.0, 0.0, -10.5 - float(h_i) * 5.0) * spacing, 0.0, true)
		fc.spawn_building("CRAFTING_PIT", camp + Vector3(-6.0, 0.0, 6.0) * spacing, 0.0, true)
		fc.spawn_building("WEAPON_RACK", camp + Vector3(6.0, 0.0, 6.0) * spacing, 0.0, true)
		fc.spawn_building("PALISADE_WALL", camp + Vector3(0.0, 0.0, 12.0) * spacing, 0.0, true)
		fc.spawn_building("PALISADE_WALL", camp + Vector3(-11.0, 0.0, 8.0) * spacing, 0.7, true)
		fc.spawn_building("PALISADE_WALL", camp + Vector3(11.0, 0.0, 8.0) * spacing, -0.7, true)
		if fid == 4:
			fc.spawn_building("WATCHTOWER", camp + Vector3(-7.0, 0.0, 11.0) * spacing, 0.0, true)

		# Leader + 4 Warriors (plus outer-ring bonus) + 4 Citizens (plus outer-ring bonus)
		fc.spawn_colonist(camp + Vector3(0.0, 0.0, 2.5), lin, GameData.Gender.MALE, GameData.Role.WARRIOR, true, false, false, fdata["leader_name"])
		var warrior_count := 4 + int(ring_bonus["warriors"])
		for w_i in range(warrior_count):
			var w: Node = fc.spawn_colonist(camp + Vector3(-4.5 + float(w_i) * 2.5, 0.0, 5.0), lin, GameData.Gender.MALE if w_i % 2 == 0 else GameData.Gender.FEMALE, GameData.Role.WARRIOR, false)
			var w_cls: int = spec
			if w_i == 2:
				w_cls = GameData.WarriorClass.BRUTE if fid == 1 else GameData.WarriorClass.JAVELINEER
			elif w_i == 3:
				w_cls = GameData.WarriorClass.ARCHER if spec != GameData.WarriorClass.ARCHER else GameData.WarriorClass.SPEARMAN
			w.set_role_and_class(GameData.Role.WARRIOR, w_cls)
		var citizen_roles := [GameData.Role.FORAGER, GameData.Role.LUMBERJACK, GameData.Role.STONEKNAPPER, GameData.Role.SHAMAN]
		var citizen_count := 4 + int(ring_bonus["civilians"])
		for c_i in range(citizen_count):
			var c_role: int = citizen_roles[c_i % citizen_roles.size()]
			fc.spawn_colonist(camp + Vector3(-4.5 + float(c_i) * 2.5, 0.0, -2.5), lin, GameData.Gender.FEMALE if c_i % 2 == 0 else GameData.Gender.MALE, c_role, false)


## True when the final descent of a flight has collision to land on.
func landing_ready(point: Vector3) -> bool:
	return not is_instance_valid(_terrain) or _terrain.collision_covers(point)


## A campaign saved in flight comes back with the flyer landed.
func _land_saved_flyers(save: Dictionary) -> void:
	var footprints := []
	for entry: Dictionary in save.get("wildlife", []):
		if entry.get("flight_state", "grounded") != "airborne":
			continue
		if footprints.is_empty():
			for building: Dictionary in save["buildings"]:
				footprints.append([building["pos"], float(GameData.BUILDINGS[building["building_type"]]["radius"]) + 2.0])
		var spot := Flight.safe_ground(entry["pos"], int(entry["owner_faction"]), footprints)
		entry["pos"] = spot
		entry["flight_state"] = "grounded"
		var rider_id := int(entry.get("rider_unit_id", 0))
		if rider_id == 0:
			continue
		for unit: Dictionary in save["units"]:
			if int(unit["unit_id"]) == rider_id:
				unit["pos"] = spot
				if unit.has("scout_task"):
					unit["scout_task"]["phase"] = "resting"


func restore_from_save(save: Dictionary, starting_campaign: bool) -> void:
	_land_saved_flyers(save)
	var focus := GameState.valley_layout.camp_position(0)
	var cave_state: Dictionary = save.get("cave_expedition", {})
	var opening_state: Dictionary = save.get("opening_cavern", {})
	var opening_mouth: Variant = opening_state.get("mouth_position", Vector3.INF)
	if cave_state.get("active") == true and is_instance_valid(cave_expedition):
		focus = cave_expedition.safe_exterior_arrival(str(cave_state.get("site_id", "hollow_jaw_bone_cave")))
	elif opening_state.get("active") == true and opening_mouth is Vector3 and (opening_mouth as Vector3).is_finite():
		focus = opening_mouth
	for unit in save["units"]:
		if unit["faction_id"] == 0 and unit.get("is_leader", false):
			if is_instance_valid(opening_cavern) and opening_cavern.is_cave_position(unit["pos"]):
				if opening_mouth is Vector3 and (opening_mouth as Vector3).is_finite():
					focus = opening_mouth
			elif cave_state.get("active") != true:
				var saved_leader_pos: Vector3 = unit["pos"]
				focus = cave_expedition.safe_exterior_arrival() if is_instance_valid(cave_expedition) \
					and cave_expedition.is_cave_position(saved_leader_pos) else saved_leader_pos
			break
	_ensure_terrain(focus)
	_world_sites.build_shrines(GameState)
	sync_obsidian_cache()
	if GameState.player_controller != null:
		GameState.player_controller.exit_build_mode()
		GameState.player_controller.attach_leader(null)
	load(RIG_SCRIPT).warm_gear()
	if starting_campaign:
		_clear_dynamic_world()
		_create_faction_controllers()
		_spawn_resources_and_caves()
	else:
		CombatVFX.clear_combat_cues(self)
		_clear_containers([
			GameState.units_container,
			GameState.buildings_container,
			GameState.wildlife_container,
			GameState.projectiles_container,
		])
		if _resource_seed != GameState.campaign_seed:
			_signature_deposits.clear()
			_seasonal_deposits.clear()
			_seasonal_props.clear()
			_clear_containers([GameState.resources_container])
			_player_nodes.clear()
			SolidProps.clear_node_obstacles()
			_spawn_resources_and_caves()
	# Player nodes keep clear of this campaign's own Waking Hollow approach and show its saved progress.
	var saved_mouth: Variant = opening_state.get("mouth_position", Vector3.INF)
	place_player_nodes(saved_mouth if saved_mouth is Vector3 else Vector3.INF, float(opening_state.get("mouth_yaw", 0.0)))

	for fid in GameState.faction_controllers.keys():
		var fc: Node = GameState.faction_controllers[fid]
		if is_instance_valid(fc) and fc.has_method("restore_from_save"):
			var fdata: Dictionary = GameState.factions.get(int(fid), {})
			fc.restore_from_save(fdata)

	_season = -1
	if save.has("wildlife"):
		for raw_entry: Dictionary in save["wildlife"]:
			var entry := raw_entry
			var cave_actor_id := str(entry.get("cave_actor_id", ""))
			if not cave_actor_id.is_empty():
				var cave_save: Dictionary = save.get("cave_expedition", {})
				var cave_position: Vector3 = entry.get("pos", Vector3.INF)
				if cave_save.get("active") != true or not CaveExpedition.CAVE_ACTOR_CATALOG.has(cave_actor_id) \
						or not is_instance_valid(cave_expedition):
					continue
				if cave_expedition.is_legacy_cave_position(cave_position):
					var profile: Dictionary = cave_expedition.actor_profile_for_id(cave_actor_id)
					var home: Vector3 = CaveExpedition.INTERIOR_ORIGIN + profile["at"]
					entry = raw_entry.duplicate()
					entry["pos"] = home
					entry["home_pos"] = home
				elif not cave_expedition.is_valid_saved_actor_position(cave_position):
					continue
			var animal := _spawn_animal(entry["animal_type"], entry["pos"], str(entry.get("regional_species", "")), cave_actor_id)
			animal.restore_snapshot(entry)
		if not save.has("campaign_seed") and not save.has("shrines"):
			_spawn_regional_apexes(false)
	else:
		_spawn_wildlife()

	var b_script := load("res://scripts/entities/building_entity.gd")
	for bd in save["buildings"]:
		var b := StaticBody3D.new()
		b.set_script(b_script)
		GameState.buildings_container.add_child(b)
		b.restore_snapshot(bd)

	var u_script := load("res://scripts/entities/human_unit.gd")
	var leader: CharacterBody3D = null
	var bonded_units := {}
	for ud in save["units"]:
		var unit_snapshot: Dictionary = ud
		if is_instance_valid(opening_cavern) and opening_cavern.is_cave_position(ud.get("pos", Vector3.INF)):
			if ud.get("is_leader") == true:
				# OpeningCavern validates the raw chamber point and chooses a safe interior or exterior spot.
				unit_snapshot = ud.duplicate(true)
				unit_snapshot["_preserve_cave_position"] = true
			elif int(ud.get("faction_id", -1)) == 0:
				var outside: Vector3 = opening_state.get("mouth_position", GameState.valley_layout.camp_position(0))
				unit_snapshot = ud.duplicate(true)
				unit_snapshot["pos"] = outside if outside.is_finite() else GameState.valley_layout.camp_position(0)
				unit_snapshot["hold_position"] = unit_snapshot["pos"]
				unit_snapshot["travel_target"] = Vector3.ZERO
			else:
				continue
		elif is_instance_valid(cave_expedition):
			var saved_unit_pos: Vector3 = ud.get("pos", Vector3.INF)
			if cave_expedition.is_cave_position(saved_unit_pos):
				var kin_id := str(ud.get("cave_kin_id", ""))
				var faction_id := int(ud.get("faction_id", -1))
				unit_snapshot = ud.duplicate(true)
				if ud.get("is_leader") == true:
					# HumanUnit.setup normally grounds XZ against the overworld. Keep the raw chamber
					# point until CaveExpedition validates it and chooses a safe interior/exterior.
					unit_snapshot["_preserve_cave_position"] = true
				elif kin_id in ["deeproot_listener", "gloomcap_tender", "gloomcap_child"]:
					if cave_state.get("active") == true and cave_expedition.is_valid_saved_actor_position(saved_unit_pos):
						unit_snapshot["_preserve_cave_position"] = true
					elif faction_id == 0:
						var safe_outside: Vector3 = cave_expedition.safe_exterior_arrival()
						unit_snapshot["pos"] = safe_outside
						unit_snapshot["hold_position"] = safe_outside
						unit_snapshot["travel_target"] = Vector3.ZERO
					else:
						# Invalid or retired neutral residents are recreated from the fixed cave roster.
						continue
				elif faction_id == 0:
					var safe_outside: Vector3 = cave_expedition.safe_exterior_arrival()
					unit_snapshot["pos"] = safe_outside
					unit_snapshot["hold_position"] = safe_outside
					unit_snapshot["travel_target"] = Vector3.ZERO
				else:
					continue
		var u := CharacterBody3D.new()
		u.set_script(u_script)
		GameState.units_container.add_child(u)
		u.restore_snapshot(unit_snapshot)
		if u.faction_id == 0 and u.is_leader:
			leader = u
		if u.bonded_mount_id > 0:
			bonded_units[u.unit_id] = u
	GameState.rebuild_spatial_systems()
	refresh_all_settlement_props()
	for animal in GameState.wildlife_container.get_children():
		if animal.bonded_rider_id > 0:
			var rider: CharacterBody3D = bonded_units[animal.bonded_rider_id]
			GroundRiding.link(rider, animal)
			if animal.rider_unit_id == rider.unit_id:
				GroundRiding.mount(rider, animal)
	GameState.travelling_groups.restore(save.get("travelling_groups", {}), GameState)
	GameState.colony_simulation.restore(save.get("colony_simulation", {}), GameState)
	GameState.restore_rival_leadership()
	if leader == null and not GameState.get_faction_units(0, true).is_empty():
		var fc0: Node = GameState.faction_controllers.get(0)
		if is_instance_valid(fc0) and fc0.has_method("handle_player_leader_death"):
			fc0.handle_player_leader_death(null)
			leader = GameState.get_faction_leader(0) as CharacterBody3D
	if GameState.player_controller != null:
		GameState.player_controller.setup(leader)
		var pc_data: Dictionary = save.get("player_controller", {})
		if not pc_data.has("blessing_cooldown") and GameState.factions.has(0):
			pc_data = {"blessing_cooldown": float(GameState.factions[0].get("blessing_cooldown", 0.0))}
		if GameState.player_controller.has_method("restore_from_save"):
			GameState.player_controller.restore_from_save(pc_data)
		GameState.player_controller.restore_mount_from_save()
	if is_instance_valid(cave_expedition):
		cave_expedition.restore_from_save(cave_state, leader, GameState.player_controller)
	if is_instance_valid(opening_cavern):
		opening_cavern.restore_from_save(opening_state, leader, GameState.player_controller)
	_refresh_season()
