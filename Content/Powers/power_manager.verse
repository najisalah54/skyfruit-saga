using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }

# Owns per-player power state: active fruit and cooldown.
# Flow: key press -> check fruit and cooldown -> wind-up flash -> fruit.Activate -> HUD cooldown.
power_manager_device<public> := class(creative_device):
    # Input Trigger bound to the fruit power key.
    @editable FruitTrigger:input_trigger_device = input_trigger_device{}
    # Burst VFX played at the chest during wind-up.
    @editable WindupVFX:vfx_spawner_device = vfx_spawner_device{}
    # Burst VFX a fruit can play where its power lands.
    @editable ReleaseVFX:vfx_spawner_device = vfx_spawner_device{}
    # Fruit every player starts with. Empty means no fruit until they eat one.
    @editable StartingFruitId:string = ""
    # Wind-up time before the power releases.
    @editable WindupSeconds:float = 0.2

    var Fruits:[string]fruit_power = map{}
    var ActiveFruit:[agent]string = map{}
    var ReadyAt:[agent]float = map{}
    var Busy:[agent]logic = map{}
    var Huds:[agent]power_hud = map{}

    OnBegin<override>()<suspends>:void =
        Fx := power_fx{WindupVFX := WindupVFX, ReleaseVFX := ReleaseVFX}
        for (Fruit : MakeFruitRegistry()):
            Fruit.Init(Fx)
            if (set Fruits[Fruit.FruitId] = Fruit) {}
        Playspace := GetPlayspace()
        for (Player : Playspace.GetPlayers()):
            OnPlayerAdded(Player)
        Playspace.PlayerAddedEvent().Subscribe(OnPlayerAdded)
        FruitTrigger.PressedEvent.Subscribe(OnFruitPressed)
        Print("[PowerManager] ready with {Fruits.Length} fruit(s)")

    OnPlayerAdded(Player:player):void =
        Hud := power_hud{}
        if (set Huds[Player] = Hud, UI := GetPlayerUI[Player]):
            Hud.Show(UI)
        if (StartingFruitId <> ""):
            SetActiveFruit(Player, StartingFruitId)
        else:
            RefreshHud(Player)

    # Gives Agent a fruit, or clears it with an empty id. Used by the eat-fruit flow.
    SetActiveFruit<public>(Agent:agent, FruitId:string):void =
        if (OldId := ActiveFruit[Agent], OldFruit := Fruits[OldId]):
            OldFruit.OnUnequipped(Agent)
        if (set ActiveFruit[Agent] = FruitId) {}
        if (NewFruit := Fruits[FruitId]):
            NewFruit.OnEquipped(Agent)
        Print("[PowerManager] active fruit is now '{FruitId}'")
        RefreshHud(Agent)

    GetActiveFruit<public>(Agent:agent)<decides><transacts>:fruit_power =
        Fruits[ActiveFruit[Agent]]

    OnFruitPressed(Agent:agent):void =
        spawn{ UseFruit(Agent) }

    UseFruit(Agent:agent)<suspends>:void =
        Fruit := GetActiveFruit[Agent] or NoFruit(Agent)
        if (Fruit.FruitId = ""):
            return
        if (Busy[Agent]?):
            return
        Now := GetSimulationElapsedTime()
        if (Ready := ReadyAt[Agent], Now < Ready):
            Print("[PowerManager] {Fruit.DisplayName} on cooldown")
            return
        if (set Busy[Agent] = true) {}
        PlayWindup(Agent)
        Sleep(WindupSeconds)
        Fired := Fruit.Activate(Agent)
        if (set Busy[Agent] = false) {}
        if (Fired?):
            if (set ReadyAt[Agent] = GetSimulationElapsedTime() + Fruit.CooldownSeconds) {}
            spawn{ CooldownHudLoop(Agent) }

    NoFruit(Agent:agent)<transacts>:fruit_power =
        Print("[PowerManager] no active fruit")
        no_fruit{}

    PlayWindup(Agent:agent):void =
        if (Character := Agent.GetFortCharacter[]):
            Chest := Character.GetTransform().Translation + vector3{X := 0.0, Y := 0.0, Z := 30.0}
            if (WindupVFX.TeleportTo[Chest, IdentityRotation()]) {}
            WindupVFX.Enable()
            WindupVFX.Restart()

    CooldownHudLoop(Agent:agent)<suspends>:void =
        loop:
            RefreshHud(Agent)
            Ready := ReadyAt[Agent] or 0.0
            if (GetSimulationElapsedTime() >= Ready):
                break
            Sleep(0.25)
        RefreshHud(Agent)

    RefreshHud(Agent:agent):void =
        if (Hud := Huds[Agent]):
            if (Fruit := GetActiveFruit[Agent]):
                Remaining := (ReadyAt[Agent] or 0.0) - GetSimulationElapsedTime()
                if (Remaining > 0.0, Seconds := Ceil[Remaining]):
                    Hud.SetText("{Fruit.DisplayName}  {Seconds}s")
                else:
                    Hud.SetText("{Fruit.DisplayName}  READY")
            else:
                Hud.SetText("No fruit")
