using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }

EatFruitText<localizes>(Name:string):message = "Eat {Name}"

# A Skyfruit lying in the world. Interacting with it eats it:
# the fruit flies to your hand, you hold it up, bite, and a burst in the fruit's
# core colour plays at your chest (about 1.2 s). Then it becomes your active fruit.
fruit_pickup_device<public> := class(creative_device):
    @editable PowerManager:power_manager_device = power_manager_device{}
    # Id from fruit_registry.verse, for example "tickberry".
    @editable var FruitId:string = "tickberry"
    # Name shown on the interaction prompt.
    @editable var FruitName:string = "Tickberry"
    # The visible fruit prop.
    @editable FruitProp:creative_prop = creative_prop{}
    # Button that shows the "Eat" prompt.
    @editable EatButton:button_device = button_device{}
    # Burst VFX coloured in the fruit's core colour.
    @editable CoreBurstVFX:vfx_spawner_device = vfx_spawner_device{}

    # Looping VFX shown while this pickup is a released (ghostly) copy. Optional.
    @editable GhostVFX:vfx_spawner_device = vfx_spawner_device{}
    # Hold time on the "Eat" prompt: eating replaces your active fruit, so it is never instant.
    @editable EatHoldSeconds:float = 0.5
    # Start empty: the fruit only appears when a player releases one at a Star Shrine.
    @editable StartEmpty:logic = false
    # Seconds until the same fruit grows back here after it is eaten. 0 means never.
    @editable RegrowSeconds:float = 0.0

    var Eaten:logic = false
    var HomeTransform:transform = transform{}

    OnBegin<override>()<suspends>:void =
        set HomeTransform = FruitProp.GetTransform()
        GhostVFX.Disable()
        if (StartEmpty?):
            set Eaten = true
            FruitProp.Hide()
            EatButton.Disable()
        EatButton.SetInteractionText(EatFruitText(FruitName))
        EatButton.SetInteractionTime(EatHoldSeconds)
        EatButton.InteractedWithEvent.Subscribe(OnInteract)

    OnInteract(Agent:agent):void =
        spawn{ Eat(Agent) }

    Eat(Agent:agent)<suspends>:void =
        if (Eaten?):
            return
        set Eaten = true
        EatButton.Disable()
        if (Character := Agent.GetFortCharacter[]):
            Body := Character.GetTransform().Translation
            Start := FruitProp.GetTransform().Translation
            Away := Distance(Start, Body)
            Toward := if (Away > 1.0) then (Body - Start) / Away else vector3{}
            # 0.0 - 0.4 s: the fruit flies to the hand, just in front of the chest.
            Hand := Body - Toward * 45.0 + vector3{Z := 20.0}
            FruitProp.MoveTo(Hand, IdentityRotation(), 0.4)
            # 0.4 - 0.7 s: held up above the head.
            FruitProp.MoveTo(Hand + vector3{Z := 70.0}, IdentityRotation(), 0.3)
            # 0.7 - 0.8 s: bite.
            Sleep(0.1)
            FruitProp.Hide()
            # 0.8 - 1.2 s: the core light flows into the chest, then bursts.
            Sleep(0.4)
            Chest := Character.GetTransform().Translation + vector3{Z := 30.0}
            if (CoreBurstVFX.TeleportTo[Chest, IdentityRotation()]) {}
            CoreBurstVFX.Enable()
            CoreBurstVFX.Restart()
        else:
            FruitProp.Hide()
        GhostVFX.Disable()
        PowerManager.EatFruit(Agent, FruitId)
        Print("[FruitPickup] {FruitId} eaten")
        if (RegrowSeconds > 0.0):
            Sleep(RegrowSeconds)
            if (FruitProp.TeleportTo[HomeTransform.Translation, HomeTransform.Rotation]) {}
            FruitProp.Show()
            EatButton.Enable()
            set Eaten = false

    # True when no fruit is waiting here, so a released fruit can go here.
    IsFree<public>()<decides><transacts>:void =
        Eaten?

    GetHomePosition<public>()<transacts>:vector3 =
        HomeTransform.Translation

    # A released fruit floats from From back to this spot as a ghostly copy.
    Respawn<public>(Id:string, Name:string, From:vector3)<suspends>:void =
        set FruitId = Id
        set FruitName = Name
        if (FruitProp.TeleportTo[From, IdentityRotation()]) {}
        FruitProp.Show()
        if (GhostVFX.TeleportTo[From, IdentityRotation()]) {}
        GhostVFX.Enable()
        FruitProp.MoveTo(HomeTransform.Translation, HomeTransform.Rotation, 2.0)
        if (GhostVFX.TeleportTo[HomeTransform.Translation, IdentityRotation()]) {}
        EatButton.SetInteractionText(EatFruitText(FruitName))
        EatButton.Enable()
        set Eaten = false
        Print("[FruitPickup] {FruitId} respawned as a released fruit")
