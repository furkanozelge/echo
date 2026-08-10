# ECHO LOOP — Campaign Structure & Audit

Campaign ORDER lives in `levels/campaign_registry.gd` (`CampaignRegistry.ORDER`) and is
deliberately separate from each level's stable `LevelDefinition.id` — reordering the campaign
never means renaming a level file, a `.tres`, or a test.

## Current Order

1-10: `l1`-`l10` (unchanged — this was already the intended teaching order: move, loop, observe
Echo, first cooperation, duration, route, simultaneous, two-Echo, hazard, combination).
11-14: `l11`-`l14` (staged gates, split path, convergence, staged-gates-and-hazard).
15-19: `l16`-`l20` (the new actor-filter arc — see below).
20: `l15` (moved to the very end; see audit).

## L1-L15 Audit (Phase 5)

Classification: **KEEP** unless noted.

- **L1-L10**: KEEP, unchanged. These are the proven 10-level core validation set; nothing about
  them is redundant with anything added since. No reordering — the existing sequence already
  matches GAME.md's target teaching order almost exactly.
- **L11 Staged Gates**: KEEP. Genuinely distinct from L8 (sequential dependency across two
  separate gates, not one simultaneous AND).
- **L12 Split Path**: KEEP. Genuinely distinct from L6 (single detour) — forces two *separate
  loops* down two different routes to jointly satisfy one AND gate.
- **L13 Convergence**: KEEP. Distinct from L10 (plate/door then hazard in separate rooms) —
  here the AND-gate and the hazard crossing must both resolve in the same short stretch.
- **L14 Staged Gates + Hazard**: KEEP as the campaign's hazard-capstone. Legitimate: it's the only
  level combining staged (sequential) gating with a hazard tail.
- **L15 Split Path + Hazard**: REORDER (moved to the end, position 20) rather than cut. Flagged in
  the prior session as structurally close to L14 (both are "gate combo + a trailing hazard"), and
  close to L10 in spirit (single AND-gate + hazard). It's not wrong or broken — the two-loop
  route-choice requirement is real — but next to L14 it reads as a variation rather than a new
  lesson. Rather than delete a working, tested level for marginal campaign-density gain, it's
  moved to the very end as a bonus/optional finale for players who want one more of this shape,
  after the campaign has already taught something new in every other slot. Revisit for an actual
  CUT once real playtest data exists.

Net effect: 15 kept, 0 cut, 1 reordered. The campaign is 15 meaningful lessons in sequence,
plus one optional bonus level at the tail.

## Mechanic Decision (Phase 6)

Evaluated against GAME.md's content test. Candidates considered from `BACKLOG.md`'s Interaction
Expansion list: Player-only switch, Echo-only switch, toggle switch, timed sensor/gate,
one-way gate.

**Chosen: actor-restricted Pressure Plate** (`PressurePlate.actor_filter`: ANY / PLAYER_ONLY /
ECHO_ONLY). Player and Echo already arrive via structurally distinct signals (`body_entered` vs.
`area_entered`), so this was the smallest possible primitive — no new node type, no new
collision layer, no new reset contract.

New temporal decision it creates: **occupancy is no longer enough — WHO stands here matters.**
Previously any Plate could be satisfied by either a live Player or a committed Echo; a puzzle's
only two knobs were *where* and *when*. An actor-restricted Plate adds a third knob, *who*, and
it's non-negotiable: an ECHO_ONLY plate structurally cannot be triggered by the live Player no
matter how they stand on it, and vice versa for PLAYER_ONLY. This directly satisfies GAME.md's
content test: it's a new decision, it's defined entirely in terms of Echo identity, it's
predictable (same reliable occupancy detection, just filtered), it's visually legible (reuses the
Player's solid-fill mark and the Echo's outline mark as the in-plate indicator — no new visual
language), and it supports several distinct levels (L16-L20) without becoming its own mini-game.

Timed sensor/gate and one-way gate were considered and set aside: both would have needed either
a new node type or a new reset-contract case, for a temporal decision (a route that literally
requires the game's own clock to be at a certain phase — the Content Test's item 2, "interacts
meaningfully with Echoes") that TimedLaser already partially covers.

## L16-L20 (Phase 7/8)

Each introduces the actor filter in one clean step, per Phase 7's A→B→C→D sequence.

- **L16 Echo-Only, Introduced Alone**: an exact clone of L4's proven geometry, with the one Plate
  set to ECHO_ONLY. Central thought: *"I did the exact same thing my Echo will do later, and
  nothing happened — this job isn't mine to do live."*
- **L17 Echo-Only + Duration**: the ECHO_ONLY plate sits close to spawn and far from the Door
  (L5's geometry), so a brief tag isn't enough. Central thought: *"not just an Echo — an Echo
  that holds long enough."*
- **L18 Dual-Actor Gate**: one ECHO_ONLY plate (far) and one PLAYER_ONLY plate (wide, covering
  the Door approach, L7's coverage trick) jointly gate the same Door. Central thought: *"this job
  is only ever mine to do live; that job can only ever be done by a past self — neither
  substitutes for the other."*
- **L19 Echo-Only + Hazard**: the ECHO_ONLY plate opens the Door; a TimedLaser guards the final
  approach to Exit. Central thought: *"my past self's specialized job unlocks the path; my
  present self still has to read the world's own clock to finish it."*
- **L20 Capstone**: L18's dual-actor gate plus L19's hazard tail — everything learned, no new
  rule. Central thought: *"I can combine what I've learned without learning anything new."*

## Design-Depth Note

The Plate/Door/Echo/TimedLaser/actor-filter grammar has now produced 20 levels across two
mechanic generations. A further expansion beyond L20 without playtest evidence would very likely
either repeat an already-taught lesson or need a genuinely new primitive — this is flagged as an
`[H]` item in ROADMAP.md rather than decided autonomously.
