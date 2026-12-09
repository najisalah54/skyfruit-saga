# Decor and characters with UEFN Canvas: brief

How we make real 3D characters and decor for Skyfruit Saga. The flat decor kit in `Art/Decor` was a first
attempt drawn by code; SALAH judged it far too simple. Real models come from **Canvas in UEFN** (shipped
5 December 2026, v44.00), which turns prompts and reference images into meshes inside the project.

Sources: [UEFN Canvas](https://dev.epicgames.com/documentation/fortnite/uefn-canvas-in-fortnite),
[Create a custom outfit with Canvas](https://dev.epicgames.com/documentation/fortnite/create-a-custom-outfit-with-canvas-in-fortnite),
[Custom outfits announcement](https://www.fortnite.com/news/custom-player-character-outfits-are-coming-to-uefn).

## What Canvas does (as documented)
- Content Browser, right-click, search "Canvas", create an Empty Canvas. Work with cards that chain together.
- **Generate Image** (prompt + reference images), **Generate Mesh** (Tripo, default 50,000 faces),
  **Generate UVs**, then either save as a **Static Mesh** (props: UVs, collision, LODs, material, textures) or
  **Create Character Outfit** (fits the mesh to the Fortnite skeleton, for players and NPCs).
- Included models draw on a monthly allowance shown in Canvas. Every Run or Rerun spends some.
- Prompts are English only. Results vary per run; meshes may need cleanup.
- Works best for stylized two-legged characters. Tails, capes, wings, held props and heavy builds may fit poorly.
- Custom outfits have no facial animation.
- Generated assets count toward island memory; a project over 256 MB cannot be deployed.

## Rules that matter for us
- Original characters only: nothing that looks like an existing series, a real person or a brand. This is
  also our own PRD originality rule.
- **Do not replace the player's outfit.** Islands that permanently replace the equipped outfit with a custom
  one lose Engagement Payout eligibility (rule 1.23) and must disclose it. Players keep their own skins; our
  characters are NPCs and statues. SALAH decides if this ever changes.

## Style block (start every image prompt with this)
> Stylized anime adventure game character/prop, "Starlit Storybook" style: chunky rounded shapes, clean
> hand-painted cel shading with two light bands and violet-tinted shadows, thick dark plum outlines, bright
> saturated colours, toy-like proportions, soft morning light, plain light grey background, full body, no text.

Mesh card: material **Shaded** (painterly look), keep 50,000 faces for characters; props can go lower.
Palette: `Art/Decor/Reference/Ref_Palette.png`. Reference sketches per character: `Art/Decor/Reference/Ref_*.png`
(design reference for colours and features only; let the image card repaint them in proper quality).

## Characters (NPC outfits)
| Who | Body archetype | Prompt after the style block | Watch out |
|---|---|---|---|
| Captain Rust | Masculine Large | A mechanical sky pirate captain, more copper than flesh: riveted copper helmet head with a jaw grille and one glowing crimson lens eye, the other eye a bolted iron patch; barrel chest with a round furnace porthole glowing red-orange; rust-orange greatcoat with gold trim; dark captain's hat with a brass gear badge and a crimson plume; one iron claw hand; heavy boots. | Cannon arm and smokestacks may fit badly: leave them out, add as props later |
| Elder Haru | Masculine Medium | A tall, thin, very old village elder: bald head, bushy white eyebrows over smiling closed eyes, very long white beard tied in a knot, faded sky-blue robe with cream hem and embroidered clouds, terracotta sash, wooden prayer beads, sandals. Kind and calm. | Staff is a held prop: generate it separately |
| Commander Vell | Masculine Medium | A calm, former monk turned officer of a dark order: tall and slim, deep ink-purple hooded cloak with violet lining and a crimson hem, sharp angular layered shoulder plates, pale serene face with closed eyes and a small crimson diamond mark on the forehead, silver hair, a black sun emblem with a crimson ring on the chest. | Hood and cloak may clip; shorten the cloak if so |
| Master Kaze, Auntie Momo, Harbourmaster Tomo, Shrine Keeper Sora | per `docs/cloudhaven/npcs.md` (PR #74) | Use each NPC's **Look** line as the prompt | Do these after the three above work |

Kitsu (a cloud fox with two tails) is four-legged and made of mist: **not an outfit**. Make Kitsu a prop
(statue and a glowing spirit version), see below.

## The rest of Cloudhaven's cast (after the test is approved)
Looks copied from `docs/cloudhaven/npcs.md` (PR #74); use each as the prompt after the style block. Pick the
body archetype that fits; children and very small or very bulky figures may fit the skeleton poorly, so test
one before doing all of them. Rust's lieutenants keep copper, rust orange and crimson accents; townsfolk keep
warm colours (terracotta, meadow green, sail white).

| Who | Look |
|---|---|
| Harbourmaster Tomo Okada | stocky, fifties, sail-white uniform jacket with too many pockets, a harbour whistle on a cord, a big moustache that moves when he talks. |
| Pip | eight-ish, round face, a bandage on one knee, a too-big sailor cap, always holding something (a stick, a kite string, a drum). |
| Auntie Momo | round, sleeves rolled up, terracotta apron, a headscarf with fruit print, a ladle she points with. |
| Shrine Keeper Sora | young woman, white and gold shrine robes, short hair with a star-shaped hairpin, carries a small bell. |
| Fumi | small, elderly, perfect posture, a fan always open, tea-house apron. |
| Master Kaze | middle-aged, lean, grey-streaked hair in a short tail, simple dark-green gi, a wooden practice sword he never seems to use. Usually sitting. |
| Aiko | teenager, sharp ponytail, a red headband, practice gi with patched elbows, a real Typhoon Blade on her back. |
| Clerk Saburo | thin, glasses on a chain, ink-stained fingers, a clipboard thicker than he is. |
| Farmer Hiro | broad, sunburnt, straw hat, overalls in meadow green, carries a rake like a weapon he doesn't know how to use. |
| Mei | about twelve, braids, gloves too big, a scarf that always flies in the windmill gust. |
| Old Gen | white stubble, wide straw fishing hat, patched raincoat, a pipe that only blows bubbles (no smoking), sits on an upturned bucket. |
| Brother Taku | round, bald, orange-brown robe, a walking stick with three tiny wind chimes, sitting on a rock with a bandaged knee. |
| Yuna | twenties, round glasses, a satchel full of plants, moss-green coat, a paper lantern with a flower pattern. |
| Keeper Isao | very tall, thin, white hair standing up as if windblown permanently, a thick wool sweater, round brass goggles on his forehead. |
| Nell | sixteen, freckles, overalls with too many tools, a welding visor pushed up on her head, a wrench in hand at all times. |
| Bosun Grit | wide and short, rusted brass diving suit, one round porthole visor with two little eyes behind it, an anchor on a chain. |
| Lookout Wren | tall and thin, patched sky-blue coat, a brass spyglass where her right eye was, long rifle, hair cropped on one side. |
| Kettle | small and round, thick goggles, huge gloves, soot on his nose; sits in an open cockpit on a two-legged boiler with a teapot spout. |
| Quartermaster Moll | neat, dark coat with copper buttons, half-moon glasses, a ledger chained to her belt, a giant brass abacus; two hovering Tally-bots. |

## Decor (static meshes), first set
| Prop | Prompt after the style block |
|---|---|
| Kitsu fox statue | A stone guardian statue of a small sitting fox made of rounded cloud puffs, two curled tails of mist, tall ears, a four-point star carved on the forehead, a red rope collar with a golden bell, on a mossy round plinth. |
| Kitsu spirit | The same fox as a living spirit: body of soft white cloud puffs with lilac shadows, two misty tails with glowing gold tips, round amber lantern eyes, red rope collar with a golden bell. |
| Skyfruit | A round golden-orange fruit with one green leaf and a white four-point star glowing in its centre. |
| Skyfruit tree | A big old tree for a town square, thick twisted trunk, round puffy canopy, a few glowing golden fruits each with a white four-point star, small paper charms hanging from the lower branches. |
| Market stall | A wooden market stall with a terracotta-and-cream striped cloth awning with scalloped edge, a counter stacked with golden star fruits, wooden crates stamped with a fruit emblem. |
| Shop sign post | A wooden post with an arm and a hanging carved wooden shop sign with iron corner brackets, blank sign face. |
| Paper lantern | A round paper lantern, warm cream-orange, dark caps top and bottom, a golden fruit emblem painted on the side, a red tassel. |
| Star Shrine | A small open shrine of pale stone and dark wood with a curved roof, a large white four-point star crystal floating above a round altar, gold sparkles. |
| Fox Gate | A wooden town gate with a curved roof, two fox statues on plinths at its feet, lanterns hanging from the beam. |
| Bounty board | A wooden notice board with a small roof, pinned paper notices, one large wanted poster. |
| Rust crew banner pole | A rusty iron pole with a ragged rust-orange banner showing a brass gear, bolted to a copper base. |
| Eclipse banner | A tall black-glass hexagonal pylon with a dark banner showing a black sun with a crimson ring. |

Signs, posters and banners with our logo and readable text stay textures: put `Art/Decor/Textures/T_Decor_Logo.png`
and the sign and poster textures on the blank faces of generated props, since 3D generators do not write
reliable text.

## Order of work
1. One test prop (Kitsu fox statue) and one test character (Captain Rust): check quality, memory and allowance used.
2. Show SALAH screenshots before generating more.
3. Then the rest of the first set, placed in Harbour Town; remove the flat cut-outs.
