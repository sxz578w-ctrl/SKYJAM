extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const JOYSTICK_SCRIPT: Script = preload("res://scripts/touch_joystick.gd")
const MENU_UI_SCRIPT: Script = preload("res://scripts/menu_ui.gd")
const ISLAND_RADIUS: float = 16.0
const ANCHOR_USE_RANGE: float = 5.2
const EXIT_RANGE: float = 4.2
const STORM_RATE: float = 0.27
const TOOL_COOLDOWN_MSEC: int = 550
const WEATHER_CONDUIT_POSITION: Vector3 = Vector3(0.0, 0.0, 0.0)
const WEATHER_COMBO_RADIUS: float = 3.0
const WEATHER_COMBO_WINDOW_MSEC: int = 9000
const RESCUE_FALL_HEIGHT: float = -4.5

const PLAYER_COLORS: Array[Color] = [
	Color(0.20, 0.76, 0.86),
	Color(0.98, 0.66, 0.27),
	Color(0.62, 0.82, 0.42),
	Color(0.82, 0.56, 0.90)
]

var _players_root: Node3D
var _players: Dictionary = {}
var _crates: Array[RigidBody3D] = []
var _anchor_nodes: Array[Node3D] = []
var _anchor_types: Array[String] = []
var _anchor_progress: Array[float] = []
var _anchor_active: Array[bool] = []
var _anchor_core_meshes: Array[MeshInstance3D] = []
var _anchor_lights: Array[OmniLight3D] = []

var _storm_pressure: float = 8.0
var _mission_elapsed: float = 0.0
var _mission_finished: bool = false
var _mission_success: bool = false
var _world_initialized: bool = false
var _world_loading: bool = false
var _game_started: bool = false
var _loading_finished: bool = false
var _loading_elapsed: float = 0.0
var _selected_tool: String = "wind"
var _last_tool_use: Dictionary = {}
var _sync_timer: float = 0.0
var _tool_uses: int = 0
var _wrong_tool_uses: int = 0
var _combo_sequence: Array[String] = []
var _combo_last_action_msec: int = 0
var _combo_total: int = 0
var _rescue_count: int = 0
var _weather_event_type: String = ""
var _weather_event_time_left: float = 0.0
var _next_weather_event_in: float = 28.0
var _weather_event_pulse_timer: float = 0.0
var _rescue_check_timer: float = 0.0
var _weather_conduit: Node3D
var _combo_status_label: Label
var _event_status_label: Label
var _paused: bool = false

var _is_english: bool = false
var _light_theme: bool = false
var _profile_runs: int = 0
var _profile_wins: int = 0
var _profile_best_time: float = 0.0

var _ui_root: Control
var _hud_panel: PanelContainer
var _hud_label: Label
var _toast_label: Label
var _joystick: Control
var _tool_buttons: Dictionary = {}
var _use_button: Button
var _pause_button: Button
var _language_button: Button
var _theme_button: Button
var _network_button: Button
var _network_panel: PanelContainer
var _network_status_label: Label
var _ip_input: LineEdit
var _report_panel: PanelContainer
var _report_label: Label
var _mobile_jump_button: Button
var _menu_ui: Control
var _gameplay_panel: PanelContainer
var _main_menu_root: Control
var _loading_screen: Control
var _loading_progress: ProgressBar
var _loading_status: Label
var _menu_modal: Control
var _menu_modal_title: Label
var _menu_modal_body: Label
var _pause_overlay: Control

func _ready() -> void:
	_configure_input()
	_load_profile()
	_build_interface()
	_connect_network_signals()
	_refresh_interface()
	set_process(true)

func _ensure_world_initialized() -> void:
	if _world_initialized:
		return
	_build_environment()
	_build_island()
	_build_anchors()
	_build_physics_props()
	_build_players_root()
	_spawn_player(1)
	for player_value in _players.values():
		if is_instance_valid(player_value):
			player_value.set_physics_process(false)
	_world_initialized = true

func _process(delta: float) -> void:
	if _game_started and not _mission_finished and not _paused and multiplayer.is_server():
		_mission_elapsed += delta
		if not _combo_sequence.is_empty() and Time.get_ticks_msec() - _combo_last_action_msec > WEATHER_COMBO_WINDOW_MSEC:
			_combo_sequence.clear()
			_combo_last_action_msec = 0
		_update_dynamic_weather(delta)
		var storm_rate: float = GameRules.event_storm_rate(STORM_RATE, _weather_event_type)
		_storm_pressure = GameRules.normalize_storm(_storm_pressure + storm_rate * delta)
		_rescue_check_timer += delta
		if _rescue_check_timer >= 0.25:
			_rescue_check_timer = 0.0
			_check_for_fallen_players()
		_sync_timer += delta
		if _sync_timer >= 0.20:
			_sync_timer = 0.0
			_publish_game_state()
		if _storm_pressure >= GameRules.MAX_STORM_PRESSURE:
			_finish_mission(false)
	if _game_started:
		_update_hud()

func _configure_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_backward", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("interact", KEY_E)
	_add_key_action("tool_wind", KEY_1)
	_add_key_action("tool_rain", KEY_2)
	_add_key_action("tool_lightning", KEY_3)

func _add_key_action(action_name: String, key: int) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = key
	if not InputMap.action_has_event(action_name, event):
		InputMap.action_add_event(action_name, event)

func _build_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.40, 0.72, 0.88)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.82, 0.91)
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)

	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sunlight.light_energy = 1.25
	sunlight.shadow_enabled = true
	add_child(sunlight)

	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-18.0, 145.0, 0.0)
	fill_light.light_energy = 0.28
	fill_light.light_color = Color(0.55, 0.76, 1.0)
	add_child(fill_light)

	for index in range(7):
		var cloud := MeshInstance3D.new()
		var cloud_mesh := SphereMesh.new()
		cloud_mesh.radius = randf_range(1.8, 3.3)
		cloud_mesh.height = cloud_mesh.radius * 1.2
		cloud.mesh = cloud_mesh
		cloud.position = Vector3(randf_range(-24.0, 24.0), randf_range(7.0, 13.0), randf_range(-25.0, 25.0))
		cloud.scale = Vector3(1.5, 0.58, 1.0)
		cloud.material_override = _material(Color(0.92, 0.97, 1.0, 0.78), 0.95)
		add_child(cloud)

func _build_island() -> void:
	var island := StaticBody3D.new()
	island.name = "FloatingIsland"
	island.position.y = -0.82
	add_child(island)

	var floor_shape := CollisionShape3D.new()
	var cylinder_shape := CylinderShape3D.new()
	cylinder_shape.radius = ISLAND_RADIUS
	cylinder_shape.height = 1.64
	floor_shape.shape = cylinder_shape
	island.add_child(floor_shape)

	var rock_mesh := CylinderMesh.new()
	rock_mesh.top_radius = ISLAND_RADIUS
	rock_mesh.bottom_radius = 11.2
	rock_mesh.height = 1.64
	rock_mesh.radial_segments = 48
	var rock_visual := MeshInstance3D.new()
	rock_visual.mesh = rock_mesh
	rock_visual.material_override = _material(Color(0.31, 0.34, 0.40))
	island.add_child(rock_visual)

	var grass_mesh := CylinderMesh.new()
	grass_mesh.top_radius = ISLAND_RADIUS - 0.12
	grass_mesh.bottom_radius = ISLAND_RADIUS - 0.12
	grass_mesh.height = 0.18
	grass_mesh.radial_segments = 48
	var grass_visual := MeshInstance3D.new()
	grass_visual.mesh = grass_mesh
	grass_visual.position.y = 0.88
	grass_visual.material_override = _material(Color(0.36, 0.62, 0.34))
	island.add_child(grass_visual)

	var underside := MeshInstance3D.new()
	var underside_mesh := CylinderMesh.new()
	underside_mesh.top_radius = 10.8
	underside_mesh.bottom_radius = 2.2
	underside_mesh.height = 7.0
	underside_mesh.radial_segments = 48
	underside.mesh = underside_mesh
	underside.position.y = -4.8
	underside.material_override = _material(Color(0.24, 0.28, 0.36))
	add_child(underside)

	for tree_data in [
		[Vector3(-11.0, 0.0, -7.0), Color(0.22, 0.54, 0.34)],
		[Vector3(11.0, 0.0, -8.0), Color(0.29, 0.61, 0.39)],
		[Vector3(-12.0, 0.0, 5.0), Color(0.26, 0.57, 0.36)],
		[Vector3(10.5, 0.0, 8.0), Color(0.32, 0.58, 0.34)]
	]:
		_create_tree(tree_data[0], tree_data[1])

	var exit_pad := MeshInstance3D.new()
	var exit_mesh := CylinderMesh.new()
	exit_mesh.top_radius = 1.7
	exit_mesh.bottom_radius = 1.7
	exit_mesh.height = 0.12
	exit_pad.mesh = exit_mesh
	exit_pad.position = Vector3(0.0, 0.12, 11.0)
	exit_pad.material_override = _material(Color(0.98, 0.76, 0.25), 0.35)
	add_child(exit_pad)

	var exit_marker := Label3D.new()
	exit_marker.text = "AIRSHIP  /  EXTRACTION"
	exit_marker.position = Vector3(0.0, 1.1, 11.0)
	exit_marker.font_size = 48
	exit_marker.pixel_size = 0.004
	exit_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	exit_marker.modulate = Color(1.0, 0.91, 0.52)
	add_child(exit_marker)

	_create_airship()

