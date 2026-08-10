extends RefCounted

## End-to-end regression test against the REAL assembled L4 level (M5's
## LevelSequence turned the M4 puzzle into L4 First Cooperation — same
## geometry, real walls, real Door, real Plate, real Player, nothing
## simplified/isolated). Drives the Player through the doorway using the
## same MovementInput touch path the real game uses, and asserts on actual
## CharacterBody2D position after real physics — never on
## door.collision.disabled directly.
##
## This test previously used a start position that happened to sit almost
## on top of the Plate, then drove straight down through the Door with that
## SAME body. That accidentally reproduced a real bug (see below) but wasn't
## representative of actual Loop 2 play, where the Echo holds the Plate and
## the live Player approaches the Door via spawn — a different body, a
## different path. This version drives from spawn, matching real play.

const MAIN_SCENE: PackedScene = preload("res://levels/scenes/l4_first_cooperation.tscn")
const SPAWN_POSITION := Vector2(300, 650) # must match l4_first_cooperation.gd's SPAWN_POSITION
const EXIT_POSITION := Vector2(540, 1500) # must match l4_first_cooperation.gd's EXIT_POSITION

func _press_and_hold_drag(input_node: Object, from: Vector2, to: Vector2) -> void:
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = from
	press.pressed = true
	input_node._on_screen_touch(press)

	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = to
	input_node._on_screen_drag(drag)

func _release(input_node: Object, at: Vector2) -> void:
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = at
	release.pressed = false
	input_node._on_screen_touch(release)

## Holds a drag toward `screen_delta` for `frames` physics ticks (the same
## way a human holding a finger down and dragging would), then releases.
func _drive_through_real_input(input_node: Object, screen_delta: Vector2, frames: int) -> void:
	var press_pos := Vector2(500, 500) # arbitrary; MovementInput only cares about screen-space deltas.
	var drag_pos := press_pos + screen_delta
	_press_and_hold_drag(input_node, press_pos, drag_pos)
	var tree := Engine.get_main_loop() as SceneTree
	for i in range(frames):
		await tree.physics_frame
	_release(input_node, drag_pos)
	await tree.physics_frame

func _instantiate_main(tree: SceneTree) -> Node:
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame
	return main

## The realistic Loop 2 scenario: Door held open externally (standing in for
## an Echo parked on the Plate the whole time), live Player starts at spawn
## like every loop actually starts, and walks straight to the Door — never
## touching the Plate itself, exactly like real play when the Plate sits off
## the direct route. Player must reach clearly into the lower room.
func test_player_can_cross_real_doorway_from_spawn_when_held_open() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main := await _instantiate_main(tree)

	var player: CharacterBody2D = main.get("_player")
	var door: Node2D = main.get("_door")
	var movement_input: Object = player.get_node("MovementInput")
	var spawn: Vector2 = SPAWN_POSITION

	door.call("set_open", true)
	await tree.physics_frame

	player.global_position = spawn
	player.velocity = Vector2.ZERO
	var door_pos: Vector2 = door.global_position
	var toward_door: Vector2 = (door_pos - spawn).normalized() * 400.0
	await _drive_through_real_input(movement_input, toward_door, 150)

	var final_pos: Vector2 = player.global_position
	main.queue_free()
	await tree.physics_frame

	return final_pos.y > door_pos.y + 60.0

## Baseline regression: from the same spawn approach, a genuinely CLOSED
## Door must still block — proves the fix didn't just remove blocking
## entirely.
func test_player_from_spawn_is_blocked_when_door_closed() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main := await _instantiate_main(tree)

	var player: CharacterBody2D = main.get("_player")
	var door: Node2D = main.get("_door")
	var movement_input: Object = player.get_node("MovementInput")
	var spawn: Vector2 = SPAWN_POSITION

	player.global_position = spawn
	player.velocity = Vector2.ZERO
	var door_pos: Vector2 = door.global_position
	var toward_door: Vector2 = (door_pos - spawn).normalized() * 400.0
	await _drive_through_real_input(movement_input, toward_door, 150)

	var final_pos: Vector2 = player.global_position
	main.queue_free()
	await tree.physics_frame

	return final_pos.y < door_pos.y

## Confirms stepping on the real Plate still opens the real Door (the causal
## link the whole puzzle depends on), and it stays open exactly while
## occupied — regression check for the reset/reposition changes.
func test_stepping_on_plate_opens_the_real_door() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main := await _instantiate_main(tree)

	var door: Node2D = main.get("_door")
	var plate: Node2D = main.get("_plate")

	await tree.physics_frame
	var closed_before: bool = not door.get("is_open")

	plate.call("_on_body_entered", null) # same handler a real overlap fires
	for i in range(3):
		await tree.physics_frame
	var open_while_occupied: bool = door.get("is_open")

	plate.call("_on_body_exited", null)
	for i in range(3):
		await tree.physics_frame
	var closed_after_leaving: bool = not door.get("is_open")

	main.queue_free()
	await tree.physics_frame

	return closed_before and open_while_occupied and closed_after_leaving

## Full path: spawn -> (door held open) -> Exit. Confirms reaching Exit
## through real physics actually completes the level (not just "stops
## responding" with no signal fired) and that the HUD shows it — the
## originally reported "freeze" was real behavior (input frozen on purpose)
## with zero feedback, which read exactly like a hang.
func test_reaching_exit_completes_level_and_shows_hud_feedback() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main := await _instantiate_main(tree)

	var session: GameSession = main.get("_session")
	var player: CharacterBody2D = main.get("_player")
	var door: Node2D = main.get("_door")
	var movement_input: Object = player.get_node("MovementInput")
	var complete_label: Label = main.get_node("UIRoot/SafeAreaRoot/HUD/CompleteLabel")

	door.call("set_open", true)
	await tree.physics_frame

	player.global_position = SPAWN_POSITION
	player.velocity = Vector2.ZERO
	var toward_exit: Vector2 = (EXIT_POSITION - SPAWN_POSITION).normalized() * 600.0
	await _drive_through_real_input(movement_input, toward_exit, 220)

	var completed: bool = session.state == GameSession.State.LEVEL_COMPLETE
	var hud_shows_it: bool = complete_label.visible
	var input_frozen: bool = not player.get("_input_enabled")

	main.queue_free()
	await tree.physics_frame

	return completed and hud_shows_it and input_frozen
