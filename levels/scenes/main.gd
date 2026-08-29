extends Node2D

## Campaign flow controller: level select -> play -> complete -> short
## resolve -> next unlocked level -> ... -> select again once the whole
## campaign is finished. CampaignRegistry owns order/scene paths;
## CampaignProgress owns unlock/completion state; this node only
## sequences them — it never touches a level's internal gameplay state.
##
## Each level is a standalone scene (freed and re-instantiated between
## plays), so nothing — Echoes, GameSession, Plate/Door/hazard state,
## current-loop recording — can leak from one level into the next.
##
## Dev-only (never reachable by a normal player action): F9 resets
## campaign progress, for repeatable local playtesting.

const LEVEL_SELECT_SCENE: PackedScene = preload("res://ui/level_select.tscn")
const MECHANIC_LAB_SCENE: PackedScene = preload("res://levels/scenes_lab/mechanic_lab.tscn")
const PROTOTYPE_SELECT_SCENE: PackedScene = preload("res://ui/prototype_select.tscn")
const DEBUG_INSPECTOR_SCENE: PackedScene = preload("res://ui/debug_timeline_inspector.tscn")
const ANOMALOUS_ECHO_LAB_SCENE: PackedScene = preload("res://levels/experiments/anomalous_echo_lab.tscn")
const HOME_SCENE: PackedScene = preload("res://ui/home.tscn")
const PAUSE_SCENE: PackedScene = preload("res://ui/pause_overlay.tscn")
const SETTINGS_SCENE: PackedScene = preload("res://ui/settings_overlay.tscn")
const MARKET_SCENE: PackedScene = preload("res://ui/market_overlay.tscn")
const CHAPTER_CARD_SCENE: PackedScene = preload("res://ui/chapter_card.tscn")
const CAMPAIGN_COMPLETE_SCENE: PackedScene = preload("res://ui/campaign_complete.tscn")
const COMPLETION_PAUSE_SECONDS := 0.7 # DESIGN.md completion target: ~0.4-0.8s, no cinematic.

var _progress: CampaignProgress
var _current_level: Node = null
var _select: CanvasLayer = null
var _home: CanvasLayer = null
var _campaign_complete: CanvasLayer = null

## V4.1 Phase 4/41 — pause ownership split: two independent reasons the
## game can be paused, combined rather than toggled, so a manual Pause and
## an OS background/foreground cycle can never leave the game stuck paused
## or double-unpaused. Effective pause is always `_manual_paused or
## _app_backgrounded`; only _update_pause() ever writes get_tree().paused.
var _manual_paused: bool = false
var _app_backgrounded: bool = false
var _pause_overlay: CanvasLayer = null
var _settings_overlay: CanvasLayer = null
var _settings_return: Callable = Callable()
var _market_overlay: CanvasLayer = null
var _market_return: Callable = Callable()

func _ready() -> void:
	_progress = CampaignProgress.load_or_default()
	_show_home()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F9:
		_progress.reset_campaign()
		if _select:
			_select.show_progress(_progress)
	elif event.keycode == KEY_F8:
		_open_mechanic_lab() # dev-only: not part of the player-facing campaign flow.
	elif event.keycode == KEY_F7:
		_open_prototype_select() # dev-only jump list into Campaign v3's prototype pool.
	elif event.keycode == KEY_F6:
		_toggle_debug_inspector() # dev-only read-only timeline/mechanic-state overlay.
	elif event.keycode == KEY_F5:
		_open_experiment_scene(ANOMALOUS_ECHO_LAB_SCENE) # dev-only, deliberately not in Prototype Select — see BACKLOG.md.

## Mobile lifecycle policy: pause the whole tree on real backgrounding,
## unpause on return. This is deliberately the simplest safe option — it
## freezes LoopClock/Echo playback/hazard phase/recording exactly where they
## were (no drift, no silent advancement, no accidental completion while
## backgrounded) rather than trying to simulate "what would have happened."
## Documented as an invariant in TECH.md.
##
## NOTIFICATION_APPLICATION_FOCUS_OUT only pauses on `OS.has_feature("mobile")`:
## on desktop (including the Godot editor's own Play window), OS/window-manager
## focus can shift for reasons that have nothing to do with the app actually
## backgrounding, and a FOCUS_OUT that never gets a matching FOCUS_IN would
## permanently pause the game — normal desktop/editor launch must never break.
## NOTIFICATION_APPLICATION_PAUSED (the real mobile OS background signal) and
## unpausing on FOCUS_IN/RESUMED are unconditional; unpausing is always safe.
##
## V4.1: this only ever writes _app_backgrounded and defers to
## _update_pause() for the actual get_tree().paused write, so it composes
## correctly with a simultaneous manual Pause (Phase 41) — backgrounding
## while manually paused, or manually pausing while already backgrounded,
## both resolve correctly without a stuck or double-unpause state.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if OS.has_feature("mobile"):
				_app_backgrounded = true
				_update_pause()
		NOTIFICATION_APPLICATION_PAUSED:
			_app_backgrounded = true
			_update_pause()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			_app_backgrounded = false
			_update_pause()

