# Cliff Caves (Cloudhaven north-west): run from the UEFN editor's Python.
#   - sculpts the zone into tiers of flat mesas with near-vertical risers, rising east towards Cloudpeak,
#     with two ramps so every tier can be walked up to;
#   - dresses every riser with Fortnite gallery cliff rock, so the walls read as real rock;
#   - digs grottos into the risers: a notch cut down to the lower tier, roofed by flattened cliff rock,
#     lit by lanterns, with mine timber, carts and track inside;
#   - a small mining camp (gallery mine prefabs) on the lowest tier, and gravel paths painted up the ramps.
# Heights are computed from the original cloudhaven_heights.bin, so the sculpt can be re-run without drifting.
from array import array

exec(open('C:/Users/najis/frot/repo/Art/Fields/place_fields.py', encoding='utf-8-sig').read())

CAVES = 'Cloudhaven/CliffCaves'
BIN = 'C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_heights.bin'
# Same outline as CliffsZone in Art/Terrain/Cloudhaven.cs (map px).
CZONE = [(115, 215), (165, 150), (240, 125), (300, 135), (335, 205), (315, 300), (240, 345), (160, 335), (118, 290)]
FEATHER_PX = 12.0
BASE = 25900.0            # the flat plain the tiers stand on (cm)
TIER = 1400.0             # height of one tier
BAND_PX = 34.0            # tier width eastwards (map px, ~100 m)
TIER0_PX = 150.0          # where the first riser starts
RISER = 0.06              # share of a band taken by its riser (~6 m: a cliff the rock covers)
MAX_TIERS = 4
# Ramps (map px polylines, west to east) where the tiers blend into a walkable slope.
RAMPS = [[(150, 300), (200, 285), (250, 290), (300, 270)],
         [(170, 175), (215, 165), (262, 160), (300, 150)]]
# Grottos dug into a riser: (map px, map py, inward world yaw, tier of the mesa above), from grotto_candidates().
GROTTOS = [(187.0, 198.0, 83, 1), (217.4, 224.4, 90, 2), (243.7, 246.7, 91, 3), (209.3, 311.6, 55, 2)]
NOTCH_HALF_W = 650.0      # half width of the grotto (cm)
NOTCH_LEN = 3600.0        # how far it reaches into the mesa
NOTCH_FEATHER = 250.0
RAMP_W_PX = 4.0           # flat-sloped core half width (map px, ~12 m)
RAMP_FEATHER_PX = 4.0
_AW = '/Game/Athena/Apollo/Environments/BuildingActors/'
_BP = '/Game/Building/ActorBlueprints/Prop/'
# Open timber frames (511 wide, 383 tall, pivot bottom centre): knee-braced at the mouth, plain inside.
# (Frame01 has a full diagonal brace that blocks the passage.)
MOUTH = _AW + 'Wood/Bridges/Apollo_WoodMines_Archway'
FRAME = _AW + 'Wood/Bridges/Apollo_WoodMines_Frame03'
TRACK = _BP + 'Mine_Track_Straight_01'                            # 512 long along +Y from its pivot
TRACK_STOP = _BP + 'Mine_TrackStop_01'
CARTS = [_BP + 'MineCart_01', '/Game/Athena/BuildingActors/Props/Environments/Prototype/Mountain/Blueprints/'
         'Athena_Prop_Resource_Mountain_MineCart_Coal']
LANTERN = '/Game/Creative/BuildingActors/Props/CP_Lantern_01'
CRATE = _AW + 'Wood/Crates/Apollo_Wood_Crate_01a'
BARREL = _AW + 'DarkVillage/Props/Apollo_DarkVillage_Barrel_01'
SHELF = _AW + 'Shared/Props/Apollo_Shared_Shelving_01C'
BOULDER = _AW + 'Rocks/Prop_Rock_03_Small'
ROOF = 'FNEC_Hermes_Cliff_Default_Large_A_A_NoRVT'                # 6255 x 3961 x 2699, pivot on top
LIGHTPOST = '/Game/Creative/BuildingActors/Props/CP_Lightpost'
# Gallery mine prefabs: (asset, footprint centre offset from the root in cm at yaw 0).
MINES = [('/CRP_ShiftyShafts/SetupAssets/Maps/PID_CP_ShiftyShafts_S_Mine_a', (-1025, 1005)),
         ('/CRP_ShiftyShafts/SetupAssets/Maps/PID_CP_ShiftyShafts_S_Mine_b', (-1065, 1029)),
         ('/CRP_ShiftyShafts/SetupAssets/Maps/PID_CP_ShiftyShafts_S_Mine_c', (-768, 807))]
