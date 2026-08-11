# ECHO LOOP — Backlog

Nothing here is active scope. Do not implement unless promoted by ROADMAP + explicit need/approval.

## High-Value Experiments — resolved in the breadth-first prototype session
- **Early rewind/manual commit:** **ACCEPTED, prototyped.** `GameSession.commit_loop()`
  reused verbatim, just called from a HUD button instead of the clock — see
  TECH.md. Demonstrated in `v3_l9`.
- **Undo last Echo:** **ACCEPTED, prototyped.** `GameSession.undo_last_echo()` +
  `LevelRunner._on_echo_undone()`. Demonstrated in `v3_l10`.
- **Route/timeline preview:** **DEFERRED**, not attempted this pass — no
  playtest evidence yet that timing reasoning is unclear (the stated
  trigger condition still hasn't been observed).

## Interaction Expansion — resolved in the breadth-first prototype session
- Player-only switch / Echo-only switch: **ACCEPTED** (already shipped on
  PressurePlate since M8; TimedSensorGate reuses the same actor_filter
  convention).
- toggle switch: **ACCEPTED, shipped** (Campaign v2).
- timed sensor/gate: **ACCEPTED, prototyped** as `TimedSensorGate` — see
  GAME.md's Sensor Gate entry. Genuinely distinct from Plate/Toggle/Window
  (EVENT TIME: delayed reaction, not immediate).
- one-way gate: **ACCEPTED, prototyped** as `OneWayGate`, using Godot's
  native one-way collision rather than custom logic — see TECH.md.
- moving platform: **PROTOTYPED AND REJECTED** this session. See "Moving
  Platform" below for why.
- sequence/order logic: **ACCEPTED, prototyped** as `LevelToggleDef.requires_before`
  (no new object, a relationship between existing Toggles) — avoided
  building a general condition/rule engine per the brief's explicit
  caution; only the one real repeated need (order) was abstracted.
- OR-gate door logic: **ACCEPTED, prototyped** as `LevelDefinition.door_logic`
  (AND is still the default; OR is opt-in per door index).

Rule: add only when it creates a distinct temporal decision.

## Hazards — resolved in the breadth-first prototype session
1. timed laser — **shipped** (M8-era).
2. deterministic moving laser — **ACCEPTED, prototyped** as `MovingLaser`
   (linear ping-pong, position is a pure function of tick, same
   Echo-immunity as TimedLaser).
3. deterministic moving obstacle — **DEFERRED**, not attempted. A moving
   *solid* obstacle (not a lethal Area2D like the laser) raises the same
   Echo-trust question as pushable boxes below (an Echo's recorded path
   could end up visually contradicting current geometry) without a clear
   need yet; revisit only alongside the persistent-state question.
4. rotating obstacle — **DEFERRED**, not attempted this pass — the moving
   laser already covers "position + time" as a temporal decision; a
   rotating arm adds implementation risk (arc collision, sweep readability
   at mobile scale) without a clearly distinct lesson over the linear
   sweep. Worth prototyping in a dedicated pass, not squeezed into this one.
5. closing wall — **DEFERRED**, not attempted — very close in spirit to
   the one-way gate's "commitment" idea; unclear it teaches something the
   one-way doesn't already cover.

Reactive chaser/AI: defer.

## Physical/Persistent World — evaluated this session
- **Persistent non-physics state** (e.g. a latch that survives a loop
  reset): **evaluated, NOT prototyped.** Reasoning stopped at the design
  question, not implementation: GAME.md's Reset Contract — "world resets
  each loop; Echo recordings persist" — is the one rule every other
  mechanic in this game currently obeys without exception. Any object
  that persists past a loop boundary breaks that single clean mental
  model for a marginal puzzle gain, and every mechanic built this session
  (Sensor, One-Way, sequence order) achieves cross-loop-feeling
  dependencies WITHOUT breaking it (by having Echo re-produce the
  triggering action every loop, not by the world remembering). Deferred,
  not rejected — a real need would have to clearly outweigh giving up
  that invariant.
- **Pushable boxes: PROTOTYPED-IN-DESIGN AND REJECTED**, not built. See
  "Pushable Box" below.

## Moving Platform — prototyped and rejected
Not implemented as code — rejected at the design/prototype-planning stage
before writing a scene, because the failure mode was already clear from
the architecture: `EchoPlayback` replays a recording of *global* resolved
positions with no knowledge of what was solid under the Player when they
were recorded (see TECH.md's "Core Decision: Record Resolved Trajectory").
If a platform's schedule ever differs between the recording loop and a
later replay loop (e.g. a level that starts platforms at different phases
per loop, or a moving-platform position depending on anything but the
tick), the Echo would visibly float, clip, or drift off the platform it
was "standing on" when recorded — directly violating "Echo reproduces the
recorded visible trajectory reliably" and "past me repeats what I saw."
A platform whose motion is 100% tick-deterministic and IDENTICAL every
loop (same as MovingLaser) would avoid the worst of this, since the
Player's own resolved global position already absorbs the platform's
motion at the moment of recording — but the value over a plain moving
hazard is unclear (a platform gates traversal, but this game already has
Doors/gates for that), so it wasn't judged worth the added risk this
session. Revisit only with a specific level idea that clearly needs "the
floor itself moves," not as a self-justifying feature.

## Pushable Box — prototyped and rejected
Same reasoning as Moving Platform, one level worse: a pushable box's
final position depends on the Player's exact push timing/route, which
means two different loops (recording loop vs. any later loop replaying
that Echo) could easily leave the box in two different places — an Echo
replaying "I stood here" while the live world's box has since moved
there (or away) directly contradicts "past me repeats what I saw" in the
most visible way possible: a solid object appearing to teleport or the
Echo appearing to walk through/into it. This is exactly the risk GAME.md
already flagged ("do not use dynamic physics to improvise around changed
geometry") and BACKLOG.md already flagged ("major architecture/design
change... can conflict with authoritative Echo trajectory playback").
Confirmed rather than merely repeated this session: rejected, not built.

## Mastery / Social
- Echo par: **ACCEPTED, prototyped.** `LevelDefinition.echo_par` (optional,
  -1 = unauthored) + HUD completion text ("N Echoes (par M)"). Never gates
  progression, informational only.
- no-death challenge: **ACCEPTED, prototyped.** `GameSession.had_death_this_attempt`
  (reset only by start_level()/full_restart(), so a mid-attempt voluntary
  retry doesn't clear it) surfaced the same way on the completion panel.
- level-specific challenge (max 1 Echo / no death / manual-commit disabled):
  **DEFERRED**, not built — no architecture blocker, just no levels
  authored against it yet; the two indicators above are the minimum
  useful slice.
- personal bests: **DEFERRED**, not built — needs a local best-run store
  this session didn't design; the par/no-death indicators cover "did I do
  well" without needing persistence yet.
- solution ghost sharing / per-level leaderboards / Daily Loop: still
  **out of scope** (online/social, unchanged from before this session).

## Modes
- daily challenge
- endless/procedural mode

Procedural puzzles are low priority unless a strong level grammar emerges.

## Cosmetics
- Player shapes
- trails
- Echo styles
- death/portal effects
- palettes/themes

Must preserve readability.

## Monetization
- premium
- remove ads
- cosmetics
- optional rewarded ads

Never sell puzzle power.

## Story
Sparse optional mystery; possible late anomalous Echo that breaks the learned rule intentionally.

Do not use before the player deeply trusts normal Echo behavior.

## Tooling
Only after real pain:
- timeline debugger
- recording visualizer
- level validator
- small level-authoring helpers

Do not build a full custom editor early.
