"""Wave 9A — A6 Skinned Zone Armor (36 GLBs) & Snapped Stuck Projectiles (2 GLBs).

Exports 38 O0-validated GLBs under captures/galleries/ga-wave9/glbs/:
  - 36 skinned armor GLBs: armor_<material>_t<tier>_<zone>.glb
      materials: padded, layered, plate
      tiers: 1, 2, 3 (Tier 3 carries FactionTrim accents; Tiers 1-2 have zero FactionTrim)
      zones: head, torso, arms, legs (bound to the 17-bone TribesmanArmature, zero animations)
  - 2 rigid snapped projectiles: stuck_arrow_snapped.glb, stuck_javelin_snapped.glb
      entry point at (0, 0, 0), buried flint point along -Z (glTF), snapped splintered shaft +Z (glTF)

Renders fit tests on Crag-Born, Goliath, and Stalker, bent torso Attack/Hit deformation
checks, and close-up/embedded projectile renders into captures/galleries/ga-wave9/raw/.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w9a_a6_skinned_armor.py
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(HERE))

import blender_render_utils as bru  # noqa: E402
import generate_tribesman_rig as rig  # noqa: E402

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave9"
GLB_DIR = OUT_DIR / "glbs"
RAW_DIR = OUT_DIR / "raw"

MATERIALS = {
    "padded": {"base": (0.56, 0.53, 0.42), "dark": (0.36, 0.33, 0.27), "acc": (0.80, 0.75, 0.60)},
    "layered": {"base": (0.48, 0.29, 0.17), "dark": (0.29, 0.17, 0.11), "acc": (0.69, 0.48, 0.29)},
    "plate": {"base": (0.85, 0.80, 0.69), "dark": (0.48, 0.35, 0.22), "acc": (0.94, 0.90, 0.82)},
}

J = {
    "head": Vector((0.0, 0.03, 1.73)),
    "chest_top": 1.45,
    "hips": 0.97,
    "sh": Vector((0.22, 0.0, 1.42)),
    "el": Vector((0.37, 0.0, 1.20)),
    "wr": Vector((0.445, 0.021, 0.94)),
    "hip": Vector((0.131, 0.0, 0.94)),
    "kn": Vector((0.144, 0.016, 0.52)),
    "an": Vector((0.148, -0.015, 0.14)),
}


def _hex_mat(name: str, rgb: tuple[float, float, float], rough: float = 0.84) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
        bsdf.inputs["Roughness"].default_value = rough
    return mat


def _prune_unused_materials(obj: bpy.types.Object) -> None:
    used = {p.material_index for p in obj.data.polygons}
    kept_indices = [i for i in range(len(obj.data.materials)) if i in used]
    remap = {old_i: new_i for new_i, old_i in enumerate(kept_indices)}
    mats = [obj.data.materials[i] for i in kept_indices]
    for p in obj.data.polygons:
        p.material_index = remap[p.material_index]
    obj.data.materials.clear()
    for m in mats:
        obj.data.materials.append(m)


def _torso_weights(z: float, x: float = 0.0) -> dict[str, float]:
    """Smoothly blend torso skinning across Hips, Spine, Chest, and shoulders."""
    if z <= 1.00:
        return {"Hips": 1.0}
    if z <= 1.14:
        t = (z - 1.00) / 0.14
        return {"Hips": 1.0 - t, "Spine": t}
    if z <= 1.30:
        t = (z - 1.14) / 0.16
        return {"Spine": 1.0 - t, "Chest": t}
    if abs(x) > 0.21 and z >= 1.34:
        side = "L" if x > 0 else "R"
        return {"Chest": 0.65, f"UpperArm.{side}": 0.35}
    return {"Chest": 1.0}


def _arm_weights(side: str, p: Vector) -> dict[str, float]:
    z = p.z
    if z >= 1.38:
        return {"Chest": 0.32, f"UpperArm.{side}": 0.68}
    if z >= 1.24:
        return {f"UpperArm.{side}": 1.0}
    if z >= 1.16:
        t = (1.24 - z) / 0.08
        return {f"UpperArm.{side}": 1.0 - t * 0.5, f"LowerArm.{side}": t * 0.5}
    if z >= 0.96:
        return {f"LowerArm.{side}": 1.0}
    return {f"LowerArm.{side}": 0.65, f"Hand.{side}": 0.35}


def _leg_weights(side: str, p: Vector) -> dict[str, float]:
    z = p.z
    if z >= 0.90:
        return {"Hips": 0.35, f"UpperLeg.{side}": 0.65}
    if z >= 0.56:
        return {f"UpperLeg.{side}": 1.0}
    if z >= 0.48:
        t = (0.56 - z) / 0.08
        return {f"UpperLeg.{side}": 1.0 - t * 0.5, f"LowerLeg.{side}": t * 0.5}
    return {f"LowerLeg.{side}": 1.0}


class ArmorMeshBuilder:
    """Collects skinned vertex/face batches and binds them cleanly to TribesmanArmature."""

    def __init__(self, material_key: str) -> None:
        spec = MATERIALS[material_key]
        self.materials = {
            "base": _hex_mat(f"{material_key}_base", spec["base"], rough=0.86),
            "dark": _hex_mat(f"{material_key}_dark", spec["dark"], rough=0.88),
            "acc": _hex_mat(f"{material_key}_acc", spec["acc"], rough=0.78),
            "trim": _hex_mat("FactionTrim", (0.78, 0.28, 0.22), rough=0.80),
        }
        self.mat_order = ["base", "dark", "acc", "trim"]
        self.mat_idx = {k: i for i, k in enumerate(self.mat_order)}
        self.verts: list[tuple[float, float, float]] = []
        self.vert_weights: list[dict[str, float]] = []
        self.faces: list[tuple[int, ...]] = []
        self.face_mats: list[int] = []

    def _add_transformed(self, sub: bmesh.types.BMesh, xform: Matrix, mat_key: str, weight_fn) -> None:
        bmesh.ops.recalc_face_normals(sub, faces=sub.faces)
        bmesh.ops.triangulate(sub, faces=sub.faces)
        vmap = {}
        mi = self.mat_idx[mat_key]
        for v in sub.verts:
            co = xform @ v.co
            vmap[v.index] = len(self.verts)
            self.verts.append((co.x, co.y, co.z))
            w = weight_fn(co)
            if isinstance(w, str):
                w = {w: 1.0}
            self.vert_weights.append(w)
        for f in sub.faces:
            self.faces.append(tuple(vmap[v.index] for v in f.verts))
            self.face_mats.append(mi)
        sub.free()

    def box(self, center, size, mat_key: str, weight_fn, rot=(0.0, 0.0, 0.0), scale_xy=(1.0, 1.0)) -> None:
        sub = bmesh.new()
        bmesh.ops.create_cube(sub, size=1.0)
        s = Matrix.Diagonal((size[0] * scale_xy[0], size[1] * scale_xy[1], size[2], 1.0))
        r = Euler(rot, "XYZ").to_matrix().to_4x4()
        t = Matrix.Translation(center)
        self._add_transformed(sub, t @ r @ s, mat_key, weight_fn)

    def cyl(self, center, r, h, mat_key: str, weight_fn, verts=8, rot=(0.0, 0.0, 0.0), scale_xy=(1.0, 1.0)) -> None:
        sub = bmesh.new()
        bmesh.ops.create_cone(sub, cap_ends=True, cap_tris=False, segments=verts, radius1=r, radius2=r, depth=h)
        s = Matrix.Diagonal((scale_xy[0], scale_xy[1], 1.0, 1.0))
        rot_m = Euler(rot, "XYZ").to_matrix().to_4x4()
        t = Matrix.Translation(center)
        self._add_transformed(sub, t @ rot_m @ s, mat_key, weight_fn)

    def ico(self, center, r, mat_key: str, weight_fn, subdiv=1, scale=(1.0, 1.0, 1.0)) -> None:
        sub = bmesh.new()
        bmesh.ops.create_icosphere(sub, subdivisions=subdiv, radius=r)
        s = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
        t = Matrix.Translation(center)
        self._add_transformed(sub, t @ s, mat_key, weight_fn)

    def tube(self, a: Vector, b: Vector, r: float, mat_key: str, weight_fn, verts: int = 8) -> None:
        va, vb = Vector(a), Vector(b)
        d = vb - va
        L = d.length
        if L < 1e-4:
            return
        mid = (va + vb) * 0.5
        q = d.normalized().to_track_quat("Z", "Y")
        sub = bmesh.new()
        bmesh.ops.create_cone(sub, cap_ends=True, cap_tris=False, segments=verts, radius1=r, radius2=r, depth=L)
        xform = Matrix.Translation(mid) @ q.to_matrix().to_4x4()
        self._add_transformed(sub, xform, mat_key, weight_fn)

    def build_skinned_object(self, armature: bpy.types.Object, mesh_name: str) -> bpy.types.Object:
        mesh_data = bpy.data.meshes.new(mesh_name)
        mesh_data.from_pydata(self.verts, [], self.faces)
        mesh_data.update()
        used_mis = sorted(set(self.face_mats))
        remap = {old_i: new_i for new_i, old_i in enumerate(used_mis)}
        for old_i in used_mis:
            mesh_data.materials.append(self.materials[self.mat_order[old_i]])
        for poly, mi in zip(mesh_data.polygons, self.face_mats):
            poly.material_index = remap[mi]
            poly.use_smooth = False
        obj = bpy.data.objects.new(mesh_name, mesh_data)
        bpy.context.scene.collection.objects.link(obj)

        for bone in armature.data.bones:
            obj.vertex_groups.new(name=bone.name)
        for idx, weights in enumerate(self.vert_weights):
            total = sum(weights.values()) or 1.0
            for bname, w in weights.items():
                if bname in obj.vertex_groups and w > 0.0:
                    obj.vertex_groups[bname].add([idx], w / total, "REPLACE")

        obj.parent = armature
        mod = obj.modifiers.new("Armature", "ARMATURE")
        mod.object = armature
        return obj


def _mirror(v: Vector, s: int) -> Vector:
    return Vector((v.x * s, v.y, v.z))


def _build_zone(b: ArmorMeshBuilder, material: str, tier: int, zone: str) -> None:
    k = 1.25
    t_top = J["chest_top"] - (0.12 if tier == 1 else 0.0)
    t_bot = J["hips"] + (0.12 if tier == 1 else -0.04)
    rx, ry = 0.215 + 0.02 * k, 0.15 + 0.02 * k

    if zone == "torso":
        wf = lambda p: _torso_weights(p.z, p.x)
        if material == "padded":
            rows = 3 if tier == 1 else 5
            for i in range(rows):
                z = t_bot + (i + 0.5) * (t_top - t_bot) / rows
                b.cyl((0.0, 0.0, z), rx * (1.04 + 0.04 * k), (t_top - t_bot) / rows * 0.86,
                      "base" if i % 2 else "dark", wf, verts=8, scale_xy=(1.0, ry / rx))
            if tier >= 3:
                b.cyl((0.0, 0.0, t_top - 0.02), rx * 1.22, 0.08, "acc", wf, verts=8, scale_xy=(1.0, ry / rx * 1.1))
                for s in (-1, 1):
                    b.box((0.09 * s, ry + 0.032, t_top - 0.06), (0.055, 0.022, 0.18), "trim", wf)
        elif material == "layered":
            rows = 2 if tier == 1 else 4
            segs = 10
            for r in range(rows):
                z0 = t_bot + r * (t_top - t_bot) / rows
                z1 = z0 + (t_top - t_bot) / rows * 1.24
                for i in range(segs):
                    a = (i + 0.5) / segs * math.tau
                    px, py = math.cos(a) * rx, math.sin(a) * ry
                    b.box((px * 1.08, py * 1.08, (z0 + z1) * 0.5), (0.11 * k, 0.026 * k, (z1 - z0)),
                          "base" if (r % 2) else "dark", wf, rot=(math.radians(-8), 0.0, a + math.pi * 0.5))
            if tier >= 3:
                for s in (-1, 1):
                    b.box((0.08 * s, ry + 0.035, (t_top + t_bot) * 0.5 + 0.05), (0.05, 0.024, 0.34), "trim", wf)
        else:  # plate
            n = 8 if tier == 1 else 12
            for i in range(n):
                a = (i + 0.5) / n * math.tau
                px, py = math.cos(a) * rx, math.sin(a) * ry
                front = math.sin(a) > -0.2
                b.box((px * 1.08, py * 1.08, (t_bot + t_top) * 0.5),
                      (0.072 * k, 0.030 * k, (t_top - t_bot) * (1.0 if front else 0.9)),
                      "acc" if (i % 2) else "base", wf, rot=(0.0, 0.0, a + math.pi * 0.5))
            for z in (t_bot + 0.06, t_top - 0.06):
                b.cyl((0.0, 0.0, z), rx * 1.12, 0.032, "dark", wf, verts=10, scale_xy=(1.0, ry / rx * 1.08))
            if tier >= 2:
                b.cyl((0.0, ry + 0.055, (t_top + t_bot) * 0.5 + 0.06), 0.095 * k, 0.032, "acc", wf, verts=8,
                      rot=(math.radians(90), 0.0, 0.0))
            if tier >= 3:
                b.cyl((0.0, ry + 0.072, (t_top + t_bot) * 0.5 + 0.06), 0.05 * k, 0.036, "trim", wf, verts=8,
                      rot=(math.radians(90), 0.0, 0.0))

    elif zone == "head":
        h = J["head"]
        wf = lambda p: {"Neck": 0.25, "Head": 0.75} if p.z < 1.59 else {"Head": 1.0}
        if material == "padded":
            cap_sz = 0.7 * (0.65 if tier == 1 else 1.0)
            b.ico((h.x, h.y - 0.01, h.z + 0.06), 0.16 * (1.0 + 0.07 * k), "base", wf, subdiv=1, scale=(1.0, 1.05, cap_sz))
            if tier >= 2:
                b.cyl((h.x, h.y, h.z + 0.02), 0.172 * (1.0 + 0.06 * k), 0.06, "dark", wf, verts=8)
            if tier >= 3:
                for s in (-1, 1):
                    b.box((0.15 * s, h.y + 0.02, h.z - 0.06), (0.04, 0.09, 0.13), "dark", wf)
                b.box((0.0, h.y + 0.01, h.z + 0.17), (0.04, 0.16, 0.05), "trim", wf)
        elif material == "layered":
            segs = 6 if tier == 1 else 8
            for i in range(segs):
                a = i / segs * math.tau
                b.box((h.x + math.cos(a) * 0.135, h.y + math.sin(a) * 0.135, h.z + 0.07), (0.09, 0.022 * k, 0.15),
                      "base" if i % 2 else "dark", wf, rot=(math.radians(14), 0.0, a + math.pi * 0.5))
            if tier >= 2:
                for s in (-1, 1):
                    b.box((0.145 * s, h.y + 0.04, h.z - 0.07), (0.032, 0.08, 0.14 * k), "dark", wf)
            if tier >= 3:
                b.box((0.0, h.y, h.z + 0.19), (0.032, 0.21, 0.08), "trim", wf)
        else:  # plate
            if tier == 1:
                b.cyl((h.x, h.y, h.z + 0.08), 0.165, 0.07, "acc", wf, verts=8)
            else:
                b.ico((h.x, h.y - 0.01, h.z + 0.07), 0.165 * (1.0 + 0.06 * k), "acc", wf, subdiv=1, scale=(1.0, 1.08, 0.72))
                b.box((0.0, h.y + 0.15, h.z + 0.05), (0.25, 0.04, 0.048 * k), "dark", wf)
            if tier >= 3:
                for s in (-1, 1):
                    horn0 = Vector((0.13 * s, h.y, h.z + 0.14))
                    b.tube(horn0, horn0 + Vector((0.11 * s * k, 0.05, 0.15 * k)), 0.024, "acc", wf, verts=5)
                b.box((0.0, h.y + 0.165, h.z + 0.115), (0.06, 0.025, 0.06), "trim", wf)

    elif zone == "arms":
        for s, lbl in ((1, "L"), (-1, "R")):
            sh, el, wr = _mirror(J["sh"], s), _mirror(J["el"], s), _mirror(J["wr"], s)
            wf = lambda p, side=lbl: _arm_weights(side, p)
            if tier >= 2:
                if material == "padded":
                    b.tube(sh, el.lerp(sh, 0.2), 0.082 * k, "base", wf, verts=6)
                    b.ico(sh + Vector((0.02 * s, 0.0, 0.03)), 0.105 * k, "dark", wf, subdiv=1, scale=(1.0, 1.0, 0.7))
                elif material == "layered":
                    for i in range(3 if tier == 2 else 4):
                        p = sh.lerp(el, 0.1 + i * 0.18)
                        b.box((p.x + 0.03 * s, p.y, p.z + 0.04), (0.125 * k, 0.15, 0.03),
                              "base" if i % 2 else "dark", wf, rot=(0.0, math.radians(-38 * s), 0.0))
                else:
                    for i in range(3):
                        off = Vector((0.0, (i - 1) * 0.048, 0.0))
                        b.tube(sh + off + Vector((0.03 * s, 0.0, 0.0)), el + off, 0.022 * k,
                               "acc" if i != 1 else "base", wf, verts=5)
                    b.ico(sh + Vector((0.03 * s, 0.0, 0.05)), 0.09 * k, "acc", wf, subdiv=1, scale=(1.0, 1.0, 0.48))
            a, end = el.lerp(wr, 0.15), wr.lerp(el, 0.05)
            if material == "padded":
                for i in range(3):
                    b.tube(a.lerp(end, i / 3), a.lerp(end, (i + 0.8) / 3), 0.062 * k,
                           "base" if i % 2 else "dark", wf, verts=6)
            elif material == "layered":
                b.tube(a, end, 0.058 * k, "dark", wf, verts=6)
                for i in range(2 if tier == 1 else 3):
                    p = a.lerp(end, 0.2 + i * 0.3)
                    b.cyl(p, 0.066 * k, 0.05, "base", wf, verts=6)
            else:
                for i in range(3):
                    ang = i / 3 * math.tau
                    off = Vector((math.cos(ang) * 0.048, math.sin(ang) * 0.048, 0.0))
                    b.tube(a + off, end + off, 0.018 * k, "acc", wf, verts=5)
                b.cyl(a.lerp(end, 0.5), 0.068 * k, 0.035, "dark", wf, verts=6)
            if tier >= 3:
                b.cyl(end, 0.072 * k, 0.032, "trim", wf, verts=6)

    elif zone == "legs":
        for s, lbl in ((1, "L"), (-1, "R")):
            hp, kn, an = _mirror(J["hip"], s), _mirror(J["kn"], s), _mirror(J["an"], s)
            wf = lambda p, side=lbl: _leg_weights(side, p)
            if tier >= 2:
                if material == "padded":
                    for i in range(3):
                        b.tube(hp.lerp(kn, 0.1 + i * 0.27), hp.lerp(kn, 0.33 + i * 0.27), 0.098 * k,
                               "base" if i % 2 else "dark", wf, verts=6)
                elif material == "layered":
                    for i in range(2):
                        for j in range(3):
                            ang = -0.75 + j * 0.75 + math.pi * 0.5
                            p = hp.lerp(kn, 0.15 + i * 0.35) + Vector((math.cos(ang) * 0.092 * s, math.sin(ang) * 0.09, 0.0))
                            b.box(p, (0.072 * k, 0.025, 0.22), "base" if (i + j) % 2 else "dark",
                                  wf, rot=(math.radians(6), 0.0, ang))
                else:
                    b.box(hp.lerp(kn, 0.45) + Vector((0.0, 0.095, 0.0)), (0.11 * k, 0.03, 0.29),
                          "base", wf, rot=(math.radians(-4), 0.0, 0.0))
                    b.box(hp.lerp(kn, 0.45) + Vector((0.09 * s, 0.02, 0.0)), (0.03, 0.09 * k, 0.27), "base", wf)
            a, end = kn.lerp(an, 0.12), an.lerp(kn, 0.10)
            if material == "padded":
                for i in range(3 if tier > 1 else 2):
                    b.tube(a.lerp(end, i / 3), a.lerp(end, (i + 0.85) / 3), 0.068 * k,
                           "base" if i % 2 else "dark", wf, verts=6)
            elif material == "layered":
                b.tube(a, end, 0.062 * k, "dark", wf, verts=6)
                for i in range(3):
                    b.box(a.lerp(end, 0.15 + i * 0.32) + Vector((0.0, 0.062, 0.0)), (0.10 * k, 0.03, 0.10),
                          "base", wf, rot=(math.radians(-15), 0.0, 0.0))
            else:
                b.box(a.lerp(end, 0.5) + Vector((0.0, 0.06, 0.0)), (0.10 * k, 0.03, (a - end).length), "base", wf)
                for i in range(2):
                    b.cyl(a.lerp(end, 0.15 + i * 0.7), 0.072 * k, 0.03, "dark", wf, verts=6)
                b.cyl(kn + Vector((0.0, 0.078, 0.0)), 0.058 * k, 0.03, "acc", wf, verts=6,
                      rot=(math.radians(90), 0.0, 0.0))
            if tier >= 3:
                b.cyl(a, 0.078 * k, 0.032, "trim", wf, verts=6)


def _export_armor_glb(material: str, tier: int, zone: str) -> Path:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = rig.make_armature()
    builder = ArmorMeshBuilder(material)
    _build_zone(builder, material, tier, zone)
    builder.build_skinned_object(armature, f"Armor_{zone.capitalize()}")
    out_path = GLB_DIR / f"armor_{material}_t{tier}_{zone}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        export_skins=True,
        export_animations=False,
        export_apply=False,
    )
    return out_path


def _export_snapped_projectile(kind: str) -> Path:
    """Rigid snapped projectile: entry (0,0,0), buried flint head in +Y Blender (-Z glTF),
    splintered shaft in -Y Blender (+Z glTF)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    shaft_m = _hex_mat("Shaft", (0.54, 0.41, 0.27), 0.85)
    head_m = _hex_mat("FlintHead", (0.24, 0.22, 0.21), 0.65)
    bind_m = _hex_mat("Binding", (0.35, 0.23, 0.13), 0.90)
    mats = [shaft_m, head_m, bind_m]

    bm = bmesh.new()

    def add_seg(a: Vector, b: Vector, r1: float, r2: float, mi: int, sides: int = 5):
        sub = bmesh.new()
        d = b - a
        bmesh.ops.create_cone(sub, cap_ends=True, cap_tris=False, segments=sides, radius1=r1, radius2=r2, depth=d.length)
        xf = Matrix.Translation((a + b) * 0.5) @ d.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
        vmap = {v.index: bm.verts.new(xf @ v.co) for v in sub.verts}
        for f in sub.faces:
            nf = bm.faces.new([vmap[v.index] for v in f.verts])
            nf.material_index = mi
        sub.free()

    is_jav = (kind == "javelin")
    r = 0.022 if is_jav else 0.011
    buried = 0.11 if is_jav else 0.075
    out_len = 0.34 if is_jav else 0.17

    # Buried flint point along +Y Blender (= -Z glTF)
    add_seg(Vector((0.0, 0.01, 0.0)), Vector((0.0, buried, 0.0)), r * 1.45, 0.002, 1, sides=4)
    # Entry binding collar right at origin (0,0,0)
    add_seg(Vector((0.0, -0.02, 0.0)), Vector((0.0, 0.02, 0.0)), r * 1.75, r * 1.75, 2, sides=6)
    # Snapped wooden shaft along -Y Blender (= +Z glTF)
    add_seg(Vector((0.0, 0.0, 0.0)), Vector((0.0, -out_len, 0.0)), r, r * 0.92, 0, sides=6)
    # 3 ragged wooden splinters beyond break
    for i in range(3):
        ang = i * math.tau / 3.0 + 0.4
        off = Vector((math.cos(ang) * r * 1.15, -out_len - (0.055 if is_jav else 0.036), math.sin(ang) * r * 1.15))
        add_seg(Vector((math.cos(ang) * r * 0.45, -out_len + 0.01, math.sin(ang) * r * 0.45)), off, r * 0.34, 0.001, 0, sides=4)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mdata = bpy.data.meshes.new(f"Stuck_{kind.capitalize()}")
    bm.to_mesh(mdata)
    bm.free()
    obj = bpy.data.objects.new(f"Stuck_{kind.capitalize()}", mdata)
    bpy.context.scene.collection.objects.link(obj)
    for m in mats:
        obj.data.materials.append(m)

    out_path = GLB_DIR / f"stuck_{kind}_snapped.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        export_skins=False,
        export_animations=False,
        export_apply=False,
    )
    return out_path


