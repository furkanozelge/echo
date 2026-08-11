class_name CampaignProgress
extends RefCounted

## Owns campaign progression state ONLY: which levels are unlocked/
## completed, and which was last played — never a level run's internal
## state (that's GameSession's job) and never scene paths (that's
## CampaignRegistryFinal's job). Tracks the curated candidate final
## campaign (CampaignRegistryFinal — 26 levels selected/reordered from
## the Campaign v2 + v3 prototype pool during campaign curation).
## Campaign v1, Campaign v2, and the full v3 prototype pool all remain
## intact for reference/dev access but are no longer the player-facing
## progression path.
##
## Persisted locally via a small versioned JSON file. Corrupt, missing, or
## unsupported-future-version save data fails safely to a fresh baseline
## (only the first campaign level unlocked) rather than crashing.
##
## Save schema has been stable since v1 (unlocked/completed/current, all
## string level ids); v2 added one real behavior change worth versioning:
## unknown level ids (e.g. a level removed/renamed after a campaign
## reorder) are now dropped instead of trusted blindly, since an
## unrecognized id reaching CampaignRegistry could otherwise point
## level-select or "current" at nothing. This same sanitization is what
## makes switching the live registry from V2 to Final safe: any save
## written against the old V2 order simply has its now-foreign ids
## dropped and falls back to a fresh baseline — no bespoke migration code
## needed for the registry swap itself.

const SAVE_PATH := "user://campaign_progress.json"
const SAVE_VERSION := 2
const MIN_SUPPORTED_VERSION := 1 # oldest schema we still know how to read and migrate.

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

	# Missing "version" is a pre-versioning legacy save — treat as v1 rather
	# than rejecting it outright; a future version we don't understand yet
	# is not safe to guess at, so that still falls back to default.
	# JSON.parse_string() always returns numbers as float, never int, so
	# checking `is int` here would silently treat every real save's version
	# as missing — accept both numeric types and cast.
	var raw_version: Variant = data.get("version")
	var version: int
	if raw_version == null:
		version = 1
	elif raw_version is float or raw_version is int:
		version = int(raw_version)
	else:
		return _default() # malformed version field (e.g. a string) — don't guess.
	if version < MIN_SUPPORTED_VERSION or version > SAVE_VERSION:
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

	progress._sanitize_against_registry() # covers both a v1 migration and normal defense-in-depth.
	if progress.unlocked.is_empty(): # a save with nothing valid left unlocked is not a usable baseline.
		return _default()
	return progress

## Drops any id CampaignRegistry no longer recognizes (a level removed or
## renamed since the save was written), and repoints `current` at a valid
## unlocked level if it no longer is one. This is what makes a v1->v2
## migration safe, and also protects every future load against a
## partially-foreign save (e.g. copied from a different build).
func _sanitize_against_registry() -> void:
	unlocked = unlocked.filter(func(id: StringName) -> bool: return CampaignRegistryFinal.has_level(id))
	completed = completed.filter(func(id: StringName) -> bool: return CampaignRegistryFinal.has_level(id))
	if not CampaignRegistryFinal.has_level(current) or not unlocked.has(current):
		current = unlocked.back() if not unlocked.is_empty() else &""

static func _default() -> CampaignProgress:
	var progress := CampaignProgress.new()
	progress.unlocked = [CampaignRegistryFinal.ORDER[0]]
	progress.current = CampaignRegistryFinal.ORDER[0]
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
	var next_id := CampaignRegistryFinal.next_after(id)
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
	unlocked = [CampaignRegistryFinal.ORDER[0]]
	completed = []
	current = CampaignRegistryFinal.ORDER[0]
	save()
