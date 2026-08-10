extends RefCounted

## LevelSequence (levels/scenes/main.tscn/main.gd) is what actually chains
## the M5 levels together. Proves: it starts on L1, a completed level
## cleanly advances to the next one, and — critically — the next level gets
## a genuinely fresh GameSession with no Echo/recording state leaked over
## from the level before it.

const SEQUENCE_SCENE: PackedScene = preload("res://levels/scenes/main.tscn")

## Structural sanity check (LEVELS is a const, not readable via Object.get(),
## so this checks the actual level files exist and are in the order the
## design docs describe, independent of main.gd's internal array).
const EXPECTED_LEVEL_SCENES := [
	["res://levels/scenes/l1_movement.tscn", "L1Movement"],
	["res://levels/scenes/l2_loop.tscn", "L2Loop"],
	["res://levels/scenes/l3_observe_echo.tscn", "L3ObserveEcho"],
	["res://levels/scenes/l4_first_cooperation.tscn", "L4FirstCooperation"],
	["res://levels/scenes/l5_plate_timing.tscn", "L5PlateTiming"],
	["res://levels/scenes/l6_route_variation.tscn", "L6RouteVariation"],
	["res://levels/scenes/l7_simultaneous_intentions.tscn", "L7SimultaneousIntentions"],
	["res://levels/scenes/l8_two_echo.tscn", "L8TwoEcho"],
	["res://levels/scenes/l9_timed_laser.tscn", "L9TimedLaser"],
	["res://levels/scenes/l10_combination.tscn", "L10Combination"],
]

func test_all_ten_level_scenes_exist_with_expected_root_names() -> bool:
	for entry in EXPECTED_LEVEL_SCENES:
		var scene: PackedScene = load(entry[0])
		if scene == null:
			return false
		var instance := scene.instantiate()
		var name_matches: bool = instance.name == entry[1]
		instance.free()
		if not name_matches:
			return false
	return true

func test_sequence_starts_on_l1() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var sequence := SEQUENCE_SCENE.instantiate()
	tree.root.add_child(sequence)
	await tree.physics_frame
	await tree.physics_frame

	var current: Node = sequence.get("_current")
	var ok: bool = current != null and current.name == "L1Movement"

	sequence.queue_free()
	await tree.physics_frame
	return ok

## Completes L1 (unconditional Exit — trivial to trigger), waits out the
## LevelSequence's own completion pause, and checks the level actually
## switched to L2 with independent, unleaked state.
func test_completing_l1_advances_to_fresh_l2() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var sequence := SEQUENCE_SCENE.instantiate()
	tree.root.add_child(sequence)
	await tree.physics_frame
	await tree.physics_frame

	var l1: Node = sequence.get("_current")
	var l1_session: GameSession = l1.get("_session")
	var l1_player: CharacterBody2D = l1.get("_player")

	# Give L1's Echo/recording state something to potentially leak: let one
	# full loop commit before completing, so committed_recordings is non-empty.
	for i in range(500): # past L1's 8s/480-tick default loop duration
		await tree.physics_frame
	var l1_had_a_committed_recording: bool = l1_session.committed_recordings.size() >= 1

	l1_player.global_position = Vector2(540, 1080) # L1's EXIT_POSITION
	await tree.physics_frame
	await tree.physics_frame

	# Wait out LevelSequence's COMPLETION_PAUSE_SECONDS (1.2s) plus margin.
	await tree.create_timer(1.6).timeout
	await tree.physics_frame
	await tree.physics_frame

	var current: Node = sequence.get("_current")
	var advanced_to_l2: bool = current != null and current.name == "L2Loop" and current != l1

	var l2_session: GameSession = current.get("_session") if advanced_to_l2 else null
	var fresh_session: bool = advanced_to_l2 and l2_session != l1_session \
		and l2_session.loop_index == 0 \
		and l2_session.committed_recordings.is_empty()
	var no_leaked_echoes: bool = advanced_to_l2 and (current.get("_echoes") as Array).is_empty()

	sequence.queue_free()
	await tree.physics_frame
	return l1_had_a_committed_recording and advanced_to_l2 and fresh_session and no_leaked_echoes
