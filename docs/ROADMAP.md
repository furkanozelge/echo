# ECHO LOOP — Roadmap

Only the current milestone, an earlier blocker, or a tiny prerequisite is active scope.

Legend: `[ ]` pending · `[~]` active · `[x]` verified · `[H]` human validation needed

## Campaign Curation / Validation (current — supersedes the breadth-expansion milestone below)
The gameplay toolbox is broad enough — this is explicitly NOT the current job anymore. The
38-level Campaign v2 + v3 prototype pool has been curated into a 26-level candidate final
campaign: `CampaignRegistryFinal` (`levels/campaign_registry_final.gd`), now what `main.tscn`
boots into. See `docs/CAMPAIGN.md`'s "Campaign Curation" section for the full evaluation,
mechanic-role decisions, chapter structure, and cut list.

- [x] all 38 candidates evaluated, mechanic roles assigned (CORE/SECONDARY/ADVANCED/MASTERY-ONLY/
  EXPERIMENTAL/CUT — see CAMPAIGN.md)
- [x] candidate campaign assembled: 26 levels, 6 chapters, reusing existing (already-tested) scene
  files by selection/reorder — no new geometry authored this pass
- [x] repetitive/weak content identified and excluded (12-level optional/advanced bucket, still
  reachable via dev Prototype Select — not deleted)
- [x] progression links verified: every mechanic still has an introduction + exploration +
  combination within the selected 26
- [x] difficulty/Echo-count curve structured (design estimate, not measured — see CAMPAIGN.md)
- [x] technical smoke: clean import, full suite, real campaign boot, dev shortcuts (F5-F9) unaffected
- [ ] **second cut/review pass** — CAMPAIGN.md already flags 3 specific risk levels
  (`v3_l17`, `v3_l12`, Chapter 4 density) for a human eyes-on second look; not yet re-cut
  autonomously since that requires actually playing them, which is a human gate
- [H] fun / visual approval / real-device feel — all still open, unchanged

Campaign v1, Campaign v2 (`CampaignRegistryV2`), and the full v3 prototype pool
(`CampaignRegistryV3`) all remain completely intact for reference and dev access (F7 Prototype
Select, F8 Mechanic Lab) — nothing was deleted, only re-sequenced for the live player path.

## Product Reboot (supersedes the M8-forward milestone order below)
Explicit human product verdict: Campaign v1 (L1-L20) was boring, repetitive, and visually
uncompelling — "twenty levels amplified repetition instead of proving depth." This triggered a
reboot, not incremental polish: see `docs/CAMPAIGN.md` for the full v1 autopsy and Campaign v2
design. Campaign v1 remains intact (`CampaignRegistry`, `levels/scenes/`, `levels/data/`) for
reference/regression but is **no longer the live player path**. Campaign v2
(`CampaignRegistryV2`, `levels/scenes_v2/`, `levels/data_v2/`) is now what `main.tscn` boots into.
M10 production-readiness work is explicitly paused — product quality took priority over
continuing the milestone number sequence, per this session's explicit instruction.
Human product-quality gates (fun, variety, first-time comprehension, visual approval) remain
open regardless of any technical milestone being "complete" below.

## Breadth-First Prototype Expansion (this session — build first, curate later)
Explicit human instruction: stop polishing the existing 12-level Campaign v2 and instead build
out the full gameplay possibility space — remaining mechanics, hazards, control ideas, mastery
systems, and a broad prototype level pool — before any further curation. Campaign v2 is
untouched and remains the live default (`main.tscn`). New work lives in a separate, clearly
non-shipping prototype pool: `CampaignRegistryV3` (`levels/data_v3/`, `levels/scenes_v3/`, 12
levels) plus a Mechanic Lab (`levels/scenes_lab/mechanic_lab.tscn`), both reachable only via
dev-only keys (F7/F8) from the campaign controller — no CampaignProgress/save interaction.
Six new gameplay primitives (Sensor Gate, One-Way Gate, Moving Laser, sequence/order via
`requires_before`, OR-gate door logic, manual loop commit, undo last Echo — see GAME.md/TECH.md),
plus lightweight mastery tracking (Echo par, no-death). Moving platforms and pushable boxes were
evaluated and explicitly rejected at the design stage (see BACKLOG.md) rather than built, because
both conflict with the "Echo reproduces the recorded visible trajectory" invariant.

