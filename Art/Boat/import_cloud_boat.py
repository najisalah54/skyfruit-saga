# Brings the Cloud Skiff into UEFN (run from the editor's Python, after make_cloud_boat.py wrote the OBJs):
#   - imports SM_CloudBoat and SM_CloudBoat_Clouds,
#   - builds two materials and one instance per material slot,
#   - gives the boat walkable collision and the clouds none.
# The secondary animation lives in the materials, so it costs no Verse and no bones:
#   M_CloudBoat        flat colour, optional deck plank lines, and two vertex motions driven by the UVs:
#                      Flutter (sail, pennant) pushes along the ship, Flap (fins, tail) lifts the tips.
#   M_CloudBoat_Cloud  unlit like the cloud sea; every puff swells and sinks on its own phase.
# Safe to re-run: assets are rebuilt in place.
import math
import unreal

ROOT = '/1290b18a-7c1a-442e-81bc-0e5576af0c91/Boat'
SRC = 'C:/Users/najis/frot/repo/Art/Boat/'
MEL = unreal.MaterialEditingLibrary
LIB = unreal.EditorAssetLibrary
TOOLS = unreal.AssetToolsHelpers.get_asset_tools()

# slot: (colour, extra scalar parameters). Keep in step with preview_template.html.
SLOTS = {
    'Hull':       ('b9793f', {}),
    'Paint':      ('2f3f8f', {}),
    'Trim':       ('f1dfb4', {}),
    'Deck':       ('dcae6c', {'Planks': 1.0}),
    'Sail':       ('fff4dc', {'FlutterAmp': 16.0}),
    'SailAccent': ('ff8a3c', {'FlutterAmp': 16.0}),
    'SailEmblem': ('ffc21f', {'FlutterAmp': 16.0}),
    'FinCanvas':  ('ff9d4a', {'FlapAmp': 70.0}),
    'FinWood':    ('8a5530', {'FlapAmp': 70.0}),
    'Glow':       ('ffd24a', {'Glow': 4.0}),
    'Fruit':      ('ff5a6e', {}),
}


def colour(hex6):
    def lin(c):
        c = int(c, 16) / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return unreal.LinearColor(lin(hex6[0:2]), lin(hex6[2:4]), lin(hex6[4:6]), 1.0)


def import_file(path, dest, name):
    task = unreal.AssetImportTask()
    task.set_editor_property('filename', path)
    task.set_editor_property('destination_path', dest)
    task.set_editor_property('destination_name', name)
    task.set_editor_property('automated', True)
    task.set_editor_property('replace_existing', True)
    task.set_editor_property('save', True)
    TOOLS.import_asset_tasks([task])
    return LIB.load_asset(dest + '/' + name)


class Graph:
    def __init__(self, m):
        self.m = m
        self.x = -3200

    def node(self, cls, **props):
        e = MEL.create_material_expression(self.m, cls, self.x, 0)
        self.x += 160
        for k, v in props.items():
            e.set_editor_property(k, v)
        return e

    def scalar(self, name, value):
        return self.node(unreal.MaterialExpressionScalarParameter, parameter_name=name, default_value=value)

    def vector(self, name, value):
        return self.node(unreal.MaterialExpressionVectorParameter, parameter_name=name, default_value=value)

    def const(self, v):
        return self.node(unreal.MaterialExpressionConstant, r=v)

    def bin(self, cls, a, b):
        e = self.node(cls)
        MEL.connect_material_expressions(a, '', e, 'A')
        MEL.connect_material_expressions(b, '', e, 'B')
        return e

    def mul(self, a, b): return self.bin(unreal.MaterialExpressionMultiply, a, b)
    def add(self, a, b): return self.bin(unreal.MaterialExpressionAdd, a, b)
    def sub(self, a, b): return self.bin(unreal.MaterialExpressionSubtract, a, b)

    def one(self, cls, src, **props):
        e = self.node(cls, **props)
        MEL.connect_material_expressions(src, '', e, '')
        return e

    def mask(self, a, r=False, g=False, b=False):
        return self.one(unreal.MaterialExpressionComponentMask, a, r=r, g=g, b=b, a=False)

    def sin(self, a):
        # Period 2*pi: the input is in radians.
        return self.one(unreal.MaterialExpressionSine, a, period=2 * math.pi)

    def power(self, a, exponent):
        e = self.node(unreal.MaterialExpressionPower, const_exponent=exponent)
        MEL.connect_material_expressions(a, '', e, 'Base')
        return e

    def lerp(self, a, b, t):
        e = self.node(unreal.MaterialExpressionLinearInterpolate)
        MEL.connect_material_expressions(a, '', e, 'A')
        MEL.connect_material_expressions(b, '', e, 'B')
        MEL.connect_material_expressions(t, '', e, 'Alpha')
        return e

    def out(self, e, prop):
        MEL.connect_material_property(e, '', prop)

    def save(self):
        MEL.layout_material_expressions(self.m)
        MEL.recompile_material(self.m)
        LIB.save_loaded_asset(self.m)


