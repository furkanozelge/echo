# Autonomous Development Queue

Working document, not product documentation. Rewritten as it goes stale.

## MODE: DESIGN ONLY (explicit human instruction, current)
Gameplay/levels/campaign/difficulty/progression are FROZEN. No new
mechanics, no new levels, no CampaignRegistryFinal changes for gameplay
reasons, no V5 content expansion. Only presentation work belongs in this
queue until a human reviews the V6 visual rebuild. See STATUS.md's
Active Milestone and DESIGN.md's "V6 Visual Rebuild" section.

## NOW
(empty — pass 1 committed, see DONE below)

## NEXT (design-only, in rough priority order)
- Extend the V6 silhouette/hierarchy language to the objects NOT touched
  in pass 1: Toggle, Sensor, OneWay, TimedWindow, and the hazard family
  (RotatingHazard/CyclingWall/MovingObstacle) — all still using their
  pre-rebuild geometry.
- Give Echo Anchor/Signal Inverter/Sync Node/Temporal Router a real
  bespoke visual pass (Phase 39-42 of the brief) — currently they still
  rely on the shared ActorMark motif from the prior design era, not a
  V6-native treatment.
- Settings: replace the default-Godot `CheckButton` toggles with a
  custom-drawn control matching the rest of the game (Phase 56). Needs
  new theme icon textures or a custom Control — bigger lift than the
  pass-1 items, deferred deliberately, not an oversight.
- HUD icon chrome (End Loop/Undo/Pause circular containers) — Phase 50
  asks whether the circular container is even needed; not yet evaluated.
- CampaignComplete + mastery presentation (Phase 57-59) — untouched.
- A second full critique-and-refine pass (Phase 108/109): capture a
  fresh contact sheet against the CURRENT (post pass-1) state, rank the
  top remaining offenders, fix the top 5.

## STATE
Pass 1 of the V6 visual rebuild is committed (see DONE below). This is
explicitly NOT approved — a candidate for human visual judgment per the
brief's own Phase 119 ("never self-declare design approved"). The
brief's own required-coverage checklist (Player, Echo, world, Plate,
filtered Plate, Toggle, order lock, Sensor, delayed Sensor, Door,
multi-condition Door, OR Door, causal transfer, Window, OneWay,
TimedLaser, MovingLaser, RotatingHazard, CyclingWall, MovingObstacle,
Echo Anchor, Signal Inverter, Sync, Temporal Router, Exit, HUD, Home,
Level Select, Pause, Settings, mastery, chapter, CampaignComplete) is
only PARTIALLY covered — see NEXT above for exactly what's left.

## BLOCKED
Nothing hard-blocked. All remaining pre-freeze gameplay/campaign work
(second cut/review pass, V5 mechanic learnability, Chapter 7 promotion)
is paused by the explicit freeze, not by a technical blocker — it
resumes once the freeze lifts.

## HUMAN VALIDATION PENDING (informational, not a blocker)
- V6 (new): does the new Player/Echo/Exit silhouette read as intentional/
  premium? Does Level Select now read as a game screen? Is CausalLink's
  removed static line an improvement or does causality now read less
  clearly?
- Everything from before the freeze (Sync/Anchor/Inverter/Sensor/Router
  rule-learnability, campaign fun/comprehension) — unchanged, still open,
  now also paused behind the visual freeze.

## GDSCRIPT / GODOT GOTCHAS (real, non-obvious, worth remembering)
- Lambdas capture local PRIMITIVES (bool/int) by value, not reference —
  reassigning a captured bool inside a lambda never propagates out.
  Arrays/Dictionaries work because they're reference types.
- A typed local variable (or `is ClassName` check) referencing a global
  class that itself references an autoload (e.g. PressurePlate/Door,
  which call GameAudio) forces Godot to eagerly compile that class at
  the REFERENCING script's own parse time — fatal if that script is
  itself a `--script` entry point run before autoloads are registered.
  Fix: compare `node.get_script().resource_path` instead of typed
  vars/`is` in standalone dev scripts.
- New `.gd` files don't always get a `.uid` sidecar from a headless
  `--script` run or `load()` call — that's editor-filesystem-scan
  territory. Harmless (Godot regenerates lazily), not worth chasing.

## DONE — V6 Visual Rebuild, Pass 1 (see git log 72159ed..HEAD)
- Real 15-screenshot BEFORE audit (`dev_tools/design_before/`) before
  any code changes — confirmed the harsh feedback was accurate.
- Player/Echo/Exit/Level-token: one new shared silhouette. First
  revision (symmetric sharp nose + flat back) read as a "play" icon once
  actually zoomed into a real screenshot — caught, fixed with a blunt
  asymmetric second revision. See player_visual.gd's comment.
- Echo: registration-offset trace instead of a scaled-down inner copy.
- Plate: square recessed slab, broken from the Player/Echo diamond
  family (previously read as "a smaller fainter Echo").
- Door: closed-panel color pulled toward wall ink — no longer the
  brightest object on the board.
- Exit: 46px/3px-stroke -> 58px/4px-stroke + faint idle fill (was nearly
  invisible in the before-audit).
- TimedLaser: real emitter posts + near-absent SAFE state, replacing
  literal "laser = red line."
- CausalLink: always-visible line removed entirely, pulse-only.
- Home: bigger wordmark + brand mark (reuses the Player silhouette).
- Level Select: full rebuild — token silhouette + state fill instead of
  numbered buttons with colored borders. Single worst offender found.
- Pause: opaque dialog card removed — quiet typographic menu over the
  dimmed level instead.
- 241/241 tests clean across three checkpoint runs this pass. Zero
  gameplay/timing/level-solution changes.
