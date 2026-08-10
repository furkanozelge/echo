# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M5 — 10-Level Core Validation. L1-L7 implemented, tested, internally coherent. Do not start L8 yet (needs a real, deliberate design pass — two-Echo concept — not a continuation of this pass's pattern).

## L5-L7 Contents (all reuse Plate/Door/Exit exactly as-is — zero new mechanics)
- **L5 Plate Duration/Timing** (`l5_plate_timing.gd`): Plate close to spawn, Door considerably farther — a brief tag-and-leave visit provably leaves the Echo idle before the Player arrives; only a deliberate wait bridges the gap. Pure geometry, no new code in Door/PressurePlate.
- **L6 Route Variation** (`l6_route_variation.gd`): one rectangular obstacle squarely blocks the direct spawn->Door line, forcing a real left/right detour choice (not a maze). The Plate sits only behind the left side; the right side is a fully valid but "wasted" path to the same Door.
- **L7 Simultaneous Intentions** (`l7_simultaneous_intentions.gd`): Door requires TWO Plates active at once (AND, not either) — Plate1 is the Echo's job (off-path detour, same pattern as L5/L6), Plate2 is a wide plate covering the Door's approach, satisfied automatically by the live Player just walking there. The AND condition is a few lines of level-local glue (two bools + `_update_door()`), not a new interactable type.

## Architecture: one small addition, no framework
Extracted `tests/touch_input_helper.gd` (`class_name TouchInputSimulator`) after three separate test files ended up duplicating the identical press/hold/release touch-simulation pattern (L4 traversal, corner-movement, and now L5/L7). This is the "smallest helper justified by concrete repetition" the instructions asked to watch for — **not** LevelRunner or the level-construction pattern itself, which stayed exactly as before (no repetition observed there beyond what `_build_level()` + `register_resettable()` already absorb cleanly). No M7 pipeline work started.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **68/68 pass**, zero stderr output (treated as a failure condition per this pass's instructions, not just the pass/fail return values).
- Each of L5/L6/L7 individually run 600 physics frames headless (past a full loop commit) with zero stderr.
- Default entry point (`main.tscn`, boots into L1) runs 1000 physics frames clean.
- New tests: `test_l5_plate_timing.gd` (brief tap provably fails to hold the Door open on arrival; holding it provably works; Plate confirmed off the direct spawn-Door line), `test_l6_route_variation.gd` (obstacle provably blocks the direct line; a right-only detour provably can't reach the Plate; a real left-detour walk, driven via real touch input, reaches it and activates it), `test_l7_simultaneous_intentions.gd` (Door stays closed with either Plate alone, opens only with both, closes the instant either releases; Plate2 activates automatically from real touch-driven movement; a loop reset clears both Plates' level-local tracking and closes the Door).
- One real bug caught while writing L6/L7 tests: driving touch input for a fixed duration without stopping made the Player cruise straight through and out the far side of a Plate's radius before the assertion checked it — fixed by sizing the drive duration to arrive near the target instead of overshooting. Not a game bug, a test-harness one.

## Current Blockers
None.

## Human Validation Pending (unchanged)
- [H] M4/L4 first-time comprehension — needs a fresh tester, not the developer.
- [H] M1 real-phone feel/thumb-occlusion.

## Next Smallest M5 Step
L8 — first 2-Echo concept, once ready to reason it through properly (it's explicitly excluded from this pass). Continue treating M1/M4 human gates as open.

## Notes
- 2D physics layers in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd`: always `set_deferred("disabled", ...)`, never set synchronously from a signal-callback chain.
- Local git repo initialized; not pushed anywhere (per instructions).
