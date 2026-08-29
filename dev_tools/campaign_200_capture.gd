extends SceneTree

## DEV-ONLY QA capture for the 200-level campaign (§44).
##
## Renders every level through the REAL production presentation — the same 3D
## bridge a player sees, not a schematic — then composes the contact sheets the
## campaign is audited against: per chapter, all 200 at once, and the targeted
## sheets for the first ten, the new mechanics, and the final twenty.
##
## MUST run WITHOUT --headless: LevelRunner._activate_production_3d() short-
## circuits under the dummy rendering driver (no RenderingDevice), so a headless
## run would silently capture the legacy 2D presentation instead of the real one.
##
## Usage: godot --path . --script dev_tools/campaign_200_capture.gd
## Writes dev_tools/captures/campaign_200/.

const OUT_DIR := "res://dev_tools/captures/campaign_200/"
const SOLUTIONS_PATH := "res://dev_tools/campaign_200/solutions.json"

const THUMB := Vector2i(216, 384)   # 1/5 of the 1080x1920 viewport.
const SETTLE_FRAMES := 26           # enough for the 3D bridge to build and the camera to frame.
const PAD := 8
const THUMB_DIR := "res://dev_tools/captures/campaign_200/thumbs/"

var _thumbs: Dictionary = {}        # level id -> Image

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(THUMB_DIR))
	# --sheets-only recomposes from the thumbnails already on disk, so fixing a
	# sheet's layout does not mean re-rendering two hundred levels.
	var sheets_only: bool = OS.get_cmdline_user_args().has("--sheets-only")
	# --active-only regenerates just the active-states sheet, which is ten
	# levels rather than two hundred.
	if OS.get_cmdline_user_args().has("--active-only"):
		await _capture_active_states()
		print("---")
		print("QA CAPTURE: active-states sheet written to %s" % OUT_DIR)
		quit(0)
		return
	var ids := _ordered_ids()
	if ids.is_empty():
		push_error("no solutions.json — run dev_tools/campaign_200/build.py first")
		quit(1)
		return

	for i in ids.size():
		var id: String = ids[i]
		var thumb_path := THUMB_DIR + id + ".png"
		var image: Image
		if sheets_only:
			image = Image.load_from_file(ProjectSettings.globalize_path(thumb_path))
			if image == null:
				continue
		else:
			image = await _capture(id)
			if image == null:
				continue
			# LEVEL_200_CAPSTONE keeps full resolution — it is the one board
			# worth looking at closely rather than in a grid.
			if id == ids[ids.size() - 1]:
				image.save_png(OUT_DIR + "LEVEL_200_CAPSTONE.png")
			image.resize(THUMB.x, THUMB.y, Image.INTERPOLATE_LANCZOS)
			image.save_png(thumb_path)
		# blit_rect is a straight memory copy and silently does nothing when the
		# formats differ — the viewport hands back RGB8 while the sheet is
		# RGBA8, which produced two hundred blank contact sheets before this
		# line existed.
		image.convert(Image.FORMAT_RGBA8)
		_thumbs[id] = image
		if not sheets_only and i % 20 == 19:
			print("captured %d/%d" % [i + 1, ids.size()])

	for chapter in range(1, 11):
		var slice := ids.slice((chapter - 1) * 20, chapter * 20)
		_sheet(slice, 4, OUT_DIR + "CHAPTER_%02d_CONTACT_SHEET.png" % chapter)
	_sheet(ids, 10, OUT_DIR + "ALL_200_LEVELS_CONTACT_SHEET.png")
	_sheet(ids.slice(0, 10), 5, OUT_DIR + "FIRST_10_LEVELS.png")
	_sheet(ids.slice(20, 40), 5, OUT_DIR + "ECHO_CHAPTER_HIGHLIGHTS.png")
	_sheet(ids.slice(80, 100), 5, OUT_DIR + "MID_CAMPAIGN_HIGHLIGHTS.png")
	_sheet(ids.slice(140, 160), 5, OUT_DIR + "LATE_CAMPAIGN_HIGHLIGHTS.png")
	_sheet(ids.slice(180, 200), 5, OUT_DIR + "FINAL_20_LEVELS.png")
	# One introducing level per V7 mechanic, in the order the campaign teaches
	# them — the sheet that answers "are these actually distinguishable?".
	_sheet(NEW_MECHANIC_LEVELS, 5, OUT_DIR + "NEW_MECHANICS_OVERVIEW.png")

	if not sheets_only:
		await _capture_active_states()

	print("---")
	print("QA CAPTURE: %d level thumbnails, sheets written to %s" % [_thumbs.size(), OUT_DIR])
	quit(0)

