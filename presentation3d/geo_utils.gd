class_name Geo3DUtils
extends RefCounted

## Shared geometry helpers for the 3D presentation layer. Pure functions
## only — no scene state. Keeps rounded-rect polygon generation and the
## 2D->3D coordinate mapping in one place so board/wall/mechanism builders
## can't drift out of sync with each other.

## World units per 2D pixel. Chosen so a typical ~900x1500 room maps to a
## board a few meters across — small enough for one Camera3D framing, large
## enough that geometry thickness (wall height etc.) reads at a normal scale.
const UNITS_PER_PX := 1.0 / 110.0

## Maps a 2D gameplay position (Player, Echo, mechanism) to a 3D point on
## the board floor plane. 2D +y (down-screen) becomes 3D +z (into the
## board, away from camera); 3D +y is up (elevation), owned entirely by
## the caller (floor = 0).
static func point_to_3d(p: Vector2, elevation: float = 0.0) -> Vector3:
	return Vector3(p.x * UNITS_PER_PX, elevation, p.y * UNITS_PER_PX)

static func size_to_3d(s: Vector2) -> Vector2:
	return Vector2(s.x * UNITS_PER_PX, s.y * UNITS_PER_PX)

## Returns a closed polygon (Vector2, local to the rect's own plane) for a
## rectangle of the given size centered on the origin, with rounded
## corners of the given radius. Consumed by CSGPolygon3D — the node's own
## transform positions/orients/extrudes it in 3D.
static func rounded_rect_polygon(size: Vector2, radius: float, corner_segments: int = 6) -> PackedVector2Array:
	var r: float = clampf(radius, 0.0, minf(size.x, size.y) * 0.5)
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var pts := PackedVector2Array()
	if r <= 0.001:
		pts.push_back(Vector2(-hx, -hy))
		pts.push_back(Vector2(hx, -hy))
		pts.push_back(Vector2(hx, hy))
		pts.push_back(Vector2(-hx, hy))
		return pts

	var corners := [
		Vector2(hx - r, hy - r), # bottom-right (local +x,+y) center
		Vector2(-hx + r, hy - r), # bottom-left
		Vector2(-hx + r, -hy + r), # top-left
		Vector2(hx - r, -hy + r), # top-right
	]
	var start_angles := [0.0, PI * 0.5, PI, PI * 1.5]
	for c_idx in 4:
		var center: Vector2 = corners[c_idx]
		var start_angle: float = start_angles[c_idx]
		for seg in range(corner_segments + 1):
			var t: float = float(seg) / float(corner_segments)
			var ang: float = start_angle + t * (PI * 0.5)
			pts.push_back(center + Vector2(cos(ang), sin(ang)) * r)
	return pts
