# Builds every texture of the Skyfruit Saga decor kit: writes SVGs to a build folder and renders them to
# PNG in Art/Decor/Textures. Needs Python 3 and Node with Playwright:   python build_decor.py
import os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from art import *
from chars import *
import math

OUT = {}


def save(name, w, h, body, vw=None, vh=None):
    # Textures are powers of two; a picture drawn on another shape (vw x vh) is stretched to fit and the mesh
    # it is shown on restores the proportions.
    OUT[name] = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" preserveAspectRatio="none">%s</svg>' % (w, h, vw or w, vh or h, body)


def at(x, y, k, body):
    return '<g transform="translate(%g %g) scale(%g)">%s</g>' % (x, y, k, body)


def sticker(body, r=16):
    """A cream die-cut border around a drawing, like a sticker or a painted wooden cut-out."""
    f = uid('s')
    return ('<filter id="%s" x="-10%%" y="-10%%" width="120%%" height="120%%"><feComponentTransfer in="SourceAlpha" result="a"><feFuncA type="linear" slope="6" intercept="-4.5"/></feComponentTransfer>'
            '<feMorphology in="a" operator="dilate" radius="%g" result="d"/><feMorphology in="a" operator="dilate" radius="%g" result="e"/><feFlood flood-color="%s"/><feComposite in2="e" operator="in" result="o"/>'
            '<feFlood flood-color="%s"/><feComposite in2="d" operator="in" result="c"/><feMerge><feMergeNode in="o"/><feMergeNode in="c"/><feMergeNode in="SourceGraphic"/></feMerge></filter>'
            '<g filter="url(#%s)">%s</g>') % (f, r, r + 7, PLUM, CREAM, f, body)


def text(t, x, y, size, fill=PLUM, weight=800, anchor='middle', spacing=0):
    return '<text x="%g" y="%g" font-family="\'Baloo 2\'" font-weight="%d" font-size="%g" fill="%s" text-anchor="%s" letter-spacing="%g">%s</text>' % (x, y, weight, size, fill, anchor, spacing, t)


def sky(w, h, clouds=True):
    g = uid('k')
    s = '<linearGradient id="%s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient><rect width="%d" height="%d" fill="url(#%s)"/>' % (g, SKY, PEACH, w, h, g)
    return s


def island(cx, cy, w):
    """A small floating island: flat grassy top, an upside-down root cone of stone."""
    k = w / 400.0
    cone = path('M%g,%g L%g,%g L%g,%g L%g,%g L%g,%g Z' % (cx - 190 * k, cy, cx + 190 * k, cy, cx + 90 * k, cy + 150 * k, cx + 10 * k, cy + 260 * k, cx - 80 * k, cy + 130 * k))
    s = U(cone, SLATE, 6, path('M%g,%g L%g,%g L%g,%g L%g,%g Z' % (cx + 30 * k, cy, cx + 200 * k, cy, cx + 90 * k, cy + 150 * k, cx + 10 * k, cy + 260 * k)), '#6B6175')
    s += U(rect(cx - 210 * k, cy - 40 * k, 420 * k, 70 * k, 35 * k), MEADOW, 6, rect(cx - 210 * k, cy, 420 * k, 40 * k), '#58B45A')
    return s


def grain(x, y, w, h, op=0.22, freq='0.9', col=PLUM, seed=3):
    """Speckle (paper, cloth) or, with a stretched frequency like '0.012 0.5', streaks (wood grain)."""
    f = uid('n')
    r, g, b = [int(col[i:i + 2], 16) / 255.0 for i in (1, 3, 5)]
    return ('<filter id="%s" x="0" y="0" width="100%%" height="100%%"><feTurbulence type="fractalNoise" baseFrequency="%s" numOctaves="3" seed="%d"/>'
            '<feColorMatrix values="0 0 0 0 %g  0 0 0 0 %g  0 0 0 0 %g  1.6 0 0 0 -0.55"/><feComposite in2="SourceGraphic" operator="in"/></filter>'
            '<rect x="%g" y="%g" width="%g" height="%g" filter="url(#%s)" opacity="%g"/>') % (f, freq, seed, r, g, b, x, y, w, h, f, op)


def rays(cx, cy, r, n=16, col=WHITE, op=0.35, rot=0):
    s = ''
    for i in range(n):
        a0 = math.radians(rot + i * 360.0 / n); a1 = a0 + math.radians(180.0 / n)
        s += '<path d="M%g,%g L%g,%g L%g,%g Z"/>' % (cx, cy, cx + r * math.cos(a0), cy + r * math.sin(a0), cx + r * math.cos(a1), cy + r * math.sin(a1))
    return '<g fill="%s" opacity="%g">%s</g>' % (col, op, s)


def star_field(x0, y0, w, h, step, col, op=0.5, r=9):
    s = ''
    j = 0
    y = y0
    while y < y0 + h:
        x = x0 + (step / 2 if j % 2 else 0)
        while x < x0 + w:
            s += '<path d="%s"/>' % star4_d(x, y, r, 0.34)
            x += step
        y += step * 0.8; j += 1
    return '<g fill="%s" opacity="%g">%s</g>' % (col, op, s)


