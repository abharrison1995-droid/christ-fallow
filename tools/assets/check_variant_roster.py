"""From the checkout root, compare consolidated review sources and bundled scenes."""
import argparse
import csv
import hashlib
import json
from pathlib import Path

SLOTS = {
    "Broad male": "broad", "Cropped male": "cropped", "Braided female": "braided",
    "Twin-knots female": "twin_knots", "Male chief": "chief_male", "Female chief": "chief_female",
}
ROOT = Path("assets/models/characters")


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def check(review):
    manifest = json.loads((ROOT / "variants/manifest.json").read_text())
    inventory = json.loads((review / "inventory.json").read_text())
    roles = {(r["stable_id"], r["role"]): r for r in inventory["roles"]}
    expected = {(v, key, role) for key, role in roles for v in ("normal", "possessed", "worshipper")
                if v != "worshipper" or not SLOTS[role].startswith("chief")}
    if len(expected) != 112 or len(manifest) != 70:
        raise ValueError("Incomplete roster")
    with (review / "models.csv").open() as stream:
        for row in csv.DictReader(stream):
            variant, key, role = (row[k] for k in ("variant", "stable_id", "role"))
            expected.remove((variant, key, role))
            slot = key + "_" + SLOTS[role]
            source = roles[key, role]
            record = source[variant]
            if row["source_normal_sha256"] != source["normal"]["glb_sha256"]:
                raise ValueError(slot)
            for ext in ("glb", "blend"):
                if not digest(row[ext]) == row[ext + "_sha256"] == record[ext + "_sha256"]:
                    raise ValueError(row[ext])
            if variant == "normal":
                if digest(ROOT / "normal" / (slot + ".glb")) != row["glb_sha256"]:
                    raise ValueError(slot)
                continue
            name = variant + "_" + slot
            entry = manifest[name]
            for field in ("role", "region", "lineage", "glb_sha256", "blend_sha256", "source_normal_sha256"):
                if entry[field] != row[field]:
                    raise ValueError(name + " " + field)
            if digest(ROOT / "variants" / (name + ".scn")) != entry["scene_sha256"]:
                raise ValueError(name)
    if expected:
        raise ValueError(expected)
    print("Verified 112 GLBs, 112 editable sources, 42 installed normals and 70 bundled scenes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("review", type=Path)
    check(parser.parse_args().review)
