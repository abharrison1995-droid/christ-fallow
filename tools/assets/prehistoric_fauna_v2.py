"""Shared Prehistoric / Tribal V2 stylized wildlife builder and animation rig helpers.

Features:
  - Sculpted multi-station organic tubes with dorsal ridge / belly keel shaping
  - Anatomically articulated 3-segment limbs with blended hip/knee/ankle rings & paw/hoof/column pads
  - Layered diamond fur tufts, cupped ears, stylized brow/glint eyes & curved horns/antlers/tusks
  - Rigged multi-bone quadruped hierarchy compatible with `wildlife_hit_zones.gd` & mount seats
  - BVHTree crevice + ground-contact AO baked into BYTE_COLOR CORNER (`COLOR_0`)
  - Blender 4.5 slotted NLA animation export with binary GLB contract verification
"""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree


UNLIT_AO_MATS = {"Mat_Eye", "Mat_EyeGlint", "Mat_Ember", "Mat_Flame"}


def _srgb_to_lin(c: float) -> float:
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def _parse_color(col) -> tuple[float, float, float]:
    if isinstance(col, str):
        s = col.lstrip("#")
        return (int(s[0:2], 16) / 255.0, int(s[2:4], 16) / 255.0, int(s[4:6], 16) / 255.0)
    return (float(col[0]), float(col[1]), float(col[2]))


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    bpy.context.scene.frame_start = 1
    bpy.context.scene.frame_end = 61


def make_fauna_mat(
    name: str,
    srgb,
    rough: float = 0.91,
    specular: float = 0.0,
    emissive_strength: float = 0.0,
    alpha: float = 1.0,
) -> bpy.types.Material:
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    r, g, b = (_srgb_to_lin(v) for v in _parse_color(srgb))
    bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = rough
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
    if alpha < 0.99:
        m.blend_method = "BLEND"
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = specular
    if emissive_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (r, g, b, 1.0)
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emissive_strength
    return m


def build_fauna_materials(palette: dict) -> dict[str, bpy.types.Material]:
    """Create matte stylized organic materials + glossy eye & unlit glint for one species."""
    mats = {
        "coat": make_fauna_mat("Mat_Coat", palette["coat"], rough=0.90),
        "back": make_fauna_mat("Mat_Back", palette["back"], rough=0.92),
        "belly": make_fauna_mat("Mat_Belly", palette["belly"], rough=0.91),
        "accent": make_fauna_mat("Mat_Accent", palette.get("accent", palette["belly"]), rough=0.90),
        "dark": make_fauna_mat("Mat_Dark", palette.get("dark", (0.10, 0.09, 0.09)), rough=0.88),
        "bone": make_fauna_mat("Mat_Bone", palette.get("bone", (0.85, 0.80, 0.67)), rough=0.84),
        "nose": make_fauna_mat("Mat_Nose", palette.get("nose", (0.06, 0.05, 0.05)), rough=0.62, specular=0.18),
        "inner_ear": make_fauna_mat("Mat_InnerEar", palette.get("inner_ear", (0.36, 0.22, 0.19)), rough=0.92),
        "brow": make_fauna_mat("Mat_Brow", palette.get("brow", palette["back"]), rough=0.92),
        "eye": make_fauna_mat("Mat_Eye", palette.get("eye", (0.05, 0.04, 0.03)), rough=0.14, specular=0.55),
        "glint": make_fauna_mat("Mat_EyeGlint", (0.98, 0.96, 0.90), rough=0.05, specular=0.0, emissive_strength=0.65),
    }
    return mats


def bake_fauna_ao(
    mesh: bpy.types.Mesh,
    max_ao_dist: float = 0.85,
    ground_ao_height: float = 0.34,
    ray_count: int = 20,
    z_floor: float = 0.0,
) -> None:
    """Bake BVHTree crevice + ground-contact AO into BYTE_COLOR CORNER attribute 'Col'."""
    if len(mesh.vertices) == 0 or len(mesh.polygons) == 0:
        return
    for existing in list(mesh.color_attributes):
        mesh.color_attributes.remove(existing)

    unlit_slots = {
        idx for idx, m in enumerate(mesh.materials)
        if m is not None and m.name in UNLIT_AO_MATS
    }

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.verts.ensure_lookup_table()
    bm.normal_update()

    bvh_bm = bmesh.new()
    bvh_verts = [bvh_bm.verts.new(v.co) for v in bm.verts]
    for f in bm.faces:
        if f.material_index in unlit_slots:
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
        if all(f.material_index in unlit_slots for f in v.link_faces):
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
        sky_ao = 1.0 - (hits / ray_count) * 0.72
        gt = max(0.0, min(1.0, (v.co.z - z_floor) / max(0.01, ground_ao_height)))
        ground_ao = 0.64 + 0.36 * (gt * (2.0 - gt))
        ao = max(0.38, min(1.0, sky_ao * ground_ao))
        vert_ao.append(ao)

    bvh_bm.free()
    bm.free()

    col_attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    mesh.color_attributes.active_color = col_attr
    for poly in mesh.polygons:
        is_unlit = poly.material_index in unlit_slots
        for loop_idx in poly.loop_indices:
            ao = 1.0 if is_unlit else vert_ao[mesh.loops[loop_idx].vertex_index]
            r = min(1.0, ao)
            g = min(1.0, ao * (0.97 + 0.03 * ao))
            b = min(1.0, ao * (0.94 + 0.06 * ao))
            col_attr.data[loop_idx].color = (r, g, b, 1.0)


def _norm_weights(w: dict[str, float]) -> dict[str, float]:
    items = sorted(((k, float(v)) for k, v in w.items() if v > 1e-4), key=lambda kv: -kv[1])[:4]
    tot = sum(v for _, v in items)
    if tot <= 1e-6:
        return {}
    return {k: v / tot for k, v in items}


