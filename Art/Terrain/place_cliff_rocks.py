# Dresses the Cloudhaven cliff edge with Fortnite gallery cliff props (run from the UEFN editor's Python).
# Reads cloudhaven_edge.csv (made by Cloudhaven.EdgePlacements: world X, Y relative to the island centre,
# rim height, outward yaw) and places two overlapping rows of rock down the cliff wall, so the landscape's
# vertical wall is hidden behind real rock from the rim down to the cloud sea.
# Only gallery prop Blueprints are used: the raw gallery meshes fail upload validation.
import math
import random
import unreal

CSV = 'C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_edge.csv'
CENTRE_Y = -300000.0  # landscape centre (cm)
FOLDER = 'Cloudhaven/CliffRocks'
BP = '/FNEC_Ch6_N_Assets/SetupAssets/Blueprints/'
# name: pivot sits at the top of the rock for all of these.
ROCKS = ['FNEC_Hermes_Cliff_Default_Large_A_A_NoRVT', 'FNEC_Hermes_Cliff_Default_Large_A_B_NoRVT',
         'FNEC_Hermes_Cliff_Default_Large_B_A_NoRVT', 'FNEC_Hermes_Cliff_Default_Large_C_B_NoRVT',
         'FNEC_Hermes_Cliff_Default_Blob_A_A_NoRVT', 'FNEC_Hermes_Cliff_Default_Blob_A_B_NoRVT',
         'FNEC_Hermes_Cliff_Default_MedCorner_A_A_NoRVT', 'FNEC_Hermes_Cliff_Default_Peak_A_A_NoRVT',
         'FNEC_Hermes_Cliff_Default_RoundTop_Tall_B_A_NoRVT']
# Waterfall outlets (world cm, from Cloudhaven.WaterPaths): keep the rock out of the falling water.
GAPS = [(float(l.split(',')[1]), float(l.split(',')[2]) + CENTRE_Y, 3500.0)
        for l in open('C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_water.csv').read().split() if l.startswith('fall_')]
# (top below rim m, height min/max m, push outward m, step factor)
ROWS = [(5.0, 50.0, 70.0, 3.0, 0.55), (50.0, 70.0, 95.0, 9.0, 0.6)]

ES = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)


def load_edge():
    pts = []
    for line in open(CSV).read().split():
        x, y, z, yaw = [float(v) for v in line.split(',')]
        pts.append((x, y + CENTRE_Y, z, yaw))
    return pts


def sample(pts, cum, s):
    # Position, rim and outward yaw at arc length s (cm), interpolated between edge points.
    total = cum[-1]
    s %= total
    i = max(0, min(len(cum) - 2, next(k for k in range(1, len(cum)) if cum[k] >= s) - 1))
    t = (s - cum[i]) / max(1.0, cum[i + 1] - cum[i])
    a, b = pts[i], pts[(i + 1) % len(pts)]
    dyaw = (b[3] - a[3] + 180) % 360 - 180
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, min(a[2], b[2]), a[3] + dyaw * t)


def main():
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()) == FOLDER:
            ES.destroy_actor(a)
    classes = {}
    for n in ROCKS:
        cls = unreal.load_object(None, BP + n + '.' + n + '_C')
        probe = ES.spawn_actor_from_class(cls, unreal.Vector(0, 0, -50000), unreal.Rotator(0, 0, 0))
        o, e = probe.get_actor_bounds(False)
        classes[n] = (cls, 2 * e.z, (e.x + e.y))  # height, mean footprint width (cm)
        ES.destroy_actor(probe)
    pts = load_edge()
    cum = [0.0]
    for i in range(1, len(pts) + 1):
        a, b = pts[i - 1], pts[i % len(pts)]
        cum.append(cum[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    rng = random.Random(7)
    count = 0
    for row, (below, hmin, hmax, push, stepf) in enumerate(ROWS):
        s = rng.uniform(0, 3000)
        while s < cum[-1]:
            n = rng.choice(ROCKS)
            cls, h, w = classes[n]
            height = rng.uniform(hmin, hmax) * 100
            scale = height / h
            width = w * scale
            x, y, rim, yaw = sample(pts, cum, s + width * 0.3)
            s += max(1500.0, width * stepf)
            if any(math.hypot(x - gx, y - gy) < r + width * 0.35 for gx, gy, r in GAPS):
                continue
            out = math.radians(yaw)
            off = (push + rng.uniform(-2, 4)) * 100
            px, py = x + math.cos(out) * off, y + math.sin(out) * off
            pz = rim - (below + rng.uniform(0, 3)) * 100
            a = ES.spawn_actor_from_class(cls, unreal.Vector(px, py, pz), unreal.Rotator(0, 0, rng.uniform(0, 360)))
            a.set_actor_scale3d(unreal.Vector(scale, scale, scale * rng.uniform(0.9, 1.05)))
            a.set_actor_label('CliffRock_%d_%03d' % (row, count))
            a.set_folder_path(FOLDER)
            count += 1
    print('cliff rocks placed: %d' % count)
    return count


placed = main()
