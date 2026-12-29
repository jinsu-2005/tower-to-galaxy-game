class_name SafeAreaContainer
extends MarginContainer
## Responsive mobile safe-area container for Godot 4.8 (canvas_items + expand).
## Converts DisplayServer.get_display_safe_area() from physical window pixels to logical canvas units
## using get_viewport().get_visible_rect().size / DisplayServer.window_get_size(), clamped >= 0.

signal insets_applied(override_safe_area: Rect2i, override_window_size: Vector2i)

@export var base_padding_horizontal: float = 20.0
@export var base_padding_vertical: float = 18.0

var last_applied_insets: Vector4 = Vector4.ZERO # (left, top, right, bottom) in canvas units


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_safe_insets()
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.size_changed.connect(apply_safe_insets)


func apply_safe_insets(
	override_safe_area: Rect2i = Rect2i(),
	override_window_size: Vector2i = Vector2i()
) -> Vector4:
	var vp: Viewport = get_viewport()
	var canvas_size: Vector2 = vp.get_visible_rect().size if vp != null else Vector2(720.0, 1280.0)
	if canvas_size.x <= 0.0 or canvas_size.y <= 0.0:
		canvas_size = Vector2(720.0, 1280.0)

	var win_size: Vector2i = override_window_size
	if win_size.x <= 0 or win_size.y <= 0:
		win_size = DisplayServer.window_get_size()
	if win_size.x <= 0 or win_size.y <= 0:
		win_size = Vector2i(int(canvas_size.x), int(canvas_size.y))

	var safe: Rect2i = override_safe_area
	if safe.size.x <= 0 or safe.size.y <= 0:
		var os_name: String = OS.get_name()
		if os_name == "Android" or os_name == "iOS":
			safe = DisplayServer.get_display_safe_area()
		else:
			# On desktop platforms DisplayServer.get_display_safe_area() returns the monitor work area
			# rather than window-local insets, which creates false bottom margins on tall portrait windows.
			safe = Rect2i(Vector2i.ZERO, win_size)
	if safe.size.x <= 0 or safe.size.y <= 0:
		safe = Rect2i(Vector2i.ZERO, win_size)

	var scale_x: float = canvas_size.x / float(win_size.x)
	var scale_y: float = canvas_size.y / float(win_size.y)

	var inset_left: float = maxf(0.0, float(safe.position.x) * scale_x)
	var inset_top: float = maxf(0.0, float(safe.position.y) * scale_y)
	var inset_right: float = maxf(0.0, float(win_size.x - safe.end.x) * scale_x)
	var inset_bottom: float = maxf(0.0, float(win_size.y - safe.end.y) * scale_y)

	var m_left: int = int(round(inset_left + base_padding_horizontal))
	var m_top: int = int(round(inset_top + base_padding_vertical))
	var m_right: int = int(round(inset_right + base_padding_horizontal))
	var m_bottom: int = int(round(inset_bottom + base_padding_vertical))

	add_theme_constant_override("margin_left", m_left)
	add_theme_constant_override("margin_top", m_top)
	add_theme_constant_override("margin_right", m_right)
	add_theme_constant_override("margin_bottom", m_bottom)

	last_applied_insets = Vector4(float(m_left), float(m_top), float(m_right), float(m_bottom))
	insets_applied.emit(override_safe_area, override_window_size)
	return last_applied_insets
