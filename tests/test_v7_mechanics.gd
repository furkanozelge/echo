extends RefCounted

## V7 new-mechanic unit tests (§40): isolated state, reset behaviour, loop-commit
## behaviour, and the specific edge cases that were actually WRONG during
## development. Every test below that names a bug is guarding a real one the
## campaign verifier caught — they exist so those failures cannot come back
## silently.
##
## Deterministic by construction: nothing here reads wall-clock time or frame
## count. Tick-driven mechanics are advanced by calling set_tick() directly,
## which is exactly how LevelRunner drives them.

const RELAY_SCENE: PackedScene = preload("res://interactions/signal_relay.tscn")
const BEACON_SCENE: PackedScene = preload("res://interactions/temporal_beacon.tscn")
const RESONANCE_SCENE: PackedScene = preload("res://interactions/resonance_plate.tscn")
const FLOW_SCENE: PackedScene = preload("res://interactions/flow_strip.tscn")
const TELEPORT_SCENE: PackedScene = preload("res://interactions/teleport_pad.tscn")

func _relay(mode: SignalRelay.Mode, param: int, sources: int = 1) -> SignalRelay:
	var relay: SignalRelay = RELAY_SCENE.instantiate()
	relay.mode = mode
	relay.param_ticks = param
	relay.configure_source_count(sources)
	return relay

# --- Delay Relay -------------------------------------------------------------

func test_delay_relay_output_follows_its_source_after_the_lag() -> bool:
	var relay := _relay(SignalRelay.Mode.DELAY, 60)
	relay.set_tick(0)
	relay.set_source_active(0, true)
	relay.set_tick(59)
	var still_quiet: bool = not relay.is_active
	relay.set_tick(60)
	var fired: bool = relay.is_active
	relay.free()
	return still_quiet and fired

## The bug this guards: a Delay Relay MIRRORS its source, so tapping a Plate
## produces a window as short as the tap. Four campaign levels were authored
## against the wrong mental model ("press starts a fixed window") before the
## verifier caught it.
func test_delay_relay_window_is_as_long_as_the_source_was_held() -> bool:
	var relay := _relay(SignalRelay.Mode.DELAY, 50)
	relay.set_tick(0)
	relay.set_source_active(0, true)
	relay.set_tick(10)
	relay.set_source_active(0, false) # held for 10 ticks only.
	relay.set_tick(50)
	var opened: bool = relay.is_active
	relay.set_tick(60)
	var closed_again: bool = not relay.is_active # 10 ticks later, mirroring the hold.
	relay.free()
	return opened and closed_again

# --- Pulse Relay -------------------------------------------------------------

func test_pulse_relay_fires_a_fixed_budget_regardless_of_hold() -> bool:
	var relay := _relay(SignalRelay.Mode.PULSE, 40)
	relay.set_tick(0)
	relay.set_source_active(0, true)
	var fired: bool = relay.is_active
	relay.set_tick(20) # source still held.
	var still_on: bool = relay.is_active
	relay.set_tick(40)
	var expired: bool = not relay.is_active # holding bought nothing extra.
	relay.free()
	return fired and still_on and expired

# --- XOR gate ----------------------------------------------------------------

func test_xor_gate_is_active_for_exactly_one_input() -> bool:
	var relay := _relay(SignalRelay.Mode.XOR, 0, 2)
	relay.set_source_active(0, true)
	var one: bool = relay.is_active
	relay.set_source_active(1, true)
	var both: bool = not relay.is_active # over-helping closes it.
	relay.set_source_active(0, false)
	var other: bool = relay.is_active
	relay.free()
	return one and both and other

# --- Counter node ------------------------------------------------------------

func test_counter_latches_at_its_required_pulse_count() -> bool:
	var relay := _relay(SignalRelay.Mode.COUNT, 3)
	for i in 3:
		relay.set_source_active(0, true)
		relay.set_source_active(0, false)
	var latched: bool = relay.is_active
	var counted: bool = relay.count_so_far() == 3
	relay.free()
	return latched and counted

func test_counter_ignores_a_held_source_as_a_single_pulse() -> bool:
	var relay := _relay(SignalRelay.Mode.COUNT, 3)
	relay.set_source_active(0, true)
	for i in 100:
		relay.set_tick(i) # held down for a long time.
	var not_latched: bool = not relay.is_active and relay.count_so_far() == 1
	relay.free()
	return not_latched

## The bug this guards: a Sensor fires at most once per loop, so a Counter that
## cleared at every loop boundary could never pass one no matter how many Echoes
## crossed. `persistent` is what makes it a count of SELVES.
func test_persistent_counter_survives_the_loop_boundary() -> bool:
	var relay := _relay(SignalRelay.Mode.COUNT, 2)
	relay.persistent = true
	relay.set_source_active(0, true)
	relay.set_source_active(0, false)
	relay.force_reset() # loop boundary.
	var kept: bool = relay.count_so_far() == 1
	relay.set_source_active(0, true)
	var latched: bool = relay.is_active
	relay.free()
	return kept and latched

