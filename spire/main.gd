extends Node3D
## Persistent 3D World, Sanctuary Campaign & 4 Instant Arcade Modes Controller for Solaris Spire (Phase 7.5).
## Supports:
##   - AppFlow state machine (SPLASH -> TITLE -> MODES / MAP -> PLAYING -> PAUSED -> GAMEOVER / VICTORY)
##   - Sanctuary Campaign (4 Worlds / 16 Levels, independent per-world openers L1/L5/L9/L13)
##   - 4 Instant Arcade Modes (Endless Zenith, Gale Trial, Obelisk Precision, Solar Blitz 60s)
##   - 3 Special Blocks (ANCHOR, PRISM, 1.85m OBELISK) + dynamic supporting-width physics math
##   - Mid-air Wind Gusts (strict cutoff on first contact + WIND MASTER! +2x)
##   - 5x+ Solar Overdrive fever mode + wind-safe 3D alignment guide beam
##   - Circular floating Power-Ups (Chrono Calm & Golden Brace) with strict touch isolation
##   - Complete Android Back-button navigation across every screen.

enum AppFlow {
	SPLASH,
	TITLE,
	MODES,
	MAP,
	PLAYING,
	PAUSED,
	GAMEOVER,
	VICTORY,
}

enum ArcadeMode {
	CAMPAIGN,
	ENDLESS,
	GALE,
	OBELISK,
	BLITZ,
}

enum RunState {
	AIMING,
	DROPPING,
	SETTLING,
	GAME_OVER,
	PAUSED,
}

const PERFECT_TOLERANCE_BASE: float = 0.14
const PERFECT_TOLERANCE_RESONANCE: float = 0.20
const RESONANCE_ASSIST_LIMIT: float = 0.26
const RESONANCE_MAX_PULL: float = 0.06
const FAIL_TILT_DEG: float = 48.0
const SETTLE_LIN_VEL: float = 0.08
const SETTLE_ANG_VEL: float = 0.12
const SETTLE_HOLD_SECONDS: float = 0.22
const SETTLE_TIMEOUT_SECONDS: float = 2.40
const DYNAMIC_TOP_WINDOW: int = 4
const INPUT_DEBOUNCE_SECONDS: float = 0.14
const RETRY_GRACE_SECONDS: float = 0.35
const WIND_MASTER_THRESHOLD: float = 1.15
const CHRONO_CALM_DURATION: float = 4.0
const BLITZ_START_SECONDS: float = 60.0
const BLITZ_PERFECT_BONUS_SEC: float = 3.0
const BLITZ_MISS_PENALTY_SEC: float = 5.0
const CONTINUE_FLOOR_MIN: int = 15
const CONTINUE_MAX_PER_RUN: int = 2
const CONTINUE_GRACE_SECONDS: float = 0.80
const CONTINUE_COST_TIER1: int = 15 # Floors 15-24 (2x = 30 on Continue #2)
const CONTINUE_COST_TIER2: int = 25 # Floors 25-39 (2x = 50 on Continue #2)
const CONTINUE_COST_TIER3: int = 40 # Floors 40+   (2x = 80 on Continue #2)
const SHADOW_ACTIVE_FLOORS: int = 5
const VISIBLE_BELOW_SUMMIT_FLOORS: int = 12

@onready var world_environment: WorldEnvironment = %WorldEnvironment
@onready var sun_light: DirectionalLight3D = %SunLight
@onready var main_camera: SpireCamera = %MainCamera
@onready var tower_root: Node3D = %TowerRoot
@onready var vfx_root: Node3D = %VfxRoot

var app_flow: AppFlow = AppFlow.SPLASH
var active_mode: ArcadeMode = ArcadeMode.ENDLESS
var state: RunState = RunState.AIMING
var is_campaign_mode: bool = false
var active_level_id: int = 1
var active_level_cfg: Dictionary = {}

var score: int = 0
var floor_count: int = 0
var streak: int = 0
var max_streak: int = 0
var run_shards: int = 0
var overdrive_active: bool = false
var blitz_time_left: float = BLITZ_START_SECONDS

var _pedestal: PedestalIsland
var _crane: CraneRig
var _sky_mood: SkyMood
var _sky_backdrop: SkyBackdrop
var _fail_zone: Area3D
var _active_shard: SunShardPickup
var _hud: SolarisHud
var _overdrive_guide: OverdriveGuideVfx
var _wind_streaks: WindStreaksVfx
var _summit_aura: SummitAuraVfx
var _best_line: BestLineVfx
var _drop_shadow: DropShadowVfx

var _stacked_blocks: Array[TowerBlock] = []
var _decorative_blocks: Array[TowerBlock] = []
var _decorative_shard: SunShardPickup
var _active_block: TowerBlock
var _next_tier: TowerBlock.BlockTier = TowerBlock.BlockTier.TERRACOTTA
var _next_accent: int = 0

var _summit_y: float = 0.0
var _summit_center_xz: Vector2 = Vector2.ZERO
var _support_width: float = TowerBlock.CROWN_WIDTH # Pedestal landing collider is 2.45m!
var _input_lock_timer: float = 0.0
var _hud_touch_guard_timer: float = 0.0
var _retry_lock_timer: float = 0.0
var _settle_calm_timer: float = 0.0
var _settle_elapsed: float = 0.0
var _evaluated_landing_quality: bool = false
var _last_landing_quality: StringName = &"normal"
var _is_showcase_mode: bool = false
var _was_app_paused: bool = false
var _pre_pause_state: RunState = RunState.AIMING
var _blitz_missed_reloads: int = 0
var _blitz_penalty_cooldown: float = 0.0
var _last_blitz_tick_sec: int = 11

# Wind Gust runtime state
var _wind_max: float = 0.0
var _wind_period: float = 6.5
var _wind_time: float = 0.0
var _current_wind_accel: float = 0.0
var _manual_wind_override: bool = false
var _active_drop_wind_accel: float = 0.0
var _last_wind_master_triggered: bool = false

# Power-Up per-run limits, Continue state & v1.0 gameplay polish state
var _chrono_used_this_run: bool = false
var _brace_used_this_run: bool = false
var _chrono_remaining: float = 0.0
var continues_used_this_run: int = 0
var _continue_grace_timer: float = 0.0
var _stabilizer_tolerance_bonus: float = 0.0
var _stabilizer_triggers_this_run: int = 0
var _floor6_mist_triggered: bool = false
var _floor_bonus_paid_shards: int = 0
var _last_clutch_triggered: bool = false


func _ready() -> void:
	get_tree().quit_on_go_back = false
	_configure_desktop_window()
	_configure_lighting_defaults()
	_build_world_systems()
	apply_graphics_and_fps_settings()
	enter_splash()


func apply_graphics_and_fps_settings() -> void:
	apply_graphics_for_context(OS.get_name(), get_viewport())


func apply_graphics_for_context(os_name: String, vp: Viewport) -> Dictionary:
	## Enforces mobile GLES3 safety (MSAA strictly DISABLED on Android & whenever scaling_3d_scale < 1.0)
	## and applies saved mobile performance tier or desktop V-Sync + quality preset.
	var is_mobile: bool = (os_name == "Android" or os_name == "iOS")
	var target_scale: float = 1.0
	var target_msaa: Viewport.MSAA = Viewport.MSAA_DISABLED
	var target_fps: int = 0

	var is_low_tier: bool = false
	var shadow_dist: float = 38.0

	if is_mobile:
		var tier: String = SaveManager.mobile_perf_tier if SaveManager != null else "balanced"
		match tier:
			"battery":
				target_fps = 30
				target_scale = 0.78
				is_low_tier = true
				shadow_dist = 28.0
			"high":
				target_fps = 120
				target_scale = 1.0
				shadow_dist = 36.0
			_:
				target_fps = 60
				target_scale = 0.90
				shadow_dist = 34.0
		target_msaa = Viewport.MSAA_DISABLED
	else:
		var vsync_on: bool = SaveManager.desktop_vsync if SaveManager != null else true
		if DisplayServer.get_name() != "headless":
			DisplayServer.window_set_vsync_mode(
				DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED
			)
		target_fps = 0
		var qual: String = SaveManager.desktop_quality if SaveManager != null else "high"
		match qual:
			"low":
				target_scale = 0.85
				target_msaa = Viewport.MSAA_DISABLED
				is_low_tier = true
				shadow_dist = 28.0
			"medium":
				target_scale = 1.0
				target_msaa = Viewport.MSAA_DISABLED
				shadow_dist = 34.0
			_:
				target_scale = 1.0
				target_msaa = Viewport.MSAA_2X
				shadow_dist = 38.0

	# Hard GLES3 safety invariant: NEVER allow MSAA when scaling_3d_scale < 1.0 or on mobile!
	if target_scale < 0.999 or is_mobile:
		target_msaa = Viewport.MSAA_DISABLED

	if vp != null:
		vp.scaling_3d_scale = target_scale
		vp.msaa_3d = target_msaa
	if sun_light != null:
		sun_light.directional_shadow_max_distance = shadow_dist
		sun_light.directional_shadow_mode = (
			DirectionalLight3D.SHADOW_ORTHOGONAL if is_low_tier else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		)
	var shadow_atlas_sz: int = 1024 if is_low_tier else 2048
	RenderingServer.directional_shadow_atlas_set_size(shadow_atlas_sz, true)
	if _sky_mood != null:
		_sky_mood.enable_post_glow = not is_low_tier
		_sky_mood.enable_depth_fog = not is_low_tier
		_sky_mood.apply_mood_value(_sky_mood.get_current_mood())
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = target_fps
	return {
		"scale": target_scale,
		"msaa": int(target_msaa),
		"max_fps": target_fps,
		"shadow_dist": shadow_dist,
		"shadow_atlas": shadow_atlas_sz,
		"glow_enabled": not is_low_tier,
		"fog_enabled": not is_low_tier,
	}


func _configure_desktop_window() -> void:
	if OS.get_name() == "Android" or OS.get_name() == "iOS":
		return
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_min_size(Vector2i(420, 640))
	if _has_cli_resolution_override():
		return
	# If launched via CLI --resolution (Godot strips --resolution before GDScript sees cmdline args),
	# respect the requested custom viewport size instead of snapping back to 1280x720.
	var cur_sz: Vector2i = DisplayServer.window_get_size()
	if cur_sz != Vector2i(1280, 720):
		return
	var saved_mode: String = SaveManager.display_mode if SaveManager != null else "windowed"
	apply_desktop_display_mode(saved_mode, false)


func _has_cli_resolution_override() -> bool:
	for arg: String in OS.get_cmdline_args():
		if arg == "--resolution" or arg.begins_with("--resolution="):
			return true
	return false


func apply_desktop_display_mode(mode: String, persist: bool = true) -> void:
	var norm_mode: String = "fullscreen" if mode.to_lower() == "fullscreen" else "windowed"
	if persist and SaveManager != null:
		SaveManager.set_display_mode(norm_mode)
	if OS.get_name() != "Android" and OS.get_name() != "iOS" and DisplayServer.get_name() != "headless":
		if norm_mode == "fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			var scr: int = DisplayServer.window_get_current_screen()
			var usable: Rect2i = DisplayServer.screen_get_usable_rect(scr)
			var target_w: int = mini(1280, maxi(420, int(float(usable.size.x) * 0.90)))
			var target_h: int = mini(720, maxi(640, int(float(usable.size.y) * 0.88)))
			var target_sz: Vector2i = Vector2i(target_w, target_h)
			DisplayServer.window_set_size(target_sz)
			var centered_pos: Vector2i = usable.position + (usable.size - target_sz) / 2
			DisplayServer.window_set_position(centered_pos)
	if _hud != null:
		_hud.refresh_display_mode_ui()


func toggle_desktop_display_mode() -> void:
	var cur_mode: String = SaveManager.display_mode if SaveManager != null else "windowed"
	var next_mode: String = "windowed" if cur_mode == "fullscreen" else "fullscreen"
	apply_desktop_display_mode(next_mode, true)


func _on_quit_requested() -> void:
	if SaveManager != null:
		SaveManager.save_progress()
	if DisplayServer.get_name() != "headless":
		get_tree().quit()