**Breadth Pass 2** (explicit follow-up instruction: finish the toolbox before curating): three
more hazards (RotatingHazard, CyclingWall, MovingObstacle — all ACCEPTED, re-evaluating the
Moving Platform/Pushable Box rejection revealed EchoPlayback has NO solid collision at all, which
makes tick-pure moving/cycling solids provably safe rather than merely probably safe), Personal
Bests + level-specific challenges (ACCEPTED, built), one Timeline Readability aid kept out of five
evaluated (final-position marker), a persistent-Toggle sandbox experiment (PROTOTYPED AND
REJECTED — even `full_restart()` doesn't clear it as implemented, confirming the mental-model
concern), an Anomalous Echo dev sandbox (mechanism ACCEPTED/free, product usage DEFERRED to a
later pacing decision), a Daily Challenge proof-of-architecture (DEFERRED as a product feature),
an endless/procedural evaluation (DEFERRED — authored levels remain superior), 14 more prototype
levels (v3_l13-v3_l26, total pool now 12 v2 + 26 v3 = 38 candidate levels), a dev-only Debug
Timeline Inspector (F6), and family-grouped Prototype Select navigation. See docs/BACKLOG.md for
every individual verdict. The next session's job is now genuinely campaign
curation/playtest/promotion across this expanded pool — see STATUS.md's Next Recommended Step.

## M0 — Godot Foundation
Goal: clean project Claude can run/test.

- [x] create/inspect Godot 4.7.x project
- [x] standard Godot + GDScript, not .NET
- [x] portrait-first mobile project settings
- [x] Mobile renderer
- [x] basic folder structure
- [x] minimal gameplay scene
- [x] safe-area-ready UI root
- [x] lightweight headless test runner
- [x] CLI parse/import smoke check if Godot executable is available
- [x] Git ignore for `.godot/` and build outputs if repo uses Git

Exit:
- project opens/runs or passes available headless smoke check;
- no parse errors.

Do not add gameplay systems beyond what foundation needs.

## M1 — Player Feel
Goal: one-finger movement worth building on.

- [x] input abstraction
- [x] relative-drag/floating touch movement
- [x] desktop test fallback
- [x] simple wall collision
- [x] simple Player visual
- [x] tunable speed/deadzone/radius
- [ ] no obvious corner jitter/sticking (needs eyes-on/play testing, not just headless run)
- [H] real-phone thumb occlusion/feel validation

Safe autonomous work may continue if implementation is reversible, but final control choice remains human-validated.

## M2 — Loop / Retry
Goal: reliable game rhythm.

