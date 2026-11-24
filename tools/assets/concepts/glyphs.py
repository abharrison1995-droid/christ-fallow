"""Pictogram and interface glyphs for the A4 and A8 concept galleries.

Every glyph is drawn once in a 100 x 100 design space through a small pen interface.
Three style renderers turn the same drawing into the alternatives shown to the owner:

* ``charcoal``  rough charcoal strokes and hatched fills, as if drawn on the hide.
* ``stamp``     ochre-filled silhouettes with a charcoal outline, like a pigment stamp.
* ``token``     bone-white glyph inside a category frame whose shape encodes the kind of place.
"""

from __future__ import annotations

import math
import random
from dataclasses import dataclass, field
from typing import Callable

from PIL import Image, ImageDraw, ImageFilter

SS = 4  # supersampling factor

CHARCOAL = (38, 30, 24)
OCHRE = (176, 92, 44)
OCHRE_LIGHT = (214, 148, 78)
BONE = (241, 233, 216)
BLOOD = (150, 36, 30)
WATER = (78, 112, 128)
GOLD = (225, 183, 119)
INK = (21, 25, 23)

# Frame shapes for the token style, by category
FRAMES = {
    "settlement": "circle",
    "structure": "house",
    "landmark": "diamond",
    "shrine": "hex",
    "danger": "triangle",
    "crossing": "rounded",
    "unit": "circle",
    "alert": "triangle",
    "nav": "none",
}


@dataclass
class Glyph:
    key: str
    label: str
    category: str
    draw: Callable
    note: str = ""
    state: str = ""  # e.g. armed / dormant / spent / last-known
    tint: tuple | None = None  # optional faction or semantic colour for the token style


class Pen:
    """Collects primitives in design space; style renderers replay them."""

    def __init__(self):
        self.ops: list = []
        self.accent = False

    def _add(self, op):
        self.ops.append(op + (self.accent,))

    def line(self, pts, w=6):
        self._add(("line", [tuple(p) for p in pts], w))

    def poly(self, pts):
        self._add(("poly", [tuple(p) for p in pts]))

    def circle(self, c, r, fill=True, w=6):
        self._add(("circle", tuple(c), r, fill, w))

    def dots(self, pts, r=3):
        for p in pts:
            self._add(("circle", tuple(p), r, True, 0))

    def dashed(self, pts, w=5, dash=8, gap=7):
        self._add(("dashed", [tuple(p) for p in pts], w, dash, gap))


# ------------------------------------------------------------------ helpers
def star_pts(cx, cy, r1, r2, n=5, rot=-90):
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = math.radians(rot + i * 180 / n)
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts


def arc_pts(cx, cy, r, a0, a1, n=16):
    return [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * r, cy + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * r)
            for i in range(n + 1)]


def hut(p, x, y, s=1.0):
    p.poly([(x - 22 * s, y + 16 * s), (x, y - 20 * s), (x + 22 * s, y + 16 * s)])


def flag(p, x, y, h=34, w=20):
    p.line([(x, y), (x, y - h)], 5)
    p.poly([(x, y - h), (x + w, y - h + 7), (x, y - h + 14)])


# ------------------------------------------------------------------ glyph drawings
def g_home_camp(p):
    hut(p, 42, 58, 1.1)
    p.line([(28, 80), (72, 80)], 6)
    for dx in (-8, 0, 8):
        p.line([(66 + dx, 74), (70 + dx, 62)], 4)
    p.poly([(64, 62), (70, 48), (76, 62)])


def g_rival_camp(p):
    hut(p, 40, 62, 1.0)
    flag(p, 70, 80, 46, 18)


def g_rival_last_known(p):
    hut(p, 40, 62, 1.0)
    flag(p, 70, 80, 46, 18)
    p.dashed(arc_pts(50, 52, 44, 0, 360, 36), 4, 7, 6)


def g_nomad(p):
    p.poly([(20, 74), (44, 30), (68, 74)])
    p.line([(40, 26), (48, 22)], 4)
    p.line([(56, 80), (86, 52)], 5)
    p.line([(64, 80), (90, 58)], 5)


def g_outpost_player(p):
    for i in range(9):
        a = math.radians(200 + i * 18)
        x, y = 50 + math.cos(a) * 34, 62 + math.sin(a) * 22
        p.line([(x, y + 10), (x, y - 14)], 5)
    p.circle((50, 64), 12)
    p.line([(50, 50), (50, 20)], 4)
    p.poly([(50, 20), (66, 26), (50, 32)])


