using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /slappy_salah@fortnite.com/skyfruitsaga/Powers }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Materials }

DialogLineChars:int = 56
DialogLinesPerPage:int = 3

# The dialogue box, lower middle of the screen: a storybook card with the
# speaker's name and up to three lines of text. No buttons and no choices:
# lines follow each other by themselves, and pressing the NPC's prompt again
# skips to the next line. Added without an input mode, so you can keep moving.
dialog_box := class:
    Root<public>:widget
    PanelMat:MI_UI_Panel
    ShadowMat:MI_UI_PanelShadow
    SpeakerLabel:text_block
    LineLabels:[]text_block

    var Queue:[]dialog_line = array{}
    var Running:logic = false
    var SkipAsked:logic = false

    # Adds lines behind whatever is being said now.
    Play<public>(Lines:[]dialog_line):void =
        set Queue += Lines
        if (not Running?, Queue.Length > 0):
            set Running = true
            spawn{ Run() }

    IsTalking<public>()<transacts><decides>:void =
        Running?

    # Jumps to the next page.
    Skip<public>():void =
        set SkipAsked = true

    Run()<suspends>:void =
        Root.SetVisibility(widget_visibility.Visible)
        Fade(0.0, 1.0)
        loop:
            if (Line := Queue[0]):
                set Queue = for (Index -> Other : Queue, Index > 0) do Other
                ShowLine(Line)
            else:
                break
        Fade(1.0, 0.0)
        Root.SetVisibility(widget_visibility.Hidden)
        set Running = false
        # Lines that arrived during the fade-out.
        if (Queue.Length > 0):
            Play(NoLines)

    ShowLine(Line:dialog_line)<suspends>:void =
        SpeakerLabel.SetText(HudText(Line.Speaker))
        Wrapped := WrapText(Line.Text, DialogLineChars)
        var Start:int = 0
        loop:
            if (Start >= Wrapped.Length):
                break
            var Chars:int = 0
            for (Index -> Label : LineLabels):
                if (Text := Wrapped[Start + Index]):
                    Label.SetText(HudText(Text))
                    set Chars += Text.Length
                else:
                    Label.SetText(HudText(""))
            Hold(ReadSeconds(Chars))
            set Start += DialogLinesPerPage

    # Time to read a page: a base plus a bit per character, between 2 and 6.5 s.
    ReadSeconds(Chars:int)<transacts>:float =
        Clamp(1.2 + (Chars * 1.0) * 0.045, 2.0, 6.5)

    Hold(Seconds:float)<suspends>:void =
        set SkipAsked = false
        var Waited:float = 0.0
        loop:
            if (SkipAsked? or Waited >= Seconds):
                break
            Sleep(0.1)
            set Waited += 0.1
        set SkipAsked = false

    Fade(From:float, To:float)<suspends>:void =
        for (Step := 0..4):
            Alpha := From + (To - From) * ((Step * 1.0) / 4.0)
            set PanelMat.BackgroundOpacity = 0.94 * Alpha
            set PanelMat.StrokeOpacity = Alpha
            set ShadowMat.BackgroundOpacity = 0.6 * Alpha
            Opacity := ToOpacity(Alpha)
            SpeakerLabel.SetTextOpacity(Opacity)
            for (Label : LineLabels):
                Label.SetTextOpacity(Opacity)
            Sleep(0.04)