def _lerp_weights(w0: dict[str, float], w1: dict[str, float], t: float) -> dict[str, float]:
    out: dict[str, float] = {}
    for k, v in w0.items():
        out[k] = out.get(k, 0.0) + v * (1.0 - t)
    for k, v in w1.items():
        out[k] = out.get(k, 0.0) + v * t
    return _norm_weights(out)


def _ortho_frame(tan: Vector, up_hint: Vector = Vector((0.0, 0.0, 1.0))) -> tuple[Vector, Vector]:
    d = tan.normalized() if tan.length > 1e-6 else Vector((0.0, 1.0, 0.0))
    if abs(d.x) < 0.90:
        right = (Vector((1.0, 0.0, 0.0)) - d * d.x).normalized()
    else:
        right = d.cross(up_hint).normalized()
    up = right.cross(d).normalized()
    return right, up


class FaunaMesh:
    """Organic low-poly sculpted mesh + per-vertex bone skinning builder."""

    def __init__(self, mat_table: dict[str, bpy.types.Material]) -> None:
        self.mat_table = mat_table
        self.mat_keys: list[str] = []
        self.mat_to_idx: dict[str, int] = {}
        self.verts: list[tuple[float, float, float]] = []
        self.v_weights: list[dict[str, float]] = []
        self.faces: list[tuple[list[int], int, bool]] = []

    def _midx(self, key: str) -> int:
        if key not in self.mat_to_idx:
            self.mat_to_idx[key] = len(self.mat_keys)
            self.mat_keys.append(key)
        return self.mat_to_idx[key]

    def _add_v(self, p, w: dict[str, float]) -> int:
        idx = len(self.verts)
        self.verts.append((float(p[0]), float(p[1]), float(p[2])))
        self.v_weights.append(_norm_weights(w))
        return idx

    def _add_f(self, idxs: list[int], mi: int, smooth: bool = True) -> None:
        if len(set(idxs)) >= 3:
            self.faces.append((idxs, mi, smooth))

    def _loft_rings(
        self,
        rings: list[list[tuple[Vector, dict[str, float]]]],
        mat: str,
        cap_start: bool = True,
        cap_end: bool = True,
        smooth: bool = True,
        quad_mat_fn=None,
    ) -> None:
        mi_default = self._midx(mat)
        nr = len(rings)
        seg = len(rings[0])
        grid = [[self._add_v(p, w) for p, w in ring] for ring in rings]
        for i in range(nr - 1):
            r0, r1 = grid[i], grid[i + 1]
            for j in range(seg):
                jn = (j + 1) % seg
                mi = self._midx(quad_mat_fn(i, j, seg)) if quad_mat_fn is not None else mi_default
                self._add_f([r0[j], r0[jn], r1[jn], r1[j]], mi, smooth)
        if cap_start and seg >= 3:
            c = sum((p for p, _ in rings[0]), Vector((0.0, 0.0, 0.0))) / seg
            cw: dict[str, float] = {}
            for _, w in rings[0]:
                for k, val in w.items():
                    cw[k] = cw.get(k, 0.0) + val / seg
            ci = self._add_v(c, cw)
            for j in range(seg):
                mi = self._midx(quad_mat_fn(0, j, seg)) if quad_mat_fn is not None else mi_default
                self._add_f([grid[0][(j + 1) % seg], grid[0][j], ci], mi, smooth)
        if cap_end and seg >= 3:
            c = sum((p for p, _ in rings[-1]), Vector((0.0, 0.0, 0.0))) / seg
            cw = {}
            for _, w in rings[-1]:
                for k, val in w.items():
                    cw[k] = cw.get(k, 0.0) + val / seg
            ci = self._add_v(c, cw)
            for j in range(seg):
                mi = self._midx(quad_mat_fn(nr - 1, j, seg)) if quad_mat_fn is not None else mi_default
                self._add_f([grid[-1][j], grid[-1][(j + 1) % seg], ci], mi, smooth)

    def sculpt_tube(
        self,
        stations: list[tuple[float, float, float, float, float]],
        mat: str,
        weights_list: list[dict[str, float]],
        segs: int = 12,
        cap_start: bool = True,
        cap_end: bool = True,
        smooth: bool = True,
        ridge: float = 0.0,
        belly_drop: float = 0.0,
        flat_bottom_z: float | None = None,
        mat_top: str | None = None,
        mat_bot: str | None = None,
        zone_stations: tuple[int, int] | None = None,
        station_mats: list[str] | None = None,
    ) -> None:
        """Sweep an elliptical organic tube through `(x, y, z, rx, rz)` stations with twist-free parallel transport."""
        pts = [Vector((s[0], s[1], s[2])) for s in stations]
        rings: list[list[tuple[Vector, dict[str, float]]]] = []
        n = len(stations)
        prev_u = None
        for i, s in enumerate(stations):
            _, _, _, rx, rz = s
            if i == 0:
                tan = pts[1] - pts[0]
            elif i == n - 1:
                tan = pts[-1] - pts[-2]
            else:
                tan = pts[i + 1] - pts[i - 1]
            d = tan.normalized() if tan.length > 1e-6 else Vector((0.0, 1.0, 0.0))
            if prev_u is None:
                u, v_ax = _ortho_frame(d)
            else:
                proj = prev_u - d * prev_u.dot(d)
                if proj.length < 1e-5:
                    u, v_ax = _ortho_frame(d)
                else:
                    u = proj.normalized()
                    v_ax = u.cross(d).normalized()
            prev_u = u
            w = _norm_weights(weights_list[i])
            ring: list[tuple[Vector, dict[str, float]]] = []
            for j in range(segs):
                a = j * math.tau / segs
                ca, sa = math.cos(a), math.sin(a)
                dx = ca * rx
                dz = sa * rz
                if ridge != 0.0 and sa > 0.35:
                    dz += ridge * ((sa - 0.35) / 0.65) ** 1.6
                if belly_drop != 0.0 and sa < -0.25:
                    dz -= belly_drop * ((-sa - 0.25) / 0.75) ** 1.4
                pt = pts[i] + u * dx + v_ax * dz
                if flat_bottom_z is not None and pt.z < flat_bottom_z:
                    pt.z = flat_bottom_z
                ring.append((pt, w))
            rings.append(ring)

        quad_mat_fn = None
        if station_mats is not None or mat_top or mat_bot:
            s0, s1 = zone_stations if zone_stations is not None else (0, n - 1)
            def _pick_mat(st_i: int, seg_j: int, seg_n: int) -> str:
                if station_mats is not None and 0 <= st_i < len(station_mats):
                    return station_mats[st_i]
                if st_i < s0 or st_i > s1:
                    return mat
                a_mid = (seg_j + 0.5) * math.tau / seg_n
                sa_mid = math.sin(a_mid)
                if mat_top and sa_mid > 0.42:
                    return mat_top
                if mat_bot and sa_mid < -0.42:
                    return mat_bot
                return mat
            quad_mat_fn = _pick_mat

        self._loft_rings(rings, mat, cap_start=cap_start, cap_end=cap_end, smooth=smooth, quad_mat_fn=quad_mat_fn)

    def sculpt_limb(
        self,
        p_hip: tuple[float, float, float],
        p_knee: tuple[float, float, float],
        p_ankle: tuple[float, float, float],
        p_foot: tuple[float, float, float],
        radii: tuple[float, float, float, float],
        mat_upper: str,
        mat_lower: str,
        mat_foot: str,
        b_upper: str,
        b_lower: str,
        b_foot: str,
        b_root: str = "Chest",
        segs: int = 8,
        foot_style: str = "paw",
    ) -> None:
        """Build one continuous seamless 3-segment limb flaring cleanly into shoulder/haunch & paw/hoof."""
        v_hip, v_knee, v_ankle, v_foot = Vector(p_hip), Vector(p_knee), Vector(p_ankle), Vector(p_foot)
        r_hip, r_knee, r_ankle, r_foot = radii
        v_socket = Vector((v_hip.x * 0.58, v_hip.y - 0.04, v_hip.z + r_hip * 0.25))
        up_mid = v_hip.lerp(v_knee, 0.52)
        low_mid = v_knee.lerp(v_ankle, 0.50)
        pas_z = max(0.02, v_foot.z * 0.58)

        w_sock = {b_root: 0.72, b_upper: 0.28}
        w_hip = {b_upper: 0.85, b_root: 0.15}
        w_up = {b_upper: 1.0}
        w_knee = {b_upper: 0.55, b_lower: 0.45}
        w_low = {b_lower: 1.0}
        w_ank = {b_lower: 0.55, b_foot: 0.45}
        w_ft = {b_foot: 1.0}

        if foot_style == "column":
            stations = [
                (v_socket.x, v_socket.y, v_socket.z, r_hip * 0.92, r_hip * 1.15),
                (v_hip.x, v_hip.y, v_hip.z, r_hip, r_hip * 1.16),
                (up_mid.x, up_mid.y, up_mid.z, r_hip * 0.88, r_hip * 0.95),
                (v_knee.x, v_knee.y, v_knee.z, r_knee, r_knee * 1.02),
                (low_mid.x, low_mid.y, low_mid.z, (r_knee + r_ankle) * 0.48, (r_knee + r_ankle) * 0.50),
                (v_ankle.x, v_ankle.y, v_ankle.z, r_ankle, r_ankle * 1.02),
                (v_foot.x, v_foot.y, pas_z + 0.06, r_foot * 1.02, r_foot * 1.02),
                (v_foot.x, v_foot.y, 0.0, r_foot * 1.08, r_foot * 1.08),
            ]
            wlist = [w_sock, w_hip, w_up, w_knee, w_low, w_ank, w_ft, w_ft]
            smats = [mat_upper, mat_upper, mat_upper, mat_lower, mat_lower, mat_lower, mat_lower, mat_lower]
            self.sculpt_tube(stations, mat_upper, wlist, segs=segs, cap_start=False, cap_end=True, smooth=True, flat_bottom_z=0.0, station_mats=smats)
            for a_off in (-0.42, 0.0, 0.42):
                nx = v_foot.x + math.sin(a_off) * r_foot * 0.96
                ny = v_foot.y + math.cos(a_off) * r_foot * 0.96
                self.sculpt_tube(
                    [(nx, ny - 0.02, 0.06, r_foot * 0.22, 0.055), (nx, ny + 0.05, 0.015, r_foot * 0.16, 0.032)],
                    "bone", [w_ft, w_ft], segs=5, smooth=False, flat_bottom_z=0.0,
                )
        elif foot_style == "hoof":
            stations = [
                (v_socket.x, v_socket.y, v_socket.z, r_hip * 0.90, r_hip * 1.25),
                (v_hip.x, v_hip.y, v_hip.z, r_hip, r_hip * 1.22),
                (up_mid.x, up_mid.y, up_mid.z, r_hip * 0.78, r_hip * 0.92),
                (v_knee.x, v_knee.y, v_knee.z, r_knee, r_knee * 1.04),
                (low_mid.x, low_mid.y, low_mid.z, (r_knee + r_ankle) * 0.46, (r_knee + r_ankle) * 0.48),
                (v_ankle.x, v_ankle.y, v_ankle.z, r_ankle, r_ankle * 1.04),
                (v_foot.x, v_foot.y + 0.02, pas_z + 0.02, r_foot * 0.88, r_foot * 0.92),
                (v_foot.x, v_foot.y + 0.04, 0.02, r_foot * 1.02, r_foot * 1.12),
            ]
            wlist = [w_sock, w_hip, w_up, w_knee, w_low, w_ank, w_ft, w_ft]
            smats = [mat_upper, mat_upper, mat_upper, mat_lower, mat_lower, mat_lower, mat_lower, mat_foot]
            self.sculpt_tube(stations, mat_lower, wlist, segs=segs, cap_start=False, cap_end=True, smooth=True, station_mats=smats)
            for sx in (-1, 1):
                hx = v_foot.x + sx * r_foot * 0.48
                self.sculpt_tube(
                    [(hx, v_foot.y + 0.01, 0.055, r_foot * 0.46, 0.048), (hx, v_foot.y + 0.09, 0.018, r_foot * 0.34, 0.028)],
                    mat_foot, [w_ft, w_ft], segs=6, smooth=False, flat_bottom_z=0.0,
                )
        else:
            stations = [
                (v_socket.x, v_socket.y, v_socket.z, r_hip * 0.90, r_hip * 1.22),
                (v_hip.x, v_hip.y, v_hip.z, r_hip, r_hip * 1.18),
                (up_mid.x, up_mid.y, up_mid.z, r_hip * 0.82, r_hip * 0.94),
                (v_knee.x, v_knee.y, v_knee.z, r_knee, r_knee * 1.04),
                (low_mid.x, low_mid.y, low_mid.z, (r_knee + r_ankle) * 0.46, (r_knee + r_ankle) * 0.48),
                (v_ankle.x, v_ankle.y, v_ankle.z, r_ankle, r_ankle * 1.04),
                (v_foot.x, v_foot.y + 0.03, pas_z, r_foot * 1.02, r_foot * 0.72),
                (v_foot.x, v_foot.y + 0.07, 0.025, r_foot * 1.16, r_foot * 0.56),
            ]
            wlist = [w_sock, w_hip, w_up, w_knee, w_low, w_ank, w_ft, w_ft]
            smats = [mat_upper, mat_upper, mat_upper, mat_lower, mat_lower, mat_foot, mat_foot, mat_foot]
            self.sculpt_tube(stations, mat_upper, wlist, segs=segs, cap_start=False, cap_end=True, smooth=True, flat_bottom_z=0.0, station_mats=smats)
            for cx_off in (-r_foot * 0.62, 0.0, r_foot * 0.62):
                self.sculpt_curved_horn(
                    [(v_foot.x + cx_off, v_foot.y + r_foot * 0.95, 0.036), (v_foot.x + cx_off, v_foot.y + r_foot * 1.38, 0.014)],
                    [r_foot * 0.22, 0.006], "bone", b_foot, segs=4, smooth=False,
                )

    def sculpt_fur_tuft(
        self,
        origin: tuple[float, float, float],
        tip: tuple[float, float, float],
        width: float,
        mat: str,
        weights: dict[str, float],
        thick: float = 0.04,
    ) -> None:
        """Crisp faceted diamond-blade fur lock for shaggy manes, wolf ruff & wool capes."""
        o, t = Vector(origin), Vector(tip)
        d = t - o
        if d.length < 1e-5:
            return
        mid = o.lerp(t, 0.42)
        side_ax = d.cross(Vector((0, 0, 1)))
        if side_ax.length < 1e-4:
            side_ax = d.cross(Vector((1, 0, 0)))
        side_ax.normalize()
        up_ax = side_ax.cross(d).normalized()
        w = _norm_weights(weights)
        mi = self._midx(mat)
        vo = self._add_v(o, w)
        vt = self._add_v(t, w)
        vm_l = self._add_v(mid + side_ax * width, w)
        vm_r = self._add_v(mid - side_ax * width, w)
        vm_t = self._add_v(mid + up_ax * thick, w)
        vm_b = self._add_v(mid - up_ax * thick, w)
        for a, b_v, c in [
            (vo, vm_t, vm_l),
            (vo, vm_l, vm_b),
            (vo, vm_b, vm_r),
            (vo, vm_r, vm_t),
            (vm_t, vt, vm_l),
            (vm_l, vt, vm_b),
            (vm_b, vt, vm_r),
            (vm_r, vt, vm_t),
        ]:
            self._add_f([a, b_v, c], mi, smooth=False)

    def sculpt_curved_horn(
        self,
        points: list[tuple[float, float, float]],
        radii: list[float],
        mat: str,
        bone_name: str | dict[str, float],
        segs: int = 6,
        smooth: bool = False,
    ) -> None:
        w = bone_name if isinstance(bone_name, dict) else {bone_name: 1.0}
        stations = [(p[0], p[1], p[2], r, r) for p, r in zip(points, radii)]
        self.sculpt_tube(stations, mat, [w] * len(stations), segs=segs, smooth=smooth)

    def sculpt_ear(
        self,
        base: tuple[float, float, float],
        tip: tuple[float, float, float],
        width: float,
        mat_out: str,
        mat_in: str,
        bone_name: str,
        fwd_bias: float = 0.03,
    ) -> None:
        """Cupped leaf-shaped ear with outer coat shell & inner ear concave bowl."""
        b, t = Vector(base), Vector(tip)
        d = t - b
        if d.length < 1e-5:
            return
        w = {bone_name: 1.0}
        # Flatten along lateral-forward ear axis
        fwd = Vector((0.0, 1.0, 0.0))
        lat = d.cross(fwd)
        if lat.length < 1e-4:
            lat = Vector((1.0, 0.0, 0.0))
        lat.normalize()
        # Slightly cup forward
        mid = b.lerp(t, 0.52)
        vb = self._add_v(b, w)
        vt = self._add_v(t, w)
        vl = self._add_v(mid + lat * width + fwd * fwd_bias, w)
        vr = self._add_v(mid - lat * width + fwd * fwd_bias, w)
        v_back = self._add_v(mid - fwd * (width * 0.42), w)
        v_front = self._add_v(mid + fwd * (width * 0.14), w)

        mi_out = self._midx(mat_out)
        mi_in = self._midx(mat_in)
        for a, bv, c in [(vb, vl, v_back), (vl, vt, v_back), (vb, v_back, vr), (v_back, vt, vr)]:
            self._add_f([a, bv, c], mi_out, smooth=True)
        for a, bv, c in [(vb, v_front, vl), (vl, v_front, vt), (vb, vr, v_front), (v_front, vr, vt)]:
            self._add_f([a, bv, c], mi_in, smooth=False)

    def sculpt_eye(
        self,
        pos: tuple[float, float, float],
        radius: float,
        side_x: float,
        mat_eye: str,
        mat_glint: str,
        mat_brow: str,
        bone_name: str,
        brow: bool = True,
    ) -> None:
        cx, cy, cz = pos
        sx = 1.0 if side_x >= 0.0 else -1.0
        w = {bone_name: 1.0}
        # Main dark glossy sphere (multi-station ball)
        self.sculpt_tube(
            [
                (cx, cy - radius, cz, radius * 0.25, radius * 0.25),
                (cx + sx * radius * 0.18, cy, cz, radius * 0.92, radius),
                (cx, cy + radius * 0.95, cz, radius * 0.22, radius * 0.22),
            ],
            mat_eye,
            [w, w, w],
            segs=8,
            smooth=True,
        )
        # Bright specular glint bead on upper front-outer rim
        gr = radius * 0.36
        gx = cx + sx * radius * 0.72
        gy = cy + radius * 0.34
        gz = cz + radius * 0.36
        self.sculpt_tube(
            [
                (gx, gy - gr, gz, gr * 0.3, gr * 0.3),
                (gx + sx * gr * 0.2, gy, gz, gr, gr),
                (gx, gy + gr, gz, gr * 0.3, gr * 0.3),
            ],
            mat_glint,
            [w, w, w],
            segs=6,
            smooth=False,
        )
        if brow:
            self.sculpt_fur_tuft(
                (cx + sx * radius * 0.35, cy + radius * 0.7, cz + radius * 1.15),
                (cx + sx * radius * 0.85, cy - radius * 1.2, cz + radius * 1.38),
                radius * 0.65,
                mat_brow,
                w,
                thick=radius * 0.45,
            )

    def build_skinned_mesh(
        self,
        name: str,
        rig: bpy.types.Object,
        max_ao_dist: float = 0.85,
        ground_ao_height: float = 0.34,
        ray_count: int = 20,
    ) -> bpy.types.Object:
        mesh = bpy.data.meshes.new(name + "_Mesh")
        bm = bmesh.new()
        bm_verts = [bm.verts.new(v) for v in self.verts]
        bm.verts.ensure_lookup_table()
        for f_idxs, mi, smooth in self.faces:
            try:
                f = bm.faces.new([bm_verts[i] for i in f_idxs])
                f.material_index = mi
                f.smooth = smooth
            except ValueError:
                pass
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        bm.to_mesh(mesh)
        bm.free()

        for key in self.mat_keys:
            mesh.materials.append(self.mat_table[key])

        bake_fauna_ao(mesh, max_ao_dist=max_ao_dist, ground_ao_height=ground_ao_height, ray_count=ray_count, z_floor=0.0)

        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = rig
        deform = obj.modifiers.new("SkeletonDeform", "ARMATURE")
        deform.object = rig

        # Assign top-4 normalized bone weights to VertexGroups
        vgroups: dict[str, bpy.types.VertexGroup] = {}
        for v_idx, wdict in enumerate(self.v_weights):
            for bname, weight_val in wdict.items():
                if weight_val <= 1e-4:
                    continue
                vg = vgroups.get(bname)
                if vg is None:
                    vg = obj.vertex_groups.new(name=bname)
                    vgroups[bname] = vg
                vg.add([v_idx], weight_val, "REPLACE")
        return obj


