using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /Verse.org/SceneGraph }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /slappy_salah@fortnite.com/skyfruitsaga/FX/Meshes }
using { /slappy_salah@fortnite.com/skyfruitsaga/FX/Materials }

# Where an FX piece is at one end of a tween.
fx_pose := struct:
    Position:vector3
    Scale:vector3
    Fade:float
    # Turn around the vertical axis, in degrees.
    Spin:float = 0.0
    # Points the mesh's up axis along this direction instead (used by star tails).
    Aim:?vector3 = false

fx_ease := enum:
    Linear
    # Fast start, soft landing.
    Out
    # Slow start, fast end (falling).
    In

Ease(Kind:fx_ease, T:float)<transacts>:float =
    case (Kind):
        fx_ease.Out => 1.0 - (1.0 - T) * (1.0 - T) * (1.0 - T)
        fx_ease.In => T * T
        fx_ease.Linear => T

LerpVector(A:vector3, B:vector3, T:float)<transacts>:vector3 = A + (B - A) * T

# Unit vector along V on the ground plane; +X when V is (almost) vertical.
FlatDirection(V:vector3)<transacts>:vector3 =
    Length := Sqrt(V.X * V.X + V.Y * V.Y)
    if (Length < 1.0) then vector3{X := 1.0} else vector3{X := V.X / Length, Y := V.Y / Length}

Uniform(S:float)<transacts>:vector3 = vector3{X := S, Y := S, Z := S}

# Rotation that turns the up axis (+Z) to point along Dir.
AimUp(Dir:vector3)<transacts>:rotation =
    Flat := Sqrt(Dir.X * Dir.X + Dir.Y * Dir.Y)
    if (Flat < 0.001):
        return IdentityRotation()
    Axis := vector3{X := -Dir.Y / Flat, Y := Dir.X / Flat, Z := 0.0}
    MakeRotation(Axis, ArcTan(Flat, Dir.Z))

# One glowing mesh in the world (a Scene Graph entity) and the material it glows with.
fx_piece := class:
    Entity:entity
    Band:?M_FX_Band = false
    Beam:?M_FX_Beam = false
    Orb:?M_FX_Orb = false
    Star:?M_FX_Star = false

    SetFade(Fade:float):void =
        F := Clamp(Fade, 0.0, 1.0)
        if (M := Band?) then set M.Fade = F
        if (M := Beam?) then set M.Fade = F
        if (M := Orb?) then set M.Fade = F
        if (M := Star?) then set M.Fade = F

    SetPose(Pose:fx_pose):void =
        Rotation := if (Dir := Pose.Aim?) then AimUp(Dir) else MakeRotation(vector3{Z := 1.0}, DegreesToRadians(Pose.Spin))
        Entity.SetGlobalTransform(FromTransform(transform{Translation := Pose.Position, Rotation := Rotation, Scale := Pose.Scale}))
        SetFade(Pose.Fade)

    Remove():void =
        Entity.RemoveFromParent()

