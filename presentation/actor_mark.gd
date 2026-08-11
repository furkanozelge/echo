class_name ActorMark
extends RefCounted

## V5.1 Part 2 — a single reusable component for "what actor does this
## accept," used consistently by every actor-filtered interactable
## (PressurePlate, TimedSensorGate, future actor-filtered mechanics)
## instead of each mechanic hand-drawing its own version of the same idea.
## Built from the SAME point data as PlayerVisual/EchoVisual so the motif
## a player already learned for "that's me" / "that's my past self"
## transfers directly onto "this object wants me" / "this object wants my
## past self" — no separate icon language to learn.
##
## PLAYER_ONLY: a filled faceted cavity — the Player's own silhouette,
## solid, "this accepts the CURRENT self."
## ECHO_ONLY: a double-contour outline cavity — Echo's own temporal
## language, "this accepts A PAST self."
## ANY: a neutral diamond receptacle — deliberately NOT a combination of
## the other two glyphs (which would just be visual noise); a single
## simple shape that doesn't claim either identity.

enum Kind { ANY, PLAYER_ONLY, ECHO_ONLY }

const _TOKEN_POINTS := [
	Vector2(1.3, 0.0), Vector2(0.35, 0.85), Vector2(-0.15, 0.5),
	Vector2(-0.6, 0.0), Vector2(-0.15, -0.5), Vector2(0.35, -0.85),
]

## node: the CanvasItem currently inside its own _draw() — draw_* calls are
## only valid issued from there, so this must be called from the caller's
## own _draw(), passing `self`.
## emphasis: >1.0 briefly strengthens the mark (V5.1 Part 3: wrong-actor
## rejection reinforcement — "the required motif becomes temporarily clearer").
static func draw(node: CanvasItem, kind: Kind, center: Vector2, scale: float, emphasis: float = 1.0) -> void:
	match kind:
		Kind.PLAYER_ONLY:
			var pts := PackedVector2Array()
			for p in _TOKEN_POINTS:
				pts.append(center + p * scale)
			node.draw_colored_polygon(pts, Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, minf(0.95 * emphasis, 1.0)))
		Kind.ECHO_ONLY:
			var outer := PackedVector2Array()
			for p in _TOKEN_POINTS:
				outer.append(center + p * scale)
			outer.append(outer[0])
			var inner := PackedVector2Array()
			for p in _TOKEN_POINTS:
				inner.append(center + p * scale * 0.72)
			inner.append(inner[0])
			var a: float = minf(0.85 * emphasis, 1.0)
			node.draw_polyline(outer, Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, a), 2.0, true)
			node.draw_polyline(inner, Color(Palette.PLAYER.r, Palette.PLAYER.g, Palette.PLAYER.b, a * 0.7), 1.5, true)
		Kind.ANY:
			var r := scale * 0.5 * emphasis
			var pts := PackedVector2Array([
				center + Vector2(0, -r), center + Vector2(r, 0),
				center + Vector2(0, r), center + Vector2(-r, 0), center + Vector2(0, -r),
			])
			node.draw_polyline(pts, Color(0.541, 0.506, 0.443, 0.6), 1.5, true)

## Convenience: converts the common PressurePlate/TimedSensorGate
## ActorFilter ordinal (0=ANY, 1=PLAYER_ONLY, 2=ECHO_ONLY) to Kind, so call
## sites don't each re-declare the mapping.
static func kind_from_filter_ordinal(ordinal: int) -> Kind:
	match ordinal:
		1:
			return Kind.PLAYER_ONLY
		2:
			return Kind.ECHO_ONLY
		_:
			return Kind.ANY
