using { /Verse.org/Simulation }

# One spoken line: who says it and what they say. Shown in the dialogue box.
dialog_line<public> := struct:
    Speaker:string
    Text:string

# Short way to write a line in the quest data.
L<public>(Speaker:string, Text:string)<transacts>:dialog_line =
    dialog_line{Speaker := Speaker, Text := Text}

NoLines<public>:[]dialog_line = array{}

# One objective of a quest. It is done when Objective has been reported Count times.
# - A talk step uses the objective "talk:<npc id>": talking to that NPC completes it
#   and the NPC says the Say lines.
# - Any other objective id is reported by a quest_objective_device in the world.
# - AutoFruit: done as soon as the player has an active Skyfruit.
# - AutoQuestDone: done as soon as that other quest is finished.
quest_step<public> := struct:
    Objective:string
    Text:string
    Count:int = 1
    Say:[]dialog_line = array{}
    AutoFruit:logic = false
    AutoQuestDone:string = ""

# A quest: a list of steps done in order.
quest_def<public> := class:
    Id<public>:string
    Title<public>:string
    # NPC id that hands out the quest when you talk to them. Empty: the quest
    # starts by itself as soon as its requirements are met.
    Giver<public>:string = ""
    # Quests that must all be finished first.
    Requires<public>:[]string = array{}
    # At least RequiresAnyCount of these must be finished first.
    RequiresAny<public>:[]string = array{}
    RequiresAnyCount<public>:int = 0
    # Said when the quest starts.
    Offer<public>:[]dialog_line = array{}
    # Said by the giver when you talk to them while the quest is running.
    Busy<public>:[]dialog_line = array{}
    Steps<public>:[]quest_step = array{}
    RewardXP<public>:int = 0
    RewardEssence<public>:int = 0
    # Shown in the reward toast, for example a title or an item.
    RewardNote<public>:string = ""
    # Main-quest chapters show "CHAPTER" instead of "QUEST" on the tracker.
    Main<public>:logic = false
    # A repeatable quest can be taken again after it is finished (bounties).
    Repeatable<public>:logic = false

# Lines of one NPC that do not belong to a quest.
npc_def<public> := class:
    Id<public>:string
    Name<public>:string
    # Said the first time you talk to them when no quest line applies.
    First<public>:[]dialog_line = array{}
    # One is picked at random when nothing else applies.
    Idle<public>:[]string = array{}
    # Used instead of Idle once Captain Rust is defeated.
    Free<public>:[]string = array{}

QuestNone<public>:int = 0
QuestActive<public>:int = 1
QuestDone<public>:int = 2

# One player's quest progress. Kept in memory for the session: when the save
# system (issue #7) lands, these maps are what it has to store.
quest_log<public> := class:
    var States:[string]int = map{}
    var StepIndex:[string]int = map{}
    var Counts:[string]int = map{}
    var Completions:[string]int = map{}
    # One-time things already counted: "objective|key" and "met:<npc id>".
    var Found:[string]logic = map{}
    var Tracked:string = ""
    var XP:int = 0

    GetState<public>(Id:string)<transacts>:int =
        States[Id] or QuestNone

    GetStep<public>(Id:string)<transacts>:int =
        StepIndex[Id] or 0

    GetCount<public>(Id:string)<transacts>:int =
        Counts[Id] or 0

    GetCompletions<public>(Id:string)<transacts>:int =
        Completions[Id] or 0

    HasFound<public>(Key:string)<transacts><decides>:void =
        Found[Key]?

    SetState<public>(Id:string, Value:int):void =
        if (set States[Id] = Value) {}

    SetStep<public>(Id:string, Value:int):void =
        if (set StepIndex[Id] = Value) {}

    SetCount<public>(Id:string, Value:int):void =
        if (set Counts[Id] = Value) {}

    AddCompletion<public>(Id:string):void =
        if (set Completions[Id] = GetCompletions(Id) + 1) {}

    MarkFound<public>(Key:string):void =
        if (set Found[Key] = true) {}

# Splits Text into lines of at most MaxChars characters, breaking at spaces.
WrapText<public>(Text:string, MaxChars:int):[]string =
    var Lines:[]string = array{}
    var Current:string = ""
    var Word:string = ""
    for (C : Text + " "):
        if (C = ' '):
            if (Word.Length > 0):
                if (Current.Length = 0):
                    set Current = Word
                else if (Current.Length + 1 + Word.Length <= MaxChars):
                    set Current = Current + " " + Word
                else:
                    set Lines += array{Current}
                    set Current = Word
                set Word = ""
        else:
            set Word += array{C}
    if (Current.Length > 0):
        set Lines += array{Current}
    Lines
