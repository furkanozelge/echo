#!/usr/bin/env python3
"""Builds dev_tools/campaign_redesign/campaign_matrix.json from the live
CampaignRegistryFinal + each level's .tres data — mechanic presence,
counts, direct-solve heuristic, etc. Pure data inspection, no engine run."""
import re, json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

with open(os.path.join(ROOT, "levels/campaign_registry_final.gd")) as f:
    reg = f.read()

order_block = reg.split("const ORDER")[1].split("= [", 1)[1].split("]", 1)[0]
order = re.findall(r'&"(v[23]_l\d+)"', order_block)
scenes = dict(re.findall(r'&"(v[23]_l\d+)":\s*"([^"]+)"', reg.split("const SCENES")[1]))
chapters_block = reg.split("const CHAPTERS")[1].split("const ORDER")[0]
chapters = dict(re.findall(r'&"(v[23]_l\d+)":\s*"([^"]+)"', chapters_block))

def tres_path_for_scene(scene_path):
    # scenes reference their .tres via ext_resource; read scene file to find it.
    full = os.path.join(ROOT, scene_path.replace("res://", ""))
    with open(full) as f:
        s = f.read()
    m = re.search(r'ext_resource type="Resource" path="([^"]+)"', s)
    return m.group(1).replace("res://", "") if m else None

def parse_tres(path):
    full = os.path.join(ROOT, path)
    with open(full) as f:
        s = f.read()
    d = {}
    m = re.search(r"arena_rect = Rect2\(([^)]+)\)", s)
    d["arena_rect"] = [float(x) for x in m.group(1).split(",")] if m else None
    m = re.search(r"spawn_position = Vector2\(([^)]+)\)", s)
    d["spawn"] = [float(x) for x in m.group(1).split(",")] if m else None
    m = re.search(r"exit_position = Vector2\(([^)]+)\)", s)
    d["exit"] = [float(x) for x in m.group(1).split(",")] if m else None
    d["extra_walls_count"] = len(re.findall(r"Rect2\(", s.split("extra_walls =")[1].split("\n")[0])) if "extra_walls =" in s else 0
    d["dividers_count"] = s.count("LevelDivider(") if "dividers = Array[LevelDivider]" in s else len(re.findall(r"SubResource\(\"Divider", s))
    d["plates_count"] = len(re.findall(r"SubResource\(\"Plate", s))
    d["toggles_count"] = len(re.findall(r"SubResource\(\"Toggle", s))
    d["lasers_count"] = len(re.findall(r"SubResource\(\"Laser", s))
    d["windows_count"] = len(re.findall(r"SubResource\(\"Window", s))
    d["sensors_count"] = len(re.findall(r"SubResource\(\"Sensor", s))
    d["one_ways_count"] = len(re.findall(r"SubResource\(\"OneWay", s))
    d["rotating_count"] = len(re.findall(r"rotating_hazards = Array\[LevelRotatingHazardDef\]\(\[SubResource", s))
    d["moving_obstacles_count"] = len(re.findall(r"SubResource\(\"Obstacle", s))
    d["exit_requires_loop"] = "exit_requires_loop = true" in s
    d["echo_par"] = (re.search(r"echo_par = (-?\d+)", s) or [None, "-1"])[1] if re.search(r"echo_par = (-?\d+)", s) else -1
    return d

matrix = []
for idx, lid in enumerate(order):
    scene_path = scenes.get(lid, "")
    tres_rel = tres_path_for_scene(scene_path) if scene_path else None
    data = parse_tres(tres_rel) if tres_rel and os.path.exists(os.path.join(ROOT, tres_rel)) else {}
    mechanics = [k.replace("_count", "") for k in data if k.endswith("_count") and data.get(k, 0) > 0]
    direct_solve_risk = (
        data.get("extra_walls_count", 0) == 0
        and data.get("dividers_count", 0) == 0
        and not mechanics
    )
    matrix.append({
        "index": idx,
        "id": lid,
        "chapter": chapters.get(lid, ""),
        "scene": scene_path,
        "data_file": tres_rel,
        "arena_rect": data.get("arena_rect"),
        "spawn": data.get("spawn"),
        "exit": data.get("exit"),
        "extra_walls": data.get("extra_walls_count", 0),
        "dividers": data.get("dividers_count", 0),
        "mechanics_present": mechanics,
        "exit_requires_loop": data.get("exit_requires_loop", False),
        "echo_par": data.get("echo_par", -1),
        "direct_solve_risk": direct_solve_risk,
    })

out_path = os.path.join(ROOT, "dev_tools/campaign_redesign/campaign_matrix.json")
os.makedirs(os.path.dirname(out_path), exist_ok=True)
with open(out_path, "w") as f:
    json.dump(matrix, f, indent=2)

print(f"Wrote {len(matrix)} levels to {out_path}")
for row in matrix:
    print(f"{row['index']:2d} {row['id']:8s} ch={row['chapter']:22s} mech={row['mechanics_present']} walls={row['extra_walls']} div={row['dividers']} direct_risk={row['direct_solve_risk']}")
