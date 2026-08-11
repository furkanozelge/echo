class_name CampaignRegistryV3
extends RefCounted

## Campaign v3 — BREADTH-FIRST PROTOTYPE POOL, not a curated campaign.
## Built during two "build first, curate later" sessions to expose the
## expanded mechanic vocabulary across a broad set of candidate levels.
## Reachable only through the dev-only Prototype Select (F7) and the
## Mechanic Lab (F8), NOT wired into CampaignProgress/save/unlock state —
## these are candidates for a future curation pass, not shipped content.
## Do not treat this registry's existence, order, or count as final; see
## docs/CAMPAIGN.md.
##
## GROUPS (dev navigation only, see ui/prototype_select.gd):
## SENSOR (l1-l2), ONE-WAY (l3-l4), MOVING HAZARD (l5-l6), SEQUENCE (l7-l8),
## MASTERY (l9-l10), CHOICE (l11), CAPSTONE (l12), ROTATING (l13-l14),
## CLOSING WALL (l15-l16), MOVING OBSTACLE (l17), EVENT COMBOS (l18-l19),
## ONE-WAY DEEPER (l20-l22), SEQUENCE DEEPER (l23-l24), CHOICE DEEPER (l25),
## MULTI-ECHO (l26).

const GROUPS: Dictionary = {
	&"v3_l1": "SENSOR", &"v3_l2": "SENSOR",
	&"v3_l3": "ONE-WAY", &"v3_l4": "ONE-WAY",
	&"v3_l5": "MOVING HAZARD", &"v3_l6": "MOVING HAZARD",
	&"v3_l7": "SEQUENCE", &"v3_l8": "SEQUENCE",
	&"v3_l9": "MASTERY", &"v3_l10": "MASTERY",
	&"v3_l11": "CHOICE",
	&"v3_l12": "CAPSTONE",
	&"v3_l13": "ROTATING", &"v3_l14": "ROTATING",
	&"v3_l15": "CLOSING WALL", &"v3_l16": "CLOSING WALL",
	&"v3_l17": "MOVING OBSTACLE",
	&"v3_l18": "EVENT COMBOS", &"v3_l19": "EVENT COMBOS",
	&"v3_l20": "ONE-WAY DEEPER", &"v3_l21": "ONE-WAY DEEPER", &"v3_l22": "ONE-WAY DEEPER",
	&"v3_l23": "SEQUENCE DEEPER", &"v3_l24": "SEQUENCE DEEPER",
	&"v3_l25": "CHOICE DEEPER",
	&"v3_l26": "MULTI-ECHO",
	# V5 new-mechanic candidates (docs/BACKLOG.md "V5 New Mechanic
	# Candidates"): reuses this same dev-only registry/Prototype Select
	# (F7) rather than building new UI for a 5-level batch — these are
	# NOT part of CampaignRegistryFinal and never will be without an
	# explicit curation pass, same as every other v3_* prototype here.
	&"v5_ea1": "ECHO ANCHOR", &"v5_ea2": "ECHO ANCHOR", &"v5_ea3": "ECHO ANCHOR", &"v5_ea4": "ECHO ANCHOR", &"v5_ea5": "ECHO ANCHOR",
	&"v5_si1": "SIGNAL INVERTER", &"v5_si2": "SIGNAL INVERTER", &"v5_si3": "SIGNAL INVERTER", &"v5_si4": "SIGNAL INVERTER",
	&"v5_sync1": "SYNC", &"v5_sync2": "SYNC", &"v5_sync3": "SYNC", &"v5_sync4": "SYNC",
	&"v5_router1": "ROUTER", &"v5_router2": "ROUTER",
}

