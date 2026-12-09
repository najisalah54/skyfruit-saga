using { /Fortnite.com/Characters }
using { /Fortnite.com/Game }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

GraniteCore<public>:color = MakeColorFromSRGBValues(214, 160, 96)
# The glow in the cracks of the stone.
GraniteGlow<public>:color = MakeColorFromSRGBValues(255, 170, 60)

# Granite Grapefruit (Rare, earth): walls, pillars and boulders from the ground.
#   Passive   Rooted: no knockback while standing still
#   Move 1    Earth Wall: a stone wall rises from the ground and blocks shots for 5 s
#   Move 2    Stone Surge: a line of rock pillars erupts towards an enemy and launches them
#   Move 3    Boulder Toss: rip a boulder from the ground and throw it
#   Ultimate  Tectonic Shift: the ground heaves in waves of rising slabs, knocking up
#             every enemy within 15 m
#   Ascension Stone Armour: 50% less damage, every step sends a small tremor (10 s)
#   Downside  Slow to cast: every move waits an extra 0.35 s
granite_grapefruit<public> := class(element_fruit):
    FruitId<override>:string = "granite_grapefruit"
    DisplayName<override>:string = "Granite Grapefruit"
    CooldownSeconds<override>:float = 10.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = GraniteCore
    Tagline<override>:string = "Raise walls, pillars and boulders from the ground"
    # Sandstone card: pale sand to clay, dark stone outline, ring from glowing crack orange.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(250, 240, 222)
        PanelBottom := MakeColorFromSRGBValues(222, 196, 156)
        Stroke := MakeColorFromSRGBValues(74, 52, 40)
        Shadow := MakeColorFromSRGBValues(176, 140, 100)
        RingStart := GraniteGlow
    MoveNames<override>:[]string = array{"Earth Wall", "Stone Surge", "Boulder Toss", "Tectonic Shift"}
    MoveCooldowns<override>:[]float = array{10.0, 9.0, 8.0, 50.0}
    CastDelay<override>:float = 0.35

    # Rooted: below this ground speed (m/s) you count as standing still.
    StillSpeed:float = 0.5
    # Stone Armour gives this share of every hit back as health.
    ArmourShare:float = 0.5

    var DamageSubscriptions:[agent]cancelable = map{}
    # Rooted: was the player standing still at the last sample (10 a second)? Sampled
    # ahead of the hit, because the knockback may already be in the velocity when the
    # damage event arrives.
    var WasStill:[agent]logic = map{}
    var Watching:[agent]logic = map{}

    # --- Passive and Ascension damage handling ---------------------------------------------

    OnEquipped<override>(Agent:agent):void =
        if (DamageSubscriptions[Agent]):
            return
        if (set Watching[Agent] = true) {}
        spawn{ StillLoop(Agent) }
        if (Character := Agent.GetFortCharacter[]):
            Subscription := Character.DamagedEvent().Subscribe(OnDamaged)
            if (set DamageSubscriptions[Agent] = Subscription) {}

    OnUnequipped<override>(Agent:agent):void =
        if (set Watching[Agent] = false) {}
        if (set WasStill[Agent] = false) {}
        if (Subscription := DamageSubscriptions[Agent]):
            Subscription.Cancel()
        var Kept:[agent]cancelable = map{}
        for (Owner -> Subscription : DamageSubscriptions, Owner <> Agent):
            if (set Kept[Owner] = Subscription) {}
        set DamageSubscriptions = Kept

    OnDamaged(Result:damage_result):void =
        if (Character := fort_character[Result.Target], Agent := Character.GetAgent[]):
            # Stone Armour: half of the damage comes straight back.
            if (IsAscended(Agent)?):
                RefundDamage(Character, Result.Amount * ArmourShare)
            # Rooted: standing on the ground and not moving cancels the knockback.
            if (WasStill[Agent]?):
                spawn{ HoldGround(Character) }

    StillLoop(Agent:agent)<suspends>:void =
        var LastSpot:vector3 = vector3{}
        loop:
            if (not Watching[Agent]?):
                break
            var Still:logic = false
            if (Character := Agent.GetFortCharacter[], Character.IsActive[], Character.IsOnGround[]):
                # Real walking speed over the last 0.1 s.
                Spot := Character.GetTransform().Translation
                Speed := Distance(Spot, LastSpot) / 10.0
                set LastSpot = Spot
                if (Speed < StillSpeed):
                    set Still = true
            if (set WasStill[Agent] = Still) {}
            Sleep(0.1)

    # Knockback arrives as velocity right after the hit, so keep the character's
    # ground velocity at zero for a moment. Untested: the order of damage and
    # knockback in Fortnite decides if this works.
    HoldGround(Character:fort_character)<suspends>:void =
        for (Tick := 1..4):
            if (Character.IsActive[]):
                Fall := GetVelocity(Character).Z
                SetVelocity(Character, vector3{Z := Min(Fall, 0.0)})
            Sleep(0.05)

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return EarthWall(Ctx)
        if (Slot = MoveSlot2):
            return StoneSurge(Ctx)
        if (Slot = MoveSlot3):
            return BoulderToss(Ctx)
        TectonicShift(Ctx)

    # Move 1, Earth Wall. The wall prop has collision, so it really blocks shots and
    # players. It stays 5 s.
    #   A Bulwark       one wide wall 4 m in front of you
    #   B Crescent      three wall pieces in a curve around your front
    #   C Uplift        big version (3rd combo hit): the wall rises under the nearest
    #                   enemy in front of you and throws them up
    EarthWall(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Found := NearestInFront(Ctx, 800.0 * Ctx.Power, 40.0)
        if (Variant = 2, Target := Found?):
            Under := Target.GetTransform().Translation - vector3{Z := 77.0}
            K.RaiseProp(K.Walls, Under, FacingYaw(Ctx.Forward), 400.0, 0.2, 5.0)
            HitEnemy(Ctx, Target, 25.0)
            K.Launch(Target, vector3{}, 14.0)
            Print("[GraniteGrapefruit] Earth Wall C Uplift")
        else if (Variant = 1):
            for (Angle : array{-35.0, 0.0, 35.0}):
                Dir := RotateYaw(Ctx.Forward, Angle)
                K.RaiseProp(K.Walls, Ctx.Feet + Dir * 450.0, FacingYaw(Dir), 400.0, 0.25, 5.0)
            Print("[GraniteGrapefruit] Earth Wall B Crescent")
        else:
            Raised := K.RaiseProp(K.Walls, Ctx.Feet + Ctx.Forward * 400.0, FacingYaw(Ctx.Forward), 400.0, 0.25, 5.0)
            RaisedText := if (Raised?) then "yes" else "no, the wall pool is empty"
            Print("[GraniteGrapefruit] Earth Wall A Bulwark, prop raised: {RaisedText}")
        K.Ring(GraniteGlow, Ctx.Feet, 50.0, 300.0, 0.3)
        true

    # Move 2, Stone Surge: pillars erupt one after another towards the nearest enemy in
    # front (or 15 m straight ahead) and launch whoever stands on them.
    #   A Straight      a straight line of pillars
    #   B Zigzag        pillars alternate left and right of the line
    #   C Cage          big version: after the line, a ring of pillars around the target
    StoneSurge(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Found := NearestInFront(Ctx, 2000.0 * Ctx.Power, 30.0)
        var Goal:vector3 = Ctx.Feet + Ctx.Forward * (1500.0 * Ctx.Power)
        if (Target := Found?):
            set Goal = Target.GetTransform().Translation - vector3{Z := 77.0}
        Line := vector3{X := Goal.X - Ctx.Feet.X, Y := Goal.Y - Ctx.Feet.Y, Z := 0.0}
        LineLength := Sqrt(Line.X * Line.X + Line.Y * Line.Y)
        Dir := UnitOr(Line, Ctx.Forward)
        Count := Max(3, Floor[LineLength / 200.0] or 3)
        Right := RotateYaw(Dir, 90.0)
        var Launched:[]agent = array{}
        for (Index := 1..Count):
            Zig := if (Variant = 1, Mod[Index, 2] = 0) then 120.0 else if (Variant = 1) then -120.0 else 0.0
            Spot := Ctx.Feet + Dir * (LineLength * (Index * 1.0) / (Count * 1.0)) + Right * Zig
            K.RaiseProp(K.Pillars, Spot, FacingYaw(Dir), 300.0, 0.12, 1.5)
            set Launched = LaunchAround(Ctx, Spot, 200.0, 20.0, 16.0, Launched)
            Sleep(0.07)
        if (Variant = 2):
            for (Angle := 0..5):
                Spot := Goal + RotateYaw(Dir, Angle * 60.0) * 250.0
                K.RaiseProp(K.Pillars, Spot, FacingYaw(Dir), 300.0, 0.15, 2.0)
            set Launched = LaunchAround(Ctx, Goal, 300.0, 25.0, 18.0, Launched)
        Print("[GraniteGrapefruit] Stone Surge version {Variant}, {Count} pillars, launched {Launched.Length}")
        true

    # Move 3, Boulder Toss.
    #   A Overhead      the boulder flies in an arc to where you aim (up to 25 m)
    #   B Rolling Rock  rolls 20 m along the ground and hits everything on the way
    #   C Shatter       big version: on impact it splits into three pieces that land around it
    BoulderToss(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        if (Variant = 1):
            Start := Ctx.Feet + Ctx.Forward * 150.0 + vector3{Z := 60.0}
            Stop := Start + Ctx.Forward * (2000.0 * Ctx.Power)
            Rolling := K.ThrowProp(K.Boulders, Start, Stop, 1.2, 0.0)
            if (not Rolling?):
                spawn{ K.FlyOrb(GraniteCore, 1.2, Start, Stop, 1.45, 0.0) }
            Sleep(0.25)
            var Rolled:[]agent = array{}
            for (Step := 1..10):
                Sleep(0.12)
                Spot := LerpVector(Start, Stop, Step * 0.1)
                K.DustAt(Spot)
                set Rolled = LaunchAround(Ctx, Spot, 220.0, 30.0, 8.0, Rolled)
            Print("[GraniteGrapefruit] Boulder Toss B Rolling Rock hit {Rolled.Length}")
            return true
        Hand := Ctx.Origin + Ctx.Forward * 150.0 + vector3{Z := 120.0}
        Land := AimPoint(Ctx, 2500.0 * Ctx.Power)
        Thrown := K.ThrowProp(K.Boulders, Hand, Land, 0.7, 300.0)
        if (not Thrown?):
            spawn{ K.FlyOrb(GraniteCore, 1.2, Hand, Land, 0.95, 300.0) }
        # The prop is ripped out of the ground for 0.25 s, then flies 0.7 s.
        Sleep(0.95)
        K.Ring(GraniteGlow, Land, 50.0, 350.0, 0.3)
        var Hit:[]agent = LaunchAround(Ctx, Land, 300.0 * Ctx.Power, 50.0, 10.0, array{})
        if (Variant = 2):
            Pieces := for (Angle : array{0.0, 120.0, 240.0}):
                Land + RotateYaw(Ctx.Forward, Angle) * 350.0
            for (Piece : Pieces):
                spawn{ K.FlyOrb(GraniteCore, 0.4, Land, Piece, 0.3, 120.0) }
            Sleep(0.3)
            for (Piece : Pieces):
                K.DustAt(Piece)
                set Hit = LaunchAround(Ctx, Piece, 200.0, 20.0, 6.0, Hit)
        Print("[GraniteGrapefruit] Boulder Toss version {Variant} hit {Hit.Length}")
        true

    # Ultimate, Tectonic Shift: slabs heave up in waves. In the end every enemy within
    # 15 m has been knocked up once.
    #   A Ripple        three rings of slabs at 5, 10 and 15 m
    #   B Heave         six rows of slabs roll forward, 6 m wide
    #   C Spiral        big version: slabs spiral outward from you
    TectonicShift(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Reach := 1500.0 * Ctx.Power
        var Heaved:[]agent = array{}
        if (Variant = 0):
            for (Wave := 1..3):
                Radius := Reach * (Wave * 1.0) / 3.0
                SlabCount := 6 * Wave
                for (Index := 0..(SlabCount - 1)):
                    Dir := RotateYaw(Ctx.Forward, Index * (360.0 / (SlabCount * 1.0)))
                    K.RaiseProp(K.Slabs, Ctx.Feet + Dir * Radius, FacingYaw(Dir), 250.0, 0.15, 0.8)
                K.Ring(GraniteGlow, Ctx.Feet, Radius - 300.0, Radius + 100.0, 0.4)
                set Heaved = LaunchAround(Ctx, Ctx.Feet, Radius + 100.0, 40.0, 18.0, Heaved)
                Sleep(0.3)
        else if (Variant = 1):
            Right := RotateYaw(Ctx.Forward, 90.0)
            for (Row := 1..6):
                Center := Ctx.Feet + Ctx.Forward * (Reach * (Row * 1.0) / 6.0)
                for (Column : array{-300.0, 0.0, 300.0}):
                    K.RaiseProp(K.Slabs, Center + Right * Column, FacingYaw(Ctx.Forward), 250.0, 0.15, 0.8)
                set Heaved = LaunchAround(Ctx, Center, 450.0, 40.0, 18.0, Heaved)
                Sleep(0.15)
        else:
            for (Index := 0..17):
                Dir := RotateYaw(Ctx.Forward, Index * 40.0)
                Spot := Ctx.Feet + Dir * (150.0 + Reach * (Index * 1.0) / 17.0)
                K.RaiseProp(K.Slabs, Spot, FacingYaw(Dir), 250.0, 0.12, 0.8)
                set Heaved = LaunchAround(Ctx, Spot, 350.0, 40.0, 18.0, Heaved)
                Sleep(0.05)
        # Everyone within reach is knocked up, also between the slabs.
        set Heaved = LaunchAround(Ctx, Ctx.Feet, Reach, 40.0, 18.0, Heaved)
        Print("[GraniteGrapefruit] Tectonic Shift version {Variant} knocked up {Heaved.Length}")
        true

    # Ascension, Stone Armour: half of all damage comes back (OnDamaged), and every step
    # while moving on the ground sends a small tremor.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        K := Ctx.Kit
        Notify(Ctx, "Stone Armour: you take half damage")
        K.Ring(GraniteGlow, Ctx.Feet, 50.0, 500.0, 0.5)
        Begin := GetSimulationElapsedTime()
        var LastSpot:vector3 = Ctx.Character.GetTransform().Translation
        loop:
            if (GetSimulationElapsedTime() - Begin >= AscensionSeconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            # Real walking speed over the last half second.
            Spot := Ctx.Character.GetTransform().Translation
            Speed := Distance(Spot, LastSpot) / 50.0
            set LastSpot = Spot
            if (Ctx.Character.IsOnGround[], Speed > 2.0, Speed < 30.0):
                Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
                K.DustAt(Feet)
                Targets := K.EnemiesInSphere(Ctx.Agent, Feet, 250.0)
                for (Target : Targets):
                    Target.Damage(5.0)
                    K.Launch(Target, vector3{}, 5.0)
            Sleep(0.5)
        Print("[GraniteGrapefruit] Stone Armour ended")
