#!/usr/bin/env python3
"""Builds campaign_matrix_v2.json: extends the base matrix + solvability
results with the gameplay-depth fields required by the depth/difficulty
validation pass -- insight, mechanic necessity, echo relevance, final
action. Authored from direct knowledge of each level gained this session
(redesign + solvability debugging), not inferred mechanically."""
import json, os

ROOT = os.path.dirname(os.path.abspath(__file__)) + "/.."

base = json.load(open(f"{ROOT}/dev_tools/campaign_redesign/campaign_matrix.json"))
sol = json.load(open(f"{ROOT}/dev_tools/campaign_redesign/solution_results.json"))

# id -> (insight, mechanic_necessary, echo_relevance, action, note)
DEPTH = {
    "v2_l1": ("Movement has a shape -- the route bends around a shallow island, not a straight line.", True, "NONE", "REDESIGN", "was an empty room; added offset spawn/exit + wall island."),
    "v2_l2": ("Geometry forces a route choice, and the exit stays locked until I've looped once.", True, "NONE", "REDESIGN", "was an empty room; added S-corridor. Fixed: original loop_duration_ticks (360) was shorter than the route itself -- an unwinnable timing bug, corrected to 600."),
    "v2_l3": ("A wall alone doesn't gate the exit -- looping does; the wall just gives the loop somewhere to matter.", True, "NONE", "TUNE", "added a vertical wall for real geometry; loop-gate already existed."),
    "v2_l4": ("My past self can hold a Plate in a side bay while I go open the door.", True, "REQUIRED", "KEEP", "already a real Echo-holds-Plate puzzle in a separated bay."),
    "v2_l5": ("A toggle switch stays flipped once thrown -- no need to keep standing on it.", True, "OPTIONAL", "KEEP", "single-loop toggle-latch intro, correctly simple for its chapter position."),
    "v2_l6": ("Two gates, two toggles, offset left/right -- the route zigzags instead of walking straight down.", True, "OPTIONAL", "TUNE", "was two stacked centered dividers (textbook repeated-band filler); offset the gaps for a real zigzag."),
    "v2_l8": ("Two toggles, split by a wall, both needed -- a twin-chamber decision, not a corridor.", True, "OPTIONAL", "KEEP", "already a genuine twin-chamber AND puzzle."),
    "v2_l7": ("The window only stays open briefly after I trigger it, so the pad has to be crossed before the room.", True, "OPTIONAL", "KEEP", "clean Timed Window intro, pad separated from gate."),
    "v3_l1": ("The Sensor doesn't open the gate instantly -- there's a real delay to plan around.", True, "OPTIONAL", "TUNE", "diagonal composition added; mechanic already sound."),
    "v3_l2": ("My Echo has to trigger the Sensor from a side alcove while I'm elsewhere -- Echo does the triggering, not me.", True, "REQUIRED", "KEEP", "Sensor trigger physically separated, requires Echo, echo_par=1."),
    "v3_l4": ("Crossing the One-Way changes what's reachable -- I can't just walk back the way I came.", True, "OPTIONAL", "KEEP", "route-commitment corridor with a toggle behind it."),
    "v3_l11": ("Either toggle opens the gate -- I only need one, not both.", True, "NONE", "KEEP", "clean OR-gate intro."),
    "v2_l10": ("Only my Echo can press this Plate -- I have to leave it there and go on without it.", True, "REQUIRED", "KEEP", "Echo-only plate; fixed a real routing bug (straight-line path clipped an obstacle, echo never reached the plate)."),
    "v2_l11": ("One Plate only responds to my Echo, the other only to me -- I need two prepared loops before I can just walk through.", True, "MULTI-STAGE", "REDESIGN", "REAL BUG FOUND: Plate_PlayerOnly rejected Echo overlap in code while AND-gated with an Echo-only plate on the same door -- structurally impossible for a single live player to satisfy both at once. Fixed by making the second plate ANY-filter and set echo_par=2."),
    "v3_l12": ("Order matters (toggle B needs A first), the One-Way commits my route, and the Sensor's delay has to be planned around -- three systems, one gate.", True, "OPTIONAL", "KEEP", "chapter-capstone-style combination, genuinely deep."),
    "v2_l9": ("The beam isn't something to dodge around -- it's a timing window, and the room narrows to make that the only option.", True, "NONE", "KEEP", "added a choke point before the beam; was an empty room with a full-width laser (mechanically fine, visually bare)."),
    "v3_l5": ("The laser sweeps a fixed lane -- cross when it's at the far end, not when it's near.", True, "NONE", "KEEP", "verified prior session."),
    "v3_l15": ("The wall closes on a predictable rhythm -- wait for the window, don't rush it.", True, "NONE", "KEEP", "verified prior session."),
    "v3_l17": ("The block slides across the open floor -- time the crossing, don't just walk into its path.", True, "NONE", "KEEP", "genuinely needs timing even in an open room (no walls needed)."),
    "v3_l14": ("The toggle is behind a wall I have to go around, and the rotating arm guards the last stretch to the Exit.", True, "OPTIONAL", "TUNE", "REAL BUG FOUND: hazard sat only ~26px past the gate exit with no safe margin -- widened the buffer (arm_length 260->200, moved further from the gate) for a fair, readable crossing."),
    "v2_l12": ("Flip the toggle, then trigger the window pad before crossing its gate -- two different gates, two different rules.", True, "NONE", "KEEP", "toggle + Timed Window combination, correctly sequenced."),
    "v3_l9": ("Same toggle-gate idea as before, but the gap is offset -- the route isn't a straight line down the middle.", True, "NONE", "TUNE", "was dead-centered; offset the gap and diagonal spawn/exit."),
    "v3_l10": ("Only my Echo can hold this Plate -- same idea as before, now with nothing else to lean on.", True, "REQUIRED", "KEEP", "clean single-mechanic Echo-required checkpoint."),
    "v3_l22": ("Two One-Ways, two Echo-only toggles -- I need two separate prepared loops before the door opens.", True, "MULTI-STAGE", "KEEP", "genuine multi-stage Echo + One-Way combination, echo_par=2."),
    "v3_l23": ("Three toggles, strict order -- A, then B, then C -- one wrong step and the chain doesn't advance.", True, "NONE", "KEEP", "clean three-step ordering puzzle."),
    "v3_l24": ("My Echo has to hold a Plate for the whole loop while I run the toggle chain, commit through the One-Way, and time the rotating arm at the very end -- everything I've learned, in one plan.", True, "REQUIRED", "REDESIGN", "true final capstone -- rebuilt this session from a bare 3-toggle chain (no Echo requirement) into a 4-system combination: Echo-hold Plate + ordered toggles + One-Way commitment + rotating-hazard timing. Verified via full two-loop scripted traversal."),
}

