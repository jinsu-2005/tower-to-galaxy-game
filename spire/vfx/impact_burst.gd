class_name ImpactBurstVfx
extends GPUParticles3D
## Lightweight one-shot 3D particle bursts for landing dust puffs, Perfect / Crown star-sparks,
## Anchor radial slam shockwaves, and Solar Prism crystal bursts.
## 100% gl_compatibility safe using cached procedural ImageTextures (zero external files, zero leaks).

static var _soft_disc_tex: ImageTexture
static var _star_spark_tex: ImageTexture


static func get_soft_disc_tex() -> ImageTexture:
	if _soft_disc_tex != null:
		return _soft_disc_tex
	var sz: int = 32
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz - 1) * 0.5
	for y: int in range(sz):
		for x: int in range(sz):
			var dx: float = (float(x) - half) / half
			var dy: float = (float(y) - half) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var alpha: float = pow(clampf(1.0 - r, 0.0, 1.0), 1.9)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_soft_disc_tex = ImageTexture.create_from_image(img)
	return _soft_disc_tex


static func get_star_spark_tex() -> ImageTexture:
	if _star_spark_tex != null:
		return _star_spark_tex
	var sz: int = 48
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz - 1) * 0.5
	for y: int in range(sz):
		for x: int in range(sz):
			var dx: float = absf((float(x) - half) / half)
			var dy: float = absf((float(y) - half) / half)
			var r: float = sqrt(dx * dx + dy * dy)
			var core: float = pow(clampf(1.0 - r * 1.45, 0.0, 1.0), 2.2)
			var ray_h: float = pow(clampf(1.0 - dy * 5.2, 0.0, 1.0), 2.4) * pow(clampf(1.0 - dx * 1.05, 0.0, 1.0), 1.6)
			var ray_v: float = pow(clampf(1.0 - dx * 5.2, 0.0, 1.0), 2.4) * pow(clampf(1.0 - dy * 1.05, 0.0, 1.0), 1.6)
			var alpha: float = clampf(core + maxf(ray_h, ray_v) * 0.92, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_star_spark_tex = ImageTexture.create_from_image(img)
	return _star_spark_tex


static func _make_soft_disc_tex() -> ImageTexture:
	return get_soft_disc_tex()


func spawn_perfect_sparks(world_pos: Vector3, is_crown: bool = false) -> void:
	global_position = world_pos
	one_shot = true
	explosiveness = 0.94
	amount = 38 if is_crown else 28
	lifetime = 0.78 if is_crown else 0.62
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	proc.emission_ring_axis = Vector3.UP
	proc.emission_ring_radius = 1.18 if is_crown else 1.05
	proc.emission_ring_inner_radius = 0.78
	proc.emission_ring_height = 0.10
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 56.0
	proc.gravity = Vector3(0.0, -2.8, 0.0)
	proc.initial_velocity_min = 1.9
	proc.initial_velocity_max = 4.1 if is_crown else 3.3
	proc.scale_min = 0.75
	proc.scale_max = 1.6
	proc.color = Color("#FFE88A")
	process_material = proc

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.28, 0.28)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = get_star_spark_tex()
	mat.albedo_color = Color(1.0, 0.90, 0.50, 0.96)
	quad.material = mat
	draw_pass_1 = quad

	emitting = true
	var timer: SceneTreeTimer = get_tree().create_timer(lifetime + 0.3)
	timer.timeout.connect(queue_free, CONNECT_ONE_SHOT)


func spawn_anchor_shockwave(world_pos: Vector3) -> void:
	## Heavy radial sandstone dust wave for block_anchor slam landings.
	global_position = world_pos
	one_shot = true
	explosiveness = 0.96
	amount = 24
	lifetime = 0.65
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	proc.emission_ring_axis = Vector3.UP
	proc.emission_ring_radius = 1.15
	proc.emission_ring_inner_radius = 0.98
	proc.emission_ring_height = 0.04
	proc.direction = Vector3(0.0, 0.18, 0.0)
	proc.spread = 88.0
	proc.radial_velocity_min = 2.4
	proc.radial_velocity_max = 3.8
	proc.gravity = Vector3(0.0, 0.45, 0.0)
	proc.damping_min = 2.2
	proc.damping_max = 3.2
	proc.scale_min = 0.95
	proc.scale_max = 1.65
	proc.color = Color(0.96, 0.86, 0.72, 0.78)
	process_material = proc

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.46, 0.46)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = get_soft_disc_tex()
	mat.albedo_color = Color(0.96, 0.86, 0.70, 0.70)
	quad.material = mat
	draw_pass_1 = quad

	emitting = true
	var timer: SceneTreeTimer = get_tree().create_timer(lifetime + 0.3)
	timer.timeout.connect(queue_free, CONNECT_ONE_SHOT)


func spawn_prism_burst(world_pos: Vector3) -> void:
	## Radiant amber-gold crystal sparkle burst for Solar Prism (+5✦) landings.
	global_position = world_pos
	one_shot = true
	explosiveness = 0.92
	amount = 32
	lifetime = 0.85
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.emission_sphere_radius = 0.85
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 82.0
	proc.gravity = Vector3(0.0, -1.2, 0.0)
	proc.initial_velocity_min = 1.6
	proc.initial_velocity_max = 4.2
	proc.scale_min = 0.85
	proc.scale_max = 1.85
	proc.color = Color("#FFF0A0")
	process_material = proc

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.32, 0.32)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = get_star_spark_tex()
	mat.albedo_color = Color(1.0, 0.89, 0.44, 0.98)
	quad.material = mat
	draw_pass_1 = quad

	emitting = true
	var timer: SceneTreeTimer = get_tree().create_timer(lifetime + 0.3)
	timer.timeout.connect(queue_free, CONNECT_ONE_SHOT)


func spawn_dust_puff(world_pos: Vector3) -> void:
	global_position = world_pos
	one_shot = true
	explosiveness = 0.90
	amount = 14
	lifetime = 0.48
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	proc.emission_ring_axis = Vector3.UP
	proc.emission_ring_radius = 1.02
	proc.emission_ring_inner_radius = 0.75
	proc.emission_ring_height = 0.05
	proc.direction = Vector3(0.0, 0.55, 0.0)
	proc.spread = 80.0
	proc.gravity = Vector3(0.0, 0.35, 0.0)
	proc.initial_velocity_min = 0.65
	proc.initial_velocity_max = 1.35
	proc.scale_min = 0.85
	proc.scale_max = 1.45
	proc.color = Color(1.0, 0.95, 0.88, 0.62)
	process_material = proc

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.32, 0.32)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = get_soft_disc_tex()
	mat.albedo_color = Color(1.0, 0.94, 0.86, 0.52)
	quad.material = mat
	draw_pass_1 = quad

	emitting = true
	var timer: SceneTreeTimer = get_tree().create_timer(lifetime + 0.3)
	timer.timeout.connect(queue_free, CONNECT_ONE_SHOT)
