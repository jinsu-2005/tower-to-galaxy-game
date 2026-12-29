class_name SolarisHud
extends CanvasLayer
## Pro Mobile UI & Overlay Controller for Solaris Spire (v1.0.0 — Created by Jinsu J).
## Standards enforced across every screen:
##   - Bundled static OFL Outfit TTF (SemiBold, Bold, ExtraBold; cached tnum tabular digits; ZERO variation_embolden)
##   - Hard minimum font floor >= 22px bold everywhere; Score 68px tabular; Headers 38-58px ExtraBold
##   - Android 48dp minimum touch targets (>= 78x78px) with >= 14-16px spacing
##   - WCAG contrast: deep twilight-navy (#161B33) ALWAYS on gold (#F5C14E); crisp white on navy/coral/deep teal
##   - Pure OLED black unified-crest splash, pure Jinsu J Settings credits, radial Slow-Mo arc + vignette.

signal splash_finished()
signal play_requested()
signal modes_requested()
signal campaign_requested()
signal arcade_mode_selected(mode_id: StringName)
signal level_selected(level_id: int)
signal map_back_requested()
signal modes_back_requested()
signal next_level_requested()
signal workshop_opened()
signal workshop_closed()
signal retry_requested()
signal pause_requested(paused: bool)
signal chrono_calm_requested()
signal golden_brace_requested()
signal hud_touch_consumed()
signal display_mode_toggle_requested()
signal quit_requested()
signal continue_requested()
signal graphics_settings_changed()

const ICON_SOUND_ON: Texture2D = preload("res://assets/icons/icon_sound_on.svg")
const ICON_SOUND_OFF: Texture2D = preload("res://assets/icons/icon_sound_off.svg")
const ICON_PAUSE: Texture2D = preload("res://assets/icons/icon_pause.svg")
const ICON_PLAY: Texture2D = preload("res://assets/icons/icon_play.svg")
const ICON_STAR: Texture2D = preload("res://assets/icons/icon_star.svg")
const ICON_CROWN: Texture2D = preload("res://assets/icons/icon_crown.svg")
const ICON_SHARD: Texture2D = preload("res://assets/icons/icon_shard.svg")
const ICON_WIND: Texture2D = preload("res://assets/icons/icon_wind.svg")
const ICON_PALETTE: Texture2D = preload("res://assets/icons/icon_palette.svg")
const ICON_GEAR: Texture2D = preload("res://assets/icons/icon_gear.svg")
const ICON_BACK: Texture2D = preload("res://assets/icons/icon_back.svg")
const ICON_EMBLEM: Texture2D = preload("res://assets/icons/boot_splash_emblem.png")
const ICON_HOURGLASS: Texture2D = preload("res://assets/icons/icon_hourglass.svg")
const ICON_SHIELD: Texture2D = preload("res://assets/icons/icon_shield.svg")
const ICON_MUSIC: Texture2D = preload("res://assets/icons/icon_music.svg")
const ICON_VIBRATE: Texture2D = preload("res://assets/icons/icon_vibrate.svg")
const ICON_BOLT: Texture2D = preload("res://assets/icons/icon_bolt.svg")
const ICON_LOCK: Texture2D = preload("res://assets/icons/icon_lock.svg")
const ICON_CHECK: Texture2D = preload("res://assets/icons/icon_check.svg")
const ICON_RESTART: Texture2D = preload("res://assets/icons/icon_restart.svg")
const ICON_GRID: Texture2D = preload("res://assets/icons/icon_grid.svg")
const ICON_STAR_EMPTY: Texture2D = preload("res://assets/icons/icon_star_empty.svg")
const ICON_EYE: Texture2D = preload("res://assets/icons/icon_eye.svg")

const SPLASH_HOLD_SECONDS: float = 0.72
const SPLASH_FADE_SECONDS: float = 0.33
const ROLL_DURATION_SECONDS: float = 0.65
const UI_TRANSITION_SECONDS: float = 0.15
const VIC_AUTO_CONTINUE_SECONDS: float = 3.5

var safe_area: SafeAreaContainer
var _modal_safe_area: SafeAreaContainer
var _scrim: ColorRect
var _overdrive_frame: Panel
var _chrono_vignette: Panel
var _callout_layer: Control
var _flyin_layer: Control

# Pure OLED Black Unified-Crest Splash Intro
var _splash_root: ColorRect
var _splash_halo: TextureRect
var _splash_emblem: TextureRect
var _splash_active: bool = false
var _splash_elapsed: float = 0.0

# 4-Zone Hero Title Overlay
var _title_overlay: VBoxContainer
var _title_crest_label: Label
var _title_best_label: Label
var _title_shards_label: Label
var _title_settings_btn: Button
var _title_play_btn: Button
var _title_modes_btn: Button
var _title_workshop_btn: Button
var _title_quit_btn: Button
var _title_cta_col: VBoxContainer
var _title_sub_row: HBoxContainer
var _title_signature_label: Label

# Instant Arcade Modes Screen & Tabbed World Map
var _modes_panel: ArcadeModesPanel
var _world_map: WorldMapPanel

# Gameplay HUD
var _gameplay_hud: VBoxContainer
var _top_bar: HBoxContainer
var _score_label: Label
var _floor_label: Label
var _shards_pill: PanelContainer
var _shards_label: Label
var _shards_pop_tween: Tween
var _blitz_pill: PanelContainer
var _blitz_label: Label
var _blitz_style_normal: StyleBoxFlat
var _blitz_style_low: StyleBoxFlat
var _blitz_low_state: int = -1
var _streak_pill: PanelContainer
var _streak_label: Label
var _wind_pill: PanelContainer
var _wind_label: Label
var _mute_btn: Button
var _pause_btn: Button

# Left-Edge Slim Goal Progress Meter (Campaign Runs Only)
var _goal_meter_panel: PanelContainer
var _goal_progress_bar: ProgressBar
var _goal_floor_label: Label
var _goal_star_icons: Array[TextureRect] = []

# Floating 88x88 Circular Power-Up Buttons (Lower-Left Hourglass + Radial Arc, Lower-Right Shield)
var _powerup_bottom_row: HBoxContainer
var _chrono_wrap: Control
var _chrono_btn: Button
var _chrono_arc: ChronoArcRing
var _chrono_badge_lbl: Label
var _chrono_keycap: PanelContainer
var _chrono_remaining_ui: float = 0.0
var _brace_wrap: Control
var _brace_btn: Button
var _brace_badge_lbl: Label
var _brace_keycap: PanelContainer

var _tap_hint_holder: MarginContainer
var _tap_hint_pill: PanelContainer
var _tap_hint_label: Label

# Workshop Modal (Visual Cards, Zero Sentences)
var _workshop_overlay: VBoxContainer
var _workshop_card: PanelContainer
var _ws_tab_palettes_btn: Button
var _ws_tab_powerups_btn: Button
var _ws_shards_label: Label
var _workshop_palette_row: HBoxContainer
var _workshop_powerup_row: HBoxContainer
var _workshop_back_btn: Button
var _workshop_settings_btn: Button
var _workshop_from_pause: bool = false
var _workshop_tab: StringName = &"palettes"

# Settings & Credits Modal (Compact 2-Tab: GAME | DISPLAY & AUDIO)
var _settings_overlay: CenterContainer
var _settings_card: PanelContainer
var _settings_body_holder: MarginContainer
var _settings_tab: StringName = &"game"
var _settings_return_screen: StringName = &"title"
var _settings_tab_game_btn: Button
var _settings_tab_display_btn: Button
var _settings_game_box: VBoxContainer
var _settings_display_box: VBoxContainer
var _settings_cam_btn: Button
var _settings_guide_btn: Button
var _settings_motion_btn: Button
var _settings_sfx_tile: Button
var _settings_music_tile: Button
var _settings_sfx_slider: HSlider
var _settings_music_slider: HSlider
var _settings_sfx_pct_lbl: Label
var _settings_music_pct_lbl: Label
var _settings_haptics_tile: Button
var _settings_perf_btn: Button
var _settings_display_tile: Button
var _settings_vsync_btn: Button
var _settings_quality_btn: Button
var _settings_controls_panel: PanelContainer
var _settings_brand_title_label: Label
var _settings_credits_label: Label
var _settings_back_btn: Button
var _syncing_sliders: bool = false
var _volume_dirty: bool = false

# Pause Modal
var _pause_overlay: CenterContainer
var _pause_card: PanelContainer
var _pause_sfx_tile: Button
var _pause_music_tile: Button
var _pause_haptics_tile: Button
var _pause_display_tile: Button
var _pause_workshop_btn: Button
var _pause_settings_btn: Button
var _pause_resume_btn: Button
var _pause_restart_btn: Button
var _pause_home_btn: Button
var _pause_quit_btn: Button

# Game Over Modal
var _gameover_overlay: CenterContainer
var _gameover_card: PanelContainer
var _go_header_label: Label
var _go_new_best_badge: PanelContainer
var _go_score_value: Label
var _go_floors_value: Label
var _go_streak_value: Label
var _go_shards_value: Label
var _go_palette_row: HBoxContainer
var _go_continue_btn: Button
var _go_retry_btn: Button
var _go_home_btn: Button
var _go_continue_offer: Dictionary = {}

# Result Screen Photo Mode (Hide UI Eye Toggle)
var _photo_mode_btn: Button
var _photo_mode_hidden: bool = false
var _photo_mode_target: StringName = &""

# Campaign Victory Modal
var _victory_overlay: CenterContainer
var _victory_card: PanelContainer
var _vic_level_label: Label
var _vic_star_rects: Array[TextureRect] = []
var _vic_unlock_badge: PanelContainer
var _vic_unlock_label: Label
var _vic_score_value: Label
var _vic_floors_value: Label
var _vic_reward_value: Label
var _vic_total_shards_value: Label
var _vic_next_btn: Button
var _vic_auto_ring: ChronoArcRing
var _vic_replay_btn: Button
var _vic_map_btn: Button

var _score_pop_tween: Tween
var _tactile_buttons: Array[Button] = []

var _in_gameplay: bool = false
var _in_campaign_mode: bool = false
var _active_mode_id: StringName = &"endless"
var _campaign_level_cfg: Dictionary = {}
var _overdrive_active: bool = false
var _modal_open: bool = false
var _submodal_kind: StringName = &""
var _pulse_time: float = 0.0

var _transition_ctrl: Control
var _transition_elapsed: float = 0.0
var _transition_active: bool = false
var _transition_scale: bool = true
var _ui_transition_lock: float = 0.0

var _go_rolling: bool = false
var _go_roll_elapsed: float = 0.0
var _go_target_score: int = 0

var _vic_animating: bool = false
var _vic_anim_elapsed: float = 0.0
var _vic_stars_earned: int = 0
var _vic_stars_stamped: int = 0
var _vic_auto_active: bool = false
var _vic_auto_remaining: float = 0.0


static func is_desktop_platform() -> bool:
	var os_name: String = OS.get_name()
	return os_name != "Android" and os_name != "iOS"


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui_tree()
	_sync_from_save()
	_connect_events()
	if safe_area != null:
		_apply_layout_profile(safe_area.active_layout_profile)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if is_desktop_platform() and (
				kev.keycode == KEY_F11
				or (kev.alt_pressed and (kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER))
			):
				display_mode_toggle_requested.emit()
				get_viewport().set_input_as_handled()
				return
			if get_tree().paused:
				if kev.keycode == KEY_ESCAPE:
					if is_submodal_open():
						close_active_submodal()
					else:
						pause_requested.emit(false)
					get_viewport().set_input_as_handled()
					return
				if kev.keycode == KEY_R and not is_submodal_open() and _pause_overlay != null and _pause_overlay.visible:
					retry_requested.emit()
					get_viewport().set_input_as_handled()
					return


func _process(delta: float) -> void:
	_pulse_time += delta
	if _ui_transition_lock > 0.0:
		_ui_transition_lock = maxf(0.0, _ui_transition_lock - delta)
	_process_panel_transition(delta)
	_animate_tactile_buttons(delta)

	if _splash_active:
		_process_splash(delta)

	if _overdrive_frame != null:
		var show_od: bool = _overdrive_active and _in_gameplay and not _modal_open
		_overdrive_frame.visible = show_od
		if show_od:
			var p: float = 0.5 + 0.5 * sin(_pulse_time * 5.4)
			_overdrive_frame.modulate.a = lerpf(0.45, 0.92, p)

	if _chrono_vignette != null:
		var show_cv: bool = _chrono_remaining_ui > 0.001 and _in_gameplay and not _modal_open
		_chrono_vignette.visible = show_cv
		if show_cv:
			var fade_out: float = clampf(_chrono_remaining_ui / 0.45, 0.0, 1.0)
			var pulse_c: float = lerpf(0.72, 1.0, 0.5 + 0.5 * sin(_pulse_time * 4.2))
			_chrono_vignette.modulate.a = fade_out * pulse_c * 0.92

	if _tap_hint_pill != null and _tap_hint_pill.visible:
		var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 3.4)
		_tap_hint_pill.modulate.a = lerpf(0.76, 1.0, pulse)
		var scl: float = lerpf(1.0, 1.032, pulse)
		_tap_hint_pill.offset_transform_scale = Vector2(scl, scl)

	if _go_rolling:
		_go_roll_elapsed += delta
		var t: float = clampf(_go_roll_elapsed / ROLL_DURATION_SECONDS, 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - t, 3.0)
		if _go_score_value != null:
			_go_score_value.text = str(int(round(float(_go_target_score) * eased)))
		if t >= 1.0:
			_go_rolling = false
			if _go_score_value != null:
				_go_score_value.text = str(_go_target_score)

	if _vic_animating:
		_process_victory_stars(delta)

	if _vic_auto_active:
		_vic_auto_remaining = maxf(0.0, _vic_auto_remaining - delta)
		if _vic_auto_ring != null:
			_vic_auto_ring.set_progress(_vic_auto_remaining / VIC_AUTO_CONTINUE_SECONDS)
		if _vic_auto_remaining <= 0.0:
			cancel_victory_auto_continue()
			next_level_requested.emit()


func _animate_tactile_buttons(delta: float) -> void:
	var weight: float = 1.0 - exp(-22.0 * delta)
	var i: int = _tactile_buttons.size() - 1
	while i >= 0:
		var btn: Button = _tactile_buttons[i]
		if not is_instance_valid(btn):
			_tactile_buttons.remove_at(i)
			i -= 1
			continue
		var target_scl: Vector2 = Vector2(0.96, 0.96) if (btn.button_pressed and not btn.disabled) else Vector2.ONE
		btn.offset_transform_scale = btn.offset_transform_scale.lerp(target_scl, weight)
		i -= 1


func _process_splash(delta: float) -> void:
	_splash_elapsed += delta
	var scale_t: float = clampf(_splash_elapsed / 0.42, 0.0, 1.0)
	var scale_eased: float = 1.0 - pow(1.0 - scale_t, 3.0)
	if _splash_emblem != null:
		var s: float = lerpf(0.88, 1.0, scale_eased)
		_splash_emblem.offset_transform_scale = Vector2(s, s)
	if _splash_halo != null:
		var pulse_phase: float = clampf(_splash_elapsed / SPLASH_HOLD_SECONDS, 0.0, 1.0)
		var halo_a: float = 0.30 + 0.50 * sin(pulse_phase * PI)
		_splash_halo.modulate.a = halo_a
		var hs: float = lerpf(0.92, 1.08, sin(pulse_phase * PI))
		_splash_halo.offset_transform_scale = Vector2(hs, hs)

	var total_dur: float = SPLASH_HOLD_SECONDS + SPLASH_FADE_SECONDS
	if _splash_elapsed >= SPLASH_HOLD_SECONDS:
		var fade_t: float = clampf((_splash_elapsed - SPLASH_HOLD_SECONDS) / SPLASH_FADE_SECONDS, 0.0, 1.0)
		if _splash_root != null:
			_splash_root.modulate.a = 1.0 - fade_t
	if _splash_elapsed >= total_dur:
		skip_splash()


func _begin_panel_transition(ctrl: Control, with_scale: bool = true) -> void:
	settle_ui_transition_immediately()
	if ctrl == null:
		return
	_transition_ctrl = ctrl
	_transition_elapsed = 0.0
	_transition_active = true
	_transition_scale = with_scale
	_ui_transition_lock = UI_TRANSITION_SECONDS
	ctrl.modulate.a = 0.0
	if with_scale:
		ctrl.offset_transform_enabled = true
		ctrl.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		ctrl.offset_transform_scale = Vector2(0.95, 0.95)


func _process_panel_transition(delta: float) -> void:
	if not _transition_active or not is_instance_valid(_transition_ctrl):
		_transition_active = false
		return
	_transition_elapsed += delta
	var t: float = clampf(_transition_elapsed / UI_TRANSITION_SECONDS, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - t, 3.0)
	_transition_ctrl.modulate.a = eased
	if _transition_scale:
		var s: float = lerpf(0.95, 1.0, eased)
		_transition_ctrl.offset_transform_scale = Vector2(s, s)
	if t >= 1.0:
		settle_ui_transition_immediately()


func settle_ui_transition_immediately() -> void:
	if is_instance_valid(_transition_ctrl):
		_transition_ctrl.modulate.a = 1.0
		if _transition_scale:
			_transition_ctrl.offset_transform_scale = Vector2.ONE
	_transition_ctrl = null
	_transition_active = false
	_ui_transition_lock = 0.0


func _process_victory_stars(delta: float) -> void:
	_vic_anim_elapsed += delta
	var all_done: bool = true
	for i: int in range(_vic_star_rects.size()):
		var star_idx: int = i + 1
		var sr: TextureRect = _vic_star_rects[i]
		if star_idx > _vic_stars_earned:
			sr.texture = ICON_STAR_EMPTY
			sr.modulate = Color(1.0, 0.98, 0.92, 0.88)
			sr.scale = Vector2.ONE
			continue
		var trigger_t: float = 0.16 + float(i) * 0.28
		if _vic_anim_elapsed < trigger_t:
			sr.texture = ICON_STAR_EMPTY
			sr.modulate = Color(1.0, 0.98, 0.92, 0.72)
			sr.scale = Vector2(0.75, 0.75)
			all_done = false
		else:
			if _vic_stars_stamped < star_idx:
				_vic_stars_stamped = star_idx
				if AudioManager != null:
					AudioManager.play_star_stamp(star_idx)
			sr.texture = ICON_STAR
			var local_t: float = clampf((_vic_anim_elapsed - trigger_t) / 0.28, 0.0, 1.0)
			var overshoot: float = 1.0 + 0.42 * sin(local_t * PI) * (1.0 - local_t * 0.4)
			sr.modulate = Color(1.0, 1.0, 1.0, 1.0)
			sr.scale = Vector2(overshoot, overshoot) if local_t < 1.0 else Vector2.ONE
			if local_t < 1.0:
				all_done = false
	if all_done:
		_vic_animating = false
		if _vic_next_btn != null and _vic_next_btn.visible and _victory_overlay != null and _victory_overlay.visible:
			_vic_auto_active = true
			_vic_auto_remaining = VIC_AUTO_CONTINUE_SECONDS
			if _vic_auto_ring != null:
				_vic_auto_ring.set_progress(1.0)


func show_splash() -> void:
	_in_gameplay = false
	_overdrive_active = false
	_chrono_remaining_ui = 0.0
	_modal_open = true
	_submodal_kind = &""
	_clear_gameplay_ephemerals(true)
	_hide_all_overlays()
	_splash_active = true
	_splash_elapsed = 0.0
	if _splash_root != null:
		_splash_root.visible = true
		_splash_root.modulate.a = 1.0
	if _splash_emblem != null:
		_splash_emblem.offset_transform_scale = Vector2(0.88, 0.88)
	if _splash_halo != null:
		_splash_halo.modulate.a = 0.30
		_splash_halo.offset_transform_scale = Vector2(0.92, 0.92)


