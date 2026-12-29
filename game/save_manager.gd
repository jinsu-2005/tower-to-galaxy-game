extends Node
## Persistent save manager & single authoritative owner of progression, shards, independent per-world
## Campaign unlocks, 4 Instant Arcade Mode high scores, and Workshop power-ups (Schema v5).
## Uses user:// on Android and res://.local_save/ on Windows desktop testing so C: stays clean.

const SAVE_SCHEMA_VERSION: int = 5
const SAVE_FILENAME: String = "tower_to_galaxy_save.json"
const DESKTOP_SAVE_DIR: String = "res://.local_save"

const COST_CHRONO_CALM: int = 12
const COST_GOLDEN_BRACE: int = 18
const MAX_POWERUP_CHARGES: int = 9
const DEFAULT_WORLD_OPENERS: Array[int] = [1, 5, 9, 13]

var best_score: int = 0
var best_gale_score: int = 0
var best_obelisk_score: int = 0
var best_blitz_score: int = 0
var best_floors: int = 0
var best_streak: int = 0
var sun_shards: int = 0
var active_palette: StringName = &"terracotta"
var unlocked_palettes: Array[StringName] = [&"terracotta"]
var sfx_muted: bool = false
var music_muted: bool = false
var haptics_enabled: bool = true

# Phase 7.5 Independent Per-World Campaign Unlocks & Last Played Mode
var world_unlocked_max: Array[int] = [1, 5, 9, 13]
var highest_unlocked_level: int = 1 # Legacy mirror kept for compatibility
var level_stars: Dictionary[String, int] = {}
var level_best_scores: Dictionary[String, int] = {}
var chrono_calm_charges: int = 0
var golden_brace_charges: int = 0
var last_played_mode: String = "campaign"
var last_campaign_level: int = 1
var last_newly_unlocked_level: int = 0


func _ready() -> void:
	load_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_progress()


func get_save_directory() -> String:
	if OS.get_name() == "Android":
		return "user://"
	return DESKTOP_SAVE_DIR


func get_save_path() -> String:
	var dir_path: String = get_save_directory()
	if dir_path.ends_with("/"):
		return dir_path + SAVE_FILENAME
	return dir_path + "/" + SAVE_FILENAME


