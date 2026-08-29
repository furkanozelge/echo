extends RefCounted

## The M6 feedback pass gives loop-commit, death, and manual-reset each a
## distinct flash color on the same ResetFlash rect, and wires a Restart
## button straight to full_restart(). Proves the right color fires for
## the right event, and that a death is never double-flashed.

const HUD_SCENE: PackedScene = preload("res://ui/hud.tscn")

func _bound_hud(tree: SceneTree) -> Dictionary:
	var hud: Control = HUD_SCENE.instantiate()
	tree.root.add_child(hud)
	await tree.process_frame
	var session := GameSession.new()
	session.loop_duration_ticks = 5
	session.start_level()
	hud.bind_session(session)
	return {"hud": hud, "session": session}

## V4: loop-commit now flashes Palette.PLAYER (was leftover neon cyan from
## the rejected V1 direction — see docs/DESIGN.md's V4 section).
## Visual product pass: navy PLAYER at the old 0.35 flash alpha read as a
## grey/disabled dim over the whole board, not "time folded" -- switched
## to EXIT_MINT (the game's existing temporal/Echo color) at a much lower
## alpha so Loop commit reads as a brief local pulse instead of a modal
## wash. Test updated to match; the flash mechanism and its trigger are
## unchanged.
func test_loop_committed_flashes_echo_temporal_family() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var rig := await _bound_hud(tree)
	var hud: Control = rig.hud
	var session: GameSession = rig.session
	var flash: ColorRect = hud.get_node("ResetFlash")

	for i in range(5):
		session.advance_tick(Vector2.ZERO) # commits at tick 5.
	var color_after_commit: Color = flash.color

	session.free()
	hud.queue_free()
	await tree.process_frame
	return is_equal_approx(color_after_commit.r, Palette.EXIT_MINT.r) \
		and is_equal_approx(color_after_commit.g, Palette.EXIT_MINT.g) \
		and is_equal_approx(color_after_commit.b, Palette.EXIT_MINT.b) \
		and color_after_commit.a > 0.0

func test_manual_retry_flashes_neutral_white() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var rig := await _bound_hud(tree)
	var hud: Control = rig.hud
	var session: GameSession = rig.session
	var flash: ColorRect = hud.get_node("ResetFlash")

	session.retry_current_loop() # not die_and_retry -> no player_died first.
	var color: Color = flash.color

	session.free()
	hud.queue_free()
	await tree.process_frame
	return is_equal_approx(color.r, 1.0) and is_equal_approx(color.g, 1.0) and is_equal_approx(color.b, 1.0)

## Visual product pass: death used to flash the same full-board ResetFlash
## rect (recolored to Palette.HAZARD) that loop-commit/manual-reset share —
## at any real alpha that reads as "the whole screen turned red," an
## arcade wash the brief explicitly rejected in favor of LOCAL feedback
## only (DeathBurst3D — a coral ring rendered at the death position, see
## levels/level_runner.gd's _on_player_died). The board-wide flash is now
## skipped entirely for death, so this proves the OPPOSITE of the old
## behavior: a death leaves the flash rect fully transparent, not tinted.
func test_hazard_death_does_not_flash_the_whole_board() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var rig := await _bound_hud(tree)
	var hud: Control = rig.hud
	var session: GameSession = rig.session
	var flash: ColorRect = hud.get_node("ResetFlash")

	session.die_and_retry()
	var color: Color = flash.color

	session.free()
	hud.queue_free()
	await tree.process_frame
	return is_equal_approx(color.a, 0.0)

## A death must never leave a stale "next reset is a death" flag lying
## around: the retry immediately following die_and_retry() consumes it,
## so a SUBSEQUENT unrelated manual retry flashes neutral again.
func test_death_flag_does_not_leak_into_the_next_unrelated_retry() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var rig := await _bound_hud(tree)
	var hud: Control = rig.hud
	var session: GameSession = rig.session
	var flash: ColorRect = hud.get_node("ResetFlash")

	session.die_and_retry()
	session.retry_current_loop() # unrelated manual retry right after.
	var color: Color = flash.color

	session.free()
	hud.queue_free()
	await tree.process_frame
	return is_equal_approx(color.r, 1.0) and is_equal_approx(color.g, 1.0) and is_equal_approx(color.b, 1.0)

## V4.1: Restart/Levels buttons moved out of the permanent HUD into the
## Pause overlay (see tests/test_pause_overlay.gd) — HUD no longer owns a
## RestartButton at all, so this test moved with the button.
func test_pause_button_emits_pause_requested() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var rig := await _bound_hud(tree)
	var hud: Control = rig.hud
	var session: GameSession = rig.session
	var button: Button = hud.get_node("PauseButton")

	var requested := []
	hud.pause_requested.connect(func() -> void: requested.append(true))
	button.pressed.emit()
	var ok: bool = requested.size() == 1

	session.free()
	hud.queue_free()
	await tree.process_frame
	return ok
