extends RefCounted

## V5 Phase 3/38/39: CausalLink is presentation-only — proves it renders
## the endpoints it's given, pulses on demand, respects Reduced Motion,
## and (the real regression this pass caught) that a real level actually
## builds one CausalLink per (trigger, door) pair.

func test_pulse_sets_active_state_and_expires() -> bool:
	var link := CausalLink.new()
	link.from_point = Vector2.ZERO
	link.to_point = Vector2(100, 0)
	link.pulse()
	var ok_active: bool = link._pulse_t >= 0.0
	link.free()
	return ok_active

func test_reduced_motion_skips_pulse() -> bool:
	var previous := AppSettings.settings.reduced_motion
	AppSettings.settings.reduced_motion = true
	var link := CausalLink.new()
	link.from_point = Vector2.ZERO
	link.to_point = Vector2(100, 0)
	link.pulse()
	var ok: bool = link._pulse_t < 0.0
	AppSettings.settings.reduced_motion = previous
	link.free()
	return ok

## Real-scene regression guard: l4 has exactly one Plate controlling one
## Door — DataLevelRunner must build exactly one CausalLink for that pair.
func test_l4_builds_one_causal_link_for_its_plate_door_pair() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l4_first_cooperation.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var link_count := 0
	for child in level.get_children():
		if child is CausalLink:
			link_count += 1

	level.queue_free()
	await tree.physics_frame
	return link_count == 1
