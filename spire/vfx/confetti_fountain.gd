class_name ConfettiFountainVfx
extends Node3D
## Festive golden, coral, ivory & Aegean teal confetti fountain for Campaign Level Complete.
## Single GPUParticles3D draw call, vertex-color albedo ramp, zero leaks.

static var _ramp_tex: GradientTexture1D


static func _get_confetti_ramp() -> GradientTexture1D:
	if _ramp_tex != null:
		return _ramp_tex
	var grad: Gradient = Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.50, 0.75])
	grad.colors = PackedColorArray([
		Color("#F5C14E"), # Gold
		Color("#EB6350"), # Sunset Coral
		Color("#FFF4E3"), # Warm Ivory
		Color("#2CA8A4"), # Aegean Teal
	])
	_ramp_tex = GradientTexture1D.new()
	_ramp_tex.width = 64
	_ramp_tex.gradient = grad
	return _ramp_tex


func spawn_at(world_pos: Vector3, persistent_for_showcase: bool = false) -> void:
	global_position = world_pos
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.name = "VictoryConfetti"
	particles.amount = 48
	particles.lifetime = 2.8
	particles.one_shot = not persistent_for_showcase
	particles.explosiveness = 0.78 if not persistent_for_showcase else 0.15
	particles.preprocess = 0.90 if persistent_for_showcase else 0.0
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	proc.emission_ring_axis = Vector3.UP
	proc.emission_ring_radius = 1.05
	proc.emission_ring_inner_radius = 0.35
	proc.emission_ring_height = 0.15
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 46.0
	proc.gravity = Vector3(0.0, -3.2, 0.0)
	proc.initial_velocity_min = 3.2
	proc.initial_velocity_max = 6.2
	proc.damping_min = 0.35
	proc.damping_max = 0.75
	proc.angular_velocity_min = -260.0
	proc.angular_velocity_max = 260.0
	proc.angle_min = -180.0
	proc.angle_max = 180.0
	proc.scale_min = 0.85
	proc.scale_max = 1.35
	proc.color_initial_ramp = _get_confetti_ramp()
	particles.process_material = proc

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.24, 0.14)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	particles.draw_pass_1 = quad
	add_child(particles)
	particles.emitting = true

	if not persistent_for_showcase:
		var tmr: SceneTreeTimer = get_tree().create_timer(particles.lifetime + 0.5)
		tmr.timeout.connect(queue_free, CONNECT_ONE_SHOT)
