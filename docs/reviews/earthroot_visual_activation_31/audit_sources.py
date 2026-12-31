#!/usr/bin/env python3
"""Verify the approved Earthroot GLBs and their local import dependencies."""
import csv
import hashlib
import json
import struct
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
BATCHES = ('irish_elk saiga plains_zebra european_mouflon', 'steppe_bison wild_yak toxodon titanohyrax', 'iguanodon pachycephalosaurus ankylosaurus styracosaurus', 'paraceratherium diplodocus homotherium albertosaurus', 'corsac_fox common_kestrel great_bustard european_ground_squirrel')

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def local(uri):
    assert uri.startswith("res://") and ".." not in uri
    return ROOT / uri[6:]

def glb(path):
    with path.open("rb") as stream:
        magic, version, length, size, kind = struct.unpack("<4sIIII", stream.read(20))
        assert magic == b"glTF" and version == 2 and kind == 0x4E4F534A
        assert length == path.stat().st_size
        return json.loads(stream.read(size))

def triangles(data):
    return sum(data["accessors"][p.get("indices", p["attributes"]["POSITION"])]["count"] // 3
               for mesh in data.get("meshes", []) for p in mesh["primitives"]
               if p.get("mode", 4) == 4)

def marker_bones(data):
    nodes = data["nodes"]
    parents = {child: i for i, node in enumerate(nodes) for child in node.get("children", [])}
    return {node["name"]: nodes[parents[i]].get("name", "")
            for i, node in enumerate(nodes)
            if node.get("name", "").startswith("HitZone_") and i in parents}

def inspect(uri, sha):
    path = local(uri)
    assert digest(path) == sha, uri
    imported = Path(str(path) + ".import")
    config = imported.read_text()
    assert f'source_file="{uri}"' in config, uri
    data = glb(path)
    external = [item["uri"] for kind in ("buffers", "images")
                for item in data.get(kind, [])
                if "uri" in item and not item["uri"].startswith("data:")]
    assert not external, (uri, external)
    for file in (path, imported):
        subprocess.run(["git", "ls-files", "--error-unmatch", str(file.relative_to(ROOT))],
                       cwd=ROOT, check=True, stdout=subprocess.DEVNULL)
    return data, {"path": uri, "sha256": sha, "import_sha256": digest(imported),
                  "triangles": triangles(data), "external_dependencies": external}

def main():
    manifests = json.loads((ROOT / "scripts/tools/regional30.json").read_text())
    contracts = json.loads((ROOT / "scripts/core/regional_visual_contracts.json").read_text())
    with (ROOT / "docs/reviews/wildlife_motion_rollout/grand_review/wildlife-dispositions.csv").open() as stream:
        reviewed = {row["key"]: row for row in csv.DictReader(stream)}
    result = {}
    for batch, names in enumerate(BATCHES, 1):
        for name in names.split():
            spec = manifests["earthroot_highlands/" + name]
            contract = contracts["earthroot_highlands/" + name]
            receipt = reviewed["earthroot_highlands/" + name]
            assert contract["scene"] == spec["scene"], name
            assert receipt["candidate_sha"] == spec["sha256"], name
            assert receipt["legacy_sha"] == spec["original_sha256"], name
            if receipt["candidate_tris"]:
                assert int(receipt["candidate_tris"]) == spec["triangles"], name
            original, source = inspect(spec["original"], spec["original_sha256"])
            candidate, visual = inspect(spec["scene"], spec["sha256"])
            assert visual["triangles"] == spec["triangles"], name
            raw_clips = [a["name"] for a in candidate.get("animations", [])]
            assert sorted(raw_clips) == sorted(spec["clips"]), name
            result[name] = {"batch": batch, "original": source, "candidate": visual,
                            "review_branch": receipt["branch"], "review_sha": receipt["review_sha"],
                            "master_sha256_reference": spec.get("master_sha256", spec.get("master")),
                            "source_raw_clips": [a["name"] for a in original.get("animations", [])],
                            "candidate_raw_clips": raw_clips, "marker_parent_bones": marker_bones(candidate),
                            "imported_clip_contract": contract["clips"]}
    print(json.dumps(result, indent=2, sort_keys=True))

if __name__ == "__main__":
    main()
