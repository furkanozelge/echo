extends RefCounted

## Technical check only — NOT a substitute for human feel validation
## (ROADMAP.md M1 explicitly requires eyes-on play testing for "no obvious
## corner jitter/sticking"). This catches gross regressions a human would
## never need to find manually: tunneling through a corner, or the kind of
## infinite oscillation bug already found once in this project (Door
## re-closing on an overlapping body). It cannot judge whether movement
## *feels* good.
##
## Drives the real Player (real CharacterBody2D, real MovementInput, real
## touch-event path) diagonally into a real 90-degree wall corner and
## checks it settles cleanly instead of vibrating or punching through.

const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")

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

func _make_wall(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
	return body

func test_player_settles_without_jitter_in_a_corner() -> bool:
	var tree := Engine.get_main_loop() as SceneTree

	# An inner corner at (400, 400): a horizontal wall below/right and a
	# vertical wall to the right, meeting at a right angle — the classic
	# "walk diagonally into a corner" jitter trap.
	var horizontal_wall := _make_wall(Rect2(0, 400, 800, 200))
	var vertical_wall := _make_wall(Rect2(400, 0, 200, 800))
	tree.root.add_child(horizontal_wall)
	tree.root.add_child(vertical_wall)

	var player := PLAYER_SCENE.instantiate()
	player.global_position = Vector2(250, 250)
	tree.root.add_child(player)
	await tree.physics_frame
	await tree.physics_frame

	var movement_input: Object = player.get_node("MovementInput")
	var press_pos := Vector2(500, 500)
	var drag_pos := press_pos + Vector2(300, 300) # full-speed diagonal toward the corner.
	_press_and_hold_drag(movement_input, press_pos, drag_pos)

	var positions: Array[Vector2] = []
	var max_step_distance := 0.0
	var prev_pos: Vector2 = player.global_position
	var corner := Vector2(400, 400)
	var player_radius := 32.0

	for i in range(120):
		await tree.physics_frame
		var pos: Vector2 = player.global_position
		positions.append(pos)
		max_step_distance = maxf(max_step_distance, pos.distance_to(prev_pos))
		prev_pos = pos

	# 1. No tunneling: the player's center must never end up past the
	# corner's blocking edges (with a small tolerance for float slop).
	var no_tunneling: bool = true
	for pos in positions:
		if pos.x > corner.x + 1.0 or pos.y > corner.y + 1.0:
			no_tunneling = false
			break

	# 2. No explosive single-frame jump — a real jitter/penetration bug
	# (like the Door one found earlier) shows up as a sudden large
	# displacement, not smooth deceleration into the corner.
	var no_explosive_step: bool = max_step_distance < 40.0

	# 3. Settles: the last 20 frames should have very little spread once
	# resting against the corner, not an oscillating back-and-forth.
	var tail: Array[Vector2] = positions.slice(positions.size() - 20, positions.size())
	var min_x: float = tail[0].x
	var max_x: float = tail[0].x
	var min_y: float = tail[0].y
	var max_y: float = tail[0].y
	for pos in tail:
		min_x = minf(min_x, pos.x)
		max_x = maxf(max_x, pos.x)
		min_y = minf(min_y, pos.y)
		max_y = maxf(max_y, pos.y)
	var settled: bool = (max_x - min_x) < 2.0 and (max_y - min_y) < 2.0

	# 4. Actually reached the corner (sanity check the test itself is
	# meaningful — not just an immobile player). A circle resting against
	# two perpendicular walls settles at radius*sqrt(2) from the corner
	# point, not `radius` — it touches each wall's face, not the corner tip.
	var final_pos: Vector2 = positions[positions.size() - 1]
	var expected_rest_distance := player_radius * sqrt(2.0)
	var reached_corner: bool = absf(final_pos.distance_to(corner) - expected_rest_distance) < 10.0

	player.queue_free()
	horizontal_wall.queue_free()
	vertical_wall.queue_free()
	await tree.physics_frame

	return no_tunneling and no_explosive_step and settled and reached_corner
