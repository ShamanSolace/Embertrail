#!/usr/bin/env python3
"""Author the slice maps and actor placements. Outputs data/*.map and data/actors.json."""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "data"

SOLIDS = set("YTHRSD*kKog~fi")


def blank(w, h, ch="."):
    return [[ch for _ in range(w)] for _ in range(h)]


def put(g, x, y, s):
    for i, ch in enumerate(s):
        if 0 <= x + i < len(g[0]) and 0 <= y < len(g):
            g[y][x + i] = ch


def block(g, x, y, w, h, ch):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if 0 <= xx < len(g[0]) and 0 <= yy < len(g):
                g[yy][xx] = ch


def border(g, ch="Y"):
    h, w = len(g), len(g[0])
    for x in range(w):
        g[0][x] = ch
        g[h - 1][x] = ch
    for y in range(h):
        g[y][0] = ch
        g[y][w - 1] = ch


def carve_path(g, points, width, ch):
    w = len(g[0])
    h = len(g)
    half = width // 2
    for y, cx in points:
        for x in range(cx - half, cx + half + 1):
            if 0 <= x < w and 0 <= y < h:
                g[y][x] = ch


def rows_of(g):
    return ["".join(r) for r in g]


def flood(g, sx, sy):
    h, w = len(g), len(g[0])
    seen = set()
    stack = [(sx, sy)]
    while stack:
        x, y = stack.pop()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h):
            continue
        if g[y][x] in SOLIDS:
            continue
        seen.add((x, y))
        stack.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    return seen


def reachable_neighbor(seen, g, x, y):
    if g[y][x] not in SOLIDS and (x, y) in seen:
        return True
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)):
        p = (x + dx, y + dy)
        if p in seen:
            return True
    return False


def build_town():
    w, h = 36, 22
    g = blank(w, h, ".")
    border(g, "Y")
    # houses along the north, three of them, with yards
    for hx in (2, 12, 26):
        block(g, hx, 1, 8, 1, "R")
        block(g, hx, 2, 8, 2, "H")
        g[3][hx + 3] = "D"
        g[3][hx + 4] = "D"
    # shrine west
    block(g, 2, 6, 3, 3, "*")
    g[7][3] = "*"
    # great tree
    block(g, 14, 6, 4, 2, "Y")
    g[8][15] = "T"
    g[8][16] = "T"
    # stalls east
    block(g, 24, 7, 5, 2, "S")
    # fire
    g[11][15] = "f"
    g[11][16] = "f"
    # lanterns
    g[13][8] = "L"
    g[13][28] = "L"
    g[9][21] = "L"
    # herbs / open square stays grass
    # cobble avenue to the south gate
    for y in range(15, 19):
        for x in range(15, 21):
            g[y][x] = "="
    # gate posts
    g[18][14] = "g"
    g[18][21] = "g"
    # open the canopy at the gate and mark the exit
    for y in (20, 21):
        for x in range(15, 21):
            g[y][x] = "."
    g[20][17] = "+"
    g[20][18] = "+"
    g[21][17] = "+"
    g[21][18] = "+"
    # a few rocks and a water trough that do not seal the square
    g[9][10] = "o"
    g[14][30] = "o"
    g[5][22] = "~"
    g[5][23] = "~"
    return g


def build_road():
    w, h = 20, 46
    g = blank(w, h, ".")
    # wooded shoulders. South opens into dead trees and cracked ground.
    for y in range(h):
        shoulder = "Y" if y < 18 else "K"
        for x in (0, 1, w - 2, w - 1):
            g[y][x] = shoulder
        if y > 30 and y % 3 == 0:
            g[y][2] = "o"
            g[y][w - 3] = "K"
        if 18 <= y < 30 and y % 4 == 0:
            g[y][2] = "K"
    # a path that bends, three tiles wide
    points = []
    for y in range(h):
        if y < 14:
            cx = 7
        elif y < 26:
            cx = 7 + (y - 14) // 3
        else:
            cx = 11
        points.append((y, cx))
        ch = "," if y < 28 else "x"
        for x in range(cx - 1, cx + 2):
            if 0 <= x < w:
                g[y][x] = ch
    # north exit back to town
    for x in range(6, 10):
        g[0][x] = "+"
    # drowned pit just off the path
    g[10][5] = "p"
    g[10][4] = "p"
    # cairn beside the bend, not on the path
    block(g, 14, 20, 2, 2, "k")
    # sign before the cracked reach
    g[30][8] = "i"
    # a rock near the end so the road feels finished, path stays open
    g[44][14] = "o"
    g[45][0] = "K"
    return g


