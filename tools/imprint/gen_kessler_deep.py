"""Kessler Deep generator, v2: painted floors, auto walls, edge-banded floors, caves.

Rooms are painted as floor; walls are generated around them, so shapes can be anything. Rooms are kept apart by
at least one tile, which becomes wall. Doors and windows are placed in those wall gaps.
Coordinates are BYOND's: x right, y up, (1,1) bottom-left.
"""
import itertools
import re
import random
import string
import sys
from collections import deque

W, H = 240, 152
rng = random.Random(1173)

ROCK = "/turf/closed/wall/strata_ice/dirty"
WALL = "/turf/closed/wall/strata_outpost"
RWALL = "/turf/closed/wall/strata_outpost/reinforced"
VOIDWALL = "/turf/closed/void"

F_PLATE = "/turf/open/floor/plating"
F_CATWALK = "/turf/open/floor/plating/plating_catwalk/prison"
F_FLOORPLATE = "/turf/open/floor/prison/floor_plate"
F_MARKED = "/turf/open/floor/prison/floor_marked"
F_GRID = "/turf/open/floor/greengrid"
F_SQUARES = "/turf/open/floor/corsat/squares"
F_CPLATE = "/turf/open/floor/corsat/plate"
F_WOOD = "/turf/open/floor/wood"
F_FAKEWOOD = "/turf/open/floor/strata/fake_wood"
F_CARPET = "/turf/open/floor/carpet"
F_KITCHEN = "/turf/open/floor/prison/kitchen"
F_FREEZER = "/turf/open/floor/freezerfloor"
F_STERILE = "/turf/open/floor/prison/sterile_white"
F_ORANGE = "/turf/open/floor/strata/orange_cover"
F_ICE = "/turf/open/ice"
F_CAVE = "/turf/open/auto_turf/ice/layer1"
F_SNOW = "/turf/open/auto_turf/snow/brown_base/layer2"
F_VOID = "/turf/open/void"
F_BLUE = "/turf/open/floor/strata/blue1"

# Edge-banded floor families: (edge, inner corner, centre). Edge dirs: bare = south.
FAM = {
    "med": ("/turf/open/floor/prison/whitegreen", "/turf/open/floor/prison/whitegreencorner", "/turf/open/floor/prison/bright_clean"),
    "sec": ("/turf/open/floor/prison/darkred2", "/turf/open/floor/prison/darkredcorners2", F_FLOORPLATE),
    "hab": ("/turf/open/floor/prison/darkbrown2", "/turf/open/floor/prison/darkbrowncorners2", F_FLOORPLATE),
    "eng": ("/turf/open/floor/prison/darkyellow2", "/turf/open/floor/prison/darkyellowcorners2", F_FLOORPLATE),
    "comms": ("/turf/open/floor/prison/blue", "/turf/open/floor/prison/bluecorner", F_FLOORPLATE),
    "lab": ("/turf/open/floor/prison/whitepurple", "/turf/open/floor/prison/whitepurplecorner", "/turf/open/floor/prison/bright_clean2"),
    "hub": ("/turf/open/floor/prison/darkpurple2", "/turf/open/floor/prison/darkpurplecorners2", F_FLOORPLATE),
    "corr": ("/turf/open/floor/prison/darkbrown2", "/turf/open/floor/prison/darkbrowncorners2", F_FLOORPLATE),
}

A = {k: "/area/imprint/" + v for k, v in {
    "lab": "lab", "hub": "hub", "corr": "corridor", "maint": "maintenance", "med": "medical", "morgue": "medical/morgue",
    "hab": "habitation", "admin": "habitation/admin", "comms": "comms", "eng": "engineering", "caves": "caves",
    "lift": "lift", "descent": "descent", "void": "void", "hollow": "hollow", "outside": "outside", "safe": "safe",
    "dark": "dark", "memory": "descent/memory"}.items()}

# Tile state. kind: None (undecided), "room", "door", "window", "cave", "outside", "void", "rock", "wall", "voidwall"
kind = [[None] * (H + 2) for _ in range(W + 2)]
turf = [[None] * (H + 2) for _ in range(W + 2)]
area = [[A["dark"]] * (H + 2) for _ in range(W + 2)]
owner = [[None] * (H + 2) for _ in range(W + 2)]
objs = [[[] for _ in range(H + 2)] for _ in range(W + 2)]
warnings = []


def inb(x, y):
    return 1 <= x <= W and 1 <= y <= H


class Room:
    def __init__(self, name, a, floor=None, fam=None, light="tube"):
        self.name, self.a, self.floor, self.fam, self.light = name, a, floor, fam, light
        self.tiles = set()

    @property
    def bbox(self):
        xs = [t[0] for t in self.tiles]
        ys = [t[1] for t in self.tiles]
        return min(xs), min(ys), max(xs), max(ys)

    def centre_floor(self):
        return FAM[self.fam][2] if self.fam else self.floor


rooms = {}


def room(name, rects, a, floor=None, fam=None, chamfer=0, minus=(), light="tube"):
    r = Room(name, a, floor, fam, light)
    r.rects = list(rects)
    tiles = set()
    for x1, y1, x2, y2 in rects:
        for x in range(x1, x2 + 1):
            for y in range(y1, y2 + 1):
                tiles.add((x, y))
    for x1, y1, x2, y2 in minus:
        for x in range(x1, x2 + 1):
            for y in range(y1, y2 + 1):
                tiles.discard((x, y))
    if chamfer:
        xs = [t[0] for t in tiles]
        ys = [t[1] for t in tiles]
        bx1, by1, bx2, by2 = min(xs), min(ys), max(xs), max(ys)
        for (x, y) in list(tiles):
            for cx, cy in ((bx1, by1), (bx1, by2), (bx2, by1), (bx2, by2)):
                if abs(x - cx) + abs(y - cy) < chamfer:
                    tiles.discard((x, y))
    for (x, y) in tiles:
        if kind[x][y] is not None:
            warnings.append(f"room {name} overlaps {owner[x][y].name if owner[x][y] else kind[x][y]} at {x},{y}")
        kind[x][y] = "room"
        owner[x][y] = r
        area[x][y] = A[a]
        turf[x][y] = r.centre_floor()
    r.tiles = tiles
    rooms[name] = r
    return r


def footprint(rects, chamfer=0):
    """Solid building mass: undecided tiles inside become wall, so rooms sit inside a building, not in rock."""
    tiles = set()
    for x1, y1, x2, y2 in rects:
        for x in range(x1, x2 + 1):
            for y in range(y1, y2 + 1):
                tiles.add((x, y))
    if chamfer:
        xs = [t[0] for t in tiles]
        ys = [t[1] for t in tiles]
        bx1, by1, bx2, by2 = min(xs), min(ys), max(xs), max(ys)
        tiles = {(x, y) for (x, y) in tiles
                 if all(abs(x - cx) + abs(y - cy) >= chamfer for cx, cy in ((bx1, by1), (bx1, by2), (bx2, by1), (bx2, by2)))}
    for (x, y) in tiles:
        if kind[x][y] is None:
            kind[x][y] = "fill"


def pillars(r, spots):
    for (x, y) in spots:
        if (x, y) in r.tiles:
            r.tiles.discard((x, y))
            kind[x][y] = "fill"
            owner[x][y] = None


def put(x, y, path, **v):
    objs[x][y].append((path, v))


def opening(x, y, what, path, rname=None, **v):
    """A door or window in a wall gap. Takes the floor and area of the room named, or of a neighbour."""
    if kind[x][y] in ("room", "cave"):
        warnings.append(f"{what} at {x},{y} sits on a floor tile of {owner[x][y].name if owner[x][y] else kind[x][y]}")
    nb = rooms[rname] if rname else None
    if not nb:
        for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            o = owner[x + dx][y + dy]
            if o:
                nb = o
                break
    kind[x][y] = what
    turf[x][y] = nb.centre_floor() if nb else F_PLATE
    area[x][y] = A[nb.a] if nb else A["corr"]
    put(x, y, path, **v)


GENERIC_DOOR = "/obj/structure/machinery/door/airlock/almayer/generic"
MAINT_DOOR = "/obj/structure/machinery/door/airlock/almayer/maint/colony"
MED_DOOR = "/obj/structure/machinery/door/airlock/almayer/medical/glass/colony"
ENG_DOOR = "/obj/structure/machinery/door/airlock/almayer/engineering/colony"
SEC_DOOR = "/obj/structure/machinery/door/airlock/almayer/security/colony"
CMD_DOOR = "/obj/structure/machinery/door/airlock/almayer/command/colony"
WINDOW = "/obj/structure/window/framed/strata/reinforced"


def door(x, y, path=GENERIC_DOOR, rname=None, **v):
    opening(x, y, "door", path, rname, **v)


def window(x, y, rname=None):
    opening(x, y, "window", WINDOW, rname)


def windows(x1, y1, x2, y2, rname=None):
    for x in range(x1, x2 + 1):
        for y in range(y1, y2 + 1):
            window(x, y, rname)


def shaft(points, name):
    """A 1-wide unlit maintenance shaft. Walls are generated around it like any room."""
    r = Room(name, "maint", F_PLATE)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        for x in range(min(ax, bx), max(ax, bx) + 1):
            for y in range(min(ay, by), max(ay, by) + 1):
                if kind[x][y] in (None, "fill"):
                    kind[x][y] = "room"
                    owner[x][y] = r
                    area[x][y] = A["maint"]
                    turf[x][y] = F_CATWALK if (x + y) % 5 else F_PLATE
                    r.tiles.add((x, y))
                elif kind[x][y] not in ("door",) and owner[x][y] is not r:
                    warnings.append(f"shaft {name} crosses {kind[x][y]} at {x},{y}")
    rooms[name] = r
    return r


# ---------------------------------------------------------------------------
# Caves: worm tunnels between waypoints, roughened by cellular automata.

