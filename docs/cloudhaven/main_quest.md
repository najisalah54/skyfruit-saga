# Main quest: *The Rust on Cloudhaven*

Island 1 · levels 1–10 · ~60–90 minutes solo for the main path, ~3 hours with all side quests.
NPC lines quoted here are the key story beats; the full dialogue for every NPC is in [npcs.md](npcs.md).

XP values are **relative units** (1 XP unit = one basic Eclipse grunt kill). Issue #8 sets the real XP curve; scale these so that finishing the main quest plus about half the side quests lands the player at level 10, the gate for Lantern Woods.

---

## Prologue: *Shot Down* (level 1)

**Where:** the sky above Cloudhaven → Sky Harbour
**Goal:** teach movement, glide and interacting in under 3 minutes.

1. **Cutscene-lite (camera + HUD text, 10 s):** the *Dandelion*, the player's small airship, sails toward Cloudhaven. A cannon flash from the east cliffs, a hit, the sail tears. HUD: *"Cloudhaven, island of the first Skyfruit tree... and someone does not want visitors."*
2. **Player spawns on the tilted deck** of the *Dandelion*, crash-landed against Pier 3 of the Sky Harbour. Objective: **Jump to the pier** (glide prompt if they fall; a Player Spawner below the pier catches anyone who drops into the cloud sea).
3. **Harbourmaster Tomo Okada** runs over. Objective: **Talk to the Harbourmaster**.
   > **Tomo:** "Skies above, you're alive! That cannon fire came from the old dry dock. Rust's people own it now. Nobody's landed a ship here in three months."
4. Objective: **Help untangle the mooring ropes** (3 interact points on the pier). Teaches the interact button.
5. A **Rust deckhand bot** (weak steam-bot, 1 hit with pickaxe/fists) clanks onto the pier. Objective: **Defeat the deckhand**. Teaches basic attack.
6. Tomo gives the player the **Skysailor's Logbook** (the quest tracker UI).
   > **Tomo:** "Take this. Every sailor who lands here writes in it. Yours has been empty for a while, I think."

**Reward:** 20 XP · Logbook (quest tracker unlocked) · map marker on Market Square
**Builds:** Player Spawner on the wreck deck, Conversation device for Tomo, 3 Button devices, 1 Guard Spawner (deckhand), Tracker device.

---

## Chapter 1: *The Tree Without Fruit* (level 1–2)

