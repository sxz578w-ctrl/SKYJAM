extends Node3D

# Procedural production-pass model based on the approved SKYJAM airship sheet.
# The model is built from native meshes so the project has no external asset dependency.

const GOLD := Color(0.78, 0.49, 0.19)
const BRIGHT_GOLD := Color(0.96, 0.70, 0.31)
const DARK_WOOD := Color(0.20, 0.105, 0.065)
const WOOD := Color(0.39, 0.22, 0.12)
const LIGHT_WOOD := Color(0.61, 0.37, 0.19)
const CANVAS := Color(0.88, 0.76, 0.59)
const NAVY := Color(0.035, 0.13, 0.27)
const GLASS := Color(0.08, 0.55, 0.78)
const METAL := Color(0.19, 0.24, 0.30)

var _rotors: Array[Node3D] = []
var _base_y: float = 0.0
var _phase: float = 0.0

func _ready() -> void:
	_base_y = position.y
	_build_airship()
	set_process(true)

func _process(delta: float) -> void:
	_phase += delta
	position.y = _base_y + sin(_phase * 0.72) * 0.045
	rotation.z = sin(_phase * 0.43) * 0.008
	for rotor in _rotors:
		if is_instance_valid(rotor):
			rotor.rotation.x += delta * 5.2

func _build_airship() -> void:
	name = "SKYJAM_Final_Airship"
	_build_envelope()
	_build_frame_and_gondola()
	_build_walkable_collision()
	_build_decks_and_rooms()
	_build_propulsion()
	_build_tail_and_fins()
	_build_lighting_and_signage()

