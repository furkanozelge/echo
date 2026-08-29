#!/usr/bin/env python3
"""Level-uniqueness control for the 200-level campaign (§17).

With 200 levels the real risk is not a broken level — the verifier catches
those — it is two levels that are the same puzzle with an object moved. This
compares every level against every other on the axes §17 names:

    wall topology, spawn region, exit region, mechanic set, chamber count,
    interaction count, Echo requirement, target loop count, dominant route
    direction, timing requirement, commitment requirement

and reports the closest pairs, with neighbours (levels within 3 of each other
in campaign order) called out separately because a near-duplicate you meet two
minutes later is far worse than one forty levels away.

This does not fail a build. It produces the list a human uses to decide whether
a pair is a deliberate reprise — the campaign has several, and they are marked
as such in their design records — or lazy repetition.

Usage:  python3 dev_tools/campaign_200/uniqueness.py [--top N]
"""

from __future__ import annotations

import argparse
import importlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)


def load_levels():
    levels = []
    for n in range(1, 11):
        mod = importlib.import_module("chapters.ch%02d" % n)
        levels.extend(mod.LEVELS)
    return sorted(levels, key=lambda lv: lv.index)


def region(point, arena):
    """Coarse 3x3 cell of the arena — 'top-left', 'middle-centre', and so on.

    Deliberately coarse: two levels spawning 40px apart are the same spawn for
    the purpose of "does this feel like the level I just played".
    """
    ax, ay, aw, ah = arena
    col = min(int((point[0] - ax) / aw * 3), 2)
    row = min(int((point[1] - ay) / ah * 3), 2)
    return row * 3 + col


def dominant_direction(lv):
    """Which way the level mostly asks you to travel, as a coarse compass."""
    dx = lv.exit[0] - lv.spawn[0]
    dy = lv.exit[1] - lv.spawn[1]
    if abs(dx) > abs(dy) * 1.5:
        return "E" if dx > 0 else "W"
    if abs(dy) > abs(dx) * 1.5:
        return "S" if dy > 0 else "N"
    return ("S" if dy > 0 else "N") + ("E" if dx > 0 else "W")


def wall_signature(lv):
    """Coarse wall topology: how many barriers, and at which thirds of the board.

    Exact rectangles would make every level unique and the check worthless; what
    matters is whether the board is CUT the same way.
    """
    ay, ah = lv.fitted_arena()[1], lv.fitted_arena()[3]
    bands = [0, 0, 0]
    for rect in lv.walls:
        band = min(int((rect[1] - ay) / ah * 3), 2)
        bands[band] += 1
    for d in lv.dividers:
        band = min(int((d.y - ay) / ah * 3), 2)
        bands[band] += 1
    return tuple(bands)


TIMED = ("lasers", "moving_lasers", "windows", "sensors", "cycling_walls",
         "moving_obstacles", "rotors", "beacons")


def rules(lv):
    """Rule-level differences a mechanic NAME does not capture.

    Two boards with a Plate and a Door are different puzzles if one Plate is
    Echo-only and the other is not, or if one pair of Toggles is ordered and the
    other is free. These are the distinctions a player actually experiences, so
    they belong in the fingerprint rather than being tuned away.
    """
    tags = set()
    for p in lv.plates:
        tags.add("plate_actor_%d" % p.actor)
    for s_ in lv.sensors:
        tags.add("sensor_actor_%d" % s_.actor)
        if tuple(s_.direction) != (0.0, 0.0):
            tags.add("sensor_directed")
    if any(t.after for t in lv.toggles):
        tags.add("toggle_ordered")
    for r in lv.resonances:
        tags.add("resonance_needs_%d" % r.required)
    for r in lv.relays:
        if r.persistent:
            tags.add("relay_persistent")
        if r.reset:
            tags.add("relay_resettable")
    if 1 in lv.door_logic:
        tags.add("door_or")
    return frozenset(tags)


