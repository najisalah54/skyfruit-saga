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
STREET = 700.0     # lane between an uphill and a downhill row of houses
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
    # Landscape height only: houses and props already placed are skipped, so the sites come out the same
    # whether or not the town is standing.
    top = 80000.0
    for _ in range(8):
        hit = unreal.SystemLibrary.line_trace_single(WORLD, unreal.Vector(x, y, top), unreal.Vector(x, y, -20000),
                                                     unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [],
                                                     unreal.DrawDebugTrace.NONE, True)
        t = hit.to_tuple() if hit else None
        if not t:
            return None
        if 'Landscape' in t[9].get_class().get_name():
            return t[4].z
        top = t[4].z - 5
    return None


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


def site_front(x_edge, y0, width, z_lane):
    # A house on the downhill side of the lane, its front on the lane edge (x_edge) facing world +X. The
    # ground under it may fall away (a plinth covers up to ~7 m) but must not rise above the floor.
    pts = [(x_edge - d, y0 - f * width) for d in (0, DEPTH * 0.5, DEPTH) for f in (0, 0.5, 1)]
    zs = [ground(x, y) for x, y in pts]
    if None in zs or not all(inside(x, y) for x, y in pts):
        return None
    if max(zs) > z_lane + 40 or min(zs) < z_lane - 650:
        return None
    return z_lane


def overlaps(rects, x0, x1, y0, y1, gap=300):
    return any(x0 - gap < bx1 and bx0 < x1 + gap and y0 - gap < by1 and by0 < y1 + gap
               for bx0, bx1, by0, by1 in rects)


def main(seed=21, build=True, limit=90):
    # Houses in pairs of rows on every terrace: an uphill row backing onto the riser and a downhill row across
    # a lane (STREET wide) facing it, so each terrace has a real street. build=False only finds the sites
    # (the street painter and town dressing reuse them); FRONT then holds the downhill houses.
    global FRONT
    if build:
        for a in ES.get_all_level_actors():
            if str(a.get_folder_path()).startswith(FOLDER + '/House_'):
                ES.destroy_actor(a)
    rng = random.Random(seed)
    # Bounding box of the town zone in world space.
    xs = [(450 - py) * MPP * 100 for px, py in TOWN]
    ys = [CENTRE_Y + (px - 475) * MPP * 100 for px, py in TOWN]
    placed, FRONT, rects = [], [], []
    n = 0

    def house(x, y, z, yaw, w, plinth):
        if build and n < limit:
            h = House(x, y, z, yaw, FOLDER + '/House_%02d' % n)
            # Own random stream per house, so the sites are the same whether or not houses are built.
            hr = random.Random(seed * 1000 + n)
            h.build(w, 2 if hr.random() < 0.35 else 1, hr)
            h.dress(w, hr)
            if plinth:
                h.plinth(w, ground)

    # Walk each row line (x) from north to south; along it, walk west from the east end placing houses.
    for x_back in range(int(max(xs)), int(min(xs)), -150):
        y = max(ys)
        while y > min(ys) and n < limit:
            w = rng.choice([2, 3, 3, 4, 4, 5])
            width = w * TILE
            # One uphill row per terrace: no other uphill house within 35 m in front or behind.
            if any(abs(x_back - px) < 3500 and y - width - 300 < py and py - pw - 300 < y
                   for px, py, pw in placed) or overlaps(rects, x_back - DEPTH, x_back, y - width, y):
                y -= 300
                continue
            z = site(x_back, y, width)
            if z is None:
                y -= 300
                continue
            placed.append((x_back, y, width))
            rects.append((x_back - DEPTH, x_back, y - width, y))
            # Local origin is the house's south-west corner: with yaw -90 that is world (x_back - DEPTH, y).
            house(x_back - DEPTH, y, z, -90, w, False)
            n += 1
            # Across the lane: a downhill house facing this one (yaw 90: origin at its front-left corner).
            x_edge = x_back - DEPTH - STREET
            w2 = rng.choice([2, 3, 3, 4])
            y2 = y - rng.uniform(0, max(0.0, width - 2 * TILE))
            z2 = site_front(x_edge, y2, w2 * TILE, z)
            if rng.random() < 0.75 and z2 is not None and not overlaps(rects, x_edge - DEPTH, x_edge, y2 - w2 * TILE, y2):
                FRONT.append((x_edge, y2, w2 * TILE))
                rects.append((x_edge - DEPTH, x_edge, y2 - w2 * TILE, y2))
                house(x_edge, y2 - w2 * TILE, z2, 90, w2, True)
                n += 1
            y -= width + rng.uniform(900, 2400)
    print('harbour town: %d houses' % n)
    return placed
