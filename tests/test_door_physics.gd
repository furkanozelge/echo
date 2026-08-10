extends RefCounted

## Real-physics regression test: drives an actual body against a real Door
## in a live SceneTree (not just a property check) to prove closed blocks
## and open passes. This is the class of bug a pure state/property test
## would miss — the collision shape or physics timing can disagree with
## the `is_open` flag even when the flag itself flips correctly.

const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")
const PROBE_SPEED := 300.0
const PROBE_RADIUS := 28.0 # close to the Player's 32px radius.

func _make_probe_body() -> CharacterBody2D:
	var probe := CharacterBody2D.new()
	probe.collision_layer = 0
	probe.collision_mask = 1 # World — same mask the Player uses to hit walls/doors.
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = PROBE_RADIUS
	shape.shape = circle
	probe.add_child(shape)
	return probe

## Drives the probe rightward for `frames` physics ticks and returns its
## final x position.
func _drive_right(tree: SceneTree, probe: CharacterBody2D, frames: int) -> float:
	for i in range(frames):
		probe.velocity = Vector2(PROBE_SPEED, 0.0)
		probe.move_and_slide()
		await tree.physics_frame
	return probe.global_position.x

func test_closed_door_blocks_open_door_passes_reset_reblocks() -> bool:
	var tree := Engine.get_main_loop() as SceneTree

	var door: Door = DOOR_SCENE.instantiate()
	door.global_position = Vector2(2000, 2000) # far off in unused space, avoids colliding with the real level.
	tree.root.add_child(door)
	var door_half_width: float = door.size.x / 2.0

	var probe := _make_probe_body()
	var approach_distance := 200.0
	probe.global_position = Vector2(door.global_position.x - approach_distance, door.global_position.y)
	tree.root.add_child(probe)

	await tree.physics_frame
	await tree.physics_frame

	# Enough frames to cross the full approach distance twice over if
	# unobstructed — closed-phase must NOT use all of that; open-phase must.
	var frames := int(ceil((approach_distance * 2.0) / (PROBE_SPEED / 60.0)))

	# --- Closed: probe must stop at the door's near edge, never reach its center. ---
	var x_after_closed := await _drive_right(tree, probe, frames)
	var blocked_when_closed: bool = x_after_closed < door.global_position.x - door_half_width + 1.0

	# --- Open: probe must clear well past the door's far edge. ---
	door.set_open(true)
	await tree.physics_frame
	var x_after_open := await _drive_right(tree, probe, frames)
	var passed_when_open: bool = x_after_open > door.global_position.x + door_half_width + PROBE_RADIUS

	# --- Reset: closing again must re-block a fresh approach. ---
	door.set_open(false)
	probe.global_position = Vector2(door.global_position.x - approach_distance, door.global_position.y)
	probe.velocity = Vector2.ZERO
	await tree.physics_frame
	await tree.physics_frame
	var x_after_reclosed := await _drive_right(tree, probe, frames)
	var reblocked_after_reset: bool = x_after_reclosed < door.global_position.x - door_half_width + 1.0

	door.queue_free()
	probe.queue_free()
	await tree.physics_frame

	return blocked_when_closed and passed_when_open and reblocked_after_reset
