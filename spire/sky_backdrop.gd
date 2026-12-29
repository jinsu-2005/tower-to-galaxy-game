class_name SkyBackdrop
extends Node3D
## Strictly concentric, non-overlapping parallax backdrop for Solaris Spire (Phase 8.5).
##   - Inner Clear Sanctuary:   r < 12.0m (strictly empty around the spire)
##   - Mid-Ring Rock Islets:    12 sky_pillar.glb instances at r = 15.5..21.5m (>= 28 deg angular sep)
##                              Title/Workshop top terraces strictly capped <= -0.35m below Sun Shard & logo!
##   - Outer Stylized Clouds:   22 clouds at r = 28.0..42.0m (radial clearance >= 6.5m outside rocks!)
##                              Soft wrap-lit solaris_cloud.gdshader (peach/gold tops, lavender-rose bellies).
## Both SkyPillars and StylizedClouds draw in strictly 1 MultiMeshInstance3D draw call each with zero
## per-frame array/Transform allocations and stateless altitude wrapping (zero drift creep!).

const SKY_PILLAR_SCENE: PackedScene = preload("res://assets/models/sky_pillar.glb")
const CLOUD_SHADER: Shader = preload("res://assets/shaders/solaris_cloud.gdshader")

const INNER_SANCTUARY_CLEAR_R: float = 12.0
const PILLAR_COUNT: int = 12
const CLOUD_COUNT: int = 22
const PILLAR_WRAP_BAND: float = 42.0
const CLOUD_WRAP_BAND: float = 44.0

var _pillars_mm: MultiMeshInstance3D
var _clouds_mm: MultiMeshInstance3D
var _cloud_mat: ShaderMaterial
var _motes: GPUParticles3D

var _pillar_angle: PackedFloat32Array = PackedFloat32Array()
var _pillar_radius: PackedFloat32Array = PackedFloat32Array()
var _pillar_title_y: PackedFloat32Array = PackedFloat32Array()
var _pillar_climb_y: PackedFloat32Array = PackedFloat32Array()
var _pillar_rot_y: PackedFloat32Array = PackedFloat32Array()
var _pillar_scale: Array[Vector3] = []
var _pillar_phase: PackedFloat32Array = PackedFloat32Array()

var _cloud_angle: PackedFloat32Array = PackedFloat32Array()
var _cloud_radius: PackedFloat32Array = PackedFloat32Array()
var _cloud_title_y: PackedFloat32Array = PackedFloat32Array()
var _cloud_climb_y: PackedFloat32Array = PackedFloat32Array()
var _cloud_ang_speed: PackedFloat32Array = PackedFloat32Array()
var _cloud_scale: Array[Vector3] = []
var _cloud_phase: PackedFloat32Array = PackedFloat32Array()

var _anchor_y: float = 1.8
var _title_mode: bool = true
var _title_blend: float = 1.0
var _time: float = 0.0
var _work_xf: Transform3D = Transform3D.IDENTITY


func _ready() -> void:
	_build_sky_pillars()
	_build_low_poly_clouds()
	_build_golden_motes()
	if Events != null:
		Events.palette_changed.connect(_on_palette_changed)


func _process(delta: float) -> void:
	_time += delta
	var target_blend: float = 1.0 if _title_mode else 0.0
	if absf(_title_blend - target_blend) > 0.001:
		var w: float = 1.0 - exp(-4.2 * delta)
		_title_blend = lerpf(_title_blend, target_blend, w)
		if absf(_title_blend - target_blend) <= 0.002:
			_title_blend = target_blend
	_update_pillars()
	_update_clouds(delta)
	if _motes != null:
		var weight: float = 1.0 - exp(-3.5 * delta)
		_motes.position.y = lerpf(_motes.position.y, _anchor_y + 2.6, weight)


func set_anchor_height(height_y: float) -> void:
	_anchor_y = height_y


func set_title_framing(active: bool, immediate: bool = false) -> void:
	_title_mode = active
	if immediate:
		_title_blend = 1.0 if active else 0.0
		_update_pillars()
		_update_clouds(0.0)


func apply_cloud_mood(
	lit: Color,
	shadow: Color,
	rim: Color,
	fog: Color,
	sun_dir: Vector3
) -> void:
	if _cloud_mat == null:
		return
	_cloud_mat.set_shader_parameter("lit_color", lit)
	_cloud_mat.set_shader_parameter("shadow_color", shadow)
	_cloud_mat.set_shader_parameter("rim_color", rim)
	_cloud_mat.set_shader_parameter("fog_color", fog)
	_cloud_mat.set_shader_parameter("sun_dir", sun_dir.normalized())


