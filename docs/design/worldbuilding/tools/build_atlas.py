import json
import math
import re
from html import escape as esc
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SURVEY_PATH = ROOT / "scratch" / "worldbuilding-map" / "survey.json"
JOB30_HTML = ROOT / "docs" / "design" / "job30" / "crown_ridges_job30.html"
ROUTE_PINS_PATH = ROOT / "docs" / "design" / "job30" / "route-pins.json"
OUT_DIR = ROOT / "docs" / "design" / "worldbuilding"

HEAD_REV = "b85adbc"
PARITY_REV = "cb8eb45"

# Map world X/Z (-3000..+3000 m) to SVG 0..1000 (north up = decreasing Z = decreasing Y)
def sx(wx: float) -> float:
    return (wx + 3000.0) / 6.0


def sy(wz: float) -> float:
    return (wz + 3000.0) / 6.0


def spt(p) -> tuple[float, float]:
    return sx(float(p[0])), sy(float(p[1]))


def fmt_pts(pts) -> str:
    return " ".join(f"{sx(p[0]):.2f},{sy(p[1]):.2f}" for p in pts)


def site_attr(name: str, item_id: str, kind: str, at, extra: dict | None = None) -> str:
    payload = {"name": name, "id": item_id, "kind": kind, "at": [round(float(at[0]), 4), round(float(at[1]), 4)]}
    if extra:
        payload.update(extra)
    return f'data-site="{esc(json.dumps(payload, ensure_ascii=False), quote=True)}"'


def extract_terrain_b64() -> str:
    txt = JOB30_HTML.read_text(encoding="utf8")
    m = re.search(r'href="(data:image/jpeg;base64,[^"]+)"', txt)
    if not m:
        raise RuntimeError("Could not find terrain JPEG in crown_ridges_job30.html")
    return m.group(1)


def load_initial_pins() -> list[dict]:
    data = json.loads(ROUTE_PINS_PATH.read_text(encoding="utf8"))
    pins = []
    for p in data["pins"]:
        q = dict(p)
        q["kind"] = "pin"
        pins.append(q)
    return pins


# Color palette constants
COLORS = {
    "road_main_case": "#362d22",
    "road_main": "#ebcf90",
    "road_alt_case": "#2b251e",
    "road_alt": "#d4b476",
    "road_rim": "#efe5c6",
    "road_bypass": "#82d4b8",
    "ford": "#aadfda",
    "pass": "#f2cf78",
    "canyon_mouth": "#f0a07a",
    "colony": "#f6d082",
    "outpost": "#f4a261",
    "band_friendly": "#5fe094",
    "band_wary": "#eaa1c8",
    "band_hostile": "#ef6459",
    "reserve": "#bf94d8",
    "gather": "#b8f07f",
    "cave": "#9fd4ff",
    "nomad": "#ffd166",
    "shrine_apex_hunt": "#ff7a5c",
    "shrine_beast_onslaught": "#f4b860",
    "shrine_raid_waves": "#d98ce8",
    "shrine_hold_the_ritual": "#6de0c6",
    "shrine_cand": "#e4b1c5",
    "poi": "#d6d9ac",
    "territory": "#f0bc8f",
    "apex": "#ff5d47",
    "glassfin": "#2ce6f5",
    "triceratops": "#ffa94d",
    "flyer": "#7cc6fe",
    "fauna_prey": "#ffe082",
    "fauna_grazer": "#9be39b",
    "fauna_pred": "#ff9270",
    "fauna_ambient": "#d0dce8",
    "route": "#ffce75",
}


class LabelPlacer:
    """Greedy 8-direction label placement avoiding HUD panels, viewport edges, and prior labels."""

    def __init__(self, reserved_boxes: list[tuple[float, float, float, float]] | None = None):
        self.boxes: list[tuple[float, float, float, float]] = list(reserved_boxes or [])

    @staticmethod
    def overlaps(a: tuple[float, float, float, float], b: tuple[float, float, float, float]) -> bool:
        return not (a[2] <= b[0] or a[0] >= b[2] or a[3] <= b[1] or a[1] >= b[3])

    def add_obstacle(self, cx: float, cy: float, r: float = 3.5) -> None:
        self.boxes.append((cx - r, cy - r, cx + r, cy + r))

    def place(
        self,
        cx: float,
        cy: float,
        text: str,
        font_size: float = 8.0,
        offsets: list[tuple[float, float, str]] | None = None,
        fallback_allow: bool = True,
    ) -> tuple[float, float, str] | None:
        # Approximate character width in SVG units
        w = max(14.0, len(text) * font_size * 0.56)
        h = font_size * 1.15
        if offsets is None:
            offsets = [
                (5.5, -4.5, "start"),
                (5.5, 6.5, "start"),
                (-5.5, -4.5, "end"),
                (-5.5, 6.5, "end"),
                (0.0, -7.5, "middle"),
                (0.0, 11.0, "middle"),
                (9.0, 2.0, "start"),
                (-9.0, 2.0, "end"),
                (0.0, -13.5, "middle"),
                (0.0, 16.5, "middle"),
                (11.0, -10.0, "start"),
                (-11.0, -10.0, "end"),
                (11.0, 12.0, "start"),
                (-11.0, 12.0, "end"),
                (15.0, 2.0, "start"),
                (-15.0, 2.0, "end"),
            ]
        best = None
        for dx, dy, anchor in offsets:
            tx = cx + dx
            ty = cy + dy
            if anchor == "start":
                x0, x1 = tx - 1.5, tx + w + 1.5
            elif anchor == "end":
                x0, x1 = tx - w - 1.5, tx + 1.5
            else:
                x0, x1 = tx - w * 0.5 - 1.5, tx + w * 0.5 + 1.5
            y0, y1 = ty - h * 0.85, ty + h * 0.25
            if x0 < 3 or x1 > 997 or y0 < 15 or y1 > 995:
                continue
            cand = (x0, y0, x1, y1)
            if not any(self.overlaps(cand, b) for b in self.boxes):
                self.boxes.append(cand)
                return (tx, ty, anchor)
            if best is None:
                best = (tx, ty, anchor, cand)
        if fallback_allow and best is not None:
            self.boxes.append(best[3])
            return (best[0], best[1], best[2])
        return None


def build_grid_layer(include_500m: bool = True, for_export: bool = False) -> str:
    parts = ['<g id="grid" pointer-events="none">']
    for m in range(-2500, 3000, 500):
        pos = sx(m)
        is_major = (m % 1000 == 0)
        if not is_major and not include_500m:
            continue
        if is_major:
            op = ".34" if for_export else ".26"
            sw = ".7" if for_export else ".6"
            dash = "4 3"
        else:
            op = ".16" if for_export else ".12"
            sw = ".4" if for_export else ".35"
            dash = "2 3"
        parts.append(
            f'<path d="M{pos:.2f} 0V1000 M0 {pos:.2f}H1000" stroke="#fff3cb" '
            f'stroke-opacity="{op}" stroke-width="{sw}" stroke-dasharray="{dash}"/>'
        )
        if is_major:
            parts.append(f'<text x="{pos + 3:.2f}" y="11.5" class="grid">X {m}</text>')
            parts.append(f'<text x="5.5" y="{pos - 3:.2f}" class="grid">Z {m}</text>')
        else:
            parts.append(f'<text x="{pos + 2.5:.2f}" y="10.2" class="gridMinor">{m}</text>')
            parts.append(f'<text x="5.5" y="{pos - 2.5:.2f}" class="gridMinor">{m}</text>')
    parts.append("</g>")
    return "".join(parts)


