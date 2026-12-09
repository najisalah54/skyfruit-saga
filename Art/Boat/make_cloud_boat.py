# Writes the Cloud Skiff, Skyfruit Saga's flying ferry, as two OBJ files. Run with any Python 3:
#   python make_cloud_boat.py
#   SM_CloudBoat.obj         the boat: hull, deck, cabin, mast, sail, wing fins and tail fluke
#   SM_CloudBoat_Clouds.obj  the cloud bed it rides on, with a wake of puffs trailing behind the stern
# Units are centimetres, Z is up, the bow points along +X and the origin is on the deck amidships.
# Every `usemtl` group becomes one material slot (see make_boat_materials.py). The moving parts carry
# their animation in the UVs, so the materials can move them without any bones:
#   Sail, SailAccent, SailEmblem   U across the sail, V from the yard (0) down to the boom (1)
#   FinCanvas, FinWood             U from the hinge (0) out to the tip (1)
#   Cloud                          U is one random phase per puff, V the height inside the puff
import math, os, random

OUT = os.path.dirname(os.path.abspath(__file__))

L = 1500.0        # hull length
W = 270.0         # half beam
X0 = -L / 2
WALL = 14.0       # bulwark thickness
MAST_X = 80.0


# --- small vector helpers -------------------------------------------------------------------------------
def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def mul(a, s): return (a[0] * s, a[1] * s, a[2] * s)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def norm(a):
    ln = math.sqrt(dot(a, a))
    return (a[0] / ln, a[1] / ln, a[2] / ln) if ln > 1e-9 else (0.0, 0.0, 1.0)


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def lerp(a, b, t): return a + (b - a) * t
def lerp3(a, b, t): return (lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t))


