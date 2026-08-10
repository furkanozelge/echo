class_name CampaignRegistry
extends RefCounted

## Single source of truth for campaign ORDER (teaching sequence) and which
## scene each stable level id maps to. Deliberately separate from
## LevelDefinition's `id` (which never changes) — campaign order can be
## rearranged without renaming any level.

const ORDER: Array[StringName] = [
	&"l1", &"l2", &"l3", &"l4",
	&"l5", &"l6", &"l7", &"l8", &"l9", &"l10",
	&"l11", &"l12", &"l13", &"l14",
	&"l16", &"l17", &"l18", &"l19", &"l20",
	&"l15",
]

const SCENES: Dictionary = {
	&"l1": "res://levels/scenes/l1_movement.tscn",
	&"l2": "res://levels/scenes/l2_loop.tscn",
	&"l3": "res://levels/scenes/l3_observe_echo.tscn",
	&"l4": "res://levels/scenes/l4_first_cooperation.tscn",
	&"l5": "res://levels/scenes/l5_plate_timing.tscn",
	&"l6": "res://levels/scenes/l6_route_variation.tscn",
	&"l7": "res://levels/scenes/l7_simultaneous_intentions.tscn",
	&"l8": "res://levels/scenes/l8_two_echo.tscn",
	&"l9": "res://levels/scenes/l9_timed_laser.tscn",
	&"l10": "res://levels/scenes/l10_combination.tscn",
	&"l11": "res://levels/scenes/l11_staged_gates.tscn",
	&"l12": "res://levels/scenes/l12_split_path.tscn",
	&"l13": "res://levels/scenes/l13_convergence.tscn",
	&"l14": "res://levels/scenes/l14_staged_gates_and_hazard.tscn",
	&"l15": "res://levels/scenes/l15_split_path_and_hazard.tscn",
	&"l16": "res://levels/scenes/l16_echo_only_intro.tscn",
	&"l17": "res://levels/scenes/l17_echo_only_duration.tscn",
	&"l18": "res://levels/scenes/l18_dual_actor_gate.tscn",
	&"l19": "res://levels/scenes/l19_actor_gate_and_hazard.tscn",
	&"l20": "res://levels/scenes/l20_capstone.tscn",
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
