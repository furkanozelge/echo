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

## actor_filter (M8's one new primitive): the Player arriving must never
## activate an ECHO_ONLY plate, and an Echo arriving must never activate a
## PLAYER_ONLY plate — deterministic and independent of arrival order.

func test_echo_only_plate_ignores_player() -> bool:
	var plate := PressurePlate.new()
	plate.actor_filter = PressurePlate.ActorFilter.ECHO_ONLY
	plate._on_body_entered(null)
	var ignored_player := not plate.is_active
	plate._on_area_entered(null)
	var activated_by_echo := plate.is_active
	plate.free()
	return ignored_player and activated_by_echo

func test_player_only_plate_ignores_echo() -> bool:
	var plate := PressurePlate.new()
	plate.actor_filter = PressurePlate.ActorFilter.PLAYER_ONLY
	plate._on_area_entered(null)
	var ignored_echo := not plate.is_active
	plate._on_body_entered(null)
	var activated_by_player := plate.is_active
	plate.free()
	return ignored_echo and activated_by_player

func test_echo_only_plate_unaffected_by_player_exit_events() -> bool:
	var plate := PressurePlate.new()
	plate.actor_filter = PressurePlate.ActorFilter.ECHO_ONLY
	plate._on_area_entered(null) # Echo holds it.
	plate._on_body_entered(null) # ignored (Player).
	plate._on_body_exited(null) # ignored (Player) — must not drop the Echo's occupancy.
	var ok := plate.is_active and plate._occupant_count == 1
	plate.free()
	return ok

func test_force_reset_clears_filtered_plate_same_as_any() -> bool:
	var plate := PressurePlate.new()
	plate.actor_filter = PressurePlate.ActorFilter.ECHO_ONLY
	plate._on_area_entered(null)
	plate.force_reset()
	var ok := not plate.is_active and plate._occupant_count == 0
	plate.free()
	return ok