class Mesh:
    """Triangles grouped by material. Faces that share a `group` are shaded smooth; group None is flat."""

    def __init__(self):
        self.tris = []      # (material, group, (p0, p1, p2), (uv0, uv1, uv2))
        self._auto = 0

    def group(self):
        self._auto += 1
        return self._auto

    def tri(self, mat, grp, p, uv, out=None):
        n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
        if dot(n, n) < 1e-10:
            return
        if out is not None:
            c = mul(add(add(p[0], p[1]), p[2]), 1 / 3.0)
            o = out(c) if callable(out) else out
            if dot(n, o) < 0:
                p = (p[0], p[2], p[1])
                uv = (uv[0], uv[2], uv[1])
        self.tris.append((mat, grp, tuple(p), tuple(uv)))

    def quad(self, mat, grp, p, uv=None, out=None):
        uv = uv or ((0, 0), (1, 0), (1, 1), (0, 1))
        self.tri(mat, grp, (p[0], p[1], p[2]), (uv[0], uv[1], uv[2]), out)
        self.tri(mat, grp, (p[0], p[2], p[3]), (uv[0], uv[2], uv[3]), out)

    def grid(self, mat, grp, P, UV=None, out=None):
        for i in range(len(P) - 1):
            for j in range(len(P[i]) - 1):
                uv = None
                if UV:
                    uv = (UV[i][j], UV[i + 1][j], UV[i + 1][j + 1], UV[i][j + 1])
                self.quad(mat, grp, (P[i][j], P[i + 1][j], P[i + 1][j + 1], P[i][j + 1]), uv, out)

    def box(self, mat, lo, hi, uv=None):
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        c = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
        v = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
        for a, b, cc, d in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (3, 0, 4, 7)):
            q = (v[a], v[b], v[cc], v[d])
            fc = mul(add(add(q[0], q[1]), add(q[2], q[3])), 0.25)
            self.quad(mat, None, q, (uv,) * 4 if uv else None, out=sub(fc, c))

    def tube(self, mat, path, radii, seg=10, uvs=None, caps=True):
        """Round bar along a polyline. uvs: one (u, v) per path point, shared by the whole ring."""
        grp = self.group()
        rings = []
        up = (0.0, 0.0, 1.0)
        for i, p in enumerate(path):
            a = path[max(0, i - 1)]
            b = path[min(len(path) - 1, i + 1)]
            t = norm(sub(b, a))
            ref = up if abs(t[2]) < 0.9 else (1.0, 0.0, 0.0)
            s = norm(cross(t, ref))
            u = cross(s, t)
            r = radii[i] if isinstance(radii, (list, tuple)) else radii
            rings.append([add(p, add(mul(s, r * math.cos(2 * math.pi * k / seg)), mul(u, r * math.sin(2 * math.pi * k / seg))))
                          for k in range(seg + 1)])
        for i in range(len(path) - 1):
            mid = mul(add(path[i], path[i + 1]), 0.5)
            for k in range(seg):
                q = (rings[i][k], rings[i + 1][k], rings[i + 1][k + 1], rings[i][k + 1])
                if uvs:
                    uv = (uvs[i], uvs[i + 1], uvs[i + 1], uvs[i])
                else:
                    uv = ((k / seg, i), (k / seg, i + 1), ((k + 1) / seg, i + 1), ((k + 1) / seg, i))
                self.quad(mat, grp, q, uv, out=lambda c, m=mid: sub(c, m))
        if caps:
            for i, sign in ((0, -1), (len(path) - 1, 1)):
                t = norm(sub(path[min(len(path) - 1, 1)], path[0])) if i == 0 else norm(sub(path[-1], path[-2]))
                for k in range(seg):
                    uv = uvs[i] if uvs else (0.5, 0.5)
                    self.tri(mat, None, (path[i], rings[i][k], rings[i][k + 1]), (uv, uv, uv), out=mul(t, sign))

    def sphere(self, mat, c, r, scale=(1, 1, 1), seg=14, rings=8, uv=None):
        grp = self.group()
        P = []
        for i in range(rings + 1):
            th = math.pi * i / rings
            P.append([(c[0] + r * scale[0] * math.sin(th) * math.cos(2 * math.pi * k / seg),
                       c[1] + r * scale[1] * math.sin(th) * math.sin(2 * math.pi * k / seg),
                       c[2] + r * scale[2] * math.cos(th)) for k in range(seg + 1)])
        UV = [[uv or (k / seg, i / rings) for k in range(seg + 1)] for i in range(rings + 1)]
        self.grid(mat, grp, P, UV, out=lambda q: sub(q, c))

    # --- output ---
    def write(self, name, order):
        # Smooth normals: average the face normals (area-weighted) of faces in one group that share a position.
        acc = {}
        fn = []
        for mat, grp, p, uv in self.tris:
            n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
            fn.append(n)
            if grp is not None:
                for q in p:
                    k = (grp, round(q[0], 2), round(q[1], 2), round(q[2], 2))
                    a = acc.get(k, (0.0, 0.0, 0.0))
                    acc[k] = add(a, n)
        vi, ti, ni = {}, {}, {}
        verts, uvs, normals = [], [], []

        def index(table, store, key):
            if key not in table:
                table[key] = len(store)
                store.append(key)
            return table[key] + 1

        lines = {m: [] for m in order}
        for (mat, grp, p, uv), n in zip(self.tris, fn):
            face = []
            for q, t in zip(p, uv):
                nn = norm(n) if grp is None else norm(acc[(grp, round(q[0], 2), round(q[1], 2), round(q[2], 2))])
                face.append('%d/%d/%d' % (index(vi, verts, tuple(round(v, 3) for v in q)),
                                          index(ti, uvs, (round(t[0], 4), round(t[1], 4))),
                                          index(ni, normals, tuple(round(v, 4) for v in nn))))
            lines[mat].append('f ' + ' '.join(face) + '\n')
        with open(os.path.join(OUT, name + '.obj'), 'w') as f:
            f.write('# %s - generated by make_cloud_boat.py\n' % name)
            for v in verts:
                f.write('v %.3f %.3f %.3f\n' % v)
            for t in uvs:
                f.write('vt %.4f %.4f\n' % t)
            for n in normals:
                f.write('vn %.4f %.4f %.4f\n' % n)
            f.write('o %s\n' % name)
            for m in order:
                if lines[m]:
                    f.write('usemtl %s\n' % m)
                    f.writelines(lines[m])
        print('%s: %d triangles, %d vertices' % (name, len(self.tris), len(verts)))


