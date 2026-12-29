class_name LevelCatalog
extends RefCounted
## Data-driven registry of Solaris Spire's 4 themed Sanctuary Worlds and 16 handcrafted levels.
## Tier indices match TowerBlock.BlockTier:
##   0=TERRACOTTA, 1=ARCHWAY, 2=LANTERN, 3=CROWN, 4=ANCHOR, 5=PRISM, 6=OBELISK

const TIER_CROWN: int = 3
const TIER_ANCHOR: int = 4
const TIER_PRISM: int = 5
const TIER_OBELISK: int = 6

const STAR_CUMULATIVE_SHARDS: Array[int] = [0, 4, 8, 14]
const REPLAY_CLEAR_BONUS_SHARDS: int = 2
const TOTAL_LEVELS: int = 16


static func get_worlds() -> Array[Dictionary]:
	return [
		{
			"world_idx": 0,
			"name": "WORLD 1 — STARLIT COAST",
			"subtitle": "Calm evening breezes • Learn Perfect Fit & Star Resonance",
			"accent": Color("#EB6350"),
			"badge": "CALM",
		},
		{
			"world_idx": 1,
			"name": "WORLD 2 — ZEPHYR RIDGE",
			"subtitle": "Mid-air Wind Gusts • Master drift & Anchor Bastions",
			"accent": Color("#2CA8A4"),
			"badge": "WIND",
		},
		{
			"world_idx": 2,
			"name": "WORLD 3 — TWILIGHT CITADEL",
			"subtitle": "Narrow 1.85m Obelisks • Subtle Z-sway & precision goals",
			"accent": Color("#9A75F0"),
			"badge": "OBELISK",
		},
		{
			"world_idx": 3,
			"name": "WORLD 4 — OBSIDIAN ZENITH",
			"subtitle": "Starlit tempo swings • Anchor, Prism & Grand Finale",
			"accent": Color("#F5C14E"),
			"badge": "ZENITH",
		},
	]


