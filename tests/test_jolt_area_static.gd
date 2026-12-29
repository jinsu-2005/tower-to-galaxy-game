extends SceneTree
## Live Godot 4.8 Jolt Physics smoke test:
## Verifies Area3D.body_entered and get_overlapping_bodies() against BOTH:
##   1) Dynamic RigidBody3D (freeze = false) falling into the Area3D
##   2) Static-frozen RigidBody3D (freeze = true, freeze_mode = FREEZE_MODE_STATIC) placed inside the Area3D

var _entered_names: Array[String] = []
var _area: Area3D
var _dynamic_body: RigidBody3D
var _static_frozen_body: RigidBody3D
var _frame: int = 0


func _init() -> void:
	var world: Node3D = Node3D.new()
	world.name = "JoltAreaSmokeWorld"
	root.add_child(world)

	# Area3D FailZone centered at (0, 0, 0), 4x2x4 box, scanning layer 2 (tower_blocks)
	_area = Area3D.new()
	_area.name = "TestArea"
	_area.collision_layer = 8
	_area.collision_mask = 2
	_area.monitoring = true
	_area.monitorable = false
	var area_col: CollisionShape3D = CollisionShape3D.new()
	var area_shape: BoxShape3D = BoxShape3D.new()
	area_shape.size = Vector3(4.0, 2.0, 4.0)
	area_col.shape = area_shape
	_area.add_child(area_col)
	_area.body_entered.connect(_on_body_entered)
	world.add_child(_area)

	# 1. Dynamic RigidBody3D starting slightly above the Area3D so it drops in under gravity
	_dynamic_body = _make_block("DynamicBlock", Vector3(-1.0, 1.6, 0.0), false)
	world.add_child(_dynamic_body)

	# 2. Static-frozen RigidBody3D placed directly inside the Area3D
	_static_frozen_body = _make_block("FrozenStaticBlock", Vector3(1.0, 0.0, 0.0), true)
	world.add_child(_static_frozen_body)


func _make_block(body_name: String, pos: Vector3, is_frozen_static: bool) -> RigidBody3D:
	var rb: RigidBody3D = RigidBody3D.new()
	rb.name = body_name
	rb.collision_layer = 2
	rb.collision_mask = 3
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.freeze = is_frozen_static
	rb.position = pos
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.0, 0.95, 1.0)
	col.shape = box
	rb.add_child(col)
	return rb


func _on_body_entered(body: Node3D) -> void:
	var bname: String = body.name
	if bname not in _entered_names:
		_entered_names.append(bname)


func _physics_process(_delta: float) -> bool:
	_frame += 1
	if _frame >= 45:
		var overlapping: Array[Node3D] = _area.get_overlapping_bodies()
		var overlap_names: Array[String] = []
		for b: Node3D in overlapping:
			overlap_names.append(b.name)
		overlap_names.sort()
		_entered_names.sort()
		var dyn_entered: bool = "DynamicBlock" in _entered_names
		var static_entered: bool = "FrozenStaticBlock" in _entered_names
		var dyn_overlap: bool = "DynamicBlock" in overlap_names
		var static_overlap: bool = "FrozenStaticBlock" in overlap_names
		print("JOLT_AREA_SMOKE | engine=%s | frames=%d | entered=%s | overlapping=%s | dyn_ok=%s | frozen_static_entered=%s | frozen_static_overlap=%s" % [
			str(ProjectSettings.get_setting("physics/3d/physics_engine")),
			_frame,
			str(_entered_names),
			str(overlap_names),
			str(dyn_entered and dyn_overlap),
			str(static_entered),
			str(static_overlap),
		])
		quit(0 if dyn_entered else 1)
		return true
	return false
