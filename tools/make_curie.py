"""Draw the three floors of the Marie Curie school of Pergine Valsugana.

Run it from the repository root:

    python tools/make_curie.py

It writes src/maps/curie_piano0.lua, curie_piano1.lua and curie_piano2.lua:
maps drawn with characters (see src/blueprint.lua) that can also be
changed by hand. Running the script again rewrites them.

The building is a U open to the north, the same on every floor:

    +-------+                 +-------+
    | west  |                 | east  |
    | arm   |    courtyard    | arm   |
    |       |                 |       |
    |       +-----------------+       |
    |   corridor of the base          |
    | rooms | atrium + stairs | rooms |
    +-------------[entrance]----------+

Each arm has rooms on both sides of a corridor; the base has a corridor
along the courtyard and the rooms to the south. The atrium in the middle
holds two staircases; two more are in the arms. On the ground floor the
east arm is the gym and the courtyard is a garden.
"""

import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPS = os.path.join(ROOT, "src", "maps")

W, H = 78, 52
FLOORS = 3

# where the stairs are: name of the arrival point -> (up cells, down cells, point)
STAIRS = {
    "scala_atrio_ovest": ([(30, 50), (31, 50)], [(32, 50), (33, 50)], (31, 47)),
    "scala_atrio_est": ([(46, 50), (47, 50)], [(44, 50), (45, 50)], (46, 47)),
    "scala_nord_ovest": ([(10, 1)], [(12, 1)], (11, 3)),
    "scala_nord_est": ([(65, 19)], [(67, 19)], (66, 21)),
}

# the rows of rooms of the arms and the columns of the two sides
ARM_ROWS = [(1, 8), (10, 17), (19, 26), (28, 33)]
ARMS = {
    # side: (x0, x1, x of the wall with the door)
    "ovest": {"A": (1, 8, 9), "B": (14, 20, 13), "corridor": (10, 12)},
    "est": {"A": (69, 76, 68), "B": (57, 63, 64), "corridor": (65, 67)},
}

# preferred character of each thing in the drawing
PREFERRED = {
    ("floor", "10117"): ".", ("floor", "parquet_aula"): ",", ("floor", "linoleum"): ":",
    ("floor", "mattonelle"): ";", ("floor", "piastrelle_bagno"): "_",
    ("floor", "palestra"): "=", ("floor", "palestra_riga_orizzontale"): "-",
    ("floor", "palestra_riga_verticale"): "|", ("floor", "palestra_incrocio"): "+",
    ("floor", "prato"): "'", ("floor", "ghiaia"): "`", ("floor", "assi_orizzontali"): "a",
    ("floor", "tappeto_rosso"): "r", ("floor", "prato_fiorito"): "*",
    ("wall", False): "#", ("wall", True): "W", ("tile", "siepe"): "H",
    ("tile", "lavagna"): "L", ("tile", "bacheca"): "N", ("tile", "orologio"): "O",
    ("tile", "ascensore"): "E", ("door", "spawn"): "G",
    ("targa", "targa"): "T", ("targa", "targa_lato"): "R",
}
OBJECTS = {
    "banco": "b", "cattedra": "C", "computer": "c", "armadietti": "k", "macchinetta": "m",
    "lavandino": "l", "water_bagno": "w", "bancone_laboratorio": "x", "microscopio": "o",
    "scheletro": "s", "scaffale": "S", "poltroncina": "p", "leggio": "g", "canestro": "h",
    "materassino": "n", "pallone": "z", "fotocopiatrice": "f", "tavolo": "t",
    "scrivania": "d", "pianta_alta": "P", "20001": "V", "quercia": "Q", "abete": "Y",
    "panca": "q", "aiuola": "i", "statua": "M", "fontana": "F", "cassa": "X",
    "lampione": "j", "cespuglio": "u",
}
SIZES = {"cattedra": (2, 1), "quercia": (2, 2), "fontana": (2, 2), "statua": (1, 2),
         "abete": (1, 2), "lampione": (1, 2), "lavagna": (2, 1)}
FLOOR_NAMES = {"aula": "parquet_aula", "lab": "linoleum", "bagno": "piastrelle_bagno"}


