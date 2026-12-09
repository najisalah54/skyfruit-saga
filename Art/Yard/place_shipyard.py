# Rust Shipyard (run from the UEFN editor's Python, which provides call_tool): Cloudhaven's sky-ship yard on the
# east rim, around the sunken dry dock of Cloudhaven.cs (YardZone / DryDock).
#   - a big three-masted galleon on concrete keel blocks in the dry dock, walled in by scaffolding,
#   - two tall tower cranes on the dock rim with their jibs over the ship, and loading cranes along the quay,
#   - a container yard to the west, a foundry with rust tanks and smokestacks to the north,
#   - quonset workshops on steel decks to the south,
#   - a sky pier over the east cliff edge with a longship moored beside it in the clouds,
#   - crates, barrels, timber, hull plates, anchors, winches and forklifts where the work is.
# Gravel yard floor (Layer2) and mud in the dock (Layer1); both layers are shared, see merge_layer.
# Every prop is a gallery Blueprint or a gallery prefab (PID_*), so upload validation passes.
import math
import random
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Fields/place_fields.py', encoding='utf-8-sig').read())

YARD = 'Cloudhaven/RustShipyard'
YZONE = [(645, 330), (740, 305), (825, 312), (855, 400), (840, 475), (740, 500), (675, 490), (640, 410)]
DOCK = [(695, 352), (788, 342), (801, 428), (705, 441)]   # Cloudhaven.cs DryDock (map px), floor 13 m down
RIM_Z, FLOOR_Z = 20700.0, 19400.0

SHIP = '/CR_Legacy/Playsets/PID_CP_Pirates_XL_Ship_a'
SHIP_C = (-4548.0, 1082.0)     # middle of the keel line, local to the prefab root (long axis = local X)
SHIP_BOTTOM = -583.0           # keel, local z
LONGSHIP = '/Vikings_Bound/SetupAssets/PID_CP_Vikings_S_Ship_a'
PIER = '/CR_Legacy/Playsets/PID_CP_Pirates_M_Dock'
WORKSHOP = '/CR_Legacy/Playsets/PID_CP_JunkJunction_S_LoadingDock_a'

_S = '/Hermes/Sets/Scaffolding/Blueprints/BP_Scaffolding_'
SCAF = _S + 'Base_A_A'                 # 263 x 520 x 394; pivot at its +X/-Y corner bottom
SCAF_TARP = [_S + 'Base_A_A_Tarp_' + s for s in 'ABC']
SCAF_TOP = _S + 'Platform_A_A'         # 519 x 514
SCAF_STAIRS = _S + 'Stairs_A_A'        # 267 x 531 x 505
BLOCK = '/Game/Creative/BuildingActors/Props/CP_Docks_Concrete_Tower'   # 256 x 256 x 384, pivot at a corner
_LC = '/Game/Environments/Helios/Props/Construction/Construction_LargeCrane_A/Blueprints/BP_Construction_LargeCrane'
CRANE_BASE, CRANE_MAST, CRANE_PIVOT, CRANE_CAB, CRANE_CORD, CRANE_HOOK = (
    _LC + s for s in ('Base_A', 'Vertical_A', 'Pivot_A', 'Cabin_A', 'Cord_A', 'Hook_A'))
_AP = '/Game/Athena/Apollo/Environments/BuildingActors/'
QUAY_CRANE = _AP + 'Coastal/Props/Apollo_Coastal_Loading_Crane_01'
CONTAINERS = ['/Game/Environments/Apollo/Sets/Industrial/Props/Blueprints/Apollo_Industrial_ShippingContainer_01',
              '/Game/Environments/Helios/Props/Industrial/Industrial_ShippingContainers_A_B/Blueprints/BP_Industrial_ShippingContainer_A_B'] + \
             ['/Game/Athena/Artemis/Environments/BuildingActors/Seven/Workshop/Props/Artemis_Seven_ShippingContainer_' + s for s in 'ABCD']
