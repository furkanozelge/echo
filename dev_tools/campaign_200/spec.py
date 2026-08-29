"""Authoring vocabulary for the 200-level campaign.

A level is authored as a `Level(...)` value in dev_tools/campaign_200/chapters/*.py:
curated geometry + mechanics + the DESIGN RECORD (insight/plan/aha/why) + an
intended solution route. build.py turns each one into the two files the game
actually loads (levels/data_200/<id>.tres and levels/scenes_200/<id>.tscn),
plus the campaign registry, the manifest, and the solver's route table.

Nothing here is procedural generation: every Level is hand-written. This module
only removes the .tres boilerplate so the authoring file stays readable as
DESIGN, and so a geometry mistake is a Python error rather than a silent
malformed resource.

COORDINATE SYSTEM (authoritative 2D, portrait 1080x1920)
  Default arena   Rect2(90, 300, 900, 1500) -> x 90..990, y 300..1800
  Arena center x  540
  Wall thickness  28 (LevelRunner.WALL_THICKNESS - collision, not visual)
  Player radius   32 (collision) - a gap below ~76 is not reliably passable
  Move speed      420 px/s at 60 ticks/s = 7 px/tick
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field

# --- Board constants, mirrored from the engine ------------------------------

WALL = 28.0
PLAYER_R = 32.0
SPEED_PX_PER_TICK = 7.0

ARENA = (90.0, 300.0, 900.0, 1500.0)
CX = 540.0  # arena centre x for the default arena

# Gap widths that read clearly on a phone and pass reliably at r=32.
GAP_WIDE = 260.0
GAP_NORMAL = 200.0
GAP_TIGHT = 150.0

# Actor filters, matching PressurePlate.ActorFilter / TimedSensorGate.ActorFilter.
ANY = 0
PLAYER_ONLY = 1
ECHO_ONLY = 2

# Door logic, matching LevelDefinition.door_logic.
AND = 0
OR = 1


def flank(y, center_x, width, arena=ARENA, thickness=WALL):
    """Wall segments spanning the arena at `y`, leaving `width` open at center_x.

    A Door is built INTO a divider, so its gap is the only way through. A Sensor
    or Window gate is a free-standing barrier: without flanking wall it is just
    an obstacle to walk around, and the level's whole condition is decorative.
    Every self-contained gate in this campaign is placed with flank().
    """
    ax, _ay, aw, _ah = arena
    left_end = center_x - width / 2.0
    right_start = center_x + width / 2.0
    top = y - thickness / 2.0
    out = []
    if left_end > ax:
        out.append((ax, top, left_end - ax, thickness))
    if right_start < ax + aw:
        out.append((right_start, top, ax + aw - right_start, thickness))
    return tuple(out)


def ticks(seconds: float) -> int:
    """Authoring in seconds; the engine is authoritative in ticks at 60/s."""
    return int(round(seconds * 60.0))


def travel_ticks(a, b, slack: float = 1.35) -> int:
    """Ticks for a player to walk a->b, with slack for turning/arrival settle.

    Used to size loop durations and timed windows off real geometry instead of
    guessed numbers, so a level is fair by construction rather than by tuning.
    """
    d = math.dist(a, b)
    return int(math.ceil(d / SPEED_PX_PER_TICK * slack))


def path_ticks(points, slack: float = 1.35) -> int:
    total = 0.0
    for a, b in zip(points, points[1:]):
        total += math.dist(a, b)
    return int(math.ceil(total / SPEED_PX_PER_TICK * slack))


# --- Mechanic values --------------------------------------------------------
# Each is a thin typed record mirroring one levels/data/level_*_def.gd resource.
# `kind` names the .tres sub-resource script; `fields` are emitted verbatim.


@dataclass(frozen=True)
class Divider:
    """Interior wall spanning the arena with a Door filling its gap."""
    y: float
    gap_width: float = GAP_NORMAL
    gap_offset: float = 0.0  # shifts the gap off arena centre


@dataclass(frozen=True)
class Plate:
    """Held pressure plate. Opens its doors only while an actor stands on it."""
    pos: tuple
    doors: tuple = ()
    actor: int = ANY
    radius: float = -1.0


@dataclass(frozen=True)
class Toggle:
    """Latching switch. Stays flipped until the loop boundary resets it."""
    pos: tuple
    doors: tuple = ()
    after: tuple = ()  # indices of toggles that must already be active (ORDER)
    persistent: bool = False


@dataclass(frozen=True)
class Laser:
    """Static periodic beam across the arena. Lethal during its fire phase."""
    pos: tuple
    length: float = -1.0
    cycle: int = -1
    safe: int = -1
    warning: int = -1


@dataclass(frozen=True)
class MovingLaser:
    pos: tuple
    travel: tuple = (300.0, 0.0)
    period: int = 240
    radius: float = 22.0


@dataclass(frozen=True)
class Window:
    """Pad + gate. Touching the pad opens the gate for `window` ticks."""
    pos: tuple
    pad: tuple = (-160.0, 0.0)
    size: tuple = (200.0, 40.0)
    window: int = 240


@dataclass(frozen=True)
class Sensor:
    """Tripwire + gate. Crossing the sensor opens the gate after `delay`."""
    pos: tuple
    sensor: tuple = (-160.0, 0.0)
    size: tuple = (200.0, 28.0)
    delay: int = 120
    open: int = 180
    actor: int = ANY
    direction: tuple = (0.0, 0.0)  # NEW: (0,0) = any crossing; else required travel dir


@dataclass(frozen=True)
class OneWay:
    pos: tuple
    size: tuple = (200.0, 28.0)
    dir: tuple = (0.0, 1.0)


@dataclass(frozen=True)
class Rotor:
    pos: tuple
    arm_length: float = 220.0
    arm_width: float = 20.0
    arms: int = 1
    period: int = 360


@dataclass(frozen=True)
class CyclingWall:
    pos: tuple
    size: tuple = (200.0, 40.0)
    cycle: int = 240
    open: int = 120
    phase: int = 0


@dataclass(frozen=True)
class MovingObstacle:
    pos: tuple
    travel: tuple = (220.0, 0.0)
    period: int = 300
    size: tuple = (80.0, 80.0)


@dataclass(frozen=True)
class Anchor:
    """Echo Anchor: active when a committed Echo's FINAL frame lands inside it."""
    pos: tuple
    doors: tuple = ()
    radius: float = -1.0


