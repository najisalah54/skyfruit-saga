# Cloudhaven NPCs and dialogue

22 characters. For each: role, where they stand, look, personality, and their lines.
Dialogue states, used for every NPC (see implementation.md for the flags):
- **First** (first meeting) · **Offer** (quest offer) · **Busy** (quest in progress) · **Done** (quest turned in) · **Idle** (random barks, 2–4 per NPC) · **Free** (after Captain Rust is defeated)

Writing style: short lines (max ~2 lines on a phone screen), warm, a little funny, no long lore dumps. Everyone speaks plain English; a few Japanese-inspired names fit Harbour Town's look but nobody speaks in made-up accents. Player choices are kept to 2 options and never lock anything out.

Look notes follow the Art Bible: chunky rounded shapes, Night Plum outlines; townsfolk in warm colours (terracotta, meadow green, sail white), Rust's crew in copper/rust orange with Eclipse Crimson accents.

## Cast list

| # | Name | Role | Where |
|---|---|---|---|
| 1 | Harbourmaster Tomo Okada | Tutorial guide, harbour | Sky Harbour |
| 2 | Kitsu | Cloud-fox spirit, hint companion | Fox Gate, then follows the player |
| 3 | Elder Haru | Town elder, keeper of the tree | Market Square |
| 4 | Pip | Haru's grandson, kid | Market Square |
| 5 | Auntie Momo | Fruit market cook | Fruit Market |
| 6 | Shrine Keeper Sora | Star Shrine, Vault and upgrades | Market Square shrine |
| 7 | Fumi | Tea-house owner, town gossip | Tea house by the Fox Gate |
| 8 | Master Kaze | Skyblade trainer | Dojo Hill |
| 9 | Aiko | Kaze's senior student, rival | Dojo Hill |
| 10 | Clerk Saburo | Bounty Board | Bottom of the Dojo stairs |
| 11 | Farmer Hiro | Windmill Fields | Field gate |
| 12 | Mei | Hiro's daughter | Windmill Fields |
| 13 | Old Gen | Fisherman | Cloudpeak Lake |
| 14 | Brother Taku | Hermit of the summit shrine | Foot of the Cloudpeak climb |
| 15 | Yuna | Herbalist | Whisper Forest camp, later her town stall |
| 16 | Keeper Isao | Lighthouse keeper | Cape Lantern Lighthouse |
| 17 | Nell | Young shipwright | Eclipse Dry Dock |
| 18 | Bosun Grit | Rust's lieutenant | Windmill Fields |
| 19 | Lookout Wren | Rust's lieutenant | Lighthouse, later the roofs |
| 20 | Kettle | Rust's engineer | Eclipse Dry Dock, later with Nell |
| 21 | Quartermaster Moll | Rust's treasurer | The Rustworks |
| 22 | Captain Rust | Final boss | The Rattlewing |
| — | Commander Vell | Eclipse Order officer (hologram only) | Sky Harbour, epilogue |

---

## Harbour Town

### 1 · Harbourmaster Tomo Okada
**Look:** stocky, fifties, sail-white uniform jacket with too many pockets, a harbour whistle on a cord, a big moustache that moves when he talks.
**Personality:** fussy, kind, talks fast when worried. Has kept the harbour spotless for three months even though no ship could land.

- **First:** "Skies above, you're alive! That cannon fire came from the old dry dock. Rust's people own it now. Nobody's landed a ship here in three months."
- **First (2):** "Look at your poor boat. Well! First things first: ropes. A ship that isn't tied down is just a very slow way of falling."
- **Logbook:** "Take this. Every sailor who lands here writes in it. Yours has been empty for a while, I think."
- **Idle:**
  - "I swept Pier 3 this morning. And yesterday. And every day. Someone has to be ready."
  - "If you see a ship in the sky, any ship, tell me. Unless it's shooting. Then tell me *louder*."
  - "The *Dandelion*, hm? Small. Brave. Like her captain, I'm guessing."
- **S5 Offer:** "Is that... Rust's bell? Bring it here. Every ship that lands should hear it rang for something good, once."
- **S5 Done:** "Listen to that. Three months of quiet, and now *that*. Ring it whenever you like, Skysailor."
- **Free:** "Three ships asked to land this morning. Three! I nearly cried into my whistle."
- **Free (level 10, Dandelion ready):** "Pier 3, berth's yours. Lantern Woods is a long sail. Pack snacks. Momo will insist anyway."

