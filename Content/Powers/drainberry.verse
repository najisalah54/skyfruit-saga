using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

DrainCore<public>:color = MakeColorFromSRGBValues(255, 77, 109)

# Drainberry (Uncommon, lifesteal): hits heal you, and you can pass health on.
#   Passive   5% lifesteal on fruit moves
#   Move 1    Drain Bite: dash hit that heals 15
#   Move 2    Life Link: tether that drains an enemy for 3 s
#   Move 3    Sap Share: give the health you drained to teammates
#   Ultimate  Drain Field: enemies nearby lose health, you gain it
#   Ascension 50% lifesteal for 10 s
#   Downside  Lower max health: your health is capped at 80%
drainberry<public> := class(element_fruit):
    FruitId<override>:string = "drainberry"
    DisplayName<override>:string = "Drainberry"
    CooldownSeconds<override>:float = 7.0
    Rarity<override>:fruit_rarity = fruit_rarity.uncommon
    CoreColor<override>:color = DrainCore
    Tagline<override>:string = "Every hit heals you"
    # Vital card: blush white to berry red, deep wine outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 244, 246)
        PanelBottom := MakeColorFromSRGBValues(255, 190, 204)
        Stroke := MakeColorFromSRGBValues(96, 14, 40)
        Shadow := MakeColorFromSRGBValues(230, 120, 150)
        RingStart := MakeColorFromSRGBValues(255, 220, 228)
    MoveNames<override>:[]string = array{"Drain Bite", "Life Link", "Sap Share", "Drain Field"}
    MoveCooldowns<override>:[]float = array{7.0, 12.0, 15.0, 45.0}

    Lifesteal:float = 0.05
    AscendedLifesteal:float = 0.5
    HealthCap:float = 0.8

    var Watching:[agent]logic = map{}
    # Health drained so far, waiting to be shared with Sap Share.
    var Stored:[agent]float = map{}

    # --- Passive and downside -------------------------------------------------------------

    OnEquipped<override>(Agent:agent):void =
        if (Watching[Agent]?):
            return
        if (set Watching[Agent] = true) {}
        spawn{ CapLoop(Agent) }

    OnUnequipped<override>(Agent:agent):void =
        if (set Watching[Agent] = false) {}

    CapLoop(Agent:agent)<suspends>:void =
        loop:
            if (not Watching[Agent]?):
                break
            if (Character := Agent.GetFortCharacter[], Character.IsActive[]):
                Cap := Character.GetMaxHealth() * HealthCap
                Health := Character.GetHealth()
                if (Health > Cap):
                    Character.SetHealth(Cap)
            Sleep(0.25)

    OnDamageDealt<override>(Ctx:move_context, Target:fort_character, Amount:float):void =
        Share := if (IsAscended(Ctx.Agent)?) then AscendedLifesteal else Lifesteal
        Drain(Ctx, Amount * Share)

    # Heals the Drainberry player and stores the amount for Sap Share.
    Drain(Ctx:move_context, Amount:float):void =
        if (Amount > 0.0):
            Ctx.Character.Heal(Amount)
            Old := Stored[Ctx.Agent] or 0.0
            if (set Stored[Ctx.Agent] = Min(Old + Amount, 100.0)) {}

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return DrainBite(Ctx)
        if (Slot = MoveSlot2):
            return LifeLink(Ctx)
        if (Slot = MoveSlot3):
            return SapShare(Ctx)
        DrainField(Ctx)

    # Move 1, Drain Bite: dash 6 m, hit what you pass, heal 15 if anything was hit.
    #   A Lunge         straight dash
    #   B Spin Bite     shorter dash ending in a bite all around (low health)
    #   C Dive Bite     in the air: dash down and forward
    DrainBite(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        BaseReach := if (Variant = 1) then 400.0 else 600.0
        Reach := BaseReach * Ctx.Power
        Start := Ctx.Origin
        Down := if (Variant = 2) then -10.0 else 0.0
        K.Launch(Ctx.Character, Ctx.Forward * (Reach / 25.0), Down)
        Sleep(0.25)
        Stop := Ctx.Character.GetTransform().Translation
        var Hit:[]agent = HitAlong(Ctx, Start, Stop, 180.0, 25.0, array{})
        if (Variant = 1):
            K.Ring(DrainCore, Stop - vector3{Z := 77.0}, 50.0, 300.0, 0.25)
            set Hit = HitInSphere(Ctx, Stop, 300.0, 12.0, Hit)
        if (Hit.Length > 0):
            Drain(Ctx, 15.0)
        Print("[Drainberry] Drain Bite version {Variant} hit {Hit.Length}")
        true

    # Move 2, Life Link: a red tether to the nearest enemy in front (15 m). Every 0.5 s
    # it drains health from them to you. It snaps beyond 20 m.
    #   A Tether        one enemy, 3 s, 5 per tick
    #   B Leech         one enemy, 1.5 s, 10 per tick (low health)
    #   C Twin Link     big version: two enemies, 3 s
    LifeLink(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        Most := if (Variant = 2) then 2 else 1
        Targets := NearestEnemies(Ctx, 1500.0 * Ctx.Power, 35.0, Most)
        if (Targets.Length = 0):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "No target", "Face an enemy within 15 m", false)
            return false
        Seconds := if (Variant = 1) then 1.5 else 3.0
        PerTick := if (Variant = 1) then 10.0 else 5.0
        for (Target : Targets):
            spawn{ Tether(Ctx, Target, Seconds, PerTick) }
        Print("[Drainberry] Life Link version {Variant} on {Targets.Length}")
        true

    Tether(Ctx:move_context, Target:fort_character, Seconds:float, PerTick:float)<suspends>:void =
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= Seconds):
                break
            if (not Target.IsActive[]):
                break
            if (not Ctx.Character.IsActive[]):
                break
            Here := Ctx.Character.GetTransform().Translation
            There := Target.GetTransform().Translation
            if (Distance(Here, There) > 2000.0):
                break
            spawn{ Ctx.Kit.FlyOrb(DrainCore, 0.25, There, Here, 0.4, 40.0) }
            HitEnemy(Ctx, Target, PerTick)
            Drain(Ctx, PerTick)
            Sleep(0.5)

    # Move 3, Sap Share: the health you drained (at most 100) goes to teammates within
    # 8 m, split between them. Needs at least 10 stored.
    #   A Bloom of Life     everyone around you
    #   B Lifeline          only the nearest teammate in front, who gets it all
    #   C Heartbeat         big version: shared, and you keep half of it too
    SapShare(Ctx:move_context)<suspends>:logic =
        Amount := Stored[Ctx.Agent] or 0.0
        if (Amount < 10.0):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "Not enough drained", "Drain at least 10 health first", false)
            return false
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        All := Ctx.Kit.GetAllies(Ctx.Agent)
        Others := for (Friend : All, FriendAgent := Friend.GetAgent[], FriendAgent <> Ctx.Agent, Distance(Friend.GetTransform().Translation, Ctx.Origin) <= 800.0):
            Friend
        if (Others.Length = 0):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "Nobody to heal", "Stand within 8 m of a teammate", false)
            return false
        var Receivers:[]fort_character = Others
        if (Variant = 1, First := Others[0]):
            set Receivers = array{First}
        Each := Amount / (Receivers.Length * 1.0)
        for (Friend : Receivers):
            spawn{ Ctx.Kit.FlyOrb(DrainCore, 0.35, Ctx.Origin, Friend.GetTransform().Translation, 0.35, 80.0) }
            Friend.Heal(Each)
        if (Variant = 2):
            Ctx.Character.Heal(Amount * 0.5)
        if (set Stored[Ctx.Agent] = 0.0) {}
        Ctx.Kit.Ring(DrainCore, Ctx.Feet, 50.0, 800.0, 0.4)
        Print("[Drainberry] Sap Share version {Variant} gave {Amount}")
        true

    # Ultimate, Drain Field: for 5 s every enemy in an 8 m field loses 6 health every
    # 0.5 s and you gain it.
    #   A Field         around you, stays where you cast it
    #   B Far Field     where you aim
    #   C Hunger        big version: the field follows you
    DrainField(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Fixed := if (Variant = 1) then AimPoint(Ctx, 1500.0) else Ctx.Feet
        Radius := 800.0 * Ctx.Power
        for (Tick := 1..10):
            Center := if (Variant = 2) then Ctx.Character.GetTransform().Translation - vector3{Z := 77.0} else Fixed
            if (Mod[Tick, 2] = 1):
                Ctx.Kit.Ring(DrainCore, Center, Radius, 100.0, 0.9)
            Targets := Ctx.Kit.EnemiesInSphere(Ctx.Agent, Center + vector3{Z := 77.0}, Radius)
            for (Target : Targets):
                HitEnemy(Ctx, Target, 6.0)
                Drain(Ctx, 6.0)
            Sleep(0.5)
        Print("[Drainberry] Drain Field version {Variant}")
        true

    # Ascension: 50% lifesteal (OnDamageDealt checks IsAscended).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "50% lifesteal")
        Ctx.Kit.Ring(DrainCore, Ctx.Feet, 50.0, 500.0, 0.5)
        Sleep(AscensionSeconds)
        Print("[Drainberry] Ascension ended")
