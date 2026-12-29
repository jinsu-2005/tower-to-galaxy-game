class_name CraneRig
extends Node3D
## Swinging brass astrolabe pendulum gantry (Phase 7: supports Campaign level curves,
## Solar Prism +15% swing speed, variable tempo, Chrono Calm 50% slow-mo, and subtle pre-drop Wind bias).
## Exact alignment contract:
##   - crane_hook.glb upper cable pivot sits at HookMount (0, 0, 0).
##   - crane_hook.glb lower caliper grasp plane sits at Y = -0.82m.
##   - Suspended story block (height 0.95m, half-height 0.475m) sits centered at
##     PayloadMount local Y = -1.295m (-0.82 - 0.475) so its flat top deck sits flush under the clasp.

const HOOK_MODEL: PackedScene = preload("res://assets/models/crane_hook.glb")

const ROPE_LENGTH: float = 4.10
const PAYLOAD_CENTER_Y: float = -1.295
const DROP_CLEARANCE: float = 1.48

var _pivot_anchor: Node3D
var _cable_mesh: MeshInstance3D
var _hook_mount: Node3D
var _hook_visual: Node3D
var _payload_mount: Node3D

var _swing_phase: float = 0.0
var _tempo_phase: float = 0.0
var _swing_speed: float = 1.78
var _max_angle_x: float = 0.27
var _max_angle_z: float = 0.0
var _variable_tempo: bool = false
var _slowmo_factor: float = 1.0
var _wind_bias_rad: float = 0.0
var _is_swinging: bool = true
var _has_payload: bool = false

var _target_anchor_y: float = 7.35
var _prev_payload_world_pos: Vector3 = Vector3.ZERO
var _payload_velocity: Vector3 = Vector3.ZERO

var _preview_accent: int = 0
var _preview_resonance: bool = false


func _ready() -> void:
	_pivot_anchor = Node3D.new()
	_pivot_anchor.name = "PivotAnchor"
	add_child(_pivot_anchor)

	_cable_mesh = MeshInstance3D.new()
	_cable_mesh.name = "CableMesh"
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.024
	cyl.bottom_radius = 0.024
	cyl.height = ROPE_LENGTH + 2.4
	cyl.radial_segments = 10
	_cable_mesh.mesh = cyl
	_cable_mesh.position = Vector3(0.0, -(ROPE_LENGTH - 2.4) * 0.5, 0.0)
	_cable_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot_anchor.add_child(_cable_mesh)

	_hook_mount = Node3D.new()
	_hook_mount.name = "HookMount"
	_hook_mount.position = Vector3(0.0, -ROPE_LENGTH, 0.0)
	_pivot_anchor.add_child(_hook_mount)

	_hook_visual = Node3D.new()
	_hook_visual.name = "HookVisual"
	_hook_mount.add_child(_hook_visual)
	var hook_inst: Node = HOOK_MODEL.instantiate()
	_hook_visual.add_child(hook_inst)

	_payload_mount = Node3D.new()
	_payload_mount.name = "PayloadMount"
	_payload_mount.position = Vector3(0.0, PAYLOAD_CENTER_Y, 0.0)
	_hook_mount.add_child(_payload_mount)

	refresh_palette()
	if Events != null:
		Events.palette_changed.connect(_on_palette_changed)


func _physics_process(delta: float) -> void:
	var y_weight: float = 1.0 - exp(-5.6 * delta)
	position.y = lerpf(position.y, _target_anchor_y, y_weight)
	if _is_swinging and visible:
		var tempo_mult: float = 1.0
		if _variable_tempo:
			_tempo_phase += delta * 1.15 * _slowmo_factor
			tempo_mult = 1.0 + 0.16 * sin(_tempo_phase)
		_swing_phase += delta * _swing_speed * tempo_mult * _slowmo_factor
		var angle_z_rot: float = _max_angle_x * sin(_swing_phase) + _wind_bias_rad
		var angle_x_rot: float = _max_angle_z * sin(_swing_phase * 0.55 + 0.7)
		_pivot_anchor.rotation = Vector3(angle_x_rot, 0.0, angle_z_rot)
		_payload_mount.rotation = Vector3(-angle_x_rot * 0.65, 0.0, -angle_z_rot * 0.65)

	var cur_pos: Vector3 = _payload_mount.global_position
	if delta > 0.0001:
		_payload_velocity = (cur_pos - _prev_payload_world_pos) / delta
	_prev_payload_world_pos = cur_pos


func set_crane_visible(is_vis: bool) -> void:
	visible = is_vis
	if not is_vis:
		hide_payload()


func set_slowmo_factor(factor: float) -> void:
	_slowmo_factor = clampf(factor, 0.25, 1.5)


