# Writes Skyfruit Saga's fleet of flying cloud boats as OBJ files. Run with any Python 3:
#   python make_cloud_boat.py
# For every style in STYLES it writes
#   SM_CloudBoat_<Style>.obj         the boat: hull, deck, cabin, masts, sails, fins and tail fluke
#   SM_CloudBoat_<Style>_Clouds.obj  the cloud bed it rides on, with a wake of puffs behind the stern
# plus SM_CloudBoat_Puff.obj, the single puff the ferry device strings into a fading trail,
# and one boat_styles.json with the colours, which the preview page and import_cloud_boat.py read.
# Units are centimetres, Z is up, the bow points along +X and the origin is on the deck amidships.
# Every `usemtl` group becomes one material slot. The moving parts carry their animation in the UVs,
# so the materials can move them without any bones:
#   Sail, SailAccent, SailEmblem, SailMark, Flag   V runs from the pinned edge (0) to the other (1)
#   FinCanvas, FinWood                             U from the hinge (0) out to the tip (1)
#   Cloud                                          U is one random phase per puff
import json
import math, os, random

OUT = os.path.dirname(os.path.abspath(__file__))

WALL = 14.0       # bulwark thickness
S = {}            # the style being built
L = W = X0 = 0.0  # its hull length, half beam and stern position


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
                face.append('%d/%d/%d' % (index(vi, verts, tuple(round(v, 1) for v in q)),
                                          index(ti, uvs, (round(t[0], 4), round(t[1], 4))),
                                          index(ni, normals, tuple(round(v, 3) for v in nn))))
            lines[mat].append('f ' + ' '.join(face) + '\n')
        with open(os.path.join(OUT, name + '.obj'), 'w') as f:
            f.write('# %s - generated by make_cloud_boat.py\n' % name)
            for v in verts:
                f.write('v %.1f %.1f %.1f\n' % v)
            for t in uvs:
                f.write('vt %.4f %.4f\n' % t)
            for n in normals:
                f.write('vn %.3f %.3f %.3f\n' % n)
            f.write('o %s\n' % name)
            for m in order:
                if lines[m]:
                    f.write('usemtl %s\n' % m)
                    f.writelines(lines[m])
        print('%s: %d triangles, %d vertices' % (name, len(self.tris), len(verts)))


# --- styles ---------------------------------------------------------------------------------------------
# sheer = (bulwark height amidships, extra rise at the bow, extra rise at the stern)
# masts: t = place along the hull (0 stern .. 1 bow); every sail hangs between `top` and `bot` (heights).
DEFAULT_CLOUD = ('fffcf5', '99aee0')
STYLES = {
    # The friendly ferry between the islands.
    'Skiff': dict(
        title='Wolkensloep', L=1500, W=270, depth=175, sheer=(88, 185, 95), rake=80, prow='hook',
        palette=dict(Hull='b9793f', Paint='2f3f8f', Trim='f1dfb4', Deck='dcae6c', Sail='fff4dc', SailAccent='ff8a3c',
                     SailEmblem='ffc21f', SailMark='fff4dc', Flag='ff8a3c', FinCanvas='ff9d4a', FinWood='8a5530',
                     Glow='ffd24a', Fruit='ff5a6e', Metal='3a3f4a'),
        cloud=DEFAULT_CLOUD,
        masts=[dict(t=0.553, h=900, flag='pennant', sails=[
            dict(kind='square', top=742, bot=236, half=(305, 265), belly=95, bands=3, emblem='star', size=135)])],
        cabin=dict(a=45, b=295, hw=108, h=165), cargo_t=0.77, barrel_t=0.61,
        fins=[dict(t=0.427, kind='bat', scale=1.0)], tail=1.0),
    # A big sky-pirate brig: black sails, a star-eyed skull, cannons and a crow's nest.
    'Corsair': dict(
        title='Sterrenkaper', L=2200, W=350, depth=215, sheer=(92, 235, 200), rake=110, prow='ram',
        palette=dict(Hull='3b2a22', Paint='5e121c', Trim='8f7436', Deck='7d6045', Sail='1b1a20', SailAccent='5e121c',
                     SailEmblem='e0a21a', SailMark='d8d0ba', Flag='16151a', FinCanvas='6b1622', FinWood='1f1612',
                     Glow='ff5a2a', Fruit='ff5a2a', Metal='24262c', Bone='d8d0ba'),
        cloud=('9aa0b8', '2e3350'), mood='storm', figurehead='skull', spikes=True,
        masts=[dict(t=0.42, h=1330, flag='jack', nest=790, sails=[
                   dict(kind='square', top=765, bot=255, half=(410, 365), belly=120, tatter=0.13, holes=4, emblem='skull', size=150),
                   dict(kind='square', top=1205, bot=835, half=(285, 385), belly=80, boom=False, tatter=0.1, holes=3)]),
               dict(t=0.68, h=1080, flag='pennant', sails=[
                   dict(kind='square', top=650, bot=250, half=(330, 300), belly=100, tatter=0.13, holes=4),
                   dict(kind='square', top=985, bot=710, half=(235, 310), belly=65, boom=False, tatter=0.1, holes=2)])],
        cabin=dict(a=50, b=520, hw=160, h=195), cargo_t=0.84, barrel_t=0.56, cannons=4, stern_lanterns=True,
        fins=[dict(t=0.36, kind='bat', scale=1.35)], tail=1.4),
    # A small, fast pirate sloop with a striped sail and crossed sabres.
    'Rover': dict(
        title='Zonnerover', L=1300, W=240, depth=150, sheer=(85, 175, 85), rake=90, prow='ram',
        palette=dict(Hull='5e3a22', Paint='26262c', Trim='b39a66', Deck='9c7a52', Sail='cfc4aa', SailAccent='6e1616',
                     SailEmblem='e0a21a', SailMark='1d1d22', Flag='16151a', FinCanvas='6e1616', FinWood='3a2414',
                     Glow='ff7a2a', Fruit='ff5a6e', Metal='24262c', Bone='d8d0ba'),
        cloud=('d9c9c0', '5a4a66'), mood='dusk', figurehead='skull',
        masts=[dict(t=0.56, h=900, flag='jack', nest=770, sails=[
            dict(kind='square', top=725, bot=232, half=(290, 250), belly=95, stripes=7, tatter=0.09, holes=2, emblem='sabres', size=120)])],
        cabin=None, cargo_t=0.78, barrel_t=0.3, cannons=2, stern_lanterns=True,
        fins=[dict(t=0.43, kind='bat', scale=0.9)], tail=0.9),
    # The Eclipse Order's raider: slim and dark, with lateen sails and the eclipse sign.
    'Eclipse': dict(
        title='Eclipsjager', L=1800, W=235, depth=150, sheer=(80, 265, 125), rake=150, prow='blade',
        palette=dict(Hull='2a2533', Paint='5b2a8c', Trim='40385a', Deck='6f5d7d', Sail='4a1f7a', SailAccent='1b1424',
                     SailEmblem='ff9d2e', SailMark='120e1a', Flag='ff9d2e', FinCanvas='7a35c2', FinWood='1b1424',
                     Glow='c77dff', Fruit='c77dff', Metal='1b1424', Bone='b9a8d8'),
        cloud=('b9a3e6', '3a2866'), flutter='side', mood='dusk', spikes=True,
        masts=[dict(t=0.60, h=780, flag='pennant', sails=[dict(kind='lateen', emblem='eclipse', size=78, tatter=0.06)]),
               dict(t=0.33, h=640, sails=[dict(kind='lateen', tatter=0.06)])],
        cabin=dict(a=40, b=250, hw=85, h=118), cargo_t=None, barrel_t=None,
        fins=[dict(t=0.5, kind='blade', scale=1.0), dict(t=0.27, kind='blade', scale=0.75)], tail=1.0),
    # A ghost ship: rotten grey timbers, rags for sails, a snapped foremast and a sick green glow.
    'Wraith': dict(
        title='Spookschip', L=2000, W=320, depth=200, sheer=(90, 225, 215), rake=100, prow='ram',
        palette=dict(Hull='565f59', Paint='38443f', Trim='7f8a7c', Deck='727a6c', Sail='b9c2b0', SailAccent='6f7a6c',
                     SailEmblem='7dffb0', SailMark='27302c', Flag='27302c', FinCanvas='9aa896', FinWood='333b37',
                     Glow='7dffb0', Fruit='7dffb0', Metal='252a28', Bone='dfe3d2'),
        cloud=('c4f2d6', '245e4c'), mood='ghost', figurehead='skull', spikes=False,
        masts=[dict(t=0.44, h=1280, flag='jack', nest=800, sails=[
                   dict(kind='square', top=775, bot=255, half=(385, 345), belly=110, tatter=0.2, holes=7, emblem='skull', size=135),
                   dict(kind='square', top=1170, bot=845, half=(270, 360), belly=75, boom=False, tatter=0.22, holes=5)]),
               dict(t=0.7, h=430, broken=True, sails=[]),
               dict(t=0.2, h=820, sails=[dict(kind='square', top=700, bot=330, half=(230, 215), belly=70, tatter=0.2, holes=4)])],
        cabin=dict(a=50, b=330, hw=150, h=150), cargo_t=None, barrel_t=0.58, cannons=3, stern_lanterns=True,
        fins=[dict(t=0.36, kind='bone', scale=1.3)], tail=1.3),
    # A merchant junk with batten sails and strings of lanterns.
    'Junk': dict(
        title='Lantaarnjonk', L=1600, W=310, depth=185, sheer=(88, 150, 250), rake=50, prow='blunt',
        palette=dict(Hull='7a3b2a', Paint='1d7a6a', Trim='e8c36a', Deck='c9955a', Sail='c8322e', SailAccent='e8c36a',
                     SailEmblem='ffd24a', SailMark='fff4dc', Flag='1d7a6a', FinCanvas='e8843c', FinWood='5a2c1e',
                     Glow='ffcf5a', Fruit='ff5a6e', Metal='3a3f4a'),
        cloud=('fff3ea', 'f0a6b8'),
        masts=[dict(t=0.5, h=1000, flag='pennant', lanterns=True, sails=[
                   dict(kind='square', top=870, bot=235, half=(290, 300), belly=45, battens=6, emblem='star', size=105)]),
               dict(t=0.77, h=700, sails=[dict(kind='square', top=610, bot=225, half=(195, 205), belly=35, battens=4)])],
        cabin=dict(a=40, b=430, hw=165, h=225), cargo_t=0.63, barrel_t=0.38,
        fins=[dict(t=0.42, kind='fan', scale=1.0)], tail=1.1),
}
SLOTS = ['Hull', 'Paint', 'Trim', 'Deck', 'Sail', 'SailAccent', 'SailEmblem', 'SailMark', 'Flag', 'FinCanvas', 'FinWood',
         'Glow', 'Fruit', 'Metal', 'Bone']


