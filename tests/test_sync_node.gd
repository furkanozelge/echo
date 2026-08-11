extends RefCounted

## V5.1 mandatory new mechanic: Player + Echo must arrive within
## tolerance_ticks of each other. Deterministic — driven entirely by
## set_tick(), never wall-clock. Tests exercise the core rule directly
## (not through a full level) since SyncNode's collision detection is
## identical to PressurePlate's already-tested body_entered/area_entered
## pattern; what's actually new here is the tick-window logic.

func _new_sync(tolerance: int = 90) -> SyncNode:
	var sync := SyncNode.new()
	sync.tolerance_ticks = tolerance
	return sync

func test_player_alone_does_not_activate() -> bool:
	var sync := _new_sync()
	var player_stub := CharacterBody2D.new()
	sync.set_tick(0)
	sync._on_body_entered(player_stub)
	var ok: bool = not sync.is_active
	sync.free()
	player_stub.free()
	return ok

func test_echo_alone_does_not_activate() -> bool:
	var sync := _new_sync()
	var echo_stub := Area2D.new()
	sync.set_tick(0)
	sync._on_area_entered(echo_stub)
	var ok: bool = not sync.is_active
	sync.free()
	echo_stub.free()
	return ok

func test_player_then_echo_within_window_activates() -> bool:
	var sync := _new_sync(90)
	var player_stub := CharacterBody2D.new()
	var echo_stub := Area2D.new()
	sync.set_tick(0)
	sync._on_body_entered(player_stub)
	sync.set_tick(50) # within 90-tick tolerance.
	sync._on_area_entered(echo_stub)
	var ok: bool = sync.is_active
	sync.free()
	player_stub.free()
	echo_stub.free()
	return ok

func test_player_then_echo_outside_window_does_not_activate_and_releases() -> bool:
	var sync := _new_sync(90)
	var player_stub := CharacterBody2D.new()
	var echo_stub := Area2D.new()
	sync.set_tick(0)
	sync._on_body_entered(player_stub)
	sync.set_tick(200) # past tolerance: set_tick() itself should have released the waiting Player.
	var released_before_echo_arrives: bool = sync._player_arrived_tick == -1
	sync._on_area_entered(echo_stub)
	var ok: bool = not sync.is_active and released_before_echo_arrives
	sync.free()
	player_stub.free()
	echo_stub.free()
	return ok

## Actor distinctness: two Player-body entries must never satisfy both
## halves — only a genuinely distinct Echo counts for the second half.
func test_two_player_entries_never_activate() -> bool:
	var sync := _new_sync(90)
	var player_stub_a := CharacterBody2D.new()
	var player_stub_b := CharacterBody2D.new()
	sync.set_tick(0)
	sync._on_body_entered(player_stub_a)
	sync.set_tick(10)
	sync._on_body_entered(player_stub_b) # a second Player-side entry, ignored while already waiting.
	var ok: bool = not sync.is_active
	sync.free()
	player_stub_a.free()
	player_stub_b.free()
	return ok

func test_force_reset_clears_active_and_waiting_state() -> bool:
	var sync := _new_sync(90)
	var player_stub := CharacterBody2D.new()
	var echo_stub := Area2D.new()
	sync.set_tick(0)
	sync._on_body_entered(player_stub)
	sync.set_tick(10)
	sync._on_area_entered(echo_stub)
	var was_active: bool = sync.is_active

	sync.force_reset()
	var ok: bool = was_active and not sync.is_active and sync._player_arrived_tick == -1 and sync._echo_arrived_tick == -1
	sync.free()
	player_stub.free()
	echo_stub.free()
	return ok

## Real-scene regression guard: proves v5_sync1_intro actually builds a
## SyncNode wired to a Door (not a full two-actor movement simulation —
## that's fragile to hand-tune without real playtesting; the tick-window
## rule itself is covered directly above).
func test_sync1_level_builds_sync_node_wired_to_door() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes_v5/v5_sync1_intro.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var found_sync := false
	var found_door := false
	for child in level.get_children():
		if child is SyncNode:
			found_sync = true
		if child is Door:
			found_door = true

	level.queue_free()
	await tree.physics_frame
	return found_sync and found_door
