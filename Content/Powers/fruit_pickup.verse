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
    @editable FruitId:string = "tickberry"
    # Name shown on the interaction prompt.
    @editable FruitName:string = "Tickberry"
    # The visible fruit prop.
    @editable FruitProp:creative_prop = creative_prop{}
    # Button that shows the "Eat" prompt.
    @editable EatButton:button_device = button_device{}
    # Burst VFX coloured in the fruit's core colour.
    @editable CoreBurstVFX:vfx_spawner_device = vfx_spawner_device{}

    var Eaten:logic = false

    OnBegin<override>()<suspends>:void =
        EatButton.SetInteractionText(EatFruitText(FruitName))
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
        PowerManager.SetActiveFruit(Agent, FruitId)
        Print("[FruitPickup] {FruitId} eaten")