def scallops(x0, y0, w, h, r, col, op=0.5):
    """Rows of overlapping arcs, like waves or cloud tops: a cloth pattern."""
    s = ''
    j = 0
    y = y0
    while y < y0 + h + r:
        x = x0 - r + (r if j % 2 else 0)
        while x < x0 + w + r:
            s += '<path d="M%g,%g a%g,%g 0 0 1 %g,0 M%g,%g a%g,%g 0 0 1 %g,0"/>' % (x, y, r, r, 2 * r, x + r * 0.35, y, r * 0.65, r * 0.65, r * 1.3)
            x += 2 * r
        y += r * 0.75; j += 1
    return '<g fill="none" stroke="%s" stroke-width="4" opacity="%g">%s</g>' % (col, op, s)


def folds(x0, y0, w, h, n=5, op=0.16):
    """Soft vertical light and dark bands: hanging cloth."""
    s = ''
    for i in range(n):
        x = x0 + w * (i + 0.5) / n
        g = uid('d')
        s += ('<linearGradient id="%s" x1="0" x2="1"><stop offset="0" stop-color="#FFFFFF" stop-opacity="%g"/><stop offset="0.5" stop-color="#FFFFFF" stop-opacity="0"/>'
              '<stop offset="0.5" stop-color="%s" stop-opacity="0"/><stop offset="1" stop-color="%s" stop-opacity="%g"/></linearGradient>'
              '<rect x="%g" y="%g" width="%g" height="%g" fill="url(#%s)"/>') % (g, op, PLUM, PLUM, op * 1.3, x - w / n / 2, y0, w / n, h, g)
    return s


def wood(x, y, w, h, planks=3, seed=4):
    s = grain(x, y, w, h, 0.35, '0.006 0.35', '#5A3A22', seed)
    for i in range(1, planks):
        s += line(x, y + h * i / planks, x + w, y + h * i / planks, 5, WOOD_D)
    for i in range(planks):
        yy = y + h * (i + 0.5) / planks
        xx = x + w * (0.2 + 0.6 * ((i * 37 + seed * 13) % 10) / 10.0)
        s += '<ellipse cx="%g" cy="%g" rx="22" ry="9" fill="none" stroke="%s" stroke-width="4" opacity="0.7"/><ellipse cx="%g" cy="%g" rx="9" ry="4" fill="%s" opacity="0.7"/>' % (xx, yy, WOOD_D, xx, yy, WOOD_D)
    return s


def charm():
    """Kitsu's paper charm, drawn around (128, 256) in a 256 x 512 box."""
    s = S('M128,10 V70', 8, TERRA) + U(rect(34, 60, 188, 430, 18), '#FFF1D6', 8, rect(34, 420, 188, 70), '#F3DFB8',
          '<rect x="50" y="76" width="156" height="398" rx="10" fill="none" stroke="%s" stroke-width="6"/>' % TERRA + rays(128, 250, 260, 14, GOLD, 0.3) + grain(0, 0, 256, 512, 0.18, '0.9'))
    s += at(128, 330, 0.2, kitsu()) + spark(128, 412, 30, GOLD, 5) + F(circ(128, 84, 10), PLUM) + S('M70,120 h116 M70,132 h116', 4, TERRA)
    return s



# ------------------------------------------------------------------ logo, emblem, character cut-outs
save('T_Decor_Logo', 1024, 1024, logo(512, 520))
save('T_Decor_Emblem', 512, 512, emblem(256, 262, 132))
for name, fn in CAST:
    save('T_Decor_Char_' + name, 1024, 1024, sticker(at(512, 985, 0.9, fn(False) if name == 'Kitsu' else fn())))
save('T_Decor_EclipseMark', 512, 512, eclipse_mark(256, 256, 140, False))


# ------------------------------------------------------------------ hanging banners (512 x 1024, cut-out)
def banner(name, cloth, cloth_d, trim, pattern, art, angular=False):
    tip = 'L472,860 L256,970 L40,860' if not angular else 'L472,970 L256,840 L40,970'
    shape = path('M40,70 L472,70 %s Z' % tip)
    edge = lambda d, w, c: '<path d="M%g,%g L%g,%g L%g,%s L%g,%s Z" fill="none" stroke="%s" stroke-width="%g" stroke-linejoin="round"/>' % (
        40 + d, 70 + d, 472 - d, 70 + d, 472 - d, ('%g L256,%g' % (860 - d * 0.5, 970 - d * 1.15)) if not angular else ('%g L256,%g' % (970 - d * 2.0, 840 - d * 1.1)), 40 + d, (860 - d * 0.5) if not angular else (970 - d * 2.0), c, w)
    g, d = lg(cloth, cloth_d)
    s = d + U(shape, g, SW, None, None, pattern + edge(26, 16, trim) + edge(44, 4, trim) + art + folds(40, 70, 432, 920) + grain(0, 0, 512, 1024, 0.16, '1.2'))
    # tassels on the points
    for x, y in ((256, 978 if not angular else 0), (52, 990 if angular else 0), (460, 990 if angular else 0)):
        if y:
            s += line(x, y - 14, x, y + 6, 8) + U(path('M%g,%g l-12,34 h24 Z' % (x, y)), trim, 5) + U(circ(x, y, 9), '#E9B44C', 4)
    # rod with rope ties and finials
    gw, dw = lg('#D8A56E', WOOD_D)
    s += dw + U(rect(14, 36, 484, 44, 22), gw, SW) + ''.join(S('M%g,34 q-12,24 0,48' % x, 12) + S('M%g,34 q-12,24 0,48' % x, 6, CREAM) for x in (110, 256, 402))
    gg, dg = lg('#FFE9A0', '#D9952C')
    s += dg + U(circ(22, 58, 32) + circ(490, 58, 32), gg, 7) + F(circ(14, 48, 8), WHITE, 0, 0.8) + F(circ(482, 48, 8), WHITE, 0, 0.8)
    save(name, 512, 1024, s)