func _create_airship() -> void:
	var ship := Node3D.new()
	ship.name = "WeatherAirship"
	ship.position = Vector3(5.2, 0.0, 13.7)
	ship.rotation_degrees.y = -24.0
	add_child(ship)

	var balloon := MeshInstance3D.new()
	var balloon_mesh := SphereMesh.new()
	balloon_mesh.radius = 2.2
	balloon_mesh.height = 4.2
	balloon.mesh = balloon_mesh
	balloon.position = Vector3(0.0, 4.0, 0.0)
	balloon.scale = Vector3(1.45, 0.88, 0.90)
	balloon.material_override = _material(Color(0.83, 0.68, 0.47), 0.62)
	ship.add_child(balloon)

	var balloon_band := MeshInstance3D.new()
	var band_mesh := TorusMesh.new()
	band_mesh.inner_radius = 2.02
	band_mesh.outer_radius = 2.12
	band_mesh.ring_segments = 24
	balloon_band.mesh = band_mesh
	balloon_band.position = Vector3(0.0, 4.0, 0.0)
	balloon_band.scale = Vector3(1.45, 0.88, 0.90)
	balloon_band.material_override = _material(Color(0.53, 0.30, 0.19), 0.45)
	ship.add_child(balloon_band)

	var gondola := MeshInstance3D.new()
	var gondola_mesh := BoxMesh.new()
	gondola_mesh.size = Vector3(2.7, 0.72, 1.45)
	gondola.mesh = gondola_mesh
	gondola.position = Vector3(0.0, 1.12, 0.0)
	gondola.material_override = _material(Color(0.39, 0.23, 0.16))
	ship.add_child(gondola)

	var deck := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(2.95, 0.15, 1.6)
	deck.mesh = deck_mesh
	deck.position = Vector3(0.0, 1.52, 0.0)
	deck.material_override = _material(Color(0.64, 0.42, 0.23))
	ship.add_child(deck)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.75, 0.82, 1.1)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0.0, 2.02, 0.0)
	cabin.material_override = _material(Color(0.45, 0.30, 0.21))
	ship.add_child(cabin)

	var window_frame := MeshInstance3D.new()
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(1.24, 0.32, 0.06)
	window_frame.mesh = frame_mesh
	window_frame.position = Vector3(0.0, 2.10, -0.57)
	window_frame.material_override = _material(Color(0.92, 0.71, 0.34), 0.38)
	ship.add_child(window_frame)

	var window_glass := MeshInstance3D.new()
	var glass_mesh := BoxMesh.new()
	glass_mesh.size = Vector3(0.96, 0.20, 0.035)
	window_glass.mesh = glass_mesh
	window_glass.position = Vector3(0.0, 2.10, -0.61)
	window_glass.material_override = _material(Color(0.24, 0.73, 0.88), 0.22)
	ship.add_child(window_glass)

	var rope_mesh := CylinderMesh.new()
	rope_mesh.top_radius = 0.035
	rope_mesh.bottom_radius = 0.035
	rope_mesh.height = 2.35
	rope_mesh.radial_segments = 6
	for x in [-0.92, 0.92]:
		for z in [-0.48, 0.48]:
			var rope := MeshInstance3D.new()
			rope.mesh = rope_mesh
			rope.position = Vector3(x, 2.76, z)
			rope.material_override = _material(Color(0.20, 0.14, 0.12))
			ship.add_child(rope)

	var tail := MeshInstance3D.new()
	var tail_mesh := BoxMesh.new()
	tail_mesh.size = Vector3(0.18, 0.22, 2.2)
	tail.mesh = tail_mesh
	tail.position = Vector3(0.0, 1.86, 1.62)
	tail.material_override = _material(Color(0.57, 0.31, 0.20))
	ship.add_child(tail)

	var flag_pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.035
	pole_mesh.bottom_radius = 0.035
	pole_mesh.height = 1.45
	flag_pole.mesh = pole_mesh
	flag_pole.position = Vector3(0.0, 2.92, 1.56)
	flag_pole.material_override = _material(Color(0.77, 0.61, 0.34))
	ship.add_child(flag_pole)

	var flag := MeshInstance3D.new()
	var flag_mesh := BoxMesh.new()
	flag_mesh.size = Vector3(0.82, 0.48, 0.045)
	flag.mesh = flag_mesh
	flag.position = Vector3(0.39, 3.28, 1.56)
	flag.material_override = _material(Color(0.68, 0.20, 0.20))
	ship.add_child(flag)

	var lantern := OmniLight3D.new()
	lantern.position = Vector3(0.0, 2.15, -0.78)
	lantern.light_color = Color(1.0, 0.73, 0.35)
	lantern.light_energy = 0.7
	lantern.omni_range = 4.0
	ship.add_child(lantern)

	var propeller := Node3D.new()
	propeller.position = Vector3(1.58, 2.05, 0.0)
	ship.add_child(propeller)
	var hub := MeshInstance3D.new()
	var hub_mesh := SphereMesh.new()
	hub_mesh.radius = 0.22
	hub.mesh = hub_mesh
	hub.material_override = _material(Color(0.88, 0.69, 0.36))
	propeller.add_child(hub)
	for angle in [0.0, PI * 0.5]:
		var blade := MeshInstance3D.new()
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(0.18, 1.7, 0.12)
		blade.mesh = blade_mesh
		blade.rotation.z = angle
		blade.material_override = _material(Color(0.38, 0.26, 0.18))
		propeller.add_child(blade)

	var ship_label := Label3D.new()
	ship_label.text = "SKYJAM CREW"
	ship_label.position = Vector3(0.0, 1.88, -0.75)
	ship_label.font_size = 30
	ship_label.pixel_size = 0.003
	ship_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ship_label.modulate = Color(1.0, 0.87, 0.55)
	ship.add_child(ship_label)

func _create_tree(position: Vector3, leaf_color: Color) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.26
	trunk_mesh.height = 2.1
	trunk.mesh = trunk_mesh
	trunk.position = position + Vector3(0.0, 1.0, 0.0)
	trunk.material_override = _material(Color(0.34, 0.23, 0.16))
	add_child(trunk)

	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.15
	crown_mesh.height = 2.1
	crown.mesh = crown_mesh
	crown.position = position + Vector3(0.0, 2.45, 0.0)
	crown.material_override = _material(leaf_color)
	add_child(crown)

	var crown_two := MeshInstance3D.new()
	crown_two.mesh = crown_mesh
	crown_two.scale = Vector3(0.72, 0.72, 0.72)
	crown_two.position = position + Vector3(0.75, 2.3, 0.1)
	crown_two.material_override = _material(leaf_color.lightened(0.08))
	add_child(crown_two)

func _build_anchors() -> void:
	_create_anchor("WIND", "wind", Vector3(-7.2, 0.12, -4.5), Color(0.35, 0.86, 0.98))
	_create_anchor("RAIN", "rain", Vector3(7.2, 0.12, -4.5), Color(0.34, 0.72, 0.98))
	_create_anchor("LIGHTNING", "lightning", Vector3(0.0, 0.12, -11.0), Color(0.94, 0.82, 0.31))
	_build_weather_conduit()

