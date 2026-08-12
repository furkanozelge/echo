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

## V6 systemic reconstruction (Phase 10): NOT "a small UI square." A
## Plate is a RECESSED SOCKET with a raised token at its center — idle
## state is a real physical concavity (a socket the eye reads as a
## hole in the floor, via a ring of inset shading, NOT a stroke color),
## and the token itself sits proud of the socket at idle, then physically
## lowers and darkens on press. This is presentation-geometry-around-
## collision-skeleton (Phase 6): `radius` still defines the same physics/
## detection footprint it always did, but the drawing is now built from
## THREE layers (socket rim, socket floor, token) instead of one flat
## polygon standing in for "on" vs "off."
func _draw() -> void:
	_draw_socket()
	_draw_token()
	_draw_actor_mark()

## Concave socket: three nested tiles, each slightly darker than the
## surrounding floor toward the rim (shading a hole gathers light LEAST
## at its edge in a top-left-lit scene) and lighter toward the center —
## the opposite gradient direction a RAISED object would use, which is
## exactly what reads as "a hole" instead of "a bump" without any actual
## 3D or shader.
func _draw_socket() -> void:
	var steps := 3
	for i in steps:
		var t := float(i) / float(steps - 1) # 0 rim .. 1 innermost.
		var r := lerpf(radius, radius * 0.62, t)
		var shade := lerpf(0.16, 0.03, t)
		var pts := _tile_points(r)
		draw_colored_polygon(pts, Color(0.0, 0.0, 0.0, shade))

## The raised/pressed token — the part that actually communicates state.
## Idle: sits proud (own small highlight+shadow, same shared light system
## as Player/walls). Pressed: shrinks toward the socket floor and loses
## its highlight — it has physically gone down, not just changed color.
func _draw_token() -> void:
	var idle_r := radius * 0.5
	var r := lerpf(idle_r * 0.7, idle_r, _press_scale) if is_active else idle_r
	# While actively pressed, _press_scale dips briefly below 1 — reuse it
	# to make the token visibly sink further at the exact instant of press.
	if is_active:
		r = idle_r * lerpf(0.72, 1.0, _press_scale)
	var pts := _tile_points(r)
	var base_color := INTERACTIVE_COLOR if is_active else Color(INACTIVE_RING_COLOR.r, INACTIVE_RING_COLOR.g, INACTIVE_RING_COLOR.b, 0.5)
	draw_colored_polygon(pts, base_color)
	if not is_active or _press_scale > 0.9:
		var offset := VisualMetrics.LIGHT_DIRECTION * r * 0.3
		var hl := PackedVector2Array()
		for p in pts:
			hl.append(p * 0.5 + offset)
		draw_colored_polygon(hl, Color(1.0, 1.0, 1.0, 0.14))

## Axis-aligned square with clipped corners — a recessed floor slab, not
## a rotated diamond. `r` is the half-extent (same scale contract the
## caller already uses for the diamond it replaces).
func _tile_points(r: float) -> PackedVector2Array:
	var s := r * 0.82 # slightly smaller than the diamond's reach so it still fits the same footprint.
	var cut := s * 0.28
	return PackedVector2Array([
		Vector2(-s + cut, -s), Vector2(s - cut, -s), Vector2(s, -s + cut),
		Vector2(s, s - cut), Vector2(s - cut, s), Vector2(-s + cut, s),
		Vector2(-s, s - cut), Vector2(-s, -s + cut),
	])

## V5.1 Part 2: delegates to the shared ActorMark component instead of a
## hand-drawn circle/arc — same reusable motif every actor-filtered
## mechanic now uses (see presentation/actor_mark.gd).
func _draw_actor_mark() -> void:
	if actor_filter == ActorFilter.ANY:
		return
	# V5 Phase 7: briefly stronger during a rejection — "this wants the
	# OTHER actor" reinforcement, eased back to normal over REJECTION_DURATION.
	var emphasis := 1.0
	if _rejection_t >= 0.0:
		emphasis = 1.0 + 0.6 * (1.0 - _rejection_t / REJECTION_DURATION)
	var kind: ActorMark.Kind = ActorMark.kind_from_filter_ordinal(actor_filter)
	ActorMark.draw(self, kind, Vector2.ZERO, radius * 0.32, emphasis)
