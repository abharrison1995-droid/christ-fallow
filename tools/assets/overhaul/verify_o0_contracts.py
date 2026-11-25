"""Phase O0 Step 5 & Step 6 Contract Validator for Wave 6 Asset Galleries.

Validates every exported GLB under captures/galleries/ga-wave6-o0-contracts/ (or --dir)
using pure Python glTF 2.0 binary parsing (zero external deps, deterministic checks):
  - Step 6 Plain-Git binary size ceiling (GLB <= 1.5 MB = 1,572,864 bytes)
  - Zero embedded images/textures (gltf.images == [] and gltf.textures == [])
  - Zero manual LOD_Far nodes (Godot generates distance LODs automatically)
  - Tint-substring hygiene: only exact FactionTrim* slots/nodes may contain trim/faction/banner
  - Direct-child hierarchy & prefix matching for:
      * a2_shrine   : bone_shrine_* / ritual_site_* (State_{Armed,Dormant,Spent}, TierMark_1..3, Interact, FX_Activate, Collider*-convcolonly, <= 3,000 tris)
      * a2_cave     : bone_cave_* (Stage_Main, CavePortalAnchor, InnerVoidOccluder, Interact, split Collider*-convcolonly, <= 3,000 tris)
      * a2_sig      : Signature landmarks + volcano massif (Colliders, <= 6,000 tris)
      * a2_minor    : Anchors & Category landmarks (Colliders / Interact / FX_*, <= 3,000 tris)
      * a1_world    : World features (ford, waterfall, lava caldera, Colliders, <= 3,000 tris)
      * a1_rock     : Regional rock outcrops (<= 250 tris)
      * a3_apex     : Skinned Apex creatures (7 clips, rigid bone-parented HitZone_* <= 32 verts, no -col suffix, <= 3,000 tris)
      * a3_wildlife : Skinned Wildlife (Idle/Walk/Run/Attack/Hit/Death, rigid bone-parented HitZone_* <= 32 verts, no -col suffix, <= 1,600 tris)
      * o9_building : 4 Stage_* + Base_* + 6 Dress_<Lineage>_<Part> (<= 400 tris/stage) + Mat_{Frame,Cover,Stone} + FX_{Smoke,Ember}* (Intact+1 <= 1,600, Total+1 <= 4,500)
      * o9_plinth   : Dry-stone plinths (Stage_Main + Collider-convcolonly, <= 1,600 tris)

Run:
  python tools/assets/overhaul/verify_o0_contracts.py
"""

from __future__ import annotations

import argparse
import json
import re
import struct
import sys
from pathlib import Path

sys.dont_write_bytecode = True

REPO_ROOT = Path(__file__).resolve().parents[3]
DEFAULT_W6_DIR = REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts" / "glbs"

MAX_GLB_BYTES = 1_572_864  # 1.5 MiB Step 6 policy ceiling
EXPECTED_LINEAGES = ("Goliath", "SwiftKin", "Stalker", "CragBorn", "AshWalker", "FenTidal")
TINT_SUBSTRINGS = ("trim", "faction", "banner")


def read_glb_json(path: Path) -> dict:
    data = path.read_bytes()
    if len(data) < 20 or data[:4] != b"glTF":
        raise ValueError(f"{path.name}: invalid GLB header")
    version, length = struct.unpack_from("<II", data, 4)
    if version != 2 or length > len(data):
        raise ValueError(f"{path.name}: unsupported glTF version/length ({version}, {length})")
    offset = 12
    while offset + 8 <= len(data):
        chunk_len, chunk_type = struct.unpack_from("<II", data, offset)
        offset += 8
        chunk_bytes = data[offset : offset + chunk_len]
        offset += chunk_len
        if chunk_type == 0x4E4F534A:  # JSON
            return json.loads(chunk_bytes.decode("utf-8"))
    raise ValueError(f"{path.name}: missing JSON chunk")


def _strip_suffix(name: str) -> str:
    return re.sub(r"\.\d+$", "", name)


def _node_mesh_tris_and_verts(gltf: dict, mesh_idx: int) -> tuple[int, int]:
    mesh = gltf["meshes"][mesh_idx]
    accessors = gltf.get("accessors", [])
    tris = 0
    verts = 0
    for prim in mesh.get("primitives", []):
        pos_idx = prim.get("attributes", {}).get("POSITION")
        if pos_idx is not None:
            verts += accessors[pos_idx]["count"]
        idx_acc = prim.get("indices")
        mode = prim.get("mode", 4)
        if idx_acc is not None and mode == 4:
            tris += accessors[idx_acc]["count"] // 3
        elif pos_idx is not None and mode == 4:
            tris += accessors[pos_idx]["count"] // 3
    return tris, verts