func set_splash_showcase_peak() -> void:
	show_splash()
	_splash_active = false
	if _splash_emblem != null:
		_splash_emblem.offset_transform_scale = Vector2.ONE
	if _splash_halo != null:
		_splash_halo.modulate.a = 0.80
		_splash_halo.offset_transform_scale = Vector2(1.06, 1.06)


func skip_splash() -> void:
	if not _splash_active:
		return
	_splash_active = false
	if _splash_root != null:
		_splash_root.visible = false
	splash_finished.emit()


func is_splash_active() -> bool:
	return _splash_active


func is_splash_visible() -> bool:
	return _splash_root != null and _splash_root.visible


func show_title() -> void:
	_splash_active = false
	_in_gameplay = false
	_overdrive_active = false
	_modal_open = true
	_submodal_kind = &""
	_clear_gameplay_ephemerals(true)
	_hide_all_overlays()
	_sync_from_save()
	if _title_overlay != null:
		_title_overlay.visible = true
		_begin_panel_transition(_title_overlay, false)


func show_modes() -> void:
	_splash_active = false
	_in_gameplay = false
	_overdrive_active = false
	_modal_open = true
	_submodal_kind = &""
	_clear_gameplay_ephemerals(true)
	_hide_all_overlays()
	if _scrim != null:
		_scrim.visible = true
	if _modes_panel != null:
		_modes_panel.refresh_scores()
		_modes_panel.visible = true
		_begin_panel_transition(_modes_panel, false)


func show_world_map() -> void:
	_splash_active = false
	_in_gameplay = false
	_overdrive_active = false
	_modal_open = true
	_submodal_kind = &""
	_clear_gameplay_ephemerals(true)
	_hide_all_overlays()
	if _scrim != null:
		_scrim.visible = true
	if _world_map != null:
		_world_map.refresh_map()
		_world_map.visible = true
		_begin_panel_transition(_world_map, false)


func show_playing(is_campaign: bool = false, level_cfg: Dictionary = {}, mode_id: StringName = &"endless") -> void:
	_splash_active = false
	_in_gameplay = true
	_in_campaign_mode = is_campaign
	_active_mode_id = mode_id
	_campaign_level_cfg = level_cfg
	_overdrive_active = false
	_modal_open = false
	_submodal_kind = &""
	_hide_all_overlays()
	if _gameplay_hud != null:
		_gameplay_hud.visible = true
	if _powerup_bottom_row != null:
		_powerup_bottom_row.visible = true
	if _goal_meter_panel != null:
		_goal_meter_panel.visible = is_campaign
	if _blitz_pill != null:
		_blitz_pill.visible = (mode_id == &"blitz")
	if _wind_pill != null:
		_wind_pill.visible = false
	var best: int = SaveManager.best_score if SaveManager != null else 0
	if is_campaign and not level_cfg.is_empty() and SaveManager != null:
		best = SaveManager.get_level_best_score(int(level_cfg["id"]))
	elif SaveManager != null:
		best = SaveManager.get_arcade_best_score(mode_id)
	var shards: int = SaveManager.sun_shards if SaveManager != null else 0
	_update_hud_readouts(0, best, 0, 0, shards)
	_refresh_goal_meter(0, 0)
	_refresh_audio_buttons()


func show_workshop(from_pause: bool = false, initial_tab: StringName = &"palettes") -> void:
	_workshop_from_pause = from_pause
	_workshop_tab = initial_tab
	_modal_open = true
	_submodal_kind = &"workshop"
	_clear_gameplay_ephemerals(false)
	_hide_all_overlays()
	if SaveManager != null:
		_on_shards_updated(SaveManager.sun_shards)
	_rebuild_palette_selectors()
	_rebuild_powerup_shop()
	_apply_workshop_tab()
	if _workshop_overlay != null:
		_workshop_overlay.visible = true
		# Zero-blackout transition: only the lower Workshop card fades & scales smoothly over the live 3D spire!
		_begin_panel_transition(_workshop_card, true)
	workshop_opened.emit()


func close_workshop() -> void:
	if _submodal_kind != &"workshop":
		return
	_submodal_kind = &""
	if _workshop_overlay != null:
		_workshop_overlay.visible = false
	workshop_closed.emit()
	if _workshop_from_pause:
		_workshop_from_pause = false
		if _gameplay_hud != null:
			_gameplay_hud.visible = true
		if _scrim != null:
			_scrim.visible = true
		if _pause_overlay != null:
			_pause_overlay.visible = true
			_begin_panel_transition(_pause_card, true)
		_modal_open = true
	else:
		show_title()


func show_settings(initial_tab: StringName = &"game", return_to: StringName = &"") -> void:
	var resolved_return: StringName = return_to
	if resolved_return == &"":
		if _submodal_kind == &"workshop" or (_workshop_overlay != null and _workshop_overlay.visible):
			resolved_return = &"workshop"
		elif _pause_overlay != null and _pause_overlay.visible:
			resolved_return = &"pause"
		elif _modes_panel != null and _modes_panel.visible:
			resolved_return = &"modes"
		elif _world_map != null and _world_map.visible:
			resolved_return = &"map"
		else:
			resolved_return = &"title"
	_settings_return_screen = resolved_return
	_modal_open = true
	_submodal_kind = &"settings"
	_settings_tab = initial_tab if (initial_tab == &"display") else &"game"
	_clear_gameplay_ephemerals(false)
	_hide_all_overlays()
	if _settings_return_screen == &"pause" and _gameplay_hud != null:
		_gameplay_hud.visible = true
	_apply_settings_tab()
	_refresh_audio_buttons()
	if _scrim != null:
		_scrim.visible = true
	if _settings_overlay != null:
		_settings_overlay.visible = true
		_begin_panel_transition(_settings_card, true)
	hud_touch_consumed.emit()


func get_settings_return_screen() -> StringName:
	return _settings_return_screen


func select_settings_tab(tab: StringName) -> void:
	_settings_tab = &"display" if tab == &"display" else &"game"
	_apply_settings_tab()


func set_gameover_continue_offer(offer: Dictionary) -> void:
	_go_continue_offer = offer.duplicate()
	_refresh_gameover_continue_button()


func toggle_photo_mode() -> bool:
	if _photo_mode_target == &"":
		return false
	_photo_mode_hidden = not _photo_mode_hidden
	_apply_photo_mode_visibility()
	return _photo_mode_hidden


func is_photo_mode_hidden() -> bool:
	return _photo_mode_hidden


func _apply_photo_mode_visibility() -> void:
	var show_cards: bool = not _photo_mode_hidden
	if _scrim != null:
		_scrim.visible = show_cards
	if _gameplay_hud != null:
		_gameplay_hud.visible = false
	if _photo_mode_target == &"gameover" and _gameover_overlay != null:
		_gameover_overlay.visible = show_cards
	elif _photo_mode_target == &"victory" and _victory_overlay != null:
		_victory_overlay.visible = show_cards
	if _photo_mode_btn != null:
		UiStyles.apply_circular_bevel_button(
			_photo_mode_btn,
			UiStyles.COL_GOLD_BTN if _photo_mode_hidden else UiStyles.COL_INDIGO_BTN,
			UiStyles.COL_GOLD_LIP if _photo_mode_hidden else UiStyles.COL_GOLD,
			78.0
		)
		var ic: TextureRect = _photo_mode_btn.get_node_or_null("CircCenter/CircMargin/CircIcon") as TextureRect
		if ic != null:
			ic.modulate = UiStyles.COL_DARK_TEXT if _photo_mode_hidden else Color(1.0, 1.0, 1.0, 1.0)
		_photo_mode_btn.accessibility_name = "Show Results UI" if _photo_mode_hidden else "Hide UI for Tower Photo"


func close_settings() -> void:
	if _submodal_kind != &"settings":
		return
	hud_touch_consumed.emit()
	if _volume_dirty:
		_volume_dirty = false
		if SaveManager != null:
			SaveManager.save_progress()
	var dest: StringName = _settings_return_screen
	_submodal_kind = &""
	if _settings_overlay != null:
		_settings_overlay.visible = false
	if _scrim != null:
		_scrim.visible = false
	match dest:
		&"pause":
			_modal_open = true
			if _gameplay_hud != null:
				_gameplay_hud.visible = true
			if _scrim != null:
				_scrim.visible = true
			if _pause_overlay != null:
				_pause_overlay.visible = true
				_begin_panel_transition(_pause_card, true)
			_refresh_audio_buttons()
		&"workshop":
			_modal_open = true
			_submodal_kind = &"workshop"
			if _workshop_overlay != null:
				_workshop_overlay.visible = true
				_begin_panel_transition(_workshop_card, true)
		&"modes":
			show_modes()
		&"map":
			show_world_map()
		_:
			show_title()


func is_modal_open() -> bool:
	return _modal_open or _splash_active


func is_submodal_open() -> bool:
	return _submodal_kind != &""


func close_active_submodal() -> bool:
	if _submodal_kind == &"workshop":
		close_workshop()
		return true
	if _submodal_kind == &"settings":
		close_settings()
		return true
	return false


func get_loaded_icon_count() -> int:
	var icons: Array[Texture2D] = [
		ICON_SOUND_ON, ICON_SOUND_OFF, ICON_PAUSE, ICON_PLAY, ICON_STAR,
		ICON_STAR_EMPTY, ICON_CROWN, ICON_SHARD, ICON_WIND, ICON_PALETTE,
		ICON_GEAR, ICON_BACK, ICON_EMBLEM, ICON_HOURGLASS, ICON_SHIELD,
		ICON_MUSIC, ICON_VIBRATE, ICON_BOLT, ICON_LOCK, ICON_CHECK,
		ICON_RESTART, ICON_GRID,
	]
	var loaded: int = 0
	for tex: Texture2D in icons:
		if tex != null:
			loaded += 1
	return loaded


func get_modes_panel() -> ArcadeModesPanel:
	return _modes_panel


func get_world_map_panel() -> WorldMapPanel:
	return _world_map


func get_active_layout_profile() -> int:
	return int(safe_area.active_layout_profile) if safe_area != null else int(SafeAreaContainer.LayoutProfile.MOBILE_PORTRAIT)


func is_point_over_interactive_button(screen_pos: Vector2) -> bool:
	for b: Button in [_mute_btn, _pause_btn, _chrono_btn, _brace_btn]:
		if b != null and b.is_visible_in_tree():
			if b.get_global_rect().has_point(screen_pos):
				return true
	return false


func refresh_display_mode_ui() -> void:
	var is_fs: bool = SaveManager != null and SaveManager.display_mode == "fullscreen"
	var label_txt: String = "FULLSCREEN" if is_fs else "WINDOWED"
	if _pause_display_tile != null:
		UiStyles.apply_bevel_button(
			_pause_display_tile,
			UiStyles.COL_INDIGO_BTN,
			UiStyles.COL_GOLD,
			20, 14.0, 10.0
		)
		var ic: TextureRect = _pause_display_tile.get_node_or_null("TileCenter/TilePad/TileVBox/IconWrap/TileIcon") as TextureRect
		if ic != null:
			ic.texture = ICON_GRID
			ic.modulate = Color(1.0, 1.0, 1.0, 1.0)
		var lbl: Label = _pause_display_tile.get_node_or_null("TileCenter/TilePad/TileVBox/TileLabel") as Label
		if lbl != null:
			lbl.text = label_txt
			lbl.add_theme_color_override("font_color", UiStyles.COL_IVORY)
		_pause_display_tile.accessibility_name = "Display Mode: %s" % label_txt
	if _settings_display_tile != null:
		UiStyles.apply_bevel_button(
			_settings_display_tile,
			UiStyles.COL_INDIGO_BTN,
			UiStyles.COL_GOLD,
			18, 16.0, 8.0
		)
		_set_action_button_content(_settings_display_tile, label_txt, ICON_GRID)
		_settings_display_tile.accessibility_name = "Display Mode: %s" % label_txt


func get_hud_buttons() -> Array[Button]:
	var list: Array[Button] = []
	for b: Button in [
		_mute_btn, _pause_btn, _title_play_btn, _title_modes_btn,
		_title_workshop_btn, _title_quit_btn, _title_settings_btn, _go_continue_btn, _go_retry_btn, _go_home_btn,
		_pause_resume_btn, _pause_restart_btn, _pause_home_btn, _pause_workshop_btn, _pause_settings_btn, _pause_quit_btn,
		_pause_sfx_tile, _pause_music_tile, _pause_haptics_tile, _pause_display_tile,
		_workshop_back_btn, _workshop_settings_btn, _ws_tab_palettes_btn, _ws_tab_powerups_btn,
		_settings_tab_game_btn, _settings_tab_display_btn,
		_settings_cam_btn, _settings_guide_btn, _settings_motion_btn, _settings_haptics_tile,
		_settings_sfx_tile, _settings_music_tile, _settings_perf_btn,
		_settings_display_tile, _settings_vsync_btn, _settings_quality_btn,
		_settings_back_btn, _photo_mode_btn,
		_vic_next_btn, _vic_replay_btn, _vic_map_btn, _chrono_btn, _brace_btn,
	]:
		if b != null:
			list.append(b)
	if _modes_panel != null:
		list.append_array(_modes_panel.get_interactive_buttons())
	if _world_map != null:
		list.append_array(_world_map.get_interactive_buttons())
	return list


func check_visible_buttons_no_overflow() -> Dictionary:
	## Walks all currently visible buttons and checks both minimum width <= actual width
	## AND inner label/icon row width + padding <= actual button width (catches edge crowding!).
	var violations: Array[String] = []
	var checked: int = 0
	for b: Button in get_hud_buttons():
		if not is_instance_valid(b) or not b.is_visible_in_tree():
			continue
		checked += 1
		var min_w: float = b.get_combined_minimum_size().x
		var act_w: float = b.size.x
		if min_w > act_w + 1.0:
			violations.append("%s(min=%.1f>w=%.1f)" % [b.accessibility_name if b.accessibility_name != "" else b.name, min_w, act_w])
			continue
		var content_node: Control = b.get_node_or_null("BtnCenter/BtnContentMargin") as Control
		if content_node == null:
			content_node = b.get_node_or_null("TileCenter/TilePad") as Control
		if content_node != null:
			var content_min_w: float = content_node.get_combined_minimum_size().x
			if content_min_w > act_w - 6.0:
				violations.append("%s(content=%.1f>w-6=%.1f)" % [b.accessibility_name if b.accessibility_name != "" else b.name, content_min_w, act_w - 6.0])
	return {"ok": violations.is_empty(), "checked": checked, "violations": violations}


func get_all_labels_min_font_size() -> int:
	var min_sz: int = 999
	var labels: Array[Label] = []
	_collect_labels(self, labels)
	for l: Label in labels:
		var sz: int = l.get_theme_font_size("font_size")
		if sz < min_sz:
			min_sz = sz
	return min_sz


func get_title_crest_label() -> Label:
	return _title_crest_label


func get_all_labels_text() -> Array[String]:
	var texts: Array[String] = []
	var labels: Array[Label] = []
	_collect_labels(self, labels)
	for l: Label in labels:
		if l.text != "":
			texts.append(l.text)
	return texts


func _collect_labels(n: Node, out: Array[Label]) -> void:
	if n is Label:
		out.append(n as Label)
	for c: Node in n.get_children():
		_collect_labels(c, out)


func get_top_bar_controls() -> Array[Control]:
	var items: Array[Control] = []
	if _top_bar != null:
		for c: Node in _top_bar.get_children():
			if c is Control:
				items.append(c as Control)
	return items


func get_hud_shards_text() -> String:
	return _shards_label.text if _shards_label != null else ""


func get_gameover_shards_text() -> String:
	return _go_shards_value.text if _go_shards_value != null else ""


func is_streak_pill_visible() -> bool:
	return _streak_pill != null and _streak_pill.visible


func is_tap_hint_visible() -> bool:
	return _tap_hint_pill != null and _tap_hint_pill.visible


func is_world_map_visible() -> bool:
	return _world_map != null and _world_map.visible


func is_modes_visible() -> bool:
	return _modes_panel != null and _modes_panel.visible


func is_overdrive_frame_visible() -> bool:
	return _overdrive_frame != null and _overdrive_frame.visible


func is_chrono_vignette_visible() -> bool:
	return _chrono_vignette != null and _chrono_vignette.visible


func get_signature_text() -> String:
	return _title_signature_label.text if _title_signature_label != null else ""


func get_credits_text() -> String:
	var t1: String = _settings_brand_title_label.text if _settings_brand_title_label != null else ""
	var t2: String = _settings_credits_label.text if _settings_credits_label != null else ""
	return "%s\n%s" % [t1, t2]


func get_splash_label_count() -> int:
	if _splash_root == null:
		return 0
	var out: Array[Label] = []
	_collect_labels(_splash_root, out)
	return out.size()


func get_splash_bg_color() -> Color:
	return _splash_root.color if _splash_root != null else Color.WHITE


func get_active_flyin_count() -> int:
	if _flyin_layer == null:
		return 0
	var active: int = 0
	for c: Node in _flyin_layer.get_children():
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			active += 1
	return active


func is_victory_auto_continue_active() -> bool:
	return _vic_auto_active


func get_victory_unlock_badge_text() -> String:
	return _vic_unlock_label.text if (_vic_unlock_badge != null and _vic_unlock_badge.visible and _vic_unlock_label != null) else ""


func cancel_victory_auto_continue() -> void:
	_vic_auto_active = false
	_vic_auto_remaining = 0.0
	if _vic_auto_ring != null:
		_vic_auto_ring.set_progress(0.0)


