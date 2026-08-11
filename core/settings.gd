class_name Settings
extends RefCounted

## Player-facing presentation/accessibility preferences ONLY — sound,
## haptics, reduced motion. Deliberately a separate save file from
## CampaignProgress: corrupt or reset settings must never touch campaign
## unlock/completion state, and vice versa (Phase 42 of the V4.1 brief).
##
## Not versioned like CampaignProgress: the schema is three booleans with
## safe defaults, so a missing/corrupt/unknown key just falls back to the
## default value for that key rather than discarding the whole file.

const SAVE_PATH := "user://settings.json"

var sound_enabled: bool = true
var haptics_enabled: bool = true
var reduced_motion: bool = false

static func load_or_default() -> Settings:
	var settings := Settings.new()
	if not FileAccess.file_exists(SAVE_PATH):
		return settings

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return settings
	var text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return settings
	var data: Dictionary = parsed

	if data.get("sound_enabled") is bool:
		settings.sound_enabled = data["sound_enabled"]
	if data.get("haptics_enabled") is bool:
		settings.haptics_enabled = data["haptics_enabled"]
	if data.get("reduced_motion") is bool:
		settings.reduced_motion = data["reduced_motion"]
	return settings

func save() -> void:
	var data := {
		"sound_enabled": sound_enabled,
		"haptics_enabled": haptics_enabled,
		"reduced_motion": reduced_motion,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return # best-effort: a failed write should not crash a settings toggle.
	file.store_string(JSON.stringify(data))
	file.close()
