extends RefCounted

## Reaching Exit previously froze the Player with zero visual feedback,
## which reads exactly like the game hanging. This proves the HUD now shows
## a clear completion indicator instead of just going quiet.
##
## HUD has no explicit _ready() override (only @onready vars), so unlike
## Door/PressurePlate in other tests, it must actually enter a live
## SceneTree for those to resolve — added to root and freed afterward.

const HUD_SCENE: PackedScene = preload("res://ui/hud.tscn")

func test_complete_label_hidden_until_level_completed() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var hud: Control = HUD_SCENE.instantiate()
	tree.root.add_child(hud)
	await tree.process_frame

	var complete_label: Label = hud.get_node("CompleteLabel")
	var hidden_before: bool = not complete_label.visible

	var session := GameSession.new()
	session.start_level()
	hud.bind_session(session)
	var still_hidden_after_bind: bool = not complete_label.visible

	session.complete_level()
	var visible_after_completion: bool = complete_label.visible

	session.free()
	hud.queue_free()
	await tree.process_frame

	return hidden_before and still_hidden_after_bind and visible_after_completion

## V4 regression guard: the completion label's scale/fade-in tween was
## previously stranded as dead code after a `return` statement (moved to
## the wrong function during a refactor) and never actually ran — visible
## flipped true instantly with no animation. Confirms the tween is now
## really wired: scale starts compressed and visibly grows within a few
## frames, not staying frozen at its initial value.
func test_completion_label_actually_animates_not_just_becomes_visible() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var hud: Control = HUD_SCENE.instantiate()
	tree.root.add_child(hud)
	await tree.process_frame

	var complete_label: Label = hud.get_node("CompleteLabel")

	var session := GameSession.new()
	session.start_level()
	hud.bind_session(session)
	session.complete_level()
	var scale_immediately_after: float = complete_label.scale.x

	for i in range(6):
		await tree.process_frame
	var scale_after_a_few_frames: float = complete_label.scale.x

	session.free()
	hud.queue_free()
	await tree.process_frame

	# Starts compressed (0.7) and must have visibly grown toward 1.0 —
	# a frozen/dead tween would leave both readings identical at 0.7.
	return scale_immediately_after < 0.9 and scale_after_a_few_frames > scale_immediately_after

## V4.1 Reduced Motion (Phase 7/44): the scale-pop is decorative and must
## be skippable, but the fade-in (a real state change: label becomes
## visible) must remain — proves reduced motion doesn't make the
## completion state invisible.
func test_reduced_motion_skips_scale_pop_but_keeps_fade() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var hud: Control = HUD_SCENE.instantiate()
	tree.root.add_child(hud)
	await tree.process_frame

	var complete_label: Label = hud.get_node("CompleteLabel")
	var previous: bool = AppSettings.settings.reduced_motion
	AppSettings.settings.reduced_motion = true

	var session := GameSession.new()
	session.start_level()
	hud.bind_session(session)
	session.complete_level()
	var scale_immediately_after: float = complete_label.scale.x
	var alpha_immediately_after: float = complete_label.modulate.a

	for i in range(6):
		await tree.process_frame
	var alpha_after_a_few_frames: float = complete_label.modulate.a

	AppSettings.settings.reduced_motion = previous
	session.free()
	hud.queue_free()
	await tree.process_frame

	# No pop: scale already at 1.0 from the very first frame.
	# Fade still happens: alpha starts near 0 and visibly rises.
	return is_equal_approx(scale_immediately_after, 1.0) \
		and alpha_immediately_after < 0.3 and alpha_after_a_few_frames > alpha_immediately_after

func test_complete_label_hides_again_on_full_restart() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var hud: Control = HUD_SCENE.instantiate()
	tree.root.add_child(hud)
	await tree.process_frame

	var complete_label: Label = hud.get_node("CompleteLabel")

	var session := GameSession.new()
	session.start_level()
	hud.bind_session(session)
	session.complete_level()
	var visible_after_completion: bool = complete_label.visible

	session.full_restart()
	var hidden_after_restart: bool = not complete_label.visible

	session.free()
	hud.queue_free()
	await tree.process_frame

	return visible_after_completion and hidden_after_restart
