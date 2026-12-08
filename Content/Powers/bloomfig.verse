using { /Fortnite.com/Characters }
using { /Fortnite.com/Game }
using { /Verse.org/Simulation }
using { /Verse.org/Random }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

BloomCore<public>:color = MakeColorFromSRGBValues(155, 229, 138)
BloomPetal<public>:color = MakeColorFromSRGBValues(255, 170, 210)

# The agent behind a hit, when Fortnite tells us (player or AI).
AttackerOf(Result:damage_result)<transacts>:?agent =
    if (Instigator := Result.Instigator?):
        if (Attacker := agent[Instigator]):
            return option{Attacker}
        if (AttackerCharacter := fort_character[Instigator], AttackerAgent := AttackerCharacter.GetAgent[]):
            return option{AttackerAgent}
    false

# Bloomfig (Uncommon, healer): flowers that heal, vines that root.
#   Passive   Slow health regeneration (1 health per second)
#   Move 1    Bloom Circle: heals teammates inside for 5 s
#   Move 2    Thorn Vine: root one enemy for 1 s
#   Move 3    Pollen Burst: enemies nearby deal 20% less damage to you for 5 s
#   Ultimate  Grove: roots enemies within 10 m and heals you
#   Ascension Healing flowers wherever you walk for 12 s
#   Downside  Low damage
bloomfig<public> := class(element_fruit):
    FruitId<override>:string = "bloomfig"
    DisplayName<override>:string = "Bloomfig"
    CooldownSeconds<override>:float = 10.0
    Rarity<override>:fruit_rarity = fruit_rarity.uncommon
    CoreColor<override>:color = BloomCore
    Tagline<override>:string = "A circle of flowers that heals your team"
    # Garden card: white to soft pink, plum outline, leaf-green ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 250, 252)
        PanelBottom := MakeColorFromSRGBValues(240, 214, 236)
        Stroke := MakeColorFromSRGBValues(84, 36, 90)
        Shadow := MakeColorFromSRGBValues(200, 160, 210)
        RingStart := BloomPetal
        RingFill := option{MakeColorFromSRGBValues(70, 170, 70)}
    MoveNames<override>:[]string = array{"Bloom Circle", "Thorn Vine", "Pollen Burst", "Grove"}
    MoveCooldowns<override>:[]float = array{10.0, 7.0, 12.0, 45.0}
    AscensionSeconds<override>:float = 12.0

    PollenShare:float = 0.2

    var Watching:[agent]logic = map{}
    var DamageSubscriptions:[agent]cancelable = map{}
    # Per Bloomfig player: dusted enemy -> time the pollen wears off.
    var DustedUntil:[agent][agent]float = map{}

    # --- Passive and Pollen Burst ----------------------------------------------------------

    OnEquipped<override>(Agent:agent):void =
        if (Watching[Agent]?):
            return
        if (set Watching[Agent] = true) {}
        spawn{ Regenerate(Agent) }
        if (Character := Agent.GetFortCharacter[]):
            Subscription := Character.DamagedEvent().Subscribe(OnDamaged)
            if (set DamageSubscriptions[Agent] = Subscription) {}

    OnUnequipped<override>(Agent:agent):void =
        if (set Watching[Agent] = false) {}
        if (Subscription := DamageSubscriptions[Agent]):
            Subscription.Cancel()
        var Kept:[agent]cancelable = map{}
        for (Owner -> Subscription : DamageSubscriptions, Owner <> Agent):
            if (set Kept[Owner] = Subscription) {}
        set DamageSubscriptions = Kept

    Regenerate(Agent:agent)<suspends>:void =
        loop:
            if (not Watching[Agent]?):
                break
            if (Character := Agent.GetFortCharacter[], Character.IsActive[]):
                Character.Heal(1.0)
            Sleep(1.0)

    # Pollen: a dusted enemy's hits on you are 20% weaker (the difference comes back as
    # health). Only works when Fortnite reports who hit you. Untested.
    OnDamaged(Result:damage_result):void =
        if:
            Character := fort_character[Result.Target]
            Agent := Character.GetAgent[]
            Attacker := AttackerOf(Result)?
            Until := DustedUntil[Agent][Attacker]
            GetSimulationElapsedTime() < Until
        then:
            RefundDamage(Character, Result.Amount * PollenShare)

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return BloomCircle(Ctx)
        if (Slot = MoveSlot2):
            return ThornVine(Ctx)
        if (Slot = MoveSlot3):
            return PollenBurst(Ctx)
        Grove(Ctx)

    # Heals every teammate (and you) within Radius of Center, PerTick every 0.5 s.
    HealZone(Ctx:move_context, Center:vector3, Radius:float, PerTick:float, Seconds:float)<suspends>:void =
        Begin := GetSimulationElapsedTime()
        var Tick:int = 0
        loop:
            if (GetSimulationElapsedTime() - Begin >= Seconds):
                break
            Friends := Ctx.Kit.GetAllies(Ctx.Agent)
            for (Friend : Friends, Distance(Friend.GetTransform().Translation, Center) <= Radius):
                Friend.Heal(PerTick)
            if (Mod[Tick, 4] = 0):
                Ctx.Kit.Ring(BloomPetal, Center, Radius * 0.3, Radius, 0.8)
            set Tick += 1
            Sleep(0.5)

    # Move 1, Bloom Circle: 5 s of healing, 4 health every 0.5 s.
    #   A Bloom         a 5 m circle at your feet
    #   B Seed Toss     a 5 m circle where you aim, up to 12 m away
    #   C Meadow        big version: a 7 m circle
    BloomCircle(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Center := if (Variant = 1) then AimPoint(Ctx, 1200.0) else Ctx.Feet
        BaseRadius := if (Variant = 2) then 700.0 else 500.0
        Radius := BaseRadius * Ctx.Power
        Ctx.Kit.Ring(BloomCore, Center, 50.0, Radius, 0.4)
        spawn{ HealZone(Ctx, Center, Radius, 4.0, 5.0) }
        Print("[Bloomfig] Bloom Circle version {Variant}")
        true

    # Move 2, Thorn Vine: a vine lashes out to the nearest enemy in front (12 m) and
    # roots them.
    #   A Vine          one enemy, 1 s
    #   B Lash          two enemies, 0.8 s each (low health)
    #   C Bramble       big version: one enemy, 1.5 s
    ThornVine(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        Most := if (Variant = 1) then 2 else 1
        Targets := NearestEnemies(Ctx, 1200.0 * Ctx.Power, 30.0, Most)
        if (Targets.Length = 0):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "No target", "Face an enemy within 12 m", false)
            return false
        Hold := if (Variant = 1) then 0.8 else if (Variant = 2) then 1.5 else 1.0
        for (Target : Targets):
            Spot := Target.GetTransform().Translation
            Ctx.Kit.FlyBeam(BloomCore, Ctx.Origin, Spot, 0.15, 150.0, 0.04)
            HitEnemy(Ctx, Target, 10.0)
            Ctx.Kit.Freeze(Target, Hold)
        Print("[Bloomfig] Thorn Vine version {Variant} rooted {Targets.Length}")
        true

    # Move 3, Pollen Burst: dusts enemies within 6 m for 5 s.
    #   A Puff          around you
    #   B Cloud         where you aim, up to 10 m away
    #   C Sneeze Storm  big version: 9 m around you and the dust also slows
    PollenBurst(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Center := if (Variant = 1) then AimPoint(Ctx, 1000.0) else Ctx.Feet
        BaseRadius := if (Variant = 2) then 900.0 else 600.0
        Radius := BaseRadius * Ctx.Power
        Ctx.Kit.Ring(BloomPetal, Center, 50.0, Radius, 0.5)
        Targets := Ctx.Kit.EnemiesInSphere(Ctx.Agent, Center + vector3{Z := 77.0}, Radius)
        Now := GetSimulationElapsedTime()
        var Inner:[agent]float = DustedUntil[Ctx.Agent] or map{}
        for (Target : Targets, TargetAgent := Target.GetAgent[]):
            HitEnemy(Ctx, Target, 5.0)
            if (Variant = 2):
                Ctx.Kit.Chill(Target)
            set Inner = ConcatenateMaps(Inner, map{TargetAgent => Now + 5.0})
        if (set DustedUntil[Ctx.Agent] = Inner) {}
        Print("[Bloomfig] Pollen Burst version {Variant} dusted {Targets.Length}")
        true

    # Ultimate, Grove: roots every enemy within 10 m for 1.5 s, heals you 30 and leaves a
    # healing grove for 5 s.
    #   A Spreading Roots   roots race out in rings
    #   B Far Grove         the grove grows where you aim
    #   C Ancient Grove     big version: 13 m and 2 s roots
    Grove(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Center := if (Variant = 1) then AimPoint(Ctx, 1500.0) else Ctx.Feet
        BaseRadius := if (Variant = 2) then 1300.0 else 1000.0
        Radius := BaseRadius * Ctx.Power
        Hold := if (Variant = 2) then 2.0 else 1.5
        for (Wave := 1..3):
            Ctx.Kit.Ring(BloomCore, Center, 50.0, Radius * (Wave * 1.0) / 3.0, 0.4)
            Sleep(0.12)
        Targets := Ctx.Kit.EnemiesInSphere(Ctx.Agent, Center + vector3{Z := 77.0}, Radius)
        for (Target : Targets):
            HitEnemy(Ctx, Target, 15.0)
            Ctx.Kit.Freeze(Target, Hold)
        Ctx.Character.Heal(30.0)
        spawn{ HealZone(Ctx, Center, Radius * 0.5, 3.0, 5.0) }
        Print("[Bloomfig] Grove version {Variant} rooted {Targets.Length}")
        true

    # Ascension: every 0.5 s a flower grows where you stand; for 4 s it heals teammates
    # within 2 m.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Healing flowers wherever you walk")
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= AscensionSeconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
            spawn{ Flower(Ctx, Feet) }
            Sleep(0.5)
        Print("[Bloomfig] Ascension ended")

    Flower(Ctx:move_context, Spot:vector3)<suspends>:void =
        Found := Ctx.Kit.PlaceOrb(BloomPetal, 0.3, Spot + vector3{Z := 15.0})
        HealZone(Ctx, Spot, 200.0, 1.5, 4.0)
        if (Orb := Found?):
            Orb.Remove()
