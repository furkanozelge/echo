class_name CampaignRegistryFinal
extends RefCounted

## CANDIDATE FINAL CAMPAIGN — the result of curating the ~38-level
## Campaign v2 + Campaign v3 prototype pool down to a coherent, paced
## sequence. This is now the live player-facing path (`main.tscn` boots
## into it via level_select.tscn/CampaignProgress). Campaign v1, v2, and
## the full v3 prototype pool remain completely intact for reference and
## are still reachable in dev builds (F7 prototype select, F8 mechanic
## lab) — nothing was deleted, only re-sequenced.
##
## Ids are the ORIGINAL v2_*/v3_* level ids, reused as-is rather than
## renamed — each id still points at its existing, already-tested scene
## file. "Stable ID" here means "the id a save file already has to
## reason about," not "a fresh final-campaign-only namespace."
##
## See docs/CAMPAIGN.md for the full curation writeup: the level
## evaluation matrix, mechanic role decisions (CORE/SECONDARY/ADVANCED/
## MASTERY-ONLY), what was cut, what was merged, and the 12-level
## optional/advanced bucket (still reachable via Prototype Select, not
## in this mandatory progression).

## CHAPTER 1 — THE ECHO (foundation: movement, loop, past self, first aha)
## CHAPTER 2 — CHANGING THE WORLD (occupancy, state, order)
## CHAPTER 3 — TIMING (event time, opportunity windows)
## CHAPTER 4 — ROUTES (route commitment, choice, actor roles)
## CHAPTER 5 — THE WORLD MOVES (deterministic hazards, one per family)
## CHAPTER 6 — MANY SELVES (mastery QoL + multi-Echo synthesis capstone)
const CHAPTERS: Dictionary = {
	&"v2_l1": "THE ECHO", &"v2_l2": "THE ECHO", &"v2_l3": "THE ECHO", &"v2_l4": "THE ECHO",
	&"v2_l5": "CHANGING THE WORLD", &"v2_l6": "CHANGING THE WORLD", &"v2_l8": "CHANGING THE WORLD",
	&"v2_l7": "TIMING", &"v3_l1": "TIMING", &"v3_l2": "TIMING",
	&"v3_l4": "ROUTES", &"v3_l11": "ROUTES", &"v2_l10": "ROUTES", &"v2_l11": "ROUTES", &"v3_l12": "ROUTES",
	&"v2_l9": "THE WORLD MOVES", &"v3_l5": "THE WORLD MOVES", &"v3_l15": "THE WORLD MOVES",
	&"v3_l17": "THE WORLD MOVES", &"v3_l14": "THE WORLD MOVES",
	&"v2_l12": "MANY SELVES", &"v3_l9": "MANY SELVES", &"v3_l10": "MANY SELVES",
	&"v3_l22": "MANY SELVES", &"v3_l23": "MANY SELVES", &"v3_l24": "MANY SELVES",
}

const ORDER: Array[StringName] = [
	&"v2_l1", &"v2_l2", &"v2_l3", &"v2_l4",
	&"v2_l5", &"v2_l6", &"v2_l8",
	&"v2_l7", &"v3_l1", &"v3_l2",
	&"v3_l4", &"v3_l11", &"v2_l10", &"v2_l11", &"v3_l12",
	&"v2_l9", &"v3_l5", &"v3_l15", &"v3_l17", &"v3_l14",
	&"v2_l12", &"v3_l9", &"v3_l10", &"v3_l22", &"v3_l23", &"v3_l24",
]

const SCENES: Dictionary = {
	&"v2_l1": "res://levels/scenes_v2/v2_l1_move.tscn",
	&"v2_l2": "res://levels/scenes_v2/v2_l2_loop.tscn",
	&"v2_l3": "res://levels/scenes_v2/v2_l3_echo.tscn",
	&"v2_l4": "res://levels/scenes_v2/v2_l4_cooperation.tscn",
	&"v2_l5": "res://levels/scenes_v2/v2_l5_latch.tscn",
	&"v2_l6": "res://levels/scenes_v2/v2_l6_order.tscn",
	&"v2_l8": "res://levels/scenes_v2/v2_l8_two_jobs.tscn",
	&"v2_l7": "res://levels/scenes_v2/v2_l7_window.tscn",
	&"v3_l1": "res://levels/scenes_v3/v3_l1_sensor_intro.tscn",
	&"v3_l2": "res://levels/scenes_v3/v3_l2_sensor_echo.tscn",
	&"v3_l4": "res://levels/scenes_v3/v3_l4_oneway_echo.tscn",
	&"v3_l11": "res://levels/scenes_v3/v3_l11_or_gate.tscn",
	&"v2_l10": "res://levels/scenes_v2/v2_l10_who.tscn",
	&"v2_l11": "res://levels/scenes_v2/v2_l11_roles.tscn",
	&"v3_l12": "res://levels/scenes_v3/v3_l12_capstone.tscn",
	&"v2_l9": "res://levels/scenes_v2/v2_l9_hazard.tscn",
	&"v3_l5": "res://levels/scenes_v3/v3_l5_movinglaser_intro.tscn",
	&"v3_l15": "res://levels/scenes_v3/v3_l15_closingwall_intro.tscn",
	&"v3_l17": "res://levels/scenes_v3/v3_l17_movingobstacle_intro.tscn",
	&"v3_l14": "res://levels/scenes_v3/v3_l14_rotating_job.tscn",
	&"v2_l12": "res://levels/scenes_v2/v2_l12_capstone.tscn",
	&"v3_l9": "res://levels/scenes_v3/v3_l9_manual_commit.tscn",
	&"v3_l10": "res://levels/scenes_v3/v3_l10_undo_echo.tscn",
	&"v3_l22": "res://levels/scenes_v3/v3_l22_oneway_two_echoes.tscn",
	&"v3_l23": "res://levels/scenes_v3/v3_l23_order_three_step.tscn",
	&"v3_l24": "res://levels/scenes_v3/v3_l24_order_echo_split.tscn",
}

static func scene_path_for(id: StringName) -> String:
	return SCENES.get(id, "")

static func has_level(id: StringName) -> bool:
	return SCENES.has(id)

static func index_of(id: StringName) -> int:
	return ORDER.find(id)

static func next_after(id: StringName) -> StringName:
	var idx := index_of(id)
	if idx < 0 or idx + 1 >= ORDER.size():
		return &""
	return ORDER[idx + 1]

static func chapter_for(id: StringName) -> String:
	return CHAPTERS.get(id, "")
