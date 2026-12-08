using { /Verse.org/Assets }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Icons }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Materials }

# Top-left progress chip: a round level badge with a thin progress line under it,
# and a pill with the Star Essence icon and count.
# On gain the number counts up, a "+25" floats up and fades, and the icon pops.
# On refusal (not enough Essence) the chip shakes and blinks crimson.
stat_chip := class:
    Root<public>:widget
    BadgeMat:MI_UI_Pill
    PillMat:MI_UI_Pill
    LevelBarMat:MI_UI_LevelBar
    LevelLabel:text_block
    EssenceLabel:text_block
    EssenceIcon:texture_block
    GainLabel:text_block
    GainTop:color_block
    GainBottom:color_block
    ShakeSpacer:color_block

    var Shown:int = 0
    var CountId:int = 0
    var GainId:int = 0

    SetLevel<public>(Level:int, Progress01:float):void =
        LevelLabel.SetText(HudText("Lv {Level}"))
        set LevelBarMat.Progress = Clamp(Progress01, 0.0, 1.0)

    # Shows Amount. Animate counts up from the shown value and floats the difference.
    SetEssence<public>(Amount:int, Animate:logic):void =
        Diff := Amount - Shown
        if (Animate? and Diff <> 0):
            spawn{ CountTo(Amount) }
            if (Diff > 0):
                spawn{ FloatGain("+{Diff}", SparkGold) }
                spawn{ PopIcon() }
            else:
                spawn{ FloatGain("{Diff}", LilacShade) }
        else:
            set Shown = Amount
            EssenceLabel.SetText(HudText("{Amount}"))

    Refuse<public>():void =
        spawn{ Shake() }

    CountTo(Target:int)<suspends>:void =
        set CountId += 1
        MyId := CountId
        Start := Shown
        Steps := 10
        for (Step := 1..Steps):
            if (CountId <> MyId):
                return
            Value := Start + Floor[(Target - Start) * 1.0 * Step / (Steps * 1.0)] or Target
            EssenceLabel.SetText(HudText("{Value}"))
            Sleep(0.04)
        set Shown = Target
        EssenceLabel.SetText(HudText("{Target}"))

    # "+25" moves 50 px up from the pill and fades out over 0.6 s.
    FloatGain(Text:string, Color:color)<suspends>:void =
        set GainId += 1
        MyId := GainId
        GainLabel.SetText(HudText(Text))
        GainLabel.SetTextColor(Color)
        for (Step := 0..12):
            if (GainId <> MyId):
                return
            Up := 50.0 * (Step * 1.0) / 12.0
            GainTop.SetDesiredSize(vector2{X := 1.0, Y := 50.0 - Up})
            GainBottom.SetDesiredSize(vector2{X := 1.0, Y := Up})
            Fade := (Step * 1.0) / 12.0
            GainLabel.SetTextOpacity(ToOpacity(1.0 - Fade * Fade))
            Sleep(0.05)
        GainLabel.SetText(HudText(""))

    PopIcon()<suspends>:void =
        for (Scale : PopScales):
            EssenceIcon.SetDesiredSize(vector2{X := 40.0 * Scale * Scale, Y := 40.0 * Scale * Scale})
            Sleep(PopStepSeconds)

    # Translation X 0, -6, 6, -4, 4, 0 with a crimson outline (0.3 s).
    Shake()<suspends>:void =
        set PillMat.StrokeColor1 = EclipseCrimson
        EssenceLabel.SetTextColor(EclipseCrimson)
        for (Offset : array{0.0, 12.0, 2.0, 10.0, 6.0}):
            ShakeSpacer.SetDesiredSize(vector2{X := Offset, Y := 1.0})
            Sleep(0.06)
        ShakeSpacer.SetDesiredSize(vector2{X := 6.0, Y := 1.0})
        set PillMat.StrokeColor1 = NightPlum
        EssenceLabel.SetTextColor(NightPlum)

