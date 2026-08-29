class_name VisualWorld3D
extends RefCounted

## HERO ART-DIRECTION SCENE. Assembles the real production components
## (Board3D / Wall3D / Player3D / Plate3D / Door3D / Echo3D / Exit3D /
## FloorGrooves3D) into the composition of
## dev_tools/reference/approved_target.png, so component art direction can
## be judged against the reference directly.
##
## Every layout number below is a MEASURED normalised coordinate taken
## from the target with dev_tools/reference/measure.py, expressed as a
## fraction of the board's interior floor. Judging art direction off a
## production level instead meant comparing across two different board
## aspect ratios — l4's arena is 0.60 wide/tall, the target's interior is
## 0.507 — which made board proportion, object scale and page margins
## impossible to read as separate problems.
##
## This is NOT a campaign level and carries no collision: production
## levels keep deriving their geometry from real level data through
## LevelBridge3D, which uses these same components.

## Interior floor in level-space px, at the target's measured aspect.
## Sized so the FINISHED BOARD (interior + 2x the shell wall) lands on the
## target's measured board aspect of 0.511, not so the interior alone
## does — the shell adds a fixed thickness to both axes, which skews a
## tall rectangle's ratio noticeably.
const INTERIOR := Vector2(900.0, 1900.0)
const WALL_THICKNESS := 28.0
## Perimeter reconstruction (campaign/visual-identity continuation brief):
## reduced from 40 — the brief's own critique of the target comparison was
## "too thick a graphite band... reduce dark mass through plan thickness,
## not just brightening black into gray." Purely a presentation constant
## (2D collision uses its own separate LevelRunner.WALL_THICKNESS=28,
## untouched), so thinning it changes nothing about gameplay.
const BOARD_WALL_THICKNESS := 30.0

# --- measured target positions, normalised to the interior floor -------
const PLAYER_N := Vector2(0.481, 0.163)
const ECHO_N := Vector2(0.478, 0.664)
const EXIT_N := Vector2(0.478, 0.906)
const PLATE_N := Vector2(0.859, 0.233)
const DIVIDER_N := 0.4895
const DOOR_GAP_N := 0.27
const DOOR_CENTRE_N := 0.475
const BAY_LEFT_N := 0.716
const BAY_TOP_N := 0.150
const BAY_BOTTOM_N := 0.308

const EXIT_RADIUS := 112.0
const PLATE_RADIUS := 52.0

static func _p(n: Vector2) -> Vector2:
	return Vector2(n.x * INTERIOR.x, n.y * INTERIOR.y) - INTERIOR * 0.5

static func build_prototype() -> Node3D:
	var root := Node3D.new()
	root.name = "VisualWorld3D"

	# The board's perimeter wall is DELIBERATELY thinner than an interior
	# wall. Measured on the target, the outer shell adds ~27px per side to
	# the interior, while the divider reads ~78px thick. That is not an
	# inconsistency: a perimeter wall is seen almost purely as its top
	# face, whereas an interior wall also exposes a side face to the
	# camera's slight tilt. Driving both from one multiplier made the
	# outer frame roughly twice as heavy as the target's.
	root.add_child(Board3D.build(INTERIOR, BOARD_WALL_THICKNESS))

	var divider_y: float = DIVIDER_N * INTERIOR.y
	var gap_w: float = DOOR_GAP_N * INTERIOR.x
	var gap_centre: float = DOOR_CENTRE_N * INTERIOR.x
	var gap_left: float = gap_centre - gap_w * 0.5
	var gap_right: float = gap_centre + gap_w * 0.5

	_wall(root, Vector2(gap_left + BOARD_WALL_THICKNESS, WALL_THICKNESS), Vector2(gap_left * 0.5 - BOARD_WALL_THICKNESS * 0.5, divider_y))
	var right_seg: float = INTERIOR.x - gap_right + BOARD_WALL_THICKNESS
	_wall(root, Vector2(right_seg, WALL_THICKNESS),
		Vector2(gap_right + right_seg * 0.5, divider_y))

	var door := Door3D.build(Vector2(gap_w, WALL_THICKNESS))
	door.position = Geo3DUtils.point_to_3d(_p(Vector2(DOOR_CENTRE_N, DIVIDER_N)), Board3D.floor_top_y)
	root.add_child(door)

	# Plate bay — the shared template, so hero and production build the
	# identical pocket rather than each growing its own version.
	PlateBay3D.build(root, Vector2(PLATE_N.x * INTERIOR.x, PLATE_N.y * INTERIOR.y),
		Rect2(Vector2.ZERO, INTERIOR), PlateBay3D.Facing.LEFT,
		WALL_THICKNESS, INTERIOR * 0.5)

	var plate := Plate3D.build(PLATE_RADIUS)
	plate.position = Geo3DUtils.point_to_3d(_p(PLATE_N), Board3D.floor_top_y)
	root.add_child(plate)

	var player := Player3D.build(Materials3D.player_navy())
	player.position = Geo3DUtils.point_to_3d(_p(PLAYER_N), Board3D.floor_top_y)
	root.add_child(player)

	var echo := Echo3D.build()
	echo.position = Geo3DUtils.point_to_3d(_p(ECHO_N), Board3D.floor_top_y)
	root.add_child(echo)

	var exit3d := Exit3D.build(EXIT_RADIUS)
	exit3d.position = Geo3DUtils.point_to_3d(_p(EXIT_N), Board3D.floor_top_y)
	root.add_child(exit3d)

	var arena := Rect2(Vector2.ZERO, INTERIOR)
	root.add_child(FloorGrooves3D.build(arena, divider_y, gap_centre,
		Vector2(EXIT_N.x * INTERIOR.x, EXIT_N.y * INTERIOR.y), INTERIOR * 0.5))

	return root

static func _wall(root: Node3D, size_px: Vector2, centre_px: Vector2) -> void:
	root.add_child(Wall3D.build(size_px, centre_px - INTERIOR * 0.5))
