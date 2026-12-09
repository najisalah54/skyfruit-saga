# Cloud boats (flying fleet)

Flying boats that ride on a bed of cloud puffs, with a wake trailing behind. All our own design; every part
(hull, rigging, cabins, cannons, figureheads, lanterns) is modelled by `Art/Boat/make_cloud_boat.py`, with no
Fortnite gallery pieces. One generator builds every style from the `STYLES` table:

| Style | Name | Look |
| --- | --- | --- |
| `Skiff` | Wolkensloep | the friendly ferry: indigo strake, cream sail with the gold star |
| `Corsair` | Sterrenkaper | big pirate brig: torn black sails, star-eyed skull, cannons, rail spikes, skull figurehead |
| `Rover` | Zonnerover | small fast pirate sloop: blood-red striped sail, crossed sabres |
| `Eclipse` | Eclipsjager | the Eclipse Order's raider: lateen sails, eclipse sign, blade prow |
| `Wraith` | Spookschip | ghost ship: rotten grey timbers, rags for sails, snapped foremast, green glow |
| `Junk` | Lantaarnjonk | merchant junk: batten sails, strings of lanterns, pink clouds |

## Files
- `Art/Boat/make_cloud_boat.py` writes `SM_CloudBoat_<Style>.obj` (15 material slots) and
  `SM_CloudBoat_<Style>_Clouds.obj` per style, plus `boat_styles.json` (colours). Origin on the deck amidships,
  bow along +X. Add a style by adding an entry to `STYLES`.
- `Art/Boat/make_wood_texture.py` writes `T_BoatWood.png`, the plank texture over the flat colours.
- `Art/Boat/import_cloud_boat.py` (UEFN editor Python) imports everything, builds `M_CloudBoat`,
  `M_CloudBoat_Cloud` and the instances per style, and sets walkable collision on the boats (none on clouds).
- `Art/Boat/make_preview.py` builds a browser preview from the same files.
- `Content/Ferry/cloud_ferry.verse` is the ferry device; it works with any of the boats.

## Animation
| What | Where | How |
| --- | --- | --- |
| Sails and flags flutter | material `FlutterAmp` / `FlutterSide` | wave down the cloth, pinned at the head (UV V) |
| Wing fins and tail flap | material `FlapAmp` | tip swings, hinge stays (UV U) |
| Cloud puffs swell and bob | `M_CloudBoat_Cloud` | each puff on its own phase (UV U) |
| Hover: bob, pitch, roll | Verse `Step` | both props get the same move |
| Fading trail behind the boat | Verse `LeaveTrail` | puffs spawned at the stern, scaled and faded per puff |
| Flight between islands | Verse `Fly` | Catmull-Rom through the waypoints, eased at the docks, banks in bends |

## Cloud trail
Under way the ferry device leaves a trail like the streak behind a plane: every `TrailSpacing` cm it drops a puff
(`SM_CloudBoat_Puff` with `M_CloudBoat_Trail`, a Scene Graph entity) where the stern passed. The puff spreads, drifts
up and fades out over `TrailSeconds` (default 9). A docked boat leaves none. Nothing extra has to be placed in the
level; the import script creates the two assets, and they must exist before the Verse builds.

Defaults: `TrailSeconds` 9, `TrailSpacing` 300, `TrailSize` 4.5 (puffs 9 m across), `TrailHeight` 120 (above the deck,
so the trail clears the boat's own cloud bed). Per boat, set `TrailBehind` to about half the hull length plus 100.
The trail is kept light on every boat, because a dark trail disappears against the cloud sea; these colours
(R / G / B) add a hint of each boat's cloud bed:

| Style | TrailColor | TrailShade |
| --- | --- | --- |
| `Skiff` | 1.00 / 0.99 / 0.96 | 0.86 / 0.87 / 0.90 |
| `Corsair` | 0.70 / 0.71 / 0.77 | 0.45 / 0.47 / 0.54 |
| `Rover` | 0.86 / 0.81 / 0.79 | 0.66 / 0.60 / 0.58 |
| `Eclipse` | 0.77 / 0.71 / 0.91 | 0.54 / 0.47 / 0.72 |
| `Wraith` | 0.80 / 0.95 / 0.85 | 0.57 / 0.76 / 0.64 |
| `Junk` | 1.00 / 0.95 / 0.92 | 0.97 / 0.82 / 0.80 |

## Setting it up in UEFN
1. Run `make_cloud_boat.py` and `make_wood_texture.py`, then `import_cloud_boat.py` in the editor.
2. Make a Building Prop blueprint for each mesh and place both at the same spot at dock A.
3. Place a `cloud_ferry_device`, set BoatProp and CloudsProp, and add marker props as Waypoints (last one = dock B).

Not yet tested in a UEFN session: the import script, the Verse device, and how well players ride the moving deck.
