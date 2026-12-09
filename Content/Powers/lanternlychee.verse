using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

LanternCore<public>:color = MakeColorFromSRGBValues(255, 120, 100)
LanternGlow<public>:color = MakeColorFromSRGBValues(255, 214, 120)

# Lanternlychee (Legendary, summoner): spirit lanterns that fight beside you.
#   Passive   Lanterns heal you 2 health a second while you stand within 4 m of one
#   Move 1    Spirit Lanterns: 2 lanterns for 12 s that shoot enemies within 15 m
#   Move 2    Lantern Flare: every lantern bursts with light
#   Move 3    Spirit Step: blink to your nearest lantern
#   Ultimate  Festival: every lantern fires 5 fast volleys
#   Ascension 5 lanterns for 12 s
#   Downside  Lanterns can be destroyed: an enemy that walks into one puts it out
#
# Verse cannot read damage on an effect, so "destructible" is an enemy coming within
# 1.5 m of a lantern.
lanternlychee<public> := class(element_fruit):
    FruitId<override>:string = "lanternlychee"
    DisplayName<override>:string = "Lanternlychee"
    CooldownSeconds<override>:float = 14.0
    Rarity<override>:fruit_rarity = fruit_rarity.legendary
    CoreColor<override>:color = LanternCore
    Tagline<override>:string = "Two little lights that never miss"
    # Festival card: warm cream to lychee pink, deep red outline, lantern-gold ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 250, 240)
        PanelBottom := MakeColorFromSRGBValues(255, 206, 196)
        Stroke := MakeColorFromSRGBValues(110, 20, 30)
        Shadow := MakeColorFromSRGBValues(220, 150, 140)
        RingStart := MakeColorFromSRGBValues(255, 240, 200)
        RingFill := option{LanternGlow}
    MoveNames<override>:[]string = array{"Spirit Lanterns", "Lantern Flare", "Spirit Step", "Festival"}
    MoveCooldowns<override>:[]float = array{14.0, 8.0, 6.0, 50.0}
    AscensionSeconds<override>:float = 12.0

    LanternSeconds:float = 12.0
    ShotReach:float = 1500.0
    ShotDamage:float = 8.0
    BreakRadius:float = 150.0

    # Per player: the lantern spots (chest height). A lantern checks every tick that its
    # spot is still in the list; removing the spot puts it out.
    var Lanterns:[agent][]vector3 = map{}
    # Per player: time until which lanterns fire fast (Festival).
    var FestivalUntil:[agent]float = map{}

    GetLanterns(Agent:agent)<transacts>:[]vector3 =
        if (Mine := Lanterns[Agent]):
            return Mine
        array{}

    HasLantern(Agent:agent, Spot:vector3)<transacts>:logic =
        Mine := GetLanterns(Agent)
        for (Other : Mine, DistanceSquared(Other, Spot) < 1.0):
            return true
        false

    RemoveLantern(Agent:agent, Spot:vector3):void =
        Mine := GetLanterns(Agent)
        var Kept:[]vector3 = array{}
        for (Other : Mine, DistanceSquared(Other, Spot) >= 1.0):
            set Kept += array{Other}
        if (set Lanterns[Agent] = Kept) {}

    OnUnequipped<override>(Agent:agent):void =
        if (set Lanterns[Agent] = array{}) {}

    Summon(Ctx:move_context, Spot:vector3, Seconds:float):void =
        Mine := GetLanterns(Ctx.Agent)
        if (set Lanterns[Ctx.Agent] = Mine + array{Spot}) {}
        spawn{ LanternLife(Ctx, Spot, Seconds) }

    LanternLife(Ctx:move_context, Spot:vector3, Seconds:float)<suspends>:void =
        K := Ctx.Kit
        Orb := K.PlaceOrb(LanternGlow, 0.45, Spot)
        K.Ring(LanternCore, Spot - vector3{Z := 77.0}, 30.0, 120.0, 0.3)
        Begin := GetSimulationElapsedTime()
        var NextShot:float = 0.5
        var Tick:int = 0
        loop:
            Elapsed := GetSimulationElapsedTime() - Begin
            if (Elapsed >= Seconds):
                break
            Alive := HasLantern(Ctx.Agent, Spot)
            if (not Alive?):
                break
            Breakers := K.EnemiesInSphere(Ctx.Agent, Spot, BreakRadius)
            if (Breakers.Length > 0):
                K.Ring(LanternCore, Spot - vector3{Z := 77.0}, 120.0, 20.0, 0.25)
                break
            if (Elapsed >= NextShot):
                Fast := FestivalUntil[Ctx.Agent] or 0.0
                Wait := if (GetSimulationElapsedTime() < Fast) then 0.2 else 1.0
                set NextShot = Elapsed + Wait
                Shoot(Ctx, Spot)
            # Passive: 2 health a second for the owner within 4 m.
            if (Mod[Tick, 10] = 0, Ctx.Character.IsActive[]):
                Gap := Distance(Ctx.Character.GetTransform().Translation, Spot)
                if (Gap <= 400.0):
                    Ctx.Character.Heal(2.0)
            set Tick += 1
            Sleep(0.1)
        RemoveLantern(Ctx.Agent, Spot)
        if (Piece := Orb?):
            Piece.Remove()

    # One shot at the nearest enemy within 15 m of the lantern.
    Shoot(Ctx:move_context, Spot:vector3):void =
        K := Ctx.Kit
        Near := K.EnemiesInSphere(Ctx.Agent, Spot, ShotReach)
        var Best:?fort_character = false
        var BestGap:float = ShotReach + 1.0
        for (Target : Near):
            Gap := Distance(Target.GetTransform().Translation, Spot)
            if (Gap < BestGap):
                set Best = option{Target}
                set BestGap = Gap
        if (Target := Best?):
            spawn{ K.FlyOrb(LanternGlow, 0.15, Spot, Target.GetTransform().Translation, 0.15, 0.0) }
            HitEnemy(Ctx, Target, ShotDamage)

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return SpiritLanterns(Ctx)
        if (Slot = MoveSlot2):
            return LanternFlare(Ctx)
        if (Slot = MoveSlot3):
            return SpiritStep(Ctx)
        Festival(Ctx)

    # Move 1, Spirit Lanterns: 2 lanterns for 12 s. Old lanterns go out.
    #   A Pair          left and right of you
    #   B Forward Pair  8 m ahead, 6 m apart (fast)
    #   C High Pair     in the air: they stay up where you are
    SpiritLanterns(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        if (set Lanterns[Ctx.Agent] = array{}) {}
        Sleep(0.15)
        Right := RotateYaw(Ctx.Forward, 90.0)
        Base := if (Variant = 1) then Ctx.Feet + Ctx.Forward * 800.0 else if (Variant = 2) then Ctx.Origin - vector3{Z := 77.0} else Ctx.Feet
        Spread := if (Variant = 1) then 300.0 else 200.0
        Summon(Ctx, Base + Right * Spread + vector3{Z := 180.0}, LanternSeconds)
        Summon(Ctx, Base - Right * Spread + vector3{Z := 180.0}, LanternSeconds)
        Print("[Lanternlychee] Spirit Lanterns version {Variant}")
        true

    # Move 2, Lantern Flare: every lantern bursts: 20 damage in 4 m.
    #   A Flare         burst
    #   B Blinding      also a 0.8 s root (big version)
    #   C Mending Light low health: no damage, heals you and teammates within 4 m for 20
    LanternFlare(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        K := Ctx.Kit
        Mine := GetLanterns(Ctx.Agent)
        if (Mine.Length = 0):
            Notify(Ctx, "No lanterns out")
            return false
        var Total:int = 0
        for (Spot : Mine):
            K.Ring(LanternGlow, Spot - vector3{Z := 77.0}, 40.0, 400.0, 0.3)
            if (Variant = 2):
                Friends := K.GetAllies(Ctx.Agent)
                for (Friend : Friends, Distance(Friend.GetTransform().Translation, Spot) <= 400.0):
                    Friend.Heal(20.0)
                    set Total += 1
            else:
                Targets := K.EnemiesInSphere(Ctx.Agent, Spot, 400.0)
                for (Target : Targets):
                    HitEnemy(Ctx, Target, 20.0)
                    if (Variant = 1):
                        K.Freeze(Target, 0.8)
                set Total += Targets.Length
        Print("[Lanternlychee] Lantern Flare version {Variant} on {Total}")
        true

    # Move 3, Spirit Step: blink to your nearest lantern.
    #   A Step          to the nearest lantern
    #   B Far Step      to the farthest lantern (fast)
    #   C Swap Light    big version: the lantern moves to where you stood
    SpiritStep(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        Mine := GetLanterns(Ctx.Agent)
        var Pick:?vector3 = false
        var PickGap:float = if (Variant = 1) then -1.0 else 1000000.0
        for (Spot : Mine):
            Gap := Distance(Spot, Ctx.Origin)
            if (Variant = 1, Gap > PickGap):
                set Pick = option{Spot}
                set PickGap = Gap
            else if (Variant <> 1, Gap < PickGap):
                set Pick = option{Spot}
                set PickGap = Gap
        if (Spot := Pick?):
            K.Ring(LanternGlow, Ctx.Feet, 120.0, 30.0, 0.2)
            if (Ctx.Character.TeleportTo[Spot - vector3{Z := 80.0}, FacingYaw(Ctx.Forward)]) {}
            K.Ring(LanternGlow, Spot - vector3{Z := 157.0}, 30.0, 120.0, 0.2)
            if (Variant = 2):
                RemoveLantern(Ctx.Agent, Spot)
                Summon(Ctx, Ctx.Origin + vector3{Z := 100.0}, LanternSeconds * 0.5)
            Print("[Lanternlychee] Spirit Step version {Variant}")
            return true
        Notify(Ctx, "No lanterns out")
        false

    # Ultimate, Festival: for 3 s every lantern shoots 5 times a second. Without lanterns,
    # two are summoned first.
    #   A Festival      3 s
    #   B Fireworks     each lantern also bursts at the end (25 damage, 4 m)
    #   C Long Night    big version: 4.5 s
    Festival(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Before := GetLanterns(Ctx.Agent)
        if (Before.Length = 0):
            Right := RotateYaw(Ctx.Forward, 90.0)
            Summon(Ctx, Ctx.Feet + Right * 200.0 + vector3{Z := 180.0}, LanternSeconds)
            Summon(Ctx, Ctx.Feet - Right * 200.0 + vector3{Z := 180.0}, LanternSeconds)
        Seconds := if (Variant = 2) then 4.5 else 3.0
        if (set FestivalUntil[Ctx.Agent] = GetSimulationElapsedTime() + Seconds) {}
        K.Ring(LanternGlow, Ctx.Feet, 50.0, 500.0, 0.5)
        Sleep(Seconds)
        if (Variant = 1):
            Mine := GetLanterns(Ctx.Agent)
            for (Spot : Mine):
                K.Ring(LanternCore, Spot - vector3{Z := 77.0}, 40.0, 400.0, 0.3)
                HitInSphere(Ctx, Spot, 400.0, 25.0, array{})
        Print("[Lanternlychee] Festival version {Variant}")
        true

    # Ascension: 5 lanterns in a ring around you for 12 s (old ones go out).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Five lanterns")
        if (set Lanterns[Ctx.Agent] = array{}) {}
        Sleep(0.15)
        for (Index := 0..4):
            Dir := RotateYaw(Ctx.Forward, Index * 72.0)
            Summon(Ctx, Ctx.Feet + Dir * 350.0 + vector3{Z := 180.0}, AscensionSeconds)
        Sleep(AscensionSeconds)
        Print("[Lanternlychee] Five lanterns ended")
