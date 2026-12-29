extends Node
## Deterministic 720x1280 @ 30fps GPU showcase recorder for Tower to Galaxy v1.0.0.
## Streams raw RGB8 frames into %TEMP%/clip{1..4}.rgb (or res://.local_save/trailer_tmp/)
## and captures 6 clean notification-free 720x1280 screenshots into res://media/screenshots/.
## Run windowed with: --fixed-fps 30

const W: int = 720
const H: int = 1280
var TMP_DIR: String = OS.get_environment("TEMP") if not OS.get_environment("TEMP").is_empty() else ProjectSettings.globalize_path("res://.local_save/trailer_tmp")
const SHOTS_DIR: String = "res://media/screenshots"

var _svp: SubViewport
var _main: Node3D
var _hud: SolarisHud
var _cam: SpireCamera
var _clip_idx: int = 0
var _frame_in_clip: int = 0
var _warmup: int = 4
var _file: FileAccess
var _clip_lengths: Array[int] = [126, 246, 216, 138] # 4.2s, 8.2s, 7.2s, 4.6s
var _quit_code: int = -1
var _quit_delay: int = 0

# Clip 2 live drop tracker
var _c2_drop_step: int = 0
var _c2_wait: int = 0
var _c2_shot_saved: bool = false

# Clip 3 & 4 flags
var _c3_power_ready: bool = false
var _c3_chrono_fired: bool = false
var _c3_brace_fired: bool = false
var _c3_map_w1_shown: bool = false
var _c3_map_w4_shown: bool = false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(TMP_DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS_DIR))

	# Exact native 720x1280 SubViewport so desktop scaling never shrinks captured frames!
	_svp = SubViewport.new()
	_svp.name = "CaptureViewport"
	_svp.size = Vector2i(W, H)
	_svp.own_world_3d = true
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_svp.msaa_3d = Viewport.MSAA_2X
	add_child(_svp)

	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("TRAILER_CAP | ok=false | err=load_main_failed")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	_svp.add_child(_main)
	_hud = _main.get_node("SolarisHud") as SolarisHud
	_cam = _main.get_node("MainCamera") as SpireCamera

	_begin_clip(0)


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
		print("TRAILER_CAP | ok=false | err=open_rgb_failed | path=%s" % path)
		_finish(1)
		return

	match idx:
		0:
			# Clip 1: Pure #000000 unified-crest splash -> silky Title Screen orbit!
			if SaveManager != null:
				SaveManager.best_score = 4850
				SaveManager.sun_shards = 84
			if PaletteCatalog != null:
				PaletteCatalog.set_active_palette(&"terracotta")
			_main.call("enter_splash")
			_main.set("_is_showcase_mode", true)
			_warmup = 0
		1:
			# Clip 2: Live stacking, Star Resonance, Star Prism shard fly-in, Galaxy Overdrive!
			_setup_clip2_stack()
			_warmup = 3
		2:
			# Clip 3: GAME MODES -> SLOW-MO & BRACE action -> Campaign World Map switch!
			_c3_power_ready = false
			_c3_chrono_fired = false
			_c3_brace_fired = false
			_c3_map_w1_shown = false
			_c3_map_w4_shown = false
			_main.call("setup_phase75_modes_showcase")
			_hud.settle_ui_transition_immediately()
			_warmup = 3
		3:
			# Clip 4: Campaign Victory (3 stars stamp sequentially, confetti fountain, UNLOCKED badge, 3.5s ring!)
			_setup_clip4_victory()
			_warmup = 3


func _setup_clip2_stack() -> void:
	if SaveManager != null:
		SaveManager.chrono_calm_charges = 3
		SaveManager.golden_brace_charges = 3
		SaveManager.sun_shards = 72
	_main.call("start_campaign_level", 1, false)
	_main.set("_is_showcase_mode", false)
	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var specs: Array[Dictionary] = [
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 0},
		{"tier": TowerBlock.BlockTier.ARCHWAY, "accent": 1},
	]
	var cur_y: float = 0.0
	var stacked_arr: Array = _main.get("_stacked_blocks") as Array
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var blk: TowerBlock = TowerBlock.new()
		blk.name = "Floor_%03d" % (i + 1)
		blk.setup(spec["tier"] as TowerBlock.BlockTier, i + 1, int(spec["accent"]), false)
		tr.add_child(blk)
		blk.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, cur_y + TowerBlock.HALF_HEIGHT, 0.0))
		blk.reset_physics_interpolation()
		blk.freeze_settled()
		stacked_arr.append(blk)
		cur_y += TowerBlock.BLOCK_HEIGHT

	_main.set("floor_count", 2)
	_main.set("score", 400)
	_main.set("streak", 2)
	_main.set("max_streak", 2)
	_main.set("_summit_y", cur_y)
	_main.set("_support_width", TowerBlock.STANDARD_WIDTH)
	_main.get("_sky_mood").call("set_mood_immediate", 1.12)
	_main.get("_sky_backdrop").call("set_anchor_height", 1.4)
	_main.get("_sky_backdrop").call("set_title_framing", false, true)
	_cam.transition_to_play(cur_y, true)
	# Force next drops to showcase LANTERN -> PRISM -> CROWN!
	var lvl_cfg: Dictionary = _main.get("active_level_cfg") as Dictionary
	lvl_cfg["special_floors"] = {3: TowerBlock.BlockTier.LANTERN, 4: TowerBlock.BlockTier.PRISM, 5: TowerBlock.BlockTier.TERRACOTTA, 6: TowerBlock.BlockTier.CROWN}
	_main.set("active_level_cfg", lvl_cfg)
	_main.call("_arm_next_block", true)
	_hud.setup_showcase_hud_state(400, 4850, 2, 2, 72, 3, 3)
	_c2_drop_step = 0
	_c2_wait = 10
	_c2_shot_saved = false


