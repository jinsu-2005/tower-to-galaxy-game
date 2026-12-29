extends Node
## Comprehensive headless Phase 7 QA suite covering:
##   1) Full Android Back-button navigation across every screen (Splash/Settings/Workshop/Map/Playing/Pause/Summary/Title)
##   2) Campaign Level 1 completion (6 floors) -> 5x Solar Overdrive -> 3★ Victory + shard reward persistence + Level 2 unlock
##   3) Wind Gust mid-air lateral drift + immediate first-contact cutoff + WIND MASTER! high-wind Perfect
##   4) Dynamic supporting-width physics math for narrow 1.85m block_obelisk vs 2.20m vs 2.45m,
##      plus block_anchor heavy mass/damping & block_prism +5/+10 shard award
##   5) Workshop Power-Up purchase (Chrono Calm 12✦, Golden Brace 18✦), 50% slow-mo activation,
##      in-place top-3 Golden Brace freeze (0 teleport), and max-1-use-per-run enforcement.

var _main: Node3D
var _hud: SolarisHud
var _stage: int = 0
var _frames: int = 0
var _drops: int = 0
var _wait: int = 0
var _quit_code: int = -1
var _quit_delay: int = 0

var _back_nav_ok: bool = false
var _overdrive_ok: bool = false
var _campaign_vic_ok: bool = false
var _wind_drift_seen: bool = false
var _wind_cutoff_ok: bool = false
var _wind_master_ok: bool = false
var _obelisk_math_ok: bool = false
var _anchor_prism_ok: bool = false
var _powerups_ok: bool = false
var _endless_bonus_ok: bool = false

var _lvl1_shards_before: int = 0
var _wind_test_block: TowerBlock = null
var _prism_shards_before: int = 0
var _brace_ref_xz: Vector2 = Vector2.ZERO


