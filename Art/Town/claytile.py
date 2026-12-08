# Builds Japanese-style houses from Fortnite's ClayTile building kit (the Hermes set used by the Shogun and
# Dojo galleries), run from the UEFN editor's Python. The kit is on the Fortnite build grid: 512 cm tiles,
# 384 cm storeys. A floor's pivot is the middle of its -Y edge and it covers +Y; a wall on that edge shares
# the pivot and runs along X (yaw 0). Every piece is spawned as a child-free actor in one folder per house.
import math
import random
import unreal

KIT = '/Hermes/Sets/ClayTile/Blueprints/'
TILE = 512.0
FLIP = 0.0  # 180 builds the walls inside out (plank face outward), for comparison
STOREY = 384.0
ES = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
_cls = {}


def piece(path):
    if path not in _cls:
        name = path.split('/')[-1]
        _cls[path] = unreal.load_object(None, KIT + path + '.' + name + '_C')
    return _cls[path]


class House(object):
    # A house on a W x D tile grid, origin = its south-west corner, turned by yaw (deg) around that corner.
    def __init__(self, x, y, z, yaw, folder):
        self.x, self.y, self.z, self.yaw, self.folder = x, y, z, yaw, folder
        self.c, self.s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))

    def put(self, path, lx, ly, lz, lyaw, label=None, scale=None):
        wx = self.x + lx * self.c - ly * self.s
        wy = self.y + lx * self.s + ly * self.c
        a = ES.spawn_actor_from_class(piece(path), unreal.Vector(wx, wy, self.z + lz),
                                      unreal.Rotator(0, 0, self.yaw + lyaw))
        if scale:
            a.set_actor_scale3d(unreal.Vector(*scale))
        a.set_folder_path(self.folder)
        if label:
            a.set_actor_label(label)
        return a

    # Edge helpers: tile (i, j) has corners (i*T, j*T)..((i+1)*T, (j+1)*T) in local space. A ClayTile wall's
    # plastered outer face is its local +Y side and the plank inner face its -Y side, so each wall is turned
    # to put +Y outward (yaw 180 on the south edge): built the other way round a house shows dark planks.
    def south(self, path, i, j, lz):
        return self.put(path, (i + 0.5) * TILE, j * TILE, lz, 180 + FLIP)

    def north(self, path, i, j, lz):
        return self.put(path, (i + 0.5) * TILE, (j + 1) * TILE, lz, 0 + FLIP)

    def west(self, path, i, j, lz):
        return self.put(path, i * TILE, (j + 0.5) * TILE, lz, -90 + FLIP)

    def east(self, path, i, j, lz):
        return self.put(path, (i + 1) * TILE, (j + 0.5) * TILE, lz, 90 + FLIP)

    def gable_roof(self, w, lz):
        # Ridge along local X over a 2-tile-deep house: each slope piece's pivot is its high edge, so both
        # sit on the ridge line and fall away from it (yaw 180 toward -Y, yaw 0 toward +Y).
        for i in range(w):
            self.put('Roofs/BP_ClayTile_Roof_Str_A_A', (i + 0.5) * TILE, TILE, lz, 180)
            self.put('Roofs/BP_ClayTile_Roof_Str_A_A', (i + 0.5) * TILE, TILE, lz, 0)
        for gx in (0.0, w * TILE):
            self.put('Walls/BP_ClayTile_Roof_Endcap_B_B', gx, 0.5 * TILE, lz, 90)
            self.put('Walls/BP_ClayTile_Roof_Endcap_B_B', gx, 1.5 * TILE, lz, -90)

    def build(self, w, storeys, rng, door=None, style=None):
        # A w x 2 house: floors, walls (a doorway on the south front), windows mixed in, a tiled gable roof.
        # Only pieces that appear in the Shogun galleries: Window_Wall_A_A_A, for one, fails upload validation.
        door = rng.randrange(w) if door is None else door
        style = rng.choice(STYLES) if style is None else style
        windows, wall_set = style[0], rng.choice(style[1])
        for k in range(storeys):
            lz = k * STOREY
            for i in range(w):
                for j in range(2):
                    self.put('Floors/BP_ClayTile_Floor_A_A', (i + 0.5) * TILE, j * TILE, lz, 0)
                front = 'Doorways/BP_ClayTile_Doorway_A_A' if (k == 0 and i == door) else \
                    rng.choice([wall_set, rng.choice(windows)])
                self.south(front, i, 0, lz)
                self.north(rng.choice([wall_set, wall_set, rng.choice(windows)]), i, 1, lz)
            for j in range(2):
                self.west(rng.choice([wall_set, rng.choice(windows)]), 0, j, lz)
                self.east(rng.choice([wall_set, rng.choice(windows)]), w - 1, j, lz)
        self.gable_roof(w, storeys * STOREY)

    def plinth(self, w, ground):
        # A dressed-stone skirt around the 2-tile-deep footprint, its top flush with the floor and reaching
        # 40 cm into the ground, so a house on falling ground stands on stone instead of floating over grass.
        # Stone_Railing_Str_B_A (a Shogun gallery piece: the BSG Foundation pieces fail upload validation)
        # is a 514 x 90 x 141 cm stone wall, pivot at its base centre; it is stretched to the drop.
        wall = 'Railings/BP_ClayTile_Stone_Railing_Str_B_A'
        edges = [((i + 0.5) * TILE, 0, 0) for i in range(w)] + [((i + 0.5) * TILE, 2 * TILE, 0) for i in range(w)] + \
                [(0, (j + 0.5) * TILE, 90) for j in range(2)] + [(w * TILE, (j + 0.5) * TILE, 90) for j in range(2)]
        for lx, ly, lyaw in edges:
            g = ground(self.x + lx * self.c - ly * self.s, self.y + lx * self.s + ly * self.c)
            h = self.z - g + 40 if g is not None else 0
            if h > 60:
                self.put(wall, lx, ly, -h, lyaw, scale=(1.0, 1.0, h / 141.0))

    def dress(self, w, rng):
        # Street life on the south front: a hanging lamp by the door, goods and plants along the wall.
        front = -140.0
        for i in range(w):
            r = rng.random()
            x = (i + 0.2 + 0.6 * rng.random()) * TILE
            if r < 0.35:
                self.prop(rng.choice(GOODS), x, front, rng.uniform(-20, 20))
            elif r < 0.6:
                self.prop(rng.choice(PLANTS), x, front + 40, rng.uniform(0, 360))
        self.prop(LAMP, (rng.randrange(w) + 0.5) * TILE, -60, 0, z=STOREY - 40)

    def prop(self, path, lx, ly, lyaw, z=0.0):
        name = path.split('/')[-1]
        c = unreal.load_object(None, path + '.' + name + '_C')
        if c is None:
            return None
        wx = self.x + lx * self.c - ly * self.s
        wy = self.y + lx * self.s + ly * self.c
        a = ES.spawn_actor_from_class(c, unreal.Vector(wx, wy, self.z + z), unreal.Rotator(0, 0, self.yaw + lyaw))
        a.set_folder_path(self.folder)
        return a


