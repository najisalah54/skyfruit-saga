# The main characters of Skyfruit Saga as chibi storybook figures (SVG). Each is drawn with the feet at
# (0, 0), about 800 units tall, facing the viewer. Looks follow docs/cloudhaven/npcs.md.
from art import *

SKIN = '#F0BC94'; SKIN_D = '#D99A78'; HAIR = '#4B3558'; HAIR_D = '#35243F'


def eye(x, y, r=26, col=PLUM):
    return ell(x, y, r * 0.78, r).replace('/>', ' fill="%s"/>' % col) + circ(x - r * 0.25, y - r * 0.35, r * 0.32).replace('/>', ' fill="%s"/>' % WHITE)


def blush(x, y, r=26):
    return ell(x, y, r, r * 0.6).replace('/>', ' fill="#F58A7A" opacity="0.55"/>')


def smile(x, y, w, open_=False):
    if open_:
        return '<path d="M%g,%g Q%g,%g %g,%g Q%g,%g %g,%g Z" fill="#B23A4A" stroke="%s" stroke-width="8" stroke-linejoin="round"/>' % (
            x - w, y, x, y + w * 0.25, x + w, y, x, y + w * 1.5, x - w, y, PLUM)
    return '<path d="M%g,%g Q%g,%g %g,%g" fill="none" stroke="%s" stroke-width="9" stroke-linecap="round"/>' % (x - w, y, x, y + w * 0.9, x + w, y, PLUM)


def skysailor():
    """The player: a young Skysailor. Flying goggles, a long lagoon-blue scarf, sail-white jacket."""
    s = ''
    # scarf tail streaming behind
    s += U(path('M40,-420 C200,-470 300,-380 420,-440 L440,-350 C330,-300 220,-380 60,-340 Z') +
           path('M40,-400 C180,-380 250,-300 380,-310 L370,-240 C250,-230 170,-310 50,-330 Z'), LAGOON, SW,
           path('M40,-380 C200,-400 300,-330 440,-390 L440,-200 L40,-300 Z'), '#2F93BD')
    # legs and boots
    s += U(rect(-95, -210, 80, 150, 30) + rect(15, -210, 80, 150, 30), '#5A5C96', SW, rect(-40, -210, 30, 150) + rect(70, -210, 30, 150), '#45457A')
    s += U(rect(-120, -90, 110, 90, 34) + rect(10, -90, 110, 90, 34), '#9A6845', SW, rect(-120, -34, 240, 40), '#77492F')
    # arms: right arm raised in a fist, left on the hip
    s += U(rect(-235, -420, 78, 190, 39, 18), CREAM, SW, rect(-235, -300, 78, 80, 0, 18), '#D9CBE8')
    s += U(circ(-222, -240, 44), SKIN, SW)
    s += U(rect(150, -560, 78, 210, 39, 24), CREAM, SW, rect(190, -560, 40, 210, 0, 24), '#D9CBE8')
    s += U(circ(232, -570, 48), SKIN, SW, circ(250, -550, 48), SKIN_D)
    # jacket
    body = path('M-150,-430 Q-160,-190 -130,-175 L130,-175 Q160,-190 150,-430 Q0,-480 -150,-430 Z')
    s += U(body, CREAM, SW, path('M40,-480 L170,-480 L170,-170 L-140,-170 L-140,-215 L60,-215 Z'), '#D9CBE8',
           line(0, -440, 0, -180, 7) + rect(-160, -250, 320, 44).replace('/>', ' fill="%s" stroke="%s" stroke-width="7"/>' % (TERRA, PLUM)))
    s += '<path d="%s" fill="%s" stroke="%s" stroke-width="6" stroke-linejoin="round"/>' % (star4_d(0, -228, 34, 0.36), GOLD, PLUM)
    # scarf around the neck
    s += U(rect(-150, -475, 300, 86, 43), LAGOON, SW, rect(-150, -425, 300, 40), '#2F93BD')
    # head
    s += U(circ(0, -610, 178) + ell(-176, -590, 26, 36) + ell(176, -590, 26, 36), SKIN, SW, circ(40, -560, 178), SKIN_D,
           '<g fill="%s">%s</g>' % (SKIN, circ(-14, -624, 178)))
    s += eye(-70, -580, 34) + eye(70, -580, 34) + blush(-118, -530) + blush(118, -530) + smile(0, -520, 34, True)
    # hair: a messy mop with a few tufts
    hair = path('M-186,-610 C-205,-760 -110,-820 0,-812 C120,-820 205,-750 186,-610 C150,-650 130,-700 96,-716 C60,-670 0,-690 -40,-716 C-70,-670 -140,-680 -186,-610 Z') + \
        path('M-30,-800 C-20,-860 30,-880 60,-850 C40,-840 30,-820 40,-800 Z') + path('M-190,-640 C-230,-650 -236,-700 -210,-720 C-200,-700 -190,-690 -170,-690 Z')
    s += U(hair, HAIR, SW, path('M20,-830 C140,-820 215,-750 190,-600 L100,-710 Z'), HAIR_D)
    # goggles pushed up on the forehead
    s += U(rect(-180, -742, 360, 38, 19), '#9A6845', 7)
    s += U(circ(-72, -728, 58) + circ(72, -728, 58) + rect(-30, -744, 60, 30), '#E9B44C', SW)
    s += U(circ(-72, -728, 38) + circ(72, -728, 38), SKY, 6, None, None,
           '<g fill="%s" opacity="0.8">%s</g>' % (WHITE, rect(-100, -770, 16, 90, 0, 35) + rect(44, -770, 16, 90, 0, 35) + rect(-76, -770, 8, 90, 0, 35) + rect(68, -770, 8, 90, 0, 35)))
    s += spark(300, -660, 30, WHITE, 6) + spark(-300, -470, 24, GOLD, 5)
    return s


