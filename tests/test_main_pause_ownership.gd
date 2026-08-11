extends RefCounted

## Pause ownership (V4.1 Phase 4/41): main.gd combines two independent
## reasons the game can be paused — a manual Pause request and OS
## background/foreground — via `effective = _manual_paused or
## _app_backgrounded`, so neither can leave the game stuck paused or
## incorrectly unpaused when they overlap. Drives the private fields/
## methods directly (same `.call()`/`.set()`/`.get()` pattern already used
## by test_campaign_controller.gd) rather than faking real OS
## notifications, since NOTIFICATION_APPLICATION_* can't be triggered from
## a test. Always restores get_tree().paused = false afterward.

const MAIN_SCENE: PackedScene = preload("res://levels/scenes/main.tscn")

func _clear_save() -> void:
	if FileAccess.file_exists(CampaignProgress.SAVE_PATH):
		DirAccess.remove_absolute(CampaignProgress.SAVE_PATH)

func test_manual_pause_shows_overlay_and_pauses_tree() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame

	main.call("_request_manual_pause")
	var paused_now: bool = tree.paused
	var overlay: Node = main.get("_pause_overlay")
	var has_overlay: bool = overlay != null

	main.call("_resume_from_pause")
	var unpaused_after_resume: bool = not tree.paused
	var overlay_freed: bool = main.get("_pause_overlay") == null

	tree.paused = false
	main.queue_free()
	await tree.physics_frame
	return paused_now and has_overlay and unpaused_after_resume and overlay_freed

## Backgrounding while manually paused, then returning to foreground, must
## NOT auto-resume the manual pause — the player asked to pause; an
## unrelated OS focus cycle should not silently resume gameplay for them.
func test_background_during_manual_pause_does_not_leak_into_auto_resume() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame

	main.call("_request_manual_pause")
	main.set("_app_backgrounded", true)
	main.call("_update_pause")
	var paused_while_both: bool = tree.paused

	main.set("_app_backgrounded", false) # app regains focus; manual pause was never touched.
	main.call("_update_pause")
	var still_paused_after_refocus: bool = tree.paused
	var still_manually_paused: bool = main.get("_manual_paused")

	tree.paused = false
	main.queue_free()
	await tree.physics_frame
	return paused_while_both and still_paused_after_refocus and still_manually_paused

## The reverse composition: backgrounding with no manual pause active must
## unpause cleanly on refocus, exactly as before this pass (Phase 41
## regression guard for the pre-existing lifecycle-pause contract).
func test_background_pause_without_manual_pause_resolves_cleanly() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame

	main.set("_app_backgrounded", true)
	main.call("_update_pause")
	var paused_while_backgrounded: bool = tree.paused

	main.set("_app_backgrounded", false)
	main.call("_update_pause")
	var unpaused_after: bool = not tree.paused
	var no_overlay_was_ever_shown: bool = main.get("_pause_overlay") == null

	tree.paused = false
	main.queue_free()
	await tree.physics_frame
	return paused_while_backgrounded and unpaused_after and no_overlay_was_ever_shown

func test_pause_restart_resumes_and_restarts_current_level() -> bool:
	_clear_save()
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame
	main.call("_show_select")
	await tree.physics_frame
	main.call("_on_level_selected", CampaignRegistryFinal.ORDER[0])
	await tree.physics_frame
	await tree.physics_frame

	var level: Node = main.get("_current_level")
	var session: GameSession = level.get("_session")
	session.advance_tick(Vector2.ZERO)
	session.advance_tick(Vector2.ZERO) # uncommitted progress to be cleared by restart.

	main.call("_request_manual_pause")
	main.call("_on_pause_restart")

	var ok: bool = not tree.paused and session.clock.current_tick == 0 \
		and main.get("_pause_overlay") == null

	tree.paused = false
	main.queue_free()
	await tree.physics_frame
	_clear_save()
	return ok