def build_quadruped_rig(
    name: str,
    bone_defs: list[tuple[str, str | None, tuple[float, float, float], tuple[float, float, float]]],
) -> bpy.types.Object:
    """Create skeletal armature from `(bone_name, parent_name, head_xyz, tail_xyz)` definitions."""
    data = bpy.data.armatures.new(name + "_Skeleton")
    rig = bpy.data.objects.new(name + "_Rig", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    created: dict[str, bpy.types.EditBone] = {}
    for bname, pname, head, tail in bone_defs:
        eb = data.edit_bones.new(bname)
        eb.head = Vector(head)
        tail_v = Vector(tail)
        if (tail_v - eb.head).length < 1e-4:
            tail_v = eb.head + Vector((0.0, 0.12, 0.0))
        eb.tail = tail_v
        eb.use_connect = False
        eb.use_deform = True
        if pname is not None and pname in created:
            eb.parent = created[pname]
        created[bname] = eb

    bpy.ops.object.mode_set(mode="OBJECT")
    rig.animation_data_create()
    return rig


def pose_world_euler(pbone: bpy.types.PoseBone, rx: float = 0.0, ry: float = 0.0, rz: float = 0.0) -> None:
    """Apply unambiguous armature-world Euler (X=pitch, Y=roll, Z=yaw) onto a pose bone."""
    pbone.rotation_mode = "QUATERNION"
    rest = pbone.bone.matrix_local.to_quaternion()
    rot = Euler((rx, ry, rz), "XYZ").to_quaternion()
    pbone.rotation_quaternion = rest.inverted() @ rot @ rest


def pose_body_offset(body_pbone: bpy.types.PoseBone, delta_xyz: tuple[float, float, float]) -> None:
    rest = body_pbone.bone.matrix_local.to_quaternion()
    body_pbone.location = rest.inverted() @ Vector(delta_xyz)


def add_action(
    rig: bpy.types.Object,
    name: str,
    frames: int,
    sample_fn,
    loop: bool = False,
) -> None:
    """Key all bones + Body root offset every 2 frames + end frame and push into Blender 4.5 NLA track."""
    data = rig.animation_data
    clip_name = name + ("-loop" if loop else "")
    action = bpy.data.actions.new(clip_name)
    data.action = action
    action.use_cyclic = loop
    bpy.context.scene.frame_end = frames + 1

    # Reset all pose bones before sampling
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)

    sample_frames = list(range(0, frames, 2)) + [frames]
    for f_idx in sample_frames:
        turns, body_delta = sample_fn(f_idx / float(frames))
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            if pb.name in turns:
                rx, ry, rz = turns[pb.name]
                pose_world_euler(pb, rx, ry, rz)
            else:
                pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
            pb.keyframe_insert(data_path="rotation_quaternion", frame=f_idx + 1)
        body_pb = rig.pose.bones["Body"]
        pose_body_offset(body_pb, body_delta)
        body_pb.keyframe_insert(data_path="location", frame=f_idx + 1)

    slot = data.action_slot
    data.action = None
    track = data.nla_tracks.new()
    track.name = clip_name
    strip = track.strips.new(clip_name, 1, action)
    strip.action_slot = slot


