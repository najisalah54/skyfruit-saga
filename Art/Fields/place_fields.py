# Windmill Fields (run from the UEFN editor's Python): the farmland west of Harbour Town on Cloudhaven.
# A patchwork of plots on a slightly turned grid over the FieldsZone of Cloudhaven.cs: corn, pumpkin patches,
# harvested hay fields and fresh-ploughed earth, with dirt tracks between them, a gravel farm road to the
# town, big wooden sail windmills with miller cottages on the high ground, small wind pumps at field corners, and two farmsteads with vegetable gardens.
# Mud (Layer1, T_Asteria_Mud, shared with the Whisperwood soil) under the plots and gravel (Layer2, shared with the town streets) for tracks.
import math
import random
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Town/paint_town.py', encoding='utf-8-sig').read())

FIELDS = 'Cloudhaven/WindmillFields'
# Cloudhaven.cs FieldsZone (map px).
ZONE = [(130, 505), (250, 485), (370, 520), (395, 610), (340, 665), (220, 670), (135, 630)]
ANGLE = 14.0                 # grid turn (deg) so plots do not run along the map axes
CU, CV = 5200.0, 3800.0      # grid cell along u and v (cm), tracks included
TRACK = 450.0                # dirt track between plots
ROAD = [(140, 588), (250, 578), (318, 598), (362, 640), (386, 688)]   # farm road (map px) into the town
ROAD_W = 650.0
MUD = 'Layer1'

_H = '/Game/Environments/Helios/Props/Farm/'
_PF = '/PlumptonFarm_Assets/SetupAssets/Blueprints/'
# Upload validation only allows a /Game prop when some Creative gallery places it, so every path here is
# either a gallery wrapper (FNEC_*) or a /Game prop that a gallery uses (checked through the galleries'
# FortPlaysetPropItemDefinition dependencies). The raw Helios corn, pumpkins, chicken coop, rake, scarecrow B
# and the SteppedTown windmill set all fail validation.
_PK = '/FNEC_Assets/SetupAssets/Blueprints/Helios/FNEC_Pumpkin_Cluster_'
CORN = ['/FreakyF_Assets/SetupAssets/Blueprints/FNEC_BP_Farm_CornWalls_A']   # 586 x 320 x 364, pivot centre
PUMPKINS = [_PK + s + '_Fallback' for s in ('A_01', 'A_02', 'A_03', 'A_04', 'A_05')]
HAY = [_H + 'Farm_HayBale_A/Blueprints/Farm_HayBale_' + s for s in ('A_A', 'B_A', 'B_B')]
SCARECROW = [_H + 'Farm_Scarecrow_A/Blueprints/BP_Farm_Scarecrow_A']
WHEELBARROW = _H + 'Farm_WheelBarrow_A/Blueprints/BP_Farm_WheelBarrow_A'
TRAILER = _H + 'Farm_Trailer_A/Blueprints/BP_Farm_Trailer_A'
COOP = '/Game/Athena/Apollo/Environments/BuildingActors/Farm/Props/Apollo_Farm_ChickenCoop_01'
TOOLS = ['/FreakyF_Assets/SetupAssets/Blueprints/FNEC_BP_Farm_Rake_A', _H + 'Farm_Rake_A/Blueprints/BP_Farm_PitchFork_A']
# Windmills: the wooden sail mill from the Primal gallery (a lattice tower with four cloth sails, 10 m),
# scaled up into a landmark; small metal wind pumps from the FrenzyF farm gallery at field corners.
MILL = '/Game/Athena/Apollo/Environments/BuildingActors/DinoVillage/Apollo_DinoVillage_Windmill_01'
MILL_SCALE = 2.8
MILL_YAW = 0.0
PUMP = '/Game/Environments/Asteria/Props/Farm/Farm_Windmill_A/Blueprints/Asteria_Farm_Windmill_A'
FENCE = '/Game/Environments/Asteria/Props/Fences/Wooden_Fence/Blueprints/BP_Wooden_Fence_A_A_NoSnap'  # 539 long, pivot centre
FENCE_LEN = 530.0
MOUND = _PF + 'FNEC_BP_PlumptonFarm_EarthMound_Row_A'                   # 108 x 286 earth row
VEG = [_PF + n for n in ('FNEC_BP_PlumptonFarm_CabbagePlant_Grown_A', 'FNEC_BP_PlumptonFarm_CarrotPlant_Grown_A',
                         'FNEC_BP_PlumtonFarm_TomatoPlant_Grown', 'FNEC_BP_PlumptonFarm_PumpkinPlant_Grown_A',
                         'FNEC_BP_PlumptonFarm_SweetcornPlant_Grown_A')]
