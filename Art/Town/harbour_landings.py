# Levels the ground where each harbour pier meets the land (run from the UEFN editor's Python, before
# place_harbour.main_harbour()): the rim of the bay rises and falls by a metre or more around the piers, so the
# deck either dug into a grass lip or stood above it, and players had to jump on and off. Around each pier's
# land end the landscape is set to 5 cm under the deck, feathered into the slope behind and to the sides, and
# anything under the pier's first metres that rose above the deck is cut down to it.
import math

exec(open('C:/Users/najis/frot/repo/Art/Town/place_harbour.py', encoding='utf-8-sig').read())

LSE = unreal.get_editor_subsystem(unreal.LandscapeEditorSubsystem)
LAND = [a for a in ES.get_all_level_actors() if a.get_actor_label() == 'LS_Cloudhaven'][0]
_res = LSE.get_landscape_resolution(LAND)
RX, RY = _res.x, _res.y
_t = LAND.get_actor_transform()
OX, OY, STEP = _t.translation.x, _t.translation.y, _t.scale3d.x

FLAT_U = (-900.0, -150.0)   # flat landing along the pier axis (u, cm; 0 = the rim point, + seaward)
FLAT_V = 560.0              # half width of the landing (the deck is 512 each side of its axis)
FEATHER = 450.0             # blend into the original ground


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def main_landings():
    piers = find_piers()   # saved sites, so this can be run again without drifting
    h = LSE.get_heightmap_data(LAND, 'Layer')
    changed = 0
    for x0, y0, (ox, oy, deck) in piers:
        target = deck - 5
        r = abs(FLAT_U[0]) + FEATHER + 200
        i0, i1 = int((x0 - r - OX) / STEP), int((x0 + r - OX) / STEP) + 1
        j0, j1 = int((y0 - r - OY) / STEP), int((y0 + r - OY) / STEP) + 1
        for j in range(max(0, j0), min(RY, j1 + 1)):
            for i in range(max(0, i0), min(RX, i1 + 1)):
                x, y = OX + i * STEP, OY + j * STEP
                u = (x - x0) * ox + (y - y0) * oy
                v = abs(-(x - x0) * oy + (y - y0) * ox)
                k = j * RX + i
                old = h[k]
                if u > FLAT_U[1] and u < PIER_TILES * TILE and v < FLAT_V + 100:
                    # Under the deck: nothing may poke through it.
                    new = min(old, target)
                else:
                    du = max(FLAT_U[0] - u, 0.0, u - FLAT_U[1])
                    dv = max(0.0, v - FLAT_V)
                    wgt = 1.0 - smooth(math.hypot(du, dv) / FEATHER)
                    if wgt <= 0:
                        continue
                    new = old + (target - old) * wgt
                    if u > FLAT_U[1]:
                        new = min(old, new)   # beside the pier past the rim: only cut, never build out
                if abs(new - old) > 0.5:
                    h[k] = new
                    changed += 1
    LSE.set_heightmap_data(LAND, 'Layer', h)
    print('harbour landings: %d piers, %d vertices changed' % (len(piers), changed))
    return changed
