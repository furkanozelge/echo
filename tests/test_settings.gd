extends RefCounted

## core/settings.gd persistence (V4.1 Phase 42): sound/haptics/reduced
## motion round-trip through user://settings.json, independently of
## CampaignProgress's own save file, and corrupt data fails safe to
## defaults rather than crashing. Always leaves the real save file clean
## afterward, same discipline as test_campaign_progress.gd.

func _clear_save() -> void:
	if FileAccess.file_exists(Settings.SAVE_PATH):
		DirAccess.remove_absolute(Settings.SAVE_PATH)

func test_defaults_are_sound_and_haptics_on_reduced_motion_off() -> bool:
	_clear_save()
	var settings := Settings.load_or_default()
	var ok: bool = settings.sound_enabled and settings.haptics_enabled and not settings.reduced_motion
	_clear_save()
	return ok

func test_save_and_load_roundtrip() -> bool:
	_clear_save()
	var settings := Settings.new()
	settings.sound_enabled = false
	settings.haptics_enabled = false
	settings.reduced_motion = true
	settings.save()

	var loaded := Settings.load_or_default()
	var ok: bool = not loaded.sound_enabled and not loaded.haptics_enabled and loaded.reduced_motion
	_clear_save()
	return ok

func test_corrupt_file_falls_back_to_defaults() -> bool:
	_clear_save()
	var file := FileAccess.open(Settings.SAVE_PATH, FileAccess.WRITE)
	file.store_string("{ not valid json ")
	file.close()

	var loaded := Settings.load_or_default()
	var ok: bool = loaded.sound_enabled and loaded.haptics_enabled and not loaded.reduced_motion
	_clear_save()
	return ok

## A settings file written by an older/foreign format (wrong types, extra
## keys) must fall back per-key to defaults rather than crashing or
## discarding the whole file's other valid keys.
func test_wrong_type_field_falls_back_to_default_for_that_key_only() -> bool:
	_clear_save()
	var file := FileAccess.open(Settings.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"sound_enabled": "not a bool", "haptics_enabled": false, "reduced_motion": true}))
	file.close()

	var loaded := Settings.load_or_default()
	var ok: bool = loaded.sound_enabled and not loaded.haptics_enabled and loaded.reduced_motion
	_clear_save()
	return ok

func test_app_settings_autoload_exposes_loaded_settings() -> bool:
	return AppSettings.settings != null and AppSettings.settings is Settings
