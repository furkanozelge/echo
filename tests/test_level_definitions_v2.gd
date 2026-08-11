extends RefCounted

## Development-time validation for Campaign v2's LevelDefinitions — same
## checks as the v1 suite (test_level_definitions.gd), kept separate since
## the two campaigns are independent data sets.

const DEFINITION_PATHS: Array[String] = [
	"res://levels/data_v2/v2_l1.tres",
	"res://levels/data_v2/v2_l2.tres",
	"res://levels/data_v2/v2_l3.tres",
	"res://levels/data_v2/v2_l4.tres",
	"res://levels/data_v2/v2_l5.tres",
	"res://levels/data_v2/v2_l6.tres",
	"res://levels/data_v2/v2_l7.tres",
	"res://levels/data_v2/v2_l8.tres",
	"res://levels/data_v2/v2_l9.tres",
	"res://levels/data_v2/v2_l10.tres",
	"res://levels/data_v2/v2_l11.tres",
	"res://levels/data_v2/v2_l12.tres",
]

func test_all_v2_definitions_pass_validation() -> bool:
	for path in DEFINITION_PATHS:
		var def: LevelDefinition = load(path)
		var errors := def.validate()
		if not errors.is_empty():
			push_error("%s failed validation: %s" % [path, errors])
			return false
	return true

func test_all_v2_definitions_have_unique_ids() -> bool:
	var seen: Dictionary = {}
	for path in DEFINITION_PATHS:
		var def: LevelDefinition = load(path)
		if seen.has(def.id):
			push_error("duplicate level id '%s' in %s and %s" % [def.id, seen[def.id], path])
			return false
		seen[def.id] = path
	return true

## v1 and v2 ids must never collide — a save file's id namespace has to
## unambiguously belong to one campaign or the other.
func test_v2_ids_never_collide_with_v1_ids() -> bool:
	for id in CampaignRegistryV2.ORDER:
		if CampaignRegistry.has_level(id):
			push_error("v2 id '%s' collides with a v1 level id" % id)
			return false
	return true

func test_all_v2_campaign_scenes_are_registered_and_match_definition_ids() -> bool:
	for id in CampaignRegistryV2.ORDER:
		var path: String = CampaignRegistryV2.scene_path_for(id)
		if path.is_empty():
			return false
		var scene: PackedScene = load(path)
		if scene == null:
			return false
		var instance := scene.instantiate()
		var definition: LevelDefinition = instance.get("definition")
		var matches: bool = definition != null and definition.id == id
		instance.free()
		if not matches:
			return false
	return true
