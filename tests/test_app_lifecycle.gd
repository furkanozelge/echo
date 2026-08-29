extends RefCounted

## RC pass (real-device lifecycle validation): proves the invariants
## levels/scenes/main.gd and player/movement_input.gd document in their
## own comments actually hold, rather than trusting the comments blind.
## Mobile games get backgrounded constantly (notification, home gesture,
## phone call) — these three are the concrete failure modes a stuck
## pause/input state would produce. Verified once manually via
## dev_tools/lifecycle_probe.gd (non-headless) before being formalized
## here; headless-safe because everything under test is 2D authoritative
## state, never the 3D presentation layer.

const MAIN_SCENE: PackedScene = preload("res://levels/scenes/main.tscn")

func _clear_save() -> void:
	if FileAccess.file_exists(CampaignProgress.SAVE_PATH):
		DirAccess.remove_absolute(CampaignProgress.SAVE_PATH)

func _fresh_main_in_level() -> Node:
	_clear_save()
	var scene_tree: SceneTree = Engine.get_main_loop()
	var main: Node = MAIN_SCENE.instantiate()
	scene_tree.root.add_child(main)
	return main

## Mid-drag focus-out (e.g. a notification banner) must not leave
## MovementInput stuck "active" with a stale origin — the Player would
## otherwise lurch on resume using leftover touch data instead of waiting
## for fresh input. NOTIFICATION_APPLICATION_PAUSED is the real OS
## backgrounding signal and is handled unconditionally (unlike main.gd's
## own FOCUS_OUT handling, which is mobile-gated).
func test_mid_drag_background_clears_stuck_movement_input() -> bool:
	var scene_tree: SceneTree = Engine.get_main_loop()
	var main := _fresh_main_in_level()
	await scene_tree.process_frame
	await scene_tree.process_frame
	main.call("_on_home_continue", CampaignRegistryFinal.ORDER[0])
	await scene_tree.process_frame
	await scene_tree.process_frame

	var level: Node = main.get("_current_level")
	var player: CharacterBody2D = level.get("_player")
	var input: Node = player.get_node("MovementInput")

	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = Vector2(500, 800)
	input.call("_on_screen_touch", touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(560, 860)
	input.call("_on_screen_drag", drag)
	var active_before: bool = input.get("_active")

	input.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var active_after: bool = input.get("_active")
	var move_vec_after: Vector2 = input.call("get_move_vector")

	main.queue_free()
	await scene_tree.process_frame
	_clear_save()

	return active_before and not active_after and move_vec_after == Vector2.ZERO

## Backgrounding while manually paused, and returning to foreground while
## still manually paused, must resolve to one coherent paused flag —
## never stuck-paused, never a silent double-unpause. main.gd composes
## `_manual_paused or _app_backgrounded` through one _update_pause() writer.
func test_manual_pause_and_background_compose_without_getting_stuck() -> bool:
	var scene_tree: SceneTree = Engine.get_main_loop()
	var main := _fresh_main_in_level()
	await scene_tree.process_frame
	await scene_tree.process_frame
	main.call("_on_home_continue", CampaignRegistryFinal.ORDER[0])
	await scene_tree.process_frame
	await scene_tree.process_frame

	main.call("_request_manual_pause")
	var paused_after_manual: bool = main.get_tree().paused

	main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var paused_after_bg_too: bool = main.get_tree().paused

	main.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	var still_paused_manual_holds: bool = main.get_tree().paused # resuming from OS bg must not unpause a manual pause.

	main.call("_resume_from_pause")
	var unpaused_after_manual_resume: bool = not main.get_tree().paused

	main.queue_free()
	await scene_tree.process_frame
	_clear_save()

	return paused_after_manual and paused_after_bg_too and still_paused_manual_holds and unpaused_after_manual_resume

## While backgrounded, a tick-driven hazard's authoritative clock must not
## silently advance — GameSession.advance_tick() is only ever called from
## LevelRunner._physics_process(), which the engine stops calling once the
## tree is paused (default PROCESS_MODE_PAUSABLE). Verifies that
## assumption actually holds instead of trusting it blind.
func test_authoritative_clock_freezes_while_backgrounded() -> bool:
	var scene_tree: SceneTree = Engine.get_main_loop()
	var main := _fresh_main_in_level()
	await scene_tree.process_frame
	await scene_tree.process_frame
	main.call("_on_home_continue", CampaignRegistryFinal.ORDER[0])
	await scene_tree.process_frame
	await scene_tree.process_frame

	var level: Node = main.get("_current_level")
	var session: GameSession = level.get("_session")
	var tick_before: int = session.clock.current_tick

	main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	for i in 10:
		await scene_tree.physics_frame
	var tick_during: int = session.clock.current_tick

	main.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	main.queue_free()
	await scene_tree.process_frame
	_clear_save()

	return tick_during == tick_before
