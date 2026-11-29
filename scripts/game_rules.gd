class_name GameRules
extends RefCounted

const MAX_STORM_PRESSURE: float = 100.0
const MAX_PLAYERS: int = 4
const ANCHOR_COUNT: int = 3
const PLAYER_WORLD_LIMIT: float = 13.5

static func advance_progress(current: float, amount: float) -> float:
	return clampf(current + maxf(amount, 0.0), 0.0, 100.0)

static func normalize_storm(value: float) -> float:
	return clampf(value, 0.0, MAX_STORM_PRESSURE)

static func can_extract(active_count: int, total_count: int, distance_to_exit: float, exit_radius: float) -> bool:
	return active_count >= total_count and distance_to_exit <= exit_radius

static func clamp_player_position(position: Vector3) -> Vector3:
	return Vector3(
		clampf(position.x, -PLAYER_WORLD_LIMIT, PLAYER_WORLD_LIMIT),
		clampf(position.y, 0.0, 12.0),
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
