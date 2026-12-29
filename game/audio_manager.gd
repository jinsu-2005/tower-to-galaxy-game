extends Node
## Pooled procedural OGG AudioManager autoload for Solaris Spire.
## Routes SFX through the "SFX" bus and ambient sky bed through the "Music" bus
## (defined in res://game/default_bus_layout.tres), synced with SaveManager mute toggles.

const SFX_POOL_SIZE: int = 8

# Major pentatonic climb ratios for rising Perfect Fit streaks (C -> D -> E -> G -> A -> C5 -> D5 -> E5)
const PENTATONIC_RATIOS: Array[float] = [1.0, 1.1225, 1.2599, 1.4983, 1.6818, 2.0, 2.2449, 2.5198]
const MUSIC_BUS_HEADROOM_DB: float = -6.0
const SFX_BUS_HEADROOM_DB: float = 0.0
const MUTED_BUS_DB: float = -80.0

const STREAM_PATHS: Dictionary[StringName, String] = {
	&"release": "res://assets/audio/sfx_release.ogg",
	&"land_thud": "res://assets/audio/sfx_land_thud.ogg",
	&"perfect_chime": "res://assets/audio/sfx_perfect_chime.ogg",
	&"resonance_bloom": "res://assets/audio/sfx_resonance_bloom.ogg",
	&"crown_fanfare": "res://assets/audio/sfx_crown_fanfare.ogg",
	&"shard_pickup": "res://assets/audio/sfx_shard_pickup.ogg",
	&"collapse_whoosh": "res://assets/audio/sfx_collapse_whoosh.ogg",
	&"ui_tap": "res://assets/audio/sfx_ui_tap.ogg",
	&"bgm_ambient": "res://assets/audio/bgm_sky_ambient.ogg",
	&"anchor_slam": "res://assets/audio/sfx_anchor_slam.ogg",
	&"prism_chime": "res://assets/audio/sfx_prism_chime.ogg",
	&"overdrive_swell": "res://assets/audio/sfx_overdrive_swell.ogg",
	&"blitz_tick": "res://assets/audio/sfx_blitz_tick.ogg",
	&"blitz_timeup": "res://assets/audio/sfx_blitz_timeup.ogg",
	&"star_1": "res://assets/audio/sfx_star_1.ogg",
	&"star_2": "res://assets/audio/sfx_star_2.ogg",
	&"star_3": "res://assets/audio/sfx_star_3.ogg",
	&"level_complete": "res://assets/audio/sfx_level_complete.ogg",
	&"wind_loop": "res://assets/audio/sfx_wind_loop.ogg",
	&"chrono_start": "res://assets/audio/sfx_chrono_start.ogg",
	&"chrono_end": "res://assets/audio/sfx_chrono_end.ogg",
	&"brace_lock": "res://assets/audio/sfx_brace_lock.ogg",
}

const OPTIONAL_STREAM_PATHS: Dictionary[StringName, String] = {
	&"bgm_arcade": "res://assets/audio/bgm_arcade_upbeat.ogg",
}

const WIND_SILENT_DB: float = -48.0
const BGM_BASE_DB: float = -2.0 # 1-line loudness tuning knob (pairs w/ -19 LUFS tracks & -6 dB Music bus -> ~-27 LUFS)
const BGM_SILENT_DB: float = -52.0

var _streams: Dictionary[StringName, AudioStream] = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _bgm_player: AudioStreamPlayer
var _bgm_player_alt: AudioStreamPlayer
var _active_bgm_slot: int = 0
var _active_music_key: StringName = &"bgm_ambient"
var _music_fading: bool = false
var _music_fade_elapsed: float = 0.0
var _music_fade_duration: float = 1.2
var _wind_player: AudioStreamPlayer
var _wind_allowed: bool = false
var _wind_target_db: float = WIND_SILENT_DB
var _wind_current_db: float = WIND_SILENT_DB
var _suppress_next_collapse_sfx: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_load_all_streams()
	_build_players()
	_sync_bus_mutes_from_save()
	_connect_events()
	_start_ambient_if_ready()


