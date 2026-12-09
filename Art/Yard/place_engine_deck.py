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
STAIR = '/Game/Athena/Apollo/Environments/BuildingActors/Fortilla/Stairs/Apollo_Fortilla_Stair_Corner'   # one tile, rises 384
GAP = 2500.0                             # open sky between two platforms (the gangway's free span)
# (prefab, label, deck point where you step on, deck point where you leave, walls to knock out, inner bridges),
# all from the root at yaw 0. An inner bridge is (x0, x1, y): planks along X joining two decks of one platform.
# The tank deck's middle is a floorless boat shed, so a catwalk past its west side joins the near and far decks.
# The engine house's landing faces a blank ground-floor wall: one panel comes out so the gangway leads straight
# into the engine room (the stairs beside it still climb to the gallery above).
# The entry room ends in a 3.8 m drop into the engine pit, whose own stairs are all on the far side: STAIRS adds
# one flight (x, y, z from the root, yaw) so the way back out exists too.
STAIRS = {'EngineHouse': [(-2336.0, 950.0, -384.0, 0.0)]}
CHAIN = [(_FB + 'PID_CP_Fortilla_M_Gas_a', 'TankDeck', (-1600.0, -100.0), (-4600.0, 2600.0), [],
          [(-2100.0, -3600.0, 340.0)]),
         (_FB + 'PID_CP_Fortilla_M_PowerHouse_a', 'EngineHouse', (-1600.0, 400.0), (-4600.0, 2200.0),
          [(-1537.0, 759.0, 'Apollo_Fortilla_Wall_01_C')], []),
         (_FB + 'PID_CP_Fortilla_L_HQ_a', 'Headquarters', (-1000.0, 500.0), None, [], [])]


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


def _open(x0, x1, y0, y1):
    # Railings and deck trim standing in this box would fence a gangway off: take them out.
    n = 0
    for a in ES.get_all_level_actors():
        name = a.get_class().get_name()
        if ('Railing' in name or 'Trim' in name) and str(a.get_folder_path()).startswith(DECK):
            o, e = a.get_actor_bounds(False)
            if x0 < o.x < x1 and y0 < o.y < y1 and abs(o.z - DECK_Z) < 250.0:
                ES.destroy_actor(a)
                n += 1
    return n


def _plank(x, y, label):
    cls = unreal.load_object(None, PLANK + '.' + PLANK.split('/')[-1] + '_C')
    a = ES.spawn_actor_from_class(cls, unreal.Vector(x, y, DECK_Z - 6.0), unreal.Rotator(0, 0, 0))
    a.set_folder_path(DECK + '/' + label)


def gangway(x, y0, y1, label):
    # Two planks wide, running east (+Y) from y0 to y1, overlapping both decks by one plank.
    _open(x - 520.0, x + 520.0, y0 - 220.0, y0 + 220.0)
    _open(x - 520.0, x + 520.0, y1 - 220.0, y1 + 220.0)
    n = 0
    y = y0 - 512.0
    while y < y1 + 512.0:
        for dx in (-256.0, 256.0):
            _plank(x + dx, y + 256.0, label)
            n += 1
        y += 512.0
    return n


def catwalk(x0, x1, y, label):
    # Two planks wide, running along X between x0 and x1 (either order), centred on y.
    lo, hi = min(x0, x1), max(x0, x1)
    _open(lo - 220.0, lo + 220.0, y - 520.0, y + 520.0)
    _open(hi - 220.0, hi + 220.0, y - 520.0, y + 520.0)
    n = 0
    x = lo
    while x < hi:
        for dy in (-256.0, 256.0):
            _plank(x + 256.0, y + dy, label)
            n += 1
        x += 512.0
    return n


async def main_engine_deck():
    clear_deck()
    out = {}
    px, py = PIER_END
    for k, (path, label, step_on, leave, knock, inner) in enumerate(CHAIN):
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
        for sx, sy, sz, syaw in STAIRS.get(label, []):
            st = ES.spawn_actor_from_class(unreal.load_object(None, STAIR + '.' + STAIR.split('/')[-1] + '_C'),
                                           unreal.Vector(rx + sx, ry + sy, DECK_Z + sz), unreal.Rotator(0, 0, syaw))
            st.set_folder_path(DECK + '/' + label)
            out[label] += 1
        for m, (ix0, ix1, iy) in enumerate(inner):
            out['Catwalk%d_%d' % (k, m)] = catwalk(rx + ix0, rx + ix1, ry + iy, 'Catwalk%d_%d' % (k, m))
        if leave:
            px, py = rx + leave[0], ry + leave[1]
    out['actors'] = sum(1 for a in ES.get_all_level_actors() if str(a.get_folder_path()).startswith(DECK))
    return out