func _build_weather_conduit() -> void:
	_weather_conduit = Node3D.new()
	_weather_conduit.name = "WeatherConduit"
	_weather_conduit.position = WEATHER_CONDUIT_POSITION
	add_child(_weather_conduit)

	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 2.0
	base_mesh.bottom_radius = 2.35
	base_mesh.height = 0.42
	base.mesh = base_mesh
	base.position.y = 0.22
	base.material_override = _material(Color(0.16, 0.28, 0.40), 0.38)
	_weather_conduit.add_child(base)

	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.62
	ring_mesh.outer_radius = 1.82
	ring_mesh.ring_segments = 36
	ring.mesh = ring_mesh
	ring.position.y = 0.55
	ring.material_override = _material(Color(0.34, 0.82, 0.96), 0.22)
	_weather_conduit.add_child(ring)

	var crystal := MeshInstance3D.new()
	var crystal_mesh := SphereMesh.new()
	crystal_mesh.radius = 0.78
	crystal_mesh.height = 1.56
	crystal.mesh = crystal_mesh
	crystal.position.y = 1.65
	crystal.material_override = _material(Color(0.36, 0.82, 0.98), 0.16)
	_weather_conduit.add_child(crystal)

	var crystal_light := OmniLight3D.new()
	crystal_light.position.y = 1.65
	crystal_light.light_color = Color(0.34, 0.78, 1.0)
	crystal_light.light_energy = 1.35
	crystal_light.omni_range = 7.5
	_weather_conduit.add_child(crystal_light)

	var marker := Label3D.new()
	marker.text = "منصة تناغم الطقس" if not _is_english else "WEATHER CONDUIT"
	marker.position.y = 2.85
	marker.font_size = 42
	marker.pixel_size = 0.004
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.modulate = Color(0.92, 0.98, 1.0)
	_weather_conduit.add_child(marker)

	var hint := Label3D.new()
	hint.text = "ادمج أداتين أو ثلاثاً خلال 9 ثوانٍ" if not _is_english else "Combine 2 or 3 tools within 9 seconds"
	hint.position.y = 2.35
	hint.font_size = 24
	hint.pixel_size = 0.004
	hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hint.modulate = Color(1.0, 0.86, 0.48)
	_weather_conduit.add_child(hint)

func _create_anchor(label_text: String, tool_type: String, position: Vector3, color: Color) -> void:
	var anchor := Node3D.new()
	anchor.name = "Anchor_" + tool_type
	anchor.position = position
	add_child(anchor)

	var pedestal := MeshInstance3D.new()
	var pedestal_mesh := CylinderMesh.new()
	pedestal_mesh.top_radius = 0.95
	pedestal_mesh.bottom_radius = 1.25
	pedestal_mesh.height = 0.55
	pedestal.mesh = pedestal_mesh
	pedestal.position.y = 0.28
	pedestal.material_override = _material(Color(0.36, 0.40, 0.48))
	anchor.add_child(pedestal)

	var column := MeshInstance3D.new()
	var column_mesh := CylinderMesh.new()
	column_mesh.top_radius = 0.22
	column_mesh.bottom_radius = 0.42
	column_mesh.height = 1.55
	column.mesh = column_mesh
	column.position.y = 1.25
	column.material_override = _material(Color(0.48, 0.52, 0.60))
	anchor.add_child(column)

	var core := MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.56
	core_mesh.height = 1.12
	core.mesh = core_mesh
	core.position.y = 2.2
	core.material_override = _material(color, 0.24)
	anchor.add_child(core)

	var glow := OmniLight3D.new()
	glow.position.y = 2.2
	glow.light_color = color
	glow.light_energy = 0.85
	glow.omni_range = 5.0
	anchor.add_child(glow)

	var marker := Label3D.new()
	marker.text = label_text
	marker.position.y = 3.05
	marker.font_size = 42
	marker.pixel_size = 0.004
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.modulate = Color(0.96, 0.98, 1.0)
	anchor.add_child(marker)

	_anchor_nodes.append(anchor)
	_anchor_types.append(tool_type)
	_anchor_progress.append(0.0)
	_anchor_active.append(false)
	_anchor_core_meshes.append(core)
	_anchor_lights.append(glow)

func _build_physics_props() -> void:
	for index in range(5):
		var crate := RigidBody3D.new()
		crate.name = "WeatherCrate_%02d" % index
		crate.position = Vector3(-3.5 + float(index) * 1.7, 0.9, 2.0 + (index % 2) * 1.5)
		crate.mass = 1.6
		crate.linear_damp = 0.7
		crate.angular_damp = 2.0
		crate.freeze = false

		var shape_node := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(0.9, 0.9, 0.9)
		shape_node.shape = box_shape
		crate.add_child(shape_node)

		var visual := MeshInstance3D.new()
		var box_mesh := BoxMesh.new()
		box_mesh.size = Vector3(0.9, 0.9, 0.9)
		visual.mesh = box_mesh
		visual.material_override = _material(Color(0.58, 0.39, 0.23))
		crate.add_child(visual)
		add_child(crate)
		_crates.append(crate)

func _build_players_root() -> void:
	_players_root = Node3D.new()
	_players_root.name = "Players"
	add_child(_players_root)

func _spawn_player(peer_id: int) -> void:
	if _players.has(peer_id):
		return
	if _players.size() >= GameRules.MAX_PLAYERS:
		return

	var player: CharacterBody3D = PLAYER_SCENE.instantiate() as CharacterBody3D
	player.name = "Player_%d" % peer_id
	player.set_multiplayer_authority(peer_id, true)
	_players_root.add_child(player)
	player.set_physics_process(_game_started)
	player.global_position = _spawn_position(peer_id)
	player.set_physics_process(_game_started)
	var color: Color = PLAYER_COLORS[(peer_id - 1) % PLAYER_COLORS.size()]
	player.call("set_body_color", color)
	_players[peer_id] = player

func _spawn_position(peer_id: int) -> Vector3:
	var offsets: Array[Vector3] = [
		Vector3(0.0, 0.95, 9.0),
		Vector3(-1.8, 0.95, 9.5),
		Vector3(1.8, 0.95, 9.5),
		Vector3(0.0, 0.95, 12.0)
	]
	return offsets[(peer_id - 1) % offsets.size()]

func _clear_players() -> void:
	for player in _players.values():
		if is_instance_valid(player):
			player.queue_free()
	_players.clear()

func _connect_network_signals() -> void:
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)

