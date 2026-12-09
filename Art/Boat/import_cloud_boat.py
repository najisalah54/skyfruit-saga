# Brings the cloud boat fleet into UEFN (run from the editor's Python, after make_cloud_boat.py and
# make_wood_texture.py wrote their files). For every style in boat_styles.json it
#   - imports SM_CloudBoat_<Style> and SM_CloudBoat_<Style>_Clouds,
#   - makes one material instance per slot in the style's colours, and a cloud instance,
#   - gives the boat walkable collision and the clouds none.
# Pass names in ONLY (e.g. ONLY = ['Corsair']) before running to import just those.
# The secondary animation lives in the materials, so it costs no Verse and no bones:
#   M_CloudBoat        colour times a wood-plank texture (Grain), and vertex motions driven by the UVs:
#                      FlutterAmp (square sails) pushes along the ship, FlutterSide (lateen sails, flags)
#                      pushes sideways, FlapAmp (fins, tail) lifts the tips.
#   M_CloudBoat_Cloud  unlit like the cloud sea; every puff swells and sinks on its own phase.
#   M_CloudBoat_Trail  translucent puff for the fading trail; cloud_ferry.verse sets Fade and the colours.
# Safe to re-run: assets are rebuilt in place.
import json
import math
import unreal

ROOT = '/1290b18a-7c1a-442e-81bc-0e5576af0c91/Boat'
SRC = 'C:/Users/najis/frot/repo/Art/Boat/'
MEL = unreal.MaterialEditingLibrary
LIB = unreal.EditorAssetLibrary
TOOLS = unreal.AssetToolsHelpers.get_asset_tools()

STYLES = json.load(open(SRC + 'boat_styles.json'))
ONLY = globals().get('ONLY') or list(STYLES)
WOODEN = ('Hull', 'Paint', 'Trim', 'Deck', 'FinWood')