# --- hull shape -----------------------------------------------------------------------------------------
def half_width(t):
    stern = 0.62 + 0.38 * smooth(t / 0.4)
    bow = 1.0 - max(0.0, (t - 0.52) / 0.48) ** 2.1
    return max(W * stern * bow, 5.0)


def sheer(t):       # gunwale height above the deck
    return 88.0 + 185.0 * max(0.0, (t - 0.55) / 0.45) ** 2 + 95.0 * max(0.0, (0.3 - t) / 0.3) ** 2


def keel(t):        # hull depth below the deck
    return 175.0 * (1 - 0.88 * max(0.0, (t - 0.6) / 0.4) ** 2) * (1 - 0.45 * max(0.0, (0.22 - t) / 0.22) ** 2)


def rake(t, z):     # the bow leans forward as it rises
    return 80.0 * max(0.0, (t - 0.6) / 0.4) ** 2 * (z / 265.0)


def hull_point(t, a, lap=0.0):
    """Point on the starboard outer hull: a = 0 at the keel, 1 at the gunwale."""
    w, s, d = half_width(t), sheer(t), keel(t)
    y = w * math.sin(a * math.pi / 2) ** 0.75 + lap * min(1.0, w / 80.0)
    z = -d + (s + d) * (1 - math.cos(a * math.pi / 2))
    return (X0 + L * t + rake(t, z), y, z)


def deck_edge(t):
    """Half width of the deck: where the inside of the bulwark meets z = 0."""
    s, d = sheer(t), keel(t)
    a0 = math.acos(1 - d / (s + d)) * 2 / math.pi
    return max(hull_point(t, a0)[1] - WALL, 0.5)


def mirror(p): return (p[0], -p[1], p[2])


def build_hull(m):
    NS, STRAKES, SUB, LAP = 44, 5, 4, 5.0
    ts = [i / NS for i in range(NS + 1)]
    axis_out = lambda c: (0.0, c[1], c[2] + 60.0)
    for side in (1, -1):
        fix = (lambda p: p) if side == 1 else mirror
        out_side = (lambda c: (0.0, side, -0.3))
        # Clinker planking: every strake laps over the one below, which gives real plank lines.
        for k in range(STRAKES):
            mat = 'Paint' if k == STRAKES - 1 else 'Hull'
            grp = m.group()
            P, UV = [], []
            for t in ts:
                row, uvrow = [], []
                for j in range(SUB + 1):
                    f = j / SUB
                    a = (k + f) / STRAKES
                    row.append(fix(hull_point(t, a, LAP * (1 - f) if k else 0.0)))
                    uvrow.append((t * L / 100.0, a * 4.0))
                P.append(row)
                UV.append(uvrow)
            m.grid(mat, grp, P, UV, out=lambda c: (0.0, c[1], c[2] - 20.0) if abs(c[1]) > 1 else (0, 0, -1))
            # The lap's little underside.
            if k:
                P = [[fix(hull_point(t, k / STRAKES, 0.0)), fix(hull_point(t, k / STRAKES, LAP))] for t in ts]
                m.grid(mat, None, P, out=(0, 0, -1))
        # Rail on top of the bulwark.
        grp = None
        rail = []
        for t in ts:
            w, s = half_width(t), sheer(t)
            x = X0 + L * t
            inner = max(w - 20.0, 0.5)
            pts = [(w + 6, s - 5), (w + 6, s + 9), (inner, s + 9), (inner, s - 5)]
            rail.append([fix((x + rake(t, z), y, z)) for y, z in pts])
        for j, o in ((0, (0, side, 0)), (1, (0, 0, 1)), (2, (0, -side, 0))):
            m.grid('Trim', m.group(), [[r[j], r[j + 1]] for r in rail], out=o)
        m.grid('Trim', None, [[r[3], r[0]] for r in rail], out=(0, 0, -1))
        # Inside of the bulwark, down to the deck.
        P, UV = [], []
        for t in ts:
            w, s = half_width(t), sheer(t)
            x = X0 + L * t
            top = (x + rake(t, s), max(w - WALL, 0.5), s)
            bot = (x, deck_edge(t), 0.0)
            P.append([fix(lerp3(bot, top, f / 3.0)) for f in range(4)])
            UV.append([(t * L / 100.0, f / 3.0) for f in range(4)])
        m.grid('Hull', m.group(), P, UV, out=(0, -side, 0.2))
        # Deck: planks run along the ship; V counts planks across.
        P, UV = [], []
        for t in ts:
            e = deck_edge(t)
            x = X0 + L * t
            P.append([fix((x, e * f / 3.0, 0.0)) for f in range(4)])
            UV.append([(x / 100.0, side * e * f / 3.0 / 100.0) for f in range(4)])
        m.grid('Deck', None, P, UV, out=(0, 0, 1))

    # Transom: a flat stern wall, closed across the top by the rail.
    s0, w0 = sheer(0), half_width(0)
    ring = [hull_point(0, a / 20.0) for a in range(21)]
    ring = [mirror(p) for p in reversed(ring)] + ring[1:]
    for x, o, mat in ((X0, (-1, 0, 0), 'Paint'), (X0 + WALL, (1, 0, 0), 'Hull')):
        c = (x, 0.0, -30.0)
        pts = [(x, p[1], p[2]) for p in ring]
        for i in range(len(pts) - 1):
            m.tri(mat, None, (c, pts[i], pts[i + 1]), ((0, 0),) * 3, out=o)
        m.tri(mat, None, (c, pts[-1], pts[0]), ((0, 0),) * 3, out=o)
    m.box('Trim', (X0 - 6, -w0 - 6, s0 - 5), (X0 + WALL + 6, w0 + 6, s0 + 9))
    # A gold star on the transom.
    star(m, 'Glow', (X0 - 3, 0.0, 10.0), 62.0, axis='x', depth=7.0)


