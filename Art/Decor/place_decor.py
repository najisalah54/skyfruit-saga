# Hangs the Skyfruit Saga decor in Harbour Town (run from the UEFN editor's Python after import_decor.py and
# with the town standing): banners and posters on the house fronts, festival bunting across the lanes,
# crates by the doors and a few character cut-outs along the streets. Safe to run again: it clears its own
# folder first. Landmark pieces (shop signs, the plaza medallion, the harbour mural, Rust's banners) go where
# the story puts them, with put_decor(); see LANDMARKS at the bottom.
#   exec(open('C:/Users/najis/frot/repo/Art/Decor/place_decor.py', encoding='utf-8-sig').read()); main_decor()
import math
import random
import unreal

exec(open('C:/Users/najis/frot/repo/Art/Town/paint_town.py', encoding='utf-8-sig').read())

DECOR_ROOT = '/1290b18a-7c1a-442e-81bc-0e5576af0c91/Decor'
DECOR = 'Cloudhaven/Decor'
_LIB = unreal.EditorAssetLibrary

TOWN_BANNERS = ['Banner_Logo', 'Banner_Sky', 'Banner_Kitsu', 'Banner_Skysailor']
TOWN_POSTERS = ['Poster_Welcome', 'Poster_Charms', 'Poster_Tree', 'Poster_Dojo', 'Poster_Wanted']
TOWN_STANDEES = ['Char_Kitsu', 'Char_Skysailor', 'Char_ElderHaru']


def put_decor(mesh, picture, x, y, z=None, yaw=0.0, scale=1.0, folder='Town', lift=0.0):
    """One decor piece: mesh 'Banner' with picture 'Banner_Logo', and so on. Upright pieces face world +X at
    yaw 0. z=None stands it on the landscape (plus lift)."""
    if z is None:
        z = (ground(x, y) or 0.0) + lift
    sm = _LIB.load_asset(DECOR_ROOT + '/Meshes/SM_Decor_' + mesh)
    mat = _LIB.load_asset(DECOR_ROOT + '/Materials/M_Decor_' + picture)
    a = ES.spawn_actor_from_object(sm, unreal.Vector(x, y, z), unreal.Rotator(0, 0, yaw))
    a.static_mesh_component.set_material(0, mat)
    if scale != 1.0:
        s = scale if isinstance(scale, tuple) else (scale, scale, scale)
        a.set_actor_scale3d(unreal.Vector(*s))
    a.set_folder_path(DECOR + '/' + folder)
    a.set_actor_label('%s_%s' % (mesh, picture))
    return a


def clear_decor(folder='Town'):
    for a in ES.get_all_level_actors():
        if str(a.get_folder_path()) == DECOR + '/' + folder:
            ES.destroy_actor(a)


def _off(x, y, yaw, dx, dy):
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return x + dx * c - dy * s, y + dx * s + dy * c


def put_sign_post(sign, x, y, yaw=0.0, folder='Town'):
    """A wooden post with an arm and a shop sign ('Sign_FruitMarket', ...) hanging under it. The sign faces yaw."""
    z = ground(x, y) or 0.0
    put_decor('SignPost', 'Wood', x, y, z, yaw, folder=folder)
    sx, sy = _off(x, y, yaw, 0, 95)
    put_decor('Sign', sign, sx, sy, z + 322, yaw, 0.5, folder)


def put_banner_pole(banner, x, y, yaw=0.0, folder='Town'):
    z = ground(x, y) or 0.0
    put_decor('BannerPole', 'Wood', x, y, z, yaw, folder=folder)
    bx, by = _off(x, y, yaw, 10, 0)
    put_decor('Banner', banner, bx, by, z + 500, yaw, 0.9, folder)


def put_notice_board(x, y, yaw=0.0, posters=('Poster_Wanted', 'Poster_Charms'), sign='Sign_BountyBoard', folder='Town'):
    z = ground(x, y) or 0.0
    put_decor('NoticeBoard', 'Wood', x, y, z, yaw, folder=folder)
    for i, p in enumerate(posters[:3]):
        px, py = _off(x, y, yaw, 9, (i - (len(posters[:3]) - 1) / 2.0) * 110)
        put_decor('Poster', p, px, py, z + 160, yaw + (4 if i % 2 else -3), 0.95, folder)
    if sign:
        sx, sy = _off(x, y, yaw, 10, 0)
        put_decor('Sign', sign, sx, sy, z + 345, yaw, 0.5, folder)


def put_stall(x, y, yaw=0.0, fruit=7, crates=True, folder='Town', seed=1):
    """A market stall: wooden frame, striped awning with our emblem, Skyfruit on the counter, crates beside it.
    The counter faces yaw."""
    rng = random.Random(seed)
    z = ground(x, y) or 0.0
    put_decor('StallFrame', 'Wood', x, y, z, yaw, folder=folder)
    put_decor('StallAwning', 'Awning', x, y, z, yaw, folder=folder)
    for i in range(fruit):
        fx, fy = _off(x, y, yaw, 30 + (i % 2) * 46, -120 + i * 40)
        put_decor('Fruit', 'Fruit', fx, fy, z + 104, rng.uniform(0, 360), 0.9, folder)
    if crates:
        cx, cy = _off(x, y, yaw, 150, 215)
        put_decor('Crate', 'Crate', cx, cy, z, yaw + rng.uniform(-15, 15), folder=folder)
        put_decor('Crate', 'Crate', cx, cy, z + 100, yaw + rng.uniform(-25, 25), 0.8, folder)


