using { /Verse.org/Assets }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Materials }

# One short confirmation card, top-centre: icon, bold title, optional subtitle.
# Slides down 40 px while fading in (0.2 s), holds 2.5 s, fades out (0.3 s).
toast := class<unique>:
    Root<public>:widget
    PanelMat:MI_UI_Panel
    ShadowMat:MI_UI_PanelShadow
    Slide:color_block
    Icon:texture_block
    Title:text_block
    Subtitle:text_block

    SetFade(Alpha:float):void =
        set PanelMat.BackgroundOpacity = 0.92 * Alpha
        set PanelMat.StrokeOpacity = Alpha
        set ShadowMat.BackgroundOpacity = 0.6 * Alpha
        Title.SetTextOpacity(ToOpacity(Alpha))
        Subtitle.SetTextOpacity(ToOpacity(0.75 * Alpha))

    Enter<public>()<suspends>:void =
        for (Step := 0..5):
            T := (Step * 1.0) / 5.0
            Slide.SetDesiredSize(vector2{X := 1.0, Y := 40.0 * (1.0 - T)})
            SetFade(T)
            if (Step = 2):
                Icon.SetVisibility(widget_visibility.Visible)
            Sleep(0.04)

    Leave<public>()<suspends>:void =
        for (Step := 1..6):
            T := (Step * 1.0) / 6.0
            SetFade(1.0 - T)
            if (Step = 3):
                Icon.SetVisibility(widget_visibility.Hidden)
            Sleep(0.05)

MakeToast(TitleText:string, SubtitleText:string, Image:texture, Danger:logic):toast =
    PanelMat := MI_UI_Panel{}
    ShadowMat := MI_UI_PanelShadow{}
    if (Danger?):
        set PanelMat.StrokeColor1 = EclipseCrimson
    Slide := Spacer(1.0, 40.0)
    Icon := texture_block{DefaultImage := Image, DefaultDesiredSize := vector2{X := 48.0, Y := 48.0}}
    Title := PanelText(TitleText, 22.0)
    Subtitle := PanelText(SubtitleText, 16.0)
    if (Danger?):
        Title.SetTextColor(EclipseCrimson)
    Text := stack_box:
        Orientation := orientation.Vertical
        Slots := array:
            stack_box_slot:
                Widget := Title
                HorizontalAlignment := horizontal_alignment.Left
            stack_box_slot:
                Widget := Subtitle
                HorizontalAlignment := horizontal_alignment.Left
    if (SubtitleText = ""):
        Subtitle.SetVisibility(widget_visibility.Collapsed)
    Card := overlay:
        Slots := array:
            overlay_slot:
                Widget := material_block{DefaultImage := ShadowMat, DefaultDesiredSize := vector2{X := 440.0, Y := 76.0}}
                Padding := margin{Left := 5.0, Top := 5.0}
            overlay_slot:
                Widget := material_block{DefaultImage := PanelMat, DefaultDesiredSize := vector2{X := 440.0, Y := 76.0}}
                Padding := margin{Right := 5.0, Bottom := 5.0}
            overlay_slot:
                HorizontalAlignment := horizontal_alignment.Left
                VerticalAlignment := vertical_alignment.Center
                Padding := margin{Left := 14.0, Right := 18.0, Bottom := 5.0}
                Widget := stack_box:
                    Orientation := orientation.Horizontal
                    Slots := array:
                        stack_box_slot:
                            Widget := Icon
                            VerticalAlignment := vertical_alignment.Center
                        stack_box_slot:
                            Widget := Text
                            VerticalAlignment := vertical_alignment.Center
                            Padding := margin{Left := 12.0}
    Root := stack_box:
        Orientation := orientation.Vertical
        Slots := array:
            stack_box_slot:
                Widget := Slide
            stack_box_slot:
                Widget := Card
                HorizontalAlignment := horizontal_alignment.Center
                Padding := margin{Bottom := 8.0}
    Icon.SetVisibility(widget_visibility.Hidden)
    Toast := toast:
        Root := Root
        PanelMat := PanelMat
        ShadowMat := ShadowMat
        Slide := Slide
        Icon := Icon
        Title := Title
        Subtitle := Subtitle
    Toast.SetFade(0.0)
    Toast

# Top-centre column of toasts. At most 2 at once; a third pushes the oldest out.
toast_stack := class:
    Root<public>:stack_box = stack_box{Orientation := orientation.Vertical}
    var Active:[]toast = array{}
    HoldSeconds:float = 2.5
    MaxShown:int = 2

    Push<public>(Title:string, Subtitle:string, Image:texture, Danger:logic):void =
        if (Active.Length >= MaxShown, Oldest := Active[0]):
            Remove(Oldest)
        Toast := MakeToast(Title, Subtitle, Image, Danger)
        set Active += array{Toast}
        Root.AddWidget(stack_box_slot{Widget := Toast.Root, HorizontalAlignment := horizontal_alignment.Center})
        spawn{ Run(Toast) }

    Run(Toast:toast)<suspends>:void =
        Toast.Enter()
        Sleep(HoldSeconds)
        if (IsActive[Toast]):
            Toast.Leave()
            Remove(Toast)

    IsActive(Toast:toast)<transacts><decides>:void =
        Active.Find[Toast]

    Remove(Toast:toast):void =
        set Active = for (Other : Active, Other <> Toast) do Other
        Root.RemoveWidget(Toast.Root)