def sweep(m, mat, path, half_y, half_t):
    """Square timber along a path in the XZ plane (keel, sternpost, prow)."""
    rings = []
    for i, p in enumerate(path):
        a, b = path[max(0, i - 1)], path[min(len(path) - 1, i + 1)]
        t = norm((b[0] - a[0], 0.0, b[1] - a[1]))
        n = (-t[2], 0.0, t[0])
        hy = half_y[i] if isinstance(half_y, list) else half_y
        ht = half_t[i] if isinstance(half_t, list) else half_t
        c = (p[0], 0.0, p[1])
        rings.append([add(c, add(mul(n, sn * ht), (0.0, sy * hy, 0.0))) for sn, sy in ((1, 1), (1, -1), (-1, -1), (-1, 1), (1, 1))])
    for i in range(len(path) - 1):
        mid = mul(add((path[i][0], 0.0, path[i][1]), (path[i + 1][0], 0.0, path[i + 1][1])), 0.5)
        for k in range(4):
            g = ('sweep', id(path), k)
            m.quad(mat, g, (rings[i][k], rings[i + 1][k], rings[i + 1][k + 1], rings[i][k + 1]), out=lambda c, mm=mid: sub(c, mm))
    for i, sgn in ((0, -1), (len(path) - 1, 1)):
        a, b = (path[0], path[1]) if i == 0 else (path[-2], path[-1])
        t = (b[0] - a[0], 0.0, b[1] - a[1])
        m.quad(mat, None, rings[i][:4], out=mul(t, sgn))


def star(m, mat, c, r, axis='x', depth=6.0, inner=0.36):
    """Four-point star, the game's emblem. Bevelled to a point on both faces."""
    pts = []
    for i in range(8):
        a = math.pi / 4 * i + math.pi / 2
        rr = r if i % 2 == 0 else r * inner
        u, v = rr * math.cos(a), rr * math.sin(a)
        pts.append(add(c, (0.0, u, v) if axis == 'x' else (u, 0.0, v)))
    off = (depth, 0.0, 0.0) if axis == 'x' else (0.0, depth, 0.0)
    for i in range(8):
        p, q = pts[i], pts[(i + 1) % 8]
        for tip, o in ((add(c, off), off), (sub(c, off), mul(off, -1))):
            m.tri(mat, None, (tip, p, q), ((0, 0),) * 3, out=o)