func spawn_shard_flyin(world_pos: Vector3, orb_count: int = 3, hold_mid_arc: bool = false) -> void:
	if _flyin_layer == null:
		return
	var count: int = clampi(orb_count, 1, 8)
	var layer_size: Vector2 = _flyin_layer.size
	if layer_size.x < 10.0 or layer_size.y < 10.0:
		layer_size = Vector2(680.0, 1200.0)

	var start_pt: Vector2 = Vector2(layer_size.x * 0.5, layer_size.y * 0.46)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and world_pos != Vector3.ZERO and not cam.is_position_behind(world_pos):
		var unproj: Vector2 = cam.unproject_position(world_pos)
		var local_pt: Vector2 = unproj - _flyin_layer.global_position
		start_pt = Vector2(
			clampf(local_pt.x, 40.0, maxf(40.0, layer_size.x - 40.0)),
			clampf(local_pt.y, 80.0, maxf(80.0, layer_size.y - 80.0))
		)

	var target_pt: Vector2 = Vector2(76.0, 118.0)
	if _shards_pill != null and _shards_pill.size.x > 4.0:
		var r: Rect2 = _shards_pill.get_global_rect()
		target_pt = r.position + r.size * 0.5 - _flyin_layer.global_position

	for i: int in range(count):
		var orb: TextureRect = _make_icon_rect(ICON_SHARD, 34.0)
		orb.size = Vector2(34.0, 34.0)
		orb.pivot_offset = Vector2(17.0, 17.0)
		orb.modulate = Color(1.0, 0.96, 0.72, 0.98)
		_flyin_layer.add_child(orb)

		var spread: float = (float(i) - float(count - 1) * 0.5) * 68.0
		var ctrl_pt: Vector2 = Vector2(
			clampf((start_pt.x + target_pt.x) * 0.5 + spread, 48.0, maxf(48.0, layer_size.x - 48.0)),
			minf(start_pt.y, target_pt.y) + 120.0 + absf(spread) * 0.4
		)
		var p0: Vector2 = start_pt - orb.pivot_offset
		var p1: Vector2 = ctrl_pt - orb.pivot_offset
		var p2: Vector2 = target_pt - orb.pivot_offset

		if hold_mid_arc:
			var tf: float = 0.28 + 0.14 * float(i)
			var omt: float = 1.0 - tf
			orb.position = p0 * (omt * omt) + p1 * (2.0 * omt * tf) + p2 * (tf * tf)
			continue

		orb.position = p0
		orb.scale = Vector2(0.45, 0.45)
		var delay_s: float = float(i) * 0.055
		var tw: Tween = orb.create_tween()
		tw.tween_interval(delay_s)
		tw.tween_property(orb, "scale", Vector2(1.12, 1.12), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(
			func(t: float) -> void:
				if is_instance_valid(orb):
					var omt: float = 1.0 - t
					orb.position = p0 * (omt * omt) + p1 * (2.0 * omt * t) + p2 * (t * t),
			0.0, 1.0, 0.54
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.chain().tween_callback(_on_flyin_orb_arrived.bind(orb))


func _on_flyin_orb_arrived(orb: TextureRect) -> void:
	_pop_shards_pill()
	if is_instance_valid(orb):
		orb.queue_free()


func _pop_shards_pill() -> void:
	if _shards_pill == null:
		return
	if _shards_pop_tween != null and _shards_pop_tween.is_valid():
		_shards_pop_tween.kill()
	_shards_pill.offset_transform_scale = Vector2(1.24, 1.24)
	_shards_pop_tween = _shards_pill.create_tween()
	_shards_pop_tween.set_trans(Tween.TRANS_BACK)
	_shards_pop_tween.set_ease(Tween.EASE_OUT)
	_shards_pop_tween.tween_property(_shards_pill, "offset_transform_scale", Vector2.ONE, 0.22)


func set_victory_showcase_state(
	level_id: int,
	p_score: int,
	floors: int,
	stars: int,
	reward_shards: int,
	newly_unlocked: int,
	ring_progress: float = 0.72
) -> void:
	if SaveManager != null:
		SaveManager.last_newly_unlocked_level = newly_unlocked
	_on_campaign_victory(level_id, p_score, floors, 3, stars, reward_shards, true)
	settle_ui_transition_immediately()
	_vic_animating = false
	for i: int in range(_vic_star_rects.size()):
		var is_lit: bool = (i + 1 <= stars)
		_vic_star_rects[i].texture = ICON_STAR if is_lit else ICON_STAR_EMPTY
		_vic_star_rects[i].modulate = Color(1.0, 1.0, 1.0, 1.0) if is_lit else Color(1.0, 0.98, 0.92, 0.88)
		_vic_star_rects[i].scale = Vector2.ONE
	_vic_auto_active = false
	if _vic_auto_ring != null:
		_vic_auto_ring.set_progress(ring_progress)


func spawn_callout(text: String, accent_color: Color, world_pos: Vector3 = Vector3.ZERO, stay_visible: bool = false) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyles.apply_label_font(lbl, 36, &"extrabold", true)
	lbl.add_theme_color_override("font_color", accent_color)
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.09, 0.20, 0.96))
	lbl.add_theme_constant_override("outline_size", 9)
	lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.05, 0.14, 0.55))
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	_callout_layer.add_child(lbl)

	var layer_size: Vector2 = _callout_layer.size
	if layer_size.x < 10.0 or layer_size.y < 10.0:
		layer_size = Vector2(680.0, 1200.0)

	var screen_pt: Vector2 = Vector2(layer_size.x * 0.5, layer_size.y * 0.42)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and world_pos != Vector3.ZERO and not cam.is_position_behind(world_pos):
		var unproj: Vector2 = cam.unproject_position(world_pos)
		var local_pt: Vector2 = unproj - _callout_layer.global_position
		screen_pt = Vector2(
			clampf(local_pt.x, 160.0, maxf(160.0, layer_size.x - 160.0)),
			clampf(local_pt.y - 40.0, 190.0, maxf(190.0, layer_size.y - 180.0))
		)

	lbl.custom_minimum_size = Vector2(460.0, 62.0)
	lbl.size = Vector2(460.0, 62.0)
	lbl.pivot_offset = lbl.size * 0.5
	lbl.position = screen_pt - lbl.size * 0.5

	if not stay_visible:
		lbl.scale = Vector2(0.55, 0.55)
		# Bind Tween directly to lbl so freeing _callout_layer on modal transition cleanly cancels it!
		var tw: Tween = lbl.create_tween()
		tw.set_parallel(true)
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(lbl, "scale", Vector2(1.06, 1.06), 0.20)
		tw.tween_property(lbl, "position:y", lbl.position.y - 78.0, 0.95).set_trans(Tween.TRANS_CUBIC)
		tw.chain().set_parallel(true)
		tw.tween_property(lbl, "scale", Vector2(1.0, 1.0), 0.14)
		tw.tween_property(lbl, "modulate:a", 0.0, 0.38).set_delay(0.32)
		tw.chain().tween_callback(lbl.queue_free)
	return lbl


func setup_showcase_blitz_hud(
	p_score: int,
	p_best: int,
	p_floor: int,
	p_streak: int,
	p_shards: int,
	blitz_sec: float,
	chrono_cnt: int,
	brace_cnt: int
) -> void:
	show_playing(false, {}, &"blitz")
	if _tap_hint_pill != null:
		_tap_hint_pill.visible = false
	_overdrive_active = (p_streak >= 5)
	if _overdrive_frame != null:
		_overdrive_frame.visible = _overdrive_active
		_overdrive_frame.modulate.a = 0.80
	_update_hud_readouts(p_score, p_best, p_floor, p_streak, p_shards)
	_on_blitz_timer_updated(blitz_sec, 0.0)
	_on_powerups_updated(chrono_cnt, brace_cnt, false, false, 0.0, chrono_cnt > 0, brace_cnt > 0)


func setup_showcase_hud_state(
	p_score: int,
	p_best: int,
	p_floor: int,
	p_streak: int,
	p_shards: int,
	chrono_cnt: int,
	brace_cnt: int
) -> void:
	if _tap_hint_pill != null:
		_tap_hint_pill.visible = false
	_overdrive_active = (p_streak >= 5)
	if _overdrive_frame != null:
		_overdrive_frame.visible = _overdrive_active
		_overdrive_frame.modulate.a = 0.72
	_update_hud_readouts(p_score, p_best, p_floor, p_streak, p_shards)
	_on_powerups_updated(chrono_cnt, brace_cnt, false, false, 0.0, chrono_cnt > 0, brace_cnt > 0)


func _build_ui_tree() -> void:
	# 0. Full-bleed golden Solar Overdrive edge pulse frame
	_overdrive_frame = Panel.new()
	_overdrive_frame.name = "OverdriveEdgeFrame"
	_overdrive_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overdrive_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var od_sb: StyleBoxFlat = StyleBoxFlat.new()
	od_sb.draw_center = false
	od_sb.border_color = Color("#FFD658")
	od_sb.set_border_width_all(10)
	od_sb.shadow_color = Color(1.0, 0.78, 0.24, 0.55)
	od_sb.shadow_size = 18
	_overdrive_frame.add_theme_stylebox_override("panel", od_sb)
	_overdrive_frame.visible = false
	add_child(_overdrive_frame)

	# 0b. Full-bleed cool cyan-gold SLOW-MO (Chrono Calm) time-dilation vignette edge frame
	_chrono_vignette = Panel.new()
	_chrono_vignette.name = "ChronoVignetteFrame"
	_chrono_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chrono_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cv_sb: StyleBoxFlat = StyleBoxFlat.new()
	cv_sb.draw_center = false
	cv_sb.border_color = Color(0.49, 0.91, 1.0, 0.88)
	cv_sb.set_border_width_all(14)
	cv_sb.shadow_color = Color(0.45, 0.86, 1.0, 0.60)
	cv_sb.shadow_size = 24
	_chrono_vignette.add_theme_stylebox_override("panel", cv_sb)
	_chrono_vignette.visible = false
	add_child(_chrono_vignette)

	# 1. Primary safe-area padded container (Gameplay HUD, Callouts, Title, live-preview Workshop — un-scrimmed!)
	safe_area = SafeAreaContainer.new()
	safe_area.name = "SafeAreaContainer"
	safe_area.desktop_max_content_width = 1140.0
	safe_area.insets_applied.connect(_on_primary_safe_insets_applied)
	safe_area.layout_profile_changed.connect(_on_layout_profile_changed)
	add_child(safe_area)

	var root_frame: Control = Control.new()
	root_frame.name = "HudRootFrame"
	root_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_area.add_child(root_frame)

	# 2. Floating callout & magnetized shard fly-in layers
	_callout_layer = Control.new()
	_callout_layer.name = "CalloutLayer"
	_callout_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_callout_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_frame.add_child(_callout_layer)

	_flyin_layer = Control.new()
	_flyin_layer.name = "ShardFlyInLayer"
	_flyin_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flyin_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_frame.add_child(_flyin_layer)

	_build_gameplay_hud(root_frame)
	_build_title_overlay(root_frame)
	_build_workshop_overlay(root_frame)

	# 3. Full-bleed modal scrim ABOVE gameplay HUD so Pause / Settings / GameOver / Victory / Map / Modes cleanly dim TopBar!
	_scrim = ColorRect.new()
	_scrim.name = "ModalScrim"
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.color = Color(0.05, 0.06, 0.15, 0.76)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.visible = false
	add_child(_scrim)

	# 4. Modal safe-area container ABOVE scrim
	_modal_safe_area = SafeAreaContainer.new()
	_modal_safe_area.name = "ModalSafeAreaContainer"
	_modal_safe_area.desktop_max_content_width = 860.0
	add_child(_modal_safe_area)

	var modal_frame: Control = Control.new()
	modal_frame.name = "ModalRootFrame"
	modal_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_safe_area.add_child(modal_frame)

	_build_modes_overlay(modal_frame)
	_build_world_map_overlay(modal_frame)
	_build_settings_overlay(modal_frame)
	_build_pause_overlay(modal_frame)
	_build_gameover_overlay(modal_frame)
	_build_victory_overlay(modal_frame)

	# Floating top-right Photo Mode (Hide UI) Eye button visible strictly on Result screens (Game Over / Victory)
	var photo_wrap: Control = Control.new()
	photo_wrap.name = "PhotoModeCornerWrap"
	photo_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	photo_wrap.offset_left = -84.0
	photo_wrap.offset_right = -6.0
	photo_wrap.offset_top = 6.0
	photo_wrap.offset_bottom = 84.0
	photo_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_frame.add_child(photo_wrap)

	_photo_mode_btn = _make_circular_icon_button(ICON_EYE, 78.0, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, "Hide UI for Tower Photo", 36)
	_photo_mode_btn.visible = false
	_photo_mode_btn.button_down.connect(_on_hud_button_down)
	_photo_mode_btn.pressed.connect(_on_photo_mode_pressed)
	photo_wrap.add_child(_photo_mode_btn)

	# 5. Full-bleed Branded Splash Intro (matched exactly to project.godot boot_splash #252A54!)
	_build_splash_overlay()


func _on_primary_safe_insets_applied(override_safe: Rect2i, override_win: Vector2i) -> void:
	if _modal_safe_area != null:
		_modal_safe_area.apply_safe_insets(override_safe, override_win)


func _on_layout_profile_changed(profile_int: int) -> void:
	_apply_layout_profile(profile_int as SafeAreaContainer.LayoutProfile)


func _apply_layout_profile(profile: SafeAreaContainer.LayoutProfile) -> void:
	var is_wide: bool = (profile == SafeAreaContainer.LayoutProfile.DESKTOP_WIDE)
	var is_desktop: bool = is_desktop_platform()
	if _title_cta_col != null:
		_title_cta_col.custom_minimum_size = Vector2(680.0 if (is_wide and is_desktop) else 540.0, 0.0)
	if _title_quit_btn != null and is_desktop and _title_sub_row != null and _title_cta_col != null:
		var target_parent: Node = _title_sub_row if is_wide else _title_cta_col
		if _title_quit_btn.get_parent() != target_parent:
			_title_quit_btn.get_parent().remove_child(_title_quit_btn)
			target_parent.add_child(_title_quit_btn)
		_title_quit_btn.custom_minimum_size = Vector2(148.0 if is_wide else 200.0, 80.0)
		_title_quit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if is_wide else Control.SIZE_EXPAND_FILL
	if _workshop_card != null:
		if is_wide:
			_workshop_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_workshop_card.custom_minimum_size = Vector2(780.0, 0.0)
		else:
			_workshop_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_workshop_card.custom_minimum_size = Vector2.ZERO
	if _tap_hint_label != null:
		_tap_hint_label.text = "CLICK OR SPACE TO DROP" if is_desktop else "TAP TO DROP"
	if _chrono_keycap != null:
		_chrono_keycap.visible = is_desktop
	if _brace_keycap != null:
		_brace_keycap.visible = is_desktop


func _build_splash_overlay() -> void:
	## Pure OLED Black (#000000) Unified-Crest Splash Intro — zero launch text, exact same crest as project.godot!
	_splash_root = ColorRect.new()
	_splash_root.name = "SplashOverlay"
	_splash_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splash_root.color = Color(0.0, 0.0, 0.0, 1.0)
	_splash_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_splash_root.gui_input.connect(_on_splash_gui_input)
	_splash_root.visible = false
	add_child(_splash_root)

	# Stacked full-rect CenterContainers guarantee 100% mathematical dead-center alignment on every aspect ratio!
	var halo_center: CenterContainer = CenterContainer.new()
	halo_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	halo_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_root.add_child(halo_center)

	_splash_halo = TextureRect.new()
	_splash_halo.name = "SplashGoldenHalo"
	_splash_halo.texture = _make_radial_halo_texture(128)
	_splash_halo.custom_minimum_size = Vector2(440.0, 440.0)
	_splash_halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_splash_halo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_splash_halo.offset_transform_enabled = true
	_splash_halo.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	_splash_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo_center.add_child(_splash_halo)

	var emblem_center: CenterContainer = CenterContainer.new()
	emblem_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	emblem_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_root.add_child(emblem_center)

	_splash_emblem = TextureRect.new()
	_splash_emblem.name = "SplashEmblem"
	_splash_emblem.texture = ICON_EMBLEM
	_splash_emblem.custom_minimum_size = Vector2(300.0, 300.0)
	_splash_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_splash_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_splash_emblem.offset_transform_enabled = true
	_splash_emblem.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	_splash_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem_center.add_child(_splash_emblem)


static var _splash_halo_tex: ImageTexture


static func _make_radial_halo_texture(sz: int) -> ImageTexture:
	if _splash_halo_tex != null:
		return _splash_halo_tex
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz - 1) * 0.5
	for y: int in range(sz):
		for x: int in range(sz):
			var dx: float = (float(x) - half) / half
			var dy: float = (float(y) - half) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var falloff: float = pow(clampf(1.0 - r, 0.0, 1.0), 2.4) * 0.62
			img.set_pixel(x, y, Color(0.96, 0.76, 0.31, falloff))
	_splash_halo_tex = ImageTexture.create_from_image(img)
	return _splash_halo_tex


func _build_title_overlay(parent: Control) -> void:
	## 4-Zone Pro Mobile Hero Title Screen:
	##   1) Top: Bold BEST + SHARDS pill (26px) + 80x80 circular Settings button on top-right
	##   2) Upper-Center: Oversized bold SOLARIS SPIRE crest (zero tiny subtitle pill!)
	##   3) Center: Completely unobstructed live 3D orbiting spire
	##   4) Bottom Thumb Zone: Oversized 92px hero PLAY button above balanced MODES + WORKSHOP + 22px Jinsu J footer
	_title_overlay = VBoxContainer.new()
	_title_overlay.name = "TitleOverlay"
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_theme_constant_override("separation", 12)
	_title_overlay.visible = false
	parent.add_child(_title_overlay)

	# Zone 1: Top bar (BEST + SHARDS pill left, 80x80 circular Settings gear top-right)
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 14)
	_title_overlay.add_child(top_row)

	var status_pill: PanelContainer = _make_styled_panel(UiStyles.COL_NAVY_GLASS, Color(UiStyles.COL_GOLD.r, UiStyles.COL_GOLD.g, UiStyles.COL_GOLD.b, 0.72), 20, 18.0, 12.0)
	status_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(status_pill)

	var status_hbox: HBoxContainer = HBoxContainer.new()
	status_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_hbox.add_theme_constant_override("separation", 16)
	status_pill.add_child(status_hbox)

	var best_pair: HBoxContainer = HBoxContainer.new()
	best_pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	best_pair.add_theme_constant_override("separation", 8)
	status_hbox.add_child(best_pair)
	best_pair.add_child(_make_icon_rect(ICON_STAR, 26.0))
	_title_best_label = _make_label("BEST 0", 26, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_LEFT, &"extrabold", true)
	best_pair.add_child(_title_best_label)

	var sep: ColorRect = ColorRect.new()
	sep.custom_minimum_size = Vector2(2.0, 26.0)
	sep.color = Color(1.0, 0.92, 0.72, 0.35)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_hbox.add_child(sep)

	var shard_pair: HBoxContainer = HBoxContainer.new()
	shard_pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shard_pair.add_theme_constant_override("separation", 8)
	status_hbox.add_child(shard_pair)
	shard_pair.add_child(_make_icon_rect(ICON_SHARD, 26.0))
	_title_shards_label = _make_label("0", 26, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_LEFT, &"extrabold", true)
	shard_pair.add_child(_title_shards_label)

	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(top_spacer)

	_title_settings_btn = _make_circular_icon_button(ICON_GEAR, 80.0, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, "Open Settings and Credits", 34)
	_title_settings_btn.pressed.connect(_on_title_settings_pressed)
	top_row.add_child(_title_settings_btn)

	# Zone 2: Oversized bold SOLARIS SPIRE Title Crest (NO tiny subtitle clutter!)
	var crest_box: VBoxContainer = VBoxContainer.new()
	crest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest_box.alignment = BoxContainer.ALIGNMENT_CENTER
	crest_box.add_theme_constant_override("separation", 4)
	_title_overlay.add_child(crest_box)

	var crown_wrap: CenterContainer = CenterContainer.new()
	crown_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest_box.add_child(crown_wrap)
	crown_wrap.add_child(_make_icon_rect(ICON_CROWN, 44.0))

	_title_crest_label = _make_label("TOWER TO GALAXY", 52, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	_title_crest_label.add_theme_color_override("font_outline_color", Color(0.08, 0.10, 0.24, 0.96))
	_title_crest_label.add_theme_constant_override("outline_size", 11)
	_title_crest_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.16, 0.62))
	_title_crest_label.add_theme_constant_override("shadow_offset_y", 5)
	crest_box.add_child(_title_crest_label)

	# Zone 3: Completely unobstructed live orbiting 3D spire
	var open_center: Control = Control.new()
	open_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	open_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(open_center)

	# Zone 4: Bottom Thumb Zone (Oversized Hero PLAY + Balanced MODES / WORKSHOP + 22px Signature)
	var cta_center: CenterContainer = CenterContainer.new()
	cta_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(cta_center)

	_title_cta_col = VBoxContainer.new()
	_title_cta_col.custom_minimum_size = Vector2(540.0, 0.0)
	_title_cta_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_cta_col.add_theme_constant_override("separation", 16)
	cta_center.add_child(_title_cta_col)

	_title_play_btn = _make_beveled_action_button("PLAY", ICON_PLAY, UiStyles.COL_CORAL_BTN, UiStyles.COL_CORAL_LIP, 92.0, 36, UiStyles.COL_IVORY, &"extrabold", 34.0)
	_title_play_btn.accessibility_name = "Play Tower to Galaxy"
	_title_play_btn.pressed.connect(_on_title_play_pressed)
	_title_cta_col.add_child(_title_play_btn)

	_title_sub_row = HBoxContainer.new()
	_title_sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_sub_row.add_theme_constant_override("separation", 16)
	_title_cta_col.add_child(_title_sub_row)

	_title_modes_btn = _make_beveled_action_button("MODES", ICON_GRID, UiStyles.COL_TEAL_BTN, UiStyles.COL_TEAL_LIP, 80.0, 28, UiStyles.COL_IVORY, &"extrabold", 28.0)
	_title_modes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_modes_btn.accessibility_name = "Open Game Modes and Campaign"
	_title_modes_btn.pressed.connect(_on_title_modes_pressed)
	_title_sub_row.add_child(_title_modes_btn)

	_title_workshop_btn = _make_beveled_action_button("WORKSHOP", ICON_PALETTE, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 80.0, 28, UiStyles.COL_IVORY, &"extrabold", 28.0)
	_title_workshop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_workshop_btn.accessibility_name = "Open Workshop Palettes and Power-Ups"
	_title_workshop_btn.pressed.connect(_on_title_workshop_pressed)
	_title_sub_row.add_child(_title_workshop_btn)

	_title_quit_btn = _make_beveled_action_button("QUIT", ICON_BACK, UiStyles.COL_INDIGO_BTN, UiStyles.COL_INDIGO_LIP, 80.0, 26, UiStyles.COL_IVORY, &"extrabold", 26.0)
	_title_quit_btn.custom_minimum_size = Vector2(148.0, 80.0)
	_title_quit_btn.accessibility_name = "Quit to Desktop"
	_title_quit_btn.visible = is_desktop_platform()
	_title_quit_btn.pressed.connect(_on_quit_pressed)
	_title_sub_row.add_child(_title_quit_btn)

	var ver_str: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var sig_margin: MarginContainer = MarginContainer.new()
	sig_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sig_margin.add_theme_constant_override("margin_top", 10)
	sig_margin.add_theme_constant_override("margin_bottom", 4)
	_title_overlay.add_child(sig_margin)

	_title_signature_label = _make_label(
		"Created by Jinsu J  •  v%s" % ver_str,
		22,
		UiStyles.COL_IVORY,
		HORIZONTAL_ALIGNMENT_CENTER,
		&"semibold",
		false
	)
	_title_signature_label.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.18, 0.90))
	_title_signature_label.add_theme_constant_override("outline_size", 5)
	sig_margin.add_child(_title_signature_label)


