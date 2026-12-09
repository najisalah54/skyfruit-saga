# The Heartlands (Cloudhaven, everything between the zones): run from the UEFN editor's Python.
#   - gravel roads with lamp posts that link Harbour Town, the fields, Whisperwood, the shipyard and Cannon Point;
#   - groves of oak, beech, maple and pine on the open grass, flower meadows, shrubs and mossy stones;
#   - landmarks: a watchtower at the crossroads, a ruined keep in the south-east and a ring of standing stones.
# Nothing is placed near what the other builders made: every 30 m cell that already holds an actor is skipped.
exec(open('C:/Users/najis/frot/repo/Art/Sky/place_sky_cannon.py', encoding='utf-8-sig').read())

WILDS = 'Cloudhaven/Heartlands'
CELL = 3000.0
_TT = '/Hermes/Foliage/Trees/'
BROAD = [(_TT + 'White_Oak/Blueprints/BP_Hermes_WhiteOak_Tree_A', 0.8, 1.15), (_TT + 'White_Oak/Blueprints/BP_Hermes_WhiteOak_Tree_C', 0.8, 1.15),
         (_TT + 'Beech/Blueprints/BP_Hermes_Beech_Tree_A', 0.9, 1.3), (_TT + 'Beech/Blueprints/BP_Hermes_Beech_Tree_B', 0.9, 1.3),
         (_TT + 'Maple/Blueprints/BP_Hermes_Maple_Tree_A_A', 0.9, 1.3), (_TT + 'Maple/Blueprints/BP_Hermes_Maple_Tree_A_B', 0.9, 1.3)]
BLOOM = [(_TT + 'Cherry_Blossom/Blueprints/BP_Hermes_CherryBlossom_Tree_A', 0.7, 0.95), (_TT + 'Katsura/Blueprints/BP_Hermes_Katsura_Tree_A', 0.8, 1.05)]
_SDP = '/Hermes/Foliage/SDP_Plants/'
FLOWERS = [(_SDP + 'BP_SDP_JacobsLadder_' + s, 1.3, 1.9) for s in 'ABCD']
# Roads, in map px. The crossroads is where the first three meet.
CROSS = (520, 470)
ROADS = [[(432, 612), (455, 560), (490, 510), CROSS, (560, 440), (605, 415), (642, 398)],        # town to the shipyard
         [CROSS, (508, 420), (496, 365), (498, 312)],                                           # north to Whisperwood
         [(372, 522), (420, 505), (470, 485), CROSS],                                           # the fields
         [(722, 332), (738, 290), (748, 250), None],                                            # shipyard to Cannon Point
         [(648, 242), (690, 228), (725, 215), None],                                            # Whisperwood to Cannon Point
         [CROSS, (570, 520), (630, 560), (690, 610)]]                                           # south-east to the keep
ROAD_HALF, ROAD_FEATHER_CM = 260.0, 220.0
LAMP_EVERY = 5200.0
TOWER = '/Knights_Bound/SetupAssets/PID_CP_Knights_L_Watchtower_a'     # 2525 x 3309 x 2508, centre (-927, 1752)
TOWER_MID = (-927.0, 1752.0)
TOWER_PX = (536, 486)
KEEP = '/CR_Legacy/Playsets/PID_CP_Fort_M_RuinedFortress_a'            # 1788 x 2034 x 1570, centre (-521, 626)
KEEP_MID = (-521.0, 626.0)
KEEP_PX = (700, 622)
RING_PX = (610, 505)
MONOLITH = 'FNEC_Hermes_Cliff_Default_Large_B_A_NoRVT'                 # 2871 x 2446 x 4033, pivot on top
ALTAR = 'FNEC_Hermes_Cliff_Default_Large_A_A_NoRVT'


def fort_px():
    ex, ey, ez, yaw = edge_points()[EDGE_AT]
    return to_px(ex - math.cos(math.radians(yaw)) * (FORT_IN + 3900), ey - math.sin(math.radians(yaw)) * (FORT_IN + 3900))


def road_lines():
    end = fort_px()
    out = []
    for r in ROADS:
        pts = [world(*(p if p else end)) for p in r]
        line = []
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            n = max(1, int(math.hypot(x2 - x1, y2 - y1) / 250.0))
            for k in range(n):
                t = k / float(n)
                # A slow sideways wobble, so the road is not ruler straight.
                w = (vnoise((x1 + (x2 - x1) * t) / 4000.0, (y1 + (y2 - y1) * t) / 4000.0, 31) - 0.5) * 700.0
                L = math.hypot(x2 - x1, y2 - y1)
                line.append((x1 + (x2 - x1) * t - (y2 - y1) / L * w, y1 + (y2 - y1) * t + (x2 - x1) / L * w))
        line.append(pts[-1])
        out.append(line)
    return out


