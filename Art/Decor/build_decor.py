# Builds every texture of the Skyfruit Saga decor kit: writes SVGs to a build folder and renders them to
# PNG in Art/Decor/Textures. Needs Python 3 and Node with Playwright:   python build_decor.py
import os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from art import *
from chars import *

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


# ------------------------------------------------------------------ logo, emblem, character cut-outs
save('T_Decor_Logo', 1024, 1024, logo(512, 520))
save('T_Decor_Emblem', 512, 512, emblem(256, 262, 132))
for name, fn in CAST:
    save('T_Decor_Char_' + name, 1024, 1024, sticker(at(512, 985, 0.94, fn(False) if name == 'Kitsu' else fn())))
save('T_Decor_EclipseMark', 512, 512, eclipse_mark(256, 256, 200, False))


# ------------------------------------------------------------------ hanging banners (512 x 1024, cut-out)
def banner(name, cloth, trim, art, angular=False):
    tip = 'L472,880 L256,990 L40,880' if not angular else 'L472,990 L256,860 L40,990'
    shape = path('M40,70 L472,70 %s Z' % tip)
    inner = '<path d="M64,94 L448,94 L448,%s L64,%s Z" fill="none" stroke="%s" stroke-width="14" stroke-linejoin="round"/>' % (
        '866 L256,962' if not angular else '944 L256,830', '866' if not angular else '944', trim)
    s = U(shape, cloth, SW, None, None, '<rect x="300" y="0" width="212" height="1024" fill="%s" opacity="0.14"/>' % PLUM + inner + art)
    s += U(rect(14, 38, 484, 46, 23), WOOD, SW, rect(14, 62, 484, 22), WOOD_D) + U(circ(22, 61, 30) + circ(490, 61, 30), '#E9B44C', 7)
    save(name, 512, 1024, s)


banner('T_Decor_Banner_Logo', CREAM, TERRA, at(256, 470, 0.44, logo(0, 0)) + spark(256, 800, 44, GOLD, 7))
banner('T_Decor_Banner_Sky', SKY, WHITE, at(256, 330, 1, emblem(0, 0, 110)) + word('CLOUD', 256, 640, 100, WHITE, sw=16, depth=7) + word('HAVEN', 256, 745, 100, GOLD, sw=16, depth=7) + spark(256, 850, 36, WHITE, 6))
banner('T_Decor_Banner_Kitsu', '#3FA7CF', GOLD, at(256, 690, 0.5, kitsu()) + word('KITSU', 256, 810, 78, WHITE, sw=13, depth=6))
banner('T_Decor_Banner_Skysailor', MEADOW, CREAM, at(246, 720, 0.52, skysailor()) + word('SKYSAILOR', 256, 815, 58, WHITE, sw=11, depth=5, length=350))
banner('T_Decor_Banner_Eclipse', INK, CRIMSON, eclipse_mark(256, 360, 110) + word('ECLIPSE', 256, 640, 74, CRIMSON, stroke='#150B1F', sw=12, depth=5) + word('ORDER', 256, 730, 74, '#E6D3D8', stroke='#150B1F', sw=12, depth=5), True)
banner('T_Decor_Banner_Rust', RUST, '#E9B44C', at(256, 690, 0.42, captain_rust()) + word('RUST CREW', 256, 800, 56, '#E9B44C', sw=11, depth=5), True)


# ------------------------------------------------------------------ posters (724 x 1024, paper)
def poster(name, paper, art, border=PLUM):
    s = '<rect width="724" height="1024" fill="%s"/>' % paper
    s += '<rect x="0" y="700" width="724" height="324" fill="%s" opacity="0.06"/>' % PLUM
    s += art
    s += '<rect x="14" y="14" width="696" height="996" rx="10" fill="none" stroke="%s" stroke-width="14"/>' % border
    s += ''.join(circ(x, y, 13).replace('/>', ' fill="#E9B44C" stroke="%s" stroke-width="6"/>' % PLUM) for x, y in ((44, 44), (680, 44), (44, 980), (680, 980)))
    save(name, 1024, 1024, s, 724, 1024)


poster('T_Decor_Poster_Wanted', '#F3DFB8',
       word('WANTED', 362, 170, 150, CRIMSON, sw=20, depth=9) +
       '<rect x="92" y="220" width="540" height="520" rx="16" fill="#E3C891" stroke="%s" stroke-width="12"/>' % PLUM +
       at(362, 728, 0.5, captain_rust()) +
       word('CAPTAIN RUST', 362, 840, 74, WHITE, sw=13, depth=6, length=560) +
       text('SKY PIRATE · FRUIT THIEF', 362, 900, 40) + text('REWARD: 500 STAR ESSENCE', 362, 958, 38, '#9A3B28') + spark(84, 944, 20, GOLD, 5) + spark(640, 944, 20, GOLD, 5))
