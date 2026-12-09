using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Random }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

SeedCore<public>:color = MakeColorFromSRGBValues(255, 90, 95)
SeedLeaf<public>:color = MakeColorFromSRGBValues(120, 210, 110)

# Seedstorm Pomegranate (Common, seeds): shotgun seeds, mines and plant walls.
#   Passive   Knockouts drop a healing seed (+25 health for you or a teammate)
#   Move 1    Seed Shot: shotgun burst of glowing seeds
#   Move 2    Seed Mine: a seed that pops when an enemy steps on it (3 at most)
#   Move 3    Sprout Wall: a wall of plants for 5 s
#   Ultimate  Seed Rain: seeds rain over a 10 m area
#   Ascension Every seed pops twice for 12 s
#   Downside  Short range
seedstorm_pomegranate<public> := class(element_fruit):
    FruitId<override>:string = "seedstorm_pomegranate"
    DisplayName<override>:string = "Seedstorm Pomegranate"
    CooldownSeconds<override>:float = 5.0
    Rarity<override>:fruit_rarity = fruit_rarity.common
    CoreColor<override>:color = SeedCore
    Tagline<override>:string = "Burst of glowing seeds at close range"
    # Orchard card: cream to pomegranate pink, deep red outline, leaf-green ring start.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 246, 240)
        PanelBottom := MakeColorFromSRGBValues(255, 196, 196)
        Stroke := MakeColorFromSRGBValues(110, 20, 36)
        Shadow := MakeColorFromSRGBValues(230, 130, 140)
        RingStart := SeedLeaf
    MoveNames<override>:[]string = array{"Seed Shot", "Seed Mine", "Sprout Wall", "Seed Rain"}
    MoveCooldowns<override>:[]float = array{5.0, 8.0, 12.0, 40.0}
    AscensionSeconds<override>:float = 12.0

    MaxMines:int = 3
    SeedHeal:float = 25.0

    var MinesOut:[agent]int = map{}

    # --- Passive: healing seeds -------------------------------------------------------------

    OnHitLanded<override>(Ctx:move_context, Target:fort_character):void =
        Health := Target.GetHealth()
        if (Health <= 0.5):
            spawn{ HealingSeed(Ctx, Target.GetTransform().Translation - vector3{Z := 60.0}) }

    # Lies on the ground for 15 s; the first teammate (or you) to touch it heals.
    HealingSeed(Ctx:move_context, Spot:vector3)<suspends>:void =
        Found := Ctx.Kit.PlaceOrb(SeedLeaf, 0.35, Spot)
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= 15.0):
                break
            var Taken:logic = false
            Friends := Ctx.Kit.GetAllies(Ctx.Agent)
            for (Friend : Friends, not Taken?, Distance(Friend.GetTransform().Translation, Spot) <= 150.0):
                Friend.Heal(SeedHeal)
                set Taken = true
            if (Taken?):
                break
            Sleep(0.2)
        if (Orb := Found?):
            Orb.Remove()

    # A seed popping at Spot. During the Ascension it pops a second time.
    Pop(Ctx:move_context, Spot:vector3, Radius:float, BaseDamage:float):void =
        Ctx.Kit.Ring(SeedCore, Spot, 30.0, Radius, 0.25)
        HitInSphere(Ctx, Spot, Radius, BaseDamage, array{})
        if (IsAscended(Ctx.Agent)?):
            spawn{ PopAgain(Ctx, Spot, Radius, BaseDamage) }

    PopAgain(Ctx:move_context, Spot:vector3, Radius:float, BaseDamage:float)<suspends>:void =
        Sleep(0.4)
        Ctx.Kit.Ring(SeedLeaf, Spot, 30.0, Radius, 0.25)
        HitInSphere(Ctx, Spot, Radius, BaseDamage, array{})

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return SeedShot(Ctx)
        if (Slot = MoveSlot2):
            return SeedMine(Ctx)
        if (Slot = MoveSlot3):
            return SproutWall(Ctx)
        SeedRain(Ctx)

    # Move 1, Seed Shot: 8 seeds, each hits the first enemy in its path.
    #   A Wide Spray    60° spread, 7 m
    #   B Tight Burst   20° spread, 9 m, harder (low health)
    #   C Bouncing Seeds big version: seeds land and pop in a second spot further on
    SeedShot(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        Spread := if (Variant = 1) then 20.0 else 60.0
        BaseReach := if (Variant = 1) then 900.0 else 700.0
        Reach := BaseReach * Ctx.Power
        SeedDamage := if (Variant = 1) then 8.0 else 6.0
        var Hits:int = 0
        for (Index := 0..7):
            Angle := -Spread * 0.5 + Spread * (Index * 1.0) / 7.0 + GetRandomFloat(-3.0, 3.0)
            Dir := RotateYaw(Ctx.Aim, Angle)
            From := Ctx.Origin + Dir * 60.0 + vector3{Z := 30.0}
            To := From + Dir * Reach
            spawn{ K.FlyOrb(SeedCore, 0.15, From, To, 0.2, 0.0) }
            Targets := K.EnemiesNearSegment(Ctx.Agent, From, To, 100.0)
            var Nearest:?fort_character = false
            var NearestGap:float = Reach + 1.0
            for (Target : Targets):
                Gap := Distance(Target.GetTransform().Translation, From)
                if (Gap < NearestGap):
                    set NearestGap = Gap
                    set Nearest = option{Target}
            if (Target := Nearest?):
                HitEnemy(Ctx, Target, SeedDamage)
                set Hits += 1
            else if (Variant = 2):
                Land := Ctx.Feet + FlatDirection(Dir) * Reach
                Bounce := Land + FlatDirection(Dir) * 300.0
                spawn{ K.FlyOrb(SeedCore, 0.15, Land, Bounce, 0.25, 80.0) }
                Pop(Ctx, Bounce, 150.0, SeedDamage)
        Print("[SeedstormPomegranate] Seed Shot version {Variant}, {Hits} seeds hit")
        true

    # Move 2, Seed Mine: arms after 0.5 s, pops when an enemy comes within 1.5 m,
    # lasts 30 s. At most 3 mines out.
    #   A Plant         at your feet
    #   B Toss          5 m in front of you
    #   C Cluster       big version: three small mines in a triangle
    SeedMine(Ctx:move_context)<suspends>:logic =
        Out := MinesOut[Ctx.Agent] or 0
        if (Out >= MaxMines):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "3 mines out", "Wait until one pops", false)
            return false
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        var Spots:[]vector3 = array{Ctx.Feet}
        if (Variant = 1):
            set Spots = array{Ctx.Feet + Ctx.Forward * 500.0}
        else if (Variant = 2):
            set Spots = for (Angle : array{0.0, 120.0, 240.0}):
                Ctx.Feet + Ctx.Forward * 300.0 + RotateYaw(Ctx.Forward, Angle) * 150.0
        MineDamage := if (Variant = 2) then 20.0 else 35.0
        for (Spot : Spots):
            spawn{ MineLife(Ctx, Spot, MineDamage) }
        if (set MinesOut[Ctx.Agent] = Out + 1) {}
        Print("[SeedstormPomegranate] Seed Mine version {Variant}")
        true

    MineLife(Ctx:move_context, Spot:vector3, BaseDamage:float)<suspends>:void =
        Found := Ctx.Kit.PlaceOrb(SeedCore, 0.3, Spot)
        Sleep(0.5)
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= 30.0):
                break
            Near := Ctx.Kit.EnemiesInSphere(Ctx.Agent, Spot + vector3{Z := 77.0}, 150.0)
            if (Near.Length > 0):
                Pop(Ctx, Spot, 250.0, BaseDamage)
                break
            Sleep(0.1)
        if (Orb := Found?):
            Orb.Remove()
        Out := MinesOut[Ctx.Agent] or 1
        if (set MinesOut[Ctx.Agent] = Max(0, Out - 1)) {}

    # Move 3, Sprout Wall: plant props rise for 5 s and block shots.
    #   A Hedge         a straight wall 3 m in front of you
    #   B Bower         a half ring around your front
    #   C Thorn Hedge   big version: enemies next to the wall are rooted for 1 s
    SproutWall(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Right := RotateYaw(Ctx.Forward, 90.0)
        var Spots:[]vector3 = array{}
        if (Variant = 1):
            set Spots = for (Angle : array{-60.0, -30.0, 0.0, 30.0, 60.0}):
                Ctx.Feet + RotateYaw(Ctx.Forward, Angle) * 350.0
        else:
            set Spots = for (Offset : array{-300.0, -150.0, 0.0, 150.0, 300.0}):
                Ctx.Feet + Ctx.Forward * 300.0 + Right * Offset
        for (Spot : Spots):
            Outward := FlatDirection(Spot - Ctx.Feet)
            K.RaiseProp(K.Sprouts, Spot, FacingYaw(RotateYaw(Outward, K.SproutTurn)), 300.0, 0.3, 5.0)
        if (Variant = 2):
            Sleep(0.3)
            for (Spot : Spots):
                Targets := K.EnemiesInSphere(Ctx.Agent, Spot + vector3{Z := 77.0}, 200.0)
                for (Target : Targets):
                    HitEnemy(Ctx, Target, 8.0)
                    K.Freeze(Target, 1.0)
        Print("[SeedstormPomegranate] Sprout Wall version {Variant}")
        true

    # Ultimate, Seed Rain: for 3 s, seeds rain on a 10 m circle.
    #   A Downpour      where you aim
    #   B Canopy        around you
    #   C Storm Cloud   big version: the rain follows you
    SeedRain(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Radius := 1000.0 * Ctx.Power
        Fixed := if (Variant = 0) then AimPoint(Ctx, 1500.0) else Ctx.Feet
        for (Tick := 1..15):
            Center := if (Variant = 2) then Ctx.Character.GetTransform().Translation - vector3{Z := 77.0} else Fixed
            for (Drop := 1..4):
                Angle := GetRandomFloat(0.0, 360.0)
                Along := Radius * Sqrt(GetRandomFloat(0.0, 1.0))
                Spot := Center + RotateYaw(vector3{X := 1.0}, Angle) * Along
                spawn{ K.FlyBeam(SeedCore, Spot + vector3{Z := 800.0}, Spot, 0.2, 40.0, 0.04) }
                Pop(Ctx, Spot, 150.0, 8.0)
            Sleep(0.2)
        Print("[SeedstormPomegranate] Seed Rain version {Variant}")
        true

    # Ascension: every seed pops twice (Pop checks IsAscended).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Every seed pops twice")
        Ctx.Kit.Ring(SeedCore, Ctx.Feet, 50.0, 500.0, 0.5)
        Sleep(AscensionSeconds)
        Print("[SeedstormPomegranate] Ascension ended")
