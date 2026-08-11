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
const COMPLETION_PAUSE_SECONDS := 0.7 # DESIGN.md completion target: ~0.4-0.8s, no cinematic.

var _progress: CampaignProgress
var _current_level: Node = null
var _select: CanvasLayer = null

func _ready() -> void:
	_progress = CampaignProgress.load_or_default()
	_show_select()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		_progress.reset_campaign()
		if _select:
			_select.show_progress(_progress)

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
	var path := CampaignRegistryV2.scene_path_for(id)
	if path.is_empty():
		_show_select() # unknown id: fail safe back to select rather than crash.
		return
	var scene: PackedScene = load(path)
	_current_level = scene.instantiate()
	_current_level.level_finished.connect(_on_level_finished.bind(id))
	_current_level.exit_requested.connect(_show_select) # deliberately no mark_completed(): leaving early is not finishing.
	add_child(_current_level)

func _on_level_finished(id: StringName) -> void:
	_progress.mark_completed(id)
	await get_tree().create_timer(COMPLETION_PAUSE_SECONDS).timeout
	var next_id := CampaignRegistryV2.next_after(id)
	if next_id == &"":
		_show_select() # whole campaign finished for now; select shows full completion.
	else:
		_current_level.queue_free()
		_current_level = null
		_play_level(next_id)
