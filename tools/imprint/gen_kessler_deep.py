"""Kessler Deep generator, v2: painted floors, auto walls, edge-banded floors, caves.

Rooms are painted as floor; walls are generated around them, so shapes can be anything. Rooms are kept apart by
at least one tile, which becomes wall. Doors and windows are placed in those wall gaps.
Coordinates are BYOND's: x right, y up, (1,1) bottom-left.
"""
import itertools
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
# Z1: THE STATION
# ===========================================================================

# --- Hub atrium: an octagon around the bore lift.
hub = room("hub", [(69, 65, 91, 87)], "hub", fam="hub", chamfer=6)
pillars(hub, [(74, 70), (86, 70), (74, 82), (86, 82)])
for x in range(78, 83):
    for y in range(76, 81):
        area[x][y] = A["lift"]
        turf[x][y] = F_GRID
put(80, 81, "/obj/structure/machinery/imprint_lift_console")
put(84, 80, "/obj/structure/machinery/imprint_fuse_panel")
for x in range(77, 84):
    put(x, 75, "/obj/effect/decal/warning_stripes", dir=1)

# --- South: corridor to the lab, branch east to engineering, the security post and the lab alcove.
room("s_corr", [(79, 50, 81, 63)], "corr", fam="corr")
door(80, 64, GENERIC_DOOR, "hub")
room("eng_link", [(82, 50, 103, 52)], "corr", fam="corr")
room("security", [(83, 54, 92, 61)], "hub", fam="sec", minus=[(83, 60, 84, 61)])
door(82, 58, SEC_DOOR, "security")
windows(82, 56, 82, 56, "security")
windows(87, 53, 89, 53, "security")
room("lab_alcove", [(73, 54, 77, 58)], "safe", floor=F_ORANGE, light="warm")
door(78, 56, GENERIC_DOOR, "lab_alcove")

# --- The imprint lab complex.
room("cradle_hall", [(68, 30, 92, 47)], "lab", fam="lab", chamfer=3)
door(80, 49, "/obj/structure/machinery/door/airlock/almayer/generic/imprint_keycard", "s_corr")
room("lab_vestibule", [(78, 48, 82, 48)], "lab", fam="lab")  # a short airlock-like strip
room("observation", [(94, 36, 101, 46)], "lab", fam="lab")
windows(93, 37, 93, 41, "observation")
door(93, 43, MED_DOOR, "observation")
room("scanning", [(68, 20, 78, 28)], "lab", floor=F_STERILE)
door(73, 29, MED_DOOR, "scanning")
room("print_store", [(80, 20, 92, 28)], "lab", floor=F_FREEZER)
door(86, 29, ENG_DOOR, "print_store")
door(79, 24, MED_DOOR, "scanning")
room("records", [(56, 32, 66, 44)], "lab", floor=F_FAKEWOOD, minus=[(56, 41, 58, 44)])
door(67, 38, GENERIC_DOOR, "records")

# --- West: medical.
room("w_corr", [(58, 75, 67, 77)], "corr", fam="corr")
door(68, 76, GENERIC_DOOR, "hub")
door(57, 76, "/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad/medical", "w_corr")
room("med_corr", [(20, 75, 56, 77), (30, 78, 32, 100)], "corr", fam="corr")
room("infirmary", [(34, 79, 56, 90)], "med", fam="med", chamfer=2)
door(40, 78, MED_DOOR, "infirmary")
door(51, 78, MED_DOOR, "infirmary")
windows(44, 78, 47, 78, "infirmary")
room("print_bay", [(20, 79, 28, 90)], "med", fam="lab")
door(29, 85, MED_DOOR, "print_bay")
windows(29, 81, 29, 82, "print_bay")
room("quarantine", [(20, 93, 28, 100)], "med", fam="med")
door(29, 96, MED_DOOR, "quarantine")
windows(29, 98, 29, 99, "quarantine")
room("surgery", [(34, 63, 42, 73)], "med", fam="med")
door(38, 74, MED_DOOR, "surgery")
room("med_alcove", [(44, 67, 48, 71)], "safe", floor=F_ORANGE, light="warm")
door(46, 72, MED_DOOR, "med_alcove")
room("pharmacy", [(50, 62, 56, 73)], "med", fam="med", minus=[(55, 62, 56, 64)])
door(53, 74, MED_DOOR, "pharmacy")
windows(50, 74, 51, 74, "pharmacy")
room("morgue", [(18, 66, 28, 73)], "morgue", floor=F_BLUE)
door(23, 74, MED_DOOR, "morgue")
room("cold_store", [(18, 58, 28, 64)], "morgue", floor=F_ICE, minus=[(26, 58, 28, 59)])
door(21, 65, ENG_DOOR, "cold_store")
room("med_office", [(44, 93, 48, 100)], "med", floor=F_FAKEWOOD)
door(43, 97, GENERIC_DOOR, "med_office")
room("med_north", [(34, 93, 42, 100)], "med", fam="med")
door(33, 96, MED_DOOR, "med_north")

