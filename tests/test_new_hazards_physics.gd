extends RefCounted

## Real-physics regression tests for breadth-pass-2's three new hazards,
## same pattern as test_door_physics.gd / test_one_way_gate.gd: drive an
## actual body/hazard in a live SceneTree rather than only checking state
## flags, since collision shape enable/disable timing is exactly the class
## of bug a pure property check misses.

const CYCLING_WALL_SCENE: PackedScene = preload("res://hazards/cycling_wall.tscn")
const MOVING_OBSTACLE_SCENE: PackedScene = preload("res://hazards/moving_obstacle.tscn")
const ROTATING_HAZARD_SCENE: PackedScene = preload("res://hazards/rotating_hazard.tscn")
const PROBE_SPEED := 300.0
const PROBE_RADIUS := 28.0

func _make_probe_body() -> CharacterBody2D:
	var probe := CharacterBody2D.new()
	probe.collision_layer = 0
	probe.collision_mask = 1 # World.
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = PROBE_RADIUS
	shape.shape = circle
	probe.add_child(shape)
	return probe

func _drive_right(tree: SceneTree, probe: CharacterBody2D, frames: int) -> float:
	for i in range(frames):
		probe.velocity = Vector2(PROBE_SPEED, 0.0)
		probe.move_and_slide()
		await tree.physics_frame
	return probe.global_position.x

## CyclingWall: closed (tick 0, inside open_ticks..cycle_ticks) blocks; open
## (tick 0..open_ticks) passes.
func test_cycling_wall_blocks_when_closed_passes_when_open() -> bool:
	var tree := Engine.get_main_loop() as SceneTree

	var wall: CyclingWall = CYCLING_WALL_SCENE.instantiate()
	wall.size = Vector2(200, 40)
	wall.cycle_ticks = 240
	wall.open_ticks = 120
	wall.global_position = Vector2(2600, 2000)
	tree.root.add_child(wall)
	wall.set_tick(200) # closed phase (>= open_ticks).

	var probe := _make_probe_body()
	var approach := 150.0
	probe.global_position = Vector2(wall.global_position.x - approach, wall.global_position.y)
	tree.root.add_child(probe)
	await tree.physics_frame
	await tree.physics_frame

	var frames := int(ceil((approach * 3.0) / (PROBE_SPEED / 60.0)))
	var x_closed := await _drive_right(tree, probe, frames)
	var blocked_when_closed: bool = x_closed < wall.global_position.x - wall.size.x / 2.0 + 1.0

	wall.set_tick(10) # open phase (< open_ticks).
	await tree.physics_frame
	var x_open := await _drive_right(tree, probe, frames)
	var passed_when_open: bool = x_open > wall.global_position.x + wall.size.x / 2.0 + PROBE_RADIUS

	wall.queue_free()
	probe.queue_free()
	await tree.physics_frame
	return blocked_when_closed and passed_when_open

## MovingObstacle: a real CharacterBody2D cannot walk through its current
## solid position.
func test_moving_obstacle_is_solid_at_its_current_position() -> bool:
	var tree := Engine.get_main_loop() as SceneTree

	var obstacle: MovingObstacle = MOVING_OBSTACLE_SCENE.instantiate()
	obstacle.size = Vector2(80, 80)
	obstacle.travel_offset = Vector2(200, 0)
	obstacle.global_position = Vector2(2600, 2200)
	tree.root.add_child(obstacle)
	obstacle.set_tick(0) # fold(0) = 0 -> position = base - travel_offset (fully left).

	var probe := _make_probe_body()
	var approach := 150.0
	# set_tick(0) already repositioned the obstacle to its leftmost point
	# (base - travel_offset) — global_position now IS that point.
	var obstacle_x := obstacle.global_position.x
	probe.global_position = Vector2(obstacle_x - approach, obstacle.global_position.y)
	tree.root.add_child(probe)
	await tree.physics_frame
	await tree.physics_frame

	var frames := int(ceil((approach * 3.0) / (PROBE_SPEED / 60.0)))
	var x_final := await _drive_right(tree, probe, frames)
	var blocked: bool = x_final < obstacle_x - obstacle.size.x / 2.0 + 1.0

	obstacle.queue_free()
	probe.queue_free()
	await tree.physics_frame
	return blocked

## RotatingHazard: killed only while the probe is inside the arm's swept
## rectangle at that tick's angle, and the kill signal actually fires.
func test_rotating_hazard_kills_on_arm_contact() -> bool:
	var tree := Engine.get_main_loop() as SceneTree

	var hazard: RotatingHazard = ROTATING_HAZARD_SCENE.instantiate()
	hazard.arm_length = 200.0
	hazard.arm_width = 20.0
	hazard.arm_count = 1
	hazard.period_ticks = 360
	hazard.global_position = Vector2(2600, 2400)
	tree.root.add_child(hazard)
	hazard.set_tick(0) # arm points along local +X (angle 0).
	await tree.physics_frame

	var killed := [false]
	hazard.player_killed.connect(func() -> void: killed[0] = true)

	var probe := _make_probe_body()
	probe.collision_layer = 2 # PlayerBody — RotatingHazard's arms only detect this layer.
	# Sit directly on the swept arm, halfway along its length.
	probe.global_position = hazard.global_position + Vector2(hazard.arm_length / 2.0, 0.0)
	tree.root.add_child(probe)
	await tree.physics_frame
	await tree.physics_frame

	hazard.queue_free()
	probe.queue_free()
	await tree.physics_frame
	return killed[0]
