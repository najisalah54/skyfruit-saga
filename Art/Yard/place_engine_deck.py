# The Engine Deck (Cloudhaven's dungeon, off the Rust Shipyard's sky pier): run from the UEFN editor's Python.
# Three rusty floating platforms (gallery prefabs) in a chain out over the cloud sea, joined by plank gangways:
#   the sky pier -> the tank deck -> the engine house (the engine room) -> the headquarters (the boss arena).
# Every platform has its main deck 384 cm above its root, so all roots share one height and the decks line up.
import math
import unreal

ES = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
DECK = 'Cloudhaven/EngineDeck'
PIER_END = (10500.0, -175500.0)          # east end of the sky pier's deck (world cm)
DECK_Z = 21987.0                         # the sky pier's deck height
ROOT_Z = DECK_Z - 384.0
_FB = '/Fortilla_Bound/SetupAssets/'
PLANK = '/Game/Athena/Apollo/Environments/BuildingActors/Fortilla/Floors/Apollo_Fortilla_Floor_Wood_02'   # 512 x 512, pivot mid-edge on its Y side
GAP = 2500.0                             # open sky between two platforms (the gangway's free span)
# (prefab, label, deck point where you step on, deck point where you leave, walls to knock out), all from the
# root at yaw 0. The tank deck's middle is a floorless boat shed, so its gangways both sit on the near deck.
# The engine house's landing faces a blank ground-floor wall: one panel comes out so the gangway leads straight
# into the engine room (the stairs beside it still climb to the gallery above).
CHAIN = [(_FB + 'PID_CP_Fortilla_M_Gas_a', 'TankDeck', (-1600.0, -100.0), (-1900.0, 2750.0), []),
         (_FB + 'PID_CP_Fortilla_M_PowerHouse_a', 'EngineHouse', (-1600.0, 400.0), (-4600.0, 2200.0),
          [(-1537.0, 759.0, 'Apollo_Fortilla_Wall_01_C')]),
         (_FB + 'PID_CP_Fortilla_L_HQ_a', 'Headquarters', (-1000.0, 500.0), None, [])]


def clear_deck():
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()).startswith(DECK):
            ES.destroy_actor(a)


async def add(path, x, y, z, label):
    before = set(a.get_path_name() for a in ES.get_all_level_actors())
    name = path.split('/')[-1]
    await call_tool('EditorToolset.LevelToolset.AddToSceneFromAsset', assetPath=path + '.' + name, name=label,
                    xform={'translation': {'x': x, 'y': y, 'z': z}, 'rotation': {'pitch': 0, 'yaw': 0, 'roll': 0},
                           'scale3D': {'x': 1, 'y': 1, 'z': 1}})
    new = [a for a in ES.get_all_level_actors() if a.get_path_name() not in before]
    for a in new:
        a.set_folder_path(DECK + '/' + label)
    return len(new)


def gangway(x, y0, y1, label):
    # Two planks wide, running east (+Y) from y0 to y1, overlapping both decks by one plank.
    cls = unreal.load_object(None, PLANK + '.' + PLANK.split('/')[-1] + '_C')
    n = 0
    # Railings and deck trim standing across either landing would fence the gangway off: take them out.
    for a in ES.get_all_level_actors():
        name = a.get_class().get_name()
        if ('Railing' in name or 'Trim' in name) and str(a.get_folder_path()).startswith(DECK):
            o, e = a.get_actor_bounds(False)
            if abs(o.x - x) < 520.0 and min(abs(o.y - y0), abs(o.y - y1)) < 220.0 and abs(o.z - DECK_Z) < 250.0:
                ES.destroy_actor(a)
                n -= 1
    y = y0 - 512.0
    while y < y1 + 512.0:
        for dx in (-256.0, 256.0):
            a = ES.spawn_actor_from_class(cls, unreal.Vector(x + dx, y + 256.0, DECK_Z - 6.0), unreal.Rotator(0, 0, 0))
            a.set_folder_path(DECK + '/' + label)
            n += 1
        y += 512.0
    return n


async def main_engine_deck():
    clear_deck()
    out = {}
    px, py = PIER_END
    for k, (path, label, step_on, leave, knock) in enumerate(CHAIN):
        rx, ry = px - step_on[0], py + GAP - step_on[1]
        out[label] = await add(path, rx, ry, ROOT_Z, label)
        for kx, ky, kname in knock:
            for a in ES.get_all_level_actors():
                if a.get_class().get_name() == kname and str(a.get_folder_path()) == DECK + '/' + label:
                    o, e = a.get_actor_bounds(False)
                    if abs(o.x - rx - kx) < 60.0 and abs(o.y - ry - ky) < 60.0 and abs(o.z - DECK_Z - 190.0) < 120.0:
                        ES.destroy_actor(a)
                        out[label] -= 1
        out['Gangway%d' % k] = gangway(px, py, py + GAP, 'Gangway%d' % k)
        if leave:
            px, py = rx + leave[0], ry + leave[1]
    out['actors'] = sum(1 for a in ES.get_all_level_actors() if str(a.get_folder_path()).startswith(DECK))
    return out