static func get_all_levels() -> Array[Dictionary]:
	return [
		# --- WORLD 1: SUNLIT COAST (Levels 1-4, Floors 6 -> 10) ---
		{
			"id": 1, "world_idx": 0, "name": "Morning Pier",
			"target_floors": 6, "star2_score": 1050, "star3_score": 1650,
			"base_swing_speed": 1.50, "max_swing_speed": 1.72, "max_angle_x": 0.23, "max_angle_z": 0.0,
			"wind_max": 0.0, "wind_period": 7.5, "variable_tempo": false,
			"mood_start": 0.55, "mood_end": 1.80,
			"special_floors": {},
			"modifiers": ["CALM"],
		},
		{
			"id": 2, "world_idx": 0, "name": "Terracotta Arch",
			"target_floors": 7, "star2_score": 1400, "star3_score": 2100,
			"base_swing_speed": 1.62, "max_swing_speed": 1.88, "max_angle_x": 0.25, "max_angle_z": 0.0,
			"wind_max": 0.0, "wind_period": 7.5, "variable_tempo": false,
			"mood_start": 0.70, "mood_end": 1.90,
			"special_floors": {5: TIER_PRISM},
			"modifiers": ["PRISM"],
		},
		{
			"id": 3, "world_idx": 0, "name": "Lantern Watch",
			"target_floors": 8, "star2_score": 1650, "star3_score": 2400,
			"base_swing_speed": 1.72, "max_swing_speed": 2.02, "max_angle_x": 0.26, "max_angle_z": 0.0,
			"wind_max": 0.0, "wind_period": 7.5, "variable_tempo": false,
			"mood_start": 0.85, "mood_end": 2.00,
			"special_floors": {4: TIER_PRISM, 7: TIER_ANCHOR},
			"modifiers": ["PRISM", "ANCHOR"],
		},
		{
			"id": 4, "world_idx": 0, "name": "Coastline Crown",
			"target_floors": 10, "star2_score": 2350, "star3_score": 3500,
			"base_swing_speed": 1.78, "max_swing_speed": 2.15, "max_angle_x": 0.28, "max_angle_z": 0.0,
			"wind_max": 0.0, "wind_period": 7.5, "variable_tempo": false,
			"mood_start": 1.00, "mood_end": 2.15,
			"special_floors": {5: TIER_PRISM, 8: TIER_ANCHOR, 10: TIER_CROWN},
			"modifiers": ["CROWN", "PRISM"],
		},
		# --- WORLD 2: ZEPHYR RIDGE (Levels 5-8, Floors 10 -> 14, Wind Gusts!) ---
		{
			"id": 5, "world_idx": 1, "name": "First Breeze",
			"target_floors": 10, "star2_score": 2400, "star3_score": 3500,
			"base_swing_speed": 1.76, "max_swing_speed": 2.12, "max_angle_x": 0.27, "max_angle_z": 0.0,
			"wind_max": 1.45, "wind_period": 7.2, "variable_tempo": false,
			"mood_start": 1.15, "mood_end": 2.35,
			"special_floors": {6: TIER_ANCHOR, 10: TIER_CROWN},
			"modifiers": ["WIND", "ANCHOR"],
		},
		{
			"id": 6, "world_idx": 1, "name": "Trade Winds",
			"target_floors": 11, "star2_score": 2700, "star3_score": 3950,
			"base_swing_speed": 1.85, "max_swing_speed": 2.24, "max_angle_x": 0.29, "max_angle_z": 0.0,
			"wind_max": 1.90, "wind_period": 6.4, "variable_tempo": false,
			"mood_start": 1.35, "mood_end": 2.55,
			"special_floors": {4: TIER_PRISM, 8: TIER_ANCHOR, 10: TIER_CROWN},
			"modifiers": ["WIND", "PRISM"],
		},
		{
			"id": 7, "world_idx": 1, "name": "Gale Bastion",
			"target_floors": 12, "star2_score": 3000, "star3_score": 4450,
			"base_swing_speed": 1.92, "max_swing_speed": 2.34, "max_angle_x": 0.30, "max_angle_z": 0.0,
			"wind_max": 2.25, "wind_period": 5.8, "variable_tempo": false,
			"mood_start": 1.55, "mood_end": 2.75,
			"special_floors": {5: TIER_ANCHOR, 9: TIER_PRISM, 10: TIER_CROWN, 11: TIER_ANCHOR},
			"modifiers": ["WIND", "ANCHOR"],
		},
		{
			"id": 8, "world_idx": 1, "name": "Zephyr Peak",
			"target_floors": 14, "star2_score": 3600, "star3_score": 5350,
			"base_swing_speed": 1.98, "max_swing_speed": 2.46, "max_angle_x": 0.31, "max_angle_z": 0.0,
			"wind_max": 2.55, "wind_period": 5.4, "variable_tempo": false,
			"mood_start": 1.75, "mood_end": 2.95,
			"special_floors": {4: TIER_ANCHOR, 7: TIER_PRISM, 10: TIER_CROWN, 12: TIER_PRISM, 14: TIER_ANCHOR},
			"modifiers": ["WIND", "PRISM", "ANCHOR"],
		},
		# --- WORLD 3: TWILIGHT CITADEL (Levels 9-12, Floors 12 -> 16, Narrow 1.85m Obelisks & Z-Sway!) ---
		{
			"id": 9, "world_idx": 2, "name": "Slender Pillar",
			"target_floors": 12, "star2_score": 3400, "star3_score": 5000,
			"base_swing_speed": 1.92, "max_swing_speed": 2.34, "max_angle_x": 0.29, "max_angle_z": 0.04,
			"wind_max": 0.0, "wind_period": 6.8, "variable_tempo": false,
			"mood_start": 2.10, "mood_end": 3.15,
			"special_floors": {4: TIER_OBELISK, 7: TIER_OBELISK, 10: TIER_CROWN, 11: TIER_OBELISK},
			"modifiers": ["OBELISK", "SWAY"],
		},
		{
			"id": 10, "world_idx": 2, "name": "Dusk Colonnade",
			"target_floors": 13, "star2_score": 3900, "star3_score": 5750,
			"base_swing_speed": 2.00, "max_swing_speed": 2.45, "max_angle_x": 0.30, "max_angle_z": 0.06,
			"wind_max": 1.35, "wind_period": 6.5, "variable_tempo": false,
			"mood_start": 2.30, "mood_end": 3.35,
			"special_floors": {4: TIER_OBELISK, 6: TIER_PRISM, 9: TIER_OBELISK, 10: TIER_CROWN, 12: TIER_OBELISK},
			"modifiers": ["OBELISK", "WIND"],
		},
		{
			"id": 11, "world_idx": 2, "name": "Citadel Needle",
			"target_floors": 15, "star2_score": 4400, "star3_score": 6500,
			"base_swing_speed": 2.06, "max_swing_speed": 2.56, "max_angle_x": 0.32, "max_angle_z": 0.08,
			"wind_max": 1.55, "wind_period": 6.0, "variable_tempo": false,
			"mood_start": 2.50, "mood_end": 3.55,
			"special_floors": {3: TIER_OBELISK, 6: TIER_ANCHOR, 8: TIER_OBELISK, 10: TIER_CROWN, 13: TIER_OBELISK, 14: TIER_PRISM},
			"modifiers": ["OBELISK", "ANCHOR", "SWAY"],
		},
		{
			"id": 12, "world_idx": 2, "name": "Twilight Summit",
			"target_floors": 16, "star2_score": 4800, "star3_score": 7150,
			"base_swing_speed": 2.12, "max_swing_speed": 2.64, "max_angle_x": 0.33, "max_angle_z": 0.09,
			"wind_max": 1.85, "wind_period": 5.8, "variable_tempo": false,
			"mood_start": 2.70, "mood_end": 3.72,
			"special_floors": {4: TIER_OBELISK, 7: TIER_PRISM, 10: TIER_CROWN, 12: TIER_OBELISK, 14: TIER_ANCHOR, 15: TIER_OBELISK},
			"modifiers": ["OBELISK", "WIND", "PRISM"],
		},
		# --- WORLD 4: OBSIDIAN ZENITH (Levels 13-16, Floors 15 -> 20, Starlit Tempo + All Specials!) ---
		{
			"id": 13, "world_idx": 3, "name": "Starlit Anchor",
			"target_floors": 15, "star2_score": 3850, "star3_score": 5700,
			"base_swing_speed": 2.14, "max_swing_speed": 2.66, "max_angle_x": 0.33, "max_angle_z": 0.08,
			"wind_max": 1.65, "wind_period": 5.6, "variable_tempo": true,
			"mood_start": 2.95, "mood_end": 3.78,
			"special_floors": {4: TIER_ANCHOR, 7: TIER_PRISM, 10: TIER_CROWN, 12: TIER_ANCHOR, 14: TIER_PRISM},
			"modifiers": ["TEMPO", "ANCHOR", "WIND"],
		},
		{
			"id": 14, "world_idx": 3, "name": "Prism Astral",
			"target_floors": 17, "star2_score": 4950, "star3_score": 7350,
			"base_swing_speed": 2.20, "max_swing_speed": 2.74, "max_angle_x": 0.34, "max_angle_z": 0.09,
			"wind_max": 2.00, "wind_period": 5.4, "variable_tempo": true,
			"mood_start": 3.15, "mood_end": 3.88,
			"special_floors": {3: TIER_PRISM, 6: TIER_OBELISK, 9: TIER_PRISM, 10: TIER_CROWN, 13: TIER_OBELISK, 16: TIER_PRISM},
			"modifiers": ["TEMPO", "PRISM", "OBELISK"],
		},
		{
			"id": 15, "world_idx": 3, "name": "Zenith Crucible",
			"target_floors": 18, "star2_score": 5150, "star3_score": 7650,
			"base_swing_speed": 2.24, "max_swing_speed": 2.80, "max_angle_x": 0.35, "max_angle_z": 0.10,
			"wind_max": 2.35, "wind_period": 5.0, "variable_tempo": true,
			"mood_start": 3.35, "mood_end": 3.95,
			"special_floors": {4: TIER_OBELISK, 6: TIER_ANCHOR, 9: TIER_PRISM, 10: TIER_CROWN, 13: TIER_OBELISK, 15: TIER_ANCHOR, 17: TIER_PRISM},
			"modifiers": ["TEMPO", "WIND", "OBELISK"],
		},
		{
			"id": 16, "world_idx": 3, "name": "Galaxy Finale",
			"target_floors": 20, "star2_score": 6200, "star3_score": 9200,
			"base_swing_speed": 2.28, "max_swing_speed": 2.88, "max_angle_x": 0.36, "max_angle_z": 0.11,
			"wind_max": 2.50, "wind_period": 4.8, "variable_tempo": true,
			"mood_start": 3.50, "mood_end": 4.00,
			"special_floors": {
				4: TIER_PRISM, 6: TIER_OBELISK, 8: TIER_ANCHOR, 10: TIER_CROWN,
				13: TIER_OBELISK, 15: TIER_PRISM, 17: TIER_ANCHOR, 19: TIER_OBELISK, 20: TIER_CROWN,
			},
			"modifiers": ["FINALE", "TEMPO", "WIND"],
		},
	]


static func get_level(level_id: int) -> Dictionary:
	var levels: Array[Dictionary] = get_all_levels()
	var idx: int = clampi(level_id - 1, 0, levels.size() - 1)
	return levels[idx]


static func get_levels_in_world(world_idx: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for lvl: Dictionary in get_all_levels():
		if int(lvl["world_idx"]) == world_idx:
			result.append(lvl)
	return result


static func evaluate_stars(level_id: int, final_score: int, floors_built: int) -> int:
	var lvl: Dictionary = get_level(level_id)
	var target: int = int(lvl["target_floors"])
	if floors_built < target:
		return 0
	if final_score >= int(lvl["star3_score"]):
		return 3
	if final_score >= int(lvl["star2_score"]):
		return 2
	return 1


static func get_star_reward_shards(prev_stars: int, new_stars: int) -> int:
	var p_clamped: int = clampi(prev_stars, 0, 3)
	var n_clamped: int = clampi(new_stars, 0, 3)
	if n_clamped <= 0:
		return 0
	if n_clamped > p_clamped:
		return STAR_CUMULATIVE_SHARDS[n_clamped] - STAR_CUMULATIVE_SHARDS[p_clamped]
	return REPLAY_CLEAR_BONUS_SHARDS