def configure(style):
    global S, L, W, X0
    S = style
    style['palette'].setdefault('Bone', 'e9e2cf')
    L, W = float(style['L']), float(style['W'])
    X0 = -L / 2


def X(t): return X0 + L * t


# --- hull shape -----------------------------------------------------------------------------------------
def half_width(t):
    stern = 0.62 + 0.38 * smooth(t / 0.4)
    bow = 1.0 - max(0.0, (t - 0.52) / 0.48) ** 2.1
    return max(W * stern * bow, 5.0)


def sheer(t):       # gunwale height above the deck
    base, bow, stern = S['sheer']
    return base + bow * max(0.0, (t - 0.55) / 0.45) ** 2 + stern * max(0.0, (0.3 - t) / 0.3) ** 2


def keel(t):        # hull depth below the deck
    return S['depth'] * (1 - 0.88 * max(0.0, (t - 0.6) / 0.4) ** 2) * (1 - 0.45 * max(0.0, (0.22 - t) / 0.22) ** 2)


def rake(t, z):     # the bow leans forward as it rises
    return S['rake'] * max(0.0, (t - 0.6) / 0.4) ** 2 * (z / 265.0)


def hull_point(t, a, lap=0.0):
    """Point on the starboard outer hull: a = 0 at the keel, 1 at the gunwale."""
    w, s, d = half_width(t), sheer(t), keel(t)
    y = w * math.sin(a * math.pi / 2) ** 0.75 + lap * min(1.0, w / 80.0)
    z = -d + (s + d) * (1 - math.cos(a * math.pi / 2))
    return (X(t) + rake(t, z), y, z)


def deck_edge(t):
    """Half width of the deck: where the inside of the bulwark meets z = 0."""
    s, d = sheer(t), keel(t)
    a0 = math.acos(1 - d / (s + d)) * 2 / math.pi
    return max(hull_point(t, a0)[1] - WALL, 0.5)


def mirror(p): return (p[0], -p[1], p[2])


