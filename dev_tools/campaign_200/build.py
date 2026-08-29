#!/usr/bin/env python3
"""Emit the campaign from the curated specs in chapters/.

Produces, deterministically and idempotently:
  levels/data_200/<id>.tres        one LevelDefinition per level
  levels/scenes_200/<id>.tscn      the 6-line DataLevelRunner wrapper
  levels/campaign_registry_200.gd  order / chapters / scene paths / titles
  dev_tools/campaign_200/campaign_manifest.json    the design record (§16)
  dev_tools/campaign_200/mechanic_progression.json intro/require/combine/mastery (§15)
  dev_tools/campaign_200/solutions.json            intended routes for the solver (§30)

This writes files; it does not invent levels. Every level is authored by hand
in chapters/ch??.py — see spec.py.

Usage:  python3 dev_tools/campaign_200/build.py [--check]
"""

from __future__ import annotations

import argparse
import importlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)

import spec  # noqa: E402
from spec import Level  # noqa: E402

DATA_DIR = os.path.join(ROOT, "levels", "data_200")
SCENE_DIR = os.path.join(ROOT, "levels", "scenes_200")
DEF_DIR = "res://levels/data"

CHAPTER_TITLES = {
    1: "SPACE",
    2: "THE ECHO",
    3: "STATE",
    4: "TIME",
    5: "COMMITMENT",
    6: "MOTION",
    7: "SIGNALS",
    8: "CHOREOGRAPHY",
    9: "SYNTHESIS",
    10: "MASTERY",
}


# --- .tres emission ---------------------------------------------------------

def f(v) -> str:
    """Godot-friendly float literal."""
    v = float(v)
    return str(int(v)) if v == int(v) else repr(round(v, 4))


def vec2(t) -> str:
    return "Vector2(%s, %s)" % (f(t[0]), f(t[1]))


def rect2(t) -> str:
    return "Rect2(%s, %s, %s, %s)" % (f(t[0]), f(t[1]), f(t[2]), f(t[3]))


def int_array(xs) -> str:
    return "Array[int]([%s])" % ", ".join(str(int(x)) for x in xs)


def str_array(xs) -> str:
    return "PackedStringArray(%s)" % ", ".join('"%s"' % x for x in xs)


# (spec dataclass, level field, script file, .tres id prefix, array type,
#  LevelDefinition property, field emitter)
def _divider(d):
    return [("y", f(d.y)), ("gap_width", f(d.gap_width)),
            ("gap_center_x_offset", f(d.gap_offset))]


def _plate(p):
    return [("position", vec2(p.pos)), ("radius", f(p.radius)),
            ("controls_door_indices", int_array(p.doors)),
            ("actor_filter", str(p.actor))]


def _toggle(t):
    return [("position", vec2(t.pos)),
            ("controls_door_indices", int_array(t.doors)),
            ("requires_before", int_array(t.after)),
            ("persistent", "true" if t.persistent else "false")]


def _laser(l):
    return [("position", vec2(l.pos)), ("beam_length", f(l.length)),
            ("cycle_ticks", str(l.cycle)), ("safe_ticks", str(l.safe)),
            ("warning_ticks", str(l.warning))]


def _moving_laser(m):
    return [("position", vec2(m.pos)), ("travel_offset", vec2(m.travel)),
            ("period_ticks", str(m.period)), ("beam_radius", f(m.radius))]


def _window(w):
    return [("position", vec2(w.pos)), ("pad_offset", vec2(w.pad)),
            ("gate_size", vec2(w.size)), ("window_ticks", str(w.window))]


def _sensor(s):
    return [("position", vec2(s.pos)), ("sensor_offset", vec2(s.sensor)),
            ("gate_size", vec2(s.size)), ("delay_ticks", str(s.delay)),
            ("open_ticks", str(s.open)), ("actor_filter", str(s.actor)),
            ("required_direction", vec2(s.direction))]


def _one_way(o):
    return [("position", vec2(o.pos)), ("size", vec2(o.size)),
            ("passable_direction", vec2(o.dir))]