func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_spawn_player(peer_id)
	if NetworkService.network_enabled:
		rpc("register_remote_player", peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	_remove_player(peer_id)
	if multiplayer.is_server() and NetworkService.network_enabled:
		rpc("unregister_remote_player", peer_id)

func _on_connected_to_server() -> void:
	_clear_players()
	_spawn_player(multiplayer.get_unique_id())
	_start_mission()
	_network_status("اتصلت بالمضيف" if not _is_english else "Connected to host")
	if NetworkService.network_enabled:
		rpc_id(1, "request_player_snapshot")

func _on_connection_failed() -> void:
	_network_status("فشل الاتصال. تحقق من عنوان IP والشبكة." if not _is_english else "Connection failed. Check IP and network.")
	NetworkService.leave_game()
	_clear_players()
	_spawn_player(1)

func _on_server_disconnected() -> void:
	_network_status("انقطع اتصال المضيف" if not _is_english else "Host disconnected")
	NetworkService.leave_game()
	_clear_players()
	_spawn_player(1)

func _remove_player(peer_id: int) -> void:
	if not _players.has(peer_id):
		return
	var player: Node = _players[peer_id]
	_players.erase(peer_id)
	if is_instance_valid(player):
		player.queue_free()

@rpc("authority", "call_remote", "reliable")
func register_remote_player(peer_id: int) -> void:
	_spawn_player(peer_id)

@rpc("any_peer", "call_remote", "reliable")
func request_player_snapshot() -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	for peer_value in _players.keys():
		rpc_id(sender, "register_remote_player", int(peer_value))

@rpc("authority", "call_remote", "reliable")
func unregister_remote_player(peer_id: int) -> void:
	_remove_player(peer_id)

func submit_player_state(peer_id: int, position: Vector3, yaw: float, pitch: float) -> void:
	if not NetworkService.network_enabled:
		return
	if multiplayer.is_server():
		rpc("client_apply_player_state", peer_id, position, yaw, pitch)
	else:
		rpc_id(1, "_server_receive_player_state", peer_id, position, yaw, pitch)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _server_receive_player_state(peer_id: int, position: Vector3, yaw: float, pitch: float) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != peer_id:
		return
	var player: CharacterBody3D = _players.get(peer_id) as CharacterBody3D
	if player == null:
		return
	var safe_position: Vector3 = GameRules.clamp_player_position(position)
	if player.global_position.distance_to(safe_position) > 1.25:
		return
	player.global_position = safe_position
	player.rotation.y = yaw
	var pivot: Node3D = player.get_node("CameraPivot")
	pivot.rotation.x = clampf(pitch, deg_to_rad(-55.0), deg_to_rad(28.0))
	rpc("client_apply_player_state", peer_id, safe_position, yaw, pivot.rotation.x)

@rpc("authority", "call_remote", "unreliable_ordered")
func client_apply_player_state(peer_id: int, position: Vector3, yaw: float, pitch: float) -> void:
	if peer_id == multiplayer.get_unique_id():
		return
	var player: CharacterBody3D = _players.get(peer_id) as CharacterBody3D
	if player == null:
		return
	player.global_position = position
	player.rotation.y = yaw
	var pivot: Node3D = player.get_node("CameraPivot")
	pivot.rotation.x = pitch

func request_tool_use(tool: String) -> void:
	if _mission_finished or _paused:
		return
	if not ["wind", "rain", "lightning"].has(tool):
		return
	if multiplayer.is_server():
		_server_use_tool(multiplayer.get_unique_id(), tool)
	elif NetworkService.network_enabled:
		rpc_id(1, "_server_request_tool_use", tool)

@rpc("any_peer", "call_remote", "reliable")
func _server_request_tool_use(tool: String) -> void:
	if not multiplayer.is_server():
		return
	_server_use_tool(multiplayer.get_remote_sender_id(), tool)

func _server_use_tool(peer_id: int, tool: String) -> void:
	if _mission_finished or _paused or not ["wind", "rain", "lightning"].has(tool):
		return
	var now: int = Time.get_ticks_msec()
	var last_time: int = int(_last_tool_use.get(peer_id, -TOOL_COOLDOWN_MSEC))
	if now - last_time < TOOL_COOLDOWN_MSEC:
		return
	_last_tool_use[peer_id] = now
	_tool_uses += 1

	var player: CharacterBody3D = _players.get(peer_id) as CharacterBody3D
	if player == null:
		return

	var conduit_distance: float = player.global_position.distance_to(WEATHER_CONDUIT_POSITION)
	if conduit_distance <= WEATHER_COMBO_RADIUS:
		_register_weather_combo(tool)
	else:
		var anchor_index: int = _nearest_anchor(player.global_position)
		if anchor_index >= 0 and player.global_position.distance_to(_anchor_nodes[anchor_index].global_position) <= ANCHOR_USE_RANGE:
			if _anchor_active[anchor_index]:
				_show_toast("هذا الجهاز يعمل بالفعل" if not _is_english else "This anchor is already stable")
			elif _anchor_types[anchor_index] == tool:
				_anchor_progress[anchor_index] = GameRules.advance_progress(_anchor_progress[anchor_index], 36.0)
				if _anchor_progress[anchor_index] >= 100.0:
					_anchor_active[anchor_index] = true
					_storm_pressure = GameRules.normalize_storm(_storm_pressure - 16.0)
					_show_toast("تم تثبيت جهاز الطقس!" if not _is_english else "Weather Anchor stabilized!")
				else:
					_show_toast("استمر! الجهاز يقترب من الاستقرار" if not _is_english else "Keep going! Anchor is charging")
			else:
				_wrong_tool_uses += 1
				_storm_pressure = GameRules.normalize_storm(_storm_pressure + 4.0)
				_show_toast("الأداة غير مناسبة لهذا الجهاز" if not _is_english else "Wrong tool for this anchor")
		else:
			_apply_tool_to_environment(peer_id, tool, player.global_position)

	_publish_game_state()
	_update_anchor_visuals()

func _register_weather_combo(tool: String) -> void:
	var now: int = Time.get_ticks_msec()
	if _combo_last_action_msec == 0 or now - _combo_last_action_msec > WEATHER_COMBO_WINDOW_MSEC:
		_combo_sequence.clear()
	if _combo_sequence.has(tool):
		_combo_sequence.clear()
	_combo_sequence.append(tool)
	_combo_last_action_msec = now

	var combo_id: String = GameRules.resolve_weather_combo(_combo_sequence)
	if combo_id.is_empty():
		var first_tool: String = _tool_display_name(_combo_sequence[0])
		_show_toast(("تم تسجيل %s — اختر أداة مختلفة خلال 9 ثوانٍ" % first_tool) if not _is_english else ("%s registered — use a different tool within 9 seconds" % first_tool))
	else:
		_execute_weather_combo(combo_id)
		if combo_id == "storm_triad":
			_combo_sequence.clear()
			_combo_last_action_msec = 0
	_publish_game_state()

func _execute_weather_combo(combo_id: String) -> void:
	_storm_pressure = GameRules.normalize_storm(_storm_pressure + GameRules.combo_storm_change(combo_id))
	for anchor_index in range(_anchor_progress.size()):
		var bonus: float = GameRules.combo_anchor_bonus(combo_id, anchor_index)
		if bonus <= 0.0 or _anchor_active[anchor_index]:
			continue
		_anchor_progress[anchor_index] = GameRules.advance_progress(_anchor_progress[anchor_index], bonus)
		if _anchor_progress[anchor_index] >= 100.0:
			_anchor_active[anchor_index] = true
	_combo_total += 1
	_update_anchor_visuals()
	_show_toast(_combo_message(combo_id))

func _combo_message(combo_id: String) -> String:
	if _is_english:
		match combo_id:
			"wind_rain":
				return "WEATHER COMBO: WIND + RAIN — Storm -10, Rain Anchor +24"
			"rain_lightning":
				return "WEATHER COMBO: RAIN + LIGHTNING — Storm -10, Lightning Anchor +24"
			"wind_lightning":
				return "WEATHER COMBO: WIND + LIGHTNING — Storm -8, Wind Anchor +24"
			"storm_triad":
				return "SUPER COMBO: ALL THREE TOOLS — Storm -22, All Anchors +18"
	else:
		match combo_id:
			"wind_rain":
				return "تناغم الرياح والمطر! العاصفة -10 وجهاز المطر +24"
			"rain_lightning":
				return "تناغم المطر والبرق! العاصفة -10 وجهاز البرق +24"
			"wind_lightning":
				return "تناغم الرياح والبرق! العاصفة -8 وجهاز الرياح +24"
			"storm_triad":
				return "تناغم خارق! الأدوات الثلاث: العاصفة -22 وجميع الأجهزة +18"
	return "WEATHER COMBO"

func _update_dynamic_weather(delta: float) -> void:
	if _weather_event_type.is_empty():
		_next_weather_event_in -= delta
		if _next_weather_event_in <= 0.0:
			_start_dynamic_weather_event()
		return

	_weather_event_time_left = maxf(_weather_event_time_left - delta, 0.0)
	if _weather_event_type == "wind_gust":
		_weather_event_pulse_timer -= delta
		if _weather_event_pulse_timer <= 0.0:
			_apply_wind_gust()
			_weather_event_pulse_timer = 4.5

	if _weather_event_time_left <= 0.0:
		_weather_event_type = ""
		_weather_event_pulse_timer = 0.0
		_next_weather_event_in = randf_range(38.0, 52.0)
		_show_toast("هدأ الطقس مؤقتاً" if not _is_english else "The weather has settled for now")
		_publish_game_state()

func _start_dynamic_weather_event() -> void:
	var event_choice: int = randi_range(0, 2)
	match event_choice:
		0:
			_weather_event_type = "wind_gust"
		1:
			_weather_event_type = "rain_surge"
		_:
			_weather_event_type = "lightning_surge"
	_weather_event_time_left = GameRules.event_duration(_weather_event_type)
	_weather_event_pulse_timer = 0.0
	_next_weather_event_in = 0.0
	_show_toast(_weather_event_message(_weather_event_type))
	if _weather_event_type == "wind_gust":
		_apply_wind_gust()
	_publish_game_state()

func _weather_event_message(event_type: String) -> String:
	if _is_english:
		match event_type:
			"wind_gust":
				return "DYNAMIC EVENT: WIND GUST — loose cargo and crew may be pushed"
			"rain_surge":
				return "DYNAMIC EVENT: RAIN SURGE — storm pressure is falling"
			"lightning_surge":
				return "DYNAMIC EVENT: LIGHTNING SURGE — storm pressure is rising faster"
	else:
		match event_type:
			"wind_gust":
				return "حدث طقس: هبات رياح قوية — انتبهوا للشحنة والطاقم"
			"rain_surge":
				return "حدث طقس: أمطار غزيرة — ضغط العاصفة ينخفض"
			"lightning_surge":
				return "حدث طقس: اندفاع البرق — ضغط العاصفة يرتفع بسرعة"
	return ""

func _apply_wind_gust() -> void:
	for crate in _crates:
		if not is_instance_valid(crate):
			continue
		var direction: Vector3 = crate.global_position - WEATHER_CONDUIT_POSITION
		direction.y = 0.0
		if direction.length_squared() < 0.01:
			direction = Vector3.RIGHT
		direction = direction.normalized()
		crate.apply_central_impulse(direction * 3.2 + Vector3.UP * 1.1)

	for peer_value in _players.keys():
		var peer_id: int = int(peer_value)
		var player: CharacterBody3D = _players[peer_id] as CharacterBody3D
		if player == null or player.global_position.distance_to(WEATHER_CONDUIT_POSITION) > 12.0:
			continue
		var direction: Vector3 = player.global_position - WEATHER_CONDUIT_POSITION
		direction.y = 0.0
		if direction.length_squared() < 0.01:
			direction = Vector3.RIGHT
		direction = direction.normalized()
		if NetworkService.network_enabled:
			rpc("client_apply_weather_gust", peer_id, direction)
		else:
			client_apply_weather_gust(peer_id, direction)

@rpc("authority", "call_local", "reliable")
func client_apply_weather_gust(peer_id: int, direction: Vector3) -> void:
	if peer_id != multiplayer.get_unique_id():
		return
	var player: CharacterBody3D = _players.get(peer_id) as CharacterBody3D
	if player == null:
		return
	player.velocity += direction * 3.4 + Vector3.UP * 2.2

func _check_for_fallen_players() -> void:
	for peer_value in _players.keys():
		var peer_id: int = int(peer_value)
		var player: CharacterBody3D = _players[peer_id] as CharacterBody3D
		if player != null and player.global_position.y < RESCUE_FALL_HEIGHT:
			_rescue_player(peer_id)

func _rescue_player(peer_id: int) -> void:
	var destination: Vector3 = _spawn_position(peer_id)
	_rescue_count += 1
	_storm_pressure = GameRules.normalize_storm(_storm_pressure + 6.0)
	if NetworkService.network_enabled:
		rpc("client_rescue_player", peer_id, destination, _storm_pressure, _rescue_count)
	else:
		client_rescue_player(peer_id, destination, _storm_pressure, _rescue_count)

@rpc("authority", "call_local", "reliable")
func client_rescue_player(peer_id: int, destination: Vector3, pressure: float, rescue_total: int) -> void:
	var player: CharacterBody3D = _players.get(peer_id) as CharacterBody3D
	if player != null:
		player.global_position = destination
		player.velocity = Vector3.ZERO
	_storm_pressure = GameRules.normalize_storm(pressure)
	_rescue_count = rescue_total
	_show_toast("تم إنقاذ أحد أفراد الطاقم! +6 ضغط عاصفة" if not _is_english else "Crew rescue! +6 storm pressure")

func _apply_tool_to_environment(peer_id: int, tool: String, player_position: Vector3) -> void:
	if tool == "wind":
		var pushed: int = 0
		for crate in _crates:
			if not is_instance_valid(crate):
				continue
			var distance: float = player_position.distance_to(crate.global_position)
			if distance < 9.0:
				var direction: Vector3 = (crate.global_position - player_position).normalized()
				crate.apply_central_impulse(direction * 8.5 + Vector3.UP * 1.8)
				pushed += 1
		if pushed > 0:
			_show_toast("دفعة رياح! الصناديق تتحرك" if not _is_english else "Wind blast! Crates are moving")
		else:
			_show_toast("اقترب من الصناديق أو جهاز الرياح" if not _is_english else "Move closer to crates or the wind anchor")
	elif tool == "rain":
		_storm_pressure = GameRules.normalize_storm(_storm_pressure - 2.5)
		_show_toast("المطر يخفف ضغط العاصفة قليلاً" if not _is_english else "Rain cooled the storm slightly")
	else:
		_show_toast("اقترب من جهاز البرق لتوصيل الطاقة" if not _is_english else "Move near the lightning anchor to charge it")

func _nearest_anchor(position: Vector3) -> int:
	var best_index: int = -1
	var best_distance: float = INF
	for index in range(_anchor_nodes.size()):
		var distance: float = position.distance_to(_anchor_nodes[index].global_position)
		if distance < best_distance:
			best_distance = distance
			best_index = index
	return best_index

func request_extraction() -> void:
	if _mission_finished or _paused:
		return
	if multiplayer.is_server():
		_server_try_extraction(multiplayer.get_unique_id())
	elif NetworkService.network_enabled:
		rpc_id(1, "_server_request_extraction")

@rpc("any_peer", "call_remote", "reliable")
func _server_request_extraction() -> void:
	if multiplayer.is_server():
		_server_try_extraction(multiplayer.get_remote_sender_id())

func _server_try_extraction(peer_id: int) -> void:
	var player: CharacterBody3D = _players.get(peer_id) as CharacterBody3D
	if player == null:
		return
	var distance: float = player.global_position.distance_to(Vector3(0.0, 0.0, 11.0))
	if GameRules.can_extract(GameRules.count_active(_anchor_active), _anchor_active.size(), distance, EXIT_RANGE):
		_finish_mission(true)
	elif GameRules.count_active(_anchor_active) < _anchor_active.size():
		_show_toast("ثبّت أجهزة الطقس الثلاثة أولاً" if not _is_english else "Stabilize all three anchors first")
	else:
		_show_toast("عد إلى منصة السفينة الصفراء" if not _is_english else "Return to the yellow airship pad")

func _publish_game_state() -> void:
	_update_anchor_visuals()
	if NetworkService.network_enabled and multiplayer.is_server():
		rpc("client_receive_game_state", _storm_pressure, _anchor_progress, _anchor_active, _mission_elapsed, _weather_event_type, _weather_event_time_left, _next_weather_event_in, _combo_sequence, _rescue_count, _combo_total)
	_update_hud()

@rpc("authority", "call_remote", "unreliable_ordered")
func client_receive_game_state(pressure: float, progress_values: Array, active_values: Array, elapsed: float, event_type: String, event_time_left: float, next_event_in: float, combo_values: Array, rescue_total: int, combo_total: int) -> void:
	_storm_pressure = GameRules.normalize_storm(pressure)
	_mission_elapsed = maxf(elapsed, 0.0)
	_weather_event_type = event_type
	_weather_event_time_left = maxf(event_time_left, 0.0)
	_next_weather_event_in = maxf(next_event_in, 0.0)
	_rescue_count = rescue_total
	_combo_total = combo_total
	_combo_sequence.clear()
	for value in combo_values:
		if value is String and ["wind", "rain", "lightning"].has(value) and _combo_sequence.size() < 2:
			_combo_sequence.append(value)
	for index in range(mini(_anchor_progress.size(), progress_values.size())):
		_anchor_progress[index] = float(progress_values[index])
		_anchor_active[index] = bool(active_values[index])
	_update_anchor_visuals()
	_update_hud()

func _update_anchor_visuals() -> void:
	for index in range(_anchor_nodes.size()):
		var active: bool = _anchor_active[index]
		var core: MeshInstance3D = _anchor_core_meshes[index]
		var light: OmniLight3D = _anchor_lights[index]
		var color: Color = Color(0.30, 0.88, 0.62) if active else _anchor_base_color(index)
		core.material_override = _material(color, 0.22)
		light.light_color = color
		light.light_energy = 1.15 if active else 0.68
		light.omni_range = 6.0 if active else 4.5

func _anchor_base_color(index: int) -> Color:
	match index:
		0:
			return Color(0.35, 0.86, 0.98)
		1:
			return Color(0.34, 0.72, 0.98)
		_:
			return Color(0.94, 0.82, 0.31)

func _finish_mission(success: bool) -> void:
	if _mission_finished:
		return
	if NetworkService.network_enabled and multiplayer.is_server():
		rpc("client_finish_mission", success, _mission_elapsed, _storm_pressure, _tool_uses, _wrong_tool_uses)
	else:
		client_finish_mission(success, _mission_elapsed, _storm_pressure, _tool_uses, _wrong_tool_uses)

@rpc("authority", "call_local", "reliable")
func client_finish_mission(success: bool, elapsed: float, final_storm: float, tool_uses: int, wrong_uses: int) -> void:
	_mission_finished = true
	_mission_success = success
	_mission_elapsed = elapsed
	_storm_pressure = final_storm
	_profile_runs += 1
	if success:
		_profile_wins += 1
		if _profile_best_time <= 0.0 or elapsed < _profile_best_time:
			_profile_best_time = elapsed
	_save_profile()
	_report_label.text = _report_text(success, elapsed, final_storm, tool_uses, wrong_uses)
	_report_panel.visible = true
	if is_instance_valid(_pause_overlay):
		_pause_overlay.visible = false
	_pause_simulation(true)

func _report_text(success: bool, elapsed: float, final_storm: float, tool_uses: int, wrong_uses: int) -> String:
	var title: String = "نجاح المهمة!" if success else "انتهت العاصفة"
	var subtitle: String = "أعدتم الاستقرار إلى الجزيرة وعاد الطاقم بسلام." if success else "ارتفع ضغط العاصفة قبل اكتمال المهمة."
	var title_en: String = "MISSION COMPLETE!" if success else "STORM COLLAPSE"
	var subtitle_en: String = "The island is stable. The crew returned safely." if success else "Storm pressure reached its limit before extraction."
	var time_text: String = _format_time(elapsed)
	if _is_english:
		return "%s\n%s\n\nTime: %s\nStorm pressure: %d%%\nTool uses: %d\nWrong tools: %d\nWeather combos: %d\nCrew rescues: %d\n\nWins: %d / Runs: %d" % [title_en, subtitle_en, time_text, int(final_storm), tool_uses, wrong_uses, _combo_total, _rescue_count, _profile_wins, _profile_runs]
	return "%s\n%s\n\nالوقت: %s\nضغط العاصفة: %d%%\nاستخدام الأدوات: %d\nالأدوات الخاطئة: %d\nتركيبات الطقس: %d\nعمليات إنقاذ الطاقم: %d\n\nالانتصارات: %d / الجولات: %d" % [title, subtitle, time_text, int(final_storm), tool_uses, wrong_uses, _combo_total, _rescue_count, _profile_wins, _profile_runs]

func _reset_mission() -> void:
	_game_started = true
	_mission_finished = false
	_mission_success = false
	_mission_elapsed = 0.0
	_storm_pressure = 8.0
	_tool_uses = 0
	_wrong_tool_uses = 0
	_combo_sequence.clear()
	_combo_last_action_msec = 0
	_combo_total = 0
	_rescue_count = 0
	_weather_event_type = ""
	_weather_event_time_left = 0.0
	_next_weather_event_in = 28.0
	_weather_event_pulse_timer = 0.0
	_rescue_check_timer = 0.0
	_last_tool_use.clear()
	for index in range(_anchor_progress.size()):
		_anchor_progress[index] = 0.0
		_anchor_active[index] = false
	for peer_value in _players.keys():
		var player: CharacterBody3D = _players[peer_value] as CharacterBody3D
		if player != null:
			player.global_position = _spawn_position(int(peer_value))
			player.velocity = Vector3.ZERO
	_report_panel.visible = false
	_pause_simulation(false)
	_publish_game_state()

func _load_profile() -> void:
	var config := ConfigFile.new()
	var result: int = config.load("user://skyjam_profile.cfg")
	if result != OK:
		return
	if int(config.get_value("meta", "schema_version", 1)) > 1:
		return
	_profile_runs = int(config.get_value("profile", "runs", 0))
	_profile_wins = int(config.get_value("profile", "wins", 0))
	_profile_best_time = float(config.get_value("profile", "best_time", 0.0))

func _save_profile() -> void:
	var config := ConfigFile.new()
	config.set_value("meta", "schema_version", 1)
	config.set_value("profile", "runs", _profile_runs)
	config.set_value("profile", "wins", _profile_wins)
	config.set_value("profile", "best_time", _profile_best_time)
	config.set_value("profile", "updated_unix", int(Time.get_unix_time_from_system()))
	var result: int = config.save("user://skyjam_profile.cfg")
	if result != OK:
		push_warning("Could not save local SKYJAM profile.")

func _build_interface() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "Interface"
	add_child(canvas)

	_ui_root = Control.new()
	_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_root.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_ui_root.mouse_filter = Control.MOUSE_FILTER_PASS
	canvas.add_child(_ui_root)

	_hud_panel = PanelContainer.new()
	_hud_panel.anchor_left = 0.0
	_hud_panel.anchor_top = 0.0
	_hud_panel.anchor_right = 1.0
	_hud_panel.anchor_bottom = 0.0
	_hud_panel.offset_left = 18.0
	_hud_panel.offset_top = 16.0
	_hud_panel.offset_right = -18.0
	_hud_panel.offset_bottom = 92.0
	_style_panel(_hud_panel)
	_ui_root.add_child(_hud_panel)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	_hud_panel.add_child(header)

	if OS.has_feature("android"):
		var qa_badge := Label.new()
		qa_badge.text = "QA BUILD • NOT FOR PUBLIC RELEASE"
		qa_badge.add_theme_font_size_override("font_size", 12)
		qa_badge.add_theme_color_override("font_color", Color(1.0, 0.76, 0.30))
		header.add_child(qa_badge)

	var brand := Label.new()
	brand.text = "SKYJAM"
	brand.add_theme_font_size_override("font_size", 27)
	brand.add_theme_color_override("font_color", Color(0.48, 0.85, 0.97))
	header.add_child(brand)

	_hud_label = Label.new()
	_hud_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_label.add_theme_font_size_override("font_size", 18)
	header.add_child(_hud_label)

	_language_button = _make_button("EN", Vector2(58, 48))
	_language_button.pressed.connect(_toggle_language)
	header.add_child(_language_button)

	_theme_button = _make_button("☼", Vector2(54, 48))
	_theme_button.pressed.connect(_toggle_theme)
	header.add_child(_theme_button)

	_network_button = _make_button("LAN", Vector2(62, 48))
	_network_button.pressed.connect(_toggle_network_panel)
	header.add_child(_network_button)

	_pause_button = _make_button("إيقاف", Vector2(94, 48))
	_pause_button.pressed.connect(_toggle_pause)
	header.add_child(_pause_button)

	var joystick_script_instance: Control = Control.new()
	joystick_script_instance.set_script(JOYSTICK_SCRIPT)
	joystick_script_instance.name = "TouchJoystick"
	joystick_script_instance.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick_script_instance.offset_left = 22.0
	joystick_script_instance.offset_top = -190.0
	joystick_script_instance.offset_right = 186.0
	joystick_script_instance.offset_bottom = -22.0
	_ui_root.add_child(joystick_script_instance)
	joystick_script_instance.connect("vector_changed", Callable(self, "_on_joystick_changed"))
	_joystick = joystick_script_instance
	_joystick.visible = OS.has_feature("android")

	_gameplay_panel = PanelContainer.new()
	_gameplay_panel.anchor_left = 1.0
	_gameplay_panel.anchor_top = 1.0
	_gameplay_panel.anchor_right = 1.0
	_gameplay_panel.anchor_bottom = 1.0
	_gameplay_panel.offset_left = -218.0
	_gameplay_panel.offset_top = -202.0
	_gameplay_panel.offset_right = -18.0
	_gameplay_panel.offset_bottom = -18.0
	_style_panel(_gameplay_panel)
	_ui_root.add_child(_gameplay_panel)

	var tool_grid := GridContainer.new()
	tool_grid.columns = 2
	tool_grid.add_theme_constant_override("h_separation", 8)
	tool_grid.add_theme_constant_override("v_separation", 8)
	_gameplay_panel.add_child(tool_grid)

	_tool_buttons["wind"] = _make_button("ريح  [1]", Vector2(92, 58))
	_tool_buttons["rain"] = _make_button("مطر  [2]", Vector2(92, 58))
	_tool_buttons["lightning"] = _make_button("برق  [3]", Vector2(92, 58))
	_use_button = _make_button("استخدم  [E]", Vector2(92, 58))
	for tool_name in ["wind", "rain", "lightning"]:
		var button: Button = _tool_buttons[tool_name]
		button.pressed.connect(_select_tool.bind(tool_name))
		tool_grid.add_child(button)
	var jump_button := _make_button("قفز", Vector2(92, 58))
	jump_button.button_down.connect(_request_jump)
	tool_grid.add_child(jump_button)
	_use_button.pressed.connect(_on_use_pressed)
	tool_grid.add_child(_use_button)

	_toast_label = Label.new()
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_top = 0.0
	_toast_label.anchor_right = 0.5
	_toast_label.anchor_bottom = 0.0
	_toast_label.offset_left = -250.0
	_toast_label.offset_top = 164.0
	_toast_label.offset_right = 250.0
	_toast_label.offset_bottom = 204.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 20)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	_ui_root.add_child(_toast_label)

	_combo_status_label = Label.new()
	_combo_status_label.anchor_left = 0.22
	_combo_status_label.anchor_top = 0.0
	_combo_status_label.anchor_right = 0.78
	_combo_status_label.anchor_bottom = 0.0
	_combo_status_label.offset_top = 100.0
	_combo_status_label.offset_bottom = 132.0
	_combo_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_status_label.add_theme_font_size_override("font_size", 16)
	_combo_status_label.add_theme_color_override("font_color", Color(0.73, 0.92, 1.0))
	_ui_root.add_child(_combo_status_label)

	_event_status_label = Label.new()
	_event_status_label.anchor_left = 0.22
	_event_status_label.anchor_top = 0.0
	_event_status_label.anchor_right = 0.78
	_event_status_label.anchor_bottom = 0.0
	_event_status_label.offset_top = 132.0
	_event_status_label.offset_bottom = 162.0
	_event_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_status_label.add_theme_font_size_override("font_size", 15)
	_event_status_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.43))
	_ui_root.add_child(_event_status_label)

	_build_network_panel()
	_build_report_panel()
	_build_menu_and_loading()
	_build_pause_overlay()
	_hud_panel.visible = false
	_gameplay_panel.visible = false
	_joystick.visible = false
	_toast_label.visible = false
	_combo_status_label.visible = false
	_event_status_label.visible = false
	_style_panel(_hud_panel)
	_refresh_interface()

