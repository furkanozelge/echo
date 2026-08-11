extends Control

## Loop counter, progress readout, restart button, and three distinct
## brief flashes (loop-committed / player-died / manual-reset-or-restart)
## plus a short completion resolve. Reads GameSession state; never drives
## gameplay logic — presentation never owns gameplay truth, and nothing
## here blocks or delays the underlying reset it's reacting to.

signal back_to_select_requested ## Player-facing "Levels" button — never gameplay logic, just navigation intent.

const FLASH_DURATION := 0.2
## V4 fix: these were leftover neon (cyan/magenta) from the original V1
## direction the human explicitly rejected as "childish/sci-fi" — never
## updated when the palette moved to V2/V3/V4. Now Palette-derived.
const LOOP_COMMIT_COLOR := Palette.PLAYER # "Echo materializing" — matches the Player/Echo family now.
const DEATH_COLOR := Palette.HAZARD
const NEUTRAL_COLOR := Color(1.0, 1.0, 1.0)

@onready var _loop_label: Label = $LoopLabel
@onready var _progress_edge: Control = $ProgressEdge
@onready var _reset_flash: ColorRect = $ResetFlash
@onready var _complete_label: Label = $CompleteLabel
@onready var _complete_panel: Panel = $CompletePanel
@onready var _restart_button: Button = $RestartButton
@onready var _levels_button: Button = $LevelsButton
@onready var _commit_button: Button = $CommitButton
@onready var _undo_button: Button = $UndoButton

var _session: GameSession
var _died_this_reset: bool = false
var _echo_par: int = -1 ## -1 = not authored for this level; see set_echo_par().
var _previous_best: int = -1 ## -1 = no personal best existed before this attempt.
var _is_new_best: bool = false
var _challenge_max_echoes: int = -1 ## -1 = no challenge authored for this level.
var _challenge_no_death: bool = false

func bind_session(session: GameSession) -> void:
	_session = session
	_session.loop_committed.connect(_on_loop_committed)
	_session.player_died.connect(_on_player_died)
	_session.loop_reset.connect(_on_reset_feedback)
	_session.full_restarted.connect(_on_full_restarted)
	_session.level_completed.connect(_on_level_completed)
	_session.echo_undone.connect(func(_i: int) -> void: _update_undo_visibility())
	_restart_button.pressed.connect(func() -> void: _session.full_restart())
	_levels_button.pressed.connect(func() -> void: back_to_select_requested.emit())
	_commit_button.pressed.connect(func() -> void: _session.commit_loop())
	_undo_button.pressed.connect(func() -> void: _session.undo_last_echo())
	_update_loop_label()
	_update_undo_visibility()

func _process(_delta: float) -> void:
	if _session == null:
		return
	_progress_edge.progress = _session.clock.progress()
	_progress_edge.queue_redraw()

func _on_loop_committed(_loop_index: int, _recording: PackedVector2Array) -> void:
	_update_loop_label()
	_flash(LOOP_COMMIT_COLOR)
	_update_undo_visibility()

func _on_player_died() -> void:
	_died_this_reset = true # consumed by the loop_reset that always follows.

func _on_full_restarted() -> void:
	_update_loop_label()
	_flash(NEUTRAL_COLOR)
	_complete_label.visible = false
	_complete_panel.visible = false
	_update_undo_visibility()

## PHASE 13A/B — Mastery indicators (informational only, never gates
## progression): called once by LevelRunner after bind_session(), before
## any completion can happen.
func set_echo_par(par: int) -> void:
	_echo_par = par

## PHASE 5 — level-specific challenge (informational only, never gates
## progression): a level may optionally author a max-Echo and/or no-death
## target. Evaluated once at completion against the same session data the
## mastery indicators already read.
func set_challenge(max_echoes: int, no_death: bool) -> void:
	_challenge_max_echoes = max_echoes
	_challenge_no_death = no_death

## PHASE 4 — called by LevelRunner right before level_completed's own
## _on_level_completed runs, with the PersonalBests state from just before
## this attempt was recorded.
func show_personal_best(previous_best: int, is_new_best: bool) -> void:
	_previous_best = previous_best
	_is_new_best = is_new_best

func _on_level_completed() -> void:
	_complete_label.visible = true
	_complete_panel.visible = true
	_commit_button.visible = false
	_undo_button.visible = false
	_complete_label.text = _completion_text()

	# V4 fix: this animation was accidentally stranded as dead code after a
	# `return` inside _completion_text() (unreachable — never ran). Restored
	# here, its actual intended home.
	_complete_label.pivot_offset = _complete_label.size / 2.0
	_complete_label.scale = Vector2(0.7, 0.7)
	_complete_label.modulate.a = 0.0
	_complete_panel.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_complete_label, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_complete_label, "modulate:a", 1.0, 0.2)
	tween.tween_property(_complete_panel, "modulate:a", 1.0, 0.2)

func _completion_text() -> String:
	var lines: Array[String] = ["Complete"]
	if _session:
		var used: int = _session.committed_recordings.size()
		if _echo_par >= 0:
			lines.append("%d Echo%s (par %d)" % [used, "" if used == 1 else "es", _echo_par])
		if not _session.had_death_this_attempt:
			lines.append("No Death")
		if _is_new_best:
			lines.append("New Best: %d Echo%s" % [used, "" if used == 1 else "es"])
		elif _previous_best >= 0:
			lines.append("Best: %d Echo%s" % [_previous_best, "" if _previous_best == 1 else "es"])
		if _challenge_max_echoes >= 0 or _challenge_no_death:
			var met := true
			if _challenge_max_echoes >= 0 and used > _challenge_max_echoes:
				met = false
			if _challenge_no_death and _session.had_death_this_attempt:
				met = false
			lines.append("Challenge %s" % ("Met" if met else "Missed"))
	return "\n".join(lines)

func _on_reset_feedback() -> void:
	if _died_this_reset:
		_died_this_reset = false
		_flash(DEATH_COLOR)
	else:
		_flash(NEUTRAL_COLOR)

func _flash(color: Color) -> void:
	_reset_flash.color = Color(color.r, color.g, color.b, 0.35)
	var tween := create_tween()
	tween.tween_property(_reset_flash, "color:a", 0.0, FLASH_DURATION)

func _update_loop_label() -> void:
	if _session:
		_loop_label.text = "Loop %d" % (_session.loop_index + 1)

## PHASE 5: Undo only makes sense once there is at least one committed
## Echo to remove — hidden otherwise so it never dangles as a dead button.
func _update_undo_visibility() -> void:
	if _session:
		_undo_button.visible = not _session.committed_recordings.is_empty()