def _rotor(r):
    return [("position", vec2(r.pos)), ("arm_length", f(r.arm_length)),
            ("arm_width", f(r.arm_width)), ("arm_count", str(r.arms)),
            ("period_ticks", str(r.period))]


def _cycling(c):
    return [("position", vec2(c.pos)), ("size", vec2(c.size)),
            ("cycle_ticks", str(c.cycle)), ("open_ticks", str(c.open)),
            ("phase_offset_ticks", str(c.phase))]


def _obstacle(m):
    return [("position", vec2(m.pos)), ("travel_offset", vec2(m.travel)),
            ("period_ticks", str(m.period)), ("size", vec2(m.size))]


def _anchor(a):
    return [("position", vec2(a.pos)), ("radius", f(a.radius)),
            ("controls_door_indices", int_array(a.doors))]


def _inverter(i):
    return [("position", vec2(i.pos)), ("source_plate_index", str(i.plate)),
            ("controls_door_indices", int_array(i.doors))]


def _sync(s):
    return [("position", vec2(s.pos)), ("radius", f(s.radius)),
            ("tolerance_ticks", str(s.tolerance)),
            ("controls_door_indices", int_array(s.doors))]


def _router(r):
    return [("position", vec2(r.pos)), ("radius", f(r.radius)),
            ("source_plate_index", str(r.plate)),
            ("source_sensor_index", str(r.sensor)),
            ("branch_a_door_indices", int_array(r.a)),
            ("branch_b_door_indices", int_array(r.b))]


def _relay(r):
    return [("position", vec2(r.pos)), ("mode", '"%s"' % r.mode),
            ("sources", str_array(r.sources)),
            ("controls_door_indices", int_array(r.doors)),
            ("param_ticks", str(r.param)), ("reset_source", '"%s"' % r.reset),
            ("persistent", "true" if r.persistent else "false")]


def _beacon(b):
    return [("position", vec2(b.pos)), ("period_ticks", str(b.period)),
            ("pulse_ticks", str(b.pulse)), ("phase_offset_ticks", str(b.phase)),
            ("controls_door_indices", int_array(b.doors))]


def _resonance(r):
    return [("position", vec2(r.pos)), ("radius", f(r.radius)),
            ("required_actors", str(r.required)),
            ("controls_door_indices", int_array(r.doors))]


def _conveyor(c):
    return [("position", vec2(c.pos)), ("size", vec2(c.size)),
            ("push_direction", vec2(c.dir)), ("strength", f(c.strength))]


def _teleport(t):
    return [("position", vec2(t.pos)), ("target_position", vec2(t.target)),
            ("radius", f(t.radius)), ("cooldown_ticks", str(t.cooldown))]


SECTIONS = [
    # level field,        script basename,             id prefix, array type,            emitter
    ("dividers",          "level_divider",             "Div",     "LevelDivider",            _divider),
    ("plates",            "level_plate_def",           "Plate",   "LevelPlateDef",           _plate),
    ("toggles",           "level_toggle_def",          "Tog",     "LevelToggleDef",          _toggle),
    ("lasers",            "level_laser_def",           "Laser",   "LevelLaserDef",           _laser),
    ("moving_lasers",     "level_moving_laser_def",    "MLaser",  "LevelMovingLaserDef",     _moving_laser),
    ("windows",           "level_window_def",          "Win",     "LevelWindowDef",          _window),
    ("sensors",           "level_sensor_def",          "Sens",    "LevelSensorDef",          _sensor),
    ("one_ways",          "level_one_way_def",         "OneWay",  "LevelOneWayDef",          _one_way),
    ("rotors",            "level_rotating_hazard_def", "Rot",     "LevelRotatingHazardDef",  _rotor),
    ("cycling_walls",     "level_cycling_wall_def",    "Cyc",     "LevelCyclingWallDef",     _cycling),
    ("moving_obstacles",  "level_moving_obstacle_def", "Obs",     "LevelMovingObstacleDef",  _obstacle),
    ("anchors",           "level_echo_anchor_def",     "Anch",    "LevelEchoAnchorDef",      _anchor),
    ("inverters",         "level_signal_inverter_def", "Inv",     "LevelSignalInverterDef",  _inverter),
    ("sync_nodes",        "level_sync_node_def",       "Sync",    "LevelSyncNodeDef",        _sync),
    ("routers",           "level_router_def",          "Rout",    "LevelRouterDef",          _router),
    ("relays",            "level_relay_def",           "Relay",   "LevelRelayDef",           _relay),
    ("beacons",           "level_beacon_def",          "Beac",    "LevelBeaconDef",          _beacon),
    ("resonances",        "level_resonance_def",       "Reso",    "LevelResonanceDef",       _resonance),
    ("conveyors",         "level_conveyor_def",        "Conv",    "LevelConveyorDef",        _conveyor),
    ("teleports",         "level_teleport_def",        "Tele",    "LevelTeleportDef",        _teleport),
]