def g_outpost_rival(p):
    g_outpost_player(p)
    p.line([(22, 88), (78, 88)], 4)


def g_arena(p):
    p.circle((50, 54), 32, fill=False, w=7)
    p.circle((50, 54), 18, fill=False, w=4)
    p.line([(40, 44), (60, 64)], 6)
    p.line([(60, 44), (40, 64)], 6)


def g_watchtower(p):
    p.line([(36, 86), (44, 30)], 6)
    p.line([(64, 86), (56, 30)], 6)
    p.line([(40, 60), (60, 60)], 4)
    p.poly([(32, 34), (50, 14), (68, 34)])


def g_healing(p):
    p.poly([(16, 86), (40, 44), (64, 86)])
    p.accent = True
    p.line([(74, 14), (74, 50)], 8)
    p.line([(56, 32), (92, 32)], 8)
    p.accent = False


def g_weir(p):
    for i in range(5):
        x = 22 + i * 14
        p.line([(x, 30), (x + 4, 76)], 5)
    p.line([(14, 52), (86, 52)], 4)
    p.poly([(36, 84), (50, 76), (64, 84), (50, 92)])


def g_megalith(p):
    p.poly([(26, 82), (30, 30), (42, 24), (44, 82)])
    p.poly([(56, 82), (58, 36), (70, 32), (74, 82)])
    p.line([(20, 86), (80, 86)], 4)


def g_giant_bones(p):
    for i in range(4):
        x = 24 + i * 16
        p.line(arc_pts(50, 86, 34 - i * 2, 200 + i * 4, 250 + i * 18, 6)[0:1] + [(x, 30 + abs(i - 1.5) * 6)], 0)
    for x, top in ((26, 40), (40, 28), (56, 28), (70, 40)):
        p.line([(x - 6, 84), (x, top), (x + 6, top + 6)], 5)
    p.line([(18, 84), (82, 84)], 5)


def g_hot_spring(p):
    p.poly([(18, 72), (30, 62), (70, 62), (82, 72), (70, 82), (30, 82)])
    for x in (36, 50, 64):
        p.line([(x, 54), (x - 5, 44), (x, 34), (x - 5, 24)], 4)


def g_petrified_tree(p):
    p.poly([(42, 86), (44, 40), (56, 40), (58, 86)])
    p.line([(48, 44), (32, 22)], 6)
    p.line([(52, 46), (70, 26)], 6)
    p.line([(36, 30), (28, 30)], 4)


def g_waterfall(p):
    p.poly([(16, 24), (84, 24), (84, 34), (16, 34)])
    for x in (36, 50, 64):
        p.line([(x, 34), (x, 76)], 5)
    p.line(arc_pts(50, 86, 20, 180, 360, 8), 5)


def g_tar_pit(p):
    p.poly([(16, 64), (30, 50), (70, 48), (86, 62), (72, 80), (28, 80)])
    p.circle((38, 40), 5, fill=False, w=4)
    p.circle((62, 34), 7, fill=False, w=4)


def g_ochre_cliff(p):
    p.poly([(12, 84), (24, 40), (40, 30), (56, 40), (68, 26), (88, 34), (88, 84)])
    for y in (52, 64, 76):
        p.line([(28, y), (80, y - 3)], 3)


def g_vista(p):
    p.poly([(14, 84), (50, 36), (86, 84)])
    p.circle((50, 26), 9, fill=False, w=5)
    p.line([(32, 20), (24, 16)], 4)
    p.line([(68, 20), (76, 16)], 4)


def g_volcano(p):
    p.poly([(10, 86), (36, 38), (64, 38), (90, 86)])
    for x in (40, 50, 60):
        p.line([(x, 34), (x + (x - 50) * 0.4, 14)], 4)


def g_great_tree(p):
    p.line([(50, 88), (50, 50)], 9)
    p.circle((50, 36), 24)
    p.line([(50, 88), (34, 92)], 4)
    p.line([(50, 88), (66, 92)], 4)


def g_antler_beacon(p):
    p.line([(50, 88), (50, 40)], 6)
    for s in (-1, 1):
        p.line([(50, 46), (50 + 18 * s, 30), (50 + 28 * s, 14)], 5)
        p.line([(50 + 18 * s, 30), (50 + 30 * s, 32)], 4)
        p.line([(50 + 22 * s, 24), (50 + 18 * s, 12)], 4)