def build_timbers(m):
    # Sternpost down the transom, the keel, then the stem sweeping up into a hooked prow.
    path = [(X0 - 9, sheer(0) + 4), (X0 - 9, -keel(0) + 6)]
    for i in range(0, 41):
        t = i / 40.0
        path.append((X0 + L * t + rake(t, -keel(t)), -keel(t) - 9))
    path = path[:2] + path[3:]
    for i in range(1, 13):
        z = -keel(1) + (sheer(1) + keel(1)) * i / 12.0
        path.append((X0 + L + rake(1, z) + 8, z))
    hook = [(848, 300), (858, 345), (858, 392), (843, 432), (814, 452), (784, 446), (770, 424)]
    path += hook
    n = len(path)
    hy = [10.0] * (n - len(hook)) + [10, 10, 9.5, 9, 8, 7, 6]
    ht = [10.0] * (n - len(hook)) + [11, 11, 10.5, 10, 9, 8, 6]
    sweep(m, 'Trim', path, hy, ht)
    # The star lantern hanging under the hook.
    m.tube('Hull', [(772, 0, 424), (772, 0, 388)], 1.6, seg=6)
    star(m, 'Glow', (772, 0, 352), 40.0, axis='y', depth=13.0)
    m.sphere('Glow', (772, 0, 352), 13.0, seg=10, rings=6)


def sail_point(u, v):
    """u = -1..1 across, v = 0 at the yard .. 1 at the boom."""
    half = lerp(305.0, 265.0, v)
    z = lerp(742.0, 236.0, v)
    belly = 95.0 * (1 - u * u) * math.sin(math.pi * (0.1 + 0.9 * v) / 1.0) ** 0.8
    foot = 26.0 * u * u * v          # the bottom corners pull back to the boom
    return (MAST_X + 26.0 + belly - foot, half * u, z + 10.0 * (1 - u * u) * (v - 0.5) * 0.0)


def build_rig(m):
    # Mast with a gold ball and a pennant.
    m.tube('Trim', [(MAST_X, 0, -5), (MAST_X, 0, 420), (MAST_X, 0, 900)], [17, 14.5, 9.5], seg=14)
    m.sphere('Glow', (MAST_X, 0, 912), 17.0, seg=12, rings=8)
    P = [[(MAST_X - 6 - 150 * i / 6.0, 0.0, 872 + (1 - i / 6.0) * 26 * j - 13 * (1 - i / 6.0)) for j in (0, 1)] for i in range(7)]
    UV = [[(0.0, 0.5 * (1 - i / 6.0) + 0.02)] * 2 for i in range(7)]
    # (the pennant flutters like the sail: its V stays in the middle band so the mask is non-zero)
    UV = [[(i / 6.0, 0.5)] * 2 for i in range(7)]
    m.grid('SailAccent', m.group(), P, UV)
    # Yard and boom, with gold end caps.
    for z, half, r in ((750.0, 325.0, 8.5), (228.0, 285.0, 7.5)):
        m.tube('Trim', [(MAST_X + 20, -half, z), (MAST_X + 20, 0, z + 4), (MAST_X + 20, half, z)], r, seg=10)
        for s in (-1, 1):
            m.sphere('Glow', (MAST_X + 20, s * half, z), r * 1.5, seg=8, rings=6)
    # Sail: cream with sunset bands at the head and foot.
    NU, NV = 22, 22
    grp = m.group()
    for j in range(NV):
        mat = 'SailAccent' if j < 3 or j >= NV - 3 else 'Sail'
        P = [[sail_point(-1 + 2 * i / NU, (j + dj) / NV) for dj in (0, 1)] for i in range(NU + 1)]
        UV = [[(i / NU, (j + dj) / NV) for dj in (0, 1)] for i in range(NU + 1)]
        m.grid(mat, grp, P, UV, out=(1, 0, 0))
    # The star emblem lies on both faces of the sail and shares its UVs, so it flutters with it.
    def emblem(a, rr):
        R = 135.0    # star radius in cm, on a sail about 570 wide and 506 tall
        u, v = R * rr * math.cos(a) / 285.0, 0.5 - R * rr * math.sin(a) / 506.0
        return u, v
    for off in (2.5, -2.5):
        grp = m.group()
        for i in range(8):
            a0 = math.pi / 4 * i + math.pi / 2
            a1 = a0 + math.pi / 4
            r0, r1 = (1.0, 0.36) if i % 2 == 0 else (0.36, 1.0)
            N = 5
            def pt(f, g):   # f: centre -> edge, g: along the edge
                u0, v0 = emblem(a0, r0 * f)
                u1, v1 = emblem(a1, r1 * f)
                u, v = lerp(u0, u1, g), lerp(v0, v1, g)
                p = sail_point(u, v)
                return (p[0] + off, p[1], p[2]), ((u + 1) / 2, v)
            for a in range(N):
                for b in range(N - a):
                    f0, f1 = (a + b) / N, (a + b + 1) / N
                    def corner(aa, bb):
                        f = (aa + bb) / N
                        return pt(f, bb / (aa + bb) if aa + bb else 0.0)
                    A, B, C = corner(a, b), corner(a + 1, b), corner(a, b + 1)
                    m.tri('SailEmblem', grp, (A[0], B[0], C[0]), (A[1], B[1], C[1]), out=(off, 0, 0))
                    if a + b < N - 1:
                        D = corner(a + 1, b + 1)
                        m.tri('SailEmblem', grp, (B[0], D[0], C[0]), (B[1], D[1], C[1]), out=(off, 0, 0))
    # Shrouds from the masthead to the rails.
    for sx in (-170.0, 150.0):
        for side in (-1, 1):
            t = (MAST_X + sx - X0) / L
            m.tube('Hull', [(MAST_X, 0, 800), (MAST_X + sx, side * (half_width(t) - 8), sheer(t) + 8)], 2.2, seg=6, caps=False)


