"""Assemble the reviewed Valley and Forest assets in a disposable GV project."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tarfile
import zipfile

REPO = Path(__file__).resolve().parents[2]
WAVE6 = "ga-wave6-o0-contracts"
WAVE8 = "ga-wave8"
SOURCES = (
    "scripts/core/overhaul_terrain_appearance.gd",
    "scripts/core/shrine_rules.gd",
    "scripts/systems/regional_dressing.gd",
    "scripts/systems/world_generator.gd",
    "scripts/tools/build_gv_review.gd",
)

# Runtime destinations use the existing asset contracts, including site IDs.
ENVIRONMENT = {
    WAVE6: {
        "rock_outcrop_temperate_valley": ("rock_outcrop_temperate_valley",),
        "rock_outcrop_dense_forest": ("rock_outcrop_dense_forest",),
        "landmark_cat_megalith": ("landmark_first_hearth_stones", "landmark_amber_steps"),
        "landmark_cat_vista_cairn": ("landmark_valley_crown_vista", "landmark_sunfall_clearing"),
        "landmark_cat_hot_spring": ("landmark_hearthspring",),
        "landmark_cat_giant_bones": ("landmark_fallow_rib_cage",),
        "landmark_cat_ochre_cliff": ("landmark_ochre_wall",),
        "landmark_cat_waterfall_ledge": ("landmark_deercall_falls",),
        "bone_cave_temperate": ("landmark_hollow_bark_cave",),
        "bone_shrine_cairn": ("bone_shrine_cairn",),
        "bone_shrine_rib_arch": ("bone_shrine_rib_arch",),
        "bone_shrine_skull_pole": ("bone_shrine_skull_pole",),
        "ritual_site_ring": ("ritual_site_ring",),
        "ritual_site_hearth_monolith": ("ritual_site_hearth_monolith",),
        "ritual_site_timber_gate": ("ritual_site_timber_gate",),
    },
    WAVE8: {
        "flora_valley_oak": ("flora_valley_oak",),
        "flora_valley_meadow_tuft": ("flora_valley_meadow_tuft",),
        "flora_forest_canopy_giant": ("flora_forest_canopy_giant", "landmark_dawnroot"),
        "flora_forest_fern_cluster": ("flora_forest_fern_cluster",),
        "resource_river_clay": ("resource_river_clay",),
        "resource_heartwood": ("resource_heartwood",),
    },
}
WILDLIFE = ("apex_crowned_stag", "apex_shadow_stalker", "deer", "dire_wolf", "sabertooth", "tusked_boar")
AMBIENCE = ("ambience_awakening_valley", "ambience_sunbough_forest")


def preview_files(stage_root):
    for wave, assets in ENVIRONMENT.items():
        for source, destinations in assets.items():
            for destination in destinations:
                yield stage_root / wave / "glbs" / f"{source}.glb", f"assets/models/environment/{destination}.glb"
    for name in WILDLIFE:
        yield stage_root / WAVE6 / "glbs" / f"{name}.glb", f"assets/models/wildlife/{name}.glb"
    for name in AMBIENCE:
        yield stage_root / WAVE8 / "audio" / f"{name}.ogg", f"assets/audio/ambience/{name}.ogg"


def read_promotion(path):
    targets = {destination for _, destination in preview_files(Path())}
    expected = targets | {target + ".import" for target in targets}
    with zipfile.ZipFile(path) as archive:
        entries = archive.namelist()
        if len(entries) != len(expected) + 1 or set(entries) != expected | {"promotion-manifest.json"}:
            raise ValueError("The promotion archive must contain the exact GV assets and import sidecars.")
        report = json.loads(archive.read("promotion-manifest.json"))
        files = {name: archive.read(name) for name in expected}
    actual = {name: hashlib.sha256(data).hexdigest() for name, data in files.items()}
    if actual != report["sha256"]:
        raise ValueError("Promotion archive checksums do not match its manifest.")
    reviewed = report["review_manifest"]["staged_assets"]
    if len(reviewed) != len(targets) or {item["destination"]: item["sha256"] for item in reviewed} != {
        name: actual[name] for name in targets
    }:
        raise ValueError("Promotion assets do not match the owner-approved review manifest.")
    return files, reviewed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="A new directory outside the checkout.")
    parser.add_argument("--staged", type=Path, default=REPO / "captures" / "galleries")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--baseline", action="store_true", help="Use the existing live assets.")
    modes.add_argument("--promotion", type=Path, help="Apply the verified GV ZIP to the committed project only.")
    args = parser.parse_args()
    out = args.output.resolve()
    if out == REPO or REPO in out.parents or out.exists():
        parser.error("Choose a new preview directory outside the checkout.")
    staged = args.staged.resolve()
    files = [] if args.baseline or args.promotion else list(preview_files(staged))
    promoted, reviewed = {}, []
    if args.promotion:
        try:
            promoted, reviewed = read_promotion(args.promotion)
        except (OSError, ValueError, KeyError, zipfile.BadZipFile) as error:
            parser.exit(1, f"{error}\n")
    missing = [source for source, _ in files if not source.is_file()]
    if missing:
        parser.error("Missing reviewed staging files:\n" + "\n".join(map(str, missing)))
    if not args.promotion:
        for relative in SOURCES:
            if not (REPO / relative).is_file():
                parser.error(f"Missing GV source file: {relative}")
    out.mkdir(parents=True)
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=REPO, text=True).strip()
    with subprocess.Popen(["git", "archive", revision], cwd=REPO, stdout=subprocess.PIPE) as process:
        with tarfile.open(fileobj=process.stdout, mode="r|") as archive:
            archive.extractall(out, filter="data")
        if process.wait():
            raise SystemExit("git archive failed.")
    mode = "baseline" if args.baseline else "staged preview"
    if args.promotion:
        mode = "promotion candidate"
        for path, data in promoted.items():
            target = out / path
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
    else:
        for relative in SOURCES:
            shutil.copyfile(REPO / relative, out / relative)
    manifest = {"base_commit": revision, "mode": mode, "staged_assets": reviewed}
    for source, path in files:
        target = out / path
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)
        manifest["staged_assets"].append({
            "source": source.relative_to(staged).as_posix(),
            "destination": path,
            "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
        })
    (out / "gv-assets.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"{out} | {mode} | {len(manifest['staged_assets'])} runtime files")


if __name__ == "__main__":
    main()
