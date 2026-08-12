# Autonomous Development Queue

Working document, not product documentation. Rewritten as it goes stale.
Priority order: P0 correctness > P1 core fun/temporal depth > P2 readability/
causality > P3 visual/animation > P4 missing mechanics > P5 level content >
P6 campaign structure > P7 UX/audio/haptics/a11y > P8 performance > P9 mobile
production readiness.

## NOW
(empty — see NEXT)

## NEXT
(empty — see STATE below. Every remaining ROADMAP.md item in the current
milestone is explicitly [H] human-validation-gated; AUTONOMOUS_QUEUE has
no further safe-to-pick-up item that isn't gated on the same thing.)

## STATE: feature/content saturation reached for this pass (not a failure)
Everything technically buildable without a human decision has been built,
tested, and documented this continuous-mode session. What's left:
- `docs/ROADMAP.md`'s current milestone: "second cut/review pass" (needs
  a human to actually play `v3_l17`/`v3_l12`/Chapter 4) and
  "[H] fun / visual approval / real-device feel" — both explicitly
  human-only gates, unchanged from before this session.
- V5 Chapter 7 promotion ("NEW SIGNALS", working title — see
  docs/CAMPAIGN.md's curation recommendation): blocked on human playtest
  of V5 rule-learnability, which is itself blocked behind validating the
  existing 26-level campaign first. Not autonomous work.
- Router+Sync or Router+OneWay third level: explicitly only if a
  genuinely new central thought turns up — forcing one to fill the queue
  would violate the same standard applied to every other mechanic.
- l10 storyboard capture's Door-open beat: abandoned after two tolerance
  passes per explicit user direction — dev-tool-specific, not gameplay
  (see l16's real physics test, which proves the underlying mechanic
  sound). Not worth further time.

If resuming, the highest-value next action is a human playtest pass
(fun, comprehension, real-device feel, the second cut/review pass) —
nothing currently queued can be faked past that gate. New autonomous
work should wait for either that playtest's findings or a genuinely new
task from the user.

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
  locked distinction" — WRONG, caused by a bad test fixture. Re-verified
  correct: three clearly distinct states already exist. No redesign
  needed.
- CausalLink pulse color: DESIGN.md's first draft claimed the pulse uses
  the source's own family color — checked causal_link.gd directly before
  committing and found it's actually a fixed amber. Fixed before commit.

## GDSCRIPT GOTCHAS FOUND THIS SESSION (real, non-obvious, worth remembering)
- Lambdas capture local PRIMITIVES (bool/int) by value, not reference —
  reassigning a captured bool inside a lambda never propagates out.
  Arrays/Dictionaries work because they're reference types. See
  tests/test_temporal_router.gd's comment.
- A typed local variable (or `is ClassName` check) referencing a global
  class that itself references an autoload (e.g. PressurePlate/Door,
  which call GameAudio) forces Godot to eagerly compile that class at
  the REFERENCING script's own parse time — fatal if that script is
  itself a `--script` entry point run before autoloads are registered.
  Fix: compare `node.get_script().resource_path` instead of using typed
  vars/`is` for those specific classes in standalone dev scripts. See
  dev_tools/scripted_playthrough_capture.gd's comment.

## DONE THIS SESSION (most recent, see git log 29c0df1..HEAD)
- l10 scripted-driver Door-open beat: tried a second tolerance pass
  (plate.radius*0.6 -> 0.3), still not confirmed opening. Per explicit
  user direction, stopped chasing pixel precision in the dev tool.
- Instead of continuing to guess at the tool, wrote the real question:
  added tests/test_level_definitions.gd's
  test_l16_echo_only_plate_opens_door_via_real_echo_overlap — a genuine
  physics-driven test (Player holds the plate position for a full
  recorded loop, loop auto-commits, Echo replays, Door checked for
  real) against l16, a SHIPPED campaign level whose whole puzzle is an
  ECHO_ONLY plate. It passes. Production ECHO_ONLY-plate physics is
  proven sound; the l10 tool's stall is tool-specific, not a gameplay
  bug. Real coverage gained either way.
- Difficulty metadata pass on all 26 CampaignRegistryFinal levels
  (reasoning_difficulty/execution_difficulty/temporal_depth), matching
  the rubric the 14-level V5 batch already used. See commit 7249dcc for
  the full per-level rationale (latch-vs-plate distinction, echo_par as
  a temporal_depth signal, v3_l22/v3_l24 as the two genuine 2-Echo
  levels).
- 241/241 tests clean throughout.

## DONE THIS CONTINUOUS-MODE SESSION (summary; see git log 090f195..29c0df1 for detail)
- V5 candidate pool: 9 -> 14 levels (v5_sync4, v5_si4, v5_ea5,
  v5_router1, v5_router2 — each a genuinely distinct temporal thought).
- Temporal Router: re-evaluated from REJECT-for-now to accepted, then
  fully implemented — gameplay + visual (rail-switch) + audio + haptics
  + reset + tests, generalized to wrap either a Plate (live-held) or a
  Sensor (event-time delayed) source. See docs/BACKLOG.md.
- Real bugs found and fixed: `_add_causal_link` assumed a single generic
  `activated` signal (now takes an optional signal-name param); a
  GDScript lambda-capture-by-value gotcha that silently broke two
  first-draft tests; Pause overlay's secondary buttons were nearly
  illegible against an unstyled default-gray panel (fixed with an
  explicit Palette.SURFACE stylebox); a MovementInput._active stall
  traced to a one-time `_notification()` call, fixed with a recovery
  re-press; a class-eager-compile gotcha in dev scripts.
- Hazard family, CyclingWall, MovingObstacle, Door 3-condition stress
  case, CausalLink for every new source, CampaignComplete: all
  re-verified via real screenshots (not code review) — held up, no
  redesign needed.
- Built the scripted gameplay driver (dev_tools/scripted_playthrough_
  capture.gd) — resolves the storyboard blocker deferred across
  multiple prior sessions. Verified end-to-end on l4_first_cooperation:
  7 real story beats, genuine level completion. Second route (l10,
  Echo-only Plate) mostly working, final door-open confirmation pending.
- Formalized the World Material Language in DESIGN.md (grepped from
  real code, not invented; one factual claim self-caught and fixed
  before commit).
- `LevelDivider.gap_center_x_offset` (additive, default 0.0).
- Home screen primary button: faceted corner nod to the Player token.
- New dev tool: `dev_tools/screenshot_ui_capture.gd` for controller-fed
  UI screens.
- Full suite: 240/240 clean as of commit 29c0df1.