# --- North: habitation.
room("n_corr", [(79, 89, 81, 95)], "corr", fam="corr")
door(80, 88, GENERIC_DOOR, "hub")
door(80, 96, "/obj/structure/machinery/door/airlock/almayer/generic/imprint_unpowered", "n_corr")
room("hab_corr", [(50, 97, 112, 99), (79, 100, 81, 130), (50, 100, 52, 130), (50, 131, 106, 133)], "hab", fam="hab")
# West block, between the west corridor and the spine.
hab_rooms = [("bathroom", 101, 109), ("laundry", 111, 116), ("family", 118, 129)]
room("bathroom", [(54, 101, 63, 109)], "hab", floor=F_FREEZER)
door(53, 105, GENERIC_DOOR, "bathroom")
room("laundry", [(54, 111, 63, 116)], "hab", floor=F_KITCHEN)
door(53, 113, GENERIC_DOOR, "laundry")
room("family", [(54, 118, 63, 129)], "hab", floor=F_WOOD)
door(53, 124, GENERIC_DOOR, "family")
for i, (y1, y2) in enumerate([(101, 105), (107, 111), (113, 117), (119, 123), (125, 129)]):
    nm = f"quarters_{i + 1}"
    room(nm, [(65, y1, 77, y2)], "hab", floor=F_FAKEWOOD, light="small")
    door(78, (y1 + y2) // 2, GENERIC_DOOR, nm)
door(64, 121, GENERIC_DOOR, "family")  # the family suite opens into quarters 4 as well
# East side of the spine.
room("mess", [(83, 101, 100, 113)], "hab", fam="hab", chamfer=2)
door(82, 104, GENERIC_DOOR, "mess")
door(82, 110, GENERIC_DOOR, "mess")
room("kitchen", [(102, 101, 112, 113)], "hab", floor=F_KITCHEN)
door(101, 107, GENERIC_DOOR, "kitchen")
door(107, 100, GENERIC_DOOR, "kitchen")
room("hab_stores", [(89, 115, 100, 120)], "hab", floor=F_PLATE)
door(94, 114, GENERIC_DOOR, "hab_stores")
room("hab_alcove", [(103, 115, 107, 119)], "safe", floor=F_ORANGE, light="warm")
door(105, 114, GENERIC_DOOR, "hab_alcove")
room("rec", [(83, 122, 100, 129)], "hab", floor=F_CARPET)
door(82, 125, GENERIC_DOOR, "rec")
room("hab_closet", [(83, 115, 87, 120)], "hab", floor=F_PLATE)
door(82, 117, GENERIC_DOOR, "hab_closet")
# Along the top: two more quarters and the administrator's office and rooms, with windows onto the surface.
room("quarters_6", [(54, 135, 66, 141)], "hab", floor=F_FAKEWOOD, light="small")
door(60, 134, GENERIC_DOOR, "quarters_6")
room("quarters_7", [(68, 135, 80, 141)], "hab", floor=F_FAKEWOOD, light="small")
door(74, 134, GENERIC_DOOR, "quarters_7")
room("admin_office", [(84, 135, 95, 141)], "admin", floor=F_WOOD)
door(90, 134, CMD_DOOR, "admin_office")
room("admin_quarters", [(97, 135, 108, 143)], "admin", floor=F_CARPET, minus=[(105, 135, 108, 136)])
door(96, 139, GENERIC_DOOR, "admin_quarters")
for x1, x2, nm in ((56, 64, "quarters_6"), (70, 78, "quarters_7"), (86, 93, "admin_office"), (99, 106, "admin_quarters")):
    top = rooms[nm].bbox[3]
    windows(x1, top + 1, x2, top + 1, nm)
outside = set()
for x in range(50, 114):
    for y in range(143, 150):
        if kind[x][y] is None:
            outside.add((x, y))
for (x, y) in outside:
    # Only keep surface tiles that sit right behind a window row, so the blizzard is visible but unreachable.
    pass

# --- East: comms.
room("e_corr", [(93, 75, 104, 77)], "corr", fam="corr")
door(92, 76, GENERIC_DOOR, "hub")
door(105, 76, "/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad/comms", "e_corr")
room("comms_corr", [(106, 75, 140, 77), (124, 62, 126, 74), (124, 78, 126, 90)], "comms", fam="comms")
room("broadcast", [(106, 79, 122, 90)], "comms", fam="comms", chamfer=2)
door(114, 78, ENG_DOOR, "broadcast")
windows(108, 78, 111, 78, "broadcast")
room("transmitter", [(128, 79, 146, 92)], "comms", fam="comms", chamfer=3)
door(127, 86, ENG_DOOR, "transmitter")
door(135, 78, ENG_DOOR, "transmitter")
room("comms_alcove", [(112, 69, 116, 73)], "safe", floor=F_ORANGE, light="warm")
door(114, 74, GENERIC_DOOR, "comms_alcove")
room("operator", [(118, 62, 122, 73)], "comms", floor=F_FAKEWOOD, light="small")
door(120, 74, GENERIC_DOOR, "operator")
room("server", [(128, 60, 146, 73)], "comms", floor=F_SQUARES)
door(127, 66, ENG_DOOR, "server")
door(135, 74, ENG_DOOR, "server")
room("antenna", [(142, 75, 150, 77)], "comms", floor=F_CATWALK, light="small")
door(141, 76, MAINT_DOOR, "antenna")
room("comms_store", [(106, 64, 110, 73)], "comms", floor=F_PLATE)
door(108, 74, GENERIC_DOOR, "comms_store")

# --- South-east: engineering and mining.
door(104, 51, ENG_DOOR, "eng_link")
room("eng_corr", [(105, 50, 140, 52), (120, 18, 122, 49)], "eng", fam="eng")
room("generator", [(105, 34, 118, 48)], "eng", fam="eng", chamfer=2)
door(112, 49, ENG_DOOR, "generator")
door(119, 42, ENG_DOOR, "generator")
room("workshop", [(124, 38, 140, 48)], "eng", fam="eng")
door(130, 49, ENG_DOOR, "workshop")
door(123, 44, ENG_DOOR, "workshop")
room("eng_stores", [(105, 18, 118, 32)], "eng", floor=F_PLATE)
door(119, 26, ENG_DOOR, "eng_stores")
room("core_lab", [(124, 26, 140, 36)], "eng", floor=F_STERILE)
door(123, 31, ENG_DOOR, "core_lab")
windows(128, 37, 133, 37, "core_lab")
room("bore_head", [(124, 10, 148, 24)], "eng", floor=F_CPLATE, chamfer=3)
door(123, 20, ENG_DOOR, "bore_head")
door(132, 25, ENG_DOOR, "bore_head")
room("eng_alcove", [(106, 54, 110, 58)], "safe", floor=F_ORANGE, light="warm")
door(108, 53, GENERIC_DOOR, "eng_alcove")

# --- Maintenance shafts between the alcoves. Each ends in a maintenance hatch.
door(72, 56, MAINT_DOOR, "lab_alcove")
shaft([(71, 56), (61, 56), (61, 60), (46, 60), (46, 65)], "shaft_lab_med")
door(46, 66, MAINT_DOOR, "med_alcove")
door(114, 68, MAINT_DOOR, "comms_alcove")
shaft([(114, 67), (114, 63), (113, 63), (113, 61), (108, 61), (108, 60)], "shaft_comms_eng")
door(108, 59, MAINT_DOOR, "eng_alcove")
door(108, 117, MAINT_DOOR, "hab_alcove")
shaft([(109, 117), (116, 117), (116, 92)], "shaft_hab_comms")
door(116, 91, MAINT_DOOR, "broadcast")

# --- Building mass for each wing. Applied after rooms, before caves.
footprint([(55, 9, 103, 49), (70, 49, 104, 63)], chamfer=4)          # lab complex, security, south links
footprint([(17, 57, 57, 101)], chamfer=3)                            # medical
footprint([(49, 96, 113, 134), (53, 134, 109, 144)], chamfer=2)      # habitation
footprint([(66, 62, 94, 90)], chamfer=7)                             # hub
footprint([(57, 74, 68, 78), (92, 74, 105, 78), (78, 88, 82, 96)])   # hub corridors
footprint([(105, 59, 151, 93)], chamfer=3)                           # comms
footprint([(104, 9, 149, 53)], chamfer=3)                            # engineering

# --- Cave breaches (placed before growth so rooms grow around them).
door(55, 37, MAINT_DOOR, "records")
door(23, 57, ENG_DOOR, "cold_store")
door(151, 76, MAINT_DOOR, "antenna")
door(149, 17, ENG_DOOR, "bore_head")

# --- Grow rooms into the building mass, so neighbours share single walls.
NO_GROW = ("hub", "lab_vestibule", "security")


def try_grow(r, dx, dy):
    edge = [(x, y) for (x, y) in r.tiles if (x + dx, y + dy) not in r.tiles]
    new = {(x + dx, y + dy) for (x, y) in edge}
    for (x, y) in new:
        if kind[x][y] != "fill":
            return False
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1):
                nx, ny = x + ox, y + oy
                if (nx, ny) in r.tiles or (nx, ny) in new:
                    continue
                k = kind[nx][ny]
                if k in ("room", "window", "cave", "outside", "void") or k == "door":
                    return False
    for (x, y) in new:
        kind[x][y] = "room"
        owner[x][y] = r
        area[x][y] = A[r.a]
        turf[x][y] = r.centre_floor()
        r.tiles.add((x, y))
    return True