func load_progress() -> void:
	var path: String = get_save_path()
	if not FileAccess.file_exists(path):
		_reset_world_openers_defaults()
		_emit_shards()
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("SaveManager: Could not open save file for reading at %s" % path)
		_emit_shards()
		return
	var raw: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		push_warning("SaveManager: Invalid JSON payload in %s, using defaults." % path)
		_emit_shards()
		return
	var data: Dictionary = parsed
	var save_version: int = int(data.get("version", 1))
	best_score = int(data.get("best_score", 0))
	best_gale_score = int(data.get("best_gale_score", 0))
	best_obelisk_score = int(data.get("best_obelisk_score", 0))
	best_blitz_score = int(data.get("best_blitz_score", 0))
	best_floors = int(data.get("best_floors", 0))
	best_streak = int(data.get("best_streak", 0))
	sun_shards = int(data.get("sun_shards", 0))
	active_palette = StringName(str(data.get("active_palette", "terracotta")))
	sfx_muted = bool(data.get("sfx_muted", false))
	music_muted = bool(data.get("music_muted", false))
	haptics_enabled = bool(data.get("haptics_enabled", true))
	chrono_calm_charges = clampi(int(data.get("chrono_calm_charges", 0)), 0, MAX_POWERUP_CHARGES)
	golden_brace_charges = clampi(int(data.get("golden_brace_charges", 0)), 0, MAX_POWERUP_CHARGES)
	last_played_mode = str(data.get("last_played_mode", "campaign"))
	last_campaign_level = clampi(int(data.get("last_campaign_level", 1)), 1, LevelCatalog.TOTAL_LEVELS)

	# 1. Load earned stars & level best scores FIRST so world unlock reconciliation has ground truth!
	level_stars.clear()
	var raw_stars: Variant = data.get("level_stars", {})
	if raw_stars is Dictionary:
		var stars_dict: Dictionary = raw_stars as Dictionary
		for k: Variant in stars_dict.keys():
			level_stars[str(k)] = clampi(int(stars_dict[k]), 0, 3)

	level_best_scores.clear()
	var raw_lscores: Variant = data.get("level_best_scores", {})
	if raw_lscores is Dictionary:
		var scores_dict: Dictionary = raw_lscores as Dictionary
		for k: Variant in scores_dict.keys():
			level_best_scores[str(k)] = maxi(0, int(scores_dict[k]))

	# 2. Load & reconcile independent per-world openers (L1, L5, L9, L13 always open).
	# Only expand legacy linear highest_unlocked_level for pre-v4 saves that lacked world_unlocked_max;
	# ALWAYS derive authoritative per-world progress from earned level_stars so corrupted v4 saves
	# (where highest_unlocked_level=13 erroneously unlocked [4,8,12,13]) self-heal cleanly!
	_reset_world_openers_defaults()
	var healed_from_legacy: bool = false
	if save_version < 4 and not data.has("world_unlocked_max"):
		var legacy_hi: int = clampi(int(data.get("highest_unlocked_level", 1)), 1, LevelCatalog.TOTAL_LEVELS)
		for w: int in range(4):
			var w_start: int = w * 4 + 1
			var w_end: int = w * 4 + 4
			if legacy_hi >= w_start:
				world_unlocked_max[w] = maxi(world_unlocked_max[w], mini(legacy_hi, w_end))
		healed_from_legacy = true
	else:
		var raw_w_max: Variant = data.get("world_unlocked_max", [])
		var loaded_arr: Array[int] = DEFAULT_WORLD_OPENERS.duplicate()
		if raw_w_max is Array:
			var arr: Array = raw_w_max as Array
			for w: int in range(mini(4, arr.size())):
				var w_start: int = w * 4 + 1
				var w_end: int = w * 4 + 4
				loaded_arr[w] = clampi(int(arr[w]), w_start, w_end)
		for w: int in range(4):
			var w_start: int = w * 4 + 1
			var w_end: int = w * 4 + 4
			var derived_max: int = w_start
			while derived_max < w_end and get_level_stars(derived_max) > 0:
				derived_max += 1
			world_unlocked_max[w] = derived_max
			if loaded_arr[w] != derived_max:
				healed_from_legacy = true
	_sync_legacy_highest()

	unlocked_palettes.clear()
	var raw_palettes: Variant = data.get("unlocked_palettes", ["terracotta"])
	if raw_palettes is Array:
		for item: Variant in raw_palettes:
			var pal: StringName = StringName(str(item))
			if pal not in unlocked_palettes:
				unlocked_palettes.append(pal)
	if &"terracotta" not in unlocked_palettes:
		unlocked_palettes.append(&"terracotta")
	_evaluate_palette_unlocks()
	if save_version < SAVE_SCHEMA_VERSION or healed_from_legacy:
		save_progress()
	_emit_shards()


func save_progress() -> bool:
	if OS.get_name() != "Android":
		_ensure_desktop_save_dir()
	var payload: Dictionary = {
		"version": SAVE_SCHEMA_VERSION,
		"best_score": best_score,
		"best_gale_score": best_gale_score,
		"best_obelisk_score": best_obelisk_score,
		"best_blitz_score": best_blitz_score,
		"best_floors": best_floors,
		"best_streak": best_streak,
		"sun_shards": sun_shards,
		"active_palette": String(active_palette),
		"unlocked_palettes": _palettes_to_strings(),
		"sfx_muted": sfx_muted,
		"music_muted": music_muted,
		"haptics_enabled": haptics_enabled,
		"world_unlocked_max": world_unlocked_max,
		"highest_unlocked_level": highest_unlocked_level,
		"level_stars": level_stars,
		"level_best_scores": level_best_scores,
		"chrono_calm_charges": chrono_calm_charges,
		"golden_brace_charges": golden_brace_charges,
		"last_played_mode": last_played_mode,
		"last_campaign_level": last_campaign_level,
	}
	var target_path: String = get_save_path()
	var temp_path: String = target_path + ".tmp"
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: Failed to open temp save file at %s" % temp_path)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	file.close()

	var abs_temp: String = ProjectSettings.globalize_path(temp_path)
	var abs_target: String = ProjectSettings.globalize_path(target_path)
	var err: Error = DirAccess.rename_absolute(abs_temp, abs_target)
	if err != OK:
		push_error("SaveManager: Atomic rename failed (%s -> %s, err=%d)" % [abs_temp, abs_target, err])
		return false
	return true


