"""Build the 17-bone, skinned tribesman, V2 sculpted anatomy, baked Vertex-AO, and IK clips."""

import argparse
import math
import os
import sys

import bpy
from mathutils import Euler, Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree


def joint(side, x, y, z):
    return (side * x, y, z)


def make_armature():
    data = bpy.data.armatures.new("TribesmanSkeleton")
    armature = bpy.data.objects.new("TribesmanArmature", data)
    bpy.context.scene.collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    armature.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    def bone(name, head, tail, parent=None):
        edit_bone = data.edit_bones.new(name)
        edit_bone.head, edit_bone.tail = head, tail
        if parent:
            edit_bone.parent = data.edit_bones[parent]

    bone("Hips", (0, 0, 0.97), (0, 0, 1.10))
    bone("Spine", (0, 0, 1.10), (0, 0, 1.27), "Hips")
    bone("Chest", (0, 0, 1.27), (0, 0, 1.45), "Spine")
    bone("Neck", (0, 0, 1.45), (0, 0.02, 1.57), "Chest")
    bone("Head", (0, 0.02, 1.57), (0, 0.02, 1.86), "Neck")
    for side, label in [(1, "L"), (-1, "R")]:
        shoulder = joint(side, 0.192, 0.0, 1.430)
        elbow = joint(side, 0.372, 0.0, 1.166)
        wrist = joint(side, 0.458, 0.024, 0.869)
        knuckles = joint(side, 0.483, 0.033, 0.759)
        bone(f"UpperArm.{label}", shoulder, elbow, "Chest")
        bone(f"LowerArm.{label}", elbow, wrist, f"UpperArm.{label}")
        bone(f"Hand.{label}", wrist, knuckles, f"LowerArm.{label}")

        hip = joint(side, 0.131, 0.0, 0.94)
        knee = joint(side, 0.144, 0.016, 0.52)
        ankle = joint(side, 0.148, -0.015, 0.14)
        toe = joint(side, 0.148, 0.152, 0.065)
        bone(f"UpperLeg.{label}", hip, knee, "Hips")
        bone(f"LowerLeg.{label}", knee, ankle, f"UpperLeg.{label}")
        bone(f"Foot.{label}", ankle, toe, f"LowerLeg.{label}")

    bpy.ops.object.mode_set(mode="OBJECT")
    return armature


def material(name, color, roughness):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1.0)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Specular IOR Level"].default_value = 0.0
    return mat


def _torso_shape(chest_shelf=0.0, spine_groove=0.0, belly=0.0):
    def fn(angle):
        front = max(0.0, math.sin(angle))
        back = max(0.0, -math.sin(angle))
        side_sq = abs(math.cos(angle))
        pec_mound = chest_shelf * (front ** 1.4) * (0.65 + 0.35 * math.sin(2.0 * side_sq * math.pi * 0.5))
        sternum_indent = -chest_shelf * 0.25 * (front ** 6.0)
        groove = -spine_groove * (back ** 5.0)
        lat = 1.0 + 0.05 * side_sq * (1.0 - back * 0.3)
        return (lat, 1.0 + pec_mound + sternum_indent + groove + belly * (front ** 2.0), 0.0, 0.0)
    return fn


def _head_shape(brow_push=0.0, jaw_square=0.0, temple_pinch=0.0):
    def fn(angle):
        front = max(0.0, math.sin(angle))
        back = max(0.0, -math.sin(angle))
        ca = abs(math.cos(angle))
        sx = 1.0 - temple_pinch * (front ** 1.5) * (ca ** 1.2) + jaw_square * 0.12 * (front * ca)
        sy = 1.0 + brow_push * (front ** 2.2) + 0.06 * back
        return (sx, sy, 0.0, 0.0)
    return fn


def _limb_shape(front_bulge=0.0, back_bulge=0.0):
    def fn(angle):
        front = max(0.0, math.sin(angle))
        back = max(0.0, -math.sin(angle))
        return (1.0, 1.0 + front_bulge * (front ** 1.8) + back_bulge * (back ** 1.8), 0.0, 0.0)
    return fn


