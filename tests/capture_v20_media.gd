extends Node
## Deterministic GPU Showcase Recorder for Tower to Galaxy v2.0.0:
##   - Default (Desktop 16:9, 1280x720 @ 30fps w/ --fixed-fps 30):
##       Streams 4 RGB8 clips into D:\Game Development\.cache\tmp\v20_trailer\clip{1..4}.rgb
##       and saves 4 crisp 1280x720 screenshots into res://media/screenshots/:
##         01_desktop_title.png, 02_desktop_galaxy.png, 03_game_modes.png, 04_victory_zoomout.png
##   - Mobile pass (pass `-- --mobile` on CLI):
##       Captures 2 authentic 720x1280 Android portrait screenshots (desktop keycaps & Quit hidden):
##         05_mobile_title.png, 06_mobile_galaxy.png

const TMP_DIR: String = "D:/Game Development/.cache/tmp/v20_trailer"
const SHOTS_DIR: String = "res://media/screenshots"

var _is_mobile_pass: bool = false
var _svp: SubViewport
var _main: Node3D
var _hud: SolarisHud
var _cam: SpireCamera
var _clip_idx: int = 0
var _frame_in_clip: int = 0
var _warmup: int = 4
var _file: FileAccess
var _clip_lengths: Array[int] = [102, 204, 126, 108] # 3.4s, 6.8s, 4.2s, 3.6s -> ~18s total @ 30fps
var _quit_code: int = -1
var _quit_delay: int = 0

var _c2_drop_step: int = 0
var _c2_wait: int = 0
var _c2_shot_saved: bool = false
var _c3_stage: int = 0
var _mob_step: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--mobile":
			_is_mobile_pass = true

	DirAccess.make_dir_recursive_absolute(TMP_DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS_DIR))

	var w: int = 720 if _is_mobile_pass else 1280
	var h: int = 1280 if _is_mobile_pass else 720

	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("V20_MEDIA | ok=false | err=load_main_failed")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D

	if _is_mobile_pass:
		_svp = SubViewport.new()
		_svp.name = "V20CaptureViewport"
		_svp.size = Vector2i(w, h)
		_svp.own_world_3d = true
		_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_svp.msaa_3d = Viewport.MSAA_2X
		add_child(_svp)
		_svp.add_child(_main)
	else:
		# Desktop 1280x720 uses the real main Viewport so project.godot's canvas_items/expand scaling matches Windows 1:1!
		add_child(_main)

	_hud = _main.get_node("SolarisHud") as SolarisHud
	_cam = _main.get_node("MainCamera") as SpireCamera

	if _is_mobile_pass:
		_apply_mobile_preview_mask()
		_warmup = 4
	else:
		_begin_clip(0)


func _apply_mobile_preview_mask() -> void:
	# Hide Windows-only buttons/keycaps so 720x1280 captures match authentic Android hardware!
	for n_prop: String in ["_title_quit_btn", "_pause_quit_btn", "_chrono_keycap", "_brace_keycap"]:
		var ctrl: Control = _hud.get(n_prop) as Control
		if ctrl != null:
			ctrl.visible = false
	var tap_lbl: Label = _hud.get("_tap_hint_label") as Label
	if tap_lbl != null:
		tap_lbl.text = "TAP TO DROP"


