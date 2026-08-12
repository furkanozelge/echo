# ECHO LOOP — Campaign v2/v3 (Prototype History) + Final Candidate Campaign

## Campaign Curation (current — this is now the live player path)

The breadth-first sessions produced 38 candidate levels (12 Campaign v2 +
26 Campaign v3) and a broad mechanic toolbox. This section is the
curation pass: turning that raw material into `CampaignRegistryFinal`
(`levels/campaign_registry_final.gd`), now what `main.tscn` actually
boots into. **Campaign v1/v2 and the full v3 pool are untouched** — every
scene file the final campaign uses is one of the existing, already-tested
files, just re-selected and re-ordered; nothing was deleted or renamed.

### Mechanic Roles
- **CORE** (used constantly, foundational): Player movement/Loop/Echo,
  PressurePlate (occupancy), Door, Exit, ToggleSwitch (state/order),
  actor filter (Player-only/Echo-only).
- **SECONDARY** (one clear family, each earns 2-3 main-campaign levels):
  TimedWindowGate (opportunity), Sensor Gate (event time), One-Way Gate
  (route commitment), static TimedLaser.
- **ADVANCED** (deliberately rare — exactly one main-campaign showing
  each, per the Phase 13/14 "too many world-time mechanics" concern):
  `requires_before` sequence/order, `door_logic` OR-choice, MovingLaser,
  RotatingHazard, CyclingWall, MovingObstacle.
- **MASTERY-ONLY** (informational, never required to solve a puzzle):
  manual End Loop, Undo Echo, Echo par, no-death, Personal Best,
  challenges.
- **EXPERIMENTAL / kept OUT of the campaign entirely**: persistent Toggle
  state (rejected — see BACKLOG.md), Anomalous Echo, Daily Challenge,
  procedural/endless.
- **Demoted despite being technically valid**: One-Way stays SECONDARY,
  not promoted further — several prototype One-Way levels (`v3_l3`) read
  as "a normal wall puzzle with an arrow" once actually reviewed side by
  side, exactly the risk the breadth-pass-2 brief itself flagged.
  RotatingHazard/CyclingWall/MovingObstacle/MovingLaser were each capped
  at ONE main-campaign appearance despite all being individually sound,
  specifically to avoid a fourth "hazard family" chapter dragging on.

### Cuts and Why
Of 38 candidates, 26 were selected for the main campaign, 12 moved to an
explicit **optional/advanced bucket** (still fully playable — reachable
via the dev-only Prototype Select, F7 — just not mandatory progression):

| Cut/optional level | Reason |
|---|---|
| `v3_l3` (One-Way Intro) | Trivial alone (walk through once); superseded by `v3_l4`, which teaches the same idea AND is an actual puzzle. |
| `v3_l6` (Moving Laser + Job) | Near-identical twin-chamber template to `v3_l14` (Rotating + Job) — same geometry, different hazard swapped in. Kept the Rotating version (newer, more novel decision), cut this one. |
| `v3_l7` (Sequence Order) | Redundant with `v2_l6` (Order) — both are a clean 2-toggle order intro; `v2_l6` was built first and already occupies that campaign slot. |
| `v3_l8` (Sequence + Echo) | Same 2-step order idea as `v3_l7`/`v2_l6`, just spread across a bigger arena to bias toward multi-loop. `v3_l23` (three-step) is a genuinely deeper follow-up; this one added execution distance, not a new thought. |
| `v3_l13` (Rotating Intro) | `v3_l14` (Rotating + Job) already teaches the mechanic solo-readable within a combo level; a separate bare intro wasn't earning its slot. |
| `v3_l16` (Closing Wall + Job) | Same twin-chamber template redundancy as `v3_l6`. `v3_l15` (Closing Wall Intro) alone is enough — the "space availability" idea doesn't need a combo level to land. |
| `v3_l18` (Sensor + Window Combo) | Good level, but "combine the two things I just learned" isn't a new thought on its own — moved to optional/advanced rather than cut outright. |
| `v3_l19` (Sensor, Echo-Only) | 4th level to reuse the exact same "notch pocket" spatial template (after `v2_l4`, `v3_l2`, `v3_l21`) — the WHO-restriction idea it teaches is already covered by `v2_l11` (Roles). |
| `v3_l20` (One-Way Loop) | Genuinely distinct mechanically (pass-through, not dead-end), but the main campaign's One-Way slots (`v3_l4`, `v3_l12`) already cover the concept adequately; kept as optional deeper content. |
| `v3_l21` (One-Way + Sensor) | Another notch-pocket repeat; `v3_l12`'s capstone already combines One-Way + Sensor (+ Sequence) more richly. |
| `v3_l25` (OR, Real Tradeoff) | Strong level, but the main campaign's Routes chapter already has 5 levels; this is genuinely the "deeper OR" follow-up and belongs in optional/advanced rather than bloating the mandatory path further. |
| `v3_l26` (Advanced 3-Echo) | Exactly the kind of content Phase 39 asks to bucket separately — a real mastery/advanced test (3 simultaneous Echo-driven Toggles), not essential-path content. |

