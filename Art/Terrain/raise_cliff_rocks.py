# Closes the step between the island's grass rim and the cliff rocks: run from the UEFN editor's Python.
# place_cliff_rocks.py set the top row 5-8 m below the rim, which left the landscape's own steep wall showing as
# a dark sawtooth band all round the island. This lifts every top-row rock until its top sits just under the
# rim (never above the ground it reaches under), and lifts whatever stands on a rock by the same amount.
# Safe to run again: rocks already up are left alone.
import math
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Caves/place_caves.py').read())   # LSE, LAND, OX, OY, STEP, RX, RY, ES

EDGE_CSV = 'C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_edge.csv'
ROCK_FOLDER = 'Cloudhaven/CliffRocks'
LIP = 90.0            # rock top this far under the rim (cm)
MIN_LIFT = 60.0
WORLD = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()


def edge():
    out = []
    for line in open(EDGE_CSV).read().split():
        x, y, z, yaw = [float(v) for v in line.split(',')]
        out.append((x, y - 300000.0, z, yaw))
    return out


def nearest(pts, x, y):
    return min(pts, key=lambda p: (p[0] - x) ** 2 + (p[1] - y) ** 2)


def land_at(h, x, y):
    i, j = int(round((x - OX) / STEP)), int(round((y - OY) / STEP))
    if 0 <= i < RX and 0 <= j < RY:
        return h[j * RX + i]
    return None


def raise_rocks():
    pts = edge()
    h = LSE.get_heightmap_data(LAND, 'Layer')
    actors = ES.get_all_level_actors()
    rocks = [a for a in actors if str(a.get_folder_path()) == ROCK_FOLDER and a.get_actor_label().startswith('CliffRock_0_')]
    lifts = {}
    for a in rocks:
        p = a.get_actor_location()
        ex, ey, ez, yaw = nearest(pts, p.x, p.y)
        ox, oy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        o, e = a.get_actor_bounds(False)
        reach = 0.5 * min(e.x, e.y)
        # The ground the rock reaches under, inland of the rim: its top must stay below all of it.
        cap = ez
        for d in (300.0, 0.35 * reach, 0.7 * reach):
            for side in (-0.5, 0.0, 0.5):
                g = land_at(h, ex - ox * d - oy * side * reach, ey - oy * d + ox * side * reach)
                if g is not None and g > ez - 2500.0:
                    cap = min(cap, g)
        lift = cap - LIP - p.z
        if lift > MIN_LIFT:
            lifts[a.get_path_name()] = (a, lift)
    # Whatever stands on a rock that is about to move goes up with it.
    riders = []
    moving = set(lifts)
    for a in actors:
        if str(a.get_folder_path()) == ROCK_FOLDER:
            continue
        p = a.get_actor_location()
        e = nearest(pts, p.x, p.y)
        if (e[0] - p.x) ** 2 + (e[1] - p.y) ** 2 > 7000.0 ** 2 or land_at(h, p.x, p.y) is None:
            continue
        hit = unreal.SystemLibrary.line_trace_single(WORLD, unreal.Vector(p.x, p.y, p.z + 120.0), unreal.Vector(p.x, p.y, p.z - 400.0),
                                                     unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [a],
                                                     unreal.DrawDebugTrace.NONE, True)
        t = hit.to_tuple() if hit else None
        if t and t[9] and t[9].get_path_name() in moving:
            riders.append((a, lifts[t[9].get_path_name()][1]))
    for a, lift in list(lifts.values()) + riders:
        a.modify()
        p = a.get_actor_location()
        a.set_actor_location(unreal.Vector(p.x, p.y, p.z + lift), False, False)
    amounts = sorted(l for _, l in lifts.values())
    return {'rocks': len(rocks), 'lifted': len(lifts), 'riders': len(riders),
            'median': int(amounts[len(amounts) // 2]) if amounts else 0, 'max': int(amounts[-1]) if amounts else 0}
