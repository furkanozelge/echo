extends RefCounted

## Proves DailyChallenge.index_for_date is deterministic (same input ->
## same output, always in range) — the one property that matters for a
## "no backend needed" architecture claim.

func test_same_date_always_produces_the_same_index() -> bool:
	var a := DailyChallenge.index_for_date(2026, 8, 11, 12)
	var b := DailyChallenge.index_for_date(2026, 8, 11, 12)
	return a == b

func test_index_is_always_within_pool_bounds() -> bool:
	var ok := true
	for day in range(1, 29):
		var idx := DailyChallenge.index_for_date(2026, 3, day, 7)
		if idx < 0 or idx >= 7:
			ok = false
	return ok

func test_different_dates_usually_produce_different_indices() -> bool:
	var seen := {}
	for day in range(1, 15):
		seen[DailyChallenge.index_for_date(2026, 1, day, 12)] = true
	# Not a strict requirement (collisions are fine for a real hash), just
	# proof this isn't a constant function that returns the same index always.
	return seen.size() > 1

func test_zero_pool_size_returns_negative_one() -> bool:
	return DailyChallenge.index_for_date(2026, 1, 1, 0) == -1

func test_level_for_today_returns_a_real_id_from_the_list() -> bool:
	var ids: Array[StringName] = [&"a", &"b", &"c"]
	var picked := DailyChallenge.level_for_today(ids)
	return ids.has(picked)
