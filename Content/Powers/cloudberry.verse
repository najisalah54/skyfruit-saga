using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

CloudCore<public>:color = MakeColorFromSRGBValues(214, 236, 255)
CloudBolt<public>:color = MakeColorFromSRGBValues(255, 240, 150)

# Cloudberry (Legendary, sky): make your own ground out of clouds.
#   Passive   Soft landing: Cloud Step and Cloud Stairs stop your fall
#   Move 1    Cloud Step: a cloud platform under your feet
#   Move 2    Cloud Stairs: a row of platforms rising ahead of you
#   Move 3    Puff: a burst of air that throws you up and enemies away
#   Ultimate  Thunderhead: a storm cloud that strikes with lightning
#   Ascension Ride a cloud: fly for 15 s
#   Downside  Clouds vanish after 5 s
#
# Platforms are props from the kit's CloudProps pool (flat, walkable, collision on).
# Without props you get the VFX ring but nothing to stand on.
cloudberry<public> := class(element_fruit):
    FruitId<override>:string = "cloudberry"
    DisplayName<override>:string = "Cloudberry"
    CooldownSeconds<override>:float = 5.0
    Rarity<override>:fruit_rarity = fruit_rarity.legendary
    CoreColor<override>:color = CloudCore
    Tagline<override>:string = "Walk where there is no ground"
    # Sky card: white to pale blue, slate-blue outline, sun-yellow ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 255, 255)
        PanelBottom := MakeColorFromSRGBValues(206, 228, 250)
        Stroke := MakeColorFromSRGBValues(44, 70, 110)
        Shadow := MakeColorFromSRGBValues(160, 190, 225)
        RingStart := MakeColorFromSRGBValues(255, 250, 210)
        RingFill := option{CloudBolt}
    MoveNames<override>:[]string = array{"Cloud Step", "Cloud Stairs", "Puff", "Thunderhead"}
    MoveCooldowns<override>:[]float = array{5.0, 9.0, 7.0, 45.0}
    AscensionSeconds<override>:float = 15.0

    CloudSeconds:float = 5.0
    RideSpeed:float = 9.0

    # One platform with its top at Spot, for 5 s.
    Platform(Ctx:move_context, Spot:vector3):void =
        K := Ctx.Kit
        K.Ring(CloudCore, Spot, 60.0, 220.0, 0.3)
        K.WalkProp(K.Clouds, Spot, Spot, FacingYaw(Ctx.Forward), CloudSeconds)

    # Stops the caster's fall so they land on a fresh platform instead of dropping past it.
    Catch(Ctx:move_context):void =
        Velocity := Ctx.Character.GetLinearVelocity()
        if (Velocity.Z < 0.0):
            Ctx.Character.SetLinearVelocity(vector3{X := Velocity.X, Y := Velocity.Y, Z := 0.0})

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return CloudStep(Ctx)
        if (Slot = MoveSlot2):
            return CloudStairs(Ctx)
        if (Slot = MoveSlot3):
            return Puff(Ctx)
        Thunderhead(Ctx)

    # Move 1, Cloud Step: a platform right under your feet for 5 s.
    #   A Step          under you
    #   B Bridge        three platforms in a row ahead (fast)
    #   C Lift          big version: the platform appears 3 m higher and you are thrown onto it
    CloudStep(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        Catch(Ctx)
        if (Variant = 1):
            for (Index := 0..2):
                Platform(Ctx, Ctx.Feet + Ctx.Forward * (Index * 350.0))
        else if (Variant = 2):
            K.Launch(Ctx.Character, vector3{}, 10.0)
            Sleep(0.35)
            Platform(Ctx, Ctx.Character.GetTransform().Translation - vector3{Z := 90.0})
        else:
            Platform(Ctx, Ctx.Feet - vector3{Z := 5.0})
        Print("[Cloudberry] Cloud Step version {Variant}")
        true

    # Move 2, Cloud Stairs: 5 platforms ahead, each 1.2 m higher, 3 m apart.
    #   A Stairs        straight
    #   B Spiral        the stairs curve to the right
    #   C Steep         in the air: 4 platforms, 2 m higher each
    CloudStairs(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, -1, 1)
        Catch(Ctx)
        Steps := if (Variant = 2) then 4 else 5
        Rise := if (Variant = 2) then 200.0 else 120.0
        var Spot:vector3 = Ctx.Feet - vector3{Z := 5.0}
        var Heading:vector3 = Ctx.Forward
        for (Index := 1..Steps):
            Platform(Ctx, Spot)
            if (Variant = 1):
                set Heading = RotateYaw(Heading, 30.0)
            set Spot = Spot + Heading * 300.0 + vector3{Z := Rise}
            Sleep(0.08)
        Print("[Cloudberry] Cloud Stairs version {Variant}")
        true

    # Move 3, Puff: you are thrown 8 m up; enemies within 5 m take 15 and are pushed away.
    #   A Puff          straight up
    #   B Gust Hop      up and 8 m forward (fast)
    #   C Downburst     in the air: no lift, but 30 damage to enemies under you (6 m)
    Puff(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        if (Variant = 2):
            K.Ring(CloudCore, Ctx.Feet, 60.0, 600.0, 0.3)
            Under := K.EnemiesNearSegment(Ctx.Agent, Ctx.Origin, Ctx.Origin - vector3{Z := 1500.0}, 600.0)
            for (Target : Under):
                HitEnemy(Ctx, Target, 30.0)
                K.Launch(Target, vector3{}, -15.0)
            Print("[Cloudberry] Downburst hit {Under.Length}")
            return true
        K.Ring(CloudCore, Ctx.Feet, 50.0, 500.0, 0.3)
        Hit := LaunchAround(Ctx, Ctx.Feet, 500.0 * Ctx.Power, 15.0, 5.0, array{})
        Push := if (Variant = 1) then Ctx.Forward * 9.0 else vector3{}
        K.Launch(Ctx.Character, Push, 13.0)
        Print("[Cloudberry] Puff version {Variant} hit {Hit.Length}")
        true

    # Ultimate, Thunderhead: a storm 20 m ahead (or on the enemy you aim at): 3 lightning
    # strikes, 1 s apart, 35 damage each in 5 m.
    #   A Storm         3 strikes on one spot
    #   B Rolling Storm the strikes walk 5 m further each time
    #   C Tempest       big version: 5 strikes
    Thunderhead(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Nearest := NearestInFront(Ctx, 2500.0 * Ctx.Power, 20.0)
        var Spot:vector3 = Ctx.Feet + Ctx.Forward * 2000.0
        if (Target := Nearest?):
            set Spot = Target.GetTransform().Translation - vector3{Z := 77.0}
        Strikes := if (Variant = 2) then 5 else 3
        Radius := 500.0 * Ctx.Power
        var Total:int = 0
        for (Index := 1..Strikes):
            K.Ring(CloudBolt, Spot, Radius, Radius * 0.9, 0.6)
            Sleep(0.6)
            spawn{ K.FlyBeam(CloudBolt, Spot + vector3{Z := 1500.0}, Spot, 0.12, 600.0, 0.15) }
            Sleep(0.12)
            Hit := HitInSphere(Ctx, Spot + vector3{Z := 77.0}, Radius, 35.0, array{})
            set Total += Hit.Length
            K.DustAt(Spot)
            if (Variant = 1):
                set Spot = Spot + Ctx.Forward * 500.0
            Sleep(0.28)
        Print("[Cloudberry] Thunderhead version {Variant}, {Total} hits")
        true

    # Ascension, Ride a cloud: 15 s of flight at 9 m/s where you look. A small cloud
    # ring follows your feet.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Cloud ride: look where you want to fly")
        K := Ctx.Kit
        Begin := GetSimulationElapsedTime()
        var NextRing:float = 0.0
        loop:
            Elapsed := GetSimulationElapsedTime() - Begin
            if (Elapsed >= AscensionSeconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            Look := Ctx.Character.GetViewRotation().GetLocalForward()
            Flat := FlatDirection(Look)
            Ctx.Character.SetLinearVelocity(Flat * RideSpeed + vector3{Z := Look.Z * RideSpeed + 0.5})
            if (Elapsed >= NextRing):
                K.Ring(CloudCore, Ctx.Character.GetTransform().Translation - vector3{Z := 90.0}, 60.0, 160.0, 0.4)
                set NextRing = Elapsed + 0.4
            Sleep(0.05)
        # A last platform so the ride does not end in a fall.
        if (Ctx.Character.IsActive[]):
            Catch(Ctx)
            Platform(Ctx, Ctx.Character.GetTransform().Translation - vector3{Z := 82.0})
        Print("[Cloudberry] Cloud ride ended")
