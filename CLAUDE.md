# ECHO LOOP — Claude Project Rules

Keep this file small. It is routing + non-negotiables, not the full design.

## Stack
- Godot **4.7.1-stable**, standard build (not .NET)
- GDScript
- 2D, portrait-first, mobile-first
- Production targets: iOS + Android
- Prefer Godot-native features; add no third-party dependency without a current need

If the installed Godot patch is a newer stable 4.7.x, it may be used after checking compatibility. Do not move to a dev/RC release without approval.

## Mission
Build a polished one-finger temporal puzzle/action game where each completed loop creates an exact Echo of the player's previous movement. Optimize for trust, clarity, instant retry, good touch feel, and strong level ideas—not feature count.

## Read Only What You Need
Always read:
1. this file;
2. the current section of `docs/ROADMAP.md`;
3. `docs/STATUS.md`.

Then read only:
- gameplay question → `docs/GAME.md`
- code/system question → `docs/TECH.md`
- UI/VFX/readability → `docs/DESIGN.md`
- future idea only → `docs/BACKLOG.md`

Do not read `BACKLOG.md` during normal implementation.

Do not scan generated/output folders unless diagnosing them:
`.godot/`, `build/`, `builds/`, `.import/`, export output.

## Product Invariants
Do not change without explicit approval:
- iOS + Android, touch-first, one-finger core play
- Loop → record → Echo replay → cooperate with past selves
- Player↔Echo and Echo↔Echo never physically block each other
- Echo playback must reproduce the recorded visible trajectory reliably
- current-loop death preserves previously committed Echoes
- full restart clears the timeline
- failure/retry must be nearly immediate
- Player remains visually dominant over Echoes/VFX
- puzzle depth comes from temporal coordination, not complicated controls
- backlog/meta/monetization never outrank the core game

## Engineering Rules
- Keep changes small, reversible, and testable.
- Prefer simple typed GDScript and explicit ownership.
- Avoid autoload singletons unless state truly must be global.
- Avoid giant managers, hidden coupling, premature frameworks, and speculative tooling.
- Gameplay truth must not depend on animation/VFX completion.
- Do not rely on re-simulating physics/input to recreate an Echo; follow `TECH.md`.
- Minimize manual Godot Editor work for the user. Prefer scripts, reusable scenes/resources, data, and small editor tools only when justified.
- Keep the project runnable after meaningful changes.
- Use Godot CLI/headless checks when available.

## Workflow
For each task:
1. inspect current state and only relevant files;
2. implement the smallest complete slice;
3. run relevant checks/tests;
4. fix root causes before expanding;
5. update `docs/STATUS.md` briefly;
6. update ROADMAP checkboxes only when actually earned.

Human-only gates (phone feel, fun, first-time comprehension, store credentials) must never be faked. Continue past them only when later work is clearly safe and reversible.

## Stop Conditions
Stop feature expansion if:
- Echo playback is unreliable;
- reset leaks state;
- project no longer runs/parses;
- a core architectural choice needs human validation;
- continuing would create large content around an unvalidated core.

## Response Style
Do not dump code or repeat docs in chat. Report concisely:
- changed,
- verified,
- blocker/manual test,
- next smallest task.