def new_material(name, shading):
    path = ROOT + '/Materials/' + name
    if LIB.does_asset_exist(path):
        m = LIB.load_asset(path)
        MEL.delete_all_material_expressions(m)
    else:
        m = TOOLS.create_asset(name, ROOT + '/Materials', unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('blend_mode', unreal.BlendMode.BLEND_OPAQUE)
    m.set_editor_property('shading_model', shading)
    m.set_editor_property('two_sided', True)
    return m


def build_boat_material():
    g = Graph(new_material('M_CloudBoat', unreal.MaterialShadingModel.MSM_DEFAULT_LIT))
    uv = g.node(unreal.MaterialExpressionTextureCoordinate)
    u, v = g.mask(uv, r=True), g.mask(uv, g=True)
    t = g.node(unreal.MaterialExpressionTime)
    col = g.vector('Color', colour('b9793f'))

    # Deck plank seams: a dark line wherever V * PlankScale crosses a half.
    fr = g.one(unreal.MaterialExpressionFrac, g.mul(v, g.scalar('PlankScale', 2.5)))
    dist = g.one(unreal.MaterialExpressionAbs, g.sub(fr, g.const(0.5)))
    line = g.one(unreal.MaterialExpressionSaturate, g.mul(dist, g.const(14.0)))
    seam = g.lerp(g.const(0.72), g.const(1.0), line)
    shade = g.lerp(g.const(1.0), seam, g.scalar('Planks', 0.0))
    base = g.mul(col, shade)
    g.out(base, unreal.MaterialProperty.MP_BASE_COLOR)
    g.out(g.mul(base, g.scalar('Glow', 0.0)), unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    g.out(g.scalar('Roughness', 0.85), unreal.MaterialProperty.MP_ROUGHNESS)

    # Flutter: a wave running down the sail, zero at the yard (V 0) and the boom (V 1).
    wave = g.sub(g.sub(g.mul(t, g.scalar('FlutterSpeed', 3.2)), g.mul(v, g.const(6.0))), g.mul(u, g.const(3.0)))
    hold = g.sin(g.mul(v, g.const(math.pi)))
    flutter = g.mul(g.mul(g.scalar('FlutterAmp', 0.0), hold), g.sin(wave))
    # Flap: the tip (U 1) swings up and down, the hinge (U 0) stays put, the tip trails a little.
    beat = g.sin(g.sub(g.mul(t, g.scalar('FlapSpeed', 2.4)), g.mul(u, g.const(1.3))))
    flap = g.mul(g.mul(g.scalar('FlapAmp', 0.0), g.power(u, 1.5)), beat)
    # Local (X = along the ship, Z = up) to world, so the motion turns with the boat.
    xy = g.bin(unreal.MaterialExpressionAppendVector, flutter, g.const(0.0))
    local = g.bin(unreal.MaterialExpressionAppendVector, xy, flap)
    world = g.one(unreal.MaterialExpressionTransform, local,
                  transform_source_type=unreal.MaterialVectorCoordTransformSource.TRANSFORMSOURCE_LOCAL,
                  transform_type=unreal.MaterialVectorCoordTransform.TRANSFORM_WORLD)
    g.out(world, unreal.MaterialProperty.MP_WORLD_POSITION_OFFSET)
    g.save()
    return g.m


def build_cloud_material():
    g = Graph(new_material('M_CloudBoat_Cloud', unreal.MaterialShadingModel.MSM_UNLIT))
    uv = g.node(unreal.MaterialExpressionTextureCoordinate)
    phase = g.mul(g.mask(uv, r=True), g.const(2 * math.pi))
    t = g.node(unreal.MaterialExpressionTime)
    n = g.node(unreal.MaterialExpressionVertexNormalWS)
    # Same palette as the cloud sea: white tops, blue-grey bellies.
    up = g.one(unreal.MaterialExpressionSaturate, g.add(g.mul(g.mask(n, b=True), g.const(1.0)), g.const(0.55)))
    col = g.lerp(g.vector('ShadowColor', unreal.LinearColor(0.42, 0.52, 0.72, 1)),
                 g.vector('TopColor', unreal.LinearColor(1.0, 0.98, 0.95, 1)), up)
    g.out(g.mul(col, g.scalar('Brightness', 1.0)), unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    # Each puff swells along its normals and bobs, on its own phase (U).
    speed = g.mul(t, g.scalar('PuffSpeed', 1.7))
    swell = g.mul(g.sin(g.add(speed, phase)), g.scalar('PuffAmp', 13.0))
    bob = g.mul(g.sin(g.add(g.mul(speed, g.const(0.65)), g.mul(phase, g.const(1.7)))), g.scalar('BobAmp', 9.0))
    lift = g.bin(unreal.MaterialExpressionAppendVector,
                 g.bin(unreal.MaterialExpressionAppendVector, g.const(0.0), g.const(0.0)), bob)
    g.out(g.add(g.mul(n, swell), lift), unreal.MaterialProperty.MP_WORLD_POSITION_OFFSET)
    g.save()
    return g.m


def instance(name, parent, hex6, scalars):
    path = ROOT + '/Materials/' + name
    if LIB.does_asset_exist(path):
        mi = LIB.load_asset(path)
    else:
        mi = TOOLS.create_asset(name, ROOT + '/Materials', unreal.MaterialInstanceConstant,
                                unreal.MaterialInstanceConstantFactoryNew())
    MEL.set_material_instance_parent(mi, parent)
    MEL.set_material_instance_vector_parameter_value(mi, 'Color', colour(hex6))
    for k, v in scalars.items():
        MEL.set_material_instance_scalar_parameter_value(mi, k, v)
    MEL.update_material_instance(mi)
    LIB.save_loaded_asset(mi)
    return mi


def set_collision(mesh, walkable):
    body = mesh.get_editor_property('body_setup')
    if walkable:
        # Players walk on the real deck, not on a rough hull-shaped box.
        body.set_editor_property('collision_trace_flag', unreal.CollisionTraceFlag.CTF_USE_COMPLEX_AS_SIMPLE)
    else:
        unreal.get_editor_subsystem(unreal.StaticMeshEditorSubsystem).remove_collisions(mesh)
        body.set_editor_property('collision_trace_flag', unreal.CollisionTraceFlag.CTF_USE_SIMPLE_AS_COMPLEX)


parent = build_boat_material()
cloud_mat = build_cloud_material()
instances = {slot: instance('MI_CloudBoat_' + slot, parent, hex6, scalars) for slot, (hex6, scalars) in SLOTS.items()}

boat = import_file(SRC + 'SM_CloudBoat.obj', ROOT + '/Meshes', 'SM_CloudBoat')
order = list(SLOTS)
for i, sm in enumerate(boat.get_editor_property('static_materials')):
    slot = str(sm.get_editor_property('material_slot_name'))
    # The importer names slots after the OBJ's usemtl groups; fall back on their order.
    boat.set_material(i, instances.get(slot, instances[order[min(i, len(order) - 1)]]))
    print('slot', i, slot)
set_collision(boat, True)
LIB.save_loaded_asset(boat)

clouds = import_file(SRC + 'SM_CloudBoat_Clouds.obj', ROOT + '/Meshes', 'SM_CloudBoat_Clouds')
clouds.set_material(0, cloud_mat)
set_collision(clouds, False)
LIB.save_loaded_asset(clouds)
print('cloud boat assets done')