MakeDialogBox():dialog_box =
    PanelMat := MI_UI_Panel{}
    ShadowMat := MI_UI_PanelShadow{}
    SpeakerLabel := PanelText("", 24.0)
    LineLabels := for (Index := 1..DialogLinesPerPage) do PanelText("", 19.0)
    Lines := stack_box:
        Orientation := orientation.Vertical
        Slots := for (Label : LineLabels) do stack_box_slot{Widget := Label, HorizontalAlignment := horizontal_alignment.Left}
    Root := overlay:
        Slots := array:
            overlay_slot:
                Widget := material_block{DefaultImage := ShadowMat, DefaultDesiredSize := vector2{X := 820.0, Y := 150.0}}
                Padding := margin{Left := 5.0, Top := 5.0}
            overlay_slot:
                Widget := material_block{DefaultImage := PanelMat, DefaultDesiredSize := vector2{X := 820.0, Y := 150.0}}
                Padding := margin{Right := 5.0, Bottom := 5.0}
            overlay_slot:
                HorizontalAlignment := horizontal_alignment.Left
                VerticalAlignment := vertical_alignment.Top
                Padding := margin{Left := 26.0, Top := 14.0, Right := 26.0}
                Widget := stack_box:
                    Orientation := orientation.Vertical
                    Slots := array:
                        stack_box_slot:
                            Widget := SpeakerLabel
                            HorizontalAlignment := horizontal_alignment.Left
                            Padding := margin{Bottom := 4.0}
                        stack_box_slot:
                            Widget := Lines
                            HorizontalAlignment := horizontal_alignment.Left
    Root.SetVisibility(widget_visibility.Hidden)
    dialog_box:
        Root := Root
        PanelMat := PanelMat
        ShadowMat := ShadowMat
        SpeakerLabel := SpeakerLabel
        LineLabels := LineLabels

# The quest tracker (the Skysailor's Logbook), right edge of the screen:
#     CHAPTER
#     The Silent Mills
#     Break the chains on the windmills  2/4
quest_tracker := class:
    Root<public>:widget
    Kicker:text_block
    TitleLabel:text_block
    ObjectiveLabel:text_block

    Set<public>(Main:logic, Title:string, Objective:string):void =
        Kicker.SetText(HudText(if (Main?) then "CHAPTER" else "QUEST"))
        TitleLabel.SetText(HudText(Title))
        ObjectiveLabel.SetText(HudText(Objective))
        Root.SetVisibility(widget_visibility.Visible)

    Clear<public>():void =
        Root.SetVisibility(widget_visibility.Hidden)

MakeQuestTracker():quest_tracker =
    Kicker := OutlinedText("QUEST", 14.0, SparkGold)
    TitleLabel := OutlinedText("", 20.0, Starwhite)
    ObjectiveLabel := OutlinedText("", 16.0, CreamCloud)
    Root := stack_box:
        Orientation := orientation.Vertical
        Slots := array:
            stack_box_slot:
                Widget := Kicker
                HorizontalAlignment := horizontal_alignment.Right
            stack_box_slot:
                Widget := TitleLabel
                HorizontalAlignment := horizontal_alignment.Right
            stack_box_slot:
                Widget := ObjectiveLabel
                HorizontalAlignment := horizontal_alignment.Right
    Root.SetVisibility(widget_visibility.Hidden)
    quest_tracker:
        Root := Root
        Kicker := Kicker
        TitleLabel := TitleLabel
        ObjectiveLabel := ObjectiveLabel

# One player's quest HUD: tracker on the right edge, dialogue box in the lower middle.
quest_hud := class:
    Dialog<public>:dialog_box
    Tracker<public>:quest_tracker

    Show<public>(UI:player_ui):void =
        Canvas := canvas:
            Slots := array:
                canvas_slot:
                    Anchors := anchors{Minimum := vector2{X := 1.0, Y := 0.3}, Maximum := vector2{X := 1.0, Y := 0.3}}
                    Offsets := margin{Left := -48.0, Top := 0.0}
                    Alignment := vector2{X := 1.0, Y := 0.0}
                    SizeToContent := true
                    Widget := Tracker.Root
                canvas_slot:
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.74}, Maximum := vector2{X := 0.5, Y := 0.74}}
                    Offsets := margin{Left := 0.0, Top := 0.0}
                    Alignment := vector2{X := 0.5, Y := 1.0}
                    SizeToContent := true
                    Widget := Dialog.Root
        UI.AddWidget(Canvas)
