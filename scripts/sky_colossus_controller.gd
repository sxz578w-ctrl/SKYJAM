class_name SkyColossusController
extends Node3D

const TETHER_TYPES: Array[String] = ["wind", "rain", "lightning"]
const TETHER_POSITIONS: Array[Vector3] = [
	Vector3(-10.0, 0.0, 6.0),
	Vector3(10.0, 0.0, 6.0),
	Vector3(0.0, 0.0, -14.0)
]

var phase: String = "idle"
var phase_time_left: float = 0.0
var tether_progress: Array[float] = [0.0, 0.0, 0.0]
var tether_active: Array[bool] = [false, false, false]
var defeated: bool = false

var _core: Node3D
var _core_mesh: MeshInstance3D
var _tether_cores: Array[MeshInstance3D] = []
var _tether_lights: Array[OmniLight3D] = []

func _ready() -> void:
	_build_setpiece()
	visible = false

func reset_event() -> void:
	phase = "idle"
	phase_time_left = 0.0
	defeated = false
	for index in range(3):
		tether_progress[index] = 0.0
		tether_active[index] = false
	_update_visuals()

func start_event() -> void:
	if defeated:
		return
	if phase != "idle" and phase != "retreated":
		return
	if phase == "retreated":
		for index in range(3):
			tether_progress[index] = 0.0
			tether_active[index] = false
	phase = "telegraph"
	phase_time_left = 10.0
	visible = true
	_update_visuals()

func advance(delta: float) -> void:
	if phase == "idle" or phase == "defeated":
		return
	phase_time_left = maxf(0.0, phase_time_left - delta)
	if phase_time_left > 0.0:
		return
	match phase:
		"telegraph":
			phase = "pressure"
			phase_time_left = 22.0
		"pressure":
			phase = "convergence"
			phase_time_left = 28.0
		"convergence":
			phase = "retreated"
			phase_time_left = 35.0
			visible = false
		"retreated":
			start_event()
		"resolution":
			phase = "defeated"
			phase_time_left = 0.0
			visible = false
	_update_visuals()

func has_started() -> bool:
	return phase != "idle"

func can_charge_tethers() -> bool:
	return phase == "pressure" or phase == "convergence"

func nearest_tether(world_position: Vector3) -> int:
	var nearest_index := -1
	var nearest_distance := INF
	for index in range(TETHER_POSITIONS.size()):
		var distance := world_position.distance_to(global_position + TETHER_POSITIONS[index])
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = index
	return nearest_index

func tether_world_position(index: int) -> Vector3:
	if index < 0 or index >= TETHER_POSITIONS.size():
		return global_position
	return global_position + TETHER_POSITIONS[index]

func required_tool(index: int) -> String:
	if index < 0 or index >= TETHER_TYPES.size():
		return ""
	return TETHER_TYPES[index]

func charge_tether(index: int, tool: String, amount: float = 42.0) -> bool:
	if not can_charge_tethers() or index < 0 or index >= TETHER_TYPES.size():
		return false
	if tether_active[index] or TETHER_TYPES[index] != tool:
		return false
	tether_progress[index] = clampf(tether_progress[index] + maxf(amount, 0.0), 0.0, 100.0)
	if tether_progress[index] >= 100.0:
		tether_active[index] = true
	if all_tethers_complete():
		defeated = true
		phase = "resolution"
		phase_time_left = 8.0
		_update_visuals()
	return true

func all_tethers_complete() -> bool:
	for is_active in tether_active:
		if not is_active:
			return false
	return true

func status_text(english: bool = false) -> String:
	match phase:
		"telegraph":
			return "SKY COLOSSUS • TELEGRAPH" if english else "العملاق السماوي • إنذار"
		"pressure":
			return "SKY COLOSSUS • PRESSURE" if english else "العملاق السماوي • ضغط"
		"convergence":
			return "SKY COLOSSUS • CONVERGENCE" if english else "العملاق السماوي • تناغم"
		"retreated":
			return "SKY COLOSSUS • REGROUPING" if english else "العملاق السماوي • يعيد التجمع"
		"resolution", "defeated":
			return "SKY COLOSSUS • DEFEATED" if english else "العملاق السماوي • تمت هزيمته"
		_:
			return ""

func state_snapshot() -> Dictionary:
	return {
		"phase": phase,
		"time_left": phase_time_left,
		"progress": tether_progress.duplicate(),
		"active": tether_active.duplicate(),
		"defeated": defeated
	}

