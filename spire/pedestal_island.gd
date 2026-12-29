class_name PedestalIsland
extends StaticBody3D
## Floating sanctuary island foundation.
## Visual flat deck spans 3.96m x 3.96m at Y = 0.00; playable landing pad collider is
## BoxShape3D(2.45, 0.70, 2.45) centered at (0, -0.35, 0) for a clean Floor 1 tipping margin.

const PEDESTAL_MODEL: PackedScene = preload("res://assets/models/pedestal.glb")
const PAD_WIDTH: float = 2.45
const PAD_HEIGHT: float = 0.70

var _visual_root: Node3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0

	var pmat: PhysicsMaterial = PhysicsMaterial.new()
	pmat.friction = 0.92
	pmat.bounce = 0.02
	physics_material_override = pmat

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "PadCollision"
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(PAD_WIDTH, PAD_HEIGHT, PAD_WIDTH)
	col.shape = shape
	col.position = Vector3(0.0, -PAD_HEIGHT * 0.5, 0.0)
	col.scale = Vector3.ONE
	add_child(col)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	var model_inst: Node = PEDESTAL_MODEL.instantiate()
	_visual_root.add_child(model_inst)
	refresh_palette()
	_build_foliage_motes()

	if Events != null:
		Events.palette_changed.connect(_on_palette_changed)


func _build_foliage_motes() -> void:
	var motes: GPUParticles3D = GPUParticles3D.new()
	motes.name = "IslandFoliageMotes"
	motes.amount = 12
	motes.lifetime = 4.2
	motes.preprocess = 2.0
	motes.position = Vector3(0.0, 0.55, 0.0)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	proc.emission_ring_axis = Vector3.UP
	proc.emission_ring_radius = 2.05
	proc.emission_ring_inner_radius = 1.65
	proc.emission_ring_height = 0.45
	proc.direction = Vector3(0.08, 1.0, 0.04)
	proc.spread = 32.0
	proc.gravity = Vector3(0.0, 0.04, 0.0)
	proc.initial_velocity_min = 0.14
	proc.initial_velocity_max = 0.30
	proc.scale_min = 0.55
	proc.scale_max = 1.15
	proc.color = Color("#A8E884")
	motes.process_material = proc

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = ImpactBurstVfx.get_soft_disc_tex()
	mat.albedo_color = Color(0.68, 0.94, 0.54, 0.72)
	quad.material = mat
	motes.draw_pass_1 = quad
	add_child(motes)


func refresh_palette() -> void:
	if _visual_root != null and PaletteCatalog != null:
		PaletteCatalog.apply_to_node(_visual_root, 0, false)


func _on_palette_changed(_palette_id: StringName) -> void:
	refresh_palette()
