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
