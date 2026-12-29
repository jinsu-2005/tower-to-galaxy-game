extends Node
## GPU Visual QA Capture for v10_views_and_settings.png:
## Captures crisp rendered panels into D:\Game Development\.cache\tmp\v10_views\ for stitching:
##   1) Settings Tab 1 (GAME) + Tab 2 (DISPLAY & AUDIO)
##   2) Gameplay w/ Drop Alignment Shadow + 3D Best Line + Constellations (Mood 4.0)
##   3) Game Over w/ Continue Offer Card (CONTINUE • 15 ✦ + Photo Mode Eye button)
##   4) Full-Tower Zoom-Out Photo Mode (UI Hidden)
##   5) Multi-aspect gameplay shots (16:9 Desktop, 21:9 Ultrawide, 9:16 Phone).

const OUT_DIR: String = "D:/Game Development/.cache/tmp/v10_views"

var _main: Node3D
var _hud: SolarisHud
var _mode_tag: String = "desktop_16x9"
var _step: int = 0
var _wait: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var win_sz: Vector2i = DisplayServer.window_get_size()
	var asp: float = float(win_sz.x) / maxf(1.0, float(win_sz.y))
	if asp >= 2.1:
		_mode_tag = "ultrawide_21x9"
	elif asp >= 1.15:
		_mode_tag = "desktop_16x9"
	else:
		_mode_tag = "phone_9x16"

	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_hud = _main.get_node("SolarisHud") as SolarisHud
	_wait = 6


func _process(_delta: float) -> void:
	_wait -= 1
	if _wait > 0:
		return

	if _mode_tag != "desktop_16x9":
		# Single clean aspect-framing gameplay shot for 21:9 Ultrawide & 9:16 Phone!
		if _step == 0:
			_setup_galaxy_showcase(3.85, 16)
			_step = 1
			_wait = 6
		else:
			_save_shot(_mode_tag + "_gameplay")
			_finish()
		return

	match _step:
		0:
			# 1. Settings Tab 1 (GAME)
			_main.call("setup_phase75_title_showcase")
			_hud.show_settings(&"game")
			_hud.settle_ui_transition_immediately()
			_step = 1
			_wait = 6
		1:
			_save_shot("01_settings_game")
			# 2. Settings Tab 2 (DISPLAY & AUDIO)
			_hud.select_settings_tab(&"display")
			_hud.settle_ui_transition_immediately()
			_step = 2
			_wait = 5
		2:
			_save_shot("02_settings_display_audio")
			# 3. 16:9 Gameplay w/ Drop Alignment Shadow + 3D Best Line + Deep Galaxy Constellations
			_setup_galaxy_showcase(4.0, 16)
			_step = 3
			_wait = 6
		3:
			_save_shot("03_desktop_16x9_guide_constell")
			# 4. Game Over w/ Calibrated Star Shard Continue Card + Full-Tower Zoom-Out + Eye Button
			SaveManager.sun_shards = 64
			_main.set("floor_count", 16)
			_main.set("continues_used_this_run", 0)
			_hud.set_gameover_continue_offer(_main.call("get_continue_offer_state") as Dictionary)
			_hud.call("_on_run_ended", 7420, 16, 6, true)
			_hud.settle_ui_transition_immediately()
			var cam: SpireCamera = _main.get_node("MainCamera") as SpireCamera
			cam.set_full_tower_showcase(4.75, Vector2.ZERO, true)
			_step = 4
			_wait = 6
		4:
			_save_shot("04_gameover_continue")
			# 5. Photo Mode (Hide UI Eye Toggle active -> pure unobstructed Full-Tower Zoom-Out!)
			_hud.toggle_photo_mode()
			_step = 5
			_wait = 5
		5:
			_save_shot("05_photo_mode_zoomout")
			_finish()


func _setup_galaxy_showcase(mood_val: float, best_floor: int) -> void:
	SaveManager.drop_shadow_enabled = true
	SaveManager.best_endless_floors = 4
	SaveManager.chrono_calm_charges = 2
	SaveManager.golden_brace_charges = 2
	_main.call("start_arcade_mode", &"endless", false)
	_main.set("_is_showcase_mode", true)

	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var tiers: Array[TowerBlock.BlockTier] = [
		TowerBlock.BlockTier.TERRACOTTA,
		TowerBlock.BlockTier.ARCHWAY,
		TowerBlock.BlockTier.LANTERN,
		TowerBlock.BlockTier.PRISM,
	]
	for i: int in range(tiers.size()):
		var blk: TowerBlock = TowerBlock.new()
		blk.setup(tiers[i], i + 1, i % 5, true)
		blk.freeze = true
		tr.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, TowerBlock.HALF_HEIGHT + float(i) * TowerBlock.BLOCK_HEIGHT, 0.0))
		blk.reset_physics_interpolation()

	var summit_y: float = float(tiers.size()) * TowerBlock.BLOCK_HEIGHT
	_main.set("_summit_y", summit_y)
	_main.set("_summit_center_xz", Vector2.ZERO)
	_main.set("_support_width", 2.20)
	_main.set("floor_count", best_floor)

	var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
	crane.configure_for_floor(best_floor + 1, summit_y, true, {}, TowerBlock.BlockTier.LANTERN)
	crane.load_payload(TowerBlock.BlockTier.LANTERN, 2, true)
	crane.set_swing_frozen(true, 3.0)

	var bl: BestLineVfx = _main.get_node("BestLineVfx") as BestLineVfx
	bl.configure_best_floor(5, Vector2.ZERO)

	var ds: DropShadowVfx = _main.get_node("DropShadowVfx") as DropShadowVfx
	ds.update_shadow(true, crane.get_payload_world_position(), summit_y, Vector2.ZERO, 2.20, 2.20, 0.0)

	var sky_mood: SkyMood = _main.get_node("SkyMood") as SkyMood
	sky_mood.set_mood_immediate(mood_val)
	var backdrop: SkyBackdrop = _main.get_node("SkyBackdrop") as SkyBackdrop
	backdrop.set_anchor_height(summit_y)
	backdrop.set_title_framing(false, true)
	var cam: SpireCamera = _main.get_node("MainCamera") as SpireCamera
	cam.set_showcase_framing(Vector3(0.0, summit_y + 1.4, 0.0), 14.8, 34.0, 14.5)

	_hud.setup_showcase_hud_state(7420, 7420, best_floor, 5, 64, 2, 2)
	_hud.settle_ui_transition_immediately()


func _save_shot(name_stem: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	var p: String = "%s/%s.png" % [OUT_DIR, name_stem]
	img.save_png(p)
	print("V10_VIEW_SHOT | %s | %dx%d" % [p, img.get_width(), img.get_height()])


func _finish() -> void:
	var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null:
		we.environment = null
	_main.queue_free()
	get_tree().quit(0)