banner('T_Decor_Banner_Logo', CREAM, '#F3DFC6', TERRA, rays(256, 400, 700, 18, GOLD, 0.28) + scallops(40, 700, 432, 280, 44, TERRA, 0.3),
       at(256, 450, 0.44, logo(0, 0)) + spark(256, 790, 46, GOLD, 7) + spark(170, 760, 20, TERRA, 4) + spark(342, 760, 20, TERRA, 4))
banner('T_Decor_Banner_Sky', '#8FD6FF', '#4FA9EA', WHITE, rays(256, 320, 700, 16, WHITE, 0.22) + scallops(40, 560, 432, 420, 48, WHITE, 0.3),
       at(256, 320, 1, emblem(0, 0, 110)) + word('CLOUD', 256, 630, 100, WHITE, sw=16, depth=7) + word('HAVEN', 256, 735, 100, GOLD, sw=16, depth=7) + spark(256, 835, 36, WHITE, 6))
banner('T_Decor_Banner_Kitsu', '#58BFE4', '#2B86B4', GOLD, star_field(60, 110, 400, 860, 74, WHITE, 0.35, 10),
       at(256, 680, 0.5, kitsu()) + word('KITSU', 256, 800, 78, WHITE, sw=13, depth=6))
banner('T_Decor_Banner_Skysailor', '#95E07F', '#4FAE5C', CREAM, rays(256, 420, 700, 16, WHITE, 0.2) + scallops(40, 660, 432, 320, 44, CREAM, 0.3),
       at(236, 730, 0.56, skysailor()) + word('SKYSAILOR', 256, 815, 56, WHITE, sw=11, depth=5, length=340))
banner('T_Decor_Banner_Eclipse', '#33204A', '#150B1F', CRIMSON,
       ''.join('<path d="M%g,%g l22,-13 l22,13 v26 l-22,13 l-22,-13 Z" fill="none" stroke="#523A80" stroke-width="4" opacity="0.7"/>' % (40 + i * 44 + (22 if j % 2 else 0), 100 + j * 39) for j in range(24) for i in range(11)),
       eclipse_mark(256, 350, 100) + word('ECLIPSE', 256, 630, 74, CRIMSON, stroke='#150B1F', sw=12, depth=5) + word('ORDER', 256, 720, 74, '#E6D3D8', stroke='#150B1F', sw=12, depth=5), True)
banner('T_Decor_Banner_Rust', '#C96436', '#8E3D24', '#E9B44C',
       ''.join(at(80 + i * 120 + (60 if j % 2 else 0), 150 + j * 110, 0.5, '<g opacity="0.25">' + gear(0, 0, 50, '#5A2616') + '</g>') for j in range(8) for i in range(4)),
       at(256, 700, 0.42, captain_rust()) + word('RUST CREW', 256, 800, 56, '#E9B44C', sw=11, depth=5), True)


# ------------------------------------------------------------------ posters (724 x 1024 drawn, stored square)
def poster(name, paper, art, border=PLUM, tape='#FFE9A0'):
    # the sheet has slightly wavy, worn edges; creases, grain, a second inner rule, tape on the corners
    edge = 'M22,26 L200,18 L420,24 L702,20 L708,260 L700,520 L706,800 L700,1004 L480,998 L240,1006 L24,1000 L18,720 L26,480 L18,240 Z'
    s = U(path(edge), paper, 7, None, None,
          art + '<rect x="46" y="46" width="632" height="932" rx="6" fill="none" stroke="%s" stroke-width="8"/>' % border +
          '<rect x="60" y="60" width="604" height="904" rx="4" fill="none" stroke="%s" stroke-width="3"/>' % border +
          S('M22,512 L702,508', 3, WHITE, 0.5) + S('M22,516 L702,512', 3, PLUM, 0.12) + S('M360,20 L364,1004', 3, WHITE, 0.4) + S('M364,20 L368,1004', 3, PLUM, 0.1) +
          F(ell(600, 930, 90, 50, -20), '#8A5A2B', 0, 0.12) + F(ell(110, 120, 70, 40, 30), '#8A5A2B', 0, 0.1) + grain(0, 0, 724, 1024, 0.2, '0.8') +
          P('M702,1004 L640,1004 L704,930 Z', PLUM, 0, PLUM, 0.18))
    s += P('M704,930 L640,1004 L650,940 Z', '#FFFFFF', 5, PLUM, 0.95)
    for x, y, r in ((40, 30, -35), (684, 30, 35)):
        s += '<g transform="rotate(%g %g %g)">' % (r, x, y) + F(rect(x - 60, y - 20, 120, 40, 4), tape, 4, 0.9) + '</g>'
    save(name, 1024, 1024, s, 724, 1024)


