using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Random }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

CometCore<public>:color = MakeColorFromSRGBValues(255, 70, 110)
CometTail<public>:color = MakeColorFromSRGBValues(150, 220, 255)

# Cometcherry (Mythic, comets): charge, then erase a straight line.
#   Passive   Stardust: every enemy a comet move hits makes your next Comet Beam 10%
#             stronger (5 stacks at most, used up by the beam)
#   Move 1    Comet Beam: charge 1 s, then a 40 m beam
#   Move 2    Comet Dash: a streak of light, you hit everything you pass
#   Move 3    Star Shards: three quick shards
#   Ultimate  Comet Crash: a comet falls where you aim
#   Ascension Comet Rain: 5 impacts
#   Downside  You stand still while charging (Comet Beam, Comet Crash)
cometcherry<public> := class(element_fruit):
    FruitId<override>:string = "cometcherry"
    DisplayName<override>:string = "Cometcherry"
    CooldownSeconds<override>:float = 9.0
    Rarity<override>:fruit_rarity = fruit_rarity.mythic
    CoreColor<override>:color = CometCore
    Tagline<override>:string = "Charge. Aim. Nothing left"
    # Night-sky card: pale rose to cherry, midnight outline, comet-blue ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 244, 248)
        PanelBottom := MakeColorFromSRGBValues(255, 180, 200)
        Stroke := MakeColorFromSRGBValues(24, 16, 60)
        Shadow := MakeColorFromSRGBValues(200, 140, 180)
        RingStart := MakeColorFromSRGBValues(220, 244, 255)
        RingFill := option{CometTail}
    MoveNames<override>:[]string = array{"Comet Beam", "Comet Dash", "Star Shards", "Comet Crash"}
    MoveCooldowns<override>:[]float = array{9.0, 7.0, 5.0, 50.0}
    AscensionSeconds<override>:float = 4.0

    ChargeSeconds:float = 1.0
    MaxStardust:int = 5

    var Stardust:[agent]int = map{}

    OnHitLanded<override>(Ctx:move_context, Target:fort_character):void =
        Have := Stardust[Ctx.Agent] or 0
        if (Have < MaxStardust):
            if (set Stardust[Ctx.Agent] = Have + 1) {}

    # Stand still and charge. Returns false if the caster died meanwhile.
    Charge(Ctx:move_context, Seconds:float)<suspends>:logic =
        K := Ctx.Kit
        Ctx.Character.PutInStasis(stasis_args{AllowTurning := true, AllowFalling := false, AllowEmotes := false})
        K.Ring(CometTail, Ctx.Feet, 400.0, 40.0, Seconds)
        Sleep(Seconds)
        Ctx.Character.ReleaseFromStasis()
        if (Ctx.Character.IsActive[]):
            return true
        false

    # One comet from the sky onto Spot (ground height): a warning ring, the streak, the hit.
    Impact(Ctx:move_context, Spot:vector3, Radius:float, ImpactDamage:float, Warning:float)<suspends>:void =
        K := Ctx.Kit
        K.Ring(CometCore, Spot, Radius, Radius * 0.9, Warning)
        Sleep(Warning)
        K.FlyBeam(CometTail, Spot + vector3{X := -600.0, Z := 2500.0}, Spot, 0.18, 700.0, 0.25)
        K.Ring(CometCore, Spot, 50.0, Radius, 0.35)
        K.FireAt(Spot)
        LaunchAround(Ctx, Spot, Radius, ImpactDamage, 12.0, array{})

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return CometBeam(Ctx)
        if (Slot = MoveSlot2):
            return CometDash(Ctx)
        if (Slot = MoveSlot3):
            return StarShards(Ctx)
        CometCrash(Ctx)

    # Move 1, Comet Beam: charge 1 s standing still, then a 40 m beam, 70 damage to
    # everyone on the line (+10% per Stardust).
    #   A Beam          one beam where you look when the charge ends
    #   B Sweep         three thinner beams in a 16° fan, 35 each
    #   C Sky Beam      in the air: you hang while charging, the beam ends in a 4 m blast
    CometBeam(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, -1, 1)
        K := Ctx.Kit
        Charged := Charge(Ctx, ChargeSeconds)
        if (not Charged?):
            return true
        Stacks := Stardust[Ctx.Agent] or 0
        if (set Stardust[Ctx.Agent] = 0) {}
        Boost := 1.0 + Stacks * 0.1
        Look := Ctx.Character.GetViewRotation().GetLocalForward()
        From := Ctx.Character.GetTransform().Translation + vector3{Z := 40.0}
        Reach := 4000.0 * Ctx.Power
        var Hit:[]agent = array{}
        if (Variant = 1):
            for (Side := -1..1):
                Dir := RotateYaw(Look, Side * 8.0)
                spawn{ K.FlyBeam(CometCore, From, From + Dir * Reach, 0.15, 1200.0, 0.12) }
                HitAlong(Ctx, From, From + Dir * Reach, 110.0, 35.0 * Boost, array{})
        else:
            To := From + Look * Reach
            spawn{ K.FlyBeam(CometCore, From, To, 0.15, 1500.0, 0.3) }
            spawn{ K.FlyBeam(CometTail, From, To, 0.2, 1500.0, 0.12) }
            set Hit = HitAlong(Ctx, From, To, 160.0, 70.0 * Boost, array{})
            if (Variant = 2):
                K.Ring(CometCore, To, 50.0, 400.0, 0.3)
                set Hit = HitInSphere(Ctx, To, 400.0, 30.0 * Boost, Hit)
        Print("[Cometcherry] Comet Beam version {Variant}, {Stacks} stardust, {Hit.Length} hits")
        true

    # Move 2, Comet Dash: a 12 m dash, 30 damage to everyone you pass.
    #   A Dash          straight
    #   B Rising Dash   forward and up (fast)
    #   C Meteor Dash   in the air: down and forward, 4 m blast where you land
    CometDash(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        Start := Ctx.Origin
        Up := if (Variant = 1) then 10.0 else if (Variant = 2) then -14.0 else 1.0
        K.Launch(Ctx.Character, Ctx.Forward * (34.0 * Ctx.Power), Up)
        Sleep(0.35)
        if (Variant = 2):
            WaitForLanding(Ctx.Character, 1.5)
        Stop := Ctx.Character.GetTransform().Translation
        spawn{ K.FlyBeam(CometTail, Start, Stop, 0.2, 400.0, 0.1) }
        var Hit:[]agent = HitAlong(Ctx, Start, Stop, 180.0, 30.0, array{})
        if (Variant = 2):
            Feet := Stop - vector3{Z := 77.0}
            K.Ring(CometCore, Feet, 40.0, 400.0, 0.3)
            set Hit = LaunchAround(Ctx, Feet, 400.0, 25.0, 8.0, Hit)
        Print("[Cometcherry] Comet Dash version {Variant}, {Hit.Length} hits")
        true

    # Move 3, Star Shards: 3 shards, 25 m, 15 damage each.
    #   A Volley        one after another where you aim
    #   B Fan           all three at once in a 24° fan (fast)
    #   C Seekers       big version: each flies to one of the 3 nearest enemies in front
    StarShards(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        Reach := 2500.0 * Ctx.Power
        if (Variant = 2):
            Targets := NearestEnemies(Ctx, Reach, 40.0, 3)
            for (Target : Targets):
                spawn{ K.FlyOrb(CometTail, 0.3, Ctx.Origin, Target.GetTransform().Translation, 0.2, 60.0) }
                HitEnemy(Ctx, Target, 15.0)
            Print("[Cometcherry] Seekers on {Targets.Length}")
            return true
        var Total:int = 0
        for (Index := -1..1):
            Dir := if (Variant = 1) then RotateYaw(Ctx.Aim, Index * 12.0) else Ctx.Aim
            From := Ctx.Character.GetTransform().Translation + vector3{Z := 40.0}
            To := From + Dir * Reach
            Found := FirstAlong(Ctx, From, To, 110.0)
            var End:vector3 = To
            if (Victim := Found?):
                set End = Victim.GetTransform().Translation
                HitEnemy(Ctx, Victim, 15.0)
                set Total += 1
            spawn{ K.FlyOrb(CometTail, 0.3, From, End, 0.18, 0.0) }
            if (Variant = 0):
                Sleep(0.15)
        Print("[Cometcherry] Star Shards version {Variant}, {Total} hits")
        true

    # Ultimate, Comet Crash: charge 1 s, then a comet lands 25 m ahead (or on the enemy
    # you aim at): 10 m, 90 damage.
    #   A Crash         one comet
    #   B Twin Comets   two smaller ones (7 m, 55 each), the second 6 m further
    #   C Cataclysm     big version: 13 m, 110 damage
    CometCrash(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Charged := Charge(Ctx, ChargeSeconds)
        if (not Charged?):
            return true
        Nearest := NearestInFront(Ctx, 3500.0, 15.0)
        var Spot:vector3 = Ctx.Feet + Ctx.Forward * 2500.0
        if (Target := Nearest?):
            set Spot = Target.GetTransform().Translation - vector3{Z := 77.0}
        if (Variant = 1):
            spawn{ Impact(Ctx, Spot, 700.0 * Ctx.Power, 55.0, 0.5) }
            Impact(Ctx, Spot + Ctx.Forward * 600.0, 700.0 * Ctx.Power, 55.0, 0.9)
        else:
            BaseRadius := if (Variant = 2) then 1300.0 else 1000.0
            CrashDamage := if (Variant = 2) then 110.0 else 90.0
            Impact(Ctx, Spot, BaseRadius * Ctx.Power, CrashDamage, 0.6)
        Print("[Cometcherry] Comet Crash version {Variant}")
        true

    # Ascension, Comet Rain: 5 impacts over 4 s, 6 m and 50 damage each. They fall on
    # enemies within 30 m; with fewer than 5 enemies the rest fall at random around you.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Comet Rain")
        K := Ctx.Kit
        Targets := K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, 3000.0)
        for (Index := 0..4):
            var Spot:vector3 = Ctx.Feet + RotateYaw(Ctx.Forward, GetRandomFloat(0.0, 360.0)) * GetRandomFloat(600.0, 1800.0)
            if (Target := Targets[Index], Target.IsActive[]):
                set Spot = Target.GetTransform().Translation - vector3{Z := 77.0}
            spawn{ Impact(Ctx, Spot, 600.0, 50.0, 0.6) }
            Sleep(0.75)
        Sleep(0.5)
        Print("[Cometcherry] Comet Rain ended")