func _process(delta: float) -> void:
	if _music_fading and is_instance_valid(_bgm_player) and is_instance_valid(_bgm_player_alt):
		_music_fade_elapsed += delta
		var t: float = clampf(_music_fade_elapsed / maxf(0.05, _music_fade_duration), 0.0, 1.0)
		var gain_in: float = sin(t * PI * 0.5)
		var gain_out: float = cos(t * PI * 0.5)
		var incoming: AudioStreamPlayer = _bgm_player if _active_bgm_slot == 0 else _bgm_player_alt
		var outgoing: AudioStreamPlayer = _bgm_player_alt if _active_bgm_slot == 0 else _bgm_player
		incoming.volume_db = lerpf(BGM_SILENT_DB, BGM_BASE_DB, gain_in)
		outgoing.volume_db = lerpf(BGM_SILENT_DB, BGM_BASE_DB, gain_out)
		if t >= 1.0:
			_music_fading = false
			incoming.volume_db = BGM_BASE_DB
			outgoing.volume_db = BGM_SILENT_DB
			if outgoing.playing:
				outgoing.stop()

	if _wind_player == null:
		return
	var target_db: float = _wind_target_db if _wind_allowed else WIND_SILENT_DB
	var rate: float = 12.0 if target_db < _wind_current_db else 6.0
	var weight: float = 1.0 - exp(-rate * delta)
	_wind_current_db = lerpf(_wind_current_db, target_db, weight)
	_wind_player.volume_db = _wind_current_db
	if DisplayServer.get_name() == "headless":
		return
	if _wind_current_db > -45.0:
		if not _wind_player.playing and _streams.has(&"wind_loop"):
			_wind_player.stream = _streams[&"wind_loop"]
			_wind_player.play()
	elif _wind_current_db <= -46.5 and _wind_player.playing:
		_wind_player.stop()


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _sfx_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	if is_instance_valid(_bgm_player):
		_bgm_player.stop()
		_bgm_player.stream = null
	if is_instance_valid(_bgm_player_alt):
		_bgm_player_alt.stop()
		_bgm_player_alt.stream = null
	if is_instance_valid(_wind_player):
		_wind_player.stop()
		_wind_player.stream = null
	_streams.clear()


func get_loaded_stream_count() -> int:
	var count: int = 0
	for key: StringName in STREAM_PATHS.keys():
		if _streams.has(key):
			count += 1
	return count


func get_active_music_key() -> StringName:
	return _active_music_key


func set_music_track(track_key: StringName, fade_seconds: float = 1.2) -> StringName:
	var resolved: StringName = track_key if _streams.has(track_key) else &"bgm_ambient"
	if not _streams.has(resolved):
		return &""
	if resolved == _active_music_key:
		return resolved
	_active_music_key = resolved
	if not is_instance_valid(_bgm_player) or not is_instance_valid(_bgm_player_alt):
		return resolved
	_active_bgm_slot = 1 - _active_bgm_slot
	var incoming: AudioStreamPlayer = _bgm_player if _active_bgm_slot == 0 else _bgm_player_alt
	incoming.stream = _streams[resolved]
	incoming.volume_db = BGM_SILENT_DB
	if DisplayServer.get_name() != "headless":
		incoming.play()
	_music_fade_elapsed = 0.0
	_music_fade_duration = maxf(0.1, fade_seconds)
	_music_fading = true
	return resolved


func is_wind_loop_dedicated() -> bool:
	return is_instance_valid(_wind_player) and (_wind_player not in _sfx_pool)


static func linear_volume_to_bus_db(linear_vol: float, headroom_db: float) -> float:
	var v: float = clampf(linear_vol, 0.0, 1.0)
	if v <= 0.001:
		return MUTED_BUS_DB
	return headroom_db + linear_to_db(v)


static func get_pentatonic_pitch_for_streak(streak: int) -> float:
	var idx: int = clampi(streak - 1, 0, PENTATONIC_RATIOS.size() - 1)
	return PENTATONIC_RATIOS[idx]


func is_all_muted() -> bool:
	if SaveManager == null:
		return false
	var sfx_off: bool = SaveManager.sfx_muted or SaveManager.sfx_volume <= 0.001
	var mus_off: bool = SaveManager.music_muted or SaveManager.music_volume <= 0.001
	return sfx_off and mus_off


func toggle_master_mute() -> bool:
	var mute_now: bool = not is_all_muted()
	set_sfx_muted(mute_now)
	set_music_muted(mute_now)
	if not mute_now:
		if SaveManager != null and SaveManager.sfx_volume <= 0.001:
			set_sfx_volume(1.0)
		if SaveManager != null and SaveManager.music_volume <= 0.001:
			set_music_volume(1.0)
		play_ui_tap()
	return mute_now


func set_sfx_muted(muted: bool) -> void:
	if SaveManager != null:
		SaveManager.sfx_muted = muted
		SaveManager.save_progress()
	_apply_bus_volumes_and_mutes()


func set_music_muted(muted: bool) -> void:
	if SaveManager != null:
		SaveManager.music_muted = muted
		SaveManager.save_progress()
	_apply_bus_volumes_and_mutes()


