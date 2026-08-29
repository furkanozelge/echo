extends SceneTree

## Round-3 art-direction pass: same real level/beat as before, but with
## the recalibrated (toned-down) depth/camera/light/material values, plus
## a presentation-only Plate bay (two extra Wall3D masses framing the
## real Plate — visual only, no collision change) since l4's actual 2D
## data has no such architecture and the target explicitly does.
##
## Usage: godot --path . --script dev_tools/hero_screen_capture.gd -- <out_dir>

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "dev_tools/screenshots/hero"
	DirAccess.make_dir_recursive_absolute(out_dir)

	var scene: PackedScene = load("res://levels/scenes/l4_first_cooperation.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	var player: CharacterBody2D = level.get("_player")
	var input: MovementInput = player.get_node("MovementInput")
	var session: GameSession = level.get("_session")
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(620, 510))
	for i in 78:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(620, 510))
	for i in 10:
		await physics_frame
	session.commit_loop()
	for i in 8:
		await physics_frame
	# Move the LIVE player away from the Plate/Echo this time (beat ends
	# up top-left-ish) so the hero shot shows Player + Plate + Echo + Door
	# + Exit all clearly separated, not overlapping.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(500, 500), Vector2(480, 460))
	for i in 40:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(480, 460))
	for i in 10:
		await physics_frame
	# Straight-up-only nudge so the Player's final FACING locks to "up"
	# (matching the target reference's own pose) instead of holding the
	# previous diagonal drag's direction — Player3D's silhouette is
	# deliberately asymmetric front-to-back, so a diagonal facing angle
	# foreshortens it into a thin off-axis sliver at art-direction review
	# time. Needs a real, sustained drag (a tiny one didn't clear
	# MovementInput's velocity threshold) — pull further than we want to
	# actually move, then walk back down by the same amount so the net
	# displacement is ~0 but the LAST held direction is unambiguously up.
	TouchInputSimulator.press_and_hold_drag(input, Vector2(480, 460), Vector2(480, 400))
	for i in 18:
		await physics_frame
	TouchInputSimulator.release(input, Vector2(480, 400))
	for i in 6:
		await physics_frame

	# The level built its OWN production 3D presentation automatically in
	# _ready() (LevelRunner._activate_production_3d()) — reuse it rather
	# than building a second LevelBridge3D + StudioLighting3D + Camera3D
	# on top, which previously stacked a second DirectionalLight and blew
	# the render out to near-white.
	var bridge: LevelBridge3D = level.get_bridge3d()

	# Presentation-only Plate bay (see class docstring) — find the real
	# Plate's 2D position via the same duck-typed script-path match the
	# bridge itself uses, then frame it with two extra Wall3D masses.
	var plate_pos_2d: Vector2 = Vector2.ZERO
	for child in level.get_children():
		var s: Script = child.get_script()
		if s != null and s.resource_path == "res://interactions/pressure_plate.gd":
			plate_pos_2d = child.position
			break
	var arena: Rect2 = bridge.get_arena_rect()
	var bay_left: float = plate_pos_2d.x - 165.0
	var bay_top: float = plate_pos_2d.y - 130.0
	var bay_bottom: float = plate_pos_2d.y + 130.0
	var arena_center: Vector2 = arena.get_center()
	# C-shaped pocket opening LEFT, matching the target's bay. Only the top
	# and bottom legs are built — they run all the way to the arena edge so
	# the BOARD'S OWN right wall closes the pocket. Adding a separate right
	# leg instead pushed a slab past the board silhouette (Wall3D widens
	# visual thickness, so an inset leg still overhangs) and read as a
	# structure bolted on beside the board rather than carved out of it.
	var span_x: float = arena.end.x - bay_left
	var t: float = LevelBridge3D.WALL_THICKNESS
	bridge.add_child(Wall3D.build(Vector2(span_x, t), Vector2(bay_left + span_x * 0.5, bay_top) - arena_center))
	bridge.add_child(Wall3D.build(Vector2(span_x, t), Vector2(bay_left + span_x * 0.5, bay_bottom) - arena_center))

	# Floor engravings, derived from the level's own divider/Exit geometry.
	var exit_pos_2d := Vector2(arena.get_center().x, arena.end.y)
	for child in level.get_children():
		var es: Script = child.get_script()
		if es != null and es.resource_path == "res://interactions/exit.gd":
			exit_pos_2d = child.position
			break
	bridge.add_child(FloorGrooves3D.build(arena, 1050.0, arena.get_center().x, exit_pos_2d, arena_center))

	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("%s/hero_3d.png" % out_dir)
	print("Saved hero_3d.png")
	quit(0)
