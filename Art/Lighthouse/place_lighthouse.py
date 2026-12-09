# Sky Lighthouse (Cloudhaven north-west rim, beside Cliff Caves): run from the UEFN editor's Python, after
# place_caves.py has sculpted the zone. A tall red-and-white lighthouse on the rim, the keeper's house and its
# yard behind it, a fenced cliff walk and a gravel path to the caves.
# Only gallery prefabs (Lighthouse playsets) and gallery props are used.
exec(open('C:/Users/najis/frot/repo/Art/Caves/place_caves.py', encoding='utf-8-sig').read())

LIGHT = 'Cloudhaven/SkyLighthouse'
_LH = '/CR_Legacy/Playsets/'
# (asset, footprint centre offset from the prefab root at yaw 0, cm)
TOWER = (_LH + 'PID_CP_Lighthouse_S_Tower_a', (-512, 512))
HOUSE = (_LH + 'PID_CP_Lighthouse_M_KeepersHouse_a', (-1548, 1077))
YARD = (_LH + 'PID_CP_Props_S_Lighthouse_a', (-1279, 834))
TOWER_SCALE = 1.4          # ~77 m: it should read from Harbour Town across the island
OUT_YAW = -45.0            # outward (over the rim) world yaw here
# Map px sites.
TOWER_AT = (150, 180)
HOUSE_AT = (143, 200)
YARD_AT = (160, 200)
PATH = [(150, 186), (160, 192), (175, 196), (195, 196), (215, 190)]
FENCE = '/Game/Environments/Asteria/Props/Fences/Wooden_Fence/Blueprints/BP_Wooden_Fence_A_A_NoSnap'


async def prefab(spec, px, py, z, yaw, label, scale=1.0):
    asset, (ox, oy) = spec
    cx, cy = world(px, py)
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    rx, ry = cx - (ox * c - oy * s) * scale, cy - (ox * s + oy * c) * scale
    name = asset.split('/')[-1]
    before = set(a.get_path_name() for a in ES.get_all_level_actors())
    await call_tool('EditorToolset.LevelToolset.AddToSceneFromAsset', assetPath=asset + '.' + name, name=label,
                    xform={'translation': {'x': rx, 'y': ry, 'z': z}, 'rotation': {'pitch': 0, 'yaw': yaw, 'roll': 0},
                           'scale3D': {'x': scale, 'y': scale, 'z': scale}})
    new = [a for a in ES.get_all_level_actors() if a.get_path_name() not in before]
    for a in new:
        a.set_folder_path(LIGHT + '/' + label)
    return len(new)


def fence_rim(H, rng):
    # Fence along the rim between the dock and the tower's far side, a few metres in from the drop.
    n = 0
    for k in range(-14, 15):
        if abs(k) < 3:
            continue   # gap: a lookout at the rim
        x, y = world(146, 176)
        ox, oy = math.cos(math.radians(OUT_YAW)), math.sin(math.radians(OUT_YAW))
        tx, ty = -oy, ox
        px, py = x + tx * k * 530, y + ty * k * 530
        # walk inward until solid ground
        for d in range(0, 3000, 150):
            g = H.at(px - ox * d, py - oy * d)
            if g is not None and g > BASE - 200:
                px, py = px - ox * (d + 300), py - oy * (d + 300)
                put(FENCE, px, py, H.at(px, py) - 5, OUT_YAW + 90 + rng.uniform(-3, 3), None, LIGHT + '/Fence')
                n += 1
                break
    return n


def paint_path():
    gravel = {}
    pts = PATH
    xs = [world(px, py)[0] for px, py in pts]
    ys = [world(px, py)[1] for px, py in pts]
    i0, i1 = int((min(xs) - 2000 - OX) / STEP), int((max(xs) + 2000 - OX) / STEP)
    j0, j1 = int((min(ys) - 2000 - OY) / STEP), int((max(ys) + 2000 - OY) / STEP)
    for j in range(j0, j1 + 1):
        for i in range(i0, i1 + 1):
            px, py = to_px(OX + i * STEP, OY + j * STEP)
            d = poly_dist(pts, px, py)
            w = 1 - smooth((d - 0.8) / 1.2)
            if w > 0.05:
                gravel[j * RX + i] = w
    # Merge into Layer2 without clearing the caves' own paths: only raise weights.
    old = LSE.get_weightmap_data(LAND, 'Layer', GRAVEL)
    merged = list(old)
    for k, a in gravel.items():
        merged[k] = max(merged[k], a)
    LSE.set_weightmap_data(LAND, 'Layer', GRAVEL, merged)
    return len(gravel)


async def main_lighthouse(seed=2, paint_ground=True):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(LIGHT):
            ES.destroy_actor(a)
    H = Heights()
    rng = random.Random(seed)
    out = {}
    # Clear the caves' scattered pines, stones and shrubs off the lighthouse grounds.
    sites = [world(*p) for p in (TOWER_AT, HOUSE_AT, YARD_AT)]
    cleared = 0
    for a in ES.get_all_level_actors():
        f = str(a.get_folder_path())
        if f in (CAVES + '/Pines', CAVES + '/Stones', CAVES + '/Shrubs'):
            p = a.get_actor_location()
            if any(math.hypot(p.x - x, p.y - y) < 2600 for x, y in sites):
                ES.destroy_actor(a)
                cleared += 1
    out['cleared'] = cleared
    z = H.at(*world(*TOWER_AT))
    out['tower'] = await prefab(TOWER, TOWER_AT[0], TOWER_AT[1], z - 20, 0, 'Tower', TOWER_SCALE)
    out['house'] = await prefab(HOUSE, HOUSE_AT[0], HOUSE_AT[1], H.at(*world(*HOUSE_AT)) - 10, OUT_YAW + 180, 'House')
    out['yard'] = await prefab(YARD, YARD_AT[0], YARD_AT[1], H.at(*world(*YARD_AT)) - 5, OUT_YAW + 180, 'Yard')
    out['fence'] = fence_rim(H, rng)
    if paint_ground:
        out['paint'] = paint_path()
    out['actors'] = sum(1 for a in ES.get_all_level_actors() if str(a.get_folder_path()).startswith(LIGHT))
    return out
