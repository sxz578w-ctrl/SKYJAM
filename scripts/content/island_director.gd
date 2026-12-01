class_name IslandDirector
extends RefCounted

const FOREST_GREEN := Color(0.25, 0.56, 0.36)
const FOREST_DARK := Color(0.15, 0.37, 0.27)
const DESERT_SAND := Color(0.68, 0.46, 0.27)
const DESERT_LIGHT := Color(0.88, 0.67, 0.39)
const ICE_BLUE := Color(0.56, 0.82, 0.94)
const ICE_DARK := Color(0.25, 0.55, 0.72)
const BRASS := Color(0.84, 0.61, 0.28)

static func island_names() -> Array[String]:
	return ["cloudbreak_forest", "sunscar_dunes", "frostbell_reach"]

static func display_name(island_id: String, english: bool = false) -> String:
	match island_id:
		"sunscar_dunes":
			return "Sunscar Dunes" if english else "كثبان شمس الندوب"
		"frostbell_reach":
			return "Frostbell Reach" if english else "مدى أجراس الصقيع"
		_:
			return "Cloudbreak Forest" if english else "غابة شق السحب"

static func description(island_id: String, english: bool = false) -> String:
	match island_id:
		"sunscar_dunes":
			return "Heat vents, sandstone pillars and exposed water channels." if english else "فتحات حرارية وأعمدة حجر رملي وقنوات ماء مكشوفة."
		"frostbell_reach":
			return "Ice spires, frozen paths and fragile crystal formations." if english else "أبراج جليدية ومسارات متجمدة وتكوينات بلورية هشة."
		_:
			return "Tall canopy, wind turbines and suspended forest paths." if english else "أشجار شاهقة وتوربينات رياح ومسارات غابية معلقة."

static func objective_tool(island_id: String) -> String:
	match island_id:
		"sunscar_dunes":
			return "rain"
		"frostbell_reach":
			return "lightning"
		_:
			return "wind"

static func objective_position(island_id: String) -> Vector3:
	match island_id:
		"sunscar_dunes":
			return Vector3(-8.5, 0.16, 3.8)
		"frostbell_reach":
			return Vector3(9.0, 0.2, -11.0)
		_:
			return Vector3(-9.0, 0.2, -12.0)

static func objective_name(island_id: String, english: bool = false) -> String:
	match island_id:
		"sunscar_dunes":
			return "Oasis Reservoir" if english else "خزان الواحة"
		"frostbell_reach":
			return "Frost Beacon" if english else "منارة الجليد"
		_:
			return "Cloudbreak Turbine" if english else "توربين شق السحب"

static func objective_description(island_id: String, english: bool = false) -> String:
	match island_id:
		"sunscar_dunes":
			return "Use Rain to refill and cool the exposed oasis reservoir." if english else "استخدم المطر لملء خزان الواحة وتبريده."
		"frostbell_reach":
			return "Use Lightning to thaw and energize the frozen beacon." if english else "استخدم البرق لإذابة منارة الجليد وتشغيلها."
		_:
			return "Use Wind to restart the central turbine and restore the canopy airflow." if english else "استخدم الرياح لإعادة تشغيل التوربين المركزي واستعادة تيارات الغابة."

static func storm_multiplier(island_id: String) -> float:
	match island_id:
		"sunscar_dunes":
			return 1.12
		"frostbell_reach":
			return 1.08
		_:
			return 1.0

static func build_biome(parent: Node3D, island_id: String, seed_value: int) -> void:
	var root := Node3D.new()
	root.name = "Biome_" + island_id
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	match island_id:
		"sunscar_dunes":
			_build_desert(root, rng)
		"frostbell_reach":
			_build_frost(root, rng)
		_:
			_build_forest(root, rng)

