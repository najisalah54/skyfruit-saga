using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

KineticCore<public>:color = MakeColorFromSRGBValues(255, 176, 46)
KineticGlow<public>:color = MakeColorFromSRGBValues(190, 120, 255)

# Kinetic Kumquat (Rare, telekinesis): pick enemies up and put them down hard.
#   Passive   Enemies you threw take 10% more damage from you for 3 s
#   Move 1    Lift and Smash: lift one enemy, then slam them into the ground
#   Move 2    Kinetic Push: a cone that throws enemies back
#   Move 3    Kinetic Pull: drag an enemy to you
#   Ultimate  Orbit Crush: lift 3 enemies and smash them together
#   Ascension Lift everyone within 8 m, hold them, smash them down
#   Downside  You stand still while lifting (Move 1, Ultimate, Ascension)
kinetic_kumquat<public> := class(element_fruit):
    FruitId<override>:string = "kinetic_kumquat"
    DisplayName<override>:string = "Kinetic Kumquat"
    CooldownSeconds<override>:float = 8.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = KineticCore
    Tagline<override>:string = "Lift them up, smash them down"
    # Kinetic card: pale peach to orange, deep violet outline and ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 248, 236)
        PanelBottom := MakeColorFromSRGBValues(255, 212, 150)
        Stroke := MakeColorFromSRGBValues(58, 24, 96)
        Shadow := MakeColorFromSRGBValues(200, 160, 220)
        RingStart := MakeColorFromSRGBValues(230, 200, 255)
        RingFill := option{KineticGlow}
    MoveNames<override>:[]string = array{"Lift and Smash", "Kinetic Push", "Kinetic Pull", "Orbit Crush"}
    MoveCooldowns<override>:[]float = array{8.0, 7.0, 9.0, 45.0}
    AscensionSeconds<override>:float = 3.0

    ThrownBonus:float = 1.1

    # Per Kumquat player: enemy -> time the "thrown" bonus ends.
    var ThrownUntil:[agent][agent]float = map{}

    TargetBonus<override>(Ctx:move_context, Target:fort_character)<transacts>:float =
        if (TargetAgent := Target.GetAgent[], Until := ThrownUntil[Ctx.Agent][TargetAgent], GetSimulationElapsedTime() < Until):
            return ThrownBonus
        1.0

    MarkThrown(Ctx:move_context, Target:fort_character):void =
        if (TargetAgent := Target.GetAgent[]):
            var Mine:[agent]float = map{}
            if (Old := ThrownUntil[Ctx.Agent]):
                set Mine = Old
            if (set Mine[TargetAgent] = GetSimulationElapsedTime() + 3.0) {}
            if (set ThrownUntil[Ctx.Agent] = Mine) {}

    # Holds the targets in the air for Seconds: their speed is set 10 times a second.
    # The caster stands still meanwhile (the downside).
    HoldUp(Ctx:move_context, Targets:[]fort_character, Height:float, Seconds:float)<suspends>:void =
        K := Ctx.Kit
        Ctx.Character.PutInStasis(stasis_args{AllowTurning := true, AllowFalling := true, AllowEmotes := false})
        for (Target : Targets):
            K.Launch(Target, vector3{}, Height)
            MarkThrown(Ctx, Target)
        Sleep(0.45)
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= Seconds):
                break
            for (Target : Targets, Target.IsActive[]):
                K.Launch(Target, vector3{}, 0.5)
            Sleep(0.1)
        Ctx.Character.ReleaseFromStasis()

    # Slams a lifted target down and hits them when they land.
    SmashDown(Ctx:move_context, Target:fort_character, SmashDamage:float, Splash:float)<suspends>:void =
        K := Ctx.Kit
        K.Launch(Target, vector3{}, -35.0)
        WaitForLanding(Target, 1.5)
        if (Target.IsActive[]):
            Spot := Target.GetTransform().Translation - vector3{Z := 77.0}
            K.Ring(KineticGlow, Spot, 30.0, 250.0, 0.25)
            K.DustAt(Spot)
            HitEnemy(Ctx, Target, SmashDamage)
            if (Splash > 0.0, TargetAgent := Target.GetAgent[]):
                HitInSphere(Ctx, Spot + vector3{Z := 77.0}, Splash, SmashDamage * 0.4, array{TargetAgent})

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return LiftAndSmash(Ctx)
        if (Slot = MoveSlot2):
            return KineticPush(Ctx)
        if (Slot = MoveSlot3):
            return KineticPull(Ctx)
        OrbitCrush(Ctx)

    # Move 1, Lift and Smash: the nearest enemy within 15 m in front is lifted 5 m,
    # held 0.4 s, then slammed down for 40 damage.
    #   A Smash         straight down
    #   B Toss          thrown 15 m/s where you aim instead, 30 damage on landing
    #   C Quake Smash   big version: the landing also hits others within 4 m
    LiftAndSmash(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        Nearest1 := NearestInFront(Ctx, 1500.0 * Ctx.Power, 30.0)
        if (Target := Nearest1?):
            spawn{ K.FlyBeam(KineticGlow, Ctx.Origin, Target.GetTransform().Translation, 0.2, 150.0, 0.05) }
            HoldUp(Ctx, array{Target}, 11.0, 0.4)
            if (Variant = 1):
                K.Launch(Target, Ctx.Forward * 15.0, 4.0)
                WaitForLanding(Target, 2.0)
                HitEnemy(Ctx, Target, 30.0)
            else:
                Splash := if (Variant = 2) then 400.0 else 0.0
                SmashDown(Ctx, Target, 40.0, Splash)
            Print("[Kinetic Kumquat] Lift and Smash version {Variant}")
            return true
        Notify(Ctx, "No enemy in front")
        false

    # Move 2, Kinetic Push: a 10 m, 60° cone, 20 damage, thrown 16 m/s back.
    #   A Push          the cone
    #   B Burst         all around you, 6 m (low health)
    #   C Launch        in the air: the cone throws enemies upward instead
    KineticPush(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        var Targets:[]fort_character = array{}
        if (Variant = 1):
            set Targets = K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, 600.0 * Ctx.Power)
            K.Ring(KineticGlow, Ctx.Feet, 50.0, 600.0 * Ctx.Power, 0.3)
        else:
            set Targets = K.EnemiesInCone(Ctx.Agent, Ctx.Origin, Ctx.Forward, 1000.0 * Ctx.Power, 30.0)
            K.Ring(KineticGlow, Ctx.Origin + Ctx.Forward * 300.0 - vector3{Z := 40.0}, 60.0, 350.0, 0.25)
        for (Target : Targets):
            Away := FlatDirection(Target.GetTransform().Translation - Ctx.Origin)
            HitEnemy(Ctx, Target, 20.0)
            MarkThrown(Ctx, Target)
            if (Variant = 2):
                K.Launch(Target, Away * 5.0, 16.0)
            else:
                K.Launch(Target, Away * 16.0, 5.0)
        Print("[Kinetic Kumquat] Kinetic Push version {Variant} threw {Targets.Length}")
        true

    # Move 3, Kinetic Pull: the nearest enemy within 20 m in front is dragged to you,
    # 15 damage.
    #   A Pull          one enemy
    #   B Double Pull   the two nearest (big version)
    #   C Yank Down     the target is in the air or you are: slammed down where they are
    KineticPull(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, -1, 1)
        K := Ctx.Kit
        Most := if (Variant = 1) then 2 else 1
        Targets := NearestEnemies(Ctx, 2000.0 * Ctx.Power, 30.0, Most)
        if (Targets.Length = 0):
            Notify(Ctx, "No enemy in front")
            return false
        for (Target : Targets):
            Spot := Target.GetTransform().Translation
            spawn{ K.FlyBeam(KineticGlow, Spot, Ctx.Origin, 0.25, 150.0, 0.05) }
            MarkThrown(Ctx, Target)
            if (Variant = 2):
                spawn{ SmashDown(Ctx, Target, 25.0, 0.0) }
            else:
                Gap := Distance(Spot, Ctx.Origin)
                PullSpeed := Clamp(Gap / 50.0, 8.0, 30.0)
                K.Launch(Target, FlatDirection(Ctx.Origin - Spot) * PullSpeed, 5.0)
                HitEnemy(Ctx, Target, 15.0)
        Print("[Kinetic Kumquat] Kinetic Pull version {Variant} on {Targets.Length}")
        true

    # Ultimate, Orbit Crush: the 3 nearest enemies within 15 m are lifted, held 0.8 s,
    # thrown at each other and take 50 damage.
    #   A Crush         3 enemies
    #   B Crush and Drop  then slammed down for 20 more
    #   C Wide Crush    big version: 5 enemies
    OrbitCrush(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Most := if (Variant = 2) then 5 else 3
        Targets := NearestEnemies(Ctx, 1500.0 * Ctx.Power, 180.0, Most)
        if (Targets.Length = 0):
            Notify(Ctx, "No enemy nearby")
            return false
        HoldUp(Ctx, Targets, 12.0, 0.8)
        var Middle:vector3 = vector3{}
        for (Target : Targets):
            set Middle = Middle + Target.GetTransform().Translation
        set Middle = Middle / (Targets.Length * 1.0)
        K.Ring(KineticGlow, Middle, 400.0, 30.0, 0.25)
        for (Target : Targets):
            Inward := FlatDirection(Middle - Target.GetTransform().Translation)
            K.Launch(Target, Inward * 18.0, 0.0)
        Sleep(0.25)
        for (Target : Targets, Target.IsActive[]):
            HitEnemy(Ctx, Target, 50.0)
            if (Variant = 1):
                spawn{ SmashDown(Ctx, Target, 20.0, 0.0) }
        Print("[Kinetic Kumquat] Orbit Crush version {Variant} on {Targets.Length}")
        true

    # Ascension: everyone within 8 m is lifted, held 1.5 s, and smashed down for 60.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Mass lift")
        K := Ctx.Kit
        K.Ring(KineticGlow, Ctx.Feet, 50.0, 800.0, 0.5)
        Targets := K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, 800.0)
        HoldUp(Ctx, Targets, 13.0, 1.5)
        for (Target : Targets, Target.IsActive[]):
            spawn{ SmashDown(Ctx, Target, 60.0, 0.0) }
        Print("[Kinetic Kumquat] Mass lift on {Targets.Length}")
