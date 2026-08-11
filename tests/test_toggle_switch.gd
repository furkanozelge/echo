extends RefCounted

## ToggleSwitch: flips once on first entry and STAYS flipped regardless of
## further entries/exits — the actual contract that distinguishes it from
## PressurePlate (continued occupancy is irrelevant after the flip).

func test_flips_on_first_entry() -> bool:
	var toggle := ToggleSwitch.new()
	toggle._on_entered(null)
	var ok := toggle.is_active
	toggle.free()
	return ok

func test_stays_active_after_repeated_entries() -> bool:
	var toggle := ToggleSwitch.new()
	toggle._on_entered(null)
	toggle._on_entered(null)
	toggle._on_entered(null)
	var ok := toggle.is_active
	toggle.free()
	return ok

func test_second_entry_does_not_re_emit_activated() -> bool:
	var toggle := ToggleSwitch.new()
	var events := []
	toggle.activated.connect(func() -> void: events.append("on"))
	toggle._on_entered(null)
	toggle._on_entered(null)
	var ok := events == ["on"]
	toggle.free()
	return ok

func test_force_reset_flips_back_and_emits_deactivated() -> bool:
	var toggle := ToggleSwitch.new()
	toggle._on_entered(null)
	var events := []
	toggle.deactivated.connect(func() -> void: events.append("off"))
	toggle.force_reset()
	var ok := not toggle.is_active and events == ["off"]
	toggle.free()
	return ok

func test_force_reset_is_noop_when_already_inactive() -> bool:
	var toggle := ToggleSwitch.new()
	var events := []
	toggle.deactivated.connect(func() -> void: events.append("off"))
	toggle.force_reset()
	var ok := not toggle.is_active and events.is_empty()
	toggle.free()
	return ok

## Echo (Area2D) and Player (CharacterBody2D/body) both arrive through the
## same handler — either must be able to flip it.
func test_echo_arrival_flips_it_same_as_player() -> bool:
	var toggle := ToggleSwitch.new()
	var stand_in_echo := Area2D.new() # stands in for an EchoPlayback overlap.
	toggle._on_entered(stand_in_echo)
	var ok := toggle.is_active
	toggle.free()
	stand_in_echo.free()
	return ok
