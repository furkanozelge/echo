# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M2 — Loop/Retry (code complete) → M3 next; M1 feel still needs human pass

## Last Verified
- `godot --headless --path . --import --quit`: clean import, no errors, classes registered.
- `godot --headless --path . --script tests/run_tests.gd`: 15/15 tests pass, no leaks (GameSession instances explicitly `.free()`d in tests since it's a `Node`).
- `godot --headless --path . --quit-after 800`: main scene runs 800 physics frames headless (past one full loop-commit cycle at default 720-tick duration), no errors.
- Godot 4.7.1.stable.official confirmed via `--version`.

## Current Blockers
None recorded.

## Human Validation Pending
- Open project in Godot editor, run on desktop, drag-move the Player: confirm relative-drag feel, no corner jitter/sticking (M1 gate).
- [H] Real-phone thumb-occlusion/feel validation (M1 exit gate) — cannot be faked headlessly.
- Watch a loop commit/retry/restart happen live (R/F dev keys) and confirm the reset flash + loop counter read clearly (M2 spirit-check, not a hard gate).

## Next Smallest Task
Begin M3 — Exact Echo: TimelineRecorder (record resolved Player position/tick), immutable commit, EchoPlayback by tick, no Player↔Echo / Echo↔Echo solid collision, golden exact-playback test. Hard gate once started: no feature expansion while Echo drift/replay inconsistency exists.

## Notes
- Production targets: iOS + Android. Standard Godot + GDScript; no .NET/C#.
- Player: `player/player.tscn` (`CharacterBody2D`, layer `PlayerBody`, mask `World`) + `player_controller.gd` + `movement_input.gd` (relative-drag/floating-origin, mouse fallback for desktop).
- Loop: `core/loop_clock.gd` (fixed-tick, `RefCounted`) + `core/game_session.gd` (`Node`; states LOADING/LOOP_ACTIVE/LOOP_COMMIT/LOOP_RESET/RETRYING/LEVEL_COMPLETE; `commit_loop`/`retry_current_loop`/`full_restart`).
- HUD: `ui/hud.tscn`/`hud.gd` (loop counter, progress bar, reset flash) instanced inside `ui/ui_root.tscn`'s safe-area root; all UI controls set `mouse_filter=IGNORE` so touch/drag reaches gameplay.
- `levels/scenes/main.tscn`/`main.gd`: temporary bounded arena + Player spawn + GameSession wiring; dev-only R/F keys retry/restart (no hazards yet to trigger death for real). Scaffolding only, replaced by real level data in M7.
- 2D physics layers named in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo initialized; not pushed anywhere (per instructions).
