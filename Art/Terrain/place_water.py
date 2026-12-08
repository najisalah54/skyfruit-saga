# Places Cloudhaven's water (run from the UEFN editor's Python): the west river through Cascade Gorge,
# the mountain lake it starts from, the east stream, and three waterfalls (two over the island's edge,
# one from Cloudpeak into the lake). Reads cloudhaven_water.csv from Cloudhaven.WaterPaths and
# cloudhaven_edge.csv from Cloudhaven.EdgePlacements. Water bodies never change the landscape.
import math
import unreal

DIR = 'C:/Users/najis/frot/repo/Art/Terrain/'
CENTRE_Y = -300000.0
FOLDER = 'Cloudhaven/Water'
FALL_BP = '/CRG_Props/SetupAssets/Blueprints/'
ES = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
WORLD = unreal.SplineCoordinateSpace.WORLD


def rows(name):
    out = []
    for line in open(DIR + name).read().split():
        parts = line.split(',')
        if name.endswith('water.csv'):
            out.append((parts[0], float(parts[1]), float(parts[2]) + CENTRE_Y, float(parts[3])))
        else:
            out.append(tuple(float(v) for v in parts))
    return out


def spawn(cls, loc, yaw, label):
    a = ES.spawn_actor_from_class(cls, loc, unreal.Rotator(0, 0, yaw))
    a.set_actor_label(label)
    a.set_folder_path(FOLDER)
    return a


def bp(name):
    return unreal.load_object(None, FALL_BP + name + '.' + name + '_C')


def vk(name):
    # UEFN's own water bodies (Content Browser > Environment). The engine Water plugin classes
    # (unreal.WaterBodyRiver/Lake) and the Battle Royale water BPs fail upload validation.
    return unreal.load_object(None, '/Game/Valkyrie/' + name + '.' + name + '_C')


def rebuild(body):
    # Editing a water spline from Python leaves the water info mesh in the default shape (the water then
    # renders only over that default area, in the editor and in game). Duplicating the actor rebuilds it.
    label, folder = body.get_actor_label(), body.get_folder_path()
    copy = ES.duplicate_actor(body, None, unreal.Vector(0, 0, 0))
    ES.destroy_actor(body)
    copy.set_actor_label(label)
    copy.set_folder_path(folder)
    return copy


def ground(x, y):
    world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    hit = unreal.SystemLibrary.line_trace_single(world, unreal.Vector(x, y, 80000), unreal.Vector(x, y, -20000),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [],
                                                 unreal.DrawDebugTrace.NONE, True)
    return hit.to_tuple()[4].z if hit else None


def no_landscape(body):
    body.get_water_body_component().set_editor_property('affects_landscape', False)


def river(label, pts, width, depth, speed, extend):
    # Water spline through the course, carried a little past the last point so it reaches the edge.
    (x0, y0, z0), (x1, y1, z1) = pts[-2], pts[-1]
    d = math.hypot(x1 - x0, y1 - y0)
    pts = pts + [(x1 + (x1 - x0) / d * extend, y1 + (y1 - y0) / d * extend, z1)]
    body = spawn(vk('VK_Waterbody_River'), unreal.Vector(*pts[0]), 0, label)
    no_landscape(body)
    spline = body.get_water_spline()
    spline.clear_spline_points(False)
    for p in pts:
        spline.add_spline_point(unreal.Vector(*p), WORLD, False)
    spline.update_spline()
    comp = body.get_water_body_component()
    for i in range(len(pts)):
        comp.set_river_width_at_spline_input_key(float(i), width)
        comp.set_river_depth_at_spline_input_key(float(i), depth)
        comp.set_water_velocity_at_spline_input_key(float(i), speed)
    return rebuild(body)


def lake(label, cx, cy, z, radius):
    body = spawn(vk('VK_Waterbody_Lake'), unreal.Vector(cx, cy, z), 0, label)
    no_landscape(body)
    spline = body.get_water_spline()
    spline.clear_spline_points(False)
    for k in range(12):
        a = k * math.pi / 6
        r = radius * (1 + 0.08 * math.sin(3 * a))
        spline.add_spline_point(unreal.Vector(cx + math.cos(a) * r, cy + math.sin(a) * r, z), WORLD, False)
    spline.set_closed_loop(True, False)
    spline.update_spline()
    return rebuild(body)