def build_hull(m):
    NS, STRAKES, SUB, LAP = 44, 5, 4, 5.0
    ts = [i / NS for i in range(NS + 1)]
    for side in (1, -1):
        fix = (lambda p: p) if side == 1 else mirror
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
                    uvrow.append((t * L / 100.0, a * STRAKES * 0.25))    # one texture plank per strake
                P.append(row)
                UV.append(uvrow)
            m.grid(mat, grp, P, UV, out=lambda c: (0.0, c[1], c[2] - 20.0) if abs(c[1]) > 1 else (0, 0, -1))
            if k:   # the lap's little underside
                P = [[fix(hull_point(t, k / STRAKES, 0.0)), fix(hull_point(t, k / STRAKES, LAP))] for t in ts]
                m.grid(mat, None, P, out=(0, 0, -1))
        # Rail on top of the bulwark.
        rail = []
        for t in ts:
            w, s = half_width(t), sheer(t)
            inner = max(w - 20.0, 0.5)
            pts = [(w + 6, s - 5), (w + 6, s + 9), (inner, s + 9), (inner, s - 5)]
            rail.append([fix((X(t) + rake(t, z), y, z)) for y, z in pts])
        for j, o in ((0, (0, side, 0)), (1, (0, 0, 1)), (2, (0, -side, 0))):
            m.grid('Trim', m.group(), [[r[j], r[j + 1]] for r in rail], out=o)
        m.grid('Trim', None, [[r[3], r[0]] for r in rail], out=(0, 0, -1))
        # Inside of the bulwark, down to the deck.
        P, UV = [], []
        for t in ts:
            w, s = half_width(t), sheer(t)
            top = (X(t) + rake(t, s), max(w - WALL, 0.5), s)
            bot = (X(t), deck_edge(t), 0.0)
            P.append([fix(lerp3(bot, top, f / 3.0)) for f in range(4)])
            UV.append([(t * L / 100.0, f / 3.0) for f in range(4)])
        m.grid('Hull', m.group(), P, UV, out=(0, -side, 0.2))
        # Deck: planks run along the ship; V counts planks across.
        P, UV = [], []
        for t in ts:
            e = deck_edge(t)
            P.append([fix((X(t), e * f / 3.0, 0.0)) for f in range(4)])
            UV.append([(X(t) / 100.0, side * e * f / 3.0 / 100.0) for f in range(4)])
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
    star(m, 'Glow', (X0 - 3, 0.0, 10.0 + 0.25 * (s0 - 183)), 62.0, axis='x', depth=7.0)
    if S.get('stern_lanterns'):
        for side in (-1, 1):
            m.tube('Trim', [(X0 + 4, side * (w0 - 6), s0 + 9), (X0 - 14, side * (w0 - 6), s0 + 78)], 3.5, seg=6)
            m.sphere('Glow', (X0 - 16, side * (w0 - 6), s0 + 92), 17.0, seg=10, rings=6)
            m.tube('Metal', [(X0 - 16, side * (w0 - 6), s0 + 106), (X0 - 16, side * (w0 - 6), s0 + 116)], [15, 3], seg=8)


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
    key = m.group()
    for i in range(len(path) - 1):
        mid = mul(add((path[i][0], 0.0, path[i][1]), (path[i + 1][0], 0.0, path[i + 1][1])), 0.5)
        for k in range(4):
            m.quad(mat, ('sweep', key, k), (rings[i][k], rings[i + 1][k], rings[i + 1][k + 1], rings[i][k + 1]),
                   out=lambda c, mm=mid: sub(c, mm))
    for i, sgn in ((0, -1), (len(path) - 1, 1)):
        a, b = (path[0], path[1]) if i == 0 else (path[-2], path[-1])
        m.quad(mat, None, rings[i][:4], out=mul((b[0] - a[0], 0.0, b[1] - a[1]), sgn))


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


# Prow shapes: (forward, up, half width, half thickness) from the top of the stem.
PROWS = {
    'hook': [(8, 27, 10, 11), (18, 72, 10, 11), (18, 119, 9.5, 10.5), (3, 159, 9, 10), (-26, 179, 8, 9), (-56, 173, 7, 8),
             (-70, 151, 6, 6)],
    'ram': [(45, 22, 10, 11), (130, 52, 9, 10), (230, 80, 8, 8.5), (330, 104, 6, 6.5), (420, 122, 3, 3.5)],
    'blade': [(22, 60, 9, 16), (34, 140, 8, 20), (30, 225, 7, 19), (6, 305, 6, 15), (-40, 372, 4, 9), (-92, 410, 2, 3)],
    'blunt': [(8, 26, 10, 11), (10, 52, 10, 10)],
}


def build_timbers(m):
    # Sternpost down the transom, the keel, then the stem sweeping up into the prow.
    path = [(X0 - 9, sheer(0) + 4), (X0 - 9, -keel(0) + 6)]
    for i in range(1, 41):
        t = i / 40.0
        path.append((X(t) + rake(t, -keel(t)), -keel(t) - 9))
    for i in range(1, 13):
        z = -keel(1) + (sheer(1) + keel(1)) * i / 12.0
        path.append((X(1) + rake(1, z) + 8, z))
    top = path[-1]
    prow = PROWS[S['prow']]
    n0 = len(path)
    path += [(top[0] + p[0], top[1] + p[1]) for p in prow]
    sweep(m, 'Trim', path, [10.0] * n0 + [p[2] for p in prow], [10.0] * n0 + [p[3] for p in prow])
    tip = path[-1]
    if S['prow'] == 'hook':     # a star lantern hangs under the hook
        m.tube('Hull', [(tip[0] + 2, 0, tip[1]), (tip[0] + 2, 0, tip[1] - 36)], 1.6, seg=6)
        star(m, 'Glow', (tip[0] + 2, 0, tip[1] - 72), 40.0, axis='y', depth=13.0)
        m.sphere('Glow', (tip[0] + 2, 0, tip[1] - 72), 13.0, seg=10, rings=6)
    elif S['prow'] == 'ram':    # a lantern swings under the bowsprit
        mid = path[n0 + 2]
        m.sphere('Glow', (tip[0] + 4, 0, tip[1] + 2), 9.0, seg=8, rings=6)
        m.tube('Hull', [(mid[0], 0, mid[1] - 8), (mid[0], 0, mid[1] - 44)], 1.6, seg=6)
        m.sphere('Glow', (mid[0], 0, mid[1] - 60), 17.0, seg=10, rings=6)
        m.tube('Metal', [(mid[0], 0, mid[1] - 46), (mid[0], 0, mid[1] - 40)], [16, 4], seg=8)
    elif S['prow'] == 'blade':  # the Order's orb glows in the curve of the blade
        mid = path[n0 + 3]
        m.sphere('Glow', (mid[0] - 62, 0, mid[1] - 30), 30.0, seg=12, rings=8)
    else:
        m.sphere('Glow', (tip[0], 0, tip[1] + 16), 16.0, seg=10, rings=6)
    if S.get('figurehead') == 'skull':
        skull(m, (top[0] + 34, 0.0, top[1] - 42), 34.0 + W * 0.07)
    # An iron anchor catted at the bow.
    for side in (-1, 1):
        t = 0.86
        p = hull_point(t, 0.86)
        a = (p[0], side * (p[1] + 9), p[2])
        m.tube('Metal', [a, (a[0], a[1], a[2] - 95)], 4.5, seg=6)
        m.tube('Metal', [(a[0] - 26, a[1], a[2] - 6), (a[0] + 26, a[1], a[2] - 6)], 3.5, seg=6)
        arc = [(a[0] + 46 * math.sin(k), a[1], a[2] - 95 + 46 * (1 - math.cos(k)) - 22) for k in (-1.25, -0.8, -0.4, 0, 0.4, 0.8, 1.25)]
        m.tube('Metal', arc, [2, 5, 6, 6.5, 6, 5, 2], seg=6)
        m.tube('Hull', [a, (a[0] - 30, side * (half_width(t) + 2), sheer(t) + 6)], 2.0, seg=5, caps=False)
    if S.get('spikes'):
        for i in range(4, 40):
            t = i / 41.0
            for side in (-1, 1):
                b = (X(t) + rake(t, sheer(t)), side * (half_width(t) - 7), sheer(t) + 8)
                m.tube('Metal', [b, (b[0], b[1] + side * 9, b[2] + 40)], [6.5, 0.6], seg=5)