func test_non_persistent_counter_clears_at_the_loop_boundary() -> bool:
	var relay := _relay(SignalRelay.Mode.COUNT, 2)
	relay.set_source_active(0, true)
	relay.set_source_active(0, false)
	relay.force_reset()
	var cleared: bool = relay.count_so_far() == 0 and not relay.is_active
	relay.free()
	return cleared

# --- Memory Latch ------------------------------------------------------------

func test_memory_latch_holds_after_its_source_releases() -> bool:
	var relay := _relay(SignalRelay.Mode.LATCH, 0)
	relay.set_source_active(0, true)
	relay.set_source_active(0, false)
	var held: bool = relay.is_active
	relay.free()
	return held

func test_memory_latch_is_cleared_by_its_reset_source() -> bool:
	var relay := _relay(SignalRelay.Mode.LATCH, 0)
	relay.set_source_active(0, true)
	relay.set_reset_source_active(true)
	var cleared: bool = not relay.is_active
	relay.free()
	return cleared

# --- Temporal Beacon ---------------------------------------------------------

func test_beacon_phase_is_a_pure_function_of_the_tick() -> bool:
	var beacon: TemporalBeacon = BEACON_SCENE.instantiate()
	beacon.period_ticks = 100
	beacon.pulse_ticks = 40
	beacon.set_tick(0)
	var on_at_zero: bool = beacon.is_active
	beacon.set_tick(39)
	var still_on: bool = beacon.is_active
	beacon.set_tick(40)
	var off: bool = not beacon.is_active
	beacon.set_tick(100)
	var on_again: bool = beacon.is_active
	beacon.free()
	return on_at_zero and still_on and off and on_again

## Determinism: the same tick must always give the same state, so a committed
## Echo recorded against a beat still lines up with that beat on replay.
func test_beacon_repeats_identically_across_loop_boundaries() -> bool:
	var beacon: TemporalBeacon = BEACON_SCENE.instantiate()
	beacon.period_ticks = 90
	beacon.pulse_ticks = 30
	var first_loop: Array[bool] = []
	for tick in 90:
		beacon.set_tick(tick)
		first_loop.append(beacon.is_active)
	beacon.force_reset() # loop boundary; LoopClock returns the tick to 0.
	var matches := true
	for tick in 90:
		beacon.set_tick(tick)
		if beacon.is_active != first_loop[tick]:
			matches = false
			break
	beacon.free()
	return matches

func test_beacon_phase_offset_shifts_the_beat() -> bool:
	var beacon: TemporalBeacon = BEACON_SCENE.instantiate()
	beacon.period_ticks = 100
	beacon.pulse_ticks = 40
	beacon.phase_offset_ticks = 50
	beacon.set_tick(0)
	var quiet_at_zero: bool = not beacon.is_active
	beacon.set_tick(50)
	var pulsing_at_fifty: bool = beacon.is_active
	beacon.free()
	return quiet_at_zero and pulsing_at_fifty

# --- Resonance Plate ---------------------------------------------------------

func _resonance(required: int) -> ResonancePlate:
	var plate: ResonancePlate = RESONANCE_SCENE.instantiate()
	plate.required_actors = required
	return plate

func test_resonance_needs_every_required_actor_at_once() -> bool:
	var plate := _resonance(2)
	plate.call("_change", 1, true) # Player arrives.
	var one_is_not_enough: bool = not plate.is_active
	plate.call("_change", 1, false) # an Echo joins.
	var two_resolves: bool = plate.is_active
	plate.free()
	return one_is_not_enough and two_resolves

## The rule the whole of Chapter 8 is built around: resonance is HELD occupancy,
## not a latched event, so it drops the instant anyone leaves. Eleven levels were
## authored against the wrong assumption before verification caught it.
func test_resonance_drops_the_moment_an_actor_leaves() -> bool:
	var plate := _resonance(2)
	plate.call("_change", 1, true)
	plate.call("_change", 1, false)
	var resolved: bool = plate.is_active
	plate.call("_change", -1, true) # the Player walks off to use the Door.
	var dropped: bool = not plate.is_active
	plate.free()
	return resolved and dropped

func test_resonance_clears_its_occupancy_at_the_loop_boundary() -> bool:
	var plate := _resonance(2)
	plate.call("_change", 1, true)
	plate.call("_change", 1, false)
	plate.force_reset()
	var cleared: bool = not plate.is_active and plate.actor_count() == 0
	plate.free()
	return cleared

# --- Flow Strip --------------------------------------------------------------

func test_flow_strip_push_is_its_direction_times_its_strength() -> bool:
	var strip: FlowStrip = FLOW_SCENE.instantiate()
	strip.push_direction = Vector2(0, 3) # deliberately un-normalised.
	strip.strength = 200.0
	var push := strip.push_velocity()
	var ok: bool = push.is_equal_approx(Vector2(0, 200))
	strip.free()
	return ok