# LevelDefinition property name per section, where it differs from the field.
PROP = {"rotors": "rotating_hazards", "anchors": "echo_anchors",
        "inverters": "signal_inverters", "relays": "relays",
        "beacons": "beacons", "resonances": "resonances",
        "conveyors": "conveyors", "teleports": "teleports"}


def emit_tres(lv: Level) -> str:
    ext = {"level_definition": "1"}
    ext_order = ["level_definition"]
    subs = []          # (sub_id, script_basename, [(field, value)])
    arrays = {}        # level field -> "Array[T]([SubResource(..), ..])"

    for field_name, script, prefix, array_type, emit in SECTIONS:
        items = getattr(lv, field_name)
        if not items:
            arrays[field_name] = "Array[%s]([])" % array_type
            continue
        if script not in ext:
            ext[script] = str(len(ext_order) + 1)
            ext_order.append(script)
        ids = []
        for i, item in enumerate(items):
            sub_id = "%s_%d" % (prefix, i)
            subs.append((sub_id, script, emit(item)))
            ids.append('SubResource("%s")' % sub_id)
        arrays[field_name] = "Array[%s]([%s])" % (array_type, ", ".join(ids))

    load_steps = len(ext_order) + len(subs) + 1
    out = ['[gd_resource type="Resource" script_class="LevelDefinition" '
           'load_steps=%d format=3]' % load_steps, ""]
    for name in ext_order:
        out.append('[ext_resource type="Script" path="%s/%s.gd" id="%s"]'
                   % (DEF_DIR, name, ext[name]))
    out.append("")
    for sub_id, script, fields in subs:
        out.append('[sub_resource type="Resource" id="%s"]' % sub_id)
        out.append('script = ExtResource("%s")' % ext[script])
        for k, v in fields:
            out.append("%s = %s" % (k, v))
        out.append("")
    out.append("[resource]")
    out.append('script = ExtResource("1")')
    out.append("id = &\"%s\"" % lv.id)
    out.append("loop_duration_ticks = %d" % lv.loop_ticks)
    out.append("arena_rect = %s" % rect2(lv.fitted_arena()))
    out.append("extra_walls = Array[Rect2]([%s])"
               % ", ".join(rect2(w) for w in lv.walls))
    for field_name, _s, _p, _t, _e in SECTIONS:
        out.append("%s = %s" % (PROP.get(field_name, field_name), arrays[field_name]))
    out.append("door_logic = %s" % int_array(lv.door_logic))
    out.append("spawn_position = %s" % vec2(lv.spawn))
    out.append("exit_position = %s" % vec2(lv.exit))
    out.append("exit_requires_loop = %s" % ("true" if lv.exit_requires_loop else "false"))
    out.append("echo_par = %d" % lv.echo_par)
    out.append("reasoning_difficulty = %d" % lv.reasoning)
    out.append("execution_difficulty = %d" % lv.execution_difficulty)
    out.append("temporal_depth = %d" % lv.temporal_depth)
    out.append("loop_control_relevant = %s"
               % ("true" if lv.loop_control_relevant else "false"))
    return "\n".join(out) + "\n"


def emit_tscn(lv: Level) -> str:
    node = "L%03d" % lv.index
    return (
        '[gd_scene load_steps=3 format=3]\n\n'
        '[ext_resource type="Script" path="res://levels/data_level_runner.gd" id="1_runner"]\n'
        '[ext_resource type="Resource" path="res://levels/data_200/%s.tres" id="2_def"]\n\n'
        '[node name="%s" type="Node2D"]\n'
        'script = ExtResource("1_runner")\n'
        'definition = ExtResource("2_def")\n' % (lv.id, node)
    )


