extends RefCounted

## Real-level regression for a confirmed bug: v3_l4_oneway_echo's OneWayGate
## authored `size = Vector2(28, 200)` for a HORIZONTAL passable_direction
## (-1, 0). OneWayGate's shape is built in LOCAL space before rotation
## (one_way_gate.gd's _ready()), and a horizontal gate rotates the shape
## 90 degrees — which SWAPS which local axis becomes the world span vs.
## thickness. The class's own default `size = Vector2(200, 28)` is tuned
## for its default vertical (DOWN) passable_direction, where the 180-degree
## rotation does NOT swap axes; a horizontal gate needs the SAME local
## Vector2(200, 28) (not (28, 200)) to end up with the same correct
## real-world footprint (thin along the travel axis, spanning the full
## corridor perpendicular to it). Authoring (28, 200) for a horizontal
## gate instead produced a world footprint only 28px tall inside a 200px
## corridor gap — the Player could walk around the barrier's thin band
## vertically while still moving horizontally, making the "forbidden"
## direction fully passable. Confirmed via three independent probes
## (isolated bare-body test, direct-velocity real-Player-in-real-level
## test, and this level's own runtime CollisionShape2D dump) before this
## test was written, and confirmed fixed by inspecting the same runtime
## transform after correcting the level data (v3_l4.tres and the four
## other campaign-v3 levels with the same bug: v3_l12, v3_l20, v3_l21,
## v3_l22).
##
## This isolated-probe pattern (direct velocity + move_and_slide, no
## MovementInput/touch layer) mirrors test_one_way_gate.gd's own passing
## pattern — the bug only reproduced in the REAL LEVEL's geometry, not in
## an isolated OneWayGate scene, so this test must load the real scene.

const LEVEL_SCENE: PackedScene = preload("res://levels/scenes_v3/v3_l4_oneway_echo.tscn")
const PROBE_SPEED := 420.0 # PlayerController.move_speed_px_s.

func _drive(tree: SceneTree, player: CharacterBody2D, direction: Vector2, frames: int) -> Vector2:
	for i in range(frames):
		player.velocity = direction.normalized() * PROBE_SPEED
		player.move_and_slide()
		await tree.physics_frame
	return player.global_position

func _load_level(tree: SceneTree) -> Node2D:
	var level: Node2D = LEVEL_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame
	return level

## Gate at (330, 600), passable_direction = LEFT. Approaching from the
## right (spawn side) and heading left must pass all the way through.
func test_real_level_allowed_direction_passes() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _load_level(tree)

	var player: CharacterBody2D = level.get("_player")
	player.set("_input_enabled", false)
	player.global_position = Vector2(500.0, 600.0)
	player.velocity = Vector2.ZERO
	await tree.physics_frame

	var final_pos := await _drive(tree, player, Vector2.LEFT, 40)
	var passed: bool = final_pos.x < 300.0 # gate center is x=330; well clear once past it.

	level.queue_free()
	await tree.physics_frame
	return passed

## Approaching from the left (already through) and heading right (back
## toward spawn) must be blocked — the actual regression this test guards.
func test_real_level_forbidden_direction_blocks() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _load_level(tree)

	var player: CharacterBody2D = level.get("_player")
	player.set("_input_enabled", false)
	# Deep in the corridor (x: 90-330), clear of the toggle switch object
	# at x=210 so a stall against IT isn't mistaken for the gate blocking.
	player.global_position = Vector2(280.0, 600.0)
	player.velocity = Vector2.ZERO
	await tree.physics_frame

	var final_pos := await _drive(tree, player, Vector2.RIGHT, 60)
	# With the (correct) local size=(200,28), the 90-degree rotation this
	# gate applies makes its WORLD footprint thin (28) along the travel
	# axis (X) and wide (200) along the perpendicular (Y) — the opposite
	# of the local values, confirmed empirically via a runtime
	# CollisionShape2D dump. Its world X-span is 316-344; a Player
	# (radius 32) approaching from the left should stop with its edge at
	# the gate's near face, well short of ever reaching x=344.
	var blocked: bool = final_pos.x < 320.0

	level.queue_free()
	await tree.physics_frame
	return blocked
