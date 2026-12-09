using { /Verse.org/Simulation }

# Every quest of Cloudhaven, from docs/cloudhaven/main_quest.md and side_quests.md.
# Objective ids (the first text of a step) are what the quest_objective_devices in
# the world report; docs/cloudhaven/quest_wiring.md lists where each one goes.
# Text rules: plain ASCII, no curly braces and no double quotes inside a line.

# A step done by a button, a zone or defeated guards, Count times.
Goal(Objective:string, Text:string, Count:int)<transacts>:quest_step =
    quest_step{Objective := Objective, Text := Text, Count := Count}

# The same, with lines said when it is done (a boss's last words).
GoalSay(Objective:string, Text:string, Count:int, Say:[]dialog_line)<transacts>:quest_step =
    quest_step{Objective := Objective, Text := Text, Count := Count, Say := Say}

# A step done by talking to an NPC, who then says the lines.
TalkTo(NpcId:string, Text:string, Say:[]dialog_line)<transacts>:quest_step =
    quest_step{Objective := "talk:{NpcId}", Text := Text, Say := Say}

MakeCloudhavenQuests<public>()<transacts>:[]quest_def =
    MakeCloudhavenMainQuests() + MakeCloudhavenSideQuests() + MakeCloudhavenBounties()

# ---------------------------------------------------------------------------
# Main quest: The Rust on Cloudhaven
# ---------------------------------------------------------------------------
MakeCloudhavenMainQuests()<transacts>:[]quest_def =
    array:
        quest_def:
            Id := "mq_prologue"
            Title := "Shot Down"
            Main := true
            RewardXP := 20
            Offer := array{L("Logbook", "Cloudhaven, island of the first Skyfruit tree... and someone does not want visitors.")}
            Steps := array:
                Goal("pro_pier", "Jump from the wreck to the pier", 1)
                TalkTo("tomo", "Talk to the Harbourmaster", array{L("Tomo", "Skies above, you're alive! That cannon fire came from the old dry dock. Rust's people own it now. Nobody's landed a ship here in three months."), L("Tomo", "Look at your poor boat. Well! First things first: ropes. A ship that isn't tied down is just a very slow way of falling.")})
                Goal("pro_rope", "Untangle the mooring ropes", 3)
                Goal("pro_deckhand", "Defeat the Rust deckhand", 1)
                TalkTo("tomo", "Talk to the Harbourmaster", array{L("Tomo", "Take this. Every sailor who lands here writes in it. Yours has been empty for a while, I think."), L("Tomo", "The town is through the Fox Gate. Find Elder Haru by the old tree in the square.")})
        quest_def:
            Id := "mq_ch1"
            Title := "The Tree Without Fruit"
            Main := true
            Requires := array{"mq_prologue"}
            RewardXP := 60
            RewardEssence := 10
            Steps := array:
                GoalSay("ch1_gate", "Enter Harbour Town through the Fox Gate", 1, array{L("Kitsu", "Oh! You can see me? Nobody's looked at me properly in ages. The statues went dark when the pirates came. Maybe you're what lights them again."), L("Kitsu", "I'm Kitsu. I guard the gate. Well. I watch the gate. Guarding needs more glow.")})
                TalkTo("haru", "Find Elder Haru in Market Square", array{L("Haru", "Every fruit this tree gave us went into Rust's crates. One is left. The tree hides it from them, but not from you, it seems."), L("Haru", "Climb, Skysailor. A town that cannot protect its tree should at least choose who eats from it.")})
                quest_step{Objective := "ch1_fruit", Text := "Climb the Skyfruit tree and eat the fruit", AutoFruit := true, Say := array{L("Haru", "Hm. It suits you. Fruit usually knows who it belongs to."), L("Pip", "I made you training dummies! That one's Rust. That one's also Rust. That one's... a bucket. Hit them!")}}
                Goal("ch1_dummy", "Try your fruit power on Pip's dummies", 3)
                TalkTo("sora", "Visit Shrine Keeper Sora at the Star Shrine", array{L("Sora", "Oh, a fruit-bearer! Sit, sit. Every fruit carries a piece of the star. Feed it Essence and it remembers more of what it was."), L("Sora", "Ten Essence for a second star. Take these ten, they're a welcome gift. A first upgrade should never cost anything."), L("Sora", "Your Vault keeps fruit safe, stars and all. Swap here any time. Nothing is lost. The star doesn't forget.")})
        quest_def:
            Id := "mq_ch2"
            Title := "Wind on the Hill"
            Main := true
            Requires := array{"mq_ch1"}
            RewardXP := 80
            RewardNote := "Skyblade"
            Offer := array{L("Sora", "If you mean to fight Rust's people, climb Dojo Hill. Master Kaze teaches the Skyblade. If he feels like it.")}
            Steps := array:
                Goal("ch2_grunts", "Defeat the Eclipse grunts on the Dojo stairs", 2)
                TalkTo("kaze", "Talk to Master Kaze", array{L("Kaze", "You fought your way up instead of walking around. Hm. Brave, or you didn't see the side path. Either way, sit."), L("Kaze", "Five talismans. Cut them before they land. Don't swing harder. Swing sooner.")})
                Goal("ch2_talisman", "Cut the paper talismans", 5)
                TalkTo("kaze", "Talk to Master Kaze", array{L("Kaze", "That's the Skyblade. It's not a sword style. It's a wind style that happens to hold a sword."), L("Kaze", "Rust never sets foot here. He sends four hands to do the grabbing. Take all four hands, and the arm has to come looking for you."), L("Kaze", "Each hand carries a piece of his compass. Read the Wanted Board at the foot of the stairs.")})
                GoalSay("ch2_board", "Read the Wanted Board", 1, array{L("Wanted Board", "WANTED: Bosun Grit, Windmill Fields. Lookout Wren, Cape Lantern Lighthouse. Kettle, the Dry Dock. Quartermaster Moll, whereabouts unknown.")})
        quest_def:
            Id := "mq_ch3"
            Title := "The Silent Mills"
            Main := true
            Requires := array{"mq_ch2"}
            RewardXP := 120
            RewardEssence := 5
            RewardNote := "Compass Needle"
            Steps := array:
                TalkTo("hiro", "Talk to Farmer Hiro at Windmill Fields", array{L("Hiro", "He says the chains come off when we pay. Pay what? He took the grain to pay with."), L("Hiro", "Four mills, four chains. Break them and Grit will come out of that silo roaring.")})
                Goal("ch3_mill", "Break the chains on the windmills", 4)
                Goal("ch3_barn", "Free the farmhands from the big barn", 1)
                GoalSay("ch3_grit", "Defeat Bosun Grit", 1, array{L("Grit", "Fine. FINE. Take the needle. Captain'll have my bolts for this. You know what he's like when he's angry? No, you don't. You will.")})
                TalkTo("hiro", "Tell Farmer Hiro the fields are free", array{L("Hiro", "They're all turning. All four. Mei's going to dance on the silo again and I'm going to pretend I don't see it.")})
        quest_def:
            Id := "mq_ch4"
            Title := "The Light That Hides"
            Main := true
            Requires := array{"mq_ch2"}
            RewardXP := 140
            RewardEssence := 5
            RewardNote := "Compass Lens"
            Steps := array:
                GoalSay("ch4_note", "Search the lighthouse keeper's cottage", 1, array{L("Note", "Gone to fix the lens. If I'm not back, tell no one where the stairs are. - I."), L("Kitsu", "This ivy smells like stairs. Can ivy smell like stairs? It does.")})
                Goal("ch4_stairs", "Climb the hidden cliff stairs", 1)
                GoalSay("ch4_isao", "Free Keeper Isao", 1, array{L("Isao", "She turned my lens backwards. Instead of a light to guide ships home, it spins a wall of cloud around the sea to the south. Somewhere in that cloud is what she's hiding."), L("Isao", "Three mirrors on the balcony. Turn them so the beam touches all three and finds the lens.")})
                GoalSay("ch4_lens", "Turn the mirrors so the beam hits the great lens", 1, array{L("Wren", "Took you long enough. I had money on you giving up at the stairs.")})
                GoalSay("ch4_wren", "Defeat Lookout Wren", 1, array{L("Wren", "Here's your lens. Fog'll stay up anyway: the old wreck's still out there, and only the whole compass will find it. Good luck, Skysailor. I mean it, a little.")})
                TalkTo("isao", "Talk to Keeper Isao", array{L("Isao", "She's a good light. Hundred and twelve years old. Never missed a night. Except these three months. Not her fault."), L("Isao", "When you have the whole compass, come back. We'll turn her up full and see what's in that fog.")})
        quest_def:
            Id := "mq_ch5"
            Title := "Steam and Cannons"
            Main := true
            Requires := array{"mq_ch2"}
            RewardXP := 160
            RewardEssence := 8
            RewardNote := "Compass Gear"
            Steps := array:
                TalkTo("nell", "Find Nell outside the Dry Dock", array{L("Nell", "Those cannons are aimed at the sky. Every airship that tries to leave, boom. If you want to fly again, they have to go. Also I want my dock back. Mostly that one.")})
                Goal("ch5_gun", "Sabotage the ground-guns", 3)
                GoalSay("ch5_valve", "Shut the main boiler valve", 1, array{L("Kettle", "No-no-no-no, that took me SIX WEEKS to calibrate! Do you know how hard it is to aim at a cloud?!")})
                GoalSay("ch5_kettle", "Defeat Kettle and his walking boiler", 1, array{L("Kettle", "I'm not a fighter! I'm an engineer! Here, the gear, take the gear! Please don't tell the Captain I cried.")})
                TalkTo("kettle", "Talk to Kettle", array{L("Kettle", "Help? Her? She threw a wrench at me last week. ...It was a very good throw. Okay.")})
                TalkTo("nell", "Tell Nell the dock is hers again", array{L("Nell", "My dock. My actual dock. It smells like steam and burnt pirate. Perfect."), L("Nell", "He's staying. He knows more about pressure valves than anyone alive and he's terrified of me. Ideal employee.")})
        quest_def:
            Id := "mq_ch6"
            Title := "The Vault Below"
            Main := true
            Requires := array{"mq_ch2"}
            RequiresAny := array{"mq_ch3", "mq_ch4", "mq_ch5"}
            RequiresAnyCount := 2
            RewardXP := 180
            RewardEssence := 10
            RewardNote := "Compass Casing"
            Offer := array{L("Logbook", "Two pieces of the compass. Fumi at the tea house says Old Gen has seen something strange at Cloudpeak Lake.")}
            Steps := array:
                TalkTo("gen", "Talk to Old Gen at Cloudpeak Lake", array{L("Gen", "Copper-heads with crates, every night. In full, out empty. The mountain's swallowing something."), L("Gen", "The old mine door is on the lake shore. It never used to have a lock.")})
                Goal("ch6_enter", "Enter the Rustworks", 1)
                GoalSay("ch6_ledger", "Open the gate in the Ledger Hall", 1, array{L("Moll", "Do you know what all this is worth? No? I do. To the last seed. And you want to give it back. For free. You are a very bad investment, Skysailor.")})
                GoalSay("ch6_moll", "Defeat Quartermaster Moll", 1, array{L("Moll", "The Order will send someone worse than us, you know. Someone who doesn't keep receipts.")})
                Goal("ch6_vault", "Take a Skyfruit from the vault", 1)
        quest_def:
            Id := "mq_ch7"
            Title := "The Compass Points South"
            Main := true
            Requires := array{"mq_ch3", "mq_ch4", "mq_ch5", "mq_ch6"}
            RewardXP := 100
            RewardNote := "Rust Compass"
            Offer := array{L("Logbook", "Needle, lens, gear and casing. Four pieces. Elder Haru will know what to do with them.")}
            Steps := array:
                TalkTo("haru", "Bring the four pieces to Elder Haru", array{L("Haru", "A pirate's compass, blessed on our shrine. My grandmother would faint. Then she'd cheer."), L("Sora", "The pieces are humming. That's not a pirate's tool any more. That's a shard-compass. It wants to point somewhere."), L("Haru", "South-west, into the fog. Isao's light can cut it. Go to the lighthouse.")})
                GoalSay("ch7_lens", "Turn the great lens to full power", 1, array{L("Isao", "So that's where he's been. Lying in the fog like a spider in a jar."), L("Isao", "The Rattlewing. A cloud path is forming from the rim. See Kaze before you walk it.")})
                TalkTo("kaze", "Prepare: talk to Master Kaze", array{L("Kaze", "One more thing. When the anchor swings, don't run from it. Run through it, at the right moment. Grit showed you how slow it is. Rust's is not slow.")})
        quest_def:
            Id := "mq_ch8"
            Title := "Captain Rust"
            Main := true
            Requires := array{"mq_ch7"}
            RewardXP := 400
            RewardEssence := 20
            RewardNote := "Title: Rustbreaker"
            Steps := array:
                GoalSay("ch8_path", "Cross the cloud path to the Rattlewing", 1, array{L("Rust", "Another boat. Another fool. Cloudhaven grows them like fruit.")})
                GoalSay("ch8_board", "Board the Rattlewing", 1, array{L("Rust", "Four of my crew. Four. And they sent a child in a paper boat."), L("Rust", "Do you know how long I've been standing on this deck? Long enough to stop needing to sleep. Long enough to stop needing to forgive.")})
                GoalSay("ch8_rust", "Defeat Captain Rust", 1, array{L("Rust", "Huh. Quiet. It's... quiet in here."), L("Rust", "They promised it would keep me going forever. Never said what for."), L("Rust", "The Order doesn't lose, Skysailor. It just sends the next one. Lantern Woods... the trees there whisper. Ask them who's listening.")})
        quest_def:
            Id := "mq_epilogue"
            Title := "Cloudhaven Breathes"
            Main := true
            Requires := array{"mq_ch8"}
            RewardXP := 150
            RewardNote := "Title: Friend of Cloudhaven"
            Steps := array:
                TalkTo("haru", "Return to Elder Haru", array{L("Haru", "Blossoms. In winter. Old trees know when to celebrate."), L("Haru", "By the old tree and the new blossom, I name you Friend of Cloudhaven. Wear the charm. It's only a seed. So was the tree.")})
                TalkTo("nell", "Check on the Dandelion with Nell", array{L("Nell", "She's nearly there. A sail, a mast, a lift crystal and steam cores, and she'll fly better than before she got shot.")})
                GoalSay("epi_vell", "Go to the Sky Harbour", 1, array{L("Vell", "Captain Rust was a rental. Rentals break. I'm told your name is Skysailor. Mine is Vell."), L("Vell", "Remember it: you'll hear it again in Lantern Woods. Or rather, you won't. The woods are very quiet these days."), L("Logbook", "Cloudhaven is free! Lantern Woods unlocks at level 10.")})

