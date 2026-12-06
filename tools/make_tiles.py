"""Draw the medieval tiles of Arcadia and add them to the sheets in src/img.

Run it from the repository root:

    python tools/make_tiles.py

The script can be run as many times as needed: the tiles that were already in
the sheets are never touched, the generated ones are appended after them and
replaced at every run. Every tile uses the 16 colours of the original art.

Besides the sheets it writes src/img/names.json (name -> code): the drawn maps
of src/maps use those names instead of the codes.
"""

import json
import os
import random

from PIL import Image, ImageDraw

T = 32
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, "src", "img")
MARKER = '"_": "medioevo - generate da tools/make_tiles.py"'

# size of the hand drawn part of each sheet, in pixels: (width, height)
BASE = {"floor": (416, 640), "wall": (512, 384), "decor": (224, 512), "door": (224, 128)}
# first free code of each sheet
FIRST = {"floor": 10195, "wall": 74, "decor": 20063, "door": 30008}

# the palette of the original sheets (DawnBringer 16)
K = (20, 12, 28, 255)      # black
P = (68, 36, 52, 255)      # dark purple, used for outlines
N = (48, 52, 109, 255)     # navy
D = (78, 74, 78, 255)      # dark grey
B = (133, 76, 48, 255)     # brown
G = (52, 101, 36, 255)     # dark green
R = (208, 70, 72, 255)     # red
S = (117, 113, 97, 255)    # stone
U = (89, 125, 206, 255)    # blue
O = (210, 125, 44, 255)    # orange
L = (133, 149, 161, 255)   # light grey
g = (109, 170, 44, 255)    # grass green
F = (210, 170, 153, 255)   # flesh
C = (109, 194, 202, 255)   # cyan
Y = (218, 212, 94, 255)    # yellow
W = (222, 238, 214, 255)   # white
CLEAR = (0, 0, 0, 0)

# names for the hand drawn tiles that maps use most; any other old tile can
# still be used through its code
OLD_NAMES = {
    "prato": "10072", "erba": "10040", "erba_fiori": "10048",
    "sabbia": "10056", "sabbia_2": "10064", "neve": "10104",
    "mattoni": "10008", "parquet": "10175", "mattonelle": "10185",
    "tappeto_rosso": "10150",
    "acqua": "70001", "cascata": "70002", "lava": "70003",
}


class Canvas:
    """A small drawing surface with the helpers pixel art needs."""

    def __init__(self, seed, w=T, h=T, bg=CLEAR):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w, h), bg)
        self.d = ImageDraw.Draw(self.im)
        self.rnd = random.Random(seed)

    def get(self, x, y):
        return self.im.getpixel((x, y))

    def p(self, x, y, c, wrap=False):
        if wrap:
            x, y = x % self.w, y % self.h
        if 0 <= x < self.w and 0 <= y < self.h:
            self.im.putpixel((x, y), c)

    def rect(self, x0, y0, x1, y1, c):
        self.d.rectangle((x0, y0, x1, y1), fill=c)

    def oval(self, x0, y0, x1, y1, c):
        self.d.ellipse((x0, y0, x1, y1), fill=c)

    def poly(self, points, c):
        self.d.polygon(points, fill=c)

    def line(self, x0, y0, x1, y1, c, width=1):
        self.d.line((x0, y0, x1, y1), fill=c, width=width)

    def blob(self, cx, cy, r, c, only=None):
        """Filled circle; with `only` it paints just over that colour."""
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6:
                    if 0 <= x < self.w and 0 <= y < self.h:
                        if only is None or self.get(x, y) == only:
                            self.p(x, y, c)

    def speckle(self, c, count, only=None, box=None):
        """Scatter single pixels, optionally only over one colour."""
        x0, y0, x1, y1 = box or (0, 0, self.w - 1, self.h - 1)
        for _ in range(count):
            x, y = self.rnd.randint(x0, x1), self.rnd.randint(y0, y1)
            if only is None or self.get(x, y) == only:
                self.p(x, y, c)

    def outline(self, c=P):
        """Draw a one pixel border around everything that is not transparent."""
        todo = []
        for y in range(self.h):
            for x in range(self.w):
                if self.get(x, y)[3] != 0:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and self.get(nx, ny)[3] != 0:
                        todo.append((x, y))
                        break
        for x, y in todo:
            self.p(x, y, c)
        return self


# ---------------------------------------------------------------- floors

def cobble(seed, stone, mortar, light, other):
    c = Canvas(seed, bg=mortar)
    for row in range(4):
        y = row * 8
        start = c.rnd.choice([0, 3, 5]) + row * 4
        x = start
        while x < start + T:
            w = c.rnd.choice([6, 7, 8, 9, 10])
            left = start + T - x
            if left - w < 5:
                w = left
            col = c.rnd.choice([stone] * 7 + [other])
            for yy in range(y, y + 7):
                for xx in range(x, x + w - 1):
                    corner = yy in (y, y + 6) and xx in (x, x + w - 2)
                    if not corner:
                        c.p(xx, yy, col, True)
            if col == stone:
                for xx in range(x + 1, x + w - 3):
                    if c.rnd.random() < 0.6:
                        c.p(xx, y + 1, light, True)
            x += w
    return c


def dirt(seed, tufts=False):
    c = Canvas(seed, bg=B)
    c.speckle(O, 26)
    c.speckle(P, 8)
    for _ in range(6):
        x, y = c.rnd.randint(0, 28), c.rnd.randint(0, 31)
        c.line(x, y, x + 2, y, O)
    for _ in range(3):
        x, y = c.rnd.randint(2, 28), c.rnd.randint(2, 28)
        c.rect(x, y, x + 1, y + 1, S)
        c.p(x, y, F)
    if tufts:
        for _ in range(7):
            x, y = c.rnd.randint(2, 28), c.rnd.randint(4, 29)
            c.p(x, y, g); c.p(x + 1, y - 1, g); c.p(x - 1, y - 1, g); c.p(x, y - 2, G)
    return c


