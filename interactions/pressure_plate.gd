class_name PressurePlate
extends Area2D

## ANY-actor pressure plate: active while at least one compatible actor
## (Player or Echo) occupies it. Detects CharacterBody2D actors (Player) via
## body_entered/exited and Area2D actors (Echo) via area_entered/exited —
## no string/tag checks, just the PlayerBody/EchoSensor collision layers.
##
## A simple functional puzzle object, not an "energy reactor": inactive is
## a quiet outlined pad, active is a clean flat fill plus a small one-shot
## depress/scale response — no glow, no expanding energy ring.
##
## actor_filter (M8's one new primitive): restricts WHICH kind of actor can
## activate this plate. Player arrives via body_entered/exited (PlayerBody
## layer, CharacterBody2D); Echo arrives via area_entered/exited (EchoSensor
## layer, Area2D) — the two are already structurally distinguishable by
## which signal fires, so filtering is just ignoring the disallowed one.
## PLAYER_ONLY/ECHO_ONLY create a genuinely new temporal decision: this job
## can only be done by a specific kind of self, so occupancy alone is never
## enough — planning WHO stands here matters, not just WHEN.

signal activated
signal deactivated

enum ActorFilter { ANY, PLAYER_ONLY, ECHO_ONLY }

@export var radius: float = 40.0
@export var actor_filter: ActorFilter = ActorFilter.ANY

const INTERACTIVE_COLOR := Color(0.851, 0.557, 0.298) # DESIGN.md interactive accent #D98E4C.
const INACTIVE_RING_COLOR := Color(0.541, 0.506, 0.443) # muted text family.
const PLAYER_COLOR := Palette.PLAYER # matches PlayerVisual — reuses the Player's own solid-fill language.
const ECHO_MARK_COLOR := Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, 0.5) # matches EchoVisual's outline language.
const PRESS_DURATION := 0.12

var is_active: bool = false
var _occupant_count: int = 0
var _t: float = 0.0
var _press_scale: float = 1.0 # briefly dips below 1.0 on activation, like a physical depress.
var _rejection_t: float = -1.0 # -1 idle; counts up from 0 on a wrong-actor touch (V5 Phase 7).
const REJECTION_DURATION := 0.22

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)

func _process(delta: float) -> void:
	_t += delta
	if _rejection_t >= 0.0:
		_rejection_t += delta
		if _rejection_t > REJECTION_DURATION:
			_rejection_t = -1.0
	queue_redraw()

## V5 Phase 7: the wrong actor touching an actor-filtered plate must not
## silently do nothing — that reads as broken, per direct human feedback.
## A small non-punishing "blocked" response: a weaker/quicker squeeze than
## a real press (never a full depress — this never activates), plus the
## actor-mark motif briefly reads stronger, hinting "this wants the OTHER
## actor" without text. No haptic — see GameHaptics.pulse's own Echo-source
## rule; here it's the Player being refused, and a device buzz on failure
## would read as punishment, not information.
func _play_rejection(source: StringName) -> void:
	_rejection_t = 0.0
	if is_inside_tree():
		_press_scale = 0.94
		var tween := create_tween()
		tween.tween_property(self, "_press_scale", 1.0, REJECTION_DURATION * 0.7) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	GameAudio.play(&"blocked", source)

func _on_body_entered(_body: Node2D) -> void:
	if actor_filter == ActorFilter.ECHO_ONLY:
		_play_rejection(&"player")
		return
	_change_occupants(1, &"player")

func _on_body_exited(_body: Node2D) -> void:
	if actor_filter == ActorFilter.ECHO_ONLY:
		return
	_change_occupants(-1, &"player")

func _on_area_entered(_area: Area2D) -> void:
	if actor_filter == ActorFilter.PLAYER_ONLY:
		_play_rejection(&"echo")
		return
	_change_occupants(1, &"echo")

func _on_area_exited(_area: Area2D) -> void:
	if actor_filter == ActorFilter.PLAYER_ONLY:
		return
	_change_occupants(-1, &"echo")

