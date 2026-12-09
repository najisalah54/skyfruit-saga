using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Animation/PlayAnimation }
using { /Verse.org/Assets }
using { /Fortnite.com/Playspaces }
using { /Fortnite.com/Teams }
using { /Verse.org/Simulation }
using { /Verse.org/SceneGraph }
using { /Verse.org/Random }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

# Shared base for the element fruits (Emberapple, Granite Grapefruit, Frostkiwi).
#
# A fruit_power has one power (Activate). An element fruit has a full moveset:
#   Move 1    the Fruit Power key, run by the power manager like every other fruit
#   Move 2    extra key on the element kit device
#   Move 3    extra key on the element kit device
#   Ultimate  extra key on the element kit device
#   Ascension extra key on the element kit device, needs ★3
# Every move has 2 or 3 versions (see PickVariant): the game never plays the same
# version twice in a row, and the situation (in the air, low health, 3rd hit of a
# combo) picks the version that fits.
#
# The power manager is not changed. The element kit device listens to the same
# Fruit Power trigger to hand itself to the active fruit before Move 1 fires, and
# owns the cooldowns of the other keys.

MoveSlot1<public>:int = 1
MoveSlot2<public>:int = 2
MoveSlot3<public>:int = 3
UltimateSlot<public>:int = 4
AscensionSlot<public>:int = 5

# Two different moves on the same enemy within this many seconds is a combo.
ComboWindow<public>:float = 2.0

# --- Small vector helpers -------------------------------------------------------

Dot3(A:vector3, B:vector3)<transacts>:float = A.X * B.X + A.Y * B.Y + A.Z * B.Z

# V scaled to length 1, or Fallback when V is (almost) zero.
UnitOr(V:vector3, Fallback:vector3)<transacts>:vector3 =
    Len := Sqrt(Dot3(V, V))
    if (Len < 0.001) then Fallback else V / Len

# Turns V around the vertical axis.
RotateYaw(V:vector3, Degrees:float)<transacts>:vector3 =
    Angle := DegreesToRadians(Degrees)
    C := Cos(Angle)
    S := Sin(Angle)
    vector3{X := V.X * C - V.Y * S, Y := V.X * S + V.Y * C, Z := V.Z}

# Rotation that faces Dir on the ground plane (props such as walls use this).
FacingYaw(Dir:vector3)<transacts>:rotation =
    MakeRotation(vector3{Z := 1.0}, ArcTan(Dir.Y, Dir.X))

# Shortest distance from P to the segment A-B.
DistanceToSegment(P:vector3, A:vector3, B:vector3)<transacts>:float =
    AB := B - A
    LenSq := Dot3(AB, AB)
    T := if (LenSq > 0.0) then Clamp(Dot3(P - A, AB) / LenSq, 0.0, 1.0) else 0.0
    Distance(P, A + AB * T)

# Succeeds when Point is inside a flat cone (height difference up to 3 m).
InFlatCone(Point:vector3, Origin:vector3, Dir:vector3, Reach:float, CosLimit:float)<decides><transacts>:void =
    Flat := vector3{X := Point.X - Origin.X, Y := Point.Y - Origin.Y, Z := 0.0}
    Len := Sqrt(Dot3(Flat, Flat))
    Len <= Reach
    Abs(Point.Z - Origin.Z) <= 300.0
    (Len < 1.0 or (Flat.X * Dir.X + Flat.Y * Dir.Y) / Len >= CosLimit)

# Gives part of a hit back, for damage reduction and reflect (Verse only hears about a
# hit after it landed). Fortnite takes shield first: if shield is left, the whole hit
# was on the shield, so it goes back there. Otherwise health is refilled first and
# what is left over goes to the shield. A hit that killed is not undone.
RefundDamage(Character:fort_character, Amount:float):void =
    if (Character.IsActive[], Amount > 0.0):
        Shield := Character.GetShield()
        if (Shield > 0.0):
            Character.SetShield(Min(Shield + Amount, Character.GetMaxShield()))
        else:
            Missing := Character.GetMaxHealth() - Character.GetHealth()
            ToHealth := Min(Amount, Max(Missing, 0.0))
            if (ToHealth > 0.0):
                Character.Heal(ToHealth)
            Rest := Amount - ToHealth
            if (Rest > 0.0):
                Character.SetShield(Min(Rest, Character.GetMaxShield()))

IsFriendly(Teams:fort_team_collection, A:agent, B:agent)<decides><transacts>:void =
    Teams.GetTeamAttitude[A, B] = team_attitude.Friendly

# --- Prop pool --------------------------------------------------------------------

# Props placed out of sight in the level (under the island) and borrowed for a few
# seconds by walls, pillars, boulders, ice slabs and crystals. A pool keeps the
# number of props fixed, so dozens of pillars cost no extra memory.
prop_pool<public> := class:
    var Props:[]creative_prop = array{}
    var Homes:[]transform = array{}
    var InUse:[]logic = array{}
    # Where the prop's own origin sits relative to the point the code places (the middle
    # of its top or base), in the prop's own space: X forward, Y right, Z up.
    var Pivot:vector3 = vector3{}
    # How far a prop must sink at least to be out of sight (its height above its origin).
    var MinDepth:float = 0.0

    Setup(InProps:[]creative_prop, InPivot:vector3, InMinDepth:float):void =
        set Pivot = InPivot
        set MinDepth = InMinDepth
        set Props = InProps
        set Homes = for (Prop : InProps):
            Prop.GetTransform()
        set InUse = for (Prop : InProps):
            false

    # Index of a free prop, marked as used. Empty when every prop is out.
    Take():?int =
        var Found:?int = false
        for (Index -> Used : InUse, not Used?, not Found?):
            set Found = option{Index}
        if (Index := Found?, set InUse[Index] = true) {}
        Found

    Release(Index:int):void =
        if (set InUse[Index] = false) {}

    # The world position for the prop's origin when the code means Point, facing Facing.
    Place(Point:vector3, Facing:rotation)<transacts>:vector3 =
        Point + Facing.RotateVector(Pivot)

# Map Indicator devices that follow a character for a few seconds, so it shows on
# the HUD and the map through walls (Huntmelon's marks).
indicator_pool<public> := class:
    var Devices:[]map_indicator_device = array{}
    var InUse:[]logic = array{}

    Setup(InDevices:[]map_indicator_device):void =
        set Devices = InDevices
        set InUse = for (Device : InDevices):
            false
        for (Device : InDevices):
            Device.Disable()

    Take():?int =
        var Found:?int = false
        for (Index -> Used : InUse, not Used?, not Found?):
            set Found = option{Index}
        if (Index := Found?, set InUse[Index] = true) {}
        Found

    Release(Index:int):void =
        if (set InUse[Index] = false) {}

# --- What a move knows when it fires ------------------------------------------------

move_context<public> := struct:
    Agent<public>:agent
    Character<public>:fort_character
    Kit<public>:element_kit_device
    Slot<public>:int
    Stars<public>:int
    # Damage and range multiplier from stars (★2 and up: x1.2).
    Power<public>:float
    # Capsule centre and feet of the caster when the move fired.
    Origin<public>:vector3
    Feet<public>:vector3
    # Look direction flat on the ground, and the full 3D look direction.
    Forward<public>:vector3
    Aim<public>:vector3
    InAir<public>:logic
    LowHealth<public>:logic
    # Which hit of a combo this move would be: 1, 2, 3, ...
    ComboStep<public>:int

combo_state := struct:
    Target:?agent = false
    Slot:int = 0
    Time:float = -100.0
    Step:int = 0

# --- Element fruit ------------------------------------------------------------------

