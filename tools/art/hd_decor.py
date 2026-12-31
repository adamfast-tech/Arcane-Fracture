"""Décor, sols et Sylvarche en haute définition : reprend les sculptures de decor.py et creatures.py (mêmes formes, deux fois
plus fines) et les confie au rendu de hd.py. Usage : python3 hd_decor.py <dossier>"""
import colorsys, json, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
import creatures, decor, fractures, vox
from hd import Scene, atlas, range_image

E = 2.0


def gamme(h):
    """Dégradé de 5 tons autour d'une couleur : ombres vers le bleu, lumières vers le jaune."""
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    H, L, Sa = colorsys.rgb_to_hls(r, g, b); out = []
    for k, dl, ds in ((-.10, .36, 1.05), (-.05, .62, 1.05), (0, .94, 1.05), (.035, 1.28, 1.0), (.07, 1.62, .95)):
        cible = .68 if k < 0 else .14
        dh = ((cible - H + .5) % 1) - .5
        q = colorsys.hls_to_rgb((H + dh * abs(k) * 1.6) % 1, min(.95, L * dl + (.03 if k > 0 else 0)), min(1, Sa * ds))
        out.append([255 * v for v in q])
    return np.array(out)


def gamme_lum(h):
    c = np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
    return np.array([c * .5 + (10, 0, 25), c * .8, c, c * .6 + 102, c * .25 + 191])


class Sculpt(vox.Modele):
    """Même interface que vox.Modele, mais garde les formes au lieu de remplir une grille."""
    def __init__(self, dim=(1, 1, 1), graine=1):
        self.rng = np.random.default_rng(graine); self.f = []; self.piv, self.parent = {}, {}; self.cur = 'corps'
        self.parts = {}; self.X = self.Y = self.Z = np.zeros((1, 1, 1)); self.o = np.zeros(3)

    def part(self, nom, pivot=(0, 0, 0), parent=None):
        super().part(nom, pivot, parent); self.parts[nom] = [np.ones((1, 1, 1), bool)]; return self

    def _a(self, *x):
        if self.cur not in self.piv:
            self.part(self.cur)
        self.f.append((self.cur,) + x); return self

    def boule(self, c, r, col, lum=False, var=0, peindre=False, rugueux=0.0, pas=4):
        return self._a('e', np.array(c, float), np.array((r, r, r) if np.isscalar(r) else r, float), col, lum, peindre, rugueux)

    def tige(self, a, b, ra, rb, col, lum=False, var=0, peindre=False):
        return self._a('c', np.array(a, float), np.array(b, float), ra, rb, col, lum, peindre)

    def bloc(self, a, b, col, lum=False, var=0, peindre=False):
        return self._a('b', np.array(a, float), np.array(b, float), col, lum)

    def points(self, n, col, lum=False, haut=None):
        return self._a('n', n, col, lum, haut)

    def creuse(self, c, r):
        return self

    def scene(self, pose=None):
        pose = pose or {}; rg = np.random.default_rng(7); mats = {}
        def mat(col, lum):
            k = col + ('*' if lum else ''); mats.setdefault(k, (gamme_lum(col) if lum else gamme(col), {'lum': lum})); return k
        s = Scene({'x': (gamme('000000'), {})}); peints = []; surf = {}
        L = []
        for q in self.f:
            nom, k = q[0], q[1]; A, t = self._xf(nom, pose); e = float(np.cbrt(abs(np.linalg.det(A)))); T = lambda p: (A @ p + t) * E
            if k == 'c':
                _, _, a, b, ra, rb, col, lum, pe = q
                m = mat(col, lum)
                if pe:
                    ra, rb = ra + .9, rb + .9
                L.append(lambda a=T(a), b=T(b), ra=ra, rb=rb, m=m, e=e: s.groupe().cone(a, b, max(.7, ra * E * e), max(.6, rb * E * e), m))
                surf.setdefault(nom, []).append((np.array((a + b) / 2), np.array([ra, ra, ra])))
            elif k == 'e':
                _, _, c, r, col, lum, pe, ru = q
                m = mat(col, lum); R = A / max(1e-6, e)
                if pe:  # tache posée sur la surface : un relief à peine plus gros
                    L.append(lambda c=T(c), r=r * E * e * 1.02, m=m, R=R: s.groupe().boule(c, r, m, R)); continue
                if ru < .3:
                    L.append(lambda c=T(c), r=r * E * e, m=m, R=R: s.groupe().boule(c, r, m, R))
                else:  # feuillage : des bouquets sur toute la surface
                    pierre = col in ('6a7080', '5a6072')
                    L.append(lambda c=T(c), r=r * E * e * (.86 if not pierre else .9), m=m, R=R: s.groupe().boule(c, r, m, R))
                    rs = float(np.clip(r.mean() * E * .24, 2.6, 6.4)) * (1.7 if pierre else 1)
                    n = int(np.clip(3.4 * (r.mean() * E / rs) ** 2 * (.5 if pierre else 1), 8, 170))
                    for i in range(n):
                        y = 1 - 2 * (i + .5) / n; w = np.sqrt(1 - y * y); f = i * 2.39996
                        d = np.array([w * np.cos(f), y, w * np.sin(f)]) + rg.normal(0, .09, 3)
                        p = c + d * r * rg.uniform(.80, .98)
                        q0 = T(p); dd = R @ d; rr = rs * rg.uniform(.75, 1.2)
                        if pierre:
                            L.append(lambda q0=q0, rr=rr, m=m: s.boule(q0, rr, m))
                        else:  # une petite feuille pointue qui retombe
                            L.append(lambda q0=q0, dd=dd, rr=rr, m=m: s.groupe().cone(q0, q0 + dd * rr * .9 + np.array([0, -rr * .75, 0]), rr, rr * .34, m))
                surf.setdefault(nom, []).append((c, r))
            elif k == 'b':
                _, _, a, b, col, lum = q
                m = mat(col, lum); v = [T(np.array([(a, b)[i][0], (a, b)[j][1], (a, b)[l][2]])) for i in (0, 1) for j in (0, 1) for l in (0, 1)]
                def pave(v=v, m=m):
                    s.groupe()
                    for f in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
                        s.quad(*[v[i] for i in f], m)
                    for i, j in ((2, 6), (0, 2), (4, 6), (3, 7), (6, 7), (2, 3)):
                        s.cone(v[i], v[j], .9, .9, m)
                L.append(pave); surf.setdefault(nom, []).append(((a + b) / 2, (b - a) / 2))
            else:
                _, _, n, col, lum, haut = q
                m = mat(col, lum); S = surf.get(nom, []); po = np.array([x[1].mean() ** 2 for x in S]); po = po / po.sum()
                for i in range(int(n * (.8 if lum else 1.2))):
                    c, r = S[rg.choice(len(S), p=po)]; d = rg.normal(0, 1, 3); d /= np.linalg.norm(d); d[1] = abs(d[1]) if rg.random() < .6 else d[1]
                    p = c + d * r * 1.0
                    if haut is None or p[1] > haut:
                        L.append(lambda q0=T(p), m=m, g=rg.uniform(1.0, 1.9): s.groupe().boule(q0, g, m))
        s.mats = mats; s.noms = list(mats)
        for f in L:
            f()
        return s