## One introducing level per V7 mechanic: Memory Latch, Beacon, Delay, Pulse,
## Teleport, Flow Strip, Direction Sensor, XOR, Counter, Resonance.
const NEW_MECHANIC_LEVELS := ["c03_l046", "c04_l064", "c04_l070", "c04_l073",
	"c05_l088", "c06_l107", "c07_l121", "c07_l124", "c07_l127", "c08_l141"]

## The idle sheet shows what each mechanic looks like at rest. This shows what
## it looks like DOING something, which is the half a still frame usually
## misses — a relay mid-countdown, a Beacon on the beat, a ring filling.
##
## Each mechanic is driven through its own public API rather than by playing
## the level: the point is to photograph the ACTIVE presentation, not to prove
## the level is solvable (verify_campaign_200.gd already does that).
func _capture_active_states() -> void:
	_thumbs.clear()
	for id in NEW_MECHANIC_LEVELS:
		var path := "res://levels/scenes_200/%s.tscn" % id
		if not ResourceLoader.exists(path):
			continue
		var level: Node2D = load(path).instantiate()
		root.add_child(level)
		var player: Node = level.get("_player")
		if player != null:
			player.set_input_enabled(false)
		for i in SETTLE_FRAMES:
			await process_frame

		for door in level.get_built("door"):
			door.set_open(true)
		for plate in level.get_built("plate"):
			plate.call("_change_occupants", 1)
		# ToggleSwitch has no public "turn on" — it flips on actor contact — so
		# the photograph drives its own presentation state directly. This is a
		# capture script, not gameplay: nothing here is a code path a player
		# reaches.
		for toggle in level.get_built("toggle"):
			toggle.call("_on_entered", player)
		for reso in level.get_built("resonance"):
			for i in reso.required_actors:
				reso.call("_change", 1, i == 0)
		for relay in level.get_built("relay"):
			relay.configure_source_count(maxi(relay.get("_sources").size(), 1))
			relay.set_source_active(0, true)
			relay.set_tick(relay.param_ticks + 1)
		# Advance the tick-driven mechanics to a pulse rather than a gap.
		for beacon in level.get_built("beacon"):
			for tick in beacon.period_ticks:
				beacon.set_tick(tick)
				if beacon.is_active:
					break
		for i in 20:
			await process_frame

		var image: Image = root.get_viewport().get_texture().get_image()
		image.resize(THUMB.x, THUMB.y, Image.INTERPOLATE_LANCZOS)
		image.convert(Image.FORMAT_RGBA8)
		_thumbs[id] = image
		level.queue_free()
		await process_frame
	_sheet(NEW_MECHANIC_LEVELS, 5, OUT_DIR + "NEW_MECHANICS_ACTIVE_STATES.png")

func _ordered_ids() -> Array:
	if not FileAccess.file_exists(SOLUTIONS_PATH):
		return []
	var file := FileAccess.open(SOLUTIONS_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return []
	var ids: Array = (parsed as Dictionary).keys()
	ids.sort_custom(func(a, b): return parsed[a]["index"] < parsed[b]["index"])
	return ids

func _capture(id: String) -> Image:
	var path := "res://levels/scenes_200/%s.tscn" % id
	if not ResourceLoader.exists(path):
		push_warning("scene missing: %s" % path)
		return null
	var level: Node2D = load(path).instantiate()
	root.add_child(level)
	# The Player would otherwise drift on whatever input state is lying around.
	var player: Node = level.get("_player")
	if player != null:
		player.set_input_enabled(false)
	for i in SETTLE_FRAMES:
		await process_frame
	var image: Image = root.get_viewport().get_texture().get_image()
	level.queue_free()
	await process_frame
	return image

## Composes a grid of already-captured thumbnails, in campaign order, reading
## left to right then top to bottom — so a cell's campaign number is its
## position in the sheet plus the sheet's own starting level.
func _sheet(ids: Array, columns: int, out_path: String) -> void:
	var present: Array = ids.filter(func(id): return _thumbs.has(id))
	if present.is_empty():
		return
	var rows: int = int(ceil(float(present.size()) / float(columns)))
	var cell := Vector2i(THUMB.x + PAD, THUMB.y + PAD)
	var sheet := Image.create(cell.x * columns + PAD, cell.y * rows + PAD, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.965, 0.949, 0.902)) # Palette.BACKGROUND — the sheet should read as the game's own paper.

	for i in present.size():
		var id: String = present[i]
		var thumb: Image = _thumbs[id]
		var origin := Vector2i(PAD + (i % columns) * cell.x, PAD + int(i / columns) * cell.y)
		sheet.blit_rect(thumb, Rect2i(Vector2i.ZERO, thumb.get_size()), origin)

	sheet.save_png(out_path)
	print("  %s  (%d cells)" % [out_path.get_file(), present.size()])
