# Eat effect: the Sterinslag (star strike)

Eating a new Skyfruit plays the "Sterinslag", option B from the eat-animation sketchbook. It takes about 1.7 s and needs no custom player animation.

| Time (s) | Beat | What you see |
|---|---|---|
| 0.0 - 0.2 | Tap | The fruit swells and a halo in its core colour blooms around it. |
| 0.2 - 0.5 | Launch | The fruit shoots straight up out of view and leaves a thin streak of light. |
| 0.5 - 0.8 | Marker | A circle of light grows under the player's feet. |
| 0.6 - 0.95 | Fall | A spinning star with a tail comes down on the player like a shooting star, from high up beyond the fruit, so it crosses the screen. |
| 0.95 | Impact | Light pillar in the power colour, a shockwave ring over the ground, a short flash and a dust burst. The power is granted at this moment. |
| 0.95 - 1.8 | Aura | A soft outline glow stays around the player and fades while the title card shows (see `docs/hud.md`). |

A fruit you already own (active or in the Fruit Vault) plays a short version instead: the fruit shrinks into the chest while gold sparks stream in (0.5 s), then "+N Star Essence" shows.

## How it is built

- `Content/Powers/star_strike.verse` holds one `star_strike_device` placed in the level. Every fruit pickup points to it.
- The effect is made of four meshes (`FX/Meshes`): a flat disc (marker and shockwave), an open cylinder (streak, tail and pillar), a sphere (halo, flash and aura) and a four-point star. `Art/FX/make_fx_meshes.py` writes them as OBJ files.
- Four unlit, additive materials (`FX/Materials`) make them glow: `M_FX_Band` (a soft ring whose position and width are parameters), `M_FX_Beam` (fades to the top and the silhouette), `M_FX_Orb` (bright centre, or only the outline with `Rim` = 1) and `M_FX_Star`. `Art/FX/make_fx_materials.py` builds them inside UEFN; run it again to change them.
- Verse spawns each piece as a Scene Graph entity under the simulation entity, moves, scales and fades it once per frame, and removes it when done. Colours come from the fruit's `CoreColor`.
- The dust burst is a VFX Spawner (`StrikeImpactVFX`) that the device moves to the player's feet.
- `TimeScale` on the device slows the whole effect down, only for checking it frame by frame. Keep it at 1.0.
