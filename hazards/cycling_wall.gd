class_name CyclingWall
extends StaticBody2D

## CLOSING/CYCLING WALL: a solid barrier that opens and closes on a fixed
## deterministic schedule — no Plate/Toggle/Sensor controls it, its own
## tick decides. New temporal decision: SPACE AVAILABILITY OVER TIME — a
## route through here isn't blocked or open, it's open on a rhythm the
## Player must read and match, independent of anything else in the level.
##
## Safety w.r.t. Echo trust: collision_layer is World, and the collision
## shape enable/disable state is a pure function of tick (identical every
## loop) — since EchoPlayback has NO solid collision at all (see TECH.md:
## "no AI, no solid collision"), an Echo can never contradict this wall's
## current state; only the live Player's own path was ever actually
## blocked/passed by it, at the exact tick it was recorded doing so.
## Genuinely safer than a moving SOLID obstacle would be, since space here
## is binary (open/closed) rather than a position an Echo could visually
## overlap.

signal opened
signal closed

@export var size: Vector2 = Vector2(200, 40)
@export var cycle_ticks: int = 240 # 4s @ 60 ticks/s full cycle.
@export var open_ticks: int = 120 # half the cycle open, half closed, by default.
@export var phase_offset_ticks: int = 0 # lets two walls in one level cycle out of sync.

const CLOSED_COLOR := Palette.WALL_TOP_FACE # V10: matches door.gd's mechanism material.
const OPEN_COLOR := Color(Palette.INTERACTIVE.r, Palette.INTERACTIVE.g, Palette.INTERACTIVE.b, 0.35) # faint outline only while open — still visible, clearly not solid.
const SLIDE_DURATION := 0.2 # matches Door's DESIGN.md motion timing.

@onready var _collision: CollisionShape2D = $CollisionShape2D

var is_open: bool = false
## V4.3 Phase 9: was an instant color/fill swap at the tick boundary — a
## binary snap read as a hazard flicker, not "world geometry retracting."
## Now slides two panels apart/together exactly like Door, so CyclingWall
## reads as the same WORLD family as Door rather than its own thing.
## Presentation-only: collision state is still a pure function of tick via
## set_tick(), never delayed by this tween.
var _open_amount: float = 0.0

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape

func _process(_delta: float) -> void:
	queue_redraw()

## Driven once per physics tick by LevelRunner, exactly like TimedLaser.
func set_tick(tick: int) -> void:
	var phase := (tick + phase_offset_ticks) % cycle_ticks
	var should_be_open := phase < open_ticks
	if should_be_open == is_open:
		return
	is_open = should_be_open
	_collision.set_deferred("disabled", is_open) # see door.gd: must defer, never set synchronously mid-physics-step.
	if is_inside_tree():
		var tween := create_tween()
		tween.tween_property(self, "_open_amount", 1.0 if is_open else 0.0, SLIDE_DURATION) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_open_amount = 1.0 if is_open else 0.0
	if is_open:
		opened.emit()
	else:
		closed.emit()

func _draw() -> void:
	var half := size / 2.0
	var panel_w := half.x
	var slide := _open_amount * (panel_w + 16.0)
	_draw_panel(Vector2(-half.x - slide, -half.y), Vector2(panel_w, size.y))
	_draw_panel(Vector2(slide, -half.y), Vector2(panel_w, size.y))
	if _open_amount > 0.0:
		draw_rect(Rect2(-half, size), Color(OPEN_COLOR.r, OPEN_COLOR.g, OPEN_COLOR.b, OPEN_COLOR.a * _open_amount))

## V18 (production rollout): a flat-filled rect made this the ONE wall
## segment in the room with no chamfer/depth — it must look like the SAME
## architecture as every static wall, just retractable. Same plane
## technique wall_visual.gd uses.
func _draw_panel(top_left: Vector2, panel_size: Vector2) -> void:
	if panel_size.x <= 0.5:
		return
	var outer := Rect2(top_left, panel_size)
	var side_w := clampf(panel_size.y * 0.5, 3.0, 12.0)
	Bevel.draw_rect_plane(self, outer, panel_size.y * 0.2, side_w, panel_size.y * 0.12, Palette.WALL_SIDE_FACE, Palette.WALL_TOP_FACE, 4)
