# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**V5.1 pass complete.** Not approved. Extends the V5 main pass: a
reusable ActorMark component, Sensor redesign, a fully-implemented Sync
Node (third new V5 mechanic), and the candidate level pool grown 5→9.
Explicitly NOT re-triaged into "one visual system + Sync Node" per this
session's own instruction — see DESIGN.md's V5.1 section for the full
breakdown including what was NOT done (still large: hazard
family/CyclingWall/MovingObstacle, UI V5 pass, storyboard capture,
difficulty pass on the 26-level campaign).

## This Session (V5.1)
- **ActorMark** (`presentation/actor_mark.gd`): reusable PLAYER_ONLY /
  ECHO_ONLY / ANY motif, single source of truth for actor-restricted
  triggers. Applied to Plate (refactor) and the new Sensor redesign.
  Not yet applied to Toggle (has no actor_filter by design) or Echo
  Anchor (no actor_filter exposed — worth confirming that's deliberate).
- **Sensor V5.1 redesign**: X-in-circle replaced with a two-post
  threshold + collapsing crossing-line, plus a delay-charge arc that
  fills as `delay_ticks` elapses — makes the "crossing event with a
  delay" rule readable instead of looking like a button.
- **Sync Node** (`interactions/sync_node.gd`): third new V5 mechanic,
  fully implemented (deterministic tick-window gameplay, two-half
  Player/Echo visual via ActorMark, audio (`sync_partial`/`sync_success`/
  `sync_release`), haptic on success only, reset, 7 unit tests, 3
  prototype levels). Player arrives via `body_entered`, Echo via
  `area_entered` — same structural split used everywhere else for actor
  distinctness, so there's no way to fake which actor triggered it.
- Candidate pool grown 5→9: `v5_sync1/2/3`, `v5_ea4`
  (Anchor+Window sequencing), `v5_si3` (Inverter+Sensor chaining), each
  with a one-sentence design thought in its commit message.
- Real screenshots confirm Sync/Anchor/Sensor/Inverter all render
  correctly (`dev_tools/screenshots/v5_sync1.png`, `v5_ea4.png`,
  `v5_si3.png`) — no invisible/z-index regressions.

## Deliberately NOT done this session
CausalLink was not further generalized. OneWay/hazard-family
(TimedLaser/MovingLaser/RotatingHazard)/CyclingWall/MovingObstacle were
not touched. World material language not written as a doc. Door
condition animation, Signal Inverter/Echo Anchor presentation reviews
not done. Temporal Router (4th mechanic) not evaluated. Difficulty
metadata only populated for the 9 V5 levels, not the 26-level campaign.
No campaign-extension proposal doc written. No scripted-gameplay driver
built — `screenshot_capture.gd` only captures static initial state, not
a scripted multi-frame sequence, so the mandatory 13-frame storyboard
and interaction-frame triplets were NOT captured this pass. UI V5 pass
(Home/LevelSelect/Pause/Settings/CampaignComplete) not touched.
Accessibility re-audit, Reduced Motion V5.1 classification, responsive
regression, performance audit not done. Mechanic Lab/Prototype Select
reorganization not done beyond the registry entries needed to reach the
new levels. Stress test scene (3 Echo + multi-CausalLink + Sync +
dynamic object) not built.

## Last Verified
- `godot --headless --path . --import --quit`: clean, SyncNode/ActorMark/
  LevelSyncNodeDef/all 9 V5 scenes registered.
- `godot --headless --path . --script tests/run_tests.gd`: **232/232
  pass** (was 225; +7 Sync Node tests, +expanded V5 candidate coverage
  to 9 levels via `test_all_v5_levels_*`).
- Real (non-headless) screenshot capture of 3 new levels: all render
  correctly, confirmed by direct image inspection.

## Current Blockers
None technical.

## Human Validation Pending
- [H] Is Sync Node's rule (stand at the node together, within a tick
  window) learnable from the 3-level batch without text?
- [H] Does the Sensor redesign read as "a threshold you cross," not "a
  button you press," to a first-time player?
- [H] Do Echo Anchor and Signal Inverter (from the prior pass) hold up.
- [H] All prior V4/V4.1-4.3/V5/V5.1 gates — still open. No human
  playtest has happened yet across any V5 content.

## Continuous autonomous pass (same V5.1 session, after the checkpoint above)
V5 candidate pool grown 9->13 (v5_sync4, v5_si4, v5_ea5, v5_router1). Hazard
family, CyclingWall, MovingObstacle, Door 3-condition stress case, and
CausalLink for all new sources: all re-verified via real screenshots (not
code review) — confirmed coherent, no redesign needed. Home screen's
primary button given a faceted corner. Found (not yet fixed) a real gap:
Level Select's 26 cards are generic uniform rounded rects with almost no
completed/current/locked distinction. Built a second dev screenshot
harness (`screenshot_ui_capture.gd`) for controller-fed UI screens.
**Temporal Router (4th new mechanic) re-evaluated and fully implemented** —
not just paper-accepted: gameplay + visual (rail-switch, solid/faint arms)
+ audio + haptics + reset + 6 tests + 1 level. Two real bugs found and
fixed along the way (see docs/AUTONOMOUS_QUEUE.md and commit 6ee5a06 for
detail, including a documented GDScript lambda-capture gotcha). Full suite
238/238 clean as of 6ee5a06.

## Next Recommended Step
Level Select card redesign (confirmed real gap, deliberately not rushed)
or Pause/Settings/CampaignComplete re-verification are the next UI items.
A scripted movement driver (still not built) is the blocker for the
mandatory core storyboard and for Echo-crossing-MovingObstacle capture.
Human playtest of the 13 V5 levels via F7 remains the highest-value gate
whenever a human is available — but per this session's continuous-mode
instruction, development continues without waiting for it.

## Notes
- `presentation/palette.gd` / `presentation/visual_metrics.gd`: shared
  color/scale/timing tokens.
- `Button.flat = true` suppresses custom `stylebox_override`s — set
  `flat = false` for a visible custom background.
- Autoloads (only three): `AppSettings`, `GameAudio`, `GameHaptics`.
- Godot does NOT truncate extra signal arguments for an under-arity bound
  method/lambda — every connected callable must declare enough params.
- `dev_tools/screenshot_capture.gd`: real framebuffer capture, run
  WITHOUT `--headless`. Output in `dev_tools/screenshots/` (gitignored).
- V5 candidate levels/mechanics live alongside the stable 26-level
  `CampaignRegistryFinal` without touching it — reachable only via F7.
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo; not pushed anywhere (per instructions).
