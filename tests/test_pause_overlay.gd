extends RefCounted

## ui/pause_overlay.gd (V4.1 Phase 4/5): owns no pause state itself, only
## presentation + four actions as signals — main.gd's pause-ownership
## wiring is exercised indirectly by test_main_pause_ownership.gd. This
## file proves the overlay's own contract: it stays interactive while the
## tree is paused (process_mode ALWAYS), and each button emits exactly the
## signal it should.

const PAUSE_SCENE: PackedScene = preload("res://ui/pause_overlay.tscn")

func test_process_mode_is_always_so_it_stays_interactive_while_paused() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var overlay: CanvasLayer = PAUSE_SCENE.instantiate()
	tree.root.add_child(overlay)
	await tree.process_frame

	var ok: bool = overlay.process_mode == Node.PROCESS_MODE_ALWAYS

	overlay.queue_free()
	await tree.process_frame
	return ok

func test_buttons_emit_their_respective_signals() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var overlay: CanvasLayer = PAUSE_SCENE.instantiate()
	tree.root.add_child(overlay)
	await tree.process_frame

	var resumed := []
	var restarted := []
	var levels := []
	var settings := []
	overlay.resume_requested.connect(func() -> void: resumed.append(true))
	overlay.restart_requested.connect(func() -> void: restarted.append(true))
	overlay.levels_requested.connect(func() -> void: levels.append(true))
	overlay.settings_requested.connect(func() -> void: settings.append(true))

	overlay.get_node("SafeAreaRoot/Sheet/VBox/ResumeButton").pressed.emit()
	overlay.get_node("SafeAreaRoot/Sheet/VBox/RestartButton").pressed.emit()
	overlay.get_node("SafeAreaRoot/Sheet/VBox/LevelsButton").pressed.emit()
	overlay.get_node("SafeAreaRoot/Sheet/VBox/SettingsButton").pressed.emit()

	var ok: bool = resumed.size() == 1 and restarted.size() == 1 \
		and levels.size() == 1 and settings.size() == 1

	overlay.queue_free()
	await tree.process_frame
	return ok
