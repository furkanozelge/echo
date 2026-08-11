extends RefCounted

## V4.2 Phase 14: End Loop is hidden entirely on levels where
## loop_control_relevant is false (l1, the movement tutorial — nothing
## gates on a committed Echo there), and shown by default everywhere else.

func test_commit_button_hidden_when_not_relevant() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var hud: Control = preload("res://ui/hud.tscn").instantiate()
	tree.root.add_child(hud)
	await tree.process_frame

	var session := GameSession.new()
	session.start_level()
	hud.bind_session(session)
	hud.set_loop_control_relevant(false)
	var commit_button: Button = hud.get_node("CommitButton")
	var ok: bool = not commit_button.visible

	session.free()
	hud.queue_free()
	await tree.process_frame
	return ok

func test_commit_button_visible_by_default() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var hud: Control = preload("res://ui/hud.tscn").instantiate()
	tree.root.add_child(hud)
	await tree.process_frame

	var session := GameSession.new()
	session.start_level()
	hud.bind_session(session)
	var commit_button: Button = hud.get_node("CommitButton")
	var ok: bool = commit_button.visible

	session.free()
	hud.queue_free()
	await tree.process_frame
	return ok

## Real-scene regression guard: l1.tres actually authors
## loop_control_relevant = false and DataLevelRunner actually propagates
## it all the way to the HUD.
func test_l1_hides_end_loop_in_the_real_scene() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l1_movement.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var hud: Control = level.get("_hud")
	var commit_button: Button = hud.get_node("CommitButton")
	var ok: bool = not commit_button.visible

	level.queue_free()
	await tree.physics_frame
	return ok

## A level that DOES use cooperation (l4, requires an Echo to hold a
## Plate) must keep End Loop visible — proves the default isn't
## accidentally false everywhere.
func test_l4_keeps_end_loop_visible_in_the_real_scene() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l4_first_cooperation.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var hud: Control = level.get("_hud")
	var commit_button: Button = hud.get_node("CommitButton")
	var ok: bool = commit_button.visible

	level.queue_free()
	await tree.physics_frame
	return ok