class SkinnedMesh:
    def __init__(self):
        self.vertices = []
        self.weights = []
        self.faces = []
        self.faces_uv = []
        self.face_materials = []
        self.materials = {
            "skin": material("Mat_Skin", (0.52, 0.28, 0.15), 0.92),
            "skin_shade": material("Mat_SkinShade", (0.41, 0.21, 0.11), 0.93),
            "trim": material("FactionTrim", (0.62, 0.20, 0.09), 0.94),
            "hair": material("Mat_Hair", (0.09, 0.052, 0.036), 0.98),
            "hide": material("Mat_Hide", (0.20, 0.103, 0.045), 0.96),
            "fur": material("Mat_Fur", (0.29, 0.19, 0.105), 0.98),
            "fur_dark": material("Mat_FurDark", (0.17, 0.11, 0.07), 0.98),
            "bone": material("Mat_Bone", (0.77, 0.66, 0.44), 0.93),
            "eye": material("Mat_EyeDark", (0.04, 0.025, 0.025), 0.88),
        }

    def _face(self, indices, uvs, surface):
        self.faces.append(indices)
        self.faces_uv.append(uvs)
        self.face_materials.append(surface)

    def _add_vertex(self, pos, weights):
        idx = len(self.vertices)
        self.vertices.append(Vector(pos))
        if isinstance(weights, str):
            self.weights.append({weights: 1.0})
        else:
            total = sum(weights.values())
            self.weights.append({k: v / total for k, v in weights.items()} if total > 0 else {})
        return idx

    def loft(self, profiles, surfaces, sides=8, axis=None, cap_bottom=True, cap_top=True, uv_scale=1.0):
        """Connect weighted rings into a closed anatomical mesh with world-scale UVs."""
        first = len(self.vertices)
        centers = [Vector(row[0]) for row in profiles]
        length = len(profiles)
        v_cum = [0.0]
        for i in range(1, length):
            v_cum.append(v_cum[-1] + (centers[i] - centers[i - 1]).length * uv_scale)
        ring_perims = []

        for i, row in enumerate(profiles):
            width, depth, weights = row[1], row[2], row[3]
            shape_fn = row[4] if len(row) > 4 else None
            direction = (Vector(axis) if axis else
                         (centers[min(i + 1, length - 1)] - centers[max(0, i - 1)]).normalized())
            if direction.length_squared < 1e-8:
                direction = Vector((0, 0, 1))
            if axis is not None and abs(axis[1]) > 0.95 and abs(axis[0]) < 0.05 and abs(axis[2]) < 0.05:
                right = Vector((1, 0, 0)) if direction.y > 0 else Vector((-1, 0, 0))
                forward = Vector((0, 0, 1))
            else:
                ref_fwd = Vector((0, 1, 0))
                if abs(ref_fwd.dot(direction)) > 0.96:
                    ref_fwd = Vector((1, 0, 0))
                right = ref_fwd.cross(direction).normalized()
                forward = direction.cross(right).normalized()

            ring_pts = []
            for side in range(sides):
                angle = (side + 0.5) * math.tau / sides
                lx = width * math.cos(angle)
                ly = depth * math.sin(angle)
                if shape_fn is not None:
                    mod = shape_fn(angle)
                    if isinstance(mod, (tuple, list)):
                        lx = lx * mod[0] + mod[2]
                        ly = ly * mod[1] + mod[3]
                    else:
                        lx *= mod
                        ly *= mod
                pt = centers[i] + right * lx + forward * ly
                ring_pts.append(pt)
                self._add_vertex(pt, weights)
            perim = sum((ring_pts[(s + 1) % sides] - ring_pts[s]).length for s in range(sides))
            ring_perims.append(max(0.05, perim * uv_scale))

        for i, surface in enumerate(surfaces):
            lower = first + i * sides
            upper = lower + sides
            v0, v1 = v_cum[i], v_cum[i + 1]
            p_avg = 0.5 * (ring_perims[i] + ring_perims[i + 1])
            for side in range(sides):
                nxt = (side + 1) % sides
                u0, u1 = (side / sides) * p_avg, ((side + 1) / sides) * p_avg
                self._face((lower + side, lower + nxt, upper + nxt, upper + side),
                           [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], surface)
        cap_uvs = [(0.5 + 0.25 * math.cos(side * math.tau / sides),
                    0.5 + 0.25 * math.sin(side * math.tau / sides)) for side in range(sides)]
        if cap_bottom:
            self._face(tuple(reversed(range(first, first + sides))), list(reversed(cap_uvs)), surfaces[0])
        if cap_top:
            top = first + (length - 1) * sides
            self._face(tuple(range(top, top + sides)), cap_uvs, surfaces[-1])

    def tube(self, profiles, surfaces, sides=8, axis=None):
        """Backwards-compatible tube helper delegating to anatomical loft."""
        self.loft(profiles, surfaces, sides=sides, axis=axis)

    def box_prism(self, center, half_extents, surface, weights, rot_euler=(0.0, 0.0, 0.0),
                  taper_top=(1.0, 1.0), uv_scale=1.0):
        hx, hy, hz = half_extents
        tx, ty = taper_top
        local_pts = [
            (-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
            (-hx * tx, -hy * ty, hz), (hx * tx, -hy * ty, hz), (hx * tx, hy * ty, hz), (-hx * tx, hy * ty, hz),
        ]
        rot = Euler(rot_euler, "XYZ").to_matrix()
        c = Vector(center)
        idx = [self._add_vertex(c + rot @ Vector(p), weights) for p in local_pts]
        w_uv = max(hx, hy) * 2.0 * uv_scale
        h_uv = hz * 2.0 * uv_scale
        for q in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            self._face(tuple(idx[k] for k in q), [(0, 0), (w_uv, 0), (w_uv, h_uv), (0, h_uv)], surface)

    def bake_vertex_ao(self, obj, ao_rays=24, max_dist=0.42):
        """Bake rest-pose hemisphere ambient occlusion into active COLOR_0 attribute."""
        mesh = obj.data
        depsgraph = bpy.context.evaluated_depsgraph_get()
        bvh = BVHTree.FromObject(obj, depsgraph)

        v_normals = [Vector((0, 0, 0)) for _ in mesh.vertices]
        for poly in mesh.polygons:
            n = poly.normal
            for vi in poly.vertices:
                v_normals[vi] += n
        for i, n in enumerate(v_normals):
            if n.length_squared > 1e-8:
                n.normalize()
            else:
                v_normals[i] = Vector((0, 0, 1))

        golden = math.pi * (3.0 - math.sqrt(5.0))
        hemi_dirs = []
        for k in range(ao_rays):
            z = (k + 0.5) / ao_rays
            r = math.sqrt(max(0.0, 1.0 - z * z))
            theta = golden * k
            hemi_dirs.append(Vector((r * math.cos(theta), r * math.sin(theta), z)))

        z_min = min((v.co.z for v in mesh.vertices), default=0.0)
        z_max = max((v.co.z for v in mesh.vertices), default=1.85)
        z_span = max(0.2, z_max - z_min)
        v_ao = [1.0] * len(mesh.vertices)

        for vi, v in enumerate(mesh.vertices):
            n = v_normals[vi]
            up_ref = Vector((1, 0, 0)) if abs(n.z) > 0.92 else Vector((0, 0, 1))
            t = up_ref.cross(n).normalized()
            b = n.cross(t).normalized()
            origin = v.co + n * 0.004
            occ = 0.0
            for hd in hemi_dirs:
                ray_dir = (t * hd.x + b * hd.y + n * hd.z).normalized()
                hit_loc, _hn, _hi, hit_dist = bvh.ray_cast(origin, ray_dir, max_dist)
                if hit_loc is not None and hit_dist < max_dist:
                    occ += (1.0 - hit_dist / max_dist) ** 1.35
            raw_vis = 1.0 - min(1.0, (occ / ao_rays) * 1.35)
            height_t = (v.co.z - z_min) / z_span
            sky_grad = 0.88 + 0.12 * height_t
            top_bias = 0.93 + 0.07 * max(0.0, n.z)
            v_ao[vi] = max(0.48, min(1.0, (0.48 + 0.52 * raw_vis) * sky_grad * top_bias))

        col_attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
        mesh.color_attributes.active_color = col_attr
        for poly in mesh.polygons:
            for loop_idx in poly.loop_indices:
                ao = v_ao[mesh.loops[loop_idx].vertex_index]
                r = min(1.0, ao)
                g = min(1.0, ao * (0.96 + 0.04 * ao))
                b = min(1.0, ao * (0.91 + 0.09 * ao))
                col_attr.data[loop_idx].color = (r, g, b, 1.0)

    def build(self, armature, bake_ao=True):
        obj = self.build_mesh("TribesmanMesh", bake_ao=bake_ao)
        groups = {bone.name: obj.vertex_groups.new(name=bone.name) for bone in armature.data.bones}
        for i, weights in enumerate(self.weights):
            for bone, weight in weights.items():
                if bone in groups and weight > 0.0:
                    groups[bone].add([i], weight, "REPLACE")
        obj.parent = armature
        deform = obj.modifiers.new("SkeletonDeform", "ARMATURE")
        deform.object = armature
        return obj.data

    def build_mesh(self, name, bake_ao=False):
        data = bpy.data.meshes.new(name)
        data.from_pydata([tuple(v) for v in self.vertices], [], self.faces)
        data.update()
        material_indices = {}
        for key, surface in self.materials.items():
            material_indices[key] = len(data.materials)
            data.materials.append(surface)
        uvs = data.uv_layers.new(name="UVMap")
        for face, surface, face_uvs in zip(data.polygons, self.face_materials, self.faces_uv):
            face.material_index = material_indices[surface]
            face.use_smooth = False
            for loop, uv in zip(face.loop_indices, face_uvs):
                uvs.data[loop].uv = uv
        used_indices = {p.material_index for p in data.polygons}
        for idx in range(len(data.materials) - 1, -1, -1):
            if idx not in used_indices:
                data.materials.pop(index=idx)
        obj = bpy.data.objects.new(name, data)
        bpy.context.scene.collection.objects.link(obj)
        if bake_ao:
            self.bake_vertex_ao(obj)
        return obj


def build_body(mesh):
    mesh.loft([
        ((0, 0.015, 0.66), 0.244, 0.188, "Hips", _torso_shape(belly=0.04)),
        ((0, 0.016, 0.79), 0.228, 0.178, "Hips", _torso_shape(belly=0.05)),
        ((0, 0.009, 0.94), 0.214, 0.156, "Hips", _torso_shape(spine_groove=0.08)),
        ((0, 0.002, 1.03), 0.168, 0.128, {"Hips": 0.62, "Spine": 0.38}, _torso_shape(spine_groove=0.08)),
        ((0, 0.002, 1.11), 0.172, 0.134, {"Hips": 0.22, "Spine": 0.78}, _torso_shape(spine_groove=0.09)),
        ((0, 0.006, 1.25), 0.204, 0.148, {"Spine": 0.36, "Chest": 0.64}, _torso_shape(chest_shelf=0.14, spine_groove=0.10)),
        ((0, 0.002, 1.42), 0.226, 0.140, "Chest", _torso_shape(chest_shelf=0.13, spine_groove=0.10)),
        ((0, 0.007, 1.50), 0.110, 0.094, {"Chest": 0.74, "Neck": 0.26}),
        ((0, 0.016, 1.59), 0.077, 0.075, {"Neck": 0.66, "Head": 0.34}),
    ], ["hide", "fur_dark", "hide", "trim", "hide", "hide", "skin", "skin"], sides=10)

    # Notched FactionTrim front tabard and bone clasp.
    mesh.loft([
        ((0.0, 0.205, 0.60), 0.058, 0.016, "Hips"),
        ((0.0, 0.198, 0.74), 0.098, 0.018, "Hips"),
        ((0.0, 0.172, 0.91), 0.118, 0.020, "Hips"),
        ((0.0, 0.144, 1.07), 0.110, 0.019, {"Hips": 0.55, "Spine": 0.45}),
    ], ["trim", "trim", "trim"], sides=6)
    mesh.box_prism((0.001, 0.148, 1.072), (0.044, 0.020, 0.036), "bone", {"Hips": 0.45, "Spine": 0.55})


def build_head(mesh):
    mesh.loft([
        ((0, 0.034, 1.555), 0.078, 0.084, "Head", _head_shape(jaw_square=0.6)),
        ((0, 0.048, 1.615), 0.102, 0.106, "Head", _head_shape(jaw_square=1.0, temple_pinch=0.10)),
        ((0, 0.032, 1.682), 0.124, 0.120, "Head", _head_shape(jaw_square=0.6, temple_pinch=0.14)),
        ((0, 0.026, 1.736), 0.128, 0.126, "Head", _head_shape(brow_push=0.14, temple_pinch=0.12)),
        ((0, 0.014, 1.798), 0.120, 0.120, "Head", _head_shape(brow_push=0.05)),
        ((0, 0.004, 1.852), 0.084, 0.090, "Head"),
    ], ["skin_shade", "skin", "skin", "skin", "skin"], sides=10)
    mesh.loft([
        ((0, -0.042, 1.675), 0.122, 0.092, "Head"),
        ((0, -0.022, 1.765), 0.138, 0.132, "Head"),
        ((0, -0.015, 1.845), 0.116, 0.114, "Head"),
        ((0, -0.031, 1.885), 0.068, 0.081, "Head"),
    ], ["hair", "hair", "hair"], sides=9)
    mesh.loft([
        ((0.018, -0.068, 1.856), 0.050, 0.052, "Head"),
        ((0.026, -0.088, 1.946), 0.034, 0.038, "Head"),
    ], ["hair"], sides=6)
    mesh.loft([
        ((0, 0.142, 1.646), 0.028, 0.022, "Head"),
        ((0, 0.162, 1.682), 0.028, 0.030, "Head"),
        ((0, 0.138, 1.732), 0.018, 0.020, "Head"),
    ], ["skin", "skin"], sides=5)
    for side in (-1, 1):
        mesh.loft([
            ((side * 0.034, 0.146, 1.722), 0.018, 0.015, "Head"),
            ((side * 0.092, 0.120, 1.732), 0.016, 0.014, "Head"),
        ], ["hair"], sides=5)
        mesh.loft([
            ((side * 0.038, 0.138, 1.698), 0.010, 0.009, "Head"),
            ((side * 0.078, 0.124, 1.701), 0.010, 0.009, "Head"),
        ], ["eye"], sides=5)
        mesh.box_prism((side * 0.124, 0.014, 1.688), (0.018, 0.026, 0.042), "skin_shade", "Head",
                       rot_euler=(0.0, side * 0.16, -side * 0.18))


def build_limbs(mesh):
    for side, label in [(1, "L"), (-1, "R")]:
        arm, forearm, hand = (f"{part}.{label}" for part in ("UpperArm", "LowerArm", "Hand"))
        mesh.loft([
            (joint(side, 0.162, 0.0, 1.472), 0.088, 0.092, {"Chest": 0.78, arm: 0.22}),
            (joint(side, 0.224, 0.0, 1.382), 0.096, 0.096, {"Chest": 0.30, arm: 0.70}),
            (joint(side, 0.282, 0.0, 1.298), 0.078, 0.078, arm, _limb_shape(front_bulge=0.10, back_bulge=0.06)),
            (joint(side, 0.341, 0.0, 1.211), 0.064, 0.062, {arm: 0.85, forearm: 0.15}),
            (joint(side, 0.372, 0.002, 1.166), 0.062, 0.060, {arm: 0.50, forearm: 0.50}),
            (joint(side, 0.388, 0.006, 1.112), 0.072, 0.068, {arm: 0.15, forearm: 0.85}),
            (joint(side, 0.422, 0.014, 0.994), 0.066, 0.062, forearm),
            (joint(side, 0.446, 0.021, 0.911), 0.052, 0.050, {forearm: 0.85, hand: 0.15}),
            (joint(side, 0.458, 0.024, 0.869), 0.046, 0.044, {forearm: 0.44, hand: 0.56}),
        ], ["fur", "skin", "skin", "skin", "skin", "hide", "hide", "trim"], sides=7)

        mesh.box_prism(joint(side, 0.469, 0.029, 0.807), (0.044, 0.050, 0.054), "skin", hand,
                       rot_euler=(0.05, 0.0, 0.0), taper_top=(0.82, 0.84))
        mesh.box_prism(joint(side, 0.435, 0.071, 0.821), (0.018, 0.022, 0.032), "skin_shade", hand,
                       rot_euler=(-0.55, side * 0.35, 0.0), taper_top=(0.75, 0.75))

        thigh, calf, foot = (f"{part}.{label}" for part in ("UpperLeg", "LowerLeg", "Foot"))
        mesh.loft([
            (joint(side, 0.126, 0.0, 0.955), 0.110, 0.110, {"Hips": 0.62, thigh: 0.38}),
            (joint(side, 0.132, 0.002, 0.790), 0.102, 0.104, thigh, _limb_shape(front_bulge=0.12)),
            (joint(side, 0.141, 0.010, 0.575), 0.080, 0.084, {thigh: 0.85, calf: 0.15}),
            (joint(side, 0.144, 0.015, 0.520), 0.076, 0.080, {thigh: 0.50, calf: 0.50}, _limb_shape(front_bulge=0.10)),
            (joint(side, 0.146, 0.009, 0.465), 0.082, 0.080, {thigh: 0.15, calf: 0.85}),
            (joint(side, 0.148, -0.004, 0.380), 0.084, 0.086, calf, _limb_shape(back_bulge=0.16)),
            (joint(side, 0.148, -0.011, 0.255), 0.068, 0.066, calf),
            (joint(side, 0.148, -0.015, 0.140), 0.060, 0.060, {calf: 0.52, foot: 0.48}),
        ], ["hide", "skin", "skin", "skin", "skin", "fur", "hide"], sides=7)

        c8 = math.cos(math.pi / 8.0)
        mesh.loft([
            (joint(side, 0.148, -0.048, 0.046 * c8), 0.068, 0.046, foot),
            (joint(side, 0.148, 0.025, 0.054 * c8), 0.074, 0.054, foot),
            (joint(side, 0.148, 0.115, 0.046 * c8), 0.080, 0.046, foot),
            (joint(side, 0.148, 0.185, 0.030 * c8), 0.058, 0.030, foot),
        ], ["hide", "hide", "hide"], sides=8, axis=(0, 1, 0))
        mesh.loft([
            (joint(side, 0.148, 0.000, 0.075), 0.066, 0.076, foot),
            (joint(side, 0.148, -0.014, 0.152), 0.068, 0.070, foot),
        ], ["fur"], sides=7)


def pose_rotation(pose_bone, pitch=0.0, lean=0.0, twist=0.0):
    rest = pose_bone.bone.matrix_local.to_quaternion()
    rotation = Euler((pitch, lean, twist), "XYZ").to_quaternion()
    pose_bone.rotation_quaternion = rest.inverted() @ rotation @ rest


def _apply_spine_hunch(armature, hunch):
    if hunch:
        spine = armature.pose.bones["Spine"]
        pose = spine.rotation_quaternion.copy()
        pose_rotation(spine, pitch=hunch)
        spine.rotation_quaternion = spine.rotation_quaternion @ pose


def _smoothstep(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def _ease_out(t):
    t = max(0.0, min(1.0, t))
    return 1.0 - (1.0 - t) ** 3


def _ease_in(t):
    t = max(0.0, min(1.0, t))
    return t * t * t


def _lerp(a, b, t):
    return a + (b - a) * t


def _piecewise(t, keys):
    if t <= keys[0][0]:
        return keys[0][1]
    for i in range(len(keys) - 1):
        t0, v0, mode = keys[i]
        t1, v1, _ = keys[i + 1]
        if t <= t1:
            u = (t - t0) / max(1e-6, t1 - t0)
            if mode == "ease_in":
                w = _ease_in(u)
            elif mode == "ease_out":
                w = _ease_out(u)
            elif mode == "linear":
                w = u
            elif mode == "hold":
                w = 0.0
            else:
                w = _smoothstep(u)
            return v0 + (v1 - v0) * w
    return keys[-1][1]


def _reset_pose(armature):
    for pose_bone in armature.pose.bones:
        pose_bone.rotation_mode = "QUATERNION"
        pose_rotation(pose_bone)


def _finalize_action(armature, action):
    data = armature.animation_data
    slot = data.action_slot
    data.action = None
    track = data.nla_tracks.new()
    track.name = action.name
    strip = track.strips.new(action.name, 1, action)
    strip.action_slot = slot


def _insert_frame(armature, hips, shift, y_offset, bob, frame, hunch=0.0):
    hips.location = hips.bone.matrix_local.to_quaternion().inverted() @ Vector((shift, y_offset, bob))
    hips.keyframe_insert(data_path="location", frame=frame)
    _apply_spine_hunch(armature, hunch)
    for pose_bone in armature.pose.bones:
        pose_bone.keyframe_insert(data_path="rotation_quaternion", frame=frame)


def _basis_from_dir_bend(dir_vec, bend_vec):
    z_col = (-dir_vec).normalized()
    x_col = bend_vec.cross(z_col)
    if x_col.length_squared < 1e-8:
        x_col = Vector((1, 0, 0))
    else:
        x_col.normalize()
    y_col = z_col.cross(x_col).normalized()
    return Matrix((x_col, y_col, z_col)).transposed()


class RigSolver:
    """Computes armature-space rotations and analytical 2-bone Foot-Lock IK."""

    def __init__(self, armature):
        self.armature = armature
        self.bones = armature.pose.bones
        self.rest_q = {}
        self.rest_head = {}
        for pb in self.bones:
            pb.rotation_mode = "QUATERNION"
            self.rest_q[pb.name] = pb.bone.matrix_local.to_quaternion()
            self.rest_head[pb.name] = pb.bone.head_local.copy()

        self.leg_data = {}
        for side, label in [(1, "L"), (-1, "R")]:
            up, lo, ft = f"UpperLeg.{label}", f"LowerLeg.{label}", f"Foot.{label}"
            v1 = self.rest_head[lo] - self.rest_head[up]
            v2 = self.rest_head[ft] - self.rest_head[lo]
            self.leg_data[label] = {
                "side": side, "up": up, "lo": lo, "ft": ft,
                "L1": v1.length, "L2": v2.length,
                "M1_rest_inv": _basis_from_dir_bend(v1, Vector((0, 1, 0))).inverted(),
                "M2_rest_inv": _basis_from_dir_bend(v2, Vector((0, 1, 0))).inverted(),
            }
        self.world_delta = {b: Quaternion() for b in self.rest_q}
        self._assigned = set()
        self._hips_offset = Vector((0, 0, 0))
        self._bone_order = [
            "Hips", "Spine", "Chest", "Neck", "Head",
            "UpperArm.L", "LowerArm.L", "Hand.L",
            "UpperArm.R", "LowerArm.R", "Hand.R",
            "UpperLeg.L", "LowerLeg.L", "Foot.L",
            "UpperLeg.R", "LowerLeg.R", "Foot.R",
        ]

    def reset(self):
        for b in self.world_delta:
            self.world_delta[b] = Quaternion()
        self._assigned.clear()
        self._hips_offset = Vector((0, 0, 0))
        self.bones["Hips"].location = Vector((0, 0, 0))

    def _effective_parent_delta(self, pb):
        cur = pb.parent
        while cur is not None:
            if cur.name in self._assigned:
                return self.world_delta[cur.name]
            cur = cur.parent
        return Quaternion()

    def set_bone_euler(self, name, pitch=0.0, lean=0.0, twist=0.0, additive=False):
        q_euler = Euler((pitch, lean, twist), "XYZ").to_quaternion()
        pb = self.bones[name]
        if additive and pb.parent is not None:
            self.world_delta[name] = self._effective_parent_delta(pb) @ q_euler
        else:
            self.world_delta[name] = q_euler
        self._assigned.add(name)

    def set_chain_euler(self, name, pitch=0.0, lean=0.0, twist=0.0):
        self.set_bone_euler(name, pitch, lean, twist, additive=True)

    def set_hips(self, shift_x=0.0, fwd_y=0.0, bob_z=0.0, pitch=0.0, lean=0.0, twist=0.0):
        self.world_delta["Hips"] = Euler((pitch, lean, twist), "XYZ").to_quaternion()
        self._assigned.add("Hips")
        self.bones["Hips"].location = self.rest_q["Hips"].inverted() @ Vector((shift_x, fwd_y, bob_z))
        self._hips_offset = Vector((shift_x, fwd_y, bob_z))

    def solve_leg_ik(self, label, foot_pos_xy, foot_lift_z=0.0, foot_pitch=0.0,
                     foot_roll=0.0, foot_yaw=0.0, knee_out=0.16):
        ld = self.leg_data[label]
        side = ld["side"]
        up, lo, ft = ld["up"], ld["lo"], ld["ft"]
        hips_q = self.world_delta["Hips"]
        hip_rel = self.rest_head[up] - self.rest_head["Hips"]
        H = self.rest_head["Hips"] + self._hips_offset + (hips_q @ hip_rel)

        q_foot = Euler((foot_pitch, foot_roll, foot_yaw), "XYZ").to_quaternion()
        heel_z = (q_foot @ Vector((0, -0.045, -0.140))).z
        toe_z = (q_foot @ Vector((0, 0.205, -0.140))).z
        ankle_z = -min(heel_z, toe_z) + max(0.0, foot_lift_z)

        F = Vector((foot_pos_xy[0], foot_pos_xy[1], ankle_z))
        D = F - H
        L1, L2 = ld["L1"], ld["L2"]
        d = max(0.12, min(0.992 * (L1 + L2), D.length))
        u = D.normalized()
        F_clamped = H + u * d

        cos_a = max(-1.0, min(1.0, (L1 * L1 + d * d - L2 * L2) / (2.0 * L1 * d)))
        alpha = math.acos(cos_a)
        pole_hint = Vector((side * knee_out, math.cos(foot_yaw), 0.0)).normalized()
        bend_dir = pole_hint - u * pole_hint.dot(u)
        if bend_dir.length_squared < 1e-6:
            bend_dir = Vector((side * 0.2, 1.0, 0.0))
        bend_dir.normalize()

        K = H + u * (L1 * cos_a) + bend_dir * (L1 * math.sin(alpha))
        t_dir = (K - H).normalized()
        s_dir = (F_clamped - K).normalized()

        self.world_delta[up] = (_basis_from_dir_bend(t_dir, bend_dir) @ ld["M1_rest_inv"]).to_quaternion()
        self.world_delta[lo] = (_basis_from_dir_bend(s_dir, bend_dir) @ ld["M2_rest_inv"]).to_quaternion()
        self.world_delta[ft] = q_foot
        self._assigned.update((up, lo, ft))

    def solve_leg_world_targets(self, label, knee_pos, ankle_pos, foot_world_q, bend_hint=None):
        ld = self.leg_data[label]
        up, lo, ft = ld["up"], ld["lo"], ld["ft"]
        hips_q = self.world_delta["Hips"]
        H = self.rest_head["Hips"] + self._hips_offset + (hips_q @ (self.rest_head[up] - self.rest_head["Hips"]))

        t_dir = knee_pos - H
        if t_dir.length_squared < 1e-6:
            t_dir = Vector((0, 1, -1))
        t_dir.normalize()
        K_actual = H + t_dir * ld["L1"]

        s_dir = ankle_pos - K_actual
        if s_dir.length_squared < 1e-6:
            s_dir = Vector((0, -1, 0))
        s_dir.normalize()

        bh = bend_hint if bend_hint is not None else Vector((ld["side"] * 0.2, 1.0, 0.35)).normalized()
        self.world_delta[up] = (_basis_from_dir_bend(t_dir, bh) @ ld["M1_rest_inv"]).to_quaternion()
        self.world_delta[lo] = (_basis_from_dir_bend(s_dir, bh) @ ld["M2_rest_inv"]).to_quaternion()
        self.world_delta[ft] = foot_world_q
        self._assigned.update((up, lo, ft))

    def resolve_unassigned(self):
        for bname in self._bone_order:
            if bname not in self._assigned:
                pb = self.bones[bname]
                if pb.parent is not None:
                    self.world_delta[bname] = self.world_delta[pb.parent.name]
                self._assigned.add(bname)

    def apply_and_keyframe(self, frame, hunch=0.0):
        for pb in self.bones:
            q_world = self.world_delta[pb.name]
            q_parent = self.world_delta[pb.parent.name] if pb.parent is not None else Quaternion()
            q_rest = self.rest_q[pb.name]
            pb.rotation_quaternion = q_rest.inverted() @ q_parent.inverted() @ q_world @ q_rest
        _apply_spine_hunch(self.armature, hunch)
        for pb in self.bones:
            pb.keyframe_insert(data_path="rotation_quaternion", frame=frame)
        self.bones["Hips"].keyframe_insert(data_path="location", frame=frame)


def _bake_clip(armature, name, cyclic, frames, step_fn, step=1, auto_inherit=True, hunch=0.0):
    data = armature.animation_data
    action = bpy.data.actions.new(name)
    action.use_cyclic = cyclic
    data.action = action
    solver = RigSolver(armature)
    for f in range(0, frames + 1, step):
        t = (f % frames) / frames if cyclic else (f / frames)
        solver.reset()
        step_fn(solver, t)
        if auto_inherit:
            solver.resolve_unassigned()
        solver.apply_and_keyframe(f + 1, hunch=hunch)
    _finalize_action(armature, action)


def _anim_idle(s, t):
    ph = t * math.tau
    breath = math.sin(ph)
    sway = math.sin(ph * 0.5)
    s.set_hips(shift_x=0.014 * math.sin(ph), fwd_y=-0.01, bob_z=-0.032 + 0.010 * breath,
               lean=0.025 * math.sin(ph), twist=-0.10 + 0.03 * sway)
    s.set_chain_euler("Spine", pitch=-0.03 + 0.02 * breath)
    s.set_chain_euler("Chest", pitch=-0.04 + 0.035 * breath, twist=0.06 - 0.03 * sway)
    s.set_chain_euler("Neck", pitch=0.03)
    s.set_chain_euler("Head", pitch=-0.02 - 0.02 * breath, twist=0.08 * math.sin(ph * 0.5 + 0.6))
    s.solve_leg_ik("L", (0.165, 0.045), foot_yaw=-0.14)
    s.solve_leg_ik("R", (-0.165, -0.045), foot_yaw=0.16)
    s.set_chain_euler("UpperArm.L", pitch=0.14 + 0.03 * breath, lean=-0.08, twist=-0.12)
    s.set_chain_euler("LowerArm.L", pitch=0.38 + 0.04 * breath)
    s.set_chain_euler("Hand.L", lean=-0.06)
    s.set_chain_euler("UpperArm.R", pitch=0.08 - 0.02 * breath, lean=0.10, twist=0.10)
    s.set_chain_euler("LowerArm.R", pitch=0.44 + 0.03 * breath)
    s.set_chain_euler("Hand.R", lean=0.05)


def _anim_walk_gait(s, t, stride=0.34, lift_h=0.105, guard=False):
    ph = t * math.tau
    bob = -0.055 + 0.036 * abs(math.cos(ph))
    shift = 0.026 * math.sin(ph)
    s.set_hips(shift_x=shift, fwd_y=0.0, bob_z=bob, pitch=-0.04, lean=0.045 * math.sin(ph), twist=0.11 * math.cos(ph))
    s.set_chain_euler("Spine", pitch=-0.05, twist=-0.06 * math.cos(ph))
    s.set_chain_euler("Chest", pitch=-0.06, twist=-0.15 * math.cos(ph) if not guard else -0.08 * math.cos(ph))
    s.set_chain_euler("Head", pitch=0.08, twist=0.06 * math.cos(ph))

    for label, side, offset in [("L", 1, 0.0), ("R", -1, math.pi)]:
        u = (t + offset / math.tau) % 1.0
        if u < 0.55:
            su = u / 0.55
            fy = stride * (1.0 - 2.0 * su)
            fz = 0.0
            fpitch = 0.24 * (1.0 - _ease_out(min(1.0, su / 0.22))) - 0.22 * _ease_in(max(0.0, (su - 0.72) / 0.28))
        else:
            sw = (u - 0.55) / 0.45
            fy = -stride + 2.0 * stride * _smoothstep(sw)
            fz = lift_h * math.sin(sw * math.pi)
            fpitch = -0.22 * (1.0 - sw) + 0.26 * sw
        s.solve_leg_ik(label, (side * 0.155, fy), foot_lift_z=fz, foot_pitch=fpitch, foot_yaw=-side * 0.06)

    if not guard:
        swing_l = math.cos(ph)
        swing_r = -swing_l
        s.set_chain_euler("UpperArm.L", pitch=-0.42 * swing_l, lean=-0.05)
        s.set_chain_euler("LowerArm.L", pitch=0.30 + 0.22 * max(0.0, -swing_l))
        s.set_chain_euler("UpperArm.R", pitch=-0.42 * swing_r, lean=0.05)
        s.set_chain_euler("LowerArm.R", pitch=0.30 + 0.22 * max(0.0, -swing_r))
    else:
        sway = 0.06 * math.cos(ph)
        # Tuck shield arm cleanly across front-left chest with buckler facing forward (~10 deg upward cant).
        s.set_chain_euler("UpperArm.L", pitch=0.36 + sway, lean=0.08, twist=-0.26)
        s.set_chain_euler("LowerArm.L", pitch=0.66)
        s.set_chain_euler("Hand.L", pitch=-0.18)
        # Keep weapon arm grounded and forward-balanced so spears stand crisp and clear the ground.
        s.set_chain_euler("UpperArm.R", pitch=0.20 - sway, lean=0.10, twist=0.08)
        s.set_chain_euler("LowerArm.R", pitch=0.62)
        s.set_chain_euler("Hand.R", pitch=-0.06, lean=0.04)


def _anim_guard_idle(s, t):
    ph = t * math.tau
    b = math.sin(ph)
    s.set_hips(shift_x=-0.02, fwd_y=-0.02, bob_z=-0.095 + 0.012 * b, pitch=-0.08, twist=-0.32 + 0.02 * b)
    s.set_chain_euler("Spine", pitch=-0.06, twist=0.08)
    s.set_chain_euler("Chest", pitch=-0.08 + 0.025 * b, twist=0.14)
    s.set_chain_euler("Neck", pitch=0.04)
    s.set_chain_euler("Head", pitch=0.10 - 0.02 * b, twist=0.12)
    s.solve_leg_ik("L", (0.18, 0.17), foot_yaw=-0.12)
    s.solve_leg_ik("R", (-0.19, -0.17), foot_yaw=0.35)
    s.set_chain_euler("UpperArm.L", pitch=0.38 + 0.03 * b, lean=0.08, twist=-0.26)
    s.set_chain_euler("LowerArm.L", pitch=0.68 + 0.03 * b)
    s.set_chain_euler("Hand.L", pitch=-0.18)
    s.set_chain_euler("UpperArm.R", pitch=0.18 - 0.02 * b, lean=0.10, twist=0.08)
    s.set_chain_euler("LowerArm.R", pitch=0.62 + 0.03 * b)
    s.set_chain_euler("Hand.R", pitch=-0.06, lean=0.04)


def _anim_run(s, t):
    ph = t * math.tau
    bob = -0.095 + 0.065 * abs(math.cos(ph))
    s.set_hips(shift_x=0.022 * math.sin(ph), fwd_y=0.02, bob_z=bob, pitch=-0.16, lean=0.05 * math.sin(ph), twist=0.16 * math.cos(ph))
    s.set_chain_euler("Spine", pitch=-0.10, twist=-0.09 * math.cos(ph))
    s.set_chain_euler("Chest", pitch=-0.10, twist=-0.22 * math.cos(ph))
    s.set_chain_euler("Head", pitch=0.22, twist=0.10 * math.cos(ph))

    stride = 0.48
    for label, side, offset in [("L", 1, 0.0), ("R", -1, math.pi)]:
        u = (t + offset / math.tau) % 1.0
        if u < 0.42:
            su = u / 0.42
            fy = stride * (1.0 - 2.0 * su)
            fz = 0.0
            fpitch = 0.18 * (1.0 - min(1.0, su / 0.25)) - 0.36 * max(0.0, (su - 0.6) / 0.4)
        else:
            sw = (u - 0.42) / 0.58
            fy = -stride + 2.0 * stride * _smoothstep(sw)
            fz = 0.22 * math.sin(sw * math.pi)
            fpitch = -0.36 * (1.0 - sw) + 0.22 * sw
        s.solve_leg_ik(label, (side * 0.15, fy), foot_lift_z=fz, foot_pitch=fpitch, foot_yaw=-side * 0.04)

    swing_l = math.cos(ph)
    s.set_chain_euler("UpperArm.L", pitch=-0.82 * swing_l + 0.15, lean=-0.08)
    s.set_chain_euler("LowerArm.L", pitch=1.12 + 0.24 * max(0.0, -swing_l))
    s.set_chain_euler("UpperArm.R", pitch=0.82 * swing_l + 0.15, lean=0.08)
    s.set_chain_euler("LowerArm.R", pitch=1.12 + 0.24 * max(0.0, swing_l))


def _anim_attack(s, t):
    coil = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.30, 1.0, "ease_in"), (0.50, -1.0, "hold"), (0.56, -1.0, "ease_in_out"), (1.0, 0.0, "linear")])
    fwd = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.30, -0.08, "ease_in"), (0.50, 0.22, "hold"), (0.56, 0.22, "ease_in_out"), (1.0, 0.0, "linear")])
    bob = _piecewise(t, [(0.0, -0.05, "ease_out"), (0.30, -0.08, "ease_in"), (0.50, -0.12, "hold"), (0.56, -0.12, "ease_in_out"), (1.0, -0.05, "linear")])
    lunge = max(0.0, -coil)
    s.set_hips(shift_x=0.02, fwd_y=fwd, bob_z=bob, pitch=-0.06 + 0.08 * max(0.0, coil), twist=-0.42 * coil)
    s.set_chain_euler("Spine", pitch=-0.04 + 0.08 * max(0.0, coil), twist=-0.16 * coil)
    s.set_chain_euler("Chest", pitch=-0.05 + 0.12 * max(0.0, coil), twist=-0.28 * coil)
    s.set_chain_euler("Neck", pitch=0.04)
    s.set_chain_euler("Head", pitch=0.08, twist=0.44 * coil)
    l_fwd = 0.14 + max(0.0, fwd) * 0.78
    l_lift = 0.07 * math.sin(max(0.0, min(1.0, (t - 0.26) / 0.26)) * math.pi) if 0.26 <= t <= 0.52 else 0.0
    s.solve_leg_ik("L", (0.18, l_fwd), foot_lift_z=l_lift, foot_yaw=-0.10)
    s.solve_leg_ik("R", (-0.19, -0.18), foot_pitch=-0.15 * max(0.0, fwd * 4.0), foot_yaw=0.30)
    s.set_chain_euler("UpperArm.R", pitch=0.42 - 0.85 * max(0.0, coil) + 1.05 * lunge, lean=0.16 * max(0.0, coil), twist=0.22 * coil)
    s.set_chain_euler("LowerArm.R", pitch=_piecewise(t, [(0.0, 0.62, "ease_out"), (0.30, 1.34, "ease_in"), (0.50, 0.16, "hold"), (0.56, 0.16, "ease_in_out"), (1.0, 0.62, "linear")]))
    if lunge > 0.02:
        hand_q = Quaternion(Vector((1, 0, 0)), 0.68)
        s.world_delta["Hand.R"] = s.world_delta["LowerArm.R"].slerp(hand_q, min(1.0, lunge * 1.15))
        s._assigned.add("Hand.R")
    s.set_chain_euler("UpperArm.L", pitch=0.55 + 0.22 * coil, lean=-0.14, twist=-0.24)
    s.set_chain_euler("LowerArm.L", pitch=0.88 + 0.18 * coil)


