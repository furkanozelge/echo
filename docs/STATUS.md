# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M4 — First Aha Puzzle (bug fixed, code complete) → human comprehension gate is next; M1 feel also still needs a human pass

## Bug Fixed This Pass
Reported: Door visibly opens but the current Player still can't pass through.
- Root cause was NOT a collision/visual desync — a real-physics regression
  test (`tests/test_door_physics.gd`, drives an actual body against a real
  Door in a live SceneTree) proves closed blocks exactly at the edge and
  open lets a body through the full gap. The real bug: `main.gd` never
  explicitly reset Plate/Door state at loop boundaries (only reactive via
  physics exit signals when the Player teleported away), and the Plate sat
  ~500px from the Door — so the Echo's brief moment on the Plate rarely
  overlapped with when the Player physically reached the Door.
- Fix: `PressurePlate.force_reset()` (new) + `Door.set_open(false)` are now
  called explicitly by `main.gd._reset_world_baseline()` on every loop
  boundary (commit, retry, full restart), matching GAME.md's reset contract
  ("plates reset/recompute; doors reset/recompute" at every loop start) —
  not left to incidental signal timing. Plate moved to sit immediately in
  front of the Door (was 500px away) so the causal link is spatially
  obvious and the timing window is much easier to hit. Loop duration
  shortened 12s → 8s (still within GAME.md's 5-12s range) to reduce
  wander-away time. No new mechanics added.

## Last Verified
- `godot --headless --path . --import --quit`: clean import, no errors, classes registered.
- `godot --headless --path . --script tests/run_tests.gd`: 41/41 tests pass, no leaks/hangs (test runner now supports async/coroutine test methods via `await`, needed for the real-physics test).
- `godot --headless --path . --quit-after 1100`: main scene runs 1100 physics frames headless (past two full 8s loop-commit cycles, i.e. baseline reset exercised twice), no errors.
- `tests/test_door_physics.gd`: closed blocks / open passes / re-closed reblocks, driven against a real Door with real collision, not just property checks.
- Golden Echo test still green (unaffected).

## Current Blockers
None recorded.

## Human Validation Pending (unchanged — not re-marked by this fix)
- [H] First-time player understands "past self holds the plate for me" with no explanation (M4 exit gate) — still pending manual retest, not marked complete.
- Open project in Godot editor, run on desktop, drag-move the Player: confirm relative-drag feel, no corner jitter/sticking (M1 gate).
- [H] Real-phone thumb-occlusion/feel validation (M1 exit gate).

## Next Smallest Task
Manually retest M4 comprehension and M1 feel. Do not start M5 until both pass.

## Notes
- Puzzle wiring in `levels/scenes/main.gd`: Plate now at `(540, 940)`, directly in front of the Door at `(540, 1050)`, both in the same room as spawn `(300, 650)`; Exit `(540, 1500)` in room 2. `_reset_world_baseline()` is the single place that re-baselines Player position, Door, and Plate — called from `_on_loop_committed`, `_on_loop_reset`, and `_on_full_restarted`.
- `PressurePlate.force_reset()`: hard-resets occupant count and deactivates regardless of prior state, without needing a matching exit signal first.
- `tests/run_tests.gd` now `await`s every test call, so test methods can be plain sync (`-> bool`) or real coroutines that drive `await scene_tree.physics_frame`.
- 2D physics layers named in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo initialized; not pushed anywhere (per instructions).
