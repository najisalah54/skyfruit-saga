using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

BlinkCore<public>:color = MakeColorFromSRGBValues(89, 225, 255)

# Blink Guava (Common, teleport): short blinks with charges.
#   Passive   Brief protection after a blink (0.5 s untouchable)
#   Move 1    Blink: teleport 10 m, 2 charges (each charge comes back after 6 s)
#   Move 2    Blink Strike: blink to a target and hit
#   Move 3    Blink Bomb: blink and leave an explosion
#   Ultimate  Blink Barrage: 5 blinks through enemies
#   Ascension 5 charges for 12 s, every blink leaves a small explosion
#   Downside  You can blink into danger (there is no check for what waits there)
blink_guava<public> := class(element_fruit):
    FruitId<override>:string = "blink_guava"
    DisplayName<override>:string = "Blink Guava"
    # Blink itself is limited by charges, not by the cooldown ring.
    CooldownSeconds<override>:float = 0.5
    Rarity<override>:fruit_rarity = fruit_rarity.common
    CoreColor<override>:color = BlinkCore
    Tagline<override>:string = "Blink 10 m, two charges"
    # Sparkle card: white to guava pink, deep teal outline, cyan ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(250, 254, 255)
        PanelBottom := MakeColorFromSRGBValues(255, 206, 214)
        Stroke := MakeColorFromSRGBValues(20, 70, 96)
        Shadow := MakeColorFromSRGBValues(150, 210, 230)
        RingStart := MakeColorFromSRGBValues(220, 250, 255)
        RingFill := option{MakeColorFromSRGBValues(20, 160, 200)}
    MoveNames<override>:[]string = array{"Blink", "Blink Strike", "Blink Bomb", "Blink Barrage"}
    MoveCooldowns<override>:[]float = array{0.5, 8.0, 10.0, 40.0}
    AscensionSeconds<override>:float = 12.0

    BlinkReach:float = 1000.0
    RechargeSeconds:float = 6.0

    # When each spent charge comes back.
    var Recharging:[agent][]float = map{}

    # --- Charges --------------------------------------------------------------------------

    MaxCharges(Agent:agent)<transacts>:int =
        if (IsAscended(Agent)?) then 5 else 2

    ChargesLeft(Agent:agent)<transacts>:int =
        Now := GetSimulationElapsedTime()
        Spent := Recharging[Agent] or array{}
        Busy := for (Time : Spent, Time > Now):
            Time
        Max(0, MaxCharges(Agent) - Busy.Length)

    SpendCharge(Agent:agent):void =
        Now := GetSimulationElapsedTime()
        Spent := Recharging[Agent] or array{}
        Busy := for (Time : Spent, Time > Now):
            Time
        Back := Now + RechargeSeconds * StarCooldownMultiplier(GetStarLevel(Agent))
        if (set Recharging[Agent] = Busy + array{Back}) {}

    # --- Blinking ---------------------------------------------------------------------------

    # Teleports along Dir, trying the full distance first and then shorter ones when
    # the spot is blocked. Returns where the character ended up, or false.
    BlinkTo(Ctx:move_context, Dir:vector3, Reach:float)<suspends>:?vector3 =
        K := Ctx.Kit
        From := Ctx.Character.GetTransform().Translation
        var Landed:?vector3 = false
        for (Share : array{1.0, 0.75, 0.5}, not Landed?):
            Try := From + Dir * (Reach * Share)
            if (Ctx.Character.TeleportTo[Try, FacingYaw(Ctx.Forward)]):
                set Landed = option{Try}
        if (Dest := Landed?):
            K.Ring(BlinkCore, From - vector3{Z := 77.0}, 150.0, 20.0, 0.25)
            K.Ring(BlinkCore, Dest - vector3{Z := 77.0}, 20.0, 200.0, 0.3)
            spawn{ K.FlyOrb(BlinkCore, 1.2, From, From, 0.25, 0.0) }
            spawn{ Protect(Ctx.Character) }
            if (IsAscended(Ctx.Agent)?):
                K.Ring(Starwhite, From - vector3{Z := 77.0}, 30.0, 250.0, 0.3)
                HitInSphere(Ctx, From, 250.0, 15.0, array{})
        Landed

    # The passive: half a second without damage after every blink.
    Protect(Character:fort_character)<suspends>:void =
        Character.SetVulnerability(false)
        Sleep(0.5)
        Character.SetVulnerability(true)

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return Blink(Ctx)
        if (Slot = MoveSlot2):
            return BlinkStrike(Ctx)
        if (Slot = MoveSlot3):
            return BlinkBomb(Ctx)
        BlinkBarrage(Ctx)

    # Move 1, Blink: 10 m (12 m at ★2), uses a charge.
    #   A Forward       where you look, up or down included
    #   B Retreat       10 m backwards (low health)
    #   C Air Blink     in the air: level, straight ahead
    Blink(Ctx:move_context)<suspends>:logic =
        if (ChargesLeft(Ctx.Agent) <= 0):
            Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "No blink charges", "A charge comes back every {RechargeSeconds} s", false)
            return false
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        Dir := if (Variant = 0) then Ctx.Aim else if (Variant = 1) then Ctx.Forward * -1.0 else Ctx.Forward
        Landed := BlinkTo(Ctx, Dir, BlinkReach * Ctx.Power)
        if (Landed?):
            SpendCharge(Ctx.Agent)
            Print("[BlinkGuava] Blink version {Variant}, {ChargesLeft(Ctx.Agent)} charges left")
            return true
        Print("[BlinkGuava] Blink blocked")
        false

    # Move 2, Blink Strike: blink to the nearest enemy in front within 15 m and hit.
    #   A Face Strike   appear in front of them
    #   B Back Strike   appear behind them (low health: harder to hit back)
    #   C Uppercut      big version: the hit knocks them up
    BlinkStrike(Ctx:move_context)<suspends>:logic =
        Found := NearestInFront(Ctx, 1500.0 * Ctx.Power, 30.0)
        if (Target := Found?):
            Variant := PickVariant(Ctx, 3, -1, 1, 2)
            Spot := Target.GetTransform().Translation
            Toward := FlatDirection(Spot - Ctx.Origin)
            Dest := if (Variant = 1) then Spot + Toward * 150.0 else Spot - Toward * 150.0
            From := Ctx.Origin
            if (Ctx.Character.TeleportTo[Dest, FacingYaw(Spot - Dest)]):
                Ctx.Kit.Ring(BlinkCore, From - vector3{Z := 77.0}, 150.0, 20.0, 0.25)
                spawn{ Protect(Ctx.Character) }
                HitEnemy(Ctx, Target, 30.0)
                if (Variant = 2):
                    Ctx.Kit.Launch(Target, Toward * 3.0, 14.0)
                Print("[BlinkGuava] Blink Strike version {Variant}")
                return true
        Ctx.Kit.PowerManager.Refuse(Ctx.Agent, "No target", "Face an enemy within 15 m", false)
        false

    # Move 3, Blink Bomb: blink 8 m; 0.5 s later the spot you left explodes.
    #   A Forward       blink forward
    #   B Backward      blink back, the bomb stays between you and them (low health)
    #   C Twin Bombs    big version: blink sideways, bombs at both ends
    BlinkBomb(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        Start := Ctx.Origin
        Dir := if (Variant = 0) then Ctx.Forward else if (Variant = 1) then Ctx.Forward * -1.0 else RotateYaw(Ctx.Forward, 90.0)
        Landed := BlinkTo(Ctx, Dir, 800.0)
        if (Dest := Landed?):
            spawn{ Bomb(Ctx, Start) }
            if (Variant = 2):
                spawn{ Bomb(Ctx, Dest + Dir * 300.0) }
            Print("[BlinkGuava] Blink Bomb version {Variant}")
            return true
        false

    Bomb(Ctx:move_context, Spot:vector3)<suspends>:void =
        Found := Ctx.Kit.PlaceOrb(BlinkCore, 0.5, Spot)
        Sleep(0.5)
        if (Orb := Found?):
            Orb.Remove()
        Ctx.Kit.Ring(BlinkCore, Spot - vector3{Z := 77.0}, 50.0, 350.0, 0.3)
        Ctx.Kit.DustAt(Spot - vector3{Z := 77.0})
        LaunchAround(Ctx, Spot, 350.0 * Ctx.Power, 35.0, 6.0, array{})

    # Ultimate, Blink Barrage: 5 blinks through the enemies in front (within 20 m),
    # hitting each; spare blinks go to random spots around.
    #   A Chain         nearest first
    #   B Star          criss-crosses through the group
    #   C Finale        big version: ends with an explosion where you land
    BlinkBarrage(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        Targets := NearestEnemies(Ctx, 2000.0 * Ctx.Power, 45.0, 5)
        var Order:[]fort_character = Targets
        if (Variant = 1, Targets.Length >= 3):
            set Order = for (Index := 0..(Targets.Length - 1), Target := Targets[Mod[Index * 2, Targets.Length]]):
                Target
        var Done:int = 0
        for (Target : Order, Target.IsActive[]):
            Spot := Target.GetTransform().Translation
            Through := FlatDirection(Spot - Ctx.Character.GetTransform().Translation)
            if (Ctx.Character.TeleportTo[Spot + Through * 200.0, FacingYaw(Through)]):
                Ctx.Kit.Ring(BlinkCore, Spot - vector3{Z := 77.0}, 20.0, 200.0, 0.25)
                HitEnemy(Ctx, Target, 25.0)
                set Done += 1
            Sleep(0.2)
        for (Spare := Done..4):
            BlinkTo(Ctx, RotateYaw(Ctx.Forward, Spare * 72.0), 500.0)
            Sleep(0.2)
        if (Variant = 2):
            Here := Ctx.Character.GetTransform().Translation
            Ctx.Kit.Ring(Starwhite, Here - vector3{Z := 77.0}, 50.0, 500.0, 0.4)
            LaunchAround(Ctx, Here, 500.0, 20.0, 10.0, array{})
        Print("[BlinkGuava] Blink Barrage version {Variant} hit {Done}")
        true

    # Ascension: 5 charges and an explosion at every blink (MaxCharges and BlinkTo check
    # IsAscended).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "5 blink charges, every blink explodes")
        Ctx.Kit.Ring(BlinkCore, Ctx.Feet, 50.0, 500.0, 0.5)
        Sleep(AscensionSeconds)
        Print("[BlinkGuava] Ascension ended")
