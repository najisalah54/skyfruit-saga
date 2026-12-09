using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

SlamCore<public>:color = MakeColorFromSRGBValues(64, 200, 110)
SlamFlesh<public>:color = MakeColorFromSRGBValues(255, 90, 110)

# Slamelon (Rare, slams): everything happens on the way down.
#   Passive   No fall damage right after a slam (0.3 s untouchable on landing)
#   Move 1    Ground Slam: crash down from the air, shockwave on landing
#   Move 2    Melon Hop: throw yourself 10 m up (the only move that works on the ground)
#   Move 3    Rind Roll: a diving roll that hits everything on its path
#   Ultimate  Crater: a huge slam that throws everyone
#   Ascension Meteor Slam: rise 30 m, come down on your aim, 12 m crater
#   Downside  Air only: Moves 1, 3 and the Ultimate refuse on the ground
slamelon<public> := class(element_fruit):
    FruitId<override>:string = "slamelon"
    DisplayName<override>:string = "Slamelon"
    CooldownSeconds<override>:float = 6.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = SlamCore
    Tagline<override>:string = "Jump, then bring the sky down"
    # Watermelon card: pale green to rind green, dark green outline, red ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(244, 255, 240)
        PanelBottom := MakeColorFromSRGBValues(170, 230, 170)
        Stroke := MakeColorFromSRGBValues(14, 70, 34)
        Shadow := MakeColorFromSRGBValues(110, 180, 120)
        RingStart := MakeColorFromSRGBValues(255, 200, 205)
        RingFill := option{SlamFlesh}
    MoveNames<override>:[]string = array{"Ground Slam", "Melon Hop", "Rind Roll", "Crater"}
    MoveCooldowns<override>:[]float = array{6.0, 5.0, 9.0, 45.0}
    AscensionSeconds<override>:float = 4.0

    HopSpeed:float = 18.0
    MeteorRise:float = 31.0

    # Downside: only Melon Hop works with your feet on the ground.
    CanUseMove<override>(Agent:agent, Slot:int):logic =
        if (Slot = MoveSlot2 or Slot = AscensionSlot):
            return true
        if (Character := Agent.GetFortCharacter[], Character.IsOnGround[]):
            if (K := Kit?):
                K.PowerManager.Refuse(Agent, "Air only", "Jump or use Melon Hop first", false)
            return false
        true

    # Drops the caster and waits for the landing. Returns the spot under their feet.
    # They are untouchable for the last moment, so the slam itself never hurts them.
    DropDown(Ctx:move_context, Push:vector3, DownSpeed:float)<suspends>:vector3 =
        Ctx.Kit.Launch(Ctx.Character, Push, -DownSpeed)
        Ctx.Character.SetVulnerability(false)
        WaitForLanding(Ctx.Character, 3.0)
        spawn{ VulnerableLater(Ctx.Character, 0.3) }
        Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}

    VulnerableLater(Character:fort_character, Seconds:float)<suspends>:void =
        Sleep(Seconds)
        Character.SetVulnerability(true)

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return GroundSlam(Ctx)
        if (Slot = MoveSlot2):
            return MelonHop(Ctx)
        if (Slot = MoveSlot3):
            return RindRoll(Ctx)
        Crater(Ctx)

    # Move 1, Ground Slam: crash down, 5 m shockwave, 35 damage.
    #   A Slam          straight down
    #   B Angled Slam   down and 6 m forward
    #   C Double Ring   combo step 2+: a second, wider ring for 15 damage
    GroundSlam(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, -1)
        K := Ctx.Kit
        Push := if (Variant = 1) then Ctx.Forward * 12.0 else vector3{}
        Feet := DropDown(Ctx, Push, 30.0)
        Radius := 500.0 * Ctx.Power
        K.Ring(SlamCore, Feet, 40.0, Radius, 0.3)
        K.DustAt(Feet)
        var Hit:[]agent = LaunchAround(Ctx, Feet, Radius, 35.0, 9.0, array{})
        if (Variant = 2 or Ctx.ComboStep >= 2):
            Sleep(0.25)
            K.Ring(SlamFlesh, Feet, 40.0, Radius * 1.5, 0.35)
            set Hit = LaunchAround(Ctx, Feet, Radius * 1.5, 15.0, 6.0, Hit)
        Print("[Slamelon] Ground Slam version {Variant}, {Hit.Length} hits")
        true

    # Move 2, Melon Hop: 10 m straight up. Works on the ground and in the air.
    #   A Hop           straight up
    #   B Long Hop      up and 8 m forward
    #   C Kick-off      in the air: a second hop that shoves enemies below you away
    MelonHop(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        Push := if (Variant = 1) then Ctx.Forward * 8.0 else vector3{}
        if (Variant = 2):
            Group1 := K.EnemiesInSphere(Ctx.Agent, Ctx.Feet, 400.0)
            for (Target : Group1):
                Away := FlatDirection(Target.GetTransform().Translation - Ctx.Origin)
                K.Launch(Target, Away * 8.0, 2.0)
        K.Ring(SlamCore, Ctx.Feet, 30.0, 200.0, 0.25)
        K.Launch(Ctx.Character, Push, HopSpeed)
        Print("[Slamelon] Melon Hop version {Variant}")
        true

    # Move 3, Rind Roll: dive 10 m forward and down, 25 damage to everyone on the path,
    # then a small 3 m bump on landing.
    #   A Roll          straight
    #   B Wide Roll     a wider path (big version)
    #   C Bounce Roll   you bounce 8 m/s up again after landing
    RindRoll(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        K := Ctx.Kit
        Start := Ctx.Origin
        Feet := DropDown(Ctx, Ctx.Forward * 22.0, 18.0)
        Width := if (Variant = 1) then 300.0 else 200.0
        var Hit:[]agent = HitAlong(Ctx, Start, Feet + vector3{Z := 77.0}, Width, 25.0, array{})
        K.Ring(SlamCore, Feet, 30.0, 300.0, 0.25)
        set Hit = LaunchAround(Ctx, Feet, 300.0, 10.0, 6.0, Hit)
        if (Variant = 2):
            K.Launch(Ctx.Character, Ctx.Forward * 4.0, 8.0)
        Print("[Slamelon] Rind Roll version {Variant}, {Hit.Length} hits")
        true

    # Ultimate, Crater: 9 m slam, 65 damage, everyone thrown 15 m/s up.
    #   A Crater        one slam
    #   B Ripple        three rings moving outward, each 25 damage
    #   C Seed Spray    big version: after the slam, 6 seeds fly out to the nearest enemies
    Crater(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Feet := DropDown(Ctx, vector3{}, 40.0)
        Radius := 900.0 * Ctx.Power
        K.DustAt(Feet)
        var Hit:[]agent = array{}
        if (Variant = 1):
            for (Wave := 1..3):
                WaveRadius := Radius * (Wave * 0.4)
                K.Ring(SlamCore, Feet, 40.0, WaveRadius, 0.3)
                LaunchAround(Ctx, Feet, WaveRadius, 25.0, 10.0, array{})
                Sleep(0.3)
            Print("[Slamelon] Crater ripple")
            return true
        K.Ring(SlamCore, Feet, 50.0, Radius, 0.45)
        set Hit = LaunchAround(Ctx, Feet, Radius, 65.0, 15.0, Hit)
        if (Variant = 2):
            From := Feet + vector3{Z := 100.0}
            Targets := K.EnemiesInSphere(Ctx.Agent, Feet, Radius * 2.0)
            for (Index -> Target : Targets, Index < 6):
                spawn{ K.FlyOrb(SlamFlesh, 0.4, From, Target.GetTransform().Translation, 0.3, 150.0) }
                HitEnemy(Ctx, Target, 15.0)
        Print("[Slamelon] Crater version {Variant}, {Hit.Length} hits")
        true

    # Ascension, Meteor Slam: rise about 30 m, then crash toward where you aim:
    # 12 m crater, 100 damage. Works from the ground.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Meteor Slam")
        K := Ctx.Kit
        K.Ring(SlamFlesh, Ctx.Feet, 50.0, 400.0, 0.4)
        K.Launch(Ctx.Character, vector3{}, MeteorRise)
        Sleep(1.2)
        if (not Ctx.Character.IsActive[]):
            return
        Aim := Ctx.Character.GetViewRotation().GetLocalForward()
        Feet := DropDown(Ctx, FlatDirection(Aim) * 15.0, 45.0)
        Radius := 1200.0 * Ctx.Power
        K.Ring(SlamFlesh, Feet, 50.0, Radius, 0.5)
        K.Ring(SlamCore, Feet, 50.0, Radius * 0.6, 0.35)
        K.DustAt(Feet)
        Hit := LaunchAround(Ctx, Feet, Radius, 100.0, 18.0, array{})
        Print("[Slamelon] Meteor Slam, {Hit.Length} hits")
