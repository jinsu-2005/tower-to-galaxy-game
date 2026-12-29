class_name BestLineVfx
extends Node3D
## Translucent 3D Personal Best altitude ring + floating "★ BEST — FLOOR XX" ribbon.
## Flashes bright gold and fades out gracefully once the player stacks past their record height.

var target_floor: int = 0
var passed: bool = false

var _ring_mesh: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _label: Label3D
var _pulse_time: float = 0.0
var _flash_tween: Tween


func _ready() -> void:
	visible = false
	_build_visuals()


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_time += delta
	if _ring_mesh != null:
		_ring_mesh.rotation.y += delta * 0.45
		if not passed and _ring_mat != null:
			var p: float = 0.5 + 0.5 * sin(_pulse_time * 3.2)
			_ring_mat.albedo_color.a = lerpf(0.36, 0.62, p)


func configure_best_floor(best_floor_num: int, center_xz: Vector2 = Vector2.ZERO) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	target_floor = maxi(0, best_floor_num)
	passed = false
	if target_floor <= 0:
		visible = false
		return
	var target_y: float = float(target_floor) * TowerBlock.BLOCK_HEIGHT + 0.04
	position = Vector3(center_xz.x, target_y, center_xz.y)
	reset_physics_interpolation()
	if _ring_mesh != null:
		_ring_mesh.scale = Vector3.ONE
	if _ring_mat != null:
		_ring_mat.albedo_color = Color(1.0, 0.88, 0.42, 0.48)
	if _label != null:
		_label.text = "★ BEST — FLOOR %02d" % target_floor
		_label.modulate = Color(1.0, 0.92, 0.55, 0.95)
		_label.outline_modulate = Color(0.06, 0.08, 0.20, 0.94)
	visible = true


func hide_line() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	target_floor = 0
	passed = false
	visible = false


func trigger_passed(reduced_motion: bool = false) -> void:
	if passed or not visible:
		return
	passed = true
	if _label != null:
		_label.text = "★ NEW RECORD!"
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.set_parallel(true)
	if _ring_mesh != null and not reduced_motion:
		_flash_tween.tween_property(_ring_mesh, "scale", Vector3(1.55, 1.0, 1.55), 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _ring_mat != null:
		_ring_mat.albedo_color = Color(1.0, 0.96, 0.72, 0.95)
		_flash_tween.tween_property(_ring_mat, "albedo_color:a", 0.0, 0.78).set_delay(0.18)
	if _label != null:
		_flash_tween.tween_property(_label, "modulate:a", 0.0, 0.78).set_delay(0.32)
		_flash_tween.tween_property(_label, "outline_modulate:a", 0.0, 0.78).set_delay(0.32)
	_flash_tween.chain().tween_callback(func() -> void: visible = false)


func _build_visuals() -> void:
	_ring_mesh = MeshInstance3D.new()
	_ring_mesh.name = "BestFloorRing"
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.98
	torus.outer_radius = 2.08
	torus.rings = 36
	torus.ring_segments = 8
	_ring_mesh.mesh = torus
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_mat.albedo_color = Color(1.0, 0.88, 0.42, 0.48)
	_ring_mesh.material_override = _ring_mat
	add_child(_ring_mesh)

	_label = Label3D.new()
	_label.name = "BestFloorLabel"
	_label.text = "★ BEST — FLOOR 01"
	_label.font_size = 42
	_label.outline_size = 10
	_label.pixel_size = 0.0076
	_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_label.position = Vector3(0.0, 0.36, 2.08)
	_label.modulate = Color(1.0, 0.92, 0.55, 0.95)
	_label.outline_modulate = Color(0.06, 0.08, 0.20, 0.94)
	add_child(_label)