def flagstone(seed):
    c = Canvas(seed, bg=L)
    c.speckle(W, 9)
    c.speckle(S, 5)
    for y, cuts in ((0, (0, 19)), (11, (9, 26)), (21, (4, 16))):
        c.line(0, y, T - 1, y, S)
        height = {0: 11, 11: 10, 21: 11}[y]
        for x in cuts:
            c.line(x, y, x, y + height - 1, S)
    return c


def planks(seed, vertical):
    c = Canvas(seed, bg=B)
    for i in range(4):
        a = i * 8
        for n in range(8):
            for t in range(T):
                x, y = (a + n, t) if vertical else (t, a + n)
                if n == 7:
                    c.p(x, y, P)
                elif n == 0 and c.rnd.random() < 0.8:
                    c.p(x, y, O)
                elif c.rnd.random() < 0.05:
                    c.p(x, y, P)
        for end in (2, 29):
            x, y = (a + 3, end) if vertical else (end, a + 3)
            c.p(x, y, K)
    return c


def stone_bridge(seed, vertical, first=True, last=True):
    """Bridge deck; `first` and `last` tell which of the two parapets to draw."""
    c = flagstone(seed)
    for a, b in [edge for edge, wanted in (((0, 4), first), ((27, 31), last)) if wanted]:
        for t in range(T):
            for n in range(a, b + 1):
                col = D
                if n == a:
                    col = P
                elif n == a + 1:
                    col = L
                elif n == b:
                    col = P
                elif t % 8 == 7:
                    col = P
                else:
                    col = S
                x, y = (n, t) if vertical else (t, n)
                c.p(x, y, col)
    return c


def forest_floor(seed):
    c = Canvas(seed, bg=G)
    c.speckle(g, 46)
    c.speckle(P, 12)
    c.speckle(O, 4)
    return c


def meadow(seed):
    c = Canvas(seed, bg=g)
    for _ in range(9):
        x, y = c.rnd.randint(2, 28), c.rnd.randint(4, 29)
        c.p(x, y, G); c.p(x + 1, y - 1, G); c.p(x - 1, y - 1, G)
    for col in (W, Y, R, W, Y, W):
        x, y = c.rnd.randint(2, 28), c.rnd.randint(3, 28)
        c.p(x, y, col); c.p(x + 1, y, col); c.p(x, y + 1, col); c.p(x + 1, y + 1, col)
        c.p(x, y + 2, G)
    return c


def furrows(seed):
    c = Canvas(seed, bg=B)
    c.speckle(O, 30)
    for y in range(6, T, 8):
        c.line(0, y, T - 1, y, P)
        c.line(0, y + 1, T - 1, y + 1, P)
        for x in range(c.rnd.randint(0, 3), T, 5):
            c.p(x, y - 2, g); c.p(x, y - 3, g); c.p(x + 1, y - 4, G); c.p(x - 1, y - 4, g)
    return c


def wheat(seed):
    c = Canvas(seed, bg=Y)
    for _ in range(90):
        x, y = c.rnd.randint(0, 31), c.rnd.randint(0, 31)
        c.p(x, y, O); c.p(x, y + 1, O, True)
    c.speckle(W, 22)
    c.speckle(B, 10)
    return c


def gravel(seed):
    c = Canvas(seed, bg=F)
    for _ in range(26):
        x, y = c.rnd.randint(0, 31), c.rnd.randint(0, 31)
        col = c.rnd.choice([S, L, L, W])
        c.p(x, y, col); c.p(x + 1, y, col, True)
        c.p(x, y + 1, S, True)
    return c