# Camp sites: (grotto index, metres out from its mouth, metres to the side, mine index).
CAMPS = [(0, 22, -24, 0), (1, 20, 26, 2), (3, 22, -22, 1)]
_T = '/Hermes/Foliage/Trees/'
PINES = [(_T + 'Cedar/Blueprints/BP_Hermes_Cedar_Tree_B_A', 0.7, 1.0), (_T + 'Cedar/Blueprints/BP_Hera_Cedar_Tree_A_B_Boreal', 0.7, 1.0),
         (_T + 'Cedar/Blueprints/BP_Hermes_Cedar_Tree_B_A', 0.7, 1.0), (_T + 'Cedar/Blueprints/BP_Hera_Cedar_Tree_A_B_Boreal', 0.7, 1.0),
         (_T + 'Larch/Blueprints/BP_Hermes_Larch_Tree_A_A', 0.8, 1.1), (_T + 'Dead_Trees/Blueprints/BP_Hermes_Dead_Tree_A_A', 0.8, 1.0)]
_F = '/FNEC_Ch6_N_Assets/SetupAssets/Blueprints/'
CLIFFS = ['FNEC_Hermes_Cliff_Default_Large_A_A_NoRVT', 'FNEC_Hermes_Cliff_Default_Large_A_B_NoRVT',
          'FNEC_Hermes_Cliff_Default_Large_B_A_NoRVT', 'FNEC_Hermes_Cliff_Default_Large_C_B_NoRVT',
          'FNEC_Hermes_Cliff_Default_Blob_A_A_NoRVT', 'FNEC_Hermes_Cliff_Default_Blob_A_B_NoRVT',
          'FNEC_Hermes_Cliff_Default_MedCorner_A_A_NoRVT', 'FNEC_Hermes_Cliff_Default_RoundTop_Tall_B_A_NoRVT']


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def _hash(ix, iy, seed):
    n = (ix * 374761393 + iy * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def vnoise(x, y, seed=0):
    ix, iy = int(math.floor(x)), int(math.floor(y))
    fx, fy = x - ix, y - iy
    sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = _hash(ix, iy, seed) + (_hash(ix + 1, iy, seed) - _hash(ix, iy, seed)) * sx
    b = _hash(ix, iy + 1, seed) + (_hash(ix + 1, iy + 1, seed) - _hash(ix, iy + 1, seed)) * sx
    return a + (b - a) * sy


def poly_dist(pts, px, py):
    best = 1e9
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        dx, dy = x2 - x1, y2 - y1
        t = max(0, min(1, ((px - x1) * dx + (py - y1) * dy) / (dx * dx + dy * dy)))
        best = min(best, math.hypot(px - x1 - t * dx, py - y1 - t * dy))
    return best


def tier_field(px, py):
    # Continuous tier value: rises one tier per band eastwards, with wobbly lobes so the risers wind.
    n = vnoise(px / 28.0, py / 28.0, 3) + 0.3 * vnoise(px / 11.0, py / 11.0, 4)
    return max(0.0, min(MAX_TIERS - 0.001, (px - TIER0_PX) / BAND_PX + 1.1 * (n - 0.65)))


def terrace(px, py):
    t = tier_field(px, py)
    k, frac = math.floor(t), t - math.floor(t)
    stepped = k + smooth((frac - (1 - RISER)) / RISER)
    ramp = min(poly_dist(r, px, py) for r in RAMPS)
    w = 1 - smooth((ramp - RAMP_W_PX) / RAMP_FEATHER_PX)
    return BASE + TIER * (stepped + (t - stepped) * w)


def grotto_frame(g):
    # Riser point (world), inward unit vector, floor and mesa heights of a grotto.
    px, py, yaw, tier = g
    x, y = world(px, py)
    ux, uy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return x, y, ux, uy, BASE + TIER * (tier - 1), BASE + TIER * tier


def notch(x, y, h):
    # Cut the grotto floor down to the tier below.
    for g in GROTTOS:
        gx, gy, ux, uy, floor, top = grotto_frame(g)
        s = (x - gx) * ux + (y - gy) * uy
        t = abs(-(x - gx) * uy + (y - gy) * ux)
        if s < -800 or s > NOTCH_LEN + NOTCH_FEATHER or t > NOTCH_HALF_W + NOTCH_FEATHER:
            continue
        w = (1 - smooth((t - NOTCH_HALF_W) / NOTCH_FEATHER)) * (1 - smooth((s - NOTCH_LEN) / NOTCH_FEATHER))
        h = min(h, h + (floor - h) * w)
    return h


def zone_box():
    xs = [world(px, py)[0] for px, py in CZONE]
    ys = [world(px, py)[1] for px, py in CZONE]
    return min(xs) - 1500, max(xs) + 1500, min(ys) - 1500, max(ys) + 1500


def sculpt():
    orig = array('f')
    with open(BIN, 'rb') as f:
        orig.frombytes(f.read())
    h = LSE.get_heightmap_data(LAND, 'Layer')
    x0, x1, y0, y1 = zone_box()
    j0, j1 = max(0, int((y0 - OY) / STEP)), min(RY - 1, int((y1 - OY) / STEP) + 1)
    i0, i1 = max(0, int((x0 - OX) / STEP)), min(RX - 1, int((x1 - OX) / STEP) + 1)
    changed = 0
    for j in range(j0, j1 + 1):
        y = OY + j * STEP
        for i in range(i0, i1 + 1):
            px, py = to_px(OX + i * STEP, y)
            inside = in_poly(CZONE, px, py)
            d = edge_px(CZONE, px, py)
            w = smooth(d / FEATHER_PX) if inside else 0.0
            k = j * RX + i
            old = orig[k]
            # Leave the island's outer cliff (already far below the plain) alone.
            new = old if w <= 0 or old < BASE - 1500 else old + (max(old, terrace(px, py)) - old) * w
            if w > 0:
                new = notch(OX + i * STEP, y, new)
            if abs(new - h[k]) > 0.5:
                h[k] = new
                changed += 1
    LSE.set_heightmap_data(LAND, 'Layer', h)
    return changed


def clear(sub=''):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(CAVES + sub):
            ES.destroy_actor(a)


class Heights(object):
    # Landscape heights (cm) by world position, read once from the edit layer.
    def __init__(self):
        self.h = LSE.get_heightmap_data(LAND, 'Layer')

    def at(self, x, y):
        fi, fj = (x - OX) / STEP, (y - OY) / STEP
        i, j = int(fi), int(fj)
        if i < 0 or j < 0 or i >= RX - 1 or j >= RY - 1:
            return None
        tx, ty = fi - i, fj - j
        h = self.h
        a = h[j * RX + i] + (h[j * RX + i + 1] - h[j * RX + i]) * tx
        b = h[(j + 1) * RX + i] + (h[(j + 1) * RX + i + 1] - h[(j + 1) * RX + i]) * tx
        return a + (b - a) * ty

    def grad(self, x, y, d=300.0):
        return ((self.at(x + d, y) - self.at(x - d, y)) / (2 * d), (self.at(x, y + d) - self.at(x, y - d)) / (2 * d))


def risers(H, step=450.0, min_slope=0.9):
    # Points on the tier walls: steep ground inside the zone, with the downhill direction and the rim above.
    x0, x1, y0, y1 = zone_box()
    out = []
    x = x0
    while x < x1:
        y = y0
        while y < y1:
            px, py = to_px(x, y)
            if in_poly(CZONE, px, py) and edge_px(CZONE, px, py) > FEATHER_PX * 0.6:
                gx, gy = H.grad(x, y)
                g = math.hypot(gx, gy)
                if g > min_slope and H.at(x, y) < BASE + TIER * MAX_TIERS + 200:
                    dx, dy = -gx / g, -gy / g
                    rim = H.at(x - dx * 700, y - dy * 700)
                    foot = H.at(x + dx * 700, y + dy * 700)
                    deep = H.at(x - dx * 2000, y - dy * 2000)
                    if rim - foot > TIER * 0.75 and deep is not None and deep > rim - 250:
                        out.append((x, y, dx, dy, rim, foot))
            y += step
        x += step
    return out


def riser_rocks(H, rng):
    cls = {}
    for n in CLIFFS:
        c = unreal.load_object(None, _F + n + '.' + n + '_C')
        probe = ES.spawn_actor_from_class(c, unreal.Vector(0, 0, -50000), unreal.Rotator(0, 0, 0))
        o, e = probe.get_actor_bounds(False)
        cls[n] = (c, 2 * e.z, e.x + e.y)
        ES.destroy_actor(probe)
    pts = risers(H)
    rng.shuffle(pts)
    placed = []
    for x, y, dx, dy, rim, foot in pts:
        n = rng.choice(CLIFFS)
        c, h, w = cls[n]
        drop = rim - foot
        s = (drop + rng.uniform(150, 450)) / h
        width = w * s
        if any(math.hypot(x - qx, y - qy) < (width + qw) * 0.26 for qx, qy, qw in placed):
            continue
        if any(poly_dist(r, *to_px(x, y)) < RAMP_W_PX + 2 for r in RAMPS):
            continue
        if any(math.hypot(x - g[0], y - g[1]) < 2600 + width * 0.3 for g in map(grotto_frame, GROTTOS)):
            continue   # keep the grotto mouths open
        off = rng.uniform(-150, 250)
        a = ES.spawn_actor_from_class(c, unreal.Vector(x + dx * off, y + dy * off, rim + rng.uniform(-120, 60)),
                                      unreal.Rotator(0, 0, rng.uniform(0, 360)))
        a.set_actor_scale3d(unreal.Vector(s, s, s * rng.uniform(0.9, 1.05)))
        a.set_folder_path(CAVES + '/Rock')
        placed.append((x, y, width))
    return len(placed)


def grotto_candidates(H, need_in=4200.0):
    # Riser points with one clean tier step, a deep mesa behind (room for the grotto) and open ground in front.
    out = []
    for x, y, dx, dy, rim, foot in risers(H, step=600.0):
        if not (TIER * 0.85 < rim - foot < TIER * 1.15):
            continue
        tx, ty = -dy, dx
        ok = True
        for s in (-900, 0, 900):
            for d in (900, 2000, need_in):
                g = H.at(x - dx * d + tx * s, y - dy * d + ty * s)
                ok = ok and g is not None and abs(g - rim) < 200
            g = H.at(x + dx * 1500 + tx * s, y + dy * 1500 + ty * s)
            ok = ok and g is not None and abs(g - foot) < 200
        if ok and all(poly_dist(r, *to_px(x, y)) > RAMP_W_PX + 10 for r in RAMPS):
            px, py = to_px(x, y)
            out.append((round(px, 1), round(py, 1), round(math.degrees(math.atan2(-dy, -dx))), round((rim - BASE) / TIER, 1)))
    return out


def grottos(rng):
    n = 0
    for gi, g in enumerate(GROTTOS):
        gx, gy, ux, uy, floor, top = grotto_frame(g)
        yaw = g[2]
        folder = CAVES + '/Grotto%d' % gi

        def at(s, t):
            return gx + ux * s - uy * t, gy + uy * s + ux * t

        def p(path, s, t, z, yw, sc=None):
            x, y = at(s, t)
            return put(path, x, y, z, yaw + yw, sc, folder)
        # Roof: one flattened cliff rock laid over the notch, a second, smaller one to break its outline.
        x, y = at(NOTCH_LEN * 0.5 - 150, 0)
        a = put(_F + ROOF, x, y, top + 60, yaw + rng.uniform(-4, 4), (0.7, 0.68, 0.21), folder)
        x, y = at(NOTCH_LEN * 0.8, rng.choice((-1, 1)) * 700)
        put(_F + ROOF, x, y, top + 120, yaw + rng.uniform(20, 40), (0.35, 0.4, 0.16), folder)
        # Timber: a heavy frame at the mouth, lighter ones every 8 m inside.
        p(MOUTH, -40, 0, floor - 10, 90, (2.6, 2.6, 2.35))
        for s in range(700, int(NOTCH_LEN) - 300, 800):
            p(FRAME, s, 0, floor - 10, 90 + rng.uniform(-3, 3), (2.4, 2.0, 2.2))
        # Track from outside into the back, a cart on it and one tipped by the stop block.
        side = rng.choice((-1, 1))
        for s in range(-2000, int(NOTCH_LEN) - 600, 512):
            p(TRACK, s, side * 250, floor + 2, -90)
        p(TRACK_STOP, NOTCH_LEN - 700, side * 250, floor, -90)
        p(CARTS[1], rng.uniform(300, 900), side * 250, floor + 20, -90)
        p(CARTS[0], NOTCH_LEN - 1500, side * 250, floor + 20, -90)
        # Lanterns along the far wall, crates and barrels on the other side, a boulder pile at the back.
        for s in range(400, int(NOTCH_LEN) - 200, 900):
            p(LANTERN, s, -side * 520, floor, rng.uniform(0, 360), 1.4)
        for s in range(200, int(NOTCH_LEN) - 500, 450):
            if rng.random() < 0.6:
                p(rng.choice((CRATE, CRATE, BARREL)), s + rng.uniform(-80, 80), -side * rng.uniform(300, 420), floor,
                  rng.uniform(0, 360))
        p(SHELF, NOTCH_LEN - 450, -side * 400, floor, 180)
        for k in range(3):
            p(BOULDER, NOTCH_LEN - 150 + rng.uniform(-100, 100), rng.uniform(-400, 400), floor - 80,
              rng.uniform(0, 360), rng.uniform(0.45, 0.8))
        n += 1
    return n


async def camps(rng):
    n = 0
    for gi, out_m, side_m, mi in CAMPS:
        gx, gy, ux, uy, floor, top = grotto_frame(GROTTOS[gi])
        cx = gx - ux * out_m * 100 - uy * side_m * 100
        cy = gy - uy * out_m * 100 + ux * side_m * 100
        asset, (ox, oy) = MINES[mi]
        yaw = GROTTOS[gi][2] + 180
        c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        rx, ry = cx - (ox * c - oy * s_), cy - (ox * s_ + oy * c)
        name = asset.split('/')[-1]
        before = set(a.get_path_name() for a in ES.get_all_level_actors())
        await call_tool('EditorToolset.LevelToolset.AddToSceneFromAsset', assetPath=asset + '.' + name, name='Mine%d' % gi,
                        xform={'translation': {'x': rx, 'y': ry, 'z': floor - 15},
                               'rotation': {'pitch': 0, 'yaw': yaw, 'roll': 0}, 'scale3D': {'x': 1, 'y': 1, 'z': 1}})
        for a in ES.get_all_level_actors():
            if a.get_path_name() not in before:
                a.set_folder_path(CAVES + '/Camp%d' % gi)
        # Lamp posts along the track out of the grotto.
        for k in range(3):
            d = 500 + k * 700
            put(LIGHTPOST, gx - ux * d + uy * 520, gy - uy * d - ux * 520, floor, GROTTOS[gi][2] + 90, None,
                CAVES + '/Camp%d' % gi)
        n += 1
    return n


def dress(H, rng, pines=90, stones=140, shrubs=120):
    # Sparse mountain pines, boulders and shrubs on the mesa tops, kept off risers, ramps and grottos.
    x0, x1, y0, y1 = zone_box()
    sites = []

    def ok(x, y, room):
        px, py = to_px(x, y)
        if not in_poly(CZONE, px, py) or edge_px(CZONE, px, py) < 6:
            return False
        g = H.grad(x, y)
        if math.hypot(*g) > 0.25 or H.at(x, y) > BASE + TIER * MAX_TIERS:
            return False
        if any(poly_dist(r, px, py) < RAMP_W_PX + 1 for r in RAMPS):
            return False
        for gi, gr in enumerate(GROTTOS):
            gx, gy, ux, uy, fl, top = grotto_frame(gr)
            if math.hypot(x - gx - ux * 1500, y - gy - uy * 1500) < 3800:
                return False
        return all(math.hypot(x - sx, y - sy) > room for sx, sy in sites)
    n = 0
    for lst, count, room, folder in ((PINES, pines, 1500, 'Pines'), (STONES, stones, 500, 'Stones'), (SHRUBS, shrubs, 350, 'Shrubs')):
        tries = 0
        placed = 0
        while placed < count and tries < count * 30:
            tries += 1
            x, y = rng.uniform(x0, x1), rng.uniform(y0, y1)
            if not ok(x, y, room):
                continue
            path, s0, s1 = rng.choice(lst)
            put(path, x, y, H.at(x, y) - 20, rng.uniform(0, 360), rng.uniform(s0, s1), CAVES + '/' + folder)
            sites.append((x, y))
            placed += 1
        n += placed
    return n


def paint_caves():
    # Gravel on the grotto floors, the track out of each and up both ramps; mud around the mine camps.
    gravel, mud = {}, {}
    x0, x1, y0, y1 = zone_box()
    j0, j1 = max(0, int((y0 - OY) / STEP)), min(RY - 1, int((y1 - OY) / STEP) + 1)
    i0, i1 = max(0, int((x0 - OX) / STEP)), min(RX - 1, int((x1 - OX) / STEP) + 1)
    frames = [grotto_frame(g) for g in GROTTOS]
    camps = []
    for gi, out_m, side_m, mi in CAMPS:
        gx, gy, ux, uy, fl, top = frames[gi]
        camps.append((gx - ux * out_m * 100 - uy * side_m * 100, gy - uy * out_m * 100 + ux * side_m * 100))
    for j in range(j0, j1 + 1):
        y = OY + j * STEP
        for i in range(i0, i1 + 1):
            x = OX + i * STEP
            px, py = to_px(x, y)
            if not in_poly(CZONE, px, py):
                continue
            k = j * RX + i
            g = 0.0
            for gx, gy, ux, uy, fl, top in frames:
                s = (x - gx) * ux + (y - gy) * uy
                t = abs(-(x - gx) * uy + (y - gy) * ux)
                if -2400 < s < NOTCH_LEN and t < NOTCH_HALF_W:
                    g = max(g, 1.0 if s > 0 else 1 - smooth(t / 500.0) * 0.6)
            ramp = min(poly_dist(r, px, py) for r in RAMPS)
            g = max(g, 1 - smooth((ramp - 1.0) / 1.5))
            if g > 0.05:
                gravel[k] = g
            m = max([1 - smooth(math.hypot(x - cx, y - cy) / 1800.0) for cx, cy in camps] + [0])
            if m > 0.05:
                mud[k] = m
    return merge_layer(MUD, mud, CZONE), merge_layer(GRAVEL, gravel, CZONE)


async def main_caves(seed=4, sculpt_ground=True, paint_ground=True):
    out = {}
    if sculpt_ground:
        out['sculpt'] = sculpt()
    clear()
    H = Heights()
    rng = random.Random(seed)
    out['rocks'] = riser_rocks(H, rng)
    out['grottos'] = grottos(rng)
    out['camps'] = await camps(rng)
    out['dress'] = dress(H, rng)
    if paint_ground:
        out['paint'] = paint_caves()
    out['actors'] = sum(1 for a in ES.get_all_level_actors() if str(a.get_folder_path()).startswith(CAVES))
    return out
