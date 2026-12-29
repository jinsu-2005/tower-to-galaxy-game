extends Node
## Comprehensive Phase 7.5 Automated QA Suite covering:
##   1) Independent Per-World Campaign Openers (L1, L5, L9, L13 unlocked immediately; beating L5 unlocks L6 only)
##   2) All 4 Instant Arcade Modes (Endless Zenith, Gale Trial Wind on Floor 1, Obelisk Precision 1.85m on Floor 1,
##      Solar Blitz 60s countdown + +3.0s Perfect bonus + -5.0s miss penalty w/ immediate crane reload + 0.0s finish)
##   3) Circular Power-Up Touch Isolation (pressing HUD circular power-up blocks stray block drop!)
##   4) Android Back-Button Stack including MODES screen (Modes->Title, Blitz GameOver->Modes, Title->Quit).

var _main: Node3D
var _hud: SolarisHud
var _stage: int = 0
var _frames: int = 0
var _wait: int = 0
var _quit_code: int = -1
var _quit_delay: int = 0

var _openers_ok: bool = false
var _v5_self_heal_ok: bool = false
var _powerup_guards_ok: bool = false
var _pause_preserve_ok: bool = false
var _modes_setup_ok: bool = false
var _hud_isolation_ok: bool = false
var _blitz_perfect_bonus_ok: bool = false
var _blitz_miss_reload_ok: bool = false
var _blitz_timeout_ok: bool = false
var _back_stack_ok: bool = false
var _victory_autoflow_ok: bool = false

var _blitz_time_before_perfect: float = 0.0
var _blitz_time_before_miss: float = 0.0