func _build_menu_and_loading() -> void:
	_menu_ui = MENU_UI_SCRIPT.new() as Control
	_menu_ui.name = "SKYJAMMenuUI"
	_ui_root.add_child(_menu_ui)
	_menu_ui.connect("start_requested", Callable(self, "_start_mission"))
	_menu_ui.connect("multiplayer_requested", Callable(self, "_open_network_from_menu"))
	_menu_ui.connect("language_changed", Callable(self, "_on_menu_language_changed"))
	_menu_ui.connect("appearance_changed", Callable(self, "_on_menu_theme_changed"))

func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	_ui_root.add_child(_pause_overlay)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.025, 0.06, 0.78)
	_pause_overlay.add_child(shade)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -220.0
	panel.offset_top = -145.0
	panel.offset_right = 220.0
	panel.offset_bottom = 145.0
	_style_panel(panel)
	_pause_overlay.add_child(panel)

	var content_box := VBoxContainer.new()
	content_box.add_theme_constant_override("separation", 14)
	panel.add_child(content_box)

	var title := Label.new()
	title.text = "توقف مؤقت" 
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	content_box.add_child(title)

	var resume_button := _make_button("متابعة المغامرة", Vector2(260, 54))
	resume_button.pressed.connect(_toggle_pause)
	content_box.add_child(resume_button)

	var menu_button := _make_button("العودة إلى القائمة الرئيسية", Vector2(260, 54))
	menu_button.pressed.connect(_return_to_main_menu)
	content_box.add_child(menu_button)