func _material(color: Color, metallic: float = 0.0, roughness: float = 0.78) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _add_mesh(mesh: Mesh, node_name: String, parent: Node3D, local_position: Vector3, local_scale: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = local_position
	instance.scale = local_scale
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _box(parent: Node3D, node_name: String, size: Vector3, local_position: Vector3, material: Material, local_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := _add_mesh(mesh, node_name, parent, local_position, Vector3.ONE, material)
	instance.rotation = local_rotation
	return instance

func _cylinder(parent: Node3D, node_name: String, radius: float, height: float, local_position: Vector3, material: Material, radial_segments: int = 16, local_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = radial_segments
	var instance := _add_mesh(mesh, node_name, parent, local_position, Vector3.ONE, material)
	instance.rotation = local_rotation
	return instance

func _sphere(parent: Node3D, node_name: String, radius: float, height: float, local_position: Vector3, local_scale: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	return _add_mesh(mesh, node_name, parent, local_position, local_scale, material)

func _torus(parent: Node3D, node_name: String, inner_radius: float, outer_radius: float, local_position: Vector3, local_scale: Vector3, material: Material, local_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.ring_segments = 28
	mesh.rings = 12
	var instance := _add_mesh(mesh, node_name, parent, local_position, local_scale, material)
	instance.rotation = local_rotation
	return instance

func _label(parent: Node3D, text_value: String, local_position: Vector3, font_size_value: int, color: Color, billboard: bool = false) -> Label3D:
	var label := Label3D.new()
	label.text = text_value
	label.position = local_position
	label.font_size = font_size_value
	label.pixel_size = 0.004
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	parent.add_child(label)
	return label

func _light(parent: Node3D, local_position: Vector3, color: Color, energy: float, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = local_position
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	parent.add_child(lamp)

func _build_envelope() -> void:
	var envelope := Node3D.new()
	envelope.name = "Lift_Envelope_24m"
	envelope.position = Vector3(0.0, 6.45, 0.0)
	add_child(envelope)

	_sphere(envelope, "Cream_Canvas_Envelope", 1.0, 2.0, Vector3.ZERO, Vector3(3.15, 2.25, 7.55), _material(CANVAS, 0.0, 0.92))
	_sphere(envelope, "Nose_Cap", 0.98, 1.95, Vector3(0.0, 0.0, -7.2), Vector3(0.75, 0.82, 0.65), _material(LIGHT_WOOD, 0.26, 0.48))
	_sphere(envelope, "Tail_Cap", 0.98, 1.95, Vector3(0.0, 0.0, 7.2), Vector3(0.65, 0.72, 0.55), _material(CANVAS, 0.0, 0.9))

	# Alternating canvas bands and brass pressure hoops along the long envelope.
	for index in range(11):
		var z_pos := -6.8 + float(index) * 1.36
		var hoop := _torus(envelope, "Brass_Envelope_Rib_%02d" % index, 0.96, 1.015, Vector3(0.0, 0.0, z_pos), Vector3(3.08, 2.20, 1.0), _material(BRIGHT_GOLD, 0.74, 0.32), Vector3(PI * 0.5, 0.0, 0.0))
		hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for side in [-1.0, 1.0]:
		_box(envelope, "Blue_Canvas_Panel_%s" % str(side), Vector3(0.16, 1.92, 3.35), Vector3(side * 2.64, -0.02, -3.2), _material(NAVY, 0.08, 0.84), Vector3(0.0, 0.0, side * -0.06))
		_box(envelope, "Blue_Canvas_Panel_Rear_%s" % str(side), Vector3(0.16, 1.82, 2.65), Vector3(side * 2.59, -0.02, 3.3), _material(NAVY, 0.08, 0.84), Vector3(0.0, 0.0, side * 0.06))
		_box(envelope, "Canvas_Seam_%s" % str(side), Vector3(0.22, 0.055, 13.2), Vector3(side * 2.78, 0.0, 0.0), _material(BRIGHT_GOLD, 0.58, 0.4))

	for x_side in [-1.0, 1.0]:
		for z_pos in [-5.8, -3.4, -1.0, 1.4, 3.8, 6.0]:
			var tether := _cylinder(envelope, "Envelope_Tether", 0.045, 2.85, Vector3(x_side * 2.0, -2.48, z_pos), _material(DARK_WOOD, 0.12, 0.72), 8)
			tether.rotation.z = x_side * -0.19

	_label(envelope, "☠", Vector3(0.0, 0.12, -0.7), 104, Color(0.12, 0.09, 0.14), true)
	_label(envelope, "SKYJAM", Vector3(0.0, -0.92, -0.8), 26, Color(0.10, 0.12, 0.18), true)

func _build_frame_and_gondola() -> void:
	var frame := Node3D.new()
	frame.name = "Timber_Gondola_Frame"
	add_child(frame)

	_sphere(frame, "Sculpted_Wood_Hull", 1.0, 2.0, Vector3(0.0, 1.25, 0.0), Vector3(2.22, 0.95, 6.75), _material(DARK_WOOD, 0.08, 0.58))
	_box(frame, "Main_Deck_Platform", Vector3(4.45, 0.25, 13.4), Vector3(0.0, 1.92, 0.0), _material(WOOD, 0.10, 0.55))
	_box(frame, "Upper_Walkway", Vector3(4.0, 0.12, 12.3), Vector3(0.0, 2.09, 0.0), _material(LIGHT_WOOD, 0.06, 0.68))

	for plank_index in range(22):
		var z_pos := -6.0 + float(plank_index) * 0.57
		_box(frame, "Deck_Plank_%02d" % plank_index, Vector3(4.13, 0.035, 0.48), Vector3(0.0, 2.18, z_pos), _material(LIGHT_WOOD if plank_index % 2 == 0 else WOOD, 0.0, 0.84))

	for side in [-1.0, 1.0]:
		_box(frame, "Hull_Side_Rail_%s" % str(side), Vector3(0.18, 0.72, 12.9), Vector3(side * 2.12, 2.42, 0.0), _material(WOOD, 0.22, 0.48))
		_box(frame, "Gold_Rail_Cap_%s" % str(side), Vector3(0.22, 0.09, 13.0), Vector3(side * 2.12, 2.81, 0.0), _material(BRIGHT_GOLD, 0.72, 0.28))
		for post_index in range(17):
			var z_post := -6.2 + float(post_index) * 0.78
			_cylinder(frame, "Deck_Railing_Post", 0.055, 0.74, Vector3(side * 2.12, 2.46, z_post), _material(BRIGHT_GOLD, 0.78, 0.28), 8)
		_box(frame, "Lower_Hull_Gold_Trim", Vector3(0.12, 0.14, 12.3), Vector3(side * 2.18, 1.37, 0.0), _material(BRIGHT_GOLD, 0.75, 0.32))

	for z_pos in [-5.6, -3.4, -1.2, 1.0, 3.2, 5.4]:
		for side in [-1.0, 1.0]:
			_cylinder(frame, "Suspension_Pillar", 0.075, 3.8, Vector3(side * 1.8, 4.0, z_pos), _material(BRIGHT_GOLD, 0.62, 0.38), 10)

	# Circular portholes and small blue cabin windows on both sides.
	for side in [-1.0, 1.0]:
		for index in range(8):
			var z_pos := -5.45 + float(index) * 1.55
			var porthole := _torus(frame, "Brass_Porthole", 0.22, 0.31, Vector3(side * 2.27, 1.86, z_pos), Vector3.ONE, _material(BRIGHT_GOLD, 0.8, 0.25), Vector3(0.0, 0.0, PI * 0.5))
			porthole.scale = Vector3(1.0, 1.0, 1.0)
			_cylinder(frame, "Blue_Porthole_Glass", 0.235, 0.055, Vector3(side * 2.27, 1.86, z_pos), _material(GLASS, 0.28, 0.24), 20, Vector3(0.0, 0.0, PI * 0.5))

func _build_walkable_collision() -> void:
	var collision_body := StaticBody3D.new()
	collision_body.name = "AirshipWalkableDeck"
	add_child(collision_body)

	var deck_shape := CollisionShape3D.new()
	deck_shape.name = "DeckFloorCollision"
	var deck_box := BoxShape3D.new()
	deck_box.size = Vector3(4.08, 0.18, 12.7)
	deck_shape.shape = deck_box
	deck_shape.position = Vector3(0.0, 2.10, 0.0)
	collision_body.add_child(deck_shape)

	var ramp_shape := CollisionShape3D.new()
	ramp_shape.name = "BoardingRampCollision"
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(1.85, 0.22, 5.55)
	ramp_shape.shape = ramp_box
	ramp_shape.position = Vector3(0.0, 1.12, -8.55)
	ramp_shape.rotation.x = -0.34
	collision_body.add_child(ramp_shape)

	_box(self, "Boarding_Ramp_Wood", Vector3(1.92, 0.16, 5.55), Vector3(0.0, 1.13, -8.55), _material(LIGHT_WOOD, 0.08, 0.68), Vector3(-0.34, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		_box(self, "Boarding_Ramp_Rail", Vector3(0.10, 0.58, 5.45), Vector3(side * 0.94, 1.38, -8.55), _material(BRIGHT_GOLD, 0.62, 0.34), Vector3(-0.34, 0.0, 0.0))

func _build_decks_and_rooms() -> void:
	var rooms := Node3D.new()
	rooms.name = "Open_Cutaway_Interior"
	add_child(rooms)

	# Flight deck and navigation wheel.
	_box(rooms, "Flight_Deck_Console", Vector3(1.9, 0.62, 0.72), Vector3(0.0, 2.45, -5.05), _material(DARK_WOOD, 0.18, 0.45))
	_box(rooms, "Flight_Deck_Blue_Instrument", Vector3(1.55, 0.36, 0.08), Vector3(0.0, 2.68, -4.66), _material(GLASS, 0.25, 0.22))
	_cylinder(rooms, "Helm_Shaft", 0.065, 0.58, Vector3(0.0, 2.85, -4.2), _material(BRIGHT_GOLD, 0.82, 0.25), 12)
	_torus(rooms, "Captain_Helm", 0.37, 0.45, Vector3(0.0, 3.12, -4.2), Vector3.ONE, _material(BRIGHT_GOLD, 0.8, 0.25), Vector3(PI * 0.5, 0.0, 0.0))
	_label(rooms, "سطح القيادة", Vector3(0.0, 3.52, -5.4), 24, Color(1.0, 0.86, 0.55), true)

	# Workshop benches, tools, and glowing calibration cells.
	_box(rooms, "Workshop_Bench", Vector3(2.2, 0.22, 1.0), Vector3(0.0, 2.44, -2.0), _material(LIGHT_WOOD, 0.08, 0.62))
	for index in range(4):
		_cylinder(rooms, "Workshop_Tool", 0.07, 0.42, Vector3(-0.78 + float(index) * 0.52, 2.77, -2.0), _material(BRIGHT_GOLD, 0.75, 0.28), 10)
	_light(rooms, Vector3(0.0, 3.35, -2.0), Color(0.20, 0.72, 1.0), 0.65, 3.5)
	_label(rooms, "الورشة", Vector3(0.0, 3.28, -2.85), 22, Color(1.0, 0.86, 0.55), true)

	# Crew quarters with visible bunks.
	for side in [-1.0, 1.0]:
		_box(rooms, "Crew_Bunk_Frame", Vector3(0.92, 0.22, 1.75), Vector3(side * 1.25, 2.39, 1.45), _material(DARK_WOOD, 0.06, 0.65))
		_box(rooms, "Crew_Bunk_Mattress", Vector3(0.82, 0.16, 1.55), Vector3(side * 1.25, 2.58, 1.45), _material(Color(0.73, 0.76, 0.82), 0.0, 0.93))
		_box(rooms, "Crew_Bunk_Pillow", Vector3(0.6, 0.14, 0.36), Vector3(side * 1.25, 2.73, 0.87), _material(CANVAS, 0.0, 0.9))
	_label(rooms, "مقصورة الطاقم", Vector3(0.0, 3.15, 1.1), 22, Color(1.0, 0.86, 0.55), true)

	# Chart room: timber table, map surface and brass compass.
	_box(rooms, "Chart_Table", Vector3(2.0, 0.24, 1.75), Vector3(0.0, 2.46, 4.0), _material(DARK_WOOD, 0.16, 0.5))
	_box(rooms, "Chart_Map", Vector3(1.55, 0.035, 1.28), Vector3(0.0, 2.60, 4.0), _material(Color(0.17, 0.39, 0.57), 0.08, 0.72))
	_torus(rooms, "Chart_Compass_Ring", 0.24, 0.29, Vector3(0.0, 2.68, 4.0), Vector3.ONE, _material(BRIGHT_GOLD, 0.8, 0.25))
	_label(rooms, "غرفة الخرائط", Vector3(0.0, 3.23, 4.0), 22, Color(1.0, 0.86, 0.55), true)

	# Trophy gallery at the aft end.
	for index in range(5):
		var x_pos := -1.3 + float(index) * 0.65
		_cylinder(rooms, "Trophy_Pedestal", 0.22, 0.42, Vector3(x_pos, 2.43, 5.9), _material(DARK_WOOD, 0.25, 0.42), 12)
		_sphere(rooms, "Trophy_Orb", 0.19, 0.38, Vector3(x_pos, 2.78, 5.9), Vector3.ONE, _material(BRIGHT_GOLD, 0.78, 0.22))
	_label(rooms, "قاعة الكؤوس", Vector3(0.0, 3.24, 6.4), 22, Color(1.0, 0.86, 0.55), true)

func _build_propulsion() -> void:
	for side in [-1.0, 1.0]:
		var engine := Node3D.new()
		var engine_side := "Left" if side < 0.0 else "Right"
		engine.name = "Side_Engine_" + engine_side
		engine.position = Vector3(side * 3.0, 1.95, 0.0)
		add_child(engine)

		_cylinder(engine, "Engine_Casing", 0.78, 1.35, Vector3.ZERO, _material(METAL, 0.82, 0.28), 24, Vector3(0.0, 0.0, PI * 0.5))
		_torus(engine, "Engine_Gold_Rim", 0.68, 0.82, Vector3(side * 0.72, 0.0, 0.0), Vector3.ONE, _material(BRIGHT_GOLD, 0.86, 0.2), Vector3(0.0, 0.0, PI * 0.5))
		_sphere(engine, "Engine_Energy_Core", 0.36, 0.72, Vector3(side * 0.78, 0.0, 0.0), Vector3(0.42, 1.0, 1.0), _material(GLASS, 0.38, 0.19))
		_light(engine, Vector3(side * 0.88, 0.0, 0.0), Color(0.14, 0.66, 1.0), 1.4, 5.2)

		var rotor := Node3D.new()
		rotor.name = "Animated_Propeller"
		rotor.position = Vector3(side * 1.02, 0.0, 0.0)
		engine.add_child(rotor)
		_cylinder(rotor, "Propeller_Hub", 0.23, 0.48, Vector3.ZERO, _material(BRIGHT_GOLD, 0.84, 0.22), 18, Vector3(0.0, 0.0, PI * 0.5))
		for blade_index in range(5):
			var angle := TAU * float(blade_index) / 5.0
			_box(rotor, "Propeller_Blade_%d" % blade_index, Vector3(0.12, 1.85, 0.42), Vector3(0.0, cos(angle) * 0.88, sin(angle) * 0.88), _material(WOOD, 0.22, 0.44), Vector3(angle, 0.0, 0.0))
		_rotors.append(rotor)

func _build_tail_and_fins() -> void:
	for z_sign in [-1.0, 1.0]:
		var tail_position := Vector3(0.0, 1.95, z_sign * 7.25)
		_box(self, "Tail_Boom", Vector3(0.32, 0.32, 2.3), tail_position, _material(WOOD, 0.18, 0.46))
		_box(self, "Tail_Horizontal_Fin", Vector3(4.0, 0.18, 1.25), Vector3(0.0, 2.08, z_sign * 8.15), _material(NAVY, 0.12, 0.68), Vector3(0.0, 0.0, z_sign * 0.12))
		_box(self, "Tail_Fin_Gold_Trim", Vector3(4.1, 0.07, 0.12), Vector3(0.0, 2.18, z_sign * 8.15), _material(BRIGHT_GOLD, 0.78, 0.28))
	_box(self, "Vertical_Rudder", Vector3(0.22, 1.55, 1.45), Vector3(0.0, 2.78, 8.1), _material(CANVAS, 0.0, 0.9), Vector3(0.16, 0.0, 0.0))
	_box(self, "Nose_Bumper", Vector3(0.72, 0.55, 0.42), Vector3(0.0, 1.68, -7.15), _material(BRIGHT_GOLD, 0.82, 0.24))
	_box(self, "Aft_Bumper", Vector3(0.72, 0.55, 0.42), Vector3(0.0, 1.68, 7.15), _material(BRIGHT_GOLD, 0.82, 0.24))

func _build_lighting_and_signage() -> void:
	for z_pos in [-5.2, -2.6, 0.0, 2.6, 5.2]:
		_light(self, Vector3(0.0, 2.92, z_pos), Color(1.0, 0.63, 0.25), 0.32, 2.2)
	_light(self, Vector3(0.0, 5.65, -6.7), Color(0.18, 0.72, 1.0), 0.75, 3.8)
	_light(self, Vector3(0.0, 5.65, 6.7), Color(0.18, 0.72, 1.0), 0.75, 3.8)
	_label(self, "SKYJAM • AIRSHIP HUB", Vector3(0.0, 3.55, -5.9), 26, Color(1.0, 0.82, 0.46), true)
	_label(self, "CREW  1 — 4", Vector3(0.0, 2.95, 0.0), 18, Color(0.78, 0.91, 1.0), true)
