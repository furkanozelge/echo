# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M5 technical implementation complete (L1-L10, all verified). M6 — Core Vertical Slice Polish in progress, same AFK session: feedback/visual/HUD items landed; audio and safe-area/performance passes still to come. Human validation gates unchanged throughout — never marked passed.

## M6 Landed This Session
- **Death-vs-retry distinction** (`core/game_session.gd`): new `player_died` signal + `die_and_retry()` (thin wrapper around the existing, unchanged `retry_current_loop()`). Hazards call `die_and_retry()`; manual/dev retry still calls `retry_current_loop()` directly — presentation can now tell them apart without touching the reset contract itself.
- **Three distinct HUD flashes** (`ui/hud.gd`) on the same `ResetFlash` rect: loop-commit = cyan (Echo materializing), hazard death = hazard red, manual retry/full restart = neutral white. A `_died_this_reset` flag (consumed by the very next `loop_reset`) prevents double-flashing a death.
- **`presentation/death_burst.gd`** (`DeathBurst`, new small class): compact expanding-ring flash spawned by `LevelRunner` at the Player's exact death position (captured before the reset teleports them away), frees itself after 0.25s. Pure presentation, native draw calls, no particles.
- **Completion resolve**: `CompleteLabel` now pops in with a short scale+fade tween (~0.25s) instead of appearing instantly.
- **Restart button** added to HUD (`RestartButton`, calls `full_restart()`) — previously restart was keyboard-only (`F` key), unusable on an actual touchscreen. DESIGN.md lists restart as required MVP HUD content.
- **Palette exactness**: Player/Echo now use DESIGN.md's exact hex (`#62F6FF` base, `#F3FEFF` core dot on the Player only); `TimedLaser`'s ACTIVE color is now exactly `#FF4D6D`, with SAFE/WARNING as dimmed/mid variants of the same hue instead of separately-chosen colors. Project clear color and boot splash now match the exact `#070A11` background spec (previously an approximate guess).

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **104/104 pass**, zero stderr.
- New tests: `test_hud_feedback.gd` (right flash color for the right event, death flag never leaks into an unrelated later retry, restart button actually calls `full_restart()`), `test_death_burst.gd` (frees itself after its duration), `test_level_runner_death_burst.gd` (a real hazard death in a real level spawns exactly one burst at the exact death position — not just the isolated class).
- Real entry-point smoke checks clean: default (`--quit-after 1000`, boots L1) and L10 directly (700 frames).

## Current Blockers
None.

## Human Validation Pending (unchanged)
- [H] M4/L4 first-time comprehension — needs a fresh tester, not the developer.
- [H] M1 real-phone feel/thumb-occlusion.
- [H] M6 readability/feel validation on real devices — new gate, also not fakeable.

## Next Smallest Step
Phase 4 (safe-area/aspect/performance audit) and Phase 3 (audio hook decision), same session, before the final AFK report.

## Notes
- 2D physics layers in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd`: always `set_deferred("disabled", ...)`, never set synchronously from a signal-callback chain.
- Local git repo initialized; not pushed anywhere (per instructions).