CRATE = _PF + 'FNEC_BP_PlumptonFarm_Crate_A'
_F = '/FNEC_Ch6_N_Assets/SetupAssets/Blueprints/'
SHRUBS = [(_F + 'FNEC_Hermes_Deco_Azaleas_A', 1.6, 2.4), (_F + 'FNEC_Hermes_Deco_Azaleas_B', 1.6, 2.4),
          (_F + 'FNEC_Hermes_Deco_Hydrangea', 1.6, 2.2), (_F + 'FNEC_Hermes_Deco_Fern', 1.1, 1.5)]
STONES = [(_F + 'FNEC_Rock_Common_Medium_C_Disp_Moss_NoRVT', 0.25, 0.45),
          (_F + 'FNEC_BP_Hermes_RockBoulder_Default_Small_B_A_NoRVT', 0.6, 1.0)]
_T = '/Hermes/Foliage/Trees/'
TREES = [(_T + 'Maple/Blueprints/BP_Hermes_Maple_Tree_A_A', 0.7, 0.9),
         (_T + 'Maple/Blueprints/BP_Hermes_Maple_Tree_A_B', 0.7, 0.9),
         (_T + 'Katsura/Blueprints/BP_Hermes_Katsura_Tree_A', 0.7, 0.95),
         (_T + 'Black_Pine/Blueprints/BP_Hermes_BlackPine_Tree_A', 0.6, 0.85),
         (_T + 'Cherry_Blossom/Blueprints/BP_Hermes_CherryBlossom_Tree_A', 0.6, 0.8)]

WIND = -90.0                 # every mill faces the same way: into the west wind (world -Y)

_cls = {}


def put(path, x, y, z, yaw, s=None, folder=FIELDS):
    if path not in _cls:
        name = path.split('/')[-1]
        _cls[path] = unreal.load_object(None, path + '.' + name + '_C')
    if _cls[path] is None:
        return None
    a = ES.spawn_actor_from_class(_cls[path], unreal.Vector(x, y, z), unreal.Rotator(0, 0, yaw))
    if s:
        a.set_actor_scale3d(unreal.Vector(*s) if isinstance(s, tuple) else unreal.Vector(s, s, s))
    a.set_folder_path(folder)
    return a


def world(px, py):
    return (450 - py) * MPP * 100, CENTRE_Y + (px - 475) * MPP * 100


def in_poly(poly, px, py):
    hit = False
    for k in range(len(poly)):
        (x1, y1), (x2, y2) = poly[k], poly[(k + 1) % len(poly)]
        if (y1 > py) != (y2 > py) and px < x1 + (py - y1) * (x2 - x1) / (y2 - y1):
            hit = not hit
    return hit


def edge_px(poly, px, py):
    best = 1e9
    for k in range(len(poly)):
        (x1, y1), (x2, y2) = poly[k], poly[(k + 1) % len(poly)]
        dx, dy = x2 - x1, y2 - y1
        t = max(0, min(1, ((px - x1) * dx + (py - y1) * dy) / (dx * dx + dy * dy)))
        best = min(best, math.hypot(px - x1 - t * dx, py - y1 - t * dy))
    return best


def in_zone(x, y, margin_px=3):
    px, py = to_px(x, y)
    return in_poly(ZONE, px, py) and edge_px(ZONE, px, py) >= margin_px and not in_poly(TOWN, px, py)


def road_points():
    return [world(px, py) for px, py in ROAD]


def road_dist(x, y):
    pts, best = road_points(), 1e12
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        dx, dy = x2 - x1, y2 - y1
        t = max(0, min(1, ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy)))
        best = min(best, math.hypot(x - x1 - t * dx, y - y1 - t * dy))
    return best


