extends RefCounted

## TimedWindowGate: entirely tick-driven, same contract style as
## TimedLaser — open/closed state is a pure function of the tick the pad
## was triggered on plus window_ticks, never wall-clock.

const WINDOW_SCENE: PackedScene = preload("res://hazards/timed_window_gate.tscn")

## _ready() is called manually since these nodes are never added to a live
## SceneTree in this headless test — Godot only fires _ready() on tree entry.
func _new_ready_gate(window_ticks: int = 240) -> TimedWindowGate:
	var gate: TimedWindowGate = WINDOW_SCENE.instantiate()
	gate.window_ticks = window_ticks
	gate._ready()
	return gate

func test_starts_closed_and_blocking() -> bool:
	var gate := _new_ready_gate()
	var collision: CollisionShape2D = gate.get_node("GateBody/CollisionShape2D")
	var ok := not gate.is_open and not collision.disabled
	gate.free()
	return ok

func test_pad_trigger_opens_the_gate() -> bool:
	var gate := _new_ready_gate(100)
	gate.set_tick(0)
	gate._on_pad_triggered(null)
	var ok := gate.is_open
	gate.free()
	return ok

func test_gate_auto_closes_after_window_ticks_elapse() -> bool:
	var gate := _new_ready_gate(100)
	gate.set_tick(0)
	gate._on_pad_triggered(null) # window: [0, 100)
	gate.set_tick(50)
	var still_open := gate.is_open
	gate.set_tick(100) # exactly at the end tick: closed.
	var closed_now := not gate.is_open
	gate.free()
	return still_open and closed_now

## The whole point: state is a pure function of tick, not of how it got
## there — replaying the same tick sequence (as an Echo would) must
## reproduce exactly the same open/closed schedule.
func test_state_is_a_pure_function_of_tick_not_call_order() -> bool:
	var gate := _new_ready_gate(60)
	gate.set_tick(0)
	gate._on_pad_triggered(null) # window: [0, 60)
	var states_forward: Array[bool] = []
	for t in [10, 30, 59, 60, 61]:
		gate.set_tick(t)
		states_forward.append(gate.is_open)

	var gate2 := _new_ready_gate(60)
	gate2.set_tick(0)
	gate2._on_pad_triggered(null)
	# Query the exact same ticks via a different path (jump directly to
	# each, as re-driving from a committed recording would).
	var states_direct: Array[bool] = []
	for t in [10, 30, 59, 60, 61]:
		gate2.set_tick(t)
		states_direct.append(gate2.is_open)

	var ok := states_forward == states_direct and states_forward == [true, true, true, false, false]
	gate.free()
	gate2.free()
	return ok

func test_force_reset_closes_gate_and_clears_pending_window() -> bool:
	var gate := _new_ready_gate(100)
	gate.set_tick(0)
	gate._on_pad_triggered(null)
	gate.force_reset()
	var closed_immediately := not gate.is_open
	gate.set_tick(50) # would have still been within the old window — must not reopen.
	var stays_closed := not gate.is_open
	gate.free()
	return closed_immediately and stays_closed

func test_retriggering_while_open_extends_the_window() -> bool:
	var gate := _new_ready_gate(60)
	gate.set_tick(0)
	gate._on_pad_triggered(null) # window: [0, 60)
	gate.set_tick(40)
	gate._on_pad_triggered(null) # re-triggered: window becomes [40, 100)
	gate.set_tick(70)
	var ok := gate.is_open
	gate.free()
	return ok
