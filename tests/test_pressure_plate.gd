extends RefCounted

## Exercises PressurePlate's occupancy bookkeeping directly (bypassing real
## physics overlap, which the headless SceneTree script runner can't easily
## simulate) — these are the same handlers Area2D signals call.

func test_activates_on_first_body_occupant() -> bool:
	var plate := PressurePlate.new()
	plate._on_body_entered(null)
	var ok := plate.is_active
	plate.free()
	return ok

func test_activates_on_echo_area_occupant() -> bool:
	var plate := PressurePlate.new()
	plate._on_area_entered(null)
	var ok := plate.is_active
	plate.free()
	return ok

func test_stays_active_while_any_occupant_remains() -> bool:
	var plate := PressurePlate.new()
	plate._on_body_entered(null) # Player steps on
	plate._on_area_entered(null) # Echo also on it
	plate._on_body_exited(null) # Player leaves
	var ok := plate.is_active # Echo still there
	plate.free()
	return ok

func test_deactivates_when_last_occupant_leaves() -> bool:
	var plate := PressurePlate.new()
	plate._on_body_entered(null)
	plate._on_body_exited(null)
	var ok := not plate.is_active
	plate.free()
	return ok

func test_occupant_count_never_goes_negative() -> bool:
	var plate := PressurePlate.new()
	plate._on_body_exited(null) # exit without a matching entry
	plate._on_body_entered(null)
	plate._on_body_exited(null)
	var ok := not plate.is_active and plate._occupant_count == 0
	plate.free()
	return ok

func test_force_reset_clears_stale_occupancy_and_deactivates() -> bool:
	var plate := PressurePlate.new()
	var deactivated_fired := []
	plate.deactivated.connect(func() -> void: deactivated_fired.append(true))
	plate._on_body_entered(null)
	plate._on_area_entered(null) # two occupants "on" it
	plate.force_reset() # loop-boundary reset must not require matching exits first
	var ok := not plate.is_active and plate._occupant_count == 0 and deactivated_fired.size() == 1
	plate.free()
	return ok

func test_force_reset_is_noop_when_already_inactive() -> bool:
	var plate := PressurePlate.new()
	var events := []
	plate.deactivated.connect(func() -> void: events.append(true))
	plate.force_reset()
	var ok := not plate.is_active and events.is_empty()
	plate.free()
	return ok

func test_signals_fire_exactly_on_state_transitions() -> bool:
	var plate := PressurePlate.new()
	var events := []
	plate.activated.connect(func() -> void: events.append("on"))
	plate.deactivated.connect(func() -> void: events.append("off"))
	plate._on_body_entered(null) # -> active
	plate._on_area_entered(null) # already active, no new signal
	plate._on_body_exited(null) # still active (area occupant remains)
	plate._on_area_exited(null) # -> inactive
	var ok := events == ["on", "off"]
	plate.free()
	return ok
