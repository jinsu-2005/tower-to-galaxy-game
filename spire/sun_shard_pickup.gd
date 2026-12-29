class_name SunShardPickup
extends Area3D
## Spinning glowing Sun Shard bonus collectible (1-mesh sun_shard.glb).

const SHARD_MODEL: PackedScene = preload("res://assets/models/sun_shard.glb")

signal collected(shard: SunShardPickup)

var _visual_root: Node3D
var _time: float = 0.0
var _is_collected: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	monitoring = true
	monitorable = false

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "ShardCollision"
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 0.42
	col.shape = sphere
	col.scale = Vector3.ONE
	add_child(col)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)
	var inst: Node = SHARD_MODEL.instantiate()
	_visual_root.add_child(inst)

	refresh_palette()

	body_entered.connect(_on_body_entered)
	if Events != null:
		Events.palette_changed.connect(_on_palette_changed)


func set_anchor_position(pos: Vector3) -> void:
	position = pos
	reset_physics_interpolation()


func _process(delta: float) -> void:
	if _is_collected:
		return
	_time += delta
	if _visual_root != null:
		_visual_root.rotation.y += delta * 1.85
		_visual_root.position.y = sin(_time * 2.6) * 0.14


func refresh_palette() -> void:
	if _visual_root != null and PaletteCatalog != null:
		PaletteCatalog.apply_to_node(_visual_root, 0, true)


func _on_body_entered(body: Node3D) -> void:
	if _is_collected:
		return
	if body is TowerBlock:
		_is_collected = true
		collected.emit(self)
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(_visual_root, "scale", Vector3.ONE * 1.8, 0.20)
		tw.tween_property(_visual_root, "position:y", 0.75, 0.20)
		tw.chain().tween_callback(queue_free)


func _on_palette_changed(_palette_id: StringName) -> void:
	refresh_palette()
