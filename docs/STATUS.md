# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M5/M6/M7/M8 technically complete. This session: mobile-production hardening of the existing
L1-L20 campaign — no new levels, no new mechanic. Focus was "trust the app under real phone
conditions," not more content. M9+ not started.

## This Session
- **Save hardening**: `CampaignProgress` now sanitizes unknown level ids out of unlocked/
  completed (a level removed/renamed after a save was written) and recomputes `current` if it's
  no longer valid. Save version bumped 1→2; a v1 (or version-less legacy) save still loads and
  gets migrated through the same sanitize path — no field-shape change needed. Unsupported future
  versions still fall back to a fresh baseline rather than guessing.
- **App lifecycle**: the campaign controller pauses the whole `SceneTree` on
  focus-out/background and unpauses on focus-in/resume — `LoopClock`, Echo playback, hazard
  phase, and Plate/Door state all freeze via Godot's own process-mode pausing rather than custom
  per-system code. Documented as an invariant in `docs/TECH.md`.
- **Touch interruption**: `MovementInput` now clears its held-touch state on focus-out/pause/
  close-request, since the OS doesn't reliably deliver a touch-up event when the app backgrounds
  mid-drag — without this the Player would lurch on resume from stale touch data.
- **Navigation**: added a small "Levels" HUD button (mirrors "Restart") so a player can return to
  level select mid-level without finishing it — previously the only way back to select was
  finishing the entire campaign. Both buttons resized to a real touch target (100x44).
- **Level select** is now wrapped in a safe-area-aware `ScrollContainer` instead of assuming all
  20 buttons fit statically — robust on shorter/taller devices.
- **Crash/error review**: representative levels (L1, L4, L8, L9, L10, L16, L18, L20) all boot and
  run clean, zero stderr.
- **Perf/memory**: added a repeated-retry + repeated-transition stress test — 15 retries plus a
  full level transition produce no accumulated Echo nodes and no growth in the campaign
  controller's child count. No hot-path per-frame allocations found on inspection.
- **Export readiness (Android/iOS)**: checked, not performed. No `export_presets.cfg` yet and no
  export templates installed on this machine (`~/Library/Application Support/Godot/
  export_templates` is empty); Xcode 26.1.1 is present but unused without templates. Android SDK
  (`ANDROID_HOME`) not set. Real export needs the user to install templates (and Android SDK/
  Xcode signing) — out of scope for autonomous work per instructions.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **138/138 pass** (was 133; +5 for
  save migration/sanitization + the repeated-retry/transition stress test).
- Campaign-boot smoke and representative-level smoke (8 levels) all clean, zero stderr. No stray
  save file left behind by any test.
- Real bug found and fixed: `JSON.parse_string()` always returns numbers as `float`, never `int`
  — an `is int` check on the save's `version` field was silently always false, so the "future
  unsupported version" fallback never actually triggered for a real file on disk (only in tests
  that set the Variant directly). Fixed to accept both numeric types.

## Current Blockers
None.

## Human Validation Pending
- [H] Visual direction approval — still explicitly "temporary working," not final.
- [H] M1 real-phone feel; M4 first-time comprehension; M5/M6/M8 real playtest and structured
  human testing — all still genuinely unchecked. This session made the build safe to actually
  run that testing on, but did not perform it.
- [H] Whether a third mechanic generation is warranted — unchanged, still open.

## Next Recommended Step
A real first iPhone playtest of the full L1-L20 campaign — see the AFK report for the exact
recommended procedure. Export tooling (templates/signing) needs to be set up on the user's side
first; nothing in this codebase blocks it.

## Notes
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd`: always `set_deferred("disabled", ...)`, never set synchronously from a
  signal-callback chain.
- Local git repo; not pushed anywhere (per instructions).
