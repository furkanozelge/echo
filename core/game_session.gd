class_name GameSession
extends Node

## Owns loop/session state and the authoritative loop clock. One owner
## changes state. Does not own recordings yet — that lands in M3.

enum State {
	LOADING,
	LOOP_ACTIVE,
	LOOP_COMMIT,
	LOOP_RESET,
	RETRYING,
	LEVEL_COMPLETE,
}

signal state_changed(old_state: State, new_state: State)
signal loop_committed(loop_index: int) ## Loop finished normally; world reset for the next loop.
signal loop_reset ## Current-loop retry (e.g. death): uncommitted progress discarded.
signal full_restarted ## Entire timeline cleared; back to Loop 1.
signal level_completed

@export var loop_duration_ticks: int = 720 # 12s @ 60 ticks/s.

var state: State = State.LOADING
var loop_index: int = 0
var clock: LoopClock

func _init() -> void:
	clock = LoopClock.new()

func start_level() -> void:
	loop_index = 0
	clock.configure(loop_duration_ticks)
	_set_state(State.LOOP_ACTIVE)

func _physics_process(_delta: float) -> void:
	if state != State.LOOP_ACTIVE:
		return
	clock.tick()
	if clock.is_finished():
		commit_loop()

func commit_loop() -> void:
	if state != State.LOOP_ACTIVE:
		return
	_set_state(State.LOOP_COMMIT)
	loop_index += 1
	clock.reset()
	loop_committed.emit(loop_index)
	_set_state(State.LOOP_ACTIVE)

func retry_current_loop() -> void:
	if state == State.LEVEL_COMPLETE:
		return
	_set_state(State.RETRYING)
	clock.reset()
	loop_reset.emit()
	_set_state(State.LOOP_ACTIVE)

func full_restart() -> void:
	_set_state(State.LOOP_RESET)
	loop_index = 0
	clock.reset()
	full_restarted.emit()
	_set_state(State.LOOP_ACTIVE)

func complete_level() -> void:
	_set_state(State.LEVEL_COMPLETE)
	level_completed.emit()

func _set_state(new_state: State) -> void:
	var old_state := state
	state = new_state
	state_changed.emit(old_state, new_state)