for r in list(rooms.values()):
    if r.name in NO_GROW or r.a in ("safe", "maint", "lift", "corr") or r.name.endswith("corr") or r.name == "eng_link":
        continue
    for _ in range(4):
        grew = False
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            grew |= try_grow(r, *d)
        if not grew:
            break

# --- Closets: carve small rooms into any solid building mass big enough to hold one.
closet_count = 0
NO_CLOSET_DOOR = ("safe", "lift", "maint")


def try_closet(x1, y1):
    global closet_count
    if not all(kind[x][y] == "fill" for x in range(x1, x1 + 5) for y in range(y1, y1 + 5)):
        return
    x2, y2 = x1 + 4, y1 + 4
    while x2 - x1 < 10 and all(kind[x2 + 1][y] == "fill" for y in range(y1, y2 + 1)):
        x2 += 1
    while y2 - y1 < 8 and all(kind[x][y2 + 1] == "fill" for x in range(x1, x2 + 1)):
        y2 += 1
    # Find a ring tile with a real room straight outside it.
    candidates = []
    for x in range(x1 + 1, x2):
        candidates.append((x, y1, 0, -1))
        candidates.append((x, y2, 0, 1))
    for y in range(y1 + 1, y2):
        candidates.append((x1, y, -1, 0))
        candidates.append((x2, y, 1, 0))
    rng.shuffle(candidates)
    for (dx_, dy_, ox, oy) in candidates:
        o = owner[dx_ + ox][dy_ + oy]
        if kind[dx_ + ox][dy_ + oy] == "room" and o and o.a not in NO_CLOSET_DOOR and not o.name.startswith("closet"):
            for x in range(x1, x2 + 1):
                for y in range(y1, y2 + 1):
                    kind[x][y] = None
            closet_count += 1
            nm = f"closet_{closet_count}"
            room(nm, [(x1 + 1, y1 + 1, x2 - 1, y2 - 1)], o.a, floor=rng.choice((F_PLATE, F_FLOORPLATE, F_PLATE)), light="small")
            for x in range(x1, x2 + 1):
                for y in range(y1, y2 + 1):
                    if kind[x][y] is None:
                        kind[x][y] = "fill"
            door(dx_, dy_, MAINT_DOOR if o.a in ("corr", "hub") else GENERIC_DOOR, nm)
            return


for y in range(5, H - 5):
    for x in range(5, W - 5):
        try_closet(x, y)

# --- Caves: the station broke into the ice in two places.
west_cave = worm([(53, 37), (44, 33), (34, 40), (26, 47), (23, 55)], width=(2, 4))
west_cave |= blob(38, 36, 9, 6) | blob(27, 48, 6, 5)
cave(roughen(west_cave), keep_clear=1)
east_cave = worm([(153, 76), (160, 66), (158, 52), (163, 40), (156, 28), (151, 17)], width=(2, 4))
east_cave |= blob(160, 58, 7, 8) | blob(160, 34, 6, 7)
cave(roughen(east_cave), keep_clear=1)

# --- The surface, seen through the north windows only.
for x in range(52, 112):
    for y in range(142, 150):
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
door(231, 75, GENERIC_DOOR, "w_ward")       # opens onto rock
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
void_cells = worm([(210, 91), (206, 98), (214, 104), (208, 112), (216, 118), (212, 124)], width=(3, 3), jitter=0.6)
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
    return not any(any(h in p for h in DENSE_HINTS) for p, _ in objs[x][y])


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
# Lights: along north and south walls, spaced by room size.
# ===========================================================================

LIGHT = {"tube": "/obj/structure/machinery/light", "small": "/obj/structure/machinery/light/small",
         "red": "/obj/structure/machinery/light/small/red", "warm": "/obj/structure/machinery/light/small/imprint_warm"}
for r in rooms.values():
    kind_l = r.light
    if r.a in ("corr",) or r.name.endswith("_corr") or r.name in ("s_corr", "eng_link"):
        kind_l = "red"
    if r.a == "maint":
        continue
    spacing = 7 if kind_l == "red" else 6
    for side in ("n", "s") if (r.bbox[3] - r.bbox[1]) >= 8 else ("n",):
        tiles = wall_side(r, side)
        for i, (x, y) in enumerate(tiles):
            if i % spacing == spacing // 2:
                put(x, y, LIGHT[kind_l], dir=DIRS[side])
    if r.bbox[2] - r.bbox[0] < 3:  # narrow vertical corridors: light the walls instead
        for side in ("w",):
            for i, (x, y) in enumerate(wall_side(r, side)):
                if i % spacing == spacing // 2:
                    put(x, y, LIGHT[kind_l], dir=DIRS[side])

# ===========================================================================
# Dressing, room by room
# ===========================================================================
R = rooms
TABLE = "/obj/structure/surface/table/reinforced/prison"
WTABLE = "/obj/structure/surface/table/woodentable"
RACK = "/obj/structure/surface/rack"
CHAIR = "/obj/structure/bed/chair"
OCHAIR = "/obj/structure/bed/chair/office/light"
LOCKER = "/obj/structure/closet/secure_closet/personal"
CABINET = "/obj/structure/filingcabinet"
SERVER = "/obj/structure/prop/server_equipment/yutani_server"
SENSOR = "/obj/structure/prop/almayer/computers/sensor_computer1"
LAPTOP = "/obj/structure/prop/server_equipment/laptop/on"
PLANT = "/obj/structure/flora/pottedplant"
RADIATOR = "/obj/structure/machinery/space_heater/radiator/red"
PAPER = "/obj/item/paper"

