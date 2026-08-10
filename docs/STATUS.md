# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M3 — Exact Echo (code complete, all M3 roadmap items checked) → M4 next; M1 feel still needs human pass

## Last Verified
- `godot --headless --path . --import --quit`: clean import, no errors, classes registered.
- `godot --headless --path . --script tests/run_tests.gd`: 27/27 tests pass, no leaks/hangs.
- `godot --headless --path . --quit-after 800`: main scene runs 800 physics frames headless (past a full loop-commit + Echo spawn at default 720-tick duration), no errors.
- Golden Echo test: for a known recording, every playback tick returns exactly the stored frame (`tests/test_echo_playback.gd`).
- Godot 4.7.1.stable.official confirmed via `--version`.

## Current Blockers
None recorded.

## Human Validation Pending
- Open project in Godot editor, run on desktop, drag-move the Player: confirm relative-drag feel, no corner jitter/sticking (M1 gate).
- [H] Real-phone thumb-occlusion/feel validation (M1 exit gate) — cannot be faked headlessly.
- Watch a loop commit happen live: confirm the Echo visually reproduces the prior loop's route, reset flash reads clearly, and the Echo never blocks the Player (M3 spirit-check on top of the headless golden test).

## Next Smallest Task
Begin M4 — First Aha Puzzle: Pressure Plate (Area2D, ANY-actor occupancy), Door (explicit open/closed, causal), Exit (current-Player-only completion), one Echo-required puzzle layout, minimal causal feedback. Hard human gate at the end: first-time comprehension without explanation.

## Notes
- Production targets: iOS + Android. Standard Godot + GDScript; no .NET/C#.
- Player: `player/player.tscn` (`CharacterBody2D`, layer `PlayerBody`, mask `World`) + `player_controller.gd` + `movement_input.gd` (relative-drag/floating-origin, mouse fallback for desktop).
- Loop: `core/loop_clock.gd` (fixed-tick, `RefCounted`) + `core/game_session.gd` (`Node`; states LOADING/LOOP_ACTIVE/LOOP_COMMIT/LOOP_RESET/RETRYING/LEVEL_COMPLETE). `advance_tick(position)` is the single per-physics-tick entry point: records, ticks clock, auto-commits at duration.
- Echo: `timeline/timeline_recorder.gd` (`RefCounted`; record/discard/commit, commit returns an independent copy) + `timeline/echo_playback.gd` (`Area2D`; `set_tick(t)` directly indexes the frozen recording — never advances its own counter, so it can't drift) + `echo_playback.tscn`/`echo_visual.gd` (dimmed cyan family per DESIGN.md). `main.gd` spawns one EchoPlayback per committed recording and drives every echo's tick from `session.clock.current_tick` each physics frame.
- HUD: `ui/hud.tscn`/`hud.gd` (loop counter, progress bar, reset flash) instanced inside `ui/ui_root.tscn`'s safe-area root; all UI controls set `mouse_filter=IGNORE` so touch/drag reaches gameplay.
- `levels/scenes/main.tscn`/`main.gd`: temporary bounded arena + Player + Echoes + GameSession wiring; dev-only R/F keys retry/restart (no hazards yet). Scaffolding only, replaced by real level data in M7.
- 2D physics layers named in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo initialized; not pushed anywhere (per instructions).
