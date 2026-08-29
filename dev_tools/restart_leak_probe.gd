extends SceneTree

## DEV-ONLY one-off diagnostic (not part of the automated suite — the
## automated suite runs --headless, which short-circuits
## LevelRunner._activate_production_3d() entirely, so it structurally
## cannot see a 3D bridge/light/camera leak). Drives the REAL main.tscn
## flow (level select -> play -> repeated retry -> full restart -> real
## level-to-level transition -> back to select -> replay) and counts
## Camera3D/DirectionalLight3D/LevelBridge3D instances in the live tree
## at each checkpoint, per the master brief's "RESTART LEAK TEST".
##
## Usage (must run WITHOUT --headless):
##   godot --path . --script dev_tools/restart_leak_probe.gd

func _initialize() -> void:
	var main_scene: PackedScene = load("res://levels/scenes/main.tscn")
	var main: Node = main_scene.instantiate()
	root.add_child(main)
	for i in 6:
		await process_frame

	main.call("_show_select")
	for i in 3:
		await process_frame
	main.call("_on_level_selected", CampaignRegistryFinal.ORDER[0])
	for i in 6:
		await process_frame

	_report("after initial load")

	var level: Node = main.get("_current_level")
	var session: GameSession = level.get("_session")
	for i in range(15):
		session.retry_current_loop()
		for f in 2:
			await process_frame
	_report("after 15 retries")

	session.full_restart()
	for i in 3:
		await process_frame
	_report("after full_restart")

	# Real level -> level transition: walk the player to l1's exit.
	var player: CharacterBody2D = level.get("_player")
	player.global_position = Vector2(540, 900)
	for i in 4:
		await process_frame
	await create_timer(1.6).timeout
	for i in 4:
		await process_frame
	_report("after level-to-level transition")

	main.call("_show_select")
	for i in 3:
		await process_frame
	_report("back at select")

	main.call("_on_level_selected", CampaignRegistryFinal.ORDER[0])
	for i in 6:
		await process_frame
	_report("re-entered l1 a second time")

	print("Done.")
	quit(0)

func _report(label: String) -> void:
	var cams := root.find_children("*", "Camera3D", true, false).size()
	var lights := root.find_children("*", "DirectionalLight3D", true, false).size()
	var bridges := root.find_children("*", "LevelBridge3D", true, false)
	if bridges.is_empty():
		bridges = root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and n.get_script().resource_path.ends_with("level_bridge_3d.gd"))
	var total_nodes := _count_nodes(root)
	print("[%s] Camera3D=%d DirectionalLight3D=%d LevelBridge3D-like=%d total_nodes=%d" % [label, cams, lights, bridges.size(), total_nodes])

func _count_nodes(n: Node) -> int:
	var count := 1
	for child in n.get_children():
		count += _count_nodes(child)
	return count