func _begin_clip(idx: int) -> void:
	if _file != null:
		_file.flush()
		_file.close()
		_file = null

	_clip_idx = idx
	_frame_in_clip = 0
	_warmup = 3

	var path: String = "%s/clip%d.rgb" % [TMP_DIR, idx + 1]
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		print("V20_MEDIA | ok=false | err=open_rgb_failed | path=%s" % path)
		_finish(1)
		return

	match idx:
		0:
			# Clip 1: Brand-new vibrant OLED Splash -> 16:9 Live 3D Orbiting Title Screen (v2.0.0)
			if SaveManager != null:
				SaveManager.best_score = 7420
				SaveManager.sun_shards = 96
			if PaletteCatalog != null:
				PaletteCatalog.set_active_palette(&"terracotta")
			_main.call("enter_splash")
			_main.set("_is_showcase_mode", true)
			_warmup = 0
		1:
			# Clip 2: Live Deep Galaxy climbing w/ Constellations, 3D Best Line, Clipped Contact Shadow & Perfect Drops!
			_setup_clip2_galaxy_climb()
			_warmup = 3
		2:
			# Clip 3: Game Modes (w/ Gear Settings icon) -> Slow-Mo + Golden Brace Action
			_c3_stage = 0
			_main.call("setup_phase75_modes_showcase")
			_hud.settle_ui_transition_immediately()
			_warmup = 3
		3:
			# Clip 4: Full-Tower Zoom-Out Victory Celebration w/ Confetti!
			_setup_clip4_victory()
			_warmup = 3


func _setup_clip2_galaxy_climb() -> void:
	if SaveManager != null:
		SaveManager.chrono_calm_charges = 3
		SaveManager.golden_brace_charges = 3
		SaveManager.sun_shards = 84
		SaveManager.drop_shadow_enabled = true
		SaveManager.best_endless_floors = 4
	_main.call("start_arcade_mode", &"endless", false)
	_main.set("_is_showcase_mode", false)
	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var specs: Array[Dictionary] = [
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 0},
		{"tier": TowerBlock.BlockTier.ARCHWAY, "accent": 1},
		{"tier": TowerBlock.BlockTier.LANTERN, "accent": 2},
	]
	var cur_y: float = 0.0
	var stacked_arr: Array = _main.get("_stacked_blocks") as Array
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var blk: TowerBlock = TowerBlock.new()
		blk.name = "Floor_%03d" % (i + 1)
		blk.setup(spec["tier"] as TowerBlock.BlockTier, i + 1, int(spec["accent"]), true)
		tr.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, cur_y + TowerBlock.HALF_HEIGHT, 0.0))
		blk.reset_physics_interpolation()
		blk.freeze_settled()
		stacked_arr.append(blk)
		cur_y += TowerBlock.BLOCK_HEIGHT

	_main.set("floor_count", 3)
	_main.set("score", 1450)
	_main.set("streak", 3)
	_main.set("max_streak", 3)
	_main.set("_summit_y", cur_y)
	_main.set("_support_width", TowerBlock.STANDARD_WIDTH)
	_main.get("_sky_mood").call("set_mood_immediate", 3.65)
	_main.get("_sky_mood").call("set_target_mood", 4.0)
	_main.get("_sky_backdrop").call("set_anchor_height", cur_y)
	_main.get("_sky_backdrop").call("set_title_framing", false, true)
	var bl: BestLineVfx = _main.get_node("BestLineVfx") as BestLineVfx
	bl.configure_best_floor(4, Vector2.ZERO)
	_cam.apply_viewport_aspect_settings(Vector2(1280.0, 720.0))
	_cam.transition_to_play(cur_y, true)
	_main.call("_arm_next_block", true)
	_hud.setup_showcase_hud_state(1450, 7420, 3, 3, 84, 3, 3)
	_c2_drop_step = 0
	_c2_wait = 18
	_c2_shot_saved = false


