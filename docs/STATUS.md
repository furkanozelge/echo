# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**Campaign curation complete.** The 38-level Campaign v2 + v3 prototype pool has been curated
into a 26-level candidate final campaign. `main.tscn` now boots into `CampaignRegistryFinal`
(`levels/campaign_registry_final.gd`) instead of Campaign v2. Nothing was deleted — v1, v2, and
the full v3 pool remain intact and dev-reachable (F7 Prototype Select, F8 Mechanic Lab).

## This Session
- **26 levels selected, 6 chapters** (THE ECHO / CHANGING THE WORLD / TIMING / ROUTES / THE WORLD
  MOVES / MANY SELVES) from the 38-candidate pool, reusing existing already-tested scene files by
  selection and reorder — no new level geometry authored.
- **Mechanic roles assigned**: CORE (Plate/Toggle/Door/Exit/actor filter), SECONDARY (Window/
  Sensor/One-Way/static laser), ADVANCED (sequence/OR/MovingLaser/RotatingHazard/CyclingWall/
  MovingObstacle — each capped at exactly ONE main-campaign showing), MASTERY-ONLY (manual
  commit/undo/par/no-death/personal best), EXPERIMENTAL (kept fully out: persistent state,
  Anomalous Echo, Daily Challenge, procedural).
- **12 levels moved to an optional/advanced bucket** (not cut — still playable via Prototype
  Select), each with a specific written reason (redundant geometry, redundant thought, or simply
  not essential-path).
- **Spatial repetition caught and reduced**: the "notch pocket" archetype was reused 4× across
  the full pool; the final campaign keeps exactly 2 of those 4 (different mechanics each).
- **`CampaignProgress`/`ui/level_select.gd` rewired** from `CampaignRegistryV2` to
  `CampaignRegistryFinal` — safe via the registry's existing unknown-id sanitization, no bespoke
  migration code needed.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **177/177 pass**, unchanged count (this
  pass was selection/reorder/wiring, not new gameplay contracts — the existing campaign-controller
  integration test now exercises the real level1->completion->level2 transition through the new
  registry and passed).
- Real (non-headless) screenshot of `main.tscn` booting into Level Select: shows all 26 levels,
  only level 1 unlocked, no stderr.

## Current Blockers
None technical. As flagged in `docs/CAMPAIGN.md`, three specific levels/areas are marked for a
human second look before a second cut pass: `v3_l17` (weakest thought in the main campaign),
`v3_l12` (routing capstone density), and Chapter 4's overall size (5 levels).

## Human Validation Pending
- [H] **Play the 26-level candidate campaign start to finish** — this is the actual test of
  whether curation worked; nothing here has been played by a human yet.
- [H] Visual approval, M1 phone feel — unchanged, still open.
- [H] Does the optional/advanced bucket contain anything that should actually be promoted back in?

## Next Recommended Step
Play `CampaignRegistryFinal` L1 -> L26 as one continuous experience. Specifically judge: does L4
still land as the first aha, does the Chapter 3 Sensor pair (L9-10) read as sensible delayed
timing or confusing, does the Chapter 4 Routes capstone (L15) feel dense or rich, and does L26
(the final capstone) feel like a satisfying close. Only after that should a second cut pass or
visual redesign begin.

## Notes
- `CampaignRegistryFinal.ORDER`/`SCENES` reuse the ORIGINAL v2_*/v3_* level ids and scene paths
  directly — no renamed files, no duplicated content.
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- A `Control` needs a `Control`/`CanvasLayer` ancestor to size itself against the viewport.
- Local git repo; not pushed anywhere (per instructions).