TANK = '/Game/Environments/Helios/Sets/RustMill/Blueprints/Props/BPRustMill_Tank_A'
_DF = '/Game/Environments/Asteria/Sets/DrinkFactory/BluePrints/Asteria_DrinkFactory_SmokeStack_'
STACK_BASE, STACK = _DF + 'Base_A', _DF + 'A'
FORKLIFT = '/Game/Environments/Helios/Props/Construction/Construction_MiniForklift_A/Blueprints/BP_Construction_MiniForklift_A'
WINCH = _AP + 'OilRig/Props/Apollo_OilRig_Winch_01'
ANCHOR = _AP + 'Coastal/Props/Apollo_Coastal_Anchor_01'
CARGO_NET = '/Game/Environments/Helios/Props/Container/Container_CargoNets_A/Blueprints/BP_Container_CargoNet_A'
BOXES = ['/Game/Environments/Asteria/Props/CrateBarrel/Kit_CrateBarrel_Crate_Rustic_A/Blueprints/BP_Container_Boxes_' + s for s in 'BCDE']
BARRELS = ['/Hermes/Props/Container/Container_EasternBarrels_A/Blueprints/BP_Container_EasternBarrel_' + s for s in 'ABCD']
TIMBER = '/Game/Athena/BuildingActors/Props/Building/ActorBlueprints/Transylvania/Containers/Athena_Prop_BP_TRV_General_Exterior_WoodPile_01'
HULL_PLATE = '/Game/Environments/Helios/Sets/SharkBait/Blueprints/Walls/BP_SharkBait_Hull_Wall_A_A'   # 512 x 51 x 384

_cls_y = {}


def yput(path, x, y, z, yaw, s=None, pitch=0.0, roll=0.0):
    a = put(path, x, y, z, yaw, s, folder=YARD)
    if a is not None and (pitch or roll):
        a.set_actor_rotation(unreal.Rotator(roll, pitch, yaw), False)
    return a


def rot(x, y, yaw):
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return x * c - y * s, x * s + y * c


async def prefab(asset, x, y, z, yaw, label):
    # Spawns a gallery prefab with its root at (x, y, z); returns all its actors (root first), filed under YARD.
    before = set(a.get_path_name() for a in ES.get_all_level_actors())
    name = asset.split('/')[-1]
    await call_tool('EditorToolset.LevelToolset.AddToSceneFromAsset', assetPath=asset + '.' + name, name=label,
                    xform={'translation': {'x': x, 'y': y, 'z': z}, 'rotation': {'pitch': 0, 'yaw': yaw, 'roll': 0},
                           'scale3D': {'x': 1, 'y': 1, 'z': 1}})
    new = [a for a in ES.get_all_level_actors() if a.get_path_name() not in before]
    for a in new:
        a.set_folder_path(YARD + '/' + label)
    new.sort(key=lambda a: a.get_actor_label() != label)
    return new


def dock_frame():
    # Centre of the dry dock and its long axis (world yaw), from the DryDock outline.
    pts = [world(px, py) for px, py in DOCK]
    cx, cy = sum(p[0] for p in pts) / 4, sum(p[1] for p in pts) / 4
    (ax, ay), (bx, by) = pts[0], pts[1]
    return cx, cy, math.degrees(math.atan2(by - ay, bx - ax))


SHIP_YAW_OFF = 0.0     # prefab yaw relative to the dock's long axis (the prefab's long axis is its local X)
SHIP_SCALE = 1.5       # the 96 m prefab is scaled up to fill the 240 m dock


