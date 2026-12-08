"""Shared Prehistoric / Tribal V2 architecture & prop sculpting library.

Provides sculpted organic primitives, lashed timber, knapped megalithic stone,
curved horns/antlers, layered scalloped thatch skirts, O9 contract materials,
and standalone BVHTree Vertex-AO + ground-contact baking for Blender 4.5 LTS.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector
from mathutils.bvhtree import BVHTree

EMISSIVE_MAT_NAMES = {
    "Mat_Ember",
    "Mat_O9_Flame",
    "Mat_Flame",
    "Mat_O9_Ash_Ember",
    "Mat_EmberSkinPaint",
    "Mat_GoldEye",
}


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for col in list(bpy.data.collections):
        bpy.data.collections.remove(col)


def _lin(srgb: tuple[float, float, float]) -> tuple[float, float, float]:
    def c(x: float) -> float:
        return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4

    return (c(srgb[0]), c(srgb[1]), c(srgb[2]))


def make_mat(
    name: str,
    srgb: tuple[float, float, float],
    rough: float = 0.92,
    emissive_srgb: tuple[float, float, float] | None = None,
    emissive_strength: float = 0.0,
) -> bpy.types.Material:
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    r, g, b = _lin(srgb)
    bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = rough
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.0
    if emissive_srgb and emissive_strength > 0.0:
        er, eg, eb = _lin(emissive_srgb)
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (er, eg, eb, 1.0)
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emissive_strength
    return m


def build_palette() -> dict[str, bpy.types.Material]:
    """Contract-compatible Stone Age material table (includes O9 regional slots)."""
    return {
        # Exact O9 regional-tintable slots
        "frame": make_mat("Mat_Frame", (0.34, 0.22, 0.13), 0.93),
        "cover": make_mat("Mat_Cover", (0.64, 0.50, 0.26), 0.96),
        "stone": make_mat("Mat_Stone", (0.48, 0.46, 0.42), 0.92),
        "trim": make_mat("FactionTrim", (0.78, 0.28, 0.14), 0.88),
        # Prehistoric fixed accents (keep stable warm stone-age tone)
        "fray": make_mat("Mat_FrayedThatch", (0.43, 0.32, 0.16), 0.98),
        "bark": make_mat("Mat_Bark", (0.41, 0.27, 0.16), 0.94),
        "char": make_mat("Mat_Charred", (0.14, 0.11, 0.09), 0.96),
        "stone_dark": make_mat("Mat_StoneDark", (0.33, 0.32, 0.30), 0.94),
        "earth": make_mat("Mat_Earth", (0.27, 0.21, 0.15), 0.98),
        "hide": make_mat("Mat_Hide", (0.63, 0.44, 0.27), 0.89),
        "hide_dark": make_mat("Mat_HideDark", (0.12, 0.09, 0.07), 0.95),
        "bone": make_mat("Mat_Bone", (0.84, 0.79, 0.66), 0.87),
        "lash": make_mat("Mat_Lashing", (0.70, 0.54, 0.32), 0.91),
        "clay": make_mat("Mat_Clay", (0.61, 0.36, 0.23), 0.93),
        "ochre": make_mat("Mat_OchrePaint", (0.70, 0.23, 0.13), 0.90),
        "meat": make_mat("Mat_Meat", (0.58, 0.23, 0.14), 0.80),
        "honey": make_mat("Mat_Honey", (0.86, 0.64, 0.18), 0.72),
        "ember": make_mat("Mat_Ember", (0.95, 0.36, 0.08), 0.80, (1.0, 0.32, 0.04), 2.4),
        "flame": make_mat("Mat_O9_Flame", (1.0, 0.60, 0.12), 0.60, (1.0, 0.54, 0.08), 2.5),
    }


def bake_ao_on_mesh(
    mesh: bpy.types.Mesh,
    max_ao_dist: float = 1.25,
    ground_ao_height: float = 0.28,
    ray_count: int = 20,
    z_floor: float = 0.0,
    world_mat=None,
) -> None:
    """Bake BVHTree crevice + ground-contact AO into BYTE_COLOR CORNER attribute 'Col'."""
    if len(mesh.vertices) == 0 or len(mesh.polygons) == 0:
        return
    for existing in list(mesh.color_attributes):
        mesh.color_attributes.remove(existing)

    emissive_slots = {
        idx
        for idx, m in enumerate(mesh.materials)
        if m is not None and m.name in EMISSIVE_MAT_NAMES
    }

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.verts.ensure_lookup_table()
    bm.normal_update()

    bvh_bm = bmesh.new()
    bvh_verts = [bvh_bm.verts.new(v.co) for v in bm.verts]
    for f in bm.faces:
        if f.material_index in emissive_slots:
            continue
        try:
            bvh_bm.faces.new([bvh_verts[v.index] for v in f.verts])
        except ValueError:
            pass
    bvh_bm.normal_update()
    bvh = BVHTree.FromBMesh(bvh_bm)

    dirs: list[Vector] = []
    phi = math.pi * (3.0 - math.sqrt(5.0))
    for k in range(ray_count):
        z = (k + 0.5) / ray_count
        r = math.sqrt(max(0.0, 1.0 - z * z))
        th = phi * k
        dirs.append(Vector((math.cos(th) * r, math.sin(th) * r, z)).normalized())

    vert_ao: list[float] = []
    for v in bm.verts:
        if all(f.material_index in emissive_slots for f in v.link_faces):
            vert_ao.append(1.0)
            continue
        n = v.normal.normalized() if v.normal.length > 1e-6 else Vector((0, 0, 1))
        up_ref = Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0))
        tx = n.cross(up_ref).normalized()
        ty = n.cross(tx).normalized()
        origin = v.co + n * 0.008
        hits = 0.0
        for d in dirs:
            wd = tx * d.x + ty * d.y + n * d.z
            loc, _hn, _fi, dist = bvh.ray_cast(origin, wd, max_ao_dist)
            if loc is not None:
                hits += 1.0 - (dist / max_ao_dist) * 0.65
        sky_ao = 1.0 - (hits / ray_count) * 0.78
        wz = (world_mat @ v.co).z if world_mat is not None else v.co.z
        gt = max(0.0, min(1.0, (wz - z_floor) / max(0.01, ground_ao_height)))
        ground_ao = 0.58 + 0.42 * (gt * (2.0 - gt))
        ao = max(0.32, min(1.0, sky_ao * ground_ao))
        vert_ao.append(ao)

    bvh_bm.free()
    bm.free()

    col_attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    mesh.color_attributes.active_color = col_attr
    for poly in mesh.polygons:
        is_glow = poly.material_index in emissive_slots
        for loop_idx in poly.loop_indices:
            ao = 1.0 if is_glow else vert_ao[mesh.loops[loop_idx].vertex_index]
            r = min(1.0, ao)
            g = min(1.0, ao * (0.96 + 0.04 * ao))
            b = min(1.0, ao * (0.92 + 0.08 * ao))
            col_attr.data[loop_idx].color = (r, g, b, 1.0)


class CampMesh:
    """Deterministic low-poly prehistoric sculpted geometry builder."""

    def __init__(self, mat_table: dict[str, bpy.types.Material]) -> None:
        self.mat_table = mat_table
        self.mat_keys: list[str] = []
        self.mat_to_idx: dict[str, int] = {}
        self.verts: list[tuple[float, float, float]] = []
        self.faces: list[tuple[list[int], int]] = []

    def _midx(self, key: str) -> int:
        if key not in self.mat_to_idx:
            self.mat_to_idx[key] = len(self.mat_keys)
            self.mat_keys.append(key)
        return self.mat_to_idx[key]

    def _add_v(self, p) -> int:
        idx = len(self.verts)
        self.verts.append((float(p[0]), float(p[1]), float(p[2])))
        return idx

    def _add_f(self, idxs: list[int], mi: int) -> None:
        if len(set(idxs)) >= 3:
            self.faces.append((idxs, mi))

    def loft(
        self,
        rings: list[list[tuple[float, float, float]]],
        mat: str,
        cap_bot: bool = True,
        cap_top: bool = True,
        closed_ring: bool = True,
    ) -> None:
        mi = self._midx(mat)
        n_rings = len(rings)
        seg = len(rings[0])
        grid = [[self._add_v(p) for p in ring] for ring in rings]
        end_j = seg if closed_ring else seg - 1
        for i in range(n_rings - 1):
            r0, r1 = grid[i], grid[i + 1]
            for j in range(end_j):
                jn = (j + 1) % seg
                self._add_f([r0[j], r0[jn], r1[jn], r1[j]], mi)
        if cap_bot and closed_ring and seg >= 3:
            c = [sum(p[k] for p in rings[0]) / seg for k in range(3)]
            ci = self._add_v(c)
            for j in range(seg):
                self._add_f([grid[0][(j + 1) % seg], grid[0][j], ci], mi)
        if cap_top and closed_ring and seg >= 3:
            c = [sum(p[k] for p in rings[-1]) / seg for k in range(3)]
            ci = self._add_v(c)
            for j in range(seg):
                self._add_f([grid[-1][j], grid[-1][(j + 1) % seg], ci], mi)

    def solid_shell(
        self,
        outer_rings: list[list[tuple[float, float, float]]],
        inner_rings: list[list[tuple[float, float, float]]],
        mat: str,
        cap_rims: bool = True,
        closed_ring: bool = True,
    ) -> None:
        mi = self._midx(mat)
        nr = len(outer_rings)
        seg = len(outer_rings[0])
        og = [[self._add_v(p) for p in r] for r in outer_rings]
        ig = [[self._add_v(p) for p in r] for r in inner_rings]
        end_j = seg if closed_ring else seg - 1
        for i in range(nr - 1):
            for j in range(end_j):
                jn = (j + 1) % seg
                self._add_f([og[i][j], og[i][jn], og[i + 1][jn], og[i + 1][j]], mi)
                self._add_f([ig[i][jn], ig[i][j], ig[i + 1][j], ig[i + 1][jn]], mi)
        if cap_rims:
            for j in range(end_j):
                jn = (j + 1) % seg
                self._add_f([ig[0][j], ig[0][jn], og[0][jn], og[0][j]], mi)
                self._add_f([og[-1][j], og[-1][jn], ig[-1][jn], ig[-1][j]], mi)
            if not closed_ring:
                for i in range(nr - 1):
                    self._add_f([ig[i][0], og[i][0], og[i + 1][0], ig[i + 1][0]], mi)
                    self._add_f([og[i][-1], ig[i][-1], ig[i + 1][-1], og[i + 1][-1]], mi)

    def gnarled_pole(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        r0: float,
        r1: float,
        mat: str = "frame",
        segs: int = 5,
        steps: int = 3,
        bend: float = 0.035,
        seed: int = 1,
    ) -> None:
        v0, v1 = Vector(p0), Vector(p1)
        axis = v1 - v0
        if axis.length < 1e-4:
            return
        ez = axis.normalized()
        up = Vector((0, 0, 1)) if abs(ez.z) < 0.9 else Vector((1, 0, 0))
        ex = ez.cross(up).normalized()
        ey = ez.cross(ex).normalized()
        rng = random.Random(seed)
        bx, by = rng.uniform(-1, 1) * bend, rng.uniform(-1, 1) * bend
        rings = []
        for s in range(steps + 1):
            u = s / steps
            arch = math.sin(u * math.pi)
            c = v0.lerp(v1, u) + ex * (bx * arch) + ey * (by * arch)
            rad = r0 + (r1 - r0) * u
            ring = []
            for j in range(segs):
                a = j * math.tau / segs + s * 0.14
                jit = 1.0 + rng.uniform(-0.09, 0.11)
                pt = c + (ex * math.cos(a) + ey * math.sin(a)) * (rad * jit)
                ring.append((pt.x, pt.y, pt.z))
            rings.append(ring)
        self.loft(rings, mat, cap_bot=True, cap_top=True)

    def lashing_collar(
        self,
        center: tuple[float, float, float],
        axis_vec: tuple[float, float, float],
        radius: float,
        width: float,
        mat: str = "lash",
        segs: int = 6,
    ) -> None:
        c = Vector(center)
        ez = Vector(axis_vec).normalized()
        half = ez * (width * 0.5)
        self.gnarled_pole(
            tuple(c - half),
            tuple(c + half),
            radius * 1.15,
            radius * 1.15,
            mat,
            segs=segs,
            steps=2,
            bend=0.0,
            seed=int(abs(c.x * 97 + c.y * 53 + c.z * 31)),
        )

    def knapped_stone(
        self,
        center: tuple[float, float, float],
        radii: tuple[float, float, float],
        mat: str = "stone",
        rot_z: float = 0.0,
        seed: int = 0,
        flat_top: bool = False,
    ) -> None:
        mi = self._midx(mat)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        rng = random.Random(seed)
        cz, sz = math.cos(rot_z), math.sin(rot_z)
        rx, ry, rz = radii
        idx_map: dict[int, int] = {}
        for v in bm.verts:
            p = v.co.copy()
            wob = 1.0 + rng.uniform(-0.20, 0.22)
            p.x *= rx * wob
            p.y *= ry * wob
            p.z *= rz * (0.85 if p.z > 0.35 and flat_top else wob)
            if p.z < -rz * 0.45:
                p.z = -rz * 0.45
            xr = p.x * cz - p.y * sz + center[0]
            yr = p.x * sz + p.y * cz + center[1]
            zr = p.z + center[2]
            idx_map[v.index] = self._add_v((xr, yr, zr))
        for f in bm.faces:
            self._add_f([idx_map[v.index] for v in f.verts], mi)
        bm.free()

    def curved_horn(
        self,
        base: tuple[float, float, float],
        dir_vec: tuple[float, float, float],
        curl_vec: tuple[float, float, float],
        length: float,
        r0: float,
        r1: float,
        mat: str = "bone",
        tines: int = 1,
        seed: int = 7,
    ) -> None:
        v0 = Vector(base)
        d0 = Vector(dir_vec).normalized()
        curl = Vector(curl_vec).normalized()
        side = d0.cross(curl)
        if side.length < 1e-4:
            side = Vector((1, 0, 0))
        else:
            side.normalize()
        steps = 4
        segs = 5
        spine_pts = []
        rings = []
        for s in range(steps + 1):
            u = s / steps
            pos = v0 + d0 * (length * u) + curl * (length * 0.42 * (u ** 1.85))
            spine_pts.append(pos)
            tang = (d0 + curl * (0.42 * 1.85 * (u ** 0.85))).normalized()
            n1 = tang.cross(side).normalized()
            n2 = tang.cross(n1).normalized()
            rad = r0 * (1.0 - u) + r1 * u
            ring = []
            for j in range(segs):
                a = j * math.tau / segs
                pt = pos + (n1 * math.cos(a) + n2 * math.sin(a)) * rad
                ring.append((pt.x, pt.y, pt.z))
            rings.append(ring)
        self.loft(rings, mat, cap_bot=True, cap_top=True)
        for ti in range(tines):
            idx = min(steps - 1, 2 + ti)
            sp = spine_pts[idx]
            branch_dir = (d0 * 0.45 + curl * 0.55 + side * (0.45 if ti % 2 == 0 else -0.45)).normalized()
            self.gnarled_pole(
                tuple(sp),
                tuple(sp + branch_dir * (length * 0.34)),
                r0 * 0.48,
                r1 * 0.65,
                mat,
                segs=4,
                steps=2,
                bend=0.02,
                seed=seed + ti,
            )

    def slab(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        mat: str,
        rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
        taper: float = 0.0,
        seed: int = 0,
    ) -> None:
        mi = self._midx(mat)
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        rng = random.Random(seed)
        top_scale = 1.0 - taper
        raw = [
            (-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
            (-hx * top_scale, -hy * top_scale, hz), (hx * top_scale, -hy * top_scale, hz),
            (hx * top_scale, hy * top_scale, hz), (-hx * top_scale, hy * top_scale, hz),
        ]
        m = Euler(rot, "XYZ").to_matrix()
        cv = Vector(center)
        pts = []
        for p in raw:
            vp = Vector(p) + Vector(
                (rng.uniform(-0.010, 0.010), rng.uniform(-0.010, 0.010), rng.uniform(-0.006, 0.006))
            )
            pts.append(self._add_v(cv + m @ vp))
        for q in [
            [3, 2, 1, 0], [4, 5, 6, 7],
            [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7],
        ]:
            self._add_f([pts[i] for i in q], mi)

    def thatch_cone_tier(
        self,
        z_bot: float,
        z_top: float,
        r_bot: float,
        r_top: float,
        mat: str = "cover",
        fray_mat: str = "fray",
        segs: int = 12,
        thickness: float = 0.08,
        gap_ang: tuple[float, float] | None = None,
        fringe_drop: float = 0.14,
        seed: int = 0,
    ) -> None:
        rng = random.Random(seed)
        if gap_ang is not None:
            g0, g1 = gap_ang
            ang_start = g1
            ang_end = g0 + math.tau
            closed = False
            n_pts = max(8, segs)
        else:
            ang_start = 0.0
            ang_end = math.tau
            closed = True
            n_pts = segs

        outer_rings: list[list[tuple[float, float, float]]] = []
        inner_rings: list[list[tuple[float, float, float]]] = []
        n_v = 3
        for i in range(n_v):
            u = i / (n_v - 1)
            r = r_bot * ((1.0 - u) ** 0.85) + r_top * (u ** 0.85)
            if i == 0:
                r += 0.06
            z = z_bot + (z_top - z_bot) * u
            o_ring = []
            i_ring = []
            for j in range(n_pts):
                frac = j / (n_pts if closed else (n_pts - 1))
                a = ang_start + (ang_end - ang_start) * frac
                scallop = (-0.09 if (j % 2 == 1 and i == 0) else 0.0) + rng.uniform(-0.02, 0.02)
                ro = r + (rng.uniform(-0.025, 0.04) if i == 0 else 0.0)
                ri = max(0.08, ro - thickness)
                zo = z + (scallop if i == 0 else rng.uniform(-0.012, 0.012))
                zi = zo + (0.02 if i == 0 else -0.01)
                o_ring.append((math.cos(a) * ro, math.sin(a) * ro, zo))
                i_ring.append((math.cos(a) * ri, math.sin(a) * ri, zi))
            outer_rings.append(o_ring)
            inner_rings.append(i_ring)
        self.solid_shell(outer_rings, inner_rings, mat, cap_rims=True, closed_ring=closed)

        if fringe_drop > 0.025:
            count = n_pts if closed else (n_pts - 1)
            for j in range(count):
                if j % 2 != 0:
                    continue
                frac = (j + 0.5) / count
                a = ang_start + (ang_end - ang_start) * frac
                px, py = math.cos(a) * (r_bot + 0.025), math.sin(a) * (r_bot + 0.025)
                self.slab(
                    (px, py, z_bot - fringe_drop * 0.36),
                    (0.24, 0.055, fringe_drop),
                    fray_mat,
                    rot=(0.18, 0.0, a + math.pi * 0.5),
                    taper=0.35,
                    seed=seed + j,
                )

    def pitched_thatch_roof(
        self,
        center_xy: tuple[float, float],
        half_w: float,
        half_d: float,
        z_eave: float,
        z_ridge: float,
        mat: str = "cover",
        fray_mat: str = "fray",
        ridge_along_y: bool = False,
        seed: int = 0,
        close_gables: bool = True,
    ) -> None:
        """Thick gable thatch roof with properly pitched slopes, upper thatch cap & closed gables."""
        cx, cy = center_xy
        dz = max(0.08, z_ridge - z_eave)
        half_run = half_w if ridge_along_y else half_d
        ang = math.atan2(dz, max(0.15, half_run))
        slope_len = math.hypot(half_run, dz) * 1.18
        z_mid = (z_eave + z_ridge) * 0.5
        for side in (-1, 1):
            if ridge_along_y:
                # Slope along +/-X: +Y rot tilts +X downward (-Z), so side=+1 needs +ang
                self.slab(
                    (cx + side * half_w * 0.50, cy, z_mid),
                    (slope_len, half_d * 2.16, 0.12),
                    mat,
                    rot=(0.0, side * ang, 0.0),
                    seed=seed + side,
                )
                # Overlapping upper thatch cap near apex
                self.slab(
                    (cx + side * half_w * 0.25, cy, z_eave * 0.28 + z_ridge * 0.72 + 0.055),
                    (slope_len * 0.58, half_d * 2.20, 0.095),
                    fray_mat,
                    rot=(0.0, side * ang * 0.90, 0.0),
                    seed=seed + 10 + side,
                )
            else:
                # Slope along +/-Y: +X rot tilts +Y upward (+Z), so side=+1 needs -ang
                self.slab(
                    (cx, cy + side * half_d * 0.50, z_mid),
                    (half_w * 2.16, slope_len, 0.12),
                    mat,
                    rot=(-side * ang, 0.0, 0.0),
                    seed=seed + side,
                )
                self.slab(
                    (cx, cy + side * half_d * 0.25, z_eave * 0.28 + z_ridge * 0.72 + 0.055),
                    (half_w * 2.20, slope_len * 0.58, 0.095),
                    fray_mat,
                    rot=(-side * ang * 0.90, 0.0, 0.0),
                    seed=seed + 10 + side,
                )

        # Closed triangular bark gable walls & vertical king posts
        if close_gables:
            mi_bark = self._midx("bark")
            z_gbot = z_eave - 0.06
            z_gtop = z_ridge - 0.02
            for g in (-1, 1):
                if ridge_along_y:
                    y0, y1 = cy + g * half_d * 0.88, cy + g * half_d * 0.96
                    pts0 = [(cx - half_w * 0.96, y0, z_gbot), (cx + half_w * 0.96, y0, z_gbot), (cx, y0, z_gtop)]
                    pts1 = [(cx - half_w * 0.96, y1, z_gbot), (cx + half_w * 0.96, y1, z_gbot), (cx, y1, z_gtop)]
                    self.gnarled_pole((cx, cy + g * half_d * 0.94, z_eave - 0.04), (cx, cy + g * half_d * 0.94, z_ridge + 0.02), 0.060, 0.048, "frame", seed=seed + 40 + g)
                else:
                    x0, x1 = cx + g * half_w * 0.88, cx + g * half_w * 0.96
                    pts0 = [(x0, cy - half_d * 0.96, z_gbot), (x0, cy + half_d * 0.96, z_gbot), (x0, cy, z_gtop)]
                    pts1 = [(x1, cy - half_d * 0.96, z_gbot), (x1, cy + half_d * 0.96, z_gbot), (x1, cy, z_gtop)]
                    self.gnarled_pole((cx + g * half_w * 0.94, cy, z_eave - 0.04), (cx + g * half_w * 0.94, cy, z_ridge + 0.02), 0.060, 0.048, "frame", seed=seed + 40 + g)
                v0 = [self._add_v(p) for p in pts0]
                v1 = [self._add_v(p) for p in pts1]
                cent = sum((Vector(p) for p in pts0 + pts1), Vector((0.0, 0.0, 0.0))) / 6.0
                prism_faces = [
                    ([v0[0], v0[1], v0[2]], pts0),
                    ([v1[0], v1[2], v1[1]], [pts1[0], pts1[2], pts1[1]]),
                ]
                for edge_i in range(3):
                    en = (edge_i + 1) % 3
                    prism_faces.append(([v0[edge_i], v1[edge_i], v1[en], v0[en]], [pts0[edge_i], pts1[edge_i], pts1[en], pts0[en]]))
                for f_idx, f_pts in prism_faces:
                    n = (Vector(f_pts[1]) - Vector(f_pts[0])).cross(Vector(f_pts[2]) - Vector(f_pts[0]))
                    fc = sum((Vector(p) for p in f_pts), Vector((0.0, 0.0, 0.0))) / len(f_pts)
                    if n.dot(fc - cent) < 0.0:
                        f_idx = list(reversed(f_idx))
                    self._add_f(f_idx, mi_bark)

        # Heavy ridge bundle + pole + crossed gable horns + lashings
        if ridge_along_y:
            self.slab((cx, cy, z_ridge + 0.04), (0.28, half_d * 2.22, 0.11), fray_mat, seed=seed + 5)
            self.gnarled_pole((cx, cy - half_d * 1.14, z_ridge + 0.09), (cx, cy + half_d * 1.14, z_ridge + 0.09), 0.072, 0.072, "frame", seed=seed + 9)
            for s in (-1, 1):
                self.curved_horn((cx, cy + s * half_d * 1.06, z_ridge + 0.08), (-0.42, s * 0.32, 0.72), (0, 0, 1), 0.42, 0.04, 0.01, "bone", tines=0)
                self.curved_horn((cx, cy + s * half_d * 1.06, z_ridge + 0.08), (0.42, s * 0.32, 0.72), (0, 0, 1), 0.42, 0.04, 0.01, "bone", tines=0)
        else:
            self.slab((cx, cy, z_ridge + 0.04), (half_w * 2.22, 0.28, 0.11), fray_mat, seed=seed + 5)
            self.gnarled_pole((cx - half_w * 1.14, cy, z_ridge + 0.09), (cx + half_w * 1.14, cy, z_ridge + 0.09), 0.072, 0.072, "frame", seed=seed + 9)
            for s in (-1, 1):
                self.curved_horn((cx + s * half_w * 1.06, cy, z_ridge + 0.08), (s * 0.32, -0.42, 0.72), (0, 0, 1), 0.42, 0.04, 0.01, "bone", tines=0)
                self.curved_horn((cx + s * half_w * 1.06, cy, z_ridge + 0.08), (s * 0.32, 0.42, 0.72), (0, 0, 1), 0.42, 0.04, 0.01, "bone", tines=0)

        # Outward-downward scalloped eave fringe tabs aligned with the roof pitch
        eave_tilt = ang + 0.20
        for k in range(3):
            u = (k - 1) * 0.64
            if ridge_along_y:
                self.slab((cx + half_w * 1.06, cy + u * half_d, z_eave - 0.05), (0.24, half_d * 0.56, 0.065), fray_mat, rot=(0.0, eave_tilt, 0.0), seed=seed + 20 + k)
                self.slab((cx - half_w * 1.06, cy + u * half_d, z_eave - 0.05), (0.24, half_d * 0.56, 0.065), fray_mat, rot=(0.0, -eave_tilt, 0.0), seed=seed + 30 + k)
            else:
                self.slab((cx + u * half_w, cy + half_d * 1.06, z_eave - 0.05), (half_w * 0.56, 0.24, 0.065), fray_mat, rot=(-eave_tilt, 0.0, 0.0), seed=seed + 20 + k)
                self.slab((cx + u * half_w, cy - half_d * 1.06, z_eave - 0.05), (half_w * 0.56, 0.24, 0.065), fray_mat, rot=(eave_tilt, 0.0, 0.0), seed=seed + 30 + k)

    def build_mesh(
        self,
        name: str,
        max_ao_dist: float = 1.25,
        ground_ao_height: float = 0.28,
        ray_count: int = 20,
        z_floor: float = 0.0,
    ) -> bpy.types.Mesh:
        mesh = bpy.data.meshes.new(name + "_Mesh")
        bm = bmesh.new()
        bm_verts = [bm.verts.new(v) for v in self.verts]
        bm.verts.ensure_lookup_table()
        for fidxs, mi in self.faces:
            try:
                f = bm.faces.new([bm_verts[i] for i in fidxs])
                f.material_index = mi
            except ValueError:
                pass
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        bm.to_mesh(mesh)
        bm.free()

        for key in self.mat_keys:
            mesh.materials.append(self.mat_table[key])

        bake_ao_on_mesh(
            mesh,
            max_ao_dist=max_ao_dist,
            ground_ao_height=ground_ao_height,
            ray_count=ray_count,
            z_floor=z_floor,
        )
        return mesh

    def build_object(
        self,
        name: str,
        max_ao_dist: float = 1.25,
        ground_ao_height: float = 0.28,
        ray_count: int = 20,
        z_floor: float = 0.0,
    ) -> bpy.types.Object:
        mesh = self.build_mesh(
            name,
            max_ao_dist=max_ao_dist,
            ground_ao_height=ground_ao_height,
            ray_count=ray_count,
            z_floor=z_floor,
        )
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj


def _select_subtree(obj: bpy.types.Object) -> None:
    obj.select_set(True)
    for child in obj.children:
        _select_subtree(child)


def export_glb(objs: list[bpy.types.Object], out_path: Path) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objs:
        _select_subtree(obj)
    bpy.context.view_layer.objects.active = objs[0]
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_texcoords=True,
        export_normals=True,
        export_lights=True,
        export_extras=True,
        export_animations=False,
    )
