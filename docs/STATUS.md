# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M5 — 10-Level Core Validation. L1-L4 slice implemented, tested, and internally coherent. Do not start L5-L10 build-out yet — no further autonomous work queued (see below).

## Architecture Change
Extracted `levels/level_runner.gd` (`class_name LevelRunner`, `Node2D`): owns GameSession, Player spawn/reset, Echo spawn/tick-driving, HUD instancing/binding, dev R/F keys, and a generic `register_resettable(callable)` hook for interactables (replaces hardcoded `_door`/`_plate` reset calls). Each level is a tiny subclass overriding `_build_level()`. This is **not** the M7 pipeline (no typed level Resources/IDs/editor tooling) — smallest structure that avoids four unrelated codebases. `levels/scenes/main.gd` is now a `LevelSequence`: an ordered `[L1, L2, L3, L4]` array that advances on `level_finished`, pausing ~1.2s so the "Complete" HUD label is actually seen.

## L1-L4 Contents
- **L1 Movement** (`l1_movement.gd`): open room, Exit unconditionally active. No Echo dependency.
- **L2 Loop** (`l2_loop.gd`): short 5s loop; Exit inert until `loop_index >= 1` — **guarantees**, not hopes, every player witnesses one safe loop-end reset before finishing (level-specific wiring, not a Door/Exit mechanic change).
- **L3 Observe Echo** (`l3_observe_echo.gd`): same `loop_index >= 1` gate, generous 8s loop, diagonal spawn/exit so the Echo's path reads clearly. Guarantees an Echo exists before completion is possible.
- **L4 First Cooperation** (`l4_first_cooperation.gd`): the existing M4 Plate+Door+Exit puzzle, ported onto LevelRunner via `register_resettable`. Unchanged geometry/behavior from the user-verified M4 build.

## Bug Found & Fixed This Pass
`ui/hud.gd`'s `_on_loop_committed` declared 1 parameter against a 2-arg signal (`loop_committed(loop_index, recording)`). Godot does **not** silently drop extra signal args for under-declared handlers — this threw a real runtime error every time a loop actually committed while HUD was bound. Dormant since M3 because prior smoke/E2E runs rarely ran long enough to hit a real commit; L2/L3's shorter loops exposed it immediately. Fixed by matching the signature.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **56/56 pass**, no stderr errors (previously the HUD bug above logged errors even while tests "passed" on return value alone — now silent-clean).
- `godot --headless --path . --quit-after 1000`: LevelSequence boots into L1, runs past a natural loop commit, no errors.
- New: `test_l1_movement.gd`, `test_l2_loop_gate.gd`, `test_l3_echo_gate.gd`, `test_level_sequence.gd` (sequence advances L1→L2 with a verified **fresh** GameSession and zero leaked Echo nodes). `test_l4_traversal.gd` (renamed from `test_main_scene_traversal.gd`) re-verified against the new L4 file.

## Current Blockers
None.

## Human Validation Pending (unchanged)
- [H] M4/L4 first-time comprehension — needs a fresh tester, not the developer.
- [H] M1 real-phone feel/thumb-occlusion.
- The L1-L4 sequence is designed to make that future comprehension test more likely to succeed, but does not itself satisfy it.

## Next Smallest M5 Step
L5 — plate-duration/timing, once M1/M4 human gates report back. Do not build L5-L10 speculatively.

## Notes
- 2D physics layers in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd`: always `set_deferred("disabled", ...)`, never set synchronously from a signal-callback chain.
- Local git repo initialized; not pushed anywhere (per instructions).