def slot_scalars(slot, style):
    """The material parameters that differ per slot. Keep in step with preview_template.html."""
    out = {}
    if slot in WOODEN:
        out['Grain'] = 1.0
    if slot.startswith('Sail'):
        out['FlutterSide' if style['flutter'] == 'side' else 'FlutterAmp'] = 16.0
    if slot == 'Flag':
        out['FlutterSide'] = 16.0
    if slot.startswith('Fin'):
        out['FlapAmp'] = 70.0
    if slot == 'Glow':
        out['Glow'] = 6.0
    if slot == 'Metal':
        out['Metallic'] = 0.6
    return out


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

    # Wood: the plank texture (4 m long tiles, one plank per 25 cm of V) darkens the flat colour.
    tile = g.node(unreal.MaterialExpressionAppendVector)
    MEL.connect_material_expressions(g.mul(u, g.scalar('GrainLength', 0.25)), '', tile, 'A')
    MEL.connect_material_expressions(v, '', tile, 'B')
    tex = g.node(unreal.MaterialExpressionTextureSample, texture=WOOD,
                 sampler_type=unreal.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR)
    MEL.connect_material_expressions(tile, '', tex, 'UVs')
    grain = g.mul(g.mask(tex, r=True), g.const(1.25))
    base = g.mul(col, g.lerp(g.const(1.0), grain, g.scalar('Grain', 0.0)))
    g.out(base, unreal.MaterialProperty.MP_BASE_COLOR)
    g.out(g.mul(base, g.scalar('Glow', 0.0)), unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    g.out(g.scalar('Roughness', 0.82), unreal.MaterialProperty.MP_ROUGHNESS)
    g.out(g.scalar('Metallic', 0.0), unreal.MaterialProperty.MP_METALLIC)

    # Flutter: a wave running down the sail, zero at the yard (V 0) and the boom (V 1).
    wave = g.sub(g.sub(g.mul(t, g.scalar('FlutterSpeed', 3.2)), g.mul(v, g.const(6.0))), g.mul(u, g.const(3.0)))
    hold = g.sin(g.mul(v, g.const(math.pi)))
    ripple = g.mul(hold, g.sin(wave))
    flutter = g.mul(g.scalar('FlutterAmp', 0.0), ripple)
    sideways = g.mul(g.scalar('FlutterSide', 0.0), ripple)
    # Flap: the tip (U 1) swings up and down, the hinge (U 0) stays put, the tip trails a little.
    beat = g.sin(g.sub(g.mul(t, g.scalar('FlapSpeed', 2.4)), g.mul(u, g.const(1.3))))
    flap = g.mul(g.mul(g.scalar('FlapAmp', 0.0), g.power(u, 1.5)), beat)
    # Local (X = along the ship, Y = sideways, Z = up) to world, so the motion turns with the boat.
    xy = g.bin(unreal.MaterialExpressionAppendVector, flutter, sideways)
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
    col = g.lerp(g.vector('ShadowColor', colour('99aee0')),
                 g.vector('TopColor', colour('fffcf5')), up)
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


def build_trail_material():
    # The trail puffs fade out, so this one is translucent: soft at the rim, and Fade (set from Verse) takes it to nothing.
    m = new_material('M_CloudBoat_Trail', unreal.MaterialShadingModel.MSM_UNLIT)
    m.set_editor_property('blend_mode', unreal.BlendMode.BLEND_TRANSLUCENT)
    m.set_editor_property('two_sided', False)
    g = Graph(m)
    n = g.node(unreal.MaterialExpressionVertexNormalWS)
    up = g.one(unreal.MaterialExpressionSaturate, g.add(g.mask(n, b=True), g.const(0.55)))
    col = g.lerp(g.vector('ShadowColor', colour('99aee0')), g.vector('TopColor', colour('fffcf5')), up)
    g.out(col, unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    fres = g.node(unreal.MaterialExpressionFresnel, exponent=1.5, base_reflect_fraction=0.0)
    core = g.one(unreal.MaterialExpressionSaturate, g.mul(g.power(g.one(unreal.MaterialExpressionOneMinus, fres), 0.7), g.const(1.6)))    # solid body, soft only at the very rim
    g.out(g.mul(g.mul(core, g.scalar('Fade', 1.0)), g.scalar('Density', 1.0)), unreal.MaterialProperty.MP_OPACITY)
    g.save()
    return g.m


def instance(name, parent, vectors, scalars):
    path = ROOT + '/Materials/' + name
    if LIB.does_asset_exist(path):
        mi = LIB.load_asset(path)
    else:
        mi = TOOLS.create_asset(name, ROOT + '/Materials', unreal.MaterialInstanceConstant,
                                unreal.MaterialInstanceConstantFactoryNew())
    MEL.set_material_instance_parent(mi, parent)
    for k, v in vectors.items():
        MEL.set_material_instance_vector_parameter_value(mi, k, colour(v))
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


WOOD = import_file(SRC + 'T_BoatWood.png', ROOT + '/Textures', 'T_BoatWood')
WOOD.set_editor_property('srgb', False)
LIB.save_loaded_asset(WOOD)
parent = build_boat_material()
cloud_parent = build_cloud_material()
trail_mat = build_trail_material()
puff = import_file(SRC + 'SM_CloudBoat_Puff.obj', ROOT + '/Meshes', 'SM_CloudBoat_Puff')
puff.set_material(0, trail_mat)
set_collision(puff, False)
LIB.save_loaded_asset(puff)

for name in ONLY:
    style = STYLES[name]
    slots = list(style['palette'])
    instances = {slot: instance('MI_CloudBoat_%s_%s' % (name, slot), parent, {'Color': hex6}, slot_scalars(slot, style))
                 for slot, hex6 in style['palette'].items()}
    boat = import_file(SRC + 'SM_CloudBoat_%s.obj' % name, ROOT + '/Meshes', 'SM_CloudBoat_' + name)
    for i, sm in enumerate(boat.get_editor_property('static_materials')):
        slot = str(sm.get_editor_property('material_slot_name'))
        # The importer names slots after the OBJ's usemtl groups; report any it does not know.
        if slot in instances:
            boat.set_material(i, instances[slot])
        else:
            print('unknown slot', name, i, slot)
    set_collision(boat, True)
    LIB.save_loaded_asset(boat)

    cloud_mat = instance('MI_CloudBoat_%s_Cloud' % name, cloud_parent,
                         {'TopColor': style['cloud']['top'], 'ShadowColor': style['cloud']['shadow']}, {})
    clouds = import_file(SRC + 'SM_CloudBoat_%s_Clouds.obj' % name, ROOT + '/Meshes', 'SM_CloudBoat_%s_Clouds' % name)
    clouds.set_material(0, cloud_mat)
    set_collision(clouds, False)
    LIB.save_loaded_asset(clouds)
    print('imported', name)
print('cloud boat assets done')
