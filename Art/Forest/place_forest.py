# Whisperwood (run from the UEFN editor's Python): the old forest on Cloudpeak's east foot, Cloudhaven.
# A dense broadleaf canopy in species patches (white oak, beech, hornbeam, maple, katsura) that thins into
# larch and cedar up the mountain slope, with a fern, sapling and ivy understory. Earth footpaths wind in from
# the south and east to three clearings:
#   Whisper Hollow - the central clearing around one giant ancient oak that stands above the canopy (landmark),
#   Ginkgo Glade   - a ring of yellow and orange ginkgos to the north,
#   Deadwood Dell  - dead trees, mossy fallen logs and boulders to the south-east.
# Dark forest soil (Layer1, shared with the fields) under the canopy and earth paths (Layer2, shared with the
# town streets); both layers keep their weights outside this zone.
# Every prop is a gallery Blueprint or a /Hermes tree that a Creative gallery uses, so upload validation passes.
import math
import random
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Fields/place_fields.py', encoding='utf-8-sig').read())

FOREST = 'Cloudhaven/Whisperwood'
# Cloudhaven.cs ForestZone (map px). Its west half is Cloudpeak's rocky flank, kept for the sparse treeline.
FZONE = [(405, 180), (500, 160), (620, 170), (650, 240), (610, 300), (500, 305), (420, 280)]
SOIL, PATH = 'Layer1', 'Layer2'

_T = '/Hermes/Foliage/Trees/'
_F6 = '/FNEC_Ch6_N_Assets/SetupAssets/Blueprints/'
_FH = '/FNEC_Assets/SetupAssets/Blueprints/Helios/'
_SDP = '/Hermes/Foliage/SDP_Plants/'
# (path, min scale, max scale, crown radius at scale 1 in cm)
OAK = [(_T + 'White_Oak/Blueprints/BP_Hermes_WhiteOak_Tree_' + s, 0.9, 1.25, 1100) for s in 'AC']   # B, D, E are purple, red and orange variants
BEECH = [(_T + 'Beech/Blueprints/BP_Hermes_Beech_Tree_' + s, 1.0, 1.4, 800) for s in 'AB']
HORNBEAM = [(_T + 'Honbeam/Blueprints/BP_Hermes_HornBeam_Tree_A', 1.0, 1.4, 800)]
MAPLE = [(_T + 'Maple/Blueprints/BP_Hermes_Maple_Tree_A_' + s, 1.1, 1.5, 600) for s in 'AB']
KATSURA = [(_T + 'Katsura/Blueprints/BP_Hermes_Katsura_Tree_B_Mossy', 1.3, 1.8, 300)]
LARCH = [(_T + 'Larch/Blueprints/BP_Hermes_Larch_Tree_A_A', 0.9, 1.2, 750),
         (_T + 'Larch/Blueprints/BP_Hermes_Larch_Tree_B_B', 0.9, 1.2, 650)]
CEDAR = [(_T + 'Cedar/Blueprints/BP_Hermes_Cedar_Tree_B_A', 0.8, 1.1, 950),
         (_T + 'Cedar/Blueprints/BP_Hera_Cedar_Tree_A_B_Boreal', 0.8, 1.1, 800)]
GINKGO = [(_T + 'Ginkgo_Biloba/Blueprints/BP_Hermes_GinkgoBiloba_Tree_A_' + s, 0.8, 1.0, 1300)
          for s in ('Yellow', 'Orange', 'Yellow')]
DEAD = [(_T + 'Dead_Trees/Blueprints/BP_Hermes_Dead_Tree_A_A', 0.9, 1.2, 700),
        (_T + 'Dead_Trees/Blueprints/BP_Hermes_Dead_Tree_B_B', 1.2, 1.6, 250)]
SAPLING = [(_T + 'Saplings/Blueprints/BP_Hermes_Sapling_Tree_' + s, 0.8, 1.2, 0)
           for s in ('A_A', 'A_D', 'B_B', 'B_C', 'C_A', 'C_C', 'C_E')]
