extends SceneTree

## DEV-ONLY: places a live Player beside 3 EchoPlayback instances at
## decreasing age_alpha_scale (1.0/0.66/0.33, matching LevelRunner's own
## rank formula) so Player-vs-Echo hierarchy and Echo age fade can be QA'd
## directly without a scripted gameplay route.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("Usage: multi_echo_capture.gd -- <out.png>")
		quit(1)
		return
	var out_path: String = args[0]

	await process_frame

	var bg := ColorRect.new()
	bg.color = Palette.BACKGROUND
	bg.size = Vector2(1080, 1920)
	root.add_child(bg)

	var player_scene: PackedScene = load("res://player/player.tscn")
	var player: CharacterBody2D = player_scene.instantiate()
	player.position = Vector2(200, 400)
	root.add_child(player)

	var echo_scene: PackedScene = load("res://timeline/echo_playback.tscn")
	var positions := [Vector2(450, 400), Vector2(700, 400), Vector2(950, 400)]
	var ages := [1.0, 0.66, 0.33]
	for i in 3:
		var echo: Area2D = echo_scene.instantiate()
		root.add_child(echo)
		var frames := PackedVector2Array()
		frames.append(positions[i])
		frames.append(positions[i] + Vector2(20, -10)) # 2 frames so facing resolves to something non-zero.
		echo.set_recording(frames)
		echo.set_age_alpha_scale(ages[i])

	for i in 20:
		await process_frame

	var image := root.get_texture().get_image()
	var err := image.save_png(out_path)
	if err != OK:
		push_error("save_png failed: %d" % err)
		quit(1)
		return
	print("Saved %s" % out_path)
	quit(0)
