# ECHO LOOP — Core Game Design

This is the source of truth for gameplay behavior. Future ideas belong in `BACKLOG.md`.

## Product Sentence
**Echo Loop is a mobile temporal puzzle/action game where every completed short loop creates an Echo that exactly replays the player's previous movement, letting past selves cooperate with the current player.**

North-star thought:
> **What I do now becomes a tool for my next loop.**

If a feature does not strengthen that thought, it is secondary.

## Design Pillars
1. **Past actions are useful.** A route can be preparation, not merely an attempt to win now.
2. **Trust the timeline.** Echoes must feel exact and deterministic.
3. **Puzzle first, execution second.** Temporal planning should matter more than reflex difficulty.
4. **Failure is cheap.** Mistake → information → immediate retry.
5. **Readable instantly.** Player, Echoes, hazards, interactives and Exit must be distinguishable at a glance.
6. **One new thought at a time.** Teach relationships before combining them.

## Core Loop
1. Start from the level baseline at loop time 0.
2. Player moves while the current trajectory is recorded.
3. Loop ends.
4. Current recording is committed as a new Echo.
5. World returns to loop baseline.
6. All committed Echoes replay from time 0.
7. Player creates a new trajectory alongside them.
8. Echoes and Player activate temporal interactions.
9. Required condition opens a route.
10. Player reaches Exit.
11. Level completes.

Initial loop-duration range: **5–12 seconds**. A solution can span multiple loops, so total level time may be longer.

## Controls
Target:
- one finger;
- touch-first;
- low thumb occlusion;
- low precision burden;
- quick direction changes.

Initial candidate: **relative drag / floating-stick movement**:
- touch establishes temporary origin;
- drag vector sets movement;
- release stops.

This is a hypothesis, not sacred. A direct-follow system may replace it if real-phone testing is clearly better.

Desktop input exists only for development.

## Timeline Rules
### Commit
A normally finished loop becomes an immutable Echo recording.

### Current-loop Death
For MVP:
- discard only current uncommitted recording;
- preserve existing committed Echoes;
- reset world and Echo playback to loop time 0;
- restart immediately.

### Full Restart
- clear all Echo recordings;
- restore baseline;
- start Loop 1 immediately.

### Early Rewind
Not MVP. Test only if playtesting shows frequent useless waiting.

## Echo Rules
An Echo is a temporal trace, not AI.

Echoes:
- start playback at loop time 0;
- reproduce the recorded visible trajectory;
- are visually derived from Player but secondary;
- can activate explicitly compatible temporal triggers;
- never physically block Player or one another;
- do not die to hazards in MVP;
- do not use dynamic physics to improvise around changed geometry.

Expected common complexity:
- 1 Echo: simple cooperation;
- 2 Echoes: likely core sweet spot;
- 3 Echoes: advanced;
- 4: rare;
- 5+: avoid unless readability proves good.

Echo count is complexity, not a direct difficulty label.

## MVP Interactions
### Pressure Plate
First core interaction. Default early type is **ANY**:
- Player activates;
- Echo activates;
- active while a compatible actor occupies it;
- clear active/inactive feedback.

### Door
- explicit open/closed state;
- controlled by a clear condition;
- opening must be visibly causal;
- no hidden rules.

### Exit
- only current Player completes the level;
- visually unique;
- completion triggers immediately when valid.

### Toggle/Latch (Campaign v2)
Flips once on the first compatible actor and STAYS flipped until the loop
resets — continued occupancy is irrelevant after the flip, unlike Plate.
New temporal decision: **ORDER**, and "a brief action is enough" instead
of "hold this the whole time." Same AND-gate wiring as Plate.

### Timed Window Gate (Campaign v2)
A pad that, when touched, opens a gate for a fixed deterministic number
of ticks, then auto-closes regardless of occupancy. New temporal
decision: **OPPORTUNITY WINDOW** — an Echo creates a window the live
Player must arrive within, generously (a few seconds), never
frame-perfect. Entirely tick-driven, same pattern as TimedLaser.

