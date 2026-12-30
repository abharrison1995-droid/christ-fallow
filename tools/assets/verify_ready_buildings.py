"""Audit the 29 December authored GLBs separately from live assembly costs."""

import argparse
import ast
import csv
import hashlib
from pathlib import Path

from verify_settlement_triangles import MODELS, measure

MANIFEST = Path(__file__).with_name("ready_buildings.csv")
AUTHORED_CAP = 2000


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="Flat directory of 34 original GLBs")
    args = parser.parse_args()
    source = (MODELS.parents[1] / "scripts/systems/settlement_props.gd").read_text()
    props = ast.literal_eval(source.split("const PROPS := ", 1)[1].split("\n}", 1)[0] + "\n}")
    seen = set()
    families = set()
    with MANIFEST.open() as stream:
        for row in csv.DictReader(stream):
            path = args.directory / Path(row["model"]).name
            key = row["family"]
            if path in seen or hashlib.sha256(path.read_bytes()).hexdigest() != row["sha256"]:
                raise ValueError(f"Duplicate or different model: {path}")
            seen.add(path)
            families.add(key)
            counts, _ = measure(path, "building")
            peak = max(counts.values())
            if peak > AUTHORED_CAP or len(counts) != 4:
                raise ValueError(f"Invalid authored stages: {path} {counts}")
            # All current dressing slots populated, including full feed. Excludes
            # generated terrain, crops, FX, HUD and actors. Never a runtime pass.
            extra = sum(measure(MODELS / "environment/settlement" / (name + ".glb"), "prop")[1]
                        for name, _ in props.get(key, []))
            estimate = max(count + (0 if stage == "Stage_Rubble" else extra)
                           for stage, count in counts.items())
            print(f"{key} {path.name} authored={peak} current_props={extra} estimate={estimate}")
    if len(seen) != 34 or len(families) != 19:
        raise ValueError("Expected exactly 19 families and 34 GLBs")
    print("AUTHORED CHECK PASSED 19 families, 34 models, 136 states")


if __name__ == "__main__":
    main()