**Where:** Fox Gate → Fruit Market → Market Square
**Goal:** introduce the town, the Skyfruit tree, eating a fruit (issue #4) and the Star Shrine (issue #5).

1. Objective: **Enter Harbour Town through the Fox Gate.** The two stone fox statues have lights in their eyes that are out. **Kitsu**, a small cloud-fox spirit only the player can see, appears on the left statue (first meeting; see npcs.md). Kitsu is the hint companion for secrets all game long.
   > **Kitsu:** "Oh! You can see me? Nobody's looked at me properly in ages. The statues went dark when the pirates came. Maybe you're what lights them again."
2. Objective: **Find Elder Haru in Market Square.** On the way, the Fruit Market has empty stalls; **Auntie Momo** shouts a bark (see npcs.md).
3. **Elder Haru** stands by the Skyfruit tree. Its branches are bare except one fruit, high up, that Rust's crew missed.
   > **Haru:** "Every fruit this tree gave us went into Rust's crates. One is left. The tree hides it from them, but not from you, it seems. Climb, Skysailor. A town that cannot protect its tree should at least choose who eats from it."
4. Objective: **Climb the Skyfruit tree** (short platforming on big branches, 3 jumps). Pick up the fruit: a **Common fruit**, fixed as **Rushmango** for the first-time player (fast, easy, readable). Eat it (issue #4 flow).
5. Objective: **Try your fruit power** on the three training straw dummies Haru's grandson **Pip** sets up.
6. Objective: **Visit Shrine Keeper Sora at the Star Shrine.** Sora explains Star Essence, the Vault and releasing fruits (issue #5, #6) and gives 10 Star Essence so the player can do a first ★2 upgrade now or later.
   > **Sora:** "Every fruit carries a piece of the star. Feed it Essence and it remembers more of what it was."

**Reward:** 60 XP · Rushmango (★1) · 10 Star Essence · Kitsu companion · Fox Gate fast-travel point
**Unlocks:** side quests *Lights in the Fox Eyes*, *Pip's Kite*, *The Market Reopens*

---

## Chapter 2: *Wind on the Hill* (level 2–3)

**Where:** Dojo Hill
**Goal:** learn the Skyblade Fighting Style (issue #10) and set up the hunt for the crew.

1. Objective: **Climb to the Dojo.** The stone stairs are blocked halfway by two **Eclipse grunts** (issue #45) "guarding" the hill. First real fight.
2. **Master Kaze** is sitting on the Dojo veranda, eyes closed, completely calm, and has clearly let the grunts be there on purpose.
   > **Kaze:** "You fought your way up instead of walking around. Hm. Brave, or you didn't see the side path. Either way, sit."
3. **Trial of the Leaf:** Kaze throws 5 paper talismans in the air (moving targets). Objective: **Cut 5 talismans with the Typhoon Blade** (granted for the trial). On success, Kaze grants **Skyblade** with **Dash Cut** (T1).
4. Kaze tells the story of Rust and the four lieutenants, and of the **Rust Compass** the four carry pieces of.
   > **Kaze:** "Rust never sets foot here. He sends four hands to do the grabbing. Take all four hands, and the arm has to come looking for you."
5. Objective: **Read the Wanted Board** at the bottom of the Dojo stairs. Four posters: Grit, Wren, Kettle, Moll. Each has a suggested level. This is the chapter hub.

**Reward:** 80 XP · Skyblade style (Dash Cut) · title card "Episode 1: The Skysailor" plays on leaving the Dojo
**Unlocks:** chapters 3–6 in any order · side quest *The Dojo Trials* · Bounty Board

### Suggested order shown on the Wanted Board

| Poster | Area | Suggested level | Why this order |
|---|---|---|---|
| Bosun Grit | Windmill Fields | 3 | Open fields, simple melee boss: teaches dodging telegraphs |
| Lookout Wren | Lighthouse | 5 | Vertical climb + ranged enemy: teaches cover and glide |
| Kettle | Eclipse Dry Dock | 6 | Many enemies, steam hazards: teaches crowd fights |
| Quartermaster Moll | The Rustworks | 7 | Dungeon: puzzle + mini-boss; door needs 2 Compass pieces |

Levels are advice, never a lock (except the Rustworks door, which is a story lock). Enemies in each area are set to its level.

---

## Chapter 3: *The Silent Mills* (suggested level 3)

**Where:** Windmill Fields (west)
**Lieutenant:** Bosun Grit · **Compass piece:** *Needle*

1. **Farmer Hiro** meets the player at the field gate. Grit jammed all four windmills with chains, so no grain is milled and the river mill wheel stands still. Grit's men "collect tax" from every barn.
   > **Hiro:** "He says the chains come off when we pay. Pay what? He took the grain to pay with."
2. Objective: **Break the chains on 4 windmills** (each: 3–4 Eclipse grunts + a chain lock with 3 hit points). As each windmill turns again, its sails light up and a gust pushes the player (a small reward: the gusts become launch vents for the rest of the game).
3. Objective: **Free the farmhands** locked in the big barn (Button device on the barn door, guarded by a *Rust Bruiser*, a tougher steam-bot).
4. When the fourth mill turns, Grit storms out of the grain silo.
   > **Grit:** "WHO started my mills?! Those chains were *art*!"

### Mini-boss: Bosun Grit
- **Look:** wide, short, in a rusted brass diving suit with one round porthole visor, an anchor on a chain as weapon.
- **Arena:** the threshing yard between the silo and the biggest windmill.
- **Health:** ~6× a grunt (solo tuned), +50% per extra player.
- **Attacks** (every telegraph ≥ 0.6 s, Eclipse Crimson ground decal):
  1. **Anchor Slam:** raises the anchor (0.8 s), slams a 4 m circle.
  2. **Chain Sweep:** spins the anchor once around himself, 6 m ring; jump or Dash Cut through it. (A slower preview of Rust's chain swipe.)
  3. **Grain Sack Throw:** below 50% health he throws sacks that burst into a dust cloud (slow, no damage) to hide his next Anchor Slam: teaches watching the crimson ring, not the model.
- **Defeat:** Grit sits down heavily.
  > **Grit:** "Fine. FINE. Take the needle. Captain'll have my bolts for this. You know what he's like when he's angry? No, you don't. You will."

**Reward:** 120 XP · **Compass Needle** · 5 Star Essence · chest in the silo (Common fruit, random) · title card "Episode 2: The Silent Mills" before the fight
**After:** fields are freed; Hiro's side quests unlock (*Scarecrow Watch*, *A Gust for Every Field*).

---

## Chapter 4: *The Light That Hides* (suggested level 5)

**Where:** Cape Lantern Lighthouse (north-west cliffs)
**Lieutenant:** Lookout Wren · **Compass piece:** *Lens*

1. On the cliff path, **Keeper Isao's** cottage is empty and the door is kicked in. A note on the table: *"Gone to fix the lens. If I'm not back, tell no one where the stairs are. — I."* Kitsu sniffs out the hidden **cliff stairs** (secret path behind ivy).
2. Objective: **Climb the cliff stairs.** Wren fires slow, visible **spyglass shots** (glowing crimson trace 0.8 s before the shot) from the top. Teaches using cover: stone pillars along the stairs.
3. Objective: **Free Keeper Isao**, tied up in the lamp room below the top.
   > **Isao:** "She turned my lens backwards. Instead of a light to guide ships home, it spins a wall of cloud around the sea to the south. Somewhere in that cloud is what she's hiding."
4. **Lens puzzle** (the island's required puzzle, issue #47): three mirror stands on the lighthouse balcony must be rotated so the beam hits the great lens. Each stand is a Button device that rotates a prop 45°. Wrong angles show the beam ending on a rock; the right solution reflects off all three. Isao gives a hint after 2 minutes (see npcs.md). While solving, Wren's crew (2 waves of grunts) climbs onto the balcony.
5. When the lens turns, the beam shines the right way and Wren drops in on a rope from the lantern roof.
   > **Wren:** "Took you long enough. I had money on you giving up at the stairs."

### Mini-boss: Lookout Wren
- **Look:** thin, tall, patched sky-blue coat, a brass spyglass where her right eye was, long rifle.
- **Arena:** the round lighthouse balcony with the lens in the middle as cover.
- **Attacks:**
  1. **Long Sight:** aims (crimson laser line, 1.0 s), fires one heavy shot. Break the line with the lens.
  2. **Flash Flare:** throws a flare (0.7 s arc preview); briefly blinds the screen edge if you look at it. Turn away.
  3. **Rope Swing:** below 50% she swings around the outside of the tower and fires from a new angle each time; the crimson line always shows first.
- **Defeat:** her spyglass eye cracks. She does not beg.
  > **Wren:** "Here's your lens. Fog'll stay up anyway: the old wreck's still out there, and only the whole compass will find it. Good luck, Skysailor. I mean it, a little."
- **Optional:** Wren can be met again after the island is freed, on the harbour roofs (see npcs.md; she becomes a quiet rival and side-quest giver).

**Reward:** 140 XP · **Compass Lens** · 5 Star Essence · lighthouse fast-travel point · title card "Episode 3: The Light That Hides"
**After:** Isao's side quest *Lamps for the Lost* unlocks.

---

## Chapter 5: *Steam and Cannons* (suggested level 6)

**Where:** Eclipse Dry Dock (east river mouth)
**Lieutenant:** Kettle · **Compass piece:** *Gear*

1. **Nell**, a young shipwright, hides behind crates outside the dry dock. The dock was her family's; Kettle took it over to build steam-bots and the "ground-guns" that shot down the *Dandelion*.
   > **Nell:** "Those cannons are aimed at the sky. Every airship that tries to leave, boom. If you want to fly again, they have to go. Also I want my dock back. Mostly that one."
2. Objective: **Sabotage 3 ground-guns.** Each sits on a platform; reach it, hold interact for 3 s (Kettle's bots attack during the hold; friends can cover each other). Each disabled gun explodes in a puff of steam.
3. Objective: **Shut the main boiler valve.** A small steam-vent course across the dry dock (vents on a visible 3-beat rhythm, crimson warning before each burst). Teaches the vent mechanic Rust uses.
4. The steam dies down. Kettle climbs out of a hatch inside his **walking boiler** (a two-legged steam-mech with a teapot spout).
   > **Kettle:** "No-no-no-no, that took me SIX WEEKS to calibrate! Do you know how hard it is to aim at a cloud?!"

### Mini-boss: Kettle and his walking boiler
- **Look:** small, round goggles, oversized gloves, sitting in an open cockpit on a boiler with legs.
- **Arena:** the empty ship cradle of the dry dock, with steam vents in the floor.
- **Attacks:**
  1. **Pressure Release:** boiler shakes and whistles (0.8 s), floor vents in a pattern burst. Same pattern language as Rust phase 1.
  2. **Rivet Spray:** cone of rivets in front (crimson cone 0.6 s).
  3. **Overheat (weak point):** after every second attack the boiler glows orange and stops for 3 s: the back panel is open and takes double damage. Teaches the "punish window" Rust also has.
- **Defeat:** the boiler falls over; Kettle pops out and surrenders instantly.
  > **Kettle:** "I'm not a fighter! I'm an engineer! Here, the gear, take the gear! Please don't tell the Captain I cried."
- Kettle **switches sides** if the player talks to him after the fight (see npcs.md): he becomes Nell's reluctant helper and later repairs the *Dandelion* with her.

**Reward:** 160 XP · **Compass Gear** · 8 Star Essence · dry dock fast-travel point · title card "Episode 4: Steam and Cannons"
**After:** Nell's quest *Wings for the Dandelion* unlocks (airship repair; finishes after the boss).

---

## Chapter 6: *The Vault Below* (suggested level 7)

**Where:** the Rustworks: old mine tunnels under Cloudpeak, entrance on the lake shore
**Lieutenant:** Quartermaster Moll · **Compass piece:** *Casing*
**Lock:** the vault door has four compass-shaped slots; it opens once the player holds **any 2 Compass pieces** ("two keys of four").

1. **Old Gen**, the fisherman on Cloudpeak Lake, saw Moll's crew carry crates into the old mine.
   > **Gen:** "Copper-heads with crates, every night. In full, out empty. The mountain's swallowing something."
2. Objective: **Enter the Rustworks.** Three floors:
   - **Floor 1, The Sorting Line:** conveyor belts carry crates; ride them to cross gaps. Grunts + 2 Rust deckhand bots.
   - **Floor 2, The Ledger Hall:** a puzzle room. Moll's ledger on a lectern lists "crate 7, crate 2, crate 5". Pressing crate buttons in that order opens the gate. Wrong order resets with a buzzer (no damage). A *secret*: a cracked wall behind crate 4 leads to a side room with a chest (Kitsu hint).
   - **Floor 3, The Vault:** a big round vault with dozens of crates of stolen Skyfruit glowing through the slats.
3. Moll waits on a balcony with an abacus that is also a weapon.
   > **Moll:** "Do you know what all this is worth? No? I do. To the last seed. And you want to give it back. For *free*. You are a very bad investment, Skysailor."

### Mini-boss: Quartermaster Moll
- **Look:** neat dark coat, ledger chained to her belt, a giant brass abacus she swings like a staff; two **Tally-bots** (small flying counters) follow her.
- **Arena:** vault floor; crates as cover.
- **Attacks:**
  1. **Count the Debt:** the Tally-bots fly to two players (or both to the solo player) and mark a crimson circle under them that follows for 1.5 s, then locks and bursts 0.6 s later. Keep moving.
  2. **Abacus Sweep:** wide horizontal swing, crimson arc 0.7 s.
  3. **Collect:** at 50% she locks the exits and pulls fruit crates toward her with a magnet; break 3 crates' magnet tags before she "cashes out" (a shield on her that ends the phase). Good team moment: each friend takes a crate.
- **Defeat:**
  > **Moll:** "The Order will send someone worse than us, you know. Someone who doesn't keep receipts."

**Reward:** 180 XP · **Compass Casing** · 10 Star Essence · **one Uncommon fruit from the vault** (fixed per player: the first time, a free choice of 3: Bloomfig, Hookgrape or Tankerine) · title card "Episode 5: The Vault Below"
**After:** the stolen crates are carried back to town (visible change: market stalls fill up). Side quest *Return to Sender* unlocks.

---

## Chapter 7: *The Compass Points South* (level 8)

**Where:** Market Square → Cape Lantern Lighthouse → rim at cloud path 2
**Requires:** all 4 Compass pieces.

1. Objective: **Bring the four pieces to Master Kaze and Elder Haru.** Small scene in the Market Square: Kaze, Haru, Tomo and Nell (and Kettle, if recruited) gather. Haru puts the pieces together on the Star Shrine; the shrine pulses and the **Rust Compass** assembles.
   > **Haru:** "A pirate's compass, blessed on our shrine. My grandmother would faint. Then she'd cheer."
2. The compass needle points south-west, into the fog. Objective: **Climb Cape Lantern and turn the great lens full power** (Isao's help; one interact).
3. The beam cuts through the fog. For the first time the player (and every player in the session) sees **the Rattlewing**: a huge, broken airship lying on a floating rock, half its hull copper-patched, a black sail with Eclipse sigil. A cloud path forms from the rim toward it, step by step.
   > **Isao:** "So that's where he's been. Lying in the fog like a spider in a jar."
4. Objective: **Prepare.** The tracker suggests (not requires): reach level 8, upgrade your fruit at the Shrine, visit Kaze for Crescent Wave (Skyblade T2 at mastery 10, issue #11).
   > **Kaze:** "One more thing. When the anchor swings, don't run from it. Run *through* it, at the right moment. Grit showed you how slow it is. Rust's is not slow."

**Reward:** 100 XP · Rust Compass (key item; shows the way to the arena on the HUD) · cloud path 2 open

---

## Chapter 8: *Captain Rust* (level 8–10)

**Where:** cloud path 2 → the Rattlewing
**Issue:** #50 (boss), #48 (loot), #49 (title cards)

### The approach
1. **Cloud path 2** is the longest path (120 m) and drops toward the wreck. Midway: two broken bridge segments that need a glide, and Rust's last guards: 2 Rust Bruisers and a group of grunts on a floating barricade.
2. **Boarding:** the player climbs a rope net up the hull onto the main deck. Rust stands at the helm with his back turned, hand on the wheel of a ship that will never fly.
3. **Title card** (issue #49): star-shard wipe, **"CAPTAIN RUST — The Copper Tide"**.
   > **Rust:** "Four of my crew. Four. And they sent a *child* in a paper boat." *(He turns; his chest plate opens; a black Eclipse Core pulses inside.)* "Do you know how long I've been standing on this deck? Long enough to stop needing to sleep. Long enough to stop needing to *forgive*."

### Captain Rust: boss design
- **Look:** tall, broad mechanical body in copper and rust orange #B5653A, a long torn captain's coat, one human hand and one riveted iron arm wrapped in anchor chain. The Eclipse Core glows violet-black in his open chest. A steam vent collar breathes out every few seconds.
- **Arena:** the wrecked main deck, ~40 × 20 m. Three hatches with floor steam vents, the broken mast in the middle (cover), the helm at the back. The deck edges are open to the cloud sea (falling = respawn at the start of the deck, no fight reset).
- **Health:** tuned so a solo level-9 player with a ★1–★2 Common fruit and Skyblade T1–T2 wins in ~4–6 minutes; +60% per extra player, so 3 players take ~2–3 minutes.
- **Telegraphs:** all ≥ 0.6 s, in Eclipse Crimson (#E8335A), with a sound cue (steam whistle or chain rattle).

**Phase 1: "All Hands" (100–60%)**
| Attack | Telegraph | What to do |
|---|---|---|
| **Steam Burst** | 3 of the 6 floor vents glow crimson + whistle (0.8 s) | Step off the glowing vents |
| **Anchor-Chain Swipe** | Rust winds the chain arm back, crimson half-ring on the floor (0.7 s) | Jump it, or Dash Cut *through* it (Kaze's tip) |
| **Boarding Call** | Rust rings the ship's bell (1 s) | 3 deckhand bots climb on board; kill them or he gets a small shield |

**Phase 2: "Overpressure" (60–25%)**
At 60% the Core flares. HUD line + short shake. All vents start bursting in a rolling pattern (front → back), always one lane safe.
| Attack | Telegraph | What to do |
|---|---|---|
| **Steam Burst (rolling)** | Lanes glow 1 beat ahead | Stay in the safe lane |
| **Chain Whirl** | Full crimson ring around Rust (0.9 s) | Get out of the 7 m ring, or jump it at the edge |
| **Harpoon Pull** | Crimson line to one player (0.8 s), break line of sight with the mast | If hit, you are pulled in front of him; the next swipe follows 1.2 s later, dodge it |
| **Overheat** | After every 3rd attack, his collar glows orange, he kneels for 4 s | Damage window: the Core takes double damage |

**Phase 3: "Last Anchor" (25–0%)**
Rust tears the anchor from his own chain and throws the chain away. He moves faster, attacks less often.
| Attack | Telegraph | What to do |
|---|---|---|
| **Anchor Drop** | He leaps, a crimson circle follows the target (1.2 s), locks 0.6 s before impact | Run out of the locked circle |
| **Copper Tide** | Shouts, a crimson wave line across the whole deck (1.0 s) | Jump or glide over it (all players) |
| Keeps **Steam Burst** and **Overheat** | as before | |

### Defeat
The Core cracks. Rust drops to one knee, the steam stops.
> **Rust:** "Huh. Quiet. It's... quiet in here." *(He looks at his iron hand.)* "They promised it would keep me going forever. Never said what *for*."
> **Rust:** "The Order doesn't lose, Skysailor. It just sends the next one. Lantern Woods... the trees there whisper. Ask them who's listening."

Rust does not die on screen: he collapses, and the black Core shard rolls loose and dissolves into Eclipse ink (M_Dissolve). His body stays slumped by the helm after the fight (a quiet, slightly sad landmark; he can be spoken to, see npcs.md).

**Loot (issue #48):** guaranteed fruit drop, Cloudhaven boss table with shown odds (proposal):
| Rarity | Odds | Pool |
|---|---|---|
| Common | 50% | Rushmango, Seedstorm Pomegranate, Blink Guava, Hopplum |
| Uncommon | 35% | Bloomfig, Hookgrape, Snarepeach, Drainberry, Furylime, Tankerine, Reflect Feijoa |
| Rare | 13% | Huntmelon, Shellnut, Anchor Apricot, Slamelon |
| Legendary | 2% | Galepear, Cloudberry |
Pity: a Rare or better is guaranteed by the 20th kill (PRD rule). Anchor Apricot is flavoured as "Rust's favourite": a small bonus of +3% only from this boss.
**Other rewards:** 400 XP first kill (60 on repeats) · 20 Star Essence first kill · Captain's Bell (decoration, see side quest *A Bell for the Harbour*) · title "Rustbreaker"

### Epilogue: *Cloudhaven Breathes* (level 9–10)
1. The player walks or glides back. On return, the **fox statues' eyes are lit**, the Skyfruit tree has new blossoms, every stall in the market is open, and the town has a small festival in the square (lanterns, music, NPCs moved to new spots with new barks).
2. Objective: **Talk to Elder Haru.** He names the player **"Friend of Cloudhaven"** (title) and gives a **Skyfruit Seed Charm** (cosmetic back bling idea; cosmetic only).
3. Objective: **Check on the *Dandelion*.** Nell and Kettle have patched it; it needs the last parts from *Wings for the Dandelion* (side quest; can already be done).
4. **Commander Vell's warning:** an Eclipse messenger drone lands on the harbour, projects a hologram.
   > **Vell:** "Captain Rust was a rental. Rentals break. I'm told your name is Skysailor. Mine is Vell. Remember it: you'll hear it again in Lantern Woods. Or rather, you won't. The woods are very quiet these days."
5. HUD: **"Cloudhaven is free! Lantern Woods unlocks at level 10."** If the player is level 10, Tomo points them to the *Dandelion* at Pier 3 (airship travel, issue #52). If not, the tracker lists the open side quests and the Bounty Board.

**Reward:** 150 XP · title "Friend of Cloudhaven" · Skyfruit Seed Charm · title card "Episode 6: Cloudhaven Breathes"

---

## Total main-quest XP

| Step | XP units |
|---|---|
| Prologue | 20 |
| Ch.1 | 60 |
| Ch.2 | 80 |
| Ch.3–6 | 120 + 140 + 160 + 180 = 600 |
| Ch.7 | 100 |
| Ch.8 (first kill) | 400 |
| Epilogue | 150 |
| **Total** | **1,410** + ~600–900 from enemies on the way |
Side quests add ~1,300 (see side_quests.md). Target: main + enemies ≈ level 8–9, main + half the side quests ≈ level 10.
