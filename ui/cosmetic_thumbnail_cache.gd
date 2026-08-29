class_name CosmeticThumbnailCache
extends RefCounted

## Pre-rendered 3D cosmetic thumbnails, generated ONCE per app session and
## cached (brief section 52/84/85/86: "pre-generate/cache... do NOT use 22
## simultaneous live viewports... only ONE live preview at a time"). A
## single temporary SubViewport is created, used sequentially to render
## every needed shape/color combination, then freed -- Market's own
## always-visible preview is a separate, single live SubViewport.

static var _shape_cache: Dictionary = {} # shape_id -> ImageTexture (navy, 3/4 camera).
static var _color_cache: Dictionary = {} # color_id -> ImageTexture (default shape, that color).
static var _generating: bool = false
static var _complete: bool = false

const THUMB_SIZE := Vector2i(220, 220)

## Shared 3/4 product-shot camera framing (also used by market_overlay.gd's
## live hero preview, so cards and the big preview read consistently).
## PREVIEW_CAMERA_SIZE is fixed globally (brief section 43) at ~1.5x the
## largest measured shape envelope across the 23-shape catalog (~2.29
## world units), not tuned per item.
const PREVIEW_CAMERA_DIR := Vector3(0.55, 1.05, 1.35) # normalized below.
const PREVIEW_CAMERA_DISTANCE := 4.0
const PREVIEW_CAMERA_TARGET := Vector3(0.0, 0.75, -0.05)
const PREVIEW_CAMERA_SIZE := 3.4

## Uses look_at_from_position rather than position+look_at: this can run
## the same frame a fresh camera is added to the tree, and Node3D.look_at
## errors ("Node not inside tree") if called before the node's transform
## is registered -- look_at_from_position has no such requirement.
static func place_preview_camera(cam: Camera3D) -> void:
	var dir := PREVIEW_CAMERA_DIR.normalized()
	var pos: Vector3 = PREVIEW_CAMERA_TARGET + dir * PREVIEW_CAMERA_DISTANCE
	cam.look_at_from_position(pos, PREVIEW_CAMERA_TARGET, Vector3.UP)

## Bug note: this used to check `not _shape_cache.is_empty()`, which went
## true after the FIRST thumbnail (generation fills the dict incrementally
## across ~150 awaited frames) -- callers waiting on "ready" would proceed
## with a mostly-empty cache. `_complete` is only set once every shape AND
## color has been rendered.
static func is_ready() -> bool:
	return _complete

static func shape_thumbnail(shape_id: StringName) -> Texture2D:
	return _shape_cache.get(shape_id)

static func color_thumbnail(color_id: StringName) -> Texture2D:
	return _color_cache.get(color_id)

## Must be called once, from a node already in the tree (so a temporary
## SubViewport can render). Awaits until every thumbnail is generated.
static func generate_all(host: Node) -> void:
	if _generating or _complete:
		return
	_generating = true

	var vp := SubViewport.new()
	vp.size = THUMB_SIZE
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(vp)

	var world := Node3D.new()
	vp.add_child(world)
	StudioLighting3D.build(world)
	# StudioLighting3D's key/fill pair is tuned for the top-down GAMEPLAY
	# camera (see its own header comment); viewed from this oblique 3/4
	# product-shot angle, whichever panel faces the camera can land in a
	# gap between the two lights and render near-black regardless of
	# camera azimuth (confirmed empirically -- the dark panel followed the
	# shape's own fixed "nose" orientation, not the camera angle). A third,
	# camera-aligned fill (roughly a photography "headlamp") guarantees
	# whatever the camera is actually looking at gets some light.
	# Character rebuild pass: at 0.7 -- stronger than either of
	# StudioLighting3D's own key (1.0) or fill (0.55) -- this "headlamp"
	# was the dominant light in the whole rig. A light aligned with the
	# camera's own view direction is exactly the classic "on-camera flash"
	# problem: every camera-facing facet receives near-identical
	# intensity, which is precisely why a real Market capture showed the
	# equipped shape as a flat black silhouette with almost no facet
	# shading at all (a named product complaint -- "reads like a dark
	# static lump"). Cut down so it still lifts a fully-unlit panel out of
	# pure black without erasing the key light's own directional gradient.
	var cam_dir := PREVIEW_CAMERA_DIR.normalized()
	var cam_fill := DirectionalLight3D.new()
	cam_fill.name = "CameraFill"
	cam_fill.light_energy = 0.22
	cam_fill.shadow_enabled = false
	cam_fill.look_at_from_position(Vector3.ZERO, -cam_dir, Vector3.UP)
	world.add_child(cam_fill)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	# Fixed globally (not per-item, brief section 43) at 1.5x the largest
	# measured shape envelope (~2.29 world units across the 23-shape
	# catalog) so every card/preview shows the full silhouette with margin
	# -- the previous fixed size/position combination cropped the top and
	# bottom of every shape, never actually seen until real GPU rendering
	# was available this pass.
	cam.size = PREVIEW_CAMERA_SIZE
	world.add_child(cam)
	place_preview_camera(cam)
	cam.current = true
	var floor_plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6.0, 6.0)
	floor_plane.mesh = pm
	floor_plane.material_override = Materials3D.floor_ivory()
	world.add_child(floor_plane)

	var navy := PlayerColorCatalog.get_color(PlayerColorCatalog.DEFAULT_COLOR_ID)
	var host_tree := host.get_tree()

	for shape in PlayerShapeCatalog.all():
		var model := Player3D.build(Materials3D.player_material_for(navy), false, shape.id)
		world.add_child(model)
		for i in 3:
			await host_tree.process_frame
		var img := vp.get_texture().get_image()
		_shape_cache[shape.id] = ImageTexture.create_from_image(img)
		model.queue_free()
		await host_tree.process_frame

	var default_shape_id := PlayerShapeCatalog.DEFAULT_SHAPE_ID
	for color in PlayerColorCatalog.all():
		var model := Player3D.build(Materials3D.player_material_for(color), false, default_shape_id)
		world.add_child(model)
		for i in 3:
			await host_tree.process_frame
		var img := vp.get_texture().get_image()
		_color_cache[color.id] = ImageTexture.create_from_image(img)
		model.queue_free()
		await host_tree.process_frame

	vp.queue_free()
	_generating = false
	_complete = true
