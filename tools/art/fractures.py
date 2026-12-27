"""Les Fractures : le sol fendu par le temps. Bords cassés, paroi de terre visible au nord, lumière au fond, terre arrachée autour.
trace(i, boss) donne les ouvertures (polygones, en unités du sol 880 x 600) ; peint(img, traits, e) les creuse dans un sol
dessiné e fois plus fin et rend la lumière à part (r, v, b, a)."""
import numpy as np
from PIL import Image, ImageDraw

W, H = 880, 600
RX, RY = 292, 178
PENTE = .72  # le sol est vu de biais


def trace(i, boss):
    rg = np.random.default_rng(700 + i)
    ouvert, fins, fils = [], [], [] # vides, craquelures sèches, éclair du fond

    def fente(x, y, a, l, w, naissance=.25, rang=0):
        """Ligne brisée : chaque pan repart de l'autre côté de la direction générale ; large au milieu, fermée aux bouts."""
        pts, s, c, long_ = [(x, y)], [0.], rg.choice([-1, 1]), 0.
        while long_ < l:
            p = rg.uniform(9, 24) * (1 if rang == 0 else .7); b = a + c * rg.uniform(.25, .95); c = -c if rg.random() < .82 else c
            x, y = x + np.cos(b) * p, y + np.sin(b) * p * PENTE; long_ += p; pts.append((x, y)); s.append(long_); a += rg.uniform(-.13, .13)
        pts, s = np.array(pts), np.array(s) / long_
        larg = w * np.clip(np.minimum((s + .02) / naissance, (1 - s) / (1 - naissance)), 0, 1) ** .7 * rg.uniform(.55, 1.25, len(s)); larg[-1] = 0
        t = np.gradient(pts, axis=0); n = np.stack([-t[:, 1], t[:, 0]], -1); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
        k = rg.uniform(.3, .7, len(s))[:, None]; g, d = pts + n * larg[:, None] * k, pts - n * larg[:, None] * (1 - k)
        for j in range(len(pts) - 1):  # éclats : chaque bord casse entre deux sommets
            q = [g[j]]; m = (g[j] + g[j + 1]) / 2 + n[j] * rg.uniform(-.28, .3) * (larg[j] + larg[j + 1]) / 2; q += [m, g[j + 1], d[j + 1]]
            m = (d[j] + d[j + 1]) / 2 - n[j] * rg.uniform(-.28, .3) * (larg[j] + larg[j + 1]) / 2; q += [m, d[j]]
            ouvert.append(np.array(q))
        c = (g + d) / 2 + n * (larg * rg.uniform(-.14, .14, len(s)))[:, None] + np.stack([0 * larg, larg * .10], -1)
        fils.extend((c[j], c[j + 1], min(larg[j], larg[j + 1]) if j else larg[1] * .6) for j in range(len(pts) - 1))
        nb = [2 if rang == 0 else 0, 0] # peu de branches : trop nombreuses, on croirait des racines
        for j in range(1, len(pts) - 1):
            v = np.arctan2((pts[j] - pts[j - 1])[1] / PENTE, (pts[j] - pts[j - 1])[0])  # la fente se prolonge tout droit là où elle tourne
            if rang < 2 and larg[j] > 1.6 and nb[0] > 0 and j - nb[1] > 1 and rg.random() < .3: nb[:] = [nb[0] - 1, j]; fente(*pts[j], v + rg.uniform(-.2, .2), l * rg.uniform(.16, .3), larg[j] * .62, .04, rang + 1)
            elif rg.random() < .42:  # craquelure sèche, sans lumière
                u, z = pts[j].copy(), [pts[j].copy()]
                for _ in range(rg.integers(1, 4)):
                    b = v + rg.uniform(-.7, .7); u = u + np.array([np.cos(b), np.sin(b) * PENTE]) * rg.uniform(5, 12); z.append(u.copy())
                fins.append(np.array(z))
    if boss:
        for k in range(7):
            t = k / 7 * 6.283 + .35 + rg.uniform(-.12, .12)
            fente(W / 2 + 62 * np.cos(t), H / 2 - 92 + 40 * np.sin(t), t, rg.uniform(165, 225), 9.5, .16)
    else:
        for k in range(3):
            t = rg.uniform(0, 6.283) if k == 0 else t + 2.09 + rg.uniform(-.45, .45); r = rg.uniform(.5, .74)
            fente(W / 2 + RX * r * np.cos(t), H / 2 + RY * r * np.sin(t), t + rg.choice([-1, 1]) * rg.uniform(1., 1.9), rg.uniform(150, 215), 11.5, .45)
    return ouvert, fins, fils


def _flou(a, r):
    for ax in (0, 1):
        for _ in range(3):
            a = sum(np.roll(a, k, ax) for k in range(-r, r + 1)) / (2 * r + 1)
    return a


def _hexa(c):
    return np.array([int(c[k:k + 2], 16) for k in (0, 2, 4)], float)


