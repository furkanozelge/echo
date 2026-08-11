# Autonomous Development Queue

Working document, not product documentation. Rewritten as it goes stale.
Priority order: P0 correctness > P1 core fun/temporal depth > P2 readability/
causality > P3 visual/animation > P4 missing mechanics > P5 level content >
P6 campaign structure > P7 UX/audio/haptics/a11y > P8 performance > P9 mobile
production readiness.

## NOW
- Level Select card redesign: real, confirmed gap (not yet fixed). Cards
  are plain uniform rounded-rect outlines for all 26 levels — completed/
  current/locked states barely differ (only the current level gets a
  colored border; completed vs. locked look identical). This is exactly
  the "generic rounded-rectangle SaaS card" pattern the brief warns
  against. Screenshot: dev_tools/screenshots/ui_level_select3.png (via
  the new dev_tools/screenshot_ui_capture.gd harness — see below). Needs
  real design thought (state via fill/notch/outline-weight, not just a
  border color swap) rather than a rushed half-fix — deliberately left
  for a dedicated pass rather than done hastily this cycle.

## RESOLVED THIS PASS (cont'd 2)
- Door V5 multi-condition stress case (3 AND conditions, v3_l23):
  confirmed clean via screenshot — 3 pips, 3 converging CausalLinks, no
  overlap/clutter. No fix needed.
- CausalLink: confirmed rendering correctly for Sync/Anchor/Inverter
  sources across v5_sync1/ea4/si3/sync4/si4/door-stress screenshots.
- Built `dev_tools/screenshot_ui_capture.gd`: a second dev-only capture
  harness (alongside `screenshot_capture.gd`) specifically for
  controller-driven UI screens that do nothing when bare-instantiated
  (they wait for an external show_progress()/populate() call — Home/
  Settings/Pause are self-contained and don't need this, but Level
  Select does). Seeds a real CampaignProgress before capturing. This
  unblocks UI screenshot verification going forward — no more "can't
  screenshot this, it needs live data" gaps for controller-fed screens.

## RESOLVED THIS PASS (no longer NOW/NEXT)
- Sensor V5.1 idle-state readability: confirmed adequate via screenshot
  (two-post threshold, dashed delay-charge circle at rest).
- Echo Anchor actor_filter question: confirmed N/A by design — it
  activates on a committed recording's *end position*, not a live actor
  crossing it, so there's no live-actor-filter concept to apply. Its idle
  cavity bracket + resolved faceted-contour fill already speak the
  ActorMark visual language without using the ActorMark class directly
  (bespoke shape needed for the resolve-progress animation).
- Hazard family (TimedLaser/MovingLaser/RotatingHazard) visual coherence:
  RE-VERIFIED via real screenshots this pass, not just code review —
  see dev_tools/screenshots/hazard_*.png. All three share the coral hazard
  hue, a "faint reference of the danger zone" element when not immediately
  lethal (TimedLaser's thin SAFE line, MovingLaser's travel trail,
  RotatingHazard's sweep-hint ring), and a solid/bold danger geometry when
  actually lethal (bar / beam circle / arm). TimedLaser's SAFE->ACTIVE
  transition confirmed across a loop boundary. This family does NOT need
  redesign — the "largest remaining V5 visual gap" framing in earlier
  STATUS.md entries was based on not having re-screenshotted it; now
  re-screenshotted and it holds up.
- Sync candidate pool: 4 levels now (intro, asymmetric routes, OneWay
  route-commitment, Window-gated approach) — v5_sync1-4.
- Echo Anchor pool: 5 levels now (v5_ea1-5), including OneWay
  route-commitment (ea5).
- Signal Inverter pool: 4 levels now (v5_si1-4), including Window-gated
  corridor (si4).
- V5 candidate pool total: 12 levels (was 9 at start of this pass).

## RESOLVED THIS PASS (cont'd)
- CyclingWall re-verified via screenshot: two solid wood-tone panels
  sliding apart (matches Door's motion language, distinct hazard-vs-
  architecture color), faint open-state outline. No redesign needed.
- MovingObstacle re-verified via screenshot: ink-colored solid block +
  matching-width faint trail — reads as neutral world geometry, not a
  hazard. No redesign needed. (Echo-crossing-it capture still not done —
  needs a scripted movement driver, see NEXT.)
- Home screen primary button: gave the "Continue"/"Start" button one
  square-cut corner (bottom-left, corner_radius 2 vs 16 elsewhere)
  instead of uniform rounding — a small, real, screenshot-verified nod to
  the Player token's own asymmetric faceted silhouette, addressing the
  brief's "avoid generic rounded-rectangle SaaS buttons" note. See
  ui/home.gd `_style_primary_button()`.

## NEXT
- Level Select / Pause / Settings / CampaignComplete: NOT yet re-screenshotted
  this pass — home.tscn screenshotted cleanly standalone, but
  level_select.tscn rendered blank when instantiated standalone (it
  likely needs populate() called by campaign_controller.gd, not just bare
  instantiation) — screenshotting it meaningfully needs either a small
  dev harness that feeds it real CampaignProgress data, or capturing
  through the real navigation flow instead of a bare scene load.
- Core 13-frame storyboard: still blocked on not having a scripted
  movement driver.

## LATER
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
