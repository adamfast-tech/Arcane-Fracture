"""Les Fractures : le sol brisé par le temps, sculpté en volume puis vu de biais comme le reste du décor. Le sol casse en plaques
(cellules) ; celles de l'axe sont tombées, leurs voisines se soulèvent ou glissent ; au fond coule la lumière arcanique.
creuse(img, i, boss) : img est le sol fin (1760 x 1200) ; rend le sol, sa lumière (r, v, b, a), le vide et les pentes."""
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

W, H = 1760, 1200
RX, RY = 584, 356
PENTE = .72  # le sol est vu de biais : une longueur nord-sud paraît plus courte
FOND = 13.  # profondeur de la lumière sous le sol
hx = lambda s: np.array([[int(c[k:k + 2], 16) for k in (0, 2, 4)] for c in s.split()], float)
PLASMA = hx('160a34 2c1266 5222a6 7f3ce4 a968fc d8a4ff fff0ff')
NUIT = hx('0e0622 1a0b44 32177a 4c22a4 6a34cc 8450e4 9c6cf4')  # la même, éteinte
ROCHE = hx('1a1830 2a2844 40405e 5c5e7c 7c809c')  # la pierre des rochers du bois
HUMUS = hx('2a2434 3a3040 4c4048 60504c 786454')  # la terre des sentiers
TRAME = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47


def bruit(rg, x, y, pas):
    """Bruit lisse, lu à des coordonnées quelconques."""
    g = rg.uniform(0, 1, (64, 64)); return map_coordinates(g, [np.asarray(y) / pas % 64, np.asarray(x) / pas % 64], order=1, mode='grid-wrap')


def nuage(rg, x, y, pas, n=3):
    return sum(bruit(rg, x, y, pas / 2 ** k) * .5 ** k for k in range(n)) / sum(.5 ** k for k in range(n))


LIBRES = ((440, 446), (440, 300), (440, 182), (348, 182), (532, 182))  # départ du héros, récompense, portails (unités du jeu)


def trace(i, boss):
    """Axes des Fractures : (points, largeurs), en coordonnées redressées (y / PENTE). Dans une salle, aucun ne passe sous un point LIBRE."""
    for g in range(400):
        axes = _essai(np.random.default_rng(900 + i + 10 * g), boss)
        P = np.concatenate([a[0] for a in axes]); L = np.concatenate([a[1] for a in axes])
        if boss or all((np.hypot(P[:, 0] - x * 2, P[:, 1] - y * 2 / PENTE) - L / 2).min() > 44 for x, y in LIBRES):
            return axes
    raise RuntimeError(f'sol {i} : aucun tracé ne laisse les points libres')


def _essai(rg, boss):
    axes = []

    def axe(x, y, a, l, w, naissance, branches):
        n = int(l / 4); s = np.linspace(0, 1, n); f = rg.uniform(0, 6.3, 3)
        cap = a + .50 * np.sin(s * 5.2 + f[0]) + .34 * np.sin(s * 12.6 + f[1]) + .2 * np.sin(s * 27 + f[2])
        p = np.stack([x + np.cumsum(np.cos(cap)) * 4, y / PENTE + np.cumsum(np.sin(cap)) * 4], -1)
        larg = w * np.clip(np.minimum((s + .03) / naissance, (1 - s) / (1 - naissance)), 0, 1) ** .75 * (.72 + .5 * nuage(rg, s * l, s * 0 + 7, 46, 2))
        axes.append((p, larg)); cote = rg.choice([-1, 1])
        for b in range(branches):
            j = int(n * (rg.uniform(.28, .45) + b * .26)); cote = -cote
            axe(p[j][0], p[j][1] * PENTE, cap[j] + cote * rg.uniform(.7, 1.15), l * rg.uniform(.2, .32), larg[j] * .62, .04, 0)
    if boss:
        for k in range(6):
            t = k / 6 * 6.283 + .52 + rg.uniform(-.1, .1); axe(W / 2 + 128 * np.cos(t), H / 2 - 176 + 84 * np.sin(t), t, rg.uniform(320, 410), 22, .2, 1)
    else:
        t = rg.uniform(0, 6.283)
        for k, (l, w, b) in enumerate(((430, 31, 2), (300, 24, 1))):
            t += 3.14 * k + rg.uniform(-.5, .5); r = rg.uniform(.55, .72); v = t + rg.choice([-1, 1]) * rg.uniform(1.2, 1.9)
            axe(W / 2 + RX * r * np.cos(t) - np.cos(v) * l * .45, H / 2 + RY * r * np.sin(t) - np.sin(v) * l * .45 * PENTE, v, l, w, .45, b)
    return axes