func _exit_tree() -> void:
	# Prevent GLES3 Sky cubemap RID shutdown warnings cleanly on exit.
	if is_instance_valid(world_environment):
		world_environment.environment = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_was_app_paused = true
		if SaveManager != null:
			SaveManager.save_progress()
		if what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.get_name() != "Android" and OS.get_name() != "iOS" and DisplayServer.get_name() != "headless":
			Engine.max_fps = 24
		if app_flow == AppFlow.PLAYING:
			set_paused(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if OS.get_name() != "Android" and OS.get_name() != "iOS" and DisplayServer.get_name() != "headless":
			apply_graphics_and_fps_settings()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if _was_app_paused:
			_was_app_paused = false
			if app_flow == AppFlow.PLAYING:
				set_paused(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_navigation()


func handle_back_navigation() -> StringName:
	## Complete Android Back-button navigation stack across every screen.
	if _hud != null and _hud.is_splash_active():
		_hud.skip_splash()
		return &"splash_to_title"
	if _hud != null and _hud.is_photo_mode_hidden():
		_hud.toggle_photo_mode()
		return &"photo_mode_exit"
	if _hud != null and _hud.is_submodal_open():
		_hud.close_active_submodal()
		return &"close_submodal"
	match app_flow:
		AppFlow.MODES:
			return_to_title()
			return &"modes_to_title"
		AppFlow.MAP:
			return_to_title()
			return &"map_to_title"
		AppFlow.PLAYING:
			set_paused(true)
			return &"playing_to_pause"
		AppFlow.PAUSED:
			set_paused(false)
			return &"pause_to_playing"
		AppFlow.GAMEOVER, AppFlow.VICTORY:
			if is_campaign_mode:
				enter_map()
				return &"summary_to_map"
			enter_modes()
			return &"summary_to_modes"
		_:
			if DisplayServer.get_name() != "headless":
				get_tree().quit()
			return &"title_quit"


func notify_hud_button_interaction() -> void:
	## Prevents touch-down/release on floating circular HUD buttons from leaking a stray block drop.
	_hud_touch_guard_timer = 0.22


func _unhandled_input(event: InputEvent) -> void:
	if _is_showcase_mode:
		return

	if app_flow == AppFlow.SPLASH:
		if event is InputEventKey and (event as InputEventKey).pressed:
			if _hud != null:
				_hud.skip_splash()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			match key_ev.keycode:
				KEY_R:
					if app_flow == AppFlow.PLAYING or app_flow == AppFlow.GAMEOVER or app_flow == AppFlow.PAUSED or app_flow == AppFlow.VICTORY:
						restart_current_mode()
						get_viewport().set_input_as_handled()
					return
				KEY_Q:
					if app_flow == AppFlow.PLAYING and state == RunState.AIMING and (_hud == null or not _hud.is_modal_open()):
						activate_chrono_calm()
						get_viewport().set_input_as_handled()
					return
				KEY_E:
					if app_flow == AppFlow.PLAYING and (_hud == null or not _hud.is_modal_open()):
						activate_golden_brace()
						get_viewport().set_input_as_handled()
					return
				KEY_C:
					if app_flow == AppFlow.GAMEOVER and _retry_lock_timer <= 0.0:
						var offer: Dictionary = get_continue_offer_state()
						if bool(offer["eligible"]) and bool(offer["can_afford"]):
							activate_continue()
							get_viewport().set_input_as_handled()
					return
				KEY_H:
					if (app_flow == AppFlow.GAMEOVER or app_flow == AppFlow.VICTORY) and _hud != null:
						_hud.toggle_photo_mode()
						get_viewport().set_input_as_handled()
					return
				KEY_1:
					if OS.is_debug_build() and PaletteCatalog != null:
						PaletteCatalog.set_active_palette(&"terracotta")
					return
				KEY_2:
					if OS.is_debug_build() and PaletteCatalog != null:
						PaletteCatalog.set_active_palette(&"aegean")
					return
				KEY_3:
					if OS.is_debug_build() and PaletteCatalog != null:
						PaletteCatalog.set_active_palette(&"obsidian")
					return
				KEY_ESCAPE:
					handle_back_navigation()
					get_viewport().set_input_as_handled()
					return

	if app_flow != AppFlow.PLAYING:
		if app_flow == AppFlow.GAMEOVER and event.is_action_pressed("drop_block") and _retry_lock_timer <= 0.0:
			if not (event is InputEventKey and (event as InputEventKey).alt_pressed):
				restart_current_mode()
				get_viewport().set_input_as_handled()
		return

	if state == RunState.PAUSED or _hud_touch_guard_timer > 0.0:
		return
	if _hud != null and _hud.is_modal_open():
		return

	var trigger_tap: bool = false
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed and touch.index == 0:
			if _hud == null or not _hud.is_point_over_interactive_button(touch.position):
				trigger_tap = true
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var hovered: Control = get_viewport().gui_get_hovered_control()
			var over_btn: bool = (hovered is BaseButton) or (_hud != null and _hud.is_point_over_interactive_button(mb.position))
			if not over_btn:
				trigger_tap = true
	elif event.is_action_pressed("drop_block"):
		if not (event is InputEventKey and (event as InputEventKey).alt_pressed):
			trigger_tap = true

	if trigger_tap:
		handle_primary_tap()
		get_viewport().set_input_as_handled()


func enter_splash() -> void:
	_is_showcase_mode = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	app_flow = AppFlow.SPLASH
	if AudioManager != null:
		AudioManager.set_wind_loop_active(false)
		AudioManager.set_music_track(&"bgm_ambient")
	_clear_run_nodes()
	_reset_vfx_overlays()
	if _crane != null:
		_crane.set_crane_visible(false)
	_build_decorative_spire()
	if _sky_mood != null:
		_sky_mood.set_mood_immediate(1.05)
	if _sky_backdrop != null:
		_sky_backdrop.set_anchor_height(1.8)
		_sky_backdrop.set_title_framing(true, true)
	if main_camera != null:
		main_camera.set_orbit_mode(true, Vector3(0.0, 2.05, 0.0), 15.8, 8.5, 14.2, true, 34.0)
	if _hud != null:
		_hud.show_splash()


func enter_title(immediate_camera: bool = false) -> void:
	_is_showcase_mode = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	app_flow = AppFlow.TITLE
	if AudioManager != null:
		AudioManager.set_wind_loop_active(false)
		AudioManager.set_music_track(&"bgm_ambient")
	_clear_run_nodes()
	_reset_vfx_overlays()
	if _crane != null:
		_crane.set_crane_visible(false)
	if _decorative_blocks.is_empty():
		_build_decorative_spire()
	if _sky_mood != null:
		if immediate_camera:
			_sky_mood.set_mood_immediate(1.05)
		else:
			_sky_mood.set_target_mood(1.05)
	if _sky_backdrop != null:
		_sky_backdrop.set_anchor_height(1.8)
		_sky_backdrop.set_title_framing(true, immediate_camera)
	if main_camera != null:
		main_camera.set_orbit_mode(true, Vector3(0.0, 2.05, 0.0), 15.8, 8.5, 14.2, immediate_camera, 34.0)
	if _hud != null:
		_hud.show_title()


func enter_modes() -> void:
	_is_showcase_mode = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	app_flow = AppFlow.MODES
	if AudioManager != null:
		AudioManager.set_wind_loop_active(false)
		AudioManager.set_music_track(&"bgm_ambient")
	_clear_run_nodes()
	_reset_vfx_overlays()
	if _crane != null:
		_crane.set_crane_visible(false)
	if _decorative_blocks.is_empty():
		_build_decorative_spire()
	if _sky_mood != null:
		_sky_mood.set_target_mood(1.18)
	if _sky_backdrop != null:
		_sky_backdrop.set_title_framing(true, false)
	if main_camera != null:
		main_camera.set_orbit_mode(true, Vector3(0.0, 2.05, 0.0), 16.5, 6.0, 14.2, false)
	if _hud != null:
		_hud.show_modes()


func enter_map() -> void:
	_is_showcase_mode = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	app_flow = AppFlow.MAP
	if AudioManager != null:
		AudioManager.set_wind_loop_active(false)
		AudioManager.set_music_track(&"bgm_ambient")
	_clear_run_nodes()
	_reset_vfx_overlays()
	if _crane != null:
		_crane.set_crane_visible(false)
	if _decorative_blocks.is_empty():
		_build_decorative_spire()
	if _sky_mood != null:
		_sky_mood.set_target_mood(1.25)
	if _sky_backdrop != null:
		_sky_backdrop.set_title_framing(true, false)
	if main_camera != null:
		main_camera.set_orbit_mode(true, Vector3(0.0, 2.05, 0.0), 16.5, 6.0, 14.2, false)
	if _hud != null:
		_hud.show_world_map()


func return_to_title() -> void:
	enter_title(false)


func play_last_or_default() -> void:
	## Hero Title PLAY CTA: immediately launches last-played mode or Campaign Level!
	var last_m: String = SaveManager.last_played_mode if SaveManager != null else "campaign"
	match last_m:
		"endless":
			start_arcade_mode(&"endless", true)
		"gale":
			start_arcade_mode(&"gale", true)
		"obelisk":
			start_arcade_mode(&"obelisk", true)
		"blitz":
			start_arcade_mode(&"blitz", true)
		_:
			var lvl_id: int = SaveManager.last_campaign_level if SaveManager != null else 1
			if SaveManager != null and not SaveManager.is_level_unlocked(lvl_id):
				lvl_id = 1
			start_campaign_level(lvl_id, true)


func enter_playing(smooth_camera: bool = true) -> void:
	start_endless_run(smooth_camera)


func start_endless_run(smooth_from_title: bool = false) -> void:
	start_arcade_mode(&"endless", smooth_from_title)


func start_arcade_mode(mode_id: StringName, smooth_from_title: bool = true) -> void:
	is_campaign_mode = false
	active_level_id = 0
	active_level_cfg = {}
	match mode_id:
		&"gale":
			active_mode = ArcadeMode.GALE
		&"obelisk":
			active_mode = ArcadeMode.OBELISK
		&"blitz":
			active_mode = ArcadeMode.BLITZ
		_:
			active_mode = ArcadeMode.ENDLESS
	if SaveManager != null and not _is_showcase_mode:
		SaveManager.set_last_played_mode(String(get_active_mode_id()))
	start_new_run(smooth_from_title)


func start_campaign_level(level_id: int, smooth_camera: bool = true) -> void:
	is_campaign_mode = true
	active_mode = ArcadeMode.CAMPAIGN
	active_level_id = clampi(level_id, 1, LevelCatalog.TOTAL_LEVELS)
	active_level_cfg = LevelCatalog.get_level(active_level_id)
	if SaveManager != null and not _is_showcase_mode:
		SaveManager.set_last_played_mode("campaign", active_level_id)
	start_new_run(smooth_camera)


func get_active_mode_id() -> StringName:
	match active_mode:
		ArcadeMode.GALE:
			return &"gale"
		ArcadeMode.OBELISK:
			return &"obelisk"
		ArcadeMode.BLITZ:
			return &"blitz"
		ArcadeMode.CAMPAIGN:
			return &"campaign"
		_:
			return &"endless"


func restart_current_mode() -> void:
	if is_campaign_mode and active_level_id >= 1:
		start_campaign_level(active_level_id, false)
	else:
		start_arcade_mode(get_active_mode_id(), false)


func start_next_campaign_level() -> void:
	if active_level_id < LevelCatalog.TOTAL_LEVELS:
		start_campaign_level(active_level_id + 1, true)
	else:
		enter_map()


func handle_primary_tap() -> void:
	if _hud_touch_guard_timer > 0.0:
		return
	if app_flow == AppFlow.PLAYING and state == RunState.AIMING:
		if _input_lock_timer <= 0.0:
			_release_active_block()
	elif app_flow == AppFlow.GAMEOVER and state == RunState.GAME_OVER:
		if _retry_lock_timer <= 0.0:
			restart_current_mode()


func set_paused(paused: bool) -> void:
	if app_flow != AppFlow.PLAYING and app_flow != AppFlow.PAUSED:
		return
	if paused == (app_flow == AppFlow.PAUSED):
		return
	if paused:
		# Save exact RunState (AIMING / DROPPING / SETTLING) so mid-drop pause NEVER skips landing evaluation!
		_pre_pause_state = state if state != RunState.PAUSED else RunState.AIMING
		Engine.time_scale = 1.0
		app_flow = AppFlow.PAUSED
		state = RunState.PAUSED
		get_tree().paused = true
	else:
		get_tree().paused = false
		app_flow = AppFlow.PLAYING
		if _pre_pause_state == RunState.DROPPING or _pre_pause_state == RunState.SETTLING:
			state = _pre_pause_state if is_instance_valid(_active_block) else RunState.AIMING
		else:
			state = RunState.AIMING
		_hud_touch_guard_timer = 0.22
	if Events != null:
		Events.pause_toggled.emit(paused)
		if not paused:
			_emit_powerups_state()
			var best: int = _get_current_mode_best_score()
			Events.score_updated.emit(score, maxi(score, best), floor_count, streak)
			if _wind_max > 0.05:
				Events.wind_changed.emit(_current_wind_accel, _wind_max)
			if active_mode == ArcadeMode.BLITZ:
				Events.blitz_timer_updated.emit(blitz_time_left, 0.0)


func start_new_run(smooth_from_title: bool = false) -> void:
	_is_showcase_mode = false
	get_tree().paused = false
	Engine.time_scale = 1.0

	_clear_decorative_spire()
	_clear_run_nodes()
	_reset_vfx_overlays()

	score = 0
	floor_count = 0
	streak = 0
	max_streak = 0
	run_shards = 0
	overdrive_active = false
	blitz_time_left = BLITZ_START_SECONDS
	_blitz_missed_reloads = 0
	_blitz_penalty_cooldown = 0.0
	_last_blitz_tick_sec = 11
	_pre_pause_state = RunState.AIMING
	if AudioManager != null:
		AudioManager.set_wind_loop_active(true)
		var is_arcade_upbeat: bool = (active_mode == ArcadeMode.GALE or active_mode == ArcadeMode.OBELISK or active_mode == ArcadeMode.BLITZ)
		AudioManager.set_music_track(&"bgm_arcade" if is_arcade_upbeat else &"bgm_ambient")
	_summit_y = 0.0
	_summit_center_xz = Vector2.ZERO
	_support_width = TowerBlock.CROWN_WIDTH
	_input_lock_timer = INPUT_DEBOUNCE_SECONDS
	_hud_touch_guard_timer = 0.0
	_retry_lock_timer = 0.0
	_settle_calm_timer = 0.0
	_settle_elapsed = 0.0
	_evaluated_landing_quality = false
	_last_wind_master_triggered = false
	_chrono_used_this_run = false
	_brace_used_this_run = false
	_chrono_remaining = 0.0
	continues_used_this_run = 0
	_continue_grace_timer = 0.0
	_stabilizer_tolerance_bonus = 0.0
	_stabilizer_triggers_this_run = 0
	_floor6_mist_triggered = false
	_floor_bonus_paid_shards = 0
	_last_clutch_triggered = false

	# Mode-specific Wind Gust & sky mood configuration
	_manual_wind_override = false
	_wind_time = 0.0
	_current_wind_accel = 0.0
	_active_drop_wind_accel = 0.0
	var start_mood: float = 0.0
	if is_campaign_mode and not active_level_cfg.is_empty():
		_wind_max = float(active_level_cfg.get("wind_max", 0.0))
		_wind_period = float(active_level_cfg.get("wind_period", 6.5))
		start_mood = float(active_level_cfg.get("mood_start", 0.0))
	elif active_mode == ArcadeMode.GALE:
		_wind_max = 1.95
		_wind_period = 5.4
		_wind_time = 1.1 # Immediate readable breeze from Floor 1!
		start_mood = 0.85
	elif active_mode == ArcadeMode.OBELISK:
		_wind_max = 0.0
		_wind_period = 6.5
		start_mood = 1.75
	elif active_mode == ArcadeMode.BLITZ:
		_wind_max = 0.0
		_wind_period = 6.5
		start_mood = 1.05
	else:
		_wind_max = 0.0
		_wind_period = 6.8
		start_mood = 0.0

	app_flow = AppFlow.PLAYING
	state = RunState.AIMING

	if _crane != null:
		_crane.set_crane_visible(true)
		_crane.set_slowmo_factor(1.0)
		_crane.set_wind_bias(0.0)
	_update_fail_zone()

	if _sky_mood != null:
		if smooth_from_title:
			_sky_mood.set_target_mood(start_mood)
		else:
			_sky_mood.set_mood_immediate(start_mood)
	if _sky_backdrop != null:
		_sky_backdrop.set_anchor_height(0.0)
		_sky_backdrop.set_title_framing(false, not smooth_from_title)
	if main_camera != null:
		main_camera.transition_to_play(0.0, not smooth_from_title)

	if _hud != null:
		_hud.show_playing(is_campaign_mode, active_level_cfg, get_active_mode_id())

	if _best_line != null:
		if not is_campaign_mode and SaveManager != null:
			var rec_fl: int = SaveManager.get_arcade_best_floors(get_active_mode_id())
			_best_line.configure_best_floor(rec_fl, Vector2.ZERO)
		else:
			_best_line.hide_line()

	_arm_next_block(true)
	_emit_powerups_state()

	if Events != null:
		var best: int = _get_current_mode_best_score()
		Events.score_updated.emit(score, best, floor_count, streak)
		Events.wind_changed.emit(_current_wind_accel, _wind_max)
		Events.overdrive_changed.emit(false, 0)
		if active_mode == ArcadeMode.BLITZ:
			Events.blitz_timer_updated.emit(blitz_time_left, 0.0)
		if SaveManager != null:
			Events.shards_updated.emit(SaveManager.sun_shards)


func set_manual_wind_for_test(wind_accel_x: float) -> void:
	_manual_wind_override = true
	_wind_max = maxf(_wind_max, absf(wind_accel_x))
	_current_wind_accel = wind_accel_x
	if _crane != null:
		_crane.set_wind_bias(_current_wind_accel)
	if _wind_streaks != null:
		_wind_streaks.set_wind_state(_current_wind_accel, _summit_y + 1.5)
	if Events != null:
		Events.wind_changed.emit(_current_wind_accel, _wind_max)


func _count_braceable_blocks() -> int:
	var count: int = 0
	for blk: TowerBlock in _stacked_blocks:
		if is_instance_valid(blk) and not blk.freeze and not blk.is_failed and not blk.is_queued_for_deletion():
			count += 1
	return count


func can_activate_chrono_calm() -> bool:
	var has_chg: bool = SaveManager != null and SaveManager.chrono_calm_charges > 0
	return (
		app_flow == AppFlow.PLAYING
		and state == RunState.AIMING
		and _crane != null
		and _crane.has_payload()
		and not _chrono_used_this_run
		and _chrono_remaining <= 0.0
		and has_chg
	)


func can_activate_golden_brace() -> bool:
	var has_chg: bool = SaveManager != null and SaveManager.golden_brace_charges > 0
	return (
		app_flow == AppFlow.PLAYING
		and state != RunState.PAUSED
		and state != RunState.GAME_OVER
		and not _brace_used_this_run
		and _count_braceable_blocks() >= 2
		and has_chg
	)


func activate_chrono_calm() -> bool:
	notify_hud_button_interaction()
	if not can_activate_chrono_calm():
		return false
	if SaveManager == null or not SaveManager.consume_powerup(&"chrono_calm"):
		return false
	_chrono_used_this_run = true
	_chrono_remaining = CHRONO_CALM_DURATION
	if _crane != null:
		_crane.set_slowmo_factor(0.50)
	if AudioManager != null:
		AudioManager.play_chrono_start()
	_vibrate_if_enabled(18)
	_emit_powerups_state()
	if Events != null:
		Events.callout_requested.emit("SLOW-MO • 4s", Color("#7EE8FF"), Vector3(_summit_center_xz.x, _summit_y + 1.1, _summit_center_xz.y))
	return true


func activate_golden_brace() -> bool:
	notify_hud_button_interaction()
	if app_flow != AppFlow.PLAYING or state == RunState.PAUSED or state == RunState.GAME_OVER or _brace_used_this_run:
		return false
	if _count_braceable_blocks() < 2:
		# Prevent wasting an 18-shard charge on Floor 0-1 or an already-stable tower!
		if Events != null:
			var msg: String = "NEED 2+ FLOORS" if floor_count < 2 else "TOWER STABLE"
			Events.callout_requested.emit(msg, Color("#A8D8FF"), Vector3(_summit_center_xz.x, _summit_y + 1.0, _summit_center_xz.y))
		return false
	if SaveManager == null or not SaveManager.consume_powerup(&"golden_brace"):
		return false
	_brace_used_this_run = true

	var braced_blocks: Array[TowerBlock] = []
	var idx: int = _stacked_blocks.size() - 1
	while idx >= 0 and braced_blocks.size() < 3:
		var blk: TowerBlock = _stacked_blocks[idx]
		if is_instance_valid(blk) and not blk.freeze and not blk.is_failed and not blk.is_queued_for_deletion():
			blk.freeze_settled()
			braced_blocks.append(blk)
		idx -= 1

	# Staggered golden stabilization sweep across locked blocks (immediate on top, +0.07s, +0.14s)
	for i: int in range(braced_blocks.size()):
		var b_ref: TowerBlock = braced_blocks[i]
		if i == 0:
			_trigger_brace_block_vfx(b_ref)
		else:
			var delay_s: float = float(i) * 0.07
			var tmr: SceneTreeTimer = get_tree().create_timer(delay_s, false)
			tmr.timeout.connect(_trigger_brace_block_vfx.bind(b_ref), CONNECT_ONE_SHOT)

	if AudioManager != null:
		AudioManager.play_brace_lock()
	if main_camera != null:
		main_camera.add_trauma(0.22)
	_vibrate_if_enabled(26)
	_emit_powerups_state()
	if Events != null:
		Events.callout_requested.emit("GOLDEN BRACE!", Color("#FFE27A"), Vector3(_summit_center_xz.x, _summit_y + 1.15, _summit_center_xz.y))
	return true


func _trigger_brace_block_vfx(blk: TowerBlock) -> void:
	if not is_instance_valid(blk) or blk.is_queued_for_deletion():
		return
	blk.play_brace_flash()
	var fx_pos: Vector3 = Vector3(blk.global_position.x, blk.global_position.y - TowerBlock.HALF_HEIGHT + 0.04, blk.global_position.z)
	_spawn_perfect_ring(fx_pos)
	_spawn_impact_sparks(fx_pos, false)


func get_dynamic_margins(block_width: float) -> Dictionary:
	var eff_width: float = minf(_support_width, block_width)
	var scale_ratio: float = clampf(eff_width / TowerBlock.STANDARD_WIDTH, 0.84, 1.10)
	var resonance_on: bool = streak >= 3
	var perfect_win: float = (PERFECT_TOLERANCE_RESONANCE if resonance_on else PERFECT_TOLERANCE_BASE) * scale_ratio
	var assist_lim: float = RESONANCE_ASSIST_LIMIT * scale_ratio
	# 3x Perfect Stabilizer recovers landing margin softly toward standard pad width when narrowed
	var recovered_support: float = minf(TowerBlock.STANDARD_WIDTH, _support_width + _stabilizer_tolerance_bonus) if _support_width < TowerBlock.STANDARD_WIDTH else _support_width
	var max_save: float = clampf((recovered_support * 0.5) - 0.12, 0.72, 1.14)
	var close_call: float = max_save * 0.60
	var clutch_thresh: float = max_save * 0.78
	return {
		"support_width": _support_width,
		"perfect_window": perfect_win,
		"assist_limit": assist_lim,
		"max_save": max_save,
		"close_call": close_call,
		"clutch_thresh": clutch_thresh,
	}


func is_drop_shadow_allowed() -> bool:
	if active_mode == ArcadeMode.OBELISK:
		return false
	return SaveManager == null or SaveManager.drop_shadow_enabled


func is_continue_mode_eligible() -> bool:
	return active_mode == ArcadeMode.ENDLESS or active_mode == ArcadeMode.GALE


func get_continue_cost(p_floor: int = -1, p_used: int = -1) -> int:
	var fl: int = floor_count if p_floor < 0 else p_floor
	var used: int = continues_used_this_run if p_used < 0 else p_used
	if fl < CONTINUE_FLOOR_MIN:
		return 0
	var base_cost: int = CONTINUE_COST_TIER1
	if fl >= 40:
		base_cost = CONTINUE_COST_TIER3
	elif fl >= 25:
		base_cost = CONTINUE_COST_TIER2
	return base_cost * (2 if used >= 1 else 1)


func get_continue_offer_state() -> Dictionary:
	var shards_now: int = SaveManager.sun_shards if SaveManager != null else 0
	if not is_continue_mode_eligible():
		return {"eligible": false, "can_afford": false, "cost": 0, "remaining": 0, "shards": shards_now, "reason": &"mode_excluded"}
	if floor_count < CONTINUE_FLOOR_MIN:
		return {"eligible": false, "can_afford": false, "cost": 0, "remaining": 0, "shards": shards_now, "reason": &"below_floor_gate"}
	var rem: int = maxi(0, CONTINUE_MAX_PER_RUN - continues_used_this_run)
	if rem <= 0:
		return {"eligible": false, "can_afford": false, "cost": 0, "remaining": 0, "shards": shards_now, "reason": &"cap_reached"}
	var cost: int = get_continue_cost(floor_count, continues_used_this_run)
	return {
		"eligible": true,
		"can_afford": shards_now >= cost,
		"cost": cost,
		"remaining": rem,
		"shards": shards_now,
		"reason": &"ok" if shards_now >= cost else &"insufficient_shards",
	}


func activate_continue() -> bool:
	## Safe Structural Recovery Sequence for Star Shard Continue (Endless Zenith & Gale Trial, Floor 15+, max 2/run).
	notify_hud_button_interaction()
	if app_flow != AppFlow.GAMEOVER:
		return false
	var offer: Dictionary = get_continue_offer_state()
	if not bool(offer["eligible"]) or not bool(offer["can_afford"]):
		return false
	var cost: int = int(offer["cost"])
	if SaveManager == null or not SaveManager.spend_shards(cost):
		return false

	# 1. Remove any failed/falling active block cleanly
	if is_instance_valid(_active_block):
		_disable_and_free_failed_block(_active_block)
		_active_block = null

	# 2. Prune failed, heavily tilted (> 14 deg), or razor-sliver top blocks so landing deck is genuinely playable!
	var clean_stack: Array[TowerBlock] = []
	for blk: TowerBlock in _stacked_blocks:
		if is_instance_valid(blk) and not blk.is_failed and not blk.is_queued_for_deletion():
			clean_stack.append(blk)
	_stacked_blocks = clean_stack

	var pruned: int = 0
	while _stacked_blocks.size() > 1 and pruned < 2:
		var top_b: TowerBlock = _stacked_blocks[_stacked_blocks.size() - 1]
		var prev_b: TowerBlock = _stacked_blocks[_stacked_blocks.size() - 2]
		var tilt_deg: float = top_b.get_tilt_degrees()
		var off_xz: float = Vector2(top_b.global_position.x - prev_b.global_position.x, top_b.global_position.z - prev_b.global_position.z).length()
		var too_sliver: bool = off_xz > (prev_b.block_width * 0.34)
		if tilt_deg > 14.0 or too_sliver:
			_stacked_blocks.pop_back()
			_disable_and_free_failed_block(top_b)
			pruned += 1
		else:
			break

	# 3. Freeze & apply golden structural stability shield across top 3 surviving blocks (zero sway / instant re-topple!)
	var shield_cnt: int = 0
	var s_idx: int = _stacked_blocks.size() - 1
	while s_idx >= 0 and shield_cnt < 3:
		var sb: TowerBlock = _stacked_blocks[s_idx]
		if is_instance_valid(sb):
			sb.freeze_settled()
			sb.play_brace_flash()
			shield_cnt += 1
		s_idx -= 1

	# 4. Recompute authoritative summit, reset combo streak, increment continues_used, grant 0.8s calm grace!
	_recompute_summit_from_stack()
	streak = 0
	overdrive_active = false
	continues_used_this_run += 1
	_continue_grace_timer = CONTINUE_GRACE_SECONDS
	_hud_touch_guard_timer = 0.28
	_input_lock_timer = 0.28

	app_flow = AppFlow.PLAYING
	state = RunState.AIMING
	if AudioManager != null:
		AudioManager.set_wind_loop_active(true)
		AudioManager.play_brace_lock()
	if _crane != null:
		_crane.set_crane_visible(true)
		_crane.set_slowmo_factor(0.45)
	if main_camera != null:
		main_camera.transition_to_play(_summit_y, false)
	if _hud != null:
		_hud.show_playing(is_campaign_mode, active_level_cfg, get_active_mode_id())

	_arm_next_block(false)
	_emit_powerups_state()
	if Events != null:
		var best: int = _get_current_mode_best_score()
		Events.score_updated.emit(score, maxi(score, best), floor_count, streak)
		Events.overdrive_changed.emit(false, 0)
		Events.callout_requested.emit("CONTINUED! SHIELDED", Color("#FFE27A"), Vector3(_summit_center_xz.x, _summit_y + 1.15, _summit_center_xz.y))
	return true


func _physics_process(delta: float) -> void:
	if _is_showcase_mode:
		return

	if _input_lock_timer > 0.0:
		_input_lock_timer = maxf(0.0, _input_lock_timer - delta)
	if _hud_touch_guard_timer > 0.0:
		_hud_touch_guard_timer = maxf(0.0, _hud_touch_guard_timer - delta)
	if _retry_lock_timer > 0.0:
		_retry_lock_timer = maxf(0.0, _retry_lock_timer - delta)
	if _blitz_penalty_cooldown > 0.0:
		_blitz_penalty_cooldown = maxf(0.0, _blitz_penalty_cooldown - delta)

	if app_flow != AppFlow.PLAYING:
		return

	if active_mode == ArcadeMode.BLITZ:
		# Brief buzzer-beater grace (<= 0.22s) when a Perfect snap is already settling so +3.0s isn't stolen!
		var hold_perfect_grace: bool = (state == RunState.SETTLING and _last_landing_quality == &"perfect")
		if not hold_perfect_grace:
			blitz_time_left = maxf(0.0, blitz_time_left - delta)
		if Events != null:
			Events.blitz_timer_updated.emit(blitz_time_left, 0.0)
		var sec_ceil: int = int(ceilf(blitz_time_left))
		if sec_ceil > _last_blitz_tick_sec:
			_last_blitz_tick_sec = mini(11, sec_ceil + 1)
		elif sec_ceil <= 10 and sec_ceil >= 1 and sec_ceil < _last_blitz_tick_sec:
			_last_blitz_tick_sec = sec_ceil
			if AudioManager != null:
				AudioManager.play_blitz_tick()
		if blitz_time_left <= 0.0:
			if AudioManager != null:
				AudioManager.play_blitz_timeup()
			_trigger_game_over()
			return

	_update_chrono_calm(delta)
	_update_continue_grace(delta)
	_update_wind_gust(delta)
	_update_overdrive_guide(delta)
	_update_drop_shadow()

	if state == RunState.DROPPING or state == RunState.SETTLING:
		_process_active_block(delta)
	if state == RunState.AIMING or state == RunState.DROPPING or state == RunState.SETTLING:
		_check_stacked_stability()


func _update_chrono_calm(delta: float) -> void:
	if _chrono_remaining <= 0.0:
		return
	_chrono_remaining = maxf(0.0, _chrono_remaining - delta)
	if _chrono_remaining <= 0.0:
		if _crane != null:
			_crane.set_slowmo_factor(1.0)
		if AudioManager != null:
			AudioManager.play_chrono_end()
	_emit_powerups_state()


func _update_wind_gust(delta: float) -> void:
	if not _manual_wind_override:
		if active_mode == ArcadeMode.GALE:
			_wind_max = clampf(1.95 + float(floor_count) * 0.06, 1.95, 2.75)
		elif active_mode == ArcadeMode.ENDLESS and floor_count >= 14:
			_wind_max = clampf(float(floor_count - 13) * 0.18, 0.0, 2.2)

		if _wind_max > 0.05:
			var wind_step: float = delta * (0.5 if _chrono_remaining > 0.0 else 1.0)
			_wind_time += wind_step
			var phase: float = (_wind_time / maxf(1.5, _wind_period)) * TAU
			_current_wind_accel = sin(phase) * _wind_max
		else:
			_current_wind_accel = 0.0

	if _crane != null:
		_crane.set_wind_bias(_current_wind_accel)
	if _wind_streaks != null:
		_wind_streaks.set_wind_state(_current_wind_accel, _summit_y + 1.4)
	if Events != null and _wind_max > 0.05:
		Events.wind_changed.emit(_current_wind_accel, _wind_max)


func _update_overdrive_guide(delta: float) -> void:
	if _overdrive_guide == null or _crane == null:
		return
	var show_beam: bool = (overdrive_active and state == RunState.AIMING and _crane.has_payload())
	if not show_beam:
		_overdrive_guide.visible = false
		return
	var payload_pos: Vector3 = _crane.get_payload_world_position()
	var rel_vel: Vector3 = _crane.get_payload_release_velocity()
	_overdrive_guide.update_guide(true, payload_pos, _summit_y, _current_wind_accel, rel_vel.x, delta)


func _update_continue_grace(delta: float) -> void:
	if _continue_grace_timer <= 0.0:
		return
	_continue_grace_timer = maxf(0.0, _continue_grace_timer - delta)
	if _continue_grace_timer <= 0.0 and _chrono_remaining <= 0.0 and _crane != null:
		_crane.set_slowmo_factor(1.0)


func _update_drop_shadow() -> void:
	if _drop_shadow == null or _crane == null:
		return
	var show_shadow: bool = (
		is_drop_shadow_allowed()
		and app_flow == AppFlow.PLAYING
		and state == RunState.AIMING
		and _crane.has_payload()
		and (_hud == null or not _hud.is_modal_open())
	)
	if not show_shadow:
		_drop_shadow.visible = false
		return
	var payload_pos: Vector3 = _crane.get_payload_world_position()
	var next_w: float = TowerBlock.get_width_for_tier(_next_tier)
	var perf_w: float = float(get_dynamic_margins(next_w).get("perfect_window", PERFECT_TOLERANCE_BASE))
	_drop_shadow.update_shadow(
		true,
		payload_pos,
		_summit_y,
		_summit_center_xz,
		next_w,
		_support_width,
		_current_wind_accel,
		perf_w
	)


func _reset_vfx_overlays() -> void:
	_chrono_remaining = 0.0
	_continue_grace_timer = 0.0
	if _crane != null:
		_crane.set_slowmo_factor(1.0)
	if _overdrive_guide != null:
		_overdrive_guide.visible = false
	if _drop_shadow != null:
		_drop_shadow.visible = false
	if _wind_streaks != null:
		_wind_streaks.set_wind_state(0.0, 0.0)
	if _summit_aura != null:
		_summit_aura.reset_aura()
	if _best_line != null and app_flow != AppFlow.PLAYING and app_flow != AppFlow.PAUSED:
		_best_line.hide_line()


func _emit_powerups_state() -> void:
	if Events == null:
		return
	var c_cnt: int = SaveManager.chrono_calm_charges if SaveManager != null else 0
	var b_cnt: int = SaveManager.golden_brace_charges if SaveManager != null else 0
	Events.powerups_updated.emit(
		c_cnt,
		b_cnt,
		_chrono_used_this_run,
		_brace_used_this_run,
		_chrono_remaining,
		can_activate_chrono_calm(),
		can_activate_golden_brace()
	)


func _get_current_mode_best_score() -> int:
	if SaveManager == null:
		return 0
	if is_campaign_mode:
		return SaveManager.get_level_best_score(active_level_id)
	return SaveManager.get_arcade_best_score(get_active_mode_id())


func _clear_run_nodes() -> void:
	for blk: TowerBlock in _stacked_blocks:
		if is_instance_valid(blk):
			blk.queue_free()
	_stacked_blocks.clear()

	if is_instance_valid(_active_block):
		_active_block.queue_free()
	_active_block = null

	if is_instance_valid(_active_shard):
		_active_shard.queue_free()
	_active_shard = null

	for v: Node in vfx_root.get_children():
		v.queue_free()


func _clear_decorative_spire() -> void:
	for blk: TowerBlock in _decorative_blocks:
		if is_instance_valid(blk):
			blk.queue_free()
	_decorative_blocks.clear()

	if is_instance_valid(_decorative_shard):
		_decorative_shard.queue_free()
	_decorative_shard = null


func _build_decorative_spire() -> void:
	_clear_decorative_spire()
	var specs: Array[Dictionary] = [
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 0, "ox": 0.0,   "oz": 0.0,   "res": false},
		{"tier": TowerBlock.BlockTier.ARCHWAY,    "accent": 1, "ox": 0.03,  "oz": -0.02, "res": false},
		{"tier": TowerBlock.BlockTier.PRISM,      "accent": 2, "ox": -0.02, "oz": 0.02,  "res": true},
		{"tier": TowerBlock.BlockTier.CROWN,      "accent": 0, "ox": 0.0,   "oz": 0.0,   "res": true},
	]
	var cur_y: float = 0.0
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var blk: TowerBlock = TowerBlock.new()
		blk.name = "TitleSpireFloor_%02d" % (i + 1)
		blk.setup(spec["tier"] as TowerBlock.BlockTier, i + 1, int(spec["accent"]), bool(spec["res"]))
		tower_root.add_child(blk)
		var center_y: float = cur_y + TowerBlock.HALF_HEIGHT
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(float(spec["ox"]), center_y, float(spec["oz"])))
		blk.reset_physics_interpolation()
		blk.freeze_settled()
		_decorative_blocks.append(blk)
		cur_y += TowerBlock.BLOCK_HEIGHT

	var shard: SunShardPickup = SunShardPickup.new()
	shard.name = "TitleSunShard"
	tower_root.add_child(shard)
	shard.monitoring = false
	shard.set_anchor_position(Vector3(0.0, cur_y + 0.95, 0.0))
	_decorative_shard = shard


