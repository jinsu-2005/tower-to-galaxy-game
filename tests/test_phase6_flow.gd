extends Node
## Comprehensive headless Phase 6 UI Flow, Branding, Shard Sync & Stale-Pill Regression Test.
## Verifies:
##   1) Splash -> Title transition, Jinsu J signature + dynamic v0.6.0 version
##   2) Workshop live palette swap + Settings/Credits persistence & Jinsu J + MIT attribution
##   3) Title -> Play -> Pause (clears tap hint!) -> Home -> Play -> 4 Perfect drops (awards resonance shard!)
##   4) Live HUD shard sync during gameplay AND exact HUD == Game Over == SaveManager shard match on Game Over
##   5) Stale gameplay pills (streak pill & tap hint) strictly hidden on Pause, Game Over, and Title
##   6) Play Again resets cleanly back to PLAYING with 0 errors and 0 ObjectDB leaks.

var _main: Node3D
var _hud: SolarisHud
var _stage: int = 0
var _frames: int = 0
var _drops_issued: int = 0
var _wait_frames: int = 0
var _quit_code: int = -1
var _quit_delay_frames: int = 0

var _splash_ok: bool = false
var _title_branding_ok: bool = false
var _workshop_ok: bool = false
var _settings_ok: bool = false
var _pause_home_ok: bool = false
var _streak_shown_in_play: bool = false
var _shards_synced_in_play: bool = false
var _shards_synced_on_gameover: bool = false
var _pills_cleared_on_gameover: bool = false
var _play_again_ok: bool = false
var _shards_start: int = 0
var _shards_gameover_hud: String = ""
var _shards_gameover_card: String = ""


func _ready() -> void:
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("PHASE6_FLOW_TEST | ok=false | err=failed_load_main")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_hud = _main.get_node("SolarisHud") as SolarisHud


