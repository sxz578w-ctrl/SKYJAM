extends SceneTree

func _initialize() -> void:
	var progress_one: float = GameRules.advance_progress(0.0, 36.0)
	var progress_two: float = GameRules.advance_progress(72.0, 36.0)
	var progress_clamped: float = GameRules.advance_progress(95.0, 90.0)
	assert(is_equal_approx(progress_one, 36.0), "First anchor charge must add 36 progress.")
	assert(is_equal_approx(progress_two, 100.0), "Anchor charge must clamp at 100.")
	assert(is_equal_approx(progress_clamped, 100.0), "Anchor progress must never exceed 100.")

	assert(is_equal_approx(GameRules.normalize_storm(-10.0), 0.0), "Storm pressure must not be negative.")
	assert(is_equal_approx(GameRules.normalize_storm(150.0), 100.0), "Storm pressure must not exceed 100.")
	assert(GameRules.storm_stage(12.0) == "STABLE", "Low pressure must be stable.")
	assert(GameRules.storm_stage(45.0) == "UNSTABLE", "Mid pressure must be unstable.")
	assert(GameRules.storm_stage(71.0) == "SEVERE", "High pressure must be severe.")
	assert(GameRules.storm_stage(91.0) == "CRITICAL", "Critical pressure band must be reported.")

	var active_flags: Array[bool] = [true, false, true]
	assert(GameRules.count_active(active_flags) == 2, "Active anchor count must be accurate.")
	assert(GameRules.can_extract(3, 3, 2.0, 4.2), "Extraction should be allowed when all anchors are active and in range.")
	assert(not GameRules.can_extract(2, 3, 2.0, 4.2), "Extraction must be blocked while an anchor is inactive.")
	assert(not GameRules.can_extract(3, 3, 8.0, 4.2), "Extraction must be blocked outside the pad.")

	var clamped_position: Vector3 = GameRules.clamp_player_position(Vector3(200.0, -8.0, -200.0))
	assert(is_equal_approx(clamped_position.x, 13.5), "X position must be clamped.")
	assert(is_equal_approx(clamped_position.y, 0.0), "Y position must be clamped.")
	assert(is_equal_approx(clamped_position.z, -13.5), "Z position must be clamped.")

	print("SKYJAM gameplay rules: all tests passed.")
	quit(0)