func set_sfx_volume(linear_vol: float, persist: bool = true) -> void:
	var v: float = clampf(linear_vol, 0.0, 1.0)
	if SaveManager != null:
		SaveManager.sfx_volume = v
		if v > 0.001 and SaveManager.sfx_muted:
			SaveManager.sfx_muted = false
		if persist:
			SaveManager.save_progress()
	_apply_bus_volumes_and_mutes()


func set_music_volume(linear_vol: float, persist: bool = true) -> void:
	var v: float = clampf(linear_vol, 0.0, 1.0)
	if SaveManager != null:
		SaveManager.music_volume = v
		if v > 0.001 and SaveManager.music_muted:
			SaveManager.music_muted = false
		if persist:
			SaveManager.save_progress()
	_apply_bus_volumes_and_mutes()


func _apply_bus_volumes_and_mutes() -> void:
	var sfx_vol: float = SaveManager.sfx_volume if SaveManager != null else 1.0
	var mus_vol: float = SaveManager.music_volume if SaveManager != null else 1.0
	var sfx_off: bool = (SaveManager != null and SaveManager.sfx_muted) or sfx_vol <= 0.001
	var mus_off: bool = (SaveManager != null and SaveManager.music_muted) or mus_vol <= 0.001

	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, linear_volume_to_bus_db(sfx_vol, SFX_BUS_HEADROOM_DB))
		AudioServer.set_bus_mute(sfx_idx, sfx_off)
	var mus_idx: int = AudioServer.get_bus_index("Music")
	if mus_idx >= 0:
		AudioServer.set_bus_volume_db(mus_idx, linear_volume_to_bus_db(mus_vol, MUSIC_BUS_HEADROOM_DB))
		AudioServer.set_bus_mute(mus_idx, mus_off)


func play_clutch_strain() -> void:
	_play_sfx(&"land_thud", 0.62, -3.2)
	_play_sfx(&"release", 0.68, -6.5)


func play_best_line_pass() -> void:
	_play_sfx(&"prism_chime", 1.18, -1.2)
	_play_sfx(&"perfect_chime", 1.4983, -2.8)


func play_stabilizer_chime() -> void:
	_play_sfx(&"resonance_bloom", 1.12, -2.4)


func play_ui_tap() -> void:
	_play_sfx(&"ui_tap", _rng.randf_range(0.97, 1.04), -4.0)


func play_anchor_slam() -> void:
	_play_sfx(&"anchor_slam", _rng.randf_range(0.96, 1.03), -1.4)


func play_prism_chime() -> void:
	_play_sfx(&"prism_chime", _rng.randf_range(0.98, 1.04), -1.8)


func play_blitz_tick() -> void:
	_play_sfx(&"blitz_tick", _rng.randf_range(0.99, 1.02), -4.2)


func play_blitz_timeup() -> void:
	_suppress_next_collapse_sfx = true
	_play_sfx(&"blitz_timeup", 1.0, -1.6)


func play_blitz_penalty() -> void:
	_play_sfx(&"collapse_whoosh", _rng.randf_range(1.18, 1.28), -3.5)


func play_chrono_start() -> void:
	_play_sfx(&"chrono_start", 1.0, -1.5)


func play_chrono_end() -> void:
	_play_sfx(&"chrono_end", 1.0, -2.2)


func play_brace_lock() -> void:
	_play_sfx(&"brace_lock", 1.0, -1.2)


func play_star_stamp(star_index: int) -> void:
	match star_index:
		1:
			_play_sfx(&"star_1", 1.0, -2.0)
		2:
			_play_sfx(&"star_2", 1.0, -1.8)
		_:
			_play_sfx(&"star_3", 1.0, -1.4)


func set_wind_loop_active(active: bool) -> void:
	_wind_allowed = active
	if not active:
		_wind_target_db = WIND_SILENT_DB


func _load_all_streams() -> void:
	for key: StringName in STREAM_PATHS.keys():
		var path: String = STREAM_PATHS[key]
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			if stream != null:
				if (key == &"bgm_ambient" or key == &"wind_loop") and stream is AudioStreamOggVorbis:
					(stream as AudioStreamOggVorbis).loop = true
				_streams[key] = stream
	for opt_key: StringName in OPTIONAL_STREAM_PATHS.keys():
		var opt_path: String = OPTIONAL_STREAM_PATHS[opt_key]
		if ResourceLoader.exists(opt_path):
			var opt_stream: AudioStream = load(opt_path) as AudioStream
			if opt_stream != null:
				if opt_stream is AudioStreamOggVorbis:
					(opt_stream as AudioStreamOggVorbis).loop = true
				_streams[opt_key] = opt_stream


