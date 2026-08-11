extends RefCounted

## V5.1 new mechanic: TemporalRouter forwards a wrapped source's live
## activated/deactivated state to whichever of two branches is currently
## selected. Selection is live player-set state (never memory across a
## loop boundary) — see docs/BACKLOG.md's Temporal Router re-evaluation.
##
## NOTE: assertions below capture flags in a single-element Array, not a
## bare local bool. GDScript lambdas capture outer local PRIMITIVES by
## value (a snapshot at closure-creation time) — reassigning a captured
## bool/int from inside the lambda never propagates to the caller's
## variable, silently. Arrays/Dictionaries are reference types, so
## `.append()`/index-assignment on a captured one DOES propagate. Found
## live via a false failure/false pass pair in this exact file — a real,
## non-obvious GDScript gotcha, not a TemporalRouter bug.

func _new_router() -> TemporalRouter:
	return TemporalRouter.new()

func test_starts_on_branch_a() -> bool:
	var router := _new_router()
	var ok: bool = router.branch_a_selected
	router.free()
	return ok

func test_source_active_forwards_to_branch_a_by_default() -> bool:
	var router := _new_router()
	var fired: Array[String] = []
	router.branch_a_activated.connect(func() -> void: fired.append("a"))
	router.branch_b_activated.connect(func() -> void: fired.append("b"))
	router.on_source_changed(true)
	var ok: bool = fired == ["a"]
	router.free()
	return ok

func test_flip_with_inactive_source_only_changes_selection() -> bool:
	var router := _new_router()
	var fired: Array[String] = []
	router.branch_a_activated.connect(func() -> void: fired.append("a_on"))
	router.branch_a_deactivated.connect(func() -> void: fired.append("a_off"))
	router.branch_b_activated.connect(func() -> void: fired.append("b_on"))
	router.branch_b_deactivated.connect(func() -> void: fired.append("b_off"))
	router._flip()
	var ok: bool = not router.branch_a_selected and fired.is_empty()
	router.free()
	return ok

## The key "live reroute" rule: if the source is active when the player
## flips the switch, the old branch must close before the new branch
## opens — a signal in flight follows the switch instantly rather than
## briefly satisfying both branches' Doors at once.
func test_flip_with_active_source_closes_old_opens_new_in_order() -> bool:
	var router := _new_router()
	var events: Array[String] = []
	router.branch_a_activated.connect(func() -> void: events.append("a_on"))
	router.branch_a_deactivated.connect(func() -> void: events.append("a_off"))
	router.branch_b_activated.connect(func() -> void: events.append("b_on"))
	router.branch_b_deactivated.connect(func() -> void: events.append("b_off"))
	router.on_source_changed(true) # a_on (branch A selected by default).
	router._flip()
	var ok: bool = events == ["a_on", "a_off", "b_on"]
	router.free()
	return ok

func test_force_reset_restores_branch_a_and_clears_source_active() -> bool:
	var router := _new_router()
	router.on_source_changed(true)
	router._flip() # now on branch B, source active.
	router.force_reset()
	var ok: bool = router.branch_a_selected and not router._source_active
	router.free()
	return ok

## Structural check that a real level wires a Router to a Plate source and
## two branch Doors correctly — not a full physics-driven playtest (same
## simplification SyncNode's real-level test uses).
func test_router1_level_builds_router_wired_to_both_branch_doors() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes_v5/v5_router1_intro.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var router: TemporalRouter = null
	for child in level.get_children():
		if child is TemporalRouter:
			router = child
	var doors: Array[Door] = []
	for child in level.get_children():
		if child is Door:
			doors.append(child)

	var ok: bool = router != null and doors.size() == 2

	level.queue_free()
	await tree.physics_frame
	return ok

## V5.1: Router can also wrap a Sensor (event-time delayed source) instead
## of a Plate (live-held source) — a genuinely different temporal thought.
## Structural check only, same simplification as the Plate-sourced test.
func test_router2_level_builds_router_wired_to_sensor_source() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes_v5/v5_router2_sensor_source.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var router: TemporalRouter = null
	for child in level.get_children():
		if child is TemporalRouter:
			router = child
	var sensor: TimedSensorGate = null
	for child in level.get_children():
		if child is TimedSensorGate:
			sensor = child
	var doors: Array[Door] = []
	for child in level.get_children():
		if child is Door:
			doors.append(child)

	var ok: bool = router != null and sensor != null and doors.size() == 1

	level.queue_free()
	await tree.physics_frame
	return ok

## The sensor's gate_opened/gate_closed must actually drive the router
## exactly like a Plate's activated/deactivated would, through the real
## DataLevelRunner wiring (not just the unit-level on_source_changed
## calls above) — this is the part that could silently no-op if the
## signal names or bind order were wrong.
##
## v5_router2's actual solution requires flipping the router to branch B
## BEFORE the sensor's delayed gate opens (branch A intentionally routes
## nowhere) — the test drives that same sequence, not just the sensor
## signal in isolation.
func test_router2_sensor_gate_open_routes_to_branch_b_door() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes_v5/v5_router2_sensor_source.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var router: TemporalRouter = null
	for child in level.get_children():
		if child is TemporalRouter:
			router = child
	var sensor: TimedSensorGate = null
	for child in level.get_children():
		if child is TimedSensorGate:
			sensor = child
	var door: Door = null
	for child in level.get_children():
		if child is Door:
			door = child

	var door_closed_before: bool = not door.is_open
	router._flip() # branch A (default, routes nowhere) -> branch B (the door).
	sensor.gate_opened.emit()
	await tree.physics_frame
	var door_open_after: bool = door.is_open

	level.queue_free()
	await tree.physics_frame
	return door_closed_before and door_open_after