func _setup_clip3_powerups() -> void:
	if SaveManager != null:
		SaveManager.chrono_calm_charges = 3
		SaveManager.golden_brace_charges = 3
		SaveManager.sun_shards = 96
		SaveManager.drop_shadow_enabled = true
	_main.call("start_arcade_mode", &"endless", false)
	_main.set("_is_showcase_mode", false)
	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var specs: Array[Dictionary] = [
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 0, "res": false},
		{"tier": TowerBlock.BlockTier.ANCHOR, "accent": 1, "res": true},
		{"tier": TowerBlock.BlockTier.ARCHWAY, "accent": 2, "res": true},
		{"tier": TowerBlock.BlockTier.PRISM, "accent": 3, "res": true},
	]
	var cur_y: float = 0.0
	var stacked_arr: Array = _main.get("_stacked_blocks") as Array
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var blk: TowerBlock = TowerBlock.new()
		blk.name = "Floor_%03d" % (i + 1)
		blk.setup(spec["tier"] as TowerBlock.BlockTier, i + 1, int(spec["accent"]), bool(spec["res"]))
		tr.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, cur_y + TowerBlock.HALF_HEIGHT, 0.0))
		blk.reset_physics_interpolation()
		if i == 0:
			blk.freeze_settled()
		stacked_arr.append(blk)
		cur_y += TowerBlock.BLOCK_HEIGHT

	_main.set("floor_count", 4)
	_main.set("score", 3650)
	_main.set("streak", 4)
	_main.set("_summit_y", cur_y)
	_main.set("_support_width", TowerBlock.STANDARD_WIDTH)
	_main.get("_sky_mood").call("set_mood_immediate", 3.90)
	_main.get("_sky_backdrop").call("set_anchor_height", cur_y)
	_main.get("_sky_backdrop").call("set_title_framing", false, true)
	_cam.apply_viewport_aspect_settings(Vector2(1280.0, 720.0))
	_cam.transition_to_play(cur_y, true)
	_main.call("_arm_next_block", true)
	_main.set("_hud_touch_guard_timer", 0.0)
	_main.call("_emit_powerups_state")
	_hud.call("_update_hud_readouts", 3650, 7420, 4, 4, 96)
	if _hud.get("_tap_hint_pill") != null:
		(_hud.get("_tap_hint_pill") as Control).visible = false


func _setup_clip4_victory() -> void:
	if SaveManager != null:
		SaveManager.sun_shards = 128
		SaveManager.last_newly_unlocked_level = 2
	_main.call("start_campaign_level", 1, false)
	_main.set("_is_showcase_mode", true)
	if PaletteCatalog != null:
		PaletteCatalog.set_active_palette(&"terracotta")
	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var specs: Array[Dictionary] = [
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 0},
		{"tier": TowerBlock.BlockTier.ARCHWAY, "accent": 1},
		{"tier": TowerBlock.BlockTier.LANTERN, "accent": 2},
		{"tier": TowerBlock.BlockTier.ANCHOR, "accent": 3},
		{"tier": TowerBlock.BlockTier.PRISM, "accent": 4},
		{"tier": TowerBlock.BlockTier.CROWN, "accent": 0},
	]
	var cur_y: float = 0.0
	var stacked_arr: Array = _main.get("_stacked_blocks") as Array
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var blk: TowerBlock = TowerBlock.new()
		blk.name = "VicFloor_%02d" % (i + 1)
		blk.setup(spec["tier"] as TowerBlock.BlockTier, i + 1, int(spec["accent"]), true)
		tr.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, cur_y + TowerBlock.HALF_HEIGHT, 0.0))
		blk.reset_physics_interpolation()
		blk.freeze_settled()
		stacked_arr.append(blk)
		cur_y += TowerBlock.BLOCK_HEIGHT

	_main.set("floor_count", 6)
	_main.set("score", 4850)
	_main.set("_summit_y", cur_y)
	_main.get("_crane").call("set_crane_visible", false)
	_main.get("_sky_mood").call("set_mood_immediate", 3.85)
	_main.get("_sky_backdrop").call("set_anchor_height", cur_y * 0.5)
	_main.get("_sky_backdrop").call("set_title_framing", false, true)
	_cam.apply_viewport_aspect_settings(Vector2(1280.0, 720.0))
	_cam.set_full_tower_showcase(cur_y, Vector2.ZERO, true)
	_main.call("_spawn_victory_confetti", Vector3(0.0, cur_y + 0.35, 0.0), true)
	_hud.call("_on_campaign_victory", 1, 4850, 6, 5, 3, 25, true)


