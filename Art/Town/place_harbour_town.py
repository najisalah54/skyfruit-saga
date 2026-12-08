# Harbour Town (run from the UEFN editor's Python after claytile.py): rows of ClayTile houses along the
# terraces that step down to the south harbour. Each house backs onto a terrace riser and faces the harbour
# (world -X) across a street; sites must be flat, inside the town zone and clear of other houses.
import math
import random
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Town/claytile.py', encoding='utf-8-sig').read())

FOLDER = 'Cloudhaven/HarbourTown'
MPP = 2.96
CENTRE_Y = -300000.0
# Cloudhaven.cs TownZone (map px), shrunk a little at its edges by the inside() margin.
TOWN = [(380, 635), (470, 615), (565, 628), (605, 690), (560, 770), (470, 800), (390, 775), (360, 705)]
DEPTH = 2 * TILE   # every house is two tiles deep
STREET = 600.0     # clear, flat ground in front of a house
WORLD = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()


def to_px(x, y):
    return 475 + (y - CENTRE_Y) / (MPP * 100), 450 - x / (MPP * 100)


def inside(x, y, margin_px=8):
    px, py = to_px(x, y)
    n, hit = len(TOWN), False
    for k in range(n):
        (x1, y1), (x2, y2) = TOWN[k], TOWN[(k + 1) % n]
        if (y1 > py) != (y2 > py) and px < x1 + (py - y1) * (x2 - x1) / (y2 - y1):
            hit = not hit
    if not hit:
        return False
    for k in range(n):
        (x1, y1), (x2, y2) = TOWN[k], TOWN[(k + 1) % n]
        dx, dy = x2 - x1, y2 - y1
        t = max(0, min(1, ((px - x1) * dx + (py - y1) * dy) / (dx * dx + dy * dy)))
        if math.hypot(px - x1 - t * dx, py - y1 - t * dy) < margin_px:
            return False
    return True


def ground(x, y):
    hit = unreal.SystemLibrary.line_trace_single(WORLD, unreal.Vector(x, y, 80000), unreal.Vector(x, y, -20000),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [],
                                                 unreal.DrawDebugTrace.NONE, True)
    t = hit.to_tuple() if hit else None
    return t[4].z if t else None


def site(x_back, y0, width):
    if not inside(x_back - DEPTH / 2, y0 - width / 2):
        return None
    here, behind = ground(x_back - 200, y0 - width * 0.5), ground(x_back + 1300, y0 - width * 0.5)
    if here is None or behind is None or behind - here < 300:
        return None
    # House footprint in world: x from x_back - DEPTH to x_back, y from y0 - width to y0 (yaw -90 turns local
    # +X to world -Y and local +Y to world +X, so the house's south front faces world -X).
    pts = [(x_back - d, y0 - f * width) for d in (0, DEPTH * 0.5, DEPTH, DEPTH + STREET) for f in (0, 0.5, 1)]
    zs = [ground(x, y) for x, y in pts]
    if None in zs or not all(inside(x, y) for x, y in pts):
        return None
    if max(zs) - min(zs) > 60:
        return None
    # Backs onto a riser: the ground just behind the house is clearly higher.
    behind = ground(x_back + 1300, y0 - width * 0.5)
    if behind is None or behind - max(zs) < 300:
        return None
    return min(zs)


def main(seed=21, build=True, limit=80):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(FOLDER):
            ES.destroy_actor(a)
    rng = random.Random(seed)
    # Bounding box of the town zone in world space.
    xs = [(450 - py) * MPP * 100 for px, py in TOWN]
    ys = [CENTRE_Y + (px - 475) * MPP * 100 for px, py in TOWN]
    placed = []
    n = 0
    # Walk each row line (x) from north to south; along it, walk west from the east end placing houses.
    for x_back in range(int(max(xs)), int(min(xs)), -150):
        y = max(ys)
        while y > min(ys):
            w = rng.choice([2, 2, 3, 3, 3, 4])
            width = w * TILE
            # One row per terrace: no other house within 35 m in front or behind.
            if any(abs(x_back - px) < 3500 and y - width - 300 < py and py - pw - 300 < y
                   for px, py, pw in placed):
                y -= 300
                continue
            z = site(x_back, y, width)
            if z is None:
                y -= 300
                continue
            storeys = 2 if rng.random() < 0.3 else 1
            placed.append((x_back, y, width))
            if build and n < limit:
                # Local origin is the house's south-west corner: with yaw -90 that is world (x_back - DEPTH, y).
                h = House(x_back - DEPTH, y, z, -90, FOLDER + '/House_%02d' % n)
                h.build(w, storeys, rng)
                h.dress(w, rng)
            n += 1
            y -= width + rng.uniform(800, 2500)
    print('harbour town: %d house sites' % n)
    return n