async def ship(cx, cy, axis):
    # The galleon sits on keel blocks along the dock's axis.
    yaw = axis + SHIP_YAW_OFF
    ox, oy = rot(SHIP_C[0] * SHIP_SCALE, SHIP_C[1] * SHIP_SCALE, yaw)
    keel = FLOOR_Z + 384
    acts = await prefab(SHIP, cx - ox, cy - oy, keel - SHIP_BOTTOM * SHIP_SCALE, yaw, 'Galleon')
    acts[0].set_actor_scale3d(unreal.Vector(SHIP_SCALE, SHIP_SCALE, SHIP_SCALE))
    # Keel blocks under the middle of the hull, along the ship's axis.
    ux, uy = math.cos(math.radians(axis)), math.sin(math.radians(axis))
    for k in range(-8, 9):
        bx, by = cx + ux * k * 650, cy + uy * k * 650
        # The block's pivot is a corner: shift so the block is centred on (bx, by).
        px, py = rot(128, -128, axis)
        yput(BLOCK, bx + px, by + py, FLOOR_Z - 5, axis)
    return acts


def scaffold_walls(cx, cy, axis, half_beam=2000.0, levels=4, rng=None):
    # A scaffold wall on each side of the hull: towers every 520 cm along the ship, a deck on top.
    ux, uy = math.cos(math.radians(axis)), math.sin(math.radians(axis))
    vx, vy = -uy, ux
    n = 0
    for side in (-1, 1):
        for k in range(-10, 11):
            along = k * 520.0
            off = side * (half_beam + 132)
            bx, by = cx + ux * along + vx * off, cy + uy * along + vy * off
            # Tower faces the hull; its pivot sits at local (+128, -256) from the centre.
            yaw = axis + 90 + (0 if side > 0 else 180)
            px, py = rot(128, -256, yaw)
            for lv in range(levels):
                path = rng.choice(SCAF_TARP) if (lv == levels - 1 and rng.random() < 0.3) else SCAF
                yput(path, bx + px, by + py, FLOOR_Z + lv * 394, yaw)
                n += 1
    return n


def tower_crane(x, y, z, jib_yaw, masts=14, hook_out=1500.0):
    yput(CRANE_BASE, x, y, z, 0)
    for k in range(masts):
        yput(CRANE_MAST, x, y, z + 393 + k * 383, 0)
    top = z + 393 + masts * 383
    yput(CRANE_PIVOT, x, y, top, jib_yaw)
    yput(CRANE_CAB, x, y, top + 115, jib_yaw)
    hx, hy = rot(hook_out, 0, jib_yaw)
    yput(CRANE_CORD, x + hx, y + hy, top + 1300 - 1418, jib_yaw)
    yput(CRANE_HOOK, x + hx, y + hy, top + 1300 - 1418, jib_yaw)
    return masts + 5


def container_yard(rng):
    # Container blocks west of the dock: rows of containers side by side, stacked one to three high,
    # with forklift lanes between the blocks.
    n = 0
    for bx in range(4):
        for by in range(6):
            px0, py0 = 651 + bx * 10, 352 + by * 15
            x0, y0 = world(px0, py0)
            for r in range(2):                 # two rows of containers per block, end to end along world X
                for c in range(5):             # five containers side by side along world Y
                    x, y = x0 + r * 640, y0 + c * 262
                    px, py = to_px(x, y)
                    if not in_poly(YZONE, px, py) or edge_px(YZONE, px, py) < 5 or in_poly(DOCK, px, py)                             or edge_px(DOCK, px, py) < 5:
                        continue
                    g = ground(x, y)
                    if g is None or rng.random() < 0.12:
                        continue
                    for lv in range(rng.choice((1, 2, 2, 3, 3))):
                        yput(rng.choice(CONTAINERS), x + rng.uniform(-15, 15), y + rng.uniform(-10, 10), g + lv * 296,
                             rng.choice((0, 180)) + rng.uniform(-1.5, 1.5))
                        n += 1
            if rng.random() < 0.5:
                gx, gy = x0 + 1500, y0 + 600
                if ground(gx, gy) is not None:
                    yput(FORKLIFT, gx, gy, ground(gx, gy), rng.choice((0, 90, 180)))
                    n += 1
    return n