func add_shards(amount: int) -> int:
	if amount == 0:
		return sun_shards
	sun_shards = maxi(0, sun_shards + amount)
	_evaluate_palette_unlocks()
	_emit_shards()
	return sun_shards


func set_haptics_enabled(enabled: bool) -> void:
	haptics_enabled = enabled
	save_progress()


func set_last_played_mode(mode_str: String, camp_level: int = -1) -> void:
	last_played_mode = mode_str
	if camp_level >= 1 and camp_level <= LevelCatalog.TOTAL_LEVELS:
		last_campaign_level = camp_level
	save_progress()


func compute_endless_floor_bonus(floors: int) -> int:
	if floors < 2:
		return 0
	return maxi(1, floori(float(floors) / 3.0))


func get_arcade_best_score(mode_id: StringName) -> int:
	match mode_id:
		&"gale":
			return best_gale_score
		&"obelisk":
			return best_obelisk_score
		&"blitz":
			return best_blitz_score
		_:
			return best_score


func record_arcade_run(mode_id: StringName, p_score: int, floors: int, max_streak: int, bonus_shards: int = 0) -> bool:
	var prev_best: int = get_arcade_best_score(mode_id)
	var is_new_best: bool = p_score > prev_best
	match mode_id:
		&"gale":
			best_gale_score = maxi(best_gale_score, p_score)
		&"obelisk":
			best_obelisk_score = maxi(best_obelisk_score, p_score)
		&"blitz":
			best_blitz_score = maxi(best_blitz_score, p_score)
		_:
			best_score = maxi(best_score, p_score)
	best_floors = maxi(best_floors, floors)
	best_streak = maxi(best_streak, max_streak)
	if bonus_shards > 0:
		sun_shards += bonus_shards
	_evaluate_palette_unlocks()
	save_progress()
	_emit_shards()
	return is_new_best


func record_run(score: int, floors: int, max_streak: int, bonus_shards: int = 0) -> bool:
	return record_arcade_run(&"endless", score, floors, max_streak, bonus_shards)


func get_level_stars(level_id: int) -> int:
	return int(level_stars.get(str(level_id), 0))


func get_level_best_score(level_id: int) -> int:
	return int(level_best_scores.get(str(level_id), 0))


func get_world_unlocked_max(world_idx: int) -> int:
	var w: int = clampi(world_idx, 0, 3)
	return world_unlocked_max[w]


func is_level_unlocked(level_id: int) -> bool:
	if level_id < 1 or level_id > LevelCatalog.TOTAL_LEVELS:
		return false
	var w: int = floori(float(level_id - 1) / 4.0)
	return level_id <= world_unlocked_max[w] or get_level_stars(level_id) > 0


func get_world_stars(world_idx: int) -> int:
	var w: int = clampi(world_idx, 0, 3)
	var total: int = 0
	for lvl_id: int in range(w * 4 + 1, w * 4 + 5):
		total += get_level_stars(lvl_id)
	return total


func get_total_stars() -> int:
	var total: int = 0
	for k: String in level_stars.keys():
		total += int(level_stars[k])
	return total


