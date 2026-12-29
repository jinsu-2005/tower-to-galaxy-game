class_name SummitAuraVfx
extends Node3D
## Spiraling golden aura motes around the active summit during 3x Solar Resonance & 5x Solar Overdrive.
## Single GPUParticles3D draw call, cached star-spark texture, zero leaks, 120Hz-safe.

var _particles: GPUParticles3D
var _proc: ParticleProcessMaterial
var _mat: StandardMaterial3D
var _active_level: int = 0


func _ready() -> void:
	_particles = GPUParticles3D.new()
	_particles.name = "SummitAuraParticles"
	_particles.amount = 26
	_particles.lifetime = 1.85
	_particles.emitting = false
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_proc = ParticleProcessMaterial.new()
	_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	_proc.emission_ring_axis = Vector3.UP
	_proc.emission_ring_radius = 1.48
	_proc.emission_ring_inner_radius = 1.18
	_proc.emission_ring_height = 0.25
	_proc.direction = Vector3(0.0, 1.0, 0.0)
	_proc.spread = 16.0
	_proc.gravity = Vector3(0.0, 0.55, 0.0)
	_proc.initial_velocity_min = 0.55
	_proc.initial_velocity_max = 1.15
	_proc.orbit_velocity_min = 0.35
	_proc.orbit_velocity_max = 0.55
	_proc.scale_min = 0.65
	_proc.scale_max = 1.25
	_proc.color = Color("#FFE27A")
	_particles.process_material = _proc

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.24, 0.24)
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.albedo_texture = ImpactBurstVfx.get_star_spark_tex()
	_mat.albedo_color = Color(1.0, 0.89, 0.48, 0.90)
	quad.material = _mat
	_particles.draw_pass_1 = quad
	add_child(_particles)


func set_aura_state(level: int, summit_pos: Vector3) -> void:
	if _particles == null:
		return
	global_position = summit_pos + Vector3(0.0, -0.35, 0.0)
	if level == _active_level:
		return
	_active_level = level
	if level <= 0:
		_particles.emitting = false
		return
	if level >= 2:
		# 5x Solar Overdrive: brighter, faster spiraling gold-ivory motes!
		_proc.initial_velocity_min = 0.85
		_proc.initial_velocity_max = 1.65
		_proc.orbit_velocity_min = 0.55
		_proc.orbit_velocity_max = 0.85
		_proc.scale_min = 0.85
		_proc.scale_max = 1.48
		_mat.albedo_color = Color(1.0, 0.95, 0.66, 0.98)
	else:
		# 3x Solar Resonance: warm golden spiral!
		_proc.initial_velocity_min = 0.55
		_proc.initial_velocity_max = 1.15
		_proc.orbit_velocity_min = 0.35
		_proc.orbit_velocity_max = 0.55
		_proc.scale_min = 0.65
		_proc.scale_max = 1.22
		_mat.albedo_color = Color(1.0, 0.88, 0.46, 0.86)
	_particles.emitting = true


func reset_aura() -> void:
	_active_level = 0
	if _particles != null:
		_particles.emitting = false
