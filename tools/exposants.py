"""Police des exposants : ⁰¹²³⁴⁵⁶⁷⁸⁹⁻, dessinés pour le jeu.

La police du système n'a pas tous ces signes, ou les dessine trop petits : « 10²¹ » et
« 10²⁷ » se confondaient. Les chiffres sont tracés ici d'un trait régulier, puis servent
de police principale ; tout le reste vient de la police du système (interface.gd).

    python3 tools/exposants.py    # demande fonttools et numpy
"""
import os
import numpy as np
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

HERE = os.path.join(os.path.dirname(__file__), "..", "game")
EM, TALL, WIDE, RAISE = 1000, 570, 330, 300   # Hauteur, largeur et élévation d'un exposant.


def arc(cx, cy, rx, ry, a, b, n=40):
    t = np.radians(np.linspace(a, b, n))
    return [(cx + rx * np.cos(x), cy + ry * np.sin(x)) for x in t]


def shapes(s):
    """Lignes d'axe de chaque signe, dans un cadre de largeur WIDE ; s : épaisseur."""
    h, w, r = TALL - s, WIDE - s, 0.5
    m = w / 2
    up = h * .27          # Rayon vertical de la boucle haute.
    low = h * .30         # Et de la boucle basse.
    return {
        "0": [arc(m, h / 2, m, h / 2, 0, 360, 90)],
        "1": [[(w * .12, h * .76), (w * .60, h), (w * .60, 0 - s / 2)]],
        "2": [arc(m, h - up, m * .96, up, 168, -28) + [(0, 0), (w, 0)]],
        "3": [arc(m * .94, h - up * .92, m * .90, up * .92, 155, -90) + arc(m * .94, low, m, low, 90, -155)],
        "4": [[(w * .74, -s / 2), (w * .74, h), (0, h * .29), (w + s * .3, h * .29)]],
        "5": [[(w * .92, h), (w * .16, h), (w * .08, h * .53)] + arc(m * .92, h * .315, m, h * .315, 128, -150)],
        "6": [arc(m, h * .315, m, h * .315, 0, 360, 80), [(w * .74, h + s * .3), (w * .10, h * .47), (0, h * .315)]],
        "7": [[(0, h), (w, h), (w * .32, -s / 2)]],
        "8": [arc(m, h - up * .90, m * .86, up * .90, 0, 360, 70), arc(m, low * .98, m, low * .98, 0, 360, 70)],
        "9": [arc(m, h * .685, m, h * .685 - h * .37, 0, 360, 80), [(w * .26, -s * .3), (w * .90, h * .53), (w, h * .685)]],
        "-": [[(0, h * .5), (w, h * .5)]],
    }


def side(line, s, closed):
    """Bord d'un trait, à une demi-épaisseur de son axe ; les angles vifs restent vifs."""
    p = np.array(line, float)
    keep = [0] + [i for i in range(1, len(p)) if np.hypot(*(p[i] - p[i - 1])) > .5]
    p = p[keep]
    if closed:
        p = p[:-1] if np.hypot(*(p[0] - p[-1])) < 1. else p
        before, after = p - np.roll(p, 1, 0), np.roll(p, -1, 0) - p
    else:
        step = np.diff(p, axis=0)
        before, after = np.vstack([step[:1], step]), np.vstack([step, step[-1:]])
    before /= np.hypot(*before.T)[:, None]
    after /= np.hypot(*after.T)[:, None]
    mean = before + after
    mean /= np.hypot(*mean.T)[:, None]
    reach = np.minimum(1 / np.maximum(.3, (mean * after).sum(1)), 1.45)
    return p + np.stack([-mean[:, 1], mean[:, 0]], 1) * (s / 2 * reach)[:, None]


def area(ring):
    x, y = np.array(ring, float).T
    return ((x * np.roll(y, -1) - np.roll(x, -1) * y).sum()) / 2


def glyph(lines, s):
    pen = TTGlyphPen(None)
    for line in lines:
        closed = len(line) > 4 and np.hypot(line[0][0] - line[-1][0], line[0][1] - line[-1][1]) < 1
        left, right = side(line, s, closed), side(line, -s, closed)
        rings = sorted([left, right], key=lambda r: -abs(area(r))) if closed else [np.vstack([left, right[::-1]])]
        for i, ring in enumerate(rings):
            if (area(ring) < 0) != (i == 0):   # Plein dans un sens, creux dans l'autre.
                ring = ring[::-1]
            points = [(round(x + s / 2 + 34), round(y + s / 2 + RAISE)) for x, y in ring]
            pen.moveTo(points[0])
            for point in points[1:]:
                pen.lineTo(point)
            pen.closePath()
    return pen.glyph()


def build(name, style, s):
    signs = shapes(s)
    codes = {"0": 0x2070, "1": 0xB9, "2": 0xB2, "3": 0xB3, "-": 0x207B}
    codes.update({str(i): 0x2070 + i for i in range(4, 10)})
    order = [".notdef"] + ["sup" + ("minus" if k == "-" else k) for k in signs]
    font = FontBuilder(EM, isTTF=True)
    font.setupGlyphOrder(order)
    font.setupCharacterMap({codes[k]: "sup" + ("minus" if k == "-" else k) for k in signs})
    font.setupGlyf({n: glyph(lines, s) for n, lines in zip(order, [[]] + list(signs.values()))})
    narrow = {"sup1": -56}
    font.setupHorizontalMetrics({n: (WIDE + 60 + narrow.get(n, 0) if n != ".notdef" else 300, 0) for n in order})
    font.setupHorizontalHeader(ascent=900, descent=-250)
    font.setupNameTable({"familyName": "Matiere Exposants", "styleName": style})
    font.setupOS2(sTypoAscender=900, sTypoDescender=-250, usWinAscent=900, usWinDescent=250)
    font.setupPost()
    font.save(os.path.join(HERE, name))


build("exposants.ttf", "Regular", 72)
build("exposants_gras.ttf", "Bold", 108)
