# Skyfruit Saga: story and quest overview

One page that ties the five island documents together. Each island folder has a README (story, areas, flow), `main_quest.md`, `side_quests.md` and `npcs.md`. Build notes shared by all islands are in [cloudhaven/implementation.md](cloudhaven/implementation.md).

| # | Island | Levels | Main quest | Final boss | What the player learns about the story | Docs |
|---|---|---|---|---|---|---|
| 1 | Cloudhaven | 1–10 | *The Rust on Cloudhaven* | Captain Rust | The Eclipse Order hires others to steal Skyfruit; Commander Vell exists | [cloudhaven](cloudhaven/README.md) |
| 2 | Lantern Woods | 10–20 | *The Silent Woods* | The Moss King (healed) | Vell can corrupt an island's guardian; he is testing something | [lantern_woods](lantern_woods/README.md) |
| 3 | Glass Desert | 20–30 | *The Stolen Shadows* | Sirra the Mirror Witch | Vell wants to make the shattered star whole again | [glass_desert](glass_desert/README.md) |
| 4 | Thunder Peaks | 30–40 | *Under the Sleeping Storm* | The Stormwyrm (befriended) | Vell was a monk who hears a voice; he steals the Starheart | [thunder_peaks](thunder_peaks/README.md) |
| 5 | Eclipse Citadel | 40–50 | *A Whole Star* | The Eclipse Lord | The star broke itself to trap the Eclipse; the voice lied | [eclipse_citadel](eclipse_citadel/README.md) |

## The arc in six sentences

1. A star shattered above the Skysea, and its shards grew into Skyfruit trees, guardians and islands.
2. The Eclipse Order takes the islands one by one; a young Skysailor frees them.
3. Each island's boss is a different answer to "how do you take an island": hired strength (Rust), a corrupted guardian (the Moss King), a false copy (Sirra), and a guardian tricked into fighting (the Stormwyrm).
4. Commander Vell is not cruel: he believes a voice that says the star is grieving and wants to be whole.
5. The voice is the Eclipse, the darkness the star shattered itself to imprison; making the star whole would free it and drop the islands into the Skysea.
6. The player, helped by everyone they freed, defeats the Eclipse Lord, and the star stays broken on purpose.

## Recurring structure (so every island is familiar but not the same)

| Element | Cloudhaven | Lantern Woods | Glass Desert | Thunder Peaks | Eclipse Citadel |
|---|---|---|---|---|---|
| Shape of the island | zones around a town | zones around the King | a caravan route | three tiers up a mountain | a siege on three fronts |
| Hint companion | Kitsu (cloud fox) | Sprig (moss-kin) | Glint (glass lizard) | Flick (storm petrel) | all four together |
| Things to collect for the finale | 4 Compass pieces | 3 Hush Bells | 3 caravan stops | 3 Great Rods | 3 fronts |
| Fighting Style taught | Skyblade | Starbow or Kinetic Edge | Stone Palm | Titan Hammer and Wind Step | T3 of every style |
| Island mechanic | telegraphs, vents | light and lanterns | mirrors and beams | lightning (cyan) and wind | darkness, all earlier mechanics |
| Secret cave | Fox Den | Firefly Grotto | Hourglass Cave | Quiet Cave | the Last Light |
| Guaranteed fruit choice | Uncommon (Ch.6) | Rare (Ch.5) | Legendary (Ch.5) | Legendary (Ch.5) | Mythic (Ch.5) |
| Repeatable board | Bounty Board | Lantern Board | Caravan Board | Summit Board | Dawn Board |
| Side quests | 15 | 12 | 12 | 12 | 10 |

## Rules that hold everywhere

- Every attack is telegraphed at least 0.6 s ahead; crimson means danger (lightning on Thunder Peaks is cyan, per issue #58).
- Every boss is beatable solo and faster with friends; bosses always drop a fruit with shown odds and a pity counter.
- Nothing is missable, nothing is timed-only, nothing is sold. Rewards are XP, Star Essence, fruit, titles and cosmetics.
- Guardians (the Moss King, the Shardback, Old Rime, the Wyrmling, the Stormwyrm) are healed or calmed, not killed. Only the Eclipse Lord is destroyed.
- Each island ends with a message from Vell that points to the next one, and with a visible change to the island (lights, festival, weather).

## Open points for SALAH

- **Names:** every name was written to be original (PRD originality rule). Flag any that sounds too close to an existing series before issue #63's check.
- **XP numbers** are relative units and must be scaled to the real curve from issue #8.
- **Loot tables** are proposals that follow "rarer per island" (issue #48); the odds are easy to change.
- **Areas not yet built** (lighthouse, dungeon, cloud-path islets on Cloudhaven, and everything on islands 2–5) were given a place on a sketch map; quests don't depend on exact positions.