def g_obsidian_cache(p):
    p.poly([(30, 80), (36, 40), (50, 18), (64, 40), (70, 80)])
    p.line([(50, 18), (46, 80)], 3)


def g_obsidian_spent(p):
    p.poly([(30, 80), (36, 56), (50, 52), (64, 58), (70, 80)])
    p.accent = True
    p.line([(20, 30), (80, 90)], 5)
    p.accent = False


def g_bone_shrine(p):
    p.circle((50, 34), 15)
    p.line([(50, 50), (50, 86)], 7)
    p.line([(30, 64), (70, 64)], 6)
    p.line([(36, 88), (64, 88)], 6)


def g_ritual_site(p):
    for i in range(6):
        a = math.radians(i * 60 - 90)
        x, y = 50 + math.cos(a) * 32, 54 + math.sin(a) * 26
        p.line([(x, y + 8), (x, y - 10)], 6)
    p.circle((50, 54), 8)


def shrine_state(base, state):
    def draw(p):
        base(p)
        if state == "dormant":
            p.dashed(arc_pts(50, 54, 46, 0, 360, 36), 4, 6, 7)
        elif state == "spent":
            p.accent = True
            p.line([(14, 90), (86, 14)], 6)
            p.accent = False
        elif state == "armed":
            for a in range(0, 360, 45):
                r1, r2 = 42, 50
                ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
                p.line([(50 + ca * r1, 54 + sa * r1), (50 + ca * r2, 54 + sa * r2)], 4)
    return draw


def g_bone_cave(p):
    p.poly([(10, 86), (26, 40), (50, 22), (74, 40), (90, 86)])
    p.circle((50, 70), 0)
    p.line([(36, 86), (36, 62), (50, 50), (64, 62), (64, 86)], 5)
    p.circle((50, 36), 5)


def g_cave(p):
    p.poly([(10, 86), (26, 40), (50, 22), (74, 40), (90, 86)])
    p.line([(36, 86), (36, 62), (50, 50), (64, 62), (64, 86)], 5)


def g_ford(p):
    p.line([(10, 40), (30, 34), (50, 40), (70, 34), (90, 40)], 6)
    p.line([(10, 66), (30, 60), (50, 66), (70, 60), (90, 66)], 6)
    p.dots([(34, 52), (50, 50), (66, 52)], 5)


def g_pass(p):
    p.poly([(8, 84), (30, 26), (44, 60)])
    p.poly([(56, 60), (70, 26), (92, 84)])
    p.dashed([(50, 92), (50, 40)], 5, 6, 5)


def g_canyon_mouth(p):
    p.poly([(10, 20), (36, 20), (40, 86), (10, 86)])
    p.poly([(64, 20), (90, 20), (90, 86), (60, 86)])
    p.line([(50, 84), (50, 34)], 4)
    p.poly([(42, 40), (50, 26), (58, 40)])


def g_apex_lair(p):
    for i in range(3):
        x = 32 + i * 18
        p.line([(x - 8, 80), (x + 4, 46), (x + 10, 26)], 7)
    p.dashed(arc_pts(50, 54, 44, 0, 360, 36), 4, 8, 6)


def g_apex_token(p):
    p.poly([(14, 60), (40, 34), (70, 32), (88, 46), (72, 54), (78, 66), (52, 62), (34, 74)])
    p.circle((68, 42), 3)


def g_herd(p):
    for dx, dy in ((0, 0), (22, 12)):
        x, y = 30 + dx, 48 + dy
        p.poly([(x - 14, y + 6), (x - 10, y - 8), (x + 14, y - 8), (x + 20, y - 16), (x + 22, y - 6), (x + 14, y + 6)])
        p.line([(x - 10, y + 6), (x - 10, y + 18)], 4)
        p.line([(x + 12, y + 6), (x + 12, y + 18)], 4)


def g_squad(n, order):
    def draw(p):
        p.circle((50, 50), 30, fill=False, w=7)
        # number as tally strokes
        for i in range(n):
            x = 50 - (n - 1) * 5 + i * 10
            p.line([(x, 38), (x, 62)], 5)
        if order == "hold":
            p.line([(30, 90), (70, 90)], 7)
        elif order == "follow":
            p.poly([(40, 4), (50, 14), (60, 4)])
        elif order == "guard":
            p.poly([(38, 84), (50, 96), (62, 84), (62, 80), (38, 80)])
        elif order == "charge":
            p.poly([(86, 40), (98, 50), (86, 60)])
            p.line([(80, 50), (92, 50)], 6)
    return draw