func _process(_delta: float) -> void:
	if _quit_code >= 0:
		_quit_delay -= 1
		if _quit_delay <= 0:
			get_tree().quit(_quit_code)
		return
	if _warmup > 0:
		_warmup -= 1
		return

	if _is_mobile_pass:
		_run_mobile_screenshots()
		return

	_drive_clip_logic()

	var cap_vp: Viewport = _svp if _svp != null else get_viewport()
	var img: Image = cap_vp.get_texture().get_image()
	if img == null or img.is_empty():
		print("V20_MEDIA | ok=false | err=empty_frame | clip=%d" % _clip_idx)
		_finish(1)
		return
	if img.get_width() != 1280 or img.get_height() != 720:
		img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)

	_maybe_save_desktop_screenshot(img)

	img.convert(Image.FORMAT_RGB8)
	_file.store_buffer(img.get_data())

	_frame_in_clip += 1
	if _frame_in_clip >= _clip_lengths[_clip_idx]:
		print("V20_MEDIA | clip=%d_done | frames=%d" % [_clip_idx + 1, _frame_in_clip])
		if _clip_idx < _clip_lengths.size() - 1:
			_begin_clip(_clip_idx + 1)
		else:
			if _file != null:
				_file.flush()
				_file.close()
				_file = null
			print("V20_MEDIA | desktop_ok=true")
			_finish(0)


func _run_mobile_screenshots() -> void:
	var base: String = ProjectSettings.globalize_path(SHOTS_DIR)
	match _mob_step:
		0:
			_main.call("setup_phase75_title_showcase")
			_main.get("_sky_mood").call("set_mood_immediate", 1.35)
			_cam.apply_viewport_aspect_settings(Vector2(720.0, 1280.0))
			_apply_mobile_preview_mask()
			_hud.settle_ui_transition_immediately()
			_mob_step = 1
			_warmup = 6
		1:
			var img1: Image = _svp.get_texture().get_image()
			img1.save_png(base + "/05_mobile_title.png")
			print("V20_MEDIA | shot=05_mobile_title.png | %dx%d" % [img1.get_width(), img1.get_height()])
			# Setup crisp Mobile Portrait Deep Galaxy Gameplay w/ Constellations + Clipped Contact Shadow + Best Line!
			if SaveManager != null:
				SaveManager.drop_shadow_enabled = true
				SaveManager.chrono_calm_charges = 2
				SaveManager.golden_brace_charges = 2
				SaveManager.sun_shards = 96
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
			var sy: float = float(tiers.size()) * TowerBlock.BLOCK_HEIGHT
			_main.set("_summit_y", sy)
			_main.set("_summit_center_xz", Vector2.ZERO)
			_main.set("_support_width", 2.20)
			_main.set("floor_count", 16)
			var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
			crane.configure_for_floor(17, sy, true, {}, TowerBlock.BlockTier.LANTERN)
			crane.load_payload(TowerBlock.BlockTier.LANTERN, 2, true)
			crane.set_swing_frozen(true, 0.0)
			var pivot: Node3D = crane.get_node_or_null("CablePivot") as Node3D
			if pivot != null:
				pivot.rotation.z = 0.04
			var ds: DropShadowVfx = _main.get_node("DropShadowVfx") as DropShadowVfx
			ds.update_shadow(true, crane.get_payload_world_position(), sy, Vector2.ZERO, 2.20, 2.20, 0.0, 0.22)
			var bl: BestLineVfx = _main.get_node("BestLineVfx") as BestLineVfx
			bl.configure_best_floor(5, Vector2.ZERO)
			_main.get("_sky_mood").call("set_mood_immediate", 4.0)
			_main.get("_sky_backdrop").call("set_anchor_height", sy)
			_main.get("_sky_backdrop").call("set_title_framing", false, true)
			_cam.apply_viewport_aspect_settings(Vector2(720.0, 1280.0))
			_cam.set_showcase_framing(Vector3(0.0, sy + 1.35, 0.0), 14.8, 34.0, 14.5)
			_hud.setup_showcase_hud_state(7420, 7420, 16, 5, 96, 2, 2)
			_apply_mobile_preview_mask()
			_hud.settle_ui_transition_immediately()
			_mob_step = 2
			_warmup = 6
		2:
			var img2: Image = _svp.get_texture().get_image()
			img2.save_png(base + "/06_mobile_galaxy.png")
			print("V20_MEDIA | shot=06_mobile_galaxy.png | %dx%d" % [img2.get_width(), img2.get_height()])
			print("V20_MEDIA | mobile_ok=true")
			_finish(0)


