# Builds the Sterinslag FX materials inside UEFN (run from the editor's Python).
# All four are unlit and additive, so they glow and never cast shadows.
# Parameters (Color, Intensity, Fade, ...) are exposed to Verse, which animates them.
import unreal

ROOT = '/1290b18a-7c1a-442e-81bc-0e5576af0c91/FX/Materials'
MEL = unreal.MaterialEditingLibrary
LIB = unreal.EditorAssetLibrary
GOLD = unreal.LinearColor(1.0, 0.75, 0.13, 1.0)


def new_material(name, blend=unreal.BlendMode.BLEND_ADDITIVE, two_sided=True):
    path = ROOT + '/' + name
    if LIB.does_asset_exist(path):
        # Rebuild in place, so meshes that use the material keep pointing at it.
        m = LIB.load_asset(path)
        MEL.delete_all_material_expressions(m)
    else:
        m = unreal.AssetToolsHelpers.get_asset_tools().create_asset(name, ROOT, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('blend_mode', blend)
    m.set_editor_property('shading_model', unreal.MaterialShadingModel.MSM_UNLIT)
    m.set_editor_property('two_sided', two_sided)
    return m


class Graph:
    def __init__(self, m):
        self.m = m
        self.x = -1600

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

    def op(self, cls, a, b=None, **props):
        e = self.node(cls, **props)
        MEL.connect_material_expressions(a, '', e, 'A' if b is not None else '')
        if b is not None:
            MEL.connect_material_expressions(b, '', e, 'B')
        return e

    def mul(self, a, b):
        return self.op(unreal.MaterialExpressionMultiply, a, b)

    def channel(self, uv, r=False, g=False):
        e = self.node(unreal.MaterialExpressionComponentMask, r=r, g=g, b=False, a=False)
        MEL.connect_material_expressions(uv, '', e, '')
        return e

    def emissive(self, color, mask):
        # Emissive = Color * Intensity * Fade * mask
        intensity = self.scalar('Intensity', 8.0)
        fade = self.scalar('Fade', 1.0)
        e = self.mul(self.mul(self.mul(color, intensity), fade), mask)
        MEL.connect_material_property(e, '', unreal.MaterialProperty.MP_EMISSIVE_COLOR)

    def save(self):
        MEL.layout_material_expressions(self.m)
        MEL.recompile_material(self.m)
        LIB.save_loaded_asset(self.m)


def inverse_fresnel(g, exponent, power):
    fres = g.node(unreal.MaterialExpressionFresnel, exponent=exponent, base_reflect_fraction=0.0)
    inv = g.node(unreal.MaterialExpressionOneMinus)
    MEL.connect_material_expressions(fres, '', inv, '')
    p = g.node(unreal.MaterialExpressionPower, const_exponent=power)
    MEL.connect_material_expressions(inv, '', p, 'Base')
    return p


# --- M_FX_Band: a soft glowing ring on SM_FX_Disc. U is the distance from the centre.
#     BandCenter / BandWidth place the ring; Fill adds a glow that is brightest in the middle.
g = Graph(new_material('M_FX_Band'))
uv = g.node(unreal.MaterialExpressionTextureCoordinate)
u = g.channel(uv, r=True)
d = g.node(unreal.MaterialExpressionAbs)
MEL.connect_material_expressions(g.op(unreal.MaterialExpressionSubtract, u, g.scalar('BandCenter', 0.85)), '', d, '')
band = g.node(unreal.MaterialExpressionOneMinus)
MEL.connect_material_expressions(g.op(unreal.MaterialExpressionDivide, d, g.scalar('BandWidth', 0.12)), '', band, '')
sat = g.node(unreal.MaterialExpressionSaturate)
MEL.connect_material_expressions(band, '', sat, '')
soft = g.node(unreal.MaterialExpressionPower, const_exponent=2.0)
MEL.connect_material_expressions(sat, '', soft, 'Base')
centre = g.node(unreal.MaterialExpressionOneMinus)
MEL.connect_material_expressions(u, '', centre, '')
centre2 = g.node(unreal.MaterialExpressionPower, const_exponent=2.0)
MEL.connect_material_expressions(centre, '', centre2, 'Base')
fill = g.mul(centre2, g.scalar('Fill', 0.0))
g.emissive(g.vector('Color', GOLD), g.op(unreal.MaterialExpressionAdd, soft, fill))
g.save()

# --- M_FX_Beam: a light pillar on SM_FX_Beam. Fades towards the top (V) and the silhouette.
g = Graph(new_material('M_FX_Beam'))
uv = g.node(unreal.MaterialExpressionTextureCoordinate)
v = g.channel(uv, g=True)
up = g.node(unreal.MaterialExpressionOneMinus)
MEL.connect_material_expressions(v, '', up, '')
upfade = g.node(unreal.MaterialExpressionPower, const_exponent=1.5)
MEL.connect_material_expressions(up, '', upfade, 'Base')
edge = inverse_fresnel(g, 2.0, 2.0)
g.emissive(g.vector('Color', GOLD), g.mul(upfade, edge))
g.save()

# --- M_FX_Orb: a soft round halo on SM_FX_Orb. Rim 0: bright in the middle, invisible
#     at the edge (flash, glow). Rim 1: only the outline glows, so a character inside
#     stays visible (aura).
g = Graph(new_material('M_FX_Orb'))
centre = inverse_fresnel(g, 1.5, 3.0)
rim = g.node(unreal.MaterialExpressionFresnel, exponent=3.0, base_reflect_fraction=0.0)
mix = g.node(unreal.MaterialExpressionLinearInterpolate)
MEL.connect_material_expressions(centre, '', mix, 'A')
MEL.connect_material_expressions(rim, '', mix, 'B')
MEL.connect_material_expressions(g.scalar('Rim', 0.0), '', mix, 'Alpha')
g.emissive(g.vector('Color', GOLD), mix)
g.save()

# --- M_FX_Star: the falling star itself. Solid and bright, with a white-hot rim.
g = Graph(new_material('M_FX_Star', blend=unreal.BlendMode.BLEND_OPAQUE, two_sided=False))
fres = g.node(unreal.MaterialExpressionFresnel, exponent=2.5, base_reflect_fraction=0.0)
white = g.node(unreal.MaterialExpressionConstant, r=1.0)
col = g.vector('Color', GOLD)
lerp = g.node(unreal.MaterialExpressionLinearInterpolate)
MEL.connect_material_expressions(col, '', lerp, 'A')
MEL.connect_material_expressions(white, '', lerp, 'B')
MEL.connect_material_expressions(fres, '', lerp, 'Alpha')
g.emissive(lerp, g.node(unreal.MaterialExpressionConstant, r=1.0))
g.save()

print('materials done')
