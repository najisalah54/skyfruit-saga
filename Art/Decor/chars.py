# The main characters of Skyfruit Saga as storybook anime figures (SVG). Each is drawn with the feet at
# (0, 0), about 800 units tall, facing the viewer. Looks follow docs/cloudhaven/npcs.md.
from art import *
import math

SKIN = '#F6C9A4'; SKIN_D = '#E2A482'; SKIN_L = '#FFE3C8'
HAIR = '#4B3558'; HAIR_D = '#33223F'; HAIR_L = '#7A5A92'


def P(d, fill, sw=0, stroke=PLUM, op=1.0, extra=''):
    return '<path d="%s" fill="%s"%s%s %s/>' % (d, fill, ' stroke="%s" stroke-width="%g" stroke-linejoin="round" stroke-linecap="round"' % (stroke, sw) if sw else '',
                                               ' opacity="%g"' % op if op != 1.0 else '', extra)


def S(d, w=6, col=PLUM, op=1.0):
    """A drawn line: folds, seams, strands."""
    return '<path d="%s" fill="none" stroke="%s" stroke-width="%g" stroke-linecap="round" stroke-linejoin="round" opacity="%g"/>' % (d, col, w, op)


def F(el, fill, sw=0, op=1.0):
    return el.replace('/>', ' fill="%s"%s%s/>' % (fill, ' stroke="%s" stroke-width="%g"' % (PLUM, sw) if sw else '', ' opacity="%g"' % op if op != 1.0 else ''))


def lg(c0, c1, x1=0, y1=0, x2=0, y2=1):
    g = uid('l')
    return 'url(#%s)' % g, '<linearGradient id="%s" x1="%g" y1="%g" x2="%g" y2="%g"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % (g, x1, y1, x2, y2, c0, c1)


def anime_eye(x, y, w, h, iris, iris_d, sx=1, closed=False, lash=True):
    """A big anime eye: white, a two-tone iris with pupil, two highlights, a heavy upper lash."""
    if closed:
        return S('M%g,%g Q%g,%g %g,%g' % (x - w, y, x, y + h * 0.45, x + w, y), 8)
    g, d = lg(iris_d, iris)
    c = uid('e')
    white = 'M%g,%g Q%g,%g %g,%g Q%g,%g %g,%g Q%g,%g %g,%g Q%g,%g %g,%g Z' % (
        x - w, y - h * 0.15, x - w * 0.6, y - h, x + w * 0.1, y - h, x + w, y - h, x + w, y - h * 0.1,
        x + w, y + h * 0.8, x, y + h, x - w * 0.9, y + h, x - w, y - h * 0.15)
    s = d + '<clipPath id="%s"><path d="%s"/></clipPath>' % (c, white)
    s += P(white, '#FFFFFF')
    s += '<g clip-path="url(#%s)">' % c
    s += F(ell(x, y + h * 0.08, w * 0.74, h * 0.95), g) + F(ell(x, y + h * 0.15, w * 0.36, h * 0.5), PLUM)
    s += F(ell(x, y + h * 0.62, w * 0.5, h * 0.28), WHITE, 0, 0.45)
    s += F(rect(x - w, y - h, w * 2, h * 0.3), PLUM, 0, 0.22)
    s += F(ell(x - w * 0.34 * sx, y - h * 0.36, w * 0.3, h * 0.26), '#FFFFFF') + F(circ(x + w * 0.36 * sx, y + h * 0.42, w * 0.14), '#FFFFFF')
    s += '</g>'
    # upper lash with a flick at the outer corner, thin lower line
    ox = x + w * sx
    s += S('M%g,%g Q%g,%g %g,%g Q%g,%g %g,%g' % (x - w * sx, y - h * 0.5, x - w * 0.6 * sx, y - h * 1.04, x + w * 0.1 * sx, y - h * 1.04, ox, y - h * 1.02, ox + w * 0.06 * sx, y - h * 0.4), 11)
    if lash:
        s += S('M%g,%g l%g,%g' % (ox, y - h * 0.55, w * 0.32 * sx, -h * 0.2), 7)
    s += S('M%g,%g Q%g,%g %g,%g' % (x - w * 0.5, y + h * 1.0, x, y + h * 1.08, x + w * 0.5, y + h * 1.0), 4, PLUM, 0.6)
    return s


def blush(x, y, r=26):
    return F(ell(x, y, r, r * 0.55), '#FF8E86', 0, 0.5) + ''.join(S('M%g,%g l-7,12' % (x + d, y - 6), 3, '#E0605E', 0.7) for d in (-10, 2, 14))


