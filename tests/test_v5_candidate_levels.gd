extends RefCounted

## V5 candidate level batch (docs/BACKLOG.md "V5 New Mechanic Candidates"):
## reachable through CampaignRegistryV3/Prototype Select (F7), NOT part of
## CampaignRegistryFinal. Proves each of the 5 new levels actually
## instantiates, validates, and reaches a real playable state — not deep
## per-level tuning, just "does this exist and not crash."

const V5_IDS: Array[StringName] = [
	&"v5_ea1", &"v5_ea2", &"v5_ea3", &"v5_ea4", &"v5_ea5",
	&"v5_si1", &"v5_si2", &"v5_si3", &"v5_si4",
	&"v5_sync1", &"v5_sync2", &"v5_sync3", &"v5_sync4",
	&"v5_router1", &"v5_router2",
]

func test_all_v5_levels_are_registered() -> bool:
	for id in V5_IDS:
		if not CampaignRegistryV3.has_level(id):
			return false
	return true

func test_all_v5_levels_load_and_validate() -> bool:
	for id in V5_IDS:
		var path := CampaignRegistryV3.scene_path_for(id)
		if path.is_empty():
			return false
		var scene: PackedScene = load(path)
		if scene == null:
			return false
	return true

func test_all_v5_levels_instantiate_without_error() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	for id in V5_IDS:
		var path := CampaignRegistryV3.scene_path_for(id)
		var scene: PackedScene = load(path)
		var level: Node = scene.instantiate()
		tree.root.add_child(level)
		await tree.physics_frame
		await tree.physics_frame
		var has_session: bool = level.get("_session") != null
		level.queue_free()
		await tree.physics_frame
		if not has_session:
			return false
	return true

## v5_ea1's specific rule: Echo whose recording's LAST frame lands inside
## the anchor activates it. Drives a real committed recording ending
## inside the anchor and checks the Door it gates actually opens.
func test_echo_anchor_activates_when_recording_ends_inside() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes_v5/v5_ea1_intro.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var session: GameSession = level.get("_session")
	var anchor: EchoAnchor = null
	for child in level.get_children():
		if child is EchoAnchor:
			anchor = child
	var door: Door = null
	for child in level.get_children():
		if child is Door:
			door = child

	# Player stands still at the anchor's own position until the loop
	# commits naturally — the simplest possible "ends inside" recording.
	var player: CharacterBody2D = level.get("_player")
	player.global_position = anchor.position
	for i in range(500): # past the level's 480-tick loop duration.
		await tree.physics_frame

	var ok: bool = anchor.is_active and door.is_open

	level.queue_free()
	await tree.physics_frame
	return ok

## v5_si1's specific rule: Door opens while the source Plate is NOT
## occupied (inverted). Drives the Plate directly and checks the Door.
func test_signal_inverter_door_open_while_plate_empty() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes_v5/v5_si1_intro.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var door: Door = null
	for child in level.get_children():
		if child is Door:
			door = child
	var door_open_before_touch: bool = door.is_open # nothing on the plate yet -> inverter active -> open.

	var plate: PressurePlate = null
	for child in level.get_children():
		if child is PressurePlate:
			plate = child
	var stub := Node2D.new()
	plate._on_body_entered(stub) # simulate the Player standing on the plate.
	await tree.physics_frame
	var door_closed_while_occupied: bool = not door.is_open

	plate._on_body_exited(stub)
	await tree.physics_frame
	var door_reopens_after_leaving: bool = door.is_open

	stub.free()
	level.queue_free()
	await tree.physics_frame
	return door_open_before_touch and door_closed_while_occupied and door_reopens_after_leaving
