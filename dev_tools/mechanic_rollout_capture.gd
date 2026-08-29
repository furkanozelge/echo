extends SceneTree

## Safe Godot-viewport-only capture of real campaign levels covering the
## newly-rolled-out hazard/window/sensor/one-way 3D presentation. Reuses
## each level's OWN production bridge (LevelRunner._activate_production_3d()
## already builds one automatically) — never builds a second bridge/
## light/camera stack, same rule dev_tools/hero_screen_capture.gd follows.
##
## Usage (must run WITHOUT --headless — headless uses a dummy rendering
## driver and produces blank frames):
##   godot --path . --script dev_tools/mechanic_rollout_capture.gd -- <out_dir> [route_key]

const ROUTES := {
	"v2_l9_laser": "res://levels/scenes_v2/v2_l9_hazard.tscn",
	"v3_l5_movinglaser": "res://levels/scenes_v3/v3_l5_movinglaser_intro.tscn",
	"v3_l15_closingwall": "res://levels/scenes_v3/v3_l15_closingwall_intro.tscn",
	"v3_l17_movingobstacle": "res://levels/scenes_v3/v3_l17_movingobstacle_intro.tscn",
	"v3_l14_rotating": "res://levels/scenes_v3/v3_l14_rotating_job.tscn",
	"v2_l7_window": "res://levels/scenes_v2/v2_l7_window.tscn",
	"v3_l1_sensor": "res://levels/scenes_v3/v3_l1_sensor_intro.tscn",
	"v3_l4_oneway": "res://levels/scenes_v3/v3_l4_oneway_echo.tscn",
	"v3_l22_oneway_two": "res://levels/scenes_v3/v3_l22_oneway_two_echoes.tscn",
	"v3_l12_capstone": "res://levels/scenes_v3/v3_l12_capstone.tscn",
}

var _out_dir: String

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() > 0 else "dev_tools/captures/mechanic_rollout"
	DirAccess.make_dir_recursive_absolute(_out_dir)

	var only: String = args[1] if args.size() > 1 else ""
	for route_name in ROUTES:
		if only != "" and route_name != only:
			continue
		await _capture(route_name, ROUTES[route_name])

	print("Done, captured to %s" % _out_dir)
	quit(0)

func _capture(route_name: String, scene_path: String) -> void:
	var scene: PackedScene = load(scene_path)
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	# Let the authoritative clock run forward a while so tick-driven
	# hazards (lasers, moving obstacles, rotating arms, cycling walls)
	# are caught mid-cycle rather than frozen at their tick-0 rest state.
	for i in 150:
		await physics_frame
	for i in 5:
		await process_frame

	root.get_texture().get_image().save_png("%s/%s.png" % [_out_dir, route_name])
	print("Saved %s.png" % route_name)

	level.queue_free()
	for i in 3:
		await process_frame
