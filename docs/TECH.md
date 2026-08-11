# ECHO LOOP — Godot Technical Architecture

## Baseline
- Godot 4.7.1-stable, standard build
- GDScript only
- 2D
- portrait-first
- iOS + Android
- Mobile renderer unless profiling gives a reason to change

Use the newest stable 4.7.x patch if available. Do not use dev/RC builds without approval.

## Technical Priorities
1. exact-feeling Echo playback;
2. responsive touch control;
3. instant reset/retry;
4. stable 60 FPS target on representative mid-range phones;
5. easy level iteration;
6. simple maintainable code.

## Core Decision: Record Resolved Trajectory
Do **not** recreate Echoes by replaying historical input through physics.

At each physics tick, record the Player's **resolved visible state**, minimally:
- tick index;
- `Vector2` global position.

Add direction/facing only if a real mechanic needs it.

Conceptual data:
```gdscript
class_name RecordedFrame
var tick: int
var position: Vector2
```

Each committed recording is immutable.

Echo playback directly applies the stored state for the current tick.

Reason:
> the product promise is “past me repeats what I saw,” not “the engine simulates physics the same way twice.”

## Time Model
Use Godot's fixed physics step as gameplay-authoritative time.

Initial target: **60 physics ticks/sec**.

Rules:
- authoritative loop time = integer tick;
- loop duration stored in ticks;
- recording happens once per physics tick;
- Echo playback indexes by tick;
- timing-critical hazards derive from loop tick/time;
- HUD derives from gameplay clock and never owns time;
- avoid Timer nodes/coroutines as the source of puzzle-critical timing when exact phase matters.

A 12 s loop at 60 Hz = 720 frames per recording, small enough for a handful of Echoes.

## Audio / Haptic Architecture (V4.2)
Two small autoloads — `GameAudio` (`core/game_audio.gd`) and `GameHaptics`
(`core/game_haptics.gd`) — alongside `AppSettings` as the project's only three
autoloads, all justified the same way: dozens of small interactable scripts
(`PressurePlate`, `Door`, `ToggleSwitch`, `TimedSensorGate`, `TimedWindowGate`,
`HUD`, `LevelRunner`) need to trigger causal feedback without owning
`AudioStreamPlayer`/vibration lifecycle themselves, and threading a reference
through every scene constructor would be worse coupling than one small global.

- `GameAudio.play(event: StringName, source: StringName = &"player")` — looks
  up `event` in a small Dictionary (frequency/duration/volume), respects
  `AppSettings.settings.sound_enabled`, scales volume down for `source ==
  &"echo"`, and dedups identical events fired within ~80ms (the multi-Echo
  cacophony case). Plays via `ToneGenerator` (`audio/tone_generator.gd`,
  pre-existing) through a 4-player round-robin pool it owns — gameplay nodes
  never touch `AudioStreamPlayer` directly.
- `GameHaptics.pulse(event: StringName, source: StringName = &"player")` —
  same event-table shape, mapped to one of four `Input.vibrate_handheld()`
  duration tiers. `source == &"echo"` is an unconditional early return before
  any other check: a replaying Echo must never buzz the device for something
  it already did once.
- Both autoloads read `AppSettings.settings` live (no caching), so toggling
  Sound/Haptics in `ui/settings_overlay.tscn` takes effect on the very next
  event, including mid-level.

### ObjectDB leak at exit (V4.3, investigated and explained)
A full headless test-suite run reports "N ObjectDB instances leaked at
exit" (always `AudioStreamWAV`/`AudioStreamPlaybackWAV` pairs). Bisected
properly rather than classified as benign:
- A minimal real boot→quit with zero audio triggered: **0 leaked objects**,
  confirmed clean, both before and after this investigation.
- `GameAudio.stop_all()` (called from `_exit_tree()` for real app quit, and
  explicitly by `tests/run_tests.gd` before `quit()`) stops every pooled
  `AudioStreamPlayer` — correct real-runtime hygiene regardless — but did
  **not** clear the remaining leaked pairs when run under `--headless`.