poster('T_Decor_Poster_Wanted', '#F3DFB8',
       word('WANTED', 362, 190, 150, CRIMSON, sw=20, depth=9) +
       '<rect x="92" y="236" width="540" height="500" rx="16" fill="#D9B978" stroke="%s" stroke-width="12"/>' % PLUM +
       '<clipPath id="wf"><rect x="98" y="242" width="528" height="488" rx="12"/></clipPath><g clip-path="url(#wf)">' + rays(362, 480, 520, 20, '#F3DFB8', 0.5) + at(362, 760, 0.52, captain_rust()) + '</g>' +
       word('CAPTAIN RUST', 362, 836, 74, WHITE, sw=13, depth=6, length=540) +
       text('SKY PIRATE · FRUIT THIEF', 362, 892, 38) + text('REWARD: 500 STAR ESSENCE', 362, 944, 36, '#9A3B28') + spark(100, 930, 18, GOLD, 4) + spark(624, 930, 18, GOLD, 4))
poster('T_Decor_Poster_Welcome', SKY,
       sky(724, 1024) + rays(362, 300, 900, 20, WHITE, 0.25) + cloud(120, 760, 360) + cloud(610, 700, 300) + island(600, 560, 200) + island(110, 600, 150) +
       at(362, 320, 0.6, logo(0, 0)) + at(290, 965, 0.5, skysailor()) + at(550, 960, 0.3, kitsu()) +
       cloud(120, 975, 380) + cloud(420, 990, 420) + cloud(660, 975, 340) +
       word('WELCOME TO CLOUDHAVEN', 362, 630, 48, WHITE, sw=10, depth=5, length=590), PLUM)
poster('T_Decor_Poster_Charms', '#FFF1D6',
       rays(362, 560, 700, 18, GOLD, 0.3) + star_field(80, 250, 580, 560, 96, TERRA, 0.25, 9) +
       word('FOX CHARMS', 362, 170, 92, GOLD, sw=16, depth=7, length=570) + text('Seven are hidden in town.', 362, 232, 42) +
       at(362, 800, 0.6, kitsu()) + at(96, 330, 0.5, charm()) + at(540, 330, 0.5, charm()) +
       text('Bring them to the Fox Gate', 362, 880, 42) + text('and Kitsu glows again!', 362, 930, 42, '#2F93BD'), TERRA)
poster('T_Decor_Poster_Eclipse', INK,
       rays(362, 430, 900, 24, CRIMSON, 0.12) + at(362, 800, 0.66, commander_vell()) +
       word('BY ORDER OF', 362, 128, 50, '#E6D3D8', stroke='#150B1F', sw=9, depth=4) + word('THE ECLIPSE', 362, 218, 90, CRIMSON, stroke='#150B1F', sw=14, depth=6, length=570) +
       '<rect x="0" y="820" width="724" height="204" fill="#150B1F"/>' + S('M40,824 H684', 6, CRIMSON) + text('ALL SKYFRUIT BELONGS', 362, 892, 44, '#E6D3D8') + text('TO THE ORDER', 362, 944, 44, CRIMSON), CRIMSON, '#B9A7E0')
poster('T_Decor_Poster_Tree', '#E9F6DC',
       rays(520, 610, 700, 18, GOLD, 0.3) + scallops(40, 780, 644, 220, 50, MEADOW, 0.35) +
       word('OUR TREE', 362, 170, 106, MEADOW, sw=17, depth=8) + word('OUR TOWN', 362, 286, 106, WHITE, sw=17, depth=8) +
       at(240, 900, 0.62, elder_haru()) + at(530, 620, 1, emblem(0, 0, 100)) + text('Harvest Festival', 520, 838, 44) + text('Market Square', 520, 886, 40, '#2F93BD'), '#3F8F4E')
poster('T_Decor_Poster_Dojo', '#FFE9D2',
       rays(362, 560, 700, 16, TERRA, 0.16) +
       word('LEARN THE', 362, 150, 66, WHITE, sw=12, depth=5) + word('SKYBLADE', 362, 268, 116, TERRA, sw=18, depth=8, length=580) +
       '<g transform="rotate(35 362 570)">' + glow(362, 500, 220, SKY, 0.6) +
       U(path('M342,700 L342,380 Q342,330 362,300 Q382,330 382,380 L382,700 Z'), '#EAF3FB', SW, rect(362, 300, 20, 400), '#B8C7DC', S('M352,400 v260', 5, WHITE) + S('M362,330 v360', 3, '#8FA3C0')) +
       U(rect(288, 690, 148, 34, 14), '#E9B44C', SW, rect(288, 708, 148, 16), '#C98F2E') + U(rect(340, 720, 44, 110, 12), '#5A5C96', SW, None, None, S('M340,746 l44,16 M340,772 l44,16 M340,798 l44,16', 5, '#E9B44C')) +
       U(circ(362, 842, 22), '#E9B44C', 7) + '</g>' +
       S('M150,640 q120,-220 380,-250', 10, SKY, 0.8) + S('M190,700 q110,-180 330,-220', 6, WHITE, 0.9) +
       spark(180, 430, 40, GOLD, 7) + spark(560, 720, 34, WHITE, 6) + spark(580, 420, 24, GOLD, 5) +
       text('Master Kaze · Dojo Hill', 362, 890, 46) + text('First lesson free. Bring snacks.', 362, 940, 36, '#9A3B28'), '#B9563A')