func _start_mission() -> void:
	if _world_loading:
		return
	if not _world_initialized:
		_world_loading = true
		if is_instance_valid(_menu_ui):
			_menu_ui.call("show_loading_screen", "جاري تجهيز الجزيرة وطاقم الطقس")
		await get_tree().process_frame
		await get_tree().process_frame
		_ensure_world_initialized()
		await get_tree().process_frame
		if is_instance_valid(_menu_ui):
			_menu_ui.call("finish_loading_screen")
		_world_loading = false
	elif _paused or _mission_finished:
		_reset_mission()
	_game_started = true
	_paused = false
	_mission_finished = false
	if is_instance_valid(_menu_ui):
		_menu_ui.visible = false
	if is_instance_valid(_network_panel):
		_network_panel.visible = false
	if is_instance_valid(_report_panel):
		_report_panel.visible = false
	if is_instance_valid(_pause_overlay):
		_pause_overlay.visible = false
	_hud_panel.visible = true
	_gameplay_panel.visible = true
	_toast_label.visible = true
	_combo_status_label.visible = true
	_event_status_label.visible = true
	_joystick.visible = OS.has_feature("android")
	for player_value in _players.values():
		if is_instance_valid(player_value):
			player_value.set_physics_process(true)
	_pause_simulation(false)
	_update_hud()

