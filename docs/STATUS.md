# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**Breadth-first prototype expansion complete.** Explicit human instruction: stop polishing the
existing 12-level Campaign v2 and build out the full gameplay possibility space first. Campaign
v2 is untouched and remains the live default (`main.tscn`). All new work lives in a separate,
clearly non-shipping prototype pool (`CampaignRegistryV3`, 12 levels) plus a Mechanic Lab, both
dev-only. See `docs/CAMPAIGN.md` for the full v3 level list and `docs/BACKLOG.md` for
accepted/rejected/deferred verdicts on every idea considered.

## This Session
- **Six new gameplay primitives**: Sensor Gate (EVENT TIME — delayed reaction), One-Way Gate
  (ROUTE COMMITMENT, native Godot one-way collision), Moving Laser (POSITION+TIME sweep),
  sequence/order (`LevelToggleDef.requires_before`), OR-gate door logic (`door_logic`), manual
  loop commit + undo last Echo (both HUD buttons, reusing existing `GameSession` state machine).
- **Mastery tracking**: optional Echo par + no-death indicator, shown on the completion panel,
  never gates progression.
- **Mechanic Lab** (F8) and **Prototype Select** (F7): dev-only, unlock/save-free navigation.
- **Rejected at the design stage, not built**: moving platforms and pushable boxes — both would
  let an Echo's recorded trajectory visibly contradict current world state, breaking "past me
  repeats what I saw." Documented in `docs/BACKLOG.md` rather than silently dropped.
- **Deferred, not rejected**: route/timeline preview, moving/rotating obstacles, persistent
  non-physics state, personal bests, level-specific challenges — no architecture blocker, just no
  demonstrated need yet or out of this session's scope.

## Last Verified
- `godot --headless --path . --import --quit`: clean (registers all new `class_name` scripts).
- `godot --headless --path . --script tests/run_tests.gd`: **163/163 pass** (was 155; +8 for the
  new mechanics — a real-physics one-way-collision test mirroring `test_door_physics.gd`, plus
  focused `GameSession` tests for manual commit/undo/death-tracking).
- Real (non-headless) screenshots of the Mechanic Lab and two v3 levels (`v3_l4`, `v3_l12`) via
  their actual scene entry points — all mechanics render correctly (arrows, markers, HUD buttons
  visible/hidden as expected), no stderr.

## Current Blockers
None technical. The prototype pool has NOT been played end-to-end by a human — treat every v3
level's exact solvability/timing as unverified, not just unpolished (see Notes).

## Human Validation Pending
- [H] Campaign v2 fun/variety, visual approval, M1 phone feel — all unchanged, still open.
- [H] **New**: does any of the v3 prototype pool suggest a mechanic worth promoting into a future
  curated campaign? This session built breadth, not judged it.

## Next Recommended Step
Campaign curation session: play v2 AND the v3 prototype pool, decide what (if anything) from v3
graduates, cut/merge/reorder, then a difficulty and visual pass. Do not start another breadth
expansion pass — the toolbox is now wide; the next job is judging it, per the session brief.

## Notes
- v3 levels were authored fast, generous-timing-first (per explicit instruction to prioritize
  breadth over polish) — several were NOT hand-verified solvable step-by-step; treat exact tick/
  pixel tuning as unverified until played.
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd` / hazard gates: always `set_deferred("disabled", ...)`, never set
  synchronously from a signal-callback chain.
- `OneWayGate` rotates its `CollisionShape2D` (not the visible node) so local -Y matches the
  authored `passable_direction` — see TECH.md.
- A `Control` needs a `Control`/`CanvasLayer` ancestor to size itself against the viewport.
- Local git repo; not pushed anywhere (per instructions).
