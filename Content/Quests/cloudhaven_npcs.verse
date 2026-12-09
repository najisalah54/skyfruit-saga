using { /Verse.org/Simulation }

# Lines of Cloudhaven's NPCs that do not belong to a quest step, from
# docs/cloudhaven/npcs.md: a first greeting, idle barks, and the lines they use
# once Captain Rust is defeated. Quest lines live in cloudhaven_quests.verse.
# Text rules: plain ASCII, no curly braces and no double quotes inside a line.
MakeCloudhavenNpcs<public>()<transacts>:[]npc_def =
    array:
        npc_def:
            Id := "tomo"
            Name := "Tomo"
            Idle := array{"I swept Pier 3 this morning. And yesterday. And every day. Someone has to be ready.", "If you see a ship in the sky, any ship, tell me. Unless it's shooting. Then tell me louder.", "The Dandelion, hm? Small. Brave. Like her captain, I'm guessing."}
            Free := array{"Three ships asked to land this morning. Three! I nearly cried into my whistle.", "Pier 3, berth's yours. Lantern Woods is a long sail. Pack snacks. Momo will insist anyway."}
        npc_def:
            Id := "haru"
            Name := "Haru"
            Idle := array{"I've watched this tree for seventy years. It has never once been in a hurry.", "Pip! Off the branch! ...He's not on the branch. He was going to be.", "Four of Rust's people, four pieces of his compass. Kaze is right. Take the hands, and the arm comes looking."}
            Free := array{"Blossoms. In winter. Old trees know when to celebrate."}
        npc_def:
            Id := "pip"
            Name := "Pip"
            First := array{L("Pip", "You came off the sky! In a boat! That's the coolest thing that's ever happened here!")}
            Idle := array{"When I'm big I'm getting a ship with TWO sails. And a cannon. A nice cannon. For fireworks.", "Are you gonna fight Rust? Can I watch? From really far away? Grandpa says really really far."}
            Free := array{"Everyone's saying your name in the market! Well, they're saying 'the Skysailor'. Which is your name. Probably."}
        npc_def:
            Id := "momo"
            Name := "Momo"
            First := array{L("Momo", "Look at you, all bones and bruises! When's the last time you ate? Don't answer. Here.")}
            Idle := array{"Empty stalls, empty stalls. Thirty years I've cooked in this market and I've never seen it this hungry.", "Old festival banners? For a sail? Take them, take them. They've hung in a cupboard long enough."}
            Free := array{"Full stalls! Full! Somebody hold me, I'm going to cry into the soup."}
        npc_def:
            Id := "sora"
            Name := "Sora"
            Idle := array{"Did you know every Skyfruit tree is a little bit the same tree? Because it's the same star!", "Third star unlocks Ascension. I've only read about it. Could you... do it near me? For research?", "Releasing a fruit means someone else can find it. It's not losing. It's planting."}
            Free := array{"The shrine glows brighter since the Core broke. I think the star noticed."}
        npc_def:
            Id := "fumi"
            Name := "Fumi"
            First := array{L("Fumi", "A new face! Tea's free for heroes. Is that what you are? We'll find out.")}
            Idle := array{"Hiro's mills stopped turning. Grit's lot sit on the silo like crows on a fence.", "Isao's lamp went strange. Points out to sea, makes fog. Fog! On a sunny morning!", "Nell's been hiding near her family's dock. Poor girl. Someone ought to help her.", "Old Gen says crates go into the mountain at night. Gen exaggerates. But not about crates."}
            Free := array{"The festival! I've already heard three love confessions and one very bad song.", "Forty years married and I still fan myself when he smiles."}
        npc_def:
            Id := "kaze"
            Name := "Kaze"
            Idle := array{"Aiko thinks I don't see her practising at night. I do. I also see her falling in the pond.", "Sit. Breathe. No, the other way. Out first.", "Ten thousand cuts and the wind starts cutting with you."}
            Free := array{"So. You won. Now the hard part: staying the same person who won.", "The banner? Hm. It was crooked anyway. Now it'll be crooked in the right place."}
        npc_def:
            Id := "aiko"
            Name := "Aiko"
            Idle := array{"Four years. FOUR.", "Ha! Go again whenever you're ready. I'll be here. I'm always here."}
            Free := array{"When you get to the next island, write. Not to me. To the Dojo. I'll happen to read it."}
        npc_def:
            Id := "saburo"
            Name := "Saburo"
            First := array{L("Saburo", "Bounties! Posted, stamped and fully legal. The Eclipse Order did not authorise them, which is the best part.")}
            Idle := array{"Three months of no bounties. I filed my own handwriting. Alphabetically."}
            Free := array{"Leftover crew are still hiding in the hedges. Not dangerous. Just embarrassing. Still pays!"}
        npc_def:
            Id := "hiro"
            Name := "Hiro"
            Idle := array{"Listen to that creak. Best music on the island.", "That one's real! That's Mister Hay! He's been with us for years!"}
            Free := array{"Flour for Momo, grain for the town, and gusts for whoever wants to fly. Good year after all.", "Seeds from the first tree. My grandmother's grandmother kept these."}
        npc_def:
            Id := "mei"
            Name := "Mei"
            First := array{L("Mei", "The mills blow you up really high when they're turning. Dad says it's dangerous. Dad also says the cows are dangerous.")}
            Idle := array{"Jump right when the sail passes the top. That's when the gust is strongest."}
            Free := array{"When I'm older I'm gonna ride a gust all the way to the next island. Don't tell Dad."}
        npc_def:
            Id := "gen"
            Name := "Old Gen"
            First := array{L("Old Gen", "Shh. You'll scare the clouds. Fish bite better when the clouds are calm.")}
            Idle := array{"Caught a fish this big once. No, bigger. No, it got away. But it was that big.", "My father carved my first float. Best float on the lake."}
            Free := array{"Lake's quieter now. Fish are louder. Funny how that works."}
        npc_def:
            Id := "taku"
            Name := "Brother Taku"
            Idle := array{"Knees are honest. Mountains are patient.", "The mountain likes to be said good morning to."}
            Free := array{"The fog in the south is gone. The mountain told me. Well, the chimes did. Well, you did."}
        npc_def:
            Id := "yuna"
            Name := "Yuna"
            Idle := array{"Moonmoss only grows where a star shard's light still lingers. This whole forest is a bit starry, if you know where to look."}
            Free := array{"Business is good! Everyone wants tonic after the festival. I can't think why."}
        npc_def:
            Id := "yuna_note"
            Name := "Note"
            Idle := array{"Gone for moonmoss. Back by supper. If I'm not: follow the petals. - Yuna"}
        npc_def:
            Id := "isao"
            Name := "Isao"
            Idle := array{"She's a good light. Hundred and twelve years old. Never missed a night. Except these three months. Not her fault.", "Start from the lamp and follow the light, not from the lens backwards. Light only goes one way. Unlike pirates."}
            Free := array{"Ships on the horizon. I count them out loud. I've never been so happy to count."}
        npc_def:
            Id := "nell"
            Name := "Nell"
            Idle := array{"Kettle's going to have a fit. I can't wait.", "A wrench solves most things. The rest, a bigger wrench."}
            Free := array{"Ships are booking repairs already. I'm going to be rich. In gratitude. Mostly gratitude."}
        npc_def:
            Id := "kettle"
            Name := "Kettle"
            Idle := array{"A kettle without copper? That's like a fish without water. Give me ten minutes.", "Those rivets are rated for storms! Probably!"}
            Free := array{"Nell lets me sleep in the tool shed. It has a window. I've never had a window."}
        npc_def:
            Id := "grit"
            Name := "Grit"
            Idle := array{"Hiro says if I carry sacks for a year, we're even. I'm good at carrying. I'm GREAT at carrying."}
        npc_def:
            Id := "wren"
            Name := "Wren"
            Idle := array{"Rust paid well and never asked how I did it. The Order asks everything. You'll see."}
        npc_def:
            Id := "moll"
            Name := "Moll"
            Idle := array{"I'm doing an inventory. Of nothing. It's surprisingly relaxing."}
        npc_def:
            Id := "rust"
            Name := "Rust"
            Idle := array{"Still here. Slower. Turns out a heart's allowed to be slow.", "My first ship was called the Morning Gull. Small, like yours. I'd forgotten that."}
