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
const COMPLETION_PAUSE_SECONDS := 0.7 # DESIGN.md completion target: ~0.4-0.8s, no cinematic.

var _progress: CampaignProgress
var _current_level: Node = null
var _select: CanvasLayer = null

func _ready() -> void:
	_progress = CampaignProgress.load_or_default()
	_show_select()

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
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if OS.has_feature("mobile"):
				get_tree().paused = true
		NOTIFICATION_APPLICATION_PAUSED:
			get_tree().paused = true
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			get_tree().paused = false

func _show_select() -> void:
	if _current_level:
		_current_level.queue_free()
		_current_level = null
	_select = LEVEL_SELECT_SCENE.instantiate()
	add_child(_select)
	_select.level_selected.connect(_on_level_selected)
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
	add_child(_current_level)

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
		_show_select() # whole campaign finished for now; select shows full completion.
	else:
		_current_level.queue_free()
		_current_level = null
		_play_level(next_id)
