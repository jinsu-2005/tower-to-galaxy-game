class_name OverdriveGuideVfx
extends Node3D
## Wind-compensated 3D landing alignment guide beam active during 5x+ Solar Overdrive.
## Projects a soft luminous beam from the suspended payload bottom down to the summit plane,
## shifting its landing reticle accurately by the predicted mid-air Wind Gust drift so it
## never misleads the player during active Wind Gusts.

var _beam_mesh: MeshInstance3D
var _reticle_mesh: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _reticle_mat: StandardMaterial3D
var _pulse: float = 0.0


func _ready() -> void:
	visible = false

	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.albedo_color = Color(1.0, 0.85, 0.36, 0.36)

	_beam_mesh = MeshInstance3D.new()
	_beam_mesh.name = "GuideBeam"
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.045
	cyl.bottom_radius = 0.095
	cyl.height = 1.0
	cyl.radial_segments = 12
	_beam_mesh.mesh = cyl
	_beam_mesh.material_override = _beam_mat
	_beam_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam_mesh)

	_reticle_mat = StandardMaterial3D.new()
	_reticle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_reticle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_reticle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_reticle_mat.albedo_color = Color(1.0, 0.90, 0.45, 0.72)

	_reticle_mesh = MeshInstance3D.new()
	_reticle_mesh.name = "LandingReticle"
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.24
	ring.outer_radius = 0.34
	ring.rings = 18
	ring.ring_segments = 8
	_reticle_mesh.mesh = ring
	_reticle_mesh.material_override = _reticle_mat
	_reticle_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_reticle_mesh)


func update_guide(
	active: bool,
	payload_center: Vector3,
	summit_y: float,
	wind_accel_x: float,
	release_vel_x: float,
	delta: float
) -> void:
	visible = active
	if not active:
		return
	_pulse += delta * 5.2

	var top_pt: Vector3 = Vector3(payload_center.x, payload_center.y - TowerBlock.HALF_HEIGHT, payload_center.z)
	var fall_dist: float = maxf(0.15, top_pt.y - summit_y)
	var fall_time: float = sqrt(2.0 * fall_dist / 9.8)
	var drift_x: float = release_vel_x * fall_time + 0.5 * wind_accel_x * fall_time * fall_time
	var land_pt: Vector3 = Vector3(top_pt.x + drift_x, summit_y + 0.035, top_pt.z)

	# Position and orient beam cleanly from top_pt to land_pt (slants naturally with wind drift!)
	var diff: Vector3 = land_pt - top_pt
	var beam_len: float = maxf(0.10, diff.length())
	var mid_pt: Vector3 = (top_pt + land_pt) * 0.5
	var up_dir: Vector3 = (-diff).normalized()
	var basis_x: Vector3 = Vector3.FORWARD.cross(up_dir)
	if basis_x.length_squared() < 0.0001:
		basis_x = Vector3.RIGHT
	basis_x = basis_x.normalized()
	var basis_z: Vector3 = basis_x.cross(up_dir).normalized()
	var beam_basis: Basis = Basis(basis_x, up_dir, basis_z).scaled(Vector3(1.0, beam_len, 1.0))
	_beam_mesh.global_transform = Transform3D(beam_basis, mid_pt)
	_beam_mesh.reset_physics_interpolation()

	var scl: float = 1.0 + 0.08 * sin(_pulse)
	_reticle_mesh.global_position = land_pt
	_reticle_mesh.scale = Vector3(scl, 1.0, scl)
	_reticle_mesh.reset_physics_interpolation()

	# Shift tint smoothly toward cyan-gold during significant Wind Gusts to signal active wind drift!
	var wind_t: float = clampf(absf(wind_accel_x) / 1.8, 0.0, 1.0)
	var base_gold: Color = Color(1.0, 0.86, 0.36)
	var wind_cyan: Color = Color(0.46, 0.90, 1.0)
	var tint: Color = base_gold.lerp(wind_cyan, wind_t * 0.65)
	_beam_mat.albedo_color = Color(tint.r, tint.g, tint.b, lerpf(0.28, 0.42, 0.5 + 0.5 * sin(_pulse)))
	_reticle_mat.albedo_color = Color(tint.r, tint.g, tint.b, lerpf(0.58, 0.86, 0.5 + 0.5 * sin(_pulse)))