def skull(m, c, r):
    """A carved skull looking forward, with glowing eye sockets."""
    m.sphere('Bone', c, r, scale=(1.08, 0.92, 1.0), seg=16, rings=10)
    m.sphere('Bone', (c[0] + r * 0.42, 0, c[2] - r * 0.62), r * 0.6, scale=(0.9, 0.95, 0.8), seg=12, rings=8)     # jaw
    for side in (-1, 1):
        m.sphere('Metal', (c[0] + r * 0.72, side * r * 0.38, c[2] + r * 0.02), r * 0.36, scale=(0.75, 1, 1.05), seg=10, rings=8)
        m.sphere('Glow', (c[0] + r * 0.98, side * r * 0.38, c[2] + r * 0.02), r * 0.17, seg=8, rings=6)
        m.sphere('Bone', (c[0] + r * 0.45, side * r * 0.74, c[2] - r * 0.3), r * 0.3, seg=8, rings=6)             # cheekbone
    m.sphere('Metal', (c[0] + r * 0.98, 0, c[2] - r * 0.34), r * 0.17, scale=(0.6, 0.8, 1.2), seg=8, rings=6)     # nose
    for i in range(-3, 4):      # teeth
        y = i * r * 0.14
        x = c[0] + r * 0.9 - abs(i) * r * 0.045
        m.box('Bone', (x, y - r * 0.055, c[2] - r * 0.98), (x + r * 0.09, y + r * 0.055, c[2] - r * 0.72))
    m.box('Metal', (c[0] + r * 0.5, -r * 0.44, c[2] - r * 0.95), (c[0] + r * 0.86, r * 0.44, c[2] - r * 0.75))


# --- sails ----------------------------------------------------------------------------------------------
def subdivide(tris, limit=48.0):
    out = []
    stack = list(tris)
    while stack:
        a, b, c = stack.pop()
        d = [math.hypot(p[0] - q[0], p[1] - q[1]) for p, q in ((a, b), (b, c), (c, a))]
        if max(d) <= limit:
            out.append((a, b, c))
            continue
        ab = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        bc = ((b[0] + c[0]) / 2, (b[1] + c[1]) / 2)
        ca = ((c[0] + a[0]) / 2, (c[1] + a[1]) / 2)
        stack += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
    return out


def shape_fan(pts, c=None):
    c = c or (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))
    return [(c, pts[i], pts[(i + 1) % len(pts)]) for i in range(len(pts))]


def shape_disc(c, r, n=20, sy=1.0):
    return shape_fan([(c[0] + r * math.cos(2 * math.pi * i / n), c[1] + r * sy * math.sin(2 * math.pi * i / n)) for i in range(n)], c)


def shape_star(c, r, inner=0.36, turn=0.0):
    pts = []
    for i in range(8):
        a = math.pi / 4 * i + math.pi / 2 + turn
        rr = r if i % 2 == 0 else r * inner
        pts.append((c[0] + rr * math.cos(a), c[1] + rr * math.sin(a)))
    return shape_fan(pts, c)


def shape_rect(c, w, h, angle=0.0):
    cs, sn = math.cos(angle), math.sin(angle)
    pts = [(c[0] + x * cs - y * sn, c[1] + x * sn + y * cs) for x, y in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))]
    return shape_fan(pts, c)


def shape_ring(c, r0, r1, n=28):
    tris = []
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        p = [(c[0] + r * math.cos(a), c[1] + r * math.sin(a)) for r, a in ((r0, a0), (r1, a0), (r1, a1), (r0, a1))]
        tris += [(p[0], p[1], p[2]), (p[0], p[2], p[3])]
    return tris


def shape_sabre(angle, k):
    """A curved sabre through the centre: blade, guard and grip. k = size."""
    cs, sn = math.cos(angle), math.sin(angle)
    def at(x, y): return (k * (x * cs - y * sn), k * (x * sn + y * cs))
    blade = []
    N = 9
    for i in range(N + 1):          # the blade bends upward towards its tip
        f = i / N
        x = -0.45 + 1.5 * f
        bend = 0.22 * f * f
        blade.append((x, bend + 0.085 * (1 - f * 0.75), bend - 0.085 * (1 - f * 0.75)))
    tris = []
    for i in range(N):
        a, b = blade[i], blade[i + 1]
        tris += [(at(a[0], a[1]), at(a[0], a[2]), at(b[0], b[2])), (at(a[0], a[1]), at(b[0], b[2]), at(b[0], b[1]))]
    guard = [(at(-0.5, -0.24), at(-0.42, -0.24), at(-0.42, 0.24)), (at(-0.5, -0.24), at(-0.42, 0.24), at(-0.5, 0.24))]
    grip = [(at(-0.82, -0.055), at(-0.5, -0.055), at(-0.5, 0.055)), (at(-0.82, -0.055), at(-0.5, 0.055), at(-0.82, 0.055))]
    return tris, guard + grip