poster('T_Decor_Poster_Welcome', SKY,
       sky(724, 1024) + cloud(120, 760, 360) + cloud(610, 700, 300) + island(590, 560, 200) +
       at(362, 310, 0.62, logo(0, 0)) + at(300, 985, 0.52, skysailor()) + at(560, 990, 0.3, kitsu()) +
       cloud(120, 985, 380) + cloud(420, 1000, 420) + cloud(660, 985, 340) +
       word('WELCOME TO CLOUDHAVEN', 362, 640, 50, WHITE, sw=10, depth=5, length=620))
poster('T_Decor_Poster_Charms', '#FFF1D6',
       word('FOX CHARMS', 362, 150, 96, GOLD, sw=16, depth=7, length=600) + text('Seven are hidden in town.', 362, 215, 44) +
       at(362, 800, 0.62, kitsu()) + text('Bring them to the Fox Gate', 362, 880, 44) + text('and Kitsu glows again!', 362, 935, 44, '#2F93BD'))
poster('T_Decor_Poster_Eclipse', '#2D1B40',
       '<rect width="724" height="1024" fill="%s"/>' % INK + at(362, 790, 0.66, commander_vell()) +
       word('BY ORDER OF', 362, 110, 50, '#E6D3D8', stroke='#150B1F', sw=9, depth=4) + word('THE ECLIPSE', 362, 200, 92, CRIMSON, stroke='#150B1F', sw=14, depth=6, length=600) +
       '<rect x="0" y="820" width="724" height="204" fill="#150B1F"/>' + text('ALL SKYFRUIT BELONGS', 362, 895, 46, '#E6D3D8') + text('TO THE ORDER', 362, 950, 46, CRIMSON), CRIMSON)
poster('T_Decor_Poster_Tree', '#E9F6DC',
       word('OUR TREE', 362, 150, 110, MEADOW, sw=17, depth=8) + word('OUR TOWN', 362, 270, 110, WHITE, sw=17, depth=8) +
       at(250, 900, 0.62, elder_haru()) + at(530, 640, 1, emblem(0, 0, 100)) + text('Harvest Festival', 530, 850, 44) + text('Market Square', 530, 900, 40, '#2F93BD'))
poster('T_Decor_Poster_Dojo', '#FFE9D2',
       word('LEARN THE', 362, 130, 66, WHITE, sw=12, depth=5) + word('SKYBLADE', 362, 250, 120, TERRA, sw=18, depth=8, length=610) +
       '<g transform="rotate(35 362 560)">' + U(rect(342, 330, 40, 360, 20), '#DDE9F5', SW, rect(362, 330, 20, 360), '#B8C7DC') + U(rect(292, 680, 140, 34, 14), '#E9B44C', SW) + U(rect(340, 710, 44, 110, 16), '#5A5C96', SW) + '</g>' +
       spark(190, 420, 40, GOLD, 7) + spark(540, 700, 34, WHITE, 6) + spark(560, 400, 24, GOLD, 5) +
       text('Master Kaze · Dojo Hill', 362, 900, 48) + text('First lesson free. Bring snacks.', 362, 955, 38, '#9A3B28'))


# ------------------------------------------------------------------ shop signs (1024 x 512, cut-out wooden boards)
def icon_cup(x, y):
    return U(path('M%g,%g L%g,%g Q%g,%g %g,%g L%g,%g Z' % (x - 60, y - 40, x + 60, y - 40, x + 60, y + 60, x, y + 60, x - 60, y - 40)) + ell(x, y + 10, 60, 50), CREAM, 7, rect(x + 10, y - 40, 60, 110), '#D9CBE8') + \
        '<path d="M%g,%g q-16,-24 0,-44 q16,-20 0,-44" fill="none" stroke="%s" stroke-width="9" stroke-linecap="round"/>' % (x, y - 56, WHITE) + \
        '<path d="M%g,%g q50,0 50,34 q0,30 -50,30" fill="none" stroke="%s" stroke-width="12"/>' % (x + 56, y - 20, PLUM)