### 2 · Kitsu
**Look:** a small fox made of cloud, about knee high, two tails of mist, eyes like little lanterns. Translucent, a soft gold glow. Only the player sees Kitsu (townsfolk never react to it, a running joke).
**Personality:** excited, curious, talks in bursts, a bit lonely, loyal. The game's friendly hint system: Kitsu speaks up when the player is near a secret, stuck on a puzzle for 2+ minutes, or idle for a while.

- **First:** "Oh! You can see me? Nobody's looked at me properly in ages. The statues went dark when the pirates came. Maybe you're what lights them again."
- **First (2):** "I'm Kitsu. I guard the gate. Well. I *watch* the gate. Guarding needs more glow."
- **S1 Offer:** "There are charms, little paper ones, with my face on. People used to leave them for me. The pirates scattered them all over. If you find them, I'll get my glow back. And I'll show you things."
- **S1 Busy:** "That's {n} of seven! I can feel my tails again. Both of them."
- **S1 Done:** "Seven! You found all seven! Okay. Okay okay okay. I'm going to show you something nobody's seen in a hundred years. Don't tell the pigeons."
- **Hints (contextual):**
  - Near a secret: "My ears are fizzing. Something's hidden close by!"
  - Lighthouse ivy: "This ivy smells like stairs. Can ivy smell like stairs? It does."
  - Rustworks cracked wall: "That wall sounds hollow. Walls shouldn't sound like anything."
  - Lens puzzle, stuck: "What if the light has to bounce off *every* mirror, not just one?"
  - Ledger puzzle, stuck: "The ledger on the lectern. Moll writes everything down. Even the important things."
  - Low health: "Ow, ow, that looked like it hurt. Eat something! Momo's rice balls!"
- **Idle:**
  - "Do you think Skyfruit taste like stars? I've never had one. I'm made of cloud. Clouds don't eat. Allegedly."
  - "That pigeon has been staring at me. Pigeons can't see me. *Can* they?"
- **Free:** "The statues are warm again. I can feel the whole town through them. It's loud! I love it."

### 3 · Elder Haru
**Look:** tall, thin, very old, long white beard tied in a knot, a wooden walking staff with a carved fruit on top, a faded blue robe.
**Personality:** slow, dry humour, gentle authority. Feels guilty that the town could not protect the tree.

- **First:** "Every fruit this tree gave us went into Rust's crates. One is left. The tree hides it from them, but not from you, it seems."
- **Offer (Ch.1):** "Climb, Skysailor. A town that cannot protect its tree should at least choose who eats from it."
- **After eating:** "Hm. It suits you. Fruit usually knows who it belongs to. Now go and bother Sora at the Shrine. She's been dying to explain things to someone."
- **Busy (Ch.3–6):** "Four of Rust's people, four pieces of his compass. Kaze is right. Take the hands, and the arm comes looking."
- **Ch.7:** "A pirate's compass, blessed on our shrine. My grandmother would faint. Then she'd cheer."
- **S4 Offer:** "These came out of Moll's vault. Little things. A drum, a fan, a float. Little things are what a town is made of. Would you carry them home?"
- **S4 Done:** "Every door you knocked on is a little lighter today. Thank you."
- **Epilogue:** "By the old tree and the new blossom, I name you Friend of Cloudhaven. Wear the charm. It's only a seed. So was the tree."
- **Idle:**
  - "I've watched this tree for seventy years. It has never once been in a hurry."
  - "Pip! Off the branch! ...He's not on the branch. He *was* going to be."
- **Free:** "Blossoms. In winter. Old trees know when to celebrate."

### 4 · Pip
**Look:** eight-ish, round face, a bandage on one knee, a too-big sailor cap, always holding something (a stick, a kite string, a drum).
**Personality:** loud, brave, impatient, wants to be a Skysailor more than anything. Treats the player as a hero from the first second.

