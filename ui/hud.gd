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
## Visual product pass: navy PLAYER at 0.35 alpha over the full board read
## as a grey/disabled dim, not "time folded" -- Loop commit is a temporal
## event, and the game's own semantic language already reserves mint for
## exactly that (Echo/Exit). Switched to EXIT_MINT and the flash intensity
## dropped hard (see FLASH_ALPHA below) so it reads as a brief local pulse
## the player catches at the edge of attention, not a modal wash.
const LOOP_COMMIT_COLOR := Palette.EXIT_MINT
const NEUTRAL_COLOR := Color(1.0, 1.0, 1.0)
const FLASH_ALPHA := 0.08 # was 0.35 -- full-board wash reduced to a brief tint.

@onready var _loop_label: Label = $LoopLabel
@onready var _progress_edge: Control = $ProgressEdge
@onready var _reset_flash: ColorRect = $ResetFlash
@onready var _complete_label: Label = $CompleteLabel
@onready var _complete_sub_label: Label = $CompleteSubLabel
@onready var _complete_panel: Panel = $CompletePanel
@onready var _gold_reward_label: Label = $GoldRewardLabel
@onready var _pause_button: Button = $PauseButton
@onready var _commit_button: Button = $CommitButton
@onready var _undo_button: Button = $UndoButton

var _session: GameSession
var _died_this_reset: bool = false
var _echo_par: int = -1 ## -1 = not authored for this level; see set_echo_par().
var _previous_best: int = -1 ## -1 = no personal best existed before this attempt.
var _is_new_best: bool = false
var _gold_earned: int = 0
var _challenge_max_echoes: int = -1 ## -1 = no challenge authored for this level.
var _challenge_no_death: bool = false
var _loop_control_relevant: bool = true ## V4.2 Phase 14 — see set_loop_control_relevant().

func _ready() -> void:
	_style_temporal_controls()
	_style_complete_panel()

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
## V18 (production rollout, direct target-image comparison): a 72px
## solid-navy filled disc read as a large floating restart/spinner
## control competing with the board itself — the reference HUD has no
## bold circular control anywhere. Kept as the primary temporal action
## (still slightly stronger than Undo — real gameplay hierarchy) but
## rebuilt as a quiet thin-ring outline instead of a heavy filled disc,
## matching the editorial restraint every other HUD element now uses.
func _style_temporal_controls() -> void:
	var commit_style := StyleBoxFlat.new()
	commit_style.bg_color = Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.06)
	commit_style.border_color = Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.55)
	commit_style.border_width_left = 1.5
	commit_style.border_width_top = 1.5
	commit_style.border_width_right = 1.5
	commit_style.border_width_bottom = 1.5
	commit_style.corner_radius_top_left = 26
	commit_style.corner_radius_top_right = 26
	commit_style.corner_radius_bottom_left = 26
	commit_style.corner_radius_bottom_right = 26
	commit_style.anti_aliasing = true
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

## V19 (real-render finding): CompletePanel's self_modulate was Color(1,1,1,0)
## — fully transparent, with no StyleBox of its own — so the completion
## label rendered with zero visual separation from the board, directly atop
## whatever architecture happened to be underneath it (confirmed via an
## actual scripted-playthrough capture, not visible from reading the scene
## file alone). A heavy dialog card would fight the brief's "quiet
## typographic menu" rule, but literally no backing makes the text
## unreadable against a busy board. A soft, low-alpha ivory scrim — same
## family as the screen background, not a distinct white card — gives the
## text just enough separation without becoming a UI panel.
## Product design phase 2 (completion experience): the plain translucent
## scrim read as a generic debug label — no border, no shadow, one giant
## font size for every line. A warm ivory card with a hairline mint-tinted
## edge and a real drop shadow gives it the same "physical object sitting
## on the board" quality the Plate/Door/Exit housings already have,
## without becoming an opaque arcade popup (still see-through, still the
## board underneath).
## Full product convergence pass (brief section 70): a real completion
## capture on v2_l1 showed the exact reported failure -- the panel sits at
## a fixed screen position that happens to fall across the level's own
## divider wall, and the wall's far end (outside the panel's horizontal
## span) pokes out beside it, reading as "card colliding with geometry"
## rather than a clean card floating above the board. There is no single
## screen position that's guaranteed clear of every one of the 26 levels'
## own wall placements without per-level layout awareness, so this fixes
## what's actually fixable without that: full opacity (was 0.90 -- any
## alpha under 1.0 lets whatever's directly behind the card bleed through
## and read as touching it) and a wider footprint so the common case of a
## short divider ending near the card's edge is fully swallowed rather
## than poking out beside it.
func _style_complete_panel() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.BACKGROUND.r, Palette.BACKGROUND.g, Palette.BACKGROUND.b, 1.0)
	style.set_corner_radius_all(22)
	style.set_border_width_all(1)
	style.border_color = Color(Palette.SUCCESS.r, Palette.SUCCESS.g, Palette.SUCCESS.b, 0.35)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.14)
	style.shadow_size = 22
	style.shadow_offset = Vector2(0, 8)
	style.anti_aliasing = true
	_complete_panel.add_theme_stylebox_override("panel", style)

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
	_gold_reward_label.visible = false
	_gold_earned = 0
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

