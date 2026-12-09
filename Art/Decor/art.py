# Shared drawing parts for the Skyfruit Saga decor kit: palette, logo and the main characters, as SVG.
# Style per the Art Bible ("Starlit Storybook"): chunky rounded shapes, flat cel shading, Night Plum outlines.
import math

PLUM = '#2A1E3A'; WHITE = '#FFFBEA'; GOLD = '#FFE066'; AMBER = '#FF9F2E'; CREAM = '#FFF6EC'
LILAC = '#B9A7E0'; SKY = '#6EC6FF'; PEACH = '#FFD3A8'; MEADOW = '#7DD36B'; SLATE = '#8A7F92'
TERRA = '#E07A4F'; LAGOON = '#3FB6E0'; VIOLET = '#9B6BF2'; INK = '#241433'; CRIMSON = '#E8335A'
COPPER = '#C7743A'; COPPER_D = '#96502B'; RUST = '#B5522D'; WOOD = '#B07A4A'; WOOD_D = '#7C5233'
SW = 9
_n = [0]


def uid(p='i'):
    _n[0] += 1
    return '%s%d' % (p, _n[0])


def U(shapes, fill, sw=SW, shade=None, shade_fill=None, extra=''):
    """Several shapes drawn as one body: a single plum outline around their union, one fill,
    and an optional cel-shadow clipped to the body."""
    s = '<g stroke="%s" stroke-width="%g" stroke-linejoin="round" stroke-linecap="round" fill="%s">%s</g>' % (PLUM, 2 * sw, PLUM, shapes)
    s += '<g fill="%s">%s</g>' % (fill, shapes)
    if shade or extra:
        c = uid('c')
        s += '<clipPath id="%s">%s</clipPath><g clip-path="url(#%s)">' % (c, shapes, c)
        if shade:
            s += '<g fill="%s">%s</g>' % (shade_fill, shade)
        s += extra + '</g>'
    return s


def circ(x, y, r):
    return '<circle cx="%g" cy="%g" r="%g"/>' % (x, y, r)


def ell(x, y, rx, ry, rot=0):
    t = ' transform="rotate(%g %g %g)"' % (rot, x, y) if rot else ''
    return '<ellipse cx="%g" cy="%g" rx="%g" ry="%g"%s/>' % (x, y, rx, ry, t)


def rect(x, y, w, h, r=0, rot=0):
    t = ' transform="rotate(%g %g %g)"' % (rot, x + w / 2, y + h / 2) if rot else ''
    return '<rect x="%g" y="%g" width="%g" height="%g" rx="%g"%s/>' % (x, y, w, h, r, t)


def path(d):
    return '<path d="%s"/>' % d


def line(x0, y0, x1, y1, w, col=PLUM):
    return '<line x1="%g" y1="%g" x2="%g" y2="%g" stroke="%s" stroke-width="%g" stroke-linecap="round"/>' % (x0, y0, x1, y1, col, w)


