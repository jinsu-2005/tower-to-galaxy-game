extends Node
## Windowed GPU showcase capture for Phase 8.5 (3 visual verification images):
##   1) sculta_src/previews/phase85_title_clean_orbit.png  (2x2 sheet: 0 / 90 / 180 / 270 deg)
##   2) sculta_src/previews/phase85_clouds_particles.png   (soft wrap-lit clouds + particles + shard fly-in)
##   3) sculta_src/previews/phase85_victory_confetti.png   (confetti fountain + UNLOCKED badge + 3.5s ring)

const OUT_DIR: String = "res://sculta_src/previews"

var _main: Node3D
var _shot_idx: int = 0
var _wait_frames: int = 0
var _orbit_angles: Array[float] = [0.0, 90.0, 180.0, 270.0]
var _orbit_imgs: Array[Image] = []
var _quit_code: int = -1
var _quit_delay: int = 0


func _ready() -> void:
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("P85_CAPTURE | ok=false | err=load_main_failed")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_prepare_shot(0)


func _prepare_shot(idx: int) -> void:
	_shot_idx = idx
	_wait_frames = 14
	match idx:
		0, 1, 2, 3:
			_main.call("setup_phase85_title_orbit_angle", _orbit_angles[idx])
		4:
			_main.call("setup_phase85_clouds_particles_showcase")
			_wait_frames = 18
		5:
			_main.call("setup_phase85_victory_confetti_showcase")
			_wait_frames = 18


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
		print("P85_CAPTURE | ok=false | err=empty_image | shot=%d" % _shot_idx)
		_finish(1)
		return

	var abs_dir: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	if _shot_idx <= 3:
		_orbit_imgs.append(img.duplicate())
		if _shot_idx == 3:
			var tile_w: int = 540
			var tile_h: int = 960
			var sheet: Image = Image.create(tile_w * 2, tile_h * 2, false, Image.FORMAT_RGBA8)
			for i: int in range(4):
				var t: Image = _orbit_imgs[i]
				t.resize(tile_w, tile_h, Image.INTERPOLATE_LANCZOS)
				var dx: int = (i % 2) * tile_w
				var dy: int = int(i / 2) * tile_h
				sheet.blit_rect(t, Rect2i(0, 0, tile_w, tile_h), Vector2i(dx, dy))
			var out_orbit: String = abs_dir + "/phase85_title_clean_orbit.png"
			sheet.save_png(out_orbit)
			print("P85_CAPTURE | saved=%s" % out_orbit)
		_prepare_shot(_shot_idx + 1)
	elif _shot_idx == 4:
		var out_cp: String = abs_dir + "/phase85_clouds_particles.png"
		img.save_png(out_cp)
		print("P85_CAPTURE | saved=%s" % out_cp)
		_prepare_shot(5)
	else:
		var out_vc: String = abs_dir + "/phase85_victory_confetti.png"
		img.save_png(out_vc)
		print("P85_CAPTURE | saved=%s" % out_vc)
		print("P85_CAPTURE | ok=true")
		_finish(0)


func _finish(code: int) -> void:
	if is_instance_valid(_main):
		var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null:
			we.environment = null
		_main.queue_free()
	_quit_code = code
	_quit_delay = 3
