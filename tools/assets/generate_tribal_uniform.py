"""Generate the tribal uniform overlay for approach B of the shared uniform spike (C0, Job 10).

Each GLB is one skinned garment, a sleeveless tunic with a hem band, a belt and a short kilt,
bound to the shared 17-joint tribesman armature at node scale 1. The game mounts its mesh
under a lineage body's Skeleton3D, so one garment per gender fits every lineage: the lineage
bodies share the Crag-Born torso and the runtime rig scale sizes them. The garment follows the
base torso rings of the broad (man) and braided (woman) bodies, pushed out so it sits over
the body's own clothing.

The materials are placeholders. At runtime each one is recoloured from the tribe's attire:
Mat_UniformTunic, Mat_UniformKilt and Mat_UniformBelt, with a FactionTrim hem.

  blender.exe --background --factory-startup --python tools/assets/generate_tribal_uniform.py -- \
      --out assets/models/characters/uniform [man] [woman]
"""

import argparse
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_crag_born import PilotMesh, body  # noqa: E402
from generate_outfit_bodies_v2 import torso_ring  # noqa: E402
from generate_tribesman_rig import make_armature, material  # noqa: E402

AGES = {"man": "broad", "woman": "braided"}
OBJECT_NAME = "TribalUniform"


def capture_torso_rings(variant):
    """Run the base body only to keep its torso rings. Nothing it builds is kept."""
    probe = PilotMesh()

    def loft(profiles, surfaces, *args, **kwargs):
        if len(surfaces) == 8 and list(surfaces[2:4]) == ["leather", "trim"]:
            probe.torso_rings = (profiles, kwargs.get("sides", 8))

    probe.loft = loft
    probe.box_prism = lambda *args, **kwargs: None
    body(probe, variant, None)
    return probe.torso_rings


def garment_mesh(rings):
    mesh = PilotMesh()
    # Drop the base materials so the trim keeps the exact name FactionTrim, not FactionTrim.001.
    for stale in list(bpy.data.materials):
        bpy.data.materials.remove(stale)
    mesh.materials = {
        "tunic": material("Mat_UniformTunic", (0.42, 0.20, 0.08), 0.96),
        "kilt": material("Mat_UniformKilt", (0.22, 0.11, 0.05), 0.97),
        "belt": material("Mat_UniformBelt", (0.12, 0.07, 0.04), 0.95),
        "trim": material("FactionTrim", (0.62, 0.20, 0.09), 0.94),
    }
    mesh.torso_rings = rings
    sides = rings[1]
    # Tunic: a hem band of trim, then the body of the tunic up to the shoulders. Open at both ends.
    mesh.loft([
        torso_ring(mesh, 0.985, 0.018),
        torso_ring(mesh, 1.040, 0.015),
        torso_ring(mesh, 1.150, 0.013),
        torso_ring(mesh, 1.300, 0.013),
        torso_ring(mesh, 1.430, 0.012),
        torso_ring(mesh, 1.495, 0.010),
    ], ["trim", "tunic", "tunic", "tunic", "tunic"], sides=sides, cap_bottom=False, cap_top=False)
    # Belt over the tunic.
    mesh.loft([torso_ring(mesh, 1.050, 0.024), torso_ring(mesh, 1.095, 0.024)], ["belt"],
              sides=sides, cap_bottom=False, cap_top=False)
    # Kilt from under the hem, flared so the thighs swing inside it.
    mesh.loft([
        torso_ring(mesh, 1.000, 0.014),
        torso_ring(mesh, 0.840, 0.024),
        torso_ring(mesh, 0.640, 0.046),
    ], ["kilt", "kilt"], sides=sides, cap_bottom=False, cap_top=False)
    return mesh


def build(age, out_dir):
    variant = AGES[age]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rings = capture_torso_rings(variant)
    armature = make_armature()
    mesh = garment_mesh(rings)
    mesh.build(armature, bake_ao=True)
    bpy.data.objects["TribesmanMesh"].name = OBJECT_NAME
    bpy.context.view_layer.update()
    path = out_dir / f"tribal_tunic_{age}.glb"
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", export_skins=True,
        export_animations=False, export_apply=False,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False,
    )
    print(f"BUILT {path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ages", nargs="*", help="man, woman, or both when left out.")
    parser.add_argument("--out", required=True, type=Path, help="Output directory for the GLBs.")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    for age in args.ages or AGES:
        if age not in AGES:
            parser.error(f"unknown age {age!r}; choose from {', '.join(AGES)}")
        build(age, args.out.resolve())