def star4_d(cx, cy, r, inner=0.34, rot=0):
    pts = []
    for i in range(8):
        a = math.radians(rot - 90 + i * 45)
        rr = r if i % 2 == 0 else r * inner
        pts.append('%.1f,%.1f' % (cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return 'M' + ' L'.join(pts) + 'Z'


def spark(cx, cy, r, fill=GOLD, sw=5, rot=0):
    return '<path d="%s" fill="%s" stroke="%s" stroke-width="%g" stroke-linejoin="round"/>' % (star4_d(cx, cy, r, 0.3, rot), fill, PLUM, sw)


def glow(cx, cy, r, col=WHITE, op=0.9):
    g = uid('g')
    return ('<radialGradient id="%s"><stop offset="0" stop-color="%s" stop-opacity="%g"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient>'
            '<circle cx="%g" cy="%g" r="%g" fill="url(#%s)"/>') % (g, col, op, col, cx, cy, r, g)


def cloud(cx, cy, w, fill=CREAM, shade=LILAC, sw=SW):
    k = w / 400.0
    puffs = [(-150, 10, 55), (-80, -25, 75), (10, -45, 90), (100, -15, 70), (160, 15, 48)]
    shapes = ''.join(circ(cx + x * k, cy + y * k, r * k) for x, y, r in puffs) + rect(cx - 190 * k, cy + 5 * k, 380 * k, 62 * k, 31 * k)
    sh = rect(cx - 220 * k, cy + 34 * k, 440 * k, 60 * k, 30 * k) + ''.join(circ(cx + x * k + 14 * k, cy + y * k + 30 * k, r * k * 0.8) for x, y, r in puffs[1:4])
    hi = '<g fill="%s">%s</g>' % (fill, ''.join(circ(cx + x * k - 6 * k, cy + y * k - 8 * k, r * k * 0.86) for x, y, r in puffs[1:4]))
    return U(shapes, fill, sw, sh, shade, hi)


# ---------------------------------------------------------------- the Skyfruit emblem and the logo

def emblem(cx, cy, r, with_cloud=True, sparks=True, sw=None):
    """The Skyfruit: a golden fruit with a leaf and the white four-point star core. Our mark."""
    sw = sw or max(4, r * 0.075)
    s = ''
    if with_cloud:
        s += cloud(cx, cy + r * 0.98, r * 2.9, sw=sw)
    g = uid('f')
    s += '<linearGradient id="%s" x1="0.2" y1="0" x2="0.8" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % (g, GOLD, AMBER)
    # stem and leaf
    s += line(cx, cy - r * 0.9, cx + r * 0.08, cy - r * 1.22, sw * 2.6) + line(cx, cy - r * 0.9, cx + r * 0.08, cy - r * 1.22, sw * 0.9, WOOD_D)
    leaf = path('M%g,%g C%g,%g %g,%g %g,%g C%g,%g %g,%g %g,%g Z' % (
        cx + r * 0.08, cy - r * 1.12, cx + r * 0.25, cy - r * 1.62, cx + r * 0.78, cy - r * 1.62, cx + r * 0.98, cy - r * 1.3,
        cx + r * 0.72, cy - r * 1.0, cx + r * 0.3, cy - r * 0.98, cx + r * 0.08, cy - r * 1.12))
    s += U(leaf, MEADOW, sw, path('M%g,%g C%g,%g %g,%g %g,%g L%g,%g Z' % (
        cx + r * 0.08, cy - r * 1.12, cx + r * 0.4, cy - r * 1.3, cx + r * 0.7, cy - r * 1.3, cx + r * 0.98, cy - r * 1.3, cx + r * 0.5, cy - r * 0.9)), '#4FAE5C')
    body = ell(cx, cy, r, r * 0.94)
    shade = ell(cx + r * 0.2, cy + r * 0.22, r, r * 0.94)
    inner = '<ellipse cx="%g" cy="%g" rx="%g" ry="%g" fill="url(#%s)"/>' % (cx - r * 0.1, cy - r * 0.1, r * 1.02, r * 0.96, g)
    s += U(body, '#F0782E', sw, None, None, inner + '<ellipse cx="%g" cy="%g" rx="%g" ry="%g" fill="%s" opacity="0.75" transform="rotate(-35 %g %g)"/>' % (
        cx - r * 0.5, cy - r * 0.52, r * 0.3, r * 0.13, WHITE, cx - r * 0.5, cy - r * 0.52))
    # star core
    s += glow(cx, cy + r * 0.04, r * 0.85, WHITE, 0.95)
    s += '<path d="%s" fill="%s" stroke="%s" stroke-width="%g" stroke-linejoin="round"/>' % (star4_d(cx, cy + r * 0.04, r * 0.62, 0.3), WHITE, PLUM, sw * 0.8)
    if sparks:
        s += spark(cx - r * 1.35, cy - r * 0.75, r * 0.2, GOLD, sw * 0.6) + spark(cx + r * 1.4, cy - r * 0.2, r * 0.26, WHITE, sw * 0.6)
        s += spark(cx - r * 1.55, cy + r * 0.1, r * 0.13, WHITE, sw * 0.5) + spark(cx + r * 1.05, cy - r * 1.75, r * 0.14, GOLD, sw * 0.5)
    return s


def word(text, x, y, size, fill=WHITE, stroke=PLUM, sw=None, font='Titan One', anchor='middle', length=None, depth=None, spacing=0):
    sw = size * 0.16 if sw is None else sw
    depth = size * 0.07 if depth is None else depth
    a = 'x="%g" text-anchor="%s" font-family="%s" font-size="%g" letter-spacing="%g"' % (x, anchor, font, size, spacing)
    if length:
        a += ' textLength="%g" lengthAdjust="spacingAndGlyphs"' % length
    s = ''
    if sw:
        s += '<text %s y="%g" fill="%s" stroke="%s" stroke-width="%g" stroke-linejoin="round">%s</text>' % (a, y + depth, stroke, stroke, sw, text)
        s += '<text %s y="%g" fill="%s" stroke="%s" stroke-width="%g" stroke-linejoin="round">%s</text>' % (a, y, stroke, stroke, sw, text)
    s += '<text %s y="%g" fill="%s">%s</text>' % (a, y, fill, text)
    return s


def ribbon(cx, cy, w, h, fill=TERRA, shade='#B9563A', sw=SW):
    x0, x1 = cx - w / 2, cx + w / 2
    tail = lambda sx: path('M%g,%g L%g,%g L%g,%g L%g,%g L%g,%g Z' % (
        sx * (w / 2 - h * 0.5) + cx, cy - h * 0.3, sx * (w / 2 + h * 0.75) + cx, cy - h * 0.3, sx * (w / 2 + h * 0.45) + cx, cy + h * 0.2,
        sx * (w / 2 + h * 0.75) + cx, cy + h * 0.7, sx * (w / 2 - h * 0.5) + cx, cy + h * 0.7))
    s = U(tail(-1) + tail(1), shade, sw)
    s += U(rect(x0, cy - h / 2, w, h, h * 0.18), fill, sw, rect(x0, cy + h * 0.22, w, h * 0.4), shade)
    return s


def logo(cx, cy, k=1.0, tagline=True):
    """Full logo, about 900 wide and 820 high at k=1, centred on (cx, cy)."""
    g = uid('w')
    s = '<g transform="translate(%g %g) scale(%g)">' % (cx, cy, k)
    s += '<linearGradient id="%s" x1="0" y1="0" x2="0" y2="1"><stop offset="0.35" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % (g, WHITE, GOLD)
    s += emblem(0, -170, 150)
    s += word('SKYFRUIT', 0, 190, 190, 'url(#%s)' % g, length=880)
    if tagline:
        s += ribbon(0, 300, 380, 110)
        s += word('SAGA', 0, 338, 104, WHITE, sw=14, depth=6, spacing=14)
    s += spark(-425, 40, 30, WHITE, 6) + spark(430, 245, 24, GOLD, 5)
    return s + '</g>'
