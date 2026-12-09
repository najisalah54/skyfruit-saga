# Cascade Gorge (Cloudhaven, the west river between Windmill Fields and Cliff Caves): run from the UEFN
# editor's Python.
#   - a stone viaduct (gallery castle bridge prefab, pillars extended down into the river) across the gorge,
#     with levelled landings on both rims;
#   - two ramps cut diagonally into the walls, so the gorge floor can be walked into and out of;
#   - gallery cliff rock on the steep walls, boulders and shrubs on the banks, trees along the rims;
#   - sand on the river banks, gravel on the walls, ramps and landings.
# The sculpt reads the original cloudhaven_heights.bin, so it can be re-run without drifting.
exec(open('C:/Users/najis/frot/repo/Art/Caves/place_caves.py', encoding='utf-8-sig').read())

GORGE = 'Cloudhaven/CascadeGorge'
WATER_CSV = 'C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_water.csv'
SAND = 'Layer4'
PX_RANGE = (122, 408)        # dressed stretch of the river (map px, west to east)
BRIDGE = '/Knights_Bound/SetupAssets/PID_CP_Knights_M_MainBridge_a'
# Prefab at yaw 0, scale 1: it runs along local -X from its root (bounds x -10507..-177, centre line y +1072);
# the near deck is 1931 above the root, the far third 2315 (one stair up); the pillars end at the root's height.
BRIDGE_SCALE = 1.25
BRIDGE_PX = 205.0            # where it crosses (map px)
BRIDGE_LEN = 10330.0
BRIDGE_MID = (-5342.0, 1072.0)
DECK_LO, DECK_HI = 1931.0, 2315.0
DECK_Z = 21500.0             # world height of the south (low) deck
PILLAR_STEP = 384.0
LAND_FROM, LAND_FLAT, LAND_TO, LAND_FEATHER = 4200.0, 5000.0, 9000.0, 2500.0   # landing, across the river (cm)
LAND_HALF_W = 1000.0
# Ramps: (side: +1 north / -1 south, start and end along the river from the bridge in cm (+ = downstream),
# start and end distance from the river centre).
RAMPS_G = [(-1, 3000.0, 17000.0, 5800.0, 1400.0), (1, -3000.0, -19000.0, 5800.0, 1400.0)]
RAMP_HALF_W, RAMP_FEATHER_CM = 420.0, 380.0
_FT = '/Hermes/Foliage/Trees/'
RIM_TREES = PINES + [(_FT + 'Maple/Blueprints/BP_Hermes_Maple_Tree_A_A', 0.7, 0.9)]


class River(object):
    # The river centre line (world cm) with arc length, from cloudhaven_water.csv ('west', lake to the edge).
    def __init__(self):
        pts = []
        for line in open(WATER_CSV).read().split():
            p = line.split(',')
            if p[0] == 'west':
                pts.append((float(p[1]), float(p[2]) + CENTRE_Y, float(p[3])))
        self.pts = pts
        self.cum = [0.0]
        for a, b in zip(pts, pts[1:]):
            self.cum.append(self.cum[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))

    def frame(self, x, y):
        # (arc length s, signed distance d: + = north / right bank looking upstream) of the nearest point.
        best = (1e18, 0.0, 0.0)
        pts, cum = self.pts, self.cum
        for k in range(len(pts) - 1):
            x1, y1, x2, y2 = pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1]
            dx, dy = x2 - x1, y2 - y1
            L2 = dx * dx + dy * dy
            t = max(0.0, min(1.0, ((x - x1) * dx + (y - y1) * dy) / L2))
            ex, ey = x - x1 - t * dx, y - y1 - t * dy
            q = ex * ex + ey * ey
            if q < best[0]:
                L = math.sqrt(L2)
                best = (q, cum[k] + t * L, (-dy * ex + dx * ey) / L)
        return best[1], best[2]

    def at(self, s, d=0.0):
        # World point at arc length s, pushed d across; also the flow direction.
        cum, pts = self.cum, self.pts
        s = max(0.0, min(cum[-1] - 1.0, s))
        k = max(0, min(len(cum) - 2, next(i for i in range(1, len(cum)) if cum[i] > s) - 1))
        t = (s - cum[k]) / (cum[k + 1] - cum[k])
        x1, y1, x2, y2 = pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1]
        L = math.hypot(x2 - x1, y2 - y1)
        fx, fy = (x2 - x1) / L, (y2 - y1) / L
        return x1 + (x2 - x1) * t - fy * d, y1 + (y2 - y1) * t + fx * d, fx, fy, pts[k][2]

    def s_at_px(self, px):
        y = world(px, 0)[1]
        k = min(range(len(self.pts)), key=lambda i: abs(self.pts[i][1] - y))
        return self.cum[k]


