using { /Fortnite.com/UI }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }

PowerHudText<localizes>(Text:string):message = "{Text}"

# Small label above the hotbar that shows the active fruit and its cooldown.
power_hud<public> := class:
    Label:text_block = text_block{DefaultTextColor := NamedColors.White}
    var Shown:logic = false

    Show<public>(UI:player_ui):void =
        if (Shown?):
            return
        Root := canvas:
            Slots := array:
                canvas_slot:
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 1.0}, Maximum := vector2{X := 0.5, Y := 1.0}}
                    Offsets := margin{Left := 0.0, Top := -230.0, Right := 0.0, Bottom := 0.0}
                    Alignment := vector2{X := 0.5, Y := 1.0}
                    SizeToContent := true
                    Widget := Label
        UI.AddWidget(Root)
        set Shown = true

    SetText<public>(Text:string):void =
        Label.SetText(PowerHudText(Text))
