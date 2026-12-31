"""Les classes, les habitants et les monstres à deux jambes, en haute définition : un corps commun, une « tenue » par personnage.
Usage : python3 hd_classes.py sortie.png apercu nom[,nom] [anim,anim] [direction]   ou   python3 hd_classes.py <dossier> nom[,nom]
Le corps, les poses de base et l'Épéiste sont dans hd_heros.py."""
import json, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from hd import range_image, Scene, Rep, coude, hx, atlas, rot
from hd_heros import P_OEIL, cle, oeil, poses

V = lambda *a: np.array(a, float)
S = lambda a: float(np.sin(a))
TONS = {  # dégradés de 5 tons
    'peau': '9c5a58 cf8a76 f0b896 fcd6b4 fff0dc', 'hale': '6a3426 9c5a3c c8845c e4aa80 f8d0a8', 'pale': '6a5a78 9c8aa4 c8b8cc e6dce8 ffffff', 'brune': '3c2018 643a28 8c583c b47e58 d8a880',
    'verte': '1c3a20 356a2c 5a9a3c 86c458 baec8c', 'verte2': '24341c 48602c 74903c a4bc58 d4e494', 'noyee': '16302e 2c5450 4a7e74 78aea0 b0dccc', 'roche': '241c30 443852 6c5c80 9c8cb0 d0c4e0', 'ecaille': '123c3a 1f6660 3a968a 6cc6b0 b4f0da',
    'blanc': '6a6888 a4a4c4 d4d6ec f2f4ff ffffff', 'or_ch': '8a5418 c8872c f0b84a fcdc80 fff6c8', 'nuit_ch': '181430 2c2452 463a80 6c5cb0 a294e0', 'roux': '5c1a10 9c3416 d8571e f8843a ffbc78', 'brun_ch': '24140e 44281a 6c4228 966440 c49468', 'noir_ch': '0e0c18 1c1a2c 302c48 4c4870 7c78a4', 'gris_ch': '3c3c4c 64667c 9496ac c4c6d8 f0f2fc', 'rose_ch': '7a2c5c b84c88 ec7cb4 ffb0d4 ffe4f2', 'cyan_ch': '164c5c 28808c 44b8b8 88e4d8 d8fff4',
    'bleu': '10183c 1c2f6c 2f50a8 5080dc 94b8ff', 'marine': '0c1028 16204a 24366e 3c5698 6c8ad0', 'cape_bleue': '0e1c48 173480 2858c0 4c88ec 9cc8ff', 'vert': '0e2416 1c4426 326c38 549a4e 8cd07c', 'mousse': '20260f 3c461c 606c2e 8c9848 bcc878', 'creme': '6a5a5c a89484 dccab0 f8ecd4 ffffff', 'ivoire': '585474 9490ac ccc8d8 f0eef4 ffffff', 'violet': '180a2c 30164e 502680 7a44b4 b484ec', 'noir': '08060e 141020 241d36 3a3052 5c5078', 'rouge': '3f0f26 74162e ab2438 d8424a f5806a', 'brun': '1e120e 3c241a 60402a 8a6240 b88c60', 'cuir': '2c1810 54301c 80502e ae7a48 dcb07c', 'gris': '1e1e2a 363848 565a70 80869e b4bccc', 'orange': '4c1808 8c3410 cc5a18 f48a30 ffc470', 'rose': '5c1c44 943468 cc5c94 f090bc ffd0e4', 'turquoise': '0c3438 18585c 2c8c88 54c0b0 a4f0dc', 'sable': '4c3820 7c6038 ac8c58 d8bc84 f8e4b8',
    'or': '5e3418 96602a d29a3c f4cc62 fff2b0', 'acier': '3c4666 6a7ba0 a3b5d0 d8e4f4 ffffff', 'fer': '1c1e2c 363a50 585f7c 8890ac c4ccdc', 'lame': '5a6c94 8ea4c8 bccfe6 e6f0fc ffffff', 'bronze': '2c1c10 583a1c 8c6430 c0944c f0cc84', 'bois': '2a1710 4c2c1a 754a28 a4713c d4a060', 'os': '5a4a48 94846e cabc9c ece2c4 fffcec', 'fourrure': '241814 463026 6e5040 9c7a60 ccac8c', 'fourrure_b': '4c4c60 84869c b8bccc e4e8f0 ffffff',
}
LUM = {'cyan': '0e6e86 1fa8b8 4fe0e0 a4fff2 f0ffff', 'arcane': '3a2ca0 5c5cf0 8ca4ff c4d8ff ffffff', 'soleil': 'c06a10 f0a020 ffd850 fff0a0 ffffff', 'ame': '5c18a0 9034e8 c070ff e4b4ff ffffff', 'feu': 'a01c08 f04c10 ff9428 ffd868 fffce0', 'seve': '1c7c30 38c44c 7cf070 c4ffa4 ffffff', 'fracture': '7a1090 c828e0 f470ff ffc0ff ffffff', 'sang': '8c0c1c d81c30 ff5058 ffa0a0 fff0f0'}
YEUX = {'cyan': ((12, 98, 128), (60, 214, 224)), 'bleu': ((24, 50, 150), (90, 150, 255)), 'vert': ((20, 90, 40), (90, 220, 100)), 'or': ((150, 84, 10), (255, 206, 80)), 'violet': ((80, 20, 140), (200, 110, 255)), 'rouge': ((130, 10, 24), (255, 80, 70)), 'brun': ((70, 36, 20), (170, 110, 60)), 'rose': ((150, 20, 110), (255, 120, 220))}


def scene(T):
    m = {n: (hx(c), {'met': True} if n in ('fer', 'bronze') else {}) for n, c in TONS.items() if n in T['_m']}
    m.update({n: (hx(c), {'lum': True}) for n, c in LUM.items() if n in T['_m']})
    return Scene(m)


def anneau(s, c, axe, r, ep, mat, n=9):
    axe = axe / np.linalg.norm(axe); u = np.cross(axe, V(.3, 1, .2)); u /= np.linalg.norm(u); v = np.cross(axe, u); s.groupe()
    P = [c + (u * np.cos(i / n * 2 * np.pi) + v * np.sin(i / n * 2 * np.pi)) * r for i in range(n)]
    for i in range(n):
        s.cone(P[i], P[(i + 1) % n], ep, ep, mat)


