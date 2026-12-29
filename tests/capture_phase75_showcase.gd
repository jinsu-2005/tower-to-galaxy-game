extends Node
## Windowed GPU-rendered 5-shot visual approval capture for Phase 7.5 (720x1280 portrait, gl_compatibility).
## Captures:
##   1) phase75_title.png        — 4-Zone Hero Title Screen (PLAY + MODES/WORKSHOP + 80px circular Settings + Outfit font)
##   2) phase75_arcade_modes.png — Instant Arcade Modes screen (Campaign banner + 4 unlocked Mode Cards)
##   3) phase75_world_map.png    — Tabbed 1-World-at-a-Time Campaign Map with 56px level numbers & big stars
##   4) phase75_workshop.png     — Zero-sentence visual Workshop (Power-Ups cards + live 3D spire preview)
##   5) phase75_gameplay_hud.png — 68px score, Solar Blitz 48.5s timer, clear upper sky, 88x88 floating circular Power-Ups

const OUT_TITLE: String = "res://sculta_src/previews/phase75_title.png"
const OUT_MODES: String = "res://sculta_src/previews/phase75_arcade_modes.png"
const OUT_MAP: String = "res://sculta_src/previews/phase75_world_map.png"
const OUT_WORKSHOP: String = "res://sculta_src/previews/phase75_workshop.png"
const OUT_HUD: String = "res://sculta_src/previews/phase75_gameplay_hud.png"

var _main: Node3D
var _frames: int = 0
var _ok_all: bool = true
var _done: bool = false


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(720, 1280))
	var packed: PackedScene = load("res://spire/main.tscn") as PackedScene
	if packed == null:
		print("PHASE75_CAPTURE | ok=false | err=failed_load_main")
		get_tree().quit(1)
		return
	_main = packed.instantiate() as Node3D
	add_child(_main)
	_main.call_deferred("setup_phase75_title_showcase")


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 22:
		_ok_all = _save_shot("TITLE", OUT_TITLE) and _ok_all
		_main.call("setup_phase75_modes_showcase")
	elif _frames == 44:
		_ok_all = _save_shot("MODES", OUT_MODES) and _ok_all
		_main.call("setup_phase75_world_map_showcase")
	elif _frames == 66:
		_ok_all = _save_shot("WORLD_MAP", OUT_MAP) and _ok_all
		_main.call("setup_phase75_workshop_showcase")
	elif _frames == 88:
		_ok_all = _save_shot("WORKSHOP", OUT_WORKSHOP) and _ok_all
		_main.call("setup_phase75_gameplay_hud_showcase")
	elif _frames == 110 and not _done:
		_done = true
		_ok_all = _save_shot("GAMEPLAY_HUD", OUT_HUD) and _ok_all
		var we: WorldEnvironment = _main.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null:
			we.environment = null
		_main.queue_free()
	elif _done and _frames >= 114:
		get_tree().quit(0 if _ok_all else 1)


func _save_shot(tag: String, path: String) -> bool:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("PHASE75_CAPTURE_%s | ok=false | err=empty_image" % tag)
		return false
	var err: Error = img.save_png(path)
	var ok: bool = (err == OK)
	print("PHASE75_CAPTURE_%s | ok=%s | size=%dx%d | path=%s" % [tag, str(ok), img.get_width(), img.get_height(), path])
	return ok
