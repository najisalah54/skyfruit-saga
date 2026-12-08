# Places the Cloudhaven Dojo (run from the UEFN editor's Python, which provides call_tool): the Dojo gallery's
# Fireglow prefab (orange-roofed keep on a stone base) on the round Dojo terrace above Harbour Town, its front
# stairs facing the town. The prefab spawns as a FortPlaysetRoot with every piece attached, so the root moves
# and turns the whole building.
import math
import unreal

PREFAB = '/Dojo_Comp/SetupAssets/Maps/PID_FNEC_Dojo_M_Fireglow.PID_FNEC_Dojo_M_Fireglow'
FOLDER = 'Cloudhaven/Dojo'
MPP = 2.96            # Cloudhaven.MetresPerPx
CENTRE_Y = -300000.0  # landscape centre
TERRACE = (640, 632)  # Cloudhaven.cs Dojo terrace, map px
TOWN = (480, 700)     # middle of Harbour Town, map px
ES = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)


def world(px, py):
    return (450 - py) * MPP * 100, CENTRE_Y + (px - 475) * MPP * 100


def ground(x, y):
    w = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
    hit = unreal.SystemLibrary.line_trace_single(w, unreal.Vector(x, y, 80000), unreal.Vector(x, y, -20000),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, True, [],
                                                 unreal.DrawDebugTrace.NONE, True)
    return hit.to_tuple()[4].z


async def place_dojo():
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()) == FOLDER:
            ES.destroy_actor(a)
    x, y = world(*TERRACE)
    tx, ty = world(*TOWN)
    # At yaw 0 the prefab's front stairs face -Y (yaw -90 in world terms).
    yaw = math.degrees(math.atan2(ty - y, tx - x)) + 90
    before = set(a.get_path_name() for a in ES.get_all_level_actors())
    await call_tool('EditorToolset.LevelToolset.AddToSceneFromAsset', assetPath=PREFAB, name='Dojo_Fireglow',
                    xform={'translation': {'x': x, 'y': y, 'z': ground(x, y)},
                           'rotation': {'pitch': 0, 'yaw': yaw, 'roll': 0}, 'scale3D': {'x': 1, 'y': 1, 'z': 1}})
    new = [a for a in ES.get_all_level_actors() if a.get_path_name() not in before]
    root = [a for a in new if a.get_actor_label() == 'Dojo_Fireglow'][0]
    for a in new:
        a.set_folder_path(FOLDER)
    # The root is not the building's centre: centre the footprint on the terrace.
    xs, ys = [], []
    for a in new:
        if a is root:
            continue
        o, e = a.get_actor_bounds(False)
        xs += [o.x - e.x, o.x + e.x]
        ys += [o.y - e.y, o.y + e.y]
    loc = root.get_actor_location()
    root.set_actor_location(unreal.Vector(loc.x + x - (min(xs) + max(xs)) / 2, loc.y + y - (min(ys) + max(ys)) / 2,
                                          loc.z), False, False)
    return root