const ORDER: Array[StringName] = [
	&"v3_l1", &"v3_l2", &"v3_l3", &"v3_l4", &"v3_l5", &"v3_l6",
	&"v3_l7", &"v3_l8", &"v3_l9", &"v3_l10", &"v3_l11", &"v3_l12",
	&"v3_l13", &"v3_l14", &"v3_l15", &"v3_l16", &"v3_l17", &"v3_l18",
	&"v3_l19", &"v3_l20", &"v3_l21", &"v3_l22", &"v3_l23", &"v3_l24",
	&"v3_l25", &"v3_l26",
	&"v5_ea1", &"v5_ea2", &"v5_ea3", &"v5_ea4", &"v5_ea5",
	&"v5_si1", &"v5_si2", &"v5_si3", &"v5_si4",
	&"v5_sync1", &"v5_sync2", &"v5_sync3", &"v5_sync4",
	&"v5_router1", &"v5_router2",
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
	&"v3_l13": "res://levels/scenes_v3/v3_l13_rotating_intro.tscn",
	&"v3_l14": "res://levels/scenes_v3/v3_l14_rotating_job.tscn",
	&"v3_l15": "res://levels/scenes_v3/v3_l15_closingwall_intro.tscn",
	&"v3_l16": "res://levels/scenes_v3/v3_l16_closingwall_job.tscn",
	&"v3_l17": "res://levels/scenes_v3/v3_l17_movingobstacle_intro.tscn",
	&"v3_l18": "res://levels/scenes_v3/v3_l18_sensor_window_combo.tscn",
	&"v3_l19": "res://levels/scenes_v3/v3_l19_sensor_or_toggle.tscn",
	&"v3_l20": "res://levels/scenes_v3/v3_l20_oneway_toggle_combo.tscn",
	&"v3_l21": "res://levels/scenes_v3/v3_l21_oneway_sensor_combo.tscn",
	&"v3_l22": "res://levels/scenes_v3/v3_l22_oneway_two_echoes.tscn",
	&"v3_l23": "res://levels/scenes_v3/v3_l23_order_three_step.tscn",
	&"v3_l24": "res://levels/scenes_v3/v3_l24_order_echo_split.tscn",
	&"v3_l25": "res://levels/scenes_v3/v3_l25_or_alternative_solution.tscn",
	&"v3_l26": "res://levels/scenes_v3/v3_l26_advanced_three_echo.tscn",
	&"v5_ea1": "res://levels/scenes_v5/v5_ea1_intro.tscn",
	&"v5_ea2": "res://levels/scenes_v5/v5_ea2_manual_commit.tscn",
	&"v5_ea3": "res://levels/scenes_v5/v5_ea3_anchor_and_plate.tscn",
	&"v5_ea4": "res://levels/scenes_v5/v5_ea4_anchor_and_window.tscn",
	&"v5_ea5": "res://levels/scenes_v5/v5_ea5_anchor_and_oneway.tscn",
	&"v5_si1": "res://levels/scenes_v5/v5_si1_intro.tscn",
	&"v5_si2": "res://levels/scenes_v5/v5_si2_echo_timing.tscn",
	&"v5_si3": "res://levels/scenes_v5/v5_si3_inverter_and_sensor.tscn",
	&"v5_si4": "res://levels/scenes_v5/v5_si4_inverter_and_window.tscn",
	&"v5_sync1": "res://levels/scenes_v5/v5_sync1_intro.tscn",
	&"v5_sync2": "res://levels/scenes_v5/v5_sync2_routes.tscn",
	&"v5_sync3": "res://levels/scenes_v5/v5_sync3_oneway.tscn",
	&"v5_sync4": "res://levels/scenes_v5/v5_sync4_window.tscn",
	&"v5_router1": "res://levels/scenes_v5/v5_router1_intro.tscn",
	&"v5_router2": "res://levels/scenes_v5/v5_router2_sensor_source.tscn",
}

static func scene_path_for(id: StringName) -> String:
	return SCENES.get(id, "")

static func has_level(id: StringName) -> bool:
	return SCENES.has(id)

static func group_for(id: StringName) -> String:
	return GROUPS.get(id, "OTHER")
