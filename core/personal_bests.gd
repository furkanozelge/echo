class_name PersonalBests
extends RefCounted

## Smallest useful Personal Best system (Phase 4, breadth-pass-2): tracks
## exactly one metric — fewest Echoes used to complete a level — because
## Echo count directly reflects temporal planning efficiency, the thing
## this game is actually about. Deliberately NOT a general scoring system:
## no completion time, no combined score, no leaderboard.
##
## Stored SEPARATELY from CampaignProgress (own save file) rather than as
## extra fields on it, so a corrupt/reset best-tracking file can never
## take campaign unlock/completion state down with it, and vice versa.
## Keyed by stable level id (String, works identically for v1/v2/v3 ids)
## — level order/count changing never invalidates an existing best.

const SAVE_PATH := "user://personal_bests.json"
const SAVE_VERSION := 1

var best_echo_count: Dictionary = {} # StringName id -> int.

static func load_or_default() -> PersonalBests:
	if not FileAccess.file_exists(SAVE_PATH):
		return PersonalBests.new()

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return PersonalBests.new()
	var text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return PersonalBests.new()
	var data: Dictionary = parsed
	if not (data.get("best_echo_count") is Dictionary):
		return PersonalBests.new()

	var bests := PersonalBests.new()
	for id in (data["best_echo_count"] as Dictionary).keys():
		var value: Variant = data["best_echo_count"][id]
		if id is String and (value is int or value is float):
			bests.best_echo_count[StringName(id)] = int(value)
	return bests

func save() -> void:
	var serializable := {}
	for id in best_echo_count.keys():
		serializable[String(id)] = best_echo_count[id]
	var data := {"version": SAVE_VERSION, "best_echo_count": serializable}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return # best-effort: a failed write should not crash a level completion.
	file.store_string(JSON.stringify(data))
	file.close()

## Returns -1 if no best is recorded yet for this level.
func get_best(id: StringName) -> int:
	return best_echo_count.get(id, -1)

## Records `echo_count` as the new best for `id` if it's an improvement (or
## the first result). Returns true if this call actually improved the best,
## so callers can show "new best" feedback without a separate comparison.
func record_attempt(id: StringName, echo_count: int) -> bool:
	var current: int = best_echo_count.get(id, -1)
	if current >= 0 and echo_count >= current:
		return false
	best_echo_count[id] = echo_count
	save()
	return true