- Root cause: `--headless` uses a dummy audio driver with no live mix
  thread. `AudioStreamPlayer.stop()` flags playback to stop, but the
  `AudioStreamPlaybackWAV` object is only actually released on the next
  audio-thread mix callback — which never runs under the dummy driver
  before the process exits and ObjectDB's snapshot is taken. Confirmed by
  forcing `--audio-driver Dummy` explicitly under headless: same leak
  class persists regardless of the exact driver name, consistent with "no
  mix thread ever cycles."
- Conclusion: **explained, not a real gameplay-affecting leak.** It is an
  artifact of the headless CLI test environment's audio driver, not
  `GameAudio`'s own object lifecycle. The count scales with how much audio
  a given headless run triggers (grew from 6 to 14 between V4.2 and V4.3
  purely because V4.3 added more audio-triggering tests), which is
  additional evidence for this explanation, not a regression.

## Suggested Runtime Ownership

### `GameSession`
Owns:
- current level;
- committed recordings;
- loop index;
- current state;
- commit/retry/restart/complete transitions.

Avoid making it a giant manager.

### `LoopClock`
Owns:
- duration ticks;
- current tick;
- tick/reset/end logic.

### `TimelineRecorder`
Owns:
- preallocated current frame buffer;
- record/discard/commit.

### `PlayerController`
Suggested base: `CharacterBody2D`.
Owns:
- movement input;
- resolved movement;
- wall collision.

Keep movement kinematic/predictable. Avoid force-driven dynamic physics.

### `EchoPlayback`
Suggested base: `Area2D` or `Node2D` with trigger-only sensing as needed.
Owns:
- one committed recording;
- position/state for current tick;
- no AI;
- no solid collision.

### `TemporalActor`
A small typed identity/capability used by interactions:
- Player;
- Echo.

Do not scatter string/tag checks.

### `PressurePlate`
Suggested base: `Area2D`.
Owns compatible occupant tracking and active state.

### `Door`
Owns logical blocking + presentation. Receives a condition/state change; does not search the whole tree every frame.

### `Exit`
Detects current Player and requests level completion.

### `Hazard`
Deterministic behavior + Player hit request.

## Collision Layers
Create explicit named 2D physics layers early, e.g.:
1. World
2. PlayerBody
3. TemporalTrigger
4. Hazard
5. EchoSensor

Exact numbers may change; names/intent matter.

Contract:
- Player vs World: blocks;
- Player vs Hazard: retry;
- Player vs Echo: no solid collision;
- Echo vs Echo: no solid collision;
- Player/Echo vs TemporalTrigger: detectable as required.

Keep collider shapes simple.

## Reset Model
Avoid reloading the entire scene for each death/loop.

### Current-loop Retry
Preserve:
- committed recordings.

Reset:
- Player;
- loop clock;
- current recording;
- world baseline/resettable objects;
- all Echo playback to tick 0.

### Commit
- freeze current recording;
- append to session timeline;
- reset baseline;
- create/reuse Echo playback;
- start next loop.

### Full Restart
- clear timeline;
- reset baseline;
- start Loop 1.

Use a narrow reset method/group if helpful, e.g. `reset_to_loop_start()`. Do not build a large framework.

### Manual Commit / Undo Echo (Campaign v3 prototype)
`GameSession.commit_loop()` is called identically whether the loop
duration expired or the player pressed the HUD's "End Loop" button —
there is no separate manual-commit code path, only an earlier caller.
`GameSession.undo_last_echo()` pops the most recent committed recording,
decrements `loop_index`, and resets exactly like a loop_reset; it emits
`echo_undone(loop_index)` so `LevelRunner` can free just the one
corresponding `EchoPlayback` node instead of every Echo (unlike
`full_restarted`, which frees all of them). Both are no-ops outside
`LOOP_ACTIVE`/with an empty timeline respectively — see `core/game_session.gd`.

### One-Way Collision (Campaign v3 prototype)
`interactions/one_way_gate.gd` uses Godot's native
`CollisionShape2D.one_way_collision` rather than custom per-frame
direction checks — the engine blocks a body moving along a shape's local
+Y and passes local -Y, so the gate rotates its shape (not the visible
node) so local -Y points along the authored `passable_direction`. Purely
static geometry: no tick-driving, no resettable state. Verified with a
real-physics regression test (`tests/test_one_way_gate.gd`, same pattern
as `test_door_physics.gd`) rather than trusting the derived rotation math
alone.

