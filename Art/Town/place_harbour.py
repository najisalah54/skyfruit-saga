# Harbour Town's sky harbour (run from the UEFN editor's Python after place_harbour_town.py): wooden piers
# reaching from the bay's rim out over the cloud sea, sail boats moored alongside them on clouds, a harbour
# gate (the LotusAcademy main gate) and a small fruit market where the piers meet the land.
# Every piece comes from a Creative gallery (Coastal boardwalk, Squibbly/THills boats, Shogun stalls), so the
# island passes upload validation. Reads cloudhaven_edge.csv (Cloudhaven.EdgePlacements).
import json
import math
import os
import random
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Town/place_harbour_town.py', encoding='utf-8-sig').read())

HARBOUR = 'Cloudhaven/Harbour'
EDGE = 'C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_edge.csv'
BAY_Y = (-284000.0, -258000.0)   # the bay's stretch of rim (world y), south of the town
BAY_X = -86000.0                 # rim points south of this (world x) only
DECK = 'Hermes/Sets/Coastal/Blueprints/Floors/BP_Coastal_Boardwalk_Floor_A_A'   # 512 x 512, pivot mid -Y edge
BOLLARD = '/Hermes/Props/Coastal/Coastal_MoorningBollard_C/Blueprints/BP_Coastal_MooringBollard_C'
ROPE = '/Hermes/Props/Coastal/Coastal_CoiledRopes_A/Blueprints/BP_Coastal_CoiledRopeSet_A'
CRATES = ['/Game/Environments/Asteria/Props/CrateBarrel/Kit_CrateBarrel_Crate_A/Blueprints/Asteria_CrateBarrel_Crate_Large_A',
          '/Game/Environments/Asteria/Props/CrateBarrel/Kit_CrateBarrel_Crate_A/Blueprints/Asteria_CrateBarrel_Crate_Small_A',
          '/Game/Environments/Asteria/Props/CrateBarrel/Kit_CrateBarrel_Crate_Rustic_A/Blueprints/Asteria_CrateBarrel_Crate_Rustic_A',
          '/Game/Environments/Helios/Props/Container/Container_RusticBarrelShelf_A/Blueprints/BP_Container_RusticBarrelShelf_B']
BOATS = ['/Game/Environments/Helios/Props/Coastal/Coastal_Sailboat_A/Blueprints/BP_Coastal_Sailboat_A',
         '/Game/Environments/Helios/Props/Coastal/Coastal_Sailboat_A/Blueprints/BP_Coastal_Sailboat_B',
         '/Game/Environments/Asteria/Props/Coastal/Coastal_Boat/Blueprints/BP_Coastal_Boat_A']
CLOUD = '/CRG_Props/SetupAssets/Blueprints/CP_Cloud_0%d'
GATE = '/Hermes/Sets/LotusAcademy/Blueprints/Walls/BP_LotusAcademy_MainGate_A_A'
FOX = '/Hermes/Props/ClayTile/ClayTile_FoxStatue_A/Blueprints/BP_ClayTile_FoxStatue_A'
# Market tables with crates of fruit under a cloth (long side along their local Y, cloth on their -X side).
FRUIT = ['/Game/Environments/Asteria/Props/Village/Village_MarketTable_A/Blueprints/BP_Village_MarketFruitSet_' + s
         for s in 'ABC']
PIERS = 'C:/Users/najis/frot/repo/Art/Town/harbour_piers.json'
PIER_TILES = 6   # tiles out from the rim
SPACING = 4500.0  # between piers along the rim


def put(path, x, y, z, yaw, s=None, label=None):
    if not path.startswith('/'):
        path = '/' + path
    name = path.split('/')[-1]
    c = unreal.load_object(None, path + '.' + name + '_C')
    a = ES.spawn_actor_from_class(c, unreal.Vector(x, y, z), unreal.Rotator(0, 0, yaw))
    if s:
        a.set_actor_scale3d(unreal.Vector(*s) if isinstance(s, tuple) else unreal.Vector(s, s, s))
    a.set_folder_path(HARBOUR)
    if label:
        a.set_actor_label(label)
    return a


def rim_points():
    pts = []
    for line in open(EDGE).read().split():
        x, y, z, yaw = (float(v) for v in line.split(','))
        y += CENTRE_Y
        if BAY_Y[0] < y < BAY_Y[1] and x < BAY_X:
            pts.append((x, y, yaw))
    return pts


def pier_clear(x0, y0, ox, oy, deck):
    # The deck runs from 5 m inland to PIER_TILES tiles out: nothing of the island may rise into it past
    # the first tile, and it must end over open air.
    for d in range(500, int(PIER_TILES * TILE), 250):
        for side in (-TILE, 0, TILE):
            g = ground(x0 + ox * d - oy * side, y0 + oy * d + ox * side)
            if g is not None and g > deck - 60:
                return False
    g = ground(x0 + ox * PIER_TILES * TILE, y0 + oy * PIER_TILES * TILE)
    return g is None or g < deck - 3000


