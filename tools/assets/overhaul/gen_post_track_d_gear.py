"""Export the compact Phase 4 weapons, armor, and O9 Weapon Crafting Station."""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "examples"))

import bpy
from generate_examples import box_part, export_gltf, make_flat_material, reset, stone, timber


STAGES = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")
LINEAGES = ("Goliath", "SwiftKin", "Stalker", "CragBorn", "AshWalker", "FenTidal")


def parent_parts(parent, parts):
    for name, obj in parts:
        obj.name = name
        if parent is not None:
            obj.parent = parent


def bench(output):
    reset()
    frame = make_flat_material("Mat_Frame", (0.26, 0.13, 0.06, 1.0))
    cover = make_flat_material("Mat_Cover", (0.32, 0.19, 0.09, 1.0))
    rock = make_flat_material("Mat_Stone", (0.30, 0.29, 0.26, 1.0))
    trim = make_flat_material("FactionTrim", (0.62, 0.22, 0.08, 1.0))
    for i, name in enumerate(STAGES):
        stage = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(stage)
        top = (0.78, 0.76, 0.36, 0.17)[i]
        parts = [
            ("Base_PierWest", stone((-0.69, 0.0, top * 0.43), (0.53, 0.95, top), rock)),
            ("Base_PierEast", stone((0.69, 0.0, top * 0.39), (0.56, 0.98, top * 0.9), rock)),
        ]
        for plank in range(3 if i < 3 else 2):
            parts.append(("Base_Plank" + str(plank), box_part(
                (0.03 * i, (plank - 1) * 0.34, top - 0.025 * plank),
                (2.08 - i * 0.28, 0.33, 0.12), frame, (0.0, -0.055 * i, 0.07 * i * plank))))
        if i < 3:
            parts.extend([
                ("Base_KnappingStone", stone((0.59, 0.06, top + 0.09), (0.48, 0.35, 0.18), rock)),
                ("Base_WorkPad", box_part((-0.27, 0.11, top + 0.044), (0.72, 0.40, 0.035), cover)),
            ])
        if i < 2:
            parts.extend([
                ("Base_ClubHaft", timber((-0.73, -0.07, top + 0.08), (-0.13, 0.16, top + 0.08), 0.039, frame, False)),
                ("Base_ClubHead", stone((-0.12, 0.16, top + 0.085), (0.23, 0.14, 0.12), frame)),
                ("Base_FlintChip", stone((0.19, -0.12, top + 0.078), (0.12, 0.09, 0.055), rock, 0.7)),
            ])
        for index, lineage in enumerate(LINEAGES):
            x = -0.78 + index * 0.067
            parts.append((f"Dress_{lineage}_Binding", box_part(
                (x, -0.38, top - 0.018), (0.055 + 0.018 * index, 0.048, 0.16), trim,
                (0.0, (index - 2) * 0.18, 0.0))))
        parent_parts(stage, parts)
        if i in (1, 2):
            smoke = bpy.data.objects.new("FX_Smoke", None)
            bpy.context.scene.collection.objects.link(smoke)
            smoke.parent = stage
            smoke.location = (0.58, 0.06, top)
    parent_parts(None, [("Collider-convcolonly", box_part((0.0, 0.0, 0.45), (2.2, 1.3, 0.9), rock))])
    export_gltf(output / "buildings" / "building_weapon_bench_o9_stages.glb")


def shield(mats, bone):
    width, height = (0.57, 0.62) if bone else (0.49, 0.53)
    parts = [("ShieldBoard", stone((0.0, 0.0, 0.045), (width, 0.090, height), mats["oak"], detail=1))]
    for x in (-0.12, 0.0, 0.12):
        parts.append(("Rib", box_part((x, -0.044, 0.05), (0.047, 0.035, height * 0.76),
                                      mats["bone" if bone else "bark"])))
    parts.append(("Grip", timber((-0.12, 0.032, 0), (0.12, 0.032, 0), 0.035, mats["skin"], False)))
    return parts


def helmet(mats, tier):
    material_key = ("skin", "bone", "black")[tier]
    parts = [("Crown", stone((0, 0.003, 0.13), (0.354, 0.316, 0.234), mats[material_key], detail=1))]
    for side in (-1, 1):
        parts.append(("CheekGuard", box_part((side * 0.147, 0.03, 0.065), (0.045, 0.13, 0.125),
                                              mats[material_key], (0, side * 0.27, 0))))
    if tier:
        parts.append(("Brow", box_part((0, 0.15, 0.122), (0.26, 0.044, 0.04), mats["bone"])))
    return parts


def leggings(mats, bone):
    parts = [("LegWrap", stone((0, 0.005, -0.115), (0.23, 0.223, 0.32), mats["skin"], detail=1))]
    if bone:
        parts.append(("ShinPlate", box_part((0, 0.097, -0.11), (0.145, 0.046, 0.23),
                                            mats["bone"], (0.13, 0, 0))))
    for z in (-0.06, -0.19):
        parts.append(("Tie", box_part((0, 0.001, z), (0.235, 0.228, 0.025), mats["bark"])))
    return parts


def boots(mats, pelt):
    parts = [("FootCover", stone((0, 0.061, -0.029), (0.212, 0.34, 0.15),
                                 mats["skin" if pelt else "oak"], detail=1)),
             ("Sole", box_part((0, 0.061, -0.074), (0.16, 0.26, 0.029), mats["bark"]))]
    if pelt:
        parts.append(("PeltCuff", stone((0, 0, 0.043), (0.21, 0.23, 0.13), mats["bone"], detail=1)))
    return parts


def club(mats):
    return [
        ("HardwoodHaft", timber((0, 0, -0.13), (0.015, 0, 0.44), 0.046, mats["oak"], False)),
        ("CarvedHead", stone((0.019, 0, 0.46), (0.168, 0.151, 0.30), mats["bark"], detail=1)),
        ("GripBinding", timber((0, 0, -0.068), (0.004, 0, 0.083), 0.053, mats["skin"], False)),
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    output = args.out_dir.resolve()
    bench(output)
    for name, build, *variant in (
        ("wooden_club", club), ("wood_shield", shield, False), ("bone_shield", shield, True),
        ("hide_hood", helmet, 0), ("bone_helm", helmet, 1), ("obsidian_helm", helmet, 2),
        ("hide_leggings", leggings, False), ("bone_greaves", leggings, True),
        ("hide_wraps", boots, False), ("pelt_boots", boots, True),
    ):
        mats = reset()
        parent_parts(None, build(mats, *variant))
        export_gltf(output / "gear" / (name + ".glb"))


if __name__ == "__main__":
    main()
