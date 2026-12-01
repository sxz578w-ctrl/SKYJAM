extends SceneTree

const ProgressionScript: Script = preload("res://scripts/progression_service.gd")

func _initialize() -> void:
	call_deferred("_run_content_tests")

func _run_content_tests() -> void:
	var island_ids: Array[String] = IslandDirector.island_names()
	assert(island_ids.size() == 3, "Three playable biome definitions must be available.")
	assert(island_ids.has("cloudbreak_forest"), "Cloudbreak Forest must be available.")
	assert(island_ids.has("sunscar_dunes"), "Sunscar Dunes must be available.")
	assert(island_ids.has("frostbell_reach"), "Frostbell Reach must be available.")
	assert(IslandDirector.objective_tool("cloudbreak_forest") == "wind", "Forest objective must require Wind.")
	assert(IslandDirector.objective_tool("sunscar_dunes") == "rain", "Desert objective must require Rain.")
	assert(IslandDirector.objective_tool("frostbell_reach") == "lightning", "Frost objective must require Lightning.")
	assert(IslandDirector.objective_name("cloudbreak_forest", true) == "Cloudbreak Turbine", "Forest objective name must be stable.")
	assert(IslandDirector.objective_description("sunscar_dunes", true).contains("Rain"), "Desert objective instructions must identify the required tool.")


	var world_root := Node3D.new()
	world_root.name = "BiomeTestRoot"
	root.add_child(world_root)

	for index in range(island_ids.size()):
		IslandDirector.build_biome(world_root, island_ids[index], 7000 + index)
		var biome_root := world_root.get_node_or_null("Biome_" + island_ids[index]) as Node3D
		assert(biome_root != null, "Each biome must build a scene root.")
		assert(biome_root.get_child_count() >= 8, "Each biome must contain authored procedural set dressing.")

	var rotor := world_root.get_node("Biome_cloudbreak_forest/Forest_Wind_Turbine_0/Rotor") as Node3D
	var initial_rotation: float = rotor.rotation.z
	await create_timer(0.15).timeout
	assert(not is_equal_approx(initial_rotation, rotor.rotation.z), "Wind turbine rotors must animate.")

	assert(ProgressionScript.reward_for_run(true, 2, 1) == 50, "Successful mission reward must include combo and rescue bonuses.")
	assert(ProgressionScript.reward_for_run(false, 0, 0) == 5, "Failed missions must grant the minimum participation reward.")
	assert(ProgressionScript.cost_for_upgrade("tool_power", 0) == 60, "Tool upgrade base cost must be deterministic.")
	assert(ProgressionScript.cost_for_upgrade("storm_shield", 1) == 130, "Upgrade cost must increase with level.")
	var progression: Node = ProgressionScript.new()
	var weekly_seed_a: int = int(progression.call("weekly_seed_for_time", 1700000000.0))
	var weekly_seed_b: int = int(progression.call("weekly_seed_for_time", 1700086400.0))
	var weekly_seed_next: int = int(progression.call("weekly_seed_for_time", 1700604800.0))
	assert(weekly_seed_a > 0, "Weekly challenge seed must be positive.")
	assert(weekly_seed_a == weekly_seed_b, "Weekly challenge seed must be stable within one week.")
	assert(weekly_seed_a != weekly_seed_next, "A new week must produce a different challenge seed.")
	assert(not bool(progression.call("has_completed_weekly_challenge", weekly_seed_a)), "A new weekly seed must be claimable.")
	var completed_seeds: Array[int] = [weekly_seed_a]
	progression.set("weekly_completed_seeds", completed_seeds)
	assert(bool(progression.call("has_completed_weekly_challenge", weekly_seed_a)), "A completed weekly seed must not be claimable again.")
	assert(not bool(progression.call("has_completed_weekly_challenge", weekly_seed_next)), "A different weekly seed must remain claimable.")

	print("SKYJAM content systems: three biomes, deterministic set dressing, animated turbines and progression formulas passed.")
	world_root.queue_free()
	quit(0)