def pier(n, rng, x0, y0, ox, oy, deck):
    # Two tiles wide, PIER_TILES long; local frame: u outward, v across. A floor's pivot is the middle of
    # its -Y edge and it covers +Y, so with yaw = outward yaw - 90 it covers the tile ahead of the pivot.
    yaw = math.degrees(math.atan2(oy, ox))
    def w(u, v):
        return x0 + ox * u - oy * v, y0 + oy * u + ox * v
    # The boardwalk floor has open gaps between its planks, so the sky shows through: a second layer turned
    # 90 degrees just under it closes them (its planks run across the gaps of the top layer).
    for k in range(-1, PIER_TILES):
        for v in (-TILE / 2, TILE / 2):
            x, y = w(k * TILE, v)
            put(DECK, x, y, deck, yaw - 90)
            x, y = w(k * TILE + TILE / 2, v - TILE / 2)
            put(DECK, x, y, deck - 12, yaw)
    # Bollards and rope along both sides, crates at the landward end.
    for k in range(1, PIER_TILES, 2):
        for v in (-TILE + 40, TILE - 40):
            x, y = w(k * TILE + 256, v)
            put(BOLLARD, x, y, deck, yaw + (90 if v > 0 else -90))
        x, y = w(k * TILE + 128, (TILE - 70) * (1 if k % 4 == 1 else -1))
        put(ROPE, x, y, deck + 150, yaw)
    for k in range(4):
        x, y = w(rng.uniform(-300, 400), rng.choice([-1, 1]) * rng.uniform(250, 420))
        put(rng.choice(CRATES), x, y, deck, rng.uniform(0, 360))
    # Moored boats: one or two alongside, each riding a cloud.
    for side in rng.sample([-1, 1], rng.choice([1, 2])):
        u = rng.uniform(2.5, PIER_TILES - 1.5) * TILE
        x, y = w(u, side * (TILE + 520))
        boat = put(rng.choice(BOATS), x, y, deck - 260, yaw + rng.uniform(-6, 6), label='Harbour_Boat_%d' % n)
        c = put(CLOUD % rng.randint(1, 4), x, y, deck - 300, rng.uniform(0, 360), (2.6, 2.6, 1.2))
        o, e = c.get_actor_bounds(False)
        c.set_actor_location(unreal.Vector(x, y, c.get_actor_location().z + (deck - 330) - (o.z + e.z)), False, False)
    return w


def find_piers():
    # Pier sites along the bay's rim, at least SPACING apart, each with its deck height (25 cm over the rim).
    # The first search is saved to PIERS: harbour_landings.py then levels the ground at each pier's land end
    # to its deck, which would shift a fresh search, so later runs reuse the saved sites.
    if os.path.exists(PIERS):
        return [(x0, y0, tuple(d)) for x0, y0, d in json.load(open(PIERS))]
    piers = []
    for x0, y0, yaw in sorted(rim_points(), key=lambda p: p[1]):
        if any(math.hypot(x0 - px, y0 - py) < SPACING for px, py, _ in piers):
            continue
        rim = ground(x0 - math.cos(math.radians(yaw)) * 300, y0 - math.sin(math.radians(yaw)) * 300)
        if rim is None:
            continue
        ox, oy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        deck = rim + 25
        if pier_clear(x0, y0, ox, oy, deck):
            piers.append((x0, y0, (ox, oy, deck)))
    json.dump(piers, open(PIERS, 'w'), indent=1)
    return piers


def main_harbour(seed=3):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()) in (HARBOUR, 'WaterTest'):
            ES.destroy_actor(a)
    rng = random.Random(seed)
    piers = find_piers()
    builds = []
    for n, (x0, y0, (ox, oy, deck)) in enumerate(piers):
        builds.append(pier(n, rng, x0, y0, ox, oy, deck))
    # Gate, fox guardians and the market on the land behind the middle pier.
    if piers:
        x0, y0, (ox, oy, deck) = piers[len(piers) // 2]
        yaw = math.degrees(math.atan2(oy, ox))
        gx, gy = x0 - ox * 900, y0 - oy * 900
        g = ground(gx, gy)
        put(GATE, gx, gy, g - 10, yaw + 90, label='Harbour_Gate')
        for v in (-650, 650):
            fx, fy = gx - oy * v - ox * 200, gy + ox * v - oy * 200
            put(FOX, fx, fy, ground(fx, fy) - 10, yaw + 180 + (15 if v > 0 else -15), 0.6)
        # Market: shop houses on both sides of a lane running inland from the gate, fronts facing the lane,
        # with fruit piled outside (the skyfruit trade). Lane frame: i inland, a across.
        ix, iy, ax, ay = -ox, -oy, -oy, ox
        half = MARKET_LANE / 2
        s = 900.0
        for k in range(3):
            for side in (1, -1):
                w = rng.choice([2, 2, 3])
                if side > 0:   # front faces -a: yaw = outward, origin at the shop's inland-left corner
                    o = (gx + ix * (s + w * TILE) + ax * half, gy + iy * (s + w * TILE) + ay * half)
                    hyaw = yaw
                else:          # front faces +a: yaw = outward + 180, origin at its seaward-right corner
                    o = (gx + ix * s - ax * half, gy + iy * s - ay * half)
                    hyaw = yaw + 180
                h = House(o[0], o[1], 0, hyaw, HARBOUR + '/Shop_%d_%d' % (k, side))
                corners = [ground(h.x + lx * h.c - ly * h.s, h.y + lx * h.s + ly * h.c)
                           for lx in (0, w * TILE) for ly in (0, 2 * TILE)]
                if None in corners:
                    continue
                h.z = max(corners)
                hr = random.Random(seed * 100 + k * 2 + (side > 0))
                h.build(w, 1, hr)
                h.dress(w, hr)
                h.plinth(w, ground)
                # A fruit table in front of every bay of the shop, cloth toward the lane.
                for i in range(w):
                    bx = h.x + (i + 0.5) * TILE * h.c - (-230) * h.s
                    by = h.y + (i + 0.5) * TILE * h.s + (-230) * h.c
                    put(rng.choice(FRUIT), bx, by, ground(bx, by), hyaw + 90, 1.5)
            s += 3 * TILE + 300
        MARKET[:] = [(gx, gy, ix, iy, s)]
    print('harbour: %d piers' % len(piers))
    return piers


MARKET = []      # (gate x, gate y, inland x, inland y, length) of the market lane, for the street painter
MARKET_LANE = 900.0