class Frame(object):
    # The turned field grid: u along ANGLE, v across; local (u, v) -> world (x, y).
    def __init__(self, ox, oy):
        self.ox, self.oy = ox, oy
        self.c, self.s = math.cos(math.radians(ANGLE)), math.sin(math.radians(ANGLE))

    def w(self, u, v):
        return self.ox + u * self.c - v * self.s, self.oy + u * self.s + v * self.c


def road_samples(step=200.0):
    pts, out = road_points(), []
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        n = int(math.hypot(x2 - x1, y2 - y1) / step) + 1
        out += [(x1 + (x2 - x1) * k / n, y1 + (y2 - y1) * k / n) for k in range(n + 1)]
    return out


def in_cell(fr, cu, cv, x, y, grow=0.0):
    # Is world (x, y) inside the grid cell centred at (cu, cv), grown by grow cm on every side?
    dx, dy = x - fr.ox, y - fr.oy
    u, v = dx * fr.c + dy * fr.s, -dx * fr.s + dy * fr.c
    return abs(u - cu) <= CU / 2 + grow and abs(v - cv) <= CV / 2 + grow


def near_road(fr, cu, cv, grow):
    return any(in_cell(fr, cu, cv, x, y, grow) for x, y in road_samples())


def cells(fr):
    xs = [world(px, py)[0] for px, py in ZONE]
    ys = [world(px, py)[1] for px, py in ZONE]
    span = max(max(xs) - min(xs), max(ys) - min(ys))
    n_u, n_v = int(span / CU) + 2, int(span / CV) + 2
    out = []
    for i in range(-n_u, n_u + 1):
        for j in range(-n_v, n_v + 1):
            cu, cv = i * CU, j * CV
            corners = [fr.w(cu + a * CU / 2, cv + b * CV / 2) for a in (-1, 1) for b in (-1, 1)]
            centre = fr.w(cu, cv)
            if not all(in_zone(x, y) for x, y in corners + [centre]):
                continue
            if near_road(fr, cu, cv, ROAD_W / 2 + 250):
                continue
            zs = [ground(x, y) for x, y in corners + [centre]]
            if None in zs:
                continue
            out.append({'i': i, 'j': j, 'u': cu, 'v': cv, 'x': centre[0], 'y': centre[1],
                        'z': zs[-1], 'slope': max(zs) - min(zs)})
    return out


def fence_line(x0, y0, x1, y1, folder, gap=None):
    # Fence segments end to end from (x0, y0) to (x1, y1); gap = (from, to) fraction left open for a gate.
    length = math.hypot(x1 - x0, y1 - y0)
    n = max(1, int(round(length / FENCE_LEN)))
    yaw = math.degrees(math.atan2(y1 - y0, x1 - x0))
    for k in range(n):
        f = (k + 0.5) / n
        if gap and gap[0] <= f <= gap[1]:
            continue
        x, y = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f
        g = ground(x, y)
        if g is not None:
            put(FENCE, x, y, g - 5, yaw, s=(length / n / 539.0, 1.0, 1.0), folder=folder)


def lowest(pts):
    zs = [ground(x, y) for x, y in pts]
    zs = [z for z in zs if z is not None]
    return min(zs) if zs else None


def corn(fr, c, rng, folder):
    hu, hv = (CU - TRACK) / 2 - 250, (CV - TRACK) / 2 - 220
    n = 0
    v = -hv + 160
    while v <= hv - 160:
        u = -hu + 293
        while u <= hu - 293:
            x, y = fr.w(c['u'] + u + rng.uniform(-25, 25), c['v'] + v)
            g = ground(x, y)
            if g is not None:
                put(CORN[0], x, y, g - 20, ANGLE + rng.choice([0, 180]), s=(1.0, 1.0, rng.uniform(0.85, 1.1)),
                    folder=folder)
                n += 1
            u += 575
        v += 520
    if rng.random() < 0.6:   # a scarecrow keeping watch at the field's edge
        x, y = fr.w(c['u'] + rng.uniform(-hu, hu), c['v'] - hv - 120)
        put(rng.choice(SCARECROW), x, y, ground(x, y), ANGLE - 90 + rng.uniform(-20, 20), folder=folder)
        n += 1
    return n


