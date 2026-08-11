# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**Breadth-first prototype expansion, pass 2, complete.** Explicit human follow-up instruction:
finish exploring the gameplay toolbox before campaign curation begins. Campaign v2 is untouched
and remains the live default (`main.tscn`). Every remaining backlog-relevant idea now has an
explicit verdict (accepted/rejected/deferred with reasoning) in `docs/BACKLOG.md` — nothing is
left as "didn't get to it."

## This Session
- **Three more hazards, all ACCEPTED**: RotatingHazard (angle+position+time), CyclingWall (space
  availability over time), MovingObstacle (solid, non-lethal). Re-evaluating the earlier Moving
  Platform/Pushable Box rejection surfaced that `EchoPlayback` has NO solid collision at all —
  making tick-pure moving/cycling solids provably safe for Echo trust, not just probably safe.
- **Mastery**: Personal Bests (fewest Echoes, own save file) + level-specific challenges
  (`challenge_max_echoes`/`challenge_no_death`), both informational, shown on HUD completion.
- **Timeline readability**: 5 candidates evaluated, 1 kept — a faint final-position marker per
  committed Echo (`timeline/echo_final_marker.gd`). The other 4 rejected with reasoning.
- **Two experiments, both resolved**: persistent-Toggle sandbox (PROTOTYPED AND REJECTED — even
  `full_restart()` doesn't clear it as implemented); Anomalous Echo dev sandbox (mechanism is
  free/ACCEPTED, real-campaign usage DEFERRED to a later pacing decision).
- **Daily/endless evaluated, not built**: `core/daily_challenge.gd` proves the architecture claim
  only; procedural generation judged not worth building (authored levels still superior).
- **14 more prototype levels** (v3_l13-v3_l26): rotating/closing-wall/moving-obstacle families,
  deeper Sensor/One-Way/Sequence/OR coverage, a 3-Echo readability test. Pool is now 38 candidate
  levels total (12 v2 + 26 v3).
- **Dev tooling**: Debug Timeline Inspector (F6, read-only), Prototype Select now groups by
  mechanic family (F7), Mechanic Lab expanded with the new hazards + a persistent-toggle pocket
  (F8), Anomalous Echo lab reachable only via F5 (deliberately excluded from Prototype Select).

## Last Verified
- `godot --headless --path . --import --quit`: clean (registers all new `class_name` scripts).
- `godot --headless --path . --script tests/run_tests.gd`: **177/177 pass** (was 163 at the start
  of this session; +14 — real-physics tests for the 3 new hazards, PersonalBests persistence,
  DailyChallenge determinism).
- Real (non-headless) screenshots of the expanded Mechanic Lab, two new v3 levels (`v3_l20`,
  `v3_l26`), and the Anomalous Echo sandbox via their actual scene entry points — all render
  correctly, no stderr.

## Current Blockers
None technical. As before, the v3 prototype pool (now 26 levels) has NOT been played end-to-end
by a human — exact solvability/timing for the new batch is equally unverified by design (breadth
over polish, per explicit instruction).

## Human Validation Pending
- [H] Campaign v2 fun/variety, visual approval, M1 phone feel — all unchanged, still open.
- [H] Does anything in the (now much larger) v3 pool suggest a mechanic worth promoting? This
  session built and verified the mechanism, not the fun.

## Next Recommended Step
**Campaign curation, finally**: play Campaign v2 AND the full v3/lab pool, decide what graduates,
cut/merge/reorder, then difficulty and visual passes. Do not start a third breadth expansion pass
— the toolbox is now genuinely broad (11 interaction/hazard primitives, manual commit, undo,
mastery, 38 candidate levels); the next job is judging it, per the session brief's own explicit
instruction.

## Notes
- `EchoPlayback` has NO solid collision at all (Area2D, monitoring only) — this is why
  tick-pure moving/cycling SOLID obstacles are safe for Echo trust; only a Player-affecting
  moving obstacle whose schedule ever varies between loops (never the case here) would be unsafe.
- `LevelToggleDef.persistent = true` skips ALL reset registration, including on full_restart —
  confirmed experimentally, this is exactly why the persistent-state experiment was rejected.
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- A `Control` needs a `Control`/`CanvasLayer` ancestor to size itself against the viewport.
- Local git repo; not pushed anywhere (per instructions).
