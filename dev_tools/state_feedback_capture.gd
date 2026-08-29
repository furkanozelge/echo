extends SceneTree

## Safe Godot-viewport captures of real dynamic gameplay states (Round 3
## dynamic-state QA) — the SAFE/WARNING/ACTIVE tick-driven Timed Laser
## phases specifically, which the static mechanic-rollout captures only
## ever caught at their initial (SAFE) tick offset.
##
## Usage (must run WITHOUT --headless):
##   godot --path . --script dev_tools/state_feedback_capture.gd -- <out_dir>

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "dev_tools/captures/visual_overhaul/states"
	DirAccess.make_dir_recursive_absolute(out_dir)

	var scene: PackedScene = load("res://levels/scenes_v2/v2_l9_hazard.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame

	await _capture(out_dir, "timed_laser_inactive") # tick 0, still SAFE (safe_ticks=180).

	for i in 215: # past safe_ticks(180)+warning_ticks(30) -> ACTIVE.
		await physics_frame
	await _capture(out_dir, "timed_laser_active")

	level.queue_free()
	for i in 3:
		await process_frame

	print("Done, captured to %s" % out_dir)
	quit(0)

func _capture(out_dir: String, name: String) -> void:
	for i in 5:
		await process_frame
	var image := root.get_texture().get_image()
	var path := "%s/%s.png" % [out_dir, name]
	image.save_png(path)
	print("Saved ", path)
