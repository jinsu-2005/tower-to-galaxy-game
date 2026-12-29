extends Node
## Strict Phase 8 Mobile Typography, 48dp Touch Target, Fake-Notch Safe-Area, Card-Height Cap,
## Modal Scrim Layering, Live Unlock & 19-Stream Audio QA Test.
## Simulates a 1080x2400 Android phone (Moto G57 Power, 20:9) with 110px punch-hole & 96px gesture bar:
##   1) SafeAreaContainer converts physical window pixels to logical canvas units with 0 clipping
##   2) Hard minimum font floor >= 22px across EVERY Label in the entire UI tree
##   3) Every interactive Button >= 78x78px (48dp), MOUSE_FILTER_STOP, and 0.0px bevel press jitter
##   4) All 23/23 dedicated geometric SVG icons + 19/19 audio streams + dedicated Wind Gust loop loaded
##   5) 2x2 Mode cards & Campaign medallions stay capped <= 310px tall even on tall 720x1600 (20:9) layouts
##   6) ModalScrim sits strictly ABOVE SafeAreaContainer so Pause/Modals cleanly dim TopBar
##   7) Live shard-unlock refresh immediately unlocks Aegean (40✦) & Obsidian (100✦) in Workshop.

var _hud: SolarisHud
var _test_backdrop: SkyBackdrop
var _frames: int = 0
var _stage: int = 0

var _insets_ok: bool = false
var _no_clip: bool = false
var _font_floor_ok: bool = false
var _min_font_px: int = 999
var _buttons_ok: bool = false
var _bevel_zero_jitter: bool = false
var _min_touch_seen: float = 999.0
var _scrim_above_hud_ok: bool = false
var _modes_max_h: float = 0.0
var _map_max_h: float = 0.0
var _cards_capped_ok: bool = false
var _live_unlock_ok: bool = false
var _ring_audit_ok: bool = false
var _flyin_ok: bool = false
var _bgm_fallback_ok: bool = false
var _rebrand_ok: bool = false
var _title_fit_ok: bool = false
var _brand_leaks: Array[String] = []


func _ready() -> void:
	_hud = SolarisHud.new()
	_hud.name = "TestHud"
	add_child(_hud)
	_hud.show_playing(false, {}, &"blitz")
	_test_backdrop = SkyBackdrop.new()
	_test_backdrop.name = "TestSkyBackdrop"
	add_child(_test_backdrop)