def pumpkins(fr, c, rng, folder):
    hu, hv = (CU - TRACK) / 2 - 300, (CV - TRACK) / 2 - 300
    n = 0
    for a in range(int(2 * hu / 640) + 1):
        for b in range(int(2 * hv / 640) + 1):
            if rng.random() < 0.12:
                continue
            x, y = fr.w(c['u'] - hu + a * 640 + rng.uniform(-90, 90), c['v'] - hv + b * 640 + rng.uniform(-90, 90))
            g = ground(x, y)
            if g is not None:
                put(rng.choice(PUMPKINS), x, y, g - 3, rng.uniform(0, 360), s=rng.uniform(0.9, 1.25), folder=folder)
                n += 1
    if rng.random() < 0.7:
        x, y = fr.w(c['u'] + rng.uniform(-hu / 2, hu / 2), c['v'] + rng.uniform(-hv / 2, hv / 2))
        put(rng.choice(SCARECROW), x, y, ground(x, y), rng.uniform(0, 360), folder=folder)
        n += 1
    return n


def hayfield(fr, c, rng, folder):
    # A mown field: bales in loose rows, sometimes a trailer being loaded.
    hu, hv = (CU - TRACK) / 2 - 500, (CV - TRACK) / 2 - 500
    n = 0
    for b in range(3):
        v = -hv + b * hv
        for a in range(rng.randint(2, 4)):
            x, y = fr.w(c['u'] + rng.uniform(-hu, hu), c['v'] + v + rng.uniform(-200, 200))
            g = ground(x, y)
            if g is not None:
                put(rng.choice(HAY), x, y, g - 5, ANGLE + rng.uniform(-25, 25), folder=folder)
                n += 1
    if rng.random() < 0.35:
        x, y = fr.w(c['u'] + rng.uniform(-hu / 2, hu / 2), c['v'])
        put(TRAILER, x, y, ground(x, y), ANGLE + 90 + rng.uniform(-15, 15), folder=folder)
        n += 1
    return n


def ploughed(fr, c, rng, folder):
    hu, hv = (CU - TRACK) / 2 - 500, (CV - TRACK) / 2 - 500
    n = 0
    for path in rng.sample([WHEELBARROW] + TOOLS + [CRATE, CRATE], rng.randint(1, 3)):
        x, y = fr.w(c['u'] + rng.uniform(-hu, hu), c['v'] + rng.uniform(-hv, hv))
        put(path, x, y, ground(x, y), rng.uniform(0, 360), folder=folder)
        n += 1
    return n


def meadow(fr, c, rng, folder):
    # Unworked grass between the fields: a few flowering shrub clumps, mossy stones, now and then a tree.
    hu, hv = CU / 2 - 400, CV / 2 - 400
    n = 0
    for k in range(rng.randint(2, 5)):
        bu, bv = rng.uniform(-hu, hu), rng.uniform(-hv, hv)
        for m in range(rng.randint(2, 4)):
            x, y = fr.w(c['u'] + bu + rng.uniform(-250, 250), c['v'] + bv + rng.uniform(-250, 250))
            g = ground(x, y)
            if g is None:
                continue
            path, s0, s1 = rng.choice(SHRUBS)
            put(path, x, y, g - 5, rng.uniform(0, 360), s=rng.uniform(s0, s1), folder=folder)
            n += 1
        if rng.random() < 0.4:
            x, y = fr.w(c['u'] + bu + 300, c['v'] + bv)
            path, s0, s1 = rng.choice(STONES)
            put(path, x, y, ground(x, y) - 10, rng.uniform(0, 360), s=rng.uniform(s0, s1), folder=folder)
            n += 1
    if rng.random() < 0.35:
        x, y = fr.w(c['u'] + rng.uniform(-hu, hu), c['v'] + rng.uniform(-hv, hv))
        path, s0, s1 = rng.choice(TREES)
        put(path, x, y, ground(x, y) - 10, rng.uniform(0, 360), s=rng.uniform(s0, s1), folder=folder)
        n += 1
    return n


