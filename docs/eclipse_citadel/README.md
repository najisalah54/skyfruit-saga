# Eclipse Citadel: quests and NPCs

> Island 5 of 5 · levels 40–50 · final boss **The Eclipse Lord** (issue #60) · island build in issue #59 · Sun Arena PvP in issue #61
> Parent spec: [PRD](../PRD.md). Follows on from [Thunder Peaks](../thunder_peaks/README.md). All in-game text is in English (PRD rule).

**Korte samenvatting (NL).** Het laatste eiland. De ster brak niet per ongeluk: hij brak zichzelf om zijn eigen duisternis op te sluiten, *the Eclipse*. Die duisternis zat gevangen in de lege plek tussen de scherven, en heeft dertig jaar lang tegen Vell gefluisterd dat ze "het verdriet van de ster" was. Vell gelooft dat hij de wereld redt door de ster weer heel te maken, maar hij maakt zo de Eclipse Lord vrij. Met de Stormwyrm breekt de speler door de stormmuur. In Dawn Camp verzamelen zich bondgenoten van alle vier de eilanden, en vanuit daar valt de speler de Citadel aan langs drie fronten: de Shard Ring, de Hush Gate (Sister Hush keert terug) en de Crescent Halls (Warden Ashka). Daarna volgt de Star Forge, waar Vell zelf vecht. Halverwege leest hij een brief van zijn oude meester en ziet hij in dat hij is bedrogen. Het ritueel gaat toch door en de Eclipse Lord breekt los, een gevecht in 3 fases onder de zwarte zon. In fase 3 helpt Vell de speler. Aan het eind wordt de ster niet heel gemaakt. De eilanden houden hun scherven, de zwarte zon wordt weer een gewone zon, en de Sun Arena (PvP) wordt gebouwd waar de zwarte zon hing. 10 side quests, 7 nieuwe personages en de slotdialogen van ongeveer 40 terugkerende bondgenoten.

## Files

| File | What is in it |
|---|---|
| [main_quest.md](main_quest.md) | Main quest *"A Whole Star"*: arrival + 7 chapters, the siege on three fronts, Vell, the Eclipse Lord, the ending and the post-game |
| [side_quests.md](side_quests.md) | 10 side quests (mostly reunions with allies from every island) + the Dawn Board and the Sun Arena intro |
| [npcs.md](npcs.md) | New NPCs, the final dialogue of every returning ally, and the enemy roster |

Build notes: [Cloudhaven's implementation.md](../cloudhaven/implementation.md) applies. Island-specific notes at the bottom of this page.

## The story in one page

**The truth about the star.** Long ago a star burned above the Skysea. Inside it grew a darkness: not evil at first, just *hunger*, a shadow that wanted to swallow light. The star could not destroy it without destroying itself, so it did the only thing it could: it **shattered on purpose**. Every shard took a piece of its light far away; the darkness was left trapped in the empty space in the middle, the "dark spot" Astronomer Yennet never liked. The shards became Skyfruit trees, guardians and islands. The trapped darkness is **the Eclipse**.

**What Vell heard.** Thirty years ago, Vell, a novice at Highwind Monastery, heard a voice in the Wyrm's storm. It said it was *the star's grief*, left behind and lonely, and that the star had been torn apart by accident. Make it whole, it said, and the grief will end. Vell believed it. He founded the Eclipse Order around that promise, gathered shards, Skyfruit and guardians' power, and built the **Citadel** around the empty spot in the sky. With the **Starheart** from Thunder Peaks he now has the last piece he needs.

**What really happens if the star is made whole:** the islands lose their shards and fall into the Skysea, and the Eclipse, now holding the whole star, becomes the sky. The Stormwyrm knows ("I WAS THERE"); the Oracle suspected; Vell does not.

**The player** sails through the storm wall that the Wyrm opens. Everyone the player helped comes too.

| Front | Area | Allies | Mini-boss |
|---|---|---|---|
| **The Shard Ring** | the ring of floating star shards around the tower | Cloudhaven + Glass Desert: Nell and Kettle's repaired airships, Wren, Rook, Corvin's lens know-how | — (a big set-piece: break the 3 shard anchors) |
| **The Hush Gate** | the dark main gate | Lantern Woods: the Lanternfolk, the Moss King's roots, Sprig and the moss-kin | **Sister Hush**, returning |
| **The Crescent Halls** | the hexagonal black-glass castle (dungeon) | Thunder Peaks: the Stormwyrm, the Gale Sisters, the monks | **Warden Ashka**, Vell's bodyguard |
| **The Star Forge** | the chamber below the top | — (alone, or with your co-op group) | **Commander Vell** |
| **The Black Sun Crown** | the top of the Citadel under the black sun | everyone, in phase 3 | **The Eclipse Lord** (final boss) |

## Areas

```
                 [the Black Sun Crown]   top of the tower, final arena
                          |
                   [the Star Forge]   Vell's ritual chamber
                          |
     [the Shard Ring] ── [the Crescent Halls] ── [the Hush Gate]
      floating shards      hexagonal castle,        dark main gate
      around the tower     dungeon (3 floors)
                          |
                    [Dawn Camp]   allied camp on the island's edge, Star Shrine,
                          |        the masters (technique trainers)
                    [Ashfall Docks]   landing through the storm wall
   [the Sun Arena]   PvP arena: built after the ending where the black sun hung (issue #61)
   Secret cave: the Last Light, under the Citadel's root cone: the first shard that fell, still warm.
```

Area names: the Storm Wall, Ashfall Docks, Dawn Camp, the Shard Ring, the Hush Gate, the Crescent Halls, the Star Forge, the Black Sun Crown, the Sun Arena, the Last Light.

## Quest flow

```
Arrival   Through the Storm Wall on the Wyrm's back ─► Ashfall Docks
Ch.1      Dawn Camp: allies from every island arrive, the Four companions together
Ch.2      The masters' council: T3 lessons for every style (the island's "trainers")
Ch.3 ┐    The Shard Ring (airship battle set-piece)        ┐
Ch.4 ├─   The Hush Gate (Sister Hush)                       ├ any order, suggested 41 / 43 / 45
Ch.5 ┘    The Crescent Halls (Warden Ashka), last floor needs both other fronts ┘
Ch.6      The Star Forge: Vell
Ch.7      The Eclipse Lord ─► ending: Dawn over the Skysea ─► post-game, the Sun Arena opens
```

## What is new compared to the other islands

- **Everyone comes back:** every island's key NPCs appear in Dawn Camp with new lines and help on a front. The siege should feel like the whole game paying off.
- **The Four:** Kitsu, Sprig, Glint and Flick travel together as one shared hint companion that bickers (lines in npcs.md).
- **No single trainer:** the island's "trainer" requirement (issue #59) is met by the **masters' council**: Kaze, Tamsin, Lio, Doran, Brann and Yori teach **T3 techniques** in Dawn Camp (mastery 25) as side quests.
- **Darkness as an arena rule:** in Vell's and the Eclipse Lord's fights, the lights the player brought from earlier islands (lantern, starglass jars, the lighthouse beam) return as mechanics.
- **Post-game hub:** after the ending, the Citadel becomes the home of the Sun Arena and the endless-play features (post-launch issues #66–#73).

## Island-specific build notes

- **Save:** `citadel_progress`, same shape as before, with `MainStage`, `Fronts` bit field (Ring, Gate, Halls), `SideQuests`, `SideCounters`, `Flags`, `BestTimes`, `LordKills`, and `EndingSeen`.
- **Memory budget:** this island reuses NPC models from all four earlier islands. Load allies only in Dawn Camp and their front; keep crowd scenes to ~12 characters on screen (fewer on mobile).
- **Black sun:** sky material with a crimson ring (issue #59); after the ending it swaps to a normal warm sun (a simple material/sky swap) and the ash VFX stops.
- **Airship battle (Shard Ring):** no flying vehicle combat needed: the player fights on the decks of allied ships that move along a fixed path (moved props + teleports between decks), and on the shard anchors.
- **PvP:** the Sun Arena is a separate zone with Team Settings + Class and Team Selector on entry (issue #61). The PvE island stays PvP-free.