# ------------------------------------------------------------------ shop signs (1024 x 512, cut-out wooden boards)
def icon_cup(x, y):
    return U(path('M%g,%g L%g,%g Q%g,%g %g,%g Q%g,%g %g,%g Z' % (x - 64, y - 40, x + 64, y - 40, x + 60, y + 70, x, y + 70, x - 60, y + 70, x - 64, y - 40)), CREAM, 7, rect(x + 10, y - 40, 60, 120), '#D9CBE8',
             S('M%g,%g h128' % (x - 64, y - 14), 8, LAGOON) + F(ell(x, y - 40, 56, 12), '#8FBF6A')) + \
        S('M%g,%g q-18,-26 0,-48 q18,-22 0,-48 M%g,%g q-14,-20 0,-38' % (x - 14, y - 60, x + 22, y - 66), 9, WHITE) + \
        S('M%g,%g q54,0 54,36 q0,32 -54,32' % (x + 58, y - 20), 12) + U(ell(x, y + 86, 84, 14), '#C99560', 6)


def icon_ship(x, y):
    g, d = lg('#F08E63', '#C95C3A')
    return d + U(ell(x, y - 44, 92, 58), g, 7, ell(x + 34, y - 22, 92, 58), '#B9563A', S('M%g,%g q0,-90 0,-110 M%g,%g q-30,-60 0,-104 M%g,%g q30,-60 0,-104' % (x, y + 10, x - 44, y + 4, x + 44, y + 4), 4, '#8E3D24') + F(ell(x - 34, y - 70, 26, 12, -30), WHITE, 0, 0.6)) + \
        S('M%g,%g l12,36 M%g,%g l-12,36' % (x - 44, y + 8, x + 44, y + 8), 6) + \
        U(path('M%g,%g h124 l-20,46 h-84 Z' % (x - 62, y + 42)), WOOD, 7, None, None, S('M%g,%g h100' % (x - 50, y + 62), 4, WOOD_D)) + \
        U(path('M%g,%g l34,-14 v28 Z' % (x + 94, y - 44)), LAGOON, 5)


def icon_scroll(x, y):
    return U(rect(x - 70, y - 80, 140, 160, 12), '#F3DFB8', 7, None, None, S('M%g,%g h90 M%g,%g h90 M%g,%g h60' % (x - 45, y + 36, x - 45, y + 52, x - 45, y - 52), 4, '#B79A66')) + \
        U(rect(x - 86, y - 98, 172, 34, 17) + rect(x - 86, y + 64, 172, 34, 17), WOOD, 7) + P(star4_d(x, y - 10, 38, 0.34), CRIMSON, 5)


def icon_blade(x, y):
    return '<g transform="rotate(40 %g %g)">' % (x, y) + U(path('M%g,%g v-130 q0,-20 14,-34 q14,14 14,34 v130 Z' % (x - 14, y + 40)), '#EAF3FB', 7, rect(x, y - 130, 14, 170), '#B8C7DC') + \
        U(rect(x - 46, y + 34, 92, 22, 10), '#E9B44C', 7) + U(rect(x - 14, y + 52, 28, 60, 10), '#5A5C96', 7, None, None, S('M%g,%g l28,10 M%g,%g l28,10' % (x - 14, y + 66, x - 14, y + 84), 4, '#E9B44C')) + '</g>' + spark(x + 70, y - 70, 20, WHITE, 4)


def icon_star(x, y):
    return glow(x, y, 120, WHITE, 0.8) + P(star4_d(x, y, 100, 0.32), WHITE, 8) + P(star4_d(x, y, 50, 0.34), GOLD) + spark(x + 80, y - 76, 18, GOLD, 4) + spark(x - 78, y + 74, 14, WHITE, 4)