def _is_collider_name(name: str) -> bool:
    low = name.lower()
    return low.endswith("-convcolonly") or low.endswith("-colonly") or low.endswith("-col")


def _check_tint_hygiene(gltf: dict, allow_faction_trim: bool) -> list[str]:
    errs = []
    for label, entries in [("node", gltf.get("nodes", [])), ("material", gltf.get("materials", []))]:
        for ent in entries:
            raw_name = ent.get("name", "")
            base = _strip_suffix(raw_name)
            low = base.lower()
            if any(sub in low for sub in TINT_SUBSTRINGS):
                is_exact_faction_slot = base == "FactionTrim" or base.startswith("FactionTrim_")
                if not is_exact_faction_slot:
                    errs.append(f"forbidden tint-substring in {label} '{raw_name}'")
                elif not allow_faction_trim:
                    errs.append(f"unexpected FactionTrim {label} '{raw_name}' on non-faction asset")
    return errs


LIVE_APEX_STEMS = {"tyrannosaurus_sandjaw", "velociraptor_embercrest"}
LIVE_WILDLIFE_STEMS = {
    "cave_bear", "deer", "dire_wolf", "mammoth",
    "reedjaw", "sabertooth", "slateback_boar", "tusked_boar",
}
LIVE_FLORA_ROCK_STEMS = {
    "windbent_pine", "flint_outcrop",
}


def _classify_glb(path: Path) -> str:
    stem = path.stem
    if stem.startswith(("bone_shrine_", "ritual_site_")):
        return "a2_shrine"
    if stem.startswith("bone_cave_"):
        return "a2_cave"
    if stem == "landmark_volcano_massif" or stem.startswith("landmark_sig_"):
        return "a2_sig"
    if stem.startswith("landmark_anchor_") or stem.startswith("landmark_cat_"):
        return "a2_minor"
    if stem.startswith("world_"):
        return "a1_world"
    if stem.startswith("rock_") or stem in LIVE_FLORA_ROCK_STEMS:
        return "a1_rock"
    if stem.startswith("apex_") or stem in LIVE_APEX_STEMS:
        return "a3_apex"
    if stem.startswith("wildlife_") or stem in LIVE_WILDLIFE_STEMS:
        return "a3_wildlife"
    if stem.endswith("_o9_stages") or stem == "outpost_stages":
        return "o9_building"
    if stem.startswith("plinth_"):
        return "o9_plinth"
    if stem.startswith("resource_"):
        return "w8_resource"
    if stem.startswith("flora_"):
        return "w8_flora"
    if stem.startswith("gear_"):
        return "w8_gear"
    if stem.startswith("poi_"):
        return "w8_poi"
    if stem.startswith("clutter_"):
        return "w8_clutter"
    if stem.startswith("armor_"):
        return "a6_armor"
    if stem.startswith("stuck_") and stem.endswith("_snapped"):
        return "a6_projectile"
    if stem == "moves_o5_combat":
        return "o5_moves"
    return "unknown"


def _subtree_tris(gltf: dict, node_idx: int, exclude_colliders: bool = True, exclude_hitzones: bool = False) -> int:
    nodes = gltf.get("nodes", [])
    node = nodes[node_idx]
    name = node.get("name", "")
    if exclude_colliders and _is_collider_name(name):
        return 0
    if exclude_hitzones and name.startswith("HitZone_"):
        return 0
    total = 0
    if "mesh" in node:
        total += _node_mesh_tris_and_verts(gltf, node["mesh"])[0]
    for child in node.get("children", []):
        total += _subtree_tris(gltf, child, exclude_colliders, exclude_hitzones)
    return total


