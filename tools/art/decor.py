"""Décor du Bois des Lucioles fracturé : arbres, pierres, portail, sols. Usage : python3 decor.py <dossier>"""
import json, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from vox import Modele, hexa, OUTLINE

EC, EF, ECL = '5a3f33', '41292a', '7a5a42'


def arbre(g, h, r, tons, luit=None):
    def f():
        m = Modele((int(r * 3.4), h + int(r * 2) + 6, int(r * 3.4)), g)
        rg = np.random.default_rng(g)
        m.part('t').ligne([(0, 0, 0), (rg.uniform(-2, 2), h * .5, 0), (0, h, 0)], r * .24, r * .17, EC, var=.1)
        for i in range(7):
            t = i / 7 * 6.283 + g
            m.ligne([(2 * np.cos(t), 7, 2 * np.sin(t)), (r * .34 * np.cos(t), 2, r * .34 * np.sin(t)), (r * .55 * np.cos(t + .2), 0, r * .55 * np.sin(t + .2))], r * .11, .8, EF if i % 2 else EC)
        m.part('f')
        for i in range(9):
            t = i * 2.4
            q = .62 * r * (i / 9) ** .5
            m.boule((q * np.cos(t), h + r * .25 + (9 - i) * r * .085 + rg.uniform(-2, 2), q * np.sin(t)), (r * rg.uniform(.5, .68), r * rg.uniform(.4, .5), r * rg.uniform(.5, .62)), tons[i % len(tons)], rugueux=.45, pas=4, var=.1)
        m.points(int(r * 3), tons[-1])
        if luit:
            m.points(int(r * 1.6), luit, True)
        return m, int(r * 3.4), h + int(r * 2) + 8
    return f


def sapin(g, h, r):
    def f():
        m = Modele((r * 3, h + 10, r * 3), g)
        m.part('t').tige((0, 0, 0), (0, h * .5, 0), 4, 3, EF)
        m.part('f')
        for i in range(5):
            y = h * (.2 + i * .16)
            for k in range(6):
                rr = r * (1 - i * .17)
                m.tige((0, y + 9, 0), (rr * np.cos(k * 1.047 + i), y - 2, rr * np.sin(k * 1.047 + i)), 5 - i * .6, 1.6, ('1d4438', '26543f', '1a3c36')[(k + i) % 3], var=.1)
        m.tige((0, h * .8, 0), (0, h, 0), 3, .6, '26543f')
        return m, r * 3, h + 14
    return f


def souche():
    m = Modele((40, 30, 40), 21)
    m.part('t').tige((0, 0, 0), (0, 11, 0), 9, 7.5, EC).boule((0, 12, 0), (6.6, 1.6, 6.6), 'c8a070').boule((0, 12.6, 0), (3.6, 1.6, 3.6), 'a07c50', peindre=True)
    for i in range(6):
        m.tige((6 * np.cos(i), 4, 6 * np.sin(i)), (13 * np.cos(i), 0, 13 * np.sin(i)), 3, 1, EF)
    m.boule((-7, 9, -5), (4, 3, 3), '4f8a4a')
    return m, 40, 28


def rocher(g, k):
    def f():
        m = Modele((int(44 * k), int(36 * k), int(40 * k)), g)
        m.part('t').boule((0, 6 * k, 0), (13 * k, 11 * k, 10 * k), '6a7080', rugueux=.5, pas=6).boule((8 * k, 3 * k, -4 * k), (7 * k, 6 * k, 6 * k), '5a6072', rugueux=.5, pas=5)
        m.boule((-3 * k, 14 * k, 0), (9 * k, 5 * k, 8 * k), '4f8a4a', peindre=True).boule((8 * k, 8 * k, -4 * k), (4 * k, 3 * k, 4 * k), '3f7a48', peindre=True)
        return m, int(44 * k), int(32 * k)
    return f


