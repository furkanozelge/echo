extends Control

const ActorShape = preload("res://presentation/actor_shape.gd")

## Level Select tokens draw the SAME token silhouette the Player/Echo/Exit
## family uses (V11: now the shared presentation/actor_shape.gd point set,
## not a stale hand-duplicated copy — was still the pre-V7 hexagonal
## shape, visibly inconsistent with the gameplay Player once compared
## side by side), so level state is communicated by the game's own visual
## language instead of button chrome: LOCKED is a faint hollow outline
## (not yet materialized), AVAILABLE is a solid Player-indigo faceted
## token, COMPLETED is a solid resolved-green token (same hue Exit uses).

enum State { LOCKED, AVAILABLE, COMPLETED }

@export var state: State = State.LOCKED:
	set(value):
		state = value
		queue_redraw()

func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size / 2.0
	var raw := ActorShape.body_points(r)
	var pts := PackedVector2Array()
	for p in raw:
		pts.append(c + p.rotated(deg_to_rad(-90.0)))
	match state:
		State.LOCKED:
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, Color(Palette.WALL.r, Palette.WALL.g, Palette.WALL.b, 0.22), 2.0, true)
		State.AVAILABLE:
			ActorShape.draw_faceted(self, pts, Palette.PLAYER)
		State.COMPLETED:
			ActorShape.draw_faceted(self, pts, Palette.SUCCESS)
