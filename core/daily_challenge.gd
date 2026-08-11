class_name DailyChallenge
extends RefCounted

## DAILY CHALLENGE — proof-of-architecture only (Phase 15, breadth-pass-2),
## not a shipped feature. Answers the narrow technical question: can
## "today's challenge" be derived without a backend? Yes — a pure
## date -> deterministic index function, no server, no state. Whether a
## Daily mode belongs in the product at all is a separate, later product
## decision (see BACKLOG.md): this class intentionally does nothing else —
## no UI, no streaks, no notifications, no online component.

## Deterministic: the same (year, month, day) always maps to the same
## index into `pool_size` candidates. No RNG — Godot's hash() over a
## composed int is stable across runs/platforms for the same input.
static func index_for_date(year: int, month: int, day: int, pool_size: int) -> int:
	if pool_size <= 0:
		return -1
	var composed := year * 10000 + month * 100 + day
	return int(abs(hash(composed))) % pool_size

## Convenience wrapper picking a level id out of an ordered id list —
## e.g. CampaignRegistryV3.ORDER — for the current local date.
static func level_for_today(ordered_ids: Array[StringName]) -> StringName:
	if ordered_ids.is_empty():
		return &""
	var date := Time.get_date_dict_from_system()
	var idx := index_for_date(date["year"], date["month"], date["day"], ordered_ids.size())
	return ordered_ids[idx]