func _build_modes_overlay(parent: Control) -> void:
	_modes_panel = ArcadeModesPanel.new()
	_modes_panel.name = "ArcadeModesPanel"
	_modes_panel.visible = false
	_modes_panel.campaign_selected.connect(_on_modes_campaign_selected)
	_modes_panel.mode_selected.connect(_on_arcade_mode_selected)
	_modes_panel.back_requested.connect(_on_modes_back)
	_modes_panel.settings_requested.connect(_on_modes_settings_pressed)
	parent.add_child(_modes_panel)


func _build_world_map_overlay(parent: Control) -> void:
	_world_map = WorldMapPanel.new()
	_world_map.name = "WorldMapPanel"
	_world_map.visible = false
	_world_map.level_selected.connect(_on_world_map_level_selected)
	_world_map.back_requested.connect(_on_world_map_back)
	_world_map.settings_requested.connect(_on_map_settings_pressed)
	parent.add_child(_world_map)


func _build_gameplay_hud(parent: Control) -> void:
	_gameplay_hud = VBoxContainer.new()
	_gameplay_hud.name = "HudVBox"
	_gameplay_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gameplay_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gameplay_hud.add_theme_constant_override("separation", 10)
	_gameplay_hud.visible = false
	parent.add_child(_gameplay_hud)

	# Top bar: [FL + Shards (26px+)]   [68px Score Crest + Blitz Timer + Streak + Wind]   [78px Circular Mute + Pause]
	_top_bar = HBoxContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_theme_constant_override("separation", 10)
	_gameplay_hud.add_child(_top_bar)

	# Left cluster
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.name = "LeftStats"
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 8)
	_top_bar.add_child(left_col)

	var stats_pill: PanelContainer = _make_styled_panel(UiStyles.COL_NAVY_GLASS, Color(UiStyles.COL_GOLD.r, UiStyles.COL_GOLD.g, UiStyles.COL_GOLD.b, 0.65), 16, 14.0, 8.0)
	stats_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stats_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(stats_pill)

	_floor_label = _make_label("FL 0", 26, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_LEFT, &"extrabold", true)
	stats_pill.add_child(_floor_label)

	_shards_pill = _make_styled_panel(UiStyles.COL_NAVY_GLASS, UiStyles.COL_GOLD, 16, 14.0, 8.0)
	_shards_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_shards_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shards_pill.offset_transform_enabled = true
	_shards_pill.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	left_col.add_child(_shards_pill)

	var shard_row: HBoxContainer = HBoxContainer.new()
	shard_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shard_row.add_theme_constant_override("separation", 8)
	_shards_pill.add_child(shard_row)
	shard_row.add_child(_make_icon_rect(ICON_SHARD, 24.0))
	_shards_label = _make_label("0", 26, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_LEFT, &"extrabold", true)
	shard_row.add_child(_shards_label)

	# Center cluster: 68px Tabular ExtraBold Score + Blitz 60s Countdown + Streak + Wind
	var center_col: VBoxContainer = VBoxContainer.new()
	center_col.name = "CenterScore"
	center_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.alignment = BoxContainer.ALIGNMENT_BEGIN
	center_col.add_theme_constant_override("separation", 8)
	_top_bar.add_child(center_col)

	var score_crest: PanelContainer = _make_styled_panel(
		Color(0.08, 0.10, 0.23, 0.90),
		UiStyles.COL_GOLD,
		22,
		24.0,
		6.0
	)
	score_crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	score_crest.custom_minimum_size = Vector2(180.0, 0.0)
	score_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_col.add_child(score_crest)

	_score_label = _make_label("0", 68, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	_score_label.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.16, 0.94))
	_score_label.add_theme_constant_override("outline_size", 6)
	_score_label.offset_transform_enabled = true
	_score_label.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	score_crest.add_child(_score_label)

	# Solar Blitz 60.0s Countdown Pill (Cached StyleBoxes -> zero 60Hz allocations!)
	_blitz_style_normal = UiStyles.make_panel(UiStyles.COL_GOLD_BTN, Color("#FFF4C8"), 16, 16.0, 6.0, 2, false)
	_blitz_style_low = UiStyles.make_panel(UiStyles.COL_CORAL_BTN, Color("#FFF4C8"), 16, 16.0, 6.0, 2, false)
	_blitz_low_state = 0
	_blitz_pill = PanelContainer.new()
	_blitz_pill.add_theme_stylebox_override("panel", _blitz_style_normal)
	_blitz_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_blitz_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blitz_pill.visible = false
	center_col.add_child(_blitz_pill)

	var blitz_row: HBoxContainer = HBoxContainer.new()
	blitz_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blitz_row.alignment = BoxContainer.ALIGNMENT_CENTER
	blitz_row.add_theme_constant_override("separation", 8)
	_blitz_pill.add_child(blitz_row)
	var bolt_ic: TextureRect = _make_icon_rect(ICON_BOLT, 24.0)
	bolt_ic.modulate = UiStyles.COL_DARK_TEXT
	blitz_row.add_child(bolt_ic)
	_blitz_label = _make_label("60.0s", 30, UiStyles.COL_DARK_TEXT, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	blitz_row.add_child(_blitz_label)

	_streak_pill = _make_styled_panel(UiStyles.COL_GOLD_BTN, Color("#FFF4C8"), 14, 16.0, 5.0, 2, false)
	_streak_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_streak_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_pill.visible = false
	center_col.add_child(_streak_pill)

	_streak_label = _make_label("PERFECT x2", 22, UiStyles.COL_DARK_TEXT, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	_streak_pill.add_child(_streak_label)

	_wind_pill = _make_styled_panel(Color(0.08, 0.16, 0.30, 0.90), Color("#7EE8FF"), 14, 14.0, 5.0, 2, false)
	_wind_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wind_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wind_pill.visible = false
	center_col.add_child(_wind_pill)

	var wind_row: HBoxContainer = HBoxContainer.new()
	wind_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wind_row.add_theme_constant_override("separation", 8)
	_wind_pill.add_child(wind_row)
	wind_row.add_child(_make_icon_rect(ICON_WIND, 22.0))
	_wind_label = _make_label("WIND 1.5", 22, Color("#B9F2FF"), HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	wind_row.add_child(_wind_label)

	# Right cluster: 78x78 Circular Beveled Audio & Pause buttons (14px gap!)
	var right_row: HBoxContainer = HBoxContainer.new()
	right_row.name = "RightControls"
	right_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_row.alignment = BoxContainer.ALIGNMENT_END
	right_row.add_theme_constant_override("separation", 14)
	_top_bar.add_child(right_row)

	_mute_btn = _make_circular_icon_button(ICON_SOUND_ON, 78.0, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, "Toggle Audio", 32)
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.button_down.connect(_on_hud_button_down)
	_mute_btn.pressed.connect(_on_mute_pressed)
	right_row.add_child(_mute_btn)

	_pause_btn = _make_circular_icon_button(ICON_PAUSE, 78.0, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, "Pause Game", 32)
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.button_down.connect(_on_hud_button_down)
	_pause_btn.pressed.connect(_on_pause_pressed)
	right_row.add_child(_pause_btn)

	# Middle row: Left-edge Slim Campaign Goal Progress Meter
	var mid_row: HBoxContainer = HBoxContainer.new()
	mid_row.name = "GameplayMidRow"
	mid_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gameplay_hud.add_child(mid_row)

	var goal_wrap: VBoxContainer = VBoxContainer.new()
	goal_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	goal_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_row.add_child(goal_wrap)

	_goal_meter_panel = _make_styled_panel(UiStyles.COL_NAVY_GLASS, UiStyles.COL_GOLD, 16, 10.0, 12.0, 2, false)
	_goal_meter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_meter_panel.visible = false
	goal_wrap.add_child(_goal_meter_panel)

	var g_vb: VBoxContainer = VBoxContainer.new()
	g_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	g_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g_vb.add_theme_constant_override("separation", 8)
	_goal_meter_panel.add_child(g_vb)

	g_vb.add_child(_make_icon_rect(ICON_CROWN, 24.0))
	_goal_floor_label = _make_label("0/6", 22, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	g_vb.add_child(_goal_floor_label)

	var bar_center: CenterContainer = CenterContainer.new()
	bar_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g_vb.add_child(bar_center)

	_goal_progress_bar = ProgressBar.new()
	_goal_progress_bar.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	_goal_progress_bar.show_percentage = false
	_goal_progress_bar.min_value = 0.0
	_goal_progress_bar.max_value = 10.0
	_goal_progress_bar.value = 0.0
	_goal_progress_bar.custom_minimum_size = Vector2(18.0, 180.0)
	_goal_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_progress_bar.add_theme_stylebox_override("background", UiStyles.make_progress_bg_style())
	_goal_progress_bar.add_theme_stylebox_override("fill", UiStyles.make_progress_fill_style(UiStyles.COL_GOLD))
	bar_center.add_child(_goal_progress_bar)

	var g_stars_row: HBoxContainer = HBoxContainer.new()
	g_stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	g_stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g_stars_row.add_theme_constant_override("separation", 3)
	g_vb.add_child(g_stars_row)
	_goal_star_icons.clear()
	for s_i: int in range(3):
		var si: TextureRect = _make_icon_rect(ICON_STAR_EMPTY, 18.0)
		si.modulate = Color(1.0, 0.98, 0.92, 0.88)
		g_stars_row.add_child(si)
		_goal_star_icons.append(si)

	var mid_spacer: Control = Control.new()
	mid_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_row.add_child(mid_spacer)

	# Lifted Floor 0 Tap Hint
	_tap_hint_holder = MarginContainer.new()
	_tap_hint_holder.name = "TapHintHolder"
	_tap_hint_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tap_hint_holder.add_theme_constant_override("margin_bottom", 24)
	_gameplay_hud.add_child(_tap_hint_holder)

	var hint_center: CenterContainer = CenterContainer.new()
	hint_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tap_hint_holder.add_child(hint_center)

	_tap_hint_pill = _make_styled_panel(Color(0.08, 0.10, 0.24, 0.86), UiStyles.COL_GOLD, 22, 26.0, 12.0)
	_tap_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tap_hint_pill.offset_transform_enabled = true
	_tap_hint_pill.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	hint_center.add_child(_tap_hint_pill)

	_tap_hint_label = _make_label(
		"CLICK OR SPACE TO DROP" if is_desktop_platform() else "TAP TO DROP",
		24,
		UiStyles.COL_IVORY,
		HORIZONTAL_ALIGNMENT_CENTER,
		&"extrabold",
		false
	)
	_tap_hint_pill.add_child(_tap_hint_label)

	# Outer Lower-Left (Hourglass) & Outer Lower-Right (Shield) 88x88 Floating Circular Power-Up Buttons!
	var pu_margin: MarginContainer = MarginContainer.new()
	pu_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pu_margin.add_theme_constant_override("margin_bottom", 18)
	_gameplay_hud.add_child(pu_margin)

	_powerup_bottom_row = HBoxContainer.new()
	_powerup_bottom_row.name = "PowerupBottomRow"
	_powerup_bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pu_margin.add_child(_powerup_bottom_row)

	# Lower-Left: 88x88 Circular Hourglass (Chrono Calm) + Smooth Radial Arc Countdown Ring + Desktop [Q] Keycap
	var chrono_res: Dictionary = _make_floating_powerup_circle(
		ICON_HOURGLASS,
		UiStyles.COL_TEAL_BTN,
		UiStyles.COL_TEAL_LIP,
		"Activate Slow-Mo",
		true,
		"Q"
	)
	_chrono_wrap = chrono_res["wrap"] as Control
	_chrono_btn = chrono_res["btn"] as Button
	_chrono_btn.focus_mode = Control.FOCUS_NONE
	_chrono_arc = chrono_res["arc"] as ChronoArcRing
	_chrono_badge_lbl = chrono_res["badge"] as Label
	_chrono_keycap = chrono_res["keycap"] as PanelContainer
	_chrono_btn.button_down.connect(_on_hud_button_down)
	_chrono_btn.pressed.connect(_on_chrono_btn_pressed)
	_chrono_wrap.visible = false
	_powerup_bottom_row.add_child(_chrono_wrap)

	var pu_spacer: Control = Control.new()
	pu_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pu_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_powerup_bottom_row.add_child(pu_spacer)

	# Lower-Right: 88x88 Circular Shield (Golden Brace — deep navy icon on gold for 10.18:1 WCAG contrast!) + Desktop [E] Keycap
	var brace_res: Dictionary = _make_floating_powerup_circle(
		ICON_SHIELD,
		UiStyles.COL_GOLD_BTN,
		UiStyles.COL_GOLD_LIP,
		"Activate Golden Brace",
		false,
		"E"
	)
	_brace_wrap = brace_res["wrap"] as Control
	_brace_btn = brace_res["btn"] as Button
	_brace_btn.focus_mode = Control.FOCUS_NONE
	_brace_badge_lbl = brace_res["badge"] as Label
	_brace_keycap = brace_res["keycap"] as PanelContainer
	_brace_btn.button_down.connect(_on_hud_button_down)
	_brace_btn.pressed.connect(_on_brace_btn_pressed)
	_brace_wrap.visible = false
	_powerup_bottom_row.add_child(_brace_wrap)


func _make_floating_powerup_circle(
	icon_tex: Texture2D,
	bg: Color,
	lip: Color,
	a11y_name: String,
	with_radial_arc: bool,
	keycap_text: String = ""
) -> Dictionary:
	var wrap: Control = Control.new()
	wrap.custom_minimum_size = Vector2(102.0, 102.0)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var btn: Button = _make_circular_icon_button(icon_tex, 88.0, bg, lip, a11y_name, 46)
	btn.position = Vector2(7.0, 7.0)
	wrap.add_child(btn)

	var arc: ChronoArcRing = null
	if with_radial_arc:
		arc = ChronoArcRing.new()
		arc.name = "ChronoRadialArc"
		arc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wrap.add_child(arc)

	# Bold Circular Corner Count Badge (38x38px, 22px ExtraBold tabular)
	var badge: PanelContainer = PanelContainer.new()
	badge.custom_minimum_size = Vector2(38.0, 38.0)
	badge.position = Vector2(62.0, 0.0)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override(
		"panel",
		UiStyles.make_panel(UiStyles.COL_NAVY_CARD, UiStyles.COL_GOLD, 19, 4.0, 2.0, 2, false)
	)
	var badge_lbl: Label = _make_label("0", 22, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(badge_lbl)
	wrap.add_child(badge)

	# Desktop Keycap Badge ([Q] / [E], >= 22px font floor, hidden on mobile!)
	var keycap: PanelContainer = null
	if keycap_text != "":
		keycap = PanelContainer.new()
		keycap.custom_minimum_size = Vector2(38.0, 34.0)
		keycap.position = Vector2(0.0, 66.0)
		keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		keycap.visible = is_desktop_platform()
		keycap.add_theme_stylebox_override(
			"panel",
			UiStyles.make_panel(Color(0.07, 0.09, 0.22, 0.94), UiStyles.COL_GOLD, 10, 6.0, 2.0, 2, false)
		)
		var kc_lbl: Label = _make_label(keycap_text, 22, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
		kc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		keycap.add_child(kc_lbl)
		wrap.add_child(keycap)

	return {"wrap": wrap, "btn": btn, "arc": arc, "badge": badge_lbl, "keycap": keycap}


func _build_workshop_overlay(parent: Control) -> void:
	## Docked cleanly in lower half so the live 3D spire stays bright and visible above!
	_workshop_overlay = VBoxContainer.new()
	_workshop_overlay.name = "WorkshopOverlay"
	_workshop_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_workshop_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_workshop_overlay.visible = false
	parent.add_child(_workshop_overlay)

	var top_preview_window: Control = Control.new()
	top_preview_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_preview_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_workshop_overlay.add_child(top_preview_window)

	_workshop_card = _make_styled_panel(UiStyles.COL_NAVY_CARD, UiStyles.COL_GOLD, 26, 20.0, 18.0)
	_workshop_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_workshop_overlay.add_child(_workshop_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_workshop_card.add_child(vb)

	# Header: 78x78 Circular Back + 36px WORKSHOP + Shards Pill
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	vb.add_child(header)

	_workshop_back_btn = _make_circular_icon_button(ICON_BACK, 78.0, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, "Close Workshop", 30)
	_workshop_back_btn.pressed.connect(_on_workshop_back_pressed)
	header.add_child(_workshop_back_btn)

	var ws_title: Label = _make_label("WORKSHOP", 36, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	ws_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ws_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(ws_title)

	var ws_shard_pill: PanelContainer = _make_styled_panel(UiStyles.COL_NAVY_TILE, UiStyles.COL_GOLD, 16, 14.0, 10.0, 2, false)
	ws_shard_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ws_s_row: HBoxContainer = HBoxContainer.new()
	ws_s_row.add_theme_constant_override("separation", 8)
	ws_shard_pill.add_child(ws_s_row)
	ws_s_row.add_child(_make_icon_rect(ICON_SHARD, 24.0))
	_ws_shards_label = _make_label("0", 26, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_LEFT, &"extrabold", true)
	ws_s_row.add_child(_ws_shards_label)
	header.add_child(ws_shard_pill)

	_workshop_settings_btn = _make_circular_icon_button(ICON_GEAR, 78.0, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, "Open Settings from Workshop", 32)
	_workshop_settings_btn.pressed.connect(_on_workshop_settings_pressed)
	header.add_child(_workshop_settings_btn)

	# Tabs (78px tall, 16px separation)
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 16)
	vb.add_child(tab_row)

	_ws_tab_palettes_btn = _make_beveled_action_button("PALETTES", ICON_PALETTE, UiStyles.COL_CORAL_BTN, UiStyles.COL_CORAL_LIP, 78.0, 26, UiStyles.COL_IVORY, &"extrabold", 26.0)
	_ws_tab_palettes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ws_tab_palettes_btn.pressed.connect(_on_ws_tab_selected.bind(&"palettes"))
	tab_row.add_child(_ws_tab_palettes_btn)

	_ws_tab_powerups_btn = _make_beveled_action_button("POWER-UPS", ICON_BOLT, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0, 26, UiStyles.COL_IVORY, &"extrabold", 26.0)
	_ws_tab_powerups_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ws_tab_powerups_btn.pressed.connect(_on_ws_tab_selected.bind(&"powerups"))
	tab_row.add_child(_ws_tab_powerups_btn)

	# Palettes Row: 3 large side-by-side visual swatch cards!
	_workshop_palette_row = HBoxContainer.new()
	_workshop_palette_row.add_theme_constant_override("separation", 14)
	vb.add_child(_workshop_palette_row)

	# Power-Ups Row: 2 large side-by-side visual cards (Zero sentences!)
	_workshop_powerup_row = HBoxContainer.new()
	_workshop_powerup_row.add_theme_constant_override("separation", 16)
	_workshop_powerup_row.visible = false
	vb.add_child(_workshop_powerup_row)


func _apply_workshop_tab() -> void:
	var is_pal: bool = (_workshop_tab == &"palettes")
	if _workshop_palette_row != null:
		_workshop_palette_row.visible = is_pal
	if _workshop_powerup_row != null:
		_workshop_powerup_row.visible = not is_pal
	if _ws_tab_palettes_btn != null:
		UiStyles.apply_bevel_button(
			_ws_tab_palettes_btn,
			UiStyles.COL_CORAL_BTN if is_pal else UiStyles.COL_INDIGO_BTN,
			UiStyles.COL_CORAL_LIP if is_pal else UiStyles.COL_INDIGO_LIP,
			16, 12.0, 8.0
		)
	if _ws_tab_powerups_btn != null:
		UiStyles.apply_bevel_button(
			_ws_tab_powerups_btn,
			UiStyles.COL_TEAL_BTN if not is_pal else UiStyles.COL_INDIGO_BTN,
			UiStyles.COL_TEAL_LIP if not is_pal else UiStyles.COL_INDIGO_LIP,
			16, 12.0, 8.0
		)


func _rebuild_powerup_shop() -> void:
	if _workshop_powerup_row == null:
		return
	for c: Node in _workshop_powerup_row.get_children():
		_workshop_powerup_row.remove_child(c)
		c.queue_free()

	var items: Array[Dictionary] = [
		{
			"id": &"chrono_calm", "title": "SLOW-MO", "tag": "-50% • 4s",
			"cost": SaveManager.COST_CHRONO_CALM, "icon": ICON_HOURGLASS,
			"frame_bg": UiStyles.COL_TEAL_BTN, "border": Color("#5EE6DF"),
		},
		{
			"id": &"golden_brace", "title": "BRACE", "tag": "LOCK 3",
			"cost": SaveManager.COST_GOLDEN_BRACE, "icon": ICON_SHIELD,
			"frame_bg": UiStyles.COL_GOLD_BTN, "border": UiStyles.COL_GOLD,
		},
	]

	var shards: int = SaveManager.sun_shards if SaveManager != null else 0
	for item: Dictionary in items:
		var pid: StringName = item["id"] as StringName
		var owned: int = SaveManager.get_powerup_count(pid) if SaveManager != null else 0
		var cost: int = int(item["cost"])
		var can_buy: bool = (shards >= cost and owned < SaveManager.MAX_POWERUP_CHARGES)
		var border_col: Color = item["border"] as Color

		var card: PanelContainer = _make_styled_panel(UiStyles.COL_NAVY_TILE, border_col, 22, 16.0, 16.0, 2, false)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_workshop_powerup_row.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 10)
		card.add_child(vb)

		# Framed Icon + Circular Corner Owned Badge (x3)
		var icon_center: CenterContainer = CenterContainer.new()
		vb.add_child(icon_center)

		var icon_box: Control = Control.new()
		icon_box.custom_minimum_size = Vector2(108.0, 96.0)
		icon_center.add_child(icon_box)

		var frame: PanelContainer = _make_styled_panel(item["frame_bg"] as Color, Color(1.0, 1.0, 1.0, 0.30), 24, 16.0, 16.0, 2, false)
		frame.position = Vector2(10.0, 6.0)
		frame.add_child(_make_icon_rect(item["icon"] as Texture2D, 52.0))
		icon_box.add_child(frame)

		var own_badge: PanelContainer = _make_styled_panel(UiStyles.COL_NAVY_CARD, UiStyles.COL_GOLD, 16, 10.0, 3.0, 2, false)
		own_badge.position = Vector2(64.0, 0.0)
		own_badge.add_child(_make_label("x%d" % owned, 22, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true))
		icon_box.add_child(own_badge)

		# Short Title (30px ExtraBold) + Compact Tag (22px Bold)
		vb.add_child(_make_label(str(item["title"]), 30, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false))
		vb.add_child(_make_label(str(item["tag"]), 22, UiStyles.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, &"semibold", false))

		# High-contrast Gold Buy Button (#161B33 deep-navy text & shard icon on #F5C14E gold -> 10.18:1 WCAG!)
		var buy_txt: String = "MAX" if owned >= SaveManager.MAX_POWERUP_CHARGES else "%d" % cost
		var buy_btn: Button = _make_beveled_action_button(
			buy_txt,
			ICON_SHARD if owned < SaveManager.MAX_POWERUP_CHARGES else null,
			UiStyles.COL_GOLD_BTN if can_buy else UiStyles.COL_SLATE_OFF,
			UiStyles.COL_GOLD_LIP if can_buy else UiStyles.COL_SLATE_LIP,
			78.0,
			28,
			UiStyles.COL_DARK_TEXT if can_buy else UiStyles.COL_MUTED,
			&"extrabold",
			26.0,
			can_buy
		)
		buy_btn.disabled = not can_buy
		buy_btn.pressed.connect(_on_buy_powerup_pressed.bind(pid))
		vb.add_child(buy_btn)


func _build_settings_overlay(parent: Control) -> void:
	_settings_overlay = CenterContainer.new()
	_settings_overlay.name = "SettingsOverlay"
	_settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_overlay.visible = false
	parent.add_child(_settings_overlay)

	_settings_card = _make_styled_panel(UiStyles.COL_NAVY_CARD, UiStyles.COL_GOLD, 26, 22.0, 20.0)
	_settings_card.custom_minimum_size = Vector2(648.0, 0.0)
	_settings_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_overlay.add_child(_settings_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_settings_card.add_child(vb)

	var header: HBoxContainer = HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 12)
	vb.add_child(header)
	header.add_child(_make_icon_rect(ICON_GEAR, 34.0))
	header.add_child(_make_label("SETTINGS", 36, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false))

	# 2-Tab Selector: GAME | DISPLAY & AUDIO (identical Teal + subtle Gold rim active accent!)
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 14)
	vb.add_child(tab_row)

	_settings_tab_game_btn = _make_beveled_action_button("GAME", ICON_PLAY, UiStyles.COL_TEAL_BTN, UiStyles.COL_GOLD, 78.0, 24, UiStyles.COL_IVORY, &"extrabold", 24.0)
	_settings_tab_game_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_tab_game_btn.accessibility_name = "Game Settings Tab"
	_settings_tab_game_btn.pressed.connect(_on_settings_tab_selected.bind(&"game"))
	tab_row.add_child(_settings_tab_game_btn)

	_settings_tab_display_btn = _make_beveled_action_button("DISPLAY & AUDIO", ICON_SOUND_ON, UiStyles.COL_INDIGO_BTN, UiStyles.COL_INDIGO_LIP, 78.0, 22, UiStyles.COL_IVORY, &"extrabold", 24.0)
	_settings_tab_display_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_tab_display_btn.accessibility_name = "Display and Audio Settings Tab"
	_settings_tab_display_btn.pressed.connect(_on_settings_tab_selected.bind(&"display"))
	tab_row.add_child(_settings_tab_display_btn)

	# Fixed-min-height body holder guarantees ZERO vertical height jump when switching tabs!
	_settings_body_holder = MarginContainer.new()
	_settings_body_holder.name = "SettingsTabBodyHolder"
	_settings_body_holder.custom_minimum_size = Vector2(0.0, 318.0)
	_settings_body_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_settings_body_holder)

	# === TAB 1: GAME ===
	_settings_game_box = VBoxContainer.new()
	_settings_game_box.name = "SettingsGameTab"
	_settings_game_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_settings_game_box.add_theme_constant_override("separation", 14)
	_settings_body_holder.add_child(_settings_game_box)

	var game_row1: HBoxContainer = HBoxContainer.new()
	game_row1.add_theme_constant_override("separation", 12)
	_settings_game_box.add_child(game_row1)

	_settings_cam_btn = _make_beveled_action_button("CAM: CLASSIC", ICON_GRID, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0, 22, UiStyles.COL_IVORY, &"extrabold", 22.0)
	_settings_cam_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_cam_btn.accessibility_name = "Camera Distance Mode"
	_settings_cam_btn.pressed.connect(_on_camera_distance_toggled)
	game_row1.add_child(_settings_cam_btn)

	_settings_guide_btn = _make_beveled_action_button("GUIDE: ON", ICON_STAR, UiStyles.COL_TEAL_BTN, UiStyles.COL_TEAL_LIP, 78.0, 22, UiStyles.COL_IVORY, &"extrabold", 22.0)
	_settings_guide_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_guide_btn.accessibility_name = "Toggle Drop Alignment Shadow"
	_settings_guide_btn.pressed.connect(_on_drop_guide_toggled)
	game_row1.add_child(_settings_guide_btn)

	var game_row2: HBoxContainer = HBoxContainer.new()
	game_row2.add_theme_constant_override("separation", 12)
	_settings_game_box.add_child(game_row2)

	_settings_motion_btn = _make_beveled_action_button("MOTION: FULL", ICON_SHIELD, UiStyles.COL_INDIGO_BTN, UiStyles.COL_INDIGO_LIP, 78.0, 22, UiStyles.COL_IVORY, &"extrabold", 22.0)
	_settings_motion_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_motion_btn.accessibility_name = "Toggle Reduced Motion"
	_settings_motion_btn.pressed.connect(_on_reduced_motion_toggled)
	game_row2.add_child(_settings_motion_btn)

	_settings_haptics_tile = _make_beveled_action_button("HAPTICS: ON", ICON_VIBRATE, UiStyles.COL_TEAL_BTN, UiStyles.COL_TEAL_LIP, 78.0, 22, UiStyles.COL_IVORY, &"extrabold", 24.0)
	_settings_haptics_tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_haptics_tile.accessibility_name = "Toggle Haptic Vibration"
	_settings_haptics_tile.visible = not is_desktop_platform()
	_settings_haptics_tile.pressed.connect(_on_haptics_toggled)
	game_row2.add_child(_settings_haptics_tile)

	# Compact Desktop Controls Reference lives cleanly inside GAME tab (Desktop only, >= 22px font floor!)
	_settings_controls_panel = _make_styled_panel(UiStyles.COL_NAVY_TILE, Color(1.0, 0.94, 0.82, 0.28), 16, 16.0, 12.0, 1, false)
	_settings_controls_panel.name = "DesktopControlsPanel"
	_settings_controls_panel.visible = is_desktop_platform()
	_settings_game_box.add_child(_settings_controls_panel)
	var ctrl_lbl: Label = _make_label(
		"SPACE/CLICK Drop • Q/E Powers • C Continue\nR Retry • ESC Pause • F11 Fullscreen",
		22,
		UiStyles.COL_IVORY,
		HORIZONTAL_ALIGNMENT_CENTER,
		&"semibold",
		false
	)
	_settings_controls_panel.add_child(ctrl_lbl)

	# === TAB 2: DISPLAY & AUDIO ===
	_settings_display_box = VBoxContainer.new()
	_settings_display_box.name = "SettingsDisplayTab"
	_settings_display_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_settings_display_box.add_theme_constant_override("separation", 12)
	_settings_display_box.visible = false
	_settings_body_holder.add_child(_settings_display_box)

	# Music Volume Row (one-tap mute + 0-100% slider + % readout; disk save strictly on drag_ended!)
	var mus_res: Dictionary = _make_volume_slider_row("MUSIC", ICON_MUSIC, "Toggle Music Mute", "Music Volume")
	_settings_display_box.add_child(mus_res["row"] as Control)
	_settings_music_tile = mus_res["mute_btn"] as Button
	_settings_music_slider = mus_res["slider"] as HSlider
	_settings_music_pct_lbl = mus_res["pct"] as Label
	_settings_music_tile.pressed.connect(_on_music_toggled)
	_settings_music_slider.value_changed.connect(_on_music_slider_changed)
	_settings_music_slider.drag_ended.connect(_on_volume_slider_drag_ended)

	# SFX Volume Row (one-tap mute + 0-100% slider + % readout; disk save strictly on drag_ended!)
	var sfx_res: Dictionary = _make_volume_slider_row("SFX", ICON_SOUND_ON, "Toggle SFX Mute", "SFX Volume")
	_settings_display_box.add_child(sfx_res["row"] as Control)
	_settings_sfx_tile = sfx_res["mute_btn"] as Button
	_settings_sfx_slider = sfx_res["slider"] as HSlider
	_settings_sfx_pct_lbl = sfx_res["pct"] as Label
	_settings_sfx_tile.pressed.connect(_on_sfx_toggled)
	_settings_sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	_settings_sfx_slider.drag_ended.connect(_on_volume_slider_drag_ended)

	# Mobile-Only Performance / FPS Cap Cycle
	_settings_perf_btn = _make_beveled_action_button("BALANCED 60 FPS", ICON_BOLT, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0, 22, UiStyles.COL_IVORY, &"extrabold", 24.0)
	_settings_perf_btn.accessibility_name = "Cycle Mobile Performance Profile"
	_settings_perf_btn.visible = not is_desktop_platform()
	_settings_perf_btn.pressed.connect(_on_mobile_perf_cycled)
	_settings_display_box.add_child(_settings_perf_btn)

	# Desktop-Only Display Mode + V-Sync + Quality Row (extra width ratio for WINDOWED/FULLSCREEN!)
	var desk_row: HBoxContainer = HBoxContainer.new()
	desk_row.add_theme_constant_override("separation", 10)
	desk_row.visible = is_desktop_platform()
	_settings_display_box.add_child(desk_row)

	_settings_display_tile = _make_beveled_action_button("WINDOWED", ICON_GRID, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0, 22, UiStyles.COL_IVORY, &"extrabold", 22.0)
	_settings_display_tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_display_tile.size_flags_stretch_ratio = 1.32
	_settings_display_tile.accessibility_name = "Toggle Display Mode"
	_settings_display_tile.pressed.connect(_on_display_mode_toggled)
	desk_row.add_child(_settings_display_tile)

	_settings_vsync_btn = _make_beveled_action_button("V-SYNC: ON", null, UiStyles.COL_TEAL_BTN, UiStyles.COL_TEAL_LIP, 78.0, 22, UiStyles.COL_IVORY, &"extrabold", 20.0)
	_settings_vsync_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_vsync_btn.accessibility_name = "Toggle V-Sync"
	_settings_vsync_btn.pressed.connect(_on_desktop_vsync_toggled)
	desk_row.add_child(_settings_vsync_btn)

	_settings_quality_btn = _make_beveled_action_button("QUAL: HIGH", null, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0, 22, UiStyles.COL_IVORY, &"extrabold", 20.0)
	_settings_quality_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_quality_btn.accessibility_name = "Cycle Desktop Graphics Quality"
	_settings_quality_btn.pressed.connect(_on_desktop_quality_cycled)
	desk_row.add_child(_settings_quality_btn)

	# Pure Jinsu J Studio Credit Panel (zero third-party noise!)
	var credits_panel: PanelContainer = _make_styled_panel(UiStyles.COL_NAVY_TILE, Color(UiStyles.COL_GOLD.r, UiStyles.COL_GOLD.g, UiStyles.COL_GOLD.b, 0.56), 18, 18.0, 14.0, 2, false)
	vb.add_child(credits_panel)

	var ver_str: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var credit_vb: VBoxContainer = VBoxContainer.new()
	credit_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	credit_vb.add_theme_constant_override("separation", 4)
	credits_panel.add_child(credit_vb)

	_settings_brand_title_label = _make_label("Created & Designed by Jinsu J", 24, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	credit_vb.add_child(_settings_brand_title_label)

	_settings_credits_label = _make_label(
		"Tower to Galaxy • v%s" % ver_str,
		22,
		UiStyles.COL_IVORY,
		HORIZONTAL_ALIGNMENT_CENTER,
		&"semibold",
		false
	)
	credit_vb.add_child(_settings_credits_label)

	_settings_back_btn = _make_beveled_action_button("BACK", ICON_BACK, UiStyles.COL_CORAL_BTN, UiStyles.COL_CORAL_LIP, 80.0, 28, UiStyles.COL_IVORY, &"extrabold", 28.0)
	_settings_back_btn.accessibility_name = "Close Settings"
	_settings_back_btn.button_down.connect(_on_hud_button_down)
	_settings_back_btn.pressed.connect(_on_settings_back_pressed)
	vb.add_child(_settings_back_btn)


func _make_volume_slider_row(title: String, icon_tex: Texture2D, mute_a11y: String, slider_a11y: String) -> Dictionary:
	var panel: PanelContainer = _make_styled_panel(UiStyles.COL_NAVY_TILE, Color(1.0, 0.94, 0.82, 0.24), 18, 12.0, 10.0, 1, false)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)

	var mute_btn: Button = _make_circular_icon_button(icon_tex, 78.0, UiStyles.COL_TEAL_BTN, UiStyles.COL_TEAL_LIP, mute_a11y, 32)
	row.add_child(mute_btn)

	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)

	var top_r: HBoxContainer = HBoxContainer.new()
	col.add_child(top_r)
	var title_lbl: Label = _make_label(title, 22, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_LEFT, &"extrabold", false)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(title_lbl)
	var pct_lbl: Label = _make_label("100%", 22, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT, &"extrabold", true)
	top_r.add_child(pct_lbl)

	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.value = 100.0
	slider.custom_minimum_size = Vector2(220.0, 48.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.accessibility_name = slider_a11y
	var track_bg: StyleBoxFlat = StyleBoxFlat.new()
	track_bg.bg_color = Color(0.06, 0.08, 0.18, 0.92)
	track_bg.set_corner_radius_all(8)
	track_bg.content_margin_top = 8.0
	track_bg.content_margin_bottom = 8.0
	var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
	fill_sb.bg_color = UiStyles.COL_GOLD
	fill_sb.set_corner_radius_all(8)
	fill_sb.content_margin_top = 8.0
	fill_sb.content_margin_bottom = 8.0
	slider.add_theme_stylebox_override("slider", track_bg)
	slider.add_theme_stylebox_override("grabber_area", fill_sb)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_sb)
	col.add_child(slider)

	return {"row": panel, "mute_btn": mute_btn, "slider": slider, "pct": pct_lbl}


func _apply_settings_tab() -> void:
	var is_game: bool = (_settings_tab == &"game")
	if _settings_game_box != null:
		_settings_game_box.visible = is_game
	if _settings_display_box != null:
		_settings_display_box.visible = not is_game
	# Identical active accent (Teal + Gold rim) for BOTH Settings tabs; reserve Coral strictly for primary/exit CTAs!
	if _settings_tab_game_btn != null:
		UiStyles.apply_bevel_button(
			_settings_tab_game_btn,
			UiStyles.COL_TEAL_BTN if is_game else UiStyles.COL_INDIGO_BTN,
			UiStyles.COL_GOLD if is_game else UiStyles.COL_INDIGO_LIP,
			18, 16.0, 8.0
		)
	if _settings_tab_display_btn != null:
		UiStyles.apply_bevel_button(
			_settings_tab_display_btn,
			UiStyles.COL_TEAL_BTN if not is_game else UiStyles.COL_INDIGO_BTN,
			UiStyles.COL_GOLD if not is_game else UiStyles.COL_INDIGO_LIP,
			18, 16.0, 8.0
		)


func _build_pause_overlay(parent: Control) -> void:
	_pause_overlay = CenterContainer.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.visible = false
	parent.add_child(_pause_overlay)

	_pause_card = _make_styled_panel(UiStyles.COL_NAVY_CARD, UiStyles.COL_GOLD, 26, 24.0, 24.0)
	_pause_card.custom_minimum_size = Vector2(600.0, 0.0)
	_pause_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.add_child(_pause_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	_pause_card.add_child(vb)

	vb.add_child(_make_label("PAUSED", 40, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false))

	var tiles_row: HBoxContainer = HBoxContainer.new()
	tiles_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tiles_row.add_theme_constant_override("separation", 14)
	vb.add_child(tiles_row)

	_pause_sfx_tile = _make_toggle_tile("SFX", ICON_SOUND_ON, "Toggle Sound Effects")
	_pause_sfx_tile.pressed.connect(_on_sfx_toggled)
	tiles_row.add_child(_pause_sfx_tile)

	_pause_music_tile = _make_toggle_tile("MUSIC", ICON_MUSIC, "Toggle Sky Ambience")
	_pause_music_tile.pressed.connect(_on_music_toggled)
	tiles_row.add_child(_pause_music_tile)

	_pause_haptics_tile = _make_toggle_tile("HAPTICS", ICON_VIBRATE, "Toggle Haptics")
	_pause_haptics_tile.visible = not is_desktop_platform()
	_pause_haptics_tile.pressed.connect(_on_haptics_toggled)
	tiles_row.add_child(_pause_haptics_tile)

	_pause_display_tile = _make_toggle_tile("WINDOWED", ICON_GRID, "Toggle Display Mode")
	_pause_display_tile.size_flags_stretch_ratio = 1.18
	_pause_display_tile.visible = is_desktop_platform()
	_pause_display_tile.pressed.connect(_on_display_mode_toggled)
	tiles_row.add_child(_pause_display_tile)

	_pause_resume_btn = _make_beveled_action_button("RESUME", ICON_PLAY, UiStyles.COL_CORAL_BTN, UiStyles.COL_CORAL_LIP, 86.0, 32, UiStyles.COL_IVORY, &"extrabold", 30.0)
	_pause_resume_btn.pressed.connect(_on_resume_pressed)
	vb.add_child(_pause_resume_btn)

	# Balanced 2-column [WORKSHOP] | [SETTINGS] row right above [RESTART] | [MODES]
	var mid_row: HBoxContainer = HBoxContainer.new()
	mid_row.add_theme_constant_override("separation", 16)
	vb.add_child(mid_row)

	_pause_workshop_btn = _make_beveled_action_button("WORKSHOP", ICON_PALETTE, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0, 26, UiStyles.COL_IVORY, &"extrabold", 26.0)
	_pause_workshop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_workshop_btn.accessibility_name = "Open Workshop from Pause"
	_pause_workshop_btn.pressed.connect(_on_pause_workshop_pressed)
	mid_row.add_child(_pause_workshop_btn)

	_pause_settings_btn = _make_beveled_action_button("SETTINGS", ICON_GEAR, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0, 26, UiStyles.COL_IVORY, &"extrabold", 26.0)
	_pause_settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_settings_btn.accessibility_name = "Open Settings from Pause"
	_pause_settings_btn.button_down.connect(_on_hud_button_down)
	_pause_settings_btn.pressed.connect(_on_pause_settings_pressed)
	mid_row.add_child(_pause_settings_btn)

	var lower_row: HBoxContainer = HBoxContainer.new()
	lower_row.add_theme_constant_override("separation", 16)
	vb.add_child(lower_row)

	_pause_restart_btn = _make_beveled_action_button("RESTART", ICON_RESTART, UiStyles.COL_TEAL_BTN, UiStyles.COL_TEAL_LIP, 78.0, 26, UiStyles.COL_IVORY, &"extrabold", 26.0)
	_pause_restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_restart_btn.pressed.connect(_on_retry_pressed)
	lower_row.add_child(_pause_restart_btn)

	_pause_home_btn = _make_beveled_action_button("MODES", ICON_GRID, UiStyles.COL_INDIGO_BTN, UiStyles.COL_INDIGO_LIP, 78.0, 26, UiStyles.COL_IVORY, &"extrabold", 24.0)
	_pause_home_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_home_btn.pressed.connect(_on_home_pressed)
	lower_row.add_child(_pause_home_btn)

	_pause_quit_btn = _make_beveled_action_button("QUIT TO DESKTOP", ICON_BACK, UiStyles.COL_INDIGO_BTN, UiStyles.COL_INDIGO_LIP, 78.0, 26, UiStyles.COL_IVORY, &"extrabold", 26.0)
	_pause_quit_btn.accessibility_name = "Quit to Desktop"
	_pause_quit_btn.visible = is_desktop_platform()
	_pause_quit_btn.pressed.connect(_on_quit_pressed)
	vb.add_child(_pause_quit_btn)


func _build_gameover_overlay(parent: Control) -> void:
	_gameover_overlay = CenterContainer.new()
	_gameover_overlay.name = "GameOverOverlay"
	_gameover_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_gameover_overlay.visible = false
	parent.add_child(_gameover_overlay)

	_gameover_card = _make_styled_panel(UiStyles.COL_NAVY_CARD, UiStyles.COL_GOLD, 26, 22.0, 22.0)
	_gameover_card.custom_minimum_size = Vector2(600.0, 0.0)
	_gameover_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_gameover_overlay.add_child(_gameover_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_gameover_card.add_child(vb)

	var header: HBoxContainer = HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 12)
	vb.add_child(header)
	header.add_child(_make_icon_rect(ICON_CROWN, 34.0))
	_go_header_label = _make_label("RUN COMPLETE", 38, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	header.add_child(_go_header_label)

	_go_new_best_badge = _make_styled_panel(UiStyles.COL_GOLD_BTN, Color("#FFF4C8"), 16, 18.0, 6.0, 2, false)
	_go_new_best_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_go_new_best_badge.visible = false
	var nb_row: HBoxContainer = HBoxContainer.new()
	nb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nb_row.add_theme_constant_override("separation", 8)
	_go_new_best_badge.add_child(nb_row)
	var nb_star_l: TextureRect = _make_icon_rect(ICON_STAR, 22.0)
	nb_star_l.modulate = UiStyles.COL_DARK_TEXT
	nb_row.add_child(nb_star_l)
	nb_row.add_child(_make_label("NEW BEST!", 22, UiStyles.COL_DARK_TEXT, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false))
	var nb_star_r: TextureRect = _make_icon_rect(ICON_STAR, 22.0)
	nb_star_r.modulate = UiStyles.COL_DARK_TEXT
	nb_row.add_child(nb_star_r)
	vb.add_child(_go_new_best_badge)

	var stats_grid: GridContainer = GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 14)
	stats_grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(stats_grid)

	_go_score_value = _add_stat_tile(stats_grid, "SCORE", "0", UiStyles.COL_GOLD, null)
	_go_floors_value = _add_stat_tile(stats_grid, "FLOORS", "0", UiStyles.COL_IVORY, null)
	_go_streak_value = _add_stat_tile(stats_grid, "STREAK", "0", Color("#64E6DC"), null)
	_go_shards_value = _add_stat_tile(stats_grid, "SHARDS", "0", UiStyles.COL_GOLD, ICON_SHARD)

	_go_palette_row = HBoxContainer.new()
	_go_palette_row.add_theme_constant_override("separation", 12)
	vb.add_child(_go_palette_row)

	# Calibrated Star Shard Continue CTA (visible strictly on eligible Endless Zenith / Gale Trial runs at Floor 15+!)
	_go_continue_btn = _make_beveled_action_button(
		"CONTINUE • 15 ✦",
		ICON_SHARD,
		UiStyles.COL_GOLD_BTN,
		UiStyles.COL_GOLD_LIP,
		84.0,
		26,
		UiStyles.COL_DARK_TEXT,
		&"extrabold",
		26.0,
		true
	)
	_go_continue_btn.visible = false
	_go_continue_btn.button_down.connect(_on_hud_button_down)
	_go_continue_btn.pressed.connect(_on_continue_pressed)
	vb.add_child(_go_continue_btn)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)

	_go_retry_btn = _make_beveled_action_button("PLAY AGAIN", ICON_PLAY, UiStyles.COL_CORAL_BTN, UiStyles.COL_CORAL_LIP, 84.0, 28, UiStyles.COL_IVORY, &"extrabold", 28.0)
	_go_retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_go_retry_btn.pressed.connect(_on_retry_pressed)
	btn_row.add_child(_go_retry_btn)

	_go_home_btn = _make_beveled_action_button("MODES", ICON_GRID, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 84.0, 26, UiStyles.COL_IVORY, &"extrabold", 26.0)
	_go_home_btn.custom_minimum_size = Vector2(180.0, 84.0)
	_go_home_btn.pressed.connect(_on_home_pressed)
	btn_row.add_child(_go_home_btn)


func _build_victory_overlay(parent: Control) -> void:
	_victory_overlay = CenterContainer.new()
	_victory_overlay.name = "VictoryOverlay"
	_victory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_victory_overlay.visible = false
	parent.add_child(_victory_overlay)

	_victory_card = _make_styled_panel(UiStyles.COL_NAVY_CARD, UiStyles.COL_GOLD, 26, 24.0, 22.0)
	_victory_card.custom_minimum_size = Vector2(600.0, 0.0)
	_victory_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_victory_overlay.add_child(_victory_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_victory_card.add_child(vb)

	var header: HBoxContainer = HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 12)
	vb.add_child(header)
	header.add_child(_make_icon_rect(ICON_CROWN, 36.0))
	header.add_child(_make_label("LEVEL CLEAR!", 38, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false))

	_vic_level_label = _make_label("L1 • MORNING PIER", 24, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"bold", false)
	vb.add_child(_vic_level_label)

	var star_center: CenterContainer = CenterContainer.new()
	vb.add_child(star_center)

	var stars_row: HBoxContainer = HBoxContainer.new()
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", 22)
	star_center.add_child(stars_row)

	_vic_star_rects.clear()
	for s_i: int in range(3):
		var st: TextureRect = _make_icon_rect(ICON_STAR, 68.0 if s_i == 1 else 58.0)
		st.pivot_offset = st.custom_minimum_size * 0.5
		stars_row.add_child(st)
		_vic_star_rects.append(st)

	_vic_unlock_badge = _make_styled_panel(UiStyles.COL_GOLD_BTN, Color("#FFF4C8"), 16, 18.0, 6.0, 2, false)
	_vic_unlock_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_vic_unlock_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vic_unlock_badge.visible = false
	var unl_row: HBoxContainer = HBoxContainer.new()
	unl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	unl_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unl_row.add_theme_constant_override("separation", 8)
	_vic_unlock_badge.add_child(unl_row)
	var unl_star: TextureRect = _make_icon_rect(ICON_STAR, 22.0)
	unl_star.modulate = UiStyles.COL_DARK_TEXT
	unl_row.add_child(unl_star)
	_vic_unlock_label = _make_label("UNLOCKED: LVL 02", 22, UiStyles.COL_DARK_TEXT, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	unl_row.add_child(_vic_unlock_label)
	vb.add_child(_vic_unlock_badge)

	var stats_grid: GridContainer = GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 14)
	stats_grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(stats_grid)

	_vic_score_value = _add_stat_tile(stats_grid, "SCORE", "0", UiStyles.COL_GOLD, null)
	_vic_floors_value = _add_stat_tile(stats_grid, "SUMMIT", "0 FL", UiStyles.COL_IVORY, null)
	_vic_reward_value = _add_stat_tile(stats_grid, "REWARD", "+0", Color("#64E6DC"), ICON_SHARD)
	_vic_total_shards_value = _add_stat_tile(stats_grid, "SHARDS", "0", UiStyles.COL_GOLD, ICON_SHARD)

	_vic_next_btn = _make_beveled_action_button("NEXT LEVEL", ICON_PLAY, UiStyles.COL_CORAL_BTN, UiStyles.COL_CORAL_LIP, 86.0, 30, UiStyles.COL_IVORY, &"extrabold", 28.0)
	_vic_next_btn.pressed.connect(_on_next_level_pressed)
	var ring_holder: MarginContainer = MarginContainer.new()
	ring_holder.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	ring_holder.offset_left = -64.0
	ring_holder.offset_right = -18.0
	ring_holder.offset_top = -23.0
	ring_holder.offset_bottom = 23.0
	ring_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vic_auto_ring = ChronoArcRing.new()
	_vic_auto_ring.name = "VictoryAutoContinueRing"
	_vic_auto_ring.custom_minimum_size = Vector2(46.0, 46.0)
	ring_holder.add_child(_vic_auto_ring)
	_vic_next_btn.add_child(ring_holder)
	vb.add_child(_vic_next_btn)

	var sub_row: HBoxContainer = HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 16)
	vb.add_child(sub_row)

	_vic_replay_btn = _make_beveled_action_button("REPLAY", ICON_RESTART, UiStyles.COL_TEAL_BTN, UiStyles.COL_TEAL_LIP, 78.0, 26, UiStyles.COL_IVORY, &"extrabold", 26.0)
	_vic_replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vic_replay_btn.pressed.connect(_on_retry_pressed)
	sub_row.add_child(_vic_replay_btn)

	_vic_map_btn = _make_beveled_action_button("MAP", ICON_CROWN, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0, 26, UiStyles.COL_IVORY, &"extrabold", 24.0)
	_vic_map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vic_map_btn.pressed.connect(_on_victory_map_pressed)
	sub_row.add_child(_vic_map_btn)


func _add_stat_tile(
	grid: GridContainer,
	title: String,
	initial_val: String,
	val_color: Color,
	val_icon: Texture2D
) -> Label:
	var tile: PanelContainer = _make_styled_panel(UiStyles.COL_NAVY_TILE, Color(1.0, 0.94, 0.82, 0.24), 16, 12.0, 10.0, 1, false)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(tile)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	tile.add_child(vb)
	vb.add_child(_make_label(title, 22, UiStyles.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, &"semibold", false))

	var val_row: HBoxContainer = HBoxContainer.new()
	val_row.alignment = BoxContainer.ALIGNMENT_CENTER
	val_row.add_theme_constant_override("separation", 8)
	vb.add_child(val_row)
	if val_icon != null:
		val_row.add_child(_make_icon_rect(val_icon, 24.0))
	var val_lbl: Label = _make_label(initial_val, 32, val_color, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	val_row.add_child(val_lbl)
	return val_lbl


func _rebuild_palette_selectors() -> void:
	_populate_visual_swatch_cards(_workshop_palette_row, 210.0)
	_populate_visual_swatch_cards(_go_palette_row, 168.0)


func _populate_visual_swatch_cards(container: HBoxContainer, card_height: float) -> void:
	if container == null or PaletteCatalog == null:
		return
	for c: Node in container.get_children():
		container.remove_child(c)
		c.queue_free()

	var defs: Array[Dictionary] = [
		{"id": &"terracotta", "short": "SUNSET",   "req_floors": 0,  "req_shards": 0},
		{"id": &"aegean",     "short": "AEGEAN",   "req_floors": 12, "req_shards": 40},
		{"id": &"obsidian",   "short": "OBSIDIAN", "req_floors": 25, "req_shards": 100},
	]
	var cur_best_floors: int = SaveManager.best_floors if SaveManager != null else 0
	var cur_shards: int = SaveManager.sun_shards if SaveManager != null else 0

	for entry: Dictionary in defs:
		var pid: StringName = entry["id"] as StringName
		var req_f: int = int(entry["req_floors"])
		var req_s: int = int(entry["req_shards"])
		var unlocked: bool = SaveManager == null or pid in SaveManager.unlocked_palettes
		var is_active: bool = PaletteCatalog.active_palette == pid
		var swatches: Array[Color] = PaletteCatalog.get_palette_swatch_colors(pid)
		var accent_col: Color = swatches[2] if swatches.size() >= 3 else UiStyles.COL_GOLD

		var card_btn: Button = Button.new()
		card_btn.text = ""
		card_btn.custom_minimum_size = Vector2(140.0, card_height)
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.disabled = not unlocked
		var bg: Color = Color(0.20, 0.25, 0.46, 0.96) if is_active else Color(0.13, 0.16, 0.31, 0.94)
		var lip: Color = UiStyles.COL_GOLD if is_active else (accent_col if unlocked else Color(0.24, 0.26, 0.36, 0.55))
		UiStyles.apply_bevel_button(card_btn, bg, lip, 18, 8.0, 8.0)
		_register_tactile_button(card_btn)
		if unlocked:
			card_btn.pressed.connect(_on_palette_selected.bind(pid))

		var m: MarginContainer = MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 10)
		m.add_theme_constant_override("margin_right", 10)
		m.add_theme_constant_override("margin_top", 10)
		m.add_theme_constant_override("margin_bottom", 14)
		card_btn.add_child(m)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 8)
		m.add_child(vb)

		# 4-Color Chip Strip Header
		var chip_row: HBoxContainer = HBoxContainer.new()
		chip_row.alignment = BoxContainer.ALIGNMENT_CENTER
		chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip_row.add_theme_constant_override("separation", 5)
		vb.add_child(chip_row)
		for chip_col: Color in swatches:
			var chip: Panel = Panel.new()
			chip.custom_minimum_size = Vector2(26.0, 32.0)
			chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.add_theme_stylebox_override("panel", UiStyles.make_swatch_chip_style(chip_col, 7))
			chip_row.add_child(chip)

		# Short Bold Title (24px ExtraBold)
		var name_col: Color = UiStyles.COL_IVORY if unlocked else Color(0.74, 0.78, 0.88, 0.78)
		vb.add_child(_make_label(str(entry["short"]), 24, name_col, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false))

		# Clean Progress Bar + Compact Unlock Tag ONLY when locked (Zero sentences!)
		if not unlocked and req_f > 0 and req_s > 0:
			var f_ratio: float = clampf(float(cur_best_floors) / float(req_f), 0.0, 1.0)
			var s_ratio: float = clampf(float(cur_shards) / float(req_s), 0.0, 1.0)
			var bar: ProgressBar = ProgressBar.new()
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.show_percentage = false
			bar.min_value = 0.0
			bar.max_value = 1.0
			bar.value = maxf(f_ratio, s_ratio)
			bar.custom_minimum_size = Vector2(0.0, 10.0)
			bar.add_theme_stylebox_override("background", UiStyles.make_progress_bg_style())
			bar.add_theme_stylebox_override("fill", UiStyles.make_progress_fill_style(accent_col))
			vb.add_child(bar)
			vb.add_child(_make_label("%d/%d ✦" % [mini(cur_shards, req_s), req_s], 22, UiStyles.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, &"bold", true))

		# Tactile Status Pill — uniform 108x38px width across active gold ✓, teal EQUIP, and slate Lock for crisp symmetry!
		var badge_bg: Color = UiStyles.COL_GOLD_BTN if is_active else (UiStyles.COL_TEAL_BTN if unlocked else UiStyles.COL_SLATE_OFF)
		var badge: PanelContainer = _make_styled_panel(badge_bg, Color(1.0, 1.0, 1.0, 0.24), 12, 10.0, 4.0, 1, false)
		badge.custom_minimum_size = Vector2(108.0, 38.0)
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var badge_center: CenterContainer = CenterContainer.new()
		badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(badge_center)
		if is_active:
			badge_center.add_child(_make_icon_rect(ICON_CHECK, 24.0))
		elif unlocked:
			badge_center.add_child(_make_label("EQUIP", 22, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false))
		else:
			badge_center.add_child(_make_icon_rect(ICON_LOCK, 24.0))
		vb.add_child(badge)

		container.add_child(card_btn)


func _connect_events() -> void:
	if Events == null:
		return
	Events.score_updated.connect(_on_score_updated)
	Events.sun_shard_collected.connect(_on_sun_shard_collected)
	Events.shard_flyin_requested.connect(spawn_shard_flyin)
	Events.shards_updated.connect(_on_shards_updated)
	Events.run_ended.connect(_on_run_ended)
	Events.campaign_victory.connect(_on_campaign_victory)
	Events.pause_toggled.connect(_on_pause_toggled)
	Events.palette_changed.connect(_on_palette_changed)
	Events.callout_requested.connect(_on_callout_requested)
	Events.wind_changed.connect(_on_wind_changed)
	Events.overdrive_changed.connect(_on_overdrive_changed)
	Events.powerups_updated.connect(_on_powerups_updated)
	Events.blitz_timer_updated.connect(_on_blitz_timer_updated)


func _sync_from_save() -> void:
	var best: int = SaveManager.best_score if SaveManager != null else 0
	var shards: int = SaveManager.sun_shards if SaveManager != null else 0
	if _title_best_label != null:
		_title_best_label.text = "BEST %d" % best
	_on_shards_updated(shards)
	_refresh_audio_buttons()
	_rebuild_palette_selectors()
	_rebuild_powerup_shop()


func _refresh_goal_meter(p_floor: int, p_score: int) -> void:
	if _goal_meter_panel == null or not _in_campaign_mode or _campaign_level_cfg.is_empty():
		return
	var target: int = maxi(1, int(_campaign_level_cfg.get("target_floors", 6)))
	var s2: int = int(_campaign_level_cfg.get("star2_score", 1200))
	var s3: int = int(_campaign_level_cfg.get("star3_score", 1800))
	if _goal_progress_bar != null:
		_goal_progress_bar.max_value = float(target)
		_goal_progress_bar.value = float(mini(p_floor, target))
	if _goal_floor_label != null:
		_goal_floor_label.text = "%d/%d" % [p_floor, target]
	var lit_stars: int = 0
	if p_floor >= target:
		lit_stars = 1
	if p_score >= s2:
		lit_stars = maxi(lit_stars, 2)
	if p_score >= s3:
		lit_stars = 3
	for i: int in range(_goal_star_icons.size()):
		var is_lit: bool = (i + 1 <= lit_stars)
		_goal_star_icons[i].texture = ICON_STAR if is_lit else ICON_STAR_EMPTY
		_goal_star_icons[i].modulate = Color(1.0, 1.0, 1.0, 1.0) if is_lit else Color(1.0, 0.98, 0.92, 0.88)


func _update_hud_readouts(p_score: int, p_best: int, p_floor: int, p_streak: int, p_shards: int) -> void:
	if _score_label != null:
		_score_label.text = str(p_score)
	if _title_best_label != null:
		_title_best_label.text = "BEST %d" % (SaveManager.best_score if SaveManager != null else p_best)
	if _floor_label != null:
		if _in_campaign_mode and not _campaign_level_cfg.is_empty():
			_floor_label.text = "L%d • %d/%d" % [int(_campaign_level_cfg["id"]), p_floor, int(_campaign_level_cfg["target_floors"])]
		else:
			_floor_label.text = "FL %d" % p_floor
	_on_shards_updated(p_shards)
	_refresh_goal_meter(p_floor, p_score)

	var can_show_pills: bool = _in_gameplay and not _modal_open
	if _streak_pill != null and _streak_label != null:
		if can_show_pills and p_streak >= 5:
			_streak_pill.visible = true
			_streak_label.text = "GALAXY OVERDRIVE x%d" % p_streak
		elif can_show_pills and p_streak >= 3:
			_streak_pill.visible = true
			_streak_label.text = "STAR RESONANCE x%d" % p_streak
		elif can_show_pills and p_streak >= 1:
			_streak_pill.visible = true
			_streak_label.text = "PERFECT x%d" % p_streak
		else:
			_streak_pill.visible = false

	if _tap_hint_pill != null:
		_tap_hint_pill.visible = (can_show_pills and p_floor == 0)


func _clear_gameplay_ephemerals(clear_callouts: bool) -> void:
	if _streak_pill != null:
		_streak_pill.visible = false
	if _wind_pill != null:
		_wind_pill.visible = false
	if _blitz_pill != null:
		_blitz_pill.visible = false
	if _tap_hint_pill != null:
		_tap_hint_pill.visible = false
	if _overdrive_frame != null:
		_overdrive_frame.visible = false
	if _chrono_vignette != null:
		_chrono_vignette.visible = false
	if _powerup_bottom_row != null:
		_powerup_bottom_row.visible = false
	if _goal_meter_panel != null:
		_goal_meter_panel.visible = false
	if clear_callouts and _callout_layer != null:
		for c: Node in _callout_layer.get_children():
			c.queue_free()
	if clear_callouts and _flyin_layer != null:
		for c: Node in _flyin_layer.get_children():
			c.queue_free()


func _hide_all_overlays() -> void:
	settle_ui_transition_immediately()
	cancel_victory_auto_continue()
	_vic_animating = false
	_go_rolling = false
	_photo_mode_hidden = false
	_photo_mode_target = &""
	if _photo_mode_btn != null:
		_photo_mode_btn.visible = false
	if _splash_root != null:
		_splash_root.visible = false
	if _scrim != null:
		_scrim.visible = false
	if _title_overlay != null:
		_title_overlay.visible = false
	if _modes_panel != null:
		_modes_panel.visible = false
	if _world_map != null:
		_world_map.visible = false
	if _gameplay_hud != null:
		_gameplay_hud.visible = false
	if _workshop_overlay != null:
		_workshop_overlay.visible = false
	if _settings_overlay != null:
		_settings_overlay.visible = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _gameover_overlay != null:
		_gameover_overlay.visible = false
	if _victory_overlay != null:
		_victory_overlay.visible = false


func _pop_score_label() -> void:
	if _score_label == null:
		return
	if _score_pop_tween != null and _score_pop_tween.is_valid():
		_score_pop_tween.kill()
	_score_label.offset_transform_scale = Vector2(1.18, 1.18)
	_score_pop_tween = create_tween()
	_score_pop_tween.set_trans(Tween.TRANS_BACK)
	_score_pop_tween.set_ease(Tween.EASE_OUT)
	_score_pop_tween.tween_property(_score_label, "offset_transform_scale", Vector2.ONE, 0.22)


func _refresh_audio_buttons() -> void:
	var sfx_vol: float = SaveManager.sfx_volume if SaveManager != null else 1.0
	var mus_vol: float = SaveManager.music_volume if SaveManager != null else 1.0
	var sfx_on: bool = (SaveManager == null or not SaveManager.sfx_muted) and sfx_vol > 0.001
	var mus_on: bool = (SaveManager == null or not SaveManager.music_muted) and mus_vol > 0.001
	var hap_on: bool = SaveManager == null or SaveManager.haptics_enabled
	var all_off: bool = (not sfx_on) and (not mus_on)

	if _mute_btn != null:
		_set_circular_button_icon(_mute_btn, ICON_SOUND_OFF if all_off else ICON_SOUND_ON)
		_mute_btn.accessibility_name = "Unmute Audio" if all_off else "Mute Audio"

	if _settings_sfx_tile != null:
		UiStyles.apply_circular_bevel_button(
			_settings_sfx_tile,
			UiStyles.COL_TEAL_BTN if sfx_on else UiStyles.COL_SLATE_OFF,
			UiStyles.COL_TEAL_LIP if sfx_on else UiStyles.COL_SLATE_LIP,
			78.0
		)
		_set_circular_button_icon(_settings_sfx_tile, ICON_SOUND_ON if sfx_on else ICON_SOUND_OFF)
	if _settings_music_tile != null:
		UiStyles.apply_circular_bevel_button(
			_settings_music_tile,
			UiStyles.COL_TEAL_BTN if mus_on else UiStyles.COL_SLATE_OFF,
			UiStyles.COL_TEAL_LIP if mus_on else UiStyles.COL_SLATE_LIP,
			78.0
		)
		_set_circular_button_icon(_settings_music_tile, ICON_MUSIC)

	_syncing_sliders = true
	if _settings_music_slider != null:
		_settings_music_slider.value = roundf(mus_vol * 100.0)
	if _settings_music_pct_lbl != null:
		_settings_music_pct_lbl.text = "OFF" if not mus_on else "%d%%" % int(roundf(mus_vol * 100.0))
	if _settings_sfx_slider != null:
		_settings_sfx_slider.value = roundf(sfx_vol * 100.0)
	if _settings_sfx_pct_lbl != null:
		_settings_sfx_pct_lbl.text = "OFF" if not sfx_on else "%d%%" % int(roundf(sfx_vol * 100.0))
	_syncing_sliders = false

	# Settings GAME tab buttons — consistent semantics:
	#   Multi-option selectors = Navy + Gold rim | Boolean ON = Teal | Boolean OFF = Dark Navy
	var cam_wide: bool = SaveManager != null and SaveManager.camera_distance_mode == "wide"
	if _settings_cam_btn != null:
		UiStyles.apply_bevel_button(_settings_cam_btn, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 18, 16.0, 8.0)
		_set_action_button_content(_settings_cam_btn, "CAM: WIDE" if cam_wide else "CAM: CLASSIC", ICON_GRID)

	var guide_on: bool = SaveManager == null or SaveManager.drop_shadow_enabled
	if _settings_guide_btn != null:
		UiStyles.apply_bevel_button(_settings_guide_btn, UiStyles.COL_TEAL_BTN if guide_on else UiStyles.COL_INDIGO_BTN, UiStyles.COL_TEAL_LIP if guide_on else UiStyles.COL_INDIGO_LIP, 18, 16.0, 8.0)
		_set_action_button_content(_settings_guide_btn, "GUIDE: ON" if guide_on else "GUIDE: OFF", ICON_STAR)

	var red_m: bool = SaveManager != null and SaveManager.reduced_motion
	if _settings_motion_btn != null:
		UiStyles.apply_bevel_button(_settings_motion_btn, UiStyles.COL_TEAL_BTN if red_m else UiStyles.COL_INDIGO_BTN, UiStyles.COL_TEAL_LIP if red_m else UiStyles.COL_INDIGO_LIP, 18, 16.0, 8.0)
		_set_action_button_content(_settings_motion_btn, "MOTION: SOFT" if red_m else "MOTION: FULL", ICON_SHIELD)

	if _settings_haptics_tile != null:
		UiStyles.apply_bevel_button(_settings_haptics_tile, UiStyles.COL_TEAL_BTN if hap_on else UiStyles.COL_INDIGO_BTN, UiStyles.COL_TEAL_LIP if hap_on else UiStyles.COL_INDIGO_LIP, 18, 16.0, 8.0)
		_set_action_button_content(_settings_haptics_tile, "HAPTICS: ON" if hap_on else "HAPTICS: OFF", ICON_VIBRATE)

	# Mobile Performance tier button (Multi-option selector -> Navy + Gold rim)
	if _settings_perf_btn != null:
		var tier: String = SaveManager.mobile_perf_tier if SaveManager != null else "balanced"
		var p_txt: String = "BATTERY 30 FPS" if tier == "battery" else ("HIGH 120 FPS" if tier == "high" else "BALANCED 60 FPS")
		UiStyles.apply_bevel_button(_settings_perf_btn, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 18, 16.0, 8.0)
		_set_action_button_content(_settings_perf_btn, p_txt, ICON_BOLT)

	# Desktop V-Sync (boolean) & Quality (multi-option selector)
	var vsync_on: bool = SaveManager == null or SaveManager.desktop_vsync
	if _settings_vsync_btn != null:
		UiStyles.apply_bevel_button(_settings_vsync_btn, UiStyles.COL_TEAL_BTN if vsync_on else UiStyles.COL_INDIGO_BTN, UiStyles.COL_TEAL_LIP if vsync_on else UiStyles.COL_INDIGO_LIP, 18, 16.0, 8.0)
		_set_action_button_content(_settings_vsync_btn, "V-SYNC: ON" if vsync_on else "V-SYNC: OFF", null)
	if _settings_quality_btn != null:
		var qual: String = SaveManager.desktop_quality if SaveManager != null else "high"
		var q_lbl: String = "QUAL: LOW" if qual == "low" else ("QUAL: MED" if qual == "medium" else "QUAL: HIGH")
		UiStyles.apply_bevel_button(_settings_quality_btn, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 18, 16.0, 8.0)
		_set_action_button_content(_settings_quality_btn, q_lbl, null)

	_style_toggle_tile(_pause_sfx_tile, sfx_on, ICON_SOUND_ON if sfx_on else ICON_SOUND_OFF)
	_style_toggle_tile(_pause_music_tile, mus_on, ICON_MUSIC)
	_style_toggle_tile(_pause_haptics_tile, hap_on, ICON_VIBRATE)

	if _pause_home_btn != null:
		_set_action_button_content(_pause_home_btn, "MAP" if _in_campaign_mode else "MODES", ICON_CROWN if _in_campaign_mode else ICON_GRID)
	refresh_display_mode_ui()


func _refresh_gameover_continue_button() -> void:
	if _go_continue_btn == null:
		return
	var eligible: bool = bool(_go_continue_offer.get("eligible", false))
	_go_continue_btn.visible = eligible
	if not eligible:
		return
	var can_afford: bool = bool(_go_continue_offer.get("can_afford", false))
	var cost: int = int(_go_continue_offer.get("cost", 0))
	var rem: int = int(_go_continue_offer.get("remaining", 0))
	var shards_now: int = SaveManager.sun_shards if SaveManager != null else int(_go_continue_offer.get("shards", 0))
	can_afford = can_afford and shards_now >= cost
	_go_continue_btn.disabled = not can_afford
	if can_afford:
		var key_tag: String = " [C]" if is_desktop_platform() else ""
		var txt: String = "CONTINUE • %d ✦  (%d LEFT)%s" % [cost, rem, key_tag]
		UiStyles.apply_bevel_button(_go_continue_btn, UiStyles.COL_GOLD_BTN, UiStyles.COL_GOLD_LIP, 18, 16.0, 10.0, UiStyles.COL_DARK_TEXT)
		_set_action_button_content(_go_continue_btn, txt, ICON_SHARD)
		var lbl: Label = _go_continue_btn.get_node_or_null("BtnCenter/BtnContentMargin/BtnRow/BtnLabel") as Label
		if lbl != null:
			lbl.add_theme_color_override("font_color", UiStyles.COL_DARK_TEXT)
			lbl.add_theme_constant_override("outline_size", 0)
		var ic: TextureRect = _go_continue_btn.get_node_or_null("BtnCenter/BtnContentMargin/BtnRow/BtnIcon") as TextureRect
		if ic != null:
			ic.modulate = UiStyles.COL_DARK_TEXT
	else:
		var txt: String = "NEED %d ✦  (HAVE %d ✦)" % [cost, shards_now]
		UiStyles.apply_bevel_button(_go_continue_btn, UiStyles.COL_SLATE_OFF, UiStyles.COL_SLATE_LIP, 18, 16.0, 10.0, UiStyles.COL_MUTED)
		_set_action_button_content(_go_continue_btn, txt, ICON_LOCK)
		var lbl: Label = _go_continue_btn.get_node_or_null("BtnCenter/BtnContentMargin/BtnRow/BtnLabel") as Label
		if lbl != null:
			lbl.add_theme_color_override("font_color", UiStyles.COL_MUTED)
		var ic: TextureRect = _go_continue_btn.get_node_or_null("BtnCenter/BtnContentMargin/BtnRow/BtnIcon") as TextureRect
		if ic != null:
			ic.modulate = UiStyles.COL_MUTED


func _on_score_updated(p_score: int, p_best: int, p_floor: int, p_streak: int) -> void:
	var shards: int = SaveManager.sun_shards if SaveManager != null else 0
	_update_hud_readouts(p_score, p_best, p_floor, p_streak, shards)
	if p_score > 0:
		_pop_score_label()


func _on_sun_shard_collected(_amount: int, total_shards: int) -> void:
	_on_shards_updated(total_shards)


func _on_shards_updated(total_shards: int) -> void:
	var txt: String = str(total_shards)
	if _shards_label != null:
		_shards_label.text = txt
	if _title_shards_label != null:
		_title_shards_label.text = txt
	if _ws_shards_label != null:
		_ws_shards_label.text = txt
	if _go_shards_value != null:
		_go_shards_value.text = txt
	if _vic_total_shards_value != null:
		_vic_total_shards_value.text = txt
	if _world_map != null:
		_world_map.update_shards_display(total_shards)
	if _modes_panel != null:
		_modes_panel.update_shards_display(total_shards)
	# LIVE SHARD UNLOCK REFRESH: Immediately rebuild BOTH Palettes & Power-Ups whenever shards cross thresholds!
	if (_workshop_overlay != null and _workshop_overlay.visible) or (_gameover_overlay != null and _gameover_overlay.visible):
		_rebuild_palette_selectors()
		_rebuild_powerup_shop()


func _on_blitz_timer_updated(seconds_left: float, _delta_event: float) -> void:
	if _blitz_pill == null or _blitz_label == null:
		return
	var show_b: bool = _in_gameplay and not _modal_open and _active_mode_id == &"blitz"
	_blitz_pill.visible = show_b
	if not show_b:
		return
	_blitz_label.text = "%.1fs" % maxf(0.0, seconds_left)
	var is_low: int = 1 if seconds_left <= 10.0 else 0
	if is_low != _blitz_low_state:
		_blitz_low_state = is_low
		_blitz_pill.add_theme_stylebox_override("panel", _blitz_style_low if is_low == 1 else _blitz_style_normal)
		_blitz_label.add_theme_color_override("font_color", UiStyles.COL_IVORY if is_low == 1 else UiStyles.COL_DARK_TEXT)


func _on_wind_changed(wind_accel_x: float, max_wind: float) -> void:
	if _wind_pill == null or _wind_label == null:
		return
	var show_wind: bool = _in_gameplay and not _modal_open and max_wind > 0.05
	_wind_pill.visible = show_wind
	if not show_wind:
		return
	var mag: float = absf(wind_accel_x)
	if mag < 0.25:
		_wind_label.text = "CALM"
	elif wind_accel_x > 0.0:
		var arrows: String = ">>>" if mag >= 1.5 else ">>"
		_wind_label.text = "%s %.1f" % [arrows, mag]
	else:
		var arrows: String = "<<<" if mag >= 1.5 else "<<"
		_wind_label.text = "%.1f %s" % [mag, arrows]


func _on_overdrive_changed(active: bool, _streak: int) -> void:
	_overdrive_active = active
	if _overdrive_frame != null:
		_overdrive_frame.visible = active and _in_gameplay and not _modal_open


func _on_powerups_updated(
	chrono_count: int,
	brace_count: int,
	chrono_used: bool,
	brace_used: bool,
	chrono_remaining: float,
	can_use_chrono: bool = true,
	can_use_brace: bool = true
) -> void:
	var can_show: bool = _in_gameplay and not _modal_open
	_chrono_remaining_ui = chrono_remaining if can_show else 0.0
	if _chrono_wrap != null and _chrono_btn != null:
		var show_c: bool = can_show and (chrono_count > 0 or chrono_remaining > 0.0 or chrono_used)
		_chrono_wrap.visible = show_c
		var c_enabled: bool = can_use_chrono and (not chrono_used) and chrono_count > 0 and chrono_remaining <= 0.0
		_chrono_btn.disabled = not c_enabled
		_chrono_wrap.modulate.a = 1.0 if (c_enabled or chrono_remaining > 0.0) else 0.58
		if _chrono_arc != null:
			_chrono_arc.set_progress(chrono_remaining / 4.0)
		if _chrono_badge_lbl != null:
			_chrono_badge_lbl.text = "%.0f" % ceilf(chrono_remaining) if chrono_remaining > 0.0 else str(chrono_count)

	if _brace_wrap != null and _brace_btn != null:
		var show_b: bool = can_show and (brace_count > 0 or brace_used)
		_brace_wrap.visible = show_b
		var b_enabled: bool = can_use_brace and (not brace_used) and brace_count > 0
		_brace_btn.disabled = not b_enabled
		_brace_wrap.modulate.a = 1.0 if b_enabled else 0.56
		if _brace_badge_lbl != null:
			_brace_badge_lbl.text = "✓" if brace_used else str(brace_count)


func _on_run_ended(final_score: int, floors_built: int, max_streak: int, is_new_best: bool) -> void:
	_modal_open = true
	_submodal_kind = &""
	_clear_gameplay_ephemerals(true)
	if _gameplay_hud != null:
		_gameplay_hud.visible = false
	if _scrim != null:
		_scrim.visible = true
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _workshop_overlay != null:
		_workshop_overlay.visible = false
	if _victory_overlay != null:
		_victory_overlay.visible = false
	if _gameover_overlay != null:
		_gameover_overlay.visible = true
		_begin_panel_transition(_gameover_card, true)
	_photo_mode_hidden = false
	_photo_mode_target = &"gameover"
	if _photo_mode_btn != null:
		_photo_mode_btn.visible = true
		_apply_photo_mode_visibility()
	_refresh_gameover_continue_button()

	if _go_header_label != null:
		_go_header_label.text = "TIME'S UP!" if _active_mode_id == &"blitz" else "RUN COMPLETE"
	if _go_new_best_badge != null:
		_go_new_best_badge.visible = is_new_best
	if _go_home_btn != null:
		_set_action_button_content(_go_home_btn, "MAP" if _in_campaign_mode else "MODES", ICON_CROWN if _in_campaign_mode else ICON_GRID)

	_go_target_score = final_score
	_go_roll_elapsed = 0.0
	_go_rolling = final_score > 0
	if _go_score_value != null:
		_go_score_value.text = "0" if _go_rolling else str(final_score)
	if _go_floors_value != null:
		_go_floors_value.text = str(floors_built)
	if _go_streak_value != null:
		_go_streak_value.text = str(max_streak)

	var authoritative_shards: int = SaveManager.sun_shards if SaveManager != null else 0
	# _on_shards_updated already rebuilds _go_palette_row cleanly when _gameover_overlay.visible is true!
	_on_shards_updated(authoritative_shards)


func _on_campaign_victory(
	level_id: int,
	final_score: int,
	floors_built: int,
	_max_streak: int,
	stars_earned: int,
	reward_shards: int,
	_is_new_best: bool
) -> void:
	_modal_open = true
	_submodal_kind = &""
	_clear_gameplay_ephemerals(true)
	if _gameplay_hud != null:
		_gameplay_hud.visible = false
	if _scrim != null:
		_scrim.visible = true
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _gameover_overlay != null:
		_gameover_overlay.visible = false
	if _victory_overlay != null:
		_victory_overlay.visible = true
		_begin_panel_transition(_victory_card, true)
	_photo_mode_hidden = false
	_photo_mode_target = &"victory"
	if _photo_mode_btn != null:
		_photo_mode_btn.visible = true
		_apply_photo_mode_visibility()

	var lvl: Dictionary = LevelCatalog.get_level(level_id)
	if _vic_level_label != null:
		_vic_level_label.text = "L%d • %s" % [level_id, str(lvl["name"]).to_upper()]
	if _vic_score_value != null:
		_vic_score_value.text = str(final_score)
	if _vic_floors_value != null:
		_vic_floors_value.text = "%d FL" % floors_built
	if _vic_reward_value != null:
		_vic_reward_value.text = "+%d" % reward_shards
	if _vic_next_btn != null:
		_vic_next_btn.visible = (level_id < LevelCatalog.TOTAL_LEVELS)

	var newly_unlocked: int = SaveManager.last_newly_unlocked_level if SaveManager != null else 0
	if _vic_unlock_badge != null and _vic_unlock_label != null:
		if newly_unlocked > 0:
			_vic_unlock_label.text = "UNLOCKED: LVL %02d" % newly_unlocked
			_vic_unlock_badge.visible = true
		else:
			_vic_unlock_badge.visible = false

	cancel_victory_auto_continue()
	var auth_shards: int = SaveManager.sun_shards if SaveManager != null else 0
	_on_shards_updated(auth_shards)

	_vic_stars_earned = clampi(stars_earned, 1, 3)
	_vic_stars_stamped = 0
	_vic_anim_elapsed = 0.0
	_vic_animating = true
	for sr: TextureRect in _vic_star_rects:
		sr.texture = ICON_STAR_EMPTY
		sr.modulate = Color(1.0, 0.98, 0.92, 0.72)
		sr.scale = Vector2(0.75, 0.75)


func _on_pause_toggled(is_paused: bool) -> void:
	if (_gameover_overlay != null and _gameover_overlay.visible) or (_victory_overlay != null and _victory_overlay.visible):
		return
	if not _in_gameplay:
		return
	_modal_open = is_paused
	_submodal_kind = &""
	if is_paused:
		_clear_gameplay_ephemerals(false)
	else:
		if _powerup_bottom_row != null:
			_powerup_bottom_row.visible = true
		if _goal_meter_panel != null:
			_goal_meter_panel.visible = _in_campaign_mode
		if _blitz_pill != null:
			_blitz_pill.visible = (_active_mode_id == &"blitz")
	if _scrim != null:
		_scrim.visible = is_paused
	if _pause_overlay != null:
		_pause_overlay.visible = is_paused
		if is_paused:
			_begin_panel_transition(_pause_card, true)
	if _workshop_overlay != null:
		_workshop_overlay.visible = false
	if _gameplay_hud != null:
		_gameplay_hud.visible = true
	if is_paused:
		_refresh_audio_buttons()


func _on_palette_changed(_palette_id: StringName) -> void:
	_rebuild_palette_selectors()


func _on_callout_requested(text: String, accent_color: Color, world_pos: Vector3) -> void:
	if _in_gameplay and not _modal_open:
		spawn_callout(text, accent_color, world_pos, false)


func _on_hud_button_down() -> void:
	hud_touch_consumed.emit()


func _on_splash_gui_input(event: InputEvent) -> void:
	if not _splash_active:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		skip_splash()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		skip_splash()


func _on_title_play_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	play_requested.emit()


func _on_title_modes_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	modes_requested.emit()


func _on_modes_campaign_selected() -> void:
	if _ui_transition_lock > 0.0:
		return
	campaign_requested.emit()


func _on_arcade_mode_selected(mode_id: StringName) -> void:
	if _ui_transition_lock > 0.0:
		return
	arcade_mode_selected.emit(mode_id)


func _on_modes_back() -> void:
	if _ui_transition_lock > 0.0:
		return
	modes_back_requested.emit()


func _on_world_map_level_selected(level_id: int) -> void:
	if _ui_transition_lock > 0.0:
		return
	level_selected.emit(level_id)


func _on_world_map_back() -> void:
	if _ui_transition_lock > 0.0:
		return
	map_back_requested.emit()


func _on_title_workshop_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	show_workshop(false, &"palettes")


func _on_title_settings_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	show_settings(&"game", &"title")


func _on_modes_settings_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	show_settings(&"game", &"modes")


func _on_map_settings_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	show_settings(&"game", &"map")


func _on_workshop_settings_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	show_settings(&"game", &"workshop")


func _on_pause_settings_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	show_settings(&"game", &"pause")


func _on_ws_tab_selected(tab: StringName) -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	_workshop_tab = tab
	_apply_workshop_tab()
	_rebuild_palette_selectors()
	_rebuild_powerup_shop()


func _on_buy_powerup_pressed(powerup_id: StringName) -> void:
	if SaveManager != null and SaveManager.buy_powerup(powerup_id):
		if AudioManager != null:
			AudioManager.play_ui_tap()
		# Note: SaveManager.buy_powerup emits shards_updated which already refreshes the visible Workshop!


func _on_workshop_back_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	close_workshop()


func _on_settings_back_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	close_settings()


func _on_pause_workshop_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	show_workshop(true, &"palettes")


func _on_mute_pressed() -> void:
	hud_touch_consumed.emit()
	if AudioManager != null:
		AudioManager.toggle_master_mute()
	_refresh_audio_buttons()


func _on_pause_pressed() -> void:
	hud_touch_consumed.emit()
	if AudioManager != null:
		AudioManager.play_ui_tap()
	pause_requested.emit(not get_tree().paused)


func _on_resume_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	hud_touch_consumed.emit()
	if AudioManager != null:
		AudioManager.play_ui_tap()
	pause_requested.emit(false)


func _on_retry_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	cancel_victory_auto_continue()
	if AudioManager != null:
		AudioManager.play_ui_tap()
	retry_requested.emit()


func _on_home_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	cancel_victory_auto_continue()
	if AudioManager != null:
		AudioManager.play_ui_tap()
	if _in_campaign_mode:
		campaign_requested.emit()
	else:
		modes_requested.emit()


func _on_next_level_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	cancel_victory_auto_continue()
	if AudioManager != null:
		AudioManager.play_ui_tap()
	next_level_requested.emit()


func _on_victory_map_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	cancel_victory_auto_continue()
	if AudioManager != null:
		AudioManager.play_ui_tap()
	campaign_requested.emit()


func _on_chrono_btn_pressed() -> void:
	hud_touch_consumed.emit()
	chrono_calm_requested.emit()


func _on_brace_btn_pressed() -> void:
	hud_touch_consumed.emit()
	golden_brace_requested.emit()


func _on_sfx_toggled() -> void:
	if AudioManager != null and SaveManager != null:
		AudioManager.set_sfx_muted(not SaveManager.sfx_muted)
		if not SaveManager.sfx_muted:
			AudioManager.play_ui_tap()
	_refresh_audio_buttons()


func _on_music_toggled() -> void:
	if AudioManager != null and SaveManager != null:
		AudioManager.set_music_muted(not SaveManager.music_muted)
		AudioManager.play_ui_tap()
	_refresh_audio_buttons()


func _on_haptics_toggled() -> void:
	if SaveManager != null:
		SaveManager.set_haptics_enabled(not SaveManager.haptics_enabled)
		if SaveManager.haptics_enabled and OS.get_name() == "Android":
			Input.vibrate_handheld(16)
	if AudioManager != null:
		AudioManager.play_ui_tap()
	_refresh_audio_buttons()


func _on_display_mode_toggled() -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	display_mode_toggle_requested.emit()


func _on_quit_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	if AudioManager != null:
		AudioManager.play_ui_tap()
	quit_requested.emit()


func _on_continue_pressed() -> void:
	if _ui_transition_lock > 0.0:
		return
	hud_touch_consumed.emit()
	if AudioManager != null:
		AudioManager.play_ui_tap()
	continue_requested.emit()


func _on_photo_mode_pressed() -> void:
	hud_touch_consumed.emit()
	if AudioManager != null:
		AudioManager.play_ui_tap()
	toggle_photo_mode()


func _on_settings_tab_selected(tab: StringName) -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	select_settings_tab(tab)


func _on_camera_distance_toggled() -> void:
	if SaveManager != null:
		var next_m: String = "classic" if SaveManager.camera_distance_mode == "wide" else "wide"
		SaveManager.set_camera_distance_mode(next_m)
	if AudioManager != null:
		AudioManager.play_ui_tap()
	_refresh_audio_buttons()


func _on_drop_guide_toggled() -> void:
	if SaveManager != null:
		SaveManager.set_drop_shadow_enabled(not SaveManager.drop_shadow_enabled)
	if AudioManager != null:
		AudioManager.play_ui_tap()
	_refresh_audio_buttons()


func _on_reduced_motion_toggled() -> void:
	if SaveManager != null:
		SaveManager.set_reduced_motion(not SaveManager.reduced_motion)
	if AudioManager != null:
		AudioManager.play_ui_tap()
	_refresh_audio_buttons()


func _on_music_slider_changed(val: float) -> void:
	if _syncing_sliders:
		return
	_volume_dirty = true
	if AudioManager != null:
		AudioManager.set_music_volume(val / 100.0, false)
	_refresh_audio_buttons()


func _on_sfx_slider_changed(val: float) -> void:
	if _syncing_sliders:
		return
	_volume_dirty = true
	if AudioManager != null:
		AudioManager.set_sfx_volume(val / 100.0, false)
	_refresh_audio_buttons()


func _on_volume_slider_drag_ended(_value_changed: bool) -> void:
	if _volume_dirty:
		_volume_dirty = false
		if SaveManager != null:
			SaveManager.save_progress()


func _on_mobile_perf_cycled() -> void:
	if SaveManager != null:
		var cur: String = SaveManager.mobile_perf_tier
		var nxt: String = "balanced" if cur == "battery" else ("high" if cur == "balanced" else "battery")
		SaveManager.set_mobile_perf_tier(nxt)
	if AudioManager != null:
		AudioManager.play_ui_tap()
	graphics_settings_changed.emit()
	_refresh_audio_buttons()


func _on_desktop_vsync_toggled() -> void:
	if SaveManager != null:
		SaveManager.set_desktop_vsync(not SaveManager.desktop_vsync)
	if AudioManager != null:
		AudioManager.play_ui_tap()
	graphics_settings_changed.emit()
	_refresh_audio_buttons()


func _on_desktop_quality_cycled() -> void:
	if SaveManager != null:
		var cur: String = SaveManager.desktop_quality
		var nxt: String = "medium" if cur == "low" else ("high" if cur == "medium" else "low")
		SaveManager.set_desktop_quality(nxt)
	if AudioManager != null:
		AudioManager.play_ui_tap()
	graphics_settings_changed.emit()
	_refresh_audio_buttons()


func _on_palette_selected(palette_id: StringName) -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	if PaletteCatalog != null:
		PaletteCatalog.set_active_palette(palette_id)
	if SaveManager != null:
		SaveManager.save_progress()


func _register_tactile_button(btn: Button) -> void:
	_tactile_buttons.append(btn)


func _make_styled_panel(
	bg: Color,
	border: Color,
	radius: int = 18,
	pad_x: float = 14.0,
	pad_y: float = 10.0,
	border_w: int = 2,
	add_shadow: bool = true
) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyles.make_panel(bg, border, radius, pad_x, pad_y, border_w, add_shadow))
	return panel


