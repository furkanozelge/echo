class_name TouchInputSimulator
extends RefCounted

## Synthesizes real InputEventScreenTouch/Drag events and feeds them
## directly to a MovementInput node's own handlers — the same code path
## real touch input takes, without needing the OS input queue. Extracted
## once three separate test files (L4 traversal, corner-movement, and now
## L5/L7) needed the identical press/hold/release pattern.
##
## NOT named test_*.gd on purpose — the headless runner only auto-discovers
## that prefix, and this file has no test_*() methods of its own.

static func press_and_hold_drag(input_node: Object, from: Vector2, to: Vector2) -> void:
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = from
	press.pressed = true
	input_node._on_screen_touch(press)

	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = to
	input_node._on_screen_drag(drag)

static func release(input_node: Object, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = false
	input_node._on_screen_touch(event)

## Holds a drag toward `screen_delta` for `frames` physics ticks (the same
## way a human holding a finger down and dragging would), then releases.
static func drive_through_real_input(tree: SceneTree, input_node: Object, screen_delta: Vector2, frames: int) -> void:
	var press_pos := Vector2(500, 500) # arbitrary; MovementInput only cares about screen-space deltas.
	var drag_pos := press_pos + screen_delta
	press_and_hold_drag(input_node, press_pos, drag_pos)
	for i in range(frames):
		await tree.physics_frame
	release(input_node, drag_pos)
	await tree.physics_frame