func get_effective_swing_speed() -> float:
	return _swing_speed * _slowmo_factor


func set_wind_bias(wind_accel_x: float) -> void:
	# Subtle readable pre-drop pendulum bias (positive wind pushes suspended block slightly +X -> +Z rot).
	_wind_bias_rad = clampf(wind_accel_x * 0.028, -0.075, 0.075)


func configure_for_floor(
	floor_idx: int,
	summit_y: float,
	immediate: bool = false,
	level_cfg: Dictionary = {},
	tier: TowerBlock.BlockTier = TowerBlock.BlockTier.TERRACOTTA
) -> void:
	var total_drop_below_pivot: float = ROPE_LENGTH + absf(PAYLOAD_CENTER_Y) + TowerBlock.HALF_HEIGHT
	_target_anchor_y = summit_y + total_drop_below_pivot + DROP_CLEARANCE
	if immediate:
		position.y = _target_anchor_y
		reset_physics_interpolation()

	if not level_cfg.is_empty():
		var target_f: int = maxi(1, int(level_cfg.get("target_floors", 10)))
		var prog: float = clampf(float(floor_idx - 1) / float(maxi(1, target_f - 1)), 0.0, 1.0)
		_swing_speed = lerpf(float(level_cfg.get("base_swing_speed", 1.72)), float(level_cfg.get("max_swing_speed", 2.25)), prog)
		_max_angle_x = float(level_cfg.get("max_angle_x", 0.27))
		_max_angle_z = float(level_cfg.get("max_angle_z", 0.0))
		_variable_tempo = bool(level_cfg.get("variable_tempo", false))
	else:
		var difficulty: float = clampf(float(floor_idx - 1) / 24.0, 0.0, 1.0)
		_swing_speed = lerpf(1.75, 2.85, difficulty)
		_max_angle_x = lerpf(0.25, 0.37, difficulty)
		_max_angle_z = 0.0 if floor_idx < 12 else lerpf(0.04, 0.12, clampf(float(floor_idx - 12) / 18.0, 0.0, 1.0))
		_variable_tempo = (floor_idx >= 18)

	# Solar Prism swings ~15% faster for exciting high-reward timing!
	if tier == TowerBlock.BlockTier.PRISM:
		_swing_speed *= 1.15


func load_payload(tier: TowerBlock.BlockTier, accent_idx: int, resonance: bool) -> void:
	_preview_accent = accent_idx
	_preview_resonance = resonance or (tier == TowerBlock.BlockTier.PRISM)
	_has_payload = true

	for c: Node in _payload_mount.get_children():
		c.queue_free()

	var scene: PackedScene = TowerBlock.MODEL_SCENES[tier]
	var inst: Node = scene.instantiate()
	_payload_mount.add_child(inst)
	_payload_mount.visible = true
	if PaletteCatalog != null:
		PaletteCatalog.apply_to_node(_payload_mount, accent_idx, _preview_resonance)
	_prev_payload_world_pos = _payload_mount.global_position


func hide_payload() -> void:
	_has_payload = false
	_payload_mount.visible = false


func has_payload() -> bool:
	return _has_payload


func get_payload_world_position() -> Vector3:
	return _payload_mount.global_position


func get_payload_world_transform() -> Transform3D:
	var pos: Vector3 = _payload_mount.global_position
	var gentle_tilt: Vector3 = _pivot_anchor.rotation * 0.25
	return Transform3D(Basis.from_euler(gentle_tilt), pos)


func get_payload_release_velocity() -> Vector3:
	return Vector3(_payload_velocity.x * 0.20, -0.35, _payload_velocity.z * 0.20)


func set_swing_frozen(frozen: bool, manual_angle_deg: float = 0.0) -> void:
	_is_swinging = not frozen
	if frozen:
		var rad_angle: float = deg_to_rad(manual_angle_deg)
		_pivot_anchor.rotation = Vector3(0.0, 0.0, rad_angle)
		_payload_mount.rotation = Vector3(0.0, 0.0, -rad_angle * 0.65)
		_prev_payload_world_pos = _payload_mount.global_position
		_payload_velocity = Vector3.ZERO
		reset_physics_interpolation()


func refresh_palette() -> void:
	if PaletteCatalog == null:
		return
	if _cable_mesh != null:
		_cable_mesh.material_override = PaletteCatalog.get_material_for_slot("metal_brass")
	if _hook_visual != null:
		PaletteCatalog.apply_to_node(_hook_visual, 0, false)
	if _payload_mount != null and _has_payload:
		PaletteCatalog.apply_to_node(_payload_mount, _preview_accent, _preview_resonance)


func _on_palette_changed(_palette_id: StringName) -> void:
	refresh_palette()
