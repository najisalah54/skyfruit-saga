using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }

EatFruitText<localizes>(Name:string):message = "Eat {Name}"

# A Skyfruit floating in the world. Holding the prompt eats it: the fruit shoots
# into the sky and comes back down on you as a star (see star_strike.verse).
# The power is yours the moment the star hits.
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
    # Plays the eat effect (the star strike, or the short glitter for a duplicate).
    @editable StarStrike:star_strike_device = star_strike_device{}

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
        GhostVFX.Disable()
        if (Character := Agent.GetFortCharacter[]):
            if (PowerManager.Owns[Agent, FruitId]):
                StarStrike.Glitter(Character, FruitProp)
            else:
                StarStrike.Strike(Character, FruitProp, PowerManager.GetFruitCore(FruitId))
        else:
            FruitProp.Hide()
        PowerManager.EatFruit(Agent, FruitId)
        Print("[FruitPickup] {FruitId} eaten")
        if (RegrowSeconds > 0.0):
            Sleep(RegrowSeconds)
            if (FruitProp.TeleportTo[HomeTransform]) {}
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
        if (FruitProp.TeleportTo[transform{Translation := From, Rotation := HomeTransform.Rotation, Scale := HomeTransform.Scale}]) {}
        FruitProp.Show()
        if (GhostVFX.TeleportTo[From, IdentityRotation()]) {}
        GhostVFX.Enable()
        FruitProp.MoveTo(HomeTransform.Translation, HomeTransform.Rotation, 2.0)
        if (GhostVFX.TeleportTo[HomeTransform.Translation, IdentityRotation()]) {}
        EatButton.SetInteractionText(EatFruitText(FruitName))
        EatButton.Enable()
        set Eaten = false
        Print("[FruitPickup] {FruitId} respawned as a released fruit")
