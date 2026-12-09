# Wiring Cloudhaven's quests and dialogue in UEFN

The quests and NPC lines from [main_quest.md](main_quest.md), [side_quests.md](side_quests.md) and [npcs.md](npcs.md) now exist as Verse in `Content/Quests/`. Nothing in it needs a Conversation asset, a conversation graph or a click menu: NPCs get an interact prompt, their lines appear in a dialogue box on the HUD, and the quest tracker sits on the right edge of the screen, below Fortnite's minimap and player counter. It follows the Star Shrine's pattern (`Content/Powers/star_shrine.verse`): Button devices with prompts, results on the HUD.

> **Not compiled yet.** This code was written in the cloud, where there is no UEFN. Build Verse first and fix what the compiler reports before placing devices. The places most likely to need a fix are listed under "Check at first compile".

## Files

| File | What it is |
|---|---|
| `quest_types.verse` | Data shapes: `dialog_line`, `quest_step`, `quest_def`, `npc_def`, the per-player `quest_log`, and `WrapText` |
| `quest_hud.verse` | The dialogue box (lower middle) and the quest tracker (right edge) |
| `quest_manager.verse` | `quest_manager_device`: per-player progress, rewards, which line an NPC says |
| `quest_devices.verse` | `npc_talk_device`, `quest_objective_device`, `quest_reaction_device`, `kitsu_hint_device` |
| `cloudhaven_quests.verse` | The data: 10 main-quest chapters, 18 side quests (Aiko's three duels and the Skyfin count separately), 3 repeatable bounties |
| `cloudhaven_npcs.verse` | The data: greeting, idle and after-Rust lines for 22 NPC ids |

## How it plays

- Walk up to an NPC: the prompt reads **"Talk to Tomo"**. Press it: Tomo's lines appear in the dialogue box, one after another, timed by their length. Press the prompt again to skip to the next line. The player can keep walking; nothing takes over the controls.
- What an NPC says is decided in this order: a running quest is waiting for a talk with them, then they have a new quest to give, then a quest of theirs is running, then a first greeting, then a random idle line (or an after-Rust line once Captain Rust is defeated).
- Quests are accepted by talking: there is no "accept / decline" choice. Every quest stays available forever, so nothing is lost by taking it.
- A toast announces a new quest and a finished quest with its rewards. Star Essence is added through the power manager.
- The tracker shows the quest the player last worked on, with a counter where there is one. A newly given side quest does not take the tracker away from a running chapter; it shows once the player makes progress on it ("Break the chains on the windmills 2/4").
- Kitsu speaks through the same dialogue box, from trigger zones, at most once every 30 seconds, and only after the player has met Kitsu at the Fox Gate.

## What to place

**Keep the Verse devices out of the way.** `quest_manager_device`, `npc_talk_device`, `quest_objective_device`, `quest_reaction_device` and `kitsu_hint_device` show in game as white console boxes with collision. Put every one of them about 6 m under the ground below the thing it belongs to (or anywhere out of sight); they work from there. Only the Button, Trigger and Guard Spawner they link to need to be at the right spot. Keep Buttons clear of rocks and walls: a Button that sits partly inside geometry shows no prompt. A newly placed Button has an Interaction Radius of 0 and then shows no prompt either: set it to 2.5 m and turn Visible In Game off. Place Triggers at walking height, where the player's body passes through them.

### Once

1. One **quest_manager_device** (suggested name `Quest_Manager`, folder `Cloudhaven/Quests`). Set `PowerManager` to the existing power manager.

### Per NPC (16 are already placed)

For each `NPC_<name>` spawner:

1. Place a **Button device** at the NPC's feet (`Btn_Talk_<name>`). Interact radius about 2.5 m, visible in game off.
2. Place an **npc_talk_device** (`Talk_<name>`) and set `QuestManager`, `TalkButton`, `NpcId` and `DisplayName` from the table.

The existing `Conv_<name>` Conversation devices are not used by this code. They can stay unlinked or be deleted.

| NpcId | DisplayName | Notes |
|---|---|---|
| `tomo` | Harbourmaster Tomo | |
| `haru` | Elder Haru | |
| `pip` | Pip | |
| `momo` | Auntie Momo | |
| `sora` | Shrine Keeper Sora | next to the Star Shrine, not on top of its three prompts |
| `fumi` | Fumi | |
| `kaze` | Master Kaze | |
| `aiko` | Aiko | |
| `saburo` | Clerk Saburo | gives the bounties |
| `hiro` | Farmer Hiro | |
| `mei` | Mei | |
| `gen` | Old Gen | |
| `taku` | Brother Taku | |
| `yuna` | Yuna | at the tree in the forest where the petal trail ends |
| `yuna_note` | Yuna's note | a note on a table at Yuna's camp; set `IsSign` on |
| `isao` | Keeper Isao | |
| `nell` | Nell | |
| `kettle` | Kettle | appears after his boss fight |
| `grit`, `wren`, `moll`, `rust` | Grit, Wren, Moll, Captain Rust | optional talk spots after their fights; they only have a line or two |

**Looks without Character Definitions.** The spawners have no look because the project has no NPC Character Definition assets, and those can only be made in the editor by hand. Two ways forward: create one definition per NPC in the Content Browser (type "NPC Character Definition", pick a character and the "no behaviour"/idle option) and assign it to the spawner, or use a **Character device** per NPC as a stand-in, which shows a Fortnite character with an idle animation and needs no asset. The talk prompt comes from the Button either way, so the quest code works with both.

### Objectives

Each objective is one **quest_objective_device** with `QuestManager` and `ObjectiveId` set, linked to one source:

- **Button**: an interact prompt. Set `PromptText`, and `HoldSeconds` where the doc asks for a hold.
- **Zone**: a Trigger device the player walks into (set it to trigger on players, unlimited times, not visible in game).
- **Guards**: a Guard Spawner; every guard a player defeats counts.

Give each device of a counted set its own `UniqueKey` (for example `mill_1` to `mill_4`), so every one counts once per player. Leave the key empty for enemies.

#### Main quest

| ObjectiveId | Count | Source | Where and what |
|---|---|---|---|
| `pro_pier` | 1 | Zone | On Pier 3 next to the crashed *Dandelion* |
| `pro_rope` | 3 | Button, keys `rope_1..3` | Three mooring ropes on Pier 3, prompt "Untangle the rope" |
| `pro_deckhand` | 1 | Guards | One weak deckhand bot on the pier |
| `ch1_gate` | 1 | Zone | Under the Harbour Gate between the fox statues (Kitsu's first lines play here) |
| `ch1_fruit` | – | none | Done by itself when the player has a Skyfruit: place a `fruit_pickup_device` (Rushmango) in the Skyfruit tree |
| `ch1_dummy` | 3 | Button, keys `dummy_1..3` | Three straw dummies in Market Square, prompt "Hit the dummy" (or a Zone around each; see the note below) |
| `ch2_grunts` | 2 | Guards | Two Eclipse grunts halfway up the Dojo stairs |
| `ch2_talisman` | 5 | Button, keys `talisman_1..5` | Five paper talismans on the Dojo terrace, prompt "Cut the talisman" |
| `ch2_board` | 1 | Button | Wanted Board at the foot of the Dojo stairs, prompt "Read the Wanted Board" |
| `ch3_mill` | 4 | Button, keys `mill_1..4` | Chain lock on each windmill, prompt "Break the chain", hold 1.5 s; link the chain prop to `HideWhenUsed` |
| `ch3_barn` | 1 | Button | Big barn door, prompt "Open the barn" |
| `ch3_grit` | 1 | Guards | Bosun Grit's spawner at the threshing yard |
| `ch4_note` | 1 | Button | Note on the table in Isao's cottage, prompt "Read the note" |
| `ch4_stairs` | 1 | Zone | Top of the hidden cliff stairs |
| `ch4_isao` | 1 | Button | Isao in the lamp room, prompt "Untie Keeper Isao", hold 1 s |
| `ch4_lens` | 1 | Button | Until the mirror puzzle is built: a lever at the great lens, prompt "Turn the lens". Later the puzzle reports this id |
| `ch4_wren` | 1 | Guards | Lookout Wren's spawner on the balcony |
| `ch5_gun` | 3 | Button, keys `gun_1..3` | Each ground-gun, prompt "Sabotage the gun", hold 3 s |
| `ch5_valve` | 1 | Button | Main boiler valve, prompt "Shut the valve", hold 1 s |
| `ch5_kettle` | 1 | Guards | Kettle's spawner in the ship cradle |
| `ch6_enter` | 1 | Zone | Just inside the Rustworks entrance on the lake shore |
| `ch6_ledger` | 1 | Button | Until the crate puzzle is built: the gate lever in the Ledger Hall, prompt "Open the gate" |
| `ch6_moll` | 1 | Guards | Quartermaster Moll's spawner in the vault |
| `ch6_vault` | 1 | Button | A crate in the vault, prompt "Take a Skyfruit" (put a fruit pickup next to it) |
| `ch7_lens` | 1 | Button | The great lens at the lighthouse, prompt "Turn the lens to full power" |
| `ch8_path` | 1 | Zone | Start of cloud path 2 at the rim |
| `ch8_board` | 1 | Zone | Main deck of the Rattlewing |
| `ch8_rust` | 1 | Guards | Captain Rust's spawner |
| `epi_vell` | 1 | Zone | Sky Harbour, at the land end of the piers |

Note on `ch1_dummy`: the doc says "try your fruit power on the dummies". The quest code cannot see a fruit power hitting a prop yet, so a prompt or a zone stands in for it. When the powers get a public "hit" hook, a small device can report `ch1_dummy` from there.

#### Side quests

| ObjectiveId | Count | Source | Where and what |
|---|---|---|---|
| `s1_charm` | 7 | Button, keys `charm_1..7` | The seven hiding places in side_quests.md S1, prompt "Take the fox charm" |
| `s1_den` | 1 | Zone | Inside the Fox Den behind the lower Cloudpeak waterfall |
| `s2_rock` | 1 | Zone | On Kite Rock at the end of cloud path 1 |
| `s2_scouts` | 2 | Guards | Two Eclipse scouts on Kite Rock |
| `s2_take` | 1 | Button | The kite in the dead tree, prompt "Take the kite" |
| `s3_ingredient` | 6 | Button, keys `salt`, `flour`, `trout`, `honey`, `herbs`, `kettle` | Pier ropes, Hiro's mill, Gen's hut, forest beehive, lighthouse cliff stairs, Kettle's workbench |
| `s4_delivery` | 6 | Button, keys `float`, `fan`, `drum`, `compass`, `banner`, `seeds` | At Gen's hut, the tea house, Pip, Tomo, the Dojo, Hiro's barn, prompt "Hand over the ..." |
| `s5_hang` | 1 | Button | Harbour arch, prompt "Hang the Captain's Bell", hold 1 s |
| `s6_trial` | 3 | Button or Zone, keys `wind`, `stone`, `water` | The end of each Dojo trial |
| `s7_win1`, `s7_win2`, `s7_win3` | 1 each | Guards | Aiko's duels behind the Dojo: one spawner per duel, each with its own objective device |
| `s8_fake` | 5 | Guards | Five disguised scouts in the fields, one spawner each or one spawner with five guards |
| `s9_terrace` | 5 | Button, keys `terrace_1..5` | Seed baskets on the high terraces, prompt "Sow the seeds" |
| `s10_fish` | 3 | Button, keys `mistfin`, `blushcarp`, `eel` | Until fishing is built: three fishing spots, prompt "Cast your line", hold 3 s |
| `s10_skyfin_catch` | 1 | Button | Under the waterfall splash, hold 5 s |
| `s11_chime` | 3 | Button, keys `chime_1..3` | Above the upper falls, on the ledge, on the summit, prompt "Ring the chime" |
| `s12_petal` | 8 | Zone, keys `petal_1..8` | Glowing petals from Yuna's camp to her tree |
| `s12_bruiser` | 1 | Guards | The Rust Bruiser under Yuna's tree |
| `s13_lamp` | 3 | Button, keys `kite_rock`, `starfall`, `rattlewing` | The guide lamp on each islet, prompt "Light the lamp" |
| `s14_part` | 3 | Button, keys `sailcloth`, `mast`, `crystal` | Momo's stall, the fallen Galewood tree, Starfall Islet |
| `s14_core` | 5 | Guards | Every deckhand-bot and bruiser spawner on the island can carry a second objective device with this id |
| `s15_finish` | 1 | Zone | The landing on Starfall Islet |
| `kill_grunt`, `kill_bot`, `kill_bruiser` | – | Guards | Bounties: add an objective device with this id to every grunt, deckhand and bruiser spawner |

A Guard Spawner can feed several objective devices at once (for example a deckhand spawner with `s14_core` and `kill_bot`). A report that no running quest needs is ignored.

### Reactions

A **quest_reaction_device** does something when a quest moves on. Set `Key` and link an Item Granter, a Trigger to chain other devices, and props to show or hide.

| Key | Reaction |
|---|---|
| `step:mq_ch2:3` | Grant the Typhoon Blade for the talisman trial |
| `done:mq_ch2` | Grant the Typhoon Blade for good (Skyblade learned) |
| `done:mq_ch3` | Show the turning windmill sails, hide the chains |
| `done:mq_ch6` | Show full stalls in the Fruit Market |
| `step:mq_ch7:3` | Hide the fog bank, show the Rattlewing and cloud path 2 |
| `done:mq_ch8` | Show the lit fox eyes, festival lanterns and blossoms; hide the Eclipse banners |
| `done:s3_market` | Grant Momo's Rice Balls |
| `done:s8_scarecrows` | Chain to a fruit pickup behind Hiro's barn |
| `done:s12_herbalist` | Grant Yuna's Moss Tonic |

World changes from a reaction are for everyone in the session, shown the first time any player reaches the key. Quest progress itself is per player.

The key `start:mq_prologue` fires as soon as a player joins, which can be before a reaction device is listening: do not hang anything on it.

### Kitsu

A **kitsu_hint_device** per hint: a Trigger zone and a line. Suggested first set:

| Where | HintText | OnlyDuringQuest | DelaySeconds | SilentAfterQuest |
|---|---|---|---|---|
| Near each fox charm | My ears are fizzing. Something's hidden close by! | `s1_fox_eyes` | 0 | `s1_fox_eyes` |
| Ivy at Isao's cottage | This ivy smells like stairs. Can ivy smell like stairs? It does. | `mq_ch4` | 0 | `mq_ch4` |
| Lighthouse balcony | What if the light has to bounce off every mirror, not just one? | `mq_ch4` | 120 | `mq_ch4` |
| Ledger Hall | The ledger on the lectern. Moll writes everything down. Even the important things. | `mq_ch6` | 120 | `mq_ch6` |
| Cracked wall in the Rustworks | That wall sounds hollow. Walls shouldn't sound like anything. | | 0 | |

## First test (about 10 minutes)

Build only this and playtest before wiring the rest:

1. `Quest_Manager`, plus talk devices for Tomo, Haru and Sora.
2. Objectives `pro_pier` (Zone), `pro_rope` ×3 (Buttons), `pro_deckhand` (a Guard Spawner, or a Button as a stand-in), `ch1_gate` (Zone), `ch1_dummy` ×3 (Buttons).
3. A Rushmango fruit pickup in the tree.

Expected in the session:

- On joining: toast "New chapter / Shot Down", the tracker shows "CHAPTER, Shot Down, Jump from the wreck to the pier", and the Logbook line appears in the dialogue box.
- Entering the pier zone moves the tracker to "Talk to the Harbourmaster". Talking to Tomo plays two lines, and pressing the prompt during a line skips it.
- The rope counter runs 1/3, 2/3, then moves on. Pressing the same rope twice counts once.
- After the second talk with Tomo: toast "Shot Down complete, +20 XP", then "New chapter / The Tree Without Fruit".
- At the gate zone Kitsu speaks. Eating the fruit moves the quest on within a second without pressing anything.
- After Sora: +10 Star Essence on the stat chip and the chapter "Wind on the Hill" starts.
- Talking to Tomo with nothing to say gives a random idle line.
- The log shows `[Quests]` lines for every step (`DebugLog` on the manager).

## Check at first compile

Written against the patterns already in the repo, but never compiled. In order of risk:

0. **Names to avoid in Verse here.** `Quests` (the module), `Log` and `Last` clash with existing identifiers; the first build caught these and they are renamed.
1. **Module access.** `Content/Quests` is a new Verse module that uses `Content/Powers` (`using { /slappy_salah@fortnite.com/skyfruitsaga/Powers }`) for `power_manager_device`, `PanelText`, `OutlinedText`, `HudText`, `ToOpacity` and the palette colours. If the compiler refuses that access, the quick fix is to move the six files into `Content/Powers` and delete that `using` line.
2. **`guard_spawner_device.EliminatedEvent`** is used with a `device_ai_interaction_result` whose `Source` is the player who made the elimination. If this UEFN version names it differently, only `OnGuardEliminated` in `quest_devices.verse` changes.
3. **Unlinked devices.** `quest_objective_device` subscribes to its Button, Zone and Guards even when one is left empty, the way `fruit_pickup_device` does with its optional `GhostVFX`. If an unlinked default device errors at runtime, guard each subscription with an `@editable` on/off switch.
4. **Text wrapping.** The dialogue box wraps text itself at 56 characters (`DialogLineChars` in `quest_hud.verse`) into three lines per page. If lines run off the card or look short, change that number.
5. **`ProgressEvent`** is an `event(tuple(agent, string))`; `quest_reaction_device` waits on it in a loop.

## Limits for now

- **Progress is not saved.** Like fruits and Star Essence today, quest progress lives in memory for the session. `quest_log` in `quest_types.verse` holds everything the save system (issue #7) has to store.
- **Quest XP is counted but does not level the player.** There is no level system yet (issue #8). `quest_manager_device.GetQuestXP` returns the total for when it exists.
- **Rewards other than XP and Star Essence** (items, fruits, titles) are not granted by the manager. Items and fruits go through a `quest_reaction_device`; titles are shown in the toast only until a title system exists.
- **Bosses, puzzles, the glide race and fishing are not in this PR.** Their objectives are reported by a stand-in Button or by the boss's Guard Spawner, so the whole story can be played through now and each mechanic swapped in later without touching the quest data.
- **No choices.** Kettle's two-option recruit line from npcs.md became one line.

## Places that were guessed

The world's coordinates are not in the docs, so these are relative to things that already exist in the level:

- **Market Square (Skyfruit tree, Star Shrine, Haru, Pip, Sora).** At the inland end of the market lane that `Art/Town/place_harbour.py` builds from `Harbour_Gate`: walk from the gate along the lane past the three pairs of shops and the square is the open ground just beyond them, about 65 to 75 m inland from the gate. Tree in the middle, Star Shrine on the side away from the lane, Haru at the foot of the tree, Sora beside the shrine. The middle of the Harbour Town dressing is a fine choice if that is where the open ground is.
- **Old Gen.** On the shore of `Lake_Cloudpeak` at its south side, opposite the Cloudpeak waterfall and next to where the river leaves the lake. The lake's radius is 56 m, so about 58 to 60 m south of the lake actor's centre (world −X), on the bank.
- **The Rustworks entrance.** Also on the lake shore, on the west side under the basin's cliff wall, so Gen can see it from his spot.
- **Yuna's camp.** In the forest zone north-east of the lake. `Art/Terrain/Cloudhaven.cs` puts the forest's middle at map pixel (520, 235) and the lake at (425, 372), which is about 405 m north (+X) and 280 m east (+Y) of the lake's centre. The camp sits at the forest's southern edge on the way up from the lake, roughly 300 m north and 250 m east of the lake; Yuna's tree is deeper in, near the forest's middle.
- **Brother Taku.** At the foot of the climb beside the lower waterfall, a short walk from Gen.