func _update_pause() -> void:
	# _notification() can fire (e.g. a startup focus-out) before this node is
	# actually inside the tree — a real crash found running the project live
	# this pass, not a hypothetical: get_tree() is null at that point.
	if is_inside_tree():
		get_tree().paused = _manual_paused or _app_backgrounded

func _show_home() -> void:
	if _current_level:
		_current_level.queue_free()
		_current_level = null
	if _select:
		_select.queue_free()
		_select = null
	if _campaign_complete:
		_campaign_complete.queue_free()
		_campaign_complete = null
	_home = HOME_SCENE.instantiate()
	add_child(_home)
	_home.continue_requested.connect(_on_home_continue)
	_home.levels_requested.connect(_on_home_levels)
	_home.settings_requested.connect(func() -> void: _open_settings_hiding(_home))
	_home.market_requested.connect(func() -> void: _open_market_hiding(_home))
	_home.show_progress(_progress)

func _on_home_continue(id: StringName) -> void:
	_home.queue_free()
	_home = null
	_play_level(id)

func _on_home_levels() -> void:
	_home.queue_free()
	_home = null
	_show_select()

func _show_select() -> void:
	if _current_level:
		_current_level.queue_free()
		_current_level = null
	if _home:
		_home.queue_free()
		_home = null
	if _campaign_complete:
		_campaign_complete.queue_free()
		_campaign_complete = null
	_select = LEVEL_SELECT_SCENE.instantiate()
	add_child(_select)
	_select.level_selected.connect(_on_level_selected)
	_select.home_requested.connect(_show_home)
	_select.show_progress(_progress)

func _on_level_selected(id: StringName) -> void:
	_select.queue_free()
	_select = null
	_play_level(id)

func _play_level(id: StringName) -> void:
	var path := CampaignRegistryFinal.scene_path_for(id)
	if path.is_empty():
		_show_select() # unknown id: fail safe back to select rather than crash.
		return
	var scene: PackedScene = load(path)
	_current_level = scene.instantiate()
	_current_level.level_finished.connect(_on_level_finished.bind(id))
	_current_level.exit_requested.connect(_show_select) # deliberately no mark_completed(): leaving early is not finishing.
	_current_level.pause_requested.connect(_request_manual_pause)
	add_child(_current_level)

## Manual Pause (Phase 4/12/15) — distinct from _app_backgrounded, see
## _notification()/_update_pause(). The overlay is purely presentational;
## it owns no pause state of its own.
func _request_manual_pause() -> void:
	if _manual_paused:
		return
	_manual_paused = true
	_update_pause()
	_pause_overlay = PAUSE_SCENE.instantiate()
	add_child(_pause_overlay)
	_pause_overlay.resume_requested.connect(_resume_from_pause)
	_pause_overlay.restart_requested.connect(_on_pause_restart)
	_pause_overlay.levels_requested.connect(_on_pause_levels)
	_pause_overlay.settings_requested.connect(func() -> void: _open_settings_hiding(_pause_overlay))

func _resume_from_pause() -> void:
	_manual_paused = false
	_update_pause()
	if _pause_overlay:
		_pause_overlay.queue_free()
		_pause_overlay = null

func _on_pause_restart() -> void:
	_resume_from_pause()
	if _current_level and _current_level.has_method("get_session"):
		_current_level.get_session().full_restart()

func _on_pause_levels() -> void:
	_manual_paused = false
	_update_pause()
	if _pause_overlay:
		_pause_overlay.queue_free()
		_pause_overlay = null
	_show_select()

## Shared by Home and Pause: hide (don't free) the caller, show Settings on
## top, and restore the caller's visibility on close — avoids rebuilding
## Home/re-instancing Pause just to open/close Settings, and Settings never
## needs to know which context it was opened from.
func _open_settings_hiding(caller: CanvasLayer) -> void:
	caller.visible = false
	_settings_return = func() -> void: caller.visible = true
	_settings_overlay = SETTINGS_SCENE.instantiate()
	_settings_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_settings_overlay)
	_settings_overlay.closed.connect(_close_settings)

func _close_settings() -> void:
	_settings_overlay.queue_free()
	_settings_overlay = null
	if _settings_return.is_valid():
		_settings_return.call()

## Market is reachable from Home (section 65 — available from the start,
## no campaign-progress gate). Same hide-caller/restore-on-close pattern as
## Settings; Market never needs to know it was opened from Home.
func _open_market_hiding(caller: CanvasLayer) -> void:
	caller.visible = false
	_market_return = func() -> void: caller.visible = true
	_market_overlay = MARKET_SCENE.instantiate()
	_market_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_market_overlay)
	_market_overlay.closed.connect(_close_market)

func _close_market() -> void:
	_market_overlay.queue_free()
	_market_overlay = null
	if _market_return.is_valid():
		_market_return.call()

