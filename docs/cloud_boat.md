# Cloud Skiff (flying ferry)

The Cloud Skiff carries players from island to island. It is our own design: a clinker-built wooden skiff with an
indigo top strake, a cream sail with the gold four-point star, wing fins and a tail fluke, riding on a bed of
cloud puffs with a wake trailing behind. Everything on it (cabin, crates of Skyfruit, barrel, star lantern) is
modelled by `Art/Boat/make_cloud_boat.py`; no Fortnite gallery pieces.

## Files
- `Art/Boat/make_cloud_boat.py` writes `SM_CloudBoat.obj` (11 material slots) and `SM_CloudBoat_Clouds.obj`.
  15 m long, origin on the deck amidships, bow along +X.
- `Art/Boat/import_cloud_boat.py` (UEFN editor Python) imports both, builds `M_CloudBoat`, `M_CloudBoat_Cloud`
  and one instance per slot, and sets walkable collision on the boat (none on the clouds).
- `Art/Boat/make_preview.py` builds a browser preview from the same OBJs.
- `Content/Ferry/cloud_ferry.verse` is the ferry device.

## Animation
| What | Where | How |
| --- | --- | --- |
| Sail and pennant flutter | material `FlutterAmp` | wave down the sail, pinned at yard and boom (UV V) |
| Wing fins and tail flap | material `FlapAmp` | tip swings, hinge stays (UV U) |
| Cloud puffs swell and bob | `M_CloudBoat_Cloud` | each puff on its own phase (UV U) |
| Hover: bob, pitch, roll | Verse `Step` | both props get the same move |
| Flight between islands | Verse `Fly` | Catmull-Rom through the waypoints, eased at the docks, banks in bends |

## Setting it up in UEFN
1. Run `make_cloud_boat.py`, then `import_cloud_boat.py` in the editor.
2. Make a Building Prop blueprint for each mesh and place both at the same spot at dock A.
3. Place a `cloud_ferry_device`, set Boat and Clouds, and add marker props as Waypoints (last one = dock B).

Not yet tested in a UEFN session: the import script, the Verse device, and how well players ride the moving deck.
