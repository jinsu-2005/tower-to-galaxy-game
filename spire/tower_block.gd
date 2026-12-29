class_name TowerBlock
extends RigidBody3D
## Jolt RigidBody3D architectural story block (Phase 7: 7 tiers including ANCHOR, PRISM, OBELISK).
## Exact alignment: all story .glb models are centered Y = -0.475..+0.475 (zero VisualRoot offset),
## matching centered BoxShape3D(width, 0.95, width) with strict 1:1:1 uniform collider scale.

enum BlockTier {
	TERRACOTTA,
	ARCHWAY,
	LANTERN,
	CROWN,
	ANCHOR,
	PRISM,
	OBELISK,
}

const BLOCK_HEIGHT: float = 0.95
const HALF_HEIGHT: float = 0.475
const OBELISK_WIDTH: float = 1.85
const STANDARD_WIDTH: float = 2.20
const CROWN_WIDTH: float = 2.45

const MODEL_SCENES: Dictionary[int, PackedScene] = {
	BlockTier.TERRACOTTA: preload("res://assets/models/block_terracotta.glb"),
	BlockTier.ARCHWAY: preload("res://assets/models/block_archway.glb"),
	BlockTier.LANTERN: preload("res://assets/models/block_lantern.glb"),
	BlockTier.CROWN: preload("res://assets/models/block_crown.glb"),
	BlockTier.ANCHOR: preload("res://assets/models/block_anchor.glb"),
	BlockTier.PRISM: preload("res://assets/models/block_prism.glb"),
	BlockTier.OBELISK: preload("res://assets/models/block_obelisk.glb"),
}

signal first_contact(block: TowerBlock, collider: Node)

var tier: BlockTier = BlockTier.TERRACOTTA
var floor_index: int = 1
var accent_index: int = 0
var resonance_active: bool = false
var block_width: float = STANDARD_WIDTH
var has_contacted: bool = false
var is_settled_frozen: bool = false
var is_failed: bool = false
var expected_settled_y: float = 0.0
var wind_was_cutoff: bool = false

var _visual_root: Node3D
var _collision_shape: CollisionShape3D
var _snap_mode: int = 0 # 0 = none, 1 = perfect center snap, 2 = resonance micro-assist, 3 = anchor wobble dampen
var _snap_target: Vector3 = Vector3.ZERO
var _assist_target_xz: Vector2 = Vector2.ZERO
var _assist_max_pull: float = 0.06
var _midair_wind_accel_x: float = 0.0
var _squash_tween: Tween
var _brace_flash_tween: Tween
var _fall_trail: GPUParticles3D
var _shadows_enabled: bool = true


func _ready() -> void:
	collision_layer = 2
	collision_mask = 3
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	_apply_tier_physics_params()
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC

	var pmat: PhysicsMaterial = PhysicsMaterial.new()
	pmat.friction = 0.92 if tier == BlockTier.ANCHOR else 0.88
	pmat.bounce = 0.02 if tier == BlockTier.ANCHOR else 0.03
	physics_material_override = pmat

	body_entered.connect(_on_body_entered)
	if Events != null:
		Events.palette_changed.connect(_on_palette_changed)


func setup(
	block_tier: BlockTier,
	p_floor_index: int,
	p_accent_index: int,
	p_resonance: bool
) -> void:
	tier = block_tier
	floor_index = p_floor_index
	accent_index = p_accent_index
	resonance_active = p_resonance or (tier == BlockTier.PRISM)
	block_width = get_width_for_tier(tier)
	_apply_tier_physics_params()

	if _collision_shape == null:
		_collision_shape = CollisionShape3D.new()
		_collision_shape.name = "BoxCollision"
		add_child(_collision_shape)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(block_width, BLOCK_HEIGHT, block_width)
	_collision_shape.shape = box
	_collision_shape.position = Vector3.ZERO
	_collision_shape.scale = Vector3.ONE

	if _visual_root == null:
		_visual_root = Node3D.new()
		_visual_root.name = "VisualRoot"
		add_child(_visual_root)
	else:
		for c: Node in _visual_root.get_children():
			c.queue_free()

	var model_scene: PackedScene = MODEL_SCENES[tier]
	var model_inst: Node = model_scene.instantiate()
	_visual_root.add_child(model_inst)
	_shadows_enabled = true
	_configure_visual_render_flags(_visual_root, true)
	refresh_palette()


func set_shadow_casting_enabled(enabled: bool) -> void:
	if _shadows_enabled == enabled:
		return
	_shadows_enabled = enabled
	if _visual_root != null:
		_configure_visual_render_flags(_visual_root, enabled)


func is_shadow_casting_enabled() -> bool:
	return _shadows_enabled