def kitsu(halo=True):
    """Kitsu, the cloud-fox spirit: made of cloud, two tails of mist, lantern eyes, a soft gold glow."""
    s = glow(0, -330, 520, GOLD, 0.55) if halo else ''
    CL = '#FFFDF6'; SH = '#CFC2EC'
    # two mist tails curling up, drawn as chains of puffs
    for sx in (-1, 1):
        pts = [(150, -120, 80), (240, -190, 84), (300, -290, 82), (310, -400, 74), (270, -495, 62), (205, -550, 48), (150, -560, 34)]
        if sx < 0:
            pts = [(170, -110, 72), (270, -150, 76), (350, -220, 72), (390, -310, 62), (385, -390, 50), (350, -445, 38)]
        shapes = ''.join(circ(sx * x, y, r) for x, y, r in pts)
        s += U(shapes, CL, SW, ''.join(circ(sx * x + 22, y + 26, r * 0.92) for x, y, r in pts), SH,
               '<g fill="%s">%s</g>' % (CL, ''.join(circ(sx * x - 10, y - 12, r * 0.84) for x, y, r in pts)))
    # body: a sitting bundle of puffs with two little front paws
    bp = [(0, -190, 150), (-90, -120, 95), (90, -120, 95), (0, -300, 120), (-60, -60, 62), (60, -60, 62)]
    shapes = ''.join(circ(x, y, r) for x, y, r in bp)
    s += U(shapes, CL, SW, ''.join(circ(x + 30, y + 34, r * 0.95) for x, y, r in bp), SH,
           '<g fill="%s">%s</g>' % (CL, ''.join(circ(x - 22, y - 26, r * 0.86) for x, y, r in bp)) + line(0, -110, 0, -20, 7, SH))
    # head with tall ears and cheek puffs
    ear = lambda sx: path('M%g,-600 Q%g,-800 %g,-820 Q%g,-720 %g,-560 Z' % (sx * 60, sx * 110, sx * 190, sx * 230, sx * 190))
    s += U(ear(-1) + ear(1), CL, SW, None, None, '<g fill="%s">%s</g>' % (PEACH, path('M-95,-610 Q-125,-740 -172,-770 Q-190,-700 -168,-600 Z') + path('M95,-610 Q125,-740 172,-770 Q190,-700 168,-600 Z')))
    hp = [(0, -500, 170), (-150, -450, 70), (150, -450, 70), (-110, -400, 70), (110, -400, 70), (0, -400, 110)]
    shapes = ''.join(circ(x, y, r) for x, y, r in hp)
    s += U(shapes, CL, SW, ''.join(circ(x + 26, y + 40, r) for x, y, r in hp), SH,
           '<g fill="%s">%s</g>' % (CL, ''.join(circ(x - 16, y - 24, r * 0.9) for x, y, r in hp)))
    # lantern eyes
    for sx in (-1, 1):
        s += glow(sx * 78, -490, 80, AMBER, 0.8)
        s += U(ell(sx * 78, -490, 34, 44), '#FFB547', 7, None, None, ell(sx * 78, -482, 16, 24).replace('/>', ' fill="%s"/>' % WHITE))
    s += U(path('M-20,-420 Q0,-432 20,-420 Q0,-392 -20,-420 Z'), PLUM, 3)
    s += '<path d="M-36,-384 Q-18,-366 0,-384 Q18,-366 36,-384" fill="none" stroke="%s" stroke-width="8" stroke-linecap="round"/>' % PLUM
    s += blush(-130, -420, 28) + blush(130, -420, 28)
    s += '<path d="%s" fill="%s" stroke="%s" stroke-width="6" stroke-linejoin="round"/>' % (star4_d(0, -610, 40, 0.34), GOLD, PLUM)
    s += spark(-360, -620, 30, WHITE, 6) + spark(390, -640, 24, GOLD, 5) + spark(-430, -200, 20, GOLD, 5)
    return s


