using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

SnareCore<public>:color = MakeColorFromSRGBValues(255, 138, 61)

# Snarepeach (Uncommon, traps): rings on the ground that snap shut.
#   Passive   A trap that catches someone also reveals them for 5 s (map indicator)
#   Move 1    Snare Trap: place a trap, up to 3 out
#   Move 2    Net Shot: a net that slows for 3 s
#   Move 3    Trap Burst: blow up all your traps
#   Ultimate  Trap Field: a field of 9 traps
#   Ascension Traps placed in the next 12 s are invisible
#   Downside  Traps are visible (a glowing ring)
snarepeach<public> := class(element_fruit):
    FruitId<override>:string = "snarepeach"
    DisplayName<override>:string = "Snarepeach"
    CooldownSeconds<override>:float = 4.0
    Rarity<override>:fruit_rarity = fruit_rarity.uncommon
    CoreColor<override>:color = SnareCore
    Tagline<override>:string = "Set traps that hold enemies in place"
    # Peach card: cream to soft peach, rust outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 249, 240)
        PanelBottom := MakeColorFromSRGBValues(255, 214, 176)
        Stroke := MakeColorFromSRGBValues(110, 44, 14)
        Shadow := MakeColorFromSRGBValues(240, 160, 110)
        RingStart := MakeColorFromSRGBValues(255, 230, 200)
    MoveNames<override>:[]string = array{"Snare Trap", "Net Shot", "Trap Burst", "Trap Field"}
    MoveCooldowns<override>:[]float = array{4.0, 8.0, 10.0, 40.0}
    AscensionSeconds<override>:float = 12.0

    MaxTraps:int = 3
    TrapHold:float = 1.5
    TrapSeconds:float = 60.0

    var TrapsOut:[agent]int = map{}
    # Trap Burst sets this; every trap placed before it explodes.
    var BurstAt:[agent]float = map{}
    var BurstChain:[agent]logic = map{}

    # --- Traps --------------------------------------------------------------------------

    # One trap. Counted traps are the ones from Snare Trap (3 at most).
    Trap(Ctx:move_context, Spot:vector3, Radius:float, Counted:logic)<suspends>:void =
        Placed := GetSimulationElapsedTime()
        var Found:?fx_piece = false
        if (not IsAscended(Ctx.Agent)?):
            set Found = Ctx.Kit.PlaceOrb(SnareCore, 0.25, Spot + vector3{Z := 5.0})
            Ctx.Kit.Ring(SnareCore, Spot, Radius, Radius * 0.6, 0.4)
        var Index:int = 0
        loop:
            Now := GetSimulationElapsedTime()
            if (Now - Placed >= TrapSeconds):
                break
            if (Burst := BurstAt[Ctx.Agent], Burst > Placed):
                Chain := BurstChain[Ctx.Agent] or false
                if (Chain?):
                    Sleep(Index * 0.15)
                Explode(Ctx, Spot)
                break
            Near := Ctx.Kit.EnemiesInSphere(Ctx.Agent, Spot + vector3{Z := 77.0}, Radius)
            if (Victim := Near[0]):
                Ctx.Kit.Ring(SnareCore, Spot, Radius * 1.5, 30.0, 0.25)
                HitEnemy(Ctx, Victim, 10.0)
                Ctx.Kit.Freeze(Victim, TrapHold)
                Ctx.Kit.Track(Ctx.Kit.Marks, Victim, 5.0)
                break
            set Index += 1
            Sleep(0.1)
        if (Orb := Found?):
            Orb.Remove()
        if (Counted?):
            Out := TrapsOut[Ctx.Agent] or 1
            if (set TrapsOut[Ctx.Agent] = Max(0, Out - 1)) {}

    Explode(Ctx:move_context, Spot:vector3):void =
        Ctx.Kit.Ring(SnareCore, Spot, 50.0, 300.0, 0.3)
        Ctx.Kit.FireAt(Spot)
        LaunchAround(Ctx, Spot + vector3{Z := 77.0}, 300.0 * Ctx.Power, 30.0, 6.0, array{})

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return SnareTrap(Ctx)
        if (Slot = MoveSlot2):
            return NetShot(Ctx)
        if (Slot = MoveSlot3):
            return TrapBurst(Ctx)
        TrapField(Ctx)

    # Move 1, Snare Trap: holds the first enemy who steps in for 1.5 s. Lasts 60 s.
    #   A Plant         at your feet
    #   B Toss          6 m in front of you
    #   C Wide Snare    big version: a wider ring (2.5 m)
    SnareTrap(Ctx:move_context)<suspends>:logic =
        Out := TrapsOut[Ctx.Agent] or 0
        if (Out >= MaxTraps):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "3 traps out", "Use Trap Burst or wait for one to snap", false)
            return false
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Spot := if (Variant = 1) then Ctx.Feet + Ctx.Forward * 600.0 else Ctx.Feet
        Radius := if (Variant = 2) then 250.0 else 150.0
        if (set TrapsOut[Ctx.Agent] = Out + 1) {}
        spawn{ Trap(Ctx, Spot, Radius, true) }
        Print("[Snarepeach] Snare Trap version {Variant}, {Out + 1} out")
        true

    # Move 2, Net Shot: a net flies along your aim (20 m); the first enemy hit is slowed
    # (Chill movement modulator, set it to 3 s for this fruit).
    #   A Net           one net
    #   B Spread        big version: three nets in a fan
    #   C Drop Net      in the air: the net falls on the spot you aim at, 3 m wide
    NetShot(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, -1, 1)
        K := Ctx.Kit
        var Caught:int = 0
        if (Variant = 2):
            Land := AimPoint(Ctx, 2000.0)
            K.FlyOrb(SnareCore, 0.6, Ctx.Origin, Land, 0.35, 100.0)
            K.Ring(SnareCore, Land, 300.0, 100.0, 0.3)
            Targets := K.EnemiesInSphere(Ctx.Agent, Land + vector3{Z := 77.0}, 300.0)
            for (Target : Targets):
                HitEnemy(Ctx, Target, 10.0)
                K.Chill(Target)
            set Caught = Targets.Length
        else:
            Angles := if (Variant = 1) then array{-10.0, 0.0, 10.0} else array{0.0}
            for (Angle : Angles):
                Dir := RotateYaw(Ctx.Aim, Angle)
                From := Ctx.Origin + Dir * 60.0
                To := From + Dir * 2000.0
                spawn{ K.FlyOrb(SnareCore, 0.4, From, To, 0.35, 0.0) }
                Found := FirstAlong(Ctx, From, To, 120.0)
                if (Target := Found?):
                    HitEnemy(Ctx, Target, 10.0)
                    K.Chill(Target)
                    set Caught += 1
        Print("[Snarepeach] Net Shot version {Variant} caught {Caught}")
        true

    # Move 3, Trap Burst: every trap you have out explodes (3 m, 30 damage).
    #   A Detonate      all at once
    #   B Chain         one after another
    #   C Big Bang      big version: all at once, and you also blast the area around you
    TrapBurst(Ctx:move_context)<suspends>:logic =
        Out := TrapsOut[Ctx.Agent] or 0
        if (Out = 0):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "No traps out", "Place a Snare Trap first", false)
            return false
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Chain := if (Variant = 1) then true else false
        if (set BurstChain[Ctx.Agent] = Chain, set BurstAt[Ctx.Agent] = GetSimulationElapsedTime()) {}
        if (Variant = 2):
            Explode(Ctx, Ctx.Feet)
        Print("[Snarepeach] Trap Burst version {Variant}")
        true

    # Ultimate, Trap Field: 9 traps in a 3 x 3 grid, 3 m apart. They do not count
    # towards the 3-trap limit.
    #   A Field         around you
    #   B Far Field     where you aim
    #   C Ring Field    big version: 10 traps in a ring around you
    TrapField(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Center := if (Variant = 1) then AimPoint(Ctx, 1500.0) else Ctx.Feet
        Right := RotateYaw(Ctx.Forward, 90.0)
        var Spots:[]vector3 = array{}
        if (Variant = 2):
            set Spots = for (Index := 0..9):
                Center + RotateYaw(Ctx.Forward, Index * 36.0) * 600.0
        else:
            for (Row := -1..1, Column := -1..1):
                set Spots = Spots + array{Center + Ctx.Forward * (Row * 300.0) + Right * (Column * 300.0)}
        for (Spot : Spots):
            spawn{ Trap(Ctx, Spot, 150.0, false) }
        Print("[Snarepeach] Trap Field version {Variant}, {Spots.Length} traps")
        true

    # Ascension: traps placed now have no glowing ring (Trap checks IsAscended).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Your traps are invisible")
        Sleep(AscensionSeconds)
        Print("[Snarepeach] Ascension ended")
