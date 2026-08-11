extends CanvasLayer

## Minimal chapter-boundary presentation (V4.2 Phase 29): a short title
## card shown between two levels when CampaignRegistryFinal.chapter_for()
## actually changes — never a cutscene, never blocking input longer than
## necessary. Reduced Motion drops straight to the flat duration with no
## fade tweening (still shows the title — Phase 41 says simplify, not
## silently skip a real state change the player should register).

signal finished

const SHOW_DURATION := 1.0
const FADE_DURATION := 0.25

@onready var _label: Label = $SafeAreaRoot/Label

func show_chapter(chapter_name: String) -> void:
	_label.text = chapter_name
	GameAudio.play(&"chapter_complete")
	if AppSettings.settings.reduced_motion:
		_label.modulate.a = 1.0
		await get_tree().create_timer(SHOW_DURATION * 0.6).timeout
		finished.emit()
		return

	_label.modulate.a = 0.0
	var in_tween := create_tween()
	in_tween.tween_property(_label, "modulate:a", 1.0, FADE_DURATION)
	await in_tween.finished

	await get_tree().create_timer(SHOW_DURATION).timeout

	var out_tween := create_tween()
	out_tween.tween_property(_label, "modulate:a", 0.0, FADE_DURATION)
	await out_tween.finished
	finished.emit()
