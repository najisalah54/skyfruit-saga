using { /Fortnite.com/Characters }
using { /Fortnite.com/Game }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

TankCore<public>:color = MakeColorFromSRGBValues(255, 150, 40)

# Tankerine (Uncommon, tank): a thick orange peel that soaks up hits.
#   Passive   30% less damage taken (the difference comes back as health right after the hit)
#   Move 1    Peel Bash: a short shield bash that shoves
#   Move 2    Rind Guard: gain shield
#   Move 3    Taunt Roar: pulls enemies toward you and marks them
#   Ultimate  Citadel Drop: jump and crash down, big area hit
#   Ascension Fortress: 60% less damage taken, no knockback, team shield for 10 s
#   Downside  Slower movement (HeavyModulator, renewed every 4 s)
#
# Verse cannot make a boss pick a target, so "taunt bosses" is Taunt Roar pulling and
# marking enemies. If bosses are Verse NPCs later, their AI can read the mark.
tankerine<public> := class(element_fruit):
    FruitId<override>:string = "tankerine"
    DisplayName<override>:string = "Tankerine"
    CooldownSeconds<override>:float = 7.0
    Rarity<override>:fruit_rarity = fruit_rarity.uncommon
    CoreColor<override>:color = TankCore
    Tagline<override>:string = "Take the hits so your team doesn't"
    # Peel card: cream to tangerine, deep brown outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 248, 232)
        PanelBottom := MakeColorFromSRGBValues(255, 200, 130)
        Stroke := MakeColorFromSRGBValues(80, 36, 6)
        Shadow := MakeColorFromSRGBValues(220, 150, 80)
        RingStart := MakeColorFromSRGBValues(255, 230, 170)
        RingFill := option{TankCore}
    MoveNames<override>:[]string = array{"Peel Bash", "Rind Guard", "Taunt Roar", "Citadel Drop"}
    MoveCooldowns<override>:[]float = array{7.0, 12.0, 14.0, 45.0}

    Armor:float = 0.3
    FortressArmor:float = 0.6

    var Watching:[agent]logic = map{}
    var DamageSubscriptions:[agent]cancelable = map{}

    # --- Passive and downside -------------------------------------------------------------

    OnEquipped<override>(Agent:agent):void =
        if (Watching[Agent]?):
            return
        if (set Watching[Agent] = true) {}
        spawn{ HeavyLoop(Agent) }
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

    HeavyLoop(Agent:agent)<suspends>:void =
        loop:
            if (not Watching[Agent]?):
                break
            if (K := Kit?):
                K.HeavyModulator.Activate(Agent)
            Sleep(4.0)

    # Armor: gives back 30% (60% in Fortress) of every hit as health. A hit that kills
    # you is not undone: Verse only hears about damage after it happened. Untested.
    OnDamaged(Result:damage_result):void =
        if (Character := fort_character[Result.Target], Agent := Character.GetAgent[], Character.IsActive[]):
            Share := if (IsAscended(Agent)?) then FortressArmor else Armor
            RefundDamage(Character, Result.Amount * Share)

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return PeelBash(Ctx)
        if (Slot = MoveSlot2):
            return RindGuard(Ctx)
        if (Slot = MoveSlot3):
            return TauntRoar(Ctx)
        CitadelDrop(Ctx)

    # Move 1, Peel Bash: a 3.5 m, 90° bash, 25 damage, shoves 8 m/s.
    #   A Bash          one bash
    #   B Double Bash   combo step 2+: a second bash 0.3 s later
    #   C Ground Pound  in the air: slam down, hit all around you instead
    PeelBash(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, -1, -1)
        K := Ctx.Kit
        if (Variant = 2):
            K.Launch(Ctx.Character, vector3{}, -25.0)
            WaitForLanding(Ctx.Character, 1.5)
            Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
            K.Ring(TankCore, Feet, 40.0, 400.0 * Ctx.Power, 0.3)
            K.DustAt(Feet)
            Hit := LaunchAround(Ctx, Feet, 400.0 * Ctx.Power, 25.0, 8.0, array{})
            Print("[Tankerine] Peel Bash ground pound hit {Hit.Length}")
            return true
        Swings := if (Variant = 1 or Ctx.ComboStep >= 2) then 2 else 1
        var Total:int = 0
        for (Index := 1..Swings):
            if (Index > 1):
                Sleep(0.3)
            Origin := Ctx.Character.GetTransform().Translation
            Targets := K.EnemiesInCone(Ctx.Agent, Origin, Ctx.Forward, 350.0 * Ctx.Power, 45.0)
            K.Ring(TankCore, Origin + Ctx.Forward * 150.0 - vector3{Z := 40.0}, 30.0, 220.0, 0.2)
            for (Target : Targets):
                HitEnemy(Ctx, Target, 25.0)
                K.Launch(Target, Ctx.Forward * 8.0, 3.0)
            set Total += Targets.Length
        Print("[Tankerine] Peel Bash version {Variant} hit {Total}")
        true

    # Move 2, Rind Guard: shield up.
    #   A Rind          +40 shield for you
    #   B Shared Rind   +25 shield for you and teammates within 6 m
    #   C Last Stand    at low health: +40 shield and 30 health
    RindGuard(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        K := Ctx.Kit
        K.Ring(TankCore, Ctx.Feet, 50.0, 250.0, 0.4)
        if (Variant = 1):
            var Count:int = 0
            Group1 := K.GetAllies(Ctx.Agent)
            for (Friend : Group1, Distance(Friend.GetTransform().Translation, Ctx.Origin) <= 600.0):
                AddShield(Friend, 25.0)
                set Count += 1
            K.Ring(TankCore, Ctx.Feet, 50.0, 600.0, 0.5)
            Print("[Tankerine] Rind Guard shared with {Count}")
            return true
        AddShield(Ctx.Character, 40.0)
        if (Variant = 2):
            Ctx.Character.Heal(30.0)
        Print("[Tankerine] Rind Guard version {Variant}")
        true

    AddShield(Character:fort_character, Amount:float):void =
        Room := Character.GetMaxShield() - Character.GetShield()
        Added := if (Amount < Room) then Amount else Room
        if (Added > 0.0):
            Character.SetShield(Character.GetShield() + Added)

    # Move 3, Taunt Roar: enemies within 8 m are pulled 4 m toward you, take 10 damage
    # and are marked on the map for 6 s.
    #   A Roar          8 m
    #   B Bellow        12 m (big version)
    #   C Challenge     combo step 2+: only the nearest enemy in front, pulled all the way
    TauntRoar(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        K := Ctx.Kit
        if (Variant = 2 or Ctx.ComboStep >= 2):
            Nearest2 := NearestInFront(Ctx, 1500.0 * Ctx.Power, 30.0)
            if (Target := Nearest2?):
                Spot := Target.GetTransform().Translation
                K.FlyBeam(TankCore, Ctx.Origin, Spot, 0.2, 150.0, 0.06)
                Pull := FlatDirection(Ctx.Origin - Spot) * 14.0
                K.Launch(Target, Pull, 4.0)
                HitEnemy(Ctx, Target, 10.0)
                K.Track(K.Marks, Target, 6.0)
                Print("[Tankerine] Challenge")
                return true
            Notify(Ctx, "No enemy in front")
            return false
        Radius := if (Variant = 1) then 1200.0 else 800.0
        K.Ring(TankCore, Ctx.Feet, 50.0, Radius, 0.5)
        Targets := K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, Radius)
        for (Target : Targets):
            Spot := Target.GetTransform().Translation
            K.Launch(Target, FlatDirection(Ctx.Origin - Spot) * 8.0, 3.0)
            HitEnemy(Ctx, Target, 10.0)
            K.Track(K.Marks, Target, 6.0)
        Print("[Tankerine] Taunt Roar version {Variant} pulled {Targets.Length}")
        true

    # Ultimate, Citadel Drop: jump 6 m up, crash down: 8 m area, 55 damage, throws enemies.
    #   A Drop          one crash
    #   B Aftershock    a second, smaller ring 0.6 s later
    #   C Wall Drop     big version: also raises 4 walls around the crash for 5 s
    CitadelDrop(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        K.Launch(Ctx.Character, Ctx.Forward * 3.0, 15.0)
        Sleep(0.45)
        K.Launch(Ctx.Character, vector3{}, -35.0)
        WaitForLanding(Ctx.Character, 2.0)
        Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
        Radius := 800.0 * Ctx.Power
        K.Ring(TankCore, Feet, 50.0, Radius, 0.45)
        K.DustAt(Feet)
        var Hit:[]agent = LaunchAround(Ctx, Feet, Radius, 55.0, 12.0, array{})
        if (Variant = 1):
            Sleep(0.6)
            K.Ring(TankCore, Feet, 50.0, Radius * 0.6, 0.35)
            Second := LaunchAround(Ctx, Feet, Radius * 0.6, 20.0, 8.0, array{})
            set Hit = Hit + Second
        if (Variant = 2):
            for (Side := 0..3):
                Yaw := Side * 90.0
                Dir := RotateYaw(vector3{X := 1.0}, Yaw)
                K.RaiseProp(K.Walls, Feet + Dir * (Radius * 0.5), FacingYaw(Dir), 400.0, 0.25, 5.0)
        Print("[Tankerine] Citadel Drop version {Variant}, {Hit.Length} hits")
        true

    # Ascension, Fortress: 60% armor (OnDamaged), no knockback (horizontal speed is held
    # at your own run speed), and +15 shield every 2 s for teammates within 10 m.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Fortress: armor up, team shield")
        K := Ctx.Kit
        K.Ring(TankCore, Ctx.Feet, 50.0, 1000.0, 0.6)
        Begin := GetSimulationElapsedTime()
        var NextShield:float = 0.0
        loop:
            Now := GetSimulationElapsedTime()
            if (Now - Begin >= AscensionSeconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            # No knockback: clamp horizontal speed to normal sprint speed (about 6 m/s).
            Velocity := Ctx.Character.GetLinearVelocity()
            Flat := vector3{X := Velocity.X, Y := Velocity.Y}
            Speed := Flat.Length()
            if (Speed > 7.0):
                Held := Flat * (6.0 / Speed)
                Ctx.Character.SetLinearVelocity(vector3{X := Held.X, Y := Held.Y, Z := Velocity.Z})
            if (Now >= NextShield):
                Center := Ctx.Character.GetTransform().Translation
                Group3 := K.GetAllies(Ctx.Agent)
                for (Friend : Group3, Distance(Friend.GetTransform().Translation, Center) <= 1000.0):
                    AddShield(Friend, 15.0)
                set NextShield = Now + 2.0
            Sleep(0.05)
        Print("[Tankerine] Fortress ended")