def main():
    town = build_town()
    road = build_road()
    town_rows = rows_of(town)
    road_rows = rows_of(road)
    for name, rows in ("brindle", town_rows), ("south_road", road_rows):
        w = len(rows[0])
        assert all(len(r) == w for r in rows), name
        (ROOT / f"{name}.map").write_text("\n".join(rows) + "\n")
    old = ROOT / "hearthfen.map"
    if old.exists():
        old.unlink()

    # placements, then prove the player can walk to each of them
    town_people = [
        {"id": "bresk", "name": "Auntie Bresk", "sprite": "npc_bresk", "x": 15, "y": 16},
        {"id": "linnet", "name": "Linnet Cairn", "sprite": "rival", "x": 20, "y": 16},
        {"id": "nim", "name": "Nim", "sprite": "npc_nim", "x": 6, "y": 8},
        {"id": "pell", "name": "Pell", "sprite": "npc_pell", "x": 23, "y": 9},
        {"id": "ossa", "name": "Ossa", "sprite": "npc_ossa", "x": 18, "y": 12},
        {"id": "tavi", "name": "Tavi", "sprite": "npc_tavi", "x": 11, "y": 13},
        {"id": "shrine", "name": "Tree shrine", "sprite": "", "x": 5, "y": 7},
        {"id": "fire", "name": "Hearth", "sprite": "fire", "anim": "fire_ring", "x": 16, "y": 11},
        {"id": "sky", "name": "The sky", "sprite": "", "x": 20, "y": 10},
    ]
    road_people = [
        {"id": "pit", "name": "Drowned pit", "sprite": "", "x": 5, "y": 10},
        {"id": "elder", "name": "Camp elder", "sprite": "npc_elder", "x": 12, "y": 13},
        {"id": "healer", "name": "Camp healer", "sprite": "npc_healer", "x": 15, "y": 13},
        {"id": "campfire", "name": "Camp fire", "sprite": "fire", "anim": "campfire", "x": 13, "y": 12},
        {"id": "linnet", "name": "Linnet Cairn", "sprite": "rival", "x": 11, "y": 14},
        {"id": "cache", "name": "Mid-road Cairn", "sprite": "cairn", "x": 14, "y": 20},
        {"id": "sign", "name": "Southern Road", "sprite": "", "x": 8, "y": 30},
        {"id": "bram", "name": "Bram", "sprite": "npc_bram", "x": 9, "y": 36},
        {"id": "edrun", "name": "Edrun", "sprite": "ghoul", "x": 11, "y": 40},
    ]
    actors = {
        "brindle": {
            "title": "Brindle Hollow",
            "atlas": "town",
            "spawns": {"default": [18, 14], "from_road": [18, 16]},
            "people": town_people,
        },
        "south_road": {
            "title": "The South Road",
            "atlas": "route",
            "spawns": {"north": [7, 2], "cairn": [11, 22], "past_cairn": [11, 32]},
            "dusk_row": 16,
            "night_row": 29,
            "people": road_people,
        },
    }

    def check(g, people, spawn):
        seen = flood(g, spawn[0], spawn[1])
        assert (spawn[0], spawn[1]) in seen, spawn
        for p in people:
            assert reachable_neighbor(seen, g, p["x"], p["y"]), p["id"]
        return len(seen)

    print("town reach", check(town, town_people, actors["brindle"]["spawns"]["default"]))
    print("town from road", check(town, town_people, actors["brindle"]["spawns"]["from_road"]))
    print("road reach", check(road, road_people, actors["south_road"]["spawns"]["north"]))
    print("cairn spawn", check(road, road_people, actors["south_road"]["spawns"]["cairn"]))
    # exits are walkable from spawn
    ts = flood(town, 18, 14)
    assert (17, 20) in ts
    rs = flood(road, 7, 2)
    assert (7, 0) in rs
    assert (11, 40) in rs
    assert (12, 13) in rs and (15, 13) in rs

    (ROOT / "actors.json").write_text(json.dumps(actors, indent=2) + "\n")
    print("TOWN")
    for i, r in enumerate(town_rows):
        print(f"{i:02d} {r}")
    print("ROAD")
    for i, r in enumerate(road_rows):
        print(f"{i:02d} {r}")
    print("ok")


if __name__ == "__main__":
    main()