func _configure_visual_render_flags(node: Node, cast_shd: bool) -> void:
	if node is GeometryInstance3D:
		var gi: GeometryInstance3D = node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shd else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for c: Node in node.get_children():
		_configure_visual_render_flags(c, cast_shd)


static func get_width_for_tier(t: BlockTier) -> float:
	match t:
		BlockTier.CROWN:
			return CROWN_WIDTH
		BlockTier.OBELISK:
			return OBELISK_WIDTH
		_:
			return STANDARD_WIDTH


func _apply_tier_physics_params() -> void:
	match tier:
		BlockTier.ANCHOR:
			mass = 4.6
			linear_damp = 0.55
			angular_damp = 1.65
		BlockTier.CROWN:
			mass = 3.2
			linear_damp = 0.28
			angular_damp = 0.55
		BlockTier.OBELISK:
			mass = 2.0
			linear_damp = 0.25
			angular_damp = 0.52
		BlockTier.PRISM:
			mass = 2.2
			linear_damp = 0.24
			angular_damp = 0.50
		_:
			mass = 2.4
			linear_damp = 0.25
			angular_damp = 0.50


func set_midair_wind(wind_accel_x: float) -> void:
	if has_contacted or freeze:
		_midair_wind_accel_x = 0.0
		return
	_midair_wind_accel_x = wind_accel_x


func get_active_midair_wind() -> float:
	return _midair_wind_accel_x


func cutoff_wind_immediately() -> void:
	if absf(_midair_wind_accel_x) > 0.001 or not wind_was_cutoff:
		_midair_wind_accel_x = 0.0
		wind_was_cutoff = true
	if is_instance_valid(_fall_trail):
		_fall_trail.emitting = false


func enable_fall_trail() -> void:
	if _fall_trail == null:
		_fall_trail = GPUParticles3D.new()
		_fall_trail.name = "FallSlipTrail"
		_fall_trail.amount = 14
		_fall_trail.lifetime = 0.34
		_fall_trail.local_coords = false
		_fall_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
		proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		proc.emission_box_extents = Vector3(block_width * 0.44, 0.08, block_width * 0.44)
		proc.direction = Vector3(0.0, 1.0, 0.0)
		proc.spread = 18.0
		proc.gravity = Vector3.ZERO
		proc.initial_velocity_min = 0.25
		proc.initial_velocity_max = 0.65
		proc.scale_min = 0.65
		proc.scale_max = 1.25
		proc.color = Color(1.0, 0.94, 0.78, 0.56)
		_fall_trail.process_material = proc
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(0.24, 0.24)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_texture = ImpactBurstVfx.get_soft_disc_tex()
		mat.albedo_color = Color(1.0, 0.92, 0.68, 0.52)
		quad.material = mat
		_fall_trail.draw_pass_1 = quad
		add_child(_fall_trail)
	_fall_trail.emitting = true


func refresh_palette() -> void:
	if _visual_root != null and PaletteCatalog != null:
		PaletteCatalog.apply_to_node(_visual_root, accent_index, resonance_active, 62.0)


func set_resonance_glow(enabled: bool) -> void:
	resonance_active = enabled or (tier == BlockTier.PRISM)
	refresh_palette()


func request_perfect_snap(target_pos: Vector3) -> void:
	_snap_target = target_pos
	_snap_mode = 1
	sleeping = false


func request_resonance_assist(target_xz: Vector2, max_pull: float = 0.06) -> void:
	_assist_target_xz = target_xz
	_assist_max_pull = max_pull
	_snap_mode = 2
	sleeping = false


func request_anchor_dampen() -> void:
	if freeze:
		return
	_snap_mode = 3
	sleeping = false


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	# STRICT WIND PHYSICS RULE: Lateral wind drift applies ONLY while falling mid-air prior to first contact.
	if not has_contacted and not freeze and absf(_midair_wind_accel_x) > 0.001:
		state.linear_velocity.x += _midair_wind_accel_x * state.step

	if _snap_mode == 1:
		var xf: Transform3D = state.transform
		xf.basis = Basis.IDENTITY
		xf.origin = _snap_target
		state.transform = xf
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		_snap_mode = 0
	elif _snap_mode == 2:
		var xf: Transform3D = state.transform
		var cur_xz: Vector2 = Vector2(xf.origin.x, xf.origin.z)
		var delta_xz: Vector2 = _assist_target_xz - cur_xz
		if delta_xz.length() > _assist_max_pull:
			delta_xz = delta_xz.normalized() * _assist_max_pull
		xf.origin.x += delta_xz.x
		xf.origin.z += delta_xz.y
		state.transform = xf
		state.angular_velocity *= 0.55
		state.linear_velocity.x *= 0.55
		state.linear_velocity.z *= 0.55
		_snap_mode = 0
	elif _snap_mode == 3:
		state.linear_velocity *= 0.18
		state.angular_velocity *= 0.12
		_snap_mode = 0


