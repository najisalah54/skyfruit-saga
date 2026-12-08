# Harbour Town dressing (run from the UEFN editor's Python after place_harbour_town.py and paint_town.py):
# Japanese trees on the slopes between the streets (cherry blossom, maple, black pine, bamboo, from the
# Chapter 6 nature gallery, so they pass upload validation) and stone street lamps along every lane.
import math
import random
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Town/paint_town.py', encoding='utf-8-sig').read())

DRESS = FOLDER + '/Dressing'
_T = '/Hermes/Foliage/Trees/'
# (blueprint, weight, min scale, max scale)
TREES = [(_T + 'Cherry_Blossom/Blueprints/BP_Hermes_CherryBlossom_Tree_A', 2, 0.6, 0.85),
         (_T + 'Cherry_Blossom/Blueprints/BP_Hermes_CherryBlossom_Tree_B', 2, 0.6, 0.85),
         (_T + 'Maple/Blueprints/BP_Hermes_Maple_Tree_A_A', 1, 0.7, 0.9),
         (_T + 'Maple/Blueprints/BP_Hermes_Maple_Tree_A_B', 1, 0.7, 0.9),
         (_T + 'Katsura/Blueprints/BP_Hermes_Katsura_Tree_A', 2, 0.7, 0.9),
         (_T + 'Black_Pine/Blueprints/BP_Hermes_BlackPine_Tree_A', 3, 0.6, 0.85),
         (_T + 'Bamboo/Blueprints/BP_Hermes_BambooTree_B_A', 2, 0.9, 1.1)]
_F = '/FNEC_Ch6_N_Assets/SetupAssets/Blueprints/'
# Ground cover from the same nature gallery: flowering shrubs and ferns (about 1.2 m at scale 1, so scaled up
# into proper bushes) and mossy stones, for the grass between the streets.
SHRUBS = [(_F + 'FNEC_Hermes_Deco_Azaleas_A', 3, 1.6, 2.6),
          (_F + 'FNEC_Hermes_Deco_Azaleas_B', 3, 1.6, 2.6),
          (_F + 'FNEC_Hermes_Deco_Hydrangea', 3, 1.6, 2.4),
          (_F + 'FNEC_Hermes_Deco_Fern', 2, 1.1, 1.6)]
STONES = [(_F + 'FNEC_Rock_Common_Medium_C_Disp_Moss_NoRVT', 2, 0.25, 0.5),
          (_F + 'FNEC_BP_Hermes_RockBoulder_Default_Small_B_A_NoRVT', 2, 0.6, 1.0),
          (_F + 'FNEC_BP_Hermes_Rock_Default_Small_A_A_NoRVT', 2, 0.6, 1.0)]
STREET_LAMP ='/Hermes/Props/LightSource/LightSource_EasternStreetLamp_A/Blueprints/BP_LightSource_EasternStreetLamp_A_A'


def spawn(path, x, y, z, yaw, s=1.0):
    name = path.split('/')[-1]
    c = unreal.load_object(None, path + '.' + name + '_C')
    a = ES.spawn_actor_from_class(c, unreal.Vector(x, y, z), unreal.Rotator(0, 0, yaw))
    if s != 1.0:
        a.set_actor_scale3d(unreal.Vector(s, s, s))
    a.set_folder_path(DRESS)
    return a


def blocked(rects, x, y, gap):
    return any(x0 - gap < x < x1 + gap and y0 - gap < y < y1 + gap for x0, x1, y0, y1 in rects)


