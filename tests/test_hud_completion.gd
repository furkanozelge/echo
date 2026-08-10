extends RefCounted

## Reaching Exit previously froze the Player with zero visual feedback,
## which reads exactly like the game hanging. This proves the HUD now shows
## a clear completion indicator instead of just going quiet.
##
## HUD has no explicit _ready() override (only @onready vars), so unlike
## Door/PressurePlate in other tests, it must actually enter a live
## SceneTree for those to resolve — added to root and freed afterward.

const HUD_SCENE: PackedScene = preload("res://ui/hud.tscn")

func test_complete_label_hidden_until_level_completed() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var hud: Control = HUD_SCENE.instantiate()
	tree.root.add_child(hud)
	await tree.process_frame

	var complete_label: Label = hud.get_node("CompleteLabel")
	var hidden_before: bool = not complete_label.visible

	var session := GameSession.new()
	session.start_level()
	hud.bind_session(session)
	var still_hidden_after_bind: bool = not complete_label.visible

	session.complete_level()
	var visible_after_completion: bool = complete_label.visible

	session.free()
	hud.queue_free()
	await tree.process_frame

	return hidden_before and still_hidden_after_bind and visible_after_completion

func test_complete_label_hides_again_on_full_restart() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var hud: Control = HUD_SCENE.instantiate()
	tree.root.add_child(hud)
	await tree.process_frame

	var complete_label: Label = hud.get_node("CompleteLabel")

	var session := GameSession.new()
	session.start_level()
	hud.bind_session(session)
	session.complete_level()
	var visible_after_completion: bool = complete_label.visible

	session.full_restart()
	var hidden_after_restart: bool = not complete_label.visible

	session.free()
	hud.queue_free()
	await tree.process_frame

	return visible_after_completion and hidden_after_restart
