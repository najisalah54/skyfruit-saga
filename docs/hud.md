# HUD

The Skyfruit HUD follows the "Storybook cards" style from the UI & HUD design guide: cream panels, Night Plum outlines, Spark Gold stars and rarity colours. It sits on Fortnite's own corners, so the middle of the screen stays clear.

| Element | Where | Shows |
|---|---|---|
| Fruit card | Bottom-left, above health | Fruit icon in a radial cooldown ring (fruit core colour), name on a rarity ribbon, rarity written out, 5 stars. No fruit: dashed circle and "No fruit". |
| Stat chip | Top-left | Level badge with a progress line, Star Essence pill. |
| Toasts | Top-centre | Short confirmations with an icon; refusals are crimson. At most 2 at once. |
| Title card | Upper middle | After eating a new fruit: "NEW POWER", the fruit on its rarity ribbon, stars and rarity, and what the power does in a few words. |

## Motion

All motion is driven from Verse in short steps (Verse UI has no Sequencer animations):

- **Pop** (0.25 s): the fruit icon and ring scale to 112% and back when a fruit changes or the cooldown ends. A new star pops the same way.
- **Ready ping**: a white ring grows out of the cooldown ring when the power is ready again. The last 3 seconds show a big number in the ring.
- **Refused power**: the ring blinks crimson when the power is pressed during the cooldown.
- **Essence gain**: the count runs up over 0.4 s and "+50" floats up and fades. Spending shows "-10" in lilac.
- **Not enough Essence**: the chip shakes, its outline and number turn crimson, and a crimson toast says how much is missing.
- **Toasts**: slide down 40 px while fading in, hold 2.5 s, fade out.
- **Title card**: rises 30 px while fading in, the ribbon pops, holds 2.4 s, fades out. It appears the moment the star of the eat effect hits (see `docs/eat_effect.md`).
- **Mythic fruits**: the card rim and ribbon outline slowly shift through the rainbow, so rarity is not shown by colour alone.
- **Twinkle**: a shard spark on the card's corner twinkles every 6 s.

## Fruit themes

Each fruit can give its card a theme (`fruit_theme` in `Content/Powers/hud_theme.verse`) so the card matches what the power does. A fruit without a theme gets the plain storybook card. The ribbon keeps the rarity colour and the rarity stays written out, so rarity reads the same on every theme.

A theme sets the panel gradient, the outline and shadow colours, how the cooldown ring is cut up and coloured, art behind the fruit icon and in the card's corner, and a motion style:

| Motion | Used by | What moves |
|---|---|---|
| Storybook | default | The corner twinkle only. |
| Clockwork | Tickberry | A clock dial behind the icon and a 12-segment ring. A second hand ticks once a second and the corner gear turns with it. During the cooldown the hand runs backwards, and when the power is ready it rewinds one full turn. |

## Build notes

- Widgets are plain Verse UI (`canvas`, `overlay`, `stack_box`, `text_block`, `texture_block`, `material_block`). In this UEFN version the UMG editor tools cannot add text widgets, so UMG is not used yet.
- Panels, pills, the cooldown ring and the level line are material instances in `HudArt/Materials`, parented to Epic's UI meter materials (`M_UI_LinearMeter`, `M_UI_RadialMeter`). Verse changes their parameters (`Progress`, colours, opacity) at runtime.
- Icons are 256 px PNGs drawn by `Art/Icons/make_icons.ps1` and imported into `HudArt/Icons` with the UI texture group.
- The folder is called `HudArt`, not `UI`: a content folder named `UI` becomes a Verse module that clashes with local variables named `UI`.
- A HUD Controller device hides Fortnite's build menu and resource counters (Skyfruit Saga has no building).
- The fruit card updates its ring about 10 times a second while cooling down, not every frame.
