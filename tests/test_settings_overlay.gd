extends RefCounted

## ui/settings_overlay.gd wiring: toggles reflect current AppSettings state
## on open, changing a toggle updates AppSettings live (so a running level's
## Reduced Motion check picks it up immediately), and Back emits `closed`.
## Restores AppSettings/the real settings save file afterward.

const SETTINGS_SCENE: PackedScene = preload("res://ui/settings_overlay.tscn")

func _clear_save() -> void:
	if FileAccess.file_exists(Settings.SAVE_PATH):
		DirAccess.remove_absolute(Settings.SAVE_PATH)

func test_toggles_reflect_current_settings_and_update_live() -> bool:
	var previous := AppSettings.settings
	AppSettings.settings = Settings.new()
	AppSettings.settings.reduced_motion = false

	var tree := Engine.get_main_loop() as SceneTree
	var overlay: CanvasLayer = SETTINGS_SCENE.instantiate()
	tree.root.add_child(overlay)
	await tree.process_frame

	var reduced_toggle: Control = overlay.get_node("SafeAreaRoot/VBox/Card/CardVBox/ReducedMotionRow/Toggle")
	var starts_off: bool = not reduced_toggle.pressed_state

	reduced_toggle.pressed_state = true
	reduced_toggle.toggled.emit(true)
	var updated_live: bool = AppSettings.settings.reduced_motion

	overlay.queue_free()
	await tree.process_frame
	_clear_save()
	AppSettings.settings = previous
	return starts_off and updated_live

func test_back_button_emits_closed() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var overlay: CanvasLayer = SETTINGS_SCENE.instantiate()
	tree.root.add_child(overlay)
	await tree.process_frame

	var back_button: Button = overlay.get_node("SafeAreaRoot/VBox/BackButton")
	var closed_count := []
	overlay.closed.connect(func() -> void: closed_count.append(true))
	back_button.pressed.emit()

	overlay.queue_free()
	await tree.process_frame
	_clear_save()
	return closed_count.size() == 1