def figure(p, T):
    """Un personnage dans une pose p (mêmes réglages que hd_heros.heros) et une tenue T."""
    if '_m' not in T:  # matières utilisées : les seules à mettre dans la scène
        def mots(x):
            return {x} if isinstance(x, str) else set().union(*map(mots, x.values() if isinstance(x, dict) else x)) if isinstance(x, (dict, list, tuple)) and len(x) else set()
        T = dict(T, _m=mots({k: v for k, v in T.items()}) | {'or', 'acier', 'lame', 'bois', 'botte', 'os', 'peau', 'cuir', 'noir'})
    s = scene(T)
    g = lambda k, d: p.get(k, d)
    t = lambda k, d=None: T.get(k, d)
    vent = np.array(g('vent', (0, 0, 1.0)), float); ph = g('phase', 0.0)
    C = t('carrure', 1.0); gros = t('ventre', 1.0); tr = t('trait', 'or'); gem = t('gemme', 'cyan'); peau = t('peau', 'peau'); haut = t('haut'); bas = t('bas', 'noir'); botte = t('botte', 'cuir')
    base = Rep(rot(*g('corps', (0, 0, 0))), np.array(g('pos', (0, 0, 0)), float))
    hanche = base.sous((0, 20 + g('bas', 0), 0), *g('bassin', (0, 0, 0)))
    buste = hanche.sous((0, 2, 0), *g('buste', (0, 0, 0)))
    tete = buste.sous((0, 19.5 + t('cou', 0), -0.4 + t('voute', 0)), *g('tete', (0, 0, 0)))
    pieds = {}

    for cote, k in ((1, 'pd'), (-1, 'pg')):
        a = hanche((cote * 3.5 * C, -0.5, 0))
        f = np.array(g(k, (cote * 3.8, 0, 0)), float); pieds[cote] = f
        cible = base((f[0] * (0.5 + 0.5 * C), f[1] + 4.2, f[2]))
        gen, che = coude(a, cible, 8.6, 8.8, base.d((cote * .25, 0, -1)))
        gk = 0.6 + 0.4 * C
        s.groupe().cone(a, gen, 3.9 * gk, 3.1 * gk, bas)
        nu = t('pieds_nus')
        s.groupe().cone(gen, che, 3.0 * gk, 2.7 * gk, peau if nu else botte)
        if not nu:
            s.cone(gen + (che - gen) * .12, gen + (che - gen) * .26, 3.7 * gk, 3.6 * gk, t('revers', tr))
        if t('genoux'):
            s.groupe().boule(gen + base.d((0, .3, -1.6)), (2.9, 3.1, 2.4), t('genoux'), base.R)
        R = base.sous(ry=-cote * 10, rx=f[3] if len(f) > 3 else 0)
        s.cone(che + R.d((0, -2.0, .6)), che + R.d((0, -2.6, -4.2)), 2.5 * gk, 2.0 * gk, peau if nu else botte)

    # Bas du costume : robe longue, manteau ouvert, pagne ou tassettes.
    j = t('jupe')
    if j:
        mat = t('jupe_mat', haut); long_ = {'robe': 14.6, 'manteau': 11.5, 'pagne': 6.5, 'tassettes': 6.8, 'tunique': 8.6}[j]
        angs = {'robe': range(0, 360, 30), 'manteau': (42, 78, 114, 148, 180, 212, 246, 282, 318), 'pagne': range(0, 360, 30), 'tassettes': range(15, 375, 30), 'tunique': range(0, 360, 30)}[j]
        bouts = []
        for q in angs:
            a = np.radians(q); c, z = np.sin(a), -np.cos(a)
            pts = [hanche((6.0 * c * C * gros, 3.2, 4.6 * z * gros)), hanche((7.6 * c * C * gros, -3.2, 6.0 * z * gros))]
            fo = pieds[1 if c > 0 else -1]; suit = (fo[2] * .55) * min(1, abs(c) * 2 + .3) if j in ('robe', 'tunique') else fo[2] * .2
            for i, (f, e) in enumerate(((.5, 8.8), (1.0, 10.4 if j != 'robe' else 11.4))):
                o = vent * (f ** 1.4) * (3.0 if j == 'robe' else 3.8) * (1 + .22 * np.sin(ph + a * 2 + i)) + V(np.sin(ph + a * 3) * f * .7, 0, suit * f)
                y = -3.2 - long_ * f + max(0, np.linalg.norm(vent) - .6) * 1.8 * f
                pts.append(hanche((e * c * C, y, (e - 1.4) * z)) + base.d(o * (1, .4, 1)))
            pan = t('pan') if j != 'manteau' and (q <= 15 or q >= 345) else None
            dechire = 1.0 if not t('loques') else .8 + .3 * ((q // 30) % 3) / 2
            pts = [pts[0], pts[1], pts[1] + (pts[2] - pts[1]) * dechire, pts[1] + (pts[3] - pts[1]) * dechire]
            s.groupe().ligne(pts, 2.6, 2.7 if j != 'tassettes' else 3.0, pan or mat)
            bouts.append(pts)
        if t('ourlet', tr) and not t('loques'):
            L = list(zip(bouts[:-1], bouts[1:])) + ([(bouts[-1], bouts[0])] if j != 'manteau' else [])
            for u, v in L:
                s.groupe().cone(u[-1], v[-1], 1.5, 1.5, t('ourlet', tr))

    # Buste.
    if t('nu'):
        s.groupe().boule(buste((0, 3.6, 0)), (6.0 * C, 5.5, 4.6), peau, buste.R).boule(buste((0, 10.2, 0)), (7.8 * C, 6.4, 5.4), peau, buste.R)
        for c in (1, -1):
            s.groupe().boule(buste((c * 3.4 * C, 10.8, -3.6)), (3.5 * C, 2.9, 2.4), peau, buste.R)
        if t('peinture'):
            s.groupe().ligne([buste((-5.5 * C, 13.5, -4.2)), buste((0, 8.5, -6.4)), buste((5.5 * C, 13.5, -4.2))], .8, .8, t('peinture'))
        s.groupe().ligne([buste((-6.5 * C, 15, -2.5)), buste((0, 8, -5.9)), buste((5.8 * C, 2, -3.5))], 1.3, 1.3, 'cuir')
    else:
        s.groupe().boule(buste((0, 4, -.6 * (gros - 1) * 4)), (6.2 * C * gros, 5.5 * (.6 + .4 * gros), 4.8 * gros), haut, buste.R).boule(buste((0, 10.5, 0)), (7.8 * C, 6.4, 5.5), haut, buste.R)
        if t('plastron'):
            for c in (1, -1):
                s.groupe().boule(buste((c * 2.9 * C, 10.4, -1.6)), (4.6 * C, 5.2, 4.6), t('plastron'), buste.sous(ry=c * 14).R)
            s.groupe().boule(buste((0, 10.6, -5.9)), (1.5, 1.7, 1.0), gem)
        elif t('devant'):
            s.groupe().cone(buste((0, 14, -3.2)), buste((0, 3, -3.9 * gros)), 2.6, 2.0, t('devant'))
            for c in (1, -1):
                s.groupe().ligne([buste((c * 4.6 * C, 16, -2.6)), buste((c * 3.2, 11, -5.0)), buste((c * 2.4, 3.5, -4.9 * gros))], .95, .9, tr)
    s.groupe()
    ceint = t('ceinture', 'cuir')
    for i in range(12):
        a, b = i / 12 * 2 * np.pi, (i + 1) / 12 * 2 * np.pi
        s.cone(buste((6.2 * C * gros * np.cos(a), 1.6, 5.0 * gros * np.sin(a))), buste((6.2 * C * gros * np.cos(b), 1.6, 5.0 * gros * np.sin(b))), 1.5, 1.5, ceint)
    s.groupe().boule(buste((0, 1.6, -5.6 * gros)), (1.9, 1.7, 1.2), tr, buste.R)
    if t('col'):
        s.groupe()
        for i in range(10):
            a = np.radians(35 + i * 29); b = np.radians(35 + (i + 1) * 29); h = t('col_h', .8)
            s.cone(buste((5.4 * np.sin(a), 16.4 + h * np.cos(a), -4.4 * np.cos(a))), buste((5.4 * np.sin(b), 16.4 + h * np.cos(b), -4.4 * np.cos(b))), 2.0, 2.0, t('col'))

    # Cape.
    if t('cape'):
        lg = t('cape_l', 1.0); L = []
        for x in (-7.0, -3.6, 0, 3.6, 7.0):
            pts = [buste((x * C, 15.2, 3.4 - abs(x) * .25))]
            for i in range(1, 6):
                f = i / 5; o = vent * f ** 1.3 * 7 * (1 + .2 * np.sin(ph + x + i))
                pts.append(buste((x * C * (1 + .28 * f), 15.2 - 25 * f * lg + np.linalg.norm(vent) * 3.0 * f * f, 5.6 + 1.6 * f)) + base.d(o * (1, .5, 1) + V(np.sin(ph + x * .6 + i) * .7 * f, 0, 0)))
            L.append(pts)
            s.groupe().ligne(pts, 2.3, 2.5 * (.75 if t('loques') and int(x) % 2 else 1), t('cape'))
        if not t('loques'):
            for u, v in zip(L[:-1], L[1:]):
                s.groupe().cone(u[-1], v[-1], 1.35, 1.35, t('cape_bord', tr))
        for c in (1, -1):
            s.groupe().boule(buste((c * 5.6 * C, 15.4, -3.2)), 1.5, tr)
    if t('carquois'):
        a, b = buste((5.5, 17.5, 6.2)), buste((-3.6, 2.5, 6.6))
        s.groupe().cone(b, a, 2.4, 2.9, 'cuir').cone(a + (b - a) * .04, a + (b - a) * .1, 3.1, 3.1, tr)
        for i in range(4):
            q = a + buste.d((np.cos(i * 1.6) * 1.4, 0, np.sin(i * 1.6) * 1.4)); w = q + (a - b) / np.linalg.norm(a - b) * 5
            s.groupe().cone(q, w, .5, .5, 'bois').cone(w, w + (a - b) * .12, 1.2, .8, 'cape_bleue' if 'cape_bleue' in T['_m'] else tr)

    # Bras.
    main = {}
    arme = t('arme')
    for cote, k in ((-1, 'mg'), (1, 'md')):
        a = buste((cote * 7.9 * C, 13.2, .2))
        m = base(g(k + 'b', None)) if (k + 'b') in p else buste(np.array(g(k, (cote * 9.5, 1.5, -2)), float) * (C ** .5, 1, 1))
        if cote < 0 and arme in ('hache', 'faux', 'marteau', 'lance_') and 'md' in main and 'mgb' not in p:
            pass
        co, m = coude(a, m, 7.4, 7.2, buste.d(g('cg' if cote < 0 else 'cd', (cote * .8, -.6, .7))))
        main[k] = m
        gb = .55 + .45 * C
        manche = t('manche', haut) if not t('nu') else peau
        s.groupe().cone(a, co, 3.5 * gb, 2.9 * gb, manche)
        if t('manches') == 'larges':
            s.groupe().cone(co, co + (m - co) * .70, 2.9, 4.0, manche)
            anneau(s, co + (m - co) * .92, m - co, 4.0, .9, tr)
        else:
            s.groupe().cone(co, co + (m - co) * .62, 2.9 * gb, 2.9 * gb, t('avant_bras', manche)).cone(co + (m - co) * .56, co + (m - co) * .64, 3.2 * gb, 3.2 * gb, t('bracelet', tr))
        s.groupe().cone(co + (m - co) * .74, m, 2.4 * gb, 2.7 * gb, t('gant', peau))
        e = t('epaules')
        if e in ('acier', 'fer', 'or', 'bronze'):
            s.groupe().boule(a + buste.d((cote * .9, 1.6, 0)), (5.0 * gb, 4.0, 5.0), e, buste.sous(rz=-22 * cote).R)
            s.groupe().boule(a + buste.d((cote * 2.1, -.9, 0)), (4.2 * gb, 2.7, 4.6), e, buste.sous(rz=-26 * cote).R)
            if t('pointes'):
                s.groupe().cone(a + buste.d((cote * 2.4, 4, 0)), a + buste.d((cote * 5.6, 9.5, 0)), 1.7, .3, 'os')
            else:
                s.groupe().ligne([a + buste.d((cote * 4.6, .4, -4)), a + buste.d((cote * 5.6, .2, 0)), a + buste.d((cote * 4.6, .4, 4))], .8, .8, tr)
        elif e in ('fourrure', 'fourrure_b'):
            for i in range(9):
                q = i / 9 * 2 * np.pi
                o = V(cote * 1.0 + 3.6 * np.cos(q), 1.2 + 1.0 * np.sin(q * 2), 3.9 * np.sin(q))
                s.groupe().cone(a + buste.d(o * .5 + V(0, 1.4, 0)), a + buste.d(o * 1.45 + V(cote * .8, -1.8, 0)), 2.7, .7, e)
        elif e:
            s.groupe().boule(a + buste.d((cote * .5, 1.0, 0)), (4.4, 3.6, 4.4), e, buste.sous(rz=-18 * cote).R)
            s.groupe().ligne([a + buste.d((cote * 2.6, -1.8, -4)), a + buste.d((cote * 4.8, -1.4, 0)), a + buste.d((cote * 2.6, -1.8, 4))], .8, .8, tr)

    # Arme : elle part de la main droite (l'arc et le bouclier, de la gauche).
    m = main['md']
    d = buste.d(g('lame', (.15, .95, -.35))) if 'lameb' not in p else base.d(p['lameb']); d = d / np.linalg.norm(d)
    q = buste.d(g('plat', (0, 0, 1))); q = q - d * (q @ d); q /= max(1e-6, np.linalg.norm(q)); e = np.cross(d, q)
    AM = t('arme_mat', 'lame'); BO = t('manche_mat', 'bois')
    def lame(l, w, mat, ep=1.1, d0=4.2, rune=None):
        s.groupe(); b0, b1, bt = m + d * d0, m + d * (l * .8), m + d * l
        for sg in (1, -1):
            for n in (e * ep, -e * ep):
                s.quad(b0 + n, b1 + n * .8, b1 + q * w * .86 * sg, b0 + q * w * sg, mat).tri(b1 + n * .8, bt, b1 + q * w * .86 * sg, mat)
        if rune:
            for n in (e * ep * .7, -e * ep * .7):
                s.cone(m + d * (d0 + 2) + n, m + d * l * .5 + n, .55, .45, rune)
    if arme == 'baton':
        b, h = m - d * 17, m + d * 17
        s.groupe().cone(b, h, 1.15, 1.35, BO)
        for f in (-8, 6, 13):
            s.groupe().cone(m + d * f, m + d * (f + 1.6), 1.7, 1.7, tr)
        for sg in (1, -1):  # croissant qui tient le cristal
            s.groupe().ligne([h, h + q * 4.6 * sg + d * 2.4, h + q * 5.4 * sg + d * 7, h + q * 2.6 * sg + d * 11], 1.5, .5, tr)
        c = h + d * 6.4
        for f in range(4):
            u = (q * np.cos(f * np.pi / 2) + e * np.sin(f * np.pi / 2)) * 2.7; v = (q * np.cos((f + 1) * np.pi / 2) + e * np.sin((f + 1) * np.pi / 2)) * 2.7
            s.groupe().tri(c + d * 5.6, c + u, c + v, gem).tri(c - d * 4.2, c + u, c + v, gem)
    elif arme == 'canne':
        s.groupe().cone(m - d * 18, m + d * 4, 1.1, 1.2, BO).boule(m + d * 5, 2.0, tr)
    elif arme == 'faux':
        b, h = m - d * 15, m + d * 20
        s.groupe().ligne([b, m, h], 1.2, 1.3, BO)
        s.groupe().cone(h - d * 2, h + d * 1.5, 2.1, 2.1, 'os')
        pts = [(0, 0), (6, 1.6), (12, 1.2), (17, -1.8), (21, -7)]; dos = [(0, 3.6), (6, 5.4), (12, 4.8), (17, 1.0), (21, -7)]
        for i in range(4):
            for n in (.8, -.8):
                A = [h + q * u + d * v + e * n * (1 - .2 * i) for u, v in (pts[i], pts[i + 1], dos[i + 1], dos[i])]
                s.quad(*A, AM)
        s.groupe().ligne([h + q * u + d * v for u, v in dos], 1.0, .4, gem)
        s.groupe().boule(h, 2.4, 'os').boule(h + e * 1.6, 1.0, gem).boule(h - e * 1.6, 1.0, gem)
    elif arme in ('hache', 'hachette', 'marteau'):
        k = 1.0 if arme != 'hachette' else .62
        b, h = m - d * 11 * k, m + d * 19 * k
        s.groupe().cone(b, h + d * 3 * k, 1.35, 1.35, BO).boule(b, 1.8, tr)
        for f in (-6, 3):
            s.groupe().cone(m + d * f * k, m + d * (f + 3) * k, 1.65, 1.65, 'cuir')
        if arme == 'marteau':
            s.groupe()
            for sg in (1, -1):
                s.cone(h, h + q * 8 * sg, 4.0, 4.0, AM).cone(h + q * 7.4 * sg, h + q * 8.8 * sg, 4.6, 4.6, tr)
        else:
            for sg in ((1, -1) if arme == 'hache' else (1,)):
                s.groupe()
                arc = [(9.5, 9.5), (12.6, 5), (13.4, 0), (12.6, -5), (9.0, -10)]
                for n in (1.2, -1.2):
                    for u, v in zip(arc[:-1], arc[1:]):
                        s.quad(h + e * n + d * 3 * k * np.sign(u[1] + .01) * .8, h + (q * u[0] * sg + d * u[1]) * k, h + (q * v[0] * sg + d * v[1]) * k, h + e * n + d * 3 * k * np.sign(v[1] + .01) * .8, AM)
                s.groupe().ligne([h + (q * u * sg + d * v) * k for u, v in arc], .8, .8, 'lame')
            s.groupe().boule(h, 2.8 * k, tr).boule(h + e * 2.2 * k, 1.2 * k, gem).boule(h - e * 2.2 * k, 1.2 * k, gem)
    elif arme == 'masse':
        s.groupe().cone(m - d * 5, m + d * 13, 1.25, 1.35, BO).boule(m - d * 5.6, 1.7, tr)
        c = m + d * 17
        s.groupe().boule(c, 3.6, gem)
        for i in range(6):
            u = q * np.cos(i * np.pi / 3) + e * np.sin(i * np.pi / 3)
            s.groupe().ligne([c - d * 4.4 + u * 1.4, c + u * 5.6, c + d * 4.6 + u * 1.2], 1.3, 1.0, tr)
        s.groupe().cone(c + d * 4, c + d * 8, 1.7, .3, tr)
    elif arme in ('epee', 'epee_bouclier', 'coutelas'):
        s.groupe().cone(m - d * 4.4, m + d * 2.4, 1.25, 1.25, 'cuir').boule(m - d * 5.2, 1.8, tr)
        if arme != 'coutelas':
            s.groupe().cone(m + d * 3.4 - q * 5, m + d * 3.4 + q * 5, 1.35, 1.35, tr).boule(m + d * 3.4, 2.0, tr)
        lame(*((32, 3.1) if arme != 'coutelas' else (18, 2.6)), AM, rune=gem if arme != 'coutelas' else None)
    elif arme == 'lanterne':
        s.groupe().cone(m, m - V(0, 4, 0), .5, .5, 'fer' if 'fer' in T['_m'] else tr)
        s.groupe().boule(m - V(0, 7.4, 0), (2.8, 3.4, 2.8), gem).cone(m - V(0, 3.8, 0), m - V(0, 5, 0), 1.2, 3.0, tr).cone(m - V(0, 10.2, 0), m - V(0, 11, 0), 2.8, 2.6, tr)
    elif arme == 'livre':
        s.groupe().quad(m + V(-4, 1, -4), m + V(0, 0, -4), m + V(0, 0, 3), m + V(-4, 1, 3), 'creme' if 'creme' in T['_m'] else 'os').quad(m + V(4, 1, -4), m + V(0, 0, -4), m + V(0, 0, 3), m + V(4, 1, 3), 'os')
    if arme == 'epee_bouclier' or t('bouclier'):
        c = main['mg']
        n = base.d(g('ecu', (-.45, .08, -1))); n = n / np.linalg.norm(n)
        u = np.cross(V(0, 1, 0), n); u /= np.linalg.norm(u); h = np.cross(n, u); c = c + n * 2.2 + h * 1.0
        bord = [(-7, 8), (0, 10), (7, 8), (7.2, 0), (4.8, -7), (0, -12), (-4.8, -7), (-7.2, 0)]
        P = [c + u * x + h * y for x, y in bord]; s.groupe()
        for i in range(8):
            s.tri(c + n * 2.6, P[i], P[(i + 1) % 8], t('ecu_mat', haut)).tri(c - n * .4, P[i], P[(i + 1) % 8], 'cuir')
        s.groupe().ligne(P + [P[0]], 1.15, 1.15, tr)
        s.groupe().boule(c + n * 2.6, 2.4, gem)
        for i in range(8):
            v = u * np.cos(i * np.pi / 4) + h * np.sin(i * np.pi / 4)
            s.groupe().cone(c + n * 2.4 + v * 2.8, c + n * 1.8 + v * 5.4, .8, .2, tr)
    if arme == 'arc':
        c = main['mg']; av = base.d(g('vise', (0, 0, -1))); av /= np.linalg.norm(av)
        up = base.d(g('arc_haut', (.22, 1, 0))); up = up - av * (up @ av); up /= np.linalg.norm(up)
        bouts = []
        for sg in (1, -1):
            pts = [c + up * sg * a + av * b for a, b in ((0, 1.2), (5, 1.8), (10, .6), (14.5, -2.4), (17, -3.2), (18.4, -1.6))]
            s.groupe().ligne(pts, 1.7, .6, BO); s.groupe().cone(pts[1], pts[2], 1.75, 1.35, tr); bouts.append(pts[-2])
        s.groupe().cone(c - up * 2.4, c + up * 2.4, 1.9, 1.9, 'cuir').boule(c + av * 2.2, 1.2, gem)
        corde = main['md'] if g('tire', False) else (bouts[0] + bouts[1]) / 2
        for b in bouts:
            s.groupe().cone(b, corde, .42, .42, 'os')
        if g('tire', False):
            s.groupe().cone(corde, c + av * 7, .55, .55, 'bois').cone(c + av * 7, c + av * 11, 1.5, .2, gem)
            s.groupe().cone(corde + av * .5, corde + av * 4, 1.2, .8, gem)

    _tete(s, p, T, base, buste, tete, vent, ph, peau, tr, gem)
    if T.get('echelle'):
        s.echelle(T['echelle'])
    return s


def _tete(s, p, T, base, buste, tete, vent, ph, peau, tr, gem):
    t = lambda k, d=None: T.get(k, d)
    ch = t('cheveu', 'blanc'); co = t('coiffe'); style = t('cheveux', 'court')
    s.groupe().cone(buste((0, 15, 0)), tete((0, 1, 0)), 2.7 * t('cou_r', 1), 2.7 * t('cou_r', 1), peau)
    vt = tete.R.T @ base.d(vent)
    def meche(pts, r0, r1=.35, souple=0.0, mat=None):
        n = len(pts) - 1
        q = [tete(np.array(pt, float) + vt * souple * (i / n) ** 1.6 * 4 + V(np.sin(ph + pt[0]) * souple * i / n * .8, 0, 0)) for i, pt in enumerate(pts)]
        s.groupe().ligne(q, r0, r1, mat or ch)
    if co == 'heaume':
        M = t('coiffe_mat', 'acier')
        s.groupe().boule(tete((0, 8.6, 0)), (9.4, 10.0, 9.4), M, tete.R).boule(tete((0, 3.8, -1.4)), (6.8, 5.0, 7.0), M, tete.R)
        s.groupe().ligne([tete((0, 18.2, 3)), tete((0, 18.6, -3)), tete((0, 14, -8.4)), tete((0, 8.6, -9.9)), tete((0, 2.4, -8.8))], 1.0, .8, tr)
        for c in (1, -1):
            s.groupe().ligne([tete((0, 10.2, -9.6)), tete((c * 5.4, 10.6, -8.2)), tete((c * 8.9, 10.0, -3.4))], .95, .9, tr)
            s.groupe().boule(tete((c * 9.2, 7.6, .6)), (1.2, 2.6, 2.6), tr, tete.R)
            f = V(c * 3.7, 7.4, -8.7)
            s.tampon(tete(f), tete.d((c * .34, 0, -1)), ['LLLL', 'LiiL', 'LiWL'], dict(P_OEIL, i=YEUX[t('yeux', 'bleu')][1]), 3.6)
        pl = t('plumet', 'cape_bleue'); pts = [tete((0, 18, 1.5))]
        for i in range(1, 7):
            pts.append(tete((np.sin(ph + i) * .3 * i, 18 + 7 * S(i * .55) - i * .5, 1.5 + i * 2.5)) + base.d(vent * i * .8))
        for dx in (-1.4, 1.4):
            s.groupe().ligne([q + base.d((dx * (.4 + i * .18), 0, 0)) for i, q in enumerate(pts)], 2.6, 1.0, pl)
        return
    s.groupe().boule(tete((0, 8.2, 0)), (8.6, 8.8, 8.3), peau, tete.R).boule(tete((0, 4.6, -1.8)), (6.0 + t('machoire', 0), 4.6, 6.0), peau, tete.R)
    o = t('oreilles', 'rondes')
    for c in (1, -1):
        if o == 'pointues':
            s.groupe().cone(tete((c * 8.2, 7.0, .6)), tete((c * 14.5, 10.6, 3.0)), 2.1, .4, peau)
        elif o == 'gobelin':
            s.groupe().cone(tete((c * 7.8, 7.4, .6)), tete((c * 13, 9.0, 2)), 2.8, 2.3, peau).cone(tete((c * 13, 9.0, 2)), tete((c * 19.5, 11.4, 4.5)), 2.3, .4, peau)
        elif o == 'chat':
            for z in (0,):
                s.groupe().cone(tete((c * 5.4, 15.4, .8)), tete((c * 8.0, 23.5, 1.4)), 3.2, .5, ch); s.groupe().cone(tete((c * 5.4, 16, -.8)), tete((c * 7.5, 21.5, -.3)), 1.8, .3, 'rose' if 'rose' in T['_m'] else peau)
        elif o == 'nageoires':
            for y in (12, 8.4, 5):
                s.groupe().cone(tete((c * 7.8, 8, 1)), tete((c * (13.5 - abs(y - 9) * .5), y, 5)), 1.6, .5, ch)
        elif o == 'rondes':
            s.groupe().boule(tete((c * 8.7, 6.6, .8)), (1.3, 2.3, 1.7), peau, tete.R)
    # Chevelure.
    couvre = co in ('capuche', 'chapeau', 'casque', 'crane')
    if style != 'chauve' and co != 'capuche':
        s.groupe().boule(tete((0, 10.6, 1.7)), (9.9, 9.0, 9.3), ch, tete.R)
    if style != 'chauve':
        meche([(1.0, 18.6, -4.6), (3.6, 16.6, -8.2), (4.6, 12.4, -9.6)], 2.6) if co not in ('chapeau',) else meche([(1.0, 13.6, -6.6), (3.6, 13.4, -9.0), (5.2, 10.4, -9.4)], 2.4)
        meche([(-1.0, 18.8, -4.6), (-1.9, 16.8, -8.8), (-.4, 11.6, -10.4)] if co != 'chapeau' else [(-1, 14, -7), (-2.4, 13.4, -9.6), (-1.2, 10.4, -10.2)], 2.6)
        meche([(-2.6, 18.0, -4.0), (-5.4, 15.8, -7.4), (-5.0, 12.2, -9.0)] if co != 'chapeau' else [(-3, 14, -6), (-5.8, 13, -8), (-6.4, 9.6, -8)], 2.3)
        for c in (1, -1):
            meche([(c * 7.6, 14.2, -1.6), (c * 9.6, 9.4, -2.2), (c * 8.8, 2.8, -2.0)], 2.2, .4, .25)
        if not couvre and style in ('court', 'epis'):
            for q in ([(0, 17.6, 0), (2.0, 21.4, .6), (5.4, 22.6, 2.6)], [(-2, 17.6, 1), (-4.4, 21.0, 2.0), (-8.0, 21.4, 4.6)], [(5, 15.6, 2), (9.0, 17.4, 4.2), (12.2, 16.2, 7.0)], [(-5, 15.6, 2), (-9.6, 16.0, 5.0), (-12.4, 13.6, 8.0)]):
                meche([q[0]] + [tuple(V(*q[0]) + (V(*x) - V(*q[0])) * (1.5 if style == 'epis' else 1)) for x in q[1:]], 3.0, .4, .15)
        for x, y, z in ((-7.6, 8, 5.4), (-3.6, 7, 8.8), (0.6, 7, 9.6), (4.4, 7, 8.6), (7.8, 8, 5.2)) if co != 'capuche' else ():
            l = {'long': 21, 'court': 8, 'epis': 11, 'chignon': 4, 'tresse': 6, 'crete': 0}.get(style, 8)
            if l:
                meche([(x, y + 4, z * .82), (x * 1.14, y - l * .35, z * 1.14), (x * 1.0, y - l, z * 1.05 + 1.2)], 3.2, .5, .5)
        if style == 'long' and co == 'capuche' or style == 'tresses':
            for c in (1, -1):
                pts = [(c * 7.4, 6, -4.6), (c * 8.0, 0, -5.6), (c * 6.8, -7, -6.4), (c * 6.4, -12, -6.6)]
                meche(pts, 2.5, 1.2, .1); s.boule(tete(pts[-1]), 1.4, tr)
        if style == 'chignon':
            s.groupe().boule(tete((0, 17.5, 7.4)), (4.6, 4.4, 4.6), ch).boule(tete((0, 16.4, 5.0)), 2.2, tr)
        if style == 'tresse':
            for i in range(6):
                s.groupe().boule(tete((3.0 + np.sin(ph + i) * .2, 6 - i * 3.4, 9 - i * .3)) + base.d(vent * i * .8), (2.9 - i * .2,) * 3, ch)
        if style == 'crete':
            for i in range(6):
                a = np.radians(-40 + i * 30); q = V(0, 9.5 + 9.0 * np.cos(a), 1.0 + 9.4 * np.sin(a)); s.groupe().cone(tete(q), tete(q + V(0, 7.5 * np.cos(a), 6.5 * np.sin(a) + 2)), 2.8, .5, ch)
    if t('barbe'):
        l = t('barbe'); bm = t('barbe_mat', ch)
        for x, y, z, k in ((-5.6, 4.6, -5.0, .7), (-3.0, 2.4, -7.0, .95), (0, 1.8, -7.8, 1.15), (3.0, 2.4, -7.0, .95), (5.6, 4.6, -5.0, .7)):
            meche([(x, y, z), (x * .9, y - 4 * l * k, z - 1.4), (x * .55, y - 8 * l * k, z - .8)], 2.4, .5, .12, bm)
        for c in (1, -1):
            meche([(0, 4.6, -8.6), (c * 3.2, 4.0, -8.4), (c * 5.6, 2.4, -7.2)], 1.3, .4, 0, bm)
    if t('defenses'):
        for c in (1, -1):
            s.groupe().cone(tete((c * 3.2, 2.4, -7.6)), tete((c * 4.2, 6.2, -9.0)), 1.0, .2, 'os')
    if t('nez'):
        s.groupe().cone(tete((0, 6, -8)), tete((0, 4.6, -8 - t('nez'))), 1.7, .6, peau)
    if t('cornes'):
        for c in (1, -1):
            s.groupe().ligne([tete(q) for q in ((c * 5.5, 15, -1.5), (c * 9.5, 19, -1), (c * 11.5, 24, 1), (c * 9.5, 28, 2.5))], 2.3, .4, t('cornes'))
    # Coiffes.
    M = t('coiffe_mat')
    if co == 'chapeau':
        s.groupe()
        for i in range(16):
            a, b = i / 16 * 2 * np.pi, (i + 1) / 16 * 2 * np.pi
            f = lambda a: tete((15.5 * np.sin(a), 13.6 - 1.6 * abs(np.sin(a)) + .8 * np.sin(a * 2 + ph * .3), 14.6 * np.cos(a) + .8))
            s.cone(f(a) * .45 + tete((0, 13.8, .8)) * .55, f(a), 2.0, 1.1, M); s.cone(f(a), f(b), 1.1, 1.1, M)
        s.groupe()
        for i in range(12):
            a, b = i / 12 * 2 * np.pi, (i + 1) / 12 * 2 * np.pi
            s.cone(tete((9.2 * np.sin(a), 15.6, 9 * np.cos(a) + .8)), tete((9.2 * np.sin(b), 15.6, 9 * np.cos(b) + .8)), 1.5, 1.5, tr)
        s.groupe().ligne([tete((0, 14.5, .8)), tete((0, 20.5, 1.6)), tete((.8, 26, 3.6)), tete((2.6, 30, 7.2)) + base.d(vent * .8), tete((4.2, 30.4, 11.5)) + base.d(vent * 2)], 8.6, .8, M)
        s.groupe().boule(tete((0, 15.8, -9.0)), 1.9, gem).boule(tete((4.4, 29.6, 12.4)) + base.d(vent * 2), 1.5, gem)
    elif co == 'capuche':
        s.groupe().boule(tete((0, 9.4, 4.4)), (10.8, 11.0, 10.4), M, tete.R)
        s.ligne([tete((0, 17.5, 8)), tete((0, 15.5, 14.5)), tete((0, 11.0, 18.5)) + base.d(vent * 1.2)], 5.4, .8, M)
        s.groupe()
        n = 14
        f = lambda i: tete((8.3 * np.sin(np.radians(-142 + i * 284 / n)), 9.2 + 9.4 * np.cos(np.radians(-142 + i * 284 / n)), -4.6 - 1.6 * np.cos(np.radians(-142 + i * 284 / n))))
        for i in range(n):
            s.cone(f(i), f(i + 1), 1.9, 1.9, t('coiffe_bord', M))
        s.groupe()
        for i in range(12):
            a, b = i / 12 * 2 * np.pi, (i + 1) / 12 * 2 * np.pi
            s.cone(buste((7.6 * np.sin(a), 15.4, 5.6 * np.cos(a))), buste((7.6 * np.sin(b), 15.4, 5.6 * np.cos(b))), 2.5, 2.5, M)
    elif co == 'casque':
        s.groupe().boule(tete((0, 11.6, .6)), (9.9, 8.4, 9.6), M, tete.R)
        s.groupe()
        for i in range(14):
            a, b = i / 14 * 2 * np.pi, (i + 1) / 14 * 2 * np.pi
            s.cone(tete((9.7 * np.sin(a), 12.2, 9.5 * np.cos(a) + .5)), tete((9.7 * np.sin(b), 12.2, 9.5 * np.cos(b) + .5)), 1.4, 1.4, tr)
        s.groupe().cone(tete((0, 12.6, -9.2)), tete((0, 6.8, -10)), 1.2, 1.0, tr)
        k = t('cornes_casque', 1.0)
        for c in (1, -1):
            s.groupe().ligne([tete(q) for q in ((c * 8.6, 14, .6), (c * (8.6 + 5.5 * k), 15.6, 0), (c * (8.6 + 8 * k), 14 + 7 * k, -1.2), (c * (8.6 + 6.5 * k), 14 + 13 * k, -1.6))], 2.8, .4, 'os')
            s.groupe().cone(tete((c * 8.8, 14, .6)), tete((c * 10.4, 14.4, .5)), 3.0, 2.9, tr)
    elif co == 'diademe':
        s.groupe()
        for i in range(8):
            a, b = np.radians(-100 + i * 25), np.radians(-100 + (i + 1) * 25)
            s.cone(tete((9.8 * np.sin(a), 13.6, -9.0 * np.cos(a) + 1.2)), tete((9.8 * np.sin(b), 13.6, -9.0 * np.cos(b) + 1.2)), 1.0, 1.0, tr)
        s.groupe().boule(tete((0, 14.2, -8.6)), 1.7, gem)
    elif co == 'crane':
        s.groupe().boule(tete((0, 10.8, -1.4)), (9.6, 8.6, 9.0), 'os', tete.R)
        for c in (1, -1):
            s.groupe().ligne([tete(q) for q in ((c * 6, 16, 1), (c * 11, 19, 3), (c * 13, 26, 5))], 2.2, .3, 'os')
    elif co == 'bandeau':
        s.groupe()
        for i in range(14):
            a, b = i / 14 * 2 * np.pi, (i + 1) / 14 * 2 * np.pi
            s.cone(tete((9.9 * np.sin(a), 13.0, 9.4 * np.cos(a) + 1.0)), tete((9.9 * np.sin(b), 13.0, 9.4 * np.cos(b) + 1.0)), 1.3, 1.3, M)
    elif co == 'couronne':
        for i in range(8):
            a = i / 8 * 2 * np.pi; s.groupe().cone(tete((9.6 * np.sin(a), 14.6, 9.0 * np.cos(a) + 1)), tete((10.6 * np.sin(a), 20.5 + 2 * (i % 2), 10 * np.cos(a) + 1)), 1.9, .4, M or tr)
    if t('aureole'):
        s.groupe()
        for i in range(16):
            a, b = i / 16 * 2 * np.pi, (i + 1) / 16 * 2 * np.pi
            y = 25.5 + .8 * np.sin(ph)
            s.cone(tete((9.4 * np.sin(a), y, 8.6 * np.cos(a) + 2)), tete((9.4 * np.sin(b), y, 8.6 * np.cos(b) + 2)), .95, .95, t('aureole'))
    # Visage.
    y = YEUX[t('yeux', 'cyan')]; P = dict(P_OEIL, I=y[0], i=y[1])
    fe = p.get('ferme', False)
    for c in (1, -1):
        if t('masque'):
            s.tampon(tete((c * 3.7, 6.9, -7.7)), tete.d((c * .34, 0, -1)), ['.ii.', 'iWWi', '.ii.'], P, 3.4)
        else:
            s.tampon(tete((c * 3.7, 6.7, -7.7)), tete.d((c * .34, 0, -1)), oeil(-c, fe), P, 3.4)
    if not t('barbe') and not t('masque'):
        s.tampon(tete((0, 1.9, -7.6)), tete.d((0, 0, -1)), p.get('bouche', ['mm']), P_OEIL, 3)


# ---------------------------------------------------------------- tenues

CLASSES = {
    'mage': dict(arme='baton', haut='bleu', devant='marine', jupe='robe', pan='marine', manches='larges', epaules='marine', col='marine', bas='noir', botte='marine', gant='peau', coiffe='chapeau', coiffe_mat='bleu', cheveux='long', cheveu='blanc', gemme='arcane', yeux='violet', ceinture='marine'),
    'archer': dict(arme='arc', haut='vert', devant='cuir', manche='creme', avant_bras='cuir', jupe='tunique', ourlet='cuir', bas='cuir', botte='brun', cape='vert', cape_l=.62, carquois=1, coiffe='capuche', coiffe_mat='vert', cheveux='long', cheveu='blanc', gemme='seve', yeux='vert', oreilles='rien', gant='cuir', bracelet='or', ceinture='brun'),
    'clerc': dict(arme='masse', haut='ivoire', devant='rouge', jupe='robe', pan='rouge', manches='larges', epaules='or', col='ivoire', bas='ivoire', botte='creme', coiffe='diademe', cheveux='long', cheveu='blanc', gemme='soleil', aureole='soleil', yeux='or', ceinture='rouge', cape='ivoire', cape_l=.8, gant='peau'),
    'necromancien': dict(arme='faux', haut='noir', devant='violet', jupe='robe', pan='violet', loques=1, manches='larges', epaules='os', col='violet', cape='noir', bas='noir', botte='noir', coiffe='capuche', coiffe_mat='noir', coiffe_bord='violet', cheveux='long', cheveu='blanc', gemme='ame', peau='pale', yeux='violet', trait='os', oreilles='rien', gant='pale', manche_mat='noir', arme_mat='lame', ceinture='violet'),
    'chevalier': dict(arme='epee_bouclier', haut='acier', plastron='acier', manche='acier', avant_bras='acier', jupe='tassettes', jupe_mat='acier', pan='cape_bleue', epaules='acier', bas='fer', botte='acier', genoux='acier', coiffe='heaume', cape='cape_bleue', gemme='cyan', gant='fer', carrure=1.12, ecu_mat='cape_bleue', yeux='cyan', ceinture='cuir'),
    'berserker': dict(arme='hache', nu=1, jupe='pagne', jupe_mat='fourrure', ourlet='', loques=1, epaules='fourrure', bas='brun', botte='fourrure', bracelet='fer', gant='cuir', coiffe='bandeau', coiffe_mat='rouge', cheveux='epis', cheveu='blanc', gemme='sang', peau='hale', peinture='rouge', yeux='rouge', carrure=1.18, trait='fer', arme_mat='fer', ceinture='cuir'),
}
GENS = {
    'brann': dict(arme='marteau', haut='brun', devant='cuir', nu=0, jupe='tunique', jupe_mat='cuir', ourlet='', epaules='acier', bas='brun', botte='cuir', coiffe='casque', coiffe_mat='acier', cheveux='court', cheveu='roux', barbe=1.5, carrure=1.22, ventre=1.15, gemme='feu', yeux='bleu', echelle=.94, manche='rouge', trait='bronze', arme_mat='fer'),
    'sylwen': dict(arme='arc', haut='vert', devant='mousse', jupe='tunique', bas='cuir', botte='brun', cape='mousse', cape_l=.7, cheveux='tresse', cheveu='or_ch', oreilles='pointues', yeux='vert', gemme='seve', carquois=1, gant='cuir'),
    'krag': dict(haut='brun', devant='sable', jupe='pagne', jupe_mat='fourrure', ourlet='', loques=1, epaules='fourrure', bas='brun', botte='fourrure', peau='verte', cheveux='crete', cheveu='noir_ch', oreilles='gobelin', defenses=1, carrure=1.28, yeux='or', gemme='feu', machoire=1.5),
    'nyx': dict(arme='livre', haut='violet', devant='noir', jupe='robe', pan='noir', manches='larges', col='violet', col_h=2, epaules='violet', cheveux='long', cheveu='nuit_ch', oreilles='pointues', peau='pale', yeux='rose', gemme='fracture', cornes='violet'),
    'ignara': dict(arme='canne', haut='rouge', devant='orange', jupe='robe', pan='orange', manches='larges', col='rouge', col_h=2, epaules='rouge', cheveux='long', cheveu='roux', yeux='or', gemme='feu', peau='hale', cornes='bronze'),
    'ssareth': dict(arme='baton', haut='turquoise', devant='creme', jupe='robe', pan='creme', manches='larges', epaules='turquoise', peau='ecaille', cheveux='crete', cheveu='cyan_ch', oreilles='nageoires', yeux='or', gemme='cyan', manche_mat='os'),
    'ancien': dict(arme='canne', haut='brun', devant='mousse', jupe='robe', pan='mousse', manches='larges', cheveux='chauve', cheveu='gris_ch', barbe=2.0, yeux='brun', gemme='seve', voute=-2.0, cou=-2.0, echelle=.92),
    'maelle': dict(haut='creme', devant='bleu', jupe='robe', jupe_mat='bleu', pan='creme', ourlet='creme', cheveux='tresse', cheveu='brun_ch', yeux='brun', gemme='soleil', manche='creme', echelle=.92, epaules=None),
    'enfant': dict(haut='orange', devant='creme', jupe='tunique', ourlet='creme', bas='brun', botte='brun', cheveux='court', cheveu='roux', yeux='vert', gemme='soleil', echelle=.68, arme='lanterne', trait='bronze'),
    'marchand': dict(arme='lanterne', haut='sable', devant='violet', jupe='robe', pan='violet', manches='larges', coiffe='capuche', coiffe_mat='violet', cheveux='chauve', masque=1, peau='roche', yeux='or', gemme='soleil', oreilles='rien', epaules='violet', ventre=1.2),
    'porteur': dict(arme='baton', haut='cape_bleue', devant='marine', jupe='robe', pan='marine', manches='larges', epaules='marine', cape='cape_bleue', coiffe='capuche', coiffe_mat='cape_bleue', cheveux='chauve', masque=1, peau='noir', yeux='cyan', gemme='cyan', oreilles='rien', bas='noir'),
    'morvaen_': dict(arme='baton', haut='noir', devant='violet', jupe='robe', pan='violet', manches='larges', cape='violet', cheveux='long', cheveu='gris_ch', barbe=1.6, coiffe='couronne', coiffe_mat='or', yeux='violet', gemme='fracture', peau='pale'),
}
MONSTRES = {
    'gobelin': dict(arme='coutelas', haut='cuir', devant='rouge', jupe='pagne', jupe_mat='brun', ourlet='', loques=1, bas='brun', pieds_nus=1, peau='verte', cheveux='chauve', oreilles='gobelin', nez=3.2, defenses=1, yeux='rose', gemme='fracture', echelle=.74, gant='verte', manche='verte', trait='fer', arme_mat='fer', coiffe='bandeau', coiffe_mat='rouge'),
    'gobelin_archer': dict(arme='arc', haut='mousse', devant='cuir', jupe='pagne', jupe_mat='cuir', ourlet='', loques=1, bas='brun', pieds_nus=1, peau='verte2', cheveux='crete', cheveu='noir_ch', oreilles='gobelin', nez=3.2, yeux='rose', gemme='fracture', echelle=.74, gant='cuir', manche='verte2', trait='bronze', carquois=1),
    'chaman': dict(arme='baton', haut='violet', devant='sable', jupe='robe', pan='sable', loques=1, manches='larges', epaules='fourrure', peau='verte2', cheveux='chauve', oreilles='gobelin', nez=3.6, coiffe='crane', yeux='rose', gemme='fracture', echelle=.80, trait='os', pieds_nus=1),
    'brute': dict(arme='marteau', nu=1, jupe='pagne', jupe_mat='fourrure', ourlet='', loques=1, epaules='fer', pointes=1, bas='brun', peau='verte', cheveux='crete', cheveu='rouge', oreilles='gobelin', defenses=1, machoire=2, yeux='rose', gemme='fracture', carrure=1.45, echelle=1.12, trait='fer', arme_mat='roche', gant='cuir', peinture='fracture'),
    'gharok': dict(arme='hache', haut='fer', plastron='fer', jupe='tassettes', jupe_mat='fer', pan='rouge', epaules='fer', pointes=1, cape='rouge', loques=1, bas='brun', botte='fer', genoux='fer', coiffe='casque', coiffe_mat='fer', cornes_casque=1.5, cheveux='chauve', cheveu='gris_ch', barbe=1.1, peau='verte', oreilles='gobelin', defenses=1, machoire=2, yeux='rose', gemme='fracture', carrure=1.5, echelle=1.42, trait='bronze', arme_mat='fer', gant='cuir', manche='verte'),
    'noye': dict(arme='lanterne', haut='gris', devant='noyee', jupe='tunique', loques=1, bas='gris', pieds_nus=1, peau='noyee', cheveux='long', cheveu='cyan_ch', yeux='cyan', masque=1, gemme='cyan', echelle=.92, trait='bronze', gant='noyee', manche='gris', coiffe='capuche', coiffe_mat='gris', oreilles='rien'),
    'sorciere': dict(arme='canne', haut='noir', devant='turquoise', jupe='robe', pan='turquoise', loques=1, manches='larges', col='turquoise', coiffe='chapeau', coiffe_mat='noir', cheveux='long', cheveu='cyan_ch', peau='noyee', nez=3.0, yeux='cyan', gemme='cyan', echelle=.92, trait='turquoise'),
    'squelette': dict(arme='coutelas', haut='noir', devant='os', jupe='pagne', jupe_mat='violet', ourlet='', loques=1, bas='os', pieds_nus=1, peau='os', manche='os', cheveux='chauve', masque=1, yeux='violet', gemme='ame', echelle=.80, trait='fer', arme_mat='fer', oreilles='rien', gant='os'),
}
TENUES = {**CLASSES, **GENS, **MONSTRES}


# ---------------------------------------------------------------- poses propres à certaines armes

def anims(nom):
    T = TENUES[nom]; A = poses(); arme = T.get('arme')
    repos = [dict(q) for q in A['repos']]
    if arme == 'arc':
        for q in repos:
            q.update(mg=(-8.6, 4.6, -7.4), vise=(-.7, 0, -1), arc_haut=(.35, 1, .15), md=(8.6, 2.6, -2.5))
        for q in A['course']:
            q.update(mg=(-8.4, 5.4, -6), vise=(-.8, 0, -.7), arc_haut=(.2, .5, -1), md=(8.6, 4.6 , 1.5 - 3 * S(q['phase'] / 2)))
        def tir(k, tire, b=-2.4, pen=0, v=(.3, .1, 1.0)):
            return {'bas': b, 'bassin': (0, -26, 0), 'buste': (-3 + pen, -34, 0), 'tete': (2 - pen, 58, 0), 'pd': (4.4, 0, 7), 'pg': (-4.2, 0, -6.4), 'mgb': (-2.6, 33 + b + pen * .3, -20), 'mdb': (4.2, 34 + b, -19 + 17 * k), 'cd': (1, .2, .6), 'cg': (-1, -.3, 0),
                    'tire': tire, 'vise': (0, .02, -1), 'vent': v}
        A['taille1'] = [tir(.5, True), tir(1, True), tir(1, True), tir(1.15, False, v=(.4, .2, 1.4)), tir(.9, False)]
        A['taille2'] = [tir(.5, True, -4), tir(1, True, -4.4), tir(1, True, -4.4), tir(1.15, False, -4.2, v=(-.4, .2, 1.4)), tir(.9, False, -3.4)]
        A['taille3'] = [tir(.3, True, -5), tir(.8, True, -6.4, 4), tir(1.05, True, -7, 5), tir(1.05, True, -7, 5), tir(1.2, False, -5, 2, (.5, .5, 1.9)), tir(1, False, -4)]
        A['charge'] = [dict(tir(.95 + .05 * S(i * 1.57), True, -4.4, 2, (.6 * S(i * 1.57), .9, .7)), phase=i * 1.57) for i in range(4)]
        A['lance'] = [tir(1.2, False, -3.4, v=(0, .4, 1.8)), tir(1, False, -3, v=(0, .2, 1.1))]
        for n in ('esquive', 'touche', 'defaite', 'victoire'):
            for q in A[n]:
                q.update(vise=(-.6, 0, -.8), arc_haut=(.2, .6, -.8))
    elif arme == 'baton' or arme == 'livre' or arme == 'canne':
        for q in repos:
            q.update(md=(9.6, 5.2, -5.2), lame=(.10, 1, -.06), plat=(1, 0, .2), mg=(-8.4, 3.6, -4.4))
        for q in A['course']:
            q.update(md=(9.6, 4.4, 1), lame=(.25, .72, .62), plat=(1, 0, 0))
        def geste(m, l, by, ty, lean=-6, mg=(-8, 6, -3), v=(.2, .1, 1), b=-2.4):
            return {'bas': b, 'bassin': (0, by * .4, 0), 'buste': (lean, by * .6, 0), 'tete': (-lean, ty, 0), 'pd': (4.8, 0, 5 if by > 0 else -4), 'pg': (-4.4, 0, -5 if by > 0 else 5), 'md': m, 'cd': (.7, -.3, .6), 'lame': l, 'plat': (1, 0, 0), 'mg': mg, 'vent': v, 'bouche': ['LL', 'rr']}
        A['taille1'] = [geste((11, 9, 2), (.3, 1, .4), -26, 24, 3), geste((6, 13, -12), (0, .55, -.84), 20, -18), geste((5, 13, -13), (0, .45, -.9), 24, -22, -9), geste((6, 12, -12), (0, .6, -.8), 18, -16), geste((8, 8, -8), (.1, .9, -.4), 6, -4)]
        A['taille2'] = [geste((10, 6, 0), (.5, .85, .2), 14, -12, 0, (-6, 9, 2)), geste((10, 6, 2), (.6, .8, .3), -16, 14, -6, (-3, 13, -13)), geste((10, 6, 2), (.6, .8, .3), -20, 18, -9, (-2.6, 13, -13.6)), geste((10, 6, 1), (.5, .85, .2), -14, 12, -6, (-3.4, 12, -12.6)), geste((9.6, 5, -3), (.3, .95, 0), -4, 4, -3, (-7, 7, -8))]
        A['taille3'] = [geste((6, 17, -3), (.1, 1, .2), -8, 8, 8, (-3, 16, -5), b=-1), geste((5, 23, -4), (0, 1, .1), 0, 0, 13, (-5, 22, -4), (0, -.5, .7), 4), geste((5, 23.5, -5), (0, 1, 0), 0, 0, 12, (-5, 22.5, -5), (0, -.5, .7), 4.5), geste((4, 13, -13), (0, .9, -.5), 0, 0, -14, (-4, 12, -13), (0, .8, 1.5), -4), geste((4, 11, -12.5), (0, .95, -.3), 0, 0, -16, (-4.6, 10, -12), (0, .6, 1.1), -4.6), geste((5, 9, -11), (0, 1, -.1), 0, 0, -9, (-6, 7, -9), b=-3)]
    elif arme in ('hache', 'marteau', 'faux'):  # à deux mains : la gauche suit le manche
        for q in repos:
            q.update(md=(6.0, 7.4, -9.4), lame=(.62, .66, -.30), plat=(.4, -.3, .8), mg=(-4.0, 1.6, -8.2))
        for q in A['course']:
            q.update(md=(8.6, 5.4, -3), lame=(.55, .62, .55), plat=(.4, 0, -.8), mg=(-2.0, 1.4, -8))
        for n in ('taille1', 'taille2'):
            for q in A[n]:
                d = V(*q['lame']); d /= np.linalg.norm(d); q['mg'] = tuple(V(*q['md']) - d * 6 + V(-3, -1, -1.5))
    elif arme == 'epee_bouclier':
        for q in repos:
            q.update(mg=(-9.4, 6.6, -8.4), ecu=(-.35, .05, -1), md=(10.4, 3.2, -3.6), lame=(.55, .72, -.42))
        for q in A['course']:
            q.update(mg=(-9.4, 6.4, -6.4), ecu=(-.9, .05, -.6))
        for n in ('taille1', 'taille2', 'taille3', 'moulinet'):
            for q in A[n]:
                q.update(ecu=(-1, .1, -.25), mg=(-10.5, 7, -2))
        for q in A['fente']:
            q.update(ecu=(0, .05, -1), mg=(-3, 9, -13), md=(10, 5, 4), lame=(.2, .2, 1))
        for q in A['charge']:
            q.update(ecu=(-.4, .1, -1), mg=(-7, 8.4, -11))
        for q in A['lance']:
            q.update(ecu=(-.1, .1, -1), mg=(-3.6, 11, -13))
        A['victoire'] = [dict(q, ecu=(-.7, .1, -1)) for q in A['victoire']]
        for n in ('esquive', 'touche', 'defaite'):
            for q in A[n]:
                q.setdefault('ecu', (-.8, .1, -.6))
    elif arme is None or arme == 'lanterne':
        for q in repos:
            q.update(md=(9.4, 6.8 if arme else 2.0, -7 if arme else -2.4), mg=(-9.0, 2.0, -2.6))
        for q in A['course']:
            q.update(md=(9.4, 6.4 if arme else 3.0, -6 if arme else -2 + 5 * S(q['phase'] / 2)))
    if nom in ('chaman', 'sorciere') or nom in MONSTRES:
        for l in A.values():
            for q in l:
                q['ferme'] = q.get('ferme', False)
    A['repos'] = repos
    if nom in CLASSES or nom == 'porteur':
        garde = {'mage', 'archer', 'clerc', 'necromancien', 'porteur'}
        for n in (('fente', 'moulinet') if nom in garde else ('moulinet',) if nom == 'chevalier' else ('fente',)):
            A.pop(n, None)
        return A
    if nom in GENS:
        out = {'repos': repos}
        if nom == 'enfant':
            out['course'] = A['course']
        return out
    # Monstres : les noms d'animations d'ennemi.gd (marche, charge, bond).
    armer = {'gobelin': A['taille1'][:2], 'squelette': A['taille1'][:2], 'gharok': A['taille3'][:3], 'brute': A['taille3'][:3], 'noye': A['charge'][:2], 'gobelin_archer': A['taille1'][:3] if arme == 'arc' else None, 'chaman': A['taille3'][:3], 'sorciere': A['taille3'][:3]}[nom]
    frap = {'gobelin': A['taille1'][2:], 'squelette': A['taille1'][2:], 'gharok': A['taille3'][3:], 'brute': A['taille3'][3:], 'noye': A['lance'], 'gobelin_archer': A['taille1'][3:], 'chaman': A['taille3'][3:], 'sorciere': A['taille3'][3:]}[nom]
    out = {'marche': A['course'][::2] if nom not in ('gharok',) else A['course'], 'repos': repos[::2], 'charge': armer, 'bond': frap}
    if nom == 'squelette':
        out = {'repos': repos[::2], 'course': A['course'][::2], 'taille': A['taille1'][1:4]}
    if nom == 'gharok':
        out.update(balaie=A['taille1'], tourne=A['moulinet'], cri=A['victoire'][2:5])
    return out


def cadre(T):
    k = T.get('echelle', 1.0) * (1.12 if T.get('carrure', 1) > 1.3 else 1)
    return (int(190 * max(1, k)), int(168 * max(1, k)), int(54 * max(1, k)))


def une(arg):
    nom, n, i, k, p = arg
    W, H, SOL = cadre(TENUES[nom])
    return (nom, n, i, k), figure(p, TENUES[nom]).rendu(W, H, k, sol=SOL)


if __name__ == '__main__':
    dst = sys.argv[1]
    if sys.argv[2] == 'apercu':
        L = []
        for nom in sys.argv[3].split(','):
            A = anims(nom)
            if len(sys.argv) > 4:
                L += [(nom, n, i, int(sys.argv[5]) if len(sys.argv) > 5 else 6, q) for n in sys.argv[4].split(',') for i, q in enumerate(A[n])]
            else:
                L += [(nom, 'repos', 0, k, A['repos'][0]) for k in (0, 7, 6, 4)]
        with ProcessPoolExecutor(4) as ex:
            R = list(ex.map(une, L))
        z = 2; cw = 130 * z; cols = 8 if len(sys.argv) <= 4 else 6
        o = Image.new('RGBA', (cols * cw, -(-len(R) // cols) * cw), (46, 74, 54, 255))
        for j, ((nom, *_), im) in enumerate(R):
            W, H, SOL = cadre(TENUES[nom]); im = im.crop((W // 2 - 65, H - SOL - 100, W // 2 + 65, H - SOL + 30)).resize((cw, cw), 0)
            o.alpha_composite(im, (j % cols * cw, j // cols * cw))
        o.convert('RGB').save(dst); sys.exit()
    f = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../data/personnages_hd.json')
    for nom in sys.argv[2].split(','):
        A = anims(nom); W, H, SOL = cadre(TENUES[nom])
        with ProcessPoolExecutor(int(os.environ.get('COEURS', 4))) as ex:
            im = {c[1:]: v for c, v in ex.map(une, [(nom, n, i, k, p) for n, l in A.items() for i, p in enumerate(l) for k in range(8)], chunksize=8)}
        pl, pos = atlas({c: (v, W // 2, H - SOL) for c, v in im.items()})
        range_image(pl, f'{dst}/{nom}_hd.png')
        json.dump({'dirs': 8, 'anims': {n: [0, len(l)] for n, l in A.items()}, 'images': {n: [[pos[(n, i, k)] for k in range(8)] for i in range(len(l))] for n, l in A.items()}}, open(f'{dst}/{nom}_hd.json', 'w'), separators=(',', ':'))
        print(nom, pl.size, os.path.getsize(f'{dst}/{nom}_hd.png') // 1024, 'Ko', os.path.getsize(f'{dst}/{nom}_hd_n.png') // 1024, 'Ko', flush=True)