element_fruit<public> := class<abstract>(fruit_power):
    # Move 1, Move 2, Move 3, Ultimate. Used in prompts and logs.
    MoveNames<public>:[]string = array{"Move 1", "Move 2", "Move 3", "Ultimate"}
    # Base cooldown per move, same order. Move 1 uses CooldownSeconds (the power
    # manager runs it), so its entry here is only informative.
    MoveCooldowns<public>:[]float = array{8.0, 10.0, 10.0, 45.0}
    AscensionCooldown<public>:float = 60.0
    AscensionSeconds<public>:float = 10.0
    # Extra wait before every move (Granite Grapefruit: "slow to cast").
    CastDelay<public>:float = 0.0

    var Kit<protected>:?element_kit_device = false
    var LastVariant:[agent][int]int = map{}
    var Combos:[agent]combo_state = map{}
    var AscendedUntil:[agent]float = map{}

    # Called by the element kit device before any move of this fruit fires.
    SetKit<public>(InKit:element_kit_device):void =
        set Kit = option{InKit}

    MoveName<public>(Slot:int)<transacts>:string =
        if (Slot = AscensionSlot) then "Ascension" else (MoveNames[Slot - 1] or "Move {Slot}")

    # Cooldown of a move after star modifiers (★4 and up: 25% shorter).
    GetMoveCooldown<public>(Agent:agent, Slot:int)<transacts>:float =
        Base := if (Slot = MoveSlot1) then CooldownSeconds else if (Slot = AscensionSlot) then AscensionCooldown else (MoveCooldowns[Slot - 1] or 10.0)
        Base * StarCooldownMultiplier(GetStarLevel(Agent))

    IsAscended<public>(Agent:agent)<transacts>:logic =
        if (Until := AscendedUntil[Agent], GetSimulationElapsedTime() < Until) then true else false

    # Hooks a fruit can override.
    # False refuses the move (for example while overheated). May show a toast.
    CanUseMove<public>(Agent:agent, Slot:int):logic = true
    # True lets the move fire during its cooldown (Ember Form: free Jet Flames).
    SkipsCooldown<public>(Agent:agent, Slot:int)<transacts>:logic = false
    OnMoveUsed<protected>(Agent:agent, Slot:int):void = {}
    # Multiplies every hit of this fruit (Emberapple's Heat passive).
    DamageBonus<protected>(Agent:agent)<transacts>:float = 1.0
    # Multiplies hits on one particular target (Huntmelon: marked enemies).
    TargetBonus<protected>(Ctx:move_context, Target:fort_character)<transacts>:float = 1.0
    # After every hit that landed (Frostkiwi's Chill passive).
    OnHitLanded<protected>(Ctx:move_context, Target:fort_character):void = {}
    # After every hit, with the damage it did (Drainberry's lifesteal).
    OnDamageDealt<protected>(Ctx:move_context, Target:fort_character, Amount:float):void = {}

    # The moves themselves. Returns true when the move fired (starts the cooldown).
    RunMove<protected>(Ctx:move_context, Slot:int)<suspends>:logic
    # The 10 s Ascension form.
    RunAscension<protected>(Ctx:move_context)<suspends>:void

    # Move 1 comes from the power manager's Fruit Power key.
    Activate<override>(Agent:agent)<suspends>:logic =
        UseMove(Agent, MoveSlot1)

    ActivateAscension<override>(Agent:agent)<suspends>:logic =
        if (Ctx := MakeContext[Agent, AscensionSlot]):
            Now := GetSimulationElapsedTime()
            if (set AscendedUntil[Agent] = Now + AscensionSeconds) {}
            Print("[{DisplayName}] Ascension for {AscensionSeconds} s")
            spawn{ AscensionShow(Ctx) }
            return true
        Print("[{DisplayName}] Ascension failed: no element kit or no character")
        false

    # The transformation first, then the form itself with its aura.
    AscensionShow(Ctx:move_context)<suspends>:void =
        Ctx.Kit.StageAscension(Ctx.Agent, Ctx.Character, FruitId, CoreColor, "{DisplayName} Ascension")
        spawn{ Ctx.Kit.AscensionAura(Ctx.Character, CoreColor, AscensionSeconds) }
        RunAscension(Ctx)

    UseMove<public>(Agent:agent, Slot:int)<suspends>:logic =
        Allowed := CanUseMove(Agent, Slot)
        if (not Allowed?):
            return false
        if (CastDelay > 0.0):
            Sleep(CastDelay)
        # Staging: the Ultimate gets a build-up first; every move gets its animation.
        if (K := Kit?, Character := Agent.GetFortCharacter[], Character.IsActive[]):
            if (Slot = UltimateSlot):
                K.StageUltimate(Agent, Character, FruitId, CoreColor, MoveName(Slot))
            K.StageCast(Agent, Character, FruitId, Slot)
        if (Ctx := MakeContext[Agent, Slot]):
            Fired := RunMove(Ctx, Slot)
            if (Fired?):
                OnMoveUsed(Agent, Slot)
            return Fired
        Print("[{DisplayName}] {MoveName(Slot)} failed: no element kit or no character")
        false

    PlayWindup<public>(Agent:agent):void =
        if (F := Fx?, Character := Agent.GetFortCharacter[]):
            F.PlayAt(F.WindupVFX, Character.GetTransform().Translation + vector3{Z := 30.0})

    MakeContext(Agent:agent, Slot:int)<decides><transacts>:move_context =
        K := Kit?
        Character := Agent.GetFortCharacter[]
        Character.IsActive[]
        Origin := Character.GetTransform().Translation
        Aim := Character.GetViewRotation().GetLocalForward()
        Stars := GetStarLevel(Agent)
        move_context:
            Agent := Agent
            Character := Character
            Kit := K
            Slot := Slot
            Stars := Stars
            Power := StarPowerMultiplier(Stars)
            Origin := Origin
            Feet := Origin - vector3{Z := 77.0}
            Forward := FlatDirection(Aim)
            Aim := Aim
            InAir := if (Character.IsOnGround[]) then false else true
            LowHealth := if (Character.GetHealth() < Character.GetMaxHealth() * 0.3) then true else false
            ComboStep := NextComboStep(Agent)

    # --- Versions -----------------------------------------------------------------

    # Picks which version of a move plays, 0 .. Count-1.
    # AirVariant, FastVariant and BigVariant are -1 when the move has none.
    #   in the air        -> AirVariant (only ever used in the air)
    #   below 30% health  -> FastVariant
    #   3rd combo hit     -> BigVariant
    #   otherwise         -> random, never the same as last time
    PickVariant<protected>(Ctx:move_context, Count:int, AirVariant:int, FastVariant:int, BigVariant:int):int =
        LastPick := LastVariant[Ctx.Agent][Ctx.Slot] or -1
        var Choice:int = 0
        if (Ctx.InAir?, AirVariant >= 0):
            set Choice = AirVariant
        else if (Ctx.LowHealth?, FastVariant >= 0, FastVariant <> LastPick):
            set Choice = FastVariant
        else if (Ctx.ComboStep >= 3, BigVariant >= 0):
            set Choice = BigVariant
        else:
            Fresh := for (V := 0..(Count - 1), V <> AirVariant, V <> LastPick):
                V
            Ground := for (V := 0..(Count - 1), V <> AirVariant):
                V
            Pool := if (Fresh.Length > 0) then Fresh else Ground
            if (Pick := Pool[GetRandomInt(0, Pool.Length - 1)]):
                set Choice = Pick
        Inner := LastVariant[Ctx.Agent] or map{}
        if (set LastVariant[Ctx.Agent] = ConcatenateMaps(Inner, map{Ctx.Slot => Choice})) {}
        Choice

    # --- Hits and combos ------------------------------------------------------------

    # Damages one enemy with this fruit's bonuses, counts the combo and runs passives.
    HitEnemy<protected>(Ctx:move_context, Target:fort_character, BaseDamage:float):void =
        Amount := BaseDamage * Ctx.Power * DamageBonus(Ctx.Agent) * TargetBonus(Ctx, Target) * Ctx.Kit.TeamBuff(Ctx.Agent)
        Target.Damage(Amount)
        Ctx.Kit.StageHit(Ctx.Agent, Target, Amount, CoreColor)
        CountHit(Ctx, Target)
        OnHitLanded(Ctx, Target)
        OnDamageDealt(Ctx, Target, Amount)

    # Hits every enemy within Radius of Center that is not in AlreadyHit.
    # Returns AlreadyHit plus the new ones, so a rolling wave hits each enemy once.
    HitInSphere<protected>(Ctx:move_context, Center:vector3, Radius:float, BaseDamage:float, AlreadyHit:[]agent):[]agent =
        var Hit:[]agent = AlreadyHit
        Targets := Ctx.Kit.EnemiesInSphere(Ctx.Agent, Center, Radius)
        for (Target : Targets, TargetAgent := Target.GetAgent[], not Hit.Find[TargetAgent]):
            HitEnemy(Ctx, Target, BaseDamage)
            set Hit = Hit + array{TargetAgent}
        Hit

    # Same, for everything near the segment From-To.
    HitAlong<protected>(Ctx:move_context, From:vector3, To:vector3, Radius:float, BaseDamage:float, AlreadyHit:[]agent):[]agent =
        var Hit:[]agent = AlreadyHit
        Targets := Ctx.Kit.EnemiesNearSegment(Ctx.Agent, From, To, Radius)
        for (Target : Targets, TargetAgent := Target.GetAgent[], not Hit.Find[TargetAgent]):
            HitEnemy(Ctx, Target, BaseDamage)
            set Hit = Hit + array{TargetAgent}
        Hit

    CountHit(Ctx:move_context, Target:fort_character):void =
        if (TargetAgent := Target.GetAgent[]):
            Now := GetSimulationElapsedTime()
            Old := Combos[Ctx.Agent] or combo_state{}
            Recent := if (OldTarget := Old.Target?, OldTarget = TargetAgent, Now - Old.Time <= ComboWindow) then true else false
            var NewStep:int = 1
            if (Recent?, Old.Slot <> Ctx.Slot):
                set NewStep = Old.Step + 1
            else if (Recent?):
                set NewStep = Old.Step
            if (set Combos[Ctx.Agent] = combo_state{Target := option{TargetAgent}, Slot := Ctx.Slot, Time := Now, Step := NewStep}) {}
            if (NewStep > Old.Step, NewStep >= 2):
                Print("[{DisplayName}] combo x{NewStep}")

    NextComboStep(Agent:agent)<transacts>:int =
        if (State := Combos[Agent], GetSimulationElapsedTime() - State.Time <= ComboWindow) then State.Step + 1 else 1

    # --- Shared move pieces -----------------------------------------------------------

    # Where a look ray from the caster meets the ground plane of the caster's feet,
    # capped at Reach. Verse has no line trace, so "ground" is the feet height.
    AimPoint<protected>(Ctx:move_context, Reach:float):vector3 =
        if (Ctx.Aim.Z < -0.05):
            Along := (Ctx.Feet.Z - Ctx.Origin.Z) / Ctx.Aim.Z
            if (Along < Reach):
                return Ctx.Origin + Ctx.Aim * Along
        Flat := Ctx.Feet + Ctx.Forward * Reach
        Flat

    # The enemy closest to From that is within Radius of the segment From-To.
    FirstAlong(Ctx:move_context, From:vector3, To:vector3, Radius:float):?fort_character =
        Targets := Ctx.Kit.EnemiesNearSegment(Ctx.Agent, From, To, Radius)
        var Best:?fort_character = false
        var BestGap:float = Distance(From, To) + 1.0
        for (Target : Targets):
            Gap := Distance(Target.GetTransform().Translation, From)
            if (Gap < BestGap):
                set BestGap = Gap
                set Best = option{Target}
        Best

    # Nearest enemy inside a cone in front of the caster.
    NearestInFront<protected>(Ctx:move_context, Reach:float, HalfAngle:float):?fort_character =
        Targets := Ctx.Kit.EnemiesInCone(Ctx.Agent, Ctx.Origin, Ctx.Forward, Reach, HalfAngle)
        var Best:?fort_character = false
        var BestDistance:float = Reach + 1.0
        for (Target : Targets):
            Gap := Distance(Target.GetTransform().Translation, Ctx.Origin)
            if (Gap < BestDistance):
                set BestDistance = Gap
                set Best = option{Target}
        Best

    # Hits and launches every enemy near Spot that is not in AlreadyHit, pushing them
    # away from Spot. Returns AlreadyHit plus the new ones.
    LaunchAround<protected>(Ctx:move_context, Spot:vector3, Radius:float, BaseDamage:float, UpSpeed:float, AlreadyHit:[]agent):[]agent =
        var Hit:[]agent = AlreadyHit
        Targets := Ctx.Kit.EnemiesInSphere(Ctx.Agent, Spot, Radius)
        for (Target : Targets, TargetAgent := Target.GetAgent[], not Hit.Find[TargetAgent]):
            HitEnemy(Ctx, Target, BaseDamage)
            Away := FlatDirection(Target.GetTransform().Translation - Spot)
            Ctx.Kit.Launch(Target, Away * 3.0, UpSpeed)
            set Hit = Hit + array{TargetAgent}
        Hit

    # Waits until Character stands on the ground again, at most Timeout seconds.
    # Succeeds (true) when it landed.
    WaitForLanding<protected>(Character:fort_character, Timeout:float)<suspends>:logic =
        Begin := GetSimulationElapsedTime()
        # Give a jump time to leave the ground first.
        Sleep(0.15)
        loop:
            if (not Character.IsActive[]):
                return false
            if (Character.IsOnGround[]):
                return true
            if (GetSimulationElapsedTime() - Begin >= Timeout):
                return false
            Sleep(0.05)

    # Every enemy within Reach in front, nearest first, at most Most of them.
    NearestEnemies<protected>(Ctx:move_context, Reach:float, HalfAngle:float, Most:int):[]fort_character =
        var Remaining:[]fort_character = Ctx.Kit.EnemiesInCone(Ctx.Agent, Ctx.Origin, Ctx.Forward, Reach, HalfAngle)
        var Sorted:[]fort_character = array{}
        for (Pass := 1..Most):
            var BestIndex:int = -1
            var BestGap:float = Reach * 10.0
            for (Index -> Enemy : Remaining):
                Gap := Distance(Enemy.GetTransform().Translation, Ctx.Origin)
                if (Gap < BestGap):
                    set BestGap = Gap
                    set BestIndex = Index
            if (Best := Remaining[BestIndex], Rest := Remaining.RemoveElement[BestIndex]):
                set Sorted = Sorted + array{Best}
                set Remaining = Rest
        Sorted

    Notify<protected>(Ctx:move_context, Text:string):void =
        Ctx.Kit.PowerManager.Notify(Ctx.Agent, Text)

