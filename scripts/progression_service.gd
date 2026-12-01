extends Node

const SAVE_PATH := "user://skyjam_progress.cfg"
const TEMP_PATH := "user://skyjam_progress.tmp.cfg"
const BACKUP_PATH := "user://skyjam_progress.bak.cfg"
const SCHEMA_VERSION := 3

var sky_bolts: int = 0
var experience: int = 0
var level: int = 1
var runs: int = 0
var wins: int = 0
var best_time: float = 0.0
var total_combos: int = 0
var total_rescues: int = 0
var colossus_defeats: int = 0
var weekly_challenges_completed: int = 0
var last_weekly_seed: int = 0
var weekly_completed_seeds: Array[int] = []
var selected_island_id: String = "cloudbreak_forest"
var selected_role_id: String = "navigator"
var crew_name: String = "Cloud Runners"
var crew_banner_index: int = 0
var upgrade_levels: Dictionary = {
	"tool_power": 0,
	"storm_shield": 0,
	"rescue_training": 0
}

func _ready() -> void:
	load_profile()

func load_profile() -> void:
	var config := ConfigFile.new()
	var result := config.load(SAVE_PATH)
	if result != OK:
		result = config.load(BACKUP_PATH)
	if result != OK:
		var legacy := ConfigFile.new()
		if legacy.load("user://skyjam_profile.cfg") == OK:
			runs = maxi(0, int(legacy.get_value("profile", "runs", 0)))
			wins = clampi(int(legacy.get_value("profile", "wins", 0)), 0, runs)
			best_time = maxf(0.0, float(legacy.get_value("profile", "best_time", 0.0)))
		return

	var stored_schema := int(config.get_value("meta", "schema_version", 1))
	if stored_schema > SCHEMA_VERSION:
		push_warning("SKYJAM save is newer than this game build; leaving it untouched.")
		return

	sky_bolts = maxi(0, int(config.get_value("profile", "sky_bolts", 0)))
	experience = maxi(0, int(config.get_value("profile", "experience", 0)))
	level = maxi(1, int(config.get_value("profile", "level", 1)))
	runs = maxi(0, int(config.get_value("profile", "runs", 0)))
	wins = clampi(int(config.get_value("profile", "wins", 0)), 0, runs)
	best_time = maxf(0.0, float(config.get_value("profile", "best_time", 0.0)))
	total_combos = maxi(0, int(config.get_value("profile", "total_combos", 0)))
	total_rescues = maxi(0, int(config.get_value("profile", "total_rescues", 0)))
	colossus_defeats = maxi(0, int(config.get_value("profile", "colossus_defeats", 0)))
	weekly_challenges_completed = maxi(0, int(config.get_value("profile", "weekly_challenges_completed", 0)))
	last_weekly_seed = maxi(0, int(config.get_value("profile", "last_weekly_seed", 0)))
	weekly_completed_seeds.clear()
	var stored_weekly_seeds: Variant = config.get_value("profile", "weekly_completed_seeds", [])
	if stored_weekly_seeds is Array:
		for stored_seed in stored_weekly_seeds:
			var seed_value := int(stored_seed)
			if seed_value > 0 and not weekly_completed_seeds.has(seed_value):
				weekly_completed_seeds.append(seed_value)
	selected_island_id = str(config.get_value("profile", "selected_island_id", "cloudbreak_forest"))
	selected_role_id = str(config.get_value("profile", "selected_role_id", "navigator"))
	crew_name = str(config.get_value("profile", "crew_name", "Cloud Runners")).strip_edges()
	if crew_name.length() < 3:
		crew_name = "Cloud Runners"
	if crew_name.length() > 18:
		crew_name = crew_name.substr(0, 18)
	crew_banner_index = posmod(int(config.get_value("profile", "crew_banner_index", 0)), 5)
	if not ["cloudbreak_forest", "sunscar_dunes", "frostbell_reach"].has(selected_island_id):
		selected_island_id = "cloudbreak_forest"
	if not ["navigator", "engineer", "rescuer", "pilot"].has(selected_role_id):
		selected_role_id = "navigator"
	for upgrade_id in upgrade_levels.keys():
		upgrade_levels[upgrade_id] = clampi(int(config.get_value("upgrades", upgrade_id, 0)), 0, 5)

