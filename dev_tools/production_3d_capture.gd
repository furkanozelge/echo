extends SceneTree

## Production 3D-renderer proof: loads a REAL level scene (unmodified),
## drives a short scripted playthrough with the exact same
## TouchInputSimulator pattern dev_tools/scripted_playthrough_capture.gd
## already uses (so a committed Echo actually exists to bridge), then
## attaches LevelBridge3D + the shared camera/lighting rigs and captures
## what the new 3D presentation renders for that live 2D gameplay state.
##
## Usage (must run WITHOUT --headless, same reason as screenshot_capture.gd —
## headless uses a dummy rendering driver, produces blank frames):
##   godot --path . --script dev_tools/production_3d_capture.gd -- <out_dir> [route]
##
## route: "l4" (default, res://levels/scenes/l4_first_cooperation.tscn) or
## "l10" (res://levels/scenes/l10_combination.tscn — multiple dividers/
## devices, the stress-test level).

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

var _out_dir: String
var _level: Node2D
var _bridge: LevelBridge3D

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("Usage: production_3d_capture.gd -- <out_dir> [route]")
		quit(1)
		return
	_out_dir = args[0]
	var route: String = args[1] if args.size() > 1 else "l4"
	DirAccess.make_dir_recursive_absolute(_out_dir)

	match route:
		"l10":
			await _run_l10()
		_:
			await _run_l4()

	print("Done, captured to %s" % _out_dir)
	quit(0)

## Every LevelRunner now builds its OWN production 3D presentation
## (bridge + lighting + camera) automatically in _ready() — see
## LevelRunner._activate_production_3d(). Building a second one here (the
## old behavior) stacked a second DirectionalLight on top of the first
## and blew the render out to near-white. Just use the one the level
## already built.
func _setup_bridge() -> void:
	_bridge = _level.get_bridge3d()

func _run_l4() -> void:
	var scene: PackedScene = load("res://levels/scenes/l4_first_cooperation.tscn")
	_level = scene.instantiate()
	root.add_child(_level)
	for i in 10:
		await process_frame

	var player: CharacterBody2D = _level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	var session: GameSession = _level.get("_session")

	# Beat: Player walks to the Plate and holds it (Door opens).
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(620, 510))
	for i in 78:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(620, 510))
	for i in 10:
		await physics_frame

	# Commit the loop: an Echo is born holding the Plate.
	session.commit_loop()
	for i in 8:
		await physics_frame

	# New live Player takes a different route toward the (now-open) Door.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(540, 610))
	for i in 60:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(540, 610))
	for i in 10:
		await physics_frame

	_setup_bridge()
	await _capture("l4_bridge_committed_echo_holds_plate")

	# Drive further through the open Door for a second beat.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(500, 640))
	for i in 90:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(500, 640))
	for i in 10:
		await physics_frame
	await _capture("l4_bridge_crossing_through_door")

func _run_l10() -> void:
	var scene: PackedScene = load("res://levels/scenes/l10_combination.tscn")
	_level = scene.instantiate()
	root.add_child(_level)
	for i in 10:
		await process_frame
	_setup_bridge()
	await _capture("l10_bridge_spawn")

func _capture(name: String) -> void:
	for i in 5:
		await process_frame
	var image := root.get_texture().get_image()
	var path := "%s/%s.png" % [_out_dir, name]
	image.save_png(path)
	print("Saved ", path)
