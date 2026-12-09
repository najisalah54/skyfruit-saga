# Dresses the bare stretches of Cloudhaven's rim: run from the UEFN editor's Python, after place_wilds.py.
# Walks the edge line; wherever nothing stands within 45 m inland, it plants a loose clump of trees and a
# few flower patches 15-75 m in from the edge. Occupied cells, zones and steep ground are skipped.
import math
import random
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Wilds/place_wilds.py').read())

RIM = WILDS + '/RimTrees'
EDGE = 'C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_edge.csv'


def rim_trees(seed=12):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(RIM):
            ES.destroy_actor(a)
    rng = random.Random(seed)
    H = Heights()
    occ = occupied()
    grid = {}
    for a in ES.get_all_level_actors():
        f = str(a.get_folder_path())
        if f.startswith('Cloudhaven') and 'CliffRocks' not in f and 'Cloud' not in f.split('/')[-1] and 'Islets' not in f:
            p = a.get_actor_location()
            grid.setdefault((int(p.x // 3000), int(p.y // 3000)), []).append((p.x, p.y))

    def count(cx, cy, r):
        n = 0
        for i in range(int((cx - r) // 3000), int((cx + r) // 3000) + 1):
            for j in range(int((cy - r) // 3000), int((cy + r) // 3000) + 1):
                n += sum(1 for x, y in grid.get((i, j), ()) if (x - cx) ** 2 + (y - cy) ** 2 < r * r)
        return n

    trees = flowers = 0
    for line in open(EDGE).read().split():
        x, y, z, yaw = [float(v) for v in line.split(',')]
        y -= 300000.0
        ox, oy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        if count(x - ox * 4500, y - oy * 4500, 4500.0) > 1:
            continue
        for _ in range(rng.randint(2, 4)):
            d, s = rng.uniform(1500, 7500), rng.uniform(-1100, 1100)
            tx, ty = x - ox * d - oy * s, y - oy * d + ox * s
            if not is_free(H, occ, tx, ty, margin=900.0, max_slope=0.35):
                continue
            path, lo, hi = rng.choice(BLOOM if rng.random() < 0.3 else BROAD)
            put(path, tx, ty, H.at(tx, ty) - 25, rng.uniform(0, 360), rng.uniform(lo, hi), RIM)
            trees += 1
        for _ in range(rng.randint(1, 3)):
            d, s = rng.uniform(1200, 6000), rng.uniform(-1100, 1100)
            tx, ty = x - ox * d - oy * s, y - oy * d + ox * s
            if not is_free(H, occ, tx, ty, margin=600.0, max_slope=0.4):
                continue
            for _ in range(rng.randint(3, 6)):
                fx, fy = tx + rng.uniform(-260, 260), ty + rng.uniform(-260, 260)
                g = H.at(fx, fy)
                if g is None:
                    continue
                path, lo, hi = rng.choice(FLOWERS)
                put(path, fx, fy, g - 4, rng.uniform(0, 360), rng.uniform(lo, hi), RIM)
                flowers += 1
    return {'trees': trees, 'flowers': flowers}


PEAK = WILDS + '/PeakTrees'


def peak_trees(seed=14, cell=4000.0, tries=14):
    # The mountain's rock faces are empty for 200 m at a stretch: put pines on whatever ledges are flat enough.
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(PEAK):
            ES.destroy_actor(a)
    rng = random.Random(seed)
    H = Heights()
    have = set()
    for a in ES.get_all_level_actors():
        f = str(a.get_folder_path())
        if f.startswith('Cloudhaven') and 'CliffRocks' not in f and 'Islets' not in f and 'Clouds' not in f:
            p = a.get_actor_location()
            have.add((int(p.x // cell), int(p.y // cell)))
    n = 0
    for ci in range(int(OX // cell), int((OX + RX * STEP) // cell) + 1):
        for cj in range(int(OY // cell), int((OY + RY * STEP) // cell) + 1):
            if any((ci + a, cj + b) in have for a in (-1, 0, 1) for b in (-1, 0, 1)):
                continue
            for _ in range(tries):
                x, y = (ci + rng.random()) * cell, (cj + rng.random()) * cell
                z = H.at(x, y)
                if z is None or z < 19600:
                    continue
                around = [H.at(x + dx, y + dy) for dx, dy in ((500, 0), (-500, 0), (0, 500), (0, -500))]
                if any(q is None or abs(q - z) > 230 for q in around):
                    continue
                path, lo, hi = rng.choice(PINES)
                put(path, x, y, z - 30, rng.uniform(0, 360), rng.uniform(lo, hi), PEAK)
                n += 1
    return n
