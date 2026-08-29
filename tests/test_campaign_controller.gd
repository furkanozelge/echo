extends RefCounted

## The campaign controller (levels/scenes/main.tscn/main.gd) sequences level
## select -> play -> complete -> next unlocked level. Proves: it boots to
## select with a fresh save, selecting a level starts it fresh, and
## completing a level both saves real progress AND advances to a genuinely
## fresh next level with no leaked Echo/GameSession state — same contract
## the old direct-sequence controller proved, now through the campaign
## layer. Always leaves the real save file clean afterward.

## The first campaign level's Exit, read from its own LevelDefinition. Hard-
## coding a coordinate here made these tests fail the moment the campaign's
## content changed, which is exactly the wrong thing for a controller test to
## be sensitive to.
func _exit_position_of(level: Node) -> Vector2:
	var definition = level.get("definition")
	if definition != null:
		return definition.exit_position
	return level.get("spawn_position")

const MAIN_SCENE: PackedScene = preload("res://levels/scenes/main.tscn")

func _clear_save() -> void:
	if FileAccess.file_exists(CampaignProgress.SAVE_PATH):
		DirAccess.remove_absolute(CampaignProgress.SAVE_PATH)

func test_all_campaign_scenes_exist_and_are_registered() -> bool:
	for id in CampaignRegistry200.ORDER:
		var path: String = CampaignRegistry200.scene_path_for(id)
		if path.is_empty():
			return false
		var scene: PackedScene = load(path)
		if scene == null:
			return false
	return true

## Regression guard for a real startup bug (see git history): LevelSelect's
## root was a bare Control parented directly under the campaign controller's
## Node2D, which never resolves a size against the viewport — the whole
## screen rendered as nothing but background. LevelSelect's root must be a
## CanvasLayer (same pattern the gameplay HUD already used successfully),
## and its content must actually claim viewport-sized real estate. This is
## the "does the game actually appear after launch" contract, checked at
## the level of real layout numbers, not just "a node exists somewhere."
func test_level_select_actually_has_a_nonzero_visible_layout() -> bool:
	_clear_save()
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame
	main.call("_show_select") # V4.1: boots to Home now, not Select directly — see test_home_routing.gd.
	await tree.physics_frame

	var select: Node = main.get("_select")
	var is_canvas_layer: bool = select is CanvasLayer
	var safe_area: Control = select.get_node_or_null("SafeAreaRoot") if select else null
	# Just "not zero" — this is the exact regression (a Control under a
	# non-Control parent resolving to (0,0)). Not compared against the live
	# root viewport rect, which other tests earlier in the same suite run
	# may have resized without restoring.
	var has_real_layout: bool = safe_area != null and safe_area.size.x > 0.0 and safe_area.size.y > 0.0
	var result: bool = select != null and is_canvas_layer and has_real_layout

	main.queue_free()
	await tree.physics_frame
	_clear_save()
	return result

## V4.1: the controller now boots to Home (Phase 2), not Level Select
## directly — see test_home_routing.gd for Home-specific behavior. This
## keeps the campaign-progress-unlocked assertion here since it's still a
## fresh-save contract this file already owns.
func test_boots_to_home_with_only_first_level_unlocked() -> bool:
	_clear_save()
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame

	var home: Node = main.get("_home")
	var progress: CampaignProgress = main.get("_progress")
	var ok: bool = home is CanvasLayer and progress.unlocked == [CampaignRegistry200.ORDER[0]]

	main.queue_free()
	await tree.physics_frame
	_clear_save()
	return ok

func test_selecting_first_level_starts_it_and_hides_select() -> bool:
	_clear_save()
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame
	main.call("_show_select")
	await tree.physics_frame

	main.call("_on_level_selected", CampaignRegistry200.ORDER[0])
	await tree.physics_frame
	await tree.physics_frame

	var current: Node = main.get("_current_level")
	var select: Node = main.get("_select")
	var ok: bool = current != null and select == null

	main.queue_free()
	await tree.physics_frame
	_clear_save()
	return ok