def icon_ship(x, y):
    return U(ell(x, y - 40, 86, 54), TERRA, 7, ell(x + 30, y - 20, 86, 54), '#B9563A') + line(x - 40, y + 10, x - 30, y + 44, 7) + line(x + 40, y + 10, x + 30, y + 44, 7) + \
        U(path('M%g,%g L%g,%g L%g,%g L%g,%g Z' % (x - 56, y + 40, x + 56, y + 40, x + 36, y + 82, x - 36, y + 82)), WOOD, 7)


def icon_scroll(x, y):
    return U(rect(x - 70, y - 80, 140, 160, 12), '#F3DFB8', 7) + U(rect(x - 86, y - 96, 172, 34, 17) + rect(x - 86, y + 62, 172, 34, 17), WOOD, 7) + \
        '<path d="%s" fill="%s" stroke="%s" stroke-width="5" stroke-linejoin="round"/>' % (star4_d(x, y - 6, 44, 0.34), CRIMSON, PLUM)


def icon_blade(x, y):
    return '<g transform="rotate(40 %g %g)">' % (x, y) + U(rect(x - 14, y - 110, 28, 150, 14), '#DDE9F5', 7) + U(rect(x - 44, y + 34, 88, 22, 10), '#E9B44C', 7) + U(rect(x - 14, y + 52, 28, 60, 10), '#5A5C96', 7) + '</g>'


def icon_star(x, y):
    return glow(x, y, 120, WHITE, 0.8) + '<path d="%s" fill="%s" stroke="%s" stroke-width="8" stroke-linejoin="round"/>' % (star4_d(x, y, 100, 0.32), WHITE, PLUM)


def sign(name, lines, icon, board=WOOD, col=WHITE):
    s = line(250, 30, 250, 90, 22) + line(774, 30, 774, 90, 22) + line(250, 30, 250, 90, 10, '#8A7F92') + line(774, 30, 774, 90, 10, '#8A7F92')
    planks = ''.join(line(40, y, 984, y, 5, WOOD_D) for y in (200, 330))
    s += U(rect(30, 80, 964, 400, 46), board, 11, rect(30, 400, 964, 80), WOOD_D,
           planks + '<rect x="54" y="104" width="916" height="352" rx="30" fill="none" stroke="%s" stroke-width="10"/>' % '#E9B44C')
    s += icon(190, 280)
    if len(lines) == 1:
        s += word(lines[0], 610, 325, 130, col, sw=18, depth=8, length=min(620, 95 * len(lines[0])))
    else:
        s += word(lines[0], 610, 255, 104, col, sw=16, depth=7, length=min(620, 78 * len(lines[0])))
        s += word(lines[1], 610, 395, 104, GOLD, sw=16, depth=7, length=min(620, 78 * len(lines[1])))
    save(name, 1024, 512, s)


sign('T_Decor_Sign_FruitMarket', ['FRUIT', 'MARKET'], lambda x, y: emblem(x, y + 20, 84, False, False))
sign('T_Decor_Sign_Dojo', ['DOJO'], icon_blade)
sign('T_Decor_Sign_StarShrine', ['STAR', 'SHRINE'], icon_star)
sign('T_Decor_Sign_TeaHouse', ['TEA', 'HOUSE'], icon_cup)
sign('T_Decor_Sign_SkyHarbour', ['SKY', 'HARBOUR'], icon_ship)
sign('T_Decor_Sign_BountyBoard', ['BOUNTY', 'BOARD'], icon_scroll)

# ------------------------------------------------------------------ festival bunting (2048 x 256, cut-out, tiles sideways)
s = '<path d="M0,40 Q512,110 1024,40 T2048,40" fill="none" stroke="%s" stroke-width="12"/>' % PLUM
cols = [TERRA, CREAM, LAGOON, GOLD, MEADOW, CREAM, VIOLET, GOLD]
for i in range(16):
    x = 64 + i * 128
    t = (x % 1024) / 1024.0
    y = 40 + 4 * 35 * t * (1 - t) * 1.0
    s += U(path('M%g,%g L%g,%g L%g,%g Z' % (x - 52, y - 4, x + 52, y - 4, x, y + 150)), cols[i % 8], 7, path('M%g,%g L%g,%g L%g,%g Z' % (x + 10, y - 4, x + 52, y - 4, x, y + 150)), 'rgba(42,30,58,0.18)')
    if i % 2 == 0:
        s += '<path d="%s" fill="%s" stroke="%s" stroke-width="4" stroke-linejoin="round"/>' % (star4_d(x, y + 48, 24, 0.34), WHITE, PLUM)
