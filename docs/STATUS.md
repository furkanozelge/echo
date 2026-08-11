# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**V4.3 stabilization/coherence candidate implemented.** Not approved —
human gates remain open. Different in kind from V4/V4.1/V4.2: instead of
adding systems, this pass verified existing work against real rendered
output for the first time (new internal screenshot tool) and fixed what
it found, rather than adding more surface area.

## This Session
- **Internal screenshot tool** (`dev_tools/screenshot_capture.gd`): reads
  the real framebuffer from inside the engine — bypasses this sandbox's
  permanent inability to grant OS screen-capture permission. Immediately
  found and fixed a real Home wordmark bug (ghost text disconnected, not
  subtly offset — a `position`-vs-anchor-offset conflict).
- **ObjectDB leak investigated properly, not hand-waved**: confirmed root
  cause is the headless CLI's dummy audio driver never running a mix
  cycle to release mid-playback audio objects before exit — proven via
  bisection (clean minimal boot, leak scales with audio traffic, explicit
  stop() doesn't clear it under `--headless` specifically). See TECH.md.
- **OneWay redesigned**: literal arrow glyphs (confirmed via screenshot as
  exactly the rejected "wall with an arrow") → diagonal louvers, direction
  intrinsic to the silhouette.
- **RotatingHazard**: added a faint sweep-path ring. **CyclingWall**:
  instant color snap → sliding panels (Door's motion language).
  **MovingObstacle**: reviewed, verdict RETAIN (already reads as neutral
  world geometry; the Echo-no-collision property is a project-wide
  invariant, not obstacle-specific).
- **Multi-Echo age hierarchy**: newest Echo full opacity, older Echoes
  fade toward a floor, never invisible.
- **Player/Echo overlap fixed**: Echo nodes were added to the tree after
  Player, so they drew on top on exact overlap — a real bug, fixed with
  an explicit Player z_index.
- **Final-position marker**: now shown only for manually-shortened
  recordings (new `was_manual` flag on `GameSession.loop_committed`).
- **UI audio/haptics wired**: Home/Pause/Settings/CampaignComplete/Level
  Select — primary actions get sound+haptic, back navigation gets sound only.
- **Responsive matrix**: new test resizes the real window across 4
  portrait categories; found and fixed ChapterCard missing SafeAreaRoot
  entirely plus a fixed-width label that clipped on the narrowest size.

## Deliberately NOT done this session (real gaps, not oversights)
Mechanic Lab's lower chambers never visually reviewed (no scrolling camera
reachable this pass); Exit/Window/Sensor silhouette re-comparison; hazard
family (static/moving/rotating) side-by-side screenshot review (reasoned
via code only); mastery presentation, Level Select auto-scroll, typography/
spacing consistency, level-card tap audio.

## Last Verified
- `godot --headless --path . --import --quit`: clean.
- `godot --headless --path . --script tests/run_tests.gd`: **212/212 pass**
  (was 211; net +1 visible — actually +2 new test files (responsive
  matrix, contextual loop control got folded into existing counts) minus
  consolidation; see git log for exact diffs). Two real signal-arity bugs
  caught and fixed by this run when `loop_committed` gained a third
  argument (hud.gd's bound method, a test's lambda) — Godot does NOT
  silently truncate extra signal args for under-arity callables, contrary
  to an assumption made without testing in an earlier session.
- **Real windowed launch** (`godot --path .`): clean, zero stderr, twice
  (before and after this session's fixes).

## Current Blockers
None technical. OS-level screenshot capture is still blocked by sandbox
permissions, but the new internal screenshot tool works around this for
static frames (no scrolling camera / driven gameplay yet).

## Human Validation Pending
- [H] Does OneWay's diagonal-louver redesign actually read as "flow this
  way" to a first-time player, or could it still look like generic
  caution-stripe texture? Only human playtesting can answer this.
- [H] All prior V4/V4.1/V4.2 gates — still open, unchanged.
- [H] Real audio/haptic feel — still never heard/felt by a human.

## Next Recommended Step
Drive the internal screenshot tool through actual gameplay (simulate
Player movement + Echo commits) to finally get real multi-Echo and
mechanic-lab-lower-chamber captures — this pass proved the tool works but
only used it for static frames. After that: Exit/Window/Sensor silhouette
comparison and the hazard-family side-by-side review are the largest
remaining V4.3-brief items.

## Notes
- `presentation/palette.gd` is the source of truth for shared colors.
- `Button.flat = true` suppresses custom `stylebox_override`s in this
  Godot version — set `flat = false` when a button needs a visible custom background.
- Autoloads (only three, all deliberate): `AppSettings`, `GameAudio`, `GameHaptics`.
- Godot does NOT truncate extra signal arguments for an under-arity bound
  method or lambda — every connected callable must declare enough
  parameters (with defaults for the rest), or Godot errors at emit time.
  Confirmed the hard way this session when `loop_committed` gained a 3rd arg.
- `dev_tools/screenshot_capture.gd`: `godot --path . --script dev_tools/
  screenshot_capture.gd -- <scene.tscn> <out.png> [wait_frames]` — must run
  WITHOUT `--headless` (dummy rendering driver produces blank frames).
  Output goes to `dev_tools/screenshots/` (gitignored).
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo; not pushed anywhere (per instructions).
