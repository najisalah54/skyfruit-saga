using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }

# Moves characters without physics.
#
# fort_character.SetLinearVelocity only works when the island's (experimental) physics
# is on, and it is off. So a "velocity" here is our own number: while a character has
# one, a loop moves them a little every tick with TeleportTo.
#
#   in the air   the character follows our own path (start point + speed, with our own
#                gravity), so Fortnite's falling does not add to it. The player cannot
#                steer with the stick meanwhile; moves that steer set a new velocity
#                every tick (flight, glide).
#   on the ground  the character slides on and slows down by friction, then the loop ends
#                and Fortnite's own movement takes over again.
#
# The loop keeps going until the character lands: Fortnite's own falling speed builds
# up unseen during the teleports and is released the moment they stop.
#
# Speeds are in metres per second. There are no line traces in Verse, so a fast move
# can pass through a thin wall or ceiling. The loop ends when a teleport is refused.

# Gravity for launched characters. Jump heights: speed * speed / (2 * MoverGravity).
MoverGravity:float = 16.5
# Speed lost per second while sliding over the ground.
MoverFriction:float = 40.0
# The fastest a mover goes down, so a step never jumps through a floor.
MoverMaxFall:float = 20.0
# A mover nobody has touched for this long stops (safety net).
MoverIdleSeconds:float = 6.0
# A loop that has not ticked for this long counts as dead and is replaced.
MoverDeadSeconds:float = 0.5

mover_hub := class:
    var Speeds:[agent]vector3 = map{}
    var Running:[agent]logic = map{}
    var Touched:[agent]float = map{}
    # While now is before this time the mover adds no gravity (steered flight).
    var FloatUntil:[agent]float = map{}
    # Characters this hub holds in stasis for a steered flight.
    var Held:[agent]logic = map{}
    # Time of the loop's last tick. A loop that stopped ticking without cleaning up
    # (cancelled, or ended by an error) is seen as dead and replaced.
    var Beat:[agent]float = map{}
    # Counts the loops started for a character; an older loop stops when it sees a newer one.
    var Turn:[agent]int = map{}

    GetSpeed(Agent:agent)<transacts>:vector3 =
        if (Running[Agent]?, V := Speeds[Agent]):
            return V
        vector3{}

    SetSpeed(Character:fort_character, Agent:agent, V:vector3):void =
        if (set Speeds[Agent] = V) {}
        if (set Touched[Agent] = GetSimulationElapsedTime()) {}
        Now := GetSimulationElapsedTime()
        LastBeat := Beat[Agent] or 0.0
        IsRunning := Running[Agent] or false
        Alive := if (IsRunning?, Now - LastBeat < MoverDeadSeconds) then true else false
        if (not Alive?):
            if (IsRunning?):
                # The old loop died without letting go: free the character first.
                Character.ReleaseFromStasis()
                if (set Held[Agent] = false) {}
            Mine := (Turn[Agent] or 0) + 1
            if (set Turn[Agent] = Mine) {}
            if (set Running[Agent] = true) {}
            if (set Beat[Agent] = Now) {}
            spawn{ Run(Character, Agent, Mine) }

    # Runs whenever a loop ends, also when it is cancelled: lets go of the stasis and
    # clears the state, unless a newer loop has taken over.
    Finish(Character:fort_character, Agent:agent, Mine:int):void =
        Newest := Turn[Agent] or 0
        if (Newest = Mine):
            IsHeld := Held[Agent] or false
            if (IsHeld?):
                Character.ReleaseFromStasis()
            if (set Held[Agent] = false) {}
            if (set Running[Agent] = false) {}
            if (set Speeds[Agent] = vector3{}) {}

    # A steered flight holds the character in stasis with falling off: otherwise
    # Fortnite's own fall keeps pulling them down between two teleports, harder the
    # longer the flight lasts, and the height jitters by metres. The price: a character
    # in stasis cannot be damaged, so nobody can hit you while you fly or glide.
    Hold(Character:fort_character, Agent:agent, Wanted:logic):void =
        IsHeld := Held[Agent] or false
        if (Wanted?, not IsHeld?):
            Character.PutInStasis(stasis_args{AllowTurning := true, AllowFalling := false, AllowEmotes := false})
            if (set Held[Agent] = true) {}
        else if (IsHeld?, not Wanted?):
            Character.ReleaseFromStasis()
            if (set Held[Agent] = false) {}

    Run(Character:fort_character, Agent:agent, Mine:int)<suspends>:void =
        defer:
            Finish(Character, Agent, Mine)
        var Previous:float = GetSimulationElapsedTime()
        # Our own path while in the air.
        var Path:vector3 = Character.GetTransform().Translation
        var Flying:logic = false
        loop:
            Sleep(0.0)
            Now := GetSimulationElapsedTime()
            Step := Clamp(Now - Previous, 0.0, 0.1)
            set Previous = Now
            Newest := Turn[Agent] or 0
            if (Newest <> Mine):
                break
            if (set Beat[Agent] = Now) {}
            if (not Character.IsActive[]):
                break
            LastTouch := Touched[Agent] or 0.0
            if (Now - LastTouch > MoverIdleSeconds):
                break
            V := Speeds[Agent] or vector3{}
            Here := Character.GetTransform().Translation
            Facing := Character.GetTransform().Rotation
            Grounded := if (Character.IsOnGround[]) then true else false
            if (Grounded?, V.Z <= 0.0):
                # Sliding: only sideways, Fortnite keeps the feet on the floor.
                set Flying = false
                Hold(Character, Agent, false)
                Speed := Sqrt(V.X * V.X + V.Y * V.Y)
                Slower := Speed - MoverFriction * Step
                if (Slower < 0.5):
                    break
                Scale := Slower / Speed
                Next := vector3{X := V.X * Scale, Y := V.Y * Scale, Z := 0.0}
                if (set Speeds[Agent] = Next) {}
                Goal := Here + vector3{X := Next.X, Y := Next.Y, Z := 0.0} * (100.0 * Step)
                # Never wrap this in `not`: Verse rolls back whatever runs inside `not`,
                # so the teleport would succeed and be undone at once.
                if (Character.TeleportTo[Goal, Facing]) {} else:
                    break
            else:
                if (not Flying?):
                    set Flying = true
                    set Path = Here
                Floating := FloatUntil[Agent] or 0.0
                Steered := if (Now < Floating) then true else false
                Hold(Character, Agent, Steered)
                Pull := if (Steered?) then 0.0 else MoverGravity * Step
                Fall := Max(V.Z - Pull, -MoverMaxFall)
                Next := vector3{X := V.X, Y := V.Y, Z := Fall}
                if (set Speeds[Agent] = Next) {}
                set Path = Path + Next * (100.0 * Step)
                # Never wrap this in `not`: Verse rolls back whatever runs inside `not`,
                # so the teleport would succeed and be undone at once.
                if (Character.TeleportTo[Path, Facing]) {} else:
                    break