@dataclass(frozen=True)
class Inverter:
    """NOT gate over one plate."""
    pos: tuple
    plate: int = 0
    doors: tuple = ()


@dataclass(frozen=True)
class SyncNode:
    """Player and an Echo must arrive within `tolerance` ticks of each other."""
    pos: tuple
    doors: tuple = ()
    radius: float = -1.0
    tolerance: int = -1


@dataclass(frozen=True)
class Router:
    """Live switch: routes one source's signal to branch A or branch B."""
    pos: tuple
    plate: int = 0
    sensor: int = -1
    a: tuple = ()
    b: tuple = ()
    radius: float = -1.0


# --- New V7 mechanics -------------------------------------------------------


@dataclass(frozen=True)
class Relay:
    """Signal transformer: reads source(s), drives door(s) through one rule.

    mode:
      "delay"  output follows the source, `param` ticks later
      "pulse"  source's rising edge emits a `param`-tick output pulse
      "xor"    output active while exactly one of two sources is active
      "count"  output latches once the source has pulsed `param` times
      "latch"  output latches on the source's rising edge; `reset` clears it

    Sources are addressed as strings: "plate:0", "toggle:1", "sensor:0",
    "beacon:0", "relay:2", "resonance:0", "zone:0", "anchor:0", "sync:0".
    """
    pos: tuple
    mode: str
    sources: tuple = ()
    doors: tuple = ()
    param: int = 60
    reset: str = ""
    persistent: bool = False  # keeps COUNT/LATCH state across loop boundaries