FERN = [(_FH + 'FNEC_JunglePlants_FernPlant_A', 0.9, 1.4), (_F6 + 'FNEC_Hermes_Deco_Fern', 1.2, 1.8),
        (_SDP + 'BP_SDP_Plant_WetlandFern_A', 0.7, 1.0)]
IVY = [(_FH + 'FNEC_JunglePlants_IvyGroundPlant_' + s, 0.8, 1.2) for s in '12']
FLOWERS = [(_SDP + 'BP_SDP_JacobsLadder_' + s, 1.2, 1.8) for s in 'ABCD'] + [(_SDP + 'BP_SDP_Hermes_Foliage_Hosta_A_A', 1.4, 2.0)]
LOG = _F6 + 'FNEC_BP_MossyForest_Log_A_NoRVT'       # 622 x 1352 x 436, lies along Y
ROCKS = [(_F6 + 'FNEC_Rock_Common_Large_C_Disp_Moss_NoRVT', 0.35, 0.7), (_F6 + 'FNEC_Rock_Common_Medium_C_Disp_Moss_NoRVT', 0.3, 0.6)]
CLIMB_IVY = _FH + 'FNEC_JunglePlants_IvyClimbingPlant_1'

# Clearings (map px centre, radius cm) and the footpaths (map px polylines) between them.
HOLLOW = (575, 232, 2600)
GLADE = (545, 190, 1900)
DELL = (614, 272, 1700)
CLEARINGS = [HOLLOW, GLADE, DELL]
PATHS = [
    [(562, 306), (566, 285), (561, 262), (575, 232)],                 # south entry, from the lake road
    [(652, 238), (634, 230), (612, 236), (590, 229), (575, 232)],     # east entry, towards the shipyard
    [(575, 232), (566, 214), (552, 203), (545, 190)],                 # to Ginkgo Glade
    [(575, 232), (592, 247), (604, 262), (614, 272)],                 # to Deadwood Dell
    [(575, 232), (553, 240), (530, 236), (512, 246)],                 # west, up to the mountain foot
]
PATH_W = 420.0


def fput(path, x, y, z, yaw, s=None):
    return put(path, x, y, z, yaw, s, folder=FOREST)


def gput(path, x, y, sink, yaw, s=None):
    # Place on the landscape, sunk by sink cm; skipped where no ground is found.
    g = ground(x, y)
    return None if g is None else fput(path, x, y, g - sink, yaw, s)


def in_forest(x, y, margin_px=2):
    px, py = to_px(x, y)
    return in_poly(FZONE, px, py) and edge_px(FZONE, px, py) >= margin_px


def slope(x, y, d=250.0):
    g, gx, gy = ground(x, y), ground(x + d, y), ground(x, y + d)
    if g is None or gx is None or gy is None:
        return None, 99.0
    return g, math.degrees(math.atan(math.hypot(gx - g, gy - g) / d))


def wobble_path(poly, seed, step=300.0, amp=260.0):
    # World points along a polyline with a gentle sideways wander, so paths do not run ruler-straight.
    pts = [world(px, py) for px, py in poly]
    out = []
    for k, ((x1, y1), (x2, y2)) in enumerate(zip(pts, pts[1:])):
        seg = math.hypot(x2 - x1, y2 - y1)
        dx, dy = (x2 - x1) / seg, (y2 - y1) / seg
        n = max(1, int(seg / step))
        for i in range(n + (1 if k == len(pts) - 2 else 0)):
            t = i / float(n)
            d = t * seg
            w = amp * math.sin(d / 1700.0 + seed) * math.sin(math.pi * t)
            out.append((x1 + dx * d - dy * w, y1 + dy * d + dx * w))
    return out


PATH_PTS = [wobble_path(p, k * 1.9) for k, p in enumerate(PATHS)]


def path_dist(x, y):
    best = 1e12
    for pts in PATH_PTS:
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            dx, dy = x2 - x1, y2 - y1
            ll = dx * dx + dy * dy
            t = max(0, min(1, ((x - x1) * dx + (y - y1) * dy) / ll)) if ll else 0
            best = min(best, math.hypot(x - x1 - t * dx, y - y1 - t * dy))
    return best


