extends Node
## Automated QA Suite for Windows Desktop Release, Schema v6 Saves, Night/Deep Galaxy Sky & Dual-Layout UI:
##   1) SaveManager routing (Android -> user://, Editor -> res://.local_save, Exported+portable.txt -> <exe>/save,
##      Exported without portable.txt -> user://) + Schema v5 -> v6 migration preserving all progress & display_mode
##   2) SkyMood & LevelCatalog: Mood 0.0 zero stars, World 1 Level 1 summit reaches visible evening stars (>=1.75),
##      Endless reaches Starry Night (3.0) by Floor 12 & Deep Galaxy (4.0, nebula > 1.0) by Floor 18
##   3) Dual-Layout UiLayoutProfile switching: 1280x720 DESKTOP_WIDE centered margins vs 720x1280 MOBILE_PORTRAIT
##   4) Desktop controls & click isolation: Q/E power-ups, R quick retry, Pause/Mute button hit-test blocks stray drops
##   5) MultiMesh physics_interpolation_mode == OFF on SkyBackdrop pillars & clouds (zero warnings!).

var _main: Node3D
var _hud: SolarisHud
var _frames: int = 0
var _quit_code: int = -1
var _quit_delay: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("WINDOWS_DESKTOP_SKY_TEST | ok=false | err=failed_load_main")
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
	_frames += 1
	if _frames < 4:
		return

	# 1. SaveManager routing & v5 -> v6 display_mode migration
	var r_android: Dictionary = SaveManager.resolve_save_directory_for_context("Android", false, "")
	var r_editor: Dictionary = SaveManager.resolve_save_directory_for_context("Windows", true, "D:/fake/Godot.exe")
	var r_installer: Dictionary = SaveManager.resolve_save_directory_for_context("Windows", false, "D:/nonexistent_dir/TowerToGalaxy.exe")

	# Test portable.txt detection + write verification inside D:\Game Development\.cache\tmp\ttg_portable_unit
	var probe_root: String = "D:/Game Development/.cache/tmp/ttg_portable_unit"
	DirAccess.make_dir_recursive_absolute(probe_root)
	var marker_f: FileAccess = FileAccess.open(probe_root.path_join("portable.txt"), FileAccess.WRITE)
	if marker_f != null:
		marker_f.store_string("portable")
		marker_f.close()
	var r_portable: Dictionary = SaveManager.resolve_save_directory_for_context(
		"Windows", false, probe_root.path_join("TowerToGalaxy.exe")
	)
	var save_routing_ok: bool = (
		str(r_android["dir"]) == "user://"
		and str(r_editor["dir"]) == SaveManager.DESKTOP_SAVE_DIR
		and str(r_installer["dir"]) == "user://"
		and r_portable["mode"] == &"portable"
		and str(r_portable["dir"]).ends_with("/save")
	)
	# Cleanup probe dir
	DirAccess.remove_absolute(probe_root.path_join("portable.txt"))
	DirAccess.remove_absolute(probe_root.path_join("save"))
	DirAccess.remove_absolute(probe_root)

	# Schema v5 -> v6 migration preserving all progress & defaulting display_mode to "windowed"
	var orig_shards: int = SaveManager.sun_shards
	var orig_display: String = SaveManager.display_mode
	var v5_save: Dictionary = {
		"version": 5,
		"best_score": 4321,
		"best_floors": 14,
		"best_streak": 6,
		"sun_shards": 77,
		"active_palette": "aegean",
		"unlocked_palettes": ["terracotta", "aegean"],
		"world_unlocked_max": [2, 5, 9, 13],
		"level_stars": {"1": 3},
		"level_best_scores": {"1": 2100},
		"chrono_calm_charges": 2,
		"golden_brace_charges": 1,
	}
	var save_p: String = SaveManager.get_save_path()
	SaveManager.call("_ensure_desktop_save_dir")
	var sf: FileAccess = FileAccess.open(save_p, FileAccess.WRITE)
	sf.store_string(JSON.stringify(v5_save))
	sf.close()
	SaveManager.load_progress()
	var v5_migrated_ok: bool = (
		SaveManager.best_score == 4321
		and SaveManager.sun_shards == 77
		and SaveManager.get_level_stars(1) == 3
		and SaveManager.display_mode == "windowed"
	)
	SaveManager.set_display_mode("fullscreen")
	SaveManager.load_progress()
	var display_persist_ok: bool = (SaveManager.display_mode == "fullscreen")
	SaveManager.set_display_mode(orig_display)
	SaveManager.sun_shards = orig_shards
	SaveManager.save_progress()

	# 2. SkyMood & LevelCatalog night sky / Deep Galaxy assertions
	var sky_mood: SkyMood = _main.get_node("SkyMood") as SkyMood
	var sky_mat: ShaderMaterial = sky_mood.get("_sky_material") as ShaderMaterial
	sky_mood.set_mood_immediate(0.0)
	var stars_morning: float = float(sky_mat.get_shader_parameter("star_intensity"))
	var neb_morning: float = float(sky_mat.get_shader_parameter("nebula_intensity"))

	var l1: Dictionary = LevelCatalog.get_level(1)
	var l16: Dictionary = LevelCatalog.get_level(16)
	sky_mood.set_mood_immediate(float(l1["mood_end"]))
	var stars_l1_summit: float = float(sky_mat.get_shader_parameter("star_intensity"))

	sky_mood.set_target_floor(12)
	var mood_fl12: float = sky_mood.get_target_mood()
	sky_mood.set_target_floor(18)
	var mood_fl18: float = sky_mood.get_target_mood()
	sky_mood.set_mood_immediate(4.0)
	var stars_galaxy: float = float(sky_mat.get_shader_parameter("star_intensity"))
	var neb_galaxy: float = float(sky_mat.get_shader_parameter("nebula_intensity"))
	var sky_ok: bool = (
		stars_morning < 0.01
		and neb_morning < 0.01
		and float(l1["mood_end"]) >= 1.75
		and stars_l1_summit >= 0.70
		and mood_fl12 >= 2.95
		and mood_fl18 >= 3.95
		and float(l16["mood_end"]) >= 3.99
		and stars_galaxy >= 0.99
		and neb_galaxy >= 1.05
	)

	# 3. MultiMesh physics interpolation OFF check (zero warnings)
	var backdrop: SkyBackdrop = _main.get_node("SkyBackdrop") as SkyBackdrop
	var pillars_mm: MultiMeshInstance3D = backdrop.get("_pillars_mm") as MultiMeshInstance3D
	var clouds_mm: MultiMeshInstance3D = backdrop.get("_clouds_mm") as MultiMeshInstance3D
	var multimesh_interp_ok: bool = (
		pillars_mm != null
		and clouds_mm != null
		and pillars_mm.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF
		and clouds_mm.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF
	)

	# 4. Dual-Layout UiLayoutProfile checks (DESKTOP_WIDE 1280x720 vs MOBILE_PORTRAIT 720x1280)
	_hud.skip_splash()
	_hud.safe_area.apply_safe_insets(Rect2i(Vector2i.ZERO, Vector2i(1280, 720)), Vector2i(1280, 720))
	var wide_prof: int = _hud.get_active_layout_profile()
	var wide_insets: Vector4 = _hud.safe_area.last_applied_insets
	_hud.safe_area.apply_safe_insets(Rect2i(Vector2i.ZERO, Vector2i(720, 1280)), Vector2i(720, 1280))
	var port_prof: int = _hud.get_active_layout_profile()
	var port_insets: Vector4 = _hud.safe_area.last_applied_insets
	var layout_profile_ok: bool = (
		wide_prof == int(SafeAreaContainer.LayoutProfile.DESKTOP_WIDE)
		and port_prof == int(SafeAreaContainer.LayoutProfile.MOBILE_PORTRAIT)
		and port_insets.x <= 24.0
		and wide_insets.x >= 20.0
	)

	# 5. Desktop input isolation & Q/E/R hotkeys
	SaveManager.chrono_calm_charges = 2
	SaveManager.golden_brace_charges = 2
	_main.call("start_arcade_mode", &"endless", false)
	_main.set("_input_lock_timer", 0.0)
	_main.set("_hud_touch_guard_timer", 0.0)
	var pause_btn: Button = _hud.get("_pause_btn") as Button
	var pause_center: Vector2 = pause_btn.get_global_rect().get_center()
	var click_over_pause_blocked: bool = _hud.is_point_over_interactive_button(pause_center)
	var focus_none_ok: bool = (
		pause_btn.focus_mode == Control.FOCUS_NONE
		and (_hud.get("_mute_btn") as Button).focus_mode == Control.FOCUS_NONE
		and (_hud.get("_chrono_btn") as Button).focus_mode == Control.FOCUS_NONE
		and (_hud.get("_brace_btn") as Button).focus_mode == Control.FOCUS_NONE
	)
	var q_ev: InputEventKey = InputEventKey.new()
	q_ev.keycode = KEY_Q
	q_ev.pressed = true
	_main.call("_unhandled_input", q_ev)
	var q_hotkey_ok: bool = float(_main.get("_chrono_remaining")) > 3.5

	# R retry hotkey works even if non-debug (and resets run cleanly)
	var r_ev: InputEventKey = InputEventKey.new()
	r_ev.keycode = KEY_R
	r_ev.pressed = true
	_main.call("_unhandled_input", r_ev)
	var r_hotkey_ok: bool = (float(_main.get("_chrono_remaining")) <= 0.001 and int(_main.get("floor_count")) == 0)

	var desktop_input_ok: bool = click_over_pause_blocked and focus_none_ok and q_hotkey_ok and r_hotkey_ok

	var ok: bool = (
		save_routing_ok
		and v5_migrated_ok
		and display_persist_ok
		and sky_ok
		and multimesh_interp_ok
		and layout_profile_ok
		and desktop_input_ok
	)
	print("WINDOWS_DESKTOP_SKY_TEST | ok=%s | save_routing=%s | v5_mig=%s | display_persist=%s | sky=%s (m0=%.2f l1=%.2f fl12=%.2f fl18=%.2f neb4=%.2f) | mm_interp=%s | layout=%s | input=%s" % [
		str(ok),
		str(save_routing_ok),
		str(v5_migrated_ok),
		str(display_persist_ok),
		str(sky_ok),
		stars_morning,
		stars_l1_summit,
		mood_fl12,
		mood_fl18,
		neb_galaxy,
		str(multimesh_interp_ok),
		str(layout_profile_ok),
		str(desktop_input_ok),
	])
	var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null:
		we.environment = null
	_main.queue_free()
	_quit_code = 0 if ok else 1
	_quit_delay = 3