func _open_network_from_menu() -> void:
	if is_instance_valid(_menu_ui):
		_menu_ui.visible = false
	_network_panel.visible = true

func _close_network_panel() -> void:
	_network_panel.visible = false
	if not _game_started and is_instance_valid(_menu_ui):
		_menu_ui.visible = true

func _on_menu_language_changed(value: bool) -> void:
	_is_english = value
	_refresh_interface()

func _on_menu_theme_changed(value: bool) -> void:
	_light_theme = value
	_refresh_interface()

func _return_to_main_menu() -> void:
	_game_started = false
	_paused = true
	_pause_simulation(true)
	if is_instance_valid(_pause_overlay):
		_pause_overlay.visible = false
	_hud_panel.visible = false
	_gameplay_panel.visible = false
	_joystick.visible = false
	_toast_label.visible = false
	_combo_status_label.visible = false
	_event_status_label.visible = false
	if is_instance_valid(_menu_ui):
		_menu_ui.visible = true

func _build_network_panel() -> void:
	_network_panel = PanelContainer.new()
	_network_panel.set_anchors_preset(Control.PRESET_CENTER)
	_network_panel.offset_left = -220.0
	_network_panel.offset_top = -142.0
	_network_panel.offset_right = 220.0
	_network_panel.offset_bottom = 142.0
	_style_panel(_network_panel)
	_ui_root.add_child(_network_panel)
	_network_panel.visible = false

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	_network_panel.add_child(content)

	var title := Label.new()
	title.text = "اختبار الشبكة المحلية  /  LAN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	content.add_child(title)

	_ip_input = LineEdit.new()
	_ip_input.text = "192.168.1.10"
	_ip_input.placeholder_text = "عنوان IP للمضيف"
	content.add_child(_ip_input)

	_network_status_label = Label.new()
	_network_status_label.text = "المنفذ UDP: 24567"
	_network_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_network_status_label)

	var row := HBoxContainer.new()
	content.add_child(row)

	var host_button := _make_button("استضافة", Vector2(120, 52))
	host_button.pressed.connect(_host_lan_game)
	row.add_child(host_button)

	var join_button := _make_button("انضمام", Vector2(120, 52))
	join_button.pressed.connect(_join_lan_game)
	row.add_child(join_button)

	var close_button := _make_button("إغلاق", Vector2(120, 52))
	close_button.pressed.connect(_close_network_panel)
	content.add_child(close_button)

func _build_report_panel() -> void:
	_report_panel = PanelContainer.new()
	_report_panel.set_anchors_preset(Control.PRESET_CENTER)
	_report_panel.offset_left = -270.0
	_report_panel.offset_top = -205.0
	_report_panel.offset_right = 270.0
	_report_panel.offset_bottom = 205.0
	_style_panel(_report_panel)
	_ui_root.add_child(_report_panel)
	_report_panel.visible = false

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	_report_panel.add_child(content)

	var title := Label.new()
	title.text = "INCIDENT REPORT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color(0.48, 0.85, 0.97))
	content.add_child(title)

	_report_label = Label.new()
	_report_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_label.add_theme_font_size_override("font_size", 18)
	content.add_child(_report_label)

	var restart_button := _make_button("جولة جديدة", Vector2(220, 54))
	restart_button.pressed.connect(_request_restart)
	content.add_child(restart_button)

func _make_button(text_value: String, minimum_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = minimum_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 17)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.20, 0.30, 0.96)
	normal.border_color = Color(0.27, 0.52, 0.66)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 9.0
	normal.content_margin_right = 9.0
	normal.content_margin_top = 5.0
	normal.content_margin_bottom = 5.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.15, 0.34, 0.47, 1.0)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.20, 0.48, 0.57, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	return button