func apply_network_state(snapshot: Dictionary) -> void:
	var received_phase := str(snapshot.get("phase", "idle"))
	if not ["idle", "telegraph", "pressure", "convergence", "retreated", "resolution", "defeated"].has(received_phase):
		return
	phase = received_phase
	phase_time_left = maxf(0.0, float(snapshot.get("time_left", 0.0)))
	defeated = bool(snapshot.get("defeated", false))
	var received_progress: Array = snapshot.get("progress", [])
	var received_active: Array = snapshot.get("active", [])
	for index in range(3):
		if index < received_progress.size():
			tether_progress[index] = clampf(float(received_progress[index]), 0.0, 100.0)
		if index < received_active.size():
			tether_active[index] = bool(received_active[index])
	visible = phase != "idle" and phase != "retreated" and phase != "defeated"
	_update_visuals()

func _build_setpiece() -> void:
	name = "SkyColossusEncounter"
	position = Vector3(0.0, 0.0, 0.0)
	_core = Node3D.new()
	_core.name = "ColossusStormCore"
	_core.position = Vector3(0.0, 10.5, -8.0)
	add_child(_core)

	var sphere := SphereMesh.new()
	sphere.radius = 2.5
	sphere.height = 5.2
	_core_mesh = MeshInstance3D.new()
	_core_mesh.name = "StormCore"
	_core_mesh.mesh = sphere
	_core_mesh.scale = Vector3(1.65, 1.2, 1.45)
	_core_mesh.material_override = _material(Color(0.13, 0.28, 0.50), 0.18, 0.34)
	_core.add_child(_core_mesh)

	for ring_index in range(3):
		var ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 2.7 + float(ring_index) * 0.42
		ring_mesh.outer_radius = 2.86 + float(ring_index) * 0.42
		ring_mesh.ring_segments = 36
		ring.mesh = ring_mesh
		ring.rotation_degrees = Vector3(28.0 + float(ring_index) * 42.0, 14.0 * float(ring_index), 34.0)
		ring.material_override = _material(Color(0.20, 0.66, 0.94), 0.42, 0.22)
		_core.add_child(ring)

	var core_light := OmniLight3D.new()
	core_light.light_color = Color(0.18, 0.63, 1.0)
	core_light.light_energy = 2.0
	core_light.omni_range = 16.0
	_core.add_child(core_light)

	for index in range(3):
		var tether := Node3D.new()
		tether.name = "ColossusTether_%d" % index
		tether.position = TETHER_POSITIONS[index]
		add_child(tether)
		var base := MeshInstance3D.new()
		var base_mesh := CylinderMesh.new()
		base_mesh.top_radius = 0.65
		base_mesh.bottom_radius = 0.9
		base_mesh.height = 0.5
		base.mesh = base_mesh
		base.position.y = 0.25
		base.material_override = _material(Color(0.20, 0.25, 0.34), 0.68, 0.42)
		tether.add_child(base)

		var column := MeshInstance3D.new()
		var column_mesh := CylinderMesh.new()
		column_mesh.top_radius = 0.2
		column_mesh.bottom_radius = 0.35
		column_mesh.height = 1.7
		column.mesh = column_mesh
		column.position.y = 1.25
		column.material_override = _material(Color(0.56, 0.61, 0.68), 0.62, 0.36)
		tether.add_child(column)

		var core := MeshInstance3D.new()
		var core_mesh := SphereMesh.new()
		core_mesh.radius = 0.52
		core_mesh.height = 1.04
		core.mesh = core_mesh
		core.position.y = 2.25
		core.material_override = _material(_tether_color(index), 0.32, 0.22)
		tether.add_child(core)
		_tether_cores.append(core)

		var lamp := OmniLight3D.new()
		lamp.position.y = 2.2
		lamp.light_color = _tether_color(index)
		lamp.light_energy = 0.8
		lamp.omni_range = 4.5
		tether.add_child(lamp)
		_tether_lights.append(lamp)

		var label := Label3D.new()
		label.text = ["WIND TETHER", "RAIN TETHER", "LIGHTNING TETHER"][index]
		label.position.y = 3.05
		label.font_size = 28
		label.pixel_size = 0.004
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(0.92, 0.97, 1.0)
		tether.add_child(label)

func _update_visuals() -> void:
	if is_instance_valid(_core):
		_core.visible = phase != "idle" and phase != "retreated" and phase != "defeated"
	for index in range(_tether_cores.size()):
		var color := Color(0.28, 0.88, 0.62) if tether_active[index] else _tether_color(index)
		_tether_cores[index].material_override = _material(color, 0.3, 0.22)
		_tether_lights[index].light_color = color
		_tether_lights[index].light_energy = 1.5 if tether_active[index] else 0.75

func _tether_color(index: int) -> Color:
	match index:
		0:
			return Color(0.31, 0.84, 0.98)
		1:
			return Color(0.22, 0.58, 0.96)
		_:
			return Color(0.96, 0.78, 0.28)

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