def _anim_work(s, t):
    ph = t * math.tau
    alt = math.sin(ph)
    r_ext = max(0.0, alt) ** 1.35
    l_ext = max(0.0, -alt) ** 1.35
    s.set_hips(shift_x=0.02 * alt, fwd_y=0.03 * (r_ext + l_ext), bob_z=-0.08 - 0.05 * (r_ext + l_ext),
               pitch=-0.10, twist=-0.22 * alt)
    s.set_chain_euler("Spine", pitch=-0.08, twist=-0.12 * alt)
    s.set_chain_euler("Chest", pitch=-0.10, twist=-0.24 * alt)
    s.set_chain_euler("Neck", pitch=0.08)
    s.set_chain_euler("Head", pitch=0.14, twist=0.34 * alt)
    s.solve_leg_ik("L", (0.19, 0.14), foot_yaw=-0.14)
    s.solve_leg_ik("R", (-0.19, -0.14), foot_yaw=0.22)
    s.set_chain_euler("UpperArm.R", pitch=0.38 + 1.24 * r_ext - 0.25 * l_ext, lean=0.12 - 0.08 * r_ext, twist=-0.10 * r_ext)
    s.set_chain_euler("LowerArm.R", pitch=1.42 - 1.24 * r_ext)
    s.set_chain_euler("UpperArm.L", pitch=0.38 + 1.24 * l_ext - 0.25 * r_ext, lean=-0.12 + 0.08 * l_ext, twist=0.10 * l_ext)
    s.set_chain_euler("LowerArm.L", pitch=1.42 - 1.24 * l_ext)


