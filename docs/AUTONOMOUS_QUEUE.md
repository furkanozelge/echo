# Autonomous Development Queue

Working document, not product documentation. Rewritten as it goes stale.
Priority order: P0 correctness > P1 core fun/temporal depth > P2 readability/
causality > P3 visual/animation > P4 missing mechanics > P5 level content >
P6 campaign structure > P7 UX/audio/haptics/a11y > P8 performance > P9 mobile
production readiness.

## NOW
(empty — see NEXT)

## NEXT
- Extend the scripted driver's route to a true ~13-beat sequence
  matching the brief's exact wording, ideally on a level with an
  Echo-ONLY interaction (not the ANY-actor Plate l4 uses) so "Echo
  reaches an Echo-specific interaction / interaction accepts Echo" is
  literally true, not just close. The current 7-beat run already proves
  the tool and the core fantasy end-to-end (see commit 887ceb8) — this
  is refinement, not a blocker anymore.
- Echo-crossing-MovingObstacle capture: now achievable with the driver
  (adapt the route to a MovingObstacle level instead of l4).
- World material language doc (STATIC/CONDITION/TIME-CONTROLLED/etc.).
- Router+Sync or Router+OneWay: a third router level if a genuinely new
  thought turns up (router1=live-held Plate, router2=delayed Sensor —
  don't force a third variant just to hit a number).

## RESOLVED THIS PASS (cont'd 5)
- Temporal Router generalized to wrap a Sensor source, not just a Plate
  (v5_router2_sensor_source, 14th V5 level) — see git log 6f2f806.
- Scripted gameplay driver built and verified for real (not just "runs
  without error" — actually read the output frames): drives real touch
  input through a full loop boundary on l4_first_cooperation, captured
  7 real story beats culminating in genuine level completion. This was
  the single largest remaining blocker (deferred across multiple prior
  sessions) for the mandatory core storyboard and any Echo-crossing-
  hazard capture. See commit 887ceb8,
  dev_tools/scripted_playthrough_capture.gd.

## LATER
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

## CORRECTED FINDING (important — read before touching Level Select again)
Level Select's card states were earlier reported as a real gap ("plain
uniform rounded-rect outlines, no completed/current/locked distinction").
That was WRONG — caused by feeding `screenshot_ui_capture.gd` a fake
CampaignProgress with placeholder ids ("l1".."l4") that don't match
CampaignRegistryFinal's real ids ("v2_l1", "v3_l1", ...), so every card
except the very first evaluated as locked regardless of actual state.
Re-verified with correct ids
(dev_tools/screenshots/ui_level_select_fixed.png): the design already
has three clearly distinct states — completed (SUCCESS-green fill +
border), current/unlocked (PLAYER-indigo border), locked (faint muted
outline, dimmed number). No redesign needed. Lesson: when a dev
screenshot harness needs seeded data, verify the seed data matches the
real system's id format before trusting what the screenshot shows.

## DONE THIS CONTINUOUS-MODE SESSION (summary; see git log for detail)
- V5 candidate pool: 9 -> 13 levels (v5_sync4, v5_si4, v5_ea5,
  v5_router1 — each a genuinely distinct temporal thought).
- Hazard family (TimedLaser/MovingLaser/RotatingHazard), CyclingWall,
  MovingObstacle, Door 3-condition stress case, CausalLink for
  Sync/Anchor/Inverter/Router: all re-verified via real screenshots
  (not just code review) — all held up, no redesign needed.
- Home screen primary button: faceted corner nod to the Player token.
- New dev tool: `dev_tools/screenshot_ui_capture.gd` for
  controller-fed UI screens.
- Temporal Router: re-evaluated from REJECT-for-now to accepted, then
  fully implemented (gameplay + visual + audio + haptics + reset +
  6 tests + 1 level) — see docs/BACKLOG.md.
- Two real bugs found and fixed: `_add_causal_link` assumed a single
  generic `activated` signal (now takes an optional signal-name
  param); a GDScript lambda-capture-by-value gotcha that silently
  broke two of the router's own first-draft tests (documented in
  tests/test_temporal_router.gd for future reference).
- Real bug found and fixed: Pause overlay's secondary buttons were
  nearly illegible (TEXT_MUTED against an unstyled default-gray panel).
- `LevelDivider.gap_center_x_offset` (additive, default 0.0).
- CampaignComplete screen re-verified clean via screenshot.
- Level Select "gap" finding retracted after fixing bad test fixture
  data — design was already correct.
- Full suite: 238/238 clean as of commit 090f195.
