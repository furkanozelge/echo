# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**V4 visual/game-feel candidate implemented.** Not approved — human visual gates remain open
(see below). This pass fixed real, concrete presentation problems found by actually comparing
elements in the running game, rather than a wholesale re-theme: Player/wall color collision,
leftover neon HUD flash colors, a generic Exit icon, a dead completion animation, and a Level
Select stylebox bug. `presentation/palette.gd` centralizes the token set going forward.

## This Session
- **Player/wall hierarchy bug fixed**: Player was `#2B2622`, wall was `#282419` — nearly the same
  warm-near-black hue/value, genuinely hard to tell apart. Player is now `#232942`, a cool
  ink-indigo — same weight, different hue family. Propagated to Echo, EchoFinalMarker,
  PressurePlate's actor-filter marks.
- **Leftover neon fixed**: `ui/hud.gd`'s loop-commit/death flash colors were still literal cyan
  and neon magenta-red from the V1 direction explicitly rejected as "childish sci-fi" — never
  updated across V2/V3. Now Palette-derived. Two tests that had hardcoded the neon values as
  "correct" were updated to match the fix (they were asserting the bug).
- **Exit redesigned**: generic concentric-circle "target" replaced with an aperture — two square
  frames offset in rotation at idle, aligning into one shape on completion.
- **Dead-code bug fixed**: the completion label's scale/fade-in tween was stranded after a
  `return` statement in the wrong function (a stale refactor artifact) and never actually ran —
  `visible` flipped true instantly with zero animation. Restored to its intended location; added
  a regression test.
- **HUD progress bar replaced**: generic Godot `ProgressBar` pill replaced with a custom-drawn
  thin top-edge line (`ui/progress_edge.gd`), fill color tied to Player identity.
- **Level Select redesigned**: grouped by campaign chapter (reusing the Prototype Select grouping
  pattern), locked/available/completed now read as distinct card states (border+fill), not just
  font color. Found and fixed a real bug in the process: `Button.flat = true` was silently
  suppressing the custom StyleBoxFlat overrides entirely — confirmed via screenshot before/after.
- Mechanic visual verbs (Plate/Door/Toggle/Sensor/Window/One-way/hazards) were spot-checked and
  judged already adequate from prior sessions — no changes made there this pass.

## Deliberately NOT done this session (real gaps, not oversights)
Title/home screen (Level Select's own header currently serves this role), pause/settings overlay
(no in-game Pause button exists yet), audio pass, haptic pass, formal accessibility audit,
background texture/depth treatment, chapter accent colors, multi-device safe-area testing,
mechanic visual-verb redesign (judged unnecessary this pass).

## Last Verified
- `godot --headless --path . --import --quit`: clean (registers `Palette`).
- `godot --headless --path . --script tests/run_tests.gd`: **178/178 pass** (was 177; +1 new
  regression test for the completion-animation dead-code bug; 2 pre-existing tests fixed to stop
  asserting the neon-color bug as correct behavior).
- Real (non-headless) screenshots of L1, L3 (Echo level), and Level Select (before/after the
  flat=true fix) — all confirm the described changes actually render, not just compile.

## Current Blockers
None technical.

## Human Validation Pending
- [H] **Does V4 actually look/feel better?** — this is the whole point of the session; nothing
  here is self-certified as approved.
- [H] Real-device feel, campaign fun/variety — unchanged, still open.
- [H] The gaps listed above (pause/settings, audio, haptics, accessibility, title screen) remain
  genuinely unbuilt, not just unapproved.

## Next Recommended Step
Look at the real running game (not just these screenshots): does Player read as clearly separate
from the walls now? Does the new Exit feel more like a destination than a target? Does Level
Select feel like part of the game rather than a debug menu? If V4 lands, the next major piece is
the pause/settings overlay (Phase 18) since no in-game Pause control exists at all yet.

## Notes
- `presentation/palette.gd` is the new source of truth for shared colors — reference it in new/
  edited presentation code rather than hardcoding hex values.
- `Button.flat = true` suppresses custom `stylebox_override`s in this Godot version — set
  `flat = false` when a button needs a visible custom card/background.
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo; not pushed anywhere (per instructions).
