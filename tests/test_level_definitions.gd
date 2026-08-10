extends RefCounted

## Development-time validation for the M7 pipeline: every shipped
## LevelDefinition must be structurally sound, and no two may share an id.
## Not a generic framework — just the checks L1-L10 already showed were
## worth having.

const DEFINITION_PATHS: Array[String] = [
	"res://levels/data/l1.tres",
	"res://levels/data/l2.tres",
	"res://levels/data/l3.tres",
	"res://levels/data/l4.tres",
	"res://levels/data/l5.tres",
	"res://levels/data/l6.tres",
	"res://levels/data/l7.tres",
	"res://levels/data/l8.tres",
	"res://levels/data/l9.tres",
	"res://levels/data/l10.tres",
	"res://levels/data/l11.tres",
	"res://levels/data/l12.tres",
	"res://levels/data/l13.tres",
	"res://levels/data/l14.tres",
	"res://levels/data/l15.tres",
	"res://levels/data/l16.tres",
	"res://levels/data/l17.tres",
	"res://levels/data/l18.tres",
	"res://levels/data/l19.tres",
	"res://levels/data/l20.tres",
]

func test_all_shipped_definitions_pass_validation() -> bool:
	for path in DEFINITION_PATHS:
		var def: LevelDefinition = load(path)
		var errors := def.validate()
		if not errors.is_empty():
			push_error("%s failed validation: %s" % [path, errors])
			return false
	return true

func test_all_shipped_definitions_have_unique_ids() -> bool:
	var seen: Dictionary = {}
	for path in DEFINITION_PATHS:
		var def: LevelDefinition = load(path)
		if seen.has(def.id):
			push_error("duplicate level id '%s' in %s and %s" % [def.id, seen[def.id], path])
			return false
		seen[def.id] = path
	return true

func test_invalid_definition_reports_specific_errors() -> bool:
	var def := LevelDefinition.new()
	def.id = &""
	def.loop_duration_ticks = -5
	def.arena_rect = Rect2(0, 0, 0, 500)
	var errors := def.validate()
	return errors.size() == 3 # empty id, bad duration, bad arena size.

func test_plate_referencing_out_of_range_door_is_rejected() -> bool:
	var def := LevelDefinition.new()
	def.id = &"broken"
	var plate := LevelPlateDef.new()
	plate.controls_door_indices = [0] # no doors defined.
	def.plates = [plate]
	var errors := def.validate()
	return errors.size() == 1 and errors[0].contains("door index")