def _anim_hit(s, t):
    env = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.28, 1.0, "ease_in_out"), (1.0, 0.0, "linear")])
    trail = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.36, 1.0, "ease_in_out"), (1.0, 0.0, "linear")])
    s.set_hips(shift_x=0.04 * env, fwd_y=-0.13 * env, bob_z=-0.04 - 0.12 * env, pitch=0.24 * env, twist=-0.26 * env)
    s.set_chain_euler("Spine", pitch=0.26 * env)
    s.set_chain_euler("Chest", pitch=0.34 * env, twist=-0.32 * env)
    s.set_chain_euler("Neck", pitch=0.16 * env)
    s.set_chain_euler("Head", pitch=0.28 * env, twist=0.26 * env)
    r_step = -0.08 - 0.18 * env
    r_lift = 0.06 * math.sin(min(1.0, t / 0.45) * math.pi) if t <= 0.45 else 0.0
    s.solve_leg_ik("L", (0.17, 0.09), foot_yaw=-0.14)
    s.solve_leg_ik("R", (-0.19, r_step), foot_lift_z=r_lift, foot_yaw=0.22)
    s.set_chain_euler("UpperArm.L", pitch=0.25 + 0.85 * env, lean=-0.10 - 0.62 * env, twist=-0.35 * env)
    s.set_chain_euler("LowerArm.L", pitch=0.40 + 0.68 * trail)
    s.set_chain_euler("Hand.L", pitch=-0.32 * trail)
    s.set_chain_euler("UpperArm.R", pitch=0.20 + 0.65 * env, lean=0.10 + 0.72 * env, twist=0.35 * env)
    s.set_chain_euler("LowerArm.R", pitch=0.40 + 0.75 * trail)
    s.set_chain_euler("Hand.R", pitch=-0.36 * trail)


