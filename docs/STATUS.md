# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**GAMEPLAY/CONTENT INTENTIONALLY FROZEN — total visual rebuild in
progress (V6).** Explicit human instruction: prior visual direction
REJECTED outright ("amateurish," "feels like a prototype," not App Store
quality). No new mechanics/levels/campaign/difficulty/progression work
until this design-only pass concludes and a human reviews it. See
DESIGN.md's new top section ("V6 Visual Rebuild") for the full writeup —
philosophy, what changed, what didn't, and why.

## This Session (V6, pass 1)
Real 15-screenshot BEFORE audit (`dev_tools/design_before/`, gitignored)
confirmed the feedback was accurate. Rebuilt: the shared Player/Echo/Exit
silhouette (twice — first revision accidentally read as a "play" icon
once actually zoomed into a real screenshot, caught and fixed, see
`player/player_visual.gd`'s comment); Plate (now a square slab, broken
from the Player/Echo shape family); Door's closed-panel color (no longer
the brightest object on the board); TimedLaser (real emitter posts,
replacing "laser = red line"); CausalLink (always-on line removed,
pulse-only); Home (bigger wordmark, brand mark); Level Select (full
rebuild — was the single worst offender, read as a settings dashboard);
Pause (opaque dialog card removed, quiet typographic menu). Real
before/after contact sheets in `dev_tools/design_before/` and
`dev_tools/design_after_01/` (both gitignored). 241/241 tests clean
throughout, zero gameplay/timing/level-solution changes.

## Deliberately NOT done this pass (real scope boundary)
Toggle/Sensor/OneWay/Window/hazard-family (Rotating/Cycling/Moving)
bespoke geometry; Echo Anchor/Signal Inverter/Sync Node/Temporal Router
visual concepts beyond their existing ActorMark treatment; Settings'
default-Godot CheckButton controls; HUD icon chrome; CampaignComplete;
mastery presentation; a second/third critique-and-refine iteration across
every mechanic family; audio/haptic "presentation" pass (Phase 66-69);
responsive-matrix re-verification against the new shapes. This was a
breadth-vs-depth call: the handful of objects on literally every screen
(Player/Echo/Exit/Door/CausalLink) plus the worst single UI offender
(Level Select) over a shallow pass across 40+ objects.

## Last Verified
`godot --headless --path . --script tests/run_tests.gd`: **241/241
pass**, no regressions from three rounds of visual changes this session.

## Current Blockers
None technical. Everything else is human visual judgment (see below).

## Human Validation Pending
- [H] **New (V6)**: does the new Player/Echo/Exit silhouette actually
  read as intentional/premium, not just "different"? Does Level Select
  now read as a game screen? Is the new Door/CausalLink restraint an
  improvement or does causality now read as LESS clear than before?
- [H] All prior campaign/mechanic-learnability gates — still open,
  unchanged, and now also blocked behind this visual pass per the
  explicit freeze.

## Next Recommended Step
This is NOT approved — it's a candidate for human visual review (per the
brief's own Phase 119 "human gate," never self-declare design approved).
If continuing autonomously before that review: extend the same rebuilt
silhouette/hierarchy language to Toggle/Sensor/OneWay/hazard family and
the four V5 mechanics (currently untouched this pass), then Settings'
toggle controls and HUD icon chrome. See DESIGN.md's V6 section for the
full "explicitly not done" list this should draw from.

## Notes
- `presentation/palette.gd` / `presentation/visual_metrics.gd`: shared
  color/scale/timing tokens.
- Player/Echo/Exit/Level-token silhouette is now ONE shared point set —
  see `player/player_visual.gd`'s comment before changing it; a symmetric
  sharp-nosed version reads as a "play" icon at gameplay scale (verified
  by zooming a real screenshot, not by code review).
- `Button.flat = true` suppresses custom `stylebox_override`s — set
  `flat = false` for a visible custom background.
- `dev_tools/screenshot_capture.gd`: real framebuffer capture, run
  WITHOUT `--headless`. Output gitignored (`dev_tools/screenshots/`,
  `dev_tools/design_before/`, `dev_tools/design_after_*/`).
- V5 candidate levels/mechanics live alongside the stable 26-level
  `CampaignRegistryFinal` without touching it — reachable only via F7.
- Local git repo; not pushed anywhere (per instructions).
