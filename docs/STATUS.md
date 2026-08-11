# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**V5 main implementation pass complete.** Not approved. Substantial body
of work across Player/Echo/Door/Plate/Toggle/Window/Exit visual redesign,
two fully-implemented new mechanics (Echo Anchor, Signal Inverter), and a
5-level candidate batch — explicitly NOT re-triaged into another narrow
slice per this session's own instruction. See DESIGN.md's "V5 Main
Implementation Pass" section for the full breakdown including what was
NOT done (hazard family/CyclingWall/MovingObstacle not re-touched, Sync
Node not implemented, only 5 of a suggested 10-16 levels built).

## This Session
- Player/Echo: faceted cut-token silhouette (was a rounded blob), Echo
  double-contour age hierarchy.
- Door: socket notches + multi-condition requirement-slot marks (AND
  pips / OR diamond). Real bug found+fixed: slots showed zero until
  first touch.
- Plate: rounded-diamond tile. Toggle: physical retracting order-lock
  pin (real bug found+fixed: requires_before bypassed the animation).
- TimedWindow: gate-side countdown segments. Exit: Player-silhouette
  resolve core.
- **Echo Anchor** and **Signal Inverter**: both new mechanics fully
  implemented (gameplay + visual + audio + reset + tests), not just
  evaluated on paper this time.
- 5 new candidate levels in `levels/data_v5/`/`scenes_v5/`, reachable
  via Prototype Select (F7); difficulty metadata fields added to
  LevelDefinition.

## Deliberately NOT done this session
Hazard family (TimedLaser/MovingLaser/RotatingHazard)/CyclingWall/
MovingObstacle/Sensor visual work — reviewed, judged adequate from V4.3,
not re-screenshotted. Sync Node not implemented (still accepted on
paper). Only 5 of the suggested 10-16 new levels. Difficulty metadata
only populated for the 5 new levels, not the existing 26-level campaign.
UI V5 pass (Home/LevelSelect/Pause/Settings) not touched. Multi-Echo
storyboard/contact-sheet capture not done — screenshot verification this
pass covered individual mechanics, not a full sequence.

## Last Verified
- `godot --headless --path . --import --quit`: clean, all new classes
  (EchoAnchor, SignalInverter, LevelEchoAnchorDef, LevelSignalInverterDef,
  DataLevelRunner) registered.
- `godot --headless --path . --script tests/run_tests.gd`: **225/225
  pass** (was 220; +5 new tests, including two real-gameplay verification
  tests: Echo Anchor actually opens a Door from a driven recording,
  Signal Inverter Door actually opens/closes/reopens through a real
  occupancy cycle). A registry bug (V5 levels listed in GROUPS but never
  added to SCENES) was caught by these tests, not by import.
- **Real windowed launch**: clean, zero stderr, checked twice this session.

## Current Blockers
None technical.

## Human Validation Pending
- [H] Do the Player/Echo/Door/Plate/Toggle changes actually read as more
  "designed" to a first-time player, or just different?
- [H] Are Echo Anchor and Signal Inverter's rules learnable from the
  5-level batch without text — genuinely untested by a human.
- [H] All prior V4/V4.1/V4.2/V4.3/V5-first-slice gates — still open.

## Next Recommended Step
Play the 5 new levels (F7 → ECHO ANCHOR / SIGNAL INVERTER groups) and
judge whether the two new mechanics' rules are learnable from layout
alone. Then: hazard family/CyclingWall/MovingObstacle screenshot
verification (reviewed via code only this pass, never re-confirmed
visually) is the largest remaining V5 visual gap.

## Notes
- `presentation/palette.gd` / `presentation/visual_metrics.gd`: shared
  color/scale/timing tokens.
- `Button.flat = true` suppresses custom `stylebox_override`s — set
  `flat = false` for a visible custom background.
- Autoloads (only three): `AppSettings`, `GameAudio`, `GameHaptics`.
- Godot does NOT truncate extra signal arguments for an under-arity bound
  method/lambda — every connected callable must declare enough params.
- `dev_tools/screenshot_capture.gd`: real framebuffer capture, run
  WITHOUT `--headless`. Output in `dev_tools/screenshots/` (gitignored).
- V5 candidate levels/mechanics live alongside the stable 26-level
  `CampaignRegistryFinal` without touching it — reachable only via F7.
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo; not pushed anywhere (per instructions).
