# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M5 — 10-Level Core Validation. L1-L8 implemented, tested, internally coherent. Do not start L9/L10 (both need their own design pass — hazards and combination, genuinely new territory).

## L8 First 2-Echo Concept (`l8_two_echo.gd`)
Two Plates (A left, B right, 680px apart) both ~488px/~70 ticks from the Door — neither overlaps the Door's approach (the opposite of L7's Plate2). Door opens only while both are active (same small AND-gate glue as L7: two bools + `_update_door()`). Intended solution: Loop 1 hold Plate A, Loop 2 hold Plate B (Echo 1 now holds A), Loop 3 both committed Echoes hold A and B while the Player walks straight to the Door.

**Two Echoes are genuinely required, not gated by a flag:**
- 0 Echoes: the Player is one body; neither Plate touches the Door, so nothing they do alone ever opens it.
- 1 Echo + Player: the Echo holds one Plate; the Player would have to hold the other, but then isn't at the Door — leaving that Plate to walk the ~70 ticks to the Door drops the AND condition before they arrive (Door reacts within ~1 physics step of either Plate deactivating).
- Can one Echo's single trajectory cover both Plates "at the necessary moment"? No — a trajectory is one position per tick; the Plates are 680px apart against a combined activation reach of ~112px (40+40+margin), so no single tick can overlap both. Verified directly (`test_plates_are_spatially_separated_enough...`).
Full shortcut reasoning (all 6 questions from this pass's brief) is documented inline in `l8_two_echo.gd`.

## Architecture
No changes. L8 reuses `register_resettable()` and the same inline AND-gate pattern as L7 (now used twice). Evaluated extracting a shared "multi-plate AND gate" helper and declined — each occurrence is ~10 lines, not yet a real maintenance burden, and the instructions for this pass were explicit not to generalize on "used twice" alone. No M7 pipeline work.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **75/75 pass**, zero stderr.
- `test_l8_two_echo.gd` (new, 7 tests, all against real Door/Plate physics and real touch-driven Player movement, not `loop_index` alone): (A) fresh level has zero Echoes and a direct drive at the Door is blocked; (B) one Plate held is provably insufficient — Door stays closed, real drive still blocked; (C) both Plates held lets a real touch-driven Player cross and clear the Door; (D) a loop reset clears both Plates' tracking and closes the Door; (E) full restart clears both committed recordings, both Echo nodes, and restores baseline (Player at spawn, Plates inactive, Door closed); (F) a second, independently-instantiated L8 starts completely clean even after a first instance built up real multi-loop state — rules out shared/static state, not just LevelSequence's own reference handling.
- Direct L8 smoke check: 1550 physics frames (past three 480-tick loop commits) — 3 committed recordings, 3 Echo nodes, no errors.
- Default entry point (`main.tscn`): 1000 physics frames clean.

## Current Blockers
None.

## Human Validation Pending (unchanged)
- [H] M4/L4 first-time comprehension — needs a fresh tester, not the developer.
- [H] M1 real-phone feel/thumb-occlusion.

## Next Smallest M5 Step
L9 — first simple deterministic hazard, once ready for its own design pass (first new interactable *type* in the whole M5 slice — genuinely different from L1-L8's reuse-only pattern). Continue treating M1/M4 human gates as open; do not start L9 casually.

## Notes
- 2D physics layers in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor (layer 4 still unused — first claimant is L9).
- `interactions/door.gd`: always `set_deferred("disabled", ...)`, never set synchronously from a signal-callback chain.
- Local git repo initialized; not pushed anywhere (per instructions).