def g_hostile_group(p):
    p.poly([(50, 18), (82, 76), (18, 76)])
    p.line([(50, 18), (50, 4)], 6)
    p.poly([(42, 10), (50, 0), (58, 10)])
    p.dots([(40, 60), (50, 52), (60, 60)], 5)


def g_hostile_contact(p):
    p.poly([(50, 30), (70, 66), (30, 66)])


def g_raid(p):
    p.poly([(28, 82), (50, 22), (72, 82), (50, 66)])
    for r in (40, 48):
        p.line(arc_pts(50, 54, r, 200, 340, 10), 4)


def g_alert_chief(p):
    p.circle((50, 30), 12)
    p.poly([(30, 86), (34, 48), (66, 48), (70, 86)])
    p.line([(76, 22), (88, 10)], 5)
    p.line([(80, 34), (94, 30)], 5)


def g_alert_camp(p):
    hut(p, 50, 62, 1.0)
    p.line([(10, 92), (30, 76)], 5)
    p.line([(90, 92), (70, 76)], 5)
    p.poly([(26, 74), (34, 74), (30, 82)])
    p.poly([(66, 74), (74, 74), (70, 82)])


def g_alert_building(p):
    p.poly([(20, 84), (20, 46), (50, 24), (80, 46), (80, 84)])
    p.line([(46, 26), (56, 52), (44, 64), (54, 86)], 5)


def g_alert_engaged(p):
    p.line([(24, 82), (76, 22)], 7)
    p.line([(76, 82), (24, 22)], 7)
    p.poly([(16, 26), (30, 14), (34, 30)])
    p.poly([(84, 26), (70, 14), (66, 30)])


def g_chieftain(p):
    p.poly([(50, 8), (78, 84), (50, 68), (22, 84)])


def g_waypoint(p):
    p.line([(50, 88), (44, 70), (54, 54), (46, 38), (54, 22), (50, 8)], 9)
    p.poly([(36, 92), (64, 92), (58, 84), (42, 84)])


def g_rally(p):
    p.line([(32, 92), (32, 10)], 6)
    p.poly([(32, 10), (80, 22), (32, 36)])
    p.poly([(32, 36), (64, 46), (32, 56)])


def g_objective(p):
    p.poly(star_pts(50, 50, 40, 16, 4, -90))


def g_route(p):
    p.line([(8, 80), (30, 60), (50, 62), (66, 44)], 6)
    p.dashed([(66, 44), (92, 16)], 6, 6, 6)


# ---------------------------------------------------------------- A8 interface glyphs
def g_blunt(p):
    p.line([(22, 84), (60, 40)], 9)
    p.poly([(50, 36), (64, 18), (86, 30), (80, 52), (62, 56)])


def g_slash(p):
    p.line(arc_pts(80, 90, 70, 200, 270, 10), 8)
    p.line(arc_pts(80, 90, 52, 205, 262, 8), 5)


def g_stab(p):
    p.line([(18, 82), (66, 34)], 7)
    p.poly([(60, 28), (86, 14), (72, 40)])


def body(p, hi=None):
    """Body silhouette; hi names the zone drawn solid while the rest is outlined."""
    zones = {
        "head": [("circle", (50, 16), 11)],
        "torso": [("poly", [(36, 30), (64, 30), (62, 62), (38, 62)])],
        "arms": [("poly", [(24, 32), (34, 32), (30, 62), (22, 62)]), ("poly", [(66, 32), (76, 32), (78, 62), (70, 62)])],
        "legs": [("poly", [(38, 64), (49, 64), (47, 94), (37, 94)]), ("poly", [(51, 64), (62, 64), (63, 94), (53, 94)])],
    }
    for z, shapes in zones.items():
        p.accent = (z == hi)
        for s in shapes:
            if s[0] == "circle":
                p.circle(s[1], s[2], fill=(z == hi), w=4)
            else:
                if z == hi:
                    p.poly(s[1])
                else:
                    p.line(s[1] + [s[1][0]], 4)
    p.accent = False


def zone(z):
    return lambda p: body(p, z)


def g_bleeding(p):
    p.poly([(50, 12), (70, 50), (70, 64), (62, 78), (50, 82), (38, 78), (30, 64), (30, 50)])


def g_arm_injury(p):
    p.line([(20, 30), (46, 52), (40, 82)], 10)
    p.line([(58, 30), (78, 50)], 5)
    p.line([(78, 30), (58, 50)], 5)