def lumignon(g, c1, c2):
    def f():
        m = Modele((40, 50, 40), g)
        for x, z, h, r in ((0, 0, 24, 10), (-9, -3, 13, 6), (9, -4, 9, 5)):
            m.part('p%d' % x).tige((x, 0, z), (x * .9, h, z), 2.6 * r / 10 + .6, 1.8 * r / 10 + .5, 'd8d0e0')
            m.part('c%d' % x).boule((x * .9, h, z), (r, r * .75, r), c1, True, .06)
            o = m.parts['c%d' % x][0]; o &= m.Y >= h - 1
            m.boule((x * .9 - r * .3, h + r * .5, z - r * .4), r * .35, c2, True, 0, peindre=True).boule((x * .9, h - 1, z), (r * .8, 1.2, r * .8), c2, True)
        return m, 40, 42
    return f


def stele(g):
    def f():
        m = Modele((30, 50, 24), g)
        m.part('t').bloc((-7, 0, -3), (7, 30, 3), '7a8092', var=.08).boule((0, 30, 0), (7.4, 6, 3.6), '7a8092').boule((-6, 2, -3), (5, 3, 4), '4f8a4a').boule((5, 32, 0), (4, 3, 4), '4f8a4a')
        m.creuse((9, 24, 0), (4, 5, 5))
        for p in ([(-3, 26, -3), (3, 26, -3), (0, 20, -3), (0, 14, -3)], [(-3, 11, -3), (3, 8, -3)]):
            m.ligne(p, .8, .8, '5ff0e0', lum=True, var=0, peindre=True)
        return m, 30, 42
    return f


def portail():
    m = Modele((90, 86, 40), 31)
    m.part('t')
    rg = np.random.default_rng(4)
    for s in (-1, 1):
        for i in range(5):
            y = i * 9
            m.bloc((s * 27 - 7 + rg.integers(-1, 2), y, -6), (s * 27 + 7 + rg.integers(-1, 2), y + 8, 6), ('7a8092', '6c7286', '858ba0')[i % 3], var=.08)
        m.bloc((s * 27 - 9, 0, -8), (s * 27 + 9, 5, 8), '6a7080')
    for i in range(9):
        t = np.pi * (i + .5) / 9
        c = (27 * np.cos(t), 44 + 25 * np.sin(t), 0)
        m.tige((c[0] * .82, 44 + 20 * np.sin(t), 0), (c[0] * 1.2, 44 + 31 * np.sin(t), 0), 5.4, 6, ('7a8092', '6c7286', '858ba0')[i % 3], var=.08)
        m.boule((c[0], c[1], -6), 1.9, '5ff0e0', True, 0)
    for s in (-1, 1):
        for y in (12, 22, 32):
            m.ligne([(s * 27 - 2, y, -7), (s * 27 + 2, y + 3, -7), (s * 27 - 1, y + 6, -7)], .8, .8, '5ff0e0', lum=True, var=0)
    m.boule((-30, 6, -7), (6, 4, 4), '4f8a4a').boule((24, 74, 0), (9, 4, 6), '4f8a4a').boule((-20, 72, -2), (7, 3, 6), '3f7a48')
    return m, 88, 90


def source():
    m = Modele((60, 40, 60), 32)
    m.part('t')
    for i in range(14):
        t = i / 14 * 6.283
        m.boule((20 * np.cos(t), 3, 16 * np.sin(t)), (5.4, 4 + (i % 3), 5), ('7a8092', '6c7286', '858ba0')[i % 3])
    m.boule((0, 3, 0), (18, 2, 14), '3fd6d0', True, .06).boule((-3, 4.4, -2), (9, 1.4, 6), 'a8fff4', True, .04)
    m.tige((0, 2, 8), (0, 22, 8), 4, 3, '7a8092').boule((0, 24, 8), 4.6, 'd8fff8', True, 0).boule((-16, 7, -6), (4, 3, 4), '4f8a4a')
    return m, 56, 44


