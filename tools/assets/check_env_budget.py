"""Environment triangle budget checker (docs/design/ENVIRONMENT_ASSET_OVERHAUL.md).

Reads GLB JSON only; no Blender or Godot needed. For each GLB it reports triangles per visible state
(top-level State_* / Stage_* nodes; the whole visible model when there are none), whole-file visible
triangles, bytes, draw surfaces, COLOR_0 and embedded textures, and checks the asset's class budget.
Collision-only nodes (Godot `-colonly` / `-convcolonly` suffixes) count as zero.

  python tools/assets/check_env_budget.py <glb or folder>... [--baseline DIR] [--instances review.json] [--strict]

--baseline compares each file with the same name in DIR (for example the shipped environment folder).
--instances reads RegionalDressing asset counts (a build_g3_review review.json) to report instances x triangles.
--strict exits 1 when any file breaks its budget, has textures, or (V2 exports) lacks COLOR_0.
"""

from __future__ import annotations

import argparse
import json
import struct
import sys
from pathlib import Path

# Class budgets per visible state. A: mass dressing (> 1,000 placements), B: sparse dressing, C: set pieces.
GROUND_COVER = {
    "flora_valley_flowering_tussock", "flora_valley_meadow_tuft", "flora_forest_fern_cluster",
    "flora_shore_reed_fans", "flora_highlands_wind_turf", "flora_peaks_alpine_cushion",
    "flora_marsh_grass_hummocks", "riverbank_reeds",
    "rock_badlands_cooled_lava", "rock_canyon_sandstone_chips",
}
MASS_ROCKS = {
    "rock_badlands_broken_basalt", "rock_canyon_layered_ochre", "rock_highlands_flint_scree",
    "rock_outcrop_dense_forest", "rock_outcrop_temperate_valley", "rock_peaks_frost_chert",
}
MASS_TREES = {"flora_forest_canopy_giant", "flora_valley_oak", "flora_valley_forked_alder", "windbent_pine"}
SPARSE = {
    "flora_forest_understory_yew", "berry_thicket", "rock_shore_cobble_shelf", "rock_forest_split_boulder",
    "moss_limestone", "flora_forest_hollow_log", "flora_marsh_root_knees", "flora_valley_willow_sedge",
}
# Root knees (538 placements) and willow sedge (590) are low cover but sparse, so the plan files them under B.
LIMITS = {"A-cover": 200, "A-rock": 400, "A-tree": 600, "B": 1300, "C": 1300}
SET_PIECE_MAX_BYTES = 250 * 1024


def asset_class(stem: str) -> str:
    if stem in GROUND_COVER:
        return "A-cover"
    if stem in MASS_ROCKS:
        return "A-rock"
    if stem in MASS_TREES:
        return "A-tree"
    if stem in SPARSE:
        return "B"
    return "C"


def read_gltf(path: Path) -> dict:
    raw = path.read_bytes()
    length = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20 : 20 + length])


def _is_collision(name: str) -> bool:
    return name.endswith("-colonly") or name.endswith("-convcolonly") or "-colonly" in name


def _mesh_tris(g: dict, mesh_index: int) -> tuple[int, int, bool]:
    tris, prims, color = 0, 0, False
    for p in g["meshes"][mesh_index]["primitives"]:
        attrs = p["attributes"]
        count = g["accessors"][p["indices"]]["count"] if "indices" in p else g["accessors"][attrs["POSITION"]]["count"]
        tris += count // 3
        prims += 1
        color = color or "COLOR_0" in attrs
    return tris, prims, color


def _subtree(g: dict, node_index: int, acc: dict) -> None:
    node = g["nodes"][node_index]
    if _is_collision(node.get("name", "")):
        return
    if "mesh" in node:
        t, p, c = _mesh_tris(g, node["mesh"])
        acc["tris"] += t
        acc["surfaces"].add(node["mesh"])
        acc["prims"] += p
        acc["color"] = acc["color"] or c
        acc["meshes"] += 1
    for child in node.get("children", []):
        _subtree(g, child, acc)


