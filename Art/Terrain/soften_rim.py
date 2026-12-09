# Rolls the island's grass rim down onto the cliff rocks: run from the UEFN editor's Python, after
# raise_cliff_rocks.py. The landscape used to end in its own vertical wall a few metres above the rock tops,
# which showed as a dark sawtooth band. Here the last BAND cm of ground slopes down to just under the rock
# top outside it, and everything standing on that ground moves with it.
# Rims with buildings on them (harbour, lighthouse, shipyard, cannon, caves, waterfalls) are left alone.
# Safe to run again: the band is rebuilt from the ground just inland of it, which this never touches.
import math
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Caves/place_caves.py').read())   # LSE, LAND, OX, OY, STEP, RX, RY, ES

EDGE_CSV = 'C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_edge.csv'
BAND = 1500.0          # width of the slope (cm)
INSET = 150.0          # the csv line runs this far outside the grass
MAX_DROP = 900.0
TUCK = 50.0            # ground ends this far under the rock top
KEEP = ['Cloudhaven/HarbourTown', 'Cloudhaven/Harbour', 'Cloudhaven/Water', 'Cloudhaven/CloudPaths',
        'Cloudhaven/RustShipyard', 'Cloudhaven/CliffCaves', 'Cloudhaven/SkyLighthouse', 'Cloudhaven/CannonPoint',
        'Cloudhaven/CascadeGorge', 'Cloudhaven/EngineDeck']
KEEP_R = 3500.0        # a rim point this close to a kept actor is not touched
RIDE_SKIP = ['Cloudhaven/CliffRocks', 'Cloudhaven/Islets', 'Cloudhaven/Clouds']
WORLD = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def edge():
    out = []
    for line in open(EDGE_CSV).read().split():
        x, y, z, yaw = [float(v) for v in line.split(',')]
        out.append((x, y - 300000.0, z, math.cos(math.radians(yaw)), math.sin(math.radians(yaw))))
    return out


def rock_top(x, y):
    hit = unreal.SystemLibrary.line_trace_single(WORLD, unreal.Vector(x, y, 60000.0), unreal.Vector(x, y, 0.0),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [],
                                                 unreal.DrawDebugTrace.NONE, True)
    t = hit.to_tuple() if hit else None
    if t and t[9] and str(t[9].get_folder_path()) == 'Cloudhaven/CliffRocks':
        return t[4].z
    return None


def bilinear(h, x, y):
    fi, fj = (x - OX) / STEP, (y - OY) / STEP
    i, j = int(fi), int(fj)
    if i < 0 or j < 0 or i >= RX - 1 or j >= RY - 1:
        return None
    a, b = fi - i, fj - j
    return (h[j * RX + i] * (1 - a) + h[j * RX + i + 1] * a) * (1 - b) + (h[(j + 1) * RX + i] * (1 - a) + h[(j + 1) * RX + i + 1] * a) * b