# House styles: (window walls, plain walls). Timber houses mix slatted windows into plank walls; plastered
# houses (white or grey lime plaster over a stone base) give the streets lighter fronts between them.
_TIMBER_WINDOWS = ['Walls/BP_ClayTile_Window_Wall_A_B_A', 'Walls/BP_ClayTile_Window_Wall_A_D_A',
                   'Walls/BP_ClayTile_Window_Wall_C_A_B']
STYLES = [(_TIMBER_WINDOWS, ['Walls/BP_ClayTile_Wall_A_A_A', 'Walls/BP_ClayTile_Wall_A_B_A', 'Walls/BP_ClayTile_Wall_C_A_A']),
          (_TIMBER_WINDOWS + ['Walls/BP_ClayTile_Ext_Window_Wall_A_A'], ['Walls/BP_ClayTile_Ext_Wall_A_A']),
          (_TIMBER_WINDOWS, ['Walls/BP_ClayTile_Wall_A_A_B'])]

_P = '/Game/Environments/'
GOODS = [_P + 'Asteria/Props/Village/Village_LargeBaskets_A/Blueprints/BP_Village_LargeBaskets_' + s for s in 'AB'] + \
        [_P + 'Asteria/Props/Village/Village_Baskets_A/Blueprints/BP_Village_Baskets_' + s for s in 'AC'] + \
        [_P +'Asteria/Props/Dojo/Dojo_Jars_A/Blueprints/BP_Dojo_Jars_H_3Stacl',
         _P + 'Asteria/Props/Dojo/Dojo_Jars_A/Blueprints/BP_Dojo_Jars_J',
         '/Hermes/Props/ClayTile/ClayTile_Tub_A/Blueprints/BP_ClayTile_TubClosed_A',
         '/Hermes/Props/ClayTile/ClayTile_Tub_A/Blueprints/BP_ClayTile_TubOpen_A',
         _P + 'Asteria/Props/Dojo/Dojo_BambooStand_A/Blueprints/Asteria_Dojo_BambooStand_C']
PLANTS = ['/Shogun_Assets/SetupAssets/Blueprints/FNEC_Hermes_Deco_EasternPottedPlant_A_' + s for s in 'BCD'] + \
         ['/Shogun_Assets/SetupAssets/Blueprints/FNEC_Hermes_Deco_BonsaiPlant_A_' + s for s in 'CD']
LAMP = '/Hermes/Props/LightSource/LightSource_EasternHangingLamp_A/Blueprints/BP_LightSource_EasternHangingLamp_A_A'
STANDING_LAMP = '/Hermes/Props/LightSource/LightSource_EasternStandingLamp_A/Blueprints/BP_LightSource_EasternStandingLamp_A_A'
STALL = [_P + 'Asteria/Props/Commerce/Commerce_LobbyStall_A/Blueprints/BP_Commerce_LobbyStall_A_A',
         _P + 'Asteria/Props/Commerce/Commerce_LobbyStall_A/Blueprints/BP_Commerce_LobbyStall_B_A']
BANNER = '/Hermes/Props/CozyTea/CozyTea_Banner_A/Blueprints/BP_CozyTea_Banner_A_J'