func _vibrate_if_enabled(duration_ms: int) -> void:
	if OS.get_name() == "Android" and (SaveManager == null or SaveManager.haptics_enabled):
		Input.vibrate_handheld(duration_ms)


func _release_active_block() -> void:
	if _crane == null or not _crane.has_payload():
		return
	state = RunState.DROPPING
	_input_lock_timer = INPUT_DEBOUNCE_SECONDS
	_settle_calm_timer = 0.0
	_settle_elapsed = 0.0
	_evaluated_landing_quality = false
	_last_landing_quality = &"normal"
	_last_wind_master_triggered = false
	_active_drop_wind_accel = _current_wind_accel

	var spawn_xf: Transform3D = _crane.get_payload_world_transform()
	var release_vel: Vector3 = _crane.get_payload_release_velocity()
	_crane.hide_payload()
	if _overdrive_guide != null:
		_overdrive_guide.visible = false

	var block: TowerBlock = TowerBlock.new()
	block.name = "Floor_%03d" % (floor_count + 1)
	block.setup(_next_tier, floor_count + 1, _next_accent, streak >= 3)
	tower_root.add_child(block)

	block.global_transform = spawn_xf
	block.reset_physics_interpolation()
	block.linear_velocity = release_vel
	block.set_midair_wind(_active_drop_wind_accel)
	block.enable_fall_trail()
	block.first_contact.connect(_on_active_block_first_contact)
	_active_block = block
	_emit_powerups_state()

	if Events != null:
		Events.block_released.emit(floor_count + 1)


