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
    # Fruits the player owns but is not using, in the order they were stored.
    var Vaults:[agent][]string = map{}
    # Stars per fruit, kept when a fruit moves between active and vault.
    var Stars:[agent][string]int = map{}
    # Star Essence per player, spent at a Star Shrine to upgrade fruits.
    var Essence:[agent]int = map{}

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
            NewFruit.OnStarChanged(Agent, GetStars(Agent, FruitId))
        Print("[PowerManager] active fruit is now '{FruitId}'")
        RefreshHud(Agent)

    # Eating a fruit: the old active fruit goes into the vault instead of being lost.
    # Eating a fruit you already own (active or in the vault) gives Star Essence instead.
    EatFruit<public>(Agent:agent, FruitId:string):void =
        OldId := ActiveFruit[Agent] or ""
        if (OldId = FruitId or GetVault(Agent).Find[FruitId]):
            Gained := DuplicateEssence(GetRarity(FruitId))
            AddEssence(Agent, Gained)
            Print("[PowerManager] duplicate '{FruitId}': +{Gained} essence, now {GetEssence(Agent)}")
            return
        else:
            Vault := WithoutFruit(GetVault(Agent), FruitId)
            NewVault := if (OldId <> "") then Vault + array{OldId} else Vault
            if (set Vaults[Agent] = NewVault) {}
            SetActiveFruit(Agent, FruitId)
        Print("[PowerManager] vault is now {VaultText(Agent)}")

    # At a Star Shrine: make a vault fruit active. The old active fruit goes into the vault.
    SwapFromVault<public>(Agent:agent, FruitId:string):logic =
        if (not GetVault(Agent).Find[FruitId]):
            return false
        OldId := ActiveFruit[Agent] or ""
        Vault := WithoutFruit(GetVault(Agent), FruitId)
        NewVault := if (OldId <> "") then Vault + array{OldId} else Vault
        if (set Vaults[Agent] = NewVault) {}
        SetActiveFruit(Agent, FruitId)
        Print("[PowerManager] swapped to '{FruitId}', vault is now {VaultText(Agent)}")
        true

    # At a Star Shrine: give up the active fruit. Its stars are lost with it.
    # The first vault fruit becomes active, or no fruit when the vault is empty.
    ReleaseActiveFruit<public>(Agent:agent):logic =
        FruitId := ActiveFruit[Agent] or ""
        if (FruitId = ""):
            return false
        if (StarMap := Stars[Agent]):
            var Kept:[string]int = map{}
            for (Id -> Count : StarMap, Id <> FruitId):
                if (set Kept[Id] = Count) {}
            if (set Stars[Agent] = Kept) {}
        if (Next := GetVault(Agent)[0]):
            if (set Vaults[Agent] = WithoutFruit(GetVault(Agent), Next)) {}
            SetActiveFruit(Agent, Next)
        else:
            SetActiveFruit(Agent, "")
        Print("[PowerManager] released '{FruitId}', vault is now {VaultText(Agent)}")
        true

    # Short message on the player's power HUD, for example after using a shrine.
    Notify<public>(Agent:agent, Text:string):void =
        Print("[PowerManager] notice: {Text}")
        if (Hud := Huds[Agent]):
            Hud.Flash(Text)
    GetVault<public>(Agent:agent)<transacts>:[]string =
        Vaults[Agent] or array{}

    # A fruit starts at ★1.
    GetStars<public>(Agent:agent, FruitId:string)<transacts>:int =
        Stars[Agent][FruitId] or 1

    GetEssence<public>(Agent:agent)<transacts>:int =
        Essence[Agent] or 0

    AddEssence<public>(Agent:agent, Amount:int):void =
        if (set Essence[Agent] = GetEssence(Agent) + Amount) {}
        RefreshHud(Agent)

    GetRarity(FruitId:string)<transacts>:fruit_rarity =
        if (Fruit := Fruits[FruitId]) then Fruit.Rarity else fruit_rarity.common

    # Essence cost of the next star for the active fruit. Fails at ★5 or with no fruit.
    NextUpgradeCost<public>(Agent:agent)<decides><transacts>:int =
        Fruit := GetActiveFruit[Agent]
        StarUpgradeCost[GetStars(Agent, Fruit.FruitId) + 1]

    # At a Star Shrine: spend Essence to raise the active fruit one star.
    UpgradeActiveFruit<public>(Agent:agent):logic =
        if:
            Fruit := GetActiveFruit[Agent]
            Current := GetStars(Agent, Fruit.FruitId)
            Cost := StarUpgradeCost[Current + 1]
            GetEssence(Agent) >= Cost
        then:
            AddEssence(Agent, -Cost)
            SetStars(Agent, Fruit.FruitId, Current + 1)
            Fruit.OnStarChanged(Agent, Current + 1)
            Print("[PowerManager] upgraded '{Fruit.FruitId}' to {Current + 1} stars for {Cost} essence, essence now {GetEssence(Agent)}, cooldown {Fruit.GetCooldown(Agent)}")
            RefreshHud(Agent)
            return true
        Print("[PowerManager] upgrade refused (no fruit, max stars or not enough essence: {GetEssence(Agent)})")
        false

    SetStars<public>(Agent:agent, FruitId:string, Count:int):void =
        StarMap := Stars[Agent] or map{}
        if (set Stars[Agent] = ConcatenateMaps(StarMap, map{FruitId => Count})) {}

    GetFruitName<public>(FruitId:string)<transacts>:string =
        if (Fruit := Fruits[FruitId]) then Fruit.DisplayName else FruitId

    VaultText(Agent:agent)<transacts>:string =
        var Text:string = "["
        for (Index -> Id : GetVault(Agent)):
            set Text += if (Index > 0) then ", {Id}" else Id
        Text + "]"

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
            if (set ReadyAt[Agent] = GetSimulationElapsedTime() + Fruit.GetCooldown(Agent)) {}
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
                Hud.SetStars(StarText(GetStars(Agent, Fruit.FruitId)))
                if (Remaining > 0.0, Seconds := Ceil[Remaining]):
                    Hud.SetText("{Fruit.DisplayName}  {Seconds}s")
                else:
                    Hud.SetText("{Fruit.DisplayName}  READY")
            else:
                Hud.SetStars("")
                Hud.SetText("No fruit")
            Hud.SetEssence(GetEssence(Agent))

# Helpers for fruit id lists.

WithoutFruit(Ids:[]string, FruitId:string)<transacts>:[]string =
    for (Id : Ids, Id <> FruitId):
        Id