def cristal():
    m = Modele((36, 44, 36), 33)
    m.part('t')
    for dx, dz, h, r in ((0, 0, 30, 6), (-7, 2, 18, 4), (7, 1, 21, 4), (2, -6, 13, 3.4)):
        m.tige((dx * .5, 0, dz * .5), (dx, h * .62, dz), r * .7, r, '9a5cf0', True, .06).tige((dx, h * .62, dz), (dx * 1.15, h, dz), r, .5, 'c79aff', True, .05)
        m.tige((dx - r * .4, 4, dz - r * .7), (dx - r * .3, h * .8, dz - r * .5), 1, .6, 'f2e2ff', True, 0)
    m.boule((0, 0, 0), (12, 3, 10), '5a6072')
    return m, 40, 42


def epine():
    m = Modele((36, 44, 30), 34)
    m.part('t').ligne([(0, -4, 0), (-3, 10, 0), (-1, 21, 0), (5, 31, 0)], 5, .6, EC, var=.1).ligne([(5, -4, -4), (8, 8, -4), (6, 17, -4)], 3, .5, EF)
    m.ligne([(-6, -4, -3), (-10, 6, -3), (-9, 13, -3)], 2.6, .5, ECL).ligne([(-3, 8, -5), (-2, 18, -4)], .8, .7, 'ff8af0', lum=True, var=0)
    return m, 36, 40


def buisson(g, c, fl):
    def f():
        m = Modele((40, 30, 36), g)
        m.part('t')
        for x, z, r in ((0, 0, 9), (-8, -2, 7), (8, -1, 7), (3, -6, 6)):
            m.boule((x, r * .7, z), (r, r * .85, r), c[int(abs(x)) % len(c)], rugueux=.5, pas=3, var=.12)
        m.points(12, fl, True)
        return m, 40, 26
    return f


DECOR = {
    'arbre_0': arbre(11, 34, 25, ['24543c', '2a5f40', '34724a']), 'arbre_1': arbre(12, 42, 29, ['1f4a3c', '28583f', '2f6a44'], 'ffe08a'),
    'arbre_2': arbre(14, 28, 21, ['3a2a5a', '4a3672', '5d478c'], 'e08aff'), 'sapin_0': sapin(15, 74, 24), 'sapin_1': sapin(16, 60, 20),
    'souche': souche, 'rocher_0': rocher(22, 1), 'rocher_1': rocher(23, .62), 'lumignon_0': lumignon(24, '46c8d8', 'c8fff8'),
    'lumignon_1': lumignon(25, 'b05cf0', 'f0c8ff'), 'stele': stele(26), 'portail': portail, 'source': source, 'cristal': cristal, 'epine': epine,
    'buisson_0': buisson(27, ['28583f', '34724a'], 'ffe08a'), 'buisson_1': buisson(28, ['3a2a5a', '34724a'], 'ff8af0'),
}


def rend(n):
    r = DECOR[n]()
    im = r[0].rendu(r[1], r[2], 0, {}, tangage=22, sol=6)
    b = im.getbbox()
    im = im.crop(b)
    ax, ay = r[1] // 2 - b[0], r[2] - 6 - b[1]
    im.save(f'{sys.argv[1]}/decor_{n}.png')
    return n, [im.width, im.height, ax, ay]


# ------------------------------------------------------------------ sols

def bruit2(w, h, pas, rg):
    g = rg.uniform(0, 1, (int(h / pas) + 3, int(w / pas) + 3))
    y, x = np.arange(h) / pas, np.arange(w) / pas
    iy, ix = y.astype(int), x.astype(int)
    fy, fx = (y - iy), (x - ix)
    fy, fx = (fy * fy * (3 - 2 * fy))[:, None], (fx * fx * (3 - 2 * fx))[None]
    return (g[np.ix_(iy, ix)] * (1 - fx) + g[np.ix_(iy, ix + 1)] * fx) * (1 - fy) + (g[np.ix_(iy + 1, ix)] * (1 - fx) + g[np.ix_(iy + 1, ix + 1)] * fx) * fy


