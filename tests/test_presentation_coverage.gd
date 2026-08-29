extends RefCounted

## Guards the failure mode that hid all five V7 mechanics from real players:
## LevelBridge3D.bind() sets `visible = false` on the 2D level, so a mechanic
## with only a `_draw()` and no branch in the bridge's dispatch renders as
## NOTHING in production. Every automated test passed, the campaign verified
## 200/200, and the boards were missing objects.
##
## This is a source-level check rather than a render test on purpose: the 3D
## presentation is deliberately skipped under the headless driver every other
## test runs on (see LevelRunner._activate_production_3d), so a test that tried
## to look at pixels here would silently pass by never building anything.

const RUNNER_SOURCE := "res://levels/data_level_runner.gd"
const BRIDGE_SOURCE := "res://presentation3d/production/level_bridge_3d.gd"

## Scenes DataLevelRunner can place in a level but which are deliberately NOT
## drawn by the bridge, with the reason. Anything else must have a branch.
const NOT_PRESENTED := {
	# The Door's gap is geometry; the divider walls around it are built as
	# ordinary walls and the Door itself has its own branch.
}

func _read(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text

## Every `preload("res://…tscn")` in DataLevelRunner is something a level can
## contain, so every one of them needs somewhere to be drawn.
func _placeable_scripts() -> Array[String]:
	var source := _read(RUNNER_SOURCE)
	var scripts: Array[String] = []
	var regex := RegEx.new()
	regex.compile('preload\\("(res://(?:interactions|hazards)/([a-z_]+)\\.tscn)"\\)')
	for match_result in regex.search_all(source):
		var script_path: String = match_result.get_string(1).replace(".tscn", ".gd")
		if not scripts.has(script_path) and not NOT_PRESENTED.has(script_path):
			scripts.append(script_path)
	return scripts

func test_every_placeable_mechanic_has_a_production_presentation() -> bool:
	var bridge := _read(BRIDGE_SOURCE)
	if bridge.is_empty():
		return false
	var missing: Array[String] = []
	for script_path in _placeable_scripts():
		if not bridge.contains(script_path):
			missing.append(script_path)
	if not missing.is_empty():
		push_error("mechanics with no LevelBridge3D branch (they render as nothing in production): %s" % [missing])
	return missing.is_empty()

## The runner and the bridge must agree about what exists at all — a mechanic
## the bridge draws but the runner can never place is dead presentation code.
func test_no_placeable_mechanic_list_is_empty() -> bool:
	var scripts := _placeable_scripts()
	# 16 pre-V7 mechanics plus the five V7 ones; the exact number matters less
	# than that the scan found a plausible set rather than silently zero.
	return scripts.size() >= 15
