using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

HuntCore<public>:color = MakeColorFromSRGBValues(255, 106, 61)

# Huntmelon (Rare, hunter): mark enemies through walls and strike them from behind.
#   Passive   Hunter's Eye: hits on enemies you marked deal 15% more damage
#             (replaces "see enemy health bars", which Verse cannot show)
#   Move 1    Mark: an enemy is visible through walls for 8 s
#   Move 2    Pounce: leap at a marked enemy
#   Move 3    Scout Ping: reveal an area for your team
#   Ultimate  Predator: blink behind 3 marked enemies and strike each
#   Ascension All enemies within 60 m marked for 10 s
#   Downside  You are visible (on the map and HUD) while you have marks out
huntmelon<public> := class(element_fruit):
    FruitId<override>:string = "huntmelon"
    DisplayName<override>:string = "Huntmelon"
    CooldownSeconds<override>:float = 6.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = HuntCore
    Tagline<override>:string = "Mark your prey, see it through walls"
    # Hunter card: cream to peach, dark green rind outline, crimson-orange ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 247, 236)
        PanelBottom := MakeColorFromSRGBValues(255, 212, 190)
        Stroke := MakeColorFromSRGBValues(34, 70, 44)
        Shadow := MakeColorFromSRGBValues(230, 150, 120)
        RingStart := MakeColorFromSRGBValues(255, 220, 160)
    MoveNames<override>:[]string = array{"Mark", "Pounce", "Scout Ping", "Predator"}
    MoveCooldowns<override>:[]float = array{6.0, 10.0, 14.0, 40.0}

    MarkSeconds:float = 8.0
    MarkedBonus:float = 1.15

    # Per hunter: marked target -> time the mark ends.
    var MarkedUntil:[agent][agent]float = map{}
    var ShownUntil:[agent]float = map{}

    # Hunter's Eye.
    TargetBonus<override>(Ctx:move_context, Target:fort_character)<transacts>:float =
        if (TargetAgent := Target.GetAgent[], Until := MarkedUntil[Ctx.Agent][TargetAgent], GetSimulationElapsedTime() < Until) then MarkedBonus else 1.0

    # --- Marks --------------------------------------------------------------------------

    # Marks Target for Seconds: a map indicator follows it, visible through walls.
    # The hunter is shown too for as long as a mark is out (the downside).
    MarkTarget(Ctx:move_context, Target:fort_character, Seconds:float):void =
        if (TargetAgent := Target.GetAgent[]):
            K := Ctx.Kit
            Now := GetSimulationElapsedTime()
            K.Track(K.Marks, Target, Seconds)
            K.Ring(HuntCore, Target.GetTransform().Translation - vector3{Z := 77.0}, 200.0, 40.0, 0.3)
            Inner := MarkedUntil[Ctx.Agent] or map{}
            if (set MarkedUntil[Ctx.Agent] = ConcatenateMaps(Inner, map{TargetAgent => Now + Seconds})) {}
            Shown := ShownUntil[Ctx.Agent] or 0.0
            if (Now >= Shown):
                K.Track(K.SelfMarks, Ctx.Character, Seconds)
                if (set ShownUntil[Ctx.Agent] = Now + Seconds) {}

    # Marked enemies that are still active, soonest-ending mark first is not kept:
    # the order is the order they were marked in.
    MarkedTargets(Agent:agent):[]fort_character =
        Now := GetSimulationElapsedTime()
        Marks := MarkedUntil[Agent] or map{}
        for (TargetAgent -> Until : Marks, Now < Until, Target := TargetAgent.GetFortCharacter[], Target.IsActive[]):
            Target

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return Mark(Ctx)
        if (Slot = MoveSlot2):
            return Pounce(Ctx)
        if (Slot = MoveSlot3):
            return ScoutPing(Ctx)
        Predator(Ctx)

    # Move 1, Mark. Fails (no cooldown) when nobody is in sight.
    #   A Crosshair     the nearest enemy in a narrow 20° cone, up to 50 m
    #   B Double Mark   the two nearest in a 30° cone, up to 40 m (low health)
    #   C Overwatch     in the air: a wider 35° cone, up to 60 m
    Mark(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        Reach := if (Variant = 0) then 5000.0 else if (Variant = 1) then 4000.0 else 6000.0
        HalfAngle := if (Variant = 0) then 10.0 else if (Variant = 1) then 15.0 else 17.5
        Most := if (Variant = 1) then 2 else 1
        Targets := NearestEnemies(Ctx, Reach * Ctx.Power, HalfAngle, Most)
        if (Targets.Length = 0):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "No target", "Aim at an enemy to mark it", false)
            return false
        for (Target : Targets):
            spawn{ Ctx.Kit.FlyBeam(HuntCore, Ctx.Origin + Ctx.Forward * 60.0, Target.GetTransform().Translation, 0.15, 120.0, 0.03) }
            HitEnemy(Ctx, Target, 5.0)
            MarkTarget(Ctx, Target, MarkSeconds)
        Print("[Huntmelon] Mark version {Variant} marked {Targets.Length}")
        true

    # Move 2, Pounce: leaps at the first marked enemy within 30 m, else at the nearest
    # enemy in front within 20 m, else 12 m forward.
    #   A Arc           a high arc
    #   B Lunge         low and fast (low health)
    #   C Drop          in the air: straight down onto the target
    Pounce(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        var Goal:vector3 = Ctx.Feet + Ctx.Forward * 1200.0
        var Prey:?fort_character = false
        Marked := MarkedTargets(Ctx.Agent)
        for (Target : Marked, not Prey?, Distance(Target.GetTransform().Translation, Ctx.Origin) <= 3000.0):
            set Prey = option{Target}
        if (not Prey?):
            set Prey = NearestInFront(Ctx, 2000.0, 30.0)
        if (Target := Prey?):
            set Goal = Target.GetTransform().Translation - vector3{Z := 77.0}
        Flight := if (Variant = 1) then 0.4 else 0.6
        Gap := vector3{X := Goal.X - Ctx.Feet.X, Y := Goal.Y - Ctx.Feet.Y, Z := 0.0}
        # cm over seconds, to metres per second.
        Push := Gap / (Flight * 100.0)
        Up := if (Variant = 0) then 9.0 else if (Variant = 1) then 3.0 else -15.0
        K.Launch(Ctx.Character, Push, Up)
        Sleep(Flight)
        Landing := Ctx.Character.GetTransform().Translation
        K.Ring(HuntCore, Landing - vector3{Z := 77.0}, 50.0, 300.0, 0.3)
        Hit := HitInSphere(Ctx, Landing, 250.0, 30.0, array{})
        Print("[Huntmelon] Pounce version {Variant} hit {Hit.Length}")
        true

    # Move 3, Scout Ping: every enemy in the area is marked for 5 s.
    #   A Ring          25 m around you
    #   B Far Ping      15 m around the spot you aim at, up to 30 m away
    #   C Double Pulse  big version: 25 m around you, twice
    ScoutPing(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Center := if (Variant = 1) then AimPoint(Ctx, 3000.0) else Ctx.Feet
        BaseRadius := if (Variant = 1) then 1500.0 else 2500.0
        Radius := BaseRadius * Ctx.Power
        Pulses := if (Variant = 2) then 2 else 1
        var Found:int = 0
        for (Pulse := 1..Pulses):
            K.Ring(HuntCore, Center, 100.0, Radius, 0.6)
            Targets := K.EnemiesInSphere(Ctx.Agent, Center, Radius)
            for (Target : Targets):
                MarkTarget(Ctx, Target, 5.0)
            set Found += Targets.Length
            Sleep(0.7)
        Print("[Huntmelon] Scout Ping version {Variant} revealed {Found}")
        true

    # Ultimate, Predator: blink behind up to 3 enemies (marked ones first, then the
    # nearest in front within 30 m) and strike each.
    #   A Hunt          marked enemies in the order you marked them
    #   B Closest       nearest enemies first
    #   C Final Strike  big version: the last strike also launches everyone around
    Predator(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Nearby := NearestEnemies(Ctx, 3000.0 * Ctx.Power, 60.0, 3)
        var Prey:[]fort_character = if (Variant = 1) then Nearby else MarkedTargets(Ctx.Agent)
        for (Target : Nearby, Prey.Length < 3, TargetAgent := Target.GetAgent[], ContainsAgent(Prey, TargetAgent) = false):
            set Prey = Prey + array{Target}
        if (Prey.Length = 0):
            K.PowerManager.Refuse(Ctx.Agent, "No prey", "Mark an enemy or get closer", false)
            return false
        var Count:int = 0
        for (Target : Prey, Count < 3):
            if (Target.IsActive[]):
                Spot := Target.GetTransform().Translation
                Behind := Spot - FlatDirection(Target.GetViewRotation().GetLocalForward()) * 150.0
                K.Ring(HuntCore, Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}, 150.0, 30.0, 0.2)
                if (Ctx.Character.TeleportTo[Behind, FacingYaw(Spot - Behind)]) {}
                HitEnemy(Ctx, Target, 35.0)
                set Count += 1
                Sleep(0.35)
        if (Variant = 2):
            Here := Ctx.Character.GetTransform().Translation
            K.Ring(Starwhite, Here - vector3{Z := 77.0}, 50.0, 500.0, 0.4)
            LaunchAround(Ctx, Here, 500.0, 15.0, 12.0, array{})
        Print("[Huntmelon] Predator version {Variant} struck {Count}")
        true

    # Ascension: every enemy within 60 m is marked for 10 s.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Every enemy nearby is marked")
        Targets := Ctx.Kit.EnemiesInSphere(Ctx.Agent, Ctx.Origin, 6000.0)
        for (Target : Targets):
            MarkTarget(Ctx, Target, AscensionSeconds)
        Ctx.Kit.Ring(HuntCore, Ctx.Feet, 100.0, 3000.0, 1.0)
        Print("[Huntmelon] Ascension marked {Targets.Length}")

# True when one of the characters in List belongs to Wanted.
ContainsAgent(List:[]fort_character, Wanted:agent)<transacts>:logic =
    var Found:logic = false
    for (Item : List, ItemAgent := Item.GetAgent[], ItemAgent = Wanted):
        set Found = true
    Found
