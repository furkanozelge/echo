extends Node2D

## Player must be the unambiguous visual hero (DESIGN.md hierarchy #1):
## restrained soft halo, a defined body, a bright core, and a short trail
## that only appears while actually moving — "no ambiguous idle movement"
## means the Player itself never animates when still; the trail is the
## only motion cue, and it disappears at rest.
##
## Colors are DESIGN.md's exact Player palette: #62F6FF base, #F3FEFF core.

@export var radius: float = 32.0
@export var color: Color = Color(0.384, 0.965, 1.0) # #62F6FF
@export var core_color: Color = Color(0.953, 0.996, 1.0) # #F3FEFF
@export var core_radius: float = 13.0

const TRAIL_LENGTH := 7
const TRAIL_MIN_SPEED := 60.0

var _trail: Array[Vector2] = [] # global positions, oldest first.

func _process(_delta: float) -> void:
	var body := get_parent() as CharacterBody2D
	var moving := body != null and body.velocity.length() > TRAIL_MIN_SPEED
	if moving:
		_trail.append(body.global_position)
		if _trail.size() > TRAIL_LENGTH:
			_trail.pop_front()
	elif not _trail.is_empty():
		_trail.pop_front() # fades out quickly once stopped, never lingers idle.
	queue_redraw()

func _draw() -> void:
	_draw_trail()
	# Restrained halo — two soft layers, not a heavy bloom.
	draw_circle(Vector2.ZERO, radius * 1.7, Color(color.r, color.g, color.b, 0.05))
	draw_circle(Vector2.ZERO, radius * 1.3, Color(color.r, color.g, color.b, 0.09))
	# Body.
	draw_circle(Vector2.ZERO, radius, color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(core_color.r, core_color.g, core_color.b, 0.45), 2.0)
	# Bright core.
	draw_circle(Vector2.ZERO, core_radius, core_color)

func _draw_trail() -> void:
	var origin := global_position
	var count := _trail.size()
	for i in range(count):
		var t := float(i + 1) / float(count + 1) # 0 (oldest) .. ~1 (newest)
		var offset: Vector2 = _trail[i] - origin
		var r := radius * lerpf(0.25, 0.75, t)
		var a := lerpf(0.0, 0.22, t)
		draw_circle(offset, r, Color(color.r, color.g, color.b, a))