def audit(path: Path) -> dict:
    g = read_gltf(path)
    roots = g["scenes"][g.get("scene", 0)]["nodes"]
    states = {}
    whole = {"tris": 0, "surfaces": set(), "prims": 0, "color": False, "meshes": 0}
    for r in roots:
        name = g["nodes"][r].get("name", "")
        acc = {"tris": 0, "surfaces": set(), "prims": 0, "color": False, "meshes": 0}
        _subtree(g, r, acc)
        if name.startswith(("State_", "Stage_")):
            states[name] = acc["tris"]
        for k in ("tris", "prims", "meshes"):
            whole[k] += acc[k]
        whole["color"] = whole["color"] or acc["color"]
    peak = max(states.values()) if states else whole["tris"]
    return {
        "file": path.name, "stem": path.stem, "class": asset_class(path.stem), "states": states,
        "peak": peak, "whole": whole["tris"], "draw_surfaces": whole["prims"], "color": whole["color"],
        "textures": len(g.get("textures", [])), "bytes": path.stat().st_size,
        "colliders": [g["nodes"][r]["name"] for r in roots if _is_collision(g["nodes"][r].get("name", ""))],
        "markers": [g["nodes"][r]["name"] for r in roots if "mesh" not in g["nodes"][r] and not g["nodes"][r].get("children")],
    }


def problems(info: dict, v2: bool) -> list[str]:
    out = []
    limit = LIMITS[info["class"]]
    if info["peak"] > limit:
        out.append(f"peak {info['peak']} > {limit} ({info['class']})")
    if info["textures"]:
        out.append(f"{info['textures']} embedded textures")
    if v2 and not info["color"]:
        out.append("no COLOR_0 vertex AO")
    if info["class"] == "C" and info["bytes"] > SET_PIECE_MAX_BYTES:
        out.append(f"{info['bytes'] // 1024} KB > {SET_PIECE_MAX_BYTES // 1024} KB")
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("paths", nargs="+", type=Path)
    ap.add_argument("--baseline", type=Path)
    ap.add_argument("--instances", type=Path)
    ap.add_argument("--strict", action="store_true")
    args = ap.parse_args()

    files: list[Path] = []
    for p in args.paths:
        files += sorted(p.glob("*.glb")) if p.is_dir() else [p]
    counts = {}
    if args.instances:
        review = json.loads(args.instances.read_text(encoding="utf-8"))
        counts = (review.get("dressing") or review.get("metrics", {}).get("dressing") or {}).get("assets", {})

    failed = 0
    header = f"{'asset':36s} {'class':7s} {'peak':>5s} {'limit':>5s} {'whole':>6s} {'surf':>4s} {'KB':>5s} AO"
    if args.baseline:
        header += f" | {'old peak':>8s} {'old surf':>8s} {'old KB':>6s}"
    if counts:
        header += f" | {'inst':>6s} {'inst x tris':>11s} {'change':>9s}"
    print(header)
    for f in files:
        info = audit(f)
        issues = problems(info, v2=args.strict)
        failed += bool(issues)
        line = (f"{info['stem']:36s} {info['class']:7s} {info['peak']:5d} {LIMITS[info['class']]:5d} "
                f"{info['whole']:6d} {info['draw_surfaces']:4d} {info['bytes'] // 1024:5d} {'y' if info['color'] else '-':>2s}")
        old = None
        if args.baseline and (args.baseline / f.name).exists():
            old = audit(args.baseline / f.name)
            line += f" | {old['peak']:8d} {old['draw_surfaces']:8d} {old['bytes'] // 1024:6d}"
        if counts and info["stem"] in counts:
            n = int(counts[info["stem"]])
            delta = f"{(info['peak'] - old['peak']) * n:+9d}" if old else ""
            line += f" | {n:6d} {info['peak'] * n:11d} {delta}"
        if info["states"]:
            line += "  states " + ", ".join(f"{k}={v}" for k, v in info["states"].items())
        if issues:
            line += "  !! " + "; ".join(issues)
        print(line)
    if args.strict and failed:
        print(f"BUDGET FAIL: {failed} file(s)")
        return 1
    print("BUDGET OK" if not failed else f"BUDGET WARNINGS: {failed} file(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
