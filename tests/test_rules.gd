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
	assert(is_equal_approx(clamped_position.y, -6.0), "Y position must stay above the rescue detection floor.")
	assert(is_equal_approx(clamped_position.z, -13.5), "Z position must be clamped.")

	var wind_rain: Array[String] = ["wind", "rain"]
	var rain_lightning: Array[String] = ["lightning", "rain"]
	var wind_lightning: Array[String] = ["wind", "lightning"]
	var full_triad: Array[String] = ["lightning", "wind", "rain"]
	var duplicate_tools: Array[String] = ["wind", "wind"]
	var invalid_tools: Array[String] = ["wind", "snow"]

	assert(GameRules.resolve_weather_combo(wind_rain) == "wind_rain", "Wind + Rain combo must be order-independent.")
	assert(GameRules.resolve_weather_combo(rain_lightning) == "rain_lightning", "Rain + Lightning combo must resolve.")
	assert(GameRules.resolve_weather_combo(wind_lightning) == "wind_lightning", "Wind + Lightning combo must resolve.")
	assert(GameRules.resolve_weather_combo(full_triad) == "storm_triad", "All three tools must resolve the triad combo.")
	assert(GameRules.resolve_weather_combo(duplicate_tools).is_empty(), "Repeated tools must not make a combo.")
	assert(GameRules.resolve_weather_combo(invalid_tools).is_empty(), "Unknown tools must not make a combo.")
	assert(is_equal_approx(GameRules.combo_storm_change("storm_triad"), -22.0), "Triad must reduce storm pressure by 22.")
	assert(is_equal_approx(GameRules.combo_anchor_bonus("wind_rain", 1), 24.0), "Wind + Rain must boost the Rain anchor.")
	assert(is_equal_approx(GameRules.combo_anchor_bonus("rain_lightning", 2), 24.0), "Rain + Lightning must boost the Lightning anchor.")
	assert(is_equal_approx(GameRules.combo_anchor_bonus("wind_lightning", 0), 24.0), "Wind + Lightning must boost the Wind anchor.")
	assert(is_equal_approx(GameRules.combo_anchor_bonus("storm_triad", 0), 18.0), "Triad must boost every anchor.")
	assert(is_equal_approx(GameRules.event_storm_rate(0.27, "rain_surge"), -0.22), "Rain surge must reduce storm pressure.")
	assert(is_equal_approx(GameRules.event_storm_rate(0.27, "lightning_surge"), 0.79), "Lightning surge must intensify storm pressure.")
	assert(is_equal_approx(GameRules.event_duration("wind_gust"), 15.0), "Wind gust duration must be defined.")

	print("SKYJAM gameplay rules and weather combo tests: all tests passed.")
	quit(0)