def clear_dist(x, y):
    # Distance past the edge of the nearest clearing (negative inside one).
    best = 1e12
    for px, py, r in CLEARINGS:
        cx, cy = world(px, py)
        best = min(best, math.hypot(x - cx, y - cy) - r)
    return best


def noise(x, y, f, seed):
    return 0.5 + 0.25 * math.sin(x * f + seed * 3.1 + 0.7 * math.sin(y * f * 1.3 + seed)) + \
        0.25 * math.sin(y * f * 0.9 - seed * 1.7 + 0.8 * math.sin(x * f * 0.7 - seed))


def species(x, y, g, s):
    # Patches of one broadleaf kind, and conifers once the ground climbs Cloudpeak.
    if g > 29500 or s > 30:
        return CEDAR if noise(x, y, 0.0004, 7) > 0.5 else LARCH
    if g > 27500 and noise(x, y, 0.0006, 8) > 0.45:
        return LARCH
    n = noise(x, y, 0.00022, 3)
    if n < 0.30:
        return BEECH
    if n < 0.42:
        return HORNBEAM
    if n < 0.70:
        return OAK
    if n < 0.74 or noise(x, y, 0.0021, 9) > 0.86:
        return MAPLE      # red Japanese maples: a rare autumn accent, not a patch
    return KATSURA if noise(x, y, 0.001, 5) > 0.55 else OAK


def edge_keep(x, y):
    # 1 well inside the zone, falling to 0 at its rim, so the wood frays out instead of ending in a line.
    px, py = to_px(x, y)
    return max(0.0, min(1.0, (edge_px(FZONE, px, py) - 2) / 14.0))