func get_ring_audit() -> Dictionary:
	var p_min_r: float = 999.0
	var p_max_r: float = 0.0
	var p_max_title_top: float = -999.0
	var sorted_angles: Array[float] = []
	for i: int in range(PILLAR_COUNT):
		var r: float = _pillar_radius[i]
		p_min_r = minf(p_min_r, r)
		p_max_r = maxf(p_max_r, r)
		p_max_title_top = maxf(p_max_title_top, _pillar_title_y[i] + 0.13)
		sorted_angles.append(fposmod(_pillar_angle[i], TAU))
	sorted_angles.sort()
	var min_ang_rad: float = TAU
	for i: int in range(sorted_angles.size()):
		var next_a: float = sorted_angles[(i + 1) % sorted_angles.size()]
		var gap: float = next_a - sorted_angles[i]
		if i == sorted_angles.size() - 1:
			gap += TAU
		min_ang_rad = minf(min_ang_rad, gap)

	var c_min_r: float = 999.0
	var c_max_r: float = 0.0
	var c_max_title_y: float = -999.0
	for i: int in range(CLOUD_COUNT):
		var r: float = _cloud_radius[i]
		c_min_r = minf(c_min_r, r)
		c_max_r = maxf(c_max_r, r)
		c_max_title_y = maxf(c_max_title_y, _cloud_title_y[i] + 0.18)

	return {
		"min_clear_r": INNER_SANCTUARY_CLEAR_R,
		"pillar_count": PILLAR_COUNT,
		"pillar_min_r": p_min_r,
		"pillar_max_r": p_max_r,
		"pillar_min_angle_deg": rad_to_deg(min_ang_rad),
		"pillar_max_title_top_y": p_max_title_top,
		"cloud_count": CLOUD_COUNT,
		"cloud_min_r": c_min_r,
		"cloud_max_r": c_max_r,
		"cloud_max_title_y": c_max_title_y,
		"radial_gap": c_min_r - p_max_r,
		"pillar_draw_calls": 1 if _pillars_mm != null else 0,
		"cloud_draw_calls": 1 if _clouds_mm != null else 0,
		"pillars_shadow_off": _pillars_mm != null and _pillars_mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"clouds_shadow_off": _clouds_mm != null and _clouds_mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"pillars_gi_disabled": _pillars_mm != null and _pillars_mm.gi_mode == GeometryInstance3D.GI_MODE_DISABLED,
		"clouds_gi_disabled": _clouds_mm != null and _clouds_mm.gi_mode == GeometryInstance3D.GI_MODE_DISABLED,
	}


func _on_palette_changed(_palette_id: StringName) -> void:
	if _pillars_mm != null and PaletteCatalog != null:
		_pillars_mm.material_override = PaletteCatalog.get_material_for_slot("stone_shadow")


func _build_sky_pillars() -> void:
	var pillar_mesh: Mesh = _extract_single_mesh(SKY_PILLAR_SCENE)
	if pillar_mesh == null:
		push_warning("SkyBackdrop: Could not extract mesh from sky_pillar.glb")
		return

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pillar_mesh
	mm.instance_count = PILLAR_COUNT

	_pillars_mm = MultiMeshInstance3D.new()
	_pillars_mm.name = "SkyPillarsMultiMesh"
	_pillars_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pillars_mm.multimesh = mm
	_pillars_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pillars_mm.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if PaletteCatalog != null:
		_pillars_mm.material_override = PaletteCatalog.get_material_for_slot("stone_shadow")
	add_child(_pillars_mm)

	# 12 strictly separated islets around 360 deg (minimum gap = 29 deg >= 28 deg!)
	# Radius strictly inside [15.5m, 21.5m]; Title Y-tops capped <= -0.57m (sky_pillar top is local Y=0).
	var angle_degs: Array[float] = [8.0, 38.0, 68.0, 99.0, 128.0, 159.0, 189.0, 218.0, 249.0, 279.0, 309.0, 338.0]
	var radii: Array[float] = [16.2, 19.8, 17.0, 21.2, 15.8, 18.6, 20.8, 16.5, 19.2, 15.6, 21.4, 17.8]
	var title_ys: Array[float] = [-1.4, -2.9, -0.75, -3.7, -2.1, -0.95, -4.2, -1.6, -2.6, -0.82, -3.3, -1.9]
	var climb_ys: Array[float] = [-4.0, -0.5, 3.2, 7.0, 11.2, 15.0, 19.0, 23.0, 26.8, 30.6, 34.2, 37.8]
	var scales: Array[float] = [0.68, 0.84, 0.64, 0.90, 0.62, 0.78, 0.88, 0.66, 0.80, 0.60, 0.92, 0.74]

	_pillar_angle.resize(PILLAR_COUNT)
	_pillar_radius.resize(PILLAR_COUNT)
	_pillar_title_y.resize(PILLAR_COUNT)
	_pillar_climb_y.resize(PILLAR_COUNT)
	_pillar_rot_y.resize(PILLAR_COUNT)
	_pillar_phase.resize(PILLAR_COUNT)
	_pillar_scale.clear()

	for i: int in range(PILLAR_COUNT):
		var a_rad: float = deg_to_rad(angle_degs[i])
		_pillar_angle[i] = a_rad
		_pillar_radius[i] = radii[i]
		_pillar_title_y[i] = title_ys[i]
		_pillar_climb_y[i] = climb_ys[i]
		_pillar_rot_y[i] = float(i) * 0.87 + 0.35
		_pillar_phase[i] = float(i) * 1.18
		var s: float = scales[i]
		_pillar_scale.append(Vector3(s, s * (0.94 + 0.14 * float(i % 3)), s))
	_update_pillars()


