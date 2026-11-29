class_name GameRules
extends RefCounted

const MAX_STORM_PRESSURE: float = 100.0
const MAX_PLAYERS: int = 4
const ANCHOR_COUNT: int = 3
const PLAYER_WORLD_LIMIT: float = 13.5
const WEATHER_TOOLS: Array[String] = ["wind", "rain", "lightning"]

static func advance_progress(current: float, amount: float) -> float:
	return clampf(current + maxf(amount, 0.0), 0.0, 100.0)

static func normalize_storm(value: float) -> float:
	return clampf(value, 0.0, MAX_STORM_PRESSURE)

static func can_extract(active_count: int, total_count: int, distance_to_exit: float, exit_radius: float) -> bool:
	return active_count >= total_count and distance_to_exit <= exit_radius

static func clamp_player_position(position: Vector3) -> Vector3:
	return Vector3(
		clampf(position.x, -PLAYER_WORLD_LIMIT, PLAYER_WORLD_LIMIT),
		clampf(position.y, -6.0, 12.0),
		clampf(position.z, -PLAYER_WORLD_LIMIT, PLAYER_WORLD_LIMIT)
	)

static func storm_stage(value: float) -> String:
	if value >= 85.0:
		return "CRITICAL"
	if value >= 60.0:
		return "SEVERE"
	if value >= 30.0:
		return "UNSTABLE"
	return "STABLE"

static func count_active(values: Array[bool]) -> int:
	var total: int = 0
	for value in values:
		if value:
			total += 1
	return total

static func resolve_weather_combo(used_tools: Array[String]) -> String:
	if used_tools.size() < 2 or used_tools.size() > 3:
		return ""
	var unique_tools: Array[String] = []
	for tool in used_tools:
		if not WEATHER_TOOLS.has(tool) or unique_tools.has(tool):
			return ""
		unique_tools.append(tool)
	unique_tools.sort()
	if unique_tools.size() == 3:
		return "storm_triad"
	var pair_key: String = "%s_%s" % [unique_tools[0], unique_tools[1]]
	match pair_key:
		"rain_wind":
			return "wind_rain"
		"lightning_rain":
			return "rain_lightning"
		"lightning_wind":
			return "wind_lightning"
	return ""

static func combo_storm_change(combo_id: String) -> float:
	match combo_id:
		"wind_rain":
			return -10.0
		"rain_lightning":
			return -10.0
		"wind_lightning":
			return -8.0
		"storm_triad":
			return -22.0
	return 0.0

static func combo_anchor_bonus(combo_id: String, anchor_index: int) -> float:
	if anchor_index < 0 or anchor_index >= ANCHOR_COUNT:
		return 0.0
	match combo_id:
		"wind_rain":
			return 24.0 if anchor_index == 1 else 0.0
		"rain_lightning":
			return 24.0 if anchor_index == 2 else 0.0
		"wind_lightning":
			return 24.0 if anchor_index == 0 else 0.0
		"storm_triad":
			return 18.0
	return 0.0

static func event_storm_rate(base_rate: float, event_type: String) -> float:
	match event_type:
		"rain_surge":
			return -0.22
		"lightning_surge":
			return base_rate + 0.52
		_:
			return base_rate

static func event_duration(event_type: String) -> float:
	match event_type:
		"wind_gust":
			return 15.0
		"rain_surge":
			return 18.0
		"lightning_surge":
			return 14.0
	return 0.0
