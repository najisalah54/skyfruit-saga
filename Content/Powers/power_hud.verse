using { /Verse.org/Assets }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Icons }

# One player's Skyfruit HUD, laid out on Fortnite's own corners so the middle of
# the screen stays clear for combat:
# - fruit card bottom-left, just above Fortnite's health and shield,
# - level and Star Essence chip top-left,
# - toasts top-centre, below the compass,
# - the title card of a newly eaten fruit in the upper middle.
# Added without an input mode, so it never blocks movement or aiming.
power_hud := class:
    Card<public>:fruit_card
    Chip<public>:stat_chip
    Toasts<public>:toast_stack = toast_stack{}
    Banner<public>:title_banner
    var Shown:logic = false

    Show<public>(UI:player_ui):void =
        if (Shown?):
            return
        Root := canvas:
            Slots := array:
                canvas_slot:
                    Anchors := anchors{Minimum := vector2{X := 0.0, Y := 1.0}, Maximum := vector2{X := 0.0, Y := 1.0}}
                    Offsets := margin{Left := 48.0, Top := -196.0}
                    Alignment := vector2{X := 0.0, Y := 1.0}
                    SizeToContent := true
                    Widget := Card.Root
                canvas_slot:
                    Anchors := anchors{Minimum := vector2{X := 0.0, Y := 0.0}, Maximum := vector2{X := 0.0, Y := 0.0}}
                    Offsets := margin{Left := 48.0, Top := 48.0}
                    Alignment := vector2{X := 0.0, Y := 0.0}
                    SizeToContent := true
                    Widget := Chip.Root
                canvas_slot:
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.0}, Maximum := vector2{X := 0.5, Y := 0.0}}
                    Offsets := margin{Left := 0.0, Top := 96.0}
                    Alignment := vector2{X := 0.5, Y := 0.0}
                    SizeToContent := true
                    Widget := Toasts.Root
                canvas_slot:
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.22}, Maximum := vector2{X := 0.5, Y := 0.22}}
                    Offsets := margin{Left := 0.0, Top := 0.0}
                    Alignment := vector2{X := 0.5, Y := 0.0}
                    SizeToContent := true
                    Widget := Banner.Root
        UI.AddWidget(Root)
        set Shown = true
        Card.Start()

    # Short confirmation, for example after using a shrine.
    Toast<public>(Title:string, Subtitle:string, Image:texture):void =
        Toasts.Push(Title, Subtitle, Image, false)

    # Refusal, for example not enough Star Essence: crimson toast.
    Warn<public>(Title:string, Subtitle:string):void =
        Toasts.Push(Title, Subtitle, T_Icon_Warning, true)