def orig_heights():
    o = array('f')
    with open(BIN, 'rb') as f:
        o.frombytes(f.read())
    return o


def orig_at(o, x, y):
    i, j = int(round((x - OX) / STEP)), int(round((y - OY) / STEP))
    return o[j * RX + i]


def ramp_specs(R, o, sb):
    # Each ramp as (side, s0, s1, d0, d1, z0, z1): rim height at the top, bank height at the bottom.
    out = []
    for side, a, b, d0, d1 in RAMPS_G:
        s0, s1 = sb + a, sb + b
        x0, y0 = R.at(s0, side * (d0 + 600))[:2]
        x1, y1 = R.at(s1, side * d1)[:2]
        out.append((side, s0, s1, d0, d1, orig_at(o, x0, y0), orig_at(o, x1, y1) + 60))
    return out


def ramp_weight(spec, s, d):
    side, s0, s1, d0, d1, z0, z1 = spec
    if d * side <= 0:
        return 0.0, 0.0
    t = (s - s0) / (s1 - s0)
    if t < -0.06 or t > 1.04:
        return 0.0, 0.0
    tc = max(0.0, min(1.0, t))
    dist = abs(abs(d) - (d0 + (d1 - d0) * tc))
    w = 1 - smooth((dist - RAMP_HALF_W) / RAMP_FEATHER_CM)
    w *= smooth((t + 0.06) / 0.06) * (1 - smooth((t - 1.0) / 0.04))
    return w, z0 + (z1 - z0) * tc


def sculpt_gorge(R, sb):
    o = orig_heights()
    h = LSE.get_heightmap_data(LAND, 'Layer')
    ramps = ramp_specs(R, o, sb)
    s_lo = min([sb - 3500] + [min(r[1], r[2]) for r in ramps]) - 1500
    s_hi = max([sb + 3500] + [max(r[1], r[2]) for r in ramps]) + 1500
    xs, ys = [], []
    for s in (s_lo, s_hi):
        for d in (-12500, 12500):
            x, y = R.at(s, d)[:2]
            xs.append(x)
            ys.append(y)
    i0, i1 = int((min(xs) - OX) / STEP), int((max(xs) - OX) / STEP) + 1
    j0, j1 = int((min(ys) - OY) / STEP), int((max(ys) - OY) / STEP) + 1
    lo, hi = DECK_Z, DECK_Z + (DECK_HI - DECK_LO) * BRIDGE_SCALE
    changed = 0
    for j in range(max(0, j0), min(RY, j1 + 1)):
        y = OY + j * STEP
        for i in range(max(0, i0), min(RX, i1 + 1)):
            x = OX + i * STEP
            s, d = R.frame(x, y)
            k = j * RX + i
            new = old = o[k]
            touched = False
            # Bridge landings.
            ad, ds = abs(d), abs(s - sb)
            if ad > LAND_FROM and ad < LAND_TO + LAND_FEATHER and ds < LAND_HALF_W + 1800:
                w = smooth((ad - LAND_FROM) / (LAND_FLAT - LAND_FROM)) * (1 - smooth((ad - LAND_TO) / LAND_FEATHER))
                w *= 1 - smooth((ds - LAND_HALF_W) / 1800.0)
                target = (hi if d > 0 else lo) - 8
                new = new + (target - new) * w
                touched = w > 0
            for r in ramps:
                w, z = ramp_weight(r, s, d)
                if w > 0:
                    new = new + (z - new) * w
                    touched = True
            if touched and abs(new - h[k]) > 0.5:
                h[k] = new
                changed += 1
    LSE.set_heightmap_data(LAND, 'Layer', h)
    return changed, ramps


