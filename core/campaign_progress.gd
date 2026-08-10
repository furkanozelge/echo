class_name CampaignProgress
extends RefCounted

## Owns campaign progression state ONLY: which levels are unlocked/
## completed, and which was last played — never a level run's internal
## state (that's GameSession's job) and never scene paths (that's
## CampaignRegistry's job).
##
## Persisted locally via a small versioned JSON file. Corrupt or missing
## save data fails safely to a fresh baseline (only the first campaign
## level unlocked) rather than crashing or leaving progression undefined.

const SAVE_PATH := "user://campaign_progress.json"
const SAVE_VERSION := 1

var unlocked: Array[StringName] = []
var completed: Array[StringName] = []
var current: StringName = &""

static func load_or_default() -> CampaignProgress:
	if not FileAccess.file_exists(SAVE_PATH):
		return _default()

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return _default()
	var text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return _default()
	var data: Dictionary = parsed
	if data.get("version", -1) != SAVE_VERSION:
		return _default()
	if not (data.get("unlocked") is Array) or not (data.get("completed") is Array) or not (data.get("current") is String):
		return _default()

	var progress := CampaignProgress.new()
	for id in data["unlocked"]:
		if id is String:
			progress.unlocked.append(StringName(id))
	for id in data["completed"]:
		if id is String:
			progress.completed.append(StringName(id))
	progress.current = StringName(data["current"])

	if progress.unlocked.is_empty(): # a save with nothing unlocked is not a valid baseline.
		return _default()
	return progress

static func _default() -> CampaignProgress:
	var progress := CampaignProgress.new()
	progress.unlocked = [CampaignRegistry.ORDER[0]]
	progress.current = CampaignRegistry.ORDER[0]
	return progress

func save() -> void:
	var data := {
		"version": SAVE_VERSION,
		"unlocked": unlocked.map(func(id: StringName) -> String: return String(id)),
		"completed": completed.map(func(id: StringName) -> String: return String(id)),
		"current": String(current),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return # best-effort: a failed write should not crash a level completion.
	file.store_string(JSON.stringify(data))
	file.close()

func is_unlocked(id: StringName) -> bool:
	return unlocked.has(id)

func is_completed(id: StringName) -> bool:
	return completed.has(id)

## Marks a level completed, unlocks the next campaign-order level (if any
## and not already unlocked), sets it as current, and saves. Idempotent:
## completing an already-completed level is safe and just re-saves.
func mark_completed(id: StringName) -> void:
	if not completed.has(id):
		completed.append(id)
	current = id # always true even if this is the last campaign level (no "next" to move to).
	var next_id := CampaignRegistry.next_after(id)
	if next_id != &"":
		if not unlocked.has(next_id):
			unlocked.append(next_id)
		current = next_id
	save()

func set_current(id: StringName) -> void:
	current = id
	save()

## Explicit developer action only — never called from normal gameplay flow.
## A full in-level restart (GameSession.full_restart) must never reach this;
## GameSession has no reference to CampaignProgress at all.
func reset_campaign() -> void:
	unlocked = [CampaignRegistry.ORDER[0]]
	completed = []
	current = CampaignRegistry.ORDER[0]
	save()
