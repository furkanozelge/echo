# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M5/M6 technically complete. This session: (1) a full visual-direction reset away from the
rejected neon/sci-fi look toward a minimal/abstract/calm language (explicit human feedback);
(2) M7 level pipeline built and L1-L10 migrated to it; (3) early M8 batch, L11-L15, authored
purely as pipeline data. M9+ not started.

## This Session
- **Visual direction reset**: DESIGN.md rewritten (warm off-white palette, no glow/bloom
  anywhere). Player is now a solid flat token (not a glowing orb), Echo an outline at reduced
  opacity, Exit a flat concentric target (not a portal ring), Plate/Door/TimedLaser all flat/
  quiet, HUD stripped of panel chrome. Self-reviewed via screenshots on L1/L4/L8/L9/L10 against
  the rejection criteria (no longer reads as sci-fi/space/neon).
- **M7 level pipeline**: `levels/data/level_definition.gd` (+ divider/plate/laser sub-resources)
  is typed level data derived only from L1-L10's real repeated patterns; `LevelDefinition.
  validate()` does small targeted checks (bad indices, non-positive durations, degenerate hazard
  timing). `levels/data_level_runner.gd` (DataLevelRunner) builds a level entirely from that data
  — walls/dividers/Doors, Plates gating Doors via AND, TimedLasers, Exit. L1-L10 migrated: each
  is now a `.tres` + the shared runner scene, zero per-level GDScript. Core systems (GameSession,
  LoopClock, exact Echo playback, hazard determinism, retry/restart) untouched.
- **Early M8 (L11-L15)**: authored purely as data on the pipeline — proves the pipeline (Phase 2
  goal). Each has one new *structural* combination of Plate/Door/Echo/TimedLaser, not a new
  mechanic: L11 chains two Plate/Door pairs in sequence; L12 forces a route choice that feeds a
  two-Plate AND gate; L13 converges an L7-style dual-plate gate with an immediate hazard
  crossing; L14/L15 are honest capstones (L11/L12 + a trailing hazard). Flagged in the L11-L15
  commit: the mechanic set is close to its combinatorial limit — further levels will likely need
  either a new primitive or start repeating an already-taught idea.

## Last Verified
- `godot --headless --path . --import --quit`: clean throughout.
- `godot --headless --path . --script tests/run_tests.gd`: **120/120 pass**, zero stderr (was
  111 at session start; +5 safe-area tests, +4 level-definition validation tests).
- Entry-point smoke (`--quit-after 1000`) clean after every checkpoint.
- All 15 levels screenshotted and visually reviewed; L11-L15 compose cleanly within the portrait
  viewport with no dead space or off-screen geometry.

## Current Blockers
None.

## Human Validation Pending
- [H] **Visual direction approval** — the reset is technically finished and self-reviewed, but
  the developer has not yet looked at and approved the new minimalist result.
- [H] M1 real-phone feel/thumb-occlusion; M4/L4 first-time comprehension (fresh tester); M5/M6
  playtest and real-device readability/feel — all still genuinely unchecked.

## Next Recommended Step
Get the developer's approval on the new visual direction — freshest feedback loop. Otherwise,
M1/M4/M5/M6 human validation remain the blockers before further product-scope work; do not start
M9 casually.

## Notes
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd`: always `set_deferred("disabled", ...)`, never set synchronously from a
  signal-callback chain.
- Local git repo; not pushed anywhere (per instructions).