# --- The element kit device -----------------------------------------------------------

# One per level. Holds everything the element fruits need from the level (VFX
# spawners, prop pools, movement modulators, extra input triggers) and runs the
# Move 2, Move 3, Ultimate and Ascension keys.
# Animations for one fruit, filled in on the Element Kit. A fruit without a set (or an
# empty slot) falls back to the kit's shared animations, and without those to none.
fruit_animation_set<public> := class<concrete>:
    # Same id as the fruit's FruitId, for example "emberapple".
    @editable FruitId:string = ""
    # In order: Move 1, Move 2, Move 3, Ultimate.
    @editable Moves:[]animation_sequence = array{}
    # Played during the Ultimate's build-up, before the Ultimate animation itself.
    @editable Charge:[]animation_sequence = array{}
    # Played when the Ascension starts (the transformation).
    @editable Ascension:[]animation_sequence = array{}

element_kit_device<public> := class(creative_device):
    @editable PowerManager:power_manager_device = power_manager_device{}
    # The same Input Trigger the power manager uses for the Fruit Power key.
    # Only used to hand this kit to the active fruit before Move 1 fires.
    @editable FruitTrigger:input_trigger_device = input_trigger_device{}
    @editable Move2Trigger:input_trigger_device = input_trigger_device{}
    @editable Move3Trigger:input_trigger_device = input_trigger_device{}
    @editable UltimateTrigger:input_trigger_device = input_trigger_device{}
    @editable AscensionTrigger:input_trigger_device = input_trigger_device{}
    # Wind-up before Move 2, Move 3, Ultimate and Ascension (Move 1 uses the manager's).
    @editable WindupSeconds:float = 0.2

    # --- Ability bar ----------------------------------------------------------------
    # The moves of the eaten fruit with their countdowns, bottom-right.
    @editable ShowAbilityBar:logic = true
    # Hide Fortnite's own weapon bar, which sits on the same spot.
    @editable HideFortniteWeaponBar:logic = true
    # What each cell shows as its key: Move 1, Move 2, Move 3, Ultimate, Ascension.
    # Change these to the keys or buttons players really press.
    @editable AbilityKeys:[]string = array{"FRUIT POWER", "MOVE 2", "MOVE 3", "ULTIMATE", "ASCENSION"}

    # --- Prop pivots ----------------------------------------------------------------
    # The code places a prop by a point on the ground (walls, pillars, crystals) or by
    # the middle of its top surface (ice slabs, clouds, bounce pads). These values tell
    # it where each prop's own origin is. The defaults match the props on the test
    # island; change them when a prop is swapped.
    # Height above the origin, in cm: the prop sinks at least this far to hide.
    @editable WallHeight:float = 260.0
    @editable PillarHeight:float = 340.0
    @editable CrystalHeight:float = 340.0
    @editable SlabHeight:float = 0.0
    @editable SproutHeight:float = 510.0
    # Degrees to turn the sprout wall so its long side faces the enemy. The test island
    # prop is long along its own X, so it is turned a quarter.
    @editable SproutTurn:float = 90.0
    # Origin relative to the middle of the top surface (X forward, Y right, Z up).
    # Ice slab: origin in the middle, top 35 cm above it. Cloud: top 65 cm above it.
    @editable IceSlabPivot:vector3 = vector3{Z := -35.0}
    @editable CloudPivot:vector3 = vector3{Z := -65.0}
    # Bounce pad: origin on a corner, the middle lies (127, -255) cm from it.
    @editable BouncePadPivot:vector3 = vector3{X := -127.0, Y := 255.0}
    @editable DecoyPivot:vector3 = vector3{}

    # --- Staging: what makes a move feel like a fight scene -----------------------------
    # Every part is optional. An empty list or an unplaced device is skipped.
    # Per-fruit animations (see fruit_animation_set).
    @editable FruitAnimations:[]fruit_animation_set = array{}
    # Shared fallback animations: Move 1, Move 2, Move 3, Ultimate.
    @editable CastAnimations:[]animation_sequence = array{}
    @editable ChargeAnimations:[]animation_sequence = array{}
    @editable AscensionAnimations:[]animation_sequence = array{}
    # Post Process devices, start strength 0. ImpactFrame: a short bright flash for the
    # attacker on a heavy hit. FocusFrame: the world darkens and loses colour during an
    # Ultimate build-up and an Ascension transformation.
    @editable ImpactFrame:post_process_device = post_process_device{}
    @editable FocusFrame:post_process_device = post_process_device{}
    # Audio Players, used in turn so sounds can overlap.
    @editable CastSounds:[]audio_player_device = array{}
    @editable HitSounds:[]audio_player_device = array{}
    @editable HeavyHitSounds:[]audio_player_device = array{}
    @editable UltimateSounds:[]audio_player_device = array{}
    @editable AscensionSounds:[]audio_player_device = array{}
    # A hit of at least this much damage is a heavy hit: hit-stop, impact frame, big spark.
    @editable HeavyHitDamage:float = 35.0
    # How long a heavy hit freezes the victim in place. 0 turns hit-stop off.
    @editable HitStopSeconds:float = 0.09
    # Build-up before an Ultimate fires and before an Ascension starts.
    @editable UltimateBuildUp:float = 0.45
    @editable AscensionBuildUp:float = 0.7

    # Glow pieces (orbs, beams, rings) are borrowed from the eat effect device.
    @editable StarStrike:star_strike_device = star_strike_device{}

    # Burst VFX spawners, used round-robin so several can play at once.
    @editable FireBursts:[]vfx_spawner_device = array{}
    @editable DustBursts:[]vfx_spawner_device = array{}
    @editable IceBursts:[]vfx_spawner_device = array{}

    # Props hidden under the island, borrowed by the moves.
    @editable WallProps:[]creative_prop = array{}
    @editable PillarProps:[]creative_prop = array{}
    @editable BoulderProps:[]creative_prop = array{}
    @editable SlabProps:[]creative_prop = array{}
    @editable IceSlabProps:[]creative_prop = array{}
    @editable CrystalProps:[]creative_prop = array{}
    # Hookgrape's passive: an Item Granter that gives a grappler item.
    @editable GrapplerGranter:item_granter_device = item_granter_device{}
    # Seedstorm Pomegranate: plant wall pieces for Sprout Wall.
    @editable SproutProps:[]creative_prop = array{}
    # Hazeplum: decoy figures (mannequin-like props).
    @editable DecoyProps:[]creative_prop = array{}
    # Cloudberry: flat, walkable cloud platforms (collision on).
    @editable CloudProps:[]creative_prop = array{}

    # Speed boost for the caster during Ice Slide.
    @editable SlideModulator:movement_modulator_device = movement_modulator_device{}
    # Rushmango: Super Speed (+80% for 5 s) and the passive (+10%, renewed every 4 s).
    @editable RushModulator:movement_modulator_device = movement_modulator_device{}
    @editable StrideModulator:movement_modulator_device = movement_modulator_device{}
    # Tankerine downside: a mild slow (about 85% speed, 5 s), renewed while equipped.
    @editable HeavyModulator:movement_modulator_device = movement_modulator_device{}
    # Hopplum: launch pad props, hidden under the island like the other pools.
    @editable BouncePadProps:[]creative_prop = array{}
    # Huntmelon: Map Indicators that follow marked enemies, and the ones that show
    # the Huntmelon player while marking (its downside).
    @editable MarkIndicators:[]map_indicator_device = array{}
    @editable SelfIndicators:[]map_indicator_device = array{}
    # Slow applied to enemies by Frostkiwi's Chill passive.
    @editable ChillModulator:movement_modulator_device = movement_modulator_device{}

    # AI enemies. GetParticipants only returns players in practice, so the kit keeps its
    # own list of every guard, creature and NPC these spawners spawn. Without a spawner
    # in one of these lists its AI cannot be hit by any power.
    @editable GuardSpawners:[]guard_spawner_device = array{}
    @editable CreatureSpawners:[]creature_spawner_device = array{}
    @editable NpcSpawners:[]npc_spawner_device = array{}
    # Prints how many enemies every search finds (for testing).
    @editable LogEnemySearch:logic = false
    var TrackedFoes:[]agent = array{}

    Walls<public>:prop_pool = prop_pool{}
    Pillars<public>:prop_pool = prop_pool{}
    Boulders<public>:prop_pool = prop_pool{}
    Slabs<public>:prop_pool = prop_pool{}
    IceSlabs<public>:prop_pool = prop_pool{}
    Crystals<public>:prop_pool = prop_pool{}
    BouncePads<public>:prop_pool = prop_pool{}
    Sprouts<public>:prop_pool = prop_pool{}
    Decoys<public>:prop_pool = prop_pool{}
    Clouds<public>:prop_pool = prop_pool{}
    Marks<public>:indicator_pool = indicator_pool{}
    SelfMarks<public>:indicator_pool = indicator_pool{}

    var ReadyAt:[agent][int]float = map{}
    var Busy:[agent]logic = map{}
    var FrozenUntil:[agent]float = map{}
    var NextSound:int = 0
    var Bars:[agent]ability_bar = map{}
    # The fruit each player's cooldowns belong to.
    var CooldownFruit:[agent]string = map{}
    # Furylime's War Cry: fruit moves of these players hit harder until the time.
    var BuffUntil:[agent]float = map{}
    var BuffAmount:[agent]float = map{}
    var BurstCounter:int = 0

    OnBegin<override>()<suspends>:void =
        # First of all, so no spawn at game start is missed.
        for (Spawner : GuardSpawners):
            Spawner.SpawnedEvent.Subscribe(OnFoeSpawned)
        for (Spawner : CreatureSpawners):
            Spawner.SpawnedEvent.Subscribe(OnFoeSpawned)
        for (Spawner : NpcSpawners):
            Spawner.SpawnedEvent.Subscribe(OnFoeSpawned)
        Walls.Setup(WallProps, vector3{}, WallHeight)
        Pillars.Setup(PillarProps, vector3{}, PillarHeight)
        Boulders.Setup(BoulderProps, vector3{}, 0.0)
        Slabs.Setup(SlabProps, vector3{}, SlabHeight)
        IceSlabs.Setup(IceSlabProps, IceSlabPivot, 0.0)
        Crystals.Setup(CrystalProps, vector3{}, CrystalHeight)
        BouncePads.Setup(BouncePadProps, BouncePadPivot, 0.0)
        Sprouts.Setup(SproutProps, vector3{}, SproutHeight)
        Decoys.Setup(DecoyProps, DecoyPivot, 0.0)
        Clouds.Setup(CloudProps, CloudPivot, 0.0)
        Marks.Setup(MarkIndicators)
        SelfMarks.Setup(SelfIndicators)
        FruitTrigger.PressedEvent.Subscribe(OnFruitKey)
        Move2Trigger.PressedEvent.Subscribe(OnMove2)
        Move3Trigger.PressedEvent.Subscribe(OnMove3)
        UltimateTrigger.PressedEvent.Subscribe(OnUltimate)
        AscensionTrigger.PressedEvent.Subscribe(OnAscension)
        if (ShowAbilityBar?):
            Playspace := GetPlayspace()
            Present := Playspace.GetPlayers()
            for (Player : Present):
                AddAbilityBar(Player)
            Playspace.PlayerAddedEvent().Subscribe(AddAbilityBar)
            spawn{ AbilityBarLoop() }
        Print("[ElementKit] ready: {WallProps.Length} walls, {PillarProps.Length} pillars, {BoulderProps.Length} boulders, {SlabProps.Length} slabs, {IceSlabProps.Length} ice slabs, {CrystalProps.Length} crystals, {BouncePadProps.Length} pads, {MarkIndicators.Length} marks")

    # --- Keys -----------------------------------------------------------------------

    # Runs before the power manager's Move 1 (the manager waits for its wind-up first).
    OnFruitKey(Agent:agent):void = ShareKit(Agent)
    OnMove2(Agent:agent):void = spawn{ UseSlot(Agent, MoveSlot2) }
    OnMove3(Agent:agent):void = spawn{ UseSlot(Agent, MoveSlot3) }
    OnUltimate(Agent:agent):void = spawn{ UseSlot(Agent, UltimateSlot) }
    OnAscension(Agent:agent):void = spawn{ UseSlot(Agent, AscensionSlot) }

    ShareKit(Agent:agent):void =
        if (Fruit := PowerManager.GetActiveFruit[Agent], Element := element_fruit[Fruit]):
            Element.SetKit(Self)

    UseSlot(Agent:agent, Slot:int)<suspends>:void =
        ShareKit(Agent)
        if (Fruit := PowerManager.GetActiveFruit[Agent], Element := element_fruit[Fruit]):
            RunSlot(Agent, Element, Slot)
        else:
            PowerManager.Refuse(Agent, "No move on this key", "Only element fruits have extra moves", false)

    # Cooldowns belong to a fruit: a newly eaten fruit starts with every move ready.
    SyncCooldowns(Agent:agent, FruitId:string):void =
        Known := CooldownFruit[Agent] or ""
        if (Known <> FruitId):
            if (set CooldownFruit[Agent] = FruitId) {}
            if (set ReadyAt[Agent] = map{}) {}
            # Move 1's cooldown lives in the power manager.
            if (Known <> "", set PowerManager.ReadyAt[Agent] = 0.0) {}

    RunSlot(Agent:agent, Element:element_fruit, Slot:int)<suspends>:void =
        if (Busy[Agent]?):
            return
        SyncCooldowns(Agent, Element.FruitId)
        if (Slot = AscensionSlot, not HasAscension(Element.GetStarLevel(Agent))?):
            PowerManager.Refuse(Agent, "Ascension is locked", "Upgrade {Element.DisplayName} to ★3 at a Star Shrine", false)
            return
        Now := GetSimulationElapsedTime()
        Ready := GetReadyAt(Agent, Slot)
        if (Now < Ready, not Element.SkipsCooldown(Agent, Slot)?):
            Remaining := Ceil[Ready - Now] or 1
            PowerManager.Refuse(Agent, "{Element.MoveName(Slot)} is not ready", "Ready in {Remaining} s", false)
            return
        if (set Busy[Agent] = true) {}
        Element.PlayWindup(Agent)
        Sleep(WindupSeconds)
        Fired := if (Slot = AscensionSlot) then Element.ActivateAscension(Agent) else Element.UseMove(Agent, Slot)
        if (set Busy[Agent] = false) {}
        if (Fired?):
            SetReadyAt(Agent, Slot, GetSimulationElapsedTime() + Element.GetMoveCooldown(Agent, Slot))

    GetReadyAt(Agent:agent, Slot:int)<transacts>:float =
        ReadyAt[Agent][Slot] or 0.0

    SetReadyAt(Agent:agent, Slot:int, Time:float):void =
        Inner := ReadyAt[Agent] or map{}
        if (set ReadyAt[Agent] = ConcatenateMaps(Inner, map{Slot => Time})) {}

    # --- Finding enemies --------------------------------------------------------------

    # Remembers an AI a spawner made, and forgets the ones that are gone.
    OnFoeSpawned(Foe:agent):void =
        Old := TrackedFoes
        var Kept:[]agent = array{}
        for (Other : Old, Other <> Foe, Body := Other.GetFortCharacter[], Body.IsActive[]):
            set Kept += array{Other}
        set TrackedFoes = Kept + array{Foe}
        HasBody := if (Body := Foe.GetFortCharacter[], Body.GetAgent[]) then "yes" else "NO"
        Print("[ElementKit] AI spawned, now tracking {TrackedFoes.Length}, character and agent found: {HasBody}")

    # Every active character that is not the caster and not on the caster's team:
    # players from the playspace, and the AI of the spawners in GuardSpawners,
    # CreatureSpawners and NpcSpawners. Training dummies are not characters and are
    # not found.
    GetEnemies<public>(Caster:agent):[]fort_character =
        Playspace := GetPlayspace()
        Teams := Playspace.GetTeamCollection()
        Everyone := Playspace.GetParticipants()
        Foes := TrackedFoes
        var Found:[]fort_character = array{}
        for (Other : Everyone, Other <> Caster, not IsFriendly[Teams, Caster, Other], Character := Other.GetFortCharacter[], Character.IsActive[]):
            set Found += array{Character}
        FromPlayspace := Found.Length
        for (Other : Foes, Other <> Caster, not Everyone.Find[Other], not IsFriendly[Teams, Caster, Other], Character := Other.GetFortCharacter[], Character.IsActive[]):
            set Found += array{Character}
        if (LogEnemySearch?):
            Print("[ElementKit] enemies: {Everyone.Length} participants, {FromPlayspace} enemies among them, {Foes.Length} tracked AI, {Found.Length} enemies in total")
        Found

    # The caster and everyone on the caster's team (for Hopplum's Bounce Pad).
    GetAllies<public>(Caster:agent):[]fort_character =
        Playspace := GetPlayspace()
        Teams := Playspace.GetTeamCollection()
        Everyone := Playspace.GetParticipants()
        for (Other : Everyone, (Other = Caster or IsFriendly[Teams, Caster, Other]), Character := Other.GetFortCharacter[], Character.IsActive[]):
            Character

    EnemiesInSphere<public>(Caster:agent, Center:vector3, Radius:float):[]fort_character =
        Enemies := GetEnemies(Caster)
        for (Enemy : Enemies, Distance(Enemy.GetTransform().Translation, Center) <= Radius):
            Enemy

    EnemiesInCone<public>(Caster:agent, Origin:vector3, Dir:vector3, Reach:float, HalfAngle:float):[]fort_character =
        CosLimit := Cos(DegreesToRadians(HalfAngle))
        Enemies := GetEnemies(Caster)
        for (Enemy : Enemies, InFlatCone[Enemy.GetTransform().Translation, Origin, Dir, Reach, CosLimit]):
            Enemy

    EnemiesNearSegment<public>(Caster:agent, From:vector3, To:vector3, Radius:float):[]fort_character =
        Enemies := GetEnemies(Caster)
        for (Enemy : Enemies, DistanceToSegment(Enemy.GetTransform().Translation, From, To) <= Radius):
            Enemy

    # --- Doing things to characters -----------------------------------------------------

    # Throws a character: Push sideways, UpSpeed up, in metres per second. Runs on our
    # own mover (mover.verse), because the island's physics is off.
    Launch<public>(Target:fort_character, Push:vector3, UpSpeed:float):void =
        SetVelocity(Target, vector3{X := Push.X, Y := Push.Y, Z := UpSpeed})

    # Adds shield, never above the character's maximum.
    GiveShield<public>(Target:fort_character, Amount:float):void =
        Room := Target.GetMaxShield() - Target.GetShield()
        Added := if (Amount < Room) then Amount else Room
        if (Added > 0.0):
            Target.SetShield(Target.GetShield() + Added)

    # Freezes a character in place. Overlapping freezes keep the longest one.
    # Note: characters in stasis cannot be damaged, so deal damage before freezing.
    Freeze<public>(Target:fort_character, Seconds:float):void =
        spawn{ FreezeFor(Target, Seconds) }

    FreezeFor(Target:fort_character, Seconds:float)<suspends>:void =
        if (TargetAgent := Target.GetAgent[]):
            Until := GetSimulationElapsedTime() + Seconds
            Previous := FrozenUntil[TargetAgent] or 0.0
            if (set FrozenUntil[TargetAgent] = Max(Until, Previous)) {}
            SetVelocity(Target, vector3{})
            Target.PutInStasis(stasis_args{AllowTurning := false, AllowFalling := true, AllowEmotes := false})
            IceAt(Target.GetTransform().Translation)
            Sleep(Seconds)
            Now := GetSimulationElapsedTime()
            Latest := FrozenUntil[TargetAgent] or 0.0
            if (Now >= Latest - 0.05):
                Target.ReleaseFromStasis()

    # Fruit moves of Target hit Amount times harder for Seconds (weapons are not changed).
    BuffDamage<public>(Target:agent, Amount:float, Seconds:float):void =
        if (set BuffUntil[Target] = GetSimulationElapsedTime() + Seconds, set BuffAmount[Target] = Amount) {}

    TeamBuff<public>(Agent:agent)<transacts>:float =
        if (Until := BuffUntil[Agent], GetSimulationElapsedTime() < Until, Amount := BuffAmount[Agent]) then Amount else 1.0

    # Frostkiwi's Chill: the slow from the Chill movement modulator.
    Chill<public>(Target:fort_character):void =
        if (TargetAgent := Target.GetAgent[]):
            ChillModulator.Activate(TargetAgent)

    # --- VFX ----------------------------------------------------------------------------

    FireAt<public>(Position:vector3):void = PlayBurst(FireBursts, Position)
    DustAt<public>(Position:vector3):void = PlayBurst(DustBursts, Position)
    IceAt<public>(Position:vector3):void = PlayBurst(IceBursts, Position)

    PlayBurst(Spawners:[]vfx_spawner_device, Position:vector3):void =
        if (Spawners.Length > 0):
            set BurstCounter += 1
            if (Index := Mod[BurstCounter, Spawners.Length], Spawner := Spawners[Index]):
                if (Spawner.TeleportTo[Position, IdentityRotation()]) {}
                Spawner.Enable()
                Spawner.Restart()

    # A glowing ball flying from From to To in Seconds, with an arc of Arc cm at
    # the middle. Size 1.0 is about 1 m across. Returns when it lands.
    FlyOrb<public>(Color:color, Size:float, From:vector3, To:vector3, Seconds:float, Arc:float)<suspends>:void =
        if (Sim := GetSimulationEntity[]):
            Orb := StarStrike.MakeOrb(Sim, Color, 3.0)
            Total := Max(Seconds, 0.01)
            Begin := GetSimulationElapsedTime()
            loop:
                T := Clamp((GetSimulationElapsedTime() - Begin) / Total, 0.0, 1.0)
                Lift := 4.0 * Arc * T * (1.0 - T)
                Orb.SetPose(fx_pose{Position := LerpVector(From, To, T) + vector3{Z := Lift}, Scale := Uniform(Size), Fade := 1.0})
                if (T >= 1.0):
                    break
                Sleep(0.0)
            Orb.Remove()
        else:
            Sleep(Seconds)

    # A glowing shaft (spear, shard, jet) of Length cm whose tail moves from From to
    # To. Width 0.1 is about 20 cm thick. Returns when it arrives, then fades.
    FlyBeam<public>(Color:color, From:vector3, To:vector3, Seconds:float, BeamLength:float, Width:float)<suspends>:void =
        if (Sim := GetSimulationEntity[]):
            Piece := StarStrike.MakeBeam(Sim, Color, 4.0)
            Dir := UnitOr(To - From, vector3{Z := 1.0})
            Size := vector3{X := Width, Y := Width, Z := BeamLength / 100.0}
            StarStrike.Tween(Piece, Seconds, fx_pose{Position := From, Scale := Size, Fade := 1.0, Aim := option{Dir}}, fx_pose{Position := To, Scale := Size, Fade := 1.0, Aim := option{Dir}}, fx_ease.Linear)
            spawn{ StarStrike.FadeOutAndRemove(Piece, fx_pose{Position := To, Scale := Size, Fade := 1.0, Aim := option{Dir}}, 0.3) }
        else:
            Sleep(Seconds)

    # A glowing ball that stays at Spot until the caller removes it (mines, seeds,
    # traps). Empty when the glow meshes are not available.
    PlaceOrb(Color:color, Size:float, Spot:vector3):?fx_piece =
        if (Sim := GetSimulationEntity[]):
            Orb := StarStrike.MakeOrb(Sim, Color, 3.0)
            Orb.SetPose(fx_pose{Position := Spot, Scale := Uniform(Size), Fade := 1.0})
            return option{Orb}
        false

    # A flat ring that grows over the ground from FromRadius to ToRadius cm and fades.
    Ring<public>(Color:color, Center:vector3, FromRadius:float, ToRadius:float, Seconds:float):void =
        spawn{ RingLife(Color, Center, FromRadius, ToRadius, Seconds) }

    RingLife(Color:color, Center:vector3, FromRadius:float, ToRadius:float, Seconds:float)<suspends>:void =
        if (Sim := GetSimulationEntity[]):
            Piece := StarStrike.MakeBand(Sim, Color, 2.5, 0.92, 0.07, 0.0)
            Spot := Center + vector3{Z := 5.0}
            StarStrike.Tween(Piece, Seconds, fx_pose{Position := Spot, Scale := Uniform(FromRadius / 100.0), Fade := 1.0}, fx_pose{Position := Spot, Scale := Uniform(ToRadius / 100.0), Fade := 0.0}, fx_ease.Out)
            Piece.Remove()

    # Keeps a map indicator from Pool above Target for Seconds, or until the target is
    # eliminated. False when every indicator is in use.
    Track<public>(Pool:indicator_pool, Target:fort_character, Seconds:float):logic =
        Taken := Pool.Take()
        if (Index := Taken?, Indicator := Pool.Devices[Index]):
            spawn{ TrackLife(Pool, Index, Indicator, Target, Seconds) }
            return true
        false

    TrackLife(Pool:indicator_pool, Index:int, Indicator:map_indicator_device, Target:fort_character, Seconds:float)<suspends>:void =
        Indicator.Enable()
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= Seconds):
                break
            if (not Target.IsActive[]):
                break
            if (Indicator.TeleportTo[Target.GetTransform().Translation + vector3{Z := 120.0}, IdentityRotation()]) {}
            Sleep(0.1)
        Indicator.Disable()
        Pool.Release(Index)

    # --- Props ----------------------------------------------------------------------------

    # Borrows a prop from Pool, raises it from Depth cm below Position in RiseSeconds,
    # keeps it there HoldSeconds, sinks it and returns it to the pool.
    # False when every prop of the pool is out (the move still does its damage).
    RaiseProp<public>(Pool:prop_pool, Position:vector3, Facing:rotation, Depth:float, RiseSeconds:float, HoldSeconds:float):logic =
        Taken := Pool.Take()
        if (Index := Taken?, Prop := Pool.Props[Index], Home := Pool.Homes[Index]):
            spawn{ PropLife(Pool, Index, Prop, Home, Position, Facing, Depth, RiseSeconds, HoldSeconds) }
            return true
        false

    PropLife(Pool:prop_pool, Index:int, Prop:creative_prop, Home:transform, Position:vector3, Facing:rotation, Depth:float, RiseSeconds:float, HoldSeconds:float)<suspends>:void =
        Up := Pool.Place(Position, Facing)
        Low := Up - vector3{Z := Max(Depth, Pool.MinDepth)}
        if (Prop.TeleportTo[Low, Facing]) {}
        Prop.Show()
        Prop.MoveTo(transform{Translation := Up, Rotation := Facing, Scale := Home.Scale}, Max(RiseSeconds, 0.05))
        DustAt(Position)
        Sleep(HoldSeconds)
        Prop.MoveTo(transform{Translation := Low, Rotation := Facing, Scale := Home.Scale}, 0.35)
        if (Prop.TeleportTo[Home.Translation, Home.Rotation]) {}
        Pool.Release(Index)

    # Borrows a prop and flies it along an arc from From to To (Boulder Toss).
    # False when the pool is empty.
    ThrowProp<public>(Pool:prop_pool, From:vector3, To:vector3, Seconds:float, Arc:float):logic =
        Taken := Pool.Take()
        if (Index := Taken?, Prop := Pool.Props[Index], Home := Pool.Homes[Index]):
            spawn{ ThrowLife(Pool, Index, Prop, Home, From, To, Seconds, Arc) }
            return true
        false

    # Slides a prop upright from From to To in Seconds (Hazeplum decoys), then puts it back.
    WalkProp<public>(Pool:prop_pool, From:vector3, To:vector3, Facing:rotation, Seconds:float):logic =
        Taken := Pool.Take()
        if (Index := Taken?, Prop := Pool.Props[Index], Home := Pool.Homes[Index]):
            spawn{ WalkLife(Pool, Index, Prop, Home, From, To, Facing, Seconds) }
            return true
        false

    WalkLife(Pool:prop_pool, Index:int, Prop:creative_prop, Home:transform, From:vector3, To:vector3, Facing:rotation, Seconds:float)<suspends>:void =
        if (Prop.TeleportTo[Pool.Place(From, Facing), Facing]) {}
        Prop.Show()
        if (Distance(From, To) < 1.0):
            Sleep(Seconds)
        else:
            Prop.MoveTo(transform{Translation := Pool.Place(To, Facing), Rotation := Facing, Scale := Home.Scale}, Max(Seconds, 0.1))
        if (Prop.TeleportTo[Home.Translation, Home.Rotation]) {}
        Pool.Release(Index)

    ThrowLife(Pool:prop_pool, Index:int, Prop:creative_prop, Home:transform, From:vector3, To:vector3, Seconds:float, Arc:float)<suspends>:void =
        if (Prop.TeleportTo[From - vector3{Z := 150.0}, Home.Rotation]) {}
        Prop.Show()
        # Ripped out of the ground first.
        Prop.MoveTo(transform{Translation := From, Rotation := Home.Rotation, Scale := Home.Scale}, 0.25)
        Steps := 8
        for (Step := 1..Steps):
            T := Step * 1.0 / (Steps * 1.0)
            Point := LerpVector(From, To, T) + vector3{Z := 4.0 * Arc * T * (1.0 - T)}
            Spin := MakeRotation(vector3{Y := 1.0}, T * 6.0)
            Prop.MoveTo(transform{Translation := Point, Rotation := Spin, Scale := Home.Scale}, Seconds / (Steps * 1.0))
        DustAt(To)
        Sleep(0.8)
        Prop.MoveTo(transform{Translation := To - vector3{Z := 200.0}, Rotation := Home.Rotation, Scale := Home.Scale}, 0.4)
        if (Prop.TeleportTo[Home.Translation, Home.Rotation]) {}
        Pool.Release(Index)

    # --- Staging ---------------------------------------------------------------------

    PlaySound(Sounds:[]audio_player_device, Listener:agent):void =
        if (Sounds.Length > 0):
            set NextSound += 1
            if (Index := Mod[NextSound, Sounds.Length], Sound := Sounds[Index]):
                Sound.Play(Listener)

    FindAnimations(FruitId:string)<transacts>:?fruit_animation_set =
        for (Entry : FruitAnimations, Entry.FruitId = FruitId):
            return option{Entry}
        false

    PlayClip(Character:fort_character, Own:[]animation_sequence, Shared:[]animation_sequence, Index:int):void =
        if (Controller := Character.GetPlayAnimationController[]):
            if (Clip := Own[Index]):
                Controller.Play(Clip)
            else if (Clip := Shared[Index]):
                Controller.Play(Clip)

    # The moment a move starts: its animation and cast sound.
    StageCast<public>(Agent:agent, Character:fort_character, FruitId:string, Slot:int):void =
        Found := FindAnimations(FruitId)
        var Own:[]animation_sequence = array{}
        if (Entry := Found?):
            set Own = Entry.Moves
        PlayClip(Character, Own, CastAnimations, Slot - 1)
        PlaySound(CastSounds, Agent)

    # Build-up before an Ultimate: the caster is held in place, the world dims for them,
    # rings of the fruit's colour close in, the move's name appears. Then it fires.
    StageUltimate<public>(Agent:agent, Character:fort_character, FruitId:string, Color:color, Title:string)<suspends>:void =
        if (UltimateBuildUp <= 0.0):
            return
        Found := FindAnimations(FruitId)
        var Own:[]animation_sequence = array{}
        if (Entry := Found?):
            set Own = Entry.Charge
        PlayClip(Character, Own, ChargeAnimations, 0)
        PlaySound(UltimateSounds, Agent)
        PowerManager.Notify(Agent, Title)
        FocusFrame.BlendIn(Agent)
        Feet := Character.GetTransform().Translation - vector3{Z := 77.0}
        Character.PutInStasis(stasis_args{AllowTurning := true, AllowFalling := false, AllowEmotes := false})
        Ring(Color, Feet, 700.0, 60.0, UltimateBuildUp)
        Sleep(UltimateBuildUp * 0.5)
        Ring(Color, Feet, 450.0, 60.0, UltimateBuildUp * 0.5)
        Sleep(UltimateBuildUp * 0.5)
        Character.ReleaseFromStasis()
        Ring(Color, Feet, 60.0, 500.0, 0.25)
        FocusFrame.BlendOut(Agent)

    # The Ascension transformation: held in the air of the moment, three rings burst
    # outward, a pillar of light rises, then the form begins.
    StageAscension<public>(Agent:agent, Character:fort_character, FruitId:string, Color:color, Title:string)<suspends>:void =
        if (AscensionBuildUp <= 0.0):
            return
        Found := FindAnimations(FruitId)
        var Own:[]animation_sequence = array{}
        if (Entry := Found?):
            set Own = Entry.Ascension
        PlayClip(Character, Own, AscensionAnimations, 0)
        PlaySound(AscensionSounds, Agent)
        PowerManager.Notify(Agent, Title)
        FocusFrame.BlendIn(Agent)
        Feet := Character.GetTransform().Translation - vector3{Z := 77.0}
        Character.PutInStasis(stasis_args{AllowTurning := true, AllowFalling := false, AllowEmotes := false})
        Ring(Color, Feet, 900.0, 80.0, AscensionBuildUp * 0.6)
        Sleep(AscensionBuildUp * 0.6)
        spawn{ FlyBeam(Color, Feet, Feet + vector3{Z := 1200.0}, AscensionBuildUp * 0.4, 1200.0, 0.35) }
        Ring(Color, Feet, 60.0, 400.0, 0.3)
        Sleep(AscensionBuildUp * 0.2)
        Ring(Color, Feet, 60.0, 700.0, 0.35)
        Sleep(AscensionBuildUp * 0.2)
        Ring(Color, Feet, 60.0, 1100.0, 0.45)
        Character.ReleaseFromStasis()
        FocusFrame.BlendOut(Agent)

    # A pulse of the fruit's colour at the caster's feet, once a second, for as long as
    # the Ascension lasts.
    AscensionAura<public>(Character:fort_character, Color:color, Seconds:float)<suspends>:void =
        Begin := GetSimulationElapsedTime()
        loop:
            if (GetSimulationElapsedTime() - Begin >= Seconds):
                break
            if (not Character.IsActive[]):
                break
            Feet := Character.GetTransform().Translation - vector3{Z := 77.0}
            Ring(Color, Feet, 60.0, 220.0, 0.6)
            Sleep(1.0)

    # Every hit of a fruit move: a spark in the fruit's colour, sized to the damage. A
    # heavy hit also stops the victim for a beat (hit-stop), flashes the attacker's
    # screen and rings the ground.
    StageHit<public>(Attacker:agent, Target:fort_character, Amount:float, Color:color):void =
        Spot := Target.GetTransform().Translation
        Heavy:logic = if (Amount >= HeavyHitDamage) then true else false
        Size := Clamp(Amount / 60.0, 0.25, 1.4)
        spawn{ Spark(Color, Spot + vector3{Z := 20.0}, Size) }
        if (Heavy?):
            Ring(Color, Spot - vector3{Z := 77.0}, 40.0, 260.0 * Size, 0.25)
            PlaySound(HeavyHitSounds, Attacker)
            spawn{ ImpactFlash(Attacker) }
            if (HitStopSeconds > 0.0):
                spawn{ HitStop(Target) }
        else:
            PlaySound(HitSounds, Attacker)

    # A burst that swells and fades in 0.18 s.
    Spark(Color:color, Spot:vector3, Size:float)<suspends>:void =
        if (Sim := GetSimulationEntity[]):
            Piece := StarStrike.MakeOrb(Sim, Color, 4.0)
            StarStrike.Tween(Piece, 0.18, fx_pose{Position := Spot, Scale := Uniform(Size * 0.3), Fade := 1.0}, fx_pose{Position := Spot, Scale := Uniform(Size * 1.6), Fade := 0.0}, fx_ease.Out)
            Piece.Remove()

    ImpactFlash(Attacker:agent)<suspends>:void =
        ImpactFrame.BlendIn(Attacker)
        Sleep(0.1)
        ImpactFrame.BlendOut(Attacker)

    # Holds the victim still for a beat, then gives back the speed the move gave them,
    # so the knockback starts after the pause. Skipped for a victim that is frozen
    # already. A character in stasis cannot be damaged, so the next hit of a combo
    # within this beat does nothing.
    HitStop(Target:fort_character)<suspends>:void =
        # Wait one tick: the move sets its knockback right after the hit.
        Sleep(0.0)
        if (Target.IsActive[], TargetAgent := Target.GetAgent[]):
            Frozen := FrozenUntil[TargetAgent] or 0.0
            if (GetSimulationElapsedTime() >= Frozen):
                Speed := GetVelocity(Target)
                SetVelocity(Target, vector3{})
                Target.PutInStasis(stasis_args{AllowTurning := false, AllowFalling := false, AllowEmotes := false})
                Sleep(HitStopSeconds)
                StillFrozen := FrozenUntil[TargetAgent] or 0.0
                # A Freeze that started during the pause keeps its own stasis.
                if (GetSimulationElapsedTime() >= StillFrozen):
                    Target.ReleaseFromStasis()
                    if (Target.IsActive[]):
                        SetVelocity(Target, Speed)

    # --- Ability bar -------------------------------------------------------------------

    AddAbilityBar(Player:player):void =
        if (not Bars[Player]):
            Bar := MakeAbilityBar()
            Bar.Show(Player)
            if (set Bars[Player] = Bar) {}
            if (HideFortniteWeaponBar?):
                HideWeaponBar(GetPlayspace(), Player)

    # Five times a second: which fruit each player has, and how long each move still
    # needs. Move 1's cooldown lives in the power manager, the others here.
    AbilityBarLoop()<suspends>:void =
        loop:
            Now := GetSimulationElapsedTime()
            for (Agent -> Bar : Bars):
                RefreshAbilityBar(Agent, Bar, Now)
            Sleep(0.2)

    RefreshAbilityBar(Agent:agent, Bar:ability_bar, Now:float):void =
        if (Fruit := PowerManager.GetActiveFruit[Agent]):
            SyncCooldowns(Agent, Fruit.FruitId)
            FirstReady := PowerManager.ReadyAt[Agent] or 0.0
            if (Element := element_fruit[Fruit]):
                if (Bar.FruitId <> Fruit.FruitId):
                    Bar.SetFruit(Fruit.FruitId, AbilityKeys, Element.MoveNames + array{"Ascension"}, Fruit.CoreColor)
                Bar.SetState(0, FirstReady - Now, Fruit.GetCooldown(Agent), "")
                for (Slot := MoveSlot2..UltimateSlot):
                    Bar.SetState(Slot - 1, GetReadyAt(Agent, Slot) - Now, Element.GetMoveCooldown(Agent, Slot), "")
                Stars := Element.GetStarLevel(Agent)
                Unlocked := HasAscension(Stars)
                Active := Element.IsAscended(Agent)
                Note := if (not Unlocked?) then "LOCKED" else if (Active?) then "ACTIVE" else ""
                Bar.SetState(4, GetReadyAt(Agent, AscensionSlot) - Now, Element.GetMoveCooldown(Agent, AscensionSlot), Note)
            else:
                if (Bar.FruitId <> Fruit.FruitId):
                    Bar.SetFruit(Fruit.FruitId, AbilityKeys, array{Fruit.DisplayName}, Fruit.CoreColor)
                Bar.SetState(0, FirstReady - Now, Fruit.GetCooldown(Agent), "")
        else if (Bar.FruitId <> ""):
            Bar.SetFruit("", AbilityKeys, array{}, SparkGold)