func _on_active_block_first_contact(block: TowerBlock, _collider: Node) -> void:
	if block != _active_block or state != RunState.DROPPING:
		return
	block.cutoff_wind_immediately()
	state = RunState.SETTLING
	_evaluate_impact_quality(block)


func _evaluate_impact_quality(block: TowerBlock) -> void:
	if _evaluated_landing_quality:
		return
	_evaluated_landing_quality = true
	block.cutoff_wind_immediately()

	var drop_xz: Vector2 = Vector2(block.global_position.x, block.global_position.z)
	var xz_err: float = drop_xz.distance_to(_summit_center_xz)
	var margins: Dictionary = get_dynamic_margins(block.block_width)
	var perfect_window: float = float(margins["perfect_window"])
	var assist_limit: float = float(margins["assist_limit"])
	var max_save_offset: float = float(margins["max_save"])
	var close_call_thresh: float = float(margins["close_call"])
	var clutch_thresh: float = float(margins["clutch_thresh"])
	var resonance_on: bool = streak >= 3
	var expected_center_y: float = _summit_y + TowerBlock.HALF_HEIGHT
	var is_anchor: bool = (block.tier == TowerBlock.BlockTier.ANCHOR)
	_last_clutch_triggered = false

	if is_anchor and xz_err <= max_save_offset:
		_apply_anchor_wobble_damping()
		_spawn_anchor_shockwave(Vector3(block.global_position.x, _summit_y + 0.05, block.global_position.z))
		if AudioManager != null:
			AudioManager.play_anchor_slam()
		if main_camera != null:
			main_camera.trigger_impact_dip(0.16)
		_trigger_micro_hitstop()

	if xz_err <= perfect_window and block.get_tilt_degrees() < 16.0:
		_last_landing_quality = &"perfect"
		_last_wind_master_triggered = (absf(_active_drop_wind_accel) >= WIND_MASTER_THRESHOLD)
		block.request_perfect_snap(Vector3(_summit_center_xz.x, expected_center_y, _summit_center_xz.y))
		block.play_impact_squash(true, is_anchor)
		var ring_pos: Vector3 = Vector3(_summit_center_xz.x, _summit_y + 0.04, _summit_center_xz.y)
		_spawn_perfect_ring(ring_pos)
		if SaveManager == null or not SaveManager.reduced_motion:
			_spawn_impact_sparks(ring_pos, block.tier == TowerBlock.BlockTier.CROWN or block.tier == TowerBlock.BlockTier.PRISM)
		if is_anchor:
			_spawn_dust_puff(ring_pos)
		if main_camera != null:
			main_camera.add_trauma(0.38 if is_anchor else 0.30)
			main_camera.trigger_impact_dip(0.16 if is_anchor else 0.11)
		_trigger_micro_hitstop()
		_vibrate_if_enabled(28 if is_anchor else 24)
	elif resonance_on and xz_err <= assist_limit and block.get_tilt_degrees() < 22.0:
		_last_landing_quality = &"good"
		block.request_resonance_assist(_summit_center_xz, RESONANCE_MAX_PULL)
		block.play_impact_squash(false, is_anchor)
		_spawn_dust_puff(Vector3(block.global_position.x, _summit_y + 0.04, block.global_position.z))
		if main_camera != null:
			main_camera.add_trauma(0.24 if is_anchor else 0.16)
		_vibrate_if_enabled(18 if is_anchor else 12)
	elif xz_err <= max_save_offset:
		if xz_err >= clutch_thresh:
			_last_landing_quality = &"clutch"
			_last_clutch_triggered = true
		elif xz_err >= close_call_thresh:
			_last_landing_quality = &"close_call"
		else:
			_last_landing_quality = &"good"
		block.play_impact_squash(false, is_anchor)
		_spawn_dust_puff(Vector3(block.global_position.x, _summit_y + 0.04, block.global_position.z))
		if main_camera != null:
			main_camera.add_trauma(0.24 if is_anchor else 0.14)
		_vibrate_if_enabled(18 if is_anchor else 12)
	else:
		_last_landing_quality = &"off_edge"


