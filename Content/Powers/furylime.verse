using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

FuryCore<public>:color = MakeColorFromSRGBValues(182, 242, 58)

# Furylime (Uncommon, rage): the lower your health, the harder you hit.
#   Passive   More damage at low health: up to +50% at 0 health
#   Move 1    Rage Punch: a heavy hit
#   Move 2    Fury Dash: a charging hit
#   Move 3    War Cry: teammates' fruit moves deal 15% more damage for 6 s
#   Ultimate  Berserk Slam: a big area hit
#   Ascension Fury: double damage for 10 s
#   Downside  No healing during Fury
furylime<public> := class(element_fruit):
    FruitId<override>:string = "furylime"
    DisplayName<override>:string = "Furylime"
    CooldownSeconds<override>:float = 6.0
    Rarity<override>:fruit_rarity = fruit_rarity.uncommon
    CoreColor<override>:color = FuryCore
    Tagline<override>:string = "Hit harder the lower your health"
    # Acid card: pale lime to acid green, near-black green outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(250, 255, 236)
        PanelBottom := MakeColorFromSRGBValues(220, 246, 150)
        Stroke := MakeColorFromSRGBValues(30, 50, 10)
        Shadow := MakeColorFromSRGBValues(170, 210, 90)
        RingStart := MakeColorFromSRGBValues(250, 255, 200)
        RingFill := option{MakeColorFromSRGBValues(110, 170, 20)}
    MoveNames<override>:[]string = array{"Rage Punch", "Fury Dash", "War Cry", "Berserk Slam"}
    MoveCooldowns<override>:[]float = array{6.0, 8.0, 15.0, 45.0}

    MaxRage:float = 0.5
    FuryMultiplier:float = 2.0

    # --- Passive and Fury ------------------------------------------------------------------

    DamageBonus<override>(Agent:agent)<transacts>:float =
        Rage := if (Character := Agent.GetFortCharacter[], MaxHealth := Character.GetMaxHealth(), MaxHealth > 0.0) then 1.0 + MaxRage * (1.0 - Character.GetHealth() / MaxHealth) else 1.0
        Fury := if (IsAscended(Agent)?) then FuryMultiplier else 1.0
        Rage * Fury

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return RagePunch(Ctx)
        if (Slot = MoveSlot2):
            return FuryDash(Ctx)
        if (Slot = MoveSlot3):
            return WarCry(Ctx)
        BerserkSlam(Ctx)

    # Move 1, Rage Punch: a 3 m heavy hit.
    #   A Straight      a narrow 40° punch, 40 damage
    #   B Hook          a wide 100° swing, 30 damage (low health)
    #   C Overhead      big version: 45 damage and knocks them up
    RagePunch(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        HalfAngle := if (Variant = 1) then 50.0 else 20.0
        PunchDamage := if (Variant = 1) then 30.0 else if (Variant = 2) then 45.0 else 40.0
        Targets := K.EnemiesInCone(Ctx.Agent, Ctx.Origin, Ctx.Forward, 300.0 * Ctx.Power, HalfAngle)
        K.Ring(FuryCore, Ctx.Origin + Ctx.Forward * 150.0 - vector3{Z := 40.0}, 30.0, 200.0, 0.2)
        for (Target : Targets):
            HitEnemy(Ctx, Target, PunchDamage)
            Lift := if (Variant = 2) then 12.0 else 3.0
            K.Launch(Target, Ctx.Forward * 6.0, Lift)
        Print("[Furylime] Rage Punch version {Variant} hit {Targets.Length}")
        true

    # Move 2, Fury Dash: charge 10 m, hit and shove everyone you pass.
    #   A Charge        straight charge
    #   B Shoulder      a wider path that throws harder
    #   C Dive Charge   in the air: charge down and forward
    FuryDash(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, -1, 1)
        K := Ctx.Kit
        Start := Ctx.Origin
        Down := if (Variant = 2) then -12.0 else 0.0
        K.Launch(Ctx.Character, Ctx.Forward * (1000.0 * Ctx.Power / 35.0), Down)
        Sleep(0.35)
        Stop := Ctx.Character.GetTransform().Translation
        Width := if (Variant = 1) then 260.0 else 180.0
        Targets := K.EnemiesNearSegment(Ctx.Agent, Start, Stop, Width)
        Shove := if (Variant = 1) then 16.0 else 10.0
        for (Target : Targets):
            HitEnemy(Ctx, Target, 25.0)
            K.Launch(Target, Ctx.Forward * Shove, 5.0)
        K.DustAt(Stop - vector3{Z := 77.0})
        Print("[Furylime] Fury Dash version {Variant} hit {Targets.Length}")
        true

    # Move 3, War Cry: fruit moves of teammates within 10 m (and yours) deal 15% more
    # damage for 6 s. Weapons are not changed: Verse cannot change weapon damage.
    #   A Shout         10 m around you
    #   B Roar          15 m around you (big version)
    #   C Second Wind   at low health: also heals everyone 10
    WarCry(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        Radius := if (Variant = 1) then 1500.0 else 1000.0
        Ctx.Kit.Ring(FuryCore, Ctx.Feet, 50.0, Radius, 0.5)
        All := Ctx.Kit.GetAllies(Ctx.Agent)
        var Count:int = 0
        for (Friend : All, FriendAgent := Friend.GetAgent[], Distance(Friend.GetTransform().Translation, Ctx.Origin) <= Radius):
            Ctx.Kit.BuffDamage(FriendAgent, 1.15, 6.0)
            if (Variant = 2):
                Friend.Heal(10.0)
            set Count += 1
        Print("[Furylime] War Cry version {Variant} on {Count}")
        true

    # Ultimate, Berserk Slam: a 7 m slam, 50 damage, everyone is thrown.
    #   A Slam          one slam
    #   B Double Slam   two slams, the second smaller
    #   C Leap Slam     big version: jump up first and slam down harder
    BerserkSlam(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        if (Variant = 2):
            K.Launch(Ctx.Character, Ctx.Forward * 4.0, 14.0)
            Sleep(0.5)
            K.Launch(Ctx.Character, vector3{}, -30.0)
            WaitForLanding(Ctx.Character, 2.0)
        Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
        Radius := 700.0 * Ctx.Power
        K.Ring(FuryCore, Feet, 50.0, Radius, 0.45)
        K.DustAt(Feet)
        SlamDamage := if (Variant = 2) then 60.0 else 50.0
        var Hit:[]agent = LaunchAround(Ctx, Feet, Radius, SlamDamage, 14.0, array{})
        if (Variant = 1):
            Sleep(0.5)
            K.Ring(FuryCore, Feet, 50.0, Radius * 0.6, 0.35)
            Second := LaunchAround(Ctx, Feet, Radius * 0.6, 25.0, 10.0, array{})
            set Hit = Hit + Second
        Print("[Furylime] Berserk Slam version {Variant}, {Hit.Length} hits")
        true

    # Ascension, Fury: double damage (DamageBonus) and no healing: health can only go
    # down for 10 s.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Fury: double damage, no healing")
        Ctx.Kit.Ring(FuryCore, Ctx.Feet, 50.0, 600.0, 0.5)
        var Lowest:float = Ctx.Character.GetHealth()
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= AscensionSeconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            Health := Ctx.Character.GetHealth()
            if (Health > Lowest):
                Ctx.Character.SetHealth(Lowest)
            else:
                set Lowest = Health
            Sleep(0.1)
        Print("[Furylime] Fury ended")
