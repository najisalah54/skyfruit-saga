# Loads cloudhaven_heights.bin (made by make_cloudhaven.ps1) into the LS_Cloudhaven landscape's edit layer.
# Run from the UEFN editor's Python after regenerating the heights.
from array import array
import unreal

BIN = 'C:/Users/najis/frot/repo/Art/Terrain/cloudhaven_heights.bin'
ES = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
LS = unreal.get_editor_subsystem(unreal.LandscapeEditorSubsystem)

heights = array('f')
with open(BIN, 'rb') as f:
    heights.frombytes(f.read())
land = [a for a in ES.get_all_level_actors() if a.get_actor_label() == 'LS_Cloudhaven'][0]
LS.set_heightmap_data(land, 'Layer', heights.tolist())
print('heights imported: %d, min %.0f, max %.0f' % (len(heights), min(heights), max(heights)))