def worm(points, width=(2, 3), a="caves", jitter=1):
    cells = set()
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        x, y = ax, ay
        steps = 0
        while (x, y) != (bx, by) and steps < 2000:
            steps += 1
            w = rng.randint(*width)
            for dx in range(-w // 2, w - w // 2):
                for dy in range(-w // 2, w - w // 2):
                    cells.add((x + dx, y + dy))
            dx = (bx > x) - (bx < x)
            dy = (by > y) - (by < y)
            if dx and dy:
                if rng.random() < 0.5:
                    dy = 0
                else:
                    dx = 0
            if rng.random() < 0.25 * jitter:
                if dx:
                    dy = rng.choice((-1, 1))
                    dx = 0
                elif dy:
                    dx = rng.choice((-1, 1))
                    dy = 0
            x += dx
            y += dy
    return cells


def blob(cx, cy, rx, ry, fill=0.62, iters=4):
    cells = set()
    for x in range(cx - rx, cx + rx + 1):
        for y in range(cy - ry, cy + ry + 1):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d <= 1 and rng.random() < fill + (0.35 if d < 0.4 else 0):
                cells.add((x, y))
    for _ in range(iters):
        nxt = set()
        for x in range(cx - rx - 1, cx + rx + 2):
            for y in range(cy - ry - 1, cy + ry + 2):
                n = sum((x + dx, y + dy) in cells for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy)
                if n >= 5 or ((x, y) in cells and n >= 4):
                    nxt.add((x, y))
        cells = nxt
    return cells


def roughen(cells, iters=2):
    for _ in range(iters):
        grown = set(cells)
        for (x, y) in cells:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if rng.random() < 0.18:
                    grown.add((x + dx, y + dy))
        cells = grown
    return cells


def cave(cells, a="caves", floor=F_CAVE, keep_clear=1):
    """Lays cave floor on cells, keeping keep_clear tiles away from station floors (doors excepted)."""
    for (x, y) in cells:
        if not (3 <= x <= W - 2 and 3 <= y <= H - 2):
            continue
        if kind[x][y] is not None:
            continue
        near = False
        for dx in range(-keep_clear, keep_clear + 1):
            for dy in range(-keep_clear, keep_clear + 1):
                k = kind[x + dx][y + dy] if inb(x + dx, y + dy) else None
                if k in ("room", "window") or (k == "door" and max(abs(dx), abs(dy)) > 1):
                    near = True
        if near:
            continue
        kind[x][y] = "cave"
        turf[x][y] = floor
        area[x][y] = A[a]


# ===========================================================================
# Z1: THE STATION (v3: hand-authored, compact rooms; nothing grows, nothing is carved at random)
# ===========================================================================
# Progression: lab (start, keycard door) -> south corridor -> hub. Security (lockdown card) and engineering
# (habitation breaker) are open. Medical needs the lockdown code, habitation needs the breaker, comms needs the code
# from habitation's tape deck. Every shortcut (shafts, caves) is bolted at the locked end, so it can only be opened
# from inside a wing the group has already reached.

SHORTCUT = "/obj/structure/machinery/door/airlock/almayer/maint/colony/imprint_shortcut"
KEYCARD_DOOR = "/obj/structure/machinery/door/airlock/almayer/generic/imprint_keycard"

# --- Hub atrium: an octagon around the bore lift, four pillars, four doors.
hub = room("hub", [(72, 68, 88, 84)], "hub", fam="hub", chamfer=5)
pillars(hub, [(75, 71), (85, 71), (75, 81), (85, 81)])
for x in range(78, 83):
    for y in range(74, 79):
        area[x][y] = A["lift"]
        turf[x][y] = F_GRID
door(80, 67, GENERIC_DOOR, "hub")
door(80, 85, GENERIC_DOOR, "hub")
door(71, 76, GENERIC_DOOR, "hub")
door(89, 76, GENERIC_DOOR, "hub")

# --- South: the corridor from the lab to the hub, security, the lab alcove, the link to engineering.
room("s_corr", [(79, 53, 81, 66)], "corr", fam="corr")
door(80, 52, KEYCARD_DOOR, "s_corr")
room("eng_link", [(82, 53, 104, 55)], "corr", fam="corr")
room("security", [(83, 57, 90, 63)], "hub", fam="sec")
door(82, 60, SEC_DOOR, "security")
window(82, 58, "security")
room("lab_alcove", [(73, 57, 77, 61)], "safe", floor=F_ORANGE, light="warm")
door(78, 59, GENERIC_DOOR, "lab_alcove")
door(72, 59, MAINT_DOOR, "lab_alcove")

# --- The imprint lab: the cradle hall around the array, a vestibule to the keycard door, and four side rooms.
room("cradle_hall", [(72, 36, 88, 46)], "lab", fam="lab", chamfer=3)
room("lab_vestibule", [(78, 47, 82, 51)], "lab", fam="lab")
room("observation", [(90, 38, 95, 45)], "lab", fam="lab")
door(89, 41, MED_DOOR, "observation")
for y in (39, 40, 42, 43):
    window(89, y, "observation")
room("records", [(64, 38, 70, 45)], "lab", floor=F_FAKEWOOD)
door(71, 41, GENERIC_DOOR, "records")
room("scanning", [(69, 29, 75, 34)], "lab", floor=F_STERILE)
door(75, 35, MED_DOOR, "scanning")
# The array chamber: sealed, straight south of the cradles. Every cradle's cable runs to its door.
room("array_chamber", [(77, 28, 83, 34)], "lab", floor=F_CPLATE)
door(80, 35, "/obj/structure/machinery/door/airlock/almayer/secure/colony/imprint_array_door", "array_chamber")
room("print_store", [(85, 29, 91, 34)], "lab", floor=F_FREEZER)
door(85, 35, ENG_DOOR, "print_store")

# --- West: medical. One corridor; rooms either side; the morgue and its cold store at the far end.
room("w_corr", [(62, 75, 70, 77)], "corr", fam="corr")
door(61, 76, "/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad/medical", "w_corr")
room("med_corr", [(40, 75, 60, 77)], "med", fam="med")
room("triage", [(52, 79, 59, 84)], "med", fam="med")
door(55, 78, MED_DOOR, "triage")
room("infirmary", [(40, 79, 50, 86)], "med", fam="med")
door(45, 78, MED_DOOR, "infirmary")
windows(47, 78, 48, 78, "infirmary")
room("print_bay", [(40, 88, 48, 93)], "med", fam="lab")
door(45, 87, MED_DOOR, "print_bay")
room("quarantine", [(52, 86, 58, 92)], "med", fam="med")
door(55, 85, MED_DOOR, "quarantine")
window(53, 85, "quarantine")
room("surgery", [(52, 67, 58, 73)], "med", fam="med")
door(55, 74, MED_DOOR, "surgery")
room("med_alcove", [(46, 69, 50, 73)], "safe", floor=F_ORANGE, light="warm")
door(48, 74, MED_DOOR, "med_alcove")
door(48, 68, SHORTCUT, "med_alcove", bolt_dir=1)            # bolted on the alcove side: opens from medical only
room("pharmacy", [(40, 67, 44, 73)], "med", fam="med")
door(42, 74, MED_DOOR, "pharmacy")
room("morgue", [(31, 72, 38, 80)], "morgue", floor=F_BLUE)
door(39, 76, MED_DOOR, "morgue")
room("cold_store", [(31, 64, 38, 70)], "morgue", floor=F_ICE)
door(34, 71, ENG_DOOR, "cold_store")
shaft([(71, 59), (48, 59), (48, 67)], "shaft_lab_med")

# --- North: habitation. A spine up from the hub, a cross corridor, quarters, and the administrator at the top.
room("n_corr", [(79, 86, 81, 92)], "corr", fam="corr")
door(80, 93, "/obj/structure/machinery/door/airlock/almayer/generic/imprint_unpowered", "n_corr")
room("hab_corr", [(79, 94, 81, 127), (64, 110, 104, 112)], "hab", fam="hab")
room("bathroom", [(69, 94, 77, 100)], "hab", floor=F_FREEZER)
door(78, 97, GENERIC_DOOR, "bathroom")
room("mess", [(83, 94, 94, 101)], "hab", fam="hab")
door(82, 97, GENERIC_DOOR, "mess")
room("kitchen", [(96, 94, 101, 101)], "hab", floor=F_KITCHEN)
door(95, 98, GENERIC_DOOR, "kitchen")
room("family", [(64, 102, 76, 108)], "hab", floor=F_WOOD)
door(70, 109, GENERIC_DOOR, "family")
room("rec", [(83, 103, 95, 108)], "hab", floor=F_CARPET)
door(89, 109, GENERIC_DOOR, "rec")
room("hab_stores", [(97, 103, 104, 108)], "hab", floor=F_PLATE)
door(100, 109, GENERIC_DOOR, "hab_stores")
for i, x1 in enumerate((64, 71, 83, 90)):
    nm = f"quarters_{i + 1}"
    room(nm, [(x1, 114, x1 + 5, 119)], "hab", floor=F_FAKEWOOD, light="small")
    door(x1 + 2, 113, GENERIC_DOOR, nm)
room("hab_alcove", [(100, 114, 104, 118)], "safe", floor=F_ORANGE, light="warm")
door(102, 113, GENERIC_DOOR, "hab_alcove")
door(105, 116, MAINT_DOOR, "hab_alcove")
room("admin_office", [(72, 122, 77, 128)], "admin", floor=F_WOOD)
door(78, 125, CMD_DOOR, "admin_office")
room("admin_quarters", [(83, 121, 91, 129)], "admin", floor=F_CARPET)
door(82, 125, GENERIC_DOOR, "admin_quarters")
windows(73, 129, 76, 129, "admin_office")
windows(84, 130, 90, 130, "admin_quarters")
shaft([(106, 116), (108, 116), (108, 88)], "shaft_hab_comms")

# --- East: comms, behind the keypad door.
room("e_corr", [(90, 75, 98, 77)], "corr", fam="corr")
door(99, 76, "/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad/comms", "e_corr")
room("comms_corr", [(100, 75, 130, 77)], "comms", fam="comms")
room("broadcast", [(100, 79, 110, 86)], "comms", fam="comms")
door(105, 78, ENG_DOOR, "broadcast")
windows(102, 78, 103, 78, "broadcast")
door(108, 87, SHORTCUT, "broadcast", bolt_dir=2)            # bolted on the broadcast side
room("operator", [(112, 79, 117, 84)], "comms", floor=F_FAKEWOOD, light="small")
door(114, 78, GENERIC_DOOR, "operator")
room("transmitter", [(119, 79, 127, 87)], "comms", fam="comms", chamfer=2)
door(122, 78, ENG_DOOR, "transmitter")
room("server", [(100, 66, 110, 73)], "comms", floor=F_SQUARES)
door(105, 74, ENG_DOOR, "server")
room("comms_alcove", [(112, 69, 116, 73)], "safe", floor=F_ORANGE, light="warm")
door(114, 74, GENERIC_DOOR, "comms_alcove")
door(117, 71, SHORTCUT, "comms_alcove", bolt_dir=8)         # bolted on the alcove side
room("comms_store", [(120, 68, 125, 73)], "comms", floor=F_PLATE)
door(122, 74, GENERIC_DOOR, "comms_store")
door(131, 76, SHORTCUT, "comms_corr", bolt_dir=8)           # the antenna hatch onto the east cave, bolted inside

# --- South-east: engineering and mining.
door(105, 54, ENG_DOOR, "eng_link")
room("eng_corr", [(106, 53, 130, 55), (118, 30, 120, 52)], "eng", fam="eng")
room("generator", [(106, 57, 116, 64)], "eng", fam="eng")
door(111, 56, ENG_DOOR, "generator")
room("eng_alcove", [(122, 57, 126, 61)], "safe", floor=F_ORANGE, light="warm")
door(124, 56, GENERIC_DOOR, "eng_alcove")
door(124, 62, MAINT_DOOR, "eng_alcove")
shaft([(124, 63), (118, 63), (118, 71)], "shaft_eng_comms")
room("eng_stores", [(106, 44, 116, 51)], "eng", floor=F_PLATE)
door(117, 48, ENG_DOOR, "eng_stores")
room("mining_store", [(106, 33, 116, 41)], "eng", floor=F_PLATE)
door(117, 37, ENG_DOOR, "mining_store")
room("workshop", [(122, 45, 130, 51)], "eng", fam="eng")
door(121, 48, ENG_DOOR, "workshop")
room("core_lab", [(122, 35, 130, 42)], "eng", floor=F_STERILE)
door(121, 38, ENG_DOOR, "core_lab")
room("bore_head", [(106, 18, 130, 28)], "eng", floor=F_CPLATE, chamfer=3)
door(119, 29, ENG_DOOR, "bore_head")

# --- Building mass: undecided tiles inside a wing become wall, not rock.
footprint([(63, 27, 97, 52)], chamfer=3)                               # lab
footprint([(71, 52, 105, 65)])                                         # south links, security, lab alcove
footprint([(29, 63, 62, 95)], chamfer=3)                               # medical
footprint([(70, 66, 90, 86)], chamfer=6)                               # hub
footprint([(61, 74, 71, 78), (89, 74, 99, 78), (78, 84, 82, 93)])      # hub corridors
footprint([(62, 93, 106, 131)], chamfer=2)                             # habitation
footprint([(98, 64, 130, 89)], chamfer=2)                              # comms
footprint([(104, 16, 130, 65)], chamfer=3)                             # engineering

# --- Cave breaches. The west cave runs from the records office to the morgue cold store, bolted at the cold store;
# the east cave runs from the bore head to the comms antenna hatch, bolted inside comms.
door(63, 42, MAINT_DOOR, "records")
door(34, 63, SHORTCUT, "cold_store", bolt_dir=1)
door(131, 22, ENG_DOOR, "bore_head")

# --- Caves.
west_cave = worm([(62, 42), (55, 40), (47, 44), (40, 49), (36, 55), (34, 62)], width=(2, 4))
west_cave |= blob(47, 44, 7, 5) | blob(37, 53, 4, 4)
cave(roughen(west_cave), keep_clear=1)
east_cave = worm([(132, 22), (137, 29), (139, 41), (138, 54), (136, 66), (132, 76)], width=(2, 4))
east_cave |= blob(139, 35, 5, 6) | blob(138, 60, 4, 5)
cave(roughen(east_cave), keep_clear=1)

# --- The surface, seen through the administrator's windows only.
for x in range(68, 96):
    for y in range(130, 137):
        touches = any(kind[x + dx][y + dy] == "room" for dx in (-1, 0, 1) for dy in (-1, 0, 1))
        if kind[x][y] is None and not touches:
            kind[x][y] = "outside"
            turf[x][y] = F_SNOW
            area[x][y] = A["outside"]


# ===========================================================================
# THE DESCENT (Act 3). Reached only by the lift.
# ===========================================================================

room("landing", [(180, 20, 194, 32)], "descent", floor=F_CPLATE, chamfer=3)
door(187, 33, ENG_DOOR, "landing")
# The wrong station: the crew's memories of Kessler Deep, joined in the wrong order, plus rooms from no station at all.
# A habitation corridor (that loops) opens onto a copy of the hub, a copy of the cradle hall, and a childhood kitchen.
room("w_hab_corr", [(201, 64, 232, 66)], "descent", fam="hab")
door(200, 65, GENERIC_DOOR, "w_hab_corr")
room("w_hub", [(204, 50, 216, 62)], "descent", fam="hub", chamfer=4, light="small")
door(210, 63, GENERIC_DOOR, "w_hub")
room("w_cradles", [(218, 46, 232, 62)], "descent", fam="lab", chamfer=2, light="small")
door(217, 56, GENERIC_DOOR, "w_cradles")
door(225, 63, GENERIC_DOOR, "w_cradles")
room("w_kitchen", [(205, 68, 216, 79)], "memory", floor=F_WOOD, light="warm")
door(210, 67, GENERIC_DOOR, "w_kitchen")
windows(204, 72, 204, 74, "w_kitchen")      # a kitchen window onto solid rock
windows(207, 80, 208, 80, "w_kitchen")      # and one onto the schoolroom
room("w_ward", [(218, 69, 230, 80)], "descent", fam="med")
door(217, 74, MED_DOOR, "w_ward")
room("w_school", [(205, 81, 216, 89)], "memory", floor=F_CARPET, light="warm")
door(210, 80, GENERIC_DOOR, "w_school")
room("w_quarters", [(218, 82, 230, 89)], "descent", floor=F_FAKEWOOD, light="small")
door(226, 81, GENERIC_DOOR, "w_quarters")
door(217, 86, GENERIC_DOOR, "w_school")
room("w_chapel", [(222, 91, 234, 106)], "memory", floor=F_WOOD, chamfer=3, light="warm")
door(226, 90, GENERIC_DOOR, "w_chapel")
d_cave = worm([(187, 35), (190, 45), (184, 55), (192, 62), (199, 66)], width=(3, 5))
d_cave |= blob(186, 50, 8, 7)
cave(roughen(d_cave), a="descent", floor=F_ICE)
# The void: in from the schoolroom, winding north.
door(210, 90, MAINT_DOOR, "w_school")
# Two identical stubs of void. Stub A sits behind the door; stepping onto its far row moves you, unseen, to the same
# row of stub B, which has no door behind it. B winds on to the Hollow. There is no way back.
VOID_A = {(x, y) for x in range(209, 212) for y in range(91, 95)}
VOID_B = {(x, y) for x in range(195, 198) for y in range(91, 99)}
void_cells = VOID_A | VOID_B | worm([(196, 100), (199, 103), (205, 106), (210, 113), (213, 119), (212, 124)], width=(3, 3), jitter=0.5)
for (x, y) in void_cells:
    if kind[x][y] is None and inb(x, y):
        kind[x][y] = "void"
        turf[x][y] = F_VOID
        area[x][y] = A["void"]
# The Hollow: the ice cavern at the bottom of everything, with the cavity at its heart.
hollow = blob(206, 136, 22, 10, fill=0.7) | worm([(212, 125), (210, 130)], width=(3, 3))
hollow_cells = set()
for (x, y) in roughen(hollow, 1):
    if inb(x, y) and kind[x][y] is None and 3 <= y <= H - 3:
        kind[x][y] = "cave"
        turf[x][y] = F_ICE
        area[x][y] = A["hollow"]
        hollow_cells.add((x, y))
CAVITY = "/turf/closed/void/imprint_cavity"
CAVITY_C = (204, 135)
cavity_cells = {(x, y) for (x, y) in hollow_cells if (x - CAVITY_C[0]) ** 2 / 9 + (y - CAVITY_C[1]) ** 2 / 4 <= 1}
for (x, y) in cavity_cells:
    kind[x][y] = "cavity"
    turf[x][y] = CAVITY
    area[x][y] = A["hollow"]

# ===========================================================================
# Walls
# ===========================================================================

STATION = ("room", "door", "window")
for x in range(1, W + 1):
    for y in range(1, H + 1):
        if kind[x][y] == "fill":
            kind[x][y] = "wall"
            continue
        if kind[x][y] is not None:
            continue
        near_station = near_void = False
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if not inb(x + dx, y + dy):
                    continue
                k = kind[x + dx][y + dy]
                if k in STATION:
                    near_station = True
                if k == "void":
                    near_void = True
        if near_void:
            kind[x][y] = "voidwall"
            turf[x][y] = VOIDWALL
            area[x][y] = A["void"]
        elif near_station:
            kind[x][y] = "wall"
for x in range(1, W + 1):
    for y in range(1, H + 1):
        if kind[x][y] == "wall":
            exterior = any(inb(x + dx, y + dy) and kind[x + dx][y + dy] in (None, "cave", "outside")
                           for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            turf[x][y] = RWALL if exterior else WALL
        elif kind[x][y] is None:
            kind[x][y] = "rock"
            turf[x][y] = ROCK


def is_wallish(x, y):
    return kind[x][y] in ("wall", "rock", "voidwall", "door", "window", None)


# ===========================================================================

# Airlocks between walls on their east and west sides face north, as in the stock maps.
for x in range(1, W + 1):
    for y in range(1, H + 1):
        if kind[x][y] != "door":
            continue
        if kind[x - 1][y] in ("wall", "rock", "voidwall", "window") and kind[x + 1][y] in ("wall", "rock", "voidwall", "window"):
            objs[x][y] = [(p, dict(v, dir=1)) if "door/airlock" in p else (p, v) for p, v in objs[x][y]]

# ===========================================================================
# Edge-banded floors
# ===========================================================================

def same_band(x, y, r):
    o = owner[x][y]
    if kind[x][y] != "room" or not o:
        return False
    return o is r or (o.fam and o.fam == r.fam)


for r in list(rooms.values()):
    if not r.fam:
        continue
    edge, corner, centre = FAM[r.fam]
    for (x, y) in r.tiles:
        if turf[x][y] == F_GRID:
            continue
        n = not same_band(x, y + 1, r)
        s = not same_band(x, y - 1, r)
        e = not same_band(x + 1, y, r)
        w = not same_band(x - 1, y, r)
        if n and e:
            t = edge + "/northeast"
        elif n and w:
            t = edge + "/northwest"
        elif s and e:
            t = edge + "/southeast"
        elif s and w:
            t = edge + "/southwest"
        elif n:
            t = edge + "/north"
        elif s:
            t = edge
        elif e:
            t = edge + "/east"
        elif w:
            t = edge + "/west"
        else:
            ne = not same_band(x + 1, y + 1, r)
            nw = not same_band(x - 1, y + 1, r)
            se = not same_band(x + 1, y - 1, r)
            sw = not same_band(x - 1, y - 1, r)
            if ne:
                t = corner + "/east"
            elif nw:
                t = corner + "/north"
            elif se:
                t = corner
            elif sw:
                t = corner + "/west"
            else:
                t = centre
        turf[x][y] = t

# ===========================================================================
# Helpers for dressing
# ===========================================================================

DENSE_HINTS = ("door/", "window", "machinery/vending", "imprint_cradle", "resonance", "comms_array", "/morgue", "closet",
               "surface/", "bookcase", "filingcabinet", "/bed", "largecrate", "fueltank", "watertank", "optable", "sink",
               "computer", "server_equipment", "reagent_dispensers", "microwave", "ore_box", "toilet", "shower",
               "iv_drip", "imprint_lift", "fuse_panel", "imprint_recorder", "broadcaster", "cryo", "machinery/",
               "prop/", "pipes/vents", "landmark/start", "imprint_breaker", "disposal", "pottedplant")


def free(x, y):
    if kind[x][y] not in ("room", "cave"):
        return False
    return not any(any(h in p for h in DENSE_HINTS) and "machinery/light" not in p for p, _ in objs[x][y])


def by_door(x, y):
    return any(kind[x + dx][y + dy] == "door" for dx in (-1, 0, 1) for dy in (-1, 0, 1))


def wall_side(r, side):
    """Tiles of room r whose neighbour on side (n/s/e/w) is solid wall (not a door or window)."""
    d = {"n": (0, 1), "s": (0, -1), "e": (1, 0), "w": (-1, 0)}[side]
    out = [(x, y) for (x, y) in r.tiles if kind[x + d[0]][y + d[1]] in ("wall", "rock")]
    return sorted(out, key=lambda t: (t[1], t[0]) if side in "ew" else (t[0], t[1]))


def along(r, side, paths, step=1, offset=0, limit=None, **v):
    """Lines a wall with furniture, cycling through paths, never in front of a door."""
    placed = 0
    for i, (x, y) in enumerate(wall_side(r, side)):
        if (i - offset) % step or i < offset:
            continue
        if not free(x, y) or by_door(x, y):
            continue
        p = paths[placed % len(paths)]
        if p:
            put(x, y, p, **v)
        placed += 1
        if limit and placed >= limit:
            break


def place(x, y, path, **v):
    if free(x, y) and not by_door(x, y):
        put(x, y, path, **v)
        return True
    warnings.append(f"could not place {path} at {x},{y}")
    return False


def anywhere(r, path, n=1, **v):
    tiles = sorted(r.tiles)
    rng.shuffle(tiles)
    done = 0
    for (x, y) in tiles:
        if done >= n:
            break
        if free(x, y) and not by_door(x, y) and not any("door" in p for p, _ in objs[x][y]):
            put(x, y, path, **v)
            done += 1


def scatter(r, path, chance, **v):
    for (x, y) in sorted(r.tiles):
        if free(x, y) and rng.random() < chance:
            put(x, y, path, **v)


def item(x, y, path, **v):
    put(x, y, path, **v)


DIRS = {"n": 1, "s": 2, "e": 4, "w": 8}

# ===========================================================================
# Lights: wall lights are added until every floor tile is within reach of one, so no room has a dark middle.
# ===========================================================================

LIGHT = {"tube": "/obj/structure/machinery/light/imprint", "small": "/obj/structure/machinery/light/small",
         "red": "/obj/structure/machinery/light/small/red", "warm": "/obj/structure/machinery/light/small/imprint_warm"}
LIGHT_REACH = {"tube": 5.5, "small": 3.8, "red": 4.2, "warm": 3.8}
SIDES = (("n", (0, 1)), ("s", (0, -1)), ("e", (1, 0)), ("w", (-1, 0)))


def light_room(r, kind_l):
    reach2 = LIGHT_REACH[kind_l] ** 2
    uncovered = set(r.tiles)
    cands = []
    for (x, y) in sorted(r.tiles):
        if by_door(x, y):
            continue
        for side, (dx, dy) in SIDES:
            if kind[x + dx][y + dy] in ("wall", "rock", "voidwall"):
                cands.append((x, y, side))
                break
    placed = []
    while uncovered and cands:
        def gain(c):
            return sum(1 for (tx, ty) in uncovered if (tx - c[0]) ** 2 + (ty - c[1]) ** 2 <= reach2)
        best = max(cands, key=gain)
        if gain(best) == 0:
            break
        x, y, side = best
        put(x, y, LIGHT[kind_l], dir=DIRS[side])
        placed.append((x, y))
        uncovered = {(tx, ty) for (tx, ty) in uncovered if (tx - x) ** 2 + (ty - y) ** 2 > reach2}
        cands = [c for c in cands if abs(c[0] - x) + abs(c[1] - y) > 2]
    if uncovered and len(r.tiles) > 4 and r.a not in ("descent", "memory"):
        warnings.append(f"room {r.name}: {len(uncovered)} tiles beyond light reach")


for r in rooms.values():
    if r.a == "maint":
        continue
    kind_l = r.light
    if r.a == "corr" or r.name.endswith("_corr") or r.name in ("eng_link",):
        kind_l = "red"
    light_room(r, kind_l)


# ===========================================================================
# Dressing, room by room. Everything is placed by hand for what the room was for.
# ===========================================================================
R = rooms
TABLE = "/obj/structure/surface/table/reinforced/prison"
WTABLE = "/obj/structure/surface/table/woodentable"
RACK = "/obj/structure/surface/rack"
CHAIR = "/obj/structure/bed/chair"
OCHAIR = "/obj/structure/bed/chair/office/light"
DCHAIR = "/obj/structure/bed/chair/office/dark"
LOCKER = "/obj/structure/closet/imprint/personal"
CABINET = "/obj/structure/filingcabinet"
SERVER = "/obj/structure/prop/server_equipment/yutani_server"
SENSOR = "/obj/structure/prop/almayer/computers/sensor_computer1"
LAPTOP = "/obj/structure/prop/server_equipment/laptop/on"
PLANT = "/obj/structure/flora/pottedplant"
RADIATOR = "/obj/structure/machinery/space_heater/radiator/red"
BED = "/obj/structure/bed"
ROLLER = "/obj/structure/bed/roller"
IV = "/obj/structure/machinery/iv_drip"
BOOKCASE = "/obj/structure/bookcase"
EMAILS = "/obj/structure/machinery/computer/emails"
LAMP = "/obj/item/device/flashlight/lamp"
P = "/obj/item/paper/imprint/"
CORPSE = "/obj/effect/landmark/imprint_crew_corpse"
BATCH = "/obj/effect/landmark/imprint_batch_corpse"
JOE = "/obj/effect/landmark/imprint_joe"
PAST = "/obj/effect/landmark/imprint_past"
MEMORY = "/obj/effect/imprint_memory_trigger"
BLOOD = "/obj/effect/decal/cleanable/blood"
SPLAT = "/obj/effect/decal/cleanable/blood/splatter"
DRIP = "/obj/effect/decal/cleanable/blood/drip"
OIL = "/obj/effect/decal/cleanable/blood/oil"
STREAK = "/obj/effect/decal/cleanable/blood/oil/streak"
STRIPES = "/obj/effect/decal/warning_stripes"
FLARE = "/obj/item/device/flashlight/flare"
PAPER = "/obj/item/paper"


def row(x1, x2, y, path, step=1, **v):
    for x in range(x1, x2 + 1, step):
        place(x, y, path, **v)


def col(x, y1, y2, path, step=1, **v):
    for y in range(y1, y2 + 1, step):
        place(x, y, path, **v)


def desk(x, y, path=TABLE, items=()):
    """A table with things on it."""
    if place(x, y, path):
        for it in items:
            if isinstance(it, tuple):
                item(x, y, it[0], **it[1])
            else:
                item(x, y, it)


def corpse(x, y, preset, name, job, note, d=2):
    put(x, y, CORPSE, equip_path="/datum/equipment_preset/corpse/" + preset, corpse_name=name, corpse_job=job,
        death_note=note, dir=d)


# --- Hub: benches facing the lift, vending against the walls, the fuse panel by the lift lever.
place(72, 78, "/obj/structure/machinery/vending/snack")
place(72, 74, "/obj/structure/machinery/vending/cola")
place(88, 78, "/obj/structure/machinery/vending/coffee")
place(88, 74, "/obj/structure/machinery/vending/cigarette")
for (x, y) in ((76, 69), (84, 69), (76, 83), (84, 83)):
    place(x, y, PLANT)
col(76, 75, 77, CHAIR, dir=4)
col(84, 75, 77, CHAIR, dir=8)
put(80, 79, "/obj/structure/machinery/imprint_lift_console")
place(82, 79, "/obj/structure/machinery/imprint_fuse_panel")
desk(83, 80, TABLE, [P + "lockdown_fuse_order"])
for x in range(78, 83):
    put(x, 73, STRIPES, dir=1)
put(77, 70, JOE)
put(86, 73, BATCH)
put(87, 75, DRIP)
put(86, 76, DRIP)

# --- South corridor and security post.
put(80, 61, JOE)
sec = R["security"]
desk(86, 63, TABLE, ["/obj/item/paper/imprint_lockdown_card"])
desk(87, 63, TABLE, [P + "incident_report"])
place(88, 63, TABLE)
put(88, 63, "/obj/structure/machinery/computer/cameras")
place(87, 62, OCHAIR, dir=1)
place(83, 63, CABINET)
place(84, 63, CABINET)
place(90, 63, LOCKER)
item(90, 63, "/obj/item/ammo_magazine/revolver/small")
desk(90, 57, RACK, ["/obj/item/weapon/gun/shotgun/pump/unloaded", ("/obj/item/ammo_magazine/handful/shotgun/buckshot", {"current_rounds": 4})])
place(83, 57, CHAIR, dir=1)
corpse(85, 59, "guard", "Ilse Marsh", "Security Deputy",
       "Shot once in the back, from very close. Their holster is empty, and their hand is still reaching for it.", d=4)
put(85, 58, SPLAT)
put(86, 60, MEMORY, memory_id="security_office", role="security")
put(88, 60, PAST, role="security", dir=1)

# --- Safe alcoves: a shared locker, a log terminal, a bunk and two chairs, a warm lamp. Signs outside.


def furnish_alcove(nm, flare_spot):
    r = R[nm]
    x1, y1, x2, y2 = r.bbox
    spots = [(x1, y2), (x2, y2), (x1, y1), (x2, y1), (x1 + 1, y2), (x2 - 1, y2), (x1 + 1, y1), (x2 - 1, y1)]
    spots = [t for t in spots if free(*t) and not by_door(*t)]
    for p, v in (("/obj/structure/closet/imprint_shared", {}), ("/obj/structure/machinery/imprint_recorder", {}),
                 (BED, {}), (CHAIR, {"dir": 1}), (CHAIR, {"dir": 1})):
        if spots:
            t = spots.pop(0)
            put(t[0], t[1], p, **v)
    item(flare_spot[0], flare_spot[1], FLARE)
    for (x, y) in r.tiles:
        if rng.random() < 0.3:
            put(x, y, "/obj/effect/decal/cleanable/dirt")
    for (x, y) in {(x + dx, y + dy) for (x, y) in r.tiles for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))}:
        if kind[x][y] == "door":
            put(x, y, "/obj/structure/imprint_safe_threshold")


for nm, spot in (("lab_alcove", (75, 59)), ("med_alcove", (48, 71)), ("hab_alcove", (102, 116)),
                 ("comms_alcove", (114, 71)), ("eng_alcove", (124, 59))):
    furnish_alcove(nm, spot)

# --- Cradle hall: seven cradles in a horseshoe open to the south. A cable runs from each one into a spine down the
# middle of the hall, and the spine runs under the sealed array door.
cradles = [(74, 39), (74, 42), (76, 44), (86, 39), (86, 42), (84, 44)]
for (x, y) in cradles:
    put(x, y, "/obj/structure/imprint_cradle")
    put(x, y, "/obj/effect/landmark/start/imprint")
put(80, 44, "/obj/structure/imprint_cradle/reserve")
put(80, 44, "/obj/effect/landmark/start/imprint")
cable_bits = {}


def cable_run(points):
    """Lays cable along an orthogonal polyline, joining onto any cable already there."""
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        dx, dy = (bx > ax) - (bx < ax), (by > ay) - (by < ay)
        x, y = ax, ay
        while (x, y) != (bx, by):
            nx, ny = x + dx, y + dy
            out_bit = {(0, 1): 1, (0, -1): 2, (1, 0): 4, (-1, 0): 8}[(dx, dy)]
            in_bit = {1: 2, 2: 1, 4: 8, 8: 4}[out_bit]
            cable_bits[(x, y)] = cable_bits.get((x, y), 0) | out_bit
            cable_bits[(nx, ny)] = cable_bits.get((nx, ny), 0) | in_bit
            x, y = nx, ny


for (x, y) in cradles:
    cable_run([(x, y), (80, y)])
cable_run([(80, 44), (80, 31)])
for (x, y), bits in sorted(cable_bits.items()):
    put(x, y, "/obj/effect/decal/imprint_cable", icon_state=f"cable_{bits}")
for (x, y) in ((75, 38), (85, 41), (79, 45)):
    put(x, y, OIL)
place(75, 46, SENSOR)
place(85, 46, SENSOR)
place(72, 43, "/obj/structure/machinery/imprint_breaker/lab")
desk(77, 37, TABLE, ["/obj/item/clipboard", "/obj/item/tool/crowbar"])
place(83, 37, IV)
put(83, 38, BATCH)
put(80, 43, MEMORY, memory_id="anyone_cradle")
for x in range(78, 83):
    put(x, 51, STRIPES, dir=1)

# --- Observation booth: a desk under the windows' far wall, the camera console on it, chairs facing the hall.
for y in (40, 41, 42, 43):
    place(95, y, TABLE)
put(95, 41, "/obj/structure/machinery/computer/cameras")
put(95, 40, "/obj/effect/landmark/imprint_spare_keycard")
item(95, 42, P + "print_log")
item(95, 43, LAMP)
place(94, 41, OCHAIR, dir=4)
place(94, 43, OCHAIR, dir=4)
place(90, 39, CHAIR, dir=8)
place(90, 43, CHAIR, dir=8)
place(95, 45, CABINET)
place(90, 45, PLANT)
item(92, 44, "/obj/item/device/flashlight")

# --- Records office: filing along the back wall, a clerk's desk, the bookcases.
row(65, 68, 45, CABINET)
col(64, 38, 39, BOOKCASE)
desk(68, 41, WTABLE, [P + "coherence_guidance", LAMP])
desk(69, 41, WTABLE)
place(68, 40, OCHAIR, dir=1)
corpse(66, 40, "whitecollar", "Tomas Varga", "Records Clerk",
       "Slumped against the filing. The tips of their fingers are worn raw, as if they wrote for days without stopping.", d=8)
put(66, 41, SPLAT)

# --- Scanning: where the monthly scans were taken.
place(70, 33, "/obj/structure/machinery/medical_pod/bodyscanner")
place(72, 33, "/obj/structure/machinery/body_scanconsole")
place(73, 30, "/obj/structure/machinery/optable")
desk(75, 32, TABLE, ["/obj/item/stack/cable_coil", P + "maintenance_log"])
place(69, 29, CABINET)

# --- Array chamber: the array on a marked plate, the cable spine running into its base, monitoring racks to the sides.
for x in range(79, 82):
    for y in range(30, 33):
        turf[x][y] = F_MARKED
put(80, 31, "/obj/structure/imprint_resonance_array")
col(77, 29, 32, SERVER)
col(83, 29, 32, SERVER)
place(78, 28, SENSOR)
place(82, 28, SENSOR)
for x in range(79, 82):
    put(x, 34, STRIPES, dir=1)
put(78, 33, OIL)

# --- Print store: the scan archive, row upon row, kept cold.
row(86, 89, 33, SERVER)
row(86, 89, 31, SERVER)
col(91, 30, 33, RACK)
item(91, 31, "/obj/item/stack/cable_coil")
put(90, 29, BATCH)

# --- Medical corridor.
put(58, 75, ROLLER)
for (x, y) in ((44, 76), (41, 76), (38, 75)):
    put(x, y, DRIP)
place(59, 77, "/obj/structure/machinery/imprint_breaker/medical")

# --- Triage: a reception desk, a row of waiting chairs.
desk(53, 82, TABLE, [P + "triage_note"])
desk(54, 82, TABLE, ["/obj/item/imprint_stabiliser"])
place(55, 82, TABLE)
put(55, 82, EMAILS)
place(54, 83, OCHAIR, dir=2)
col(59, 80, 82, CHAIR, dir=8)
place(52, 84, PLANT)
place(59, 84, CABINET)

# --- Infirmary: beds along both walls, a cart in the middle, the nurse who stayed.
for (x, y) in ((41, 86), (48, 86), (50, 86)):
    place(x, y, ROLLER)
for (x, y) in ((41, 79), (43, 79), (50, 79)):
    place(x, y, ROLLER)
for (x, y) in ((42, 86), (49, 85), (42, 80)):
    place(x, y, IV)
desk(45, 82, TABLE, ["/obj/item/storage/firstaid/regular"])
place(46, 82, TABLE)
corpse(43, 83, "doctor", "Ada Okafor", "Nurse",
       "Their eyes are open. So is their mouth, as if they died partway through a note.", d=4)
put(44, 83, "/obj/effect/decal/cleanable/vomit")
put(49, 82, BATCH)
put(45, 84, MEMORY, memory_id="medic_infirmary", role="medic")
put(47, 84, PAST, role="medic", dir=2)

# --- Print bay: the B-06 cradles.
put(42, 92, "/obj/structure/imprint_cradle/print_bay")
put(46, 92, "/obj/structure/imprint_cradle/print_bay")
col(40, 89, 90, SERVER)
place(48, 92, SENSOR)
put(44, 89, JOE)
put(44, 91, STREAK)

# --- Quarantine: one bed, one chair facing the wall, the notice on the floor by the door.
place(53, 92, BED)
place(57, 88, CHAIR, dir=4)
put(54, 91, SPLAT)
item(55, 86, P + "quarantine_notice")

# --- Surgery: the table, the trays, the flamer that nobody wants to use.
place(55, 70, "/obj/structure/machinery/optable")
place(56, 70, IV)
put(55, 69, BLOOD)
desk(52, 72, TABLE, ["/obj/item/weapon/gun/flamer/unloaded", "/obj/item/ammo_magazine/flamer_tank"])
desk(52, 71, TABLE, ["/obj/item/tool/wrench"])
desk(52, 70, TABLE, ["/obj/item/imprint_repair_kit", P + "burn_note"])
place(58, 73, "/obj/structure/sink", dir=4)

# --- Pharmacy: almost bare shelves.
place(40, 72, "/obj/structure/closet/imprint/medical")
item(40, 72, "/obj/item/imprint_stabiliser")
item(40, 72, "/obj/item/storage/firstaid/regular")
place(40, 70, "/obj/structure/closet/imprint/medical")
place(40, 68, "/obj/structure/closet/imprint/medical")
item(40, 68, "/obj/item/stack/cable_coil")
desk(44, 68, RACK, ["/obj/item/tool/weldingtool"])

# --- Morgue: the trays along the west wall, an autopsy table, the examiner's desk, the intercom still talking.
for y in (73, 75, 77, 79):
    place(31, y, "/obj/structure/morgue", dir=4)
place(35, 76, "/obj/structure/machinery/optable")
desk(35, 79, TABLE, ["/obj/item/storage/box/bodybags"])
desk(37, 73, WTABLE, [P + "morgue_tags", LAMP])
place(37, 74, CHAIR, dir=2)
put(38, 79, "/obj/structure/imprint_broadcaster/morgue_intercom")
place(34, 73, "/obj/structure/closet/bodybag")
for (x, y) in ((38, 76), (37, 76), (36, 75), (35, 74), (34, 73), (34, 72)):
    put(x, y, DRIP)

# --- Cold store: the two shot crew on gurneys; the fuse behind the tags.
for x in (33, 36):
    place(x, 67, ROLLER)
    put(x, 67, "/obj/effect/landmark/imprint_original_body")
desk(38, 65, RACK, [("/obj/item/imprint_fuse", {"desc": "A heavy ceramic cartridge fuse stencilled BORE LIFT - MAIN, tucked behind a bundle of toe tags."})])
item(31, 64, "/obj/item/ammo_magazine/revolver/small")

# --- Habitation corridor: a dead worker in the lab-medical shaft, a screwdriver by the stores.
corpse(55, 59, "bluecollar", "Ben Ashe", "Maintenance Crawler",
       "Curled up in the shaft with both hands pressed over their ears. Their knuckles are white even now.", d=8)
item(103, 111, "/obj/item/tool/screwdriver")

# --- Bathroom: stalls on one wall, sinks on another, showers on a third.
for y in (95, 97, 99):
    place(69, y, "/obj/structure/toilet", dir=4)
for x in (71, 73, 75):
    place(x, 100, "/obj/structure/sink", dir=1)
for x in (72, 74, 76):
    place(x, 94, "/obj/structure/machinery/shower", dir=1)
put(73, 97, SPLAT)

# --- Mess: tables for two in rows, vending against the back wall.
for (x, y) in ((85, 99), (89, 99), (85, 96), (89, 96)):
    if place(x, y, TABLE) and place(x + 1, y, TABLE):
        for cx in (x, x + 1):
            place(cx, y + 1, CHAIR, dir=2)
            if rng.random() < 0.7:
                place(cx, y - 1, CHAIR, dir=1)
        item(x, y, "/obj/item/trash/plate")
place(84, 101, "/obj/structure/machinery/vending/coffee")
place(92, 101, "/obj/structure/machinery/vending/cola")
place(93, 101, "/obj/structure/machinery/vending/snack")
put(88, 94, JOE)

# --- Kitchen: counters along the east wall, the cold store door, a knife left out.
col(101, 95, 100, TABLE)
item(101, 99, "/obj/item/tool/kitchen/knife")
put(101, 96, "/obj/structure/machinery/microwave")
place(96, 101, "/obj/structure/machinery/vending/dinnerware")
place(98, 101, "/obj/structure/sink", dir=1)
place(96, 94, "/obj/structure/kitchenspike")
put(98, 97, DRIP)

# --- Family suite: a double bed, a child's bed, a table for three, the drawings.
place(64, 108, BED)
item(64, 108, "/obj/item/bedsheet")
place(65, 108, BED)
item(65, 108, "/obj/item/bedsheet")
place(76, 108, BED)
item(76, 108, "/obj/item/bedsheet/blue")
place(67, 108, "/obj/structure/closet/imprint/cabinet")
desk(70, 104, WTABLE, [("/obj/item/paper", {"name": "drawing", "info": "A crayon drawing: a house, a sun, and under the ground a big black circle with a smile. Labelled: THE HUM IS MY FRIEND."})])
desk(71, 104, WTABLE, [P + "family_letter", "/obj/item/toy/crayon/red"])
place(70, 103, "/obj/structure/bed/chair/wood/normal", dir=1)
place(71, 103, "/obj/structure/bed/chair/wood/normal", dir=1)
place(72, 104, "/obj/structure/bed/chair/wood/normal", dir=8)
item(75, 105, "/obj/item/toy/plush/farwa")
item(74, 102, ("/obj/item/paper"), name="drawing", info="Seven stick figures holding hands. Every one of them is coloured in white.")
item(64, 102, "/obj/item/photo", name="photo", desc="A family of three in front of the atrium's potted plant. Someone has scratched out the faces of the two adults.")

# --- Rec room: bookcases, card tables.
for x in (84, 86, 92, 94):
    place(x, 108, BOOKCASE)
for x in (86, 92):
    if place(x, 105, WTABLE):
        place(x - 1, 105, CHAIR, dir=4)
        place(x + 1, 105, CHAIR, dir=8)
item(86, 105, "/obj/item/toy/deck")
place(95, 103, PLANT)
place(83, 103, PLANT)

# --- Habitation stores: racks, a fire axe, the quartermaster's count.
for x in (98, 102, 104):
    place(x, 108, RACK)
item(98, 108, "/obj/item/weapon/twohanded/fireaxe")
item(104, 108, "/obj/item/stack/cable_coil")
item(102, 108, ("/obj/item/ammo_magazine/handful/shotgun/buckshot"), current_rounds=2)
place(104, 103, "/obj/structure/closet/crate/imprint_flares")
place(104, 104, "/obj/structure/closet/crate/imprint_junk")
place(97, 103, "/obj/structure/closet/crate/imprint_junk")
put(100, 105, MEMORY, memory_id="quartermaster_stores", role="quartermaster")
put(102, 105, PAST, role="quartermaster", dir=1)

# --- Quarters: a bunk, a locker, a desk with a lamp, a radiator.
for i, x1 in enumerate((64, 71, 83, 90)):
    place(x1, 119, BED)
    item(x1, 119, "/obj/item/bedsheet")
    place(x1 + 5, 119, LOCKER)
    desk(x1 + 5, 116, WTABLE, [LAMP])
    place(x1 + 4, 116, CHAIR, dir=4)
    place(x1 + 5, 114, RADIATOR)
item(76, 119, "/obj/item/ammo_magazine/revolver/small")
put(72, 116, BATCH)
put(84, 116, PAST, role="geologist", dir=2)
put(91, 116, PAST, role="tech", dir=2)

# --- Administrator's office: the desk facing the door, the filing, the window onto the storm.
desk(74, 126, WTABLE, [P + "drilling_order", "/obj/item/device/flashlight/lamp/green"])
place(75, 126, WTABLE)
place(74, 127, OCHAIR, dir=2)
col(72, 122, 124, CABINET)
place(72, 128, BOOKCASE)
place(77, 128, EMAILS)
place(77, 122, PLANT)

# --- Administrator's quarters: the bed, the desk with the tape deck, the fuse, the blood.
place(90, 129, BED)
item(90, 129, "/obj/item/bedsheet/captain")
place(91, 129, BED)
desk(86, 129, WTABLE, ["/obj/item/imprint_fuse", "/obj/item/storage/photo_album"])
place(87, 129, WTABLE)
put(87, 129, "/obj/structure/imprint_broadcaster/habitation_tape")
desk(88, 129, WTABLE, [P + "admin_note"])
place(86, 128, CHAIR, dir=1)
place(91, 122, RADIATOR)
place(91, 125, BOOKCASE)
put(86, 124, SPLAT)
for (x, y) in ((85, 125), (84, 124), (86, 123)):
    put(x, y, "/obj/effect/decal/ammo_casing")
put(87, 125, MEMORY, memory_id="admin_quarters", role="administrator")
put(89, 126, PAST, role="administrator", dir=8)

# --- Comms corridor.
place(103, 75, "/obj/structure/machinery/imprint_breaker/comms")

# --- Broadcast room: the desk with the reel recorder and the fuse; the racks of receivers.
desk(104, 85, TABLE, ["/obj/item/imprint_fuse"])
place(105, 85, TABLE)
put(105, 85, "/obj/structure/imprint_broadcaster/comms_desk")
place(106, 85, TABLE)
put(106, 85, "/obj/structure/machinery/computer/communications")
place(105, 84, OCHAIR, dir=1)
col(100, 80, 84, SERVER)
col(110, 80, 83, SENSOR)
desk(109, 80, TABLE, ["/obj/item/device/radio/imprint"])
put(102, 82, BATCH)
put(105, 82, MEMORY, memory_id="comms_desk", role="comms")
put(107, 83, PAST, role="comms", dir=1)

# --- Operator's quarters: the bunk they slept in by the end, the notes.
place(112, 84, BED)
item(112, 84, "/obj/item/bedsheet")
place(117, 84, LOCKER)
item(117, 84, "/obj/item/weapon/gun/shotgun/pump/unloaded")
desk(116, 80, WTABLE, [P + "operator_notes", LAMP])
place(115, 80, CHAIR, dir=4)
place(112, 80, RADIATOR)
put(114, 81, BLOOD)

# --- Transmitter room: the long-range array, its checklist, the racks.
put(123, 86, "/obj/structure/machinery/imprint_comms_array")
desk(121, 86, TABLE)
place(123, 85, CHAIR, dir=1)
col(127, 81, 85, SERVER)
col(119, 82, 84, SERVER)

# --- Server room: two aisles of racks, a welder someone left behind.
for y in (72, 69):
    row(101, 104, y, SERVER)
    row(106, 109, y, SERVER)
put(105, 70, JOE)
item(100, 67, "/obj/item/tool/weldingtool")
item(110, 67, "/obj/item/stack/cable_coil")

# --- Comms storage.
place(120, 73, RACK)
item(120, 73, "/obj/item/tool/crowbar")
place(125, 73, RACK)
place(120, 68, "/obj/structure/closet/crate/imprint_junk")
place(121, 68, "/obj/structure/closet/crate/imprint_junk")
place(125, 68, "/obj/structure/closet/imprint/emergency")

# --- Generator room: transformers, the breakers and their labels, the one fuel tank on the station.
for x in (108, 110, 112, 114):
    place(x, 61, "/obj/structure/prop/power_transformer")
place(108, 64, "/obj/structure/machinery/imprint_breaker/habitation")
place(110, 64, "/obj/structure/machinery/imprint_breaker/engineering")
desk(112, 64, TABLE, [P + "breaker_labels"])
place(116, 58, "/obj/structure/reagent_dispensers/fueltank")
place(116, 60, "/obj/structure/reagent_dispensers/watertank")
put(111, 59, OIL)
put(113, 58, STREAK)

# --- Engineering stores: racks, empty tool closets, a little of everything.
for x in (107, 109, 111, 113):
    place(x, 51, RACK)
item(107, 51, "/obj/item/stack/cable_coil")
item(109, 51, "/obj/item/tool/weldingtool")
item(111, 51, "/obj/item/ammo_magazine/revolver/small")
place(106, 50, "/obj/structure/closet/imprint/tool")
place(106, 48, "/obj/structure/closet/imprint/tool")
place(106, 45, "/obj/structure/closet/crate/imprint_flares")
place(108, 44, "/obj/structure/closet/crate/imprint_junk")
place(109, 44, "/obj/structure/closet/crate/imprint_junk")
put(112, 47, JOE)

# --- Mining store: picks, hardhats, ore boxes.
for x in (107, 109, 111):
    place(x, 41, RACK)
item(107, 41, "/obj/item/tool/pickaxe")
item(109, 41, "/obj/item/clothing/head/hardhat")
item(111, 41, "/obj/item/tool/shovel")
for x in (107, 110, 113):
    place(x, 33, "/obj/structure/ore_box")
place(116, 34, "/obj/structure/closet/imprint/emergency")

# --- Workshop: workbenches along the back wall.
for x in range(123, 128):
    place(x, 51, TABLE)
item(123, 51, "/obj/item/tool/wrench")
item(124, 51, "/obj/item/tool/screwdriver")
item(125, 51, "/obj/item/tool/wirecutters")
item(126, 51, "/obj/item/stack/cable_coil")
place(130, 51, "/obj/structure/closet/imprint/tool")
place(130, 46, RACK)
item(130, 46, "/obj/item/imprint_door_spreader")
corpse(126, 47, "bluecollar", "Mateo Ruiz", "Rigger",
       "Their ears are stuffed with cotton wool. There is dried blood under it.", d=2)
put(127, 47, BLOOD)

# --- Core lab: the bench of samples, the log.
for y in range(36, 42):
    place(130, y, TABLE)
item(130, 36, "/obj/item/imprint_core_sample")
item(130, 37, P + "core_log")
put(130, 39, EMAILS)
place(129, 37, OCHAIR, dir=4)
place(122, 42, CABINET)
place(123, 42, CABINET)
put(126, 39, MEMORY, memory_id="geologist_bore", role="geologist")

# --- Bore head: the drill over the shaft, cables across the floor, the ore boxes.
for x in range(116, 123):
    for y in range(21, 25):
        turf[x][y] = F_MARKED
place(118, 22, "/obj/structure/prop/dam/drill")
for x in range(110, 128, 4):
    put(x, 26, "/obj/structure/prop/ice_colony/ground_wire")
place(108, 20, "/obj/structure/ore_box")
place(128, 26, "/obj/structure/ore_box")
item(112, 19, "/obj/item/tool/pickaxe")
for x in range(116, 123):
    put(x, 25, STRIPES, dir=1)
put(127, 20, BATCH)

# --- Shafts: the tech's memory where the tapping started.
put(121, 63, MEMORY, memory_id="tech_shaft", role="tech")

# --- Caves: lightsticks, drips, the earlier batches who wandered off, a lost worker's light.


def dress_cave(a):
    for x in range(1, W + 1):
        for y in range(1, H + 1):
            if kind[x][y] == "cave" and area[x][y] == A[a] and not objs[x][y]:
                r_ = rng.random()
                if r_ < 0.015:
                    put(x, y, "/obj/item/lightstick/red/planted" if a == "caves" else "/obj/item/lightstick/planted")
                elif r_ < 0.03:
                    put(x, y, DRIP)


def cave_spot(near, a="caves"):
    cells = [(x, y) for x in range(near[0] - 6, near[0] + 7) for y in range(near[1] - 6, near[1] + 7)
             if inb(x, y) and kind[x][y] == "cave" and area[x][y] == A[a] and not objs[x][y]]
    cells.sort(key=lambda t: (t[0] - near[0]) ** 2 + (t[1] - near[1]) ** 2)
    return cells[0] if cells else None


dress_cave("caves")
for near, path in (((47, 44), BATCH), ((38, 53), "/obj/item/device/flashlight"), ((139, 35), BATCH),
                   ((138, 58), JOE), ((44, 45), "/obj/item/ammo_magazine/revolver/small")):
    spot = cave_spot(near)
    if spot:
        put(spot[0], spot[1], path)
    else:
        warnings.append(f"no cave floor near {near} for {path}")


# --- Descent
ld = R["landing"]
# The lift car, at the bottom of its cable, its lever locked.
for x in range(185, 190):
    for y in range(24, 29):
        turf[x][y] = F_GRID
for x in range(185, 190):
    put(x, 29, STRIPES, dir=1)
put(187, 26, "/obj/effect/landmark/imprint_lift_arrival")
put(187, 30, "/obj/structure/machinery/imprint_lift_console/arrived")
along(ld, "s", ["/obj/structure/ore_box", None, None], limit=3)
corpse(182, 29, "bluecollar", "Pia Lund", "Driller",
       "Sitting against the lift car with a pair of bolt cutters in their lap. They cut the cable. They stayed.", d=4)
item(190, 30, "/obj/item/tool/pickaxe")
item(185, 22, "/obj/item/clothing/head/hardhat")
put(187, 31, "/obj/effect/imprint_memory_trigger", memory_id="anyone_bore")
for x in (182, 192):
    for y in (22, 30):
        put(x, y, "/obj/item/lightstick/planted")
dress_cave("descent")


def inside_doors(r):
    """Tiles of room r just inside one of its doors: where a variant trigger catches everyone who enters."""
    return sorted({(x, y) for (x, y) in r.tiles
                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if kind[x + dx][y + dy] == "door"})


def variant(r, sub):
    for (x, y) in inside_doors(r):
        put(x, y, "/obj/effect/imprint_variant_trigger/" + sub)


DRAWING = "A crayon drawing: a house, seven stick people holding hands, and under the ground a big black circle. Someone has coloured the circle in very hard."
WOOD_CHAIR = "/obj/structure/bed/chair/wood/normal"
CANDLE = "/obj/item/tool/candle"

# The corridor that loops: the first two times an imprint walks east past x=206, they are back at the start.
wc = R["w_hab_corr"]
item(205, 66, "/obj/item/clothing/head/hardhat")
item(203, 64, "/obj/item/device/flashlight")
place(221, 66, "/obj/structure/bed")
item(221, 66, "/obj/item/bedsheet")
place(229, 64, PLANT)

# A copy of the hub, small enough to cross in four steps. Its lift goes nowhere.
wh = R["w_hub"]
for x in range(208, 213):
    for y in range(54, 59):
        turf[x][y] = F_MARKED
place(210, 59, "/obj/structure/machinery/imprint_lift_console/false_lift")
put(210, 56, "/obj/effect/landmark/imprint_batch_corpse")
for (x, y, d) in ((206, 56, 4), (214, 54, 8), (214, 58, 8)):
    place(x, y, CHAIR, dir=d)
along(wh, "w", ["/obj/structure/machinery/vending/cigarette", None, PLANT], limit=2)
variant(wh, "hub")

# A copy of the cradle hall, ready for the next batch.
wcr = R["w_cradles"]
for (x, y) in ((221, 52), (224, 52), (227, 52), (230, 52), (221, 59), (224, 59), (227, 59)):
    place(x, y, "/obj/structure/imprint_cradle/batch8")
along(wcr, "e", [SENSOR, SERVER, None], limit=4, dir=8)
place(229, 57, TABLE)
item(229, 57, P + "print_schedule_b08")
place(230, 57, OCHAIR, dir=8)
for (x, y) in ((224, 55), (225, 55)):
    place(x, y, TABLE)
item(224, 55, "/obj/item/clothing/under/colonist/boilersuit/imprint/batch")
item(225, 55, LAPTOP)
place(226, 55, "/obj/structure/machinery/iv_drip")
variant(wcr, "cradles")

# The kitchen: nobody's on the station, everyone's from somewhere. Its floor changes its mind halfway across.
wk = R["w_kitchen"]
for (x, y) in wk.tiles:
    if (x - 205) > (y - 68) + 2:
        turf[x][y] = F_KITCHEN
for x in (209, 210, 211):
    place(x, 74, WTABLE)
place(209, 73, WOOD_CHAIR, dir=1)
place(211, 75, WOOD_CHAIR, dir=2)
place(208, 74, WOOD_CHAIR, dir=4)
item(210, 74, "/obj/item/trash/plate")
item(209, 74, "/obj/item/trash/plate")
item(210, 74, "/obj/item/reagent_container/food/drinks/coffee")
along(wk, "e", ["/obj/structure/machinery/microwave", WTABLE, WTABLE], limit=3, dir=8)
place(206, 77, WTABLE)
item(206, 77, "/obj/item/device/radio")
place(213, 71, "/obj/structure/sink", dir=1)           # a sink in the middle of the floor
place(214, 77, "/obj/structure/bed")                     # and a bed in the kitchen
item(214, 77, "/obj/item/bedsheet")
item(206, 70, "/obj/item/toy/plush/farwa")
item(207, 69, PAPER, name="drawing", info=DRAWING)
variant(wk, "kitchen")

# The infirmary, from the memory of someone who sat in it too long.
wwd = R["w_ward"]
for (x, y) in wwd.tiles:
    if x <= 219:
        turf[x][y] = F_CARPET                            # the schoolroom's carpet has got in
for x in range(221, 230, 3):
    place(x, 79, "/obj/structure/bed/roller")
for y in (70, 72, 78):
    place(230, y, CHAIR, dir=4)                          # chairs facing the wall
for x in (224, 225):
    place(x, 74, WTABLE)
item(224, 74, "/obj/item/reagent_container/food/drinks/coffee")
place(222, 71, "/obj/structure/machinery/iv_drip")
put(224, 72, "/obj/effect/landmark/imprint_batch_corpse")
put(227, 75, "/obj/effect/landmark/imprint_batch_corpse")
variant(wwd, "ward")

# The schoolroom. Kessler Deep never had a school.
wsch = R["w_school"]
for x in (206, 208, 213, 215):
    for y in (83, 85, 87):
        place(x, y, WTABLE)
        if x >= 213 and y == 87:
            place(x, y + 1, WOOD_CHAIR, dir=2)           # the back row faces the wrong way
        else:
            place(x, y - 1, WOOD_CHAIR, dir=1)
        item(x, y, PAPER, name="drawing", info=DRAWING)
place(212, 88, WTABLE)
item(212, 88, "/obj/item/tool/pen")
variant(wsch, "school")

# Crew quarters with a morgue tray beside the bunk.
wq = R["w_quarters"]
for x in (219, 222, 229):
    place(x, 89, "/obj/structure/bed")
    item(x, 89, "/obj/item/bedsheet")
place(223, 89, "/obj/structure/morgue")
along(wq, "s", [LOCKER], limit=6)
place(229, 84, "/obj/structure/bed/roller")
item(227, 85, PAPER, name="drawing", info="The same crayon house. The black circle under the ground is bigger now, and has your face.")
variant(wq, "quarters")

# A chapel. There was never a chapel.
wch = R["w_chapel"]
# The pew sprite runs north-south, so the chapel faces east: pews in columns, altar against the east wall.
for x in (224, 226, 228, 230):
    for y in list(range(94, 98)) + list(range(100, 104)):
        place(x, y, "/obj/structure/bed/sofa/pews", dir=4)
for y in range(96, 102):
    place(233, y, WTABLE)
for y in (96, 101):
    item(233, y, CANDLE)
item(233, 98, "/obj/item/storage/bible")
item(233, 99, P + "the_names")
for (x, y) in ((224, 92), (230, 92), (224, 105), (230, 105)):
    item(x, y, CANDLE)
put(232, 99, "/obj/effect/landmark/imprint_batch_corpse")
variant(wch, "chapel")

for (x, y) in sorted(VOID_A):
    if y == 93:
        put(x, y, "/obj/effect/imprint_void_crossing", offset_x=-14)
for x in range(195, 198):
    put(x, 95, "/obj/effect/imprint_scene_trigger")
qm = min((c for c in void_cells if kind[c[0]][c[1]] == "void" and c[1] >= 108),
         key=lambda c: (c[0] - 210) ** 2 + (c[1] - 113) ** 2)
put(qm[0], qm[1], "/obj/effect/landmark/imprint_quartermaster_spot")

# --- The Hollow. The originals are frozen into the north face, the cavity breathes in the middle,
# and the earlier batches knelt round it until they stopped.
roles = ["administrator", "medic", "tech", "security", "comms", "geologist", "quartermaster"]
hollow_top = sorted([(x, y) for (x, y) in hollow_cells if kind[x][y] == "cave" and kind[x][y + 1] == "rock"
                     and (x - CAVITY_C[0]) ** 2 / 64 + (y - CAVITY_C[1]) ** 2 / 25 > 1], key=lambda t: t[0])
picked = []
for (x, y) in hollow_top:
    if not picked or x - picked[-1][0] >= 5:
        picked.append((x, y))
originals = list(zip(roles, picked[::max(1, len(picked) // 7)]))
reserved = set()
for role, (x, y) in originals:
    put(x, y, "/obj/effect/landmark/imprint_original_body", role=role, hollow=1)
    reserved |= {(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-2, -1, 0, 1)}
    if kind[x][y - 2] == "cave":
        put(x, y - 2, "/obj/item/lightstick/planted")
# Kneeling round the cavity.
ring = [(x, y) for (x, y) in hollow_cells if kind[x][y] == "cave"
        and 1.4 <= ((x - CAVITY_C[0]) ** 2 / 9 + (y - CAVITY_C[1]) ** 2 / 4) ** 0.5 <= 1.9]
ring.sort(key=lambda t: __import__("math").atan2(t[1] - CAVITY_C[1], t[0] - CAVITY_C[0]))
for (x, y) in ring[::max(1, len(ring) // 6)][:6]:
    put(x, y, "/obj/effect/landmark/imprint_batch_corpse")
    reserved.add((x, y))
# A trail of lightsticks from the mouth of the Hollow down to the cavity: someone wanted to find their way back.
trail = [(212, 126), (211, 129), (210, 132), (208, 134)]
for (x, y) in trail:
    if kind[x][y] == "cave":
        put(x, y, "/obj/item/lightstick/red/planted")
        reserved.add((x, y))
reserved |= {(x, y) for (x, y) in hollow_cells if abs(x - 212) <= 2 and y <= 131}   # keep the entrance clear


def hollow_connected(blocked):
    open_cells = {c for c in hollow_cells if kind[c[0]][c[1]] == "cave" and c not in blocked}
    start = next(iter(open_cells))
    seen = {start}
    q = deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n in open_cells and n not in seen:
                seen.add(n)
                q.append(n)
    return len(seen) == len(open_cells)


crystals = set()
candidates = sorted(c for c in hollow_cells if kind[c[0]][c[1]] == "cave" and c not in reserved and not objs[c[0]][c[1]])
rng.shuffle(candidates)
for c in candidates:
    if len(crystals) >= 34:
        break
    if any((c[0] + dx, c[1] + dy) in crystals for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
        continue
    if hollow_connected(crystals | {c}):
        crystals.add(c)
for (x, y) in crystals:
    put(x, y, "/obj/structure/prop/ice_colony/ice_crystal/imprint")
dress_cave("hollow")


# --- Signs beside key doors, and amber alcove signs beside every way into a rest alcove.


def sign_by(x, y, path):
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        if kind[x + dx][y + dy] == "wall" and not objs[x + dx][y + dy]:
            put(x + dx, y + dy, path)
            return
    warnings.append(f"no wall for sign by {x},{y}")


for (x, y, p) in ((80, 52, "cryo"), (80, 35, "restrictedarea"), (61, 76, "medical"), (99, 76, "restrictedarea"), (80, 93, "bulkhead_door"),
                  (105, 54, "hazard"), (39, 76, "fridge"), (122, 78, "terminal"), (82, 60, "restrictedarea"),
                  (63, 42, "hazard"), (131, 76, "hazard"), (131, 22, "hazard"), (111, 56, "high_voltage"),
                  (100, 109, "storage"), (72, 59, "maint"), (48, 68, "maint"), (105, 116, "maint"), (108, 87, "maint"),
                  (124, 62, "maint"), (117, 71, "maint"), (34, 63, "hazard")):
    sign_by(x, y, "/obj/structure/sign/safety/" + p)
for (x, y) in ((78, 59), (48, 74), (102, 113), (114, 74), (124, 56)):
    sign_by(x, y, "/obj/structure/sign/imprint_alcove")

# --- Wall-mounted pieces: shift them onto the wall they hang on.
MOUNT_OFFSET = {(0, 1): {"pixel_y": 24}, (0, -1): {"pixel_y": -24}, (1, 0): {"pixel_x": 24}, (-1, 0): {"pixel_x": -24}}
for x in range(1, W + 1):
    for y in range(1, H + 1):
        for i, (p_, v_) in enumerate(objs[x][y]):
            if "imprint_breaker" not in p_ and "morgue_intercom" not in p_:
                continue
            for d_, off in MOUNT_OFFSET.items():
                if kind[x + d_[0]][y + d_[1]] == "wall":
                    objs[x][y][i] = (p_, dict(v_, **off))
                    break
            else:
                warnings.append(f"breaker at {x},{y} has no wall to hang on")

# --- Vents and grime everywhere indoors.
for r in rooms.values():
    if r.a in ("maint",):
        scatter(r, "/obj/effect/decal/cleanable/cobweb", 0.04)
        continue
    if len(r.tiles) >= 20 and r.a != "safe":
        # Not on the lift platform, and not on the cable runs.
        vent_ok = [t for t in sorted(r.tiles) if area[t[0]][t[1]] != A["lift"]
                   and not any("imprint_cable" in p_ for p_, _ in objs[t[0]][t[1]])]
        rng.shuffle(vent_ok)
        vents = ["/obj/structure/pipes/vents/pump", "/obj/structure/pipes/vents/scrubber"]
        for (x, y) in vent_ok:
            if not vents:
                break
            if free(x, y) and not by_door(x, y):
                put(x, y, vents.pop())
    if r.a != "safe":
        scatter(r, "/obj/effect/decal/cleanable/dirt", 0.09)
        if r.a in ("med", "hab", "comms", "eng", "morgue"):
            scatter(r, "/obj/effect/decal/strata_decals/grime/grime" + rng.choice("13"), 0.03)

# --- Pipes along every corridor, under the floor.
PIPE = "/obj/structure/pipes/standard/simple/hidden/green"
for r in rooms.values():
    if not (r.name.endswith("corr") or r.name in ("eng_link",)):
        continue
    for x1, y1, x2, y2 in r.rects:
        if (x2 - x1) >= (y2 - y1):
            y = (y1 + y2) // 2
            for x in range(x1, x2 + 1):
                if (x, y) in r.tiles and not any("pipes/" in p_ for p_, _ in objs[x][y]):
                    put(x, y, PIPE, dir=4)
        else:
            x = (x1 + x2) // 2
            for y in range(y1, y2 + 1):
                if (x, y) in r.tiles and not any("pipes/" in p_ for p_, _ in objs[x][y]):
                    put(x, y, PIPE, dir=1)

# ===========================================================================
# Sanity: reachability from the hub across floors and doors (the descent is checked separately).
# ===========================================================================


def flood(start):
    seen = {start}
    q = deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if inb(nx, ny) and (nx, ny) not in seen and kind[nx][ny] in ("room", "door", "cave", "void"):
                seen.add((nx, ny))
                q.append((nx, ny))
    return seen


station_seen = flood((80, 75))
descent_seen = flood((187, 26))
if (196, 92) in descent_seen:
    warnings.append("void stub B can be walked to without the crossing: the point of no return leaks")
if (210, 92) not in descent_seen:
    warnings.append("void stub A is unreachable from the landing")
descent_seen |= flood((196, 92))
for r in rooms.values():
    any_tile = next(iter(r.tiles))
    if any_tile not in station_seen and any_tile not in descent_seen:
        warnings.append(f"room {r.name} is unreachable")
if not any(kind[x][y] == "cave" and area[x][y] == A["hollow"] for (x, y) in descent_seen):
    warnings.append("the Hollow is unreachable from the landing")

# ===========================================================================
# Output (TGM)
# ===========================================================================


def fmt_value(v):
    if isinstance(v, str) and re.fullmatch(r"(/[a-z0-9_]+)+", v):
        return v                                                  # a typepath, written bare
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    return str(v)


def fmt_obj(path, v):
    if not v:
        return path
    body = ";\n\t".join(f"{k} = {fmt_value(val)}" for k, val in v.items())
    return f"{path}{{\n\t{body}\n\t}}"


def tile_key(x, y):
    parts = [fmt_obj(p, v) for p, v in objs[x][y]]
    parts.append(turf[x][y])
    parts.append(area[x][y])
    return tuple(parts)


keygen = ("".join(c) for c in itertools.product(string.ascii_letters, repeat=3))
keys = {}
for x in range(1, W + 1):
    for y in range(1, H + 1):
        t = tile_key(x, y)
        if t not in keys:
            keys[t] = next(keygen)

out = ["//MAP CONVERTED BY dmm2tgm.py THIS HEADER COMMENT PREVENTS RECONVERSION, DO NOT REMOVE"]
for t, k in sorted(keys.items(), key=lambda kv: kv[1]):
    out.append(f'"{k}" = (\n' + ",\n".join(t) + ")")
out.append("")
for x in range(1, W + 1):
    out.append(f'({x},1,1) = {{"')
    for y in range(H, 0, -1):
        out.append(keys[tile_key(x, y)])
    out.append('"}')
out.append("")

path = sys.argv[1]
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(out))
used = set()
for t in keys:
    for part in t:
        used.add(part.split("{")[0])
with open(sys.argv[2], "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(sorted(used)))
def show(x1, y1, x2, y2):
    ch = {"room": ".", "door": "D", "window": "W", "cave": ",", "void": " ", "rock": "#", "wall": "+", "voidwall": "@", "outside": "~"}
    for y in range(y2, y1 - 1, -1):
        print("".join(ch.get(kind[x][y], "?") for x in range(x1, x2 + 1)))
if len(sys.argv) > 3:
    show(*map(int, sys.argv[3].split(",")))
print(f"{len(keys)} unique tiles, {W}x{H}, {len(rooms)} rooms")
for w_ in warnings:
    print("WARN", w_)
