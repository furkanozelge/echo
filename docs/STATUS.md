# ECHO LOOP — Current Status

Keep this file under ~40 lines. Overwrite stale detail; do not turn it into a diary.

## Active Milestone
**GAMEPLAY/CONTENT INTENTIONALLY FROZEN — total visual rebuild in
progress (V6).** Prior visual direction REJECTED outright by explicit
human instruction. No new mechanics/levels/campaign/difficulty/
progression work until this design-only pass concludes and a human
reviews it. See DESIGN.md's top section ("V6 Visual Rebuild") for the
full writeup.

## This Session (V6, pass 2 — reference-image-driven)
User supplied a reference concept image: richer "soft architectural"
direction (bezel board framing, breadcrumb dot trail, gold-accented Door,
hex+glow Exit with a resolve glyph, dot-based HUD progress). Rebuilt
toward it without literal copying, no shaders: `presentation/
board_frame.gd` (new — unified rounded soft-shadowed board frame over
the existing wall rects, zero collision changes, StyleBoxFlat's native
shadow); Player trail now records by distance (discrete dots) + a small
highlight facet; Echo gained a dashed temporal halo; Door got fixed gold
frame caps; Exit fully rebuilt as a hex badge + faked glow + three-lobe
resolve glyph; HUD loop progress is now a dot row. Caught and fixed a
real regression mid-pass (a rewrite dropped `progress_edge.gd`'s `var
progress` declaration) via the full suite before committing. 241/241
clean across three checkpoints. Real screenshots in `dev_tools/
design_after_02/` (gitignored).

**Pass 1** (prior checkpoint, still standing): rebuilt the shared Player/
Echo/Exit silhouette (a first attempt accidentally read as a "play" icon,
caught by zooming a real screenshot and fixed), Plate, Door color,
TimedLaser, CausalLink, Home, Level Select (full rebuild — was the worst
offender), Pause. See git log around commit 72159ed for detail.

## Deliberately NOT done yet (real scope boundary)
Toggle/Sensor/OneWay/Window/hazard-family bespoke geometry beyond the
board-frame treatment; Echo Anchor/Signal Inverter/Sync Node/Temporal
Router visuals beyond ActorMark; Settings' default-Godot CheckButton
controls; HUD icon chrome; CampaignComplete/mastery presentation;
responsive-matrix re-verification against the new shapes.

## Last Verified
`godot --headless --path . --script tests/run_tests.gd`: **241/241
pass**, no regressions across both passes this session.

## Human Validation Pending
- [H] Does the reference-driven direction (board frame, Exit badge, dot
  trail/progress) actually read as premium, and closer to the reference?
- [H] All prior campaign/mechanic-learnability gates — unchanged, still
  paused behind the visual freeze.

## Next Recommended Step
NOT approved — a candidate for human visual review (never self-declare
design approved). If continuing autonomously: extend the board-frame/
gold-accent/glow language to Toggle/Sensor/OneWay/hazard family and the
four V5 mechanics, then Settings/HUD icon chrome.

## Notes
- Player/Echo/Exit/Level-token silhouette is ONE shared point set — see
  `player/player_visual.gd`'s comment before changing it; a symmetric
  sharp-nosed version reads as a "play" icon at gameplay scale.
- `presentation/board_frame.gd` / `interactions/exit.gd`'s glow: soft
  shadow/glow effects are faked with stacked StyleBoxFlat shadows or
  decreasing-alpha polygons — no shader, no blur pass, mobile-safe.
- `dev_tools/screenshot_capture.gd`: real framebuffer capture, run
  WITHOUT `--headless`. Output gitignored (`dev_tools/screenshots/`,
  `dev_tools/design_before/`, `dev_tools/design_after_*/`).
- Local git repo; not pushed anywhere (per instructions).
