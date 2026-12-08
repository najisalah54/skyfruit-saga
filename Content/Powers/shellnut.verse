using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

ShellCore<public>:color = MakeColorFromSRGBValues(196, 154, 108)

# Shellnut (Rare, protector): shields for the whole team, and nothing that hurts.
#   Passive   +5 shield every 3 s for you while equipped
#   Move 1    Shell Up: shield for you and teammates nearby
#   Move 2    Hard Shell: untouchable for a moment
#   Move 3    Nutcracker: push enemies away (no damage)
#   Ultimate  Nut Dome: walls around your team and a big shield
#   Ascension Team +100 shield
#   Downside  No attack: no move deals damage
shellnut<public> := class(element_fruit):
    FruitId<override>:string = "shellnut"
    DisplayName<override>:string = "Shellnut"
    CooldownSeconds<override>:float = 10.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = ShellCore
    Tagline<override>:string = "A shell for you and your whole team"
    # Walnut card: cream to warm tan, dark walnut outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(252, 246, 236)
        PanelBottom := MakeColorFromSRGBValues(226, 200, 160)
        Stroke := MakeColorFromSRGBValues(70, 44, 20)
        Shadow := MakeColorFromSRGBValues(180, 150, 110)
        RingStart := MakeColorFromSRGBValues(240, 220, 180)
        RingFill := option{MakeColorFromSRGBValues(150, 104, 56)}
    MoveNames<override>:[]string = array{"Shell Up", "Hard Shell", "Nutcracker", "Nut Dome"}
    MoveCooldowns<override>:[]float = array{10.0, 14.0, 9.0, 50.0}
    AscensionSeconds<override>:float = 1.0

    var Watching:[agent]logic = map{}

    OnEquipped<override>(Agent:agent):void =
        if (Watching[Agent]?):
            return
        if (set Watching[Agent] = true) {}
        spawn{ ShellLoop(Agent) }

    OnUnequipped<override>(Agent:agent):void =
        if (set Watching[Agent] = false) {}

    ShellLoop(Agent:agent)<suspends>:void =
        loop:
            if (not Watching[Agent]?):
                break
            if (Character := Agent.GetFortCharacter[], Character.IsActive[], K := Kit?):
                K.GiveShield(Character, 5.0)
            Sleep(3.0)

    # Shield for every teammate (and you) within Radius. Returns how many.
    ShieldTeam(Ctx:move_context, Center:vector3, Radius:float, Amount:float):int =
        var Count:int = 0
        Group1 := Ctx.Kit.GetAllies(Ctx.Agent)
        for (Friend : Group1, Distance(Friend.GetTransform().Translation, Center) <= Radius):
            Ctx.Kit.GiveShield(Friend, Amount)
            set Count += 1
        Count

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return ShellUp(Ctx)
        if (Slot = MoveSlot2):
            return HardShell(Ctx)
        if (Slot = MoveSlot3):
            return Nutcracker(Ctx)
        NutDome(Ctx)

    # Move 1, Shell Up: +35 shield for you and teammates within 8 m.
    #   A Shell         8 m
    #   B Wide Shell    12 m, +25 (big version)
    #   C Emergency     at low health: +50 for you alone and 20 health
    ShellUp(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        K := Ctx.Kit
        if (Variant = 2):
            K.GiveShield(Ctx.Character, 50.0)
            Ctx.Character.Heal(20.0)
            K.Ring(ShellCore, Ctx.Feet, 50.0, 200.0, 0.3)
            Print("[Shellnut] Emergency shell")
            return true
        Radius := if (Variant = 1) then 1200.0 else 800.0
        Amount := if (Variant = 1) then 25.0 else 35.0
        K.Ring(ShellCore, Ctx.Feet, 50.0, Radius, 0.5)
        Count := ShieldTeam(Ctx, Ctx.Origin, Radius, Amount)
        Print("[Shellnut] Shell Up version {Variant} on {Count}")
        true

    # Move 2, Hard Shell: untouchable for 1.5 s.
    #   A Hard Shell    1.5 s, you can keep moving
    #   B Bunker        2.5 s, but you cannot move (big version)
    #   C Air Shell     in the air: 1.5 s and you drop straight down
    HardShell(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, -1, 1)
        K := Ctx.Kit
        Seconds := if (Variant = 1) then 2.5 else 1.5
        K.Ring(ShellCore, Ctx.Feet, 120.0, 170.0, Seconds)
        if (Variant = 2):
            K.Launch(Ctx.Character, vector3{}, -20.0)
        Ctx.Character.SetVulnerability(false)
        if (Variant = 1):
            Ctx.Character.PutInStasis(stasis_args{AllowTurning := true, AllowFalling := true, AllowEmotes := false})
        Sleep(Seconds)
        if (Variant = 1):
            Ctx.Character.ReleaseFromStasis()
        Ctx.Character.SetVulnerability(true)
        Print("[Shellnut] Hard Shell version {Variant}")
        true

    # Move 3, Nutcracker: enemies within 6 m are thrown 14 m/s away. No damage.
    #   A Crack         all around
    #   B Shove         a 60° cone, 10 m, thrown harder
    #   C Air Crack     in the air: all around, and enemies are thrown up too
    Nutcracker(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        var Targets:[]fort_character = array{}
        if (Variant = 1):
            set Targets = K.EnemiesInCone(Ctx.Agent, Ctx.Origin, Ctx.Forward, 1000.0 * Ctx.Power, 30.0)
        else:
            set Targets = K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, 600.0 * Ctx.Power)
            K.Ring(ShellCore, Ctx.Feet, 50.0, 600.0 * Ctx.Power, 0.3)
        Speed := if (Variant = 1) then 20.0 else 14.0
        Lift := if (Variant = 2) then 14.0 else 5.0
        for (Target : Targets):
            Away := FlatDirection(Target.GetTransform().Translation - Ctx.Origin)
            K.Launch(Target, Away * Speed, Lift)
        K.DustAt(Ctx.Feet)
        Print("[Shellnut] Nutcracker version {Variant} pushed {Targets.Length}")
        true

    # Ultimate, Nut Dome: +60 shield for the team within 10 m and 4 walls around you for 6 s.
    #   A Dome          4 walls
    #   B Bastion       no walls, +100 shield instead (low health)
    #   C Great Dome    big version: 6 walls, further out
    NutDome(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        K.Ring(ShellCore, Ctx.Feet, 50.0, 1000.0, 0.6)
        Amount := if (Variant = 1) then 100.0 else 60.0
        Count := ShieldTeam(Ctx, Ctx.Origin, 1000.0, Amount)
        if (Variant <> 1):
            Sides := if (Variant = 2) then 6 else 4
            Out := if (Variant = 2) then 650.0 else 450.0
            Step := 360.0 / (Sides * 1.0)
            for (Side := 0..Sides - 1):
                Dir := RotateYaw(Ctx.Forward, Side * Step)
                K.RaiseProp(K.Walls, Ctx.Feet + Dir * Out, FacingYaw(Dir), 400.0, 0.25, 6.0)
        Print("[Shellnut] Nut Dome version {Variant} on {Count}")
        true

    # Ascension: +100 shield for every teammate within 30 m, at once.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Team shell: +100 shield")
        Ctx.Kit.Ring(ShellCore, Ctx.Feet, 50.0, 3000.0, 0.8)
        Count := ShieldTeam(Ctx, Ctx.Origin, 3000.0, 100.0)
        Print("[Shellnut] Team shell on {Count}")