def skysailor():
    """The player: a young Skysailor. Flying goggles, a long lagoon-blue scarf, sail-white jacket, a
    Skyblade on the back, a Skyfruit held high."""
    s = ''
    SC_D = '#2A87B5'; SC_L = '#7ED6F2'; J_D = '#D8CBEA'; J_DD = '#B9A7E0'; TR = '#55598F'; TR_D = '#3E4072'; BT = '#9A6845'; BT_D = '#6F4630'
    # ---- behind: the Skyblade's hilt over the left shoulder, and the scarf streaming to the right
    s += '<g transform="rotate(-28 -90 -470)">' + U(rect(-104, -700, 28, 210, 10), '#5A5C96', 7, rect(-90, -700, 14, 210), TR_D) + \
        U(rect(-134, -520, 88, 26, 12), '#E9B44C', 7) + U(circ(-90, -712, 22), '#E9B44C', 7) + '</g>'
    tail1 = 'M70,-520 C170,-580 250,-500 330,-540 C380,-565 420,-560 450,-530 L436,-450 C400,-470 370,-470 330,-450 C250,-410 180,-470 90,-440 Z'
    tail2 = 'M70,-500 C150,-470 200,-400 290,-400 C330,-400 360,-410 385,-430 L395,-350 C360,-330 320,-326 280,-330 C190,-340 150,-410 80,-430 Z'
    s += U(P(tail2, '', 0)[:-2].replace(' fill=""', '') + '/>', LAGOON, SW, path('M70,-470 C200,-420 280,-360 400,-380 L400,-320 L70,-420 Z'), SC_D,
           S('M130,-455 C190,-430 230,-380 300,-372', 5, SC_D) + S('M300,-398 l8,62 M330,-402 l10,62 M360,-412 l12,60', 4, SC_L, 0.8))
    s += U(path(tail1), LAGOON, SW, path('M70,-490 C200,-520 300,-470 450,-500 L440,-440 L80,-430 Z'), SC_D,
           S('M120,-515 C200,-540 260,-490 340,-515', 5, SC_L, 0.9) + S('M380,-548 l-6,84 M410,-545 l-4,80', 4, SC_L, 0.8))
    # ---- legs: trousers tucked into tall cuffed boots
    for sx in (-1, 1):
        x = sx * 62
        s += U(path('M%g,-330 L%g,-330 L%g,-150 L%g,-150 Z' % (x - 52, x + 52, x + 44, x - 44)), TR, SW, rect(x + 8 if sx > 0 else x + 14, -330, 50, 190), TR_D,
               S('M%g,-250 q14,8 30,2 M%g,-200 q-12,10 -30,4' % (x - 30, x + 30), 4, TR_D))
        boot = 'M%g,-170 L%g,-170 L%g,-60 Q%g,-58 %g,-22 L%g,0 L%g,0 Z' % (x - 46, x + 46, x + 44, x + 82 if sx > 0 else x + 60, x + 84 if sx > 0 else x + 62, x + 84 if sx > 0 else x + 62, x - 62 if sx < 0 else x - 46)
        if sx < 0:
            boot = 'M%g,-170 L%g,-170 L%g,0 L%g,0 L%g,-22 Q%g,-58 %g,-60 Z' % (x - 46, x + 46, x + 46, x - 84, x - 84, x - 82, x - 44)
        s += U(path(boot), BT, SW, rect(x - 90, -30, 180, 34) + rect(x + 14, -170, 40, 150), BT_D,
               F(rect(x - 90, -12, 180, 14), '#4A2E22') + S('M%g,-100 h44' % (x - 22), 5, BT_D))
        s += U(rect(x - 54, -190, 108, 44, 14), '#C08A5E', 7, rect(x - 54, -166, 108, 20), BT) + F(rect(x - 14, -178, 28, 22, 5), '#E9B44C', 5)
    # ---- left arm on the hip (viewer's left), glove
    s += U(path('M-112,-520 C-190,-500 -214,-420 -196,-350 L-140,-330 C-150,-390 -130,-430 -96,-450 Z'), CREAM, SW, path('M-150,-520 C-200,-470 -206,-400 -196,-350 L-166,-340 C-176,-420 -160,-470 -130,-500 Z'), J_D,
           S('M-176,-420 q14,10 30,6', 4, J_DD) + F(rect(-210, -376, 90, 20, 0, 14), TERRA))
    s += U(ell(-150, -322, 36, 30, 20), BT, 7, ell(-142, -312, 36, 30, 20), BT_D)
    # ---- jacket: flared hem, collar, trim, double gold buttons, belt with pouch and star buckle
    body = 'M-112,-524 C-124,-440 -110,-380 -124,-296 Q0,-268 124,-296 C110,-380 124,-440 112,-524 Q0,-560 -112,-524 Z'
    gj, dj = lg(CREAM, '#F3E6DA')
    s += dj + U(path(body), gj, SW, path('M36,-560 L140,-560 L140,-280 L-130,-280 L-124,-318 Q20,-300 70,-330 C60,-400 70,-470 36,-560 Z'), J_D,
                P('M-18,-545 L0,-300 L18,-545 Z', LAGOON) + P('M0,-520 L0,-300 L18,-545 Z', SC_D) +
                S('M-22,-548 C-30,-470 -20,-380 -6,-296', 6) + S('M22,-548 C30,-470 20,-380 6,-296', 6) +
                S('M-124,-306 Q0,-278 124,-306', 14, TERRA) + S('M-124,-318 Q0,-290 124,-318', 4, PLUM, 0.5) +
                ''.join(F(circ(sx * 44, y, 10), '#E9B44C', 4) for sx in (-1, 1) for y in (-480, -430)) +
                S('M-96,-470 q18,-14 40,-8 M96,-470 q-18,-14 -40,-8', 4, J_DD) + S('M-88,-400 q20,12 44,4', 4, J_DD))
    s += U(path('M-120,-372 Q0,-348 120,-372 L122,-334 Q0,-310 -122,-334 Z'), BT, 7, path('M-120,-350 Q0,-326 120,-350 L122,-334 Q0,-310 -122,-334 Z'), BT_D)
    s += U(rect(58, -366, 50, 60, 12, -8), '#C08A5E', 7, rect(58, -334, 50, 30, 0, -8), BT) + F(circ(82, -340, 6), '#E9B44C', 3)
    s += U(circ(0, -344, 26), '#E9B44C', 6) + P(star4_d(0, -344, 18, 0.36), WHITE, 3)
    # ---- right arm raised, holding a Skyfruit up
    s += U(path('M96,-516 C150,-540 190,-600 206,-690 L262,-676 C250,-560 200,-470 120,-440 Z'), CREAM, SW, path('M130,-470 C200,-500 240,-590 262,-676 L236,-682 C214,-580 170,-520 112,-490 Z'), J_D,
           F(rect(196, -668, 80, 20, 0, 12), TERRA) + S('M150,-530 q20,4 34,-10', 4, J_DD))
    s += glow(246, -790, 150, GOLD, 0.8) + emblem(246, -790, 64, False, False, 7)
    s += U(ell(240, -712, 38, 30, -10), BT, 7, ell(250, -704, 36, 26, -10), BT_D) + S('M218,-722 q10,-14 22,-8 M238,-728 q10,-12 22,-4', 5)
    # ---- scarf wrapped at the neck
    s += U(path('M-104,-560 Q0,-510 104,-560 L110,-500 Q0,-450 -110,-500 Z') + ell(74, -500, 40, 34, 20), LAGOON, SW, path('M-110,-520 Q0,-470 110,-520 L110,-480 Q0,-440 -110,-490 Z'), SC_D,
           S('M-80,-540 Q0,-500 80,-540', 5, SC_L, 0.9) + S('M54,-510 q20,10 40,0', 4, SC_D))
    # ---- head
    hx, hy, r = 0, -676, 128
    gs, ds = lg(SKIN_L, SKIN)
    head = 'M%g,%g C%g,%g %g,%g %g,%g C%g,%g %g,%g %g,%g C%g,%g %g,%g %g,%g C%g,%g %g,%g %g,%g Z' % (
        hx, hy - r, hx + r * 0.9, hy - r, hx + r * 1.08, hy - r * 0.3, hx + r, hy + r * 0.2,
        hx + r * 0.9, hy + r * 0.7, hx + r * 0.4, hy + r * 1.0, hx, hy + r * 1.04,
        hx - r * 0.4, hy + r * 1.0, hx - r * 0.9, hy + r * 0.7, hx - r, hy + r * 0.2,
        hx - r * 1.08, hy - r * 0.3, hx - r * 0.9, hy - r, hx, hy - r)
    s += U(ell(hx - r * 1.0, hy + r * 0.2, 22, 32) + ell(hx + r * 1.0, hy + r * 0.2, 22, 32), SKIN, SW, None, None, S('M%g,%g q-10,10 0,22' % (hx - r - 2, hy + r * 0.12), 4, SKIN_D) + S('M%g,%g q10,10 0,22' % (hx + r + 2, hy + r * 0.12), 4, SKIN_D))
    s += ds + U(path(head), gs, SW, path('M%g,%g C%g,%g %g,%g %g,%g L%g,%g Z' % (hx + r * 0.2, hy + r * 1.1, hx + r * 0.9, hy + r * 0.9, hx + r * 1.2, hy + r * 0.1, hx + r * 0.9, hy - r, hx + r * 1.3, hy + r * 1.2)), SKIN_D,
                P('M%g,%g h%g v%g h%g Z' % (hx - r * 1.2, hy - r * 1.2, r * 2.4, r * 1.0, -r * 2.4), SKIN_D, 0, PLUM, 0.35))
    s += anime_eye(hx - 54, hy + 30, 30, 40, '#3FB6E0', '#1E5C8A', -1) + anime_eye(hx + 54, hy + 30, 30, 40, '#3FB6E0', '#1E5C8A', 1)
    s += S('M%g,%g q26,-18 56,-6' % (hx - 86, hy - 34), 9) + S('M%g,%g q-26,-18 -56,-6' % (hx + 86, hy - 34), 9)
    s += S('M%g,%g q4,8 -4,12' % (hx + 2, hy + 62), 4, SKIN_D) + blush(hx - 84, hy + 80, 22) + blush(hx + 84, hy + 80, 22)
    s += P('M%g,%g Q%g,%g %g,%g Q%g,%g %g,%g Z' % (hx - 34, hy + 88, hx, hy + 96, hx + 34, hy + 88, hx, hy + 134, hx - 34, hy + 88), '#B23A4A', 7) + \
        P('M%g,%g Q%g,%g %g,%g Z' % (hx - 26, hy + 91, hx, hy + 104, hx + 26, hy + 91), '#FFFFFF') + F(ell(hx, hy + 116, 14, 8), '#F58A7A')
    # ---- hair: back mass, layered fringe locks, a streak of lagoon blue, one stubborn tuft
    back = 'M-140,-650 C-170,-800 -90,-850 0,-846 C100,-852 172,-800 142,-650 C150,-700 120,-730 100,-740 C40,-780 -40,-780 -100,-740 C-124,-728 -150,-700 -140,-650 Z'
    locks = ('M-138,-640 C-160,-720 -150,-790 -90,-822 C-110,-760 -112,-700 -104,-650 C-118,-670 -128,-660 -138,-640 Z'
             'M-108,-668 C-110,-760 -70,-820 -10,-836 C-50,-780 -62,-730 -58,-690 C-76,-706 -94,-694 -108,-668 Z'
             'M-62,-700 C-50,-780 0,-830 60,-834 C20,-800 6,-760 4,-712 C-16,-730 -40,-722 -62,-700 Z'
             'M0,-716 C16,-790 70,-828 120,-800 C84,-790 66,-750 64,-700 C44,-722 20,-728 0,-716 Z'
             'M60,-706 C76,-770 120,-800 146,-760 C160,-720 150,-680 138,-640 C128,-664 116,-672 104,-664 C94,-690 80,-702 60,-706 Z'
             'M-20,-836 C-30,-900 20,-930 62,-900 C40,-892 30,-870 36,-840 Z')
    s += U(path(back) + path(locks), HAIR, SW, path('M30,-860 C140,-850 190,-780 150,-640 L60,-700 Z'), HAIR_D,
           P('M-62,-700 C-50,-780 0,-830 60,-834 C20,-800 6,-760 4,-712 C-16,-730 -40,-722 -62,-700 Z', LAGOON) +
           S('M-120,-700 C-124,-750 -110,-790 -84,-812', 5, HAIR_L) + S('M-84,-720 C-84,-770 -58,-808 -30,-824', 5, HAIR_L) + S('M24,-740 C36,-780 66,-806 100,-806', 5, HAIR_L) +
           S('M-40,-740 C-30,-780 -6,-810 30,-824', 4, SC_L) + S('M-106,-668 C-110,-700 -106,-730 -100,-750 M-60,-694 C-60,-720 -54,-740 -46,-756 M2,-714 C4,-740 12,-760 20,-772 M62,-704 C66,-730 76,-750 88,-762', 5))
    # ---- goggles pushed up on the forehead
    s += U(path('M-136,-770 Q0,-810 136,-770 L136,-740 Q0,-780 -136,-740 Z'), BT, 6, None, None, S('M-130,-752 Q0,-792 130,-752', 3, BT_D))
    gg, dg = lg('#F6CF6A', '#C98F2E')
    s += dg + U(ell(-58, -782, 52, 44, -6) + ell(58, -782, 52, 44, 6) + rect(-20, -796, 40, 26), gg, 8)
    gl, dl = lg('#BFE9FF', '#4FA3E0')
    for sx in (-1, 1):
        s += dl + U(ell(sx * 58, -782, 36, 29, sx * 6), gl, 5, None, None, F(rect(sx * 58 - 30, -830, 14, 100, 0, 35), WHITE, 0, 0.85) + F(rect(sx * 58 - 8, -830, 7, 100, 0, 35), WHITE, 0, 0.85))
        s += F(circ(sx * 108, -774, 5), PLUM)
    s += spark(-250, -560, 26, GOLD, 5) + spark(360, -700, 22, WHITE, 5) + spark(120, -900, 18, WHITE, 4)
    return s