def foundry(rng):
    # North of the dock: rust tanks in pairs, three smokestacks, winches and piled hull plates.
    n = 0
    for k in range(4):
        x, y = world(730 + k * 18, 324)
        g = ground(x, y)
        for j in range(2):
            yput(TANK, x + j * 420, y, g, 0, 2.2)
            n += 1
    for k in range(3):
        x, y = world(742 + k * 22, 316)
        g = ground(x, y)
        yput(STACK_BASE, x, y, g, 0, 1.4)
        yput(STACK, x, y, g + 768 * 1.4, 0, 1.4)
        n += 2
    for k in range(4):
        x, y = world(728 + k * 20 + rng.uniform(-3, 3), 336)
        yput(WINCH, x, y, ground(x, y), rng.uniform(0, 360))
        yput(HULL_PLATE, x + 500, y + 200, ground(x + 500, y + 200) + 20, rng.uniform(0, 360), 1.0, 0, 88)
        n += 2
    return n


def clutter(rng, cx, cy):
    # Work piles around the dock rim: boxes, barrels, timber, anchors, cargo nets, forklifts.
    n = 0
    pts = [world(px, py) for px, py in DOCK]
    for k in range(4):
        (x1, y1), (x2, y2) = pts[k], pts[(k + 1) % 4]
        seg = math.hypot(x2 - x1, y2 - y1)
        dx, dy = (x2 - x1) / seg, (y2 - y1) / seg
        ox, oy = dx * 0 - dy * -1, dy * 0 + dx * -1      # outward normal (outline runs clockwise on screen)
        d = rng.uniform(600, 1400)
        while d < seg - 600:
            x, y = x1 + dx * d - ox * rng.uniform(900, 1800), y1 + dy * d - oy * rng.uniform(900, 1800)
            if in_poly(DOCK, *to_px(x, y)):
                x, y = x1 + dx * d + ox * 1300, y1 + dy * d + oy * 1300
            g = ground(x, y)
            if g is not None and not in_poly(DOCK, *to_px(x, y)):
                pile = rng.random()
                if pile < 0.3:
                    for j in range(rng.randint(2, 5)):
                        yput(rng.choice(BOXES), x + rng.uniform(-150, 150), y + rng.uniform(-150, 150), g, rng.uniform(0, 360))
                        n += 1
                elif pile < 0.5:
                    for j in range(rng.randint(2, 4)):
                        yput(rng.choice(BARRELS), x + rng.uniform(-200, 200), y + rng.uniform(-200, 200), g, rng.uniform(0, 360))
                        n += 1
                elif pile < 0.65:
                    yput(TIMBER, x, y, g, math.degrees(math.atan2(dy, dx)) + rng.uniform(-10, 10), 1.5)
                    n += 1
                elif pile < 0.75:
                    yput(ANCHOR, x, y, g, rng.uniform(0, 360), 2.5)
                    n += 1
                elif pile < 0.85:
                    yput(CARGO_NET, x, y, g, rng.uniform(0, 360), 1.3)
                    n += 1
                else:
                    yput(FORKLIFT, x, y, g, rng.uniform(0, 360))
                    n += 1
            d += rng.uniform(1800, 3200)
    return n


def stairs_down(cx, cy, axis):
    # Two scaffold stair towers down the dock wall at the stern end, one each side of the ship.
    ux, uy = math.cos(math.radians(axis)), math.sin(math.radians(axis))
    vx, vy = -uy, ux
    n = 0
    for side in (-1, 1):
        bx, by = cx - ux * 9000 + vx * side * 2600, cy - uy * 9000 + vy * side * 2600
        for lv in range(3):
            yaw = axis + (0 if lv % 2 == 0 else 180)
            px, py = rot(128, -256, yaw)
            yput(SCAF_STAIRS, bx + px, by + py, FLOOR_Z + lv * 505 * 0.86, yaw, (1, 1, 0.86))
            n += 1
    return n