## Authoritative reset for loop boundaries: GAME.md's reset contract requires
## plates to "reset/recompute" at every loop start, not just react to
## whichever exit signal happens to arrive. Occupancy is re-established fresh
## as bodies/echoes re-enter during the new loop.
func force_reset() -> void:
	_occupant_count = 0
	if is_active:
		is_active = false
		_press_scale = 1.0
		queue_redraw()
		deactivated.emit()

func _change_occupants(delta: int, source: StringName = &"player") -> void:
	_occupant_count = maxi(_occupant_count + delta, 0)
	var should_be_active := _occupant_count > 0
	if should_be_active == is_active:
		return
	is_active = should_be_active
	queue_redraw()
	if is_active:
		_play_press_response()
		GameAudio.play(&"plate_press", source)
		GameHaptics.pulse(&"plate_press", source)
		activated.emit()
	else:
		deactivated.emit() # Phase 3: release is deliberately silent — "use silence where better".

func _play_press_response() -> void:
	if not is_inside_tree(): # guards direct/unit-test calls before the node ever entered a tree.
		return
	_press_scale = 0.85
	var tween := create_tween()
	tween.tween_property(self, "_press_scale", 1.0, PRESS_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## V5 Part H: a rounded-diamond pad instead of a plain circle — "circle on
## floor" read too generic once compared against Toggle (circle+bar) and
## Sensor (circle+X) side by side, all three sharing the same base
## silhouette with only their center glyph differing. A tile shape gives
## Plate its own family identity: PRESSABLE TILE, not "a circle that
## happens to be the pressure one."
func _draw() -> void:
	var pts := _tile_points(radius * _press_scale)
	if is_active:
		draw_colored_polygon(pts, Color(INTERACTIVE_COLOR.r, INTERACTIVE_COLOR.g, INTERACTIVE_COLOR.b, 0.9))
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, Color(INTERACTIVE_COLOR.r, INTERACTIVE_COLOR.g, INTERACTIVE_COLOR.b, 1.0), 2.0, true)
	else:
		var inactive_pts := _tile_points(radius * 0.86)
		draw_colored_polygon(inactive_pts, Color(INTERACTIVE_COLOR.r, INTERACTIVE_COLOR.g, INTERACTIVE_COLOR.b, 0.12))
		var closed := inactive_pts.duplicate()
		closed.append(inactive_pts[0])
		draw_polyline(closed, INACTIVE_RING_COLOR, 2.5, true)
	_draw_actor_mark()

## Rounded diamond: a square rotated 45deg with the corners cut back
## slightly — reads as a tile/pad, not a raw square or a circle.
func _tile_points(r: float) -> PackedVector2Array:
	var cut := r * 0.32
	return PackedVector2Array([
		Vector2(0, -r), Vector2(cut, -r + cut),
		Vector2(r, 0), Vector2(r - cut, cut),
		Vector2(0, r), Vector2(-cut, r - cut),
		Vector2(-r, 0), Vector2(-r + cut, -cut),
	])

## Reuses the Player's solid-fill language for PLAYER_ONLY and the Echo's
## outline language for ECHO_ONLY — the same visual code the player already
## learned for telling Player/Echo apart, applied to the plate that only
## responds to one of them. No new colors, no new shapes.
func _draw_actor_mark() -> void:
	# V5 Phase 7: briefly stronger during a rejection — "this wants the
	# OTHER actor" reinforcement, eased back to normal over REJECTION_DURATION.
	var emphasis := 1.0
	if _rejection_t >= 0.0:
		emphasis = 1.0 + 0.6 * (1.0 - _rejection_t / REJECTION_DURATION)
	match actor_filter:
		ActorFilter.PLAYER_ONLY:
			draw_circle(Vector2.ZERO, radius * 0.22 * emphasis, PLAYER_COLOR)
		ActorFilter.ECHO_ONLY:
			var mark_color := ECHO_MARK_COLOR
			if _rejection_t >= 0.0:
				mark_color = Color(ECHO_MARK_COLOR.r, ECHO_MARK_COLOR.g, ECHO_MARK_COLOR.b, minf(ECHO_MARK_COLOR.a * emphasis, 1.0))
			draw_arc(Vector2.ZERO, radius * 0.22 * emphasis, 0.0, TAU, 20, mark_color, 2.0)
