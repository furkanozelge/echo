class_name FlowStrip
extends Area2D

## V7 NEW MECHANIC — a deterministic directional push applied to the live
## Player while inside it.
##
## Every other spatial mechanic changes WHETHER a route exists. This one
## changes what a route COSTS: a strip can carry you across a timed window
## you could never walk in time, or make a corridor effectively one-way
## without a One-Way's hard, irreversible commitment — you can still fight
## back upstream, just not quickly, which is a decision rather than a wall.
##
## Applies to the live Player only, by design. Echo playback is recorded
## POSITIONS, so an Echo already replays whatever the strip did to it while
## recording — consistent and deterministic with no special-casing, and it
## means "ride the strip now so my Echo rides it later" works exactly as a
## player would expect.
##
## The push is expressed in px/s and applied by PlayerController against the
## same fixed tick as everything else, so it never depends on frame rate.

@export var size: Vector2 = Vector2(200, 200)
@export var push_direction: Vector2 = Vector2.RIGHT
@export var strength: float = 210.0 # px/s, added to the Player's own 420.

const FLOOR_TINT := Color(0.878, 0.902, 0.898) # cool cast against the warm ivory floor.
const EDGE_COLOR := Color(0.788, 0.757, 0.706)
const CHEVRON_COLOR := Palette.STATE_ACCENT # temporal/motion family.

var _t: float = 0.0

func _ready() -> void:
	# The strip owns the Area2D that can see the Player (the Player's own mask
	# is World-only), so registration is pushed to the Player from here rather
	# than the Player scanning for strips.
	body_entered.connect(func(body: Node2D) -> void:
		if body.has_method("add_flow_strip"):
			body.add_flow_strip(self))
	body_exited.connect(func(body: Node2D) -> void:
		if body.has_method("remove_flow_strip"):
			body.remove_flow_strip(self))
	_apply_shape()
	queue_redraw()

## Loop boundaries move the Player back to spawn without necessarily firing
## body_exited, so the Player's strip list is cleared centrally in
## LevelRunner._reset_world_baseline(). Nothing strip-side survives a reset.
func force_reset() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _apply_shape() -> void:
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if shape_node == null:
		return
	var shape := RectangleShape2D.new() # fresh shape — never mutate the shared .tscn one.
	shape.size = size
	shape_node.shape = shape

func set_size_and_shape(value: Vector2) -> void:
	size = value
	_apply_shape()
	queue_redraw()

## The velocity contribution for an actor inside this strip. Pure function of
## the strip's own configuration — PlayerController sums these, so overlapping
## strips compose predictably instead of one silently winning.
func push_velocity() -> Vector2:
	return push_direction.normalized() * strength

# --- presentation -----------------------------------------------------------
# Silhouette: a recessed floor channel carrying travelling chevrons. The
# direction is legible from a still frame (the chevrons point), and the
# animation only confirms what the shape already says.

func _draw() -> void:
	var half := size / 2.0
	var rect := Rect2(-half, size)
	draw_rect(rect, FLOOR_TINT)
	draw_rect(rect, EDGE_COLOR, false, 2.0)

	var dir := push_direction.normalized()
	if dir == Vector2.ZERO:
		return
	var perp := Vector2(-dir.y, dir.x)
	# Travel the chevrons along the strip's own axis, wrapping smoothly.
	var axis_len: float = absf(dir.x) * size.x + absf(dir.y) * size.y
	var cross_len: float = absf(perp.x) * size.x + absf(perp.y) * size.y
	var spacing := 46.0
	var count := int(axis_len / spacing) + 2
	var scroll: float = fposmod(_t * 42.0, spacing)
	var wing: float = minf(cross_len * 0.3, 22.0)
	var depth := 13.0

	for i in count:
		var along := -axis_len / 2.0 + spacing * i + scroll
		if along < -axis_len / 2.0 or along > axis_len / 2.0:
			continue
		var base := dir * along
		# Fade at both ends so the chevrons dissolve into the channel rather
		# than clipping hard at the boundary.
		var edge_fade: float = clampf((axis_len / 2.0 - absf(along)) / 30.0, 0.0, 1.0)
		var col := Color(CHEVRON_COLOR.r, CHEVRON_COLOR.g, CHEVRON_COLOR.b, 0.55 * edge_fade)
		draw_polyline(PackedVector2Array([
			base - perp * wing - dir * depth,
			base,
			base + perp * wing - dir * depth,
		]), col, 3.0)