func _process(_delta: float) -> void:
	_frames += 1
	if _stage == 0 and _frames == 2:
		var fake_win: Vector2i = Vector2i(1080, 2400)
		var fake_safe: Rect2i = Rect2i(Vector2i(24, 110), Vector2i(1080 - 48, 2400 - 110 - 96))
		_hud.safe_area.apply_safe_insets(fake_safe, fake_win)
		_stage = 1
		return

	if _stage == 1 and _frames == 4:
		var canvas_sz: Vector2 = get_viewport().get_visible_rect().size
		var insets: Vector4 = _hud.safe_area.last_applied_insets
		var expected_top_min: float = 110.0 * (canvas_sz.y / 2400.0)
		var expected_bot_min: float = 96.0 * (canvas_sz.y / 2400.0)
		_insets_ok = (
			insets.x >= 20.0
			and insets.y >= expected_top_min + 16.0
			and insets.z >= 20.0
			and insets.w >= expected_bot_min + 16.0
		)

		_no_clip = true
		for ctrl: Control in _hud.get_top_bar_controls():
			var rect: Rect2 = ctrl.get_global_rect()
			if rect.position.y < expected_top_min - 1.0 or rect.position.x < 0.0 or rect.end.x > canvas_sz.x + 1.0:
				_no_clip = false

		_min_font_px = _hud.get_all_labels_min_font_size()
		_font_floor_ok = (_min_font_px >= 22)

		_buttons_ok = true
		_bevel_zero_jitter = true
		_min_touch_seen = 999.0
		var btns: Array[Button] = _hud.get_hud_buttons()
		if btns.size() < 20:
			_buttons_ok = false
		for b: Button in btns:
			_min_touch_seen = minf(_min_touch_seen, minf(b.custom_minimum_size.x, b.custom_minimum_size.y))
			if b.mouse_filter != Control.MOUSE_FILTER_STOP or b.custom_minimum_size.x < 78.0 or b.custom_minimum_size.y < 78.0:
				_buttons_ok = false
			var sb_norm: StyleBoxFlat = b.get_theme_stylebox("normal") as StyleBoxFlat
			var sb_press: StyleBoxFlat = b.get_theme_stylebox("pressed") as StyleBoxFlat
			if sb_norm == null or sb_press == null:
				_bevel_zero_jitter = false
			else:
				var h_norm: float = UiStyles.get_style_vertical_chrome(sb_norm)
				var h_press: float = UiStyles.get_style_vertical_chrome(sb_press)
				if absf(h_norm - h_press) > 0.01:
					_bevel_zero_jitter = false

		# Verify ModalScrim sits strictly ABOVE SafeAreaContainer so Pause/Modals dim TopBar cleanly!
		var scrim: Node = _hud.get_node_or_null("ModalScrim")
		var modal_sa: Node = _hud.get_node_or_null("ModalSafeAreaContainer")
		_scrim_above_hud_ok = (
			scrim != null
			and modal_sa != null
			and scrim.get_index() > _hud.safe_area.get_index()
			and modal_sa.get_index() > scrim.get_index()
		)

		# Switch to tall 20:9 (720x1600) layout to verify 2x2 Arcade Modes & Campaign cards stay capped <= 310px!
		_hud.show_modes()
		_hud.settle_ui_transition_immediately()
		if modal_sa is Control:
			(modal_sa as Control).set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			(modal_sa as Control).size = Vector2(720.0, 1600.0)
		_stage = 2
		return

	if _stage == 2 and _frames == 6:
		var mp: ArcadeModesPanel = _hud.get_modes_panel()
		_modes_max_h = 0.0
		if mp != null:
			for c: Button in mp.get_mode_cards():
				_modes_max_h = maxf(_modes_max_h, c.size.y)
		_hud.show_world_map()
		_hud.settle_ui_transition_immediately()
		_stage = 3
		return

	if _stage == 3 and _frames == 8:
		var wm: WorldMapPanel = _hud.get_world_map_panel()
		_map_max_h = 0.0
		if wm != null:
			for c: Button in wm.get_medallion_buttons():
				_map_max_h = maxf(_map_max_h, c.size.y)
		_cards_capped_ok = (
			_modes_max_h >= 240.0 and _modes_max_h <= 310.0
			and _map_max_h >= 240.0 and _map_max_h <= 310.0
		)

		# Live shard-unlock refresh check inside Workshop Palettes tab!
		var orig_shards: int = SaveManager.sun_shards
		var orig_floors: int = SaveManager.best_floors
		SaveManager.best_floors = 4
		SaveManager.sun_shards = 20
		SaveManager.unlocked_palettes = [&"terracotta"]
		_hud.show_workshop(false, &"palettes")
		var before_obsidian_unlocked: bool = (&"obsidian" in SaveManager.unlocked_palettes)
		SaveManager.add_shards(90)
		var after_both_unlocked: bool = (&"aegean" in SaveManager.unlocked_palettes and &"obsidian" in SaveManager.unlocked_palettes)
		var pal_row: HBoxContainer = _hud.get("_workshop_palette_row") as HBoxContainer
		var live_cards_enabled: bool = true
		for c: Node in pal_row.get_children():
			if c is Button and (c as Button).disabled:
				live_cards_enabled = false
		_live_unlock_ok = (not before_obsidian_unlocked) and after_both_unlocked and live_cards_enabled
		SaveManager.sun_shards = orig_shards
		SaveManager.best_floors = orig_floors

		var icon_count: int = _hud.get_loaded_icon_count()
		var icons_ok: bool = (icon_count == 22)
		var audio_count: int = AudioManager.get_loaded_stream_count() if AudioManager != null else 0
		var wind_ded_ok: bool = AudioManager.is_wind_loop_dedicated() if AudioManager != null else false
		var audio_ok: bool = (audio_count == 22 and wind_ded_ok)
		var splash_clean_ok: bool = (
			_hud.get_splash_bg_color() == Color(0.0, 0.0, 0.0, 1.0)
			and _hud.get_splash_label_count() == 0
		)

		# Phase 8.5 assertions: concentric rings, shard fly-in teardown, optional BGM fallback
		var audit: Dictionary = _test_backdrop.get_ring_audit()
		_ring_audit_ok = (
			float(audit["pillar_min_r"]) >= 15.5
			and float(audit["pillar_max_r"]) <= 21.5
			and float(audit["pillar_min_angle_deg"]) >= 28.0
			and float(audit["pillar_max_title_top_y"]) <= -0.35
			and float(audit["cloud_min_r"]) >= 26.0
			and float(audit["cloud_max_r"]) <= 42.5
			and float(audit["radial_gap"]) >= 5.0
			and int(audit["pillar_draw_calls"]) == 1
			and int(audit["cloud_draw_calls"]) == 1
		)
		_test_backdrop.queue_free()

		_hud.spawn_shard_flyin(Vector3.ZERO, 3, false)
		var flyin_spawned: int = _hud.get_active_flyin_count()
		_hud.call("_clear_gameplay_ephemerals", true)
		var flyin_after_clear: int = _hud.get_active_flyin_count()
		_flyin_ok = (flyin_spawned == 3 and flyin_after_clear == 0)

		var resolved_arcade: StringName = AudioManager.set_music_track(&"bgm_arcade") if AudioManager != null else &""
		var resolved_fallback: StringName = AudioManager.set_music_track(&"missing_track_probe") if AudioManager != null else &""
		_bgm_fallback_ok = (resolved_arcade == &"bgm_arcade" and resolved_fallback == &"bgm_ambient")

		# Final Rebrand assertions: save path, zero player-facing Solaris/Spire/Solar strings, expected names, title fit!
		_brand_leaks.clear()
		var save_ok: bool = SaveManager.get_save_path().ends_with("tower_to_galaxy_save.json")
		var screens_to_scan: Array[String] = []
		_hud.show_title()
		_hud.settle_ui_transition_immediately()
		screens_to_scan.append_array(_hud.get_all_labels_text())
		var title_lbl: Label = _hud.get_title_crest_label()
		_title_fit_ok = (title_lbl != null and title_lbl.text == "TOWER TO GALAXY" and title_lbl.get_minimum_size().x <= 668.0)

		_hud.show_modes()
		_hud.settle_ui_transition_immediately()
		var modes_texts: Array[String] = _hud.get_all_labels_text()
		screens_to_scan.append_array(modes_texts)
		var has_star_blitz: bool = false
		for mt: String in modes_texts:
			if mt == "STAR\nBLITZ":
				has_star_blitz = true

		_hud.show_world_map()
		_hud.settle_ui_transition_immediately()
		var wm_scan: WorldMapPanel = _hud.get_world_map_panel()
		var has_zephyr_peak: bool = false
		var has_galaxy_finale: bool = false
		var has_starlit_coast: bool = false
		for wi: int in range(4):
			wm_scan.select_world(wi)
			var w_texts: Array[String] = _hud.get_all_labels_text()
			screens_to_scan.append_array(w_texts)
			for wt: String in w_texts:
				if wt.contains("STARLIT COAST"):
					has_starlit_coast = true
				elif wt == "Zephyr Peak":
					has_zephyr_peak = true
				elif wt == "Galaxy Finale":
					has_galaxy_finale = true

		_hud.show_workshop(false, &"palettes")
		_hud.settle_ui_transition_immediately()
		var ws_texts: Array[String] = _hud.get_all_labels_text()
		screens_to_scan.append_array(ws_texts)
		var has_sunset_pal: bool = false
		for wst: String in ws_texts:
			if wst == "SUNSET":
				has_sunset_pal = true

		_hud.show_settings()
		_hud.settle_ui_transition_immediately()
		var set_texts: Array[String] = _hud.get_all_labels_text()
		screens_to_scan.append_array(set_texts)

		for w_dict: Dictionary in LevelCatalog.get_worlds():
			screens_to_scan.append(str(w_dict.get("name", "")))
			screens_to_scan.append(str(w_dict.get("subtitle", "")))
		for l_dict: Dictionary in LevelCatalog.get_all_levels():
			screens_to_scan.append(str(l_dict.get("name", "")))
		for pid: StringName in [&"terracotta", &"aegean", &"obsidian"]:
			var pal_dict: Dictionary = PaletteCatalog.get("_palettes")[pid] as Dictionary
			screens_to_scan.append(str(pal_dict.get("display_name", "")))

		for s_txt: String in screens_to_scan:
			var low: String = s_txt.to_lower()
			if low.contains("solaris") or low.contains("spire") or low.contains("solar"):
				if s_txt not in _brand_leaks:
					_brand_leaks.append(s_txt)

		_rebrand_ok = (
			save_ok
			and _brand_leaks.is_empty()
			and has_star_blitz
			and has_starlit_coast
			and has_zephyr_peak
			and has_galaxy_finale
			and has_sunset_pal
		)

		var ok: bool = (
			_insets_ok
			and _no_clip
			and _font_floor_ok
			and _buttons_ok
			and _bevel_zero_jitter
			and _scrim_above_hud_ok
			and _cards_capped_ok
			and _live_unlock_ok
			and icons_ok
			and audio_ok
			and splash_clean_ok
			and _ring_audit_ok
			and _flyin_ok
			and _bgm_fallback_ok
			and _rebrand_ok
			and _title_fit_ok
		)
		print("HUD_SAFE_AREA_TEST | ok=%s | min_font=%dpx | min_touch=%.0fpx | insets_ok=%s | no_clip=%s | buttons_ok=%s | bevel_zero_jitter=%s | scrim_above=%s | cards_cap=%s (modes=%.0fpx map=%.0fpx) | live_unlock=%s | splash_black=%s | icons=%d/22 | audio=%d/22 | wind_ded=%s | ring_ok=%s (min_ang=%.1f gap=%.1f top_y=%.2f) | flyin=%s | bgm_fb=%s | rebrand=%s | title_fit=%s | leaks=%s" % [
			str(ok),
			_min_font_px,
			_min_touch_seen,
			str(_insets_ok),
			str(_no_clip),
			str(_buttons_ok),
			str(_bevel_zero_jitter),
			str(_scrim_above_hud_ok),
			str(_cards_capped_ok),
			_modes_max_h,
			_map_max_h,
			str(_live_unlock_ok),
			str(splash_clean_ok),
			icon_count,
			audio_count,
			str(wind_ded_ok),
			str(_ring_audit_ok),
			float(audit["pillar_min_angle_deg"]),
			float(audit["radial_gap"]),
			float(audit["pillar_max_title_top_y"]),
			str(_flyin_ok),
			str(_bgm_fallback_ok),
			str(_rebrand_ok),
			str(_title_fit_ok),
			str(_brand_leaks),
		])
		get_tree().quit(0 if ok else 1)