def _anim_death(s, t):
    flinch = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.18, 1.0, "ease_in_out"), (0.42, 0.0, "linear")])
    kneel = _smoothstep(min(1.0, t / 0.46))
    topple = _smoothstep(max(0.0, min(1.0, (t - 0.42) / 0.44)))
    bounce = math.sin(max(0.0, min(1.0, (t - 0.84) / 0.16)) * math.pi) * 0.025

    bob_z = -0.06 * flinch - 0.45 * kneel - 0.31 * topple - bounce
    fwd_y = -0.06 * flinch + 0.10 * kneel + 0.22 * topple
    s.set_hips(shift_x=-0.05 * topple, fwd_y=fwd_y, bob_z=bob_z,
               pitch=0.16 * flinch - 0.34 * kneel - 1.12 * topple,
               lean=-0.32 * topple, twist=-0.22 * flinch + 0.28 * topple)
    s.set_chain_euler("Spine", pitch=0.14 * flinch - 0.28 * kneel + 0.22 * topple)
    s.set_chain_euler("Chest", pitch=0.18 * flinch - 0.32 * kneel + 0.28 * topple, twist=0.15 * topple)
    s.set_chain_euler("Neck", pitch=-0.10 * kneel + 0.12 * topple)
    s.set_chain_euler("Head", pitch=0.22 * flinch - 0.22 * kneel + 0.15 * topple, twist=0.68 * topple)

    k_l = Vector((0.18, 0.14 - 0.08 * topple, 0.48 - 0.41 * kneel + 0.04 * topple))
    a_l = Vector((0.18, -0.24 * kneel - 0.22 * topple, 0.14 - 0.06 * kneel))
    f_l_q = Euler((-1.40 * kneel - 0.12 * topple, 0.0, -0.18 * topple), "XYZ").to_quaternion()
    k_r = Vector((-0.18, 0.06 - 0.06 * topple, 0.48 - 0.41 * kneel + 0.04 * topple))
    a_r = Vector((-0.20, -0.30 * kneel - 0.22 * topple, 0.14 - 0.06 * kneel))
    f_r_q = Euler((-1.40 * kneel - 0.12 * topple, 0.0, 0.22 * topple), "XYZ").to_quaternion()
    s.solve_leg_world_targets("L", k_l, a_l, f_l_q, bend_hint=Vector((0.25, 1.0, 0.25)).normalized())
    s.solve_leg_world_targets("R", k_r, a_r, f_r_q, bend_hint=Vector((-0.25, 1.0, 0.25)).normalized())

    s.set_chain_euler("UpperArm.L", pitch=0.70 * flinch + 0.35 * kneel + 1.15 * topple,
                      lean=-0.25 * flinch - 0.48 * topple, twist=-0.30 * flinch)
    s.set_chain_euler("LowerArm.L", pitch=1.15 * flinch + 0.35 * (1.0 - topple) + 0.22 * topple)
    s.set_chain_euler("UpperArm.R", pitch=0.65 * flinch + 0.30 * kneel + 0.95 * topple,
                      lean=0.25 * flinch + 0.62 * topple, twist=0.25 * flinch)
    s.set_chain_euler("LowerArm.R", pitch=1.10 * flinch + 0.30 * (1.0 - topple) + 0.28 * topple)