def windmill_site(fr, c, rng, folder, storeys):
    x, y = c['x'], c['y']
    ring = [(x + 700 * math.cos(math.radians(a)), y + 700 * math.sin(math.radians(a))) for a in range(0, 360, 45)]
    z = lowest(ring + [(x, y)]) - 15
    s = MILL_SCALE * (1.0 if storeys == 3 else 0.85)
    put(MILL, x, y, z, MILL_YAW, s=s, folder=folder)
    # The miller's house, a small ClayTile cottage beside the mill, clear of the sails.
    hcx, hcy = x + 1700, y + 700
    hz = max(ground(hcx + a, hcy + b) for a in (-512, 0, 512) for b in (-512, 0, 512)) + 5
    h = House(hcx - TILE, hcy - TILE, hz, 0, folder + '/House')
    hr = random.Random(int(abs(x)) % 997)
    h.build(2, 1, hr, door=0)
    h.plinth(2, ground)
    n = 40
    # Work yard by the door: sacks of grain in crates, hay, a cart and a fenced ring around the mill.
    t = math.radians(WIND)
    dx, dy = math.cos(t), math.sin(t)
    for k in range(rng.randint(3, 5)):
        a = math.radians(WIND + rng.uniform(40, 140) * rng.choice([-1, 1]))
        px, py = x + 1150 * math.cos(a), y + 1150 * math.sin(a)
        put(rng.choice(HAY + [CRATE, CRATE]), px, py, ground(px, py) - 3, rng.uniform(0, 360), folder=folder)
        n += 1
    px, py = x + 1250 * dx + 300 * -dy, y + 1250 * dy + 300 * dx
    put(WHEELBARROW, px, py, ground(px, py), WIND + 70, folder=folder)
    # Fence ring (radius 20 m) round mill and cottage, open on the side the mill faces.
    sides = 16
    rr = 2000.0
    x, y = x + 700, y + 300
    for k in range(sides):
        if k == 0:
            continue   # gate opening at the side the mill faces
        a0 = math.radians(WIND + (k - 0.5) * 360.0 / sides)
        a1 = math.radians(WIND + (k + 0.5) * 360.0 / sides)
        fence_line(x + rr * math.cos(a0), y + rr * math.sin(a0), x + rr * math.cos(a1), y + rr * math.sin(a1), folder)
        n += 1
    return n


def farmstead(fr, c, rng, folder, idx):
    # A ClayTile farmhouse facing the road, a chicken coop and tools, and a fenced vegetable garden.
    w = 3
    road_side = 1 if road_dist(*fr.w(c['u'], c['v'] + 1000)) < road_dist(*fr.w(c['u'], c['v'] - 1000)) else -1
    # House: local +X along u, front (local -Y) toward the road. Origin = local SW corner.
    if road_side < 0:
        yaw, ou, ov = ANGLE, -w * TILE / 2, -TILE
    else:
        yaw, ou, ov = ANGLE + 180, w * TILE / 2, TILE
    hx, hy = fr.w(c['u'] - 900 + ou, c['v'] + ov)
    foot = [fr.w(c['u'] - 900 + a * w * TILE / 2, c['v'] + b * TILE) for a in (-1, 0, 1) for b in (-1, 0, 1)]
    zs = [ground(x, y) for x, y in foot]
    z = max(zs) + 5
    h = House(hx, hy, z, yaw, folder + '/House')
    hr = random.Random(77 + idx)
    h.build(w, 1, hr, style=STYLES[idx % len(STYLES)])
    h.dress(w, hr)
    h.plinth(w, ground)
    n = 60
    # Yard props beside the house.
    for path, du, dv in ((COOP, 1200, 300 * road_side), (WHEELBARROW, 1100, -500 * road_side),
                         (HAY[1], -2050, -200), (HAY[0], -2000, 300), (TRAILER, 400, 1550 * road_side)):
        x, y = fr.w(c['u'] + du, c['v'] + dv)
        put(path, x, y, ground(x, y), ANGLE + rng.uniform(-30, 30) + (90 if path == TRAILER else 0), folder=folder)
        n += 1
    # Vegetable garden behind the house, toward the far side from the road: rows of earth with crops.
    gu, gv = c['u'] + 1300, c['v'] - road_side * 900
    rows, per = 6, 4
    for r in range(rows):
        crop = VEG[(r + idx) % len(VEG)]
        for k in range(per):
            x, y = fr.w(gu - 900 + k * 320, gv - 750 + r * 300)
            g = ground(x, y)
            if g is None:
                continue
            put(MOUND, x, y, g - 4, ANGLE + 90, folder=folder)
            for d in (-80, 80):   # two plants per mound, along the row
                cx, cy = fr.w(gu - 900 + k * 320 + d, gv - 750 + r * 300)
                put(crop, cx, cy, g + 8, rng.uniform(0, 360), folder=folder)
            n += 3
    # Garden fence (with a gate toward the house).
    c0 = fr.w(gu - 1200, gv - 1050)
    c1 = fr.w(gu + 500, gv - 1050)
    c2 = fr.w(gu + 500, gv + 900)
    c3 = fr.w(gu - 1200, gv + 900)
    fence_line(c0[0], c0[1], c1[0], c1[1], folder)
    fence_line(c1[0], c1[1], c2[0], c2[1], folder)
    fence_line(c2[0], c2[1], c3[0], c3[1], folder)
    fence_line(c3[0], c3[1], c0[0], c0[1], folder, gap=(0.35, 0.65))
    n += 14
    return n


