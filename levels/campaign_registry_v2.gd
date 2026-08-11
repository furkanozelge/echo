class_name CampaignRegistryV2
extends RefCounted

## Campaign v2 (the product reboot) — the live default campaign. Campaign
## v1 (CampaignRegistry, L1-L20) remains fully intact for reference/
## regression but is no longer the player-facing path. See
## docs/CAMPAIGN.md for the v1 autopsy and why each v2 level exists.
##
## Ids are prefixed v2_ specifically so a save file can never confuse a
## v1 level id with a same-named-but-different v2 level.

const ORDER: Array[StringName] = [
	&"v2_l1", &"v2_l2", &"v2_l3", &"v2_l4", &"v2_l5", &"v2_l6",
	&"v2_l7", &"v2_l8", &"v2_l9", &"v2_l10", &"v2_l11", &"v2_l12",
]

const SCENES: Dictionary = {
	&"v2_l1": "res://levels/scenes_v2/v2_l1_move.tscn",
	&"v2_l2": "res://levels/scenes_v2/v2_l2_loop.tscn",
	&"v2_l3": "res://levels/scenes_v2/v2_l3_echo.tscn",
	&"v2_l4": "res://levels/scenes_v2/v2_l4_cooperation.tscn",
	&"v2_l5": "res://levels/scenes_v2/v2_l5_latch.tscn",
	&"v2_l6": "res://levels/scenes_v2/v2_l6_order.tscn",
	&"v2_l7": "res://levels/scenes_v2/v2_l7_window.tscn",
	&"v2_l8": "res://levels/scenes_v2/v2_l8_two_jobs.tscn",
	&"v2_l9": "res://levels/scenes_v2/v2_l9_hazard.tscn",
	&"v2_l10": "res://levels/scenes_v2/v2_l10_who.tscn",
	&"v2_l11": "res://levels/scenes_v2/v2_l11_roles.tscn",
	&"v2_l12": "res://levels/scenes_v2/v2_l12_capstone.tscn",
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