# --- registry ---------------------------------------------------------------

def emit_registry(levels) -> str:
    lines = [
        "class_name CampaignRegistry200",
        "extends RefCounted",
        "",
        "## THE live campaign: 200 curated levels in 10 chapters of 20.",
        "##",
        "## Generated by dev_tools/campaign_200/build.py from the curated specs in",
        "## dev_tools/campaign_200/chapters/. Edit those and re-run the build — never",
        "## hand-edit this file; it will be overwritten.",
        "##",
        "## Ids are stable and namespaced `c<chapter>_l<index>` so a save written",
        "## against this campaign keeps meaning across future re-sequencing of any",
        "## individual level's CONTENT. See CampaignProgress for the migration that",
        "## carries pre-200 saves forward.",
        "",
        "const CHAPTER_COUNT := 10",
        "const LEVELS_PER_CHAPTER := 20",
        "",
        "## Chapter number -> player-facing chapter name.",
        "const CHAPTER_NAMES: Dictionary = {",
    ]
    for n in range(1, 11):
        lines.append('\t%d: "%s",' % (n, CHAPTER_TITLES[n]))
    lines.append("}")
    lines.append("")
    lines.append("## Chapter number -> one-line subtitle shown on the chapter card.")
    lines.append("const CHAPTER_SUBTITLES: Dictionary = {")
    for n in range(1, 11):
        lines.append('\t%d: "%s",' % (n, CHAPTER_SUBTITLES[n]))
    lines.append("}")
    lines.append("")
    lines.append("const ORDER: Array[StringName] = [")
    for i in range(0, len(levels), 4):
        row = ", ".join('&"%s"' % lv.id for lv in levels[i:i + 4])
        lines.append("\t%s," % row)
    lines.append("]")
    lines.append("")
    lines.append("const SCENES: Dictionary = {")
    for lv in levels:
        lines.append('\t&"%s": "res://levels/scenes_200/%s.tscn",' % (lv.id, lv.id))
    lines.append("}")
    lines.append("")
    lines.append("## Level id -> chapter number.")
    lines.append("const LEVEL_CHAPTER: Dictionary = {")
    for lv in levels:
        lines.append('\t&"%s": %d,' % (lv.id, lv.chapter))
    lines.append("}")
    lines.append("")
    lines.extend([
        "static func scene_path_for(id: StringName) -> String:",
        '\treturn SCENES.get(id, "")',
        "",
        "static func has_level(id: StringName) -> bool:",
        "\treturn SCENES.has(id)",
        "",
        "static func index_of(id: StringName) -> int:",
        "\treturn ORDER.find(id)",
        "",
        "## 1-based campaign number as shown to the player (0 = unknown level).",
        "static func number_of(id: StringName) -> int:",
        "\treturn index_of(id) + 1",
        "",
        "static func next_after(id: StringName) -> StringName:",
        "\tvar idx := index_of(id)",
        "\tif idx < 0 or idx + 1 >= ORDER.size():",
        '\t\treturn &""',
        "\treturn ORDER[idx + 1]",
        "",
        "static func previous_before(id: StringName) -> StringName:",
        "\tvar idx := index_of(id)",
        "\tif idx <= 0:",
        '\t\treturn &""',
        "\treturn ORDER[idx - 1]",
        "",
        "static func chapter_number_for(id: StringName) -> int:",
        "\treturn LEVEL_CHAPTER.get(id, 0)",
        "",
        "## Player-facing chapter name, kept API-compatible with the pre-200 registry.",
        "static func chapter_for(id: StringName) -> String:",
        '\treturn CHAPTER_NAMES.get(chapter_number_for(id), "")',
        "",
        "static func subtitle_for_chapter(chapter: int) -> String:",
        '\treturn CHAPTER_SUBTITLES.get(chapter, "")',
        "",
        "## Every level id in one chapter, in campaign order.",
        "static func levels_in_chapter(chapter: int) -> Array[StringName]:",
        "\tvar out: Array[StringName] = []",
        "\tfor id in ORDER:",
        "\t\tif LEVEL_CHAPTER.get(id, 0) == chapter:",
        "\t\t\tout.append(id)",
        "\treturn out",
        "",
        "## 1-based position of a level WITHIN its own chapter (0 = unknown level).",
        "static func number_in_chapter(id: StringName) -> int:",
        "\tvar chapter: int = chapter_number_for(id)",
        "\tif chapter == 0:",
        "\t\treturn 0",
        "\treturn levels_in_chapter(chapter).find(id) + 1",
        "",
        "static func level_count() -> int:",
        "\treturn ORDER.size()",
    ])
    return "\n".join(lines) + "\n"