async def viaduct(R, sb, H):
    # The bridge runs across the river: its far (high) end on the north rim.
    cx, cy, fx, fy, water = R.at(sb, 0.0)
    nx, ny = -fy, fx                      # north-pointing normal (d > 0)
    yaw = math.degrees(math.atan2(ny, nx)) + 180.0
    c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    mx, my = BRIDGE_MID[0] * BRIDGE_SCALE, BRIDGE_MID[1] * BRIDGE_SCALE
    rx, ry = cx - (mx * c - my * s_), cy - (mx * s_ + my * c)
    rz = DECK_Z - DECK_LO * BRIDGE_SCALE
    before = set(a.get_path_name() for a in ES.get_all_level_actors())
    name = BRIDGE.split('/')[-1]
    await call_tool('EditorToolset.LevelToolset.AddToSceneFromAsset', assetPath=BRIDGE + '.' + name, name='Viaduct',
                    xform={'translation': {'x': rx, 'y': ry, 'z': rz}, 'rotation': {'pitch': 0, 'yaw': yaw, 'roll': 0},
                           'scale3D': {'x': BRIDGE_SCALE, 'y': BRIDGE_SCALE, 'z': BRIDGE_SCALE}})
    new = [a for a in ES.get_all_level_actors() if a.get_path_name() not in before]
    for a in new:
        a.set_folder_path(GORGE + '/Viaduct')
    # Extend every pillar down to the ground under it: copy its lowest piece downwards.
    cols = {}
    for a in new:
        if 'Doorway_C_Mid' in a.get_class().get_name():
            p = a.get_actor_location()
            key = (round(p.x / 100.0), round(p.y / 100.0), round(a.get_actor_rotation().yaw / 10.0))
            if key not in cols or p.z < cols[key].get_actor_location().z:
                cols[key] = a
    step = PILLAR_STEP * BRIDGE_SCALE
    added = 0
    for a in cols.values():
        p = a.get_actor_location()
        if p.z > rz + step * 1.5:
            continue   # not a ground-level piece (an upper arcade)
        g = H.at(p.x, p.y)
        k = 1
        while p.z - step * (k - 1) > g - 100 and k < 14:
            b = ES.duplicate_actor(a, None, unreal.Vector(0, 0, -step * k))
            b.set_folder_path(GORGE + '/Viaduct')
            added += 1
            k += 1
    return len(new), added


def near_structure(ramps, s, d, sb, pad):
    if abs(s - sb) < 2600 + pad and abs(d) > 3600:
        return True
    return any(ramp_weight(r, s, d)[0] > 0 or
               (d * r[0] > 0 and min(r[1], r[2]) - pad < s < max(r[1], r[2]) + pad and
                abs(abs(d) - (r[3] + (r[4] - r[3]) * max(0.0, min(1.0, (s - r[1]) / (r[2] - r[1]))))) < RAMP_HALF_W + RAMP_FEATHER_CM + pad)
               for r in ramps)


def on_slope(H, x, y, rng):
    # Location and rotation for a wall rock at (x, y): upright, its flat top 2.5-4.5 m under the slope surface,
    # so only the downhill face shows as a ledge. Tilted along the slope the grass top read as a floating slab.
    return unreal.Vector(x, y, H.at(x, y) - rng.uniform(250, 450)), unreal.Rotator(0, 0, rng.uniform(0, 360))


def relay_wall_rocks(seed=6):
    # Re-seats the wall rocks that are already standing (same rule as wall_rocks), without rebuilding the gorge.
    rng = random.Random(seed)
    H = Heights()
    k = 0
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()) != GORGE + '/Rock':
            continue
        p = a.get_actor_location()
        if H.at(p.x, p.y) is None or math.hypot(*H.grad(p.x, p.y)) < 0.65:
            continue
        loc, rot = on_slope(H, p.x, p.y, rng)
        a.modify()
        a.set_actor_location_and_rotation(loc, rot, False, False)
        k += 1
    return k


def wall_rocks(R, H, rng, ramps, sb, s0, s1):
    cls = {}
    for n in CLIFFS:
        c = unreal.load_object(None, _F + n + '.' + n + '_C')
        probe = ES.spawn_actor_from_class(c, unreal.Vector(0, 0, -50000), unreal.Rotator(0, 0, 0))
        o, e = probe.get_actor_bounds(False)
        cls[n] = (c, 2 * e.z, e.x + e.y)
        ES.destroy_actor(probe)
    cands = []
    s = s0
    while s < s1:
        for side in (-1, 1):
            d = 1500.0
            while d < 7600:
                x, y = R.at(s, side * d)[:2]
                g = H.grad(x, y)
                sl = math.hypot(*g)
                if sl > 0.75 and not near_structure(ramps, s, side * d, sb, 500):
                    cands.append((x, y, -g[0] / sl, -g[1] / sl))
                d += 600
        s += 600
    rng.shuffle(cands)
    placed = []
    for x, y, dx, dy in cands:
        n = rng.choice(CLIFFS)
        c, h, w = cls[n]
        sc = rng.uniform(800, 1300) / h   # small: a big rock's flat top overhangs a 45 degree wall like a slab
        width = w * sc
        if any(math.hypot(x - qx, y - qy) < (width + qw) * 0.36 for qx, qy, qw in placed):
            continue
        # Sink the rock well into the wall: set shallow, its flat top stuck out like a floating slab.
        loc, rot = on_slope(H, x, y, rng)
        a = ES.spawn_actor_from_class(c, loc, rot)
        a.set_actor_scale3d(unreal.Vector(sc, sc, sc * rng.uniform(0.9, 1.1)))
        a.set_folder_path(GORGE + '/Rock')
        placed.append((x, y, width))
    return len(placed)


