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

const CLOSED_COLOR := Color(0.612, 0.494, 0.325)
const OPEN_COLOR := Color(0.851, 0.557, 0.298, 0.35) # faint outline only while open — still visible, clearly not solid.

@onready var _collision: CollisionShape2D = $CollisionShape2D

var is_open: bool = false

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
	if is_open:
		opened.emit()
	else:
		closed.emit()

func _draw() -> void:
	var half := size / 2.0
	if is_open:
		draw_rect(Rect2(-half, size), OPEN_COLOR)
	else:
		draw_rect(Rect2(-half, size), CLOSED_COLOR)
