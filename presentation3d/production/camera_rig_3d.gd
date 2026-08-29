class_name CameraRig3D
extends RefCounted

## Builds the production orthographic Camera3D from real level bounds —
## same slight-tilt/top-down composition as the art-direction prototype
## (dev_tools/target_3d_prototype.gd), generalized to arbitrary arena
## sizes instead of the prototype's hand-picked constants.

## Breathing room around the board. Re-measured directly off a real L4
## production render against the target (dark-pixel bounding box, both
## normalised to their own image size): target board is 70.4% of frame
## width / 79.6% of height. At 1.285 (tuned against the OLD hero-only
## VisualWorld3D composition, before hero switched to sharing the real
## level's own LevelBridge3D/camera) ours came in at 77.5%/78.0% — close
## on height, notably too wide. 1.309 (below), paired with
## LevelBridge3D.TARGET_SHELL_ASPECT's matching re-tune, lands both axes
## within a percentage point of target.
const MARGIN_FACTOR := 1.309
const MAX_SIZE := 26.0 # safety clamp — keeps Player readable on very large levels.
const MIN_SIZE := 6.0

## Tilt angle from straight-down, in degrees. Mutable (not const) for the
## calibration matrix. Round 2 pushed this to 24deg to PROVE depth could
## read at all — round 3 (against the actual target image, not just "is
## 3D visible") walked it back down: the target is almost top-down, with
## depth sold by wall side-face shading/shadow/recess, not by an obvious
## camera tilt. 24deg read as "tilted 3D game camera"; the target never
## does. See dev_tools/depth_calibration_capture.gd round 4.
static var TILT_DEGREES := 16.0

static func build(viewport_size: Vector2, arena_size_px: Vector2) -> Camera3D:
	var arena_world: Vector2 = Geo3DUtils.size_to_3d(arena_size_px)
	var viewport_aspect: float = viewport_size.x / viewport_size.y

	var size_by_height: float = arena_world.y * MARGIN_FACTOR
	var size_by_width: float = (arena_world.x * MARGIN_FACTOR) / viewport_aspect
	var size: float = clampf(maxf(size_by_height, size_by_width), MIN_SIZE, MAX_SIZE)

	var cam := Camera3D.new()
	cam.name = "MainCamera"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = size
	return cam

## Must be called after the camera is already inside the tree (look_at
## requires a valid global transform context) — mirrors the prototype's
## own add_child-then-look_at_from_position ordering.
## How far the camera sits from the board. Framing is set entirely by
## cam.size under an orthographic projection, so this only needs to clear
## the geometry — but it is NOT free: DirectionalLight3D's shadow
## cascades are sized from the CAMERA, so parking the camera at
## `size * 0.9` (~20 units on a tall board) pushed the board out to the
## edge of directional_shadow_max_distance and faded every cast shadow
## away, including the Player's. Keeping the camera close keeps the whole
## board inside the first, highest-resolution cascade.
const CAMERA_DISTANCE := 9.0

## Fraction of the shell's own world-space height to bias the look-at
## target toward +Z (down-screen). The target's board sits with visibly
## MORE breathing room above it than below (measured: top margin 232px
## vs bottom 109px, a ~2.13:1 split, not the symmetric centering a
## look-at-the-origin camera produces) — presumably composed that way to
## leave room under the HUD title. Looking at a point below the arena's
## true centre shifts the rendered board visually UPWARD in frame,
## opening up exactly that extra top margin without moving any gameplay
## geometry. 0.048 was solved directly from the L4 arena's own shell
## height against the measured target margin ratio.
const VERTICAL_BIAS_RATIO := -0.048

static func place(cam: Camera3D, shell_height_world: float = 0.0) -> void:
	var rad: float = deg_to_rad(TILT_DEGREES)
	var y: float = CAMERA_DISTANCE
	var z: float = y * tan(rad)
	var look_z: float = shell_height_world * VERTICAL_BIAS_RATIO
	cam.look_at_from_position(Vector3(0, y, z), Vector3(0, 0, look_z), Vector3.UP)
	cam.current = true