func _apply_anchor_wobble_damping() -> void:
	var count: int = 0
	var idx: int = _stacked_blocks.size() - 1
	while idx >= 0 and count < 4:
		var blk: TowerBlock = _stacked_blocks[idx]
		if is_instance_valid(blk) and not blk.freeze:
			blk.request_anchor_dampen()
			count += 1
		idx -= 1


func _disable_and_free_failed_block(blk: TowerBlock) -> void:
	if not is_instance_valid(blk) or blk.is_queued_for_deletion():
		return
	blk.is_failed = true
	blk.cutoff_wind_immediately()
	blk.collision_layer = 0
	blk.collision_mask = 0
	blk.contact_monitor = false
	if blk.first_contact.is_connected(_on_active_block_first_contact):
		blk.first_contact.disconnect(_on_active_block_first_contact)
	blk.queue_free()


func _handle_miss_or_tumble(failed_block: TowerBlock, is_active: bool) -> void:
	## In Solar Blitz (60s), a miss deducts -5.0s and immediately reloads the crane instead of ending the run!
	if failed_block != null:
		if not is_instance_valid(failed_block) or failed_block.is_queued_for_deletion() or failed_block.is_failed:
			return

	if active_mode == ArcadeMode.BLITZ:
		var apply_penalty: bool = (_blitz_penalty_cooldown <= 0.0)
		if failed_block != null:
			_disable_and_free_failed_block(failed_block)
		if is_active:
			_active_block = null
		else:
			if failed_block != null:
				_stacked_blocks.erase(failed_block)
			# If a stacked block toppled while an active block was falling, clean up _active_block to avoid phantom colliders!
			if is_instance_valid(_active_block):
				_disable_and_free_failed_block(_active_block)
				_active_block = null
			_recompute_summit_from_stack()

		if apply_penalty:
			_blitz_penalty_cooldown = 0.65
			_blitz_missed_reloads += 1
			streak = 0
			if overdrive_active:
				overdrive_active = false
				if Events != null:
					Events.overdrive_changed.emit(false, 0)

			blitz_time_left = maxf(0.0, blitz_time_left - BLITZ_MISS_PENALTY_SEC)
			if main_camera != null:
				main_camera.add_trauma(0.32)
			_vibrate_if_enabled(30)

			if Events != null:
				Events.blitz_timer_updated.emit(blitz_time_left, -BLITZ_MISS_PENALTY_SEC)
				Events.score_updated.emit(score, maxi(score, _get_current_mode_best_score()), floor_count, streak)
				Events.callout_requested.emit("-5.0s!", Color("#FF7466"), Vector3(_summit_center_xz.x, _summit_y + 0.75, _summit_center_xz.y))

			if blitz_time_left <= 0.0:
				if AudioManager != null:
					AudioManager.play_blitz_timeup()
				_trigger_game_over()
				return
			elif AudioManager != null:
				AudioManager.play_blitz_penalty()

		# Reload crane cleanly (only re-arm payload if crane doesn't already hold one!)
		state = RunState.AIMING
		_input_lock_timer = INPUT_DEBOUNCE_SECONDS
		if _crane != null and not _crane.has_payload():
			_arm_next_block(false)
		elif _crane != null:
			_crane.configure_for_floor(floor_count + 1, _summit_y, false, {}, _next_tier)
		_emit_powerups_state()
		return

	if failed_block != null:
		failed_block.is_failed = true
		failed_block.trigger_miss_tumble(Vector3(_summit_center_xz.x, _summit_y, _summit_center_xz.y))
	_trigger_game_over()


func _recompute_summit_from_stack() -> void:
	var valid_blocks: Array[TowerBlock] = []
	for b: TowerBlock in _stacked_blocks:
		if is_instance_valid(b) and not b.is_failed and not b.is_queued_for_deletion():
			valid_blocks.append(b)
	_stacked_blocks = valid_blocks
	floor_count = _stacked_blocks.size()
	if _stacked_blocks.is_empty():
		_summit_y = 0.0
		_summit_center_xz = Vector2.ZERO
		_support_width = TowerBlock.CROWN_WIDTH
	else:
		var top_b: TowerBlock = _stacked_blocks[_stacked_blocks.size() - 1]
		_summit_y = top_b.global_position.y + TowerBlock.HALF_HEIGHT
		_summit_center_xz = Vector2(top_b.global_position.x, top_b.global_position.z)
		_support_width = top_b.block_width
	_update_fail_zone()
	update_tower_culling(false)
	if main_camera != null:
		main_camera.set_target_summit(_summit_y, false)
	if _sky_backdrop != null:
		_sky_backdrop.set_anchor_height(_summit_y)


func _process_active_block(delta: float) -> void:
	if not is_instance_valid(_active_block):
		_handle_miss_or_tumble(null, true)
		return

	var pos: Vector3 = _active_block.global_position
	var tilt: float = _active_block.get_tilt_degrees()
	var fail_y: float = _summit_y - 0.55 if floor_count == 0 else _summit_y - 1.50

	if pos.y < fail_y or tilt > FAIL_TILT_DEG:
		_handle_miss_or_tumble(_active_block, true)
		return

	if state == RunState.DROPPING and pos.y <= _summit_y + TowerBlock.HALF_HEIGHT + 0.08 and absf(_active_block.linear_velocity.y) < 0.35:
		_active_block.cutoff_wind_immediately()
		state = RunState.SETTLING
		_evaluate_impact_quality(_active_block)

	if state == RunState.SETTLING:
		_settle_elapsed += delta
		if _active_block.is_resting_calm(SETTLE_LIN_VEL, SETTLE_ANG_VEL):
			_settle_calm_timer += delta
		else:
			_settle_calm_timer = 0.0

		if _settle_calm_timer >= SETTLE_HOLD_SECONDS or (_settle_elapsed >= SETTLE_TIMEOUT_SECONDS and tilt < 24.0):
			_commit_settled_block()


