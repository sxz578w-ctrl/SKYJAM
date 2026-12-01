extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")

func _ready() -> void:
	call_deferred("_run_hub_test")

func _run_hub_test() -> void:
	var game: Node = MAIN_SCENE.instantiate()
	get_tree().root.add_child(game)
	await get_tree().process_frame
	await game.call("_open_flight_deck")
	await get_tree().process_frame
	await get_tree().process_frame

	assert(bool(game.get("_world_initialized")), "Opening the Flight Deck must initialize the 3D hub world.")
	var ship := game.get("_airship_hub_root") as Node3D
	var flight_panel := game.get("_flight_deck_panel") as Control
	assert(is_instance_valid(ship), "The main airship must exist in the hub.")
	assert(absf(ship.scale.x - 1.32) < 0.001, "Airship scale must match the approved reference dimensions.")
	assert(is_instance_valid(flight_panel) and flight_panel.visible, "Flight Deck planning panel must open.")
	assert(ship.get_node_or_null("AirshipWalkableDeck/DeckFloorCollision") != null, "The ship must have a walkable deck collision.")
	assert(ship.get_node_or_null("AirshipWalkableDeck/BoardingRampCollision") != null, "The ship must have a boarding ramp collision.")

	var players: Dictionary = game.get("_players")
	var local_peer_id: int = game.get_multiplayer().get_unique_id()
	var player := players.get(local_peer_id) as CharacterBody3D
	assert(player != null, "The captain player must spawn in the hub.")
	var expected_deck_position: Vector3 = ship.to_global(Vector3(0.0, 3.08, 0.0))
	assert(player.global_position.distance_to(expected_deck_position) < 0.25, "The captain must spawn on the airship deck.")

	game.call("_explore_airship_hub")
	assert(not flight_panel.visible, "Explore Ship must close the overlay.")
	assert(player.is_physics_processing(), "Explore Ship must enable player movement.")
	await game.call("_open_flight_deck", "workshop")
	await get_tree().process_frame
	assert(flight_panel.visible, "Workshop station must reopen the Flight Deck panel.")

	print("SKYJAM airship hub: world bootstrap, walkable deck, boarding ramp, player placement and station navigation passed.")
	game.queue_free()
	get_tree().quit()
