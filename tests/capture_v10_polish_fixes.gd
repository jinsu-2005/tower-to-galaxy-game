extends Node
## GPU Visual Proof Capture for v10_polish_fixes.png:
##   16:9 Desktop pass (--resolution 1280x720):
##     01_shadow_overhang.png       — Close-up grounded clipped dark contact shadow on overhanging block (ZERO white mid-air plane!)
##     02_shadow_perfect.png        — Close-up grounded clipped contact shadow w/ warm gold rim on PERFECT aligned block
##     03_paused_modal.png          — Updated PAUSED modal w/ [WORKSHOP] | [SETTINGS] row & padded WINDOWED tile
##     04_modes_settings_icon.png   — Game Modes top-right Gear Settings icon
##     05_map_settings_icon.png     — Campaign World Map top-right Gear Settings icon
##     06_settings_desk_game.png    — Desktop 16:9 SETTINGS GAME tab (Desktop controls moved here, Teal+Gold tab, MOTION: SOFT)
##     07_settings_desk_disp.png    — Desktop 16:9 SETTINGS DISPLAY & AUDIO tab (matching Teal+Gold tab, identical height)
##   20:9 Mobile pass (--resolution 450x1000):
##     08_settings_mob_game.png     — Mobile 20:9 SETTINGS GAME tab (MOTION: SOFT + HAPTICS: ON, zero clipping)
##     09_settings_mob_disp.png     — Mobile 20:9 SETTINGS DISPLAY & AUDIO tab (identical height, BALANCED 60 FPS)

const OUT_DIR: String = "D:/Game Development/.cache/tmp/v10_polish"

var _main: Node3D
var _hud: SolarisHud
var _is_mobile_pass: bool = false
var _step: int = 0
var _wait: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var win_sz: Vector2i = DisplayServer.window_get_size()
	_is_mobile_pass = (win_sz.x < win_sz.y)

	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_hud = _main.get_node("SolarisHud") as SolarisHud
	_wait = 6


func _process(_delta: float) -> void:
	_wait -= 1
	if _wait > 0:
		return

	if _is_mobile_pass:
		match _step:
			0:
				_main.call("setup_phase75_title_showcase")
				SaveManager.reduced_motion = true
				SaveManager.haptics_enabled = true
				SaveManager.mobile_perf_tier = "balanced"
				# Simulate Mobile Settings visibility on Desktop GPU capture (450x1000 20:9)
				var hap_btn: Control = _hud.get("_settings_haptics_tile") as Control
				var ctrl_p: Control = _hud.get("_settings_controls_panel") as Control
				var perf_btn: Control = _hud.get("_settings_perf_btn") as Control
				var disp_tile: Control = _hud.get("_settings_display_tile") as Control
				if hap_btn != null:
					hap_btn.visible = true
				if ctrl_p != null:
					ctrl_p.visible = false
				if perf_btn != null:
					perf_btn.visible = true
				if disp_tile != null and disp_tile.get_parent() is Control:
					(disp_tile.get_parent() as Control).visible = false
				_hud.show_settings(&"game", &"title")
				_hud.settle_ui_transition_immediately()
				_step = 1
				_wait = 6
			1:
				_save_shot("08_settings_mob_game")
				_hud.select_settings_tab(&"display")
				_hud.settle_ui_transition_immediately()
				_step = 2
				_wait = 5
			2:
				_save_shot("09_settings_mob_disp")
				_finish()
		return

	match _step:
		0:
			# 1. Close-up: Grounded Clipped Contact Shadow on Overhanging Swinging Block
			_setup_shadow_closeup(0.95)
			_step = 1
			_wait = 6
		1:
			_save_shot("01_shadow_overhang")
			# 2. Close-up: Grounded Clipped Contact Shadow w/ Gold Rim on PERFECT Aligned Block
			_setup_shadow_closeup(0.03)
			_step = 2
			_wait = 5
		2:
			_save_shot("02_shadow_perfect")
			# 3. Updated PAUSED Modal (WORKSHOP | SETTINGS + padded WINDOWED)
			_hud.visible = true
			SaveManager.display_mode = "windowed"
			_main.call("set_paused", true)
			_hud.settle_ui_transition_immediately()
			_step = 3
			_wait = 5
		3:
			_save_shot("03_paused_modal")
			_main.call("set_paused", false)
			# 4. Game Modes Hub w/ top-right Gear Settings button
			_main.call("setup_phase75_modes_showcase")
			_hud.settle_ui_transition_immediately()
			_step = 4
			_wait = 5
		4:
			_save_shot("04_modes_settings_icon")
			# 5. Campaign World Map w/ top-right Gear Settings button
			_main.call("setup_phase75_world_map_showcase")
			_hud.settle_ui_transition_immediately()
			_step = 5
			_wait = 5
		5:
			_save_shot("05_map_settings_icon")
			# 6. Desktop 16:9 SETTINGS — GAME Tab (with Controls moved here + MOTION: SOFT + Teal+Gold active tab!)
			_main.call("setup_phase75_title_showcase")
			SaveManager.reduced_motion = true
			SaveManager.display_mode = "windowed"
			_hud.show_settings(&"game", &"title")
			_hud.settle_ui_transition_immediately()
			_step = 6
			_wait = 5
		6:
			_save_shot("06_settings_desk_game")
			# 7. Desktop 16:9 SETTINGS — DISPLAY & AUDIO Tab (matching Teal+Gold active tab + identical height!)
			_hud.select_settings_tab(&"display")
			_hud.settle_ui_transition_immediately()
			_step = 7
			_wait = 5
		7:
			_save_shot("07_settings_desk_disp")
			_finish()


