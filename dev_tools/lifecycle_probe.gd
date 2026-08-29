extends SceneTree

## DEV-ONLY one-off diagnostic (RC lifecycle validation). Drives the real
## main.tscn through simulated app-lifecycle notifications (mid-drag
## backgrounding, OS pause/resume, manual pause composed with
## backgrounding) and asserts the documented invariants in
## levels/scenes/main.gd and player/movement_input.gd hold. Headless-safe:
## everything under test is 2D/authoritative state, not presentation.
##
## Usage:
##   godot --headless --path . --script dev_tools/lifecycle_probe.gd

func _initialize() -> void:
	var ok := true
	ok = await _test_mid_drag_background_resume() and ok
	ok = await _test_manual_pause_plus_background_compose() and ok
	ok = await _test_hazard_timer_freezes_while_backgrounded() and ok
	print("LIFECYCLE PROBE: %s" % ("ALL PASS" if ok else "FAILURES ABOVE"))
	quit(0 if ok else 1)

func _fresh_main() -> Node:
	var main_scene: PackedScene = load("res://levels/scenes/main.tscn")
	var main: Node = main_scene.instantiate()
	root.add_child(main)
	return main

func _clear_save() -> void:
	for p in ["user://campaign_progress.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

## Mid-drag focus-out must not leave MovementInput stuck "active" with a
## stale origin — see movement_input.gd's own NOTIFICATION_APPLICATION_*
## handling. This is unconditional (not mobile-gated), unlike main.gd's
## pause-on-FOCUS_OUT.
func _test_mid_drag_background_resume() -> bool:
	_clear_save()
	var main := _fresh_main()
	for i in 4:
		await process_frame
	main.call("_on_home_continue", CampaignRegistryFinal.ORDER[0])
	for i in 4:
		await process_frame

	var level: Node = main.get("_current_level")
	var player: CharacterBody2D = level.get("_player")
	var input: Node = player.get_node("MovementInput")

	# Simulate a finger-down + drag (private state, but this is exactly
	# what test_* files elsewhere in tests/ already do for MovementInput).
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

	# Real OS backgrounding signal (unconditional path).
	input.notification(NOTIFICATION_APPLICATION_PAUSED)
	var active_after: bool = input.get("_active")
	var move_vec_after: Vector2 = input.call("get_move_vector")

	main.queue_free()
	await process_frame
	_clear_save()

	var ok_result := active_before and not active_after and move_vec_after == Vector2.ZERO
	if not ok_result:
		print("FAIL _test_mid_drag_background_resume: active_before=%s active_after=%s move_vec=%s" % [active_before, active_after, move_vec_after])
	return ok_result

## Backgrounding while manually paused, and un-backgrounding while still
## manually paused, must both resolve to a single coherent paused flag —
## never a stuck-paused or double-unpause. main.gd composes these via
## `_manual_paused or _app_backgrounded` through one _update_pause() writer.
func _test_manual_pause_plus_background_compose() -> bool:
	_clear_save()
	var main := _fresh_main()
	for i in 4:
		await process_frame
	main.call("_on_home_continue", CampaignRegistryFinal.ORDER[0])
	for i in 4:
		await process_frame

	main.call("_request_manual_pause")
	var paused_after_manual: bool = main.get_tree().paused

	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	var paused_after_bg_too: bool = main.get_tree().paused

	main.notification(NOTIFICATION_APPLICATION_RESUMED)
	# Manual pause should still hold — resuming from OS background must not
	# silently unpause a manual pause.
	var still_paused_manual_holds: bool = main.get_tree().paused

	main.call("_resume_from_pause")
	var unpaused_after_manual_resume: bool = not main.get_tree().paused

	main.queue_free()
	await process_frame
	_clear_save()

	var ok_result := paused_after_manual and paused_after_bg_too and still_paused_manual_holds and unpaused_after_manual_resume
	if not ok_result:
		print("FAIL _test_manual_pause_plus_background_compose: manual=%s bg=%s still=%s final=%s" % [paused_after_manual, paused_after_bg_too, still_paused_manual_holds, unpaused_after_manual_resume])
	return ok_result

## While backgrounded (get_tree().paused = true), a tick-driven hazard's
## authoritative clock must not advance — GameSession.advance_tick() is
## only ever called from LevelRunner._physics_process(), which the engine
## itself stops calling once the tree is paused (default process_mode is
## PROCESS_MODE_PAUSABLE) — verifying that assumption actually holds
## rather than trusting it blind.
func _test_hazard_timer_freezes_while_backgrounded() -> bool:
	_clear_save()
	var main := _fresh_main()
	for i in 4:
		await process_frame
	main.call("_on_home_continue", CampaignRegistryFinal.ORDER[0])
	for i in 4:
		await process_frame

	var level: Node = main.get("_current_level")
	var session: GameSession = level.get("_session")
	var tick_before := session.clock.current_tick

	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	for i in 10:
		await process_frame
	var tick_during := session.clock.current_tick

	main.notification(NOTIFICATION_APPLICATION_RESUMED)

	main.queue_free()
	await process_frame
	_clear_save()

	var ok_result := tick_during == tick_before
	if not ok_result:
		print("FAIL _test_hazard_timer_freezes_while_backgrounded: before=%d during=%d" % [tick_before, tick_during])
	return ok_result
