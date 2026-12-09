using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

HopCore<public>:color = MakeColorFromSRGBValues(168, 232, 106)

# Hopplum (Common, jumps): huge jumps, stomps and launch pads.
#   Passive   Spring Legs: every normal jump goes about 50% higher
#             (replaces "double jump": Verse cannot read a jump press in the air)
#   Move 1    Super Jump: 20 m jump, shockwave on landing
#   Move 2    Stomp: hit from above
#   Move 3    Bounce Pad: a launch pad for your team
#   Ultimate  Big Bounce: 40 m jump with a huge shockwave
#   Ascension Unlimited jumps for 8 s: in the air, the Move 2 key is an air hop with
#             no cooldown
#   Downside  Low damage in the air (60%)
hopplum<public> := class(element_fruit):
    FruitId<override>:string = "hopplum"
    DisplayName<override>:string = "Hopplum"
    CooldownSeconds<override>:float = 8.0
    Rarity<override>:fruit_rarity = fruit_rarity.common
    CoreColor<override>:color = HopCore
    Tagline<override>:string = "Jump 20 m and land with a shockwave"
    # Springy card: white to lime, deep green outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(250, 255, 240)
        PanelBottom := MakeColorFromSRGBValues(214, 244, 178)
        Stroke := MakeColorFromSRGBValues(40, 90, 30)
        Shadow := MakeColorFromSRGBValues(150, 210, 110)
        RingStart := MakeColorFromSRGBValues(240, 255, 210)
        RingFill := option{MakeColorFromSRGBValues(80, 170, 40)}
    MoveNames<override>:[]string = array{"Super Jump", "Stomp", "Bounce Pad", "Big Bounce"}
    MoveCooldowns<override>:[]float = array{8.0, 6.0, 12.0, 40.0}
    AscensionSeconds<override>:float = 8.0

    # Speeds in metres per second.
    SuperJumpSpeed:float = 26.0
    BigBounceSpeed:float = 36.0
    PadSpeed:float = 22.0
    AirDamage:float = 0.6
    # Jump height grows with the square of the take-off speed: 1.22 x speed = 1.5 x height.
    SpringBoost:float = 1.22

    var JumpSubscriptions:[agent]cancelable = map{}

    # --- Passive: Spring Legs ---------------------------------------------------------------

    OnEquipped<override>(Agent:agent):void =
        if (JumpSubscriptions[Agent]):
            return
        if (Character := Agent.GetFortCharacter[]):
            Subscription := Character.JumpedEvent().Subscribe(OnJumped)
            if (set JumpSubscriptions[Agent] = Subscription) {}

    OnUnequipped<override>(Agent:agent):void =
        if (Subscription := JumpSubscriptions[Agent]):
            Subscription.Cancel()
        var Kept:[agent]cancelable = map{}
        for (Owner -> Subscription : JumpSubscriptions, Owner <> Agent):
            if (set Kept[Owner] = Subscription) {}
        set JumpSubscriptions = Kept

    OnJumped(Character:fort_character):void =
        spawn{ Spring(Character) }

    # Measures the real jump for a moment, then carries it on, higher, on our own mover.
    Spring(Character:fort_character)<suspends>:void =
        Velocity := MeasureVelocity(Character, 0.05)
        if (Velocity.Z > 0.0):
            SetVelocity(Character, vector3{X := Velocity.X, Y := Velocity.Y, Z := Velocity.Z * SpringBoost})

    # --- Downside and Ascension -----------------------------------------------------------

    DamageBonus<override>(Agent:agent)<transacts>:float =
        if (Character := Agent.GetFortCharacter[], not Character.IsOnGround[]) then AirDamage else 1.0

    SkipsCooldown<override>(Agent:agent, Slot:int)<transacts>:logic =
        if (Slot = MoveSlot2, IsAscended(Agent)?) then true else false

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return SuperJump(Ctx)
        if (Slot = MoveSlot2):
            if (IsAscended(Ctx.Agent)?, Ctx.InAir?):
                return AirHop(Ctx)
            return Stomp(Ctx)
        if (Slot = MoveSlot3):
            return BouncePad(Ctx)
        BigBounce(Ctx)

    # Ring and damage where Character lands.
    LandingShockwave(Ctx:move_context, Radius:float, BaseDamage:float, UpSpeed:float, Double:logic):[]agent =
        Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
        Ctx.Kit.Ring(HopCore, Feet, 50.0, Radius, 0.4)
        Ctx.Kit.DustAt(Feet)
        if (Double?):
            Ctx.Kit.Ring(Starwhite, Feet, 50.0, Radius * 1.4, 0.6)
        LaunchAround(Ctx, Feet, Radius, BaseDamage, UpSpeed, array{})

    # Move 1, Super Jump: about 20 m up, a shockwave when you land.
    #   A Spring        straight up
    #   B Long Jump     up and far forward (low health)
    #   C Air Boost     in the air: a smaller second jump
    SuperJump(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        K.Ring(HopCore, Ctx.Feet, 120.0, 30.0, 0.2)
        Up := SuperJumpSpeed * Ctx.Power
        if (Variant = 0):
            K.Launch(Ctx.Character, vector3{}, Up)
        else if (Variant = 1):
            K.Launch(Ctx.Character, Ctx.Forward * 14.0, Up * 0.8)
        else:
            K.Launch(Ctx.Character, Ctx.Forward * 4.0, Up * 0.6)
        spawn{ LandLater(Ctx, 400.0, 15.0) }
        Print("[Hopplum] Super Jump version {Variant}")
        true

    LandLater(Ctx:move_context, Radius:float, BaseDamage:float)<suspends>:void =
        Landed := WaitForLanding(Ctx.Character, 6.0)
        if (Landed?):
            LandingShockwave(Ctx, Radius * Ctx.Power, BaseDamage, 8.0, false)

    # Move 2, Stomp: on the ground you hop first, then slam down.
    #   A Stomp         one slam, 4 m shockwave
    #   B Triple Stomp  three small bounces and slams (low health)
    #   C Crater        big version: one slam with a 7 m shockwave
    Stomp(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        Slams := if (Variant = 1) then 3 else 1
        var Hits:int = 0
        for (Slam := 1..Slams):
            if (Ctx.Character.IsOnGround[]):
                Hop := if (Variant = 1) then 7.0 else 10.0
                Ctx.Kit.Launch(Ctx.Character, vector3{}, Hop)
                Sleep(0.35)
            Begin := GetSimulationElapsedTime()
            loop:
                if (Ctx.Character.IsOnGround[]):
                    break
                if (not Ctx.Character.IsActive[]):
                    break
                if (GetSimulationElapsedTime() - Begin > 2.0):
                    break
                SetVelocity(Ctx.Character, vector3{Z := -35.0})
                Sleep(0.05)
            Radius := if (Variant = 2) then 700.0 else if (Variant = 1) then 300.0 else 400.0
            SlamDamage := if (Variant = 1) then 12.0 else 30.0
            Big := if (Variant = 2) then true else false
            Hit := LandingShockwave(Ctx, Radius * Ctx.Power, SlamDamage, 9.0, Big)
            set Hits += Hit.Length
        Print("[Hopplum] Stomp version {Variant}, {Hits} hits")
        true

    # Ascension air hop: another jump in mid-air.
    AirHop(Ctx:move_context)<suspends>:logic =
        Ctx.Kit.Launch(Ctx.Character, Ctx.Forward * 4.0, 14.0)
        Ctx.Kit.Ring(HopCore, Ctx.Feet, 120.0, 30.0, 0.2)
        true

    # Move 3, Bounce Pad: a pad for 8 s that throws you and your team high up.
    #   A Pad           at your feet
    #   B Thrown Pad    6 m in front of you
    #   C Twin Pads     big version: two pads, left and right in front of you
    BouncePad(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        var Spots:[]vector3 = array{Ctx.Feet}
        if (Variant = 1):
            set Spots = array{Ctx.Feet + Ctx.Forward * 600.0}
        else if (Variant = 2):
            Right := RotateYaw(Ctx.Forward, 90.0)
            set Spots = array{Ctx.Feet + Ctx.Forward * 400.0 + Right * 250.0, Ctx.Feet + Ctx.Forward * 400.0 - Right * 250.0}
        for (Spot : Spots):
            Ctx.Kit.RaiseProp(Ctx.Kit.BouncePads, Spot, FacingYaw(Ctx.Forward), 40.0, 0.15, 8.0)
            spawn{ PadLife(Ctx, Spot, 8.0) }
        Print("[Hopplum] Bounce Pad version {Variant}")
        true

    PadLife(Ctx:move_context, Spot:vector3, Seconds:float)<suspends>:void =
        K := Ctx.Kit
        Begin := GetSimulationElapsedTime()
        var LastBounce:[agent]float = map{}
        loop:
            Now := GetSimulationElapsedTime()
            if (Now - Begin >= Seconds):
                break
            Friends := K.GetAllies(Ctx.Agent)
            for (Friend : Friends, FriendAgent := Friend.GetAgent[]):
                Feet := Friend.GetTransform().Translation - vector3{Z := 77.0}
                Flat := Sqrt((Feet.X - Spot.X) * (Feet.X - Spot.X) + (Feet.Y - Spot.Y) * (Feet.Y - Spot.Y))
                LastTime := LastBounce[FriendAgent] or -10.0
                if (Flat < 130.0, Abs(Feet.Z - Spot.Z) < 150.0, Now - LastTime > 0.8):
                    K.Launch(Friend, vector3{}, PadSpeed)
                    K.Ring(HopCore, Spot, 120.0, 30.0, 0.2)
                    if (set LastBounce[FriendAgent] = Now) {}
            Sleep(0.1)

    # Ultimate, Big Bounce: about 40 m up, then a 10 m shockwave on landing.
    #   A Skyward       straight up
    #   B Arc           towards where you aim
    #   C Meteor        big version: the shockwave rings twice and throws harder
    BigBounce(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        K.Ring(HopCore, Ctx.Feet, 50.0, 400.0, 0.3)
        Up := BigBounceSpeed * Ctx.Power
        if (Variant = 1):
            Goal := AimPoint(Ctx, 3000.0)
            Gap := vector3{X := Goal.X - Ctx.Feet.X, Y := Goal.Y - Ctx.Feet.Y, Z := 0.0}
            # A 40 m jump lasts about 4 s in the air.
            K.Launch(Ctx.Character, Gap / 400.0, Up)
        else:
            K.Launch(Ctx.Character, vector3{}, Up)
        Landed := WaitForLanding(Ctx.Character, 10.0)
        if (Landed?):
            Throw := if (Variant = 2) then 18.0 else 14.0
            Big := if (Variant = 2) then true else false
            Hit := LandingShockwave(Ctx, 1000.0 * Ctx.Power, 50.0, Throw, Big)
            Print("[Hopplum] Big Bounce version {Variant} hit {Hit.Length}")
        true

    # Ascension: 8 s of air hops (RunMove sends Move 2 in the air to AirHop, and
    # SkipsCooldown lets it fire every time).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Unlimited jumps: use Move 2 in the air")
        Ctx.Kit.Ring(HopCore, Ctx.Feet, 50.0, 500.0, 0.5)
        Sleep(AscensionSeconds)
        Print("[Hopplum] Ascension ended")