def dock_floor(rng, dx, dy, axis, keep):
    # Work on the dock floor: timber stacks, hull plates waiting to go on, barrels, nets and winches,
    # kept clear of the two hulls (keep = list of (x, y, half length, half width) along the axis).
    ux, uy = math.cos(math.radians(axis)), math.sin(math.radians(axis))
    n = 0
    for _ in range(900):
        x, y = dx + rng.uniform(-11000, 11000), dy + rng.uniform(-11000, 11000)
        px, py = to_px(x, y)
        if not in_poly(DOCK, px, py) or edge_px(DOCK, px, py) < 4:
            continue
        if any(abs((x - kx) * ux + (y - ky) * uy) < hl and abs(-(x - kx) * uy + (y - ky) * ux) < hw
               for kx, ky, hl, hw in keep):
            continue
        roll = rng.random()
        if roll < 0.3:
            yput(TIMBER, x, y, FLOOR_Z, axis + rng.choice((0, 90)) + rng.uniform(-8, 8), 1.6)
        elif roll < 0.5:
            for j in range(rng.randint(2, 4)):
                yput(HULL_PLATE, x + j * 90, y + j * 20, FLOOR_Z, axis + rng.uniform(-6, 6), 1.0, 0, rng.uniform(-10, -4))
        elif roll < 0.7:
            for j in range(rng.randint(2, 5)):
                yput(rng.choice(BARRELS), x + rng.uniform(-220, 220), y + rng.uniform(-220, 220), FLOOR_Z, rng.uniform(0, 360))
        elif roll < 0.85:
            yput(CARGO_NET, x, y, FLOOR_Z, rng.uniform(0, 360), 1.4)
        else:
            yput(WINCH, x, y, FLOOR_Z, rng.uniform(0, 360))
        n += 1
        if n >= 110:
            break
    return n


def paint_yard():
    gravel = Painter(GRAVEL)
    mud = Painter(MUD)
    xs = [world(px, py)[0] for px, py in YZONE]
    ys = [world(px, py)[1] for px, py in YZONE]
    for j in range(max(0, int((min(ys) - OY) / STEP)), min(RY, int((max(ys) - OY) / STEP) + 1)):
        y = OY + j * STEP
        for i in range(max(0, int((min(xs) - OX) / STEP)), min(RX, int((max(xs) - OX) / STEP) + 1)):
            x = OX + i * STEP
            px, py = to_px(x, y)
            if not in_poly(YZONE, px, py):
                continue
            k = j * RX + i
            # The ground material blends layers with a hard threshold, so a plain feather still shows as a ruled
            # line: let the edge wander by up to ~10 px instead.
            wob = 10.0 * ragged(x * 0.9, y * 0.9) + 4.0 * ragged(x * 3.7 + 900.0, y * 3.7)
            e = max(0.0, min(1.0, (edge_px(YZONE, px, py) - 2 - wob) / 6.0))
            if in_poly(DOCK, px, py):
                mud.w[k] = 0.9
                gravel.w[k] = 0.5
            else:
                gravel.w[k] = e * (0.55 + 0.4 * ragged(x, y))
    return merge_layer(GRAVEL, gravel.w, YZONE), merge_layer(MUD, mud.w, YZONE)


def trim_yard_edge(pad=3000.0, reach_px=15.0):
    # merge_layer only ever raises the shared gravel layer, so an older, ruler-straight yard edge survives a
    # repaint. This lowers the gravel to the wandering edge paint_yard now uses. Roads that cross the trimmed
    # band lose their gravel too: run place_wilds' paint_roads(road_lines()) afterwards.
    old = list(LSE.get_weightmap_data(LAND, 'Layer', GRAVEL))
    xs = [world(px, py)[0] for px, py in YZONE]
    ys = [world(px, py)[1] for px, py in YZONE]
    n = 0
    for j in range(max(0, int((min(ys) - pad - OY) / STEP)), min(RY, int((max(ys) + pad - OY) / STEP) + 1)):
        y = OY + j * STEP
        for i in range(max(0, int((min(xs) - pad - OX) / STEP)), min(RX, int((max(xs) + pad - OX) / STEP) + 1)):
            x = OX + i * STEP
            px, py = to_px(x, y)
            d = edge_px(YZONE, px, py)
            if in_poly(YZONE, px, py):
                if in_poly(DOCK, px, py):
                    continue
                wob = 10.0 * ragged(x * 0.9, y * 0.9) + 4.0 * ragged(x * 3.7 + 900.0, y * 3.7)
                e = max(0.0, min(1.0, (d - 2 - wob) / 6.0))
                if e >= 1.0:
                    continue
                target = e * (0.55 + 0.4 * ragged(x, y))
            elif d < reach_px:
                target = 0.0
            else:
                continue
            k = j * RX + i
            if old[k] > target + 0.01:
                old[k] = target
                n += 1
    LSE.set_weightmap_data(LAND, 'Layer', GRAVEL, old)
    return n


