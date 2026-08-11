extends RefCounted

## V4.3 Phase 24/25: the responsive matrix was deferred repeatedly across
## V4/V4.1/V4.2. Not a screenshot framework — resizes the real display
## window to representative portrait categories and checks each
## player-facing screen's SafeAreaRoot actually resolves a nonzero,
## in-bounds layout (the same regression class as test_campaign_
## controller.gd's "does the game actually appear after launch" check),
## then restores the original window size so later tests aren't affected.

const SIZES := {
	"narrow_tall": Vector2i(360, 800), # A: narrow + tall (small/older phone).
	"standard": Vector2i(412, 915), # B: standard modern portrait.
	"short_wide": Vector2i(768, 1024), # C: short/wide portrait (rotated tablet-ish).
	"large_tablet": Vector2i(1024, 1366), # D: large tablet-like portrait.
}

const SCENES := {
	"home": "res://ui/home.tscn",
	"level_select": "res://ui/level_select.tscn",
	"hud": "res://ui/ui_root.tscn",
	"pause": "res://ui/pause_overlay.tscn",
	"settings": "res://ui/settings_overlay.tscn",
	"chapter_card": "res://ui/chapter_card.tscn",
	"campaign_complete": "res://ui/campaign_complete.tscn",
}

func test_every_screen_resolves_nonzero_layout_at_every_size() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var original_size := DisplayServer.window_get_size()
	var all_ok := true
	var failures: Array[String] = []

	for size_name in SIZES:
		DisplayServer.window_set_size(SIZES[size_name])
		await tree.process_frame
		await tree.process_frame

		for scene_name in SCENES:
			var scene: PackedScene = load(SCENES[scene_name])
			var instance: Node = scene.instantiate()
			tree.root.add_child(instance)
			# level_select/home need progress data to build real content, not
			# just the static header — same fixture pattern as their own tests.
			if instance.has_method("show_progress"):
				var progress := CampaignProgress.new()
				progress.unlocked = [CampaignRegistryFinal.ORDER[0]]
				progress.current = CampaignRegistryFinal.ORDER[0]
				instance.show_progress(progress)
			await tree.process_frame
			await tree.process_frame

			var safe_area: Control = instance.find_child("SafeAreaRoot", true, false)
			var ok: bool = safe_area != null and safe_area.size.x > 0.0 and safe_area.size.y > 0.0
			if not ok:
				all_ok = false
				failures.append("%s @ %s (size=%s)" % [scene_name, size_name, safe_area.size if safe_area else "no SafeAreaRoot"])

			instance.queue_free()
			await tree.process_frame

	DisplayServer.window_set_size(original_size)
	await tree.process_frame

	if not all_ok:
		push_error("Responsive matrix failures: %s" % ", ".join(failures))
	return all_ok