# --- Hub
along(hub, "w", [PLANT, "/obj/structure/machinery/vending/snack", "/obj/structure/machinery/vending/cola", None, None, PLANT], step=2)
along(hub, "e", [PLANT, "/obj/structure/closet/firecloset", "/obj/structure/reagent_dispensers/fueltank", None, None, PLANT], step=2)
for y in (69, 71, 85, 87):
    for x in (75, 76, 84, 85):
        if free(x, y):
            put(x, y, CHAIR, dir=2 if y > 80 else 1)
for (x, y) in ((73, 70), (75, 70), (85, 70), (87, 70), (73, 82), (75, 82), (85, 82), (87, 82)):
    put(x, y, PLANT) if free(x, y) else None
put(77, 69, "/obj/effect/landmark/imprint_joe")
put(86, 84, "/obj/effect/landmark/imprint_batch_corpse")
put(90, 81, "/obj/effect/decal/cleanable/blood/drip")
put(89, 79, "/obj/effect/decal/cleanable/blood/drip")
# --- Security post
along(R["security"], "e", [RACK, LOCKER, CABINET], step=1, limit=3)
place(88, 61, TABLE)
item(88, 61, "/obj/item/paper/imprint_lockdown_card")
place(89, 61, TABLE)
item(89, 61, "/obj/item/weapon/gun/shotgun/pump/unloaded")
place(88, 60, OCHAIR, dir=1)
item(92, 54, "/obj/item/ammo_magazine/handful/shotgun/buckshot")
item(92, 54, "/obj/item/ammo_magazine/revolver/small")
put(86, 57, "/obj/effect/landmark/corpsespawner/guard")
put(86, 56, "/obj/effect/decal/cleanable/blood/splatter")
put(85, 58, "/obj/effect/imprint_memory_trigger", memory_id="security_office", role="security")
put(87, 58, "/obj/effect/landmark/imprint_past", role="security")
place(84, 54, "/obj/structure/machinery/computer/cameras")
# --- Lab alcove (and every alcove): shared locker, terminal, two chairs, flares.


def furnish_alcove(r, extra=()):
    x1, y1, x2, y2 = r.bbox
    spots = [(x1, y2), (x2, y2), (x1, y1), (x2, y1), (x1 + 1, y2), (x2 - 1, y2), (x1 + 1, y1), (x2 - 1, y1),
             (x1, y1 + 2), (x2, y1 + 2)]
    spots = [t for t in spots if free(*t) and not by_door(*t)]
    for p, v in (("/obj/structure/closet/imprint_shared", {}), ("/obj/structure/machinery/imprint_recorder", {}),
                 ("/obj/structure/bed", {}), (CHAIR, {"dir": 1}), (CHAIR, {"dir": 1})):
        if spots:
            t = spots.pop(0)
            put(t[0], t[1], p, **v)
    for p in extra:
        item(x1 + 2, y1 + 2, p)


for nm in ("lab_alcove", "med_alcove", "hab_alcove", "comms_alcove", "eng_alcove"):
    furnish_alcove(R[nm], extra=("/obj/item/device/flashlight/flare",))
for (x, y, nm) in ((78, 56, "lab_alcove"), (72, 56, "lab_alcove"), (46, 72, "med_alcove"), (46, 66, "med_alcove"),
                   (105, 114, "hab_alcove"), (108, 117, "hab_alcove"), (114, 74, "comms_alcove"), (114, 68, "comms_alcove"),
                   (108, 53, "eng_alcove"), (108, 59, "eng_alcove")):
    put(x, y, "/obj/effect/imprint_safe_threshold")

# --- Cradle hall
hall = R["cradle_hall"]
cradle_spots = [(71, 33), (75, 33), (79, 33), (83, 33), (71, 39), (75, 39), (79, 39)]
for i, (x, y) in enumerate(cradle_spots):
    put(x, y, "/obj/structure/imprint_cradle/reserve" if i == 6 else "/obj/structure/imprint_cradle")
    put(x + 1, y, "/obj/effect/landmark/start/imprint")
    put(x, y - 1, "/obj/effect/decal/cleanable/blood/oil/streak")
for y in range(40, 49):
    put(80, y, "/obj/effect/decal/cleanable/blood/oil")
put(87, 44, "/obj/structure/imprint_resonance_array")
for x, y in ((86, 42), (84, 40), (88, 41), (85, 38)):
    put(x, y, "/obj/effect/decal/cleanable/blood/oil")
put(78, 37, "/obj/effect/imprint_memory_trigger", memory_id="anyone_cradle")
put(78, 36, "/obj/effect/imprint_memory_trigger", memory_id="anyone_cradle")
place(90, 31, "/obj/structure/machinery/imprint_breaker/lab")
along(hall, "w", [SERVER, SENSOR, None, TABLE], step=1, limit=4)
item(68, 38, "/obj/item/clipboard")
item(68, 38, "/obj/item/tool/crowbar")
place(90, 36, "/obj/structure/machinery/iv_drip")
put(88, 34, "/obj/effect/landmark/imprint_batch_corpse")
# --- Observation booth
obs = R["observation"]
along(obs, "e", [TABLE, "/obj/structure/machinery/computer/cameras", TABLE, CABINET], limit=4)
for (x, y) in wall_side(obs, "e")[:4]:
    pass
item(101, 37, "/obj/item/device/flashlight")
put(101, 37, "/obj/effect/landmark/imprint_spare_keycard")
item(101, 39, "/obj/item/device/flashlight")
item(101, 39, PAPER, name="cradle schedule", info="PRINT LOT B-07. Seven cradles. Expected coherence at wake: 100. Expected coherence at day two: see B-01 to B-06.")
place(99, 40, OCHAIR, dir=4)
place(99, 37, OCHAIR, dir=4)
# --- Scanning and the print store
along(R["scanning"], "s", ["/obj/structure/machinery/medical_pod/bodyscanner", None, "/obj/structure/machinery/body_scanconsole", None], step=2, limit=4)
place(70, 27, "/obj/structure/machinery/optable")
place(68, 28, TABLE)
item(68, 28, "/obj/item/stack/cable_coil")
along(R["print_store"], "n", [RACK, RACK, None], limit=6)
along(R["print_store"], "s", ["/obj/structure/largecrate/random", None], step=1, limit=4)
item(81, 28, "/obj/item/stack/cable_coil")
put(88, 23, "/obj/effect/landmark/imprint_batch_corpse")
# --- Records
rec = R["records"]
along(rec, "e", [CABINET, CABINET, None], limit=6)
along(rec, "s", ["/obj/structure/bookcase", None], step=1, limit=4)
place(61, 39, WTABLE)
place(62, 39, WTABLE)
item(61, 39, PAPER, name="batch log", info="B-01: broke on day 1. B-02: broke on day 2. B-03 to B-05: broke on day 2. B-06: broke in the cradles. B-07: pending.")
item(62, 39, "/obj/item/device/flashlight/lamp")
place(61, 38, OCHAIR, dir=1)
put(59, 35, "/obj/effect/decal/cleanable/blood/splatter")
put(60, 35, "/obj/effect/landmark/corpsespawner/whitecollar")