class Plan:
    """The cells of one floor and the helpers to fill them."""

    def __init__(self, level):
        self.level = level
        self.cells = [[None] * W for _ in range(H)]
        self.outdoor = set()
        self.keep = set()        # cells to leave free: in front of the doors
        self.titles = []

    # ------------------------------------------------------------ cells
    def get(self, x, y):
        if 0 <= x < W and 0 <= y < H:
            return self.cells[y][x]
        return None

    def set(self, x, y, cell):
        self.cells[y][x] = cell

    def is_wall(self, x, y):
        cell = self.get(x, y)
        return cell is not None and cell[0] in ("wall", "tile", "targa", "door")

    def ground(self, x, y):
        cell = self.get(x, y)
        if cell and cell[0] == "floor":
            return cell[1]
        if cell and len(cell) > 2 and cell[0] in ("obj", "npc", "point"):
            return cell[2]
        return None

    def free(self, x, y):
        cell = self.get(x, y)
        return cell is not None and cell[0] == "floor" and (x, y) not in self.keep

    def fill(self, x0, y0, x1, y1, cell):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, cell)

    def floor(self, x0, y0, x1, y1, name):
        self.fill(x0, y0, x1, y1, ("floor", name))

    def walls(self, x0, y0, x1, y1):
        self.fill(x0, y0, x1, y1, ("wall", False))

    # ---------------------------------------------------------- objects
    def put(self, x, y, name, needed=False):
        """Put an object on free floor; quietly skip it if there is no room."""
        w, h = SIZES.get(name, (1, 1))
        cells = [(x + i, y + j) for j in range(h) for i in range(w)]
        if not all(self.free(cx, cy) for cx, cy in cells):
            if needed:
                raise ValueError("%s: no room for %s at %d,%d" % (self.level, name, x, y))
            return False
        ground = self.ground(x, y)
        for cx, cy in cells:
            self.set(cx, cy, ("obj", name, ground))
        return True

    def on_wall(self, x, y, name):
        """A tile drawn on a straight piece of horizontal wall (boards, clocks)."""
        w = SIZES.get(name, (1, 1))[0]
        for i in range(w):
            cell = self.get(x + i, y)
            assert cell == ("wall", False), "%s: %s at %d,%d is not on a wall" % (self.level, name, x + i, y)
            assert not self.is_wall(x + i, y - 1) and not self.is_wall(x + i, y + 1), \
                "%s: %s at %d,%d is not on a straight wall" % (self.level, name, x + i, y)
        for i in range(w):
            self.set(x + i, y, ("tile", name))

    def board(self, x, y):
        """The blackboard on the wall above a room, as near to x as it fits."""
        for dx in (0, -1, 1, -2, 2, -3, 3):
            cells = [(x + dx, y), (x + dx + 1, y)]
            if all(self.get(cx, cy) == ("wall", False) and not self.is_wall(cx, cy - 1)
                   and not self.is_wall(cx, cy + 1) for cx, cy in cells):
                self.on_wall(x + dx, y, "lavagna")
                return True
        return False

    def npc(self, x, y, code, nickname, allow_x=0, allow_y=0):
        assert self.free(x, y), "%s: no room for %s" % (self.level, nickname)
        # people walk through furniture: they may roam only over free floor
        for xx in range(x - allow_x, x + allow_x + 1):
            for yy in range(y - allow_y, y + allow_y + 1):
                assert self.free(xx, yy), "%s: %s would walk on %d,%d" % (self.level, nickname, xx, yy)
        self.set(x, y, ("npc", code, self.ground(x, y), nickname, allow_x, allow_y))
        for xx in range(x - allow_x, x + allow_x + 1):
            for yy in range(y - allow_y, y + allow_y + 1):
                self.keep.add((xx, yy))

    # ------------------------------------------------------------ doors
    def doorway(self, x, y, vertical_wall, title=None, lines=None, plaque_side=-1):
        """Open a wall cell; with a title, a plaque with the name of the room."""
        a = self.ground(x - 1, y) if vertical_wall else self.ground(x, y - 1)
        b = self.ground(x + 1, y) if vertical_wall else self.ground(x, y + 1)
        self.set(x, y, ("floor", b or a))
        for d in (-1, 1):
            self.keep.add((x + d, y) if vertical_wall else (x, y + d))
        if title:
            px, py = (x, y + plaque_side) if vertical_wall else (x + plaque_side, y)
            assert self.get(px, py) == ("wall", False), "%s: no wall for the plaque of %s" % (self.level, title)
            variant = "targa_lato" if vertical_wall else "targa"
            self.set(px, py, ("targa", variant, title, tuple(lines or [title])))
            self.titles.append(title)

    def stairs(self, name):
        ups, downs, point = STAIRS[name]
        if self.level < FLOORS - 1:
            for x, y in ups:
                self.set(x, y, ("door", "scale_su", "curie_piano%d" % (self.level + 1), name))
        if self.level > 0:
            for x, y in downs:
                self.set(x, y, ("door", "scale_giu", "curie_piano%d" % (self.level - 1), name))
        px, py = point
        self.set(px, py, ("point", name, self.ground(px, py)))
        self.keep.add(point)
        # the stairs that do not exist on this floor leave a plant
        for x, y in (downs if self.level == 0 else ups if self.level == FLOORS - 1 else []):
            self.put(x, y, "20001")

    # ---------------------------------------------------------- windows
    def windows(self):
        """Every third piece of an outer wall gets a window."""
        def outside(x, y):
            return self.get(x, y) is None or (x, y) in self.outdoor

        for y in range(H):
            for x in range(W):
                if self.get(x, y) != ("wall", False):
                    continue
                left, right = self.is_wall(x - 1, y), self.is_wall(x + 1, y)
                up, down = self.is_wall(x, y - 1), self.is_wall(x, y + 1)
                if left and right and not up and not down and x % 3 == 1:
                    if outside(x, y - 1) != outside(x, y + 1):
                        self.set(x, y, ("wall", True))
                elif up and down and not left and not right and y % 3 == 1:
                    if outside(x - 1, y) != outside(x + 1, y):
                        self.set(x, y, ("wall", True))


