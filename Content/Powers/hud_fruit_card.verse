using { /Verse.org/Assets }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Icons }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Materials }

# The main HUD element, bottom-left above Fortnite's health bar: which fruit you hold,
# how strong it is and when you can use it.
# - Fruit icon inside a radial cooldown ring in the fruit's core colour.
# - Fruit name on a rarity-coloured ribbon, the rarity written under it, 5 stars.
# - While cooling down the ring refills clockwise and the icon is greyed; the last
#   3 seconds show a big number. At 0 a white ring pings outward and the icon pops.
# - A shard spark on the top-right corner twinkles every 6 seconds.
# - Each fruit dresses the card in its own theme (hud_theme.verse): panel colours,
#   ring shape, art behind the icon and in the corner, and its own motion. The
#   Tickberry card is a clock: a second hand ticks around a 12-tick ring, a gear
#   turns, and the cooldown runs the hand backwards.
fruit_card := class:
    Root<public>:widget
    PanelMat:MI_UI_Panel
    ShadowMat:MI_UI_PanelShadow
    RingMat:MI_UI_CooldownRing
    HandMat:MI_UI_ClockHand
    Hand:material_block
    Backdrop:texture_block
    Corner:texture_block
    PingMat:MI_UI_Flash
    RibbonMat:MI_UI_Pill
    Ring:material_block
    Ping:material_block
    Icon:texture_block
    Spark:texture_block
    Countdown:text_block
    NameLabel:text_block
    RarityLabel:text_block
    StarLabels:[]text_block

    var CoreColor:color = SparkGold
    var HasFruit:logic = false
    var ShownName:string = ""
    var Cooling:logic = false
    var ShownStars:int = 0
    var RimId:int = 0
    var PopId:int = 0
    var Started:logic = false
    var Theme:fruit_theme = fruit_theme{}
    var MotionId:int = 0
    var HandPos:float = 0.0
    var RewindSteps:int = 0
    var CornerFlip:logic = false

    RingSize:float = 108.0
    IconSize:float = 76.0

    # Starts the idle twinkle. Call once after the card is on screen.
    Start<public>():void =
        if (Started?):
            return
        set Started = true
        spawn{ TwinkleLoop() }

    SetFruit<public>(Name:string, Rarity:fruit_rarity, Image:texture, Core:color, Stars:int, NewTheme:fruit_theme):void =
        Changed := if (HasFruit?, ShownName = Name) then false else true
        set ShownName = Name
        set HasFruit = true
        set CoreColor = Core
        NameLabel.SetText(HudText(Name))
        RarityLabel.SetText(HudText(RarityName(Rarity)))
        set RibbonMat.BackgroundColor1 = RarityColor(Rarity)
        Icon.SetImage(Image)
        if (not Cooling?):
            Icon.SetTint(NamedColors.White)
            set RingMat.Progress = 1.0
        ApplyTheme(NewTheme, Core)
        SetStars(Stars)
        set RimId += 1
        if (Rarity = fruit_rarity.mythic):
            spawn{ MythicRimLoop(RimId) }
        if (Changed?):
            spawn{ Pop() }

    SetEmpty<public>():void =
        set HasFruit = false
        set ShownName = ""
        set Cooling = false
        set RimId += 1
        ApplyTheme(fruit_theme{}, SparkGold)
        NameLabel.SetText(HudText("No fruit"))
        RarityLabel.SetText(HudText("Eat a Skyfruit"))
        set RibbonMat.BackgroundColor1 = CreamCloud
        Icon.SetImage(T_Icon_NoFruit)
        Icon.SetTint(NamedColors.White)
        set RingMat.Progress = 0.0
        Countdown.SetText(HudText(""))
        SetStars(0)

    # Dresses the card in a fruit's theme and starts that theme's motion.
    ApplyTheme(NewTheme:fruit_theme, Core:color):void =
        set Theme = NewTheme
        set PanelMat.BackgroundGradientOn = 1.0
        set PanelMat.BackgroundColor1 = NewTheme.PanelTop
        set PanelMat.BackgroundColor2 = NewTheme.PanelBottom
        set PanelMat.BackgroundColor1Position = 0.0
        set PanelMat.BackgroundColor2Position = 1.0
        set PanelMat.BackgroundGradientRotation = 90.0
        set PanelMat.StrokeColor1 = NewTheme.Stroke
        set RibbonMat.StrokeColor1 = NewTheme.Stroke
        set ShadowMat.BackgroundColor1 = NewTheme.Shadow
        set RingMat.SegmentCount = NewTheme.RingSegments
        set RingMat.SegmentGap = NewTheme.RingGap
        set RingMat.StrokeColor = NewTheme.Stroke
        set RingMat.EmptyColor = NewTheme.Stroke
        set RingMat.GradientOn = 0.0
        set CoreColor = if (Fill := NewTheme.RingFill?) then Fill else Core
        if (not Cooling?):
            set RingMat.Color1 = CoreColor
        set HandMat.Color1 = NewTheme.Stroke
        if (Image := NewTheme.Backdrop?):
            Backdrop.SetImage(Image)
            Backdrop.SetVisibility(widget_visibility.Visible)
        else:
            Backdrop.SetVisibility(widget_visibility.Hidden)
        if (Image := NewTheme.Corner?):
            Corner.SetImage(Image)
            Corner.SetVisibility(widget_visibility.Visible)
        else:
            Corner.SetVisibility(widget_visibility.Hidden)
        set MotionId += 1
        if (NewTheme.Motion = card_motion.Clockwork):
            Hand.SetVisibility(widget_visibility.Visible)
            spawn{ ClockLoop(MotionId) }
        else:
            Hand.SetVisibility(widget_visibility.Hidden)

    # Clockwork motion. At rest the hand ticks forward once a second and the gear
    # turns half a tooth with it. While cooling down (and once more when the power
    # is ready) the hand runs backwards fast: the clock rewinds.
    ClockLoop(Id:int)<suspends>:void =
        loop:
            if (MotionId <> Id):
                return
            Rewinding := if (Cooling? or RewindSteps > 0) then true else false
            if (Rewinding?):
                set HandPos -= 1.0 / 12.0
                if (RewindSteps > 0):
                    set RewindSteps -= 1
            else:
                set HandPos += 1.0 / 12.0
            if (HandPos < 0.0):
                set HandPos += 1.0
            if (HandPos >= 1.0):
                set HandPos -= 1.0
            set HandMat.Rotation = HandPos
            set CornerFlip = if (CornerFlip?) then false else true
            if (CornerFlip?, Alt := Theme.CornerAlt?):
                Corner.SetImage(Alt)
            else if (Image := Theme.Corner?):
                Corner.SetImage(Image)
            if (Rewinding?):
                Sleep(if (RewindSteps > 0) then 0.03 else 0.12)
            else:
                Sleep(1.0)

    SetStars<public>(Stars:int):void =
        for (Index -> Label : StarLabels):
            if (Index < Stars):
                Label.SetTextColor(SparkGold)
                Label.SetTextOpacity(1.0)
            else:
                Label.SetTextColor(LilacShade)
                Label.SetTextOpacity(0.7)
        if (HasFruit?, Stars > ShownStars, ShownStars > 0, Star := StarLabels[Stars - 1]):
            spawn{ PopText(Star, 24.0) }
        set ShownStars = Stars

    # Remaining and Total in seconds. Called about 10 times per second while cooling.
    SetCooldown<public>(Remaining:float, Total:float):void =
        if (Remaining <= 0.0 or Total <= 0.0):
            if (Cooling?):
                set Cooling = false
                Icon.SetTint(NamedColors.White)
                set RingMat.Progress = 1.0
                set RingMat.Color1 = CoreColor
                Countdown.SetText(HudText(""))
                set RewindSteps = 12
                spawn{ ReadyPing() }
                spawn{ Pop() }
            return
        if (not Cooling?):
            set Cooling = true
            Icon.SetTint(MakeColorFromSRGBValues(110, 104, 120))
        Done := 1.0 - Remaining / Total
        set RingMat.Progress = Clamp(Done, 0.0, 1.0)
        if (Remaining <= 3.0, Seconds := Ceil[Remaining]):
            Countdown.SetText(HudText("{Seconds}"))
        else:
            Countdown.SetText(HudText(""))

    # The power was pressed while still cooling down: the ring blinks crimson.
    Refuse<public>():void =
        spawn{ RefuseBlink() }

    RefuseBlink()<suspends>:void =
        set RingMat.Color1 = EclipseCrimson
        set RingMat.EmptyColor = EclipseCrimson
        Sleep(0.15)
        set RingMat.Color1 = CoreColor
        set RingMat.EmptyColor = Theme.Stroke

    # A white ring that grows out of the cooldown ring and fades.
    ReadyPing()<suspends>:void =
        set PingMat.Progress = 1.0
        for (Step := 0..5):
            Grow := 0.72 + 0.054 * (Step * 1.0)
            set PingMat.Scale = Grow
            set PingMat.Thickness = 0.3 - 0.04 * (Step * 1.0)
            Sleep(0.03)
        set PingMat.Progress = 0.0

    # Pop: the fruit icon and ring scale to 112% and back.
    Pop()<suspends>:void =
        set PopId += 1
        MyId := PopId
        for (Scale : PopScales):
            if (PopId <> MyId):
                return
            Ring.SetDesiredSize(vector2{X := RingSize * Scale, Y := RingSize * Scale})
            Icon.SetDesiredSize(vector2{X := IconSize * Scale, Y := IconSize * Scale})
            Sleep(PopStepSeconds)

    PopText(Label:text_block, Size:float)<suspends>:void =
        for (Scale : PopScales):
            Label.SetTextSize(Size * Scale * Scale)
            Sleep(PopStepSeconds)

    TwinkleLoop()<suspends>:void =
        loop:
            Sleep(6.0)
            Spark.SetVisibility(widget_visibility.Visible)
            for (Step : array{0.3, 0.7, 1.0, 0.7, 0.3}):
                Spark.SetDesiredSize(vector2{X := 30.0 * Step, Y := 30.0 * Step})
                Sleep(0.08)
            Spark.SetVisibility(widget_visibility.Hidden)

    # Mythic fruits get a slowly shifting rainbow outline on the name ribbon.
    MythicRimLoop(Id:int)<suspends>:void =
        var Hue:float = 0.0
        loop:
            if (RimId <> Id):
                return
            Rim := MakeColorFromHSV(Hue, 0.55, 1.0)
            set RibbonMat.StrokeColor1 = Rim
            set Hue += 12.0
            if (Hue >= 360.0):
                set Hue -= 360.0
            Sleep(0.2)