### Sensor Gate (Campaign v3 prototype pool)
A pad that, when crossed, schedules a linked gate to open `delay_ticks`
later for `open_ticks`, then auto-close — the reaction is detached in
time from the trigger. New temporal decision: **EVENT TIME** — distinct
from Plate (occupancy), Toggle (persistent state), and Window (window
starts immediately on touch): here the crossing tick and the useful tick
are different tick, so a past self must cross early enough for the delay
to land right. One-shot per loop, same reset contract as Toggle/Window.

### One-Way Gate (Campaign v3 prototype pool)
A directional wall segment (Godot's native one-way collision): passable
one way, solid the other, no hidden rule (an arrow marks the allowed
direction). New temporal decision: **ROUTE COMMITMENT** — a route taken
through it cannot simply be walked back; a past self's crossing is a
real, irreversible preparation step. Purely static geometry: no tick
state, nothing to reset at loop boundaries.

### Moving Laser (Campaign v3 prototype pool)
A deterministic hazard whose position is a pure function of the tick (a
slow, linear ping-pong sweep — not reflex-heavy). New temporal decision:
**POSITION + TIME simultaneously** — unlike TimedLaser's fixed phase, a
safe crossing point now may be lethal a moment later, so the Player must
read where the beam is AND when it will be there.

### Sequence / Order (Campaign v3 prototype pool)
Not a new object — a `requires_before` relationship between Toggles: a
dependent Toggle's contact is ignored (visually locked) until every
required Toggle is already active. New temporal decision: **ORDER
MATTERS**, expressed as level data (`requires_before` indices), not a
general rule engine. Composes with the existing AND-gate wiring; a Door
can also be OR-gated (`door_logic`) instead of AND, for genuine route
CHOICE between two independently-sufficient sources.

### Manual Loop Commit (Campaign v3 prototype pool)
A touch-accessible "End Loop" HUD control that calls the same commit path
as an automatic loop-duration timeout, just player-triggered early.
Solves "I finished the useful part of my route but have to wait out the
rest of the loop doing nothing." Echo behavior after its (now shorter)
recording ends is unchanged: EchoPlayback already clamps to its last
frame, so a manually-shortened Echo simply holds its final position.

### Undo Last Echo (Campaign v3 prototype pool)
A touch-accessible "Undo Echo" HUD control that removes only the most
recently committed recording and resets the current loop, leaving every
other Echo untouched. Recovers from one bad committed route without a
full restart (which would discard every Echo, not just the bad one).

### Rotating Hazard (breadth-pass-2 prototype pool)
A deterministic rotating arm around a fixed pivot; angle is a pure
function of tick, same driving pattern as every other hazard. New
temporal decision: **ANGLE + POSITION + TIME together** — unlike
MovingLaser's back-and-forth line, the danger sweeps around a point, so
"which side is safe" keeps changing shape, not just position. Deliberately
slow (several seconds per revolution) so planning matters more than
reflex. Echo-immune by construction (same PlayerBody-only collision mask
as every other hazard).

### Closing/Cycling Wall (breadth-pass-2 prototype pool)
A solid barrier that opens/closes on its own fixed deterministic
schedule — not controlled by any Plate/Toggle/Sensor. New temporal
decision: **SPACE AVAILABILITY OVER TIME** — a route isn't simply blocked
or open, it's open on a rhythm the Player must read and match. Safe for
Echo trust specifically because EchoPlayback has no solid collision at
all (see TECH.md): an Echo can never contradict this wall's current
state, since only the live Player's own path was ever actually
gated by it.

### Moving Solid Obstacle (breadth-pass-2 prototype pool, dev-tested only)
A deterministic moving solid block the Player must route around or wait
out — not lethal, unlike the hazards above. Safe for the same reason as
the Cycling Wall: position is a pure function of tick, identical every
loop, and EchoPlayback has no collision at all, so an Echo can never
visually contradict where the obstacle currently is. Kept OUT of the
real campaign pending a specific level idea that clearly needs it — see
BACKLOG.md for the full reasoning, including why this differs
fundamentally from the still-rejected Pushable Box.

## Mastery (Phase 4/5, breadth-pass-2)
- **Personal Best (fewest Echoes)**: tracked per level id, shown on the
  completion panel, never gates progression. See `core/personal_bests.gd`.
- **Level-specific challenge**: an optional `challenge_max_echoes` and/or
  `challenge_no_death` per level, evaluated once at completion
  ("Challenge Met"/"Missed"), purely informational.

## Timeline Readability (Phase 3, breadth-pass-2)
Evaluated five low-clutter candidates (route preview, fading trail,
final-position marker, compact timeline strip, event markers). Kept only
the smallest: a permanently-faint ring at each committed Echo's FINAL
recorded position (`timeline/echo_final_marker.gd`) — answers "where does
this past self end up" without drawing any route spaghetti. The other
four were rejected for this pass; see BACKLOG.md for per-candidate reasoning.

## Multi-Echo Complexity Finding (breadth-pass-2)
`v3_l26` (three simultaneous Toggle-driven Echoes, one AND-gated door)
was built as the practical ceiling test the existing `Expected common
complexity` scale below already anticipated ("3 Echoes: advanced"). Kept
deliberately simple (three Toggles, no timing precision, no actor
filters layered on top) specifically to isolate READABILITY — can the
player tell three Echoes apart and reason about three independent
loops — from difficulty. Verdict: readable AS LONG AS each Echo has a
visually separate job/location (matches this doc's existing hierarchy
rule); this session did not test 3 Echoes with overlapping paths or
timing-precise jobs, which would likely cross into "5+: avoid" territory
early. Treat 2 Echoes as the practical default complexity, 3 as an
occasional advanced/capstone moment, not a mid-campaign norm.

## Reset Contract
Default:
> **World resets each loop; Echo recordings persist.**

At loop start:
- Player resets;
- plates reset/recompute;
- doors reset/recompute;
- deterministic hazards reset to phase/time 0;
- committed recordings remain.

Persistent boxes/movable-world-state are out of MVP.

## Hazards
Hazards support temporal planning; they do not replace it.

Later examples:
- timed laser;
- deterministic moving laser;
- rotating/moving obstacle.

Patterns should repeat consistently from loop time 0.

Reactive chasers/AI are deferred.

## First-Time Experience
Prefer learning by play.

1. **L1 Move:** move and reach Exit.
2. **L2 Loop:** safely experience reset.
3. **L3 Echo:** see previous route replay.
4. **L4 First Aha:** pressure plate + door requires past self.
5. **L5–L10:** recombine timing, route length, two-Echo concept, then one simple deterministic hazard.

Desired first aha:
> “My previous self can stay/do this while I go there.”

Do not add tutorial paragraphs unless testing proves necessary.

## Level Grammar
Good level flow:
1. Observe objects/rules.
2. Form temporal intention.
3. Record useful past action.
4. Execute current route.
5. Watch synchronization pay off.

Good failure teaches:
- wrong route;
- wrong order;
- wrong timing;
- execution mistake.

Bad failure feels like:
- hidden rule;
- collision randomness;
- Echo drift;
- ambiguous reset;
- long repeated setup.

## Difficulty Axes
Increase selectively:
- temporal depth;
- spatial complexity;
- timing precision;
- simultaneous rule count;
- execution pressure;
- information load.

Usually make a level hard for one clear reason, not all reasons at once.

## Content Test
Before adding a mechanic:
1. Does it create a new temporal decision?
2. Does it interact meaningfully with Echoes?
3. Is it visually understandable?
4. Is it predictable?
5. Can several distinct good levels use it?
6. Is it worth the mental load?

If mostly no, do not add it.

## Core Validation Gate
Before broad production, first-time testers should reach:
1. “I can move.”
2. “Time reset.”
3. “That is my old movement.”
4. “My old self can do a job for me.”
5. “I want the next level.”

Build **10 strong core levels before adding many mechanics**.

## Out of Core MVP
See `BACKLOG.md` for:
- skins/store;
- ads/IAP;
- leaderboards;
- daily/endless;
- story/twist;
- reactive AI;
- box physics/persistent state;
- actor-exclusive switches;
- online/cloud/social;
- advanced mastery systems;
- early rewind/undo.