def add_hitzones(
    rig: bpy.types.Object,
    zone_specs: list[tuple[str, str, tuple[float, float, float], tuple[float, float, float]]],
) -> None:
    """Create 6 bone-parented HitZone_* capsule boxes matching `wildlife_hit_zones.gd`."""
    mat_map = {
        "HitZone_Body": make_fauna_mat("Mat_HitZone_Body", (0.2, 0.6, 0.9), 0.9, alpha=0.0),
        "HitZone_Head": make_fauna_mat("Mat_HitZone_Head", (0.9, 0.25, 0.2), 0.9, alpha=0.0),
        "HitZone_Legs": make_fauna_mat("Mat_HitZone_Legs", (0.85, 0.75, 0.2), 0.9, alpha=0.0),
    }
    for hz_name, bone_name, center, half_ext in zone_specs:
        hx, hy, hz = half_ext
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co.x *= hx * 2.0
            v.co.y *= hy * 2.0
            v.co.z *= hz * 2.0
        mesh = bpy.data.meshes.new(hz_name + "_Mesh")
        bm.to_mesh(mesh)
        bm.free()
        mkey = "HitZone_Legs" if hz_name.startswith("HitZone_Legs") else hz_name
        mesh.materials.append(mat_map[mkey])

        obj = bpy.data.objects.new(hz_name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = rig
        obj.parent_type = "BONE"
        obj.parent_bone = bone_name
        bpy.context.view_layer.update()
        obj.matrix_world = Matrix.Translation(Vector(center))


def export_fauna_glb(
    out_path: Path,
    rig: bpy.types.Object,
    expected_anims: list[str],
    expected_hitzones: int = 6,
) -> tuple[int, int]:
    """Reset rest pose, export binary GLB via NLA tracks, and verify GLB contract."""
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)
    bpy.context.view_layer.update()
    bpy.context.scene.frame_set(1)

    import os
    import time

    out_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = out_path.with_suffix(".tmp.glb")
    bpy.ops.export_scene.gltf(
        filepath=str(tmp_path),
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_texcoords=True,
        export_normals=True,
        export_skins=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_frame_range=False,
        export_image_format="NONE",
    )
    for attempt in range(6):
        try:
            os.replace(tmp_path, out_path)
            break
        except OSError:
            if attempt == 5:
                raise
            time.sleep(0.15 * (attempt + 1))

    raw = out_path.read_bytes()
    g = json.loads(raw[20 : 20 + struct.unpack("<I", raw[12:16])[0]])
    assert len(g.get("textures", [])) == 0 and len(g.get("images", [])) == 0, f"{out_path.name}: embedded textures!"
    assert len(g.get("skins", [])) >= 1, f"{out_path.name}: missing skin!"

    tris = 0
    has_col = False
    for m in g.get("meshes", []):
        if m.get("name", "").startswith("HitZone_"):
            continue
        for pr in m.get("primitives", []):
            attrs = pr.get("attributes", {})
            if "COLOR_0" in attrs:
                has_col = True
            tris += g["accessors"][pr["indices"]]["count"] // 3 if "indices" in pr else g["accessors"][attrs["POSITION"]]["count"] // 3
    assert has_col, f"{out_path.name}: missing COLOR_0 vertex AO!"

    anim_names = [a.get("name", "") for a in g.get("animations", [])]
    for ea in expected_anims:
        assert ea in anim_names, f"{out_path.name}: missing animation '{ea}' in {anim_names}"

    hz_count = sum(1 for n in g.get("nodes", []) if n.get("name", "").startswith("HitZone_"))
    assert hz_count == expected_hitzones, f"{out_path.name}: expected {expected_hitzones} HitZones, got {hz_count}"
    return tris, len(raw) // 1024


