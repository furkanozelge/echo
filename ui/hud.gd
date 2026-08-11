extends Control

## Loop progress readout, Pause entry, End Loop/Undo temporal controls, and
## three distinct brief flashes (loop-committed / player-died / manual-
## reset-or-restart) plus a short completion resolve. Reads GameSession
## state; never drives gameplay logic — presentation never owns gameplay
## truth, and nothing here blocks or delays the underlying reset it's
## reacting to.
##
## V4.1 HUD hierarchy cleanup (Phase 14/15): Restart and Levels used to
## live here as permanent always-visible text buttons. They now live
## inside the Pause overlay instead — a gameplay surface with five equal
## text buttons read as a developer control panel, not a puzzle game.
## What remains on the permanent HUD is only what's needed *during* play:
## loop progress, Pause, End Loop, Undo.

signal pause_requested ## Pause icon — main.gd owns actual pause state, this is just intent.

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
@onready var _pause_button: Button = $PauseButton
@onready var _commit_button: Button = $CommitButton
@onready var _undo_button: Button = $UndoButton

var _session: GameSession
var _died_this_reset: bool = false
var _echo_par: int = -1 ## -1 = not authored for this level; see set_echo_par().
var _previous_best: int = -1 ## -1 = no personal best existed before this attempt.
var _is_new_best: bool = false
var _challenge_max_echoes: int = -1 ## -1 = no challenge authored for this level.
var _challenge_no_death: bool = false
var _loop_control_relevant: bool = true ## V4.2 Phase 14 — see set_loop_control_relevant().

func _ready() -> void:
	_style_temporal_controls()

func bind_session(session: GameSession) -> void:
	_session = session
	_session.loop_committed.connect(_on_loop_committed)
	_session.player_died.connect(_on_player_died)
	_session.loop_reset.connect(_on_reset_feedback)
	_session.full_restarted.connect(_on_full_restarted)
	_session.level_completed.connect(_on_level_completed)
	_session.echo_undone.connect(func(_i: int) -> void: _update_undo_visibility())
	_pause_button.pressed.connect(func() -> void: pause_requested.emit())
	_commit_button.pressed.connect(func() -> void:
		GameAudio.play(&"manual_end_loop")
		GameHaptics.pulse(&"manual_end_loop")
		_session.commit_loop())
	_undo_button.pressed.connect(func() -> void:
		GameAudio.play(&"undo_echo")
		_session.undo_last_echo())
	_update_loop_label()
	_update_undo_visibility()

## Circular icon-buttons, not the old rectangular text buttons (Phase 12/13):
## End Loop is the PRIMARY temporal control (solid Player-color fill,
## largest), Undo is SECONDARY/QoL (quiet outline, smaller, only visible
## once it actually does something — see _update_undo_visibility()).
func _style_temporal_controls() -> void:
	var commit_style := StyleBoxFlat.new()
	commit_style.bg_color = Palette.PLAYER
	commit_style.corner_radius_top_left = 36
	commit_style.corner_radius_top_right = 36
	commit_style.corner_radius_bottom_left = 36
	commit_style.corner_radius_bottom_right = 36
	_commit_button.add_theme_stylebox_override("normal", commit_style)
	_commit_button.add_theme_stylebox_override("hover", commit_style)
	_commit_button.add_theme_stylebox_override("pressed", commit_style)

	var undo_style := StyleBoxFlat.new()
	undo_style.bg_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.14)
	undo_style.border_color = Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.7)
	undo_style.border_width_left = 2
	undo_style.border_width_top = 2
	undo_style.border_width_right = 2
	undo_style.border_width_bottom = 2
	undo_style.corner_radius_top_left = 28
	undo_style.corner_radius_top_right = 28
	undo_style.corner_radius_bottom_left = 28
	undo_style.corner_radius_bottom_right = 28
	_undo_button.add_theme_stylebox_override("normal", undo_style)
	_undo_button.add_theme_stylebox_override("hover", undo_style)
	_undo_button.add_theme_stylebox_override("pressed", undo_style)

func _process(_delta: float) -> void:
	if _session == null:
		return
	_progress_edge.progress = _session.clock.progress()
	_progress_edge.queue_redraw()

func _on_loop_committed(_loop_index: int, _recording: PackedVector2Array, _was_manual: bool = false) -> void:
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
	_commit_button.visible = _loop_control_relevant # completion may have hidden it.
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

## V4.2 Phase 14 — End Loop is meaningless on a level with no cooperation
## (nothing gates on a committed Echo); hidden entirely rather than shown
## disabled, since a dead-looking-but-present button invites exactly the
## "press it to learn nothing happens" experience Phase 15 already avoids
## for Undo. Called once by LevelRunner before gameplay starts.
func set_loop_control_relevant(relevant: bool) -> void:
	_loop_control_relevant = relevant
	_commit_button.visible = relevant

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

	var scale_target := Vector2.ONE
	var scale_start := Vector2(0.7, 0.7)
	if AppSettings.settings.reduced_motion:
		scale_start = Vector2.ONE # V4.1 Reduced Motion: skip the pop, keep the fade so state change stays visible.
	_complete_label.pivot_offset = _complete_label.size / 2.0
	_complete_label.scale = scale_start
	_complete_label.modulate.a = 0.0
	_complete_panel.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	if scale_start != scale_target:
		tween.tween_property(_complete_label, "scale", scale_target, 0.25) \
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
