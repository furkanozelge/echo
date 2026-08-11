# Autonomous Development Queue

Working document, not product documentation. Rewritten as it goes stale.
Priority order: P0 correctness > P1 core fun/temporal depth > P2 readability/
causality > P3 visual/animation > P4 missing mechanics > P5 level content >
P6 campaign structure > P7 UX/audio/haptics/a11y > P8 performance > P9 mobile
production readiness.

## NOW
- Sensor V5.1: finish the idle→crossing→delayed-consequence→activation→reset
  state sequence readability (delay-charge arc exists; verify reset/idle
  read clearly too, via screenshot at multiple ticks).
- Echo Anchor: does it expose actor_filter? If genuinely by-design N/A
  (anchor activates on *recording end position*, not a live actor crossing
  it), document that and mark ActorMark rollout complete for it — don't
  force a filter that doesn't fit the mechanic.

## NEXT
- Sync Node: add 1-2 more genuinely distinct candidate levels (Sync+Window,
  or Sync+hazard) if a real new central thought exists — not filler.
- Echo Anchor deepening: Anchor+OneWay or two-Anchor level.
- Signal Inverter deepening: Inverter+Window.
- CausalLink: confirm it already generalizes to Sync/Anchor/Inverter (it
  does per `_add_causal_link` call sites) — verify visually via screenshot,
  not just code read.
- Door V5: confirm multi-condition slot readability holds with 3+ conditions
  (stress case) via screenshot.

## LATER
- Hazard family (TimedLaser/MovingLaser/RotatingHazard) coherent visual
  family pass — largest remaining V5 visual gap, deferred twice now.
- CyclingWall / MovingObstacle visual completion.
- World material language doc (STATIC/CONDITION/TIME-CONTROLLED/etc.).
- UI V5 pass (Home/LevelSelect/Pause/Settings/CampaignComplete) — untouched
  since V4.x, largest remaining structural gap.
- Core 13-frame storyboard: blocked on not having a scripted movement
  driver — `screenshot_capture.gd` only captures static initial state.
  Building a dev-only scripted driver is real work, not yet done.
- Temporal Router (4th mechanic candidate) evaluation.
- Difficulty metadata pass on the existing 26-level campaign (currently
  only the 9 V5 levels are rated).
- Campaign curation pass (V5 candidates vs. existing 26) — do once V5
  candidate pool and visual language are both far enough along that
  curation decisions won't be immediately invalidated by further redesign.

## BLOCKED
- Nothing hard-blocked. Human playtest (fun/readability/feel) remains open
  for all V5 content but is not a blocker for continued safe, reversible
  development.

## HUMAN VALIDATION PENDING (informational, not a blocker)
- Sync/Anchor/Inverter/Sensor rule-learnability from layout alone.
- Player/Echo/Door/Plate/Toggle "designed" feel.
- All prior V4.x/V5/V5.1 gates.
