# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M4 — First Aha Puzzle (bug fixed for real this time, code complete) → human comprehension gate is next; M1 feel also still needs a human pass

## Bug Fixed This Pass (previous "fix" was incomplete — this is the actual cause)
Reported: Door visibly opens, Player reaches the opening, still can't cross — reproduced by the user in the real running scene, not an isolated test.

- **Actual root cause**, found only by instantiating the real `main.tscn` end-to-end (isolated Door tests never hit this): `CollisionShape2D.disabled = ...` was being set synchronously from inside a physics callback chain (Plate `body_entered` → `Door.set_open`). The physics server rejects that mid-step ("Can't change this state while flushing queries") — `is_open` and the visual flipped correctly, but the actual collision shape silently failed to toggle. **Fixed**: `door.gd` now uses `_collision.set_deferred("disabled", is_open)`.
- **Second, compounding bug**, surfaced by the same end-to-end test once the first was fixed: the Plate I'd previously moved to sit directly on the Player's walking path to the Door meant the Player's own body activated the Plate, walked off it before clearing the Door, and the Door re-closed *while the Player's body was still inside its collision shape*. The physics server then treats that as fresh penetration and shoves the Player back out — producing an infinite open/shove-back stutter exactly at the threshold. **Fixed**: Plate moved off the direct spawn→Door line to `(760, 700)`, so only a deliberate visit (Player in Loop 1, Echo in Loop 2+) ever triggers it; walking straight to the Door never touches it.
- Confirmed the Door's own collision geometry was correct throughout (proven by `tests/test_door_physics.gd`) — this was never a wall/geometry-alignment bug.
- Dev debug tip (no code added): Godot's built-in **Debug → Visible Collision Shapes** (when running from the editor) draws all live collision shapes over the game — use it to eyeball the doorway directly if anything looks off again.

## Last Verified
- `godot --headless --path . --import --quit`: clean import, no errors.
- `godot --headless --path . --script tests/run_tests.gd`: 45/45 tests pass, no leaks/hangs.
- `godot --headless --path . --quit-after 1100`: main scene runs 1100 physics frames headless (two full 8s loop-commit cycles), no errors.
- `tests/test_main_scene_traversal.gd` (new, instantiates the REAL `main.tscn`, drives the real Player via real synthesized touch input through `MovementInput`): Player walking from spawn crosses clearly into the lower room when the Door is held open, is blocked when closed, and stepping on/off the real Plate correctly opens/closes the real Door.
- `tests/test_door_physics.gd` still green: closed blocks / open passes / re-closed reblocks against an isolated Door.

## Current Blockers
None recorded.

## Human Validation Pending (unchanged — not re-marked by this fix)
- [H] First-time player understands "past self holds the plate for me" with no explanation (M4 exit gate) — still pending manual retest, not marked complete.
- Open project in Godot editor, run on desktop, drag-move the Player: confirm relative-drag feel, no corner jitter/sticking (M1 gate).
- [H] Real-phone thumb-occlusion/feel validation (M1 exit gate).

## Next Smallest Task
Manually retest: walk the real doorway open/closed, then the full Loop 1 → Plate → Loop 2 → Echo-holds-door → cross → Exit path. Do not start M5 until both M4 comprehension and M1 feel pass.

## Notes
- Puzzle wiring in `levels/scenes/main.gd`: Plate at `(760, 700)` — off the direct spawn-to-Door line on purpose (see bug above); Door at `(540, 1050)`; spawn `(300, 650)`; Exit `(540, 1500)` in room 2.
- `interactions/door.gd`: `_apply_state()` uses `set_deferred("disabled", ...)` — never set `CollisionShape2D.disabled` directly from a signal-callback chain in this codebase.
- `PressurePlate.force_reset()`: hard-resets occupant count and deactivates regardless of prior state, called from `main.gd._reset_world_baseline()` on every loop boundary.
- `tests/run_tests.gd` `await`s every test call, so tests can be plain sync or real coroutines using `await scene_tree.physics_frame` — needed for driving genuine physics in tests.
- 2D physics layers named in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo initialized; not pushed anywhere (per instructions).