func _make_label(
	txt: String,
	font_sz: int,
	col: Color,
	align: HorizontalAlignment,
	weight: StringName = &"bold",
	tabular: bool = false
) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyles.apply_label_font(l, font_sz, weight, tabular)
	l.add_theme_color_override("font_color", col)
	return l


func _make_icon_rect(tex: Texture2D, px: float) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _make_circular_icon_button(
	tex: Texture2D,
	diameter: float,
	bg: Color,
	lip: Color,
	a11y_name: String,
	icon_px: int = 36
) -> Button:
	var btn: Button = Button.new()
	btn.text = ""
	btn.accessibility_name = a11y_name
	UiStyles.apply_circular_bevel_button(btn, bg, lip, diameter)
	_register_tactile_button(btn)

	var center: CenterContainer = CenterContainer.new()
	center.name = "CircCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var m: MarginContainer = MarginContainer.new()
	m.name = "CircMargin"
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_bottom", 4)
	center.add_child(m)

	var ic: TextureRect = _make_icon_rect(tex, float(icon_px))
	ic.name = "CircIcon"
	m.add_child(ic)
	return btn


func _set_circular_button_icon(btn: Button, tex: Texture2D) -> void:
	if btn == null:
		return
	var ic: TextureRect = btn.get_node_or_null("CircCenter/CircMargin/CircIcon") as TextureRect
	if ic != null:
		ic.texture = tex


