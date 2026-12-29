extends Node
## Windowed GPU capture helper for Phase 8 (v1.0.0) final visual verification:
##   1) phase8_v1_title.png         (720x1280 Live 3D Title with Created by Jinsu J • v1.0.0 & Grid MODES icon)
##   2) raw_modes.png               (Tightened 2x2 Game Modes cards vertically centered)
##   3) raw_campaign.png            (Tightened Campaign World Map: unlocked 01 w/ bright empty stars + locked 02/03/04 visible numbers!)
##   4) raw_pause.png               (Pause modal dimming TopBar cleanly + new Refresh RESTART & Grid MODES icons)
##   5) raw_workshop_palettes.png   (Workshop Palettes tab w/ uniform active gold ✓ & teal EQUIP pills)

const TITLE_OUT: String = "res://sculta_src/previews/phase8_v1_title.png"
var TMP_DIR: String = OS.get_environment("TEMP").path_join("p8_shots") if not OS.get_environment("TEMP").is_empty() else ProjectSettings.globalize_path("res://.local_save/p8_shots")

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
			# 1. Live 3D Title v1.0.0
			_main.call("setup_phase75_title_showcase")
			_hud.settle_ui_transition_immediately()
		1:
			# 2. Tightened GAME MODES
			_main.call("setup_phase75_modes_showcase")
			_hud.settle_ui_transition_immediately()
		2:
			# 3. Tightened CAMPAIGN with Level 1 unlocked (0 stars -> bright outlined unearned stars!) & L2/L3/L4 locked (visible 02/03/04!)
			SaveManager.world_unlocked_max = [1, 5, 9, 13]
			SaveManager.level_stars = {}
			SaveManager.sun_shards = 64
			_main.call("enter_map")
			_main.set("_is_showcase_mode", true)
			var wm: WorldMapPanel = _hud.get_world_map_panel()
			if wm != null:
				wm.select_world(0)
			_hud.settle_ui_transition_immediately()
		3:
			# 4. PAUSED over live Blitz gameplay (verifying scrim dims TopBar + new RESTART & MODES icons!)
			_main.call("setup_phase75_gameplay_hud_showcase")
			_main.set("_is_showcase_mode", true)
			_hud.call("_on_pause_toggled", true)
			_hud.settle_ui_transition_immediately()
		4:
			# 5. WORKSHOP Palettes tab (verifying uniform gold ✓ & teal EQUIP pills over bright 3D spire!)
			SaveManager.sun_shards = 64
			SaveManager.best_floors = 14
			if &"aegean" not in SaveManager.unlocked_palettes:
				SaveManager.unlocked_palettes.append(&"aegean")
			_main.call("enter_title", true)
			_main.set("_is_showcase_mode", true)
			_hud.show_workshop(false, &"palettes")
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
			img.save_png(TITLE_OUT)
			print("CAPTURED_P8 | %s | size=%dx%d" % [TITLE_OUT, img.get_width(), img.get_height()])
			_setup_stage(1)
		1:
			var p: String = TMP_DIR + "/raw_modes.png"
			img.save_png(p)
			print("CAPTURED_P8 | %s | size=%dx%d" % [p, img.get_width(), img.get_height()])
			_setup_stage(2)
		2:
			var p: String = TMP_DIR + "/raw_campaign.png"
			img.save_png(p)
			print("CAPTURED_P8 | %s | size=%dx%d" % [p, img.get_width(), img.get_height()])
			_setup_stage(3)
		3:
			var p: String = TMP_DIR + "/raw_pause.png"
			img.save_png(p)
			print("CAPTURED_P8 | %s | size=%dx%d" % [p, img.get_width(), img.get_height()])
			_setup_stage(4)
		4:
			var p: String = TMP_DIR + "/raw_workshop_palettes.png"
			img.save_png(p)
			print("CAPTURED_P8 | %s | size=%dx%d" % [p, img.get_width(), img.get_height()])
			var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
			if we != null:
				we.environment = null
			_main.queue_free()
			_quit_pending = true
			_wait = 4
