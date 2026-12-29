extends Node
## Dual-Resolution GPU Visual QA Capture for Tower to Galaxy (Desktop 16:9 + Mobile 9:16):
## Captures clean rendered PNGs into D:\Game Development\.cache\tmp\qa_shots\ for visual verification:
##   - Title Screen (Desktop 1280x720 & Mobile 720x1280)
##   - Gameplay World 1 Level 1 Summit (Mood 1.80 — evening stars visible on short 6-floor level!)
##   - Gameplay Deep Galaxy (Mood 4.00 — painted Milky Way nebula ribbon + stars + Q/E power-ups!)
##   - Settings Modal (Desktop 1280x720 showing Windowed/Fullscreen tile & controls strip; Mobile showing Haptics)
##   - Modes Screen (Desktop 1280x720 centered column vs Mobile 720x1280).

const OUT_DIR: String = "D:/Game Development/.cache/tmp/qa_shots"

var _main: Node3D
var _hud: SolarisHud
var _prefix: String = "desktop"
var _step: int = 0
var _wait: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var win_sz: Vector2i = DisplayServer.window_get_size()
	var asp: float = float(win_sz.x) / maxf(1.0, float(win_sz.y))
	if asp >= 1.15:
		_prefix = "desktop_16x9"
	elif asp <= 0.50:
		_prefix = "mobile_20x9"
	else:
		_prefix = "mobile_9x16"

	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_hud = _main.get_node("SolarisHud") as SolarisHud
	_wait = 6


func _process(_delta: float) -> void:
	_wait -= 1
	if _wait > 0:
		return

	match _step:
		0:
			# Shot 1: Title screen (live orbiting 3D tower + Quit on Desktop)
			_main.call("setup_phase75_title_showcase")
			_hud.settle_ui_transition_immediately()
			_step = 1
			_wait = 6
		1:
			_save_shot("01_title")
			# Shot 2: World 1 Level 1 Summit (Mood 1.80 — evening stars on a 6-floor level!)
			_setup_sky_gameplay_shot(1.80, 6, 1850, 4, true, 1)
			_step = 2
			_wait = 6
		2:
			_save_shot("02_world1_summit_stars")
			# Shot 3: Deep Galaxy Mood 4.0 (Painted Milky Way nebula + dense starfield + Overdrive + Q/E badges!)
			_setup_sky_gameplay_shot(4.00, 18, 9400, 6, false, 16)
			_step = 3
			_wait = 6
		3:
			_save_shot("03_deep_galaxy_mood4")
			# Shot 4: Modes Screen (verify centered desktop column vs portrait!)
			_main.call("setup_phase75_modes_showcase")
			_hud.settle_ui_transition_immediately()
			_step = 4
			_wait = 6
		4:
			_save_shot("04_modes")
			# Shot 5: Settings Modal (Desktop Display Mode + Controls strip vs Mobile Haptics)
			_main.call("setup_phase75_title_showcase")
			_hud.show_settings()
			_hud.settle_ui_transition_immediately()
			_step = 5
			_wait = 6
		5:
			_save_shot("05_settings")
			print("QA_CAPTURE_DONE | prefix=%s | dir=%s" % [_prefix, OUT_DIR])
			var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
			if we != null:
				we.environment = null
			_main.queue_free()
			get_tree().quit(0)


func _setup_sky_gameplay_shot(
	mood_val: float,
	floors: int,
	p_score: int,
	p_streak: int,
	is_camp: bool,
	lvl_id: int
) -> void:
	SaveManager.chrono_calm_charges = 2
	SaveManager.golden_brace_charges = 2
	if is_camp:
		_main.call("start_campaign_level", lvl_id, false)
	else:
		_main.call("start_arcade_mode", &"endless", false)
	_main.set("_is_showcase_mode", true)

	# Stack 3 clean showcase blocks so tower + crane + sky read crisply
	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var tiers: Array[TowerBlock.BlockTier] = [
		TowerBlock.BlockTier.TERRACOTTA,
		TowerBlock.BlockTier.LANTERN,
		TowerBlock.BlockTier.PRISM,
	]
	for i: int in range(tiers.size()):
		var blk: TowerBlock = TowerBlock.new()
		blk.setup(tiers[i], i + 1, 0, p_streak >= 3)
		blk.freeze = true
		tr.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, TowerBlock.HALF_HEIGHT + float(i) * TowerBlock.BLOCK_HEIGHT, 0.0))
		blk.reset_physics_interpolation()

	var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
	crane.configure_for_floor(floors, 3.0 * TowerBlock.BLOCK_HEIGHT, false, {}, TowerBlock.BlockTier.LANTERN)
	crane.load_payload(TowerBlock.BlockTier.LANTERN, floors, p_streak >= 3)
	crane.set_swing_frozen(true, 10.0)

	var sky_mood: SkyMood = _main.get_node("SkyMood") as SkyMood
	sky_mood.set_mood_immediate(mood_val)
	var backdrop: SkyBackdrop = _main.get_node("SkyBackdrop") as SkyBackdrop
	backdrop.set_anchor_height(2.8)
	backdrop.set_title_framing(false, true)
	var cam: SpireCamera = _main.get_node("MainCamera") as SpireCamera
	cam.set_showcase_framing(Vector3(0.0, 4.2, 0.0), 15.2, 34.0, 14.5)

	_hud.setup_showcase_hud_state(p_score, p_score, floors, p_streak, 64, 2, 2)
	_hud.settle_ui_transition_immediately()


func _save_shot(tag: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	var path: String = "%s/%s_%s.png" % [OUT_DIR, _prefix, tag]
	img.save_png(path)
	print("SAVED_SHOT: %s (%dx%d)" % [path, img.get_width(), img.get_height()])
