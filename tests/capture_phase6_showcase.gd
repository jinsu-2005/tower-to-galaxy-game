extends Node
## Windowed GPU-rendered visual approval capture for Phase 6 (720x1280 portrait, gl_compatibility).
## Captures two deterministic shots cleanly in a single session:
##   1) phase6_title.png        — Live 3D Title Screen with orbiting spire, Jinsu J signature, v0.6.0 & SVG icons
##   2) phase6_hud_gameover.png — Gamified HUD + Visual Color-Swatch Game Over card with synced shards & NEW BEST!

const OUT_TITLE: String = "res://sculta_src/previews/phase6_title.png"
const OUT_GAMEOVER: String = "res://sculta_src/previews/phase6_hud_gameover.png"

var _main: Node3D
var _frames: int = 0
var _ok_title: bool = false
var _ok_gameover: bool = false
var _done: bool = false


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(720, 1280))
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("PHASE6_CAPTURE | ok=false | err=failed_load_main")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_main.call_deferred("setup_phase6_title_showcase")


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 22:
		var img1: Image = get_viewport().get_texture().get_image()
		if img1 != null and not img1.is_empty():
			var err1: Error = img1.save_png(OUT_TITLE)
			_ok_title = (err1 == OK)
			print("PHASE6_CAPTURE_TITLE | ok=%s | size=%dx%d | path=%s" % [
				str(_ok_title), img1.get_width(), img1.get_height(), OUT_TITLE
			])
		_main.call("setup_phase6_gameover_showcase")
	elif _frames == 46 and not _done:
		_done = true
		var img2: Image = get_viewport().get_texture().get_image()
		if img2 != null and not img2.is_empty():
			var err2: Error = img2.save_png(OUT_GAMEOVER)
			_ok_gameover = (err2 == OK)
			print("PHASE6_CAPTURE_GAMEOVER | ok=%s | size=%dx%d | path=%s" % [
				str(_ok_gameover), img2.get_width(), img2.get_height(), OUT_GAMEOVER
			])
		var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null:
			we.environment = null
		_main.queue_free()
	elif _done and _frames >= 50:
		get_tree().quit(0 if (_ok_title and _ok_gameover) else 1)
