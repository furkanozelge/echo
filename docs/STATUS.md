# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
M5/M6/M7 technically complete. M8 (Campaign Alpha) technically complete this session: campaign
structure, local progression/save, level select, an L1-L15 audit, one new justified mechanic
(actor-restricted Plate), and L16-L20. See `docs/CAMPAIGN.md` for the full campaign write-up.
M9+ not started.

## This Session
- **Campaign structure**: `levels/campaign_registry.gd` owns the teaching-order ORDER array,
  kept separate from each level's stable `LevelDefinition.id`.
- **Progression/save**: `core/campaign_progress.gd` — unlocked/completed/current, versioned
  local JSON (`user://campaign_progress.json`), corrupt/missing-safe fallback, dev-only
  `reset_campaign()` (F9). Fully isolated from `GameSession`; a full in-level restart cannot
  touch it.
- **Level select**: `ui/level_select.gd`/`.tscn` — minimal generated grid, locked/unlocked/
  completed states, no world map/currencies/decorative art (visual-restraint instruction this
  session).
- **Campaign flow**: `levels/scenes/main.gd` rewritten as the flow controller — select → play →
  complete → short pause → next unlocked level, looping back to select once the campaign closes.
  Each level is freed and reinstantiated, so nothing leaks between plays.
- **L1-L15 audit**: 15 kept, 0 cut, 1 reordered (L15 moved to the very end — flagged as the
  weakest/most-similar-to-L14, kept as an optional finale rather than deleted). Full reasoning
  in `docs/CAMPAIGN.md`.
- **One new mechanic, explicitly authorized this session**: `PressurePlate.actor_filter`
  (ANY/PLAYER_ONLY/ECHO_ONLY) — the new temporal decision is that occupancy is no longer
  enough, WHO stands on a Plate can matter. Smallest possible primitive (a filter on Player/Echo's
  already-distinct signals, no new node type). L16-L20 introduce and deepen it; capstone at L20.
- **Visual policy honored**: no new visual language — the actor-filter indicator reuses the
  Player's solid-fill mark and the Echo's outline mark. M6 visual/readability gate stays open;
  current direction is still explicitly "temporary working," not approved.

## Last Verified
- `godot --headless --path . --import --quit`: clean throughout.
- `godot --headless --path . --script tests/run_tests.gd`: **133/133 pass**, zero unexpected
  stderr (was 120 at session start; +13 for campaign progress/controller/actor-filter/L16-L20
  validation tests). One expected JSON parse warning appears from the intentional corrupt-save
  test — caught and handled, not a failure.
- Campaign-boot smoke (`--quit-after 1000`) and a direct L20 smoke (700 frames) both clean.
- Real bug found and fixed by the new tests: `CampaignProgress.mark_completed()` didn't update
  `current` when completing the campaign's last level (only updated inside the "there's a next
  level" branch).

## Current Blockers
None.

## Human Validation Pending
- [H] Visual direction approval — explicitly still "temporary working art direction," not final.
- [H] M1 real-phone feel; M4/L4 first-time comprehension; M5/M6/M8 real playtest and structured
  human testing — all still genuinely unchecked.
- [H] Whether the mechanic grammar needs a THIRD generation beyond actor-filter — flagged as a
  real product decision, not something to decide autonomously without playtest evidence.

## Next Recommended Step
Real human playtesting of the full L1-L20 campaign is now the most valuable next step — the
technical/structural work is caught up with what playtesting would actually exercise. Otherwise,
visual direction approval remains open whenever that pass is prioritized.

## Notes
- 2D physics layers: 1 World, 2 PlayerBody, 3 TemporalTrigger, 4 Hazard, 5 EchoSensor.
- `interactions/door.gd`: always `set_deferred("disabled", ...)`, never set synchronously from a
  signal-callback chain.
- Local git repo; not pushed anywhere (per instructions).
