extends Node
## Comprehensive v1.0.0 Polish, View Optimization, Settings v7 & Star Shard Continue QA Suite:
##   1) Schema v6 -> v7 migration preserving progress & volume slider linear-to-dB bus math (0% mute, 100% headroom)
##   2) Camera3D KEEP_WIDTH / KEEP_HEIGHT auto-switching across 540x960 (9:16), 450x1000 (20:9), 1280x720 (16:9), 2560x1080 (21:9)
##   3) Android GLES3 safety rule (MSAA strictly DISABLED on Android & whenever scaling_3d_scale < 1.0)
##   4) Drop Alignment Shadow auto-disabled inside OBELISK PRECISION (enabled elsewhere when setting is On)
##   5) Star Shard Continue: blocked at Floor 14, blocked in Campaign/Blitz/Obelisk, allowed at Floor 15+ in Endless/Gale,
##      floor-tiered cost (15/25/40) + 2x on Continue #2, hard-blocked after 2 uses, resets on Retry, insufficient shards disabled,
##      safe structural recovery resets combo to 0, freezes & shields surviving stack, zeroes sway, leaks 0 ghost drops
##   6) 3x Perfect stabilizer + 8-note pentatonic progression + 3D Best Line placement & pass trigger + Constellations at Mood 3.0/4.0.

var _main: Node3D
var _hud: SolarisHud
var _started: bool = false
var _quit_code: int = -1
var _quit_delay: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("V10_POLISH_TEST | ok=false | err=failed_load_main")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_hud = _main.get_node("SolarisHud") as SolarisHud


func _physics_process(_delta: float) -> void:
	if _quit_code >= 0:
		_quit_delay -= 1
		if _quit_delay <= 0:
			get_tree().quit(_quit_code)
		return
	if not _started:
		_started = true
		_run_all_checks()


