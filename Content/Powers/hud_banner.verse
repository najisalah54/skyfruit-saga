using { /Verse.org/Assets }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Materials }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Icons }

# The title card at the end of the Sterinslag, upper middle of the screen:
#     NEW POWER
#   [ icon  Tickberry ]   <- ribbon in the rarity colour
#     ★★☆☆☆  MYTHIC
#   ( Rewind 3 seconds )  <- what the power does, in a few words
# Rises 30 px while fading in (0.25 s) with a pop on the ribbon, holds 2.4 s,
# fades out (0.3 s). A new card cancels the one still showing.
title_banner := class:
    Root<public>:widget
    RibbonMat:MI_UI_Pill
    ShadowMat:MI_UI_Pill
    TagMat:MI_UI_Pill
    Slide:color_block
    Ribbon:material_block
    Icon:texture_block
    Kicker:text_block
    NameLabel:text_block
    RarityLabel:text_block
    TagLabel:text_block
    StarLabels:[]text_block

    var ShowId:int = 0
    var StarCount:int = 0

    RibbonWidth:float = 500.0
    RibbonHeight:float = 84.0

    Show<public>(Name:string, Rarity:fruit_rarity, Stars:int, Tagline:string, Image:texture):void =
        set ShowId += 1
        NameLabel.SetText(HudText(Name))
        RarityLabel.SetText(HudText(RarityName(Rarity)))
        TagLabel.SetText(HudText(Tagline))
        Icon.SetImage(Image)
        set RibbonMat.BackgroundColor1 = RarityColor(Rarity)
        set StarCount = Stars
        spawn{ Run(ShowId) }

    Run(Id:int)<suspends>:void =
        Root.SetVisibility(widget_visibility.Visible)
        # Rise and fade in.
        for (Step := 0..6):
            if (ShowId <> Id):
                return
            T := (Step * 1.0) / 6.0
            Slide.SetDesiredSize(vector2{X := 1.0, Y := 30.0 * (1.0 - T)})
            SetFade(T)
            Sleep(0.04)
        # Pop the ribbon once it is fully in.
        for (Scale : PopScales):
            if (ShowId <> Id):
                return
            Ribbon.SetDesiredSize(vector2{X := RibbonWidth * Scale, Y := RibbonHeight * Scale})
            Sleep(PopStepSeconds)
        Sleep(2.4)
        for (Step := 1..6):
            if (ShowId <> Id):
                return
            SetFade(1.0 - (Step * 1.0) / 6.0)
            Sleep(0.05)
        if (ShowId = Id):
            Root.SetVisibility(widget_visibility.Hidden)

    SetFade(Alpha:float):void =
        set RibbonMat.BackgroundOpacity = Alpha
        set RibbonMat.StrokeOpacity = Alpha
        set ShadowMat.BackgroundOpacity = 0.6 * Alpha
        set ShadowMat.StrokeOpacity = 0.0
        set TagMat.BackgroundOpacity = 0.92 * Alpha
        set TagMat.StrokeOpacity = Alpha
        Opacity := ToOpacity(Alpha)
        Kicker.SetTextOpacity(Opacity)
        NameLabel.SetTextOpacity(Opacity)
        RarityLabel.SetTextOpacity(Opacity)
        TagLabel.SetTextOpacity(Opacity)
        for (Index -> Star : StarLabels):
            if (Index < StarCount):
                Star.SetTextColor(SparkGold)
                Star.SetTextOpacity(Opacity)
            else:
                Star.SetTextColor(LilacShade)
                Star.SetTextOpacity(ToOpacity(0.7 * Alpha))
        if (Alpha > 0.3):
            Icon.SetVisibility(widget_visibility.Visible)
        else:
            Icon.SetVisibility(widget_visibility.Hidden)

MakeTitleBanner():title_banner =
    RibbonMat := MI_UI_Pill{}
    ShadowMat := MI_UI_Pill{}
    TagMat := MI_UI_Pill{}
    set ShadowMat.BackgroundColor1 = LilacShade
    set TagMat.BackgroundColor1 = CreamCloud
    Slide := Spacer(1.0, 30.0)
    Ribbon := material_block{DefaultImage := RibbonMat, DefaultDesiredSize := vector2{X := 500.0, Y := 84.0}}
    Icon := texture_block{DefaultImage := T_Icon_UnknownFruit, DefaultDesiredSize := vector2{X := 64.0, Y := 64.0}}
    Kicker := OutlinedText("NEW POWER", 20.0, Starwhite)
    NameLabel := PanelText("", 44.0)
    RarityLabel := OutlinedText("", 18.0, Starwhite)
    TagLabel := PanelText("", 22.0)
    StarLabels := for (Index := 1..5):
        OutlinedText("★", 30.0, LilacShade)
    StarRow := stack_box:
        Orientation := orientation.Horizontal
        Slots := array:
            stack_box_slot:
                Widget := stack_box:
                    Orientation := orientation.Horizontal
                    Slots := for (Star : StarLabels):
                        stack_box_slot:
                            Widget := Star
                            Padding := margin{Right := 3.0}
                VerticalAlignment := vertical_alignment.Center
            stack_box_slot:
                Widget := RarityLabel
                VerticalAlignment := vertical_alignment.Center
                Padding := margin{Left := 10.0}
    RibbonGroup := overlay:
        Slots := array:
            overlay_slot:
                Widget := Spacer(520.0, 100.0)
            overlay_slot:
                Widget := material_block{DefaultImage := ShadowMat, DefaultDesiredSize := vector2{X := 500.0, Y := 84.0}}
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
                Padding := margin{Left := 8.0, Top := 8.0}
            overlay_slot:
                Widget := Ribbon
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
            overlay_slot:
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
                Widget := stack_box:
                    Orientation := orientation.Horizontal
                    Slots := array:
                        stack_box_slot:
                            Widget := Icon
                            VerticalAlignment := vertical_alignment.Center
                        stack_box_slot:
                            Widget := NameLabel
                            VerticalAlignment := vertical_alignment.Center
                            Padding := margin{Left := 14.0}
    Tag := overlay:
        Slots := array:
            overlay_slot:
                Widget := material_block{DefaultImage := TagMat, DefaultDesiredSize := vector2{X := 420.0, Y := 50.0}}
            overlay_slot:
                Widget := TagLabel
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
    Root := stack_box:
        Orientation := orientation.Vertical
        Slots := array:
            stack_box_slot:
                Widget := Slide
            stack_box_slot:
                Widget := Kicker
                HorizontalAlignment := horizontal_alignment.Center
            stack_box_slot:
                Widget := RibbonGroup
                HorizontalAlignment := horizontal_alignment.Center
            stack_box_slot:
                Widget := StarRow
                HorizontalAlignment := horizontal_alignment.Center
                Padding := margin{Top := 2.0}
            stack_box_slot:
                Widget := Tag
                HorizontalAlignment := horizontal_alignment.Center
                Padding := margin{Top := 10.0}
    Banner := title_banner:
        Root := Root
        RibbonMat := RibbonMat
        ShadowMat := ShadowMat
        TagMat := TagMat
        Slide := Slide
        Ribbon := Ribbon
        Icon := Icon
        Kicker := Kicker
        NameLabel := NameLabel
        RarityLabel := RarityLabel
        TagLabel := TagLabel
        StarLabels := StarLabels
    Banner.SetFade(0.0)
    Root.SetVisibility(widget_visibility.Hidden)
    Banner