## Gold economy (Player Customization Market brief, section 34/102): kept
## as its OWN line under the metrics, never joined into the same string —
## "Gold is secondary to completion," not a fourth equal-weight metric.
func show_gold_reward(gold_earned: int, _gold_balance: int) -> void:
	_gold_earned = gold_earned

func _on_level_completed() -> void:
	_complete_label.visible = true
	_complete_sub_label.visible = true
	_complete_panel.visible = true
	_commit_button.visible = false
	_undo_button.visible = false
	_complete_label.text = "Complete"
	_complete_sub_label.text = _completion_subtitle()
	_gold_reward_label.visible = _gold_earned > 0
	_gold_reward_label.text = "+%d Gold" % _gold_earned if _gold_earned > 0 else ""
	_gold_reward_label.modulate.a = 0.0

	var scale_target := Vector2.ONE
	var scale_start := Vector2(0.7, 0.7)
	if AppSettings.settings.reduced_motion:
		scale_start = Vector2.ONE # V4.1 Reduced Motion: skip the pop, keep the fade so state change stays visible.
	_complete_label.pivot_offset = _complete_label.size / 2.0
	_complete_label.scale = scale_start
	_complete_label.modulate.a = 0.0
	_complete_sub_label.modulate.a = 0.0
	# Screen-space convergence pass (brief section 26): the panel USED to
	# fade in over the same 0.2s as the label. The panel's own low-alpha
	# ivory fill is nearly invisible against the board through the first
	# half of any alpha fade, while the label's saturated green text stays
	# legible even at low alpha -- so every real capture caught a frame
	# where "Complete" floats with no visible card behind it, reading as
	# ghost/debug residue rather than a real success card. The panel now
	# appears at FULL opacity immediately; only the text fades/pops in on
	# top of it, so there is no frame where the label exists without its
	# card.
	_complete_panel.modulate.a = 1.0
	var tween := create_tween()
	tween.set_parallel(true)
	if scale_start != scale_target:
		tween.tween_property(_complete_label, "scale", scale_target, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_complete_label, "modulate:a", 1.0, 0.16)
	# Secondary metrics fade in slightly after the primary state, giving
	# the card a real information hierarchy instead of every line
	# appearing simultaneously at identical weight.
	tween.tween_property(_complete_sub_label, "modulate:a", 1.0, 0.16).set_delay(0.08)
	if _gold_earned > 0:
		tween.tween_property(_gold_reward_label, "modulate:a", 1.0, 0.16).set_delay(0.16)

## Product design phase 2 (completion experience): previously joined into
## ONE string at the SAME 52px size as "Complete" itself — every metric
## read with equal visual weight, the actual cause of the "generic debug
## label" read. Now a distinct, smaller, muted secondary line under the
## primary state.
func _completion_subtitle() -> String:
	var lines: Array[String] = []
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
	return "   ·   ".join(lines)

## Visual product pass: death used to flash the SAME full-board ColorRect
## (just recolored coral) that loop-commit/manual-reset use -- at any
## real alpha that reads as "the whole screen turned red," an arcade wash
## the brief explicitly rejects. Death now has its OWN local feedback (a
## thin coral ring rendered at the death position, DeathBurst3D, spawned
## by LevelBridge3D) which is real geometry near the hazard, not a screen
## overlay -- so the board-wide flash is skipped entirely for death. The
## flash mechanism stays for the OTHER two events (loop commit, manual
## reset) where a screen-wide cue is still the right scope.
func _on_reset_feedback() -> void:
	if _died_this_reset:
		_died_this_reset = false
	else:
		_flash(NEUTRAL_COLOR)

func _flash(color: Color) -> void:
	_reset_flash.color = Color(color.r, color.g, color.b, FLASH_ALPHA)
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