def banks(R, H, rng, ramps, sb, s0, s1, stones=170, shrubs=150):
    n = 0
    for lst, count, d0, d1, folder in ((STONES, stones, 850, 1700, 'Stones'), (SHRUBS, shrubs, 1100, 2000, 'Shrubs')):
        for k in range(count):
            s, d = rng.uniform(s0, s1), rng.choice((-1, 1)) * rng.uniform(d0, d1)
            x, y = R.at(s, d)[:2]
            path, a, b = rng.choice(lst)
            put(path, x, y, H.at(x, y) - 15, rng.uniform(0, 360), rng.uniform(a, b) * (1.4 if folder == 'Stones' else 1.0),
                GORGE + '/' + folder)
            n += 1
    return n


def rim_trees(R, H, rng, ramps, sb, s0, s1, count=110):
    sites, n, tries = [], 0, 0
    while n < count and tries < count * 40:
        tries += 1
        s, d = rng.uniform(s0, s1), rng.choice((-1, 1)) * rng.uniform(6800, 11500)
        x, y = R.at(s, d)[:2]
        px, py = to_px(x, y)
        if in_poly(ZONE, px, py) or in_poly(CZONE, px, py) or road_dist(x, y) < 1500:
            continue
        if abs(s - sb) < 2200 or math.hypot(*H.grad(x, y)) > 0.35:
            continue
        if any(math.hypot(x - a, y - b) < 900 for a, b in sites):
            continue
        path, a, b = rng.choice(RIM_TREES)
        put(path, x, y, H.at(x, y) - 25, rng.uniform(0, 360), rng.uniform(a, b), GORGE + '/Trees')
        sites.append((x, y))
        n += 1
    return n


def paint_gorge(R, H, ramps, sb, s0, s1):
    sand, gravel = {}, {}
    xs, ys = [], []
    s = s0
    while s <= s1:
        for d in (-9000, 9000):
            x, y = R.at(s, d)[:2]
            xs.append(x)
            ys.append(y)
        s += 1000
    i0, i1 = int((min(xs) - OX) / STEP), int((max(xs) - OX) / STEP) + 1
    j0, j1 = int((min(ys) - OY) / STEP), int((max(ys) - OY) / STEP) + 1
    for j in range(max(1, j0), min(RY - 1, j1 + 1)):
        y = OY + j * STEP
        for i in range(max(1, i0), min(RX - 1, i1 + 1)):
            x = OX + i * STEP
            s, d = R.frame(x, y)
            if s < s0 or s > s1 or abs(d) > 11500:
                continue
            k = j * RX + i
            ad = abs(d)
            w = 1 - smooth((ad - 1000) / 700.0)
            if w > 0.05:
                sand[k] = w
            g = 0.0
            if ad < 8000:
                g = 0.9 * smooth((math.hypot(*H.grad(x, y, 200.0)) - 0.45) / 0.3)
            for r in ramps:
                g = max(g, ramp_weight(r, s, d)[0])
            if ad > LAND_FLAT - 300 and abs(s - sb) < LAND_HALF_W:
                g = max(g, 1 - smooth((ad - LAND_TO) / LAND_FEATHER))
            if g > 0.05:
                gravel[k] = g
    for layer, wts in ((SAND, sand), (GRAVEL, gravel)):
        old = LSE.get_weightmap_data(LAND, 'Layer', layer)
        merged = list(old)
        for k, a in wts.items():
            merged[k] = max(merged[k], a)   # shared layers: only ever raise
        LSE.set_weightmap_data(LAND, 'Layer', layer, merged)
    return len(sand), len(gravel)


async def main_gorge(seed=6, sculpt_ground=True, paint_ground=True):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(GORGE):
            ES.destroy_actor(a)
    R = River()
    sb = R.s_at_px(BRIDGE_PX)
    s0, s1 = R.s_at_px(PX_RANGE[1]), R.s_at_px(PX_RANGE[0])
    out = {}
    if sculpt_ground:
        out['sculpt'], ramps = sculpt_gorge(R, sb)
    else:
        ramps = ramp_specs(R, orig_heights(), sb)
    H = Heights()
    rng = random.Random(seed)
    out['viaduct'] = await viaduct(R, sb, H)
    out['rocks'] = wall_rocks(R, H, rng, ramps, sb, s0, s1)
    out['banks'] = banks(R, H, rng, ramps, sb, s0, s1)
    out['trees'] = rim_trees(R, H, rng, ramps, sb, s0, s1)
    if paint_ground:
        out['paint'] = paint_gorge(R, H, ramps, sb, s0, s1)
    out['actors'] = sum(1 for a in ES.get_all_level_actors() if str(a.get_folder_path()).startswith(GORGE))
    return out