func _ready() -> void:
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("PHASE75_TEST | ok=false | err=failed_load_main")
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
	if not is_instance_valid(_main) or not is_instance_valid(_hud):
		return

	_frames += 1
	if _frames > 1200:
		print("PHASE75_TEST | ok=false | timeout=true | stage=%d | flow=%d | state=%d | blitz=%.2f" % [
			_stage, int(_main.get("app_flow")), int(_main.get("state")), float(_main.get("blitz_time_left"))
		])
		get_tree().quit(1)
		return

	match _stage:
		0:
			# 0. Schema v4 -> v5 Self-Heal & Round-Trip Persistence Check!
			# Simulates the exact corrupted v4 save observed on Moto G57 Power ([4,8,12,13] w/ only L4=1★)
			var corrupt_v4: Dictionary = {
				"version": 4,
				"highest_unlocked_level": 13,
				"world_unlocked_max": [4, 8, 12, 13],
				"level_stars": {"4": 1},
				"sun_shards": 52,
			}
			var save_p: String = SaveManager.get_save_path()
			SaveManager.call("_ensure_desktop_save_dir")
			var f: FileAccess = FileAccess.open(save_p, FileAccess.WRITE)
			f.store_string(JSON.stringify(corrupt_v4))
			f.close()
			SaveManager.load_progress()
			var healed_arr_ok: bool = (
				SaveManager.world_unlocked_max == [1, 5, 9, 13]
				and SaveManager.highest_unlocked_level == 1
				and SaveManager.is_level_unlocked(4) # Preserves earned L4!
				and SaveManager.get_level_stars(4) == 1
				and not SaveManager.is_level_unlocked(2)
				and not SaveManager.is_level_unlocked(3)
				and not SaveManager.is_level_unlocked(6)
				and not SaveManager.is_level_unlocked(10)
			)
			# Clear L1 with minimal score (600) -> MUST still award >= 1★, unlock L2, and survive save->load!
			var l1_stars: int = LevelCatalog.evaluate_stars(1, 600, 6)
			var l1_rec: Dictionary = SaveManager.record_campaign_victory(1, 600, 6, 0, l1_stars)
			var new_unl_id: int = int(l1_rec.get("newly_unlocked_level", 0))
			# Phase 8.5: Verify Victory UNLOCKED badge + 3.5s auto-continue start/cancel + Map pulse consumption!
			_hud.call("_on_campaign_victory", 1, 600, 6, 0, l1_stars, int(l1_rec.get("reward_shards", 0)), true)
			_hud.settle_ui_transition_immediately()
			var badge_ok: bool = (_hud.get_victory_unlock_badge_text() == "UNLOCKED: LVL 02")
			_hud.set("_vic_anim_elapsed", 2.0)
			_hud.call("_process_victory_stars", 0.016)
			var auto_started: bool = _hud.is_victory_auto_continue_active()
			_hud.cancel_victory_auto_continue()
			var auto_cancelled: bool = not _hud.is_victory_auto_continue_active()
			_hud.show_world_map()
			var pulse_cleared: bool = (SaveManager.last_newly_unlocked_level == 0)
			_victory_autoflow_ok = (new_unl_id == 2 and badge_ok and auto_started and auto_cancelled and pulse_cleared)
			SaveManager.load_progress()
			_v5_self_heal_ok = (
				healed_arr_ok
				and l1_stars == 1
				and SaveManager.get_level_stars(1) == 1
				and SaveManager.world_unlocked_max == [2, 5, 9, 13]
				and SaveManager.is_level_unlocked(2)
				and not SaveManager.is_level_unlocked(3)
			)

			# 1. Independent Per-World Campaign Openers check!
			SaveManager.level_stars.clear()
			SaveManager.world_unlocked_max = [1, 5, 9, 13]
			var init_open: bool = (
				SaveManager.is_level_unlocked(1)
				and SaveManager.is_level_unlocked(5)
				and SaveManager.is_level_unlocked(9)
				and SaveManager.is_level_unlocked(13)
				and not SaveManager.is_level_unlocked(2)
				and not SaveManager.is_level_unlocked(6)
				and not SaveManager.is_level_unlocked(10)
				and not SaveManager.is_level_unlocked(14)
			)
			SaveManager.record_campaign_victory(5, 3200, 10, 4, 2)
			var w2_prog_only: bool = (
				SaveManager.is_level_unlocked(6)
				and not SaveManager.is_level_unlocked(2)
				and not SaveManager.is_level_unlocked(10)
			)
			_openers_ok = init_open and w2_prog_only

			# 2. Verify Modes screen Back navigation + Gale Trial + Obelisk Precision Floor 1 setup!
			_hud.skip_splash()
			_main.call("enter_modes")
			var modes_vis: bool = _hud.is_modes_visible()
			var back_from_modes: StringName = _main.call("handle_back_navigation") as StringName

			_main.call("start_arcade_mode", &"gale", false)
			var gale_ok: bool = (float(_main.get("_wind_max")) >= 1.90)

			_main.call("start_arcade_mode", &"obelisk", false)
			var obelisk_ok: bool = (int(_main.get("_next_tier")) == int(TowerBlock.BlockTier.OBELISK))

			_modes_setup_ok = modes_vis and back_from_modes == &"modes_to_title" and gale_ok and obelisk_ok

			# 3. Verify Power-Up Non-Waste Guards & Pause/Resume Preservation!
			SaveManager.chrono_calm_charges = 2
			SaveManager.golden_brace_charges = 2
			_main.call("start_arcade_mode", &"blitz", false)
			_main.set("_input_lock_timer", 0.0)
			# BRACE on Floor 0 must refuse & NOT spend charge!
			var brace_fl0_blocked: bool = (not bool(_main.call("activate_golden_brace"))) and SaveManager.golden_brace_charges == 2
			# SLOW-MO while AIMING succeeds, then Pause -> Resume preserves _chrono_remaining!
			_main.set("_hud_touch_guard_timer", 0.0)
			var chrono_aim_ok: bool = bool(_main.call("activate_chrono_calm")) and SaveManager.chrono_calm_charges == 1
			var rem_before_pause: float = float(_main.get("_chrono_remaining"))
			_main.call("set_paused", true)
			_main.call("set_paused", false)
			var rem_after_pause: float = float(_main.get("_chrono_remaining"))
			var chrono_pause_ok: bool = absf(rem_before_pause - rem_after_pause) < 0.001 and rem_after_pause > 3.5
			# Second SLOW-MO while active must refuse & NOT spend charge!
			var chrono_dup_blocked: bool = (not bool(_main.call("activate_chrono_calm"))) and SaveManager.chrono_calm_charges == 1
			# Start fresh Blitz run to test mid-drop SLOW-MO guard + mid-drop Pause preservation + HUD touch isolation!
			_main.call("start_arcade_mode", &"blitz", false)
			_main.set("_input_lock_timer", 0.0)
			_hud.hud_touch_consumed.emit()
			_main.call("handle_primary_tap")
			_hud_isolation_ok = (int(_main.get("state")) == 0 and _main.get("_active_block") == null)
			_powerup_guards_ok = brace_fl0_blocked and chrono_aim_ok and chrono_dup_blocked
			_pause_preserve_ok = chrono_pause_ok
			_wait = 16
			_stage = 1

		1:
			# Drop 1 dead-center Perfect block in Solar Blitz -> also test mid-drop Pause preservation & mid-drop SLOW-MO guard!
			_wait -= 1
			if _wait <= 0 and int(_main.get("state")) == 0:
				var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
				crane.set_swing_frozen(true, 0.0)
				_blitz_time_before_perfect = float(_main.get("blitz_time_left"))
				_main.call("handle_primary_tap")
				# Block is now DROPPING (state == 1): SLOW-MO MUST refuse, and Pause->Resume MUST keep state == DROPPING!
				var mid_drop_chrono_blocked: bool = (not bool(_main.call("activate_chrono_calm"))) and SaveManager.chrono_calm_charges == 1
				_main.call("set_paused", true)
				_main.call("set_paused", false)
				var mid_drop_state_ok: bool = (int(_main.get("state")) == 1) # Still DROPPING!
				_powerup_guards_ok = _powerup_guards_ok and mid_drop_chrono_blocked
				_pause_preserve_ok = _pause_preserve_ok and mid_drop_state_ok
				_stage = 2

		2:
			if int(_main.get("floor_count")) >= 1 and int(_main.get("state")) == 0:
				# BRACE on Floor 1 (only 1 dynamic block) must ALSO refuse & NOT spend charge!
				var brace_fl1_blocked: bool = (not bool(_main.call("activate_golden_brace"))) and SaveManager.golden_brace_charges == 2
				_powerup_guards_ok = _powerup_guards_ok and brace_fl1_blocked
				var t_after: float = float(_main.get("blitz_time_left"))
				_blitz_perfect_bonus_ok = (t_after > _blitz_time_before_perfect + 1.5)
				_wait = 16
				_stage = 3

		3:
			# Drop 1 deliberate wide miss (42 deg) in Solar Blitz -> must deduct -5.0s & reload crane (NOT Game Over!)
			_wait -= 1
			if _wait <= 0 and int(_main.get("state")) == 0:
				var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
				crane.set_swing_frozen(true, 42.0)
				_blitz_time_before_miss = float(_main.get("blitz_time_left"))
				_main.call("handle_primary_tap")
				_stage = 4

		4:
			var reloads: int = int(_main.get("_blitz_missed_reloads"))
			if reloads >= 1 and int(_main.get("app_flow")) == 4 and int(_main.get("state")) == 0:
				var t_after_miss: float = float(_main.get("blitz_time_left"))
				var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
				_blitz_miss_reload_ok = (
					t_after_miss <= _blitz_time_before_miss - 4.5
					and crane.has_payload()
				)
				# Now fast-forward Blitz clock to 0.05s to verify clean 0.0s finish!
				_main.set("blitz_time_left", 0.05)
				_stage = 5

		5:
			if int(_main.get("app_flow")) == 6: # AppFlow.GAMEOVER
				_blitz_timeout_ok = (
					float(_main.get("blitz_time_left")) <= 0.001
					and SaveManager.best_blitz_score > 0
				)
				var b_sum: StringName = _main.call("handle_back_navigation") as StringName # Blitz GameOver -> Modes
				var b_modes: StringName = _main.call("handle_back_navigation") as StringName # Modes -> Title
				var b_title: StringName = _main.call("handle_back_navigation") as StringName # Title -> Quit
				_back_stack_ok = (
					b_sum == &"summary_to_modes"
					and b_modes == &"modes_to_title"
					and b_title == &"title_quit"
				)

				var ok: bool = (
					_v5_self_heal_ok
					and _openers_ok
					and _powerup_guards_ok
					and _pause_preserve_ok
					and _modes_setup_ok
					and _hud_isolation_ok
					and _blitz_perfect_bonus_ok
					and _blitz_miss_reload_ok
					and _blitz_timeout_ok
					and _back_stack_ok
					and _victory_autoflow_ok
				)
				print("PHASE75_TEST | ok=%s | v5_heal=%s | openers=%s | pu_guards=%s | pause_pres=%s | modes_setup=%s | hud_isolation=%s | blitz_plus3=%s | blitz_miss_reload=%s | blitz_timeout=%s | back_stack=%s | vic_autoflow=%s" % [
					str(ok),
					str(_v5_self_heal_ok),
					str(_openers_ok),
					str(_powerup_guards_ok),
					str(_pause_preserve_ok),
					str(_modes_setup_ok),
					str(_hud_isolation_ok),
					str(_blitz_perfect_bonus_ok),
					str(_blitz_miss_reload_ok),
					str(_blitz_timeout_ok),
					str(_back_stack_ok),
					str(_victory_autoflow_ok),
				])
				var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
				if we != null:
					we.environment = null
				_main.queue_free()
				_quit_code = 0 if ok else 1
				_quit_delay = 3
