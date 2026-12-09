# Lantern Woods: quests and NPCs

> Island 2 of 5 · levels 10–20 · final boss **The Moss King** (issue #54) · island build in issue #53 · airship gate in issue #52
> Parent spec: [PRD](../PRD.md). Follows on from [Cloudhaven](../cloudhaven/README.md). All in-game text is in English (PRD rule).

**Korte samenvatting (NL).** Lantern Woods is een bos-eiland in blauwe schemering waar de bewoners, de Lanternfolk, in holle reuzenbomen wonen en papieren lantaarns in de wortels hangen. Het bos is stil geworden: Commander Vell van de Eclipse Order heeft een zwarte spijker, de *Hush Nail*, in het hart van de oudste boom geslagen. Die boom, de Moss King, beschermde het eiland altijd, maar zuigt nu via drie *Hush Bells* al het licht en geluid uit het bos. De speler leert Starbow of Kinetic Edge, breekt de drie Hush Bells (bij de paddenstoelenweide, het houthakkerskamp van de Eclipse Order en in de wortelgrotten), steekt de Lantaarnweg weer aan en verslaat de Moss King. Daarna trekt de speler de spijker eruit: de koning wordt niet gedood maar genezen. 12 side quests en 20 NPC's met dialogen.

## Files

| File | What is in it |
|---|---|
| [main_quest.md](main_quest.md) | Main quest *"The Silent Woods"*: arrival + 7 chapters, 3 mini-bosses, the Moss King fight, loot, epilogue |
| [side_quests.md](side_quests.md) | 12 side quests + the Lantern Board (repeatable) |
| [npcs.md](npcs.md) | 20 NPCs and the enemy roster, with dialogue per quest state |

Build notes: the device table, conversation branching and playtest checklist in [Cloudhaven's implementation.md](../cloudhaven/implementation.md) apply unchanged. Island-specific notes are at the bottom of this page.

## The story in one page

Lantern Woods grew around **Old Lanternroot**, the first tree that sprouted where a large star shard fell. Over centuries moss covered it so thickly that the Lanternfolk started calling it **the Moss King**. Its roots hold the floating rock together, and its slow heartbeat (a pulse of light through the roots) is what makes the island's mushrooms and spores glow.

The Lanternfolk live in hollow trees and hang paper lanterns from the King's roots. Each lantern carries a wish or the name of someone missed. Light and sound feed the forest; the King "listens" to them.

The **Eclipse Order** learned from Cloudhaven that brute force with hired pirates fails. **Commander Vell** came to Lantern Woods personally, quietly. He drove the ***Hush Nail***, a spike of Eclipse ink, into the King's heartwood and hung three **Hush Bells** in the woods. The bells ring at a pitch nobody can hear and drain light and sound from everything around them into the Nail. The forest went dark and silent. The King, poisoned, now attacks anything that makes light or noise, and the Order logs the darkened lantern trees for Eclipse fuel.

The player arrives on the repaired *Dandelion* (Cloudhaven side quest S14) to an island where nobody speaks above a whisper.

| Hush Bell | Area | Guardian (mini-boss) | What breaking it brings back |
|---|---|---|---|
| **Bell of Glow** | Glowcap Meadow | **The Hollow Stag**, the King's corrupted herald | The mushroom rings glow; spore jumps return |
| **Bell of Song** | Hush Camp (Eclipse logging camp) | **Sawwarden Brak**, Eclipse foreman | Birds, wind and music come back; the Order's logging stops |
| **Bell of Memory** | the Whispering Roots (dungeon) | **Sister Hush**, Vell's silencer, who rang the bells | The root lanterns relight; the Lantern Road can be walked |

With all three broken, the Lanternfolk relight the **Lantern Road** to the **Heartglade**, the King's clearing. The King wakes in full rage, and the player has to calm him in a fight, then pull out the Hush Nail. He survives, healed, and becomes the island's guardian again. Vell, who was never caught, sends another message that points to the Glass Desert (level 20).

## Areas

```
                      N
        [Moonwell Pond]        [Archer's Canopy]
          spirit pond            treetop platforms (Starbow)
                \                     |
     [Glowcap Meadow] ── [Heartglade] ── [Hush Camp]
       mushroom rings      Moss King       Eclipse logging camp, east
                \            |
          [Stonebark Ruins]  [Whispering Roots]  (dungeon under the Heartglade,
           (Kinetic Edge)       entrance by the waterfall roots)
                      \     |
                    [Lanternhollow]
                 village in hollow trees, Star Shrine
                      |
                 [Lantern Landing]  airship dock in the branches (south)
                      S
  Secret cave: the Firefly Grotto, behind the curtain of hanging roots below Moonwell Pond.
```

Area names used in all docs: Lantern Landing, Lanternhollow, Stonebark Ruins, Archer's Canopy, Glowcap Meadow, Moonwell Pond, Hush Camp, the Whispering Roots, the Heartglade, the Lantern Road, the Firefly Grotto.

## Quest flow

```
Arrival   Landing in the dark ─► Lantern Landing
Ch.1      The whispering village ─► Lanternhollow, Sprig joins
Ch.2      Choose a teacher: Starbow (Archer's Canopy) or Kinetic Edge (Stonebark Ruins)
Ch.3 ┐    Glowcap Meadow: Bell of Glow, the Hollow Stag
Ch.4 ├─ any order after Ch.2, suggested levels 11 / 13 / 15
Ch.5 ┘    Hush Camp: Bell of Song, Sawwarden Brak
          Whispering Roots: Bell of Memory, Sister Hush  ← needs the other 2 bells broken
Ch.6      Relight the Lantern Road (procession to the Heartglade)
Ch.7      The Moss King ─► pull the Hush Nail ─► epilogue, Vell's message, Glass Desert at 20
```

## What is new compared to Cloudhaven

- **Light as a mechanic:** the player carries a **lantern** (a held prop from Ch.1). Lit lanterns are safe zones from Hushlings, relight points are checkpoints, and the boss fight uses lantern posts as cover from spore clouds.
- **Cleansing instead of killing:** corrupted forest creatures (Hushlings, the Hollow Stag, the King) burst into spores and become harmless moss-kin when defeated. Eclipse soldiers are still beaten normally.
- **Two trainers on one island:** the player picks one for the main path; the other is a side quest, so nobody is forced into a style.
- **Night and fireflies:** permanent blue dusk (#1F5E63), lantern amber (#FFB547) for every "good" light, Eclipse Crimson only for danger, so colour stays readable.

## Island-specific build notes

- Save struct `lanternwoods_progress` with the same shape as Cloudhaven's (`MainStage`, a `Bells` bit field instead of `CompassPieces`, `SideQuests`, `SideCounters`, `Flags`, `BestTimes`, `KingKills`).
- The **held lantern**: a cosmetic prop attached to the player (or an item that lights a small light). If attaching props to players is not possible in the current UEFN version, use a short-lived light that follows the player from Verse, or drop the held lantern and keep only fixed lantern posts. No quest depends on the player holding it.
- **Darkness without unfair visibility:** use post-process and fog for mood, but keep enemy silhouettes rim-lit (Art Bible violet shadows). Mobile players must still see every telegraph.
- **Hush Bells:** a large prop with a slow crimson ripple VFX (NS_GroundRing in crimson) and a muffled audio volume around it (lowered ambient sound). Breaking one swaps the area to its "restored" prop and sound group.
- **Cleansing:** enemy defeat VFX = NS_Motes in moss green + one moss-kin prop that runs off and disappears (pooled).
- Keep the island small and near the origin (PRD memory budget and SpawnParticleSystem bug). Reuse Cloudhaven's lantern, rope and wooden house kits where possible.
