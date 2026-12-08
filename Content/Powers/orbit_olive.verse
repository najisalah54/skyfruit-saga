using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

OrbitCore<public>:color = MakeColorFromSRGBValues(196, 214, 90)
OrbitStar<public>:color = MakeColorFromSRGBValues(255, 246, 200)

# Orbit Olive (Legendary, orbs): star orbs circle you and hit whatever comes close.
#   Passive   One small orb always circles you while the fruit is equipped (looks only)
#   Move 1    Orbit: 3 star orbs circle you for 6 s and hit enemies within 3.5 m
#   Move 2    Orb Toss: throw an orb a short way
#   Move 3    Gravity Well: pull enemies into your orbit
#   Ultimate  Supernova: the orbs burst
#   Ascension 8 orbs fire outward
#   Downside  Short range: nothing reaches further than 12 m
orbit_olive<public> := class(element_fruit):
    FruitId<override>:string = "orbit_olive"
    DisplayName<override>:string = "Orbit Olive"
    CooldownSeconds<override>:float = 9.0
    Rarity<override>:fruit_rarity = fruit_rarity.legendary
    CoreColor<override>:color = OrbitCore
    Tagline<override>:string = "Stay close. The stars do the rest"
    # Night-olive card: pale olive to green-gold, deep night-blue outline, star ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(250, 252, 236)
        PanelBottom := MakeColorFromSRGBValues(222, 232, 160)
        Stroke := MakeColorFromSRGBValues(20, 28, 70)
        Shadow := MakeColorFromSRGBValues(170, 180, 120)
        RingStart := OrbitStar
        RingFill := option{MakeColorFromSRGBValues(120, 140, 30)}
    MoveNames<override>:[]string = array{"Orbit", "Orb Toss", "Gravity Well", "Supernova"}
    MoveCooldowns<override>:[]float = array{9.0, 5.0, 10.0, 45.0}
    AscensionSeconds<override>:float = 1.0

    OrbitRadius:float = 350.0
    OrbitSeconds:float = 6.0

    var Watching:[agent]logic = map{}
    var OrbitUntil:[agent]float = map{}

    OnEquipped<override>(Agent:agent):void =
        if (Watching[Agent]?):
            return
        if (set Watching[Agent] = true) {}
        spawn{ PassiveOrb(Agent) }

    OnUnequipped<override>(Agent:agent):void =
        if (set Watching[Agent] = false) {}
        if (set OrbitUntil[Agent] = 0.0) {}

    PassiveOrb(Agent:agent)<suspends>:void =
        # The kit arrives with the first move, so wait for it.
        var Piece:?fx_piece = false
        var Angle:float = 0.0
        loop:
            if (not Watching[Agent]?):
                break
            if (not Piece?, K := Kit?):
                set Piece = K.PlaceOrb(OrbitStar, 0.15, vector3{})
            if (Orb := Piece?, Character := Agent.GetFortCharacter[], Character.IsActive[]):
                set Angle += 9.0
                Offset := RotateYaw(vector3{X := 110.0}, Angle)
                Orb.SetPose(fx_pose{Position := Character.GetTransform().Translation + Offset + vector3{Z := 40.0}, Scale := Uniform(0.15), Fade := 1.0})
            Sleep(0.05)
        if (Orb := Piece?):
            Orb.Remove()

    # Count orbs circle the caster for Seconds and hit enemies inside the circle
    # twice a second.
    OrbitLife(Ctx:move_context, Count:int, Radius:float, Seconds:float, TickDamage:float)<suspends>:void =
        K := Ctx.Kit
        Until := GetSimulationElapsedTime() + Seconds
        if (set OrbitUntil[Ctx.Agent] = Until) {}
        var Pieces:[]fx_piece = array{}
        for (Index := 1..Count):
            Made := K.PlaceOrb(OrbitStar, 0.35, Ctx.Origin)
            if (Piece := Made?):
                set Pieces += array{Piece}
        var Angle:float = 0.0
        var Tick:int = 0
        loop:
            Current := OrbitUntil[Ctx.Agent] or 0.0
            # A newer orbit, a Supernova or a fruit swap ends this one.
            if (Current <> Until or GetSimulationElapsedTime() >= Until):
                break
            if (not Ctx.Character.IsActive[]):
                break
            Center := Ctx.Character.GetTransform().Translation
            set Angle += 14.0
            for (Index -> Piece : Pieces):
                Offset := RotateYaw(vector3{X := Radius}, Angle + Index * (360.0 / (Count * 1.0)))
                Piece.SetPose(fx_pose{Position := Center + Offset, Scale := Uniform(0.35), Fade := 1.0})
            if (Mod[Tick, 10] = 0):
                HitInSphere(Ctx, Center, Radius + 60.0, TickDamage, array{})
            set Tick += 1
            Sleep(0.05)
        for (Piece : Pieces):
            Piece.Remove()

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return Orbit(Ctx)
        if (Slot = MoveSlot2):
            return OrbToss(Ctx)
        if (Slot = MoveSlot3):
            return GravityWell(Ctx)
        Supernova(Ctx)

    # Move 1, Orbit: 3 orbs for 6 s, 8 damage twice a second to enemies within 3.5 m.
    #   A Orbit         3 orbs
    #   B Wide Orbit    5 m circle, 6 damage (big version)
    #   C Tight Orbit   low health: 2.5 m circle, 12 damage
    Orbit(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        BaseRadius := if (Variant = 1) then 500.0 else if (Variant = 2) then 250.0 else OrbitRadius
        TickDamage := if (Variant = 1) then 6.0 else if (Variant = 2) then 12.0 else 8.0
        spawn{ OrbitLife(Ctx, 3, BaseRadius * Ctx.Power, OrbitSeconds, TickDamage) }
        Print("[Orbit Olive] Orbit version {Variant}")
        true

    # Move 2, Orb Toss: an orb flies 12 m and bursts: 30 damage in 2.5 m.
    #   A Toss          one orb
    #   B Boomerang     it comes back and hits again on the way (fast)
    #   C Lob           in the air: lobbed down, 4 m burst
    OrbToss(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        From := Ctx.Origin
        To := if (Variant = 2) then Ctx.Feet + Ctx.Forward * 600.0 else Ctx.Origin + Ctx.Aim * (1200.0 * Ctx.Power)
        Arc := if (Variant = 2) then 0.0 else 80.0
        K.FlyOrb(OrbitStar, 0.4, From, To, 0.3, Arc)
        Burst := if (Variant = 2) then 400.0 else 250.0
        K.Ring(OrbitStar, To - vector3{Z := 40.0}, 30.0, Burst, 0.25)
        var Hit:[]agent = HitInSphere(Ctx, To, Burst, 30.0, array{})
        if (Variant = 1):
            Back := Ctx.Character.GetTransform().Translation
            K.FlyOrb(OrbitStar, 0.4, To, Back, 0.3, 0.0)
            set Hit = HitAlong(Ctx, To, Back, 150.0, 15.0, array{})
        Print("[Orbit Olive] Orb Toss version {Variant}, {Hit.Length} hits")
        true

    # Move 3, Gravity Well: enemies within 9 m are pulled to the edge of your orbit, 10 damage.
    #   A Well          one pull
    #   B Spin Cycle    pulled and thrown sideways around you
    #   C Collapse      big version: 12 m and a 0.6 s hold
    GravityWell(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        BaseReach := if (Variant = 2) then 1200.0 else 900.0
        Reach := BaseReach * Ctx.Power
        K.Ring(OrbitCore, Ctx.Feet, Reach, 100.0, 0.35)
        Targets := K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, Reach)
        for (Target : Targets):
            There := Target.GetTransform().Translation
            Inward := FlatDirection(Ctx.Origin - There)
            PullSpeed := Clamp(Distance(There, Ctx.Origin) / 45.0, 6.0, 26.0)
            var Push:vector3 = Inward * PullSpeed
            if (Variant = 1):
                set Push = Push + RotateYaw(Inward, 90.0) * 10.0
            HitEnemy(Ctx, Target, 10.0)
            K.Launch(Target, Push, 4.0)
        if (Variant = 2):
            Sleep(0.4)
            for (Target : Targets, Target.IsActive[]):
                K.Freeze(Target, 0.6)
        Print("[Orbit Olive] Gravity Well version {Variant} pulled {Targets.Length}")
        true

    # Ultimate, Supernova: a 7 m burst, 60 damage, enemies thrown. Ends a running Orbit
    # and is stronger for it (+20 damage).
    #   A Nova          one burst
    #   B Twin Nova     a second burst of 25 after 0.5 s
    #   C Implosion     big version: enemies are pulled in first
    Supernova(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Running := OrbitUntil[Ctx.Agent] or 0.0
        Bonus := if (GetSimulationElapsedTime() < Running) then 20.0 else 0.0
        if (set OrbitUntil[Ctx.Agent] = 0.0) {}
        Radius := 700.0 * Ctx.Power
        if (Variant = 2):
            K.Ring(OrbitCore, Ctx.Feet, Radius * 1.4, 80.0, 0.4)
            Pulled := K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, Radius * 1.4)
            for (Target : Pulled):
                K.Launch(Target, FlatDirection(Ctx.Origin - Target.GetTransform().Translation) * 14.0, 3.0)
            Sleep(0.45)
        Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
        K.Ring(OrbitStar, Feet, 50.0, Radius, 0.4)
        var Hit:[]agent = LaunchAround(Ctx, Feet, Radius, 60.0 + Bonus, 12.0, array{})
        if (Variant = 1):
            Sleep(0.5)
            K.Ring(OrbitStar, Feet, 50.0, Radius * 0.7, 0.3)
            Second := LaunchAround(Ctx, Feet, Radius * 0.7, 25.0, 8.0, array{})
            set Hit = Hit + Second
        Print("[Orbit Olive] Supernova version {Variant}, {Hit.Length} hits")
        true

    # Ascension: 8 orbs fire outward 12 m in all directions, 40 damage each on their line.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Orbs away")
        K := Ctx.Kit
        K.Ring(OrbitStar, Ctx.Feet, 50.0, 300.0, 0.3)
        var Hit:[]agent = array{}
        for (Index := 0..7):
            Dir := RotateYaw(Ctx.Forward, Index * 45.0)
            To := Ctx.Origin + Dir * 1200.0
            spawn{ K.FlyOrb(OrbitStar, 0.45, Ctx.Origin, To, 0.35, 0.0) }
            set Hit = HitAlong(Ctx, Ctx.Origin, To, 150.0, 40.0, Hit)
        Sleep(AscensionSeconds)
        Print("[Orbit Olive] Orbs away, {Hit.Length} hits")
