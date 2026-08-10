class_name GameSession
extends Node

## Owns loop/session state, the authoritative loop clock, the current
## recording, and all committed Echo recordings. One owner changes state.
##
## Time model: nothing here reads engine delta or wall time. The caller
## (Main) drives one tick per physics step via advance_tick(), passing in
## the Player's already-resolved position for that tick — this never
## re-simulates movement, it only records what already happened.

enum State {
	LOADING,
	LOOP_ACTIVE,
	LOOP_COMMIT,
	LOOP_RESET,
	RETRYING,
	LEVEL_COMPLETE,
}

signal state_changed(old_state: State, new_state: State)
## Loop finished normally; recording is frozen and world resets for the next loop.
signal loop_committed(loop_index: int, recording: PackedVector2Array)
signal loop_reset ## Current-loop retry (e.g. death): uncommitted progress discarded.
signal player_died ## Fires immediately before loop_reset specifically when the cause was a hazard, so presentation can tell "I died" apart from a voluntary/manual retry.
signal full_restarted ## Entire timeline cleared; back to Loop 1.
signal level_completed

@export var loop_duration_ticks: int = 720 # 12s @ 60 ticks/s.

var state: State = State.LOADING
var loop_index: int = 0
var clock: LoopClock
var recorder: TimelineRecorder
var committed_recordings: Array[PackedVector2Array] = []

func _init() -> void:
	clock = LoopClock.new()
	recorder = TimelineRecorder.new()

func start_level() -> void:
	loop_index = 0
	committed_recordings.clear()
	recorder.start()
	clock.configure(loop_duration_ticks)
	_set_state(State.LOOP_ACTIVE)

## Call once per physics tick while gameplay is live. Records the given
## resolved position, advances the clock, and commits if the loop just ended.
func advance_tick(resolved_player_position: Vector2) -> void:
	if state != State.LOOP_ACTIVE:
		return
	recorder.record(resolved_player_position)
	clock.tick()
	if clock.is_finished():
		commit_loop()

func commit_loop() -> void:
	if state != State.LOOP_ACTIVE:
		return
	_set_state(State.LOOP_COMMIT)
	var frozen_recording := recorder.commit()
	committed_recordings.append(frozen_recording)
	loop_index += 1
	clock.reset()
	loop_committed.emit(loop_index, frozen_recording)
	_set_state(State.LOOP_ACTIVE)

func retry_current_loop() -> void:
	if state == State.LEVEL_COMPLETE:
		return
	_set_state(State.RETRYING)
	recorder.discard()
	clock.reset()
	loop_reset.emit()
	_set_state(State.LOOP_ACTIVE)

## Same reset as retry_current_loop(), plus player_died first — the only
## difference is which signal presentation can key its feedback off of.
## Hazards should call this instead of retry_current_loop() directly.
func die_and_retry() -> void:
	if state == State.LEVEL_COMPLETE:
		return
	player_died.emit()
	retry_current_loop()

func full_restart() -> void:
	_set_state(State.LOOP_RESET)
	loop_index = 0
	recorder.discard()
	committed_recordings.clear()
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
