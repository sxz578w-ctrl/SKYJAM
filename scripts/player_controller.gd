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
var _hat_material: StandardMaterial3D
var _scarf_material: StandardMaterial3D
var _backpack_material: StandardMaterial3D
var _skin_material: StandardMaterial3D

func _ready() -> void:
	set_multiplayer_authority(int(name.get_slice("_", 1)), true)
	var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
	camera.current = is_multiplayer_authority()
	_build_character_details()

func set_mobile_move(value: Vector2) -> void:
	_mobile_move = value.limit_length(1.0)

func request_mobile_jump() -> void:
	_mobile_jump_requested = true

func set_body_color(color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	body_mesh.material_override = material
	if _hat_material != null:
		_hat_material.albedo_color = color.darkened(0.24)
	if _scarf_material != null:
		_scarf_material.albedo_color = color.lightened(0.28)
	if _backpack_material != null:
		_backpack_material.albedo_color = color.darkened(0.48)

func _build_character_details() -> void:
	_skin_material = _make_character_material(Color(0.88, 0.65, 0.47))
	_hat_material = _make_character_material(Color(0.19, 0.48, 0.70))
	_scarf_material = _make_character_material(Color(0.91, 0.43, 0.25))
	_backpack_material = _make_character_material(Color(0.18, 0.25, 0.34))
	var dark_material := _make_character_material(Color(0.075, 0.12, 0.18))
	var leather_material := _make_character_material(Color(0.37, 0.23, 0.16))
	var eye_material := _make_character_material(Color(0.025, 0.05, 0.09))
	var shine_material := _make_character_material(Color(0.91, 0.95, 1.0), 0.25)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.31
	head_mesh.height = 0.62
	_add_character_part(head_mesh, _skin_material, Vector3(0.0, 1.82, 0.0))

	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.315
	hair_mesh.height = 0.38
	_add_character_part(hair_mesh, dark_material, Vector3(0.0, 2.02, 0.065), Vector3(1.0, 0.62, 1.0))

	var hat_brim := CylinderMesh.new()
	hat_brim.top_radius = 0.36
	hat_brim.bottom_radius = 0.43
	hat_brim.height = 0.10
	hat_brim.radial_segments = 16
	_add_character_part(hat_brim, _hat_material, Vector3(0.0, 2.13, 0.0))

	var hat_crown := CylinderMesh.new()
	hat_crown.top_radius = 0.20
	hat_crown.bottom_radius = 0.28
	hat_crown.height = 0.31
	hat_crown.radial_segments = 12
	_add_character_part(hat_crown, _hat_material, Vector3(0.0, 2.32, 0.02))

	var backpack_mesh := BoxMesh.new()
	backpack_mesh.size = Vector3(0.56, 0.70, 0.30)
	_add_character_part(backpack_mesh, _backpack_material, Vector3(0.0, 1.04, 0.43), Vector3.ONE, Vector3(0.0, 0.0, 0.0))

	var backpack_flap := BoxMesh.new()
	backpack_flap.size = Vector3(0.42, 0.19, 0.08)
	_add_character_part(backpack_flap, leather_material, Vector3(0.0, 1.36, 0.60))

	var scarf_mesh := BoxMesh.new()
	scarf_mesh.size = Vector3(0.64, 0.16, 0.31)
	_add_character_part(scarf_mesh, _scarf_material, Vector3(0.0, 1.48, 0.0))

	var arm_mesh := CylinderMesh.new()
	arm_mesh.top_radius = 0.13
	arm_mesh.bottom_radius = 0.15
	arm_mesh.height = 0.68
	arm_mesh.radial_segments = 10
	_add_character_part(arm_mesh, _hat_material, Vector3(-0.46, 1.18, 0.0), Vector3.ONE, Vector3(0.0, 0.0, deg_to_rad(78.0)))
	_add_character_part(arm_mesh, _hat_material, Vector3(0.46, 1.18, 0.0), Vector3.ONE, Vector3(0.0, 0.0, deg_to_rad(-78.0)))

	var glove_mesh := SphereMesh.new()
	glove_mesh.radius = 0.15
	glove_mesh.height = 0.30
	_add_character_part(glove_mesh, dark_material, Vector3(-0.76, 0.96, -0.02))
	_add_character_part(glove_mesh, dark_material, Vector3(0.76, 0.96, -0.02))

	var boot_mesh := BoxMesh.new()
	boot_mesh.size = Vector3(0.34, 0.28, 0.48)
	_add_character_part(boot_mesh, dark_material, Vector3(-0.22, 0.13, -0.04))
	_add_character_part(boot_mesh, dark_material, Vector3(0.22, 0.13, -0.04))

	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.045
	eye_mesh.height = 0.09
	_add_character_part(eye_mesh, eye_material, Vector3(-0.115, 1.86, -0.275))
	_add_character_part(eye_mesh, eye_material, Vector3(0.115, 1.86, -0.275))

	var glint_mesh := SphereMesh.new()
	glint_mesh.radius = 0.016
	glint_mesh.height = 0.032
	_add_character_part(glint_mesh, shine_material, Vector3(-0.13, 1.88, -0.313))
	_add_character_part(glint_mesh, shine_material, Vector3(0.10, 1.88, -0.313))

	var belt_mesh := BoxMesh.new()
	belt_mesh.size = Vector3(0.52, 0.10, 0.50)
	_add_character_part(belt_mesh, leather_material, Vector3(0.0, 0.76, 0.0))

func _add_character_part(mesh: Mesh, material: Material, local_position: Vector3, part_scale: Vector3 = Vector3.ONE, part_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = local_position
	part.scale = part_scale
	part.rotation = part_rotation
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(part)
	return part

func _make_character_material(color: Color, roughness: float = 0.78) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func display_emote(emote_id: String) -> void:
	var emote_text := ""
	match emote_id:
		"wave":
			emote_text = "👋"
		"cheer":
			emote_text = "✨"
		"point":
			emote_text = "➜"
		"laugh":
			emote_text = "HA!"
		_:
			return
	var bubble := Label3D.new()
	bubble.name = "CrewEmote"
	bubble.text = emote_text
	bubble.position = Vector3(0.0, 2.65, 0.0)
	bubble.font_size = 82
	bubble.pixel_size = 0.006
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.modulate = Color(1.0, 0.88, 0.42)
	add_child(bubble)

	var animation := create_tween()
	animation.set_parallel(true)
	animation.tween_property(bubble, "position:y", 3.85, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	animation.tween_property(bubble, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	animation.chain().tween_callback(bubble.queue_free)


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
