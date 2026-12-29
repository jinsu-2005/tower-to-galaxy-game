extends Node
## Windowed GPU-rendered visual approval capture for Solaris Spire Phase 3.
## Renders 6 varied-accent stories on the floating sanctuary island + swinging 7th block
## under Coral Sunset lighting with clouds, distant sky pillars, and glowing windows.

const OUT_PATH: String = "res://sculta_src/previews/phase3_ingame.png"

var _main: Node3D
var _frames: int = 0
var _saved: bool = false
var _exit_code: int = 0


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(720, 1280))
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("SHOWCASE_CAPTURE | ok=false | err=failed_load_main")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_main.call_deferred("setup_showcase_scene")


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 24 and not _saved:
		_saved = true
		var img: Image = get_viewport().get_texture().get_image()
		if img == null or img.is_empty():
			print("SHOWCASE_CAPTURE | ok=false | err=empty_viewport_image")
			_exit_code = 1
		else:
			var err: Error = img.save_png(OUT_PATH)
			print("SHOWCASE_CAPTURE | ok=%s | size=%dx%d | path=%s" % [
				str(err == OK),
				img.get_width(),
				img.get_height(),
				OUT_PATH,
			])
			_exit_code = 0 if err == OK else 1
		# Free WorldEnvironment sky & scene gracefully 2 frames before quitting so GLES3 releases sky cubemaps cleanly
		var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null:
			we.environment = null
		_main.queue_free()
	elif _saved and _frames >= 27:
		get_tree().quit(_exit_code)
