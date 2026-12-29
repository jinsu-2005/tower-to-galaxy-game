class_name SpireCamera
extends Camera3D
## Elevated Monument Valley three-quarter portrait camera with 120Hz-safe exponential damping,
## live 3D Title/Workshop orbit mode, smooth transition to gameplay, and subtle trauma impact shake.

@export var yaw_degrees: float = 34.0
@export var pitch_degrees: float = 15.0
@export var follow_distance: float = 13.8
@export var follow_speed: float = 4.6

var _target_focus: Vector3 = Vector3(0.0, 2.35, 0.0)
var _current_focus: Vector3 = Vector3(0.0, 2.35, 0.0)
var _target_distance: float = 13.8
var _current_distance: float = 13.8
var _target_yaw_deg: float = 34.0
var _current_yaw_deg: float = 34.0
var _target_pitch_deg: float = 15.0
var _current_pitch_deg: float = 15.0

var _orbit_enabled: bool = false
var _orbit_speed_deg: float = 9.0

var _trauma: float = 0.0
var _shake_time: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fov = 44.0
	_target_distance = follow_distance
	_current_distance = follow_distance
	_target_yaw_deg = yaw_degrees
	_current_yaw_deg = yaw_degrees
	_target_pitch_deg = pitch_degrees
	_current_pitch_deg = pitch_degrees
	_apply_camera_transform()


func _process(delta: float) -> void:
	var weight: float = 1.0 - exp(-follow_speed * delta)
	_current_focus = _current_focus.lerp(_target_focus, weight)
	_current_distance = lerpf(_current_distance, _target_distance, weight)
	_current_pitch_deg = lerpf(_current_pitch_deg, _target_pitch_deg, weight)

	if _orbit_enabled:
		_current_yaw_deg = wrapf(_current_yaw_deg + _orbit_speed_deg * delta, -180.0, 180.0)
		_target_yaw_deg = _current_yaw_deg
	else:
		var yaw_diff: float = wrapf(_target_yaw_deg - _current_yaw_deg, -180.0, 180.0)
		_current_yaw_deg = wrapf(_current_yaw_deg + yaw_diff * weight, -180.0, 180.0)

	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - delta * 2.6)
		_shake_time += delta * 42.0
	_apply_camera_transform()


func set_orbit_mode(
	enabled: bool,
	focus: Vector3,
	distance: float,
	orbit_speed_deg: float = 9.0,
	p_pitch_deg: float = 14.5,
	immediate: bool = false,
	start_yaw_deg: float = 34.0
) -> void:
	_orbit_enabled = enabled
	_orbit_speed_deg = orbit_speed_deg
	_target_focus = focus
	_target_distance = distance
	_target_pitch_deg = p_pitch_deg
	if immediate:
		_current_focus = focus
		_current_distance = distance
		_current_pitch_deg = p_pitch_deg
		_current_yaw_deg = wrapf(start_yaw_deg, -180.0, 180.0)
		_target_yaw_deg = _current_yaw_deg
		_trauma = 0.0
		_apply_camera_transform()
		reset_physics_interpolation()


func set_workshop_framing(focus: Vector3 = Vector3(0.0, 0.35, 0.0), distance: float = 15.2) -> void:
	# Look slightly below the decorative spire center so the tower rises cleanly into the upper half
	# of the screen above the bottom-docked Workshop swatch card.
	_orbit_enabled = true
	_orbit_speed_deg = 6.5
	_target_focus = focus
	_target_distance = distance
	_target_pitch_deg = 12.5


func transition_to_play(summit_y: float, immediate: bool = false) -> void:
	set_target_summit(summit_y, immediate)


func set_target_summit(summit_y: float, immediate: bool = false) -> void:
	_orbit_enabled = false
	_target_yaw_deg = yaw_degrees
	_target_pitch_deg = pitch_degrees
	_target_focus = Vector3(0.0, summit_y + 2.35, 0.0)
	_target_distance = follow_distance
	if immediate:
		_current_yaw_deg = yaw_degrees
		_current_pitch_deg = pitch_degrees
		_current_focus = _target_focus
		_current_distance = _target_distance
		_trauma = 0.0
		_apply_camera_transform()
		reset_physics_interpolation()


func set_showcase_framing(focus: Vector3, distance: float, p_yaw_deg: float = 36.0, p_pitch_deg: float = 14.5) -> void:
	_orbit_enabled = false
	yaw_degrees = p_yaw_deg
	pitch_degrees = p_pitch_deg
	_target_yaw_deg = p_yaw_deg
	_current_yaw_deg = p_yaw_deg
	_target_pitch_deg = p_pitch_deg
	_current_pitch_deg = p_pitch_deg
	_target_focus = focus
	_current_focus = focus
	_target_distance = distance
	_current_distance = distance
	_trauma = 0.0
	_apply_camera_transform()
	reset_physics_interpolation()


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _apply_camera_transform() -> void:
	var wide_t: float = _get_wide_aspect_factor()
	var effective_dist: float = _current_distance + lerpf(0.0, 1.85, wide_t)
	var effective_focus: Vector3 = _current_focus + Vector3(0.0, lerpf(0.0, 0.24, wide_t), 0.0)
	var yaw_rad: float = deg_to_rad(_current_yaw_deg)
	var pitch_rad: float = deg_to_rad(_current_pitch_deg)
	var horiz: float = cos(pitch_rad) * effective_dist
	var offset: Vector3 = Vector3(
		sin(yaw_rad) * horiz,
		sin(pitch_rad) * effective_dist,
		cos(yaw_rad) * horiz
	)
	var shake_mag: float = _trauma * _trauma * 0.24
	var shake_offset: Vector3 = Vector3(
		sin(_shake_time * 1.1) * shake_mag,
		cos(_shake_time * 1.7) * shake_mag * 0.7,
		0.0
	)
	var cam_pos: Vector3 = effective_focus + offset + shake_offset
	if cam_pos.is_equal_approx(effective_focus):
		return
	look_at_from_position(cam_pos, effective_focus, Vector3.UP)


func _get_wide_aspect_factor() -> float:
	var vp: Viewport = get_viewport()
	if vp == null:
		return 0.0
	var sz: Vector2 = vp.get_visible_rect().size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return 0.0
	var aspect: float = sz.x / sz.y
	return clampf((aspect - 1.15) / 0.65, 0.0, 1.0)