func _ready() -> void:
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("PHASE7_TEST | ok=false | err=failed_load_main")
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
	if _frames > 1500:
		print("PHASE7_TEST | ok=false | timeout=true | stage=%d | flow=%d | state=%d | floors=%d" % [
			_stage, int(_main.get("app_flow")), int(_main.get("state")), int(_main.get("floor_count"))
		])
		get_tree().quit(1)
		return

	match _stage:
		0:
			# 1. Test COMPLETE Android Back-Button Navigation Stack!
			var b1: StringName = _main.call("handle_back_navigation") as StringName # splash -> title
			_hud.show_settings()
			var b2: StringName = _main.call("handle_back_navigation") as StringName # settings -> title
			_hud.show_workshop(false, &"powerups")
			var b3: StringName = _main.call("handle_back_navigation") as StringName # workshop -> title
			_main.call("enter_map")
			var map_vis: bool = _hud.is_world_map_visible()
			var b4: StringName = _main.call("handle_back_navigation") as StringName # map -> title
			_main.call("start_campaign_level", 1, false)
			var b5: StringName = _main.call("handle_back_navigation") as StringName # playing -> pause
			var b6: StringName = _main.call("handle_back_navigation") as StringName # pause -> playing
			_back_nav_ok = (
				b1 == &"splash_to_title"
				and b2 == &"close_submodal"
				and b3 == &"close_submodal"
				and map_vis
				and b4 == &"map_to_title"
				and b5 == &"playing_to_pause"
				and b6 == &"pause_to_playing"
			)

			# Reset Level 1 stars for deterministic 3★ first-clear shard reward verification
			SaveManager.level_stars.erase("1")
			SaveManager.level_best_scores.erase("1")
			SaveManager.world_unlocked_max = [1, 5, 9, 13]
			_lvl1_shards_before = SaveManager.sun_shards
			_main.call("start_campaign_level", 1, false)
			_drops = 0
			_wait = 0
			_stage = 1

		1:
			# 2. Complete Campaign Level 1 (6 centered Perfect drops) -> verify 5x Solar Overdrive & 3★ Victory!
			var flow: int = int(_main.get("app_flow"))
			var st: int = int(_main.get("state"))
			var fc: int = int(_main.get("floor_count"))
			if fc == 5 and st == 0:
				var od_active: bool = bool(_main.get("overdrive_active"))
				var guide: OverdriveGuideVfx = _main.get_node("OverdriveGuideVfx") as OverdriveGuideVfx
				if od_active and _hud.is_overdrive_frame_visible() and guide.visible:
					_overdrive_ok = true

			if flow == 7: # AppFlow.VICTORY
				var stars: int = SaveManager.get_level_stars(1)
				var unlocked_l2: bool = SaveManager.is_level_unlocked(2)
				var shards_gained: int = SaveManager.sun_shards - _lvl1_shards_before
				var back_to_map: StringName = _main.call("handle_back_navigation") as StringName
				_campaign_vic_ok = (
					stars == 3
					and unlocked_l2
					and shards_gained >= 14
					and _hud.is_world_map_visible()
					and back_to_map == &"summary_to_map"
				)
				# Proceed to Stage 2: Wind Gust Mid-Air Drift & First-Contact Cutoff!
				_main.call("start_campaign_level", 5, false) # World 2 First Breeze
				_main.call("set_manual_wind_for_test", 1.80)
				_wait = 12
				_stage = 2
				return

			if st == 0 and _drops == fc:
				_wait += 1
				if _wait >= 12:
					_wait = 0
					var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
					crane.set_swing_frozen(true, 0.0)
					_main.call("handle_primary_tap")
					if int(_main.get("state")) == 1:
						_drops += 1

		2:
			# Drop 1 block straight down under strong +1.80 wind -> verify mid-air drift AND first-contact cutoff!
			_wait -= 1
			if _wait <= 0 and int(_main.get("state")) == 0:
				var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
				crane.set_swing_frozen(true, 0.0)
				_main.call("handle_primary_tap")
				_wind_test_block = _main.get("_active_block") as TowerBlock
				_stage = 3

		3:
			if is_instance_valid(_wind_test_block):
				if not _wind_test_block.has_contacted and _wind_test_block.linear_velocity.x > 0.14:
					_wind_drift_seen = true
				if _wind_test_block.has_contacted:
					_wind_cutoff_ok = (_wind_test_block.wind_was_cutoff and absf(_wind_test_block.get_active_midair_wind()) < 0.0001)
			if int(_main.get("floor_count")) >= 1 and int(_main.get("state")) == 0:
				# Drop 2nd block upwind (-2.35 deg) under +1.45 wind so drift lands dead-center -> WIND MASTER!
				_main.call("set_manual_wind_for_test", 1.45)
				_wait = 12
				_stage = 4

		4:
			_wait -= 1
			if _wait <= 0 and int(_main.get("state")) == 0:
				var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
				# Aim upwind of the actual landed Floor 1 summit_x so +1.45 wind carries Floor 2 dead-center -> WIND MASTER!
				var summit_xz: Vector2 = _main.get("_summit_center_xz") as Vector2
				var spawn_x: float = summit_xz.x - 0.175
				var aim_deg: float = rad_to_deg(asin(clampf(spawn_x / 5.395, -0.4, 0.4)))
				crane.set_swing_frozen(true, aim_deg)
				_main.call("handle_primary_tap")
				_stage = 5

		5:
			if int(_main.get("floor_count")) >= 2 and int(_main.get("state")) == 0:
				_wind_master_ok = bool(_main.get("_last_wind_master_triggered"))
				# Stage 6: Test Dynamic Width Math (1.85m Obelisk vs 2.20m vs 2.45m), Anchor & Prism, Power-Ups!
				_run_special_blocks_and_powerup_checks()
				_stage = 6

		6:
			# Wait for Prism block dropped in Stage 6 to settle and verify +5 shard award + Golden Brace freeze!
			if int(_main.get("floor_count")) >= 2 and int(_main.get("state")) == 0:
				var shard_gain: int = SaveManager.sun_shards - _prism_shards_before
				var stacked: Array = _main.get("_stacked_blocks") as Array
				var top_blk: TowerBlock = stacked[stacked.size() - 1] as TowerBlock
				_brace_ref_xz = Vector2(top_blk.global_position.x, top_blk.global_position.z)

				# Activate Golden Brace (locks top dynamic blocks in place, max 1 use per run!)
				var brace1: bool = bool(_main.call("activate_golden_brace"))
				var brace2: bool = bool(_main.call("activate_golden_brace")) # must be false!
				var after_xz: Vector2 = Vector2(top_blk.global_position.x, top_blk.global_position.z)
				var no_teleport: bool = (_brace_ref_xz.distance_to(after_xz) < 0.002)
				var top_frozen: bool = top_blk.freeze

				# Verify Endless floor bonus formula
				_endless_bonus_ok = (SaveManager.compute_endless_floor_bonus(0) == 0 and SaveManager.compute_endless_floor_bonus(6) == 2 and SaveManager.compute_endless_floor_bonus(12) == 4)

				_anchor_prism_ok = _anchor_prism_ok and (shard_gain >= 5)
				_powerups_ok = _powerups_ok and brace1 and (not brace2) and no_teleport and top_frozen

				# Verify Title Quit back action cleanly at the end
				_main.call("return_to_title")
				var title_back: StringName = _main.call("handle_back_navigation") as StringName
				_back_nav_ok = _back_nav_ok and (title_back == &"title_quit")

				var ok: bool = (
					_back_nav_ok
					and _overdrive_ok
					and _campaign_vic_ok
					and _wind_drift_seen
					and _wind_cutoff_ok
					and _wind_master_ok
					and _obelisk_math_ok
					and _anchor_prism_ok
					and _powerups_ok
					and _endless_bonus_ok
				)
				print("PHASE7_TEST | ok=%s | back_nav=%s | overdrive=%s | campaign_vic=%s | wind_drift=%s | wind_cutoff=%s | wind_master=%s | obelisk_math=%s | anchor_prism=%s | powerups=%s | endless_bonus=%s" % [
					str(ok),
					str(_back_nav_ok),
					str(_overdrive_ok),
					str(_campaign_vic_ok),
					str(_wind_drift_seen),
					str(_wind_cutoff_ok),
					str(_wind_master_ok),
					str(_obelisk_math_ok),
					str(_anchor_prism_ok),
					str(_powerups_ok),
					str(_endless_bonus_ok),
				])
				var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
				if we != null:
					we.environment = null
				_main.queue_free()
				_quit_code = 0 if ok else 1
				_quit_delay = 3


