extends RefCounted

## ui/home.gd (V4.1 Phase 2/39/40): first-launch shows "Start", a returning
## player (at least one completed level) shows "Continue", and the primary
## action always routes to CampaignProgress.current — no in-memory save
## file needed, show_progress() takes a CampaignProgress object directly.

const HOME_SCENE: PackedScene = preload("res://ui/home.tscn")

func _fresh_progress() -> CampaignProgress:
	var progress := CampaignProgress.new()
	progress.unlocked = [CampaignRegistryFinal.ORDER[0]]
	progress.current = CampaignRegistryFinal.ORDER[0]
	return progress

func test_first_launch_shows_start() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var home: CanvasLayer = HOME_SCENE.instantiate()
	tree.root.add_child(home)
	await tree.process_frame

	home.show_progress(_fresh_progress())
	var button: Button = home.get_node("SafeAreaRoot/VBox/ContinueButton")
	var ok: bool = button.text == "Start"

	home.queue_free()
	await tree.process_frame
	return ok

func test_returning_player_shows_continue() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var home: CanvasLayer = HOME_SCENE.instantiate()
	tree.root.add_child(home)
	await tree.process_frame

	var progress := _fresh_progress()
	progress.completed = [CampaignRegistryFinal.ORDER[0]]
	progress.unlocked.append(CampaignRegistryFinal.ORDER[1])
	progress.current = CampaignRegistryFinal.ORDER[1]
	home.show_progress(progress)
	var button: Button = home.get_node("SafeAreaRoot/VBox/ContinueButton")
	var ok: bool = button.text == "Continue"

	home.queue_free()
	await tree.process_frame
	return ok

func test_continue_emits_current_level_id() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var home: CanvasLayer = HOME_SCENE.instantiate()
	tree.root.add_child(home)
	await tree.process_frame

	var progress := _fresh_progress()
	progress.current = CampaignRegistryFinal.ORDER[0]
	home.show_progress(progress)

	var emitted := []
	home.continue_requested.connect(func(id: StringName) -> void: emitted.append(id))
	var button: Button = home.get_node("SafeAreaRoot/VBox/ContinueButton")
	button.pressed.emit()

	var ok: bool = emitted.size() == 1 and emitted[0] == CampaignRegistryFinal.ORDER[0]

	home.queue_free()
	await tree.process_frame
	return ok

func test_levels_and_settings_buttons_emit_their_signals() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var home: CanvasLayer = HOME_SCENE.instantiate()
	tree.root.add_child(home)
	await tree.process_frame
	home.show_progress(_fresh_progress())

	var levels_emitted := []
	var settings_emitted := []
	home.levels_requested.connect(func() -> void: levels_emitted.append(true))
	home.settings_requested.connect(func() -> void: settings_emitted.append(true))

	var levels_button: Button = home.get_node("SafeAreaRoot/VBox/LevelsButton")
	var settings_button: Button = home.get_node("SafeAreaRoot/VBox/SettingsButton")
	levels_button.pressed.emit()
	settings_button.pressed.emit()

	var ok: bool = levels_emitted.size() == 1 and settings_emitted.size() == 1

	home.queue_free()
	await tree.process_frame
	return ok
