class_name Door3D
extends RefCounted

## Door mechanism seated in the central divider's opening.
##
## Built from the target's own Door crop rather than from a guess about
## what a "thin shutter" should be. That crop shows, end to end: a BRIGHT
## bronze collar standing in each wall socket, a MID-GREY translucent
## panel spanning between them (paler along its top edge, darker below),
## and a fine golden BRAID — two interwoven waves — running the length of
## the panel. It is not a plank, and it is not a bare line.
##
## The braid is approximated with a short run of thin angled segments
## alternating above and below the panel's centreline; at the scale this
## renders it reads as the woven trace the target shows.

## Bumped from 6 — more, smaller segments read as a fine woven trace;
## fewer, larger ones (the original) read as a bold chunky zigzag that
## grabbed more visual attention than the target's quiet central detail.
const BRAID_SEGMENTS := 9

static func build(gap_size_px: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = "Door3D"

	var wall_height: float = Board3D.WALL_HEIGHT - Board3D.floor_y
	var gap_w: float = gap_size_px.x * Geo3DUtils.UNITS_PER_PX
	var thickness: float = gap_size_px.y * Geo3DUtils.UNITS_PER_PX * Wall3D.VISUAL_THICKNESS_MULT

	# Product design phase 2 (gate family): collars widened from 0.075 —
	# when the shutter retracts to near-nothing (see LevelBridge3D.
	# _sync_doors' 0.04 open scale), the collars were the only thing left
	# framing the opening and were too thin to read as real terminals,
	# leaving "open" as a bare gap. Wider collars keep the opening
	# visually bounded by real architecture even with the barrier gone.
	var collar_w: float = gap_w * 0.14
	var bridge_w: float = gap_w - collar_w * 2.0
	var bridge_h: float = wall_height * 0.56

	var bridge := CSGBox3D.new()
	bridge.name = "Shutter"
	bridge.size = Vector3(bridge_w, bridge_h, thickness * 0.46)
	bridge.position = Vector3(0, bridge_h * 0.5, 0)
	bridge.material = Materials3D.door_shutter()
	root.add_child(bridge)

	# Pale strip along the panel's UP-SCREEN edge. At this camera the Door
	# is read almost entirely off its top face, so the target's "lighter
	# along the top" is a strip across that face, not a taller slab.
	var cap := CSGBox3D.new()
	cap.name = "ShutterCap"
	cap.size = Vector3(bridge_w, bridge_h * 0.14, thickness * 0.20)
	cap.position = Vector3(0, bridge_h * 0.96, -thickness * 0.15)
	cap.material = Materials3D.door_shutter_cap()
	root.add_child(cap)

	var braid_mat := Materials3D.door_trace()
	var seg_w: float = bridge_w / float(BRAID_SEGMENTS)
	for i in BRAID_SEGMENTS:
		var t: float = (float(i) + 0.5) / float(BRAID_SEGMENTS)
		var x: float = lerpf(-bridge_w * 0.5, bridge_w * 0.5, t)
		for lane in [-1.0, 1.0]:
			var seg := CSGBox3D.new()
			seg.name = "BraidSegment"
			# Laid flat ON the panel's top face and yawed in the XZ plane,
			# because that face is what the camera actually sees. Rotating
			# these in XY instead put the braid on the panel's front edge,
			# where it read as a dotted line under the Door.
			seg.size = Vector3(seg_w * 0.95, bridge_h * 0.06, thickness * 0.032)
			seg.position = Vector3(x, bridge_h * 0.97, lane * thickness * 0.06)
			var dir: float = 1.0 if (i % 2 == 0) else -1.0
			seg.rotation_degrees = Vector3(0, dir * lane * 18.0, 0)
			seg.material = braid_mat
			root.add_child(seg)

	for side in [-1.0, 1.0]:
		var collar := CSGBox3D.new()
		collar.name = "Collar"
		collar.size = Vector3(collar_w, wall_height * 0.80, thickness * 0.82)
		collar.position = Vector3(side * (gap_w * 0.5 - collar_w * 0.5), wall_height * 0.40, 0)
		collar.material = Materials3D.door_terminal()
		root.add_child(collar)

	# Product design phase 2 (gate family): a permanent bronze guide rail
	# spanning the full opening at floor level, NEVER retracted — when the
	# shutter panel slides away the opening previously had nothing left to
	# read as "a real mechanism," just bare gap. This is the physical
	# track the shutter is understood to ride on, so "open" still shows a
	# manufactured system, not just absence.
	var rail := CSGBox3D.new()
	rail.name = "GuideRail"
	rail.size = Vector3(gap_w * 0.97, bridge_h * 0.06, thickness * 0.14)
	rail.position = Vector3(0, bridge_h * 0.06, thickness * 0.28)
	rail.material = Materials3D.bronze()
	root.add_child(rail)

	return root