def build_cabin(m):
    x0, x1, hw, h = -705.0, -455.0, 108.0, 165.0
    m.box('Trim', (x0, -hw, 0), (x1, hw, h))
    # Barrel roof with an overhang.
    N, rise, ov = 12, 58.0, 18.0
    grp = m.group()
    P = []
    for i in range(N + 1):
        a = math.pi * i / N
        y = -(hw + ov) * math.cos(a)
        z = h + rise * math.sin(a)
        P.append([(x0 - ov * 0.4, y, z), (x1 + ov, y, z)])
    m.grid('Paint', grp, P, out=lambda c: (0, c[1] * 0.2, 1))
    m.grid('Paint', None, [[(x0 - ov * 0.4, -(hw + ov), h), (x1 + ov, -(hw + ov), h)], [(x0 - ov * 0.4, hw + ov, h), (x1 + ov, hw + ov, h)]], out=(0, 0, -1))
    for x, o in ((x0 - ov * 0.4, (-1, 0, 0)), (x1 + ov, (1, 0, 0))):
        for i in range(N):
            m.tri('Paint', None, ((x, 0, h), (x, P[i][0][1], P[i][0][2]), (x, P[i + 1][0][1], P[i + 1][0][2])), ((0, 0),) * 3, out=o)
    m.box('Trim', (x0 - ov * 0.4 - 3, -7, h + rise - 6), (x1 + ov + 3, 7, h + rise + 7))     # ridge beam
    # Door and lit portholes.
    m.box('Hull', (x1, -36, 0), (x1 + 4, 36, 132))
    m.sphere('Glow', (x1 + 6, 22, 66), 5.0, seg=8, rings=6)

    def porthole(c, axis):
        ring, glass = [], []
        for k in range(17):
            a = 2 * math.pi * k / 16
            d = (math.cos(a), math.sin(a))
            if axis == 'x':
                ring.append([(c[0], c[1] + d[0] * r, c[2] + d[1] * r) for r in (17.0, 25.0)])
            else:
                ring.append([(c[0] + d[0] * r, c[1], c[2] + d[1] * r) for r in (17.0, 25.0)])
        o = (1, 0, 0) if axis == 'x' else (0, 1 if c[1] > 0 else -1, 0)
        m.grid('Paint', None, ring, out=o)
        for k in range(16):
            m.tri('Glow', None, (c, ring[k][0], ring[k + 1][0]), ((0, 0),) * 3, out=o)
    for y in (-72.0, 72.0):
        porthole((x1 + 1.5, y, 105.0), 'x')
    for side in (-1, 1):
        for x in (-640.0, -520.0):
            porthole((x, side * (hw + 1.5), 100.0), 'y')