func _setup_clip3_powerups() -> void:
	if SaveManager != null:
		SaveManager.chrono_calm_charges = 3
		SaveManager.golden_brace_charges = 3
		SaveManager.sun_shards = 84
	_main.call("start_arcade_mode", &"endless", false)
	_main.set("_is_showcase_mode", false)
	var tr: Node3D = _main.get_node("TowerRoot") as Node3D
	var specs: Array[Dictionary] = [
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 0, "res": false},
		{"tier": TowerBlock.BlockTier.ANCHOR, "accent": 1, "res": true},
		{"tier": TowerBlock.BlockTier.ARCHWAY, "accent": 2, "res": true},
		{"tier": TowerBlock.BlockTier.LANTERN, "accent": 3, "res": true},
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
	_main.set("score", 1450)
	_main.set("streak", 3)
	_main.set("_summit_y", cur_y)
	_main.set("_support_width", TowerBlock.STANDARD_WIDTH)
	_main.get("_sky_mood").call("set_mood_immediate", 1.25)
	_main.get("_sky_backdrop").call("set_anchor_height", 2.0)
	_main.get("_sky_backdrop").call("set_title_framing", false, true)
	_cam.transition_to_play(cur_y, true)
	_main.call("_arm_next_block", true)
	_main.set("_hud_touch_guard_timer", 0.0)
	_main.call("_emit_powerups_state")
	_hud.call("_update_hud_readouts", 1450, 4850, 4, 3, 84)
	if _hud.get("_tap_hint_pill") != null:
		(_hud.get("_tap_hint_pill") as Control).visible = false


func _setup_clip4_victory() -> void:
	if SaveManager != null:
		SaveManager.sun_shards = 120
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
		{"tier": TowerBlock.BlockTier.TERRACOTTA, "accent": 3},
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
	_main.set("score", 2450)
	_main.set("_summit_y", cur_y)
	_main.get("_crane").call("set_crane_visible", false)
	_main.get("_sky_mood").call("set_mood_immediate", 1.15)
	_main.get("_sky_backdrop").call("set_anchor_height", 2.6)
	_main.get("_sky_backdrop").call("set_title_framing", true, true)
	_cam.set_showcase_framing(Vector3(0.0, 3.0, 0.0), 17.8, 34.0, 14.5)
	_main.call("_spawn_victory_confetti", Vector3(0.0, cur_y + 0.35, 0.0), true)
	_hud.call("_update_hud_readouts", 2450, 2450, 6, 4, 120)
	_hud.call("_on_campaign_victory", 1, 2450, 6, 4, 3, 25, true)


func _process(_delta: float) -> void:
	if _quit_code >= 0:
		_quit_delay -= 1
		if _quit_delay <= 0:
			get_tree().quit(_quit_code)
		return
	if _warmup > 0:
		_warmup -= 1
		return

	_drive_clip_logic()

	var img: Image = _svp.get_texture().get_image()
	if img == null or img.is_empty():
		print("TRAILER_CAP | ok=false | err=empty_frame | clip=%d | f=%d" % [_clip_idx, _frame_in_clip])
		_finish(1)
		return

	# Save crisp 720x1280 showcase PNGs at peak storytelling moments!
	_maybe_save_screenshot(img)

	img.convert(Image.FORMAT_RGB8)
	_file.store_buffer(img.get_data())

	_frame_in_clip += 1
	if _frame_in_clip >= _clip_lengths[_clip_idx]:
		print("TRAILER_CAP | clip=%d_done | frames=%d" % [_clip_idx + 1, _frame_in_clip])
		if _clip_idx < _clip_lengths.size() - 1:
			_begin_clip(_clip_idx + 1)
		else:
			if _file != null:
				_file.flush()
				_file.close()
				_file = null
			print("TRAILER_CAP | ok=true")
			_finish(0)


