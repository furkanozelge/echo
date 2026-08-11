extends RefCounted

## V4.2 Phase 29/30/50: a chapter card shows when consecutive campaign
## levels belong to different chapters, and reaching the end of
## CampaignRegistryFinal.ORDER shows an intentional Campaign Complete
## screen instead of silently dropping back to Level Select.

const MAIN_SCENE: PackedScene = preload("res://levels/scenes/main.tscn")

func _clear_save() -> void:
	if FileAccess.file_exists(CampaignProgress.SAVE_PATH):
		DirAccess.remove_absolute(CampaignProgress.SAVE_PATH)

## ChapterCard itself, in isolation: show_chapter() sets the label text and
## eventually emits `finished`.
func test_chapter_card_shows_text_and_finishes() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var card: CanvasLayer = preload("res://ui/chapter_card.tscn").instantiate()
	tree.root.add_child(card)
	await tree.process_frame

	var previous := AppSettings.settings.reduced_motion
	AppSettings.settings.reduced_motion = true # short path — keeps this test fast.

	var finished := []
	card.finished.connect(func() -> void: finished.append(true))
	card.show_chapter("TEST CHAPTER")
	var label: Label = card.get_node("SafeAreaRoot/Label")
	var text_ok: bool = label.text == "TEST CHAPTER"

	await card.finished
	var ok: bool = text_ok and finished.size() == 1

	AppSettings.settings.reduced_motion = previous
	card.queue_free()
	await tree.process_frame
	return ok

## main.gd routing: reaching next_id == "" (end of ORDER) shows Campaign
## Complete, and its Levels button routes back to Select.
func test_main_shows_campaign_complete_after_last_level() -> bool:
	_clear_save()
	var tree := Engine.get_main_loop() as SceneTree
	var main := MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.physics_frame
	await tree.physics_frame

	var last_id: StringName = CampaignRegistryFinal.ORDER[CampaignRegistryFinal.ORDER.size() - 1]
	main.call("_on_level_finished", last_id)
	await tree.create_timer(0.9).timeout # COMPLETION_PAUSE_SECONDS + margin.
	await tree.physics_frame

	var complete: Node = main.get("_campaign_complete")
	var ok: bool = complete != null

	if complete:
		complete.get_node("SafeAreaRoot/VBox/LevelsButton").pressed.emit()
		await tree.physics_frame
		ok = ok and main.get("_select") != null and main.get("_campaign_complete") == null

	main.queue_free()
	await tree.physics_frame
	_clear_save()
	return ok