func _update_pillars() -> void:
	if _pillars_mm == null or _pillars_mm.multimesh == null:
		return
	var mm: MultiMesh = _pillars_mm.multimesh
	var half_band: float = PILLAR_WRAP_BAND * 0.5
	var center_y: float = _anchor_y + 4.0
	for i: int in range(PILLAR_COUNT):
		var base_c: float = _pillar_climb_y[i]
		var wrapped_c: float = center_y + fposmod(base_c - center_y + half_band, PILLAR_WRAP_BAND) - half_band
		var y_now: float = lerpf(wrapped_c, _pillar_title_y[i], _title_blend)
		var bob: float = sin(_time * 0.42 + _pillar_phase[i]) * 0.13
		var ang: float = _pillar_angle[i]
		var r: float = _pillar_radius[i]
		_work_xf.origin = Vector3(cos(ang) * r, y_now + bob, sin(ang) * r)
		_work_xf.basis = Basis.from_euler(Vector3(0.0, _pillar_rot_y[i], 0.0)).scaled(_pillar_scale[i])
		mm.set_instance_transform(i, _work_xf)


func _build_low_poly_clouds() -> void:
	var cloud_mesh: ArrayMesh = _create_low_poly_cloud_mesh()
	_cloud_mat = ShaderMaterial.new()
	_cloud_mat.shader = CLOUD_SHADER

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cloud_mesh
	mm.instance_count = CLOUD_COUNT

	_clouds_mm = MultiMeshInstance3D.new()
	_clouds_mm.name = "CloudsMultiMesh"
	_clouds_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_clouds_mm.multimesh = mm
	_clouds_mm.material_override = _cloud_mat
	_clouds_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clouds_mm.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_clouds_mm)

	_cloud_angle.resize(CLOUD_COUNT)
	_cloud_radius.resize(CLOUD_COUNT)
	_cloud_title_y.resize(CLOUD_COUNT)
	_cloud_climb_y.resize(CLOUD_COUNT)
	_cloud_ang_speed.resize(CLOUD_COUNT)
	_cloud_phase.resize(CLOUD_COUNT)
	_cloud_scale.clear()

	# 22 stylized clouds orbiting strictly outside r = [28.0m, 42.0m] (>= 6.5m radial gap past rocks!)
	for i: int in range(CLOUD_COUNT):
		var frac: float = float(i) / float(CLOUD_COUNT)
		_cloud_angle[i] = frac * TAU + float(i % 3) * 0.09
		_cloud_radius[i] = lerpf(28.5, 41.5, fmod(float(i) * 0.37, 1.0))
		# Sea of low sunlit clouds below the Title crest & Sun Shard!
		_cloud_title_y[i] = lerpf(-4.0, 0.05, fmod(float(i) * 0.53 + 0.12, 1.0))
		# Broad vertical cloud strata wrapped statelessly during tall gameplay climbs
		_cloud_climb_y[i] = -8.0 + float(i) * (CLOUD_WRAP_BAND / float(CLOUD_COUNT))
		_cloud_ang_speed[i] = (0.011 + 0.004 * float(i % 4)) * (1.0 if i % 2 == 0 else 0.72)
		_cloud_phase[i] = float(i) * 0.91
		var w_scl: float = lerpf(1.45, 2.35, fmod(float(i) * 0.41, 1.0))
		_cloud_scale.append(Vector3(w_scl * 1.24, w_scl * 0.62, w_scl * 0.94))
	_update_clouds(0.0)


