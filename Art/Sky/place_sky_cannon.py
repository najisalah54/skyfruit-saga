# Cannon Point and the floating islets (Cloudhaven): run from the UEFN editor's Python.
#   - Cannon Point, on the empty north-east rim: a ruined fortress (gallery prefab) on a levelled yard, and a
#     Fortnite cannon (the vehicle spawner device) at the edge, aimed out over the cloud sea;
#   - floating islets around the island: gallery cliff rock with a grass top, a tapering root hanging below,
#     and a few trees on top.
# The sculpt reads the original cloudhaven_heights.bin, so it can be re-run without drifting.
exec(open('C:/Users/najis/frot/repo/Art/Caves/place_caves.py', encoding='utf-8-sig').read())

POINT = 'Cloudhaven/CannonPoint'
ISLETS = 'Cloudhaven/Islets'
EDGE_CSV = 'C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_edge.csv'
EDGE_AT = 130                # index into the edge polyline: the rim point the cannon stands at
FORT = '/CR_Legacy/Playsets/PID_CP_Fort_L_RuinedFortress_a'
FORT_MID = (-2048.0, 2828.0)     # footprint centre from the prefab root at yaw 0 (footprint 4757 x 6225)
FORT_IN = 7200.0             # fort centre, inland from the rim
CANNON = '/CRD_VehicleSpawners/SetupAssets/Cannon/PID_Device_Cannon_SpawnerV2'
CANNON_IN = 600.0            # on top of the rim mound: a natural gun mount
MOUNT_R, MOUNT_FEATHER = 450.0, 900.0
YARD_R, YARD_FEATHER = 4600.0, 3000.0
TOP = ['FNEC_Hermes_Cliff_Default_Large_A_A_NoRVT', 'FNEC_Hermes_Cliff_Default_Large_A_B_NoRVT']   # 62 x 40 x 27 m
ROOT = ['FNEC_Hermes_Cliff_Default_Large_C_B_NoRVT', 'FNEC_Hermes_Cliff_Default_Large_B_A_NoRVT']  # tall, tapering
N_ISLETS = 16


def edge_points():
    out = []
    for line in open(EDGE_CSV).read().split():
        x, y, z, yaw = [float(v) for v in line.split(',')]
        out.append((x, y + CENTRE_Y, z, yaw))
    return out


def clear_folder(prefix):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(prefix):
            ES.destroy_actor(a)


def sculpt_yard(cx, cy, radius=YARD_R, feather=YARD_FEATHER):
    o = array('f')
    with open(BIN, 'rb') as f:
        o.frombytes(f.read())
    h = LSE.get_heightmap_data(LAND, 'Layer')
    ci, cj = int(round((cx - OX) / STEP)), int(round((cy - OY) / STEP))
    level = o[cj * RX + ci]
    n = int((radius + feather) / STEP) + 1
    for j in range(max(0, cj - n), min(RY, cj + n + 1)):
        for i in range(max(0, ci - n), min(RX, ci + n + 1)):
            d = math.hypot(OX + i * STEP - cx, OY + j * STEP - cy)
            w = 1 - smooth((d - radius) / feather)
            if w > 0:
                k = j * RX + i
                h[k] = o[k] + (level - o[k]) * w
    LSE.set_heightmap_data(LAND, 'Layer', h)
    return level


async def add_prefab(path, x, y, z, yaw, label, folder, scale=1.0):
    before = set(a.get_path_name() for a in ES.get_all_level_actors())
    name = path.split('/')[-1]
    await call_tool('EditorToolset.LevelToolset.AddToSceneFromAsset', assetPath=path + '.' + name, name=label,
                    xform={'translation': {'x': x, 'y': y, 'z': z}, 'rotation': {'pitch': 0, 'yaw': yaw, 'roll': 0},
                           'scale3D': {'x': scale, 'y': scale, 'z': scale}})
    new = [a for a in ES.get_all_level_actors() if a.get_path_name() not in before]
    for a in new:
        a.set_folder_path(folder)
    return new


def paint_point(cx, cy, ex, ey):
    # Gravel on the fort yard and on the path from the fort to the cannon. Only ever raises the shared layer.
    old = LSE.get_weightmap_data(LAND, 'Layer', GRAVEL)
    merged = list(old)
    ci, cj = int(round((cx - OX) / STEP)), int(round((cy - OY) / STEP))
    n = int((FORT_IN + 2000) / STEP)
    dx, dy = ex - cx, ey - cy
    L = math.hypot(dx, dy)
    count = 0
    for j in range(max(0, cj - n), min(RY, cj + n + 1)):
        for i in range(max(0, ci - n), min(RX, ci + n + 1)):
            x, y = OX + i * STEP, OY + j * STEP
            w = 0.85 * (1 - smooth((math.hypot(x - cx, y - cy) - 3600) / 900.0))
            t = max(0.0, min(1.0, ((x - cx) * dx + (y - cy) * dy) / (L * L)))
            w = max(w, 1 - smooth((math.hypot(x - cx - dx * t, y - cy - dy * t) - 220) / 260.0))
            if w > 0.05:
                k = j * RX + i
                merged[k] = max(merged[k], w)
                count += 1
    LSE.set_weightmap_data(LAND, 'Layer', GRAVEL, merged)
    return count