def g_leg_injury(p):
    p.line([(40, 12), (44, 52), (36, 90)], 10)
    p.line([(56, 40), (78, 62)], 5)
    p.line([(78, 40), (56, 62)], 5)


def g_dazed(p):
    p.circle((50, 60), 16)
    for a in (0, 120, 240):
        x = 50 + math.cos(math.radians(a)) * 28
        y = 28 + math.sin(math.radians(a)) * 9
        p.poly(star_pts(x, y, 9, 4, 4))


def g_knocked_out(p):
    p.circle((50, 56), 22, fill=False, w=6)
    p.line([(38, 48), (46, 56)], 4)
    p.line([(46, 48), (38, 56)], 4)
    p.line([(54, 48), (62, 56)], 4)
    p.line([(62, 48), (54, 56)], 4)
    p.line([(40, 68), (60, 68)], 4)


def g_stamina(level):
    def draw(p):
        p.poly([(56, 8), (26, 56), (48, 56), (40, 92), (76, 40), (54, 40)] if level != "exhausted" else
               [(56, 8), (26, 56), (48, 56), (44, 70)])
        if level != "full":
            n = 1 if level == "exhausted" else 2
            for i in range(3):
                x = 74 + i * 0
                y = 84 - i * 14
                if i < n:
                    p.line([(70, y), (90, y)], 6)
                else:
                    p.line([(70, y), (90, y)], 2)
    return draw


# ---------------------------------------------------------------- catalogues
def map_glyphs() -> list[Glyph]:
    G = Glyph
    out = [
        G("home_camp", "Home camp", "settlement", g_home_camp),
        G("rival_camp", "Rival camp (in sight)", "settlement", g_rival_camp, state="live"),
        G("rival_last_known", "Rival camp (last known)", "settlement", g_rival_last_known, state="last-known"),
        G("nomad_band", "Nomad band area", "settlement", g_nomad),
        G("outpost_player", "Outpost (yours)", "structure", g_outpost_player),
        G("outpost_rival", "Outpost (rival)", "structure", g_outpost_rival),
        G("arena", "Blood-Pit Arena", "structure", g_arena),
        G("watchtower", "Watchtower", "structure", g_watchtower),
        G("healing", "Healing Shack", "structure", g_healing),
        G("weir", "River Fish Weir", "structure", g_weir),
        G("megalith", "Megalith", "landmark", g_megalith),
        G("giant_bones", "Giant bones", "landmark", g_giant_bones),
        G("hot_spring", "Hot spring", "landmark", g_hot_spring),
        G("petrified_tree", "Petrified tree", "landmark", g_petrified_tree),
        G("waterfall", "Waterfall", "landmark", g_waterfall),
        G("tar_pit", "Tar pit", "landmark", g_tar_pit),
        G("ochre_cliff", "Ochre cliff", "landmark", g_ochre_cliff),
        G("vista", "Vista", "landmark", g_vista),
        G("volcano", "Volcano", "landmark", g_volcano),
        G("great_tree", "Great tree", "landmark", g_great_tree),
        G("antler_beacon", "Antler Beacon", "landmark", g_antler_beacon),
        G("obsidian_cache", "Obsidian Cache", "landmark", g_obsidian_cache),
        G("obsidian_spent", "Obsidian Cache (claimed)", "landmark", g_obsidian_spent, state="spent"),
        G("bone_shrine_armed", "Bone shrine", "shrine", shrine_state(g_bone_shrine, "armed"), state="armed"),
        G("bone_shrine_dormant", "Bone shrine", "shrine", shrine_state(g_bone_shrine, "dormant"), state="dormant"),
        G("bone_shrine_spent", "Bone shrine", "shrine", shrine_state(g_bone_shrine, "spent"), state="spent"),
        G("ritual_armed", "Pagan ritual site", "shrine", shrine_state(g_ritual_site, "armed"), state="armed"),
        G("ritual_dormant", "Pagan ritual site", "shrine", shrine_state(g_ritual_site, "dormant"), state="dormant"),
        G("ritual_spent", "Pagan ritual site", "shrine", shrine_state(g_ritual_site, "spent"), state="spent"),
        G("bone_cave", "Bone cave", "danger", g_bone_cave),
        G("cave", "Cave", "danger", g_cave),
        G("apex_lair", "Apex lair", "danger", g_apex_lair),
        G("ford", "Ford", "crossing", g_ford),
        G("pass", "Pass", "crossing", g_pass),
        G("canyon_mouth", "Canyon mouth", "crossing", g_canyon_mouth),
        G("squad_follow", "Squad 2 · Follow", "unit", g_squad(2, "follow"), tint=(110, 160, 120)),
        G("squad_hold", "Squad 3 · Hold", "unit", g_squad(3, "hold"), tint=(110, 160, 120)),
        G("squad_guard", "Squad 1 · Guard Base", "unit", g_squad(1, "guard"), tint=(110, 160, 120)),
        G("squad_charge", "Squad 4 · Charge", "unit", g_squad(4, "charge"), tint=(110, 160, 120)),
        G("hostile_group", "Hostile group + heading", "alert", g_hostile_group, tint=(190, 60, 48)),
        G("hostile_contact", "Hostile contact (Close zoom)", "alert", g_hostile_contact, tint=(190, 60, 48)),
        G("apex_creature", "Apex creature (in sight)", "danger", g_apex_token, tint=(190, 60, 48)),
        G("owned_herd", "Owned herd", "unit", g_herd, tint=(110, 160, 120)),
        G("raid", "Raid marker", "alert", g_raid, tint=(190, 60, 48)),
        G("alert_chief", "Alert: chieftain hurt", "alert", g_alert_chief, tint=(190, 60, 48)),
        G("alert_camp", "Alert: camp attacked", "alert", g_alert_camp, tint=(190, 60, 48)),
        G("alert_building", "Alert: building damaged", "alert", g_alert_building, tint=(190, 60, 48)),
        G("alert_engaged", "Alert: rally squad engaged", "alert", g_alert_engaged, tint=(190, 60, 48)),
        G("chieftain", "Chieftain", "nav", g_chieftain),
        G("waypoint", "Waypoint (smoke column)", "nav", g_waypoint),
        G("rally", "Rally point", "nav", g_rally),
        G("objective", "Awakening objective", "nav", g_objective),
        G("route", "Route + unknown ground", "nav", g_route),
    ]
    return out


