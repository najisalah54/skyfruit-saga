using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }

ShrineText<localizes>(Text:string):message = "{Text}"

# One button in the shrine menu: use or release one vault fruit, or close.
shrine_choice := class:
    Shrine:star_shrine_device
    FruitId:string
    # "use", "release" or "close".
    Action:string

    OnClick(Message:widget_message):void =
        Shrine.OnChoice(Message.Player, FruitId, Action, true)

# Star Shrine: a stone plinth with a floating star shard.
# At the shrine you swap your active fruit for one in your Fruit Vault (stars are kept),
# or release a vault fruit, which floats back to the nearest free Skyfruit tree spot.
star_shrine_device<public> := class(creative_device):
    @editable PowerManager:power_manager_device = power_manager_device{}
    # Button that opens the shrine menu.
    @editable ShrineButton:button_device = button_device{}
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
    # Test only: stepping on these uses / releases the first vault fruit without the menu.
    @editable TestUseTrigger:trigger_device = trigger_device{}
    @editable TestReleaseTrigger:trigger_device = trigger_device{}

    var Menus:[player]canvas = map{}

    OnBegin<override>()<suspends>:void =
        ShrineButton.SetInteractionText(ShrineText("Use Star Shrine"))
        ShrineButton.InteractedWithEvent.Subscribe(OnInteract)
        PulseVFX.Disable()
        SparksVFX.Disable()
        TestUseTrigger.TriggeredEvent.Subscribe(OnTestUse)
        TestReleaseTrigger.TriggeredEvent.Subscribe(OnTestRelease)
        SpinShard()

    OnTestUse(MaybeAgent:?agent):void =
        if (Player := player[MaybeAgent?], Id := PowerManager.GetVault(Player)[0]):
            OnChoice(Player, Id, "use", false)

    OnTestRelease(MaybeAgent:?agent):void =
        if (Player := player[MaybeAgent?], Id := PowerManager.GetVault(Player)[0]):
            OnChoice(Player, Id, "release", false)

    SpinShard()<suspends>:void =
        Start := StarShard.GetTransform()
        var Yaw:float = 0.0
        loop:
            set Yaw += 120.0
            if (Yaw >= 360.0):
                set Yaw -= 360.0
            Rotation := MakeRotationFromYawPitchRollDegrees(Yaw, 0.0, 0.0)
            StarShard.MoveTo(Start.Translation, Rotation, ShardTurnSeconds / 3.0)

    OnInteract(Agent:agent):void =
        if (Player := player[Agent]):
            PlayUseEffect()
            OpenMenu(Player)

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

    OpenMenu(Player:player):void =
        CloseMenu(Player)
        if (UI := GetPlayerUI[Player]):
            Menu := BuildMenu(Player)
            UI.AddWidget(Menu, player_ui_slot{InputMode := ui_input_mode.All})
            if (set Menus[Player] = Menu) {}

    CloseMenu(Player:player):void =
        if (Menu := Menus[Player], UI := GetPlayerUI[Player]):
            UI.RemoveWidget(Menu)
        var Kept:[player]canvas = map{}
        for (Key -> Value : Menus, Key <> Player):
            if (set Kept[Key] = Value) {}
        set Menus = Kept

    BuildMenu(Player:player):canvas =
        Active := if (Fruit := PowerManager.GetActiveFruit[Player]) then Fruit.DisplayName else "none"
        var Rows:[]stack_box_slot = array:
            MenuLabel("Star Shrine")
            MenuLabel("Active fruit: {Active}")
        Vault := PowerManager.GetVault(Player)
        if (Vault.Length = 0):
            set Rows += array{MenuLabel("Your Fruit Vault is empty")}
        for (Id : Vault):
            Name := PowerManager.GetFruitName(Id)
            Stars := PowerManager.GetStars(Player, Id)
            set Rows += array{MenuButton("Use {Name} ({Stars} stars)", Id, "use")}
            set Rows += array{MenuButton("Release {Name}", Id, "release")}
        set Rows += array{MenuButton("Close", "", "close")}
        canvas:
            Slots := array:
                canvas_slot:
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.5}, Maximum := vector2{X := 0.5, Y := 0.5}}
                    Alignment := vector2{X := 0.5, Y := 0.5}
                    SizeToContent := true
                    Widget := overlay:
                        Slots := array:
                            overlay_slot:
                                HorizontalAlignment := horizontal_alignment.Fill
                                VerticalAlignment := vertical_alignment.Fill
                                Widget := color_block:
                                    DefaultColor := MakeColorFromSRGBValues(20, 24, 48)
                                    DefaultOpacity := 0.75
                            overlay_slot:
                                Padding := margin{Left := 24.0, Top := 16.0, Right := 24.0, Bottom := 16.0}
                                Widget := stack_box:
                                    Orientation := orientation.Vertical
                                    Slots := Rows

    MenuLabel(Text:string):stack_box_slot =
        stack_box_slot:
            HorizontalAlignment := horizontal_alignment.Center
            Padding := margin{Top := 4.0, Bottom := 4.0}
            Widget := text_block{DefaultText := ShrineText(Text), DefaultTextColor := NamedColors.White}

    MenuButton(Text:string, FruitId:string, Action:string):stack_box_slot =
        Button := button_loud{DefaultText := ShrineText(Text)}
        Choice := shrine_choice{Shrine := Self, FruitId := FruitId, Action := Action}
        Button.OnClick().Subscribe(Choice.OnClick)
        stack_box_slot:
            HorizontalAlignment := horizontal_alignment.Fill
            Padding := margin{Top := 4.0, Bottom := 4.0}
            Widget := Button

    # FromMenu: the choice came from the menu, so a release shows the updated menu again.
    OnChoice<public>(Player:player, FruitId:string, Action:string, FromMenu:logic):void =
        if (Action = "use"):
            Swapped := PowerManager.SwapFromVault(Player, FruitId)
            if (Swapped?):
                PlayUseEffect()
            CloseMenu(Player)
        else if (Action = "release"):
            Released := PowerManager.ReleaseFruit(Player, FruitId)
            if (Released?):
                PlayUseEffect()
                spawn{ SendToTree(Player, FruitId) }
            if (FromMenu?):
                OpenMenu(Player)
        else:
            CloseMenu(Player)

    # The released fruit floats from the shrine to the nearest free tree spot.
    SendToTree(Player:player, FruitId:string)<suspends>:void =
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