- [x] fixed tick authoritative loop clock
- [x] explicit session states
- [x] loop-end reset
- [x] current-loop death/retry (retry mechanism implemented + dev-key triggered; no hazard exists yet to trigger it for real — that's M3)
- [x] full restart
- [x] minimal timer/progress
- [x] temporary fast loop-reset feedback
- [x] repeated-reset state-leak tests

Exit: resets are fast and technically consistent.

## M3 — Exact Echo
Goal: prove the central promise.

- [x] record resolved Player trajectory every physics tick
- [x] discard current recording
- [x] commit immutable recording
- [x] exact Echo playback by tick
- [x] no Player↔Echo solid collision
- [x] no Echo↔Echo solid collision
- [x] committed Echoes survive current-loop death
- [x] full restart clears Echoes
- [x] basic Echo visual
- [x] golden exact-playback test

Hard gate:
**no feature expansion while Echo drift/replay inconsistency exists.**

## M4 — First Aha Puzzle
Goal: turn replay tech into a game.

Implement only:
- [x] Pressure Plate
- [x] Door
- [x] Exit
- [x] one Echo-required puzzle
- [x] minimal causal feedback

Puzzle:
past Player route activates plate; Echo repeats it; current Player uses opened route and reaches Exit.

- [H] first-time player understands the idea with minimal/no explanation

If comprehension fails, redesign before adding mechanics.

## M5 — 10-Level Core Validation
Goal: answer whether the mechanic has enough depth.

Use mostly:
- movement;
- Loop;
- Echo;
- plate;
- Door;
- Exit.

Progression target:
- [x] L1 movement
- [x] L2 loop
- [x] L3 observe Echo
- [x] L4 first cooperation
- [x] L5 plate-duration/timing
- [x] L6 route variation
- [x] L7 simultaneous intentions
- [x] L8 first 2-Echo concept
- [x] L9 first simple deterministic hazard
- [x] L10 combination

- [ ] record simple playtest observations
- [H] testers voluntarily continue / mechanic feels worth expanding

Hard product gate:
Do not solve repetition by dumping many mechanics into the game.

## M6 — Core Vertical Slice Polish
Goal: make validated core feel intentional/premium.

- [x] Player/Echo final-ish visual language
- [x] loop transition
- [x] death feedback
- [x] interaction feedback
- [x] completion feedback
- [x] basic audio identity
- [x] light haptics where available
- [x] HUD cleanup
- [x] aspect-ratio/safe-area pass (also fixed a real bug: bogus `DisplayServer.get_display_safe_area()` values pushing the HUD off-screen)
- [x] mobile performance pass
- [x] dedicated visual-design/UX redesign pass (Player/Echo/Plate/Door/Exit/laser/HUD) — technically finished, self-verified via screenshots against DESIGN.md's screenshot test. Superseded: this pass's neon/glow direction was itself rejected by later human feedback (see below) and replaced.
- [x] visual DIRECTION RESET (Player/Echo/Plate/Door/Exit/laser/HUD, DESIGN.md rewritten) — following explicit human feedback that the pass above still read as neon/sci-fi. Technically finished, self-verified via screenshots against the rejection criteria (no longer reads as sci-fi/space/neon). This is still only technical completion, not the gate below.
- [H] **visual/readability quality approved by the developer** — neither redesign pass above is this gate. Do not mark this checked without explicit developer sign-off on the CURRENT (minimalist) direction.
- [H] readability/feel validation on real devices

## M7 — Level Pipeline
Goal: new normal levels without new code.

- [x] reusable object scenes (`DataLevelRunner` + `interactions/*`, `hazards/timed_laser.tscn` reused as-is)
- [x] typed level data/resources (`levels/data/level_definition.gd` + divider/plate/laser sub-resources, `.tres` per level)
- [x] stable level IDs (`LevelDefinition.id`, validated unique across the shipped set)
- [x] level load/reset flow (unchanged `LevelRunner`/`GameSession` contract; `DataLevelRunner` only builds geometry from data)
- [x] validation for invalid level data (`LevelDefinition.validate()` + `tests/test_level_definitions.gd`)
- [x] convert/create levels through pipeline (L1-L10 migrated; L11-L15 authored directly as data, zero new GDScript per level — this is the pipeline's actual proof)
- [x] only build editor conveniences after demonstrated authoring pain (none built; none needed yet)

Exit: typical new level is data/layout work, not programming. **Met** — L11-L15 required no new GDScript.

## M8 — Campaign Alpha
Goal: real progression, not level count vanity.

- [x] early bounded batch: L11-L15, each with one new structural combination of the existing grammar (not a new mechanic)
- [x] define mechanic introduction order — `docs/CAMPAIGN.md` has the full campaign ORDER (`levels/campaign_registry.gd`), separate from stable level IDs
- [x] build a meaningful campaign batch — 20 levels total (L1-L20); see `docs/CAMPAIGN.md` for the L1-L15 audit (15 kept, 0 cut, 1 reordered) and L16-L20's central ideas
- [x] local level progression/save — `core/campaign_progress.gd`, versioned local JSON, corrupt/missing-safe, dev-only reset
- [x] lightweight level select — `ui/level_select.gd`/`.tscn`, minimal generated grid, no world map/currencies
- [ ] structured playtesting
- [ ] cut weak/redundant levels — L15 reordered to the end as a candidate rather than cut this session; a real cut needs playtest evidence
- [x] introduce new mechanics only when temporal value is proven — explicitly authorized this session; `docs/CAMPAIGN.md` documents the GAME.md content-test evaluation. Justified: actor-restricted Pressure Plate (`PressurePlate.actor_filter`).

No arbitrary 100-level commitment yet. Design-depth note: the grammar has produced 20 levels
across two mechanic generations; further expansion without playtest evidence would very likely
repeat an already-taught lesson — flagged as an `[H]` item, not decided autonomously.

## M9 — Mastery / Retention
Only after first completion is strong.

Evaluate before building:
- Echo par;
- no-death clear;
- level-specific challenges;
- personal bests.

Implement the smallest system that rewards genuinely fun mastery.

## M10 — Mobile Production Beta
- [H] representative Android devices — needs an actual device.
- [H] representative iPhones/iPads as applicable — needs an actual device.
- [x] cutouts/safe areas — `SafeAreaRoot` (with the plausibility-fallback fixed earlier) now
  wraps both the gameplay HUD and level select; not yet confirmed on a real notched device.
- [x] different refresh rates — audited: all puzzle-critical state (`LoopClock`, Echo record/
  playback, `TimedLaser`, Plate/Door) is driven by `_physics_process` at the fixed tick, nothing
  reads render-frame delta; not tested on an actual 90/120 Hz device.
- [x] suspend/resume — tree pauses on focus-out/background, unpauses on focus-in/resume; see
  `docs/TECH.md`'s App Lifecycle section.
- [ ] audio interruption — not addressed this session; the tree-pause stops audio processing
  along with everything else, but no explicit handling for OS-level audio session interruption
  (e.g. an incoming call) was added.
- [x] save migration/versioning — `CampaignProgress` v1→v2 migration + unknown-id sanitization.
- [x] performance/memory — hot-path skim + a repeated-retry/repeated-transition stress test; no
  accumulation found. Not measured on real device hardware.
- [x] accessibility pass — baseline: Player/Echo already distinguished by fill vs. outline (not
  color alone), actor-filter reuses that same language, TimedLaser already differs by weight not
  just color; touch targets resized to ~100x44 (Restart/Levels) and level-select buttons are
  110x64. No settings screen added — nothing yet needs one.
- [x] crash/error review — L1, L4, L8, L9, L10, L16, L18, L20 all boot/run with zero stderr.

No known core timeline/progression blocker at exit. Human/real-device items above remain `[H]` —
this session made the build safe to test on a device, it did not perform that testing.

## M11 — Business Model
Decide late, after game quality/session behavior is understood.

Possible:
- premium;
- free + remove ads;
- cosmetics;
- optional rewarded ads.

Never sell puzzle-solving power.

Keep ads/IAP/services isolated from gameplay.

## M12 — iOS + Android Release
- [ ] Android export/signing/package setup
- [ ] iOS export/Xcode/signing/bundle setup
- [ ] privacy/store compliance
- [ ] versioning
- [ ] icon/store art
- [ ] screenshots/video
- [ ] final device QA
- [ ] internal/staged release
- [ ] launch checklist

Human credentials/account actions are not autonomous Claude gates.

## Quality Gates Override Schedule
Never push forward through:
- Echo drift;
- reset leakage;
- poor/unstable touch movement;
- unreadable Player/Echo distinction;
- slow retry;
- hidden puzzle-critical state.