def sign(name, lines, icon, col=WHITE):
    # iron chains, a framed board of three planks with grain and knots, iron corner brackets, a carved panel
    s = ''
    for x in (250, 774):
        s += ''.join(U(ell(x, 14 + i * 26, 10, 16), '#9C92A6', 5) for i in range(3)) + ''.join(F(ell(x, 14 + i * 26, 4, 9), PLUM) for i in range(3))
    g, d = lg('#C99560', WOOD)
    s += d + U(rect(30, 80, 964, 400, 46), g, 11, rect(30, 404, 964, 76), WOOD_D,
               wood(30, 80, 964, 400, 3) +
               '<rect x="58" y="108" width="908" height="344" rx="28" fill="%s" opacity="0.28"/>' % WOOD_D +
               '<rect x="58" y="108" width="908" height="344" rx="28" fill="none" stroke="%s" stroke-width="10"/>' % '#E9B44C' +
               '<rect x="72" y="122" width="880" height="316" rx="20" fill="none" stroke="%s" stroke-width="3"/>' % '#FFE9A0')
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        cx, cy = 512 - sx * 482, 280 - sy * 200
        s += U(path('M%g,%g h%g v%g h%g v%g h%g Z' % (cx, cy, sx * 90, sy * 26, -sx * 64, sy * 64, -sx * 26)), '#6B6175', 6) + F(circ(cx + sx * 14, cy + sy * 14, 6), '#CFC6DE') + F(circ(cx + sx * 70, cy + sy * 13, 5), '#CFC6DE') + F(circ(cx + sx * 13, cy + sy * 70, 5), '#CFC6DE')
    s += F(circ(190, 280, 118), WOOD_D, 0, 0.45) + S('M72,280 a118,118 0 0 1 236,0 a118,118 0 0 1 -236,0', 6, '#E9B44C') + icon(190, 280)
    if len(lines) == 1:
        s += word(lines[0], 630, 325, 130, col, sw=18, depth=8, length=min(600, 95 * len(lines[0])))
    else:
        s += word(lines[0], 630, 255, 104, col, sw=16, depth=7, length=min(600, 78 * len(lines[0])))
        s += word(lines[1], 630, 395, 104, GOLD, sw=16, depth=7, length=min(600, 78 * len(lines[1])))
    s += spark(940, 150, 16, GOLD, 4)
    save(name, 1024, 512, s)


sign('T_Decor_Sign_FruitMarket', ['FRUIT', 'MARKET'], lambda x, y: emblem(x, y + 20, 84, False, False))
sign('T_Decor_Sign_Dojo', ['DOJO'], icon_blade)
sign('T_Decor_Sign_StarShrine', ['STAR', 'SHRINE'], icon_star)
sign('T_Decor_Sign_TeaHouse', ['TEA', 'HOUSE'], icon_cup)
sign('T_Decor_Sign_SkyHarbour', ['SKY', 'HARBOUR'], icon_ship)
sign('T_Decor_Sign_BountyBoard', ['BOUNTY', 'BOARD'], icon_scroll)

# ------------------------------------------------------------------ festival bunting (2048 x 256, cut-out, tiles sideways)
s = S('M0,40 Q512,110 1024,40 T2048,40', 12) + S('M0,40 Q512,110 1024,40 T2048,40', 5, '#C99560')
cols = [(TERRA, '#B9563A'), (CREAM, '#E3D3C6'), (LAGOON, '#2A87B5'), (GOLD, '#E0B030'), (MEADOW, '#4FAE5C'), (CREAM, '#E3D3C6'), (VIOLET, '#7448CF'), (GOLD, '#E0B030')]
for i in range(16):
    x = 64 + i * 128
    t = (x % 1024) / 1024.0
    y = 40 + 4 * 35 * t * (1 - t)
    c, cd = cols[i % 8]
    tri = 'M%g,%g L%g,%g L%g,%g Z' % (x - 54, y - 6, x + 54, y - 6, x, y + 160)
    deco = P(star4_d(x, y + 50, 26, 0.34), WHITE, 4) if i % 2 == 0 else at(x, y + 52, 1, emblem(0, 0, 24, False, False, 3))
    s += U(path(tri), c, 7, path('M%g,%g L%g,%g L%g,%g Z' % (x + 8, y - 6, x + 54, y - 6, x, y + 160)), cd,
           S('M%g,%g L%g,%g L%g,%g' % (x - 40, y + 6, x, y + 132, x + 40, y + 6), 3, WHITE, 0.7) + deco + grain(x - 60, y - 10, 120, 180, 0.15, '1.2'))
    s += F(circ(x - 54, y - 6, 6), PLUM) + F(circ(x + 54, y - 6, 6), PLUM)
save('T_Decor_Bunting', 2048, 256, s)

# ------------------------------------------------------------------ crate side (512 x 512) and plain planks (512 x 512, tiles)
g, d = lg('#C99560', WOOD)
s = d + '<rect width="512" height="512" fill="%s"/>' % g + wood(0, 0, 512, 512, 4, 7)
s += '<rect x="20" y="20" width="472" height="472" fill="none" stroke="%s" stroke-width="44"/>' % '#D8A56E' + grain(0, 0, 512, 512, 0.2, '0.006 0.4', '#5A3A22', 9)
s += S('M44,44 L468,468', 44, '#D8A56E', 0.0)
s += '<rect x="42" y="42" width="428" height="428" fill="none" stroke="%s" stroke-width="7"/>' % PLUM + '<rect x="4" y="4" width="504" height="504" fill="none" stroke="%s" stroke-width="10"/>' % PLUM
for sx, sy in ((0, 0), (1, 0), (0, 1), (1, 1)):
    cx, cy = sx * 512, sy * 512
    dx, dy = (1 if sx == 0 else -1), (1 if sy == 0 else -1)
    s += P('M%g,%g h%g l%g,%g Z' % (cx, cy, dx * 96, -dx * 96, dy * 96), '#6B6175', 6) + F(circ(cx + dx * 24, cy + dy * 24, 8), '#CFC6DE', 3) + F(circ(cx + dx * 56, cy + dy * 16, 5), '#CFC6DE') + F(circ(cx + dx * 16, cy + dy * 56, 5), '#CFC6DE')
