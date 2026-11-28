"""Package the assets from the owner-approved Gate GV preview for the asset lane."""

import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import subprocess
import zipfile

from prepare_gv_preview import REPO, preview_files


MIB = 1024 * 1024


def digest(data):
    return hashlib.sha256(data).hexdigest()


def tracked_assets():
    tree = subprocess.check_output(
        ["git", "ls-tree", "-rlz", "HEAD", "--", "assets"], cwd=REPO, text=True, encoding="utf-8"
    )
    sizes = {}
    for entry in tree.rstrip("\0").split("\0"):
        metadata, path = entry.split("\t", 1)
        sizes[path] = int(metadata.split()[-1])
    return sizes


def package(manifest_path, preview, staged, output):
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    reviewed = {item["destination"]: item for item in manifest["staged_assets"]}
    expected = {destination: source for source, destination in preview_files(staged)}
    if (manifest["mode"] != "staged preview" or len(reviewed) != len(manifest["staged_assets"])
            or reviewed.keys() != expected.keys()):
        raise ValueError("The review manifest does not match the GV runtime asset list.")

    files = {}
    for destination, source in expected.items():
        item = reviewed[destination]
        if source != staged / PurePosixPath(item["source"]):
            raise ValueError(f"Unexpected reviewed source for {destination}.")
        data = source.read_bytes()
        if digest(data) != item["sha256"] or (preview / destination).read_bytes() != data:
            raise ValueError(f"The staged and reviewed bytes differ for {destination}.")
        files[destination] = data
        sidecar = (preview / (destination + ".import")).read_bytes()
        if f'source_file="res://{destination}"'.encode() not in sidecar.splitlines():
            raise ValueError(f"Incorrect Godot import destination for {destination}.")
        files[destination + ".import"] = sidecar

    current = tracked_assets()
    projected = current | {path: len(data) for path, data in files.items()}
    if max(projected.values()) > 25 * MIB or sum(projected.values()) > 200 * MIB:
        raise ValueError("The projected assets tree exceeds the binary budget.")
    report = {
        "review_manifest": manifest,
        "comparison_commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=REPO, text=True).strip(),
        "existing_paths": sorted(current.keys() & files.keys()),
        "current_assets_bytes": sum(current.values()),
        "projected_assets_bytes": sum(projected.values()),
        "sha256": {path: digest(data) for path, data in files.items()},
    }
    with zipfile.ZipFile(output, "x", zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
        for path, data in sorted(files.items()):
            archive.writestr(path, data)
        archive.writestr("promotion-manifest.json", json.dumps(report, indent=2) + "\n")
    with zipfile.ZipFile(output) as archive:
        contents_match = all(digest(archive.read(path)) == sha for path, sha in report["sha256"].items())
        if archive.testzip() is not None or not contents_match:
            raise ValueError("Promotion archive integrity check failed.")
    print(f"{output} | {len(reviewed)} reviewed assets, {len(files) - len(reviewed)} import sidecars")
    print(f"Projected assets: {sum(projected.values()) / MIB:.2f} MiB, {len(report['existing_paths'])} existing paths in archive")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("preview", type=Path)
    parser.add_argument("output", type=Path, help="A new zip outside the checkout.")
    parser.add_argument("--staged", type=Path, default=REPO / "captures" / "galleries")
    args = parser.parse_args()
    output = args.output.resolve()
    if REPO in output.parents or output == REPO or output.exists() or output.suffix.lower() != ".zip":
        parser.error("Choose a new .zip outside the checkout.")
    try:
        package(args.manifest, args.preview.resolve(), args.staged.resolve(), output)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