class Near(object):
    # Distance to the nearest of a set of points, through a coarse hash grid.
    def __init__(self, pts, cell=2000.0):
        self.cell, self.g = cell, {}
        for x, y in pts:
            self.g.setdefault((int(x // cell), int(y // cell)), []).append((x, y))

    def dist(self, x, y, reach=1):
        best = 1e9
        ci, cj = int(x // self.cell), int(y // self.cell)
        for i in range(ci - reach, ci + reach + 1):
            for j in range(cj - reach, cj + reach + 1):
                for a, b in self.g.get((i, j), ()):
                    best = min(best, math.hypot(x - a, y - b))
        return best


def occupied():
    cells = set()
    for a in ES.get_all_level_actors():
        f = str(a.get_folder_path())
        if f.startswith('Cloudhaven') and not f.startswith(WILDS) and 'CliffRocks' not in f and 'Islets' not in f:
            p = a.get_actor_location()
            ci, cj = int(p.x // CELL), int(p.y // CELL)
            for i in (-1, 0, 1):
                for j in (-1, 0, 1):
                    cells.add((ci + i, cj + j))
    return cells


def is_free(H, occ, x, y, margin=2500.0, max_slope=0.4):
    if (int(x // CELL), int(y // CELL)) in occ:
        return False
    for dx, dy in ((0, 0), (margin, 0), (-margin, 0), (0, margin), (0, -margin)):
        z = H.at(x + dx, y + dy)
        if z is None or z < 19600:
            return False
    px, py = to_px(x, y)
    if in_poly(ZONE, px, py) or in_poly(CZONE, px, py):
        return False
    g = H.grad(x, y)
    return math.hypot(g[0], g[1]) < max_slope


def paint_roads(lines):
    wts = {}
    reach = int((ROAD_HALF + ROAD_FEATHER_CM) / STEP) + 1
    for line in lines:
        for x, y in line:
            ci, cj = int(round((x - OX) / STEP)), int(round((y - OY) / STEP))
            for j in range(cj - reach, cj + reach + 1):
                for i in range(ci - reach, ci + reach + 1):
                    if 0 <= i < RX and 0 <= j < RY:
                        d = math.hypot(OX + i * STEP - x, OY + j * STEP - y)
                        w = 1 - smooth((d - ROAD_HALF) / ROAD_FEATHER_CM)
                        if w > 0.05:
                            k = j * RX + i
                            wts[k] = max(wts.get(k, 0.0), w)
    old = LSE.get_weightmap_data(LAND, 'Layer', GRAVEL)
    merged = list(old)
    for k, w in wts.items():
        merged[k] = max(merged[k], w)       # shared layer: only ever raise
    LSE.set_weightmap_data(LAND, 'Layer', GRAVEL, merged)
    return len(wts)


def lamps(H, occ, lines):
    n = 0
    for line in lines:
        run, side = LAMP_EVERY * 0.5, 1
        for (x1, y1), (x2, y2) in zip(line, line[1:]):
            L = math.hypot(x2 - x1, y2 - y1)
            run += L
            if run >= LAMP_EVERY and L > 1:
                run = 0.0
                x, y = x1 - (y2 - y1) / L * 420 * side, y1 + (x2 - x1) / L * 420 * side
                side = -side
                if is_free(H, occ, x, y, 600.0, 0.6):
                    put(LIGHTPOST, x, y, H.at(x, y) - 5, math.degrees(math.atan2(y2 - y1, x2 - x1)), None, WILDS + '/Lamps')
                    n += 1
    return n


def bbox():
    x0, y0 = world(880, 840)
    x1, y1 = world(60, 80)
    return min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1)


def groves(H, occ, roads, sites, rng, step=2100.0):
    xa, xb, ya, yb = bbox()
    n = 0
    x = xa
    while x < xb:
        y = ya
        while y < yb:
            tx, ty = x + rng.uniform(-800, 800), y + rng.uniform(-800, 800)
            y += step
            g = vnoise(tx / 11000.0, ty / 11000.0, 5) * 0.7 + vnoise(tx / 3500.0, ty / 3500.0, 6) * 0.3
            if g < 0.56 and rng.random() > 0.035:
                continue        # outside a grove: only the odd lone tree
            if not is_free(H, occ, tx, ty) or roads.dist(tx, ty) < 900 or sites.dist(tx, ty, 2) < 3600:
                continue
            kind = vnoise(tx / 16000.0, ty / 16000.0, 9)
            lst = PINES if kind > 0.62 else (BLOOM if kind < 0.2 and rng.random() < 0.5 else BROAD)
            path, lo, hi = rng.choice(lst)
            put(path, tx, ty, H.at(tx, ty) - 25, rng.uniform(0, 360), rng.uniform(lo, hi), WILDS + '/Trees')
            n += 1
        x += step
    return n


def meadows(H, occ, roads, sites, rng, patches=150):
    xa, xb, ya, yb = bbox()
    n, made, tries = 0, 0, 0
    while made < patches and tries < patches * 60:
        tries += 1
        cx, cy = rng.uniform(xa, xb), rng.uniform(ya, yb)
        if not is_free(H, occ, cx, cy) or sites.dist(cx, cy, 2) < 2600:
            continue
        made += 1
        kind = rng.random()
        lst, count, spread, folder = ((FLOWERS, 7, 700, 'Flowers') if kind < 0.5 else
                                      (SHRUBS, 4, 600, 'Shrubs') if kind < 0.8 else (STONES, 3, 500, 'Stones'))
        for k in range(count):
            a, r = rng.uniform(0, 2 * math.pi), spread * math.sqrt(rng.random())
            x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
            if not is_free(H, occ, x, y, 400.0, 0.6) or roads.dist(x, y) < 420:
                continue
            path, lo, hi = rng.choice(lst)
            put(path, x, y, H.at(x, y) - 12, rng.uniform(0, 360), rng.uniform(lo, hi), WILDS + '/' + folder)
            n += 1
    return n


def flatten(cx, cy, radius, feather):
    o = array('f')
    with open(BIN, 'rb') as f:
        o.frombytes(f.read())
    h = LSE.get_heightmap_data(LAND, 'Layer')
    ci, cj = int(round((cx - OX) / STEP)), int(round((cy - OY) / STEP))
    level = o[cj * RX + ci]
    n = int((radius + feather) / STEP) + 1
    for j in range(max(0, cj - n), min(RY, cj + n + 1)):
        for i in range(max(0, ci - n), min(RX, ci + n + 1)):
            w = 1 - smooth((math.hypot(OX + i * STEP - cx, OY + j * STEP - cy) - radius) / feather)
            if w > 0:
                k = j * RX + i
                h[k] = o[k] + (level - o[k]) * w
    LSE.set_heightmap_data(LAND, 'Layer', h)
    return level


async def landmark(path, mid, px, yaw, label, radius):
    cx, cy = world(*px)
    level = flatten(cx, cy, radius, 2200.0)
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    new = await add_prefab(path, cx - (mid[0] * c - mid[1] * s), cy - (mid[0] * s + mid[1] * c), level - 15, yaw, label,
                           WILDS + '/' + label)
    return len(new)


def stone_ring(rng):
    cx, cy = world(*RING_PX)
    level = flatten(cx, cy, 2400.0, 2000.0)
    mono = unreal.load_object(None, _F + MONOLITH + '.' + MONOLITH + '_C')
    altar = unreal.load_object(None, _F + ALTAR + '.' + ALTAR + '_C')
    n = 0
    for k in range(9):
        if k == 0:
            continue            # the gap: the way in
        a = math.radians(k * 40.0)
        sc = rng.uniform(0.12, 0.16)
        tall = 4033 * sc * rng.uniform(1.15, 1.45)
        m = ES.spawn_actor_from_class(mono, unreal.Vector(cx + math.cos(a) * 1500, cy + math.sin(a) * 1500, level + tall - 60),
                                      unreal.Rotator(rng.uniform(-4, 4), rng.uniform(-4, 4), math.degrees(a) + rng.uniform(-20, 20)))
        m.set_actor_scale3d(unreal.Vector(sc, sc, tall / 4033.0))
        m.set_folder_path(WILDS + '/StoneRing')
        n += 1
    b = ES.spawn_actor_from_class(altar, unreal.Vector(cx, cy, level + 130), unreal.Rotator(0, 0, rng.uniform(0, 360)))
    b.set_actor_scale3d(unreal.Vector(0.11, 0.11, 0.1))
    b.set_folder_path(WILDS + '/StoneRing')
    for k in range(10):
        a, r = rng.uniform(0, 2 * math.pi), rng.uniform(600, 2300)
        path, lo, hi = rng.choice(FLOWERS)
        put(path, cx + math.cos(a) * r, cy + math.sin(a) * r, level - 10, rng.uniform(0, 360), rng.uniform(lo, hi), WILDS + '/StoneRing')
    return n + 11


async def main_wilds(seed=8, paint_ground=True):
    clear_folder(WILDS)
    rng = random.Random(seed)
    out = {}
    out['tower'] = await landmark(TOWER, TOWER_MID, TOWER_PX, 30.0, 'Watchtower', 2200.0)
    out['keep'] = await landmark(KEEP, KEEP_MID, KEEP_PX, 200.0, 'RuinedKeep', 1900.0)
    out['ring'] = stone_ring(rng)
    H = Heights()
    occ = occupied()
    lines = road_lines()
    roads = Near([p for line in lines for p in line[::2]])
    sites = Near([world(*TOWER_PX), world(*KEEP_PX), world(*RING_PX)], 4000.0)
    if paint_ground:
        out['road_cells'] = paint_roads(lines)
    out['lamps'] = lamps(H, occ, lines)
    out['trees'] = groves(H, occ, roads, sites, rng)
    out['meadow'] = meadows(H, occ, roads, sites, rng)
    out['actors'] = sum(1 for a in ES.get_all_level_actors() if str(a.get_folder_path()).startswith(WILDS))
    return out
