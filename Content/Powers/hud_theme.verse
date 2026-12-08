using { /Verse.org/Assets }
using { /Verse.org/Colors }
using { /slappy_salah@fortnite.com/skyfruitsaga/HudArt/Icons }

# How a fruit card moves while it shows this fruit.
card_motion<public> := enum:
    # Plain storybook card: twinkle only.
    Storybook
    # Clock: a second hand ticks around the ring once a second and the corner gear
    # turns with it. During the cooldown the hand spins backwards (rewinding), and
    # when the power is ready it rewinds one full turn.
    Clockwork

# fruit_theme{} is the plain storybook card, used by fruits without their own theme.
# The look of the fruit card for one fruit, so the card matches what the power does.
# Rarity stays readable on top of any theme: the ribbon keeps the rarity colour
# and the rarity is written out.
fruit_theme<public> := class<concrete><computes>:
    # Panel fill, top to bottom.
    PanelTop<public>:color = MakeColorFromSRGBValues(255, 246, 236)
    PanelBottom<public>:color = MakeColorFromSRGBValues(255, 246, 236)
    # Panel and ribbon outline, and the panel's drop shadow.
    Stroke<public>:color = MakeColorFromSRGBValues(42, 30, 58)
    Shadow<public>:color = MakeColorFromSRGBValues(185, 167, 224)
    # Cooldown ring: 1 is a solid ring, 12 makes a clock face.
    RingSegments<public>:float = 1.0
    RingGap<public>:float = 0.0
    # The ring fades from RingStart to the fruit's core colour.
    RingStart<public>:color = MakeColorFromSRGBValues(255, 224, 102)
    # Solid ring colour instead of the core colour, for core colours too pale to
    # read on the panel.
    RingFill<public>:?color = false
    # Art drawn behind the fruit icon, and in the card's top-right corner.
    Backdrop<public>:?texture = false
    Corner<public>:?texture = false
    # Second corner frame, swapped with Corner to animate it (for example a gear).
    CornerAlt<public>:?texture = false
    Motion<public>:card_motion = card_motion.Storybook
