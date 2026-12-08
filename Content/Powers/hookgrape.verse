using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

HookCore<public>:color = MakeColorFromSRGBValues(138, 92, 246)

# Hookgrape (Uncommon, hooks): pull enemies in, swing around.
#   Passive   A grappler item for movement (from the kit's Item Granter)
#   Move 1    Hook Pull: pull an enemy to you
#   Move 2    Swing: grapple to a point
#   Move 3    Chain Whip: hit everything in a line
#   Ultimate  Triple Hook: hook 3 enemies at once
#   Ascension Hooks also stun (1 s) for 10 s
#   Downside  Miss with Hook Pull and it is locked for 8 s
hookgrape<public> := class(element_fruit):
    FruitId<override>:string = "hookgrape"
    DisplayName<override>:string = "Hookgrape"
    CooldownSeconds<override>:float = 5.0
    Rarity<override>:fruit_rarity = fruit_rarity.uncommon
    CoreColor<override>:color = HookCore
    Tagline<override>:string = "Hook an enemy and pull them to you"
    # Vine card: lilac white to grape violet, deep purple outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(250, 246, 255)
        PanelBottom := MakeColorFromSRGBValues(214, 196, 252)
        Stroke := MakeColorFromSRGBValues(52, 24, 110)
        Shadow := MakeColorFromSRGBValues(170, 140, 230)
        RingStart := MakeColorFromSRGBValues(230, 220, 255)
    MoveNames<override>:[]string = array{"Hook Pull", "Swing", "Chain Whip", "Triple Hook"}
    MoveCooldowns<override>:[]float = array{5.0, 6.0, 8.0, 35.0}

    MissLock:float = 8.0
    HookReach:float = 2000.0

    var Granted:[agent]logic = map{}
    var HookLockedUntil:[agent]float = map{}

    # --- Passive and downside -------------------------------------------------------------

    # The Item Granter cannot take the grappler back, so it stays after a swap.
    OnEquipped<override>(Agent:agent):void =
        if (Granted[Agent]?):
            return
        if (K := Kit?):
            K.GrapplerGranter.GrantItem(Agent)
            if (set Granted[Agent] = true) {}

    CanUseMove<override>(Agent:agent, Slot:int):logic =
        Now := GetSimulationElapsedTime()
        if (Slot = MoveSlot1, Until := HookLockedUntil[Agent], Now < Until):
            Left := Ceil[Until - Now] or 1
            if (K := Kit?):
                K.PowerManager.Refuse(Agent, "Hook is tangled", "Ready in {Left} s", false)
            return false
        true

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        # The kit is handed over before Move 1, so the grappler arrives then at the latest.
        OnEquipped(Ctx.Agent)
        if (Slot = MoveSlot1):
            return HookPull(Ctx)
        if (Slot = MoveSlot2):
            return Swing(Ctx)
        if (Slot = MoveSlot3):
            return ChainWhip(Ctx)
        TripleHook(Ctx)

    # Pulls Target to Toward in about 0.4 s. During the Ascension it also stuns.
    Reel(Ctx:move_context, Target:fort_character, Toward:vector3, BaseDamage:float):void =
        Spot := Target.GetTransform().Translation
        Gap := vector3{X := Toward.X - Spot.X, Y := Toward.Y - Spot.Y, Z := 0.0}
        spawn{ Ctx.Kit.FlyBeam(HookCore, Ctx.Origin, Spot, 0.12, 150.0, 0.04) }
        HitEnemy(Ctx, Target, BaseDamage)
        Ctx.Kit.Launch(Target, Gap / 40.0, 5.0)
        if (IsAscended(Ctx.Agent)?):
            spawn{ StunLater(Ctx, Target) }

    StunLater(Ctx:move_context, Target:fort_character)<suspends>:void =
        Sleep(0.4)
        Ctx.Kit.Freeze(Target, 1.0)

    # Move 1, Hook Pull: the first enemy along your aim (20 m) is pulled to you. A miss
    # locks the hook for 8 s.
    #   A Reel In       pulled to your feet
    #   B Yank          pulled past you and slammed (low health)
    #   C Zip           in the air: you fly to them instead
    HookPull(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        From := Ctx.Origin + Ctx.Aim * 60.0
        To := From + Ctx.Aim * (HookReach * Ctx.Power)
        Found := FirstAlong(Ctx, From, To, 130.0)
        if (Target := Found?):
            if (Variant = 2):
                Spot := Target.GetTransform().Translation
                spawn{ Ctx.Kit.FlyBeam(HookCore, Ctx.Origin, Spot, 0.12, 150.0, 0.04) }
                Gap := Spot - Ctx.Origin
                Ctx.Kit.Launch(Ctx.Character, Gap / 40.0, 4.0)
                Sleep(0.4)
                HitEnemy(Ctx, Target, 20.0)
            else:
                Goal := if (Variant = 1) then Ctx.Origin - Ctx.Forward * 200.0 else Ctx.Origin + Ctx.Forward * 150.0
                Reel(Ctx, Target, Goal, if (Variant = 1) then 22.0 else 15.0)
            Print("[Hookgrape] Hook Pull version {Variant}")
            return true
        spawn{ Ctx.Kit.FlyBeam(HookCore, From, To, 0.25, 150.0, 0.04) }
        if (set HookLockedUntil[Ctx.Agent] = GetSimulationElapsedTime() + MissLock) {}
        Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "Missed!", "Hook Pull is locked for 8 s", false)
        # The press still counts, so the normal cooldown starts too.
        true

    # Move 2, Swing: grapple to the point you aim at (up to 25 m) and fly there.
    #   A Swing         a curved swing with height
    #   B Zipline       straight and fast (low health)
    #   C Rise          in the air: swing up and over
    Swing(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        Goal := AimPoint(Ctx, 2500.0 * Ctx.Power)
        spawn{ Ctx.Kit.FlyBeam(HookCore, Ctx.Origin, Goal, 0.15, 150.0, 0.04) }
        Gap := vector3{X := Goal.X - Ctx.Origin.X, Y := Goal.Y - Ctx.Origin.Y, Z := 0.0}
        Travel := if (Variant = 1) then 0.5 else 0.8
        Up := if (Variant = 0) then 10.0 else if (Variant = 1) then 4.0 else 16.0
        Ctx.Kit.Launch(Ctx.Character, Gap / (Travel * 100.0), Up)
        Print("[Hookgrape] Swing version {Variant}")
        true

    # Move 3, Chain Whip: everything in an 8 m line is hit.
    #   A Lash          a straight line
    #   B Sweep         a sweeping arc from left to right
    #   C Long Whip     big version: 12 m, and it knocks them back
    ChainWhip(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        BaseReach := if (Variant = 2) then 1200.0 else 800.0
        Reach := BaseReach * Ctx.Power
        var Hit:[]agent = array{}
        Angles := if (Variant = 1) then array{-40.0, -20.0, 0.0, 20.0, 40.0} else array{0.0}
        for (Angle : Angles):
            Dir := RotateYaw(Ctx.Forward, Angle)
            To := Ctx.Origin + Dir * Reach
            spawn{ K.FlyBeam(HookCore, Ctx.Origin, To, 0.15, 200.0, 0.05) }
            set Hit = HitAlong(Ctx, Ctx.Origin, To, 150.0, 20.0, Hit)
            if (Variant = 1):
                Sleep(0.05)
        if (Variant = 2):
            Targets := K.EnemiesNearSegment(Ctx.Agent, Ctx.Origin, Ctx.Origin + Ctx.Forward * Reach, 150.0)
            for (Target : Targets):
                K.Launch(Target, Ctx.Forward * 12.0, 4.0)
        Print("[Hookgrape] Chain Whip version {Variant} hit {Hit.Length}")
        true

    # Ultimate, Triple Hook: the 3 nearest enemies in front (20 m) are hooked at once.
    #   A Reel All      all pulled to you
    #   B Clash         pulled into each other at the middle
    #   C Bind          big version: pulled to you and stunned 1 s
    TripleHook(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Targets := NearestEnemies(Ctx, 2000.0 * Ctx.Power, 45.0, 3)
        if (Targets.Length = 0):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "No targets", "Face enemies within 20 m", false)
            return false
        var Middle:vector3 = vector3{}
        for (Target : Targets):
            set Middle = Middle + Target.GetTransform().Translation / (Targets.Length * 1.0)
        for (Target : Targets):
            Goal := if (Variant = 1) then Middle else Ctx.Origin + Ctx.Forward * 150.0
            Reel(Ctx, Target, Goal, 25.0)
            if (Variant = 2):
                spawn{ StunLater(Ctx, Target) }
        if (Variant = 1):
            Sleep(0.45)
            Ctx.Kit.Ring(HookCore, Middle - vector3{Z := 77.0}, 50.0, 300.0, 0.3)
            HitInSphere(Ctx, Middle, 300.0, 20.0, array{})
        Print("[Hookgrape] Triple Hook version {Variant} on {Targets.Length}")
        true

    # Ascension: hooks stun (Reel checks IsAscended).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Hooks also stun")
        Ctx.Kit.Ring(HookCore, Ctx.Feet, 50.0, 500.0, 0.5)
        Sleep(AscensionSeconds)
        Print("[Hookgrape] Ascension ended")