func freeze_settled() -> void:
	cutoff_wind_immediately()
	_snap_mode = 0
	is_settled_frozen = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true


func trigger_miss_tumble(summit_center: Vector3) -> void:
	cutoff_wind_immediately()
	set_collision_mask_value(1, false)
	var outward: Vector3 = Vector3(
		global_position.x - summit_center.x,
		0.0,
		global_position.z - summit_center.z
	)
	if outward.length_squared() < 0.01:
		outward = Vector3(1.0, 0.0, 0.4)
	outward = outward.normalized()
	apply_central_impulse((outward * 3.6 + Vector3(0.0, -1.2, 0.0)) * mass)
	var spin_axis: Vector3 = Vector3(-outward.z, 0.15, outward.x).normalized()
	apply_torque_impulse(spin_axis * 4.5)


func play_impact_squash(is_perfect: bool, heavy_anchor: bool = false) -> void:
	if _visual_root == null:
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	# Scale ONLY VisualRoot (never CollisionShape3D!)
	var squash_xz: float = 1.09 if heavy_anchor else (1.075 if is_perfect else 1.04)
	var squash_y: float = 0.86 if heavy_anchor else (0.89 if is_perfect else 0.94)
	_visual_root.scale = Vector3(squash_xz, squash_y, squash_xz)
	_squash_tween = create_tween()
	_squash_tween.set_trans(Tween.TRANS_ELASTIC)
	_squash_tween.set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(_visual_root, "scale", Vector3.ONE, 0.36)


func play_brace_flash() -> void:
	set_resonance_glow(true)
	play_impact_squash(true, false)
	if _visual_root == null:
		return
	if _brace_flash_tween != null and _brace_flash_tween.is_valid():
		_brace_flash_tween.kill()
	# Temporary unshaded additive golden sheen overlay — unmistakably visible even on Resonance/Prism blocks,
	# without ever mutating cached PaletteCatalog materials (100% gl_compatibility safe)!
	var overlay_mat: StandardMaterial3D = StandardMaterial3D.new()
	overlay_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	overlay_mat.albedo_color = Color(1.0, 0.86, 0.36, 0.68)
	_apply_overlay_recursive(_visual_root, overlay_mat)
	_brace_flash_tween = create_tween()
	_brace_flash_tween.set_trans(Tween.TRANS_CUBIC)
	_brace_flash_tween.set_ease(Tween.EASE_OUT)
	_brace_flash_tween.tween_property(overlay_mat, "albedo_color:a", 0.0, 0.38)
	_brace_flash_tween.chain().tween_callback(_clear_overlay_recursive.bind(_visual_root))


func play_clutch_amber_flash() -> void:
	## Brief warm amber rim highlight when a block survives an extreme overhang ("CLUTCH!").
	if _visual_root == null:
		return
	if _brace_flash_tween != null and _brace_flash_tween.is_valid():
		_brace_flash_tween.kill()
	var overlay_mat: StandardMaterial3D = StandardMaterial3D.new()
	overlay_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	overlay_mat.albedo_color = Color(1.0, 0.62, 0.16, 0.64)
	_apply_overlay_recursive(_visual_root, overlay_mat)
	_brace_flash_tween = create_tween()
	_brace_flash_tween.set_trans(Tween.TRANS_CUBIC)
	_brace_flash_tween.set_ease(Tween.EASE_OUT)
	_brace_flash_tween.tween_property(overlay_mat, "albedo_color:a", 0.0, 0.36)
	_brace_flash_tween.chain().tween_callback(_clear_overlay_recursive.bind(_visual_root))


func _apply_overlay_recursive(node: Node, mat: Material) -> void:
	if not is_instance_valid(node):
		return
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).material_overlay = mat
	for c: Node in node.get_children():
		_apply_overlay_recursive(c, mat)


func _clear_overlay_recursive(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).material_overlay = null
	for c: Node in node.get_children():
		_clear_overlay_recursive(c)


func get_tilt_degrees() -> float:
	var up_dot: float = clampf(global_transform.basis.y.normalized().dot(Vector3.UP), -1.0, 1.0)
	return rad_to_deg(acos(up_dot))


func is_resting_calm(lin_thresh: float = 0.08, ang_thresh: float = 0.12) -> bool:
	if freeze:
		return true
	return linear_velocity.length() < lin_thresh and angular_velocity.length() < ang_thresh


func _on_body_entered(body: Node) -> void:
	if not has_contacted:
		has_contacted = true
		cutoff_wind_immediately()
		first_contact.emit(self, body)


func _on_palette_changed(_palette_id: StringName) -> void:
	refresh_palette()
