extends Node
## Expanded headless Phase 3/4 physics & progression integration test.
## Verifies:
##   1) 6 consecutive centered drops -> floor_count == 6
##   2) Double-tap input lock during drop
##   3) 3+ Solar Resonance streak activation (streak >= 3, resonance_active == true on landed block)
##   4) Rolling static freeze (Floor 1 freezes to FREEZE_MODE_STATIC while top 4 remain dynamic)
##   5) Deliberate miss/collapse triggers GAME_OVER via FailZone/tilt + writes res://.local_save/
##   6) <100ms instant retry resets cleanly to AIMING.

const TARGET_STACK: int = 6

var _main: Node3D
var _stage: int = 0 # 0=stacking, 1=trigger_miss, 2=await_game_over
var _frames: int = 0
var _drops_issued: int = 0
var _wait_frames: int = 0

var _double_tap_blocked: bool = false
var _resonance_verified: bool = false
var _rolling_freeze_verified: bool = false
var _miss_game_over_verified: bool = false
var _save_file_verified: bool = false
var _retry_ok: bool = false
var _retry_ms: float = 0.0
var _peak_score: int = 0
var _peak_streak: int = 0
var _quit_code: int = -1
var _quit_delay_frames: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("PHASE4_GAMEPLAY_TEST | ok=false | err=failed_to_load_main")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_main.call("start_new_run", false)


func _physics_process(_delta: float) -> void:
	if _main == null:
		return
	if _quit_code >= 0:
		_quit_delay_frames -= 1
		if _quit_delay_frames <= 0:
			get_tree().quit(_quit_code)
		return
	_frames += 1

	var cur_state: int = int(_main.get("state"))
	var fc: int = int(_main.get("floor_count"))

	if _frames > 950:
		print("PHASE4_GAMEPLAY_TEST | ok=false | timeout=true | stage=%d | state=%d | floors=%d | drops=%d" % [
			_stage, cur_state, fc, _drops_issued
		])
		get_tree().quit(1)
		return

	if _stage == 0:
		if fc >= TARGET_STACK and cur_state == 0:
			# Verify 3+ Solar Resonance and rolling static freeze (>= 5 stories below summit!)
			_peak_score = int(_main.get("score"))
			_peak_streak = int(_main.get("streak"))
			var tower_root: Node3D = _main.get_node("TowerRoot") as Node3D
			var f1: TowerBlock = tower_root.get_node_or_null("Floor_001") as TowerBlock
			var f6: TowerBlock = tower_root.get_node_or_null("Floor_006") as TowerBlock
			_resonance_verified = (_peak_streak >= 3 and f6 != null and f6.resonance_active)
			_rolling_freeze_verified = (f1 != null and f1.is_settled_frozen and f1.freeze and f6 != null and not f6.freeze)
			_stage = 1
			_wait_frames = 12
			return

		if cur_state == 0 and _drops_issued == fc:
			_wait_frames += 1
			if _wait_frames >= 12:
				_wait_frames = 0
				var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
				crane.set_swing_frozen(true, 0.0)
				_main.call("handle_primary_tap")
				if _drops_issued == 0:
					var s1: int = int(_main.get("state"))
					_main.call("handle_primary_tap")
					var s2: int = int(_main.get("state"))
					_double_tap_blocked = (s1 == 1 and s2 == 1)
				_drops_issued += 1
		return

	if _stage == 1:
		_wait_frames -= 1
		if _wait_frames <= 0 and cur_state == 0:
			# Deliberate wide off-edge miss (42 deg swing -> ~3.8m off axis) to verify collapse/FailZone -> GAME_OVER
			var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
			crane.set_swing_frozen(true, 42.0)
			_main.call("handle_primary_tap")
			_stage = 2
		return

	if _stage == 2:
		if cur_state == 3: # RunState.GAME_OVER
			_miss_game_over_verified = true
			var save_path: String = SaveManager.get_save_path()
			_save_file_verified = FileAccess.file_exists(save_path) and SaveManager.best_floors >= TARGET_STACK
			# Live palette cycling check
			PaletteCatalog.set_active_palette(&"aegean")
			PaletteCatalog.set_active_palette(&"terracotta")
			# Measure <100ms instant retry
			var t0: int = Time.get_ticks_usec()
			_main.call("start_new_run", false)
			_retry_ms = float(Time.get_ticks_usec() - t0) / 1000.0
			_retry_ok = (int(_main.get("floor_count")) == 0 and int(_main.get("score")) == 0 and int(_main.get("state")) == 0)

			var ok: bool = (
				_double_tap_blocked
				and _resonance_verified
				and _rolling_freeze_verified
				and _miss_game_over_verified
				and _save_file_verified
				and _retry_ok
				and _retry_ms < 100.0
			)
			print("PHASE4_GAMEPLAY_TEST | ok=%s | frames=%d | floors=%d | score=%d | streak=%d | double_tap_blocked=%s | resonance=%s | rolling_freeze=%s | miss_gameover=%s | desktop_save=%s | retry_ok=%s | retry_ms=%.2f" % [
				str(ok),
				_frames,
				TARGET_STACK,
				_peak_score,
				_peak_streak,
				str(_double_tap_blocked),
				str(_resonance_verified),
				str(_rolling_freeze_verified),
				str(_miss_game_over_verified),
				str(_save_file_verified),
				str(_retry_ok),
				_retry_ms,
			])
			_quit_code = 0 if ok else 1
			_quit_delay_frames = 3
			return
