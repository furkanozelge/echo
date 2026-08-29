# Campaign 200 — authoring and verification

The 200-level campaign is **authored by hand** in `chapters/ch01.py` … `ch10.py`.
Nothing here generates levels. The tooling exists so that a level's file is a
DESIGN document rather than a wall of `.tres` boilerplate, and so that a
geometry mistake is a Python error instead of a silently malformed resource.

## The loop

```bash
python3 dev_tools/campaign_200/build.py            # specs  -> engine resources
godot --headless --path . --script dev_tools/verify_campaign_200.gd   # 200/200 solvable?
godot --headless --path . --script dev_tools/audit_campaign_200.gd    # walkable? softlocked?
python3 dev_tools/campaign_200/uniqueness.py       # is any level a repeat?
python3 dev_tools/campaign_200/plots.py            # difficulty / Echo / mechanic curves
```

`build.py` writes `levels/data_200/*.tres`, `levels/scenes_200/*.tscn`,
`levels/campaign_registry_200.gd`, and the three JSON records the other tools
read. It refuses to write the registry unless there are exactly 200 levels.

## What each tool is for

| tool | question it answers |
| --- | --- |
| `verify_campaign_200.gd` | can each level be solved the intended way? Runs the authored route against the real engine and asserts `GameSession.LEVEL_COMPLETE`. |
| `verify_real_input_200.gd` | can it be solved through the production input path? Same routes, delivered as `InputEventScreenTouch`/`Drag`. Also records control friction. |
| `audit_campaign_200.gd` | can it be solved the WRONG way, or not at all? Floods the real collision world with Doors shut, then open. |
| `uniqueness.py` | is any level the same puzzle as another with an object moved? |
| `plots.py` | does difficulty rise and breathe, does the Echo stay relevant, does every mechanic recur? |
| `campaign_200_capture.gd` | what does it all actually LOOK like? Contact sheets from the real 3D presentation. Must run WITHOUT `--headless`. |

## The arena is fitted, not authored

Every level is written against the default 900x1500 room, but `build.py` emits
the *smallest room that comfortably contains the level* — computed from its
walls, mechanics, spawn, exit and route waypoints, plus clearance for the wall,
the Player's body and some slack.

This is a §45 fix. Two hundred boards sharing one rectangle made the
all-levels contact sheet read as algorithmically repetitive even where the
puzzles were not. Fitting each room to its own content removes the dead space
and gives the campaign genuinely varied proportions without moving a single
gameplay coordinate.

Vertically only, deliberately: a Door's gap is centred on the arena's own
centre, so narrowing a room would silently slide every Door sideways.

## Authoring a level

See `spec.py` for the vocabulary and, at the bottom of it, the engine contracts
that are not obvious from the source — every one of them was found by a level
failing verification rather than by reading code:

- a Sensor fires at most **once per loop**
- a Sensor's pulse arrives `delay` ticks **after** the crossing, so a loop that
  ends at the crossing never produces one
- a Delay Relay **mirrors** its source, so a tap gives a window as short as the tap
- an approach waypoint closer than ~58px to a tripwire registers the crossing
  on arrival, in whatever direction the actor happened to be moving
- drive a Door either directly or through a relay, **never both**
- a committed recording clamps to its last frame, so `commit()` parks an Echo
  permanently — that is the difference between a park and a window

A level is not finished when it verifies. It is finished when its `insight`,
`aha` and `why` are true statements about what a player will actually think.