def emblem_layers(kind, R):
    """[(slot, triangles in cm on the sail)], bottom layer first."""
    if kind == 'star':
        return [('SailEmblem', shape_star((0, 0), R))]
    if kind == 'skull':
        # A skull over crossed bones, with our star for eyes.
        bones = []
        for a in (0.62, math.pi - 0.62):
            bones += shape_rect((0, -R * 0.12), R * 2.5, R * 0.17, a)
            for s in (-1, 1):
                for d in (-1, 1):
                    ex = s * R * 1.25
                    cx = ex * math.cos(a) - d * R * 0.1 * math.sin(a)
                    cy = ex * math.sin(a) + d * R * 0.1 * math.cos(a) - R * 0.12
                    bones += shape_disc((cx, cy), R * 0.14, 10)
        skull = shape_disc((0, R * 0.2), R * 0.62, 24, sy=0.92) + shape_rect((0, -R * 0.42), R * 0.62, R * 0.44)
        eyes = shape_star((-R * 0.25, R * 0.2), R * 0.24) + shape_star((R * 0.25, R * 0.2), R * 0.24)
        nose = [((0, -R * 0.06), (-R * 0.07, -R * 0.22), (R * 0.07, -R * 0.22))]
        teeth = []
        for i in (-1, 0, 1):
            teeth += shape_rect((i * R * 0.17, -R * 0.52), R * 0.03, R * 0.24)
        return [('SailMark', bones), ('SailMark', skull), ('SailEmblem', eyes), ('Sail', nose + teeth)]
    if kind == 'sabres':
        b1, h1 = shape_sabre(0.7, R)
        b2, h2 = shape_sabre(math.pi - 0.7, R)
        b2 = [(c, b, a) for a, b, c in [tuple((-(p[0]), p[1]) for p in t) for t in shape_sabre(0.7, R)[0]]]
        h2 = [tuple((-(p[0]), p[1]) for p in t) for t in h1]
        return [('SailMark', b1 + b2), ('SailEmblem', h1 + h2), ('SailEmblem', shape_star((0, R * 1.05), R * 0.5))]
    if kind == 'eclipse':
        # A dark moon in front of the sun: a thin corona ring with flares.
        flares = []
        for i in range(8):
            a = math.pi / 4 * i
            long = R * (1.85 if i % 2 == 0 else 1.5)
            tip = (long * math.cos(a), long * math.sin(a))
            l = (R * 1.1 * math.cos(a + 0.13), R * 1.1 * math.sin(a + 0.13))
            r = (R * 1.1 * math.cos(a - 0.13), R * 1.1 * math.sin(a - 0.13))
            flares.append((tip, l, r))
        return [('SailEmblem', shape_ring((0, 0), R * 0.9, R * 1.16) + flares), ('SailMark', shape_disc((0, 0), R * 0.93, 28))]
    return []