def validate_glb(path: Path) -> tuple[bool, str, dict]:
    kind = _classify_glb(path)
    if kind == "unknown":
        return False, f"unrecognized asset filename: {path.name}", {"kind": kind}

    size_bytes = path.stat().st_size
    gltf = read_glb_json(path)
    nodes = gltf.get("nodes", [])
    scenes = gltf.get("scenes", [])
    root_indices = scenes[gltf.get("scene", 0)].get("nodes", []) if scenes else []
    root_names = {nodes[i].get("name", ""): i for i in root_indices}

    errors: list[str] = []
    if size_bytes > MAX_GLB_BYTES:
        errors.append(f"size {size_bytes} B exceeds 1.5 MB ceiling ({MAX_GLB_BYTES} B)")
    if gltf.get("images") or gltf.get("textures"):
        errors.append(f"embedded textures forbidden (images={len(gltf.get('images', []))}, textures={len(gltf.get('textures', []))})")
    for n in nodes:
        if "LOD_Far" in n.get("name", ""):
            errors.append(f"manual LOD_Far forbidden ('{n.get('name')}')")

    allow_faction = kind in ("o9_building", "w8_gear", "o5_moves") or (
        kind == "w8_poi" and path.stem.startswith("poi_totem_")
    ) or (
        kind == "a6_armor" and "_t3_" in path.stem
    )
    errors.extend(_check_tint_hygiene(gltf, allow_faction))

    total_tris = sum(_subtree_tris(gltf, i, exclude_colliders=True, exclude_hitzones=True) for i in root_indices)
    stats: dict = {"kind": kind, "bytes": size_bytes, "tris": total_tris}

    if kind == "a2_shrine":
        if total_tris > 3000:
            errors.append(f"tris {total_tris} > 3000")
        for req in ("State_Armed", "State_Dormant", "State_Spent", "Interact", "FX_Activate"):
            if req not in root_names:
                errors.append(f"missing direct root child '{req}'")
        if not any(n.startswith("Collider") and _is_collider_name(n) for n in root_names):
            errors.append("missing direct root Collider*-convcolonly")
        if "State_Armed" in root_names:
            armed_children = {nodes[c].get("name", "") for c in nodes[root_names["State_Armed"]].get("children", [])}
            for tm in ("TierMark_1", "TierMark_2", "TierMark_3"):
                if not any(c.startswith(tm) for c in armed_children):
                    errors.append(f"State_Armed missing direct child '{tm}'")

    elif kind == "a2_cave":
        if total_tris > 3000:
            errors.append(f"tris {total_tris} > 3000")
        for req in ("Stage_Main", "CavePortalAnchor", "InnerVoidOccluder", "Interact"):
            if req not in root_names:
                errors.append(f"missing direct root child '{req}'")
        col_nodes = [n for n in root_names if n.startswith("Collider_") and _is_collider_name(n)]
        if len(col_nodes) < 2:
            errors.append(f"cave requires split root colliders (>= 2), found {len(col_nodes)}")

    elif kind == "a2_sig":
        if total_tris > 6000:
            errors.append(f"tris {total_tris} > 6000")
        if not any(_is_collider_name(n) for n in root_names):
            errors.append("missing direct root Collider*-convcolonly")

    elif kind == "a2_minor":
        if total_tris > 3000:
            errors.append(f"tris {total_tris} > 3000")
        if not any(_is_collider_name(n) for n in root_names):
            errors.append("missing direct root Collider*-convcolonly")

    elif kind == "a1_world":
        if total_tris > 3000:
            errors.append(f"tris {total_tris} > 3000")
        if not any(_is_collider_name(n) for n in root_names):
            errors.append("missing direct root Collider*-convcolonly")

    elif kind == "a1_rock":
        if total_tris > 250:
            errors.append(f"rock tris {total_tris} > 250")

    elif kind == "w8_resource":
        if total_tris > 250:
            errors.append(f"resource tris {total_tris} > 250")

    elif kind == "w8_flora":
        cap = 450 if any(k in path.stem for k in ("oak", "canopy_giant", "willow", "juniper", "snag", "cedar", "alpine_fir", "cypress")) else 250
        if total_tris > cap:
            errors.append(f"flora tris {total_tris} > {cap}")
        if path.stem == "flora_forest_canopy_giant":
            for req in ("Base_Trunk", "Canopy_Crown"):
                if req not in root_names:
                    errors.append(f"missing direct root '{req}' for canopy cut-away")

    elif kind == "w8_gear":
        if total_tris > 400:
            errors.append(f"gear tris {total_tris} > 400")

    elif kind == "w8_poi":
        cap = 350 if path.stem.startswith("poi_totem_") else 500
        if total_tris > cap:
            errors.append(f"poi tris {total_tris} > {cap}")
        if not any(_is_collider_name(n) for n in root_names):
            errors.append("missing direct root Collider*-convcolonly")
        if path.stem == "poi_petroglyph_slab" and "Interact" not in root_names:
            errors.append("poi_petroglyph_slab missing direct root 'Interact'")

    elif kind == "w8_clutter":
        if total_tris > 260:
            errors.append(f"clutter tris {total_tris} > 260")

    elif kind == "a6_armor":
        if total_tris > 800:
            errors.append(f"armor tris {total_tris} > 800")
        if gltf.get("animations"):
            errors.append(f"armor GLB must have 0 animations (found {len(gltf.get('animations', []))})")
        skins = gltf.get("skins", [])
        if not skins:
            errors.append("missing TribesmanArmature skin")
        else:
            joints = set(skins[0].get("joints", []))
            if len(joints) != 17:
                errors.append(f"expected 17 armature joints, found {len(joints)}")
            for n in nodes:
                if "mesh" in n:
                    for c_idx in n.get("children", []):
                        if c_idx in joints:
                            errors.append(f"joint child inside mesh node '{n.get('name')}'")
            for p_idx, p_node in enumerate(nodes):
                if p_idx in joints:
                    for c_idx in p_node.get("children", []):
                        if "mesh" in nodes[c_idx]:
                            errors.append(f"bone-parented mesh forbidden ('{nodes[c_idx].get('name')}')")
        zone_tok = path.stem.rsplit("_", 1)[-1].capitalize()
        expected_mesh = f"Armor_{zone_tok}"
        if not any(_strip_suffix(n.get("name", "")) == expected_mesh for n in nodes if "mesh" in n):
            errors.append(f"missing skinned mesh node '{expected_mesh}'")
        if "_t3_" in path.stem:
            mat_names = {_strip_suffix(m.get("name", "")) for m in gltf.get("materials", [])}
            if "FactionTrim" not in mat_names:
                errors.append("Tier 3 armor missing required FactionTrim material")

    elif kind == "a6_projectile":
        if total_tris > 250:
            errors.append(f"projectile tris {total_tris} > 250")
        if gltf.get("skins"):
            errors.append("snapped projectile must be rigid (no skin)")
        if gltf.get("animations"):
            errors.append("snapped projectile must have no animations")
        if any(_is_collider_name(n.get("name", "")) for n in nodes):
            errors.append("snapped projectile must have no collider")
        z_mins: list[float] = []
        z_maxs: list[float] = []
        accessors = gltf.get("accessors", [])
        for m in gltf.get("meshes", []):
            for prim in m.get("primitives", []):
                pos_i = prim.get("attributes", {}).get("POSITION")
                if pos_i is not None:
                    acc = accessors[pos_i]
                    if "min" in acc and "max" in acc:
                        z_mins.append(float(acc["min"][2]))
                        z_maxs.append(float(acc["max"][2]))
        if not z_mins or min(z_mins) > -0.04 or max(z_maxs) < 0.12:
            errors.append(f"projectile Z bounds expected buried -Z & protruding +Z, got z=[{min(z_mins) if z_mins else 0:.3f}, {max(z_maxs) if z_maxs else 0:.3f}]")

    elif kind == "o5_moves":
        if total_tris > 2200:
            errors.append(f"o5_moves tris {total_tris} > 2200")
        skins = gltf.get("skins", [])
        if not skins or len(skins[0].get("joints", [])) != 17:
            errors.append("o5_moves missing 17-bone TribesmanArmature skin")
        anim_names = {a.get("name", "") for a in gltf.get("animations", [])}
        req_clips = (
            "SlashLeft", "SlashRight", "OverheadChop", "ForwardThrust",
            "GuardHold-loop", "ParryRecoil", "Stagger", "ExhaustedIdle-loop", "CarryHeavyWalk-loop",
        )
        missing = [c for c in req_clips if c not in anim_names]
        if missing:
            errors.append(f"missing O5 clips: {', '.join(missing)}")

    elif kind in ("a3_apex", "a3_wildlife"):
        tri_cap = 3000 if kind == "a3_apex" else 1600
        if total_tris > tri_cap:
            errors.append(f"tris {total_tris} > {tri_cap}")
        skins = gltf.get("skins", [])
        if not skins:
            errors.append("missing armature skin")
        else:
            joint_set = set(skins[0].get("joints", []))
            parent_of: dict[int, int] = {}
            for p_idx, n in enumerate(nodes):
                for c_idx in n.get("children", []):
                    parent_of[c_idx] = p_idx
            hz_nodes = [(idx, n) for idx, n in enumerate(nodes) if n.get("name", "").startswith("HitZone_")]
            if not hz_nodes:
                errors.append("missing HitZone_* nodes")
            has_head, has_body, has_legs = False, False, False
            for idx, hn in hz_nodes:
                hname = hn.get("name", "")
                if _is_collider_name(hname):
                    errors.append(f"HitZone '{hname}' must NOT end in collider suffix")
                if "skin" in hn:
                    errors.append(f"HitZone '{hname}' must be rigid (unskinned)")
                if "mesh" not in hn:
                    errors.append(f"HitZone '{hname}' must have a mesh (not Empty)")
                else:
                    _, hverts = _node_mesh_tris_and_verts(gltf, hn["mesh"])
                    if hverts > 32:
                        errors.append(f"HitZone '{hname}' has {hverts} verts > 32")
                p_idx = parent_of.get(idx)
                if p_idx not in joint_set:
                    pname = nodes[p_idx].get("name", "ROOT") if p_idx is not None else "ROOT"
                    errors.append(f"HitZone '{hname}' not parented to skeleton bone (parent='{pname}')")
                if hname.startswith("HitZone_Head"):
                    has_head = True
                elif hname.startswith("HitZone_Body"):
                    has_body = True
                elif hname.startswith("HitZone_Legs"):
                    has_legs = True
            if not (has_head and has_body and has_legs):
                errors.append(f"missing HitZone categories (H={has_head}, B={has_body}, L={has_legs})")

        clip_names = {a.get("name", "") for a in gltf.get("animations", [])}
        req_clips = {"Idle-loop", "Walk-loop", "Run-loop", "Hit", "Death"}
        for rc in req_clips:
            if rc not in clip_names:
                errors.append(f"missing animation clip '{rc}'")
        attack_clips = clip_names - req_clips
        if kind == "a3_apex":
            sig_clips = [c for c in attack_clips if c != "Attack"]
            if not sig_clips:
                errors.append("apex missing signature attack clip")
        elif path.stem != "deer" and not attack_clips:
            errors.append("missing attack clip (e.g. Attack/Bite/Swipe/Stomp)")

    elif kind == "o9_building":
        mat_names = {_strip_suffix(m.get("name", "")) for m in gltf.get("materials", [])}
        for req_m in ("Mat_Frame", "Mat_Cover", "Mat_Stone", "FactionTrim"):
            if req_m not in mat_names:
                errors.append(f"missing required material '{req_m}'")
        root_cols = [n for n in root_names if _is_collider_name(n)]
        if not root_cols:
            errors.append("missing direct root Collider*-convcolonly")
        if "standing_stone_gate" in path.stem and len(root_cols) < 2:
            errors.append(f"standing_stone_gate requires >= 2 split pier colliders, found {len(root_cols)}")

        per_stage_max_build = 0
        total_with_one_dress = 0
        intact_with_one_dress = 0
        stages = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")
        for st_idx, st in enumerate(stages):
            if st not in root_names:
                errors.append(f"missing '{st}'")
                continue
            st_idx_node = root_names[st]
            child_indices = nodes[st_idx_node].get("children", [])
            child_names = [nodes[c].get("name", "") for c in child_indices]
            has_base_node = any(nodes[c].get("name", "").startswith("Base_") for c in child_indices)
            base_tris = sum(
                _subtree_tris(gltf, c)
                for c in child_indices
                if not nodes[c].get("name", "").startswith("Dress_")
            )
            if (not has_base_node or base_tris == 0) and nodes[st_idx_node].get("mesh") is None:
                errors.append(f"{st} has no Base_* mesh geometry")
            if st in ("Stage_Intact", "Stage_Damaged", "Stage_Critical"):
                if st in ("Stage_Damaged", "Stage_Critical"):
                    if not any(n.startswith("FX_Smoke") for n in child_names):
                        errors.append(f"{st} missing direct child FX_Smoke*")
                if "campfire" in path.stem:
                    if not any(n.startswith("CampfireLight") for n in child_names):
                        errors.append(f"{st} missing direct child CampfireLight*")
                    if not any(n.startswith("FlameMesh") for n in child_names):
                        errors.append(f"{st} missing direct child FlameMesh*")
                if "arena_pit" in path.stem:
                    for corner in range(4):
                        bname = f"ArenaBrazierMount{corner}_{st_idx}"
                        if not any(n.startswith(bname) for n in child_names):
                            errors.append(f"{st} missing direct child '{bname}'")
                if "shaman_shack" in path.stem:
                    if not any(n.startswith("ShamanLight") for n in child_names):
                        errors.append(f"{st} missing direct child ShamanLight*")
                if "watchtower" in path.stem:
                    if not any(n.startswith("ArrowOrigin") for n in child_names):
                        errors.append(f"{st} missing direct child ArrowOrigin*")

                max_dress_tris = 0
                for lin in EXPECTED_LINEAGES:
                    prefix = f"Dress_{lin}_"
                    matches = [c for c in child_indices if nodes[c].get("name", "").startswith(prefix)]
                    if not matches:
                        errors.append(f"{st} missing {prefix}<Part>")
                        continue
                    for m_idx in matches:
                        part_token = _strip_suffix(nodes[m_idx].get("name", ""))[len(prefix) :]
                        if not part_token or "_" in part_token:
                            errors.append(f"{st} invalid Dress <Part> token '{nodes[m_idx].get('name')}' (no underscores allowed in Part)")
                    ltris = sum(_subtree_tris(gltf, c) for c in matches)
                    if ltris > 400:
                        errors.append(f"{st} Dress_{lin} tris {ltris} > 400")
                    max_dress_tris = max(max_dress_tris, ltris)
                st_plus_one = base_tris + max_dress_tris
                if st == "Stage_Intact":
                    intact_with_one_dress = st_plus_one
                total_with_one_dress += st_plus_one
                per_stage_max_build = max(per_stage_max_build, st_plus_one)
            else:
                total_with_one_dress += base_tris

        stats["intact_1set_tris"] = intact_with_one_dress
        stats["all4_1set_tris"] = total_with_one_dress
        if intact_with_one_dress > 1600:
            errors.append(f"Stage_Intact + 1 dressing set {intact_with_one_dress} > 1600")
        if total_with_one_dress > 4500:
            errors.append(f"All 4 stages + 1 dressing set {total_with_one_dress} > 4500")
        if path.stem == "outpost_stages":
            for req_stock in ("Stock_Empty", "Stock_Half", "Stock_Full"):
                if req_stock not in root_names:
                    errors.append(f"outpost_stages missing direct root child '{req_stock}'")

    elif kind == "o9_plinth":
        if total_tris > 1600:
            errors.append(f"plinth tris {total_tris} > 1600")
        if "Stage_Main" not in root_names:
            errors.append("missing direct root 'Stage_Main'")
        if not any(_is_collider_name(n) for n in root_names):
            errors.append("missing direct root 'Collider*-convcolonly'")

    return len(errors) == 0, "; ".join(errors) if errors else "PASS", stats


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate O0 Step 5 & Step 6 contracts on Wave 6 GLBs.")
    parser.add_argument("--dir", type=Path, default=DEFAULT_W6_DIR, help="Directory of .glb files to validate")
    args = parser.parse_args()

    glb_dir = args.dir
    glbs = sorted(glb_dir.glob("*.glb"))
    if not glbs:
        print(f"ERROR: No .glb files found in {glb_dir}", file=sys.stderr)
        return 1

    passed = 0
    failed = 0
    total_bytes = 0
    report = []
    for p in glbs:
        ok, msg, stats = validate_glb(p)
        total_bytes += p.stat().st_size
        if ok:
            passed += 1
        else:
            failed += 1
        report.append({"file": p.name, "pass": ok, "message": msg, **stats})
        status = "PASS" if ok else "FAIL"
        tri_str = f"{stats.get('intact_1set_tris', stats['tris'])}/{stats.get('all4_1set_tris', stats['tris'])}" if stats["kind"] == "o9_building" else str(stats["tris"])
        print(f"[{status}] {p.name:42s} | {stats['kind']:11s} | {stats['bytes']/1024:6.1f} KB | tris={tri_str:>9s} | {msg}")

    summary_path = glb_dir.parent / "o0_contract_report.json"
    summary_path.write_text(json.dumps({"total": len(glbs), "passed": passed, "failed": failed, "total_bytes": total_bytes, "files": report}, indent=2))
    print(f"\nO0 CONTRACT VALIDATION: {passed}/{len(glbs)} PASS, {failed} FAIL ({total_bytes / (1024*1024):.2f} MB)")
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
