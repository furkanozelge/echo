extends SceneTree

## Lightweight headless test runner. No third-party test framework.
##
## Usage:
##   godot --headless --path . --script tests/run_tests.gd
##
## Test files live in res://tests/, are named test_*.gd, extend RefCounted,
## and expose parameterless methods named test_*() that return true (pass)
## or false (fail). Uncaught script errors count as a failure for that file.
##
## A test method may itself be a coroutine (uses `await` internally, e.g. to
## drive real physics via `await scene_tree.physics_frame`) — the runner
## always awaits the call, which is a no-op for plain synchronous tests.

const TESTS_DIR := "res://tests/"

func _initialize() -> void:
	var total := 0
	var failed := 0
	var failures: Array[String] = []

	for file_name in _list_test_files():
		var script: Script = load(TESTS_DIR + file_name)
		if script == null or not script.can_instantiate():
			failed += 1
			failures.append("%s: failed to load (parse/compile error)" % file_name)
			continue

		var instance: Object = script.new()
		for method in instance.get_method_list():
			var method_name: String = method.get("name", "")
			if not method_name.begins_with("test_"):
				continue
			total += 1
			var ok: bool = await instance.call(method_name)
			if not ok:
				failed += 1
				failures.append("%s::%s" % [file_name, method_name])

	# V4.3 ObjectDB-leak fix: hundreds of tests across the suite call
	# GameAudio.play() without ever waiting for the tone to finish, so
	# several pooled AudioStreamPlayers are still mid-playback here. Their
	# AudioStreamPlaybackWAV (and the AudioStreamWAV it wraps) get reported
	# as leaked at exit unless explicitly stopped first — see GameAudio.
	# stop_all(). Real gameplay hits the same _exit_tree() path on quit, so
	# this isn't test-only cleanup, just made explicit here since a
	# headless run fires far more events per second than a human ever would.
	# Looked up by path, not by the autoload's global identifier: this
	# script is compiled as the engine's --script entry point, earlier than
	# autoload global-name resolution is available to it (unlike every
	# other test file, which is loaded later, at runtime, from inside
	# _initialize() below).
	var game_audio: Node = root.get_node_or_null("GameAudio")
	if game_audio:
		game_audio.stop_all()

	print("---")
	print("Echo Loop tests: %d run, %d failed" % [total, failed])
	if failed > 0:
		for f in failures:
			print("  FAIL: %s" % f)
		print("---")
		quit(1)
		return

	print("All tests passed.")
	print("---")
	quit(0)

func _list_test_files() -> Array[String]:
	var result: Array[String] = []
	var dir := DirAccess.open(TESTS_DIR)
	if dir == null:
		return result
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.begins_with("test_") and file_name.ends_with(".gd"):
			result.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	result.sort()
	return result
