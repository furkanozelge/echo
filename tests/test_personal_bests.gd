extends RefCounted

## PersonalBests persistence: fresh state, improvement-only recording,
## reload roundtrip, corrupt save. Always leaves SAVE_PATH clean afterward.

const TEST_ID := &"test_personal_bests_level"

func _clear_save() -> void:
	if FileAccess.file_exists(PersonalBests.SAVE_PATH):
		DirAccess.remove_absolute(PersonalBests.SAVE_PATH)

func test_fresh_state_has_no_best() -> bool:
	_clear_save()
	var bests := PersonalBests.load_or_default()
	var ok := bests.get_best(TEST_ID) == -1
	_clear_save()
	return ok

func test_first_attempt_is_always_a_new_best() -> bool:
	_clear_save()
	var bests := PersonalBests.load_or_default()
	var is_new := bests.record_attempt(TEST_ID, 3)
	var ok := is_new and bests.get_best(TEST_ID) == 3
	_clear_save()
	return ok

func test_worse_or_equal_attempt_does_not_improve_best() -> bool:
	_clear_save()
	var bests := PersonalBests.load_or_default()
	bests.record_attempt(TEST_ID, 2)
	var improved_equal := bests.record_attempt(TEST_ID, 2)
	var improved_worse := bests.record_attempt(TEST_ID, 5)
	var ok := not improved_equal and not improved_worse and bests.get_best(TEST_ID) == 2
	_clear_save()
	return ok

func test_better_attempt_improves_best() -> bool:
	_clear_save()
	var bests := PersonalBests.load_or_default()
	bests.record_attempt(TEST_ID, 4)
	var improved := bests.record_attempt(TEST_ID, 1)
	var ok := improved and bests.get_best(TEST_ID) == 1
	_clear_save()
	return ok

func test_reload_after_save_restores_the_same_best() -> bool:
	_clear_save()
	var bests := PersonalBests.load_or_default()
	bests.record_attempt(TEST_ID, 2)

	var reloaded := PersonalBests.load_or_default()
	var ok := reloaded.get_best(TEST_ID) == 2
	_clear_save()
	return ok

func test_corrupt_save_falls_back_to_default_instead_of_crashing() -> bool:
	_clear_save()
	var file := FileAccess.open(PersonalBests.SAVE_PATH, FileAccess.WRITE)
	file.store_string("{ not valid json")
	file.close()

	var bests := PersonalBests.load_or_default()
	var ok := bests.get_best(TEST_ID) == -1
	_clear_save()
	return ok
