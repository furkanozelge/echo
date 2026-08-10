extends Control

## Minimal loop counter + progress readout, plus a brief flash on reset.
## Reads GameSession state; never drives gameplay logic (HUD derives from
## the gameplay clock and never owns time).

@onready var _loop_label: Label = $LoopLabel
@onready var _progress_bar: ProgressBar = $ProgressBar
@onready var _reset_flash: ColorRect = $ResetFlash
@onready var _complete_label: Label = $CompleteLabel

var _session: GameSession

func bind_session(session: GameSession) -> void:
	_session = session
	_session.loop_committed.connect(_on_loop_committed)
	_session.loop_reset.connect(_on_reset_feedback)
	_session.full_restarted.connect(_on_full_restarted)
	_session.level_completed.connect(_on_level_completed)
	_update_loop_label()

func _process(_delta: float) -> void:
	if _session == null:
		return
	_progress_bar.value = _session.clock.progress() * 100.0

func _on_loop_committed(_loop_index: int, _recording: PackedVector2Array) -> void:
	_update_loop_label()

func _on_full_restarted() -> void:
	_update_loop_label()
	_on_reset_feedback()
	_complete_label.visible = false

func _on_level_completed() -> void:
	_complete_label.visible = true

func _on_reset_feedback() -> void:
	_reset_flash.color.a = 0.35
	var tween := create_tween()
	tween.tween_property(_reset_flash, "color:a", 0.0, 0.2)

func _update_loop_label() -> void:
	if _session:
		_loop_label.text = "Loop %d" % (_session.loop_index + 1)