def hedgerow(fr, plan, rng, folder):
    # Trees along the farm road (both sides, gappy) for scale and shade, kept off plots and farmyards.
    pts = road_points()
    n = 0
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        seg = math.hypot(x2 - x1, y2 - y1)
        dx, dy = (x2 - x1) / seg, (y2 - y1) / seg
        d = 800.0
        while d < seg:
            for side in (-1, 1):
                if rng.random() < 0.45:
                    off = ROAD_W / 2 + rng.uniform(350, 700)
                    x, y = x1 + dx * d - dy * off * side, y1 + dy * d + dx * off * side
                    px, py = to_px(x, y)
                    if in_poly(TOWN, px, py) or any(
                            in_cell(fr, c['u'], c['v'], x, y, 1500 if kind in ('farm', 'mill') else 150)
                            for c, kind in plan if kind != 'meadow'):
                        continue
                    g = ground(x, y)
                    if g is None:
                        continue
                    path, s0, s1 = rng.choice(TREES)
                    put(path, x, y, g - 10, rng.uniform(0, 360), s=rng.uniform(s0, s1), folder=folder)
                    n += 1
            d += rng.uniform(1800, 3000)
    return n


def paint(fr, plan):
    # Mud under the cultivated plots; dirt tracks around them; the gravel farm road. Both layers are shared
    # with other zones, so only this zone's weights are replaced (merge_layer).
    mud = Painter(MUD)
    gravel = Painter(GRAVEL)
    for c, kind in plan:
        if kind in ('corn', 'pumpkin', 'plough', 'hay'):
            strength = {'corn': 0.95, 'pumpkin': 0.9, 'plough': 1.0, 'hay': 0.45}[kind]
            hu, hv = (CU - TRACK) / 2 - 80, (CV - TRACK) / 2 - 80
            x0, y0 = fr.w(c['u'] - hu, c['v'])
            mud.strip(x0, y0, fr.c, fr.s, 2 * hu, 2 * hv, strength)
        if kind != 'meadow':
            # Track ring around the plot (shared with neighbours).
            for a, b in (((-1, -1), (1, -1)), ((-1, 1), (1, 1))):
                x0, y0 = fr.w(c['u'] + a[0] * CU / 2, c['v'] + a[1] * CV / 2)
                gravel.strip(x0, y0, fr.c, fr.s, CU, TRACK * 0.8, 0.55)
            for a in (-1, 1):
                x0, y0 = fr.w(c['u'] + a * CU / 2, c['v'] - CV / 2)
                gravel.strip(x0, y0, -fr.s, fr.c, CV, TRACK * 0.8, 0.55)
    pts = road_points()
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        seg = math.hypot(x2 - x1, y2 - y1)
        dx, dy = (x2 - x1) / seg, (y2 - y1) / seg
        gravel.strip(x1 - dx * 300, y1 - dy * 300, dx, dy, seg + 600, ROAD_W, 1.0)
    return merge_layer(MUD, mud.w, ZONE), merge_layer(GRAVEL, gravel.w, ZONE)


