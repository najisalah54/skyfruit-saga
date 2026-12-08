using { /Verse.org/Assets }
using { /Fortnite.com/UI }
using { /Fortnite.com/Characters }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Colors }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Icons }

# One recorded moment of a player.
tick_snapshot := struct:
    Position:vector3
    Rotation:rotation
    Health:float

# Tickberry: rewind yourself 3 seconds (position and health). Downside: 20 s cooldown.
tickberry<public> := class(fruit_power):
    FruitId<override>:string = "tickberry"
    DisplayName<override>:string = "Tickberry"
    CooldownSeconds<override>:float = 20.0
    Rarity<override>:fruit_rarity = fruit_rarity.mythic
    Icon<override>:texture = T_Icon_Tickberry
    CoreColor<override>:color = MakeColorFromSRGBValues(159, 245, 212)
    Tagline<override>:string = "Rewind 3 seconds back in time"
    # Clockwork card: mint and deep teal, a clock dial behind the berry, a 12-tick
    # ring with a ticking second hand and a turning gear in the corner.
    Theme<override>:fruit_theme = fruit_theme:
        PanelTop := MakeColorFromSRGBValues(240, 255, 249)
        PanelBottom := MakeColorFromSRGBValues(168, 232, 210)
        Stroke := MakeColorFromSRGBValues(29, 94, 85)
        Shadow := MakeColorFromSRGBValues(110, 196, 176)
        RingSegments := 12.0
        RingGap := 0.15
        RingStart := MakeColorFromSRGBValues(29, 94, 85)
        RingFill := option{MakeColorFromSRGBValues(47, 168, 140)}
        Backdrop := option{T_Theme_ClockDial}
        Corner := option{T_Theme_Gear_A}
        CornerAlt := option{T_Theme_Gear_B}
        Motion := card_motion.Clockwork

    # How often a snapshot is taken, and how far back the rewind goes at ★1.
    # ★2 and up adds 20% range: 3.0 s becomes 3.5 s (the nearest sample).
    SampleInterval:float = 0.5
    RewindSeconds:float = 3.0

    var History:[agent][]tick_snapshot = map{}
    var Recording:[agent]logic = map{}

    OnEquipped<override>(Agent:agent):void =
        if (Recording[Agent]?):
            return
        if (set Recording[Agent] = true, set History[Agent] = array{}) {}
        spawn{ RecordLoop(Agent) }

    OnUnequipped<override>(Agent:agent):void =
        if (set Recording[Agent] = false, set History[Agent] = array{}) {}

    # Keeps the last RewindSeconds of snapshots, one every SampleInterval.
    RecordLoop(Agent:agent)<suspends>:void =
        # Always keep enough samples for the longest (★2+) rewind.
        MaxSamples := SamplesFor(RewindSeconds * StarPowerMultiplier(MaxStars))
        loop:
            if (not Recording[Agent]?):
                break
            if (Character := Agent.GetFortCharacter[], Character.IsActive[]):
                Transform := Character.GetTransform()
                Snap := tick_snapshot:
                    Position := Transform.Translation
                    Rotation := Transform.Rotation
                    Health := Character.GetHealth()
                Old := History[Agent] or array{}
                var New:[]tick_snapshot = Old + array{Snap}
                if (New.Length > MaxSamples, Trimmed := New.Slice[New.Length - MaxSamples]):
                    set New = Trimmed
                if (set History[Agent] = New) {}
            else:
                # Eliminated or not spawned: a rewind must never cross a death.
                if (set History[Agent] = array{}) {}
            Sleep(SampleInterval)

    Activate<override>(Agent:agent)<suspends>:logic =
        if:
            Character := Agent.GetFortCharacter[]
            Character.IsActive[]
            Snaps := History[Agent]
            Snaps.Length > 0
            Need := SamplesFor(RewindSeconds * StarPowerMultiplier(GetStarLevel(Agent)))
            Start := if (Snaps.Length > Need) then Snaps.Length - Need else 0
            Oldest := Snaps[Start]
        then:
            FromPosition := Character.GetTransform().Translation
            FromHealth := Character.GetHealth()
            if (Character.TeleportTo[Oldest.Position, Oldest.Rotation]):
                Character.SetHealth(Oldest.Health)
                # The rewind wipes the trail, so the next rewind starts fresh.
                if (set History[Agent] = array{}) {}
                if (F := Fx?):
                    F.PlayAt(F.ReleaseVFX, Oldest.Position - vector3{X := 0.0, Y := 0.0, Z := 80.0})
                Print("[Tickberry] rewound from {FromPosition} health {FromHealth} to {Oldest.Position} health {Character.GetHealth()}")
                return true
        Print("[Tickberry] nothing to rewind to")
        false

    # Number of samples that covers Seconds, counting the newest one.
    SamplesFor(Seconds:float)<transacts>:int =
        1 + (Floor[Seconds / SampleInterval] or 6)
