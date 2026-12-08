using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }

PowerHudText<localizes>(Text:string):message = "{Text}"

# Spark Gold, used for stars and Star Essence.
SparkGold<public>:color = MakeColorFromSRGBValues(255, 200, 61)

# Small panel above the hotbar: star level (Spark Gold), active fruit and cooldown,
# and the player's Star Essence.
power_hud<public> := class:
    StarLabel:text_block = text_block{DefaultTextColor := SparkGold}
    Label:text_block = text_block{DefaultTextColor := NamedColors.White}
    EssenceLabel:text_block = text_block{DefaultTextColor := SparkGold}
    NoticeLabel:text_block = text_block{DefaultTextColor := NamedColors.White}
    var Shown:logic = false
    var NoticeId:int = 0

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
                    Widget := stack_box:
                        Orientation := orientation.Vertical
                        Slots := array:
                            stack_box_slot:
                                HorizontalAlignment := horizontal_alignment.Center
                                Padding := margin{Bottom := 8.0}
                                Widget := NoticeLabel
                            stack_box_slot:
                                HorizontalAlignment := horizontal_alignment.Center
                                Widget := StarLabel
                            stack_box_slot:
                                HorizontalAlignment := horizontal_alignment.Center
                                Widget := Label
                            stack_box_slot:
                                HorizontalAlignment := horizontal_alignment.Center
                                Widget := EssenceLabel
        UI.AddWidget(Root)
        set Shown = true

    SetText<public>(Text:string):void =
        Label.SetText(PowerHudText(Text))

    SetStars<public>(Stars:string):void =
        StarLabel.SetText(PowerHudText(Stars))

    SetEssence<public>(Amount:int):void =
        EssenceLabel.SetText(PowerHudText("Star Essence {Amount}"))

    # Shows Text above the stars for a few seconds.
    Flash<public>(Text:string):void =
        set NoticeId += 1
        NoticeLabel.SetText(PowerHudText(Text))
        spawn{ ClearNoticeLater(NoticeId) }

    ClearNoticeLater(Id:int)<suspends>:void =
        Sleep(3.0)
        if (NoticeId = Id):
            NoticeLabel.SetText(PowerHudText(""))
