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
3. deterministic moving obstacle — **ACCEPTED, prototyped** as
   `MovingObstacle` (breadth-pass-2). Re-evaluated against the "does an
   Echo contradict it" test using a fact overlooked in the original
   deferral: EchoPlayback has NO solid collision at all (see TECH.md), so
   an Echo can never physically clip against ANY solid, moving or not —
   only the live Player was ever really constrained by it, at the exact
   tick that constraint was recorded. Combined with tick-pure motion
   (identical every loop), this is provably safe, not just probably safe.
   Kept OUT of the real campaign pending a specific puzzle idea (see
   GAME.md); the mechanism itself is proven, not experimental.
4. rotating obstacle — **ACCEPTED, prototyped** as `RotatingHazard`
   (breadth-pass-2). Genuinely distinct from MovingLaser: ANGLE+POSITION+
   TIME vs. just POSITION+TIME — "which side is safe" changes shape, not
   just location, around a fixed pivot. One/two-arm support, deliberately
   slow (6s/revolution default). Real-physics contact test protects the
   kill trigger the same way test_door_physics.gd protects Door.
5. closing wall — **ACCEPTED, prototyped** as `CyclingWall`
   (breadth-pass-2). Distinct lesson from One-Way confirmed by building
   both: One-Way is about a PAST route being irreversible (spatial); a
   Cycling Wall is about the CURRENT route's availability changing on a
   rhythm the Player must time (temporal) — genuinely different planning
   question, not the same idea twice. Safe for Echo trust for the same
   structural reason as MovingObstacle (EchoPlayback never collides with
   anything).

Reactive chaser/AI: defer.

## Physical/Persistent World — evaluated across both breadth sessions
- **Persistent non-physics state** (e.g. a latch that survives a loop
  reset): **PROTOTYPED (breadth-pass-2) AND REJECTED for live use.**
  `LevelToggleDef.persistent` (skips loop-boundary reset registration) +
  a sandbox pocket in the Mechanic Lab (F8) made the earlier design-only
  concern concrete: a persistent Toggle isn't just un-reset by a normal
  loop retry, it is ALSO un-reset by `full_restart()` as implemented,
  because it was never added to `_resettables` at all — meaning "Full
  Restart: clear all Echo recordings; restore baseline" (GAME.md) quietly
  stops being fully true the moment one persistent object exists, unless
  every persistence-aware system is separately taught to also listen for
  full_restarted. That is exactly the "mental model gets messy" failure
  mode this backlog entry was worried about, now demonstrated rather than
  assumed. Rejected for real levels; the sandbox stays for reference.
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
- level-specific challenge: **ACCEPTED, built (breadth-pass-2).**
  `LevelDefinition.challenge_max_echoes` / `challenge_no_death` — the
  smallest generic model that maps to data already tracked, evaluated
  once at completion ("Challenge Met/Missed"). Deliberately did NOT add
  "max retries" or "manual-commit disabled" as challenge types — no
  levels needed them yet, and every unused challenge type is one more
  thing `LevelDefinition.validate()` has to reason about for no benefit.
- personal bests: **ACCEPTED, built (breadth-pass-2).** `core/personal_bests.gd`,
  ONE metric (fewest Echoes — directly reflects temporal planning
  efficiency), stored in its own save file keyed by stable level id, kept
  deliberately separate from `CampaignProgress` so one save file's
  corruption/reset can never take the other down. No completion-time
  metric, no combined score.
- solution ghost sharing / per-level leaderboards / Daily Loop: still
  **out of scope** (online/social, unchanged from before this session).

## Modes — resolved in breadth-pass-2
- **daily challenge**: proof-of-architecture only, **DEFERRED as a product
  feature**. `core/daily_challenge.gd` proves the narrow technical claim —
  a deterministic date -> level-index function needs no backend — with
  tests confirming determinism, bounds, and non-constant output. Whether
  a Daily mode belongs in the product at all (streaks, notifications, UI)
  is a separate, later product decision this session deliberately did not
  make; nothing here is wired into the real campaign.