def _import_armor_on_armature(armature: bpy.types.Object, glb_path: Path) -> None:
    """Import an exported armor GLB mesh and retarget its Armature modifier to the target body armature."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    added = [o for o in bpy.data.objects if o not in before]
    arm_parts = [o for o in added if o.type == "ARMATURE"]
    mesh_parts = [o for o in added if o.type == "MESH"]
    for mo in mesh_parts:
        mat_w = mo.matrix_world.copy()
        mo.parent = armature
        mo.matrix_parent_inverse = armature.matrix_world.inverted()
        mo.matrix_world = mat_w
        for mod in list(mo.modifiers):
            if mod.type == "ARMATURE":
                mod.object = armature
    for ao in arm_parts:
        bpy.data.objects.remove(ao, do_unlink=True)


def _render_previews() -> None:
    # 1. Crag-Born full-set renders (9 material x tier combinations)
    crag_rel = "assets/models/characters/lineages/crag_born/crag_born_broad.glb"
    for mat_k in MATERIALS:
        for tier in (1, 2, 3):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            bru.setup_render(width=380, height=440, samples=12)
            bru.add_gallery_lights_and_ground(ground_size=12.0)
            cam = bru.ensure_camera()
            bru.import_glb_group(crag_rel, "Body_Crag")
            arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
            for zone in ("head", "torso", "arms", "legs"):
                _import_armor_on_armature(arm, GLB_DIR / f"armor_{mat_k}_t{tier}_{zone}.glb")
            bru.render_to_file(cam, (1.35, 2.75, 1.45), (0.0, 0.0, 0.94), RAW_DIR / f"w9a_crag_{mat_k}_t{tier}.png", lens=40.0)

    # 2. Goliath & Stalker Tier 3 fit checks (6 renders)
    fit_bodies = [
        ("goliath", "assets/models/characters/lineages/goliath/goliath_broad.glb"),
        ("stalker", "assets/models/characters/lineages/stalker/stalker_braided.glb"),
    ]
    for lin, lin_rel in fit_bodies:
        for mat_k in MATERIALS:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            bru.setup_render(width=380, height=440, samples=12)
            bru.add_gallery_lights_and_ground(ground_size=12.0)
            cam = bru.ensure_camera()
            bru.import_glb_group(lin_rel, f"Body_{lin}")
            arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
            for zone in ("head", "torso", "arms", "legs"):
                _import_armor_on_armature(arm, GLB_DIR / f"armor_{mat_k}_t3_{zone}.glb")
            bru.render_to_file(cam, (1.45, 2.85, 1.50), (0.0, 0.0, 0.96), RAW_DIR / f"w9a_fit_{lin}_{mat_k}_t3.png", lens=40.0)

    # 3. Bent Attack & Hit torso weight deformation checks (2 renders)
    for label, clip_name, frac, mat_k in (
        ("attack", "Attack", 0.48, "plate"),
        ("hit", "Hit", 0.35, "layered"),
    ):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bru.setup_render(width=420, height=460, samples=16)
        bru.add_gallery_lights_and_ground(ground_size=12.0)
        cam = bru.ensure_camera()
        bru.import_glb_group(crag_rel, "Body_Bend")
        arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
        for zone in ("head", "torso", "arms", "legs"):
            _import_armor_on_armature(arm, GLB_DIR / f"armor_{mat_k}_t3_{zone}.glb")
        track = next((tr for tr in arm.animation_data.nla_tracks if tr.name == clip_name), None)
        if track and track.strips:
            act = track.strips[0].action
            arm.animation_data.action = act
            if hasattr(act, "slots") and len(act.slots):
                arm.animation_data.action_slot = act.slots[0]
            f0, f1 = act.frame_range
            bpy.context.scene.frame_set(int(round(f0 + (f1 - f0) * frac)))
        bru.render_to_file(cam, (1.60, 2.40, 1.48), (0.0, 0.0, 1.00), RAW_DIR / f"w9a_bend_{label}.png", lens=42.0)

    # 4. Projectile solo close-up + embedded warrior showcase (2 renders)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bru.setup_render(width=480, height=340, samples=16)
    bru.add_gallery_lights_and_ground(ground_size=8.0)
    cam = bru.ensure_camera()
    g1 = bru.import_glb_group(str((GLB_DIR / "stuck_arrow_snapped.glb").relative_to(bru.REPO_ROOT)), "Arr", location=(-0.14, 0.0, 0.25))
    g2 = bru.import_glb_group(str((GLB_DIR / "stuck_javelin_snapped.glb").relative_to(bru.REPO_ROOT)), "Jav", location=(0.14, 0.0, 0.25))
    g1.rotation_euler = (0.0, 0.0, math.radians(-22))
    g2.rotation_euler = (0.0, 0.0, math.radians(-22))
    bru.render_to_file(cam, (0.48, -0.48, 0.44), (0.0, -0.05, 0.25), RAW_DIR / "w9a_proj_close.png", lens=45.0)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bru.setup_render(width=480, height=460, samples=16)
    bru.add_gallery_lights_and_ground(ground_size=12.0)
    cam = bru.ensure_camera()
    bru.import_glb_group(crag_rel, "Body_Stuck")
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for zone in ("torso", "legs", "arms"):
        _import_armor_on_armature(arm, GLB_DIR / f"armor_padded_t2_{zone}.glb")
    for fn, pos, rot in (
        ("stuck_arrow_snapped.glb", (0.08, 0.16, 1.24), (math.radians(-12), 0.0, math.radians(16))),
        ("stuck_arrow_snapped.glb", (0.16, 0.09, 0.72), (math.radians(8), 0.0, math.radians(24))),
        ("stuck_javelin_snapped.glb", (-0.14, 0.14, 1.06), (math.radians(-18), 0.0, math.radians(-22))),
    ):
        pg = bru.import_glb_group(str((GLB_DIR / fn).relative_to(bru.REPO_ROOT)), f"S_{pos[2]:.2f}", location=pos)
        pg.rotation_euler = rot
    bru.render_to_file(cam, (1.25, 2.25, 1.42), (0.0, 0.0, 0.98), RAW_DIR / "w9a_proj_embedded.png", lens=44.0)


def main() -> int:
    GLB_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)

    exported = []
    for mat_k in MATERIALS:
        for tier in (1, 2, 3):
            for zone in ("head", "torso", "arms", "legs"):
                p = _export_armor_glb(mat_k, tier, zone)
                exported.append(p.name)
    for kind in ("arrow", "javelin"):
        p = _export_snapped_projectile(kind)
        exported.append(p.name)

    _render_previews()
    (OUT_DIR / "w9a_armor_manifest.json").write_text(json.dumps({"glbs": exported, "count": len(exported)}, indent=2), encoding="utf-8")
    print(f"WAVE 9A OK: {len(exported)} GLBs + preview renders written")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