- **First:** "You came off the *sky*! In a *boat*! That's the coolest thing that's ever happened here!"
- **Ch.1 dummies:** "I made you training dummies! That one's Rust. That one's also Rust. That one's... a bucket. Hit them!"
- **S2 Offer:** "My kite flew all the way to Kite Rock and Grandpa says I'm not allowed on the cloud paths 'cause I'm 'eight' and 'reckless'. You're not eight. Please?"
- **S2 Done:** "MY KITE! You're the best Skysailor ever. You're the *only* Skysailor ever, but still!"
- **S4 (drum):** "It's MY drum! Grandpa, it's my drum!"
- **Idle:**
  - "When I'm big I'm getting a ship with TWO sails. And a cannon. A nice cannon. For fireworks."
  - "Are you gonna fight Rust? Can I watch? From really far away? Grandpa says really really far."
- **Free:** "Everyone's saying your name in the market! Well, they're saying 'the Skysailor'. Which is your name. Probably."

### 5 · Auntie Momo
**Look:** round, sleeves rolled up, terracotta apron, a headscarf with fruit print, a ladle she points with.
**Personality:** loud, warm, feeds everyone, furious about the empty stalls. Free food is her love language (heal items, always free).

- **First:** "Look at you, all bones and bruises! When's the last time you ate? Don't answer. Here."
- **Idle (before Ch.6):** "Empty stalls, empty stalls. Thirty years I've cooked in this market and I've never seen it this hungry."
- **S3 Offer:** "Every blossom season I make the Festival Bento. One thing from every corner of the island. Rust can take the fruit, but he's not taking my bento. You'll fetch? Good child."
- **S3 Busy:** "Still missing {list}. Don't make that face, every ingredient is an adventure."
- **S3 Kettle beat:** "A copper kettle. From a pirate. ...It's actually very nice. Tell him thank you. Don't tell him I said it."
- **S3 Done:** "There. A Festival Bento, and a sack of rice balls for the road. Come back for more whenever. No, you don't pay. Who taught you to pay?"
- **S14 Sailcloth:** "Old festival banners? For a sail? Take them, take them. They've hung in a cupboard long enough."
- **Free:** "Full stalls! Full! Somebody hold me, I'm going to cry into the soup."

### 6 · Shrine Keeper Sora
**Look:** young woman, white and gold shrine robes, short hair with a star-shaped hairpin, carries a small bell.
**Personality:** precise, enthusiastic about star lore, explains clearly and loves a good diagram. The game's upgrade/vault explainer (issues #5, #6).

- **First:** "Oh, a fruit-bearer! Sit, sit. Every fruit carries a piece of the star. Feed it Essence and it remembers more of what it was."
- **Tutorial:** "Ten Essence for a second star. Take these ten, they're a welcome gift. A first upgrade should never cost anything."
- **Vault:** "Your Vault keeps fruit safe, stars and all. Swap here any time. Nothing is lost. The star doesn't forget."
- **Release:** "Releasing a fruit means someone else can find it. It's not losing. It's planting."
- **Ch.7:** "The pieces are humming. That's not a pirate's tool any more. That's a shard-compass. It wants to point somewhere."
- **Idle:**
  - "Did you know every Skyfruit tree is a little bit the same tree? Because it's the same star!"
  - "Third star unlocks Ascension. I've only read about it. Could you... do it near me? For research?"
- **Free:** "The shrine glows brighter since the Core broke. I think the star noticed."

### 7 · Fumi
**Look:** small, elderly, perfect posture, a fan always open, tea-house apron.
**Personality:** knows everything happening in town, delivers gossip as if it were news. A light source of hints about where to go next.

- **First:** "A new face! Tea's free for heroes. Is that what you are? We'll find out."
- **Hint lines (change with progress):**
  - Before Ch.3: "Hiro's mills stopped turning. Grit's lot sit on the silo like crows on a fence."
  - Before Ch.4: "Isao's lamp went strange. Points out to sea, makes fog. Fog! On a sunny morning!"
  - Before Ch.5: "Nell's been hiding near her family's dock. Poor girl. Someone ought to help her."
  - Before Ch.6: "Old Gen says crates go into the mountain at night. Gen exaggerates. But not about crates."
- **S4 Done:** "Forty years married and I still fan myself when he smiles."
- **Free:** "The festival! I've already heard three love confessions and one very bad song."

---

## Dojo Hill

### 8 · Master Kaze
**Look:** middle-aged, lean, grey-streaked hair in a short tail, simple dark-green gi, a wooden practice sword he never seems to use. Usually sitting.
**Personality:** calm, teasing, speaks in short sentences, hides good advice inside jokes. Never shouts.