def _smoothstep_v2(x: float) -> float:
    x = max(0.0, min(1.0, float(x)))
    return x * x * (3.0 - 2.0 * x)


def make_quadruped_hit(
    scale: float = 1.0,
    heavy: bool = False,
    has_trunk: bool = False,
    low_crawler: bool = False,
):
    """Single-impulse grounded stagger (smooth C1 curve, planted feet, slight downward absorb, zero hop)."""
    frames = 18 if heavy else 16
    p = 0.22

    def sample(t: float):
        if t <= 0.0 or t >= 1.0:
            env = 0.0
        else:
            u = t / p
            # Peak = 1.0 at t = p, smooth C1 start & zero velocity settle at t = 1.0
            env = (u * math.exp(1.0 - u)) * ((1.0 - t * t) ** 2)
        amp = 0.72 if heavy else 1.0
        e = env * amp
        turns: dict[str, tuple[float, float, float]] = {
            "Body": (-0.075 * e, 0.055 * e, 0.045 * e),
            "Spine": (0.06 * e, 0.0, 0.03 * e),
            "Chest": (-0.07 * e, 0.03 * e, -0.05 * e),
            "Neck": (-0.12 * e, 0.0, 0.10 * e),
            "Head": (-0.16 * e, -0.06 * e, 0.14 * e),
            "Jaw": (0.12 * e, 0.0, 0.0),
            "Tail0": (0.18 * e, 0.0, -0.10 * e),
            "Tail1": (0.14 * e, 0.0, -0.14 * e),
            "Tail": (0.18 * e, 0.0, -0.10 * e),
            "Tail2": (0.14 * e, 0.0, -0.14 * e),
        }
        if not low_crawler:
            # Subtle knee flex to absorb downward body compression while keeping feet planted
            turns.update({
                "Fore.L": (-0.09 * e, 0.0, 0.0),
                "LowerFore.L": (0.15 * e, 0.0, 0.0),
                "Fore.R": (-0.08 * e, 0.0, 0.0),
                "LowerFore.R": (0.14 * e, 0.0, 0.0),
                "Hind.L": (0.09 * e, 0.0, 0.0),
                "LowerHind.L": (-0.15 * e, 0.0, 0.0),
                "Hind.R": (0.08 * e, 0.0, 0.0),
                "LowerHind.R": (-0.14 * e, 0.0, 0.0),
            })
        else:
            turns["Tail2"] = (0.12 * e, 0.0, -0.18 * e)
            turns["Tail3"] = (0.10 * e, 0.0, -0.22 * e)
            turns["Head"] = (-0.12 * e, 0.0, 0.18 * e)
        if has_trunk:
            turns["Trunk1"] = (-0.16 * e, 0.0, 0.12 * e)
            turns["Trunk2"] = (-0.22 * e, 0.0, 0.16 * e)
            turns["Trunk3"] = (-0.26 * e, 0.0, 0.18 * e)
        dz = (-0.025 if low_crawler else -0.052) * scale * env
        dy = -0.085 * scale * env
        return turns, (0.0, dy, dz)

    return frames, sample