def waterfall(label, x, y, top, out_yaw, width, height, reach, lean=0.0, splash=False, stretch=1.0, effect=True):
    # CP_Waterfall_03 pours toward its local +Y, so yaw = out_yaw - 90 (checked in the viewport).
    # lean (deg) tips the bottom outward (negative roll swings it toward local +Y) to clear a sloping wall.
    fall = spawn(bp('CP_Waterfall_03'), unreal.Vector(x, y, top - 100), out_yaw - 90, label)
    if lean:
        fall.set_actor_rotation(unreal.Rotator(-lean, 0, out_yaw - 90), False)
    fall.set_actor_scale3d(unreal.Vector(width / 1918.0, reach / 2494.0, height * stretch / 4480.0))
    out = math.radians(out_yaw)
    bottom = top - height
    throw = reach * 0.5 + height * math.sin(math.radians(lean))
    fx, fy = x + math.cos(out) * throw, y + math.sin(out) * throw
    if not effect:
        return fall, None
    if splash:
        # A fall into a shaded basin: the 100 m mist column turns into a dark haze there, so splash instead.
        mist = spawn(bp('CP_P_Atmospheric_NS_Splashes'), unreal.Vector(fx, fy, bottom), 0, label + '_Splash')
    else:
        mist = spawn(bp('CP_P_Atmospheric_NS_Mist'), unreal.Vector(fx, fy, bottom + 2000), 0, label + '_Mist')
    return fall, mist


def basin_fall(x, y, top, surface, lean=9.0):
    # The waterfall material fades out over the lower ~40% of the mesh, so one segment either stops in mid-air
    # or, stretched, shows its dithered fade (and stretched sheets) at the lake surface. So two stacked
    # segments: the upper one fades out between 36% and 60% of the drop; the lower one starts at 20%, 1.5 m
    # behind it so the upper sheet hides its top lip, and runs on so its own fade is under the water.
    # A splash marks the landing.
    drop = top - surface
    upper = waterfall('Waterfall_Cloudpeak', x, y, top, 180.0, 2000.0, 0.6 * drop, 2200.0, lean, False, 1.0, False)[0]
    shift = 0.2 * drop * math.sin(math.radians(lean)) - 150.0
    top2 = top - 0.2 * drop
    lower = waterfall('Waterfall_Cloudpeak_Lower', x - shift, y, top2 + 100, 180.0, 2000.0, (top2 - surface) / 0.6,
                      2200.0, lean, False, 1.0, False)[0]
    land = 1100.0 + drop * math.sin(math.radians(lean))
    spawn(bp('CP_P_Atmospheric_NS_Splashes'), unreal.Vector(x - land, y, surface), 0, 'Waterfall_Cloudpeak_Splash')
    return upper, lower


def main():
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()) in (FOLDER, 'WaterTest') or a.get_actor_label() == 'TestRiver':
            ES.destroy_actor(a)
    for a in ES.get_all_level_actors():
        if a.get_class().get_name() == 'WaterBrushManager_C':
            ES.destroy_actor(a)
    water = rows('cloudhaven_water.csv')
    edge = rows('cloudhaven_edge.csv')
    west = [(x, y, z) for n, x, y, z in water if n == 'west']
    east = [(x, y, z) for n, x, y, z in water if n == 'east']
    falls = {n: (x, y, z) for n, x, y, z in water if n.startswith('fall_')}
    lx, ly, lz = [(x, y, z) for n, x, y, z in water if n == 'lake'][0]
    # The river starts at the lake's shore: where a river overlaps a lake it takes over the water info and
    # the lake surface disappears around it.
    west = [p for p in west if math.hypot(p[0] - lx, p[1] - ly) > 4600.0]
    river('River_CascadeGorge', west, 1500.0, 350.0, 140.0, 3000.0)
    river('Stream_East', east, 800.0, 150.0, 90.0, 2000.0)
    lake('Lake_Cloudpeak', lx, ly, lz, 5600.0)
    # Edge falls: aim along the edge's outward direction nearest each river mouth.
    for key, label, width in (('fall_west', 'Waterfall_Gorge', 2200.0), ('fall_east', 'Waterfall_East', 1300.0)):
        fx, fy, fz = falls[key]
        e = min(edge, key=lambda r: (r[0] - fx) ** 2 + (r[1] + CENTRE_Y - fy) ** 2)
        ex, ey = e[0], e[1] + CENTRE_Y
        waterfall(label, ex, ey, fz, e[3], width, 15000.0, 5000.0)
    # Cloudpeak fall: walk north from the lake up the basin wall to its lip (where the climb flattens out),
    # so the water pours over the top of the wall and lands in the lake.
    prev = ground(lx + 4000, ly)
    for step in range(100, 9000, 100):
        x = lx + 4000 + step
        gz = ground(x, ly)
        if gz is not None and prev is not None and gz - lz > 2500 and gz - prev < 80:
            basin_fall(x - 200, ly, gz, lz)
            break
        prev = gz
    # Spawning a water body brings back a WaterBrushManager, which would carve the landscape.
    for a in ES.get_all_level_actors():
        if a.get_class().get_name() == 'WaterBrushManager_C':
            ES.destroy_actor(a)
    # Water bodies only rebuild their water info mesh on an editor change: nudge each one once.
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()) == FOLDER and a.get_class().get_name().startswith('VK_Waterbody'):
            loc = a.get_actor_location()
            a.set_actor_location(loc + unreal.Vector(0, 0, 1), False, False)
            a.set_actor_location(loc, False, False)
    print('water placed')


main()
