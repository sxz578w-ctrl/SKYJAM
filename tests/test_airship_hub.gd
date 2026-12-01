extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")

func _initialize() -> void:
	call_deferred("_run_hub_test")

func _run_hub_test() -> void:
	var game := MAIN_SCENE.instantiate()
	root.add_child(game)
	await process_frame

	await game._open_flight_deck()
	await process_frame
	await process_frame

	assert(game._world_initialized, "Opening the Flight Deck must initialize the 3D hub world.")
	assert(is_instance_valid(game._airship_hub_root), "The main airship must exist in the hub.")
	assert(game._flight_deck_panel.visible, "Flight Deck planning panel must open.")
	assert(game._airship_hub_root.get_node_or_null("AirshipWalkableDeck/DeckFloorCollision") != null, "The ship must have a walkable deck collision.")
	assert(game._airship_hub_root.get_node_or_null("AirshipWalkableDeck/BoardingRampCollision") != null, "The ship must have a boarding ramp collision.")

	var player := game._players.get(multiplayer.get_unique_id()) as CharacterBody3D
	assert(player != null, "The captain player must spawn in the hub.")
	var expected_deck_position: Vector3 = game._airship_hub_root.to_global(Vector3(0.0, 3.08, 0.0))
	assert(player.global_position.distance_to(expected_deck_position) < 0.25, "The captain must spawn on the airship deck.")

	game._explore_airship_hub()
	assert(not game._flight_deck_panel.visible, "Explore Ship must close the overlay.")
	assert(player.is_physics_processing(), "Explore Ship must enable player movement.")
	game._open_flight_deck("workshop")
	await process_frame
	assert(game._flight_deck_panel.visible, "Workshop station must reopen the Flight Deck panel.")

	print("SKYJAM airship hub: world bootstrap, walkable deck, boarding ramp, player placement and station navigation passed.")
	game.queue_free()
	quit(0)