# One hub per game session (a session-scoped global).
var MoverHubs:weak_map(session, mover_hub) = map{}

GetMoverHub()<transacts>:mover_hub =
    if (Hub := MoverHubs[GetSession()]):
        return Hub
    Fresh := mover_hub{}
    if (set MoverHubs[GetSession()] = Fresh) {}
    Fresh

# The velocity our moves gave this character, zero when they move on their own.
# It is not Fortnite's own walking or falling speed: use MeasureVelocity for that.
GetVelocity(Character:fort_character):vector3 =
    if (Agent := Character.GetAgent[]):
        return GetMoverHub().GetSpeed(Agent)
    vector3{}

SetVelocity(Character:fort_character, V:vector3):void =
    if (Agent := Character.GetAgent[]):
        GetMoverHub().SetSpeed(Character, Agent, V)

# For moves that steer every tick (flight, glide, cloud ride): the same as SetVelocity,
# but without gravity for the next 0.3 s, so the height follows V.Z exactly, and with
# the character held in stasis so Fortnite's own fall cannot pull at them. Stop
# calling it and gravity returns by itself.
SetFlightVelocity(Character:fort_character, V:vector3):void =
    if (Agent := Character.GetAgent[]):
        Hub := GetMoverHub()
        if (set Hub.FloatUntil[Agent] = GetSimulationElapsedTime() + 0.3) {}
        Hub.SetSpeed(Character, Agent, V)

# How fast a character really moves (walking, jumping, falling), in metres per second,
# measured over Seconds.
MeasureVelocity(Character:fort_character, Seconds:float)<suspends>:vector3 =
    Before := Character.GetTransform().Translation
    Wait := Max(Seconds, 0.03)
    Sleep(Wait)
    (Character.GetTransform().Translation - Before) / (100.0 * Wait)