- **First:** "You fought your way up instead of walking around. Hm. Brave, or you didn't see the side path. Either way, sit."
- **Trial of the Leaf:** "Five talismans. Cut them before they land. Don't swing harder. Swing *sooner*."
- **Grant Skyblade:** "That's the Skyblade. It's not a sword style. It's a wind style that happens to hold a sword."
- **Story:** "Rust never sets foot here. He sends four hands to do the grabbing. Take all four hands, and the arm has to come looking for you."
- **S6:** "You want to know the secret of the Skyblade? There isn't one. There's practice, and there's lying about practice."
- **T2 (Crescent Wave):** "Ten thousand cuts and the wind starts cutting with you. Show me."
- **Ch.7 tip:** "When the anchor swings, don't run from it. Run *through* it, at the right moment. Grit showed you how slow it is. Rust's is not slow."
- **S4 banner:** "Hm. It was crooked anyway. Now it'll be crooked in the right place."
- **Idle:**
  - "Aiko thinks I don't see her practising at night. I do. I also see her falling in the pond."
  - "Sit. Breathe. No, the other way. Out first."
- **Free:** "So. You won. Now the hard part: staying the same person who won."

### 9 · Aiko
**Look:** teenager, sharp ponytail, a red headband, practice gi with patched elbows, a real Typhoon Blade on her back.
**Personality:** competitive, honest, a bit jealous, secretly kind. Becomes a friend through S7.

- **First:** "So you're the one Master Kaze handed a blade to on day one. I've been here four years. Four."
- **S7 Duel 1:** "One duel. Dash Cut only. If you're as good as he thinks, prove it."
- **Lose to player (1):** "...Lucky. Again later. I mean it."
- **Win vs player:** "Ha! Go again whenever you're ready. I'll be here. I'm always here."
- **Duel 2:** "I learned to parry. When I flash red, don't swing. Or do. Learn the hard way, like me."
- **Duel 3 end:** "...A draw. Fine. You're good. Don't tell him I said that." / "Next island, you'd better not lose to anything with leaves. I'd never live it down."
- **Idle:** "Four years. FOUR."
- **Free:** "When you get to the next island, write. Not to me. To the Dojo. I'll happen to read it."

### 10 · Clerk Saburo
**Look:** thin, glasses on a chain, ink-stained fingers, a clipboard thicker than he is.
**Personality:** bureaucratic, deeply impressed by violence he would never do himself.

- **First:** "Bounties! Posted, stamped and fully legal. The Eclipse Order did not authorise them, which is the best part."
- **Turn in:** "Stamped! Paid! Next one's already up. No hurry. There's always more pirates than paperwork. No, wait, other way round."
- **Idle:** "Three months of no bounties. I filed my own handwriting. Alphabetically."
- **Free:** "Leftover crew are still hiding in the hedges. Not dangerous. Just embarrassing. Still pays!"

---

## Windmill Fields

### 11 · Farmer Hiro
**Look:** broad, sunburnt, straw hat, overalls in meadow green, carries a rake like a weapon he doesn't know how to use.
**Personality:** stubborn, practical, gets very loud when angry, very soft about his daughter.

- **First:** "He says the chains come off when we pay. Pay what? He took the grain to pay with."
- **Ch.3 Busy:** "{n} of four mills turning. Listen to that creak. Best music on the island."
- **Ch.3 Done:** "They're all turning. All four. Mei's going to dance on the silo again and I'm going to pretend I don't see it."
- **S8 Offer:** "Grit's gone but something's still watching my fields. Some of those scarecrows... I swear they *moved*."
- **S8 real scarecrow hit:** "That one's real! That's Mister Hay! He's been with us for years!"
- **S8 fake found:** "That one has *shoes*. Scarecrows don't wear shoes. Who wears shoes in a field?!"
- **S4 seeds:** "Seeds from the first tree. My grandmother's grandmother kept these."
- **Free:** "Flour for Momo, grain for the town, and gusts for whoever wants to fly. Good year after all."

### 12 · Mei
**Look:** about twelve, braids, gloves too big, a scarf that always flies in the windmill gust.
**Personality:** daredevil, loves the wind, already uses the gusts better than the player.

