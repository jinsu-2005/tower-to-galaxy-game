class_name ChronoArcRing
extends Control
## Lightweight 0-allocation radial progress arc for active SLOW-MO (Chrono Calm) countdown.
## Draws a luminous cyan-gold sweeping countdown ring around the 88x88 Hourglass power-up circle.

var progress: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func set_progress(ratio: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	var should_vis: bool = clamped > 0.001
	if visible != should_vis:
		visible = should_vis
	if absf(progress - clamped) > 0.004 or should_vis:
		progress = clamped
		queue_redraw()


func _draw() -> void:
	if progress <= 0.001:
		return
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 4.0
	if radius <= 4.0:
		return
	# Subtle recessed dark track behind arc
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.08, 0.14, 0.28, 0.62), 6.5, true)
	# Sweeping luminous cyan countdown arc (starts at 12 o'clock)
	var start_ang: float = -PI * 0.5
	var end_ang: float = start_ang + TAU * progress
	var segs: int = maxi(8, int(round(48.0 * progress)))
	draw_arc(center, radius, start_ang, end_ang, segs, Color("#7EE8FF"), 6.5, true)
	# Glowing golden leading tip orb
	var tip: Vector2 = center + Vector2(cos(end_ang), sin(end_ang)) * radius
	draw_circle(tip, 5.0, Color("#FFE27A"))