def build_sail(m, P, spec, nu=22, nv=22):
    """P(u, v): u across 0..1, v from the pinned head (0) to the foot (1)."""
    tatter = spec.get('tatter', 0.0)

    def Pt(u, v):
        if tatter:      # a torn foot: the bottom edge runs in ragged teeth
            saw = abs(((u * 6.5 + 0.25) % 1.0) - 0.5) * 2
            v = v * (1 - tatter * saw * (0.6 + 0.4 * math.sin(u * 23.0) ** 2))
        return P(u, v)
    stripes, bands = spec.get('stripes', 0), spec.get('bands', 0)
    if stripes:
        nu = stripes * 4
    # Rips: ragged holes torn in the cloth, kept clear of the emblem.
    rng = random.Random(int(spec.get('top', 0)) * 7 + spec.get('holes', 0))
    centre = spec.get('centre', (0.5, 0.5))
    holes = []
    while len(holes) < spec.get('holes', 0):
        hu, hv, hr = rng.uniform(0.08, 0.92), rng.uniform(0.15, 0.95), rng.uniform(0.045, 0.085)
        clear = 0.36 if spec.get('emblem') else 0.0
        if math.hypot(hu - centre[0], hv - centre[1]) > clear + hr:
            holes.append((hu, hv, hr, rng.uniform(0, 6.28)))
    if holes:
        nu, nv = max(nu, 34), 34

    def torn(u, v):
        for hu, hv, hr, ph in holes:
            a = math.atan2(v - hv, u - hu)
            if math.hypot(u - hu, (v - hv) * 0.8) < hr * (0.72 + 0.28 * math.sin(a * 5 + ph)):
                return True
        return False
    grp = m.group()
    for i in range(nu):
        for j in range(nv):
            if torn((i + 0.5) / nu, (j + 0.5) / nv):
                continue
            mat = 'Sail'
            if stripes and (i * stripes // nu) % 2 == 1:
                mat = 'SailAccent'
            if bands and (j < bands or j >= nv - bands):
                mat = 'SailAccent'
            q = [Pt(a / nu, b / nv) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            uv = [(a / nu, b / nv) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            m.quad(mat, grp, q, uv)
    # Sideways and downward scale of the surface (cm per unit) and its normal, at the emblem's centre.
    uc, vc = spec.get('centre', (0.5, 0.5))
    e = 0.02
    du = sub(Pt(uc + e, vc), Pt(uc - e, vc))
    dv = sub(Pt(uc, vc + e), Pt(uc, vc - e))
    su, sv = math.sqrt(dot(du, du)) / (2 * e), math.sqrt(dot(dv, dv)) / (2 * e)
    n = norm(cross(du, dv))
    for battens in range(1, spec.get('battens', 0)):
        v = battens / spec['battens']
        pts = [add(Pt(u / 10.0, v), mul(n, 0.0)) for u in range(11)]
        m.tube('SailAccent', pts, 4.5, seg=6, uvs=[(u / 10.0, v) for u in range(11)])
    for layer, (slot, tris) in enumerate(emblem_layers(spec.get('emblem'), spec.get('size', 100))):
        for sign in (1, -1):
            off = mul(n, sign * (2.5 + 1.6 * layer))
            grp = m.group()
            for tri in subdivide(tris):
                pts, uvs = [], []
                for a, b in tri:
                    u, v = uc + a / su, vc - b / sv
                    pts.append(add(Pt(u, v), off))
                    uvs.append((u, v))
                m.tri(slot, grp, pts, uvs, out=off)


def build_mast(m, mast):
    mx, h = X(mast['t']), float(mast['h'])
    if mast.get('broken'):
        # Snapped off: a leaning stump with a splintered top, and the fallen top on the deck.
        m.tube('Trim', [(mx, 0, -5), (mx - 6, 4, h * 0.6), (mx - 22, 14, h)], [18, 16, 14], seg=10)
        for k in range(5):
            a = k * 1.3
            m.tube('Trim', [(mx - 22 + 9 * math.cos(a), 14 + 9 * math.sin(a), h - 6),
                            (mx - 26 + 13 * math.cos(a), 14 + 13 * math.sin(a), h + 34 + 14 * (k % 3))], [5, 0.6], seg=5)
        y = deck_edge(mast['t']) - 60
        m.tube('Trim', [(mx - 330, -y, 16), (mx + 40, -y + 50, 15)], [10, 14], seg=10)
        return
    m.tube('Trim', [(mx, 0, -5), (mx, 0, h * 0.47), (mx, 0, h)], [17 * (h / 900) ** 0.5, 14.5 * (h / 900) ** 0.5, 9.5], seg=14)
    m.sphere('Glow', (mx, 0, h + 12), 17.0, seg=12, rings=8)
    flag = mast.get('flag')
    if flag:
        # Streams aft from the masthead. V grows from the hoist (0) so only the fly waves.
        fl, fh = (230.0, 120.0) if flag == 'jack' else (160.0, 30.0)
        P, UV = [], []
        for i in range(9):
            f = i / 8.0
            half = fh / 2 if flag == 'jack' else fh / 2 * (1 - f)
            notch = fl * 0.16 * (1 - abs(0)) if False else 0.0
            x = mx - 8 - fl * f
            P.append([(x, 0.0, h - 22 - half - 6), (x, 0.0, h - 22 + half - 6)])
            UV.append([(f, 0.5 * f)] * 2)
        m.grid('Flag', m.group(), P, UV)
        if flag == 'jack':
            star(m, 'SailEmblem', (mx - 8 - fl * 0.5, 0.0, h - 28), 38.0, axis='y', depth=2.5)
    if mast.get('nest'):
        z = float(mast['nest'])
        m.tube('Trim', [(mx, 0, z - 14), (mx, 0, z), (mx, 0, z + 46)], [16, 44, 52], seg=14)
        m.tube('Paint', [(mx, 0, z + 40), (mx, 0, z + 50)], 54, seg=14, caps=False)
    for spec in mast['sails']:
        if spec['kind'] == 'square':
            top, bot = float(spec['top']), float(spec['bot'])
            h0, h1 = spec['half']
            belly = float(spec['belly'])
            x0 = mx + 26.0

            def P(u, v, top=top, bot=bot, h0=h0, h1=h1, belly=belly, x0=x0):
                uu = 2 * u - 1
                b = belly * (1 - uu * uu) * math.sin(math.pi * (0.1 + 0.9 * v)) ** 0.8
                return (x0 + b - 26.0 * uu * uu * v, lerp(h0, h1, v) * uu, lerp(top, bot, v))
            for z, half, r, on in ((top + 8, h0 + 20, 8.5, True), (bot - 8, h1 + 20, 7.5, spec.get('boom', True))):
                if on:
                    m.tube('Trim', [(mx + 20, -half, z), (mx + 20, 0, z + 4), (mx + 20, half, z)], r, seg=10)
                    for s in (-1, 1):
                        m.sphere('Glow', (mx + 20, s * half, z), r * 1.5, seg=8, rings=6)
            build_sail(m, P, spec)
        else:
            # Lateen: a triangle under a long slanted yard, set fore-and-aft beside the mast.
            A, B = (mx + h * 0.44, 0.0, h * 0.30), (mx - h * 0.36, 0.0, h * 1.22)
            T, C = (A[0] - 10, 0.0, A[2] - 26), (mx - h * 0.44, 0.0, h * 0.27)
            m.tube('Trim', [add(A, (14, 12, -16)), add(lerp3(A, B, 0.5), (0, 12, 0)), add(B, (-12, 12, 14))], [7, 9, 6], seg=10)

            def P(u, v, A=A, B=B, T=T, C=C, h=h):
                p = lerp3(lerp3(A, B, u), lerp3(T, C, u), v)
                b = h * 0.085 * math.sin(math.pi * u) ** 0.8 * math.sin(math.pi * (0.12 + 0.88 * v) ** 0.9)
                return (p[0], 13.0 + b, p[2])
            sp = dict(spec)
            sp.setdefault('centre', (0.62, 0.46))
            build_sail(m, P, sp, nu=20, nv=16)
            m.tube('Hull', [(C[0], 13, C[2]), (C[0] - 40, 0, 0.0 + sheer(max(0.0, (C[0] - 40 - X0) / L)))], 1.8, seg=6, caps=False)
    # Shrouds from the masthead to the rails.
    # Shrouds from the masthead to the rails, with ratlines to climb.
    for side in (-1, 1):
        feet = []
        for sx in (-175.0, -85.0, 40.0):
            t = min(0.98, max(0.02, (mx + sx - X0) / L))
            feet.append((mx + sx, side * (half_width(t) - 8), sheer(t) + 8))
            m.tube('Hull', [(mx, side * 6, h * 0.86), feet[-1]], 2.2, seg=5, caps=False)
        head = (mx, side * 6, h * 0.86)
        steps = int((h * 0.86 - feet[0][2]) * 0.8 / 42)
        for k in range(1, steps + 1):
            f = 1 - k * 42 / (h * 0.86 - feet[0][2])
            m.tube('Hull', [lerp3(head, feet[0], f), lerp3(head, feet[1], f), lerp3(head, feet[2], f)], 1.3, seg=4, caps=False)
    # Stays: forward to the stem, aft to the stern rail.
    m.tube('Hull', [(mx, 0, h * 0.97), (X(1) + rake(1, sheer(1)), 0, sheer(1) + 6)], 2.0, seg=5, caps=False)
    m.tube('Hull', [(mx, 0, h * 0.97), (X0 + 10, 0, sheer(0) + 8)], 2.0, seg=5, caps=False)
    if mast.get('lanterns'):
        # Strings of lanterns from the masthead down to the bow and the stern.
        for end_t in (0.97, 0.02):
            a = (mx, 0.0, h - 10)
            b = (X(end_t) + rake(end_t, sheer(end_t)), 0.0, sheer(end_t) + 60)
            pts = []
            for i in range(13):
                f = i / 12.0
                p = lerp3(a, b, f)
                pts.append((p[0], 0.0, p[2] - 150.0 * math.sin(math.pi * f)))
            m.tube('Hull', pts, 1.4, seg=5, caps=False)
            for i in range(2, 12, 2):
                c = (pts[i][0], 0.0, pts[i][2] - 20)
                m.sphere('Glow' if i % 4 else 'Fruit', c, 15.0, scale=(1, 1, 1.15), seg=10, rings=6)
                m.tube('Metal', [(c[0], 0, c[2] + 15), (c[0], 0, c[2] + 21)], [7, 3], seg=6)


# --- deck furniture -------------------------------------------------------------------------------------
def build_cabin(m):
    c = S.get('cabin')
    if not c:
        return
    x0, x1, h = X0 + c['a'], X0 + c['b'], float(c['h'])
    room = min(deck_edge((x - X0) / L) for x in (x0, (x0 + x1) / 2, x1))
    hw = min(float(c['hw']), room - 34.0)
    m.box('Trim', (x0, -hw, 0), (x1, hw, h))
    # Barrel roof with an overhang.
    N, rise, ov = 12, hw * 0.54, 18.0
    grp = m.group()
    P = []
    for i in range(N + 1):
        a = math.pi * i / N
        y = -(hw + ov) * math.cos(a)
        z = h + rise * math.sin(a)
        P.append([(x0 - ov * 0.4, y, z), (x1 + ov, y, z)])
    m.grid('Paint', grp, P, out=lambda q: (0, q[1] * 0.2, 1))
    m.grid('Paint', None, [[(x0 - ov * 0.4, -(hw + ov), h), (x1 + ov, -(hw + ov), h)], [(x0 - ov * 0.4, hw + ov, h), (x1 + ov, hw + ov, h)]], out=(0, 0, -1))
    for x, o in ((x0 - ov * 0.4, (-1, 0, 0)), (x1 + ov, (1, 0, 0))):
        for i in range(N):
            m.tri('Paint', None, ((x, 0, h), (x, P[i][0][1], P[i][0][2]), (x, P[i + 1][0][1], P[i + 1][0][2])), ((0, 0),) * 3, out=o)
    m.box('Trim', (x0 - ov * 0.4 - 3, -7, h + rise - 6), (x1 + ov + 3, 7, h + rise + 7))     # ridge beam
    # Door and lit portholes.
    m.box('Hull', (x1, -36, 0), (x1 + 4, 36, 132 if h > 150 else h - 22))
    m.sphere('Glow', (x1 + 6, 22, 66 if h > 150 else h * 0.42), 5.0, seg=8, rings=6)

    def porthole(c, axis):
        ring = []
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
    if hw > 95 and h > 150:
        for y in (-(36 + hw) / 2, (36 + hw) / 2):
            porthole((x1 + 1.5, y, h * 0.64), 'x')
    count = max(2, int((x1 - x0) / 120))
    for side in (-1, 1):
        for k in range(count):
            porthole((x0 + (x1 - x0) * (k + 0.5) / count, side * (hw + 1.5), h * 0.62), 'y')


def build_cargo(m):
    rng = random.Random(7)
    if S.get('cargo_t') is not None:
        # Crates of Skyfruit.
        cx = X(S['cargo_t'])
        room = deck_edge(S['cargo_t'] + 0.03) - 45.0
        k = min(1.0, room / 105.0)
        for (dx, y, s) in ((0.0, -70.0 * k, 62.0), (65.0, 40.0 * k, 54.0), (-5.0, 30.0 * k, 46.0)):
            x = cx + dx
            m.box('Hull', (x - s / 2, y - s / 2, 0), (x + s / 2, y + s / 2, s * 0.8))
            m.box('Trim', (x - s / 2 - 2, y - s / 2 - 2, s * 0.8 - 7), (x + s / 2 + 2, y + s / 2 + 2, s * 0.8))
            for i in range(4):
                fx = x + (i % 2 - 0.5) * s * 0.42 + rng.uniform(-3, 3)
                fy = y + (i // 2 - 0.5) * s * 0.42 + rng.uniform(-3, 3)
                m.sphere('Fruit', (fx, fy, s * 0.8 + 7), s * 0.19, seg=10, rings=6)
    if S.get('barrel_t') is not None:
        bx = X(S['barrel_t'])
        by = deck_edge(S['barrel_t']) - 70.0
        for (dx, dy) in ((0, 0), (62, -8)) if S.get('cannons') else ((0, 0),):
            m.tube('Trim', [(bx + dx, by + dy, 0), (bx + dx, by + dy, 30), (bx + dx, by + dy, 62)], [24, 28, 23], seg=12)
            m.tube('Paint', [(bx + dx, by + dy, 14), (bx + dx, by + dy, 19)], 29, seg=12, caps=False)
            m.tube('Paint', [(bx + dx, by + dy, 44), (bx + dx, by + dy, 49)], 28, seg=12, caps=False)
    # Cannons poke out through the hull below the rail.
    n = S.get('cannons', 0)
    for i in range(n):
        t = 0.34 + 0.36 * (i / (n - 1) if n > 1 else 0.5)
        x, w = X(t), half_width(t)
        for side in (-1, 1):
            m.tube('Metal', [(x, side * (w - 60), -38), (x, side * (w + 62), -38), (x, side * (w + 70), -38)], [17, 14, 16], seg=12)
            m.tube('Trim', [(x, side * (w - 12), -38), (x, side * (w + 2), -38)], 25, seg=4, caps=True)
            # The port lid, propped open above the gun.
            m.quad('Paint', None, [(x - 27, side * (w - 2), -8), (x + 27, side * (w - 2), -8),
                                   (x + 27, side * (w + 40), 16), (x - 27, side * (w + 40), 16)])
            m.tube('Hull', [(x, side * (w + 38), 15), (x, side * (w - 2), 40)], 1.2, seg=4, caps=False)
    # A cargo hatch with an iron grating amidships.
    hx = X(0.5 if all(abs(mm['t'] - 0.5) > 0.06 for mm in S['masts']) else 0.6) - 60
    m.box('Trim', (hx - 70, -58, 0), (hx + 70, 58, 9))
    m.box('Metal', (hx - 60, -48, 9), (hx + 60, 48, 10))
    for i in range(-4, 5):
        m.box('Trim', (hx + i * 13 - 2.5, -48, 9), (hx + i * 13 + 2.5, 48, 12.5))
    # The ship's wheel, forward of the cabin (or at the stern on an open boat).
    c = S.get('cabin')
    wx = X0 + (c['b'] + 85 if c else 150)
    wy = (min(c['hw'], deck_edge((wx - X0) / L) - 60) * 0.62) if c else 0.0
    m.box('Trim', (wx - 9, wy - 7, 0), (wx + 9, wy + 7, 78))
    ring = [(wx + 13, wy + 37 * math.cos(a), 88 + 37 * math.sin(a)) for a in [2 * math.pi * k / 16 for k in range(17)]]
    m.tube('Hull', ring, 3.2, seg=6, caps=False)
    for k in range(8):
        a = math.pi * k / 4
        m.tube('Hull', [(wx + 13, wy, 88), (wx + 13, wy + 50 * math.cos(a), 88 + 50 * math.sin(a))], 2.2, seg=5)
    m.sphere('Glow', (wx + 15, wy, 88), 6.0, seg=8, rings=6)


def fan(m, hinge, dirs, lengths, normal, rib_r=5.0, scallop=0.16):
    """A canvas fin stretched over wooden ribs. U runs from the hinge (0) to the tip (1) for the flap."""
    NA, NR = 6, 8
    n = len(dirs)
    grp = m.group()
    for i in range(n - 1):
        P, UV = [], []
        for a in range(NA + 1):
            f = a / NA
            d = norm(lerp3(dirs[i], dirs[i + 1], f))
            ln = lerp(lengths[i], lengths[i + 1], f) * (1 - scallop * math.sin(math.pi * f))
            sag = -10.0 * math.sin(math.pi * f)
            P.append([add(add(hinge, mul(d, ln * (0.12 + 0.88 * r / NR))), mul(normal, sag * r / NR)) for r in range(NR + 1)])
            UV.append([(0.12 + 0.88 * r / NR, (i + f) / (n - 1)) for r in range(NR + 1)])
        m.grid('FinCanvas', grp, P, UV, out=normal)
    for d, ln in zip(dirs, lengths):
        d = norm(d)
        pts = [add(hinge, mul(d, ln * f)) for f in (0.0, 0.25, 0.5, 0.75, 1.03)]
        m.tube('FinWood', pts, [rib_r * 1.3, rib_r * 1.15, rib_r, rib_r * 0.8, rib_r * 0.5], seg=8,
               uvs=[(f, 0.0) for f in (0.0, 0.25, 0.5, 0.75, 1.0)])


# Fin shapes: (sweep angle in degrees, rib length), and how deep the canvas scallops between the ribs.
FINS = {
    'bat': ([(-18, 250), (8, 330), (32, 380), (56, 350), (78, 270)], 0.16),
    'blade': ([(22, 250), (40, 420), (56, 500), (70, 380)], 0.07),
    'bone': ([(-18, 250), (8, 330), (32, 380), (56, 350), (78, 270)], 0.5),
    'fan': ([(-34, 285), (-10, 315), (14, 330), (38, 330), (62, 315), (86, 285)], -0.05),
}


def build_fins(m):
    for fin in S['fins']:
        ribs, scallop = FINS[fin['kind']]
        k = fin['scale']
        for side in (-1, 1):
            hinge = (X(fin['t']), side * (half_width(fin['t']) + 4), 52.0)
            dirs, lens = [], []
            for ang, ln in ribs:
                a = math.radians(ang)
                dirs.append((-math.sin(a), side * math.cos(a), 0.16 + 0.10 * math.cos(a)))
                lens.append(ln * k)
            fan(m, hinge, dirs, lens, (0.0, -side * 0.2, 1.0), scallop=scallop)
            m.sphere('Glow', hinge, 13.0, seg=8, rings=6)
    # Tail fluke behind the stern, like a whale's tail.
    k = S['tail']
    hinge = (X0 - 16.0, 0.0, -40.0)
    dirs, lens = [], []
    for ang, ln in ((-62, 330), (-34, 290), (0, 215), (34, 290), (62, 330)):
        a = math.radians(ang)
        dirs.append((-math.cos(a), math.sin(a), 0.10))
        lens.append(ln * k)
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
    k = (W / 270.0) ** 0.7

    def puff(x, y, z, r, flat=0.8):
        # Keep every puff out of the deck: sink it until it clears the deck's edge (with room to swell).
        t = (x - X0) / L
        if 0.0 <= t <= 1.0:
            gap = abs(y) - deck_edge(t)
            reach = r + 30.0
            if gap < reach:
                z = min(z, -flat * math.sqrt(reach * reach - max(gap, 0.0) ** 2))
        puffs.append(((x, y, z), r, flat))

    # The bed under the hull: big puffs along the keel, smaller ones billowing out past the rails.
    x = X0 + 60.0
    while x < X0 + L - 50.0:
        t = (x - X0) / L
        w, d = half_width(t), keel(t)
        r = rng.uniform(185, 235) * k * (0.55 + 0.45 * min(1.0, w / 180.0))
        puff(x, rng.uniform(-40, 40), -d - r * 0.33 + rng.uniform(-15, 15), r)
        x += rng.uniform(150, 200) * k
    for side in (-1, 1):
        x = X0 - 10.0
        while x < X0 + L - 110.0:
            t = max(0.0, (x - X0) / L)
            w, d = half_width(t), keel(t)
            r = rng.uniform(115, 185) * k * (0.5 + 0.5 * min(1.0, w / 150.0))
            puff(x, side * (w + r * rng.uniform(0.25, 0.6)), -d * 0.62 - rng.uniform(10, 70), r, rng.uniform(0.72, 0.9))
            if rng.random() < 0.55:     # a small puff riding on a big one
                r2 = r * rng.uniform(0.45, 0.62)
                puff(x + rng.uniform(-70, 70), side * (w + r * 0.9 + r2 * 0.3), -d * 0.62 + rng.uniform(-70, 10), r2, 0.85)
            x += r * rng.uniform(0.95, 1.3)
    # The wake: puffs shrinking away behind the stern, weaving a little.
    start, length = X0 - 70.0, 1230.0 * k
    x, i = start, 0
    while x > start - length:
        f = (start - x) / length
        r = lerp(205.0 * k, 55.0, f ** 0.8) * rng.uniform(0.85, 1.1)
        spread = lerp(170.0 * k, 40.0, f)
        y = math.sin(i * 1.1) * spread * 0.5 + rng.uniform(-spread, spread) * 0.6
        puff(x, y, -160.0 + 45.0 * math.sin(i * 0.8) - 40.0 * f + rng.uniform(-25, 25), r, 0.82)
        if f < 0.6:
            puff(x + rng.uniform(-60, 60), -y + rng.uniform(-80, 80), -200.0 + rng.uniform(-40, 30), r * 0.7, 0.82)
        x -= r * rng.uniform(0.75, 1.0)
        i += 1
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


if __name__ == '__main__':
    info = {}
    for name, style in STYLES.items():
        configure(style)
        boat = Mesh()
        build_hull(boat)
        build_timbers(boat)
        for mast in style['masts']:
            build_mast(boat, mast)
        build_cabin(boat)
        build_cargo(boat)
        build_fins(boat)
        boat.write('SM_CloudBoat_' + name, SLOTS)
        clouds = Mesh()
        build_clouds(clouds)
        clouds.write('SM_CloudBoat_%s_Clouds' % name, ['Cloud'])
        info[name] = dict(title=style['title'], length=style['L'], palette=style['palette'],
                          cloud=dict(top=style['cloud'][0], shadow=style['cloud'][1]),
                          flutter=style.get('flutter', 'along'), mood=style.get('mood', 'day'))
    # One round puff (radius 100) for the trail the ferry device leaves behind a moving boat.
    puff = Mesh()
    puff.sphere('Cloud', (0.0, 0.0, 0.0), 100.0, seg=24, rings=14)
    puff.write('SM_CloudBoat_Puff', ['Cloud'])
    with open(os.path.join(OUT, 'boat_styles.json'), 'w') as f:
        json.dump(info, f, indent=1)
