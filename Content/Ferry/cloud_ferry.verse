using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }

# The Cloud Skiff: a flying ferry that carries players from island to island.
# The boat and its cloud bed are two props (Art/Boat). They always get the same
# move, so the clouds stay under the hull. The sail, fins and puffs animate by
# themselves in their materials; this device adds the flight:
#   - docked: the boat hovers, bobbing and rocking gently on its clouds
#   - under way: it follows the waypoints on a smooth curve, eases out of and
#     into the docks, turns its bow along the route and banks in the bends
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