# ================================================================ rooms

def classroom(p, x0, y0, x1, y1, door_side):
    """Board on the north wall, the teacher's desk and the desks in rows."""
    p.board((x0 + x1) // 2, y0 - 1)
    teacher = x0 + 1 if door_side != "W" else x1 - 2
    p.put(teacher, y0 + 1, "cattedra")
    for y in range(y0 + 3, y1 + 1, 2):
        for x in range(x0 + 1, x1, 2):
            p.put(x, y, "banco")
    p.put(x1, y0 + 1, "20001") or p.put(x0, y0 + 1, "20001")


def computer_lab(p, x0, y0, x1, y1, door_side, shelves=False):
    p.board((x0 + x1) // 2, y0 - 1)
    p.put(x0 + 1, y0 + 1, "cattedra")
    for y in range(y0 + 3, y1 + 1, 2):
        for x in range(x0 + 1, x1):
            if (x - x0) % 4 != 0:
                p.put(x, y, "computer")
    if shelves:
        for y in range(y0 + 3, y1 + 1, 2):
            p.put(x1 if door_side == "W" else x0, y, "scaffale")
    p.put(x1, y0 + 1, "pianta_alta")


def science_lab(p, x0, y0, x1, y1, door_side, kind):
    p.board((x0 + x1) // 2, y0 - 1)
    p.put(x0 + 1, y0 + 1, "cattedra")
    extra = {"scienze": "microscopio", "biologia": "microscopio", "chimica": "lavandino",
             "fisica": "computer"}[kind]
    for n, y in enumerate(range(y0 + 3, y1, 3)):
        for x in range(x0 + 1, x1):
            if (x - x0) % 5 == 0:
                continue
            p.put(x, y, extra if (x + n) % 3 == 0 else "bancone_laboratorio")
    if kind in ("scienze", "biologia"):
        p.put(x1, y0 + 1, "scheletro")
    for x in range(x0, x1 + 1, 3):
        p.put(x, y1, "scaffale" if kind != "chimica" else "lavandino")


def library(p, x0, y0, x1, y1, door_side):
    for x in range(x0, x1 + 1):
        p.put(x, y0, "scaffale")
    shelf_x = x0 if door_side != "W" else x1
    for y in range(y0 + 2, y1 + 1):
        p.put(shelf_x, y, "scaffale")
    for y in range(y0 + 3, y1 - 1, 4):
        for x in range(x0 + 2, x1 - 1, 3):
            p.put(x, y, "tavolo")
            p.put(x + 1, y, "tavolo")
    for y in range(y0 + 5, y1, 4):
        for x in range(x0 + 3, x1 - 1, 4):
            p.put(x, y, "scaffale")
    p.put(x1, y1, "pianta_alta")


def office(p, x0, y0, x1, y1, kind):
    """Secretary, head teacher and teachers' room."""
    if kind == "segreteria":
        for x in range(x0 + 1, x1):
            if x != (x0 + x1) // 2:
                p.put(x, y0 + 3, "scrivania")
        for x in range(x0, x1 + 1, 2):
            p.put(x, y1, "scaffale")
        p.put(x0, y0 + 5, "fotocopiatrice")
        p.put(x1, y0 + 5, "fotocopiatrice")
        for y in range(y0 + 6, y1 - 1, 2):
            p.put(x0, y, "armadietti")
        p.put(x0, y0, "pianta_alta")
        p.put(x1, y0, "pianta_alta")
    elif kind == "presidenza":
        p.floor(x0 + 2, y0 + 2, x1 - 2, y1 - 2, "tappeto_rosso")
        for x in range(x0 + 2, x1 - 1):
            p.put(x, y0 + 3, "scrivania")
        for x in range(x0, x1 + 1, 2):
            p.put(x, y1, "scaffale")
        p.put(x0 + 3, y1 - 3, "tavolo")
        p.put(x0 + 4, y1 - 3, "tavolo")
        p.put(x0, y0, "pianta_alta")
        p.put(x1, y0, "pianta_alta")
    elif kind == "sala_prof":
        for y in (y0 + 3, y0 + 4):
            for x in range(x0 + 2, x1 - 1):
                p.put(x, y, "tavolo")
        for y in (y1 - 2, y1 - 1):
            for x in range(x0 + 2, x1 - 1):
                p.put(x, y, "tavolo")
        for x in range(x0, x1 + 1, 2):
            p.put(x, y1, "armadietti")
        p.put(x1, y0 + 1, "macchinetta")
        p.put(x0, y0 + 1, "scaffale")


def bathroom(p, x0, y0, x1, y1):
    for x in range(x0 + 1, x1 + 1, 2):
        p.put(x, y0, "water_bagno")
    for x in range(x0, x0 + 3):
        p.put(x, y1, "lavandino")


def changing_room(p, x0, y0, x1, y1):
    for x in range(x0, x1 + 1):
        p.put(x, y0, "armadietti")
    for y in range(y0 + 2, y1, 2):
        for x in range(x0 + 1, x1):
            p.put(x, y, "panca")
    p.put(x1, y1, "lavandino")


def infirmary(p, x0, y0, x1, y1):
    for x in range(x0 + 1, x1, 3):
        p.put(x, y0 + 1, "materassino")
    p.put(x1, y0, "armadietti")
    p.put(x0, y0, "armadietti")
    p.put(x0 + 1, y1, "scrivania")
    p.put(x1, y1, "lavandino")
    p.put(x1 - 1, y1, "pianta_alta")


def storeroom(p, x0, y0, x1, y1, sport=False):
    for x in range(x0, x1 + 1, 2):
        p.put(x, y0, "scaffale")
    things = ["cassa", "materassino", "pallone"] if sport else ["cassa", "fotocopiatrice", "cassa"]
    for i, x in enumerate(range(x0 + 1, x1, 2)):
        p.put(x, y1, things[i % len(things)])
    p.put(x0, y1 - 1, "cassa")


def drawing_room(p, x0, y0, x1, y1, door_side):
    p.board((x0 + x1) // 2, y0 - 1)
    p.put(x0 + 1, y0 + 1, "cattedra")
    for y in range(y0 + 3, y1 + 1, 3):
        for x in range(x0 + 1, x1):
            if (x - x0) % 3 != 0:
                p.put(x, y, "tavolo")
    p.put(x1, y0 + 1, "scaffale")


def video_room(p, x0, y0, x1, y1, door_side):
    p.board((x0 + x1) // 2, y0 - 1)
    p.put((x0 + x1) // 2 - 1, y0 + 2, "leggio")
    for y in range(y0 + 4, y1 + 1, 2):
        for x in range(x0 + 1, x1):
            p.put(x, y, "poltroncina")


def small_room(p, x0, y0, x1, y1, door_side):
    """Room for lessons in small groups."""
    p.board((x0 + x1) // 2, y0 - 1)
    for y in (y0 + 2, y0 + 3):
        for x in range(x0 + 2, x1 - 1):
            p.put(x, y, "tavolo")
    p.put(x0, y1, "scaffale")
    p.put(x1, y1, "pianta_alta")


def furnish(p, kind, x0, y0, x1, y1, door_side):
    if kind == "aula":
        classroom(p, x0, y0, x1, y1, door_side)
    elif kind in ("informatica", "lingue"):
        computer_lab(p, x0, y0, x1, y1, door_side, shelves=(kind == "lingue"))
    elif kind in ("scienze", "biologia", "chimica", "fisica"):
        science_lab(p, x0, y0, x1, y1, door_side, kind)
    elif kind == "biblioteca":
        library(p, x0, y0, x1, y1, door_side)
    elif kind == "bagni":
        bathroom(p, x0, y0, x1, y1)
    elif kind == "spogliatoio":
        changing_room(p, x0, y0, x1, y1)
    elif kind == "infermeria":
        infirmary(p, x0, y0, x1, y1)
    elif kind in ("magazzino", "archivio"):
        storeroom(p, x0, y0, x1, y1, sport=(kind == "magazzino"))
    elif kind == "disegno":
        drawing_room(p, x0, y0, x1, y1, door_side)
    elif kind == "video":
        video_room(p, x0, y0, x1, y1, door_side)
    elif kind == "piccola":
        small_room(p, x0, y0, x1, y1, door_side)
    elif kind in ("segreteria", "presidenza", "sala_prof"):
        office(p, x0, y0, x1, y1, kind)
    else:
        raise ValueError(kind)


GROUND = {
    "aula": "parquet_aula", "informatica": "linoleum", "lingue": "linoleum", "scienze": "linoleum",
    "biologia": "linoleum", "chimica": "linoleum", "fisica": "linoleum", "biblioteca": "parquet_aula",
    "bagni": "piastrelle_bagno", "spogliatoio": "piastrelle_bagno", "infermeria": "piastrelle_bagno",
    "magazzino": "parquet_aula", "archivio": "parquet_aula", "disegno": "parquet_aula", "video": "parquet_aula",
    "piccola": "parquet_aula", "segreteria": "parquet_aula", "presidenza": "parquet_aula", "sala_prof": "parquet_aula",
}


# ============================================================= building

def shell(p):
    """Walls of the U and the corridors, the same on every floor."""
    p.walls(0, 0, 21, 34)
    p.walls(56, 0, 77, 34)
    p.walls(0, 34, 77, 51)
    for arm in ARMS.values():
        cx0, cx1 = arm["corridor"]
        p.floor(cx0, 1, cx1, 38, "10117")
    p.floor(10, 35, 67, 38, "10117")


def arm_rooms(p, side, rooms):
    """rooms: list of (A or B, first row, last row, kind, title, lines)."""
    arm = ARMS[side]
    for part, y0, y1, kind, title, lines in rooms:
        x0, x1, door_x = arm[part]
        p.floor(x0, y0, x1, y1, GROUND[kind])
        doors = [(y0 + y1) // 2] if y1 - y0 < 10 else [y0 + 3, y1 - 3]
        door_side = "E" if door_x > x1 else "W"
        for n, y in enumerate(doors):
            p.doorway(door_x, y, True, title if n == 0 else None, lines)
        furnish(p, kind, x0, y0, x1, y1, door_side)


def base_rooms(p, rooms):
    """rooms of the base: (x0, x1, kind, title, lines, door x)."""
    for x0, x1, kind, title, lines, door_x in rooms:
        p.floor(x0, 40, x1, 50, GROUND[kind])
        p.doorway(door_x, 39, False, title, lines, plaque_side=1)
        furnish(p, kind, x0, 40, x1, 50, "N")


def corners(p, title_w, kind_w, title_e, kind_e):
    """The two short rooms at the ends of the corridor of the base."""
    for x0, x1, door_x, title, kind in ((1, 8, 9, title_w, kind_w), (69, 76, 68, title_e, kind_e)):
        p.floor(x0, 35, x1, 38, GROUND[kind])
        p.doorway(door_x, 37, True, title, None)
        furnish(p, kind, x0, 35, x1, 38, "E" if door_x > x1 else "W")


def atrium(p, ground_floor):
    """The hall in the middle of the base with the two staircases."""
    p.floor(30, 39, 47, 50, "mattonelle")
    # the two stairwells, open to the north
    for x0 in (29, 43):
        p.walls(x0, 44, x0 + 5, 51)
        p.floor(x0 + 1, 45, x0 + 4, 50, "mattonelle")
        p.floor(x0 + 2, 44, x0 + 3, 44, "mattonelle")
    for x, y in ((33, 40), (43, 40)):          # pillars
        p.walls(x, y, x + 1, y + 1)
    # where "prova_mappa.bat curie_piano0" puts the player
    p.set(38, 42, ("point", "inizio", "mattonelle"))
    p.keep.add((38, 42))
    if ground_floor:
        p.set(38, 51, ("door", "porta_vetro", "spawn", None))
        p.set(39, 51, ("door", "porta_vetro", "spawn", None))
        p.floor(37, 46, 40, 50, "tappeto_rosso")
        p.set(38, 49, ("point", "ingresso", "tappeto_rosso"))
        p.keep.update({(38, 50), (39, 50), (38, 49), (39, 49)})
        p.put(35, 47, "scrivania", needed=True)
        p.put(35, 50, "20001")
        p.put(42, 50, "20001")
        p.put(42, 45, "macchinetta")
        p.put(42, 46, "macchinetta")
    else:
        for x in range(35, 43, 2):
            p.put(x, 48, "panca")
        p.put(35, 45, "macchinetta")
        p.put(42, 45, "macchinetta")
        p.put(38, 45, "pianta_alta")
        p.put(39, 45, "pianta_alta")
    p.on_wall(36, 51, "ascensore")


def corridor_things(p, level):
    """Lockers, plants, boards and clocks along the corridors."""
    for x in (15, 16, 17, 25, 26, 51, 52, 60, 61, 62):
        p.put(x, 35, "armadietti")
    for x in (22, 55):
        p.put(x, 35, "20001")
    for x in (24, 53):
        p.put(x, 35, "macchinetta")
    for arm in ARMS.values():
        cx0, cx1 = arm["corridor"]
        for y in (9, 27):
            if p.ground(cx1, y) == "10117":
                p.put(cx1, y, "20001")
    for x, name in ((12, "bacheca"), (27, "orologio"), (50, "bacheca"), (66, "bacheca")):
        if p.get(x, 39) == ("wall", False) and not p.is_wall(x, 38) and not p.is_wall(x, 40):
            p.on_wall(x, 39, name)


def courtyard(p):
    """Ground floor: the garden inside the U."""
    for y in range(0, 34):
        for x in range(22, 56):
            p.outdoor.add((x, y))
    p.floor(22, 0, 55, 33, "prato")
    p.fill(22, 0, 55, 0, ("tile", "siepe"))
    p.floor(38, 1, 39, 33, "ghiaia")
    p.floor(30, 13, 47, 20, "ghiaia")
    p.floor(32, 14, 45, 19, "prato_fiorito")
    p.floor(38, 14, 39, 19, "ghiaia")
    # the way out of the base: two open glass doors
    p.floor(38, 34, 39, 34, "ghiaia")
    p.keep.update({(38, 33), (39, 33), (38, 35), (39, 35)})
    p.put(36, 15, "statua", needed=True)
    p.put(41, 15, "statua", needed=True)
    p.put(38, 22, "fontana", needed=True)
    for x, y in ((24, 3), (29, 6), (24, 10), (51, 3), (46, 6), (52, 10), (24, 25), (52, 25), (28, 29), (48, 29)):
        p.put(x, y, "quercia", needed=True)
    for x, y in ((33, 3), (44, 3), (27, 17), (50, 17)):
        p.put(x, y, "abete")
    for y in (5, 9, 26, 30):
        p.put(37, y, "panca")
        p.put(40, y, "panca")
    for x in range(31, 47, 3):
        p.put(x, 12, "aiuola")
        p.put(x, 21, "aiuola")
    for x, y in ((36, 2), (41, 2), (36, 31), (41, 31)):
        p.put(x, y, "lampione")
    for x, y in ((23, 1), (54, 1), (23, 32), (54, 32), (30, 32), (47, 32)):
        p.put(x, y, "cespuglio")


def gym(p):
    """Ground floor: the gym fills the north of the east arm."""
    p.floor(57, 1, 76, 17, "palestra")
    p.floor(57, 9, 76, 9, "palestra_riga_orizzontale")
    p.floor(66, 1, 66, 17, "palestra_riga_verticale")
    p.set(66, 9, ("floor", "palestra_incrocio"))
    p.walls(56, 18, 77, 18)
    p.doorway(66, 18, False, "Palestra", ["Palestra", "Scarpe da ginnastica pulite, per favore!"])
    p.put(66, 1, "canestro", needed=True)
    p.put(66, 16, "canestro", needed=True)
    for y in range(3, 8):
        p.put(57, y, "materassino")
    for y in range(11, 16):
        p.put(76, y, "materassino")
    for x, y in ((60, 5), (71, 4), (62, 13), (73, 12), (69, 7)):
        p.put(x, y, "pallone")


def build(level):
    p = Plan(level)
    shell(p)
    ovest, est = [], []
    if level == 0:
        ovest = [
            ("A", 1, 17, "biblioteca", "Biblioteca", ["Biblioteca", "Si entra in silenzio. Prestiti dalle 10 alle 13."]),
            ("A", 19, 33, "scienze", "Laboratorio di scienze", None),
            ("B", 1, 8, "aula", "Aula 1A", None),
            ("B", 10, 17, "aula", "Aula 1B", None),
            ("B", 19, 26, "aula", "Aula 1C", None),
            ("B", 28, 33, "archivio", "Ripostiglio", ["Ripostiglio", "Riservato al personale ausiliario."]),
        ]
        est = [
            ("B", 19, 26, "spogliatoio", "Spogliatoio maschile", None),
            ("B", 28, 33, "spogliatoio", "Spogliatoio femminile", None),
            ("A", 19, 26, "infermeria", "Infermeria", None),
            ("A", 28, 33, "magazzino", "Magazzino attrezzi", None),
        ]
    elif level == 1:
        ovest = [
            ("A", 1, 17, "lingue", "Laboratorio linguistico", None),
            ("A", 19, 26, "aula", "Aula 3A", None),
            ("A", 28, 33, "piccola", "Aula di sostegno", None),
            ("B", 1, 8, "aula", "Aula 2A", None),
            ("B", 10, 17, "aula", "Aula 2B", None),
            ("B", 19, 26, "aula", "Aula 2C", None),
            ("B", 28, 33, "archivio", "Archivio", None),
        ]
        est = [
            ("A", 1, 17, "fisica", "Laboratorio di fisica", None),
            ("A", 19, 26, "aula", "Aula 3B", None),
            ("A", 28, 33, "piccola", "Aula studio", None),
            ("B", 1, 8, "aula", "Aula 2D", None),
            ("B", 10, 17, "aula", "Aula 2E", None),
            ("B", 19, 26, "aula", "Aula 3C", None),
            ("B", 28, 33, "archivio", "Ripostiglio", None),
        ]
    else:
        ovest = [
            ("A", 1, 17, "video", "Aula video", None),
            ("A", 19, 26, "aula", "Aula 5A", None),
            ("A", 28, 33, "piccola", "Aula studio", None),
            ("B", 1, 8, "aula", "Aula 4A", None),
            ("B", 10, 17, "aula", "Aula 4B", None),
            ("B", 19, 26, "aula", "Aula 4C", None),
            ("B", 28, 33, "archivio", "Archivio storico", None),
        ]
        est = [
            ("A", 1, 17, "biologia", "Laboratorio di biologia", None),
            ("A", 19, 26, "aula", "Aula 5B", None),
            ("A", 28, 33, "piccola", "Sportello di ascolto", None),
            ("B", 1, 8, "aula", "Aula 4D", None),
            ("B", 10, 17, "aula", "Aula 5C", None),
            ("B", 19, 26, "aula", "Aula 5D", None),
            ("B", 28, 33, "archivio", "Ripostiglio", None),
        ]
    if level == 0:
        gym(p)
    arm_rooms(p, "ovest", ovest)
    arm_rooms(p, "est", est)

    if level == 0:
        base = [(1, 19, "segreteria", "Segreteria", ["Segreteria", "Sportello studenti: 8.00 - 10.00 e 12.00 - 13.00"], 15),
                (21, 28, "presidenza", "Presidenza", ["Presidenza", "Bussare prima di entrare."], 24),
                (49, 56, "sala_prof", "Sala professori", None, 52),
                (58, 76, "video", "Aula magna", ["Aula magna", "Assemblee, conferenze e la festa di fine anno."], 59)]
    elif level == 1:
        base = [(1, 19, "informatica", "Laboratorio di informatica 1", None, 15),
                (21, 28, "aula", "Aula 2F", None, 24),
                (49, 56, "aula", "Aula 3D", None, 52),
                (58, 76, "chimica", "Laboratorio di chimica", None, 59)]
    else:
        base = [(1, 19, "informatica", "Laboratorio di informatica 2", None, 15),
                (21, 28, "aula", "Aula 4E", None, 24),
                (49, 56, "aula", "Aula 5E", None, 52),
                (58, 76, "disegno", "Aula di disegno", None, 59)]
    base_rooms(p, base)
    corners(p, "Bagni", "bagni", "Bagni", "bagni")
    atrium(p, level == 0)
    # on the ground floor the stairs of the east arm are under the gym
    for name in STAIRS:
        p.stairs(name)
    if level == 0:
        courtyard(p)
    corridor_things(p, level)
    people(p, level)
    p.windows()
    return p


# ============================================================== people

PEOPLE = {
    0: [(36, 46, "60036", "curie_bidello", 0, 0),
        (10, 44, "60019", "curie_segretaria", 1, 0),
        (24, 45, "60042", "curie_preside", 0, 0),
        (4, 5, "60044", "curie_bibliotecaria", 0, 0),
        (2, 21, "60011", "curie_prof_scienze", 0, 0),
        (61, 10, "60024", "curie_prof_ginnastica", 1, 0),
        (33, 25, "60001", "curie_studente_cortile", 1, 0),
        (45, 36, "60030", "curie_studentessa", 1, 0),
        (52, 42, "60027", "curie_prof_lettere", 0, 0)],
    1: [(4, 41, "60040", "curie_prof_informatica", 0, 0),
        (20, 37, "60004", "curie_studente_ritardo", 1, 0),
        (61, 41, "60008", "curie_prof_chimica", 0, 0),
        (38, 41, "60013", "curie_rappresentante", 1, 0),
        (11, 20, "60023", "curie_studente_gita", 0, 1)],
    2: [(61, 41, "60046", "curie_prof_disegno", 0, 0),
        (40, 42, "60028", "curie_maturanda", 1, 0),
        (73, 2, "60032", "curie_prof_biologia", 0, 0),
        (66, 24, "60002", "curie_studente_ascensore", 0, 1)],
}


def people(p, level):
    for x, y, code, nickname, ax, ay in PEOPLE[level]:
        p.npc(x, y, code, nickname, ax, ay)


# ============================================================== writing

def lua(value):
    if isinstance(value, str):
        return '"%s"' % value.replace("\\", "\\\\").replace('"', '\\"')
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, (list, tuple)):
        return "{" + ", ".join(lua(v) for v in value) + "}"
    raise TypeError(value)


def entry_of(cell):
    """The key of a cell (cells with the same key share a character) and its legend entry."""
    kind = cell[0]
    if kind == "floor":
        return ("floor", cell[1]), lua(cell[1])
    if kind == "wall":
        return ("wall", cell[1]), '{muro = "scuola"%s}' % (", finestra = true" if cell[1] else "")
    if kind == "tile":
        return ("tile", cell[1]), lua(cell[1])
    if kind == "obj":
        return ("obj", cell[1], cell[2]), "{%s, %s}" % (lua(cell[2]), lua(cell[1]))
    if kind == "targa":
        # one symbol for every plaque of a kind: the texts are listed apart
        return ("targa", cell[1]), None
    if kind == "door":
        _, tile, dest, arrivo = cell
        if dest == "spawn":
            return ("door", "spawn"), '{porta = %s, dest = "spawn", dest_x = 33, dest_y = 1}' % lua(tile)
        return ("door", tile, dest, arrivo), "{porta = %s, dest = %s, arrivo = %s}" % (lua(tile), lua(dest), lua(arrivo))
    if kind == "point":
        _, name, ground = cell
        return ("point", name), "{%s, punto = %s}" % (lua(ground), lua(name))
    if kind == "npc":
        _, code, ground, nickname, ax, ay = cell
        return ("npc", nickname), "{%s, %s, nickname = %s, allow_x = %d, allow_y = %d}" % (
            lua(ground), lua(code), lua(nickname), ax, ay)
    raise ValueError(cell)


POOL = "0123456789ABDIJKRTUZcdeyv^~<>(){}[]?!@$%&/\\;"


def write(p):
    chars = {}
    legend = []
    used = set()
    pool = [c for c in POOL + "".join(chr(i) for i in range(33, 127)) if c not in '"\\ ']

    texts = {}

    def char_of(cell):
        key, text = entry_of(cell)
        if key[0] == "targa":
            texts.setdefault(key, []).append(list(cell[3]))
        if key in chars:
            return chars[key]
        want = None
        if key in PREFERRED:
            want = PREFERRED[key]
        elif key[0] == "obj" and key[1] in OBJECTS:
            want = OBJECTS[key[1]]
        if want is None or want in used:
            want = next(c for c in pool if c not in used and c not in PREFERRED.values() and c not in OBJECTS.values())
        used.add(want)
        chars[key] = want
        legend.append((want, text, key))
        return want

    rows = []
    for y in range(H):
        row = ""
        for x in range(W):
            cell = p.get(x, y)
            row += " " if cell is None else char_of(cell)
        rows.append(row.rstrip())

    # the plaques: the texts in reading order
    for i, (char, text, key) in enumerate(legend):
        if key[0] == "targa":
            items = ",\n".join("      " + lua(lines) for lines in texts[key])
            legend[i] = (char, "{tile = %s, testi = {\n%s,\n    }}" % (lua(key[1]), items), key)
    order = {"floor": 0, "wall": 1, "tile": 2, "door": 3, "point": 4, "obj": 5, "targa": 6, "npc": 7}
    legend.sort(key=lambda item: (order[item[2][0]], item[1]))
    names = {0: "piano terra", 1: "primo piano", 2: "secondo piano"}
    out = []
    out.append("-- Istituto Marie Curie, Pergine Valsugana: %s." % names[p.level])
    out.append("-- Scritta da tools/make_curie.py (si puo' anche cambiare a mano, vedi src/blueprint.lua).")
    out.append("return {")
    out.append('  name = "curie_piano%d",' % p.level)
    out.append('  fondo = "10117",')
    out.append("  legenda = {")
    for char, text, key in legend:
        out.append("    [%s] = %s," % (lua(char), text))
    out.append("  },")
    out.append("  disegno = {")
    for row in rows:
        out.append("    %s," % lua(row))
    out.append("  },")
    out.append("}")
    path = os.path.join(MAPS, "curie_piano%d.lua" % p.level)
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(out) + "\n")
    return path, len(legend)


def main():
    for level in range(FLOORS):
        plan = build(level)
        path, symbols = write(plan)
        print("%s: %d simboli, %d locali" % (os.path.relpath(path, ROOT), symbols, len(plan.titles)))


if __name__ == "__main__":
    main()
