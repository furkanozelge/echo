class_name MovingObstacle
extends StaticBody2D

## Deterministic moving SOLID obstacle — not lethal, just physically in
## the way. Position is a pure function of tick (same linear ping-pong as
## MovingLaser), so it is in the IDENTICAL place at the IDENTICAL tick on
## every loop, including whichever loop originally recorded the Player's
## Echo. This is the key safety property: since the obstacle's position
## at tick T never varies between loops, an Echo's recorded position at
## tick T (which already reflects whatever the obstacle allowed or
## blocked at that instant) can never visually contradict where the
## obstacle currently is when that Echo replays — the two are both pure
## functions of the same tick. Genuinely different from a Plate/Toggle-
## controlled moving object, which COULD end up in a different place on
## a later loop than when a given Echo was recorded; that case is NOT
## implemented and stays rejected (see BACKLOG.md — Pushable Box).
##
## StaticBody2D is repositioned directly every physics tick rather than
## using CharacterBody2D/move_and_slide — acceptable here because this
## is a solid the PLAYER pushes against, not a body that itself needs
## collision response against other things.

@export var travel_offset: Vector2 = Vector2(220, 0)
@export var period_ticks: int = 300
@export var size: Vector2 = Vector2(80, 80)

const FILL_COLOR := Palette.WALL # ink — reads as an ordinary solid wall/obstacle, not a hazard.
const TRAIL_COLOR := Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, 0.15)

@onready var _collision: CollisionShape2D = $CollisionShape2D

var _base_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	_base_position = position
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape

func _process(_delta: float) -> void:
	queue_redraw()

## Driven once per physics tick by LevelRunner, exactly like MovingLaser.
func set_tick(tick: int) -> void:
	var phase := float(tick % period_ticks) / float(period_ticks)
	var fold := phase * 2.0
	if fold > 1.0:
		fold = 2.0 - fold
	position = _base_position + travel_offset * (fold * 2.0 - 1.0)

## V18 (production rollout): flat FILL_COLOR rect read as a plain gray
## debug block — rebuilt as a neutral architectural mass (same graphite
## plane every wall uses), motion alone distinguishes it from static
## world geometry, not a different material.
func _draw() -> void:
	draw_line(-travel_offset, travel_offset, TRAIL_COLOR, size.y * 0.35)
	var outer := Rect2(-size / 2.0, size)
	var side_w := clampf(minf(size.x, size.y) * 0.28, 4.0, 14.0)
	Bevel.draw_rect_plane(self, outer, minf(size.x, size.y) * 0.12, side_w, side_w * 0.5, Palette.WALL_SIDE_FACE, Palette.WALL_TOP_FACE, 4)