# --- Medical
inf = R["infirmary"]
for x in range(36, 56, 3):
    for y in (89, 84):
        if place(x, y, "/obj/structure/bed/roller"):
            if free(x + 1, y):
                put(x + 1, y, "/obj/structure/machinery/iv_drip")
put(42, 81, "/obj/effect/imprint_memory_trigger", memory_id="medic_infirmary", role="medic")
put(43, 81, "/obj/effect/imprint_memory_trigger", memory_id="medic_infirmary", role="medic")
put(53, 87, "/obj/effect/landmark/imprint_past", role="medic")
put(45, 86, "/obj/effect/landmark/corpsespawner/scrubs")
put(46, 86, "/obj/effect/decal/cleanable/vomit")
place(55, 81, TABLE)
item(55, 81, "/obj/item/storage/firstaid/regular")
place(55, 82, TABLE)
item(55, 82, "/obj/item/imprint_stabiliser")
put(38, 88, "/obj/effect/landmark/imprint_batch_corpse")
pb = R["print_bay"]
put(22, 88, "/obj/structure/imprint_cradle/print_bay")
put(26, 88, "/obj/structure/imprint_cradle/print_bay")
along(pb, "w", [SERVER, SENSOR], limit=2)
put(24, 84, "/obj/effect/landmark/imprint_joe")
put(25, 82, "/obj/effect/decal/cleanable/blood/oil/streak")
q = R["quarantine"]
along(q, "n", ["/obj/structure/bed", None, None], limit=6)
put(25, 97, "/obj/effect/decal/cleanable/blood/splatter")
item(22, 96, PAPER, name="quarantine notice", info="DO NOT ENTER. Patient is humming. Patient has been humming for four days without breathing.")
s = R["surgery"]
place(38, 68, "/obj/structure/machinery/optable")
place(37, 68, "/obj/structure/machinery/iv_drip")
along(s, "w", [TABLE, TABLE, "/obj/structure/reagent_dispensers/fueltank"], limit=3)
item(34, 66, "/obj/item/weapon/gun/flamer/unloaded")
item(34, 65, "/obj/item/tool/wrench")
item(34, 67, "/obj/item/imprint_repair_kit")
put(39, 66, "/obj/effect/decal/cleanable/blood/splatter")
ph = R["pharmacy"]
along(ph, "e", [RACK, RACK, "/obj/structure/closet/secure_closet/personal"], limit=5)
item(56, 70, "/obj/item/storage/firstaid/regular")
place(52, 66, TABLE)
item(52, 66, PAPER, name="crumpled note", info="If the copies come back, burn them. Bullets only put them to sleep.")
mo = R["morgue"]
along(mo, "n", ["/obj/structure/morgue", None], step=1, limit=6, dir=2)
put(25, 69, "/obj/structure/imprint_broadcaster/morgue_intercom")
for y in range(68, 74):
    put(23, y, "/obj/effect/decal/cleanable/blood/drip")
place(19, 67, "/obj/structure/closet/bodybag")
place(20, 67, TABLE)
item(20, 67, "/obj/item/storage/box/bodybags")
cs = R["cold_store"]
put(20, 61, "/obj/effect/landmark/imprint_original_body")
put(24, 61, "/obj/effect/landmark/imprint_original_body")
place(27, 63, RACK)
item(27, 63, "/obj/item/imprint_fuse", desc="A heavy ceramic cartridge fuse, tucked behind a bundle of toe tags.")
item(19, 59, "/obj/item/ammo_magazine/revolver/small")
mof = R["med_office"]
along(mof, "n", [CABINET, "/obj/structure/bookcase", None], limit=5)
place(46, 97, WTABLE)
item(46, 97, PAPER, name="triage note", info="Day six. Twelve beds, twelve patients. None of them will close their eyes. All of them are humming the same note.")
item(46, 97, "/obj/item/device/flashlight/lamp")
place(46, 96, OCHAIR, dir=1)
place(48, 93, "/obj/structure/machinery/computer/emails")
mn = R["med_north"]
along(mn, "n", ["/obj/structure/machinery/cryo_cell", None, "/obj/structure/machinery/cryo_cell"], limit=3)
put(38, 95, "/obj/effect/landmark/imprint_batch_corpse")

# --- Habitation
for i in range(1, 8):
    r = R[f"quarters_{i}"]
    x1, y1, x2, y2 = r.bbox
    place(x1, y1, "/obj/structure/bed")
    item(x1, y1, "/obj/item/bedsheet")
    place(x1 + 2, y1, "/obj/structure/bed")
    item(x1 + 2, y1, "/obj/item/bedsheet")
    place(x1, y2, LOCKER)
    place(x1 + 1, y2, LOCKER)
    place(x1 + 5, y2, WTABLE)
    item(x1 + 5, y2, "/obj/item/device/flashlight/lamp")
    place(x1 + 5, y2 - 1, CHAIR, dir=1)
    place(x2 - 1, y1, RADIATOR)
    scatter(r, "/obj/effect/decal/cleanable/dirt", 0.08)
item(70, 103, "/obj/item/clothing/suit/storage/hazardvest")
item(72, 109, "/obj/item/ammo_magazine/revolver/small")
put(70, 121, "/obj/effect/landmark/imprint_past", role="geologist")
put(72, 127, "/obj/effect/landmark/imprint_past", role="tech")
put(70, 115, "/obj/effect/decal/cleanable/blood/splatter")
put(71, 115, "/obj/effect/landmark/imprint_batch_corpse")
fam = R["family"]
place(55, 128, "/obj/structure/bed")
place(57, 128, "/obj/structure/bed")
place(60, 128, "/obj/structure/bed")
item(56, 121, "/obj/item/toy/plush/farwa")
item(59, 123, "/obj/item/toy/beach_ball")
item(61, 119, PAPER, name="drawing", info="A crayon drawing: a house, a sun, and under the ground, a big black circle with a smile. Labelled: THE HUM IS MY FRIEND.")
item(57, 125, PAPER, name="drawing", info="Seven stick figures holding hands. All of them are coloured in white.")
item(58, 125, "/obj/item/toy/crayon/red")
item(62, 126, "/obj/item/photo", name="photo", desc="A family of three in front of the hub's potted plant. Someone has scratched out the faces of the two adults.")
place(54, 119, WTABLE)
bath = R["bathroom"]
along(bath, "w", ["/obj/structure/toilet", None], limit=3, dir=4)
along(bath, "n", ["/obj/structure/sink", None], limit=4, dir=1)
along(bath, "e", ["/obj/structure/machinery/shower", None], limit=3, dir=8)
put(58, 104, "/obj/effect/decal/cleanable/blood/splatter")
lau = R["laundry"]
along(lau, "n", ["/obj/structure/machinery/washing_machine", None], limit=4)
item(60, 112, "/obj/item/clothing/head/hardhat")
mess = R["mess"]
for x in range(86, 99, 4):
    for y in (104, 108, 111):
        if place(x, y, TABLE) and place(x + 1, y, TABLE):
            place(x, y - 1, CHAIR, dir=1)
            place(x + 1, y + 1, CHAIR, dir=2)
            item(x, y, "/obj/item/trash/plate")
