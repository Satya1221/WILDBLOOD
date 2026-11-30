extends Node3D

var autosave_timer: float = 0.0
var world_clock: WorldEnvironmentManager
var weather_manager: WorldWeatherManager
var sun: DirectionalLight3D
var sky_material: ProceduralSkyMaterial
var environment_settings: Environment
var weather_light_multiplier: float = 1.0

func _ready() -> void:
	sun = get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if sun:
		sun.shadow_enabled = true
		sun.rotation = Vector3(-0.72, -0.38, 0.0)
		sun.light_energy = 1.15
	_create_environment()

	world_clock = WorldEnvironmentManager.new()
	world_clock.name = "WorldClock"
	world_clock.time_scale = 120.0
	add_child(world_clock)
	world_clock.time_changed.connect(_on_time_changed)

	weather_manager = WorldWeatherManager.new()
	weather_manager.name = "WeatherManager"
	weather_manager.change_interval = 240.0
	add_child(weather_manager)
	weather_manager.weather_changed.connect(_on_weather_changed)
	_on_weather_changed(weather_manager.current_weather)

	_ensure_action("move_forward", KEY_W)
	_ensure_action("move_backward", KEY_S)
	_ensure_action("move_left", KEY_A)
	_ensure_action("move_right", KEY_D)
	_ensure_action("jump", KEY_SPACE)
	_ensure_action("sprint", KEY_SHIFT)
	_ensure_action("interact", KEY_E)
	_ensure_action("use_wrap", KEY_Q)
	_ensure_action("place_campfire", KEY_F)
	_restore_game()
	_on_time_changed(world_clock.hour, world_clock.is_day())

func _process(delta: float) -> void:
	autosave_timer += delta
	if autosave_timer >= 90.0:
		autosave_timer = 0.0
		save_game()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func save_game() -> bool:
	var payload: Dictionary = {"version": 2}
	var player := get_node_or_null("Player") as WildbloodPlayer
	if player:
		payload["player_position"] = [player.global_position.x, player.global_position.y, player.global_position.z]
		if player.inventory:
			payload["inventory"] = player.inventory.serialize()
	var survival := get_node_or_null("PlayerSurvival") as PlayerSurvival
	if survival:
		payload["survival"] = {
			"health": survival.health,
			"stamina": survival.stamina,
			"hydration": survival.hydration
		}
	if world_clock:
		payload["world_hour"] = world_clock.hour
	if weather_manager:
		payload["weather"] = int(weather_manager.current_weather)
	var campfire_positions: Array = []
	for campfire in get_tree().get_nodes_in_group("wildblood_campfires"):
		if is_instance_valid(campfire):
			campfire_positions.append([campfire.global_position.x, campfire.global_position.y, campfire.global_position.z])
	payload["campfires"] = campfire_positions
	var saved := WildbloodSaveManager.save_data(payload)
	var map_data := get_node_or_null("WorldMapData") as WorldMapData
	if map_data:
		map_data.save_map()
	return saved

func _restore_game() -> void:
	var payload := WildbloodSaveManager.load_data()
	if payload.is_empty():
		return
	var player := get_node_or_null("Player") as WildbloodPlayer
	if player and player.inventory:
		var position_data: Variant = payload.get("player_position", [])
		if position_data is Array and position_data.size() == 3:
			player.global_position = Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
		var inventory_data: Variant = payload.get("inventory", {})
		if inventory_data is Dictionary:
			player.inventory.deserialize(inventory_data)

	var survival := get_node_or_null("PlayerSurvival") as PlayerSurvival
	var survival_data: Variant = payload.get("survival", {})
	if survival and survival_data is Dictionary:
		survival.health = clampf(float(survival_data.get("health", survival.max_health)), 0.0, survival.max_health)
		survival.stamina = clampf(float(survival_data.get("stamina", survival.max_stamina)), 0.0, survival.max_stamina)
		survival.hydration = clampf(float(survival_data.get("hydration", survival.max_hydration)), 0.0, survival.max_hydration)

	if world_clock:
		world_clock.hour = fposmod(float(payload.get("world_hour", world_clock.start_hour)), 24.0)
	var saved_campfires: Variant = payload.get("campfires", [])
	if saved_campfires is Array:
		for position_data in saved_campfires:
			if position_data is Array and position_data.size() == 3:
				var campfire := WildbloodCampfire.new()
				add_child(campfire)
				campfire.global_position = Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))

	if weather_manager:
		match clampi(int(payload.get("weather", 0)), 0, 4):
			1:
				weather_manager.set_weather(WorldWeatherManager.Weather.CLOUDY)
			2:
				weather_manager.set_weather(WorldWeatherManager.Weather.FOG)
			3:
				weather_manager.set_weather(WorldWeatherManager.Weather.RAIN)
			4:
				weather_manager.set_weather(WorldWeatherManager.Weather.STORM)
			_:
				weather_manager.set_weather(WorldWeatherManager.Weather.CLEAR)

func _on_time_changed(hour: float, _is_day: bool) -> void:
	if not sun or not sky_material:
		return
	var angle := (hour - 6.0) / 24.0 * TAU
	sun.rotation = Vector3(-angle, -0.38, 0.0)
	var daylight := clampf(sin((hour - 6.0) / 13.0 * PI), 0.04, 1.0)
	sun.light_energy = daylight * 1.25 * weather_light_multiplier
	sun.light_color = Color(1.0, 0.72, 0.48).lerp(Color(1.0, 0.97, 0.88), daylight)
	sky_material.sky_top_color = Color(0.015, 0.025, 0.09).lerp(Color(0.17, 0.34, 0.58), daylight)
	sky_material.sky_horizon_color = Color(0.07, 0.09, 0.16).lerp(Color(0.62, 0.72, 0.78), daylight)

func _on_weather_changed(weather: int) -> void:
	if environment_settings == null:
		return
	var fog_densities := [0.0018, 0.0026, 0.0075, 0.0048, 0.012]
	var light_multipliers := [1.0, 0.88, 0.72, 0.78, 0.55]
	var safe_weather := clampi(weather, 0, 4)
	environment_settings.fog_enabled = true
	environment_settings.fog_density = fog_densities[safe_weather]
	weather_light_multiplier = light_multipliers[safe_weather]
	environment_settings.ambient_light_energy = 0.65 * light_multipliers[safe_weather]
	if safe_weather == 4:
		environment_settings.fog_light_color = Color(0.34, 0.39, 0.43)
	elif safe_weather == 2:
		environment_settings.fog_light_color = Color(0.55, 0.61, 0.62)
	else:
		environment_settings.fog_light_color = Color(0.64, 0.72, 0.76)
	if world_clock:
		_on_time_changed(world_clock.hour, world_clock.is_day())

func _create_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	environment_settings = env
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.17, 0.34, 0.58)
	sky_material.sky_horizon_color = Color(0.62, 0.72, 0.78)
	sky_material.ground_bottom_color = Color(0.12, 0.16, 0.12)
	sky_material.ground_horizon_color = Color(0.48, 0.55, 0.48)
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.64, 0.72, 0.76)
	env.fog_density = 0.0018
	env.fog_sky_affect = 0.6
	world.environment = env
	add_child(world)

func _ensure_action(action_name: String, key: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = key
	if not InputMap.action_has_event(action_name, event):
		InputMap.action_add_event(action_name, event)