def _anim_wounded(s, t):
    ph = t * math.tau
    breath = math.sin(ph)
    s.set_hips(shift_x=0.015 * breath, fwd_y=-0.03, bob_z=-0.36 + 0.014 * breath,
               pitch=-0.14, lean=0.04 * breath, twist=0.06)
    s.set_chain_euler("Spine", pitch=-0.34, twist=-0.05)
    s.set_chain_euler("Chest", pitch=-0.30 - 0.06 * breath, twist=0.06 * breath)
    s.set_chain_euler("Neck", pitch=-0.08)
    s.set_chain_euler("Head", pitch=-0.14 + 0.06 * breath, twist=-0.08)
    s.solve_leg_ik("L", (0.17, 0.24), foot_pitch=0.0, foot_yaw=-0.14)
    s.solve_leg_ik("R", (-0.17, -0.22), foot_pitch=-0.82, foot_yaw=0.10)
    s.set_chain_euler("UpperArm.L", pitch=0.68, lean=-0.18, twist=-0.26)
    s.set_chain_euler("LowerArm.L", pitch=1.05 + 0.04 * breath)
    s.set_chain_euler("UpperArm.R", pitch=0.52, lean=0.12)
    s.set_chain_euler("LowerArm.R", pitch=0.82)


def _anim_heavy_cleave(s, t):
    raise_amt = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.34, 1.0, "ease_in"), (0.48, -0.75, "hold"), (0.68, -0.75, "ease_in_out"), (1.0, 0.0, "linear")])
    bob = _piecewise(t, [(0.0, -0.04, "ease_out"), (0.34, 0.01, "ease_in"), (0.48, -0.21, "hold"), (0.68, -0.21, "ease_in_out"), (1.0, -0.04, "linear")])
    fwd = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.34, -0.09, "ease_in"), (0.48, 0.18, "hold"), (0.68, 0.18, "ease_in_out"), (1.0, 0.0, "linear")])
    s.set_hips(fwd_y=fwd, bob_z=bob, pitch=-0.08 + 0.20 * raise_amt, twist=0.22 * raise_amt)
    s.set_chain_euler("Spine", pitch=-0.14 + 0.30 * raise_amt)
    s.set_chain_euler("Chest", pitch=-0.20 + 0.35 * raise_amt, twist=0.28 * raise_amt)
    s.set_chain_euler("Neck", pitch=0.10)
    s.set_chain_euler("Head", pitch=0.14 - 0.18 * raise_amt)
    s.solve_leg_ik("L", (0.20, 0.18), foot_yaw=-0.14)
    s.solve_leg_ik("R", (-0.20, -0.16), foot_yaw=0.24)
    s.set_chain_euler("UpperArm.R", pitch=1.10 + 1.35 * raise_amt, lean=0.14, twist=-0.15)
    s.set_chain_euler("LowerArm.R", pitch=0.60 + 0.45 * max(0.0, raise_amt))
    s.set_chain_euler("UpperArm.L", pitch=0.95 + 1.10 * raise_amt, lean=-0.22, twist=-0.25)
    s.set_chain_euler("LowerArm.L", pitch=0.75 + 0.30 * max(0.0, raise_amt))


