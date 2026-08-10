# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M4 — First Aha Puzzle (door crossing confirmed fixed by user; completion feedback added) → human comprehension gate is next; M1 feel also still needs a human pass

## Latest Fix: Completion felt like a freeze
User confirmed the door fix works, then reported the game "froze" on reaching
Exit. Not a bug — `_on_level_completed()` intentionally freezes Player input
on completion, but there was **zero visual feedback**, so it read exactly
like a hang. Added a HUD "Complete" label (lime/success color per
DESIGN.md) shown on `level_completed`, hidden again on full restart.
`tests/test_hud_completion.gd` (new) + an end-to-end test that drives the
real Player from spawn through the real held-open Door to the real Exit and
confirms the session reaches `LEVEL_COMPLETE` and the HUD shows it.

## Previously Fixed: Door open but Player couldn't cross (now user-confirmed working)
Two real bugs, both only visible in the fully assembled scene:
1. `CollisionShape2D.disabled` was set synchronously from inside a physics
   callback chain (Plate `body_entered` → `Door.set_open`); the physics
   server silently rejected it. Fixed with `set_deferred("disabled", ...)`.
2. The Plate previously sat directly on the Player's walk path to the Door,
   so the Player's own body opened it, walked off before clearing it, and
   got shoved back when the Door re-closed on top of them. Fixed by moving
   the Plate off the direct spawn→Door line to `(760, 700)`.

## Last Verified
- `godot --headless --path . --import --quit`: clean import, no errors.
- `godot --headless --path . --script tests/run_tests.gd`: 48/48 tests pass, no leaks/hangs.
- `godot --headless --path . --quit-after 1100`: main scene runs 1100 physics frames headless, no errors.
- `tests/test_main_scene_traversal.gd`: real Player, real Door/Plate/Exit — crosses when held open, blocked when closed, Plate opens/closes Door correctly, and the full spawn→Door→Exit path completes the level and shows HUD feedback.

## Current Blockers
None recorded.

## Human Validation Pending (unchanged — not re-marked by this fix)
- [H] First-time player understands "past self holds the plate for me" with no explanation (M4 exit gate) — still pending manual retest, not marked complete.
- Open project in Godot editor, run on desktop, drag-move the Player: confirm relative-drag feel, no corner jitter/sticking (M1 gate).
- [H] Real-phone thumb-occlusion/feel validation (M1 exit gate).

## Next Smallest Task
Manually retest the full Loop 1 → Plate → Loop 2 → Echo-holds-door → cross → Exit → "Complete" label path. Do not start M5 until both M4 comprehension and M1 feel pass.

## Notes
- Puzzle wiring in `levels/scenes/main.gd`: Plate `(760, 700)`, Door `(540, 1050)`, spawn `(300, 650)`, Exit `(540, 1500)`.
- `interactions/door.gd`: never set `CollisionShape2D.disabled` directly from a signal-callback chain — always `set_deferred`.
- HUD (`ui/hud.tscn`/`hud.gd`): loop counter, progress bar, reset flash, and now a `CompleteLabel` shown on `GameSession.level_completed`.
- `tests/run_tests.gd` `await`s every test call — tests can be plain sync or real coroutines driving `await scene_tree.physics_frame`/`process_frame`.
- 2D physics layers named in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo initialized; not pushed anywhere (per instructions).