def main_dress(seed=5, spacing=1900.0):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()) == DRESS:
            ES.destroy_actor(a)
    rng = random.Random(seed)
    back = main(build=False)
    houses = [(x - DEPTH, x, y - w, y) for x, y, w in back] + [(x - DEPTH, x, y - w, y) for x, y, w in FRONT]
    lanes(back)  # finds PATHS, the footpaths between the lanes
    ways = [(x - DEPTH - STREET, x - DEPTH, y - w - 500, y + 500) for x, y, w in back] + \
           [(bx, ux, y - 200, y + 200) for bx, ux, y in PATHS]
    xs = [(450 - py) * MPP * 100 for px, py in TOWN]
    ys = [CENTRE_Y + (px - 475) * MPP * 100 for px, py in TOWN]
    # Trees: jittered grid over the town zone, kept off houses (with room for their eaves) and lanes,
    # thinned by a slow noise so there are groves and clearings rather than an even orchard.
    bag = [t for t in TREES for _ in range(t[1])]
    shrubs = [t for t in SHRUBS for _ in range(t[1])]
    stones = [t for t in STONES for _ in range(t[1])]
    trees = cover = 0

    def free(px, py, house_gap, way_gap):
        return inside(px, py, 4) and not blocked(houses, px, py, house_gap) and not blocked(ways, px, py, way_gap)

    def clump(cx, cy, n, r0, r1):
        # A few shrubs around a point (a tree's foot, or the middle of a clearing).
        placed = 0
        for _ in range(n):
            a, r = rng.uniform(0, 2 * math.pi), rng.uniform(r0, r1)
            px, py = cx + math.cos(a) * r, cy + math.sin(a) * r
            if free(px, py, 260, 180):
                g = ground(px, py)
                if g is not None:
                    path, _, s0, s1 = rng.choice(shrubs)
                    spawn(path, px, py, g - 10, rng.uniform(0, 360), rng.uniform(s0, s1))
                    placed += 1
        return placed

    x = min(xs)
    while x < max(xs):
        y = min(ys)
        while y < max(ys):
            px, py = x + rng.uniform(-0.4, 0.4) * spacing, y + rng.uniform(-0.4, 0.4) * spacing
            grove = 0.5 + 0.5 * math.sin(px * 0.00021 + 1.3) * math.sin(py * 0.00017 + 0.4)
            if (rng.random() < 0.25 + 0.6 * grove and free(px, py, 450, 250)):
                g = ground(px, py)
                if g is not None:
                    path, _, s0, s1 = rng.choice(bag)
                    spawn(path, px, py, g - 20, rng.uniform(0, 360), rng.uniform(s0, s1))
                    trees += 1
                    if rng.random() < 0.55:
                        cover += clump(px, py, rng.randint(2, 4), 220, 420)
            elif free(px, py, 350, 200):
                # A clearing: a mossy stone half sunk in the grass, or a bed of shrubs, so open grass between
                # the streets is broken up without filling it.
                r = rng.random()
                if r < 0.35:
                    g = ground(px, py)
                    if g is not None:
                        path, _, s0, s1 = rng.choice(stones)
                        s = rng.uniform(s0, s1)
                        spawn(path, px, py, g - 40 * s, rng.uniform(0, 360), s)
                        cover += 1 + clump(px, py, rng.randint(1, 3), 200, 380)
                elif r < 0.75:
                    cover += clump(px, py, rng.randint(3, 5), 0, 350)
            y += spacing
        x += spacing
    # A second, offset grid of shrub beds only, so no lawn between the streets stays bare for long.
    beds = spacing * 0.7
    x = min(xs) + beds / 2
    while x < max(xs):
        y = min(ys) + beds / 2
        while y < max(ys):
            px, py = x + rng.uniform(-0.35, 0.35) * beds, y + rng.uniform(-0.35, 0.35) * beds
            if rng.random() < 0.55 and free(px, py, 350, 200):
                cover += clump(px, py, rng.randint(2, 4), 0, 300)
            y += beds
        x += beds
    # Side gardens:shrubs in the gaps between neighbouring houses, against their gable walls.
    for x0, x1, y0, y1 in houses:
        for fy in (y0 - 170, y1 + 170):
            for fx in (x0 + 180, x1 - 180):
                if rng.random() < 0.5 and not blocked(ways, fx, fy, 0) and not blocked(houses, fx, fy, 60):
                    g = ground(fx, fy)
                    if g is not None:
                        path, _, s0, s1 = rng.choice(shrubs)
                        spawn(path, fx, fy, g - 10, rng.uniform(0, 360), s0)
                        cover += 1
    # Lamps: along each lane, on alternating sides, every ~18 m.
    lamps = 0
    for x_back, y0, w in back:
        x_front = x_back - DEPTH
        y, side = y0 + 300, 0
        while y > y0 - w - 300:
            lx = x_front - 60 if side == 0 else x_front - STREET + 60
            if not blocked(houses, lx, y, 80):
                g = ground(lx, y)
                if g is not None:
                    spawn(STREET_LAMP, lx, y, g, 90 if side == 0 else -90)
                    lamps += 1
            y -= 1800
            side = 1 - side
    # A lamp beside both ends of every footpath, so the way down is easy to spot.
    for bx, ux, y in PATHS:
        for lx in (bx + 250, ux - 250):
            g = ground(lx, y + 330)
            if g is not None:
                spawn(STREET_LAMP, lx, y + 330, g, 0)
                lamps += 1
    print('town dressing: %d trees, %d shrubs and stones, %d lamps' % (trees, cover, lamps))
    return trees, cover, lamps
