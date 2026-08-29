extends Node2D

## V9: the reference relies heavily on extremely faint engraved floor
## curves to soften an otherwise rectangular room and to visually flow
## the eye toward the Exit — a purely presentational, low-contrast motif,
## not a navigation aid. Draws one symmetric pair of arcs sweeping out
## from the room's vertical center down to its bottom edge (roughly where
## a divider/Door and an Exit chamber typically sit), plus two small
## corner-softening arcs near the top. Uses only the room's own bounds,
## so it works for any room shape without per-level authoring.

@export var room_rect: Rect2

## V17: a single 2px line reads as "a decorative doodle," not a machined
## channel. The reference's floor grooves are near-parallel HAIRLINE
## PAIRS with a small gap between them (a shadow line + a faint light
## edge) — this is what actually sells "engraved," not line width alone.
## V18 (direct target-image comparison): 0.22 overcorrected — the network
## now read as visible line art / a drawn path rather than a machined
## seam. Settled between the two extremes: perceptible without being the
## first thing the eye catches.
const GROOVE_COLOR := Color(0.145, 0.125, 0.102, 0.13)
const GROOVE_LIGHT_COLOR := Color(1.0, 1.0, 1.0, 0.14)
const GROOVE_WIDTH := 1.0
const GROOVE_GAP := 4.0
const SEGMENTS := 24

## V17: two symmetric curves sharing both endpoints draw a single closed
## "teardrop" lens — explicitly the wrong read (a decorative motif, not
## architecture). Broken up: the main pair now ends slightly off-center
## instead of reconverging to one point, and two short branch curves peel
## off partway down toward each side wall — a network of channels, not
## one shape.
func _draw() -> void:
	var w := room_rect.size.x
	var h := room_rect.size.y
	var cx := room_rect.get_center().x
	var top_y := room_rect.position.y + h * 0.5
	var bottom_y := room_rect.position.y + h * 0.8
	var spread := w * 0.27

	# V18: both curves starting from the exact same point drew a sharp,
	# obvious "V" right at the door — a visible drawn vertex, not an
	# organic architectural seam. Separated the starts slightly so the
	# pair reads as descending nearly parallel before diverging.
	_draw_curve(Vector2(cx - w * 0.02, top_y), Vector2(cx - spread, top_y + h * 0.22), Vector2(cx - w * 0.03, bottom_y))
	_draw_curve(Vector2(cx + w * 0.02, top_y), Vector2(cx + spread, top_y + h * 0.22), Vector2(cx + w * 0.03, bottom_y))

	# Short branch channels peeling off toward each side wall roughly a
	# third of the way down — the "additional partial curves connecting
	# toward side walls" the single-teardrop version never had.
	var branch_y := top_y + h * 0.14
	_draw_curve(Vector2(cx - spread * 0.4, branch_y), Vector2(cx - spread * 0.9, branch_y + h * 0.05), Vector2(room_rect.position.x + w * 0.06, branch_y + h * 0.16))
	_draw_curve(Vector2(cx + spread * 0.4, branch_y), Vector2(cx + spread * 0.9, branch_y + h * 0.05), Vector2(room_rect.end.x - w * 0.06, branch_y + h * 0.16))

	var corner_r := minf(w, h) * 0.1
	_draw_corner_arc(room_rect.position + Vector2(corner_r * 1.6, corner_r * 1.6), corner_r, PI, PI * 1.5)
	_draw_corner_arc(Vector2(room_rect.end.x - corner_r * 1.6, room_rect.position.y + corner_r * 1.6), corner_r, PI * 1.5, TAU)

func _draw_curve(from: Vector2, control: Vector2, to: Vector2) -> void:
	var pts := PackedVector2Array()
	for i in (SEGMENTS + 1):
		var t := float(i) / float(SEGMENTS)
		var p := from.lerp(control, t).lerp(control.lerp(to, t), t)
		pts.append(p)

	# Machined-channel pair: a recessed shadow hairline offset slightly to
	# one side, a faint light-catching hairline offset to the other —
	# a real engraved groove has both a dark edge and a lit edge, not one
	# flat stroke.
	var shadow_pts := PackedVector2Array()
	var light_pts := PackedVector2Array()
	for i in pts.size():
		var normal := _segment_normal(pts, i)
		shadow_pts.append(pts[i] - normal * (GROOVE_GAP * 0.5))
		light_pts.append(pts[i] + normal * (GROOVE_GAP * 0.5))
	draw_polyline(shadow_pts, GROOVE_COLOR, GROOVE_WIDTH, true)
	draw_polyline(light_pts, GROOVE_LIGHT_COLOR, GROOVE_WIDTH, true)

func _segment_normal(pts: PackedVector2Array, i: int) -> Vector2:
	var a := pts[maxi(i - 1, 0)]
	var b := pts[mini(i + 1, pts.size() - 1)]
	var dir := (b - a)
	if dir.length_squared() < 0.0001:
		return Vector2.ZERO
	return dir.normalized().orthogonal()

func _draw_corner_arc(center: Vector2, r: float, a0: float, a1: float) -> void:
	draw_arc(center, r, a0, a1, 12, GROOVE_COLOR, GROOVE_WIDTH, true)
