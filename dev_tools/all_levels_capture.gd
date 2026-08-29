extends SceneTree

## Campaign-wide capture: every LIVE level in CampaignRegistryFinal.ORDER
## (all 26, no sample substitution), each rendered at its real production
## 3D presentation (LevelBridge3D/CameraRig3D/StudioLighting3D — the
## level's own scene builds these itself in _ready(), same as every other
## real-level capture this project uses), at its initial spawn state.
##
## Usage: godot --path . --script dev_tools/all_levels_capture.gd -- <out_dir>

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "dev_tools/captures/campaign_redesign"
	DirAccess.make_dir_recursive_absolute(out_dir)

	var Registry = load("res://levels/campaign_registry_final.gd")
	var shots: Array[String] = []
	for id in Registry.ORDER:
		var scene_path: String = Registry.SCENES.get(id, "")
		if scene_path == "":
			continue
		var scene: PackedScene = load(scene_path)
		var level: Node2D = scene.instantiate()
		root.add_child(level)
		for i in 14:
			await process_frame
		var image := root.get_texture().get_image()
		var out_path: String = "%s/level_%s.png" % [out_dir, id]
		image.save_png(out_path)
		shots.append(out_path)
		print("Captured %s -> %s" % [id, out_path])
		level.queue_free()
		await process_frame
		await process_frame

	print("Done. %d levels captured." % shots.size())
	quit(0)