along(mess, "e", ["/obj/structure/machinery/vending/coffee", "/obj/structure/machinery/vending/cola", "/obj/structure/machinery/vending/snack"], limit=3)
put(90, 106, "/obj/effect/landmark/imprint_joe")
kit = R["kitchen"]
along(kit, "e", ["/obj/structure/machinery/microwave", TABLE, "/obj/structure/machinery/vending/dinnerware", TABLE, "/obj/structure/kitchenspike"], limit=5)
along(kit, "n", [TABLE, TABLE, "/obj/structure/sink"], limit=5, dir=1)
item(112, 105, "/obj/item/tool/kitchen/knife")
put(106, 106, "/obj/effect/decal/cleanable/blood/drip")
hs = R["hab_stores"]
along(hs, "n", [RACK, "/obj/structure/largecrate/random", RACK, "/obj/structure/reagent_dispensers/fueltank"], limit=6)
item(89, 120, "/obj/item/stack/cable_coil")
item(91, 120, "/obj/item/weapon/twohanded/fireaxe")
put(95, 117, "/obj/effect/imprint_memory_trigger", memory_id="quartermaster_stores", role="quartermaster")
put(97, 117, "/obj/effect/landmark/imprint_past", role="quartermaster")
item(90, 116, "/obj/item/ammo_magazine/handful/shotgun/buckshot", current_rounds=2)
hc = R["hab_closet"]
along(hc, "n", [RACK, "/obj/structure/janitorialcart", None], limit=3)
item(83, 115, "/obj/item/tool/mop")
recr = R["rec"]
along(recr, "n", ["/obj/structure/bookcase", PLANT, "/obj/structure/bookcase"], step=2, limit=5)
for x in (87, 92, 96):
    place(x, 125, WTABLE)
    place(x - 1, 125, CHAIR, dir=4)
    place(x + 1, 125, CHAIR, dir=8)
item(92, 125, "/obj/item/toy/deck")
ao = R["admin_office"]
along(ao, "w", [CABINET, CABINET, "/obj/structure/bookcase"], limit=3)
place(90, 139, WTABLE)
place(91, 139, WTABLE)
place(92, 139, WTABLE)
item(90, 139, PAPER, name="drilling order", info="FROM: Seegson Resource Division\nTO: Administrator, Kessler Deep\n\nContinue drilling. The cavity is the asset. Signed, and countersigned in a different pen by the administrator.")
item(91, 139, "/obj/item/device/flashlight/lamp/green")
place(91, 140, OCHAIR, dir=2)
place(94, 136, "/obj/structure/machinery/computer/emails")
aq = R["admin_quarters"]
place(102, 142, WTABLE)
item(102, 142, "/obj/item/imprint_fuse")
place(103, 142, WTABLE)
put(103, 142, "/obj/structure/imprint_broadcaster/habitation_tape")
item(101, 142, "/obj/item/storage/photo_album")
place(98, 143, "/obj/structure/bed")
item(98, 143, "/obj/item/bedsheet")
place(99, 143, "/obj/structure/bed")
item(99, 143, "/obj/item/bedsheet")
place(108, 142, "/obj/structure/bookcase")
place(108, 141, RADIATOR)
put(102, 138, "/obj/effect/landmark/corpsespawner/whitecollar")
put(102, 139, "/obj/effect/decal/cleanable/blood/splatter")
put(103, 138, "/obj/effect/decal/cleanable/blood")
for x, y in ((99, 138), (98, 139), (100, 137)):
    put(x, y, "/obj/effect/decal/ammo_casing")
put(104, 139, "/obj/effect/imprint_memory_trigger", memory_id="admin_quarters", role="administrator")
put(104, 140, "/obj/effect/imprint_memory_trigger", memory_id="admin_quarters", role="administrator")
put(106, 140, "/obj/effect/landmark/imprint_past", role="administrator")
item(100, 141, "/obj/item/ammo_magazine/revolver/small")

# --- Comms
bc = R["broadcast"]
along(bc, "n", [SERVER, SERVER, SENSOR, LAPTOP, None], limit=8)
place(113, 86, TABLE)
item(113, 86, "/obj/item/imprint_fuse")
place(114, 86, TABLE)
put(114, 86, "/obj/structure/imprint_broadcaster/comms_desk")
place(115, 86, "/obj/structure/machinery/computer/communications")
place(114, 85, OCHAIR, dir=1)
put(110, 84, "/obj/effect/imprint_memory_trigger", memory_id="comms_desk", role="comms")
put(111, 84, "/obj/effect/imprint_memory_trigger", memory_id="comms_desk", role="comms")
put(118, 83, "/obj/effect/landmark/imprint_past", role="comms")
put(120, 81, "/obj/effect/landmark/imprint_batch_corpse")
place(122, 88, TABLE)
item(122, 88, "/obj/item/device/radio/imprint")
tr = R["transmitter"]
put(137, 89, "/obj/structure/machinery/imprint_comms_array")
along(tr, "e", [SERVER, SERVER, None], limit=6)
along(tr, "w", [SERVER, None], limit=3)
item(135, 87, PAPER, name="transmitter checklist", info="1. Lift handset. 2. Speak. 3. The array does the rest.\n\nSomeone has added in pencil: 4. It goes with you.")
place(137, 87, CHAIR, dir=1)
sv = R["server"]
for x in range(130, 146, 3):
    for y in (62, 64, 69, 71):
        place(x, y, SERVER)
put(140, 67, "/obj/effect/landmark/imprint_joe")
item(129, 61, "/obj/item/tool/weldingtool")
item(129, 67, "/obj/item/stack/cable_coil")
op = R["operator"]
place(118, 72, "/obj/structure/bed")
item(118, 72, "/obj/item/bedsheet")
place(122, 72, LOCKER)
item(122, 72, "/obj/item/weapon/gun/shotgun/pump/unloaded")
place(122, 66, WTABLE)
item(122, 66, PAPER, name="operator's notes", info="147.3. Every night it is louder. Tonight it said my name back to me in my own voice.")
place(118, 63, RADIATOR)
put(120, 68, "/obj/effect/decal/cleanable/blood")
cst = R["comms_store"]
along(cst, "w", [RACK, RACK, "/obj/structure/largecrate/random"], limit=4)
item(106, 64, "/obj/item/ammo_magazine/flamer_tank")
item(106, 66, "/obj/item/tool/crowbar")
put(147, 76, "/obj/structure/prop/ice_colony/ground_wire")

