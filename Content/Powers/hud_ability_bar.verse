using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }

AbilityCellWidth:float = 132.0

# One move on the ability bar: its key, its name, and a countdown.
#   ready     bright, "READY", a full bar in the fruit's colour
#   cooling   dimmed, the seconds left, the bar fills up again as the move comes back
#   locked    dimmed, a short reason instead of a time (Ascension below ★3)
ability_cell := class:
    Root<public>:widget
    KeyLabel:text_block
    NameLabel:text_block
    TimeLabel:text_block
    Fill:color_block
    Rest:color_block
    var LastText:string = ""

    SetMove<public>(Key:string, Name:string, Color:color):void =
        KeyLabel.SetText(HudText(Key))
        NameLabel.SetText(HudText(Name))
        Fill.SetColor(Color)

    # Remaining and Total in seconds. Note is shown instead of a time when it is not empty.
    SetState<public>(Remaining:float, Total:float, Note:string):void =
        Cooling := if (Remaining > 0.0) then true else false
        Share := if (Cooling?, Total > 0.0) then Clamp(1.0 - Remaining / Total, 0.0, 1.0) else 1.0
        Fill.SetDesiredSize(vector2{X := AbilityCellWidth * Share, Y := 8.0})
        Rest.SetDesiredSize(vector2{X := AbilityCellWidth * (1.0 - Share), Y := 8.0})
        Seconds := Ceil[Remaining] or 0
        Text := if (Note <> "") then Note else if (Cooling?) then "{Seconds}" else "READY"
        # Only touch the text when it changes: this runs 5 times a second.
        if (Text <> LastText):
            set LastText = Text
            TimeLabel.SetText(HudText(Text))
            Dim := if (Cooling? or Note <> "") then true else false
            TimeLabel.SetTextColor(if (Dim?) then LilacShade else SparkGold)
            NameLabel.SetTextOpacity(ToOpacity(if (Dim?) then 0.6 else 1.0))

MakeAbilityCell():ability_cell =
    KeyLabel := OutlinedText("", 16.0, LilacShade)
    NameLabel := OutlinedText("", 18.0, Starwhite)
    TimeLabel := OutlinedText("READY", 30.0, SparkGold)
    Fill := color_block{DefaultColor := SparkGold, DefaultOpacity := 1.0, DefaultDesiredSize := vector2{X := AbilityCellWidth, Y := 8.0}}
    Rest := color_block{DefaultColor := NightPlum, DefaultOpacity := 0.6, DefaultDesiredSize := vector2{X := 0.0, Y := 8.0}}
    Bar := stack_box:
        Orientation := orientation.Horizontal
        Slots := array:
            stack_box_slot{Widget := Fill}
            stack_box_slot{Widget := Rest}
    Column := stack_box:
        Orientation := orientation.Vertical
        Slots := array:
            stack_box_slot:
                HorizontalAlignment := horizontal_alignment.Center
                Widget := KeyLabel
            stack_box_slot:
                HorizontalAlignment := horizontal_alignment.Center
                Widget := TimeLabel
            stack_box_slot:
                HorizontalAlignment := horizontal_alignment.Center
                Widget := NameLabel
            stack_box_slot:
                HorizontalAlignment := horizontal_alignment.Left
                Padding := margin{Top := 4.0}
                Widget := Bar
    Plate := color_block{DefaultColor := NightPlum, DefaultOpacity := 0.55, DefaultDesiredSize := vector2{X := AbilityCellWidth + 16.0, Y := 104.0}}
    Root := overlay:
        Slots := array:
            overlay_slot:
                Widget := Plate
            overlay_slot:
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
                Widget := Column
    ability_cell{Root := Root, KeyLabel := KeyLabel, NameLabel := NameLabel, TimeLabel := TimeLabel, Fill := Fill, Rest := Rest}

# The row of moves of the eaten fruit, bottom-right, where Fortnite's weapon bar is.
# Five cells: Move 1, Move 2, Move 3, Ultimate, Ascension. A fruit with one power
# (Tickberry) shows one cell; without a fruit the row is hidden.
ability_bar := class:
    Root<public>:widget
    Cells<public>:[]ability_cell
    var Shown:logic = false
    var FruitId<public>:string = "?"

    Show<public>(Player:player):void =
        if (Shown?):
            return
        if (UI := GetPlayerUI[Player]):
            Layer := canvas:
                Slots := array:
                    canvas_slot:
                        Anchors := anchors{Minimum := vector2{X := 1.0, Y := 1.0}, Maximum := vector2{X := 1.0, Y := 1.0}}
                        Offsets := margin{Left := -40.0, Top := -36.0}
                        Alignment := vector2{X := 1.0, Y := 1.0}
                        SizeToContent := true
                        Widget := Root
            UI.AddWidget(Layer)
            set Shown = true

    # A new fruit (or none): how many cells show, their keys, names and colour.
    SetFruit<public>(NewFruitId:string, Keys:[]string, Names:[]string, Color:color):void =
        set FruitId = NewFruitId
        for (Index -> Cell : Cells):
            if (Name := Names[Index]):
                Key := Keys[Index] or ""
                Cell.SetMove(Key, Name, Color)
                Cell.Root.SetVisibility(widget_visibility.Visible)
            else:
                Cell.Root.SetVisibility(widget_visibility.Collapsed)

    SetState<public>(Index:int, Remaining:float, Total:float, Note:string):void =
        if (Cell := Cells[Index]):
            Cell.SetState(Remaining, Total, Note)

MakeAbilityBar():ability_bar =
    Cells := for (Index := 1..5):
        MakeAbilityCell()
    Row := stack_box:
        Orientation := orientation.Horizontal
        Slots := for (Cell : Cells):
            stack_box_slot:
                Padding := margin{Left := 6.0}
                Widget := Cell.Root
    ability_bar{Root := Row, Cells := Cells}
