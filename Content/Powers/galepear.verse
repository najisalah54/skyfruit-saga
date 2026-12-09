using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

GaleCore<public>:color = MakeColorFromSRGBValues(127, 232, 224)

# Galepear (Legendary, wind): big jumps, gliding and gusts of wind.
#   Passive   No fall damage
#   Move 1    Updraft: 15 m jump, then glide
#   Move 2    Gust: cone that knocks enemies back
#   Move 3    Cyclone Spin: pull nearby enemies in and hit them
#   Ultimate  Skyfall Dive: dive from height with a big shockwave
#   Ascension Wind Wings: 12 s faster gliding, a shockwave on every landing
#   Downside  Low damage
galepear<public> := class(element_fruit):
    FruitId<override>:string = "galepear"
    DisplayName<override>:string = "Galepear"
    CooldownSeconds<override>:float = 8.0
    Rarity<override>:fruit_rarity = fruit_rarity.legendary
    CoreColor<override>:color = GaleCore
    Tagline<override>:string = "Leap 15 m and glide on the wind"
    # Breezy card: white to pale teal, deep teal outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(246, 255, 253)
        PanelBottom := MakeColorFromSRGBValues(186, 240, 232)
        Stroke := MakeColorFromSRGBValues(22, 92, 96)
        Shadow := MakeColorFromSRGBValues(120, 200, 196)
        RingStart := MakeColorFromSRGBValues(230, 255, 250)
        RingFill := option{MakeColorFromSRGBValues(30, 150, 150)}
    MoveNames<override>:[]string = array{"Updraft", "Gust", "Cyclone Spin", "Skyfall Dive"}
    MoveCooldowns<override>:[]float = array{8.0, 7.0, 10.0, 40.0}
    AscensionSeconds<override>:float = 12.0

    # Speeds in metres per second.
    UpdraftSpeed:float = 22.0
    GlideFall:float = 3.0
    GlideDrift:float = 8.0
    WingsDrift:float = 14.0
    # Falling faster than this turns the passive on until you land.
    SafeFallSpeed:float = 12.0

    var Watching:[agent]logic = map{}

    # --- Passive: no fall damage ---------------------------------------------------------

    OnEquipped<override>(Agent:agent):void =
        if (Watching[Agent]?):
            return
        if (set Watching[Agent] = true) {}
        spawn{ FallGuard(Agent) }

    OnUnequipped<override>(Agent:agent):void =
        if (set Watching[Agent] = false) {}
        if (Character := Agent.GetFortCharacter[]):
            Character.SetVulnerability(true)

    # Verse cannot switch fall damage off, so while you fall fast the character is made
    # invulnerable until just after landing. Side effect: hits during a fast fall do no
    # damage either. Untested.
    FallGuard(Agent:agent)<suspends>:void =
        var Guarding:logic = false
        var LastHeight:float = 0.0
        loop:
            if (not Watching[Agent]?):
                break
            if (Character := Agent.GetFortCharacter[], Character.IsActive[]):
                # Real falling speed, from how far the character dropped since last time.
                Height := Character.GetTransform().Translation.Z
                Vertical := if (LastHeight = 0.0) then 0.0 else (Height - LastHeight) / 5.0
                set LastHeight = Height
                if (Vertical < -SafeFallSpeed, not Guarding?):
                    Character.SetVulnerability(false)
                    set Guarding = true
                else if (Guarding?, Character.IsOnGround[]):
                    Sleep(0.2)
                    Character.SetVulnerability(true)
                    set Guarding = false
            Sleep(0.05)

    # --- Moves --------------------------------------------------------------------------

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return Updraft(Ctx)
        if (Slot = MoveSlot2):
            return Gust(Ctx)
        if (Slot = MoveSlot3):
            return CycloneSpin(Ctx)
        SkyfallDive(Ctx)

    # Slows the fall to a glide and drifts where the camera looks, until landing.
    Glide(Character:fort_character, Seconds:float, Agent:agent)<suspends>:void =
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= Seconds):
                break
            if (not Character.IsActive[]):
                break
            if (Character.IsOnGround[]):
                break
            Velocity := GetVelocity(Character)
            # At or past the top of the jump: hold a slow, steady fall.
            if (Velocity.Z <= 0.0):
                Drift := if (IsAscended(Agent)?) then WingsDrift else GlideDrift
                Look := FlatDirection(Character.GetViewRotation().GetLocalForward())
                SetFlightVelocity(Character, Look * Drift + vector3{Z := -GlideFall})
            Sleep(0.1)

    # Move 1, Updraft: about 15 m up (more at ★2), then a glide of up to 8 s.
    #   A Spiral Rise   straight up in a spiral of wind
    #   B Leap          up and forward (low health: away from trouble)
    #   C Air Lift      in the air: a second, smaller updraft
    Updraft(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        K.Ring(GaleCore, Ctx.Feet, 50.0, 350.0, 0.3)
        Up := UpdraftSpeed * Ctx.Power
        if (Variant = 0):
            K.Launch(Ctx.Character, vector3{}, Up)
        else if (Variant = 1):
            K.Launch(Ctx.Character, Ctx.Forward * 9.0, Up * 0.85)
        else:
            K.Launch(Ctx.Character, Ctx.Forward * 4.0, Up * 0.6)
        spawn{ RiseThenGlide(Ctx) }
        Print("[Galepear] Updraft version {Variant}")
        true

    RiseThenGlide(Ctx:move_context)<suspends>:void =
        # Wait for the top of the jump: vertical speed turns negative.
        Begin := GetSimulationElapsedTime()
        loop:
            Vertical := GetVelocity(Ctx.Character).Z
            if (Vertical <= 0.0):
                break
            if (GetSimulationElapsedTime() - Begin > 3.0):
                break
            Sleep(0.05)
        Glide(Ctx.Character, 8.0, Ctx.Agent)

    # Move 2, Gust: knocks enemies back. Low damage, strong push.
    #   A Palm Push     narrow and long: 25° cone, 10 m
    #   B Spin Kick     wind all around you, 5 m (low health)
    #   C Sweep         wide: 60° cone, 7 m (3rd combo hit)
    Gust(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        var Targets:[]fort_character = array{}
        if (Variant = 1):
            set Targets = K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, 500.0 * Ctx.Power)
            K.Ring(GaleCore, Ctx.Feet, 50.0, 500.0 * Ctx.Power, 0.3)
        else:
            Reach := if (Variant = 0) then 1000.0 * Ctx.Power else 700.0 * Ctx.Power
            HalfAngle := if (Variant = 0) then 12.5 else 30.0
            set Targets = K.EnemiesInCone(Ctx.Agent, Ctx.Origin, Ctx.Forward, Reach, HalfAngle)
            for (Side : array{-HalfAngle, 0.0, HalfAngle}):
                Dir := RotateYaw(Ctx.Forward, Side)
                spawn{ K.FlyBeam(GaleCore, Ctx.Origin + Dir * 60.0, Ctx.Origin + Dir * Reach, 0.25, 150.0, 0.04) }
        for (Target : Targets):
            HitEnemy(Ctx, Target, 10.0)
            Away := FlatDirection(Target.GetTransform().Translation - Ctx.Origin)
            K.Launch(Target, Away * 15.0, 5.0)
        Print("[Galepear] Gust version {Variant} pushed {Targets.Length}")
        true

    # Move 3, Cyclone Spin: pulls enemies within 8 m in, then hits them.
    #   A Vortex        one strong pull and one hit
    #   B Whirl         three short pulls, a small hit each (low health)
    #   C Twister       in the air: pulls enemies up to you
    CycloneSpin(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        Reach := 800.0 * Ctx.Power
        Pulls := if (Variant = 1) then 3 else 1
        var Hits:int = 0
        for (Pull := 1..Pulls):
            K.Ring(GaleCore, Ctx.Feet, Reach, 80.0, 0.35)
            Targets := K.EnemiesInSphere(Ctx.Agent, Ctx.Origin, Reach)
            for (Target : Targets):
                Toward := FlatDirection(Ctx.Origin - Target.GetTransform().Translation)
                Lift := if (Variant = 2) then 12.0 else 3.0
                K.Launch(Target, Toward * 12.0, Lift)
            Sleep(0.35)
            PullDamage := if (Variant = 1) then 6.0 else 14.0
            Hit := HitInSphere(Ctx, Ctx.Origin, 300.0, PullDamage, array{})
            set Hits += Hit.Length
        Print("[Galepear] Cyclone Spin version {Variant}, {Hits} hits")
        true

    # Ultimate, Skyfall Dive: from the ground you first shoot up, then dive down and
    # land with a 8 m shockwave.
    #   A Straight Dive straight down
    #   B Strafe Dive   down at an angle towards where you aim
    #   C Air Dive      big version: already in the air, dive at once with a double ring
    SkyfallDive(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, -1, -1)
        K := Ctx.Kit
        if (not Ctx.InAir?):
            K.Launch(Ctx.Character, vector3{}, 26.0)
            Sleep(0.8)
        Target := AimPoint(Ctx, 1500.0)
        Begin := GetSimulationElapsedTime()
        loop:
            if (Ctx.Character.IsOnGround[]):
                break
            if (not Ctx.Character.IsActive[]):
                break
            if (GetSimulationElapsedTime() - Begin > 3.0):
                break
            Here := Ctx.Character.GetTransform().Translation
            Side := if (Variant = 1) then FlatDirection(Target - Here) * 12.0 else vector3{}
            SetVelocity(Ctx.Character, Side + vector3{Z := -40.0})
            Sleep(0.05)
        Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
        Radius := 800.0 * Ctx.Power
        K.Ring(GaleCore, Feet, 50.0, Radius, 0.5)
        K.DustAt(Feet)
        if (Variant = 2):
            K.Ring(Starwhite, Feet, 50.0, Radius * 1.3, 0.7)
        Hit := LaunchAround(Ctx, Feet, Radius, 35.0, 12.0, array{})
        Print("[Galepear] Skyfall Dive version {Variant} hit {Hit.Length}")
        true

    # Ascension, Wind Wings: gliding is faster (Glide reads IsAscended) and every
    # landing after a jump sends a flat shockwave.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        K := Ctx.Kit
        Notify(Ctx, "Wind Wings: faster gliding, landing shockwaves")
        K.Ring(GaleCore, Ctx.Feet, 50.0, 600.0, 0.5)
        Begin := GetSimulationElapsedTime()
        var AirTime:float = 0.0
        loop:
            if (GetSimulationElapsedTime() - Begin >= AscensionSeconds):
                break
            if (not Ctx.Character.IsActive[]):
                break
            if (Ctx.Character.IsOnGround[]):
                if (AirTime >= 0.4):
                    Feet := Ctx.Character.GetTransform().Translation - vector3{Z := 77.0}
                    K.Ring(GaleCore, Feet, 50.0, 500.0, 0.4)
                    LaunchAround(Ctx, Feet, 500.0, 12.0, 8.0, array{})
                set AirTime = 0.0
            else:
                set AirTime += 0.1
            Sleep(0.1)
        Print("[Galepear] Wind Wings ended")
