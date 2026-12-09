using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /Verse.org/SceneGraph }
using { /Verse.org/Colors }
using { /Verse.org/Random }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /slappy_salah@fortnite.com/skyfruitsaga/Boat/Meshes }
using { /slappy_salah@fortnite.com/skyfruitsaga/Boat/Materials }

# The Cloud Skiff: a flying ferry that carries players from island to island.
# The boat and its cloud bed are two props (Art/Boat). They always get the same
# move, so the clouds stay under the hull. The sail, fins and puffs animate by
# themselves in their materials; this device adds the flight:
#   - docked: the boat hovers, bobbing and rocking gently on its clouds
#   - under way: it follows the waypoints on a smooth curve, eases out of and
#     into the docks, turns its bow along the route and banks in the bends
# Under way it also leaves a cloud trail, like the streak behind a plane: puffs
# stay where the stern passed, spread out, and fade after a few seconds.
# Route: the boat's own starting spot is dock A. Waypoints lead to dock B (the
# last one). After DockSeconds it leaves, waits at dock B, and flies back.
cloud_ferry_device<public> := class(creative_device):
    # (Named BoatProp because the /Boat content folder is itself a Verse module called Boat.)
    @editable BoatProp:creative_prop = creative_prop{}
    @editable CloudsProp:creative_prop = creative_prop{}
    # Small marker props along the route, in order. The last one is dock B.
    @editable Waypoints:[]creative_prop = array{}
    # Hide the marker props when the game starts.
    @editable HideWaypoints:logic = true
    # Top speed in cm per second (1800 = 18 m/s, a little faster than sprinting).
    @editable CruiseSpeed:float = 1800.0
    # How long the boat waits at each dock.
    @editable DockSeconds:float = 25.0
    # How far the boat bobs up and down, in cm.
    @editable BobHeight:float = 26.0

    # How long a puff of the trail hangs in the air before it is gone. 0 = no trail.
    @editable TrailSeconds:float = 9.0
    # Distance between two puffs of the trail, in cm.
    @editable TrailSpacing:float = 300.0
    # From the middle of the boat back to where the trail starts (about half the hull).
    @editable TrailBehind:float = 850.0
    # Height of the trail above the deck, so it shows over the boat's own cloud bed.
    @editable TrailHeight:float = 120.0
    # Size of a fresh puff: 1.0 is 2 m across. It grows as it spreads.
    @editable TrailSize:float = 4.5
    # Colours of the trail: the lit top and the shaded belly. Keep them light, with a hint of the boat's
    # cloud bed: a dark trail disappears against the cloud sea.
    @editable TrailColor:color = color{R := 1.0, G := 0.98, B := 0.94}
    @editable TrailShade:color = color{R := 0.60, G := 0.68, B := 0.86}

    # Length of one move. Short enough to curve smoothly, long enough to stay cheap.
    StepSeconds:float = 0.2
    # Distance over which the boat speeds up after a dock and slows down before one.
    EaseDistance:float = 2500.0
    # Fastest turn, in degrees per second.
    MaxTurn:float = 28.0

    var Yaw:float = 0.0
    var Bank:float = 0.0
    var Climb:float = 0.0

    OnBegin<override>()<suspends>:void =
        Home := BoatProp.GetTransform()
        if (Y := Home.Rotation.GetYawPitchRollDegrees()[0]):
            set Yaw = Y
        spawn{ LeaveTrail() }
        if (HideWaypoints?):
            for (Marker : Waypoints):
                Marker.Hide()
        Stops := for (Marker : Waypoints) { Marker.GetTransform().Translation }
        Out := array{Home.Translation} + Stops
        Back := for (I := 0..Out.Length - 1, P := Out[Out.Length - 1 - I]) { P }
        if (Out.Length < 2):
            # No route yet: just hover in place.
            loop:
                Hover(Home.Translation, 60.0)
        loop:
            Hover(Home.Translation, DockSeconds)
            Fly(Out)
            if (FarDock := Out[Out.Length - 1]):
                Hover(FarDock, DockSeconds)
            Fly(Back)

    # Stays at Spot for Duration seconds, rocking on the clouds.
    Hover(Spot:vector3, Duration:float)<suspends>:void =
        Until := GetSimulationElapsedTime() + Duration
        loop:
            set Bank = Bank * 0.7
            set Climb = Climb * 0.7
            Step(Spot)
            if (GetSimulationElapsedTime() >= Until):
                break

    # Flies along Points from the first to the last.
    Fly(Points:[]vector3)<suspends>:void =
        Total := PathLength(Points)
        if (Total < 1.0):
            return
        var S:float = 0.0
        loop:
            # Slow near both ends, full speed in between.
            Ramp := Min(1.0, Min((S + 150.0) / EaseDistance, (Total - S + 150.0) / EaseDistance))
            set S = Min(Total, S + CruiseSpeed * Ramp * StepSeconds)
            Here := PointAt(Points, S)
            Ahead := PointAt(Points, Min(Total, S + 600.0))
            Dir := Ahead - Here
            Flat := Sqrt(Dir.X * Dir.X + Dir.Y * Dir.Y)
            if (Flat > 1.0):
                Target := RadiansToDegrees(ArcTan(Dir.Y, Dir.X))
                Turn := Clamp(WrapDegrees(Target - Yaw), -MaxTurn * StepSeconds, MaxTurn * StepSeconds)
                set Yaw = WrapDegrees(Yaw + Turn)
                # Lean into the bend and tip the bow up or down with the route.
                TargetBank := Clamp(Turn / StepSeconds * 0.3, -9.0, 9.0)
                TargetClimb := Clamp(RadiansToDegrees(ArcTan(Dir.Z, Flat)), -12.0, 12.0)
                set Bank = Bank + (TargetBank - Bank) * 0.25
                set Climb = Climb + (TargetClimb - Climb) * 0.25
            Step(Here)
            if (S >= Total):
                break

    # One move of both props to Base, plus the hover motion on top.
    Step(Base:vector3)<suspends>:void =
        T := GetSimulationElapsedTime() + StepSeconds
        Position := Base + vector3{Z := BobHeight * Sin(T * 1.05)}
        Pitch := Climb + 2.6 * Sin(T * 0.62)
        Roll := Bank + 2.0 * Sin(T * 0.8 + 1.0)
        Rotation := MakeRotationFromYawPitchRollDegrees(Yaw, Pitch, Roll)
        sync:
            BoatProp.MoveTo(Position, Rotation, StepSeconds)
            CloudsProp.MoveTo(Position, Rotation, StepSeconds)

    # Drops a puff behind the stern every TrailSpacing cm the boat travels.
    # Hovering at a dock moves less than that, so the trail only shows under way.
    LeaveTrail()<suspends>:void =
        if (TrailSeconds > 0.0, Sim := GetSimulationEntity[]):
            var LastSpot:vector3 = BoatProp.GetTransform().Translation
            loop:
                Sleep(0.1)
                Spot := BoatProp.GetTransform().Translation
                if (Distance(Spot, LastSpot) >= TrailSpacing):
                    set LastSpot = Spot
                    Heading := DegreesToRadians(Yaw)
                    Stern := Spot - vector3{X := Cos(Heading) * TrailBehind, Y := Sin(Heading) * TrailBehind, Z := -TrailHeight}
                    Jitter := vector3{X := GetRandomFloat(-60.0, 60.0), Y := GetRandomFloat(-110.0, 110.0), Z := GetRandomFloat(-60.0, 60.0)}
                    spawn{ TrailPuff(Sim, Stern + Jitter, TrailSize * GetRandomFloat(0.75, 1.25)) }

    # One puff of the trail: pops up, spreads and drifts upward, then fades away.
    TrailPuff(Sim:entity, Spot:vector3, Size:float)<suspends>:void =
        Entity := entity{}
        Mat := M_CloudBoat_Trail{}
        set Mat.TopColor = TrailColor
        set Mat.ShadowColor = TrailShade
        set Mat.Fade = 0.0
        Mesh := SM_CloudBoat_Puff{Entity := Entity}
        set Mesh.Cloud = Mat
        set Mesh.Collidable = false
        set Mesh.Queryable = false
        Entity.AddComponents(array{Mesh})
        Entity.SetGlobalTransform(FromTransform(transform{Translation := Spot, Scale := vector3{X := 0.01, Y := 0.01, Z := 0.01}}))
        Sim.AddEntities(array{Entity})
        Begin := GetSimulationElapsedTime()
        loop:
            T := Clamp((GetSimulationElapsedTime() - Begin) / TrailSeconds, 0.0, 1.0)
            # Starts at a third of its size, so it does not blot out the view from the stern, swells to
            # full size over the first third of its life and keeps widening; solid until 55%, then fades.
            Swell := Clamp(T / 0.33, 0.0, 1.0)
            Grow := Min(1.0, T / 0.03) * (0.33 + 0.67 * Swell * Swell * (3.0 - 2.0 * Swell)) * (1.0 + 0.7 * T)
            Late := Clamp((T - 0.55) / 0.45, 0.0, 1.0)
            Scale := Size * Grow
            set Mat.Fade = 1.0 - Late * Late * (3.0 - 2.0 * Late)
            Entity.SetGlobalTransform(FromTransform(transform{Translation := Spot + vector3{Z := 200.0 * T}, Scale := vector3{X := Scale, Y := Scale, Z := Scale * 0.8}}))
            if (T >= 1.0):
                break
            Sleep(0.1)
        Entity.RemoveFromParent()

    PathLength(Points:[]vector3)<transacts>:float =
        var Total:float = 0.0
        for (I := 0..Points.Length - 2, A := Points[I], B := Points[I + 1]):
            set Total += Distance(A, B)
        Total

    # The point S cm along the route.
    PointAt(Points:[]vector3, S:float)<transacts>:vector3 =
        var Left:float = S
        var Result:vector3 = vector3{}
        var Found:logic = false
        LastIndex := Points.Length - 2
        for (I := 0..LastIndex, A := Points[I], B := Points[I + 1]):
            if (not Found?):
                Span := Distance(A, B)
                if (Left <= Span or I = LastIndex):
                    T := if (Span > 0.0) then Clamp(Left / Span, 0.0, 1.0) else 0.0
                    set Result = Curve(Points, I, T)
                    set Found = true
                else:
                    set Left -= Span
        Result

    # Catmull-Rom curve through the waypoints: T = 0 at Points[I], 1 at Points[I + 1].
    Curve(Points:[]vector3, I:int, T:float)<transacts>:vector3 =
        if (P1 := Points[I], P2 := Points[I + 1]):
            P0 := if (P := Points[I - 1]) then P else P1
            P3 := if (P := Points[I + 2]) then P else P2
            T2 := T * T
            T3 := T2 * T
            A := P1 * 2.0
            B := (P2 - P0) * T
            C := (P0 * 2.0 - P1 * 5.0 + P2 * 4.0 - P3) * T2
            D := (P1 * 3.0 - P0 - P2 * 3.0 + P3) * T3
            (A + B + C + D) * 0.5
        else:
            vector3{}

    # Brings an angle back into -180..180.
    WrapDegrees(Angle:float)<transacts>:float =
        var Result:float = Angle
        loop:
            if (Result > 180.0):
                set Result -= 360.0
            else if (Result < -180.0):
                set Result += 360.0
            else:
                break
        Result
