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

@export var radius: float = VisualMetrics.INTERACTION_RADIUS
@export var actor_filter: ActorFilter = ActorFilter.ANY

## V14: presentation-only architectural link toward the nearest arena wall
## (set by DataLevelRunner from level geometry it already has — never
## changes this node's own position/collision). The reference's Plate
## reads as a device CUT INTO a wall, not a module floating in open
## floor; most real Plates in this game sit some distance from the
## nearest wall, so instead of moving the Plate (a puzzle-topology
## change, out of bounds) this draws a thin decorative conduit of the
## same wall material connecting the housing to that wall's inner face.
## Vector2.ZERO means "no nearby wall worth linking to" — drawn nothing.
@export var wall_link_dir: Vector2 = Vector2.ZERO
@export var wall_link_length: float = 0.0

const INTERACTIVE_COLOR := Palette.INTERACTIVE # warm bronze mechanical accent.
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
	_draw_wall_link()
	_draw_housing()
	_draw_socket()
	_draw_token()
	_draw_actor_mark()

## No-op: the standalone conduit is gone — the bay itself (drawn by
## _draw_housing below) is what connects the Plate to the wall now.
func _draw_wall_link() -> void:
	pass

## The architecture FORMS the bay: a three-sided graphite pocket (back +
## top arm + bottom arm) open on the side facing the room, built from the
## same wall-plane material every board wall uses — not a standalone
## component with a cable running to the nearest wall. `wall_link_dir`
## (still supplied by DataLevelRunner) now selects which side is the
## pocket's closed "back" instead of drawing a conduit toward it.
## Presentation-only: the Area2D collision this is attached to is untouched.
func _draw_housing() -> void:
	# V17 (direct target-image comparison): the bracket read as one heavy
	# filled dark box — the reference's bay is a much SLIMMER pair of
	# shelf-like bars with real air around the token, closer in weight to
	# the room's own thin walls than to a solid block. Thinner arms, more
	# vertical breathing room.
	# V18 (direct target-image comparison): 0.28 read as a thin UI bracket,
	# separate from the board's own architecture. Thickened toward the
	# board wall's own proportions and switched the gradient target from
	# WALL_TOP_FACE to FLOOR_LIP (matching board_frame.gd's V18 change) so
	# the bay reads as the SAME material sweep as the main walls, not a
	# separately-toned add-on frame.
	var forward := wall_link_dir if wall_link_dir != Vector2.ZERO else Vector2.RIGHT
	var hr := radius * 1.62
	var arm_thick := hr * 0.36
	# V17: when a real arena wall is known nearby (wall_link_length, still
	# supplied by DataLevelRunner), the pocket's back wall reaches exactly
	# to it — the bay fuses against actual board architecture instead of
	# floating as a disconnected bracket in open floor.
	var back_reach := (hr * 0.94 + wall_link_length) if wall_link_length > 0.0 else hr * 1.3
	var open_reach := hr * 1.2
	var depth := back_reach + open_reach
	var half_span := hr * 1.38
	var r := arm_thick * 0.42

	var dark := Palette.WALL_SIDE_FACE
	var light := Palette.WALL_TOP_FACE
	# V19 (real-render measurement): side_width at arm_thick*0.5, applied on
	# BOTH sides of a Rect2 whose short axis IS arm_thick, was mathematically
	# guaranteed to collapse Bevel.draw_rect_plane's top_rect to zero height
	# every time (arm_thick - 2*0.5*arm_thick = 0) — the gradient/light face
	# never actually had room to draw regardless of which color it used, so
	# every bay arm rendered as 100% flat `dark` no matter what. Confirmed by
	# a real render + pixel diff, not inferred from code. Pulled well under
	# half the short axis so the light face actually has room to show.
	var bevel_side := clampf(arm_thick * 0.26, 2.0, 9.0)
	var bevel_soft := clampf(arm_thick * 0.14, 1.0, 4.0)

	draw_set_transform(Vector2.ZERO, forward.angle(), Vector2.ONE)

	# Contact shadow under the whole pocket mass — softened to match
	# board_frame.gd's own studio-light contact shadow.
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0, 0, 0, 0)
	shadow.set_corner_radius_all(int(r))
	shadow.shadow_color = Color(0.13, 0.11, 0.09, 0.11)
	shadow.shadow_size = 16
	shadow.shadow_offset = Vector2(3, 4)
	shadow.anti_aliasing = true
	draw_style_box(shadow, Rect2(Vector2(-open_reach, -half_span), Vector2(depth, half_span * 2.0)))

	# Back wall — closes the pocket on the side nearest the real wall.
	var back_rect := Rect2(Vector2(back_reach - arm_thick, -half_span), Vector2(arm_thick, half_span * 2.0))
	Bevel.draw_rect_plane(self, back_rect, r, bevel_side, bevel_soft, dark, light, 6)

	# Top and bottom arms — reach from the back wall out toward the open
	# (room-facing) side, same material, same plane technique.
	var top_rect := Rect2(Vector2(-open_reach, -half_span), Vector2(depth, arm_thick))
	Bevel.draw_rect_plane(self, top_rect, r, bevel_side, bevel_soft, dark, light, 6)
	var bottom_rect := Rect2(Vector2(-open_reach, half_span - arm_thick), Vector2(depth, arm_thick))
	Bevel.draw_rect_plane(self, bottom_rect, r, bevel_side, bevel_soft, dark, light, 6)

	# Pale recess floor inside the pocket, behind the token.
	var recess_rect := Rect2(Vector2(-open_reach + arm_thick * 0.15, -half_span + arm_thick), Vector2(depth - arm_thick * 1.15, half_span * 2.0 - arm_thick * 2.0))
	var recess := StyleBoxFlat.new()
	recess.bg_color = Palette.SURFACE.darkened(0.05)
	recess.set_corner_radius_all(maxi(int(r * 0.5), 3))
	recess.anti_aliasing = true
	draw_style_box(recess, recess_rect)

	var seam := StyleBoxFlat.new()
	seam.bg_color = Color(0, 0, 0, 0)
	seam.set_corner_radius_all(maxi(int(r * 0.5), 3))
	seam.set_border_width_all(2)
	seam.border_color = Color(0, 0, 0, 0.06)
	seam.anti_aliasing = true
	draw_style_box(seam, recess_rect)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# V18 (direct target-image comparison): the label's 0.18-alpha border
	# read as a drawn square UI box — the reference's installation seam is
	# barely perceptible, almost a machining mark rather than a shape.
	var label_half := radius * 0.78
	var label := StyleBoxFlat.new()
	label.bg_color = Color(0, 0, 0, 0)
	label.set_corner_radius_all(3)
	label.set_border_width_all(1)
	label.border_color = Color(0, 0, 0, 0.06)
	label.anti_aliasing = true
	draw_style_box(label, Rect2(Vector2(-label_half, -label_half), Vector2(label_half * 2.0, label_half * 2.0)))

