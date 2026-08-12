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

## l16 is a SHIPPED campaign level (CampaignRegistryFinal) whose whole
## puzzle rests on an ECHO_ONLY plate. Every other ECHO_ONLY-plate test in
## this codebase (test_pressure_plate.gd) calls _on_area_entered(null)
## directly — a structural stub, never a real EchoPlayback Area2D actually
## overlapping the Plate's Area2D through the physics server. This is the
## first test that drives the real pipeline end to end: Player stands on
## the plate for a full loop (recorded, not stubbed), the loop commits
## naturally, and the replaying Echo must overlap the Plate for real and
## open the Door — same pattern as v5_ea1's anchor test.
func test_l16_echo_only_plate_opens_door_via_real_echo_overlap() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level: Node = load("res://levels/scenes/l16_echo_only_intro.tscn").instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame

	var plate: Node = null
	for child in level.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("pressure_plate.gd"):
			plate = child
	var door: Node = null
	for child in level.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("door.gd"):
			door = child

	var player: CharacterBody2D = level.get("_player")
	player.global_position = plate.position
	for i in range(500): # past l16's 480-tick loop duration -> auto-commit -> Echo replays Loop 2.
		await tree.physics_frame
		player.global_position = plate.position # hold in place every tick; movement/physics could nudge it off.

	var ok: bool = door.is_open

	level.queue_free()
	await tree.physics_frame
	return ok