def build_cargo(m):
    # Crates of Skyfruit on the foredeck.
    rng = random.Random(7)
    for (x, y, s) in ((390.0, -70.0, 62.0), (455.0, 40.0, 54.0), (385.0, 30.0, 46.0)):
        m.box('Hull', (x - s / 2, y - s / 2, 0), (x + s / 2, y + s / 2, s * 0.8))
        m.box('Trim', (x - s / 2 - 2, y - s / 2 - 2, s * 0.8 - 7), (x + s / 2 + 2, y + s / 2 + 2, s * 0.8))
        for k in range(4):
            fx = x + (k % 2 - 0.5) * s * 0.42 + rng.uniform(-3, 3)
            fy = y + (k // 2 - 0.5) * s * 0.42 + rng.uniform(-3, 3)
            m.sphere('Fruit', (fx, fy, s * 0.8 + 7), s * 0.19, seg=10, rings=6)
    # A coil of rope and a barrel by the mast.
    m.tube('Trim', [(170, 120, 0), (170, 120, 30), (170, 120, 62)], [24, 28, 23], seg=12)
    m.tube('Paint', [(170, 120, 14), (170, 120, 19)], 29, seg=12, caps=False)
    m.tube('Paint', [(170, 120, 44), (170, 120, 49)], 28, seg=12, caps=False)


def fan(m, hinge, dirs, lengths, normal, rib_r=5.0):
    """A canvas fin stretched over wooden ribs. U runs from the hinge (0) to the tip (1) for the flap."""
    NA, NR = 6, 8
    n = len(dirs)
    grp = m.group()
    for i in range(n - 1):
        P, UV = [], []
        for a in range(NA + 1):
            f = a / NA
            d = norm(lerp3(dirs[i], dirs[i + 1], f))
            ln = lerp(lengths[i], lengths[i + 1], f) * (1 - 0.16 * math.sin(math.pi * f))
            sag = -10.0 * math.sin(math.pi * f)
            P.append([add(add(hinge, mul(d, ln * (0.12 + 0.88 * r / NR))), mul(normal, sag * r / NR)) for r in range(NR + 1)])
            UV.append([(0.12 + 0.88 * r / NR, (i + f) / (n - 1)) for r in range(NR + 1)])
        m.grid('FinCanvas', grp, P, UV, out=normal)
    for d, ln in zip(dirs, lengths):
        d = norm(d)
        pts = [add(hinge, mul(d, ln * f)) for f in (0.0, 0.25, 0.5, 0.75, 1.03)]
        m.tube('FinWood', pts, [rib_r * 1.3, rib_r * 1.15, rib_r, rib_r * 0.8, rib_r * 0.5], seg=8,
               uvs=[(f, 0.0) for f in (0.0, 0.25, 0.5, 0.75, 1.0)])


def build_fins(m):
    # Wing fins amidships, swept back like a flying fish.
    for side in (-1, 1):
        t = (-110.0 - X0) / L
        hinge = (-110.0, side * (half_width(t) + 4), 52.0)
        dirs, lens = [], []
        for ang, ln in ((-18, 250), (8, 330), (32, 380), (56, 350), (78, 270)):
            a = math.radians(ang)
            dirs.append((-math.sin(a), side * math.cos(a), 0.16 + 0.10 * math.cos(a)))
            lens.append(ln)
        fan(m, hinge, dirs, lens, (0.0, -side * 0.2, 1.0))
        m.sphere('Glow', hinge, 13.0, seg=8, rings=6)
    # Tail fluke behind the stern, like a whale's tail.
    hinge = (X0 - 16.0, 0.0, -40.0)
    dirs, lens = [], []
    for ang, ln in ((-62, 330), (-34, 290), (0, 215), (34, 290), (62, 330)):
        a = math.radians(ang)
        dirs.append((-math.cos(a), math.sin(a), 0.10))
        lens.append(ln)
    fan(m, hinge, dirs, lens, (0.0, 0.0, 1.0), rib_r=6.0)
    m.sphere('Glow', hinge, 15.0, seg=8, rings=6)


# --- clouds ---------------------------------------------------------------------------------------------
def icosphere(level):
    t = (1 + math.sqrt(5)) / 2
    v = [norm(p) for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t),
                           (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(level):
        cache, nf = {}, []

        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in cache:
                v.append(norm(mul(add(v[a], v[b]), 0.5)))
                cache[k] = len(v) - 1
            return cache[k]
        for a, b, c in f:
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            nf += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        f = nf
    return v, f


def build_clouds(m):
    rng = random.Random(42)
    V, F = icosphere(2)
    puffs = []      # (centre, radius, flatten)

    def puff(x, y, z, r, flat=0.8):
        puffs.append(((x, y, z), r, flat))

    # The bed under the hull: big puffs along the keel, smaller ones billowing out past the rails.
    x = -690.0
    while x < 700.0:
        t = (x - X0) / L
        w, d = half_width(t), keel(t)
        r = rng.uniform(185, 235) * (0.55 + 0.45 * min(1.0, w / 180.0))
        puff(x, rng.uniform(-40, 40), -d - r * 0.33 + rng.uniform(-15, 15), r)
        x += rng.uniform(150, 200)
    for side in (-1, 1):
        x = -760.0
        while x < 640.0:
            t = max(0.0, (x - X0) / L)
            w, d = half_width(t), keel(t)
            r = rng.uniform(115, 185) * (0.5 + 0.5 * min(1.0, w / 150.0))
            puff(x, side * (w + r * rng.uniform(0.25, 0.6)), -d * 0.62 - rng.uniform(10, 70), r, rng.uniform(0.72, 0.9))
            if rng.random() < 0.55:     # a small puff riding on a big one
                r2 = r * rng.uniform(0.45, 0.62)
                puff(x + rng.uniform(-70, 70), side * (w + r * 0.9 + r2 * 0.3), -d * 0.62 + rng.uniform(-70, 10), r2, 0.85)
            x += r * rng.uniform(0.95, 1.3)
    # The wake: puffs shrinking away behind the stern, weaving a little.
    x, k = -820.0, 0
    while x > -2050.0:
        f = (-820.0 - x) / 1230.0
        r = lerp(205.0, 55.0, f ** 0.8) * rng.uniform(0.85, 1.1)
        spread = lerp(170.0, 40.0, f)
        y = math.sin(k * 1.1) * spread * 0.5 + rng.uniform(-spread, spread) * 0.6
        puff(x, y, -160.0 + 45.0 * math.sin(k * 0.8) - 40.0 * f + rng.uniform(-25, 25), r, 0.82)
        if f < 0.6:
            puff(x + rng.uniform(-60, 60), -y + rng.uniform(-80, 80), -200.0 + rng.uniform(-40, 30), r * 0.7, 0.82)
        x -= r * rng.uniform(0.75, 1.0)
        k += 1
    for (c, r, flat) in puffs:
        grp = m.group()
        phase = rng.random()
        yaw = rng.uniform(0, math.pi)
        cs, sn = math.cos(yaw), math.sin(yaw)
        sx = rng.uniform(1.0, 1.2)
        pts = []
        for v in V:
            px, py = v[0] * sx, v[1]
            pts.append((c[0] + r * (px * cs - py * sn), c[1] + r * (px * sn + py * cs), c[2] + r * flat * v[2]))
        for a, b, cc in F:
            uv = tuple((phase, 0.5 - 0.5 * V[i][2]) for i in (a, b, cc))
            m.tri('Cloud', grp, (pts[a], pts[b], pts[cc]), uv, out=lambda q, c=c: sub(q, c))
    print('%d cloud puffs' % len(puffs))


BOAT_SLOTS = ['Hull', 'Paint', 'Trim', 'Deck', 'Sail', 'SailAccent', 'SailEmblem', 'FinCanvas', 'FinWood', 'Glow', 'Fruit']

if __name__ == '__main__':
    boat = Mesh()
    build_hull(boat)
    build_timbers(boat)
    build_rig(boat)
    build_cabin(boat)
    build_cargo(boat)
    build_fins(boat)
    boat.write('SM_CloudBoat', BOAT_SLOTS)
    clouds = Mesh()
    build_clouds(clouds)
    clouds.write('SM_CloudBoat_Clouds', ['Cloud'])
