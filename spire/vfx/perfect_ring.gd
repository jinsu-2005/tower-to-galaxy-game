class_name PerfectRingVfx
extends MeshInstance3D
## Lightweight expanding golden shockwave ring for Perfect Fit & Milestone Crown drops.

var _mat: StandardMaterial3D


func spawn_at(world_pos: Vector3, ring_color: Color = Color("#FFD66B"), start_radius: float = 1.25) -> void:
	global_position = world_pos
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = start_radius * 0.88
	torus.outer_radius = start_radius
	torus.rings = 32
	torus.ring_segments = 8
	mesh = torus
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.albedo_color = Color(ring_color.r, ring_color.g, ring_color.b, 0.92)
	material_override = _mat

	scale = Vector3(0.85, 1.0, 0.85)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3(2.15, 0.4, 2.15), 0.44)
	tw.tween_property(_mat, "albedo_color:a", 0.0, 0.44)
	tw.chain().tween_callback(queue_free)
