# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M4 technically complete and human-verified end-to-end by the developer. Both M4 and M1 still have unresolved `[H]` gates — do not start M5.

## Human-Verified Facts (developer manual test, not a fresh-tester comprehension test)
- Door traversal works correctly in the real running game.
- Full flow completed successfully: Loop 1 → tag Plate → Loop 2 → Echo holds Plate → Player passes through Door → reaches Exit.
- "Complete" HUD feedback appears correctly on reaching Exit; no longer reads as a freeze.
- These confirm the puzzle is technically functional end-to-end. They do **not** satisfy the M4 `[H]` comprehension gate (tester already knew the solution) or the M1 `[H]` real-device feel gate — both remain open, per explicit instruction not to mark them passed.

## M4 Technical Re-check
Re-read ROADMAP.md's M4 section: every item is checked except the `[H]` first-time-comprehension gate. No other genuinely missing technical work found in GAME/TECH/DESIGN for this milestone — nothing added, no BACKLOG items pulled in.

## M1 Technical Check Added (does not replace human feel testing)
`tests/test_player_corner_movement.gd` (new): drives the real Player via real touch input diagonally into a real 90° wall corner. Confirms no tunneling, no explosive per-frame displacement, and the position settles to a single fixed point (a circle resting against two perpendicular walls at `radius*sqrt(2)` from the corner) rather than oscillating. This is a technical regression check only — it cannot judge whether movement *feels* good; ROADMAP.md's "no obvious corner jitter/sticking" stays unchecked pending actual eyes-on play.

## Last Verified
- `godot --headless --path . --import --quit`: clean import, no errors.
- `godot --headless --path . --script tests/run_tests.gd`: 49/49 tests pass, no leaks/hangs.
- `godot --headless --path . --quit-after 1100`: main scene runs 1100 physics frames headless, no errors.

## Current Blockers
None recorded.

## Human Validation Pending
- [H] M4: first-time player understands "past self holds the plate for me" with **no prior knowledge of the solution** — needs a fresh tester, not the developer. Not marked passed.
- [H] M1: real-phone thumb-occlusion/movement-feel validation. Not marked passed.
- M1: eyes-on desktop check of corner jitter/sticking (the new automated test only rules out gross bugs, not feel).

## Next Smallest Task
Nothing further to build autonomously before these gates. See the manual test protocol below. Do not start M5 until both `[H]` gates pass.

## Manual Test Protocol
1. **Desktop movement / corner jitter**: run the project, drag the Player into a wall corner (e.g. where the divider meets an outer wall) from a few different angles. Look for: visible vibration, brief sticking, or unexpected snapping. Smooth slide-and-stop is a pass.
2. **Real-phone feel**: install/run on an actual iOS or Android device. Check thumb occlusion (does your thumb block the view of the Player/Echo while dragging?), drag responsiveness, and whether the deadzone/max-radius feel right at real touch scale (not just desktop mouse scale).
3. **M4 first-time comprehension**: hand the device/build to someone who has **not** seen this puzzle or this conversation, with no explanation. Watch only — don't hint. Does "my past self can hold the plate so I can get through" click within a reasonable number of loop attempts? If comprehension fails, redesign before adding mechanics (GAME.md).

## Notes
- Puzzle wiring in `levels/scenes/main.gd`: Plate `(760, 700)`, Door `(540, 1050)`, spawn `(300, 650)`, Exit `(540, 1500)`.
- `interactions/door.gd`: never set `CollisionShape2D.disabled` directly from a signal-callback chain — always `set_deferred`.
- HUD (`ui/hud.tscn`/`hud.gd`): loop counter, progress bar, reset flash, `CompleteLabel` on `GameSession.level_completed`.
- `tests/run_tests.gd` `await`s every test call — tests can be plain sync or real coroutines driving `await scene_tree.physics_frame`/`process_frame`.
- 2D physics layers named in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo initialized; not pushed anywhere (per instructions).
