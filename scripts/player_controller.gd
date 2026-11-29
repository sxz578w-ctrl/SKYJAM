extends CharacterBody3D

const MOVE_SPEED: float = 6.0
const JUMP_VELOCITY: float = 5.0
const LOOK_SENSITIVITY: float = 0.003
const TOUCH_LOOK_SENSITIVITY: float = 0.006
const TOUCH_JOYSTICK_RADIUS: float = 110.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var body_mesh: MeshInstance3D = $BodyMesh

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var move_touch_id: int = -1
var look_touch_id: int = -1
var move_touch_origin: Vector2 = Vector2.ZERO
var move_touch_position: Vector2 = Vector2.ZERO
var touch_jump_requested: bool = false

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	collision_shape.shape = capsule

	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.8
	body_mesh.mesh = mesh
	body_mesh.position.y = 0.9

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var screen_width := get_viewport().get_visible_rect().size.x
		if event.pressed:
			if event.position.x < screen_width * 0.48 and move_touch_id == -1:
				move_touch_id = event.index
				move_touch_origin = event.position
				move_touch_position = event.position
			elif event.position.x >= screen_width * 0.52 and look_touch_id == -1:
				look_touch_id = event.index
				if event.position.y >= get_viewport().get_visible_rect().size.y * 0.78:
					touch_jump_requested = true
		else:
			if event.index == move_touch_id:
				move_touch_id = -1
				move_touch_position = move_touch_origin
			if event.index == look_touch_id:
				look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == move_touch_id:
			move_touch_position = event.position
		elif event.index == look_touch_id:
			rotate_y(-event.relative.x * TOUCH_LOOK_SENSITIVITY)
			camera_pivot.rotate_x(-event.relative.y * TOUCH_LOOK_SENSITIVITY)
			camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-65), deg_to_rad(35))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * LOOK_SENSITIVITY)
		camera_pivot.rotate_x(-event.relative.y * LOOK_SENSITIVITY)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-65), deg_to_rad(35))

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if (Input.is_action_just_pressed("jump") or touch_jump_requested) and is_on_floor():
		velocity.y = JUMP_VELOCITY
	touch_jump_requested = false

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if move_touch_id != -1:
		input_vector = (move_touch_position - move_touch_origin) / TOUCH_JOYSTICK_RADIUS
		input_vector = input_vector.limit_length(1.0)

	var direction := (transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	if direction:
		velocity.x = direction.x * MOVE_SPEED
		velocity.z = direction.z * MOVE_SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED)
		velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED)

	move_and_slide()