# --- Engineering
gen = R["generator"]
for x, y in ((108, 44), (112, 44), (108, 39), (112, 39)):
    place(x, y, "/obj/structure/prop/almayer/computers/sensor_computer1")
place(117, 47, "/obj/structure/machinery/imprint_breaker/habitation")
place(116, 47, "/obj/structure/machinery/imprint_breaker/engineering")
along(gen, "s", ["/obj/structure/reagent_dispensers/fueltank", None, "/obj/structure/reagent_dispensers/watertank"], limit=3)
put(114, 41, "/obj/effect/decal/cleanable/blood/oil")
put(110, 37, "/obj/effect/decal/cleanable/blood/oil/streak")
ws = R["workshop"]
along(ws, "n", [TABLE, TABLE, RACK, None], limit=10)
item(125, 48, "/obj/item/tool/weldingtool")
item(126, 48, "/obj/item/stack/cable_coil")
item(127, 48, "/obj/item/tool/wrench")
item(129, 48, "/obj/item/tool/screwdriver")
item(130, 48, "/obj/item/tool/wirecutters")
place(132, 42, TABLE)
place(133, 42, TABLE)
item(132, 42, "/obj/item/storage/toolbox/mechanical")
put(136, 41, "/obj/effect/landmark/corpsespawner/bluecollar")
put(137, 41, "/obj/effect/decal/cleanable/blood")
put(127, 85, "/obj/effect/imprint_memory_trigger", memory_id="tech_shaft", role="tech")
est = R["eng_stores"]
along(est, "w", [RACK, "/obj/structure/largecrate/random", RACK, "/obj/structure/largecrate/supply/supplies/water"], limit=8)
along(est, "s", [RACK, None], limit=5)
item(105, 20, "/obj/item/stack/cable_coil")
item(105, 23, "/obj/item/tool/weldingtool")
item(107, 18, "/obj/item/ammo_magazine/revolver/small")
item(109, 18, "/obj/item/device/flashlight/flare")
put(112, 25, "/obj/effect/landmark/imprint_joe")
cl = R["core_lab"]
along(cl, "s", [TABLE, TABLE, None, "/obj/structure/machinery/computer/emails"], limit=6)
item(125, 26, "/obj/item/imprint_core_sample")
item(126, 26, PAPER, name="core log", info="Core 114: ice. Core 115: ice. Core 116: the drill head came back warm, and the sample was humming.")
put(132, 31, "/obj/effect/imprint_memory_trigger", memory_id="geologist_bore", role="geologist")
put(133, 31, "/obj/effect/imprint_memory_trigger", memory_id="geologist_bore", role="geologist")
bh = R["bore_head"]
for x in range(128, 146, 4):
    put(x, 15, "/obj/structure/prop/ice_colony/ground_wire")
place(127, 22, "/obj/structure/ore_box")
place(144, 22, "/obj/structure/ore_box")
item(130, 12, "/obj/item/tool/pickaxe")
for x in range(133, 140):
    put(x, 18, "/obj/effect/decal/warning_stripes", dir=1)
put(141, 13, "/obj/effect/landmark/imprint_batch_corpse")

# --- Corridors: grime, a dead worker in the shaft, a few clues.
put(54, 60, "/obj/effect/landmark/corpsespawner/bluecollar")
put(55, 60, "/obj/effect/decal/cleanable/blood")
item(116, 105, "/obj/item/tool/screwdriver")
item(61, 58, "/obj/item/stack/cable_coil")
put(80, 55, "/obj/effect/landmark/imprint_joe")
put(57, 76, "/obj/structure/sign/safety/medical") if False else None

# --- Caves: rocks, ice, a lost worker's light.
for (x, y) in [(t[0], t[1]) for t in sorted(west_cave)]:
    pass


def dress_cave(a):
    for x in range(1, W + 1):
        for y in range(1, H + 1):
            if kind[x][y] == "cave" and area[x][y] == A[a] and not objs[x][y]:
                r_ = rng.random()
                if r_ < 0.015:
                    put(x, y, "/obj/item/lightstick/red/planted" if a == "caves" else "/obj/item/lightstick/planted")
                elif r_ < 0.03:
                    put(x, y, "/obj/effect/decal/cleanable/blood/drip")


dress_cave("caves")
put(38, 36, "/obj/effect/landmark/imprint_batch_corpse")
put(160, 58, "/obj/effect/landmark/imprint_batch_corpse")
put(161, 34, "/obj/effect/landmark/imprint_joe")
put(36, 38, "/obj/item/device/flashlight")

# --- Descent
ld = R["landing"]
put(187, 26, "/obj/effect/landmark/imprint_lift_arrival")
along(ld, "s", ["/obj/structure/ore_box", None, None], limit=3)
put(183, 29, "/obj/effect/landmark/corpsespawner/bluecollar")
item(190, 30, "/obj/item/tool/pickaxe")
item(185, 22, "/obj/item/clothing/head/hardhat")
put(187, 30, "/obj/effect/imprint_memory_trigger", memory_id="anyone_bore")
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
for y in (64, 65, 66):
    put(206, y, "/obj/effect/imprint_geometry_loop", loop_id="w_hab_corr", loops=2)
put(202, 65, "/obj/effect/landmark/imprint_loop_target", loop_id="w_hab_corr")
item(204, 64, PAPER, name="note", info="If you are reading this for the third time, keep walking. Do not turn round. It is not further than it looks.")
item(205, 66, "/obj/item/clothing/head/hardhat")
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
item(229, 57, PAPER, name="print schedule",
     info="PRINT LOT B-08<br>Templates captured: 7 of 7 (captured this morning, from B-07)<br>Status: WAITING<br><br>Print begins when B-07 is no longer coherent.")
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
item(212, 88, PAPER, name="lesson", info="Today we will learn about the Hum. The Hum is very old. The Hum is lonely. The Hum would like to come up and see us.")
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
item(233, 99, PAPER, name="the names",
     info="The names of the ones who went down, kept here so somebody remembers them.<br><br>The administrator. The medic. The technician. "
          "The security officer. The comms officer. The geologist. And the quartermaster, who went first, and is still waiting for the rest of us.")
for (x, y) in ((224, 92), (230, 92), (224, 105), (230, 105)):
    item(x, y, CANDLE)
