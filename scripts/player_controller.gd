extends CharacterBody3D

const MOVE_SPEED: float = 6.0
const GROUND_ACCELERATION: float = 28.0
const AIR_ACCELERATION: float = 10.0
const JUMP_VELOCITY: float = 7.0
const MOUSE_SENSITIVITY: float = 0.0025
const TOUCH_SENSITIVITY: float = 0.0045

@onready var camera_pivot: Node3D = $CameraPivot
@onready var body_mesh: MeshInstance3D = $BodyMesh

var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _mobile_move: Vector2 = Vector2.ZERO
var _mobile_jump_requested: bool = false
var _look_pointer: int = -1
var _network_tick: float = 0.0

func _ready() -> void:
	set_multiplayer_authority(int(name.get_slice("_", 1)), true)
	var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
	camera.current = is_multiplayer_authority()

func set_mobile_move(value: Vector2) -> void:
	_mobile_move = value.limit_length(1.0)

func request_mobile_jump() -> void:
	_mobile_jump_requested = true

func set_body_color(color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	body_mesh.material_override = material

func _input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	if event is InputEventScreenTouch:
		var viewport_size: Vector2 = get_viewport().get_visible_rect().size
		if event.pressed:
			if event.position.x > viewport_size.x * 0.52 and event.position.y > viewport_size.y * 0.16 and event.position.y < viewport_size.y * 0.72 and _look_pointer == -1:
				_look_pointer = event.index
		elif event.index == _look_pointer:
			_look_pointer = -1
	elif event is InputEventScreenDrag and event.index == _look_pointer:
		_apply_look(event.relative * TOUCH_SENSITIVITY)

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative * MOUSE_SENSITIVITY)

func _apply_look(delta_look: Vector2) -> void:
	rotate_y(-delta_look.x)
	camera_pivot.rotate_x(-delta_look.y)
	camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-55.0), deg_to_rad(28.0))

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump") or _mobile_jump_requested:
		velocity.y = JUMP_VELOCITY
	_mobile_jump_requested = false

	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if _mobile_move.length() > 0.08:
		input_vector = _mobile_move

	var movement_direction: Vector3 = global_basis * Vector3(input_vector.x, 0.0, input_vector.y)
	movement_direction.y = 0.0
	movement_direction = movement_direction.normalized()

	var acceleration: float = GROUND_ACCELERATION if is_on_floor() else AIR_ACCELERATION
	if movement_direction.length_squared() > 0.001:
		velocity.x = move_toward(velocity.x, movement_direction.x * MOVE_SPEED, acceleration * delta)
		velocity.z = move_toward(velocity.z, movement_direction.z * MOVE_SPEED, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

	move_and_slide()

	if NetworkService.network_enabled:
		_network_tick += delta
		if _network_tick >= 0.05:
			_network_tick = 0.0
			var game: Node = get_tree().current_scene
			if game != null and game.has_method("submit_player_state"):
				game.submit_player_state(get_multiplayer_authority(), global_position, rotation.y, camera_pivot.rotation.x)
