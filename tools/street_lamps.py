#!/usr/bin/env python3
# Writes data/street_lamps.json (x, z, which way the arm reaches) from data/night_map.json: run it again if the map changes
import json
import math
import re

CELL = 24
STEP = 4  # Metres between the points tried
HALF_STREET = (6, 17)  # From its middle to the nearest wall
KERB = 2.4  # From the wall
APART = 20
AREA = (-770, 150, -200, 300)
SHOPS = tuple(map(float, re.search(r"MIDDLE := Vector2\((.*?), (.*?)\)", open("night/drowned_street.gd").read()).groups()))
TEMPLE = tuple(map(float, re.search(r"TEMPLE := Vector2\((.*?), (.*?)\)", open("night/night_landmarks.gd").read()).groups()))
KEPT_CLEAR = [(SHOPS, 54), (TEMPLE, 44)]  # DrownedStreet has lamps of its own, and the temple's yard has lanterns

buildings = [b["shape"] for b in json.load(open("data/night_map.json"))["buildings"]]
near_walls, near_shapes = {}, {}


def cells(points, margin):
    xs, zs = zip(*points)
    for x in range(int(min(xs) // CELL) - margin, int(max(xs) // CELL) + margin + 1):
        for z in range(int(min(zs) // CELL) - margin, int(max(zs) // CELL) + margin + 1):
            yield x, z


for shape in buildings:
    for cell in cells(shape, 0):
        near_shapes.setdefault(cell, []).append(shape)
    for wall in zip(shape, shape[1:] + shape[:1]):
        for cell in cells(wall, 1):
            near_walls.setdefault(cell, []).append(wall)


def cell_of(p):
    return int(p[0] // CELL), int(p[1] // CELL)


def nearest_wall(p):
    best = math.inf, None
    for a, b in near_walls.get(cell_of(p), []):
        dx, dz = b[0] - a[0], b[1] - a[1]
        t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / (dx * dx + dz * dz or 1e-9)))
        on = a[0] + t * dx, a[1] + t * dz
        best = min(best, (math.dist(p, on), on))
    return best


def is_indoors(p):
    for shape in near_shapes.get(cell_of(p), []):
        inside = False
        for a, b in zip(shape, shape[1:] + shape[:1]):
            if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]:
                inside = not inside
        if inside:
            return True
    return False


# Away from the nearest wall until another is as near
def middle_of_the_street(p, room, wall):
    for _ in range(24):
        on = p[0] + (p[0] - wall[0]) / room * 0.5, p[1] + (p[1] - wall[1]) / room * 0.5
        further, other = nearest_wall(on)
        if further <= room + 0.2 or other is None:
            break
        p, room, wall = on, further, other
    return p, room, wall


lamps = []
for x in range(AREA[0], AREA[1], STEP):
    for z in range(AREA[2], AREA[3], STEP):
        if any(math.dist((x, z), at) < reach for at, reach in KEPT_CLEAR) or is_indoors((x, z)):
            continue
        room, wall = nearest_wall((x, z))
        if not 4 <= room < 18:
            continue
        p, room, wall = middle_of_the_street((x, z), room, wall)
        if not HALF_STREET[0] <= room <= HALF_STREET[1]:
            continue
        out = (p[0] - wall[0]) / room, (p[1] - wall[1]) / room
        at = wall[0] + out[0] * KERB, wall[1] + out[1] * KERB
        if not is_indoors(at) and nearest_wall(at)[0] > KERB - 0.1 and all(math.dist(at, other[:2]) > APART for other in lamps):
            lamps.append([round(at[0], 1), round(at[1], 1), round(math.atan2(out[1], out[0]), 2)])

json.dump(lamps, open("data/street_lamps.json", "w"), separators=(",", ":"))
print(len(lamps), "lamps")