put(232, 99, "/obj/effect/landmark/imprint_batch_corpse")
variant(wch, "chapel")

put(212, 116, "/obj/structure/bed/chair", dir=2)
put(212, 116, "/obj/effect/landmark/imprint_quartermaster_spot")
for (x, y) in ((210, 92), (211, 92), (209, 92)):
    if kind[x][y] == "void":
        put(x, y, "/obj/effect/imprint_scene_trigger")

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

place(55, 77, "/obj/structure/machinery/imprint_breaker/medical")
place(107, 77, "/obj/structure/machinery/imprint_breaker/comms")
item(90, 128, "/obj/item/ammo_magazine/revolver/small")

# --- Generic furnishing: line the walls of every room by theme, lightly, after the hand-placed pieces.
PALETTE = {
    "med": [CABINET, "/obj/structure/closet/secure_closet/medical1", "/obj/structure/machinery/iv_drip", TABLE, RACK, PLANT],
    "morgue": ["/obj/structure/closet/bodybag", TABLE, RACK],
    "lab": [SERVER, SENSOR, TABLE, CABINET, "/obj/structure/prop/almayer/computers/sensor_computer2"],
    "hab": [LOCKER, WTABLE, PLANT, "/obj/structure/bookcase", RADIATOR, "/obj/structure/closet/cabinet"],
    "admin": [CABINET, "/obj/structure/bookcase", PLANT],
    "comms": [SERVER, SENSOR, "/obj/structure/prop/almayer/computers/sensor_computer3", RACK, TABLE],
    "eng": [RACK, "/obj/structure/closet/toolcloset", "/obj/structure/closet/crate", "/obj/structure/largecrate/random", SENSOR,
            "/obj/structure/reagent_dispensers/watertank"],
    "hub": [PLANT, "/obj/structure/machinery/vending/cigarette", CHAIR],
    "corr": ["/obj/structure/closet/emcloset", "/obj/structure/closet/firecloset", PLANT, RADIATOR],
}
CLOSET_JUNK = [RACK, "/obj/structure/closet/crate", "/obj/structure/largecrate/random", "/obj/structure/closet/emcloset",
               "/obj/structure/closet/toolcloset", "/obj/structure/janitorialcart", "/obj/structure/largecrate/supply/supplies/flares",
               "/obj/structure/machinery/space_heater"]
for r in list(rooms.values()):
    if r.a in ("safe", "maint", "lift", "void", "hollow", "descent", "memory", "caves"):
        continue
    if r.name.startswith("closet"):
        junk = list(CLOSET_JUNK)
        rng.shuffle(junk)
        for side in ("n", "w", "e"):
            along(r, side, junk, step=1, limit=rng.randint(1, 3))
        scatter(r, "/obj/effect/decal/cleanable/cobweb", 0.05)
        scatter(r, "/obj/effect/decal/cleanable/blood/oil", 0.04)
        if rng.random() < 0.35:
            anywhere(r, rng.choice(["/obj/item/stack/cable_coil", "/obj/item/tool/wrench", "/obj/item/device/flashlight/flare",
                                    "/obj/item/tool/crowbar", "/obj/item/tool/extinguisher"]))
        continue
    pal = PALETTE.get(r.a)
    if not pal:
        continue
    corridor = r.name.endswith("corr") or r.name == "eng_link"
    for side in ("n", "s", "e", "w"):
        tiles = wall_side(r, side)
        for (x, y) in tiles:
            if rng.random() < (0.05 if corridor else 0.22) and free(x, y) and not by_door(x, y):
                # keep 3-wide corridors passable: only one object per cross-section
                if corridor and any(free(x + ox, y + oy) is False for ox, oy in ((0, 1), (0, -1), (1, 0), (-1, 0))
                                    if kind[x + ox][y + oy] == "room"):
                    continue
                put(x, y, rng.choice(pal))

# --- Islands: something in the middle of every big room.
ISLAND = {
    "med": [(TABLE, TABLE), (CHAIR, CHAIR)],
    "lab": [(TABLE, SENSOR), (OCHAIR, None)],
    "comms": [(SERVER, SERVER, SERVER), (SERVER, SERVER, SERVER)],
    "eng": [("/obj/structure/largecrate/random", "/obj/structure/closet/crate"), ("/obj/structure/largecrate/random", None)],
    "hab": [(WTABLE, WTABLE), (CHAIR, CHAIR)],
    "admin": [(WTABLE, WTABLE), (OCHAIR, None)],
}
for r in list(rooms.values()):
    pattern = ISLAND.get(r.a)
    if not pattern or r.name.startswith("closet") or r.name.endswith("corr"):
        continue
    x1, y1, x2, y2 = r.bbox
    if x2 - x1 < 9 or y2 - y1 < 8:
        continue
    for (cx, cy) in ((x1 + (x2 - x1) // 3, (y1 + y2) // 2), (x1 + 2 * (x2 - x1) // 3, (y1 + y2) // 2)):
        cells = [(cx + i, cy - j, p_) for j, row in enumerate(pattern) for i, p_ in enumerate(row) if p_]
        if all(free(x, y) and not by_door(x, y) and (x, y) in r.tiles for x, y, _ in cells):
            for x, y, p_ in cells:
                put(x, y, p_, **({"dir": 1} if "chair" in p_ else {}))

# --- Signs on walls beside key doors.


def sign_by(x, y, path):
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        if kind[x + dx][y + dy] == "wall" and not objs[x + dx][y + dy]:
            put(x + dx, y + dy, path)
            return
    warnings.append(f"no wall for sign by {x},{y}")


for (x, y, p) in ((80, 49, "cryo"), (57, 76, "medical"), (105, 76, "restrictedarea"), (80, 96, "bulkhead_door"),
                  (104, 51, "hazard"), (72, 56, "maint"), (46, 66, "maint"), (114, 68, "maint"), (108, 59, "maint"),
                  (108, 117, "maint"), (116, 91, "maint"), (23, 74, "fridge"), (127, 86, "terminal"),
                  (82, 58, "restrictedarea"), (55, 37, "hazard"), (151, 76, "hazard"), (149, 17, "hazard"),
                  (112, 49, "high_voltage"), (94, 114, "storage")):
    sign_by(x, y, "/obj/structure/sign/safety/" + p)

# --- Vents and grime everywhere indoors.
for r in rooms.values():
    if r.a in ("maint",):
        scatter(r, "/obj/effect/decal/cleanable/cobweb", 0.04)
        continue
    if len(r.tiles) >= 20 and r.a != "safe":
        anywhere(r, "/obj/structure/pipes/vents/pump")
        anywhere(r, "/obj/structure/pipes/vents/scrubber")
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
