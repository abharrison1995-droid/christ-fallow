"""Check the 1,300-triangle cap on authored settlement and building models."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
from overhaul.verify_o0_contracts import read_glb_json

CAP = 1_300
MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
STAGES = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")
STOCK = ("Stock_Empty", "Stock_Half", "Stock_Full")


def mesh_triangles(gltf: dict, mesh_index: int) -> int:
    total = 0
    for primitive in gltf["meshes"][mesh_index]["primitives"]:
        mode = primitive.get("mode", 4)
        if mode not in (4, 5, 6):
            continue
        accessor = primitive.get("indices", primitive["attributes"]["POSITION"])
        count = gltf["accessors"][accessor]["count"]
        total += count // 3 if mode == 4 else max(0, count - 2)
    return total


def scene_triangles(gltf: dict) -> tuple[list[int], dict[int, int], list[int]]:
    nodes = gltf["nodes"]
    roots = gltf["scenes"][gltf.get("scene", 0)]["nodes"]
    by_mesh = [mesh_triangles(gltf, i) for i in range(len(gltf.get("meshes", [])))]
    own = [by_mesh[node["mesh"]] if "mesh" in node else 0 for node in nodes]
    totals: dict[int, int] = {}

    def visit(index: int) -> int:
        node = nodes[index]
        if node.get("name", "").lower().endswith(("-colonly", "-convcolonly")):
            own[index] = 0
            totals[index] = 0
        elif index not in totals:
            totals[index] = own[index] + sum(visit(child) for child in node.get("children", []))
        return totals[index]

    for root in roots:
        visit(root)
    return roots, totals, own


def building_counts(gltf: dict, roots: list[int], totals: dict[int, int], own: list[int]) -> dict[str, int]:
    nodes = gltf["nodes"]
    named = {nodes[index].get("name", ""): index for index in roots}
    missing = [name for name in STAGES if name not in named]
    if missing:
        raise ValueError(f"missing root stages: {', '.join(missing)}")
    uses_dressing = any(
        nodes[index].get("name", "").startswith("Dress_")
        for index in nodes[named["Stage_Intact"]].get("children", [])
    )
    shared = sum(totals[index] for index in roots if nodes[index].get("name", "") not in STAGES + STOCK)
    max_stock = max((totals[named[name]] for name in STOCK if name in named), default=0)
    counts = {}
    for stage in STAGES:
        stage_index = named[stage]
        base = own[stage_index] + shared
        dressing: dict[str, int] = {}
        for child in nodes[stage_index].get("children", []):
            name = nodes[child].get("name", "")
            if uses_dressing and name.startswith("Dress_"):
                lineage = name.split("_", 2)[1]
                dressing[lineage] = dressing.get(lineage, 0) + totals[child]
            else:
                base += totals[child]
        counts[stage] = base + max(dressing.values(), default=0)
        if stage != "Stage_Rubble":
            counts[stage] += max_stock
    return counts


def measure(path: Path, kind: str) -> tuple[dict[str, int], int]:
    gltf = read_glb_json(path)
    roots, totals, own = scene_triangles(gltf)
    total = sum(totals[index] for index in roots)
    if kind == "building":
        return building_counts(gltf, roots, totals, own), total
    if kind == "pack":
        return {gltf["nodes"][index]["name"]: totals[index] for index in roots}, total
    return {"prop": total}, total


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--building", type=Path, action="append", default=[], help="Staged building GLB")
    parser.add_argument("--prop", type=Path, action="append", default=[], help="Staged standalone prop GLB")
    parser.add_argument("--pack", type=Path, action="append", default=[], help="Staged festival GLB with separately spawned root modules")
    parser.add_argument("--audit", action="store_true", help="Report over-budget models without failing on the cap")
    args = parser.parse_args()

    files = [(kind, path) for kind in ("building", "prop", "pack") for path in getattr(args, kind)]
    if not files:
        files = [
            (kind, path)
            for kind, folder in (("building", "buildings"), ("prop", "environment/settlement"), ("pack", "props/festivals"))
            for path in sorted((MODELS / folder).glob("*.glb"))
        ]
    over = invalid = 0
    for kind, path in files:
        try:
            counts, total = measure(path, kind)
            peak = max(counts.values())
        except (OSError, ValueError, KeyError, IndexError, TypeError) as exc:
            print(f"ERROR {path.name} | {exc}", file=sys.stderr)
            invalid += 1
            continue
        over += peak > CAP
        status = "OVER" if peak > CAP else "PASS"
        detail = ", ".join(f"{name.removeprefix('Stage_')}={count}" for name, count in counts.items())
        print(f"{status} {path.name} | peak={peak} | {detail} | file tris={total} | bytes={path.stat().st_size}")
    print(f"SETTLEMENT TRIANGLES | {len(files)} files | {over} over {CAP} | {invalid} invalid")
    return int(invalid > 0 or (over > 0 and not args.audit) or not files)


if __name__ == "__main__":
    raise SystemExit(main())