## State Flow
Keep explicit session states, for example:
- `LOADING`
- `LOOP_ACTIVE`
- `LOOP_COMMIT`
- `LOOP_RESET`
- `RETRYING`
- `LEVEL_COMPLETE`

One owner changes state. Avoid many unrelated `is_playing` booleans.

## Input
Production:
- `InputEventScreenTouch`
- `InputEventScreenDrag`
or equivalent current Godot input APIs.

Expose a small movement-input abstraction so desktop testing does not infect Player logic.

Touch requirements:
- relative/floating origin;
- configurable deadzone;
- configurable max drag radius;
- normalized/clamped move vector;
- no permanent joystick art required for MVP.

Real-device feel must remain a human validation gate.

## Mobile Screen / Camera
- portrait-first;
- one logical playfield per level;
- fixed 2D camera;
- puzzle-critical geometry visible simultaneously;
- wider/taller devices must not reveal extra puzzle space that changes difficulty;
- UI respects device safe area;
- gameplay coordinates and UI layout stay separate.

Use Godot stretch/content scaling deliberately; do not hard-code device pixel positions.

## App Lifecycle (invariant)
Policy chosen deliberately for safety/trust over simulation realism — the game must never let
gameplay-authoritative state advance, drift, or complete while the app isn't actually visible.

- On `NOTIFICATION_APPLICATION_FOCUS_OUT` / `NOTIFICATION_APPLICATION_PAUSED` (backgrounded,
  interrupted, loses focus): the campaign controller (`levels/scenes/main.gd`) sets
  `_app_backgrounded = true` and calls `_update_pause()`. Since gameplay nodes use the default
  `PROCESS_MODE_INHERIT`, `_physics_process` simply stops everywhere — `LoopClock`, Echo
  recording/playback, `TimedLaser` phase, and Plate/Door state all freeze exactly where they were.
  No custom per-system pause logic; this is the standard Godot mechanism, deliberately not
  reinvented.
- On `NOTIFICATION_APPLICATION_FOCUS_IN` / `NOTIFICATION_APPLICATION_RESUMED`: `_app_backgrounded
  = false`, then `_update_pause()`. Nothing was simulated in the background, so there is nothing
  to reconcile or catch up.