func _drive_clip_logic() -> void:
	match _clip_idx:
		0:
			if _frame_in_clip >= 30 and int(_main.get("app_flow")) == 1:
				var t: float = float(_frame_in_clip - 30) / float(_clip_lengths[0] - 30)
				var yaw_deg: float = lerpf(18.0, 50.0, t)
				_cam.apply_viewport_aspect_settings(Vector2(1280.0, 720.0))
				_cam.set_showcase_framing(Vector3(0.0, 1.90, 0.0), 16.0, yaw_deg, 14.2)
		1:
			# Let the block visibly swing over the clipped contact shadow, then drop cleanly on center for 3 crisp floors!
			var st: int = int(_main.get("state"))
			var fc: int = int(_main.get("floor_count"))
			if _c2_drop_step < 3 and st == 0 and fc == 3 + _c2_drop_step:
				_c2_wait -= 1
				if _c2_wait <= 0:
					var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
					crane.set_swing_frozen(true, 0.0)
					_main.set("_input_lock_timer", 0.0)
					_main.call("handle_primary_tap")
					_c2_drop_step += 1
					_c2_wait = 24
		2:
			if _frame_in_clip == 42 and _c3_stage == 0:
				_c3_stage = 1
				_setup_clip3_powerups()
			elif _frame_in_clip == 52 and _c3_stage == 1:
				_c3_stage = 2
				_main.call("activate_chrono_calm")
			elif _frame_in_clip == 88 and _c3_stage == 2:
				_c3_stage = 3
				_main.call("activate_golden_brace")
		3:
			var t: float = float(_frame_in_clip) / float(_clip_lengths[3])
			var yaw_deg: float = lerpf(26.0, 44.0, t)
			_cam.set_showcase_framing(Vector3(0.0, 2.85, 0.0), 16.8, yaw_deg, 13.5)


func _maybe_save_desktop_screenshot(img: Image) -> void:
	var base: String = ProjectSettings.globalize_path(SHOTS_DIR)
	if _clip_idx == 0 and _frame_in_clip == 74:
		img.save_png(base + "/01_desktop_title.png")
		print("V20_MEDIA | shot=01_desktop_title.png")
	elif _clip_idx == 1 and not _c2_shot_saved and _frame_in_clip == 14:
		# Save mid-swing right before drop 1 so Clipped Contact Shadow + 3D Best Line + Constellations + Crane all shine!
		img.save_png(base + "/02_desktop_galaxy.png")
		_c2_shot_saved = true
		print("V20_MEDIA | shot=02_desktop_galaxy.png")
	elif _clip_idx == 2 and _frame_in_clip == 22:
		img.save_png(base + "/03_game_modes.png")
		print("V20_MEDIA | shot=03_game_modes.png")
	elif _clip_idx == 3 and _frame_in_clip == 62:
		img.save_png(base + "/04_victory_zoomout.png")
		print("V20_MEDIA | shot=04_victory_zoomout.png")


func _finish(code: int) -> void:
	if _file != null:
		_file.flush()
		_file.close()
		_file = null
	if is_instance_valid(_main):
		var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null:
			we.environment = null
		_main.queue_free()
	_quit_code = code
	_quit_delay = 3