CHAPTER_SUBTITLES = {
    1: "Read the board",
    2: "Your past self",
    3: "Change the world",
    4: "When, not just where",
    5: "Choose, then live with it",
    6: "The board moves",
    7: "Wire the logic",
    8: "Many selves, one plan",
    9: "Everything at once",
    10: "Mastery",
}


# --- manifest / progression / solutions -------------------------------------

def emit_manifest(levels):
    return [
        {
            "id": lv.id,
            "campaign_index": lv.index,
            "chapter": lv.chapter,
            "chapter_name": CHAPTER_TITLES[lv.chapter],
            "title_internal": lv.title,
            "insight": lv.insight,
            "primary_mechanics": lv.primary_mechanics(),
            "echo_required": lv.echo_required(),
            "target_loops": lv.target_loops,
            "reasoning_difficulty": lv.reasoning,
            "execution_difficulty": lv.execution_difficulty,
            "temporal_depth": lv.temporal_depth,
            "intended_solution_summary": lv.execution,
            "echo_role": lv.echo_role,
            "failure_or_misread": lv.failure,
            "aha": lv.aha,
            "why_this_level_exists": lv.why,
            "route_steps": len(lv.route),
        }
        for lv in levels
    ]


def emit_progression(levels):
    """INTRO -> REQUIRE -> COMBINE -> MASTERY per mechanic (§15)."""
    by_mech = {}
    for lv in levels:
        for m in lv.primary_mechanics():
            by_mech.setdefault(m, []).append(lv)
    out = []
    for mech in sorted(by_mech):
        appearances = by_mech[mech]
        intro = [appearances[0].index]
        require, combine, mastery = [], [], []
        for lv in appearances[1:]:
            if lv.index >= 181:
                mastery.append(lv.index)
            elif len(lv.primary_mechanics()) >= 3:
                combine.append(lv.index)
            else:
                require.append(lv.index)
        out.append({
            "mechanic": mech,
            "total_appearances": len(appearances),
            "intro_levels": intro,
            "require_levels": require,
            "combine_levels": combine,
            "mastery_levels": mastery,
            "first_seen": appearances[0].index,
            "last_seen": appearances[-1].index,
        })
    return out


def emit_solutions(levels):
    return {lv.id: {"index": lv.index, "route": list(lv.route)} for lv in levels}


# --- driver -----------------------------------------------------------------

def load_levels():
    levels = []
    for n in range(1, 11):
        mod_name = "chapters.ch%02d" % n
        try:
            mod = importlib.import_module(mod_name)
        except ModuleNotFoundError:
            continue
        importlib.reload(mod)
        levels.extend(mod.LEVELS)
    levels.sort(key=lambda lv: lv.index)
    return levels