s += F(circ(256, 226, 124), WOOD_D, 0, 0.35) + emblem(256, 236, 92, False, False) + word('SKYFRUIT', 256, 430, 62, WHITE, sw=11, depth=5, length=310)
s += '<g transform="rotate(-12 400 120)">' + '<rect x="340" y="98" width="130" height="40" rx="6" fill="none" stroke="%s" stroke-width="5" opacity="0.8"/>' % CRIMSON + text('CLOUDHAVEN', 405, 126, 20, CRIMSON) + '</g>'
save('T_Decor_Crate', 512, 512, s)

g, d = lg('#C99560', WOOD)
s = d + '<rect width="512" height="512" fill="%s"/>' % g + wood(0, 0, 512, 512, 4, 11) + ''.join(F(circ(x, y, 6), '#6B6175', 3) for x in (20, 492) for y in (64, 192, 320, 448))
save('T_Decor_Wood', 512, 512, s)

# ------------------------------------------------------------------ market awning (1024 x 512): stripes, a scalloped edge, the emblem
s = ''
for i in range(8):
    c = (TERRA, '#B9563A') if i % 2 == 0 else (CREAM, '#E3D3C6')
    s += '<rect x="%d" y="0" width="128" height="512" fill="%s"/><rect x="%d" y="0" width="30" height="512" fill="%s"/>' % (i * 128, c[0], i * 128 + 98, c[1])
    s += '<path d="M%d,0 v36 a64,64 0 0 0 128,0 v-36 Z" fill="%s" stroke="%s" stroke-width="7"/>' % (i * 128, c[1], PLUM)
s += folds(0, 0, 1024, 512, 8, 0.1) + grain(0, 0, 1024, 512, 0.15, '1.1') + S('M0,110 H1024', 6, PLUM, 0.5)
s += F(circ(512, 300, 120), CREAM, 8) + emblem(512, 310, 78, False, False)
save('T_Decor_Awning', 1024, 512, s)

# ------------------------------------------------------------------ paper lantern wrap (1024 x 512, wraps around) and the fruit skin (512 x 256)
g, d = lg('#FFF6D8', '#FFC873')
s = d + '<rect width="1024" height="512" fill="%s"/>' % g + ''.join(S('M0,%d H1024' % y, 5, '#D9952C', 0.55) for y in range(70, 470, 44))
s += '<rect width="1024" height="54" fill="%s"/><rect y="458" width="1024" height="54" fill="%s"/>' % (INK, INK) + S('M0,54 H1024 M0,458 H1024', 8, '#E9B44C')
for i in range(2):
    s += emblem(256 + i * 512, 262, 104, False, False) + spark(i * 512, 256, 44, TERRA, 6) + spark(i * 512 + 512, 256, 44, TERRA, 6)
s += grain(0, 0, 1024, 512, 0.12, '1.0', '#B5522D')
save('T_Decor_Lantern', 1024, 512, s)

g, d = lg(GOLD, '#F0782E')
s = d + '<rect width="512" height="256" fill="%s"/>' % g + ''.join(glow(128 + i * 256, 132, 110, WHITE, 0.95) + P(star4_d(128 + i * 256, 132, 70, 0.3), WHITE, 6) for i in range(2)) + \
    '<rect width="512" height="26" fill="#4FAE5C"/>' + grain(0, 0, 512, 256, 0.1, '1.0', '#B5522D')
save('T_Decor_Fruit', 512, 256, s)

# ------------------------------------------------------------------ plaza medallion (1024 x 1024, cut-out, lies on the ground)
g, d = lg('#E3DAF4', '#B9A7E0')
s = d + U(circ(512, 512, 490), g, 12) + F(circ(512, 512, 440), CREAM, 10)
s += '<clipPath id="md"><circle cx="512" cy="512" r="436"/></clipPath><g clip-path="url(#md)">' + scallops(60, 60, 904, 904, 46, LAGOON, 0.22) + '</g>'
s += P(star4_d(512, 512, 430, 0.22, 45), PEACH, 10) + P(star4_d(512, 512, 440, 0.26), GOLD, 10)
for k in range(4):
    a = math.radians(k * 90 - 90)
    s += P('M512,512 L%g,%g L%g,%g Z' % (512 + 440 * math.cos(a), 512 + 440 * math.sin(a), 512 + 114 * math.cos(a + 0.785), 512 + 114 * math.sin(a + 0.785)), '#E0B030')
s += F(circ(512, 512, 206), PLUM) + F(circ(512, 512, 196), SKY) + '<clipPath id="mc"><circle cx="512" cy="512" r="196"/></clipPath><g clip-path="url(#mc)">' + rays(512, 512, 220, 16, WHITE, 0.3) + '</g>' + emblem(512, 500, 106, True, False)
for i in range(24):
    a = math.radians(i * 15)
    s += (P(star4_d(512 + 465 * math.cos(a), 512 + 465 * math.sin(a), 16, 0.34), GOLD, 3) if i % 2 == 0 else F(circ(512 + 465 * math.cos(a), 512 + 465 * math.sin(a), 8), PLUM))
for k, tname in enumerate('NESW'):
    a = math.radians(k * 90 - 90)
    s += word(tname, 512 + 330 * math.cos(a), 512 + 330 * math.sin(a) + 22, 60, WHITE, sw=10, depth=4)