func save_profile() -> bool:
	var config := ConfigFile.new()
	config.set_value("meta", "schema_version", SCHEMA_VERSION)
	config.set_value("meta", "updated_unix", int(Time.get_unix_time_from_system()))
	config.set_value("profile", "sky_bolts", sky_bolts)
	config.set_value("profile", "experience", experience)
	config.set_value("profile", "level", level)
	config.set_value("profile", "runs", runs)
	config.set_value("profile", "wins", wins)
	config.set_value("profile", "best_time", best_time)
	config.set_value("profile", "total_combos", total_combos)
	config.set_value("profile", "total_rescues", total_rescues)
	config.set_value("profile", "colossus_defeats", colossus_defeats)
	config.set_value("profile", "weekly_challenges_completed", weekly_challenges_completed)
	config.set_value("profile", "last_weekly_seed", last_weekly_seed)
	config.set_value("profile", "weekly_completed_seeds", weekly_completed_seeds)
	config.set_value("profile", "selected_island_id", selected_island_id)
	config.set_value("profile", "selected_role_id", selected_role_id)
	config.set_value("profile", "crew_name", crew_name)
	config.set_value("profile", "crew_banner_index", crew_banner_index)
	for upgrade_id in upgrade_levels.keys():
		config.set_value("upgrades", upgrade_id, int(upgrade_levels[upgrade_id]))

	if config.save(TEMP_PATH) != OK:
		push_warning("Could not write temporary SKYJAM save.")
		return false

	var absolute_save := ProjectSettings.globalize_path(SAVE_PATH)
	var absolute_temp := ProjectSettings.globalize_path(TEMP_PATH)
	var absolute_backup := ProjectSettings.globalize_path(BACKUP_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		if FileAccess.file_exists(BACKUP_PATH):
			DirAccess.remove_absolute(absolute_backup)
		var backup_result := DirAccess.rename_absolute(absolute_save, absolute_backup)
		if backup_result != OK:
			push_warning("Could not rotate SKYJAM save backup.")
			return false
	var commit_result := DirAccess.rename_absolute(absolute_temp, absolute_save)
	if commit_result != OK:
		if FileAccess.file_exists(BACKUP_PATH) and not FileAccess.file_exists(SAVE_PATH):
			DirAccess.rename_absolute(absolute_backup, absolute_save)
		push_warning("Could not commit SKYJAM save file.")
		return false
	return true

static func reward_for_run(success: bool, combo_count: int, rescue_count: int) -> int:
	if not success:
		return maxi(5, rescue_count * 2)
	return 35 + maxi(combo_count, 0) * 6 + maxi(rescue_count, 0) * 3

static func cost_for_upgrade(upgrade_id: String, current_level: int) -> int:
	var base_cost := 60
	match upgrade_id:
		"storm_shield":
			base_cost = 85
		"rescue_training":
			base_cost = 70
		"tool_power":
			base_cost = 60
	return base_cost + maxi(current_level, 0) * 45

func has_completed_weekly_challenge(seed_value: int) -> bool:
	return seed_value > 0 and weekly_completed_seeds.has(seed_value)

func set_crew_identity(name_value: String, banner_value: int) -> bool:
	var clean_name := name_value.strip_edges()
	if clean_name.length() < 3:
		return false
	if clean_name.length() > 18:
		clean_name = clean_name.substr(0, 18)
	crew_name = clean_name
	crew_banner_index = posmod(banner_value, 5)
	return save_profile()

func weekly_seed_for_time(unix_time: float) -> int:
	var week_index := int(floor(maxf(unix_time, 0.0) / 604800.0))
	var seed_text := "SKYJAM_WEEKLY_%d" % week_index
	var result := int(seed_text.hash() & 0x7fffffff)
	return 1 if result == 0 else result

func set_selection(island_id: String, role_id: String) -> void:
	if ["cloudbreak_forest", "sunscar_dunes", "frostbell_reach"].has(island_id):
		selected_island_id = island_id
	if ["navigator", "engineer", "rescuer", "pilot"].has(role_id):
		selected_role_id = role_id
	save_profile()

func award_mission(success: bool, elapsed: float, combo_count: int, rescue_count: int, boss_defeated: bool = false, weekly_seed: int = 0) -> int:
	var reward := reward_for_run(success, combo_count, rescue_count)
	total_combos += maxi(combo_count, 0)
	total_rescues += maxi(rescue_count, 0)
	if success and boss_defeated:
		colossus_defeats += 1
	if success and weekly_seed > 0 and not has_completed_weekly_challenge(weekly_seed):
		reward += 50
		weekly_challenges_completed += 1
		weekly_completed_seeds.append(weekly_seed)
		if weekly_completed_seeds.size() > 128:
			weekly_completed_seeds.pop_front()
		last_weekly_seed = weekly_seed
	sky_bolts += reward
	experience += (45 if success else 12) + maxi(combo_count, 0) * 8 + maxi(rescue_count, 0) * 4
	level = 1 + int(floor(float(experience) / 180.0))
	runs += 1
	if success:
		wins += 1
		if best_time <= 0.0 or elapsed < best_time:
			best_time = elapsed
	save_profile()
	return reward

func buy_upgrade(upgrade_id: String) -> bool:
	if not upgrade_levels.has(upgrade_id):
		return false
	var current_level := int(upgrade_levels[upgrade_id])
	if current_level >= 5:
		return false
	var cost := cost_for_upgrade(upgrade_id, current_level)
	if sky_bolts < cost:
		return false
	sky_bolts -= cost
	upgrade_levels[upgrade_id] = current_level + 1
	return save_profile()

func upgrade_level(upgrade_id: String) -> int:
	return int(upgrade_levels.get(upgrade_id, 0))

func storm_rate_multiplier() -> float:
	return 1.0 - float(upgrade_level("storm_shield")) * 0.04

func anchor_power_bonus() -> float:
	return float(upgrade_level("tool_power")) * 4.0

func rescue_pressure_reduction() -> float:
	return float(upgrade_level("rescue_training")) * 1.0

func profile_summary() -> Dictionary:
	return {
		"level": level,
		"experience": experience,
		"sky_bolts": sky_bolts,
		"runs": runs,
		"wins": wins,
		"best_time": best_time
	}
