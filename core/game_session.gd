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
signal loop_committed(loop_index: int, recording: PackedVector2Array, was_manual: bool)
signal loop_reset ## Current-loop retry (e.g. death): uncommitted progress discarded.
signal player_died ## Fires immediately before loop_reset specifically when the cause was a hazard, so presentation can tell "I died" apart from a voluntary/manual retry.
signal full_restarted ## Entire timeline cleared; back to Loop 1.
signal level_completed
signal echo_undone(removed_loop_index: int) ## Most recent committed recording removed; world resets like loop_reset.
signal death_occurred_this_attempt ## Fires once, the first time player_died happens after start_level()/full_restart() — drives the no-death mastery indicator. Never re-fires until the next full restart.

@export var loop_duration_ticks: int = 720 # 12s @ 60 ticks/s.

var state: State = State.LOADING
var loop_index: int = 0
var clock: LoopClock
var recorder: TimelineRecorder
var committed_recordings: Array[PackedVector2Array] = []
var had_death_this_attempt: bool = false ## Reset only by start_level()/full_restart() — a NO-DEATH clear needs the whole attempt clean, not just the current loop.

func _init() -> void:
	clock = LoopClock.new()
	recorder = TimelineRecorder.new()

func start_level() -> void:
	loop_index = 0
	committed_recordings.clear()
	had_death_this_attempt = false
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
	# V4.3 Phase 18: captured before clock.reset() below — this is the only
	# point that can distinguish "the clock ran out" (automatic, via
	# advance_tick() below) from "the player pressed End Loop early"
	# (manual). Presentation uses this to decide whether an Echo's
	# final-position marker is meaningful (see EchoPlayback.set_recording).
	var was_manual := not clock.is_finished()
	_set_state(State.LOOP_COMMIT)
	var frozen_recording := recorder.commit()
	committed_recordings.append(frozen_recording)
	loop_index += 1
	clock.reset()
	loop_committed.emit(loop_index, frozen_recording, was_manual)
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
	if not had_death_this_attempt:
		had_death_this_attempt = true
		death_occurred_this_attempt.emit()
	player_died.emit()
	retry_current_loop()

func full_restart() -> void:
	_set_state(State.LOOP_RESET)
	loop_index = 0
	recorder.discard()
	committed_recordings.clear()
	had_death_this_attempt = false
	clock.reset()
	full_restarted.emit()
	_set_state(State.LOOP_ACTIVE)

## PHASE 4 — manual early commit: identical to the automatic end-of-loop
## commit, just player-triggered instead of clock-triggered. commit_loop()
## already guards on state == LOOP_ACTIVE, so calling it early is safe;
## Echo behavior after its recorded frames run out is already defined by
## EchoPlayback.set_tick() clamping to the last frame (see timeline/
## echo_playback.gd) — a manually-shortened Echo simply holds its final
## position once the (now-shorter) recording plays out, same as any Echo.

## PHASE 5 — undo the most recently committed Echo, recovering from one bad
## loop without a full restart. Removes the last recording, rewinds
## loop_index, and resets exactly like a normal loop_reset (LevelRunner
## frees the corresponding EchoPlayback node via echo_undone).
func undo_last_echo() -> void:
	if committed_recordings.is_empty():
		return
	if state == State.LEVEL_COMPLETE:
		return
	_set_state(State.RETRYING)
	committed_recordings.pop_back()
	loop_index -= 1
	recorder.discard()
	clock.reset()
	echo_undone.emit(loop_index)
	_set_state(State.LOOP_ACTIVE)

func complete_level() -> void:
	_set_state(State.LEVEL_COMPLETE)
	level_completed.emit()

func _set_state(new_state: State) -> void:
	var old_state := state
	state = new_state
	state_changed.emit(old_state, new_state)
