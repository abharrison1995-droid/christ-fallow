"""Prehistoric V2 environment library: low-triangle primitives for dressing and set pieces.

Builds on prehistoric_arch_v2 (same CampMesh geometry store, vertex-AO bake and GLB export) and adds
primitives sized for instanced regional dressing, where every triangle is multiplied by thousands of
placements:

- faceted_chunk: an irregular bevelled prism (about 5 x sides triangles) for rock strata and boulders.
- strata_stack: stacked, offset chunks that read as layered bedrock.
- flared_trunk: a gnarled trunk with buttressed root flare.
- leaf_clump: a jittered 20-triangle icosahedron, split into shaded underside and lit top materials.
- grass_fan: crossed tapering blades for ground cover.
- flat_panel and decal: a dressed rock face and the closed, near-flat paint marks that sit on it.

Dressing exports keep one node named after the asset; set pieces add Stage_Main, marker empties and
`-convcolonly` collider boxes, which Godot turns into collision on import.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector

import prehistoric_arch_v2 as arch

reset_scene = arch.reset_scene
make_mat = arch.make_mat
export_glb = arch.export_glb


def lin_to_srgb(c: float) -> float:
    return c * 12.92 if c <= 0.0031308 else 1.055 * (c ** (1.0 / 2.4)) - 0.055


def mats_from_linear(table: dict[str, tuple]) -> dict:
    """{key: (material name, linear rgb as stored in the shipped GLB, roughness[, linear emissive[, strength]])}.

    Shipped environment GLBs store linear baseColorFactor values; reusing them keeps the regional palette
    and the frost and tint rules unchanged. An emissive entry (the shipped emissiveFactor, and its
    KHR_materials_emissive_strength when above 1) also skips the AO bake.
    """
    out = {}
    for key, spec in table.items():
        name, rgb, rough = spec[:3]
        emit = spec[3] if len(spec) > 3 else None
        strength = spec[4] if len(spec) > 4 else 1.0
        if emit:
            arch.EMISSIVE_MAT_NAMES.add(name)
        out[key] = make_mat(name, tuple(lin_to_srgb(v) for v in rgb), rough,
                            tuple(lin_to_srgb(v) for v in emit) if emit else None, strength if emit else 0.0)
    return out


class EnvMesh(arch.CampMesh):
    """CampMesh with low-triangle environment primitives."""

    def faceted_chunk(
        self,
        center: tuple[float, float, float],
        radii: tuple[float, float, float],
        mat: str,
        top_mat: str | None = None,
        sides: int = 7,
        rot_z: float = 0.0,
        bevel: float = 0.28,
        lean: tuple[float, float] = (0.0, 0.0),
        seed: int = 0,
        bottom_cap: bool = False,
        jag: float = 0.2,
        top_tilt: tuple[float, float] = (0.0, 0.0),
    ) -> list[tuple[float, float, float]]:
        """Irregular bevelled prism. Returns the top ring (for stacking or dusting).

        jag widens the outline's irregularity (0.2 reads as worn stone, 0.4 as freshly split rock).
        top_tilt slopes the top (dz per unit of x and y radius) so blocks read as cleaved, not sawn.
        Triangles: 4 x sides (two side bands) + sides (top fan) [+ sides with bottom_cap].
        """
        rng = random.Random(seed)
        rx, ry, rz = radii
        cx, cy, cz = center
        cs, sn = math.cos(rot_z), math.sin(rot_z)
        prof = [1.0 + rng.uniform(-jag * 1.1, jag * 0.9) for _ in range(sides)]
        angles = [(j + rng.uniform(-0.25, 0.25)) * math.tau / sides for j in range(sides)]

        def ring(z_off: float, scale: float, jit: float) -> list[tuple[float, float, float]]:
            pts = []
            for j in range(sides):
                a = angles[j]
                r = prof[j] * scale * (1.0 + rng.uniform(-jit, jit))
                x, y = math.cos(a) * rx * r, math.sin(a) * ry * r
                u = (z_off + rz) / (2.0 * rz)  # 0 at base, 1 at top
                tilt = (top_tilt[0] * math.cos(a) * rx + top_tilt[1] * math.sin(a) * ry) * u
                x += lean[0] * u * rz
                y += lean[1] * u * rz
                pts.append((cx + x * cs - y * sn, cy + x * sn + y * cs,
                            cz + z_off + tilt + rng.uniform(-0.04, 0.04) * rz))
            return pts

        base = ring(-rz, 0.92, 0.04)
        mid = ring(rz * (1.0 - 2.0 * bevel), 1.0, 0.06)
        top = ring(rz, 1.0 - bevel, 0.10)
        mi = self._midx(mat)
        gb = [self._add_v(p) for p in base]
        gm = [self._add_v(p) for p in mid]
        gt = [self._add_v(p) for p in top]
        for j in range(sides):
            jn = (j + 1) % sides
            self._add_f([gb[j], gb[jn], gm[jn], gm[j]], mi)
            self._add_f([gm[j], gm[jn], gt[jn], gt[j]], mi)
        tm = self._midx(top_mat or mat)
        c = [sum(p[k] for p in top) / sides for k in range(3)]
        c[2] += rz * 0.08
        ci = self._add_v(c)
        for j in range(sides):
            self._add_f([gt[j], gt[(j + 1) % sides], ci], tm)
        if bottom_cap:
            cb = self._add_v([sum(p[k] for p in base) / sides for k in range(3)])
            for j in range(sides):
                self._add_f([gb[(j + 1) % sides], gb[j], cb], mi)
        return top

    def strata_stack(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        layers: int,
        mats: list[str],
        top_mat: str | None = None,
        sides: int = 7,
        rot_z: float = 0.0,
        shift: float = 0.18,
        taper: float = 0.12,
        seed: int = 0,
        bevel: float = 0.22,
        jag: float = 0.2,
    ) -> list[tuple[float, float, float]]:
        """Layered bedrock: `layers` chunks stacked with sideways shifts. Returns each layer's top centre."""
        rng = random.Random(seed)
        w, d, h = size
        lh = h / layers
        tops = []
        ox = oy = 0.0
        for i in range(layers):
            k = 1.0 - taper * i
            ox += rng.uniform(-shift, shift) * w * 0.5
            oy += rng.uniform(-shift, shift) * d * 0.5
            z = center[2] + lh * (i + 0.5)
            last = i == layers - 1
            self.faceted_chunk(
                (center[0] + ox, center[1] + oy, z),
                (w * 0.5 * k * rng.uniform(0.9, 1.05), d * 0.5 * k * rng.uniform(0.9, 1.05), lh * 0.62),
                mats[i % len(mats)],
                top_mat=top_mat if last else None,
                sides=sides,
                rot_z=rot_z + rng.uniform(-0.25, 0.25),
                bevel=bevel,
                seed=seed + 11 * i,
                jag=jag,
            )
            tops.append((center[0] + ox, center[1] + oy, z + lh * 0.62))
        return tops

    def flared_trunk(
        self,
        base: tuple[float, float, float],
        top: tuple[float, float, float],
        r0: float,
        r1: float,
        mat: str,
        segs: int = 6,
        steps: int = 4,
        flare: float = 1.7,
        lobes: int = 3,
        bend: float = 0.10,
        seed: int = 0,
    ) -> list[Vector]:
        """Gnarled trunk whose first ring spreads into root buttresses. Returns the spine points."""
        rng = random.Random(seed)
        v0, v1 = Vector(base), Vector(top)
        axis = (v1 - v0).normalized()
        ex = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))).normalized()
        ey = axis.cross(ex).normalized()
        bx, by = rng.uniform(-1, 1) * bend, rng.uniform(-1, 1) * bend
        phase = rng.uniform(0, math.tau)
        rings, spine = [], []
        for s in range(steps + 1):
            u = s / steps
            c = v0.lerp(v1, u) + (ex * bx + ey * by) * math.sin(u * math.pi) * (v1 - v0).length
            spine.append(c)
            rad = r0 + (r1 - r0) * u
            spread = 1.0 + (flare - 1.0) * max(0.0, 1.0 - u * 3.2) ** 1.6
            ring = []
            for j in range(segs):
                a = j * math.tau / segs + s * 0.21
                lobe = 1.0 + 0.32 * max(0.0, math.cos(lobes * a + phase)) * (spread - 1.0) / max(flare - 1.0, 1e-3)
                rr = rad * spread * lobe * (1.0 + rng.uniform(-0.07, 0.07))
                p = c + (ex * math.cos(a) + ey * math.sin(a)) * rr
                ring.append((p.x, p.y, p.z))
            rings.append(ring)
        self.loft(rings, mat, cap_bot=False, cap_top=True)
        return spine

    def leaf_clump(
        self,
        center: tuple[float, float, float],
        radius: float,
        mat: str,
        lit_mat: str,
        flatten: float = 0.72,
        lit_threshold: float = 0.25,
        seed: int = 0,
        jitter: float = 0.3,
    ) -> None:
        """20-triangle faceted foliage mass; upward faces take the lit material.

        Each clump gets its own random orientation so neighbouring clumps never repeat one facet pattern.
        """
        rng = random.Random(seed)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=0, radius=1.0)
        spin = Euler((rng.uniform(0, math.tau), rng.uniform(0, math.tau), rng.uniform(0, math.tau))).to_matrix()
        idx = {}
        pos = {}
        for v in bm.verts:
            p = (spin @ v.co) * (1.0 + rng.uniform(-jitter, jitter))
            p.z *= flatten
            if p.z < -0.35:
                p.z = -0.35 + (p.z + 0.35) * 0.4  # flatter underside
            w = Vector(center) + p * radius
            idx[v.index] = self._add_v(w)
            pos[v.index] = w
        mi, ml = self._midx(mat), self._midx(lit_mat)
        for f in bm.faces:
            ids = [v.index for v in f.verts]
            a, b, c = (pos[i] for i in ids)
            n = (b - a).cross(c - a)
            up = n.normalized().z if n.length > 1e-9 else 0.0
            self._add_f([idx[i] for i in ids], ml if up > lit_threshold else mi)
        bm.free()

    def grass_fan(
        self,
        center: tuple[float, float, float],
        blades: int,
        height: float,
        width: float,
        mat: str,
        tip_mat: str | None = None,
        spread: float = 0.35,
        seed: int = 0,
    ) -> None:
        """Tapering blades fanned from one root; 2 triangles a blade (3 with a tip colour)."""
        rng = random.Random(seed)
        mi = self._midx(mat)
        ti = self._midx(tip_mat) if tip_mat else mi
        for b in range(blades):
            a = b * math.tau / blades + rng.uniform(-0.4, 0.4)
            h = height * rng.uniform(0.7, 1.1)
            lean = spread * rng.uniform(0.4, 1.0)
            dx, dy = math.cos(a), math.sin(a)
            px, py = -dy * width * 0.5, dx * width * 0.5
            x0, y0, z0 = center
            bl = self._add_v((x0 - px, y0 - py, z0))
            br = self._add_v((x0 + px, y0 + py, z0))
            mx, my, mz = x0 + dx * lean * h * 0.5, y0 + dy * lean * h * 0.5, z0 + h * 0.6
            ml = self._add_v((mx - px * 0.6, my - py * 0.6, mz))
            mr = self._add_v((mx + px * 0.6, my + py * 0.6, mz))
            tip = self._add_v((x0 + dx * lean * h, y0 + dy * lean * h, z0 + h))
            self._add_f([bl, br, mr, ml], mi)
            self._add_f([ml, mr, tip], ti)

    def arc_tube(
        self,
        p0: tuple[float, float, float],
        ctrl: tuple[float, float, float],
        p1: tuple[float, float, float],
        r0: float,
        r1: float,
        mat: str,
        segs: int = 5,
        steps: int = 5,
        end: float = 1.0,
        seed: int = 0,
    ) -> list[Vector]:
        """A tapering tube along a quadratic Bezier (ribs, arching roots): 2 x segs x steps + 2 x segs triangles.

        `end` < 1 stops the tube part-way along the curve (a broken rib). Returns the path points.
        """
        rng = random.Random(seed)
        a, c, b = Vector(p0), Vector(ctrl), Vector(p1)
        pts = [((1 - u) ** 2) * a + 2 * (1 - u) * u * c + (u ** 2) * b for u in (end * s / steps for s in range(steps + 1))]
        rings = []
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, steps)] - pts[max(i - 1, 0)]).normalized()
            ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
            ex = t.cross(ref).normalized()
            ey = t.cross(ex).normalized()
            rad = r0 + (r1 - r0) * i / steps
            rings.append([tuple(p + (ex * math.cos(j * math.tau / segs) + ey * math.sin(j * math.tau / segs))
                                * rad * (1 + rng.uniform(-0.08, 0.08))) for j in range(segs)])
        self.loft(rings, mat, cap_bot=True, cap_top=True)
        return pts

    def strip(
        self,
        path: list[tuple[float, float, float]],
        width: float,
        thickness: float,
        mat: str,
        side: tuple[float, float, float] = (1.0, 0.0, 0.0),
        taper: float = 1.0,
    ) -> None:
        """A thin closed ribbon along a path (falling water, streamers): 8 triangles a segment plus two caps.

        `side` is the ribbon's width direction; width scales linearly to width x taper at the path's end.
        """
        sv = Vector(side).normalized()
        n = len(path)
        rings = []
        for i, p in enumerate(path):
            pv = Vector(p)
            t = (Vector(path[min(i + 1, n - 1)]) - Vector(path[max(i - 1, 0)])).normalized()
            nrm = t.cross(sv).normalized()
            w = width * (1.0 + (taper - 1.0) * i / max(1, n - 1)) * 0.5
            h = thickness * 0.5
            rings.append([tuple(q) for q in (pv - sv * w - nrm * h, pv + sv * w - nrm * h,
                                             pv + sv * w + nrm * h, pv - sv * w + nrm * h)])
        self.loft(rings, mat, cap_bot=True, cap_top=True)

    def _plane_basis(self, normal: tuple[float, float, float]) -> tuple[Vector, Vector, Vector]:
        n = Vector(normal).normalized()
        u = Vector((0, 0, 1)).cross(n) if abs(n.z) < 0.9 else Vector((1, 0, 0))
        u.normalize()
        v = n.cross(u).normalized()  # u x v = n
        return u, v, n

    def flat_panel(
        self,
        center: tuple[float, float, float],
        normal: tuple[float, float, float],
        half: tuple[float, float],
        depth: float,
        mat: str,
        sides: int = 9,
        jag: float = 0.12,
        seed: int = 0,
    ) -> None:
        """An irregular dressed rock face: a flat ngon front that bevels back into the rock (3 x sides - 2 tris).

        The front is planar so decals can sit on it; the back ring flares 15% so it merges into a bluff.
        """
        rng = random.Random(seed)
        u, v, n = self._plane_basis(normal)
        c = Vector(center)
        front, back = [], []
        for j in range(sides):
            a = (j + rng.uniform(-0.2, 0.2)) * math.tau / sides
            r = 1.0 + rng.uniform(-jag, jag)
            off = u * (math.cos(a) * half[0] * r) + v * (math.sin(a) * half[1] * r)
            front.append(self._add_v(c + off))
            back.append(self._add_v(c + off * 1.15 - n * depth))
        mi = self._midx(mat)
        self._add_f(front, mi)
        for j in range(sides):
            jn = (j + 1) % sides
            self._add_f([back[j], back[jn], front[jn], front[j]], mi)

    def decal(
        self,
        origin: tuple[float, float, float],
        normal: tuple[float, float, float],
        outline: list[tuple[float, float]],
        mat: str,
        rot: float = 0.0,
        lift: float = 0.012,
    ) -> None:
        """A paint or soot mark on a flat face: a closed, nearly flat pyramid (2n - 2 triangles).

        Closed so normal recalculation keeps it facing out; its base sits just inside the face.
        """
        u, v, n = self._plane_basis(normal)
        cr, sr = math.cos(rot), math.sin(rot)
        o = Vector(origin)
        pts = [o + u * (x * cr - y * sr) + v * (x * sr + y * cr) - n * 0.004 for x, y in outline]
        base = [self._add_v(p) for p in pts]
        apex = self._add_v(sum(pts, Vector()) / len(pts) + n * lift)
        mi = self._midx(mat)
        self._add_f(base[::-1], mi)
        for j in range(len(base)):
            self._add_f([base[j], base[(j + 1) % len(base)], apex], mi)


def add_empty(name: str, location: tuple[float, float, float]) -> bpy.types.Object:
    """A marker empty (e.g. Interact, FX_Activate). Blender Z-up; the export converts to glTF Y-up."""
    obj = bpy.data.objects.new(name, None)
    obj.location = location
    bpy.context.scene.collection.objects.link(obj)
    return obj


def add_collider_box(name: str, center: tuple[float, float, float], size: tuple[float, float, float],
                     rot_z: float = 0.0) -> bpy.types.Object:
    """A box mesh named for Godot's import suffixes (e.g. Collider_1-convcolonly): collision only, never drawn."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z *= size[2]
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = center
    obj.rotation_euler = (0.0, 0.0, rot_z)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def export_set_piece(stage: bpy.types.Object, extras: list[bpy.types.Object], out_path: Path) -> None:
    """Export Stage_Main plus markers and colliders as sibling top-level nodes."""
    export_glb([stage] + extras, out_path)