def make_quadruped_death(
    body_z: float,
    half_width: float,
    leg_len: float,
    has_trunk: bool = False,
    has_tail3: bool = False,
    low_crawler: bool = False,
):
    """Two-stage buckling collapse where upper-side legs droop under gravity onto the floor."""
    frames = 34

    if low_crawler:
        def sample_crawler(t: float):
            k = _smoothstep_v2(min(1.0, t / 0.45))
            r = _smoothstep_v2(max(0.0, (t - 0.15) / 0.85))
            s = math.sin(math.pi * _smoothstep_v2(max(0.0, (t - 0.75) / 0.25))) * 0.03
            turns = {
                "Body": (0.0, 0.14 * r + s, 0.04 * r),
                "Spine": (0.0, 0.04 * r, 0.08 * r),
                "Chest": (0.0, 0.03 * r, 0.10 * r),
                "Neck": (0.05 * r, -0.04 * r, 0.14 * r),
                "Head": (0.04 * r, -0.08 * r, 0.12 * r),
                "Jaw": (0.10 * k * (1.0 - 0.5 * r), 0.0, 0.0),
                # Body drops ~0.12m onto belly tangent z~0; counter-splay .L (-ry) & .R (+ry)
                "Fore.L": (0.14 * r, -0.52 * r, 0.18 * r),
                "LowerFore.L": (-0.10 * r, -0.15 * r, 0.0),
                "Fore.R": (-0.12 * r, 0.34 * r, -0.16 * r),
                "LowerFore.R": (-0.08 * r, 0.15 * r, 0.0),
                "Hind.L": (-0.14 * r, -0.50 * r, -0.16 * r),
                "LowerHind.L": (0.10 * r, -0.15 * r, 0.0),
                "Hind.R": (0.12 * r, 0.32 * r, 0.18 * r),
                "LowerHind.R": (0.08 * r, 0.15 * r, 0.0),
                "Tail": (0.03 * r, -0.06 * r, 0.22 * r),
                "Tail0": (0.03 * r, -0.06 * r, 0.22 * r),
                "Tail1": (0.02 * r, -0.04 * r, 0.28 * r),
                "Tail2": (0.02 * r, -0.03 * r, 0.24 * r),
                "Tail3": (0.02 * r, -0.02 * r, 0.22 * r),
            }
            dz = -(body_z - 0.26) * (0.45 * k + 0.55 * r)
            return turns, (0.04 * r, 0.0, dz)

        return frames, sample_crawler

    # Compute exact negative roll angle on upper-side (.R) legs so feet drop from z ≈ 2*half_width down to floor
    ry_body_target = 1.48  # +84.8 deg: +X (.L) side lies DOWN on earth, -X (.R) side faces skyward
    cos_target = max(0.24, min(0.76, (1.72 * half_width - 0.06) / max(leg_len, 0.25)))
    ry_upper_leg = -(ry_body_target - math.acos(cos_target))
    rest_body_z = max(0.14, half_width * 0.86)
    drop_total = max(0.10, body_z - rest_body_z)
    buckle_drop = min(drop_total * 0.42, 0.30 * body_z)

    def sample_quad(t: float):
        k = _smoothstep_v2(min(1.0, t / 0.40))
        r = _smoothstep_v2(max(0.0, (t - 0.20) / 0.68))
        settle = math.sin(math.pi * _smoothstep_v2(max(0.0, (t - 0.80) / 0.20))) * 0.035

        # Lower-side legs (.L): slight positive roll (+0.12) keeps them flat on earth (1.48+0.12=1.60 ~ pi/2)
        # Upper-side legs (.R): negative roll ry_upper_leg droops them down from upper hip onto earth!
        l_bend = (1.0 - r)
        turns: dict[str, tuple[float, float, float]] = {
            "Body": (-0.05 * r, ry_body_target * r + settle, 0.04 * r),
            "Spine": (0.08 * k * (1.0 - 0.3 * r), -0.06 * r, 0.05 * r),
            "Chest": (0.10 * k * (1.0 - 0.3 * r), -0.08 * r, 0.06 * r),
            "Neck": (0.22 * k + 0.06 * r, -0.18 * r, 0.08 * r),
            "Head": (0.16 * k + 0.06 * r, -0.22 * r, 0.10 * r),
            "Jaw": (0.16 * r, 0.0, 0.0),
            # Lower side (.L, on floor)
            "Fore.L": (0.36 * k * l_bend + 0.32 * r, 0.11 * r, 0.06 * r),
            "LowerFore.L": (-0.52 * k * l_bend - 0.36 * r, 0.08 * r, 0.0),
            "Hind.L": (-0.32 * k * l_bend - 0.28 * r, 0.11 * r, -0.05 * r),
            "LowerHind.L": (0.48 * k * l_bend + 0.34 * r, 0.08 * r, 0.0),
            # Upper side (.R, droops downward to rest on floor beside lower legs)
            "Fore.R": (0.34 * k * l_bend + 0.14 * r, ry_upper_leg * r, 0.04 * r),
            "LowerFore.R": (-0.50 * k * l_bend - 0.44 * r, -0.18 * r, 0.0),
            "Hind.R": (-0.30 * k * l_bend - 0.42 * r, (ry_upper_leg * 0.96) * r, -0.04 * r),
            "LowerHind.R": (0.44 * k * l_bend + 0.40 * r, -0.18 * r, 0.0),
            # Limp tail resting on ground
            "Tail": (-0.10 * r, -0.20 * r, 0.16 * r),
            "Tail0": (-0.10 * r, -0.20 * r, 0.16 * r),
            "Tail1": (-0.08 * r, -0.16 * r, 0.12 * r),
            "Tail2": (-0.08 * r, -0.16 * r, 0.12 * r),
        }
        if has_tail3:
            turns["Tail2"] = (-0.06 * r, -0.14 * r, 0.10 * r)
        if has_trunk:
            turns["Trunk1"] = (0.16 * r, -0.24 * r, 0.14 * r)
            turns["Trunk2"] = (0.26 * r, -0.28 * r, 0.18 * r)
            turns["Trunk3"] = (0.22 * r, -0.22 * r, 0.14 * r)

        dz = -(buckle_drop * k + (drop_total - buckle_drop) * r)
        # Shift slightly toward +X as it rolls onto left side so contact stays centered
        dx = 0.18 * half_width * r
        return turns, (dx, 0.0, dz)

    return frames, sample_quad