def fbm(w, h, pas, rg, n=4):
    s, a, t = 0, 1, 0
    for i in range(n):
        s = s + a * bruit2(w, h, max(1.0, pas / 2 ** i), rg); t += a; a *= .5
    return s / t


HERBE = [hexa(c) for c in ('17303a', '1c3c3e', '234a42', '2c5a46', '386c4a', '4a8050')]
TERRE = [hexa(c) for c in ('2c2838', '3a3340', '4a4046', '5c4e4a', '6e5e52')]
W, H = 880, 600
RX, RY = 292, 178  # demi-axes du terrain praticable


def sol(i):
    rg = np.random.default_rng(100 + i)
    boss = i == 3
    yy, xx = np.mgrid[0:H, 0:W]
    dx, dy = (xx - W / 2) / RX, (yy - H / 2) / RY
    d = (np.abs(dx) ** 3.4 + np.abs(dy) ** 3.4) ** (1 / 3.4)  # 1 au bord du terrain
    trame = np.array([[0, 2], [3, 1]])[yy % 2, xx % 2] / 4 - .375
    n = fbm(W, H, 70, rg)
    fin = fbm(W, H, 9, rg, 3)
    v = (n - .5) * 5.4 + (fin - .5) * 3.2 + 3.0 - np.clip(d - .92, 0, 1) * 7 + trame * .55
    q = np.clip(np.round(v), 0, 5).astype(int)
    img = np.array(HERBE)[q]
    # Clairière de terre battue, sentiers.
    ch = fbm(W, H, 90, rg)
    if boss:
        t = 1.02 - np.sqrt(dx ** 2 + ((yy - H / 2 - 10) / RY) ** 2) + (ch - .5) * .5
    else:
        c = (ch - .5) * 1.1
        t = np.maximum(.30 - np.abs(dy + c + .1 * np.sin(xx / 60 + i)), .22 - np.abs(dx * 1.4 + c * 1.3 - .3 + .4 * i % .7))
    t = t + (fin - .5) * .34
    te = np.clip(np.round((fbm(W, H, 40, rg) - .5) * 4 + (fbm(W, H, 5, rg, 2) - .5) * 3 + 2.3 + trame * .5 - np.clip(d - .95, 0, 1) * 6), 0, 4).astype(int)
    m = t > .06
    img = np.where(m[..., None], np.array(TERRE)[te], img)
    bord = m & ~(np.roll(m, 1, 0))
    img[bord] = img[bord] * .72
    # Touffes, cailloux, feuilles, petites fleurs.
    def pose(motif, x, y, cols):
        for j, l in enumerate(motif):
            for k, ch_ in enumerate(l):
                if ch_ != '.' and 0 <= y + j < H and 0 <= x + k < W:
                    img[y + j, x + k] = hexa(cols[int(ch_)])
    touffes = [['1..1', '.12.', '.01.'], ['.1.1.', '1.12.', '.0110'], ['1.', '.1', '00']]
    for _ in range(1500):
        x, y = rg.integers(0, W - 6), rg.integers(0, H - 6)
        if m[y, x] and rg.random() < .8:
            if rg.random() < .35:
                pose([['.11.', '1221', '0110'], ['12', '01']][rg.integers(0, 2)], x, y, ['2c2838', '6a6a7a', '8a8c9c'])
            continue
        k = 1 if d[y, x] < .95 else 0
        pose(touffes[rg.integers(0, 3)], x, y, [['17303a', '234a42', '2c5a46'], ['1c3c3e', '4a8050', '68a05a']][k])
    for _ in range(150):
        x, y = rg.integers(20, W - 20), rg.integers(20, H - 20)
        if d[y, x] < .97 and not m[y, x]:
            c = [['c8fff8', '46c8d8'], ['ffd0f8', 'c85ce0'], ['fff0b0', 'e0a840']][rg.integers(0, 3)]
            pose(['.0.', '010', '.0.'] if rg.random() < .5 else ['0.', '10'], x, y, [c[0], c[1]])
    # Fractures : lignes brisées qui rayonnent, gravées dans le sol ; leur lumière est une image à part.
    glow = np.zeros((H, W)); creux = np.zeros((H, W), bool)
    def fissure(x, y, a, l, e):
        while l > 0 and e > .4:
            p = int(rg.integers(7, 16)); a2 = a + rg.uniform(-.75, .75)
            for s in np.arange(0, p, .5):
                X, Y = x + np.cos(a2) * s, y + np.sin(a2) * s * .72
                r = int(np.ceil(e))
                for v_ in range(-r, r + 1):
                    for u in range(-r - 1, r + 2):
                        ix, iy = int(X + u), int(Y + v_)
                        if 0 <= ix < W and 0 <= iy < H:
                            if u * u + v_ * v_ <= e * e: glow[iy, ix] = 1
                            if u * u + v_ * v_ <= (e + 1.2) ** 2: creux[iy, ix] = True
            x, y = x + np.cos(a2) * p, y + np.sin(a2) * p * .72
            l -= p; e *= .95; a += rg.uniform(-.2, .2)
            if rg.random() < .22 and l > 30:
                fissure(x, y, a2 + rg.choice([-1, 1]) * rg.uniform(.6, 1.2), l * .5, e * .7)
    if boss:
        for k in range(8):
            t0 = k / 8 * 6.283 + .3
            fissure(W / 2 + 40 * np.cos(t0), H / 2 - 95 + 26 * np.sin(t0), t0, 200, 2.0)
    else:
        for k in range(4):
            t0 = rg.uniform(0, 6.283)
            fissure(W / 2 + RX * .95 * np.cos(t0), H / 2 + RY * .95 * np.sin(t0), t0 + np.pi + rg.uniform(-.5, .5), 230, 1.9)
    img[creux] = img[creux] * .42
    img[glow > 0] = hexa('6a2a9a')
    flou = glow.copy()
    for _ in range(3):
        for r in range(1, 5):
            flou = (flou + np.roll(flou, r, 0) + np.roll(flou, -r, 0) + np.roll(flou, r, 1) + np.roll(flou, -r, 1)) / 5 if r < 4 else flou
    al = np.clip(glow * 1.0 + np.round(np.clip(flou * 3.2, 0, .5) * 6) / 6 * .8, 0, 1)
    lum = np.zeros((H, W, 4), np.uint8)
    lum[..., :3] = np.where(glow[..., None] > 0, hexa('f0a8ff'), hexa('9a4cf0')); lum[..., 3] = (al * 255).astype(np.uint8)
    # Lisière : la forêt s'enfonce dans le noir.
    k = np.clip((d - 1.02) / .42, 0, 1)
    k = np.round((k + trame * .12) * 7) / 7
    img = img * (1 - k[..., None] * .86) + hexa('0c1420') * (k[..., None] * .86)
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).quantize(96, dither=0).save(f'{sys.argv[1]}/sol_{i}.png')
    Image.fromarray(lum).save(f'{sys.argv[1]}/sol_{i}_lueur.png')
    return i


def tache(i):
    """Images simples d'effets : halo, ombre, étincelle."""
    y, x = np.mgrid[0:64, 0:64]
    d = np.hypot(x - 31.5, y - 31.5) / 31.5
    a = np.clip(1 - d, 0, 1) ** 1.8
    o = np.zeros((64, 64, 4), np.uint8); o[..., :3] = 255; o[..., 3] = (np.round(a * 14) / 14 * 255).astype(np.uint8)
    Image.fromarray(o).save(f'{sys.argv[1]}/halo.png')


if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex:
        b = [ex.submit(sol, i) for i in range(4)]
        meta = dict(ex.map(rend, DECOR))
        [x.result() for x in b]
    tache(0)
    json.dump(meta, open(f'{sys.argv[1]}/decor.json', 'w'))
    print(meta)