def build_regions_layer(survey: dict, interactive: bool = True, muted_labels: bool = False, label_pos_override: dict | None = None) -> str:
    # Tuned region center positions kept clear of barriers, settlements, and dense clusters
    label_pos = {
        "home": (590.33, 393.00),
        "forest": (198.00, 278.00),
        "shore": (814.67, 371.67),
        "ridge": (650.00, 72.00),
        "badlands": (338.00, 812.00),
        "canyon": (614.00, 692.00),
        "peaks": (222.00, 174.00),
        "marsh": (830.00, 793.83),
    }
    if label_pos_override:
        label_pos.update(label_pos_override)
    parts = ['<g id="regions">']
    for r in survey["authored"]["regions"]:
        pts = " ".join(f"{sx(p[0]):.2f},{sy(p[1]):.2f}" for p in r["outline"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(r["name"], r["id"], f"Region · {r['biome']} · {r['resource']}", r["at"]) if interactive else ""
        parts.append(
            f'<polygon points="{pts}" fill="#f8ebc8" fill-opacity="0.015" '
            f'stroke="#f8ebc8" stroke-opacity="0.26" stroke-width="0.85" stroke-dasharray="4 4"/>'
        )
        lx, ly = label_pos.get(r["id"], spt(r["at"]))
        op = ' opacity="0.68"' if muted_labels else ""
        parts.append(f'<g{cls} {attr}><text x="{lx:.2f}" y="{ly:.2f}" class="region"{op}>{esc(r["name"].upper())}</text></g>')
    parts.append("</g>")
    return "".join(parts)


def build_barriers_layer(survey: dict, interactive: bool = True) -> str:
    parts = ['<g id="barriers">']
    for b in survey["authored"]["barriers"]:
        bid = b["id"]
        kind = b["kind"]
        name = b["name"]
        cls = ' class="mark"' if interactive else ""
        if bid == "fallow_river":
            pts = fmt_pts(b["line"])
            w_outer = float(b["half_width_m"]) * 2.0 / 6.0  # 9.33
            w_inner = float(b["shallows_m"]) * 2.0 / 6.0      # 6.33
            attr = site_attr(name, bid, f"Barrier · river (half-width {b['half_width_m']} m)", b["line"][3]) if interactive else ""
            parts.append(
                f'<g{cls} {attr}><title>{esc(name)}</title>'
                f'<polyline points="{pts}" fill="none" stroke="#78a0a0" stroke-width="{w_outer + 5.0:.2f}" stroke-linejoin="round" stroke-linecap="round"/>'
                f'<polyline points="{pts}" fill="none" stroke="#2f5966" stroke-width="{w_inner + 2.5:.2f}" stroke-linejoin="round" stroke-linecap="round"/>'
                f'</g>'
            )
        elif bid == "lake":
            shore = " ".join(f"{sx(p[0]):.2f},{sy(p[1]):.2f}" for p in b["shore"])
            deep = " ".join(f"{sx(p[0]):.2f},{sy(p[1]):.2f}" for p in b["outline"])
            attr = site_attr(name, bid, "Barrier · lake", b.get("landmark_anchor", [2480, 80])) if interactive else ""
            parts.append(
                f'<g{cls} {attr}><title>{esc(name)}</title>'
                f'<polygon points="{shore}" fill="#789c9a" stroke="none"/>'
                f'<polygon points="{deep}" fill="#365e68" stroke="#83a8aa" stroke-width="1"/>'
                f'</g>'
            )
        elif bid == "crown_wall":
            pts = fmt_pts(b["line"])
            band_w = float(b["half_width_m"]) * 2.0 / 6.0  # 27.33
            attr = site_attr(name, bid, f"Barrier · escarpment (half-width {b['half_width_m']} m)", b["line"][2]) if interactive else ""
            parts.append(
                f'<g{cls} {attr}><title>{esc(name)} (±{b["half_width_m"]} m)</title>'
                f'<polyline points="{pts}" fill="none" stroke="#272019" stroke-opacity="0.30" stroke-width="{band_w:.2f}" stroke-linejoin="round" stroke-linecap="round"/>'
                f'<polyline points="{pts}" fill="none" stroke="#d9c298" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="2.5 3.5" opacity=".9"/>'
                f'</g>'
            )
        elif bid == "splitstone_wall":
            pts = fmt_pts(b["line"])
            band_w = float(b["half_width_m"]) * 2.0 / 6.0  # 24.33
            attr = site_attr(name, bid, f"Barrier · gorge (half-width {b['half_width_m']} m)", b["line"][1]) if interactive else ""
            parts.append(
                f'<g{cls} {attr}><title>{esc(name)} (±{b["half_width_m"]} m)</title>'
                f'<polyline points="{pts}" fill="none" stroke="#38221b" stroke-opacity="0.32" stroke-width="{band_w:.2f}" stroke-linejoin="round" stroke-linecap="round"/>'
                f'<polyline points="{pts}" fill="none" stroke="#e09270" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="2.5 3.5" opacity=".9"/>'
                f'</g>'
            )
        elif bid == "lava_pool":
            poly = " ".join(f"{sx(p[0]):.2f},{sy(p[1]):.2f}" for p in b["outline"])
            attr = site_attr(name, bid, "Barrier · volcanic lava pool", b.get("landmark_anchor", [-485, 2850])) if interactive else ""
            parts.append(
                f'<g{cls} {attr}><title>{esc(name)}</title>'
                f'<polygon points="{poly}" fill="#bd613e" stroke="#622d24" stroke-width="1.8"/>'
                f'</g>'
            )
        elif bid == "lava_run":
            pts = fmt_pts(b["line"])
            w_lava = float(b["half_width_m"]) * 2.0 / 6.0
            attr = site_attr(name, bid, f"Barrier · lava flow (half-width {b['half_width_m']} m)", b["line"][0]) if interactive else ""
            parts.append(
                f'<g{cls} {attr}><title>{esc(name)}</title>'
                f'<polyline points="{pts}" fill="none" stroke="#622d24" stroke-width="{w_lava:.2f}" stroke-linejoin="round" stroke-linecap="round"/>'
                f'<polyline points="{pts}" fill="none" stroke="#df6b41" stroke-width="{w_lava * 0.65:.2f}" stroke-linejoin="round" stroke-linecap="round"/>'
                f'</g>'
            )
    # Water & major barrier labels
    parts.append('<text x="837.0" y="530.0" class="water" pointer-events="none">Lake Reedwater</text>')
    parts.append('<text x="397.0" y="627.0" class="water" transform="rotate(-72 397 627)" pointer-events="none">Fallow River</text>')
    parts.append('<text x="530.0" y="255.0" class="barrierLabel" transform="rotate(-18 530 255)" pointer-events="none">Crown Escarpment</text>')
    parts.append('<text x="742.0" y="726.0" class="barrierLabel" transform="rotate(62 742 726)" pointer-events="none">Splitstone Gorge</text>')
    parts.append("</g>")
    return "".join(parts)


def build_rings_layer(survey: dict, include_outer: bool = True) -> str:
    cx, cy = spt(survey["meta"]["awakening_center"])
    rings = survey["meta"]["rings_m"]
    specs = [
        (float(rings[0]), "1.0 km · Home", "#f7e3a8", ".55", "5 3.5", 45),
        (float(rings[1]), "2.3 km · Middle", "#e5c88c", ".48", "7 4", 42),
    ]
    if include_outer:
        specs.append((float(rings[2]), "4.5 km · Outer", "#d6a57c", ".42", "9 5", 32))
    parts = ['<g id="rings" pointer-events="none">']
    for r_m, label, color, op, dash, deg in specs:
        r_svg = r_m / 6.0
        parts.append(
            f'<circle cx="{cx:.2f}" cy="{cy:.2f}" r="{r_svg:.2f}" fill="none" '
            f'stroke="{color}" stroke-opacity="{op}" stroke-width="1.15" stroke-dasharray="{dash}"/>'
        )
        rad = math.radians(deg)
        lx = cx + math.cos(rad) * r_svg
        ly = cy - math.sin(rad) * r_svg
        if 20 < lx < 970 and 20 < ly < 980:
            parts.append(f'<text x="{lx + 3:.2f}" y="{ly - 3:.2f}" class="ringLabel" fill="{color}">{esc(label)}</text>')
        # Also label outer 4.5 km arc inside visible corners (NE or SW)
        if r_m >= 4000:
            for deg2 in [135, 225, 315]:
                rad2 = math.radians(deg2)
                ax = cx + math.cos(rad2) * r_svg
                ay = cy - math.sin(rad2) * r_svg
                if 35 < ax < 940 and 25 < ay < 960:
                    parts.append(f'<text x="{ax:.2f}" y="{ay - 3:.2f}" class="ringLabel" fill="{color}" text-anchor="middle">{esc(label)}</text>')
                    break
    parts.append("</g>")
    return "".join(parts)


def build_roads_layer(survey: dict, interactive: bool = True) -> str:
    parts = ['<g id="roads">']
    order = {"bypass": 0, "rim": 1, "alternate": 2, "main": 3}
    routes = sorted(survey["authored"]["routes"], key=lambda r: order.get(r["kind"], 0))
    for rt in routes:
        pts = fmt_pts(rt["line"])
        kind = rt["kind"]
        mid = rt["line"][len(rt["line"]) // 2]
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(rt["id"].replace("_", " "), rt["id"], f"Road · {kind} ({rt['from']} → {rt['to']})", mid) if interactive else ""
        if kind == "main":
            parts.append(
                f'<g{cls} {attr}><title>{esc(rt["id"])} (main)</title>'
                f'<polyline points="{pts}" fill="none" stroke="{COLORS["road_main_case"]}" stroke-width="5.2" stroke-linejoin="round" stroke-linecap="round"/>'
                f'<polyline points="{pts}" fill="none" stroke="{COLORS["road_main"]}" stroke-width="2.6" stroke-linejoin="round" stroke-linecap="round"/>'
                f'</g>'
            )
        elif kind == "alternate":
            parts.append(
                f'<g{cls} {attr}><title>{esc(rt["id"])} (alternate)</title>'
                f'<polyline points="{pts}" fill="none" stroke="{COLORS["road_alt_case"]}" stroke-width="3.2" stroke-opacity=".65" stroke-linejoin="round" stroke-linecap="round"/>'
                f'<polyline points="{pts}" fill="none" stroke="{COLORS["road_alt"]}" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="4.5 3.5" opacity=".92"/>'
                f'</g>'
            )
        elif kind == "rim":
            parts.append(
                f'<g{cls} {attr}><title>{esc(rt["id"])} (rim)</title>'
                f'<polyline points="{pts}" fill="none" stroke="#2d2b22" stroke-width="3.2" stroke-opacity=".55" stroke-linejoin="round" stroke-linecap="round"/>'
                f'<polyline points="{pts}" fill="none" stroke="{COLORS["road_rim"]}" stroke-width="1.9" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="7 3" opacity=".88"/>'
                f'</g>'
            )
        elif kind == "bypass":
            parts.append(
                f'<g{cls} {attr}><title>{esc(rt["id"])} (bypass)</title>'
                f'<polyline points="{pts}" fill="none" stroke="#1e2d28" stroke-width="3.4" stroke-opacity=".65" stroke-linejoin="round" stroke-linecap="round"/>'
                f'<polyline points="{pts}" fill="none" stroke="{COLORS["road_bypass"]}" stroke-width="2.1" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="6 2.5 1.5 2.5" opacity=".92"/>'
                f'</g>'
            )
    parts.append("</g>")
    return "".join(parts)


def build_crossings_layer(survey: dict, interactive: bool = True) -> str:
    parts = ['<g id="crossings">']
    for cr in survey["authored"]["crossings"]:
        x, y = spt(cr["at"])
        kind = cr["kind"]
        fill = COLORS.get(kind, COLORS["ford"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(cr["name"], cr["id"], f"Crossing · {kind} · radius {cr['radius_m']:.0f} m · {cr['barrier']}", cr["at"]) if interactive else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(cr["name"])} · {esc(kind)}</title>'
            f'<rect x="{x - 3.8:.2f}" y="{y - 3.8:.2f}" width="7.6" height="7.6" transform="rotate(45 {x:.2f} {y:.2f})" '
            f'fill="{fill}" stroke="#223230" stroke-width="1.3"/>'
            f'</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_colonies_layer(survey: dict, interactive: bool = True, label_placer: LabelPlacer | None = None) -> str:
    parts = ['<g id="colonies">']
    for col in survey["authored"]["colonies"]:
        x, y = spt(col["at"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(col["name"], col["id"], f"Settlement · faction {col['faction']} · {col['region']} ({col['ring']} ring)", col["at"]) if interactive else ""
        tri = f"M{x - 8:.2f} {y + 7.5:.2f}L{x:.2f} {y - 8.5:.2f}L{x + 8:.2f} {y + 7.5:.2f}Z"
        label_svg = ""
        if label_placer is not None:
            pos = label_placer.place(
                x, y, col["name"], font_size=12.5,
                offsets=[(-11.0, -9.0, "end"), (11.0, -9.0, "start"), (11.0, 10.0, "start"), (-11.0, 10.0, "end")]
                if col["id"] == "shore"
                else [(11.0, -9.0, "start"), (-11.0, -9.0, "end"), (11.0, 10.0, "start"), (-11.0, 10.0, "end")]
            )
            if pos:
                label_svg = f'<text x="{pos[0]:.2f}" y="{pos[1]:.2f}" class="label" text-anchor="{pos[2]}">{esc(col["name"])}</text>'
        else:
            anchor = ' text-anchor="end"' if col["id"] == "shore" else ""
            lx = x - 11.0 if col["id"] == "shore" else x + 11.0
            label_svg = f'<text x="{lx:.2f}" y="{y - 10.0:.2f}" class="label"{anchor}>{esc(col["name"])}</text>'
        parts.append(
            f'<g{cls} {attr}><title>{esc(col["name"])}</title>'
            f'<path d="{tri}" fill="{COLORS["colony"]}" stroke="#24251c" stroke-width="1.8"/>'
            f'{label_svg}</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_outposts_layer(survey: dict, interactive: bool = True) -> str:
    parts = ['<g id="outposts">']
    for op in survey["authored"]["outposts"]:
        x, y = spt(op["at"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(op["name"].title(), op["id"], f"Outpost site · {op['resource']} · {op['region']}", op["at"]) if interactive else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(op["name"])} ({esc(op["region"])})</title>'
            f'<rect x="{x - 3.3:.2f}" y="{y - 3.3:.2f}" width="6.6" height="6.6" rx="1.2" '
            f'fill="{COLORS["outpost"]}" stroke="#2b2119" stroke-width="1.3"/>'
            f'</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_landmarks_layer(survey: dict, interactive: bool = True, label_placer: LabelPlacer | None = None, label_out: list[str] | None = None) -> str:
    parts = ['<g id="landmarks">']
    kind_fill = {
        "spring": "#67d5d1",
        "vista": "#fff0ab",
        "cave": "#9fd4ff",
        "cache": "#ff9e58",
        "apex": "#ff7a5c",
        "volcano": "#ff6a3c",
        "falls": "#78c8d8",
        "lake": "#78c8d8",
    }
    for lm in survey["authored"]["landmarks"]:
        x, y = spt(lm["at"])
        kind = lm["kind"]
        eff = lm.get("effect", "")
        sig = bool(lm.get("signature", False))
        fill = "#2a2024" if eff == "tar" else kind_fill.get(kind, "#f1e3c0")
        stroke = "#ef6c57" if eff == "tar" else "#27332c"
        r = 3.6 if sig else 2.8
        tag_str = f"Landmark · {kind}"
        if sig:
            tag_str += " · signature"
        if eff:
            tag_str += f" · effect: {eff}"
        tag_str += f" · {lm['region']}"
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(lm["name"], lm["id"], tag_str, lm["at"]) if interactive else ""
        extras = ""
        if eff == "tar":
            extras += f'<circle cx="{x:.2f}" cy="{y:.2f}" r="5.2" fill="none" stroke="#ef6c57" stroke-width="0.9" stroke-dasharray="1.8 1.2"/>'
        if sig:
            extras += f'<circle cx="{x:.2f}" cy="{y:.2f}" r="5.3" fill="none" stroke="#ffe599" stroke-width="0.85" opacity=".85"/>'
        label_svg = ""
        if label_placer is not None and (sig or lm["id"] in ("obsidian_cache", "tusk_sink")):
            pos = label_placer.place(x, y, lm["name"], font_size=7.6)
            if pos:
                t = f'<text x="{pos[0]:.2f}" y="{pos[1]:.2f}" class="sublabel" text-anchor="{pos[2]}">{esc(lm["name"])}</text>'
                if label_out is not None:
                    label_out.append(t)
                else:
                    label_svg = t
        elif interactive and lm["id"] in ("hollow_bark_cave", "obsidian_cache", "tusk_sink"):
            label_svg = f'<text x="{x + 6.5:.2f}" y="{y - 5.0:.2f}" class="sublabel">{esc(lm["name"])}</text>'
        parts.append(
            f'<g{cls} {attr}><title>{esc(lm["name"])} · {esc(kind)}{" (" + esc(eff) + ")" if eff else ""}</title>'
            f'{extras}<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.1f}" fill="{fill}" stroke="{stroke}" stroke-width="1.2"/>'
            f'{label_svg}</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_shrine_candidates_layer(survey: dict, interactive: bool = True) -> str:
    parts = ['<g id="shrine_candidates">']
    for sc in survey["authored"]["shrine_candidates"]:
        x, y = spt(sc["at"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(sc["id"].replace("_", " "), sc["id"], f"Shrine candidate · {sc['kind']} · {sc['region']} ({sc['ring']} ring)", sc["at"]) if interactive else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(sc["id"])} · {esc(sc["kind"])}</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="2.7" fill="{COLORS["shrine_cand"]}" fill-opacity="0.72" stroke="#2f222a" stroke-width="1.1"/>'
            f'</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_pois_layer(survey: dict, interactive: bool = True) -> str:
    parts = ['<g id="points_of_interest">']
    for poi in survey["authored"]["points_of_interest"]:
        x, y = spt(poi["at"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(poi["id"].replace("_", " "), poi["id"], f"Route POI · {poi['kind']} · {poi['meters']:.0f} m on {poi['route']}", poi["at"]) if interactive else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(poi["id"])} · {esc(poi["kind"])}</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="2.0" fill="{COLORS["poi"]}" stroke="#27332c" stroke-width="0.9"/>'
            f'</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_first_route_layer(survey: dict, interactive: bool = True) -> str:
    rt = survey["runtime"]
    rc = rt["route_constants"]
    route_pts = [rt["emergence"], rc["ROUTE_CAMP"], rc["ROUTE_WILDLIFE_VIEW"], rc["ROUTE_RAIDER_LANE"]]
    pts_str = fmt_pts(route_pts)
    camp_x, camp_y = spt(rc["ROUTE_CAMP"])
    meadow_x, meadow_y = spt(rc["ROUTE_MEADOW"])
    parts = ['<g id="first_route">']
    parts.append(
        f'<circle cx="{camp_x:.2f}" cy="{camp_y:.2f}" r="{rc["ROUTE_CAMP_RADIUS"] / 6.0:.2f}" '
        f'fill="{COLORS["route"]}" fill-opacity="0.08" stroke="{COLORS["route"]}" stroke-width="0.9" stroke-dasharray="2.5 1.8"/>'
    )
    parts.append(
        f'<circle cx="{meadow_x:.2f}" cy="{meadow_y:.2f}" r="{rc["ROUTE_MEADOW_REACH"] / 6.0:.2f}" '
        f'fill="#f0bc8f" fill-opacity="0.22" stroke="#f0bc8f" stroke-width="0.9"/>'
    )
    parts.append(
        f'<polyline points="{pts_str}" fill="none" stroke="{COLORS["route"]}" stroke-width="1.6" stroke-dasharray="2.5 1.5" stroke-linecap="round"/>'
    )
    names = ["1 · Waking Hollow emergence", "2 · First camp (ROUTE_CAMP)", "3 · Wildlife view", "4 · East raider lane"]
    for i, (nm, pt) in enumerate(zip(names, route_pts), 1):
        px, py = spt(pt)
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(nm, f"route_pin_{i}", "Job 30 First Route pin", pt) if interactive else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(nm)}</title>'
            f'<circle cx="{px:.2f}" cy="{py:.2f}" r="2.2" fill="#f9d18a" stroke="#222a21" stroke-width="0.9"/>'
            f'</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_bands_layer(survey: dict, interactive: bool = True, show_counts: bool = True) -> str:
    disp_color = {
        "friendly": COLORS["band_friendly"],
        "wary": COLORS["band_wary"],
        "hostile": COLORS["band_hostile"],
    }
    parts = ['<g id="bands">']
    for b in survey["runtime"]["bands"]:
        x, y = spt(b["home"])
        d = b["disposition"]
        fill = disp_color.get(d, COLORS["band_wary"])
        cnt = int(b["member_count"])
        cls = ' class="mark"' if interactive else ""
        kind_desc = f"Wild Band · {d} · {cnt} members · {b['region']} · {b['lineage']} (Lv {b['level']})"
        attr = site_attr(b["id"], b["id"], kind_desc, b["home"]) if interactive else ""
        r = 3.7 if show_counts else 3.1
        txt_fill = "#ffffff" if d == "hostile" else "#16201a"
        count_svg = f'<text x="{x:.2f}" y="{y + 1.45:.2f}" class="bandCount" fill="{txt_fill}">{cnt}</text>' if show_counts else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(b["id"])} · {esc(d)} · {cnt} members ({esc(b["region"])})</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.1f}" fill="{fill}" stroke="#16201a" stroke-width="0.95"/>'
            f'{count_svg}</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_reserves_layer(survey: dict, interactive: bool = True) -> str:
    parts = ['<g id="reserves">']
    for r in survey["runtime"]["reserves"]:
        x, y = spt(r["at"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(r["id"], r["id"], f"Wild Band vacant reserve · {r['region']}", r["at"]) if interactive else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(r["id"])} · vacant reserve</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="2.2" fill="{COLORS["reserve"]}" stroke="#19251f" stroke-width="0.8"/>'
            f'</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_gather_layer(survey: dict, interactive: bool = True) -> str:
    parts = ['<g id="gather">']
    for n in survey["runtime"]["player_nodes"]:
        x, y = spt(n["at"])
        mode = "hand pickup" if n["hand"] else "swing node"
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(n["id"], n["id"], f"Player node · {n['node_class']} ({n['resource']}, {mode}) · {n['site']}", n["at"]) if interactive else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(n["id"])} · {esc(n["node_class"])} ({esc(n["resource"])})</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="1.9" fill="{COLORS["gather"]}" stroke="#19251f" stroke-width="0.75"/>'
            f'</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_caves_layer(survey: dict, interactive: bool = True, label_placer: LabelPlacer | None = None, label_out: list[str] | None = None) -> str:
    parts = ['<g id="caves">']
    for cv in survey["runtime"]["caves"]:
        x, y = spt(cv["at"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(cv["name"], cv["id"], f"Cave mouth · {cv['kind']} · {cv['region']}", cv["at"]) if interactive else ""
        label_svg = ""
        if label_placer is not None and cv["id"] != "waking_hollow_mouth":
            short = cv["name"].replace(" Bone Cave", "").replace(" Cave", "")
            pos = label_placer.place(x, y, short, font_size=7.6)
            if pos:
                t = f'<text x="{pos[0]:.2f}" y="{pos[1]:.2f}" class="caveLabel" text-anchor="{pos[2]}">{esc(short)}</text>'
                if label_out is not None:
                    label_out.append(t)
                else:
                    label_svg = t
        parts.append(
            f'<g{cls} {attr}><title>{esc(cv["name"])} · cave mouth</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="3.5" fill="{COLORS["cave"]}" stroke="#162430" stroke-width="1.05"/>'
            f'<path d="M{x - 1.6:.2f} {y + 1.4:.2f}A1.6 1.8 0 0 1 {x + 1.6:.2f} {y + 1.4:.2f}Z" fill="#162430"/>'
            f'{label_svg}</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_nomad_layer(survey: dict, interactive: bool = True, label_placer: LabelPlacer | None = None, label_out: list[str] | None = None) -> str:
    at = survey["runtime"]["nomad_camp"]
    x, y = spt(at)
    cls = ' class="mark"' if interactive else ""
    attr = site_attr("Nomad camp", "nomad_camp", "Seed 3012 · faction 5 (Nomadic Cavemen)", at) if interactive else ""
    pts = []
    for i in range(10):
        ang = math.radians(i * 36 - 90)
        rad = 4.6 if i % 2 == 0 else 2.1
        pts.append(f"{x + math.cos(ang) * rad:.2f},{y + math.sin(ang) * rad:.2f}")
    label_svg = ""
    if label_placer is not None:
        pos = label_placer.place(x, y, "Nomad Camp", font_size=8.0)
        if pos:
            t = f'<text x="{pos[0]:.2f}" y="{pos[1]:.2f}" class="sublabel" text-anchor="{pos[2]}">Nomad Camp</text>'
            if label_out is not None:
                label_out.append(t)
            else:
                label_svg = t
    return (
        f'<g id="nomad"><g{cls} {attr}><title>Nomad camp · Seed 3012</title>'
        f'<polygon points="{" ".join(pts)}" fill="{COLORS["nomad"]}" stroke="#262012" stroke-width="1.1"/>'
        f'{label_svg}</g></g>'
    )


def build_active_shrines_layer(survey: dict, interactive: bool = True) -> str:
    ev_color = {
        "apex_hunt": COLORS["shrine_apex_hunt"],
        "beast_onslaught": COLORS["shrine_beast_onslaught"],
        "raid_waves": COLORS["shrine_raid_waves"],
        "hold_the_ritual": COLORS["shrine_hold_the_ritual"],
    }
    parts = ['<g id="active_shrines">']
    for sh in survey["runtime"]["active_shrines"]:
        x, y = spt(sh["at"])
        fill = ev_color.get(sh["event"], COLORS["shrine_beast_onslaught"])
        cls = ' class="mark"' if interactive else ""
        desc = f"Active shrine · {sh['title']} ({sh['kind']}) · {sh['status']} · Danger {sh['danger']} · {sh['reward_label']} · {sh['region']}"
        attr = site_attr(sh["id"].replace("_", " "), sh["id"], desc, sh["at"]) if interactive else ""
        # 4-point star
        d_star = (
            f"M{x:.2f} {y - 4.4:.2f}L{x + 1.5:.2f} {y - 1.5:.2f}L{x + 4.4:.2f} {y:.2f}"
            f"L{x + 1.5:.2f} {y + 1.5:.2f}L{x:.2f} {y + 4.4:.2f}L{x - 1.5:.2f} {y + 1.5:.2f}"
            f"L{x - 4.4:.2f} {y:.2f}L{x - 1.5:.2f} {y - 1.5:.2f}Z"
        )
        parts.append(
            f'<g{cls} {attr}><title>{esc(sh["id"])} · {esc(sh["title"])} ({esc(sh["status"])})</title>'
            f'<path d="{d_star}" fill="{fill}" stroke="#1a1f1b" stroke-width="1.05"/>'
            f'</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_territories_layer(survey: dict, interactive: bool = True) -> str:
    parts = ['<g id="territories">']
    for t in survey["wildlife"]["territories"]:
        x, y = spt(t["at"])
        r_svg = float(t["reach_m"]) / 6.0
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(f"{t['name']} territory", t["id"], f"Herd territory · {t['species']} ×{t['count']} · reach {t['reach_m']:.0f} m · {t['region']}", t["at"]) if interactive else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(t["name"])} ×{t["count"]} ({t["reach_m"]:.0f} m)</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r_svg:.2f}" fill="{COLORS["territory"]}" fill-opacity="0.16" stroke="{COLORS["territory"]}" stroke-width="0.9" stroke-dasharray="2.5 1.5"/>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="1.8" fill="{COLORS["territory"]}" stroke="#23201b" stroke-width="0.7"/>'
            f'</g>'
        )
    # Also plot live spawned herd animals as tiny dots
    for w in survey["wildlife"]["live"]:
        if w["category"] == "herd":
            wx, wy = spt(w["pos"])
            cls = ' class="mark"' if interactive else ""
            attr = site_attr(w["animal_name"], w["id"], f"Spawned herd wildlife · {w['animal_type']} · {w['region']}", w["pos"]) if interactive else ""
            parts.append(
                f'<g{cls} {attr}><title>{esc(w["animal_name"])}</title>'
                f'<circle cx="{wx:.2f}" cy="{wy:.2f}" r="1.15" fill="#ffd9b3" stroke="#241e18" stroke-width="0.45"/>'
                f'</g>'
            )
    parts.append("</g>")
    return "".join(parts)


def build_apexes_layer(survey: dict, interactive: bool = True, label_placer: LabelPlacer | None = None, label_out: list[str] | None = None) -> str:
    parts = ['<g id="apexes">']
    live_by_reg = {w["region"]: w for w in survey["wildlife"]["live"] if w["category"] == "apex"}
    for ax in survey["wildlife"]["apexes_authored"]:
        reg = ax["region"]
        live = live_by_reg.get(reg)
        pt = live["pos"] if live else ax["at"]
        x, y = spt(pt)
        r_svg = float(ax["radius_m"]) / 6.0
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(ax["name"], ax["id"], f"Regional Apex · {ax['species']} · home range {ax['radius_m']:.0f} m · {reg}", pt) if interactive else ""
        label_svg = ""
        if label_placer is not None:
            pos = label_placer.place(x, y, ax["name"], font_size=8.2)
            if pos:
                t = f'<text x="{pos[0]:.2f}" y="{pos[1]:.2f}" class="apexLabel" text-anchor="{pos[2]}">{esc(ax["name"])}</text>'
                if label_out is not None:
                    label_out.append(t)
                else:
                    label_svg = t
        parts.append(
            f'<g{cls} {attr}><title>{esc(ax["name"])} · {esc(reg)} ({ax["radius_m"]:.0f} m range)</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r_svg:.2f}" fill="{COLORS["apex"]}" fill-opacity="0.14" stroke="{COLORS["apex"]}" stroke-width="1.25" stroke-dasharray="3.5 2"/>'
            f'<polygon points="{x:.2f},{y - 4.4:.2f} {x + 4.0:.2f},{y:.2f} {x:.2f},{y + 4.4:.2f} {x - 4.0:.2f},{y:.2f}" fill="{COLORS["apex"]}" stroke="#211412" stroke-width="1.1"/>'
            f'{label_svg}</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_glassfin_layer(survey: dict, interactive: bool = True, label_placer: LabelPlacer | None = None, label_out: list[str] | None = None) -> str:
    parts = ['<g id="glassfin">']
    for w in survey["wildlife"]["live"]:
        if w["category"] != "glassfin":
            continue
        x, y = spt(w["pos"])
        r_m = float(w.get("territory_radius_m") or 30.0)
        r_svg = r_m / 6.0
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(w["animal_name"], w["id"], f"Glassfin live territory · {w['region']} · territory radius {r_m:.0f} m", w["pos"]) if interactive else ""
        label_svg = ""
        if label_placer is not None:
            pos = label_placer.place(x, y, "Glassfin", font_size=8.2)
            if pos:
                t = f'<text x="{pos[0]:.2f}" y="{pos[1]:.2f}" class="glassfinLabel" text-anchor="{pos[2]}">Glassfin</text>'
                if label_out is not None:
                    label_out.append(t)
                else:
                    label_svg = t
        parts.append(
            f'<g{cls} {attr}><title>Glassfin · Siltfen Marsh ({r_m:.0f} m territory)</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r_svg:.2f}" fill="{COLORS["glassfin"]}" fill-opacity="0.20" stroke="{COLORS["glassfin"]}" stroke-width="1.35" stroke-dasharray="3 1.8"/>'
            f'<polygon points="{x:.2f},{y - 4.2:.2f} {x + 4.2:.2f},{y + 2.6:.2f} {x - 4.2:.2f},{y + 2.6:.2f}" fill="{COLORS["glassfin"]}" stroke="#0d2930" stroke-width="1.05"/>'
            f'{label_svg}</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_triceratops_layer(survey: dict, interactive: bool = True, label_placer: LabelPlacer | None = None, label_out: list[str] | None = None) -> str:
    parts = ['<g id="triceratops">']
    for h in survey["wildlife"]["triceratops_herds_authored"]:
        x, y = spt(h["at"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(f"Triceratops Herd ({h['region']})", h["id"], f"Triceratops herd · {h['count']} animals · {h['region']}", h["at"]) if interactive else ""
        label_svg = ""
        if label_placer is not None:
            pos = label_placer.place(x, y, "Triceratops x3", font_size=7.6)
            if pos:
                t = f'<text x="{pos[0]:.2f}" y="{pos[1]:.2f}" class="sublabel" text-anchor="{pos[2]}">Triceratops ×3</text>'
                if label_out is not None:
                    label_out.append(t)
                else:
                    label_svg = t
        parts.append(
            f'<g{cls} {attr}><title>Triceratops Herd ({esc(h["region"])})</title>'
            f'<circle cx="{x:.2f}" cy="{y:.2f}" r="3.4" fill="{COLORS["triceratops"]}" fill-opacity="0.22" stroke="{COLORS["triceratops"]}" stroke-width="1.2"/>'
            f'{label_svg}</g>'
        )
    for w in survey["wildlife"]["live"]:
        if w["category"] == "triceratops":
            wx, wy = spt(w["pos"])
            cls = ' class="mark"' if interactive else ""
            attr = site_attr("Triceratops", w["id"], f"Spawned Triceratops · {w['region']}", w["pos"]) if interactive else ""
            parts.append(
                f'<g{cls} {attr}><title>Triceratops ({esc(w["region"])})</title>'
                f'<circle cx="{wx:.2f}" cy="{wy:.2f}" r="2.1" fill="{COLORS["triceratops"]}" stroke="#281c10" stroke-width="0.8"/>'
                f'</g>'
            )
    parts.append("</g>")
    return "".join(parts)


def build_flyer_nests_layer(survey: dict, interactive: bool = True, label_placer: LabelPlacer | None = None, label_out: list[str] | None = None) -> str:
    parts = ['<g id="flyer_nests">']
    for fn in survey["wildlife"]["flyer_nests"]:
        nx, ny = spt(fn["position"])
        rx, ry = spt(fn["road"])
        cls = ' class="mark"' if interactive else ""
        attr = site_attr(f"{fn['name']} Nest", fn["id"], f"Flyer nest · {fn['species']} · {fn['region']}", fn["position"]) if interactive else ""
        label_svg = ""
        if label_placer is not None:
            short = "Azhdarchid" if fn["species"] == "AZHDARCHID" else "Teratorn"
            pos = label_placer.place(nx, ny, short, font_size=7.6)
            if pos:
                t = f'<text x="{pos[0]:.2f}" y="{pos[1]:.2f}" class="flyerLabel" text-anchor="{pos[2]}">{esc(short)}</text>'
                if label_out is not None:
                    label_out.append(t)
                else:
                    label_svg = t
        parts.append(
            f'<g{cls} {attr}><title>{esc(fn["name"])} Nest ({esc(fn["region"])})</title>'
            f'<line x1="{rx:.2f}" y1="{ry:.2f}" x2="{nx:.2f}" y2="{ny:.2f}" stroke="{COLORS["flyer"]}" stroke-width="0.9" stroke-dasharray="1.6 1.2"/>'
            f'<circle cx="{nx:.2f}" cy="{ny:.2f}" r="4.0" fill="{COLORS["flyer"]}" fill-opacity="0.22" stroke="{COLORS["flyer"]}" stroke-width="1.15"/>'
            f'<path d="M{nx - 3.0:.2f} {ny + 1.0:.2f}L{nx:.2f} {ny - 2.6:.2f}L{nx + 3.0:.2f} {ny + 1.0:.2f}" fill="none" stroke="#e8f6ff" stroke-width="1.25" stroke-linecap="round"/>'
            f'{label_svg}</g>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_regional_fauna_layer(survey: dict, interactive: bool = True) -> str:
    tier_color = {
        "SKITTISH_PREY": COLORS["fauna_prey"],
        "PASSIVE_GRAZER": COLORS["fauna_grazer"],
        "TERRITORIAL_PREDATOR": COLORS["fauna_pred"],
        "AMBIENT_FAUNA": COLORS["fauna_ambient"],
    }
    parts = ['<g id="regional_fauna">']
    for w in survey["wildlife"]["live"]:
        if w["category"] != "regional_fauna":
            continue
        x, y = spt(w["pos"])
        fill = tier_color.get(w["ecology_tier"], COLORS["fauna_grazer"])
        cls = ' class="mark"' if interactive else ""
        desc = f"Regional fauna · {w['ecology_tier']} · base {w['animal_type']} · {w['region']}"
        attr = site_attr(w["animal_name"], w["id"], desc, w["pos"]) if interactive else ""
        parts.append(
            f'<g{cls} {attr}><title>{esc(w["animal_name"])} · {esc(w["ecology_tier"])} ({esc(w["region"])})</title>'
            f'<polygon points="{x:.2f},{y - 2.8:.2f} {x + 2.8:.2f},{y:.2f} {x:.2f},{y + 2.8:.2f} {x - 2.8:.2f},{y:.2f}" '
            f'fill="{fill}" stroke="#1c241e" stroke-width="0.85"/>'
            f'</g>'
        )
    parts.append("</g>")
    return "".join(parts)


SVG_SHARED_CSS = (
    ".region{font:bold 16.5px Georgia,serif;fill:#f9edcb;stroke:#1a251e;stroke-width:4;paint-order:stroke;letter-spacing:1.4px;text-anchor:middle}"
    ".label{font:bold 12.5px Arial,sans-serif;fill:#fff3cf;stroke:#1d241e;stroke-width:3.6;paint-order:stroke}"
    ".sublabel{font:bold 7.8px Arial,sans-serif;fill:#f2e7c8;stroke:#18201a;stroke-width:2.6;paint-order:stroke}"
    ".caveLabel{font:bold 7.6px Arial,sans-serif;fill:#bae0ff;stroke:#14202b;stroke-width:2.5;paint-order:stroke}"
    ".apexLabel{font:bold 8.4px Arial,sans-serif;fill:#ffc1b3;stroke:#24110f;stroke-width:2.8;paint-order:stroke}"
    ".glassfinLabel{font:bold 8.4px Arial,sans-serif;fill:#a5f3fc;stroke:#0d2329;stroke-width:2.8;paint-order:stroke}"
    ".flyerLabel{font:bold 7.6px Arial,sans-serif;fill:#bde3ff;stroke:#132333;stroke-width:2.5;paint-order:stroke}"
    ".bandCount{font:bold 4.4px Arial,sans-serif;text-anchor:middle;pointer-events:none}"
    ".water{font:italic 14px Georgia,serif;fill:#e2f2e8;stroke:#204047;stroke-width:3.2;paint-order:stroke}"
    ".barrierLabel{font:italic 9.5px Georgia,serif;fill:#ebd7b7;stroke:#241d17;stroke-width:2.6;paint-order:stroke;text-anchor:middle}"
    ".ringLabel{font:bold 8.5px Arial,sans-serif;stroke:#1b241d;stroke-width:2.6;paint-order:stroke}"
    ".grid{font:bold 9.5px Arial,sans-serif;fill:#fff4d6;stroke:#1e241e;stroke-width:2.4;paint-order:stroke}"
    ".gridMinor{font:7.8px Arial,sans-serif;fill:#e8ddc0;fill-opacity:0.85;stroke:#1e241e;stroke-width:2.0;paint-order:stroke}"
    ".hudText{font:8.5px Arial,sans-serif;fill:#f3ebd6}"
    ".hudTitle{font:bold 11.5px Georgia,serif;fill:#ecc584;letter-spacing:.6px}"
    ".hudSub{font:7.8px Arial,sans-serif;fill:#c5ccb8}"
)


def build_hud_overlay(is_full: bool) -> str:
    parts = ['<g id="map_hud" pointer-events="none">']
    # NW Title Badge (x: 16..204, y: 18..72) — verified 0 marker overlap
    subtitle = "FULL WORLDBUILDING REFERENCE · SEED 3012" if is_full else "CLEAN BASE DRAFTING MAP · NORTH UP"
    parts.append(
        '<rect x="16" y="18" width="188" height="54" rx="5" fill="#17201b" fill-opacity="0.88" stroke="#4b5c50" stroke-width="1"/>'
        '<text x="26" y="36" class="hudTitle">CROWN RIDGES · 6 × 6 KM</text>'
        f'<text x="26" y="49" class="hudSub">{subtitle}</text>'
        f'<text x="26" y="61" class="hudSub">World X / Z in metres · 1 px = 2 m ({PARITY_REV} / {HEAD_REV})</text>'
    )
    # NE North Arrow (x: 936..984, y: 20..76)
    parts.append(
        '<rect x="938" y="18" width="46" height="58" rx="5" fill="#17201b" fill-opacity="0.88" stroke="#4b5c50" stroke-width="1"/>'
        '<text x="961" y="33" text-anchor="middle" class="hudTitle">N</text>'
        '<path d="M951 67l10-27 10 27-10-6Z" fill="#f0e4c7" stroke="#243229" stroke-width="0.9"/>'
    )
    # SW Scale Bar (x: 16..176, y: 926..984)
    parts.append(
        '<rect x="16" y="926" width="160" height="58" rx="5" fill="#17201b" fill-opacity="0.88" stroke="#4b5c50" stroke-width="1"/>'
        '<text x="26" y="942" class="hudSub">SCALE · 1 SVG UNIT = 6 M</text>'
        '<path d="M26 965h133.33 m-133.33 -5v10 m66.67 -10v10 m66.66 -10v10" fill="none" stroke="#f0e4c7" stroke-width="1.8"/>'
        '<text x="26" y="955" class="hudText">0</text>'
        '<text x="92.6" y="955" class="hudText" text-anchor="middle">400 m</text>'
        '<text x="159.3" y="955" class="hudText" text-anchor="end">800 m</text>'
        '<text x="26" y="978" class="hudSub">Grid: 500 m minor · 1000 m major</text>'
    )
    # SE-South Legend Box (x: 562..928, y: 916..984) — verified 0 marker overlap
    if not is_full:
        parts.append(
            '<rect x="616" y="922" width="312" height="62" rx="5" fill="#17201b" fill-opacity="0.90" stroke="#4b5c50" stroke-width="1"/>'
            '<text x="626" y="936" class="hudTitle" style="font-size:9px">BASE CARTOGRAPHY LEGEND</text>'
            # Row 1: Roads
            f'<line x1="626" y1="949" x2="646" y2="949" stroke="{COLORS["road_main"]}" stroke-width="2.6"/>'
            '<text x="650" y="952" class="hudText">Main road</text>'
            f'<line x1="704" y1="949" x2="724" y2="949" stroke="{COLORS["road_alt"]}" stroke-width="1.8" stroke-dasharray="4 2.5"/>'
            '<text x="728" y="952" class="hudText">Alternate</text>'
            f'<line x1="780" y1="949" x2="800" y2="949" stroke="{COLORS["road_rim"]}" stroke-width="1.8" stroke-dasharray="6 2.5"/>'
            '<text x="804" y="952" class="hudText">Rim</text>'
            f'<line x1="836" y1="949" x2="856" y2="949" stroke="{COLORS["road_bypass"]}" stroke-width="2" stroke-dasharray="5 2 1.5 2"/>'
            '<text x="860" y="952" class="hudText">Bypass</text>'
            # Row 2: Markers & Barriers & Rings
            f'<path d="M629 972L634 962L639 972Z" fill="{COLORS["colony"]}" stroke="#24251c" stroke-width="1"/>'
            '<text x="644" y="971" class="hudText">Settlement (5)</text>'
            f'<rect x="708" y="963" width="6.5" height="6.5" transform="rotate(45 711.2 966.2)" fill="{COLORS["ford"]}" stroke="#223230" stroke-width="1"/>'
            '<text x="720" y="971" class="hudText">Crossing (11)</text>'
            '<line x1="784" y1="967" x2="802" y2="967" stroke="#d9c298" stroke-width="1.6" stroke-dasharray="2.5 2.5"/>'
            '<text x="806" y="971" class="hudText">Cliff / Gorge</text>'
            '<line x1="864" y1="967" x2="880" y2="967" stroke="#f7e3a8" stroke-width="1.1" stroke-dasharray="4 2.5"/>'
            '<text x="884" y="971" class="hudText">1 / 2.3 km</text>'
        )
    else:
        parts.append(
            '<rect x="546" y="914" width="386" height="72" rx="5" fill="#17201b" fill-opacity="0.92" stroke="#4b5c50" stroke-width="1"/>'
            '<text x="555" y="927" class="hudTitle" style="font-size:8.6px">REFERENCE LEGEND · SEED 3012</text>'
            # Col 1 (x=555): Roads + Rings + POI
            f'<line x1="555" y1="939" x2="569" y2="939" stroke="{COLORS["road_main"]}" stroke-width="2.4"/>'
            '<text x="573" y="942" class="hudText" style="font-size:7.3px">Main</text>'
            f'<line x1="596" y1="939" x2="610" y2="939" stroke="{COLORS["road_alt"]}" stroke-width="1.6" stroke-dasharray="3.5 2"/>'
            '<text x="614" y="942" class="hudText" style="font-size:7.3px">Alt</text>'
            f'<line x1="555" y1="952" x2="569" y2="952" stroke="{COLORS["road_rim"]}" stroke-width="1.6" stroke-dasharray="5 2"/>'
            '<text x="573" y="955" class="hudText" style="font-size:7.3px">Rim</text>'
            f'<line x1="596" y1="952" x2="610" y2="952" stroke="{COLORS["road_bypass"]}" stroke-width="1.8" stroke-dasharray="4 1.5 1 1.5"/>'
            '<text x="614" y="955" class="hudText" style="font-size:7.3px">Bypass</text>'
            '<line x1="555" y1="965" x2="569" y2="965" stroke="#f7e3a8" stroke-width="1.1" stroke-dasharray="3.5 2"/>'
            '<text x="573" y="968" class="hudText" style="font-size:7.3px">1 / 2.3 / 4.5 km</text>'
            f'<circle cx="560" cy="977" r="2.1" fill="{COLORS["poi"]}" stroke="#27332c" stroke-width=".7"/>'
            '<text x="573" y="980" class="hudText" style="font-size:7.3px">Route POI (77)</text>'
            # Col 2 (x=646): Authored
            f'<path d="M646 942L650 934L654 942Z" fill="{COLORS["colony"]}" stroke="#24251c" stroke-width=".9"/>'
            '<text x="659" y="942" class="hudText" style="font-size:7.3px">Settlement (5)</text>'
            f'<rect x="647" y="948" width="5.5" height="5.5" transform="rotate(45 649.8 950.8)" fill="{COLORS["ford"]}" stroke="#223230" stroke-width=".9"/>'
            '<text x="659" y="955" class="hudText" style="font-size:7.3px">Crossing (11)</text>'
            f'<rect x="647" y="961" width="5.5" height="5.5" rx="1" fill="{COLORS["outpost"]}" stroke="#2b2119" stroke-width=".9"/>'
            '<text x="659" y="968" class="hudText" style="font-size:7.3px">Outpost (7)</text>'
            '<circle cx="650" cy="977" r="2.5" fill="#f1e3c0" stroke="#27332c" stroke-width=".9"/>'
            '<text x="659" y="980" class="hudText" style="font-size:7.3px">Landmark (48)</text>'
            # Col 3 (x=726): Runtime
            f'<circle cx="730" cy="939" r="3" fill="{COLORS["band_friendly"]}" stroke="#16201a" stroke-width=".8"/>'
            '<text x="737" y="942" class="hudText" style="font-size:7.3px">Band: Friendly (11)</text>'
            f'<circle cx="730" cy="952" r="3" fill="{COLORS["band_wary"]}" stroke="#16201a" stroke-width=".8"/>'
            '<text x="737" y="955" class="hudText" style="font-size:7.3px">Band: Wary (29)</text>'
            f'<circle cx="730" cy="965" r="3" fill="{COLORS["band_hostile"]}" stroke="#16201a" stroke-width=".8"/>'
            '<text x="737" y="968" class="hudText" style="font-size:7.3px">Band: Hostile (8)</text>'
            f'<circle cx="730" cy="977" r="2.1" fill="{COLORS["reserve"]}" stroke="#19251f" stroke-width=".7"/>'
            '<text x="737" y="980" class="hudText" style="font-size:7.3px">Reserve (32)</text>'
            # Col 4 (x=822): Caves, Shrines, Wildlife
            f'<circle cx="826" cy="939" r="2.8" fill="{COLORS["cave"]}" stroke="#162430" stroke-width=".8"/>'
            '<text x="833" y="942" class="hudText" style="font-size:7.3px">Cave (5) / Nodes (23)</text>'
            f'<circle cx="826" cy="952" r="2.7" fill="{COLORS["shrine_apex_hunt"]}" stroke="#1a1f1b" stroke-width=".8"/>'
            '<text x="833" y="955" class="hudText" style="font-size:7.3px">Active Shrine (15)</text>'
            f'<circle cx="826" cy="965" r="2.9" fill="{COLORS["apex"]}" fill-opacity=".28" stroke="{COLORS["apex"]}" stroke-width="1"/>'
            '<text x="833" y="968" class="hudText" style="font-size:7.3px">Apex (8) / Herd (22)</text>'
            f'<circle cx="826" cy="977" r="2.8" fill="{COLORS["glassfin"]}" fill-opacity=".28" stroke="{COLORS["glassfin"]}" stroke-width="1"/>'
            '<text x="833" y="980" class="hudText" style="font-size:7.3px">Glassfin / Nests / Fauna</text>'
        )
    parts.append("</g>")
    return "".join(parts)


def build_clean_base_svg(survey: dict, terrain_b64: str) -> str:
    clean_regions = {
        "home": (590.33, 393.00),
        "forest": (216.67, 318.67),
        "shore": (814.67, 371.67),
        "ridge": (585.00, 107.00),
        "badlands": (332.00, 812.00),
        "canyon": (618.00, 695.00),
        "peaks": (235.00, 185.00),
        "marsh": (830.00, 793.83),
    }
    placer = LabelPlacer([
        (14, 16, 208, 76),    # NW title
        (934, 16, 988, 80),   # NE north arrow
        (14, 922, 180, 988),  # SW scale bar
        (612, 918, 932, 988), # SE legend
    ])
    for col in survey["authored"]["colonies"]:
        x, y = spt(col["at"])
        placer.add_obstacle(x, y, 8.0)

    inner = [
        f'<style>{SVG_SHARED_CSS}</style>',
        f'<image width="1000" height="1000" image-rendering="auto" href="{terrain_b64}"/>',
        build_grid_layer(include_500m=True, for_export=True),
        build_barriers_layer(survey, interactive=False),
        build_rings_layer(survey, include_outer=False),
        build_roads_layer(survey, interactive=False),
        build_regions_layer(survey, interactive=False, muted_labels=False, label_pos_override=clean_regions),
        build_crossings_layer(survey, interactive=False),
        build_colonies_layer(survey, interactive=False, label_placer=placer),
        build_hud_overlay(is_full=False),
    ]
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" width="3000" height="3000" '
        'viewBox="0 0 1000 1000" aria-label="Crown Ridges Clean Base Map">\n'
        + "".join(inner)
        + "\n</svg>\n"
    )


def build_full_reference_svg(survey: dict, terrain_b64: str) -> str:
    ref_regions = {
        "home": (590.33, 393.00),
        "forest": (196.00, 276.00),
        "shore": (814.67, 371.67),
        "ridge": (728.00, 62.00),
        "badlands": (325.00, 812.00),
        "canyon": (592.00, 682.00),
        "peaks": (215.00, 172.00),
        "marsh": (830.00, 793.83),
    }
    placer = LabelPlacer([
        (14, 16, 208, 76),     # NW title
        (934, 16, 988, 80),    # NE north arrow
        (14, 922, 180, 988),   # SW scale bar
        (542, 910, 936, 990),  # SE legend
    ])
    for r in survey["authored"]["regions"]:
        rx, ry = ref_regions[r["id"]]
        half_w = len(r["name"]) * 5.4
        placer.boxes.append((rx - half_w, ry - 14.0, rx + half_w, ry + 5.0))
    placer.boxes.append((785, 515, 895, 536))  # Lake Reedwater
    placer.boxes.append((378, 575, 425, 675))  # Fallow River
    placer.boxes.append((485, 240, 575, 268))  # Crown Escarpment
    placer.boxes.append((715, 690, 770, 765))  # Splitstone Gorge
    for col in survey["authored"]["colonies"]:
        x, y = spt(col["at"])
        placer.add_obstacle(x, y, 8.5)
    for lm in survey["authored"]["landmarks"]:
        x, y = spt(lm["at"])
        placer.add_obstacle(x, y, 4.5)
    for b in survey["runtime"]["bands"]:
        x, y = spt(b["home"])
        placer.add_obstacle(x, y, 4.4)
    for op in survey["authored"]["outposts"]:
        x, y = spt(op["at"])
        placer.add_obstacle(x, y, 4.2)
    for sh in survey["runtime"]["active_shrines"]:
        x, y = spt(sh["at"])
        placer.add_obstacle(x, y, 4.6)
    for ax in survey["wildlife"]["apexes_authored"]:
        x, y = spt(ax["at"])
        placer.add_obstacle(x, y, 4.8)
    for cv in survey["runtime"]["caves"]:
        x, y = spt(cv["at"])
        placer.add_obstacle(x, y, 4.4)
    for fn in survey["wildlife"]["flyer_nests"]:
        x, y = spt(fn["position"])
        placer.add_obstacle(x, y, 4.6)
    nx, ny = spt(survey["runtime"]["nomad_camp"])
    placer.add_obstacle(nx, ny, 5.2)
    for h in survey["wildlife"]["triceratops_herds_authored"]:
        x, y = spt(h["at"])
        placer.add_obstacle(x, y, 4.5)
    for cr in survey["authored"]["crossings"]:
        x, y = spt(cr["at"])
        placer.add_obstacle(x, y, 4.2)

    labels_top: list[str] = []
    colonies_svg = build_colonies_layer(survey, interactive=False, label_placer=placer)
    apexes_svg = build_apexes_layer(survey, interactive=False, label_placer=placer, label_out=labels_top)
    glassfin_svg = build_glassfin_layer(survey, interactive=False, label_placer=placer, label_out=labels_top)
    caves_svg = build_caves_layer(survey, interactive=False, label_placer=placer, label_out=labels_top)
    nomad_svg = build_nomad_layer(survey, interactive=False, label_placer=placer, label_out=labels_top)
    flyers_svg = build_flyer_nests_layer(survey, interactive=False, label_placer=placer, label_out=labels_top)
    trikes_svg = build_triceratops_layer(survey, interactive=False, label_placer=placer, label_out=labels_top)
    landmarks_svg = build_landmarks_layer(survey, interactive=False, label_placer=placer, label_out=labels_top)

    inner = [
        f'<style>{SVG_SHARED_CSS}</style>',
        f'<image width="1000" height="1000" image-rendering="auto" href="{terrain_b64}"/>',
        build_grid_layer(include_500m=True, for_export=True),
        build_barriers_layer(survey, interactive=False),
        build_rings_layer(survey, include_outer=True),
        build_roads_layer(survey, interactive=False),
        build_regions_layer(survey, interactive=False, muted_labels=True, label_pos_override=ref_regions),
        build_pois_layer(survey, interactive=False),
        build_crossings_layer(survey, interactive=False),
        build_outposts_layer(survey, interactive=False),
        build_shrine_candidates_layer(survey, interactive=False),
        build_territories_layer(survey, interactive=False),
        apexes_svg,
        glassfin_svg,
        trikes_svg,
        flyers_svg,
        build_regional_fauna_layer(survey, interactive=False),
        build_reserves_layer(survey, interactive=False),
        build_bands_layer(survey, interactive=False, show_counts=True),
        build_gather_layer(survey, interactive=False),
        landmarks_svg,
        caves_svg,
        build_active_shrines_layer(survey, interactive=False),
        nomad_svg,
        build_first_route_layer(survey, interactive=False),
        colonies_svg,
        '<g id="reference_labels" pointer-events="none">' + "".join(labels_top) + "</g>",
        build_hud_overlay(is_full=True),
    ]
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" width="3000" height="3000" '
        'viewBox="0 0 1000 1000" aria-label="Crown Ridges Full Reference Map">\n'
        + "".join(inner)
        + "\n</svg>\n"
    )


def extract_route_detail_inset() -> str:
    txt = JOB30_HTML.read_text(encoding="utf8")
    m = re.search(r'(<section class="panel" id="routeDetail">.*?</section>)', txt, re.S)
    if not m:
        return ""
    return m.group(1)


def build_interactive_html(survey: dict, terrain_b64: str, initial_pins: list[dict]) -> str:
    route_detail = extract_route_detail_inset()

    svg_inner = "".join([
        f'<style>{SVG_SHARED_CSS} .mark{{cursor:pointer}} .mark:hover>*{{stroke:#ffffff;stroke-width:2.5}} .pintext{{font:bold 9px Arial,sans-serif;fill:#1b201b;text-anchor:middle;pointer-events:none}} .annLabel{{font:bold 8.5px Arial,sans-serif;fill:#fff8e6;stroke:#18201a;stroke-width:2.6;paint-order:stroke;pointer-events:none}}</style>',
        '<defs><marker id="arr" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4.2" markerHeight="4.2" orient="auto-start-reverse"><path d="M0 1L10 5L0 9z" fill="#fff4d4" stroke="#1b241d" stroke-width="1"/></marker></defs>',
        f'<image width="1000" height="1000" image-rendering="auto" href="{terrain_b64}"/>',
        build_grid_layer(include_500m=True, for_export=False),
        build_barriers_layer(survey, interactive=True),
        build_rings_layer(survey, include_outer=True),
        build_roads_layer(survey, interactive=True),
        build_regions_layer(survey, interactive=True, muted_labels=False),
        build_pois_layer(survey, interactive=True),
        build_crossings_layer(survey, interactive=True),
        build_outposts_layer(survey, interactive=True),
        build_shrine_candidates_layer(survey, interactive=True),
        build_territories_layer(survey, interactive=True),
        build_apexes_layer(survey, interactive=True, label_placer=None),
        build_glassfin_layer(survey, interactive=True, label_placer=None),
        build_triceratops_layer(survey, interactive=True, label_placer=None),
        build_flyer_nests_layer(survey, interactive=True, label_placer=None),
        build_regional_fauna_layer(survey, interactive=True),
        build_reserves_layer(survey, interactive=True),
        build_bands_layer(survey, interactive=True, show_counts=True),
        build_gather_layer(survey, interactive=True),
        build_landmarks_layer(survey, interactive=True, label_placer=None),
        build_caves_layer(survey, interactive=True, label_placer=None),
        build_active_shrines_layer(survey, interactive=True),
        build_nomad_layer(survey, interactive=True, label_placer=None),
        build_first_route_layer(survey, interactive=True),
        build_colonies_layer(survey, interactive=True, label_placer=None),
        '<g pointer-events="none"><rect x="24" y="922" width="194" height="54" rx="4" fill="#202b25" opacity=".88"/><path d="M38 954h166.67 m-166.67 -5v10 m83.33 -10v10 m83.34 -10v10" fill="none" stroke="#f0e4c7" stroke-width="2"/><text x="38" y="942" class="grid">0</text><text x="121.3" y="942" class="grid" text-anchor="middle">500 m</text><text x="204.6" y="942" class="grid" text-anchor="end">1 km</text><path d="M952 65l10-27 10 27-10-6Z" fill="#f0e4c7" stroke="#243229"/><text x="962" y="31" text-anchor="middle" class="label">N</text></g>',
        '<g id="pins"></g>',
        '<g id="draftLayer" pointer-events="none"></g>',
        '<g id="selRing" pointer-events="none"></g>',
    ])

    # Hide shrine_candidates & points_of_interest initially via style="display:none" matching checkbox state
    svg_inner = svg_inner.replace('<g id="shrine_candidates">', '<g id="shrine_candidates" style="display:none">')
    svg_inner = svg_inner.replace('<g id="points_of_interest">', '<g id="points_of_interest" style="display:none">')

    counts = {
        "regions": len(survey["authored"]["regions"]),
        "barriers": len(survey["authored"]["barriers"]),
        "roads": len(survey["authored"]["routes"]),
        "crossings": len(survey["authored"]["crossings"]),
        "colonies": len(survey["authored"]["colonies"]),
        "outposts": len(survey["authored"]["outposts"]),
        "landmarks": len(survey["authored"]["landmarks"]),
        "shrine_candidates": len(survey["authored"]["shrine_candidates"]),
        "points_of_interest": len(survey["authored"]["points_of_interest"]),
        "bands": len(survey["runtime"]["bands"]),
        "reserves": len(survey["runtime"]["reserves"]),
        "gather": len(survey["runtime"]["player_nodes"]),
        "caves": len(survey["runtime"]["caves"]),
        "active_shrines": len(survey["runtime"]["active_shrines"]),
        "territories": len(survey["wildlife"]["territories"]),
        "apexes": len(survey["wildlife"]["apexes_authored"]),
        "triceratops": len(survey["wildlife"]["triceratops_herds_authored"]),
        "flyer_nests": len(survey["wildlife"]["flyer_nests"]),
        "regional_fauna": sum(1 for w in survey["wildlife"]["live"] if w["category"] == "regional_fauna"),
    }

    layers_html = f"""
<section class="panel">
  <div class="rowBetween"><h2>Map layers</h2><span class="miniBtns"><button id="layersAll" type="button">All</button><button id="layersBase" type="button">Base</button></span></div>
  <div class="groupTitle">Authored Geography</div>
  <div class="legend">
    <label><input type="checkbox" data-layer="regions" checked> Regions ({counts['regions']})</label>
    <label><input type="checkbox" data-layer="barriers" checked> Barriers (5)</label>
    <label><input type="checkbox" data-layer="roads" checked> Roads ({counts['roads']})</label>
    <label><input type="checkbox" data-layer="crossings" checked> <b style="color:{COLORS['ford']}">◆</b>Crossings ({counts['crossings']})</label>
    <label><input type="checkbox" data-layer="colonies" checked> <b style="color:{COLORS['colony']}">▲</b>Settlements ({counts['colonies']})</label>
    <label><input type="checkbox" data-layer="outposts" checked> <b style="color:{COLORS['outpost']}">■</b>Outposts ({counts['outposts']})</label>
    <label><input type="checkbox" data-layer="landmarks" checked> <b style="color:#f1e3c0">●</b>Landmarks ({counts['landmarks']})</label>
    <label><input type="checkbox" data-layer="rings" checked> Progression rings (3)</label>
    <label><input type="checkbox" data-layer="shrine_candidates"> <b style="color:{COLORS['shrine_cand']}">●</b>Shrine cands ({counts['shrine_candidates']})</label>
    <label><input type="checkbox" data-layer="points_of_interest"> <b style="color:{COLORS['poi']}">●</b>Route POIs ({counts['points_of_interest']})</label>
  </div>
  <div class="groupTitle">Runtime · Seed 3012</div>
  <div class="legend">
    <label><input type="checkbox" data-layer="first_route" checked> <b style="color:{COLORS['route']}">●</b>First route</label>
    <label><input type="checkbox" data-layer="bands" checked> <b style="color:{COLORS['band_wary']}">●</b>Wild bands ({counts['bands']})</label>
    <label><input type="checkbox" data-layer="reserves" checked> <b style="color:{COLORS['reserve']}">●</b>Reserves ({counts['reserves']})</label>
    <label><input type="checkbox" data-layer="gather" checked> <b style="color:{COLORS['gather']}">●</b>Gather nodes ({counts['gather']})</label>
    <label><input type="checkbox" data-layer="caves" checked> <b style="color:{COLORS['cave']}">●</b>Cave mouths ({counts['caves']})</label>
    <label><input type="checkbox" data-layer="nomad" checked> <b style="color:{COLORS['nomad']}">★</b>Nomad camp</label>
    <label><input type="checkbox" data-layer="active_shrines" checked> <b style="color:{COLORS['shrine_apex_hunt']}">✦</b>Active shrines ({counts['active_shrines']})</label>
  </div>
  <div class="groupTitle">Wildlife &amp; Encounters</div>
  <div class="legend">
    <label><input type="checkbox" data-layer="territories" checked> <b style="color:{COLORS['territory']}">◎</b>Territories ({counts['territories']})</label>
    <label><input type="checkbox" data-layer="apexes" checked> <b style="color:{COLORS['apex']}">◆</b>Apex lairs ({counts['apexes']})</label>
    <label><input type="checkbox" data-layer="glassfin" checked> <b style="color:{COLORS['glassfin']}">▲</b>Glassfin (Marsh)</label>
    <label><input type="checkbox" data-layer="triceratops" checked> <b style="color:{COLORS['triceratops']}">●</b>Triceratops ({counts['triceratops']})</label>
    <label><input type="checkbox" data-layer="flyer_nests" checked> <b style="color:{COLORS['flyer']}">∧</b>Flyer nests ({counts['flyer_nests']})</label>
    <label><input type="checkbox" data-layer="regional_fauna" checked> <b style="color:{COLORS['fauna_grazer']}">◆</b>Regional fauna ({counts['regional_fauna']})</label>
  </div>
  <div class="groupTitle">Overlays &amp; Annotations</div>
  <div class="legend">
    <label><input type="checkbox" data-layer="grid" checked> 500/1000 m Grid</label>
    <label><input type="checkbox" data-layer="pins" checked> Annotations</label>
  </div>
  <div class="swatchNote"><small>Bands: <b style="color:{COLORS['band_friendly']}">●</b>friendly (11) · <b style="color:{COLORS['band_wary']}">●</b>wary (29) · <b style="color:{COLORS['band_hostile']}">●</b>hostile (8). Roads: solid=main, dash=alt, long-dash=rim, dash-dot=bypass.</small></div>
</section>"""

    categories = [
        ("Route Unit / Migration", "#66d9b8"),
        ("Ambush", "#ff7b6b"),
        ("Flying Wildlife", "#7cc6fe"),
        ("Wild Tribespeople", "#ea9fd1"),
        ("Location / Landmark", "#ffd166"),
        ("Add", "#f4c36d"),
        ("Rework", "#89d2ce"),
        ("Remove", "#e69484"),
        ("Investigate", "#deadd9"),
    ]
    cat_options = "".join(f"<option>{esc(c)}</option>" for c, _ in categories)
    cat_colors_js = json.dumps({c: col for c, col in categories})
    initial_pins_js = json.dumps(initial_pins, ensure_ascii=False)

    html_doc = f"""<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Crown Ridges Worldbuilding Atlas | Christ Fallow</title>
<style>
:root{{color-scheme:dark;--bg:#141a17;--card:#222c25;--text:#f2ead8;--dim:#bfc6b7;--gold:#ecc584}}
*{{box-sizing:border-box}}
body{{margin:0;background:var(--bg);color:var(--text);font:14px/1.42 system-ui,sans-serif}}
header,main,footer{{max-width:1580px;margin:auto}}
header{{padding:18px 24px 12px}}
h1{{font:38px/1 Georgia,serif;margin:5px 0 6px}}
.tag{{letter-spacing:.18em;font-weight:700;font-size:11px;color:var(--gold)}}
p{{margin:.4em 0 .8em;color:var(--dim)}}
main{{display:grid;grid-template-columns:minmax(0,1fr) 365px;gap:16px;padding:0 24px;align-items:start}}
aside{{display:flex;flex-direction:column;gap:11px}}
.panel{{background:var(--card);border:1px solid #415047;border-radius:10px;padding:12px}}
h2{{font-size:15px;margin:0 0 7px}}
.groupTitle{{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;color:var(--gold);margin:8px 0 4px}}
.rowBetween{{display:flex;align-items:center;justify-content:space-between;gap:8px}}
.miniBtns{{display:flex;gap:5px}}
.miniBtns button{{padding:2px 8px;font-size:12px}}
small,output{{color:var(--dim)}}
label{{display:block;margin:4px 0}}
input,select,button,textarea{{font:inherit}}
input[type=text],input[type=number],textarea,select{{width:100%;padding:6px 7px;background:#17201b;color:var(--text);border:1px solid #566357;border-radius:5px}}
button{{background:#303d33;color:var(--text);border:1px solid #536457;border-radius:5px;padding:5px 10px;cursor:pointer}}
button:hover{{background:#475849}}
button[aria-pressed=true],button.primary{{background:var(--gold);color:#23241c;font-weight:600}}
#map{{border:1px solid #607366;overflow:hidden;border-radius:8px;aspect-ratio:1/1;background:#333c30}}
svg{{display:block;width:100%;height:100%;touch-action:none;cursor:grab}}
svg.pinning{{cursor:crosshair}}
.bar{{display:flex;gap:6px;align-items:center;flex-wrap:wrap;margin-bottom:9px}}
.bar output{{margin-left:auto;font-variant-numeric:tabular-nums}}
.inline{{display:flex;gap:6px;flex-wrap:wrap;align-items:center}}
.coordsRow{{display:grid;grid-template-columns:1fr 1fr;gap:6px;margin:4px 0}}
.legend{{display:grid;grid-template-columns:1fr 1fr;gap:3px 8px;font-size:12.5px}}
.legend b{{margin-right:4px}}
.swatchNote{{margin-top:6px;line-height:1.35}}
.file{{display:none}}
ul{{padding-left:0;list-style:none;margin:7px 0 0;max-height:240px;overflow:auto}}
li{{margin:4px 0}}
#noteList button{{width:100%;padding:5px 8px;text-align:left;font-size:12.5px;display:flex;align-items:center;gap:6px}}
.badge{{font-size:10px;font-weight:700;padding:1px 5px;border-radius:3px;background:#17201b;border:1px solid #536457;color:var(--gold);flex:none}}
.dot{{width:9px;height:9px;border-radius:50%;flex:none;border:1px solid #18201a}}
#pathTools{{background:#19231d;border:1px solid #536457;border-radius:6px;padding:8px;margin-bottom:8px;font-size:12.5px}}
footer{{padding:15px 24px 24px;color:var(--dim)}}
a{{color:#ead19b}}
@media(max-width:960px){{main{{grid-template-columns:1fr;padding:0 13px}}header,footer{{padding-left:13px;padding-right:13px}}aside{{display:grid;grid-template-columns:repeat(auto-fit,minmax(260px,1fr))}}h1{{font-size:32px}}}}
</style>
<header>
  <div class="tag">CHRIST FALLOW / WORLDBUILDING ATLAS</div>
  <h1>Crown Ridges</h1>
  <p>6 × 6 km survey &amp; annotation atlas · North up · Seed <strong>3012</strong> · HEAD <strong>{HEAD_REV}</strong> (world parity with <strong>{PARITY_REV}</strong>)</p>
</header>
<main>
  <section>
    <div class="bar">
      <button id="add" type="button" aria-pressed="false">+ Drop pin</button>
      <button id="addPath" type="button" aria-pressed="false">+ Draw path</button>
      <button id="addZone" type="button" aria-pressed="false">+ Draw zone</button>
      <button id="plus" type="button" aria-label="Zoom in">+</button>
      <button id="minus" type="button" aria-label="Zoom out">−</button>
      <button id="reset" type="button">Whole map</button>
      <output id="loc">World X / Z in metres</output>
    </div>
    <div id="map"><svg xmlns="http://www.w3.org/2000/svg" id="world" viewBox="0 0 1000 1000" aria-label="Crown Ridges worldbuilding atlas">{svg_inner}</svg></div>
  </section>
  <aside>
    <section class="panel">
      <h2>Annotations</h2>
      <p><small>Drop point pins, multi-point paths, or metre-radius zones. Saved in browser storage; export JSON to share exact world X/Z metres.</small></p>
      <div id="pathTools" hidden>
        <div id="pathInfo">Click map to add path points (0 pts · 0 m).</div>
        <div class="inline" style="margin-top:6px">
          <button id="undoPt" type="button">Undo point</button>
          <button id="finishPath" class="primary" type="button">Finish path</button>
          <button id="cancelDraw" type="button">Cancel</button>
        </div>
      </div>
      <div id="editor" hidden>
        <div class="rowBetween" style="margin-bottom:4px"><strong id="edKind">Point Pin</strong><small id="edGeom"></small></div>
        <label>Title<input id="nt" type="text" maxlength="100"></label>
        <label>Category<select id="nc">{cat_options}</select></label>
        <div id="coordFields" class="coordsRow">
          <label>World X (m)<input id="nx" type="number" step="0.01" min="-3000" max="3000"></label>
          <label>World Z (m)<input id="nz" type="number" step="0.01" min="-3000" max="3000"></label>
        </div>
        <div id="zoneRadiusRow" hidden>
          <div class="inline">
            <label style="flex:1">Radius (m)<input id="nr" type="number" step="5" min="5" max="3000" value="120"></label>
            <button id="pickRadius" type="button" style="margin-top:16px">Pick on map</button>
          </div>
        </div>
        <label>Note<textarea id="nd" rows="3" maxlength="1000"></textarea></label>
        <div class="inline">
          <button class="primary" id="save" type="button">Save</button>
          <button id="cancel" type="button">Cancel</button>
          <button id="del" type="button">Delete</button>
        </div>
      </div>
      <ul id="noteList"></ul>
      <p id="empty"><small>No annotations yet.</small></p>
      <div class="inline" style="margin-top:8px">
        <button id="export" type="button">Export JSON</button>
        <button id="import" type="button">Import JSON</button>
        <input id="file" class="file" type="file" accept=".json,application/json">
      </div>
      <p id="status" role="status"></p>
    </section>
    <section class="panel">
      <h2>Selected location</h2>
      <div id="site"><small>Click any marker, road, barrier, band, shrine, or wildlife territory to inspect its ID and world X/Z metres.</small></div>
    </section>
    {layers_html}
    {route_detail}
  </aside>
</main>
<footer>Authored layout: <code>data/world/crown_ridges.tres</code> · Seed 3012 runtime survey at <code>{HEAD_REV}</code>. Backwards-compatible with <code>christ-fallow-map-pins-v1</code> JSON.</footer>
<script>
const $=id=>document.getElementById(id), NS='http://www.w3.org/2000/svg', w=$('world');
const toSvg=m=>(m+3000)/6, toWorld=s=>s*6-3000;
const fmt=p=>'X '+toWorld(p[0]).toFixed(2)+' m · Z '+toWorld(p[1]).toFixed(2)+' m';
const fmtM=(wx,wz)=>'X '+wx.toFixed(2)+' m · Z '+wz.toFixed(2)+' m';
const colors={cat_colors_js};
const key='christ-fallow-worldbuilding-3012-v1';
const legacyKeys=['christ-fallow-job30-3012-v1','christ-fallow-crown-ridges-87b6bb7-v1'];
const initialPins={initial_pins_js};

let notes=initialPins.map(normalizeItem).filter(Boolean);
let active=null, pending=null, drawMode=null, draftPts=[], pickingZoneRadius=false;
let v=[0,0,1000], gesture=null, moved=false;

function clampSvg(s){{return Math.max(0,Math.min(1000,s));}}
function clampM(m){{return Math.max(-3000,Math.min(3000,m));}}
function makePt(sxVal,syVal,wxOpt,wzOpt){{
  const wx=Number.isFinite(wxOpt)?clampM(Number(wxOpt)):toWorld(clampSvg(sxVal));
  const wz=Number.isFinite(wzOpt)?clampM(Number(wzOpt)):toWorld(clampSvg(syVal));
  const x=Number.isFinite(sxVal)?clampSvg(Number(sxVal)):toSvg(wx);
  const y=Number.isFinite(syVal)?clampSvg(Number(syVal)):toSvg(wz);
  return {{x,y,world_x_m:wx,world_z_m:wz}};
}}
function pathLengthM(pts){{
  let total=0;
  for(let i=1;i<pts.length;i++) total+=Math.hypot(pts[i].world_x_m-pts[i-1].world_x_m, pts[i].world_z_m-pts[i-1].world_z_m);
  return total;
}}
function normalizeItem(q, forcedKind){{
  if(!q||typeof q!=='object'||typeof q.title!=='string') return null;
  const id=typeof q.id==='string'&&q.id?q.id:(Date.now().toString(36)+'-'+Math.random().toString(36).slice(2,7));
  const cat=Object.hasOwn(colors,q.category)?q.category:'Add';
  const title=q.title.slice(0,100);
  const note=String(q.note||'').slice(0,1000);
  const kind=forcedKind||q.kind||(Array.isArray(q.points)?'path':(Number.isFinite(q.radius_m)?'zone':'pin'));
  if(kind==='path'){{
    if(!Array.isArray(q.points)||q.points.length<2) return null;
    const pts=[];
    for(const pt of q.points){{
      if(!pt) continue;
      const hasS=Number.isFinite(pt.x)&&Number.isFinite(pt.y);
      const hasW=Number.isFinite(pt.world_x_m)&&Number.isFinite(pt.world_z_m);
      if(!hasS&&!hasW) continue;
      pts.push(makePt(hasS?pt.x:NaN, hasS?pt.y:NaN, hasW?pt.world_x_m:NaN, hasW?pt.world_z_m:NaN));
    }}
    if(pts.length<2) return null;
    return {{id,kind:'path',title,category:cat,note,points:pts,x:pts[0].x,y:pts[0].y,world_x_m:pts[0].world_x_m,world_z_m:pts[0].world_z_m,length_m:Number(pathLengthM(pts).toFixed(2))}};
  }}
  const hasS=Number.isFinite(q.x)&&Number.isFinite(q.y);
  const hasW=Number.isFinite(q.world_x_m)&&Number.isFinite(q.world_z_m);
  if(!hasS&&!hasW) return null;
  const base=makePt(hasS?q.x:NaN, hasS?q.y:NaN, hasW?q.world_x_m:NaN, hasW?q.world_z_m:NaN);
  if(kind==='zone'){{
    const r=Number.isFinite(q.radius_m)?Math.max(5,Math.min(3000,Number(q.radius_m))):120;
    return {{id,kind:'zone',title,category:cat,note,...base,radius_m:r}};
  }}
  return {{id,kind:'pin',title,category:cat,note,...base}};
}}

try{{
  const saved=JSON.parse(localStorage.getItem(key));
  if(Array.isArray(saved)){{
    notes=saved.map(q=>normalizeItem(q)).filter(Boolean);
  }}else{{
    for(const lk of legacyKeys){{
      const old=JSON.parse(localStorage.getItem(lk));
      if(Array.isArray(old)){{
        for(const q of old){{
          const norm=normalizeItem(q);
          if(norm&&!notes.some(n=>n.id===norm.id)) notes.push(norm);
        }}
      }}
    }}
  }}
}}catch{{}}

function screen(e){{const m=w.getScreenCTM();return new DOMPoint(e.clientX,e.clientY).matrixTransform(m.inverse());}}
function status(s){{$('status').textContent=s;}}
function persist(){{try{{localStorage.setItem(key,JSON.stringify(notes));return true}}catch{{return false}}}}
function setV(){{v[2]=Math.max(40,Math.min(1000,v[2]));for(let i=0;i<2;i++)v[i]=Math.max(0,Math.min(1000-v[2],v[i]));w.setAttribute('viewBox',[...v,v[2]].join(' '));}}
function zoom(k,p={{x:v[0]+v[2]/2,y:v[1]+v[2]/2}}){{const old=v[2],n=Math.max(40,Math.min(1000,old*k));v=[p.x-(p.x-v[0])*n/old,p.y-(p.y-v[1])*n/old,n];setV();}}
$('plus').onclick=()=>zoom(.70);$('minus').onclick=()=>zoom(1/.70);$('reset').onclick=()=>{{v=[0,0,1000];setV();}};
w.addEventListener('wheel',e=>{{e.preventDefault();zoom(e.deltaY>0?1.17:.86,screen(e));}},{{passive:false}});

function setMode(nextMode){{
  drawMode=nextMode;
  pickingZoneRadius=false;
  $('add').setAttribute('aria-pressed',String(nextMode==='pin'));
  $('addPath').setAttribute('aria-pressed',String(nextMode==='path'));
  $('addZone').setAttribute('aria-pressed',String(nextMode==='zone'));
  w.classList.toggle('pinning',Boolean(nextMode));
  $('pathTools').hidden=(nextMode!=='path');
  if(nextMode!=='path') draftPts=[];
  updateDraft();
}}
$('add').onclick=()=>setMode(drawMode==='pin'?null:'pin');
$('addPath').onclick=()=>{{if(drawMode==='path'){{setMode(null);}}else{{closeEditor();setMode('path');status('Click map points to draw a path, then Finish path.');}}}};
$('addZone').onclick=()=>{{if(drawMode==='zone'){{setMode(null);}}else{{closeEditor();setMode('zone');status('Click map center to place a radius zone.');}}}};

function updatePathBanner(){{
  const len=pathLengthM(draftPts);
  $('pathInfo').textContent=`Drawing path: ${{draftPts.length}} pts · ${{len.toFixed(1)}} m`;
}}
$('undoPt').onclick=()=>{{if(draftPts.length){{draftPts.pop();updatePathBanner();updateDraft();}}}};
$('cancelDraw').onclick=()=>{{setMode(null);status('Drawing cancelled.');}};
$('finishPath').onclick=finishDraftPath;
function finishDraftPath(){{
  if(draftPts.length<2){{status('Add at least 2 points for a path.');return;}}
  const pts=draftPts.slice();
  setMode(null);
  pending={{kind:'path',points:pts}};
  openEditor(null);
}}

w.addEventListener('keydown',e=>{{
  if(e.key==='Escape'){{setMode(null);closeEditor();}}
  else if(e.key==='Enter'&&drawMode==='path'){{e.preventDefault();finishDraftPath();}}
}});
w.addEventListener('pointerdown',e=>{{moved=false;gesture={{x:e.clientX,y:e.clientY,px:v[0],py:v[1]}};}});
w.addEventListener('pointerup',()=>{{gesture=null;}});
w.addEventListener('pointercancel',()=>{{gesture=null;}});
w.addEventListener('pointermove',e=>{{
  const p=screen(e);
  $('loc').textContent=fmt([clampSvg(p.x),clampSvg(p.y)]);
  if(drawMode==='path'&&draftPts.length>0){{updateDraft(p);}}
  if(!gesture||e.buttons===0||drawMode||pickingZoneRadius) return;
  const dx=e.clientX-gesture.x,dy=e.clientY-gesture.y;
  if(Math.hypot(dx,dy)>4) moved=true;
  if(moved){{
    if(!w.hasPointerCapture(e.pointerId)) w.setPointerCapture(e.pointerId);
    const k=v[2]/w.clientWidth;
    v[0]=gesture.px-dx*k;v[1]=gesture.py-dy*k;
    setV();
  }}
}});
w.addEventListener('dblclick',e=>{{
  if(drawMode==='path'&&draftPts.length>=2){{e.preventDefault();finishDraftPath();}}
}});
w.addEventListener('click',e=>{{
  if(moved) return;
  const p=screen(e);
  const cx=clampSvg(p.x), cy=clampSvg(p.y);
  if(pickingZoneRadius&&pending&&pending.kind==='zone'){{
    const rM=Math.max(5,Math.min(3000,Math.round(Math.hypot(toWorld(cx)-pending.world_x_m, toWorld(cy)-pending.world_z_m))));
    $('nr').value=rM;
    pending.radius_m=rM;
    pickingZoneRadius=false;
    w.classList.remove('pinning');
    $('pickRadius').setAttribute('aria-pressed','false');
    updateDraft();
    status('Zone radius set to '+rM+' m.');
    return;
  }}
  if(drawMode==='pin'){{
    setMode(null);
    pending={{kind:'pin',...makePt(cx,cy)}};
    openEditor(null);
    return;
  }}
  if(drawMode==='path'){{
    draftPts.push(makePt(cx,cy));
    updatePathBanner();
    updateDraft();
    return;
  }}
  if(drawMode==='zone'){{
    setMode(null);
    pending={{kind:'zone',...makePt(cx,cy),radius_m:120}};
    openEditor(null);
    return;
  }}
  const pinEl=e.target.closest('[data-pin]');
  if(pinEl){{openEditor(notes.find(n=>n.id===pinEl.dataset.pin));return;}}
  const site=e.target.closest('[data-site]');
  if(site){{
    const a=JSON.parse(site.dataset.site);
    const sxp=toSvg(a.at[0]), syp=toSvg(a.at[1]);
    showSite(a.name, a.kind+' · '+a.id+' · '+fmtM(a.at[0],a.at[1]), sxp, syp);
  }}
}});

function showSite(title, detail, sxp, syp){{
  const k=document.createElement('strong'), l=document.createElement('small');
  k.textContent=title;l.textContent=detail;
  $('site').replaceChildren(k,document.createElement('br'),l);
  const ring=$('selRing');
  ring.replaceChildren();
  if(Number.isFinite(sxp)&&Number.isFinite(syp)){{
    ring.append(el('circle',{{cx:sxp,cy:syp,r:7.5,fill:'none',stroke:'#ffffff','stroke-width':1.5,'stroke-dasharray':'2.2 1.4'}}));
  }}
}}

function syncZonePreviewFromInputs(){{
  if(!pending||pending.kind!=='zone') return;
  const wx=Number($('nx').value), wz=Number($('nz').value), rr=Number($('nr').value);
  if(Number.isFinite(wx)&&Number.isFinite(wz)) pending=Object.assign(pending, makePt(NaN,NaN,wx,wz));
  if(Number.isFinite(rr)) pending.radius_m=Math.max(5,Math.min(3000,rr));
  $('edGeom').textContent=`R ${{pending.radius_m.toFixed(0)}} m`;
  updateDraft();
}}
$('nx').oninput=syncZonePreviewFromInputs;
$('nz').oninput=syncZonePreviewFromInputs;
$('nr').oninput=syncZonePreviewFromInputs;
$('nc').onchange=()=>updateDraft();
$('pickRadius').onclick=()=>{{
  pickingZoneRadius=!pickingZoneRadius;
  $('pickRadius').setAttribute('aria-pressed',String(pickingZoneRadius));
  w.classList.toggle('pinning',pickingZoneRadius);
  if(pickingZoneRadius) status('Click on the map to set the zone radius from center.');
}};

function openEditor(n){{
  active=n||null;
  if(n){{
    pending=JSON.parse(JSON.stringify(n));
  }}
  const kind=pending.kind||'pin';
  $('editor').hidden=false;
  $('del').hidden=!n;
  $('nt').value=n?.title||'';
  $('nc').value=n?.category||'Route Unit / Migration';
  $('nd').value=n?.note||'';
  if(kind==='pin'){{
    $('edKind').textContent='Point Pin';
    $('coordFields').hidden=false;
    $('zoneRadiusRow').hidden=true;
    $('nx').value=pending.world_x_m.toFixed(2);
    $('nz').value=pending.world_z_m.toFixed(2);
    $('edGeom').textContent='';
    showSite(n?.title||'New point pin', fmtM(pending.world_x_m,pending.world_z_m), pending.x, pending.y);
  }}else if(kind==='zone'){{
    $('edKind').textContent='Radius Zone';
    $('coordFields').hidden=false;
    $('zoneRadiusRow').hidden=false;
    $('nx').value=pending.world_x_m.toFixed(2);
    $('nz').value=pending.world_z_m.toFixed(2);
    $('nr').value=pending.radius_m||120;
    $('edGeom').textContent=`R ${{(pending.radius_m||120).toFixed(0)}} m`;
    showSite(n?.title||'New radius zone', fmtM(pending.world_x_m,pending.world_z_m)+' · R '+(pending.radius_m||120)+' m', pending.x, pending.y);
  }}else if(kind==='path'){{
    $('edKind').textContent='Polyline Path';
    $('coordFields').hidden=true;
    $('zoneRadiusRow').hidden=true;
    const len=pathLengthM(pending.points);
    $('edGeom').textContent=`${{pending.points.length}} pts · ${{len.toFixed(1)}} m`;
    showSite(n?.title||'New path', `${{pending.points.length}} points · ${{len.toFixed(1)}} m`, pending.points[0].x, pending.points[0].y);
  }}
  updateDraft();
  $('nt').focus({{preventScroll:true}});
}}

function closeEditor(){{
  active=null;pending=null;pickingZoneRadius=false;
  $('editor').hidden=true;
  $('pickRadius').setAttribute('aria-pressed','false');
  if(!drawMode) w.classList.remove('pinning');
  updateDraft();
}}
$('cancel').onclick=closeEditor;

$('save').onclick=()=>{{
  const title=$('nt').value.trim();
  if(!title){{status('Give the annotation a title.');return;}}
  const cat=$('nc').value;
  const note=$('nd').value.trim();
  const id=active?.id||(Date.now().toString(36)+'-'+Math.random().toString(36).slice(2,7));
  let item=null;
  if(pending.kind==='path'){{
    item=normalizeItem({{id,kind:'path',title,category:cat,note,points:pending.points}},'path');
  }}else if(pending.kind==='zone'){{
    const wx=Number($('nx').value), wz=Number($('nz').value), rr=Number($('nr').value);
    const pt=makePt(NaN,NaN,Number.isFinite(wx)?wx:pending.world_x_m,Number.isFinite(wz)?wz:pending.world_z_m);
    item=normalizeItem({{id,kind:'zone',title,category:cat,note,...pt,radius_m:Number.isFinite(rr)?rr:(pending.radius_m||120)}},'zone');
  }}else{{
    const wx=Number($('nx').value), wz=Number($('nz').value);
    const pt=makePt(NaN,NaN,Number.isFinite(wx)?wx:pending.world_x_m,Number.isFinite(wz)?wz:pending.world_z_m);
    item=normalizeItem({{id,kind:'pin',title,category:cat,note,...pt}},'pin');
  }}
  if(!item){{status('Invalid geometry.');return;}}
  notes=active?notes.map(q=>q.id===item.id?item:q):notes.concat(item);
  closeEditor();
  changed(item.kind==='path'?'Path saved.':(item.kind==='zone'?'Zone saved.':'Pin saved.'));
}};

$('del').onclick=()=>{{
  notes=notes.filter(n=>n.id!==active?.id);
  closeEditor();
  changed('Annotation removed.');
}};

function changed(msg){{status(msg+(persist()?'':' Export a copy: browser storage is unavailable.'));draw();}}
function el(tag,attrs){{const x=document.createElementNS(NS,tag);Object.entries(attrs).forEach(([k,v])=>x.setAttribute(k,v));return x;}}

function updateDraft(hoverPt){{
  const dg=$('draftLayer');
  dg.replaceChildren();
  if(drawMode==='path'&&draftPts.length>0){{
    const pts=draftPts.map(p=>p.x+','+p.y);
    if(hoverPt) pts.push(clampSvg(hoverPt.x)+','+clampSvg(hoverPt.y));
    dg.append(el('polyline',{{points:pts.join(' '),fill:'none',stroke:'#ffe599','stroke-width':1.8,'stroke-dasharray':'3 2'}}));
    draftPts.forEach(p=>dg.append(el('circle',{{cx:p.x,cy:p.y,r:2.4,fill:'#ffe599',stroke:'#18201a','stroke-width':0.8}})));
  }}else if(pending&&pending.kind==='zone'){{
    const col=colors[$('nc').value]||colors.Add;
    dg.append(el('circle',{{cx:pending.x,cy:pending.y,r:pending.radius_m/6,fill:col,'fill-opacity':0.18,stroke:col,'stroke-width':1.5,'stroke-dasharray':'3 2'}}));
    dg.append(el('circle',{{cx:pending.x,cy:pending.y,r:2.6,fill:col,stroke:'#18201a','stroke-width':0.9}}));
  }}
}}

function draw(){{
  const g=$('pins'), u=$('noteList');
  g.replaceChildren();u.replaceChildren();
  $('empty').hidden=notes.length>0;
  notes.forEach((n,i)=>{{
    const col=colors[n.category]||colors.Add;
    const grp=el('g',{{class:'mark','data-pin':n.id}});
    const tip=el('title',{{}});
    tip.textContent=n.title+' · '+n.category;
    if(n.kind==='path'){{
      const ptsAttr=n.points.map(p=>p.x.toFixed(2)+','+p.y.toFixed(2)).join(' ');
      grp.append(el('polyline',{{points:ptsAttr,fill:'none',stroke:'#18201a','stroke-width':3.8,'stroke-linecap':'round','stroke-linejoin':'round'}}));
      grp.append(el('polyline',{{points:ptsAttr,fill:'none',stroke:col,'stroke-width':2.1,'stroke-linecap':'round','stroke-linejoin':'round','marker-mid':'url(#arr)','marker-end':'url(#arr)'}}));
      n.points.forEach((p,idx)=>grp.append(el('circle',{{cx:p.x,cy:p.y,r:idx===0?2.8:1.8,fill:col,stroke:'#18201a','stroke-width':0.8}})));
      const mid=n.points[Math.floor(n.points.length/2)];
      const lbl=el('text',{{x:mid.x,y:mid.y-4,class:'annLabel','text-anchor':'middle'}});
      lbl.textContent=(i+1)+'';
      grp.append(lbl,tip);
    }}else if(n.kind==='zone'){{
      const rSvg=n.radius_m/6;
      grp.append(el('circle',{{cx:n.x,cy:n.y,r:rSvg,fill:col,'fill-opacity':0.20,stroke:col,'stroke-width':1.45,'stroke-dasharray':'3.5 2'}}));
      grp.append(el('circle',{{cx:n.x,cy:n.y,r:2.6,fill:col,stroke:'#18201a','stroke-width':0.9}}));
      const lbl=el('text',{{x:n.x,y:n.y-5,class:'annLabel','text-anchor':'middle'}});
      lbl.textContent=(i+1)+' ('+Math.round(n.radius_m)+'m)';
      grp.append(lbl,tip);
    }}else{{
      grp.setAttribute('transform','translate('+n.x+' '+n.y+')');
      const t=el('text',{{x:0,y:-7.5,class:'pintext'}});
      t.textContent=i+1;
      grp.append(el('path',{{d:'M0 0L-7-7.5A9 9 0 1 1 7-7.5Z',fill:col,stroke:'#222a21','stroke-width':1.8}}),t,tip);
    }}
    g.append(grp);

    const b=document.createElement('button'), l=document.createElement('li');
    b.type='button';
    const d=document.createElement('span');d.className='dot';d.style.background=col;
    const tag=document.createElement('span');tag.className='badge';tag.textContent=(n.kind||'pin').toUpperCase();
    const txt=document.createElement('span');
    const sub=n.kind==='path'?`${{n.points.length}}p · ${{Math.round(n.length_m)}}m`:(n.kind==='zone'?`R ${{Math.round(n.radius_m)}}m`:`${{Math.round(n.world_x_m)}},${{Math.round(n.world_z_m)}}`);
    txt.textContent=`${{i+1}}. ${{n.title}} · ${{n.category}} (${{sub}})`;
    b.append(d,tag,txt);
    b.onclick=()=>openEditor(n);
    l.append(b);u.append(l);
  }});
}}

document.querySelectorAll('[data-layer]').forEach(c=>{{
  c.onchange=()=>{{const target=$(c.dataset.layer);if(target) target.style.display=c.checked?'':'none';}};
}});
$('layersAll').onclick=()=>document.querySelectorAll('[data-layer]').forEach(c=>{{c.checked=true;c.onchange();}});
$('layersBase').onclick=()=>{{
  const base=new Set(['regions','barriers','roads','crossings','colonies','rings','grid','pins']);
  document.querySelectorAll('[data-layer]').forEach(c=>{{c.checked=base.has(c.dataset.layer);c.onchange();}});
}};

$('export').onclick=()=>{{
  const out={{
    format:'christ-fallow-map-pins-v1',
    schema_version:2,
    revision:'{HEAD_REV}',
    layout:'crown_ridges',
    seed:3012,
    pins:notes.filter(n=>n.kind==='pin').map(n=>({{id:n.id,kind:'pin',title:n.title,category:n.category,note:n.note,x:n.x,y:n.y,world_x_m:n.world_x_m,world_z_m:n.world_z_m}})),
    paths:notes.filter(n=>n.kind==='path').map(n=>({{id:n.id,kind:'path',title:n.title,category:n.category,note:n.note,x:n.x,y:n.y,world_x_m:n.world_x_m,world_z_m:n.world_z_m,length_m:n.length_m,points:n.points}})),
    zones:notes.filter(n=>n.kind==='zone').map(n=>({{id:n.id,kind:'zone',title:n.title,category:n.category,note:n.note,x:n.x,y:n.y,world_x_m:n.world_x_m,world_z_m:n.world_z_m,radius_m:n.radius_m}})),
  }};
  const blob=new Blob([JSON.stringify(out,null,2)],{{type:'application/json'}});
  const a=document.createElement('a');
  a.href=URL.createObjectURL(blob);
  a.download='crown-ridges-worldbuilding-annotations.json';
  a.click();
  setTimeout(()=>URL.revokeObjectURL(a.href),2000);
}};

$('import').onclick=()=>$('file').click();
$('file').onchange=async()=>{{
  try{{
    const f=$('file').files[0];if(!f) return;
    const d=JSON.parse(await f.text());
    if(!d||d.format!=='christ-fallow-map-pins-v1'||(d.layout&&d.layout!=='crown_ridges')) throw Error();
    const ids=new Set(notes.map(n=>n.id));
    let cPin=0,cPath=0,cZone=0;
    const ingest=(arr,forced)=>{{
      if(!Array.isArray(arr)) return;
      for(const q of arr){{
        const item=normalizeItem(q,forced);
        if(!item||ids.has(item.id)) continue;
        notes.push(item);ids.add(item.id);
        if(item.kind==='path') cPath++; else if(item.kind==='zone') cZone++; else cPin++;
      }}
    }};
    ingest(d.pins);
    ingest(d.paths,'path');
    ingest(d.zones,'zone');
    changed(`Imported ${{cPin+cPath+cZone}} items (${{cPin}} pins, ${{cPath}} paths, ${{cZone}} zones).`);
  }}catch{{
    status('Could not read a matching Crown Ridges annotation JSON file.');
  }}finally{{
    $('file').value='';
  }}
}};

draw();
</script>
</html>
"""
    return html_doc


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    survey = json.loads(SURVEY_PATH.read_text(encoding="utf8"))
    terrain_b64 = extract_terrain_b64()
    initial_pins = load_initial_pins()

    html_out = build_interactive_html(survey, terrain_b64, initial_pins)
    (OUT_DIR / "crown_ridges_worldbuilding_atlas.html").write_text(html_out, encoding="utf8")

    clean_svg = build_clean_base_svg(survey, terrain_b64)
    (OUT_DIR / "crown_ridges_clean_base.svg").write_text(clean_svg, encoding="utf8")

    full_svg = build_full_reference_svg(survey, terrain_b64)
    (OUT_DIR / "crown_ridges_full_reference.svg").write_text(full_svg, encoding="utf8")

    print("Generated HTML + 2 SVGs in", OUT_DIR)


if __name__ == "__main__":
    main()