# The "Sterinslag" (star strike): how eating a new Skyfruit looks, about 1.7 s.
#   0.0 - 0.2  Tap      the fruit swells and a halo blooms around it
#   0.2 - 0.5  Launch   it shoots straight up out of view, leaving a light streak
#   0.45- 0.8  Marker   a light circle grows under the player's feet
#   0.6 - 0.95 Fall     a shooting star comes down on the player from the sky ahead
#   0.9        Impact   light pillar in the power colour, shockwave ring, flash, burst
#   0.9 - 2.3  Aura     a soft glow stays around the player while the title card shows
# A fruit you already own plays the short "glitter" version instead: gold sparks
# stream into your chest (0.5 s).
# Everything is built from four FX meshes with additive glow materials
# (Art/FX/make_fx_meshes.py and make_fx_materials.py), spawned as Scene Graph
# entities and removed when done. No custom player animation.
star_strike_device<public> := class(creative_device):
    # Burst played at the player's feet on impact.
    @editable ImpactVFX:vfx_spawner_device = vfx_spawner_device{}
    # Multiplies every duration. Only for checking the effect frame by frame.
    @editable TimeScale:float = 1.0

    # From a character's position (its capsule centre) down to its feet.
    FeetDrop:float = 77.0
    # How high the fruit flies and the star falls from.
    SkyHeight:float = 2400.0

    # Plays the full strike. Returns at the moment of impact, so the caller can
    # grant the power exactly when the star hits. The aftermath plays on by itself.
    Strike<public>(Character:fort_character, Fruit:creative_prop, Core:color)<suspends>:void =
        if (Sim := GetSimulationEntity[]):
            StrikeIn(Sim, Character, Fruit, Core)
        else:
            Print("[StarStrike] no simulation entity")
            Fruit.Hide()

    StrikeIn(Sim:entity, Character:fort_character, Fruit:creative_prop, Core:color)<suspends>:void =
        Start := Fruit.GetTransform().Translation
        Feet := Character.GetTransform().Translation - vector3{Z := FeetDrop}

        # 0.0 - 0.2: tap.
        Halo := MakeOrb(Sim, Core, 1.5)
        spawn{ Fruit.MoveTo(transform{Translation := Start, Rotation := IdentityRotation(), Scale := Uniform(1.3)}, Seconds(0.2)) }
        Tween(Halo, 0.2, fx_pose{Position := Start, Scale := Uniform(0.2), Fade := 0.0}, fx_pose{Position := Start, Scale := Uniform(1.2), Fade := 1.0}, fx_ease.Out)

        # 0.2 - 0.5: launch, with a thin streak that stretches behind the fruit.
        Top := Start + vector3{Z := SkyHeight}
        Streak := MakeBeam(Sim, Core, 3.0)
        spawn{ Fruit.MoveTo(transform{Translation := Top, Rotation := IdentityRotation(), Scale := Uniform(0.6)}, Seconds(0.3)) }
        spawn{ Tween(Halo, 0.3, fx_pose{Position := Start, Scale := Uniform(1.2), Fade := 1.0}, fx_pose{Position := Top, Scale := Uniform(1.0), Fade := 0.6}, fx_ease.Linear) }
        Tween(Streak, 0.3, fx_pose{Position := Start, Scale := vector3{X := 0.1, Y := 0.1, Z := 0.0}, Fade := 1.0}, fx_pose{Position := Start, Scale := vector3{X := 0.1, Y := 0.1, Z := SkyHeight / 100.0}, Fade := 1.0}, fx_ease.Linear)
        Fruit.Hide()
        Halo.Remove()
        spawn{ FadeOutAndRemove(Streak, fx_pose{Position := Start, Scale := vector3{X := 0.1, Y := 0.1, Z := SkyHeight / 100.0}, Fade := 1.0}, 0.35) }

        # 0.5 - 0.8: the marker circle grows under the player.
        Marker := MakeBand(Sim, Core, 2.0, 0.8, 0.1, 0.35)
        spawn{ Tween(Marker, 0.3, fx_pose{Position := Feet + vector3{Z := 4.0}, Scale := Uniform(0.0), Fade := 0.0}, fx_pose{Position := Feet + vector3{Z := 4.0}, Scale := Uniform(1.4), Fade := 1.0, Spin := 90.0}, fx_ease.Out) }
        SleepScaled(0.1)

        # 0.6 - 0.95: the star comes down on the player like a shooting star, from
        # high up beyond the fruit, so it crosses the screen instead of dropping
        # straight down out of view. A tail of light trails behind it.
        Chest := Character.GetTransform().Translation
        Ahead := FlatDirection(Start - Chest)
        StrikeTop := Chest + Ahead * 1800.0 + vector3{Z := 1000.0}
        Back := (StrikeTop - Chest) / Distance(StrikeTop, Chest)
        StarPiece := MakeStar(Sim, Core)
        StarHalo := MakeOrb(Sim, Core, 1.5)
        StarTail := MakeBeam(Sim, Core, 2.5)
        Tail := vector3{X := 0.18, Y := 0.18, Z := 7.0}
        spawn{ Tween(StarHalo, 0.35, fx_pose{Position := StrikeTop, Scale := Uniform(1.6), Fade := 1.0}, fx_pose{Position := Chest, Scale := Uniform(1.6), Fade := 1.0}, fx_ease.In) }
        spawn{ Tween(StarTail, 0.35, fx_pose{Position := StrikeTop, Scale := Tail, Fade := 1.0, Aim := option{Back}}, fx_pose{Position := Chest, Scale := Tail, Fade := 1.0, Aim := option{Back}}, fx_ease.In) }
        Tween(StarPiece, 0.35, fx_pose{Position := StrikeTop, Scale := Uniform(1.4), Fade := 1.0}, fx_pose{Position := Chest, Scale := Uniform(1.4), Fade := 1.0, Spin := 720.0}, fx_ease.In)
        StarPiece.Remove()
        StarHalo.Remove()
        StarTail.Remove()

        # 0.9: impact.
        Ground := Character.GetTransform().Translation - vector3{Z := FeetDrop}
        if (ImpactVFX.TeleportTo[Ground, IdentityRotation()]) {}
        ImpactVFX.Enable()
        ImpactVFX.Restart()
        Print("[StarStrike] impact")
        spawn{ Aftermath(Sim, Character, Core, Marker, Ground) }

    # Pillar, shockwave, flash and the lingering aura (0.9 - 2.3 s).
    Aftermath(Sim:entity, Character:fort_character, Core:color, Marker:fx_piece, Ground:vector3)<suspends>:void =
        Chest := Ground + vector3{Z := FeetDrop}
        Pillar := MakeBeam(Sim, Core, 4.0)
        Wave := MakeBand(Sim, Core, 2.5, 0.92, 0.07, 0.0)
        Flash := MakeOrb(Sim, MakeColorFromSRGBValues(255, 251, 234), 1.0)
        spawn{ Tween(Pillar, 0.7, fx_pose{Position := Ground, Scale := vector3{X := 0.55, Y := 0.55, Z := 18.0}, Fade := 1.0}, fx_pose{Position := Ground, Scale := vector3{X := 0.08, Y := 0.08, Z := 24.0}, Fade := 0.0}, fx_ease.Out) }
        spawn{ Tween(Wave, 0.5, fx_pose{Position := Ground + vector3{Z := 5.0}, Scale := Uniform(0.6), Fade := 1.0}, fx_pose{Position := Ground + vector3{Z := 5.0}, Scale := Uniform(6.0), Fade := 0.0}, fx_ease.Out) }
        spawn{ Tween(Flash, 0.25, fx_pose{Position := Chest, Scale := Uniform(0.8), Fade := 1.0}, fx_pose{Position := Chest, Scale := Uniform(2.0), Fade := 0.0}, fx_ease.Out) }
        spawn{ Tween(Marker, 0.3, fx_pose{Position := Ground + vector3{Z := 4.0}, Scale := Uniform(1.4), Fade := 1.0, Spin := 90.0}, fx_pose{Position := Ground + vector3{Z := 4.0}, Scale := Uniform(2.2), Fade := 0.0, Spin := 120.0}, fx_ease.Out) }
        Aura := MakeOrb(Sim, Core, 0.4, ?Rim := 1.0)
        Follow(Aura, Character, 0.8)
        for (Piece : array{Pillar, Wave, Flash, Marker, Aura}):
            Piece.Remove()

    # Short version for a duplicate: gold sparks stream from the fruit into the chest.
    Glitter<public>(Character:fort_character, Fruit:creative_prop)<suspends>:void =
        if (Sim := GetSimulationEntity[]):
            GlitterIn(Sim, Character, Fruit)
        else:
            Fruit.Hide()

    GlitterIn(Sim:entity, Character:fort_character, Fruit:creative_prop)<suspends>:void =
        Gold := MakeColorFromSRGBValues(255, 224, 102)
        Start := Fruit.GetTransform().Translation
        Chest := Character.GetTransform().Translation + vector3{Z := 20.0}
        spawn{ Fruit.MoveTo(transform{Translation := Chest, Rotation := IdentityRotation(), Scale := Uniform(0.2)}, Seconds(0.4)) }
        Sparks := for (Index := 0..5):
            MakeOrb(Sim, Gold, 8.0)
        for (Index -> Spark : Sparks):
            Side := vector3{X := 30.0 * Cos(Index * 1.05), Y := 30.0 * Sin(Index * 1.05), Z := 15.0 * (Index * 1.0)}
            spawn{ SparkFlight(Spark, Start + Side, Chest, Index * 0.05) }
        SleepScaled(0.4)
        Fruit.Hide()
        Pop := MakeOrb(Sim, Gold, 6.0)
        Tween(Pop, 0.25, fx_pose{Position := Chest, Scale := Uniform(0.5), Fade := 1.0}, fx_pose{Position := Chest, Scale := Uniform(2.5), Fade := 0.0}, fx_ease.Out)
        Pop.Remove()

    SparkFlight(Spark:fx_piece, From:vector3, To:vector3, Delay:float)<suspends>:void =
        Spark.SetPose(fx_pose{Position := From, Scale := Uniform(0.0), Fade := 0.0})
        SleepScaled(Delay)
        Tween(Spark, 0.35, fx_pose{Position := From, Scale := Uniform(0.3), Fade := 1.0}, fx_pose{Position := To, Scale := Uniform(0.12), Fade := 0.6}, fx_ease.In)
        Spark.Remove()

    # --- Building blocks --------------------------------------------------------

    # Moves Piece from A to B over Duration (scaled by TimeScale), once per frame.
    Tween(Piece:fx_piece, Duration:float, A:fx_pose, B:fx_pose, Kind:fx_ease)<suspends>:void =
        Total := Seconds(Duration)
        Begin := GetSimulationElapsedTime()
        loop:
            Raw := if (Total > 0.0) then (GetSimulationElapsedTime() - Begin) / Total else 1.0
            T := Clamp(Raw, 0.0, 1.0)
            E := Ease(Kind, T)
            Pose := fx_pose:
                Position := LerpVector(A.Position, B.Position, E)
                Scale := LerpVector(A.Scale, B.Scale, E)
                Fade := Lerp(A.Fade, B.Fade, T)
                Spin := Lerp(A.Spin, B.Spin, E)
                Aim := B.Aim
            Piece.SetPose(Pose)
            if (T >= 1.0):
                break
            Sleep(0.0)

    FadeOutAndRemove(Piece:fx_piece, From:fx_pose, Duration:float)<suspends>:void =
        Tween(Piece, Duration, From, fx_pose{Position := From.Position, Scale := From.Scale, Fade := 0.0, Spin := From.Spin}, fx_ease.Linear)
        Piece.Remove()

    # A soft glow around the character that fades out while following them.
    Follow(Piece:fx_piece, Character:fort_character, Duration:float)<suspends>:void =
        Total := Seconds(Duration)
        Begin := GetSimulationElapsedTime()
        loop:
            T := Clamp((GetSimulationElapsedTime() - Begin) / Total, 0.0, 1.0)
            Piece.SetPose(fx_pose{Position := Character.GetTransform().Translation, Scale := Uniform(1.4), Fade := 1.0 - T * T})
            if (T >= 1.0):
                break
            Sleep(0.0)

    Seconds(Base:float)<transacts>:float = Base * TimeScale

    SleepScaled(Base:float)<suspends>:void = Sleep(Seconds(Base))

    # New entity under Sim, hidden until its first pose (scale 0, fade 0).
    NewEntity(Sim:entity, Mesh:mesh_component, Entity:entity):void =
        set Mesh.Collidable = false
        set Mesh.Queryable = false
        Entity.AddComponents(array{Mesh})
        Entity.SetGlobalTransform(FromTransform(transform{Scale := Uniform(0.001)}))
        Sim.AddEntities(array{Entity})

    # Rim 0.0 glows in the middle (flash, halo); 1.0 only on the outline (aura).
    MakeOrb(Sim:entity, Color:color, Intensity:float, ?Rim:float = 0.0):fx_piece =
        Entity := entity{}
        Mat := M_FX_Orb{}
        set Mat.Color = Color
        set Mat.Intensity = Intensity
        set Mat.Rim = Rim
        set Mat.Fade = 0.0
        Mesh := SM_FX_Orb{Entity := Entity}
        set Mesh.Glow = Mat
        NewEntity(Sim, Mesh, Entity)
        fx_piece{Entity := Entity, Orb := option{Mat}}

    MakeBeam(Sim:entity, Color:color, Intensity:float):fx_piece =
        Entity := entity{}
        Mat := M_FX_Beam{}
        set Mat.Color = Color
        set Mat.Intensity = Intensity
        set Mat.Fade = 0.0
        Mesh := SM_FX_Beam{Entity := Entity}
        set Mesh.Glow = Mat
        NewEntity(Sim, Mesh, Entity)
        fx_piece{Entity := Entity, Beam := option{Mat}}

    MakeBand(Sim:entity, Color:color, Intensity:float, Center:float, Width:float, Fill:float):fx_piece =
        Entity := entity{}
        Mat := M_FX_Band{}
        set Mat.Color = Color
        set Mat.Intensity = Intensity
        set Mat.BandCenter = Center
        set Mat.BandWidth = Width
        set Mat.Fill = Fill
        set Mat.Fade = 0.0
        Mesh := SM_FX_Disc{Entity := Entity}
        set Mesh.Glow = Mat
        NewEntity(Sim, Mesh, Entity)
        fx_piece{Entity := Entity, Band := option{Mat}}

    MakeStar(Sim:entity, Color:color):fx_piece =
        Entity := entity{}
        Mat := M_FX_Star{}
        set Mat.Color = Color
        set Mat.Intensity = 6.0
        Mesh := SM_FX_Star{Entity := Entity}
        set Mesh.Glow = Mat
        NewEntity(Sim, Mesh, Entity)
        fx_piece{Entity := Entity, Star := option{Mat}}