def checker(seed):
    c = Canvas(seed, bg=W)
    for y in range(T):
        for x in range(T):
            if (x // 16 + y // 16) % 2:
                c.p(x, y, L)
            if x % 16 == 15 or y % 16 == 15:
                c.p(x, y, S)
    return c


# ----------------------------------------------------------------- roofs

def roof(seed, pal, top=False, bottom=False, left=False, right=False):
    base, shade, dark, light = pal
    c = Canvas(seed, bg=base)
    for row in range(4):
        y = row * 8
        off = 4 if row % 2 else 0
        for col in range(-1, 5):
            x = col * 8 + off
            c.p(x + 2, y + 1, light); c.p(x + 3, y + 1, light); c.p(x + 4, y + 1, light)
            for yy in range(2, 6):
                c.p(x + 7, y + yy, shade)
            c.p(x, y + 6, shade); c.p(x + 6, y + 6, shade); c.p(x + 7, y + 6, shade)
            for xx in range(1, 7):
                c.p(x + xx, y + 7, dark)
            c.p(x, y + 7, shade); c.p(x + 7, y + 7, shade)
    c.speckle(shade, 10, only=base)
    if top:        # the ridge: a row of round caps
        c.rect(0, 0, T - 1, 5, base)
        c.line(0, 0, T - 1, 0, dark)
        c.line(0, 1, T - 1, 1, light)
        c.line(0, 5, T - 1, 5, dark)
        for x in range(7, T, 8):
            c.line(x, 1, x, 4, shade)
    if bottom:     # the eave and the shadow it casts
        c.line(0, 29, T - 1, 29, shade)
        c.rect(0, 30, T - 1, 31, dark)
    if left:
        c.line(0, 0, 0, T - 1, dark)
        c.line(1, 0, 1, T - 1, light)
        c.line(2, 0, 2, T - 1, shade)
    if right:
        c.line(T - 1, 0, T - 1, T - 1, dark)
        c.line(T - 2, 0, T - 2, T - 1, shade)
        c.line(T - 3, 0, T - 3, T - 1, shade)
    return c


ROOFS = {"rosso": (R, B, P, F), "blu": (U, N, K, C), "ardesia": (S, D, P, L)}


# --------------------------------------------------------------- facades

def stone_course(c, y0):
    """The band of stones at the foot of a house."""
    c.rect(0, y0, T - 1, T - 1, S)
    c.line(0, y0, T - 1, y0, D)
    c.line(0, y0 + 1, T - 1, y0 + 1, L)
    for x in (9, 22):
        c.line(x, y0 + 1, x, T - 1, D)
    c.line(0, T - 1, T - 1, T - 1, D)


def window(c, shutters=G, slats=g, flowers=False):
    c.rect(10, 7, 21, 20, B)
    c.rect(11, 8, 20, 19, N)
    c.line(15, 8, 15, 19, B); c.line(16, 8, 16, 19, B)
    c.line(11, 13, 20, 13, B)
    c.p(12, 9, C); c.p(13, 9, C); c.p(12, 10, C); c.p(18, 15, U); c.p(19, 15, U)
    for x0 in (6, 22):
        c.rect(x0, 7, x0 + 3, 20, shutters)
        for y in range(9, 20, 3):
            c.line(x0, y, x0 + 3, y, slats)
        c.line(x0, 6, x0 + 3, 6, P); c.line(x0, 21, x0 + 3, 21, P)
    c.line(5, 7, 5, 20, P); c.line(26, 7, 26, 20, P)
    c.line(10, 6, 21, 6, P)
    c.rect(9, 21, 22, 22, L)
    c.line(9, 23, 22, 23, D)
    if flowers:
        c.rect(10, 19, 21, 21, B)
        for x, col in ((11, R), (13, g), (14, Y), (16, g), (17, R), (19, g), (20, W)):
            c.p(x, 18, col); c.p(x, 19, g if col != g else G)


def plaster(seed, base, shade, win=False, timber=False, flowers=False, cross=True):
    c = Canvas(seed, bg=base)
    c.speckle(shade, 18)
    c.rect(0, 0, T - 1, 1, shade)          # shadow of the eave
    stone_course(c, 26)
    if timber:
        for x0 in (0, 29):
            c.rect(x0, 0, x0 + 2, 25, B)
        c.rect(0, 0, T - 1, 2, B)
        c.rect(0, 23, T - 1, 25, B)
        c.line(0, 3, T - 1, 3, P); c.line(0, 22, T - 1, 22, P)
        c.line(3, 3, 3, 22, P); c.line(28, 3, 28, 22, P)
        if cross and not win:
            c.line(4, 4, 27, 21, B, 3)
            c.line(27, 4, 4, 21, B, 3)
    if win:
        window(c, flowers=flowers)
    return c


def stone_wall(seed):
    c = Canvas(seed, bg=S)
    for row in range(4):
        y = row * 8
        c.line(0, y + 7, T - 1, y + 7, D)
        off = 8 if row % 2 else 0
        for x in range(off - 1, T, 16):
            c.line(x, y, x, y + 6, D)
        for x in range(T):
            if c.rnd.random() < 0.55:
                c.p(x, y, L)
    for row in range(4):
        y = row * 8
        off = 8 if row % 2 else 0
        for x in range(off - 1, T, 16):
            c.line(x, y, x, y + 6, D)
    c.speckle(D, 12, only=S)
    return c


def stone_slit(seed):
    c = stone_wall(seed)
    c.rect(13, 7, 18, 23, D)
    c.rect(14, 8, 17, 22, L)
    c.rect(15, 9, 16, 21, K)
    return c


def stone_gothic(seed):
    c = stone_wall(seed)
    c.oval(9, 4, 22, 18, L)
    c.rect(9, 11, 22, 26, L)
    c.oval(11, 6, 20, 18, U)
    c.rect(11, 12, 20, 24, U)
    c.line(15, 6, 15, 24, N); c.line(16, 6, 16, 24, N)
    c.line(11, 15, 20, 15, N); c.line(11, 20, 20, 20, N)
    c.p(12, 10, C); c.p(13, 9, C); c.p(12, 11, C)
    c.p(18, 17, R); c.p(18, 18, R); c.p(13, 22, Y); c.p(13, 17, Y)
    c.line(8, 27, 23, 27, D)
    return c


def stone_rose(seed):
    c = stone_wall(seed)
    c.oval(5, 5, 26, 26, L)
    c.oval(7, 7, 24, 24, N)
    for x0, y0, x1, y1 in ((16, 7, 16, 24), (7, 16, 24, 16), (10, 10, 22, 22), (22, 10, 10, 22)):
        c.line(x0, y0, x1, y1, L)
    for x, y, col in ((12, 9, R), (19, 9, Y), (9, 13, U), (22, 13, R), (9, 19, Y), (22, 19, U), (12, 22, R), (19, 22, Y)):
        c.rect(x, y, x + 1, y + 1, col)
    c.oval(14, 14, 18, 18, Y)
    return c


def battlement(seed):
    c = stone_wall(seed)
    c.rect(0, 0, T - 1, 12, K)
    for x0 in (0, 16):
        c.rect(x0 + 1, 2, x0 + 10, 12, S)
        c.line(x0 + 1, 2, x0 + 10, 2, L)
        c.line(x0 + 1, 7, x0 + 10, 7, D)
        c.line(x0 + 10, 3, x0 + 10, 12, D)
        c.line(x0 + 5, 3, x0 + 5, 6, D)
    c.line(0, 13, T - 1, 13, L)
    return c


def banner(seed):
    c = stone_wall(seed)
    c.line(8, 3, 23, 3, P)
    c.poly([(10, 4), (21, 4), (21, 24), (16, 20), (10, 24)], R)
    c.line(10, 4, 10, 23, P); c.line(21, 4, 21, 23, P)
    c.rect(14, 8, 17, 15, Y)
    c.rect(12, 10, 19, 12, Y)
    return c


def shop(seed):
    c = plaster(seed, W, L)
    c.rect(3, 12, 28, 25, K)
    c.rect(3, 19, 28, 25, B)
    c.line(3, 19, 28, 19, O)
    for x, col in ((5, R), (9, Y), (13, g), (17, O), (21, R), (25, Y)):
        c.rect(x, 16, x + 2, 18, col)
        c.p(x, 16, W)
    for x in range(T):
        col = R if (x // 4) % 2 == 0 else W
        c.line(x, 2, x, 10 if x % 8 in (0, 7) else 11, col)
    c.line(0, 2, T - 1, 2, P)
    c.line(0, 12, T - 1, 12, P)
    return c


def cave_rock(seed, gold=False):
    """Rough rock of the mine; with `gold` a vein of ore runs through it."""
    c = Canvas(seed, bg=D)
    for _ in range(9):
        x, y = c.rnd.randint(0, T - 8), c.rnd.randint(0, T - 6)
        w, h = c.rnd.randint(5, 10), c.rnd.randint(4, 7)
        c.rect(x, y, x + w, y + h, S)
        c.line(x, y + h, x + w, y + h, P)
        c.line(x + w, y, x + w, y + h, P)
        c.line(x, y, x + w - 1, y, L)
    c.speckle(P, 30, only=D)
    if gold:
        x = 3
        for y in range(4, T - 3):
            x = max(2, min(T - 4, x + c.rnd.choice((0, 1, 1, 2))))
            c.p(x, y, O); c.p(x + 1, y, Y)
            if y % 5 == 0:
                c.p(x + 2, y, Y); c.p(x + 2, y - 1, W)
        for _ in range(5):
            gx, gy = c.rnd.randint(3, T - 5), c.rnd.randint(3, T - 5)
            c.rect(gx, gy, gx + 1, gy + 1, Y); c.p(gx, gy, W); c.p(gx + 1, gy + 1, O)
    return c


def bars(seed):
    """Iron bars of a cell, dark behind."""
    c = Canvas(seed, bg=K)
    c.rect(0, 0, T - 1, 3, D); c.line(0, 3, T - 1, 3, P)
    c.rect(0, T - 4, T - 1, T - 1, D); c.line(0, T - 4, T - 1, T - 4, S)
    for x in range(3, T, 6):
        c.rect(x, 4, x + 1, T - 5, L)
        c.line(x + 2, 4, x + 2, T - 5, D)
    c.rect(0, 14, T - 1, 15, S); c.line(0, 16, T - 1, 16, D)
    return c


def hedge(seed):
    c = Canvas(seed, bg=G)
    for _ in range(26):
        x, y = c.rnd.randint(0, 31), c.rnd.randint(0, 27)
        c.p(x, y, g); c.p(x + 1, y, g, True); c.p(x, y + 1, g, True)
    c.speckle(P, 18, only=G)
    c.rect(0, 29, T - 1, 31, P)
    c.line(0, 0, T - 1, 0, g)
    return c


# ----------------------------------------------------------------- doors

def house_door(seed, back):
    c = back
    c.oval(8, 4, 23, 18, P)
    c.rect(8, 11, 23, 31, P)
    c.oval(10, 6, 21, 18, B)
    c.rect(10, 12, 21, 30, B)
    for x in (13, 17):
        c.line(x, 7, x, 30, P)
    c.line(11, 9, 11, 30, O)
    c.rect(10, 14, 21, 14, D); c.rect(10, 26, 21, 26, D)
    c.rect(19, 20, 20, 21, Y)
    c.rect(6, 30, 25, 31, L)
    return c


def castle_gate(seed):
    c = stone_wall(seed)
    c.oval(4, 2, 27, 22, L)
    c.rect(4, 12, 27, 31, L)
    c.oval(7, 5, 24, 22, K)
    c.rect(7, 13, 24, 31, K)
    for x in range(9, 24, 4):
        c.line(x, 6, x, 16, D)
    c.line(7, 10, 24, 10, D)
    for x in range(9, 24, 4):
        c.p(x, 17, D); c.p(x, 18, S)
    for y in (8, 16, 24):
        c.line(4, y, 6, y, D); c.line(25, y, 27, y, D)
    return c


# ----------------------------------------------------------------- decor

def oak(seed):
    c = Canvas(seed, 64, 64)
    c.rect(28, 40, 35, 60, B)
    c.rect(33, 40, 35, 60, P)
    c.line(29, 42, 29, 58, O)
    c.poly([(24, 61), (28, 54), (36, 54), (40, 61)], B)
    for cx, cy, r in ((32, 24, 20), (16, 28, 11), (48, 28, 11), (22, 14, 10), (42, 14, 10), (32, 38, 10), (20, 38, 8), (44, 38, 8)):
        c.blob(cx, cy, r, G)
    for cx, cy, r in ((22, 14, 7), (34, 12, 6), (14, 26, 6), (28, 24, 7), (42, 20, 5), (20, 36, 4), (36, 34, 4), (48, 30, 4)):
        c.blob(cx - 1, cy - 1, r, g, only=G)
    c.speckle(G, 70, only=g)
    c.speckle(P, 26, only=G, box=(20, 22, 60, 48))
    c.speckle(Y, 8, only=g, box=(10, 6, 36, 26))
    return c.outline()


def pine(seed):
    c = Canvas(seed, 32, 64)
    c.rect(14, 50, 18, 60, B)
    c.rect(17, 50, 18, 60, P)
    for tip, base_y, half in ((3, 22, 9), (13, 37, 12), (25, 52, 14)):
        c.poly([(16, tip), (16 - half, base_y), (16 + half, base_y)], G)
        for i in range(0, half - 2, 3):
            y = base_y - 2 - i * 2
            c.line(16 - half + 3 + i, y, 16 - 2, y - 3, g)
    c.speckle(P, 14, only=G, box=(16, 8, 30, 52))
    return c.outline()


def bush(seed, berries=False):
    c = Canvas(seed)
    for cx, cy, r in ((16, 19, 9), (8, 22, 6), (24, 22, 6)):
        c.blob(cx, cy, r, G)
    for cx, cy, r in ((13, 15, 5), (7, 20, 3), (22, 19, 3)):
        c.blob(cx, cy, r, g, only=G)
    c.speckle(G, 12, only=g)
    if berries:
        for x, y in ((10, 18), (17, 14), (21, 22), (14, 24), (25, 19), (7, 24)):
            c.p(x, y, R); c.p(x + 1, y, R); c.p(x, y + 1, P)
    return c.outline()


def well(seed):
    c = Canvas(seed)
    c.rect(4, 17, 27, 26, S)
    c.oval(4, 21, 27, 30, S)
    c.oval(4, 11, 27, 22, L)
    c.oval(8, 13, 23, 20, N)
    c.p(11, 15, U); c.p(12, 15, U); c.p(13, 16, U)
    for x in (10, 16, 22):
        c.line(x, 23, x, 28, D)
    c.line(5, 25, 26, 25, D)
    c.rect(5, 3, 6, 16, B); c.rect(25, 3, 26, 16, B)
    c.rect(3, 1, 28, 3, B)
    c.line(3, 1, 28, 1, O)
    c.line(16, 4, 16, 10, F)
    c.rect(14, 10, 18, 13, B)
    c.line(14, 10, 18, 10, D)
    return c.outline()


def fountain(seed):
    c = Canvas(seed, 64, 64)
    c.rect(4, 36, 59, 50, S)
    c.oval(4, 38, 59, 62, S)
    c.oval(4, 20, 59, 50, L)
    c.oval(9, 24, 54, 46, U)
    for x, y, w in ((14, 32, 6), (40, 30, 7), (22, 41, 8), (38, 40, 6), (16, 38, 3), (46, 36, 4)):
        c.line(x, y, x + w, y, C)
    for x in range(10, 58, 8):
        c.line(x, 52, x, 59, D)
    c.line(6, 51, 57, 51, D)
    c.rect(29, 14, 34, 38, L)
    c.rect(33, 14, 34, 38, S)
    c.oval(27, 36, 36, 40, C)
    c.oval(21, 8, 42, 18, L)
    c.oval(24, 10, 39, 15, C)
    c.rect(30, 3, 33, 10, L)
    c.p(31, 2, W); c.p(32, 2, W)
    for x, y in ((22, 18), (20, 22), (41, 18), (43, 22), (31, 20), (32, 23)):
        c.p(x, y, W); c.p(x, y + 1, C)
    return c.outline()


def barrel(seed):
    c = Canvas(seed)
    c.rect(8, 8, 23, 27, B)
    c.oval(8, 23, 23, 29, B)
    c.oval(8, 4, 23, 12, O)
    c.oval(11, 6, 20, 10, B)
    for x in (12, 16, 20):
        c.line(x, 12, x, 28, P)
    c.line(10, 12, 10, 26, O)
    for y in (14, 23):
        c.line(8, y, 23, y, D)
        c.line(8, y + 1, 23, y + 1, L)
    return c.outline()


def crate(seed):
    c = Canvas(seed)
    c.rect(5, 8, 26, 28, O)
    c.rect(5, 8, 26, 10, B); c.rect(5, 26, 26, 28, B)
    c.rect(5, 8, 7, 28, B); c.rect(24, 8, 26, 28, B)
    c.line(8, 11, 23, 25, B, 2)
    c.line(8, 17, 23, 17, P)
    for x, y in ((6, 9), (25, 9), (6, 27), (25, 27)):
        c.p(x, y, Y)
    return c.outline()


def sacks(seed):
    c = Canvas(seed)
    for cx, cy in ((11, 21), (21, 22)):
        c.oval(cx - 7, cy - 8, cx + 7, cy + 7, F)
        c.rect(cx - 2, cy - 12, cx + 2, cy - 8, F)
        c.line(cx - 3, cy - 9, cx + 3, cy - 9, B)
        c.line(cx + 3, cy - 4, cx + 5, cy + 4, S)
        c.p(cx - 3, cy - 3, W); c.p(cx - 4, cy - 2, W)
    return c.outline()


def hay(seed):
    c = Canvas(seed)
    c.oval(3, 9, 28, 29, Y)
    c.rect(4, 18, 27, 27, Y)
    for _ in range(40):
        x, y = c.rnd.randint(4, 27), c.rnd.randint(11, 27)
        if c.get(x, y) == Y:
            c.p(x, y, O)
            if c.get(x, y + 1) == Y:
                c.p(x, y + 1, O)
    c.speckle(W, 14, only=Y, box=(5, 10, 20, 18))
    for x in (11, 20):
        c.line(x, 10, x, 28, B)
    return c.outline()


def logs(seed):
    c = Canvas(seed)
    for cx, cy in ((9, 23), (22, 23), (16, 14)):
        c.blob(cx, cy, 6, B)
        c.blob(cx, cy, 4, F)
        c.blob(cx, cy, 2, O)
        c.p(cx, cy, B)
    return c.outline()


def rock(seed):
    c = Canvas(seed)
    c.poly([(4, 26), (6, 14), (13, 7), (22, 8), (28, 17), (27, 27)], S)
    c.poly([(7, 14), (13, 8), (21, 9), (17, 15), (10, 17)], L)
    c.poly([(19, 18), (27, 18), (26, 27), (17, 27)], D)
    c.p(12, 10, W); c.p(13, 10, W); c.p(11, 11, W)
    c.line(4, 27, 27, 27, D)
    for x in (3, 9, 29):
        c.p(x, 27, g); c.p(x, 26, g); c.p(x + 1, 27, G)
    return c.outline()


def stall(seed, cloth):
    c = Canvas(seed, 64, 32)
    c.rect(4, 12, 5, 30, B); c.rect(58, 12, 59, 30, B)
    c.rect(4, 19, 59, 29, B)
    c.rect(3, 17, 60, 19, O)
    for x in range(8, 58, 8):
        c.line(x, 20, x, 29, P)
    goods = [R, Y, g, O, R, g, Y, O, W, R, Y, g, O]
    for i, col in enumerate(goods):
        x = 6 + i * 4
        c.rect(x, 14, x + 2, 16, col)
        c.p(x, 14, W)
    for x in range(1, 63):
        col = cloth if ((x - 1) // 6) % 2 == 0 else W
        c.line(x, 2, x, 10 if (x - 1) % 6 in (0, 5) else 11, col)
    c.line(1, 2, 62, 2, P)
    return c.outline()


def cart(seed):
    c = Canvas(seed, 64, 32)
    c.rect(6, 9, 46, 19, O)
    c.rect(6, 9, 46, 10, B); c.rect(6, 18, 46, 19, B)
    for x in range(6, 47, 8):
        c.line(x, 9, x, 19, B)
    c.oval(10, 2, 42, 12, Y)
    c.speckle(O, 30, only=Y)
    c.line(46, 15, 62, 21, B, 2)
    for cx in (15, 38):
        c.blob(cx, 22, 7, B)
        c.blob(cx, 22, 5, F)
        c.line(cx - 5, 22, cx + 5, 22, B); c.line(cx, 17, cx, 27, B)
        c.blob(cx, 22, 1, P)
    return c.outline()


def bench(seed):
    c = Canvas(seed)
    c.rect(4, 9, 27, 11, O); c.rect(4, 13, 27, 14, B)
    c.rect(5, 9, 6, 17, B); c.rect(25, 9, 26, 17, B)
    c.rect(3, 17, 28, 20, O)
    c.line(3, 20, 28, 20, B)
    c.rect(5, 21, 7, 26, B); c.rect(24, 21, 26, 26, B)
    return c.outline()


def fence(seed, vertical):
    c = Canvas(seed)
    if vertical:
        c.rect(15, 0, 16, 31, O)
        c.line(16, 0, 16, 31, B)
        for y in (6, 22):
            c.rect(14, y, 17, y + 3, B)
            c.line(14, y, 17, y, O)
        c.outline()
        for x in (15, 16):           # rails join the tiles above and below
            c.p(x, 0, O if x == 15 else B); c.p(x, 31, O if x == 15 else B)
    else:
        for y in (13, 20):
            c.rect(0, y, 31, y + 1, O)
            c.line(0, y + 1, 31, y + 1, B)
        for x in (5, 21):
            c.rect(x, 8, x + 3, 27, B)
            c.line(x, 8, x, 27, O)
        c.outline()
    return c


def low_wall(seed, vertical):
    c = Canvas(seed)
    if vertical:
        c.rect(10, 0, 21, 31, S)
        c.rect(11, 0, 13, 31, L)
        for y in range(7, T, 8):
            c.line(10, y, 21, y, D)
        c.line(10, 0, 10, 31, P); c.line(21, 0, 21, 31, P)
        c.line(20, 0, 20, 31, D)
    else:
        c.rect(0, 12, 31, 26, S)
        c.rect(0, 12, 31, 14, L)
        c.line(0, 20, 31, 20, D)
        for x in (7, 23):
            c.line(x, 15, x, 19, D)
        for x in (15, 31):
            c.line(x, 21, x, 26, D)
        c.line(0, 11, 31, 11, P); c.line(0, 27, 31, 27, P)
    return c


def statue(seed):
    c = Canvas(seed, 32, 64)
    c.rect(7, 46, 24, 60, S)
    c.rect(5, 44, 26, 47, L)
    c.rect(5, 58, 26, 61, S)
    c.line(8, 52, 23, 52, D)
    c.rect(11, 22, 20, 44, L)                # body
    c.rect(18, 22, 20, 44, S)
    c.blob(16, 15, 5, L)                      # head
    c.rect(12, 12, 20, 13, S)                 # helmet band
    c.poly([(16, 5), (13, 11), (19, 11)], L)  # crest
    c.rect(7, 24, 10, 34, L)                  # arm with the shield
    c.oval(4, 26, 12, 38, S)
    c.p(8, 31, W); c.p(8, 32, W)
    c.rect(21, 24, 23, 30, L)                 # arm with the sword
    c.line(24, 14, 24, 42, L); c.line(25, 14, 25, 42, S)
    c.line(22, 30, 27, 30, D)
    c.line(15, 34, 15, 44, D)
    return c.outline()


def vine(seed):
    c = Canvas(seed)
    c.rect(15, 6, 16, 30, B)
    c.line(0, 9, 31, 9, B)
    for cx, cy, r in ((4, 13, 5), (12, 14, 5), (21, 13, 5), (28, 14, 5), (16, 10, 4)):
        c.blob(cx, cy, r, G)
    for cx, cy in ((3, 11), (11, 12), (20, 11), (27, 12)):
        c.blob(cx, cy, 2, g, only=G)
    for cx, cy in ((7, 21), (24, 21), (12, 20), (20, 22)):
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (1, 1), (0, 2)):
            c.p(cx + dx, cy + dy, N if (dx + dy) % 2 else U)
    c.outline()
    c.p(0, 9, B); c.p(31, 9, B)
    return c


def tombstone(seed):
    c = Canvas(seed)
    c.oval(9, 6, 22, 18, L)
    c.rect(9, 12, 22, 27, L)
    c.rect(20, 10, 22, 27, S)
    c.line(15, 11, 15, 20, D); c.line(16, 11, 16, 20, D)
    c.line(12, 14, 19, 14, D)
    c.line(11, 23, 18, 23, S)
    c.outline()
    for x in (7, 12, 20, 24):
        c.p(x, 28, g); c.p(x, 27, g); c.p(x + 1, 28, G)
    return c


def lamp(seed):
    c = Canvas(seed, 32, 64)
    c.rect(15, 16, 16, 58, D)
    c.line(15, 16, 15, 58, L)
    c.rect(12, 57, 19, 60, D)
    c.rect(13, 30, 18, 31, D)
    c.rect(11, 5, 20, 15, D)
    c.rect(12, 6, 19, 14, Y)
    c.rect(14, 8, 17, 12, W)
    c.line(15, 6, 15, 14, D)
    c.poly([(16, 0), (10, 4), (21, 4)], P)
    return c.outline()


def flower_bed(seed):
    c = Canvas(seed)
    c.oval(2, 11, 29, 28, B)
    c.speckle(P, 20, only=B)
    for i in range(14):
        x, y = c.rnd.randint(6, 25), c.rnd.randint(14, 25)
        col = [R, Y, W, U][i % 4]
        c.p(x, y, col); c.p(x + 1, y, col); c.p(x, y - 1, col); c.p(x + 1, y - 1, col)
        c.p(x, y + 1, g); c.p(x - 1, y + 1, G)
    return c.outline()


def stump(seed):
    c = Canvas(seed)
    c.rect(8, 16, 23, 25, B)
    c.oval(8, 20, 23, 28, B)
    c.oval(8, 10, 23, 20, F)
    c.oval(11, 12, 20, 18, O)
    c.oval(14, 14, 17, 16, F)
    for x in (11, 15, 20):
        c.line(x, 21, x, 26, P)
    c.poly([(6, 28), (9, 24), (9, 28)], B)
    c.poly([(25, 28), (22, 24), (22, 28)], B)
    return c.outline()


def pumpkins(seed):
    c = Canvas(seed)
    for cx, cy, r in ((11, 20, 7), (22, 22, 5)):
        c.blob(cx, cy, r, O)
        c.line(cx, cy - r + 1, cx, cy + r - 1, B)
        c.line(cx - r // 2, cy - r + 2, cx - r // 2, cy + r - 2, B)
        c.line(cx + r // 2, cy - r + 2, cx + r // 2, cy + r - 2, B)
        c.p(cx - r + 2, cy - 2, Y); c.p(cx - r + 2, cy - 1, Y)
        c.rect(cx, cy - r - 2, cx + 1, cy - r, G)
    return c.outline()


def anvil(seed):
    c = Canvas(seed)
    c.rect(9, 22, 22, 27, B)
    c.line(9, 22, 22, 22, O)
    c.rect(12, 16, 19, 22, D)
    c.rect(6, 10, 25, 15, D)
    c.poly([(25, 10), (30, 12), (25, 15)], D)
    c.line(6, 10, 26, 10, L)
    c.line(7, 11, 20, 11, S)
    return c.outline()


# ------------------------------------------------------------- catalogue

def build():
    """Return, for each sheet, the list of (name, canvas) to append."""
    floor = [
        ("acciottolato", cobble(1, S, D, L, L)),
        ("acciottolato_2", cobble(2, S, D, L, S)),
        ("ciottoli_chiari", cobble(3, L, S, W, F)),
        ("terra", dirt(4)),
        ("terra_2", dirt(5)),
        ("terra_erba", dirt(6, tufts=True)),
        ("lastricato", flagstone(7)),
        ("assi_orizzontali", planks(8, False)),
        ("assi_verticali", planks(9, True)),
        ("ponte_pietra_orizzontale", stone_bridge(10, False)),
        ("ponte_pietra_verticale", stone_bridge(11, True)),
        ("sottobosco", forest_floor(12)),
        ("prato_fiorito", meadow(13)),
        ("campo_arato", furrows(14)),
        ("grano", wheat(15)),
        ("ghiaia", gravel(16)),
        ("scacchi", checker(17)),
        ("ponte_pietra_alto", stone_bridge(18, False, last=False)),
        ("ponte_pietra_basso", stone_bridge(19, False, first=False)),
        ("ponte_pietra_sinistra", stone_bridge(20, True, last=False)),
        ("ponte_pietra_destra", stone_bridge(21, True, first=False)),
    ]

    wall = []
    seed = 100
    for colour, pal in ROOFS.items():
        for row, (top, bottom) in (("alto", (True, False)), ("centro", (False, False)), ("basso", (False, True))):
            for side, (left, right) in (("sx", (True, False)), ("", (False, False)), ("dx", (False, True))):
                seed += 1
                name = "tetto_%s_%s%s" % (colour, row, "_" + side if side else "")
                wall.append((name, roof(seed, pal, top, bottom, left, right)))
    for colour, base, shade in (("crema", W, L), ("rosa", F, S), ("giallo", Y, O)):
        wall.append(("intonaco_" + colour, plaster(seed + 1, base, shade)))
        wall.append(("intonaco_%s_finestra" % colour, plaster(seed + 2, base, shade, win=True)))
        wall.append(("intonaco_%s_fiori" % colour, plaster(seed + 3, base, shade, win=True, flowers=True)))
        seed += 3
    wall += [
        ("graticcio", plaster(201, W, L, timber=True)),
        ("graticcio_finestra", plaster(202, W, L, win=True, timber=True)),
        ("bottega", shop(203)),
        ("pietra", stone_wall(204)),
        ("pietra_feritoia", stone_slit(205)),
        ("pietra_finestra_gotica", stone_gothic(206)),
        ("pietra_rosone", stone_rose(207)),
        ("pietra_merli", battlement(208)),
        ("pietra_stendardo", banner(209)),
        ("siepe", hedge(210)),
        ("roccia", cave_rock(211)),
        ("roccia_oro", cave_rock(212, gold=True)),
        ("sbarre", bars(213)),
    ]

    decor = [
        ("quercia", oak(301)),
        ("fontana", fountain(302)),
        ("abete", pine(303)),
        ("statua", statue(304)),
        ("lampione", lamp(305)),
        ("banco_rosso", stall(306, R)),
        ("banco_blu", stall(307, U)),
        ("carro", cart(308)),
        ("cespuglio", bush(309)),
        ("cespuglio_bacche", bush(310, berries=True)),
        ("pozzo", well(311)),
        ("botte", barrel(312)),
        ("cassa", crate(313)),
        ("sacchi", sacks(314)),
        ("fieno", hay(315)),
        ("tronchi", logs(316)),
        ("masso", rock(317)),
        ("panca", bench(318)),
        ("staccionata_orizzontale", fence(319, False)),
        ("staccionata_verticale", fence(320, True)),
        ("muretto_orizzontale", low_wall(321, False)),
        ("muretto_verticale", low_wall(322, True)),
        ("vite", vine(323)),
        ("lapide", tombstone(324)),
        ("aiuola", flower_bed(325)),
        ("ceppo", stump(326)),
        ("zucche", pumpkins(327)),
        ("incudine", anvil(328)),
    ]

    door = [
        ("porta_crema", house_door(401, plaster(401, W, L))),
        ("porta_rosa", house_door(402, plaster(402, F, S))),
        ("porta_gialla", house_door(403, plaster(403, Y, O))),
        ("porta_graticcio", house_door(404, plaster(404, W, L, timber=True, cross=False))),
        ("porta_pietra", house_door(405, stone_wall(405))),
        ("portone_castello", castle_gate(406)),
    ]
    return {"floor": floor, "wall": wall, "decor": decor, "door": door}


# --------------------------------------------------------------- packing

def pack(items, columns, first_row):
    """Place every canvas on the tile grid; return [(name, canvas, col, row)]."""
    used = set()
    placed = []
    for name, canvas in items:
        w, h = canvas.w // T, canvas.h // T
        row = first_row
        while True:
            spot = None
            for col in range(columns - w + 1):
                cells = [(col + i, row + j) for i in range(w) for j in range(h)]
                if not any(cell in used for cell in cells):
                    spot = col
                    used.update(cells)
                    break
            if spot is not None:
                placed.append((name, canvas, spot, row))
                break
            row += 1
    return placed


def write_sheet(kind, items, names):
    base_w, base_h = BASE[kind]
    path = os.path.join(IMG, kind + ".png")
    old = Image.open(path).convert("RGBA").crop((0, 0, base_w, base_h))

    if kind == "door":      # doors grow sideways: the rows below hold other frames
        rows = base_h // T
        placed = [(n, cv, base_w // T + i // rows, i % rows) for i, (n, cv) in enumerate(items)]
        sheet = Image.new("RGBA", (base_w + T * ((len(items) + rows - 1) // rows), base_h), CLEAR)
    else:
        placed = pack(items, base_w // T, base_h // T)
        rows = max(row + cv.h // T for _, cv, _, row in placed)
        sheet = Image.new("RGBA", (base_w, rows * T), CLEAR)
    sheet.paste(old, (0, 0))

    code = FIRST[kind]
    lines = []
    for name, canvas, col, row in placed:
        sheet.paste(canvas.im, (col * T, row * T))
        w, h = canvas.w // T, canvas.h // T
        for j in range(h):
            for i in range(w):
                text = "%05d" % code
                full = name if w * h == 1 else "%s_%d_%d" % (name, i, j)
                names[full] = text
                lines.append('  "%s":{"x": %d, "y": %d}' % (text, col + i, row + j))
                code += 1
    sheet.save(path)

    json_path = os.path.join(IMG, kind + ".json")
    with open(json_path, encoding="utf-8") as handle:
        text = handle.read()
    newline = "\r\n" if "\r\n" in text else "\n"
    text = text.replace("\r\n", "\n")
    if MARKER in text:
        text = text[:text.index(MARKER)]
    else:
        text = text.rstrip()[:-1]       # drop the closing brace
    text = text.rstrip().rstrip(",")
    text += ",\n\n  " + MARKER + ",\n" + ",\n".join(lines) + "\n}\n"
    json.loads(text)                    # refuse to write a broken file
    with open(json_path, "w", encoding="utf-8", newline="") as handle:
        handle.write(text.replace("\n", newline))
    return len(lines)


def main():
    names = dict(OLD_NAMES)
    for kind, items in build().items():
        count = write_sheet(kind, items, names)
        print("%-6s +%d tile" % (kind, count))
    with open(os.path.join(IMG, "names.json"), "w", encoding="utf-8") as handle:
        json.dump(names, handle, indent=2)
    print("nomi in src/img/names.json")


if __name__ == "__main__":
    main()
