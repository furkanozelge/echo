# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M4 — First Aha Puzzle (code complete) → human comprehension gate is next; M1 feel also still needs a human pass

## Last Verified
- `godot --headless --path . --import --quit`: clean import, no errors, classes registered.
- `godot --headless --path . --script tests/run_tests.gd`: 38/38 tests pass, no leaks/hangs.
- `godot --headless --path . --quit-after 800`: main scene (two-room puzzle: Plate/Door/Exit + Player + Echo) runs 800 physics frames headless, no errors.
- Golden Echo test still green (unaffected by M4 changes).
- Godot 4.7.1.stable.official confirmed via `--version`.

## Current Blockers
None recorded.

## Human Validation Pending
- [H] First-time player understands "past self holds the plate for me" with no explanation (M4 exit gate) — cannot be faked. Try it, then either move on or redesign per GAME.md's "if comprehension fails, redesign before adding mechanics."
- Open project in Godot editor, run on desktop, drag-move the Player: confirm relative-drag feel, no corner jitter/sticking (M1 gate).
- [H] Real-phone thumb-occlusion/feel validation (M1 exit gate) — cannot be faked headlessly.

## Next Smallest Task
Get the M1 and M4 human validations above. Only after both: M5 — 10-Level Core Validation (reuses Plate/Door/Exit/Loop/Echo to test whether the mechanic has enough depth; hard gate against dumping in many new mechanics).

## Notes
- Production targets: iOS + Android. Standard Godot + GDScript; no .NET/C#.
- Player: `player/player.tscn` (`CharacterBody2D`, layer `PlayerBody`, mask `World`) + `player_controller.gd` (now has `set_input_enabled()`, used on level completion) + `movement_input.gd`.
- Loop: `core/loop_clock.gd` (`RefCounted`) + `core/game_session.gd` (`Node`; states LOADING/LOOP_ACTIVE/LOOP_COMMIT/LOOP_RESET/RETRYING/LEVEL_COMPLETE). `advance_tick(position)` is the single per-physics-tick entry point.
- Echo: `timeline/timeline_recorder.gd` + `timeline/echo_playback.gd` (`Area2D`, `set_tick(t)` indexes directly, `monitorable=true` so plates can detect it) + `echo_visual.gd`.
- Interactions (M4, `interactions/`): `pressure_plate.gd` (Area2D, ANY-actor via body_entered for Player + area_entered for Echo, occupant-counted, `activated`/`deactivated` signals) · `door.gd` (StaticBody2D, `set_open()` toggles collision+visual together, no self-polling) · `exit.gd` (Area2D, `collision_mask` scoped to PlayerBody layer only, `player_reached` signal).
- Puzzle wiring lives in `levels/scenes/main.gd` `_build_puzzle()`: two rooms split by a Door-gapped divider; Plate in room 1 near spawn, Exit in room 2; `plate.activated/deactivated` directly toggles `door.set_open()`; `exit.player_reached` calls `session.complete_level()`. Scaffolding only, replaced by real level data in M7.
- Caught and fixed one real ordering bug: `_build_puzzle()` referenced `_session` before it was constructed — only surfaced via the `--quit-after` scene smoke check, not unit tests, which is why that check stays in the loop every milestone.
- 2D physics layers named in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo initialized; not pushed anywhere (per instructions).
