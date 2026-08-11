class_name CampaignRegistryV3
extends RefCounted

## Campaign v3 — BREADTH-FIRST PROTOTYPE POOL, not a curated campaign.
## Built during the "build first, curate later" session to expose the new
## mechanic vocabulary (Sensor/OneWay/MovingLaser/sequence-order/manual
## commit/undo Echo) across a broad set of candidate levels. Reachable only
## through the dev-only Prototype Select (F7 from the campaign controller),
## NOT wired into CampaignProgress/save/unlock state — these are candidates
## for a future curation pass, not shipped content. Do not treat this
## registry's existence, order, or count as final; see docs/CAMPAIGN.md.

const ORDER: Array[StringName] = [
	&"v3_l1", &"v3_l2", &"v3_l3", &"v3_l4", &"v3_l5", &"v3_l6",
	&"v3_l7", &"v3_l8", &"v3_l9", &"v3_l10", &"v3_l11", &"v3_l12",
]

const SCENES: Dictionary = {
	&"v3_l1": "res://levels/scenes_v3/v3_l1_sensor_intro.tscn",
	&"v3_l2": "res://levels/scenes_v3/v3_l2_sensor_echo.tscn",
	&"v3_l3": "res://levels/scenes_v3/v3_l3_oneway_intro.tscn",
	&"v3_l4": "res://levels/scenes_v3/v3_l4_oneway_echo.tscn",
	&"v3_l5": "res://levels/scenes_v3/v3_l5_movinglaser_intro.tscn",
	&"v3_l6": "res://levels/scenes_v3/v3_l6_movinglaser_job.tscn",
	&"v3_l7": "res://levels/scenes_v3/v3_l7_sequence_order.tscn",
	&"v3_l8": "res://levels/scenes_v3/v3_l8_sequence_echo.tscn",
	&"v3_l9": "res://levels/scenes_v3/v3_l9_manual_commit.tscn",
	&"v3_l10": "res://levels/scenes_v3/v3_l10_undo_echo.tscn",
	&"v3_l11": "res://levels/scenes_v3/v3_l11_or_gate.tscn",
	&"v3_l12": "res://levels/scenes_v3/v3_l12_capstone.tscn",
}

static func scene_path_for(id: StringName) -> String:
	return SCENES.get(id, "")

static func has_level(id: StringName) -> bool:
	return SCENES.has(id)
