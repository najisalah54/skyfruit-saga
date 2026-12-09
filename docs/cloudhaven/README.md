# Cloudhaven: quests and NPCs

> Island 1 of 5 · levels 1–10 · final boss **Captain Rust** (issue #50) · island build in issue #47
> Parent spec: [PRD](../PRD.md). All in-game names and text are in English (PRD rule), this design text is too.

**Korte samenvatting (NL).** Cloudhaven is bezet door de bemanning van Captain Rust, een mechanische luchtpiraat die door de Eclipse Order is ingehuurd om de Skyfruit-boom van het eiland leeg te oogsten. De speler landt met een beschadigd luchtschip in Harbour Town, leert de Skyblade in de Dojo, spoort de vier luitenanten van Rust op (in Windmill Fields, de vuurtoren, de scheepswerf en de dungeon onder Cloudpeak), verzamelt zo de vier stukken van de *Rust Compass* en vindt daarmee het in de wolken verstopte wrak van Rusts schip. Daar volgt het eindgevecht. Daarnaast zijn er 15 side quests en 22 NPC's met volledige dialogen.

## Files

| File | What is in it |
|---|---|
| [main_quest.md](main_quest.md) | Main quest *"The Rust on Cloudhaven"*: prologue + 8 chapters, every objective, location, reward and the full boss design |
| [side_quests.md](side_quests.md) | 15 side quests + the repeatable Bounty Board, grouped per area |
| [npcs.md](npcs.md) | All 22 NPCs: role, look, personality, where they stand, and their dialogue (greeting, quest lines, idle barks, after-liberation lines) |
| [implementation.md](implementation.md) | How to build this in UEFN: devices per quest, save fields, quest flags, build order and playtest checklist |
| [quest_wiring.md](quest_wiring.md) | The Verse quest and dialogue system in `Content/Quests/`: which devices to place and how to test |

## The story in one page

A long time ago a star shattered above the Skysea. Where its shards fell, Skyfruit trees grew. Cloudhaven's tree stands in the market square of **Harbour Town** and has fed the town for generations: one ripe fruit every so often, shared through the Shrine.

Three months before the game starts, the **Eclipse Order** came. They did not land themselves. They hired **Captain Rust**, a sky pirate whose body is more copper than flesh, and promised him an *Eclipse Core*: a black star shard that keeps his machine heart running forever. In return Rust must strip Cloudhaven of every Skyfruit and ship them to the Order.

Rust's crew split the island between them:

| Lieutenant | Area | What they do there | Compass piece |
|---|---|---|---|
| **Bosun Grit**, a brute in a rusted diving suit | Windmill Fields | Jammed the windmills, takes the harvest as "tax" | *Needle* |
| **Lookout Wren**, a sharpshooter with a brass spyglass eye | Lighthouse on the north-west cliffs | Turned the lighthouse lens into a cloud screen that hides Rust's ship | *Lens* |
| **Kettle**, a nervous engineer in a walking boiler | Eclipse Dry Dock (east shipyard) | Builds steam-bots and the cannons that ground every airship | *Gear* |
| **Quartermaster Moll**, a calculating treasurer | The Rustworks (dungeon under Cloudpeak) | Keeps the vault of stolen Skyfruit | *Casing* |

Rust himself is never on the island. His ship, the ***Rattlewing***, ran aground on a floating rock years ago and he turned the wreck into a fortress. The lighthouse fog hides it in the cloud sea. Only the **Rust Compass**, the four-piece instrument his lieutenants each carry a part of, points to it.

The player is a young **Skysailor** whose small airship, the *Dandelion*, is shot down by Kettle's cannons on the way in. Stranded, the player becomes the town's hope. By the end the island is free, the tree blooms again, the *Dandelion* is repaired and the Eclipse Order notices: Commander **Vell** sends a warning that sets up Lantern Woods (island 2, level 10).

## Map of areas (from the terrain script)

```
                 N
     [Lighthouse]      [Whisper Forest]
   NW cliffs              north
            \    [Cloudpeak]    \
             \  lake + falls     [Eclipse Dry Dock]
 [Windmill     [Rustworks]         east, river mouth
  Fields]       dungeon entrance
   west          on the lake shore
                 [Dojo hill]
            [Harbour Town]
     gate with fox statues, fruit market,
     Skyfruit tree, Star Shrine, sky harbour (spawn)
                 S

 Cloud paths from the rim to three floating islets:
   Path 1 (short, rising)   -> Kite Rock
   Path 2 (long, dropping)  -> Rattlewing wreck (boss arena, hidden until chapter 7)
   Path 3 (short, steep)    -> Starfall Islet (Star Shrine shard, glide course end)
```

Area names used in all docs: Sky Harbour, Harbour Town, Fox Gate, Fruit Market, Market Square (Skyfruit tree + Star Shrine), Dojo Hill, Windmill Fields, Whisper Forest, Cloudpeak, Cloudpeak Lake, the Rustworks (dungeon), Cape Lantern Lighthouse, Eclipse Dry Dock, Kite Rock, Starfall Islet, the Rattlewing.

> The terrain script (`Art/Terrain/Cloudhaven.cs`) has a forest zone in the north and a dry dock on the east river: I used both. If the build thread places the lighthouse, dungeon or cloud-path islets differently, only the location column in the tables changes; no quest depends on exact coordinates.

## Quest flow

```
Prologue  Shot down ─► Sky Harbour (tutorial)
Ch.1      The Harbourmaster's request ─► Market Square, first Skyfruit
Ch.2      Dojo Hill: learn Skyblade from Master Kaze
Ch.3 ┐    Windmill Fields: Bosun Grit        (Needle)
Ch.4 ├─ any order after Ch.2, soft level guide 3/4/5/6
Ch.5 │    Lighthouse: Lookout Wren           (Lens)
Ch.6 ┘    Eclipse Dry Dock: Kettle            (Gear)
          The Rustworks: Quartermaster Moll   (Casing)  ← needs 2 other pieces
Ch.7      Assemble the Rust Compass ─► fog lifts ─► cloud path 2 opens
Ch.8      The Rattlewing: Captain Rust ─► island freed ─► Commander Vell's warning
```

Chapters 3–6 can be done in any order so groups of friends can split up and the island never feels like a corridor. Each lieutenant scales nothing; instead each area has a **suggested level** shown on the quest tracker (see main_quest.md).

## Design rules applied

- **Something new about every 5 minutes** (issue #47): each area has one main beat, 2–3 side quests, a chest and a secret.
- **Fair play** (PRD): no timed-only quests, no streaks, no missable rewards. Everything stays available after the boss. Race quests save your best time and never punish a slow run.
- **Originality**: Rust is a copper-and-steam machine captain, not a hook-handed pirate; no crew name, ship or line copies an existing series. Each name was checked against the PRD's "that's just X" rule; flag anything that still sounds too close.
- **Easier with friends, doable solo**: every fight and puzzle works for one player; extra players only make it faster.
- **Mobile-friendly**: no quest needs precise aiming under time pressure; every puzzle has a large interact target.
