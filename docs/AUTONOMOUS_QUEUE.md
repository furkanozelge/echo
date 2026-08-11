# Autonomous Development Queue

Working document, not product documentation. Rewritten as it goes stale.
Priority order: P0 correctness > P1 core fun/temporal depth > P2 readability/
causality > P3 visual/animation > P4 missing mechanics > P5 level content >
P6 campaign structure > P7 UX/audio/haptics/a11y > P8 performance > P9 mobile
production readiness.

## NOW
- Level Select card redesign: real, confirmed gap. Cards are plain uniform
  rounded-rect outlines for all 26 levels — completed/current/locked states
  barely differ (only the current level gets a colored border; completed
  vs. locked look identical). Exactly the "generic rounded-rectangle SaaS
  card" pattern the brief warns against. Needs real design thought (state
  via fill/notch/outline-weight, not just a border color swap) — deliberately
  left for a dedicated pass rather than a rushed half-fix.

## NEXT
- CampaignComplete screen: not yet re-screenshotted this pass.
- Core 13-frame storyboard: blocked on not having a scripted movement
  driver — `screenshot_capture.gd` only captures static initial state.
- Temporal Router deepening: a second candidate level with genuinely
  different wiring (e.g. Router+Sync, or Router feeding a Sensor).
- Echo-crossing-MovingObstacle capture: still needs the scripted driver
  above to be meaningful (static capture can't show the crossing).

## RESOLVED THIS PASS (cont'd 4)
- Pause overlay: REAL BUG FOUND AND FIXED — RestartButton/LevelsButton/
  SettingsButton were nearly illegible (TEXT_MUTED tuned for the cream
  palette, rendered against Godot's uncustomized default gray panel
  since Sheet had no explicit stylebox). Fixed by giving Sheet a
  Palette.SURFACE stylebox. Screenshot-verified before/after.
- Settings overlay: re-screenshotted, confirmed clean (toggles legible,
  no contrast issues).

## LATER
- World material language doc (STATIC/CONDITION/TIME-CONTROLLED/etc.).
- Difficulty metadata pass on the existing 26-level campaign (currently
  only the 13 V5 levels are rated).
- Campaign curation pass (V5 candidates vs. existing 26) — do once V5
  candidate pool and visual language are both far enough along that
  curation decisions won't be immediately invalidated by further redesign.

## BLOCKED
- Nothing hard-blocked. Human playtest (fun/readability/feel) remains open
  for all V5 content but is not a blocker for continued safe, reversible
  development.

## HUMAN VALIDATION PENDING (informational, not a blocker)
- Sync/Anchor/Inverter/Sensor/Router rule-learnability from layout alone.
- Player/Echo/Door/Plate/Toggle "designed" feel.
- All prior V4.x/V5/V5.1 gates.

## DONE THIS CONTINUOUS-MODE SESSION (summary; see git log for detail)
- V5 candidate pool: 9 -> 13 levels (v5_sync4, v5_si4, v5_ea5,
  v5_router1 — each a genuinely distinct temporal thought).
- Hazard family (TimedLaser/MovingLaser/RotatingHazard), CyclingWall,
  MovingObstacle, Door 3-condition stress case, CausalLink for
  Sync/Anchor/Inverter/Router: all re-verified via real screenshots
  (not just code review) — all held up, no redesign needed.
- Home screen primary button: faceted corner nod to the Player token.
- New dev tool: `dev_tools/screenshot_ui_capture.gd` for
  controller-fed UI screens (found the Level Select gap with it).
- Temporal Router: re-evaluated from REJECT-for-now to accepted, then
  fully implemented (gameplay + visual + audio + haptics + reset +
  6 tests + 1 level) — see docs/BACKLOG.md.
- Two real bugs found and fixed: `_add_causal_link` assumed a single
  generic `activated` signal (now takes an optional signal-name
  param); a GDScript lambda-capture-by-value gotcha that silently
  broke two of the router's own first-draft tests (documented in
  tests/test_temporal_router.gd for future reference).
- `LevelDivider.gap_center_x_offset` (additive, default 0.0).
- Full suite: 238/238 clean as of commit 6ee5a06.
