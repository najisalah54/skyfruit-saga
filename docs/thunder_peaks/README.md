# Thunder Peaks: quests and NPCs

> Island 4 of 5 · levels 30–40 · final boss **The Stormwyrm** (issue #58) · island build in issue #57 · styles Wind Step (#42) and Titan Hammer (#43)
> Parent spec: [PRD](../PRD.md). Follows on from [Glass Desert](../glass_desert/README.md). All in-game text is in English (PRD rule).

**Korte samenvatting (NL).** Thunder Peaks is een eiland van stenen pilaren die met kettingen aan elkaar vastzitten, in een eeuwige storm. Bovenop de hoogste piek staat het klooster van de Stormkeepers. Al eeuwen houden zij met bliksemafleiders de Stormwyrm in slaap, een reusachtige slang van bliksem die geboren werd in de nacht dat de ster brak. Hij bewaakt het *Starheart*, de kern van de ster. Commander Vell is hier voor het eerst zelf. Hij heeft het klooster ingenomen en de bliksemafleiders omgedraaid, zodat ze de Wyrm wakker maken. Dan kan hij het Starheart stelen. De speler beklimt het eiland in drie lagen, van het dorp Anchorfall via de Chain Pillars naar het klooster. Onderweg leert de speler Titan Hammer en Wind Step en verslaat hij drie minibazen: de Gale Sisters, Old Rime en de Wyrmling. Daarna zet de speler de drie grote bliksemafleiders terug en vecht tegen de half ontwaakte Stormwyrm. Na het gevecht wordt de Wyrm een bondgenoot. Maar Vell gebruikt het gevecht als afleiding en steelt het Starheart. Het eiland eindigt op een cliffhanger: de Wyrm opent de stormmuur naar de Eclipse Citadel. 12 side quests en 19 NPC's.

## Files

| File | What is in it |
|---|---|
| [main_quest.md](main_quest.md) | Main quest *"Under the Sleeping Storm"*: arrival + 7 chapters up the mountain, 3 mini-bosses, the Stormwyrm fight, Vell's theft |
| [side_quests.md](side_quests.md) | 12 side quests + the Summit Board (repeatable) |
| [npcs.md](npcs.md) | 19 NPCs and the enemy roster, with dialogue per quest state |

Build notes: [Cloudhaven's implementation.md](../cloudhaven/implementation.md) applies. Island-specific notes at the bottom of this page.

## The story in one page

When the star shattered, its brightest piece, the **Starheart**, did not fall like the others. It sank into the eternal storm above these peaks, and the night's lightning coiled around it and became alive: the **Stormwyrm**, a serpent of cloud and lightning hundreds of metres long. It does not hate anyone; it simply guards the Starheart, and when it is awake, the storm destroys everything nearby.

The **Stormkeepers**, an order of monks, built the **Highwind Monastery** on the highest peak and three **Great Rods**, giant lightning rods on chained pillars, that pull lightning *away* from the Wyrm's nest so it keeps sleeping. Every monk learns one of two disciplines: **Wind Step** (speed, like the wind between the strikes) or **Titan Hammer** (weight, like the thunder after them).

Commander **Vell** came here in person: the first time the player sees him with their own eyes. His Eclipse **Skyguard** took the monastery, chased the monks down the mountain and **reversed the Great Rods**: now they feed lightning *into* the nest. The Wyrm is waking, the storm is getting worse every day, and when the Wyrm is fully awake and fighting, its coils will leave the Starheart unguarded. That is Vell's plan: not to fight the Wyrm, but to make someone *else* fight it.

The player does not know that until the end.

| Great Rod | Tier | Mini-boss | What re-grounding it brings back |
|---|---|---|---|
| **North Rod** | the Chain Pillars | **The Gale Sisters**, Eclipse duelists | The chain bridges stop swinging; the monks can reach the middle tier |
| **East Rod** | Rimepass | **Old Rime**, the monks' snow golem, hijacked | The pass thaws; the Titan Hammer forge fire comes back |
| **High Rod** | Highwind Monastery | **The Wyrmling**, a young storm serpent born from the stolen lightning | The monastery is free; the way to the nest opens |

## Areas (vertical: bottom to top)

```
TIER 3 (top)       [the Wyrm's Nest]   floating rock ring with lightning rods (boss arena)
                          |  (chain bridge)
                   [Highwind Monastery]   High Rod, Wind Step trainer, Star Shrine
                          |
TIER 2 (middle)    [Rimepass] ──────── [the Chain Pillars]
                   snow pass, East Rod    rock pillars linked by chains, North Rod
                          \              /
TIER 1 (bottom)          [Anchorfall]   village where the great chains are anchored
                     [the Thunder Forge]  Titan Hammer trainer
                     [Stormbreak Camp]    Eclipse camp at the docks
                          |
                     [Gale Dock]   airship dock in the lee of the cliffs
  Secret cave: the Quiet Cave, inside a hollow chain pillar: the only place on the island without storm sound.
```

Area names: Gale Dock, Anchorfall, the Thunder Forge, Stormbreak Camp, the Chain Pillars, Rimepass, Highwind Monastery, the Wyrm's Nest, the Quiet Cave.

## Quest flow

```
Arrival   Gale Dock in the storm, Stormbreak Camp blocks the way
Ch.1      Anchorfall: the scattered monks, Flick joins
Ch.2      Two teachers, both required on this island: Titan Hammer first (Forge), Wind Step later (Monastery, Ch.5)
Ch.3      Tier 2a: the Chain Pillars, North Rod, the Gale Sisters  ┐ either order
Ch.4      Tier 2b: Rimepass, East Rod, Old Rime                  ┘
Ch.5      Tier 3: Highwind Monastery, High Rod, the Wyrmling, Wind Step
Ch.6      The storm breaks loose anyway: climb to the Wyrm's Nest
Ch.7      The Stormwyrm ─► Vell takes the Starheart ─► the storm wall to the Citadel opens
```

## What is new compared to the other islands

- **Vertical island:** three tiers instead of zones around a centre; the island feels big because you climb it.
- **Lightning as a rhythm:** strikes every 20–40 s (issue #57) are mostly ambience, but near the Great Rods and in fights they hit marked spots. Per issue #58, **lightning telegraphs are cyan**, not crimson: on this island, cyan circle = lightning about to strike. Everything else stays crimson. The HUD shows a one-time tip on arrival.
- **Wind pushes:** gusts push players along chain bridges (direction shown by streaming snow); Wind Step's Sidestep and heavy Titan Hammer stance both help.
- **Both trainers are on the main path** (the island teaches two contrasting styles); players can still use any style they like.
- **Vell in person:** the first time he appears physically, in chapter 1 and at the end. He never fights the player here.

## Island-specific build notes

- **Save:** `thunderpeaks_progress`, same shape as before, with `MainStage`, `Rods` bit field (North, East, High), `SideQuests`, `SideCounters`, `Flags`, `BestTimes`, `WyrmKills`.
- **Lightning:** one Verse "storm director" picks strike spots, shows a cyan NS_GroundRing for ≥ 0.6 s (1.0 s in ambient strikes), then NS_Beam + damage volume. Ambient strikes never target players outside fights; they hit lightning rods and rocks for show.
- **Wind:** a few Verse-driven push volumes on chain bridges (or Air Vent/launch devices turned sideways), always with visible snow streams.
- **Rain and snow:** budget-conscious NS_Mist and a camera-attached rain sheet; mobile setting halves particle counts.
- **Vertical travel:** fast-travel at Anchorfall, Rimepass, Chain Pillars top, and the monastery, so nobody has to re-climb.
