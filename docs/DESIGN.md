# ECHO LOOP — Visual / UI / Feel Rules

Goal: **minimal geometry + premium motion + instant readability**.

## Hierarchy
Highest to lowest:
1. Player
2. immediate lethal/timing threat
3. Exit/current objective
4. active interaction
5. Echoes
6. walls
7. decoration

If an Echo can be mistaken for Player, fix hierarchy before adding polish.

## Starting Palette
Centralize colors; do not hard-code random values per scene.

- Background `#070A11`
- Secondary background `#0D1320`
- Walls `#263248`
- Player `#62F6FF`
- Player core `#F3FEFF`
- Echo same cyan family at reduced opacity/brightness
- Interactive `#FFC857`
- Hazard `#FF4D6D`
- Exit / success `#A9FF8F`
- Primary text `#F4F7FF`
- Muted text `#8796AD`

Never communicate object type with color alone; silhouette/motion/state must help.

## Player
- simple filled geometric core;
- brightest moving gameplay object;
- restrained glow;
- short trail;
- no ambiguous idle movement.

## Echo
- same silhouette/family as Player;
- roughly 25–40% perceived opacity;
- weaker core/trail/glow;
- subtle temporal pulse/distortion;
- multiple Echoes remain one visual family, not rainbow teammates.

## World
### Walls
Dark solid geometry, clean edges, no noisy texture.

### Pressure Plate
Inactive: readable outline/ring.
Active: amber energy/fill + short pulse.
Standing area must remain visible under actor.

### Door
Closed looks unquestionably blocked.
Open visibly retracts/moves away; logical collision and presentation agree.

### Exit
Distinct lime/white temporal portal; calm pulse; clear unlock/completion response.

### Hazards
Red/magenta family, exact lethal area, deterministic warning where needed.

## Temporal Feedback
### Loop reset
Aim roughly 0.15–0.25 s:
- brief pulse;
- tiny temporal streak/distortion;
- Echo materialization;
- play resumes immediately.

Never make rewind a long cinematic.

### Death
Compact burst + micro shake/haptic/audio; retry immediately.

### Completion
Short satisfying resolve; do not slow level-to-level flow.

## Motion
- input response immediate;
- causal feedback almost immediate;
- use easing for presentation, never to delay gameplay truth;
- no bounce on everything;
- no constant camera shake.

## Trails
Player: short, readable, quick fade.
Echo: weaker/shorter.
Do not permanently draw full historical paths in normal play.

## Mobile UI
Portrait-first, safe-area aware.

MVP HUD only:
- loop time/progress;
- Echo/loop count only if useful;
- restart;
- pause when needed.

No currencies, missions, store banners or meta clutter during core prototype.

UI must scale across phone aspect ratios. Avoid tiny text and edge-hugging controls.

## Audio/Haptics
Small causal families:
- loop pulse;
- Echo phase/whoom;
- plate click;
- door slide/chime;
- hazard warning;
- death crack/pop;
- completion resolve.

Haptics: sparse, short, optional later.

Audio is reinforcement, never the only puzzle cue.

## Accessibility Baseline
- no color-only rule;
- no rapid full-screen flashing;
- restrained shake;
- readable contrast;
- puzzle timing visible without sound.

## Asset Strategy
MVP should use mostly Godot-native/procedural/simple geometry and effects.

Do not wait for custom illustration assets.

Custom art becomes valuable later for:
- app icon;
- logo/branding;
- store key art/screenshots;
- premium cosmetics.

## Screenshot Test
In ~0.5 s, can someone identify:
- Player;
- Echoes;
- danger;
- interactives;
- Exit?

If not, reduce visual competition.

## Feel Fix Order
When the game feels cheap, inspect:
1. movement;
2. collision consistency;
3. retry speed;
4. causal feedback;
5. hierarchy/readability;
6. motion/easing;
7. sound;
8. haptics;
9. particles/glow;
10. decoration.

Never use more VFX to hide weak controls.