def fingerprint(lv):
    # The FITTED arena, not the authored one: spawn/exit regions are about
    # where things sit in the room the player actually sees.
    arena = lv.fitted_arena()
    interactions = (len(lv.plates) + len(lv.toggles) + len(lv.anchors)
                    + len(lv.inverters) + len(lv.sync_nodes) + len(lv.routers)
                    + len(lv.relays) + len(lv.resonances) + len(lv.teleports))
    return {
        "rules": rules(lv),
        "walls": wall_signature(lv),
        "spawn": region(lv.spawn, arena),
        "exit": region(lv.exit, arena),
        "mechanics": frozenset(lv.primary_mechanics()),
        "chambers": len(lv.dividers) + 1,
        "interactions": interactions,
        "echo": lv.echo_required(),
        "loops": lv.target_loops,
        "direction": dominant_direction(lv),
        "timed": any(getattr(lv, f) for f in TIMED),
        "commitment": bool(lv.one_ways or lv.teleports),
    }


# Weights: what actually makes two levels FEEL like the same puzzle. The
# mechanic set dominates, because a board with the same pieces arranged
# differently is a variation, while a differently-shaped board with the same
# pieces and the same plan is a repeat.
WEIGHTS = {
    "mechanics": 3.0, "rules": 2.0, "walls": 1.5, "spawn": 1.0, "exit": 1.0,
    "chambers": 1.0, "interactions": 1.0, "echo": 1.0, "loops": 1.0,
    "direction": 1.0, "timed": 0.5, "commitment": 0.5,
}


def similarity(a, b):
    total = sum(WEIGHTS.values())
    score = 0.0
    for key, weight in WEIGHTS.items():
        if key in ("mechanics", "rules"):
            union = a[key] | b[key]
            overlap = 1.0 if not union else len(a[key] & b[key]) / len(union)
            score += weight * overlap
        elif a[key] == b[key]:
            score += weight
    return score / total


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--top", type=int, default=15)
    args = ap.parse_args()

    levels = load_levels()
    prints = [fingerprint(lv) for lv in levels]

    pairs = []
    for i in range(len(levels)):
        for j in range(i + 1, len(levels)):
            pairs.append((similarity(prints[i], prints[j]), i, j))
    pairs.sort(reverse=True)

    neighbours = [p for p in pairs if p[2] - p[1] <= 3]
    identical = [p for p in pairs if p[0] >= 0.999]

    print("UNIQUENESS AUDIT — %d levels, %d pairs compared" % (len(levels), len(pairs)))
    print()
    print("Closest NEIGHBOURING pairs (within 3 of each other in campaign order):")
    print("  a level that feels like the one before it is the expensive kind of repeat")
    for score, i, j in neighbours[:args.top]:
        a, b = levels[i], levels[j]
        print("  %.2f  %3d %-26s  ~  %3d %-26s" % (score, a.index, a.title, b.index, b.title))
    print()
    print("Closest pairs ANYWHERE in the campaign:")
    for score, i, j in pairs[:args.top]:
        a, b = levels[i], levels[j]
        print("  %.2f  %3d %-26s  ~  %3d %-26s" % (score, a.index, a.title, b.index, b.title))
    print()
    print("pairs scoring >= 0.90 : %d" % len([p for p in pairs if p[0] >= 0.90]))
    print("pairs scoring 1.00    : %d" % len(identical))
    if identical:
        print("  IDENTICAL FINGERPRINTS — these need a real difference, not a moved object:")
        for score, i, j in identical:
            print("    %3d %s  ==  %3d %s"
                  % (levels[i].index, levels[i].title, levels[j].index, levels[j].title))

    out = os.path.join(HERE, "uniqueness_report.json")
    with open(out, "w") as fh:
        json.dump({
            "levels": len(levels),
            "closest_neighbours": [
                {"score": round(s, 3), "a": levels[i].index, "a_title": levels[i].title,
                 "b": levels[j].index, "b_title": levels[j].title}
                for s, i, j in neighbours[:40]],
            "closest_overall": [
                {"score": round(s, 3), "a": levels[i].index, "a_title": levels[i].title,
                 "b": levels[j].index, "b_title": levels[j].title}
                for s, i, j in pairs[:40]],
            "identical_fingerprints": len(identical),
        }, fh, indent=1)
    print("\nwrote %s" % os.path.relpath(out, os.path.dirname(HERE)))
    return 1 if identical else 0


if __name__ == "__main__":
    sys.exit(main())
