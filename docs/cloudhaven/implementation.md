# Building Cloudhaven's quests in UEFN

How to turn [main_quest.md](main_quest.md), [side_quests.md](side_quests.md) and [npcs.md](npcs.md) into devices and Verse. Verse APIs change between UEFN versions (PRD note): check every device and function name against the current docs before building a slice.

Relevant Epic docs:
- [Conversation device](https://dev.epicgames.com/documentation/en-us/fortnite/using-the-conversation-device-in-unreal-editor-for-fortnite) and [creating conversations](https://dev.epicgames.com/documentation/en-us/uefn/creating-conversations-in-unreal-editor-for-fortnite)
- [Conversation device design examples](https://dev.epicgames.com/documentation/en-us/fortnite/conversation-device-design-examples)

## Device per job

| Job | Device / system | Notes |
|---|---|---|
| NPC bodies | NPC Spawner + Character definitions | Townsfolk are stationary or walk short patrols; give each a fixed spot per story stage (before / after Rust) |
| Dialogue | **Conversation device**, one conversation asset per NPC | Branch on quest flags (see below). Keep every line ≤ 2 phone lines |
| Quest objectives on screen | Tracker device per active objective, or a Verse-driven HUD (fits the existing `Content/Powers/hud_*.verse` style) | The Logbook from the prologue is the in-world name for this tracker |
| Story beats | HUD Message device + camera + title cards (issue #49) | No long cutscenes; 5–10 s beats the player can skip |
| Switches, valves, mirrors, chains | Button devices + Prop Mover / prop rotation in Verse | Mirror puzzle: each button rotates its stand 45° |
| Enemies | Guard Spawners for grunts/scouts; custom Verse attack for sword users (Aiko, PRD note) | Bots and bruisers: Creature/Guard spawners dressed in copper |
| Mini-bosses and Rust | Verse boss controller, telegraphs as ground decals in Eclipse Crimson ≥ 0.6 s | Reuse one controller with per-boss attack tables (Grit's chain sweep is Rust's swipe, slower) |
| Fishing (S10) | Fishing rods + fishing zone devices | Check the current device list for fishing zones and custom catch tables |
| Collectibles (charms, petals, seed bags) | Collectible Object device or Item Spawner + trigger | Per player |
| Rewards | Item Granter (weapons, heal items), Verse calls into `power_manager` for Star Essence and fruit | Fruit always through the existing pickup flow (issue #4) |
| Areas that change after Rust | Prop visibility groups (hide/show) toggled by the `island_freed` flag | Festival lanterns, full stalls, lit fox eyes, Rust slumped at the helm |
| Fast travel | Teleporters at Fox Gate, Lighthouse, Dry Dock, Summit | Unlock per player by flag |

## Save data (extends `player_save`, issue #7)

The PRD asks for a versioned save schema. Proposal for the quest part, as one sub-struct so later islands add their own:

```verse
# Sketch only, names to be checked against the current persistence docs.
cloudhaven_progress := class<final><persistable>:
    Version : int = 1
    MainStage : int = 0          # 0 prologue … 9 epilogue done (table below)
    CompassPieces : int = 0      # bit flags: 1 Needle, 2 Lens, 4 Gear, 8 Casing
    SideQuests : []int = array{} # one int per side quest S1..S15: 0 locked, 1 offered, 2 busy, 3 done
    SideCounters : []int = array{} # charms found, ingredients, lamps, scarecrows, ...
    Flags : int = 0              # bit flags, see below
    BestTimes : []float = array{} # S6 trials, S15 roof run (seconds; 0 = none)
    RustKills : int = 0          # also feeds the boss pity counter (issue #48)
```

### MainStage values
| Value | Meaning |
|---|---|
| 0 | Prologue running |
| 1 | Chapter 1 (tree, first fruit, shrine) |
| 2 | Chapter 2 (Dojo) |
| 3 | Hunt for the crew (chapters 3–6, tracked by `CompassPieces`) |
| 4 | Chapter 7 (assemble compass, lift fog) |
| 5 | Chapter 8 (cloud path 2 open, Rust not defeated) |
| 6 | Rust defeated, epilogue not finished |
| 7 | Epilogue done: island free |

### Flags
| Bit | Flag |
|---|---|
| 1 | Kettle recruited |
| 2 | Fox Den opened (S1) |
| 4 | Vault fruit chosen (Ch.6) |
| 8 | Dandelion repaired (S14) |
| 16 | Captain's Bell hung (S5) |
| 32–128 | Fast travel: Fox Gate, Lighthouse, Dry Dock, Summit |

**Co-op rule:** progress is per player. If a group has mixed progress, world changes (fog, festival) follow the **host-independent** rule: an area shows its *freed* state only to players who freed it, when the tech allows per-player visibility; otherwise it shows the state of the most-progressed player in the session and nobody loses rewards (late players still get their objective credit by talking to the NPC).

Test **rejoin** after every chapter (PRD testing rule): leave mid-chapter, rejoin, objective and pieces are still there.

## Conversation branching pattern

Every NPC conversation starts with one check node, in this order:
1. Is a quest of this NPC **ready to turn in**? → Done lines, give reward.
2. Is a quest **in progress**? → Busy line (with counter if there is one).
3. Is a quest **available**? → Offer line with 2 choices: *"I'll do it."* / *"Not now."* (Not now just closes; the offer stays.)
4. `MainStage ≥ 7`? → Free lines.
5. Else → one random Idle line.

Kitsu does not use the Conversation device: Kitsu speaks through short HUD lines from Verse, triggered by proximity volumes (secrets) and timers (stuck on a puzzle ≥ 2 min, idle ≥ 60 s), max one line per 30 s so it never nags.

## Build order (each step playtestable)

| Step | Content | Depends on issues |
|---|---|---|
| 1 | Prologue + Tomo + Logbook tracker | #1, #47 harbour |
| 2 | Chapter 1: tree climb, first fruit, Sora | #4, #5, #6 |
| 3 | Chapter 2: Dojo, Kaze, Wanted Board, Bounty Board | #10, #45 |
| 4 | Boss controller + Bosun Grit (chapter 3) | #45, #49 |
| 5 | Chapter 4 (lighthouse + mirror puzzle) and chapter 5 (dry dock) | 4 |
| 6 | Chapter 6 Rustworks (dungeon) | 4, 5 |
| 7 | Chapter 7 + cloud path 2 reveal | 6 |
| 8 | Captain Rust (chapter 8) + loot + epilogue | #48, #49, #50 |
| 9 | Side quests, cheapest first: S2, S10, S11, S8, S9, S12, S1, S3, S6, S7, S13, S4, S5, S14, S15 | per quest |
| 10 | Playtest with 2–3 friends | #51 |

## Playtest checklist for this content

- [ ] A new player reaches the Dojo in under 10 minutes without asking where to go.
- [ ] Every telegraph in every boss fight is ≥ 0.6 s and readable on mobile.
- [ ] Grit, Wren, Kettle and Moll are each beatable solo at their suggested level with a Common fruit.
- [ ] Rust takes ~4–6 min solo at level 9, ~2–3 min with 3 players.
- [ ] Nothing is missable: after the epilogue, every side quest can still be started and finished.
- [ ] No dialogue line is longer than 2 lines on a phone screen.
- [ ] Rejoin mid-chapter keeps objective progress and Compass pieces.
- [ ] Main quest + about half the side quests brings a player to level 10.
- [ ] Every name passes the originality check (issue #63).
