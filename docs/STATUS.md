# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**V4.1 product shell candidate implemented.** Not approved — human visual/feel gates
remain open (see below). Adds the game-shell pieces V4's report flagged as gaps:
Home screen, manual Pause (composes safely with OS-lifecycle background pause),
Settings (Sound/Haptics/Reduced Motion, own save file), Reduced Motion actually
wired into presentation code, and a HUD hierarchy cleanup (Restart/Levels moved
into Pause; End Loop/Undo/Pause redesigned as circular icon controls).

## This Session
- **Home/Pause/Settings built**: `ui/home.tscn`, `ui/pause_overlay.tscn`,
  `ui/settings_overlay.tscn` + scripts. Home is now the app's root screen
  (`main.gd._ready()` calls `_show_home()`, not `_show_select()`); Level Select
  gained a "‹ Home" link since it's no longer the root.
- **Settings persistence**: `core/settings.gd` (own `user://settings.json`,
  separate from `CampaignProgress`), exposed via new `AppSettings` autoload —
  the one deliberate exception to "avoid autoloads" (see DESIGN.md V4.1 section
  for the reasoning).
- **Pause ownership split**: `main.gd` combines `_manual_paused` and
  `_app_backgrounded` via `_update_pause()`; neither can leave the game stuck
  paused or silently auto-resumed when they overlap. See TECH.md.
- **Reduced Motion wired in**: Player trail/squash-stretch, Echo materialize
  pop, Exit idle breathing, HUD completion scale-pop all check
  `AppSettings.settings.reduced_motion` — decorative motion only, never
  LoopClock/hazard/collision timing. Completion fade is kept either way (it's
  the real state signal, not decoration).
- **HUD hierarchy cleanup**: Restart/Levels removed from the permanent HUD
  (moved into Pause); End Loop/Undo/Pause redesigned as circular icon buttons
  (`ui/glyph_icon.gd`) instead of text buttons.
- **Real bug found running the live project**: `_notification()` can fire
  before the controller node is inside the tree (an early startup focus-out) —
  `get_tree()` was null, crashing on launch. Fixed with an `is_inside_tree()`
  guard in `_update_pause()`. Found by actually launching the real windowed
  build, not by the headless suite (which never caught it).

## Deliberately NOT done this session (real gaps, not oversights)
Audio architecture/event families, haptic hierarchy wiring (`haptics_enabled` is
persisted but nothing calls `Input.vibrate_handheld()` yet), formal accessibility/
contrast audit, per-mechanic V4.1 visual-verb redesign (Plate/Toggle/Sensor/
Window/One-Way/hazards), chapter-transition presentation, campaign-completion end
state, mastery UI placement, multi-device responsive matrix testing, contextual
End Loop visibility tied to mechanic metadata.

## Last Verified
- `godot --headless --path . --import --quit`: clean (registers `Settings`).
- `godot --headless --path . --script tests/run_tests.gd`: **196/196 pass** (was
  178; +18 new tests for Home routing, Pause overlay, Settings persistence/
  overlay, pause ownership composition, Reduced Motion).
- **Real windowed launch** (`godot --path .`, no `--headless`): found and fixed
  the startup crash above; second launch ran clean with zero stderr for the
  full run. Screenshot verification of the live window was attempted but
  blocked — this sandbox has no Accessibility/window-capture permission
  (`screencapture` only captured the desktop wallpaper, not the Godot window;
  AppleScript UI scripting was refused). Visual correctness of Home/Pause/
  Settings is therefore verified by clean runtime + code review only this
  pass, not by an actual screenshot — a real gap, flagged rather than faked.

## Current Blockers
None technical. Real-device/human screenshot verification of this pass's new
screens (Home/Pause/Settings) is blocked by sandbox permissions, not by the code.

## Human Validation Pending
- [H] Does the product shell (Home → Continue → Pause → Settings) actually feel
  like a coherent mobile game, not a prototype with menus bolted on?
- [H] All V4 gates (visual approval, real-device feel) — still open, unchanged.
- [H] Reduced Motion, Pause composing with backgrounding, Settings persistence
  across a real relaunch — logic-verified via tests, not yet human-played.

## Next Recommended Step
Launch the real game and click through Home → Continue → play a level → Pause →
Settings → Resume → Levels, on an actual device if possible (this pass's sandbox
couldn't screenshot the desktop build). Then: audio architecture (Phase 8-10 of
the V4.1 brief) is the next unbuilt gap, followed by per-mechanic visual-verb
review and haptic wiring.

## Notes
- `presentation/palette.gd` is the source of truth for shared colors.
- `Button.flat = true` suppresses custom `stylebox_override`s in this Godot
  version — set `flat = false` when a button needs a visible custom background.
- `AppSettings` (autoload, `core/app_settings.gd`) is the only autoload in the
  project — reduced_motion/sound/haptics only, never campaign/save state.
- This sandbox cannot grant macOS Accessibility/Screen Recording permission
  interactively, so live-window screenshots aren't obtainable here even though
  `godot --path .` itself runs fine — a real (environment) gap for future
  visual-verification passes, not a code issue.
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- Local git repo; not pushed anywhere (per instructions).