## PHASE 9 — Mechanic Lab: development-only sandbox showing every accepted
## mechanic in one walkthrough, reachable by F8 from anywhere (select or
## mid-level). Deliberately bypasses CampaignRegistry/CampaignProgress
## entirely — it is not a campaign level, has no id in the player-facing
## progression, and never calls mark_completed(). Reuses the same
## LevelRunner contract (level_finished/exit_requested) as real levels
## purely because that contract already does exactly what's needed here:
## tear down cleanly and hand control back.
func _open_mechanic_lab() -> void:
	if _select:
		_select.queue_free()
		_select = null
	if _home:
		_home.queue_free()
		_home = null
	if _current_level:
		_current_level.queue_free()
		_current_level = null
	var lab: Node = MECHANIC_LAB_SCENE.instantiate()
	lab.level_finished.connect(func() -> void: _close_mechanic_lab(lab))
	lab.exit_requested.connect(func() -> void: _close_mechanic_lab(lab))
	_current_level = lab
	add_child(lab)

## PHASE 26 — dev-only debug timeline inspector: one persistent overlay
## instance, toggled by F6, re-attached to whatever level is currently
## running each time it's shown. Never visible unless explicitly toggled.
var _debug_inspector: CanvasLayer = null

func _toggle_debug_inspector() -> void:
	if _debug_inspector == null:
		_debug_inspector = DEBUG_INSPECTOR_SCENE.instantiate()
		add_child(_debug_inspector)
	_debug_inspector.visible = not _debug_inspector.visible
	if _debug_inspector.visible and _current_level is LevelRunner:
		var runner: LevelRunner = _current_level
		_debug_inspector.attach(runner, runner.get_session())

func _close_mechanic_lab(lab: Node) -> void:
	if _current_level == lab:
		_current_level = null
	lab.queue_free()
	_show_select()

## Generic dev-only sandbox opener shared by anything that (like the
## Mechanic Lab) needs to bypass CampaignRegistry/CampaignProgress
## entirely and just tear down cleanly back to select when finished/exited.
func _open_experiment_scene(scene: PackedScene) -> void:
	if _select:
		_select.queue_free()
		_select = null
	if _home:
		_home.queue_free()
		_home = null
	if _current_level:
		_current_level.queue_free()
		_current_level = null
	var experiment: Node = scene.instantiate()
	experiment.level_finished.connect(func() -> void: _close_mechanic_lab(experiment))
	experiment.exit_requested.connect(func() -> void: _close_mechanic_lab(experiment))
	_current_level = experiment
	add_child(experiment)

## Phase 11/15 — dev-only entry into Campaign v3's prototype pool. Same
## bypass-CampaignProgress reasoning as the Mechanic Lab: these are
## candidates, not shipped content, so no unlock/completion state.
var _prototype_select: CanvasLayer = null

func _open_prototype_select() -> void:
	if _select:
		_select.queue_free()
		_select = null
	if _home:
		_home.queue_free()
		_home = null
	if _current_level:
		_current_level.queue_free()
		_current_level = null
	_prototype_select = PROTOTYPE_SELECT_SCENE.instantiate()
	add_child(_prototype_select)
	_prototype_select.level_selected.connect(_on_prototype_selected)
	_prototype_select.closed.connect(_show_select)

func _on_prototype_selected(id: StringName) -> void:
	if _prototype_select:
		_prototype_select.queue_free()
		_prototype_select = null
	var path := CampaignRegistryV3.scene_path_for(id)
	if path.is_empty():
		_show_select()
		return
	var scene: PackedScene = load(path)
	_current_level = scene.instantiate()
	_current_level.level_finished.connect(_open_prototype_select) # loop back to the jump list, not the real campaign.
	_current_level.exit_requested.connect(_open_prototype_select)
	add_child(_current_level)

func _on_level_finished(id: StringName) -> void:
	_progress.mark_completed(id)
	await get_tree().create_timer(COMPLETION_PAUSE_SECONDS).timeout
	var next_id := CampaignRegistryFinal.next_after(id)
	if next_id == &"":
		_show_campaign_complete() # V4.2 Phase 30: intentional end state, not a silent drop to Select.
		return

	_current_level.queue_free()
	_current_level = null

	var from_chapter := CampaignRegistryFinal.chapter_for(id)
	var to_chapter := CampaignRegistryFinal.chapter_for(next_id)
	if from_chapter != to_chapter:
		var card: CanvasLayer = CHAPTER_CARD_SCENE.instantiate()
		add_child(card)
		await card.show_chapter(to_chapter)
		card.queue_free()

	_play_level(next_id)

func _show_campaign_complete() -> void:
	if _current_level:
		_current_level.queue_free()
		_current_level = null
	_campaign_complete = CAMPAIGN_COMPLETE_SCENE.instantiate()
	add_child(_campaign_complete)
	_campaign_complete.levels_requested.connect(_on_campaign_complete_levels)
	_campaign_complete.home_requested.connect(_on_campaign_complete_home)
	_campaign_complete.show_progress(_progress)

func _on_campaign_complete_levels() -> void:
	if _campaign_complete:
		_campaign_complete.queue_free()
		_campaign_complete = null
	_show_select()

func _on_campaign_complete_home() -> void:
	if _campaign_complete:
		_campaign_complete.queue_free()
		_campaign_complete = null
	_show_home()