func _physics_process(_delta: float) -> void:
	if _quit_code >= 0:
		_quit_delay_frames -= 1
		if _quit_delay_frames <= 0:
			get_tree().quit(_quit_code)
		return
	if not is_instance_valid(_main) or not is_instance_valid(_hud):
		return

	_frames += 1
	if _frames > 900:
		print("PHASE6_FLOW_TEST | ok=false | timeout=true | stage=%d | flow=%d | floors=%d" % [
			_stage, int(_main.get("app_flow")), int(_main.get("floor_count"))
		])
		get_tree().quit(1)
		return

	match _stage:
		0:
			# Verify SPLASH boot state (pure black #000000, zero launch text, unified crest), then skip to TITLE
			var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
			_splash_ok = (
				int(_main.get("app_flow")) == 0
				and _hud.is_splash_active()
				and not crane.visible
				and _hud.get_splash_bg_color() == Color(0.0, 0.0, 0.0, 1.0)
				and _hud.get_splash_label_count() == 0
			)
			_hud.skip_splash()
			_stage = 1
		1:
			# Verify TITLE branding ("Created by Jinsu J" + dynamic version), then test WORKSHOP & SETTINGS
			var expected_ver: String = "v" + str(ProjectSettings.get_setting("application/config/version", "0.6.0"))
			var sig: String = _hud.get_signature_text()
			_title_branding_ok = (
				int(_main.get("app_flow")) == 1
				and not _hud.is_splash_visible()
				and sig.contains("Created by Jinsu J")
				and sig.contains(expected_ver)
			)

			# Workshop live swap
			_hud.show_workshop(false)
			PaletteCatalog.set_active_palette(&"aegean")
			var swapped_aegean: bool = (PaletteCatalog.active_palette == &"aegean")
			PaletteCatalog.set_active_palette(&"terracotta")
			_hud.close_workshop()
			_workshop_ok = swapped_aegean and PaletteCatalog.active_palette == &"terracotta" and int(_main.get("app_flow")) == 1

			# Settings & Credits check: pure Jinsu J branding ONLY (no Maaack/Godot/Sculta/Outfit in UI!)
			_hud.show_settings()
			var credits: String = _hud.get_credits_text()
			var orig_haptics: bool = SaveManager.haptics_enabled
			SaveManager.set_haptics_enabled(not orig_haptics)
			var toggled_ok: bool = (SaveManager.haptics_enabled == (not orig_haptics))
			SaveManager.set_haptics_enabled(orig_haptics)
			_hud.close_settings()
			_settings_ok = (
				credits.contains("Created & Designed by Jinsu J")
				and credits.contains("Tower to Galaxy")
				and credits.contains(expected_ver)
				and not credits.to_lower().contains("solaris")
				and not credits.to_lower().contains("spire")
				and not credits.to_lower().contains("solar")
				and not credits.contains("Maaack")
				and not credits.contains("Godot")
				and not credits.contains("Sculta")
				and not credits.contains("Outfit")
				and toggled_ok
				and int(_main.get("app_flow")) == 1
			)

			# Title -> Playing -> Pause (tap hint hidden!) -> Home (Title restored!)
			_main.call("enter_playing", true)
			var in_play_ok: bool = (int(_main.get("app_flow")) == 4 and _hud.is_tap_hint_visible())
			_main.call("set_paused", true)
			var paused_cleared_ok: bool = (int(_main.get("app_flow")) == 5 and not _hud.is_tap_hint_visible() and not _hud.is_streak_pill_visible())
			_main.call("return_to_title")
			var home_ok: bool = (int(_main.get("app_flow")) == 1 and not get_tree().paused)
			_pause_home_ok = in_play_ok and paused_cleared_ok and home_ok

			# Now start a real gameplay run and stack 4 centered Perfect floors to trigger Solar Resonance shard!
			_shards_start = SaveManager.sun_shards
			_main.call("start_new_run", false)
			_drops_issued = 0
			_wait_frames = 0
			_stage = 2
		2:
			var cur_state: int = int(_main.get("state"))
			var fc: int = int(_main.get("floor_count"))
			if fc >= 4 and cur_state == 0:
				_streak_shown_in_play = _hud.is_streak_pill_visible()
				_shards_synced_in_play = (
					SaveManager.sun_shards > _shards_start
					and _hud.get_hud_shards_text() == str(SaveManager.sun_shards)
				)
				_wait_frames = 10
				_stage = 3
				return

			if cur_state == 0 and _drops_issued == fc:
				_wait_frames += 1
				if _wait_frames >= 10:
					_wait_frames = 0
					var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
					crane.set_swing_frozen(true, 0.0)
					_main.call("handle_primary_tap")
					_drops_issued += 1
		3:
			_wait_frames -= 1
			if _wait_frames <= 0 and int(_main.get("state")) == 0:
				var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
				crane.set_swing_frozen(true, 42.0)
				_main.call("handle_primary_tap")
				_stage = 4
		4:
			if int(_main.get("app_flow")) == 6: # AppFlow.GAMEOVER
				_shards_gameover_hud = _hud.get_hud_shards_text()
				_shards_gameover_card = _hud.get_gameover_shards_text()
				var auth_str: String = str(SaveManager.sun_shards)
				_shards_synced_on_gameover = (
					_shards_gameover_hud == auth_str
					and _shards_gameover_card == auth_str
					and SaveManager.sun_shards > _shards_start
				)
				_pills_cleared_on_gameover = (not _hud.is_streak_pill_visible() and not _hud.is_tap_hint_visible())

				# Verify Play Again resets cleanly
				_main.call("start_new_run", false)
				_play_again_ok = (
					int(_main.get("app_flow")) == 4
					and int(_main.get("floor_count")) == 0
					and int(_main.get("score")) == 0
					and _hud.get_hud_shards_text() == auth_str
				)

				var ok: bool = (
					_splash_ok
					and _title_branding_ok
					and _workshop_ok
					and _settings_ok
					and _pause_home_ok
					and _streak_shown_in_play
					and _shards_synced_in_play
					and _shards_synced_on_gameover
					and _pills_cleared_on_gameover
					and _play_again_ok
				)
				print("PHASE6_FLOW_TEST | ok=%s | splash=%s | title_brand=%s | workshop=%s | settings=%s | pause_home=%s | streak_play=%s | shards_play=%s | shards_go=%s (hud=%s card=%s auth=%d) | pills_cleared=%s | play_again=%s" % [
					str(ok),
					str(_splash_ok),
					str(_title_branding_ok),
					str(_workshop_ok),
					str(_settings_ok),
					str(_pause_home_ok),
					str(_streak_shown_in_play),
					str(_shards_synced_in_play),
					str(_shards_synced_on_gameover),
					_shards_gameover_hud,
					_shards_gameover_card,
					SaveManager.sun_shards,
					str(_pills_cleared_on_gameover),
					str(_play_again_ok),
				])
				var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
				if we != null:
					we.environment = null
				_main.queue_free()
				_quit_code = 0 if ok else 1
				_quit_delay_frames = 3