- **First:** "The mills blow you up *really* high when they're turning. Dad says it's dangerous. Dad also says the cows are dangerous."
- **S9 Offer:** "Seed bags go on the high terraces. Too high to climb. Not too high to *fly*. Want to see who's faster?"
- **S9 Done:** "You made the silo top! Nobody makes the silo top except me. Okay, you can come up here. Sometimes."
- **Free:** "When I'm older I'm gonna ride a gust all the way to the next island. Don't tell Dad."

---

## Cloudpeak

### 13 · Old Gen
**Look:** white stubble, wide straw fishing hat, patched raincoat, a pipe that only blows bubbles (no smoking), sits on an upturned bucket.
**Personality:** slow talker, exaggerates every story, but always right in the end.

- **First:** "Shh. You'll scare the clouds. Fish bite better when the clouds are calm."
- **Ch.6 hint:** "Copper-heads with crates, every night. In full, out empty. The mountain's swallowing something."
- **S10 Offer:** "Ever caught a fish that glows? Lake's full of 'em, thanks to the falls. Here, take the old rod."
- **S10 odds:** "The Skyfin bites under the splash. About one in thirty casts. I counted. I've had a lot of time."
- **S10 Skyfin:** "...Well I'll be. Forty years. You did it in an afternoon. I'm going to need a minute."
- **S4 float:** "My father carved this. Rust used it as a paperweight. A *paperweight*."
- **Idle:** "Caught a fish this big once. No, bigger. No, it got away. But it *was* that big."
- **Free:** "Lake's quieter now. Fish are louder. Funny how that works."

### 14 · Brother Taku
**Look:** round, bald, orange-brown robe, a walking stick with three tiny wind chimes, sitting on a rock with a bandaged knee.
**Personality:** cheerful, philosophical in a silly way, never complains.

- **First:** "Every morning I climb to ring the chimes. This morning my knee said no. Knees are honest. Mountains are patient."
- **S11 Offer:** "Three chimes: above the falls, on the ledge, at the top. Ring them for me? The mountain likes to be said good morning to."
- **S11 Done:** "I heard all three from down here. Beautiful. They say you can see the next island from the top on a clear day. I've never had a clear day. Tell me if you do."
- **Free:** "The fog in the south is gone. The mountain told me. Well, the chimes did. Well, *you* did."

---

## Whisper Forest

### 15 · Yuna
**Look:** twenties, round glasses, a satchel full of plants, moss-green coat, a paper lantern with a flower pattern.
**Personality:** curious, stubborn, refuses to admit she was ever in trouble.

- **Found (S12):** "I'm not *stuck*. I'm *observing* the bruiser. From above. For science."
- **After rescue:** "Fine. Thank you. Mostly for the bruiser part. The science part was going great."
- **Walk back:** "Moonmoss only grows where a star shard's light still lingers. This whole forest is a bit starry, if you know where to look."
- **S12 Done:** "Moss Tonic. Drink it slowly. Tastes like a rainy Tuesday. Works like magic. Free refills at my stall."
- **Free (town stall):** "Business is good! Everyone wants tonic after the festival. I can't think why."

---

## Lighthouse

### 16 · Keeper Isao
**Look:** very tall, thin, white hair standing up as if windblown permanently, a thick wool sweater, round brass goggles on his forehead.
**Personality:** lonely, precise, speaks of the lighthouse like a living friend.

- **Note:** "Gone to fix the lens. If I'm not back, tell no one where the stairs are. — I."
- **Freed:** "She turned my lens backwards. Instead of a light to guide ships home, it spins a wall of cloud around the sea to the south. Somewhere in that cloud is what she's hiding."
- **Puzzle offer:** "Three mirrors on the balcony. Turn them so the beam touches all three and finds the lens. I'd do it myself, but my hands are, ah, still tied. Figuratively now."
- **Puzzle hint (2 min):** "Start from the lamp and follow the light, not from the lens backwards. Light only goes one way. Unlike pirates."
- **Ch.7:** "So that's where he's been. Lying in the fog like a spider in a jar."
- **S13 Offer:** "Every islet used to have a guide lamp. Ships found us by them. Light them again, would you?"
- **S13 Done:** "Three lamps. That's three fewer ships that have to fly blind. Thank you, Skysailor."
- **Idle:** "She's a good light. Hundred and twelve years old. Never missed a night. Except these three months. Not her fault."
- **Free:** "Ships on the horizon. I count them out loud. I've never been so happy to count."