@dataclass(frozen=True)
class Beacon:
    """Free-running periodic pulse. The level's public metronome."""
    pos: tuple
    period: int = 240
    pulse: int = 60
    phase: int = 0
    doors: tuple = ()


@dataclass(frozen=True)
class Resonance:
    """Needs `required` actors inside it AT THE SAME TIME (Player counts as one)."""
    pos: tuple
    doors: tuple = ()
    required: int = 2
    radius: float = -1.0


@dataclass(frozen=True)
class Conveyor:
    """Deterministic directional push applied to the live Player inside it."""
    pos: tuple
    size: tuple = (200.0, 200.0)
    dir: tuple = (1.0, 0.0)
    strength: float = 210.0


@dataclass(frozen=True)
class Teleport:
    """One-directional pad pair: entering `pos` moves the Player to `target`."""
    pos: tuple
    target: tuple = (0.0, 0.0)
    radius: float = 46.0
    cooldown: int = 45


# --- Authoring rules learned from the engine --------------------------------
#
# Every one of these was found by a level failing verification, not by reading
# the source. They are the non-obvious contracts an author has to respect:
#
# SENSOR IS ONE-SHOT PER LOOP
#   A TimedSensorGate fires at most once per loop. "Cross it three times" is
#   impossible; that is what makes a Counter fed by a Sensor a count of SELVES
#   rather than of footsteps. For within-loop repetition, count a Plate instead.
#
# A SENSOR'S PULSE ARRIVES `delay` TICKS AFTER THE CROSSING
#   A Counter increments on the gate OPENING, not on the crossing. A recording
#   that ends at the moment of crossing never produces a pulse at all — leave
#   the loop running (hold) until the gate has opened.
#
# APPROACH WAYPOINTS MUST CLEAR A TRIPWIRE
#   Player radius 32 + sensor radius 26 = 58px of overlap. A waypoint closer
#   than that registers the crossing on ARRIVAL, in whatever direction the
#   player happened to be moving — fatal for a Direction Sensor, since the
#   actor never exits and so never re-triggers.
#
# A DELAY RELAY MIRRORS ITS SOURCE
#   Output is the input, shifted. Tapping a Plate therefore produces a window
#   as short as the tap. To open a Door for N ticks, HOLD the Plate for N.
#
# WIRE A SOURCE TO A DOOR ONCE
#   A Plate with doors=(0,) that also feeds a relay with doors=(0,) makes the
#   Door need BOTH — so stepping off to use it closes it. Drive a Door either
#   directly or through the relay, never both.
#
# A COMMITTED RECORDING HOLDS ITS LAST FRAME FOREVER
#   EchoPlayback clamps past the end of its frames, so commit() parks an Echo
#   permanently. That is the difference between a park (commit on the spot) and
#   a window (hold, then walk away, then commit).

# --- Solution route steps ---------------------------------------------------
# The intended solution, authored with the level, executed verbatim by the
# headless verifier against the real engine. This is what makes "200/200
# deterministic" a real claim rather than a spreadsheet cell.


def go(x, y, budget=260):
    """Walk to (x, y). Fails the level if not reached within `budget` ticks."""
    return {"op": "go", "to": [float(x), float(y)], "budget": int(budget)}


def hold(n):
    """Stand still for n ticks (holding a plate, or waiting out a phase)."""
    return {"op": "hold", "ticks": int(n)}


def wait(cond, budget=600):
    """Stand still until `cond` is true. See verify_campaign_200.gd for the
    condition vocabulary: "door_open:0", "gate_open:0", "safe:0", ..."""
    return {"op": "wait", "cond": cond, "budget": int(budget)}


