# Glass Desert: quests and NPCs

> Island 3 of 5 · levels 20–30 · final boss **Sirra the Mirror Witch** (issue #56) · island build in issue #55 · Stone Palm style in issue #41
> Parent spec: [PRD](../PRD.md). Follows on from [Lantern Woods](../lantern_woods/README.md). All in-game text is in English (PRD rule).

**Korte samenvatting (NL).** De Glass Desert ontstond waar de heetste scherf van de ster neerkwam: het zand smolt tot glas en kristal. De bewoners trekken in karavanen op zandsleeën tussen half begraven glazen koepels. Sirra, de Mirror Witch, steelt de spiegelbeelden van mensen. Wie zijn spiegelbeeld kwijt is, verliest ook zijn schaduw en zijn wil. De gestolen spiegelbeelden vechten nu als glazen soldaten voor haar. Bij aankomst steelt ze ook het spiegelbeeld van de speler. Dat wordt *the Echo*, een kopie van jezelf die je later verslaat. De speler reist mee met de karavaan *the Long Shade* langs drie haltes. Bij elke halte hoort een hoofdstuk: het kristalwoud met de Shardback, de Sun Lens-toren van de Eclipse Order en de Mirror Ruins. Daarna verschijnt Sirra's spiegelhal en volgt het eindgevecht. De twist: de Sirra die je verslaat is zelf een spiegelbeeld dat Vell heeft gemaakt. De echte Sirra, een oude orakelvrouw, zat al die tijd gevangen in het Oracle Glass, en jij bevrijdt haar. 12 side quests en 19 NPC's.

## Files

| File | What is in it |
|---|---|
| [main_quest.md](main_quest.md) | Main quest *"The Stolen Shadows"*: arrival + 7 chapters along the caravan route, 3 mini-bosses, the Sirra fight and the twist |
| [side_quests.md](side_quests.md) | 12 side quests + the Caravan Board (repeatable) |
| [npcs.md](npcs.md) | 19 NPCs and the enemy roster, with dialogue per quest state |

Build notes: [Cloudhaven's implementation.md](../cloudhaven/implementation.md) applies. Island-specific notes are at the bottom of this page.

## The story in one page

The hottest shard of the shattered star fell here. It melted the sand into glass and crystal, and from its heart grew a single crystal tree whose Skyfruit hang like droplets of light. The people of the desert, the **Glassfolk**, travel between half-buried glass domes on wind-driven sand-sleds. They read the sun, the stars and their own reflections; mirrors are sacred to them, and every child gets a hand-mirror at birth.

For generations the **Oracle Sirra** lived in the Mirror Spire and read the future in the great **Oracle Glass**. Two years ago, Commander Vell visited her. He asked one question: *"Show me the star whole again."* The Oracle refused. Vell trapped her inside her own Oracle Glass and pulled out her reflection, a perfect copy without her conscience: **Sirra the Mirror Witch**.

The Mirror Witch steals reflections. Anyone whose reflection she takes becomes **Shadowless**: no shadow, no reflection, and slowly no will of their own. Their stolen reflections become **Glass Soldiers**, translucent copies with a cyan rim (issue #56). Meanwhile the Eclipse Order built the **Sun Lens**, a giant lens on a tower that focuses the noon sun into a beam to melt any caravan that won't hand over its Skyfruit.

The Glassfolk who still have their reflections travel together in one last caravan, ***the Long Shade***, which is trying to reach the Mirror Spire to break the spell. The player joins it. On arrival, the Witch steals the player's reflection too, and it becomes **the Echo**: a mirror-copy of the player, Vell's "several of you".

| Caravan stop | Area | Mini-boss | What it brings back |
|---|---|---|---|
| 1 | the Crystal Spires | **The Shardback**, a colossal glass beetle | The safe route through the spires; the crystal tree's water |
| 2 | Sun Lens Tower | **Lensmaster Corvin**, Eclipse officer | Caravans can travel by day again |
| 3 | the Mirror Ruins (dungeon) | **The Echo**, the player's own reflection | The player's shadow, and **True Sight**: the Mirror Spire's hall becomes visible |

## Areas

```
                          N
                    [Mirror Spire]
              Sirra's Hall of Mirrors (mirage until Ch.6)
                          |
      [Mirror Ruins] ── [Sunken Dome Market] ── [Sun Lens Tower]
      old oracle city,      half-buried glass       Eclipse fortress,
      dungeon                dome, trade hub          east
                          |
              [the Crystal Spires]   forest of crystal pillars, Shardback
                          |
  [the Anvil] ── [Shadewell Oasis] ── caravan camp, Star Shrine
  Stone Palm         |
  (black rock ring)  |
                 [Skyglass Port]  dock on glass cliffs (south)

  Secret cave: the Hourglass Cave, behind the sand-fall at the island's west edge.
  The caravan route runs south → north; the caravan moves one stop after each chapter.
```

Area names: Skyglass Port, Shadewell Oasis, the Anvil, the Crystal Spires, the Sunken Dome Market, Sun Lens Tower, the Mirror Ruins, the Mirror Spire, the Hall of Mirrors, the Hourglass Cave.

## Quest flow

```
Arrival   Reflection stolen at Skyglass Port
Ch.1      Shadewell Oasis: join the Long Shade, Glint joins
Ch.2      The Anvil: learn Stone Palm from Master Doran
Ch.3      Stop 1: the Crystal Spires, the Shardback (caravan moves to the Dome Market)
Ch.4      Stop 2: Sun Lens Tower, Lensmaster Corvin
Ch.5      Stop 3: the Mirror Ruins, the Echo ─► shadow back, True Sight
Ch.6      The Mirage Climb up the Mirror Spire
Ch.7      Sirra the Mirror Witch ─► free the real Oracle ─► epilogue, prophecy for Thunder Peaks at 30
```

Unlike Cloudhaven and Lantern Woods, this island is a **journey**: chapters 3–5 are in a fixed order because the caravan travels. Each finished chapter changes the world (the caravan camp moves north, its NPCs and vendors with it), which feels like progress across a big desert on a small island. Side quests are spread along the route so going back is always worth it, and Skyglass Port, the Oasis, the Dome Market and the Spire have fast travel.

## What is new compared to the first two islands

- **Light beams as a mechanic:** mirrors redirect beams in puzzles, in the Sun Lens fight and in the Sirra fight. Cyan = a harmless guide beam, crimson = a damaging beam (colour rule stays readable).
- **Shadowless status:** a HUD icon after arrival. It does nothing harmful (fair play: no debuff that punishes the player); it only explains why Glass Soldiers ignore your reflection-traps and it is the story reason for chapter 5.
- **Heat by day, a calm night camp:** permanent noon (issue #55), but the caravan camp is a shaded "safe hub" with music, cool colours and the vendors.
- **A fixed caravan route:** a journey that moves forward, with the camp as a home base that travels.

## Island-specific build notes

- **Save:** `glassdesert_progress` like Cloudhaven's, with `MainStage`, `CaravanStop` (0–3, also controls which camp props are visible), `SideQuests`, `SideCounters`, `Flags`, `BestTimes`, `SirraKills`.
- **The Echo and Glass Soldiers:** UEFN cannot copy the player's skin. Use a generic mannequin-style character with a translucent glass material and cyan rim (M_Shield variant). The Echo uses the moves of the style the player has equipped *as far as Verse allows*; fallback: the Echo always uses Stone Palm + Skyblade moves.
- **Shadowless:** a HUD status chip (fits `hud_stat_chip.verse`) instead of really removing the player's shadow.
- **Beams:** NS_Beam with cyan (guide) and crimson (danger) instances; bouncing done in Verse by checking mirror rotation states and enabling beam segments, not by real ray tracing.
- **Caravan:** the sand-sleds are props moved with MoveTo between stops, behind a short fade or while the player is in the chapter area. Players never have to escort a moving vehicle in a fail state.
- **Heat haze and caustics:** within the PRD VFX budget; keep a mobile setting that turns haze off.
