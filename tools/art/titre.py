"""Logo du titre : lettres de cristal brisées par une Fracture. Usage : python3 titre.py <dossier>
Écrit titre.png (les lettres) et titre_lueur.png (le plasma, à ajouter par-dessus et à faire battre)."""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage as N

P = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/polices/Jersey10-Regular.ttf')
K = 4  # taille d'un pixel du logo
W, H = 330, 124
rng = np.random.default_rng(7)


def texte(t, px, cx, y, esp=0):
    im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im); d.fontmode = '1'; f = ImageFont.truetype(P, px)
    l = sum(d.textlength(c, font=f) for c in t) + esp * (len(t) - 1); x = cx - l / 2
    for c in t:
        d.text((round(x), y), c, fill=255, font=f); x += d.textlength(c, font=f) + esp
    return np.array(im) > 0


def degrade(m, cols):
    ys = np.where(m.any(1))[0]; y0, y1 = ys[0], ys[-1]; k = np.clip((np.arange(H) - y0) / max(1, y1 - y0), 0, .999) * (len(cols) - 1); i = k.astype(int); f = (k - i)[:, None]
    f = np.round(f * 4) / 4; c = np.array(cols, float); return (c[i] * (1 - f) + c[i + 1] * f)[:, None, :].repeat(W, 1)


hx = lambda s: [tuple(int(a[i:i + 2], 16) for i in (0, 2, 4)) for a in s.split()]
out = np.zeros((H, W, 4)); lum = np.zeros((H, W, 3))
a = texte('ARCANE', 40, W / 2, 2, 9); b = texte('FRACTURE', 86, W / 2, 24, 3)
# La ligne de fracture : elle descend de gauche à droite, brisée.
xs = np.arange(W); pts = [(0, 70), (26, 78), (44, 62), (78, 74), (96, 60), (132, 73), (150, 58), (176, 70), (196, 80), (226, 62), (250, 72), (280, 58), (300, 70), (330, 60)]
yl = np.interp(xs, [p[0] for p in pts], [p[1] for p in pts]).round().astype(int)
Y, X = np.mgrid[:H, :W]; haut = Y < yl[None, :]


def pose(m, cols, dx, dy, tranche):
    m = np.roll(np.roll(m, dx, 1), dy, 0); c = degrade(m, cols)
    # biseau : clair en haut à gauche, sombre en bas à droite
    hg = m & ~np.roll(np.roll(m, 1, 0), 1, 1); bd = m & ~np.roll(np.roll(m, -1, 0), -1, 1); c = np.where(hg[..., None], np.minimum(255, c * .5 + 150), c); c = np.where(bd[..., None], c * .62, c)
    # facettes de cristal
    fac = ((X * 2 + Y * 3) // 17 + (X - Y * 2) // 23) % 5; c = np.clip(c * (1 + .07 * (fac[..., None] - 2)), 0, 255)
    for k in range(tranche, 0, -1):  # épaisseur
        o = np.roll(m, k, 0) & ~m; out[o] = [38 + 6 * k, 18, 74 - 5 * k, 255]
    out[m] = np.concatenate([c, np.full((H, W, 1), 255.)], 2)[m]


pose(a, hx('ffffff cfe0ff 8fb0f0 6a78d8'), 0, 0, 2)
pose(b & haut, hx('fff4ff f0c0ff c07aff 8a4cf0'), 3, -2, 4)
pose(b & ~haut, hx('e8a8ff b060ff 7a38e0 4a1ca8'), -3, 3, 4)
# éclats détachés le long de la ligne
for i in range(46):
    x = rng.integers(8, W - 8); y = yl[x] + rng.integers(-26, 27); r = rng.integers(1, 4); t = (abs(X - x) + abs(Y - y)) <= r
    if out[t][:, 3].max(initial=0) == 0: out[t] = [*hx('f0c0ff c07aff ffffff 9a5cff')[i % 4], 255]
# plasma
for x in range(W - 1):
    for y in range(min(yl[x], yl[x + 1]), max(yl[x], yl[x + 1]) + 1): lum[y, x] = 255
coeur = lum[..., 0] > 0; g = N.gaussian_filter(coeur.astype(float), 1.1); g2 = N.gaussian_filter(coeur.astype(float), 7)
lum = np.clip(np.stack([g * 1.7 + g2 * 1.5, g * 1.0 + g2 * .5, g * 2.2 + g2 * 2.6], 2) * 255 + coeur[..., None] * 255, 0, 255)
lum *= np.clip(np.minimum(xs, W - xs) / 46, 0, 1)[None, :, None]
# contour
pl = out[..., 3] > 0; co = N.binary_dilation(pl, iterations=2) & ~pl; out[co] = [14, 8, 32, 255]
im = Image.fromarray(out.astype(np.uint8), 'RGBA').resize((W * K, H * K), 0); im.save(sys.argv[1] + '/titre.png', optimize=True)
al = lum.max(2, keepdims=True); li = Image.fromarray(np.concatenate([lum, al], 2).astype(np.uint8), 'RGBA').resize((W * K, H * K), 0); li.save(sys.argv[1] + '/titre_lueur.png', optimize=True)
