extends RefCounted

## V5 Phase 7: a wrong-actor touch must never silently do nothing —
## direct human feedback called this out as feeling "arbitrary or
## broken." Proves the rejection path runs (no crash, no activation) and
## sets an observable rejection state, for both PressurePlate and
## TimedSensorGate.

func test_plate_player_only_rejects_echo_without_activating() -> bool:
	var plate := PressurePlate.new()
	plate.actor_filter = PressurePlate.ActorFilter.PLAYER_ONLY
	var echo_stub := Area2D.new() # echo arrives via area_entered.
	plate._on_area_entered(echo_stub)
	var ok: bool = not plate.is_active and plate._rejection_t >= 0.0
	plate.free()
	echo_stub.free()
	return ok

func test_plate_echo_only_rejects_player_without_activating() -> bool:
	var plate := PressurePlate.new()
	plate.actor_filter = PressurePlate.ActorFilter.ECHO_ONLY
	var player_stub := Node2D.new() # player arrives via body_entered.
	plate._on_body_entered(player_stub)
	var ok: bool = not plate.is_active and plate._rejection_t >= 0.0
	plate.free()
	player_stub.free()
	return ok

func test_plate_any_filter_never_rejects() -> bool:
	var plate := PressurePlate.new()
	plate.actor_filter = PressurePlate.ActorFilter.ANY
	var player_stub := Node2D.new()
	plate._on_body_entered(player_stub)
	var ok: bool = plate.is_active and plate._rejection_t < 0.0
	plate.free()
	player_stub.free()
	return ok

func test_sensor_echo_only_rejects_player_crossing() -> bool:
	var sensor := TimedSensorGate.new()
	sensor.actor_filter = TimedSensorGate.ActorFilter.ECHO_ONLY
	var player_stub := CharacterBody2D.new()
	sensor._on_crossed(player_stub)
	var ok: bool = sensor._trigger_tick == -1 and sensor._rejection_t >= 0.0
	sensor.free()
	player_stub.free()
	return ok

func test_sensor_player_only_rejects_echo_crossing() -> bool:
	var sensor := TimedSensorGate.new()
	sensor.actor_filter = TimedSensorGate.ActorFilter.PLAYER_ONLY
	var echo_stub := Area2D.new()
	sensor._on_crossed(echo_stub)
	var ok: bool = sensor._trigger_tick == -1 and sensor._rejection_t >= 0.0
	sensor.free()
	echo_stub.free()
	return ok