func _drive_clip_logic() -> void:
	match _clip_idx:
		0:
			# Clip 1: Splash fades naturally (~32 frames), then smooth sunlit front-3/4 orbit (16 -> 52 deg)
			if _frame_in_clip >= 32 and int(_main.get("app_flow")) == 1:
				var t: float = float(_frame_in_clip - 32) / float(_clip_lengths[0] - 32)
				var yaw_deg: float = lerpf(16.0, 52.0, t)
				_cam.set_showcase_framing(Vector3(0.0, 1.90, 0.0), 16.4, yaw_deg, 14.2)
		1:
			# Clip 2: Real physics drops for F3 (LANTERN -> Resonance x3), F4 (PRISM -> crystal + shards), F5 (TERRACOTTA -> Overdrive x5)
			var st: int = int(_main.get("state"))
			var fc: int = int(_main.get("floor_count"))
			if _c2_drop_step < 3 and st == 0 and fc == 2 + _c2_drop_step:
				_c2_wait -= 1
				if _c2_wait <= 0:
					var crane: CraneRig = _main.get_node("CraneRig") as CraneRig
					crane.set_swing_frozen(true, 0.0)
					_main.set("_input_lock_timer", 0.0)
					_main.call("handle_primary_tap")
					_c2_drop_step += 1
					_c2_wait = 16
		2:
			if _frame_in_clip == 54 and not _c3_power_ready:
				_c3_power_ready = true
				_setup_clip3_powerups()
			elif _frame_in_clip == 64 and not _c3_chrono_fired:
				_c3_chrono_fired = true
				_main.call("activate_chrono_calm")
			elif _frame_in_clip == 102 and not _c3_brace_fired:
				_c3_brace_fired = true
				_main.call("activate_golden_brace")
			elif _frame_in_clip == 144 and not _c3_map_w1_shown:
				_c3_map_w1_shown = true
				_main.call("setup_phase75_world_map_showcase")
				_hud.get_world_map_panel().select_world(0) # STARLIT COAST
				_hud.settle_ui_transition_immediately()
			elif _frame_in_clip == 180 and not _c3_map_w4_shown:
				_c3_map_w4_shown = true
				_hud.get_world_map_panel().select_world(3) # OBSIDIAN ZENITH (Galaxy Finale)
		3:
			# Clip 4: Slow subtle camera orbit behind victory confetti!
			var t: float = float(_frame_in_clip) / float(_clip_lengths[3])
			var yaw_deg: float = lerpf(28.0, 44.0, t)
			_cam.set_showcase_framing(Vector3(0.0, 3.0, 0.0), 17.8, yaw_deg, 14.5)


func _maybe_save_screenshot(img: Image) -> void:
	var base: String = ProjectSettings.globalize_path(SHOTS_DIR)
	if _clip_idx == 0 and _frame_in_clip == 82:
		img.save_png(base + "/01_title.png")
		print("TRAILER_CAP | shot=01_title.png")
	elif _clip_idx == 1 and not _c2_shot_saved and int(_main.get("floor_count")) >= 4 and _hud.get_active_flyin_count() > 0:
		img.save_png(base + "/02_gameplay_combo.png")
		_c2_shot_saved = true
		print("TRAILER_CAP | shot=02_gameplay_combo.png | f=%d" % _frame_in_clip)
	elif _clip_idx == 1 and not _c2_shot_saved and _frame_in_clip == _clip_lengths[1] - 12:
		img.save_png(base + "/02_gameplay_combo.png")
		_c2_shot_saved = true
		print("TRAILER_CAP | shot=02_gameplay_combo.png (fallback) | f=%d" % _frame_in_clip)
	elif _clip_idx == 2 and _frame_in_clip == 28:
		img.save_png(base + "/04_game_modes.png")
		print("TRAILER_CAP | shot=04_game_modes.png")
	elif _clip_idx == 2 and _frame_in_clip == 108:
		img.save_png(base + "/03_powerups_action.png")
		print("TRAILER_CAP | shot=03_powerups_action.png")
	elif _clip_idx == 2 and _frame_in_clip == 198:
		img.save_png(base + "/05_campaign_worlds.png")
		print("TRAILER_CAP | shot=05_campaign_worlds.png")
	elif _clip_idx == 3 and _frame_in_clip == 66:
		img.save_png(base + "/06_victory_confetti.png")
		print("TRAILER_CAP | shot=06_victory_confetti.png")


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