func _commit_settled_block() -> void:
	var landed: TowerBlock = _active_block
	_active_block = null
	landed.expected_settled_y = landed.global_position.y
	_stacked_blocks.append(landed)
	floor_count = _stacked_blocks.size()

	var is_perfect: bool = (_last_landing_quality == &"perfect")
	var is_crown: bool = (landed.tier == TowerBlock.BlockTier.CROWN)
	var is_anchor: bool = (landed.tier == TowerBlock.BlockTier.ANCHOR)
	var is_prism: bool = (landed.tier == TowerBlock.BlockTier.PRISM)
	var is_obelisk: bool = (landed.tier == TowerBlock.BlockTier.OBELISK)

	if is_perfect:
		streak += 1
		max_streak = maxi(max_streak, streak)
	elif is_prism:
		streak = maxi(1, streak + 1)
		max_streak = maxi(max_streak, streak)
	else:
		streak = 0

	# 3x Perfect Stabilizer: dampens active tower sway & recovers landing tolerance gently toward standard pad!
	var stabilized_now: bool = (is_perfect and streak > 0 and streak % 3 == 0)
	if stabilized_now:
		_stabilizer_triggers_this_run += 1
		_stabilizer_tolerance_bonus = minf(_stabilizer_tolerance_bonus + 0.035, 0.08)
		_apply_anchor_wobble_damping()
		if AudioManager != null:
			AudioManager.play_stabilizer_chime()
	elif not is_perfect:
		_stabilizer_tolerance_bonus = maxf(0.0, _stabilizer_tolerance_bonus - 0.02)

	# CLUTCH! Extreme overhang survival visual + audio creak
	if _last_landing_quality == &"clutch":
		landed.play_clutch_amber_flash()
		if AudioManager != null:
			AudioManager.play_clutch_strain()

	# Solar Blitz (60s): Every Perfect Fit adds +3.0s!
	if active_mode == ArcadeMode.BLITZ and is_perfect:
		blitz_time_left += BLITZ_PERFECT_BONUS_SEC
		if Events != null:
			Events.blitz_timer_updated.emit(blitz_time_left, BLITZ_PERFECT_BONUS_SEC)

	var resonance_now: bool = (streak >= 3)
	var prev_overdrive: bool = overdrive_active
	overdrive_active = (streak >= 5)
	if overdrive_active != prev_overdrive and Events != null:
		Events.overdrive_changed.emit(overdrive_active, streak)

	if resonance_now:
		landed.set_resonance_glow(true)

	var mult: int = 1
	if overdrive_active:
		mult = 3
	elif streak >= 1:
		mult = 2

	var base_pts: int = 250 if is_crown else (150 if is_perfect else 100)
	var awarded: int = base_pts * mult
	if is_obelisk:
		awarded *= 2
	if _last_wind_master_triggered:
		awarded *= 2
	score += awarded

	var shard_mult: int = 2 if overdrive_active else 1
	var shards_this_floor: int = 0
	if is_prism:
		shards_this_floor += 5 * shard_mult
		_spawn_prism_burst(Vector3(landed.global_position.x, _summit_y + 0.35, landed.global_position.z))
		if AudioManager != null:
			AudioManager.play_prism_chime()
		if Events != null:
			Events.shard_flyin_requested.emit(landed.global_position, mini(5 * shard_mult, 6))
	if is_perfect and resonance_now:
		shards_this_floor += 1 * shard_mult
		if Events != null:
			Events.shard_flyin_requested.emit(Vector3(_summit_center_xz.x, _summit_y + 0.25, _summit_center_xz.y), 2)
	if shards_this_floor > 0:
		run_shards += shards_this_floor
		if SaveManager != null:
			SaveManager.add_shards(shards_this_floor)

	_summit_y = landed.global_position.y + TowerBlock.HALF_HEIGHT
	_summit_center_xz = Vector2(landed.global_position.x, landed.global_position.z)
	_support_width = landed.block_width

	if _summit_aura != null:
		var aura_lvl: int = 2 if overdrive_active else (1 if resonance_now else 0)
		_summit_aura.set_aura_state(aura_lvl, Vector3(_summit_center_xz.x, _summit_y, _summit_center_xz.y))

	_try_freeze_older_blocks()
	update_tower_culling(false)
	_update_fail_zone()
	_maybe_spawn_sun_shard()

	# Floor 6 Cloud-Pierce soft mist puff milestone
	if floor_count == 6 and not _floor6_mist_triggered:
		_floor6_mist_triggered = true
		var mist_count: int = 1 if (SaveManager != null and SaveManager.reduced_motion) else 4
		for mi: int in range(mist_count):
			var ang: float = (float(mi) / float(mist_count)) * TAU
			var mpos: Vector3 = Vector3(_summit_center_xz.x + cos(ang) * 1.45, _summit_y - 0.15, _summit_center_xz.y + sin(ang) * 1.45)
			_spawn_dust_puff(mpos)

	# 3D Personal Best Altitude Line check (flashes gold + chimes once when surpassed!)
	var passed_best_line: bool = false
	if _best_line != null and _best_line.visible and not _best_line.passed and floor_count > _best_line.target_floor:
		passed_best_line = true
		_best_line.trigger_passed(SaveManager != null and SaveManager.reduced_motion)
		if AudioManager != null:
			AudioManager.play_best_line_pass()
		if SaveManager == null or not SaveManager.reduced_motion:
			_spawn_impact_sparks(Vector3(_summit_center_xz.x, _summit_y + 0.15, _summit_center_xz.y), true)

	if _sky_mood != null:
		if is_campaign_mode and not active_level_cfg.is_empty():
			var tf: int = maxi(1, int(active_level_cfg.get("target_floors", 10)))
			var prog: float = clampf(float(floor_count) / float(tf), 0.0, 1.0)
			_sky_mood.set_target_mood(lerpf(float(active_level_cfg["mood_start"]), float(active_level_cfg["mood_end"]), prog))
		else:
			_sky_mood.set_target_floor(floor_count)
	if _sky_backdrop != null:
		_sky_backdrop.set_anchor_height(_summit_y)
	if main_camera != null:
		main_camera.set_target_summit(_summit_y, false)

	if Events != null:
		Events.block_settled.emit(floor_count, _last_landing_quality, awarded, streak)
		var best: int = _get_current_mode_best_score()
		Events.score_updated.emit(score, maxi(score, best), floor_count, streak)
		var callout_pos: Vector3 = Vector3(_summit_center_xz.x, _summit_y + 0.55, _summit_center_xz.y)
		if active_mode == ArcadeMode.BLITZ and is_perfect:
			Events.callout_requested.emit("PERFECT! +3.0s", Color("#80FFB4"), callout_pos)
		elif _last_wind_master_triggered:
			Events.callout_requested.emit("WIND MASTER! +%d" % awarded, Color("#7EE8FF"), callout_pos)
		elif is_prism:
			Events.callout_requested.emit("STAR PRISM! +%d ✦" % (5 * shard_mult), Color("#FFE680"), callout_pos)
		elif is_anchor:
			Events.callout_requested.emit("ANCHOR! +%d" % awarded, Color("#F5C14E"), callout_pos)
		elif is_obelisk:
			Events.callout_requested.emit("OBELISK 2x! +%d" % awarded, Color("#C6A4FF"), callout_pos)
		elif is_crown:
			Events.callout_requested.emit("CROWN! +%d" % awarded, Color("#FFE27A"), callout_pos)
		elif passed_best_line:
			Events.callout_requested.emit("★ NEW HEIGHT RECORD!", Color("#FFE678"), callout_pos)
		elif overdrive_active and is_perfect:
			Events.callout_requested.emit("GALAXY OVERDRIVE x%d!" % streak, Color("#FFE678"), callout_pos)
		elif is_perfect and streak >= 3:
			Events.callout_requested.emit("STAR RESONANCE x%d" % streak, Color("#FFE27A"), callout_pos)
		elif is_perfect:
			Events.callout_requested.emit("PERFECT! +%d" % awarded, Color("#F5C14E"), callout_pos)
		elif _last_landing_quality == &"clutch":
			Events.callout_requested.emit("CLUTCH!", Color("#FFAA44"), callout_pos)
		elif _last_landing_quality == &"close_call":
			Events.callout_requested.emit("CLOSE CALL!", Color("#FF9B71"), callout_pos)

	if is_campaign_mode and not active_level_cfg.is_empty():
		var target_floors: int = int(active_level_cfg.get("target_floors", 10))
		if floor_count >= target_floors:
			_trigger_campaign_victory()
			return

	state = RunState.AIMING
	_input_lock_timer = INPUT_DEBOUNCE_SECONDS
	_arm_next_block(false)
	_emit_powerups_state()


func _trigger_campaign_victory() -> void:
	if app_flow == AppFlow.VICTORY:
		return
	app_flow = AppFlow.VICTORY
	state = RunState.GAME_OVER
	overdrive_active = false
	_reset_vfx_overlays()
	if _crane != null:
		_crane.set_crane_visible(false)

	update_tower_culling(true)
	if main_camera != null:
		main_camera.set_full_tower_showcase(_summit_y, _summit_center_xz, false)

	var stars: int = LevelCatalog.evaluate_stars(active_level_id, score, floor_count)
	var reward_shards: int = 0
	var is_new_best: bool = false
	if SaveManager != null:
		var rec: Dictionary = SaveManager.record_campaign_victory(active_level_id, score, floor_count, max_streak, stars)
		reward_shards = int(rec.get("reward_shards", 0))
		is_new_best = bool(rec.get("is_new_best", false))

	_spawn_impact_sparks(Vector3(_summit_center_xz.x, _summit_y + 0.15, _summit_center_xz.y), true)
	_spawn_victory_confetti(Vector3(_summit_center_xz.x, _summit_y + 0.35, _summit_center_xz.y), false)
	_vibrate_if_enabled(36)

	if Events != null:
		Events.overdrive_changed.emit(false, 0)
		Events.campaign_victory.emit(active_level_id, score, floor_count, max_streak, stars, reward_shards, is_new_best)


func _try_freeze_older_blocks() -> void:
	var freeze_cutoff: int = _stacked_blocks.size() - (DYNAMIC_TOP_WINDOW + 1)
	if freeze_cutoff < 0:
		return
	for i: int in range(maxi(0, freeze_cutoff + 1), _stacked_blocks.size()):
		var top_blk: TowerBlock = _stacked_blocks[i]
		if is_instance_valid(top_blk) and not top_blk.is_resting_calm(0.06, 0.09):
			return
	for i: int in range(freeze_cutoff + 1):
		var old_blk: TowerBlock = _stacked_blocks[i]
		if is_instance_valid(old_blk) and not old_blk.is_settled_frozen:
			old_blk.freeze_settled()


func update_tower_culling(show_all_for_showcase: bool = false) -> Dictionary:
	## Prunes shadow casting on settled floors > 5 below summit and hides settled blocks far below
	## the active camera frustum (> 12 floors below summit) so 40-floor towers match Floor 12 draw cost.
	## Automatically restores 100% visibility when entering Full-Tower Victory / Game Over Zoom-Out!
	var total: int = _stacked_blocks.size()
	var vis_count: int = 0
	var shadow_count: int = 0
	for i: int in range(total):
		var blk: TowerBlock = _stacked_blocks[i]
		if not is_instance_valid(blk) or blk.is_queued_for_deletion():
			continue
		var floors_below: int = (total - 1) - i
		var keep_shadow: bool = (floors_below <= SHADOW_ACTIVE_FLOORS)
		blk.set_shadow_casting_enabled(keep_shadow)
		var should_be_visible: bool = true if (show_all_for_showcase or not blk.is_settled_frozen or floors_below <= VISIBLE_BELOW_SUMMIT_FLOORS) else false
		if blk.visible != should_be_visible:
			blk.visible = should_be_visible
		if blk.visible:
			vis_count += 1
		if keep_shadow:
			shadow_count += 1
	return {"total": total, "visible": vis_count, "shadow_casters": shadow_count}


func _arm_next_block(immediate_height: bool) -> void:
	var upcoming_floor: int = floor_count + 1
	_next_tier = _pick_tier_for_floor(upcoming_floor)
	_next_accent = (upcoming_floor - 1) % 5
	if _crane != null:
		var cfg_for_crane: Dictionary = active_level_cfg
		if active_mode == ArcadeMode.BLITZ and cfg_for_crane.is_empty():
			# Crisp lively swing speed for fast 60s Solar Blitz sprint!
			cfg_for_crane = {
				"target_floors": 16,
				"base_swing_speed": 2.05,
				"max_swing_speed": 2.75,
				"max_angle_x": 0.28,
				"max_angle_z": 0.0,
				"variable_tempo": false,
			}
		_crane.configure_for_floor(upcoming_floor, _summit_y, immediate_height, cfg_for_crane, _next_tier)
		_crane.load_payload(_next_tier, _next_accent, streak >= 3)