def verify_death_grounding(
    rig: bpy.types.Object,
    mesh_obj: bpy.types.Object,
    label: str,
    max_foot_z: float = 0.42,
    low_crawler: bool = False,
) -> None:
    """Evaluate final Death frame in depsgraph and assert feet & body rest on the ground plane."""
    data = rig.animation_data
    death_track = next((t for t in data.nla_tracks if t.name == "Death"), None)
    assert death_track is not None and len(death_track.strips) > 0, f"{label}: missing Death track"
    saved_mute = {t.name: t.mute for t in data.nla_tracks}
    for t in data.nla_tracks:
        t.mute = (t != death_track)
    end_f = int(round(death_track.strips[0].frame_end))
    bpy.context.scene.frame_set(end_f)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    rig_ev = rig.evaluated_get(dg)
    mesh_ev = mesh_obj.evaluated_get(dg)

    zs = {}
    for bname in ("LowerFore.L", "LowerFore.R", "LowerHind.L", "LowerHind.R"):
        pb = rig_ev.pose.bones.get(bname)
        if pb is not None:
            wz = (rig_ev.matrix_world @ pb.tail).z
            zs[bname] = wz
            assert -0.18 <= wz <= max_foot_z, (
                f"{label}: Death final pose {bname} tail z={wz:.3f} out of [-0.18, {max_foot_z:.2f}]! zs={zs}"
            )
    mesh_min_z = min((mesh_ev.matrix_world @ v.co).z for v in mesh_ev.data.vertices)
    assert -0.22 <= mesh_min_z <= 0.14, f"{label}: Death mesh min_z={mesh_min_z:.3f} not resting on floor!"
    print(f"  Death grounding [{label}]: min_z={mesh_min_z:.3f} | " + " ".join(f"{k}={v:.3f}" for k, v in zs.items()))

    for t in data.nla_tracks:
        t.mute = saved_mute[t.name]
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)
    bpy.context.view_layer.update()