# ---------------------------------------------------------------------------
# Side quests
# ---------------------------------------------------------------------------
MakeCloudhavenSideQuests()<transacts>:[]quest_def =
    array:
        quest_def:
            Id := "s1_fox_eyes"
            Title := "Lights in the Fox Eyes"
            Requires := array{"mq_ch1"}
            RewardXP := 150
            RewardEssence := 15
            RewardNote := "Title: Fox Friend"
            Offer := array{L("Kitsu", "There are charms, little paper ones, with my face on. People used to leave them for me. The pirates scattered them all over. If you find them, I'll get my glow back. And I'll show you things.")}
            Steps := array:
                GoalSay("s1_charm", "Find Kitsu's fox charms", 7, array{L("Kitsu", "Seven! You found all seven! Okay. Okay okay okay. I'm going to show you something nobody's seen in a hundred years. Don't tell the pigeons."), L("Kitsu", "Behind the lower waterfall on Cloudpeak. Follow me!")})
                GoalSay("s1_den", "Follow Kitsu to the Fox Den", 1, array{L("Kitsu", "My den! It still glows! Open the chest, open the chest!")})
        quest_def:
            Id := "s2_kite"
            Title := "Pip's Kite"
            Giver := "pip"
            Requires := array{"mq_ch1"}
            RewardXP := 60
            RewardEssence := 5
            RewardNote := "Title: Kite Catcher"
            Offer := array{L("Pip", "My kite flew all the way to Kite Rock and Grandpa says I'm not allowed on the cloud paths 'cause I'm 'eight' and 'reckless'. You're not eight. Please?")}
            Busy := array{L("Pip", "Kite Rock! End of the first cloud path! It's the red one with the fish on it!")}
            Steps := array:
                Goal("s2_rock", "Walk the cloud path to Kite Rock", 1)
                Goal("s2_scouts", "Defeat the Eclipse scouts on Kite Rock", 2)
                Goal("s2_take", "Take the kite from the dead tree", 1)
                TalkTo("pip", "Bring the kite back to Pip", array{L("Pip", "MY KITE! You're the best Skysailor ever. You're the only Skysailor ever, but still!")})
        quest_def:
            Id := "s3_market"
            Title := "The Market Reopens"
            Giver := "momo"
            Requires := array{"mq_ch1"}
            RewardXP := 200
            RewardNote := "Momo's Rice Balls"
            Offer := array{L("Momo", "Every blossom season I make the Festival Bento. One thing from every corner of the island. Rust can take the fruit, but he's not taking my bento. You'll fetch? Good child."), L("Momo", "Sky salt, mill flour, lake trout, wild honey, cliff herbs, and a kettle that isn't copper.")}
            Busy := array{L("Momo", "Still missing some. Don't make that face, every ingredient is an adventure.")}
            Steps := array:
                Goal("s3_ingredient", "Gather the six bento ingredients", 6)
                TalkTo("momo", "Bring the ingredients to Auntie Momo", array{L("Momo", "There. A Festival Bento, and a sack of rice balls for the road. Come back for more whenever. No, you don't pay. Who taught you to pay?")})
        quest_def:
            Id := "s4_return"
            Title := "Return to Sender"
            Giver := "haru"
            Requires := array{"mq_ch6"}
            RewardXP := 180
            RewardEssence := 15
            RewardNote := "Title: Courier of Cloudhaven"
            Offer := array{L("Haru", "These came out of Moll's vault. Little things. A drum, a fan, a float. Little things are what a town is made of. Would you carry them home?")}
            Busy := array{L("Haru", "A float for Gen, a fan for Fumi, a drum for Pip, a compass for Tomo, a banner for Kaze, seeds for Hiro.")}
            Steps := array:
                Goal("s4_delivery", "Bring the six heirlooms home", 6)
                TalkTo("haru", "Return to Elder Haru", array{L("Haru", "Every door you knocked on is a little lighter today. Thank you.")})
        quest_def:
            Id := "s5_bell"
            Title := "A Bell for the Harbour"
            Giver := "tomo"
            Requires := array{"mq_ch8"}
            RewardXP := 50
            Offer := array{L("Tomo", "Is that... Rust's bell? Bring it here. Every ship that lands should hear it rang for something good, once.")}
            Busy := array{L("Tomo", "The harbour arch, at the top of the pier stairs. There's a hook that's been empty for years.")}
            Steps := array:
                GoalSay("s5_hang", "Hang the Captain's Bell on the harbour arch", 1, array{L("Tomo", "Listen to that. Three months of quiet, and now that. Ring it whenever you like, Skysailor.")})
        quest_def:
            Id := "s6_trials"
            Title := "The Dojo Trials"
            Giver := "kaze"
            Requires := array{"mq_ch2"}
            RewardXP := 180
            RewardNote := "Skyblade mastery"
            Offer := array{L("Kaze", "You want to know the secret of the Skyblade? There isn't one. There's practice, and there's lying about practice."), L("Kaze", "Three trials on the terrace: Wind, Stone and Water. Start with whichever scares you least.")}
            Busy := array{L("Kaze", "Sit. Breathe. No, the other way. Out first. Then go and finish the trials.")}
            Steps := array:
                Goal("s6_trial", "Clear the trials of Wind, Stone and Water", 3)
                TalkTo("kaze", "Return to Master Kaze", array{L("Kaze", "Hm. Not bad. Ten thousand cuts and the wind starts cutting with you. You have nine thousand left.")})
        quest_def:
            Id := "s7_duel1"
            Title := "Aiko's Challenge"
            Giver := "aiko"
            Requires := array{"mq_ch2"}
            RewardXP := 80
            Offer := array{L("Aiko", "So you're the one Master Kaze handed a blade to on day one. I've been here four years. Four."), L("Aiko", "One duel. Dash Cut only. If you're as good as he thinks, prove it.")}
            Busy := array{L("Aiko", "The duel ring, behind the Dojo. I'll be there. I'm always there.")}
            Steps := array:
                GoalSay("s7_win1", "Win the first duel against Aiko", 1, array{L("Aiko", "...Lucky. Again later. I mean it.")})
        quest_def:
            Id := "s7_duel2"
            Title := "Aiko's Challenge: Round Two"
            Giver := "aiko"
            Requires := array{"s7_duel1"}
            RequiresAny := array{"mq_ch3", "mq_ch4", "mq_ch5"}
            RequiresAnyCount := 2
            RewardXP := 120
            Offer := array{L("Aiko", "I learned to parry. When I flash red, don't swing. Or do. Learn the hard way, like me.")}
            Steps := array:
                GoalSay("s7_win2", "Win the second duel against Aiko", 1, array{L("Aiko", "Again?! ...Fine. One more. After Rust. If you live.")})
        quest_def:
            Id := "s7_duel3"
            Title := "Aiko's Challenge: The Last Round"
            Giver := "aiko"
            Requires := array{"s7_duel2", "mq_ch8"}
            RewardXP := 160
            RewardNote := "Title: Kaze's Other Student"
            Offer := array{L("Aiko", "You beat a pirate captain. Good. Now beat me. Everything I've got, this time.")}
            Steps := array:
                GoalSay("s7_win3", "Finish the last duel against Aiko", 1, array{L("Aiko", "...A draw. Fine. You're good. Don't tell him I said that."), L("Aiko", "Next island, you'd better not lose to anything with leaves. I'd never live it down.")})
        quest_def:
            Id := "s8_scarecrows"
            Title := "Scarecrow Watch"
            Giver := "hiro"
            Requires := array{"mq_ch3"}
            RewardXP := 120
            RewardNote := "A Common Skyfruit"
            Offer := array{L("Hiro", "Grit's gone but something's still watching my fields. Some of those scarecrows... I swear they moved.")}
            Busy := array{L("Hiro", "That one has shoes. Scarecrows don't wear shoes. Who wears shoes in a field?!")}
            Steps := array:
                Goal("s8_fake", "Unmask the fake scarecrows", 5)
                TalkTo("hiro", "Return to Farmer Hiro", array{L("Hiro", "Five spies in straw hats. In MY fields. Take this, it grew behind the barn. Fair's fair.")})
        quest_def:
            Id := "s9_seeds"
            Title := "Seeds on the Wind"
            Giver := "mei"
            Requires := array{"mq_ch3"}
            RewardXP := 100
            RewardEssence := 10
            Offer := array{L("Mei", "Seed bags go on the high terraces. Too high to climb. Not too high to fly. Want to see who's faster?")}
            Busy := array{L("Mei", "Stand in front of a mill and jump when the gust comes. Then glide!")}
            Steps := array:
                Goal("s9_terrace", "Carry seed bags to the high terraces", 5)
                TalkTo("mei", "Return to Mei", array{L("Mei", "You made the silo top! Nobody makes the silo top except me. Okay, you can come up here. Sometimes.")})
        quest_def:
            Id := "s10_fishing"
            Title := "Cloud Fishing"
            Giver := "gen"
            Requires := array{"mq_ch1"}
            RewardXP := 100
            RewardNote := "Gen's Lure"
            Offer := array{L("Gen", "Ever caught a fish that glows? Lake's full of 'em, thanks to the falls. Here, take the old rod."), L("Gen", "Mistfin by the reeds, Blushcarp at the river mouth, Pebble Eel in the deep.")}
            Busy := array{L("Gen", "Caught a fish this big once. No, bigger. No, it got away. But it was that big.")}
            Steps := array:
                Goal("s10_fish", "Catch the three lake fish", 3)
                TalkTo("gen", "Show Old Gen your catch", array{L("Gen", "All three. Hm. You've got the patience. The Skyfin bites under the splash. About one in thirty casts. I counted. I've had a lot of time.")})
        quest_def:
            Id := "s10_skyfin"
            Title := "The Skyfin"
            Giver := "gen"
            Requires := array{"s10_fishing"}
            RewardEssence := 20
            RewardNote := "Title: Skyfin Whisperer"
            Offer := array{L("Gen", "Still thinking about the Skyfin, eh? Under the waterfall splash. One in thirty. Good luck.")}
            Steps := array:
                Goal("s10_skyfin_catch", "Catch the Skyfin under the waterfall", 1)
                TalkTo("gen", "Show Old Gen the Skyfin", array{L("Gen", "...Well I'll be. Forty years. You did it in an afternoon. I'm going to need a minute.")})
        quest_def:
            Id := "s11_falls"
            Title := "Above the Falls"
            Giver := "taku"
            Requires := array{"mq_ch2"}
            RewardXP := 120
            RewardEssence := 10
            Offer := array{L("Taku", "Every morning I climb to ring the chimes. This morning my knee said no. Knees are honest. Mountains are patient."), L("Taku", "Three chimes: above the falls, on the ledge, at the top. Ring them for me? The mountain likes to be said good morning to.")}
            Busy := array{L("Taku", "Up, up, up. The wet rocks beside the falls are the stairs. Mostly.")}
            Steps := array:
                Goal("s11_chime", "Ring the three wind chimes of Cloudpeak", 3)
                TalkTo("taku", "Return to Brother Taku", array{L("Taku", "I heard all three from down here. Beautiful. They say you can see the next island from the top on a clear day. I've never had a clear day. Tell me if you do.")})
        quest_def:
            Id := "s12_herbalist"
            Title := "The Herbalist's Lantern"
            Giver := "yuna_note"
            Requires := array{"mq_ch2"}
            RewardXP := 120
            RewardNote := "Yuna's Moss Tonic"
            Offer := array{L("Note", "Gone for moonmoss. Back by supper. If I'm not: follow the petals. - Yuna")}
            Steps := array:
                Goal("s12_petal", "Follow the trail of lantern petals", 8)
                GoalSay("s12_bruiser", "Defeat the Rust Bruiser under Yuna's tree", 1, array{L("Yuna", "I'm not stuck. I'm observing the bruiser. From above. For science.")})
                TalkTo("yuna", "Talk to Yuna", array{L("Yuna", "Fine. Thank you. Mostly for the bruiser part. The science part was going great."), L("Yuna", "Moss Tonic. Drink it slowly. Tastes like a rainy Tuesday. Works like magic. Free refills at my stall.")})
        quest_def:
            Id := "s13_lamps"
            Title := "Lamps for the Lost"
            Giver := "isao"
            Requires := array{"mq_ch4"}
            RewardXP := 240
            RewardEssence := 15
            Offer := array{L("Isao", "Every islet used to have a guide lamp. Ships found us by them. Light them again, would you?"), L("Isao", "Kite Rock, Starfall Islet, and one more that the fog is still hiding.")}
            Busy := array{L("Isao", "Kite Rock, Starfall Islet, and the old wreck once the fog lifts. I'll see each one from up here.")}
            Steps := array:
                Goal("s13_lamp", "Light the guide lamps on the three islets", 3)
                TalkTo("isao", "Return to Keeper Isao", array{L("Isao", "Three lamps. That's three fewer ships that have to fly blind. Thank you, Skysailor.")})
        quest_def:
            Id := "s14_dandelion"
            Title := "Wings for the Dandelion"
            Giver := "nell"
            Requires := array{"mq_ch5"}
            RewardXP := 200
            RewardNote := "Airship repaired"
            Offer := array{L("Nell", "Your Dandelion needs a sail, a mast, a lift crystal and steam cores. Get me those and she'll fly better than she did before she got shot."), L("Nell", "Sailcloth from Momo, a Galewood trunk from the forest, a crystal from Starfall Islet, and five cores out of Rust's bots.")}
            Busy := array{L("Nell", "Sail, mast, crystal, cores. And don't dent the crystal.")}
            Steps := array:
                Goal("s14_part", "Gather sailcloth, a Galewood mast and a lift crystal", 3)
                Goal("s14_core", "Collect steam cores from Rust's bots", 5)
                quest_step{Objective := "s14_rust", Text := "Defeat Captain Rust so the sky is safe to fly", AutoQuestDone := "mq_ch8"}
                TalkTo("nell", "Bring everything to Nell", array{L("Nell", "She's patched, she's proud, and she's only a little bit held together with Kettle's rivets."), L("Kettle", "Those rivets are rated for storms! Probably!")})
        quest_def:
            Id := "s15_wager"
            Title := "The Wager on the Roofs"
            Giver := "wren"
            Requires := array{"mq_ch8"}
            RewardXP := 120
            RewardNote := "Title: Roof Runner"
            Offer := array{L("Wren", "Lost my job. Kept my legs. Bet you can't follow my route down to Starfall. I'll even give you a head start. No, I won't.")}
            Busy := array{L("Wren", "Roofs, the gate tower, then the rings down to Starfall. Try to keep up with my ghost.")}
            Steps := array:
                Goal("s15_finish", "Finish Wren's roof run to Starfall Islet", 1)
                TalkTo("wren", "Collect your winnings from Wren", array{L("Wren", "A bet's a bet. I'm a pirate, not a cheat.")})