def soften_rim():
    pts = edge()
    n = len(pts)
    actors = ES.get_all_level_actors()
    # Rim points to leave alone.
    cells = {}
    for k, p in enumerate(pts):
        cells.setdefault((int(p[0] // 4000), int(p[1] // 4000)), []).append(k)
    keep = set()
    for a in actors:
        f = str(a.get_folder_path())
        if not any(f.startswith(kf) for kf in KEEP):
            continue
        q = a.get_actor_location()
        for di in (-1, 0, 1):
            for dj in (-1, 0, 1):
                for k in cells.get((int(q.x // 4000) + di, int(q.y // 4000) + dj), ()):
                    if (pts[k][0] - q.x) ** 2 + (pts[k][1] - q.y) ** 2 < KEEP_R ** 2:
                        keep.add(k)
    h = LSE.get_heightmap_data(LAND, 'Layer')
    # How far each rim point's ground has to come down: to just under the rock top outside it.
    drop = [0.0] * n
    known = set()
    for k, (x, y, z, ox, oy) in enumerate(pts):
        if k in keep:
            continue
        rim = bilinear(h, x - ox * (INSET + BAND), y - oy * (INSET + BAND))
        tops = [t for t in (rock_top(x + ox * d, y + oy * d) for d in (150.0, 450.0, 800.0)) if t is not None]
        if rim is None or not tops:
            continue
        drop[k] = max(0.0, min(MAX_DROP, rim - (max(tops) - TUCK)))
        known.add(k)
    # A rim point that looks out between two rocks takes its neighbours' amount, so no stub of wall is left there.
    filled = list(drop)
    for k in range(n):
        if k in keep or k in known:
            continue
        near = [drop[(k + d) % n] for d in (-3, -2, -1, 1, 2, 3) if (k + d) % n in known]
        if near:
            filled[k] = sum(near) / len(near)
    drop = filled
    for _ in range(2):                      # ease the amounts along the rim so the slope has no steps
        drop = [0.0 if k in keep else (drop[k - 1] + 2 * drop[k] + drop[(k + 1) % n]) / 4.0 for k in range(n)]
    # Rebuild the band cell by cell from the nearest rim segment.
    best = {}
    for k in range(n):
        a, b = pts[k], pts[(k + 1) % n]
        if drop[k] < 20.0 and drop[(k + 1) % n] < 20.0:
            continue
        sx, sy = b[0] - a[0], b[1] - a[1]
        L2 = sx * sx + sy * sy
        i0, i1 = int((min(a[0], b[0]) - BAND - 400 - OX) / STEP), int((max(a[0], b[0]) + BAND + 400 - OX) / STEP) + 1
        j0, j1 = int((min(a[1], b[1]) - BAND - 400 - OY) / STEP), int((max(a[1], b[1]) + BAND + 400 - OY) / STEP) + 1
        for j in range(max(0, j0), min(RY, j1)):
            y = OY + j * STEP
            for i in range(max(0, i0), min(RX, i1)):
                x = OX + i * STEP
                t = max(0.0, min(1.0, ((x - a[0]) * sx + (y - a[1]) * sy) / L2))
                qx, qy = a[0] + sx * t, a[1] + sy * t
                d2 = (x - qx) ** 2 + (y - qy) ** 2
                c = j * RX + i
                if c in best and best[c][0] <= d2:
                    continue
                ox, oy = a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t
                inland = -((x - qx) * ox + (y - qy) * oy) - INSET
                best[c] = (d2, inland, drop[k] + (drop[(k + 1) % n] - drop[k]) * t, x, y, ox, oy)
    delta = {}
    for c, (d2, inland, dr, x, y, ox, oy) in best.items():
        if inland >= BAND or inland < -700.0 or dr < 20.0:
            continue
        if inland <= 0.0:
            ref = bilinear(h, x - ox * (BAND - inland), y - oy * (BAND - inland))   # ground at the band's inland end
            w = 1.0
        else:
            ref = bilinear(h, x - ox * (BAND - inland), y - oy * (BAND - inland))
            w = 1.0 - smooth(inland / BAND)
        if ref is None:
            continue
        new = ref - dr * w if inland > 0.0 else min(h[c], ref - dr)
        if abs(new - h[c]) > 1.0:
            delta[c] = new - h[c]
    old = {c: h[c] for c in delta}
    for c, d in delta.items():
        h[c] += d
    LSE.set_heightmap_data(LAND, 'Layer', h)
    # Everything that stood on the changed ground goes down with it.
    moved = 0
    for a in actors:
        f = str(a.get_folder_path())
        if any(f.startswith(s) for s in RIDE_SKIP + KEEP) or 'Landscape' in a.get_class().get_name():
            continue
        q = a.get_actor_location()
        i, j = int(round((q.x - OX) / STEP)), int(round((q.y - OY) / STEP))
        c = j * RX + i
        if c in delta and abs(delta[c]) > 8.0 and abs(q.z - old[c]) < 400.0:
            a.modify()
            a.set_actor_location(unreal.Vector(q.x, q.y, q.z + delta[c]), False, False)
            moved += 1
    drops = sorted(d for d in drop if d >= 20.0)
    return {'rim points': n, 'kept': len(keep), 'sloped': len(drops), 'median drop': int(drops[len(drops) // 2]) if drops else 0,
            'cells': len(delta), 'actors moved': moved}
