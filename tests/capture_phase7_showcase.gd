extends Node
## Windowed GPU-rendered visual approval capture for Phase 7 (720x1280 portrait, gl_compatibility).
## Captures all 3 required Phase 7 screenshots cleanly in a single session:
##   1) phase7_world_map.png          — Scrollable 4-World / 16-Level Sanctuary Campaign Map with 1-3★ medallions
##   2) phase7_gameplay_overdrive.png — Gameplay showcasing Anchor, Prism, narrow 1.85m Obelisk, Wind Vane + Streaks,
##                                      Left Goal Progress Meter, Power-Up tray, and wind-compensated 3D Overdrive beam
##   3) phase7_level_complete.png     — Campaign Level Complete celebration with 3★ stamp showcase & shard reward!

const OUT_MAP: String = "res://sculta_src/previews/phase7_world_map.png"
const OUT_OVERDRIVE: String = "res://sculta_src/previews/phase7_gameplay_overdrive.png"
const OUT_VICTORY: String = "res://sculta_src/previews/phase7_level_complete.png"

var _main: Node3D
var _frames: int = 0
var _ok_map: bool = false
var _ok_od: bool = false
var _ok_vic: bool = false
var _done: bool = false


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(720, 1280))
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("PHASE7_CAPTURE | ok=false | err=failed_load_main")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_main.call_deferred("setup_phase7_world_map_showcase")


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 22:
		_ok_map = _save_shot("WORLD_MAP", OUT_MAP)
		_main.call("setup_phase7_overdrive_showcase")
	elif _frames == 46:
		_ok_od = _save_shot("OVERDRIVE", OUT_OVERDRIVE)
		_main.call("setup_phase7_victory_showcase")
	elif _frames == 70 and not _done:
		_done = true
		_ok_vic = _save_shot("VICTORY", OUT_VICTORY)
		var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null:
			we.environment = null
		_main.queue_free()
	elif _done and _frames >= 74:
		get_tree().quit(0 if (_ok_map and _ok_od and _ok_vic) else 1)


func _save_shot(tag: String, path: String) -> bool:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("PHASE7_CAPTURE_%s | ok=false | err=empty_image" % tag)
		return false
	var err: Error = img.save_png(path)
	var ok: bool = (err == OK)
	print("PHASE7_CAPTURE_%s | ok=%s | size=%dx%d | path=%s" % [tag, str(ok), img.get_width(), img.get_height(), path])
	return ok