## The bug this guards: PlayerController used to resolve a second, zero-input
## movement while a dev driver owned the tick, applying every strip's push
## twice — the scripted Player crawled through a current the real one walks.
func test_player_movement_is_owned_by_the_driver_when_input_is_disabled() -> bool:
	var player: CharacterBody2D = preload("res://player/player.tscn").instantiate()
	var scene_tree: SceneTree = Engine.get_main_loop()
	scene_tree.root.add_child(player)
	player.global_position = Vector2(500, 500)
	player.set_input_enabled(false)
	await scene_tree.physics_frame
	var unmoved: bool = player.global_position.is_equal_approx(Vector2(500, 500))
	player.queue_free()
	await scene_tree.physics_frame
	return unmoved

# --- Teleport Pad ------------------------------------------------------------

func test_teleport_pad_moves_the_player_and_then_goes_on_cooldown() -> bool:
	var pad: TeleportPad = TELEPORT_SCENE.instantiate()
	pad.target_position = Vector2(900, 900)
	pad.cooldown_ticks = 30
	var scene_tree: SceneTree = Engine.get_main_loop()
	scene_tree.root.add_child(pad)
	var player: CharacterBody2D = preload("res://player/player.tscn").instantiate()
	scene_tree.root.add_child(player)
	player.set_input_enabled(false)
	player.global_position = Vector2(100, 100)

	pad.set_tick(0)
	pad.call("_on_body_entered", player)
	var jumped: bool = player.global_position.is_equal_approx(Vector2(900, 900))
	var on_cooldown: bool = not pad.is_ready()
	pad.set_tick(30)
	var ready_again: bool = pad.is_ready()

	player.queue_free()
	pad.queue_free()
	await scene_tree.physics_frame
	return jumped and on_cooldown and ready_again

func test_teleport_pad_ignores_an_echo() -> bool:
	var pad: TeleportPad = TELEPORT_SCENE.instantiate()
	pad.target_position = Vector2(900, 900)
	var echo: EchoPlayback = preload("res://timeline/echo_playback.tscn").instantiate()
	var scene_tree: SceneTree = Engine.get_main_loop()
	scene_tree.root.add_child(pad)
	scene_tree.root.add_child(echo)
	echo.position = Vector2(100, 100)
	pad.set_tick(0)
	pad.call("_on_body_entered", echo) # an Echo is an Area2D, never a body — must be refused.
	var untouched: bool = echo.position.is_equal_approx(Vector2(100, 100)) and pad.is_ready()
	echo.queue_free()
	pad.queue_free()
	await scene_tree.physics_frame
	return untouched

# --- Direction Sensor --------------------------------------------------------

## The bug this guards: the direction test read `velocity`, which is an
## intention rather than a fact and is overwritten before area signals fire.
## Both actors now answer from DISPLACEMENT over the last tick.
func test_echo_reports_its_travel_direction_from_its_recording() -> bool:
	var echo: EchoPlayback = preload("res://timeline/echo_playback.tscn").instantiate()
	echo.set_recording(PackedVector2Array([
		Vector2(100, 100), Vector2(100, 140), Vector2(100, 180),
	]))
	echo.set_tick(2)
	var travel := echo.travel_direction()
	var ok: bool = travel.y > 0.0 and is_zero_approx(travel.x)
	echo.free()
	return ok

func test_direction_sensor_refuses_a_crossing_against_its_arrow() -> bool:
	var gate: TimedSensorGate = preload("res://hazards/timed_sensor_gate.tscn").instantiate()
	gate.required_direction = Vector2.DOWN
	var scene_tree: SceneTree = Engine.get_main_loop()
	scene_tree.root.add_child(gate)

	var echo: EchoPlayback = preload("res://timeline/echo_playback.tscn").instantiate()
	scene_tree.root.add_child(echo)
	# A recording travelling UP through the line.
	echo.set_recording(PackedVector2Array([
		Vector2(100, 200), Vector2(100, 160), Vector2(100, 120),
	]))
	echo.set_tick(2)
	gate.call("_on_crossed", echo)
	var refused: bool = gate.get("_trigger_tick") < 0

	# The same actor, travelling the way the arrow demands.
	echo.set_recording(PackedVector2Array([
		Vector2(100, 120), Vector2(100, 160), Vector2(100, 200),
	]))
	echo.set_tick(2)
	gate.call("_on_crossed", echo)
	var accepted: bool = gate.get("_trigger_tick") >= 0

	echo.queue_free()
	gate.queue_free()
	await scene_tree.physics_frame
	return refused and accepted

func test_sensor_without_a_required_direction_accepts_any_crossing() -> bool:
	var gate: TimedSensorGate = preload("res://hazards/timed_sensor_gate.tscn").instantiate()
	var scene_tree: SceneTree = Engine.get_main_loop()
	scene_tree.root.add_child(gate)
	var echo: EchoPlayback = preload("res://timeline/echo_playback.tscn").instantiate()
	scene_tree.root.add_child(echo)
	echo.set_recording(PackedVector2Array([Vector2(100, 200), Vector2(100, 160)]))
	echo.set_tick(1)
	gate.call("_on_crossed", echo)
	var accepted: bool = gate.get("_trigger_tick") >= 0
	echo.queue_free()
	gate.queue_free()
	await scene_tree.physics_frame
	return accepted
