# Skyfruit Saga

An anime-style adventure RPG on floating islands above a sea of clouds, built in **UEFN** (Unreal Editor for Fortnite) with **Verse**.

A star shattered above the clouds. Where the pieces landed, Skyfruit trees grew. Eat a Skyfruit, gain its superpower, combine it with a Fighting Style, and free five islands from the Eclipse Order.

- 24 original Skyfruits across five rarities, each a superpower with a downside
- 6 Fighting Styles built on Fortnite weapons
- Fruit upgrades ★1–★5, Aura bar and three-stage Ascension
- Five islands, levels 1–50, a final boss per island and a PvP arena
- Completely free: no shop, no dark patterns

## Docs
- [Product requirements (PRD)](docs/PRD.md)
- [Story and quest overview, all five islands](docs/story_overview.md)
- [Cloudhaven quests and NPCs](docs/cloudhaven/README.md)
- [Wiring Cloudhaven's quests and dialogue in UEFN](docs/cloudhaven/quest_wiring.md)
- [Lantern Woods quests and NPCs](docs/lantern_woods/README.md)
- [Glass Desert quests and NPCs](docs/glass_desert/README.md)
- [Thunder Peaks quests and NPCs](docs/thunder_peaks/README.md)
- [Eclipse Citadel quests and NPCs](docs/eclipse_citadel/README.md)
- Work is tracked in [Issues](../../issues), grouped by milestone (M1 Core prototype → M5 Polish & publish, then Post-launch)

## Workflow
The spec was turned into small vertical slices following Matt Pocock's *write-a-prd* / *prd-to-issues* approach: every issue ends in something you can playtest in a UEFN session.

Labels:
- `type:*` what kind of work (fruit, style, island, boss, system, art, vfx, ...)
- `rarity:*`, `island:*`, `area:*` for filtering
- `HITL` needs a human in the UEFN editor, `AFK` can be done by an agent (docs, Verse logic)

## Security
Never commit passwords, API keys, tokens or local Epic/UEFN config. `.gitignore` blocks the common ones.