- **endless/procedural mode**: evaluated, **DEFERRED — authored levels
  remain superior**. The current level grammar (mechanics + spatial
  archetype + timing parameters) could technically drive a template-based
  generator, but nothing in this session's ~38-level authored pool felt
  interchangeable with a generated equivalent — every level's value came
  from a specific, hand-placed spatial/temporal relationship (e.g. "this
  detour is JUST far enough that the live Player wouldn't bother," v3_l2),
  not from mechanic combination alone. Building a generator now would
  spend real session time proving a negative the team doesn't need proven
  yet. Revisit only if a strong, reusable level *template* (not just a
  mechanic list) emerges from real curation/playtesting.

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

## Story — anomalous Echo resolved in breadth-pass-2
Sparse optional mystery; possible late anomalous Echo that breaks the learned rule intentionally.

Do not use before the player deeply trusts normal Echo behavior.

**Anomalous Echo: technically ACCEPTED (mechanism), product-DEFERRED
(usage).** `levels/experiments/anomalous_echo_lab.gd` (dev-only, F5, not
in any campaign/prototype-select list) proves the mechanism is free:
`EchoPlayback.set_recording()` takes a plain `PackedVector2Array` and has
no idea whether it came from a real recorded loop or was hand-authored —
the sandbox injects one recording with a deliberate multi-tick pause
spliced in next to a normal one, and it plays back exactly as
constructed, using zero new EchoPlayback/EchoVisual code. So the real
cost of ever using this in the actual campaign is entirely a LATE-GAME
PACING/TRUST product decision (per this backlog's own existing rule: "do
not use before the player deeply trusts normal Echo behavior"), not an
architecture one. Stays a standalone sandbox; nothing wired into
Campaign v2/v3.

## Tooling — resolved in breadth-pass-2
Only after real pain:
- timeline debugger
- recording visualizer
- level validator
- small level-authoring helpers

Do not build a full custom editor early.

**Timeline debugger: ACCEPTED, built.** `ui/debug_timeline_inspector.gd`
(F6) — tick/loop/committed-Echo-count/per-Echo-frame-count-and-final-
position/hazard-list readout. The real pain finally existed: ~38 levels
and 9+ tick-driven mechanic types made "what tick is this gate scheduled
for" hard to answer by eye alone. Read-only, dev-only, no new
instrumentation added to gameplay classes — it only reads through
existing public accessors (`GameSession`, `LevelRunner.get_hazards()`).

**Level validator: already covered.** `LevelDefinition.validate()` was
extended (not rebuilt) across both breadth sessions as each new field was
added — bad indices, self-reference, non-positive timing, out-of-range
door_logic. No separate validator tool needed; it lives with the data.

**Route/timeline preview: partially accepted — see GAME.md's Timeline
Readability section** for the specific candidate kept (final-position
marker) and BACKLOG.md's Timeline Readability entry below for the four
rejected.

## Timeline Readability — resolved in breadth-pass-2 (Phase 3)
Five candidates evaluated; only one kept.

- **A — brief route preview during loop transition**: REJECTED. Requires
  either replaying the just-committed recording sped-up (a small
  cinematic, explicitly against DESIGN.md's "never make rewind a long
  cinematic") or drawing a full path overlay (spaghetti risk) — the cost
  didn't match the benefit versus just watching the Echo itself, which
  already shows the same information during normal play.
- **B — short fading trail on the newest Echo**: REJECTED for now. Real
  value (making the newest Echo's path pop out among several), but redundant
  with the Player's own existing short trail language (DESIGN.md) and adds
  visual weight in exactly the multi-Echo scenes where clutter is already
  the risk. Revisit only if real multi-Echo playtesting shows Echoes are
  hard to tell apart, which hasn't been observed.
- **C — final-position marker for each committed Echo**: **ACCEPTED,
  BUILT.** Smallest possible aid (one faint static ring, no animation, no
  per-frame cost) answering the one question that isn't already visible
  by watching an Echo move: "where does this one end up." See
  `timeline/echo_final_marker.gd`.
- **D — compact timeline strip (Echo 1 / Echo 2 / current loop)**:
  REJECTED. This is real information (how many loops deep the player is,
  which the Loop counter already shows) but a full per-Echo strip is UI
  chrome DESIGN.md explicitly warns against ("no container chrome beyond
  what legibility requires") for a benefit not yet demonstrated as needed.
- **E — small event markers for sensor/toggle/window activation**:
  REJECTED for the base game (each mechanic already has its own
  activation visual — Toggle flips, Window pulses, Sensor pulses — so a
  second layer of markers duplicates existing state rather than adding
  new information); this is exactly what the dev-only Debug Timeline
  Inspector (see Tooling below) provides instead, without spending any of
  the player-facing visual budget.