func _setup_shadow_closeup(offset_x: float) -> void:
	SaveManager.drop_shadow_enabled = true
	_main.call("start_arcade_mode", &"endless", false)
	_main.set("_is_showcase_mode", true)

	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var tiers: Array[TowerBlock.BlockTier] = [
		TowerBlock.BlockTier.TERRACOTTA,
		TowerBlock.BlockTier.ARCHWAY,
		TowerBlock.BlockTier.LANTERN,
	]
	for i: int in range(tiers.size()):
		var blk: TowerBlock = TowerBlock.new()
		blk.setup(tiers[i], i + 1, i % 5, false)
		blk.freeze = true
		tr.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, TowerBlock.HALF_HEIGHT + float(i) * TowerBlock.BLOCK_HEIGHT, 0.0))
		blk.reset_physics_interpolation()

	var summit_y: float = float(tiers.size()) * TowerBlock.BLOCK_HEIGHT
	_main.set("_summit_y", summit_y)
	_main.set("_summit_center_xz", Vector2.ZERO)
	_main.set("_support_width", 2.20)
	_main.set("floor_count", 3)

	var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
	crane.configure_for_floor(4, summit_y, true, {}, TowerBlock.BlockTier.ARCHWAY)
	crane.load_payload(TowerBlock.BlockTier.ARCHWAY, 1, false)
	# Swing crane naturally so cable + hook + block align with the clipped contact shadow!
	var swing_t: float = 0.72 if absf(offset_x) > 0.2 else 0.0
	crane.set_swing_frozen(true, swing_t)
	var payload_pos: Vector3 = crane.get_payload_world_position()
	if absf(offset_x) > 0.2:
		# Snap crane pivot angle gently to produce a crisp ~1.0m overhang right above the deck
		var pivot: Node3D = crane.get_node_or_null("CablePivot") as Node3D
		if pivot != null:
			pivot.rotation.z = 0.21
		payload_pos = crane.get_payload_world_position()

	var ds: DropShadowVfx = _main.get_node("DropShadowVfx") as DropShadowVfx
	ds.update_shadow(true, payload_pos, summit_y, Vector2.ZERO, 2.20, 2.20, 0.0, 0.20)

	var sky_mood: SkyMood = _main.get_node("SkyMood") as SkyMood
	sky_mood.set_mood_immediate(1.25)
	var backdrop: SkyBackdrop = _main.get_node("SkyBackdrop") as SkyBackdrop
	backdrop.set_anchor_height(summit_y)
	backdrop.set_title_framing(false, true)

	var cam: SpireCamera = _main.get_node("MainCamera") as SpireCamera
	cam.set_showcase_framing(Vector3(0.35, summit_y + 0.65, 0.0), 8.2, 34.0, 24.0)
	_hud.visible = false


func _save_shot(name_stem: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	var p: String = "%s/%s.png" % [OUT_DIR, name_stem]
	img.save_png(p)
	print("V10_POLISH_SHOT | %s | %dx%d" % [p, img.get_width(), img.get_height()])


func _finish() -> void:
	SaveManager.reduced_motion = false
	SaveManager.display_mode = "windowed"
	var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null:
		we.environment = null
	_main.queue_free()
	get_tree().quit(0)
