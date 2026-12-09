using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

EmberCore<public>:color = MakeColorFromSRGBValues(255, 138, 36)
EmberGold<public>:color = MakeColorFromSRGBValues(255, 214, 92)

# Emberapple (Rare, fire): fire from your arms and flight on flame jets.
#   Passive   Heat: every hit in a row adds +5% damage, up to +25% (chain breaks after 3 s)
#   Move 1    Flame Burst: a blast of fire from both arms in a short cone
#   Move 2    Jet Flames: fly for 4 s on fire jets under your feet
#   Move 3    Ember Volley: throw 3 fireballs that bounce once (5 at ★5)
#   Ultimate  Wildfire: a wave of flames rolls 15 m across the ground
#   Ascension Ember Form: burning trail, Jet Flames without cooldown for 10 s
#   Downside  Overheat: 3 moves within 3 s lock all moves for 3 s
emberapple<public> := class(element_fruit):
    FruitId<override>:string = "emberapple"
    DisplayName<override>:string = "Emberapple"
    CooldownSeconds<override>:float = 6.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = EmberCore
    Tagline<override>:string = "Fire from your arms, flight on flame jets"
    # Warm card: cream to apricot, ember-brown outline, ring from gold to fire orange.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 244, 226)
        PanelBottom := MakeColorFromSRGBValues(255, 200, 150)
        Stroke := MakeColorFromSRGBValues(110, 38, 20)
        Shadow := MakeColorFromSRGBValues(240, 140, 80)
        RingStart := EmberGold
    MoveNames<override>:[]string = array{"Flame Burst", "Jet Flames", "Ember Volley", "Wildfire"}
    MoveCooldowns<override>:[]float = array{6.0, 12.0, 8.0, 45.0}

    # Heat passive.
    HeatStep:float = 0.05
    HeatMaxStacks:int = 5
    HeatWindow:float = 3.0
    # Overheat downside.
    OverheatUses:int = 3
    OverheatWindow:float = 3.0
    OverheatLock:float = 3.0

    var HeatStacks:[agent]int = map{}
    var LastHeatHit:[agent]float = map{}
    var RecentUses:[agent][]float = map{}
    var LockedUntil:[agent]float = map{}

    # --- Passive and downside -----------------------------------------------------------

    DamageBonus<override>(Agent:agent)<transacts>:float =
        if (LastTime := LastHeatHit[Agent], GetSimulationElapsedTime() - LastTime <= HeatWindow, Stacks := HeatStacks[Agent]):
            1.0 + Stacks * HeatStep
        else:
            1.0

    OnHitLanded<override>(Ctx:move_context, Target:fort_character):void =
        Now := GetSimulationElapsedTime()
        InChain := if (LastTime := LastHeatHit[Ctx.Agent], Now - LastTime <= HeatWindow) then true else false
        Old := HeatStacks[Ctx.Agent] or 0
        NewStacks := if (InChain?) then Min(Old + 1, HeatMaxStacks) else 1
        if (set HeatStacks[Ctx.Agent] = NewStacks, set LastHeatHit[Ctx.Agent] = Now) {}

    CanUseMove<override>(Agent:agent, Slot:int):logic =
        Now := GetSimulationElapsedTime()
        if (Until := LockedUntil[Agent], Now < Until):
            Left := Ceil[Until - Now] or 1
            if (K := Kit?):
                K.PowerManager.Refuse(Agent, "Overheated", "Your moves cool down in {Left} s", false)
            return false
        true

    OnMoveUsed<override>(Agent:agent, Slot:int):void =
        Now := GetSimulationElapsedTime()
        Old := RecentUses[Agent] or array{}
        Kept := for (Time : Old, Now - Time <= OverheatWindow):
            Time
        Uses := Kept + array{Now}
        if (Uses.Length >= OverheatUses):
            if (set LockedUntil[Agent] = Now + OverheatLock, set RecentUses[Agent] = array{}) {}
            Print("[Emberapple] overheated for {OverheatLock} s")
            if (K := Kit?):
                K.PowerManager.Refuse(Agent, "Overheated!", "Moves locked for 3 s", false)
        else:
            if (set RecentUses[Agent] = Uses) {}

    # Ember Form: Jet Flames ignores its cooldown.
    SkipsCooldown<override>(Agent:agent, Slot:int)<transacts>:logic =
        if (Slot = MoveSlot2, IsAscended(Agent)?) then true else false

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return FlameBurst(Ctx)
        if (Slot = MoveSlot2):
            return JetFlames(Ctx)
        if (Slot = MoveSlot3):
            return EmberVolley(Ctx)
        Wildfire(Ctx)

    # Move 1, Flame Burst.
    #   A Twin Blast    both arms push a 70° cone of fire, 6 m
    #   B Flame Spin    a spinning swipe of fire all around you, 4 m (low health: quicker)
    #   C Dive Blast    in the air: fire blasts down under you and lifts you a little
    FlameBurst(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, 0)
        K := Ctx.Kit
        if (Variant = 0):
            Reach := 600.0 * Ctx.Power
            for (Side : array{-12.0, 12.0}):
                Dir := RotateYaw(Ctx.Forward, Side)
                spawn{ K.FlyOrb(EmberCore, 0.7, Ctx.Origin + Dir * 60.0, Ctx.Origin + Dir * Reach, 0.25, 0.0) }
            for (Step := 1..3):
                K.FireAt(Ctx.Origin + Ctx.Forward * (Reach * (Step * 1.0) / 3.0))
            Targets := K.EnemiesInCone(Ctx.Agent, Ctx.Origin, Ctx.Forward, Reach, 35.0)
            for (Target : Targets):
                HitEnemy(Ctx, Target, 30.0)
            Print("[Emberapple] Flame Burst A Twin Blast hit {Targets.Length}")
        else if (Variant = 1):
            Radius := 400.0 * Ctx.Power
            K.Ring(EmberCore, Ctx.Feet, 60.0, Radius, 0.3)
            for (Angle := 0..5):
                K.FireAt(Ctx.Origin + RotateYaw(Ctx.Forward, Angle * 60.0) * (Radius * 0.6))
            Hit := HitInSphere(Ctx, Ctx.Origin, Radius, 22.0, array{})
            Print("[Emberapple] Flame Burst B Flame Spin hit {Hit.Length}")
        else:
            Below := Ctx.Feet - vector3{Z := 150.0}
            K.FireAt(Below)
            K.Ring(EmberCore, Below, 60.0, 450.0 * Ctx.Power, 0.3)
            SetVelocity(Ctx.Character, vector3{Z := 6.0})
            Hit := HitInSphere(Ctx, Below, 450.0 * Ctx.Power, 26.0, array{})
            Print("[Emberapple] Flame Burst C Dive Blast hit {Hit.Length}")
        true

    # Move 2, Jet Flames: 4 s of flight, steered with the camera.
    #   A Rocket Rise   shoots straight up first, then hovers forward
    #   B Comet Dash    a fast forward dash first, then normal flight (low health)
    #   C Twin Jets     big version (3rd combo hit): faster, with a fire ring on take-off
    JetFlames(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        K.FireAt(Ctx.Feet)
        if (Variant = 2):
            K.Ring(EmberCore, Ctx.Feet, 50.0, 500.0, 0.35)
            HitInSphere(Ctx, Ctx.Feet, 400.0 * Ctx.Power, 15.0, array{})
        spawn{ Flight(Ctx, Variant, 4.0) }
        Print("[Emberapple] Jet Flames version {Variant}")
        true

    Flight(Ctx:move_context, Variant:int, Seconds:float)<suspends>:void =
        K := Ctx.Kit
        Begin := GetSimulationElapsedTime()
        var NextPuff:float = 0.0
        # Speeds in metres per second.
        Cruise := if (Variant = 2) then 11.0 else 8.0
        loop:
            Elapsed := GetSimulationElapsedTime() - Begin
            if (Elapsed >= Seconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            Look := Ctx.Character.GetViewRotation().GetLocalForward()
            Flat := FlatDirection(Look)
            # No gravity in steered flight: look level to hold your height, up to climb.
            var Velocity:vector3 = Flat * Cruise + vector3{Z := Look.Z * Cruise}
            if (Variant = 0, Elapsed < 0.6):
                set Velocity = vector3{Z := 14.0}
            else if (Variant = 1, Elapsed < 0.5):
                set Velocity = Flat * 20.0 + vector3{Z := 7.0}
            else if (Variant = 2, Elapsed < 0.4):
                set Velocity = vector3{Z := 16.0}
            SetFlightVelocity(Ctx.Character, Velocity)
            if (Elapsed >= NextPuff):
                K.FireAt(Ctx.Character.GetTransform().Translation - vector3{Z := 90.0})
                set NextPuff = Elapsed + 0.3
            Sleep(0.1)

    # Move 3, Ember Volley: fireballs that land, bounce once and land again.
    #   A Fan           3 fireballs spread out
    #   B Chain         3 fireballs in a line, one after the other (low health)
    #   C Meteor Drop   in the air: thrown down steeply around your landing spot
    EmberVolley(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        Count := if (Ctx.Stars >= 5) then 5 else 3
        for (Index := 0..(Count - 1)):
            Offset := Index * 1.0 - (Count - 1) * 0.5
            Dir := if (Variant = 0) then RotateYaw(Ctx.Forward, Offset * 14.0) else if (Variant = 2) then RotateYaw(Ctx.Forward, Offset * 40.0) else Ctx.Forward
            Delay := if (Variant = 1) then Index * 0.15 else 0.0
            spawn{ Fireball(Ctx, Dir, Delay, Variant, Index) }
        Print("[Emberapple] Ember Volley version {Variant}, {Count} fireballs")
        true

    Fireball(Ctx:move_context, Dir:vector3, Delay:float, Variant:int, Index:int)<suspends>:void =
        Sleep(Delay)
        K := Ctx.Kit
        Hand := Ctx.Origin + Dir * 60.0 + vector3{Z := 40.0}
        FirstReach := if (Variant = 2) then 300.0 + Index * 80.0 else if (Variant = 1) then (700.0 + Index * 150.0) * Ctx.Power else 900.0 * Ctx.Power
        First := Ctx.Feet + Dir * FirstReach + vector3{Z := 20.0}
        Arc := if (Variant = 2) then 0.0 else 150.0
        K.FlyOrb(EmberCore, 0.5, Hand, First, 0.45, Arc)
        Splash(Ctx, First, 18.0)
        Second := First + Dir * (600.0 * Ctx.Power)
        K.FlyOrb(EmberCore, 0.45, First, Second, 0.35, 120.0)
        Splash(Ctx, Second, 14.0)

    Splash(Ctx:move_context, Spot:vector3, BaseDamage:float):void =
        Ctx.Kit.FireAt(Spot)
        Ctx.Kit.Ring(EmberCore, Spot, 30.0, 250.0, 0.25)
        HitInSphere(Ctx, Spot, 250.0, BaseDamage, array{})

    # Ultimate, Wildfire: a wave of flames rolls 15 m and hits each enemy once.
    #   A Rolling Wave  a 5 m wide wall of fire rolls forward
    #   B Firestorm     a ring of fire spreads out all around you (3rd combo hit)
    #   C Three Tongues three narrow lanes of fire fan out forward
    Wildfire(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 1)
        K := Ctx.Kit
        Reach := 1500.0 * Ctx.Power
        Steps := 10
        var Burned:[]agent = array{}
        if (Variant = 1):
            K.Ring(EmberCore, Ctx.Feet, 100.0, Reach, 0.9)
        for (Step := 1..Steps):
            Along := Reach * (Step * 1.0) / (Steps * 1.0)
            if (Variant = 0):
                Center := Ctx.Feet + Ctx.Forward * Along
                Side := RotateYaw(Ctx.Forward, 90.0) * 250.0
                K.FireAt(Center)
                K.FireAt(Center + Side)
                K.FireAt(Center - Side)
                set Burned = HitInSphere(Ctx, Center, 350.0, 45.0, Burned)
            else if (Variant = 1):
                for (Angle := 0..7):
                    K.FireAt(Ctx.Feet + RotateYaw(Ctx.Forward, Angle * 45.0) * Along)
                Targets := K.EnemiesInSphere(Ctx.Agent, Ctx.Feet, Along + 150.0)
                for (Target : Targets, TargetAgent := Target.GetAgent[], not Burned.Find[TargetAgent]):
                    HitEnemy(Ctx, Target, 40.0)
                    set Burned = Burned + array{TargetAgent}
            else:
                for (Lane : array{-25.0, 0.0, 25.0}):
                    Center := Ctx.Feet + RotateYaw(Ctx.Forward, Lane) * Along
                    K.FireAt(Center)
                    set Burned = HitInSphere(Ctx, Center, 220.0, 45.0, Burned)
            Sleep(0.08)
        Print("[Emberapple] Wildfire version {Variant} hit {Burned.Length}")
        true

    # Ascension, Ember Form: 10 s of a burning trail. Jet Flames has no cooldown
    # meanwhile (SkipsCooldown).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        K := Ctx.Kit
        Notify(Ctx, "Ember Form: Jet Flames has no cooldown")
        K.Ring(EmberGold, Ctx.Feet, 50.0, 600.0, 0.5)
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= AscensionSeconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
            K.FireAt(Feet)
            # The trail burns a little but does not count towards Heat or combos.
            Targets := K.EnemiesInSphere(Ctx.Agent, Feet, 180.0)
            for (Target : Targets):
                Target.Damage(4.0)
            Sleep(0.25)
        Print("[Emberapple] Ember Form ended")
