# Paints Harbour Town's streets onto the Cloudhaven landscape (run from the UEFN editor's Python): a packed
# gravel lane (target layer Layer2, T_Asteria_DirtGravel in MI_FortniteLandscape_Customizable_01) along the
# front of every house row, with soft, ragged edges. Lanes only cover ground near the row's level, so they
# stop where the terrace slopes away. Other painters can add rectangles with lane() before write().
import math
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Town/place_harbour_town.py', encoding='utf-8-sig').read())

LSE = unreal.get_editor_subsystem(unreal.LandscapeEditorSubsystem)
LAND = [a for a in ES.get_all_level_actors() if a.get_actor_label() == 'LS_Cloudhaven'][0]
_res = LSE.get_landscape_resolution(LAND)
RX, RY = _res.x, _res.y
_t = LAND.get_actor_transform()
OX, OY, STEP = _t.translation.x, _t.translation.y, _t.scale3d.x
GRAVEL = 'Layer2'
LANE = 700.0     # lane width in front of a house (cm)
FEATHER = 120.0  # soft edge


def ragged(x, y):
    # Cheap value noise (0..1) so lane edges and wear are not ruler-straight.
    return 0.5 + 0.25 * math.sin(x * 0.0031 + y * 0.0017) + 0.25 * math.sin(x * 0.0013 - y * 0.0041 + 1.7)


class Painter(object):
    def __init__(self, layer):
        self.layer = layer
        self.w = {}

    def rect(self, x0, x1, y0, y1, z=None, tol=150.0, strength=1.0):
        # Axis-aligned world rectangle, feathered; with z, only vertices whose ground is within tol of z.
        i0, i1 = int((x0 - FEATHER - OX) / STEP), int((x1 + FEATHER - OX) / STEP) + 1
        j0, j1 = int((y0 - FEATHER - OY) / STEP), int((y1 + FEATHER - OY) / STEP) + 1
        for j in range(max(0, j0), min(RY, j1 + 1)):
            y = OY + j * STEP
            for i in range(max(0, i0), min(RX, i1 + 1)):
                x = OX + i * STEP
                d = min(x - x0, x1 - x, y - y0, y1 - y) + FEATHER * (ragged(x, y) - 0.5)
                a = max(0.0, min(1.0, (d + FEATHER) / (2 * FEATHER)))
                if a <= 0:
                    continue
                if z is not None:
                    g = ground(x, y)
                    if g is None or abs(g - z) > tol:
                        continue
                a *= strength * (0.8 + 0.2 * ragged(y, x))
                k = j * RX + i
                if a > self.w.get(k, 0.0):
                    self.w[k] = a

    def strip(self, x0, y0, dx, dy, length, width, strength=1.0):
        # A feathered strip from (x0, y0) along the unit direction (dx, dy), length by width, any angle.
        ex, ey = x0 + dx * length, y0 + dy * length
        r = width / 2 + FEATHER
        i0 = int((min(x0, ex) - r - OX) / STEP)
        i1 = int((max(x0, ex) + r - OX) / STEP) + 1
        j0 = int((min(y0, ey) - r - OY) / STEP)
        j1 = int((max(y0, ey) + r - OY) / STEP) + 1
        for j in range(max(0, j0), min(RY, j1 + 1)):
            y = OY + j * STEP
            for i in range(max(0, i0), min(RX, i1 + 1)):
                x = OX + i * STEP
                u = (x - x0) * dx + (y - y0) * dy
                v = abs(-(x - x0) * dy + (y - y0) * dx)
                d = min(u, length - u, width / 2 - v) + FEATHER * (ragged(x, y) - 0.5)
                a = max(0.0, min(1.0, (d + FEATHER) / (2 * FEATHER))) * strength * (0.8 + 0.2 * ragged(y, x))
                k = j * RX + i
                if a > self.w.get(k, 0.0):
                    self.w[k] = a

    def write(self):
        data = [0.0] * (RX * RY)
        for k, a in self.w.items():
            data[k] = a
        LSE.set_weightmap_data(LAND, 'Layer', self.layer, data)
        return len(self.w)


def lanes(houses):
    # One lane per row of houses (same back line), from the first house to the last, in front of them.
    p = Painter(GRAVEL)
    rows = {}
    for x_back, y0, width in houses:
        rows.setdefault(x_back, []).append((y0 - width, y0))
    for x_back, spans in rows.items():
        x_front = x_back - DEPTH
        z = ground(x_front - LANE / 2, (spans[0][0] + spans[0][1]) / 2)
        p.rect(x_front - LANE, x_front + 100, min(s[0] for s in spans) - 500, max(s[1] for s in spans) + 500, z)
    # Footpaths down the slopes: each lane links to the next lane downhill (toward the harbour, world -X)
    # through a gap between the houses, so the streets form one walkable network.
    blocks = [(x - DEPTH, x, y - w, y) for x, y, w in houses] + [(x - DEPTH, x, y - w, y) for x, y, w in FRONT]
    lines = [(x_back - DEPTH, min(s[0] for s in spans) - 500, max(s[1] for s in spans) + 500)
             for x_back, spans in rows.items()]
    paths = []
    for xf, y0, y1 in lines:
        below = [l for l in lines if l[0] < xf - LANE - 1500 and l[1] < y1 and y0 < l[2]]
        if not below:
            continue
        bx, by0, by1 = max(below, key=lambda l: l[0])
        lo, hi = max(y0, by0) + 300, min(y1, by1) - 300
        for k in range(40):
            y = (lo + hi) / 2 + (k // 2 + 1) * 250 * (1 if k % 2 else -1) if k else (lo + hi) / 2
            if lo <= y <= hi and not any(x0 - 200 < xf and bx < x1 + 200 and yb0 - 350 < y < yb1 + 350
                                         for x0, x1, yb0, yb1 in blocks if x0 < xf - LANE and x1 > bx):
                p.rect(bx, xf - LANE + 50, y - 200, y + 200, strength=0.9)
                paths.append((bx, xf - LANE, y))
                break
    PATHS[:] = paths
    return p


PATHS = []  # (lower lane's front x, upper lane's bottom x, y) of each footpath, for the town dressing


def main_paint(market=None):
    # market: place_harbour.MARKET, the harbour market lane (gate point, inland direction, length).
    houses = main(build=False)
    p = lanes(houses)
    for gx, gy, ix, iy, length in (market or []):
        p.strip(gx - ix * 600, gy - iy * 600, ix, iy, length + 600, 900)
    return p.write()
