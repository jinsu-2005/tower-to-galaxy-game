class_name DropShadowVfx
extends Node3D
## Physically grounded, surface-clipped contact shadow projected strictly onto the top surviving
## summit block's surface below the swinging block (zero overhang into empty air, zero per-frame allocations).
## Renders a soft dark-indigo contact shadow (0.18..0.42 alpha) with a subtle warm-gold rim when
## entering PERFECT alignment tolerance. Auto-disabled inside OBELISK PRECISION.

const SURFACE_INSET: float = 0.018
const MIN_VISIBLE_OVERLAP: float = 0.04

const CONTACT_SHADOW_SHADER_CODE: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec3 shadow_color : source_color = vec3(0.06, 0.07, 0.18);
uniform vec3 gold_rim_color : source_color = vec3(1.0, 0.85, 0.36);
uniform float shadow_alpha : hint_range(0.0, 1.0) = 0.30;
uniform float perfect_glow : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 d = min(UV, 1.0 - UV);
	float edge = min(d.x, d.y);
	float soft_body = smoothstep(0.0, 0.085, edge);
	float rim_band = (1.0 - smoothstep(0.025, 0.072, edge)) * smoothstep(0.0, 0.018, edge);
	float gold_strength = rim_band * perfect_glow;
	vec3 col = mix(shadow_color, gold_rim_color, clamp(gold_strength * 1.15, 0.0, 1.0));
	float alpha = max(soft_body * shadow_alpha, gold_strength * 0.72);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.82);
}
"""

var _quad_mesh: MeshInstance3D
var _shader_mat: ShaderMaterial

var _last_bounds: Dictionary = {
	"visible": false,
	"min_x": 0.0,
	"max_x": 0.0,
	"min_z": 0.0,
	"max_z": 0.0,
	"overlap_x": 0.0,
	"overlap_z": 0.0,
	"is_perfect": false,
	"alpha": 0.0,
}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	_build_visuals()


func update_shadow(
	active: bool,
	payload_world_pos: Vector3,
	summit_y: float,
	summit_center_xz: Vector2,
	block_width: float,
	support_width: float,
	wind_accel_x: float,
	perfect_window: float = 0.24
) -> void:
	if not active or block_width <= 0.05 or support_width <= 0.05:
		visible = false
		_last_bounds["visible"] = false
		_last_bounds["overlap_x"] = 0.0
		_last_bounds["overlap_z"] = 0.0
		return

	var fall_h: float = maxf(0.20, (payload_world_pos.y - TowerBlock.HALF_HEIGHT) - summit_y)
	var fall_t: float = sqrt((2.0 * fall_h) / 9.8)
	var pred_x: float = payload_world_pos.x + 0.5 * wind_accel_x * fall_t * fall_t
	var pred_z: float = payload_world_pos.z

	var half_blk: float = block_width * 0.5
	var half_sup: float = maxf(0.05, support_width * 0.5 - SURFACE_INSET)

	# Exact 2D X/Z intersection rectangle strictly clipped to the top summit surface (ZERO mid-air overhang!)
	var min_x: float = maxf(pred_x - half_blk, summit_center_xz.x - half_sup)
	var max_x: float = minf(pred_x + half_blk, summit_center_xz.x + half_sup)
	var min_z: float = maxf(pred_z - half_blk, summit_center_xz.y - half_sup)
	var max_z: float = minf(pred_z + half_blk, summit_center_xz.y + half_sup)

	var overlap_x: float = max_x - min_x
	var overlap_z: float = max_z - min_z
	if overlap_x <= MIN_VISIBLE_OVERLAP or overlap_z <= MIN_VISIBLE_OVERLAP:
		visible = false
		_last_bounds["visible"] = false
		_last_bounds["overlap_x"] = 0.0
		_last_bounds["overlap_z"] = 0.0
		return

	var cx: float = (min_x + max_x) * 0.5
	var cz: float = (min_z + max_z) * 0.5
	position = Vector3(cx, summit_y + 0.012, cz)
	scale = Vector3(overlap_x, 1.0, overlap_z)

	var dx: float = pred_x - summit_center_xz.x
	var dz: float = pred_z - summit_center_xz.y
	var dist: float = sqrt(dx * dx + dz * dz)
	var align_ratio: float = 1.0 - clampf(dist / maxf(0.25, support_width * 0.60), 0.0, 1.0)
	var height_ratio: float = 1.0 - clampf((fall_h - 0.6) / 4.2, 0.0, 1.0)
	var alpha_now: float = lerpf(0.18, 0.42, clampf(align_ratio * 0.70 + height_ratio * 0.30, 0.0, 1.0))

	var perf_win: float = maxf(0.12, perfect_window)
	var is_perfect: bool = dist <= perf_win
	var perf_glow: float = 1.0 - clampf(dist / perf_win, 0.0, 1.0) if is_perfect else 0.0

	if _shader_mat != null:
		_shader_mat.set_shader_parameter("shadow_alpha", alpha_now)
		_shader_mat.set_shader_parameter("perfect_glow", perf_glow)

	_last_bounds["visible"] = true
	_last_bounds["min_x"] = min_x
	_last_bounds["max_x"] = max_x
	_last_bounds["min_z"] = min_z
	_last_bounds["max_z"] = max_z
	_last_bounds["overlap_x"] = overlap_x
	_last_bounds["overlap_z"] = overlap_z
	_last_bounds["is_perfect"] = is_perfect
	_last_bounds["alpha"] = alpha_now
	visible = true


func get_clipped_bounds_for_test() -> Dictionary:
	return _last_bounds.duplicate()


func _build_visuals() -> void:
	_quad_mesh = MeshInstance3D.new()
	_quad_mesh.name = "ClippedContactShadow"
	_quad_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad_mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED

	# Unit 1x1 plane scaled in-place via Node3D.scale -> zero per-frame mesh rebuilds or allocations!
	var unit_plane: PlaneMesh = PlaneMesh.new()
	unit_plane.size = Vector2(1.0, 1.0)
	_quad_mesh.mesh = unit_plane

	var sh: Shader = Shader.new()
	sh.code = CONTACT_SHADOW_SHADER_CODE
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = sh
	_shader_mat.set_shader_parameter("shadow_color", Color(0.06, 0.07, 0.18, 1.0))
	_shader_mat.set_shader_parameter("gold_rim_color", Color(1.0, 0.85, 0.36, 1.0))
	_shader_mat.set_shader_parameter("shadow_alpha", 0.30)
	_shader_mat.set_shader_parameter("perfect_glow", 0.0)
	_quad_mesh.material_override = _shader_mat
	add_child(_quad_mesh)
