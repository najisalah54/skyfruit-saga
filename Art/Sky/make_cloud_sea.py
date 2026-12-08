# Builds the cloud sea inside UEFN (run from the editor's Python).
# The sea is a stack of flat layers ("shells") of one masked, unlit material. Each layer reads its own
# height from WorldPosition, so higher layers keep only the thick middles of the puffs: from a distance
# the stack reads as soft, round cloud tops. The noise drifts slowly with Time.
import unreal

ROOT = '/1290b18a-7c1a-442e-81bc-0e5576af0c91/Sky'
MEL = unreal.MaterialEditingLibrary
LIB = unreal.EditorAssetLibrary
TOOLS = unreal.AssetToolsHelpers.get_asset_tools()
NOISE_PNG = 'C:/Users/najis/frot/repo/Art/Terrain/T_CloudNoise.png'
PLANE_OBJ = 'C:/Users/najis/frot/repo/Art/Sky/SM_CloudLayer.obj'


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


def write_plane(path, half):
    # One quad, half metres from the centre; UVs are unused (the material maps by world position).
    h = half * 100.0
    with open(path, 'w') as f:
        f.write('v %f %f 0\nv %f %f 0\nv %f %f 0\nv %f %f 0\n' % (-h, -h, h, -h, h, h, -h, h))
        f.write('vt 0 0\nvt 1 0\nvt 1 1\nvt 0 1\nvn 0 0 1\n')
        f.write('f 1/1/1 2/2/1 3/3/1\nf 1/1/1 3/3/1 4/4/1\n')


class Graph:
    def __init__(self, m):
        self.m = m
        self.x = -2400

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

    def bin(self, cls, a, b):
        e = self.node(cls)
        MEL.connect_material_expressions(a, '', e, 'A')
        MEL.connect_material_expressions(b, '', e, 'B')
        return e

    def one(self, cls, src, **props):
        e = self.node(cls, **props)
        MEL.connect_material_expressions(src, '', e, '')
        return e

    def mask(self, a, r=False, g=False, b=False):
        return self.one(unreal.MaterialExpressionComponentMask, a, r=r, g=g, b=b, a=False)

    def const(self, v):
        return self.node(unreal.MaterialExpressionConstant, r=v)

    def lerp(self, a, b, t):
        e = self.node(unreal.MaterialExpressionLinearInterpolate)
        MEL.connect_material_expressions(a, '', e, 'A')
        MEL.connect_material_expressions(b, '', e, 'B')
        MEL.connect_material_expressions(t, '', e, 'Alpha')
        return e


def build_material(noise_tex):
    path = ROOT + '/M_CloudSea'
    if LIB.does_asset_exist(path):
        m = LIB.load_asset(path)
        MEL.delete_all_material_expressions(m)
    else:
        m = TOOLS.create_asset('M_CloudSea', ROOT, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('blend_mode', unreal.BlendMode.BLEND_MASKED)
    m.set_editor_property('shading_model', unreal.MaterialShadingModel.MSM_UNLIT)
    m.set_editor_property('two_sided', True)
    g = Graph(m)
    M = unreal.MaterialExpressionMultiply
    A = unreal.MaterialExpressionAdd
    S = unreal.MaterialExpressionSubtract
    D = unreal.MaterialExpressionDivide

    wp = g.node(unreal.MaterialExpressionWorldPosition)
    xy = g.mask(wp, r=True, g=True)
    z = g.mask(wp, b=True)
    t = g.node(unreal.MaterialExpressionTime)
    drift = g.bin(M, t, g.vector('Drift', unreal.LinearColor(60, 25, 0, 0)))  # cm per second
    drift_xy = g.mask(drift, r=True, g=True)
    moved = g.bin(A, xy, drift_xy)

    def sample(scale_name, scale, channel):
        uv = g.bin(D, moved, g.scalar(scale_name, scale))
        s = g.node(unreal.MaterialExpressionTextureSample, texture=noise_tex,
                   sampler_type=unreal.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR)
        MEL.connect_material_expressions(uv, '', s, 'UVs')
        return g.one(unreal.MaterialExpressionComponentMask, s, r=channel == 'r', g=channel == 'g', b=channel == 'b', a=False)

    big = sample('PuffSize', 600000.0, 'r')     # 6 km tile: big cloud banks
    mid = sample('DetailSize', 90000.0, 'g')    # 900 m tile
    fine = sample('FineSize', 20000.0, 'b')     # 200 m tile
    dens = g.bin(A, g.bin(M, big, g.const(0.62)), g.bin(A, g.bin(M, mid, g.const(0.28)), g.bin(M, fine, g.const(0.10))))

    # Height of this layer in the stack, 0 at the bottom layer and 1 at the top.
    layer = g.one(unreal.MaterialExpressionSaturate,
                  g.bin(D, g.bin(S, z, g.scalar('CloudBase', 4000.0)), g.scalar('CloudDepth', 6000.0)))
    cover = g.scalar('Coverage', 0.27)
    thresh = g.bin(A, cover, g.bin(M, layer, g.scalar('TopThinning', 0.22)))
    # Far away the sea closes into a solid deck, so the ocean below never shows at the horizon.
    far = g.one(unreal.MaterialExpressionSaturate,
                g.bin(D, g.node(unreal.MaterialExpressionPixelDepth), g.scalar('SolidDistance', 600000.0)))
    thresh = g.bin(S, thresh, g.bin(M, far, g.scalar('FarFill', 0.45)))
    opacity = g.bin(S, dens, thresh)
    MEL.connect_material_property(g.bin(M, opacity, g.const(8.0)), '', unreal.MaterialProperty.MP_OPACITY_MASK)

    # Colour: blue-grey in the hollows and lower layers, bright white on the tops.
    lightness = g.one(unreal.MaterialExpressionSaturate,
                      g.bin(A, g.bin(M, layer, g.const(0.7)), g.bin(M, g.bin(S, dens, thresh), g.const(2.0))))
    shadow = g.vector('ShadowColor', unreal.LinearColor(0.42, 0.52, 0.72, 1))
    lit = g.vector('TopColor', unreal.LinearColor(1.0, 0.98, 0.95, 1))
    colour = g.lerp(shadow, lit, lightness)
    MEL.connect_material_property(g.bin(M, colour, g.scalar('Brightness', 1.0)), '', unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    MEL.layout_material_expressions(m)
    MEL.recompile_material(m)
    LIB.save_loaded_asset(m)
    return m


tex = import_file(NOISE_PNG, ROOT + '/Textures', 'T_CloudNoise')
tex.set_editor_property('srgb', False)
tex.set_editor_property('compression_settings', unreal.TextureCompressionSettings.TC_DEFAULT)
LIB.save_loaded_asset(tex)
write_plane(PLANE_OBJ, 15000)
mat = build_material(tex)
mesh = import_file(PLANE_OBJ, ROOT + '/Meshes', 'SM_CloudLayer')
mesh.set_material(0, mat)
LIB.save_loaded_asset(mesh)
print('cloud sea assets done')


