# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**V4.2 global-experience candidate implemented.** Not approved — human gates
remain open. Builds the systems V4.1's own report left unbuilt: an audio
architecture (was 3 inline tones), a haptic architecture, contextual End Loop,
a chapter-boundary moment, and an intentional campaign-complete state.

## This Session
- **Audio architecture**: new `GameAudio` autoload (`core/game_audio.gd`) —
  event taxonomy (TEMPORAL/MECHANICAL/EVENT/DANGER/SUCCESS/UI), sound_enabled
  gating (live), Echo-quieter-than-Player volume, ~80ms dedup window for
  multi-Echo cacophony. Migrated LevelRunner's 3 existing inline tones onto
  it; wired Plate press, Door open/close, Toggle flip, Sensor cross, Window
  open/close, manual End Loop, Undo.
- **Haptic architecture**: new `GameHaptics` autoload (`core/game_haptics.gd`)
  — 4 intensity tiers, haptics_enabled gating (live), Echo-sourced events
  never haptic (unconditional early return).
- **Contextual End Loop**: `LevelDefinition.loop_control_relevant` (default
  true) → HUD hides End Loop entirely on levels where it's meaningless (l1
  only, so far).
- **Chapter transitions**: `ui/chapter_card.tscn`, shown by main.gd only when
  `chapter_for()` changes between consecutive levels; Reduced Motion keeps the
  title but drops the fade.
- **Campaign complete**: `ui/campaign_complete.tscn` replaces the old silent
  drop-to-Select after the final level.
- **Final-position marker**: closed ring → two opposing arcs ("footprint
  bracket"), less like a debug gizmo.
- **Mechanic spot-check** (Plate/Toggle/Sensor/Door/Window/Laser): reviewed
  against "no color-only distinction," found already adequate from prior
  sessions — no changes made there.

## Deliberately NOT done this session (real gaps, not oversights)
Per-mechanic V4.2 visual redesign of RotatingHazard/CyclingWall/
MovingObstacle/OneWay (Phases 22/24-27 of the brief — the spot-check covered
only Plate/Toggle/Sensor/Door/Window/Laser); formal grayscale/contrast
capture-based audit (reasoned about, not screenshot-verified — see below);
multi-Echo readback runtime validation (no screenshot tooling this pass
either); responsive/safe-area matrix across multiple viewport sizes; mastery
presentation redesign beyond what already existed; Level Select auto-scroll
to current level; default-Godot-control audit (CheckButton/ScrollBar
styling); Echo-vs-Player audio filtering beyond volume (no pitch/timbre
differentiation); chapter-transition integration-tested through the full
main.gd flow (only unit-tested in isolation, see test_chapter_and_
campaign_complete.gd).

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **211/211 pass**
  (was 196; +15 new tests for GameAudio, GameHaptics, contextual End Loop
  (including two real-scene regression checks on l1/l4), chapter card, and
  campaign-complete routing).
- **Real windowed launch** (`godot --path .`): clean, zero stderr, for the
  full run. Screenshot verification remains blocked by this sandbox's lack
  of Accessibility/window-capture permission (documented in the V4.1 entry
  below, unchanged this pass) — visual correctness verified by clean runtime
  + code review only, not an actual screenshot.

## Current Blockers
None technical. Screenshot verification of the new screens (chapter card,
campaign complete) is blocked by sandbox permissions, not by the code.
One minor unresolved finding: a fresh full-suite run now ends with "WARNING:
8 ObjectDB instances were leaked at exit" (211/211 still pass). Not chased
down this pass — most likely queue_free()'d test nodes not yet swept before
`quit()` in run_tests.gd fires (a common benign Godot artifact when many
tests instantiate/free scenes in one process), but not confirmed. Worth a
`--verbose` pass next session before assuming it's benign.

## Human Validation Pending
- [H] Does the audio/haptic feedback actually feel coherent and restrained on
  a real device — tone timbre and vibration intensity are code-authored
  placeholders, never heard/felt by a human yet.
- [H] All V4/V4.1 gates — still open, unchanged.
- [H] Chapter card and campaign-complete screen have never been visually seen
  by anyone (human or AI) — sandbox screenshot limitation, same as V4.1.

## Next Recommended Step
Launch the real game with Sound ON and play through at least one chapter
boundary and campaign completion by hand — this is the first real audio/
haptic/chapter-transition content this session couldn't verify by ear/feel.
After that: the per-mechanic V4.2 visual pass (RotatingHazard/CyclingWall/
MovingObstacle/OneWay) is the largest remaining unbuilt item from this
brief, followed by a real responsive/safe-area matrix.

## Notes
- `presentation/palette.gd` is the source of truth for shared colors.
- `Button.flat = true` suppresses custom `stylebox_override`s in this Godot
  version — set `flat = false` when a button needs a visible custom background.
- Autoloads (only three, all deliberate): `AppSettings`, `GameAudio`,
  `GameHaptics` — never campaign/save state, only cross-cutting presentation.
- This sandbox cannot grant macOS Accessibility/Screen Recording permission
  interactively, so live-window screenshots aren't obtainable here even
  though `godot --path .` itself runs fine.
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo; not pushed anywhere (per instructions).