func _pick_tier_for_floor(f_idx: int) -> TowerBlock.BlockTier:
	if is_campaign_mode and not active_level_cfg.is_empty():
		var specials: Dictionary = active_level_cfg.get("special_floors", {}) as Dictionary
		if specials.has(f_idx):
			return int(specials[f_idx]) as TowerBlock.BlockTier
	elif active_mode == ArcadeMode.OBELISK:
		# Obelisk Precision: Narrow 1.85m Obelisks from Floor 1 (+ Prism every 6th, Crown every 10th!)
		if f_idx > 0 and f_idx % 10 == 0:
			return TowerBlock.BlockTier.CROWN
		if f_idx > 0 and f_idx % 6 == 0:
			return TowerBlock.BlockTier.PRISM
		return TowerBlock.BlockTier.OBELISK
	elif active_mode == ArcadeMode.GALE:
		if f_idx > 0 and f_idx % 10 == 0:
			return TowerBlock.BlockTier.CROWN
		if f_idx > 0 and f_idx % 5 == 0:
			return TowerBlock.BlockTier.ANCHOR
		if f_idx > 0 and f_idx % 7 == 0:
			return TowerBlock.BlockTier.PRISM
	elif active_mode == ArcadeMode.BLITZ:
		if f_idx > 0 and f_idx % 8 == 0:
			return TowerBlock.BlockTier.CROWN
		if f_idx > 0 and f_idx % 5 == 0:
			return TowerBlock.BlockTier.PRISM
	else:
		if f_idx > 0 and f_idx % 10 == 0:
			return TowerBlock.BlockTier.CROWN
		if f_idx >= 7 and f_idx % 7 == 0:
			return TowerBlock.BlockTier.PRISM
		if f_idx >= 8 and f_idx % 8 == 0:
			return TowerBlock.BlockTier.ANCHOR
		if f_idx >= 13 and f_idx % 6 == 1:
			return TowerBlock.BlockTier.OBELISK

	var cycle: int = (f_idx - 1) % 3
	match cycle:
		0:
			return TowerBlock.BlockTier.TERRACOTTA
		1:
			return TowerBlock.BlockTier.ARCHWAY
		_:
			return TowerBlock.BlockTier.LANTERN


func _maybe_spawn_sun_shard() -> void:
	if is_instance_valid(_active_shard):
		return
	if floor_count > 0 and floor_count % 3 == 0:
		var shard: SunShardPickup = SunShardPickup.new()
		shard.name = "SunShard_%d" % floor_count
		var side_x: float = 0.72 if (floor_count % 6 == 0) else -0.72
		tower_root.add_child(shard)
		shard.set_anchor_position(Vector3(_summit_center_xz.x + side_x, _summit_y + 1.05, _summit_center_xz.y))
		shard.collected.connect(_on_sun_shard_collected)
		_active_shard = shard


func _on_sun_shard_collected(shard: SunShardPickup) -> void:
	if app_flow != AppFlow.PLAYING or state == RunState.GAME_OVER:
		return
	var base_bonus: int = 2 if streak >= 3 else 1
	var bonus: int = base_bonus * (2 if overdrive_active else 1)
	run_shards += bonus
	score += 75 * bonus
	var total: int = SaveManager.add_shards(bonus) if SaveManager != null else run_shards
	if shard == _active_shard:
		_active_shard = null
	if Events != null:
		Events.sun_shard_collected.emit(bonus, total)
		Events.shard_flyin_requested.emit(shard.global_position, mini(bonus + 1, 4))
		var best: int = _get_current_mode_best_score()
		Events.score_updated.emit(score, maxi(score, best), floor_count, streak)
		Events.callout_requested.emit("+%d ✦" % bonus, Color("#FFE680"), shard.global_position + Vector3(0.0, 0.5, 0.0))


func _trigger_game_over() -> void:
	if app_flow == AppFlow.GAMEOVER or app_flow == AppFlow.VICTORY or state == RunState.GAME_OVER:
		return
	app_flow = AppFlow.GAMEOVER
	state = RunState.GAME_OVER
	overdrive_active = false
	_reset_vfx_overlays()
	if _crane != null:
		_crane.set_crane_visible(false)
	if is_instance_valid(_active_shard):
		_active_shard.monitoring = false
	_retry_lock_timer = RETRY_GRACE_SECONDS
	update_tower_culling(true)
	if main_camera != null:
		main_camera.add_trauma(0.45)
		main_camera.set_full_tower_showcase(_summit_y, _summit_center_xz, false)
	_vibrate_if_enabled(38)

	var is_new_best: bool = false
	if SaveManager != null:
		if not is_campaign_mode:
			var floor_bonus: int = SaveManager.compute_endless_floor_bonus(floor_count)
			var delta_bonus: int = maxi(0, floor_bonus - _floor_bonus_paid_shards)
			if delta_bonus > 0:
				_floor_bonus_paid_shards += delta_bonus
				SaveManager.add_shards(delta_bonus)
			is_new_best = SaveManager.record_arcade_run(get_active_mode_id(), score, floor_count, max_streak, 0)
		else:
			is_new_best = SaveManager.record_run(score, floor_count, max_streak, 0)
	if _hud != null:
		_hud.set_gameover_continue_offer(get_continue_offer_state())
	if Events != null:
		Events.overdrive_changed.emit(false, 0)
		Events.run_ended.emit(score, floor_count, max_streak, is_new_best)


func _on_fail_zone_body_entered(body: Node3D) -> void:
	if app_flow != AppFlow.PLAYING or state == RunState.GAME_OVER or state == RunState.PAUSED or _is_showcase_mode:
		return
	if body is TowerBlock:
		var tb: TowerBlock = body as TowerBlock
		if not tb.freeze and not tb.is_failed and is_instance_valid(tb) and not tb.is_queued_for_deletion():
			_handle_miss_or_tumble(tb, tb == _active_block)


func _check_stacked_stability() -> void:
	for blk: TowerBlock in _stacked_blocks:
		if not is_instance_valid(blk) or blk.freeze or blk.is_failed or blk.is_queued_for_deletion():
			continue
		var expected_y: float = blk.expected_settled_y if blk.expected_settled_y > 0.01 else (float(blk.floor_index - 1) * TowerBlock.BLOCK_HEIGHT + TowerBlock.HALF_HEIGHT)
		if blk.get_tilt_degrees() > 52.0 or blk.global_position.y < expected_y - 0.75:
			_handle_miss_or_tumble(blk, false)
			return


func _update_fail_zone() -> void:
	if _fail_zone == null:
		return
	var window_clearance: float = float(DYNAMIC_TOP_WINDOW) * TowerBlock.BLOCK_HEIGHT + 1.55
	var zone_y: float = minf(_summit_y - window_clearance, -1.65)
	_fail_zone.position = Vector3(_summit_center_xz.x, zone_y, _summit_center_xz.y)
	_fail_zone.reset_physics_interpolation()


func _spawn_perfect_ring(world_pos: Vector3) -> void:
	var ring: PerfectRingVfx = PerfectRingVfx.new()
	vfx_root.add_child(ring)
	ring.spawn_at(world_pos)


func _spawn_impact_sparks(world_pos: Vector3, is_crown: bool = false) -> void:
	var burst: ImpactBurstVfx = ImpactBurstVfx.new()
	vfx_root.add_child(burst)
	burst.spawn_perfect_sparks(world_pos, is_crown)


func _spawn_dust_puff(world_pos: Vector3) -> void:
	var puff: ImpactBurstVfx = ImpactBurstVfx.new()
	vfx_root.add_child(puff)
	puff.spawn_dust_puff(world_pos)


func _spawn_anchor_shockwave(world_pos: Vector3) -> void:
	var wave: ImpactBurstVfx = ImpactBurstVfx.new()
	vfx_root.add_child(wave)
	wave.spawn_anchor_shockwave(world_pos)


func _spawn_prism_burst(world_pos: Vector3) -> void:
	var burst: ImpactBurstVfx = ImpactBurstVfx.new()
	vfx_root.add_child(burst)
	burst.spawn_prism_burst(world_pos)


func _spawn_victory_confetti(world_pos: Vector3, persistent_for_showcase: bool = false) -> void:
	var confetti: ConfettiFountainVfx = ConfettiFountainVfx.new()
	vfx_root.add_child(confetti)
	confetti.spawn_at(world_pos, persistent_for_showcase)


func _trigger_micro_hitstop() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if SaveManager != null and SaveManager.reduced_motion:
		return
	Engine.time_scale = 0.08
	var timer: SceneTreeTimer = get_tree().create_timer(0.033, true, false, true)
	timer.timeout.connect(_restore_time_scale, CONNECT_ONE_SHOT)


func _restore_time_scale() -> void:
	Engine.time_scale = 1.0


func _on_workshop_opened() -> void:
	if main_camera == null:
		return
	if app_flow == AppFlow.TITLE:
		main_camera.set_workshop_framing(Vector3(0.0, 0.15, 0.0), 15.8)
	elif app_flow == AppFlow.PAUSED:
		main_camera.set_workshop_framing(Vector3(0.0, maxf(0.15, _summit_y - 1.5), 0.0), 15.6)


func _on_workshop_closed() -> void:
	if main_camera != null:
		if app_flow == AppFlow.TITLE:
			main_camera.set_orbit_mode(true, Vector3(0.0, 2.05, 0.0), 15.8, 8.5, 14.2, false)
		elif app_flow == AppFlow.PAUSED:
			main_camera.transition_to_play(_summit_y, false)
	if app_flow == AppFlow.PAUSED or app_flow == AppFlow.PLAYING:
		_emit_powerups_state()


func _configure_lighting_defaults() -> void:
	if sun_light != null:
		sun_light.light_color = Color("#FFE2B3")
		sun_light.light_energy = 1.56
		sun_light.shadow_enabled = true
		sun_light.directional_shadow_max_distance = 38.0
		sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun_light.shadow_bias = 0.03
		sun_light.shadow_normal_bias = 1.1


func _build_world_systems() -> void:
	if main_camera != null:
		main_camera.process_mode = Node.PROCESS_MODE_ALWAYS

	_pedestal = PedestalIsland.new()
	_pedestal.name = "PedestalIsland"
	add_child(_pedestal)

	_crane = CraneRig.new()
	_crane.name = "CraneRig"
	add_child(_crane)

	_sky_backdrop = SkyBackdrop.new()
	_sky_backdrop.name = "SkyBackdrop"
	add_child(_sky_backdrop)

	_sky_mood = SkyMood.new()
	_sky_mood.name = "SkyMood"
	_sky_mood.world_environment = world_environment
	_sky_mood.sun_light = sun_light
	_sky_mood.sky_backdrop = _sky_backdrop
	add_child(_sky_mood)

	_summit_aura = SummitAuraVfx.new()
	_summit_aura.name = "SummitAuraVfx"
	add_child(_summit_aura)

	_overdrive_guide = OverdriveGuideVfx.new()
	_overdrive_guide.name = "OverdriveGuideVfx"
	add_child(_overdrive_guide)

	_wind_streaks = WindStreaksVfx.new()
	_wind_streaks.name = "WindStreaksVfx"
	add_child(_wind_streaks)

	_best_line = BestLineVfx.new()
	_best_line.name = "BestLineVfx"
	add_child(_best_line)

	_drop_shadow = DropShadowVfx.new()
	_drop_shadow.name = "DropShadowVfx"
	add_child(_drop_shadow)

	_fail_zone = Area3D.new()
	_fail_zone.name = "FailZone"
	_fail_zone.collision_layer = 8
	_fail_zone.collision_mask = 2
	_fail_zone.monitoring = true
	_fail_zone.monitorable = false
	var fcol: CollisionShape3D = CollisionShape3D.new()
	var fshape: BoxShape3D = BoxShape3D.new()
	fshape.size = Vector3(18.0, 1.4, 18.0)
	fcol.shape = fshape
	fcol.scale = Vector3.ONE
	_fail_zone.add_child(fcol)
	_fail_zone.body_entered.connect(_on_fail_zone_body_entered)
	add_child(_fail_zone)

	_hud = SolarisHud.new()
	_hud.name = "SolarisHud"
	_hud.splash_finished.connect(enter_title)
	_hud.play_requested.connect(play_last_or_default)
	_hud.modes_requested.connect(enter_modes)
	_hud.campaign_requested.connect(enter_map)
	_hud.arcade_mode_selected.connect(start_arcade_mode.bind(true))
	_hud.level_selected.connect(start_campaign_level.bind(true))
	_hud.map_back_requested.connect(return_to_title)
	_hud.modes_back_requested.connect(return_to_title)
	_hud.next_level_requested.connect(start_next_campaign_level)
	_hud.workshop_opened.connect(_on_workshop_opened)
	_hud.workshop_closed.connect(_on_workshop_closed)
	_hud.retry_requested.connect(restart_current_mode)
	_hud.pause_requested.connect(set_paused)
	_hud.chrono_calm_requested.connect(activate_chrono_calm)
	_hud.golden_brace_requested.connect(activate_golden_brace)
	_hud.hud_touch_consumed.connect(notify_hud_button_interaction)
	_hud.display_mode_toggle_requested.connect(toggle_desktop_display_mode)
	_hud.quit_requested.connect(_on_quit_requested)
	_hud.continue_requested.connect(activate_continue)
	_hud.graphics_settings_changed.connect(apply_graphics_and_fps_settings)
	add_child(_hud)


