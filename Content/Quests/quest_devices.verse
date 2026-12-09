using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }

QuestPrompt<localizes>(Text:string):message = "{Text}"

# The "Talk to <name>" prompt of one NPC. Put a Button device at the NPC's feet
# and link it here. No menu opens: the NPC's lines appear in the dialogue box,
# and pressing the prompt again skips to the next line.
npc_talk_device<public> := class(creative_device):
    @editable QuestManager:quest_manager_device = quest_manager_device{}
    # Id from cloudhaven_npcs.verse, for example "tomo".
    @editable NpcId:string = ""
    # Name on the prompt, for example "Harbourmaster Tomo".
    @editable DisplayName:string = ""
    @editable TalkButton:button_device = button_device{}
    # A sign, a note or a board instead of a person: the prompt reads "Read <name>".
    @editable IsSign:logic = false

    OnBegin<override>()<suspends>:void =
        Verb := if (IsSign?) then "Read" else "Talk to"
        TalkButton.SetInteractionText(QuestPrompt("{Verb} {DisplayName}"))
        TalkButton.SetInteractionTime(0.0)
        TalkButton.InteractedWithEvent.Subscribe(OnTalk)

    OnTalk(Agent:agent):void =
        QuestManager.Talk(Agent, NpcId)

# One thing in the world that counts for a quest. Link whichever of the three
# sources fits and leave the others empty:
# - Button: an interact prompt (untangle a rope, break a chain lock, pick up a charm).
# - Zone: a Trigger device the player walks into (reach the pier, enter the town).
# - Guards: a Guard Spawner; every guard a player defeats counts (grunts, a boss).
quest_objective_device<public> := class(creative_device):
    @editable QuestManager:quest_manager_device = quest_manager_device{}
    # Objective id from cloudhaven_quests.verse, for example "ch3_mill".
    @editable ObjectiveId:string = ""
    # Give each collectible or switch its own key ("mill_north", "charm_3"), so it
    # counts once per player. Leave empty for things that may count again (enemies).
    @editable UniqueKey:string = ""
    @editable Button:button_device = button_device{}
    # Text on the button's prompt, for example "Break the chain".
    @editable PromptText:string = ""
    # Seconds the prompt must be held.
    @editable HoldSeconds:float = 0.0
    @editable Zone:trigger_device = trigger_device{}
    @editable Guards:guard_spawner_device = guard_spawner_device{}
    # Shown as a crimson toast when no running quest needs this yet. Empty: stay silent.
    @editable NotYetText:string = ""
    # A prop that hides for everyone once any player has used the button (a chain, a lock).
    @editable HideWhenUsed:creative_prop = creative_prop{}

    OnBegin<override>()<suspends>:void =
        if (PromptText <> ""):
            Button.SetInteractionText(QuestPrompt(PromptText))
        Button.SetInteractionTime(HoldSeconds)
        Button.InteractedWithEvent.Subscribe(OnButton)
        Zone.TriggeredEvent.Subscribe(OnZone)
        Guards.EliminatedEvent.Subscribe(OnGuardEliminated)

    OnButton(Agent:agent):void =
        Counted := QuestManager.Report(Agent, ObjectiveId, UniqueKey)
        if (Counted?):
            HideWhenUsed.Hide()
        else if (NotYetText <> ""):
            QuestManager.PowerManager.Refuse(Agent, NotYetText, "", false)

    OnZone(MaybeAgent:?agent):void =
        if (Agent := MaybeAgent?):
            QuestManager.Report(Agent, ObjectiveId, UniqueKey)

    OnGuardEliminated(Result:device_ai_interaction_result):void =
        if (Agent := Result.Source?):
            QuestManager.Report(Agent, ObjectiveId, UniqueKey)

# Does something in the world when a quest moves on. Key is one of
#   "start:<quest id>"   "step:<quest id>:<step number>"   "done:<quest id>"
# Examples: grant the Typhoon Blade on "step:mq_ch2:3", show the lit fox eyes and
# the festival props on "done:mq_ch8", open the Rustworks door on "start:mq_ch6".
quest_reaction_device<public> := class(creative_device):
    @editable QuestManager:quest_manager_device = quest_manager_device{}
    @editable Key:string = ""
    # Granted to the player who reached the key (a weapon, a heal item).
    @editable ItemGranter:item_granter_device = item_granter_device{}
    # Triggered with that player, to chain any other device (teleporter, barrier, VFX).
    @editable Chain:trigger_device = trigger_device{}
    # Props shown or hidden for everyone the first time any player reaches the key.
    @editable ShowProps:[]creative_prop = array{}
    @editable HideProps:[]creative_prop = array{}
    # Hide the ShowProps when the game starts (lit lanterns, festival banners).
    @editable HideShowPropsAtStart:logic = true

    OnBegin<override>()<suspends>:void =
        if (HideShowPropsAtStart?):
            for (Prop : ShowProps):
                Prop.Hide()
        loop:
            Payload := QuestManager.ProgressEvent.Await()
            if (Payload(1) = Key):
                Agent := Payload(0)
                ItemGranter.GrantItem(Agent)
                Chain.Trigger(Agent)
                for (Prop : ShowProps):
                    Prop.Show()
                for (Prop : HideProps):
                    Prop.Hide()

# A spot where Kitsu says something: a secret nearby, a hint for a puzzle.
# Kitsu only speaks once the player has met Kitsu, and never more than once
# every 30 seconds (KitsuQuietSeconds on the quest manager).
kitsu_hint_device<public> := class(creative_device):
    @editable QuestManager:quest_manager_device = quest_manager_device{}
    @editable Zone:trigger_device = trigger_device{}
    @editable HintText:string = "My ears are fizzing. Something's hidden close by!"
    # Only speak while this quest is running. Empty: always.
    @editable OnlyDuringQuest:string = ""
    # Seconds the player must stay in the game after entering before Kitsu speaks
    # (a puzzle hint after 2 minutes). 0: at once.
    @editable DelaySeconds:float = 0.0
    # Stop speaking here once this quest is finished (the puzzle is solved).
    @editable SilentAfterQuest:string = ""

    OnBegin<override>()<suspends>:void =
        Zone.TriggeredEvent.Subscribe(OnZone)

    OnZone(MaybeAgent:?agent):void =
        if (Agent := MaybeAgent?):
            spawn{ Hint(Agent) }

    Hint(Agent:agent)<suspends>:void =
        if (DelaySeconds > 0.0):
            Sleep(DelaySeconds)
        if (OnlyDuringQuest <> "", not QuestManager.IsQuestActive[Agent, OnlyDuringQuest]):
            return
        if (SilentAfterQuest <> "", QuestManager.IsQuestDone[Agent, SilentAfterQuest]):
            return
        QuestManager.KitsuHint(Agent, HintText)