No levels were rebuilt/merged into new geometry this pass — the existing
26 selected levels were judged strong enough as-is; "rebuild" was not
needed to reach a coherent campaign. This is a real finding, not a
shortcut: the prototype pool's overall geometric variety (established
across both breadth sessions) was already good enough to assemble a
non-repetitive campaign by SELECTION alone.

### Spatial Archetype Repetition Found and Handled
The "notch pocket" dead-end archetype (`v2_l4`'s pattern) was reused four
times across the full pool (`v2_l4`, `v3_l2`, `v3_l19`, `v3_l21`). The
final campaign keeps exactly TWO of them (`v2_l4` — Toggle, `v3_l2` —
Sensor+Echo), each teaching a different mechanic; the other two are cut/
optional specifically for this reason, addressed directly by Phase 28.

### Final Candidate Campaign — 26 Levels, 6 Chapters

**Chapter 1 — THE ECHO** (foundation)
1. `v2_l1` Move — I can move, and reach the Exit.
2. `v2_l2` Loop — time resets, and that's safe.
3. `v2_l3` Echo — that is my own past movement, replaying exactly.
4. `v2_l4` Cooperation — my past self can hold something open while I go elsewhere.

**Chapter 2 — CHANGING THE WORLD** (state)
5. `v2_l5` Latch — a brief touch is enough; my past self doesn't have to stay.
6. `v2_l6` Order — I need to flip this before that: sequence, not just occupancy.
7. `v2_l8` Two Jobs — two different past selves, two different jobs, open at once.

**Chapter 3 — TIMING** (event time / opportunity)
8. `v2_l7` Window — my Echo creates a window I must arrive within.
9. `v3_l1` Sensor Intro — the reaction is detached in time from the trigger.
10. `v3_l2` Sensor + Echo — a past self's crossing pre-opens the gate; I skip the detour.

**Chapter 4 — ROUTES** (commitment / choice / roles)
11. `v3_l4` One-Way + Echo — a route my past self can't undo, that frees my present route.
12. `v3_l11` OR Gate — either of two switches works: a real choice.
13. `v2_l10` Who — this spot does nothing for me live, but works for my Echo.
14. `v2_l11` Roles — one job can only ever be mine, live; another only ever a past self's.
15. `v3_l12` Capstone — Sequence + One-Way + Sensor combined; do the routing ideas compose?

**Chapter 5 — THE WORLD MOVES** (deterministic hazards, one per family)
16. `v2_l9` Hazard — the world has its own rhythm; cross when it's safe.
17. `v3_l5` Moving Laser — the safe spot changes with time, not just a fixed phase.
18. `v3_l15` Closing Wall — space itself is only sometimes available.
19. `v3_l17` Moving Obstacle — a solid route occupancy that changes with time.
20. `v3_l14` Rotating + Job — angle+position+time, plus an unrelated Echo job at once.

**Chapter 6 — MANY SELVES** (mastery QoL + multi-Echo synthesis)
21. `v2_l12` Capstone — Toggle + Window together, once.
22. `v3_l9` Manual Commit — I don't have to wait out a loop I've already finished using.
23. `v3_l10` Undo Echo — I can recover from one bad committed route without restarting everything.
24. `v3_l22` One-Way, Two Echoes — two independent irreversible commitments, one shared door.
25. `v3_l23` Order, Three Steps — A before B before C: order chains beyond a single pair.
26. `v3_l24` Order + Echo Split — **FINAL CAPSTONE**: my past selves, in strict order, are what let my current self finish.

### Optional / Advanced Bucket (12 levels, not in mandatory progression)
Reachable via Prototype Select (F7): `v3_l3`, `v3_l6`, `v3_l7`, `v3_l8`,
`v3_l13`, `v3_l16`, `v3_l18`, `v3_l19`, `v3_l20`, `v3_l21`, `v3_l25`,
`v3_l26`. Candidate future bonus/mastery content — none were judged bad,
only non-essential to the main progression.

### Echo Count / Difficulty Curve (design estimate, not measured)
- Ch1-2 (L1-7): 0-1 Echo, low everything.
- Ch3-4 (L8-15): 1 Echo standard, occasional 2 (`v2_l8`, `v2_l11`);
  temporal/spatial reasoning becomes the primary difficulty axis, not
  execution.
- Ch5 (L16-20): 1 Echo typical, hazard TIMING becomes the primary axis
  (deliberately still not execution-heavy — all hazards are slow/linear).
- Ch6 (L21-26): 2 Echoes standard, `v3_l24` (final capstone) is the only
  level intentionally forcing exactly 3 committed loops via its
  order-chain structure.
- No level in the main campaign requires 4+ Echoes. 3-Echo content
  (`v3_l26`) lives in the optional bucket only.

### Campaign Duration Estimate (rough, flagged as uncertain)
Each level's own `loop_duration_ticks` gives a per-loop time floor (8-12s
typical, up to 20s for `v3_l9`'s deliberate-wait teaching moment); most
levels plausibly solve within 1-3 loops once understood. Rough estimate:
**20-35 minutes** for a first-time playthrough of all 26 levels, including
retries and the two "learn a new mechanic" pauses per chapter. This is a
design estimate only — not measured, not a real playtest — flagged per
Phase 40's explicit instruction not to fabricate numbers.

### Strongest 5 Levels (and why)
1. **`v3_l24`** (final capstone) — the clearest "my past selves in order
   enable my present self" statement in the whole pool; ties Order+Echo+
   multi-loop into one honest sentence.
2. **`v2_l4`** — still the cleanest single "aha," unchanged since the
   product reboot; the spatial-diversity pass already proved it reads well.
3. **`v3_l2`** — the sharpest "I don't need to do this myself, my Echo can"
   moment: a real detour becomes optional once an Echo exists to cover it.
4. **`v3_l22`** — two genuinely independent commitments (mirrored one-way
   pockets) resolving into one shared door; proves One-Way scales to
   multi-Echo cleanly.
5. **`v2_l11`** (Roles) — the actor-filter idea stated as cleanly as
   possible: "this job can only ever be mine, that one only ever a past
   self's."

### Weakest Remaining Levels / Risks
1. **`v3_l17`** (Moving Obstacle) — the least distinct temporal thought
   in the main campaign (a slow block you route around); kept because
   the mechanic itself was accepted and deserves at least one showing,
   but it is the single most cuttable level if the campaign needs to
   shrink further after real playtesting.
2. **`v3_l12`** (Routes capstone) — three mechanics in one board is right
   at the "test understanding vs. cognitive endurance" line per Phase 23;
   worth a human eyes-on check specifically for this question.
3. **Chapter 4 density** (5 levels) — the largest chapter; if playtesting
   shows Routes drags, `v3_l11` (OR intro) is the most mergeable/cuttable
   candidate since `v3_l12`'s capstone already re-teaches choice implicitly.

### Human Playtest Priority
Play in order starting from `v2_l1`. Pay specific attention at: L4 (does
the first aha land), L9-10 (does Sensor's delayed reaction read as
sensible or confusing), L15 (does the routing capstone feel dense or
rich), L26 (does the final capstone feel like a worthy close).

### V5 Candidate Pool vs. Final Campaign (curation recommendation — NOT wired in yet)
The V5/V5.1 sessions built 14 levels across 4 new mechanic families —
Echo Anchor (`v5_ea1-5`), Signal Inverter (`v5_si1-4`), Sync Node
(`v5_sync1-4`), Temporal Router (`v5_router1-2`) — all reachable today via
the dev-only Prototype Select (F7, `CampaignRegistryV3`), none in the
mandatory `CampaignRegistryFinal` path. This section is the same kind of
curation pass Cuts and Why did for the original 38-level pool, applied to
these 14 against the difficulty metadata added this session.

**Central thought per family** (each genuinely distinct, per BACKLOG.md's
paper evaluation): Anchor = *where* a recording ends, not just that it
existed; Inverter = a Door that wants absence, not presence; Sync = Player
and Echo arriving together, not in sequence; Router = a live decision now
that a later signal inherits.

**Strongest single representative per family** (the level to promote
first if/when this gets wired in — same "pick the sharpest teaching
moment, not every variant" logic as the original selection pass):
- `v5_ea1` (reasoning 2, execution 1, depth 2) — cleanest possible "ends
  inside" statement, no second mechanic competing for attention.
- `v5_si1` (reasoning 2, execution 1, depth 1) — the inversion read in
  isolation, lowest execution cost in the whole V5 pool.
- `v5_sync1` (reasoning 3, execution 2, depth 3) — intro-tier by the V5
  batch's own naming convention, but note it's already denser than either
  Anchor or Inverter's intro — consistent with BACKLOG.md's own caution
  that Sync risks skewing execution/reflex-heavy and belongs mid-late
  campaign, not early.
- `v5_router1` (reasoning 4, execution 2, depth 4) — by far the highest
  temporal_depth in the entire rated pool (26 + 14 = 40 levels); this is
  advanced-tier content even as an "intro," never a candidate for an
  early chapter.

**Recommendation: do not merge into `CampaignRegistryFinal` this pass.**
Two independent reasons, both already on record rather than newly
invented for this writeup:
1. `docs/AUTONOMOUS_QUEUE.md`'s own HUMAN VALIDATION PENDING list already
   flags "Sync/Anchor/Inverter/Sensor/Router rule-learnability from
   layout alone" as unconfirmed. Splicing new mechanics into the
   *mandatory* path changes every future player's first-time
   comprehension experience — exactly the kind of human-only gate
   CLAUDE.md says must never be faked, and the existing 26-level campaign
   has not yet had that gate cleared either (see Human Playtest Priority
   above). Wiring in unvalidated content ahead of validating the
   existing content would compound the open risk, not reduce it.
2. Difficulty math: the current campaign has zero levels above
   temporal_depth 3 area outside the deliberate final capstone
   (`v3_l24`, depth 4). `v5_router1`/`v5_router2` (depth 4) and
   `v5_sync4` (depth 4) are already at or past that ceiling as "intro"
   material for their own families — they read as end-of-campaign or
   optional/advanced content, not as insertable mid-campaign levels,
   without a real pacing redesign this pass didn't attempt.

**If/when promotion is approved:** treat this exactly like the existing
12-level optional/advanced bucket — the 14 V5 levels are already fully
playable and already non-mandatory, so no further action is needed to
keep them "cut but not lost." A future **Chapter 7 — NEW SIGNALS**
(working title) built from `v5_ea1`, `v5_si1`, and `v5_sync1` as the
three intro-tier picks, with the remaining 11 combo/capstone levels
following the same "earn a slot or stay optional" scrutiny the original
12-level cut list applied, is the shape a future promotion pass should
take — but that pass needs its own human validation first, not a
carried-over assumption from this one.

---

# ECHO LOOP — Campaign v2 (Product Reboot) + Campaign v3 (Prototype Pool)

Campaign v1 (L1-L20, still present under `levels/data/` and playable via
`CampaignRegistryV1` for regression/reference) received explicit human
product feedback: boring, repetitive, too many levels teaching the same
Plate+Door idea with objects repositioned, weak visual identity, weak
silhouettes. This document is the reboot: the v1 autopsy, the two new
mechanics selected, and the new Campaign v2 level list.

## Campaign v1 Autopsy

| Level | Core idea | Verdict | Reason |
|---|---|---|---|
| L1 | move + reach Exit | **KEEP** | Foundational, irreplaceable. |
| L2 | loop/reset is safe | **KEEP** | Foundational. |
| L3 | that is my old movement | **KEEP** | Foundational, the actual "oh" moment. |
| L4 | first cooperation (Plate+Door) | **KEEP, rebuilt** | The real idea; every other v1 level was a variation of this exact template. Kept as the concept, rebuilt with new geometry. |
| L5 | Plate duration | **CUT** | L4 clone with the plate moved closer to spawn. No new thought. |
| L6 | route variation (obstacle) | **CUT** | L4 clone with one wall added. |
| L7 | simultaneous intentions (2-plate AND) | **MERGED into L4 lineage** | Real idea (two conditions at once), but same rectangle-template geometry. Concept reused in Campaign v2 with new geometry, not a dedicated level. |
| L8 | two-Echo (2-plate AND, no coverage) | **CUT** | Structurally identical to L7 with coverage removed. |
| L9 | first deterministic hazard | **KEEP, rebuilt** | Real new idea (the world has its own clock). |
| L10 | L4 + L9 chained | **CUT** | Two prior levels concatenated, not a new idea. |
| L11 | staged gates (2x Plate/Door in series) | **REBUILT** | Real structural idea (sequential dependency), worth one strong level in a new spatial archetype instead of the rectangle-divider template. |
| L12 | split path, dual Echo AND-gate | **CUT** | L6+L8 combined; still not a new decision. |
| L13 | convergence (AND-gate + immediate hazard) | **CUT** | Marginal variant of L9/L10. |
| L14 | staged gates + hazard capstone | **CUT** | Thin capstone-of-a-capstone, already flagged in the v1 audit. |
| L15 | split path + hazard | **CUT** | Already the weakest v1 level per the prior audit; confirmed cut this pass. |
| L16 | Echo-only Plate, introduced alone | **KEEP, rebuilt** | Genuinely new decision (WHO can act, not just where/when). Was a literal L4 clone geometrically — rebuilt. |
| L17 | Echo-only + duration | **CUT** | Same geometry pattern again. |
| L18 | dual-actor gate (Echo-only + Player-only) | **KEEP, rebuilt** | Strong idea (specialized roles, neither substitutes for the other) — rebuilt with new geometry. |
| L19 | Echo-only + hazard | **CUT** | Marginal capstone variant. |
| L20 | dual-actor + hazard capstone | **CUT** | Everything at once; redundant with L18. |

**Result**: of 20 levels, 5 concepts were genuinely load-bearing (move,
loop, observe, cooperate, hazard) plus 2 more worth keeping (actor
identity, dual roles). The other 13 were geometric variations of the same
2-3 templates — exactly the human feedback ("twenty levels amplified
repetition instead of proving depth").

## New Mechanics Explored

Evaluated against GAME.md's content test (new temporal decision / Echo
interaction / predictable / readable / several distinct puzzles / worth
the mental load): toggle-latch, timed window/pulse, one-way gate, moving
deterministic hazard, sequence switch, moving platform.

**Selected (2):**

- **ToggleSwitch** (`interactions/toggle_switch.gd`) — flips once on the
  first compatible actor and STAYS flipped until loop reset, regardless
  of continued occupancy. New temporal decision: **ORDER**, and "a brief
  action is enough" instead of "hold this the whole time." An earlier
  self can permanently (for the loop) change the environment for a later
  self. Combines with the existing AND-gate on Doors exactly like Plate
  does (same `activated`/`deactivated` interface).
- **TimedWindowGate** (`hazards/timed_window_gate.gd`) — a small pad
  that, when touched, opens a gate for a fixed deterministic number of
  ticks, then auto-closes regardless of occupancy. New temporal
  decision: **OPPORTUNITY WINDOW** — an Echo creates a window the live
  Player must arrive within, generously (4s default), never
  frame-perfect. Entirely tick-driven (`set_tick()`, same pattern as
  `TimedLaser`), so it never depends on wall-clock and stays exactly
  replayable.

**Rejected:**
- *Moving deterministic hazard* — real idea, but meaningful
  implementation/testing cost for this session; `TimedLaser` (static,
  phase-based) already covers "the world has its own clock" well. Left
  as a strong BACKLOG candidate for a future mechanic generation, not
  attempted this pass to keep the reboot's actual new surface small and
  well-tested.
- *One-way gate* — mostly a spatial/geometry rule, not a new temporal
  decision; the route-commitment idea it offers is already reachable
  through level layout (a corridor a Door only makes sense to traverse
  one way) without new code.
- *Sequence switch* — subsumed by using two `ToggleSwitch`es in an
  explicit order; no separate primitive needed.
- *Moving platform* — explicitly flagged as risky to Echo trajectory
  trust (changed geometry vs. a recorded trajectory); rejected per the
  brief's own guidance.

## Campaign v2 — Level List

Registered in `levels/campaign_registry_v2.gd`, the new default player
path (`levels/scenes/main.tscn` now boots into Campaign v2). Campaign v1
remains fully intact and testable via `levels/campaign_registry.gd` /
its existing scenes and tests — nothing was deleted.

- **L1 — Move** — I can move, and I can reach the Exit. *(open room)*
- **L2 — Loop** — time resets, and that's safe. *(open room)*
- **L3 — Echo** — that is my own past movement, replaying exactly. *(open diagonal room)*
- **L4 — Cooperation** — my past self can hold something open while I go elsewhere. *(side pocket — a walled alcove notched into the room, entered from one side)*
- **L5 — Latch** — a brief touch is enough; my past self doesn't have to stay. *(open field + central obstacle — small toggle room up top, one large lower field with a detour block)*
- **L6 — Order** — I need to flip this before I flip that; sequence, not just occupancy. *(obstacle route)*
- **L7 — Window** — my Echo creates a window that only stays open for a while; I have to be there in time. *(corridor pinch)*
- **L8 — Two Jobs** — two different past selves, two different jobs, open at once. *(crossroads — a vertical spine wall splits the upper room into twin chambers, one Toggle each)*
- **L9 — Hazard** — the world has its own rhythm; I read it and cross when it's safe. *(timing corridor)*
- **L10 — Who** — the exact same spot does nothing for me live, but works for my Echo. *(split path — an off-center block forces a route choice to an off-center plate)*
- **L11 — Roles** — one job can only ever be mine, live; another can only ever be a past self's. *(zigzag ledges — two offset diagonal ledges, not a single centered wall)*
- **L12 — Capstone** — Toggle + Window together, once, in one board. *(corridor pinch, staged)* — simplified from three combined systems to two (dropped the trailing hazard) after a density review found three-at-once tested object-count tolerance more than understanding; Toggle+Window is the newer, more novel pairing and better tests whether the reboot's two new mechanics actually combine.

### Spatial diversity pass (post-launch refinement)
The initial Campaign v2 build technically shipped 12 levels but L4/L5/L8/L10/L11
all reused the same silhouette: rectangle + horizontal divider + off-center
interactable + Door in the gap + Exit below. Screenshot review confirmed they
were not reliably distinguishable by geometry alone. Each was rebuilt to a
distinct spatial archetype (noted above) while preserving its central
temporal idea — same mechanic, same lesson, different room. L1-L3, L6, L7, L9
were reviewed and kept as-is (already distinct: open room / obstacle route /
corridor pinch / timing corridor). No mechanic was added or removed from the
level grammar; this was geometry-only.

## Campaign v3 — Breadth-First Prototype Pool

Built during an explicit "build first, curate later" session: six new
gameplay primitives (see GAME.md/TECH.md), 12 prototype levels, and a
Mechanic Lab. **None of this is shipped content.** `main.tscn` still boots
into Campaign v2; v3 is reachable only via the dev-only Prototype Select
(F7) and the Mechanic Lab (F8) — see `levels/campaign_registry_v3.gd`.
No CampaignProgress entries, no unlock/completion state, no save
interaction. Quality bar was explicitly "playable and demonstrates its
idea," not final polish — do not judge these levels by v2's bar.

- **v3_l1 — Sensor Intro** — a delayed EVENT: touching a pad opens a gate
  some ticks later, not immediately (distinct from Plate/Toggle/Window).
- **v3_l2 — Sensor + Echo** — a past self's crossing pre-opens the gate;
  the live Player skips the detour and takes the fast route.
- **v3_l3 — One-Way Intro** — a directional wall: passable one way,
  solid the other. No hidden rule — an arrow shows the allowed direction.
- **v3_l4 — One-Way + Echo** — a past self commits through the one-way
  (irreversible that loop) to flip a switch; live Player takes the
  direct route the committed self can no longer use.
- **v3_l5 — Moving Laser Intro** — a slow deterministic sweep; timing +
  position matter together, not just a fixed phase like TimedLaser.
- **v3_l6 — Moving Laser + Job** — an Echo does an unrelated switch job
  while the live Player reads and times the sweep.
- **v3_l7 — Sequence/Order** — two switches gate one door, but the second
  is locked until the first is active: order, not just occupancy.
- **v3_l8 — Sequence + Echo** — the ordering plays out across two loops.
- **v3_l9 — Manual Commit** — a deliberately long loop where the useful
  action finishes early; the "End Loop" HUD button skips the dead wait.
- **v3_l10 — Undo Echo** — a standard Echo-only puzzle explicitly meant to
  be played with the "Undo Echo" HUD button available as a recovery tool
  instead of a full restart.
- **v3_l11 — OR Gate** — either of two switches opens the shared door: a
  genuine route CHOICE instead of a requirement to do both (AND).
- **v3_l12 — Capstone v3** — Sequence + One-Way + Sensor combined in one
  board, testing whether the new primitives compose without confusion.

### Breadth-Pass-2 Additions (v3_l13-v3_l26)
A second "build first, curate later" session, prompted by the first
session's own final report listing several ideas as deferred/untested.
Adds three new hazards (RotatingHazard, CyclingWall, MovingObstacle — see
GAME.md), then 14 more levels exercising them plus deeper coverage of
Sensor/One-Way/Sequence/OR and a 3-Echo readability test. Prototype
Select (F7) now groups levels by family (SENSOR, ONE-WAY, ROTATING, etc.
— see `CampaignRegistryV3.group_for()`) since the flat list outgrew a
single grid.

- **v3_l13 — Rotating Intro** — a slow arm sweeps a fixed pivot; "which
  side is safe" changes shape, not just position (vs. MovingLaser's line).
- **v3_l14 — Rotating + Job** — an Echo does an unrelated switch job while
  the live Player times the rotating arm.
- **v3_l15 — Closing Wall Intro** — a solid barrier opens/closes on its
  own schedule, unlinked to any Plate/Toggle/Sensor.
- **v3_l16 — Closing Wall + Job** — same twin-chamber structure as l14,
  with a Cycling Wall instead of a rotating hazard.
- **v3_l17 — Moving Obstacle Intro** — a solid (non-lethal) block the
  Player must route around/wait out.
- **v3_l18 — Sensor + Window Combo** — two EVENT TIME mechanisms chained:
  the Sensor's delayed gate leads to a Window's immediate one.
- **v3_l19 — Sensor (Echo-Only)** — the sensor pad only responds to Echo
  crossings; the live Player standing on it does nothing, forcing genuine
  reliance on a past self rather than convenience.
- **v3_l20 — One-Way Loop** — TWO one-ways (entry + exit) form a true
  pass-through circuit, not a dead end: distinct from v3_l4's commitment.
- **v3_l21 — One-Way + Sensor** — a one-way commits the Player into a dead
  end containing a Sensor pad; the delayed gate opens on the outside.
- **v3_l22 — One-Way, Two Echoes** — mirrored left/right one-way pockets,
  each with a Toggle, AND-gating one door — two independent commitments.
- **v3_l23 — Order, Three Steps** — A before B before C, all gating one
  door (AND) — order chains beyond the original two-step proof.
- **v3_l24 — Order + Echo Split** — the three-step chain spread out to
  favor (not force) a multi-loop solve.
- **v3_l25 — OR, Real Tradeoff** — a fast Toggle route vs. a slower
  Echo-only Plate route, either sufficient (OR) — genuine alternative
  solutions with different costs, not two identical options.
- **v3_l26 — Advanced 3-Echo** — three Toggles in three corners, one
  AND-gated door: the practical readability ceiling test for simultaneous
  Echo count (see BACKLOG.md's Multi-Echo Complexity finding).

### Anomalous Echo Sandbox (dev-only, NOT in Prototype Select)
`levels/experiments/anomalous_echo_lab.tscn` (F5): injects one
hand-authored (not recorded) `PackedVector2Array` with a deliberate pause
spliced in, next to a normal recording, proving the mechanism for a
future "anomalous Echo" story beat is free — see BACKLOG.md's Story
entry. Deliberately excluded from the Prototype Select grouping so it
never gets stumbled into casually.

### Mechanic Lab
`levels/scenes_lab/mechanic_lab.tscn` (F8): every mechanic — old and new —
placed in one walkthrough for fast isolated testing, including a live
Plate->Door AND-gate demo and (breadth-pass-2) a persistent-Toggle
sandbox pocket, RotatingHazard, CyclingWall, and MovingObstacle.
Development tooling only, not a player mode.

### Debug Timeline Inspector (dev-only)
`ui/debug_timeline_inspector.gd` (F6): read-only tick/loop/Echo/hazard
state overlay for any currently running level — see TECH.md.