static func _mat(color: Color, roughness: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

static func _box(parent: Node3D, title: String, size: Vector3, position: Vector3, color: Color, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = title
	instance.mesh = mesh
	instance.position = position
	instance.rotation = rotation
	instance.material_override = _mat(color)
	parent.add_child(instance)
	return instance

static func _cylinder(parent: Node3D, title: String, top_radius: float, bottom_radius: float, height: float, position: Vector3, color: Color, segments: int = 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = segments
	var instance := MeshInstance3D.new()
	instance.name = title
	instance.mesh = mesh
	instance.position = position
	instance.material_override = _mat(color)
	parent.add_child(instance)
	return instance

static func _sphere(parent: Node3D, title: String, radius: float, height: float, position: Vector3, scale: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.name = title
	instance.mesh = mesh
	instance.position = position
	instance.scale = scale
	instance.material_override = _mat(color)
	parent.add_child(instance)
	return instance

static func _build_forest(root: Node3D, rng: RandomNumberGenerator) -> void:
	for index in range(12):
		var angle := TAU * float(index) / 12.0 + rng.randf_range(-0.16, 0.16)
		var radius := rng.randf_range(8.8, 13.2)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		var height := rng.randf_range(2.2, 3.8)
		_cylinder(root, "Forest_Trunk_%02d" % index, 0.18, 0.28, height, Vector3(x, height * 0.5, z), Color(0.34, 0.22, 0.14), 9)
		_sphere(root, "Forest_Canopy_%02d" % index, rng.randf_range(0.95, 1.45), 2.2, Vector3(x, height + 0.45, z), Vector3(1.0, 0.92, 0.9), FOREST_GREEN.lightened(rng.randf_range(-0.06, 0.09)))
	for index in range(3):
		var position := Vector3(-9.0 + float(index) * 9.0, 0.0, -12.0)
		_build_wind_turbine(root, "Forest_Wind_Turbine_%d" % index, position)
	for index in range(6):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(5.8, 13.0)
		var position := Vector3(cos(angle) * radius, 0.25, sin(angle) * radius)
		_sphere(root, "Forest_Mossy_Boulder_%d" % index, rng.randf_range(0.35, 0.75), 1.0, position, Vector3(1.35, 0.75, 1.1), FOREST_DARK)

static func _build_desert(root: Node3D, rng: RandomNumberGenerator) -> void:
	for index in range(9):
		var angle := TAU * float(index) / 9.0 + rng.randf_range(-0.12, 0.12)
		var radius := rng.randf_range(8.2, 13.2)
		var height := rng.randf_range(1.5, 3.4)
		var position := Vector3(cos(angle) * radius, height * 0.5 - 0.15, sin(angle) * radius)
		_cylinder(root, "Sandstone_Pillar_%02d" % index, rng.randf_range(0.35, 0.7), rng.randf_range(0.65, 1.0), height, position, DESERT_SAND, 7)
	for index in range(6):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(6.2, 12.2)
		var position := Vector3(cos(angle) * radius, 0.65, sin(angle) * radius)
		_cylinder(root, "Desert_Cactus_%d" % index, 0.18, 0.25, 1.3, position, FOREST_DARK, 8)
		_box(root, "Cactus_Arm_%d" % index, Vector3(0.6, 0.16, 0.16), position + Vector3(0.22, 0.20, 0.0), FOREST_DARK, Vector3(0.0, 0.0, -0.55))
	_box(root, "Oasis_Water", Vector3(3.4, 0.06, 2.4), Vector3(-8.5, 0.12, 3.8), Color(0.10, 0.56, 0.73))
	for index in range(3):
		var position := Vector3(-8.0 + float(index) * 8.0, 0.0, -11.0)
		_cylinder(root, "Thermal_Vent_Base_%d" % index, 0.72, 1.0, 0.5, position + Vector3(0.0, 0.25, 0.0), DESERT_LIGHT, 10)
		_cylinder(root, "Thermal_Vent_Steam_%d" % index, 0.12, 0.32, 2.0, position + Vector3(0.0, 1.4, 0.0), Color(0.93, 0.83, 0.69, 0.48), 8)

static func _build_frost(root: Node3D, rng: RandomNumberGenerator) -> void:
	for index in range(13):
		var angle := TAU * float(index) / 13.0 + rng.randf_range(-0.12, 0.12)
		var radius := rng.randf_range(8.0, 13.2)
		var height := rng.randf_range(1.4, 3.8)
		var position := Vector3(cos(angle) * radius, height * 0.5, sin(angle) * radius)
		_cylinder(root, "Frost_Crystal_%02d" % index, 0.03, rng.randf_range(0.35, 0.65), height, position, ICE_BLUE, 6)
		_cylinder(root, "Frost_Crystal_Core_%02d" % index, 0.02, 0.20, height * 0.72, position + Vector3(0.0, 0.12, 0.0), ICE_DARK, 6)
	for index in range(7):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(6.0, 12.5)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		_cylinder(root, "Snow_Pine_Trunk_%d" % index, 0.09, 0.16, 1.4, Vector3(x, 0.7, z), Color(0.28, 0.20, 0.16), 7)
		_cylinder(root, "Snow_Pine_Crown_%d" % index, 0.08, 0.9, 2.1, Vector3(x, 2.1, z), Color(0.72, 0.88, 0.94), 7)
	for index in range(3):
		_build_wind_turbine(root, "Frost_Beacon_%d" % index, Vector3(-9.0 + float(index) * 9.0, 0.0, -11.0))

static func _build_wind_turbine(root: Node3D, title: String, position: Vector3) -> void:
	var tower := Node3D.new()
	tower.name = title
	tower.position = position
	root.add_child(tower)
	_cylinder(tower, "Turbine_Tower", 0.12, 0.24, 3.0, Vector3(0.0, 1.5, 0.0), BRASS, 10)
	var rotor := Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0.0, 3.0, 0.0)
	rotor.set_script(load("res://scripts/content/rotor_spin.gd"))
	tower.add_child(rotor)
	_sphere(rotor, "Rotor_Hub", 0.22, 0.44, Vector3.ZERO, Vector3.ONE, BRASS)
	for blade_index in range(3):
		var angle := TAU * float(blade_index) / 3.0
		var blade := _box(rotor, "Rotor_Blade_%d" % blade_index, Vector3(0.14, 1.45, 0.22), Vector3(sin(angle) * 0.74, cos(angle) * 0.74, 0.0), ICE_BLUE)
		blade.rotation.z = angle