func _make_toggle_tile(label_txt: String, tex: Texture2D, a11y_name: String) -> Button:
	var btn: Button = Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(156.0, 114.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.accessibility_name = a11y_name
	UiStyles.apply_bevel_button(btn, UiStyles.COL_TEAL_BTN, UiStyles.COL_TEAL_LIP, 20, 14.0, 10.0)
	_register_tactile_button(btn)

	var center: CenterContainer = CenterContainer.new()
	center.name = "TileCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var pad: MarginContainer = MarginContainer.new()
	pad.name = "TilePad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 6)
	center.add_child(pad)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.name = "TileVBox"
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 6)
	pad.add_child(vb)

	var ic_wrap: CenterContainer = CenterContainer.new()
	ic_wrap.name = "IconWrap"
	ic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(ic_wrap)

	var ic: TextureRect = _make_icon_rect(tex, 38.0)
	ic.name = "TileIcon"
	ic_wrap.add_child(ic)

	var lbl: Label = _make_label(label_txt, 22, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	lbl.name = "TileLabel"
	vb.add_child(lbl)
	return btn


func _style_toggle_tile(btn: Button, is_on: bool, tex: Texture2D) -> void:
	if btn == null:
		return
	UiStyles.apply_bevel_button(
		btn,
		UiStyles.COL_TEAL_BTN if is_on else UiStyles.COL_INDIGO_BTN,
		UiStyles.COL_TEAL_LIP if is_on else UiStyles.COL_INDIGO_LIP,
		20, 14.0, 10.0
	)
	var ic: TextureRect = btn.get_node_or_null("TileCenter/TilePad/TileVBox/IconWrap/TileIcon") as TextureRect
	if ic != null:
		ic.texture = tex
		ic.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_on else Color(0.65, 0.68, 0.78, 0.65)
	var lbl: Label = btn.get_node_or_null("TileCenter/TilePad/TileVBox/TileLabel") as Label
	if lbl != null:
		lbl.add_theme_color_override("font_color", UiStyles.COL_IVORY if is_on else Color(0.70, 0.74, 0.84, 0.72))


func _make_beveled_action_button(
	txt: String,
	tex: Texture2D,
	bg: Color,
	lip: Color,
	height: float,
	font_sz: int = 26,
	txt_col: Color = UiStyles.COL_IVORY,
	weight: StringName = &"extrabold",
	icon_px: float = 26.0,
	tint_icon_dark: bool = false
) -> Button:
	var btn: Button = Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(maxf(UiStyles.MIN_TOUCH_PX, 120.0), maxf(UiStyles.MIN_TOUCH_PX, height))
	UiStyles.apply_bevel_button(btn, bg, lip, 18, 16.0, 10.0, txt_col)
	_register_tactile_button(btn)

	var center: CenterContainer = CenterContainer.new()
	center.name = "BtnCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(center)

	var content_margin: MarginContainer = MarginContainer.new()
	content_margin.name = "BtnContentMargin"
	content_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_margin.add_theme_constant_override("margin_left", 16)
	content_margin.add_theme_constant_override("margin_right", 16)
	content_margin.add_theme_constant_override("margin_bottom", 4)
	center.add_child(content_margin)

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "BtnRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	content_margin.add_child(row)

	var icon_rect: TextureRect = _make_icon_rect(tex, icon_px)
	icon_rect.name = "BtnIcon"
	icon_rect.visible = (tex != null)
	if tint_icon_dark:
		icon_rect.modulate = UiStyles.COL_DARK_TEXT
	row.add_child(icon_rect)

	var lbl: Label = _make_label(txt, font_sz, txt_col, HORIZONTAL_ALIGNMENT_CENTER, weight, false)
	lbl.name = "BtnLabel"
	if txt_col != UiStyles.COL_DARK_TEXT:
		lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.18, 0.72))
		lbl.add_theme_constant_override("outline_size", 3)
	row.add_child(lbl)
	return btn


func _set_action_button_content(btn: Button, txt: String, tex: Texture2D) -> void:
	if btn == null:
		return
	var lbl: Label = btn.get_node_or_null("BtnCenter/BtnContentMargin/BtnRow/BtnLabel") as Label
	if lbl != null:
		lbl.text = txt
	var icon_rect: TextureRect = btn.get_node_or_null("BtnCenter/BtnContentMargin/BtnRow/BtnIcon") as TextureRect
	if icon_rect != null:
		icon_rect.texture = tex
		icon_rect.visible = (tex != null)