def put_lantern_line(x0, y0, x1, y1, z, count=3, folder='Town'):
    """Paper lanterns on a string of small flags between two points, at height z (world)."""
    length = math.hypot(x1 - x0, y1 - y0)
    yaw = math.degrees(math.atan2(y1 - y0, x1 - x0)) + 90
    put_decor('Bunting', 'Bunting', (x0 + x1) / 2, (y0 + y1) / 2, z + 20, yaw, (1.0, length / 1600.0, 0.2), folder)
    for i in range(count):
        t = (i + 1.0) / (count + 1)
        put_decor('Lantern', 'Lantern', x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, z + 4 - 16 * math.sin(math.pi * t) * 0, 0, 1.1, folder)


def main_decor(seed=7, every=1):
    clear_decor('Town')
    rng = random.Random(seed)
    back = main(build=False)
    fronts = list(FRONT)
    n = 0
    for k, (x_back, y0, width) in enumerate(back):
        if k % every:
            continue
        x_front = x_back - DEPTH          # this house's street wall; the street is on its -X side
        yc = y0 - width / 2
        z = ground(x_front - 150, yc)
        if z is None:
            continue
        # A banner under the eaves, off-centre so it clears the door.
        side = rng.choice([-1, 1])
        put_decor('Banner', rng.choice(TOWN_BANNERS), x_front - 14, yc + side * width * 0.3, z + 360, 180, 0.7)
        # A poster at eye height on the other half of the wall (two houses in three).
        if rng.random() < 0.66:
            put_decor('Poster', rng.choice(TOWN_POSTERS), x_front - 8, yc - side * width * 0.28, z + 170, 180, 1.1)
        # Crates by the wall (one house in two): one or two, the second stacked and turned a little.
        if rng.random() < 0.5:
            cy = yc + side * (width * 0.5 - 90)
            put_decor('Crate', 'Crate', x_front - 80, cy, z, rng.uniform(-12, 12))
            if rng.random() < 0.5:
                put_decor('Crate', 'Crate', x_front - 85, cy + rng.uniform(-10, 10), z + 100, rng.uniform(-25, 25), 0.8)
        # Bunting across the street to the house opposite, when there is one.
        for (x_edge, y2, w2) in fronts:
            if abs(x_edge - (x_front - STREET)) < 50 and y2 - w2 < yc < y2:
                put_decor('Bunting', 'Bunting', x_front - STREET / 2, yc, z + 430, 90, (1.0, STREET / 1600.0, 0.6))
                # and a line of paper lanterns a little further along, on every second such house
                if k % 2 == 0:
                    put_lantern_line(x_front, yc + width * 0.35, x_front - STREET, yc + width * 0.35, z + 440)
                break
        # Now and then a painted cut-out of one of ours at the street side.
        # One house in six gets a market stall in front instead (counter toward the street).
        if rng.random() < 0.17:
            put_stall(x_front - 130, yc - side * width * 0.2, 180, seed=k)
        elif rng.random() < 0.2:
            put_decor('Standee', rng.choice(TOWN_STANDEES), x_front - 120, yc + side * (width * 0.5 + 120), z, 180 + rng.uniform(-20, 20), 0.9)
        n += 1
    print('town decor: %d houses dressed' % n)


# LANDMARKS: pieces with a fixed place in the story. Positions depend on the island as built, so they are
# placed by hand (or by the island scripts) with put_decor, for example:
#   put_decor('Medallion', 'Medallion', x, y, folder='Landmarks', lift=3)                 # Market Square, under the Skyfruit tree
#   put_decor('Mural', 'Mural', x, y, yaw=..., scale=2.0, folder='Landmarks')             # Sky Harbour, facing the piers (16 x 8 m)
#   put_sign_post('Sign_FruitMarket', x, y, yaw, folder='Landmarks')                      # also Dojo, StarShrine, TeaHouse, SkyHarbour
#   put_notice_board(x, y, yaw, folder='Landmarks')                                       # the Bounty Board at the Dojo stairs
#   put_stall(x, y, yaw, folder='Landmarks')                                              # Auntie Momo's Fruit Market
#   put_banner_pole('Banner_Rust', x, y, yaw, folder='Landmarks')                         # free-standing banners
#   put_decor('Standee', 'Char_Kitsu', x, y, yaw=..., folder='Landmarks')                 # Fox Gate
#   put_decor('Charm', 'KitsuCharm', x, y, z, yaw, folder='Landmarks')                    # the seven fox charms (side quest S1)
#   put_decor('Banner', 'Banner_Rust', x, y, z, yaw, folder='Landmarks')                  # Rust's crew: fields, lighthouse, dry dock, Rustworks
#   put_decor('Banner', 'Banner_Eclipse', x, y, z, yaw, folder='Landmarks')               # Eclipse Dry Dock
#   put_decor('Poster', 'Poster_Eclipse', x, y, z, yaw, folder='Landmarks')               # nailed over town posters
#   put_decor('Standee', 'Char_CaptainRust', x, y, yaw=..., folder='Landmarks')           # the Rattlewing; Char_CommanderVell for the epilogue