def peint(img, traits, e, graine=0):
    ouvert, fins, fils = traits; h, w = img.shape[:2]; rg = np.random.default_rng(graine); img = img.astype(float).copy()
    m = Image.new('1', (w, h)); d = ImageDraw.Draw(m)
    for q in ouvert: d.polygon([tuple(p) for p in q * e], fill=1)
    m = np.array(m); f = Image.new('1', (w, h)); d = ImageDraw.Draw(f)
    for q in fins: d.line([tuple(p) for p in q * e], fill=1, width=1)
    f = np.array(f) & ~m
    # Terre arrachée autour : le gazon s'arrête avant le vide, par mottes.
    petit = rg.uniform(0, 1, (h // (3 * e) + 1, w // (3 * e) + 1)); g = np.kron(petit, np.ones((3 * e, 3 * e)))[:h, :w] * .6 + np.kron(rg.uniform(0, 1, (h // e + 1, w // e + 1)), np.ones((e, e)))[:h, :w] * .4
    pres = _flou(m.astype(float), 3 * e); nu = (pres > .035 + .12 * g) & ~m
    terre = np.array([_hexa(c) for c in ('2a2430', '3a3038', '4c3f42', '61504c')]); k = np.clip((g * 2.6 + (1 - np.clip(pres * 2.2, 0, 1)) * 1.6).astype(int), 0, 3)
    img[nu] = terre[k[nu]]
    lisiere = nu & ~np.roll(nu | m, 1, 0); img[lisiere] *= .55
    # Lèvres : celle du nord prend la lumière, celle du sud tombe à pic.
    for q in range(1, e + 1):
        a = np.roll(m, -q, 0) & ~m; img[a] = _hexa('8a7468') if q == 1 else _hexa('6a5852')
        a = np.roll(m, q, 0) & ~m; img[a] = _hexa('1a1420') if q > 1 else _hexa('76606a')
    img[f] *= .38; a = np.roll(f, 1, 0) & ~f & ~m; img[a] = np.minimum(255, img[a] * 1.22)
    # Dedans : la paroi nord d'abord, puis le vide.
    prof = np.zeros((h, w)); c = np.zeros(w)
    for y in range(h):
        c = np.where(m[y], c + 1, 0); prof[y] = c
    bas = np.zeros((h, w)); c = np.zeros(w)
    for y in range(h - 1, -1, -1):
        c = np.where(m[y], c + 1, 0); bas[y] = c
    haut = prof + bas - 1; mur = np.minimum(4.2 * e, np.maximum(1, haut * .55)); z = np.clip(prof / np.maximum(mur, 1), 0, 9)
    strie = np.kron(rg.uniform(.72, 1.2, (h // (2 * e) + 1, w // (2 * e) + 1)), np.ones((2 * e, 2 * e)))[:h, :w]
    paroi = m & (z <= 1); vide = m & (z > 1)
    img[paroi] = ((_hexa('7a5e52') * (1 - z[..., None]) + _hexa('2a1a30') * z[..., None]) * strie[..., None])[paroi]
    img[vide] = _hexa('0a0514')
    # Lumière : un éclair figé court tout au fond du noir ; le reste du vide reste sombre, la paroi à peine teintée.
    trait = Image.new('L', (w, h)); d = ImageDraw.Draw(trait)
    for a, b, l in fils:
        if l > .5: d.line([tuple(a * e), tuple(b * e)], fill=255, width=max(1, int(round(l * e * .17))))
    vif = (np.array(trait) > 0) & m; lueur = np.clip(_flou(vif.astype(float), e) * 1.9, 0, 1) * m
    halo = np.minimum(.4, _flou(m.astype(float), 4 * e) ** 1.35 * .95); halo = np.floor(halo * 40 + np.array([[.1, .6], [.85, .35]])[np.arange(h)[:, None] % 2, np.arange(w)[None] % 2]) / 40
    lum = np.zeros((h, w, 4)); lum[..., :3] = _hexa('8a44e8'); lum[..., 3] = halo * 255
    c = _hexa('8a3cf0') * (np.round(lueur * 6) / 6)[..., None] ** 1.3 + _hexa('1c0a38'); c[vif] = _hexa('ffd0ff')
    img[m] = np.minimum(255, img + _hexa('5a1ea8') * (np.round(lueur * 6) / 6)[..., None] ** 1.6)[m]; img[vif] = _hexa('d88cff')
    lum[m] = np.concatenate([c, np.full((h, w, 1), 255.)], -1)[m]
    # Éclats de roche restés au bord.
    ys, xs = np.nonzero(nu & (pres > .12))
    for j in rg.choice(len(ys), min(len(ys), 46), replace=False):
        y, x, t = ys[j], xs[j], int(rg.integers(1, 3)) * e
        for q in range(t):
            for u in range(-t, t + 1 - q % 2):
                if 0 <= y - q < h and 0 <= x + u < w and not m[y - q, x + u] and abs(u) + q <= t: img[y - q, x + u] = _hexa('9a8a84') if q >= t - 1 else _hexa('5c4e52')
        yy = min(h - 1, y + 1); img[yy, max(0, x - t):x + t] *= .6
    return img, lum, m