decor.Modele = Sculpt; creatures.Modele = Sculpt


def rend(n, dst=None):
    m, w, h = decor.DECOR[n]()
    w, h = int(w * E) + 40, int(h * E) + 40
    s = m.scene()
    if n.startswith('lumignon'):  # chapeaux : le dessous s'ouvre
        s.p = [(q[0], q[1] + (0, q[3][1] * .25, 0), q[2], q[3] * (1, .74, 1), q[4], q[5]) if q[0] == 'e' and q[3][0] > 9 else q for q in s.p]
    im = s.rendu(w, h, 0, sol=16); b = im.getbbox()
    r = im.info['relief'].crop(b); im = im.crop(b); im.info['relief'] = r; range_image(im, f'{dst or sys.argv[1]}/decor_{n}_hd.png')
    return n, [b[2] - b[0], b[3] - b[1], w // 2 - b[0], h - 16 - b[1]]


_SYL = None


def sylv(arg):
    global _SYL
    if _SYL is None:
        _SYL = creatures.sylvarche()
    an, i = arg; _, m, w, h, A = _SYL
    return (an, i, 0), m.scene(A[an][i]).rendu(int(w * E) + 20, int(h * E) + 20, 0, sol=int(16 * E) + 6)


def sol_hd(i, T=None, dst=None):
    """Même tracé que le sol actuel, redessiné deux fois plus fin : contours lissés, brins d'herbe, pierres ombrées."""
    im, mt = decor.nu(i, T, True); im = im.astype(float); dst = dst or sys.argv[1]
    def double(a):  # Scale2x : double la taille en gardant des bords nets
        p = np.pad(a, ((1, 1), (1, 1), (0, 0)), 'edge'); c = p[1:-1, 1:-1]; n, s_, o, e = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
        eq = lambda u, v: (u == v).all(-1, keepdims=True); out = np.repeat(np.repeat(a, 2, 0), 2, 1)
        g = ~eq(n, s_) & ~eq(o, e)
        out[::2, ::2] = np.where(g & eq(o, n), o, c); out[::2, 1::2] = np.where(g & eq(n, e), e, c)
        out[1::2, ::2] = np.where(g & eq(o, s_), o, c); out[1::2, 1::2] = np.where(g & eq(s_, e), e, c)
        return out
    a = double(im); H, W = a.shape[:2]; rg = np.random.default_rng(300 + i)
    vert = (a[..., 1] > a[..., 0] * 1.12) & (a[..., 1] > 62); terre = (a[..., 0] >= a[..., 1]) & (a[..., 0] > 52) & (a[..., 0] < 130)
    if T:  # autres régions : l'herbe et la terre viennent du tracé, pas des couleurs
        terre = np.repeat(np.repeat(mt, 2, 0), 2, 1) & (a.sum(-1) > 70); vert = ~terre & (a.sum(-1) > 70) if not T.get('dalles') else terre & False
    b = a.copy()
    def coul(y, x, k, t):
        b[y, x] = np.clip(a[y, x] * k + t, 0, 255)
    ys, xs = np.nonzero(vert)
    for j in (rg.choice(len(ys), T.get('brins', 15000) if T else 15000, replace=False) if len(ys) > 15000 else ()):  # brins : pied sombre, pointe claire, courbés
        y, x = ys[j], xs[j]; n = int(rg.integers(3, 7)); c = int(rg.integers(-1, 2)); k = rg.uniform(.9, 1.25)
        for q in range(n):
            yy, xx = y - q, x + (c if q > n // 2 else 0)
            if 0 <= yy < H and 0 <= xx < W:
                coul(yy, xx, (.62 if q == 0 else .86 + .34 * q / n) * k, np.array([4, 8, 0]) * (q / n))
    ys, xs = np.nonzero(terre)
    for j in (rg.choice(len(ys), 5200, replace=False) if len(ys) > 5200 else ()):  # grains et craquelures de la terre
        y, x = ys[j], xs[j]
        if rg.random() < .3 and 2 < y < H - 4 and 2 < x < W - 6:
            r = int(rg.integers(2, 5)); t = rg.uniform(.9, 1.15)
            for q in range(r + 1):
                coul(y, x + q, 1.42 * t, 6)
                coul(y + 1, x + q, 1.12 * t, 2)
                coul(y + 2, x + q, .58, 0)
        else:
            for q in range(int(rg.integers(2, 6))):
                yy, xx = min(H - 1, y + (q // 2) * int(rg.integers(0, 2))), min(W - 1, x + q)
                coul(yy, xx, rg.choice([.74, 1.2]), 0)
    # Rebord du gazon au-dessus de la terre : une ombre nette, puis des brins qui débordent.
    bord = terre & np.roll(vert, 1, 0)
    for q, k in ((0, .5), (1, .66), (2, .82)):
        m = np.roll(bord, q, 0) & terre; b[m] = b[m] * k
    yb, xb = np.nonzero(bord)
    for j in range(0, len(yb), 3):
        for q in range(int(rg.integers(1, 5))):
            if yb[j] + q < H:
                b[yb[j] + q, xb[j]] = a[max(0, yb[j] - 2), xb[j]] * (1.12 - .1 * q)
    if T and T.get('entier'):
        l = np.zeros((H, W, 4))
    else:
        b, l, _, _ = fractures.creuse(b, i, i == 3 or bool(T and T.get('boss')))
    if T and 'lueur' in T:
        l = T['lueur'](l)
    Image.fromarray(np.clip(b, 0, 255).astype(np.uint8)).quantize(256, dither=0).save(f'{dst}/sol_{i}_hd.png', optimize=True)
    Image.fromarray(l.astype(np.uint8)).quantize(256).save(f'{dst}/sol_{i}_lueur_hd.png', optimize=True)
    if T:  # petite version de la lueur : sert à savoir où sont les Fractures
        Image.fromarray(l[::2, ::2].astype(np.uint8)).save(f'{dst}/sol_{i}_lueur.png', optimize=True)
        Image.fromarray(np.uint8(np.repeat((mt * 255)[..., None], 3, 2))).save(f'{dst}/sol_{i}_masque.png')
    return i


if __name__ == '__main__':
    dst = sys.argv[1]
    with ProcessPoolExecutor(4) as ex:
        so = [ex.submit(sol_hd, i) for i in range(4)]
        A = creatures.sylvarche()[4]
        im = dict(ex.map(sylv, [(an, i) for an in A for i in range(len(A[an]))]))
        meta = dict(ex.map(rend, decor.DECOR))
        [x.result() for x in so]
    k = next(iter(im.values())); sl = int(16 * E) + 6
    pl, pos = atlas({c: (v, v.width // 2, v.height - sl) for c, v in im.items()}, 2048)
    range_image(pl, f'{dst}/sylvarche_hd.png')
    json.dump({'dirs': 1, 'anims': {an: [0, len(l)] for an, l in A.items()}, 'images': {an: [[pos[(an, i, 0)]] for i in range(len(l))] for an, l in A.items()}}, open(f'{dst}/sylvarche_hd.json', 'w'), separators=(',', ':'))
    json.dump(meta, open(f'{dst}/decor_hd.json', 'w'))
    print(pl.size, len(meta))
