# Autonomous Development Queue

Working document, not product documentation. Rewritten as it goes stale.
Priority order: P0 correctness > P1 core fun/temporal depth > P2 readability/
causality > P3 visual/animation > P4 missing mechanics > P5 level content >
P6 campaign structure > P7 UX/audio/haptics/a11y > P8 performance > P9 mobile
production readiness.

## NOW
(empty — see NEXT)

## NEXT
- Fix the l10 scripted-driver route: still doesn't reach the Plate after
  3 tuning attempts, root cause not found (not just under-tuned timing —
  see the honest note in dev_tools/scripted_playthrough_capture.gd).
  Worth checking whether v3_l10's actual runtime spawn/arena coordinates
  differ from a plain read of the .tres before guessing pixel offsets
  again.
- Once l10 (or another Echo-only level) works: extend to the true
  ~13-beat core storyboard. The working l4 route (7 beats, commit
  887ceb8) already proves the tool and the core fantasy end-to-end —
  this is refinement, not a blocker.
- Echo-crossing-MovingObstacle capture: achievable with the driver now,
  not yet attempted.
- Router+Sync or Router+OneWay: a third router level only if a genuinely
  new thought turns up (router1=live-held Plate, router2=delayed Sensor
  — don't force a third variant just to hit a number).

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

## CORRECTED FINDINGS LOG (read before re-litigating these)
- Level Select card states: earlier reported as "no completed/current/
  locked distinction" — WRONG, caused by a bad test fixture (placeholder
  ids that don't match CampaignRegistryFinal's real ids). Re-verified
  correct: the design already has three clearly distinct states. No
  redesign needed.
- CausalLink pulse color: DESIGN.md's first draft claimed the pulse uses
  the source's own family color. Checked causal_link.gd directly before
  committing — it's actually a fixed amber regardless of source. Fixed
  before commit, not after.

## DONE THIS CONTINUOUS-MODE SESSION (summary; see git log 090f195..7a87c1f for detail)
- V5 candidate pool: 9 -> 14 levels (v5_sync4, v5_si4, v5_ea5,
  v5_router1, v5_router2 — each a genuinely distinct temporal thought).
- Temporal Router: re-evaluated from REJECT-for-now to accepted, then
  fully implemented — gameplay + visual (rail-switch) + audio + haptics
  + reset + tests, generalized to wrap either a Plate (live-held) or a
  Sensor (event-time delayed) source. See docs/BACKLOG.md.
- Real bugs found and fixed: `_add_causal_link` assumed a single generic
  `activated` signal (now takes an optional signal-name param); a
  GDScript lambda-capture-by-value gotcha that silently broke two
  first-draft tests (documented in tests/test_temporal_router.gd);
  Pause overlay's secondary buttons were nearly illegible against an
  unstyled default-gray panel (fixed with an explicit Palette.SURFACE
  stylebox).
- Hazard family, CyclingWall, MovingObstacle, Door 3-condition stress
  case, CausalLink for every new source, CampaignComplete: all
  re-verified via real screenshots (not code review) — held up, no
  redesign needed.
- Built the scripted gameplay driver (dev_tools/scripted_playthrough_
  capture.gd) — resolves the storyboard blocker deferred across
  multiple prior sessions. Verified end-to-end on l4_first_cooperation:
  7 real story beats, genuine level completion.
- Formalized the World Material Language in DESIGN.md (grepped from
  real code, not invented).
- `LevelDivider.gap_center_x_offset` (additive, default 0.0).
- Home screen primary button: faceted corner nod to the Player token.
- New dev tool: `dev_tools/screenshot_ui_capture.gd` for controller-fed
  UI screens.
- Full suite: 240/240 clean as of commit 3c26590 (docs commit 7a87c1f
  after that didn't touch gameplay code).