def _anim_heavy_cleave_1h(s, t):
    wind = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.34, 1.0, "ease_in"), (0.48, -1.0, "hold"), (0.66, -1.0, "ease_in_out"), (1.0, 0.0, "linear")])
    fwd = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.34, -0.07, "ease_in"), (0.48, 0.20, "hold"), (0.66, 0.20, "ease_in_out"), (1.0, 0.0, "linear")])
    bob = _piecewise(t, [(0.0, -0.05, "ease_out"), (0.34, -0.02, "ease_in"), (0.48, -0.17, "hold"), (0.66, -0.17, "ease_in_out"), (1.0, -0.05, "linear")])
    slash = max(0.0, -wind)
    coil = max(0.0, wind)
    s.set_hips(shift_x=-0.04 * slash, fwd_y=fwd, bob_z=bob, pitch=-0.08 - 0.14 * slash + 0.10 * coil, twist=-0.52 * wind)
    s.set_chain_euler("Spine", pitch=-0.06 - 0.10 * slash + 0.12 * coil, twist=-0.18 * wind)
    s.set_chain_euler("Chest", pitch=-0.08 - 0.14 * slash + 0.14 * coil, twist=-0.34 * wind)
    s.set_chain_euler("Neck", pitch=0.06)
    s.set_chain_euler("Head", pitch=0.14 * slash, twist=0.52 * wind)
    s.solve_leg_ik("L", (0.20, 0.18 + 0.10 * slash), foot_yaw=-0.14)
    s.solve_leg_ik("R", (-0.20, -0.16), foot_pitch=-0.18 * slash, foot_yaw=0.28)
    s.set_chain_euler("UpperArm.R", pitch=0.55 + 1.65 * coil - 0.20 * slash, lean=0.45 * coil - 0.68 * slash, twist=-0.55 * slash)
    s.set_chain_euler("LowerArm.R", pitch=0.65 - 0.20 * coil - 0.45 * slash)
    if slash > 0.02:
        slash_hand_q = Euler((-0.55, 0.0, -0.52), "XYZ").to_quaternion()
        s.world_delta["Hand.R"] = s.world_delta["LowerArm.R"].slerp(slash_hand_q, min(1.0, slash))
        s._assigned.add("Hand.R")
    s.set_chain_euler("UpperArm.L", pitch=0.52 - 0.35 * slash + 0.20 * coil, lean=-0.12 - 0.35 * slash, twist=-0.20)
    s.set_chain_euler("LowerArm.L", pitch=0.82 - 0.25 * slash)


def _anim_ranged_throw(s, t):
    hips_twist = _piecewise(t, [
        (0.0, 0.08, "ease_in_out"), (0.24, 0.70, "ease_in_out"), (0.38, 0.78, "ease_in"),
        (0.50, -0.24, "ease_out"), (0.68, -0.34, "ease_in_out"), (0.86, -0.06, "ease_in_out"), (1.0, 0.08, "linear"),
    ])
    chest_twist = _piecewise(t, [
        (0.0, 0.04, "ease_in_out"), (0.24, 0.22, "ease_in_out"), (0.40, 0.46, "ease_in"),
        (0.54, -0.36, "ease_out"), (0.72, -0.30, "ease_in_out"), (0.88, -0.08, "ease_in_out"), (1.0, 0.04, "linear"),
    ])
    chest_pitch = _piecewise(t, [
        (0.0, -0.04, "ease_in_out"), (0.24, 0.06, "ease_in_out"), (0.40, 0.12, "ease_in"),
        (0.54, -0.18, "ease_out"), (0.72, -0.26, "ease_in_out"), (1.0, -0.04, "linear"),
    ])
    hips_fwd = _piecewise(t, [
        (0.0, 0.0, "ease_in_out"), (0.24, -0.05, "ease_in_out"), (0.42, 0.12, "ease_in"),
        (0.54, 0.22, "ease_out"), (0.74, 0.18, "ease_in_out"), (1.0, 0.0, "linear"),
    ])
    hips_bob = _piecewise(t, [
        (0.0, -0.05, "ease_in_out"), (0.24, -0.06, "ease_in_out"), (0.42, -0.14, "ease_in"),
        (0.54, -0.17, "ease_out"), (0.74, -0.14, "ease_in_out"), (1.0, -0.05, "linear"),
    ])
    hips_lean = _piecewise(t, [
        (0.0, 0.0, "ease_in_out"), (0.24, -0.06, "ease_in_out"), (0.42, -0.08, "ease_in"),
        (0.54, 0.16, "ease_out"), (0.74, 0.12, "ease_in_out"), (1.0, 0.0, "linear"),
    ])

    s.set_hips(shift_x=0.02, fwd_y=hips_fwd, bob_z=hips_bob, pitch=-0.04 + 0.06 * max(0.0, -chest_pitch), lean=hips_lean, twist=hips_twist)
    s.set_chain_euler("Spine", pitch=0.4 * chest_pitch, twist=0.35 * chest_twist)
    s.set_chain_euler("Chest", pitch=0.6 * chest_pitch, twist=0.65 * chest_twist)
    s.set_chain_euler("Neck", pitch=0.04)
    s.set_chain_euler("Head", pitch=0.06 - 0.5 * chest_pitch, twist=-(hips_twist + chest_twist) * 0.88)

    l_y = _piecewise(t, [(0.0, 0.10, "ease_in_out"), (0.24, -0.02, "ease_in_out"), (0.42, 0.34, "ease_out"), (0.76, 0.32, "ease_in_out"), (1.0, 0.10, "linear")])
    l_lift = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.24, 0.22, "ease_in"), (0.42, 0.0, "hold"), (0.80, 0.0, "ease_in_out"), (0.90, 0.06, "ease_in_out"), (1.0, 0.0, "linear")])
    l_pitch = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.24, -0.25, "ease_in"), (0.42, 0.0, "hold"), (1.0, 0.0, "linear")])
    r_y = _piecewise(t, [(0.0, -0.10, "ease_in_out"), (0.42, -0.14, "ease_in"), (0.64, -0.28, "ease_in_out"), (0.84, -0.16, "ease_in_out"), (1.0, -0.10, "linear")])
    r_lift = _piecewise(t, [(0.0, 0.0, "hold"), (0.50, 0.0, "ease_out"), (0.68, 0.15, "ease_in_out"), (0.88, 0.0, "hold"), (1.0, 0.0, "linear")])
    r_pitch = _piecewise(t, [(0.0, 0.0, "hold"), (0.42, -0.15, "ease_in"), (0.54, -0.45, "ease_in_out"), (0.72, -0.52, "ease_in_out"), (0.90, 0.0, "linear")])
    s.solve_leg_ik("L", (0.17, l_y), foot_lift_z=l_lift, foot_pitch=l_pitch, foot_yaw=-0.08)
    s.solve_leg_ik("R", (-0.17, r_y), foot_lift_z=r_lift, foot_pitch=r_pitch, foot_yaw=0.38)

    ua_pitch = _piecewise(t, [(0.0, 0.25, "ease_in_out"), (0.22, 0.55, "ease_in_out"), (0.42, -0.20, "ease_in"), (0.50, 1.65, "ease_out"), (0.56, 1.25, "ease_in_out"), (0.70, 0.55, "ease_in_out"), (0.88, 0.22, "ease_in_out"), (1.0, 0.25, "linear")])
    ua_lean = _piecewise(t, [(0.0, 0.10, "ease_in_out"), (0.22, 0.18, "ease_in_out"), (0.42, 1.25, "ease_in"), (0.50, 0.15, "ease_out"), (0.56, -0.22, "ease_in_out"), (0.70, -0.68, "ease_in_out"), (0.88, -0.10, "ease_in_out"), (1.0, 0.10, "linear")])
    ua_twist = _piecewise(t, [(0.0, 0.05, "ease_in_out"), (0.22, 0.08, "ease_in_out"), (0.42, -0.45, "ease_in"), (0.52, 0.12, "ease_out"), (0.70, 0.45, "ease_in_out"), (1.0, 0.05, "linear")])
    la_pitch = _piecewise(t, [(0.0, 0.55, "ease_in_out"), (0.22, 1.15, "ease_in_out"), (0.42, 1.48, "ease_in"), (0.52, 0.14, "ease_out"), (0.70, 0.58, "ease_in_out"), (1.0, 0.55, "linear")])
    s.set_chain_euler("UpperArm.R", pitch=ua_pitch, lean=ua_lean, twist=ua_twist)
    s.set_chain_euler("LowerArm.R", pitch=la_pitch)

    rel_w = math.sin(max(0.0, min(1.0, (t - 0.46) / 0.12)) * math.pi) if 0.46 <= t <= 0.58 else 0.0
    if rel_w > 0.02:
        rel_hand_q = Euler((-0.18, 0.0, 0.06), "XYZ").to_quaternion()
        s.world_delta["Hand.R"] = s.world_delta["LowerArm.R"].slerp(rel_hand_q, rel_w * 0.92)
        s._assigned.add("Hand.R")

    la_arm_pitch = _piecewise(t, [(0.0, 0.40, "ease_in_out"), (0.22, 0.65, "ease_in_out"), (0.42, 1.25, "ease_in"), (0.54, 0.25, "ease_out"), (0.72, 0.22, "ease_in_out"), (1.0, 0.40, "linear")])
    la_arm_lean = _piecewise(t, [(0.0, -0.10, "ease_in_out"), (0.22, -0.05, "ease_in_out"), (0.42, -0.95, "ease_in"), (0.54, -0.25, "ease_out"), (0.72, -0.18, "ease_in_out"), (1.0, -0.10, "linear")])
    la_fore_pitch = _piecewise(t, [(0.0, 0.65, "ease_in_out"), (0.22, 0.95, "ease_in_out"), (0.42, 0.42, "ease_in"), (0.54, 1.25, "ease_out"), (0.72, 1.10, "ease_in_out"), (1.0, 0.65, "linear")])
    s.set_chain_euler("UpperArm.L", pitch=la_arm_pitch, lean=la_arm_lean, twist=-0.22)
    s.set_chain_euler("LowerArm.L", pitch=la_fore_pitch)


