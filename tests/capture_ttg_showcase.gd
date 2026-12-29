extends Node
## Windowed GPU showcase capture for Tower to Galaxy v1.0.0 Final Rebrand:
##   1) sculta_src/previews/ttg_title_orbit.png    (2x2 sheet: 0 / 90 / 180 / 270 deg w/ TOWER TO GALAXY)
##   2) sculta_src/previews/ttg_modes_campaign.png (4-panel strip: MODES STAR BLITZ, W2 Zephyr Peak, W4 Galaxy Finale, SETTINGS)

const OUT_DIR: String = "res://sculta_src/previews"

var _main: Node3D
var _hud: SolarisHud
var _shot_idx: int = 0
var _wait_frames: int = 0
var _orbit_angles: Array[float] = [0.0, 90.0, 180.0, 270.0]
var _orbit_imgs: Array[Image] = []
var _ui_imgs: Array[Image] = []
var _quit_code: int = -1
var _quit_delay: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("TTG_CAPTURE | ok=false | err=load_main_failed")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_hud = _main.get_node("SolarisHud") as SolarisHud
	_prepare_shot(0)


func _prepare_shot(idx: int) -> void:
	_shot_idx = idx
	_wait_frames = 14
	match idx:
		0, 1, 2, 3:
			_main.call("setup_phase85_title_orbit_angle", _orbit_angles[idx])
		4:
			_main.call("setup_phase75_modes_showcase")
			_hud.settle_ui_transition_immediately()
		5:
			_main.call("setup_phase75_world_map_showcase")
			_hud.get_world_map_panel().select_world(1) # W2 -> Zephyr Peak
			_hud.settle_ui_transition_immediately()
		6:
			_main.call("setup_phase75_world_map_showcase")
			_hud.get_world_map_panel().select_world(3) # W4 -> Galaxy Finale
			_hud.settle_ui_transition_immediately()
		7:
			_main.call("setup_phase85_title_orbit_angle", 34.0)
			_hud.show_settings()
			_hud.settle_ui_transition_immediately()


func _process(_delta: float) -> void:
	if _quit_code >= 0:
		_quit_delay -= 1
		if _quit_delay <= 0:
			get_tree().quit(_quit_code)
		return
	if _wait_frames > 0:
		_wait_frames -= 1
		return

	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("TTG_CAPTURE | ok=false | err=empty_image | shot=%d" % _shot_idx)
		_finish(1)
		return

	var abs_dir: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	if _shot_idx <= 3:
		_orbit_imgs.append(img.duplicate())
		if _shot_idx == 3:
			var tw: int = 540
			var th: int = 960
			var sheet: Image = Image.create(tw * 2, th * 2, false, Image.FORMAT_RGBA8)
			for i: int in range(4):
				var t: Image = _orbit_imgs[i]
				t.resize(tw, th, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(t, Rect2i(0, 0, tw, th), Vector2i((i % 2) * tw, int(i / 2) * th))
			var out_orbit: String = abs_dir + "/ttg_title_orbit.png"
			sheet.save_png(out_orbit)
			print("TTG_CAPTURE | saved=%s" % out_orbit)
		_prepare_shot(_shot_idx + 1)
	else:
		_ui_imgs.append(img.duplicate())
		if _shot_idx < 7:
			_prepare_shot(_shot_idx + 1)
		else:
			var pw: int = 450
			var ph: int = 800
			var strip: Image = Image.create(pw * 4, ph, false, Image.FORMAT_RGBA8)
			for i: int in range(4):
				var panel: Image = _ui_imgs[i]
				panel.resize(pw, ph, Image.INTERPOLATE_LANCZOS)
				strip.blit_rect(panel, Rect2i(0, 0, pw, ph), Vector2i(i * pw, 0))
			var out_ui: String = abs_dir + "/ttg_modes_campaign.png"
			strip.save_png(out_ui)
			print("TTG_CAPTURE | saved=%s" % out_ui)
			print("TTG_CAPTURE | ok=true")
			_finish(0)


func _finish(code: int) -> void:
	if is_instance_valid(_main):
		var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null:
			we.environment = null
		_main.queue_free()
	_quit_code = code
	_quit_delay = 3