TRIBE_MARKS = [
    ("crag_goliaths", "Crag-Goliaths", lambda p: (p.poly([(14, 84), (40, 30), (54, 52), (66, 36), (86, 84)]),
                                                   p.poly([(60, 40), (66, 36), (72, 46)]))),
    ("sun_stalkers", "Sun-Stalkers", lambda p: ([p.line([(50 + math.cos(math.radians(a)) * 24, 50 + math.sin(math.radians(a)) * 24),
                                                         (50 + math.cos(math.radians(a)) * 40, 50 + math.sin(math.radians(a)) * 40)], 5)
                                                 for a in range(0, 360, 45)], p.circle((50, 50), 16))),
    ("swift_fang", "Swift-Fang Clan", lambda p: (p.poly([(30, 16), (46, 16), (40, 86)]), p.poly([(54, 16), (70, 16), (60, 70)]))),
    ("earth_root", "Earth-Root Tribe", lambda p: (p.line([(50, 14), (50, 56)], 8),
                                                    p.line([(50, 56), (26, 88)], 6), p.line([(50, 56), (50, 90)], 6),
                                                    p.line([(50, 56), (74, 88)], 6), p.line([(50, 30), (34, 18)], 5),
                                                    p.line([(50, 36), (68, 22)], 5))),
]


def ui_glyphs() -> list[Glyph]:
    G = Glyph
    return [
        G("dmg_blunt", "Blunt", "damage", g_blunt, tint=(196, 160, 96)),
        G("dmg_slash", "Slash", "damage", g_slash, tint=(206, 84, 62)),
        G("dmg_stab", "Stab", "damage", g_stab, tint=(120, 170, 196)),
        G("zone_head", "Head", "zone", zone("head")),
        G("zone_torso", "Torso", "zone", zone("torso")),
        G("zone_arms", "Arms", "zone", zone("arms")),
        G("zone_legs", "Legs", "zone", zone("legs")),
        G("wound_bleeding", "Bleeding", "wound", g_bleeding, tint=(180, 40, 34)),
        G("wound_arm", "Arm injury", "wound", g_arm_injury, tint=(214, 140, 60)),
        G("wound_leg", "Leg injury", "wound", g_leg_injury, tint=(214, 140, 60)),
        G("wound_dazed", "Dazed", "wound", g_dazed, tint=(200, 190, 110)),
        G("wound_ko", "Knocked out", "wound", g_knocked_out, tint=(150, 140, 180)),
        G("stamina_full", "Stamina full", "stamina", g_stamina("full"), tint=(150, 200, 120)),
        G("stamina_low", "Stamina low", "stamina", g_stamina("low"), tint=(220, 180, 80)),
        G("stamina_exhausted", "Exhausted", "stamina", g_stamina("exhausted"), tint=(200, 90, 70)),
    ]