func _run_all_checks() -> void:
	for _f: int in range(4):
		await get_tree().process_frame

	# Snapshot original save fields to restore cleanly at end
	var orig_shards: int = SaveManager.sun_shards
	var orig_best_score: int = SaveManager.best_score
	var orig_best_fl: int = SaveManager.best_endless_floors

	# 1. Schema v6 -> v7 migration & volume bus math
	var v6_payload: Dictionary = {
		"version": 6,
		"best_score": 5550,
		"best_floors": 19,
		"best_streak": 7,
		"sun_shards": 88,
		"active_palette": "aegean",
		"unlocked_palettes": ["terracotta", "aegean"],
		"display_mode": "windowed",
		"world_unlocked_max": [2, 5, 9, 13],
		"level_stars": {"1": 3},
	}
	var save_p: String = SaveManager.get_save_path()
	SaveManager.call("_ensure_desktop_save_dir")
	var sf: FileAccess = FileAccess.open(save_p, FileAccess.WRITE)
	sf.store_string(JSON.stringify(v6_payload))
	sf.close()
	SaveManager.load_progress()
	var v6_to_v7_ok: bool = (
		SaveManager.best_score == 5550
		and SaveManager.best_endless_floors == 19
		and SaveManager.sun_shards == 88
		and SaveManager.display_mode == "windowed"
		and SaveManager.camera_distance_mode == "classic"
		and SaveManager.drop_shadow_enabled == true
		and SaveManager.reduced_motion == false
		and is_equal_approx(SaveManager.music_volume, 1.0)
		and is_equal_approx(SaveManager.sfx_volume, 1.0)
	)
	var db_mus_100: float = AudioManager.linear_volume_to_bus_db(1.0, AudioManager.MUSIC_BUS_HEADROOM_DB)
	var db_mus_50: float = AudioManager.linear_volume_to_bus_db(0.5, AudioManager.MUSIC_BUS_HEADROOM_DB)
	var db_mus_0: float = AudioManager.linear_volume_to_bus_db(0.0, AudioManager.MUSIC_BUS_HEADROOM_DB)
	var db_sfx_100: float = AudioManager.linear_volume_to_bus_db(1.0, AudioManager.SFX_BUS_HEADROOM_DB)
	AudioManager.set_music_volume(0.0)
	var mus_idx: int = AudioServer.get_bus_index("Music")
	var mus_zero_muted: bool = (mus_idx < 0 or AudioServer.is_bus_mute(mus_idx))
	AudioManager.set_music_volume(1.0)
	var mus_full_unmuted: bool = (mus_idx < 0 or (not AudioServer.is_bus_mute(mus_idx) and absf(AudioServer.get_bus_volume_db(mus_idx) - (-6.0)) < 0.05))
	var audio_math_ok: bool = (
		absf(db_mus_100 - (-6.0)) < 0.01
		and db_mus_50 < db_mus_100
		and db_mus_0 <= -79.0
		and absf(db_sfx_100 - 0.0) < 0.01
		and mus_zero_muted
		and mus_full_unmuted
	)

	# 2. Dynamic Camera3D KEEP_WIDTH / KEEP_HEIGHT across 9:16, 20:9, 16:9, 21:9
	var cam: SpireCamera = _main.get_node("MainCamera") as SpireCamera
	var k_9x16: int = cam.apply_viewport_aspect_settings(Vector2(540.0, 960.0))
	var k_20x9: int = cam.apply_viewport_aspect_settings(Vector2(450.0, 1000.0))
	var k_16x9: int = cam.apply_viewport_aspect_settings(Vector2(1280.0, 720.0))
	var k_21x9: int = cam.apply_viewport_aspect_settings(Vector2(2560.0, 1080.0))
	var aspect_ok: bool = (
		k_9x16 == int(Camera3D.KEEP_WIDTH)
		and k_20x9 == int(Camera3D.KEEP_WIDTH)
		and k_16x9 == int(Camera3D.KEEP_HEIGHT)
		and k_21x9 == int(Camera3D.KEEP_HEIGHT)
	)

	# 3. Android GLES3 safety rule: MSAA strictly DISABLED on Android (all tiers) & whenever scale < 1.0
	var vp: Viewport = get_viewport()
	SaveManager.mobile_perf_tier = "battery"
	var g_bat: Dictionary = _main.call("apply_graphics_for_context", "Android", vp) as Dictionary
	SaveManager.mobile_perf_tier = "balanced"
	var g_bal: Dictionary = _main.call("apply_graphics_for_context", "Android", vp) as Dictionary
	SaveManager.mobile_perf_tier = "high"
	var g_hi: Dictionary = _main.call("apply_graphics_for_context", "Android", vp) as Dictionary
	SaveManager.desktop_quality = "low"
	var g_dlow: Dictionary = _main.call("apply_graphics_for_context", "Windows", vp) as Dictionary
	SaveManager.desktop_quality = "high"
	var g_dhi: Dictionary = _main.call("apply_graphics_for_context", "Windows", vp) as Dictionary
	var gles3_safety_ok: bool = (
		int(g_bat["msaa"]) == int(Viewport.MSAA_DISABLED) and is_equal_approx(float(g_bat["scale"]), 0.78)
		and int(g_bal["msaa"]) == int(Viewport.MSAA_DISABLED) and is_equal_approx(float(g_bal["scale"]), 0.90)
		and int(g_hi["msaa"]) == int(Viewport.MSAA_DISABLED) and is_equal_approx(float(g_hi["scale"]), 1.0)
		and int(g_dlow["msaa"]) == int(Viewport.MSAA_DISABLED) and is_equal_approx(float(g_dlow["scale"]), 0.85)
		and int(g_dhi["msaa"]) == int(Viewport.MSAA_2X) and is_equal_approx(float(g_dhi["scale"]), 1.0)
	)

	# 4. Drop Alignment Shadow auto-disabled inside OBELISK PRECISION
	SaveManager.drop_shadow_enabled = true
	_main.call("start_arcade_mode", &"endless", false)
	var shadow_endless: bool = bool(_main.call("is_drop_shadow_allowed"))
	_main.call("start_arcade_mode", &"obelisk", false)
	var shadow_obelisk: bool = bool(_main.call("is_drop_shadow_allowed"))
	SaveManager.drop_shadow_enabled = false
	_main.call("start_arcade_mode", &"endless", false)
	var shadow_off: bool = bool(_main.call("is_drop_shadow_allowed"))
	SaveManager.drop_shadow_enabled = true
	var drop_shadow_ok: bool = shadow_endless and (not shadow_obelisk) and (not shadow_off)

	# 5. Star Shard Continue eligibility, floor-tiered cost, 2x Continue #2, 2/run cap, insufficient shards & safe recovery!
	SaveManager.sun_shards = 120
	# Excluded modes must NEVER be eligible even at Floor 20
	_main.call("start_campaign_level", 1, false)
	_main.set("floor_count", 20)
	var c_camp: Dictionary = _main.call("get_continue_offer_state") as Dictionary
	_main.call("start_arcade_mode", &"blitz", false)
	_main.set("floor_count", 20)
	var c_blitz: Dictionary = _main.call("get_continue_offer_state") as Dictionary
	_main.call("start_arcade_mode", &"obelisk", false)
	_main.set("floor_count", 20)
	var c_ob: Dictionary = _main.call("get_continue_offer_state") as Dictionary

	# Endless Zenith: blocked at Floor 14, allowed at Floor 15/25/40 with tiered + 2x costs
	_main.call("start_arcade_mode", &"endless", false)
	_main.set("floor_count", 14)
	var c_fl14: Dictionary = _main.call("get_continue_offer_state") as Dictionary
	var cost_15_1: int = int(_main.call("get_continue_cost", 15, 0))
	var cost_15_2: int = int(_main.call("get_continue_cost", 15, 1))
	var cost_25_1: int = int(_main.call("get_continue_cost", 25, 0))
	var cost_25_2: int = int(_main.call("get_continue_cost", 25, 1))
	var cost_40_1: int = int(_main.call("get_continue_cost", 40, 0))
	var cost_40_2: int = int(_main.call("get_continue_cost", 40, 1))

	# Gale Trial eligible at Floor 16
	_main.call("start_arcade_mode", &"gale", false)
	_main.set("floor_count", 16)
	var c_gale16: Dictionary = _main.call("get_continue_offer_state") as Dictionary

	# Insufficient shards shows eligible=true, can_afford=false (disabled UI)
	SaveManager.sun_shards = 10
	var c_poor: Dictionary = _main.call("get_continue_offer_state") as Dictionary
	_hud.set_gameover_continue_offer(c_poor)
	var poor_btn: Button = _hud.get("_go_continue_btn") as Button
	var poor_ui_ok: bool = (poor_btn != null and poor_btn.visible and poor_btn.disabled)

	# Full Safe Structural Recovery + atomic shard deduction + cap after 2 continues + reset on Retry!
	SaveManager.sun_shards = 80
	_main.call("start_arcade_mode", &"endless", false)
	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var stack_ref: Array = _main.get("_stacked_blocks") as Array
	for fi: int in range(1, 16):
		var blk: TowerBlock = TowerBlock.new()
		blk.setup(TowerBlock.BlockTier.TERRACOTTA, fi, 0, false)
		tr.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, TowerBlock.HALF_HEIGHT + float(fi - 1) * TowerBlock.BLOCK_HEIGHT, 0.0))
		blk.reset_physics_interpolation()
		if fi <= 12:
			blk.freeze_settled()
		stack_ref.append(blk)
	# Give the top block slight sway velocity so we verify safe recovery freezes & stabilizes it!
	var top_before: TowerBlock = stack_ref[stack_ref.size() - 1] as TowerBlock
	top_before.angular_velocity = Vector3(0.0, 0.0, 0.5)
	_main.set("floor_count", 15)
	_main.set("streak", 5)
	_main.set("_summit_y", 15.0 * TowerBlock.BLOCK_HEIGHT)
	_main.call("_trigger_game_over")
	var shards_before_c1: int = SaveManager.sun_shards
	var cont1_ok: bool = bool(_main.call("activate_continue"))
	var shards_after_c1: int = SaveManager.sun_shards
	# Verify ghost drop blocked immediately after continue!
	_main.call("handle_primary_tap")
	var no_ghost_drop: bool = (_main.get("_active_block") == null and int(_main.get("state")) == 0)
	var recovery_ok: bool = (
		cont1_ok
		and (shards_before_c1 - shards_after_c1 == 15)
		and int(_main.get("streak")) == 0
		and int(_main.get("continues_used_this_run")) == 1
		and top_before.freeze
		and no_ghost_drop
	)
	# Trigger Game Over #2 -> Continue #2 costs 30 -> Trigger Game Over #3 -> Continue #3 MUST be blocked (cap 2/run)!
	_main.set("floor_count", 15)
	_main.call("_trigger_game_over")
	var shards_before_c2: int = SaveManager.sun_shards
	var cont2_ok: bool = bool(_main.call("activate_continue"))
	var shards_after_c2: int = SaveManager.sun_shards
	_main.set("floor_count", 15)
	_main.call("_trigger_game_over")
	var offer_after_2: Dictionary = _main.call("get_continue_offer_state") as Dictionary
	var cont3_blocked: bool = (not bool(offer_after_2["eligible"])) and (not bool(_main.call("activate_continue")))
	# Retry resets continues_used_this_run to 0!
	_main.call("restart_current_mode")
	var reset_ok: bool = (int(_main.get("continues_used_this_run")) == 0)

	var continue_ok: bool = (
		not bool(c_camp["eligible"])
		and not bool(c_blitz["eligible"])
		and not bool(c_ob["eligible"])
		and not bool(c_fl14["eligible"])
		and bool(c_gale16["eligible"])
		and cost_15_1 == 15 and cost_15_2 == 30
		and cost_25_1 == 25 and cost_25_2 == 50
		and cost_40_1 == 40 and cost_40_2 == 80
		and poor_ui_ok
		and recovery_ok
		and cont2_ok and (shards_before_c2 - shards_after_c2 == 30)
		and cont3_blocked
		and reset_ok
	)

	# 6. Pentatonic pitch climb + Constellations + 3D Best Line + 3x Stabilizer + Photo Mode toggle
	var p1: float = AudioManager.get_pentatonic_pitch_for_streak(1)
	var p5: float = AudioManager.get_pentatonic_pitch_for_streak(5)
	var p8: float = AudioManager.get_pentatonic_pitch_for_streak(8)
	var p20: float = AudioManager.get_pentatonic_pitch_for_streak(20)
	var pentatonic_ok: bool = (p1 < p5 and p5 < p8 and is_equal_approx(p8, p20))

	var sky_mood: SkyMood = _main.get_node("SkyMood") as SkyMood
	var sky_mat: ShaderMaterial = sky_mood.get("_sky_material") as ShaderMaterial
	sky_mood.set_mood_immediate(1.5)
	var c_m15: float = float(sky_mat.get_shader_parameter("constellation_intensity"))
	sky_mood.set_mood_immediate(3.0)
	var c_m30: float = float(sky_mat.get_shader_parameter("constellation_intensity"))
	sky_mood.set_mood_immediate(4.0)
	var c_m40: float = float(sky_mat.get_shader_parameter("constellation_intensity"))
	var constellation_ok: bool = (c_m15 < 0.01 and c_m30 >= 0.50 and c_m40 >= 0.99)

	SaveManager.best_endless_floors = 12
	_main.call("start_arcade_mode", &"endless", false)
	var bl: BestLineVfx = _main.get_node("BestLineVfx") as BestLineVfx
	var best_line_ok: bool = (bl.visible and bl.target_floor == 12 and absf(bl.position.y - (12.0 * TowerBlock.BLOCK_HEIGHT + 0.04)) < 0.05)

	# 3x Perfect Stabilizer tolerance recovery check
	_main.set("_support_width", 1.85)
	_main.set("_stabilizer_tolerance_bonus", 0.0)
	var m_before: Dictionary = _main.call("get_dynamic_margins", 1.85) as Dictionary
	_main.set("_stabilizer_tolerance_bonus", 0.07)
	var m_after: Dictionary = _main.call("get_dynamic_margins", 1.85) as Dictionary
	var stabilizer_ok: bool = float(m_after["max_save"]) > float(m_before["max_save"])

	# 7. Grounded Surface-Clipped Contact Shadow (zero mid-air overhang, hides on miss, gold rim on PERFECT)
	var ds: DropShadowVfx = _main.get_node("DropShadowVfx") as DropShadowVfx
	ds.update_shadow(true, Vector3(1.0, 4.0, 0.0), 1.90, Vector2.ZERO, 2.20, 2.20, 0.0, 0.20)
	var b_over: Dictionary = ds.get_clipped_bounds_for_test()
	ds.update_shadow(true, Vector3(3.0, 4.0, 0.0), 1.90, Vector2.ZERO, 2.20, 2.20, 0.0, 0.20)
	var b_miss: Dictionary = ds.get_clipped_bounds_for_test()
	ds.update_shadow(true, Vector3(0.05, 4.0, 0.02), 1.90, Vector2.ZERO, 2.20, 2.20, 0.0, 0.20)
	var b_perf: Dictionary = ds.get_clipped_bounds_for_test()
	var clipped_shadow_ok: bool = (
		bool(b_over["visible"])
		and float(b_over["max_x"]) <= 1.101
		and float(b_over["min_x"]) >= -1.101
		and float(b_over["overlap_x"]) < 1.25
		and (not bool(b_miss["visible"]))
		and bool(b_perf["visible"])
		and bool(b_perf["is_perfect"])
	)

	# 8. Universal Settings Everywhere & Non-Destructive Return Stack (Title, Modes, Map, Workshop, Pause)
	_main.call("enter_title", true)
	_hud.settle_ui_transition_immediately()
	_hud.show_settings(&"game", &"title")
	var ret_title_tag: StringName = _hud.get_settings_return_screen()
	_hud.close_settings()
	var ret_title_ok: bool = (ret_title_tag == &"title" and (_hud.get("_title_overlay") as Control).visible)

	_main.call("enter_modes")
	_hud.settle_ui_transition_immediately()
	_hud.show_settings(&"game", &"modes")
	var ret_modes_tag: StringName = _hud.get_settings_return_screen()
	_hud.close_settings()
	var ret_modes_ok: bool = (ret_modes_tag == &"modes" and (_hud.get("_modes_panel") as Control).visible)

	_main.call("enter_map")
	_hud.settle_ui_transition_immediately()
	_hud.show_settings(&"game", &"map")
	var ret_map_tag: StringName = _hud.get_settings_return_screen()
	_hud.close_settings()
	var ret_map_ok: bool = (ret_map_tag == &"map" and (_hud.get("_world_map") as Control).visible)

	_main.call("enter_title", true)
	_hud.show_workshop(false, &"palettes")
	_hud.settle_ui_transition_immediately()
	_hud.show_settings(&"game", &"workshop")
	var ret_ws_tag: StringName = _hud.get_settings_return_screen()
	_hud.close_settings()
	var ws_restored: bool = ((_hud.get("_workshop_overlay") as Control).visible and _hud.is_submodal_open())
	_hud.close_workshop()
	var ret_ws_ok: bool = (ret_ws_tag == &"workshop" and ws_restored and (_hud.get("_title_overlay") as Control).visible)

	_main.call("start_arcade_mode", &"endless", false)
	_main.call("set_paused", true)
	_hud.settle_ui_transition_immediately()
	_hud.show_settings(&"game", &"pause")
	var ret_pause_tag: StringName = _hud.get_settings_return_screen()
	_main.call("handle_back_navigation")
	var ret_pause_ok: bool = (
		ret_pause_tag == &"pause"
		and get_tree().paused
		and int(_main.get("app_flow")) == 5 # AppFlow.PAUSED
		and (_hud.get("_pause_overlay") as Control).visible
	)
	_main.call("set_paused", false)
	var universal_settings_ok: bool = ret_title_ok and ret_modes_ok and ret_map_ok and ret_ws_ok and ret_pause_ok

	# 9. Settings Tab Organization (Controls in GAME tab), Matching Teal+Gold Active Tabs, Zero Height Jump & Zero Disk Spam
	_main.call("enter_title", true)
	_hud.show_settings(&"game", &"title")
	_hud.settle_ui_transition_immediately()
	var ctrl_panel: Control = _hud.get("_settings_controls_panel") as Control
	var game_box: Control = _hud.get("_settings_game_box") as Control
	var ctrl_in_game_ok: bool = (ctrl_panel != null and game_box != null and ctrl_panel.get_parent() == game_box)

	var tab_g_btn: Button = _hud.get("_settings_tab_game_btn") as Button
	var tab_d_btn: Button = _hud.get("_settings_tab_display_btn") as Button
	var sb_g_active: StyleBoxFlat = tab_g_btn.get_theme_stylebox("normal") as StyleBoxFlat
	var card_h_game: float = (_hud.get("_settings_card") as Control).get_combined_minimum_size().y
	_hud.select_settings_tab(&"display")
	var sb_d_active: StyleBoxFlat = tab_d_btn.get_theme_stylebox("normal") as StyleBoxFlat
	var card_h_disp: float = (_hud.get("_settings_card") as Control).get_combined_minimum_size().y
	var tabs_match_ok: bool = (
		sb_g_active != null and sb_d_active != null
		and sb_g_active.bg_color.is_equal_approx(UiStyles.COL_TEAL_BTN)
		and sb_d_active.bg_color.is_equal_approx(UiStyles.COL_TEAL_BTN)
		and sb_g_active.border_color.is_equal_approx(UiStyles.COL_GOLD)
		and sb_d_active.border_color.is_equal_approx(UiStyles.COL_GOLD)
	)
	var no_height_jump_ok: bool = absf(card_h_game - card_h_disp) <= 1.0

	# Zero disk-write spam during live slider drag -> writes ONLY on drag_ended!
	var writes_before_drag: int = SaveManager.save_write_count
	for v_step: float in [80.0, 65.0, 50.0, 75.0, 95.0]:
		_hud.call("_on_music_slider_changed", v_step)
		_hud.call("_on_sfx_slider_changed", v_step)
	var writes_during_drag: int = SaveManager.save_write_count - writes_before_drag
	_hud.call("_on_volume_slider_drag_ended", true)
	var writes_after_end: int = SaveManager.save_write_count - writes_before_drag
	AudioManager.set_music_volume(1.0, false)
	AudioManager.set_sfx_volume(1.0, false)
	var no_disk_spam_ok: bool = (writes_during_drag == 0 and writes_after_end == 1)
	var settings_polish_ok: bool = ctrl_in_game_ok and tabs_match_ok and no_height_jump_ok and no_disk_spam_ok

	# 10. Automated UI Layout Overflow Assertion across 450x1000 (20:9), 540x960 (9:16), 1280x720 (16:9)
	# Note: project.godot uses viewport_width=720, viewport_height=1280, stretch=canvas_items, aspect=expand,
	# so logical canvas sizes are: 450x1000 -> 720x1600, 540x960 -> 720x1280, 1280x720 -> 1280x720!
	var overflow_violations: Array[String] = []
	var prev_red_motion: bool = SaveManager.reduced_motion
	var prev_disp_mode: String = SaveManager.display_mode
	SaveManager.reduced_motion = true
	SaveManager.display_mode = "fullscreen"
	_hud.call("_refresh_audio_buttons")
	var modal_sa: SafeAreaContainer = _hud.get("_modal_safe_area") as SafeAreaContainer
	var test_cases: Array[Dictionary] = [
		{"tag": "450x1000", "win": Vector2i(450, 1000), "logical": Vector2(720.0, 1600.0)},
		{"tag": "540x960",  "win": Vector2i(540, 960),  "logical": Vector2(720.0, 1280.0)},
		{"tag": "1280x720", "win": Vector2i(1280, 720), "logical": Vector2(1280.0, 720.0)},
	]
	for tc: Dictionary in test_cases:
		var sz: Vector2i = tc["win"] as Vector2i
		var lsz: Vector2 = tc["logical"] as Vector2
		var safe_r: Rect2i = Rect2i(0, 40 if sz.x < sz.y else 0, sz.x, sz.y - (70 if sz.x < sz.y else 0))
		_hud.safe_area.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_hud.safe_area.size = lsz
		if modal_sa != null:
			modal_sa.set_anchors_preset(Control.PRESET_TOP_LEFT)
			modal_sa.size = lsz
		_hud.safe_area.apply_safe_insets(safe_r, sz)
		for screen_tag: StringName in [&"title", &"modes", &"map", &"pause", &"settings_game", &"settings_display"]:
			match screen_tag:
				&"title":
					_main.call("enter_title", true)
				&"modes":
					_main.call("enter_modes")
				&"map":
					_main.call("enter_map")
				&"pause":
					_main.call("start_arcade_mode", &"endless", false)
					_main.call("set_paused", true)
				&"settings_game":
					_main.call("set_paused", false)
					_hud.show_settings(&"game", &"title")
				&"settings_display":
					_hud.show_settings(&"display", &"title")
			_hud.settle_ui_transition_immediately()
			await get_tree().process_frame
			await get_tree().process_frame
			var ov: Dictionary = _hud.check_visible_buttons_no_overflow()
			if not bool(ov["ok"]):
				for v_str: Variant in (ov["violations"] as Array):
					overflow_violations.append("%s/%s:%s" % [str(tc["tag"]), String(screen_tag), str(v_str)])
	_main.call("set_paused", false)
	SaveManager.reduced_motion = prev_red_motion
	SaveManager.display_mode = prev_disp_mode
	var layout_overflow_ok: bool = overflow_violations.is_empty()

	# 11. Deep Rendering & Performance Optimizations: 20-floor culling + Zoom-Out restore + SkyBackdrop GI + Quality Scaling
	_main.call("start_arcade_mode", &"endless", false)
	var cull_tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var cull_stack: Array = _main.get("_stacked_blocks") as Array
	for ci: int in range(1, 21):
		var cblk: TowerBlock = TowerBlock.new()
		cblk.setup(TowerBlock.BlockTier.TERRACOTTA, ci, 0, false)
		cull_tr.add_child(cblk)
		cblk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, TowerBlock.HALF_HEIGHT + float(ci - 1) * TowerBlock.BLOCK_HEIGHT, 0.0))
		cblk.reset_physics_interpolation()
		if ci <= 16:
			cblk.freeze_settled()
		cull_stack.append(cblk)
	var cull_climb: Dictionary = _main.call("update_tower_culling", false) as Dictionary
	var cull_zoomout: Dictionary = _main.call("update_tower_culling", true) as Dictionary
	var bd_audit: Dictionary = (_main.get_node("SkyBackdrop") as SkyBackdrop).get_ring_audit()
	var perf_opt_ok: bool = (
		int(cull_climb["total"]) == 20
		and int(cull_climb["shadow_casters"]) == 6
		and int(cull_climb["visible"]) == 13
		and int(cull_zoomout["visible"]) == 20
		and bool(bd_audit["pillars_shadow_off"])
		and bool(bd_audit["clouds_shadow_off"])
		and bool(bd_audit["pillars_gi_disabled"])
		and bool(bd_audit["clouds_gi_disabled"])
		and not bool(g_bat["glow_enabled"])
		and not bool(g_bat["fog_enabled"])
		and float(g_bat["shadow_dist"]) <= 28.0
		and int(g_bat["shadow_atlas"]) == 1024
		and bool(g_dhi["glow_enabled"])
		and bool(g_dhi["fog_enabled"])
		and int(g_dhi["shadow_atlas"]) == 2048
	)

	# Restore original save values cleanly
	SaveManager.sun_shards = orig_shards
	SaveManager.best_score = orig_best_score
	SaveManager.best_endless_floors = orig_best_fl
	SaveManager.mobile_perf_tier = "balanced"
	SaveManager.desktop_quality = "high"
	SaveManager.save_progress()

	var ok: bool = (
		v6_to_v7_ok
		and audio_math_ok
		and aspect_ok
		and gles3_safety_ok
		and drop_shadow_ok
		and continue_ok
		and pentatonic_ok
		and constellation_ok
		and best_line_ok
		and stabilizer_ok
		and clipped_shadow_ok
		and universal_settings_ok
		and settings_polish_ok
		and layout_overflow_ok
		and perf_opt_ok
	)
	print("V10_POLISH_TEST | ok=%s | v7_mig=%s | audio_db=%s | aspect=%s | gles3_safe=%s | shadow=%s | clip_shd=%s | continue=%s | pentatonic=%s | constell=%s | best_line=%s | stab=%s | univ_set=%s | set_pol=%s | no_ovf=%s (%s) | perf_opt=%s" % [
		str(ok),
		str(v6_to_v7_ok),
		str(audio_math_ok),
		str(aspect_ok),
		str(gles3_safety_ok),
		str(drop_shadow_ok),
		str(clipped_shadow_ok),
		str(continue_ok),
		str(pentatonic_ok),
		str(constellation_ok),
		str(best_line_ok),
		str(stabilizer_ok),
		str(universal_settings_ok),
		str(settings_polish_ok),
		str(layout_overflow_ok),
		str(overflow_violations),
		str(perf_opt_ok),
	])
	var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null:
		we.environment = null
	_main.queue_free()
	_quit_code = 0 if ok else 1
	_quit_delay = 3