def warp(x, y, budget=260):
    """Step onto the Teleport Pad at (x, y) and expect to be moved.

    A plain go() can never "arrive" at a pad: the pad relocates the Player the
    instant it makes contact, so the waypoint is vacated before the arrival
    check can see it. This op succeeds on the JUMP itself.
    """
    return {"op": "warp", "to": [float(x), float(y)], "budget": int(budget)}


def commit():
    """End the loop now (manual commit), turning this run into an Echo."""
    return {"op": "commit"}


def loop_end(budget=900):
    """Let the loop clock run out, committing the Echo automatically."""
    return {"op": "loop_end", "budget": int(budget)}


# --- The level itself -------------------------------------------------------


@dataclass
class Level:
    """One curated campaign level: geometry, mechanics, design record, route."""

    id: str
    index: int          # 1..200, position in the campaign
    chapter: int        # 1..10
    title: str          # internal name, never shown to players

    # --- design record (section 3 of the mission brief) ---
    insight: str = ""
    plan: str = ""
    execution: str = ""
    echo_role: str = ""
    failure: str = ""
    aha: str = ""
    why: str = ""

    # --- board ---
    arena: tuple = ARENA
    walls: tuple = ()            # extra Rect2 obstacles: (x, y, w, h)
    dividers: tuple = ()
    door_logic: tuple = ()
    spawn: tuple = (540.0, 420.0)
    exit: tuple = (540.0, 1620.0)
    exit_requires_loop: bool = False
    loop_ticks: int = 480

    # --- mechanics ---
    plates: tuple = ()
    toggles: tuple = ()
    lasers: tuple = ()
    moving_lasers: tuple = ()
    windows: tuple = ()
    sensors: tuple = ()
    one_ways: tuple = ()
    rotors: tuple = ()
    cycling_walls: tuple = ()
    moving_obstacles: tuple = ()
    anchors: tuple = ()
    inverters: tuple = ()
    sync_nodes: tuple = ()
    routers: tuple = ()
    relays: tuple = ()
    beacons: tuple = ()
    resonances: tuple = ()
    conveyors: tuple = ()
    teleports: tuple = ()

    # --- metadata ---
    target_loops: int = 1
    reasoning: int = 1           # 1-5, dev-only
    execution_difficulty: int = 1
    temporal_depth: int = 1
    echo_par: int = -1
    loop_control_relevant: bool = True

    # --- verification ---
    route: tuple = ()            # the intended solution, executed by the solver

    def content_bounds(self) -> tuple:
        """Bounding box of everything the level actually uses, in world px.

        Includes route waypoints: a board must contain the solution, not just
        the objects. Sizes are treated as extents around a centre, matching how
        every mechanic def is authored.
        """
        xs, ys = [], []

        def point(p, half_w=0.0, half_h=0.0):
            xs.extend((p[0] - half_w, p[0] + half_w))
            ys.extend((p[1] - half_h, p[1] + half_h))

        point(self.spawn)
        point(self.exit)
        for r in self.walls:
            xs.extend((r[0], r[0] + r[2]))
            ys.extend((r[1], r[1] + r[3]))
        for d in self.dividers:
            ys.extend((d.y - WALL, d.y + WALL))
        for group in (self.plates, self.toggles, self.anchors, self.inverters,
                      self.sync_nodes, self.routers, self.relays, self.beacons,
                      self.resonances, self.lasers, self.rotors):
            for item in group:
                point(item.pos, 60.0, 60.0)
        for group in (self.windows, self.sensors):
            for item in group:
                point(item.pos, item.size[0] / 2.0, 40.0)
                offset = item.pad if hasattr(item, "pad") else item.sensor
                point((item.pos[0] + offset[0], item.pos[1] + offset[1]), 50.0, 50.0)
        for o in self.one_ways:
            point(o.pos, o.size[0] / 2.0, o.size[1] / 2.0 + 20.0)
        for c in self.cycling_walls:
            point(c.pos, c.size[0] / 2.0, c.size[1] / 2.0)
        for m in self.moving_obstacles:
            point((m.pos[0] + m.travel[0] / 2.0, m.pos[1] + m.travel[1] / 2.0),
                  m.size[0] / 2.0 + abs(m.travel[0]) / 2.0,
                  m.size[1] / 2.0 + abs(m.travel[1]) / 2.0)
        for m in self.moving_lasers:
            point((m.pos[0] + m.travel[0] / 2.0, m.pos[1] + m.travel[1] / 2.0),
                  abs(m.travel[0]) / 2.0 + m.radius, abs(m.travel[1]) / 2.0 + m.radius)
        for c in self.conveyors:
            point(c.pos, c.size[0] / 2.0, c.size[1] / 2.0)
        for t in self.teleports:
            point(t.pos, t.radius, t.radius)
            point(t.target, t.radius, t.radius)
        for step in self.route:
            if "to" in step:
                point(step["to"])
        return (min(xs), min(ys), max(xs), max(ys))

    # Clearance from the outermost thing a level uses to its wall: the wall
    # itself, the Player's body, and enough slack that a route hugging the edge
    # is never pinched against it.
    ARENA_MARGIN = WALL + PLAYER_R + 26.0

    def fitted_arena(self) -> tuple:
        """The smallest arena that comfortably contains this level.

        Every board was authored against one default 900x1500 rectangle, which
        made two hundred levels share a silhouette even where their content did
        not (§45: an all-levels contact sheet that looks algorithmically
        repetitive is a stop condition). Sizing each board to its own puzzle
        removes the dead space and gives the campaign genuinely varied
        proportions, without moving a single gameplay coordinate.
        """
        _left, top, _right, bottom = self.content_bounds()
        ax, ay, aw, ah = self.arena
        y = max(math.floor((top - self.ARENA_MARGIN) / 10.0) * 10.0, ay)
        h = min(math.ceil((bottom + self.ARENA_MARGIN - y) / 10.0) * 10.0, ay + ah - y)
        # VERTICAL ONLY, deliberately. A Door's gap is centred on the arena's
        # own centre (DataLevelRunner._build_dividers_and_doors), so narrowing
        # the room would silently slide every Door sideways and invalidate two
        # hundred verified routes. Height carries the variation instead: the
        # aspect still moves from about 0.6 to 0.9, which is what a contact
        # sheet reads. Width is also what flank() walls were computed against.
        return (ax, y, aw, h)

    def primary_mechanics(self) -> list:
        """Mechanic families actually present, for the manifest and drought audit."""
        out = []
        for name, value in (
            ("Door", self.dividers), ("Plate", self.plates), ("Toggle", self.toggles),
            ("TimedLaser", self.lasers), ("MovingLaser", self.moving_lasers),
            ("TimedWindow", self.windows), ("Sensor", self.sensors),
            ("OneWay", self.one_ways), ("RotatingHazard", self.rotors),
            ("CyclingWall", self.cycling_walls), ("MovingObstacle", self.moving_obstacles),
            ("EchoAnchor", self.anchors), ("SignalInverter", self.inverters),
            ("SyncNode", self.sync_nodes), ("TemporalRouter", self.routers),
            ("Beacon", self.beacons), ("ResonancePlate", self.resonances),
            ("Conveyor", self.conveyors), ("Teleport", self.teleports),
        ):
            if value:
                out.append(name)
        for r in self.relays:
            out.append({"delay": "DelayRelay", "pulse": "PulseRelay", "xor": "XorGate",
                        "count": "CounterNode", "latch": "MemoryLatch"}[r.mode])
        for s in self.sensors:
            if tuple(s.direction) != (0.0, 0.0):
                out.append("DirectionSensor")
                break
        return sorted(set(out))

    def echo_required(self) -> bool:
        """True when the level cannot be solved without committing a loop."""
        return any(step["op"] in ("commit", "loop_end") for step in self.route)
