# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**Product reboot, refinement pass complete.** Campaign v2 (12 levels, live default) shipped last
session but self-flagged its own biggest risk: five levels (L4/L5/L8/L10/L11) all reused the same
"rectangle + horizontal divider + off-center object" silhouette. This session fixed that, plus a
capstone density trim and a small Echo/completion feel pass. See `docs/CAMPAIGN.md` for the full
per-level archetype list.

## This Session
- **Spatial diversity fix**: L4/L5/L8/L10/L11 rebuilt to five genuinely different spatial
  archetypes (side pocket / open field+obstacle / crossroads twin-chamber / split-path detour /
  zigzag ledges) — same mechanic, same central idea per level, geometry only. Confirmed via real
  screenshots that all six changed levels (incl. L12) now have distinct silhouettes.
- **L12 capstone simplified**: dropped the trailing TimedLaser, kept Toggle+Window (two systems
  instead of three) — a density review judged three-at-once tested object-count tolerance more
  than understanding.
- **Echo materialize**: a brief motion-based pop+fade (~0.22s) plays every time an Echo appears
  on loop commit, instead of appearing inert — `echo_visual.gd`/`echo_playback.gd`.
- **Completion pacing**: `main.gd`'s `COMPLETION_PAUSE_SECONDS` 1.2s -> 0.7s, matching DESIGN.md's
  ~0.4-0.8s target.
- No new mechanics, no new levels, no mechanic removed from the grammar.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **155/155 pass**, unchanged count (this
  pass was geometry/feel-only, no new tests needed — no gameplay contract changed).
- Real (non-headless) screenshots of all six changed levels (`v2_l4/l5/l8/l10/l11/l12`) plus
  Level Select via the actual `main.tscn` entry point — all render correctly, no stderr, campaign
  boots clean into a fresh 12-level select grid.

## Current Blockers
None technical. The real blocker is human product validation — see below.

## Human Validation Pending
- [H] **Is Campaign v2 actually more fun/varied now?** — this session addressed the specific
  repetition complaint; only a real playthrough confirms it lands.
- [H] Visual direction V3 approval — still not signed off.
- [H] M1 real-phone feel; M4/first-level comprehension; structured playtesting — all unchanged,
  still open.

## Next Recommended Step
Play Campaign v2 start to finish (v2_l1 → v2_l12) with the redesigned levels and judge whether the
five previously-flagged levels now feel distinct in the moment, not just in screenshots.

## Notes
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd` / `hazards/timed_window_gate.gd`: always `set_deferred("disabled", ...)`,
  never set synchronously from a signal-callback chain.
- A `Control` needs a `Control` or `CanvasLayer` ancestor to size itself against the viewport —
  never parent a full-rect UI `Control` directly under a `Node2D`/`Node3D`.
- Local git repo; not pushed anywhere (per instructions).
