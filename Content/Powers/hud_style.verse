using { /Verse.org/Assets }
using { /Fortnite.com/UI }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }

# "Storybook cards" palette from the Art & VFX bible (see the UI & HUD design guide).
NightPlum<public>:color = MakeColorFromSRGBValues(42, 30, 58)
CreamCloud<public>:color = MakeColorFromSRGBValues(255, 246, 236)
Starwhite<public>:color = MakeColorFromSRGBValues(255, 251, 234)
SparkGold<public>:color = MakeColorFromSRGBValues(255, 224, 102)
LilacShade<public>:color = MakeColorFromSRGBValues(185, 167, 224)
EclipseCrimson<public>:color = MakeColorFromSRGBValues(232, 51, 90)

HudText<public><localizes>(Text:string):message = "{Text}"

# Frame and ribbon colour per rarity.
RarityColor<public>(Rarity:fruit_rarity)<transacts>:color =
    case (Rarity):
        fruit_rarity.common => MakeColorFromSRGBValues(123, 203, 90)
        fruit_rarity.uncommon => MakeColorFromSRGBValues(63, 182, 224)
        fruit_rarity.rare => MakeColorFromSRGBValues(155, 107, 242)
        fruit_rarity.legendary => MakeColorFromSRGBValues(255, 159, 46)
        fruit_rarity.mythic => Starwhite

# Rarity is also written out, so colour-blind players can tell rarities apart.
RarityName<public>(Rarity:fruit_rarity)<transacts>:string =
    case (Rarity):
        fruit_rarity.common => "COMMON"
        fruit_rarity.uncommon => "UNCOMMON"
        fruit_rarity.rare => "RARE"
        fruit_rarity.legendary => "LEGENDARY"
        fruit_rarity.mythic => "MYTHIC"

# Text on a cream panel: Night Plum, no shadow.
PanelText<public>(Text:string, Size:float):text_block =
    text_block:
        DefaultText := HudText(Text)
        DefaultTextColor := NightPlum
        DefaultTextSize := Size

# Text over the world: light colour with a Night Plum drop "stroke".
OutlinedText<public>(Text:string, Size:float, Color:color):text_block =
    text_block:
        DefaultText := HudText(Text)
        DefaultTextColor := Color
        DefaultTextSize := Size
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NightPlum
        DefaultShadowOpacity := 1.0

# An invisible block. Changing its size moves the widgets next to it (used to slide).
Spacer<public>(Width:float, Height:float):color_block =
    color_block:
        DefaultColor := NightPlum
        DefaultOpacity := 0.0
        DefaultDesiredSize := vector2{X := Width, Y := Height}

# Scale steps for the "Pop" animation (1.0 -> 1.12 -> 1.0 in 0.25 s).
PopScales<public>:[]float = array{1.05, 1.1, 1.12, 1.08, 1.03, 1.0}
PopStepSeconds<public>:float = 0.04

# Widget opacity, 0.0 to 1.0.
hud_opacity<public> := type{_X:float where 0.0 <= _X, _X <= 1.0}

# Any float clamped into a widget opacity.
ToOpacity<public>(Value:float)<transacts>:hud_opacity =
    if (Opacity := hud_opacity[Value]) then Opacity
    else if (Value > 1.0) then 1.0
    else 0.0