def validate(levels):
    """Authoring-time checks. A failure here is a design bug, not a build bug."""
    errors = []
    seen_ids, seen_idx = set(), set()
    for lv in levels:
        if lv.id in seen_ids:
            errors.append("duplicate id %s" % lv.id)
        seen_ids.add(lv.id)
        if lv.index in seen_idx:
            errors.append("duplicate campaign_index %d (%s)" % (lv.index, lv.id))
        seen_idx.add(lv.index)
        if not (1 <= lv.chapter <= 10):
            errors.append("%s: chapter %d out of range" % (lv.id, lv.chapter))
        expected_chapter = (lv.index - 1) // 20 + 1
        if lv.chapter != expected_chapter:
            errors.append("%s: index %d belongs to chapter %d, declared %d"
                          % (lv.id, lv.index, expected_chapter, lv.chapter))
        if not lv.route:
            errors.append("%s: no intended solution route" % lv.id)
        if not lv.insight or not lv.why:
            errors.append("%s: missing design record (insight/why)" % lv.id)

        ax, ay, aw, ah = lv.fitted_arena()
        for label, p in (("spawn", lv.spawn), ("exit", lv.exit)):
            if not (ax + spec.WALL <= p[0] <= ax + aw - spec.WALL
                    and ay + spec.WALL <= p[1] <= ay + ah - spec.WALL):
                errors.append("%s: %s %s outside arena %s" % (lv.id, label, p, lv.arena))
        # A door index must address a real divider.
        door_count = len(lv.dividers)
        for group, name in ((lv.plates, "plate"), (lv.toggles, "toggle"),
                            (lv.anchors, "anchor"), (lv.inverters, "inverter"),
                            (lv.sync_nodes, "sync"), (lv.relays, "relay"),
                            (lv.beacons, "beacon"), (lv.resonances, "resonance")):
            for i, item in enumerate(group):
                for d in getattr(item, "doors", ()):
                    if not (0 <= d < door_count):
                        errors.append("%s: %s[%d] -> door %d, only %d door(s)"
                                      % (lv.id, name, i, d, door_count))
        for i, r in enumerate(lv.routers):
            for d in tuple(r.a) + tuple(r.b):
                if not (0 <= d < door_count):
                    errors.append("%s: router[%d] -> door %d, only %d door(s)"
                                  % (lv.id, i, d, door_count))
        for i, r in enumerate(lv.relays):
            if r.mode not in ("delay", "pulse", "xor", "count", "latch"):
                errors.append("%s: relay[%d] unknown mode %r" % (lv.id, i, r.mode))
            if r.mode == "xor" and len(r.sources) != 2:
                errors.append("%s: relay[%d] xor needs exactly 2 sources" % (lv.id, i))
            if not r.sources:
                errors.append("%s: relay[%d] has no source" % (lv.id, i))
        for i, inv in enumerate(lv.inverters):
            if not (0 <= inv.plate < len(lv.plates)):
                errors.append("%s: inverter[%d] -> plate %d, only %d plate(s)"
                              % (lv.id, i, inv.plate, len(lv.plates)))
    return errors


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true",
                    help="validate and report, write nothing")
    args = ap.parse_args()

    levels = load_levels()
    errors = validate(levels)
    if errors:
        print("VALIDATION FAILED (%d):" % len(errors))
        for e in errors[:60]:
            print("  -", e)
        return 1

    print("levels: %d" % len(levels))
    for n in range(1, 11):
        count = sum(1 for lv in levels if lv.chapter == n)
        print("  chapter %2d %-16s %d" % (n, CHAPTER_TITLES[n], count))
    if args.check:
        return 0

    os.makedirs(DATA_DIR, exist_ok=True)
    os.makedirs(SCENE_DIR, exist_ok=True)
    for lv in levels:
        with open(os.path.join(DATA_DIR, "%s.tres" % lv.id), "w") as fh:
            fh.write(emit_tres(lv))
        with open(os.path.join(SCENE_DIR, "%s.tscn" % lv.id), "w") as fh:
            fh.write(emit_tscn(lv))

    if len(levels) == 200:
        with open(os.path.join(ROOT, "levels", "campaign_registry_200.gd"), "w") as fh:
            fh.write(emit_registry(levels))
        print("wrote levels/campaign_registry_200.gd")
    else:
        print("registry NOT written: campaign has %d levels, needs exactly 200"
              % len(levels))

    for name, payload in (("campaign_manifest.json", emit_manifest(levels)),
                          ("mechanic_progression.json", emit_progression(levels)),
                          ("solutions.json", emit_solutions(levels))):
        with open(os.path.join(HERE, name), "w") as fh:
            json.dump(payload, fh, indent=1)
    print("wrote %d .tres + .tscn, manifest, progression, solutions" % len(levels))
    return 0


if __name__ == "__main__":
    sys.exit(main())