MakeStatChip():stat_chip =
    BadgeMat := MI_UI_Pill{}
    PillMat := MI_UI_Pill{}
    LevelBarMat := MI_UI_LevelBar{}
    set BadgeMat.BackgroundColor1 = CreamCloud
    set PillMat.BackgroundColor1 = CreamCloud
    LevelLabel := PanelText("Lv 1", 20.0)
    EssenceLabel := PanelText("0", 26.0)
    EssenceIcon := texture_block{DefaultImage := T_Icon_Essence, DefaultDesiredSize := vector2{X := 40.0, Y := 40.0}}
    GainLabel := OutlinedText("", 24.0, SparkGold)
    GainTop := Spacer(1.0, 50.0)
    GainBottom := Spacer(1.0, 0.0)
    ShakeSpacer := Spacer(6.0, 1.0)
    Badge := stack_box:
        Orientation := orientation.Vertical
        Slots := array:
            stack_box_slot:
                Widget := overlay:
                    Slots := array:
                        overlay_slot:
                            Widget := material_block{DefaultImage := BadgeMat, DefaultDesiredSize := vector2{X := 68.0, Y := 68.0}}
                        overlay_slot:
                            Widget := LevelLabel
                            HorizontalAlignment := horizontal_alignment.Center
                            VerticalAlignment := vertical_alignment.Center
            stack_box_slot:
                Widget := material_block{DefaultImage := LevelBarMat, DefaultDesiredSize := vector2{X := 60.0, Y := 8.0}}
                HorizontalAlignment := horizontal_alignment.Center
                Padding := margin{Top := 4.0}
    Pill := overlay:
        Slots := array:
            overlay_slot:
                Widget := material_block{DefaultImage := PillMat, DefaultDesiredSize := vector2{X := 168.0, Y := 54.0}}
            overlay_slot:
                HorizontalAlignment := horizontal_alignment.Left
                VerticalAlignment := vertical_alignment.Center
                Padding := margin{Left := 10.0}
                Widget := stack_box:
                    Orientation := orientation.Horizontal
                    Slots := array:
                        stack_box_slot:
                            Widget := overlay:
                                Slots := array:
                                    overlay_slot:
                                        Widget := Spacer(46.0, 46.0)
                                    overlay_slot:
                                        Widget := EssenceIcon
                                        HorizontalAlignment := horizontal_alignment.Center
                                        VerticalAlignment := vertical_alignment.Center
                            VerticalAlignment := vertical_alignment.Center
                        stack_box_slot:
                            Widget := EssenceLabel
                            VerticalAlignment := vertical_alignment.Center
                            Padding := margin{Left := 8.0}
    Gain := stack_box:
        Orientation := orientation.Vertical
        Slots := array:
            stack_box_slot:
                Widget := GainTop
            stack_box_slot:
                Widget := GainLabel
                HorizontalAlignment := horizontal_alignment.Left
            stack_box_slot:
                Widget := GainBottom
    Root := stack_box:
        Orientation := orientation.Horizontal
        Slots := array:
            stack_box_slot:
                Widget := ShakeSpacer
            stack_box_slot:
                Widget := Badge
                VerticalAlignment := vertical_alignment.Top
            stack_box_slot:
                Widget := Pill
                VerticalAlignment := vertical_alignment.Top
                Padding := margin{Left := 10.0, Top := 7.0}
            stack_box_slot:
                Widget := Gain
                VerticalAlignment := vertical_alignment.Top
                Padding := margin{Left := 8.0}
    stat_chip:
        Root := Root
        BadgeMat := BadgeMat
        PillMat := PillMat
        LevelBarMat := LevelBarMat
        LevelLabel := LevelLabel
        EssenceLabel := EssenceLabel
        EssenceIcon := EssenceIcon
        GainLabel := GainLabel
        GainTop := GainTop
        GainBottom := GainBottom
        ShakeSpacer := ShakeSpacer
