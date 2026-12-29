extends Node
## Final Pre-Release GPU Visual Showcase Capture (v1.0.0 — 4-Specialist Polish Pass):
##   1) final_splash_black.png     — Pure OLED Black (#000000) unified golden crest + soft golden halo (zero text)
##   2) final_settings_clean.png   — Pure Jinsu J Settings modal (3 icon tiles + Jinsu J sole credit)
##   3) raw_w0..w3.png             — All 4 distinctly color-graded Campaign Worlds (composed into final_campaign_colors.png)

const SPLASH_OUT: String = "res://sculta_src/previews/final_splash_black.png"
const SETTINGS_OUT: String = "res://sculta_src/previews/final_settings_clean.png"
var TMP_DIR: String = OS.get_environment("TEMP").path_join("final_shots") if not OS.get_environment("TEMP").is_empty() else ProjectSettings.globalize_path("res://.local_save/final_shots")

var _main: Node3D
var _hud: SolarisHud
var _stage: int = 0
var _wait: int = 0
var _quit_pending: bool = false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(TMP_DIR)
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		push_error("Failed to load res://spire/main.tscn")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_hud = _main.get_node("SolarisHud") as SolarisHud
	_setup_stage(0)


func _setup_stage(idx: int) -> void:
	_stage = idx
	_wait = 8
	match idx:
		0:
			# 1. Pure OLED Black Unified-Crest Splash at peak golden halo glow
			_main.set("_is_showcase_mode", true)
			_hud.set_splash_showcase_peak()
		1:
			# 2. Clean Pure Jinsu J Settings Modal over live 3D Title
			_main.call("setup_phase75_title_showcase")
			_hud.show_settings()
			_hud.settle_ui_transition_immediately()
		2, 3, 4, 5:
			# 3-6. All 4 Color-Graded Campaign Worlds showing Cleared (★), Playable Next, and Locked states!
			var w_idx: int = idx - 2
			SaveManager.world_unlocked_max = [3, 6, 10, 14]
			SaveManager.level_stars = {
				"1": 3, "2": 2,
				"5": 3,
				"9": 2,
				"13": 3,
			}
			SaveManager.sun_shards = 181
			_main.call("enter_map")
			_main.set("_is_showcase_mode", true)
			var wm: WorldMapPanel = _hud.get_world_map_panel()
			if wm != null:
				wm.select_world(w_idx)
			_hud.settle_ui_transition_immediately()


func _process(_delta: float) -> void:
	if _quit_pending:
		_wait -= 1
		if _wait <= 0:
			get_tree().quit(0)
		return

	_wait -= 1
	if _wait > 0:
		return

	var img: Image = get_viewport().get_texture().get_image()
	match _stage:
		0:
			img.save_png(SPLASH_OUT)
			print("CAPTURED_FINAL | %s | %dx%d" % [SPLASH_OUT, img.get_width(), img.get_height()])
			_setup_stage(1)
		1:
			img.save_png(SETTINGS_OUT)
			print("CAPTURED_FINAL | %s | %dx%d" % [SETTINGS_OUT, img.get_width(), img.get_height()])
			_setup_stage(2)
		2, 3, 4, 5:
			var w_idx: int = _stage - 2
			var p: String = "%s/raw_w%d.png" % [TMP_DIR, w_idx]
			img.save_png(p)
			print("CAPTURED_FINAL | %s | %dx%d" % [p, img.get_width(), img.get_height()])
			if _stage < 5:
				_setup_stage(_stage + 1)
			else:
				_main.queue_free()
				_quit_pending = true
				_wait = 4