def rivet(x, y, r=8):
    return F(circ(x, y, r), '#F0B27C', 4) + F(circ(x - r * 0.3, y - r * 0.3, r * 0.3), WHITE)


def gear(cx, cy, r, fill, teeth=8):
    shapes = circ(cx, cy, r * 0.78) + ''.join(rect(cx - r * 0.2, cy - r * 1.05, r * 0.4, r * 2.1, r * 0.08, 180.0 * i / (teeth / 2)) for i in range(teeth // 2))
    return U(shapes, fill, 6) + F(circ(cx, cy, r * 0.32), INK, 6)


def kitsu(halo=True):
    """Kitsu, the cloud-fox spirit: made of cloud, two tails of mist tipped with starlight, lantern eyes,
    a charm rope with a bell, a soft gold glow."""
    s = glow(0, -330, 520, GOLD, 0.55) if halo else ''
    CL = '#FFFDF6'; SH = '#CFC2EC'; SH2 = '#E9E1F7'
    curl = lambda x, y, k, sx=1: S('M%g,%g c%g,%g %g,%g %g,%g c%g,%g %g,%g %g,%g' % (x, y, 10 * k * sx, -22 * k, 40 * k * sx, -16 * k, 34 * k * sx, 6 * k, -4 * k * sx, 14 * k, -20 * k * sx, 10 * k, -16 * k * sx, 0), 5, SH)
    # two mist tails, drawn as chains of puffs, the tips glowing gold
    for sx in (-1, 1):
        pts = [(150, -120, 80), (240, -190, 84), (300, -290, 82), (310, -400, 74), (270, -495, 62), (205, -550, 48), (150, -560, 34)]
        if sx < 0:
            pts = [(170, -110, 72), (270, -150, 76), (350, -220, 72), (390, -310, 62), (385, -390, 50), (350, -445, 38)]
        shapes = ''.join(circ(sx * x, y, r) for x, y, r in pts)
        tx, ty, tr = pts[-2]
        s += U(shapes, CL, SW, ''.join(circ(sx * x + 22, y + 26, r * 0.92) for x, y, r in pts), SH,
               '<g fill="%s">%s</g>' % (SH2, ''.join(circ(sx * x + 6, y + 8, r * 0.9) for x, y, r in pts)) +
               '<g fill="%s">%s</g>' % (CL, ''.join(circ(sx * x - 12, y - 14, r * 0.78) for x, y, r in pts)) +
               glow(sx * tx, ty, tr * 2.2, AMBER, 0.75) + ''.join(curl(sx * x - 20, y + 4, r / 80.0, sx) for x, y, r in pts[1:4]))
        s += spark(sx * pts[-1][0], pts[-1][1] - 60, 22, GOLD, 4)
    # body: a sitting bundle of puffs, chest fluff, front paws with toes
    bp = [(0, -190, 150), (-90, -120, 95), (90, -120, 95), (0, -300, 120), (-60, -60, 62), (60, -60, 62)]
    shapes = ''.join(circ(x, y, r) for x, y, r in bp)
    s += U(shapes, CL, SW, ''.join(circ(x + 30, y + 34, r * 0.95) for x, y, r in bp), SH,
           '<g fill="%s">%s</g>' % (SH2, ''.join(circ(x + 8, y + 10, r * 0.92) for x, y, r in bp)) +
           '<g fill="%s">%s</g>' % (CL, ''.join(circ(x - 22, y - 26, r * 0.82) for x, y, r in bp)) +
           S('M0,-120 L0,-20', 6, SH) + curl(-110, -150, 1.2) + curl(80, -200, 1.0, -1) +
           S('M-84,-24 v-22 M-60,-18 v-24 M-36,-24 v-22 M36,-24 v-22 M60,-18 v-24 M84,-24 v-22', 5, SH))
    chest = [(0, -300, 70), (-52, -280, 50), (52, -280, 50), (-24, -240, 46), (24, -240, 46), (0, -205, 36)]
    s += U(''.join(circ(x, y, r) for x, y, r in chest), CL, 6, ''.join(circ(x + 14, y + 18, r) for x, y, r in chest), SH2)
    # charm rope with a bell
    s += S('M-118,-350 Q0,-290 118,-350', 20) + S('M-118,-350 Q0,-290 118,-350', 10, CRIMSON) + S('M-100,-340 l14,-10 M-60,-326 l14,-8 M-16,-318 l14,-4 M30,-320 l12,4 M70,-332 l12,8', 3, GOLD)
    gb, db = lg('#FFE9A0', '#E9A52C')
    s += db + U(circ(0, -290, 30), gb, 6) + S('M-20,-290 h40', 5) + F(circ(0, -278, 6), PLUM) + F(ell(-10, -302, 8, 5, -30), WHITE, 0, 0.9)
    # head with tall ears, inner ear tufts and cheek fluff
    ear = lambda sx: path('M%g,-600 Q%g,-800 %g,-830 Q%g,-720 %g,-560 Z' % (sx * 60, sx * 110, sx * 190, sx * 236, sx * 190))
    s += U(ear(-1) + ear(1), CL, SW, None, None,
           ''.join(P('M%g,-610 Q%g,-740 %g,-776 Q%g,-700 %g,-600 Z' % (sx * 95, sx * 125, sx * 174, sx * 194, sx * 168), '#FFC9A8') +
                   P('M%g,-610 Q%g,-700 %g,-776 Q%g,-700 %g,-600 Z' % (sx * 125, sx * 150, sx * 174, sx * 194, sx * 168), '#F5A98C') +
                   P('M%g,-600 q%g,-50 %g,-70 q%g,30 %g,40 q%g,-20 %g,-30 q%g,40 %g,62 Z' % (sx * 96, sx * 6, sx * 22, sx * 2, sx * 14, sx * 10, sx * 22, sx * 10, sx * 16), CL) for sx in (-1, 1)))
    hp = [(0, -500, 170), (-150, -450, 70), (150, -450, 70), (-110, -400, 70), (110, -400, 70), (0, -400, 110), (-196, -470, 34), (196, -470, 34), (-176, -410, 30), (176, -410, 30)]
    shapes = ''.join(circ(x, y, r) for x, y, r in hp)
    s += U(shapes, CL, SW, ''.join(circ(x + 26, y + 40, r) for x, y, r in hp), SH,
           '<g fill="%s">%s</g>' % (SH2, ''.join(circ(x + 8, y + 12, r * 0.95) for x, y, r in hp)) +
           '<g fill="%s">%s</g>' % (CL, ''.join(circ(x - 16, y - 24, r * 0.86) for x, y, r in hp[:6])) + curl(-60, -610, 1.0) + curl(40, -620, 0.9, -1))
    # lantern eyes: amber, glowing, with a flame-shaped pupil
    for sx in (-1, 1):
        s += glow(sx * 78, -490, 90, AMBER, 0.85)
        ge, de = lg('#FFE9A0', '#FF8A1F')
        s += de + U(ell(sx * 78, -490, 38, 48), ge, 7, None, None,
                    P('M%g,-520 q16,26 0,56 q-16,-30 0,-56 Z' % (sx * 78), '#B5431E') + F(ell(sx * 78 - 12, -512, 11, 14), WHITE) + F(circ(sx * 78 + 14, -468, 6), WHITE))
        s += S('M%g,-540 q%g,-10 %g,-2' % (sx * 46, sx * 30, sx * 66), 8)
    s += P('M-20,-420 Q0,-434 20,-420 Q0,-390 -20,-420 Z', PLUM, 3) + F(ell(-6, -420, 6, 3), WHITE, 0, 0.7)
    s += S('M-36,-384 Q-18,-364 0,-386 Q18,-364 36,-384', 8) + S('M-150,-430 l-40,-8 M-150,-412 l-38,10 M150,-430 l40,-8 M150,-412 l38,10', 4, SH)
    s += blush(-128, -416, 26) + blush(128, -416, 26)
    s += glow(0, -610, 70, GOLD, 0.8) + P(star4_d(0, -610, 44, 0.32), GOLD, 6) + P(star4_d(0, -610, 20, 0.36), WHITE)
    s += spark(-360, -620, 30, WHITE, 6) + spark(390, -660, 24, GOLD, 5) + spark(-430, -200, 20, GOLD, 5) + spark(300, -80, 16, WHITE, 4)
    return s


def captain_rust():
    """Captain Rust, the mechanical sky pirate: more copper than flesh, a furnace for a heart."""
    CL = '#E9A56B'; DK = '#4A3550'; R_D = '#8E3D24'; GD = '#E9B44C'
    sheen = lambda d: S(d, 10, CL, 0.75)
    s = ''
    # smokestacks with puffs
    for x, h in ((170, 290), (120, 230)):
        s += U(rect(x, -470 - h, 60, h, 8), COPPER_D, SW, rect(x + 30, -470 - h, 30, h), '#6E3A22', F(rect(x - 4, -470 - h, 70, 22), DK))
    s += U(circ(215, -800, 50) + circ(275, -850, 42) + circ(250, -905, 30) + circ(300, -930, 18), '#CFC2EC', 7, circ(235, -785, 50) + circ(290, -838, 42), '#B9A7E0')
    # greatcoat: tails with gold trim
    s += U(path('M-240,-340 L-290,-40 L-180,-80 L-110,-40 L0,-80 L110,-40 L180,-80 L290,-40 L240,-340 Z'), RUST, SW, path('M40,-340 L60,-30 L300,-30 L250,-340 Z'), R_D,
           S('M-282,-70 L-180,-108 L-110,-70 L0,-108 L110,-70 L180,-108 L282,-70', 10, GD) + S('M-150,-330 L-190,-90 M150,-330 L190,-90', 5, R_D) + S('M-80,-300 q-10,120 0,200', 5, R_D))
    # legs: one copper leg, one peg leg, heavy boots
    s += U(rect(-130, -140, 100, 120, 20), COPPER_D, SW, None, None, sheen('M-108,-120 v70') + rivet(-80, -110) + rivet(-80, -60))
    s += U(rect(50, -140, 60, 140, 10), DK, SW) + F(rect(44, -100, 72, 16), GD, 4) + U(rect(36, -24, 88, 24, 8), '#2B1D35', 6)
    s += U(path('M-170,-64 h140 q14,0 14,14 v50 h-170 v-36 q0,-28 16,-28 Z'), DK, SW, rect(-190, -22, 180, 30), '#2B1D35', F(rect(-110, -54, 34, 22, 5), GD, 4))
    # left arm: pauldron, piston forearm, iron claw
    s += U(rect(-392, -470, 112, 230, 40, 12), COPPER, SW, rect(-340, -470, 60, 230, 0, 12), COPPER_D,
           sheen('M-374,-440 l-30,130') + F(rect(-420, -356, 130, 24, 0, 12), DK) + rivet(-372, -300) + rivet(-340, -292))
    s += U(path('M-436,-252 C-490,-200 -470,-110 -410,-96 L-404,-170 L-380,-96 C-322,-116 -308,-206 -350,-252 Z'), '#9C92A6', SW, path('M-390,-252 C-340,-220 -330,-140 -380,-96 L-350,-90 C-300,-150 -310,-230 -350,-260 Z'), '#6B6175',
           S('M-440,-190 q10,-30 40,-40', 6, '#D8D0E0'))
    # right arm: pauldron and a hand cannon with gold bands
    s += U(rect(280, -470, 112, 200, 40, -12), COPPER, SW, rect(332, -470, 60, 200, 0, -12), COPPER_D, sheen('M306,-440 l26,120') + rivet(360, -330) + rivet(330, -326))
    s += U(rect(296, -306, 138, 200, 24, -12), DK, SW, rect(380, -306, 54, 200, 0, -12), INK,
           F(rect(290, -280, 150, 22, 0, -12), GD) + F(rect(300, -180, 150, 22, 0, -12), GD) + S('M330,-290 l34,150', 8, '#7A6485', 0.8))
    s += U(ell(388, -112, 66, 26, -12), '#1A0F24', 7) + glow(388, -112, 50, CRIMSON, 0.7)
    # barrel chest: plates, rivets, coat lapels, pipes, a pressure gauge, the furnace port
    gc, dc = lg('#DA8A4E', COPPER)
    s += dc + U(rect(-250, -566, 500, 310, 110), gc, SW, rect(60, -566, 220, 310, 0) + rect(-250, -326, 500, 80), COPPER_D,
                F(rect(-260, -474, 520, 26), RUST) + ''.join(rivet(x, -461) for x in range(-210, 220, 60)) +
                sheen('M-200,-520 q-30,60 -20,150') + S('M-160,-540 q-20,40 -16,80', 6, WHITE, 0.5) +
                P('M-250,-566 L-90,-566 L-150,-300 L-250,-280 Z', RUST) + P('M250,-566 L90,-566 L150,-300 L250,-280 Z', R_D) +
                S('M-90,-566 L-150,-300 M90,-566 L150,-300', 9, GD) + ''.join(F(circ(sx * 176, y, 11), GD, 4) for sx in (-1, 1) for y in (-420, -360)) +
                S('M-60,-290 q60,30 120,0', 5, COPPER_D) + P('M150,-470 l30,18 l-16,26 l22,20', 'none', 5, '#6E3A22'))
    s += U(circ(-320, -500, 104) + circ(320, -500, 104), RUST, SW, circ(-290, -470, 104) + circ(350, -470, 104), R_D,
           ''.join(rivet(sx * 320 + dx, -566 + abs(dx) * 0.3) for sx in (-1, 1) for dx in (-56, 0, 56)) + S('M-390,-520 q10,-50 60,-70', 9, '#D9764A', 0.9) + S('M250,-520 q10,-50 60,-70', 9, '#D9764A', 0.9) +
           S('M-420,-470 q100,60 200,10 M220,-470 q100,60 200,10', 12, GD))
    s += S('M-120,-300 C-200,-300 -210,-380 -150,-400', 22) + S('M-120,-300 C-200,-300 -210,-380 -150,-400', 11, '#9C92A6')
    s += U(circ(-140, -330, 34), CREAM, 6) + S('M-140,-330 l14,-18', 5, CRIMSON) + S('M-160,-330 h6 M-126,-330 h6 M-140,-352 v6', 3)
    s += U(circ(0, -396, 98), DK, SW) + ''.join(rivet(98 * math.cos(math.radians(a)) * 0.86, -396 + 98 * math.sin(math.radians(a)) * 0.86, 6) for a in range(0, 360, 45))
    s += F(circ(0, -396, 64), '#3A0F1E', 7) + glow(0, -396, 92, CRIMSON, 0.95) + glow(0, -396, 44, AMBER, 1) + glow(0, -400, 18, WHITE, 1)
    s += S('M-64,-396 h128 M0,-460 v128', 7) + S('M-45,-441 l90,90 M45,-441 l-90,90', 4)
    # head: a riveted copper helm, jaw grille with teeth, a lens eye and a patched eye
    gh, dh = lg('#DA8A4E', COPPER)
    s += dh + U(rect(-172, -796, 344, 256, 70), gh, SW, rect(50, -796, 130, 256), COPPER_D,
                ''.join(rivet(x, -770) for x in (-120, -60, 0, 60, 120)) + sheen('M-140,-760 q-14,60 -6,120') + S('M-112,-770 q-8,30 -6,60', 5, WHITE, 0.5) +
                S('M10,-796 v80', 5, COPPER_D) + P('M96,-640 l20,14 l-10,22', 'none', 5, '#6E3A22'))
    s += U(rect(-134, -644, 268, 116, 30), '#9C92A6', SW, rect(-134, -572, 268, 50), '#6B6175',
           ''.join(S('M%g,-644 v116' % x, 7) for x in (-80, -27, 27, 80)) + S('M-134,-590 h268', 7) + ''.join(F(rect(x, -636, 30, 14, 6), '#E7E0EE', 0, 0.8) for x in (-124, -70, -17, 37, 90)))
    s += U(circ(-74, -704, 58), DK, SW) + F(circ(-74, -704, 40), CRIMSON, 6) + glow(-74, -704, 70, CRIMSON, 0.9) + F(circ(-74, -704, 16), '#7A0E2C') + F(circ(-88, -718, 11), WHITE) + F(circ(-62, -692, 5), WHITE)
    s += ''.join(rivet(-74 + 58 * math.cos(math.radians(a)), -704 + 58 * math.sin(math.radians(a)), 5) for a in (30, 150, 270))
    s += U(rect(26, -726, 104, 46, 12), DK, 7) + S('M26,-744 L136,-700', 12) + S('M40,-703 h76', 4, '#7A6485') + rivet(40, -714, 5) + rivet(116, -692, 5)
    s += S('M-150,-664 q30,-20 70,-10', 10, COPPER_D)
    # captain's hat: gold trim, gear badge, a crimson plume
    s += U(path('M150,-900 C250,-1010 360,-980 380,-900 C330,-940 280,-930 240,-860 Z'), CRIMSON, SW, path('M240,-900 C300,-950 350,-940 380,-900 C330,-940 280,-930 240,-860 Z'), '#B01E45', S('M180,-896 C250,-960 320,-960 360,-920', 4, '#FF7C98'))
    s += U(path('M-270,-792 Q-290,-866 -206,-858 Q-170,-996 0,-1006 Q170,-996 206,-858 Q290,-866 270,-792 Q0,-836 -270,-792 Z'), INK, SW,
           path('M40,-1010 L290,-1010 L290,-780 L80,-804 Z'), '#150B1F',
           S('M-272,-808 Q0,-852 272,-808', 16, CRIMSON) + S('M-262,-826 Q0,-870 262,-826', 6, GD) + S('M-190,-870 Q-150,-980 -20,-990', 6, '#4A3560', 0.9))
    s += gear(0, -916, 54, GD)
    return s


def eclipse_mark(cx, cy, r, halo=True):
    """The Eclipse Order's mark: a black sun with a crimson ring."""
    rays = ''.join(P('M%g,%g L%g,%g L%g,%g Z' % (cx + r * 1.2 * math.cos(a - 0.12), cy + r * 1.2 * math.sin(a - 0.12), cx + r * (1.75 if i % 2 == 0 else 1.5) * math.cos(a), cy + r * (1.75 if i % 2 == 0 else 1.5) * math.sin(a),
                                               cx + r * 1.2 * math.cos(a + 0.12), cy + r * 1.2 * math.sin(a + 0.12)), CRIMSON) for i, a in enumerate(math.radians(k * 30) for k in range(12)))
    return (glow(cx, cy, r * 1.9, CRIMSON, 0.7) if halo else '') + rays + F(circ(cx, cy, r), '#150B1F').replace('/>', ' stroke="%s" stroke-width="%g"/>' % (CRIMSON, r * 0.2)) +         '<path d="M%g,%g A%g,%g 0 0 1 %g,%g" fill="none" stroke="%s" stroke-width="%g" stroke-linecap="round" opacity="0.8"/>' % (cx - r * 0.55, cy - r * 0.35, r * 0.66, r * 0.66, cx - r * 0.1, cy - r * 0.65, VIOLET, r * 0.1)


def commander_vell():
    """Commander Vell of the Eclipse Order: a former monk. Tall, hooded, sharp-edged, calm."""
    V = '#6B4FA0'; V_D = '#4A3378'; K = '#150B1F'; PALE = '#EFDDE4'; PALE_D = '#C9B2C8'; SIL = '#CFC6DE'
    s = ''
    # floating star shards around him
    for x, y, k, r in ((-330, -700, 1.0, 20), (-380, -420, 0.7, -15), (370, -330, 0.8, 30), (-300, -180, 0.6, 10)):
        s += glow(x, y, 60 * k, CRIMSON, 0.5) + '<g transform="rotate(%g %g %g)">' % (r, x, y) + U(path('M%g,%g l%g,%g l%g,%g l%g,%g Z' % (x, y - 50 * k, 22 * k, 50 * k, -22 * k, 50 * k, -22 * k, -50 * k)), K, 6, None, None, P('M%g,%g l%g,%g l%g,%g Z' % (x, y - 50 * k, 22 * k, 50 * k, -22 * k, 50 * k), V)) + '</g>'
    # staff with a black star shard in a claw of silver
    gst, dst = lg(SIL, '#6B6175', 0, 0, 1, 0)
    s += dst + U(rect(278, -780, 24, 770, 8), gst, 7) + ''.join(F(rect(272, y, 36, 14, 4), '#E9B44C', 4) for y in (-560, -380, -60))
    s += glow(290, -860, 140, CRIMSON, 0.6)
    s += S('M262,-770 q-30,-50 6,-110 M318,-770 q30,-50 -6,-110', 20) + S('M262,-770 q-30,-50 6,-110 M318,-770 q30,-50 -6,-110', 9, SIL)
    s += U(path('M290,-980 L346,-850 L290,-760 L234,-850 Z'), K, SW, None, None, P('M290,-980 L346,-850 L290,-760 Z', V) + P('M290,-980 L312,-850 L290,-760 Z', '#9B7AD6') + S('M262,-880 l18,-46', 5, WHITE, 0.7))
    # cloak: long and angular, violet lining with a hem of hexagons, crimson edge
    gk, dk = lg('#33204A', INK)
    hexes = ''.join(P('M%g,%g l14,-8 l14,8 v16 l-14,8 l-14,-8 Z' % (x, -66), 'none', 4, '#8E6FCB') for x in range(-250, 250, 34))
    s += dk + U(path('M-150,-610 L-300,-560 L-262,-14 L262,-14 L300,-560 L150,-610 Z'), gk, SW, path('M40,-630 L310,-570 L270,-10 L96,-10 Z'), K,
                P('M-64,-570 L-118,-14 L118,-14 L64,-570 Z', V) + P('M8,-570 L40,-14 L118,-14 L64,-570 Z', V_D) + hexes +
                S('M-270,-96 L270,-96', 10, CRIMSON) + S('M-270,-112 L270,-112', 4, '#E9B44C') +
                S('M-64,-570 L-118,-14 M64,-570 L118,-14', 7, '#E9B44C') + S('M-200,-520 L-226,-120 M-160,-500 L-180,-120 M200,-520 L226,-120', 5, '#4A3560', 0.9) +
                ''.join(P(star4_d(x, y, 9, 0.35), '#B9A7E0') for x, y in ((-20, -250), (30, -180), (-40, -140), (10, -330), (50, -260))))
    # sash and the Eclipse mark on a chain
    s += U(path('M-70,-330 L70,-330 L80,-290 L-80,-290 Z'), CRIMSON, 6, path('M0,-330 L70,-330 L80,-290 L0,-290 Z'), '#B01E45') + S('M-90,-540 Q0,-420 90,-540', 5, SIL)
    s += eclipse_mark(0, -432, 44)
    # layered shoulder plates, sharp
    for sx in (-1, 1):
        s += U(path('M%g,-610 L%g,-520 L%g,-460 L%g,-520 Z' % (sx * 150, sx * 350, sx * 260, sx * 110)), '#3A2752', SW, path('M%g,-560 L%g,-520 L%g,-460 L%g,-520 Z' % (sx * 200, sx * 350, sx * 260, sx * 110)), '#2A1B3D',
               S('M%g,-590 L%g,-520' % (sx * 160, sx * 330), 5, '#8E6FCB'))
        s += U(path('M%g,-640 L%g,-590 L%g,-540 L%g,-570 Z' % (sx * 130, sx * 290, sx * 220, sx * 100)), '#523A80', SW, None, None, S('M%g,-626 L%g,-590' % (sx * 140, sx * 276), 5, '#B9A7E0') + S('M%g,-560 L%g,-548' % (sx * 120, sx * 214), 5, CRIMSON))
    # hand on the staff, long sleeve
    s += U(path('M210,-560 L300,-520 L320,-430 L250,-420 Z'), '#33204A', 7) + U(ell(290, -470, 34, 30), PALE, 7, ell(298, -462, 30, 24), PALE_D) + S('M268,-480 h40 M270,-466 h38', 4, PALE_D)
    # hood, pale face, silver hair, closed eyes, the crimson mark
    s += U(path('M0,-930 L196,-776 L176,-570 L0,-506 L-176,-570 L-196,-776 Z'), INK, SW, path('M0,-930 L196,-776 L176,-570 L0,-506 Z'), K,
           S('M0,-930 L-196,-776 L-176,-570', 6, '#523A80') + S('M-150,-760 L-136,-590', 5, '#3A2752') + S('M0,-918 L0,-830', 4, '#523A80'))
    gf, df = lg('#FFF4F4', PALE)
    s += df + U(path('M0,-812 Q132,-796 124,-660 Q104,-566 0,-540 Q-104,-566 -124,-660 Q-132,-796 0,-812 Z'), gf, 7,
                path('M14,-812 Q132,-796 124,-660 Q104,-566 0,-540 Q64,-640 14,-812 Z'), PALE_D)
    s += P('M-124,-690 Q-120,-800 0,-814 Q-60,-770 -76,-700 Q-90,-660 -112,-640 Z', SIL, 6) + P('M124,-690 Q120,-800 0,-814 Q60,-770 76,-700 Q90,-660 112,-640 Z', '#A99FBE', 6) +         S('M-100,-700 Q-90,-760 -40,-792 M100,-700 Q90,-760 40,-792', 4, WHITE, 0.8)
    for sx in (-1, 1):
        s += S('M%g,-668 Q%g,-646 %g,-668' % (sx * 86, sx * 56, sx * 26), 9) + S('M%g,-664 l%g,10 M%g,-656 l%g,12' % (sx * 84, sx * 10, sx * 70, sx * 6), 5)
        s += S('M%g,-712 Q%g,-722 %g,-704' % (sx * 92, sx * 60, sx * 28), 7)
        s += F(ell(sx * 56, -640, 22, 8), V, 0, 0.25)
    s += S('M0,-650 q8,24 -4,34', 4, PALE_D) + S('M-24,-590 Q0,-596 24,-590', 7) + S('M-10,-576 h20', 3, PALE_D)
    s += glow(0, -760, 40, CRIMSON, 0.8) + P('M0,-794 L16,-762 L0,-730 L-16,-762 Z', CRIMSON, 5) + P('M0,-794 L6,-762 L0,-730 Z', '#FF7C98')
    return s


def elder_haru():
    """Elder Haru: tall, thin and very old, knotted white beard, faded blue robe with clouds, prayer beads,
    a staff with a carved fruit."""
    R = '#8FB4D6'; RD = '#6C8FB8'; RL = '#B7D3EA'; BE = '#FFFDF6'; BE_D = '#D9CBE8'
    s = ''
    # staff: knotted wood, a ribbon, the carved fruit
    gw, dw = lg('#C99560', WOOD_D, 0, 0, 1, 0)
    s += dw + U(path('M-262,-10 L-238,-10 L-240,-300 Q-232,-320 -240,-340 L-238,-700 L-262,-700 L-260,-340 Q-268,-320 -260,-300 Z'), gw, 7, None, None, S('M-250,-600 v60 M-252,-200 v80', 3, WOOD_D))
    s += U(path('M-250,-690 q40,10 50,60 l-20,-6 l-6,30 q-20,-40 -34,-50 Z'), CRIMSON, 6) + emblem(-250, -770, 56, False, False, 6)
    # robe: long, layered, with cloud embroidery and a cream hem
    gr, dr = lg(RL, R)
    cloudlet = lambda x, y, k: S('M%g,%g q%g,%g %g,0 q%g,%g %g,0 q%g,%g %g,0' % (x, y, 14 * k, -24 * k, 28 * k, 14 * k, -24 * k, 28 * k, 14 * k, -24 * k, 28 * k), 5, RL, 0.9)
    s += dr + U(path('M-124,-566 Q-204,-300 -216,-16 L216,-16 Q204,-300 124,-566 Z'), gr, SW, path('M30,-590 L236,-590 L236,-6 L70,-6 Z'), RD,
                S('M0,-540 Q-30,-300 -24,-16', 6) + F(rect(-226, -76, 452, 24), CREAM) + F(rect(-226, -48, 452, 8), TERRA) +
                cloudlet(-170, -150, 1.2) + cloudlet(-140, -260, 0.9) + cloudlet(70, -200, 1.1) + cloudlet(100, -110, 0.9) + cloudlet(40, -330, 0.8) +
                S('M-100,-380 q-20,120 -30,280 M90,-380 q30,120 40,280', 5, RD) + P('M-40,-566 L0,-470 L40,-566 Z', CREAM) + S('M-40,-566 L0,-470 L40,-566', 6))
    s += U(rect(-150, -40, 130, 44, 20) + rect(20, -40, 130, 44, 20), WOOD_D, SW, None, None, S('M-130,-22 h90 M40,-22 h90', 6, '#C99560'))
    # wide sleeves
    s += U(path('M-124,-546 Q-270,-470 -300,-320 L-190,-286 Q-160,-400 -90,-430 Z') + path('M124,-546 Q240,-440 214,-290 L104,-290 Q120,-390 80,-430 Z'), R, SW,
           path('M124,-546 Q240,-440 214,-290 L160,-290 Z') + path('M-300,-320 L-190,-286 L-200,-320 Z'), RD,
           S('M-300,-322 L-190,-288', 12, CREAM) + S('M104,-292 L214,-292', 12, CREAM) + S('M-230,-430 q30,30 70,20 M150,-430 q-10,40 -40,50', 5, RD))
    s += U(circ(-250, -316, 38) + circ(162, -282, 38), SKIN, 7, circ(-240, -306, 34) + circ(172, -272, 34), SKIN_D) + S('M-270,-322 h36 M-268,-306 h32', 4, SKIN_D)
    # sash with a knot, prayer beads
    s += U(rect(-146, -400, 292, 46, 12), TERRA, 7, rect(-146, -376, 292, 22), '#B9563A') + U(circ(60, -377, 26) + path('M50,-360 l-16,70 l28,-10 l14,-60 Z'), '#E9B44C', 6)
    s += ''.join(F(circ(x, y, 11), '#7C5233', 4) + F(circ(x - 3, y - 3, 3), '#E9C9A0') for x, y in ((-96, -520), (-104, -494), (-102, -466), (-92, -440), (-74, -420), (96, -520), (104, -494), (102, -466), (92, -440), (74, -420)))
    # head: bald, big ears, wrinkles, bushy brows; then the beard
    gs, ds = lg(SKIN_L, SKIN)
    s += ds + U(circ(0, -668, 142) + ell(-142, -656, 26, 40) + ell(142, -656, 26, 40), gs, SW, circ(44, -626, 142), SKIN_D,
                S('M-60,-760 q60,-16 120,0 M-44,-736 q44,-12 88,0', 4, SKIN_D) + F(ell(-50, -770, 40, 16, -20), WHITE, 0, 0.5) + S('M-148,-664 q-8,10 0,22 M148,-664 q8,10 0,22', 4, SKIN_D))
    gb, db = lg(BE, '#EFE8F7')
    beard = path('M-124,-616 Q-140,-420 -44,-330 L-30,-290 L30,-290 L44,-330 Q140,-420 124,-616 Q60,-560 0,-584 Q-60,-560 -124,-616 Z') + ell(0, -262, 44, 36) + path('M-32,-240 Q-46,-160 0,-110 Q46,-160 32,-240 Z')
    s += db + U(beard, gb, SW, path('M24,-626 L150,-626 L64,-100 L10,-100 Z'), BE_D,
                S('M-80,-560 q-10,100 30,200 M-40,-560 q0,100 26,220 M40,-560 q10,100 -10,220 M84,-560 q4,90 -30,190', 4, BE_D) + S('M-10,-230 q0,50 10,100', 4, BE_D))
    s += U(rect(-36, -314, 72, 28, 10), TERRA, 6) + F(circ(0, -300, 8), '#E9B44C', 3)
    s += U(path('M-70,-600 Q-30,-560 0,-584 Q30,-560 70,-600 Q40,-630 0,-610 Q-40,-630 -70,-600 Z'), BE, 6)
    for sx in (-1, 1):
        s += U(path('M%g,-706 Q%g,-756 %g,-700 Q%g,-680 %g,-676 Z' % (sx * 18, sx * 80, sx * 140, sx * 84, sx * 18)), BE, 7, None, None, S('M%g,-700 q%g,-20 %g,-6' % (sx * 40, sx * 30, sx * 70), 3, BE_D))
        s += S('M%g,-652 Q%g,-670 %g,-652' % (sx * 94, sx * 68, sx * 42), 8) + S('M%g,-640 l%g,10 M%g,-634 l%g,12' % (sx * 104, sx * 16, sx * 100, sx * 10), 3, SKIN_D)
    s += S('M0,-650 q14,26 -2,36', 5, SKIN_D) + blush(-98, -616, 22) + blush(98, -616, 22)
    return s


CAST = [('Skysailor', skysailor), ('Kitsu', kitsu), ('CaptainRust', captain_rust), ('CommanderVell', commander_vell), ('ElderHaru', elder_haru)]
