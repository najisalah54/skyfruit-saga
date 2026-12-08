using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

RushCore<public>:color = MakeColorFromSRGBValues(255, 212, 59)

# Rushmango (Common, speed): run fast, dash-punch and leave afterimages.
#   Passive   10% faster running (Stride movement modulator, renewed every 4 s)
#   Move 1    Super Speed: 80% faster for 5 s, enemies you run into go flying
#   Move 2    Rush Punch: a dash that hits
#   Move 3    Afterimage Dodge: dodge and leave an afterimage
#   Ultimate  Hyper Rush: zigzag through every enemy in your path
#   Ascension Super speed with afterimages for 10 s
#   Downside  Less shield: your shield is capped at 75% of its maximum
rushmango<public> := class(element_fruit):
    FruitId<override>:string = "rushmango"
    DisplayName<override>:string = "Rushmango"
    CooldownSeconds<override>:float = 14.0
    Rarity<override>:fruit_rarity = fruit_rarity.common
    CoreColor<override>:color = RushCore
    Tagline<override>:string = "Run 80% faster and send enemies flying"
    # Speed card: cream to mango yellow, deep orange outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 251, 232)
        PanelBottom := MakeColorFromSRGBValues(255, 226, 140)
        Stroke := MakeColorFromSRGBValues(120, 60, 10)
        Shadow := MakeColorFromSRGBValues(240, 180, 70)
        RingStart := MakeColorFromSRGBValues(255, 244, 200)
        RingFill := option{MakeColorFromSRGBValues(240, 150, 20)}
    MoveNames<override>:[]string = array{"Super Speed", "Rush Punch", "Afterimage Dodge", "Hyper Rush"}
    MoveCooldowns<override>:[]float = array{14.0, 6.0, 5.0, 35.0}

    ShieldCap:float = 0.75
    SpeedSeconds:float = 5.0

    var Watching:[agent]logic = map{}

    # --- Passive and downside -------------------------------------------------------------

    OnEquipped<override>(Agent:agent):void =
        if (Watching[Agent]?):
            return
        if (set Watching[Agent] = true) {}
        spawn{ StrideLoop(Agent) }

    OnUnequipped<override>(Agent:agent):void =
        if (set Watching[Agent] = false) {}

    StrideLoop(Agent:agent)<suspends>:void =
        var NextStride:float = 0.0
        loop:
            if (not Watching[Agent]?):
                break
            if (Character := Agent.GetFortCharacter[], Character.IsActive[]):
                Now := GetSimulationElapsedTime()
                if (Now >= NextStride):
                    if (K := Kit?):
                        K.StrideModulator.Activate(Agent)
                    set NextStride = Now + 4.0
                Cap := Character.GetMaxShield() * ShieldCap
                Shield := Character.GetShield()
                if (Shield > Cap):
                    Character.SetShield(Cap)
            Sleep(0.5)

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return SuperSpeed(Ctx)
        if (Slot = MoveSlot2):
            return RushPunch(Ctx)
        if (Slot = MoveSlot3):
            return AfterimageDodge(Ctx)
        HyperRush(Ctx)

    # A glowing silhouette left where the player stood.
    Afterimage(Ctx:move_context, Spot:vector3):void =
        spawn{ Ctx.Kit.FlyOrb(RushCore, 1.6, Spot, Spot, 0.5, 0.0) }

    # While running fast: every enemy you touch is hit once and thrown away.
    BumpLoop(Ctx:move_context, Seconds:float, Trail:logic)<suspends>:void =
        Begin := GetSimulationElapsedTime()
        var Bumped:[]agent = array{}
        var Tick:int = 0
        loop:
            if (GetSimulationElapsedTime() - Begin >= Seconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            Here := Ctx.Character.GetTransform().Translation
            Targets := Ctx.Kit.EnemiesInSphere(Ctx.Agent, Here, 170.0)
            for (Target : Targets, TargetAgent := Target.GetAgent[], not Bumped.Find[TargetAgent]):
                HitEnemy(Ctx, Target, 12.0)
                Away := FlatDirection(Target.GetTransform().Translation - Here)
                Ctx.Kit.Launch(Target, Away * 14.0, 6.0)
                set Bumped = Bumped + array{TargetAgent}
            set Tick += 1
            if (Trail?):
                Afterimage(Ctx, Here)
            else if (Mod[Tick, 5] = 0):
                Ctx.Kit.DustAt(Here - vector3{Z := 77.0})
            Sleep(0.1)

    # Move 1, Super Speed: 80% faster for 5 s (Rush movement modulator).
    #   A Dust Kick     dust bursts behind you
    #   B Blur          a trail of afterimages (low health)
    #   C Sonic Ring    big version: a ring bursts out at the start and hits around you
    SuperSpeed(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        K.RushModulator.Activate(Ctx.Agent)
        if (Variant = 2):
            K.Ring(RushCore, Ctx.Feet, 50.0, 500.0, 0.35)
            LaunchAround(Ctx, Ctx.Origin, 400.0, 10.0, 6.0, array{})
        Trail := if (Variant = 1) then true else false
        spawn{ BumpLoop(Ctx, SpeedSeconds, Trail) }
        Print("[Rushmango] Super Speed version {Variant}")
        true

    # Move 2, Rush Punch: dash 8 m (more at ★2) and hit what you pass.
    #   A Dash Punch    straight dash, hits along the way
    #   B Back-fist     a shorter dash that ends in a spinning hit all around (low health)
    #   C Flying Knee   in the air: dash forward and knock the first enemy up
    RushPunch(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        BaseReach := if (Variant = 1) then 500.0 else 800.0
        Reach := BaseReach * Ctx.Power
        Start := Ctx.Origin
        Afterimage(Ctx, Start)
        Lift := if (Variant = 2) then 4.0 else 0.0
        # Reach in cm covered in 0.25 s, as metres per second.
        K.Launch(Ctx.Character, Ctx.Forward * (Reach / 25.0), Lift)
        Sleep(0.25)
        Stop := Ctx.Character.GetTransform().Translation
        var Hit:[]agent = HitAlong(Ctx, Start, Stop, 180.0, 25.0, array{})
        if (Variant = 1):
            K.Ring(RushCore, Stop - vector3{Z := 77.0}, 50.0, 300.0, 0.25)
            set Hit = HitInSphere(Ctx, Stop, 300.0, 15.0, Hit)
        else if (Variant = 2):
            Targets := K.EnemiesNearSegment(Ctx.Agent, Start, Stop, 180.0)
            for (Target : Targets):
                K.Launch(Target, Ctx.Forward * 3.0, 14.0)
        Print("[Rushmango] Rush Punch version {Variant} hit {Hit.Length}")
        true

    # Move 3, Afterimage Dodge: a quick 5 m step that leaves an afterimage. For 0.4 s
    # you cannot be hurt.
    #   A Left step     B Right step     C Back step (low health)
    AfterimageDodge(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, -1)
        K := Ctx.Kit
        Dir := if (Variant = 0) then RotateYaw(Ctx.Forward, -90.0) else if (Variant = 1) then RotateYaw(Ctx.Forward, 90.0) else Ctx.Forward * -1.0
        Afterimage(Ctx, Ctx.Origin)
        K.DustAt(Ctx.Feet)
        Ctx.Character.SetVulnerability(false)
        K.Launch(Ctx.Character, Dir * 20.0, 2.0)
        Sleep(0.4)
        Ctx.Character.SetVulnerability(true)
        Print("[Rushmango] Afterimage Dodge version {Variant}")
        true

    # Ultimate, Hyper Rush: zigzag through up to 6 enemies in front within 20 m,
    # hitting each.
    #   A Zigzag        appear beside each enemy, left and right in turn
    #   B Straight Rush appear behind each enemy
    #   C Finale        big version: zigzag, then a shockwave that throws everyone
    HyperRush(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Targets := NearestEnemies(Ctx, 2000.0 * Ctx.Power, 30.0, 6)
        if (Targets.Length = 0):
            K.PowerManager.Refuse(Ctx.Agent, "Nobody to rush", "Face enemies within 20 m", false)
            return false
        var Side:float = 1.0
        for (Target : Targets, Target.IsActive[]):
            Spot := Target.GetTransform().Translation
            Here := Ctx.Character.GetTransform().Translation
            Toward := FlatDirection(Spot - Here)
            Offset := if (Variant = 1) then Toward * 150.0 else RotateYaw(Toward, 90.0) * (130.0 * Side)
            Afterimage(Ctx, Here)
            if (Ctx.Character.TeleportTo[Spot + Offset, FacingYaw(Toward)]) {}
            HitEnemy(Ctx, Target, 30.0)
            K.Launch(Target, Toward * 6.0, 5.0)
            set Side = -Side
            Sleep(0.15)
        if (Variant = 2):
            Here := Ctx.Character.GetTransform().Translation
            K.Ring(RushCore, Here - vector3{Z := 77.0}, 50.0, 600.0, 0.4)
            LaunchAround(Ctx, Here, 600.0, 10.0, 12.0, array{})
        Print("[Rushmango] Hyper Rush version {Variant} hit {Targets.Length}")
        true

    # Ascension: 10 s of super speed with a trail of afterimages. The 5 s modulator is
    # renewed halfway.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        K := Ctx.Kit
        Notify(Ctx, "Super speed with afterimages")
        K.RushModulator.Activate(Ctx.Agent)
        spawn{ BumpLoop(Ctx, AscensionSeconds, true) }
        Sleep(4.5)
        K.RushModulator.Activate(Ctx.Agent)
        Sleep(AscensionSeconds - 4.5)
        Print("[Rushmango] Ascension ended")