MakeFruitCard():fruit_card =
    ShadowMat := MI_UI_PanelShadow{}
    PanelMat := MI_UI_Panel{}
    RingMat := MI_UI_CooldownRing{}
    HandMat := MI_UI_ClockHand{}
    set HandMat.SegmentCount = 1.0
    set HandMat.SegmentGap = 0.0
    set HandMat.Progress = 0.03
    set HandMat.Thickness = 0.24
    set HandMat.Scale = 1.0
    set HandMat.EmptyOpacity = 0.0
    set HandMat.StrokeThickness = 0.0
    set HandMat.Color1 = Starwhite
    Hand := material_block{DefaultImage := HandMat, DefaultDesiredSize := vector2{X := 108.0, Y := 108.0}}
    Backdrop := texture_block{DefaultImage := T_Theme_ClockDial, DefaultDesiredSize := vector2{X := 122.0, Y := 122.0}}
    Corner := texture_block{DefaultImage := T_Theme_Gear_A, DefaultDesiredSize := vector2{X := 40.0, Y := 40.0}}
    PingMat := MI_UI_Flash{}
    RibbonMat := MI_UI_Pill{}
    set PingMat.Progress = 0.0
    Ring := material_block{DefaultImage := RingMat, DefaultDesiredSize := vector2{X := 108.0, Y := 108.0}}
    Ping := material_block{DefaultImage := PingMat, DefaultDesiredSize := vector2{X := 132.0, Y := 132.0}}
    Icon := texture_block{DefaultImage := T_Icon_NoFruit, DefaultDesiredSize := vector2{X := 76.0, Y := 76.0}}
    Spark := texture_block{DefaultImage := T_Icon_Spark, DefaultDesiredSize := vector2{X := 1.0, Y := 1.0}}
    Countdown := OutlinedText("", 44.0, Starwhite)
    NameLabel := PanelText("No fruit", 24.0)
    RarityLabel := PanelText("Eat a Skyfruit", 14.0)
    StarLabels := for (Index := 1..5):
        OutlinedText("★", 24.0, LilacShade)
    StarRow := stack_box:
        Orientation := orientation.Horizontal
        Slots := for (Star : StarLabels):
            stack_box_slot:
                Widget := Star
                Padding := margin{Right := 2.0}
    IconGroup := overlay:
        Slots := array:
            overlay_slot:
                Widget := Spacer(132.0, 132.0)
            overlay_slot:
                Widget := Backdrop
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
            overlay_slot:
                Widget := Ring
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
            overlay_slot:
                Widget := Hand
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
            overlay_slot:
                Widget := Icon
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
            overlay_slot:
                Widget := Ping
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
            overlay_slot:
                Widget := Countdown
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
    Ribbon := overlay:
        Slots := array:
            overlay_slot:
                Widget := material_block{DefaultImage := RibbonMat, DefaultDesiredSize := vector2{X := 224.0, Y := 42.0}}
            overlay_slot:
                Widget := NameLabel
                HorizontalAlignment := horizontal_alignment.Center
                VerticalAlignment := vertical_alignment.Center
    Info := stack_box:
        Orientation := orientation.Vertical
        Slots := array:
            stack_box_slot:
                Widget := Ribbon
                HorizontalAlignment := horizontal_alignment.Left
            stack_box_slot:
                Widget := RarityLabel
                HorizontalAlignment := horizontal_alignment.Left
                Padding := margin{Left := 10.0, Top := 4.0}
            stack_box_slot:
                Widget := StarRow
                HorizontalAlignment := horizontal_alignment.Left
                Padding := margin{Left := 8.0, Top := 2.0}
    Content := stack_box:
        Orientation := orientation.Horizontal
        Slots := array:
            stack_box_slot:
                Widget := IconGroup
                VerticalAlignment := vertical_alignment.Center
            stack_box_slot:
                Widget := Info
                VerticalAlignment := vertical_alignment.Center
                Padding := margin{Left := 4.0}
    Root := overlay:
        Slots := array:
            overlay_slot:
                Widget := material_block{DefaultImage := ShadowMat, DefaultDesiredSize := vector2{X := 392.0, Y := 150.0}}
                Padding := margin{Left := 6.0, Top := 6.0}
            overlay_slot:
                Widget := material_block{DefaultImage := PanelMat, DefaultDesiredSize := vector2{X := 392.0, Y := 150.0}}
                Padding := margin{Right := 6.0, Bottom := 6.0}
            overlay_slot:
                Widget := Content
                HorizontalAlignment := horizontal_alignment.Left
                VerticalAlignment := vertical_alignment.Center
                Padding := margin{Left := 4.0, Right := 14.0, Bottom := 6.0}
            overlay_slot:
                Widget := Corner
                HorizontalAlignment := horizontal_alignment.Right
                VerticalAlignment := vertical_alignment.Top
                Padding := margin{Top := -8.0, Right := -2.0}
            overlay_slot:
                Widget := Spark
                HorizontalAlignment := horizontal_alignment.Right
                VerticalAlignment := vertical_alignment.Top
                Padding := margin{Right := 2.0}
    Spark.SetVisibility(widget_visibility.Hidden)
    Card := fruit_card:
        Root := Root
        PanelMat := PanelMat
        ShadowMat := ShadowMat
        RingMat := RingMat
        HandMat := HandMat
        Hand := Hand
        Backdrop := Backdrop
        Corner := Corner
        PingMat := PingMat
        RibbonMat := RibbonMat
        Ring := Ring
        Ping := Ping
        Icon := Icon
        Spark := Spark
        Countdown := Countdown
        NameLabel := NameLabel
        RarityLabel := RarityLabel
        StarLabels := StarLabels
    Card.SetEmpty()
    Card
