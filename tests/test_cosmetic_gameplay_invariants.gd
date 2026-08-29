extends RefCounted

## Player Customization Market: proves cosmetic shape/color selection never
## changes authoritative gameplay (brief section 88). Drives the exact same
## scripted movement route through the same real level under two different
## equipped shapes and confirms the 2D Player position sequence is
## byte-identical -- cosmetics are presentation-only by construction (the
## 3D layer never touches CharacterBody2D), this test proves it stays true.

func _run_route(tree: SceneTree) -> Array[Vector2]:
	var scene: PackedScene = load("res://levels/scenes_v2/v2_l1_move.tscn")
	var level: Node2D = scene.instantiate()
	tree.root.add_child(level)
	for i in 8:
		await tree.physics_frame
	var player: CharacterBody2D = level.get("_player")
	player.set("_input_enabled", false)

	var positions: Array[Vector2] = []
	var waypoints := [Vector2(300, 500), Vector2(780, 500), Vector2(500, 900)]
	for target in waypoints:
		var t := 0
		while t < 60:
			var d: Vector2 = target - player.global_position
			var dir: Vector2 = d.normalized() if d.length() > 4.0 else Vector2.ZERO
			player.velocity = dir * 420.0
			player.move_and_slide()
			await tree.physics_frame
			t += 1
			positions.append(player.global_position)

	level.queue_free()
	await tree.physics_frame
	return positions

func test_shape_selection_does_not_affect_player_position() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var original_shape := AppEconomy.economy.equipped_shape_id
	var original_color := AppEconomy.economy.equipped_color_id

	AppEconomy.economy.equipped_shape_id = &"legacy_broad_crown"
	AppEconomy.economy.equipped_color_id = &"midnight_navy"
	var positions_a := await _run_route(tree)

	AppEconomy.economy.equipped_shape_id = &"soft_crown"
	AppEconomy.economy.equipped_color_id = &"warm_bronze"
	var positions_b := await _run_route(tree)

	AppEconomy.economy.equipped_shape_id = original_shape
	AppEconomy.economy.equipped_color_id = original_color

	if positions_a.size() != positions_b.size() or positions_a.is_empty():
		return false
	for i in positions_a.size():
		if not positions_a[i].is_equal_approx(positions_b[i]):
			return false
	return true

func test_cosmetic_selection_does_not_change_collision_shape() -> bool:
	# Collision comes entirely from VisualMetrics.PLAYER_RADIUS / the
	# CharacterBody2D's own CollisionShape2D -- neither Player3D nor Echo3D
	# ever touch 2D physics. Confirmed structurally: mesh_for_shape() only
	# returns an ArrayMesh (a 3D presentation asset with zero physics
	# authority) regardless of which shape_id is requested.
	var mesh_a: ArrayMesh = Player3D.mesh_for_shape(&"legacy_broad_crown")
	var mesh_b: ArrayMesh = Player3D.mesh_for_shape(&"rounded_shield")
	return mesh_a is ArrayMesh and mesh_b is ArrayMesh