---

## Eclipse Dry Dock

### 17 · Nell
**Look:** sixteen, freckles, overalls with too many tools, a welding visor pushed up on her head, a wrench in hand at all times.
**Personality:** quick, sarcastic, proud of her family's dock, a born engineer.

- **First:** "Those cannons are aimed at the sky. Every airship that tries to leave, boom. If you want to fly again, they have to go. Also I want my dock back. Mostly that one."
- **Ch.5 Busy:** "{n} of three guns down. Kettle's going to have a *fit*. I can't wait."
- **Ch.5 Done:** "My dock. My actual dock. It smells like steam and burnt pirate. Perfect."
- **Kettle recruited:** "He's staying. He knows more about pressure valves than anyone alive and he's *terrified* of me. Ideal employee."
- **S14 Offer:** "Your *Dandelion* needs a sail, a mast, a lift crystal and steam cores. Get me those and she'll fly better than she did before she got shot."
- **S14 Done:** "She's patched, she's proud, and she's only a little bit held together with Kettle's rivets."
- **Free:** "Ships are booking repairs already. I'm going to be rich. In gratitude. Mostly gratitude."

---

## Rust's crew

### 18 · Bosun Grit
**Look:** wide and short, rusted brass diving suit, one round porthole visor with two little eyes behind it, an anchor on a chain.
**Personality:** loud, proud of his "art" (the chains), not very bright, oddly loyal to Rust.

- **Intro:** "WHO started my mills?! Those chains were *art*!"
- **Fight barks:**
  - "Anchors AWAY! ...No, wait, anchors TOWARD!"
  - "Hold still! Holding still is good for you!"
  - (below 50%) "Grain in your eyes! Ha! Farmer's revenge, but backwards!"
- **Defeat:** "Fine. FINE. Take the needle. Captain'll have my bolts for this. You know what he's like when he's angry? No, you don't. You will."
- **Free (sitting in the fields, helping Hiro, if spoken to):** "Hiro says if I carry sacks for a year, we're even. I'm good at carrying. I'm *great* at carrying."

### 19 · Lookout Wren
**Look:** tall and thin, patched sky-blue coat, a brass spyglass where her right eye was, long rifle, hair cropped on one side.
**Personality:** cool, dry, respects skill, never begs. Becomes a quiet rival.

- **Stairs barks:** "Keep climbing. I'm counting your steps." / "Behind the pillar's smart. Stay there. Forever, ideally."
- **Intro:** "Took you long enough. I had money on you giving up at the stairs."
- **Fight barks:** "I see you." / "Don't look at the flare. Everyone looks at the flare." / "Faster than you look, Skysailor."
- **Defeat:** "Here's your lens. Fog'll stay up anyway: the old wreck's still out there, and only the whole compass will find it. Good luck, Skysailor. I mean it, a little."
- **S15 Offer (roofs):** "Lost my job. Kept my legs. Bet you can't follow my route down to Starfall. I'll even give you a head start. No, I won't."
- **S15 Done:** "A bet's a bet. I'm a pirate, not a cheat."
- **Free:** "Rust paid well and never asked how I did it. The Order asks *everything*. You'll see."

### 20 · Kettle
**Look:** small and round, thick goggles, huge gloves, soot on his nose; sits in an open cockpit on a two-legged boiler with a teapot spout.
**Personality:** nervous, brilliant, talks too fast, apologises constantly, never wanted to be a pirate (Rust "hired" his talents).

- **Intro:** "No-no-no-no, that took me SIX WEEKS to calibrate! Do you know how hard it is to aim at a cloud?!"
- **Fight barks:** "Pressure's building! That's a warning! I'm *legally* warning you!" / "Back panel's hot, don't touch the back panel! Why did I say that out loud?!"
- **Defeat:** "I'm not a fighter! I'm an engineer! Here, the gear, take the gear! Please don't tell the Captain I cried."
- **Recruit choice (2 options, both lead to recruitment, different flavour):**
  - *"Help Nell fix what you broke."* → "Help? Her? She threw a wrench at me last week. ...It was a very good throw. Okay."
  - *"Leave the island and never come back."* → "Leave? On what? I sank all the boats! ...Fine, I'll help her fix one first. Then leave. Probably."
