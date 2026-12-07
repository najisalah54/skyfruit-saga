# PRD: Skyfruit Saga (UEFN)

> Source specs: [Game design document](https://claude.ai/artifact/VUmFHsBw6tDYZaEEXDxChS) · [Art & VFX Bible](https://claude.ai/artifact/3CxsNBRtiDVFWwa4QMT8zk)
> This PRD condenses both into one buildable spec. Work is tracked as GitHub issues, one vertical slice each.

## Problem Statement

I want to build an anime-style adventure RPG in UEFN (Fortnite Creative + Verse) that players come back to because it is fun, not because of pressure tricks. It needs real superpowers, long progression and a clear look, but it must be fully original (no renamed Devil Fruits, Gum-Gum, golden spiky hair, three-sword styles, Blox Fruits look) so Epic does not reject or take down the island. As a solo creator I need a build order where every step ends in something playtestable, and a shared VFX/material kit so 24 fruits and 6 styles stay doable and within memory budget.

## Solution

**Skyfruit Saga**: floating islands above a cloud sea (the Skysea). A shattered star seeded Skyfruit trees; eating a Skyfruit grants its power. The player is a young Skysailor travelling by airship to free five islands from the Eclipse Order.

- **One active fruit** (24 at launch, five rarities), each a superpower with a downside, combined with one of **6 Fighting Styles** built on Fortnite weapons.
- **Fruit Upgrades ★1–★5** with Star Essence; ★3 unlocks the fruit's **Ascension** (Glow → Surge → Nova), ★5 adds an extra super move and a gold aura edge.
- **Aura bar** charges by dealing damage; full Aura triggers Ascension.
- **Fruit Vault + Star Shrines** to swap fruits without losing stars, or release a fruit for others.
- **Five islands** (Cloudhaven 1, Lantern Woods 10, Glass Desert 20, Thunder Peaks 30, Eclipse Citadel 40), each with a level gate, trainer, enemies, mini-bosses and a final boss that always drops a fruit.
- **Levels 1–50** at launch, health per level via Class Designer, persistent progress.
- **PvP** in the Sun Arena and an open zone on the Citadel; Glory gives cosmetics, never power.
- **Visual style "Starlit Storybook"**: chunky rounded shapes, flat cel shading, Night Plum outlines, signature *star core* + *shard sparks* motif.
- **Completely free**, no shop, and no dark patterns (see Implementation Decisions).

## User Stories

### Core powers
1. As a player, I want to eat a Skyfruit I find, so that I gain its superpower on my fruit key.
2. As a player, I want only one fruit active at a time, so that my choice of fruit matters.
3. As a player, I want every fruit to have a clear downside, so that no fruit is always best.
4. As a player, I want to recognise which fruit hit me by its colour, so that PvP is readable.
5. As a player, I want a satisfying hit (flash, sound, screen kick, shockwave), so that powers feel good.
6. As a player, I want a visible cooldown on the HUD, so that I know when I can use my power again.

### Fruit progression
7. As a player, I want to upgrade a fruit from ★1 to ★5 with Star Essence, so that my favourite fruit grows with me.
8. As a player, I want a duplicate fruit to turn into Star Essence (5 Common → 50 Mythic), so that every find is useful.
9. As a player, I want ★3 to unlock my fruit's Ascension, so that I have a milestone to reach.
10. As a player, I want ★5 to give an extra super move and a gold aura edge, so that mastery is visible.
11. As a player, I want to store unused fruits in a Fruit Vault and swap them at a Star Shrine without losing stars, so that experimenting is not punished.
12. As a player, I want to release a fruit so that someone else can pick it up.
13. As a collector, I want a rare shiny variant of fruits, so that I have something to hunt for.

### Aura and Ascension
14. As a player, I want an Aura bar that fills when I deal damage, so that fighting well is rewarded.
15. As a player, I want to trigger Ascension with full Aura and go through Glow, Surge and Nova, so that I feel a transformation.
16. As a PvP player, I want to see who is ascended by their aura colour, so that I can react.

### Fighting Styles
17. As a player, I want to learn Fighting Styles from trainers on the islands, so that exploring unlocks new ways to fight.
18. As a player, I want techniques 1, 2 and 3 to unlock at mastery levels 1, 10 and 25, so that using a style makes it stronger.
19. As a player, I want my technique trails to take on my fruit colour when my Aura is full, so that fruit and style feel connected.

### World and progression
20. As a new player, I want to start on Cloudhaven with a village, harbour, Dojo and Skyfruit tree, so that I learn the game calmly.
21. As a player, I want islands to unlock at levels 10/20/30/40 and travel by airship, so that I always have a next goal.
22. As a player, I want Common fruits to regrow under trees every 20 minutes, so that there is always something to pick up.
23. As a player, I want every island's final boss to always drop a fruit, rarer the higher the island, so that bosses are worth it.
24. As a player, I want boss drop odds shown and a guaranteed fruit after 20 kills of the same boss, so that rewards are fair.
25. As a player, I want XP from enemies and a fair fixed XP curve from level 1 to 50, so that progress feels steady.
26. As a player, I want more health or shield per level and a title every 10 levels, so that I feel growth.
27. As a player, I want my level, XP, fruits, stars, vault and mastery saved, so that I can rejoin without losing progress.
28. As a player, I want every boss attack telegraphed at least 0.6 s ahead, so that I can learn to dodge.
29. As a player, I want boss title cards, so that boss fights feel like anime episodes.
30. As a player, I want to find chests, puzzles and secret caves, so that there is something new every few minutes.

### PvP
31. As a PvP player, I want a separate Sun Arena, so that new players are not ganked while levelling.
32. As a PvP player, I want to earn Glory for titles and aura colours (not power), so that PvP stays fair.
33. As a PvP player, I want leaderboards only in the arena, reset every season.

### Endless play (post-launch)
34. As a max-level player, I want Starborn rebirth (+3% XP and a new aura colour, up to 10 times), so that replaying is rewarded.
35. As a player, I want a Wandering Star world boss every hour on a random island, so that I team up with strangers.
36. As a player, I want weekend events (Double XP, Fruit Rain, Boss Rush), so that there is variety.
37. As a collector, I want a Skyfruit Codex that fills as I play, so that I have a calm long-term goal.
38. As a group of friends, I want Crews with an airship flag and shared goals, so that we play together.
39. As a returning player, I want a stacking login bonus and a rested XP bonus, so that taking a break is never punished.
40. As a player, I want a new island, level cap +10 and 2–4 new fruits each season.

### Platforms
41. As a mobile or controller player, I want power and technique inputs that work well on my device.
42. As a mobile player, I want effects scaled down so the game runs smoothly.

## Implementation Decisions

### Input and power runtime
- Inputs: 5 **Input Trigger** devices: 1 fruit power, 1 Ascension, 3 style technique slots. Verse decides what runs from the player's active fruit, style and mastery.
- A single **Verse power manager** owns per-player state: active fruit, cooldowns, stars, Aura. Each fruit is a module implementing a common interface (`Activate`, `ActivateAscension`, `OnStarChanged`), so new fruits plug in without touching the manager.
- Every power follows: key press → manager checks fruit/cooldown/stars/Aura → wind-up (NS_StarBurst at hand/chest + sound, 0.1–0.3 s) → release (gameplay: TeleportTo, Heal, SetShield, PutInStasis, damage checks; main Niagara or moved prop/device) → feedback (hit flash, sound, Post Process pulse, HUD cooldown) → clean-up (pooled props hidden).
- Damage is done with circle/cone checks in Verse against enemy positions, or a short-lived Damage Volume / Explosive Device moved to the impact point.

### Persistence
- One persistable `weak_map(player, player_save)` with: level, XP, active fruit, Fruit Vault, stars per fruit, Star Essence, style mastery, unlocked styles, Glory. Later: Star Marks, Codex. Schema must be versioned so later seasons can add fields.

### Progression rules
- Star costs: ★2 10, ★3 25, ★4 50, ★5 100 Star Essence. ★2 = +20% damage/range, ★3 = Ascension, ★4 = −25% cooldown, ★5 = extra super move + gold aura edge.
- Duplicate fruit → Star Essence: Common 5 … Mythic 50.
- Health per level via **Class Designer** classes per level band.
- Island gates: Barrier off for players at or above the island level; travel by Teleporter dressed as the airship.
- Common fruits respawn under trees every 20 min. Rare+ from bosses, secret caves, world events. Bosses show odds; pity at 20 kills.

### Fruits (launch set)
| Fruit | Power | Ascension | Downside | Rarity | Build |
|---|---|---|---|---|---|
| Tickberry | Rewind 3 s (position + health) | 10 s: lethal hits rewind you | 20 s cooldown | Mythic | Easy |
| Cometcherry | Charged comet beam | Comet Rain: 5 impacts | Stand still while charging | Mythic | Hard |
| Galepear | 15 m air jump + glide | 12 s faster glide, landing shockwaves | Low damage | Legendary | Easy |
| Cloudberry | Cloud platform: walk on air | Ride a cloud 15 s | Clouds vanish after 5 s | Legendary | Medium |
| Lanternlychee | 2 spirit lanterns shoot enemies | 5 lanterns | Lanterns destructible | Legendary | Medium |
| Orbit Olive | 3 star orbs hit nearby enemies | Orbs fire outward | Short range | Legendary | Medium |
| Huntmelon | Mark enemy through walls | Blink behind marked 3× | You are visible too | Rare | Easy |
| Shellnut | Shield self + allies | Team +100 shield | No attack | Rare | Easy |
| Echoquince | Sonar reveal 40 m | Freeze nearby 1.5 s | Reveals you too | Rare | Medium |
| Hazeplum | 2 s invisible + decoy | 3 running decoys | No shield 2 s after | Rare | Medium |
| Anchor Apricot | Anchor slows enemies | You + allies blink to anchor | Anchor destructible | Rare | Medium |
| Slamelon | Air ground-slam shockwave | Meteor slam | Air only | Rare | Medium |
| Kinetic Kumquat | Lift + smash an enemy | Lift all within 8 m | Stand still while lifting | Rare | Medium |
| Bloomfig | Healing flower circle | Roots slow enemies 10 m, you heal | Low damage | Uncommon | Easy |
| Hookgrape | Hook pulls enemy to you | Hook 3 at once | Miss = 8 s cooldown | Uncommon | Medium |
| Snarepeach | 3 traps hold 1.5 s | Field of traps | Traps visible | Uncommon | Medium |
| Drainberry | 15% lifesteal | 50% for 10 s | Lower max health | Uncommon | Medium |
| Furylime | More damage at low health | Fury: 2× damage 10 s | No healing in Fury | Uncommon | Medium |
| Tankerine | −30% damage taken, taunt bosses | Fortress: no knockback, team shield | Slower movement | Uncommon | Medium |
| Reflect Feijoa | 1.5 s reflect shield | 5 s reflect for you + allies | Long cooldown | Uncommon | Medium |
| Rushmango | +80% speed 5 s, knock enemies away | 10 s + afterimages | Less shield | Common | Easy |
| Seedstorm Pomegranate | Seed shotgun burst | Seed rain 10 m | Short range | Common | Medium |
| Blink Guava | Teleport 10 m, 2 charges | 5 charges, each explodes | Can blink into danger | Common | Medium |
| Hopplum | 20 m super jump + landing shockwave | Unlimited jumps 8 s | Low air damage | Common | Medium |

Per-fruit looks, core colours and VFX are specified in the Art & VFX Bible and copied into each fruit's issue.

### Fighting Styles
| Style | UEFN weapon | T1 / T2 / T3 | Trainer |
|---|---|---|---|
| Skyblade | Typhoon Blade | Dash Cut / Crescent Wave / Falling Petal | Cloudhaven Dojo |
| Kinetic Edge | Kinetic Blade | Rush / Counter Stance / Whirlwind | Lantern Woods |
| Stone Palm | Nitro Fists | Palm Push / Rising Fist / Mountain Breaker | Glass Desert |
| Wind Step | Nitro Fists | Flurry / Sidestep / Cyclone Kick | Thunder Peaks |
| Titan Hammer | Shockwave Hammer | Leap Strike / Ground Wave / Earthsplitter | Thunder Peaks |
| Starbow | Fortnite bows | Volley / Pin Shot / Rain of Arrows | Lantern Woods |

Weapons are granted through Item Granter; check each exists in the current UEFN item list (Kinetic Blade is missing in some versions). Styles use neutral effects (wind, stone, light); at full Aura, trail edges take the fruit's core colour. At T3 unlock trails gain an extra layer.

### Islands and bosses
| Island | Level | Final boss |
|---|---|---|
| Cloudhaven | 1 | Captain Rust (mechanical sky pirate) |
| Lantern Woods | 10 | The Moss King (living tree) |
| Glass Desert | 20 | Sirra the Mirror Witch |
| Thunder Peaks | 30 | The Stormwyrm |
| Eclipse Citadel | 40 | The Eclipse Lord (3 phases) + Sun Arena PvP |

Islands are small and reuse assets (memory budget). Keep them near the world origin (known SpawnParticleSystem visibility bug far from origin). Sword enemies get their own Verse attack (Guard Spawners handle melee poorly).

### Art & VFX pipeline
- Palette and style rules per the Art Bible (Night Plum #2A1E3A outlines, violet-tinted shadows, star core Starwhite #FFFBEA, Spark Gold #FFE066, Eclipse Ink/Crimson for enemies).
- Rarity: halo colour + an extra shape layer per rarity (colour-blind friendly).
- **8 shared Niagara templates**: NS_StarBurst, NS_Ribbon, NS_Beam, NS_GroundRing, NS_Motes, NS_Aura, NS_Dust, NS_Mist. If Verse cannot set user parameters, duplicate per colour.
- **4 master materials**: M_Fruit, M_Shield, M_GroundFX, M_Dissolve.
- Fruit meshes < 1,500 tris, one material instance each.
- Budgets: < 300 particles per power (PC/console), < 80 on mobile with ribbons off/short; effects < 1.5 s except auras/zones; max 8 full auras on screen.

### Fair-play rules (non-negotiable)
No shop, no V-Bucks, no paid items. No reset-on-miss login streaks, no 24-hour-only items, no energy timers, no offline punishment, no hidden odds, no grind walls, leaderboards only in PvP and reset per season. Every new feature is checked against this list.

### Originality rule
Before any name, look or move ships: "Would a fan of an existing series say *that's just X*?" If yes, change it.

## Testing Decisions
- Every issue ends in something **playtestable in a UEFN session**; acceptance criteria are written as things you can see or do in-game.
- Test the behaviour, not the Verse internals: e.g. "after rejoining, my ★3 Galepear is still equipped".
- Pure logic (star costs, Essence for duplicates, XP curve, pity counter, cooldown math) lives in small Verse functions that can be checked with a debug test device that prints results in a session.
- Test **rejoin** for every persistence change.
- Test on **mobile and controller early** (Input Triggers are weaker there) and again before publish on PC, console and mobile.
- A playtest round with 2–3 friends after Cloudhaven is complete, before building islands 2–5.

## Out of Scope
- Any monetisation (shop, V-Bucks, paid boosts). If ever added, Epic's in-island monetisation rules apply first.
- Custom melee weapon models (UEFN has no melee designer).
- True free flight (glide, air jumps and vents only).
- Custom player animations beyond what UEFN allows; feel comes from VFX, sound and title cards.
- Post-launch features (Starborn, shiny fruits, world bosses, events, Codex, Crews, seasons) are tracked as `post-launch` issues and not required for v1.

## Further Notes
- All in-game names and text are in English.
- Verse APIs change between UEFN versions: check function names in the current docs before building each slice.
- Known forum issues: SpawnParticleSystem not visible far from origin; custom Niagara in VFX Spawner not reappearing after respawn; World Position Offset not applied after SetMaterial.
