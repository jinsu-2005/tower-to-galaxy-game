class_name WindStreaksVfx
extends Node3D
## Lightweight 1-draw-call MultiMeshInstance3D wind ribbons visualizing active Wind Gust direction & strength.

const STREAK_COUNT: int = 16

var _mm_inst: MultiMeshInstance3D
var _mat: StandardMaterial3D
var _positions: Array[Vector3] = []
var _speeds: Array[float] = []
var _lengths: Array[float] = []
var _anchor_y: float = 2.0
var _wind_accel_x: float = 0.0


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.86, 0.96, 1.0, 0.0)

	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(1.4, 0.032, 0.032)

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = STREAK_COUNT

	_mm_inst = MultiMeshInstance3D.new()
	_mm_inst.name = "WindStreaksMultiMesh"
	_mm_inst.multimesh = mm
	_mm_inst.material_override = _mat
	_mm_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mm_inst)

	for i: int in range(STREAK_COUNT):
		var px: float = -7.0 + float(i) * (14.0 / float(STREAK_COUNT))
		var py: float = -1.5 + float(i % 6) * 1.15
		var pz: float = -2.2 + float((i * 3) % 5) * 1.1
		_positions.append(Vector3(px, py, pz))
		_speeds.append(3.6 + float(i % 4) * 0.9)
		_lengths.append(0.75 + float(i % 3) * 0.45)

	visible = false


func set_wind_state(wind_accel_x: float, anchor_y: float) -> void:
	_wind_accel_x = wind_accel_x
	_anchor_y = anchor_y
	visible = absf(_wind_accel_x) >= 0.22


func _process(delta: float) -> void:
	if not visible or _mm_inst == null or _mm_inst.multimesh == null:
		return
	var dir: float = 1.0 if _wind_accel_x >= 0.0 else -1.0
	var strength: float = clampf(absf(_wind_accel_x) / 2.2, 0.15, 1.35)
	_mat.albedo_color = Color(0.86, 0.96, 1.0, clampf(strength * 0.48, 0.0, 0.58))

	var mm: MultiMesh = _mm_inst.multimesh
	for i: int in range(STREAK_COUNT):
		var p: Vector3 = _positions[i]
		p.x += dir * _speeds[i] * strength * delta
		if p.x > 8.0:
			p.x = -8.0
		elif p.x < -8.0:
			p.x = 8.0
		_positions[i] = p
		var world_p: Vector3 = Vector3(p.x, _anchor_y + p.y, p.z)
		var scl: Vector3 = Vector3(_lengths[i] * (0.8 + strength * 0.5), 1.0, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(scl), world_p))