# ---------------------------------------------------------------- renderers
def _rough(pts, amp, rng):
    out = []
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        d = math.dist(a, b)
        n = max(1, int(d / 6))
        for k in range(n):
            t = k / n
            out.append((a[0] + (b[0] - a[0]) * t + rng.uniform(-amp, amp), a[1] + (b[1] - a[1]) * t + rng.uniform(-amp, amp)))
    out.append(pts[-1])
    return out


def _dash_segments(pts, dash, gap):
    segs = []
    carry = 0.0
    on = True
    cur = [pts[0]]
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        d = math.dist(a, b)
        t = 0.0
        while t < d:
            left = (dash if on else gap) - carry
            step = min(left, d - t)
            t += step
            carry += step
            pt = (a[0] + (b[0] - a[0]) * t / d, a[1] + (b[1] - a[1]) * t / d)
            if on:
                cur.append(pt)
            if carry >= (dash if on else gap) - 1e-6:
                if on:
                    segs.append(cur)
                on = not on
                carry = 0.0
                cur = [pt]
    if on and len(cur) > 1:
        segs.append(cur)
    return segs


def render_glyph(glyph: Glyph, style: str, size: int, seed: int = 1, transparent: bool = True,
                 ink=None, fill=None) -> Image.Image:
    """Render one glyph at ``size`` px in the named style."""
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(seed)
    k = S / 100.0
    pen = Pen()
    pad = 0.0
    if style == "token":
        frame = FRAMES.get(glyph.category, "circle")
        _draw_frame(d, frame, S, glyph.tint)
        pad = 0.24 if frame != "none" else 0.06
    glyph.draw(pen)

    def tr(p):
        return (p[0] * k * (1 - pad * 2) + S * pad, p[1] * k * (1 - pad * 2) + S * pad)

    if style == "charcoal":
        base_col = ink or CHARCOAL
        for op in pen.ops:
            col = BLOOD if op[-1] else base_col
            line_col = col + (235,)
            if op[0] == "line":
                pts = [tr(p) for p in op[1]]
                if op[2] == 0:
                    continue
                for j in range(2):
                    r = _rough(pts, 1.6 * k, rng)
                    d.line(r, fill=line_col, width=max(1, int(op[2] * k * (0.75 + 0.2 * j))), joint="curve")
            elif op[0] == "dashed":
                for seg in _dash_segments([tr(p) for p in op[1]], op[3] * k, op[4] * k):
                    d.line(_rough(seg, 1.0 * k, rng), fill=line_col, width=max(1, int(op[2] * k * 0.8)))
            elif op[0] == "poly":
                pts = [tr(p) for p in op[1]]
                mask = Image.new("L", (S, S), 0)
                ImageDraw.Draw(mask).polygon(pts, fill=255)
                hatch = Image.new("L", (S, S), 0)
                hd = ImageDraw.Draw(hatch)
                for x in range(-S, S * 2, int(7 * k)):
                    hd.line([(x, 0), (x - S, S)], fill=255, width=max(1, int(2.4 * k)))
                hatch = Image.composite(hatch, Image.new("L", (S, S), 0), mask)
                layer = Image.new("RGBA", (S, S), col + (0,))
                layer.putalpha(hatch.point(lambda v: int(v * 0.85)))
                img.alpha_composite(layer)
                d.line(_rough(pts + [pts[0]], 1.4 * k, rng), fill=line_col, width=max(1, int(4 * k)))
            elif op[0] == "circle":
                c = tr(op[1])
                r = op[2] * k * (1 - pad * 2)
                if op[3]:
                    d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=col + (210,))
                else:
                    pts = [(c[0] + math.cos(t / 20 * math.tau) * r, c[1] + math.sin(t / 20 * math.tau) * r) for t in range(21)]
                    d.line(_rough(pts, 1.2 * k, rng), fill=line_col, width=max(1, int(op[4] * k * 0.85)))
    else:
        if style == "stamp":
            body_col = fill or OCHRE
            edge_col = ink or CHARCOAL
        else:
            body_col = BONE
            edge_col = None
        # outline pass for stamp, then fill pass
        passes = [("edge", edge_col)] if edge_col else []
        passes.append(("fill", body_col))
        for kind, col in passes:
            grow = 3.2 * k if kind == "edge" else 0.0
            for op in pen.ops:
                if kind == "fill" and op[-1]:
                    col = BLOOD if style == "stamp" else GOLD
                elif kind == "fill":
                    col = body_col
                if op[0] == "line" and op[2] > 0:
                    w = int(op[2] * k * (1.15 if style == "stamp" else 0.85) * (1 - pad) + grow * 2)
                    pts = [tr(p) for p in op[1]]
                    d.line(pts, fill=col + (255,), width=max(1, w), joint="curve")
                    for pt in (pts[0], pts[-1]):
                        rr = w / 2
                        d.ellipse([pt[0] - rr, pt[1] - rr, pt[0] + rr, pt[1] + rr], fill=col + (255,))
                elif op[0] == "dashed":
                    w = int(op[2] * k * (1 - pad) + grow * 2)
                    for seg in _dash_segments([tr(p) for p in op[1]], op[3] * k, op[4] * k):
                        d.line(seg, fill=col + (255,), width=max(1, w))
                elif op[0] == "poly":
                    pts = [tr(p) for p in op[1]]
                    if grow:
                        d.line(pts + [pts[0]], fill=col + (255,), width=int(grow * 2), joint="curve")
                    d.polygon(pts, fill=col + (255,))
                elif op[0] == "circle":
                    c = tr(op[1])
                    r = op[2] * k * (1 - pad * 2)
                    if op[3]:
                        d.ellipse([c[0] - r - grow, c[1] - r - grow, c[0] + r + grow, c[1] + r + grow], fill=col + (255,))
                    else:
                        w = int(op[4] * k * (1 - pad) + grow * 2)
                        d.ellipse([c[0] - r - w / 2, c[1] - r - w / 2, c[0] + r + w / 2, c[1] + r + w / 2], outline=col + (255,),
                                  width=max(1, w))
        if style == "stamp":
            # pigment grain
            grain = Image.effect_noise((S, S), 60).point(lambda v: 255 if v > 150 else 0)
            a = img.getchannel("A")
            holes = Image.composite(Image.new("L", (S, S), 0), a, grain.point(lambda v: 255 if v > 200 else 0))
            img.putalpha(Image.blend(a, holes, 0.35))
    out = img.resize((size, size), Image.Resampling.LANCZOS)
    if not transparent:
        bg = Image.new("RGBA", out.size, (0, 0, 0, 255))
        bg.alpha_composite(out)
        out = bg
    return out


