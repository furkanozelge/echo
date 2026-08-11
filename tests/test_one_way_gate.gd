extends RefCounted

## Real-physics regression test, same pattern as test_door_physics.gd: drives
## an actual body against a real OneWayGate in a live SceneTree to prove the
## passable direction truly passes and the blocked direction truly blocks —
## engine one-way-collision semantics are exactly the kind of thing a pure
## property check would get wrong.

const GATE_SCENE: PackedScene = preload("res://interactions/one_way_gate.tscn")
const PROBE_SPEED := 300.0
const PROBE_RADIUS := 28.0

func _make_probe_body() -> CharacterBody2D:
	var probe := CharacterBody2D.new()
	probe.collision_layer = 0
	probe.collision_mask = 1
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = PROBE_RADIUS
	shape.shape = circle
	probe.add_child(shape)
	return probe

func _drive(tree: SceneTree, probe: CharacterBody2D, direction: Vector2, frames: int) -> Vector2:
	for i in range(frames):
		probe.velocity = direction.normalized() * PROBE_SPEED
		probe.move_and_slide()
		await tree.physics_frame
	return probe.global_position

## Gate passable_direction = DOWN. Approaching from above moving down must
## pass all the way through; approaching from below moving up must block.
func test_passable_direction_passes_through() -> bool:
	var tree := Engine.get_main_loop() as SceneTree

	var gate: OneWayGate = GATE_SCENE.instantiate()
	gate.size = Vector2(200, 28)
	gate.passable_direction = Vector2.DOWN
	gate.global_position = Vector2(2200, 2200)
	tree.root.add_child(gate)

	var probe := _make_probe_body()
	var approach := 150.0
	probe.global_position = gate.global_position + Vector2(0, -approach)
	tree.root.add_child(probe)
	await tree.physics_frame
	await tree.physics_frame

	var frames := int(ceil((approach * 3.0) / (PROBE_SPEED / 60.0)))
	var final_pos := await _drive(tree, probe, Vector2.DOWN, frames)
	var passed_through: bool = final_pos.y > gate.global_position.y + gate.size.y / 2.0 + PROBE_RADIUS

	gate.queue_free()
	probe.queue_free()
	await tree.physics_frame
	return passed_through

func test_blocked_direction_is_solid() -> bool:
	var tree := Engine.get_main_loop() as SceneTree

	var gate: OneWayGate = GATE_SCENE.instantiate()
	gate.size = Vector2(200, 28)
	gate.passable_direction = Vector2.DOWN
	gate.global_position = Vector2(2200, 2400)
	tree.root.add_child(gate)

	var probe := _make_probe_body()
	var approach := 150.0
	probe.global_position = gate.global_position + Vector2(0, approach)
	tree.root.add_child(probe)
	await tree.physics_frame
	await tree.physics_frame

	var frames := int(ceil((approach * 3.0) / (PROBE_SPEED / 60.0)))
	var final_pos := await _drive(tree, probe, Vector2.UP, frames)
	var blocked: bool = final_pos.y > gate.global_position.y + gate.size.y / 2.0 - 1.0

	gate.queue_free()
	probe.queue_free()
	await tree.physics_frame
	return blocked