func _run_special_blocks_and_powerup_checks() -> void:
	# 1. Dynamic supporting-width math check (1.85m Obelisk vs 2.20m Standard vs 2.45m Crown)
	_main.set("_support_width", 2.45)
	var m_crown: Dictionary = _main.call("get_dynamic_margins", 2.45) as Dictionary
	_main.set("_support_width", 2.20)
	var m_std: Dictionary = _main.call("get_dynamic_margins", 2.20) as Dictionary
	_main.set("_support_width", 1.85)
	var m_ob: Dictionary = _main.call("get_dynamic_margins", 1.85) as Dictionary

	# Verify Obelisk collider exact dimensions (1.85x0.95x1.85, uniform 1:1:1 scale) & Anchor physics
	var ob_blk: TowerBlock = TowerBlock.new()
	ob_blk.setup(TowerBlock.BlockTier.OBELISK, 1, 0, false)
	var ob_col: CollisionShape3D = ob_blk.get_node("BoxCollision") as CollisionShape3D
	var ob_box: BoxShape3D = ob_col.shape as BoxShape3D
	var ob_collider_ok: bool = ob_box.size.is_equal_approx(Vector3(1.85, 0.95, 1.85)) and ob_col.scale.is_equal_approx(Vector3.ONE)
	ob_blk.free()

	var an_blk: TowerBlock = TowerBlock.new()
	an_blk.setup(TowerBlock.BlockTier.ANCHOR, 1, 0, false)
	var anchor_phys_ok: bool = (an_blk.mass > 4.0 and an_blk.angular_damp > 1.5 and is_equal_approx(an_blk.block_width, 2.20))
	an_blk.free()

	_obelisk_math_ok = (
		ob_collider_ok
		and float(m_ob["perfect_window"]) < float(m_std["perfect_window"])
		and float(m_ob["max_save"]) < float(m_std["max_save"])
		and float(m_std["max_save"]) < float(m_crown["max_save"])
	)
	_anchor_prism_ok = anchor_phys_ok

	# 2. Workshop Power-Up purchase + Chrono Calm 50% slow-mo + max 1/run limit!
	SaveManager.chrono_calm_charges = 0
	SaveManager.golden_brace_charges = 0
	SaveManager.add_shards(40)
	var s_before_buy: int = SaveManager.sun_shards
	var bought_c: bool = SaveManager.buy_powerup(&"chrono_calm")
	var bought_b: bool = SaveManager.buy_powerup(&"golden_brace")
	var cost_deducted: bool = (s_before_buy - SaveManager.sun_shards == SaveManager.COST_CHRONO_CALM + SaveManager.COST_GOLDEN_BRACE)

	_main.call("start_endless_run", false)
	var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
	var spd_normal: float = crane.get_effective_swing_speed()
	var c1: bool = bool(_main.call("activate_chrono_calm"))
	var spd_slow: float = crane.get_effective_swing_speed()
	var c2: bool = bool(_main.call("activate_chrono_calm")) # max 1 per run -> must fail!
	_powerups_ok = bought_c and bought_b and cost_deducted and c1 and (not c2) and (spd_slow <= spd_normal * 0.52)

	# 3. Drop Floor 1 (ANCHOR) immediately placed + Floor 2 (PRISM) dropped from crane to verify +5 shards & Golden Brace!
	var f1: TowerBlock = TowerBlock.new()
	f1.name = "Floor_001"
	f1.setup(TowerBlock.BlockTier.ANCHOR, 1, 0, false)
	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	tr.add_child(f1)
	f1.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, TowerBlock.HALF_HEIGHT, 0.0))
	f1.reset_physics_interpolation()
	var stacked_arr: Array = _main.get("_stacked_blocks") as Array
	stacked_arr.append(f1)
	_main.set("floor_count", 1)
	_main.set("_summit_y", TowerBlock.BLOCK_HEIGHT)
	_main.set("_support_width", 2.20)
	_main.set("_next_tier", TowerBlock.BlockTier.PRISM)
	crane.configure_for_floor(2, TowerBlock.BLOCK_HEIGHT, true, {}, TowerBlock.BlockTier.PRISM)
	crane.load_payload(TowerBlock.BlockTier.PRISM, 2, true)
	crane.set_swing_frozen(true, 0.0)
	_main.set("_input_lock_timer", 0.0)
	_main.set("_hud_touch_guard_timer", 0.0)
	_prism_shards_before = SaveManager.sun_shards
	_main.call("handle_primary_tap")