s += '<g clip-path="url(#md)">' + grain(0, 0, 1024, 1024, 0.16, '0.7') + '</g>'
save('T_Decor_Medallion', 1024, 1024, s)

# ------------------------------------------------------------------ Kitsu paper charm (256 x 512, cut-out)
save('T_Decor_KitsuCharm', 256, 512, charm())


# ------------------------------------------------------------------ the big harbour mural (2048 x 1024)
def airship(x, y, k):
    g, d = lg('#F08E63', '#C95C3A')
    return at(x, y, k, d + U(ell(0, -60, 130, 70), g, 7, ell(40, -30, 130, 70), '#B9563A', S('M-60,-126 q-40,66 0,132 M60,-126 q40,66 0,132 M0,-130 V10', 4, '#8E3D24')) +
              S('M-70,0 l16,50 M70,0 l-16,50', 5) + U(path('M-80,46 h160 l-26,52 h-108 Z'), WOOD, 7, None, None, S('M-66,70 h132', 4, WOOD_D)) +
              U(path('M130,-60 l50,-22 v44 Z'), LAGOON, 5) + U(path('M-10,-130 v-50 l44,16 l-44,16'), CRIMSON, 5))


def waterfall(x, y, h, w=26):
    return F(rect(x - w / 2, y, w, h, 8), '#BFE9FF', 5) + S('M%g,%g v%g M%g,%g v%g' % (x - 5, y + 10, h - 30, x + 6, y + 30, h - 60), 3, WHITE) + cloud(x, y + h, 110, sw=5)


s = sky(2048, 1024) + rays(1024, 330, 1500, 28, WHITE, 0.22) + glow(1024, 330, 620, WHITE, 0.75)
s += ''.join('<g opacity="0.55">' + cloud(x, y, w, '#FFFFFF', '#D9E8FA', 0) + '</g>' for x, y, w in ((160, 150, 300), (620, 100, 220), (1480, 130, 260), (1900, 210, 300), (1250, 90, 160)))
s += island(1790, 250, 260) + waterfall(1750, 262, 250) + island(300, 330, 330) + waterfall(380, 345, 280) + island(1500, 470, 150) + island(620, 250, 110)
# a little town and the Skyfruit tree on the left island, a lighthouse on the right one
s += U(rect(190, 250, 70, 50, 6) + rect(280, 240, 80, 60, 6), CREAM, 6) + U(path('M178,254 l47,-40 l47,40 Z') + path('M268,244 l52,-44 l52,44 Z'), TERRA, 6)
s += U(rect(388, 210, 16, 84, 4), WOOD_D, 5) + U(circ(396, 190, 44) + circ(362, 210, 30) + circ(430, 210, 30), MEADOW, 6, circ(410, 206, 40), '#4FAE5C') + ''.join(F(circ(x, y, 8), GOLD, 3) for x, y in ((372, 200), (400, 176), (424, 204)))
s += U(path('M1770,210 l10,-110 h30 l10,110 Z'), CREAM, 6, rect(1800, 100, 20, 110), '#D9CBE8', S('M1776,150 h46 M1774,180 h50', 6, CRIMSON)) + U(rect(1776, 76, 38, 26, 4), GOLD, 5) + U(path('M1770,78 l25,-26 l25,26 Z'), TERRA, 5) + glow(1795, 88, 70, GOLD, 0.8)
s += airship(1180, 190, 0.55) + airship(880, 130, 0.35)
s += ''.join(S('M%g,%g q10,-12 20,0 q10,-12 20,0' % (x, y), 4, PLUM, 0.8) for x, y in ((700, 420), (760, 390), (1300, 340), (1380, 400), (540, 480)))
s += cloud(250, 640, 520) + cloud(1800, 620, 560) + cloud(1050, 760, 420)
s += at(1024, 320, 0.66, logo(0, 0))
s += at(1400, 985, 0.52, commander_vell()) + at(1790, 990, 0.5, captain_rust())
s += at(210, 985, 0.5, elder_haru()) + at(460, 990, 0.4, kitsu()) + at(680, 1000, 0.5, skysailor())
s += ''.join(cloud(x, 1005 + (i % 2) * 14, 430, sw=8) for i, x in enumerate(range(80, 2100, 270)))
s += grain(0, 0, 2048, 1024, 0.1, '0.7')
s += '<rect x="14" y="14" width="2020" height="996" fill="none" stroke="%s" stroke-width="28"/>' % '#C99560' + '<rect x="4" y="4" width="2040" height="1016" fill="none" stroke="%s" stroke-width="8"/>' % PLUM + '<rect x="30" y="30" width="1988" height="964" fill="none" stroke="%s" stroke-width="6"/>' % PLUM
save('T_Decor_Mural', 2048, 1024, s)

if __name__ == '__main__':
    build = tempfile.mkdtemp()
    for n, svg in OUT.items():
        open(os.path.join(build, n + '.svg'), 'w', encoding='utf-8').write(svg)
    subprocess.check_call(['node', os.path.join(HERE, 'render.js'), build, os.path.join(HERE, 'Textures')])
    print('%d textures written to Textures/' % len(OUT))