def canopy(rng):
    # Dart-throwing on a jittered grid: big trees keep their crowns apart, slopes thin the wood out.
    xs = [world(px, py)[0] for px, py in FZONE]
    ys = [world(px, py)[1] for px, py in FZONE]
    trees, grid, cell = [], {}, 900.0
    step = 700.0
    x = min(xs)
    while x < max(xs):
        y = min(ys)
        while y < max(ys):
            tx, ty = x + rng.uniform(0, step), y + rng.uniform(0, step)
            y += step
            if not in_forest(tx, ty) or rng.random() > edge_keep(tx, ty):
                continue
            g, s = slope(tx, ty)
            if g is None or s > 42 or (s > 32 and rng.random() < 0.6):
                continue
            if path_dist(tx, ty) < PATH_W / 2 + 350 or clear_dist(tx, ty) < 300:
                continue
            kind = species(tx, ty, g, s)
            path, s0, s1, crown = rng.choice(kind)
            sc = rng.uniform(s0, s1)
            r = max(450.0, crown * sc * 0.75)
            if g > 29500:
                r *= 1.6       # sparse treeline up the mountain
            ci, cj = int(tx // cell), int(ty // cell)
            ok = True
            for di in range(-3, 4):
                for dj in range(-3, 4):
                    for ox, oy, orr in grid.get((ci + di, cj + dj), ()):
                        if math.hypot(tx - ox, ty - oy) < max(r, orr):
                            ok = False
                            break
                    if not ok:
                        break
                if not ok:
                    break
            if not ok:
                continue
            grid.setdefault((ci, cj), []).append((tx, ty, r))
            trees.append((path, tx, ty, g, sc, r))
        x += step
    for path, tx, ty, g, sc, r in trees:
        fput(path, tx, ty, g - 25, rng.uniform(0, 360), sc)
    return trees


def understory(trees, rng):
    n = 0
    for path, tx, ty, g, sc, r in trees:
        if g > 29500:
            continue
        # Ferns and the odd flower clump in the crown's shade.
        for _ in range(rng.choice((0, 1, 1, 2, 2, 3))):
            a, d = rng.uniform(0, 6.283), rng.uniform(250, max(400, r * 0.9))
            x, y = tx + math.cos(a) * d, ty + math.sin(a) * d
            if path_dist(x, y) < PATH_W / 2 + 60 or not in_forest(x, y):
                continue
            gz = ground(x, y)
            if gz is None:
                continue
            p, s0, s1 = rng.choice(FERN if rng.random() < 0.8 else FLOWERS)
            fput(p, x, y, gz - 10, rng.uniform(0, 360), rng.uniform(s0, s1))
            n += 1
        if rng.random() < 0.12:
            p, s0, s1 = rng.choice(IVY)
            gz = ground(tx + 150, ty)
            if gz is not None:
                fput(p, tx + 150, ty, gz - 15, rng.uniform(0, 360), rng.uniform(s0, s1))
                n += 1
        if rng.random() < 0.05 and 'Dead' not in path:
            fput(CLIMB_IVY, tx, ty, g - 40, rng.uniform(0, 360), sc * 0.8)
            n += 1
    # Saplings and mossy stones in the gaps between crowns.
    xs = [world(px, py)[0] for px, py in FZONE]
    ys = [world(px, py)[1] for px, py in FZONE]
    for _ in range(2600):
        x, y = rng.uniform(min(xs), max(xs)), rng.uniform(min(ys), max(ys))
        if not in_forest(x, y, 4) or rng.random() > edge_keep(x, y):
            continue
        g, s = slope(x, y)
        if g is None or g > 29000 or s > 28 or path_dist(x, y) < PATH_W / 2 + 120 or clear_dist(x, y) < 0:
            continue
        if any(math.hypot(x - tx, y - ty) < 350 for _, tx, ty, _, _, _ in trees if abs(x - tx) < 400):
            continue
        roll = rng.random()
        if roll < 0.08:
            p, s0, s1 = rng.choice(SAPLING)[:3]
            fput(p, x, y, g - 15, rng.uniform(0, 360), rng.uniform(s0, s1))
        elif roll < 0.11:
            p, s0, s1 = rng.choice(ROCKS)
            fput(p, x, y, g - 60, rng.uniform(0, 360), rng.uniform(s0, s1))
        elif roll < 0.13 and s < 10:
            fput(LOG, x, y, g - 70, rng.uniform(0, 360), rng.uniform(0.6, 0.9))
        else:
            continue
        n += 1
    return n


def hollow(rng):
    # Whisper Hollow: one giant ancient oak, a ring of mossy boulders, ivy over its roots, flowers in the grass.
    px, py, r = HOLLOW
    cx, cy = world(px, py)
    gput(OAK[1][0], cx, cy, 120, 35, 2.6)
    gput(CLIMB_IVY, cx + 120, cy - 80, 60, 200, 1.8)
    for k in range(5):
        a = k * 1.2566 + 0.4
        x, y = cx + math.cos(a) * 520, cy + math.sin(a) * 520
        p, s0, s1 = IVY[k % 2]
        gput(p, x, y, 15, math.degrees(a), 1.5)
    for k in range(9):
        a = k * 0.698 + rng.uniform(-0.15, 0.15)
        d = r - 350 + rng.uniform(-150, 150)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
        if path_dist(x, y) < PATH_W / 2 + 250:
            continue
        p, s0, s1 = ROCKS[k % 2]
        gput(p, x, y, 70, rng.uniform(0, 360), rng.uniform(0.45, 0.8))
    for k in range(26):
        a, d = rng.uniform(0, 6.283), rng.uniform(900, r - 200)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
        if path_dist(x, y) < PATH_W / 2 + 60:
            continue
        p, s0, s1 = rng.choice(FLOWERS + FERN[:2])
        gput(p, x, y, 10, rng.uniform(0, 360), rng.uniform(s0, s1))


def glade(rng):
    # Ginkgo Glade: golden ginkgos around a mossy log seat.
    px, py, r = GLADE
    cx, cy = world(px, py)
    for k in range(7):
        a = k * 0.8976 + rng.uniform(-0.12, 0.12)
        x, y = cx + math.cos(a) * (r + 300), cy + math.sin(a) * (r + 300)
        if path_dist(x, y) < PATH_W / 2 + 500:
            continue
        p, s0, s1, _ = GINKGO[k % 3]
        gput(p, x, y, 30, rng.uniform(0, 360), rng.uniform(s0, s1))
    gput(LOG, cx + 300, cy - 250, 80, 64, 0.7)
    for k in range(14):
        a, d = rng.uniform(0, 6.283), rng.uniform(300, r)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
        if path_dist(x, y) < PATH_W / 2 + 60:
            continue
        p, s0, s1 = rng.choice(FLOWERS)
        gput(p, x, y, 10, rng.uniform(0, 360), rng.uniform(s0, s1))


def dell(rng):
    # Deadwood Dell: bare dead trees, fallen mossy trunks and boulders.
    px, py, r = DELL
    cx, cy = world(px, py)
    for k in range(5):
        a = k * 1.2566 + rng.uniform(-0.2, 0.2)
        d = r * rng.uniform(0.55, 0.95)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
        if path_dist(x, y) < PATH_W / 2 + 300:
            continue
        p, s0, s1, _ = DEAD[k % 2]
        gput(p, x, y, 30, rng.uniform(0, 360), rng.uniform(s0, s1))
    for k in range(3):
        a = k * 2.09 + 0.6
        x, y = cx + math.cos(a) * r * 0.45, cy + math.sin(a) * r * 0.45
        if path_dist(x, y) < PATH_W / 2 + 500:
            continue
        gput(LOG, x, y, 80, math.degrees(a) + rng.uniform(-25, 25), rng.uniform(0.7, 0.95))
    for k in range(6):
        a, d = rng.uniform(0, 6.283), rng.uniform(400, r + 400)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
        if path_dist(x, y) < PATH_W / 2 + 200:
            continue
        p, s0, s1 = rng.choice(ROCKS)
        gput(p, x, y, 60, rng.uniform(0, 360), rng.uniform(s0, s1))
        gput(rng.choice(FERN)[0], x + 250, y + 120, 10, rng.uniform(0, 360), 1.2)


def paint_forest():
    # Dark soil under the canopy (patchy, fading at the rim and on the bare mountain) and earth footpaths.
    soil = {}
    xs = [world(px, py)[0] for px, py in FZONE]
    ys = [world(px, py)[1] for px, py in FZONE]
    coarse, CG = {}, 1200.0     # heights on a coarse grid: one trace per 12 m instead of per vertex
    for j in range(max(0, int((min(ys) - OY) / STEP)), min(RY, int((max(ys) - OY) / STEP) + 1)):
        y = OY + j * STEP
        for i in range(max(0, int((min(xs) - OX) / STEP)), min(RX, int((max(xs) - OX) / STEP) + 1)):
            x = OX + i * STEP
            if not in_forest(x, y, 0):
                continue
            key = (int(x // CG), int(y // CG))
            if key not in coarse:
                coarse[key] = ground((key[0] + 0.5) * CG, (key[1] + 0.5) * CG)
            g = coarse[key]
            if g is None or g > 30000:
                continue
            a = edge_keep(x, y) * (0.15 + 0.5 * noise(x, y, 0.0011, 2)) * (1.0 - max(0.0, min(1.0, (g - 28000) / 2000.0)))
            if clear_dist(x, y) < 0:
                a *= 0.35      # clearings stay grassy
            if a > 0.02:
                soil[j * RX + i] = a
    paths = Painter(PATH)
    for pts in PATH_PTS:
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            seg = math.hypot(x2 - x1, y2 - y1)
            if seg < 1:
                continue
            dx, dy = (x2 - x1) / seg, (y2 - y1) / seg
            paths.strip(x1 - dx * 80, y1 - dy * 80, dx, dy, seg + 160, PATH_W, 0.85)
    return merge_layer(SOIL, soil, FZONE), merge_layer(PATH, paths.w, FZONE)


def main_forest(seed=5, build=True, paint_ground=True):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(FOREST):
            a.destroy_actor()
    rng = random.Random(seed)
    out = {}
    if build:
        trees = canopy(rng)
        out['trees'] = len(trees)
        out['under'] = understory(trees, rng)
        hollow(rng)
        glade(rng)
        dell(rng)
    if paint_ground:
        out['paint'] = paint_forest()
    out['actors'] = sum(1 for a in ES.get_all_level_actors() if str(a.get_folder_path()).startswith(FOREST))
    return out