def _draw_frame(d: ImageDraw.ImageDraw, frame: str, S: int, tint):
    fill = (34, 38, 33, 240)
    edge = tint + (255,) if tint else (225, 183, 119, 255)
    w = int(S * 0.06)
    m = S * 0.06
    if frame == "circle":
        d.ellipse([m, m, S - m, S - m], fill=fill, outline=edge, width=w)
    elif frame == "diamond":
        d.polygon([(S / 2, m * 0.5), (S - m * 0.5, S / 2), (S / 2, S - m * 0.5), (m * 0.5, S / 2)], fill=fill)
        d.line([(S / 2, m * 0.5), (S - m * 0.5, S / 2), (S / 2, S - m * 0.5), (m * 0.5, S / 2), (S / 2, m * 0.5)], fill=edge,
               width=w, joint="curve")
    elif frame == "hex":
        pts = [(S / 2 + math.cos(math.radians(a)) * (S / 2 - m), S / 2 + math.sin(math.radians(a)) * (S / 2 - m)) for a in range(30, 390, 60)]
        d.polygon(pts, fill=fill)
        d.line(pts + [pts[0]], fill=edge, width=w, joint="curve")
    elif frame == "triangle":
        pts = [(S / 2, m * 0.6), (S - m * 0.6, S - m * 1.2), (m * 0.6, S - m * 1.2)]
        d.polygon(pts, fill=fill)
        d.line(pts + [pts[0]], fill=edge, width=w, joint="curve")
    elif frame == "house":
        pts = [(S / 2, m), (S - m, S * 0.36), (S - m, S - m), (m, S - m), (m, S * 0.36)]
        d.polygon(pts, fill=fill)
        d.line(pts + [pts[0]], fill=edge, width=w, joint="curve")
    elif frame == "rounded":
        d.rounded_rectangle([m, m * 1.8, S - m, S - m * 1.8], radius=S * 0.18, fill=fill, outline=edge, width=w)
    else:
        pass