matrix_v2 = []
for row in base:
    lid = row["id"]
    depth = DEPTH.get(lid, ("(not authored)", None, "NONE", "KEEP", ""))
    s = sol.get(lid, {})
    matrix_v2.append({
        "id": lid,
        "index": row["index"],
        "chapter": row["chapter"],
        "mechanics_present": row["mechanics_present"],
        "extra_walls": row["extra_walls"],
        "direct_route_risk": row["direct_solve_risk"],
        "insight": depth[0],
        "mechanic_necessary": depth[1],
        "echo_relevance": depth[2],
        "final_action": depth[3],
        "note": depth[4],
        "solvability_verified": s.get("completed", False),
        "scripted_ticks": s.get("ticks"),
        "scripted_seconds": round(s.get("ticks", 0) / 60.0, 1) if s.get("ticks") is not None else None,
        "verified_loops": s.get("loops"),
        "echo_par": row.get("echo_par", -1),
        "exit_requires_loop": row.get("exit_requires_loop", False),
    })

out_path = f"{ROOT}/dev_tools/campaign_redesign/campaign_matrix_v2.json"
with open(out_path, "w") as f:
    json.dump(matrix_v2, f, indent=2)

actions = {}
for r in matrix_v2:
    actions[r["final_action"]] = actions.get(r["final_action"], 0) + 1
print(f"Wrote {len(matrix_v2)} levels to {out_path}")
print("Action counts:", actions)
print("All solvability_verified True:", all(r["solvability_verified"] for r in matrix_v2))