- **Pause ownership split (V4.1)**: `get_tree().paused` is never written directly except inside
  `_update_pause()`, which sets it to `_manual_paused or _app_backgrounded`. This is what makes a
  player-facing manual Pause (`ui/pause_overlay.tscn`, entered via the HUD's Pause icon) compose
  correctly with OS backgrounding: backgrounding while manually paused, or manually pausing while
  already backgrounded, both resolve without a stuck-paused or silently-auto-resumed state.
  Backgrounding never clears `_manual_paused` — the player asked to pause; an unrelated OS focus
  cycle must not silently resume gameplay for them. `_notification()` itself only ever writes
  `_app_backgrounded`; `_update_pause()` guards with `is_inside_tree()` since a startup focus-out
  can fire before the controller node has entered the tree (a real null-`get_tree()` crash found
  running the project live this pass, not a hypothetical — see git history / STATUS.md).
- The Pause overlay is presentation-only and owns no pause state itself; its `process_mode` is
  `PROCESS_MODE_ALWAYS` so Resume/Restart/Levels/Settings stay clickable while the tree is paused.
- `MovementInput` clears its held-touch state (`_notification()` on
  `NOTIFICATION_APPLICATION_FOCUS_OUT`/`_PAUSED`/`NOTIFICATION_WM_CLOSE_REQUEST`) independently of
  the pause above. The OS does not reliably deliver a touch-up event when the app is
  backgrounded mid-drag, so without this the Player would lurch on resume using stale
  origin/current touch data instead of waiting for genuinely fresh input.
- Committed Echo recordings and campaign progress are never touched by any of the above — pausing
  the tree cannot lose state that was already committed to `GameSession` or saved to
  `CampaignProgress`.

## V5 New Mechanics — Architecture Notes

**Echo Anchor** (`interactions/echo_anchor.gd`): unlike every other
trigger, it is NOT an Area2D reacting to live overlap — there is no
"currently near this point" gameplay rule to react to. Its activation is
a fact about `GameSession.committed_recordings` (does any recording's
last frame land inside the radius), evaluated fresh by
`DataLevelRunner._recompute_echo_anchors()` after every commit/undo/
restart (overriding `_on_loop_committed`/`_on_echo_undone`/
`_on_full_restarted` and calling `super()` first). Recomputed from
scratch each time rather than tracked incrementally — simpler to reason
about and matches the reset/undo semantics every other trigger already
follows. Deliberately not registered via the generic `register_resettable`
list: its state must persist across loop boundaries within an attempt
(the committed Echoes causing it don't disappear at a loop boundary),
unlike occupancy-based triggers whose whole point is re-establishing
fresh each loop.

**Signal Inverter** (`interactions/signal_inverter.gd`): a pass-through,
not a new gate-logic primitive — it never touches `_door_gates` or
`_update_door()`'s AND/OR evaluation. It listens to a source Plate's own
`activated`/`deactivated` signals and re-emits them swapped, exposing the
identical `activated`/`deactivated`/`is_active` contract every other
trigger already has. Reset ordering matters: `_build_signal_inverters()`
runs after `_build_plates()`, so by the time `SignalInverter.force_reset()`
fires (registered into the same `_resettables` array, in that order), the
source Plate has already been reset — the inverter recomputes directly
from the Plate's post-reset `is_active` rather than assuming a signal
fired (which only happens if the Plate's own active state actually
changed during reset, not always true).

## Level Data
Prototype:
- a few reusable `.tscn` scenes are acceptable.

Before producing many levels:
- use reusable scenes/components;
- use typed custom `Resource` level definitions and `.tres` data, or an equally simple data format;
- stable level IDs;
- no unique gameplay code per level.

Do not build a custom visual level editor until at least ~10 real levels reveal repeated authoring pain.

## Visual Implementation
Prefer native lightweight 2D:
- `Polygon2D`, `Line2D`, simple `Sprite2D` textures;
- `GPUParticles2D`;
- simple `CanvasItem` shaders;
- procedural/generated tiny textures when useful;
- reusable scenes.

Gameplay state is authoritative. VFX listens to events; VFX never controls logic.

## Performance
Target smooth 60 FPS on representative mid-range mobile hardware.

Practices:
- preallocate recording arrays where practical;
- reuse Echo nodes;
- avoid per-frame tree searches;
- cache references;
- avoid unnecessary allocations in `_physics_process`;
- keep particles bounded;
- use simple collision;
- profile on actual phones before speculative optimization.

## Project Structure
Recommended:
```text
res://
  core/
  player/
  timeline/
  interactions/
  hazards/
  levels/
    data/
    scenes/
  ui/
  presentation/
  audio/
  tests/
  assets/
```

Use feature ownership over excessive nesting.

## Tests Without Mandatory Third-Party Plugins
Do not add a test framework just to begin.

Create a lightweight headless GDScript test runner for pure/core logic when practical.

Expected CLI checks:
```text
godot --headless --path . --editor --quit
godot --headless --path . --script tests/run_tests.gd
```

The executable name/path may differ by OS. Detect it; do not assume `godot` exists on PATH.

Critical tests:
- tick/duration;
- recorder commit/discard;
- exact frame playback;
- retry preserves committed Echoes;
- full restart clears timeline;
- repeated reset no state leak;
- plate occupancy;
- door state;
- Exit completion.

Golden Echo test:
> For a known recording, every playback tick returns exactly the stored frame state.

## CLI / Automation
Godot can run projects/scripts and export from CLI/headless mode. Use this for Claude verification when the executable and export templates are available.

If Godot cannot be located:
- do not pretend tests ran;
- continue only with safe file-level work;
- record the validation blocker in `STATUS.md`.

Do not scan the entire disk looking for Godot.

## Export / Store Work — Later
Android and iOS are production targets from day one, but SDK/signing/store setup is not core-prototype work.

Later:
- Android export preset + SDK/signing;
- iOS export requires macOS + Xcode;
- export templates;
- bundle/package IDs;
- store credentials.

Keep store/service concerns outside core gameplay code.

## Do Not
- use C#/.NET for this project;
- make each level a permanent custom codebase;
- re-simulate physics for Echo history;
- reload whole scene for every death;
- make Echoes dynamic rigid bodies;
- add networking/cloud/ads/IAP early;
- add autoloads for convenience alone;
- build generic frameworks “for later”;
- add third-party addons without demonstrated need.
