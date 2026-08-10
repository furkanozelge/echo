extends RefCounted

## Confirms the actual wiring, not just DeathBurst in isolation: a real
## hazard death in a real level spawns exactly one DeathBurst as a child
## of the level, positioned at the Player's death location.

const L9_SCENE: PackedScene = preload("res://levels/scenes/l9_timed_laser.tscn")
const SPAWN_POSITION := Vector2(540, 450)
const LASER_POSITION := Vector2(540, 1050)

func _count_bursts(level: Node) -> int:
	var count := 0
	for child in level.get_children():
		if child is DeathBurst:
			count += 1
	return count

func test_hazard_death_spawns_exactly_one_death_burst_at_death_position() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := L9_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var player: CharacterBody2D = level.get("_player")
	player.global_position = LASER_POSITION # stand in the beam's path.

	for i in range(230): # into ACTIVE; the laser kills them in place.
		await tree.physics_frame
		if _count_bursts(level) > 0:
			break

	var burst_count: bool = _count_bursts(level) == 1
	var burst_positioned_at_death_spot: bool = false
	for child in level.get_children():
		if child is DeathBurst:
			burst_positioned_at_death_spot = child.global_position.distance_to(LASER_POSITION) < 1.0

	level.queue_free()
	await tree.physics_frame
	return burst_count and burst_positioned_at_death_spot