def rivet(x, y, r=9):
    return circ(x, y, r).replace('/>', ' fill="%s" stroke="%s" stroke-width="4"/>' % ('#E9A56B', PLUM))


def captain_rust():
    """Captain Rust, the mechanical sky pirate: more copper than flesh, a furnace for a heart."""
    s = ''
    # smokestack with a puff
    s += U(rect(150, -700, 70, 260, 10, 8), COPPER_D, SW)
    s += U(circ(215, -760, 50) + circ(275, -810, 40) + circ(250, -860, 28), '#CFC2EC', 7)
    # coat tails and legs
    s += U(path('M-230,-330 L-270,-40 L-110,-70 L0,-40 L110,-70 L270,-40 L230,-330 Z'), RUST, SW, path('M40,-330 L60,-30 L280,-30 L240,-330 Z'), '#8E3D24')
    s += U(rect(-130, -130, 100, 120, 20) + rect(30, -130, 100, 120, 20), COPPER_D, SW)
    s += U(rect(-160, -60, 150, 60, 26) + rect(10, -60, 150, 60, 26), '#4A3550', SW)
    # arms: big pauldrons, a claw and a cannon hand
    s += U(rect(-390, -470, 110, 230, 40, 12), COPPER, SW, rect(-340, -470, 60, 230, 0, 12), COPPER_D)
    s += U(path('M-420,-250 C-470,-200 -450,-120 -400,-110 L-395,-170 L-370,-110 C-320,-130 -310,-210 -350,-250 Z'), '#8A7F92', SW)
    s += U(rect(280, -470, 110, 200, 40, -12), COPPER, SW, rect(330, -470, 60, 200, 0, -12), COPPER_D)
    s += U(rect(300, -300, 130, 190, 24, -12), '#4A3550', SW, rect(380, -300, 50, 190, 0, -12), INK) + U(ell(386, -110, 62, 24, -12), '#1A0F24', 7)
    # barrel chest with the furnace port
    s += U(rect(-250, -560, 500, 300, 110), COPPER, SW, rect(40, -560, 240, 300, 0) + rect(-250, -330, 500, 80), COPPER_D,
           rect(-260, -470, 520, 26).replace('/>', ' fill="%s"/>' % RUST) + ''.join(rivet(x, -457) for x in range(-210, 220, 60)))
    s += U(circ(-320, -500, 100) + circ(320, -500, 100), RUST, SW, circ(-290, -470, 100) + circ(350, -470, 100), '#8E3D24',
           ''.join(rivet(sx * 320 + dx, -560 + abs(dx) * 0.3) for sx in (-1, 1) for dx in (-50, 0, 50)))
    s += U(circ(0, -390, 92), '#4A3550', SW)
    s += circ(0, -390, 66).replace('/>', ' fill="#3A0F1E" stroke="%s" stroke-width="7"/>' % PLUM) + glow(0, -390, 90, CRIMSON, 0.95) + glow(0, -390, 40, AMBER, 1)
    s += line(-66, -390, 66, -390, 7) + line(0, -456, 0, -324, 7)
    # head: a copper bucket with a jaw grille and one lens eye
    s += U(rect(-170, -790, 340, 250, 70), COPPER, SW, rect(40, -790, 140, 250) , COPPER_D,
           ''.join(rivet(x, -765) for x in (-120, -60, 0, 60, 120)))
    s += U(rect(-130, -640, 260, 110, 30), '#8A7F92', SW, rect(-130, -570, 260, 50), '#6B6175',
           ''.join(line(x, -640, x, -530, 7) for x in (-78, -26, 26, 78)) + line(-130, -588, 130, -588, 7))
    s += U(circ(-72, -700, 54), '#4A3550', SW) + circ(-72, -700, 36).replace('/>', ' fill="%s" stroke="%s" stroke-width="6"/>' % (CRIMSON, PLUM)) + glow(-72, -700, 60, CRIMSON, 0.9) + circ(-82, -710, 10).replace('/>', ' fill="%s"/>' % WHITE)
    s += U(rect(30, -720, 96, 40, 12), '#4A3550', 7) + line(30, -735, 132, -700, 12)
    # captain's hat with a gear badge
    s += U(path('M-260,-790 Q-270,-850 -200,-850 Q-160,-980 0,-990 Q160,-980 200,-850 Q270,-850 260,-790 Q0,-830 -260,-790 Z'), INK, SW,
           path('M40,-1000 L280,-1000 L280,-780 L80,-800 Z'), '#150B1F',
           '<path d="M-262,-806 Q0,-846 262,-806" fill="none" stroke="%s" stroke-width="16"/>' % CRIMSON)
    s += gear(0, -900, 50, '#E9B44C')
    return s


