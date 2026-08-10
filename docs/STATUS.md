# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M5/M6/M7/M8 technically complete. Mobile-production hardening pass landed, followed immediately
by a human-reported startup regression from that same pass — fixed this session (see below).
M9+ not started.

## Startup Regression (found by human testing, fixed this session)
**Symptom**: running the project normally from the Godot editor showed only the off-white
background — no Player, geometry, HUD, or Level Select.
**Root cause**: `ui/level_select.tscn`'s root was a bare `Control` parented directly under the
campaign controller's `Node2D` (`levels/scenes/main.gd`). A `Control` with no `Control` or
`CanvasLayer` ancestor never resolves a size against the viewport — it silently rendered at
`(0, 0)`. This was NOT the lifecycle/pause work from the prior session; `get_tree().paused` was
confirmed `false` at the blank screen via direct runtime inspection. The bug existed since Level
Select was first built and was never caught because every prior visual check loaded individual
level scenes directly (`res://levels/scenes/l1_movement.tscn` etc.), never the real
`main.tscn` entry point.
**Fix**: `LevelSelect`'s root is now a `CanvasLayer` (the same pattern the working gameplay HUD
already used), with the existing `SafeAreaRoot`/`ScrollContainer`/`Grid` structure as its child.
Also hardened, per a valid concern raised alongside the bug report: `NOTIFICATION_APPLICATION_
FOCUS_OUT` now only pauses the tree on `OS.has_feature("mobile")` — desktop/editor window focus
changes must never be able to pause a normal launch; `FOCUS_IN`/`RESUMED` still always unpause.
**Coverage added**: `test_level_select_actually_has_a_nonzero_visible_layout` in
`tests/test_campaign_controller.gd` asserts the real layout numbers (non-zero size on a
`CanvasLayer` root), not just "a node exists" — this is the actual "does the game appear after
launch" contract.
**Verified manually**: real (non-headless) screenshots of `main.tscn` confirm Level Select
renders all 20 numbered buttons and the title; `l1_movement.tscn` and `l20_capstone.tscn` both
render Player/HUD/geometry/Exit correctly, including the new "Levels" button.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **139/139 pass**, run twice
  consecutively for stability (was 138 before this fix's one new regression test).
- Campaign-boot smoke clean. Real (non-headless) screenshots of Level Select, L1, and L20 all
  show correct visible content, not just background.

## Current Blockers
None.

## Human Validation Pending
- [H] Visual direction approval — still explicitly "temporary working," not final.
- [H] M1 real-phone feel; M4 first-time comprehension; M5/M6/M8 real playtest and structured
  human testing — all still genuinely unchecked.
- [H] Whether a third mechanic generation is warranted — unchanged, still open.

## Next Recommended Step
Re-attempt the real first iPhone/device playtest now that the startup regression is fixed.
Export tooling (templates/signing) still needs to be set up on the user's side first.

## Notes
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd`: always `set_deferred("disabled", ...)`, never set synchronously from a
  signal-callback chain.
- A `Control` needs a `Control` or `CanvasLayer` ancestor to size itself against the viewport —
  never parent a full-rect UI `Control` directly under a `Node2D`/`Node3D`.
- Local git repo; not pushed anywhere (per instructions).