## V15: the socket/actuator is now CIRCULAR (a coin set into a housing),
## matching the reference's strong rectangular-bay/circular-actuator
## contrast — the previous clipped-square "tile" motif read as a generic
## device panel, not a distinct mechanical part. Concave rim: several
## thin rings darkening toward the outer edge (a hole gathers the least
## light at its rim under top-left lighting), lightening toward center.
func _draw_socket() -> void:
	# V16: fewer rings — this must stay a quiet recess, not a second
	# elaborate mechanism competing with the bronze actuator for attention.
	# V17: the socket's outer ring (radius*0.96) was larger than the pale
	# recess it sits in (Bevel's flat inner area, ~radius*0.8 half-extent
	# after the widened dark frame), so it overflowed into the frame and
	# the whole housing read as one solid dark square with no visible pale
	# recess at all. Pulled well inside the recess so the pale floor shows
	# around the socket, matching the reference's bay-around-token relationship.
	# V18 (direct target-image comparison): fewer rings still — the bronze
	# actuator should read first, simplest, largest; the socket is
	# supporting geometry, not a second focal mechanism.
	var steps := 2
	for i in steps:
		var t := float(i) / float(steps - 1)
		var r := lerpf(radius * 0.62, radius * 0.52, t)
		var shade := lerpf(0.11, 0.02, t)
		draw_circle(Vector2.ZERO, r, Color(0.0, 0.0, 0.0, shade))
	var ring_r := radius * 0.62
	draw_circle(Vector2.ZERO, ring_r, Palette.WALL_TOP_FACE)
	draw_circle(Vector2.ZERO, ring_r * 0.92, Palette.SURFACE.darkened(0.05))

## The raised/pressed token — the part that actually communicates state.
## Idle: sits proud (own small highlight+shadow, same shared light system
## as Player/walls). Pressed: shrinks toward the socket floor and loses
## its highlight — it has physically gone down, not just changed color.
func _draw_token() -> void:
	var idle_r := radius * 0.58
	var r := lerpf(idle_r * 0.7, idle_r, _press_scale) if is_active else idle_r
	# While actively pressed, _press_scale dips briefly below 1 — reuse it
	# to make the token visibly sink further at the exact instant of press.
	if is_active:
		r = idle_r * lerpf(0.72, 1.0, _press_scale)
	# V17: the reference's actuator reads as bronze/gold at rest, not a
	# gray disc that only turns bronze once pressed — a real coin doesn't
	# change metal. State now reads through elevation/press motion (still
	# below) instead of a hue swap away from the token's own material.
	var base_color := INTERACTIVE_COLOR if is_active else INTERACTIVE_COLOR.darkened(0.22)
	var edge_color := base_color.darkened(0.3)
	# A short radial gradient (edge -> center -> edge) instead of one flat
	# fill — a coin catches light across its face, not just at one spot.
	var ring_steps := 3
	for i in ring_steps:
		var t := float(i) / float(ring_steps - 1)
		var rr := lerpf(r, r * 0.35, t)
		var c := edge_color.lerp(base_color.lightened(0.12), Bevel.ease_out(t))
		draw_circle(Vector2.ZERO, rr, c)
	if not is_active or _press_scale > 0.9:
		var offset := VisualMetrics.LIGHT_DIRECTION * r * 0.32
		draw_circle(offset, r * 0.3, Color(1.0, 1.0, 1.0, 0.22))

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