- **S3 kettle:** "A kettle without copper? That's like a fish without water. Give me ten minutes."
- **S14:** "Those rivets are rated for storms! Probably!"
- **Free:** "Nell lets me sleep in the tool shed. It has a *window*. I've never had a window."

### 21 · Quartermaster Moll
**Look:** neat, dark coat with copper buttons, half-moon glasses, a ledger chained to her belt, a giant brass abacus; two hovering Tally-bots.
**Personality:** cold, logical, everything is numbers. Not cruel, just certain.

- **Intro:** "Do you know what all this is worth? No? I do. To the last seed. And you want to give it back. For *free*. You are a very bad investment, Skysailor."
- **Fight barks:** "Counting... counting... *due*." / "Every hit you take, I write down." / (Collect) "Time to cash out."
- **Defeat:** "The Order will send someone worse than us, you know. Someone who doesn't keep receipts."
- **Free (if visited in the empty vault):** "I'm doing an inventory. Of nothing. It's surprisingly relaxing."

### 22 · Captain Rust
**Look:** tall, broad mechanical body in copper and rust orange, long torn captain's coat, one human hand and one riveted iron arm wrapped in anchor chain, violet-black Eclipse Core in his open chest, a steam collar breathing every few seconds.
**Personality:** once a proud captain who lost his crew in a storm and rebuilt himself with metal. Bitter, tired, grand. The Order's promise of "forever" is what bought him. He is a tragic villain, not a joke.

- **Approach (heard over the cloud path, via HUD voice):** "Another boat. Another fool. Cloudhaven grows them like fruit."
- **Intro:** "Four of my crew. Four. And they sent a *child* in a paper boat." / "Do you know how long I've been standing on this deck? Long enough to stop needing to sleep. Long enough to stop needing to *forgive*."
- **Phase 1 barks:** "All hands!" / "Mind the vents, they've got opinions." / "Ring the bell, lads! ...Lads?"
- **Phase 2 (60%):** "The Core's singing. Can you hear it? It never stops singing."
- **Overheat:** "Rrgh... not now... not *now*..."
- **Phase 3 (25%):** "Enough chain. Enough ship. Just you, and the anchor."
- **Player falls off:** "The Skysea takes everyone eventually. Climb back up. I'm not done."
- **Defeat:** "Huh. Quiet. It's... quiet in here." / "They promised it would keep me going forever. Never said what *for*." / "The Order doesn't lose, Skysailor. It just sends the next one. Lantern Woods... the trees there whisper. Ask them who's listening."
- **Free (slumped by the helm, can be spoken to):**
  - "Still here. Slower. Turns out a heart's allowed to be slow."
  - "My first ship was called the *Morning Gull*. Small, like yours. I'd forgotten that."
  - (after S13, lamp lit) "Light on the stern again. Haven't seen that since... well. Thank you."
- **Repeat fights (Bounty Board "Defeat Captain Rust again"):** a hologram echo of Rust from the broken Core; same fight, different intro: "An echo of an old fool. Come on, then. Practice."

### Commander Vell (hologram, epilogue only)
**Look:** seen only as a violet-black hologram: a tall figure in an Eclipse Order long coat, a crescent-shaped visor, hands folded behind the back.
**Personality:** polite, cold, amused. The face of island 2–5's threat.

- **Epilogue:** "Captain Rust was a rental. Rentals break. I'm told your name is Skysailor. Mine is Vell. Remember it: you'll hear it again in Lantern Woods. Or rather, you won't. The woods are very quiet these days."

---

## Generic enemies (barks)

| Enemy | Look | Barks |
|---|---|---|
| **Eclipse grunt** (issue #45) | Eclipse Ink uniform, crimson armband, half-mask | "For the Order!" · "Intruder!" · "That's... not standard procedure!" |
| **Rust deckhand bot** | small copper steam-bot, one round eye, pipe arms | *clank-whistle* · "Bzzt. Trespass. Bzzt." |
| **Rust Bruiser** | big copper bot with a boiler belly and riveted fists | *heavy steam roar* (telegraphs slam with a crimson ground ring, 0.8 s) |
| **Eclipse scout** | lighter grunt, hood, spyglass | "Report back!" · "I saw nothing! I saw... you." |
| **Tally-bot** (Moll) | floating copper abacus bead with wings | *ding* (marks a target) · *ka-ching* (on burst) |
