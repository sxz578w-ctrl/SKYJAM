extends SceneTree

const AIRSHIP_MODEL_SCRIPT: Script = preload("res://scripts/airship_model.gd")

func _initialize() -> void:
	call_deferred("_run_airship_checks")

func _run_airship_checks() -> void:
	var model := Node3D.new()
	model.set_script(AIRSHIP_MODEL_SCRIPT)
	root.add_child(model)
	await process_frame

	var required_nodes: Array[String] = [
		"Lift_Envelope_24m/Cream_Canvas_Envelope",
		"Lift_Envelope_24m/Brass_Envelope_Rib_00",
		"Timber_Gondola_Frame/Main_Deck_Platform",
		"Timber_Gondola_Frame/Brass_Porthole",
		"Open_Cutaway_Interior/Flight_Deck_Console",
		"Open_Cutaway_Interior/Workshop_Bench",
		"Open_Cutaway_Interior/Chart_Table",
		"Side_Engine_Right/Animated_Propeller",
		"Tail_Horizontal_Fin"
	]

	for node_path in required_nodes:
		if model.get_node_or_null(node_path) == null:
			push_error("Missing required airship component: " + node_path)
			quit(1)
			return

	var rotor := model.get_node("Side_Engine_Right/Animated_Propeller") as Node3D
	var initial_rotation: float = rotor.rotation.x
	await create_timer(0.15).timeout
	if is_equal_approx(initial_rotation, rotor.rotation.x):
		push_error("Airship propeller animation did not advance.")
		quit(1)
		return

	print("SKYJAM airship model checks passed: envelope, frame, rooms, propulsion, fins, and animation.")
	model.queue_free()
	quit(0)