async def main_yard(seed=3, paint_ground=True):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(YARD):
            a.destroy_actor()
    rng = random.Random(seed)
    dx, dy, axis = dock_frame()
    vx0, vy0 = -math.sin(math.radians(axis)), math.cos(math.radians(axis))
    cx, cy = dx - vx0 * 3500, dy - vy0 * 3500           # galleon a little off the dock's middle
    out = {}
    await ship(cx, cy, axis)
    out['scaffold'] = scaffold_walls(cx, cy, axis, rng=rng)
    # A longship laid up on blocks in the other half of the dock.
    lx, ly = dx + vx0 * 7000, dy + vy0 * 7000
    ls = await prefab(LONGSHIP, lx, ly, FLOOR_Z + 384 + 150, axis, 'LaidUpLongship')
    ls[0].set_actor_scale3d(unreal.Vector(1.4, 1.4, 1.4))
    for k in range(-3, 4):
        px, py = rot(128, -128, axis)
        bx, by = lx + math.cos(math.radians(axis)) * k * 600, ly + math.sin(math.radians(axis)) * k * 600
        yput(BLOCK, bx + px, by + py, FLOOR_Z - 5, axis)
    out['stairs'] = stairs_down(cx, cy, axis)
    out['floor'] = dock_floor(rng, dx, dy, axis, [(cx, cy, 8000, 2600), (lx, ly, 3200, 900)])
    ux, uy = math.cos(math.radians(axis)), math.sin(math.radians(axis))
    vx, vy = -uy, ux
    # Tower cranes on the long rims, jibs reaching over the hull.
    for side, along, jib in ((1, -4000, -90), (-1, 5000, 90)):
        x, y = dx + ux * along + vx * side * 13800, dy + uy * along + vy * side * 13800
        tower_crane(x, y, ground(x, y), axis + jib + side * 0)
    # Loading cranes along the stern-end quay.
    for k in (-1, 1):
        x, y = dx - ux * 13800 + vx * k * 6000, dy - uy * 13800 + vy * k * 6000
        yput(QUAY_CRANE, x, y, ground(x, y), axis, 2.6)
    out['containers'] = container_yard(rng)
    out['foundry'] = foundry(rng)
    out['clutter'] = clutter(rng, cx, cy)
    # Workshops south of the dock.
    for k, px in enumerate((725, 780)):
        x, y = world(px, 470)
        await prefab(WORKSHOP, x, y, ground(x, y), 180 * k, 'Workshop%d' % k)
    # Sky pier over the east cliff, a longship moored beside it.
    # The cliff edge runs at about px 880 here; the pier deck reaches past it.
    x, y = world(848, 405)
    await prefab(PIER, x, y + 13788, RIM_Z + 900, 90, 'SkyPier')
    x2, y2 = world(860, 385)
    await prefab(LONGSHIP, x2, y2 + 12860, RIM_Z + 200, 0, 'Longship')
    if paint_ground:
        out['paint'] = paint_yard()
    out['actors'] = sum(1 for a in ES.get_all_level_actors() if str(a.get_folder_path()).startswith(YARD))
    return out