func record_campaign_victory(
	level_id: int,
	p_score: int,
	floors: int,
	max_streak: int,
	stars_earned: int
) -> Dictionary:
	var key: String = str(level_id)
	var prev_stars: int = get_level_stars(level_id)
	var prev_best: int = get_level_best_score(level_id)
	var is_new_best: bool = p_score > prev_best
	var safe_stars: int = clampi(stars_earned, 1, 3)
	var reward_shards: int = LevelCatalog.get_star_reward_shards(prev_stars, safe_stars)

	level_stars[key] = maxi(prev_stars, safe_stars)
	level_best_scores[key] = maxi(prev_best, p_score)

	# Unlock next level strictly inside its own World (L1->L4, L5->L8, L9->L12, L13->L16)!
	var newly_unlocked_level: int = 0
	var w: int = clampi(floori(float(level_id - 1) / 4.0), 0, 3)
	var w_end: int = w * 4 + 4
	if level_id < w_end:
		var prev_max: int = world_unlocked_max[w]
		var next_id: int = level_id + 1
		if next_id > prev_max:
			world_unlocked_max[w] = next_id
			newly_unlocked_level = next_id
			last_newly_unlocked_level = next_id
	_sync_legacy_highest()

	best_score = maxi(best_score, p_score)
	best_floors = maxi(best_floors, floors)
	best_streak = maxi(best_streak, max_streak)
	if reward_shards > 0:
		sun_shards += reward_shards

	_evaluate_palette_unlocks()
	save_progress()
	_emit_shards()
	return {
		"reward_shards": reward_shards,
		"is_new_best": is_new_best,
		"prev_stars": prev_stars,
		"newly_unlocked_level": newly_unlocked_level,
	}


func get_powerup_cost(powerup_id: StringName) -> int:
	if powerup_id == &"chrono_calm":
		return COST_CHRONO_CALM
	if powerup_id == &"golden_brace":
		return COST_GOLDEN_BRACE
	return 0


func get_powerup_count(powerup_id: StringName) -> int:
	if powerup_id == &"chrono_calm":
		return chrono_calm_charges
	if powerup_id == &"golden_brace":
		return golden_brace_charges
	return 0


func buy_powerup(powerup_id: StringName) -> bool:
	var cost: int = get_powerup_cost(powerup_id)
	if cost <= 0 or sun_shards < cost:
		return false
	if powerup_id == &"chrono_calm":
		if chrono_calm_charges >= MAX_POWERUP_CHARGES:
			return false
		chrono_calm_charges += 1
	elif powerup_id == &"golden_brace":
		if golden_brace_charges >= MAX_POWERUP_CHARGES:
			return false
		golden_brace_charges += 1
	else:
		return false
	add_shards(-cost)
	save_progress()
	return true


func consume_powerup(powerup_id: StringName) -> bool:
	if powerup_id == &"chrono_calm":
		if chrono_calm_charges <= 0:
			return false
		chrono_calm_charges -= 1
	elif powerup_id == &"golden_brace":
		if golden_brace_charges <= 0:
			return false
		golden_brace_charges -= 1
	else:
		return false
	save_progress()
	return true


func _reset_world_openers_defaults() -> void:
	world_unlocked_max = DEFAULT_WORLD_OPENERS.duplicate()
	_sync_legacy_highest()


func _sync_legacy_highest() -> void:
	# Mirror strictly World 1 progress (never World 4's opener 13!) so legacy readers stay accurate.
	highest_unlocked_level = world_unlocked_max[0] if not world_unlocked_max.is_empty() else 1


func _emit_shards() -> void:
	if Events != null:
		Events.shards_updated.emit(sun_shards)


func _evaluate_palette_unlocks() -> void:
	if (best_floors >= 12 or sun_shards >= 40) and &"aegean" not in unlocked_palettes:
		unlocked_palettes.append(&"aegean")
	if (best_floors >= 25 or sun_shards >= 100) and &"obsidian" not in unlocked_palettes:
		unlocked_palettes.append(&"obsidian")


func _ensure_desktop_save_dir() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(DESKTOP_SAVE_DIR)
	if not DirAccess.dir_exists_absolute(abs_dir):
		DirAccess.make_dir_recursive_absolute(abs_dir)
	var gdignore_path: String = DESKTOP_SAVE_DIR + "/.gdignore"
	if not FileAccess.file_exists(gdignore_path):
		var ignore_file: FileAccess = FileAccess.open(gdignore_path, FileAccess.WRITE)
		if ignore_file != null:
			ignore_file.store_string("")
			ignore_file.close()


func _palettes_to_strings() -> Array[String]:
	var result: Array[String] = []
	for pal: StringName in unlocked_palettes:
		result.append(String(pal))
	return result
