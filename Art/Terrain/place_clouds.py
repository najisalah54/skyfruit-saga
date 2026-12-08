# Cloudhaven's cloud paths (run from the UEFN editor's Python): walkable cloud bridges from the island's rim
# out to floating cloud platforms, plus bounce clouds that launch players upward. Inspired by the feel of
# sky islands over a sea of clouds; all shapes are our own.
# Uses the Clouds gallery props (CP_Cloud_0x, with collision) and hidden Classic Bouncer devices; both pass
# upload validation. Reads cloudhaven_edge.csv (Cloudhaven.EdgePlacements) and cloudhaven_water.csv.
import math
import random
import unreal

DIR = 'C:/Users/najis/frot/repo/Art/Terrain/'
CENTRE_Y = -300000.0
FOLDER = 'Cloudhaven/CloudPaths'
ES = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
CLOUD = '/CRG_Props/SetupAssets/Blueprints/CP_Cloud_0%d'
BOUNCER = '/CRD_Bouncer/SetupAssets/Classic_Bouncer/BP_Device_ClassicBouncer'
# (fraction of the rim's length, path length m, rise m over the path, platform radius m)
PATHS = [(0.12, 90.0, 6.0, 14.0), (0.42, 120.0, -10.0, 18.0), (0.71, 75.0, 12.0, 12.0)]
# Bouncer device options (Python cannot set them: apply to each of placed_bouncers with the MCP tool
# CreativeDeviceSubsystem.SetClassicDeviceOption). The pad is hidden so the cloud itself seems to bounce.
BOUNCER_OPTIONS = {'VisibleDuringGame': 'False', 'IsIndestructible': 'True', 'BounceDirection': 'Vertical',
                   'bIncreasedAirControl': 'True', 'DeviceFX': 'False'}


def cls(path):
    name = path.split('/')[-1]
    return unreal.load_object(None, path + '.' + name + '_C')


def place(c, x, y, z, yaw, sx, sy, sz, label):
    a = ES.spawn_actor_from_class(c, unreal.Vector(x, y, z), unreal.Rotator(0, 0, yaw))
    a.set_actor_scale3d(unreal.Vector(sx, sy, sz))
    a.set_actor_label(label)
    a.set_folder_path(FOLDER)
    return a


def top_offset(a):
    # Height of the actor's top above its pivot, so clouds can be placed by where players stand.
    o, e = a.get_actor_bounds(False)
    return o.z + e.z - a.get_actor_location().z


def cloud(rng, x, y, top, s, label):
    a = place(cls(CLOUD % rng.randint(1, 4)), x, y, top, rng.uniform(0, 360), s, s, s * 0.7, label)
    a.set_actor_location(unreal.Vector(x, y, top - top_offset(a)), False, False)
    return a


def surface(x, y, actor):
    # Where players actually stand on a cloud: its collision is lumpy and sits up to ~2 m under its bounds.
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    hit = unreal.SystemLibrary.line_trace_single(world, unreal.Vector(x, y, 80000), unreal.Vector(x, y, -20000),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [],
                                                 unreal.DrawDebugTrace.NONE, True)
    t = hit.to_tuple() if hit else None
    return t[4].z if t and t[9] == actor else None


def bounce_cloud(rng, x, y, top, label, launch=22.0):
    # A cloud with a hidden bouncer sunk into its walkable surface (a hidden bouncer has no collision, so
    # above the surface players walk under it): stepping on the cloud launches the player.
    c = cloud(rng, x, y, top, 1.6, label)
    z = surface(x, y, c)
    b = place(cls(BOUNCER), x, y, (z if z is not None else top - 180) - 20, 0, 1.6, 1.6, 1.0, label + '_Bouncer')
    return b, launch


def gaps():
    out = []
    for line in open(DIR + 'cloudhaven_water.csv').read().split():
        p = line.split(',')
        if p[0].startswith('fall_'):
            out.append((float(p[1]), float(p[2]) + CENTRE_Y))
    return out


def ground(x, y):
    # Landscape height (ignoring clouds, which are not placed yet when this runs for a path).
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    hit = unreal.SystemLibrary.line_trace_single(world, unreal.Vector(x, y, 80000), unreal.Vector(x, y, -20000),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [],
                                                 unreal.DrawDebugTrace.NONE, True)
    return hit.to_tuple()[4].z if hit else None


