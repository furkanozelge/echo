# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M5 — 10-Level Core Validation. L1-L9 implemented, tested, internally coherent. Do not start L10 (needs its own design pass — combining multiple prior lessons — plus this pass's brief explicitly excluded it).

## L9 First Deterministic Hazard (`hazards/timed_laser.gd`, `levels/scenes/l9_timed_laser.gd`)
First genuinely new interactable *type* since Plate/Door/Exit. `TimedLaser` (Area2D): phase is a **pure function** of the tick it's given via `set_tick()` — no Timer, tween, or wall-clock — so a loop boundary resetting `GameSession.clock` to 0 reproduces the exact same phase for free; there is no internal state to explicitly clear. Cycle = 300 ticks (5s): SAFE 180 ticks (3.0s) → WARNING 30 ticks (0.5s, readable buildup, not lethal) → ACTIVE 90 ticks (1.5s, lethal). `collision_mask` is PlayerBody-only, so Echo overlap is structurally invisible to it, not filtered by a runtime check. Kill fires via `player_killed` → `_session.retry_current_loop()` (same contract as every other retry path — dev key, hazard, anything). A `_kill_armed`/`_player_inside` state machine guarantees exactly one kill per continuous ACTIVE-window contact, whether the Player was already standing inside when it went lethal or walked in during it — never a spam of repeated retries while contact persists.

L9 level: one open room, no Plate/Door (a hazard-only lesson, not combined with the causal-chain mechanics yet), laser spans the full room width so there's no way around it — only through, timed correctly. Solvable in a single loop; no Echo required.

## Architecture
One small, directly justified addition: `LevelRunner.register_hazard()` + a `_hazards` array, driven every physics tick exactly like `_echoes` already are (`hazard.set_tick(_session.clock.current_tick)`). Same mechanism Echoes already needed, generalized one step — not a new capability, not a hazard framework.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **88/88 pass**, zero stderr.
- `test_timed_laser.gd` (unit-level): exact phase at known ticks including cycle wraparound; same tick always reproduces the same phase; kills a Player already inside when SAFE/WARNING→ACTIVE; never re-kills while contact persists through one ACTIVE window; re-arms correctly for the next one.
- `test_l9_timed_laser.gd` (real Player/Door-free level, real touch input): crossing during ACTIVE triggers a real retry and lands the Player back at spawn; crossing during SAFE never retries; an Echo parked inside an active beam is never killed and its recording/visibility is untouched; a hazard death preserves a previously committed Echo; retry restores clock/Player/hazard baseline with no leftover state; full restart clears the timeline; the intended safe-window crossing actually completes the level.
- Real entry-point smoke checks (no ad-hoc scripts): `godot --headless --path . --quit-after 1000` (default, boots L1) and `godot --headless --path . res://levels/scenes/l9_timed_laser.tscn --quit-after 1000` (L9 directly, >3 full laser cycles) — both clean.
- One environment-only snag, not a code bug: an ad-hoc standalone smoke script (loading L9 via a bare `--script`, bypassing the normal scene-run path) repeatedly stalled at ~2% CPU while a Godot editor instance was open on this project in parallel. Abandoned in favor of the real `--quit-after res://...tscn` entry-point pattern above, which ran clean immediately — the deterministic unit/integration tests already cover multi-cycle behavior exactly (no wall-clock flakiness), so nothing was lost.

## Current Blockers
None.

## Human Validation Pending (unchanged)
- [H] M4/L4 first-time comprehension — needs a fresh tester, not the developer.
- [H] M1 real-phone feel/thumb-occlusion.

## Next Smallest M5 Step
L10 — combination, once ready for its own design pass (folds together prior lessons — Plate/Door/Echo(es)/hazard — genuinely new integration work, not a repeat of L9's pattern). Continue treating M1/M4 human gates as open.

## Notes
- 2D physics layers in `project.godot`: 1 World, 2 PlayerBody, 3 TemporalTrigger, **4 Hazard (now used by TimedLaser)**, 5 EchoSensor.
- `interactions/door.gd`: always `set_deferred("disabled", ...)`, never set synchronously from a signal-callback chain.
- Local git repo initialized; not pushed anywhere (per instructions).