def creuse(img, i, boss):
    rg = np.random.default_rng(40 + i); img = img.astype(float); axes = trace(i, boss)
    P = np.concatenate([a[0] for a in axes]); L = np.concatenate([a[1] for a in axes])
    yy, xx = np.mgrid[0:H, 0:W].astype(float); X = xx.ravel(); Y = yy.ravel() / PENTE
    X, Y = X + (nuage(rg, X, Y, 26) - .5) * 11, Y + (nuage(rg, X, Y, 26) - .5) * 11  # cassures irrégulières
    arbre = cKDTree(P); d, j = arbre.query(np.stack([X, Y], -1), distance_upper_bound=100); loin = ~np.isfinite(d); j[loin] = 0; w = np.where(loin, 0, L[j])
    # Plaques : petites contre la faille, plus grandes ensuite.
    g = []
    for pas, a, b in ((17, -99, 7), (30, 7, 34), (44, 34, 90)):
        gy, gx = np.mgrid[0:H / PENTE:pas, 0:W:pas]; q = np.stack([gx.ravel(), gy.ravel()], -1) + rg.uniform(-.46, .46, (gx.size, 2)) * pas
        e, k = arbre.query(q); r = e - L[k] / 2; g.append(q[(r >= a) & (r < b)])
    G = np.concatenate(g); e, k = arbre.query(G); rel = e - L[k] / 2; vers = P[k] - G; vers /= np.linalg.norm(vers, axis=1)[:, None] + 1e-6
    ok = np.nonzero(~loin)[0]; dd, id_ = cKDTree(G).query(np.stack([X[ok], Y[ok]], -1), k=2)
    sep = np.linalg.norm(G[id_[:, 0]] - G[id_[:, 1]], axis=1); joint = (dd[:, 1] ** 2 - dd[:, 0] ** 2) / (2 * sep + 1e-6); c = id_[:, 0]
    tombe = (rel < 0) & (L[k] > 5); eboulis = tombe & (rg.random(len(G)) < .13); force = np.clip((np.clip(1 - rel / 46, 0, 1) * np.clip(L[k] / 15, .3, 1) - .22) / .78, 0, 1)
    pousse = np.where(rg.random(len(G)) < .62, rg.uniform(1.5, 7, len(G)), rg.uniform(-6, -1, len(G))) * force; bascule = rg.uniform(-.05, .26, len(G)) * force; travers = rg.uniform(-.13, .13, len(G)) * force
    z = np.zeros(W * H); px, py = X[ok] - G[c, 0], Y[ok] - G[c, 1]; av = px * vers[c, 0] + py * vers[c, 1]; ct = -px * vers[c, 1] + py * vers[c, 0]
    zz = pousse[c] + bascule[c] * av + travers[c] * ct
    hasard = (np.sin(np.minimum(id_[:, 0], id_[:, 1]) * 12.9898 + np.maximum(id_[:, 0], id_[:, 1]) * 78.233) * 43758.5453) % 1
    fente = joint < .5 + 1.7 * force[c]; zz = np.where(fente & (force[c] > .02), np.minimum(zz, 0) - 5.5 * force[c], zz)
    rainure = np.zeros(W * H, bool); rainure[ok] = fente & (force[c] > .02); rainure = rainure.reshape(H, W)
    cheveu = np.zeros(W * H, bool); cheveu[ok] = (joint < .62) & (force[c] <= .02) & (hasard < .42) & (rel[c] < 62); cheveu = cheveu.reshape(H, W)  # fines craquelures, au loin
    fil = d[ok] < np.maximum(w[ok] * .2, np.where(w[ok] > 1.2, 1.1, 0))  # l'axe reste ouvert même là où aucune plaque n'est tombée
    trou = (tombe[c] | fil); zz = np.where(trou, -FOND, zz); zz = np.where(eboulis[c] & ~fil & (joint > 1.2), -FOND * .42 + .12 * av, zz)
    z[ok] = zz; z = z.reshape(H, W); cel = np.full(W * H, -1); cel[ok] = c; cel = cel.reshape(H, W); F = np.zeros(W * H); F[ok] = force[c]; F = F.reshape(H, W)
    T = np.zeros(W * H, bool); T[ok] = trou & ~(eboulis[c] & ~fil & (joint > 1.2)); T = T.reshape(H, W); pp = np.zeros((2, W * H)); pp[0, ok] = bascule[c] * vers[c, 0] - travers[c] * vers[c, 1]; pp[1, ok] = bascule[c] * vers[c, 1] + travers[c] * vers[c, 0]; pp = pp.reshape(2, H, W)
    # Vue de biais : du fond vers l'avant, chaque point couvre ceux qu'il cache.
    src = np.tile(np.arange(H)[:, None], (1, W)); zv = np.zeros((H, W)); mur = np.zeros((H, W), bool); cols = np.arange(W)
    chute = np.zeros((H, W), bool); chute[:-1] = z[:-1] - z[1:] > 1.7  # vraie cassure, pas simple pente
    haut_ = np.rint(np.arange(H)[:, None] - z).astype(int)
    for y in range(H):
        a = haut_[y]; b = haut_[y + 1] if y + 1 < H else a + 1; n = np.maximum(1, b - a)
        for q in range(int(n.max())):
            s = (q < n) & (a + q >= 0) & (a + q < H); r = (a + q)[s]; co = cols[s]; src[r, co] = y; zv[r, co] = z[y, s] - q; mur[r, co] = q > 0 and (chute[y, s] if y + 1 < H else False)
    ix = (src, np.tile(cols, (H, 1))); top = ~mur & ~T[ix]; vide = ~mur & T[ix]; Fv, cv = F[ix], cel[ix]
    tr = TRAME[yy.astype(int) % 4, xx.astype(int) % 4]
    def ton(gamme, v):
        return gamme[np.clip(np.floor(v * len(gamme) + tr * .55), 0, len(gamme) - 1).astype(int)]
    out = img[ix].copy()
    # Dessus des plaques : le sol d'origine, éclairé selon son inclinaison, desséché près du vide.
    n = np.stack([-pp[0][ix], -pp[1][ix], np.ones((H, W))], -1); n /= np.linalg.norm(n, axis=-1)[..., None]; eclat = (n @ np.array([-.46, -.62, .63])) / .63
    terreux = ton(HUMUS, np.clip(.45 + .5 * (nuage(rg, xx, src, 9) - .3), 0, 1)); sec = (Fv * 1.25 + (nuage(rg, xx, src, 7, 2) - .5) * .9 > .62) & top
    out = np.where(sec[..., None], terreux, out); out = np.where((top & (Fv > 0))[..., None], out * np.clip(1 + (eclat - 1) * 1.35, .72, 1.45)[..., None], out)
    creux = top & rainure[ix]; out[creux] *= .42
    out[cheveu[ix] & top] *= .55
    # Tranches : humus, puis roche en strates, léchée par la lumière d'en bas.
    bord = np.zeros((H, W)); cpt = np.zeros(W)
    for y in range(H): cpt = np.where(mur[y], cpt + 1, 0); bord[y] = cpt
    gros = nuage(rg, xx, zv * 2.2 + src * .02, 7, 2); st = nuage(rg, xx * .25, zv * 3 + 90, 6, 2); lum0 = np.exp(-np.maximum(zv + FOND, 0) / 3.6)
    humus = ton(HUMUS, np.clip(.8 - bord * .11 + (gros - .5) * .6, 0, .99)); roche = ton(ROCHE, np.clip(.62 + (gros - .5) * .9 + (st - .5) * .7 - np.clip(-zv, 0, FOND) / FOND * .42, 0, .99))
    pr = np.where((bord <= 3 + 3 * gros)[..., None], humus, roche); out = np.where(mur[..., None], pr, out)
    # Le fond : lumière qui coule le long de l'axe, plus vive au milieu.
    dv = np.where(loin, 99, d).reshape(H, W)[ix]; wv = np.maximum(w.reshape(H, W)[ix], 1); flux = 1 - np.abs(2 * nuage(rg, xx + 9 * nuage(rg, xx, src, 30), src * 1.5, 19) - 1)
    pl = np.clip(.84 - dv / (wv * .62 + 3) + (flux - .62) * 1.25, 0, .999); plasma = ton(PLASMA, pl)
    out[vide] = ton(NUIT, pl)[vide]
    # Arêtes : lumière sur le bord des plaques, contour sombre au pied, lèvre sud presque noire.
    sous = np.roll(mur | vide, -1, 0) & top; out[sous] = np.minimum(255, out[sous] * 1.42 + 14); pied = np.roll(mur, 1, 0) & top; out[pied] *= .5
    vert = (out[..., 1] > out[..., 0] * 1.12) & top  # l'herbe déborde de la cassure
    for y, x in zip(*np.nonzero(sous & vert)):
        q = int(rg.integers(-2, 5))
        for t in range(1, q + 1):
            if y + t < H and mur[y + t, x]: out[y + t, x] = out[max(0, y - 2), x] * (1.12 - .13 * t)
    sud = np.roll(mur | vide, 1, 0) & top & ~pied; out[sud] = out[sud] * .5 + PLASMA[2] * .16
    # Lumière à part : le jeu la fait respirer, et l'embrase.
    ouvert = (mur | vide) & (T | np.roll(T, 6, 0) | np.roll(T, 11, 0)); halo = np.minimum(.42, gaussian_filter(ouvert.astype(float), 9) ** 1.3 * .55); halo = np.floor(halo * 36 + .5 + tr) / 36
    lum = np.zeros((H, W, 4)); lum[..., :3] = hx('8a44e8')[0]; lum[..., 3] = np.clip(halo, 0, 1) * 255
    lum[vide] = np.concatenate([plasma, np.full((H, W, 1), 255.)], -1)[vide]
    lp = np.floor(lum0 * 7 + .5 + tr) / 7; m = mur & ouvert; lum[m] = np.concatenate([hx('7a34e0')[0] * np.clip(lp * .72 - .06, 0, 1)[..., None], np.full((H, W, 1), 245.)], -1)[m]
    pente = np.stack([pp[0][ix], pp[1][ix]]) * top
    return np.clip(out, 0, 255), np.clip(lum, 0, 255), ouvert, pente