async def cannon_point(seed=3, sculpt_ground=True, paint_ground=True):
    clear_folder(POINT)
    ex, ey, ez, out_yaw = edge_points()[EDGE_AT]
    ux, uy = math.cos(math.radians(out_yaw)), math.sin(math.radians(out_yaw))
    cx, cy = ex - ux * FORT_IN, ey - uy * FORT_IN
    level = sculpt_yard(cx, cy) if sculpt_ground else ground(cx, cy)
    yaw = out_yaw
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    rx = cx - (FORT_MID[0] * c - FORT_MID[1] * s)
    ry = cy - (FORT_MID[0] * s + FORT_MID[1] * c)
    out = {'fort': len(await add_prefab(FORT, rx, ry, level - 20, yaw, 'RuinedFort', POINT + '/Fort'))}
    kx, ky = ex - ux * CANNON_IN, ey - uy * CANNON_IN
    mount = sculpt_yard(kx, ky, MOUNT_R, MOUNT_FEATHER) if sculpt_ground else ground(kx, ky)
    new = await add_prefab(CANNON, kx, ky, mount + 5, out_yaw, 'SkyCannon', POINT + '/Cannon')
    out['cannon'] = len(new)
    rng = random.Random(seed)
    n = 0
    for lst, count, r0, r1, folder in ((STONES, 26, 3900, 7600, 'Stones'), (SHRUBS, 40, 3900, 8200, 'Shrubs'),
                                       (PINES, 34, 4600, 9500, 'Trees')):
        for k in range(count):
            for attempt in range(30):
                a, r = rng.uniform(0, 2 * math.pi), rng.uniform(r0, r1)
                x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
                along = (x - cx) * ux + (y - cy) * uy
                across = abs(-(x - cx) * uy + (y - cy) * ux)
                if along > FORT_IN - 900:
                    continue        # past the rim
                if along > 0 and across < 700:
                    continue        # the path to the cannon
                path, lo, hi = rng.choice(lst)
                put(path, x, y, ground(x, y) - 20, rng.uniform(0, 360), rng.uniform(lo, hi), POINT + '/' + folder)
                n += 1
                break
    out['scatter'] = n
    if paint_ground:
        out['paint'] = paint_point(cx, cy, kx, ky)
    return out


def islets(seed=9):
    clear_folder(ISLETS)
    rng = random.Random(seed)
    edge = edge_points()
    busy = []
    for a in ES.get_all_level_actors():
        f = str(a.get_folder_path())
        if f.startswith('Cloudhaven/Harbour') or f.startswith('Cloudhaven/RustShipyard') or f.startswith('Cloudhaven/Water'):
            p = a.get_actor_location()
            busy.append((p.x, p.y))
    cls = dict((n, unreal.load_object(None, _F + n + '.' + n + '_C')) for n in TOP + ROOT)
    sites, tries = [], 0
    while len(sites) < N_ISLETS and tries < 4000:
        tries += 1
        ex, ey, ez, yaw = edge[rng.randrange(len(edge))]
        out = rng.uniform(7000, 21000)
        x, y = ex + math.cos(math.radians(yaw)) * out, ey + math.sin(math.radians(yaw)) * out
        sc = rng.uniform(0.55, 1.25) * (0.75 if out < 10000 else 1.0)
        if any(math.hypot(x - a, y - b) < 9000 + 4000 * (sc + c) for a, b, c in sites):
            continue
        if any(math.hypot(x - a, y - b) < 15000 for a, b in busy[::7]):
            continue
        if min(math.hypot(x - a, y - b) for a, b, c, d in edge) < 5500:
            continue        # an inlet: too close to another stretch of rim
        sites.append((x, y, sc))
        z = ez + rng.uniform(-2500, 2200)
        yaw_r = rng.uniform(0, 360)
        folder = ISLETS + '/Islet%02d' % len(sites)
        a = ES.spawn_actor_from_class(cls[rng.choice(TOP)], unreal.Vector(x, y, z), unreal.Rotator(0, 0, yaw_r))
        a.set_actor_scale3d(unreal.Vector(sc, sc, sc))
        a.set_folder_path(folder)
        # The root: tall rock hung under the middle, its own grass top hidden inside the islet.
        depth = 0.0
        for k, rs in enumerate((0.95, 0.6)):
            depth += (700 if k == 0 else 2300) * sc
            b = ES.spawn_actor_from_class(cls[ROOT[k]], unreal.Vector(x + rng.uniform(-300, 300) * sc, y + rng.uniform(-300, 300) * sc,
                                                                      z - depth), unreal.Rotator(0, 0, rng.uniform(0, 360)))
            b.set_actor_scale3d(unreal.Vector(rs * sc, rs * sc, rs * sc * 1.15))
            b.set_folder_path(folder)
        # Trees and shrubs on the grass top (an ellipse about 44 x 26 m at scale 1, long axis along the rock's X).
        cy_, sy_ = math.cos(math.radians(yaw_r)), math.sin(math.radians(yaw_r))
        for k in range(int(2 + 6 * sc)):
            t, r = rng.uniform(0, 2 * math.pi), math.sqrt(rng.uniform(0.02, 1.0))
            lx, ly = math.cos(t) * r * 2000 * sc, math.sin(t) * r * 1150 * sc
            path, lo, hi = rng.choice(PINES if k % 3 else SHRUBS)
            put(path, x + lx * cy_ - ly * sy_, y + lx * sy_ + ly * cy_, z - 70, rng.uniform(0, 360), rng.uniform(lo, hi), folder)
    return len(sites), sum(1 for a in ES.get_all_level_actors() if str(a.get_folder_path()).startswith(ISLETS))


async def main_sky(sculpt_ground=True, paint_ground=True):
    out = await cannon_point(sculpt_ground=sculpt_ground, paint_ground=paint_ground)
    out['islets'] = islets()
    return out
