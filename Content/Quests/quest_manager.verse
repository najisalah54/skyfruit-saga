using { /Fortnite.com/UI }
using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Random }
using { /UnrealEngine.com/Temporary/UI }
using { /slappy_salah@fortnite.com/skyfruitsaga/Powers }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Icons }

# Owns every player's quest progress for the island and shows it on the HUD.
# The world talks to it through three small devices (see quest_devices.verse):
# - npc_talk_device         "Talk to <name>" prompt on an NPC      -> Talk
# - quest_objective_device  a button, a trigger zone or a guard     -> Report
# - quest_reaction_device   does something when a quest moves on    <- ProgressEvent
# The quests and the NPC lines themselves are data (cloudhaven_quests.verse and
# cloudhaven_npcs.verse): a new quest is a new entry there, not new code.
quest_manager_device<public> := class(creative_device):
    # Star Essence rewards and toasts go through the power manager.
    @editable PowerManager:power_manager_device = power_manager_device{}
    # Seconds between two Kitsu hints for the same player, so Kitsu never nags.
    @editable KitsuQuietSeconds:float = 30.0
    # Print every step to the log while building.
    @editable DebugLog:logic = true

    # Fired whenever a quest moves on, with the player and a key:
    #   "start:<quest id>"   "step:<quest id>:<step number>"   "done:<quest id>"
    # Step numbers start at 1: "step:mq_ch3:2" means the second step has just begun.
    ProgressEvent<public>:event(tuple(agent, string)) = event(tuple(agent, string)){}

    var QuestDefs:[]quest_def = array{}
    var Npcs:[string]npc_def = map{}
    var Logs:[agent]quest_log = map{}
    var Huds:[agent]quest_hud = map{}
    var LastKitsuAt:[agent]float = map{}

    OnBegin<override>()<suspends>:void =
        set QuestDefs = MakeCloudhavenQuests()
        for (Npc : MakeCloudhavenNpcs()):
            if (set Npcs[Npc.Id] = Npc) {}
        Playspace := GetPlayspace()
        for (Player : Playspace.GetPlayers()):
            OnPlayerAdded(Player)
        Playspace.PlayerAddedEvent().Subscribe(OnPlayerAdded)
        Print("[Quests] ready with {QuestDefs.Length} quest(s) and {Npcs.Length} NPC(s)")
        # Steps that finish by themselves (first fruit eaten, another quest done).
        loop:
            Sleep(1.0)
            for (Player : Playspace.GetPlayers()):
                CheckAutoSteps(Player)

    OnPlayerAdded(Player:player):void =
        Hud := quest_hud{Dialog := MakeDialogBox(), Tracker := MakeQuestTracker()}
        if (set Huds[Player] = Hud, UI := GetPlayerUI[Player]):
            Hud.Show(UI)
        StartOpenQuests(Player, GetLog(Player))
        RefreshTracker(Player)

    GetLog(Agent:agent):quest_log =
        if (PlayerLog := Logs[Agent]):
            PlayerLog
        else:
            NewLog := quest_log{}
            if (set Logs[Agent] = NewLog) {}
            NewLog

    # ---- Called by the devices ----

    # The player pressed the "Talk" prompt of an NPC.
    Talk<public>(Agent:agent, NpcId:string):void =
        PlayerLog := GetLog(Agent)
        # Already talking: the prompt skips to the next line.
        if (Hud := Huds[Agent], Hud.Dialog.IsTalking[]):
            Hud.Dialog.Skip()
            return
        # 1. A running quest is waiting for a talk with this NPC.
        Answer := Progress(Agent, "talk:{NpcId}", "")
        if (Lines := Answer?, Lines.Length > 0):
            Speak(Agent, Lines)
            return
        # 2. This NPC has a new quest for the player.
        if (Quest := NextOffer[PlayerLog, NpcId]):
            StartQuest(Agent, PlayerLog, Quest)
            return
        # 3. A quest of this NPC is running.
        var BusyLines:[]dialog_line = array{}
        for (Quest : QuestDefs, BusyLines.Length = 0, Quest.Giver = NpcId, PlayerLog.GetState(Quest.Id) = QuestActive):
            set BusyLines = Quest.Busy
        if (BusyLines.Length > 0):
            Speak(Agent, BusyLines)
            return
        # 4. Small talk.
        if (Npc := Npcs[NpcId]):
            if (not PlayerLog.HasFound["met:{NpcId}"], Npc.First.Length > 0):
                PlayerLog.MarkFound("met:{NpcId}")
                Speak(Agent, Npc.First)
            else:
                Pool := if (IslandFreed[PlayerLog], Npc.Free.Length > 0) then Npc.Free else Npc.Idle
                Pick := if (Pool.Length > 1) then GetRandomInt(0, Pool.Length - 1) else 0
                if (Text := Pool[Pick]):
                    Speak(Agent, array{L(Npc.Name, Text)})
        else if (DebugLog?):
            Print("[Quests] no NPC data for '{NpcId}'")

    # Something happened in the world: a button was pressed, a zone entered, an
    # enemy defeated. Key makes it count only once per player (a collectible);
    # leave it empty for things that may count again (enemies).
    # Returns true when a running quest needed it.
    Report<public>(Agent:agent, Objective:string, Key:string):logic =
        Answer := Progress(Agent, Objective, Key)
        if (Lines := Answer?):
            Speak(Agent, Lines)
            true
        else:
            false

    # One line in the dialogue box from anyone, for example a boss bark.
    Say<public>(Agent:agent, Speaker:string, Text:string):void =
        Speak(Agent, array{L(Speaker, Text)})

    # A hint from Kitsu. Only once the player has met Kitsu (chapter 1, the Fox
    # Gate), and at most one per KitsuQuietSeconds.
    KitsuHint<public>(Agent:agent, Text:string):void =
        PlayerLog := GetLog(Agent)
        Now := GetSimulationElapsedTime()
        LastHint := LastKitsuAt[Agent] or -1000.0
        if (PlayerLog.HasFound["met:kitsu"], Now - LastHint >= KitsuQuietSeconds):
            if (set LastKitsuAt[Agent] = Now) {}
            Speak(Agent, array{L("Kitsu", Text)})

    IsQuestDone<public>(Agent:agent, QuestId:string)<transacts><decides>:void =
        Logs[Agent].GetState(QuestId) = QuestDone

    IsQuestActive<public>(Agent:agent, QuestId:string)<transacts><decides>:void =
        Logs[Agent].GetState(QuestId) = QuestActive

    # Quest XP earned so far. The level system (issue #8) can read this.
    GetQuestXP<public>(Agent:agent)<transacts>:int =
        if (PlayerLog := Logs[Agent]) then PlayerLog.XP else 0

    # ---- Progress ----

    # Counts Objective for every running quest that is waiting on it.
    # Fails (false) when no quest needed it; otherwise returns what is said.
    Progress(Agent:agent, Objective:string, Key:string):?[]dialog_line =
        PlayerLog := GetLog(Agent)
        FoundKey := "{Objective}|{Key}"
        if (Key <> "", PlayerLog.HasFound[FoundKey]):
            return false
        var Result:?[]dialog_line = false
        # Only quests that were already running: a quest started by this very
        # report must not count it too.
        Running := for (Quest : QuestDefs, PlayerLog.GetState(Quest.Id) = QuestActive) do Quest
        for (Quest : Running, Step := Quest.Steps[PlayerLog.GetStep(Quest.Id)], Step.Objective = Objective):
            if (Key <> ""):
                PlayerLog.MarkFound(FoundKey)
            NewCount := PlayerLog.GetCount(Quest.Id) + 1
            if (DebugLog?):
                Print("[Quests] {Quest.Id}: '{Objective}' {NewCount}/{Step.Count}")
            if (NewCount >= Step.Count):
                Said := Result? or NoLines
                set Result = option{Said + Step.Say}
                AdvanceStep(Agent, PlayerLog, Quest)
            else:
                PlayerLog.SetCount(Quest.Id, NewCount)
                Track(Agent, PlayerLog, Quest.Id)
                if (not Result?):
                    set Result = option{NoLines}
        Result

    AdvanceStep(Agent:agent, PlayerLog:quest_log, Quest:quest_def):void =
        Next := PlayerLog.GetStep(Quest.Id) + 1
        PlayerLog.SetStep(Quest.Id, Next)
        PlayerLog.SetCount(Quest.Id, 0)
        if (Next >= Quest.Steps.Length):
            CompleteQuest(Agent, PlayerLog, Quest)
        else:
            ProgressEvent.Signal((Agent, "step:{Quest.Id}:{Next + 1}"))
            Track(Agent, PlayerLog, Quest.Id)

    StartQuest(Agent:agent, PlayerLog:quest_log, Quest:quest_def):void =
        PlayerLog.SetState(Quest.Id, QuestActive)
        PlayerLog.SetStep(Quest.Id, 0)
        PlayerLog.SetCount(Quest.Id, 0)
        if (DebugLog?):
            Print("[Quests] started {Quest.Id}")
        PowerManager.NotifyRich(Agent, if (Quest.Main?) then "New chapter" else "New quest", Quest.Title, T_Icon_Essence)
        Speak(Agent, Quest.Offer)
        ProgressEvent.Signal((Agent, "start:{Quest.Id}"))
        ProgressEvent.Signal((Agent, "step:{Quest.Id}:1"))
        # The main story leads: a new side quest only takes the tracker when no
        # chapter is running. It still shows as soon as the player works on it.
        if (Quest.Main? or not MainQuestRunning[PlayerLog]):
            Track(Agent, PlayerLog, Quest.Id)
        else:
            RefreshTracker(Agent)

    CompleteQuest(Agent:agent, PlayerLog:quest_log, Quest:quest_def):void =
        PlayerLog.AddCompletion(Quest.Id)
        PlayerLog.SetState(Quest.Id, if (Quest.Repeatable?) then QuestNone else QuestDone)
        PlayerLog.SetStep(Quest.Id, 0)
        set PlayerLog.XP += Quest.RewardXP
        if (Quest.RewardEssence > 0):
            PowerManager.AddEssence(Agent, Quest.RewardEssence)
        if (DebugLog?):
            Print("[Quests] finished {Quest.Id}: +{Quest.RewardXP} XP, +{Quest.RewardEssence} essence, quest XP now {PlayerLog.XP}")
        PowerManager.NotifyRich(Agent, "{Quest.Title} complete", RewardText(Quest), T_Icon_Essence)
        ProgressEvent.Signal((Agent, "done:{Quest.Id}"))
        StartOpenQuests(Agent, PlayerLog)
        RefreshTracker(Agent)

    RewardText(Quest:quest_def)<transacts>:string =
        var Text:string = "+{Quest.RewardXP} XP"
        if (Quest.RewardEssence > 0):
            set Text += "  +{Quest.RewardEssence} Star Essence"
        if (Quest.RewardNote <> ""):
            set Text += "  {Quest.RewardNote}"
        Text

    # Starts every quest without a giver whose requirements are now met.
    StartOpenQuests(Agent:agent, PlayerLog:quest_log):void =
        for (Quest : QuestDefs, Quest.Giver = "", PlayerLog.GetState(Quest.Id) = QuestNone, PlayerLog.GetCompletions(Quest.Id) = 0, RequirementsMet[PlayerLog, Quest]):
            StartQuest(Agent, PlayerLog, Quest)

    CheckAutoSteps(Agent:agent):void =
        PlayerLog := GetLog(Agent)
        for (Quest : QuestDefs, PlayerLog.GetState(Quest.Id) = QuestActive, Step := Quest.Steps[PlayerLog.GetStep(Quest.Id)]):
            if (Step.AutoFruit?, PowerManager.GetActiveFruit[Agent]):
                AutoReport(Agent, Step.Objective)
            else if (Step.AutoQuestDone <> "", PlayerLog.GetState(Step.AutoQuestDone) = QuestDone):
                AutoReport(Agent, Step.Objective)

    AutoReport(Agent:agent, Objective:string):void =
        Answer := Progress(Agent, Objective, "")
        Speak(Agent, Answer? or NoLines)

    CountDone(PlayerLog:quest_log, Ids:[]string)<transacts>:int =
        var Total:int = 0
        for (Id : Ids, PlayerLog.GetState(Id) = QuestDone):
            set Total += 1
        Total

    RequirementsMet(PlayerLog:quest_log, Quest:quest_def)<transacts><decides>:void =
        CountDone(PlayerLog, Quest.Requires) = Quest.Requires.Length
        CountDone(PlayerLog, Quest.RequiresAny) >= Quest.RequiresAnyCount

    # The quest this NPC offers now: the one the player has finished least often,
    # so repeatable bounties take turns.
    NextOffer(PlayerLog:quest_log, NpcId:string)<transacts><decides>:quest_def =
        var Best:?quest_def = false
        var BestTimes:int = 1000000
        for (Quest : QuestDefs, Quest.Giver = NpcId, PlayerLog.GetState(Quest.Id) = QuestNone, RequirementsMet[PlayerLog, Quest]):
            Times := PlayerLog.GetCompletions(Quest.Id)
            if (Times < BestTimes):
                set Best = option{Quest}
                set BestTimes = Times
        Best?

    MainQuestRunning(PlayerLog:quest_log)<transacts><decides>:void =
        var Total:int = 0
        for (Quest : QuestDefs, Quest.Main?, PlayerLog.GetState(Quest.Id) = QuestActive):
            set Total += 1
        Total > 0

    # Captain Rust is defeated: NPCs use their "Free" lines.
    IslandFreed(PlayerLog:quest_log)<transacts><decides>:void =
        PlayerLog.GetState("mq_ch8") = QuestDone

    # ---- HUD ----

    Speak(Agent:agent, Lines:[]dialog_line):void =
        if (Lines.Length > 0, Hud := Huds[Agent]):
            Hud.Dialog.Play(Lines)
            if (DebugLog?, First := Lines[0]):
                Print("[Quests] {First.Speaker}: {First.Text}")
            # Kitsu's first words are how the player meets Kitsu.
            for (Line : Lines, Line.Speaker = "Kitsu"):
                GetLog(Agent).MarkFound("met:kitsu")

    Track(Agent:agent, PlayerLog:quest_log, QuestId:string):void =
        set PlayerLog.Tracked = QuestId
        RefreshTracker(Agent)

    # Shows the quest that last moved on; when that one is over, any running quest,
    # main quest first.
    RefreshTracker(Agent:agent):void =
        PlayerLog := GetLog(Agent)
        if (Hud := Huds[Agent]):
            var Shown:?quest_def = false
            for (Quest : QuestDefs, Quest.Id = PlayerLog.Tracked, PlayerLog.GetState(Quest.Id) = QuestActive):
                set Shown = option{Quest}
            for (Quest : QuestDefs, not Shown?, Quest.Main?, PlayerLog.GetState(Quest.Id) = QuestActive):
                set Shown = option{Quest}
            for (Quest : QuestDefs, not Shown?, PlayerLog.GetState(Quest.Id) = QuestActive):
                set Shown = option{Quest}
            if (Quest := Shown?, Step := Quest.Steps[PlayerLog.GetStep(Quest.Id)]):
                Count := PlayerLog.GetCount(Quest.Id)
                Objective := if (Step.Count > 1) then "{Step.Text}  {Count}/{Step.Count}" else Step.Text
                Hud.Tracker.Set(Quest.Main, Quest.Title, Objective)
            else:
                Hud.Tracker.Clear()
