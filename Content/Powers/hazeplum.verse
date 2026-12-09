using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }

HazeCore<public>:color = MakeColorFromSRGBValues(150, 110, 200)

# Hazeplum (Rare, stealth): vanish, leave a decoy, strike from the mist.
#   Passive   Hits from the mist: +30% damage while you are invisible
#   Move 1    Haze: invisible for 2 s, a decoy stays where you stood
#   Move 2    Mist Strike: appear behind an enemy and hit
#   Move 3    Haze Cloud: a cloud that slows and hurts enemies inside
#   Ultimate  Phantom Rush: vanish and strike up to 4 enemies
#   Ascension 3 running decoys, and you are invisible for 5 s
#   Downside  No shield for 2 s after you reappear
#
# Invisible = fort_character.Hide(): other players do not see you, but you are not
# immune and AI may still know where you are. Decoys are props from the kit's DecoyProps
# pool; without props the move works, only the decoy is missing.
hazeplum<public> := class(element_fruit):
    FruitId<override>:string = "hazeplum"
    DisplayName<override>:string = "Hazeplum"
    CooldownSeconds<override>:float = 12.0
    Rarity<override>:fruit_rarity = fruit_rarity.rare
    CoreColor<override>:color = HazeCore
    Tagline<override>:string = "Now you see me, now you don't"
    # Mist card: pale lilac to dusk purple, near-black plum outline.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(248, 244, 255)
        PanelBottom := MakeColorFromSRGBValues(212, 196, 240)
        Stroke := MakeColorFromSRGBValues(44, 22, 70)
        Shadow := MakeColorFromSRGBValues(160, 140, 200)
        RingStart := MakeColorFromSRGBValues(236, 226, 255)
        RingFill := option{MakeColorFromSRGBValues(110, 70, 170)}
    MoveNames<override>:[]string = array{"Haze", "Mist Strike", "Haze Cloud", "Phantom Rush"}
    MoveCooldowns<override>:[]float = array{12.0, 8.0, 11.0, 45.0}
    AscensionSeconds<override>:float = 5.0

    MistBonus:float = 1.3
    ShieldGap:float = 2.0

    var HiddenUntil:[agent]float = map{}

    IsHidden(Agent:agent)<transacts>:logic =
        if (Until := HiddenUntil[Agent], GetSimulationElapsedTime() < Until):
            return true
        false

    DamageBonus<override>(Agent:agent)<transacts>:float =
        if (IsHidden(Agent)?):
            return MistBonus
        1.0

    OnUnequipped<override>(Agent:agent):void =
        if (set HiddenUntil[Agent] = 0.0) {}
        if (Character := Agent.GetFortCharacter[]):
            Character.Show()

    # Invisible for Seconds. Overlapping vanishes keep the longest one. When it ends
    # you reappear and have no shield for 2 s (it comes back after).
    Vanish(Ctx:move_context, Seconds:float):void =
        Until := GetSimulationElapsedTime() + Seconds
        Previous := HiddenUntil[Ctx.Agent] or 0.0
        if (Until > Previous):
            if (set HiddenUntil[Ctx.Agent] = Until) {}
            Ctx.Character.Hide()
            spawn{ Reappear(Ctx, Until) }

    Reappear(Ctx:move_context, Until:float)<suspends>:void =
        Sleep(Until - GetSimulationElapsedTime())
        Latest := HiddenUntil[Ctx.Agent] or 0.0
        # A later vanish took over, or the fruit was swapped.
        if (Latest <> Until):
            return
        Ctx.Character.Show()
        Kept := Ctx.Character.GetShield()
        Ctx.Character.SetShield(0.0)
        Sleep(ShieldGap)
        if (Ctx.Character.IsActive[]):
            Ctx.Kit.GiveShield(Ctx.Character, Kept)

    # A decoy that stands still (From = To) or runs from From to To.
    Decoy(Ctx:move_context, From:vector3, To:vector3, Seconds:float):void =
        Facing := if (Distance(From, To) > 1.0) then FacingYaw(To - From) else FacingYaw(Ctx.Forward)
        Ctx.Kit.WalkProp(Ctx.Kit.Decoys, From, To, Facing, Seconds)

    RunMove<override>(Ctx:move_context, Slot:int)<suspends>:logic =
        if (Slot = MoveSlot1):
            return Haze(Ctx)
        if (Slot = MoveSlot2):
            return MistStrike(Ctx)
        if (Slot = MoveSlot3):
            return HazeCloud(Ctx)
        PhantomRush(Ctx)

    # Move 1, Haze: invisible for 2 s, a decoy stays behind for 3 s.
    #   A Fade          the decoy stands where you stood
    #   B Feint         the decoy runs 12 m where you were facing (fast)
    #   C Smoke Jump    in the air or at low health: you are also thrown 8 m back
    Haze(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, 2, 1, -1)
        K := Ctx.Kit
        K.Ring(HazeCore, Ctx.Feet, 150.0, 40.0, 0.3)
        Vanish(Ctx, 2.0)
        if (Variant = 1):
            Decoy(Ctx, Ctx.Feet, Ctx.Feet + Ctx.Forward * 1200.0, 3.0)
        else:
            Decoy(Ctx, Ctx.Feet, Ctx.Feet, 3.0)
        if (Variant = 2 or Ctx.LowHealth?):
            K.Launch(Ctx.Character, Ctx.Forward * -12.0, 6.0)
        Print("[Hazeplum] Haze version {Variant}")
        true

    # Move 2, Mist Strike: appear behind the nearest enemy within 15 m in front, 35 damage
    # (45 with the mist bonus if you were invisible).
    #   A Backstab      one hit
    #   B Twin Cut      two hits of 20 (fast)
    #   C Fade Out      big version: you vanish again for 1 s after the hit
    MistStrike(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        K := Ctx.Kit
        Nearest1 := NearestInFront(Ctx, 1500.0 * Ctx.Power, 35.0)
        if (Target := Nearest1?):
            Spot := Target.GetTransform().Translation
            Facing := Target.GetTransform().Rotation.GetLocalForward()
            Behind := Spot - FlatDirection(Facing) * 150.0
            K.Ring(HazeCore, Ctx.Feet, 120.0, 30.0, 0.2)
            if (Ctx.Character.TeleportTo[Behind, FacingYaw(Spot - Behind)]) {}
            K.Ring(HazeCore, Behind - vector3{Z := 77.0}, 30.0, 120.0, 0.2)
            if (Variant = 1):
                HitEnemy(Ctx, Target, 20.0)
                Sleep(0.2)
                HitEnemy(Ctx, Target, 20.0)
            else:
                HitEnemy(Ctx, Target, 35.0)
            if (Variant = 2):
                Vanish(Ctx, 1.0)
            Print("[Hazeplum] Mist Strike version {Variant}")
            return true
        Notify(Ctx, "No enemy in front")
        false

    # Move 3, Haze Cloud: a 6 m cloud for 4 s. Enemies inside are slowed (Chill) and take
    # 8 damage a second.
    #   A Cloud         around you
    #   B Thrown Cloud  10 m ahead, where you aim
    #   C Thick Cloud   big version: 8 m, and you are invisible while inside
    HazeCloud(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, 1, 2)
        Center := if (Variant = 1) then Ctx.Feet + Ctx.Forward * 1000.0 else Ctx.Feet
        BaseRadius := if (Variant = 2) then 800.0 else 600.0
        Thick:logic = if (Variant = 2) then true else false
        spawn{ CloudLife(Ctx, Center, BaseRadius * Ctx.Power, Thick) }
        Print("[Hazeplum] Haze Cloud version {Variant}")
        true

    CloudLife(Ctx:move_context, Center:vector3, Radius:float, Thick:logic)<suspends>:void =
        K := Ctx.Kit
        for (Tick := 1..4):
            K.Ring(HazeCore, Center, Radius, Radius * 0.9, 1.0)
            K.Ring(HazeCore, Center, Radius * 0.5, Radius * 0.6, 1.0)
            Group2 := K.EnemiesInSphere(Ctx.Agent, Center + vector3{Z := 77.0}, Radius)
            for (Target : Group2):
                HitEnemy(Ctx, Target, 8.0)
                K.Chill(Target)
            if (Thick?, Ctx.Character.IsActive[]):
                Gap := Distance(Ctx.Character.GetTransform().Translation, Center + vector3{Z := 77.0})
                if (Gap <= Radius):
                    Vanish(Ctx, 1.1)
            Sleep(1.0)

    # Ultimate, Phantom Rush: vanish and strike the 4 nearest enemies within 20 m, 30 each,
    # then end up where you started.
    #   A Rush          4 strikes
    #   B Stay          you stay at the last enemy instead
    #   C Mirage        big version: a decoy is left at every enemy you hit
    PhantomRush(Ctx:move_context)<suspends>:logic =
        Variant := PickVariant(Ctx, 3, -1, -1, 2)
        K := Ctx.Kit
        Targets := NearestEnemies(Ctx, 2000.0 * Ctx.Power, 180.0, 4)
        if (Targets.Length = 0):
            Notify(Ctx, "No enemy nearby")
            return false
        Home := Ctx.Origin
        HomeFacing := FacingYaw(Ctx.Forward)
        Vanish(Ctx, Targets.Length * 0.25 + 0.5)
        for (Target : Targets, Target.IsActive[]):
            Spot := Target.GetTransform().Translation
            Side := FlatDirection(Spot - Ctx.Character.GetTransform().Translation)
            Beside := Spot - Side * 130.0
            if (Ctx.Character.TeleportTo[Beside, FacingYaw(Side)]) {}
            K.Ring(HazeCore, Spot - vector3{Z := 77.0}, 30.0, 150.0, 0.2)
            HitEnemy(Ctx, Target, 30.0)
            if (Variant = 2):
                Under := Beside - vector3{Z := 77.0}
                Decoy(Ctx, Under, Under, 3.0)
            Sleep(0.25)
        if (Variant <> 1):
            if (Ctx.Character.TeleportTo[Home, HomeFacing]) {}
        Print("[Hazeplum] Phantom Rush version {Variant} on {Targets.Length}")
        true

    # Ascension: you are invisible for 5 s and 3 decoys run off in different directions.
    RunAscension<override>(Ctx:move_context)<suspends>:void =
        Notify(Ctx, "Mirage: 3 decoys")
        Ctx.Kit.Ring(HazeCore, Ctx.Feet, 200.0, 40.0, 0.4)
        Vanish(Ctx, AscensionSeconds)
        for (Index := -1..1):
            Dir := RotateYaw(Ctx.Forward, Index * 50.0)
            Decoy(Ctx, Ctx.Feet, Ctx.Feet + Dir * 2500.0, AscensionSeconds)
        Sleep(AscensionSeconds)
        Print("[Hazeplum] Mirage ended")
