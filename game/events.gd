extends Node
## Global typed event bus for Solaris Spire cross-scene communication.

@warning_ignore("unused_signal")
signal run_ended(final_score: int, floors_built: int, max_streak: int, is_new_best: bool)
@warning_ignore("unused_signal")
signal campaign_victory(
	level_id: int,
	final_score: int,
	floors_built: int,
	max_streak: int,
	stars_earned: int,
	reward_shards: int,
	is_new_best: bool
)
@warning_ignore("unused_signal")
signal block_released(floor_index: int)
@warning_ignore("unused_signal")
signal block_settled(floor_index: int, quality: StringName, points_awarded: int, streak: int)
@warning_ignore("unused_signal")
signal sun_shard_collected(amount: int, total_shards: int)
@warning_ignore("unused_signal")
signal shard_flyin_requested(world_pos: Vector3, orb_count: int)
@warning_ignore("unused_signal")
signal shards_updated(total_shards: int)
@warning_ignore("unused_signal")
signal palette_changed(palette_id: StringName)
@warning_ignore("unused_signal")
signal score_updated(score: int, best_score: int, floor_count: int, streak: int)
@warning_ignore("unused_signal")
signal pause_toggled(is_paused: bool)
@warning_ignore("unused_signal")
signal callout_requested(text: String, accent_color: Color, world_pos: Vector3)
@warning_ignore("unused_signal")
signal wind_changed(wind_accel_x: float, max_wind: float)
@warning_ignore("unused_signal")
signal overdrive_changed(active: bool, streak: int)
@warning_ignore("unused_signal")
signal powerups_updated(
	chrono_count: int,
	brace_count: int,
	chrono_used: bool,
	brace_used: bool,
	chrono_remaining: float,
	can_use_chrono: bool,
	can_use_brace: bool
)
@warning_ignore("unused_signal")
signal blitz_timer_updated(seconds_left: float, delta_event: float)