def merge_layer(layer, weights, zone, pad_px=4):
    # Write weights into a layer that other zones share (Layer1 also holds the Whisperwood soil, Layer2 the
    # town streets and forest paths): this zone's old weights are cleared, everything outside it is kept.
    old = LSE.get_weightmap_data(LAND, 'Layer', layer)
    xs = [world(px, py)[0] for px, py in zone]
    ys = [world(px, py)[1] for px, py in zone]
    x0, x1, y0, y1 = min(xs) - 1500, max(xs) + 1500, min(ys) - 1500, max(ys) + 1500
    merged = list(old)
    j0, j1 = max(0, int((y0 - OY) / STEP)), min(RY - 1, int((y1 - OY) / STEP) + 1)
    i0, i1 = max(0, int((x0 - OX) / STEP)), min(RX - 1, int((x1 - OX) / STEP) + 1)
    for j in range(j0, j1 + 1):
        y = OY + j * STEP
        for i in range(i0, i1 + 1):
            px, py = to_px(OX + i * STEP, y)
            if in_poly(zone, px, py) or edge_px(zone, px, py) < pad_px:
                merged[j * RX + i] = 0.0
    for k, a in weights.items():
        if a > merged[k]:
            merged[k] = a
    LSE.set_weightmap_data(LAND, 'Layer', layer, merged)
    return len(weights)


def main_fields(seed=11, build=True):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(FIELDS):
            ES.destroy_actor(a)
    rng = random.Random(seed)
    xs = [world(px, py)[0] for px, py in ZONE]
    ys = [world(px, py)[1] for px, py in ZONE]
    fr = Frame(sum(xs) / len(xs), sum(ys) / len(ys))
    cs = cells(fr)
    # Windmills on the three highest cells, far apart; farmsteads on the two cells nearest the road.
    mills = []
    for c in sorted(cs, key=lambda c: -c['z']):
        if c['slope'] < 500 and all(math.hypot(c['x'] - m['x'], c['y'] - m['y']) > 16000 for m in mills):
            mills.append(c)
        if len(mills) == 3:
            break
    farms = []
    for c in sorted(cs, key=lambda c: road_dist(c['x'], c['y'])):
        if c in mills or c['slope'] > 300:
            continue
        if all(math.hypot(c['x'] - m['x'], c['y'] - m['y']) > 9000 for m in mills + farms):
            farms.append(c)
        if len(farms) == 2:
            break
    plan = []
    for c in cs:
        if c in mills:
            plan.append((c, 'mill'))
        elif c in farms:
            plan.append((c, 'farm'))
        elif c['slope'] > 700:
            plan.append((c, 'meadow'))
        else:
            r = rng.random()
            kind = 'corn' if r < 0.24 else 'pumpkin' if r < 0.40 else 'hay' if r < 0.70 else \
                'plough' if r < 0.80 else 'meadow'
            plan.append((c, kind))
    counts = {}
    for c, kind in plan:
        counts[kind] = counts.get(kind, 0) + 1
    if not build:
        return counts
    painted = paint(fr, plan)
    n = 0
    for idx, (c, kind) in enumerate(plan):
        folder = FIELDS + '/%s_%02d_%02d' % (kind, c['i'] + 20, c['j'] + 20)
        cr = random.Random(seed * 1000 + idx)
        if kind == 'corn':
            n += corn(fr, c, cr, folder)
        elif kind == 'pumpkin':
            n += pumpkins(fr, c, cr, folder)
        elif kind == 'hay':
            n += hayfield(fr, c, cr, folder)
        elif kind == 'plough':
            n += ploughed(fr, c, cr, folder)
        if kind in ('hay', 'plough') and cr.random() < 0.22:
            # A wind pump on the field's corner track.
            x, y = fr.w(c['u'] + cr.choice([-1, 1]) * CU / 2, c['v'] + cr.choice([-1, 1]) * CV / 2)
            g = ground(x, y)
            if g is not None:
                put(PUMP, x, y, g - 10, WIND + cr.uniform(-15, 15), folder=folder)
                n += 1
        elif kind == 'meadow':
            n += meadow(fr, c, cr, folder)
        elif kind == 'mill':
            n += windmill_site(fr, c, cr, folder, 3 if mills.index(c) == 0 else cr.choice([2, 3]))
        elif kind == 'farm':
            n += farmstead(fr, c, cr, folder, farms.index(c))
    n += hedgerow(fr, plan, rng, FIELDS + '/Hedgerow')
    return counts, painted, n