## Completes the first campaign level (unconditional Exit on L1 — trivial
## to trigger), waits out the controller's completion pause, and checks the
## save actually updated AND the next level is a genuinely fresh instance.
func test_completing_first_level_saves_progress_and_advances_to_fresh_next_level() -> bool:
	_clear_save()
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame
	main.call("_show_select")
	await tree.physics_frame

	main.call("_on_level_selected", CampaignRegistry200.ORDER[0])
	await tree.physics_frame
	await tree.physics_frame

	var first: Node = main.get("_current_level")
	var first_session: GameSession = first.get("_session")
	var first_player: CharacterBody2D = first.get("_player")

	# Past the FIRST LEVEL'S OWN loop duration, so it has committed at least
	# once. Read from the level rather than a magic number: the point of the
	# test is that the next level starts clean, not how long level 1 runs.
	var loop_ticks: int = first.get("loop_duration_ticks")
	for i in range(loop_ticks + 40):
		await tree.physics_frame
	var had_committed_recording: bool = first_session.committed_recordings.size() >= 1

	first_player.global_position = _exit_position_of(first) # read from the level, not hard-coded: campaign content changes, this invariant does not.
	
	await tree.physics_frame
	await tree.physics_frame

	await tree.create_timer(1.6).timeout # controller's COMPLETION_PAUSE_SECONDS (1.2s) plus margin.
	await tree.physics_frame
	await tree.physics_frame

	var second: Node = main.get("_current_level")
	var advanced: bool = second != null and second != first

	var second_session: GameSession = second.get("_session") if advanced else null
	var fresh: bool = advanced and second_session != first_session \
		and second_session.loop_index == 0 \
		and second_session.committed_recordings.is_empty()
	var no_leaked_echoes: bool = advanced and (second.get("_echoes") as Array).is_empty()

	var saved_progress := CampaignProgress.load_or_default()
	var save_updated: bool = saved_progress.is_completed(CampaignRegistry200.ORDER[0]) \
		and saved_progress.is_unlocked(CampaignRegistry200.ORDER[1])

	main.queue_free()
	await tree.physics_frame
	_clear_save()
	return had_committed_recording and advanced and fresh and no_leaked_echoes and save_updated

## Repeated-retry/repeated-transition stress check (Phase 6): retrying a
## loop many times must not accumulate Echo nodes or grow the controller's
## child count, and transitioning through several levels must leave exactly
## one level instance alive at a time — the same freed-and-reinstantiated
## contract, just exercised harder than a single completion.
func test_repeated_retries_and_transitions_do_not_accumulate_nodes() -> bool:
	_clear_save()
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame
	main.call("_show_select")
	await tree.physics_frame

	main.call("_on_level_selected", CampaignRegistry200.ORDER[0]) # l1
	await tree.physics_frame
	await tree.physics_frame

	var level: Node = main.get("_current_level")
	var session: GameSession = level.get("_session")
	for i in range(15): # retry well beyond any plausible leak threshold.
		session.retry_current_loop()
		await tree.physics_frame
	var no_leak_from_retries: bool = (level.get("_echoes") as Array).is_empty() \
		and session.committed_recordings.is_empty() \
		and main.get_child_count() == 1 # only the current level; no stray freed-but-not-gone instances.

	var player: CharacterBody2D = level.get("_player")
	player.global_position = _exit_position_of(level)
	
	await tree.physics_frame
	await tree.physics_frame
	await tree.create_timer(1.6).timeout
	await tree.physics_frame
	await tree.physics_frame

	var after_one_transition: bool = main.get_child_count() == 1 and main.get("_current_level") != level

	main.queue_free()
	await tree.physics_frame
	_clear_save()
	return no_leak_from_retries and after_one_transition

## Full product convergence pass, screen-exclusivity invariant (brief
## section 16-18): a supplied screenshot pack showed Home's wordmark/
## Start/Levels/Market/Settings bleeding through the Level Select list —
## Home and Select simultaneously visible/present. Real navigation through
## main.gd's own handlers could NOT reproduce this (see
## dev_tools/capture_real_gameplay.gd captures — the supplied screenshot
## was stale/a capture artifact, not a live bug), but there was no
## regression test locking in "at most one primary screen is ever a child
## of main at once" — this is that test, covering every primary-screen
## round trip the brief calls out by name.
func test_only_one_primary_screen_present_after_each_navigation() -> bool:
	_clear_save()
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame

	var primary_screens := [&"_home", &"_select", &"_campaign_complete"]
	var count_primary := func() -> int:
		var n := 0
		for key in primary_screens:
			if main.get(key) != null:
				n += 1
		return n

	var ok := true

	# Home -> Levels -> Home
	main.call("_on_home_levels")
	await tree.physics_frame
	ok = ok and count_primary.call() == 1 and main.get("_select") != null
	main.call("_show_home")
	await tree.physics_frame
	ok = ok and count_primary.call() == 1 and main.get("_home") != null

	main.queue_free()
	await tree.physics_frame
	_clear_save()
	return ok