func _style_panel(panel: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.09, 0.15, 0.90) if not _light_theme else Color(0.92, 0.96, 0.98, 0.94)
	style.border_color = Color(0.24, 0.52, 0.66, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 9.0
	style.content_margin_bottom = 9.0
	panel.add_theme_stylebox_override("panel", style)

func _on_joystick_changed(value: Vector2) -> void:
	var player: CharacterBody3D = _players.get(multiplayer.get_unique_id()) as CharacterBody3D
	if player != null:
		player.call("set_mobile_move", value)

func _request_jump() -> void:
	var player: CharacterBody3D = _players.get(multiplayer.get_unique_id()) as CharacterBody3D
	if player != null:
		player.call("request_mobile_jump")

func _select_tool(tool_name: String) -> void:
	_selected_tool = tool_name
	_update_hud()

func _on_use_pressed() -> void:
	var player: CharacterBody3D = _players.get(multiplayer.get_unique_id()) as CharacterBody3D
	if player == null:
		return
	var distance_to_exit: float = player.global_position.distance_to(Vector3(0.0, 0.0, 11.0))
	if GameRules.count_active(_anchor_active) == _anchor_active.size() and distance_to_exit <= EXIT_RANGE + 1.0:
		request_extraction()
	else:
		request_tool_use(_selected_tool)

func _toggle_network_panel() -> void:
	if not _game_started:
		_open_network_from_menu()
	else:
		_network_panel.visible = not _network_panel.visible

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1:
			_select_tool("wind")
		KEY_2:
			_select_tool("rain")
		KEY_3:
			_select_tool("lightning")
		KEY_E:
			_on_use_pressed()
		KEY_ESCAPE:
			if _network_panel != null and _network_panel.visible:
				_close_network_panel()
			else:
				_toggle_pause()

func _toggle_pause() -> void:
	if _mission_finished or not _game_started:
		return
	_paused = not _paused
	_pause_simulation(_paused)
	if is_instance_valid(_pause_overlay):
		_pause_overlay.visible = _paused
	_update_hud()

func _pause_simulation(value: bool) -> void:
	_paused = value
	for player_value in _players.values():
		var player: Node = player_value
		if is_instance_valid(player):
			player.set_physics_process(not value)
	if _pause_button != null:
		_pause_button.text = ("متابعة" if not _is_english else "Resume") if value else ("إيقاف" if not _is_english else "Pause")

func _toggle_language() -> void:
	_is_english = not _is_english
	if is_instance_valid(_menu_ui):
		_menu_ui.call("set_language", _is_english)
	_refresh_interface()

func _toggle_theme() -> void:
	_light_theme = not _light_theme
	if is_instance_valid(_menu_ui):
		_menu_ui.call("set_menu_theme", _light_theme)
	_refresh_interface()

func _refresh_interface() -> void:
	if not is_instance_valid(_ui_root):
		return
	_ui_root.layout_direction = Control.LAYOUT_DIRECTION_LTR if _is_english else Control.LAYOUT_DIRECTION_RTL
	_language_button.text = "AR" if _is_english else "EN"
	_theme_button.text = "☾" if _light_theme else "☼"
	_pause_button.text = ("Resume" if _paused else "Pause") if _is_english else ("متابعة" if _paused else "إيقاف")
	_use_button.text = "USE  [E]" if _is_english else "استخدم  [E]"
	_tool_buttons["wind"].text = "WIND  [1]" if _is_english else "ريح  [1]"
	_tool_buttons["rain"].text = "RAIN  [2]" if _is_english else "مطر  [2]"
	_tool_buttons["lightning"].text = "BOLT  [3]" if _is_english else "برق  [3]"
	_style_panel(_hud_panel)
	_style_panel(_network_panel)
	_style_panel(_report_panel)
	_update_hud()

func _update_hud() -> void:
	if _hud_label == null:
		return
	var active_count: int = GameRules.count_active(_anchor_active)
	var storm_text: String = "العاصفة %d%%" % int(_storm_pressure)
	var objectives_text: String = "الأجهزة %d/3" % active_count
	var time_text: String = _format_time(_mission_elapsed)
	var tool_text: String = _tool_display_name(_selected_tool)
	if _is_english:
		_hud_label.text = "STORM %d%%     ANCHORS %d/3     TIME %s     TOOL %s" % [int(_storm_pressure), active_count, time_text, tool_text]
	else:
		_hud_label.text = "%s     %s     الوقت %s     الأداة %s" % [storm_text, objectives_text, time_text, tool_text]

	if is_instance_valid(_combo_status_label):
		if _combo_sequence.is_empty():
			_combo_status_label.text = "WEATHER CONDUIT: combine two different tools" if _is_english else "منصة التناغم: ادمج أداتين مختلفتين قرب البلورة"
		elif _combo_sequence.size() == 1:
			var first_tool: String = _tool_display_name(_combo_sequence[0])
			_combo_status_label.text = ("Combo: %s — add another tool within 9s" % first_tool) if _is_english else ("بدأ التناغم بـ %s — أضف أداة مختلفة خلال 9 ثوانٍ" % first_tool)
		else:
			var first_name: String = _tool_display_name(_combo_sequence[0])
			var second_name: String = _tool_display_name(_combo_sequence[1])
			_combo_status_label.text = ("%s + %s ready — add the third tool for SUPER COMBO" % [first_name, second_name]) if _is_english else ("%s + %s اكتمل — أضف الأداة الثالثة لتناغم خارق" % [first_name, second_name])

	if is_instance_valid(_event_status_label):
		if not _weather_event_type.is_empty():
			var seconds_left: int = int(ceil(_weather_event_time_left))
			_event_status_label.text = "%s  •  %ds" % [_weather_event_display_name(_weather_event_type), seconds_left]
		else:
			var next_seconds: int = int(ceil(maxf(_next_weather_event_in, 0.0)))
			_event_status_label.text = ("NEXT WEATHER EVENT IN %ds" % next_seconds) if _is_english else ("الحدث الجوي التالي خلال %d ثانية" % next_seconds)

func _weather_event_display_name(event_type: String) -> String:
	if _is_english:
		match event_type:
			"wind_gust":
				return "WIND GUST"
			"rain_surge":
				return "RAIN SURGE"
			"lightning_surge":
				return "LIGHTNING SURGE"
	else:
		match event_type:
			"wind_gust":
				return "هبات رياح قوية"
			"rain_surge":
				return "أمطار غزيرة"
			"lightning_surge":
				return "اندفاع البرق"
	return ""

func _tool_display_name(tool: String) -> String:
	if _is_english:
		match tool:
			"wind":
				return "WIND"
			"rain":
				return "RAIN"
			_:
				return "LIGHTNING"
	match tool:
		"wind":
			return "ريح"
		"rain":
			return "مطر"
		_:
			return "برق"

func _format_time(seconds: float) -> String:
	var total_seconds: int = int(seconds)
	return "%02d:%02d" % [int(total_seconds / 60), total_seconds % 60]

func _show_toast(arabic_text: String) -> void:
	if _toast_label == null:
		return
	_toast_label.text = arabic_text
	if _is_english:
		_toast_label.text = _translate_to_english(arabic_text)

func _translate_to_english(arabic_text: String) -> String:
	var translations := {
		"تم تثبيت جهاز الطقس!": "Weather Anchor stabilized!",
		"استمر! الجهاز يقترب من الاستقرار": "Keep going! Anchor is charging",
		"الأداة غير مناسبة لهذا الجهاز": "Wrong tool for this anchor",
		"هذا الجهاز يعمل بالفعل": "This anchor is already stable",
		"دفعة رياح! الصناديق تتحرك": "Wind blast! Crates are moving",
		"اقترب من الصناديق أو جهاز الرياح": "Move closer to crates or the wind anchor",
		"المطر يخفف ضغط العاصفة قليلاً": "Rain cooled the storm slightly",
		"اقترب من جهاز البرق لتوصيل الطاقة": "Move near the lightning anchor to charge it",
		"ثبّت أجهزة الطقس الثلاثة أولاً": "Stabilize all three anchors first",
		"عد إلى منصة السفينة الصفراء": "Return to the yellow airship pad",
		"هدأ الطقس مؤقتاً": "The weather has settled for now",
		"حدث طقس: هبات رياح قوية — انتبهوا للشحنة والطاقم": "DYNAMIC EVENT: WIND GUST — loose cargo and crew may be pushed",
		"حدث طقس: أمطار غزيرة — ضغط العاصفة ينخفض": "DYNAMIC EVENT: RAIN SURGE — storm pressure is falling",
		"حدث طقس: اندفاع البرق — ضغط العاصفة يرتفع بسرعة": "DYNAMIC EVENT: LIGHTNING SURGE — storm pressure is rising faster",
		"تم إنقاذ أحد أفراد الطاقم! +6 ضغط عاصفة": "Crew rescue! +6 storm pressure"
	}
	return str(translations.get(arabic_text, arabic_text))

func _network_status(text_value: String) -> void:
	if _network_status_label != null:
		_network_status_label.text = text_value

func _host_lan_game() -> void:
	_ensure_world_initialized()
	var result: int = NetworkService.host_game()
	if result == OK:
		_clear_players()
		_spawn_player(1)
		_start_mission()
		_network_status("أنت المضيف. شارك عنوان IP المحلي مع أصدقائك." if not _is_english else "Hosting. Share your local IP with friends.")
	else:
		_network_status("تعذر إنشاء الغرفة: %d" % result)

func _join_lan_game() -> void:
	_ensure_world_initialized()
	var result: int = NetworkService.join_game(_ip_input.text)
	if result == OK:
		_network_status("جارٍ الاتصال..." if not _is_english else "Connecting...")
	else:
		_network_status("عنوان IP أو إعداد الاتصال غير صالح." if not _is_english else "Invalid IP or connection settings.")

func _request_restart() -> void:
	if NetworkService.network_enabled and not multiplayer.is_server():
		rpc_id(1, "_server_request_restart")
	elif NetworkService.network_enabled and multiplayer.is_server():
		_reset_mission()
		rpc("client_restart_mission")
	else:
		_reset_mission()

@rpc("any_peer", "call_remote", "reliable")
func _server_request_restart() -> void:
	if multiplayer.is_server():
		_reset_mission()
		if NetworkService.network_enabled:
			rpc("client_restart_mission")

@rpc("authority", "call_remote", "reliable")
func client_restart_mission() -> void:
	_reset_mission()

func _material(color: Color, roughness: float = 0.82) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