# --- Phase 7.5 Deterministic GPU Showcase Helpers (5 Shots) ---

func setup_phase75_title_showcase() -> void:
	if SaveManager != null:
		SaveManager.best_score = 4250
		SaveManager.sun_shards = 64
	if PaletteCatalog != null:
		PaletteCatalog.set_active_palette(&"terracotta")
	enter_title(true)
	_is_showcase_mode = true
	if _sky_mood != null:
		_sky_mood.set_mood_immediate(1.08)
	if main_camera != null:
		main_camera.set_showcase_framing(Vector3(0.0, 1.90, 0.0), 16.4, 34.0, 14.2)


func setup_phase75_modes_showcase() -> void:
	if SaveManager != null:
		SaveManager.best_score = 4250
		SaveManager.best_gale_score = 3100
		SaveManager.best_obelisk_score = 5600
		SaveManager.best_blitz_score = 6850
		SaveManager.sun_shards = 64
	enter_modes()
	_is_showcase_mode = true
	if _sky_mood != null:
		_sky_mood.set_mood_immediate(1.18)
	if main_camera != null:
		main_camera.set_showcase_framing(Vector3(0.0, 2.05, 0.0), 16.5, 34.0, 14.2)


func setup_phase75_world_map_showcase() -> void:
	if SaveManager != null:
		SaveManager.world_unlocked_max = [4, 7, 10, 13]
		SaveManager.level_stars = {"1": 3, "2": 3, "3": 2, "4": 3, "5": 3, "6": 2, "9": 2}
		SaveManager.sun_shards = 64
	enter_map()
	_is_showcase_mode = true
	if _sky_mood != null:
		_sky_mood.set_mood_immediate(1.22)
	if main_camera != null:
		main_camera.set_showcase_framing(Vector3(0.0, 2.05, 0.0), 16.5, 34.0, 14.2)


func setup_phase75_workshop_showcase() -> void:
	if SaveManager != null:
		SaveManager.sun_shards = 64
		SaveManager.best_floors = 14
		SaveManager.chrono_calm_charges = 3
		SaveManager.golden_brace_charges = 2
		if &"aegean" not in SaveManager.unlocked_palettes:
			SaveManager.unlocked_palettes.append(&"aegean")
	enter_title(true)
	_is_showcase_mode = true
	if _sky_mood != null:
		_sky_mood.set_mood_immediate(1.06)
	if main_camera != null:
		main_camera.set_showcase_framing(Vector3(0.0, -0.35, 0.0), 15.8, 34.0, 13.0)
	if _hud != null:
		_hud.show_workshop(false, &"powerups")


func setup_phase75_gameplay_hud_showcase() -> void:
	## Showcases enlarged 68px tabular Score, Solar Blitz 48.5s timer, 78px circular Audio/Pause,
	## clear upper-center sky behind score/cable, and 88x88 floating circular Hourglass & Shield power-ups!
	if SaveManager != null:
		SaveManager.chrono_calm_charges = 5
		SaveManager.golden_brace_charges = 6
		SaveManager.sun_shards = 48
	start_arcade_mode(&"blitz", false)
	_is_showcase_mode = true
	if PaletteCatalog != null:
		PaletteCatalog.set_active_palette(&"terracotta")

	var specs: Array[Dictionary] = [
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 0, "res": false},
		{"tier": TowerBlock.BlockTier.ANCHOR,     "accent": 1, "res": true},
		{"tier": TowerBlock.BlockTier.PRISM,      "accent": 2, "res": true},
		{"tier": TowerBlock.BlockTier.OBELISK,    "accent": 3, "res": true},
		{"tier": TowerBlock.BlockTier.CROWN,      "accent": 0, "res": true},
	]
	var cur_y: float = 0.0
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var blk: TowerBlock = TowerBlock.new()
		blk.name = "P75ShowcaseFloor_%02d" % (i + 1)
		blk.setup(spec["tier"] as TowerBlock.BlockTier, i + 1, int(spec["accent"]), bool(spec["res"]))
		tower_root.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, cur_y + TowerBlock.HALF_HEIGHT, 0.0))
		blk.reset_physics_interpolation()
		blk.freeze_settled()
		_stacked_blocks.append(blk)
		cur_y += TowerBlock.BLOCK_HEIGHT

	floor_count = specs.size()
	_summit_y = cur_y
	overdrive_active = true
	streak = 5
	blitz_time_left = 48.5

	_crane.configure_for_floor(6, _summit_y, true, {}, TowerBlock.BlockTier.PRISM)
	_crane.load_payload(TowerBlock.BlockTier.PRISM, 2, true)
	_crane.set_swing_frozen(true, 5.5)
	_overdrive_guide.update_guide(true, _crane.get_payload_world_position(), _summit_y, 0.0, 0.0, 0.016)
	_spawn_perfect_ring(Vector3(0.0, _summit_y + 0.04, 0.0))

	_sky_mood.set_mood_immediate(1.18)
	_sky_backdrop.set_anchor_height(2.8)
	main_camera.set_showcase_framing(Vector3(0.0, 3.05, 0.0), 17.8, 36.0, 14.5)

	if _hud != null:
		_hud.setup_showcase_blitz_hud(4850, 6850, 5, 5, 48, 48.5, 5, 6)


func setup_showcase_scene(show_hud: bool = false) -> void:
	start_endless_run(false)
	_is_showcase_mode = true
	if _hud != null:
		_hud.visible = show_hud
	if PaletteCatalog != null:
		PaletteCatalog.set_active_palette(&"terracotta")
	_sky_mood.set_mood_immediate(1.15)
	_sky_backdrop.set_anchor_height(2.4)
	main_camera.set_showcase_framing(Vector3(0.0, 2.8, 0.0), 17.5, 36.0, 14.5)


# --- Phase 8.5 Deterministic GPU Showcase Helpers (3 Shots) ---

func setup_phase85_title_orbit_angle(yaw_deg: float) -> void:
	if SaveManager != null:
		SaveManager.best_score = 4250
		SaveManager.sun_shards = 64
	if PaletteCatalog != null:
		PaletteCatalog.set_active_palette(&"terracotta")
	enter_title(true)
	_is_showcase_mode = true
	if _hud != null:
		_hud.settle_ui_transition_immediately()
	if _sky_mood != null:
		_sky_mood.set_mood_immediate(1.10)
	if _sky_backdrop != null:
		_sky_backdrop.set_title_framing(true, true)
	if main_camera != null:
		main_camera.set_showcase_framing(Vector3(0.0, 1.90, 0.0), 16.4, yaw_deg, 14.2)


func setup_phase85_clouds_particles_showcase() -> void:
	if SaveManager != null:
		SaveManager.chrono_calm_charges = 3
		SaveManager.golden_brace_charges = 3
		SaveManager.sun_shards = 72
	start_arcade_mode(&"endless", false)
	_is_showcase_mode = true
	if PaletteCatalog != null:
		PaletteCatalog.set_active_palette(&"terracotta")
	var specs: Array[Dictionary] = [
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 0, "res": false},
		{"tier": TowerBlock.BlockTier.ANCHOR,     "accent": 1, "res": true},
		{"tier": TowerBlock.BlockTier.ARCHWAY,    "accent": 2, "res": true},
		{"tier": TowerBlock.BlockTier.PRISM,      "accent": 3, "res": true},
		{"tier": TowerBlock.BlockTier.CROWN,      "accent": 0, "res": true},
	]
	var cur_y: float = 0.0
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var blk: TowerBlock = TowerBlock.new()
		blk.name = "P85ShowcaseFloor_%02d" % (i + 1)
		blk.setup(spec["tier"] as TowerBlock.BlockTier, i + 1, int(spec["accent"]), bool(spec["res"]))
		tower_root.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, cur_y + TowerBlock.HALF_HEIGHT, 0.0))
		blk.reset_physics_interpolation()
		blk.freeze_settled()
		_stacked_blocks.append(blk)
		cur_y += TowerBlock.BLOCK_HEIGHT
	floor_count = specs.size()
	_summit_y = cur_y
	overdrive_active = true
	streak = 5
	if _crane != null:
		_crane.configure_for_floor(6, _summit_y, true, {}, TowerBlock.BlockTier.PRISM)
		_crane.load_payload(TowerBlock.BlockTier.PRISM, 2, true)
		_crane.set_swing_frozen(true, 4.0)
	_sky_mood.set_mood_immediate(1.18)
	_sky_backdrop.set_anchor_height(2.4)
	_sky_backdrop.set_title_framing(false, true)
	main_camera.set_showcase_framing(Vector3(0.0, 2.75, 0.0), 17.6, 36.0, 14.5)
	_summit_aura.set_aura_state(2, Vector3(0.0, _summit_y, 0.0))
	_spawn_perfect_ring(Vector3(0.0, _summit_y + 0.04, 0.0))
	_spawn_anchor_shockwave(Vector3(0.0, 1.0, 0.0))
	_spawn_prism_burst(Vector3(0.0, 3.6, 0.0))
	if _hud != null:
		_hud.show_playing(false, {}, &"endless")
		_hud.setup_showcase_hud_state(4850, 6850, 5, 5, 72, 3, 3)
		_hud.spawn_callout("PRISM! +10 ✦", Color("#FFE680"), Vector3(0.0, 4.4, 0.0), true)
		_hud.spawn_shard_flyin(Vector3(0.0, 3.4, 0.0), 4, true)


func setup_phase85_victory_confetti_showcase() -> void:
	if SaveManager != null:
		SaveManager.sun_shards = 120
	start_campaign_level(1, false)
	_is_showcase_mode = true
	if PaletteCatalog != null:
		PaletteCatalog.set_active_palette(&"terracotta")
	var specs: Array[Dictionary] = [
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 0},
		{"tier": TowerBlock.BlockTier.ARCHWAY,    "accent": 1},
		{"tier": TowerBlock.BlockTier.LANTERN,    "accent": 2},
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 3},
		{"tier": TowerBlock.BlockTier.PRISM,      "accent": 4},
		{"tier": TowerBlock.BlockTier.CROWN,      "accent": 0},
	]
	var cur_y: float = 0.0
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var blk: TowerBlock = TowerBlock.new()
		blk.name = "P85VicFloor_%02d" % (i + 1)
		blk.setup(spec["tier"] as TowerBlock.BlockTier, i + 1, int(spec["accent"]), true)
		tower_root.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, cur_y + TowerBlock.HALF_HEIGHT, 0.0))
		blk.reset_physics_interpolation()
		blk.freeze_settled()
		_stacked_blocks.append(blk)
		cur_y += TowerBlock.BLOCK_HEIGHT
	floor_count = specs.size()
	_summit_y = cur_y
	if _crane != null:
		_crane.set_crane_visible(false)
	_sky_mood.set_mood_immediate(1.12)
	_sky_backdrop.set_anchor_height(2.6)
	_sky_backdrop.set_title_framing(true, true)
	main_camera.set_showcase_framing(Vector3(0.0, 3.0, 0.0), 17.8, 34.0, 14.5)
	_spawn_victory_confetti(Vector3(0.0, _summit_y + 0.35, 0.0), true)
	if _hud != null:
		_hud.set_victory_showcase_state(1, 2450, 6, 3, 25, 2, 0.72)