def _anim_block_parry(s, t):
    env = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.28, 1.0, "hold"), (0.54, 1.0, "ease_in_out"), (1.0, 0.0, "linear")])
    s.set_hips(fwd_y=-0.04 * env, bob_z=-0.06 - 0.08 * env, pitch=-0.08 + 0.04 * env, twist=-0.22 * env)
    s.set_chain_euler("Spine", pitch=-0.05, twist=-0.06 * env)
    s.set_chain_euler("Chest", pitch=-0.06, twist=-0.16 * env)
    s.set_chain_euler("Neck", pitch=0.05)
    s.set_chain_euler("Head", pitch=0.08, twist=0.38 * env)
    s.solve_leg_ik("L", (0.19, 0.16), foot_yaw=-0.12)
    s.solve_leg_ik("R", (-0.20, -0.18), foot_yaw=0.30)
    s.set_chain_euler("UpperArm.L", pitch=0.38 + 0.34 * env, lean=0.08 + 0.28 * env, twist=-0.26 + 0.68 * env)
    s.set_chain_euler("LowerArm.L", pitch=0.68 + 0.14 * env, twist=0.18 * env)
    s.set_chain_euler("Hand.L", pitch=-0.18 - 0.28 * env, lean=0.0, twist=0.14 * env)
    s.set_chain_euler("UpperArm.R", pitch=0.18 - 0.26 * env, lean=0.12 + 0.14 * env, twist=0.16 * env)
    s.set_chain_euler("LowerArm.R", pitch=0.62 + 0.24 * env)


def _anim_warcry(s, t):
    roar = _piecewise(t, [(0.0, 0.0, "ease_out"), (0.20, -0.35, "ease_in"), (0.42, 1.0, "hold"), (0.76, 1.0, "ease_in_out"), (1.0, 0.0, "linear")])
    shudder = 0.06 * math.sin(t * math.tau * 7.0) * max(0.0, roar)
    bob = _piecewise(t, [(0.0, -0.03, "ease_out"), (0.20, -0.14, "ease_in"), (0.42, 0.0, "hold"), (0.76, 0.0, "ease_in_out"), (1.0, -0.03, "linear")])
    s.set_hips(bob_z=bob, pitch=0.14 * roar, twist=-0.06)
    s.set_chain_euler("Spine", pitch=0.14 * roar)
    s.set_chain_euler("Chest", pitch=0.22 * roar + shudder, twist=0.06)
    s.set_chain_euler("Neck", pitch=0.12 * roar)
    s.set_chain_euler("Head", pitch=0.26 * roar + shudder * 0.8)
    s.solve_leg_ik("L", (0.20, 0.09), foot_yaw=-0.18)
    s.solve_leg_ik("R", (-0.20, -0.08), foot_yaw=0.18)
    s.set_chain_euler("UpperArm.R", pitch=0.2 + 2.10 * max(0.0, roar) - 0.3 * min(0.0, roar), lean=-0.35 * max(0.0, roar) + shudder)
    s.set_chain_euler("LowerArm.R", pitch=0.35 + 0.25 * max(0.0, roar))
    s.set_chain_euler("UpperArm.L", pitch=0.25 + 1.85 * max(0.0, roar) - 0.25 * min(0.0, roar), lean=0.35 * max(0.0, roar) - shudder)
    s.set_chain_euler("LowerArm.L", pitch=0.40 + 0.35 * max(0.0, roar))


def animate(armature, name, frames, walking=False, guard=False, hunch=0.0):
    if walking and guard:
        _bake_clip(armature, f"{name}-loop", True, 28,
                   lambda s, t: _anim_walk_gait(s, t, stride=0.26, lift_h=0.08, guard=True),
                   step=2, auto_inherit=True, hunch=hunch)
    elif walking:
        _bake_clip(armature, f"{name}-loop", True, 28,
                   lambda s, t: _anim_walk_gait(s, t, stride=0.34, lift_h=0.105, guard=False),
                   step=2, auto_inherit=False, hunch=hunch)
    elif guard:
        _bake_clip(armature, f"{name}-loop", True, 48, _anim_guard_idle,
                   step=3, auto_inherit=True, hunch=hunch)
    else:
        _bake_clip(armature, f"{name}-loop", True, 60, _anim_idle,
                   step=3, auto_inherit=True, hunch=hunch)


def animate_action_clips(armature, hunch=0.0):
    """Add gameplay action clips (Attack, Work, Hit, Death, Wounded) to the 17-bone rig."""
    _bake_clip(armature, "Attack", False, 18, _anim_attack, step=1, auto_inherit=True, hunch=hunch)
    _bake_clip(armature, "Work-loop", True, 28, _anim_work, step=2, auto_inherit=True, hunch=hunch)
    _bake_clip(armature, "Hit", False, 20, _anim_hit, step=1, auto_inherit=True, hunch=hunch)
    _bake_clip(armature, "Death", False, 38, _anim_death, step=1, auto_inherit=True, hunch=hunch)
    _bake_clip(armature, "Wounded-loop", True, 42, _anim_wounded, step=3, auto_inherit=True, hunch=hunch)


def animate_v2_extended_clips(armature, hunch=0.0):
    """Add extended V2 action clips for the shared move library."""
    _bake_clip(armature, "Run-loop", True, 20, _anim_run, step=1, auto_inherit=False, hunch=hunch)
    _bake_clip(armature, "HeavyCleave", False, 34, _anim_heavy_cleave, step=1, auto_inherit=True, hunch=hunch)
    _bake_clip(armature, "HeavyCleave1H", False, 32, _anim_heavy_cleave_1h, step=1, auto_inherit=True, hunch=hunch)
    _bake_clip(armature, "RangedThrow", False, 36, _anim_ranged_throw, step=1, auto_inherit=True, hunch=hunch)
    _bake_clip(armature, "BlockParry", False, 22, _anim_block_parry, step=1, auto_inherit=True, hunch=hunch)
    _bake_clip(armature, "Emote_WarCry", False, 44, _anim_warcry, step=2, auto_inherit=True, hunch=hunch)


def build_v2_moves_library(output_dir):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = make_armature()
    mesh = SkinnedMesh()
    build_body(mesh)
    build_head(mesh)
    build_limbs(mesh)
    mesh.build(armature, bake_ao=False)
    bpy.context.scene.render.fps = 30
    bpy.context.scene.frame_start = 1
    bpy.context.scene.frame_end = 61
    armature.animation_data_create()
    animate_v2_extended_clips(armature)
    bpy.context.scene.frame_set(1)

    moves_dir = os.path.join(output_dir, "moves")
    os.makedirs(moves_dir, exist_ok=True)
    out_path = os.path.join(moves_dir, "tribesman_v2_moves.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path, export_format="GLB", export_skins=True,
        export_animations=True, export_animation_mode="NLA_TRACKS",
        export_frame_range=False, export_apply=False,
    )
    print(f"Exported shared V2 move library: {out_path}")


def build_tribesman(output_dir):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = make_armature()
    mesh = SkinnedMesh()
    build_body(mesh)
    build_head(mesh)
    build_limbs(mesh)
    data = mesh.build(armature, bake_ao=True)
    bpy.context.scene.render.fps = 30
    bpy.context.scene.frame_start = 1
    bpy.context.scene.frame_end = 61
    armature.animation_data_create()
    animate(armature, "Idle", 60)
    animate(armature, "Walk", 28, walking=True)
    animate_action_clips(armature)
    bpy.context.scene.frame_set(1)

    out_path = os.path.join(output_dir, "tribesman_base.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path, export_format="GLB", export_skins=True,
        export_animations=True, export_animation_mode="NLA_TRACKS",
        export_frame_range=False, export_apply=False,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False,
    )
    triangles = sum(len(face.vertices) - 2 for face in data.polygons)
    print(f"Exported {out_path} with {len(data.vertices)} vertices and {triangles} triangles.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Generate the skinned tribesman and V2 move library.")
    parser.add_argument("--out-dir", required=True)
    parser.add_argument("--skip-moves", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    os.makedirs(args.out_dir, exist_ok=True)
    build_tribesman(args.out_dir)
    if not args.skip_moves:
        build_v2_moves_library(args.out_dir)