# ---------------------------------------------------------------------------
# Bounty Board (Clerk Saburo): repeatable, no daily reset, no limit.
# ---------------------------------------------------------------------------
MakeCloudhavenBounties()<transacts>:[]quest_def =
    array:
        quest_def:
            Id := "b_grunts"
            Title := "Bounty: Eclipse Grunts"
            Giver := "saburo"
            Requires := array{"mq_ch2"}
            Repeatable := true
            RewardXP := 40
            RewardEssence := 3
            Offer := array{L("Saburo", "Bounty! Ten Eclipse grunts, anywhere on the island. Posted, stamped and fully legal.")}
            Busy := array{L("Saburo", "The stamp stays dry until the bounty's done. Rules are rules.")}
            Steps := array:
                Goal("kill_grunt", "Defeat Eclipse grunts", 10)
                TalkTo("saburo", "Report to Clerk Saburo", array{L("Saburo", "Stamped! Paid! Next one's already up. No hurry.")})
        quest_def:
            Id := "b_bots"
            Title := "Bounty: Rust Deckhands"
            Giver := "saburo"
            Requires := array{"mq_ch2"}
            Repeatable := true
            RewardXP := 40
            RewardEssence := 3
            Offer := array{L("Saburo", "Bounty! Five of Rust's deckhand bots. The clanking keeps me up at night.")}
            Busy := array{L("Saburo", "Five bots. I can still hear clanking.")}
            Steps := array:
                Goal("kill_bot", "Defeat Rust deckhand bots", 5)
                TalkTo("saburo", "Report to Clerk Saburo", array{L("Saburo", "Stamped! There's always more pirates than paperwork. No, wait, other way round.")})
        quest_def:
            Id := "b_bruiser"
            Title := "Bounty: Rust Bruiser"
            Giver := "saburo"
            Requires := array{"mq_ch2"}
            Repeatable := true
            RewardXP := 60
            RewardEssence := 5
            Offer := array{L("Saburo", "Bounty! One Rust Bruiser. The big ones with the boiler bellies. Please be careful. I'd have to file a form.")}
            Busy := array{L("Saburo", "One Bruiser. You'll know it when it hits you.")}
            Steps := array:
                Goal("kill_bruiser", "Defeat a Rust Bruiser", 1)
                TalkTo("saburo", "Report to Clerk Saburo", array{L("Saburo", "A Bruiser! Stamped twice. I've never stamped anything twice. What a day.")})
