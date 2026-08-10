extends RefCounted

## DeathBurst is pure presentation: proves it actually frees itself after
## its short duration (no leaked nodes piling up over repeated deaths) and
## never errors mid-animation.

func test_frees_itself_after_its_duration() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var burst := DeathBurst.new()
	burst.global_position = Vector2(100, 100)
	tree.root.add_child(burst)
	await tree.physics_frame

	var still_alive_mid_animation: bool = is_instance_valid(burst)

	# DeathBurst.DURATION is 0.25s; wait comfortably past it.
	await tree.create_timer(0.4).timeout
	await tree.physics_frame

	var freed_itself: bool = not is_instance_valid(burst)
	return still_alive_mid_animation and freed_itself
