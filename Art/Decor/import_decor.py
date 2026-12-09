# Imports the Skyfruit Saga decor kit into the UEFN project (run from the editor's Python):
# every PNG in Textures/ becomes a texture and a material M_Decor_<name>, every OBJ in Meshes/ a static mesh.
# Safe to run again: existing assets are replaced in place.
#   exec(open('C:/Users/najis/frot/repo/Art/Decor/import_decor.py', encoding='utf-8-sig').read()); import_decor()
import os
import unreal

DECOR_SRC = 'C:/Users/najis/frot/repo/Art/Decor'
DECOR_ROOT = '/1290b18a-7c1a-442e-81bc-0e5576af0c91/Decor'
MEL = unreal.MaterialEditingLibrary
LIB = unreal.EditorAssetLibrary
TOOLS = unreal.AssetToolsHelpers.get_asset_tools()
# Pictures with no transparent parts; everything else is a cut-out (masked).
OPAQUE = ('Crate', 'Mural', 'Wood', 'Awning', 'Lantern', 'Fruit')
# Pictures that glow more than the rest.
GLOW = {'Lantern': 1.5, 'Fruit': 0.6}
# Pictures that repeat across a mesh.
TILING = ('Bunting', 'Wood', 'Lantern', 'Fruit')
# Set to True if text comes out mirrored in the editor (depends on how the OBJ importer treats the Y axis).
MIRROR = False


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


def decor_material(name, tex, masked, glow_value=0.15):
    """Lit, matte, two-sided. Colour straight from the picture, plus a little of it as glow so the art stays
    bright in shade (Glow parameter)."""
    root = DECOR_ROOT + '/Materials'
    path = root + '/' + name
    if LIB.does_asset_exist(path):
        m = LIB.load_asset(path)
        MEL.delete_all_material_expressions(m)
    else:
        m = TOOLS.create_asset(name, root, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property('blend_mode', unreal.BlendMode.BLEND_MASKED if masked else unreal.BlendMode.BLEND_OPAQUE)
    m.set_editor_property('two_sided', True)
    ts = MEL.create_material_expression(m, unreal.MaterialExpressionTextureSample, -600, 0)
    ts.set_editor_property('texture', tex)
    if MIRROR:
        uv = MEL.create_material_expression(m, unreal.MaterialExpressionTextureCoordinate, -900, 0)
        uv.set_editor_property('u_tiling', -1.0)
        MEL.connect_material_expressions(uv, '', ts, 'UVs')
    MEL.connect_material_property(ts, 'RGB', unreal.MaterialProperty.MP_BASE_COLOR)
    if masked:
        MEL.connect_material_property(ts, 'A', unreal.MaterialProperty.MP_OPACITY_MASK)
    glow = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -600, 300)
    glow.set_editor_property('parameter_name', 'Glow')
    glow.set_editor_property('default_value', glow_value)
    mul = MEL.create_material_expression(m, unreal.MaterialExpressionMultiply, -300, 200)
    MEL.connect_material_expressions(ts, 'RGB', mul, 'A')
    MEL.connect_material_expressions(glow, '', mul, 'B')
    MEL.connect_material_property(mul, '', unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    rough = MEL.create_material_expression(m, unreal.MaterialExpressionConstant, -300, 400)
    rough.set_editor_property('r', 1.0)
    MEL.connect_material_property(rough, '', unreal.MaterialProperty.MP_ROUGHNESS)
    spec = MEL.create_material_expression(m, unreal.MaterialExpressionConstant, -300, 500)
    spec.set_editor_property('r', 0.0)
    MEL.connect_material_property(spec, '', unreal.MaterialProperty.MP_SPECULAR)
    MEL.recompile_material(m)
    LIB.save_loaded_asset(m)
    return m


def import_decor(only=None):
    n = 0
    for f in sorted(os.listdir(DECOR_SRC + '/Textures')):
        if not f.endswith('.png') or (only and only not in f):
            continue
        name = f[:-4]
        tex = import_file(DECOR_SRC + '/Textures/' + f, DECOR_ROOT + '/Textures', name)
        # Tiling pictures repeat; everything else must not bleed across its edges.
        if not any(k in name for k in TILING):
            tex.set_editor_property('address_x', unreal.TextureAddress.TA_CLAMP)
            tex.set_editor_property('address_y', unreal.TextureAddress.TA_CLAMP)
            LIB.save_loaded_asset(tex)
        decor_material('M' + name[1:], tex, not any(k in name for k in OPAQUE), max([v for k, v in GLOW.items() if k in name] or [0.15]))
        n += 1
    m = 0
    for f in sorted(os.listdir(DECOR_SRC + '/Meshes')):
        if f.endswith('.obj') and not (only and only not in f):
            import_file(DECOR_SRC + '/Meshes/' + f, DECOR_ROOT + '/Meshes', f[:-4])
            m += 1
    print('decor: %d textures with materials, %d meshes' % (n, m))
