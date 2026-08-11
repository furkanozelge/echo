# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**V5 first slice implemented — causal language + actor feedback.** Not
approved. The V5 brief was a 100-phase full-game visual/feature/content
redesign; this pass deliberately implemented only the two items tied
most directly to the stated human feedback (wrong-actor silence feeling
"arbitrary or broken," trigger→Door relationships "not visually
obvious"), rather than attempting the whole brief shallowly. Most of V5
remains unbuilt — see DESIGN.md's V5 section for the full honest list.

## This Session
- **CausalLink**: faint line + activation pulse between a Plate/Toggle and
  the Door it controls, derived from existing level data. Found and fixed
  a real invisible-due-to-z-index bug via the screenshot tool.
- **Wrong-actor rejection feedback**: PressurePlate/TimedSensorGate now
  respond visibly (weak squeeze / actor-mark emphasis / soft "blocked"
  sound) instead of silently ignoring a wrong-actor touch. Sensor's
  rejection cue is the visual opposite of its success pulse.
- **Player arrival settle**: small squash/spring-back at Exit, Reduced
  Motion aware.
- **New-mechanic paper evaluation**: Echo Anchor, Signal Inverter, Sync
  Node accepted for future prototyping; Temporal Router, Delay Relay,
  Phase Gate, Echo Sequence Node, Temporal Door Memory, Time-Shifted
  Echo, Echo Freeze Zone rejected with reasoning — see BACKLOG.md. Not
  implemented, paper only.

## Deliberately NOT done this session (the large majority of the V5 brief)
Full Player/Echo silhouette redesign; Door/Plate/Toggle/Sensor/Window/
OneWay visual-language overhaul; hazard family unification; world
material language system; UI V5 (Home/LevelSelect/Pause/Settings/HUD);
multi-condition Door requirement slots; OR-logic connector language; any
new mechanic actually implemented; any new campaign levels; difficulty
metadata/dimensions; Mechanic Lab reorganization; connector routing
beyond one straight line per pair; animation-sequence (before/during/
after) screenshot capture. See DESIGN.md for the full list — recorded
explicitly so this does not read as "V5 complete."

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **220/220
  pass** (was 212; +8 new tests for wrong-actor feedback and CausalLink).
  Own new test caught and fixed a real RID/CanvasItem leak (throwaway
  `Area2D.new()`/`Node2D.new()` test args never freed) — separate from
  and additional evidence for the already-diagnosed headless-audio-driver
  ObjectDB leak class (still present, still explained, see TECH.md).
- **Real windowed launch**: clean, zero stderr.

## Current Blockers
None technical. OS-level screenshot capture is still blocked by sandbox
permissions; the internal screenshot tool (dev_tools/screenshot_
capture.gd) continues to work around it for static frames.

## Human Validation Pending
- [H] Does the wrong-actor rejection actually read as "wrong actor" to a
  first-time player, or does it still feel like nothing happened?
- [H] Does the causal-link line actually help, or is it too faint to
  notice at real phone viewing distance/size?
- [H] All prior V4/V4.1/V4.2/V4.3 gates — still open, unchanged.
- [H] The much larger question the V5 brief raised — "does the game look
  professional now" — is explicitly NOT answered by this pass; only two
  narrow complaints were addressed.

## Next Recommended Step
Play L4 (the simplest Plate→Door level) and judge the causal link +
wrong-actor feedback directly — these are the only two V5 changes with
real gameplay presence this pass. After that, the honest next V5 slice
is Door visual language (Phase 15-18: requirement-slot visualization) and
Plate/Toggle physical-press language (Phase 19-20), since those build
directly on this pass's CausalLink work rather than starting a new thread.

## Notes
- `presentation/palette.gd` is the source of truth for shared colors.
- `Button.flat = true` suppresses custom `stylebox_override`s in this
  Godot version — set `flat = false` when a button needs a visible custom background.
- Autoloads (only three, all deliberate): `AppSettings`, `GameAudio`, `GameHaptics`.
- `presentation/causal_link.gd`: presentation-only, z_index must stay at
  default (0) — a negative z_index renders it behind the opaque floor
  fill, invisible (a real bug found this pass).
- `dev_tools/screenshot_capture.gd`: `godot --path . --script dev_tools/
  screenshot_capture.gd -- <scene.tscn> <out.png> [wait_frames]` — must run
  WITHOUT `--headless`. Output in `dev_tools/screenshots/` (gitignored).
- Godot does NOT truncate extra signal arguments for an under-arity bound
  method or lambda — every connected callable must declare enough
  parameters (with defaults for the rest).
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo; not pushed anywhere (per instructions).
