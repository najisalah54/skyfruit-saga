using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

AnchorCore<public>:color = MakeColorFromSRGBValues(255, 170, 110)
AnchorIron<public>:color = MakeColorFromSRGBValues(90, 130, 170)

# Anchor Apricot (Rare, control): one anchor that holds a place for your team.
#   Passive   None: the anchor is the whole fruit
#   Move 1    Drop Anchor: an anchor for 10 s, enemies within 6 m are slowed
#   Move 2    Chain Yank: enemies near the anchor are dragged onto it
#   Move 3    Reel In: you fly to your anchor
#   Ultimate  Anchor Crash: the anchor explodes
#   Ascension You and teammates within 15 m blink to the anchor
#   Downside  The anchor can be destroyed: an enemy that walks onto it breaks it
#
# Verse cannot read damage on a prop or effect, so "destructible" is an enemy standing
# within 1.5 m of the anchor for a moment.
anchor_apricot<public> := class(element_fruit):
    FruitId<override>:string = "anchor_apricot"
    DisplayName<override>:string = "Anchor Apricot"
    CooldownSeconds<override>:float = 12.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = AnchorCore
    Tagline<override>:string = "Hold the spot, then bring everyone to it"
    # Harbour card: cream to apricot, navy outline, steel-blue ring.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(255, 249, 240)
        PanelBottom := MakeColorFromSRGBValues(255, 214, 176)
        Stroke := MakeColorFromSRGBValues(20, 40, 74)
        Shadow := MakeColorFromSRGBValues(170, 180, 200)
        RingStart := MakeColorFromSRGBValues(210, 226, 240)
        RingFill := option{AnchorIron}
    MoveNames<override>:[]string = array{"Drop Anchor", "Chain Yank", "Reel In", "Anchor Crash"}
    MoveCooldowns<override>:[]float = array{12.0, 8.0, 7.0, 45.0}
    AscensionSeconds<override>:float = 1.0

    AnchorSeconds:float = 10.0
    SlowRadius:float = 600.0
    BreakRadius:float = 150.0

    # Per player: where the anchor is (on the ground) and when it ends. An anchor
    # with an end time in the past is gone.
    var AnchorSpot:[agent]vector3 = map{}
    var AnchorUntil:[agent]float = map{}

    GetAnchor(Agent:agent)<decides><transacts>:vector3 =
        Until := AnchorUntil[Agent]
        GetSimulationElapsedTime() < Until
        AnchorSpot[Agent]

    ClearAnchor(Agent:agent):void =
        if (set AnchorUntil[Agent] = 0.0) {}

    OnUnequipped<override>(Agent:agent):void =
        ClearAnchor(Agent)

    # Moves 2, 3 and the Ultimate need an anchor.
    CanUseMove<override>(Agent:agent, Slot:int):logic =
        if (Slot = MoveSlot1 or Slot = AscensionSlot):
            return true
        if (GetAnchor[Agent]):
            return true
        if (K := Kit?):
            K.PowerManager.Refuse(Agent, "No anchor", "Use Drop Anchor first", false)
        false

    AnchorLife(Ctx:move_context, Spot:vector3, Until:float, Radius:float)<suspends>:void =
        K := Ctx.Kit
        Orb := K.PlaceOrb(AnchorIron, 0.8, Spot + vector3{Z := 60.0})
        var Tick:int = 0
        loop:
            # Replaced by a newer anchor, crashed, or timed out.
            Current := AnchorUntil[Ctx.Agent] or 0.0
            if (Current <> Until or GetSimulationElapsedTime() >= Until):
                break
            Chest := Spot + vector3{Z := 77.0}
            Breakers := K.EnemiesInSphere(Ctx.Agent, Chest, BreakRadius)
            if (Breakers.Length > 0):
                ClearAnchor(Ctx.Agent)
                K.Ring(AnchorIron, Spot, 150.0, 30.0, 0.3)
                Notify(Ctx, "Your anchor was broken")
                break
            if (Mod[Tick, 5] = 0):
                K.Ring(AnchorCore, Spot, Radius, Radius * 0.95, 0.5)
                Group1 := K.EnemiesInSphere(Ctx.Agent, Chest, Radius)
                for (Target : Group1):
                    K.Chill(Target)
            set Tick += 1
            Sleep(0.1)
        if (Piece := Orb?):
            Piece.Remove()

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return DropAnchor(Ctx)
        if (Slot = MoveSlot2):
            return ChainYank(Ctx)
        if (Slot = MoveSlot3):
            return ReelIn(Ctx)
        AnchorCrash(Ctx)

    # Move 1, Drop Anchor: an anchor for 10 s. Enemies within 6 m are slowed (Chill).
    # A new anchor replaces the old one.
    #   A Drop          at your feet
    #   B Cast          thrown 12 m ahead (fast)
    #   C Heavy Anchor  big version: 9 m slow, and 20 damage where it lands
    DropAnchor(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        Spot := if (Variant = 1) then Ctx.Feet + Ctx.Forward * 1200.0 else Ctx.Feet
        if (Variant = 1):
            K.FlyOrb(AnchorIron, 0.8, Ctx.Origin, Spot + vector3{Z := 60.0}, 0.35, 200.0)
        Radius := if (Variant = 2) then 900.0 else SlowRadius
        if (Variant = 2):
            K.DustAt(Spot)
            HitInSphere(Ctx, Spot + vector3{Z := 77.0}, 300.0, 20.0, array{})
        Until := GetSimulationElapsedTime() + AnchorSeconds
        if (set AnchorSpot[Ctx.Agent] = Spot) {}
        if (set AnchorUntil[Ctx.Agent] = Until) {}
        spawn{ AnchorLife(Ctx, Spot, Until, Radius) }
        Print("[Anchor Apricot] Drop Anchor version {Variant}")
        true

    # Move 2, Chain Yank: enemies within 10 m of the anchor are dragged onto it, 20 damage.
    #   A Yank          dragged to the anchor
    #   B Snap          dragged and held 0.8 s (big version)
    #   C Long Chain    15 m, 15 damage (fast)
    ChainYank(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        K := Ctx.Kit
        if (Spot := GetAnchor[Ctx.Agent]):
            Chest := Spot + vector3{Z := 77.0}
            Reach := if (Variant = 2) then 1500.0 else 1000.0
            YankDamage := if (Variant = 2) then 15.0 else 20.0
            K.Ring(AnchorIron, Spot, Reach, 60.0, 0.3)
            Targets := K.EnemiesInSphere(Ctx.Agent, Chest, Reach)
            for (Target : Targets):
                There := Target.GetTransform().Translation
                spawn{ K.FlyBeam(AnchorIron, Chest, There, 0.15, 150.0, 0.04) }
                PullSpeed := Clamp(Distance(There, Chest) / 40.0, 6.0, 30.0)
                HitEnemy(Ctx, Target, YankDamage)
                K.Launch(Target, FlatDirection(Chest - There) * PullSpeed, 4.0)
            if (Variant = 1):
                Sleep(0.4)
                for (Target : Targets, Target.IsActive[]):
                    K.Freeze(Target, 0.8)
            Print("[Anchor Apricot] Chain Yank version {Variant} on {Targets.Length}")
            return true
        false

    # Move 3, Reel In: you fly to your anchor.
    #   A Reel          a fast arc to the anchor
    #   B Swing Kick    you also hit enemies within 3 m of the anchor for 25 on arrival
    #   C Recall        low health: blink there at once and heal 20
    ReelIn(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 2, 1)
        K := Ctx.Kit
        if (Spot := GetAnchor[Ctx.Agent]):
            Chest := Spot + vector3{Z := 77.0}
            spawn{ K.FlyBeam(AnchorIron, Ctx.Origin, Chest, 0.15, 150.0, 0.04) }
            if (Variant = 2):
                if (Ctx.Character.TeleportTo[Chest + vector3{Z := 20.0}, FacingYaw(Ctx.Forward)]) {}
                Ctx.Character.Heal(20.0)
                Print("[Anchor Apricot] Recall")
                return true
            Gap := Distance(Chest, Ctx.Origin)
            ReelSpeed := Clamp(Gap / 45.0, 8.0, 40.0)
            K.Launch(Ctx.Character, FlatDirection(Chest - Ctx.Origin) * ReelSpeed, 9.0)
            if (Variant = 1):
                Sleep(0.4)
                WaitForLanding(Ctx.Character, 1.5)
                K.Ring(AnchorCore, Spot, 30.0, 300.0, 0.25)
                HitInSphere(Ctx, Chest, 300.0, 25.0, array{})
            Print("[Anchor Apricot] Reel In version {Variant}")
            return true
        false

    # Ultimate, Anchor Crash: the anchor explodes: 8 m, 60 damage, enemies thrown. The
    # anchor is gone after.
    #   A Crash         one explosion
    #   B Undertow      enemies are dragged in first, then it explodes
    #   C Keel Haul     big version: 11 m, and the anchor stays
    AnchorCrash(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        if (Spot := GetAnchor[Ctx.Agent]):
            Chest := Spot + vector3{Z := 77.0}
            BaseRadius := if (Variant = 2) then 1100.0 else 800.0
            Radius := BaseRadius * Ctx.Power
            if (Variant = 1):
                K.Ring(AnchorIron, Spot, Radius * 1.3, 60.0, 0.4)
                Group2 := K.EnemiesInSphere(Ctx.Agent, Chest, Radius * 1.3)
                for (Target : Group2):
                    There := Target.GetTransform().Translation
                    K.Launch(Target, FlatDirection(Chest - There) * 14.0, 4.0)
                Sleep(0.5)
            K.Ring(AnchorCore, Spot, 50.0, Radius, 0.45)
            K.DustAt(Spot)
            Hit := LaunchAround(Ctx, Spot, Radius, 60.0, 13.0, array{})
            if (Variant <> 2):
                ClearAnchor(Ctx.Agent)
            Print("[Anchor Apricot] Anchor Crash version {Variant}, {Hit.Length} hits")
            return true
        false

    # Ascension: you and teammates within 15 m blink to the anchor. Without an anchor,
    # one is dropped at your feet first (so the blink brings your team to you).
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        K := Ctx.Kit
        var Spot:vector3 = Ctx.Feet
        if (Found := GetAnchor[Ctx.Agent]):
            set Spot = Found
        else:
            Until := GetSimulationElapsedTime() + AnchorSeconds
            if (set AnchorSpot[Ctx.Agent] = Spot) {}
            if (set AnchorUntil[Ctx.Agent] = Until) {}
            spawn{ AnchorLife(Ctx, Spot, Until, SlowRadius) }
        Notify(Ctx, "All hands to the anchor")
        K.Ring(AnchorCore, Ctx.Feet, 1500.0, 60.0, 0.4)
        var Count:int = 0
        Group3 := K.GetAllies(Ctx.Agent)
        for (Friend : Group3, Distance(Friend.GetTransform().Translation, Ctx.Origin) <= 1500.0):
            Offset := RotateYaw(vector3{X := 120.0}, Count * 60.0)
            if (Friend.TeleportTo[Spot + Offset + vector3{Z := 100.0}, Friend.GetTransform().Rotation]) {}
            set Count += 1
        K.Ring(AnchorCore, Spot, 60.0, 400.0, 0.4)
        Print("[Anchor Apricot] Recalled {Count}")
