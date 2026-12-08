using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Random }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

FrostCore<public>:color = MakeColorFromSRGBValues(150, 220, 255)
FrostDeep<public>:color = MakeColorFromSRGBValues(60, 130, 200)

# Frostkiwi (Rare, ice): shards, ice paths and freezing crystals.
#   Passive   Chill: hits slow by 10%, 3 hits within 3 s freeze for 1 s
#   Move 1    Frost Shards: a fan of ice shards
#   Move 2    Ice Slide: create an ice path and skate along it at high speed
#   Move 3    Glacier Spear: a huge ice spear that pins an enemy for 1.5 s
#   Ultimate  Frozen Garden: ice crystals bloom across 12 m and freeze enemies for 2 s
#   Ascension Frost Form: icy trail, double shards for 10 s
#   Downside  Ice paths are slippery for you too: Ice Slide carries you along the path
#             whatever you press
frostkiwi<public> := class(element_fruit):
    FruitId<override>:string = "frostkiwi"
    DisplayName<override>:string = "Frostkiwi"
    CooldownSeconds<override>:float = 5.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = FrostCore
    Tagline<override>:string = "Ice shards, ice paths and freezing crystals"
    # Frosted card: white to pale ice blue, deep blue outline. The core colour is too
    # pale to read on the panel, so the ring is a solid deep blue.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(248, 253, 255)
        PanelBottom := MakeColorFromSRGBValues(196, 232, 250)
        Stroke := MakeColorFromSRGBValues(28, 62, 110)
        Shadow := MakeColorFromSRGBValues(130, 186, 230)
        RingStart := MakeColorFromSRGBValues(220, 245, 255)
        RingFill := option{FrostDeep}
    MoveNames<override>:[]string = array{"Frost Shards", "Ice Slide", "Glacier Spear", "Frozen Garden"}
    MoveCooldowns<override>:[]float = array{5.0, 10.0, 9.0, 45.0}

    ChillWindow:float = 3.0
    ChillHitsToFreeze:int = 3
    ChillFreezeSeconds:float = 1.0
    # Ice Slide speed in metres per second.
    SkateSpeed:float = 14.0

    var ChillStacks:[agent]int = map{}
    var LastChill:[agent]float = map{}

    # --- Passive ------------------------------------------------------------------------

    # Every hit slows (Chill movement modulator). The 3rd hit within 3 s freezes.
    OnHitLanded<override>(Ctx:move_context, Target:fort_character):void =
        if (TargetAgent := Target.GetAgent[]):
            Ctx.Kit.Chill(Target)
            Now := GetSimulationElapsedTime()
            InWindow := if (Last := LastChill[TargetAgent], Now - Last <= ChillWindow) then true else false
            Old := ChillStacks[TargetAgent] or 0
            Stacks := if (InWindow?) then Old + 1 else 1
            if (Stacks >= ChillHitsToFreeze):
                if (set ChillStacks[TargetAgent] = 0, set LastChill[TargetAgent] = Now) {}
                Ctx.Kit.Freeze(Target, ChillFreezeSeconds)
                Print("[Frostkiwi] Chill froze a target")
            else:
                if (set ChillStacks[TargetAgent] = Stacks, set LastChill[TargetAgent] = Now) {}

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return FrostShards(Ctx)
        if (Slot = MoveSlot2):
            return IceSlide(Ctx)
        if (Slot = MoveSlot3):
            return GlacierSpear(Ctx)
        FrozenGarden(Ctx)

    # The enemy closest to From that is within Radius of the segment From-To.
    FirstAlong(Ctx:move_context, From:vector3, To:vector3, Radius:float):?fort_character =
        Targets := Ctx.Kit.EnemiesNearSegment(Ctx.Agent, From, To, Radius)
        var Best:?fort_character = false
        var BestGap:float = Distance(From, To) + 1.0
        for (Target : Targets):
            Gap := Distance(Target.GetTransform().Translation, From)
            if (Gap < BestGap):
                set BestGap = Gap
                set Best = option{Target}
        Best

    # Move 1, Frost Shards. Each shard hits the first enemy in its path. Frost Form
    # doubles the shards.
    #   A Fan           5 shards spread over 50°
    #   B Lance Burst   3 tight shards that hit harder (low health)
    #   C Hail          in the air: 6 shards rain down around where you aim
    FrostShards(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, 0)
        K := Ctx.Kit
        Double := IsAscended(Ctx.Agent)
        if (Variant = 2):
            Land := AimPoint(Ctx, 2000.0 * Ctx.Power)
            ShardCount := if (Double?) then 12 else 6
            for (Index := 0..(ShardCount - 1)):
                Spot := Land + RotateYaw(Ctx.Forward, Index * (360.0 / (ShardCount * 1.0))) * 250.0
                spawn{ K.FlyBeam(FrostCore, Spot + vector3{Z := 800.0}, Spot, 0.3, 80.0, 0.06) }
            Sleep(0.3)
            K.IceAt(Land)
            Hit := HitInSphere(Ctx, Land, 350.0 * Ctx.Power, 14.0, array{})
            Print("[Frostkiwi] Frost Shards C Hail hit {Hit.Length}")
            return true
        Base := if (Variant = 0) then array{-24.0, -12.0, 0.0, 12.0, 24.0} else array{-4.0, 0.0, 4.0}
        var Angles:[]float = Base
        if (Double?):
            for (Angle : Base):
                set Angles = Angles + array{Angle + 6.0}
        BaseDamage := if (Variant = 1) then 16.0 else 12.0
        Reach := 1800.0 * Ctx.Power
        var Hits:int = 0
        for (Angle : Angles):
            Dir := RotateYaw(Ctx.Aim, Angle)
            From := Ctx.Origin + Dir * 60.0 + vector3{Z := 40.0}
            To := From + Dir * Reach
            spawn{ K.FlyBeam(FrostCore, From, To, 0.3, 70.0, 0.05) }
            Found := FirstAlong(Ctx, From, To, 120.0)
            if (Target := Found?):
                HitEnemy(Ctx, Target, BaseDamage)
                set Hits += 1
        Print("[Frostkiwi] Frost Shards version {Variant}, {Angles.Length} shards, {Hits} hits")
        true

    # Move 2, Ice Slide: ice slabs form a path and you skate along it. Enemies you
    # skate into are hit once and chilled.
    #   A Straight Run  a straight 20 m path
    #   B Curve         the path bends left or right
    #   C Ramp          big version: the end of the path rises and throws you up
    IceSlide(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Segments := 10
        StepLength := 2000.0 * Ctx.Power / (Segments * 1.0)
        Turn := if (Variant = 1, GetRandomInt(0, 1) = 0) then 4.5 else if (Variant = 1) then -4.5 else 0.0
        var Heading:vector3 = Ctx.Forward
        var Point:vector3 = Ctx.Feet
        var Path:[]vector3 = array{}
        for (Index := 1..Segments):
            set Heading = RotateYaw(Heading, Turn)
            Rise := if (Variant = 2, Index > Segments - 3) then 60.0 else 0.0
            set Point = Point + Heading * StepLength + vector3{Z := Rise}
            set Path = Path + array{Point}
            K.RaiseProp(K.IceSlabs, Point, FacingYaw(Heading), 30.0, 0.1, 5.0)
            if (Mod[Index, 3] = 0):
                K.IceAt(Point)
        K.SlideModulator.Activate(Ctx.Agent)
        spawn{ Skate(Ctx, Path, Variant) }
        Print("[Frostkiwi] Ice Slide version {Variant}")
        true

    Skate(Ctx:move_context, Path:[]vector3, Variant:int)<suspends>:void =
        K := Ctx.Kit
        var Bumped:[]agent = array{}
        for (Waypoint : Path):
            Begin := GetSimulationElapsedTime()
            loop:
                if (not Ctx.Character.IsActive[]):
                    break
                Here := Ctx.Character.GetTransform().Translation
                Feet := Here - vector3{Z := 77.0}
                Flat := vector3{X := Waypoint.X - Feet.X, Y := Waypoint.Y - Feet.Y, Z := 0.0}
                if (Sqrt(Flat.X * Flat.X + Flat.Y * Flat.Y) < 120.0):
                    break
                if (GetSimulationElapsedTime() - Begin > 0.4):
                    break
                Dir := UnitOr(Flat, Ctx.Forward)
                Fall := Ctx.Character.GetLinearVelocity().Z
                Climb := if (Waypoint.Z > Feet.Z + 20.0) then 4.0 else Fall
                Ctx.Character.SetLinearVelocity(Dir * SkateSpeed + vector3{Z := Climb})
                set Bumped = HitInSphere(Ctx, Here, 180.0, 15.0, Bumped)
                Sleep(0.05)
        if (Variant = 2, Ctx.Character.IsActive[]):
            K.Launch(Ctx.Character, Ctx.Forward * 6.0, 12.0)
            K.IceAt(Ctx.Character.GetTransform().Translation)

    # Move 3, Glacier Spear: pins one enemy for 1.5 s.
    #   A Javelin       thrown along your aim, up to 30 m, pins the first enemy hit
    #   B Spike Rise    big version: the spear bursts up from the ground under the
    #                   nearest enemy in front of you
    #   C Sky Lance     in the air: the spear drops from the sky onto where you aim
    GlacierSpear(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, -1, 1)
        K := Ctx.Kit
        if (Variant = 1):
            Found := NearestInFront(Ctx, 2000.0 * Ctx.Power, 30.0)
            var Spot:vector3 = Ctx.Feet + Ctx.Forward * 1000.0
            if (Target := Found?):
                set Spot = Target.GetTransform().Translation - vector3{Z := 77.0}
            K.FlyBeam(FrostCore, Spot - vector3{Z := 250.0}, Spot, 0.15, 300.0, 0.15)
            K.RaiseProp(K.Crystals, Spot, FacingYaw(Ctx.Forward), 250.0, 0.1, 1.5)
            K.IceAt(Spot)
            if (Target := Found?):
                Pin(Ctx, Target)
            Print("[Frostkiwi] Glacier Spear B Spike Rise")
        else if (Variant = 2):
            Land := AimPoint(Ctx, 2500.0 * Ctx.Power)
            K.FlyBeam(FrostCore, Land + vector3{Z := 1500.0}, Land, 0.3, 300.0, 0.15)
            K.IceAt(Land)
            K.Ring(FrostCore, Land, 50.0, 300.0, 0.3)
            Targets := K.EnemiesInSphere(Ctx.Agent, Land, 250.0)
            for (Target : Targets):
                Pin(Ctx, Target)
            Print("[Frostkiwi] Glacier Spear C Sky Lance pinned {Targets.Length}")
        else:
            From := Ctx.Origin + Ctx.Aim * 60.0 + vector3{Z := 40.0}
            Far := From + Ctx.Aim * (3000.0 * Ctx.Power)
            Found := FirstAlong(Ctx, From, Far, 130.0)
            var Stop:vector3 = Far
            if (Target := Found?):
                set Stop = Target.GetTransform().Translation
            Travel := Max(0.1, Distance(From, Stop) / 6000.0)
            K.FlyBeam(FrostCore, From, Stop, Travel, 300.0, 0.15)
            K.IceAt(Stop)
            if (Target := Found?):
                Pin(Ctx, Target)
            Print("[Frostkiwi] Glacier Spear A Javelin")
        true

    # Damage first: a character in stasis cannot be damaged.
    Pin(Ctx:move_context, Target:fort_character):void =
        HitEnemy(Ctx, Target, 40.0)
        Ctx.Kit.Freeze(Target, 1.5)

    # Ultimate, Frozen Garden: crystals bloom across 12 m, then every enemy in the
    # garden is hit and frozen for 2 s.
    #   A Bloom         rings of crystals grow out from you
    #   B Far Garden    the garden blooms where you aim, up to 15 m away
    #   C Spiral Bloom  big version: crystals spiral outward
    FrozenGarden(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Radius := 1200.0 * Ctx.Power
        Center := if (Variant = 1) then AimPoint(Ctx, 1500.0 * Ctx.Power) else Ctx.Feet
        if (Variant = 2):
            for (Index := 0..17):
                Dir := RotateYaw(Ctx.Forward, Index * 40.0)
                Spot := Center + Dir * (100.0 + Radius * (Index * 1.0) / 17.0)
                K.RaiseProp(K.Crystals, Spot, FacingYaw(Dir), 200.0, 0.2, 2.5)
                if (Mod[Index, 3] = 0):
                    K.IceAt(Spot)
                Sleep(0.04)
        else:
            for (Wave := 1..3):
                WaveRadius := Radius * (Wave * 1.0) / 3.0
                CrystalCount := 5 * Wave
                for (Index := 0..(CrystalCount - 1)):
                    Dir := RotateYaw(Ctx.Forward, Index * (360.0 / (CrystalCount * 1.0)))
                    K.RaiseProp(K.Crystals, Center + Dir * WaveRadius, FacingYaw(Dir), 200.0, 0.2, 2.5)
                K.Ring(FrostCore, Center, WaveRadius - 300.0, WaveRadius + 100.0, 0.4)
                K.IceAt(Center + Ctx.Forward * WaveRadius)
                Sleep(0.15)
        Targets := K.EnemiesInSphere(Ctx.Agent, Center, Radius)
        for (Target : Targets):
            HitEnemy(Ctx, Target, 30.0)
            K.Freeze(Target, 2.0)
        Print("[Frostkiwi] Frozen Garden version {Variant} froze {Targets.Length}")
        true

    # Ascension, Frost Form: 10 s of an icy trail that chills, and double shards
    # (FrostShards checks IsAscended).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        K := Ctx.Kit
        Notify(Ctx, "Frost Form: double shards")
        K.Ring(FrostCore, Ctx.Feet, 50.0, 500.0, 0.5)
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= AscensionSeconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
            if (Ctx.Character.IsOnGround[]):
                K.RaiseProp(K.IceSlabs, Feet, IdentityRotation(), 20.0, 0.1, 2.0)
            Targets := K.EnemiesInSphere(Ctx.Agent, Feet, 200.0)
            for (Target : Targets):
                K.Chill(Target)
            Sleep(0.3)
        Print("[Frostkiwi] Frost Form ended")
