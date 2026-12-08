using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

EchoCore<public>:color = MakeColorFromSRGBValues(250, 214, 80)

# Echoquince (Rare, sonar): sound that shows where everyone is.
#   Passive   Revealed enemies take 10% more damage from your fruit moves
#   Move 1    Sonar: reveal enemies within 40 m for 6 s
#   Move 2    Echo Pulse: a cone of sound that hits and shoves
#   Move 3    Resonance: every revealed enemy takes damage, wherever they stand
#   Ultimate  Scream: a 12 m ring of sound that hits and slows
#   Ascension Freeze enemies within 10 m for 1.5 s and reveal them
#   Downside  Sonar reveals you too
#
# "Reveal" uses the kit's Map Indicators (the same pool as Huntmelon's marks, 8 at once).
echoquince<public> := class(element_fruit):
    FruitId<override>:string = "echoquince"
    DisplayName<override>:string = "Echoquince"
    CooldownSeconds<override>:float = 12.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = EchoCore
    Tagline<override>:string = "One ping and nobody can hide"
    # Sonar card: pale yellow to quince gold, deep olive outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 253, 232)
        PanelBottom := MakeColorFromSRGBValues(246, 226, 140)
        Stroke := MakeColorFromSRGBValues(74, 62, 10)
        Shadow := MakeColorFromSRGBValues(200, 180, 100)
        RingStart := MakeColorFromSRGBValues(255, 244, 190)
        RingFill := option{MakeColorFromSRGBValues(200, 150, 20)}
    MoveNames<override>:[]string = array{"Sonar", "Echo Pulse", "Resonance", "Scream"}
    MoveCooldowns<override>:[]float = array{12.0, 7.0, 10.0, 45.0}
    AscensionSeconds<override>:float = 1.5

    RevealBonus:float = 1.1

    # Per Echoquince player: revealed enemy -> time the reveal ends.
    var Revealed:[agent][agent]float = map{}

    IsRevealed(Owner:agent, Target:agent)<transacts>:logic =
        if (Until := Revealed[Owner][Target], GetSimulationElapsedTime() < Until):
            return true
        false

    TargetBonus<override>(Ctx:move_context, Target:fort_character)<transacts>:float =
        if (TargetAgent := Target.GetAgent[], IsRevealed(Ctx.Agent, TargetAgent)?):
            return RevealBonus
        1.0

    Reveal(Ctx:move_context, Target:fort_character, Seconds:float):void =
        if (TargetAgent := Target.GetAgent[]):
            Until := GetSimulationElapsedTime() + Seconds
            var Mine:[agent]float = map{}
            if (Old := Revealed[Ctx.Agent]):
                set Mine = Old
            if (set Mine[TargetAgent] = Until) {}
            if (set Revealed[Ctx.Agent] = Mine) {}
            Ctx.Kit.Track(Ctx.Kit.Marks, Target, Seconds)

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return Sonar(Ctx)
        if (Slot = MoveSlot2):
            return EchoPulse(Ctx)
        if (Slot = MoveSlot3):
            return Resonance(Ctx)
        Scream(Ctx)

    # Move 1, Sonar: reveal enemies within 40 m for 6 s. You are revealed as long.
    #   A Ping          40 m all around
    #   B Double Ping   a second ping 3 s later that renews the reveal
    #   C Focus Ping    combo step 2+: 60 m, but only a 60° cone in front
    Sonar(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, -1)
        K := Ctx.Kit
        Focused:logic = if (Variant = 2 or Ctx.ComboStep >= 2) then true else false
        Found := Ping(Ctx, Focused)
        K.Track(K.SelfMarks, Ctx.Character, 6.0)
        if (Variant = 1):
            spawn{ SecondPing(Ctx) }
        Print("[Echoquince] Sonar version {Variant} found {Found}")
        true

    Ping(Ctx:move_context, Focused:logic):int =
        K := Ctx.Kit
        Origin := Ctx.Character.GetTransform().Translation
        var Targets:[]fort_character = array{}
        if (Focused?):
            set Targets = K.EnemiesInCone(Ctx.Agent, Origin, Ctx.Forward, 6000.0, 30.0)
        else:
            set Targets = K.EnemiesInSphere(Ctx.Agent, Origin, 4000.0)
        K.Ring(EchoCore, Origin - vector3{Z := 77.0}, 100.0, 4000.0, 1.0)
        for (Target : Targets):
            Reveal(Ctx, Target, 6.0)
        Targets.Length

    SecondPing(Ctx:move_context)<suspends>:void =
        Sleep(3.0)
        if (Ctx.Character.IsActive[]):
            Ping(Ctx, false)

    # Move 2, Echo Pulse: a 12 m, 50° cone, 25 damage, shoves 8 m/s.
    #   A Pulse         one pulse
    #   B Triple Pulse  three weaker pulses (10 damage each), 0.2 s apart
    #   C Bass Drop     in the air: a pulse straight down, 6 m all around
    EchoPulse(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        if (Variant = 2):
            K.Ring(EchoCore, Ctx.Feet, 40.0, 600.0 * Ctx.Power, 0.3)
            Hit := LaunchAround(Ctx, Ctx.Feet, 600.0 * Ctx.Power, 25.0, 8.0, array{})
            Print("[Echoquince] Bass Drop hit {Hit.Length}")
            return true
        Pulses := if (Variant = 1) then 3 else 1
        PulseDamage := if (Variant = 1) then 10.0 else 25.0
        Reach := 1200.0 * Ctx.Power
        var Total:int = 0
        for (Index := 1..Pulses):
            if (Index > 1):
                Sleep(0.2)
            Origin := Ctx.Character.GetTransform().Translation
            spawn{ K.FlyBeam(EchoCore, Origin, Origin + Ctx.Aim * Reach, 0.25, 200.0, 0.3) }
            Targets := K.EnemiesInCone(Ctx.Agent, Origin, Ctx.Forward, Reach, 25.0)
            for (Target : Targets):
                HitEnemy(Ctx, Target, PulseDamage)
                K.Launch(Target, Ctx.Forward * 8.0, 3.0)
            set Total += Targets.Length
        Print("[Echoquince] Echo Pulse version {Variant} hit {Total}")
        true

    # Move 3, Resonance: every enemy you have revealed takes 20 damage, wherever they are.
    #   A Resonance     20 damage each
    #   B Shatter       30 damage, but it ends their reveal (big version)
    #   C Tremor        low health: 15 damage and a 1 s root
    Resonance(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        K := Ctx.Kit
        var Count:int = 0
        Group1 := K.GetEnemies(Ctx.Agent)
        for (Target : Group1, TargetAgent := Target.GetAgent[], IsRevealed(Ctx.Agent, TargetAgent)?):
            Spot := Target.GetTransform().Translation - vector3{Z := 77.0}
            K.Ring(EchoCore, Spot, 30.0, 200.0, 0.3)
            if (Variant = 1):
                HitEnemy(Ctx, Target, 30.0)
                if (Mine := Revealed[Ctx.Agent]):
                    var Next:[agent]float = Mine
                    if (set Next[TargetAgent] = 0.0) {}
                    if (set Revealed[Ctx.Agent] = Next) {}
            else if (Variant = 2):
                HitEnemy(Ctx, Target, 15.0)
                K.Freeze(Target, 1.0)
            else:
                HitEnemy(Ctx, Target, 20.0)
            set Count += 1
        if (Count = 0):
            Notify(Ctx, "Nobody is revealed")
            return false
        Print("[Echoquince] Resonance version {Variant} on {Count}")
        true

    # Ultimate, Scream: a 12 m ring, 45 damage, slows (Chill) and reveals for 4 s.
    #   A Scream        one ring
    #   B Echo          the ring comes back 0.8 s later for 20 more
    #   C Shockwave     big version: also throws enemies 12 m/s away
    Scream(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Radius := 1200.0 * Ctx.Power
        K.Ring(EchoCore, Ctx.Feet, 50.0, Radius, 0.5)
        Targets := K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, Radius)
        for (Target : Targets):
            HitEnemy(Ctx, Target, 45.0)
            K.Chill(Target)
            Reveal(Ctx, Target, 4.0)
            if (Variant = 2):
                Away := FlatDirection(Target.GetTransform().Translation - Ctx.Origin)
                K.Launch(Target, Away * 12.0, 6.0)
        if (Variant = 1):
            Sleep(0.8)
            K.Ring(EchoCore, Ctx.Feet, Radius, 50.0, 0.4)
            HitInSphere(Ctx, Ctx.Origin, Radius, 20.0, array{})
        Print("[Echoquince] Scream version {Variant} hit {Targets.Length}")
        true

    # Ascension: enemies within 10 m are frozen for 1.5 s and revealed for 6 s.
    # They take their damage first: a character in stasis cannot be damaged.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Deafening: enemies frozen")
        K := Ctx.Kit
        K.Ring(EchoCore, Ctx.Feet, 50.0, 1000.0, 0.4)
        Targets := K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, 1000.0)
        for (Target : Targets):
            HitEnemy(Ctx, Target, 20.0)
            Reveal(Ctx, Target, 6.0)
            K.Freeze(Target, 1.5)
        Sleep(AscensionSeconds)
        Print("[Echoquince] Deafening froze {Targets.Length}")