save('T_Decor_Bunting', 2048, 256, s)

# ------------------------------------------------------------------ crate side (512 x 512)
s = '<rect width="512" height="512" fill="%s"/>' % WOOD
for i in range(4):
    s += '<rect x="0" y="%d" width="512" height="128" fill="%s" opacity="%g"/>' % (i * 128, WOOD_D, 0.10 * (i % 2)) + line(0, i * 128, 512, i * 128, 6, WOOD_D)
s += '<rect x="20" y="20" width="472" height="472" fill="none" stroke="%s" stroke-width="40"/>' % '#C99560'
s += '<rect x="20" y="20" width="472" height="472" fill="none" stroke="%s" stroke-width="8"/>' % PLUM + '<rect x="6" y="6" width="500" height="500" fill="none" stroke="%s" stroke-width="12"/>' % PLUM
s += ''.join(circ(x, y, 9).replace('/>', ' fill="#8A7F92" stroke="%s" stroke-width="4"/>' % PLUM) for x in (22, 490) for y in (22, 490))
s += emblem(256, 236, 96, False, False) + word('SKYFRUIT', 256, 440, 66, WHITE, sw=11, depth=5, length=330)
save('T_Decor_Crate', 512, 512, s)

# ------------------------------------------------------------------ plaza medallion (1024 x 1024, cut-out, lies on the ground)
s = U(circ(512, 512, 490), '#CFC2EC', 12) + circ(512, 512, 440).replace('/>', ' fill="%s" stroke="%s" stroke-width="10"/>' % (CREAM, PLUM))
s += '<path d="%s" fill="%s" stroke="%s" stroke-width="10" stroke-linejoin="round"/>' % (star4_d(512, 512, 430, 0.22, 45), PEACH, PLUM)
s += '<path d="%s" fill="%s" stroke="%s" stroke-width="10" stroke-linejoin="round"/>' % (star4_d(512, 512, 440, 0.26), GOLD, PLUM)
s += circ(512, 512, 200).replace('/>', ' fill="%s" stroke="%s" stroke-width="10"/>' % (SKY, PLUM)) + emblem(512, 500, 110, True, False)
for i in range(24):
    a = math.radians(i * 15)
    s += circ(512 + 465 * math.cos(a), 512 + 465 * math.sin(a), 9).replace('/>', ' fill="%s"/>' % PLUM)
save('T_Decor_Medallion', 1024, 1024, s)

# ------------------------------------------------------------------ Kitsu paper charm (256 x 512, cut-out)
s = line(128, 10, 128, 70, 8, TERRA) + U(rect(34, 60, 188, 430, 18), '#FFF1D6', 8, rect(34, 420, 188, 70), '#F3DFB8',
      '<rect x="50" y="76" width="156" height="398" rx="10" fill="none" stroke="%s" stroke-width="6"/>' % TERRA)
s += at(128, 330, 0.2, kitsu()) + spark(128, 410, 30, GOLD, 5) + circ(128, 84, 10).replace('/>', ' fill="%s"/>' % PLUM)
save('T_Decor_KitsuCharm', 256, 512, s)

# ------------------------------------------------------------------ the big harbour mural (2048 x 1024)
s = sky(2048, 1024) + glow(1024, 380, 700, WHITE, 0.7)
s += island(300, 330, 330) + island(1790, 260, 260) + island(1500, 470, 150) + cloud(250, 640, 520) + cloud(1800, 620, 560)
s += at(1024, 300, 0.68, logo(0, 0))
s += at(1400, 985, 0.5, commander_vell()) + at(1790, 990, 0.5, captain_rust())
s += at(170, 985, 0.5, elder_haru()) + at(450, 990, 0.42, kitsu()) + at(730, 1000, 0.5, skysailor())
s += ''.join(cloud(x, 1005 + (i % 2) * 14, 430, sw=8) for i, x in enumerate(range(80, 2100, 270)))
s += '<rect x="10" y="10" width="2028" height="1004" fill="none" stroke="%s" stroke-width="20"/>' % PLUM
save('T_Decor_Mural', 2048, 1024, s)

if __name__ == '__main__':
    build = tempfile.mkdtemp()
    for n, svg in OUT.items():
        open(os.path.join(build, n + '.svg'), 'w', encoding='utf-8').write(svg)
    subprocess.check_call(['node', os.path.join(HERE, 'render.js'), build, os.path.join(HERE, 'Textures')])
    print('%d textures written to Textures/' % len(OUT))
