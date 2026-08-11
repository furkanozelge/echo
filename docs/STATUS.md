# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**Product reboot in progress.** Human verdict on Campaign v1 (L1-L20): boring, repetitive, weak
visuals, "twenty levels amplified repetition instead of proving depth." This session built
Campaign v2: two new mechanics, a bolder visual direction (V3), and a fresh 12-level campaign
that is now the live default (`main.tscn` boots into it). Campaign v1 stays intact for reference/
regression, no longer player-facing. See `docs/CAMPAIGN.md` for the full write-up.

## This Session
- **Two new mechanics**: `ToggleSwitch` (LATCH — flips once, stays flipped until loop reset;
  new decision: ORDER, and "a brief touch is enough") and `TimedWindowGate` (PULSE — a pad opens
  a gate for a fixed tick window then auto-closes; new decision: OPPORTUNITY WINDOW). Both plug
  into the existing M7 data pipeline (`LevelToggleDef`/`LevelWindowDef`, `DataLevelRunner`
  extended, `LevelRunner.register_hazard()` generalized to any tick-driven node).
- **Campaign v2**: 12 levels (`CampaignRegistryV2`, ids `v2_l1`-`v2_l12`, deliberately
  non-colliding with v1's ids), each with one central thought — see `docs/CAMPAIGN.md` for the
  full list and the v1 autopsy (5 concepts kept, 13 of 20 levels cut as redundant variations).
- **Visual direction V3**: bold ink boundary walls (was low-contrast muted stone) against a
  brighter warm near-white surface, a restrained cobalt accent for the Toggle/Window family
  (distinct from Plate/Door's amber), and a small speed-based squash/stretch on the Player for
  kinetic motion feel — all presentation-only, no gameplay-truth changes.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **155/155 pass** (was 139 before this
  session's mechanic/campaign-v2 additions).
- Campaign-boot smoke clean. Real (non-headless) screenshots of Level Select and six
  representative v2 levels (cooperation, latch, window, hazard, roles, capstone) all show correct
  distinct content — new mechanics render with clearly different silhouettes from Plate/Door.

## Current Blockers
None technical. The real blocker is human product validation — see below.

## Human Validation Pending
- [H] **Is Campaign v2 actually more fun/varied?** — the entire point of this reboot; only a real
  playthrough can answer it.
- [H] Visual direction V3 approval — still not signed off.
- [H] M1 real-phone feel; M4/first-level comprehension; structured playtesting — all unchanged,
  still open.

## Next Recommended Step
Play Campaign v2 start to finish (v2_l1 → v2_l12) and judge it against the reboot's own bar:
does it feel like a puzzle game with escalating ideas, not a tech demo? See the AFK report for
specific risk areas to watch (remaining mechanic/geometry repetition, L12's density).

## Notes
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd` / `hazards/timed_window_gate.gd`: always `set_deferred("disabled", ...)`,
  never set synchronously from a signal-callback chain.
- A `Control` needs a `Control` or `CanvasLayer` ancestor to size itself against the viewport —
  never parent a full-rect UI `Control` directly under a `Node2D`/`Node3D`.
- Local git repo; not pushed anywhere (per instructions).