def drop_off(x0, y0, ox, oy, rim):
    # Distance out from the rim point to where the cliff rocks end (they reach out up to ~30 m).
    for d in range(300, 6000, 200):
        g = ground(x0 + ox * d, y0 + oy * d)
        if g is None or g < rim - 1500:
            return d
    return None


def layout(n, x0, y0, yaw, rim, length, rise, radius):
    # Cloud positions for one path: (x, y, top) along a gentle S-curve, then the platform centre.
    ox, oy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    side = (-oy, ox)
    edge_d = drop_off(x0, y0, ox, oy, rim)
    if edge_d is None:
        return None
    start = edge_d - 400.0  # first cloud overlaps the rock lip so players can step straight on
    steps = int(length * 100 / 800)
    pts = []
    for k in range(steps + 1):
        t = k / float(steps)
        d = start + t * length * 100
        wob = math.sin(t * math.pi * 2 + n) * 600 * math.sin(t * math.pi)
        pts.append((x0 + ox * d + side[0] * wob, y0 + oy * d + side[1] * wob,
                    rim - 40 + rise * 100 * (3 * t * t - 2 * t * t * t)))
    d = start + length * 100 + radius * 100
    return pts, (x0 + ox * d, y0 + oy * d, rim - 40 + rise * 100), (ox, oy)


def open_air(pts, centre, radius):
    # True when nothing of the island is near or above the path past its first cloud, nor under the
    # platform: some rim stretches face a bay, and a path there would run across land.
    probe = list(pts[1:]) + [centre]
    cx, cy, ctop = centre
    for k in range(12):
        a = k * math.pi / 6
        probe.append((cx + math.cos(a) * radius * 110, cy + math.sin(a) * radius * 110, ctop))
    for x, y, top in probe:
        g = ground(x, y)
        if g is not None and g > top - 1200:
            return False
    return True


def main():
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()) == FOLDER:
            ES.destroy_actor(a)
    edge = [tuple(float(v) for v in l.split(',')) for l in open(DIR + 'cloudhaven_edge.csv').read().split()]
    edge = [(x, y + CENTRE_Y, z, yaw) for x, y, z, yaw in edge]
    falls = gaps()
    rng = random.Random(11)
    bouncers = []
    for n, (frac, length, rise, radius) in enumerate(PATHS):
        i = int(frac * len(edge))
        for tries in range(len(edge) // 3):
            x0, y0, _, yaw = edge[i]
            rim = ground(x0, y0)
            # Away from any waterfall outlet, and out over open air.
            if rim is not None and all(math.hypot(x0 - fx, y0 - fy) >= 9000 for fx, fy in falls):
                lay = layout(n, x0, y0, yaw, rim, length, rise, radius)
                if lay and open_air(lay[0], lay[1], radius):
                    pts, centre, (ox, oy) = lay
                    break
            i = (i + 3) % len(edge)
        else:
            print('no open rim for path %d' % n)
            continue
        for k, (x, y, top) in enumerate(pts):
            cloud(rng, x, y, top, rng.uniform(1.7, 2.1), 'CloudPath_%d_%02d' % (n, k))
        # Platform: a ring of big clouds around a flat core, with a bounce cloud on the far side.
        cx, cy, ctop = centre
        cloud(rng, cx, cy, ctop, 4.5, 'CloudIsle_%d_Core' % n)
        for k in range(8):
            a = k * math.pi / 4 + rng.uniform(-0.2, 0.2)
            r = radius * 100 * rng.uniform(0.7, 0.9)
            cloud(rng, cx + math.cos(a) * r, cy + math.sin(a) * r, ctop + rng.uniform(-80, 60), rng.uniform(3.0, 3.8),
                  'CloudIsle_%d_%d' % (n, k))
        bouncers.append(bounce_cloud(rng, cx + ox * radius * 40, cy + oy * radius * 40, ctop + 40, 'CloudIsle_%d_Bounce' % n))
    print('cloud paths placed')
    return [(b.get_path_name(), launch) for b, launch in bouncers]


placed_bouncers = main()
