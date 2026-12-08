using { /Verse.org/Assets }
using { /Fortnite.com/UI }
using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Icons }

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
        Hud := power_hud{Card := MakeFruitCard(), Chip := MakeStatChip(), Banner := MakeTitleBanner()}
        if (set Huds[Player] = Hud, UI := GetPlayerUI[Player]):
            Hud.Show(UI)
            Hud.Chip.SetLevel(1, 0.0)
            Hud.Chip.SetEssence(GetEssence(Player), false)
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
            if (Hud := Huds[Agent]):
                Hud.Toast("Duplicate {GetFruitName(FruitId)}", "+{Gained} Star Essence", T_Icon_Essence)
            return
        else:
            Vault := WithoutFruit(GetVault(Agent), FruitId)
            NewVault := if (OldId <> "") then Vault + array{OldId} else Vault
            if (set Vaults[Agent] = NewVault) {}
            SetActiveFruit(Agent, FruitId)
            Print("[PowerManager] ate '{FruitId}'")
            if (Hud := Huds[Agent], Fruit := Fruits[FruitId]):
                Hud.Banner.Show(Fruit.DisplayName, Fruit.Rarity, GetStars(Agent, FruitId), Fruit.Tagline, Fruit.Icon)
                if (OldId <> ""):
                    Hud.Toast("{GetFruitName(OldId)} went to your Fruit Vault", "Swap back at a Star Shrine", GetFruitIcon(OldId))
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
            Hud.Toast(Text, "", T_Icon_Essence)

    # Toast with an icon and a second line.
    NotifyRich<public>(Agent:agent, Title:string, Subtitle:string, Image:texture):void =
        Print("[PowerManager] notice: {Title} | {Subtitle}")
        if (Hud := Huds[Agent]):
            Hud.Toast(Title, Subtitle, Image)

    # Crimson toast for a refused action. Shake makes the Essence chip shake too.
    Refuse<public>(Agent:agent, Title:string, Subtitle:string, Shake:logic):void =
        Print("[PowerManager] refused: {Title} | {Subtitle}")
        if (Hud := Huds[Agent]):
            Hud.Warn(Title, Subtitle)
            if (Shake?):
                Hud.Chip.Refuse()
    GetVault<public>(Agent:agent)<transacts>:[]string =
        Vaults[Agent] or array{}

    # A fruit starts at ★1.
    GetStars<public>(Agent:agent, FruitId:string)<transacts>:int =
        Stars[Agent][FruitId] or 1

    GetEssence<public>(Agent:agent)<transacts>:int =
        Essence[Agent] or 0

    AddEssence<public>(Agent:agent, Amount:int):void =
        if (set Essence[Agent] = GetEssence(Agent) + Amount) {}
        if (Hud := Huds[Agent]):
            Hud.Chip.SetEssence(GetEssence(Agent), true)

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

    GetFruitCore<public>(FruitId:string)<transacts>:color =
        if (Fruit := Fruits[FruitId]) then Fruit.CoreColor else SparkGold

    # Succeeds when Agent already has this fruit, active or in the vault.
    Owns<public>(Agent:agent, FruitId:string)<decides><transacts>:void =
        OldId := ActiveFruit[Agent] or ""
        OldId = FruitId or GetVault(Agent).Find[FruitId]

    GetFruitIcon<public>(FruitId:string)<transacts>:texture =
        if (Fruit := Fruits[FruitId]) then Fruit.Icon else T_Icon_UnknownFruit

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
            if (Hud := Huds[Agent]):
                Hud.Card.Refuse()
            return
        if (set Busy[Agent] = true) {}
        PlayWindup(Agent)
        Sleep(WindupSeconds)
        Fired := Fruit.Activate(Agent)
        if (set Busy[Agent] = false) {}
        if (Fired?):
            Total := Fruit.GetCooldown(Agent)
            if (set ReadyAt[Agent] = GetSimulationElapsedTime() + Total) {}
            spawn{ CooldownHudLoop(Agent, Total) }

    NoFruit(Agent:agent)<transacts>:fruit_power =
        Print("[PowerManager] no active fruit")
        no_fruit{}

    PlayWindup(Agent:agent):void =
        if (Character := Agent.GetFortCharacter[]):
            Chest := Character.GetTransform().Translation + vector3{X := 0.0, Y := 0.0, Z := 30.0}
            if (WindupVFX.TeleportTo[Chest, IdentityRotation()]) {}
            WindupVFX.Enable()
            WindupVFX.Restart()

    # Drives the fruit card ring about 10 times per second while cooling down.
    CooldownHudLoop(Agent:agent, Total:float)<suspends>:void =
        loop:
            Ready := ReadyAt[Agent] or 0.0
            Remaining := Ready - GetSimulationElapsedTime()
            if (Hud := Huds[Agent]):
                Hud.Card.SetCooldown(Remaining, Total)
            if (Remaining <= 0.0):
                break
            Sleep(0.1)

    # Fruit card: active fruit, rarity, icon and stars.
    RefreshHud(Agent:agent):void =
        if (Hud := Huds[Agent]):
            if (Fruit := GetActiveFruit[Agent]):
                Hud.Card.SetFruit(Fruit.DisplayName, Fruit.Rarity, Fruit.Icon, Fruit.CoreColor, GetStars(Agent, Fruit.FruitId), Fruit.Theme)
            else:
                Hud.Card.SetEmpty()

# Helpers for fruit id lists.

WithoutFruit(Ids:[]string, FruitId:string)<transacts>:[]string =
    for (Id : Ids, Id <> FruitId):
        Id