func _update_clouds(delta: float) -> void:
	if _clouds_mm == null or _clouds_mm.multimesh == null:
		return
	var mm: MultiMesh = _clouds_mm.multimesh
	var half_band: float = CLOUD_WRAP_BAND * 0.5
	var center_y: float = _anchor_y + 4.5
	for i: int in range(CLOUD_COUNT):
		var ang: float = _cloud_angle[i] + _cloud_ang_speed[i] * delta
		if ang >= TAU:
			ang -= TAU
		_cloud_angle[i] = ang
		var r: float = _cloud_radius[i]
		var base_c: float = _cloud_climb_y[i]
		var wrapped_c: float = center_y + fposmod(base_c - center_y + half_band, CLOUD_WRAP_BAND) - half_band
		var y_now: float = lerpf(wrapped_c, _cloud_title_y[i], _title_blend)
		var bob: float = sin(_time * 0.34 + _cloud_phase[i]) * 0.18
		_work_xf.origin = Vector3(cos(ang) * r, y_now + bob, sin(ang) * r)
		# Face tangent gently along the outer ring so cloud silhouettes read wide and sculpted from every orbit angle
		_work_xf.basis = Basis.from_euler(Vector3(0.0, -ang + PI * 0.5, 0.0)).scaled(_cloud_scale[i])
		mm.set_instance_transform(i, _work_xf)


func _create_low_poly_cloud_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var puffs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.16, 0.0), "r": 0.96, "scale": Vector3(1.30, 0.78, 0.92)},
		{"pos": Vector3(-1.02, -0.05, 0.10), "r": 0.74, "scale": Vector3(1.22, 0.66, 0.86)},
		{"pos": Vector3(1.04, -0.03, -0.08), "r": 0.80, "scale": Vector3(1.25, 0.70, 0.88)},
		{"pos": Vector3(-0.38, 0.36, -0.14), "r": 0.64, "scale": Vector3(1.10, 0.78, 0.86)},
		{"pos": Vector3(0.42, 0.30, 0.18), "r": 0.60, "scale": Vector3(1.10, 0.75, 0.84)},
	]
	for puff: Dictionary in puffs:
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radial_segments = 10
		sphere.rings = 6
		sphere.radius = float(puff["r"])
		sphere.height = float(puff["r"]) * 2.0
		var arrays: Array = sphere.get_mesh_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		var p_off: Vector3 = puff["pos"] as Vector3
		var p_scl: Vector3 = puff["scale"] as Vector3
		for idx: int in range(0, indices.size(), 3):
			var v0: Vector3 = verts[indices[idx]] * p_scl + p_off
			var v1: Vector3 = verts[indices[idx + 1]] * p_scl + p_off
			var v2: Vector3 = verts[indices[idx + 2]] * p_scl + p_off
			v0.y = maxf(v0.y, -0.40)
			v1.y = maxf(v1.y, -0.40)
			v2.y = maxf(v2.y, -0.40)
			# Smooth puff-centric normals for dreamy soft wrap-lighting (no harsh dark polygon creases!)
			var n0: Vector3 = (v0 - p_off).normalized()
			var n1: Vector3 = (v1 - p_off).normalized()
			var n2: Vector3 = (v2 - p_off).normalized()
			if v0.y <= -0.399:
				n0 = n0.lerp(Vector3.DOWN, 0.45).normalized()
			if v1.y <= -0.399:
				n1 = n1.lerp(Vector3.DOWN, 0.45).normalized()
			if v2.y <= -0.399:
				n2 = n2.lerp(Vector3.DOWN, 0.45).normalized()
			st.set_normal(n0)
			st.add_vertex(v0)
			st.set_normal(n1)
			st.add_vertex(v1)
			st.set_normal(n2)
			st.add_vertex(v2)
	return st.commit()


func _build_golden_motes() -> void:
	_motes = GPUParticles3D.new()
	_motes.name = "GoldenDustMotes"
	_motes.amount = 28
	_motes.lifetime = 5.5
	_motes.preprocess = 3.0
	_motes.position = Vector3(0.0, 4.2, 0.0)
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(4.8, 4.8, 3.8)
	proc.direction = Vector3(0.12, 1.0, 0.0)
	proc.spread = 26.0
	proc.gravity = Vector3(0.0, 0.05, 0.0)
	proc.initial_velocity_min = 0.12
	proc.initial_velocity_max = 0.28
	proc.scale_min = 0.55
	proc.scale_max = 1.25
	proc.color = Color("#FFE28A")
	_motes.process_material = proc

	var glow_tex: ImageTexture = ImpactBurstVfx.get_soft_disc_tex()
	var draw_mesh: QuadMesh = QuadMesh.new()
	draw_mesh.size = Vector2(0.16, 0.16)
	var mote_mat: StandardMaterial3D = StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mat.albedo_texture = glow_tex
	mote_mat.albedo_color = Color(1.0, 0.86, 0.48, 0.85)
	draw_mesh.material = mote_mat
	_motes.draw_pass_1 = draw_mesh
	add_child(_motes)


func _extract_single_mesh(scene: PackedScene) -> Mesh:
	if scene == null:
		return null
	var inst: Node = scene.instantiate()
	var found: Mesh = _find_first_mesh(inst)
	inst.free()
	return found


func _find_first_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D:
		return (node as MeshInstance3D).mesh
	for child: Node in node.get_children():
		var m: Mesh = _find_first_mesh(child)
		if m != null:
			return m
	return null
