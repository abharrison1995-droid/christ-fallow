"""Wave 8B — Tribesman Modular Variations & Missing Role Kits (18 GLBs).

Exports rigid bone-socket gear GLBs (<= 400 tris each, FactionTrim only where faction
color belongs, zero embedded textures) matching the 17-bone TribesmanArmature origins:
  - 9 Modular Character / Rank / State Socket Props:
      gear_var_elder_beard (Head)
      gear_var_shaman_antlers (Head)
      gear_var_war_mask (Head)
      gear_var_rank2_necklace (Chest)
      gear_var_rank3_crest (Chest, FactionTrim)
      gear_var_rank4_browband (Head)
      gear_var_rank5_mantle (Chest, FactionTrim)
      gear_var_arena_laurel (Head)
      gear_var_wound_sling (Chest)
  - 9 Missing Role & O4b Travelling-Group Kits:
      gear_farmer_hoe (Hand.R)
      gear_farmer_pouch (Chest)
      gear_herder_crook (Hand.R)
      gear_herder_rope (Chest)
      gear_porter_pack_wood (Chest back)
      gear_porter_pack_stone (Chest back)
      gear_porter_pack_food (Chest back)
      gear_scout_cloak (Chest, FactionTrim)
      gear_warband_banner (Hand.L, FactionTrim)

Renders worn previews on live lineage bodies (Crag-Born, Goliath, Stalker) into raw/.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w8b_tribesman_kits.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(HERE))

from generate_crag_born import PilotMesh, export
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave8"

# Native bone head positions on the 17-bone TribesmanArmature (Z-up Blender rest pose)
BONE_LOCS = {
    "Head": (0.0, 0.02, 1.57),
    "Chest": (0.0, 0.0, 1.27),
    "Hand.R": (-0.445, 0.021, 0.94),
    "Hand.L": (0.445, 0.021, 0.94),
}


def _prune_unused_materials(obj: bpy.types.Object) -> None:
    used = {p.material_index for p in obj.data.polygons}
    keep = [m for idx, m in enumerate(obj.data.materials) if idx in used]
    remap = {old_idx: new_idx for new_idx, old_idx in enumerate([i for i in range(len(obj.data.materials)) if i in used])}
    for p in obj.data.polygons:
        p.material_index = remap[p.material_index]
    obj.data.materials.clear()
    for m in keep:
        obj.data.materials.append(m)


# ---------------------------------------------------------------------------
# 9 Modular Character / Rank / State Socket Props
# ---------------------------------------------------------------------------


def gear_var_elder_beard(mesh: PilotMesh) -> None:
    """Head socket: full braided elder beard + moustache."""
    mesh.tube([
        ((0.0, 0.135, 0.055), 0.092, 0.032, "Head"),
        ((0.0, 0.145, -0.025), 0.072, 0.034, "Head"),
        ((0.0, 0.132, -0.115), 0.046, 0.028, "Head"),
        ((0.0, 0.118, -0.180), 0.020, 0.016, "Head"),
    ], ["straw", "straw", "straw"], sides=6)
    for side in (-1, 1):
        mesh.bar((side * 0.015, 0.148, 0.078), (side * 0.095, 0.125, 0.045), 0.024, "straw", "Head")
    mesh.bar((-0.022, 0.122, -0.140), (0.022, 0.122, -0.140), 0.022, "bone", "Head")


def gear_var_shaman_antlers(mesh: PilotMesh) -> None:
    """Head socket: carved skull brow + branching stag antlers."""
    mesh.tube([
        ((0.0, 0.010, 0.145), 0.155, 0.145, "Head"),
        ((0.0, 0.012, 0.205), 0.148, 0.136, "Head"),
    ], ["hide"], sides=8)
    mesh.plate([(0.0, 0.148, 0.225), (-0.068, 0.148, 0.135), (0.0, 0.148, 0.080), (0.068, 0.148, 0.135)], 0.022, "bone", "edge", "Head")
    for side in (-1, 1):
        mesh.tube([
            ((side * 0.095, 0.025, 0.215), 0.026, 0.026, "Head"),
            ((side * 0.175, 0.005, 0.345), 0.020, 0.020, "Head"),
            ((side * 0.235, -0.025, 0.495), 0.010, 0.010, "Head"),
        ], ["bone", "bone"], sides=5)
        mesh.bar((side * 0.165, 0.010, 0.325), (side * 0.245, 0.075, 0.375), 0.014, "bone", "Head")
        mesh.bar((side * 0.195, -0.010, 0.405), (side * 0.135, 0.035, 0.485), 0.012, "bone", "Head")


def gear_var_war_mask(mesh: PilotMesh) -> None:
    """Head socket: painted bone & flint tribal war mask."""
    mesh.plate([
        (0.0, 0.145, 0.205), (-0.115, 0.135, 0.135), (-0.095, 0.138, -0.005),
        (0.0, 0.148, -0.045), (0.095, 0.138, -0.005), (0.115, 0.135, 0.135),
    ], 0.024, "bone", "wood", "Head")
    for side in (-1, 1):
        mesh.bar((side * 0.048, 0.168, 0.115), (side * 0.088, 0.158, 0.095), 0.016, "flint", "Head")
        mesh.bar((side * 0.025, 0.166, 0.035), (side * 0.078, 0.156, 0.015), 0.014, "auburn", "Head")


def gear_var_rank2_necklace(mesh: PilotMesh) -> None:
    """Chest socket: Rank II predator-fang collar necklace."""
    mesh.tube([
        ((0.0, 0.005, 0.215), 0.138, 0.118, "Chest"),
        ((0.0, 0.005, 0.245), 0.128, 0.108, "Chest"),
    ], ["leather"], sides=8)
    for i in range(7):
        ang = (i - 3) * 0.34
        x = 0.138 * math.sin(ang)
        y = 0.124 * math.cos(ang)
        z = 0.218 - 0.012 * abs(i - 3)
        mesh.bar((x, y, z), (x * 1.05, y + 0.015, z - 0.068), 0.016, "bone", "Chest", sides=5)


def gear_var_rank3_crest(mesh: PilotMesh) -> None:
    """Chest socket: Rank III faction-dyed shoulder feather crest."""
    for side in (-1, 1):
        mesh.bar((side * 0.18, 0.0, 0.15), (side * 0.28, -0.02, 0.18), 0.045, "hide", "Chest")
        for k in range(3):
            ox = side * (0.21 + 0.035 * k)
            mesh.plate([
                (ox, -0.03, 0.18), (ox + side * 0.05, -0.05, 0.32 - k * 0.02),
                (ox + side * 0.02, -0.06, 0.36 - k * 0.02), (ox - side * 0.02, -0.03, 0.22),
            ], 0.012, "trim", "bone", "Chest")


def gear_var_rank4_browband(mesh: PilotMesh) -> None:
    """Head socket: Rank IV horned veteran browband."""
    mesh.tube([
        ((0.0, 0.008, 0.145), 0.162, 0.152, "Head"),
        ((0.0, 0.008, 0.195), 0.156, 0.146, "Head"),
    ], ["leather"], sides=10)
    mesh.plate([(-0.045, 0.158, 0.145), (0.045, 0.158, 0.145), (0.030, 0.158, 0.215), (-0.030, 0.158, 0.215)], 0.018, "flint", "bone", "Head")
    for side in (-1, 1):
        mesh.tube([
            ((side * 0.145, 0.035, 0.165), 0.028, 0.028, "Head"),
            ((side * 0.205, 0.065, 0.225), 0.018, 0.018, "Head"),
            ((side * 0.185, 0.095, 0.295), 0.005, 0.005, "Head"),
        ], ["bone", "bone"], sides=5)


def gear_var_rank5_mantle(mesh: PilotMesh) -> None:
    """Chest socket: Rank V warlord trophy pelt & skull shoulder mantle."""
    mesh.plate([
        (-0.27, -0.02, 0.20), (0.27, -0.02, 0.20),
        (0.22, -0.14, -0.26), (-0.22, -0.14, -0.26),
    ], 0.036, "fur", "trim", "Chest")
    for side in (-1, 1):
        mesh.plate([
            (side * 0.19, 0.04, 0.22), (side * 0.30, 0.02, 0.24),
            (side * 0.28, -0.04, 0.10), (side * 0.17, -0.02, 0.12),
        ], 0.032, "bone", "hide", "Chest")
        mesh.bar((side * 0.25, 0.04, 0.22), (side * 0.32, 0.08, 0.31), 0.018, "bone", "Chest")


def gear_var_arena_laurel(mesh: PilotMesh) -> None:
    """Head socket: Arena Champion bone-tooth trophy brow."""
    mesh.tube([
        ((0.0, 0.010, 0.150), 0.160, 0.150, "Head"),
        ((0.0, 0.010, 0.190), 0.154, 0.144, "Head"),
    ], ["bone"], sides=10)
    for i in range(6):
        ang = (i - 2.5) * 0.42
        x = 0.152 * math.sin(ang)
        y = 0.142 * math.cos(ang)
        mesh.bar((x, y, 0.175), (x * 1.15, y * 1.15, 0.255), 0.018, "edge" if i in (2, 3) else "bone", "Head", sides=5)


def gear_var_wound_sling(mesh: PilotMesh) -> None:
    """Chest socket: wrapped hide bandage & splint sling for convalescing units."""
    mesh.tube([
        ((0.0, 0.005, -0.05), 0.228, 0.155, "Chest"),
        ((0.0, 0.005, 0.10), 0.242, 0.152, "Chest"),
    ], ["straw"], sides=8)
    mesh.bar((-0.18, 0.13, 0.15), (0.19, 0.13, -0.06), 0.034, "reed", "Chest")
    mesh.bar((0.18, -0.13, -0.06), (-0.18, -0.13, 0.15), 0.032, "reed", "Chest")


# ---------------------------------------------------------------------------
# 9 Missing Role & O4b Travelling-Group Kits
# ---------------------------------------------------------------------------


def gear_farmer_hoe(mesh: PilotMesh) -> None:
    """Hand.R socket: antler & flint-tine digging hoe."""
    mesh.bar((0, 0, -0.32), (0, 0, 0.62), 0.036, "wood")
    mesh.bar((0, 0, -0.10), (0, 0, 0.14), 0.048, "leather")
    mesh.plate([
        (-0.04, 0, 0.56), (0.28, 0, 0.46), (0.34, 0, 0.34), (0.04, 0, 0.44),
    ], 0.028, "bone", "edge")


def gear_farmer_pouch(mesh: PilotMesh) -> None:
    """Chest/hip-sling socket: woven seed pouch & sun-wrap sash."""
    mesh.bar((-0.18, 0.12, 0.15), (0.16, 0.10, -0.22), 0.032, "leather")
    mesh.tube([
        ((0.17, 0.04, -0.30), 0.095, 0.065, "Chest"),
        ((0.17, 0.04, -0.16), 0.108, 0.072, "Chest"),
        ((0.17, 0.04, -0.11), 0.065, 0.045, "Chest"),
    ], ["reed", "straw"], sides=7)


def gear_herder_crook(mesh: PilotMesh) -> None:
    """Hand.R socket: curved wooden shepherd/tamer crook."""
    mesh.bar((0, 0, -0.56), (0, 0, 0.55), 0.034, "wood")
    mesh.bar((0, 0, -0.08), (0, 0, 0.12), 0.046, "leather")
    mesh.tube([
        ((0.0, 0.0, 0.55), 0.030, 0.030, "Chest"),
        ((0.06, 0.0, 0.72), 0.028, 0.028, "Chest"),
        ((0.16, 0.0, 0.74), 0.024, 0.024, "Chest"),
        ((0.20, 0.0, 0.62), 0.018, 0.018, "Chest"),
    ], ["wood", "wood", "bone"], sides=6)


def gear_herder_rope(mesh: PilotMesh) -> None:
    """Chest socket: coiled braided tether rope + feed horn satchel."""
    for i in range(3):
        off = i * 0.032
        mesh.tube([
            ((-0.14 + off, 0.11, 0.14), 0.032, 0.032, "Chest"),
            ((0.14 + off * 0.4, 0.12, -0.18), 0.032, 0.032, "Chest"),
        ], ["straw"], sides=6)
    mesh.bar((0.16, -0.06, -0.22), (0.20, 0.08, -0.05), 0.055, "hide")


def gear_porter_pack_wood(mesh: PilotMesh) -> None:
    """Chest back-mount: heavy A-frame porter pack loaded with timber logs."""
    for sx in (-0.13, 0.13):
        mesh.bar((sx, -0.16, -0.34), (sx, -0.18, 0.28), 0.028, "wood")
    mesh.bar((-0.18, -0.17, -0.18), (0.18, -0.17, -0.18), 0.024, "leather")
    for i, z in enumerate((-0.06, 0.08, 0.22)):
        mesh.bar((-0.26, -0.24, z), (0.26, -0.24, z + (0.04 if i % 2 else -0.03)), 0.062, "wood" if i != 1 else "auburn", sides=6)
    mesh.bar((-0.12, 0.12, 0.14), (-0.12, -0.16, 0.14), 0.024, "leather")
    mesh.bar((0.12, 0.12, 0.14), (0.12, -0.16, 0.14), 0.024, "leather")


def gear_porter_pack_stone(mesh: PilotMesh) -> None:
    """Chest back-mount: reinforced porter basket loaded with quarried stone & flint."""
    mesh.tube([
        ((0.0, -0.24, -0.24), 0.16, 0.11, "Chest"),
        ((0.0, -0.25, 0.02), 0.21, 0.14, "Chest"),
        ((0.0, -0.24, 0.18), 0.22, 0.14, "Chest"),
    ], ["hide", "reed"], sides=7)
    for x, z, s in ((-0.08, 0.22, "flint"), (0.09, 0.20, "edge"), (0.0, 0.25, "flint")):
        mesh.bar((x - 0.05, -0.24, z - 0.04), (x + 0.05, -0.24, z + 0.06), 0.068, s, sides=5)


def gear_porter_pack_food(mesh: PilotMesh) -> None:
    """Chest back-mount: twin grain sacks + smoked provisions pack."""
    for sx in (-0.10, 0.10):
        mesh.tube([
            ((sx, -0.23, -0.20), 0.095, 0.085, "Chest"),
            ((sx, -0.24, 0.04), 0.110, 0.095, "Chest"),
            ((sx, -0.22, 0.20), 0.055, 0.050, "Chest"),
        ], ["straw", "reed"], sides=7)
    mesh.bar((-0.18, -0.20, -0.02), (0.18, -0.20, -0.02), 0.026, "leather")


def gear_scout_cloak(mesh: PilotMesh) -> None:
    """Chest socket: hooded trailing scout travel cloak with faction clasp."""
    mesh.plate([
        (-0.23, -0.04, 0.18), (0.23, -0.04, 0.18),
        (0.28, -0.18, -0.52), (-0.28, -0.18, -0.52),
    ], 0.024, "hide", "leather", "Chest")
    mesh.tube([
        ((0.0, -0.02, 0.18), 0.155, 0.130, "Chest"),
        ((0.0, -0.06, 0.26), 0.135, 0.120, "Chest"),
    ], ["fur"], sides=7)
    mesh.bar((-0.11, 0.15, 0.15), (0.11, 0.15, 0.15), 0.032, "trim", "Chest")


def gear_warband_banner(mesh: PilotMesh) -> None:
    """Hand.L socket: tall squad standard-bearer totem pole with faction pennant."""
    mesh.bar((0, 0, -0.62), (0, 0, 1.32), 0.034, "wood")
    mesh.bar((-0.34, 0, 1.18), (0.34, 0, 1.18), 0.026, "bone")
    mesh.plate([
        (-0.28, 0, 1.16), (0.28, 0, 1.16), (0.24, 0, 0.44),
        (0.0, 0, 0.28), (-0.24, 0, 0.44),
    ], 0.016, "trim", "hide")
    mesh.bar((0, 0, 1.32), (0, 0, 1.48), 0.038, "bone")


SPECS = [
    ("gear_var_elder_beard", "Head", "crag_born_broad", gear_var_elder_beard, (0.55, 1.35, 1.75), (0.0, 0.08, 1.60)),
    ("gear_var_shaman_antlers", "Head", "stalker_braided", gear_var_shaman_antlers, (0.75, 1.70, 1.98), (0.0, 0.05, 1.74)),
    ("gear_var_war_mask", "Head", "goliath_broad", gear_var_war_mask, (0.45, 1.35, 1.76), (0.0, 0.10, 1.65)),
    ("gear_var_rank2_necklace", "Chest", "crag_born_broad", gear_var_rank2_necklace, (0.55, 1.45, 1.56), (0.0, 0.08, 1.38)),
    ("gear_var_rank3_crest", "Chest", "goliath_broad", gear_var_rank3_crest, (0.85, 1.75, 1.65), (0.0, 0.0, 1.42)),
    ("gear_var_rank4_browband", "Head", "crag_born_broad", gear_var_rank4_browband, (0.60, 1.45, 1.84), (0.0, 0.06, 1.68)),
    ("gear_var_rank5_mantle", "Chest", "goliath_broad", gear_var_rank5_mantle, (-1.15, -1.85, 1.58), (0.0, 0.0, 1.30)),
    ("gear_var_arena_laurel", "Head", "crag_born_broad", gear_var_arena_laurel, (0.55, 1.40, 1.84), (0.0, 0.08, 1.68)),
    ("gear_var_wound_sling", "Chest", "stalker_braided", gear_var_wound_sling, (0.65, 1.55, 1.48), (0.0, 0.08, 1.28)),
    ("gear_farmer_hoe", "Hand.R", "crag_born_broad", gear_farmer_hoe, (-1.25, 1.95, 1.42), (-0.15, 0.05, 1.05)),
    ("gear_farmer_pouch", "Chest", "stalker_braided", gear_farmer_pouch, (0.85, 1.65, 1.42), (0.05, 0.05, 1.18)),
    ("gear_herder_crook", "Hand.R", "crag_born_broad", gear_herder_crook, (-1.25, 2.00, 1.44), (-0.15, 0.05, 1.05)),
    ("gear_herder_rope", "Chest", "goliath_broad", gear_herder_rope, (0.85, 1.65, 1.45), (0.0, 0.05, 1.24)),
    ("gear_porter_pack_wood", "Chest", "crag_born_broad", gear_porter_pack_wood, (-1.45, -1.75, 1.62), (0.0, -0.10, 1.25)),
    ("gear_porter_pack_stone", "Chest", "goliath_broad", gear_porter_pack_stone, (-1.45, -1.75, 1.62), (0.0, -0.10, 1.25)),
    ("gear_porter_pack_food", "Chest", "stalker_braided", gear_porter_pack_food, (-1.45, -1.75, 1.62), (0.0, -0.10, 1.25)),
    ("gear_scout_cloak", "Chest", "stalker_braided", gear_scout_cloak, (-1.55, -1.90, 1.55), (0.0, -0.08, 1.15)),
    ("gear_warband_banner", "Hand.L", "goliath_broad", gear_warband_banner, (1.55, 2.55, 1.65), (0.15, 0.0, 1.25)),
]


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    for stem, bone_name, body_stem, builder_fn, cloc, ctgt in SPECS:
        # 1. Export rigid bone-socket GLB (avoid tint-substring 'banner' on node name)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        mesh = PilotMesh()
        builder_fn(mesh)
        node_name = "WarbandStandard" if stem == "gear_warband_banner" else stem
        obj = mesh.build_mesh(node_name)
        _prune_unused_materials(obj)
        export(glbs / f"{stem}.glb", False)

        # 2. Render worn on live lineage body
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bru.setup_render(width=400, height=300, samples=8)
        bru.add_gallery_lights_and_ground(ground_size=24.0)
        cam = bru.ensure_camera()
        lin = "crag_born" if body_stem.startswith("crag_born") else ("goliath" if body_stem.startswith("goliath") else "stalker")
        bru.import_glb_group(f"assets/models/characters/lineages/{lin}/{body_stem}.glb", "Ref_Body", location=(0.0, 0.0, 0.0))
        gear_grp = bru.import_glb_group(
            str((glbs / f"{stem}.glb").relative_to(bru.REPO_ROOT)),
            f"Gear_{stem}",
            location=BONE_LOCS[bone_name],
        )
        if bone_name.startswith("Hand."):
            gear_grp.rotation_euler = (math.radians(78), 0.0, 0.0)
        bru.render_to_file(cam, cloc, ctgt, raw / f"w8b_{stem}.png", lens=40.0)

    print(f"WAVE 8B OK: {len(SPECS)} GLBs written to {glbs}")


if __name__ == "__main__":
    main()
