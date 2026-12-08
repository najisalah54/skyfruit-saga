using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }

ShrineText<localizes>(Text:string):message = "{Text}"

# Star Shrine: a stone plinth with a floating star shard.
# No menus: like a Fortnite upgrade bench or tycoon station, the shrine has three
# in-world interact prompts. Results show as a short line on the power HUD.
# - Upgrade fruit: spend Star Essence to raise the active fruit one star.
# - Swap fruit: the next fruit from your Fruit Vault becomes active (stars are kept);
#   the old one goes to the back of the vault, so pressing again cycles through all.
# - Release fruit (hold): your active fruit floats back to the nearest free tree spot
#   as a ghostly copy, and the next vault fruit becomes active.
star_shrine_device<public> := class(creative_device):
    @editable PowerManager:power_manager_device = power_manager_device{}
    @editable UpgradeButton:button_device = button_device{}
    @editable SwapButton:button_device = button_device{}
    @editable ReleaseButton:button_device = button_device{}
    # Seconds to hold interact before a release happens, so it is never an accident.
    @editable ReleaseHoldSeconds:float = 1.5
    # The floating star shard. It spins slowly.
    @editable StarShard:creative_prop = creative_prop{}
    # Gold pulse played on use.
    @editable PulseVFX:vfx_spawner_device = vfx_spawner_device{}
    # Shard sparks falling like snow, played on use.
    @editable SparksVFX:vfx_spawner_device = vfx_spawner_device{}
    # Skyfruit tree spots where released fruits go.
    @editable TreeSpots:[]fruit_pickup_device = array{}
    # Seconds per full turn of the star shard.
    @editable ShardTurnSeconds:float = 8.0

    # Last release time per player. Players with interact on the scroll wheel roll
    # it to "hold", so ignore further releases for a moment to never drop two fruits.
    var LastReleaseAt:[agent]float = map{}
    ReleaseLockSeconds:float = 5.0

    OnBegin<override>()<suspends>:void =
        UpgradeButton.SetInteractionText(ShrineText("Upgrade fruit"))
        SwapButton.SetInteractionText(ShrineText("Swap fruit"))
        ReleaseButton.SetInteractionText(ShrineText("Release fruit"))
        UpgradeButton.SetInteractionTime(0.0)
        SwapButton.SetInteractionTime(0.0)
        ReleaseButton.SetInteractionTime(ReleaseHoldSeconds)
        UpgradeButton.InteractedWithEvent.Subscribe(OnUpgrade)
        SwapButton.InteractedWithEvent.Subscribe(OnSwap)
        ReleaseButton.InteractedWithEvent.Subscribe(OnRelease)
        PulseVFX.Disable()
        SparksVFX.Disable()
        SpinShard()

    SpinShard()<suspends>:void =
        Start := StarShard.GetTransform()
        var Yaw:float = 0.0
        loop:
            set Yaw += 120.0
            if (Yaw >= 360.0):
                set Yaw -= 360.0
            Rotation := MakeRotationFromYawPitchRollDegrees(Yaw, 0.0, 0.0)
            StarShard.MoveTo(Start.Translation, Rotation, ShardTurnSeconds / 3.0)

    OnUpgrade(Agent:agent):void =
        if (Fruit := PowerManager.GetActiveFruit[Agent]):
            Current := PowerManager.GetStars(Agent, Fruit.FruitId)
            if (Cost := PowerManager.NextUpgradeCost[Agent]):
                Upgraded := PowerManager.UpgradeActiveFruit(Agent)
                if (Upgraded?):
                    PlayUseEffect()
                    PowerManager.Notify(Agent, "{Fruit.DisplayName} is now {StarText(Current + 1)}")
                else:
                    PowerManager.Notify(Agent, "Need {Cost} Star Essence")
            else:
                PowerManager.Notify(Agent, "{Fruit.DisplayName} is at max stars")
        else:
            PowerManager.Notify(Agent, "Eat a fruit first")

    OnSwap(Agent:agent):void =
        if (Next := PowerManager.GetVault(Agent)[0]):
            Swapped := PowerManager.SwapFromVault(Agent, Next)
            if (Swapped?):
                PlayUseEffect()
                PowerManager.Notify(Agent, "Swapped to {PowerManager.GetFruitName(Next)}")
        else:
            PowerManager.Notify(Agent, "Your Fruit Vault is empty")

    OnRelease(Agent:agent):void =
        Now := GetSimulationElapsedTime()
        if (Previous := LastReleaseAt[Agent], Now - Previous < ReleaseLockSeconds):
            return
        if (Fruit := PowerManager.GetActiveFruit[Agent]):
            if (set LastReleaseAt[Agent] = Now) {}
            FruitId := Fruit.FruitId
            Released := PowerManager.ReleaseActiveFruit(Agent)
            if (Released?):
                PlayUseEffect()
                PowerManager.Notify(Agent, "Released {Fruit.DisplayName}")
                spawn{ SendToTree(FruitId) }
        else:
            PowerManager.Notify(Agent, "No fruit to release")

    PlayUseEffect():void =
        PulseVFX.Enable()
        PulseVFX.Restart()
        SparksVFX.Enable()
        SparksVFX.Restart()
        spawn{ StopSparksLater() }

    # The sparks effect is continuous, so turn it off after a short snowfall.
    StopSparksLater()<suspends>:void =
        Sleep(2.5)
        SparksVFX.Disable()

    # The released fruit floats from the shrine to the nearest free tree spot.
    SendToTree(FruitId:string)<suspends>:void =
        From := StarShard.GetTransform().Translation
        var Best:?fruit_pickup_device = false
        var BestDistance:float = 1000000000.0
        for (Spot : TreeSpots, Spot.IsFree[]):
            Away := Distance(From, Spot.GetHomePosition())
            if (Away < BestDistance):
                set Best = option{Spot}
                set BestDistance = Away
        if (Spot := Best?):
            Spot.Respawn(FruitId, PowerManager.GetFruitName(FruitId), From)
        else:
            Print("[StarShrine] no free tree spot for '{FruitId}', it is lost")