def gear(cx, cy, r, fill, teeth=8):
    shapes = circ(cx, cy, r * 0.78) + ''.join(rect(cx - r * 0.2, cy - r * 1.05, r * 0.4, r * 2.1, r * 0.08, 180.0 * i / (teeth / 2)) for i in range(teeth // 2))
    return U(shapes, fill, 6) + circ(cx, cy, r * 0.32).replace('/>', ' fill="%s" stroke="%s" stroke-width="6"/>' % (INK, PLUM))


def eclipse_mark(cx, cy, r, halo=True):
    """The Eclipse Order's mark: a black sun with a crimson ring."""
    return (glow(cx, cy, r * 1.9, CRIMSON, 0.7) if halo else '') + circ(cx, cy, r).replace('/>', ' fill="#150B1F" stroke="%s" stroke-width="%g"/>' % (CRIMSON, r * 0.22)) + \
        '<path d="M%g,%g A%g,%g 0 0 1 %g,%g" fill="none" stroke="%s" stroke-width="%g" stroke-linecap="round" opacity="0.7"/>' % (cx - r * 0.55, cy - r * 0.35, r * 0.66, r * 0.66, cx - r * 0.1, cy - r * 0.65, VIOLET, r * 0.1)


def commander_vell():
    """Commander Vell of the Eclipse Order: a former monk. Tall, hooded, sharp-edged, calm."""
    V = '#6B4FA0'
    s = ''
    # staff with a black star shard
    s += line(290, -20, 290, -760, 30) + line(290, -20, 290, -760, 14, '#6B6175')
    s += U(path('M290,-940 L340,-820 L290,-740 L240,-820 Z'), '#150B1F', SW, None, None, path('M290,-940 L340,-820 L290,-740 Z').replace('/>', ' fill="%s"/>' % V))
    s += glow(290, -840, 110, CRIMSON, 0.55)
    # cloak: a long angular shape with a violet lining
    s += U(path('M-150,-600 L-290,-560 L-250,-20 L250,-20 L290,-560 L150,-600 Z'), INK, SW, path('M40,-620 L300,-570 L260,-10 L90,-10 Z'), '#150B1F',
           path('M-60,-560 L-110,-20 L110,-20 L60,-560 Z').replace('/>', ' fill="%s"/>' % V) + path('M10,-560 L40,-20 L110,-20 L60,-560 Z').replace('/>', ' fill="#523A80"/>') +
           '<path d="M-262,-90 L262,-90" fill="none" stroke="%s" stroke-width="12"/>' % CRIMSON)
    s += U(path('M-150,-600 L-330,-520 L-250,-470 L-110,-520 Z') + path('M150,-600 L330,-520 L250,-470 L110,-520 Z'), '#3A2752', SW)
    s += eclipse_mark(0, -400, 58)
    # hand on the staff
    s += U(circ(290, -470, 36), '#E6D3D8', 7)
    # hood and face
    s += U(path('M0,-900 L190,-760 L170,-560 L0,-500 L-170,-560 L-190,-760 Z'), INK, SW, path('M0,-900 L190,-760 L170,-560 L0,-500 Z'), '#150B1F')
    s += U(path('M0,-800 Q130,-780 120,-650 Q100,-560 0,-540 Q-100,-560 -120,-650 Q-130,-780 0,-800 Z'), '#E6D3D8', 7,
           path('M10,-800 Q130,-780 120,-650 Q100,-560 0,-540 Q60,-640 10,-800 Z'), '#C4AFC4')
    for sx in (-1, 1):
        s += '<path d="M%g,-668 Q%g,-650 %g,-668" fill="none" stroke="%s" stroke-width="9" stroke-linecap="round"/>' % (sx * 82, sx * 55, sx * 28, PLUM)
        s += line(sx * 88, -706, sx * 30, -698, 8)
    s += line(-22, -600, 22, -600, 8)
    s += path('M0,-790 L16,-760 L0,-730 L-16,-760 Z').replace('/>', ' fill="%s" stroke="%s" stroke-width="5"/>' % (CRIMSON, PLUM))
    return s


def elder_haru():
    """Elder Haru: tall, thin and very old, knotted white beard, faded blue robe, a staff with a carved fruit."""
    R = '#8FB4D6'; RD = '#6C8FB8'
    s = ''
    s += line(-250, -10, -250, -700, 32) + line(-250, -10, -250, -700, 16, WOOD)
    s += emblem(-250, -770, 52, False, False, 6)
    s += U(path('M-120,-560 Q-200,-300 -210,-20 L210,-20 Q200,-300 120,-560 Z'), R, SW, path('M30,-580 L230,-580 L230,-10 L70,-10 Z'), RD,
           line(0, -540, -20, -20, 7) + rect(-220, -70, 440, 22).replace('/>', ' fill="%s"/>' % CREAM))
    s += U(rect(-150, -60, 130, 60, 26) + rect(20, -60, 130, 60, 26), WOOD_D, SW)
    # sleeves
    s += U(path('M-120,-540 Q-250,-470 -280,-330 L-190,-300 Q-160,-400 -90,-430 Z') + path('M120,-540 Q230,-440 200,-300 L110,-300 Q120,-390 80,-430 Z'), R, SW,
           path('M120,-540 Q230,-440 200,-300 L150,-300 Z'), RD)
    s += U(circ(-250, -320, 40) + circ(160, -290, 40), SKIN, 7)
    s += U(rect(-140, -390, 280, 40, 12), TERRA, 7)
    # head (bald, big ears) and the beard
    s += U(circ(0, -660, 140) + ell(-140, -650, 26, 38) + ell(140, -650, 26, 38), SKIN, SW, circ(40, -620, 140), SKIN_D, '<g fill="%s">%s</g>' % (SKIN, circ(-12, -672, 140)))
    beard = path('M-120,-610 Q-130,-420 -40,-330 L-30,-290 L30,-290 L40,-330 Q130,-420 120,-610 Q60,-560 0,-580 Q-60,-560 -120,-610 Z') + ell(0, -260, 42, 34) + path('M-30,-240 Q-40,-170 0,-130 Q40,-170 30,-240 Z')
    s += U(beard, WHITE, SW, path('M20,-620 L140,-620 L60,-120 L10,-120 Z'), '#D9CBE8')
    s += U(rect(-34, -312, 68, 26, 10), TERRA, 6)
    for sx in (-1, 1):
        s += U(path('M%g,-700 Q%g,-740 %g,-690 Q%g,-680 %g,-676 Z' % (sx * 20, sx * 80, sx * 128, sx * 80, sx * 20)), WHITE, 7)
        s += '<path d="M%g,-650 Q%g,-664 %g,-650" fill="none" stroke="%s" stroke-width="8" stroke-linecap="round"/>' % (sx * 90, sx * 66, sx * 42, PLUM)
    s += '<path d="M-26,-578 Q0,-560 26,-578" fill="none" stroke="%s" stroke-width="8" stroke-linecap="round"/>' % PLUM
    s += blush(-96, -610, 22) + blush(96, -610, 22)
    return s


CAST = [('Skysailor', skysailor), ('Kitsu', kitsu), ('CaptainRust', captain_rust), ('CommanderVell', commander_vell), ('ElderHaru', elder_haru)]
