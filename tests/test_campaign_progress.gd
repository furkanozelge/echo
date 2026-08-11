extends RefCounted

## CampaignProgress persistence: first launch, unlock-on-complete, reload,
## corrupt/missing save, and explicit reset. Always leaves SAVE_PATH clean
## afterward so this test doesn't leak state into other tests/real runs.

func _clear_save() -> void:
	if FileAccess.file_exists(CampaignProgress.SAVE_PATH):
		DirAccess.remove_absolute(CampaignProgress.SAVE_PATH)

func test_first_launch_unlocks_only_the_first_campaign_level() -> bool:
	_clear_save()
	var progress := CampaignProgress.load_or_default()
	var ok := progress.unlocked == [CampaignRegistryFinal.ORDER[0]] \
		and progress.completed.is_empty() \
		and progress.current == CampaignRegistryFinal.ORDER[0]
	_clear_save()
	return ok

func test_completing_a_level_unlocks_the_next_one_and_saves() -> bool:
	_clear_save()
	var progress := CampaignProgress.load_or_default()
	var first := CampaignRegistryFinal.ORDER[0]
	var second := CampaignRegistryFinal.ORDER[1]
	progress.mark_completed(first)
	var ok := progress.is_completed(first) and progress.is_unlocked(second) and progress.current == second
	_clear_save()
	return ok

func test_reload_after_save_restores_the_same_state() -> bool:
	_clear_save()
	var first := CampaignRegistryFinal.ORDER[0]
	var progress := CampaignProgress.load_or_default()
	progress.mark_completed(first)

	var reloaded := CampaignProgress.load_or_default()
	var ok := reloaded.unlocked == progress.unlocked \
		and reloaded.completed == progress.completed \
		and reloaded.current == progress.current
	_clear_save()
	return ok

func test_missing_save_file_falls_back_to_default() -> bool:
	_clear_save()
	var ok := not FileAccess.file_exists(CampaignProgress.SAVE_PATH)
	var progress := CampaignProgress.load_or_default()
	ok = ok and progress.unlocked == [CampaignRegistryFinal.ORDER[0]]
	_clear_save()
	return ok

func test_corrupt_save_file_falls_back_to_default_instead_of_crashing() -> bool:
	_clear_save()
	var file := FileAccess.open(CampaignProgress.SAVE_PATH, FileAccess.WRITE)
	file.store_string("{ this is not valid json")
	file.close()

	var progress := CampaignProgress.load_or_default()
	var ok := progress.unlocked == [CampaignRegistryFinal.ORDER[0]]
	_clear_save()
	return ok

func test_wrong_version_save_falls_back_to_default() -> bool:
	_clear_save()
	var file := FileAccess.open(CampaignProgress.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 999, "unlocked": ["l3"], "completed": [], "current": "l3"}))
	file.close()

	var progress := CampaignProgress.load_or_default()
	var ok := progress.unlocked == [CampaignRegistryFinal.ORDER[0]]
	_clear_save()
	return ok

func test_explicit_reset_clears_progress_regardless_of_prior_state() -> bool:
	_clear_save()
	var progress := CampaignProgress.load_or_default()
	progress.mark_completed(CampaignRegistryFinal.ORDER[0])
	progress.mark_completed(CampaignRegistryFinal.ORDER[1])
	progress.reset_campaign()

	var ok := progress.unlocked == [CampaignRegistryFinal.ORDER[0]] and progress.completed.is_empty()
	var reloaded := CampaignProgress.load_or_default()
	ok = ok and reloaded.unlocked == [CampaignRegistryFinal.ORDER[0]] and reloaded.completed.is_empty()
	_clear_save()
	return ok

## v1 (or version-less legacy) saves must still load and get sanitized —
## this is the one realistic migration this schema needs. Uses real
## Campaign v2 ids alongside a made-up one to simulate "a level cut/
## renamed after this save was written" without relying on Campaign v1's
## separate (and deliberately non-overlapping) id namespace.
func test_legacy_v1_save_migrates_and_drops_unknown_level_ids() -> bool:
	_clear_save()
	var first := String(CampaignRegistryFinal.ORDER[0])
	var second := String(CampaignRegistryFinal.ORDER[1])
	var file := FileAccess.open(CampaignProgress.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"unlocked": [first, second, "removed_level"], # simulates a level cut/renamed after this save.
		"completed": [first, "removed_level"],
		"current": "removed_level",
	}))
	file.close()

	var progress := CampaignProgress.load_or_default()
	var ok := progress.unlocked == [StringName(first), StringName(second)] \
		and progress.completed == [StringName(first)] \
		and progress.current != &"removed_level" and progress.is_unlocked(progress.current)
	_clear_save()
	return ok

func test_version_less_save_is_treated_as_legacy_v1_not_rejected() -> bool:
	_clear_save()
	var first := String(CampaignRegistryFinal.ORDER[0])
	var file := FileAccess.open(CampaignProgress.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"unlocked": [first], "completed": [], "current": first}))
	file.close()

	var progress := CampaignProgress.load_or_default()
	var ok := progress.unlocked == [StringName(first)] and progress.current == StringName(first)
	_clear_save()
	return ok

func test_future_unsupported_version_falls_back_to_default_instead_of_guessing() -> bool:
	_clear_save()
	var file := FileAccess.open(CampaignProgress.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 999, "unlocked": ["l5"], "completed": [], "current": "l5"}))
	file.close()

	var progress := CampaignProgress.load_or_default()
	var ok := progress.unlocked == [CampaignRegistryFinal.ORDER[0]]
	_clear_save()
	return ok

func test_all_unknown_ids_falls_back_to_default_rather_than_an_empty_unlocked_list() -> bool:
	_clear_save()
	var file := FileAccess.open(CampaignProgress.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 2,
		"unlocked": ["totally_unknown"],
		"completed": [],
		"current": "totally_unknown",
	}))
	file.close()

	var progress := CampaignProgress.load_or_default()
	var ok := progress.unlocked == [CampaignRegistryFinal.ORDER[0]]
	_clear_save()
	return ok

func test_completing_the_last_campaign_level_does_not_crash_or_unlock_anything_new() -> bool:
	_clear_save()
	var progress := CampaignProgress.load_or_default()
	var last: StringName = CampaignRegistryFinal.ORDER[CampaignRegistryFinal.ORDER.size() - 1]
	progress.mark_completed(last)
	var ok := progress.is_completed(last) and progress.current == last # current unchanged: no "next" exists.
	_clear_save()
	return ok