func _build_players() -> void:
	var sfx_bus: StringName = &"SFX" if AudioServer.get_bus_index("SFX") >= 0 else &"Master"
	for i: int in range(SFX_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxVoice_%d" % i
		player.bus = sfx_bus
		add_child(player)
		_sfx_pool.append(player)

	# Dedicated looping Wind Gust player (separate from 8-voice one-shot SFX pool!)
	_wind_player = AudioStreamPlayer.new()
	_wind_player.name = "WindGustLoop"
	_wind_player.bus = sfx_bus
	_wind_player.volume_db = WIND_SILENT_DB
	add_child(_wind_player)

	var music_bus: StringName = &"Music" if AudioServer.get_bus_index("Music") >= 0 else &"Master"
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "AmbientSkyBed"
	_bgm_player.bus = music_bus
	_bgm_player.volume_db = BGM_BASE_DB
	add_child(_bgm_player)

	_bgm_player_alt = AudioStreamPlayer.new()
	_bgm_player_alt.name = "AmbientSkyBedAlt"
	_bgm_player_alt.bus = music_bus
	_bgm_player_alt.volume_db = BGM_SILENT_DB
	add_child(_bgm_player_alt)


func _sync_bus_mutes_from_save() -> void:
	_apply_bus_volumes_and_mutes()


func _start_ambient_if_ready() -> void:
	if _bgm_player == null or not _streams.has(&"bgm_ambient"):
		return
	_bgm_player.stream = _streams[&"bgm_ambient"]
	if DisplayServer.get_name() != "headless":
		_bgm_player.play()


func _connect_events() -> void:
	if Events == null:
		return
	Events.block_released.connect(_on_block_released)
	Events.block_settled.connect(_on_block_settled)
	Events.sun_shard_collected.connect(_on_sun_shard_collected)
	Events.run_ended.connect(_on_run_ended)
	Events.overdrive_changed.connect(_on_overdrive_changed)
	Events.campaign_victory.connect(_on_campaign_victory)
	Events.wind_changed.connect(_on_wind_changed)
	Events.pause_toggled.connect(_on_pause_toggled)


func _play_sfx(key: StringName, pitch: float = 1.0, volume_db: float = -2.0) -> void:
	if not _streams.has(key) or _sfx_pool.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		return
	var player: AudioStreamPlayer = _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	player.stream = _streams[key]
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


func _on_block_released(_floor_index: int) -> void:
	_play_sfx(&"release", _rng.randf_range(0.96, 1.05), -4.5)


func _on_block_settled(floor_index: int, quality: StringName, _points_awarded: int, streak: int) -> void:
	# Tactile warm stone/wood landing thud with subtle organic pitch variation
	_play_sfx(&"land_thud", _rng.randf_range(0.94, 1.06), -2.5)

	if floor_index > 0 and floor_index % 10 == 0:
		_play_sfx(&"crown_fanfare", 1.0, -1.5)
	elif quality == &"perfect":
		_play_sfx(&"perfect_chime", get_pentatonic_pitch_for_streak(streak), -1.8)
		if streak == 3:
			_play_sfx(&"resonance_bloom", 1.0, -3.5)


func _on_sun_shard_collected(_amount: int, _total_shards: int) -> void:
	_play_sfx(&"shard_pickup", _rng.randf_range(0.98, 1.06), -2.5)


func _on_run_ended(_final_score: int, _floors_built: int, _max_streak: int, _is_new_best: bool) -> void:
	set_wind_loop_active(false)
	if _suppress_next_collapse_sfx:
		_suppress_next_collapse_sfx = false
		return
	_play_sfx(&"collapse_whoosh", _rng.randf_range(0.95, 1.03), -2.0)


func _on_overdrive_changed(active: bool, _streak: int) -> void:
	if active:
		_play_sfx(&"overdrive_swell", 1.0, -1.6)


func _on_campaign_victory(
	_level_id: int,
	_final_score: int,
	_floors_built: int,
	_max_streak: int,
	_stars_earned: int,
	_reward_shards: int,
	_is_new_best: bool
) -> void:
	set_wind_loop_active(false)
	_play_sfx(&"level_complete", 1.0, -1.2)


func _on_wind_changed(wind_accel_x: float, max_wind: float) -> void:
	var mag: float = absf(wind_accel_x)
	if not _wind_allowed or max_wind <= 0.05 or mag < 0.18:
		_wind_target_db = WIND_SILENT_DB
		return
	var strength: float = clampf((mag - 0.18) / 2.4, 0.0, 1.0)
	_wind_target_db = lerpf(-34.0, -14.0, strength)


func _on_pause_toggled(is_paused: bool) -> void:
	if is_paused:
		_wind_allowed = false
		_wind_target_db = WIND_SILENT_DB
	else:
		_wind_allowed = true
